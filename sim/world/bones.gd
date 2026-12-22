class_name WorldBones
extends RefCounted
## The bones of the planet (World; docs/world/planet-with-bones.md section 1; data/biomes/bones.json): one pure, seeded function of a planet point that says what lies there, from the top: snow, ice, the
## skin, the loose layer, bedrock in beds, with the water table and how steep each holds. Nothing reads it while the data's `enabled` is false.
##
## The rules that make it the same on every PC and at every read (docs/architecture/broken-ground-contract.md section 6):
##  * a column is worked out at a NODE of the ground's lattice (WorldField's, 128 units), never at the asking point, so who asks first changes nothing;
##  * the column at any point is made from the four nodes round it: depths, warp, wet and the slopes that hold are blended, materials and the bed sequence come from the nearest node;
##  * it is a gen 3 planet's, read with the planet's own generation and dials in force;
##  * the cache is the planet object's, outside the sim state. Dropping it changes nothing but time.
## A read under other dials than the planet was made with, or at less than full detail, answers false rather than a wrong column.
## One thread at a time for a process: the field, the climate read and the noise underneath use shared scratch. A worker may read bones only while nothing else reads a planet.
## float64 throughout, the planet's own lattice noise and SimDetMath; no Vector3 and no draw from a match's RNG.

const PATH := "res://data/biomes/bones.json"
const SCHEMA := "biomes.bones/1"

const AIR := 0
const WATER := 1
const SNOW := 13
const ICE := 14
const FROZEN := 15
const GRANITE := 20
const BASALT := 21
const SCHIST := 22
const SANDSTONE := 17
const LIMESTONE := 18
const SHALE := 19

const CACHE_COLUMNS: int = 4096
const S_SURF := 0
const S_SNOW := 1
const S_ICE := 2
const S_SKIN_D := 3
const S_LOOSE_D := 4
const S_WARP := 5
const S_WET := 6
const S_TABLE := 7
const S_FROST := 8
const S_TEMP := 9
const S_MOIST := 10
const S_REPOSE := 11
const S_REPOSE_ROCK := 12
const BLENDED := 13   # the numbers before this one are blended between nodes; the ones from it on are the nearest node's
const S_SKIN := 13
const S_LOOSE := 14
const S_ROCK := 15
const S_SEQ := 16
const S_FINE := 17
const S_JOINT := 18
const STRIDE := 19

## Keys added to the planet's seed for the bones' own noises.
const K_LOOSE := 0x5B0E1
const K_SED := 0x5B0E2
const K_WARP := 0x5B0E3
const K_WOB := 0x5B0E4

static var _d: Dictionary = {}
static var _loaded: bool = false
static var _errors: Array = []
static var _hash: String = ""
static var _layers: Array = []    # by fine biome (WorldClimate.F_*): [skin, skinDepth, loose, looseDepth, wet]
static var _repose := PackedFloat64Array()   # by material id
static var _seqs: Array = []      # by sequence: {rock: id, mean, total, mat: PackedInt32Array, top: PackedFloat64Array (running), hard, rust: PackedByteArray}


class Column extends RefCounted:
	var surf: float = 0.0        # the ground as generated
	var snow: float = 0.0
	var ice: float = 0.0
	var skin: int = 0
	var skinDepth: float = 0.0
	var loose: int = 0
	var looseDepth: float = 0.0
	var rock: int = 0
	var rockTop: float = 0.0     # the elevation where bedrock starts
	var seq: int = 0
	var bed: float = 0.0         # mean bed thickness
	var warp: float = 0.0
	var wet: float = 0.0
	var tableY: float = 0.0
	var frost: float = 0.0
	var temp: float = 0.0
	var moist: float = 0.0
	var repose: float = 0.0
	var reposeRock: float = 0.0
	var fine: int = 0            # the fine biome of the nearest node (WorldClimate.F_*)
	var jointDir: float = 0.0    # which way the rock's main cracks run: a bearing from north, 0 up to pi, one for each plate and rock
	var iceUnder: float = 0.0    # the depth of water under floating ice; 0 where nothing floats


