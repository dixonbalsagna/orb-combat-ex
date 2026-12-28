extends SceneTree
## slide-hold (docs/camera/pending/slide-hold): somebody a player finishes along the ground in a Pile-On stops in the picture. Game Design's row
## (docs/design/rulings-2026-12-22.md section 16): the whole body in the picture from a quarter second before the stop to a quarter after, without a break; the
## player whole and at least 8 in 100 of the height; on at least 9 finishes in 10. One player, big planets 7, 4, 5 and 9, the same fight with it and without.
##   bash tools/godot-run.sh --headless --path . --script res://render/camera/tests/slide_hold_check.gd -- [--planets=7,4] [--size=big] [--long] [--old] [--jump] [--keep]
## --long: with the long slide (horde.json juggle.finish.line.slide) on. Without it, today's sends.
## --old asks the same with the move off: the first row must fail. --jump puts the picture over there in one tick: the pace's row must fail.
## --keep: the picture doesn't let go when the player goes for somebody else: that row must fail.
## A finish that isn't whole prints a MISS line with what the picture needed, what the player left it and what it got, and WHY counts them by reason.
## Fights are added until the player went for somebody else LETS times; those extra ones count for that row and for the player's rows only.
## Nothing here knows a house in front of the body, nor what is drawn on the screen over it.
const VW := 1280.0
const VH := 720.0
const BH := 75.0
const EDGE := 15        # ticks: a quarter second
const HABITS: Array = ["toward", "toward", "toward", "down"]
const WHOLE_LEAST := 90.0   # the bars, set before the first run: finishes whole about the stop, of a hundred ...
const TALL_LEAST := 0.08    # ... the player's height, of the picture's (section 16)
const JOLT := 0.094         # ... the most the picture's pace may change in a tick, widths (the EP's line for a throw)
const FAST := 0.045         # ... and the most of the width the move itself may go in a tick
const LET_TURN := 15        # ... ticks from the player's blow at somebody else until the picture is on its way back ...
const LET_BACK := 45        # ... and until it's back
const LETS := 10            # times that has to have happened ...
const MORE := 16            # ... within this many extra fights
var failed := 0
var rows := 0
var old := false
var jump := false
var long := false
# for each arm, 0 with it and 1 without
var ends: Array = [[], []]    # each finish: [whole about the stop, body heights from the player as it stops, body heights across, ticks from leaving to the stop, edge lost over, rolled, planet]
var skipped: Dictionary = {}
var own: Array = [0, 0, 0, 1.0e9, 0.0]    # with it: ticks, the player not whole, wider than without it, their least height, the widest
var small := 0                # ticks under TALL_LEAST that aren't so without it
var pace: Array = [0.0, 0.0]
var fast := 0.0
var turned := 0               # moves that went back before the stop
var told: Array = []          # how far off the first answer was, body heights
var walk_us: Array = []
var keep := false
var more := false             # an extra fight: the player never stands and watches
var why: Dictionary = {}
var threats: Array = [0, 0]   # ticks a pack body winds up at the player with a slide in hand, and how many of them the move alone takes it out of the picture
var nothing := 0              # moves that set off and never showed the whole body about the stop
var waits: Array = []         # ticks between the first asking whether it fits and setting off
var lets: Array = []          # each time the player goes for somebody else with the picture over: [ticks until it's on its way back, ticks until it's back; -1 never]


