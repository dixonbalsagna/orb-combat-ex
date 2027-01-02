class_name WorldField
extends RefCounted
## Planet generation 3: the ground is a field of nodes on the planet (docs/world/ring-any-angle/research.md T6 stage 3, simulation.md section 9; data/biomes/field.json). A node is gen 2's own surface read at one
## point of a cube-sphere (surfAt plus the surface detail, the value a ring column holds today); the ground between nodes is the two triangles of its cell. Nothing noise-based is read between nodes, so a point's
## height is a lookup: the same at any bearing, for any ring, in any order. Gen 2 is untouched; a planet is gen 3 only when a setup names planetGen 3.
##
## The lattice: six faces of `cells` cells (128 units a cell at 300), nodes at the cell corners; a node on a face's edge is read once from each face (the same point, the same value to the last bit or a rounding
## of it). The bake is the same lattice at every `bakeStride`-th node (512 units at 4): nested, not separate, so a bake node is a canonical node and the two levels agree at every shared point. A reader picks its
## level by what it is (near readers the canonical nodes, the forecasts the bake) and never by what has been read already, or two machines would stand on different ground.
##
## The convention is Rendering's tile key (a cube-sphere of equal-angle faces: direction = normalize(n + e1 tan(s pi/4) + e2 tan(t pi/4)), s and t in [-1, 1]; docs/rendering/pending/2026-10-31-swing-test/bake.gd).
## Float64 arithmetic with our own sin, cos and atan only; the node values are stored as float32, as S.base is. The field is memoised outside the sim state by the planet's seed and is a pure function of it and of
## the data, so a cache changes nothing it returns.

const PATH := "res://data/biomes/field.json"
const SCHEMA := "biomes.field/1"
const UNKNOWN := 255          # a node not read yet (a biome is 0 to 6, a fine biome 0 to 14)
const NODE_UNITS := 2         # a node is about 45 to 55 microseconds; a load unit (SimPlanetLoad) is about 20

## n, e1, e2 of each face (Rendering's FACES table).
const FACES: Array = [
	[[1.0, 0.0, 0.0], [0.0, 1.0, 0.0], [0.0, 0.0, 1.0]],
	[[-1.0, 0.0, 0.0], [0.0, 0.0, 1.0], [0.0, 1.0, 0.0]],
	[[0.0, 1.0, 0.0], [0.0, 0.0, 1.0], [1.0, 0.0, 0.0]],
	[[0.0, -1.0, 0.0], [1.0, 0.0, 0.0], [0.0, 0.0, 1.0]],
	[[0.0, 0.0, 1.0], [1.0, 0.0, 0.0], [0.0, 1.0, 0.0]],
	[[0.0, 0.0, -1.0], [0.0, 1.0, 0.0], [1.0, 0.0, 0.0]],
]

static var _d: Dictionary = {}
static var _loaded: bool = false
static var _errors: Array = []
static var _hash: String = ""
static var _fields: Dictionary = {}     # _fkey(seed): the seed and the size -> Field (a few: each holds about 3.2 MB when whole)
static var _lf: int = 0                 # locate's answer: the face and the point in it, in cells
static var _la: float = 0.0
static var _lb: float = 0.0
static var _PI4: float = 0.0
static var refineOverride: int = -1     # a tool's choice for the records: -1 the data's, 0 off, 1 on (set before a field is made)
static var _vh: float = 0.0             # _read's answer: height (with the surface detail), stored biome, fine biome
static var _vb: int = 0
static var _vf: int = 0


## One planet's nodes. h: float32 heights; b: the stored biome (UNKNOWN until read); f: the fine biome. Index face * (cells + 1)^2 + j * (cells + 1) + i.
class Field extends RefCounted:
	var P: WorldPlanet.Planet
	var seed: int = 0
	var N: int = 300
	var stride: int = 4
	var side: int = 301
	var h := PackedFloat32Array()
	var b := PackedByteArray()
	var f := PackedByteArray()
	var reads: int = 0            # nodes read (not state: a count for tools and the load's progress)
	var footCells: Dictionary = {}   # the deep seas' foot (world/deep.gd): per bake cell, the land nodes near it, as asked (derived from the nodes)
	var footNodes: Dictionary = {}   # ... and per bake node, its direction when it is land, else false
	var bakeK: int = 0            # the bake's progress: nodes done, in bake order
	var bakeN: int = 0            # the bake's nodes in all
	var bakeDone: bool = false
	var bakeHash: String = ""
	var fromCache: bool = false    # the bake was read back from the cache (WorldFieldCache), not computed
	var pend: bool = false         # a cache hit being copied into the arrays and hashed, a slice at a time (bakeStep)
	var pH := PackedFloat32Array()
	var pB := PackedByteArray()
	var pF := PackedByteArray()
	var cbytes := PackedByteArray()    # a staged cache load: the file, how far its checksum has run, the stage (0 none, 1 checksum, 2 witnesses)
	var cpos: int = 0
	var csha = null
	var cstage: int = 0
	var hasher = null
	var extra := PackedInt32Array()      # canonical nodes beyond the bake that are held (read, or loaded from the pool): what WorldFieldPool writes
	var extraSub := PackedInt64Array()   # the same for sub-nodes
	var poolLoaded: int = 0              # nodes the pool file holds now
	var oh: float = 0.0           # the last sample's height, stored biome and fine biome
	var ob: int = 0
	var ofine: int = 0
	var ice = null                # the glaciers over this planet (WorldGlacier.lay), laid at the first read after its rivers are made; painted on the reads, never on the nodes
	var refine: bool = false      # the records on (field.json refine.enabled, or a tool's override)
	var sub: int = 4
	var S4: int = 1201            # sub-nodes along a face's edge (cells * sub + 1)
	var rf := PackedByteArray()   # a cell's state: 0 not decided, 1 plain, 2 refined
	var sh: Dictionary = {}       # sub-node key -> height (float64 of the exact read; the canonical ones are the canonical node's)
	var sb: Dictionary = {}       # sub-node key -> stored biome | fine biome << 8
	var shOld: Dictionary = {}    # the generation before sh and sb (_turnSubs): read again from here, never written
	var sbOld: Dictionary = {}
	var extraSubH := PackedFloat32Array()   # extraSub's values as the pool file holds them, kept apart so a turn cannot take them from under WorldFieldPool.store
	var extraSubB := PackedInt32Array()
	var turns: int = 0            # how many times the sub-node tables have turned (a count for tools)
	var refined: int = 0          # cells refined so far (a count for tools)
	var subReads: int = 0


static func data() -> Dictionary:
	if not _loaded:
		_load()
	return _d


static func dataErrors() -> Array:
	if not _loaded:
		_load()
	return _errors


## A hash of the parsed data without the "_" notes: folded into a gen 3 planet's data hash (WorldPlanet.dataHash).
static func dataHash() -> String:
	if not _loaded:
		_load()
	return _hash


static func _load() -> void:
	_loaded = true
	_d = {}
	_errors = []
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		_errors.append("field.json: cannot open " + PATH)
		return
	var j = JSON.parse_string(f.get_as_text())
	if not (j is Dictionary) or j.get("schema", "") != SCHEMA:
		_errors.append("field.json: not a %s object" % SCHEMA)
		return
	for k in ["cells", "bakeStride", "refine"]:
		if not j.has(k):
			_errors.append("field.json: %s is missing" % k)
			return
	var cells: int = int(j.cells)
	var st: int = int(j.bakeStride)
	if cells < 4 or st < 1 or cells % st != 0:
		_errors.append("field.json: cells must be a multiple of bakeStride")
		return
	_d = j
	var h := SimHash.Hasher.new()
	h.text("biomes.field")
	FighterData._canon(h, j)
	_hash = h.hex()


