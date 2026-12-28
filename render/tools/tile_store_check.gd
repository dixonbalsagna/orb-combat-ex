extends SceneTree
## The planet's own points, kept (RenderTileStore; data/render/still-ground.json kept; docs/rendering/kept-points.md): the second and third size of tile have a place of their own for the whole planet. It turns
## the switch on for itself, with closed edges, before the match starts.
## 1. names: no two tiles have the same place; the vertex stage's own number for a tile (tile_read.gdshaderinc tile_kept_layer, line for line here) is the store's; every point it asks for lies inside a block; no other shader reads the points for itself.
## 2. every tile of the two sizes that's made reads in the store what it was made with: height, kind of ground and water, at all 784 points.
## 3. where two blocks meet, they have the same digits, over the cube's edges too.
## 4. a flight half round the planet: every tile of the two sizes that was ever made is still there.
## 5. a great heap on an edge between two blocks, at a tile in the picture, then a trench, then that tile thrown away: 3 holds in every frame looked at, what changed has gone to the graphics card in the frame it changed, the
##    tile comes back by itself, at the game's own pace (it says after how many frames), and 2 and 3 hold in the end.
##   godot --headless --path . --script res://render/tools/tile_store_check.gd [-- --planet=4] [--size=big] [--no-share | --shifted | --shared]   (--no-share: a block's edge isn't given to the ones beside it: row 3
##   must fail; --no-ends: ... or only as far as the tile itself reaches, not where its outer row crosses that edge: row 3 must fail, and names the points; --shifted: every tile is looked for one point beside where it lies: row 2 must fail; --shared, on --size=big: the store off, tiles share the 800 places as they did: row 4 must fail;
##   --names-by-tick, at medium: a place is called a city or a village by when its ground is made, as it was: row 2 must fail)

const FLIGHT: int = 14            # places along the line,
const MOVE: float = 5200.0        # ... so far apart
const SAME: float = 0.01          # units: two sizes work out one place's height each for itself, and differ in the sixth digit where something was dug

var main: Node
var tg: RenderTileGround
var fd: RenderTileField
var S: SimState
var fails: int = 0
var planet: int = 4
var size: String = "medium"
var shifted: bool = false
var shared: bool = false
var _both := Vector2i.ZERO
var _named: int = 0
var _kinds_named: int = 0
var _whose_is: Array = []
var _whose_v: int = -1


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--planet="):
			planet = int(a.trim_prefix("--planet="))
		elif a.begins_with("--size="):
			size = a.trim_prefix("--size=")
	shifted = "--shifted" in OS.get_cmdline_user_args()
	shared = "--shared" in OS.get_cmdline_user_args()
	RenderTileStore.no_share = "--no-share" in OS.get_cmdline_user_args()
	RenderTileStore.no_ends = "--no-ends" in OS.get_cmdline_user_args()
	RenderTileField.names_by_place = not ("--names-by-tick" in OS.get_cmdline_user_args())
	RenderTileGround.pause_still = false
	RenderTileField.steady_fill = true   # the fill on its work clock: the same frames whatever else the machine is doing
	RenderTileField.steady_slice = RenderLook.TILE_FILL_US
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


func _settle() -> void:
	RenderTileField.steady_slice = 200000
	var quiet: int = 0
	for k in range(6000):
		_frame()
		quiet = quiet + 1 if fd.at_rest() else 0
		if quiet >= 8:
			break
	RenderTileField.steady_slice = RenderLook.TILE_FILL_US
	_ok(quiet >= 8, "the ground's work runs out")


