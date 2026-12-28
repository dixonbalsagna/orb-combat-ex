class_name WorldStillLand
extends WorldStill.Land
## The planet's ground, as the still water's pass asks for it (WorldStill; docs/world/still-water.md): squares are the nodes of the field's own 32-unit lattice (six faces of cells() x 4), records are the store's indices.
## Everything read is the game's own: the field (WorldField), World's records on it (applyRecords, recordWater) and the fight's marks (WorldStore.heightDelta). Pure in the planet, the field's records and the store.
##
## A node on a face's edge belongs to two faces (three at a corner) and is always known by the lowest of them, so a hole across an edge of the cube fills like any other.

const LIP_OUT: float = 2.0     # a crater's rim ends this many radii out (WorldStore.REACH_R)

var S
var P: WorldPlanet.Planet
var F: WorldField.Field
var n4: int = 1200             # columns along a face's edge
var side: int = 1201           # nodes along it
var R: float = 0.0             # the planet's radius, units
var keepBase: bool = true      # hold what the planet alone says of a square (it never changes while the match's records stand)
var direct: bool = true        # read the field at the node itself, not through a point (the same height: still_check)
var base: Dictionary = {}      # key -> [ground, open water's level], sixteenths
var pf: int = 0                # split()'s answer: face, i, j
var pi: int = 0
var pj: int = 0
var dx: float = 0.0            # dirOf()'s answer
var dy: float = 0.0
var dz: float = 0.0

static var _tan: Dictionary = {}     # columns a face -> the lattice's tangents, made as asked
static var _across: Array = []       # face * 4 + q -> [other face, axis the shared edge is on, the side it is on (0 or 1), how j or i carries over (1 as it is, -1 turned round)]


func _init(state) -> void:
	S = state
	P = WorldPlanet.make(int(S.planetRing.seed))
	F = WorldField.of(P)
	n4 = F.N * 4
	side = n4 + 1
	R = SimConst.PLANET_NC * SimConst.COL / (2.0 * SimMathx.PI)
	maxS = 1
	while n4 % (maxS * 2) == 0 and maxS < 16:
		maxS *= 2
	if not _tan.has(n4):
		var t := PackedFloat64Array()
		t.resize(side)
		t.fill(NAN)
		_tan[n4] = t
	tans = _tan[n4]
	if _across.is_empty():
		_sew()


var tans := PackedFloat64Array()


## ===================================================================== the lattice
static func _dot(a: Array, b: Array) -> int:
	return int(a[0] * b[0] + a[1] * b[1] + a[2] * b[2])


## Which face lies over each edge of each face, and how a node on the edge is numbered there. All whole numbers, from WorldField.FACES.
static func _sew() -> void:
	for f in range(6):
		var fc: Array = WorldField.FACES[f]
		for q in range(4):
			var out: Array = fc[1 + (q >> 1)]
			var along: Array = fc[2 - (q >> 1)]
			if q & 1:
				out = [-out[0], -out[1], -out[2]]
			for o in range(6):
				var oc: Array = WorldField.FACES[o]
				if _dot(oc[0], out) != 1:
					continue
				var axis: int = 0 if _dot(oc[1], fc[0]) != 0 else 1        # the other face's axis that points at this face
				var at: int = 1 if _dot(oc[1 + axis], fc[0]) > 0 else 0
				_across.append([o, axis, at, _dot(oc[2 - axis], along)])


func split(key: int) -> void:
	pj = key % side
	var r: int = key / side
	pi = r % side
	pf = r / side


func _key(f: int, i: int, j: int) -> int:
	return (f * side + i) * side + j


## The node (i, j) of face f as it is numbered on the face over edge q: sets pf, pi, pj.
func _over(f: int, i: int, j: int, q: int) -> void:
	var a: Array = _across[f * 4 + q]
	var along: int = j if q < 2 else i
	if int(a[3]) < 0:
		along = n4 - along
	pf = a[0]
	var edge: int = n4 if int(a[2]) == 1 else 0
	if int(a[1]) == 0:
		pi = edge
		pj = along
	else:
		pi = along
		pj = edge


## The one key of node (i, j) of face f.
func join(f: int, i: int, j: int) -> int:
	var k: int = (f * side + i) * side + j
	if i > 0 and i < n4 and j > 0 and j < n4:
		return k
	if i == 0 or i == n4:
		_over(f, i, j, 0 if i == n4 else 1)
		k = mini(k, _key(pf, pi, pj))
	if j == 0 or j == n4:
		_over(f, i, j, 2 if j == n4 else 3)
		k = mini(k, _key(pf, pi, pj))
	return k