static func cells() -> int:
	return int(data().get("cells", 300)) * SimConst.PLANET_NC / SimConst.PLANET_NC_MEDIUM   # the nodes stay 128 units apart whatever the planet's size


static func bakeStride() -> int:
	if SimConst.PLANET_NC != SimConst.PLANET_NC_MEDIUM:
		return WorldPlanetSize.bakeStrideFor(SimConst.PLANET_NC)
	return int(data().get("bakeStride", 4))


## The field of planet P (a gen 3 planet): memoised by the seed, the size and the planet dials P was made with. Only a few are kept, the oldest made first out.
static func of(P: WorldPlanet.Planet) -> Field:
	var key: int = _fkey(P.seed, P.dials)
	if _fields.has(key):
		return _fields[key]
	var F := Field.new()
	F.P = P
	F.seed = P.seed
	F.N = cells()
	F.stride = bakeStride()
	F.side = F.N + 1
	var n: int = 6 * F.side * F.side
	F.h.resize(n)
	F.h.fill(0.0)
	F.b.resize(n)
	F.b.fill(UNKNOWN)
	F.f.resize(n)
	F.f.fill(0)
	var bs: int = F.N / F.stride + 1
	F.bakeN = 6 * bs * bs
	var rd: Dictionary = data().get("refine", {})
	F.refine = bool(rd.get("enabled", false)) if refineOverride < 0 else refineOverride == 1
	F.sub = int(rd.get("sub", 4))
	F.S4 = F.N * F.sub + 1
	if F.refine:
		F.rf.resize(6 * F.N * F.N)
		F.rf.fill(0)
	while _fields.size() >= 3:
		_fields.erase(_fields.keys()[0])
	_fields[key] = F
	return F


## The memo's key: the seed, the planet's size and its dials, as WorldPlanet._key (a planet's field at one size is not its field at another: its lattice has cells() nodes to an edge; nor under
## another water, climate or city step: the field reads the planet it was made for).
static func _fkey(seed: int, dials: int) -> int:
	return seed ^ ((SimConst.PLANET_NC - SimConst.PLANET_NC_MEDIUM) << 40) ^ (dials << 52)


static func forget() -> void:
	_fields.clear()


## Whether a planet's bake is done (a load's step finished it, or a tool ran it): the field exists and holds every bake node. The dials asked about are the ones in force (the caller puts a setup's in force).
static func bakeReady(seed: int) -> bool:
	var key: int = _fkey(seed, WorldDials.keyInt())
	return _fields.has(key) and (_fields[key] as Field).bakeDone


## ===================================================================== the lattice
static func _tanq(k2: int, n: int) -> float:
	if k2 == 0:
		return 0.0
	if k2 == n:
		return 1.0
	if k2 == -n:
		return -1.0
	var x: float = float(k2) / float(n) * (SimMathx.PI / 4.0)
	return SimDetMath.sin(x) / SimDetMath.cos(x)


## The unit direction of node (i, j) of a face at `n` cells a face: n + e1 tan(s pi/4) + e2 tan(t pi/4), s = 2 i / n - 1.
static func dirOf(face: int, i: int, j: int, n: int) -> Array:
	var fc: Array = FACES[face]
	var nn: Array = fc[0]
	var e1: Array = fc[1]
	var e2: Array = fc[2]
	var ts: float = _tanq(2 * i - n, n)
	var tt: float = _tanq(2 * j - n, n)
	var x: float = nn[0] + e1[0] * ts + e2[0] * tt
	var y: float = nn[1] + e1[1] * ts + e2[1] * tt
	var z: float = nn[2] + e1[2] * ts + e2[2] * tt
	var l: float = 1.0 / sqrt(x * x + y * y + z * z)
	return [x * l, y * l, z * l]


## Where a unit direction falls: sets _lf (the face) and _la, _lb (the point in it, in cells of `n` a face, 0 to n).
static func _locate(qx: float, qy: float, qz: float, n: int) -> void:
	if _PI4 == 0.0:
		_PI4 = SimMathx.PI / 4.0
	var ax: float = absf(qx)
	var ay: float = absf(qy)
	var az: float = absf(qz)
	var face: int
	if ax >= ay and ax >= az:
		face = 0 if qx > 0.0 else 1
	elif ay >= az:
		face = 2 if qy > 0.0 else 3
	else:
		face = 4 if qz > 0.0 else 5
	var fc: Array = FACES[face]
	var nn: Array = fc[0]
	var e1: Array = fc[1]
	var e2: Array = fc[2]
	var w: float = nn[0] * qx + nn[1] * qy + nn[2] * qz
	var s: float = WorldPlanet.atanf((e1[0] * qx + e1[1] * qy + e1[2] * qz) / w) / _PI4
	var t: float = WorldPlanet.atanf((e2[0] * qx + e2[1] * qy + e2[2] * qz) / w) / _PI4
	_lf = face
	_la = (s + 1.0) * 0.5 * float(n)
	_lb = (t + 1.0) * 0.5 * float(n)


## ===================================================================== a node
## The surface read at a unit direction, as a ring column holds it: gen 2's surface there, and the surface detail (ordinary land; a quarter on an ice sheet above 100 units). Sets _vh, _vb, _vf.
static func _read(F: Field, d: Array) -> void:
	var P: WorldPlanet.Planet = F.P
	WorldPlanet.surfRaw(P, d[0], d[1], d[2])   # a node holds the natural ground: the deep seas are laid on at the read (sample, block; world/deep.gd), so no coast moves
	var hh: float = P.outH
	var bb: int = P.outB
	var c: Dictionary = P.c
	if bb >= WorldPlanet.BIO_PLAINS and bb <= WorldPlanet.BIO_MOUNTAINS:
		hh += (WorldPlanet._fbm(P.nm, P.R, d[0], d[1], d[2], c.detailScale, int(c.detailOct), P.seed + int(c.sDetail)) - 0.5) * c.detailAmp
		hh = WorldDeep.dry(P, hh, P.outH)
	elif bb == WorldPlanet.BIO_ICE_SHEET and hh > 100.0:
		hh += (WorldPlanet._fbm(P.nm, P.R, d[0], d[1], d[2], c.detailScale, int(c.detailOct), P.seed + int(c.sDetail)) - 0.5) * c.detailAmp * c.detailSheet
	_vh = WorldPlanetSize.reliefClamp(hh)   # the detail above is added after the relief cap: never over it
	_vb = bb
	_vf = P.outF if P.outF >= 0 else bb


## Reads node (face, i, j) if it has not been; returns its index.
static func ensure(F: Field, face: int, i: int, j: int) -> int:
	var idx: int = face * F.side * F.side + j * F.side + i
	if F.b[idx] != UNKNOWN:
		return idx
	_read(F, dirOf(face, i, j, F.N))
	F.h[idx] = _vh
	F.f[idx] = _vf
	F.b[idx] = _vb
	F.reads += 1
	if (i % F.stride != 0 or j % F.stride != 0) and F.extra.size() < WorldFieldPool.CAP:
		F.extra.append(idx)
	return idx


## ===================================================================== the records: exact sub-nodes where the ground is creased
## sh and sb are a cache of the planet's own values, so they may forget: nothing a result depends on is in them, only time. They are held in two generations. When sh reaches SUB_GEN entries (at the start of a read,
## never between a key and its use) it becomes the old generation and a new one starts; an entry read again is carried over without being computed; what a whole generation did not read is dropped, and read from the
## planet again if asked, bit for bit the same. So a field holds at most about 2 x SUB_GEN sub-nodes however long and however many the matches (about 64 bytes an entry in each of the two tables: at most some 37 MiB a field at 150,000, about what one long match held before). A five-minute match computes about 200,000, so it turns once and drops nothing: entries are only dropped at the second turn.
const SUB_GEN: int = 150000
static var subGenOverride: int = 0   # tests only: above 0, this generation size (field_subcap_check; a very large one is the old unbounded table)


