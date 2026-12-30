class_name WorldStore
extends RefCounted
## The planet store of marks (docs/world/ring-any-angle/research.md T6 stage 7; the EP's call of 2026-10-31 for craters and of 2026-11-01 for cracks, then scorch, beam scars, slides and heaps). A mark is a record at
## PLANET POINTS (unit directions), not at strip columns, so it stays where it was made when the line through the fighters turns. On gen 3 the ground is the field's height plus heightDelta here, and a strip's crack
## column is crackAt at the column's point.
##
## The records live on the sim state as plain arrays, Simulation's names: S.store (PackedFloat64Array, flat records of STRIDE numbers, append-only), S.storeN (records), S.storeHash (an int folded from the records in
## order, for the state's digest). A record is [kind, then up to 15 numbers] by kind:
##   KIND_CRATER 0: px, py, pz, r, depth, rim, energy, t, special, cause, owner
##   KIND_CRACK  1: ax, ay, az, bx, by, bz, intensity, halfWidth, t, owner      (a segment of the planet, the path of a knockback slide on paved ground)
##   KIND_SCORCH 2: px, py, pz, halfWidth, depth, intensity, t, owner               (a beam sample's burn and groove)
##   KIND_TRENCH 3: ax, ay, az, bx, by, bz, depth, halfWidth, t, owner                 (the groove a knockback slide cuts along its path; never deeper than its target)
## The grid index is derived and rebuilt when the state's count or hash is not the one it indexed (with rewindCut, cut back where the store was only put back: _rewind). A kind is added here with its reader; the later kinds (scorch, beam scars, slides, heaps) follow the same way.
## Once a mark is in the store its strip write stops on gen 3 only where the state has a frame (Simulation's read-through); until then the strip is written as ever. At MAX records add returns -1 and the caller
## keeps its strip write for that mark.

const KIND_CRATER: int = 0
const KIND_CRACK: int = 1
const KIND_SCORCH: int = 2
const KIND_TRENCH: int = 3
const KIND_SCAR: int = 5             # a directed beam groove A to B: a groove cut to its depth, like a trench (nothing makes one yet: terrain step 3)
const KIND_HEAP: int = 6             # a rubble cone at a planet point (nothing makes one yet: step 5)
const KIND_MERGE: int = 7            # appended at the cap for older small marks far from every fighter (nothing makes one yet: step 6); a bowl, read as a crater
const STRIDE: int = 16
## The numbers every record keeps at the end of its 16 (terrain-globe-plan.md 4.2), all folded into storeHash with the rest of the record:
const O_LIP: int = 11                # a trench's or scar's lip height: the raised bank at its edge (0 until step 3)
const O_MAT: int = 12                # a crater's material class, a code into WorldGround.LOOKS (0 until craters-by-material feeds it)
const O_REP: int = 13                # a crater's repeat count: 0 for a first blow, one more than the record it supersedes
const O_WATER: int = 14              # the level this record's water stands at (B1, WorldFill.levelFor), DRY when it has no source
const O_SUP: int = 15                # the record this one supersedes, or -1 for none
const DRY: float = -1.0e9            # the water slot of a record that holds none
const MAX: int = 16384               # records; add refuses past it
const BOX: float = 1024.0            # the grid's box, in units
const NEAR: float = 128.0            # the picture's reads: a box of this size inside a grid box keeps the short list of the records that can reach it (_near); it divides BOX
const NEAR_MIN: int = 8              # ... where the grid box holds more than this many
const CULL_MIN: int = 8              # a box's list longer than this is cut down by distance before a scan reads its records (_pick)
const HEAP_DUG: float = 1.2           # a later bowl removes a heap inside its lip and eases it back by this many radii (heaps as records)
const REACH_R: float = 2.0           # a crater reaches this many bowl radii (the apron ends at 1 + RIM_OUT)
const CRACK_WIDTH: float = 24.0      # a crack's half width in units: full intensity within it, falling to nothing at twice it

static var _ix: Dictionary = {}      # state instance id -> {n, hash, R, grid, sup, cull}: the derived index (sup: the records another supersedes, a pure function of the store; R: the planet's radius the boxes were listed at; cull: by box, the records' places and reaches packed, _cull; with rewindCut also runs: the store's hash at each count, journal: the box keys in the order records joined them, ends: the journal's length after each record)
static var rewindCut: bool = true    # THE SWITCH: a store put back to fewer records (a network rollback) has those taken off the index's lists (_rewind) instead of every record listed again
static var listed: int = 0           # records listed into an index since the program began: a count for checks, never state
static var undoCap: int = 16384  # writes the water's log keeps (only wet records write it); a rollback further back than it reaches is built from nothing
static var rewound: int = 0    # counts, for checks and probes: indexes taken back after a rollback,
static var rebuilt: int = 0    # and ones built from nothing over an index that was there
static var rewindNoCut: bool = false # tests only: a rewind leaves the dropped records on the lists (store_rewind_check --negative-control)
static var rewindBlindWater: bool = false # tests only: a rewind cuts an entry that carries water written on older records (store_rewind_check --negative-control)


## The grid's box key: the box's three indices packed 20 bits each, offset so none is negative. It is exact for any box within 524,288 boxes of the centre (half a billion units), so no planet size and no reach can give two boxes one key (the offset that grew with the radius left a margin of two boxes, and a record is listed out to twice its own radius: at huge a crater wider than about 1,280 units near an axis listed past it, and from about 2,300 its key was a real box's on the far side; GW1c readiness C-24). The same packing as SimField's box key. A key is only looked up, never walked or hashed, so its values change nothing a match computes.
const _KOFF: int = 1 << 19
const _KM: int = 1 << 20
static var oldKeyOffset: int = 0   # tests only: above 0, the old key (this offset, twice its width an index), so a check can show the aliasing the packing removes (size_check --negative-control)


static func _key(ix: int, iy: int, iz: int) -> int:
	if oldKeyOffset > 0:
		var m: int = oldKeyOffset * 2
		return ((ix + oldKeyOffset) * m + (iy + oldKeyOffset)) * m + (iz + oldKeyOffset)
	return ((ix + _KOFF) * _KM + (iy + _KOFF)) * _KM + (iz + _KOFF)


static func _box(v: float) -> int:
	return int(floor(v / BOX))


static func _R() -> float:
	return SimConst.PLANET_NC * SimConst.COL / (2.0 * SimMathx.PI)


## The hash after one more record: the old hash and the record's numbers folded in order (an int, two 32-bit lanes).
static func _fold(h0: int, rec: Array) -> int:
	var h := SimHash.Hasher.new()
	h.a = (h0 >> 32) & SimRng.MASK if h0 != 0 else 0x811c9dc5
	h.b = h0 & SimRng.MASK if h0 != 0 else 0x9e3779b9
	for v in rec:
		h.num(float(v))
	return (h.a << 32) | h.b


## Lists record k in every grid box its reach touches; the keys of those boxes go on the end of `journal`, where there is one.
static func _list(grid: Dictionary, S, k: int, journal = null) -> void:
	listed += 1
	var o: int = k * STRIDE
	var R: float = _R()
	var kind: int = int(S.store[o])
	var lo := [0.0, 0.0, 0.0]
	var hi := [0.0, 0.0, 0.0]
	if kind == KIND_SCORCH:
		var reach3: float = S.store[o + 4]
		for a in range(3):
			var c3: float = S.store[o + 1 + a] * R
			lo[a] = c3 - reach3
			hi[a] = c3 + reach3
	elif kind == KIND_CRACK or kind == KIND_TRENCH or kind == KIND_SCAR:
		var reach: float = S.store[o + 8] * 2.0
		for a in range(3):
			var p: float = S.store[o + 1 + a] * R
			var q: float = S.store[o + 4 + a] * R
			lo[a] = minf(p, q) - reach
			hi[a] = maxf(p, q) + reach
	else:
		var reach2: float = S.store[o + 4] * REACH_R
		for a in range(3):
			var c: float = S.store[o + 1 + a] * R
			lo[a] = c - reach2
			hi[a] = c + reach2
	for ix in range(_box(lo[0]), _box(hi[0]) + 1):
		for iy in range(_box(lo[1]), _box(hi[1]) + 1):
			for iz in range(_box(lo[2]), _box(hi[2]) + 1):
				var key: int = _key(ix, iy, iz)
				var lst: PackedInt32Array = grid.get(key, PackedInt32Array())
				lst.append(k)
				grid[key] = lst
				if journal != null:
					journal.append(key)


## One more record into an index entry: its boxes, what it supersedes and, where the entry can be cut back, how far its journal now reaches.
static func _take(ent: Dictionary, S, k: int) -> void:
	var journal = ent.get("journal")
	_list(ent.grid, S, k, journal)
	var sk: int = int(S.store[k * STRIDE + O_SUP])
	if sk >= 0 and not ent.sup.has(sk):
		ent.sup[sk] = k   # the first record to supersede it (_rewind: whether any that stays does)
	if journal != null:
		ent.ends.append(journal.size())


## The index of S's store, current: built from the records when the count, hash or planet size is not what it last indexed (with rewindCut, cut back instead where it can be).
static func _index(S) -> Dictionary:
	var id: int = S.get_instance_id()
	var ent = _ix.get(id)   # (no default: a read with the index current allocates nothing)
	if ent == null or int(ent.n) != int(S.storeN) or int(ent.hash) != int(S.storeHash) or float(ent.R) != _R():
		if rewindCut and ent != null and _rewind(S, ent):
			rewound += 1
			return ent
		if ent != null:
			rebuilt += 1   # a current index was there and could not be taken back: built from nothing
		ent = {"n": int(S.storeN), "hash": int(S.storeHash), "R": _R(), "grid": {}, "sup": {}, "cull": {}, "eff": {}, "rise": {}, "moved": {}, "moves": [], "noted": {}, "until": 0.0}
		if rewindCut:
			ent["runs"] = [0]
			ent["journal"] = []
			ent["ends"] = []
			ent["undo"] = []
			ent["floor"] = 0   # the fewest records the log can still take the tables back to
		var h: int = 0
		for k in range(int(S.storeN)):   # in order, as they were added: what the water did after each is what it did then
			_take(ent, S, k)
			if ent.has("runs"):   # the hash at each count, folded again as _push folded it
				h = _fold(h, Array(S.store.slice(k * STRIDE, (k + 1) * STRIDE)))
				ent.runs.append(h)
			if S.store[k * STRIDE + O_WATER] > DRY * 0.5:
				_spread(S, ent, k)
		if _ix.size() > 16:
			_ix.clear()
		_ix[id] = ent
	return ent


