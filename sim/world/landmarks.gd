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
	var b = S.buildings[i]
	if S.depthOn:
		return WorldStructures.baseY(S, b)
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
	var mark: float = -1.0e9
	for c in range(int(floor((b.x - SimBox.halfX(b)) / SimConst.COL)), int(floor((b.x + SimBox.halfX(b)) / SimConst.COL)) + 2):   # (SimBox: its columns as drawn)
		mark = maxf(mark, S.deform[posmod(c, SimConst.NC)])
	return flat + mark


## Optional: does a match's one-off work now (the peaks, the building lists, each building's flat) instead of in the first inView: call it after the host's load, which has finished the field's bake (the peaks read every bake node, and a node not yet baked is computed on the spot). Changes no answer and no state.
static func warm(S: SimState) -> void:
	if S.frame == null or S.bDir.size() != S.buildings.size() * 3:
		return
	var P: WorldPlanet.Planet = SimField._planet(S.frame.seed, S.frame.gen)
	_lists(S, P)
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
	for pl in range(P.n):
		if _byPlace[pl] == null:
			continue
		var q: Array = [P.px[pl], P.py[pl], P.pz[pl]]
		var d: float = R * WorldPlanet.acosf(clampf(q[0] * eye[0] + q[1] * eye[1] + q[2] * eye[2], -1.0, 1.0))
		if d > reach and horizonOverride != 0:
			continue
		var top: float = -1.0e30
		var count: int = 0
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
