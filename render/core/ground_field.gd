class_name GroundField
extends RefCounted
## The ground band's data for the GPU, and its CPU mirror. The sim's ground is one profile across the planet (S.base +
## S.deform at the fighter plane); the band also has depth, where impacts must read as round bowls and beam trails as
## grooves. The band's height at world x and depth z is
##     base(x) + sum over nearby craters of WorldCrater.profile(sqrt(dx^2 + z^2) / r) + furrow(dx, z)
##            + (G(x) - R(x)) * groove(z) + R(x) * heap(z, R(x))
## where G(x) = deform(x) - (the same crater sum at z = 0) is the residual: scorch grooves (which have no records),
## dents of records the sim dropped, and clipping. R(x) is the rubble heap (S.rubble, part of S.deform): the sim's heap
## lies on the fighter plane, and in depth it is two mounds of the sim's own heap profile, the higher of the two (heap()):
## one on the plane, falling off behind and in front at no more than the sim's steepest heap slope, and one over the
## footprint of the fallen buildings that left it (rows WorldStructures.RUBBLE_ROW_MAX and nearer), so a levelled
## building's rubble lies where it stood. (Until 2026-12-14 it ran at full height from the plane to the building's far
## face, and from a deeper row's that adds no rubble: a ridge running away from the camera, Orb's ridges, World's
## docs/world/ridges.md.) heap(0) = groove(0) = 1, so at z = 0 the formula gives deform(x) back,
## and the mesh row that lies exactly on the fighter plane reads S.deform itself, so the slice the fighters stand on
## is the sim's, bit for bit.
##
## Data (one RF texture, a column per terrain column): row 0 base, 1 deform, 2 G, 3 scorch, 4 water, 5 heat (the
## render-side glow of fresh grooves), 6 to 11 up to K crater indices overlapping the column (-1 for none), 12 and 13
## the far terrain's relief amplitude and base multiplier (static, per biome, smoothed across borders), 14 the
## column's biome (an index into BIOME_ORDER), 15 pavement cracks (S.crack), 16 the half width across the band of any
## knockback-slide trench through the column (from S.slides), 17 the rubble height (S.rubble), 18 and 19 the depth
## range of the footprints of the fallen buildings that left the column's heap (their z and d; 0 and 0 for none), 20 the shore level (the standing level of the
## nearest water within RenderLook.SHORE_COLS, NO_SHORE if none). Each data row of NC values is laid out as RPL texture
## rows of TW texels (TW at most 2,048, WebGL2's guaranteed minimum), so the bytes are the same either way. Crater
## records go to an RGBAF texture, a column per S.craters entry: (x, r, depth, rim) and (skid, sdepth, energy, t).
## Everything is rebuilt from state (S.craters, S.deform, S.scorch, S.water), incrementally when the crater list
## only grew, fully otherwise (a new match, a replay seek, a snapshot restore); events are never needed.
## On the tile ground of a field world (tile_field and S.frame set) a crater World's store holds is left out of the rows
## (held): the tile ground draws it, its bowl and its colours, from the store, where it lies on the planet
## (RenderTileGround._bowls, tile_read.gdshaderinc bowl_new; WorldStore.heightDelta in ground_at). Its S.craters entry keeps
## the strip x it was dug at, which a swing of the line doesn't move, and the sim's deform doesn't carry its bowl: in the
## rows it rode with the line after a swing and, past the residual's spread, doubled the store's bowl. A crater the store
## didn't take (at its cap) digs S.deform as ever and stays in the rows.
## Reads the sim only; never writes it.

const ROW_BASE := 0
const ROW_DEFORM := 1
const ROW_G := 2
const ROW_SCORCH := 3
const ROW_WATER := 4
const ROW_HEAT := 5
const ROW_LIST := 6
const K := 6                         # craters per column the GPU sums (the most energetic win)
const ROW_FAR_AMP := ROW_LIST + K
const ROW_FAR_MUL := ROW_FAR_AMP + 1
const ROW_BIOME := ROW_FAR_MUL + 1
const ROW_CRACK := ROW_BIOME + 1
const ROW_TRENCH := ROW_CRACK + 1
const ROW_RUBBLE := ROW_TRENCH + 1
const ROW_RUB_LO := ROW_RUBBLE + 1
const ROW_RUB_HI := ROW_RUB_LO + 1
const ROW_SHORE := ROW_RUB_HI + 1
const ROW_ZONE_A := ROW_SHORE + 1    # the palette ids (RenderBiomeLook) of the biomes either side of the column's nearest
const ROW_ZONE_B := ROW_ZONE_A + 1   # border within half RenderLook.BIOME_ZONE (left, then right; the column's own for none),
const ROW_ZONE_X := ROW_ZONE_B + 1   # and that border's place in columns (between column j - 1 and j: j), NO_BORDER for none
const ROWS := ROW_ZONE_X + 1
const NO_BORDER := -1.0e9
const NO_SHORE := -1.0e9
const SHORE_CHUNK := 64   # the water and the deform are compared in runs of this many columns, to find the few that changed
const TW_MAX := 2048
## Biome index order for the biome row and the shaders' biome_colors array.
const BIOME_ORDER: Array = ["ocean", "plains", "city", "village", "forest", "desert", "mountains"]
const LIST_W := 400                  # WorldCrater.LIST_MAX

