extends SceneTree
## The near ground held down by place (RenderNearRamp; docs/rendering/near-ramp.md): two fighters are stood where land rises between them and the camera, on each of the planets below, and what the pane holds that land
## to is read back, headless. First, 0. switch: asked for without the camera's lens rule, the ramp stays off. Then for each place:
##   1. found: land in front stands OVER or more over the ramp, or there's nothing to hold;
##   2. line: at the line itself the ground is held to the match's own ground at the line's points, joined straight; how far the ground between two points lies off the straight is printed;
##   3. ramp: everywhere in front it's the lowest of the line's points to either side, plus the slope: reckoned again here, from the match's ground, by going through the points one by one;
##   4. still: the fighters part, rise, run and stop, the camera with them: the height each place on the planet is held to doesn't change;
##   5. dug: a crater on the line lets the ground in front of it down by its floor's own depth under the ground beside it, reckoned the same way; no place without a floor in its stretch moves, and none is let up but where the crater itself lifts the line (its level floor fills the low side of a slope).
##      The rule before is worked out beside it, and has to be seen;
##      Of a dig only the share counts that the data gives it (opens): at 0 no place in front is let down at all, and there's no rule before to see;
##   6. turn: the line turned about the fighters: land the old line held isn't let up in front of the new one, and as the turn ends, and a second later, the line's points are the match's own;
##      same: with every point read from the tiles in every frame of that turn, the turning line would let the land stand as high, in the picture and a little beside it, where Camera's lens asks;
##      reach: in a narrow picture pulled back, as a half of the split has, every place finds all the points its windows reach over;
##   7. back: with the switch off the sight line is what it was.
##   godot --headless --path . --script res://render/tools/near_ramp_check.gd [-- --as-before | --opens | --no-ahead | --read-once | --third-reach] [--size=medium] [--planets=5,9]   (big planets 7 and 4 by itself, 5 and 9 where one of them has no such place)
## --as-before: the sight line, as before: row 4 must fail. --opens: a dig opens the ground in front in full whatever the data says: row 5 must fail. --no-ahead: a turn doesn't read the line it ends on ahead: row 6 must fail. --own-count: row 6's full line keeps its own count of its points: its row "same" must fail. --read-once: a point keeps what the tiles had where it was first read: "same" must fail. --third-reach: the stretch the third cut read: "reach" must fail. The last line is "NEAR RAMP: N check(s) failed".

const PLACES: int = 2             # how many planets a place must be found on
const OVER: float = 120.0         # units
const LINE_TOL: float = 0.5       # units: half a pixel at the nearest the line is drawn
const TURN_TOL: float = 6.0       # units
const FLOOR_TOL: float = 6.0      # units
const OLD_SEEN: float = 20.0      # units
const STILL_TOL: float = 0.05     # units: a tenth of a pixel would be 0.07
const SAME_TOL := Vector2(4.0, 0.5)   # units, at most and on average: a point lies on the straight between two readings 32 units apart, so where the ground's slope changes by a half between them it's 4 off. What moves in the picture is the still-ground check's to judge
const LEAST: int = 40             # places a row must have had to read

var main: Node
var fails: int = 0
var as_before: bool = false
var share: float = 0.0            # by the data: how much of a dig on the line opens the ground in front of it
var size: String = "big"          # the size players get
var planets: Array = [7, 4, 5, 9]
var places: int = PLACES
var S: SimState
var tg: RenderTileGround
var _land_at: Array = []
var _own: Dictionary = {}         # a point of the line, by its number: its ground before any hit, and as it's dug


func _initialize() -> void:
	as_before = OS.get_cmdline_user_args().has("--as-before")
	share = RenderNearRamp.opens()
	RenderNearRamp.open_anyway = OS.get_cmdline_user_args().has("--opens")
	RenderNearRamp.at_once = OS.get_cmdline_user_args().has("--settlesatonce")   # (with ramp_settles on: row "dug, with the cut" must fail)
	RenderNearRamp.no_ahead = OS.get_cmdline_user_args().has("--no-ahead")
	RenderNearRamp.third_reach = OS.get_cmdline_user_args().has("--third-reach")
	RenderNearRamp.read_once = OS.get_cmdline_user_args().has("--read-once")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--size="):
			size = a.trim_prefix("--size=")
		elif a.begins_with("--planets="):
			planets = Array(a.trim_prefix("--planets=").split(",")).map(func(s: String) -> int: return int(s))
			places = mini(PLACES, planets.size())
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


## The ground before any hit, or the water over it, by the match.
func _land(d: Vector3) -> float:
	var g: Vector2 = tg.field.line_ground(d)
	return maxf(maxf(g.x, g.y), 0.0)


## The place x along the match's line and z in front of it.
func _at(x: float, z: float) -> Vector3:
	var fr = S.frame
	var r: float = tg.field.R
	var a: float = SimWrap.sdx(float(fr.x0), x) / r
	var p := Vector3(fr.px, fr.py, fr.pz)
	var t := Vector3(fr.tx, fr.ty, fr.tz)
	var on: Vector3 = p * cos(a) + t * sin(a)
	var side: Vector3 = tg._sd
	return (on * cos(z / r) + side * sin(z / r)).normalized()


## What a place is held to: 1.0e6 or more where nothing holds it.
func _held(d: Vector3) -> float:
	return tg.fore_at(1.0e9, tg.chart(d))


