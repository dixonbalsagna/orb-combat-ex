extends SceneTree
## crater-tip (docs/camera/pending/crater-tip): a player down in a hole whom the land in front hides is shown again by one eased tip of the picture. Two rigs on the same
## match, one without it. Reads the sim's match; the staged part puts the player in a place each tick. Never writes the sim otherwise.
##   bash tools/godot-run.sh --headless --path . --script res://render/camera/tests/crater_tip_check.gd -- [--planets=7,4] [--size=big] [--ticks=1800] [--off]
## --off leaves the second rig's switch off too: the rows on seeing the player and on the one tip must fail.

const VW := 1280.0
const VH := 720.0
const DEEP := 2.8          # body heights: the staged hole
const SEEN := 60           # ticks: hidden no longer than this running with it
const HID := 200           # ... and at least this long without it, or the stage shows nothing
const PACE := 0.376        # degrees a tick: the whole tilt's fastest
const APART := 120         # ticks between one tip's end and the next

var failed := 0
var rows := 0
var front := ""            # the staged land in front of the hole: "open" (all of it low), "shut" (a bank, 8 to 14 body heights out), "" as it lies


func _init() -> void:
	var ticks := 1800
	var planets: Array = [7, 4]
	var size := "big"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ticks="):
			ticks = int(a.get_slice("=", 1))
		elif a.begins_with("--planets="):
			planets = Array(a.get_slice("=", 1).split(",")).map(func(q): return int(q))
		elif a.begins_with("--size="):
			size = a.get_slice("=", 1)
	print("PLANETS %s, %s, new planets, Orb's start" % [str(planets), size])
	CamPlaces.land_top_source = _land   # (headless there are no tiles, and the bake knows no hits)
	_staged(planets[planets.size() - 1], size)
	for p in planets:
		_fight(p, size, ticks)
	_flat()
	print("crater_tip_check: %s" % ("%d checks passed" % rows if failed == 0 else "%d of %d FAILED" % [failed, rows]))
	quit(1 if failed > 0 else 0)


func ok(c: bool, what: String) -> void:
	rows += 1
	failed += int(not c)
	print("%s %s" % ["ok  " if c else "FAIL", what])


func _staged(planet: int, size: String) -> void:
	var S: SimState = _setup(planet, size)
	var rs: Array = [_rig(S, false), _rig(S, not OS.get_cmdline_user_args().has("--off"))]
	var P = S.fighters[0]
	var x: float = P.x
	var pl: PackedFloat64Array = CamPlaces.frame_of(S)
	var before: float = CamPlaces.land_before(S, x)
	var run: Array = [0, 0]
	var most: Array = [0, 0]
	var skipped := 0
	var blinks := 0.0
	var other := 0
	var pace := 0.0
	var last := NAN
	var tip_was := 0.0
	var starts: Array = []
	var ends: Array = []
	var top := 0.0
	var early := 0.0           # the tip while the player is out of the hole and it has had time to go
	for t in range(1100):
		P.hp = P.maxhp
		SimCore.step(S, [SimIntent.new(), null, null, null, null])
		if t == 60:
			var q: PackedFloat64Array = CamPlaces.on_line(pl, x)
			WorldStore.add(S, q[0], q[1], q[2], 6.0 * CamParams.BODY_H, DEEP * CamParams.BODY_H, 0.2, 1.0, 0, 0, S.T, 0)
		var inside: bool = t < 640 or t >= 700
		# open until 150; five blinks of 9 ticks; shut from 340 on
		front = "shut" if t >= 340 or (t >= 150 and t < 325 and (t - 150) % 35 < 9) else "open"
		P.x = x
		P.z = 0.0
		P.y = CamPlaces.land_top(S, pl, x, 0.0) if inside else before
		P.vx = 0.0
		P.vy = 0.0
		P.state = "free"
		S.out.fx.clear()
		S.out.feed.clear()
		for r in rs:
			r.step(S, VW, VH, [])
		var a: SplitFrame = rs[0].current()
		var b: SplitFrame = rs[1].current()
		other += _apart(rs[0]._cur, rs[1]._cur)
		var tip: float = b.tip[0] - a.tip[0]
		if not is_nan(last) and not b.cut and (tip != 0.0 or tip_was != 0.0):
			pace = maxf(pace, absf(b.pitch_of(0) - last) - maxf(absf(a.pitch_of(0) - (last - tip_was)) - PACE, 0.0))
		last = b.pitch_of(0)
		if tip > 0.0 and tip_was == 0.0:
			starts.append(t)
		if tip == 0.0 and tip_was > 0.0:
			ends.append(t)
		tip_was = tip
		top = maxf(top, tip)
		if t < 340:
			blinks = maxf(blinks, tip)
		if a.sep > 0.0 or rs[0].intro_active or rs[0].fold_active or rs[0]._ov_kind != "" or rs[0]._lf_low:
			skipped += 1
			continue
		if t >= 340 and t < 640:
			for i in range(2):
				run[i] = run[i] + 1 if _hidden(S, rs[i].current(), before) else 0
				most[i] = maxi(most[i], run[i])
	SimCore.dispose(S)
	front = ""
	print("STAGED: tips begin at %s, end at %s, %.1f degrees at most; %d ticks with another shot on" % [str(starts), str(ends), top, skipped])
	ok(most[0] >= HID and most[1] <= SEEN, "in a hole %.1f bh deep with a bank in front the player is hidden from the waist up for %d ticks running at most (line %d; without the tip %d)" % [DEEP, most[1], SEEN, most[0]])
	ok(starts.size() >= 1 and starts.filter(func(q): return q < 640).size() == 1, "one tip for one stay in the hole (%d)" % starts.filter(func(q): return q < 640).size())
	ok(blinks == 0.0, "five blinks of 9 ticks bring none (%.2f degrees at most)" % blinks)
	ok(ends.size() >= 1 and ends[0] >= 640 and ends[0] <= 740, "it lets go once the player is out: gone at tick %s, the player out at 640" % (str(ends[0]) if ends.size() else "never"))
	ok(starts.size() >= 2 and ends.size() >= 1 and starts[1] - ends[0] >= APART, "back in the hole at once, the next begins %s ticks after the first has gone (line %d)" % [str(starts[1] - ends[0]) if starts.size() >= 2 and ends.size() else "no", APART])
	ok(pace > 0.0 and pace <= PACE + 1.0e-6, "the whole tilt goes %.4f degrees a tick at most with it (line %.3f)" % [pace, PACE])
	ok(other == 0, "the camera decides by the same picture as without it, tick for tick (%d not)" % other)