var img: Image
var tex: ImageTexture
var cimg: Image
var ctex: ImageTexture
var himg: Image                      # the scorch and the heat: two data rows of NC, uploaded on their own (a fight's fires
var htex: ImageTexture               # change them every tick; the whole field above only when its shape, water or cracks do)
var g := PackedFloat32Array()        # residual per column
var lists := PackedFloat32Array()    # K rows of NC: crater index or -1
var cdata := PackedFloat32Array()    # LIST_W x 2 texels x 4
var held := PackedByteArray()        # per S.craters entry: 1 when World's store holds it on the tile ground (_store_holds): not in the rows
var _claimed: Dictionary = {}        # the store's crater records an entry has claimed (record index -> true)
var dirty := PackedByteArray()       # columns whose ground changed since the props last looked
var any_dirty: bool = false
var dug_now: bool = false        # this update took a new crater (RenderLook.BLAST_WAIT)
var rows_sent: int = 0           # uploads of the strip's rows (the checks)
var full_rebuilds: int = 0           # for tests
var _heat := PackedFloat32Array()
var _far := PackedFloat32Array()     # rows 12 to 14
var trench := PackedFloat32Array()   # row 16
var rub_lo := PackedFloat32Array()   # rows 18 and 19: the depth range of the heap in each column
var rub_hi := PackedFloat32Array()
var _rubble_seen := PackedFloat32Array()
var shore := PackedFloat32Array()    # row 20: the level of the water at or nearest each column (water.gdshader)
var _zone := PackedFloat32Array()    # rows 21 to 23: the biomes either side of each column's border zone, and the border (zone_rows)
var rpl: int = 1                     # texture rows per data row
var tw: int = 1                      # texture width
var _nsl: int = 0
var _sl_first = null
var _sl_last = null
var _crack_seen := PackedFloat32Array()
var _deform_seen := PackedFloat32Array()
var _scorch_seen := PackedFloat32Array()
var _water_seen := PackedFloat32Array()
var tile_field: RenderTileField = null   # main's --tiles: the ground in depth is the tiles'
var crater_gen: int = 0                  # counts the craters' uploads: the tile field looks at what stands in them
var water_version: int = 0           # counts the changes to the water (rebuilt, or S.water moved): the planet view's water chunks follow it
var _ncr: int = 0
var _store_seen: int = -1         # the store's length the held rule last looked at (_held_late)
var _hold_ready: bool = false     # whether the held rule could hold then (the tile ground attached and the sim's frame set: a build's first rebuild runs before)
var _first = null
var _last = null
var _cdepth: float = 0.0             # the sum of the records' depths at the last update: a record deepened where it lies changes it


func _init() -> void:
	var nc: int = SimConst.NC
	rpl = 1
	while nc / rpl > TW_MAX or nc % rpl != 0:
		rpl += 1
	tw = nc / rpl
	trench.resize(nc)
	rub_lo.resize(nc)
	rub_hi.resize(nc)
	shore.resize(nc)
	g.resize(nc)
	lists.resize(nc * K)
	dirty.resize(nc)
	_heat.resize(nc)
	cdata.resize(LIST_W * 2 * 4)
	_far = far_rows()
	_zone = zone_rows(_far.slice(2 * SimConst.NC))
	img = Image.create_empty(tw, ROWS * rpl, false, Image.FORMAT_RF)
	tex = ImageTexture.create_from_image(img)
	cimg = Image.create_empty(LIST_W, 2, false, Image.FORMAT_RGBAF)
	ctex = ImageTexture.create_from_image(cimg)
	himg = Image.create_empty(tw, 2 * rpl, false, Image.FORMAT_RF)
	htex = ImageTexture.create_from_image(himg)


## Everything from state: a new match, or any change that is not the crater list growing.
func rebuild(S: SimState) -> void:
	full_rebuilds += 1
	lists.fill(-1.0)
	cdata.fill(0.0)
	held.resize(0)
	_claimed.clear()
	for idx in range(S.craters.size()):
		_add(S, idx)
	_store_seen = int(S.storeN)   # what this build matched the store with (_held_late): a build before the held rule could hold is looked at again
	_hold_ready = tile_field != null and S.frame != null
	for i in range(SimConst.NC):
		_g_col(S, i)
	dirty.fill(1)
	any_dirty = true
	_ncr = S.craters.size()
	_first = S.craters[0] if _ncr > 0 else null
	_last = S.craters[_ncr - 1] if _ncr > 0 else null
	_cdepth = 0.0
	for c in S.craters:
		_cdepth += c.depth
	trench.fill(0.0)
	for sl in S.slides:
		_add_slide(sl)
	_nsl = S.slides.size()
	_sl_first = S.slides[0] if _nsl > 0 else null
	_sl_last = S.slides[_nsl - 1] if _nsl > 0 else null
	_rubble_depths(S)
	_shore_levels(S)
	_deform_seen = S.deform.duplicate()
	_scorch_seen = S.scorch.duplicate()
	_water_seen = S.water.duplicate()
	_crack_seen = S.crack.duplicate()
	water_version += 1
	_upload(S, true)
	_upload_hot(S)


