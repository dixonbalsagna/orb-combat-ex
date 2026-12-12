extends SceneTree
## The drawn ground is where the match's ground is (render/core/tile_field.gd). Every height the ground is drawn at comes from a stored tile; here each is set beside the sim's own answer for the same point: World's
## field, the records that flatten a lot or raise a pad, and the marks a tile carries (grooves, heaps, a crater's level floor; its bowl is drawn over the tile by the ground's material, which feet_check reads).
## One on one, computer against computer, on the planet Orb's game opens on (said outright: with Orb's data a match that names no mode is a Pile-On); no tick is played, so nothing depends on a fight. No picture,
## so no screen size. Headless.
##   load     after the load every coarse tile is stored, and the finer ground (128 units a node or less) is under the fight's start. A read falls back to the coarse ground without a word, so this is asked for itself:
##            else a load that never made the finer tiles would pass on any flat place;
##   nodes    every stored tile holds all its heights, each a number, and there are tiles to ask;
##   start, flat, slope, marks    at the start (which is itself steep on this planet), at the flattest dry land and the steepest place on the fighters' line, and round a crater, a trench and a heap put on that
##            slope, at the finest ground the game draws. The flat place must be flat (FLAT), the slope steep (STEEP) and the marks must move the ground (MOVED), or the row says nothing.
## A tile holds heights at its nodes and draws flat triangles between them. So each row reads the nodes, which must be the sim's ground (NODE), and points between them, which may be off by what a triangle cuts
## (BETWEEN; the game lifts a fighter's feet by it). For the load's wide triangles the second is printed and not judged: on a steep lot it is simply large.
## And three planted faults that must be caught, every run: the finer tiles never made, one tile's heights moved, and the marks never baked.
##   godot --headless --path . --script res://render/tools/tile_check.gd [-- --planet=7 --touch=3]

const NODE: float = 0.1         # units: a node against the sim's own ground there (a stored height is a 32-bit number)
const BETWEEN: float = 30.0     # ... and a point between the finest nodes, 32 units apart
const FLAT: float = 0.02        # the flat row's place rises at most this much a unit anywhere within 640 units along the line ...
const STEEP: float = 0.5        # ... and the slope row's at least this much
const DRY: float = 20.0         # dry land stands this far over the sea
const MOVED: float = 10.0       # the marks must move the ground at least this much somewhere they are read

var S: SimState
var fails: int = 0


func _ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		fails += 1


## The sim's ground at a direction, less the bowls (the part of a crater the material draws).
func _truth(d: Vector3) -> float:
	var h: float = WorldField.applyRecords(S, d.x, d.y, d.z, SimField.heightOf(int(S.frame.seed), int(S.frame.gen), 1, d.x, d.y, d.z))
	return h + _marks(d)


func _marks(d: Vector3) -> float:
	return WorldStore.heightDelta(S, d.x, d.y, d.z) - WorldStore.bowlsAt(S, d.x, d.y, d.z)


## The finest level stored under a direction, -1 for none: the level height_at reads.
func _level(fd: RenderTileField, d: Vector3) -> int:
	for L in range(RenderTileField.LEVELS - 1, -1, -1):
		if fd.has(RenderTileField.key_at(d, L)):
			return L
	return -1


## The points of a place: `n` along the line either side of x, `step` apart, on it and `side` units either side of it.
func _points(fd: RenderTileField, x: float, n: int, step: float, side: float) -> Array:
	var out: Array = []
	for z in ([0.0] if side == 0.0 else [0.0, -side, side]):
		for k in range(-n, n + 1):
			out.append(fd.dir_at(SimWrap.wrap(x + float(k) * step), float(z), S.frame))
	return out


## The nodes of the level L tiles under a place's points, those within `reach` of x on the line, each as its tile holds it (the number the picture is drawn from), against the sim's ground there.
func _nodes(fd: RenderTileField, pts: Array, x: float, L: int, reach: float) -> Dictionary:
	var r := {"n": 0, "worst": 0.0, "over": 0, "moved": 0.0}
	var c: Vector3 = fd.dir_at(x, 0.0, S.frame)
	var side: int = RenderTileField.CELLS + 1
	var done: Dictionary = {}
	for d in pts:
		var k: int = RenderTileField.key_at(d, L)
		if done.has(k) or not fd.has(k):
			continue
		done[k] = true
		var hs: PackedFloat32Array = fd._hs[int(fd._layer[k])]
		for q in range(side * side):
			var a: int = q % side
			var b: int = q / side
			var e: Vector3 = RenderTileField.node_dir(k & 7, RenderTileField.level_n(L), (k >> 6) & 511, (k >> 15) & 511, a, b)
			if e.distance_to(c) * fd.R > reach:
				continue
			var gap: float = absf(hs[(b + 1) * RenderTileField.TEX + a + 1] - _truth(e))
			r.n += 1
			r.worst = maxf(r.worst, gap)
			r.over += 1 if not (gap <= NODE) else 0
			r.moved = maxf(r.moved, absf(_marks(e)))
	return r


