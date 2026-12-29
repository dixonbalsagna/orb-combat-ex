extends SceneTree
## A new crater's level floor over an old trench (RenderTileField.floor_adds; docs/rendering/pending/floor-adds/README.md). The match and the tiles add the two depths; the picture, till the tiles have the crater,
## showed the deeper of them, and the ground sank when they took over. Heights are read as if the bowl were open already, so its opening doesn't count.
##   0. the stage: beside the new bowl the floor cuts into a hill where a trench runs, and the two rules differ there;
##   1. when the tiles take the crater over, nothing moves at any of the tiles' own points, where the card works the floor out (drawn_ground.gd _corner). Between two points height_at works it out at the
##      place itself and a finest tile draws a straight line: that is told beside it, not judged;
##   2. a crater on plain ground is, bit for bit, what it was;
##   3. with the switch off everything is as it was: the same numbers to the card, the same floor over a trench;
##   4. the picture's own sum (read back from its material) is the field's.
##
##   godot --headless --path . --script res://render/tools/floor_adds_check.gd [-- --floorsdeeper]   (the deeper of the two, as before: row 1 must fail)

const Drawn := preload("res://render/tools/drawn_ground.gd")
const WIDE: float = 240.0   # units: the crater's radius
const TRENCH: float = 30.0  # ... how deep the old trench is
const BAR: float = 0.6      # ... what a depth's note may be off (RenderTileField.NOTE_ROOM): under a pixel from 1,350 units off

var main: Node
var tg: RenderTileGround
var fd: RenderTileField
var S: SimState
var fails: int = 0


func _initialize() -> void:
	var vpn := SubViewport.new()
	vpn.size = Vector2i(1280, 720)
	root.add_child(vpn)
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	vpn.add_child(main)
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	fails += 0 if cond else 1


func _frame() -> void:
	main.host._marks0 = int(S.storeN)
	main.host.acc += SimConst.DT
	tg.apply(main.host, main.pane.view_cam_x, Vector2(1280, 720))


func _settle() -> void:
	var slice: int = RenderTileField.steady_slice
	RenderTileField.steady_slice = 200000
	var quiet: int = 0
	for k in range(30000):
		_frame()
		quiet = quiet + 1 if fd.at_rest() and fd._off_late.is_empty() and not fd._off_open and int(S.storeN) == fd._marks_n and int(S.storeHash) == fd._marks_hash else 0
		if quiet >= 12:
			break
	RenderTileField.steady_slice = slice
	if quiet < 12:
		_ok(false, "the ground's work runs out")


func _near(d: Vector3, dx: float, dz: float) -> Vector3:
	var t1: Vector3 = (tg._hd - d * tg._hd.dot(d)).normalized()
	return (d + (t1 * dx + d.cross(t1) * dz) / fd.R).normalized()


func _own(d: Vector3) -> float:
	return WorldStore._fieldH(S, d.x, d.y, d.z)


## Dry ground with no mark on it: [its middle, the bearing where the hill beside a crater there stands highest over it, by how much]. steep: one with a hill, else one with none.
func _place(steep: bool, not_at: Vector3) -> Array:
	var best: Array = []
	for q in range(240):
		var d: Vector3 = _near(tg._pv, 450.0 * float((q % 12 + 1) / 2) * (1.0 if q % 2 == 0 else -1.0), 900.0 - 450.0 * float(q / 12) * 0.5)
		if not_at != Vector3.ZERO and (d - not_at).length() * fd.R < 1500.0:
			continue
		var mid: float = _own(d)
		var good: bool = mid > 150.0
		var top: Array = [0.0, -1.0e9]
		for a in range(16):
			var by: float = float(a) * PI / 8.0
			var e: Vector3 = _near(d, 1.15 * WIDE * cos(by), 1.15 * WIDE * sin(by))
			var p: PackedFloat64Array = WorldStore.parts(S, e.x, e.y, e.z)
			good = good and _own(e) > 100.0 and p[0] == 0.0 and p[1] == 0.0
			if _own(e) - mid > float(top[1]):
				top = [by, _own(e) - mid]
		if good and (best.is_empty() or (float(top[1]) > float(best[2])) == steep):
			best = [d, top[0], top[1]]
	return best


func _arr(d: Vector3) -> Array:
	return [d.x, d.y, d.z]


