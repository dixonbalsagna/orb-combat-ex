extends SceneTree
## launch-room (docs/camera/pending/launch-room): one player's Pile-On, an enemy sent up that would be gone in a blink stays in the picture for half a second, and
## what it costs stays small. calm_brawl_check's own six fights, with the room and without it side by side.
##   bash tools/godot-run.sh --headless --path . --script res://render/camera/tests/launch_room_check.gd -- [--old] [--planet=N] [--size=medium|big] [--gen=N]
## --old asks the same with the room off: the first row must fail.
## --together counts the ticks calm-sweep has the picture out with all the others, as before: the row of 45 px must fail (42, in Orb's state).
## --planet, --size and --gen: the planet as the game names it, from the game's own first start where its list has one; without them, the setup that names no
## planet, as before. The first line says which.
const PC = preload("res://render/camera/tests/pile_calm_check.gd")
const VW := 1280.0
const VH := 720.0
const BH := 75.0
const HABITS: Array = ["rest", "toward", "aims"]
const HALF := 30        # ticks: half a second
const ARMS: Array = [["with it", true], ["without it", false]]
const SHORT_MOST := 8.0     # the bars: launches seen for under half a second, of a hundred ...
const LOW_MOST := 15.0      # ... near the ground, the player's middle in the bottom third, of a hundred ticks
const SMALL_MOST := 20.0    # ... a standing body under 60 px of 720, of a hundred ticks
const JOLT := 0.094        # ... the most the picture's pace may change in a tick, widths (the EP's line for a throw)
var failed := 0
var rows := 0
var arms: Array = []
var juggles := false   # whether this data has juggles, and so launches, at all


func _rig(S: SimState, on: bool, reduced: bool = true, room: bool = true) -> SplitRig:
	var r := SplitRig.new()
	r.split_share = float(CamPlaces.data().get("splitShare", 0.0))
	r.flat_mode = CamPlaces.flat_mode()
	r.flash_reduced = reduced
	r.pile_calm = true
	r.whole_body = true
	r.finish_room = room
	r.calm_brawl = on
	r.pile_wider = 0.0   # (off: this check compares today's rules at the camera's own size. The share has its own rows, how long an enemy sent up is seen, in pile_wider_check.)
	r.test_human_slot = -2
	r.reset(S, VW, VH)
	return r


## One tick of a body's drawn height: it goes out when it falls 5 in 100 under its last high, and is on its way back once it's 5 in 100 over its last low.
func _out(o: Array, tall: float) -> void:
	if o[0] == 0.0:
		o[0] = tall
	elif o[1]:
		o[0] = minf(o[0], tall)
		if tall > o[0] * 1.05:
			o[0] = tall
			o[1] = false
	else:
		o[0] = maxf(o[0], tall)
		if tall < o[0] * 0.95:
			o[0] = tall
			o[1] = true
			o[2] += 1


