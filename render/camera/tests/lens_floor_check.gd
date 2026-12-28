extends SceneTree
## lens-floor (docs/camera/pending/lens-floor): the camera is never low over the ground the fighters fight on. Real Pile-Ons on the planets and starts players get, one
## rig without it and one with it on the same fight. Reads the sim, never writes it.
##   bash tools/godot-run.sh --headless --path . --script res://render/camera/tests/lens_floor_check.gd -- [--planets=7,4] [--size=big] [--ticks=3600] [--old]
## --dug measures from the ground as the hits left it, as the first cut did: the row about the staged hole must fail.
## --old leaves the second rig's switch off too: the row on low pictures and the row on the land under the lens must fail.

const Room = preload("res://render/camera/tests/launch_room_check.gd")   # (its scripted player: he breaks the pack and sends bodies up)
const VW := 1280.0
const VH := 720.0
const SHORT := 0.3        # body heights under the floor that count as low (less is the spring on its way)
const PART := 0.25        # the bar: at most this share of the low pictures there are without it
const JOLT := 0.094       # the most the picture's pace may change in a tick, widths (the EP's line for a throw)
const HOLE := 1.0         # body heights
const DEEP := 2.8         # ... of the staged one
const LIFT := 0.045       # the most the lift itself may move the picture in a tick, widths
const STILL := 60         # ticks into a shot from below by which the lift has gone

var failed := 0
var rows := 0
var n := 0
var low := [0, 0]
var inside := [0, 0]
var jolt := [0.0, 0.0]
var pace := [0.0, 0.0]
var feet := [0.0, 0.0]
var over := 0             # ticks the feet are lower than the bottom edge's margin with it and weren't without it
var tilt := 0
var other := 0            # ticks the camera's own picture (what it decides by) isn't the same
var shots := 0
var moved := 0
var lifted := 0
var most := 0.0
var holes := [0, 0]       # ticks the player is in a hole over HOLE deep and the picture has room to rise, and those the lens isn't over the land held from the ground before
var own_pace := 0.0
var fastest := "none"     # ... where that was, and how far the picture itself moved on that tick, with it and without
var scene := ""
var split_n := 0          # ticks with the picture split, and how much a half's pace changes there, without it and with it
var split_jolt := [0.0, 0.0]
var split_up := 0         # ... and those the lift moves the first half on
var hill := []            # the staged high ground: [from x, to x, how high], none when empty
var tight := 0            # ... ticks in such a hole when the player's feet are at the bottom edge's margin: it can't rise further
var lens_low := 1.0e9     # ... the lowest the lens gets over the ground before, with room


func _init() -> void:
	var ticks := 3600
	var planets: Array = [7, 4]
	var size := "big"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ticks="):
			ticks = int(a.get_slice("=", 1))
		elif a.begins_with("--planets="):
			planets = Array(a.get_slice("=", 1).split(",")).map(func(q): return int(q))
		elif a.begins_with("--size="):
			size = a.get_slice("=", 1)
	print("PLANETS %s, %s, new planets, Orb's start; %d ticks each" % [str(planets), size, ticks])
	CamPlaces.land_top_source = _land   # (headless there are no tiles, and the bake knows no hits)
	if OS.get_cmdline_user_args().has("--staged"):
		planets = []
	for p in planets:
		_fight(p, size, ticks)
	var m: float = maxf(n, 1.0)
	print("LIFTED on %.1f%% of %d ticks, by %.1f body heights at most; the picture's pace at most %.4f widths a tick, %.4f without" % [100.0 * lifted / m, n, most, pace[1], pace[0]])
	var staged: bool = OS.get_cmdline_user_args().has("--staged")   # (the staged rows alone: the fights and their rows are left out)
	if not staged:
		_fights_rows()
	_after(size, staged)


func _fights_rows() -> void:
	ok(n > 1000 and low[0] > n / 200, "without it the lens is low over the fighters' ground on %d of %d ticks (more than one in 200, or this check shows nothing)" % [low[0], n])
	ok(low[1] <= PART * low[0], "with it on %d (at most a quarter of that)" % low[1])
	ok(inside[1] == 0, "the lens is nearer than half a body height to the land under it on %d ticks (without it %d)" % [inside[1], inside[0]])
	print("IN HOLES over %.1f bh: %d ticks with room, %d with the feet at the margin; the lens at the lowest %.2f bh over the ground as it was, with room" % [HOLE, holes[0], tight, lens_low])
	ok(holes[1] == 0, "in the fights' own holes the lens is never nearer than half a body height to land held from the ground before the hit (%d of %d ticks)" % [holes[1], holes[0]])