## Per frame. heat is the render-side glow (ImpactFx); heat_changed says whether it moved. Returns whether the ground
## shape changed (then `dirty` marks the columns, for the props that stand on it).
func update(S: SimState, heat: PackedFloat32Array, heat_changed: bool) -> bool:
	var n: int = S.craters.size()
	var shape: bool = false
	var cchg: bool = false
	var rows: bool = false   # the strip's rows changed: a crater World's store holds writes none of them, and only the crater texture goes up
	dug_now = false
	if n != _ncr or (n > 0 and (S.craters[0] != _first or S.craters[n - 1] != _last)):
		if n > _ncr and (_ncr == 0 or S.craters[0] == _first):
			for idx in range(_ncr, n):
				_add(S, idx)
				rows = rows or held[idx] == 0
			dug_now = true
			_ncr = n
			_first = S.craters[0]
			_last = S.craters[n - 1]
			cchg = true
		else:
			_heat = heat
			rebuild(S)
			return true
	var hold_ready: bool = tile_field != null and S.frame != null
	if (int(S.storeN) != _store_seen or hold_ready != _hold_ready):
		_store_seen = int(S.storeN)
		_hold_ready = hold_ready
		if _held_late(S):   # an entry seen before its store record, or before the held rule could hold: build the rows again, so the store's bowl isn't drawn twice
			_heat = heat
			rebuild(S)
			return true
	# A record deepened where it lies (WorldCrater.deepen: the brawl's bury digs an existing crater deeper). The list
	# is the same list, so nothing above sees it: its depth in the crater texture follows here. Its place in the
	# columns' lists is by energy, which a deepening leaves alone.
	var dsum: float = 0.0
	for c in S.craters:
		dsum += c.depth
	if dsum != _cdepth:
		_cdepth = dsum
		for idx in range(mini(n, LIST_W)):
			var d: float = S.craters[idx].depth
			if absf(cdata[idx * 4 + 2] - d) > 0.001:
				cdata[idx * 4 + 2] = d
				cchg = true
				rows = true
	var ns: int = S.slides.size()
	if ns != _nsl or (ns > 0 and (S.slides[0] != _sl_first or S.slides[ns - 1] != _sl_last)):
		if ns > _nsl and (_nsl == 0 or S.slides[0] == _sl_first):
			for k in range(_nsl, ns):
				_add_slide(S.slides[k])
			_nsl = ns
			_sl_first = S.slides[0]
			_sl_last = S.slides[ns - 1]
			cchg = true
			rows = true
		else:
			_heat = heat
			rebuild(S)
			return true
	if S.rubble != _rubble_seen:
		_rubble_depths(S)
		cchg = true
		rows = true
	var moved := PackedInt32Array()   # columns whose ground or water changed, for the shore levels
	if cchg or S.deform != _deform_seen:
		rows = rows or S.deform != _deform_seen
		var nc: int = SimConst.NC
		# Only a run with a dirty column or a changed deform is walked column by column (the slices compare in the engine).
		for c0 in range(0, nc, SHORE_CHUNK):
			var c1: int = mini(c0 + SHORE_CHUNK, nc)
			if not dirty.slice(c0, c1).has(1) and S.deform.slice(c0, c1) == _deform_seen.slice(c0, c1):
				continue
			for i in range(c0, c1):
				if dirty[i] == 1 or S.deform[i] != _deform_seen[i]:
					dirty[i] = 1
					_g_col(S, i)
					if S.deform[i] != _deform_seen[i]:   # (a shore level is the ground's and the water's alone: a crater the store holds moves neither here)
						moved.append(i)
		_deform_seen = S.deform.duplicate()
		shape = true
		any_dirty = true
	var scorched: bool = S.scorch != _scorch_seen
	var other: bool = S.water != _water_seen or S.crack != _crack_seen
	if S.water != _water_seen:
		water_version += 1
		var nc2: int = SimConst.NC
		for c0 in range(0, nc2, SHORE_CHUNK):
			var c1: int = mini(c0 + SHORE_CHUNK, nc2)
			if S.water.slice(c0, c1) != _water_seen.slice(c0, c1):
				for i in range(c0, c1):
					if S.water[i] != _water_seen[i]:
						moved.append(i)
	if not moved.is_empty():
		var was: PackedFloat32Array = shore.duplicate()
		_shore_near(S, moved)
		rows = rows or shore != was
	if scorched or other:
		_scorch_seen = S.scorch.duplicate()
		_water_seen = S.water.duplicate()
		_crack_seen = S.crack.duplicate()
	if heat_changed:
		_heat = heat
	if shape or other:
		_upload(S, cchg, rows or other)
	if scorched or heat_changed:
		_upload_hot(S)
	return shape


