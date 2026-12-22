class_name WorldLandmarks
## The landmarks that can be seen from a point of a field world: cities, towns and peaks (World, 2026-11-28; Encounter's docs/director/launch-swing-world-needs.md, brief 3 of the combat-overhaul directive).
## A pure read of the match: nothing in the state is written or sized, there is no RNG, and a memo here never changes an answer. Numbers: data/biomes/landmarks.json.
##
## inView(S, eye, eyeAlt) gives one Dictionary per landmark within sight, in no promised order:
##   kind   "city", "town" or "peak"
##   id     a city or town: the planet's place index (WorldPlanet's, Building.place). A peak: P.n plus its index in peaks(), the same for the whole match
##   q      its centre as a unit vector [x, y, z]: the place's centre, or the summit
##   rad    its radius, units: the place's, or the data's footprint for a peak
##   count  standing buildings in the place (alive, with a floor standing); 0 for a peak
##   top    height above sea level of its highest point: the tallest standing building's roof (its ground plus its standing height), the ground at the centre where nothing stands, the summit for a peak
##   seenTo the farthest distance along the surface it can be seen from: the curvature horizon of the eye plus that of top, capped by data farDraw
## Terrain between the eye and a landmark is not looked at. A place the match laid no building at is left out.

const PATH: String = "res://data/biomes/landmarks.json"

static var horizonOverride: int = -1   # tests only: 0 returns every landmark however far (landmarks_check's negative control)
static var _d = null
static var _pkF = null                 # the field the peak list below was made from
static var _pk: Array = []
static var _recs = null                # the world the building lists and roof grounds below were made for: its records (shared by a match's snapshots), its buildings' points and its field
static var _bkey: Array = []
static var _byPlace: Array = []        # each place's buildings (indices into S.buildings; a building's place never changes), null for a place with none
static var _pad := PackedFloat64Array()  # each building's flat as the records lay it, NAN until first read
# Each place's skyline kept between calls: a landmark's "top" and "count" don't depend on the eye. A building's roof is kept in three parts (its ground at its planet point, the strip's mark over its footprint, its
# standing height), and every input each part was read from is kept beside it and compared exactly, so a kept answer is the one a fresh walk would give.
static var noCache: bool = false          # tests only: every call walks the buildings, as before (landmarks_cache_check)
static var walked: int = 0                # tests only: buildings read into what is kept
static var frozen: bool = false           # tests only: what is kept is never brought up to date (landmarks_cache_check --negative-control)
static var _cGround := PackedFloat64Array()   # per building: its ground without the strip's mark, NAN until read again
static var _cStand := PackedFloat64Array()    # per building: its standing height, -INF for one not standing
static var _cMark := PackedFloat64Array()     # per building: the strip's mark over its footprint (0 where the strip holds none there)
static var _cMarked := PackedInt32Array()     # the buildings by a marked column: the only ones whose mark can be other than 0
static var _cTop := PackedFloat64Array()  # per place
static var _cCount := PackedInt32Array()
static var _cDirty := PackedByteArray()
static var _cKey := PackedInt64Array()    # each building's box in the store's grid
static var _cNz := PackedInt32Array()     # the strip's marked columns, counted: entry c is how many of columns 0 to c - 1 hold a deform other than 0; empty where none does
static var _cW := PackedFloat64Array()     # each building's width and depth, for its footprint's half extent along the line
static var _cD := PackedFloat64Array()
static var _cAlive := PackedByteArray()
static var _cFmask := PackedInt64Array()
static var _cHp := PackedFloat64Array()
static var _cGen: Array = []
static var _cDeform := PackedFloat32Array()
static var _cX := PackedFloat64Array()
static var _cJ := PackedFloat64Array()
static var _cStore := PackedFloat64Array()
static var _cHash: int = 0                # the store's running hash as it was read (with its length, its identity: WorldStore._index takes the same)
static var _cWorld: Array = []


static func data() -> Dictionary:
	if _d == null:
		_d = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if not (_d is Dictionary):
			_d = {}
	return _d