class Bed extends RefCounted:
	var mat: int = 0
	var top: float = 0.0
	var bottom: float = 0.0
	var hard: bool = false
	var rust: bool = false       # the one strongly coloured bed of its sequence
	var tone: int = 0            # for the picture: -1 shade, 0 base, 1 lit; never the same as a neighbour


## The planet's cached node columns (Planet.bones): a ring of CACHE_COLUMNS, the oldest written over first.
class Cache extends RefCounted:
	var slot: Dictionary = {}    # node index -> slot
	var key := PackedInt32Array()
	var v := PackedFloat64Array()
	var next: int = 0
	var fresh: int = 0           # node columns worked out (a counter for the check)

	func _init() -> void:
		key.resize(CACHE_COLUMNS)
		key.fill(-1)
		v.resize(CACHE_COLUMNS * STRIDE)


# ===================================================================== data
static func data() -> Dictionary:
	if not _loaded:
		_load()
	return _d


static func dataErrors() -> Array:
	if not _loaded:
		_load()
	return _errors


static func enabled() -> bool:
	return data().get("enabled", false) == true


## "" while the switch is off: the bones join no hash until something reads them.
static func dataHash() -> String:
	return _hash if enabled() else ""


static func _load() -> void:
	_loaded = true
	_errors = []
	_d = {}
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		_errors.append("bones.json: cannot open " + PATH)
		return
	var text: String = f.get_as_text()
	var j = JSON.parse_string(text)
	if not (j is Dictionary) or j.get("schema", "") != SCHEMA:
		_errors.append("bones.json: not a %s object" % SCHEMA)
		return
	var ids: Dictionary = {}
	_repose = PackedFloat64Array()
	for m in j.materials:
		if int(m.id) != _repose.size():
			_errors.append("bones.json: materials are listed by id, from 0")
			return
		ids[m.name] = int(m.id)
		_repose.append(float(m.repose))
		if not WorldGround.LOOKS.has(m.look):
			_errors.append("bones.json: %s has a look WorldGround does not know (%s)" % [m.name, m.look])
	_layers = []
	for f2 in WorldClimate.data().fine:   # by id
		var name: String = f2.name
		if not j.layers.has(name):
			_errors.append("bones.json: no layers for the fine biome " + String(name))
			return
		var l: Dictionary = j.layers[name]
		if not (ids.has(l.skin) and ids.has(l.loose)):
			_errors.append("bones.json: %s names a material that is not listed" % name)
			return
		_layers.append([ids[l.skin], float(l.skinDepth), ids[l.loose], float(l.looseDepth), float(l.wet)])
	_seqs = []
	var scale: float = float(j.beds.thickness) / 60.0   # one number sets how thick a bed ordinarily is
	for q in j.beds.sequences:
		var mat := PackedInt32Array()
		var top := PackedFloat64Array()
		var hard := PackedByteArray()
		var rust := PackedByteArray()
		var tone := PackedInt32Array()
		var at: float = 0.0
		var rusts: int = 0
		for b in q.beds:
			if not ids.has(b[0]):
				_errors.append("bones.json: the %s sequence names a material that is not listed" % q.name)
				return
			at += float(b[1]) * scale
			mat.append(ids[b[0]])
			top.append(at)
			hard.append(1 if int(b[2]) != 0 else 0)
			rust.append(1 if int(b[3]) != 0 else 0)
			tone.append(int(b[4]))
			rusts += int(b[3])
		if at < 600.0 * scale or rusts != 1 or not ids.has(q.name):
			_errors.append("bones.json: the %s sequence needs a material's name, 600 units or more and exactly one rust bed" % q.name)
			return
		var n: int = mat.size()
		var hards: int = 0
		for i in range(n):   # the sequence repeats, so its last bed meets its first
			hards += hard[i]
			if (hard[i] == 0 and hard[(i + 1) % n] == 0) or tone[i] == tone[(i + 1) % n]:
				_errors.append("bones.json: the %s sequence has two soft beds together, or two neighbours of one tone, at bed %d" % [q.name, i])
				return
		if hards * 10 < n * 7 or hards * 10 > n * 9:
			_errors.append("bones.json: about four in five beds of the %s sequence are hard, not %d of %d" % [q.name, hards, n])
			return
		_seqs.append({"rock": ids[q.name], "mean": at / float(mat.size()), "total": at, "mat": mat, "top": top, "hard": hard, "rust": rust, "tone": tone})
	for need in [GRANITE, SCHIST, BASALT, SANDSTONE, LIMESTONE, SHALE]:
		if _seqOf(need) < 0:
			_errors.append("bones.json: no bed sequence for material %d" % need)
			return
	_d = j
	_hash = str(text.hash())