func nb(key: int, q: int, s: int) -> int:
	var j: int = key % side
	var r: int = key / side
	var i: int = r % side
	var f: int = r / side
	var i2: int = i + (s if q == 0 else (-s if q == 1 else 0))
	var j2: int = j + (s if q == 2 else (-s if q == 3 else 0))
	if i2 > 0 and i2 < n4 and j2 > 0 and j2 < n4:
		return (f * side + i2) * side + j2
	if i2 >= 0 and i2 <= n4 and j2 >= 0 and j2 <= n4:
		return join(f, i2, j2)
	if q >= 2 and (i == 0 or i == n4):
		return -1                     # a corner of the cube has three neighbours, not four
	_over(f, i, j, q)
	var a: Array = _across[f * 4 + q]
	var inward: int = -s if int(a[2]) == 1 else s
	return join(pf, pi + inward, pj) if int(a[1]) == 0 else join(pf, pi, pj + inward)


func corners(key: int, s: int) -> PackedInt32Array:
	split(key)
	var f: int = pf
	var x: int = pi % s
	var y: int = pj % s
	var i: int = pi - x
	var j: int = pj - y
	if x == 0 and y == 0:
		return PackedInt32Array([join(f, i, j)])
	var fx: int = s if 2 * x >= s else 0
	var fy: int = s if 2 * y >= s else 0
	var out := PackedInt32Array()
	var xFirst: bool = absi(2 * x - s) <= absi(2 * y - s)
	for n in range(4):
		var m: int = n if xFirst else [0, 2, 1, 3][n]
		var bx: int = s - fx if m & 1 else fx
		var by: int = s - fy if m & 2 else fy
		if (bx != 0 and x == 0) or (by != 0 and y == 0):
			continue
		out.append(join(f, i + bx, j + by))
	return out


## The square nearest a unit direction.
func keyOf(q: Array, s: int = 1) -> int:
	WorldField._locate(q[0], q[1], q[2], n4)
	var i: int = clampi(int(floor(WorldField._la / float(s) + 0.5)), 0, n4 / s) * s
	var j: int = clampi(int(floor(WorldField._lb / float(s) + 0.5)), 0, n4 / s) * s
	return join(WorldField._lf, i, j)


func _tanAt(i: int) -> float:
	var t: float = tans[i]
	if is_nan(t):
		t = WorldField._tanq(2 * i - n4, n4)
		tans[i] = t
	return t


## WorldField.dirOf at the node, with its tangents remembered: the same bits.
func dirOf(key: int) -> void:
	split(key)
	var fc: Array = WorldField.FACES[pf]
	var nn: Array = fc[0]
	var e1: Array = fc[1]
	var e2: Array = fc[2]
	var ts: float = _tanAt(pi)
	var tt: float = _tanAt(pj)
	var x: float = nn[0] + e1[0] * ts + e2[0] * tt
	var y: float = nn[1] + e1[1] * ts + e2[1] * tt
	var z: float = nn[2] + e1[2] * ts + e2[2] * tt
	var l: float = 1.0 / sqrt(x * x + y * y + z * z)
	dx = x * l
	dy = y * l
	dz = z * l


## ===================================================================== the ground
static func six(v: float) -> int:
	return int(floor(v * 16.0 + 0.5))


## The field's own height at node (f, i, j) of the 32-unit lattice, as WorldField.sample gives it at that point: the exact node where a cell that touches it is read at 32 units, else between the 128-unit nodes.
func fieldAt(f: int, i: int, j: int) -> float:
	var h: float = _nodesAt(f, i, j)
	if h < 0.0 and F.P.deepSea:   # the deep sea's bed is laid on the ground between the nodes, not on them (WorldField.sample does the same last)
		var q: Array = WorldField.dirOf(f, i, j, n4)
		h = WorldDeep.bedOnField(F, q[0], q[1], q[2], h)
	return h