static func forget() -> void:
	_d = null
	_pkF = null
	_pk = []
	_recs = null
	_bkey = []
	_byPlace = []
	_pad = PackedFloat64Array()
	_cTop = PackedFloat64Array()
	_cKey = PackedInt64Array()
	_cGen = []   # the last world's BuildingGens (a shallow copy of S.hold.g): kept, they hold that world's records alive after its sim is disposed


## The distance along the surface of a sphere of radius R to the horizon from a height h above it.
static func horizon(R: float, h: float) -> float:
	return R * WorldPlanet.acosf(R / (R + maxf(h, 0.0)))


## The planet's peaks, tallest first: [{"q": [x, y, z], "h": height}], static for the world (read from the field's bake nodes). A peak is a bake node at or above peaks.minHeight that no neighbouring node tops, with
## no taller peak within peaks.apart; at most peaks.max of them.
static func peaks(P: WorldPlanet.Planet) -> Array:
	var F: WorldField.Field = WorldField.of(P)
	if _pkF != null and is_same(_pkF, F):
		return _pk
	var c: Dictionary = data().get("peaks", {})
	var least: float = float(c.get("minHeight", 1500.0))
	var N: int = F.N
	var st: int = F.stride
	var bs: int = N / st + 1
	var found: Array = []      # [h, order, direction]
	var on_edge: Dictionary = {}   # a node on a face's edge belongs to two or three faces: it is a peak only where it is one on every one of them
	for face in range(6):
		var hs := PackedFloat32Array()
		hs.resize(bs * bs)
		for j in range(bs):
			for i in range(bs):
				var idx: int = WorldField.ensure(F, face, i * st, j * st)
				hs[j * bs + i] = F.h[idx]
		for j in range(bs):
			for i in range(bs):
				var h: float = hs[j * bs + i]
				if h < least:
					continue
				var top: bool = true
				for dj in range(maxi(j - 1, 0), mini(j + 2, bs)):
					for di in range(maxi(i - 1, 0), mini(i + 2, bs)):
						if hs[dj * bs + di] > h:
							top = false
				var edge: bool = i == 0 or j == 0 or i == bs - 1 or j == bs - 1
				if not top and not edge:
					continue
				var q: Array = WorldField.dirOf(face, i * st, j * st, N)
				var order: int = (face * bs + j) * bs + i
				if not edge:
					found.append([h, order, q])
					continue
				var key := Vector3i(int(round(q[0] * 1.0e6)), int(round(q[1] * 1.0e6)), int(round(q[2] * 1.0e6)))
				if not on_edge.has(key):
					on_edge[key] = [h, order, q, top]
				else:
					on_edge[key][3] = on_edge[key][3] and top
	for key in on_edge:
		if on_edge[key][3]:
			found.append([on_edge[key][0], on_edge[key][1], on_edge[key][2]])
	found.sort_custom(func(a, b): return a[0] > b[0] if a[0] != b[0] else a[1] < b[1])
	var near: float = SimDetMath.cos(float(c.get("apart", 4000.0)) / P.R)
	var most: int = int(c.get("max", 32))
	var out: Array = []
	for k in found:
		if out.size() >= most:
			break
		var q: Array = k[2]
		var clear: bool = true
		for o in out:
			if q[0] * o.q[0] + q[1] * o.q[1] + q[2] * o.q[2] >= near:
				clear = false
				break
		if clear:
			out.append({"q": q, "h": float(k[0])})
	_pkF = F
	_pk = out
	return out


static func _lists(S: SimState, P: WorldPlanet.Planet) -> void:
	var key: Array = [hash(S.bDir), S.buildings.size(), WorldField.of(P).get_instance_id(), P.n]
	if is_same(S.fieldRecs, _recs) and key == _bkey:
		return
	_recs = S.fieldRecs
	_bkey = key
	_byPlace = []
	_byPlace.resize(P.n)
	_pad = PackedFloat64Array()
	_pad.resize(S.buildings.size())
	_pad.fill(NAN)
	_cTop = PackedFloat64Array()   # what was kept was of other buildings
	_cKey = PackedInt64Array()
	for i in range(S.buildings.size()):
		var pl: int = S.buildings[i].place
		if pl < 0 or pl >= P.n:
			continue
		if _byPlace[pl] == null:
			_byPlace[pl] = PackedInt32Array()
		_byPlace[pl].append(i)


