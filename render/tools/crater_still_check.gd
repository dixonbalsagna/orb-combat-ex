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
##    swing's frames no point of the crater's front jumps more than JUMP_MAX px. With the line read only every TILE_PROFILE_FRAMES frames it sank and
##    snapped back by up to 54 px every 4 frames.
## 7. edges (swing-line's ease, docs/rendering/pending/swing-ease): the same over the frames at each swing's start and end (the rest swing's and the
##    three tips', from the frame the swing starts or stops to RenderLook.LINE_EASE_FRAMES + 1 after it). There the line swaps F2's points fixed to
##    the planet for points about the camera and back; it jumped 32 to 55 px on that one frame.
##    A JUMP (rows 6 and 7): how far a point's step on screen lies beyond both of its steps the frame before and the frame after. A crater that speeds
##    up, slows, starts or stops is not one, however fast; a frame that leaves the run of its neighbours is. Until 2026-12-25 the rows judged the
##    speed itself over one match (mean, 95 in 100, the worst frame), and the number turned on how that match went
##    (docs/qa/runs/a0bb27b66/two-red-rows.md). Over 8 to 12 matches: with swing-line off (main's data) the worst jump is 31 to 153 px in every one; with it on, at
##    most 5 px in Orb's state and, on main's data, at most 12 in 11 of 12 (the twelfth, 12.6). Each match's sharp changes of pace (its step against
##    the mean of its neighbours) are printed for Rendering, not judged (docs/qa/pending/red-rows).
## 8. many: with 30 more craters dug in the picture, every crater in it is drawn, and stays so while the camera pans 800 units. With only the 16
##    nearest drawn, one shut and another opened as the camera moved (Orb's state had 27 in the picture at once in three minutes of a Pile-On).
## 10. full: more craters about than the ground can draw (RenderLook.TILE_BOWLS): 30 more dug between the lens and the fight, out of the picture, and 10 far behind it, in the picture. While the camera pans 800 units
##    and then 2,400 at five times the pace, none in the picture is left out before the pan or while there are 36 or fewer there, and none of the 30 biggest there ever: of the 48 places some go to
##    those about to come in and to small ones under a fighter. Chosen by nearness alone, the ones out of the
##    picture took the places (2026-12-27: with 50 craters about, one 150 px wide came in at least 8 frames late).
## 11. set off: as many places as there are craters in the picture, and one more crater just outside either side. The camera sets off to the right from rest, and then turns round to the right on its way left: the one
##    on the right is drawn from the frame it comes in. The meter is tried with the choice kept until the view has gone RenderLook.BOWL_FULL_STEP, as until 2026-12-28, where it must be left out both times (on
##    alpha-1 row 10 failed on such a one: the 15th by size, two steps late). A row 10 that fails prints the crater's record and how old the choice was.
## 12. small ones stay: a dozen small craters in the picture, a place for each and no more, and a big one the view goes to. None of the small ones is left out before the big one's apron comes in, and it's drawn from
##    the frame it does. The meter is tried with the rule until 2026-12-28 (RenderTileGround.soon_first), where the big one takes a small one's place while it is still outside (row 10 in Orb's state: two of them, 31 px).
## 9. feet: in the same turns, the eased line (RenderLook.LINE_TURN_SHARE) covers nobody that the line taken at once would show: for each fighter near the ground and each beaten one lying in the picture, the near
##    ground is asked along the sight line from the lens to his feet, his hips and his chest, with both lines: as it lies, and as if a hill stood right in front of him, where the line alone decides. The meter is tried
##    on every look with the line 60 units up and the hill, where it must find some covered. With the near ground's ramp on there's no second line to set beside it: it may cover nobody.
## 12. read: whenever a crater's points were read, not all of them gave 0. Until 2026-12-28 this check read nothing with the ramp on, and rows 1 to 4, 6 and 7 passed on zeros.
##   godot --headless --path . --script res://render/tools/crater_still_check.gd [-- --ticks=1500] [-- --negative-control]
## --as-before (with --swing-only --seeds=4): the turning line's points take the ground they're over at once (RenderTileGround.turn_share 1), as until 2026-12-25: row 6 jumped 18.6 px at seed 4, tick 3195, in
## Orb's state, where the line swept over a steep notch in torn ground.
## --by-nearness: with more craters than can be drawn, the nearest to the camera are chosen, in the picture or not, as until 2026-12-27: row 10 must fail (row 8 may, where the match has dug enough itself).
## --soon-first: ... or those about to come in before smaller ones in the picture, and the choice kept while one in it has no place, as until 2026-12-28: row 10 must fail in the state it was seen in (Orb's, 2026-12-28).
## --few: only the 16 nearest bowls drawn: row 8 must fail (and row 3 where the match has dug more than that).
## --ramp: the near ground's ramp on, whatever the data says. --blind: every height read as 0, as with the ramp until 2026-12-28: row 12 must fail.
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
const SWING_TICKS: int = 5000
const JUMP_MAX: float = 12.0   # rows 6 and 7: the most a jump may be, px (see above)
# Rows 6 and 7 judge what is seen (2026-12-29): Orb's rule is that ground doesn't move on the player's screen. The points in the picture count, and those within a tenth of its height round it, since the camera
# moves and shakes. A jump further out is printed, not judged: three of 12.4 to 14.0 px that had made the rows red lay 245 to 331 lines under a picture 720 high (docs/rendering/pending/crater-still-why).
const PICTURE_ROUND: float = 0.1
const PICTURE_POINTS: int = 4   # ... and a match must give this many such points for each frame it has to judge, or the row says TOO FEW and is red
const SWING_SEEDS: Array = [4, 5]   # the matches rows 6 and 7 play, in order, none picked; a negative control plays the first alone. A second match costs about 30 s on a runner on main's data, 100 s in Orb's state
const MORE_SEEDS: Array = [6, 7, 8, 9, 10, 11, 12]   # ... and these after them, one at a time, until as many matches as rows 6 and 7 need had enough in the picture (on main's data seed 4 had 11 frames round its starts and stops for the 24 asked, 2026-12-29). Every match played is judged
## Readings for Rendering to look at, none of them failed on until they have (printed with the rows). Steps of one frame, not jumps by the rows' reading.
const FOR_RENDERING: Array = [
	"Orb's state at a0bb27b66: a step of 23.9 px in one frame at seed 6, tick 3807; 16.4 px at seed 9, tick 3771; 15.5 px at seed 4, tick 3883",
	"Orb's state with the finisher off, at a0bb27b66: seed 9's swing frames moved 23.8 px at 95 in 100 and 7.2 on average",
	"main's data at d7083c909: seed 11 jumps 12.6 px at tick 1326 (one frame backwards); seed 4, 11.4 px at tick 1172",
]