static func _seqOf(rock: int) -> int:
	for i in range(_seqs.size()):
		if int(_seqs[i].rock) == rock:
			return i
	return -1


# ===================================================================== the column
static func cacheOf(P: WorldPlanet.Planet) -> Cache:
	if P.bones == null:
		P.bones = Cache.new()
	return P.bones


## Whether a column read now would be the planet's own: gen 3, the data loaded, the dials it was made with in force, and the noise at full detail.
static func canRead(P: WorldPlanet.Planet) -> bool:
	return P.gen >= 3 and not data().is_empty() and P.dials == WorldDials.keyInt() and (P.nm.off if P.nm != null else WorldPlanet._octOff) == 0


## The column at a planet point (a unit vector, y north), as generated: no damage, nothing built. False where there is none (a planet older than gen 3, or data that did not load).
static func read(P: WorldPlanet.Planet, qx: float, qy: float, qz: float, out: Column) -> bool:
	if not canRead(P):
		return false
	var F: WorldField.Field = WorldField.of(P)
	var C: Cache = cacheOf(P)
	var at: PackedFloat64Array = _locate(qx, qy, qz, F.N)
	var face: int = int(at[0])
	var i0: int = clampi(int(floor(at[1])), 0, F.N - 1)
	var j0: int = clampi(int(floor(at[2])), 0, F.N - 1)
	var u: float = clampf(at[1] - float(i0), 0.0, 1.0)
	var v: float = clampf(at[2] - float(j0), 0.0, 1.0)
	var near: int = (1 if u >= 0.5 else 0) + (2 if v >= 0.5 else 0)
	var sum := PackedFloat64Array()
	sum.resize(BLENDED)
	sum.fill(0.0)
	var hold := PackedFloat64Array()
	for c in range(4):
		var s: int = _node(P, F, C, face, i0 + (c & 1), j0 + (c >> 1)) * STRIDE
		var w: float = (u if (c & 1) == 1 else 1.0 - u) * (v if (c >> 1) == 1 else 1.0 - v)
		for k in range(BLENDED):
			sum[k] += w * C.v[s + k]
		if c == near:
			hold = C.v.slice(s + BLENDED, s + STRIDE)   # copied at once: a later node may be written over this slot
	_fill(out, sum, hold)
	return true


## The column of one lattice node, with no blend: what `read` gives at that node.
static func readNode(P: WorldPlanet.Planet, face: int, i: int, j: int, out: Column) -> bool:
	if not canRead(P):
		return false
	var F: WorldField.Field = WorldField.of(P)
	var C: Cache = cacheOf(P)
	var s: int = _node(P, F, C, face, i, j) * STRIDE
	_fill(out, C.v.slice(s, s + BLENDED), C.v.slice(s + BLENDED, s + STRIDE))
	return true