## The ground at a unit direction: the field's, the places' records on it and the fight's marks in the store.
static func _ground(S: SimState, P: WorldPlanet.Planet, x: float, y: float, z: float) -> float:
	var h: float = WorldField.applyRecords(S, x, y, z, WorldField.height(P, x, y, z), P)
	return h + (WorldStore.heightDelta(S, x, y, z) if S.storeN > 0 else 0.0)


## The ground building i stands on, as WorldStructures.baseY gives it. Its flat is read from the records alone (a lot lays its own height over whatever the field holds, so no terrain is read: a cold terrain read
## costs twenty times more), then the store's and the line's marks go on top.
static func _base(S: SimState, P: WorldPlanet.Planet, i: int) -> float:
	if S.depthOn:
		return WorldStructures.baseY(S, S.buildings[i])
	return _flat(S, P, i) + _mark(S, i)


## The ground at building i's planet point: its flat, and the store's marks there.
static func _flat(S: SimState, P: WorldPlanet.Planet, i: int) -> float:
	var x: float = S.bDir[3 * i]
	var y: float = S.bDir[3 * i + 1]
	var z: float = S.bDir[3 * i + 2]
	var flat: float = _pad[i]
	if is_nan(flat):
		flat = WorldField.applyRecords(S, x, y, z, 0.0, P)
		if flat == 0.0:   # no flat laid here
			flat = WorldField.applyRecords(S, x, y, z, WorldField.height(P, x, y, z), P)
		_pad[i] = flat
	if S.storeN > 0:
		flat += WorldStore.heightDelta(S, x, y, z)
	return flat


## The highest mark of the strip over building i's footprint.
static func _mark(S: SimState, i: int) -> float:
	var b = S.buildings[i]
	var mark: float = -1.0e9
	for c in range(int(floor((b.x - WorldPure.halfX(b)) / SimConst.COL)), int(floor((b.x + WorldPure.halfX(b)) / SimConst.COL)) + 2):   # (SimBox: its columns as drawn)
		mark = maxf(mark, S.deform[posmod(c, SimConst.NC)])
	return mark


