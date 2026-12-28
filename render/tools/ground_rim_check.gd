extends SceneTree
## The ground's tiles close at every edge, whatever sizes lie side by side (RenderTileRims, data/render/still-ground.json rims; docs/rendering/closed-rims.md; Orb, 2026-12-27: a gap in the ground is a
## fault of the terrain's mesh). It turns the switch on for itself and has every tile of the planet drawn, in the picture or not. Then each edge of each tile is taken stretch by stretch, from one drawn point to
## the next, as the vertex stage has them (drawn_ground.gd rim_point, line for line). A stretch is closed when exactly two tiles draw it, from the same two places, with the same height, the same water and the
## same direction, all to the last digit. No skirt is counted.
## 1. names: the tile across an edge names that edge alike, over the cube's edges too.
## 2. everything made: closed; no tile lies beside one more than a size wider; and the bodies' reading (RenderTileRims.point) is the picture's.
## 3. tiles missing at random, a third of them, at ten places: closed, and what's drawn is what is made.
## 4. ... and while they come, at the least slice.
## 5. a trench along the fight's line, over the edge between tiles that can hold one and wider ones that can't, and a great crater over it: closed while the ground is being made and after.
## 6. the control's own test: today's rule, tiles missing, has stand-ins.
##   godot --headless --path . --script res://render/tools/ground_rim_check.gd [-- --planet=4] [--size=big] [--alone | --own-ground | --unsealed]   (--alone: no tile is told of a wider one beside it: rows 2 and 3 must fail;
##   --own-ground: an edge's point moves to the wider tile's, but reads its own tile's height there: row 5 must fail;
##   --kept: with the planet's own points kept (RenderTileStore): every row must pass as without;
##   --unsealed, on --planet=7 --size=big: each tile keeps the edge it was made with, a copied one beside a finished one too: row 5 must fail)

const Drawn = preload("res://render/tools/drawn_ground.gd")
const PLACES: int = 10
const MOVE: float = 5200.0        # units along the line from one place to the next
const M: int = 16384              # past any place's three whole numbers

var main: Node
var tg: RenderTileGround
var fd: RenderTileField
var S: SimState
var fails: int = 0
var planet: int = 4
var size: String = "medium"
var own_ground: bool = false
var rng := RandomNumberGenerator.new()


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--planet="):
			planet = int(a.trim_prefix("--planet="))
		elif a.begins_with("--size="):
			size = a.trim_prefix("--size=")
	RenderTileRims.alone = "--alone" in OS.get_cmdline_user_args()
	RenderTileRims.unsealed = "--unsealed" in OS.get_cmdline_user_args()
	own_ground = "--own-ground" in OS.get_cmdline_user_args()
	RenderTileGround.pause_still = false
	RenderTileField.steady_fill = true   # the fill on its work clock: the same frames whatever else the machine is doing
	RenderTileField.steady_slice = RenderLook.TILE_FILL_US
	RenderTileField.steady_room = false
	rng.seed = 2027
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


func _names() -> void:
	var bad: int = 0
	var over: int = 0
	var looked: int = 0
	for L in range(3):
		var n: int = RenderTileField.level_n(L)
		for f in range(6):
			for j in range(n):
				for i in range(n):
					var k: int = RenderTileField.key_of(f, L, i, j)
					for s in range(4):
						var b: int = RenderTileRims.beside(k, s)
						var back: bool = false
						for t in range(4):
							back = back or (RenderTileRims.beside(b, t) == k and _mid(b, t) == _mid(k, s))
						looked += 1
						over += 1 if (b & 7) != f else 0
						bad += 0 if back else 1
	_ok(bad == 0 and over > 0, "1. %d edges, %d of them over the cube's: %d not named alike from the other side" % [looked, over, bad])