## The drawn ground against the sim's over some points: the worst gap, how many are over `tol`, the coarsest level read, and how far the marks move the ground there.
func _read(fd: RenderTileField, pts: Array, tol: float) -> Dictionary:
	var r := {"n": pts.size(), "worst": 0.0, "over": 0, "level": 99, "moved": 0.0}
	for d in pts:
		var gap: float = absf(fd.height_at(d) - _truth(d))
		r.worst = maxf(r.worst, gap)
		r.over += 1 if not (gap <= tol) else 0
		r.level = mini(r.level, _level(fd, d))
		r.moved = maxf(r.moved, absf(_marks(d)))
	return r


## The finest ground under the points, asked for as a pane asks and waited for, and any mark's re-bake done.
func _fine(fd: RenderTileField, pts: Array) -> bool:
	for turn in range(6000):
		var left: int = 0
		for d in pts:
			for L in [1, 2, 3, 4]:
				var k: int = RenderTileField.key_at(d, L)
				if not fd.has(k):
					left += 1
				fd.want(k, 0.0)
		fd.fill(200000)
		if left == 0 and fd._rebake.is_empty() and fd._held.is_empty() and fd._job_key < 0 and int(S.storeN) == fd._marks_n and int(S.storeHash) == fd._marks_hash:
			return true
	return false


func _field(near: bool) -> RenderTileField:
	var fd := RenderTileField.new()
	fd.begin(S)
	while not fd.boot(100000):
		pass
	while near and not fd.boot_near(100000):
		pass
	return fd


## How much the line's ground rises a unit at x, over 256 units.
func _rise(x: float) -> float:
	return absf(WorldTerrain.groundY(S, SimWrap.wrap(x + 128.0)) - WorldTerrain.groundY(S, SimWrap.wrap(x - 128.0))) / 256.0


## A place's row: its finest nodes against the sim's ground, and the points between them. `real`: the place is what the row is about.
func _place(fd: RenderTileField, name: String, pts: Array, x: float, real: bool, what: String) -> void:
	var top: int = RenderTileField.LEVELS - 1
	var n: Dictionary = _nodes(fd, pts, x, top, 600.0)
	var b: Dictionary = _read(fd, pts, BETWEEN)
	_ok(real and b.level == top and n.n > 100 and n.over == 0 and b.over == 0, "%s: %s%d of the finest nodes are within %.3f units of the sim's ground (%.1f allowed), and %d points between them within %.2f (%.0f allowed)" % [name, what, n.n, n.worst, NODE, b.n, b.worst, BETWEEN])


func _loaded(fd: RenderTileField) -> Array:
	var coarse: int = 0
	for f in range(6):
		for q in range(RenderTileField.LEVEL0 * RenderTileField.LEVEL0):
			coarse += 1 if fd.has(RenderTileField.key_of(f, 0, q % RenderTileField.LEVEL0, q / RenderTileField.LEVEL0)) else 0
	return [coarse, 6 * RenderTileField.LEVEL0 * RenderTileField.LEVEL0]


func _arr(d: Vector3) -> Array:
	return [d.x, d.y, d.z]