## Height offset (added to base) at column i, world x xw and depth z, off the fighter plane: the CPU twin of
## ground_offset() in render/shaders/ground.gdshaderinc.
func offset_at(S: SimState, i: int, xw: float, z: float) -> float:
	var s: float = 0.0
	for k in range(K):
		var ci: int = int(lists[k * SimConst.NC + i])
		if ci < 0:
			break
		var c = S.craters[ci]
		var dx: float = xw - c.x
		dx -= SimConst.W * roundf(dx / SimConst.W)
		s += WorldCrater.profile(sqrt(dx * dx + z * z) / c.r, c.depth, c.rim) + furrow(dx, z, c.r, c.skid, c.sdepth)
	var w: float = groove_half(S.scorch[i], trench[i])
	var t: float = clampf(1.0 - z * z / (w * w), 0.0, 1.0)
	var r: float = S.rubble[i] if i < S.rubble.size() else 0.0
	# the residual between this column's start and the next's, as the sim interpolates its deform (WorldTerrain.groundY); at a column's start, as before
	var j: int = (i + 1) % SimConst.NC
	var rj: float = S.rubble[j] if j < S.rubble.size() else 0.0
	var f: float = fposmod(xw, SimConst.COL) / SimConst.COL
	return s + lerpf(g[i] - r, g[j] - rj, f) * t * t + r * heap(z, r, rub_lo[i], rub_hi[i])


## The share at depth z of a column's heap of height r whose fallen buildings' footprints span [lo, hi] (none when hi
## <= lo): the CPU twin of heap_at() in render/shaders/ground.gdshaderinc. The higher of two mounds of the sim's heap
## profile (1 - u^2)^2 (WorldStructures._heapRow): one on the fighter plane, 1 at z = 0 and falling off over
## RUBBLE_FALL.x times r (at least RUBBLE_FALL.y), so no steeper in depth than the sim lets a heap be across; one over the
## footprint, as far either side of its middle as the footprint is deep (as the sim spreads a heap as far either side of
## the building's middle as it is wide), and no less far than the first falls off.
static func heap(z: float, r: float, lo: float, hi: float) -> float:
	var fall: float = maxf(RenderLook.RUBBLE_FALL.x * r, RenderLook.RUBBLE_FALL.y)
	var u: float = minf(absf(z) / fall, 1.0)
	var p: float = (1.0 - u * u) * (1.0 - u * u)
	if hi > lo:
		var v: float = minf(absf(z - 0.5 * (lo + hi)) / maxf(hi - lo, fall), 1.0)
		p = maxf(p, (1.0 - v * v) * (1.0 - v * v))
	return p


## Is this match's ring a gen 2 planet's? (The hand-made world has no ring; 0 is the data's generation.)
static func gen2_ring(S: SimState) -> bool:
	if not (S.planetRing is Dictionary) or S.planetRing.is_empty():
		return false
	return (S.planetGen if S.planetGen > 0 else int(WorldClimate.data().get("gen", 1))) >= 2


## The level of the water over a body at x, height y on a gen 2 ring, where the sheet would hide him (from the first depth
## step, RenderLook.LAKE_BANDS.x); NO_SHORE where it wouldn't. AnimBody.set_under draws him over the water then. The ground and its water are the match's
## own (World's baseAt and depthOf). On a planet S.base is the ground as it was before the fight, and S.water only what the fight let in: read from those, a wet hole's level stood
## as high over the old ground as the hole was deep, and everyone over it was drawn as if under water. On the old strip the open sea isn't in S.water: its level is
## WorldWater.SEA_LEVEL over a base under RESERVOIR_BASE. Reads the sim's columns and writes nothing.
static func under_level(S: SimState, x: float, y: float) -> float:
	if not gen2_ring(S):
		return NO_SHORE
	var c: int = int(SimWrap.wrap(x) / SimConst.COL) % SimConst.NC
	var gr: float = WorldTerrain.baseAt(S, c) + WorldTerrain.lowD(S)[c]
	var lv: float = gr + WorldWater.depthOf(S, c)
	if S.frame == null and S.base[c] < WorldWater.RESERVOIR_BASE:
		lv = WorldWater.SEA_LEVEL
	if lv - gr < RenderLook.LAKE_BANDS.x:
		return NO_SHORE
	return lv if y < lv else NO_SHORE