var main: Node
var ticks: int = 1500
var negative: bool = false
var negative_swing: bool = false
var few: bool = false
var fails: int = 0
var seeds: Array = []      # --seeds=4,5: rows 6 and 7 play these instead
var picks_only: bool = false   # --picks-only, --by-nearness: no swing matches after rows 8 and 10
var swing_only: bool = false   # --swing-only: rows 6 and 7 alone
var ramped: bool = false       # --ramp: the near ground's ramp on, whatever the data says
var blind: bool = false        # --blind: every height read as 0
var why: bool = false          # --why: every jump over JUMP_MAX in rows 6 and 7 said in full (_why_said); it only reads, and judges nothing
var _up: float = 0.0           # row 9's meter with the ramp on: how much higher it's taken to stand
var _looks: int = 0            # how often a crater's points were read, and how often every one of them read exactly 0
var _blank: int = 0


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
		elif a == "--picks-only":
			picks_only = true
		elif a == "--soon-first":
			RenderTileGround.soon_first = true
			picks_only = true
		elif a == "--by-nearness":
			RenderTileGround.in_picture_first = false
			picks_only = true
		elif a.begins_with("--seeds="):
			seeds = Array(a.substr(8).split(",")).map(func(v): return int(v))
		elif a == "--as-before":
			RenderTileGround.turn_share = 1.0
		elif a == "--swing-only":
			swing_only = true
		elif a == "--why":
			why = true
		elif a == "--ramp":
			ramped = true
		elif a == "--blind":
			blind = true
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
	if blind:
		return 0.0
	if p.y <= 0.0:
		return y
	if tg.ramp != null:   # the near ground's ramp (RenderNearRamp) holds it: the pane's own line isn't sent then, and what follows would read nothing (every height 0, and every row about them green: 2026-12-28)
		return minf(y, tg.ramp.hold(1.0e9, tg._dir_of(p), tg._pv, tg._hd, tg._sd, tg.field.R) + _up)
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
	_looks += 1
	if h.count(0.0) == h.size():
		_blank += 1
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
	if ramped:
		RenderNearRamp.on = true
	if few:
		RenderTileGround.most_bowls = 16
	RenderTileField.steady_fill = true
	if swing_only:
		_swing_rows()
		_ok(_looks > 0 and _blank == 0, "read: a crater's points were read %d times, and %d of those gave nothing but zeros (ground that isn't read can't be seen to move)" % [_looks, _blank])
		print("CRATER STILL: %d check(s) failed" % fails)
		quit(1 if fails > 0 else 0)
		return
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
	if not few:
		_full_row(S, tg, x0)
		_set_off_row(S, tg, x0)
		_small_stay_row(S, tg, x0)
	if not picks_only:
		_swing_rows()
	_ok(_looks > 0 and _blank == 0, "read: a crater's points were read %d times, and %d of those gave nothing but zeros (ground that isn't read can't be seen to move)" % [_looks, _blank])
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


## The craters in the picture, over the horizon and big enough to see: [half width on screen in px, drawn, its middle's x in px, its entry in the ground's list].
func _shown(tg: RenderTileGround) -> Array:
	var on: Dictionary = {}
	for k in range(int(tg.mat.get_shader_parameter("cb_n"))):
		on[Vector3(tg._cb_a[k].x, tg._cb_a[k].y, tg._cb_a[k].z)] = true
	var rig = main.pane.cam_rig
	var a: float = rig.dist / tg._reff
	var lens: Vector3 = (tg._pv * cos(a) + tg._sd * sin(a)).normalized()
	var over: float = acos(tg._reff / (tg._reff + maxf(rig.position.y, 1.0)))   # the lens's own horizon, on a planet without hills
	var out: Array = []
	for e in tg._cb:
		var v := Vector3(e[0], e[1], e[2])
		var p: Vector2 = tg.chart(v)
		if rig.dist - p.y <= 100.0 or acos(clampf(lens.dot(v), -1.0, 1.0)) > over:
			continue
		var z: float = rig.zoom * rig.dist / (rig.dist - p.y)
		if (absf(p.x) - float(e[3])) * z < 640.0 and float(e[3]) * z >= 2.0:
			out.append([float(e[3]) * z, on.has(v), p.x * z, e])
	return out


## A crater left out, for the log: its record, where it lies, and the choice that left it out.
func _record(S: SimState, tg: RenderTileGround, e: Array, seen: Array) -> String:
	var at: int = -1
	for q in tg._cb_by:
		if is_same(tg._cb_by[q], e):
			at = int(q)
	var rig = main.pane.cam_rig
	var p: Vector2 = tg.chart(Vector3(e[0], e[1], e[2]))
	var s: float = rig.dist / maxf(rig.dist - p.y, 0.1 * rig.dist)
	var small: float = INF
	for m in seen:
		if m[1]:
			small = minf(small, m[0])
	return "record %d of %d: radius %.0f, depth %.0f, dug at %.1f s; it lies %.0f across and %.0f in front, its apron's edge %.0f units outside the picture; the choice is %.0f units old, %d frames, with %d in the picture then and %d about to come in for %d places, made with the view coming from %.0f (-1 left, 1 right, 0 at rest); the smallest drawn is %.0f px half wide" % [
		at, int(S.storeN), float(e[3]), float(e[4]), float(S.store[at * WorldStore.STRIDE + 8]) if at >= 0 else NAN, p.x, p.y,
		(absf(p.x) - float(e[3]) * (1.0 + WorldCrater.RIM_OUT)) * s - rig.half_width(1280.0), tg._pv.distance_to(tg._cb_pv) * tg._reff, RenderLook.TILE_BOWL_FRAMES - tg._cb_due, tg._cb_was.x, tg._cb_was.y, tg._cb_was.z, tg._cb_back, small]