## The middle of side s of tile k, on the cube, in whole numbers.
func _mid(k: int, s: int) -> Vector3:
	var full: int = 2 * RenderTileField.level_n((k >> 3) & 7)
	var fc: Array = RenderTileField.FACES[k & 7]
	var a: int = 2 * ((k >> 6) & 511) + [0, 1, 2, 1][s]
	var b: int = 2 * ((k >> 15) & 511) + [1, 0, 1, 2][s]
	return (fc[0] as Vector3) * full + (fc[1] as Vector3) * (2 * a - full) + (fc[2] as Vector3) * (2 * b - full)


## Every stretch of every drawn tile's edge.
func _look() -> Dictionary:
	var B: PackedFloat32Array = tg._buf
	var at: Dictionary = {}       # a place -> [its number, height, water, direction, the size that said so]
	var times: Dictionary = {}    # a stretch -> how often it's drawn
	var out: Dictionary = {"tiles": tg._drawn, "open": 0, "steps": 0, "worst": 0.0, "water": 0, "dirs": 0, "sizes": {}, "twin": 0, "stretches": 0, "where": ""}
	for q in range(tg._drawn):
		var o: int = q * 16
		var across: int = int(2.0 / B[o + 11] + 0.5)
		out.sizes[across] = int(out.sizes.get(across, 0)) + 1
		var row: Array = []
		for t in range(100):
			var a: int = [t, 25, 75 - t, 0][t / 25]
			var b: int = [0, t - 25, 25, 100 - t][t / 25]
			var p: Array = Drawn.rim_point(B, o, a, b)
			var lay: int = p[1]
			var e: int = int(p[3]) * 28 + int(p[2])
			if q % 7 == 0:
				var w: Array = RenderTileRims.point(B, o, a, b)
				if w[0] != p[0] or int(w[2]) != lay or w[3] != Vector2i(int(p[2]), int(p[3])) or (w[1] as Vector3).distance_to(p[4]) > 1.0e-6 or w[4] != p[5]:
					out.twin += 1
			var h: float = Drawn._corner(S, main.pane, tg, fd, o, a, b, true)[1]
			if own_ground:
				var home: Vector2 = p[0]
				if home.x >= 0.0 and home.y >= 0.0:
					h = fd._hs[int(B[o + 12] + 0.01)][(int(home.y) + 1) * 28 + int(home.x) + 1]
			var wet: int = int(Drawn.stored(fd, lay, e % 28, e / 28)[1]) >> 8 & 65535
			var place: Vector3 = p[5]
			var id: int = ((int(place.x) + M / 2) * M + int(place.y) + M / 2) * M + int(place.z) + M / 2
			var had = at.get(id)
			if had == null:
				had = [at.size(), h, wet, p[4], across, lay, e]
				at[id] = had
			elif had[1] != h:
				out.steps += 1
				if absf(float(had[1]) - h) > float(out.worst):
					out.worst = absf(float(had[1]) - h)
					out.where = "tiles %d and %d to a side, at %s" % [had[4], across, place]
					out.pair = [[int(had[5]), int(had[6])], [lay, e]]
			if had[2] != wet:
				out.water += 1
			if had[3] != p[4]:
				out.dirs += 1
			row.append(int(had[0]))
		for t in range(100):
			var i: int = row[t]
			var j: int = row[(t + 1) % 100]
			if i != j:
				var id: int = mini(i, j) * 1048576 + maxi(i, j)
				times[id] = int(times.get(id, 0)) + 1
	out.stretches = times.size()
	for id in times:
		out.open += 0 if int(times[id]) == 2 else 1
	return out


