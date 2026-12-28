extends SceneTree
## Where two sizes of ground tile meet, both sides have the same edge, with nothing dug and every tile ready (docs/rendering/ground-openings.md 2; Research, docs/research/ground-seams.md).
## With distance a tile slides into the next wider size's shape: every other corner goes to its neighbour. At an edge between two sizes the finer tile must have finished that slide and the wider one mustn't have
## begun its own, or its corners, on every other tile line its whole edge, have moved away from the finer one's: up to a cell, with only the skirts behind it. Headless:
## 1. from many places, by the edges and corners of the planet's cube too, near and far off: the tiles chosen there, and each edge between two sizes as the vertex stage would draw it (drawn_ground.gd _corner);
##    looked at again with the camera up to 48 units on, since the tiles are chosen again only every 32 (RenderLook.TILE_WALK_STEP) and with a turn of the view;
## 2. ... and no two touching tiles more than one size apart, and no view out of places for its tiles (RenderTileGround.MAX_TILES);
## 3. the match's own view, its ground ready: at the corners the two sides share they have one height.
## ground_gap_check skips an edge that has moved away: it finds no ground there.
##   godot --headless --path . --script res://render/tools/size_seam_check.gd [-- --as-before]   (--as-before: tiles split and slid as until 2026-12-27: row 1 must fail)

const Drawn = preload("res://render/tools/drawn_ground.gd")
const VIEWS: int = 36
const OFF: Array[float] = [600.0, 1500.0, 3000.0, 6000.0, 12000.0, 25000.0]   # how far the camera stands from the line
const DRIFT: float = 48.0
const CELLS_AT: Array[int] = [0, 6, 12, 18, 24]   # the cells looked at along an edge
const LEAST: int = 2000      # ... and fewer than this many in all: the row saw too little to pass
const SAME: float = 0.01     # units
const SAME_H: float = 0.5

var main: Node
var tg: RenderTileGround
var fd: RenderTileField
var S: SimState
var fails: int = 0


func _initialize() -> void:
	RenderTileGround.seam_fit = not ("--as-before" in OS.get_cmdline_user_args())
	RenderTileField.steady_fill = true
	RenderTileField.steady_slice = 200000
	RenderTileField.steady_room = false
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


func _frame(run: bool = false) -> void:
	main.host.paused = not run
	main.host.film_in = [SimIntent.new(), SimIntent.new()]
	main.frame(1.0 / 60.0)


func _axes(o: int) -> Array:
	var B: PackedFloat32Array = tg._buf
	return [Vector3(B[o], B[o + 4], B[o + 8]), Vector3(B[o + 1], B[o + 5], B[o + 9]), Vector3(B[o + 2], B[o + 6], B[o + 10])]


## The direction of place p of the tile at o of the instance buffer, in its cells.
func _at(o: int, p: Vector2) -> Vector3:
	var x: Array = _axes(o)
	return Drawn._dir(x[0], x[1], x[2], tg._buf[o + 3] + p.x / 25.0 * tg._buf[o + 11], tg._buf[o + 7] + p.y / 25.0 * tg._buf[o + 11])


## ... and where direction d lies on it.
func _on(o: int, d: Vector3) -> Vector2:
	var x: Array = _axes(o)
	var w: float = d.dot(x[0])
	return Vector2(atan(d.dot(x[1]) / w) / (PI / 4.0) - tg._buf[o + 3], atan(d.dot(x[2]) / w) / (PI / 4.0) - tg._buf[o + 7]) / tg._buf[o + 11] * 25.0


## The edges between two sizes among the tiles drawn: [the wider one's place in the buffer, the finer one's, the cell's two ends on the wider one, how many sizes apart].
func _seams() -> Array:
	var out: Array = []
	for k in tg._mesh_at:
		var L: int = (int(k) >> 3) & 7
		var o: int = tg._mesh_at[k]
		for side in range(4):
			for q in CELLS_AT:
				var ends: Array = []
				for e in [0.0, 1.0]:
					var g: float = float(q) + e
					ends.append([Vector2(0.0, g), Vector2(25.0, g), Vector2(g, 0.0), Vector2(g, 25.0)][side])
				var past: Vector2 = (ends[0] + ends[1]) * 0.5 + [Vector2(-0.25, 0.1), Vector2(0.25, 0.1), Vector2(0.1, -0.25), Vector2(0.1, 0.25)][side]
				var d: Vector3 = _at(o, past)
				for M in range(L + 1, RenderTileGround.TILE_MAX_LEVEL + 1):
					var f: int = RenderTileField.key_at(d, M)
					if tg._mesh_at.has(f):
						out.append([o, tg._mesh_at[f], ends[0], ends[1], M - L])
						break
	return out