## Brings what is kept to the state, and marks the places whose answer could have changed since the last call. False where nothing can be kept (depth on, or buildings not bound to the state's own arrays): the caller walks.
static func _sync(S: SimState, P: WorldPlanet.Planet) -> bool:
	var h = S.hold
	var n: int = S.buildings.size()
	if noCache or S.depthOn or h == null or h.moved or h.owner != S.get_instance_id() or not is_same(S.bBound, S.buildings) or h.hp.size() != n:
		return false
	if frozen and _cTop.size() == P.n and _cGround.size() == n:
		return true
	var world: Array = [S.fieldRecs.size(), WorldCraters.globeFlatten(), WorldCraters.globeCutOnly(), WorldCraters.globeHeapRecords(), WorldCraters.globeFloor(), WorldCraters.globeCeil()]
	var sn: int = int(S.storeN)
	var cn: int = _cStore.size() / WorldStore.STRIDE
	var all: bool = _cTop.size() != P.n or _cGround.size() != n or world != _cWorld or h.g != _cGen
	var grew: bool = false
	var marked: bool = sn != cn or int(S.storeHash) != _cHash
	if not all and marked:
		# a store that only grew, by marks that supersede none: just the buildings a new mark reaches
		all = sn < cn or S.store.slice(0, cn * WorldStore.STRIDE) != _cStore
		var k: int = cn
		while not all and k < sn:
			all = S.store[k * WorldStore.STRIDE + WorldStore.O_SUP] >= 0.0
			k += 1
		grew = not all
	var strip: bool = all or S.deform != _cDeform
	if all:
		_cGround = PackedFloat64Array()
		_cGround.resize(n)
		_cGround.fill(NAN)
		_cStand.resize(n)
		_cMark.resize(n)
		_cMark.fill(0.0)
		_cMarked = PackedInt32Array()
		_cW.resize(n)
		_cD.resize(n)
		for i in range(n):
			_cW[i] = S.buildings[i].w
			_cD[i] = S.buildings[i].d
		_cTop.resize(P.n)
		_cCount.resize(P.n)
		_cDirty.resize(P.n)
		_cDirty.fill(1)
		if _cKey.size() != n:
			var R: float = WorldStore._R()
			_cKey.resize(n)
			for i in range(n):
				_cKey[i] = WorldStore._key(WorldStore._box(S.bDir[3 * i] * R), WorldStore._box(S.bDir[3 * i + 1] * R), WorldStore._box(S.bDir[3 * i + 2] * R))
	else:
		if grew:
			var grid: Dictionary = WorldStore._index(S).grid
			for i in range(n):
				var lst = grid.get(_cKey[i])
				if lst != null and lst[lst.size() - 1] >= cn:
					_stale(S, P, i)
			for pl in range(P.n):   # a place with nothing standing reads the ground at its centre
				if _cCount[pl] == 0:
					_cDirty[pl] = 1
		if h.alive != _cAlive or h.fmask != _cFmask or h.hp != _cHp:
			for i in range(n):
				if h.alive[i] != _cAlive[i] or h.fmask[i] != _cFmask[i] or h.hp[i] != _cHp[i]:
					_stale(S, P, i)
	_cWorld = world
	# the strip's marks: a building's footprint is read where the line has it, so a turn moves what is under it
	if strip:
		_cNz = _counted(S)
	if strip or (not _cNz.is_empty() and (h.bX != _cX or h.bJ != _cJ)):
		_remark(S, P, h)
	# copies of what has changed (a call with nothing changed copies nothing)
	if h.alive != _cAlive:
		_cAlive = h.alive.duplicate()
	if h.fmask != _cFmask:
		_cFmask = h.fmask.duplicate()
	if h.hp != _cHp:
		_cHp = h.hp.duplicate()
	if h.g != _cGen:
		_cGen = h.g.duplicate()
	if strip:
		_cDeform = S.deform.duplicate()
	if not _cNz.is_empty():
		if h.bX != _cX:
			_cX = h.bX.duplicate()
		if h.bJ != _cJ:
			_cJ = h.bJ.duplicate()
	if marked or all:
		_cStore = S.store.slice(0, sn * WorldStore.STRIDE)
		_cHash = int(S.storeHash)
	return true


## The strip's marked columns (a deform other than 0), counted up: empty when there is none.
static func _counted(S: SimState) -> PackedInt32Array:
	var out := PackedInt32Array()
	var NC: int = S.deform.size()
	if S.deform.count(0.0) == NC:
		return out
	out.resize(NC + 1)
	var sum: int = 0
	for c in range(NC):
		out[c] = sum
		if S.deform[c] != 0.0:
			sum += 1
	out[NC] = sum
	return out


## The marks again for the buildings by a marked column, and 0 for those that no longer are. A building is by one when a marked column lies under its footprint as the line has it (SimBox's half extent along the line, and a
## column to spare each side). A swing shears a far footprint, so the extent is read from its pose, not from its size alone.
static func _remark(S: SimState, P: WorldPlanet.Planet, h) -> void:
	var now: Dictionary = {}
	if not _cNz.is_empty():
		var COL: float = SimConst.COL
		var NC: int = _cNz.size() - 1
		var posed: bool = not h.bX.is_empty()
		var turned: bool = not h.bJ.is_empty()
		for i in range(S.buildings.size()):
			var x: float = h.bX[i] if posed else h.g[i].x
			var hx: float = 0.5 * (absf(h.bJ[4 * i]) * _cW[i] + absf(h.bJ[4 * i + 2]) * _cD[i]) if turned else 0.5 * _cW[i]
			var c0: int = int(floor((x - hx) / COL)) - 1
			var c1: int = int(floor((x + hx) / COL)) + 3
			var lo: int = posmod(c0, NC)
			var hi: int = lo + (c1 - c0)
			var marks: int = _cNz[mini(hi, NC)] - _cNz[lo]
			if hi > NC:   # over the seam
				marks += _cNz[mini(hi - NC, NC)]
			if marks > 0:
				now[i] = true
	for i in _cMarked:
		if not now.has(i):
			_setMark(S, P, i, 0.0)
	_cMarked = PackedInt32Array()
	for i in now:
		_setMark(S, P, i, _mark(S, i))
		_cMarked.append(i)


