extends SceneTree
## A still crater in front of the fighter plane stays still while the camera moves (docs/rendering/crater-quiver.md; Orb's playtest of 355e8646,
## 2026-12-15): the tile ground's foreground rule, with F1 (RenderTileGround.steady_lens) and F2 (planet_line) on, headless. The drawn height is
## the vertex stage's (tile_read.gdshaderinc tile_fore, with fore_relief), twinned here: the field's height and the drawn bowls, held under the
## sight line, at 9 x 8 planet points over a crater dug at the camera's ground point every DIG ticks of a Pile-On the pads play.
## 1. back: behind the plane nothing is held, and nothing moves: the twin reads the planet, not the camera (exact);
## 2. still: in front, over the frames with no new record, no swing turning (nor in the two frames after one: row 6 is the swing's) and every drawn bowl open (a crater the
##    play digs, the Pile-On's juggle landings among them, deepens over RenderLook.TILE_BOWL_OPEN as it is meant to: that is no quiver), the worst point's move a frame is at most STILL_MEDIAN px at the median and STILL_P99 px
##    at 99 in 100 (with the line's points about the camera: about 5 and 23 px). What is left is the sight line itself following the camera;
## 3. pan: the sim held and the camera panned 200 units in steps of 2, no point of the crater's front moves more than PAN_STEP units in one step
##    (the sight line follows the camera smoothly; before F2 it jumped whenever the line was read again, every 8 units);
## 4. shake: the screen shake moves no point (F1; at most SHAKE_MAX units, float rounding), read after SETTLE still frames (what was still easing when the sim was
##    held, a swing's line among them, is not the shake's);
## 5. off: with both switches off the line is the old one: 64 points about the camera, plane_d 0 (the shader's old path).
## 6. swing (swing-line, docs/rendering/pending/swing-line): a rest swing forced on (DirSwing.setRestForce), then three in-wave tips asked as the tips
##    ask them (DirSwing.tipAsk: a small swing eased over tip.easeTicks), a crater dug every DIG ticks outside them; over the
##    swing's frames the worst point moves at most SWING_MEAN px a frame on average and SWING_P95 at 95 in 100. With the line read only every
##    TILE_PROFILE_FRAMES frames it sank and snapped back by up to 54 px every 4 frames (Orb's state: mean 11.3, 95 in 100 at 37).
## 7. edges (swing-line's ease, docs/rendering/pending/swing-ease): over the frames at each swing's start and end (the rest swing's and the three tips',
##    from the frame the swing starts or stops to RenderLook.LINE_EASE_FRAMES + 1 after it), the worst point moves at most EDGE_MAX px a frame. There
##    the line swaps F2's points fixed to the planet for points about the camera and back; it jumped 32 to 55 px on that one frame.
## 8. many: with 30 more craters dug in the picture, every crater in it is drawn, and stays so while the camera pans 800 units. With only the 16
##    nearest drawn, one shut and another opened as the camera moved (Orb's state had 27 in the picture at once in three minutes of a Pile-On).
##   godot --headless --path . --script res://render/tools/crater_still_check.gd [-- --ticks=1500] [-- --negative-control]
## --few: only the 16 nearest bowls drawn: row 8 must fail (and row 3 where the match has dug more than that).
## --negative-control: F1 and F2 off: rows 2, 3 and 4 must fail (exactly 3). --negative-swing: swing-line off (and its ease): rows 6 and 7 alone must
## fail (exactly 2).

const DIG: int = 150
const R: float = 160.0
const DEPTH: float = 70.0
const STILL_MEDIAN: float = 1.5
const STILL_P99: float = 6.0
const PAN_STEP: float = 3.0
const SHAKE_MAX: float = 0.001
const SETTLE: int = 30
const SWING_MEAN: float = 6.0
const SWING_P95: float = 12.0
const SWING_TICKS: int = 5000
const EDGE_MAX: float = 12.0

var main: Node
var ticks: int = 1500
var negative: bool = false
var negative_swing: bool = false
var few: bool = false
var fails: int = 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ticks="):
			ticks = int(a.substr(8))
		elif a == "--negative-control":
			negative = true
		elif a == "--negative-swing":
			negative_swing = true
		elif a == "--few":
			few = true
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