static func _turnSubs(F: Field) -> void:
	if F.sh.size() < (subGenOverride if subGenOverride > 0 else SUB_GEN):
		return
	F.shOld = F.sh
	F.sbOld = F.sb
	F.sh = {}
	F.sb = {}
	F.turns += 1


## Sub-node (i4, j4) of a face at `sub` times the canonical resolution: a canonical node where both are multiples of sub, else the planet's function read there (the direction by dirOf at cells * sub, so a
## sub-node on a cell's edge is the same point, to the bit, from either cell). Returns its key in F.sh and F.sb (in the current generation: read it before the next _turnSubs).
static func _subKey(F: Field, face: int, i4: int, j4: int) -> int:
	var key: int = (face * F.S4 + j4) * F.S4 + i4
	if F.sh.has(key):
		return key
	var old = F.shOld.get(key)
	if old != null:   # the generation before had it: carried over, not computed
		F.sh[key] = old
		F.sb[key] = F.sbOld[key]
		return key
	if i4 % F.sub == 0 and j4 % F.sub == 0:
		var idx: int = ensure(F, face, i4 / F.sub, j4 / F.sub)
		F.sh[key] = F.h[idx]
		F.sb[key] = int(F.b[idx]) | (int(F.f[idx]) << 8)
	else:
		_read(F, dirOf(face, i4, j4, F.N * F.sub))
		F.sh[key] = float(PackedFloat32Array([_vh])[0])   # as a column stores it
		F.sb[key] = _vb | (_vf << 8)
		F.subReads += 1
		if F.turns == 0 and F.extraSub.size() < WorldFieldPool.CAP:   # the pool takes what the first generation reads (after a turn a dropped node read again would be listed twice)
			F.extraSub.append(key)
			F.extraSubH.append(F.sh[key])
			F.extraSubB.append(F.sb[key])
	return key


## Whether cell (i, j) of a face is refined: a function of its own four corners, so the same on every machine whatever has been read. A cell on a face's rim is never refined (its neighbour is on another face).
static func cellRefined(F: Field, face: int, i: int, j: int) -> bool:
	if not F.refine or i < 1 or j < 1 or i > F.N - 2 or j > F.N - 2:
		return false
	var ci: int = (face * F.N + j) * F.N + i
	var st: int = F.rf[ci]
	if st != 0:
		return st == 2
	var k00: int = ensure(F, face, i, j)
	var k10: int = ensure(F, face, i + 1, j)
	var k01: int = ensure(F, face, i, j + 1)
	var k11: int = ensure(F, face, i + 1, j + 1)
	var flag: bool = refinedByCorners(F.h[k00], F.h[k10], F.h[k01], F.h[k11])
	F.rf[ci] = 2 if flag else 1
	if flag:
		F.refined += 1
	return flag


## THE ONE RULE for whether a cell is read at 32 units, from its four corner heights alone (no noise, no state): the corners step by more than refine.step, or their span reaches the shoreline height widened by
## refine.shoreBand each side. Renderers that hold a tile's corner heights call this and agree with the sim by construction. (A cell on a face's rim is never refined whatever its corners say: cellRefined, refined.)
static func refinedByCorners(h00: float, h10: float, h01: float, h11: float) -> bool:
	var lo: float = minf(minf(h00, h10), minf(h01, h11))
	var hi: float = maxf(maxf(h00, h10), maxf(h01, h11))
	var rd: Dictionary = data().refine
	var band: float = float(rd.shoreBand)
	return hi - lo > float(rd.step) or (lo < WorldWater.SHORE_WET + band and hi > WorldWater.SHORE_WET - band)


## Whether canonical cell (i, j) of a face is refined, for a planet (reads its four corner nodes, which are computed if missing; nothing else). The refined cell's sub-nodes are on the N = 1200 lattice, nested in the
## canonical 300: dirOf(face, i4, j4, cells() * sub) with i4 = i * sub + k, 32 units, and every fourth is the canonical node.
static func refined(P: WorldPlanet.Planet, face: int, i: int, j: int) -> bool:
	return cellRefined(of(P), face, i, j)


## The height of the shoreline test (the sim's WorldWater.SHORE_WET: the sea fills every sea-connected column whose ground is below it, and a body wades there). The water's surface is WorldWater.SEA_LEVEL (0);
## open sea is ground below WorldWater.RESERVOIR_BASE. The records use this one value.
static func shore() -> float:
	return WorldWater.SHORE_WET


## A refined cell's ground at (u, v) in it: the two triangles of the sub-cell the point is in, from the exact sub-nodes. Sets oh, ob and ofine (the nearest sub-node's).
static func _sampleRefined(F: Field, face: int, i0: int, j0: int, u: float, v: float) -> void:
	_turnSubs(F)
	var sub: int = F.sub
	var fa: float = u * float(sub)
	var fb: float = v * float(sub)
	var ka: int = mini(int(fa), sub - 1)
	var kb: int = mini(int(fb), sub - 1)
	var su: float = fa - float(ka)
	var sv: float = fb - float(kb)
	var a0: int = i0 * sub + ka
	var b0: int = j0 * sub + kb
	var q00: int = _subKey(F, face, a0, b0)
	var q10: int = _subKey(F, face, a0 + 1, b0)
	var q01: int = _subKey(F, face, a0, b0 + 1)
	var q11: int = _subKey(F, face, a0 + 1, b0 + 1)
	var h00: float = F.sh[q00]
	var h10: float = F.sh[q10]
	var h01: float = F.sh[q01]
	var h11: float = F.sh[q11]
	if su + sv <= 1.0:
		F.oh = h00 + (h10 - h00) * su + (h01 - h00) * sv
	else:
		F.oh = h11 + (h01 - h11) * (1.0 - su) + (h10 - h11) * (1.0 - sv)
	var kn: int = (q00 if su < 0.5 else q10) if sv < 0.5 else (q01 if su < 0.5 else q11)
	var pb: int = F.sb[kn]
	F.ob = pb & 255
	F.ofine = pb >> 8


## The difference between the exact sub-nodes along one edge of a cell (e: 0 the v = 0 edge, 1 the v = 1, 2 the u = 0, 3 the u = 1) and the straight line between the corners, at t along it, in units.
static func _edgeDelta(F: Field, face: int, i0: int, j0: int, e: int, t: float) -> float:
	_turnSubs(F)
	var sub: int = F.sub
	var ca: float
	var cb: float
	var ia: int = i0 * sub
	var ja: int = j0 * sub
	var di: int = 0
	var dj: int = 0
	if e == 0:
		ca = F.h[ensure(F, face, i0, j0)]
		cb = F.h[ensure(F, face, i0 + 1, j0)]
		di = 1
	elif e == 1:
		ca = F.h[ensure(F, face, i0, j0 + 1)]
		cb = F.h[ensure(F, face, i0 + 1, j0 + 1)]
		ja += sub
		di = 1
	elif e == 2:
		ca = F.h[ensure(F, face, i0, j0)]
		cb = F.h[ensure(F, face, i0, j0 + 1)]
		dj = 1
	else:
		ca = F.h[ensure(F, face, i0 + 1, j0)]
		cb = F.h[ensure(F, face, i0 + 1, j0 + 1)]
		ia += sub
		dj = 1
	var fa: float = t * float(sub)
	var k: int = mini(int(fa), sub - 1)
	var f: float = fa - float(k)
	var d0: float = F.sh[_subKey(F, face, ia + di * k, ja + dj * k)] - (ca + (cb - ca) * float(k) / float(sub))
	var d1: float = F.sh[_subKey(F, face, ia + di * (k + 1), ja + dj * (k + 1))] - (ca + (cb - ca) * float(k + 1) / float(sub))
	return d0 + (d1 - d0) * f