static func _fill(out: Column, sum: PackedFloat64Array, hold: PackedFloat64Array) -> void:
	out.surf = sum[S_SURF]
	out.snow = sum[S_SNOW]
	out.ice = sum[S_ICE]
	out.skinDepth = sum[S_SKIN_D]
	out.looseDepth = sum[S_LOOSE_D]
	out.warp = sum[S_WARP]
	out.wet = sum[S_WET]
	out.tableY = sum[S_TABLE]
	out.frost = sum[S_FROST]
	out.temp = sum[S_TEMP]
	out.moist = sum[S_MOIST]
	out.repose = sum[S_REPOSE]
	out.reposeRock = sum[S_REPOSE_ROCK]
	out.skin = int(hold[S_SKIN - BLENDED])
	out.loose = int(hold[S_LOOSE - BLENDED])
	out.rock = int(hold[S_ROCK - BLENDED])
	out.seq = int(hold[S_SEQ - BLENDED])
	out.fine = int(hold[S_FINE - BLENDED])
	out.jointDir = hold[S_JOINT - BLENDED]
	out.iceUnder = maxf(0.0, out.surf - out.snow - out.ice - float(data().water.floeFloor)) if out.fine == WorldClimate.F_SEA_ICE else 0.0
	out.bed = float(_seqs[out.seq].mean)
	out.rockTop = out.surf - out.snow - out.ice - out.skinDepth - out.looseDepth


## The face and the place on it (in cells, 0 to n) of a unit direction: WorldField's lattice, without its shared scratch.
static func _locate(qx: float, qy: float, qz: float, n: int) -> PackedFloat64Array:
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
	var fc: Array = WorldField.FACES[face]
	var nn: Array = fc[0]
	var e1: Array = fc[1]
	var e2: Array = fc[2]
	var w: float = nn[0] * qx + nn[1] * qy + nn[2] * qz
	var q: float = SimMathx.PI / 4.0
	var s: float = WorldPlanet.atanf((e1[0] * qx + e1[1] * qy + e1[2] * qz) / w) / q
	var t: float = WorldPlanet.atanf((e2[0] * qx + e2[1] * qy + e2[2] * qz) / w) / q
	return PackedFloat64Array([float(face), (s + 1.0) * 0.5 * float(n), (t + 1.0) * 0.5 * float(n)])