## ... from the nodes alone, before the deep bed.
func _nodesAt(f: int, i: int, j: int) -> float:
	var ci: int = i / 4
	var cj: int = j / 4
	var x: int = i % 4
	var y: int = j % 4
	if x == 0 and y == 0:
		return F.h[WorldField.ensure(F, f, ci, cj)]
	if ci >= F.N:
		ci = F.N - 1
		x = 4
	if cj >= F.N:
		cj = F.N - 1
		y = 4
	if F.refine and (WorldField.cellRefined(F, f, ci, cj) or (x == 0 and ci > 0 and WorldField.cellRefined(F, f, ci - 1, cj)) or (y == 0 and cj > 0 and WorldField.cellRefined(F, f, ci, cj - 1))):
		WorldField._turnSubs(F)
		return F.sh[WorldField._subKey(F, f, i, j)]
	var h10: float = F.h[WorldField.ensure(F, f, ci + 1, cj)]
	var h01: float = F.h[WorldField.ensure(F, f, ci, cj + 1)]
	var u: float = float(x) * 0.25
	var v: float = float(y) * 0.25
	var h: float
	if x + y <= 4:
		var h00: float = F.h[WorldField.ensure(F, f, ci, cj)]
		h = h00 + (h10 - h00) * u + (h01 - h00) * v
	else:
		var h11: float = F.h[WorldField.ensure(F, f, ci + 1, cj + 1)]
		h = h11 + (h01 - h11) * (1.0 - u) + (h10 - h11) * (1.0 - v)
	if F.refine and x > 0 and x < 4 and y > 0 and y < 4:
		h += WorldField._edgeCorrections(F, f, ci, cj, u, v)
	return h


## What the planet alone says of the square whose direction is in dx, dy, dz: its ground and the level of the open water on it (NONE where dry). [ground in units, ground, level]
func planetAt() -> Array:
	var h: float
	if direct:
		h = fieldAt(pf, pi, pj)
	else:
		WorldField.sample(F, dx, dy, dz)
		h = F.oh
	var level: int = WorldStill.NONE
	if not S.fieldRecs.is_empty():
		h = WorldField.applyRecords(S, dx, dy, dz, h, P)
		var wet: float = WorldField.recordWater(S, dx, dy, dz, h, P)
		if wet > 0.0:
			level = six(h + wet)
	if h < WorldWater.SHORE_WET:
		level = maxi(level, six(WorldWater.SEA_LEVEL))
	return [h, six(h), level]


## What the fight's marks add to the ground `h` at dx, dy, dz.
func marks(_h: float) -> float:
	return WorldStore.heightDelta(S, dx, dy, dz)


func look(key: int) -> void:
	looks += 1
	dirOf(key)
	var b: Array
	if keepBase and base.has(key):
		b = base[key]
	else:
		b = planetAt()
		if keepBase:
			base[key] = b
	lvl = b[2]
	g = b[1]
	cut = 0
	if int(S.storeN) > 0:
		g = six(float(b[0]) + marks(float(b[0])))
		cut = maxi(0, int(b[1]) - g)
	if cut == 0 and lvl == WorldStill.NONE and g < 0 and int(b[1]) >= six(WorldWater.SHORE_WET):
		g = 0   # healthy ground in the shore's band: the sea's sheet is drawn over it, so as a lip it stands at the sea's level


## ===================================================================== the records
func _kind(r: int) -> int:
	return int(S.store[r * WorldStore.STRIDE])


func _line(r: int) -> bool:
	var k: int = _kind(r)
	return k == WorldStore.KIND_TRENCH or k == WorldStore.KIND_SCAR


func _wide(r: int) -> float:
	return S.store[r * WorldStore.STRIDE + (8 if _line(r) else 4)]


func _long(r: int) -> float:
	if not _line(r):
		return 0.0
	var o: int = r * WorldStore.STRIDE
	var ex: float = S.store[o + 4] - S.store[o + 1]
	var ey: float = S.store[o + 5] - S.store[o + 2]
	var ez: float = S.store[o + 6] - S.store[o + 3]
	return sqrt(ex * ex + ey * ey + ez * ez) * R


func radius(r) -> int:
	return int(_wide(r))


func columns(r) -> int:
	var c: int = int(_wide(r)) / 32
	if _line(r):
		return (int(_long(r)) / 32 + 1) * 2 * maxi(1, c)
	return 22 * c * c / 7


## The middle of a record (a unit direction, near enough) and how far its ground reaches from there.
func _ball(r: int) -> Array:
	var o: int = r * WorldStore.STRIDE
	var x: float = S.store[o + 1]
	var y: float = S.store[o + 2]
	var z: float = S.store[o + 3]
	if not _line(r):
		return [x, y, z, _wide(r) * LIP_OUT]
	return [(x + S.store[o + 4]) * 0.5, (y + S.store[o + 5]) * 0.5, (z + S.store[o + 6]) * 0.5, _long(r) * 0.5 + _wide(r) * LIP_OUT]


func touch(a, b) -> bool:
	var A: Array = _ball(a)
	var B: Array = _ball(b)
	var x: float = (A[0] - B[0]) * R
	var y: float = (A[1] - B[1]) * R
	var z: float = (A[2] - B[2]) * R
	var d: float = A[3] + B[3]
	return x * x + y * y + z * z < d * d