func _init() -> void:
	var planets := PackedStringArray(["7", "4", "5", "9"])
	var size := "big"
	for a in OS.get_cmdline_user_args():
		old = old or a == "--old"
		jump = jump or a == "--jump"
		keep = keep or a == "--keep"
		long = long or a == "--long"
		if a.begins_with("--planets="):
			planets = a.substr(10).split(",", false)
		if a.begins_with("--size="):
			size = a.substr(7)
	DirInterrupt.data().target.enabled = true
	DirFinish.force = 1
	if long:
		DirFinish.cfg().line.slide.enabled = true
		DirFinish.cfg().line.slide.set = "near"
		WorldTrench.setOn(true)
		WorldTrench.setSized(true)
	for p in planets:
		for n in range(2):
			_fight(int(p), size, n)
	var kept: Array = [ends.duplicate(true), skipped.duplicate(), told.duplicate(), why.duplicate()]
	more = true
	var extra := 0
	while S_jug and lets.size() < LETS and extra < MORE:
		_fight(int(planets[extra % planets.size()]), size, 2 + extra)
		extra += 1
	ends = kept[0]
	skipped = kept[1]
	told = kept[2]
	why = kept[3]
	print("EXTRA FIGHTS for the letting go: %d, %d times in all" % [extra, lets.size()])
	for i in range(2):
		_told(i)
	print("WHY the ones that weren't whole, by the worst tick: %s" % str(why))
	print("FOR NOTHING: %d finishes the picture went over for and never had whole about the stop" % nothing)
	waits.sort()
	print("SET OFF %d times: at once %d, later %d (the wait: middle %d ticks, nine in ten under %d, most %d)" % [waits.size(), waits.count(0), waits.size() - waits.count(0), int(_at(waits.filter(func(q): return q > 0), 0.5)), int(_at(waits.filter(func(q): return q > 0), 0.9)), int(_at(waits, 1.0))])
	print("NOT COUNTED %s" % str(skipped))
	told.sort()
	print("THE FIRST ANSWER was off by, bh: middle %.2f, nine in ten under %.2f, most %.2f (%d finishes)" % [_at(told, 0.5), _at(told, 0.9), _at(told, 1.0), told.size()])
	walk_us.sort()
	print("THE MOVE ITSELF: at most %.4f of the width a tick; went back before the stop %d times. A camera tick with a slide in it, all of the camera: middle %d us, one in a hundred over %d" % [fast, turned, int(_at(walk_us, 0.5)), int(_at(walk_us, 0.99))])
	if ends[0].is_empty() and not S_jug:
		print("slide_hold_check: no finishes: run in Orb's state (juggles are off in this data)")
		quit(0)
		return
	var w: int = ends[0].filter(func(q): return q[0]).size()
	var w1: int = ends[1].filter(func(q): return q[0]).size()
	var n: int = ends[0].size()
	ok(n >= 40 and 100.0 * w / maxf(n, 1.0) >= WHOLE_LEAST, "the whole body is in the picture from %d ticks before the stop to %d after on %d of %d finishes, %.1f in 100 (at least %.0f; without it %d)" % [EDGE, EDGE, w, n, 100.0 * w / maxf(n, 1.0), WHOLE_LEAST, w1])
	ok(own[0] > 5000 and own[1] == 0, "the player is whole in it on every one of %d ticks (%d not)" % [own[0], own[1]])
	ok(own[0] > 5000 and small == 0, "... and never under %.0f in 100 of the height for the move (%d ticks; least of all %.1f in 100)" % [100.0 * TALL_LEAST, small, 100.0 * own[3]])
	ok(own[0] > 5000 and own[2] == 0, "the picture is never wider for it (%d ticks; the widest of all %.1f bh)" % [own[2], own[4]])
	ok(own[0] > 5000 and pace[0] <= JOLT, "the picture's pace changes by %.4f widths a tick at most (line %.3f; without it %.4f)" % [pace[0], JOLT, pace[1]])
	ok(n >= 40 and fast > 0.0 and fast <= FAST, "the move goes %.4f of the width in a tick at most (line %.3f)" % [fast, FAST])
	ok(threats[0] > 100 and threats[1] == 0, "an enemy winding up at the player never leaves the picture for the move (%d of %d such ticks)" % [threats[1], threats[0]])
	var late: int = lets.filter(func(q): return q[0] < 0 or q[0] > LET_TURN or q[1] < 0 or q[1] > LET_BACK).size()
	ok(lets.size() >= LETS and late == 0, "the player goes for somebody else with the picture over: on its way back within %d ticks and back within %d, %d of %d times (the slowest %d and %d)" % [LET_TURN, LET_BACK, lets.size() - late, lets.size(), lets.reduce(func(m, q): return maxi(m, q[0]), -1), lets.reduce(func(m, q): return maxi(m, q[1]), -1)])
	_same()
	print("slide_hold_check: %s" % ("%d checks passed" % rows if failed == 0 else "%d of %d FAILED" % [failed, rows]))
	quit(1 if failed > 0 else 0)