## A real fight, the land as it lies: how often it comes, printed; and the same two promises.
func _fight(planet: int, size: String, ticks: int) -> void:
	var Room = load("res://render/camera/tests/launch_room_check.gd")   # (its scripted player)
	var S: SimState = _setup(planet, size)
	var pad: Dictionary = {"n": 0, "want": 0, "hold": 0, "stick": Vector2.ZERO, "habit": "rest", "said": "rest", "last": 0}
	var rs: Array = [_rig(S, false), _rig(S, true)]
	var other := 0
	var pace := 0.0
	var last := NAN
	var tip_was := 0.0
	var tips := 0
	var n := 0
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
		n += 1
		var a: SplitFrame = rs[0].current()
		var b: SplitFrame = rs[1].current()
		other += _apart(rs[0]._cur, rs[1]._cur)
		var tip: float = b.tip[0] - a.tip[0]
		tips += int(tip > 0.0 and tip_was == 0.0)
		if not is_nan(last) and not b.cut and (tip != 0.0 or tip_was != 0.0):
			pace = maxf(pace, absf(b.pitch_of(0) - last) - maxf(absf(a.pitch_of(0) - (last - tip_was)) - PACE, 0.0))
		last = b.pitch_of(0)
		tip_was = tip
	SimCore.dispose(S)
	ok(n > 600 and other == 0 and pace <= PACE + 1.0e-6, "planet %d, %d ticks of a real fight: %d tips, the whole tilt %.4f degrees a tick at most with one on, the camera's own picture the same but on %d%s" % [planet, n, tips, pace, other, "" if tips > 0 else ". (No tip came: this row says the switch leaves such a fight alone, nothing about a tip)"])


## The flat strip has no planet frame: no tip, and nothing breaks (tools/gate.mjs fails a run with a script error).
func _flat() -> void:
	CamPlaces.land_top_source = Callable()
	var S := SimCore.createSim()
	SimCore.newMatch(S, 7, {"p1": false, "p2": true}, {"intro": false, "horde": true, "world": "arena"})   # (named: Orb's state draws a planet for a setup that names none)
	var none: bool = CamPlaces.frame_of(S).is_empty()
	var r: SplitRig = _rig(S, true)
	var on := 0
	for t in range(300):
		SimCore.step(S, [SimIntent.new(), null, null, null, null])
		var ev: Array = S.out.fx.duplicate()
		S.out.fx.clear()
		S.out.feed.clear()
		r.step(S, VW, VH, ev)
		on += int(r._ct_up[0] != 0.0 or r._ct_up[1] != 0.0)
	SimCore.dispose(S)
	CamPlaces.land_top_source = _land
	ok(none and on == 0, "on the flat strip, with no planet under it (%s), no tip (%d ticks)" % ["none" if none else "there is one: this row shows nothing", on])