## How far, in units, the wider side of a seam has slid off its place, and how far the finer one still is from its own: [wider, finer].
func _slides(s: Array) -> Vector2:
	var B: PackedFloat32Array = tg._buf
	var wide: float = 0.0
	for p in [s[2], s[3]]:
		var g: Vector2 = Drawn._corner(S, main.pane, tg, fd, s[0], int(p.x), int(p.y), true)[0]
		wide = maxf(wide, g.distance_to(p) * B[s[0] + 11] * 0.5 * RenderTileField.edge() / 25.0)
	var o: int = s[1]
	var m: Vector2 = ((_on(o, _at(s[0], s[2])) + _on(o, _at(s[0], s[3]))) * 0.5).round()   # the finer one's corner between the two
	var h: Vector2 = Drawn._corner(S, main.pane, tg, fd, o, int(m.x), int(m.y), true)[0]
	var odd := Vector2(fposmod(floor((B[o + 3] + 1.0) / B[o + 11] + 0.5), 2.0), fposmod(floor((B[o + 7] + 1.0) / B[o + 11] + 0.5), 2.0))
	var e: Vector2 = h + odd
	var left: float = maxf(absf(e.x - 2.0 * roundf(e.x * 0.5)), absf(e.y - 2.0 * roundf(e.y * 0.5)))   # (settled: on every other line of its own grid)
	return Vector2(wide, left * B[o + 11] * 0.5 * RenderTileField.edge() / 25.0)


func _run() -> void:
	await process_frame
	main.started = true
	main.start_match(4, {"p1": true, "p2": true}, {"planet": 4, "intro": "skip", "horde": false})
	while main.host.loading() or not main._build_queue.is_empty():
		main.frame(1.0 / 60.0)
	S = main.host.S
	for k in range(120):
		_frame(true)
	tg = main.pane._tiles
	fd = tg.field
	var quiet: int = 0
	for k in range(4000):
		_frame()
		quiet = quiet + 1 if fd.at_rest() else 0
		if quiet >= 8:
			break
	_ok(quiet >= 8 and tg.stand_ins == 0, "the match's view, its ground ready (%d tiles still to come)" % tg.stand_ins)
	var here: Array = _seams()
	var most: float = 0.0
	var seen: int = 0
	for s in here:
		for p in [s[2], s[3]]:
			var c: Array = Drawn._corner(S, main.pane, tg, fd, s[0], int(p.x), int(p.y), true)
			var q: Vector2 = _on(s[1], _at(s[0], p)).round()
			var c2: Array = Drawn._corner(S, main.pane, tg, fd, s[1], int(q.x), int(q.y), true)
			most = maxf(most, absf(float(c[1]) - float(c2[1])))
			seen += 1
	_ok(seen > 0 and most < SAME_H, "3. the match's view: at %d corners shared by two sizes, one height (they differ by %.2f units at most)" % [seen, most])
	var rng := RandomNumberGenerator.new()
	rng.seed = 27
	var cells: int = 0
	var far: int = 0
	var full: int = 0
	var tiles: int = 0
	var bad: int = 0
	var worst := Vector2.ZERO
	for v in range(VIEWS):
		var p := Vector3(rng.randfn(), rng.randfn(), rng.randfn())
		if v % 3 == 1:   # by an edge of the cube
			p = Vector3(1.0, 1.0, rng.randf_range(-1.0, 1.0)) + 0.04 * p
		elif v % 3 == 2:   # ... by a corner
			p = Vector3(1.0, -1.0, 1.0) + 0.06 * p
		p = p.normalized()
		var a: float = rng.randf_range(0.0, TAU)
		var x: Vector3 = p.cross(Vector3(0.3, 0.5, 0.8)).normalized()
		tg._pv = p
		tg._hd = x * cos(a) + p.cross(x) * sin(a)
		tg._sd = tg._hd.cross(p)
		var d: float = OFF[(v / 3) % OFF.size()]
		tg._select(d, 0.1 * d, fd.R, Vector2(1280.0, 720.0))
		tiles += tg._drawn
		full += int(tg._drawn >= RenderTileGround.MAX_TILES)
		var seams: Array = _seams()
		cells += seams.size()
		for s in seams:
			far += int(int(s[4]) > 1)
		for m in range(5):
			var to: Vector3 = [Vector3.ZERO, tg._hd, -tg._hd, tg._sd, -tg._sd][m]
			tg._pv = (p + to * DRIFT / fd.R).normalized()
			for s in seams:
				if int(s[4]) == 1:
					var w: Vector2 = _slides(s)
					bad += int(w.x > SAME or w.y > SAME)
					worst = worst.max(w)
	_ok(cells >= LEAST and bad == 0, "1. %d places of %d views where two sizes meet, the camera at five places each: %d with an edge in a slide (the wider side's is off its place by %.2f units at most, the finer side's by %.2f)" % [cells, VIEWS, bad, worst.x, worst.y])
	_ok(cells >= LEAST and far == 0 and full == 0, "2. %d places more than one size apart, %d views out of places for tiles (%d a view)" % [far, full, tiles / VIEWS])
	print("SIZE SEAMS: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)