## Of the worst place with two heights: what each of the two tiles has stored there, and what it would have if it were made afresh now (only once the ground's work has run out: it uses the fill's own job).
func _why(r: Dictionary) -> void:
	if not r.has("pair") or not fd.at_rest():
		return
	for p in r.pair:
		var lay: int = p[0]
		var k: int = fd._keys[lay]
		var a: int = int(p[1]) % 28 - 1
		var b: int = int(p[1]) / 28 - 1
		var n: int = RenderTileField.level_n((k >> 3) & 7)
		fd._start(k)
		var fresh: Array = fd._field_node(k & 7, n, (k >> 6) & 511, (k >> 15) & 511, a, b)
		fd._job_key = -1
		var gs: PackedFloat32Array = fd._gs[lay]
		var d: Vector3 = RenderTileField.node_dir(k & 7, n, (k >> 6) & 511, (k >> 15) & 511, a, b)
		var near: Array = []
		for q in range(S.storeN):
			var o: int = q * WorldStore.STRIDE
			if int(S.store[o]) == WorldStore.KIND_TRENCH and WorldStore._trench(S, o, d.x, d.y, d.z, fd.R) != 0.0:
				near.append("%d: %.3f" % [q, WorldStore._trench(S, o, d.x, d.y, d.z, fd.R)])
		print("     tile %d (size %d, %d %d%s), point %d %d: stored %.4f, of it a groove %.4f, byte %d; made afresh %.4f, a groove %.4f, without marks %.4f; a new crater's floor would have %.4f; trenches over it: %s" % [k, n, (k >> 6) & 511, (k >> 15) & 511, ", a copy of a wider one's ground" if fd._drafts.has(k) else "", a, b, fd._hs[lay][p[1]], gs[p[1]] if not gs.is_empty() else 0.0, fd._cs[lay][int(p[1]) * 4 + 3], fresh[0], fresh[5], fresh[6], fd.layer_floor(lay, float(a + 1), float(b + 1), d, fd._hs[lay][p[1]]), ", ".join(near)])


## How many points of the finest tiles stored lie on an edge with another of the same size and don't have its height: the ground's own data, whatever is drawn.
func _beside() -> Vector3:
	var bad: int = 0
	var of_copy: int = 0
	var most: float = 0.0
	for k in fd._layer:
		if RenderTileRims.level(k) < RenderLook.TILE_GROOVE_LEVEL:
			continue
		var i: int = (int(k) >> 6) & 511
		var j: int = (int(k) >> 15) & 511
		var n: int = RenderTileField.level_n(RenderTileRims.level(k))
		for s in range(2):
			var o: int = RenderTileField.key_of(int(k) & 7, RenderTileRims.level(k), i + 1 - s, j + s)
			if [i + 1, j + 1][s] >= n or not fd._layer.has(o):
				continue
			for t in range(26):
				var mine: float = fd._hs[int(fd._layer[k])][[(t + 1) * 28 + 26, 26 * 28 + t + 1][s]]
				var its: float = fd._hs[int(fd._layer[o])][[(t + 1) * 28 + 1, 28 + t + 1][s]]
				if mine != its:
					bad += 1
					of_copy += 1 if fd._drafts.has(k) != fd._drafts.has(o) else 0   # (one of the two is a copy of a wider tile's ground: RenderTileField._draft)
					most = maxf(most, absf(mine - its))
	return Vector3(bad, most, of_copy)


func _closed(r: Dictionary) -> bool:
	return int(r.open) == 0 and int(r.steps) == 0 and int(r.water) == 0 and int(r.dirs) == 0


func _says(r: Dictionary) -> String:
	return "%d tiles %s, %d stretches: %d not drawn by two tiles, %d places with two heights (the largest step %.3f units%s), %d with two waters, %d with two directions" % [r.tiles, r.sizes, r.stretches, r.open, r.steps, r.worst, (", " + str(r.where)) if str(r.where) != "" else "", r.water, r.dirs]


## The widest difference in size between a drawn tile and what's drawn across its edges, and how many drawn tiles aren't the ground's own (a layer of another size).
func _sizes() -> Vector2i:
	var most: int = 0
	var odd: int = 0
	for k in tg._mesh_at:
		var L: int = (int(k) >> 3) & 7
		odd += 0 if int(tg._buf[int(tg._mesh_at[k]) + 15] / 16.0) == L else 1
		for s in range(4):
			most = maxi(most, L - RenderTileRims.level(RenderTileRims.drawn_over(RenderTileRims.beside(int(k), s), tg._split)))
	return Vector2i(most, odd)