static func _setMark(S: SimState, P: WorldPlanet.Planet, i: int, m: float) -> void:
	if _cMark[i] == m:
		return
	_cMark[i] = m
	var pl: int = S.buildings[i].place
	if pl >= 0 and pl < P.n:
		_cDirty[pl] = 1


static func _stale(S: SimState, P: WorldPlanet.Planet, i: int) -> void:
	_cGround[i] = NAN
	var pl: int = S.buildings[i].place
	if pl >= 0 and pl < P.n:
		_cDirty[pl] = 1


## Place pl's skyline again: the buildings not kept are read, the rest taken as they are.
static func _skyline(S: SimState, P: WorldPlanet.Planet, pl: int) -> void:
	var top: float = -1.0e30
	var count: int = 0
	for i in _byPlace[pl]:
		var g: float = _cGround[i]
		if is_nan(g):
			var b = S.buildings[i]
			if b.alive and b.fmask != 0:
				g = _flat(S, P, i)
				_cStand[i] = WorldStructures.curH(b)
			else:
				g = 0.0
				_cStand[i] = -INF
			_cGround[i] = g
			walked += 1
		var stand: float = _cStand[i]
		if stand != -INF:
			top = maxf(top, g + _cMark[i] + stand)
			count += 1
	if count == 0:
		top = _ground(S, P, P.px[pl], P.py[pl], P.pz[pl])
	_cTop[pl] = top
	_cCount[pl] = count
	_cDirty[pl] = 0


## Optional: does a match's one-off work now (the peaks, the building lists, each building's flat) instead of in the first inView: call it after the host's load, which has finished the field's bake (the peaks read every bake node, and a node not yet baked is computed on the spot). Changes no answer and no state.
static func warm(S: SimState) -> void:
	if S.frame == null or S.bDir.size() != S.buildings.size() * 3:
		return
	var P: WorldPlanet.Planet = SimField._planet(S.frame.seed, S.frame.gen)
	_lists(S, P)
	if _sync(S, P):
		for pl in range(P.n):
			if _byPlace[pl] != null and _cDirty[pl] != 0:
				_skyline(S, P, pl)
	else:
		for i in range(S.buildings.size()):
			_base(S, P, i)
	peaks(P)


## The landmarks within sight of `eye` (a unit vector on the planet) from `eyeAlt` units above sea level. Empty off a field world. See the head of this file for the fields.
static func inView(S: SimState, eye: Array, eyeAlt: float) -> Array:
	var out: Array = []
	if S.frame == null or S.bDir.size() != S.buildings.size() * 3:
		return out
	var P: WorldPlanet.Planet = SimField._planet(S.frame.seed, S.frame.gen)
	var R: float = P.R
	var sight: Dictionary = data().get("sight", {})
	var cap: float = float(sight.get("farDraw", 120000.0))
	var eyeH: float = horizon(R, eyeAlt)
	var reach: float = minf(eyeH + horizon(R, float(sight.get("topBound", 12000.0))), cap)   # nothing farther than this can be in sight, so its buildings are not read
	_lists(S, P)
	var kept: bool = _sync(S, P)
	for pl in range(P.n):
		if _byPlace[pl] == null:
			continue
		var q: Array = [P.px[pl], P.py[pl], P.pz[pl]]
		var d: float = R * WorldPlanet.acosf(clampf(q[0] * eye[0] + q[1] * eye[1] + q[2] * eye[2], -1.0, 1.0))
		if d > reach and horizonOverride != 0:
			continue
		var top: float = -1.0e30
		var count: int = 0
		if kept:
			if _cDirty[pl] != 0:
				_skyline(S, P, pl)
			top = _cTop[pl]
			count = _cCount[pl]
		else:
			for i in _byPlace[pl]:
				var b = S.buildings[i]
				if b.alive and b.fmask != 0:
					top = maxf(top, _base(S, P, i) + WorldStructures.curH(b))
					count += 1
			if count == 0:
				top = _ground(S, P, q[0], q[1], q[2])
		var seen: float = minf(eyeH + horizon(R, top), cap)
		if d <= seen or horizonOverride == 0:
			out.append({"kind": "city" if P.kind[pl] == WorldPlanet.KIND_CITY else "town", "id": pl, "q": q, "rad": P.rad[pl], "count": count, "top": top, "seenTo": seen})
	var foot: float = float((data().get("peaks", {}) as Dictionary).get("footprint", 1500.0))
	var pk: Array = peaks(P)
	for k in range(pk.size()):
		var q: Array = pk[k].q
		var h: float = pk[k].h
		var d: float = R * WorldPlanet.acosf(clampf(q[0] * eye[0] + q[1] * eye[1] + q[2] * eye[2], -1.0, 1.0))
		var seen: float = minf(eyeH + horizon(R, h), cap)
		if d <= seen or horizonOverride == 0:
			out.append({"kind": "peak", "id": P.n + k, "q": [q[0], q[1], q[2]], "rad": foot, "count": 0, "top": h, "seenTo": seen})
	return out