func _after(size: String, staged: bool) -> void:
	_staged(4, size)
	_lifts(4, size)
	_flat()
	print("SPLIT on %d ticks of the fights" % split_n)
	_parted(4, size)
	ok(split_jolt[1] <= maxf(JOLT, split_jolt[0]), "in the split a half's pace changes by %.4f widths a tick at most (line %.3f; without it %.4f). It says what the lift adds in this one split; the second cut's camera passed it too, so it isn't proof that a fault would be caught" % [split_jolt[1], JOLT, split_jolt[0]])
	print("FASTEST LIFT: %s" % fastest)
	ok(own_pace > 0.0 and own_pace <= LIFT, "the lift moves the picture %.4f widths in a tick at most (line %.3f)" % [own_pace, LIFT])
	if staged:
		print("lens_floor_check --staged: %d of %d FAILED (not a pass of the check)" % [failed, rows])
		quit(1 if failed > 0 else 0)
		return
	ok(over == 0, "the player's feet are never lower than the bottom edge's margin for it (%d ticks; lowest %.3f of the height, %.3f without)" % [over, feet[1], feet[0]])
	ok(tilt == 0, "it never tilts the picture (%d ticks)" % tilt)
	ok(jolt[1] <= maxf(JOLT, jolt[0]), "the picture's pace changes by %.4f widths a tick at most (line %.3f; without it %.4f)" % [jolt[1], JOLT, jolt[0]])
	ok(other == 0, "the camera decides by the same picture as without it, tick for tick (%d not)" % other)
	ok(moved == 0, "a shot from below is as it was a second after it began (%d such ticks, %d not)" % [shots, moved])
	print("lens_floor_check: %s" % ("%d checks passed" % rows if failed == 0 else "%d of %d FAILED" % [failed, rows]))
	quit(1 if failed > 0 else 0)