## The floor over a tile's point as it was before floor_adds, written out: the lower of what the tile's marks dug and the new floor.
func _was_rule(d: Vector3, h: float, dug: float) -> float:
	var ease: float = 1.0 / (WorldCraters.globeFlattenFade() - 1.0)
	var cut: float = 0.0
	for e in fd.floors:
		var u: float = (d - (e[1] as Vector3)).length() * float(e[2])
		var w: float = 1.0 - clampf((u - 1.0) * ease, 0.0, 1.0)
		if w <= 0.0:
			continue
		var may: float = RenderTileField.floor_most(e[5], d - (e[1] as Vector3), u, fd.R / float(e[2])) if e[5] != null else INF
		w *= w * (3.0 - 2.0 * w)
		cut = minf(cut, maxf(w * minf(0.0, float(e[3]) - h - dug), -may))
	return minf(0.0, dug + cut)


## Every stored point the floors reach round d: [its direction, layer, place in it].
func _nodes(d: Vector3) -> Array:
	var out: Array = []
	for k in fd._layer:
		var L: int = (int(k) >> 3) & 7
		if L == 0 or int(fd._layer[k]) >= RenderTileField.POOL:
			continue
		var n: int = RenderTileField.level_n(L)
		var c: Vector3 = RenderTileGround._center(int(k) & 7, n, (int(k) >> 6) & 511, int(k) >> 15)
		if (c - d).length() * fd.R > 1.5 * WIDE + RenderTileField.edge() / float(n):
			continue
		for j in range(1, RenderTileField.TEX - 2):
			for i in range(1, RenderTileField.TEX - 2):
				var p: Vector3 = fd._point_dir(int(k), i - 1, j - 1)
				if (p - d).length() * fd.R < 1.45 * WIDE:
					out.append([p, int(fd._layer[k]), j * RenderTileField.TEX + i])
	return out


func _dig(d: Vector3) -> void:
	WorldStore.add(S, d.x, d.y, d.z, WIDE, 80.0, 0.0, 1.0, 0, 0, S.T, 0)


