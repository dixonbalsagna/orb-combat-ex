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
##   5. what stands on the ground (height_at) is moved nowhere either, between the points too.
##   6. two craters, one over the other's edge: the newer one's rim isn't drawn inside the older bowl, before or after; rimEase off and on.
##
##   godot --headless --path . --script res://render/tools/floor_adds_check.gd [-- --floorsdeeper]   (the deeper of the two, as before: row 1 must fail) [-- --betweenpoints] (the floor worked out at the place itself, as before: rows 1 and 5 must fail)

const Drawn := preload("res://render/tools/drawn_ground.gd")
const WIDE: float = 240.0   # units: the crater's radius
const TRENCH: float = 30.0  # ... how deep the old trench is
const SLOPES: float = 4.0   # ... the least the ground beside the plain crater must stand over its middle: on dead level ground the floor has nothing to move, and row 2 proves nothing
const BAR: float = 0.6      # ... what a depth's note may be off (RenderTileField.NOTE_ROOM): under a pixel from 1,350 units off

var main: Node
var tg: RenderTileGround
var fd: RenderTileField
var S: SimState
var fails: int = 0
var beside: bool = "--beside" in OS.get_cmdline_user_args()   # the hill may lie on wider tiles too (the finest alone else, as where the fighters are)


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


## The level of the tile this pane draws at a planet direction, or -1: none lies there (out of the picture).
func _mesh_level(d: Vector3) -> int:
	var B: PackedFloat32Array = tg._buf
	for t in range(tg._drawn):
		var o: int = t * 16
		var w: float = d.dot(Vector3(B[o], B[o + 4], B[o + 8]))
		if w < 0.5:
			continue
		var size: float = B[o + 11]
		var a: float = (atan(d.dot(Vector3(B[o + 1], B[o + 5], B[o + 9])) / w) / (PI / 4.0) - B[o + 3]) / size
		var b: float = (atan(d.dot(Drawn.third(B, o)) / w) / (PI / 4.0) - B[o + 7]) / size
		if a >= 0.0 and a <= 1.0 and b >= 0.0 and b <= 1.0:
			return roundi(log(2.0 / size / float(RenderTileField.LEVEL0)) / log(2.0))
	return -1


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
		var wide: bool = false   # --beside: a tile one size up under it somewhere
		for a in range(16):
			var by: float = float(a) * PI / 8.0
			var e: Vector3 = _near(d, 1.15 * WIDE * cos(by), 1.15 * WIDE * sin(by))
			var p: PackedFloat64Array = WorldStore.parts(S, e.x, e.y, e.z)
			good = good and _own(e) > 100.0 and p[0] == 0.0 and p[1] == 0.0
			if steep and good:   # in the picture: the pane draws no tile out of it, and the row asks the drawn ground
				var mesh: int = _mesh_level(e)
				good = mesh >= (1 if beside else RenderTileField.LEVELS - 1)
				wide = wide or mesh == RenderTileField.LEVELS - 2
			if _own(e) - mid > float(top[1]):
				top = [by, _own(e) - mid]
		good = good and (steep or float(top[1]) >= SLOPES) and (wide or not beside or not steep)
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


## The tile height_at just read, and where in it: 0 made whole, 1 inside a copy of a wider one, 2 on such a copy's outermost points.
func _kind() -> int:
	for k in fd._layer:
		if int(fd._layer[k]) == fd._at_any:
			if not fd._drafts.has(k):
				return 0
			for g in [float(fd._at_q % RenderTileField.TEX) + fd._at_a, float(fd._at_q / RenderTileField.TEX) + fd._at_b]:
				if g < 1.01 or g > float(RenderTileField.CELLS) + 0.99:
					return 2
			return 1
	return 0


## The match's own ground at p, less the bowls the card draws by itself: what height_at should give.
func _match_at(p: Vector3) -> float:
	var m: PackedFloat64Array = WorldStore.parts(S, p.x, p.y, p.z)
	return _own(p) + WorldStore.combine(m[0], m[1], m[2], m[4]) - m[3]