## Who holds the places, for the log: those in the picture; those outside it, by the side the view goes to and the size they'd have (what the choice ranks them by); and which in the picture have none.
func _places(S: SimState, tg: RenderTileGround, seen: Array) -> String:
	var rig = main.pane.cam_rig
	var half: float = rig.half_width(1280.0)
	var inside: Dictionary = {}
	var has: PackedStringArray = []
	var lost: PackedStringArray = []
	for m in seen:
		var e: Array = m[3]
		inside[Vector3(e[0], e[1], e[2])] = true
		if m[1]:
			has.append("%.0f" % m[0])
		else:
			lost.append("%.0f" % m[0])
	var n: int = int(tg.mat.get_shader_parameter("cb_n"))
	var ahead: PackedStringArray = []
	var behind: PackedStringArray = []
	var rest: PackedStringArray = []
	for k in range(n):
		var a: Vector4 = tg._cb_a[k]
		var v := Vector3(a.x, a.y, a.z)
		if inside.has(v):
			continue
		var p: Vector2 = tg.chart(v)
		var away: float = rig.dist - p.y
		var s: float = rig.dist / maxf(away, 0.1 * rig.dist)
		var r: float = a.w * (1.0 + WorldCrater.RIM_OUT)
		var say: String = "%.0f px, %.0f units out" % [a.w * s * rig.zoom, (absf(p.x) - r) * s - half]
		if away < -r:
			rest.append(say + " (behind the lens)")
		elif p.x * tg._cb_back <= 0.0:
			ahead.append(say)
		else:
			behind.append(say)
	return "%d places held: %d by craters in the picture (half widths in px: %s); outside it %d on the side the view goes to (%s), %d on the side it comes from (%s), %d others (%s). In the picture without a place: %d (%s)" % [n,
			has.size(), " ".join(has), ahead.size(), "; ".join(ahead), behind.size(), "; ".join(behind), rest.size(), "; ".join(rest), lost.size(), " ".join(lost)]


## 11. The view sets off, and turns round, with no place left over: the crater it goes to is drawn from the frame it comes in.
func _set_off_row(S: SimState, tg: RenderTileGround, x0: float) -> void:
	var rig = main.pane.cam_rig
	var r: float = 70.0
	var z: float = 0.3 * rig.dist
	var s: float = rig.dist / (rig.dist - z)
	var off: float = r * (1.0 + WorldCrater.RIM_OUT) + (rig.half_width(1280.0) + 8.0) / s   # its apron's edge 8 units outside: its own comes in 75 to 80 units on, before the view has gone BOWL_FULL_STEP
	var wide: float = tg.field.R / tg._reff   # (the chart's units to the ground's)
	for k in range(12):   # small ones behind the fight, away from the bodies: craters under those go first, whatever their size
		var m: Vector3 = tg.field.dir_at(SimWrap.wrap(x0 + 110.0 * (float(k) - 5.5) * wide), -z * wide, S.frame)
		WorldStore.add(S, m.x, m.y, m.z, 20.0, 10.0, 0.2, 1.0, 0, 0, S.T, 0, -1)
	var own: Array = []
	for side in [1.0, -1.0]:
		var q: Vector3 = tg.field.dir_at(SimWrap.wrap(x0 + side * off * wide), z * wide, S.frame)
		WorldStore.add(S, q.x, q.y, q.z, r, 25.0, 0.2, 1.0, 0, 0, S.T, 0, -1)
		own.append(q)
	for _k in range(RenderLook.TILE_BOWL_FRAMES + 1):
		tg.apply(main.host, x0, Vector2(1280, 720))
	var places: int = mini(_shown(tg).size(), RenderLook.TILE_BOWLS)
	RenderTileGround.most_bowls = places
	var got: Array = []   # [the frames it was in the picture, and of those not drawn] from rest and at a turn, the choice kept, then as it is
	for now in [false, true]:
		RenderTileGround.choose_on_turn = now
		for turn in [false, true]:
			for _k in range(RenderLook.TILE_BOWL_FRAMES + 1):
				tg.apply(main.host, x0 + (32.0 if turn else 0.0), Vector2(1280, 720))
			tg._cb_due = 0
			tg.apply(main.host, x0, Vector2(1280, 720))   # a choice right here: from rest, or on the way left
			var n := Vector2i.ZERO
			for k in range(1, 13):
				tg.apply(main.host, x0 + 8.0 * float(k), Vector2(1280, 720))
				for m in _shown(tg):
					var e: Array = m[3]
					if Vector3(e[0], e[1], e[2]).distance_to(own[0]) * tg.field.R < 1.0:
						n += Vector2i(1, 0 if m[1] else 1)
			got.append(n)
	RenderTileGround.choose_on_turn = true
	RenderTileGround.most_bowls = RenderLook.TILE_BOWLS
	_ok(places >= 10 and got[2].x > 0 and got[3].x > 0 and got[2].y == 0 and got[3].y == 0, "set off: with a place for each of the %d craters in the picture and no more, the one the view goes to is drawn from the frame it comes in: of %d frames from rest %d without it, of %d after a turn %d" % [places, got[2].x, got[2].y, got[3].x, got[3].y])
	_ok(got[0].y > 0 and got[1].y > 0, "... and the choice kept as it was leaves it out (%d of %d frames from rest, %d of %d after a turn)" % [got[0].y, got[0].x, got[1].y, got[1].x])