## What a plain cell adds where a neighbour across one of its edges is refined: that edge's difference, fading to nothing across the cell, so the ground is whole along the edge and there is no crack.
static func _edgeCorrections(F: Field, face: int, i0: int, j0: int, u: float, v: float) -> float:
	var sum: float = 0.0
	if j0 > 0 and cellRefined(F, face, i0, j0 - 1):
		sum += _edgeDelta(F, face, i0, j0, 0, u) * (1.0 - v)
	if j0 < F.N - 1 and cellRefined(F, face, i0, j0 + 1):
		sum += _edgeDelta(F, face, i0, j0, 1, u) * v
	if i0 > 0 and cellRefined(F, face, i0 - 1, j0):
		sum += _edgeDelta(F, face, i0, j0, 2, v) * (1.0 - u)
	if i0 < F.N - 1 and cellRefined(F, face, i0 + 1, j0):
		sum += _edgeDelta(F, face, i0, j0, 3, v) * u
	return sum


## THE DIAGONAL RULE (World, Simulation and Rendering split a cell the same way): a cell (a, b) with corners h(a, b), h(a+1, b), h(a, b+1), h(a+1, b+1) is cut along the diagonal from (a+1, b) to (a, b+1), at u + v = 1
## (u along the first face axis, v along the second). Below it (u + v <= 1) the triangle (a, b), (a+1, b), (a, b+1); above it the triangle (a+1, b+1), (a, b+1), (a+1, b). A refined cell cuts each of its sub-cells the same way.
## The ground at a unit direction, one call: sets F.oh (height, from the cell's two triangles), F.ob (the stored biome of the nearest node) and F.ofine (its fine biome). `step` is 1 for the canonical
## nodes and the bake's stride for the bake; the same cell geometry, so a bake read at a bake node is the canonical read there. The canonical read adds the records (refine): exact sub-nodes in a creased
## cell, the difference along a shared edge in its neighbours. The bake never does: it is the forecasts' coarse ground.
static func sample(F: Field, qx: float, qy: float, qz: float, step: int = 1) -> void:
	_sampleNodes(F, qx, qy, qz, step)
	if F.oh < 0.0 and F.P.deepSea:   # applied to the ground between the nodes, not to the nodes: below 0 stays below and 0 stays 0, so land and coasts are to the bit
		F.oh = WorldDeep.bedOnField(F, qx, qy, qz, F.oh)


static func _sampleNodes(F: Field, qx: float, qy: float, qz: float, step: int) -> void:
	var iced: bool = _iced(F)   # before anything: laying them reads this field and would overwrite this read
	var n: int = F.N / step
	_locate(qx, qy, qz, n)
	var face: int = _lf
	var i0: int = int(_la)
	var j0: int = int(_lb)
	if i0 > n - 1:
		i0 = n - 1
	if j0 > n - 1:
		j0 = n - 1
	if i0 < 0:
		i0 = 0
	if j0 < 0:
		j0 = 0
	var u: float = _la - float(i0)
	var v: float = _lb - float(j0)
	if step == 1 and F.refine and cellRefined(F, face, i0, j0):
		_sampleRefined(F, face, i0, j0, u, v)
		if iced and WorldGlacier.at(F.P, F.ice, qx, qy, qz):
			F.ob = WorldPlanet.BIO_ICE_SHEET
			F.ofine = WorldClimate.F_ICE_SHEET
		return
	var a0: int = i0 * step
	var b0: int = j0 * step
	var a1: int = a0 + step
	var b1: int = b0 + step
	var k00: int = ensure(F, face, a0, b0)
	var k10: int = ensure(F, face, a1, b0)
	var k01: int = ensure(F, face, a0, b1)
	var k11: int = ensure(F, face, a1, b1)
	if u + v <= 1.0:
		F.oh = F.h[k00] + (F.h[k10] - F.h[k00]) * u + (F.h[k01] - F.h[k00]) * v
	else:
		F.oh = F.h[k11] + (F.h[k01] - F.h[k11]) * (1.0 - u) + (F.h[k10] - F.h[k11]) * (1.0 - v)
	if step == 1 and F.refine:
		F.oh += _edgeCorrections(F, face, i0, j0, u, v)
	var kn: int = (k00 if u < 0.5 else k10) if v < 0.5 else (k01 if u < 0.5 else k11)
	F.ob = F.b[kn]
	F.ofine = F.f[kn]
	if iced and WorldGlacier.at(F.P, F.ice, qx, qy, qz):
		F.ob = WorldPlanet.BIO_ICE_SHEET
		F.ofine = WorldClimate.F_ICE_SHEET


## Are there glaciers to paint on this field? Lays them the first time the planet's rivers are there (never makes the rivers: that reads the field). Off with the rivers or with major.ice.
static func _iced(F: Field) -> bool:
	if not WorldRivers.iceLive() or F.P.majors == null:
		return false
	if F.ice == null:
		F.ice = []   # the laying reads heights: unpainted while it does
		F.ice = WorldGlacier.lay(F.P, F.P.majors)
	return not F.ice.is_empty()


## A block of nodes for a renderer's tile: (n + 1)^2 nodes from (i0, j0) of a face, every `step` nodes (step 1 the canonical lattice, the bake's stride the bake). Returns {"h": float32 heights, "b": stored
## biomes, "f": fine biomes}, row j * (n + 1) + i. Nodes not read yet are read.
static func block(F: Field, face: int, i0: int, j0: int, n: int, step: int = 1) -> Dictionary:
	var hs := PackedFloat32Array()
	var bs := PackedByteArray()
	var fs := PackedByteArray()
	var m: int = (n + 1) * (n + 1)
	hs.resize(m)
	bs.resize(m)
	fs.resize(m)
	var k: int = 0
	var ice: Array = []   # the glaciers that reach this block
	if _iced(F):
		var mid: Array = dirOf(face, i0 + n * step / 2, j0 + n * step / 2, F.N)
		var reach: float = 0.0
		for c in [dirOf(face, i0, j0, F.N), dirOf(face, i0 + n * step, j0, F.N), dirOf(face, i0, j0 + n * step, F.N), dirOf(face, i0 + n * step, j0 + n * step, F.N)]:
			reach = maxf(reach, WorldGlacier._chord(mid, c, F.P.R))
		ice = WorldGlacier.near(F.ice, mid, 1.1 * reach, F.P.R)
	for j in range(n + 1):
		for i in range(n + 1):
			var idx: int = ensure(F, face, i0 + i * step, j0 + j * step)
			hs[k] = F.h[idx]
			if hs[k] < 0.0 and F.P.deepSea:
				var q: Array = dirOf(face, i0 + i * step, j0 + j * step, F.N)
				hs[k] = WorldDeep.bedOnField(F, q[0], q[1], q[2], F.h[idx])
			bs[k] = F.b[idx]
			fs[k] = F.f[idx]
			if not ice.is_empty():
				var d: Array = dirOf(face, i0 + i * step, j0 + j * step, F.N)
				if WorldGlacier.at(F.P, ice, d[0], d[1], d[2]):
					bs[k] = WorldPlanet.BIO_ICE_SHEET
					fs[k] = WorldClimate.F_ICE_SHEET
			k += 1
	return {"h": hs, "b": bs, "f": fs}