var S_jug := false


func ok(c: bool, what: String) -> void:
	rows += 1
	failed += int(not c)
	print("%s %s" % ["ok  " if c else "FAIL", what])


static func _at(l: Array, q: float) -> float:
	return -1.0 if l.is_empty() else float(l[mini(int(q * l.size()), l.size() - 1)])


func _told(i: int) -> void:
	var gaps: Array = ends[i].map(func(q): return q[1])
	var wide: Array = ends[i].map(func(q): return q[2])
	var ticks: Array = ends[i].map(func(q): return q[3])
	gaps.sort()
	wide.sort()
	ticks.sort()
	var by: Dictionary = {}
	var lost: Dictionary = {}
	for q in ends[i]:
		var b: String = "%02d-%02d bh" % [int(q[1] / 3.0) * 3, int(q[1] / 3.0) * 3 + 3]
		by[b] = by.get(b, Vector2i.ZERO) + Vector2i(int(q[0]), 1)
		if not q[0]:
			lost[q[4]] = int(lost.get(q[4], 0)) + 1
	var said: Array = by.keys()
	said.sort()
	print("%s: %d finishes; the stop from the player, bh: middle %.1f, nine in ten under %.1f; the picture across %.1f in the middle; from leaving to the stop %d ticks in the middle, one in ten under %d; whole by distance: %s; lost over %s" % ["WITH IT" if i == 0 else "WITHOUT", ends[i].size(), _at(gaps, 0.5), _at(gaps, 0.9), _at(wide, 0.5), int(_at(ticks, 0.5)), int(_at(ticks, 0.1)), ", ".join(said.map(func(b): return "%s %d of %d" % [b, by[b].x, by[b].y])), str(lost)])


## A match as the game starts one: the planet, its generation and its first start, as main.gd sets them.
func _setup(planet: int, size: String, n: int, two: bool = false) -> SimState:
	var su: Dictionary = {"horde": true, "intro": false, "aiLevel": "medium", "v2": [true, true], "assists": [[], []], "planet": planet, "touch": 3, "planetGen": 3, "planetSize": size}
	WorldStarts.data()["enabled"] = true
	var st: Dictionary = WorldStarts.baked(su)
	if not st.is_empty():
		su["arena"] = st.arena
	var S := SimCore.createSim()
	SimCore.newMatch(S, 900 + planet * 10 + n, {"p1": false, "p2": not two}, su)
	S.out.fx.clear()
	S_jug = S_jug or S.jugOn
	print("FIGHT planet %d %s, seed %d, generation %d, %.0f round, start %s" % [planet, size, 900 + planet * 10 + n, int(S.frame.gen) if S.frame != null else -1, SimConst.W, "from the game's list" if not st.is_empty() else "NOT from the game's list"])
	return S


func _rig(S: SimState, on: bool) -> SplitRig:
	var r := SplitRig.new()   # (the pieces as this data has them, but for this one)
	r.split_share = float(CamPlaces.data().get("splitShare", 0.0))
	r.flat_mode = CamPlaces.flat_mode()
	r.flash_reduced = true
	r.pile_calm = true
	r.whole_body = true
	r.finish_room = true
	r.test_human_slot = -2
	r.slide_hold = on
	r.sld_lets = not keep
	r.reset(S, VW, VH)
	return r