## 12. The view goes to a big crater: the small ones in the picture keep their places until it comes in.
func _small_stay_row(S: SimState, tg: RenderTileGround, x0: float) -> void:
	var rig = main.pane.cam_rig
	var x: float = x0
	var least: int = 1 << 30
	for c in range(1, 12):   # where the match dug the fewest
		var at: float = SimWrap.wrap(x0 + SimConst.W * float(c) / 12.0)
		var here: Vector3 = tg.field.dir_at(at, 0.0, S.frame)
		var n: int = 0
		for e in tg._cb:
			n += 1 if here.distance_to(Vector3(e[0], e[1], e[2])) * tg.field.R < 3000.0 else 0
		if n < least:
			least = n
			x = at
	var r: float = 70.0
	var z: float = 0.3 * rig.dist
	var wide: float = tg.field.R / tg._reff
	var off: float = r * (1.0 + WorldCrater.RIM_OUT) + (rig.half_width(1280.0) + 8.0) * (rig.dist - z) / rig.dist   # its apron's edge 8 units outside from x
	for k in range(12):
		var m: Vector3 = tg.field.dir_at(SimWrap.wrap(x + 110.0 * (float(k) - 5.5) * wide), -z * wide, S.frame)
		WorldStore.add(S, m.x, m.y, m.z, 20.0, 10.0, 0.2, 1.0, 0, 0, S.T, 0, -1)
	var big: Vector3 = tg.field.dir_at(SimWrap.wrap(x + off * wide), z * wide, S.frame)
	WorldStore.add(S, big.x, big.y, big.z, r, 25.0, 0.2, 1.0, 0, 0, S.T, 0, -1)
	var kept: bool = RenderTileGround.soon_first
	var got: Array = []   # as it was, then as it is: [small ones left out before the big one comes in, frames the big one was in, and of those not drawn, places, about to come in]
	for before in [true, false]:
		RenderTileGround.soon_first = before
		RenderTileGround.most_bowls = RenderLook.TILE_BOWLS
		for _k in range(RenderLook.TILE_BOWL_FRAMES + 1):
			tg.apply(main.host, x - 32.0, Vector2(1280, 720))
		for places in [false, true]:   # the same step twice: how many are in the picture there, then with a place for each of those alone
			tg._cb_due = 0
			tg.apply(main.host, x - 32.0, Vector2(1280, 720))
			RenderTileGround.most_bowls = clampi(tg._cb_was.x, 1, RenderLook.TILE_BOWLS) if places else RenderLook.TILE_BOWLS
			tg._cb_due = 0
			tg.apply(main.host, x - 24.0, Vector2(1280, 720))
		var n: Array = [0, 0, 0, RenderTileGround.most_bowls, tg._cb_was.y]
		for k in range(-3, 13):
			if k > -3:
				tg.apply(main.host, x + 8.0 * float(k), Vector2(1280, 720))
			for m in _shown(tg):
				var e: Array = m[3]
				if Vector3(e[0], e[1], e[2]).distance_to(big) * tg.field.R < 1.0:
					n[1] += 1
					n[2] += 0 if m[1] else 1
				elif k <= 0 and not m[1]:
					n[0] += 1
		got.append(n)
	RenderTileGround.soon_first = kept
	RenderTileGround.most_bowls = RenderLook.TILE_BOWLS
	var was: Array = got[0]
	var now: Array = got[1]
	_ok(now[3] >= 12 and now[4] > 0 and now[1] > 0 and now[0] == 0 and now[2] == 0, "small ones stay: with %d places, one for each crater in the picture, and %d about to come in, %d were left out before the big one came in, and that one in %d of its %d frames" % [now[3], now[4], now[0], now[2], now[1]])
	_ok(was[0] > 0, "... and with those about to come in chosen first, as it was, %d were" % was[0])


## 10. More craters about than can be drawn, the sim held.
func _full_row(S: SimState, tg: RenderTileGround, x0: float) -> void:
	var lens: float = main.pane.cam_rig.dist
	for k in range(30):   # beside the lens: near the camera's ground point and out of the picture
		var side: float = (1.0 if k % 2 == 0 else -1.0) * (500.0 + 30.0 * float(k / 2))
		var q: Vector3 = tg.field.dir_at(SimWrap.wrap(x0 + side), 0.62 * lens, S.frame)
		WorldStore.add(S, q.x, q.y, q.z, 60.0, 25.0, 0.2, 1.0, 0, 0, S.T, 0, -1)
	for k in range(10):   # behind the fight, in the picture
		var q: Vector3 = tg.field.dir_at(SimWrap.wrap(x0 + 110.0 * (float(k) - 4.5)), -1.2 * lens, S.frame)
		WorldStore.add(S, q.x, q.y, q.z, 60.0, 25.0, 0.2, 1.0, 0, 0, S.T, 0, -1)
	var worst: int = 0
	var room: int = 0        # frames in a row with 36 or fewer in the picture: a choice stands for up to TILE_BOWL_FRAMES
	var left: int = 0        # ... and the most left out in all, for want of room among them
	var big: float = 0.0
	var most: int = 0
	var x: float = x0
	var took: Array = []     # a choice's time, us, for reading only
	var idle: Array = []
	var who: Array = []      # the first few left out wrongly
	var told: int = 0        # frames whose 48 places were written out
	for _k in range(RenderLook.TILE_BOWL_FRAMES + 1):
		tg.apply(main.host, x, Vector2(1280, 720))
	for s in range(161):
		if s > 0:
			x += 8.0 if s <= 100 else 40.0
		tg.apply(main.host, x, Vector2(1280, 720))
		var seen: Array = _shown(tg)
		most = maxi(most, seen.size())
		seen.sort_custom(func(m, n) -> bool: return m[0] > n[0])
		room = room + 1 if seen.size() <= RenderLook.TILE_BOWLS - 12 else 0
		var late: int = 0
		var out: int = 0
		for k in range(seen.size()):
			if not seen[k][1]:
				out += 1
				if room > RenderLook.TILE_BOWL_FRAMES or k < 30 or (s == 0 and seen.size() <= RenderLook.TILE_BOWLS):
					late += 1
					big = maxf(big, seen[k][0])
					if who.size() < 6:
						who.append("step %d: number %d by size of %d in the picture, %.0f px half wide at x %.0f px, %d frames with room; %s" % [s, k + 1, seen.size(), seen[k][0], seen[k][2], room, _record(S, tg, seen[k][3], seen)])
		worst = maxi(worst, late)
		left = maxi(left, out)
		if late > 0 and told < 2:
			told += 1
			who.append("step %d: %s" % [s, _places(S, tg, seen)])
	_ok(tg._cb.size() > RenderLook.TILE_BOWLS and most >= 10 and worst == 0, "full: with %d craters about, more than the %d that can be drawn, and up to %d of them in the picture, at most %d of those wrongly left out while the camera panned 3,200 units (the biggest %.0f px half wide), and %d with those there was no room for" % [tg._cb.size(), RenderLook.TILE_BOWLS, most, worst, big, left])
	for w in who:
		print("left out, " + w)
	for e in tg._cb:   # (the sim is held, so what was dug here would open for ever)
		e[6] = -10.0
	for _k in range(60):   # the rows are judged: now what a choice costs, and a frame without one
		for due in [0, 5]:
			tg._cb_due = due
			var t0: int = Time.get_ticks_usec()
			tg._bowls(S)
			(took if due == 0 else idle).append(Time.get_ticks_usec() - t0)
	took.sort()
	idle.sort()
	print("for reading only: choosing among them takes %d us at the median, %d at the most; a frame without a choice %d" % [took[30], took[-1], idle[30]])


## 6 and 7. One match: a rest swing forced on, the line read every frame through it (swing-line), the still crater's front followed over its frames
## and round each swing's start and stop. Returns its counts and its jumps.
## Row 9's question: how many of these points [chart place, height] the near ground stands over, with the sight line's rows as they are now; hill: as if the ground rose out of the picture in front of them.
func _over(tg: RenderTileGround, pts: Array, hill: bool) -> int:
	var fc: Vector3 = tg.mat.get_shader_parameter("fore_cam")
	var n: int = 0
	for e in pts:
		for g in e[2]:   # [chart place, the open ground there, the sight line's height there]
			if _fore(tg, 1.0e6 if hill else float(g[1]), g[0]) > float(g[2]) + 2.0:
				n += 1
				break
	return n