## ===== The picture's sight (World, 2026-12-17; Game Design rulings-2026-12-15 section 4.3: World's sight is brought to the picture) =====
## inView asks from the player's point, about the bearing, at the player's height. The picture is taken from a lens: toward the viewer from the fight and a little over it, 30 degrees tall, looking a little down. So a landmark
## the picture shows is one whose top is over the ground and the curve from the lens and inside the frame's bottom edge. sees() asks that; inSight() is inView's list cut by it. Pure reads, nothing written, no RNG.
## The ground is the bake's (WorldField.heightBake) with the sea at 0: the drawn ground without a fight's marks. Numbers: data/biomes/landmarks.json "lens".


## The lens: its point on the planet (a unit vector) and its height over sea level, for the player's point M, the line's normal N (toward the viewer; DirSwing._frame's) and the pair's height.
static func lens(R: float, M: Array, N: Array, eyeAlt: float) -> Dictionary:
	var c: Dictionary = data().get("lens", {})
	var a: float = float(c.get("back", 1400.0)) / R
	var ca: float = SimDetMath.cos(a)
	var sa: float = SimDetMath.sin(a)
	return {"q": [M[0] * ca + N[0] * sa, M[1] * ca + N[1] * sa, M[2] * ca + N[2] * sa], "alt": maxf(eyeAlt, 0.0) + float(c.get("rise", 105.0))}