## Whether all of somebody is in the picture: feet, chest, head, and half a body to either side of the chest. [whole, the edge the furthest point is over, how far inside it, pixels].
static func _in(fr: SplitFrame, x: float, y: float, z: float, half: float) -> Array:
	var least := INF
	var side := ""
	for p in [[0.0, 2.0], [0.0, CamParams.CHEST], [0.0, 73.0], [-half, CamParams.CHEST], [half, CamParams.CHEST]]:
		var q: Vector2 = DrawnPlace.at(fr, 0, x + float(p[0]), y, z, float(p[1]))
		var d: Array = [q.x, VW - q.x, q.y, VH - q.y]
		for k in range(4):
			if d[k] < least:
				least = d[k]
				side = ["left", "right", "top", "bottom"][k]
	return [least >= 0.0, side, least]


## What the picture needed at this tick to hold body u, what the player left it, and what it got, all in body heights and toward the body's side.
func _room(r: SplitRig, P, u: Dictionary, q: Array, t: int) -> Dictionary:
	var fr: SplitFrame = r.current()
	var wide: float = VW / float(fr.cam_z[0])
	var by: float = r._sld_by.x
	var bare: float = SimWrap.wrap(float(fr.cam_x[0]) - by)   # (where the picture would be without the move)
	var dx: float = SimWrap.sdx(bare, u.x) * r._gk(u)
	var to: float = 1.0 if dx >= 0.0 else -1.0
	var need: float = absf(dx) - ((0.5 - CamParams.SLD_AIR) * wide - CamParams.SLD_LIES * BH)
	var left: float = to * SimWrap.sdx(bare, P.x) * r._gk(P) + (0.5 - CamParams.SLD_ME) * wide
	return {"t": t, "in": q[2], "side": q[1], "need": need / BH, "left": left / BH, "got": to * by / BH, "go": u.e.get("go", 0.0), "x": u.e.get("x", u.x), "no": u.e.get("no", false), "gap": absf(SimWrap.sdx(P.x, u.x)) / BH, "wide": wide / BH, "n": r._sld.size()}


## One finish that wasn't whole: by the tick it was furthest out, the first of these that holds.
func _why(u: Dictionary, k: int) -> void:
	var w: Dictionary = u.rec[0]
	for r in u.rec:
		if r.in < w.in:
			w = r
	var off: float = absf(SimWrap.sdx(w.x, u.x)) / BH
	var said := "something else"
	if w.side == "bottom" or w.side == "top":
		said = "over the %s edge" % w.side
	elif u.e.is_empty() or u.ready < 0:
		said = "never taken up"
	elif w.no:
		said = "not begun: the stop looked too far"
	elif w.need > w.left:
		said = "the player needs the room"
	elif off > 0.5:
		said = "another stop than told"
	elif w.go < 1.0:
		said = "still on its way"
	why[said] = int(why.get(said, 0)) + 1
	nothing += int(u.set >= 0 and u.seen[0].count(true) == 0)
	var a: Array = u.asks
	print("MISS planet %d body %d: %s | out %d of %d ticks, worst %.0f px over the %s at %+d ticks from the stop | the stop %.1f bh from the player, the picture %.1f across | needed %.1f, the player left %.1f, got %.1f bh, the way over at %.2f | told a stop %.1f off, the first time %.1f | known %d ticks before the stop, the way over takes %.0f, %d from leaving | rolled %s, %d slides at once | first asked: %.1f of %.1f bh, set off %d ticks later" % [u.planet, k, said, u.seen[0].count(false), u.seen[0].size(), -w.in, w.side, w.t - u.down, w.gap, w.wide, w.need, w.left, w.got, w.go, off, float(u.get("first", -1.0)), u.down - u.ready if u.ready >= 0 else -1, u.e.get("dur", 0.0), u.down - u.t, str(u.roll), w.n, a[1].x / BH if not a.is_empty() else -1.0, a[1].y / BH if not a.is_empty() else -1.0, u.set - a[0] if u.set >= 0 and not a.is_empty() else -1])