## An index whose store has been put back to fewer records (a network rollback: net/snapshot.gd writes an older store into the same state). Where the hash the index had at the state's count is the state's, the records there are the first of those listed,
## and only the later ones come off: each box they joined loses one from its end. The cull and near lists are cut to match, the near lists of a record that is superseded no longer are made again, and the floors' centre grounds are dropped (they read
## World's records as well as the store). False, with nothing touched, where the entry can't be cut back: _index builds it again. That is so at another planet size, and where water has been written on older records (World's joined water,
## docs/world/pending/joined-water/: eff, with rise, moved and until beside it): a cut would not undo it, and two machines would read different water.
static func _rewind(S, ent: Dictionary) -> bool:
	var m: int = int(S.storeN)
	if not ent.has("runs") or m >= int(ent.n) or int(ent.runs[m]) != int(S.storeHash) or float(ent.R) != _R():
		return false
	if not ent.has("undo") or m < int(ent.floor):
		return false
	if not rewindBlindWater:
		_unwater(ent, m)
	var grid: Dictionary = ent.grid
	var journal: Array = ent.journal
	var ends: Array = ent.ends
	var from: int = ends[m - 1] if m > 0 else 0
	var cut: Dictionary = {}    # the boxes that lose records
	if not rewindNoCut:
		for j in range(from, journal.size()):
			var key: int = journal[j]
			var lst: PackedInt32Array = grid[key]
			lst.resize(lst.size() - 1)
			if lst.is_empty():
				grid.erase(key)
			else:
				grid[key] = lst
			cut[key] = true
	var redo: Dictionary = {}   # the boxes of a record that is superseded no longer
	for sk in ent.sup.keys():
		if ent.sup[sk] >= m:
			ent.sup.erase(sk)
			if sk < m:
				for j in range(ends[sk - 1] if sk > 0 else 0, ends[sk]):
					redo[journal[j]] = true
	for key in cut:
		var c: Cull = ent.cull.get(key)
		if c == null:
			continue
		if not grid.has(key):
			ent.cull.erase(key)
		elif c.at > grid[key].size():
			var i: int = c.k.size()
			while i > 0 and c.k[i - 1] >= m:
				i -= 1
			c.k.resize(i)
			c.x.resize(i)
			c.y.resize(i)
			c.z.resize(i)
			c.r2.resize(i)
			c.at = grid[key].size()
	for e in ent.get("near", {}).values():   # [how far into its grid box's list it is, the short list, that box's key]
		if redo.has(e[2]):
			e[0] = 0
			e[1] = PackedInt32Array()
		elif cut.has(e[2]):
			var size: int = grid[e[2]].size() if grid.has(e[2]) else 0
			if e[0] > size:
				var got: PackedInt32Array = e[1]
				var i: int = got.size()
				while i > 0 and got[i - 1] >= m:
					i -= 1
				got.resize(i)
				e[0] = size
				e[1] = got
	ent.erase("fc")
	ent.erase("hr")   # and the hill rings, by record index like the centres: a new record can take a dropped one's index
	if ent.has("rise"):
		ent["rise"] = {}   # (joined water) worked out from the ground as it was when first asked, dropped records maybe in it: worked out again on the next read
	journal.resize(from)
	ends.resize(m)
	ent.runs.resize(m + 1)
	ent.n = m
	ent.hash = int(S.storeHash)
	return true


## Appends one record (kind first) to S's store, keeps the index current and the hash folded; returns its index or -1 when the store is full.
## The records [0, mid) and [mid, n) change places (Simulation's grant, GW1b: SimIntro keeps the two entrance craters in the order of the start spots whoever landed first, and a landing's dig can add more than its crater). With the
## planet store (globe-step2) a record folds all STRIDE of its numbers into the hash and carries O_SUP, the index of the record it supersedes: the running hash is folded again from the first record over the whole stride, as _push folds
## it, and every O_SUP is moved with the records it names (a head record moves up by n - mid, a tail record down by mid). The index is dropped and rebuilt on its next read; SimField's memos see the new hash and rebuild.
static func swapBlocks(S, mid: int) -> void:
	var n: int = int(S.storeN)
	if mid <= 0 or mid >= n:
		return
	var head = S.store.slice(0, mid * STRIDE)
	var tail = S.store.slice(mid * STRIDE, n * STRIDE)
	var k: int = 0
	for v in tail:
		S.store[k] = v
		k += 1
	for v in head:
		S.store[k] = v
		k += 1
	var h: int = 0
	for i in range(n):
		var o: int = i * STRIDE
		var s: int = int(S.store[o + O_SUP])
		if s >= 0:   # the record it supersedes moved with its block
			S.store[o + O_SUP] = float(s + (n - mid) if s < mid else s - mid)
		h = _fold(h, Array(S.store.slice(o, o + STRIDE)))   # (the store is packed; the fold takes Array; _push folds all STRIDE numbers)
	S.storeHash = h
	_ix.erase(S.get_instance_id())


static func _push(S, rec: Array) -> int:
	var n: int = int(S.storeN)
	if n >= MAX:
		return -1
	var live: bool = false
	var id: int = S.get_instance_id()
	if _ix.has(id):
		var e: Dictionary = _ix[id]
		if rewindCut:
			_rewind(S, e)   # the first record after a rollback: the index is cut back before this one joins it
		live = int(e.n) == n and int(e.hash) == int(S.storeHash) and float(e.R) == _R()
	var full: Array = []   # all STRIDE numbers, the slots at their defaults (no water, supersedes nothing) when the caller gave fewer: what is folded into the hash is what is stored
	for k in range(STRIDE):
		if k < rec.size():
			full.append(float(rec[k]))
		else:
			full.append(DRY if k == O_WATER else (-1.0 if k == O_SUP else 0.0))
	if full[O_WATER] > DRY * 0.5 and S is SimState:
		_index(S)   # current before the record goes in, so what its water does to the older holes is seen now, and their cue sent, whatever was read before
		live = true
	for k in range(STRIDE):
		S.store.append(full[k])
	var h0: int = int(S.storeHash)
	S.storeHash = _fold(h0, full)
	S.storeN = n + 1
	if S is SimState:   # (a check's fake state has no line)
		SimField.storeGrew(S, h0, n * STRIDE)   # Simulation's memos: only what this record can reach is read again (a record that supersedes another reaches at least as far as it, so its reach is the union)
	if live:
		var ent: Dictionary = _ix[id]
		_take(ent, S, n)
		if ent.has("runs"):
			ent.runs.append(int(S.storeHash))
		ent.n = n + 1
		ent.hash = int(S.storeHash)
		if full[O_WATER] > DRY * 0.5:
			var changed: Array = []   # [record, the surface it held before] of each older hole this one's water changes
			_spread(S, ent, n, changed)
			SimField.waterChanged()
			if S is SimState and WorldFill.planetWater(S):
				_douse(S, n)
				for c in changed:
					_cueLevel(S, ent, int(c[0]), float(c[1]))
	return n


## Adds a crater at the unit direction (px, py, pz) to S's store; returns its index, or -1 when the store is full (the caller keeps its S.deform write then). `cause`: 0 impact, 1 beam, 2 powerup, 3 other.
## sup: the record this one supersedes (a repeat blow grown into the old crater), or -1; rep: its repeat count; water: the level its water stands at (WorldFill.levelFor), or DRY; mat: its material class.
static func add(S, px: float, py: float, pz: float, r: float, depth: float, rim: float, energy: float, cause: int, owner: int, t: float, special: int, sup: int = -1, rep: int = 0, water: float = DRY, mat: int = 0) -> int:
	return _push(S, [KIND_CRATER, px, py, pz, r, depth, rim, energy, t, special, cause, owner, mat, rep, water, sup])


## The height the store adds at a unit direction: the bowls, rims and aprons of the craters (and merged marks) there, a heap's cone, the deepest groove of the trenches, scars and scorch (grooves never sum) and the
## highest lip of a trench; a record another supersedes is not read. The marks are held between the floor and the ceiling (the strip's, craters.json globe); a level floor's lift is not a mark and is not held (combine).
static func heightDelta(S, qx: float, qy: float, qz: float) -> float:
	return heightDeltaX(S, qx, qy, qz, -1)


## heightDelta as if record `skip` were not in the store (the shaft cap and the settling read the ground without the record the new crater supersedes). -1 skips nothing.
static func heightDeltaX(S, qx: float, qy: float, qz: float, skip: int, flat: bool = true, bare: bool = false) -> float:   # bare: the grooves left out
	var sum: float = _scan(S, qx, qy, qz, skip, flat)
	return combine(sum, 0.0 if bare else _pg, 0.0 if bare else _pl, _pf)


## heightDelta's parts at a unit direction, read only, before they are combined: [sum, groove, lip, bowls, lift]. lift: the level floor's part of sum (0 where no floor holds), which combine needs. sum: the marks' sum (the bowls, rims and aprons of the craters and merged marks, a heap's cone, and, with craters.json
## globe.flatten on, the level floor's lift); groove: the deepest groove (trench, scar, scorch; 0 for none); lip: the highest lip of a trench; bowls: the crater records' profile alone (what a vertex stage that draws craters
## draws: no merged mark, no heap, no flatten lift), so sum - bowls is what the tiles must carry besides the grooves. `combine` turns sum, groove, lip and lift into the height; heightDelta is combine(parts[0], parts[1], parts[2], parts[4]).
## Rendering (A1): the tiles carry heightDelta less the sum, the part the vertex stage's bowls do not draw. Not clamped here (combine holds the floor and the ceiling). A PackedFloat64Array, not a Vector3: a Vector3 is
## 32-bit and the store's height is read at 64 bits.
static func parts(S, qx: float, qy: float, qz: float) -> PackedFloat64Array:
	return partsX(S, qx, qy, qz, -1)


## parts as if record `skip` were not in the store, as heightDeltaX. (Read by the picture's tiles, the checks and contact.gd _grooveAt. It takes the short lists; the answer never hangs on what was asked before.)
static func partsX(S, qx: float, qy: float, qz: float, skip: int) -> PackedFloat64Array:
	var sum: float = _scan(S, qx, qy, qz, skip, true, false, true)
	return PackedFloat64Array([sum, _pg, _pl, _pb, _pf])


## ===================================================================== the picture's reads
## With craters.json globe.flatten on, a read inside a flattened crater samples the field once more, to measure how far the floor moved the ground. Two reads for the picture skip that sample where the answer does not need it.
## Read only: nothing hashed is touched, and the sim's own reads are heightDelta and parts, as before.

static var fellBack: bool = false    # whether the last marksLessCarried took the whole read (crater_flatten_check reads it)
static var noGuard: bool = false     # tests only: marksLessCarried never takes the whole read (crater_flatten_check --no-guard)


## parts(...)[3], bit for bit: the crater records' profile alone. The floor's lift does not enter it, so it is never measured. For where a body stands.
static func bowlsAt(S, qx: float, qy: float, qz: float) -> float:
	_scan(S, qx, qy, qz, -1, false, false, true, true)
	return _pb


## combine(p[0], p[1], p[2], p[4]) - (p[0] - p[3]) of p = parts(...): the marks less what the tiles carry. Where no groove runs and the marks without the floor's lift are inside the height limits, the lift cancels out of it (a
## limit never cuts the lift: combine), so it is not measured and the answer is the same to rounding; otherwise this is the whole read (bit for bit). Where no floor holds it is bit for bit either way.
static func marksLessCarried(S, qx: float, qy: float, qz: float) -> float:
	fellBack = false
	var sum: float = _scan(S, qx, qy, qz, -1, true, true, true)
	var groove: float = _pg
	var lip: float = _pl
	var bowls: float = _pb
	return combine(sum, groove, lip, _pf) - (sum - bowls)