## Does the picture show landmark L (an inView entry: q and top)? {"shows": bool, "why": "" when it shows, else "frame" (below the frame's bottom edge) or "ground" (the ground or the curve between hides its top), "elev": degrees}.
## Tests the top's elevation from the lens against the frame's bottom edge, then the straight line from the lens to the top against the ground along the great circle between.
static func sees(S: SimState, M: Array, N: Array, eyeAlt: float, L: Dictionary) -> Dictionary:
	if S.frame == null:
		return {"shows": false, "why": "ground", "elev": 0.0}
	var P: WorldPlanet.Planet = SimField._planet(S.frame.seed, S.frame.gen)
	var R: float = P.R
	var c: Dictionary = data().get("lens", {})
	var ln: Dictionary = lens(R, M, N, eyeAlt)
	var lq: Array = ln.q
	var q: Array = L.q
	var rl: float = R + float(ln.alt)
	var rt: float = R + float(L.top)
	var delta: float = WorldPlanet.acosf(clampf(lq[0] * q[0] + lq[1] * q[1] + lq[2] * q[2], -1.0, 1.0))
	if delta < 1.0e-5:
		return {"shows": true, "why": "", "elev": 90.0}
	var cd: float = SimDetMath.cos(delta)
	var sd: float = SimDetMath.sin(delta)
	var elev: float = WorldPlanet.atan2f(rt * cd - rl, rt * sd) * 180.0 / SimMathx.PI
	var bottom: float = float(c.get("pitchDeg", -6.0)) - float(c.get("vFovDeg", 30.0)) * 0.5 + float(c.get("bottomMarginDeg", 1.0))
	if elev < bottom:
		return {"shows": false, "why": "frame", "elev": elev}
	var clear: float = float(c.get("clear", 40.0))
	var n: int = clampi(int(delta * R / float(c.get("step", 200.0))), 8, int(c.get("maxSamples", 80)))
	var bx: float = rt * cd
	var by: float = rt * sd
	var own: float = float(L.get("own", 0.0)) / R   # the arc before the entry's own point where the ground isn't asked (a coast stands at the ground's level)
	for k in range(1, n):
		var t: float = float(k) / float(n)
		var px: float = rl + t * (bx - rl)
		var py: float = t * by
		var al: float = WorldPlanet.atan2f(py, px)
		if delta - al < own:
			break
		var w0: float = SimDetMath.sin(delta - al) / sd
		var w1: float = SimDetMath.sin(al) / sd
		var gx: float = lq[0] * w0 + q[0] * w1
		var gy: float = lq[1] * w0 + q[1] * w1
		var gz: float = lq[2] * w0 + q[2] * w1
		var gl: float = sqrt(gx * gx + gy * gy + gz * gz)
		var g: float = maxf(WorldField.heightBake(P, gx / gl, gy / gl, gz / gl), 0.0)
		if sqrt(px * px + py * py) - R < g + clear:
			return {"shows": false, "why": "ground", "elev": elev}
	return {"shows": true, "why": "", "elev": elev}


## inView's landmarks (asked from the player's point M, the pair's height) that the picture shows, each with its elevation from the lens added ("elev"), in inView's order. withCoasts: the coasts the picture shows come last, in
## their own order (coastsInView).
static func inSight(S: SimState, M: Array, N: Array, eyeAlt: float, withCoasts: bool = false) -> Array:
	var out: Array = []
	var all: Array = inView(S, M, eyeAlt)
	if withCoasts:
		all.append_array(coastsInView(S, M, eyeAlt))
	for L in all:
		var r: Dictionary = sees(S, M, N, eyeAlt, L)
		if r.shows:
			var e: Dictionary = L.duplicate()
			e["elev"] = r.elev
			out.append(e)
	return out


## ===== Coasts (Game Design rulings-2026-12-15 section 6.3: a kind after the cities, towns and peaks; land and sea both in the lens, never open sea, one point to a headland or a stretch of shore) =====
## A coast is a point of the shore, placed once for a world from the field's bake nodes, as the peaks are: where the ground crosses sea level between a land node (at or over 0) and a sea node (seaBelow or more under it),
## a headland (a land node with sea round it as well as land: not a one-node speck) before a straight stretch, and no two nearer than coasts.apart. At most coasts.max of them. Its id is P.n + peaks.max + its index, so the shown list's bit for a coast is
## the same for the whole match and no peak or place shares it. The ground is the bake's: the sea's edge as the planet lays it, without a fight's marks.
static var _csF = null
static var _cs: Array = []