func _drop(share: float, from: int = 1) -> int:
	var gone: int = 0
	for q in range(fd._keys.size()):
		var key: int = fd._keys[q]
		if key >= 0 and ((key >> 3) & 7) >= from and rng.randf() < share:
			fd._layer.erase(key)
			fd._keys[q] = -1
			gone += 1
	fd.version += 1
	tg._walk_v = -1
	return gone


## The match's camera, and its fighters as they're drawn, `by` units on along the line: the pane takes its own place from them every frame. The match itself stands still.
func _go(by: float) -> void:
	var now: PackedFloat64Array = main.host._cur.duplicate()
	for i in range(S.fighters.size() + 1):
		now[i * 3] = SimWrap.wrap(now[i * 3] + by)
	main.host._cur = now
	main.host._prev = now
	for k in range(40):
		_frame()


func _near(d: Vector3, dx: float, dz: float) -> Vector3:
	var t1: Vector3 = (tg._hd - d * tg._hd.dot(d)).normalized()
	return (d + (t1 * dx + d.cross(t1) * dz) / fd.R).normalized()


func _run() -> void:
	await process_frame
	main.started = true
	if "--kept" in OS.get_cmdline_user_args():   # with the planet's own points kept: it's decided as the match starts, and needs closed edges then
		RenderTileGround.rims = true
		RenderTileStore.on = true
	main.start_match(4, {"p1": true, "p2": true}, {"planet": planet, "planetSize": size, "intro": "skip", "horde": false})
	while main.host.loading() or not main._build_queue.is_empty():
		main.frame(1.0 / 60.0)
	S = main.host.S
	RenderTileGround.rims = true
	for k in range(60):
		_frame(true)
	tg = main.pane._tiles
	fd = tg.field
	_ok(tg != null and fd.field_world, "planet %d, %s: the planet's own ground, %d wide tiles to a side" % [planet, size, RenderTileField.LEVEL0])
	_names()
	RenderTileGround.all_round = true
	tg._walk_v = -1
	_settle()
	tg._walk_v = -1
	_frame()
	var r: Dictionary = _look()
	var z: Vector2i = _sizes()
	_ok(_closed(r) and r.sizes.size() == RenderTileField.LEVELS and int(r.tiles) < RenderTileGround.MAX_TILES, "2. everything made: " + _says(r))
	_ok(z.x == 1 and z.y == 0, "... a tile lies beside one %d size(s) wider at most (1), %d aren't drawn from their own ground" % [z.x, z.y])
	_ok(int(r.twin) == 0, "... the bodies' reading of an edge is the picture's: %d points differ" % r.twin)
	var bad: int = 0
	var worst: Dictionary = r
	var kinds: Dictionary = {}
	var seen_at := PackedVector3Array()
	for p in range(PLACES if not own_ground else 0):   # (a control runs the rows it's for)
		RenderTileField.steady_slice = 0
		if p > 0:
			_go(MOVE)
		_drop(0.15 + 0.05 * float(p % 5))
		_frame()
		RenderTileField.steady_slice = RenderLook.TILE_FILL_US
		var got: Dictionary = _look()
		var y: Vector2i = _sizes()
		kinds[int(got.tiles)] = true
		var fresh: bool = true
		for v in seen_at:
			fresh = fresh and tg._pv.distance_to(v) * fd.R > 0.5 * MOVE
		if fresh:
			seen_at.append(tg._pv)
		if not _closed(got) or y.x > 1 or y.y > 0:
			bad += 1
			if _closed(worst) or int(got.open) + int(got.steps) > int(worst.open) + int(worst.steps):
				worst = got
	_ok(own_ground or (bad == 0 and kinds.size() > 1 and seen_at.size() == PLACES), "3. tiles missing at random at %d places (%d apart from each other): %d of them open%s" % [PLACES, seen_at.size(), bad, "" if bad == 0 else "; the worst: " + _says(worst)])
	if RenderTileRims.alone:
		_end()
		return
	bad = 0
	var looks: int = 0
	var seen: int = -1
	for k in range(4000 if not own_ground else 0):
		_frame()
		if fd.version != seen and k % 3 == 0:
			seen = fd.version
			looks += 1
			var got: Dictionary = _look()
			if not _closed(got):
				bad += 1
				worst = got
		if fd.at_rest() or looks >= 30:
			break
	_ok(own_ground or (bad == 0 and looks > 5), "4. ... and while they come: %d of %d looks open%s" % [bad, looks, "" if bad == 0 else "; the last: " + _says(worst)])
	if not own_ground:
		_go(-MOVE * float(PLACES - 1))
	_settle()
	_dug()
	RenderTileGround.rims = false
	_drop(0.3)
	RenderTileField.steady_slice = 0
	_frame()
	_ok(tg.stand_ins > 0, "6. today's rule with tiles missing: %d drawn from wider points" % tg.stand_ins)
	_end()