## ===================================================================== the bake
## The bake's nodes, in order: face, then j, then i, every stride-th node. Reads up to `units` of load (NODE_UNITS a node); true when the bake is whole and hashed. A whole-bake budget does it in one call.
## The nodes read ahead round a point (data field.json warm.radius, units; 0 is off): every canonical node within `radius` units of the unit direction (qx, qy, qz) is read now, so a view or a ring that later reads that ground finds them. A node is
## a pure function of the seed and the data (ensure reads it from the planet's own function, the same on any machine in any order), so which nodes are loaded never changes a result (research.md T6: a reader's level is fixed by the
## reader, never by what is loaded); this only moves the cost (about 41 microseconds a cold node, native) from the first frame that needs it to here. At 128 units a node a radius of 8,000 is about 7,000 nodes (0.3 s), 16,000 about 29,000
## (1.2 s); a node is 6 bytes. `budget` nodes are read a call (0 or less: all), and the return is true when the disc is done, so a loading screen can read it a slice at a time. `state` is the disc's progress (a Dictionary the caller keeps).
static func warmNear(F: Field, qx: float, qy: float, qz: float, radius: float, budget: int, state: Dictionary) -> bool:
	if radius <= 0.0:
		return true
	var step: float = float(SimConst.PLANET_NC) * SimConst.COL / 4.0 / float(F.N)   # a node's spacing in units: a face edge is a quarter of the planet round
	var n: int = int(ceil(radius / step))
	if not state.has("k"):
		_locate(qx, qy, qz, F.N)
		state["face"] = _lf
		state["ci"] = int(round(_la))
		state["cj"] = int(round(_lb))
		state["k"] = 0
	var side: int = 2 * n + 1
	var total: int = side * side
	var limit: int = state.k + budget if budget > 0 else total
	var r2: float = (radius / step) * (radius / step)
	while state.k < mini(limit, total):
		var q: int = state.k
		state["k"] = q + 1
		var di: int = q % side - n
		var dj: int = q / side - n
		if float(di * di + dj * dj) > r2:
			continue
		var d: Array = dirOf(int(state.face), int(state.ci) + di, int(state.cj) + dj, F.N)   # beyond a face's edge the cube's own lattice goes on: locate says which face and node it is
		_locate(d[0], d[1], d[2], F.N)
		ensure(F, _lf, clampi(int(round(_la)), 0, F.N), clampi(int(round(_lb)), 0, F.N))
	return state.k >= total


static func warmRadius() -> float:
	return float(data().get("warm", {}).get("radius", 0.0))


static func bakeStep(F: Field, units: int) -> bool:
	if F.bakeDone:
		return true
	var left: int = maxi(1, units / NODE_UNITS)
	if F.cstage > 0:   # a staged cache load (WorldFieldCache.load): a slice of its checks; if one fails the load is given up and the bake below runs as it always did
		if WorldFieldCache.advance(F):
			return false
	if F.pend:   # a cache hit: copy the nodes in and fold them into the bake hash, in bake order (the same hash _hashBake gives), eight times as many a slice as a bake computes
		var hit: int = mini(left * 8, F.bakeN - F.bakeK)
		for q in range(hit):
			var k2: int = F.bakeK + q
			var ix: int = bakeIdxOf(F, k2)
			F.h[ix] = F.pH[k2]
			F.b[ix] = F.pB[k2]
			F.f[ix] = F.pF[k2]
			F.hasher.num(F.h[ix])
			F.hasher.u(F.b[ix] | (F.f[ix] << 8))
		F.bakeK += hit
		if F.bakeK >= F.bakeN:
			F.bakeHash = F.hasher.hex()
			F.bakeDone = true
			F.fromCache = true
			F.pend = false
			F.pH = PackedFloat32Array()
			F.pB = PackedByteArray()
			F.pF = PackedByteArray()
			F.hasher = null
		return F.bakeDone
	var bs: int = F.N / F.stride + 1
	while left > 0 and F.bakeK < F.bakeN:
		var k: int = F.bakeK
		var face: int = k / (bs * bs)
		var r: int = k - face * bs * bs
		var j: int = r / bs
		var i: int = r - j * bs
		var ixb: int = ensure(F, face, i * F.stride, j * F.stride)
		if F.hasher == null:
			F.hasher = _newHasher(F)
		F.hasher.num(F.h[ixb])
		F.hasher.u(F.b[ixb] | (F.f[ixb] << 8))
		F.bakeK += 1
		left -= 1
	if F.bakeK >= F.bakeN:
		F.bakeHash = F.hasher.hex()
		F.hasher = null
		F.bakeDone = true
	return F.bakeDone


static func bakeUnits(F: Field) -> int:
	return F.bakeN * NODE_UNITS


## The hash of the bake's nodes (heights as their float32 values, biomes and fine biomes): what two builds must agree on before a match starts.
static func _hashBake(F: Field) -> String:
	var h := SimHash.Hasher.new()
	h.text("field/%d/%d/%d" % [F.seed, F.N, F.stride])
	var bs: int = F.N / F.stride + 1
	for face in range(6):
		for j in range(bs):
			for i in range(bs):
				var idx: int = face * F.side * F.side + j * F.stride * F.side + i * F.stride
				h.num(F.h[idx])
				h.u(F.b[idx] | (F.f[idx] << 8))
	return h.hex()


## The planet cell of the last sample (step 1), as one integer: the face and the point in it in quarters of a cell (32 units at 300 cells), so the same patch of ground has the same key whichever ring reads it.
## Trees and other keyed draws use it in place of a column's index, which belongs to the ring and not to the planet.
static func cellKey(F: Field) -> int:
	var sub: int = F.N * 4
	var ia: int = int(_la * 4.0)
	var ib: int = int(_lb * 4.0)
	if ia >= sub:
		ia = sub - 1
	if ib >= sub:
		ib = sub - 1
	return (_lf * sub + maxi(ia, 0)) * sub + maxi(ib, 0)


## ===================================================================== the contract (simulation.md section 11)
## Pure reads at a unit direction: the same bits in any order, in any process. A missing node is computed on the spot; what is loaded never picks the level.
static func height(P: WorldPlanet.Planet, x: float, y: float, z: float) -> float:
	var F: Field = of(P)
	sample(F, x, y, z)
	return F.oh


static func biome(P: WorldPlanet.Planet, x: float, y: float, z: float) -> int:
	var F: Field = of(P)
	sample(F, x, y, z)
	return F.ob


static func fine(P: WorldPlanet.Planet, x: float, y: float, z: float) -> int:
	var F: Field = of(P)
	sample(F, x, y, z)
	return F.ofine


## The 512 bake's reads, for the forecasts (the reader's rule: inside a planner everything reads these).
static func heightBake(P: WorldPlanet.Planet, x: float, y: float, z: float) -> float:
	var F: Field = of(P)
	sample(F, x, y, z, F.stride)
	return F.oh


## The fine biome (climate.json's list) by the bake's read.
static func fineBake(P: WorldPlanet.Planet, x: float, y: float, z: float) -> int:
	var F: Field = of(P)
	sample(F, x, y, z, F.stride)
	return F.ofine


static func biomeBake(P: WorldPlanet.Planet, x: float, y: float, z: float) -> int:
	var F: Field = of(P)
	sample(F, x, y, z, F.stride)
	return F.ob


## A canonical node's height and stored biome, by face, i, j (the lattice of dirOf at cells()).
static func nodeH(P: WorldPlanet.Planet, face: int, i: int, j: int) -> float:
	var F: Field = of(P)
	return F.h[ensure(F, face, i, j)]