## The lift asked straight, with a made picture: the lens 2 body heights lower than the rule wants over level ground. (Each of these three rows fails on the second cut.)
func _lifts(planet: int, size: String) -> void:
	var S: SimState = _setup(planet, size)
	for t in range(600):
		if t >= 90 and S.fighters.size() >= 4:
			break
		S.fighters[0].hp = S.fighters[0].maxhp
		SimCore.step(S, [SimIntent.new(), null, null, null, null])
	S.out.fx.clear()
	S.out.feed.clear()
	var r: SplitRig = _rig(S, true)
	for t in range(3):
		r.step(S, VW, VH, [])
	var bh: float = CamParams.BODY_H
	var pl: PackedFloat64Array = CamPlaces.frame_of(S)
	var P = S.fighters[0]
	var q = S.fighters[1]
	var x: float = P.x
	S.storeN = 0              # (the pack may have dug here: this ground has no holes; the match ends with this row)
	hill = [x, 0.0, 0.0]      # level ground everywhere, as high as the player's
	var level: float = _before(S, pl, x)
	hill = [x, level, 0.0]
	r.intro_active = false
	r._ov_kind = ""
	r._lf_low = false
	r._horde = false
	r._F = [P, q]
	var base: SplitFrame = r.current().duplicate()
	base.sep = 0.0
	base.pitch = 0.0
	for i in range(2):
		base.cam_x[i] = x
		base.cam_z[i] = 0.55
		base.tip[i] = 0.0
		base.focus_z[i] = 0.0
	var dist: float = 0.5 * VH / 0.55 / tan(deg_to_rad(15.0))
	var low: float = level + 0.10 * dist + 0.5 * bh - 2.0 * bh - 0.2 * VH / 0.55 - dist * dist / (2.0 * SimField.R)
	base.cam_y[0] = low
	base.cam_y[1] = low
	P.x = x
	P.y = level
	P.z = 0.0
	q.x = SimWrap.wrap(x + 200.0)
	q.y = level
	q.z = 0.0
	# 1. the player sinks out of the picture's lower edge and back: no jump, and nothing comes back while they are under it
	r.sep = 0.0
	r._cut_now = false
	r._lf_new = true
	var was: float = _up(r, S, base, 0)
	var start: float = was
	var jump := 0.0
	var back := 0.0
	for t in range(400):
		P.y = level - (12.0 * bh) * (t / 200.0 if t < 200 else (400 - t) / 200.0)
		var up: float = _up(r, S, base, 0)
		jump = maxf(jump, absf(up - was) * 0.55 / VW)
		if base.screen_pos(0, P.x, P.y, 0.0).y > VH:
			back = maxf(back, up)
		was = up
	P.y = level
	ok(start > 1.5 * bh and jump <= LIFT and back < 0.5 * bh, "a player sinks out of the picture and comes back: the lift, %.1f bh at the start, moves it %.4f widths in a tick at most (line %.3f), and is %.2f bh at most while they're under it" % [start / bh, jump, LIFT, back / bh])
	# 2. two players in one view, the enemy nearest the second on ground 2 body heights higher; then the halves apart and joined
	var seats: int = SimHorde.seats
	SimHorde.seats = 2
	r._horde = true
	var e = S.fighters[2]
	var near = S.fighters[3]      # ... and one by the first, on the level
	r._F = [P, q, e, near]
	near.x = SimWrap.wrap(x - 100.0)
	near.y = level
	near.z = 0.0
	r._F_out.fill(false)
	q.x = SimWrap.wrap(x + 500.0)
	e.x = SimWrap.wrap(x + 700.0)
	e.y = level + 2.0 * bh
	e.z = 0.0
	hill = [x, level, 2.0 * bh]
	base.cam_y[0] = low + 2.0 * bh
	base.cam_y[1] = low + 2.0 * bh
	r._lf_new = true
	was = _up(r, S, base, 0)
	var whole: float = was
	jump = 0.0
	for t in range(240):
		r.sep = clampf(minf(t, 180.0 - t) / 30.0, 0.0, 1.0)
		base.sep = r.sep
		var up: float = _up(r, S, base, 0)
		jump = maxf(jump, absf(up - was) * 0.55 / VW)
		was = up
	ok(absf(whole - 2.0 * bh) < 0.2 * bh and jump <= 0.012, "two players in one view, the enemy by the second on higher ground: the lift is %.2f bh for it (2 wanted); as the halves part and join it moves the picture %.4f widths in a tick at most (line 0.012)" % [whole / bh, jump])
	SimHorde.seats = seats
	# 3. a cut that isn't a relocation: the lift is where it should be on the cut's own tick
	r._horde = false
	r._F = [P, q]
	r.sep = 0.0
	base.sep = 0.0
	hill = [x, level, 0.0]
	base.cam_y[0] = low + 6.0 * bh
	base.cam_y[1] = low + 6.0 * bh
	r._lf_new = true
	_up(r, S, base, 0)
	base.cam_y[0] = low
	base.cam_y[1] = low
	r._cut_now = true
	var at_cut: float = _up(r, S, base, 0)
	r._cut_now = false
	var after: float = _up(r, S, base, 0)
	ok(at_cut > 1.5 * bh and absf(after - at_cut) < 1.0, "on a cut from high to low the lift is %.2f bh on the cut's own tick, and moves %.2f units on the next" % [at_cut / bh, after - at_cut])
	hill = []
	SimCore.dispose(S)


## What the rule adds to half i of a made picture.
func _up(r: SplitRig, S: SimState, base: SplitFrame, i: int) -> float:
	var f: SplitFrame = base.duplicate()
	r._lf_lift(S, f)
	return f.cam_y[i] - base.cam_y[i]