## ===================================================================== the batch reads
## Many points at once, for a picture that reads a line or a set of bodies (the sight line, the body offsets): `at` is 3 numbers a point, the unit direction; the answer is one number a point, each the single read's
## own bits (marksLessCarried, bowlsAt), in any order and however many. One index read and one box lookup are shared by the points that share them; the scan itself is the single read's.
static func marksLessCarriedBatch(S, at: PackedFloat64Array) -> PackedFloat64Array:
	var n: int = at.size() / 3
	var out := PackedFloat64Array()
	out.resize(n)
	fellBack = false
	if int(S.storeN) == 0:
		for i in range(n):
			_zero()
			out[i] = combine(0.0, 0.0, 0.0, 0.0)
		return out
	var R: float = _R()
	var ent: Dictionary = _index(S)
	var grid: Dictionary = ent.grid
	var last: int = -1
	var lst := PackedInt32Array()
	var c: Cull = null
	for i in range(n):
		var qx: float = at[i * 3]
		var qy: float = at[i * 3 + 1]
		var qz: float = at[i * 3 + 2]
		var key: int = _key(_box(qx * R), _box(qy * R), _box(qz * R))
		if key != last:
			last = key
			lst = grid.get(key, PackedInt32Array())
			c = _cull(S, ent, key, lst) if lst.size() > CULL_MIN and not noCull else null
		_zero()
		var sum: float = 0.0
		if not lst.is_empty():
			sum = _sum(S, ent, lst if c == null else _pick(c, qx, qy, qz), R, qx, qy, qz, -1, true, true, false)
		out[i] = combine(sum, _pg, _pl, _pf) - (sum - _pb)
	return out


## bowlsAt for many points (marksLessCarriedBatch's `at`).
static func bowlsAtBatch(S, at: PackedFloat64Array) -> PackedFloat64Array:
	var n: int = at.size() / 3
	var out := PackedFloat64Array()
	out.resize(n)
	if int(S.storeN) == 0:
		out.fill(0.0)
		return out
	var R: float = _R()
	var ent: Dictionary = _index(S)
	var grid: Dictionary = ent.grid
	var last: int = -1
	var lst := PackedInt32Array()
	var c: Cull = null
	for i in range(n):
		var qx: float = at[i * 3]
		var qy: float = at[i * 3 + 1]
		var qz: float = at[i * 3 + 2]
		var key: int = _key(_box(qx * R), _box(qy * R), _box(qz * R))
		if key != last:
			last = key
			lst = grid.get(key, PackedInt32Array())
			c = _cull(S, ent, key, lst) if lst.size() > CULL_MIN and not noCull else null
		_zero()
		if not lst.is_empty():
			_sum(S, ent, lst if c == null else _pick(c, qx, qy, qz), R, qx, qy, qz, -1, false, false, true)
		out[i] = _pb
	return out


## The height three parts make: a groove is cut to its depth below the ground: where the marks are below the original ground (sum <= 0) it takes the lower of the two, where they stand above it (a rim, an apron, a heap) it
## cuts down from there; the lip is added; held between the floor and the ceiling (craters.json globe). The one place the formula is written.
## lift: the level floor's part of sum. The limits hold the marks, never the lift (the floor's move of the field's own ground, which can be further than a mark may be: cut by a limit, the hills showed through; PR-049's last two
## craters). So a limit is moved out by the lift on its side: wherever neither limit cut before, the height is bit for bit what it was.
static func combine(sum: float, groove: float, lip: float, lift: float = 0.0) -> float:
	var h: float = ((minf(sum, groove) if sum <= 0.0 and not WorldTrench.cutsFromFloor() else sum + groove) if groove < 0.0 else sum) + lip
	if flatClipped:
		lift = 0.0
	return clampf(h, WorldCraters.globeFloor() + minf(lift, 0.0), WorldCraters.globeCeil() + maxf(lift, 0.0))


## The deepest groove, the highest lip and the crater bowls alone of the last _scan (its other results: the sum is the return value). Written at the very end of a scan, after any read inside it, and read at once by the caller: no
## allocation on the height's hot path.
static var _pg: float = 0.0
static var _pl: float = 0.0
static var _pb: float = 0.0   # the crater records' profile alone (partsX's fourth)
static var _pf: float = 0.0   # the level floor's lift in the sum (partsX's fifth; 0 for a peeking scan, which doesn't measure it)
static var _lw: float = 0.0   # a peeking scan's: the level floor's weight at the point (0: none holds there)
static var flatClipped: bool = false   # tests only: the limits cut the lift as well, as before (crater_flatten_check --clipped-floor)
static var flatArgmax: bool = false   # tests only: the floor where bowls overlap is the strongest bowl's alone, as before the blend (crater_flatten_check --old-rule)


static var noNear: bool = false   # tests only: the picture's reads scan the whole grid box, as the sim's do
static var nearShort: bool = false   # tests only: a short list loses its last record (store_near_check --negative-control)


## The short list for the picture's reads: of the grid box's records `lst`, in their order, those whose height can reach the NEAR box holding the point (x, y, z, in units). Every record left out adds exactly nothing
## anywhere in that box (each kind's own test in _scan), so a scan of the short list gives the same bits. Kept in the index: the store only grows, so a list is carried on from where it stopped; a rebuilt index starts without (a cut back one keeps what still stands: _rewind).
static func _near(S, ent: Dictionary, lst: PackedInt32Array, x: float, y: float, z: float) -> PackedInt32Array:
	var near: Dictionary = ent.get("near", {})
	if not ent.has("near"):
		ent["near"] = near
	var ix: int = int(floor(x / NEAR))
	var iy: int = int(floor(y / NEAR))
	var iz: int = int(floor(z / NEAR))
	var nk: int = _key(ix, iy, iz)
	var e: Array = near.get(nk, [])
	if e.is_empty():
		e = [0, PackedInt32Array(), _key(_box(x), _box(y), _box(z))]
		near[nk] = e
	var at: int = e[0]
	if at == lst.size():
		return e[1]
	var got := PackedInt32Array()
	for k in (e[1] as PackedInt32Array):
		if not ent.sup.has(k):   # (one superseded since is not read any more)
			got.append(k)
	var R: float = _R()
	var cx: float = (float(ix) + 0.5) * NEAR
	var cy: float = (float(iy) + 0.5) * NEAR
	var cz: float = (float(iz) + 0.5) * NEAR
	var pad: float = NEAR * 0.866026 + 1.0   # at least from the box's middle to its corner (half the root of 3, rounded up: the lists may only over-include), and a unit for rounding
	for i in range(at, lst.size()):
		if ent.sup.has(lst[i]):
			continue
		var o: int = lst[i] * STRIDE
		var kd: int = int(S.store[o])
		var px: float = S.store[o + 1] * R
		var py: float = S.store[o + 2] * R
		var pz: float = S.store[o + 3] * R
		var reach: float = 0.0
		if kd == KIND_CRATER or kd == KIND_MERGE:
			reach = REACH_R * S.store[o + 4]
		elif kd == KIND_SCORCH or kd == KIND_HEAP:
			reach = S.store[o + 4]
		elif kd == KIND_TRENCH or kd == KIND_SCAR:
			reach = 1.6 * S.store[o + 8]   # the lip's outer edge (_lip)
			var ex: float = S.store[o + 4] * R - px
			var ey: float = S.store[o + 5] * R - py
			var ez: float = S.store[o + 6] * R - pz
			var e2: float = ex * ex + ey * ey + ez * ez
			if e2 > 1.0e-18:
				var t: float = clampf(((cx - px) * ex + (cy - py) * ey + (cz - pz) * ez) / e2, 0.0, 1.0)
				px += ex * t
				py += ey * t
				pz += ez * t
		else:
			continue   # a crack adds no height
		reach += pad
		if (px - cx) * (px - cx) + (py - cy) * (py - cy) + (pz - cz) * (pz - cz) <= reach * reach:
			got.append(lst[i])
	if nearShort and not got.is_empty():
		got.resize(got.size() - 1)
	e[0] = lst.size()
	e[1] = got
	return got


## The height of the tallest heap at a point, each removed by any later crater whose bowl holds the point (gone inside the lip, easing back by HEAP_DUG radii). heaps: index and height, pairs; bowlsHere: index and u, pairs.
static func _tallest(heaps: Array, bowlsHere: Array) -> float:
	var best: float = 0.0
	for i in range(0, heaps.size(), 2):
		var f: float = 1.0
		for j in range(0, bowlsHere.size(), 2):
			if int(bowlsHere[j]) > int(heaps[i]):
				var t: float = clampf((float(bowlsHere[j + 1]) - 1.0) / (HEAP_DUG - 1.0), 0.0, 1.0)
				f = minf(f, t * t * (3.0 - 2.0 * t))
		best = maxf(best, float(heaps[i + 1]) * f)
	return best


## The rubble at a unit direction from the store's heap records, as heightDelta lays it (0 with the switch off: the strip's S.rubble holds the heaps then). Its box's list is cut down by distance as a scan's is (_pick).
static func rubbleAt(S, qx: float, qy: float, qz: float) -> float:
	if not WorldCraters.globeHeapRecords() or int(S.storeN) == 0:
		return 0.0
	var R: float = _R()
	var ent: Dictionary = _index(S)
	var key: int = _key(_box(qx * R), _box(qy * R), _box(qz * R))
	if not ent.grid.has(key):
		return 0.0
	var lst: PackedInt32Array = ent.grid[key]
	if lst.size() > CULL_MIN and not noCull:
		lst = _pick(_cull(S, ent, key, lst), qx, qy, qz)
	var sup: Dictionary = ent.sup
	var heaps: Array = []
	var bowlsHere: Array = []
	for k in lst:
		if not sup.is_empty() and sup.has(k):
			continue
		var o: int = k * STRIDE
		var kd: int = int(S.store[o])
		if kd != KIND_HEAP and kd != KIND_CRATER and kd != KIND_MERGE:
			continue
		var dx: float = (qx - S.store[o + 1]) * R
		var dy: float = (qy - S.store[o + 2]) * R
		var dz: float = (qz - S.store[o + 3]) * R
		var u: float = sqrt(dx * dx + dy * dy + dz * dz) / S.store[o + 4]
		if kd == KIND_HEAP:
			if u < 1.0:
				var th: float = 1.0 - u * u
				heaps.append(k)
				heaps.append(S.store[o + 5] * th * th)
		elif u < HEAP_DUG:
			bowlsHere.append(k)
			bowlsHere.append(u)
	return 0.0 if heaps.is_empty() else _tallest(heaps, bowlsHere)


## ===================================================================== the cull
## A box's records as a scan needs them to say which can reach a point: each one's place (a segment's middle) and the square of its reach, in the unit sphere's own units, packed in the list's order (cracks left out: they
## add no height). A scan reads in full only those that pass (_pick): a record left out adds exactly nothing at the point, by each kind's own test in _sum, so the bits are the same. Kept in the index by box, carried on
## as the box's list grows and dropped with the index (a rollback, a swap; with rewindCut a rollback cuts them back instead). Nothing here is state. A frame that sweeps fresh ground (a turning line) costs the same as a still one.
class Cull:
	var at: int = 0                          # how many of the box's list are in
	var k := PackedInt32Array()
	var x := PackedFloat64Array()
	var y := PackedFloat64Array()
	var z := PackedFloat64Array()
	var r2 := PackedFloat64Array()