## tile_bowls' twin (tile_read.gdshaderinc).
## Every bowl the tile ground draws is open (its depth grows over RenderLook.TILE_BOWL_OPEN from its record's time): a frame where one still opens is
## the ground changing, not the lens moving it.
func _all_open(tg: RenderTileGround) -> bool:
	for k in range(int(tg.mat.get_shader_parameter("cb_n"))):
		if tg._clock - tg._cb_b[k].z < RenderLook.TILE_BOWL_OPEN + 1.0 / 60.0:
			return false
	return true


func _bowls(tg: RenderTileGround, d: Vector3) -> float:
	var n: int = int(tg.mat.get_shader_parameter("cb_n"))
	var s: float = 0.0
	for k in range(n):
		var a: Vector4 = tg._cb_a[k]
		var b: Vector4 = tg._cb_b[k]
		var u: float = (d - Vector3(a.x, a.y, a.z)).length() * tg._reff / a.w
		if u < 1.0 + WorldCrater.RIM_OUT:
			var h: float = 0.0
			if u < 1.0:
				var t: float = 1.0 - u * u
				h = -b.x * t * t
				var lo: float = 1.0 - WorldCrater.RIM_IN
				if u > lo:
					var q: float = (u - lo) / WorldCrater.RIM_IN
					h += b.y * q * q * (3.0 - 2.0 * q)
			else:
				var c: float = (u - 1.0) / WorldCrater.RIM_OUT
				h = b.y * (1.0 - c * c * (3.0 - 2.0 * c))
			var o: float = clampf((tg._clock - b.z) / RenderLook.TILE_BOWL_OPEN, 0.0, 1.0)
			s += h * o * o * (3.0 - 2.0 * o)
	return s


## tile_fore's twin with fore_relief on (tile_read.gdshaderinc).
func _fore(tg: RenderTileGround, y: float, p: Vector2) -> float:
	if p.y <= 0.0:
		return y
	var fc: Vector3 = tg.mat.get_shader_parameter("fore_cam")
	var fdv = tg.mat.get_shader_parameter("fore_drop")
	var drop: float = float(fdv) if fdv != null else RenderLook.FORE_DROP
	var span: float = float(tg.mat.get_shader_parameter("plane_span"))
	var t: float = minf(p.y / fc.z, 0.95)
	var n: int = tg._prof.size()
	var pu: float = clampf((p.x / (1.0 - t) + span) / (2.0 * span), 0.0, 1.0) * 63.0
	var pdv = tg.mat.get_shader_parameter("plane_d")
	if pdv != null and float(pdv) > 0.0:
		pu = clampf((p.x / (1.0 - t) - float(tg.mat.get_shader_parameter("plane_o"))) / float(pdv), 0.0, float(n - 1))
	var ua: int = int(pu)
	var ub: int = mini(ua + 1, n - 1)
	var f2: bool = pdv != null and float(pdv) > 0.0
	var rm: int = 5 if f2 else 4
	var at_line: float = minf(p.y / 128.0, 1.0)   # FORE_AT_LINE, the shader's own number
	var lk: float = float(tg.mat.get_shader_parameter("plane_k")) * at_line if f2 else 0.0
	var lv: float = clampf(log(1.0 / (1.0 - t)) / log(2.0) + lk, 0.0, float(rm))
	var r0: int = int(floor(lv))
	var r1: int = mini(r0 + 1, rm)
	var a0: float = lerpf(tg._prof_rows[r0 * n + ua], tg._prof_rows[r0 * n + ub], pu - float(ua))
	var a1: float = lerpf(tg._prof_rows[r1 * n + ua], tg._prof_rows[r1 * n + ub], pu - float(ua))
	var pl: float = lerpf(a0, a1, lv - float(r0))
	var dg: float = lerpf(tg._prof_rows[(rm + 1) * n + ua], tg._prof_rows[(rm + 1) * n + ub], pu - float(ua))   # the last row: how deep a groove is there
	var mv = tg.mat.get_shader_parameter("plane_mix")
	if mv != null and float(mv) < 1.0 and tg._old_n > 0:   # swing-line's ease: the old line's height mixed in, as the shader does
		var on: int = tg._old_n
		var orm: int = tg._old_rows.size() / on - 2
		var ou: float = clampf((p.x / (1.0 - t) - float(tg.mat.get_shader_parameter("plane_old_o"))) / float(tg.mat.get_shader_parameter("plane_old_d")), 0.0, float(on - 1))
		var oa: int = int(ou)
		var ob: int = mini(oa + 1, on - 1)
		var ov: float = clampf(log(1.0 / (1.0 - t)) / log(2.0) + float(tg.mat.get_shader_parameter("plane_old_k")) * at_line, 0.0, float(orm))
		var o0: int = int(floor(ov))
		var o1: int = mini(o0 + 1, orm)
		var b0: float = lerpf(tg._old_rows[o0 * on + oa], tg._old_rows[o0 * on + ob], ou - float(oa))
		var b1: float = lerpf(tg._old_rows[o1 * on + oa], tg._old_rows[o1 * on + ob], ou - float(oa))
		pl = lerpf(lerpf(b0, b1, ov - float(o0)), pl, float(mv))
		dg = lerpf(lerpf(tg._old_rows[(orm + 1) * on + oa], tg._old_rows[(orm + 1) * on + ob], ou - float(oa)), dg, float(mv))
	return minf(y, lerpf(pl - dg * at_line, fc.y, t) - drop * minf(p.y, 0.95 * fc.z))