## 1 when two of the camera's own pictures differ.
func _apart(p: SplitFrame, q: SplitFrame) -> int:
	for i in range(2):
		if absf(SimWrap.sdx(p.cam_x[i], q.cam_x[i])) > 0.001 or absf(p.cam_y[i] - q.cam_y[i]) > 0.001 or absf(p.cam_z[i] - q.cam_z[i]) > 1.0e-7 or absf(p.pitch_of(i) - q.pitch_of(i)) > 1.0e-6:
			return 1
	return 0


## Whether the land in front covers the player's waist in the one view, walked in 120 steps along the straight line to the lens on the round planet. Its own sums, not the rig's.
func _hidden(S: SimState, fr: SplitFrame, before: float) -> bool:
	var pl: PackedFloat64Array = CamPlaces.frame_of(S)
	var P = S.fighters[0]
	var R: float = CamPlaces.radius()
	var z: float = fr.cam_z[0]
	var dist: float = 0.5 * VH / z / tan(deg_to_rad(15.0))
	var p: float = deg_to_rad(fr.pitch_of(0))
	var lens := Vector2(dist * cos(p) + fr.focus_z[0], R + fr.cam_y[0] + 0.2 * VH / z + dist * sin(p))   # (depth, height over the planet's middle)
	var a0: float = float(P.z) / R
	var w := Vector2((R + P.y + 38.0) * sin(a0), (R + P.y + 38.0) * cos(a0))
	for k in range(1, 120):
		var at: Vector2 = w.lerp(lens, k / 120.0)
		var deep: float = atan2(at.x, at.y) * R
		if deep <= 1.0:
			continue
		var land: float = minf(CamPlaces.land_top(S, pl, SimWrap.wrap(P.x + SimWrap.sdx(P.x, fr.cam_x[0]) * k / 120.0), deep), before + minf(0.10 * deep, 0.9 * CamParams.BODY_H))
		if at.length() - R < land:
			return true
	return false


## The land as it lies, hits and all, or the sea over it; in front of the staged hole as `front` says.
func _land(S: SimState, f: PackedFloat64Array, x: float, z: float) -> float:
	var q: PackedFloat64Array = CamPlaces.on_line(f, x)
	var sv: Vector3 = CamPlaces.side(f)
	var c: float = cos(z / CamPlaces.radius())
	var s: float = sin(z / CamPlaces.radius())
	var d: Array = [q[0] * c + sv.x * s, q[1] * c + sv.y * s, q[2] * c + sv.z * s]
	var y: float = maxf(SimField.heightOf(S.frame.seed, S.frame.gen, 1, d[0], d[1], d[2]) + (WorldStore.heightDelta(S, d[0], d[1], d[2]) if int(S.storeN) > 0 else 0.0), 0.0)
	if front == "" or z <= 1.0:
		return y
	var ground: float = CamPlaces.land_before(S, x)
	if front == "shut" and z >= 8.0 * CamParams.BODY_H and z <= 14.0 * CamParams.BODY_H:
		return ground + 3.0 * CamParams.BODY_H
	return ground - 6.0 * CamParams.BODY_H


## A match as the game starts one: the planet, its generation and its first start, as main.gd sets them.
func _setup(planet: int, size: String) -> SimState:
	var su: Dictionary = {"horde": true, "intro": false, "aiLevel": "medium", "v2": [true, true], "assists": [[], []], "planet": planet, "touch": 3, "planetGen": 3, "planetSize": size}
	WorldStarts.data()["enabled"] = true
	var st: Dictionary = WorldStarts.baked(su)
	if not st.is_empty():
		su["arena"] = st.arena
	var S := SimCore.createSim()
	SimCore.newMatch(S, 90 + planet, {"p1": false, "p2": true}, su)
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
	r.lens_floor = true
	r.lens_floor_low = false
	r.near_ground = false
	r.crater_tip = on
	r.test_human_slot = -2
	r.reset(S, VW, VH)
	return r