func _fight(planet: int, size: String, n: int) -> void:
	var S: SimState = _setup(planet, size, n)
	var pad: Dictionary = {"n": 0, "want": 0, "hold": 0, "stick": Vector2.ZERO, "habit": "toward", "last": 0}
	var rs: Array = [_rig(S, not old), _rig(S, false)]
	var was: Array = [null, null]
	var pan: Array = [Vector2.ZERO, Vector2.ZERO]
	var fly: Dictionary = {}   # body: {at, seen: for each arm the last EDGE ticks, x, y, z, t, down, after, from}
	var by_was := Vector2.ZERO
	var gone: Dictionary = {}   # the last blow at somebody else: {t, most, turned}
	for t in range(5400):
		if S.horde.over != 0:
			break
		var P = S.fighters[0]
		var inp: SimIntent = _pad(S, 0, pad, t)
		if more:
			pad.erase("rest")
		P.hp = P.maxhp
		P.ki = maxf(P.ki, 60.0)
		SimCore.step(S, [inp, null, null, null, null])
		var ev: Array = S.out.fx.duplicate()
		S.out.fx.clear()
		S.out.feed.clear()
		if jump:
			for e in rs[0]._sld:
				e.go = 1.0
		var us: int = Time.get_ticks_usec()
		rs[0].step(S, VW, VH, ev)
		us = Time.get_ticks_usec() - us
		if not rs[0]._sld.is_empty():
			walk_us.append(us)
		rs[1].step(S, VW, VH, ev)
		var plain: bool = not P.out and rs.all(func(r): return r.sep <= 0.0 and r.solo_kind == "" and not r.intro_active and r._poc_ok)
		for k in range(SimHorde.seats, S.fighters.size()):
			var f = S.fighters[k]
			var at: int = 0 if f.hd == null else DirHorde._tg(f, DirFinish.F_AT)
			var on: bool = SplitRig._sld_flies(f) and DirHorde._tg(f, DirFinish.F_BY) % 8 == 1 and (DirHorde._tg(f, DirFinish.F_BY) / 8) in [DirFinish.ACROSS, DirFinish.DOWN_AWAY, DirFinish.PAST]
			if on and (not fly.has(k) or fly[k].at != at):
				if fly.has(k):
					_count(fly[k], "another finish in the same place")
				fly[k] = {"at": at, "seen": [[], []], "x": 0.0, "y": 0.0, "z": 0.0, "t": t, "down": -1, "after": 0, "ok": true, "roll": false, "edge": ["", ""], "slid": false, "planet": planet, "let": false, "gap": 0.0, "wide": [0.0, 0.0], "over": 0.0, "rec": [], "e": {}, "ready": -1, "asks": [], "set": -1}
			if not fly.has(k):
				continue
			var u: Dictionary = fly[k]
			for e in rs[0]._sld:
				if e.k == k and e.at == u.at:
					u.let = u.let or e.let
					u.e = {"no": e.go == 0.0, "go": e.go, "x": e.x, "dur": e.dur}
					if e.ready and u.asks.is_empty():
						u.asks = [t, e.asked, SimWrap.sdx(P.x, e.x), P.x]
					if u.set < 0 and e.go > 0.0:
						u.set = t
						waits.append(t - u.asks[0])
					if u.ready < 0 and e.ready:
						u.ready = t
			if u.down < 0 and on:
				u.x = f.x
				u.y = f.y
				u.z = f.z
				u.slid = f.slide > 0.0
				u.roll = u.roll or f.tumbleT >= 0
				u["bottom"] = maxf(WorldTerrain.groundY(S, f.x, f.z), -1.0e9)
			elif u.down < 0:
				u.down = t
				u.gap = absf(SimWrap.sdx(P.x, u.x)) / BH
				u.wide = rs.map(func(r): return VW / (float(r.current().cam_z[0]) * BH))
				if not u.slid:
					_count(u, "didn't stop on the ground")
					fly.erase(k)
					continue
			if not plain:
				_count(u, "the picture was a split's or a shot's")
				fly.erase(k)
				continue
			for i in range(2):
				var q: Array = _in(rs[i].current(), u.x, u.y, u.z, 37.0)
				u.seen[i].append(q[0])
				if u.down < 0 and u.seen[i].size() > EDGE:
					u.seen[i].pop_front()
				if not q[0]:
					u.edge[i] = q[1]
				if i == 0:
					u.rec.append(_room(rs[0], P, u, q, t))
					if u.down < 0 and u.rec.size() > EDGE:
						u.rec.pop_front()
			if u.down >= 0:
				u.after += 1
				if u.after >= EDGE and u.let:
					_count(u, "the player went for somebody else")
					fly.erase(k)
				elif u.after >= EDGE:
					for i in range(2):
						ends[i].append([u.seen[i].all(func(v): return v), u.gap, u.wide[i], u.down - u.t, u.edge[i], u.roll, planet])
					for q in rs[0].sld_told:
						if q[1] == k and q[0] >= S.tick - 400 and q[0] <= S.tick - EDGE:
							u.over = absf(SimWrap.sdx(q[2], u.x)) / BH
							if not u.has("first") and q[0] >= u.at:
								u["first"] = u.over
					if u.has("first"):
						told.append(u.first)
					if not u.seen[0].all(func(v): return v) and not more:
						_why(u, k)
					fly.erase(k)
		if not plain:
			was = [null, null]
			by_was = rs[0]._sld_by
			continue
		var fr: SplitFrame = rs[0].current()
		var tall: Array = rs.map(func(r): return float(r.current().cam_z[0]) * BH / VH)
		if not rs[0]._sld.is_empty():
			for k in range(SimHorde.seats, S.fighters.size()):
				var g = S.fighters[k]
				if g.out or g.hd == null or g.hd.phase != 3:   # (3: winding up; there's one player to wind up at)
					continue
				threats[0] += 1
				threats[1] += int(_in(rs[1].current(), g.x, g.y, g.z, 20.0)[0] and not _in(fr, g.x, g.y, g.z, 20.0)[0])
		own[0] += 1
		own[1] += int(not _in(fr, P.x, P.y, P.z, 20.0)[0] and _in(rs[1].current(), P.x, P.y, P.z, 20.0)[0])
		own[2] += int(tall[0] < tall[1] - 1.0e-9)
		own[3] = minf(own[3], tall[0])
		own[4] = maxf(own[4], VW / (tall[0] * VH))
		small += int(tall[0] < TALL_LEAST and tall[1] >= TALL_LEAST)
		if absf(rs[0]._sld_by.x - by_was.x) > 0.0:
			fast = maxf(fast, absf(rs[0]._sld_by.x - by_was.x) * float(fr.cam_z[0]) / VW)
			var going: bool = rs[0]._sld.any(func(e): return e.end < 0 and e.go > 0.0 and e.go < 1.0) and rs[0]._sld.size() == 1
			turned += int(going and absf(rs[0]._sld_by.x) < absf(by_was.x) - 1.0)
		var far: float = absf(rs[0]._sld_by.x) * float(fr.cam_z[0]) / VW
		var at_other: bool = rs[0]._sld.size() == 1 and SplitRig._sld_fights(S, P, rs[0]._sld[0].k)
		if gone.is_empty() and at_other and far > 0.02 and rs[0]._sld[0].back < 0.1:
			gone = {"t": t, "far": far, "turn": -1}
		elif not gone.is_empty():
			if rs[0]._sld.size() > 1:   # (another finish: its own move)
				gone = {}
			else:
				if gone.turn < 0 and far < gone.far:
					gone.turn = t - gone.t
				gone.far = far
				if far < 0.002 or t - gone.t > 90:
					lets.append([gone.turn, t - gone.t if far < 0.002 else -1])
					gone = {}
		by_was = rs[0]._sld_by
		for i in range(2):
			var c: SplitFrame = rs[i].current()
			var now := Vector3(c.cam_x[0], c.cam_y[0], c.cam_z[0])
			if was[i] != null and not c.cut:
				var v := Vector2(SimWrap.sdx(was[i].x, now.x), now.y - was[i].y) * now.z / VW
				pace[i] = maxf(pace[i], (v - pan[i]).length())
				pan[i] = v
			else:
				pan[i] = Vector2.ZERO
			was[i] = now
	SimCore.dispose(S)