## How far the line's points, n to either side of the camera, are off the match's ground: before any hit, and as it's dug.
func _line_off(n: int) -> float:
	var off: float = 0.0
	var r: float = tg.field.R
	for q in range(-n, n + 1):
		var u: float = RenderNearRamp.STEP * (roundf(tg.ramp.line.place(tg._pv, r) / RenderNearRamp.STEP) + q)
		var d: Vector3 = tg.ramp.line.at(u, r)
		var mark: float = WorldStore.heightDelta(S, d.x, d.y, d.z)
		var g: Vector2 = tg.field.line_ground(d)
		var v: Vector2 = RenderNearRamp._parts(g.x, g.y, mark)
		off = maxf(off, maxf(absf(tg.ramp._row(tg.ramp.line, 0, u) - v.x), absf(tg.ramp._row(tg.ramp.line, RenderNearRamp.ROWS, u) - (v.x - v.y))))
	return off


## The frame again with the camera where it is and no tick.
func _again(n: int) -> void:
	main.host._marks0 = int(S.storeN)
	for k in range(n):
		tg.apply(main.host, main.pane.view_cam_x, Vector2(1280, 720))


func _stand(xs: Array, up: float, frames: int, each: Callable = Callable()) -> void:
	for k in range(frames):
		for i in range(2):
			var f = S.fighters[i]
			var x: float = SimWrap.wrap(float(xs[i].call(k)) if xs[i] is Callable else float(xs[i]))
			f.x = x
			f.y = maxf(WorldTerrain.groundY(S, x), 0.0) + up
			f.vx = 0.0
			f.vy = 0.0
		main.host.film_in = [SimIntent.new(), SimIntent.new()]
		main.frame(1.0 / 60.0)
		if each.is_valid():
			each.call(k)


## Where on the line land in front stands furthest over the ramp: [x, how far].
func _find() -> Array:
	var best: Array = [-1.0, 0.0]
	var x: float = 0.0
	while x < SimConst.W:
		var y: float = _land(_at(x, 0.0))
		if y > 20.0 and tg.field.line_ground(_at(x, 0.0)).y < -1.0e8:
			var over: float = 0.0
			for z in [300.0, 600.0, 900.0, 1200.0]:
				over = maxf(over, _land(_at(x, z)) - y - _up(z))
			if over > best[1]:
				best = [x, over]
		x += 640.0
	return best


## 0. The ramp goes on only with the camera's lens rule.
func _switch() -> void:
	var pieces: Dictionary = CamPlaces.data().get("pieces", {})
	var was = pieces.get("lensFloor")
	pieces["lensFloor"] = false
	var alone: bool = RenderNearRamp.wanted({"nearramp": "1"})
	var measured: bool = RenderNearRamp.wanted({"nearrampalone": "1"})
	pieces["lensFloor"] = true
	var both: bool = RenderNearRamp.wanted({"nearramp": "1"})
	var no: bool = RenderNearRamp.wanted({"nearramp": "1", "nonearramp": "1"})
	if was == null:
		pieces.erase("lensFloor")
	else:
		pieces["lensFloor"] = was
	_ok(not alone and both and measured and not no, "switch: asked for without the camera's lens rule the ramp stays off (%s), with it it's on (%s); by its measuring word alone on (%s), and off by nonearramp (%s)" % [not alone, both, measured, not no])


## Each limit a row broke, by name.
func _broke(limits: Dictionary) -> String:
	var out: Array = []
	for k in limits:
		if not limits[k]:
			out.append(k)
	return "" if out.is_empty() else "   BROKEN: " + ", ".join(out)


