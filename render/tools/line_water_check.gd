extends SceneTree
## By a lake the sight line the ground in front of the fighters is held to ends on the water's top, not on the lake's bed (RenderTileGround.line_water; docs/rendering/pending/line-water). Two fighters are
## stood on lakes of the planets below, and what the pane last gave its materials is read back, headless. For each lake:
##   1. found: a lake DEEP deep or more, WIDE columns of water either side, over the sea, with the camera on it;
##   2. line: well inside the lake the line lies no lower than the water, by the MATCH'S own water (WorldWater.surfaceAt), not the tiles';
##   3. in front: no water, and no bank that stands at the water's level or over it, is drawn under that level in front of the fighters (tile_fore's twin, fore_at);
##   4. only there: where no water stands the line is what it was, to the last digit, and nowhere is it lower;
##   5. turning: with the line at another heading, as while the ring turns, row 2 holds by the tiles' water;
##   6. as it was: with the switch off rows 2 and 3 are out by SEEN or more, or this check looks at nothing.
##   godot --headless --path . --script res://render/tools/line_water_check.gd [-- --as-before]
## --as-before: the line stays on the bed: rows 2, 3 and 5 must fail. The last line is "LINE WATER: N check(s) failed".

const PLANETS: Array = [7, 47, 21, 3, 11, 4]
const LAKES: int = 2              # how many lakes, each on a planet of its own
const DEEP: float = 60.0          # units: a body is 75 tall
const WIDE: int = 10              # columns of water either side of the middle (32 units each)
const OVER_SEA: float = 20.0
const LINE_TOL: float = 6.0       # units: a lake's depth is kept in steps of 4 on the card, and its level is the same all over
const SEEN: float = 30.0          # units: what the fault must come to with the switch off
const LEAST: int = 6              # places a row must have had to read

var main: Node
var fails: int = 0
var as_before: bool = false


func _initialize() -> void:
	as_before = OS.get_cmdline_user_args().has("--as-before")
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


func _setup(planet: int) -> Dictionary:
	return {"horde": false, "planet": planet, "touch": 3, "planetGen": RenderTileGround.gen, "intro": "skip"}


## The middle of the match's deepest wide lake on the fighters' line, -1 for none.
func _lake(S: SimState) -> float:
	var n: int = SimConst.NC
	var wet := PackedFloat32Array()
	for i in range(n):
		var x: float = (float(i) + 0.5) * SimConst.COL
		var d: float = WorldWater.depthOf(S, i)
		wet.append(d if d >= WorldWater.MIN_DEPTH and WorldWater.surfaceAt(S, x) > OVER_SEA else 0.0)
	var best: float = DEEP
	var at: float = -1.0
	for i in range(n):
		if wet[i] < best:
			continue
		var all_wet: bool = true
		for k in range(-WIDE, WIDE + 1):
			all_wet = all_wet and wet[posmod(i + k, n)] > 0.0
		if all_wet:
			best = wet[i]
			at = (float(i) + 0.5) * SimConst.COL
	return at


## The ground's frame again with the camera where it is and no tick (fore_line_check).
func _again(tg: RenderTileGround, n: int) -> void:
	main.host._marks0 = int(main.host.S.storeN)
	for k in range(n):
		tg.apply(main.host, main.pane.view_cam_x, Vector2(1280, 720))


func _settle(tg: RenderTileGround) -> bool:
	var quiet: int = 0
	for k in range(6000):
		var v: int = tg.field.version
		_again(tg, 1)
		quiet = quiet + 1 if tg.field.version == v and tg.field._rebake.is_empty() else 0
		if quiet >= 240:
			return true
	return false


## The line read again where the camera stands, with the switch on or off.
func _reread(tg: RenderTileGround, on: bool) -> void:
	RenderTileGround.line_water = on
	tg._prof_x += 64.0
	tg._prof_o = NAN
	_again(tg, 1)


## How far the line lies under the match's own water, where that stands two columns either side: [places, the worst].
func _under_water(S: SimState, tg: RenderTileGround) -> Array:
	var n: int = 0
	var worst: float = 0.0
	for k in range(tg._prof.size()):
		var d: Vector3 = tg._prof_at[k]
		var x: float = SimWrap.wrap(main.pane.view_cam_x + atan2(d.dot(tg._hd), d.dot(tg._pv)) * tg.field.R)
		var top: float = WorldWater.surfaceAt(S, x)
		if top <= OVER_SEA:
			continue
		var inside: bool = true
		for q in range(-2, 3):
			inside = inside and WorldWater.depthOf(S, posmod(int(floor(x / SimConst.COL)) + q, SimConst.NC)) >= WorldWater.MIN_DEPTH
		if inside:
			n += 1
			worst = maxf(worst, top - float(tg._prof[k]))
	return [n, worst]


## The planet direction at a place in the pane's chart: tile_chart's, the other way.
func _dir(tg: RenderTileGround, p: Vector2) -> Vector3:
	var r: float = p.length()
	if r < 1.0e-3:
		return tg._pv
	return (tg._pv * cos(r / tg._reff) + (tg._hd * p.x + tg._sd * p.y) / r * sin(r / tg._reff)).normalized()