## ===================================================================== the field's records (platforms; lakes and rivers after)
## The edits a place makes to the ground, as planet records Simulation applies after the field read (S.fieldRecs, constant for the match). A platform is the lift under a settlement: the ground inside the place
## is at least `floor` (WorldTerrain.SETTLE_FLOOR) where it is dry (at least WorldTerrain.TRIM_G, so it never fills the sea in), with a smooth blend across PLATFORM_BLEND columns each side of the place's edge. The
## record is {"k": "platform", "id", "px", "py", "pz", "r", "floor", "blend"}; r is the place's radius and blend a width in units. A kind not known here is skipped, so lakes and rivers join the list later.
static func recordsOf(P: WorldPlanet.Planet, ids: Array) -> Array:
	var out: Array = []
	for id in ids:
		out.append({"k": "platform", "id": int(id), "px": P.px[id], "py": P.py[id], "pz": P.pz[id], "r": P.rad[id], "floor": WorldTerrain.SETTLE_FLOOR, "blend": float(WorldTerrain.PLATFORM_BLEND) * SimConst.COL})
	return out


## The ground at a unit direction after the records: `h` is the field's height there (and the store's craters, if the caller added them first); a platform lifts it toward its floor, a river's channel cuts it to the bed.
## Pure in (S.fieldRecs, q, h). The records near a point come from WorldWaterRec's index.
static var lotTrimOff: bool = false   # tests only: lots that reach one point share it by their plain weights (field_lot_check --negative-control)


static func applyRecords(S, qx: float, qy: float, qz: float, h: float, planet = null) -> float:
	if S.fieldRecs.is_empty():
		return h
	var R: float = SimConst.PLANET_NC * SimConst.COL / (2.0 * SimMathx.PI)
	var out: float = h
	var P = planet   # given by a caller that has it (the lots, while the match is being planned and S.planetRing is not set yet), else the match's own planet
	var padW: float = 0.0    # the pads reaching the point: their weights and the weighted heights; applied together after the loop, so overlapping pads agree whatever the order
	var padWH: float = 0.0
	var lotN: int = 0       # how many lots reach the point, and their weights for the mean where more than one does (below)
	var lotS: float = 0.0
	var lotSH: float = 0.0
	var maj: Array = []      # the big rivers' readings: blended and applied after the loop, once for the point
	for rec in WorldWaterRec.near(S, qx, qy, qz):
		var kind: String = rec.k
		if kind == "platform":
			if out >= WorldTerrain.SETTLE_FLOOR or out < WorldTerrain.TRIM_G:
				continue
			var dx: float = (qx - rec.px) * R
			var dy: float = (qy - rec.py) * R
			var dz: float = (qz - rec.pz) * R
			var d: float = sqrt(dx * dx + dy * dy + dz * dz)
			var b: float = rec.blend
			if d >= rec.r + b:
				continue
			var w: float = clampf((rec.r + b - d) / (2.0 * b), 0.0, 1.0)
			w = w * w * (3.0 - 2.0 * w)
			out += (rec.floor - out) * w if out < rec.floor else 0.0
		elif kind == "pad":
			var pdx: float = (qx - rec.c[0]) * R
			var pdy: float = (qy - rec.c[1]) * R
			var pdz: float = (qz - rec.c[2]) * R
			var pd: float = sqrt(pdx * pdx + pdy * pdy + pdz * pdz)
			var pr: float = rec.r
			if pd < pr + rec.blend:
				var pw: float = 1.0 if pd <= pr else clampf((pr + rec.blend - pd) / rec.blend, 0.0, 1.0)
				pw = pw * pw * (3.0 - 2.0 * pw)
				padW += pw
				padWH += pw * float(rec.h)
		elif kind == "lot":
			var lx: float = (qx - rec.c[0]) * R
			var ly: float = (qy - rec.c[1]) * R
			var lz: float = (qz - rec.c[2]) * R
			var lr: float = (float(rec.r) + float(rec.blend) + float(rec.get("bs", rec.blend))) * 1.3 + 400.0   # the lot's reach (its half diagonal and its blends, and what the sphere's curve adds): off it the tests below, along and across the street, say nothing of the distance off the street's plane, and a big lot answered in a tube through the planet
			if lx * lx + ly * ly + lz * lz > lr * lr:
				continue
			var lat: float = lx * rec.t[0] + ly * rec.t[1] + lz * rec.t[2]   # along the street from the lot's centre
			var la: float = absf(lat) - rec.hl
			var lac: float = lx * rec.s[0] + ly * rec.s[1] + lz * rec.s[2]   # across the street from the lot's centre
			var lb: float = absf(lac) - rec.hd
			var bt: float = rec.blend
			var bs: float = float(rec.get("bs", bt))   # the blend across the street (a bank beside the street is longer than the ramp at a lot's end)
			var ld: float = sqrt(maxf(la, 0.0) * maxf(la, 0.0) / (bt * bt) + maxf(lb, 0.0) * maxf(lb, 0.0) / (bs * bs))
			if ld < 1.0:
				var lw: float = 1.0 if ld <= 0.0 else 1.0 - ld
				lw = lw * lw * (3.0 - 2.0 * lw)
				var lh: float = float(rec.h) + float(rec.get("gt", 0.0)) * clampf(lat, -rec.hl, rec.hl) + float(rec.get("gs", 0.0)) * clampf(lac, -rec.hd, rec.hd)   # the flat climbs with the street, and leans across it by at most lots.gradeAcross, to the lot's edges
				padW += lw
				padWH += lw * lh
				var ls: float = lw / (1.0001 - lw * lw * lw * lw)   # a flat (1) weighs ten thousand, a bank about what it did
				lotN += 1
				lotS += ls
				lotSH += ls * lh
		elif kind == "river":
			if rec.has("maj"):
				var hit: Array = WorldWaterRec.majorAt(rec, qx, qy, qz)
				if not hit.is_empty():
					maj.append(hit)
				continue
			if P == null:
				P = WorldPlanet.make(int(S.planetRing.seed))
			var bl: Array = WorldWaterRec.riverBed(P, rec, qx, qy, qz)
			if not bl.is_empty() and float(bl[0]) < out:
				out = float(bl[0])
		elif kind == "lake" and (rec.has("dug") or bool(rec.get("tight", false))):   # GW2: the lake's bowl (plans.lakeDig) is cut, and a spill lake's creased shore cells filled (GB-011), before the pads and the water read the ground
			if P == null:
				P = WorldPlanet.make(int(S.planetRing.seed))
			if rec.has("dug"):
				out = WorldWaterRec.dugGround(of(P), rec, qx, qy, qz, out)
			if bool(rec.get("tight", false)):
				if WorldWaterRec.shoreCell(of(P), rec, qx, qy, qz):
					out += WorldWaterRec.shoreFill(of(P), rec, qx, qy, qz, height(P, qx, qy, qz))
				else:
					out += 0.0   # what shoreFill gives off the lake's cells, whatever the ground: the planet's height there (the dearest read of the pass) is only read on one
	if padW > 0.0:   # the pads: toward their weighted mean height, by the smaller of one and the total weight (one pad: its height inside its footprint exactly; two overlapping: their weighted mean, smooth, whatever the order)
		# Rows' lots are trimmed against their own row's neighbours only (_blends), so another row's or town's bank can reach into a footprint. Where more than one lot reaches a point, a flat outranks a bank: a building keeps its own
		# ground. Two flats on one spot still share it evenly. One lot alone reads as before, to the bit.
		var to: float = lotSH / lotS if lotN > 1 and lotS > 0.0 and not lotTrimOff else padWH / padW
		out += (to - out) * minf(1.0, padW)
	if not maj.is_empty():
		out = WorldWaterRec.majorShape(out, WorldWaterRec.majorBlend(maj))
	return out