## tile_kept_layer, line for line: the number the vertex stage has for a tile, from its place alone.
func _card_name(n: Vector3, cell: Vector2, across: float) -> int:
	var l0f: float = float(RenderTileField.LEVEL0)
	var q: float = floorf(across / l0f + 0.5)
	if q < 1.5 or q > 4.5:
		return -1
	var l0: int = int(l0f + 0.5)
	var m: int = int(q)
	var by: int = 2 if q < 2.5 else 1
	var c := Vector2i(int(cell.x + 0.5), int(cell.y + 0.5))
	var b := Vector2i(c.x / m, c.y / m)
	var o: Vector2i = (c - b * m) * by
	var f: int = 0 if n.x > 0.5 else (1 if n.x < -0.5 else (2 if n.y > 0.5 else (3 if n.y < -0.5 else (4 if n.z > 0.5 else 5))))
	return 32768 + ((by - 1) << 14) + (o.y << 12) + (o.x << 10) + (f * l0 + b.y) * l0 + b.x


func _names() -> void:
	var past: PackedStringArray = []
	for f in DirAccess.get_files_at("res://render/shaders"):
		if f == "tile_read.gdshaderinc":
			continue
		var text: String = FileAccess.get_file_as_string("res://render/shaders/" + f)
		for w in ["texelFetch(ids", "texelFetch(hts", "texture(ids", "texture(hts", "textureLod(ids", "textureLod(hts"]:
			if text.contains(w):
				past.append("%s: %s" % [f, w])
	_ok(past.is_empty(), "1. no shader reads a tile's points past tile_h and tile_id, which know where a kept tile's lie%s" % ("" if past.is_empty() else ": " + ", ".join(past)))
	var seen: Dictionary = {}
	var twice: int = 0
	var other: int = 0
	var out: int = 0
	var wide: int = 0
	for L in range(RenderTileField.LEVELS):
		var n: int = RenderTileField.level_n(L)
		for f in range(6):
			for j in range(n):
				for i in range(n):
					var k: int = RenderTileField.key_of(f, L, i, j)
					var at: int = RenderTileStore.place_of(k)
					var card: int = _card_name(RenderTileField.FACES[f][0], Vector2(i, j), float(n))
					if L < RenderTileStore.FIRST or L > RenderTileStore.LAST:
						other += 1 if at >= 0 or card >= 0 else 0
						wide += 1
						continue
					twice += 1 if seen.has(at) else 0
					seen[at] = true
					out += 1 if at < 0 or at >= RenderTileStore.tiles() else 0
					other += 1 if card != RenderTileStore.named(k) else 0
					for c in [Vector2i.ZERO, Vector2i(27, 0), Vector2i(0, 27), Vector2i(27, 27)]:
						var p: Vector2i = RenderTileStore.place(c, card)
						out += 1 if p.x < 0 or p.y < 0 or p.x >= RenderTileStore.SIDE or p.y >= RenderTileStore.SIDE or (card & 1023) >= 6 * RenderTileField.LEVEL0 * RenderTileField.LEVEL0 else 0
	_ok(seen.size() == RenderTileStore.tiles() and twice == 0 and other == 0 and out == 0, "1. %d tiles of the two sizes: %d places had twice, %d that the vertex stage names otherwise (or that aren't kept and get a name, of %d), %d outside" % [seen.size(), twice, other, wide, out])


## Every made tile's points beside what the store has where the vertex stage looks: [tiles, points, points apart, the most, kinds or water apart, where].
func _read() -> Array:
	var out: Array = [0, 0, 0, 0.0, 0, ""]
	for key in fd._layer:
		var k: int = key
		if RenderTileStore.place_of(k) < 0:
			continue
		out[0] += 1
		var slot: int = fd._layer[k]
		var hs: PackedFloat32Array = fd._hs[slot]
		var cs: PackedByteArray = fd._cs[slot]
		var b: int = RenderTileStore.block_of(k)
		var hd: PackedFloat32Array = fd.kept._h[b].get_data().to_float32_array()
		var cd: PackedByteArray = fd.kept._c[b].get_data()
		var name_: int = RenderTileStore.named(k)
		for y in range(28):
			for x in range(28):
				var p: Vector2i = RenderTileStore.place(Vector2i(x, y), name_)
				if shifted:
					p.x += 1 if p.x < RenderTileStore.SIDE - 1 else -1
				var e: int = p.y * RenderTileStore.SIDE + p.x
				var off: float = absf(hd[e] - hs[y * 28 + x])
				out[1] += 1
				if off > SAME:
					out[2] += 1
				if off > float(out[3]):
					out[3] = off
					out[5] = "tile %d of size %d, point %d %d: made with %.4f, kept %.4f" % [k, (k >> 3) & 7, x, y, hs[y * 28 + x], hd[e]]
				if cd.decode_u32(e * 4) != cs.decode_u32((y * 28 + x) * 4):
					out[4] += 1
					if not shifted and _kinds_named < 24:
						_kinds_named += 1
						_name_kind(k, x, y, cs.slice((y * 28 + x) * 4, (y * 28 + x) * 4 + 4), cd.slice(e * 4, e * 4 + 4))
	return out