func _run() -> void:
	await process_frame
	RenderTileField.steady_fill = true
	RenderTileField.floor_adds = "--floorsdeeper" not in OS.get_cmdline_user_args()   # (whatever the data says: render/core/main.gd has read that by now)
	WorldTrench.setOn(true)
	WorldCraters.setCutOnly(true)
	main.start_match(4, {"p1": false, "p2": false}, {"horde": true, "intro": false, "planet": 4, "touch": 3, "planetGen": 3, "planetSize": "medium"})
	while main.host.loading():
		main.frame(1.0 / 60.0)
	S = main.host.S
	for t in range(40):
		main.host.film_in = [SimIntent.new(), SimIntent.new()]
		main.frame(1.0 / 60.0)
	tg = main.pane._tiles
	fd = tg.field
	_settle()
	print("FLOOR ADDS: %s, the texture has a second number: %s, trenches laid from the floor: %s, craters only cut: %s, floors in their first frame: %s" % ["on" if RenderTileField.floor_adds else "OFF", fd._two, WorldTrench.cutsFromFloor(), WorldCraters.globeCutOnly(), RenderTileField.floor_now and fd.together])
	var hill: Array = _place(true, Vector3.ZERO)
	_ok(not hill.is_empty() and float(hill[2]) > 25.0, "there is dry ground with a hill beside it (%.0f units over the middle)" % (float(hill[2]) if not hill.is_empty() else 0.0))
	if hill.is_empty():
		_end()
		return
	var at: Vector3 = hill[0]
	var by: float = hill[1]
	WorldStore.addTrench(S, _arr(_near(at, 1.02 * WIDE * cos(by), 1.02 * WIDE * sin(by))), _arr(_near(at, 1.7 * WIDE * cos(by), 1.7 * WIDE * sin(by))), TRENCH, 60.0, S.T, 0)
	_settle()
	var pts: Array = []   # the places between: 20 apart, first; then the tiles' own points
	for z in range(-18, 19):
		for x in range(-18, 19):
			pts.append(_near(at, 20.0 * float(x), 20.0 * float(z)))
	_dig(at)
	_frame()
	var nodes: Array = _nodes(at)
	var gap: float = 0.0
	var twin: float = 0.0
	var trench: int = 0
	var off_same: bool = true
	for e in nodes:
		var h: float = (fd._hs[e[1]] as PackedFloat32Array)[e[2]]
		var dug: float = RenderTileField.dug_of(fd._cs[e[1]], e[2])
		var g: PackedFloat32Array = fd._gs[e[1]]
		var cut: float = -g[e[2]] if g.size() > int(e[2]) else 0.0
		if cut < 5.0:
			continue
		trench += 1
		gap = maxf(gap, _was_rule(e[0], h, dug) - fd.floor_lift(e[0], h, dug, true, cut))
		twin = maxf(twin, absf(fd.floor_lift(e[0], h, dug, false, cut) - Drawn.floors(tg, e[0], h, dug, cut)))
		off_same = off_same and fd.floor_lift(e[0], h, dug, true) == _was_rule(e[0], h, dug)
	_ok(not fd.floors.is_empty() and trench > 0 and gap > 5.0, "0. the stage: %d new floor(s) not in the tiles yet, %d points of the trench under them, the two rules up to %.1f units apart (5 at least, or this proves nothing)" % [fd.floors.size(), trench, gap])
	var between: int = pts.size()
	var have: Dictionary = {}
	for e in nodes:   # (a wide tile's points are a finer one's too)
		var at_p := Vector3i((e[0] as Vector3) * fd.R)
		if not have.has(at_p):
			have[at_p] = true
			pts.append(e[0])
	var was := PackedFloat64Array()
	for p in pts:
		was.append(fd.height_at(p))
	var worst: float = 0.0
	var gone: float = 0.0   # the most between the points
	var when: int = -1
	var over: int = -1
	for t in range(600):
		_frame()
		if over < 0 and fd.floors.is_empty():
			over = t
		for i in range(pts.size()):
			var h: float = fd.height_at(pts[i])
			if i < between:
				gone = maxf(gone, absf(h - was[i]))
			elif absf(h - was[i]) > worst:
				worst = absf(h - was[i])
				when = t
			was[i] = h
		if over >= 0 and t > over + 30:
			break
	_ok(over >= 0 and pts.size() - between > 100 and worst <= BAR, "1. when the tiles take the crater over (%d frames after it came; -1: never) nothing moves at %d of the tiles' points (over 100): %.2f units at most in a frame, %d frames after it came" % [over, pts.size() - between, worst, when])
	print("     told, not judged: at %d places between the points height_at itself moved by up to %.2f units" % [between, gone])
	_settle()
	# 2 and 3: plain ground
	var plain: Array = _place(false, at)
	_ok(not plain.is_empty(), "there is plain ground a way off")
	if not plain.is_empty():
		_dig(plain[0])
		_frame()
		var same: bool = true
		var moved: int = 0
		var two: bool = fd._two
		for e in _nodes(plain[0]):
			var h: float = (fd._hs[e[1]] as PackedFloat32Array)[e[2]]
			var dug: float = RenderTileField.dug_of(fd._cs[e[1]], e[2])
			var now: float = fd.floor_lift(e[0], h, dug, true, fd._groove_at(e[1], e[2], 0.0, 0.0))
			same = same and now == _was_rule(e[0], h, dug)
			moved += 1 if now != 0.0 else 0
		_ok(same and moved > 0, "2. a crater on plain ground: at %d points its floor moves the ground, and at every point it's what it was, bit for bit" % moved)
		var lay: int = nodes[0][1] if not nodes.is_empty() else 0
		for e in nodes:
			if (fd._gs[e[1]] as PackedFloat32Array).size() > 0:
				lay = e[1]
		var heights: PackedByteArray = (fd._hs[lay] as PackedFloat32Array).to_byte_array()
		var red: bool = true
		if two:
			var both: PackedFloat32Array = (fd._pictures(fd._hs[lay], fd._cs[lay], fd._gs[lay])[0] as Image).get_data().to_float32_array()
			for q in range(RenderTileField.TEX * RenderTileField.TEX):
				red = red and both[q * 2] == (fd._hs[lay] as PackedFloat32Array)[q]
		fd._two = false
		var pic: Image = fd._pictures(fd._hs[lay], fd._cs[lay], fd._gs[lay])[0]
		var none: float = 0.0
		for q in range(RenderTileField.TEX):
			none = maxf(none, fd._groove_at(lay, q * 26, 0.3, 0.3))
		fd._two = two
		_ok(pic.get_format() == Image.FORMAT_RF and pic.get_data() == heights and none == 0.0 and off_same, "3. the switch off: the card gets the same numbers as before (%s), and the floor over a trench is what it was (%s)" % [pic.get_data() == heights, off_same])
		_ok(red, "... and on, the heights themselves go to the card unchanged")
	_ok(twin < 0.001, "4. the picture's own sum over the trench is the field's, to %.4f units" % twin)
	_end()


func _end() -> void:
	print("FLOOR ADDS: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)