## The ground under the point being asked, handed in by a caller that has just worked it out (the tile job), so the flatten doesn't read it a second time (28 December: two thirds of a dug
## tile's marks). NAN: read it, as the match always does. A record's own centre is never taken from this (_centreGround reads it).
# ONE THREAD: this is one value for every reader. It is safe only because tiles are made on the thread the match runs on, and it is set and cleared round one call. The day tiles are made on a
# second thread the match would read a tile's ground: hand it down as an argument of partsX instead.
static var givenG: float = NAN
static var noGiven: bool = false      # tests only: the handed ground is not taken
static var givenOff: float = 0.0      # tests only: added to it


static func _here(S, qx: float, qy: float, qz: float) -> float:
	if not noGiven and not is_nan(givenG):
		return givenG + givenOff
	return _fieldH(S, qx, qy, qz)


static var noCull: bool = false      # tests only: a scan reads every record of its box, as before
static var cullShort: bool = false   # tests only: a cull loses its last record (store_batch_check --negative-control)


static func _cull(S, ent: Dictionary, key: int, lst: PackedInt32Array) -> Cull:
	var boxes: Dictionary = ent.cull
	var c: Cull = boxes.get(key)
	if c == null:
		c = Cull.new()
		boxes[key] = c
	if c.at == lst.size():
		return c
	var st: PackedFloat64Array = S.store
	var R: float = _R()
	for i in range(c.at, lst.size()):
		var o: int = lst[i] * STRIDE
		var kd: int = int(st[o])
		var px: float = st[o + 1]
		var py: float = st[o + 2]
		var pz: float = st[o + 3]
		var reach: float = 0.0
		if kd == KIND_CRATER or kd == KIND_MERGE:
			reach = REACH_R * st[o + 4] / R
		elif kd == KIND_SCORCH or kd == KIND_HEAP:
			reach = st[o + 4] / R
		elif kd == KIND_TRENCH or kd == KIND_SCAR:   # its middle and half its length, and the lip's outer edge (_lip) about that
			var ex: float = st[o + 4] - px
			var ey: float = st[o + 5] - py
			var ez: float = st[o + 6] - pz
			reach = 1.6 * st[o + 8] / R + 0.5 * sqrt(ex * ex + ey * ey + ez * ez)
			px += 0.5 * ex
			py += 0.5 * ey
			pz += 0.5 * ez
		else:
			continue
		c.k.append(lst[i])
		c.x.append(px)
		c.y.append(py)
		c.z.append(pz)
		c.r2.append(reach * reach * 1.000001 + 1.0e-18)   # a hair wide, for rounding: the cull may only let in too many
	c.at = lst.size()
	return c


## The records of a cull that can reach the point, in their order.
static func _pick(c: Cull, qx: float, qy: float, qz: float) -> PackedInt32Array:
	var k: PackedInt32Array = c.k
	var x: PackedFloat64Array = c.x
	var y: PackedFloat64Array = c.y
	var z: PackedFloat64Array = c.z
	var r2: PackedFloat64Array = c.r2
	var out := PackedInt32Array()
	for i in range(k.size()):
		var dx: float = x[i] - qx
		var dy: float = y[i] - qy
		var dz: float = z[i] - qz
		if dx * dx + dy * dy + dz * dz <= r2[i]:
			out.append(k[i])
	if cullShort and not out.is_empty():
		out.resize(out.size() - 1)
	return out


static func _zero() -> void:
	_pg = 0.0
	_pl = 0.0
	_pb = 0.0
	_pf = 0.0
	_lw = 0.0


## The one scan of the records at a point (heightDeltaX, partsX and the picture's reads): returns the marks' sum and leaves the groove and the lip in _pg and _pl. peek (marksLessCarried alone): the floor's lift is not
## measured or added; its weight is left in _lw. Otherwise the lift added is left in _pf. near (the picture's reads alone): scan the records near the point (_near), the same bits; the sim's reads scan the box as ever.
static func _scan(S, qx: float, qy: float, qz: float, skip: int, flatOn: bool = true, peek: bool = false, near: bool = false, craterOnly: bool = false) -> float:
	_zero()
	if int(S.storeN) == 0:
		return 0.0
	var R: float = _R()
	var ent: Dictionary = _index(S)
	var key: int = _key(_box(qx * R), _box(qy * R), _box(qz * R))
	if not ent.grid.has(key):
		return 0.0
	var lst: PackedInt32Array = ent.grid[key]
	if lst.size() > CULL_MIN and not noCull:
		if near and not noNear:
			lst = _near(S, ent, lst, qx * R, qy * R, qz * R)
		else:
			lst = _pick(_cull(S, ent, key, lst), qx, qy, qz)
	return _sum(S, ent, lst, R, qx, qy, qz, skip, flatOn, peek, craterOnly)


## The sum of the records of `lst` at a point, and the groove, lip, bowls and lift beside it (_scan; the batch reads). The caller zeroes the five (_zero).
static func _sum(S, ent: Dictionary, lst: PackedInt32Array, R: float, qx: float, qy: float, qz: float, skip: int, flatOn: bool, peek: bool, craterOnly: bool) -> float:
	var sup: Dictionary = ent.sup
	var sum: float = 0.0
	var groove: float = 0.0
	var lip: float = 0.0
	var bowls: float = 0.0
	var flat: bool = flatOn and WorldCraters.globeFlatten()   # flatOn false: the ground without the level floors (the dig's own reads: the store records the same bowls with the switch on or off)
	var fks: Array = []     # the craters whose level floor holds here, [index, weight] each (flatten)
	var lw: float = 0.0     # peek's result
	var lift: float = 0.0
	var cutOnly: bool = flat and WorldCraters.globeCutOnly()   # craters only ever cut (craters.json globe.cutOnly; docs/world/crater-new-base.md): records are read oldest first, so inBowl is an older crater's bowl
	var inBowl: bool = false
	var deepIn: float = 0.0   # how far inside the rim of an older bowl this column is
	var midIn: float = 0.0
	var recs: bool = WorldCraters.globeHeapRecords()   # heaps as records (craters.json globe.heapRecords): the tallest stands for those that overlap, and a later bowl removes one
	var heaps: Array = []    # [index, height here] of each heap at this point
	var bowlsHere: Array = []   # [index, u] of each crater whose bowl or lip is here
	var st: PackedFloat64Array = S.store   # (read only: a local reads without looking the state's member up each time)
	var noSup: bool = sup.is_empty()
	var floorCut: bool = WorldTrench.cutsFromFloor()
	for k in lst:
		if k == skip or (not noSup and sup.has(k)):
			continue
		var o: int = k * STRIDE
		var kd: int = int(st[o])
		if craterOnly and kd != KIND_CRATER:
			continue
		if kd == KIND_TRENCH or kd == KIND_SCAR:
			groove = minf(groove, _trench(S, o, qx, qy, qz, R))
			if st[o + O_LIP] > 0.0:
				lip = maxf(lip, _lip(S, o, qx, qy, qz, R))
			continue
		if kd != KIND_CRATER and kd != KIND_SCORCH and kd != KIND_MERGE and kd != KIND_HEAP:
			continue
		var dx: float = (qx - st[o + 1]) * R
		var dy: float = (qy - st[o + 2]) * R
		var dz: float = (qz - st[o + 3]) * R
		var d: float = sqrt(dx * dx + dy * dy + dz * dz)
		if kd == KIND_CRATER or kd == KIND_MERGE:
			var u: float = d / st[o + 4]
			if recs and u < HEAP_DUG:
				bowlsHere.append(k)
				bowlsHere.append(u)
			if floorCut and u < 1.0 and kd == KIND_CRATER:   # a newer bowl takes the grooves under it with it (records are read oldest first)
				groove *= WorldTrench.grooveKept(u)
			if u < 2.0:
				var pu: float = WorldCrater.profile(u, st[o + 5], st[o + 6])
				if cutOnly and inBowl and WorldCraters.G_RIM_EASE:   # craters.json globe.rimEase: a rim raised inside an older bowl falls away inwards, not in a step
					sum += minf(pu, 0.0) + maxf(0.0, minf(pu - WorldCraters.globeRepose() * deepIn, pu * (1.0 - midIn)))
				else:
					sum += minf(pu, 0.0) if inBowl else pu   # (cutOnly: a newer rim is not laid inside an older bowl; bowls below keeps the whole profile, so the tiles carry the difference)
				if cutOnly and u < 1.0:
					deepIn = maxf(deepIn, (1.0 - u) * st[o + 4])
					midIn = maxf(midIn, minf(1.0, 2.0 * (1.0 - u)))   # 1 at half the older bowl's radius: the run-out ends there
				inBowl = inBowl or (cutOnly and u < 1.0)
				if kd == KIND_CRATER:
					bowls += pu
				if flat and kd == KIND_CRATER and u < WorldCraters.globeFlattenFade():   # the weight of the level floor: 1 inside the lip, easing to 0 at flattenFade
					var fu: float = 1.0 - clampf((u - 1.0) / (WorldCraters.globeFlattenFade() - 1.0), 0.0, 1.0)
					fks.append(k)
					fks.append(fu * fu * (3.0 - 2.0 * fu))
		elif kd == KIND_HEAP:
			var uh: float = d / st[o + 4]
			if uh < 1.0:
				var th: float = 1.0 - uh * uh
				if recs:
					heaps.append(k)
					heaps.append(st[o + 5] * th * th)
				else:
					sum += st[o + 5] * th * th
		else:
			var us: float = d / st[o + 4]
			if us < 1.0:
				var ts: float = 1.0 - us * us
				groove = minf(groove, -st[o + 5] * ts * ts)
	if not heaps.is_empty():
		sum += _tallest(heaps, bowlsHere)
	# (combine: the lower of the groove and the marks alone left a cliff as high as the rim at the groove's edge, where the groove (about 0) took over from a rim (up to 0.4 of a bowl's depth).)
	if not fks.is_empty() and "planetRing" in S:   # (a bare record state, with no planet field to level to, keeps the bowls alone) the level floor: the ground there is the ground at the crater's centre, not the hills under the bowl (delta = w x (the centre's ground - the ground here); the bowl's profile is already in sum)
		var fw: float = 0.0   # where bowls overlap the floor is the weights' mean of their centres' ground, at the largest weight: continuous where one bowl's hold gives way to another's (it was the strongest bowl's alone, a step at the changeover)
		var wsum: float = 0.0
		var fk: int = -1
		for i in range(0, fks.size(), 2):
			var wk: float = fks[i + 1]
			wsum += wk
			if wk > fw:
				fw = wk
				fk = int(fks[i])
		var held: bool = WorldCraters.globeFlattenHeld()
		if peek and (noGuard or fw <= 0.0 or not (groove < 0.0 or sum + lip > WorldCraters.globeCeil() or sum + lip < WorldCraters.globeFloor())):
			lw = fw
		else:
			fellBack = fellBack or peek   # marksLessCarried: a groove's cut depends on whether the marks are above or below the ground, which the lift decides; marks past a limit are cut by it, and by how much depends on the lift too
			if cutOnly:   # (the ground here and at the centres is read only where the lift is used: a peek that leaves it out reads neither)
				var cut: float = 0.0     # the deepest cut to a centre's level that any crater here asks for; never a raise
				var here: float = _here(S, qx, qy, qz)
				for i in range(0, fks.size(), 2):
					var wc: float = fks[i + 1]
					var one: float = wc * minf(0.0, _centreGround(S, ent, int(fks[i])) - here)
					if held and one < 0.0:
						one = maxf(one, -_floorLimit(S, ent, int(fks[i]), qx, qy, qz, R))
					cut = minf(cut, one)
				lift = cut
			else:
				var floorG: float = 0.0
				if flatArgmax:
					floorG = _centreGround(S, ent, fk)
				else:
					var gsum: float = 0.0
					for i in range(0, fks.size(), 2):
						var wg: float = fks[i + 1]
						gsum += wg * _centreGround(S, ent, int(fks[i]))
					floorG = gsum / wsum
				lift = fw * (floorG - _here(S, qx, qy, qz))
				if held:
					var most: float = 0.0
					for i in range(0, fks.size(), 2):
						most = maxf(most, _floorLimit(S, ent, int(fks[i]), qx, qy, qz, R))
					lift = clampf(lift, -most, most)
			sum += lift
	_pg = groove   # set last: the flatten above reads the field, which may read the store again
	_pl = lip
	_pb = bowls
	_pf = lift
	_lw = lw
	return sum