## A point whose kind of ground or water the store has otherwise than the tile was made with: where it is, the two kinds, waters and marks, and what the match and a tile made now would say.
func _name_kind(k: int, x: int, y: int, made: PackedByteArray, has: PackedByteArray) -> void:
	var L: int = (k >> 3) & 7
	var n: int = RenderTileField.level_n(L)
	var d: Vector3 = RenderTileField.node_dir(k & 7, n, (k >> 6) & 511, (k >> 15) & 511, x - 1, y - 1)
	var px: float = SimWrap.wrap(float(S.frame0.x0) + atan2(d.dot(fd._t0), d.dot(fd._p0)) * fd.R)
	var pz: float = asin(clampf(d.dot(fd._s0), -1.0, 1.0)) * fd.R
	var now: String = "not asked"
	if fd.at_rest():
		var had: int = fd._job_key
		fd._start(k)
		var fresh: Array = fd._field_node(k & 7, n, (k >> 6) & 511, (k >> 15) & 511, x - 1, y - 1)
		fd._job_key = had
		now = "%s, water %.1f" % [_kind(int(fresh[1])), fresh[2]]
	var p: Vector2i = RenderTileStore.place(Vector2i(x, y), RenderTileStore.named(k)) - Vector2i(RenderTileStore.RIM, RenderTileStore.RIM)
	print("     another kind: face %d block %d, point %d %d of it (tile %d of size %d, its point %d %d%s): made with %s, water %d, mark %d; kept %s, water %d, mark %d; made now it would be %s; at the match's start it lay %.0f along and %.0f in front, %.2f in a town (%s there now)" % [k & 7, RenderTileStore.block_of(k), p.x, p.y, k, L, x - 1, y - 1,
			", past its edge" if x < 1 or y < 1 or x > 26 or y > 26 else "", _kind(made[0]), made.decode_u16(1), made[3], _kind(has[0]), has.decode_u16(1), has[3], now, px, pz, fd.place_at(px, pz), WorldBiomes.biomeAt(px)])


func _kind(id: int) -> String:
	return "%d (%s)" % [id, RenderBiomeLook.name_of(id)]


## Which points of each block a made tile has within its own edges: its level, or 0.
func _whose() -> Array:
	if _whose_v == fd.version and not _whose_is.is_empty():
		return _whose_is
	_whose_v = fd.version
	_whose_is = []
	for b in range(fd.kept._h.size()):
		var m := PackedByteArray()
		m.resize(RenderTileStore.SIDE * RenderTileStore.SIDE)
		_whose_is.append(m)
	for key in fd._layer:
		var k: int = key
		if RenderTileStore.place_of(k) < 0:
			continue
		var sp: Array = RenderTileStore.spot_of(k)
		var by: int = sp[1]
		var at: Vector2i = (sp[0] as Vector2i) + Vector2i(by, by)
		var m: PackedByteArray = _whose_is[RenderTileStore.block_of(k)]
		for y in range(RenderTileField.CELLS + 1):
			for x in range(RenderTileField.CELLS + 1):
				var e: int = (at.y + y * by) * RenderTileStore.SIDE + at.x + x * by
				m[e] = maxi(m[e], (k >> 3) & 7)
		_whose_is[RenderTileStore.block_of(k)] = m
	return _whose_is