## A match on the flat strip, which has no planet frame: the rule asks nothing and nothing breaks (tools/gate.mjs fails a run with a script error).
func _flat() -> void:
	CamPlaces.land_top_source = Callable()
	var S := SimCore.createSim()
	SimCore.newMatch(S, 7, {"p1": false, "p2": true}, {"intro": false, "horde": true, "world": "arena"})   # (named: Orb's state draws a planet for a setup that names none)
	var none: bool = CamPlaces.frame_of(S).is_empty()
	var rs: Array = [_rig(S, false), _rig(S, true)]
	var off := 0
	for t in range(300):
		SimCore.step(S, [SimIntent.new(), null, null, null, null])
		var ev: Array = S.out.fx.duplicate()
		S.out.fx.clear()
		S.out.feed.clear()
		for r in rs:
			r.step(S, VW, VH, ev)
		off += int(absf(rs[0].current().cam_y[0] - rs[1].current().cam_y[0]) > 1.0e-6)
	SimCore.dispose(S)
	CamPlaces.land_top_source = _land
	ok(none and off == 0, "on the flat strip, with no planet under it (%s), the rule leaves every picture as it is (%d not)" % ["none" if none else "there is one: this row shows nothing", off])


## The player stands on the floor of a fresh hole DEEP deep, out of anybody's reach: the rule, and beside it the first cut's, which measured from that floor and must
## end up in the land. (The player is put there each tick: this is a picture of a place, not a fight.)
func _staged(planet: int, size: String) -> void:
	var S: SimState = _setup(planet, size)
	var rs: Array = [_rig(S, true), _rig(S, true)]
	rs[0].lf_dug = OS.get_cmdline_user_args().has("--dug")
	rs[1].lf_dug = true
	var P = S.fighters[0]
	var x: float = P.x
	var seen := 0
	var full := 0
	var bad: Array = [0, 0]
	var least: Array = [1.0e9, 1.0e9]
	var deep := 0.0
	for t in range(420):
		P.hp = P.maxhp
		SimCore.step(S, [SimIntent.new(), null, null, null, null])
		if t == 60:
			var q: PackedFloat64Array = CamPlaces.on_line(CamPlaces.frame_of(S), x)
			WorldStore.add(S, q[0], q[1], q[2], 6.0 * CamParams.BODY_H, DEEP * CamParams.BODY_H, 0.2, 1.0, 0, 0, S.T, 0)
		P.x = x
		P.z = 0.0
		P.y = CamPlaces.land_top(S, CamPlaces.frame_of(S), x, 0.0)
		P.vx = 0.0
		P.vy = 0.0
		P.state = "free"
		S.out.fx.clear()
		S.out.feed.clear()
		for r in rs:
			r.step(S, VW, VH, [])
		if t < 150 or rs[0].sep > 0.0 or rs[0].intro_active or rs[0].fold_active or rs[0]._ov_kind != "" or rs[0]._lf_low:
			continue
		seen += 1
		full += int(rs[0].current().screen_pos(0, P.x, P.y, float(P.z)).y / VH >= 1.0 - CamParams.WB_EDGE - 0.004)
		for i in range(2):
			var g: Vector3 = _lens(S, rs[i].current())
			deep = maxf(deep, g.z)
			least[i] = minf(least[i], g.y)
			bad[i] += int(g.y < CamParams.LF_HARD - 0.02)
	SimCore.dispose(S)
	ok(seen > 200 and deep > 2.0 and bad[0] == 0 and bad[1] > seen / 2, "standing in a hole %.1f bh deep the lens is never nearer than %.1f bh to land held from the ground before the hit: %d of %d ticks, at the least %.2f bh (measured from the hole's floor, as at first, %d of them, %.2f); the feet at the margin on %d" % [deep, CamParams.LF_HARD, bad[0], seen, least[0], bad[1], least[1], full])


func ok(c: bool, what: String) -> void:
	rows += 1
	failed += int(not c)
	print("%s %s" % ["ok  " if c else "FAIL", what])


## A match as the game starts one: the planet, its generation and its first start, as main.gd sets them.
func _setup(planet: int, size: String, pack: bool = true) -> SimState:
	var su: Dictionary = {"horde": pack, "intro": false, "aiLevel": "medium", "v2": [true, true], "assists": [[], []], "planet": planet, "touch": 3, "planetGen": 3, "planetSize": size}
	WorldStarts.data()["enabled"] = true
	var st: Dictionary = WorldStarts.baked(su)
	if not st.is_empty():
		su["arena"] = st.arena
	var S := SimCore.createSim()
	SimCore.newMatch(S, 90 + planet, {"p1": false, "p2": pack}, su)
	S.out.fx.clear()
	print("FIGHT planet %d, generation %d, %.0f round, start %s" % [planet, int(S.frame.gen) if S.frame != null else -1, SimConst.W, "from the game's list" if not st.is_empty() else "NOT from the game's list"])
	return S