func _init() -> void:
	var su: Dictionary = _su(1017191)
	print("PLANET %s, size %s, generation %s, 1 player (and one row with 2), launchRoom %s in the data, start %s" % [str(su.get("planet", "none: the hand-made arena")), str(su.get("planetSize", "as the data has it")), str(su.get("planetGen", "as the data has it")), "on" if CamPlaces.piece("launchRoom") else "off", "from the game's list" if su.has("arena") else "not from the game's list"])
	DirInterrupt.data().target.enabled = true
	DirFinish.force = 1
	for a in ARMS:
		arms.append({"way": 0.0, "ticks": 0, "still": 0, "cut": 0, "near": 0, "low": 0, "jolt": 0.0, "zoom": 0.0, "seen": [], "left": {}, "least": 1.0e9, "swept": 0, "least_swept": 1.0e9, "tall": 0.0, "small": 0, "tiny": 0, "out": [0.0, false, 0]})
	for sd in [1017191, 2210477, 4400003, 5550123, 6600007, 8800011]:
		_fight(sd)
	var few: Array = [0.0, 0.0]
	for i in range(2):
		for x in arms[i].seen:
			few[i] += 100.0 * int(x < HALF) / maxf(arms[i].seen.size(), 1.0)
		print("LEFT %s: %s" % [ARMS[i][0], str(arms[i].left)])
	var a: Dictionary = arms[0]
	var n: float = maxf(a.ticks, 1.0)
	if a.seen.is_empty() and not juggles:   # (only where the data has none: with juggles on and no launch, the row below fails)
		print("launch_room_check: no launches: run in Orb's state (juggles are off in this data)")
		quit(0)
		return
	ok(a.seen.size() >= 100 and few[0] <= SHORT_MOST, "an enemy sent up is seen for under half a second in %.1f of a hundred (at most %.0f; without it %.1f; %d launches)" % [few[0], SHORT_MOST, few[1], a.seen.size()])
	ok(a.near > 1500 and 100.0 * a.low / maxf(a.near, 1.0) <= LOW_MOST, "near the ground the player is in the bottom third on %.1f%% of the ticks (at most %.0f)" % [100.0 * a.low / maxf(a.near, 1.0), LOW_MOST])
	ok(100.0 * a.small / n <= SMALL_MOST and a.least >= 45.0, "a standing body is under 60 px of 720 on %.1f%% of the ticks (at most %.0f), and never under 45 (%.0f), but for calm-sweep" % [100.0 * a.small / n, SMALL_MOST, a.least])
	ok(a.swept == 0 or a.least_swept >= CamParams.POC_SWEEP_R * VH - 0.1, "while calm-sweep has the picture out (%.1f%% of the ticks), a standing body is never under 35 px%s" % [100.0 * a.swept / n, " (%.1f)" % a.least_swept if a.swept > 0 else ""])
	ok(a.ticks > 0 and a.cut == 0, "the player's head and feet are in the picture on every one of %d ticks (cut on %d)" % [a.ticks, a.cut])
	ok(a.jolt <= JOLT, "the picture's pace changes by %.4f widths a tick at most (line %.3f)" % [a.jolt, JOLT])
	print("GOES OUT %.1f times a minute with it, %.1f without" % [arms[0].out[2] * 3600.0 / n, arms[1].out[2] * 3600.0 / maxf(arms[1].ticks, 1.0)])
	_same(2, "two players")
	print("launch_room_check: %s" % ("%d checks passed" % rows if failed == 0 else "%d of %d FAILED" % [failed, rows]))
	quit(1 if failed > 0 else 0)


func ok(c: bool, what: String) -> void:
	rows += 1
	failed += int(not c)
	print("%s %s" % ["ok  " if c else "FAIL", what])