## The water the records hold at a unit direction whose ground (after applyRecords) is `h`: the deepest of the lakes and rivers there, in units; 0 for none. The sea is not a record: it is derived from the ground.
static func recordWater(S, qx: float, qy: float, qz: float, h: float, planet = null, holes: bool = true) -> float:
	var flood: float = 0.0 if not holes else WorldFill.floodDepth(S, qx, qy, qz, h)   # the water the holes the fight dug hold (B1; 0 with water.json flood off)
	if S.fieldRecs.is_empty():
		return flood
	var best: float = 0.0
	var lakeBest: float = 0.0
	var lakeLevel: float = 1.0e30
	var P = planet
	var maj: Array = []      # the big rivers' readings: one level for the point, as for its ground
	for rec in WorldWaterRec.near(S, qx, qy, qz):
		var kind: String = rec.k
		if kind == "lake":
			if P == null:
				P = WorldPlanet.make(int(S.planetRing.seed))
			var ld: float = WorldWaterRec.lakeDepth(of(P), rec, qx, qy, qz, h)   # where two lakes both reach a point the lower one holds it (the higher is the one its flood was stopped by)
			if ld > 0.0 and float(rec.level) < lakeLevel:
				lakeLevel = float(rec.level)
				lakeBest = ld
		elif kind == "river":
			if rec.has("maj"):
				var hit: Array = WorldWaterRec.majorAt(rec, qx, qy, qz)
				if not hit.is_empty():
					maj.append(hit)
				continue
			if P == null:
				P = WorldPlanet.make(int(S.planetRing.seed))
			var bl: Array = WorldWaterRec.riverBed(P, rec, qx, qy, qz)
			if not bl.is_empty():
				best = maxf(best, float(bl[1]) - h)
	if not maj.is_empty():   # in a big river's channel the river runs into whatever the fight dug there, at once: its own surface down to the ground, however deep (docs/world/river-holes.md). The planet's own water
		var one: Array = WorldWaterRec.majorBlend(maj)   # alone (holes false) is never deeper than the channel.
		if float(one[0]) < 0.0:
			var top: float = float(one[2]) - h
			best = maxf(best, top if holes and WorldStore.riverSteps else minf(top, float(one[3]) + 1.0))
	return maxf(maxf(best, lakeBest), flood)


## The bake hash's hasher at its start (the text _hashBake begins with): the bake folds each node in as it comes, in bake order, so the hash is ready the moment the last node is, with no call of its own.
static func _newHasher(F: Field):
	var h := SimHash.Hasher.new()
	h.text("field/%d/%d/%d" % [F.seed, F.N, F.stride])
	return h


## A node read FRESH from the planet's function: [height (as a column stores it, float32), stored biome, fine biome]. It never looks at the nodes held, the bake, the pool or the cache, so a match key that samples
## some nodes through it stays an independent check of every cached piece (Simulation's SimField.keyHash).
static func nodeFresh(P: WorldPlanet.Planet, face: int, i: int, j: int) -> Array:
	var F: Field = of(P)
	_read(F, dirOf(face, i, j, F.N))
	return [float(PackedFloat32Array([_vh])[0]), _vb, _vf]


## ===================================================================== pads: a building's ground
## A building stands on a flat pad at one height, whatever the terrain beside it: the ground at its own planet point (the field, with the platform under the place), flat across its footprint and blended into the
## field over `blend` units. The pad is a planet record, so the sim (groundY through the frame), the tiles and the building's base all read the same height at any bearing; the buried and floating buildings
## of a plan whose base was the line's ground, not its own, are gone. {"k": "pad", "c": [x, y, z], "r": footprint radius, "blend": width, "h": the height}. Applied after the platforms (plan order).
static func padRecords(P: WorldPlanet.Planet, S, buildings: Array, dirs: Array) -> Array:
	var out: Array = []
	for i in range(mini(buildings.size(), dirs.size())):
		var b = buildings[i]
		var q: Array = dirs[i]
		var h0: float = height(P, q[0], q[1], q[2])
		var h: float = applyRecords(S, q[0], q[1], q[2], h0)   # the platform (and anything planned before) under it
		var r: float = 0.5 * sqrt(float(b.w) * float(b.w) + float(b.d) * float(b.d))
		out.append({"k": "pad", "id": i, "c": q, "r": r, "blend": maxf(40.0, 0.35 * r), "h": h})
	# the blend of a pad may not reach into a neighbour's footprint: half the gap to the nearest other pad's edge (so two pads meet in the gap between their buildings and each footprint is flat), at least 2 units, at most 0.35 of the radius over 40
	var R: float = P.R
	for i in range(out.size()):
		var a: Dictionary = out[i]
		var gap: float = 1.0e9
		for j in range(out.size()):
			if j == i:
				continue
			var b: Dictionary = out[j]
			var dx: float = (a.c[0] - b.c[0]) * R
			if absf(dx) > 3000.0:
				continue
			var dy: float = (a.c[1] - b.c[1]) * R
			var dz: float = (a.c[2] - b.c[2]) * R
			gap = minf(gap, sqrt(dx * dx + dy * dy + dz * dz) - float(a.r) - float(b.r))
		a["blend"] = clampf(0.5 * gap, 2.0, maxf(40.0, 0.35 * float(a.r)))
	return out


## The canonical index of the k-th bake node (face, then j, then i).
static func bakeIdxOf(F: Field, k: int) -> int:
	var bs: int = F.N / F.stride + 1
	var face: int = k / (bs * bs)
	var r: int = k - face * bs * bs
	var j: int = r / bs
	return face * F.side * F.side + j * F.stride * F.side + (r - j * bs) * F.stride


## ===================================================================== lots: one flat per street block (Art, docs/art/tile-ground-look.md; the EP's order of 2026-11-01)
## Buildings of one row of one place that stand within `lots.gap` units of each other (no avenue between them) share a LOT: one flat at one height, its edge the footprints plus `lots.sidewalk`, an oriented box along
## the ring's tangent where the lot was laid. A town on a pad each reads as toy blocks; a block on a lot reads as a block. The height is the mean of the ground at the members' own laid points (the field with the
## platform); a building's base is the ground read at its centre through applyRecords, so every building of a lot stands at the lot's height. A building that stands alone is a lone lot (`lone`): its ground is
## flat all the same (no building is buried), but Rendering draws no pad look for it, only a contact shadow. Lots reach beyond their edge by `blend`, at most half the gap to the nearest other lot, so a blend
## never reaches into a neighbour's footprint. {"k": "lot", "id", "c", "t", "s", "hl", "hd", "r", "blend", "h", "n", "lone"}; applied with the pads, by weighted mean.
static func lotRecords(P: WorldPlanet.Planet, S, buildings: Array, dirs: Array, circ: Dictionary) -> Array:
	return LotJob.new(P, S, buildings, dirs, circ).finish()