func _one(planet: int) -> bool:
	RenderNearRamp.on = not as_before
	main.start_match(1, {"p1": false, "p2": false}, {"horde": false, "planet": planet, "planetSize": size, "touch": 3, "planetGen": RenderTileGround.gen, "intro": "skip"})
	while main.host.loading() or not main._build_queue.is_empty():
		main.frame(1.0 / 60.0)
	S = main.host.S
	tg = main.pane._tiles
	if S.frame == null or tg == null:
		return false
	main.frame(1.0 / 60.0)
	var got: Array = _find()
	if got[1] < OVER:
		print("     planet %d %s: nowhere on the line does land in front stand %.0f over the ramp (%.0f at most)" % [planet, size, OVER, got[1]])
		return false
	var x: float = got[0]
	_stand([x - 90.0, x + 90.0], 0.0, 200)
	print("     planet %d %s, x %.0f, the camera at %.0f, %.0f units out" % [planet, size, x, main.pane.view_cam_x, main.pane.cam_rig.position.z])
	var nd: Dictionary = RenderNearRamp.numbers()
	var pts: Array = []       # [x, z, direction]
	for z in [20.0, 60.0, 120.0, 250.0, 400.0, 600.0, 850.0, 1100.0, 1400.0]:
		for q in range(-6, 7):
			pts.append([x + 100.0 * q, z, _at(x + 100.0 * q, z)])
	var holds: int = 0
	for p in pts:
		holds += 1 if _held(p[2]) < _land(p[2]) - 1.0 else 0
	_ok(holds >= 5, "found: land in front stands %.0f over the ramp; %d of %d places are held down" % [got[1], holds, pts.size()])
	# 4, both ways round
	var was: Array = pts.map(func(p: Array) -> float: return _held(p[2]))
	var first: Array = was.duplicate()
	var seen: Dictionary = {"step": 0.0, "all": 0.0, "far": 0.0, "k": -1}
	var cost: Array = []      # what the ramp took each frame, in thousandths of a ms
	var watch: Callable = func(k: int) -> void:
		for i in range(pts.size()):
			var h: float = _held(pts[i][2])
			var land: float = _land_at[i]
			var a: float = minf(h, land)
			var b: float = minf(was[i], land)
			if absf(a - b) > seen.step:
				seen.step = absf(a - b)
				seen.k = k
			seen.all = maxf(seen.all, absf(a - minf(first[i], land)))
			was[i] = h
		seen.far = maxf(seen.far, main.pane.cam_rig.position.z)
		if tg.ramp != null:
			cost.append(tg.ramp.usec)
	_land_at = pts.map(func(p: Array) -> float: return _land(p[2]))
	_stand([func(k: int) -> float: return x - 90.0 - 4.0 * k, func(k: int) -> float: return x + 90.0 + 4.0 * k], 0.0, 180, watch)
	_stand([x - 90.0, x + 90.0], 420.0, 120, watch)
	_stand([func(k: int) -> float: return x - 90.0 + 40.0 * minf(k, 30), func(k: int) -> float: return x + 90.0 + 40.0 * minf(k, 30)], 0.0, 90, watch)
	_stand([x - 90.0, x + 90.0], 0.0, 120, watch)
	_ok(seen.step <= STILL_TOL and seen.all <= STILL_TOL, "still: the camera out to %.0f units and back, up and along: the ground drawn at %d places moved %.2f units in a frame at most (frame %d) and %.2f in all (%.2f allowed)" % [seen.far, pts.size(), seen.step, seen.k, seen.all, STILL_TOL])
	if as_before:
		return true
	cost.sort()
	print("     a frame of the ramp outside a turn, on this machine: %.3f ms in the middle, %.3f for one in a hundred, %.3f at most" % [cost[cost.size() / 2] / 1000.0, cost[cost.size() * 99 / 100] / 1000.0, cost[-1] / 1000.0])
	# ... and what the camera's lens is told of it (land_held)
	# (what's drawn is the tile's own ground where that lies under the ramp already: the tiles away from the fight are coarser than the match's ground, and first this row took the ramp's limit for what's drawn there)
	var told: int = 0
	var lens_off: float = 0.0
	var under: int = 0
	var coarse: float = 0.0
	for q in pts:
		var most: float = _held(q[2])
		if _land(q[2]) > most + 20.0:
			told += 1
			var d: Vector3 = q[2]
			var tile: float = maxf(tg.field.height_at(d) + WorldStore.bowlsAt(S, d.x, d.y, d.z), tg.field.water_top(d))
			lens_off = maxf(lens_off, absf(tg.land_held(S, d) - minf(most, tile)))
			if tile < most:
				under += 1
				coarse = maxf(coarse, most - tile)
	_ok(told >= 5 and lens_off <= 1.0, "lens: at %d held places the camera is told the height that's drawn, within %.2f units (1.00 allowed); at %d of them the tile drawn there lies under the ramp by itself, by %.2f at most, though the match's ground stands over it" % [told, lens_off, under, coarse])
	# 2
	_own.clear()
	var worst: float = 0.0
	var crease: float = 0.0
	for q in range(-60, 61):
		var d: Vector3 = _at(x + 11.0 * q, 0.05)
		var straight: float = _low(_along(d), 0, false)
		worst = maxf(worst, absf(_held(d) - straight - float(nd.slope) * 0.05))
		crease = maxf(crease, absf(straight - _land(d)))
	_ok(worst <= LINE_TOL, "line: at 121 places on it the ground is held within %.2f units of the match's own at the line's points, 32 apart, joined straight (%.2f allowed); between them that ground lies up to %.1f off the straight" % [worst, LINE_TOL, crease])
	# 3
	var off_by: float = 0.0
	var low: float = 0.0
	for p in pts:
		var h: float = _held(p[2])
		off_by = maxf(off_by, absf(h - _want(p, false, false)))
		low = maxf(low, _low_of(p[0], 2.0 * float(nd.side) * p[1] + 32.0) + _up(p[1]) - h)
	_ok(off_by <= LINE_TOL and low <= LINE_TOL, "ramp: at %d places it's the lowest of the line's points to either side and the slope, within %.2f units (%.2f allowed); under the lowest ground twice as far out by %.2f at most" % [pts.size(), off_by, LINE_TOL, low])
	# 5
	if RenderNearRamp.settles:   # (known only once a match has been started: read before that, the row wanted no opening and took every floor for none)
		share = 1.0
	var before: Array = pts.map(func(p: Array) -> float: return _held(p[2]))
	var on: Vector3 = _at(x, 0.0)
	var deep: float = 50.0
	WorldStore.add(S, on.x, on.y, on.z, 130.0, deep, 0.2, 1.0, 0, 0, float(S.T), 0)
	var early: Array = [-1.0e9, 0, 0]   # the most a point of the line was opened by over what's drawn cut there, places looked at, and the frame the crater's middle opened in
	if RenderNearRamp.settles:
		for t in range(90):
			_stand([x - 90.0, x + 90.0], 150.0, 1)
			_with_the_cut(x, on, early)
			if early[2] == 0 and _opened(_along(on)) > 0.5 * deep:
				early[2] = t + 1
			if early[2] > 0 and t > early[2] + 3 and tg.ramp._late.is_empty():
				break
		_ok(early[1] > 100 and early[2] > 0 and early[0] <= FLOOR_TOL, "dug, with the cut: at %d places and pictures the land in front was let down by at most %.1f more than the line beside it was drawn cut (%.0f allowed); it opened in picture %d after the blow" % [early[1], early[0], FLOOR_TOL, early[2]])
	_again(2)
	_own.clear()
	var floor0: float = _low(_along(on), 0, true)   # as the line's points have it
	var true0: float = _land(on) + WorldStore.heightDelta(S, on.x, on.y, on.z)
	var d0: float = _land(on) - true0
	var lifted: float = 0.0               # the most it let land up where it lies, and anywhere beyond
	var wrong: float = 0.0
	var raised: float = 0.0
	var most: Array = [0.0, 0.0, 0.0]     # how far the hit let the ground down at most, and where
	var stray: float = 0.0
	var past_dig: float = -1.0e9          # how much more than the match itself has cut the line within a place's stretch the land there went down, at most
	var cut_there: float = 0.0            # ... and how deep that is where it went down most
	for i in range(pts.size()):
		var h: float = _held(pts[i][2])
		wrong = maxf(wrong, absf(h - _want(pts[i], true, false)))
		if pts[i][1] > 260.0 or absf(pts[i][0] - x) > 292.0 + float(nd.side) * pts[i][1]:   # (its reach: twice its radius, and a point)
			raised = maxf(raised, h - before[i])
		else:
			lifted = maxf(lifted, h - before[i])
		var by: float = minf(before[i], _land_at[i]) - minf(h, _land_at[i])
		if by > most[0]:
			most = [by, pts[i][0] - x, pts[i][1]]
			cut_there = _cut_deep(pts[i])
		if by > STILL_TOL:
			past_dig = maxf(past_dig, by - _cut_deep(pts[i]))
		if by > STILL_TOL and _depth(pts[i]) <= 0.0:
			stray = maxf(stray, by)
	var over: float = -1.0e9
	var z1: float = 5.0
	while z1 <= 100.0:
		over = maxf(over, _held(_at(x, z1)) - floor0 - float(nd.slope) * z1)
		z1 += 5.0
	var lims: Dictionary = {"the crater's own depth": d0 >= 0.6 * deep, "held to the lowest ground and floor": wrong <= LINE_TOL, "let up beyond the crater": raised <= STILL_TOL,
			"moved with no floor in its stretch": stray <= STILL_TOL, "over the look down to the floor": over <= FLOOR_TOL}
	_ok(not lims.values().has(false), "dug: a crater %.0f deep on the line: each place is held to the lowest ground and the lowest floor the match has within its stretch, within %.2f units (%.2f allowed); let down by %.0f at most, %.0f along and %.0f in front; with no floor in its stretch, by %.2f; let up beyond the crater by %.2f (over it by %.0f); just in front of the crater at most %.1f over the look down to its floor as the points have it (%.0f allowed; the floor between them lies %.1f lower)" % [d0, wrong, LINE_TOL, most[0], most[1], most[2], stray, raised, lifted, over, FLOOR_TOL, floor0 - true0] + _broke(lims))
	if RenderNearRamp.settles:
		_ok(past_dig <= LINE_TOL, "dug, no deeper than the dig: where the land in front went down most, by %.1f, the match has cut the line %.1f deep (the crater is %.1f deep in its middle); nowhere did it go down more than the line is cut there by over %.2f units (%.2f allowed)" % [most[0], cut_there, d0, past_dig, LINE_TOL])
	print("     digs on the line open the ground in front of it: %.2f of their depth by the data, %.2f in this run" % [share, RenderNearRamp.opens()])
	var past: Array = _rule_before(x, deep) if share >= 1.0 and not RenderNearRamp.settles else [OLD_SEEN]
	if share >= 1.0 and not RenderNearRamp.settles:
		_ok(past[0] >= OLD_SEEN, "dug, the rule before (the deepest dig taken off the lowest ground): with the same crater where the line is steepest, %.0f along from here, %.0f up or down in 260, it would hold places %.0f lower than now (%.0f wanted), so the row above would see it" % [past[1], past[2], past[0], OLD_SEEN])
	# 6
	before = pts.map(func(p: Array) -> float: return _held(p[2]))
	var fr = S.frame
	var mid: Vector3 = on
	var t0 := Vector3(fr.tx, fr.ty, fr.tz)
	var way: Vector3 = (t0 - mid * t0.dot(mid)).normalized()
	var hd0: Vector3 = tg._hd
	var turn_us: int = 0
	var turn_most: int = 0
	var read0: int = tg.ramp.reads
	var tile0: int = tg.ramp.tiles_read
	var full := RenderNearRamp.new()   # beside it, the same turn with every point read every frame
	full.whole = true
	full.update(S, tg.field, tg._pv, tg._hd, tg._sd, main.pane.cam_rig.half_width(1280.0), false)
	var apart: float = absf(wrapf(tg.ramp.line.place(tg._pv, tg.field.R) - full.line.place(tg._pv, tg.field.R), -0.5 * RenderNearRamp.STEP, 0.5 * RenderNearRamp.STEP))
	if not OS.get_cmdline_user_args().has("--own-count"):   # its points where the ramp's are: a line counts its points from where it was first laid, so by its own count they lie up to 16 units beside them, on other ground
		full.line.empty()
		full.line.p = tg.ramp.line.p
		full.line.h = tg.ramp.line.h
		full.line.s = tg.ramp.line.s
		full.line.u = tg.ramp.line.u
	print("     by its own count the full line's points lie %.1f units beside the ramp's" % apart)
	for k in range(4):
		full.update(S, tg.field, tg._pv, tg._hd, tg._sd, main.pane.cam_rig.half_width(1280.0), false)
	var differ: Array = [0.0, 0, 0, 0.0, 0.0, 0.0, 0.0]   # the most, at which frame, places compared, the sum; then the most in pixels at 1920x1200, how many units that is, how far in front
	var undug: float = 0.0                 # ... the most with the hit's opening left out
	var note: String = ""                  # ... and what the points under it read
	fr.px = mid.x   # (the same line, its place given as the one it turns about)
	fr.py = mid.y
	fr.pz = mid.z
	fr.x0 = x
	for k in range(1, 41):
		var a: float = deg_to_rad(float(k))
		var h: Vector3 = (way * cos(a) + mid.cross(way) * sin(a)).normalized()
		fr.tx = h.x
		fr.ty = h.y
		fr.tz = h.z
		S.swing.active = k < 40
		S.swing.left = -(40.0 - k)   # (above 0 turns toward the lens: this goes the other way)
		_again(1)
		turn_us += tg.ramp.usec
		turn_most = maxi(turn_most, tg.ramp.usec)
		full.update(S, tg.field, tg._pv, tg._hd, tg._sd, main.pane.cam_rig.half_width(1280.0), S.swing.active)
		for q in range(120):
			var z3: float = 20.0 + main.pane.cam_rig.dist * fposmod(float(k * 120 + q) * 0.6180339887, 1.0)
			var x3: float = (main.pane.cam_rig.half_width(1280.0) * (1.0 - z3 / main.pane.cam_rig.dist) + 256.0 + 0.26 * z3) * (2.0 * fposmod(float(k * 120 + q) * 0.7548776662, 1.0) - 1.0)
			var d3: Vector3 = tg._dir_of(Vector2(x3, z3))
			var by: float = absf(tg.ramp.why(d3, tg._pv, tg._hd, tg._sd, tg.field.R)[1] - full.why(d3, tg._pv, tg._hd, tg._sd, tg.field.R)[1])   # (the turning line's own limit: the two may hold other lines from before)
			undug = maxf(undug, absf(_part(tg.ramp, d3).x - _part(full, d3).x))
			differ[2] += 1
			differ[3] += by
			var px: float = by * 2239.0 / maxf(main.pane.cam_rig.dist - z3, 100.0)
			if px > differ[4]:
				differ[4] = px
				differ[5] = by
				differ[6] = z3
			if by > differ[0]:
				differ[0] = by
				differ[1] = k
				if by > SAME_TOL.x:
					note = _apart(d3, full)
	var tiles_got: int = tg.ramp.tiles_read - tile0
	var ended: float = _line_off(20)
	var wide: float = _line_off(60)
	var let: int = 0
	var up: float = 0.0
	var sank: float = 0.0
	for i in range(pts.size()):
		var z2: float = tg.chart(pts[i][2]).y
		if z2 <= 60.0 or before[i] >= _land_at[i]:
			continue
		var now: float = _held(pts[i][2])
		var u2: float = tg.ramp.line.place(tg._pv, tg.field.R) + tg.chart(pts[i][2]).x
		var own: float = tg.ramp._row(tg.ramp.line, RenderNearRamp.ROWS, u2) - z2
		let += 1
		if now > own + 1.0:   # (within its own height of the new line it's let go)
			up = maxf(up, now - before[i])
		sank = maxf(sank, before[i] - now)
	_again(60)
	var off: float = _line_off(20)
	lims = {"the line turned": tg._hd.dot(hd0) < 0.99, "3 places the old line held": let >= 3, "let up": up <= 1.0, "the points as the turn ends": ended <= TURN_TOL, "the points a second later": off <= TURN_TOL,
			"the old line is still held": tg.ramp.held.size() >= 1}
	_ok(not lims.values().has(false), "turn: 40 degrees about the fighters: of %d places the old line held and the new one has in front, none was let up (%.2f); the new line held some up to %.0f lower; its points within 640 units are within %.1f of the match's ground as the turn ends (within 1,920: %.1f) and %.1f a second later" % [let, up, sank, ended, wide, off] + _broke(lims))
	print("     a frame of the ramp in the turn, on this machine: %.2f ms, %.2f at most; points read from the match in it and since %d" % [turn_us / 40000.0, turn_most / 1000.0, tg.ramp.reads - read0])
	_ok(differ[0] <= SAME_TOL.x and differ[3] <= SAME_TOL.y * differ[2] and differ[2] >= LEAST, "same: over the turn's 40 frames, at %d places in front, the turning line's limit is within %.2f units (frame %d; %.3f on average; %.1f and %.1f allowed) of what it is with every point read in every frame; read from the tiles: %d points against %d" % [
			differ[2], differ[0], differ[1], differ[3] / maxf(float(differ[2]), 1.0), SAME_TOL.x, SAME_TOL.y, tiles_got, full.tiles_read])
	print("     same, as it's seen: %.1f pixels at most, where %.2f units lie %.0f in front (and nearer the lens than %.0f)" % [differ[4], differ[5], differ[6], main.pane.cam_rig.dist])
	print("     same, with the hit's opening left out: %.2f units at most" % undug)
	if note != "":
		print("     same, the worst place: " + note)
	_reach()
	# 7
	RenderNearRamp.on = false
	_again(3)
	var n0 = tg.mat.get_shader_parameter("ramp_n")
	var back: bool = tg.ramp == null and int(n0) == 0 and tg.mat.get_shader_parameter("plane_tex") == tg._prof_tex and tg.water_mat.get_shader_parameter("plane_tex") == tg._prof_tex
	_ok(back, "back: switched off, the ground and the water read the sight line's own texture again")
	RenderNearRamp.on = true
	return true


