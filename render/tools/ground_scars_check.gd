extends SceneTree
## Ground scars (ground B step 3; docs/rendering/pending/ground-scars): the tile ground reads a beam's scorch, its glow, a beam crater's glow and a
## slide's paving cracks from World's store records where they lie on the planet (RenderGroundScars), not from the strip's columns along the
## fight's line. Headless; the shader's reading (ground_scars.gdshaderinc gs_eval) is twinned here on the table as sent (RenderGroundScars.buf).
## 1. off: with the switch off the tile ground has no table and reads the columns (gs_on 0);
## 2. records: a run of eight beam samples, a slide crack and a beam crater, made as the sim makes them: the twin's burn across the run at its
##    samples is World's scorchAt there, its crack is crackAt, and the crater glows while it's young (at most READ_TOL apart);
## 3. still: through a forced rest swing, a run laid at its start reads the same at fixed planet points every frame (at most STILL_MAX), while
##    the strip's own reading there (its column, falling off across the line now) moves (at least SLID_MIN from the swing's start: the line
##    turned under it);
## 4. pick: of more runs than the table holds, those sent are the nearest the camera's ground.
##   godot --headless --path . --script res://render/tools/ground_scars_check.gd [-- --negative-control]
## --negative-control: the switch off for rows 2 to 4: exactly 3 rows must fail.

const READ_TOL: float = 0.002
const STILL_MAX: float = 1.0e-5
const SLID_MIN: float = 0.05
const SWING_TICKS: int = 5000

var main: Node
var negative: bool = false
var fails: int = 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--negative-control":
			negative = true
	var vpn := SubViewport.new()
	vpn.size = Vector2i(1280, 720)
	root.add_child(vpn)
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	vpn.add_child(main)
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		fails += 1


func _pad(t: int) -> SimIntent:
	var i := SimIntent.new()
	i.mode = 0
	i.mx = 1.0 if t % 240 < 60 else (-1.0 if t % 240 >= 120 and t % 240 < 180 else 0.0)
	if t % 50 == 0:
		i.heavy = true
	elif t % 8 == 0:
		i.light = true
	return i


func _frames(n: int, t0: int) -> void:
	for t in range(n):
		main.host.film_in = [_pad(t0 + t), _pad(t0 + t + 4)]
		main.frame(1.0 / 60.0)


## gs_eval's twin: [burn, heat, crack] at planet direction q from the table as sent.
func _eval(tg: RenderTileGround, q: Vector3, now: float) -> Array:
	var g: RenderGroundScars = tg.scars
	if g == null:
		return [0.0, 0.0, 0.0]
	var R: float = SimField.R
	var b: PackedFloat32Array = g.buf
	var burn: float = 0.0
	var heat: float = 0.0
	var crack: float = 0.0
	for k in range(g.counts.x):
		var o: int = k * 16
		var n := Vector3(b[o], b[o + 1], b[o + 2])
		var hw: float = maxf(b[o + 3], 1.0)
		var z: float = R * asin(clampf(q.dot(n), -1.0, 1.0))
		if absf(z) >= hw:
			continue
		var p := Vector3(b[o + 4], b[o + 5], b[o + 6])
		var t := Vector3(b[o + 8], b[o + 9], b[o + 10])
		var s: float = R * atan2(q.dot(t), q.dot(p))
		var de: float = -s if s < 0.0 else maxf(s - b[o + 7], 0.0)
		if de >= hw:
			continue
		var fe: float = 1.0 - (de / hw) * (de / hw)
		var across: float = 1.0 - (z / hw) * (z / hw)
		burn = maxf(burn, b[o + 11] * fe * across)
		var ts: float = lerpf(b[o + 12], b[o + 13], clampf(s / maxf(b[o + 7], 1.0), 0.0, 1.0))
		heat = maxf(heat, b[o + 14] * exp(-maxf(now - ts, 0.0) / ImpactFx.HEAT_TAU) * across * fe)
	for k in range(g.counts.y):
		var o: int = (RenderGroundScars.ARCS_MAX + k) * 16
		var a := Vector3(b[o], b[o + 1], b[o + 2])
		var e := Vector3(b[o + 4], b[o + 5], b[o + 6]) - a
		var u: float = clampf((q - a).dot(e) / maxf(e.dot(e), 1.0e-24), 0.0, 1.0)
		var d: float = (q - (a + e * u)).length() * R
		var hw: float = b[o + 7]
		if d >= 2.0 * hw:
			continue
		var f: float = 1.0 if d <= hw else 1.0 - (d - hw) / hw
		crack = maxf(crack, f * f * (3.0 - 2.0 * f) * b[o + 3])
	for k in range(g.counts.z):
		var o: int = (RenderGroundScars.ARCS_MAX + RenderGroundScars.CRACKS_MAX + k) * 16
		var u: float = (q - Vector3(b[o], b[o + 1], b[o + 2])).length() * R / maxf(b[o + 3], 1.0)
		if u < 1.0:
			heat = maxf(heat, b[o + 4] * exp(-maxf(now - b[o + 5], 0.0) / ImpactFx.HEAT_TAU) * (1.0 - u * u))
	return [burn, heat, crack]