## Every place two blocks share: [places, places with two heights, with two kinds]. _both: at how many of them both blocks have a made tile, and how many of those differ. The first few that differ are named.
func _edges() -> Vector3i:
	var made: Array = _whose()
	_both = Vector2i.ZERO
	var h: Array = []
	var c: Array = []
	for b in range(fd.kept._h.size()):
		h.append(fd.kept._h[b].get_data().to_float32_array())
		c.append(fd.kept._c[b].get_data())
	var out := Vector3i.ZERO
	var W: int = RenderTileStore.SIDE
	for b in range(h.size()):
		for s in range(4):
			var beside: Array = fd.kept._side(b, s)
			for t in range(RenderTileStore.SPAN + 1):
				var x: int = [0, t, RenderTileStore.SPAN, t][s] + RenderTileStore.RIM
				var y: int = [t, 0, t, RenderTileStore.SPAN][s] + RenderTileStore.RIM
				for o in beside[t]:
					out.x += 1
					var la: int = made[b][y * W + x]
					var lb: int = made[o.z][o.y * W + o.x]
					if la > 0 and lb > 0:
						_both.x += 1
					if h[b][y * W + x] != h[o.z][o.y * W + o.x]:
						if la > 0 and lb > 0:
							_both.y += 1
						if _named < 16:
							_named += 1
							print("     apart: face %d block %d, side %d, point %d of 100: %.4f, made there: %s; the other, face %d block %d, point %d %d: %.4f, made there: %s" % [b / (RenderTileField.LEVEL0 * RenderTileField.LEVEL0), b, s, t,
									h[b][y * W + x], "nothing" if la == 0 else "size %d" % la, o.z / (RenderTileField.LEVEL0 * RenderTileField.LEVEL0), o.z, o.x - RenderTileStore.RIM, o.y - RenderTileStore.RIM, h[o.z][o.y * W + o.x], "nothing" if lb == 0 else "size %d" % lb])
					out.y += 1 if h[b][y * W + x] != h[o.z][o.y * W + o.x] else 0
					out.z += 1 if c[b].decode_u32((y * W + x) * 4) != c[o.z].decode_u32((o.y * W + o.x) * 4) else 0
	return out


func _made() -> Dictionary:
	var out: Dictionary = {}
	for k in fd._layer:
		if RenderTileStore.place_of(k) >= 0:
			out[k] = true
	return out


## The match's camera, and its fighters as they're drawn, `by` units on along the line: the pane takes its own place from them every frame. The match itself stands still.
func _go(by: float) -> void:
	var now: PackedFloat64Array = main.host._cur.duplicate()
	for i in range(S.fighters.size() + 1):
		now[i * 3] = SimWrap.wrap(now[i * 3] + by)
	main.host._cur = now
	main.host._prev = now
	for k in range(40):
		_frame()


## The fighters themselves, `by` along the line, and the camera with them: _go moves the picture alone, and once the match runs it's back where they are.
func _fly(by: float) -> void:
	for f in S.fighters:
		f.x = SimWrap.wrap(f.x + by)
		f.y = maxf(WorldTerrain.groundY(S, f.x), 0.0) + 300.0
		f.vx = 0.0
		f.vy = 0.0
	for k in range(90):
		_frame(true)


func _near(d: Vector3, dx: float, dz: float) -> Vector3:
	var t1: Vector3 = (tg._hd - d * tg._hd.dot(d)).normalized()
	return (d + (t1 * dx + d.cross(t1) * dz) / fd.R).normalized()