## The match's setup: the planet the command line names, or none.
func _su(sd: int) -> Dictionary:
	var su: Dictionary = {"horde": true, "intro": false, "aiLevel": "medium", "v2": [true, true], "assists": [[], []]}
	var named: Dictionary = {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--planet="):
			named["planet"] = int(a.substr(9))
		elif a.begins_with("--size="):
			named["planetSize"] = a.substr(7)
		elif a.begins_with("--gen="):
			named["planetGen"] = int(a.substr(6))
	if named.is_empty():
		return WorldDefault.apply(su, sd, true)
	su.merge({"planet": 7, "touch": 3, "planetGen": 3, "planetSize": "medium"})
	su.merge(named, true)
	WorldStarts.data()["enabled"] = true
	var st: Dictionary = WorldStarts.baked(su)
	if not st.is_empty():
		su["arena"] = st.arena
	return su


func _setup(sd: int, two: bool) -> SimState:
	var S := SimCore.createSim()
	SimCore.newMatch(S, sd, {"p1": false, "p2": not two}, _su(sd))
	S.out.fx.clear()
	return S


func _fight(sd: int) -> void:
	var S: SimState = _setup(sd, false)
	print("FIGHT seed %d planet %s round %.0f, the player starts at %.0f on ground %.0f" % [sd, str(S.frame.seed) if S.frame != null else "none", SimConst.W, S.fighters[0].x, WorldTerrain.groundY(S, S.fighters[0].x)])
	juggles = juggles or S.jugOn
	var pad: Dictionary = {"n": 0, "want": 0, "hold": 0, "stick": Vector2.ZERO, "habit": "rest", "said": "rest", "last": 0}
	var rs: Array = []
	var last: Array = []
	var pan: Array = []
	for a in ARMS:
		var r: SplitRig = _rig(S, true)   # (calm-brawl on, as Orb's state has it)
		r.launch_room = a[1] and not OS.get_cmdline_user_args().has("--old")
		rs.append(r)
		last.append(null)
		pan.append(Vector2.ZERO)
	var up: Dictionary = {}   # body: for each arm [ticks seen, gone from the picture, by which edge]
	for t in range(5400):
		if S.horde.over != 0:
			break
		var P = S.fighters[0]
		var inp: SimIntent = _pad(S, 0, pad, t)
		P.hp = P.maxhp
		P.ki = maxf(P.ki, 60.0)
		SimCore.step(S, [inp, null, null, null, null])
		var ev: Array = S.out.fx.duplicate()
		S.out.fx.clear()
		S.out.feed.clear()
		for r in rs:
			r.step(S, VW, VH, ev)
		for k in range(SimHorde.seats, S.fighters.size()):
			var f = S.fighters[k]
			var by: int = 0 if f.hd == null or f.out or not DirFinish.sent(f) else DirHorde._tg(f, DirFinish.F_BY)
			if by % 8 != 1 or not (by / 8) in [DirFinish.UP, DirFinish.UP_AWAY]:
				if up.has(k):
					for i in range(rs.size()):
						var u: Array = up[k][i]
						arms[i].seen.append(u[0])
						if u[0] < HALF:
							var e: String = u[2] if u[1] else ("in the picture to its end" + (", out" if f.out else ""))
							arms[i].left[e] = int(arms[i].left.get(e, 0)) + 1
				up.erase(k)
				continue
			if not up.has(k):
				up[k] = []
				for i in range(rs.size()):
					up[k].append([0, false, ""])
			if DirFinish.held(f):
				continue
			for i in range(rs.size()):
				var at: Vector2 = DrawnPlace.at(rs[i].current(), 0, f.x, f.y, f.z, CamParams.CHEST)
				var u: Array = up[k][i]
				if not u[1] and (at.x < 0.0 or at.x > VW or at.y < 0.0 or at.y > VH):
					u[1] = true
					u[2] = "left" if at.x < 0.0 else ("right" if at.x > VW else ("top" if at.y < 0.0 else "bottom"))
				u[0] += int(not u[1])
		for i in range(rs.size()):
			var r: SplitRig = rs[i]
			var a: Dictionary = arms[i]
			if P.out or r.sep > 0.0 or r.solo_kind != "" or r.intro_active:
				last[i] = null
				continue
			var fr: SplitFrame = r.current()
			a.ticks += 1
			var tall: float = float(fr.cam_z[0]) * BH
			if r._csw_out and not OS.get_cmdline_user_args().has("--together"):   # (calm-sweep has the picture out, by its own word: its own least size, POC_SWEEP_R)
				a.swept += 1
				a.least_swept = minf(a.least_swept, tall)
			else:
				a.least = minf(a.least, tall)
			a.tall += tall
			a.small += int(tall < 60.0)
			a.tiny += int(tall < 48.0)
			_out(a.out, tall)
			var feet: float = DrawnPlace.at(fr, 0, P.x, P.y, P.z, 0.0).y
			var head: float = DrawnPlace.at(fr, 0, P.x, P.y, P.z, CamParams.BODY_H).y
			a.cut += int(feet > VH or head < 0.0)
			if P.y - WorldTerrain.groundY(S, P.x, P.z) < 2.0 * CamParams.BODY_H:
				a.near += 1
				a.low += int((feet + head) * 0.5 > VH * 2.0 / 3.0)
			var now := Vector3(fr.cam_x[0], fr.cam_y[0], fr.cam_z[0])
			if last[i] != null and not fr.cut:
				var v := Vector2(SimWrap.sdx(last[i].x, now.x), now.y - last[i].y) * now.z / VW
				a.jolt = maxf(a.jolt, (v - pan[i]).length())
				a.zoom = maxf(a.zoom, absf(log(now.z / last[i].z)))
				pan[i] = v
				a.way += v.length()
				a.still += int(v.length() < 1.0e-5 and absf(now.z / last[i].z - 1.0) < 1.0e-6)
			last[i] = now
	SimCore.dispose(S)


## Where the switch has no say, it changes nothing: the same picture tick for tick.
func _same(players: int, what: String) -> void:
	var S: SimState = _setup(3, players == 2)
	var a: SplitRig = _rig(S, true)
	var b: SplitRig = _rig(S, true)
	a.launch_room = true
	b.launch_room = false
	var pads: Array = []
	var one: Dictionary = {"n": 0, "want": 0, "hold": 0, "stick": Vector2.ZERO, "habit": "rest", "said": "rest", "last": 0}
	for s in range(players):
		var p = PC.Pad.new()
		p.seat = s
		p.seed = 93 + s
		pads.append(p)
	var st: Dictionary = {}
	var other := 0
	for t in range(1500):
		SimCore.step(S, PC._roam(S, pads, st, t, 3) if players == 2 else [_pad(S, 0, one, t), null, null, null, null])
		var ev: Array = S.out.fx.duplicate()
		S.out.fx.clear()
		S.out.feed.clear()
		a.step(S, VW, VH, ev)
		b.step(S, VW, VH, ev)
		other += int(a.current().cam_x != b.current().cam_x or a.current().cam_y != b.current().cam_y or a.current().cam_z != b.current().cam_z)
	ok(other == 0, "%s: the same picture as without it, tick for tick (1500 ticks, %d not)" % [what, other])
	SimCore.dispose(S)


## A scripted player who breaks the pack, juggles and ends every juggle with a finish straight up.
static func _pad(S: SimState, s: int, p: Dictionary, t: int) -> SimIntent:
	var i := SimIntent.new()
	var A = S.fighters[s]
	if A.out or A.hd.phase == 7:
		return i
	var k: int = S.horde.mark[s]
	var M = S.fighters[k]
	if M.out or M.hd.kind == 0:
		return i
	var dx: float = SimWrap.sdx(A.x, M.x)
	var dy: float = M.y - A.y
	var d: float = SimDetMath.hypot(dx, dy)
	if p.hold > 0:   # a held B
		p.hold -= 1
		i.sigHeld = p.hold > 0
		if p.said == "toward":
			p.stick.x = 1.0 if dx >= 0.0 else -1.0   # it stays toward the enemy, whichever side they're on by now
		i.mx = p.stick.x
		i.my = p.stick.y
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
		p.habit = HABITS[int(q * 977.0) % 3]
	if not DirHorde.jugOk(M) or d > 4.0 * BH:
		return i
	if p.n < p.want and not DirHorde._onGround(M):
		p.n += 1
		i.light = true
		return i
	var fw: float = 1.0 if dx >= 0.0 else -1.0
	p.stick = Vector2(0.0, 1.0)
	p.said = p.habit   # (the habit at the press: the partner's kill can change the next one while this blow still flies)
	i.sig = true
	i.sigHeld = true
	p.hold = [2, 2, 14, 32][(t / 35) % 4]
	i.mx = p.stick.x
	i.my = p.stick.y
	return i