## Direction d's limit without the hit's opening, how deep the line is dug within its window, and how far that opens it there.
func _part(rp: RenderNearRamp, d: Vector3) -> Vector3:
	var r: float = tg.field.R
	var z: float = asin(clampf(d.dot(tg._sd), -1.0, 1.0)) * r
	var du: float = atan2(d.dot(tg._hd), d.dot(tg._pv)) * r
	var l: RenderNearRamp.Line = rp.line
	var x: float = l.place(tg._pv, r) + du
	var lv: float = clampf(log(maxf(float(RenderNearRamp.numbers().side) * z / RenderNearRamp.STEP, 0.5)) / log(2.0) + 1.0, 0.0, float(RenderNearRamp.ROWS - 1))
	var r0: int = int(lv)
	var r1: int = mini(r0 + 1, RenderNearRamp.ROWS - 1)
	var dg: float = 0.0
	if l.dug:
		const O: int = RenderNearRamp.ROWS
		dg = lerpf(RenderNearRamp._row(l, r0, x), RenderNearRamp._row(l, r1, x), lv - float(r0)) - lerpf(RenderNearRamp._row(l, O + r0, x), RenderNearRamp._row(l, O + r1, x), lv - float(r0))
	return Vector3(RenderNearRamp._limit(l, x, du, z, 0.0), dg, RenderNearRamp.share(dg, z))


