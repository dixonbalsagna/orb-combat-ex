extends SceneTree
## swing-still (docs/camera/pending/swing-still): with Reduce flashing on, a fight outside a Pile-On keeps its picture level and centred while the planet turns
## under it, and nothing else about the picture changes. Two cameras watch the same real fights, one with the switch and one without.
##   bash tools/godot-run.sh --headless --path . --script res://render/camera/tests/swing_still_check.gd -- [--old]
## --old asks the same with the switch off: it must fail. It needs Orb's state (the planet turns there).
const VW := 1280.0
const VH := 720.0
const TICKS := 3000
const NEAR := 0.1       # px at 720p: closer than this is the same place (the most in Orb's state is 0.003, on main's data 0.04)
const FIGHTS: Array = [[18, 3, 12345], [6, 2, 12345], [7, 1, 2], [11, 1, 3]]   # planet, touch-down, seed
var old := false
var failed := 0
var rows := 0
var flights := 0


func ok(c: bool, what: String) -> void:
	rows += 1
	failed += int(not c)
	print("%s %s" % ["ok  " if c else "FAIL", what])


func _rig(S: SimState, still: bool, reduced: bool) -> SplitRig:
	var r := SplitRig.new()
	r.split_share = float(CamPlaces.data().get("splitShare", 0.0))
	r.flat_mode = CamPlaces.flat_mode()
	r.swing_view = CamPlaces.piece("swingView")   # (the pieces the game sets, as it does)
	r.peak_launch = CamPlaces.piece("peakLaunch")
	r.launch_director = CamPlaces.piece("launchDirector")
	r.close_brawl = CamPlaces.piece("closeBrawl")
	r.readable = CamPlaces.piece("readable")
	r.follow_through = CamPlaces.piece("followThrough")
	r.flight_reveal = CamPlaces.piece("flightReveal")
	r.flash_reduced = reduced
	r.swing_still = still
	r.test_human_slot = -2
	r.reset(S, VW, VH)
	return r


func _init() -> void:
	old = OS.get_cmdline_user_args().has("--old")
	var j = JSON.parse_string(FileAccess.get_file_as_string("res://data/director/swing.json"))
	if not CamPlaces.piece("swingView") or not (j is Dictionary) or not bool(j.get("enabled", false)):
		print("swing_still_check: FAILED to start: it needs Orb's state (node tools/orb-state.mjs .): the planet doesn't turn in this data")
		quit(2)
		return
	for f in FIGHTS:
		_fight(f[0], f[1], f[2])
	ok(flights >= 100, "a fighter was in the air from a throw or a launch on %d of the ticks compared, over all the fights (at least 100)" % flights)
	_same("Reduce flashing off, one on one", false, false)
	_same("a Pile-On, Reduce flashing on", true, true)
	_switched()
	print("swing_still_check: %s" % ("%d checks passed" % rows if failed == 0 else "%d of %d FAILED" % [failed, rows]))
	quit(1 if failed > 0 else 0)


func _setup(planet: int, touch: int, sd: int, horde: bool) -> SimState:
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, sd, {"p1": false, "p2": true}, {"planet": planet, "touch": touch, "planetGen": 3, "intro": false, "horde": horde})
	S.dt = SplitRig.DT
	return S


## Player one as in the brawl film: into reach, the light tapped, a heavy every 96 ticks.
func _press(S: SimState, t: int) -> Array:
	var i := SimIntent.new()
	var dx: float = SimWrap.sdx(S.fighters[0].x, S.fighters[1].x)
	i.mode = 0
	i.mx = signf(dx) if absf(dx) > 90.0 else 0.0
	i.heavy = t >= 20 and t % 96 == 0
	i.light = t >= 20 and t % 96 >= 12 and t % 6 == 0
	return [i, null]


func _tick(S: SimState, inp: Array, rigs: Array) -> void:
	for f in S.fighters:
		f.hp = f.maxhp
		f.ki = maxf(f.ki, 60.0)
	SimCore.step(S, inp)
	var ev: Array = S.out.fx.duplicate()
	S.out.fx.clear()
	S.out.feed.clear()
	for r in rigs:
		r.step(S, VW, VH, ev)


## How far apart two pictures are, px at 720p: the place and the size of each view.
func _apart(p: SplitFrame, q: SplitFrame) -> float:
	var off := 0.0
	for i in range(2):
		if p.active[i] or q.active[i]:
			off = maxf(off, maxf(maxf(absf(SimWrap.sdx(p.cam_x[i], q.cam_x[i])), absf(p.cam_y[i] - q.cam_y[i])) * q.cam_z[i], absf(p.cam_z[i] / q.cam_z[i] - 1.0) * VW * 0.5))
	return off


## Whether a fighter is cut: his head or his feet outside every pane that shows him.
func _cut(f: SplitFrame, S: SimState, k: int) -> bool:
	for i in range(2):
		if f.active[i] and (f.sep <= 0.001 or i == k):
			var o = S.fighters[k]
			var head: Vector2 = DrawnPlace.at(f, i, o.x, o.y, o.z, CamParams.BODY_H)
			var foot: Vector2 = DrawnPlace.at(f, i, o.x, o.y, o.z, 0.0)
			if head.x >= 0.0 and head.x <= VW and head.y >= 0.0 and foot.y <= VH:
				return false
	return true