## The points of the bodies in this picture that row 9 asks about, each with the open ground at nine places on the way from it to the lens.
func _body_points(tg: RenderTileGround, S: SimState) -> Array:
	var out: Array = []
	var pw = main.pane
	var a: float = main.host.alpha()
	var fc: Vector3 = tg.mat.get_shader_parameter("fore_cam")
	var who: Array = []   # [chart place, the height of his feet, how much of him is asked about]
	for k in range(pw.fighter_views.size()):
		if main.host.away(k):
			continue
		var y: float = main.host.fighter_pose(k, a).y
		if y - main.host.ground_under(k, a) > 100.0:
			continue
		var v: FighterView = pw.fighter_views[k]
		who.append([Vector2(SimWrap.sdx(pw.view_cam_x, main.host.fighter_x(k, a)), v.depth), y - v.sag, FighterView.HEIGHT])
	for j in range(pw.fallen_views.size()):
		if pw.fallen_views[j].visible and pw._fallen_at[j][10] is Vector3:
			var d: Vector3 = pw._fallen_at[j][10]
			who.append([tg.chart(d), maxf(tg.field.height_at(d) + minf(_bowls(tg, d), 0.0), 0.0), 0.15 * FighterView.HEIGHT])
	for w in who:
		var c: Vector2 = w[0]
		if absf(c.x) * pw.cam_rig.zoom * fc.z / maxf(fc.z - c.y, 1.0) > 640.0:
			continue
		for up in [0.05, 0.45, 0.7]:
			var h: float = float(w[1]) + up * float(w[2])
			var way: Array = []
			for away in [15.0, 30.0, 50.0, 80.0, 120.0, 180.0, 260.0, 400.0, 600.0]:
				var t: float = away / maxf(fc.z - c.y, 1.0)
				if t > 0.9:
					break
				var p: Vector2 = c.lerp(Vector2(0.0, fc.z), t)
				if p.y <= 0.0:
					continue
				var q: float = p.length() / tg._reff
				var dir: Vector3 = (tg._pv * cos(q) + (tg._hd * p.x + tg._sd * p.y) / maxf(p.length(), 1.0e-6) * sin(q)).normalized()
				way.append([p, tg.field.height_at(dir) + _bowls(tg, dir), lerpf(h, fc.y, t)])
			out.append([c, h, way])
	return out


var fallen_then: Array = []   # where the beaten bodies were as this picture's line was drawn: the pane moves them on after its ground (_at_once)


## The turning line taken at once, as rows (RenderTileGround._profile's own), and everything put back.
func _at_once(tg: RenderTileGround, S: SimState) -> PackedFloat32Array:
	var was: Array = [tg._soft.duplicate(), tg._soft_dug.duplicate(), tg._soft_o, tg._soft_d, tg._soft_t, tg._soft_n, RenderTileGround.turn_share]
	var bodies: Array = main.pane._fallen_at
	main.pane._fallen_at = fallen_then   # (a falling one has come nearer to the line since: laid again with him there it would be another line. The line at once, below, asks for nobody's feet)
	RenderTileGround.turn_share = 1.0
	tg._profile(S, tg._prof_x, tg._prof_w, tg._turn_u)
	var rows: PackedFloat32Array = tg._prof_rows.duplicate()
	RenderTileGround.turn_share = was[6]
	tg._soft = was[0]
	tg._soft_dug = was[1]
	tg._soft_o = was[2]
	tg._soft_d = was[3]
	tg._soft_t = was[4]   # (the same clock: no way to go, so this reads what was drawn)
	tg._soft_n = was[5]
	tg._profile(S, tg._prof_x, tg._prof_w, tg._turn_u)
	main.pane._fallen_at = bodies
	return rows


## Is this planet point, drawn at this height, in the picture or within PICTURE_ROUND of its height round it?
func _seen(tg: RenderTileGround, d: Vector3, h: float) -> bool:
	var cam: Camera3D = main.pane.cam_rig
	var rad: float = tg._reff if tg._reff > 0.0 else tg.field.R
	var w: Vector3 = Vector3(d.dot(tg._hd), d.dot(tg._pv), d.dot(tg._sd)) * (rad + h) - Vector3(0.0, rad, 0.0)
	if cam.is_position_behind(w):
		return false
	var room: Rect2 = cam.get_viewport().get_visible_rect()
	return Rect2(Vector2.ZERO, room.size).grow(PICTURE_ROUND * room.size.y).has_point(cam.unproject_position(w))