## Every term of the ground at p: the match's, the tile's that shows it, and the new floors' over it.
func _terms(p: Vector3) -> String:
	var y: float = fd.height_at(p)
	var lay: int = fd._at_any
	var q: int = fd._at_q
	var fa: float = fd._at_a
	var fb: float = fd._at_b
	var m: PackedFloat64Array = WorldStore.parts(S, p.x, p.y, p.z)
	var out: String = "shown %.2f, match %.2f = bare %.2f, marks %.2f (its floor %.2f), groove %.2f, lip %.2f, less bowls %.2f" % [y, _match_at(p), _own(p), m[0], m[4], m[1], m[2], m[3]]
	var key: int = -1
	for k in fd._layer:
		if int(fd._layer[k]) == lay:
			key = int(k)
	var near_q: int = q + (1 if fa > 0.5 else 0) + (RenderTileField.TEX if fb > 0.5 else 0)
	var kept: PackedFloat32Array = fd._bs[lay]
	var h: float = fd._hs[lay][near_q]
	var dug: float = RenderTileField.dug_of(fd._cs[lay], near_q)
	var g: float = fd._groove_at(lay, q, fa, fb)
	out += "; tile level %d, key %d, point %d (%.3f, %.3f past %d): height %.2f, dug by its note %.2f, groove %.2f, bare it keeps %s" % [(key >> 3) & 7, key, near_q, fa, fb, q, h, dug, g, "%.2f" % kept[near_q] if kept.size() > near_q else "none"]
	for e in fd.floors:
		var u: float = (p - (e[1] as Vector3)).length() * float(e[2])
		out += "; floor of mark %d at %.3f radii: level %.2f, open %.2f, limit %s, moves %.2f" % [e[0], u, e[3], e[4], "%.2f" % RenderTileField.floor_most(e[5], p - (e[1] as Vector3), u, fd.R / float(e[2])) if e[5] != null else "none", fd.floor_lift(p, h, dug, true, g)]
	return out


## Every corner of the drawn mesh the floors reach round d, with the floors as if they were open: "tile, a, b" -> [height, the mesh tile's level, the level its ground is read from, is it on one of that ground's points].
func _drawn_now(d: Vector3, reach: float = 1.45 * WIDE) -> Dictionary:
	var out: Dictionary = {}
	var shut = tg.mat.get_shader_parameter("fl_b")
	if shut != null:
		var open := PackedVector4Array()
		for e in shut:
			open.append(Vector4(e.x, 1.0, e.z, e.w))
		tg.mat.set_shader_parameter("fl_b", open)
	var B: PackedFloat32Array = tg._buf
	for t in range(tg._drawn):
		var o: int = t * 16
		var n := Vector3(B[o], B[o + 4], B[o + 8])
		var u := Vector3(B[o + 1], B[o + 5], B[o + 9])
		var v: Vector3 = Drawn.third(B, o)
		var size: float = B[o + 11]
		if n.dot(d) < 0.3 or (Drawn._dir(n, u, v, B[o + 3] + 0.5 * size, B[o + 7] + 0.5 * size) - d).length() * fd.R > reach + 0.05 * WIDE + size * fd.R:
			continue
		var level: int = roundi(log(2.0 / size / float(RenderTileField.LEVEL0)) / log(2.0))
		var from: int = int(B[o + 15] / 16.0)
		var step: float = size * float(RenderTileField.level_n(from)) * 0.5   # the mesh's cells in cells of the ground it reads
		for q in range(26 * 26):
			var a: int = q % 26
			var b: int = q / 26
			if (Drawn._dir(n, u, v, B[o + 3] + float(a) / 25.0 * size, B[o + 7] + float(b) / 25.0 * size) - d).length() * fd.R > reach:
				continue
			var c: Array = Drawn._corner(S, main.pane, tg, fd, o, a, b, true)
			var g: Vector2 = ((c[0] as Vector2) / 25.0 * size + Vector2(B[o + 3] + 1.0, B[o + 7] + 1.0)) / size * step * 25.0
			out["%s %.6f %.6f %.6f, %d, %d" % [n.round(), B[o + 3], B[o + 7], size, a, b]] = [c[1], level, from, (g - g.round()).abs().length() < 0.02]
	if shut != null:
		tg.mat.set_shader_parameter("fl_b", shut)
	return out