## In front of the fighters, over the lake's middle: how far what stands at the lake's level or over it is drawn under that level: [places, the worst].
func _in_front(tg: RenderTileGround, level: float) -> Array:
	var n: int = 0
	var worst: float = 0.0
	for z in range(40, 401, 40):   # (further out the line is read past the lake's own ends)
		for x in range(-80, 81, 40):
			var p := Vector2(float(x), float(z))
			var d: Vector3 = _dir(tg, p)
			var y: float = maxf(tg.field.height_at(d), tg.field.water_top(d))   # the water's top, or the bank's
			if y < level - LINE_TOL:
				continue
			n += 1
			worst = maxf(worst, level - tg.fore_at(y, p))
	return [n, worst]


func _one(planet: int) -> bool:
	main.start_match(1, {"p1": false, "p2": false}, _setup(planet))
	while main.host.loading() or not main._build_queue.is_empty():
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var x: float = _lake(S)
	if S.frame == null or x < 0.0:
		return false
	var level: float = WorldWater.surfaceAt(S, x)
	for k in range(900):   # the two on the water, and the camera with them
		for i in range(2):
			var f = S.fighters[i]
			f.x = SimWrap.wrap(x + (90.0 if i == 1 else -90.0))
			f.y = level
			f.vx = 0.0
			f.vy = 0.0
		main.host.film_in = [SimIntent.new(), SimIntent.new()]
		main.frame(1.0 / 60.0)
		if k >= 90 and absf(SimWrap.sdx(x, main.pane.view_cam_x)) < 60.0:
			break
	var tg: RenderTileGround = main.pane._tiles
	var still: bool = _settle(tg)
	var lens = tg.mat.get_shader_parameter("fore_cam")
	_ok(still and absf(SimWrap.sdx(x, main.pane.view_cam_x)) < 60.0 and lens != null and lens.y > level, "found: planet %d, a lake %.0f deep at x %.0f, its water at %.0f; the camera %.0f units off, the lens at %.0f" % [planet, WorldWater.depthAt(S, x), x, level, absf(SimWrap.sdx(x, main.pane.view_cam_x)), lens.y if lens != null else NAN])
	_reread(tg, false)
	var was: PackedFloat32Array = tg._prof.duplicate()
	var line0: Array = _under_water(S, tg)
	var front0: Array = _in_front(tg, level)
	_reread(tg, not as_before)
	var line1: Array = _under_water(S, tg)
	var front1: Array = _in_front(tg, level)
	_ok(line1[0] >= LEAST and line1[1] <= LINE_TOL, "line: at %d of its points in the lake it lies at most %.1f units under the match's own water (%.0f allowed; %.1f as it was)" % [line1[0], line1[1], LINE_TOL, line0[1]])
	_ok(front1[0] >= LEAST and front1[1] <= LINE_TOL, "in front: at %d places the water, and the bank at its level or over it, are drawn at most %.1f units under that level (%.0f allowed; %.1f as it was)" % [front1[0], front1[1], LINE_TOL, front0[1]])
	var dry: int = 0
	var moved: int = 0
	var lower: int = 0
	for k in range(tg._prof.size()):
		var d: Vector3 = tg._prof_at[k]
		tg.field.height_at(d)
		if tg.field.top_there(d) <= -1.0e8:
			dry += 1
			moved += 1 if tg._prof[k] != was[k] else 0
		lower += 1 if tg._prof[k] < was[k] else 0
	_ok(was.size() == tg._prof.size() and moved == 0 and lower == 0, "only there: of %d points with no water by them %d moved, and %d of all %d are lower than they were" % [dry, moved, lower, was.size()])
	# the ring turned about the lake's middle
	var fr = S.frame
	var a: float = SimWrap.sdx(float(fr.x0), x) / tg.field.R
	var p0 := Vector3(fr.px, fr.py, fr.pz)
	var t0 := Vector3(fr.tx, fr.ty, fr.tz)
	var mid: Vector3 = (p0 * cos(a) + t0 * sin(a)).normalized()
	var way: Vector3 = (t0 * cos(a) - p0 * sin(a)).normalized()
	way = (way * cos(0.3) + mid.cross(way) * sin(0.3)).normalized()
	var hd: Vector3 = tg._hd
	RenderTileGround.shown = PackedFloat64Array([mid.x, mid.y, mid.z, way.x, way.y, way.z, x])
	_settle(tg)
	_reread(tg, not as_before)
	var n: int = 0
	var worst: float = 0.0
	for k in range(tg._prof.size()):
		var top: float = tg.field.water_top(tg._prof_at[k])
		if top > OVER_SEA:
			n += 1
			worst = maxf(worst, top - float(tg._prof[k]))
	_ok(tg._hd.dot(hd) < 0.999 and n >= LEAST and worst <= LINE_TOL, "turning: at another heading over the lake it lies at most %.1f units under the water at %d of its points (%.0f allowed)" % [worst, n, LINE_TOL])
	RenderTileGround.shown = PackedFloat64Array()
	_ok(line0[1] >= SEEN and front0[1] >= SEEN, "as it was: with the switch off the line lay %.1f units under the water, and what's in front was drawn %.1f under it (%.0f wanted)" % [line0[1], front0[1], SEEN])
	return true


func _run() -> void:
	await process_frame
	RenderTileField.steady_fill = true   # the fill on its work clock: the same tiles whatever else the machine is doing
	main.started = true
	var got: int = 0
	for pl in PLANETS:
		if _one(int(pl)):
			got += 1
		else:
			print("     planet %d: no lake that deep and wide on the line" % int(pl))
		if got >= LAKES:
			break
	_ok(got >= LAKES, "%d lakes stood on (%d wanted)" % [got, LAKES])
	print("LINE WATER: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)