## The planet direction at strip x and depth z on the line now (SimField.pointAt, then z across it).
func _at(S: SimState, x: float, z: float) -> Vector3:
	SimField.pointAt(S, x)
	var p := Vector3(SimField.ox, SimField.oy, SimField.oz)
	SimField.pointAt(S, x + 1.0)
	var h: Vector3 = (Vector3(SimField.ox, SimField.oy, SimField.oz) - p).normalized()
	var sd: Vector3 = p.cross(h).normalized()
	var a: float = z / SimField.R
	return (p * cos(a) + sd * sin(a)).normalized()


## A beam's run of `n` ground samples from strip x, 36 x WS apart, as DirBeam samples one (WorldCrater.scorch, by the first fighter).
func _run_at(S: SimState, x: float, n: int) -> void:
	for k in range(n):
		WorldCrater.scorch(S, SimWrap.wrap(x + float(k) * 36.0 * SimConst.WS), 3.0, "", S.fighters[0])


func _run() -> void:
	await process_frame
	# 1. off
	RenderGroundScars.on = false
	main.start_match(4, {"p1": false, "p2": false}, {"horde": true})
	_frames(30, 0)
	var tg: RenderTileGround = main.pane._tiles
	var gv = tg.mat.get_shader_parameter("gs_on")
	_ok(tg.scars == null and gv != null and int(gv) == 0, "off: the switch off, the tile ground has no scars table and reads the strip's columns (gs_on %s)" % str(gv))

	# 2. records
	RenderGroundScars.on = not negative
	main.start_match(4, {"p1": false, "p2": false}, {"horde": true})
	var S: SimState = main.host.S
	_frames(30, 0)
	tg = main.pane._tiles
	var x0: float = SimWrap.wrap(main.pane.view_cam_x - 1000.0)
	_run_at(S, x0, 8)
	var ca: Vector3 = _at(S, x0 + 200.0, 300.0)
	var cb: Vector3 = _at(S, x0 + 900.0, 340.0)
	WorldStore.addCrack(S, [ca.x, ca.y, ca.z], [cb.x, cb.y, cb.z], 0.8, WorldStore.CRACK_WIDTH, S.T, -1)
	WorldCrater.dig(S, SimWrap.wrap(x0 + 1500.0), 6.0, S.fighters[0], "beam", 0.0, 1.0, true)
	_frames(2, 30)
	var worst: float = 0.0
	var seen: int = 0
	for k in range(8):
		for dz in [0.0, 120.0, -250.0, 400.0]:
			var q: Vector3 = _at(S, x0 + float(k) * 36.0 * SimConst.WS, dz)
			var want: float = WorldStore.scorchAt(S, q.x, q.y, q.z)[0]
			worst = maxf(worst, absf(_eval(tg, q, S.T)[0] - want))
			seen += 1
	var cw: float = 0.0
	for u in [0.0, 0.3, 0.7, 1.0]:
		for dz in [0.0, 8.0, 20.0]:
			var q: Vector3 = (ca.lerp(cb, u) + Vector3(0, 0, 0)).normalized()
			q = (q + ca.cross(cb).normalized() * (dz / SimField.R)).normalized()
			cw = maxf(cw, absf(_eval(tg, q, S.T)[2] - WorldStore.crackAt(S, q.x, q.y, q.z)))
	var cq: Vector3 = Vector3.ZERO
	for i in range(int(S.storeN)):
		var o: int = i * WorldStore.STRIDE
		if int(S.store[o]) == WorldStore.KIND_CRATER and int(S.store[o + 10]) == 1:
			cq = Vector3(S.store[o + 1], S.store[o + 2], S.store[o + 3])
	var glow: float = _eval(tg, cq, S.T)[1] if cq != Vector3.ZERO else 0.0
	var counts: Vector3i = tg.scars.counts if tg.scars != null else Vector3i.ZERO
	_ok(counts.x >= 1 and counts.y >= 1 and counts.z >= 1 and worst <= READ_TOL and cw <= READ_TOL and glow > 0.1, "records: %s sent (runs, cracks, hot); the burn across the run at its %d sample places is World's scorchAt to %.4f, the crack crackAt to %.4f (at most %.3f); the beam crater glows %.2f" % [str(counts), seen, worst, cw, READ_TOL, glow])

	# 3. still: a forced rest swing, a run laid at its start
	DirSwing.setRestForce(1)
	main.start_match(4, {"p1": false, "p2": false}, {"horde": true})
	S = main.host.S
	tg = main.pane._tiles
	var pts: Array = []
	var prev: Array = []
	var first_c: Array = []
	var moved: float = 0.0
	var slid: float = 0.0
	var frames: int = 0
	var swung: bool = false
	var laid: int = 0
	for t in range(SWING_TICKS):
		main.host.film_in = [_pad(t), _pad(t + 4)]
		main.frame(1.0 / 60.0)
		if S.horde.over != 0:
			break
		var on: bool = S.swing != null and S.swing.active
		if on and pts.is_empty():
			var xs: float = SimWrap.wrap(main.pane.view_cam_x - 1000.0)
			_run_at(S, xs, 8)
			for k in range(8):
				pts.append(_at(S, xs + float(k) * 36.0 * SimConst.WS, 150.0))
		if on and laid < 2:
			laid += 1   # the run reaches the table the frame after it's laid
		elif on:
			swung = true
			var now: Array = []
			var cols: Array = []
			for q in pts:
				now.append(_eval(tg, q, 0.0)[0])
				# the strip's reading there: its column's scorch, falling off across the line now as the vertex stage had it (the run's half width)
				var fr: Array = tg.field.frame_at(SimWrap.wrap(main.pane.view_cam_x), S.frame)
				var xq: float = SimWrap.wrap(SimWrap.wrap(main.pane.view_cam_x) + atan2(q.dot(fr[1]), q.dot(fr[0])) * SimField.R)
				var zq: float = asin(clampf(q.dot(fr[2]), -1.0, 1.0)) * SimField.R
				var hw: float = (WorldCrater.SCORCH_HW0 + WorldCrater.SCORCH_HW_P * 3.0)
				cols.append(S.scorch[int(xq / SimConst.COL) % SimConst.NC] * maxf(0.0, 1.0 - (zq / hw) * (zq / hw)))
			if first_c.is_empty():
				first_c = cols
			if not prev.is_empty():
				frames += 1
				for k in range(pts.size()):
					moved = maxf(moved, absf(now[k] - prev[k]))
					slid = maxf(slid, absf(cols[k] - first_c[k]))
			prev = now
		elif swung:
			break
	DirSwing.setRestForce(-1)
	var any: float = 0.0
	for v in prev:
		any = maxf(any, v)
	_ok(frames >= 30 and any > 0.1 and moved <= STILL_MAX and slid >= SLID_MIN, "still: over %d frames of a rest swing a run laid at its start read %.6f at most apart a frame at fixed planet points (at most %s; burn %.2f there; switch %s), while the strip's own reading there (its column, falling off across the line now) moved up to %.2f from the swing's start (at least %.2f)" % [frames, moved, str(STILL_MAX), any, "off: the negative control" if negative else "on", slid, SLID_MIN])

	# 4. pick
	main.start_match(4, {"p1": false, "p2": false}, {"horde": true})
	S = main.host.S
	_frames(30, 0)
	tg = main.pane._tiles
	var xc: float = SimWrap.wrap(main.pane.view_cam_x)
	for k in range(20):
		_run_at(S, xc + 2500.0 * float(k + 1) * (1.0 if k % 2 == 0 else -1.0), 2)
	_frames(2, 30)
	var ok4: bool = tg.scars != null and tg.scars.counts.x == mini(int(RenderGroundScars.data().get("arcs", 12)), RenderGroundScars.ARCS_MAX)
	var far_sent: float = 0.0
	var near_left: float = 1.0e18
	if tg.scars != null:
		var cam: Vector3 = tg._pv
		var sent: Dictionary = {}
		for k in range(tg.scars.counts.x):
			var o: int = k * 16
			sent[Vector3(tg.scars.buf[o + 4], tg.scars.buf[o + 5], tg.scars.buf[o + 6]).snappedf(1.0e-6)] = true
		for a in tg.scars.arcs:
			var g: float = acos(clampf(cam.dot(a[9]), -1.0, 1.0)) * SimField.R - 0.5 * float(a[3])
			if sent.has((a[0] as Vector3).snappedf(1.0e-6)):
				far_sent = maxf(far_sent, g)
			else:
				near_left = minf(near_left, g)
	_ok(ok4 and far_sent <= near_left, "pick: %d runs sent of %d, the farthest sent %.0f units off and the nearest left %.0f" % [tg.scars.counts.x if tg.scars != null else 0, tg.scars.arcs.size() if tg.scars != null else 0, far_sent, near_left])
	RenderGroundScars.on = false
	print("GROUND SCARS: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)
