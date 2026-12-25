extends SceneTree
## many-above (docs/camera/pending/many-above): in a Pile-On an enemy who has left the picture by its top is listed with side 0, in one view and in each half
## of a split, and the marker doesn't flicker.
##   bash tools/godot-run.sh --headless --path . --script res://render/camera/tests/many_above_check.gd -- [--old]
## --old asks the same with the switch off: the first two rows must fail. Places are where the shaders draw a body (DrawnPlace).
const PC = preload("res://render/camera/tests/pile_calm_check.gd")
const VW := 1280.0
const VH := 720.0
const HOLD := 30      # ticks: half a second
const PAST := 10.0    # a body this many px past an edge is past it, whichever sum places it
var failed := 0
var rows := 0


func ok(c: bool, what: String) -> void:
	rows += 1
	failed += int(not c)
	print("%s %s" % ["ok  " if c else "FAIL", what])


func _rig(S: SimState, on: bool) -> SplitRig:
	var r := SplitRig.new()
	r.split_share = float(CamPlaces.data().get("splitShare", 0.0))
	r.flat_mode = CamPlaces.flat_mode()
	r.flash_reduced = true
	r.pile_calm = true
	r.many_above = on
	r.test_human_slot = -2
	r.reset(S, VW, VH)
	return r


func _init() -> void:
	var on: bool = not OS.get_cmdline_user_args().has("--old")
	var n := {"one": 0, "one_miss": 0, "split": 0, "split_miss": 0, "halves": [0, 0], "form": 0, "stay": 0, "marks": 0, "short": 0, "flips": 0, "same": 0, "other": 0}
	for what in ["alone", "two"]:
		for seed in range(1, 5):
			_run(what, seed, on, n)
	ok(n.one > 0 and n.one_miss == 0, "one view: an enemy over the top for half a second is marked there (%d ticks, %d not)" % [n.one, n.one_miss])
	ok(n.split > 0 and n.split_miss == 0 and n.halves[0] > 0 and n.halves[1] > 0, "split: ... over the half they are nearer, and marked as that half's (%d ticks, %d and %d, %d not)" % [n.split, n.halves[0], n.halves[1], n.split_miss])
	ok(n.marks > 0 and n.form == 0, "such an entry is [slot, 0] in one view and [slot, 0, half] in a split (%d entries, %d not)" % [n.marks, n.form])
	ok(n.stay <= HOLD, "none stays for longer than %d ticks on an enemy who is back in the picture (at most %d)" % [n.stay, HOLD])
	ok(n.flips > 0 and n.short == 0, "none goes on or off within half a second of its last change (%d changes, %d too soon)" % [n.flips, n.short])
	ok(n.same > 0 and n.other == 0, "every entry for a side is what it was (%d entries, %d not)" % [n.same, n.other])
	print("many_above_check: %s" % ("%d checks passed" % rows if failed == 0 else "%d of %d FAILED" % [failed, rows]))
	quit(1 if failed > 0 else 0)


func _run(what: String, seed: int, on: bool, n: Dictionary) -> void:
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed, {"p1": false, "p2": what == "alone"}, WorldDefault.apply({"horde": true, "intro": false, "aiLevel": ["easy", "medium", "hard"][seed % 3], "v2": [true, true], "assists": [[], []]}, seed, true))
	S.out.fx.clear()
	var pads: Array = []
	for s in range(2):
		var p = PC.Pad.new()
		p.seat = s
		p.seed = seed * 31 + s
		pads.append(p)
	var st: Dictionary = {}
	var r: SplitRig = _rig(S, on)
	var was: SplitRig = _rig(S, false)
	var over: Dictionary = {}   # body: ticks on end over the top
	var back: Dictionary = {}   # ... marked over it while back in the picture
	var mark: Dictionary = {}   # ... [marked, ticks since that changed]
	for t in range(3000):
		SimCore.step(S, PC._roam(S, pads, st, t, seed) if what == "two" else [PC._intent(S, pads[0], t), null, null, null, null])
		var ev: Array = S.out.fx.duplicate()
		S.out.fx.clear()
		S.out.feed.clear()
		_look(S, r, was, ev, over, back, mark, n)
		if t % 500 == 400 and r.solo_kind == "":
			_lift(S, r, was, over, back, mark, n, what)
	SimCore.dispose(S)