## Why the ramp and the line read whole in every frame differ over direction d, for the log: of the line's points its limit goes by, the one that lies furthest apart, how each has it, and the ground as the tiles have it
## along the way that point goes between its two readings.
func _apart(d: Vector3, full: RenderNearRamp) -> String:
	const N_: int = RenderNearRamp.N
	var rp: RenderNearRamp = tg.ramp
	var r: float = tg.field.R
	var mine: PackedFloat64Array = rp.why(d, tg._pv, tg._hd, tg._sd, r)
	var all: PackedFloat64Array = full.why(d, tg._pv, tg._hd, tg._sd, r)
	var x: float = rp.line.place(tg._pv, r) + atan2(d.dot(tg._hd), d.dot(tg._pv)) * r
	var c: int = roundi(x / RenderNearRamp.STEP)
	var wide: int = ceili(2.0 * float(RenderNearRamp.numbers().side) * mine[0] / RenderNearRamp.STEP) + 1
	var at: int = c
	var most: float = -1.0
	var low := Vector4(1.0e9, 1.0e9, 1.0e9, 1.0e9)
	var has := func(l: RenderNearRamp.Line, k: int) -> Vector2:   # a point's ground, without the digs and with them
		return Vector2(l.rows[k & (N_ - 1)], l.rows[(RenderNearRamp.ROWS * N_ if l.dug else 0) + (k & (N_ - 1))])
	for q in range(maxi(c - wide, rp.line.lo), mini(c + wide, rp.line.hi - 1) + 1):
		var a: Vector2 = has.call(rp.line, q)
		var b: Vector2 = has.call(full.line, q)
		low = Vector4(minf(low.x, a.x), minf(low.y, a.y), minf(low.z, b.x), minf(low.w, b.y))
		var by: float = maxf(absf(a.x - b.x), absf(a.y - b.y))
		if by > most:
			most = by
			at = q
	var out: String = "%.0f units in front, held to %.1f and with every point read to %.1f; the lowest of the points about it %.1f (%.1f with the digs) and %.1f (%.1f); furthest apart point %d, %d from the camera's: %s and %s" % [mine[0], mine[1], all[1], low.x, low.y, low.z, low.w, at,
			at - roundi(rp.line.place(tg._pv, r) / RenderNearRamp.STEP), str(has.call(rp.line, at)), str(has.call(full.line, at))]
	var pa: Vector3 = _part(rp, d)
	var pb: Vector3 = _part(full, d)
	out += "; without the hit's opening held to %.2f and %.2f, the line dug %.2f and %.2f deep there, which opens it by %.2f and %.2f" % [pa.x, pb.x, pa.y, pb.y, pa.z, pb.z]
	for k in ([at] if posmod(at - rp.line.lo, 2) == 0 else [at - 1, at + 1]):   # (a point between two is taken as halfway)
		var q: int = k & (N_ - 1)
		var now: Vector3 = rp.line.at(float(k) * RenderNearRamp.STEP, r)
		if rp._kn[q] != k:
			out += "; point %d isn't kept" % k
			continue
		var from: Vector3 = rp._ka[q]
		var to: Vector3 = rp._kb[q] if rp._kt[q] == 2 else now
		var ds := PackedVector3Array([now])
		for e in range(9):
			ds.append((from + (to - from) * (float(e) / 8.0)).normalized())
		var hs: PackedVector2Array = RenderNearRamp._tiles(S, tg.field, ds)
		var way: PackedStringArray = []
		for e in range(1, 10):
			way.append("%.1f" % (hs[e].x - hs[e].y))
		var got: Array = [rp._ahead.get(k), full._ahead.get(k)]
		out += "; point %d: %s, read %.1f units back as %.1f%s, the tiles have %.1f where it is and %s along the way; its place at the turn's end: %s" % [k, "between two readings" if rp._kt[q] == 2 else "as it was read", (now - from).length() * r,
				rp._va[q].x - rp._va[q].y, "" if rp._kt[q] != 2 else " and %.1f on as %.1f" % [(to - now).length() * r, rp._vb[q].x - rp._vb[q].y], hs[0].x - hs[0].y, " ".join(way),
				" and ".join(got.map(func(g) -> String: return "not read" if g == null else "%.0f units off" % ((now - (g[0] as Vector3)).length() * r)))]
	return out