func _says(r: Array) -> String:
	return "%d tiles, %d points: %d more than %.2f units from what the tile was made with (%.4f at most%s), %d with another kind of ground or water" % [r[0], r[1], r[2], SAME, r[3], "; " + str(r[5]) if float(r[3]) > SAME else "", r[4]]


func _run() -> void:
	await process_frame
	main.started = true
	RenderTileGround.rims = true
	RenderTileStore.on = not shared
	main.start_match(4, {"p1": false, "p2": false}, {"planet": planet, "planetSize": size, "intro": "skip", "horde": false})
	while main.host.loading() or not main._build_queue.is_empty():
		main.frame(1.0 / 60.0)
	S = main.host.S
	for k in range(60):
		_frame(true)
	tg = main.pane._tiles
	fd = tg.field
	_ok(fd.field_world and (fd.kept != null) == not shared, "planet %d, %s: the planet's own ground, %d wide tiles to a side, %s" % [planet, size, RenderTileField.LEVEL0, "its points kept" if fd.kept != null else "nothing kept"])
	if fd.kept == null and not shared:
		_end()
		return
	_names()
	_settle()
	if not shared:
		var r: Array = _read()
		_ok(r[0] > 0 and r[2] == 0 and r[4] == 0, "2. " + _says(r))
		var e: Vector3i = _edges()
		_ok(_both.x > 0 and e.y == 0 and e.z == 0, "3. %d places two blocks share, %d of them where both have a made tile: %d with two heights (%d of those), %d with two kinds" % [e.x, _both.x, e.y, _both.y, e.z])
	var ever: Dictionary = _made()
	var first: int = ever.size()
	for p in range(FLIGHT):
		_go(MOVE)
		_settle()
		ever.merge(_made())
	var now: Dictionary = _made()
	_ok(ever.size() > first and now.size() == ever.size(), "4. %d places on, %.0f units apart: %d tiles of the two sizes were made, %d before the flight; %d of them are gone" % [FLIGHT, MOVE, ever.size(), first, ever.size() - now.size()])
	if not shared:
		_dug()
	_end()


## The drawn tile of the store's finest size nearest the picture's middle that lies along an edge between two blocks: [the tile, the middle of that side]; empty when none does.
func _by_an_edge() -> Array:
	var out: Array = []
	var near: float = -2.0
	var L: int = RenderTileStore.LAST
	var m: int = (1 << L) - 1
	var half: int = RenderTileField.CELLS / 2
	for key in tg._mesh_at:
		var k: int = key
		if ((k >> 3) & 7) != L or not fd._layer.has(k):
			continue
		var i: int = (k >> 6) & 511
		var j: int = (k >> 15) & 511
		for s in range(4):
			if not [(i & m) == 0, (j & m) == 0, (i & m) == m, (j & m) == m][s]:
				continue
			var d: Vector3 = RenderTileField.node_dir(k & 7, RenderTileField.level_n(L), i, j, [0, half, RenderTileField.CELLS, half][s], [half, 0, half, RenderTileField.CELLS][s])
			if d.dot(tg._pv) > near:
				near = d.dot(tg._pv)
				out = [k, d]
	return out


## The match goes on till the ground's work has run out, at the game's own pace: [frames, looks, looks with an edge between blocks that had two heights or kinds, frames with something not yet on the card, the most blocks sent in one].
## back: a tile that's waited for; into frame_back goes the frame it came in, or -1.
func _watch(most: int, back: int = -1) -> Array:
	var out: Array = [0, 0, 0, 0, 0, -1]
	var seen: int = -1
	var quiet: int = 0
	for k in range(most):
		var was: int = fd.kept.sent
		_frame(true)
		out[0] = k + 1
		out[4] = maxi(out[4], fd.kept.sent - was)
		out[3] += 0 if fd.kept._due.is_empty() else 1
		if out[5] < 0 and back >= 0 and fd._layer.has(back):
			out[5] = k + 1
		if fd.kept.sent != seen and int(out[1]) < 40:
			seen = fd.kept.sent
			out[1] += 1
			var e: Vector3i = _edges()
			out[2] += 1 if e.y > 0 or e.z > 0 else 0
		quiet = quiet + 1 if fd.at_rest() else 0
		if quiet >= 8 and (back < 0 or out[5] >= 0):   # (a tile that's waited for is waited for: the row before this one stopped after 8 quiet frames and said it never came)
			break
	return out