## The planet's coasts, static for the world: [{"q": [x, y, z]}], the best first.
static func coasts(P: WorldPlanet.Planet) -> Array:
	var F: WorldField.Field = WorldField.of(P)
	if _csF != null and is_same(_csF, F):
		return _cs
	var c: Dictionary = data().get("coasts", {})
	var below: float = float(c.get("seaBelow", 20.0))
	var N: int = F.N
	var st: int = F.stride
	var bs: int = N / st + 1
	var found: Array = []   # [sea nodes round the land node, order, direction]
	var key_seen: Dictionary = {}
	for face in range(6):
		var hs := PackedFloat32Array()
		hs.resize(bs * bs)
		for j in range(bs):
			for i in range(bs):
				hs[j * bs + i] = F.h[WorldField.ensure(F, face, i * st, j * st)]
		for j in range(bs):
			for i in range(bs):
				for e in range(2):
					var i2: int = i + 1 if e == 0 else i
					var j2: int = j if e == 0 else j + 1
					if i2 >= bs or j2 >= bs:
						continue
					var ha: float = hs[j * bs + i]
					var hb: float = hs[j2 * bs + i2]
					var landA: bool = ha >= 0.0 and hb <= -below
					if not landA and not (hb >= 0.0 and ha <= -below):
						continue
					var hl: float = ha if landA else hb
					var hsea: float = hb if landA else ha
					var li: int = i if landA else i2
					var lj: int = j if landA else j2
					var t: float = hl / (hl - hsea)
					var qa: Array = WorldField.dirOf(face, li * st, lj * st, N)
					var qb: Array = WorldField.dirOf(face, (i2 if landA else i) * st, (j2 if landA else j) * st, N)
					var x: float = qa[0] + (qb[0] - qa[0]) * t
					var y: float = qa[1] + (qb[1] - qa[1]) * t
					var z: float = qa[2] + (qb[2] - qa[2]) * t
					var l: float = sqrt(x * x + y * y + z * z)
					var q: Array = [x / l, y / l, z / l]
					var key := Vector3i(int(round(q[0] * 1.0e5)), int(round(q[1] * 1.0e5)), int(round(q[2] * 1.0e5)))
					if key_seen.has(key):
						continue
					key_seen[key] = true
					var seaN: int = 0
					var landN: int = 0
					for dj in range(maxi(lj - 1, 0), mini(lj + 2, bs)):
						for di in range(maxi(li - 1, 0), mini(li + 2, bs)):
							if di == li and dj == lj:
								continue
							if hs[dj * bs + di] <= -below:
								seaN += 1
							elif hs[dj * bs + di] >= 0.0:
								landN += 1
					found.append([mini(landN, seaN) * 10 + seaN, ((face * bs + j) * bs + i) * 2 + e, q])   # land and sea both round it (a speck of land scores low), then more sea round it: a headland first
	found.sort_custom(func(a, b): return a[0] > b[0] if a[0] != b[0] else a[1] < b[1])
	var near: float = SimDetMath.cos(float(c.get("apart", 2500.0)) / P.R)
	var most: int = int(c.get("max", 32))
	var out: Array = []
	for k in found:
		if out.size() >= most:
			break
		var q: Array = k[2]
		var clear: bool = true
		for o in out:
			if q[0] * o.q[0] + q[1] * o.q[1] + q[2] * o.q[2] >= near:
				clear = false
				break
		if clear:
			out.append({"q": q})
	_csF = F
	_cs = out
	return out


## The coasts within sight of `eye` from `eyeAlt`, as inView lists a landmark (kind "coast", top 0, count 0, rad the data's footprint, `own` the arc before it where the picture test doesn't ask the ground). Empty off a field world.
## Like inView's, a superset of what the picture shows: sees() cuts it.
static func coastsInView(S: SimState, eye: Array, eyeAlt: float) -> Array:
	var out: Array = []
	if S.frame == null or S.bDir.size() != S.buildings.size() * 3:
		return out
	var P: WorldPlanet.Planet = SimField._planet(S.frame.seed, S.frame.gen)
	var R: float = P.R
	var cap: float = float(data().get("sight", {}).get("farDraw", 120000.0))
	var foot: float = float(data().get("coasts", {}).get("footprint", 600.0))
	var base: int = P.n + int(data().get("peaks", {}).get("max", 32))
	var seen: float = minf(horizon(R, eyeAlt), cap)
	var cs: Array = coasts(P)
	for k in range(cs.size()):
		var q: Array = cs[k].q
		var d: float = R * WorldPlanet.acosf(clampf(q[0] * eye[0] + q[1] * eye[1] + q[2] * eye[2], -1.0, 1.0))
		if d <= seen or horizonOverride == 0:
			out.append({"kind": "coast", "id": base + k, "q": [q[0], q[1], q[2]], "rad": foot, "count": 0, "top": float(data().get("coasts", {}).get("rise", 0.0)), "seenTo": seen, "own": foot})
	return out