## Is there open water anywhere near enough to matter? The lakes and rivers by the records' own index, the sea by the 512-unit nodes, which a match always holds.
func mayFill(r) -> bool:
	var B: Array = _ball(r)
	var reach: float = B[3]
	if reach > 2048.0:
		return true               # a hole this big is always looked at (its squares are the 512-unit nodes)
	var l: float = sqrt(B[0] * B[0] + B[1] * B[1] + B[2] * B[2])
	var q: Array = [B[0] / l, B[1] / l, B[2] / l]
	if not S.fieldRecs.is_empty():
		var b: Array = WorldGlobe.basis(q)
		for n in range(17):
			var p: Array = q if n == 0 else WorldGlobe.pointAt(q, b, (n - 1) % 8, reach if n < 9 else reach * 0.5)
			for rec in WorldWaterRec.near(S, p[0], p[1], p[2]):
				if rec.k == "lake" or rec.k == "river":
					return true
	var st: int = F.stride * 4
	WorldField._locate(q[0], q[1], q[2], n4)
	var f: int = WorldField._lf
	var span: int = int(reach / 32.0 * 1.5) + st       # columns: a square is as narrow as 0.7 of 32 near a face's corner
	var limit: float = WorldWater.SHORE_WET + WorldStill.K_QUICK
	var i0: int = int(floor((WorldField._la - float(span)) / float(st)))
	var i1: int = int(ceil((WorldField._la + float(span)) / float(st)))
	var j0: int = int(floor((WorldField._lb - float(span)) / float(st)))
	var j1: int = int(ceil((WorldField._lb + float(span)) / float(st)))
	if i0 < 0 or j0 < 0 or i1 * st > n4 or j1 * st > n4:
		return true               # over an edge of the cube: looked at in full
	for i in range(i0, i1 + 1):
		for j in range(j0, j1 + 1):
			if F.h[WorldField.ensure(F, f, i * F.stride, j * F.stride)] < limit:
				return true
	return false


## The squares a record digs (+1) and, where asked, those it throws up (-1): spread from its middle, or from places along a groove, over the lattice's own neighbours, so it goes round an edge of the cube.
func cover(r, s: int, rim: bool) -> Array:
	var keys := PackedInt32Array()
	var signs := PackedInt32Array()
	var o: int = r * WorldStore.STRIDE
	var kd: int = _kind(r)
	var line: bool = _line(r)
	if kd == WorldStore.KIND_CRACK or kd == WorldStore.KIND_HEAP:
		return [keys, signs]
	var wide: float = _wide(r)
	var out: float = wide * (LIP_OUT if rim else 1.0)
	var starts := PackedInt32Array()
	if line:
		var steps: int = maxi(1, int(_long(r) / (float(s) * 22.0)))
		for n in range(steps + 1):
			var t: float = float(n) / float(steps)
			var x: float = S.store[o + 1] + (S.store[o + 4] - S.store[o + 1]) * t
			var y: float = S.store[o + 2] + (S.store[o + 5] - S.store[o + 2]) * t
			var z: float = S.store[o + 3] + (S.store[o + 6] - S.store[o + 3]) * t
			starts.append(keyOf([x, y, z], s))
	else:
		starts.append(keyOf([S.store[o + 1], S.store[o + 2], S.store[o + 3]], s))
	var seen: Dictionary = {}
	var list := PackedInt32Array()
	for k in starts:
		if not seen.has(k):
			seen[k] = true
			list.append(k)
	var h: int = 0
	while h < list.size():
		var key: int = list[h]
		h += 1
		dirOf(key)
		var d: float
		if line:
			d = WorldStore._segDist(S, o, dx, dy, dz, R)
		else:
			var x: float = (dx - S.store[o + 1]) * R
			var y: float = (dy - S.store[o + 2]) * R
			var z: float = (dz - S.store[o + 3]) * R
			d = sqrt(x * x + y * y + z * z)
		if d >= out:
			continue
		var digs: bool = d < wide
		if digs and (kd == WorldStore.KIND_CRATER or kd == WorldStore.KIND_MERGE):
			digs = WorldCrater.profile(d / wide, S.store[o + 5], S.store[o + 6]) < 0.0
		if digs or rim:
			keys.append(key)
			signs.append(1 if digs else -1)
		for q in range(4):
			var m: int = nb(key, q, s)
			if m >= 0 and not seen.has(m):
				seen[m] = true
				list.append(m)
	return [keys, signs]


## The depth a fight may read at a unit direction on a tick, units: the still water of the holes there. `ground` is the ground at that very point.
func depthAt(ans: WorldStill.Answers, q: Array, ground: float, tick: int) -> float:
	return float(ans.depthAt(keyOf(q), six(ground), tick)) / 16.0