## --why: what one frame had to do with each point: the bare ground there (bowls and all), the sight line's height with the new line alone and with the old one alone, whether the point's in the picture and how
## far it lies from the lens; the line's spacing and its ease; and how far the line fell at the points by a fighter's feet, which a turn takes at once (RenderTileGround._soften).
func _why_now(tg: RenderTileGround, S: SimState, pts: Array, now: Array, line_was: Array, tile: bool, bowl: bool) -> Dictionary:
	var ground := PackedFloat64Array()
	var fresh := PackedFloat64Array()
	var old := PackedFloat64Array()
	var far := PackedFloat64Array()
	var shown := PackedByteArray()
	var at := PackedVector2Array()
	var cam: Camera3D = main.pane.cam_rig
	var room: Vector2 = cam.get_viewport().get_visible_rect().size
	var mix_was = tg.mat.get_shader_parameter("plane_mix")
	var has_old: bool = tg._old_n > 0 and tg.mat.get_shader_parameter("plane_old_d") != null and tg.mat.get_shader_parameter("plane_old_o") != null and tg.mat.get_shader_parameter("plane_old_k") != null
	var r: float = tg._reff if tg._reff > 0.0 else tg.field.R
	for k in range(pts.size()):
		var d: Vector3 = pts[k]
		var p: Vector2 = tg.chart(d)
		ground.append(tg.field.height_at(d) + _bowls(tg, d))
		tg.mat.set_shader_parameter("plane_mix", 1.0)
		fresh.append(_fore(tg, 1.0e9, p))
		tg.mat.set_shader_parameter("plane_mix", 0.0 if has_old else 1.0)   # (no old line yet: the new one)
		old.append(_fore(tg, 1.0e9, p))
		tg.mat.set_shader_parameter("plane_mix", mix_was)
		var w: Vector3 = Vector3(d.dot(tg._hd), d.dot(tg._pv), d.dot(tg._sd)) * (r + float(now[0][k])) - Vector3(0.0, r, 0.0)
		far.append(cam.global_position.distance_to(w))
		var s: Vector2 = Vector2(-1.0, -1.0) if cam.is_position_behind(w) else cam.unproject_position(w)
		at.append(s)
		shown.append(1 if s.x >= 0.0 and s.y >= 0.0 and s.x <= room.x and s.y <= room.y else 0)
	var feet_fell: float = 0.0     # the most the line fell at a point by a fighter's feet in this frame, and at any other point
	var else_fell: float = 0.0
	var eased: bool = tg._turn and bool(line_was[1]) and float(line_was[0]) == tg._prof_d and (line_was[4] as PackedFloat32Array).size() == tg._prof.size()
	if eased:
		var n: int = tg._prof.size()
		var on: int = roundi((tg._prof_o - float(line_was[3])) / tg._prof_d)
		var by_feet := PackedByteArray()
		by_feet.resize(n)
		for q in tg._feet(S):   # (_soften's own choice)
			var place: float = (q.x + tg._turn_u - tg._prof_o) / tg._prof_d
			if place < -1.0 or place > float(n) or q.y - tg._prof[clampi(roundi(place), 0, n - 1)] > RenderLook.TILE_LIFT_TO:
				continue
			for i in range(maxi(int(floor(place)) - 1, 0), mini(int(floor(place)) + 3, n)):
				by_feet[i] = 1
		for i in range(maxi(0, -on), mini(n, n - on)):
			var fell: float = float(line_was[4][i + on]) - tg._prof[i]
			if by_feet[i] == 1:
				feet_fell = maxf(feet_fell, fell)
			else:
				else_fell = maxf(else_fell, fell)
	return {"h": now[0], "scale": now[1], "ground": ground, "fresh": fresh, "old": old, "far": far, "shown": shown, "at": at, "room": room, "d": tg._prof_d, "old_d": tg._ease_da * tg.field.R, "turn": tg._turn,
		"mix": tg._mix, "tile": tile, "bowl": bowl, "eased": eased, "feet": feet_fell, "else": else_fell}


## --why: one jump in full, from the frames before, at and after it.
func _why_said(seed: int, a: Dictionary, b: Dictionary, c: Dictionary, turned: Array) -> void:
	var worst: float = 0.0
	var at: int = -1
	var many: int = 0
	var many_shown: int = 0
	var worst_shown: float = 0.0
	var f: Dictionary = b.why
	for k in range((b.px as PackedFloat64Array).size()):
		var v: float = b.px[k]
		var u: float = a.px[k]
		var w: float = c.px[k]
		if is_nan(v) or is_nan(u) or is_nan(w):
			continue
		var j: float = maxf(v - maxf(u, w), minf(u, w) - v)
		var seen: bool = int(f.shown[k]) == 1 or int(a.why.shown[k]) == 1
		many += 1 if j > JUMP_MAX else 0
		many_shown += 1 if j > JUMP_MAX and seen else 0
		worst_shown = maxf(worst_shown, j) if seen else worst_shown
		if j > worst:
			worst = j
			at = k
	if at < 0:
		return
	var three: Array = [a.why, b.why, c.why]
	var s: Vector2 = f.at[at]
	print("why seed %d tick %d, %d frames after a start or stop: %.2f px at point %d (column %d of 9 along, row %d of 8 towards the lens), %s the picture (at %.0f, %.0f of %.0f x %.0f), %.0f units from the lens; %d points over %.0f px, %d of them in the picture; the worst in the picture %.2f px" % [
		seed, b.t, b.age, worst, at, at / 8 + 1, at % 8 + 1, "IN" if int(f.shown[at]) == 1 else "OUTSIDE", s.x, s.y, f.room.x, f.room.y, f.far[at], many, JUMP_MAX, many_shown, worst_shown])
	print("why   its steps before, at and after: %s px; the point before, at and after, units: drawn %s, the bare ground %s, the new line alone %s, the old line alone %s; %.3f px a unit" % [
		str([a.px[at], b.px[at], c.px[at]].map(func(q): return snappedf(q, 0.01))), _why_of(three, "h", at), _why_of(three, "ground", at), _why_of(three, "fresh", at), _why_of(three, "old", at), f.scale[at]])
	print("why   the line's spacing before, at and after: %s, turning %s, the old line's %s; the new line's share %s; its changes in the 15 frames before [tick, spacing before, after, turning before, after, frames of the ease left]: %s" % [
		str(three.map(func(q): return q.d)), str(three.map(func(q): return q.turn)), str(three.map(func(q): return snappedf(q.old_d, 0.1))), str(three.map(func(q): return snappedf(q.mix, 0.01))),
		str(turned.filter(func(q): return int(q[0]) <= int(b.t) + 1 and int(q[0]) >= int(b.t) - 15))])
	print("why   a tile arrived before, at and after: %s; a drawn bowl changed: %s; the line fell by the feet %s units, elsewhere %s (asked only where the turning line eases: %s)" % [
		str(three.map(func(q): return q.tile)), str(three.map(func(q): return q.bowl)), str(three.map(func(q): return snappedf(q.feet, 0.1))), str(three.map(func(q): return snappedf(q["else"], 0.1))), str(three.map(func(q): return q.eased))])


func _why_of(three: Array, key: String, k: int) -> String:
	return str(three.map(func(q): return snappedf(q[key][k], 0.1)))