## `lotRecords` in steps (the stepped match start, docs/world/stepped-world.md): the runs are found first (the same grouping, order and splits as the whole function), then a lot a step (`_lot` reads the ground at each of its
## buildings), then the blends. A lot's id is its index in `out`, as ever, so the records are the same.
class LotJob extends RefCounted:
	var P: WorldPlanet.Planet
	var S
	var buildings: Array
	var dirs: Array
	var circ: Dictionary
	var cfg: Dictionary
	var side: float
	var runs: Array = []
	var out: Array = []
	var k: int = 0
	var done: bool = false

	func _init(P_: WorldPlanet.Planet, S_, buildings_: Array, dirs_: Array, circ_: Dictionary) -> void:
		P = P_
		S = S_
		buildings = buildings_
		dirs = dirs_
		circ = circ_
		cfg = WorldField.data().get("lots", {})
		side = float(cfg.get("sidewalk", 15.0))
		var gap_max: float = float(cfg.get("gap", 60.0))
		var groups: Dictionary = {}
		for i in range(mini(buildings.size(), dirs.size())):
			var b = buildings[i]
			var key: String = "%08d/%d" % [int(b.place), int(b.row)]
			if not groups.has(key):
				groups[key] = []
			groups[key].append(i)
		var keys: Array = groups.keys()
		keys.sort()
		for key in keys:
			var idxs: Array = groups[key]
			idxs.sort_custom(func(a, c): return float(buildings[a].x) < float(buildings[c].x) or (float(buildings[a].x) == float(buildings[c].x) and a < c))
			var run: Array = []
			var right: float = -1.0e30
			for ii in idxs:
				var bb = buildings[ii]
				var left: float = float(bb.x) - float(bb.w) * 0.5
				if not run.is_empty() and left - right > gap_max:
					runs.append(run)
					run = []
					right = -1.0e30
				run.append(ii)
				right = maxf(right, float(bb.x) + float(bb.w) * 0.5)
			if not run.is_empty():
				runs.append(run)

	## A lot, or (after the last) the blends. True when the records are whole.
	func step() -> bool:
		if done:
			return true
		if k < runs.size():
			out.append(WorldField._lot(P, S, buildings, dirs, circ, runs[k], side, out.size()))
			k += 1
			return false
		WorldField._blends(out, P.R, cfg)
		done = true
		return true

	func finish() -> Array:
		while not step():
			pass
		return out


## A lot's blends: along the street, half the gap to the nearest lot that lies beyond its end (the ramp down an avenue), at most `blendMax`; across it, half the gap to the nearest lot beside it, at most `blendSide`
## (a bank beside a street, longer than a ramp because nothing stands there). A neighbour is beyond the end when the line to it runs more along the street than across.
static func _blends(out: Array, R: float, cfg: Dictionary) -> void:
	var bmax: float = float(cfg.get("blendMax", 180.0))
	var smax: float = float(cfg.get("blendSide", bmax))
	for i in range(out.size()):
		var a: Dictionary = out[i]
		var best_t: float = 1.0e9
		var best_s: float = 1.0e9
		for j in range(out.size()):
			if j == i:
				continue
			var o: Dictionary = out[j]
			var dx: float = (o.c[0] - a.c[0]) * R
			if absf(dx) > 4000.0:
				continue
			var dy: float = (o.c[1] - a.c[1]) * R
			var dz: float = (o.c[2] - a.c[2]) * R
			var dist: float = sqrt(dx * dx + dy * dy + dz * dz)
			if dist < 1.0e-6:
				continue
			var ux: float = dx / dist
			var uy: float = dy / dist
			var uz: float = dz / dist
			var ut: float = absf(ux * a.t[0] + uy * a.t[1] + uz * a.t[2])
			var us: float = absf(ux * a.s[0] + uy * a.s[1] + uz * a.s[2])
			var sa: float = ut * float(a.hl) + us * float(a.hd)
			var so: float = absf(ux * o.t[0] + uy * o.t[1] + uz * o.t[2]) * float(o.hl) + absf(ux * o.s[0] + uy * o.s[1] + uz * o.s[2]) * float(o.hd)
			var gap: float = dist - sa - so
			if ut >= us:
				best_t = minf(best_t, gap)
			else:
				best_s = minf(best_s, gap)
		a["blend"] = clampf(0.5 * best_t, 2.0, bmax)
		a["bs"] = clampf(0.5 * best_s, 2.0, smax)


## The lot's lean across the street: the ground at its two sides (centre plus or minus `hd` along `s`) gives the slope across it, clamped to `grade` (lots.gradeAcross; 0 keeps it level across).
static func _cross(P: WorldPlanet.Planet, S, c: Array, s: Array, hd: float, grade: float) -> float:
	if grade <= 0.0:
		return 0.0
	var R: float = P.R
	var gp: float = 0.0
	var gm: float = 0.0
	for sg in [1.0, -1.0]:
		var x: float = c[0] + s[0] * hd * sg / R
		var y: float = c[1] + s[1] * hd * sg / R
		var z: float = c[2] + s[2] * hd * sg / R
		var n: float = 1.0 / sqrt(x * x + y * y + z * z)
		var g: float = applyRecords(S, x * n, y * n, z * n, height(P, x * n, y * n, z * n), P)
		if sg > 0.0:
			gp = g
		else:
			gm = g
	return clampf((gp - gm) / (2.0 * hd), -grade, grade)


## The lot's tilt along the street: the least-squares slope of its members' ground against their place along the street, `along`, and `ground`, clamped to `lots.grade`; and the height at the lot's middle that
## keeps the plane through the members' mean. Returns [h at the lot's centre (along 0), slope].
static func _plane(along: Array, ground: Array, mid: float, grade: float) -> Array:
	var n: int = along.size()
	var sa: float = 0.0
	var sg: float = 0.0
	var saa: float = 0.0
	var sag: float = 0.0
	for k in range(n):
		sa += float(along[k])
		sg += float(ground[k])
		saa += float(along[k]) * float(along[k])
		sag += float(along[k]) * float(ground[k])
	var den: float = float(n) * saa - sa * sa
	var slope: float = 0.0
	if n > 1 and den > 1.0:
		slope = clampf((float(n) * sag - sa * sg) / den, -grade, grade)
	return [sg / float(n) - slope * (sa / float(n) - mid), slope]


const DRY_LOT: float = 2.0   # the least a lot's flat stands over the sea under any of its buildings
static func _lot(P: WorldPlanet.Planet, S, buildings: Array, dirs: Array, circ: Dictionary, run: Array, side: float, id: int) -> Dictionary:
	var xl: float = 1.0e30
	var xr: float = -1.0e30
	var zsum: float = 0.0
	var dmax: float = 0.0
	var along: Array = []
	var ground: Array = []
	for m in run:
		var b = buildings[m]
		xl = minf(xl, float(b.x) - float(b.w) * 0.5)
		xr = maxf(xr, float(b.x) + float(b.w) * 0.5)
		zsum += float(b.z)
		dmax = maxf(dmax, float(b.d))
		var q: Array = dirs[m]
		along.append(float(b.x))
		ground.append(applyRecords(S, q[0], q[1], q[2], height(P, q[0], q[1], q[2]), P))
	var xc: float = 0.5 * (xl + xr)
	var pl: Array = _plane(along, ground, xc, float(data().get("lots", {}).get("grade", 0.0)))
	var c: Array = WorldPlan.pointAtX(P, circ, xc, zsum / float(run.size()))
	var t: Array = WorldPlan.ringTangent(circ, c)
	var s: Array = WorldPlanet._unit(WorldPlanet._cross(c, t))
	var hl: float = 0.5 * (xr - xl) + side
	var hd: float = 0.5 * dmax + side
	var gs: float = _cross(P, S, c, s, hd, float(data().get("lots", {}).get("gradeAcross", 0.0)))
	if not WorldPlan.wetAsBefore:   # a lot is a tilted flat: fitted to dry ground it can still dip under the sea at an end, and stand its buildings in the water (Orb, 2026-12-19): raised by what its lowest footprint lacks
		var low: float = 1.0e30
		for m in run:
			var bm = buildings[m]
			var across: float = minf(absf(float(bm.z) - zsum / float(run.size())) + 0.5 * float(bm.d), hd)
			for e in [-0.5, 0.5]:
				low = minf(low, float(pl[0]) + float(pl[1]) * clampf(float(bm.x) + e * float(bm.w) - xc, -hl, hl) - absf(gs) * across)
		if low < DRY_LOT:
			pl[0] = float(pl[0]) + DRY_LOT - low
	return {"k": "lot", "id": id, "c": c, "t": t, "s": s, "hl": hl, "hd": hd, "r": sqrt(hl * hl + hd * hd), "blend": 20.0, "bs": 20.0, "h": pl[0], "gt": pl[1], "gs": gs, "n": run.size(), "lone": run.size() == 1}