## 9 x 8 planet points over a crater at d0; no row on the line itself (there a float's sign decides held or not).
func _grid(tg: RenderTileGround, d0: Vector3) -> Array:
	var pv: Vector3 = d0.normalized()
	var hd: Vector3 = (tg._hd - pv * tg._hd.dot(pv)).normalized()
	var sd: Vector3 = pv.cross(hd).normalized()
	if sd.dot(tg._sd) < 0.0:
		sd = -sd
	var out: Array = []
	for i in range(9):
		for j in range(8):
			var x: float = (float(i) - 4.0) / 4.0 * 1.2 * R / tg.field.R
			var z: float = (float(j) - 3.5) / 3.5 * 1.2 * R / tg.field.R
			out.append((pv + hd * x + sd * z).normalized())
	return out


## The drawn heights at the points, and each point's pixels a unit (0 behind the plane).
func _drawn(tg: RenderTileGround, pts: Array) -> Array:
	var h := PackedFloat64Array()
	var px := PackedFloat64Array()
	var rig = main.pane.cam_rig
	for d in pts:
		var p: Vector2 = tg.chart(d)
		h.append(_fore(tg, tg.field.height_at(d) + _bowls(tg, d), p))
		px.append(rig.zoom * rig.dist / maxf(rig.dist - p.y, 1.0) if p.y > 0.0 else 0.0)
	return [h, px]


func _dig(S: SimState, tg: RenderTileGround) -> Vector3:
	var q: Vector3 = tg._pv.normalized()
	WorldStore.add(S, q.x, q.y, q.z, R, DEPTH, 0.2, 1.0, 0, 0, S.T, 0, -1)
	return q


func _cb_key(tg: RenderTileGround) -> String:
	var s: String = ""
	for k in range(int(tg.mat.get_shader_parameter("cb_n"))):
		s += str(tg._cb_a[k]) + str(tg._cb_b[k])
	return s