func _swing_run(seed: int) -> Dictionary:
	DirSwing.setRestForce(1)
	RenderTileGround.steady_lens = true
	RenderTileGround.planet_line = true
	RenderTileGround.swing_line = not negative_swing
	main.start_match(seed, {"p1": false, "p2": false}, {"horde": true})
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
	var feet: Array = [0, 0, 0, 0, 0.0, 0, -1]   # row 9: points asked about; covered with the line at once, with the eased one, by it alone; how far the meter left the line from where it was; covered with the line 60 up; the first tick of those by the easing alone
	var edges: int = 0
	var edge_age: int = 1000   # frames since a swing started or stopped
	var edge_frames: int = 0
	var steps: Array = []   # per frame with a step: {t, dug, clean, swing, edge, age, px: each point's step on screen, NAN where not in front both frames}
	var turned: Array = []   # --why: the line's changes of spacing or of its points [tick, spacing before, after, turning before, after, frames of the ease left before]
	var line_was: Array = []
	if why:
		print("why: on, seed %d" % seed)
	for t in range(SWING_TICKS):
		main.host.film_in = [_pad(t), _pad(t + 4)]
		if was_on:   # in every swing the two stand on the ground: with them in the air the crater lay under the picture, and rows 6 and 7 had 17 and 22 frames a match to judge (2026-12-29); and row 9 had nobody to ask about
			for f in S.fighters.slice(0, SimHorde.seats):
				if not f.out:
					f.y = WorldTerrain.groundY(S, f.x, f.z)
					f.vy = 0.0
		if why:
			line_was = [tg._prof_d, tg._turn, tg._ease_left, tg._prof_o, tg._prof.duplicate()]
		if t >= 60 and t % DIG == 60 and not (S.swing != null and S.swing.active):
			pts = _grid(tg, _dig(S, tg))
			prev = []
			dug_at = t
		fallen_then = main.pane._fallen_at.duplicate(true)
		main.frame(1.0 / 60.0)
		if S.horde.over != 0:
			break
		if why and (float(line_was[0]) != tg._prof_d or bool(line_was[1]) != tg._turn):
			turned.append([t, line_was[0], tg._prof_d, line_was[1], tg._turn, line_was[2]])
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
			if not prev.is_empty():
				var clean: bool = t - dug_at > int(RenderLook.TILE_BOWL_OPEN * 60.0) + 6 and int(S.storeN) == n_prev
				var edge: bool = clean and edge_age <= RenderLook.LINE_EASE_FRAMES + 1
				edge_frames += 1 if edge else 0
				var px := PackedFloat64Array()
				var worst: float = 0.0
				for k in range(pts.size()):
					if now[1][k] > 0.0 and prev[1][k] > 0.0:   # in front both frames: a point crossing the plane is the rule's own edge, not a quiver
						px.append((now[0][k] - prev[0][k]) * maxf(now[1][k], prev[1][k]))
						worst = maxf(worst, absf(px[k]))
					else:
						px.append(NAN)
				steps.append({"t": t, "dug": dug_at, "clean": clean, "swing": quiet and on, "edge": edge, "age": edge_age, "px": px})
				var seen := PackedByteArray()
				for k in range(pts.size()):
					seen.append(1 if _seen(tg, pts[k], now[0][k]) else 0)
				steps[-1]["seen"] = seen
				if why:
					steps[-1]["why"] = _why_now(tg, S, pts, now, line_was, fv != fv_prev, cb != cb_prev)
				if quiet and on:
					moves.append(worst)
			prev = now
		if tg._turn:
			var who: Array = _body_points(tg, S)
			if not who.is_empty() and tg.ramp != null:   # the ramp has no line to set beside its own: it may cover nobody at all
				for w in who:
					for hill in [false, true]:
						if _over(tg, [w], hill) > 0:
							feet[2] += 1
							feet[3] += 1
							if feet[6] < 0:
								feet[6] = t
				_up = 60.0
				feet[5] += _over(tg, who, true)
				_up = 0.0
				feet[0] += who.size()
			elif not who.is_empty():
				var eased: PackedFloat32Array = tg._prof_rows.duplicate()
				var once: PackedFloat32Array = _at_once(tg, S)
				for q in range(eased.size()):
					feet[4] = maxf(feet[4], absf(tg._prof_rows[q] - eased[q]))   # (the meter left the picture as it was)
				for w in who:
					for hill in [false, true]:
						tg._prof_rows = once
						var c0: bool = _over(tg, [w], hill) > 0
						tg._prof_rows = eased
						var c1: bool = _over(tg, [w], hill) > 0
						feet[1] += 1 if c0 else 0
						feet[2] += 1 if c1 else 0
						if c1 and not c0:
							feet[3] += 1
							if feet[6] < 0:
								feet[6] = t
				var high: PackedFloat32Array = eased.duplicate()
				for q in range(tg._prof.size() * (tg._line_nr - 1)):
					high[q] += 60.0
				tg._prof_rows = high
				feet[5] += _over(tg, who, true)
				tg._prof_rows = eased
				feet[0] += who.size()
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
	var r := {"seed": seed, "n": n, "mean": mean, "p95": moves[int(float(n) * 0.95)] if n > 0 else 0.0, "tips": tips, "tip_frames": tip_frames,
		"edges": edges, "edge_frames": edge_frames, "swing_jump": 0.0, "swing_at": -1, "edge_jump": 0.0, "edge_at": -1, "swing_judged": 0, "edge_judged": 0, "swing_points": 0, "edge_points": 0, "out": [], "over": [], "pace": [], "feet": feet}
	# a jump needs the step before and the step after, of the same crater, with nothing new on the ground
	for i in range(1, steps.size() - 1):
		var a: Dictionary = steps[i - 1]
		var b: Dictionary = steps[i]
		var c: Dictionary = steps[i + 1]
		if not (b.swing or b.edge) or not (a.clean and b.clean and c.clean) or int(a.t) != int(b.t) - 1 or int(c.t) != int(b.t) + 1 or a.dug != b.dug or c.dug != b.dug:
			continue
		var j: float = 0.0      # the jump: a point's step beyond both its neighbours, in the picture (PICTURE_ROUND) in one of the three frames,
		var j_out: float = 0.0  # ... and outside it
		var points: int = 0     # the points judged
		var pace: float = 0.0   # the sharpest change of pace: a point's step against its neighbours' mean (printed, not judged)
		for k in range((b.px as PackedFloat64Array).size()):
			var v: float = b.px[k]
			var u: float = a.px[k]
			var w: float = c.px[k]
			if is_nan(v) or is_nan(u) or is_nan(w):
				continue
			var jk: float = maxf(v - maxf(u, w), minf(u, w) - v)
			if int(a.seen[k]) + int(b.seen[k]) + int(c.seen[k]) > 0:
				points += 1
				j = maxf(j, jk)
			else:
				j_out = maxf(j_out, jk)
			pace = maxf(pace, absf(v - 0.5 * (u + w)))
		if b.swing:
			r.swing_judged += 1 if points > 0 else 0
			r.swing_points += points
			if j > r.swing_jump:
				r.swing_jump = j
				r.swing_at = b.t
		if b.edge:
			r.edge_judged += 1 if points > 0 else 0
			r.edge_points += points
			if j > r.edge_jump:
				r.edge_jump = j
				r.edge_at = b.t
		if why and maxf(j, j_out) > JUMP_MAX:
			_why_said(seed, a, b, c, turned)
		if j_out > JUMP_MAX:
			r.out.append([b.t, snappedf(j_out, 0.1), b.age])
		if j > JUMP_MAX:
			r.over.append([b.t, snappedf(j, 0.1), b.age])
		elif pace > JUMP_MAX:
			r.pace.append([b.t, snappedf(pace, 0.1), b.age])
	return r