func _fight(planet: int, touch: int, sd: int) -> void:
	var S: SimState = _setup(planet, touch, sd, false)
	var a: SplitRig = _rig(S, not old, true)
	var b: SplitRig = _rig(S, false, true)
	var turned := 0
	var shot := 0
	var mine := 0
	var level := 0
	var other := 0
	var worst := 0.0
	var lean := 0.0
	var size := 0.0
	var parts := 0
	var cut: Array = [0, 0]
	var walk: Array = [0.0, 0.0]
	var was: Array = [0.0, 0.0]
	for t in range(TICKS):
		_tick(S, _press(S, t), [a, b])
		var p: SplitFrame = a.current()
		var q: SplitFrame = b.current()
		turned += int(absf(b.swing_deg) > 0.5)
		mine += int(a.swing_gesture > 0.0 or a.swing_angle != 0.0)
		parts += int(absf(p.sep - q.sep) > 1.0e-9)
		if b.swing_gesture > 0.0:
			shot += 1
			size = maxf(size, absf(p.cam_z[0] / q.cam_z[0] - 1.0))
		else:
			level += 1
			var off: float = _apart(p, q)
			worst = maxf(worst, off)
			other += int(off > NEAR)
			lean = maxf(lean, absf(p.pitch - q.pitch))
			flights += int(S.fighters[0].state == "launched" or S.fighters[1].state == "launched")
		for r in range(2):
			var f: SplitFrame = [p, q][r]
			cut[r] += int(_cut(f, S, 0)) + int(_cut(f, S, 1))
			walk[r] += absf(f.pitch - was[r])
			was[r] = f.pitch
	var who := "planet %d, touch-down %d" % [planet, touch]
	ok(turned > 20 and shot > 60 and mine == 0, "%s: the planet turns on %d ticks; the picture tilts and leans for it on %d (0), against %d without the switch" % [who, turned, mine, shot])
	ok(walk[0] < walk[1] - 7.0, "%s: ... it tilts %.0f degrees in all, up and down, against %.0f" % [who, walk[0], walk[1]])
	ok(level > 1000 and other == 0, "%s: ... whenever today's picture is level too, the view stands in the same place at the same size, tick for tick, throws and all (%d ticks, %d not; at most %.4f px apart, line %.1f)" % [who, level, other, worst, NEAR])
	# (the slow tilt that goes with height, height_tilt, reads the ground under the middle of the picture, so today's lean leaves it a trace for a while)
	ok(lean <= 0.05, "%s: ... and at the same angle, to %.3f degrees (at most 0.05)" % [who, lean])
	ok(size <= 0.01 and parts == 0, "%s: ... while today's tilts, the size is within %.2f%% (at most 1), and a split opens and shuts on the same ticks (%d not)" % [who, size * 100.0, parts])
	ok(cut[0] <= cut[1], "%s: ... a fighter is cut on %d ticks, against %d" % [who, cut[0], cut[1]])
	SimCore.dispose(S)


## Where the switch has no say it changes nothing.
func _same(what: String, horde: bool, reduced: bool) -> void:
	var S: SimState = _setup(18, 3, 12345, horde)
	var a: SplitRig = _rig(S, true, reduced)
	var b: SplitRig = _rig(S, false, reduced)
	var other := 0
	var turned := 0
	for t in range(1500):
		_tick(S, _press(S, t), [a, b])
		turned += int(absf(b.swing_deg) > 0.5)
		other += int(_apart(a.current(), b.current()) != 0.0 or a.current().pitch != b.current().pitch)
	ok(other == 0 and (turned > 20 or horde), "%s: the same picture as without it, tick for tick (1500 ticks, %d not; the planet turns on %d)" % [what, other, turned])
	SimCore.dispose(S)


## Reduce flashing switched on while the picture is tilted: it eases level, it doesn't jump.
func _switched() -> void:
	var S: SimState = _setup(18, 3, 12345, false)
	var a: SplitRig = _rig(S, true, false)
	var at := -1
	var step := 0.0
	var last := 0.0
	var from := 0.0
	for t in range(TICKS):
		_tick(S, _press(S, t), [a])
		if at < 0 and a.swing_angle <= -3.5:
			at = t
			from = a.swing_angle
			a.flash_reduced = true
		elif at >= 0:
			step = maxf(step, absf(a.swing_angle - last))
			if t == at + 60:
				break
		last = a.swing_angle
	ok(at >= 0 and a.swing_angle == 0.0 and step <= 0.5 * CamParams.PITCH_CUT_DEG, "switched on in the middle of a tilt: from %.1f degrees to %.1f within a second, at most %.2f in a tick (line %.1f)" % [from, a.swing_angle, step, 0.5 * CamParams.PITCH_CUT_DEG])
	SimCore.dispose(S)