## Each column's shore level: the standing level (ground plus water) of the water in it, or else of the nearest wet
## column within RenderLook.SHORE_COLS either side (the nearer; the higher on a tie), or NO_SHORE. The water shader
## keeps a land vertex beside water at that level when the land stands above it, so the sheet stays flat and the
## shoreline is where the land rises through it. Two sweeps, run only when the water or the ground changed.
## On a gen 2 ring low land past a lake's lip (the first land that reaches its level) is dry and has no level, however
## little under it it lies. Only the sea floods on (the white lines on gen 2's lakes were the foam on a lip with water drawn
## on both sides).
func _shore_levels(S: SimState) -> void:
	var nc: int = SimConst.NC
	var lips: bool = gen2_ring(S)
	var k: int = RenderLook.SHORE_COLS
	var dist := PackedInt32Array()
	dist.resize(nc)
	dist.fill(k + 1)
	shore.fill(NO_SHORE)
	for dir in [1, -1]:
		var lv: float = NO_SHORE
		var d: int = k + 1
		var past: bool = false
		for n in range(-k, nc):
			var i: int = posmod(n if dir == 1 else nc - 1 - n, nc)
			if S.water[i] >= WorldWater.MIN_DEPTH:
				lv = S.base[i] + S.deform[i] + S.water[i]
				d = 0
			else:
				d += 1
			if d == 0:
				past = false
			var low: bool = false
			if lips and d >= 1 and d <= k and absf(lv) >= WorldWater.MIN_DEPTH:
				if S.base[i] + S.deform[i] >= lv:
					past = true
				else:
					low = past
			if not low and d <= k and n >= 0 and (d < dist[i] or (d == dist[i] and lv > shore[i])):
				dist[i] = d
				shore[i] = lv


## Is column i drawn under standing water, as water.gdshaderinc has it? Water in the column, or dry land at most
## RenderLook.SHORE_FLOOD under the level beside it (row 20). Deeper low land beside water stays dry.
func flooded(S: SimState, i: int) -> bool:
	if S.water[i] >= WorldWater.MIN_DEPTH:
		return true
	var below: float = shore[i] - (S.base[i] + S.deform[i])
	return shore[i] > NO_SHORE * 0.5 and below > 0.0 and below <= RenderLook.SHORE_FLOOD


## The shore levels again within RenderLook.SHORE_COLS of the columns whose ground or water changed (the same answer
## as _shore_levels, for the few columns a tick touches).
func _shore_near(S: SimState, moved: PackedInt32Array) -> void:
	var nc: int = SimConst.NC
	var k: int = RenderLook.SHORE_COLS
	if RenderLook.SHORE_RUNS:
		# The changed columns in runs (sorted; two closer than 2k + 1 share one): each run's columns k either side, as below. A run with
		# no water within 2k of it has no shore: every column reads NO_SHORE, as _shore_at would, without a walk (a blast in a dry city).
		var mv: PackedInt32Array = moved.duplicate()
		mv.sort()
		var s: int = 0
		while s < mv.size():
			var e: int = s
			while e + 1 < mv.size() and mv[e + 1] - mv[e] <= 2 * k + 1:
				e += 1
			var a: int = mv[s] - k
			var z: int = mv[e] + k
			var dry: bool = true
			for c in range(a - k, z + k + 1):
				if S.water[posmod(c, nc)] >= WorldWater.MIN_DEPTH:
					dry = false
					break
			for c in range(a, z + 1):
				var i: int = posmod(c, nc)
				shore[i] = NO_SHORE if dry else _shore_at(S, i)
			s = e + 1
		return
	var todo := PackedByteArray()
	todo.resize(nc)
	var list := PackedInt32Array()
	for c in moved:
		for d in range(-k, k + 1):
			var i: int = posmod(c + d, nc)
			if todo[i] == 0:
				todo[i] = 1
				list.append(i)
	for i in list:
		shore[i] = _shore_at(S, i)


func _shore_at(S: SimState, i: int) -> float:
	var nc: int = SimConst.NC
	var m: float = WorldWater.MIN_DEPTH
	if S.water[i] >= m:
		return S.base[i] + S.deform[i] + S.water[i]
	var lips: bool = gen2_ring(S)
	var g: float = S.base[i] + S.deform[i]
	var top_a: float = -INF   # the highest land between i and the column looked at, on each side
	var top_b: float = -INF
	var open_a: bool = true
	var open_b: bool = true
	for d in range(1, RenderLook.SHORE_COLS + 1):
		var a: int = posmod(i + d, nc)
		var b: int = posmod(i - d, nc)
		var la: float = S.base[a] + S.deform[a] + S.water[a] if S.water[a] >= m and open_a else NO_SHORE
		var lb: float = S.base[b] + S.deform[b] + S.water[b] if S.water[b] >= m and open_b else NO_SHORE
		if lips:
			if la > NO_SHORE and absf(la) >= m and top_a >= la and g < la:
				la = NO_SHORE
				open_a = false
			if lb > NO_SHORE and absf(lb) >= m and top_b >= lb and g < lb:
				lb = NO_SHORE
				open_b = false
		if la > NO_SHORE or lb > NO_SHORE:
			return maxf(la, lb)
		top_a = maxf(top_a, S.base[a] + S.deform[a])
		top_b = maxf(top_b, S.base[b] + S.deform[b])
	return NO_SHORE