func _end() -> void:
	print("GROUND RIM: %d check(s) failed" % fails)
	quit(0 if fails == 0 else 1)


func _dug() -> void:
	var had: bool = WorldTrench.on()
	WorldTrench.setOn(true)
	var mid: Vector3 = tg._pv
	for k in range(120):
		var a: Vector3 = _near(mid, 60.0 * float(k), 0.0)
		var b: Vector3 = _near(mid, 60.0 * float(k + 1), 0.0)
		WorldStore.addTrench(S, [a.x, a.y, a.z], [b.x, b.y, b.z], 80.0, 150.0, S.T, 0)
	var g: Vector3 = _near(mid, 4600.0, -900.0)
	var bad: int = 0
	var looks: int = 0
	var worst: Dictionary = {}
	var sealing: Array = []
	var copies: int = 0
	for k in range(90):
		if k == 30:
			WorldStore.add(S, g.x, g.y, g.z, 1800.0, 350.0, 0.0, 1.0, 0, 0, S.T, 0, -1)
		_frame(true)
		if RenderTileRims.seal_us > 0:
			sealing.append(RenderTileRims.seal_us)
		copies = maxi(copies, fd._drafts.size())
		if k % 5 == 0 or (k >= 30 and k < 34):
			looks += 1
			var got: Dictionary = _look()
			if not _closed(got):
				bad += 1
				if worst.is_empty() or float(got.worst) > float(worst.worst):
					worst = got
	_ok(bad == 0, "5. a trench 7,200 long over tiles that can hold it and wider ones that can't, and a great crater over it: %d of %d looks open%s" % [bad, looks, "" if bad == 0 else "; the worst: " + _says(worst)])
	_settle()
	var deep: float = 0.0
	for lay in range(fd._gs.size()) if "_gs" in fd else []:
		if fd._keys[lay] >= 0 and fd._gs[lay] is PackedFloat32Array:
			for v in fd._gs[lay]:
				deep = maxf(deep, absf(v))
	var end: Dictionary = _look()
	var side: Vector3 = _beside()
	sealing.sort()
	print("     copies standing at once: %d at most; laying their edges took %d us in the middle, %d at most, on %d of 90 frames" % [copies, sealing[sealing.size() / 2] if not sealing.is_empty() else 0, sealing[-1] if not sealing.is_empty() else 0, sealing.size()])
	print("     in the ground's own data: %d points on an edge between two fine tiles of one size have two heights, %.4f apart at most; at %d of them one of the two is a copy of a wider one's ground (%d copies stand)" % [side.x, side.y, side.z, fd._drafts.size()])
	_why(end)
	_ok(_closed(end) and deep > 50.0, "... once it's made (the trench is %.0f deep in the tiles): %s" % [deep, _says(end)])
	WorldTrench.setOn(had)