## The match held, an enemy lifted just over the picture's top above each player, let stay there, and brought back down beside them. Two players are put
## far apart for it first, so the split is open.
func _lift(S: SimState, r: SplitRig, was: SplitRig, over: Dictionary, back: Dictionary, mark: Dictionary, n: Dictionary, what: String) -> void:
	var x1: float = S.fighters[1].x
	if what == "two":
		S.fighters[1].x = SimWrap.wrap(S.fighters[0].x + 3600.0)
		for i in range(240):
			_look(S, r, was, [], over, back, mark, n)
	for s in range(2 if what == "two" else 1):
		var P = S.fighters[s]
		for k in range(SimHorde.seats, S.fighters.size()):
			var f = S.fighters[k]
			if P.out or f.out or k == int(S.horde.mark[0]) or k == int(S.horde.mark[1]):
				continue
			var x: float = f.x
			var y: float = f.y
			f.x = SimWrap.wrap(P.x + 40.0)
			var fr: SplitFrame = r.current()
			var pane: int = fr.read_pane(s)
			f.y = P.y
			while DrawnPlace.at(fr, pane, f.x, f.y, f.z, 0.0).y > -60.0 and f.y < P.y + 3000.0:   # (just over it, not so high that the old rule marks him)
				f.y += 5.0
			for i in range(75):
				_look(S, r, was, [], over, back, mark, n)
			f.y = P.y + 60.0
			for i in range(60):
				_look(S, r, was, [], over, back, mark, n)
			f.x = x
			f.y = y
			break
	S.fighters[1].x = x1


func _look(S: SimState, r: SplitRig, was: SplitRig, ev: Array, over: Dictionary, back: Dictionary, mark: Dictionary, n: Dictionary) -> void:
	r.step(S, VW, VH, ev)
	was.step(S, VW, VH, ev)
	var fr: SplitFrame = r.current()
	var split: bool = r.sep >= 0.5
	var got: Dictionary = {}
	for m in fr.many_off:
		got[int(m[0])] = m
	var old: Dictionary = {}
	for m in was.current().many_off:
		old[int(m[0])] = m
	for k in range(SimHorde.seats, S.fighters.size()):
		var f = S.fighters[k]
		if f.out:
			over.erase(k)
			back.erase(k)
			mark.erase(k)
			continue
		var np: int = 0
		if not bool(fr.active[0]) or (bool(fr.active[1]) and absf(SimWrap.sdx(fr.cam_x[1], f.x)) < absf(SimWrap.sdx(fr.cam_x[0], f.x))):
			np = 1
		var feet: Vector2 = DrawnPlace.at(fr, np, f.x, f.y, f.z, 0.0)
		var up: bool = feet.y < -PAST and feet.x > PAST and feet.x < VW - PAST and fr.in_half(np, Vector2(feet.x, 0.0)) and fr.in_half(np, Vector2(feet.x - PAST, 0.0)) and fr.in_half(np, Vector2(feet.x + PAST, 0.0))
		if fr.two_up():
			var o: Vector2 = DrawnPlace.at(fr, 1 - np, f.x, f.y, f.z, 0.0)
			up = up and not (o.y > -PAST and o.y < VH + PAST and o.x > -PAST and o.x < VW + PAST)   # (the other half may have them)
		over[k] = int(over.get(k, 0)) + 1 if up else 0
		var is0: bool = got.has(k) and int(got[k][1]) == 0
		if int(over[k]) > HOLD + 1:
			var right: bool = is0 and (not split or (got[k].size() == 3 and int(got[k][2]) == np))
			if split:
				n.split += 1
				n.split_miss += int(not right)
				n.halves[np] += 1
			else:
				n.one += 1
				n.one_miss += int(not right)
		if is0:
			n.marks += 1
			n.form += int(got[k].size() != (3 if split else 2))
		var chest: Vector2 = DrawnPlace.at(fr, np, f.x, f.y, f.z, CamParams.CHEST)
		var inside: bool = chest.y > PAST and chest.y < VH and chest.x > PAST and chest.x < VW - PAST and fr.in_half(np, chest)
		back[k] = int(back.get(k, 0)) + 1 if is0 and inside else 0
		n.stay = maxi(n.stay, int(back[k]))
		var c: Array = mark.get(k, [is0, HOLD])   # (one who has just come on may be marked at once)
		c[1] += 1
		if bool(c[0]) != is0:
			n.flips += 1
			n.short += int(int(c[1]) < HOLD)
			c = [is0, 0]
		mark[k] = c
		var was0: bool = old.has(k) and int(old[k][1]) == 0
		if not is0 and not was0 and (got.has(k) or old.has(k)):
			n.same += 1
			n.other += int(got.get(k) != old.get(k))