## The depth range of the footprints of the fallen buildings over each column that leave a heap (rows up to
## WorldStructures.RUBBLE_ROW_MAX, as _heapRow; a deeper row's adds none, so it doesn't spread another's): heap()'s
## second mound. Columns with none keep [0, 0] (the heap is only the plane's mound).
func _rubble_depths(S: SimState) -> void:
	rub_lo.fill(0.0)
	rub_hi.fill(0.0)
	_rubble_seen = S.rubble.duplicate()
	var nc: int = SimConst.NC
	for b in S.buildings:
		if b.alive or (b.row > WorldStructures.RUBBLE_ROW_MAX and not S.depthOn):
			continue
		var half: float = WorldStructures.RUBBLE_SPILL * b.w
		var c0: int = int(floor((b.x - half) / SimConst.COL))
		var c1: int = int(ceil((b.x + half) / SimConst.COL))
		var lo: float = b.z - b.d * 0.5
		var hi: float = b.z + b.d * 0.5
		for c in range(c0, c1 + 1):
			var i: int = posmod(c, nc)
			if S.rubble[i] <= 0.0:
				continue
			if rub_hi[i] > rub_lo[i]:
				rub_lo[i] = minf(rub_lo[i], lo)
				rub_hi[i] = maxf(rub_hi[i], hi)
			else:
				rub_lo[i] = lo
				rub_hi[i] = hi
			dirty[i] = 1


## Ground height at world x and depth z, as drawn: groundY on the fighter plane, the bowl field elsewhere (linear
## between columns, like the mesh).
func ground_at(S: SimState, x: float, z: float) -> float:
	if z == 0.0:
		return WorldTerrain.groundY(S, x)
	var c: float = SimWrap.wrap(x) / SimConst.COL
	var fi: float = floor(c)
	var i: int = int(fi)
	if tile_field != null:
		# The tile ground: what's drawn there, and the bowls the vertex stage draws on it. The tile carries every other mark (RenderTileField._field_node).
		var td: Vector3 = tile_field.dir_at(x, z, S.frame)
		return tile_field.height_at(td) + offset_at(S, i, fi * SimConst.COL, z) + WorldStore.bowlsAt(S, td.x, td.y, td.z)
	var j: int = (i + 1) % SimConst.NC
	var a: float = S.base[i] + offset_at(S, i, fi * SimConst.COL, z)
	var b: float = S.base[j] + offset_at(S, j, (fi + 1.0) * SimConst.COL, z)
	return a + (b - a) * (c - fi)


## The furrow of a glancing impact in depth: the sim's skid (a trench from the tail into the bowl, depth sdepth at the
## bowl fading as (1 - s / len)^2), given a width across the band that grows with the crater.
static func furrow(dx: float, z: float, r: float, skid: float, sd: float) -> float:
	if sd <= 0.0 or skid == 0.0 or dx * skid < 0.0:
		return 0.0
	var q: float = 1.0 - absf(dx) / absf(skid)
	if q <= 0.0:
		return 0.0
	var wf: float = maxf(RenderLook.FURROW_W_MIN, RenderLook.FURROW_W_R * r)
	var t: float = clampf(1.0 - z * z / (wf * wf), 0.0, 1.0)
	return -sd * q * q * t * t


## Half width across the band of the residual at a column: a slide trench is as wide across as its record says; a
## beam groove as wide across as the sim made it along (its half width grows with the beam power P, which the burn
## intensity encodes: WorldCrater.scorch); anything else spreads RenderLook.GROUND_SPREAD.
static func groove_half(scorch: float, trench_hw: float = 0.0) -> float:
	var w: float = 0.0
	if scorch > 0.01:
		var P: float = clampf((scorch - WorldCrater.SCORCH_INT0) / WorldCrater.SCORCH_INT_P, P_MIN, P_MAX)
		w = WorldCrater.SCORCH_HW0 + WorldCrater.SCORCH_HW_P * P
	if trench_hw > 0.0:
		return maxf(w, trench_hw)
	return w if w > 0.0 else RenderLook.GROUND_SPREAD


## A slide's trench width over the columns it crossed (and a trench's width beyond each end).
func _add_slide(sl) -> void:
	var nc: int = SimConst.NC
	var a: float = minf(sl.x0, sl.x0 + SimWrap.sdx(sl.x0, sl.x1)) - sl.hw
	var b: float = maxf(sl.x0, sl.x0 + SimWrap.sdx(sl.x0, sl.x1)) + sl.hw
	var c0: int = int(floor(a / SimConst.COL))
	var c1: int = int(ceil(b / SimConst.COL))
	for c in range(c0, c1 + 1):
		var i: int = posmod(c, nc)
		if sl.hw > trench[i]:
			trench[i] = sl.hw
		dirty[i] = 1


const P_MIN: float = WorldCrater.BEAM_P_BASE
const P_MAX: float = WorldCrater.BEAM_P_BASE + 100.0 / WorldCrater.BEAM_P_POWER