## ===================================================================== cracks
## A crack: the path of a knockback slide on paved ground, from planet point a to planet point b, at `intensity` (S.crack's value), `halfWidth` wide. Returns the record's index, or -1 when the store is full.
static func addCrack(S, a: Array, b: Array, intensity: float, halfWidth: float, t: float, owner: int) -> int:
	return _push(S, [KIND_CRACK, a[0], a[1], a[2], b[0], b[1], b[2], intensity, halfWidth, t, owner])


## The crack intensity at a unit direction: the largest of the cracks reaching it, each its intensity inside the half width of its segment, falling smoothly to nothing at twice it. 0 for none.
static func crackAt(S, qx: float, qy: float, qz: float) -> float:
	if int(S.storeN) == 0:
		return 0.0
	var R: float = _R()
	var ent: Dictionary = _index(S)
	var key: int = _key(_box(qx * R), _box(qy * R), _box(qz * R))
	if not ent.grid.has(key):
		return 0.0
	var best: float = 0.0
	for k in ent.grid[key]:
		var o: int = k * STRIDE
		if int(S.store[o]) != KIND_CRACK:
			continue
		var ex: float = S.store[o + 4] - S.store[o + 1]
		var ey: float = S.store[o + 5] - S.store[o + 2]
		var ez: float = S.store[o + 6] - S.store[o + 3]
		var e2: float = ex * ex + ey * ey + ez * ez
		var t: float = 0.0
		if e2 > 1.0e-24:
			t = clampf(((qx - S.store[o + 1]) * ex + (qy - S.store[o + 2]) * ey + (qz - S.store[o + 3]) * ez) / e2, 0.0, 1.0)
		var dx: float = (qx - (S.store[o + 1] + ex * t)) * R
		var dy: float = (qy - (S.store[o + 2] + ey * t)) * R
		var dz: float = (qz - (S.store[o + 3] + ez * t)) * R
		var d: float = sqrt(dx * dx + dy * dy + dz * dz)
		var hw: float = S.store[o + 8]
		if d >= 2.0 * hw:
			continue
		var f: float = 1.0 if d <= hw else 1.0 - (d - hw) / hw
		f = f * f * (3.0 - 2.0 * f)
		best = maxf(best, f * S.store[o + 7])
	return best


## Lays the strip's cracks from the store: S.crack at each column is crackAt at the column's planet point. `pointOfX` is Simulation's map from a strip x to the planet direction on the line now
## (func(x: float) -> [x, y, z]); call it after the line has moved or come to rest. Columns with no crack are set to 0, so cracks that hung in the air at the old line's x are gone. Returns the columns cracked.
static func layCracks(S, pointOfX: Callable) -> int:
	var nc: int = SimConst.NC
	var n: int = 0
	for c in range(nc):
		var q: Array = pointOfX.call((float(c) + 0.5) * SimConst.COL)
		var v: float = crackAt(S, q[0], q[1], q[2])
		S.crack[c] = v
		if v > 0.0:
			n += 1
	return n


static func count(S) -> int:
	return int(S.storeN)


## ===================================================================== scorch
## A beam sample's burn and groove: planet point, half width, target depth, burn intensity. S.scorch at a column is the largest intensity x (1 - u^2) over the samples (u: distance over half width); the groove is
## the deepest of -depth x (1 - u^2)^2, never summed (a groove is never deeper than its target however often a beam crosses it), and the ground is the lower of the craters' sum and the groove.
## A sample that a recent one already covers (within a quarter of its half width, no weaker) is not added: a beam holds one sample's worth of record for a stationary strike, not one a tick.
static func addScorch(S, q: Array, hw: float, depth: float, inten: float, t: float, owner: int) -> int:
	var n: int = int(S.storeN)
	var R: float = _R()
	for back in range(1, mini(n, 8) + 1):
		var o: int = (n - back) * STRIDE
		if int(S.store[o]) != KIND_SCORCH:
			continue
		var dx: float = (q[0] - S.store[o + 1]) * R
		var dy: float = (q[1] - S.store[o + 2]) * R
		var dz: float = (q[2] - S.store[o + 3]) * R
		if sqrt(dx * dx + dy * dy + dz * dz) <= 0.25 * hw and S.store[o + 4] >= hw * 0.99 and S.store[o + 5] >= depth * 0.99 and S.store[o + 6] >= inten * 0.99:
			return n - back
	return _push(S, [KIND_SCORCH, q[0], q[1], q[2], hw, depth, inten, t, owner])


## Scorch at a unit direction: [burn intensity, groove depth (<= 0)] from the samples that reach it.
static func scorchAt(S, qx: float, qy: float, qz: float) -> Array:
	if int(S.storeN) == 0:
		return [0.0, 0.0]
	var R: float = _R()
	var ent: Dictionary = _index(S)
	var key: int = _key(_box(qx * R), _box(qy * R), _box(qz * R))
	var burn: float = 0.0
	var groove: float = 0.0
	if ent.grid.has(key):
		for k in ent.grid[key]:
			var o: int = k * STRIDE
			if int(S.store[o]) != KIND_SCORCH:
				continue
			var dx: float = (qx - S.store[o + 1]) * R
			var dy: float = (qy - S.store[o + 2]) * R
			var dz: float = (qz - S.store[o + 3]) * R
			var u: float = sqrt(dx * dx + dy * dy + dz * dz) / S.store[o + 4]
			if u >= 1.0:
				continue
			var t: float = 1.0 - u * u
			burn = maxf(burn, S.store[o + 6] * t)
			groove = minf(groove, -S.store[o + 5] * t * t)
	return [burn, groove]


## Lays the strip's burn marks from the store (S.scorch at each column), as layCracks does for cracks. Returns the columns burnt.
static func layScorch(S, pointOfX: Callable) -> int:
	var nc: int = SimConst.NC
	var n: int = 0
	for c in range(nc):
		var q: Array = pointOfX.call((float(c) + 0.5) * SimConst.COL)
		var v: float = scorchAt(S, q[0], q[1], q[2])[0]
		S.scorch[c] = v
		if v > 0.0:
			n += 1
	return n


## ===================================================================== trenches
## The groove a knockback slide cuts along its path (WorldCrater.carveSegment): from planet point a to b, `depth` deep (a target, never exceeded), `halfWidth` wide. The ground is the lower of the craters' sum and the
## deepest trench or scorch groove there (heightDelta). Returns the record's index, or -1 when the store is full.
## lip: the height of the raised bank at its edge (0: none, as ever); water: the level its water stands at (WorldFill.levelForSegment), or DRY.
static func addTrench(S, a: Array, b: Array, depth: float, halfWidth: float, t: float, owner: int, lip: float = 0.0, water: float = DRY) -> int:
	var sg: Array = WorldGlobe.settleGroove(depth, halfWidth)   # a groove on the planet is never a wall: widened to the angle of repose (craters.json globe.repose)
	depth = sg[0]
	halfWidth = sg[1]
	return _push(S, [KIND_TRENCH, a[0], a[1], a[2], b[0], b[1], b[2], depth, halfWidth, t, owner, lip, 0.0, 0.0, water, -1.0])


## A directed beam groove from planet point a to b (KIND_SCAR): the same groove as a trench (depth cut to its target, never summed), `halfWidth` wide. Nothing writes one yet (terrain step 3).
static func addScar(S, a: Array, b: Array, depth: float, halfWidth: float, t: float, owner: int, lip: float = 0.0, water: float = DRY) -> int:
	var sg: Array = WorldGlobe.settleGroove(depth, halfWidth)
	depth = sg[0]
	halfWidth = sg[1]
	return _push(S, [KIND_SCAR, a[0], a[1], a[2], b[0], b[1], b[2], depth, halfWidth, t, owner, lip, 0.0, 0.0, water, -1.0])


## A rubble cone at planet point p (KIND_HEAP): `height` at the centre falling to nothing at `radius`, held to a slope of 1 in 1 (the cone is height x (1 - u^2)^2, steepest at 1.54 height / radius). Nothing writes one yet (step 5).
static func addHeap(S, p: Array, radius: float, height: float, t: float, owner: int) -> int:
	return _push(S, [KIND_HEAP, p[0], p[1], p[2], radius, minf(height, radius / 1.54), 0.0, 0.0, t, 0.0, 3.0, owner, 0.0, 0.0, DRY, -1.0])


## A merged mark (KIND_MERGE): a bowl standing for older small marks (step 6); read as a crater.
static func addMerge(S, p: Array, r: float, depth: float, rim: float, t: float) -> int:
	return _push(S, [KIND_MERGE, p[0], p[1], p[2], r, depth, rim, 0.0, t, 0.0, 3.0, -1.0, 0.0, 0.0, DRY, -1.0])


## The index of the newest crater a blow at unit direction (qx, qy, qz) repeats: an impact crater (not superseded) whose centre is within `frac` of its own radius of the point, or -1.
static func recentImpact(S, qx: float, qy: float, qz: float, frac: float) -> int:
	if int(S.storeN) == 0:
		return -1
	var R: float = _R()
	var ent: Dictionary = _index(S)
	var key: int = _key(_box(qx * R), _box(qy * R), _box(qz * R))
	if not ent.grid.has(key):
		return -1
	var best: int = -1
	for k in ent.grid[key]:
		var o: int = k * STRIDE
		if int(S.store[o]) != KIND_CRATER or int(S.store[o + 10]) != 0 or ent.sup.has(k) or k <= best:
			continue
		var dx: float = (qx - S.store[o + 1]) * R
		var dy: float = (qy - S.store[o + 2]) * R
		var dz: float = (qz - S.store[o + 3]) * R
		if sqrt(dx * dx + dy * dy + dz * dz) <= frac * S.store[o + 4]:
			best = k
	return best


## A record's centre (for a segment, its start) and its radius (a crater's, a trench's half width).
static func centreOf(S, k: int) -> Array:
	var o: int = k * STRIDE
	return [S.store[o + 1], S.store[o + 2], S.store[o + 3]]