func _dig(d: Vector3) -> void:
	WorldStore.add(S, d.x, d.y, d.z, WIDE, 80.0, 0.0, 1.0, 0, 0, S.T, 0)


func _run() -> void:
	await process_frame
	RenderTileField.steady_fill = true
	RenderTileField.floor_adds = "--floorsdeeper" not in OS.get_cmdline_user_args()   # (whatever the data says: render/core/main.gd has read that by now)
	RenderTileField.full_rims = "--fullrims" in OS.get_cmdline_user_args()
	RenderTileField.floor_at_points = "--betweenpoints" not in OS.get_cmdline_user_args()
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
	print("     the pane draws %d tiles; the hill's middle is on one of level %d (-1: none, out of the picture)" % [tg._drawn, _mesh_level(hill[0]) if not hill.is_empty() else -1])
	_ok(not hill.is_empty() and float(hill[2]) > 25.0, "there is dry ground in the picture with a hill beside it (%.0f units over the middle)" % (float(hill[2]) if not hill.is_empty() else 0.0))
	if hill.is_empty():
		_end()
		return
	var at: Vector3 = hill[0]
	var by: float = hill[1]
	var store0: PackedFloat64Array = S.store.duplicate()
	var n0: int = int(S.storeN)
	var h0: int = int(S.storeHash)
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
	var kinds := PackedInt32Array()
	for p in pts:
		was.append(fd.height_at(p))
		kinds.append(_kind() if kinds.size() >= between else 0)
	var terms: Array = []
	for i in range(between, pts.size()):
		terms.append(_terms(pts[i]))
	var first: PackedFloat64Array = was.duplicate()
	var most: Array = [0.0, 0.0, 0.0]   # by kind of tile: the most a point moved in a frame
	var at_worst: int = -1
	var worst: float = 0.0
	var gone: float = 0.0   # the most between the points
	var when: int = -1
	var over: int = -1
	var seen: Dictionary = _drawn_now(at)
	var sums: Dictionary = {}   # "mesh level, ground level, on a point" -> [corners, the most one moved in a frame]
	var finest: int = 0
	for k in seen:
		var e: Array = seen[k]
		var by_kind: String = "mesh of level %d on the ground of level %d, %s" % [e[1], e[2], "on its points" if e[3] else "between them"]
		sums[by_kind] = [int(sums.get(by_kind, [0, 0.0])[0]) + 1, 0.0]
		finest += 1 if e[1] >= RenderTileField.LEVELS - 1 and e[2] == RenderTileField.LEVELS - 1 else 0
	var corners: int = seen.size()
	var jump: float = 0.0
	var jump_t: int = -1
	var other: int = 0   # corners whose tile was changed for another on the way
	for t in range(600):
		_frame()
		if over < 0 and fd.floors.is_empty():
			over = t
		for i in range(pts.size()):
			var h: float = fd.height_at(pts[i])
			if i < between:
				gone = maxf(gone, absf(h - was[i]))
			else:
				most[kinds[i]] = maxf(most[kinds[i]], absf(h - was[i]))
				if absf(h - was[i]) > worst:
					worst = absf(h - was[i])
					when = t
					at_worst = i
			was[i] = h
		var now: Dictionary = _drawn_now(at)
		for k in seen:
			if not now.has(k) or now[k][2] != seen[k][2]:
				other += 1
				continue
			var gone_by: float = absf(float(now[k][0]) - float(seen[k][0]))
			var kind_: String = "mesh of level %d on the ground of level %d, %s" % [seen[k][1], seen[k][2], "on its points" if seen[k][3] else "between them"]
			if sums.has(kind_):
				sums[kind_][1] = maxf(sums[kind_][1], gone_by)
			if gone_by > jump:
				jump = gone_by
				jump_t = t
		seen = now
		if over >= 0 and t > over + 30:
			break
	_ok(over >= 0 and corners > 100 and (beside or finest > 100) and jump <= BAR, "1. when the tiles take the crater over (%d frames after it came; -1: never) nothing moves at %d corners of the drawn ground (over 100), %d of them on the finest tiles (over 100, but for --beside): %.2f units at most in a frame, %d frames after it came; %d corners had their tile changed" % [over, corners, finest, jump, jump_t, other])
	for k in sums:
		print("     %s: %d corners, %.2f units at most" % [k, sums[k][0], sums[k][1]])
	print("     told, not judged: height_at itself, at %d of the tiles' points, moved %.2f units at most, %d frames after it came (at a border it reads the wider tile, between that one's points)" % [pts.size() - between, worst, when])
	var many: Array = [0, 0, 0]
	for i in range(between, pts.size()):
		many[kinds[i]] += 1
	print("     which tiles (copies keep their ground: %s): %d points in tiles made whole moved %.2f units at most, %d inside copies of a wider tile %.2f, %d on such copies' edges %.2f" % [RenderTileField.copies_keep, many[0], most[0], many[1], most[1], many[2], most[2]])
	if at_worst >= 0:
		print("     the worst: %.2f of the crater's radius from its middle, kind %d, %.2f in the first picture, %.2f at the end" % [(pts[at_worst] - at).length() * fd.R / WIDE, kinds[at_worst], first[at_worst], was[at_worst]])
	var off: Array = [0, 0.0, 0, 0.0]   # against the match: points of the first picture over the bar, the most; the same at the end
	var said: int = 0
	print("     the floors' slope is held in the match: %s, in the picture: %s" % [WorldCraters.globeFlattenHeld(), RenderTileField._floor_holds()])
	for i in range(between, pts.size()):
		var m: float = _match_at(pts[i])
		off[0] += 1 if absf(first[i] - m) > BAR else 0
		off[1] = maxf(off[1], absf(first[i] - m))
		off[2] += 1 if absf(was[i] - m) > BAR else 0
		off[3] = maxf(off[3], absf(was[i] - m))
		if i == at_worst or (absf(first[i] - was[i]) > BAR and said < 8):
			said += 1
			print("     %s%.3f radii out, FIRST: %s" % ["THE WORST, " if i == at_worst else "", (pts[i] - at).length() * fd.R / WIDE, terms[i - between]])
			print("       AT THE END: %s" % _terms(pts[i]))
	print("     against the match: the first picture is off at %d points, %.2f at most; the tiles at the end at %d, %.2f at most" % off)
	print("     told, not judged: at %d places between the points height_at itself moved by up to %.2f units" % [between, gone])
	_ok(over >= 0 and worst <= BAR and gone <= BAR, "5. what stands on the ground isn't moved: height_at by %.2f units at most in a frame at %d of the tiles' points, by %.2f at %d places between them" % [worst, pts.size() - between, gone, between])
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
		var there: Array = _nodes(plain[0])
		for e in there:
			var h: float = (fd._hs[e[1]] as PackedFloat32Array)[e[2]]
			var dug: float = RenderTileField.dug_of(fd._cs[e[1]], e[2])
			var now: float = fd.floor_lift(e[0], h, dug, true, fd._groove_at(e[1], e[2], 0.0, 0.0))
			same = same and now == _was_rule(e[0], h, dug)
			moved += 1 if now != 0.0 else 0
		_ok(same and moved > 0, "2. a crater on plain ground (up to %.0f units over its middle): at %d of %d points its floor moves the ground, and at every point it's what it was, bit for bit" % [float(plain[2]), moved, there.size()])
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
	_two_craters(at, [store0, n0, h0])
	_end()