## Put record idx into the lists of the columns it reaches (bowl, rim, apron and furrow), keeping each column's K most
## energetic craters; and into the crater texture.
func _add(S: SimState, idx: int) -> void:
	var c = S.craters[idx]
	if idx < LIST_W:
		var o: int = idx * 4
		cdata[o] = c.x
		cdata[o + 1] = c.r
		cdata[o + 2] = c.depth
		cdata[o + 3] = c.rim
		o = (LIST_W + idx) * 4
		cdata[o] = c.skid
		cdata[o + 1] = c.sdepth
		cdata[o + 2] = c.energy
		cdata[o + 3] = c.t
	var nc: int = SimConst.NC
	var reach: float = c.r * (1.0 + WorldCrater.RIM_OUT) + absf(c.skid)
	var c0: int = int(floor(c.x / SimConst.COL))
	var n: int = int(ceil(reach / SimConst.COL)) + 1
	var keep: bool = not _store_holds(S, idx)
	for kk in range(-n, n + 1):
		var i: int = (c0 + kk + nc) % nc
		dirty[i] = 1
		if not keep:
			continue   # the store's: the tile ground draws it where it lies (the columns still look again: the ground there changed)
		var slot: int = -1
		for k in range(K):
			var cur: int = int(lists[k * nc + i])
			if cur < 0 or S.craters[cur].energy < c.energy:
				slot = k
				break
		if slot < 0:
			continue
		for k in range(K - 1, slot, -1):
			lists[k * nc + i] = lists[(k - 1) * nc + i]
		lists[slot * nc + i] = float(idx)


## Whether an entry the rows keep (held 0) now has a store record of its own time and radius that no entry has claimed: it was added before its
## record was there (the frame saw the dig before the store took it), and the tile ground draws that record's bowl as well.
func _held_late(S: SimState) -> bool:
	if tile_field == null or S.frame == null or int(S.storeN) == 0:
		return false
	for idx in range(mini(held.size(), S.craters.size())):
		if held[idx] != 0:
			continue
		var c = S.craters[idx]
		for k in range(int(S.storeN)):
			var o: int = k * WorldStore.STRIDE
			if int(S.store[o]) == WorldStore.KIND_CRATER and not _claimed.has(k) and absf(S.store[o + 8] - float(c.t)) < 1.0e-6 and absf(S.store[o + 4] - float(c.r)) < 1.0e-3:
				return true
	return false


## Is S.craters[idx] World's store's, on the tile ground of a field world: a crater record in the store of the same time
## and radius that no earlier entry has claimed (an entry and its record are made by the same dig, WorldCrater). Sets held[idx].
func _store_holds(S: SimState, idx: int) -> bool:
	if held.size() <= idx:
		held.resize(idx + 1)
	held[idx] = 0
	if tile_field == null or S.frame == null or int(S.storeN) == 0:
		return false
	var c = S.craters[idx]
	for k in range(int(S.storeN)):
		var o: int = k * WorldStore.STRIDE
		if int(S.store[o]) != WorldStore.KIND_CRATER or _claimed.has(k):
			continue
		if absf(S.store[o + 8] - float(c.t)) < 1.0e-6 and absf(S.store[o + 4] - float(c.r)) < 1.0e-3:
			_claimed[k] = true
			held[idx] = 1
			return true
	return false


## The residual at column i: the sim's deform minus what the listed craters and furrows give on the fighter plane.
func _g_col(S: SimState, i: int) -> void:
	var xw: float = float(i) * SimConst.COL
	var s: float = 0.0
	for k in range(K):
		var ci: int = int(lists[k * SimConst.NC + i])
		if ci < 0:
			break
		var c = S.craters[ci]
		var dx: float = xw - c.x
		dx -= SimConst.W * roundf(dx / SimConst.W)
		s += WorldCrater.profile(absf(dx) / c.r, c.depth, c.rim) + furrow(dx, 0.0, c.r, c.skid, c.sdepth)
	g[i] = S.deform[i] - s


func _upload(S: SimState, craters_changed: bool, rows: bool = true) -> void:
	if craters_changed:
		crater_gen += 1
	if rows:
		rows_sent += 1
		var bytes: PackedByteArray = S.base.to_byte_array() + S.deform.to_byte_array() + g.to_byte_array() + S.scorch.to_byte_array() + S.water.to_byte_array() + _heat.to_byte_array() + lists.to_byte_array() + _far.to_byte_array() + S.crack.to_byte_array() + trench.to_byte_array() + S.rubble.to_byte_array() + rub_lo.to_byte_array() + rub_hi.to_byte_array() + shore.to_byte_array() + _zone.to_byte_array()
		img.set_data(tw, ROWS * rpl, false, Image.FORMAT_RF, bytes)
		tex.update(img)
	if craters_changed:
		cimg.set_data(LIST_W, 2, false, Image.FORMAT_RGBAF, cdata.to_byte_array())
		ctex.update(cimg)


## A new world on the same length (planet_view.gd): the far rows follow its biomes. rebuild() uploads them.
func far_again() -> void:
	_far = far_rows()
	_zone = zone_rows(_far.slice(2 * SimConst.NC))