## How far along the ramp's line direction d lies.
## A half of the split, pulled back to 3,000 units: in a turn's first frame, are all the points there that each place's two windows reach over?
func _reach() -> void:
	const FAR: float = 3000.0
	const WIDE: float = 0.8   # a half's width over its height
	var tan_y: float = tan(deg_to_rad(RenderLook.FOV_DEG * 0.5))
	var ramp := RenderNearRamp.new()
	var lens: Vector3 = RenderNearRamp.spread(Transform3D(Basis.IDENTITY, Vector3(0.0, 300.0, FAR)), tan_y, WIDE)
	var half: float = FAR * tan_y * WIDE
	for k in range(4):
		ramp.update(S, tg.field, tg._pv, tg._hd, tg._sd, half, false, lens)
	var a: float = deg_to_rad(0.2)
	ramp.update(S, tg.field, tg._pv, (tg._hd * cos(a) + tg._sd * sin(a)).normalized(), (tg._sd * cos(a) - tg._hd * sin(a)).normalized(), half, true, lens)
	var side: float = float(RenderNearRamp.numbers().side)
	var n: int = 0
	var bad: int = 0
	var short: int = 0
	var wrong: int = 0
	var z: float = 20.0
	while z < FAR - 20.0:
		for q in range(-4, 5):
			var u: float = ramp.line.place(tg._pv, tg.field.R) + q / 4.0 * lens.x * (FAR - z)
			var lv: float = clampf(log(maxf(side * z / RenderNearRamp.STEP, 0.5)) / log(2.0) + 1.0, 0.0, float(RenderNearRamp.ROWS - 1))
			var miss: int = 0
			for r in [int(lv), mini(int(lv) + 1, RenderNearRamp.ROWS - 1)]:
				if r > int(lv) and lv - float(int(lv)) < 0.01:
					continue
				for at in [floori(u / RenderNearRamp.STEP), floori(u / RenderNearRamp.STEP) + 1]:
					var reach: int = 0 if r == 0 else 1 << (r - 1)
					miss = maxi(miss, maxi(ramp.line.lo - (at - reach), at + reach - (ramp.line.hi - 1)))
					if r > 0 and absf(ramp.line.rows[r * RenderNearRamp.N + (at & (RenderNearRamp.N - 1))] - RenderNearRamp._low(ramp.line, r, at)) > 0.001:   # (the card's own number)
						wrong += 1
			n += 1
			if miss > 0:
				bad += 1
				short = maxi(short, miss)
		z += 40.0
	_ok(n >= LEAST and bad == 0 and wrong == 0, "reach: in a narrow picture %.0f units back, turning: of %d places %d lack points of their windows (%d at most), and %d of the table's numbers aren't the lowest of theirs; %d points either side" % [FAR, n, bad, short, wrong,
			(ramp.line.hi - ramp.line.lo) / 2])