## The tiles' own points round d that height_at reads on the point itself, and the bare truth of each: [direction, the match's ground less the bowls].
func _truths(d: Vector3, reach: float) -> Array:
	var out: Array = []
	for k in fd._layer:
		if (int(k) >> 3) & 7 != RenderTileField.LEVELS - 1 or int(fd._layer[k]) >= RenderTileField.POOL:
			continue
		for q in range(26 * 26):
			var p: Vector3 = fd._point_dir(int(k), q % 26, q / 26)
			if (p - d).length() * fd.R < reach:
				fd.height_at(p)
				if minf(fd._at_a, 1.0 - fd._at_a) < 0.001 and minf(fd._at_b, 1.0 - fd._at_b) < 0.001:
					out.append([p, _match_at(p)])
	return out


## 6. Two craters with rims, one over the other's edge: the newer one's rim isn't laid inside the older bowl (WorldStore._sum), nor drawn there. With craters.json globe.rimEase off and on.
func _two_craters(d: Vector3, back: Array) -> void:
	var data: bool = WorldCraters.G_RIM_EASE
	for ease_on in [false, true]:
		for way in [["a big old one under a small new one", 240.0, 160.0, false], ["a small old one under a big new one", 160.0, 240.0, false], ["both in one frame", 240.0, 200.0, true]]:
			S.store = (back[0] as PackedFloat64Array).duplicate()
			S.storeN = back[1]
			S.storeHash = back[2]
			WorldCraters.G_RIM_EASE = ease_on
			_settle()
			var r0: float = way[1]
			var r1: float = way[2]
			var c: Vector3 = _near(d, r0 + 0.3 * r1, 0.0)
			WorldStore.add(S, d.x, d.y, d.z, r0, r0 / 3.0, 0.4 * r0 / 3.0, 1.0, 0, 0, S.T, 0)
			if not way[3]:
				_settle()
			WorldStore.add(S, c.x, c.y, c.z, r1, r1 / 3.0, 0.4 * r1 / 3.0, 1.0, 0, 0, S.T, 0)
			_frame()
			var fresh: int = fd.floors.size()
			var reach: float = 2.0 * r1
			var pts: Array = _truths(c, reach)
			var most: float = 0.0   # what the rule takes off a rim here, at most
			var listed: int = 0   # the older bowls the new craters' rims were found to reach into
			for e in fd.floors:
				listed += (e[6][3] as PackedInt32Array).size()
			var taken: float = 0.0   # what the picture's own sum takes off a rim here, at most
			var off: Array = [0.0, 0.0]   # against the match: the first picture, the tiles
			for p in pts:
				var m: PackedFloat64Array = WorldStore.parts(S, p[0].x, p[0].y, p[0].z)
				most = maxf(most, m[3] + m[4] - m[0])
				taken = maxf(taken, fd._rim_over(p[0], true))
				off[0] = maxf(off[0], absf(fd.height_at(p[0]) - float(p[1])))
			var seen: Dictionary = _drawn_now(c, reach)
			var corners: int = seen.size()
			var jump: float = 0.0
			var over: int = -1
			for t in range(600):
				_frame()
				if over < 0 and fd.floors.is_empty():
					over = t
				var now: Dictionary = _drawn_now(c, reach)
				for k in seen:
					if now.has(k) and now[k][2] == seen[k][2]:
						jump = maxf(jump, absf(float(now[k][0]) - float(seen[k][0])))
				seen = now
				if over >= 0 and t > over + 5:
					break
			for p in pts:
				off[1] = maxf(off[1], absf(fd.height_at(p[0]) - float(p[1])))
			var named: String = "%s, rims %s" % [way[0], "falling away inwards" if ease_on else "cut at the edge"]
			_ok(fresh == (2 if way[3] else 1) and pts.size() > 100 and corners > 100 and most > 5.0, "0. the stage for 6 (%s): %d new craters not in the tiles yet, %d points, %d drawn corners, the rule takes up to %.1f units off a rim (5 at least); told: %d older bowls in the picture's list, its own sum takes off up to %.2f" % [named, fresh, pts.size(), corners, most, listed, taken])
			_ok(over >= 0 and jump <= BAR and off[0] <= BAR and off[1] <= BAR, "6. %s: no drawn corner moves when the tiles take them over (%d frames after): %.2f units at most in a frame; off the match's ground by %.2f in the first picture, %.2f after" % [named, over, jump, off[0], off[1]])
	WorldCraters.G_RIM_EASE = data


func _end() -> void:
	print("FLOOR ADDS: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)