func _rig(S: SimState, on: bool) -> SplitRig:
	var r := SplitRig.new()
	r.split_share = float(CamPlaces.data().get("splitShare", 0.0))
	r.flat_mode = CamPlaces.flat_mode()
	r.flash_reduced = true
	r.pile_calm = true
	r.whole_body = true
	r.lens_floor = on
	r.lens_floor_low = false
	r.lf_dug = OS.get_cmdline_user_args().has("--dug")
	r.near_ground = false
	r.test_human_slot = -2
	r.reset(S, VW, VH)
	return r


func _fight(planet: int, size: String, ticks: int) -> void:
	scene = "planet %d's fight" % planet
	var S: SimState = _setup(planet, size)
	var pad: Dictionary = {"n": 0, "want": 0, "hold": 0, "stick": Vector2.ZERO, "habit": "rest", "said": "rest", "last": 0}
	var old: bool = OS.get_cmdline_user_args().has("--old")
	var rs: Array = [_rig(S, false), _rig(S, not old)]
	var last: Array = [null, null]
	var pan: Array = [Vector2.ZERO, Vector2.ZERO]
	var shot := 0
	var halves: Array = [[null, null], [null, null]]   # the split's halves: [rig][half], the pace a tick ago
	for t in range(ticks):
		if S.horde.over != 0:
			break
		var P = S.fighters[0]
		var inp: SimIntent = Room._pad(S, 0, pad, t)
		P.hp = P.maxhp
		P.ki = maxf(P.ki, 60.0)
		SimCore.step(S, [inp, null, null, null, null])
		var ev: Array = S.out.fx.duplicate()
		S.out.fx.clear()
		S.out.feed.clear()
		for r in rs:
			r.step(S, VW, VH, ev)
		var a: SplitFrame = rs[0].current()
		var b: SplitFrame = rs[1].current()
		var ca: SplitFrame = rs[0]._cur
		var cb: SplitFrame = rs[1]._cur
		for i in range(2):
			other += int(absf(SimWrap.sdx(ca.cam_x[i], cb.cam_x[i])) > 0.001 or absf(ca.cam_y[i] - cb.cam_y[i]) > 0.001 or absf(ca.cam_z[i] - cb.cam_z[i]) > 1.0e-7)
		tilt += int(a.pitch != b.pitch)
		if rs[0]._lf_low:
			shot += 1
			if shot > STILL:
				shots += 1
				moved += int(absf(a.cam_y[0] - b.cam_y[0]) > 0.5)
		else:
			shot = 0
		_halves(rs, halves, t)
		if P.out or a.sep > 0.0 or rs[0].intro_active or rs[0].fold_active or rs[0]._ov_kind != "" or rs[0]._lf_low or t < 30:
			last = [null, null]
			continue
		n += 1
		var up: float = (b.cam_y[0] - a.cam_y[0]) / CamParams.BODY_H
		lifted += int(up > 0.05)
		most = maxf(most, up)
		var f: Array = [0.0, 0.0]
		for q in range(2):
			var fr: SplitFrame = [a, b][q]
			var g: Vector3 = _lens(S, fr)
			f[q] = fr.screen_pos(0, P.x, P.y, float(P.z)).y / VH
			var full: bool = f[q] >= 1.0 - CamParams.WB_EDGE - 0.004   # (the feet at the margin: it goes no higher)
			low[q] += int(g.x < CamParams.LF_OVER - SHORT and not full)
			inside[q] += int(g.y < CamParams.LF_HARD - 0.02 and not full)
			if q == 1 and g.z > HOLE:
				if full:
					tight += 1
				else:
					holes[0] += 1
					holes[1] += int(g.y < CamParams.LF_HARD - 0.02)
					lens_low = minf(lens_low, g.x + CamParams.LF_SLOPE * 0.5 * VH / float(fr.cam_z[0]) / tan(deg_to_rad(15.0)) / CamParams.BODY_H)
			feet[q] = maxf(feet[q], f[q])
			var now := Vector3(fr.cam_x[0], fr.cam_y[0], fr.cam_z[0])
			if last[q] != null and not fr.cut:
				var v := Vector2(SimWrap.sdx(last[q].x, now.x), now.y - last[q].y) * now.z / VW
				jolt[q] = maxf(jolt[q], (v - pan[q]).length())
				pace[q] = maxf(pace[q], v.length())
				pan[q] = v
			else:
				pan[q] = Vector2.ZERO
			last[q] = now
		over += int(f[1] > 1.0 - CamParams.WB_EDGE + 0.002 and f[1] > f[0] + 0.001)
	SimCore.dispose(S)