func _dug() -> void:
	var had: bool = WorldTrench.on()
	WorldTrench.setOn(true)
	_fly(0.0)   # (the flight above moved the picture alone: until 2026-12-28 this row chose its tile on the far side of the planet, and as the match ran the camera went back to the fighters)
	_settle()
	var at: Array = _by_an_edge()
	for p in range(8):
		if not at.is_empty():
			break
		_fly(0.5 * MOVE)
		_settle()
		at = _by_an_edge()
	_ok(not at.is_empty(), "5. a tile in the picture lies along an edge between two blocks")
	if at.is_empty():
		return
	var again: int = at[0]
	var g: Vector3 = at[1]
	var sent0: int = fd.kept.sent
	var puts0: int = fd.kept.puts
	WorldStore.addHeap(S, [g.x, g.y, g.z], 1800.0, 350.0, S.T, 0)   # (a crater's bowl is the vertex stage's, and a trench only the finer sizes carry: neither changes a tile of these two)
	var w: Array = _watch(1800)
	_ok(fd.kept.sent > sent0 and w[1] > 1 and w[2] == 0 and w[3] == 0, "... a great heap on that edge, %.0f units from the picture's middle: %d tiles put in again and %d blocks sent (%d in one frame at most) in %d frames; of %d looks %d had an edge with two heights or kinds; in %d frames something changed hadn't gone to the graphics card" % [
			g.distance_to(tg._pv) * fd.R, fd.kept.puts - puts0, fd.kept.sent - sent0, w[4], w[0], w[1], w[2], w[3]])
	var mid: Vector3 = tg._pv
	for k in range(120):
		var a: Vector3 = _near(mid, 60.0 * float(k), 0.0)
		var b: Vector3 = _near(mid, 60.0 * float(k + 1), 0.0)
		WorldStore.addTrench(S, [a.x, a.y, a.z], [b.x, b.y, b.z], 80.0, 150.0, S.T, 0)
	w = _watch(1800)
	_ok(w[2] == 0 and w[3] == 0, "... a trench 7,200 long: of %d looks %d had an edge with two heights or kinds; in %d of %d frames something changed hadn't gone to the graphics card" % [w[1], w[2], w[3], w[0]])
	var there: bool = fd._layer.has(again)
	if there:   # (nothing in the game throws such a tile away: this asks whether one that's missing would be made)
		fd._keys[int(fd._layer[again])] = -1
		fd._layer.erase(again)
		fd.version += 1
		tg._walk_v = -1
	var seen: bool = tg._mesh_at.has(again) and fd._looked_at(again)
	w = _watch(1800, again)
	_ok(there and seen and int(w[5]) > 0 and w[2] == 0 and w[3] == 0, "... that tile thrown away (%s), %.0f units from the picture's middle and drawn there (%s): it's made again after %d frames at the game's own pace (-1: not in %d); of %d looks %d had an edge with two heights or kinds" % [
			there, g.distance_to(tg._pv) * fd.R, seen, w[5], w[0], w[1], w[2]])
	_settle()
	var r: Array = _read()
	var end: Vector3i = _edges()
	_ok(r[2] == 0 and r[4] == 0 and end.y == 0 and end.z == 0, "... once it's all made: %s; of %d places two blocks share, %d with a made tile in both, %d have two heights (%d of those), %d two kinds" % [_says(r), end.x, _both.x, end.y, _both.y, end.z])
	WorldTrench.setOn(had)


func _end() -> void:
	print("TILE STORE: %d check(s) failed" % fails)
	quit(0 if fails == 0 else 1)