func _initialize() -> void:
	var planet: int = RenderLook.TILE_PLANET
	var touch: int = 3
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--planet="):
			planet = int(a.substr(9))
		elif a.begins_with("--touch="):
			touch = int(a.substr(8))
	WorldClimate.useGen(RenderTileGround.gen)
	S = SimCore.createSim()
	SimCore.newMatch(S, 1, {"p1": true, "p2": true}, {"horde": false, "planet": planet, "touch": touch, "planetGen": RenderTileGround.gen, "intro": false})
	print("tile check: one on one, computer against computer, planet %d, touch-down %d, generation %d" % [planet, touch, RenderTileGround.gen])
	_ok(S.frame != null and not S.hordeOn and S.storeN == 0, "the match is on the planet's own ground, one on one and unmarked")
	if S.frame == null:
		_end()
		return
	RenderTileField.steady_fill = true   # the fill on its work clock: the same bakes whatever else the machine is doing
	var x0: float = float(S.fighters[0].x)

	# the load
	var fd: RenderTileField = _field(true)
	var c: Array = _loaded(fd)
	_ok(c[0] == c[1] and c[1] > 0, "load: %d of the %d coarse tiles are stored" % c)
	var start: Array = _points(fd, x0, 20, 64.0, 0.0)
	var near: int = RenderTileField.BASE_LEVEL
	var r: Dictionary = _nodes(fd, start, x0, near, 1300.0)
	var level: int = _read(fd, start, BETWEEN).level
	_ok(level >= near and r.n > 100 and r.over == 0, "load: round the start the ground is at level %d or finer (%d wanted), and its %d nodes are within %.3f units of the sim's (%.1f allowed; between them up to %.1f, not judged)" % [level, near, r.n, r.worst, NODE, _read(fd, start, BETWEEN).worst])

	# the finest ground at the start
	var pts: Array = _points(fd, x0, 24, 24.0, 90.0)
	_ok(_fine(fd, pts), "start: the finest ground comes when asked for")
	_place(fd, "start", pts, x0, true, "rising %.2f a unit, " % _rise(x0))

	# the flattest dry land and the steepest place on the line
	var sx: float = x0
	var steep: float = 0.0
	var fx: float = x0
	var flat: float = INF
	var rises := PackedFloat32Array()
	for k in range(int(SimConst.W / 64.0)):
		rises.append(_rise(float(k) * 64.0))
		if rises[k] > steep:
			steep = rises[k]
			sx = float(k) * 64.0
	for k in range(rises.size()):
		if WorldTerrain.groundY(S, float(k) * 64.0) < DRY:
			continue
		var most: float = 0.0
		for q in range(-10, 11):
			most = maxf(most, rises[posmod(k + q, rises.size())])
		if most < flat:
			flat = most
			fx = float(k) * 64.0
	var level_land: Array = _points(fd, fx, 24, 24.0, 90.0)
	_ok(_fine(fd, level_land), "flat: the finest ground comes when asked for")
	_place(fd, "flat", level_land, fx, flat <= FLAT, "at x %.0f, rising at most %.3f a unit (%.2f allowed), " % [fx, flat, FLAT])
	var slope: Array = _points(fd, sx, 24, 24.0, 90.0)
	_ok(_fine(fd, slope), "slope: the finest ground comes when asked for")
	_place(fd, "slope", slope, sx, steep >= STEEP, "at x %.0f, rising %.2f a unit (%.1f wanted), " % [sx, steep, STEEP])

	# marks on that slope: a crater (its level floor), a trench and a heap
	var a: Vector3 = fd.dir_at(sx, 0.0, S.frame)
	WorldStore.add(S, a.x, a.y, a.z, 220.0, 80.0, 0.2, 1.0, 0, 0, S.T, 0)
	WorldStore.addTrench(S, _arr(fd.dir_at(SimWrap.wrap(sx - 500.0), -60.0, S.frame)), _arr(fd.dir_at(SimWrap.wrap(sx - 300.0), 60.0, S.frame)), 34.0, 60.0, S.T, 0)
	WorldStore.addHeap(S, _arr(fd.dir_at(SimWrap.wrap(sx + 420.0), 0.0, S.frame)), 120.0, 40.0, S.T, 0)
	var unbaked: Dictionary = _nodes(fd, slope, sx, RenderTileField.LEVELS - 1, 600.0)   # the third planted fault: the marks are in the sim's ground and not yet in the tiles
	_ok(_fine(fd, slope), "marks: the ground round them is baked again")
	r = _nodes(fd, slope, sx, RenderTileField.LEVELS - 1, 600.0)
	_place(fd, "marks", slope, sx, S.storeN >= 3 and r.moved >= MOVED, "%d of them move what the tiles carry by up to %.1f units (%.0f wanted), " % [S.storeN, r.moved, MOVED])

	# every stored tile
	var n: int = 0
	var bad: int = 0
	for k in fd._layer:
		n += 1
		var hs: PackedFloat32Array = fd._hs[int(fd._layer[k])]
		var sound: bool = hs.size() == RenderTileField.TEX * RenderTileField.TEX
		for q in range(hs.size() if sound else 0):
			if not is_finite(hs[q]):
				sound = false
				break
		bad += 0 if sound else 1
	_ok(n > c[1] and bad == 0, "nodes: each of the %d stored tiles holds all its heights, each a number (%d don't)" % [n, bad])

	# the planted faults
	var bare: RenderTileField = _field(false)
	r = _read(bare, start, BETWEEN)
	_ok(r.level < RenderTileField.BASE_LEVEL, "planted: with the finer ground never made, the load row fails (level %d)" % r.level)
	var lay: int = int(fd._layer[RenderTileField.key_at(a, RenderTileField.LEVELS - 1)])
	var moved: PackedFloat32Array = (fd._hs[lay] as PackedFloat32Array).duplicate()
	for q in range(moved.size()):
		moved[q] += NODE * 10.0
	fd._hs[lay] = moved
	r = _nodes(fd, slope, sx, RenderTileField.LEVELS - 1, 600.0)
	_ok(r.over > 0, "planted: one tile's heights moved by %.0f unit are caught at %d nodes" % [NODE * 10.0, r.over])
	_ok(unbaked.over > 0, "planted: marks the tiles never took are caught at %d nodes (up to %.1f units off)" % [unbaked.over, unbaked.worst])
	_end()


func _end() -> void:
	print("TILE CHECK: %d check(s) failed" % fails)
	quit(0 if fails == 0 else 1)