func _count(_u: Dictionary, why: String) -> void:
	skipped[why] = int(skipped.get(why, 0)) + 1


## The camera leaves the match as it is.
func _same() -> void:
	var a: SimState = _setup(7, "medium", 5)
	var b: SimState = _setup(7, "medium", 5)
	var r: SplitRig = _rig(a, true)
	var pa: Dictionary = {"n": 0, "want": 0, "hold": 0, "stick": Vector2.ZERO, "habit": "toward", "last": 0}
	var pb: Dictionary = pa.duplicate()
	var seen := 0
	var parted := -1
	for t in range(1800):
		SimCore.step(a, [_pad(a, 0, pa, t), null, null, null, null])
		SimCore.step(b, [_pad(b, 0, pb, t), null, null, null, null])
		r.step(a, VW, VH, a.out.fx.duplicate())
		seen += int(not r._sld.is_empty())
		if parted < 0 and t % 30 == 29 and str(SimHash.stateHash(a)) != str(SimHash.stateHash(b)):
			parted = t
		for S in [a, b]:
			S.out.fx.clear()
			S.out.feed.clear()
	ok(seen > 60 and parted < 0, "the match is the same with this camera and with none (state hash every 30 of 1800 ticks; %d with a slide in hand%s)" % [seen, "" if parted < 0 else "; parted at %d" % parted])
	SimCore.dispose(a)
	SimCore.dispose(b)