## Why row 6 or 7 is red, in its own words: "" when it isn't.
func _said_red(enough: bool, jump: float, frames: int, had: int, need: int, played: int) -> String:
	return ("JUMPS IN THE PICTURE: " if jump > JUMP_MAX else "") + ("" if enough else "TOO FEW IN THE PICTURE, or too few swings: %d of the %d matches it takes had enough, %d played (each needs %d frames with a point in it and %d points in all): " % [had, need, played, frames, frames * PICTURE_POINTS])


## 6. swing and 7. edges, over every seed: the worst jump of them all, each seed's reading printed.
func _swing_rows() -> void:
	var all: Array = seeds if not seeds.is_empty() else SWING_SEEDS + MORE_SEEDS
	var need: int = seeds.size() if not seeds.is_empty() else (1 if negative or negative_swing or few else SWING_SEEDS.size())
	var run: Array = []        # the matches played
	var swing_in: Array = []   # ... those with enough in the picture for row 6, and for row 7
	var edges_in: Array = []
	var sw: Array = [0.0, -1, -1, 0]   # the worst jump, its seed, its tick, the frames judged
	var ed: Array = [0.0, -1, -1, 0]
	var ft: Array = [0, 0, 0, 0, 0, 0.0]
	var ft_at: String = ""
	var sw_points: int = 0   # points judged in the picture, a frame each
	var ed_points: int = 0
	for sd in all:
		if mini(swing_in.size(), edges_in.size()) >= need:
			break
		run.append(sd)
		var t0: int = Time.get_ticks_msec()
		var r: Dictionary = _swing_run(int(sd))
		if r.n >= 40 and r.tips == 3 and r.tip_frames >= 20 and r.swing_judged >= 40 and r.swing_points >= 40 * PICTURE_POINTS:
			swing_in.append(sd)
		sw_points += r.swing_points
		if r.edges >= 8 and r.edge_judged >= 24 and r.edge_points >= 24 * PICTURE_POINTS:
			edges_in.append(sd)
		ed_points += r.edge_points
		sw[3] += r.swing_judged
		for q in range(4):
			ft[q] += r.feet[q]
		ft[4] += r.feet[5]
		ft[5] = maxf(ft[5], r.feet[4])
		if r.feet[6] >= 0 and ft_at == "":
			ft_at = ", first at seed %d, tick %d" % [r.seed, r.feet[6]]
		ed[3] += r.edge_judged
		if r.swing_jump > sw[0]:
			sw = [r.swing_jump, r.seed, r.swing_at, sw[3]]
		if r.edge_jump > ed[0]:
			ed = [r.edge_jump, r.seed, r.edge_at, ed[3]]
		print("read seed %d: swing jump %.2f px (tick %d, %d frames judged of %d); edges jump %.2f px (tick %d, %d judged at %d starts and stops); speed %.2f mean %.2f at 95 in 100; %d tips, %d frames theirs; %.1f s" % [r.seed, r.swing_jump, r.swing_at, r.swing_judged, r.n, r.edge_jump, r.edge_at, r.edge_judged, r.edges, r.mean, r.p95, r.tips, r.tip_frames, (Time.get_ticks_msec() - t0) / 1000.0])
		if not (r.over as Array).is_empty():
			print("read seed %d: jumps over %.0f px [tick, px, frames since the start or stop] %s" % [r.seed, JUMP_MAX, str(r.over.slice(0, 12))])
		print("read seed %d: in the picture %d points over the swings' frames and %d round their starts and stops" % [r.seed, r.swing_points, r.edge_points])
		if not (r.out as Array).is_empty():
			print("told, not judged: seed %d jumps over %.0f px OUTSIDE the picture [tick, px, frames since the start or stop] %s" % [r.seed, JUMP_MAX, str(r.out.slice(0, 12))])
		if not (r.pace as Array).is_empty():
			print("for Rendering, not judged: seed %d changes pace by over %.0f px in a frame without jumping [tick, px, frames since the start or stop] %s" % [r.seed, JUMP_MAX, str(r.pace.slice(0, 12))])
	if not negative_swing:
		for note in FOR_RENDERING:
			print("for Rendering, not judged: " + note)
	var swing_ok: bool = swing_in.size() >= need
	var edges_ok: bool = edges_in.size() >= need
	print("read: seeds played %s; enough in the picture for the swing row %s, for the edges row %s, of %d needed" % [str(run), str(swing_in), str(edges_in), need])
	var line: String = "off: the negative control" if negative_swing else "on"
	_ok(swing_ok and sw[0] <= JUMP_MAX, "swing: %sover %d frames of rest swings and tips in %d matches (swing-line %s) the worst jump of the still crater's front was %.2f px (seed %d, tick %d; at most %.1f); %d point frames in the picture" % [_said_red(swing_ok, sw[0], 40, swing_in.size(), need, run.size()), sw[3], run.size(), line, sw[0], sw[1], sw[2], JUMP_MAX, sw_points])
	_ok(edges_ok and ed[0] <= JUMP_MAX, "edges: %sover %d frames round the swings' starts and stops in %d matches (swing-line %s) the worst jump of the still crater's front was %.2f px (seed %d, tick %d; at most %.1f); %d point frames in the picture" % [_said_red(edges_ok, ed[0], 24, edges_in.size(), need, run.size()), ed[3], run.size(), line, ed[0], ed[1], ed[2], JUMP_MAX, ed_points])
	if not negative_swing:   # (no turning line there, so nothing eases)
		if main.pane._tiles.ramp != null:
			_ok(ft[0] >= 40 and ft[3] == 0 and ft[4] >= 40, "feet: %d points of bodies in a turning picture, each as the ground lies and with a hill in front: the ramp covers %d%s (60 up and with the hill: %d)" % [ft[0], ft[3], ft_at, ft[4]])
			return
		_ok(ft[0] >= 40 and ft[3] == 0 and ft[4] > 2 * ft[2] and ft[4] >= 40 and ft[5] < 0.05, "feet: %d points of bodies in a turning picture, each as the ground lies and with a hill in front: the near ground covers %d with the eased line, %d with the line at once, by the easing alone %d%s (the line 60 up and the hill: %d; the meter left the line within %.4f)" % [ft[0], ft[2], ft[1], ft[3], ft_at, ft[4], ft[5]])