static func radiusOf(S, k: int) -> float:
	var o: int = k * STRIDE
	return S.store[o + 8] if int(S.store[o]) == KIND_TRENCH or int(S.store[o]) == KIND_SCAR else S.store[o + 4]


static func repeatsOf(S, k: int) -> int:
	return int(S.store[k * STRIDE + O_REP])


static func depthOf(S, k: int) -> float:
	return S.store[k * STRIDE + 5]


static func rimOf(S, k: int) -> float:
	return S.store[k * STRIDE + 6]


## The hole a blow of bowl radius r at unit direction (qx, qy, qz) lands in: of the crater bowls (not superseded) that hold the point, or whose centre the blow's own bowl holds, the one with the most earth
## out of it (r^2 x depth; the newer of two equal). -1 for none.
static func bowlToWiden(S, qx: float, qy: float, qz: float, r: float) -> int:
	if int(S.storeN) == 0:
		return -1
	var R: float = _R()
	var ent: Dictionary = _index(S)
	var key: int = _key(_box(qx * R), _box(qy * R), _box(qz * R))
	if not ent.grid.has(key):
		return -1
	var best: int = -1
	var most: float = 0.0
	for k in ent.grid[key]:
		var o: int = k * STRIDE
		var kind: int = int(S.store[o])
		if (kind != KIND_CRATER and kind != KIND_MERGE) or ent.sup.has(k):
			continue
		var dx: float = (qx - S.store[o + 1]) * R
		var dy: float = (qy - S.store[o + 2]) * R
		var dz: float = (qz - S.store[o + 3]) * R
		if sqrt(dx * dx + dy * dy + dz * dz) > maxf(S.store[o + 4], r):
			continue
		var v: float = S.store[o + 4] * S.store[o + 4] * S.store[o + 5]
		if v > most or (v == most and k > best):
			most = v
			best = k
	return best


## The level record k's water stands at, or DRY.
static func waterOf(S, k: int) -> float:
	return S.store[k * STRIDE + O_WATER]


## True when another record supersedes record k.
static func superseded(S, k: int) -> bool:
	return _index(S).sup.has(k)


## The records whose reach touches the unit direction (their indices, in order, the superseded ones left out): what is under a point, for the water's level and a check's reading.
static func at(S, qx: float, qy: float, qz: float) -> PackedInt32Array:
	var out := PackedInt32Array()
	if int(S.storeN) == 0:
		return out
	var R: float = _R()
	var ent: Dictionary = _index(S)
	var key: int = _key(_box(qx * R), _box(qy * R), _box(qz * R))
	if not ent.grid.has(key):
		return out
	for k in ent.grid[key]:
		if not ent.sup.has(k):
			out.append(k)
	return out


## The trench groove at a unit direction (<= 0): -depth x the smoothed fall-off over the half width, the deepest of the trenches reaching it.
## The deepest crater hole that reaches the unit direction: the deepest, by its own depth, of the craters whose bowl or lip is here (within 1.3 radii), or the
## bowls' cut at the point where craters dug into each other go deeper. 0 outside every hole. Read only (WorldContact: how a throw along the ground meets a hole).
static func holeAt(S, qx: float, qy: float, qz: float) -> float:
	if int(S.storeN) == 0:
		return 0.0
	var R: float = _R()
	var ent: Dictionary = _index(S)
	var key: int = _key(_box(qx * R), _box(qy * R), _box(qz * R))
	if not ent.grid.has(key):
		return 0.0
	var best: float = 0.0
	for k in ent.grid[key]:
		var o: int = k * STRIDE
		var kd: int = int(S.store[o])
		if (kd != KIND_CRATER and kd != KIND_MERGE) or ent.sup.has(k):
			continue
		var dx: float = (qx - S.store[o + 1]) * R
		var dy: float = (qy - S.store[o + 2]) * R
		var dz: float = (qz - S.store[o + 3]) * R
		if sqrt(dx * dx + dy * dy + dz * dz) < 1.3 * S.store[o + 4]:
			best = maxf(best, S.store[o + 5])
	if best > 0.0:
		best = maxf(best, -cratersAt(S, qx, qy, qz))
	return best


## What the craters alone have moved the ground at a unit direction: their bowls and rims, and a level floor's cut where one holds (heightDelta less heaps,
## scorch and grooves). Read only.
static func cratersAt(S, qx: float, qy: float, qz: float) -> float:
	_scan(S, qx, qy, qz, -1)
	return _pb + _pf


static func trenchAt(S, qx: float, qy: float, qz: float) -> float:
	if int(S.storeN) == 0:
		return 0.0
	var R: float = _R()
	var ent: Dictionary = _index(S)
	var key: int = _key(_box(qx * R), _box(qy * R), _box(qz * R))
	if not ent.grid.has(key):
		return 0.0
	var best: float = 0.0
	for k in ent.grid[key]:
		var o: int = k * STRIDE
		if int(S.store[o]) != KIND_TRENCH:
			continue
		best = minf(best, _trench(S, o, qx, qy, qz, R))
	return best


static func _trench(S, o: int, qx: float, qy: float, qz: float, R: float) -> float:
	var ex: float = S.store[o + 4] - S.store[o + 1]
	var ey: float = S.store[o + 5] - S.store[o + 2]
	var ez: float = S.store[o + 6] - S.store[o + 3]
	var e2: float = ex * ex + ey * ey + ez * ez
	var t: float = 0.0
	if e2 > 1.0e-24:
		t = clampf(((qx - S.store[o + 1]) * ex + (qy - S.store[o + 2]) * ey + (qz - S.store[o + 3]) * ez) / e2, 0.0, 1.0)
	var dx: float = (qx - (S.store[o + 1] + ex * t)) * R
	var dy: float = (qy - (S.store[o + 2] + ey * t)) * R
	var dz: float = (qz - (S.store[o + 3] + ez * t)) * R
	var u: float = sqrt(dx * dx + dy * dy + dz * dz) / S.store[o + 8]
	if u >= 1.0:
		return 0.0
	var s: float = 1.0 - u * u
	return -S.store[o + 7] * s * s


## The raised bank at the edge of a groove (a trench's or a scar's lip slot): `lip` high on a ring from 0.85 to 1.6 half widths from the segment, a parabola with its crest at 1.225 half widths.
static func _lip(S, o: int, qx: float, qy: float, qz: float, R: float) -> float:
	var ex: float = S.store[o + 4] - S.store[o + 1]
	var ey: float = S.store[o + 5] - S.store[o + 2]
	var ez: float = S.store[o + 6] - S.store[o + 3]
	var e2: float = ex * ex + ey * ey + ez * ez
	var t: float = 0.0
	if e2 > 1.0e-24:
		t = clampf(((qx - S.store[o + 1]) * ex + (qy - S.store[o + 2]) * ey + (qz - S.store[o + 3]) * ez) / e2, 0.0, 1.0)
	var dx: float = (qx - (S.store[o + 1] + ex * t)) * R
	var dy: float = (qy - (S.store[o + 2] + ey * t)) * R
	var dz: float = (qz - (S.store[o + 3] + ez * t)) * R
	var u: float = sqrt(dx * dx + dy * dy + dz * dz) / S.store[o + 8]
	if u <= 0.85 or u >= 1.6:
		return 0.0
	var w: float = (u - 0.85) / 0.75
	return S.store[o + O_LIP] * 4.0 * w * (1.0 - w)


## The distance in units from the unit direction to a segment record's line (a trench's or a scar's A to B).
static func _segDist(S, o: int, qx: float, qy: float, qz: float, R: float) -> float:
	var ex: float = S.store[o + 4] - S.store[o + 1]
	var ey: float = S.store[o + 5] - S.store[o + 2]
	var ez: float = S.store[o + 6] - S.store[o + 3]
	var e2: float = ex * ex + ey * ey + ez * ez
	var t: float = 0.0
	if e2 > 1.0e-24:
		t = clampf(((qx - S.store[o + 1]) * ex + (qy - S.store[o + 2]) * ey + (qz - S.store[o + 3]) * ez) / e2, 0.0, 1.0)
	var dx: float = (qx - (S.store[o + 1] + ex * t)) * R
	var dy: float = (qy - (S.store[o + 2] + ey * t)) * R
	var dz: float = (qz - (S.store[o + 3] + ez * t)) * R
	return sqrt(dx * dx + dy * dy + dz * dz)


## True when the unit direction is inside record k's hole: within a crater's lip, or within a groove's half width of its line.
static func _inside(S, k: int, qx: float, qy: float, qz: float, R: float) -> bool:
	var o: int = k * STRIDE
	var kd: int = int(S.store[o])
	if kd == KIND_TRENCH or kd == KIND_SCAR:
		return _segDist(S, o, qx, qy, qz, R) < S.store[o + 8]
	if kd == KIND_CRATER or kd == KIND_MERGE:
		var dx: float = (qx - S.store[o + 1]) * R
		var dy: float = (qy - S.store[o + 2]) * R
		var dz: float = (qz - S.store[o + 3]) * R
		return sqrt(dx * dx + dy * dy + dz * dz) < S.store[o + 4]
	return false


## A wet hole within a big river's banks stands at the river's own surface at the water's edge, coming across the bank to `lv`, the level its record holds, where the bank ends; rounded down to whole steps and never
## under the sea (docs/world/river-holes.md). Anywhere else: `lv`. The river falls along its course, so a hole holds a row of short pools. A pure function of the river records, the record's level and the point.
static func _riverLevel(S, lv: float, qx: float, qy: float, qz: float) -> float:
	if not riverSteps or lv <= DRY * 0.5 or S.fieldRecs.is_empty() or not WorldRivers.enabled():
		return lv
	var hit: Array = WorldWaterRec.majorPick(WorldWaterRec.near(S, qx, qy, qz), qx, qy, qz)
	if hit.is_empty():
		return lv
	var top: float = float(hit[2])
	top += (lv - top) * clampf(float(hit[0]) / (WorldWaterRec.CREST + float(hit[5])), 0.0, 1.0)   # past the water's edge: across the bank to its own level
	if WorldFill.K_RIVER_STEP > 0.0:
		top = floor(top / WorldFill.K_RIVER_STEP) * WorldFill.K_RIVER_STEP
	return maxf(top, WorldWater.SEA_LEVEL)


static var riverSteps: bool = true   # (a check's negative control gives each hole its one flat level again)


## The level the water stands at in the holes that reach the unit direction (the highest of the records there that hold water), or DRY. A record holds water if WorldFill.floodLevelFor found a source when it
## was made, or if a later record holding water touched it (_spread). This is where the water ends up: what is drawn. What the rules read is waterNowAt.
static func waterLevelAt(S, qx: float, qy: float, qz: float) -> float:
	if int(S.storeN) == 0:
		return DRY
	var R: float = _R()
	var ent: Dictionary = _index(S)
	var key: int = _key(_box(qx * R), _box(qy * R), _box(qz * R))
	if not ent.grid.has(key):
		return DRY
	var best: float = DRY
	for k in ent.grid[key]:
		var lv: float = _level(S, ent, k)
		if lv <= DRY * 0.5 or ent.sup.has(k) or lv <= best:
			continue
		if _inside(S, k, qx, qy, qz, R):
			best = lv
	return _riverLevel(S, best, qx, qy, qz)