## A scripted player who breaks the pack, juggles and ends every juggle along the ground, then goes for the next.
static func _pad(S: SimState, s: int, p: Dictionary, t: int) -> SimIntent:
	var i := SimIntent.new()
	var A = S.fighters[s]
	if A.out or A.hd.phase == 7:
		return i
	var k: int = S.horde.mark[s]
	if k < 0:
		return i
	var M = S.fighters[k]
	if M.out or M.hd.kind == 0:
		return i
	var dx: float = SimWrap.sdx(A.x, M.x)
	var dy: float = M.y - A.y
	var d: float = SimDetMath.hypot(dx, dy)
	if p.hold > 0:   # a held B
		p.hold -= 1
		i.sigHeld = p.hold > 0
		i.mx = p.stick.x
		i.my = p.stick.y
		return i
	if t < int(p.get("rest", 0)):   # (this one they watch)
		return i
	if d > 2.0 * BH:
		i.mx = clampf(dx / maxf(d, 1.0), -1.0, 1.0)
		i.my = clampf(dy / maxf(d, 1.0), -1.0, 1.0)
	if A.hd.at != 0 or t % 7 != s:
		return i
	if not DirHorde.broken(M):
		p.n = 0
		if d < 4.0 * BH:
			i.light = (t / 7) % 3 != 0
			i.heavy = not i.light
		return i
	if p.last != k * 100000 + S.horde.felled:
		p.last = k * 100000 + S.horde.felled
		p.n = 0
		var q: float = SimRng.keyed(int(S.game.seed), "pad", t * 2 + s)
		p.want = 1 + int(q * 3.0)
		p.habit = HABITS[int(q * 977.0) % HABITS.size()]
	if not DirHorde.jugOk(M) or d > 4.0 * BH:
		return i
	if p.n < p.want and not DirHorde._onGround(M):
		p.n += 1
		i.light = true
		return i
	var fw: float = 1.0 if dx >= 0.0 else -1.0
	p.stick = Vector2(fw, 0.0) if p.habit == "toward" else Vector2(fw * 0.8, -0.6)
	p["rest"] = t + 150 if (t / 7) % 2 == 0 else 0
	i.sig = true
	i.sigHeld = true
	p.hold = [2, 2, 14, 32][(t / 35) % 4]
	i.mx = p.stick.x
	i.my = p.stick.y
	return i