func _along(d: Vector3) -> float:
	return tg.ramp.line.place(d, tg.field.R)


## The line's point k from the match's ground: (before any hit, as it's dug).
func _point(k: int) -> Vector2:
	if not _own.has(k):
		var d: Vector3 = tg.ramp.line.at(32.0 * k, tg.field.R)
		var g: Vector2 = tg.field.line_ground(d)
		var top: float = maxf(g.y, 0.0) if g.x < 0.0 else g.y
		var was: float = maxf(g.x, top)
		var now: float = maxf(g.x + WorldStore.heightDelta(S, d.x, d.y, d.z), top)
		_own[k] = Vector2(was, now if now > was else lerpf(was, now, share))
	return _own[k]


## The lowest of the points within `reach` of the place u along the line, the points joined straight; with is: as they're dug, and most: how deep the deepest is dug there instead.
func _low(u: float, reach: int, is_dug: bool, most: bool = false) -> float:
	var a: int = floori(u / 32.0)
	var out: Array = [0.0, 0.0]
	for e in range(2):
		var lo: float = -1.0e9 if most else 1.0e9
		for k in range(a + e - reach, a + e + reach + 1):
			var p: Vector2 = _point(k)
			lo = maxf(lo, p.x - p.y) if most else minf(lo, p.y if is_dug else p.x)
		out[e] = lo
	return lerpf(out[0], out[1], u / 32.0 - float(a))


## The two stretches a place z in front lies between, in points to either side, and how far it is from the one to the other.
func _stretch(z: float) -> Array:
	var w: float = float(RenderNearRamp.numbers().side) * z / 32.0
	var a: int = 0
	var b: int = 1
	if w <= 0.5:
		return [0, 1, 0.0]
	while float(b) < w:
		a = b
		b *= 2
	return [a, b, log(w / (float(a) if a > 0 else 0.5)) / log(2.0)]