## How far the lift itself moved each half shown, by the frame the display draws from (the split's own ticks and the handover from one half to the one view included),
## and how much each half's pace changed.
func _halves(rs: Array, halves: Array, t: int) -> void:
	var a: SplitFrame = rs[0].current()
	var b: SplitFrame = rs[1].current()
	for i in range(2 if b.sep > 0.001 else 1):
		if b.cut or t < 30:
			continue
		var was_up: float = rs[1]._prev.cam_y[i] - rs[0]._prev.cam_y[i]
		var by: float = (b.cam_y[i] - a.cam_y[i] - was_up) * float(b.cam_z[i]) / VW
		if absf(by) > own_pace:
			own_pace = absf(by)
			fastest = "%s, tick %d, half %d, parted %.2f: the lift %+.4f widths; the picture %+.4f up or down with it, %+.4f without" % [scene, t, i, b.sep, by, (b.cam_y[i] - rs[1]._prev.cam_y[i]) * float(b.cam_z[i]) / VW, (a.cam_y[i] - rs[0]._prev.cam_y[i]) * float(a.cam_z[i]) / VW]
	if a.sep > 0.001 and t >= 30:
		split_n += 1
		split_up += int(absf(b.cam_y[0] - a.cam_y[0]) > 0.2 * CamParams.BODY_H)
	for q in range(2):
		var fs: SplitFrame = [a, b][q]
		var pf: SplitFrame = rs[q]._prev
		for i in range(2):
			if t < 30 or pf == null or fs.sep <= 0.001 or pf.sep <= 0.001 or fs.cut:
				halves[q][i] = null
				continue
			var hv := Vector2(SimWrap.sdx(pf.cam_x[i], fs.cam_x[i]), fs.cam_y[i] - pf.cam_y[i]) * float(fs.cam_z[i]) / VW
			if halves[q][i] != null:
				split_jolt[q] = maxf(split_jolt[q], (hv - halves[q][i]).length())
			halves[q][i] = hv


## One on one, the player on the floor of a fresh hole: the other goes away along the line until the picture parts, stays, and comes back. Both rigs watch it.
func _parted(planet: int, size: String) -> void:
	scene = "the staged split"
	var S: SimState = _setup(planet, size, false)
	var rs: Array = [_rig(S, false), _rig(S, true)]
	var halves: Array = [[null, null], [null, null]]
	var P = S.fighters[0]
	var q = S.fighters[1]
	var x: float = P.x
	var h := 0.0
	var whole := false
	for t in range(900):
		P.hp = P.maxhp
		q.hp = q.maxhp
		SimCore.step(S, [SimIntent.new(), SimIntent.new()])
		var pl: PackedFloat64Array = CamPlaces.frame_of(S)
		if t == 60:
			var o: PackedFloat64Array = CamPlaces.on_line(pl, x)
			WorldStore.add(S, o[0], o[1], o[2], 6.0 * CamParams.BODY_H, DEEP * CamParams.BODY_H, 0.2, 1.0, 0, 0, S.T, 0)
		var go: float = 1.0 if t >= 150 and t < 400 else (-1.0 if t >= 550 and t < 800 else 0.0)
		var way: float = 300.0 + 28.0 * (clampf(t - 150, 0, 250) - clampf(t - 550, 0, 250))
		P.x = x
		P.y = CamPlaces.land_top(S, pl, x, 0.0)
		P.vx = 0.0
		q.x = SimWrap.wrap(x + way)
		var land: float = CamPlaces.land_top(S, pl, q.x, 0.0)
		h = land if t < 2 else maxf(land, h + 0.1 * (land - h))
		q.y = h
		q.vx = go * 28.0 * 60.0
		for f in [P, q]:
			f.z = 0.0
			f.vy = 0.0
			f.state = "free"
		S.out.fx.clear()
		S.out.feed.clear()
		for r in rs:
			r.step(S, VW, VH, [])
		_halves(rs, halves, t)
		whole = rs[1].current().sep <= 0.001
	SimCore.dispose(S)
	print("PARTED on %d ticks, the player's half lifted on %d of them; %s at the end" % [split_n, split_up, "one picture" if whole else "still parted"])
	ok(split_n > 120 and split_up > split_n / 2 and whole, "one on one with the player in a hole the picture parts (%d ticks, more than 120), the lift is on there (%d, more than half) and it joins again, or the split's rows show nothing" % [split_n, split_up])