func _run() -> void:
	await process_frame
	if few:
		RenderTileGround.most_bowls = 16
	RenderTileField.steady_fill = true
	# 5. off first: the old line
	RenderTileGround.steady_lens = false
	RenderTileGround.planet_line = false
	main.start_match(4, {"p1": false, "p2": false}, {"horde": true})
	var tg: RenderTileGround = main.pane._tiles
	for t in range(120):
		main.host.film_in = [_pad(t), _pad(t + 4)]
		main.frame(1.0 / 60.0)
	var pdv = tg.mat.get_shader_parameter("plane_d")
	_ok(tg._prof.size() == 64 and (pdv == null or float(pdv) == 0.0), "off: with both switches off the line is 64 points about the camera (%d, plane_d %s)" % [tg._prof.size(), str(pdv)])
	RenderTileGround.steady_lens = not negative
	RenderTileGround.planet_line = not negative

	main.start_match(4, {"p1": false, "p2": false}, {"horde": true})
	var S: SimState = main.host.S
	tg = main.pane._tiles
	_ok(S.hordeOn and tg != null and tg.field.field_world, "a Pile-On on the planet's own ground (F1 and F2 %s)" % ("off: the negative control" if negative else "on"))
	var pts: Array = []
	var prev: Array = []
	var dug_at: int = -1000
	var n_prev: int = -1
	var fv_prev: int = -1
	var cb_prev: String = ""
	var frames: int = 0
	var moves := PackedFloat64Array()
	var back: float = 0.0
	var since_swing: int = 1000   # frames since a swing turned: row 6 measures the swing's frames; this row the camera that only moves
	for t in range(ticks):
		main.host.film_in = [_pad(t), _pad(t + 4)]
		if t >= 60 and t % DIG == 60:
			pts = _grid(tg, _dig(S, tg))
			prev = []
			dug_at = t
		main.frame(1.0 / 60.0)
		if S.horde.over != 0:
			break
		var cb: String = _cb_key(tg)
		var fv: int = tg.field.version
		since_swing = 0 if S.swing != null and S.swing.active else since_swing + 1
		if not pts.is_empty():
			var now: Array = _drawn(tg, pts)
			var quiet: bool = t - dug_at > int(RenderLook.TILE_BOWL_OPEN * 60.0) + 6 and fv == fv_prev and cb == cb_prev and int(S.storeN) == n_prev and since_swing > 2 and _all_open(tg)
			if quiet and not prev.is_empty():
				frames += 1
				var worst: float = 0.0
				for k in range(pts.size()):
					var dh: float = absf(now[0][k] - prev[0][k])
					if now[1][k] > 0.0 or prev[1][k] > 0.0:
						worst = maxf(worst, dh * maxf(now[1][k], prev[1][k]))
					else:
						back = maxf(back, dh)
				moves.append(worst)
			prev = now
		n_prev = int(S.storeN)
		fv_prev = fv
		cb_prev = cb
	moves.sort()
	var n: int = moves.size()
	var med: float = moves[n / 2] if n > 0 else 1.0e9
	var p99: float = moves[int(float(n) * 0.99)] if n > 0 else 1.0e9
	_ok(frames > 300 and back == 0.0, "back: behind the plane no point of a still crater moved in %d frames (the worst %.4f units)" % [frames, back])
	_ok(med <= STILL_MEDIAN and p99 <= STILL_P99, "still: in front the worst point moved %.2f px a frame at the median (at most %.1f) and %.2f at 99 in 100 (at most %.1f); the worst frame %.1f px" % [med, STILL_MEDIAN, p99, STILL_P99, moves[n - 1] if n > 0 else -1.0])
	# 3. the pan, and 4. the shake: the sim held
	var rig = main.pane.cam_rig
	var x0: float = main.pane.view_cam_x
	var z0: float = rig.zoom
	var cy: float = rig.position.y - 0.2 * rig.view_h / z0 - rig.dist * sin(deg_to_rad(rig.pitch_deg))
	pts = _grid(tg, _dig(S, tg))
	for k in range(120):
		tg.apply(main.host, x0, Vector2(1280, 720))
	var base: Array = _drawn(tg, pts)
	var worst_p: float = 0.0
	var total_p: float = 0.0
	var last: Array = base
	for s in range(1, 101):
		tg.apply(main.host, x0 + 2.0 * float(s), Vector2(1280, 720))
		var now: Array = _drawn(tg, pts)
		for k in range(pts.size()):
			if now[1][k] > 0.0 or last[1][k] > 0.0:
				worst_p = maxf(worst_p, absf(now[0][k] - last[0][k]))
				total_p = maxf(total_p, absf(now[0][k] - base[0][k]))
		last = now
	_ok(worst_p <= PAN_STEP, "pan: over a still crater the camera panned 200 units in steps of 2; its front moved at most %.2f units in a step (at most %.1f), %.1f in all" % [worst_p, PAN_STEP, total_p])
	for k in range(10):
		tg.apply(main.host, x0, Vector2(1280, 720))
	for k in range(SETTLE):
		main.pane.render(main.host, 0.0, x0, Vector3(0.0, cy, z0), Vector2.ZERO, rig.pitch_deg)
	base = _drawn(tg, pts)
	var worst_s: float = 0.0
	for s in range(60):
		var jit := Vector2(3.0 * cos(float(s) * 2.3), 6.0 * sin(float(s) * 1.7))
		rig.frame(cy, z0, jit, rig.view_h, rig.pitch_deg, rig.focus_z)
		main.pane.render(main.host, 0.0, x0, Vector3(0.0, cy, z0), jit, rig.pitch_deg)
		var now: Array = _drawn(tg, pts)
		for k in range(pts.size()):
			worst_s = maxf(worst_s, absf(now[0][k] - base[0][k]))
	_ok(worst_s <= SHAKE_MAX, "shake: 60 frames of shake moved no point of the crater (the worst %.4f units, at most %.3f)" % [worst_s, SHAKE_MAX])
	_many_row(S, tg, x0)
	_swing_row()
	print("CRATER STILL: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)


## How many craters in the picture aren't drawn, and how many are in it.
func _undrawn(tg: RenderTileGround) -> Array:
	var on: Dictionary = {}
	for k in range(int(tg.mat.get_shader_parameter("cb_n"))):
		on[Vector3(tg._cb_a[k].x, tg._cb_a[k].y, tg._cb_a[k].z)] = true
	var rig = main.pane.cam_rig
	var out: Array = [0, 0]
	for e in tg._cb:
		var p: Vector2 = tg.chart(Vector3(e[0], e[1], e[2]))
		if rig.dist - p.y > 100.0 and (absf(p.x) - float(e[3])) * rig.zoom * rig.dist / (rig.dist - p.y) < 640.0:
			out[1] += 1
			out[0] += 0 if on.has(Vector3(e[0], e[1], e[2])) else 1
	return out


## 8. Many craters in the picture, the sim held.
func _many_row(S: SimState, tg: RenderTileGround, x0: float) -> void:
	for k in range(30):
		var q: Vector3 = tg.field.dir_at(SimWrap.wrap(x0 + 90.0 * (float(k) - 14.5)), 120.0 * float(k % 3 - 1), S.frame)
		WorldStore.add(S, q.x, q.y, q.z, 60.0, 25.0, 0.2, 1.0, 0, 0, S.T, 0, -1)
	for _k in range(RenderLook.TILE_BOWL_FRAMES + 1):
		tg.apply(main.host, x0, Vector2(1280, 720))
	var worst: int = 0
	var most: int = 0
	for s in range(101):
		tg.apply(main.host, x0 + 8.0 * float(s), Vector2(1280, 720))
		var u: Array = _undrawn(tg)
		worst = maxi(worst, u[0])
		most = maxi(most, u[1])
	_ok(most > 20 and worst == 0, "many: with %d craters in the picture, at most %d of them not drawn while the camera panned 800 units%s" % [most, worst, " (--few: the 16 nearest)" if few else ""])


## 6. The swing: a rest swing forced on, the line read every frame through it (swing-line), the still crater's front measured over its frames.
func _swing_row() -> void:
	DirSwing.setRestForce(1)
	RenderTileGround.steady_lens = true
	RenderTileGround.planet_line = true
	RenderTileGround.swing_line = not negative_swing
	main.start_match(4, {"p1": false, "p2": false}, {"horde": true})
	var S: SimState = main.host.S
	var tg: RenderTileGround = main.pane._tiles
	var pts: Array = []
	var prev: Array = []
	var dug_at: int = -1000
	var n_prev: int = -1
	var fv_prev: int = -1
	var cb_prev: String = ""
	var moves := PackedFloat64Array()
	var swung: int = 0
	var after: int = 0
	var tips: int = 0
	var tip_at: int = 0      # `after` when the last tip was taken
	var tip_frames: int = 0
	var was_on: bool = false
	var edges: int = 0
	var edge_age: int = 1000   # frames since a swing started or stopped
	var edge_moves := PackedFloat64Array()
	for t in range(SWING_TICKS):
		main.host.film_in = [_pad(t), _pad(t + 4)]
		if t >= 60 and t % DIG == 60 and not (S.swing != null and S.swing.active):
			pts = _grid(tg, _dig(S, tg))
			prev = []
			dug_at = t
		main.frame(1.0 / 60.0)
		if S.horde.over != 0:
			break
		var cb: String = _cb_key(tg)
		var fv: int = tg.field.version
		var on: bool = S.swing != null and S.swing.active
		if on:
			swung += 1
		if on != was_on:
			edges += 1
			edge_age = 0
		else:
			edge_age += 1
		was_on = on
		if not pts.is_empty():
			var now: Array = _drawn(tg, pts)
			var quiet: bool = t - dug_at > int(RenderLook.TILE_BOWL_OPEN * 60.0) + 6 and fv == fv_prev and cb == cb_prev and int(S.storeN) == n_prev and _all_open(tg)
			if quiet and not prev.is_empty() and on and after > 0:
				tip_frames += 1
			# 7. the edges: no new record, and the frames from a swing's start or stop until the ease is over (the line's own reads move nothing new)
			if not prev.is_empty() and edge_age <= RenderLook.LINE_EASE_FRAMES + 1 and t - dug_at > int(RenderLook.TILE_BOWL_OPEN * 60.0) + 6 and int(S.storeN) == n_prev:
				var ew: float = 0.0
				for k in range(pts.size()):
					if now[1][k] > 0.0 and prev[1][k] > 0.0:
						ew = maxf(ew, absf(now[0][k] - prev[0][k]) * maxf(now[1][k], prev[1][k]))
				edge_moves.append(ew)
			if quiet and not prev.is_empty() and on:
				var worst: float = 0.0
				for k in range(pts.size()):
					if now[1][k] > 0.0 and prev[1][k] > 0.0:   # in front both frames: a point crossing the plane is the rule's own edge, not a quiver
						worst = maxf(worst, absf(now[0][k] - prev[0][k]) * maxf(now[1][k], prev[1][k]))
				moves.append(worst)
			prev = now
		n_prev = int(S.storeN)
		fv_prev = fv
		cb_prev = cb
		if swung > 0 and not on:
			after += 1
			if after % 45 == 15 and tips < 3:
				# then three of the in-wave tips' small swings, eased as they are asked (DirSwing.tipAsk), 8 degrees each way in turn
				var pf = S.fighters[0]
				if SimSwing.ask(S, DirSwing.tipAsk(8.0 if tips % 2 == 0 else -8.0, float(pf.x))):
					tips += 1
					tip_at = after
			# the fight may refuse a tip (a wave's own swing, a throw), so the row asks again, up to eight times more, and leaves once the third has eased
			if after > 45 * 3 + 30 and ((tips >= 3 and after > tip_at + 60) or after > 45 * 11 + 30):
				break
	DirSwing.setRestForce(-1)
	RenderTileGround.swing_line = false
	var n: int = moves.size()
	var mean: float = 0.0
	for v in moves:
		mean += v
	mean = mean / float(maxi(n, 1))
	moves.sort()
	var p95: float = moves[int(float(n) * 0.95)] if n > 0 else 1.0e9
	_ok(n >= 40 and tips == 3 and tip_frames >= 20 and mean <= SWING_MEAN and p95 <= SWING_P95, "swing: over %d frames of a rest swing and 3 tips (%d tips asked, %d of the frames theirs; swing-line %s) the still crater's front moved %.2f px a frame on average (at most %.1f) and %.2f at 95 in 100 (at most %.1f)" % [n, tips, tip_frames, "off: the negative control" if negative_swing else "on", mean, SWING_MEAN, p95, SWING_P95])
	var e_worst: float = 0.0
	for v in edge_moves:
		e_worst = maxf(e_worst, v)
	_ok(edges >= 8 and edge_moves.size() >= 24 and e_worst <= EDGE_MAX, "edges: over %d frames at %d swing starts and stops (the rest swing's and the tips'; swing-line %s) the still crater's front moved at most %.2f px a frame (at most %.1f)" % [edge_moves.size(), edges, "on" if not negative_swing else "off: the negative control", e_worst, EDGE_MAX])