## Which newer record changed which older one's water: [newer, older] pairs, in the newer records' order, for the picture to redraw the older. The index's own list: read it, never change it. It only grows while the
## records only grow; whenever the index is built again (a rollback among other things) it is another Array, so a caller that kept the last one tells by is_same() and reads the whole of the new one. Not state:
## it is worked out from the records, and joins neither the snapshot nor the hash. A superseded record can be named.
static func waterMoves(S) -> Array:
	return NONE if int(S.storeN) == 0 else _index(S).moves


## The level the water stands at there now: a pool rises to its level over the run-in's time (WorldFill.riseTime) from the tick its water came.
static func waterNowAt(S, qx: float, qy: float, qz: float) -> float:
	if int(S.storeN) == 0:
		return DRY
	var R: float = _R()
	var ent: Dictionary = _index(S)
	var key: int = _key(_box(qx * R), _box(qy * R), _box(qz * R))
	if not ent.grid.has(key):
		return DRY
	var best: float = DRY
	var rest: float = DRY   # the level the water will stand at there when it has risen
	for k in ent.grid[key]:
		var lv: float = _level(S, ent, k)
		if lv <= DRY * 0.5 or ent.sup.has(k) or not _inside(S, k, qx, qy, qz, R):
			continue
		rest = maxf(rest, lv)
		if lv <= best:
			continue
		if float(S.T) < float(ent.until):
			var w: Array = _rise(S, ent, k)   # [from, depth, start time, seconds]
			var f: float = clampf((float(S.T) - float(w[2])) / float(w[3]), 0.0, 1.0)
			if f < 1.0:
				lv = float(w[0]) + float(w[1]) * f
		if lv > best:
			best = lv
	if best <= DRY * 0.5:
		return best
	return _riverLevel(S, rest, qx, qy, qz) - (rest - best)   # in a river's banks: the same way still to rise, below the river's level there


## Is any pool still rising? While one is, a memo of water depth is stale (SimField reads it fresh).
static func risingNow(S) -> bool:
	return int(S.storeN) > 0 and float(S.T) < float(_index(S).until)


static func _level(S, ent: Dictionary, k: int) -> float:
	var e = ent.eff.get(k)   # water that came later, or that drained
	return float(S.store[k * STRIDE + O_WATER]) if e == null else float(e[0])


static func _born(S, k: int) -> float:
	var kind: int = int(S.store[k * STRIDE])
	return S.store[k * STRIDE + (9 if kind == KIND_TRENCH or kind == KIND_SCAR else 8)]


## Record k's line (a crater: its centre twice), its radius or half width, and its dug depth.
static func _shape(S, k: int) -> Array:
	var o: int = k * STRIDE
	var kind: int = int(S.store[o])
	if kind == KIND_TRENCH or kind == KIND_SCAR:
		return [[S.store[o + 1], S.store[o + 2], S.store[o + 3]], [S.store[o + 4], S.store[o + 5], S.store[o + 6]], S.store[o + 8], S.store[o + 7]]
	var c: Array = [S.store[o + 1], S.store[o + 2], S.store[o + 3]]
	return [c, c, S.store[o + 4], S.store[o + 5]]


## Record n holds water: the dry holes dug before it that it touches take it in, and those they touch (down a trench, out of a hole it breaks into), each no higher than its own lip. Joined water stands at one level
## (24 December): water that n's touches and that stands higher drains to n's, and n itself settles at the lowest water it breaks into, so a cut from the sea leaves no piece standing at the old level. Only water
## the planet itself holds up (a lake's bed, a river's channel) keeps its own. A pure function of the records in their order, so it is the same after a rollback.
static func _spread(S, ent: Dictionary, n: int, changed = null) -> void:
	_keep(ent, n, "moved", n)
	ent.moved[n] = true
	var t0: float = _born(S, n)
	var until: float = t0 + _riseBound(S, n)
	var at: float = _level(S, ent, n)
	if drainJoined and not _fed(S, n, at):
		var low: float = at
		for k in _touching(S, ent, n):
			if k >= n or ent.sup.has(k):
				continue
			var h: float = _level(S, ent, k)
			if h > DRY * 0.5 and h < low - 1.0:
				low = h
		if low < at:
			_keep(ent, n, "eff", n)
			ent.eff[n] = [low, t0, at]
			ent.rise.erase(n)
			at = low
	var stack: Array = [[n, at, true]]   # [record, level, whether the level is a water's own (a hole's lip that holds it lower drains no one)]
	while not stack.is_empty():
		var cur: Array = stack.pop_back()
		for k in _touching(S, ent, int(cur[0])):
			if k >= n or ent.sup.has(k):
				continue
			var held: float = _level(S, ent, k)
			var sea: bool = float(cur[1]) == WorldWater.SEA_LEVEL
			if held > DRY * 0.5 and held > float(cur[1]) + 1.0 and (sea or bool(cur[2])):
				var drains: bool = drainJoined and not _fed(S, k, held)
				if not drainJoined and sea and held > WorldWater.SEA_LEVEL + 1.0:
					var s: Array = _shape(S, k)
					drains = held <= WorldFill.tableWater(S, s[0], s[1]) + 1.0   # (as it was: only a pool of its own ground water)
				if drains:
					_note(ent, changed, k, held, n)
					_keep(ent, n, "eff", k)
					ent.eff[k] = [float(cur[1]), t0, held]
					ent.rise.erase(k)
					until = maxf(until, t0 + _riseBound(S, k))
					stack.append([k, float(cur[1]), cur[2]])
					continue
			if S.store[k * STRIDE + O_WATER] > DRY * 0.5:
				continue
			var had = ent.eff.get(k)
			if had != null and float(had[0]) >= float(cur[1]) - 1.0:
				continue
			var w: Array = _shape(S, k)
			var lv: float = minf(float(cur[1]), WorldFill.lipLevel(S, w[0], w[1], float(w[2])))
			if had != null and lv <= float(had[0]) + 1.0:
				continue
			_note(ent, changed, k, DRY if had == null else float(had[0]), n)
			_keep(ent, n, "eff", k)
			ent.eff[k] = [lv, t0, DRY if had == null else float(had[0])]
			ent.rise.erase(k)
			until = maxf(until, t0 + _riseBound(S, k))
			stack.append([k, lv, bool(cur[2]) and lv >= float(cur[1]) - 1.0])
	if until > float(ent.until):
		_keep(ent, n, "until", 0)
	ent.until = maxf(float(ent.until), until)


## An older record whose water this spread changes: kept for the moving list, and (once a spread, the surface it had before it) for the cue.
## Before record `by` writes one of the water's tables: what stood there, so a rewind past `by` can put it back.
static func _keep(ent: Dictionary, by: int, what: String, k: int) -> void:
	if not ent.has("undo") or (what == "moved" and ent.moved.has(k)):   # (a mark that stands already changes nothing)
		return
	var was = ent.until if what == "until" else ent[what].get(k)
	ent.undo.append([by, what, k, was])
	if ent.undo.size() > undoCap:   # the older half goes
		var half: int = ent.undo.size() / 2
		ent.floor = int(ent.undo[half - 1][0]) + 1
		ent.undo = ent.undo.slice(half)


## Takes back what records m and on did to the water's tables, newest first.
static func _unwater(ent: Dictionary, m: int) -> void:
	var kept: int = ent.moves.size()   # (written in record order: no log needed)
	while kept > 0 and int(ent.moves[kept - 1][0]) >= m:
		kept -= 1
	if kept < ent.moves.size():
		ent.moves = ent.moves.slice(0, kept)   # another Array: a reader of waterMoves may go by the Array itself
	var log: Array = ent.undo
	while not log.is_empty() and int(log.back()[0]) >= m:
		var e: Array = log.pop_back()
		if e[1] == "until":
			ent.until = e[3]
		elif e[3] == null:
			ent[e[1]].erase(e[2])
		else:
			ent[e[1]][e[2]] = e[3]


static func _note(ent: Dictionary, changed, k: int, was: float, by: int) -> void:
	_keep(ent, by, "moved", k)
	ent.moved[k] = true
	if ent.noted.get(k, -1) != by:   # (waterMoves: once for each newer record and older one, one look however many a record changes)
		_keep(ent, by, "noted", k)
		ent.noted[k] = by
		ent.moves.append([by, k])
	if changed != null and not changed.any(func(c): return c[0] == k):
		changed.append([k, was])


## Whether the planet's own water holds record k up at level `lv`: a lake, a river or the sea stands that high over its line's middle.
static func _fed(S, k: int, lv: float) -> bool:
	var v: Array = _shape(S, k)
	var a: Array = v[0]
	var b: Array = v[1]
	var m: Array = a if a == b else WorldPlanet._unit([a[0] + b[0], a[1] + b[1], a[2] + b[2]])
	# a big river holds no piece at a level of its own: within its banks its water is read point by point (_riverLevel), so joined pieces settle at one level and meet it there
	if riverSteps and lv != WorldWater.SEA_LEVEL and WorldRivers.enabled() and not WorldWaterRec.majorPick(WorldWaterRec.near(S, m[0], m[1], m[2]), m[0], m[1], m[2]).is_empty():
		return false
	return float(WorldFill._at(S, m, 1)[1]) >= lv - 1.0


const NONE: Array = []   # what rising() gives when nothing moves
static var drainJoined: bool = true   # (a check's negative control puts the old draining back)


const RISE_OVER: float = 600.0   # a pool may stand this much deeper than the hole was dug (ground already under the sea) and still rise at its own pace


static func _riseBound(S, k: int) -> float:
	var w: Array = _shape(S, k)
	return WorldFill.riseTime(float(w[3]) + RISE_OVER, float(w[2]))


## [from, depth, start, seconds] of record k's rise: from its floor (or from the water already there) to its level; a pool that drains falls the same way (depth under 0).
static func _rise(S, ent: Dictionary, k: int) -> Array:
	var w = ent.rise.get(k)
	if w != null:
		return w
	var level: float = _level(S, ent, k)
	var shape: Array = _shape(S, k)
	var e = ent.eff.get(k)
	var t0: float = _born(S, k) if e == null else float(e[1])
	var m: Array = shape[0]
	if shape[0] != shape[1]:
		var a: Array = shape[0]
		var b: Array = shape[1]
		m = WorldPlanet._unit([a[0] + b[0], a[1] + b[1], a[2] + b[2]])
	var floor_: float = _fieldH(S, m[0], m[1], m[2]) - float(shape[3])
	var sk: int = int(S.store[k * STRIDE + O_SUP])
	if sk >= 0 and _level(S, ent, sk) > DRY * 0.5:
		floor_ = maxf(floor_, _level(S, ent, sk))   # the crater it grew from held water: it rises from there
	if e != null and float(e[2]) > level:
		var fall: float = float(e[2]) - level
		w = [float(e[2]), -fall, t0, maxf(1.0e-3, WorldFill.riseTime(fall, float(shape[2])))]
		ent.rise[k] = w
		return w
	if e != null and float(e[2]) > DRY * 0.5:
		floor_ = maxf(floor_, float(e[2]))
	var deep: float = clampf(level - floor_, 0.0, float(shape[3]) + RISE_OVER)
	w = [level - deep, deep, t0, maxf(1.0e-3, WorldFill.riseTime(deep, float(shape[2])))]
	ent.rise[k] = w
	return w