## The scorch and the heat, the rows the shaders read from `hot` (ground.gdshaderinc gh()): the scorch first, then the heat.
func _upload_hot(S: SimState) -> void:
	himg.set_data(tw, 2 * rpl, false, Image.FORMAT_RF, S.scorch.to_byte_array() + _heat.to_byte_array())
	htex.update(himg)


## The far terrain's per-column relief amplitude and base multiplier (RenderLook.FAR_RELIEF by biome), box-smoothed
## over RenderLook.FAR_SMOOTH_COLS each side so biome borders don't step, then each column's biome index. Three rows
## of NC: amplitude, multiplier, biome.
static func far_rows() -> PackedFloat32Array:
	var nc: int = SimConst.NC
	var raw := PackedFloat32Array()
	raw.resize(nc * 2)
	var biome := PackedFloat32Array()
	biome.resize(nc)
	for i in range(nc):
		var b: String = WorldBiomes.biomeAt(float(i) * SimConst.COL + SimConst.COL * 0.5)
		var r: Array = RenderLook.FAR_RELIEF[b]
		raw[i] = r[1] * (RenderLook.MS if b == "mountains" else RenderLook.WS)
		raw[nc + i] = r[0]
		biome[i] = float(BIOME_ORDER.find(b))
	var out := PackedFloat32Array()
	out.resize(nc * 2)
	var m: int = RenderLook.FAR_SMOOTH_COLS
	for row in range(2):
		# A running box sum, so a new world (World's turn) costs a few milliseconds, not tens.
		var s: float = 0.0
		for k in range(-m, m + 1):
			s += raw[row * nc + posmod(k, nc)]
		for i in range(nc):
			out[row * nc + i] = s / float(2 * m + 1)
			s += raw[row * nc + posmod(i + m + 1, nc)] - raw[row * nc + posmod(i - m, nc)]
	return out + biome


static var fine_on: bool = true   # gen 2's fine palettes in the band (zone_rows); main's --nofine turns them off


## Each column's border zone (rows ROW_ZONE_A, _B and _X; Art: a border between two biomes is a zone a third of the
## 1,200-unit window wide, its colour stepped in five hard bands): the palette ids of the biomes left and right of the
## nearest border within half RenderLook.BIOME_ZONE, and where that border lies (in columns). A column with none has its
## own biome both sides and NO_BORDER. The planet wraps. One pass over the borders, so a new world (World's turn) costs
## well under a millisecond. On a gen 2 planet a column's biome is its fine one (WorldBiomes.fineNameAt: all 15 of
## Art's palettes; a town's or a city's ground its own), not the stored one bio holds (the far map's shares keep that).
static func zone_rows(bio: PackedFloat32Array) -> PackedFloat32Array:
	var nc: int = bio.size()
	var half: float = RenderLook.BIOME_ZONE * 0.5 / SimConst.COL
	var idmap := PackedFloat32Array()
	for nm in BIOME_ORDER:
		idmap.append(float(RenderBiomeLook.id_of(nm)))
	var ids := PackedFloat32Array()
	ids.resize(nc)
	for i in range(nc):
		ids[i] = idmap[clampi(int(bio[i]), 0, idmap.size() - 1)]
	if fine_on and WorldBiomes.fineCols.size() == nc and WorldBiomes.planetCols.size() == nc:
		var by: Dictionary = {}   # a fine id (or a settlement's stored code + 256) -> its palette id, looked up once
		for i in range(nc):
			var st: int = WorldBiomes.planetCols[i]
			var key: int = 256 + st if st >= 7 else int(WorldBiomes.fineCols[i])
			if not by.has(key):
				by[key] = float(RenderBiomeLook.id_of(WorldBiomes.fineNameAt((float(i) + 0.5) * SimConst.COL)))
			ids[i] = by[key]
	var out := PackedFloat32Array()
	out.resize(3 * nc)
	var dist := PackedFloat32Array()
	dist.resize(nc)
	dist.fill(1.0e9)
	for i in range(nc):
		out[i] = ids[i]
		out[nc + i] = ids[i]
		out[2 * nc + i] = NO_BORDER
	var m: int = ceili(half)
	for j in range(nc):
		var a: float = ids[posmod(j - 1, nc)]
		var b: float = ids[j]
		if a == b:
			continue
		for k in range(-m, m):   # the columns j + k: k + 0.5 columns from the border between j - 1 and j
			var dd: float = absf(float(k) + 0.5)
			var c: int = posmod(j + k, nc)
			if dd <= half and dd < dist[c]:
				dist[c] = dd
				out[c] = a
				out[nc + c] = b
				out[2 * nc + c] = float(j)
	return out


## The bytes the GPU holds for one data row (for tests).
func row_bytes(row: int) -> PackedByteArray:
	var w: int = SimConst.NC * 4
	if row == ROW_SCORCH or row == ROW_HEAT:
		var h: int = 0 if row == ROW_SCORCH else 1   # the scorch and the heat the shaders read are in `hot`
		return himg.get_data().slice(h * w, (h + 1) * w)
	var d: PackedByteArray = img.get_data()
	return d.slice(row * w, (row + 1) * w)