## What place p [x, z, direction] should be held to, from the match's own points: is_dug: with the hits; old: by the rule before.
func _want(p: Array, is_dug: bool, old: bool) -> float:
	var nd: Dictionary = RenderNearRamp.numbers()
	var u: float = _along(p[2])
	var st: Array = _stretch(p[1])
	var e: float = lerpf(_low(u, st[0], false), _low(u, st[1], false), st[2])
	var lim: float = e + _up(p[1])
	if not is_dug:
		return lim
	var dg: float = lerpf(_low(u, st[0], true, true), _low(u, st[1], true, true), st[2]) if old else e - lerpf(_low(u, st[0], true), _low(u, st[1], true), st[2])
	if dg <= 0.0:   # (lifted: that much at the line, less by a unit for each unit out)
		return lim if old else lim + maxf(-dg - p[1], 0.0)
	var dig: float = float(nd.dig)
	var far: float = dg / dig
	if RenderNearRamp.settles and not old:
		return lim - maxf(dg + _up(p[1]) - dig * p[1], 0.0)
	return lim - maxf(dg + (float(nd.slope) - dig) * minf(p[1], far) - float(nd.digBack) * maxf(p[1] - far, 0.0), 0.0)


## How far over the line's lowest ground land may stand z in front of it, by the data's numbers.
func _up(z: float) -> float:
	var nd: Dictionary = RenderNearRamp.numbers()
	var up: float = float(nd.slope) * z
	return minf(up, float(nd.top)) if float(nd.top) > 0.0 else up


## The rule before shows only on a slope along the line: there a crater's level floor is cut far deeper uphill. So the steepest dry place of the line, out of this picture and every window of it, gets a crater like the
## first, and both rules are worked out for it on the match's ground alone. Returns by how much the one before holds a place lower than the rule now, at most; where that is along the line; how steep it is there.
func _rule_before(x: float, deep: float) -> Array:
	var at: float = x
	var steep: float = 0.0
	var u: float = 0.0
	while u < SimConst.W:
		if absf(SimWrap.sdx(x, u)) > 8000.0 and tg.field.line_ground(_at(u, 0.0)).y < -1.0e8:
			var a: float = _land(_at(u - 130.0, 0.0))
			var b: float = _land(_at(u + 130.0, 0.0))
			if minf(a, b) > 20.0 and absf(b - a) > steep:
				steep = absf(b - a)
				at = u
		u += 320.0
	var on: Vector3 = _at(at, 0.0)
	WorldStore.add(S, on.x, on.y, on.z, 130.0, deep, 0.2, 1.0, 0, 0, float(S.T), 0)
	_own.clear()
	var most: float = 0.0
	for z in [20.0, 60.0, 120.0, 250.0, 400.0, 600.0, 850.0]:
		for q in range(-6, 7):
			var p: Array = [at + 100.0 * q, z, _at(at + 100.0 * q, z)]
			most = maxf(most, _want(p, true, false) - _want(p, true, true))
	_own.clear()
	return [most, SimWrap.sdx(x, at), steep]


## How deep the deepest point in place p's widest stretch is dug.
func _depth(p: Array) -> float:
	return _low(_along(p[2]), int(_stretch(p[1])[1]), true, true)


## How far the ramp takes the line's point nearest to u for dug.
func _opened(u: float) -> float:
	var q: int = roundi(u / RenderNearRamp.STEP) & (RenderNearRamp.N - 1)
	return tg.ramp.line.rows[q] - tg.ramp.line.rows[RenderNearRamp.N * RenderNearRamp.ROWS + q]


## In the picture as it stands, round strip x (its direction on): how much further the line's points are opened than the ground drawn there is cut. into: [the most, how many places, -].
func _with_the_cut(x: float, on: Vector3, into: Array) -> void:
	var u0: float = _along(on)
	for q in range(-12, 13):
		var u: float = (roundf(u0 / RenderNearRamp.STEP) + q) * RenderNearRamp.STEP
		var drawn: float = tg.surface_here(S, SimWrap.wrap(x + u - u0), 0.0)
		if is_nan(drawn):
			continue
		var was: float = tg.ramp.line.rows[roundi(u / RenderNearRamp.STEP) & (RenderNearRamp.N - 1)]
		into[0] = maxf(into[0], _opened(u) - maxf(was - drawn, 0.0) if _opened(u) > 0.0 else 0.0)
		into[1] += 1


## How deep the match's own marks cut the line at the deepest within place p's stretch, whatever share of it opens anything.
func _cut_deep(p: Array) -> float:
	var a: int = floori(_along(p[2]) / 32.0)
	var reach: int = int(_stretch(p[1])[1])
	var deep: float = 0.0
	for k in range(a - reach, a + reach + 2):
		var d: Vector3 = tg.ramp.line.at(float(k) * 32.0, tg.field.R)
		deep = maxf(deep, -WorldStore.heightDelta(S, d.x, d.y, d.z))
	return deep


## The line's lowest ground within w either side of x, place by place.
func _low_of(x: float, w: float) -> float:
	var lo: float = _land(_at(x, 0.0))
	var q: float = 8.0
	while q <= w:
		lo = minf(lo, minf(_land(_at(x - q, 0.0)), _land(_at(x + q, 0.0))))
		q += 8.0
	return lo


func _run() -> void:
	await process_frame
	RenderTileField.steady_fill = true   # the fill on its work clock: the same tiles whatever else the machine is doing
	main.started = true
	var got: int = 0
	_switch()
	for pl in planets:
		if _one(int(pl)):
			got += 1
		if got >= places:
			break
	_ok(got >= places, "%d places stood at (%d wanted)" % [got, places])
	print("NEAR RAMP: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)