## The holes whose water is still moving, in record order (docs/world/pending/joined-water/README.md: the names Rendering builds against): [{rec, a, b, r, from, to, t0, secs}]. The surface of one now is
## lerp(from, to, clamp((S.T - t0) / secs, 0, 1)), what waterNowAt reads for it. Read only; with nothing moving it gives the shared empty NONE and allocates nothing.
static func rising(S) -> Array:
	if int(S.storeN) == 0:
		return NONE
	var ent: Dictionary = _index(S)
	if float(S.T) >= float(ent.until):
		return NONE
	var recs: Array = ent.moved.keys()
	recs.sort()
	var out: Array = []
	for k in recs:
		if ent.sup.has(k) or _level(S, ent, k) <= DRY * 0.5:
			continue
		var w: Array = _rise(S, ent, k)   # [from, depth, start, seconds]
		if absf(float(w[1])) < 0.5 or float(S.T) >= float(w[2]) + float(w[3]):
			continue
		var shape: Array = _shape(S, k)
		out.append({"rec": int(k), "a": shape[0].duplicate(), "b": shape[1].duplicate(), "r": float(shape[2]), "from": float(w[0]), "to": float(w[0]) + float(w[1]), "t0": float(w[2]), "secs": float(w[3])})
	return out


## The cue for an older hole whose water a new mark has just changed: water_level (the fields in the README above). was: the surface it held before, or DRY.
static func _cueLevel(S, ent: Dictionary, k: int, was: float) -> void:
	var w: Array = _rise(S, ent, k)
	var level: float = _level(S, ent, k)
	var shape: Array = _shape(S, k)
	var a: Array = shape[0]
	var m: Array = a if a == shape[1] else WorldPlanet._unit([a[0] + shape[1][0], a[1] + shape[1][1], a[2] + shape[1][2]])
	SimField.strip(S, m[0], m[1], m[2])
	var e := SimFx._ev(S, "water_level")
	e.n = k
	e.x = SimField.sx
	e.z = SimField.sz
	e.r = float(shape[2])
	e.y = level
	e.y1 = was
	e.amount = absf(float(w[1]))
	e.dur = float(w[3])
	e.cause = "drain" if was > level else "fill"
	if e.cause == "fill":
		_douse(S, k)


## Record n's water over burnt ground (WorldFill.douse), along the strip from one end of its hole to the other.
static func _douse(S, n: int) -> void:
	var shape: Array = _shape(S, n)
	SimField.strip(S, shape[0][0], shape[0][1], shape[0][2])
	var x0: float = SimField.sx
	SimField.strip(S, shape[1][0], shape[1][1], shape[1][2])
	var along: float = SimWrap.sdx(x0, SimField.sx)
	WorldFill.douse(S, SimWrap.wrap(x0 + 0.5 * along), 0.5 * absf(along) + float(shape[2]))


## The records whose holes touch record n's (their reaches closer than the two radii together), in the grid's order.
static func _touching(S, ent: Dictionary, n: int) -> Array:
	var R: float = _R()
	var w: Array = _shape(S, n)
	var a: Array = w[0]
	var b: Array = w[1]
	var r: float = w[2]
	var out: Array = []
	var seen: Dictionary = {n: true}
	for ix in range(_box(minf(a[0], b[0]) * R - r), _box(maxf(a[0], b[0]) * R + r) + 1):
		for iy in range(_box(minf(a[1], b[1]) * R - r), _box(maxf(a[1], b[1]) * R + r) + 1):
			for iz in range(_box(minf(a[2], b[2]) * R - r), _box(maxf(a[2], b[2]) * R + r) + 1):
				var key: int = _key(ix, iy, iz)
				if not ent.grid.has(key):
					continue
				for k in ent.grid[key]:
					if seen.has(k):
						continue
					seen[k] = true
					var kind: int = int(S.store[k * STRIDE])
					if kind != KIND_CRATER and kind != KIND_MERGE and kind != KIND_TRENCH and kind != KIND_SCAR:
						continue
					var v: Array = _shape(S, k)
					var d: float = minf(minf(_toLine(a, b, v[0], R), _toLine(a, b, v[1], R)), minf(_toLine(v[0], v[1], a, R), _toLine(v[0], v[1], b, R)))
					if d < r + float(v[2]):
						out.append(k)
	return out


## The distance in units from unit direction p to the line a to b.
static func _toLine(a: Array, b: Array, p: Array, R: float) -> float:
	var ex: float = b[0] - a[0]
	var ey: float = b[1] - a[1]
	var ez: float = b[2] - a[2]
	var e2: float = ex * ex + ey * ey + ez * ez
	var t: float = 0.0
	if e2 > 1.0e-24:
		t = clampf(((p[0] - a[0]) * ex + (p[1] - a[1]) * ey + (p[2] - a[2]) * ez) / e2, 0.0, 1.0)
	var dx: float = (p[0] - (a[0] + ex * t)) * R
	var dy: float = (p[1] - (a[1] + ey * t)) * R
	var dz: float = (p[2] - (a[2] + ez * t)) * R
	return sqrt(dx * dx + dy * dy + dz * dz)


## The sea's level if any water it overlaps is the sea's (the sea wins: a pool it reaches drains, _spread); else the level of the highest water held by a record whose hole overlaps a new one of radius `radius` at unit direction q (their reaches closer than the two radii together), or DRY: a trench cut on from a flooded one, or a bowl dug in a flooded crater, takes its level.
static func overlappingWater(S, q: Array, radius: float) -> float:
	if int(S.storeN) == 0:
		return DRY
	var R: float = _R()
	var ent: Dictionary = _index(S)
	var best: float = DRY
	var sea: bool = false
	var seen: Dictionary = {}
	var cx: float = q[0] * R
	var cy: float = q[1] * R
	var cz: float = q[2] * R
	for ix in range(_box(cx - radius), _box(cx + radius) + 1):
		for iy in range(_box(cy - radius), _box(cy + radius) + 1):
			for iz in range(_box(cz - radius), _box(cz + radius) + 1):
				var key: int = _key(ix, iy, iz)
				if not ent.grid.has(key):
					continue
				for k in ent.grid[key]:
					if seen.has(k):
						continue
					seen[k] = true
					var o: int = k * STRIDE
					var lv: float = _level(S, ent, k)
					if lv <= DRY * 0.5 or ent.sup.has(k) or (lv <= best and lv != WorldWater.SEA_LEVEL):
						continue
					var d: float = _segDist(S, o, q[0], q[1], q[2], R) if (int(S.store[o]) == KIND_TRENCH or int(S.store[o]) == KIND_SCAR) else _chord(S, o, q, R)
					if d < radius + radiusOf(S, k):
						sea = sea or lv == WorldWater.SEA_LEVEL
						best = maxf(best, lv)
	return WorldWater.SEA_LEVEL if sea else best


static func _chord(S, o: int, q: Array, R: float) -> float:
	var dx: float = (q[0] - S.store[o + 1]) * R
	var dy: float = (q[1] - S.store[o + 2]) * R
	var dz: float = (q[2] - S.store[o + 3]) * R
	return sqrt(dx * dx + dy * dy + dz * dz)


## The field's own ground at a unit direction, as SimField reads it before the store (the field and World's records, the finest level): what a level floor is measured against. Pure in the planet and the records.
static func _fieldH(S, qx: float, qy: float, qz: float) -> float:
	var P: WorldPlanet.Planet = WorldPlanet.make(int(S.planetRing.seed))
	var F = WorldField.of(P)
	var mine: float = SimField.hereGround(S, F, qx, qy, qz)   # a column being read keeps it (Simulation's memo); NAN: any other point
	if not is_nan(mine):
		return mine
	WorldField.sample(F, qx, qy, qz, 1)
	var h: float = F.oh
	if not S.fieldRecs.is_empty():
		h = WorldField.applyRecords(S, qx, qy, qz, h)
	return h


## The ground at crater k's centre before the store (memoised in the derived index: a pure function of the record and the field, so a rebuild finds the same number).
## craters.json globe.flattenHeld: how far crater k's level floor may cut (or raise) the ground at a point. Letting go of the floor may steepen the ground no further than the repose slope,
## or by flattenSpare where the hill there is already steeper: that allowance, times the distance in from where the floor's hold ends. The hill's slope is the bare ground's across the
## band the floor lets go in (from the radius to flattenFade radii), read on eight bearings once a crater and blended by the point's own bearing.
static func _floorLimit(S, ent: Dictionary, k: int, qx: float, qy: float, qz: float, R: float) -> float:
	var o: int = k * STRIDE
	var vx: float = qx - S.store[o + 1]
	var vy: float = qy - S.store[o + 2]
	var vz: float = qz - S.store[o + 3]
	var left: float = WorldCraters.globeFlattenFade() * S.store[o + 4] - sqrt(vx * vx + vy * vy + vz * vz) * R
	if left <= 0.0:
		return 0.0
	var ring: PackedFloat64Array = _hillRing(S, ent, k)
	var a: float = vx * ring[0] + vy * ring[1] + vz * ring[2]
	var b: float = vx * ring[3] + vy * ring[4] + vz * ring[5]
	var bears: Array = WorldGlobe.bearings()
	var wsum: float = 0.0
	var sum: float = 0.0
	for i in range(8):
		var w: float = maxf(0.0, a * float(bears[i][0]) + b * float(bears[i][1]))
		w *= w
		w *= w
		wsum += w
		sum += w * ring[6 + i]
	var hill: float = sum / wsum if wsum > 0.0 else 0.0
	return maxf(WorldCraters.globeFlattenSpare(), WorldCraters.globeRepose() - hill) * left


## [the two unit vectors across crater k's centre, then the bare ground's slope on each of the eight bearings across the band the floor lets go in], kept with the index like the centre's ground.
static func _hillRing(S, ent: Dictionary, k: int) -> PackedFloat64Array:
	var hr: Dictionary = ent.get("hr", {})
	if not ent.has("hr"):
		ent["hr"] = hr
	if hr.has(k):
		return hr[k]
	var o: int = k * STRIDE
	var q: Array = [S.store[o + 1], S.store[o + 2], S.store[o + 3]]
	var r: float = S.store[o + 4]
	var fade: float = WorldCraters.globeFlattenFade()
	var bas: Array = WorldGlobe.basis(q)
	var out := PackedFloat64Array(bas)
	for i in range(8):
		var near_: Array = WorldGlobe.pointAt(q, bas, i, r)
		var far_: Array = WorldGlobe.pointAt(q, bas, i, fade * r)
		out.append(absf(_fieldH(S, far_[0], far_[1], far_[2]) - _fieldH(S, near_[0], near_[1], near_[2])) / ((fade - 1.0) * r))
	hr[k] = out
	return out


static func _centreGround(S, ent: Dictionary, k: int) -> float:
	var fc: Dictionary = ent.get("fc", {})
	if not ent.has("fc"):
		ent["fc"] = fc
	if fc.has(k):
		return fc[k]
	var o: int = k * STRIDE
	var h: float = _fieldH(S, S.store[o + 1], S.store[o + 2], S.store[o + 3])
	fc[k] = h
	return h