static func _ss(a: float) -> float:
	var x: float = clampf(a, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


static func _noise(P: WorldPlanet.Planet, d: Array, scale: float, oct: int, key: int) -> float:
	return WorldPlanet._fbm(P.nm, P.R, d[0], d[1], d[2], scale, oct, P.seed + key)


## The cache slot of node (face, i, j), worked out if it is not there.
static func _node(P: WorldPlanet.Planet, F: WorldField.Field, C: Cache, face: int, i: int, j: int) -> int:
	var idx: int = face * F.side * F.side + j * F.side + i
	var have = C.slot.get(idx)
	if have != null:
		return have
	var k: int = WorldField.ensure(F, face, i, j)
	var surf: float = F.h[k]
	var fine: int = F.f[k]
	var d: Array = WorldField.dirOf(face, i, j, F.N)
	var cl: Array = WorldClimate.climateAt(P, d[0], d[1], d[2], surf)
	var temp: float = cl[0]
	var moist: float = cl[1]
	var lay: Array = _layers[fine]
	var vary: Dictionary = _d.vary
	var cold: Dictionary = _d.cold
	var wat: Dictionary = _d.water
	var sea: bool = surf < 0.0
	var floe: bool = fine == WorldClimate.F_SEA_ICE
	var sheet: bool = fine == WorldClimate.F_ICE_SHEET

	# the soft layers: thinner the higher the ground, uneven everywhere
	var thin: float = 1.0 - _ss((surf - float(vary.thinFrom)) / float(vary.thinSpan))
	var looseD: float = lay[3] * thin * (1.0 + (_noise(P, d, float(vary.looseScale), 2, K_LOOSE) - 0.5) * 2.0 * float(vary.looseNoise))
	var skinD: float = lay[1] * thin
	var ice: float = 0.0
	if floe:
		ice = clampf(surf * 2.0, 40.0, float(wat.iceMax))
	elif sheet:
		ice = clampf(surf, 40.0, float(wat.iceMax))
		skinD = 0.0
		looseD = lay[3]
	var snow: float = 0.0
	if not sea and temp < float(cold.snowTemp):
		snow = minf(float(cold.snowMax), (float(cold.snowTemp) - temp) * float(cold.snowPerTemp) * (0.4 + 0.6 * moist))
	var frost: float = 0.0
	if not sea and ice == 0.0 and temp < float(cold.frostTemp):
		frost = minf(float(cold.frostMax), (float(cold.frostTemp) - temp) * float(cold.frostPerTemp))
	var wet: float = 1.0 if sea else clampf(moist * lay[4], 0.0, 1.0)
	var table: float = 0.0 if sea else maxf(0.0, surf - SimMathx.jlerp(float(wat.tableDeep), float(wat.tableShallow), wet))

	# the rock: from the plates and the height, never from the climate
	var st: PackedFloat64Array = WorldLand.strengthAt(P, d[0], d[1], d[2])
	var rock: int = _rockAt(P, d, surf, fine, st)
	var seq: int = _seqOf(rock)

	var rep: float = _repose[lay[2]] * (1.0 - float(wat.wetRepose) * wet * wet)
	if frost > 0.0:
		rep *= float(wat.frozenRepose)

	var s: int = C.next
	C.next = (s + 1) % CACHE_COLUMNS
	if C.key[s] >= 0:
		C.slot.erase(C.key[s])
	C.key[s] = idx
	C.slot[idx] = s
	C.fresh += 1
	var b: int = s * STRIDE
	C.v[b + S_SURF] = surf
	C.v[b + S_SNOW] = snow
	C.v[b + S_ICE] = ice
	C.v[b + S_SKIN_D] = skinD
	C.v[b + S_LOOSE_D] = looseD
	C.v[b + S_WARP] = (_noise(P, d, float(_d.beds.warpScale), 2, K_WARP) - 0.5) * 2.0 * float(_d.beds.warpAmp) + _fold(P, d, st[0])
	C.v[b + S_WET] = wet
	C.v[b + S_TABLE] = table
	C.v[b + S_FROST] = frost
	C.v[b + S_TEMP] = temp
	C.v[b + S_MOIST] = moist
	C.v[b + S_REPOSE] = clampf(rep, 0.3, 2.5)
	C.v[b + S_REPOSE_ROCK] = clampf(_repose[rock], 1.5, 8.0)
	C.v[b + S_SKIN] = float(lay[0])
	C.v[b + S_LOOSE] = float(lay[2])
	C.v[b + S_ROCK] = float(rock)
	C.v[b + S_SEQ] = float(seq)
	C.v[b + S_FINE] = float(fine)
	C.v[b + S_JOINT] = _jointAt(P, d, rock)
	return s


## The bedrock of a node. Climate never reaches it: height, the plate edges and the planet's own noise.
## Which way the rock's main cracks run: from the seed, the nearest plate and the rock alone, so blows side by side break along the same lines.
static func _jointAt(P: WorldPlanet.Planet, d: Array, rock: int) -> float:
	var at: int = 0
	if WorldLand.plateB():   # the plates that raised the ground, not the old set under them
		at = WorldPlateB.plateAt(P, d[0], d[1], d[2])
	else:
		var pl: WorldLand.Plates = WorldLand.platesOf(P)
		var best: float = -2.0
		for i in range(pl.n):
			var dot: float = d[0] * pl.cx[i] + d[1] * pl.cy[i] + d[2] * pl.cz[i]
			if dot > best:
				best = dot
				at = i
	var h: int = (P.seed * 73856093) ^ ((at + 1) * 19349663) ^ ((rock + 1) * 83492791)
	h = (h ^ (h >> 13)) & 0x7FFFFFFF
	h = (h * 1274126177) & 0x7FFFFFFF
	return float(h % 10000) * (SimMathx.PI / 10000.0)


## The bedrock of a node, from the history the ground has: the sea floor, volcanoes and rifts are basalt; a range's core is granite and its flanks schist, by the range's own strength (st[0]; st[1] the rift's);
## limestone lies where the old shoreline was, a shallow sea's floor, also where a range's flank has since lifted it; high ground elsewhere is granite; the rest sandstone or shale.
static func _rockAt(P: WorldPlanet.Planet, d: Array, surf: float, fine: int, st: PackedFloat64Array) -> int:
	var pv: Dictionary = _d.provinces
	if surf < float(pv.seaFloorBelow):
		return BASALT
	if WorldLand.plateB():
		if WorldPlateB.volcAt(P, d[0], d[1], d[2]) > WorldPlateB.K.volcanic:
			return BASALT
	elif fine == WorldClimate.F_VOLCANIC:
		return BASALT
	if st[1] > float(pv.riftFrom):
		return BASALT
	if st[0] > float(pv.coreFrom):
		return GRANITE
	var old: float = oldGround(P, d, surf)
	if old > float(pv.shoreLow) and old < float(pv.shoreHigh):
		return LIMESTONE
	if st[0] > float(pv.rangeFrom):
		return SCHIST
	if surf > float(pv.highAbove):
		return GRANITE
	return SANDSTONE if _noise(P, d, float(pv.sedScale), 1, K_SED) < float(pv.sedLow) else SHALE


## The ground before the mountains were raised, where it can be told: the stored continents' height (the old plates raise on top of it). With the new plates on, the ground itself.
static func oldGround(P: WorldPlanet.Planet, d: Array, surf: float) -> float:
	if WorldLand.plateB():
		return surf
	var c: Dictionary = P.c
	return ((WorldPlanet._fbm(P.nm, P.R, d[0], d[1], d[2], c.contScale, int(c.contOct), P.seed) - 0.5) * 2.0 + c.seaShift) * c.hMul


## The lift of the beds by folding, units: nothing below rangeFrom, the whole of foldAmp where the range is strong. Parallel folds foldLen apart across one direction of the planet's own (from its seed), their
## phase wandering a little. At the data's numbers a bed tilts 37 degrees or so at most.
static func _fold(P: WorldPlanet.Planet, d: Array, strength: float) -> float:
	var pv: Dictionary = _d.provinces
	var w: float = _ss((strength - float(pv.rangeFrom)) / maxf(1.0e-6, float(pv.coreFrom) - float(pv.rangeFrom)))
	if w <= 0.0:
		return 0.0
	var h: int = (P.seed * 73856093 + 19349663) & 0x7FFFFFFF
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7FFFFFFF
	var z: float = float(h % 2000) / 1000.0 - 1.0
	var a: float = float((h / 2000) % 6283) / 1000.0
	var q: float = sqrt(maxf(0.0, 1.0 - z * z))
	var across: float = (d[0] * q * SimDetMath.cos(a) + d[1] * z + d[2] * q * SimDetMath.sin(a)) * P.R
	var phase: float = across / float(_d.beds.foldLen) + 0.3 * _noise(P, d, 2.0 * float(_d.beds.foldLen), 1, K_WOB)
	return float(_d.beds.foldAmp) * w * SimDetMath.sin(phase * SimMathx.TAU)


# ===================================================================== what a column answers
## The material at elevation y under that point.
static func matAt(col: Column, y: float) -> int:
	if y > col.surf:
		return WATER if (col.surf < 0.0 and y <= 0.0) else AIR
	var d: float = col.surf - y
	if d < col.snow:
		return SNOW
	d -= col.snow
	if d < col.ice:
		return ICE
	d -= col.ice
	if col.fine == WorldClimate.F_SEA_ICE and y > float(data().water.floeFloor):
		return WATER
	if d < col.skinDepth:
		return col.skin
	d -= col.skinDepth
	if d < col.looseDepth:
		return FROZEN if col.surf - y < col.frost else col.loose
	return int(_seqs[col.seq].mat[_bedIndex(col, y)])


static func _bedIndex(col: Column, y: float) -> int:
	var q: Dictionary = _seqs[col.seq]
	var m: float = fposmod(y + col.warp, float(q.total))
	var top: PackedFloat64Array = q.top
	for i in range(top.size()):
		if m < top[i]:
			return i
	return top.size() - 1


## The bed at elevation y (whether or not anything soft lies over it): its material, its top and bottom there, hard or soft, rust or not.
static func bedAt(col: Column, y: float, out: Bed) -> void:
	var q: Dictionary = _seqs[col.seq]
	var i: int = _bedIndex(col, y)
	var total: float = q.total
	var turn: float = floor((y + col.warp) / total) * total - col.warp
	out.mat = q.mat[i]
	out.top = turn + q.top[i]
	out.bottom = turn + (q.top[i - 1] if i > 0 else 0.0)
	out.hard = q.hard[i] != 0
	out.rust = q.rust[i] != 0
	out.tone = q.tone[i]


## Every bed of rock between two elevations, top down, clipped to them and to the rock's top: what a crater breaks into ledges. Each row is [material, top, bottom, hard, rust, tone].
static func beds(col: Column, yHigh: float, yLow: float, out: Array) -> void:
	out.clear()
	var y: float = minf(yHigh, col.rockTop)
	var b := Bed.new()
	while y > yLow and out.size() < 256:
		bedAt(col, y - 0.001, b)
		out.append([b.mat, y, maxf(b.bottom, yLow), b.hard, b.rust, b.tone])
		y = b.bottom


## Does a slope of this rise over run let go: 0 no, 1 the soft layers, 2 the rock too.
static func letGo(col: Column, slope: float) -> int:
	var s: float = absf(slope)
	if s > col.reposeRock:
		return 2
	if col.skinDepth + col.looseDepth > 0.0 and s > col.repose:
		return 1
	return 0


## The points the simulation reads for a blow: the centre, then the rest round a circle of `radius` units, three numbers each. They are fixed by the point and the radius, so every PC reads the same ones,
## and there are always as many (data ring.columns): the cost of a blow does not grow with its crater.
static func ring(P: WorldPlanet.Planet, qx: float, qy: float, qz: float, radius: float) -> PackedFloat64Array:
	var n: int = int(data().ring.columns)
	var out := PackedFloat64Array([qx, qy, qz])
	var ax: float = 1.0 if absf(qy) > 0.9 else 0.0
	var ay: float = 1.0 - ax
	# e1 = a x q, made a unit; e2 = q x e1
	var e1x: float = ay * qz
	var e1y: float = -ax * qz
	var e1z: float = ax * qy - ay * qx
	var l: float = 1.0 / sqrt(e1x * e1x + e1y * e1y + e1z * e1z)
	e1x *= l
	e1y *= l
	e1z *= l
	var e2x: float = qy * e1z - qz * e1y
	var e2y: float = qz * e1x - qx * e1z
	var e2z: float = qx * e1y - qy * e1x
	var ang: float = radius / P.R
	var ca: float = SimDetMath.cos(ang)
	var sa: float = SimDetMath.sin(ang)
	for k in range(n - 1):
		var a: float = 2.0 * SimMathx.PI * float(k) / float(n - 1)
		var c: float = SimDetMath.cos(a) * sa
		var s: float = SimDetMath.sin(a) * sa
		var x: float = qx * ca + e1x * c + e2x * s
		var y: float = qy * ca + e1y * c + e2y * s
		var z: float = qz * ca + e1z * c + e2z * s
		var m: float = 1.0 / sqrt(x * x + y * y + z * z)
		out.append(x * m)
		out.append(y * m)
		out.append(z * m)
	return out