## How far the lens of the one view stands over the player's ground (as it was before any hit) beyond LF_SLOPE of its distance, and over the land right under it (no
## higher there than LF_CEIL over the line's ground before any hit), and how deep the hole at the player is, body heights. Its own sums, not the rig's.
func _lens(S: SimState, fr: SplitFrame) -> Vector3:
	var pl: PackedFloat64Array = CamPlaces.frame_of(S)
	var z: float = fr.cam_z[0]
	var dist: float = 0.5 * VH / z / tan(deg_to_rad(15.0))
	var p: float = deg_to_rad(fr.pitch_of(0))
	var far: float = dist * cos(p) + fr.focus_z[0]
	var eye: float = fr.cam_y[0] + 0.2 * VH / z + dist * sin(p) + SimField.R / cos(far / SimField.R) - SimField.R   # (the planet's curve falls away under it)
	var ground: float = 1.0e9
	var line: float = 1.0e9
	for c in [-96.0, -48.0, 0.0, 48.0, 96.0]:
		ground = minf(ground, _before(S, pl, S.fighters[0].x + c))
		line = minf(line, _before(S, pl, fr.cam_x[0] + c))
	var under: float = minf(CamPlaces.land_top(S, pl, SimWrap.wrap(fr.cam_x[0]), far), line + CamParams.LF_CEIL * CamParams.BODY_H)
	var hole: float = _before(S, pl, S.fighters[0].x) - CamPlaces.land_top(S, pl, S.fighters[0].x, 0.0)
	return Vector3(eye - ground - CamParams.LF_SLOPE * dist, eye - under, hole) / CamParams.BODY_H


## The land as it lies, hits and all, or the sea over it, x along the line and z toward the camera.
func _land(S: SimState, f: PackedFloat64Array, x: float, z: float) -> float:
	var q: PackedFloat64Array = CamPlaces.on_line(f, x)
	var sv: Vector3 = CamPlaces.side(f)
	var c: float = cos(z / CamPlaces.radius())
	var s: float = sin(z / CamPlaces.radius())
	var d: Array = [q[0] * c + sv.x * s, q[1] * c + sv.y * s, q[2] * c + sv.z * s]
	if hill.size() == 3:   # (staged: level ground, higher from 600 units along the line on)
		return float(hill[1]) + (float(hill[2]) if SimWrap.sdx(float(hill[0]), x) > 600.0 else 0.0) if float(hill[1]) != 0.0 else _lies(S, d)
	return _lies(S, d)


func _lies(S: SimState, d: Array) -> float:
	return maxf(SimField.heightOf(S.frame.seed, S.frame.gen, 1, d[0], d[1], d[2]) + (WorldStore.heightDelta(S, d[0], d[1], d[2]) if int(S.storeN) > 0 else 0.0), 0.0)


## The land at a place of the line before any hit, where one has dug it; the land as it lies elsewhere. Never under the water that fills a hole.
func _before(S: SimState, pl: PackedFloat64Array, x: float) -> float:
	var at: float = SimWrap.wrap(x)
	var y: float = CamPlaces.land_top(S, pl, at, 0.0)
	var q: PackedFloat64Array = CamPlaces.on_line(pl, at)
	return y if int(S.storeN) == 0 or WorldStore.heightDelta(S, q[0], q[1], q[2]) >= -1.0 else maxf(y, WorldWater.builtCol(S, int(roundf(at / SimConst.COL)) % SimConst.NC))
