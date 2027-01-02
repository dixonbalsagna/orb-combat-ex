class_name WorldSettle
## Settlements, districts and landmarks from data/biomes/settlements.json (docs/world/districts-plan.md, slice D1).
##
## NOT YET WIRED: nothing in the tick or in genWorld calls this. It loads and checks the data file, and generates a
## settlement's buildings as plain dictionaries (the D1 window turns them into Building records once Simulation's grant for
## the new fields lands), so Art, Camera and the validator can see the city before the sim changes. It draws nothing from
## S.rng; every stream is derived from the layout seed, one per settlement, district and row, so editing one district never
## moves another's buildings. Every number is in the file.

const PATH: String = "res://data/biomes/settlements.json"
const SCHEMA: String = "biomes.settlements/1"   # the file's "schema" value (Tools requires the version)
const LAYOUT_SEED: int = 4242               # the layout stream's seed (terrain.gd)
const BH: float = 75.0
const CEILING_FRAC: float = 0.85            # no building is taller than this share of the flight ceiling
const PLACES: Array = ["centre", "start", "end"]
const SHARE_EPS: float = 0.001

const LANES_PATH: String = "res://data/biomes/lanes.json"
static var _lanes: Array = []
static var _dmin: float = 1.5

## The lane (top, bottom in bh, kind) that holds building row `row`.
static func laneOfRow(row: int) -> Dictionary:
	if _lanes.is_empty():
		var f := FileAccess.open(LANES_PATH, FileAccess.READ)
		var j = JSON.parse_string(f.get_as_text())
		_lanes = j.lanes
		_dmin = float(j.d_min_bh)
	for l in _lanes:
		if int(l.row) == row:
			return l
	return {}

static var _data: Dictionary = {}
static var _errors: Array = []
static var _loaded: bool = false
static var _widest: float = -1.0   # the widest footprint the data can make, in units (widest(); reset with the data)
static var _widestDiag: float = -1.0   # half the diagonal of the widest footprint, in units (widestDiag())


## The parsed and checked file (loaded once). Errors are listed by errors(); on an error the data is empty.
static func data() -> Dictionary:
	if not _loaded:
		_load()
	return _data


static func enabled() -> bool:
	return bool(data().get("enabled", false))


## A hash of the parsed settlement and lane data (the "_" notes left out), for the replay header's data hash.
static func dataHash() -> String:
	var h := SimHash.Hasher.new()
	h.text("biomes.settlements")
	FighterData._canon(h, data())
	h.text("biomes.lanes")
	FighterData._canon(h, WorldLanes.data())
	if WorldTownRoom.on():   # room between buildings lays other towns; off, the hash is as ever
		h.text("biomes.town-room")
		FighterData._canon(h, WorldTownRoom.data())
	return h.hex()


static func errors() -> Array:
	if not _loaded:
		_load()
	return _errors


static func _err(msg: String) -> void:
	_errors.append(msg)


static func _load() -> void:
	_loaded = true
	_widest = -1.0
	_widestDiag = -1.0
	_errors = []
	_data = {}
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		_err("settlements.json: cannot open " + PATH)
		return
	var d = JSON.parse_string(f.get_as_text())
	if not (d is Dictionary):
		_err("settlements.json: not a JSON object")
		return
	_validate(d)
	if _errors.is_empty():
		_data = d


## The widest footprint the data can make, in units: the widest of any district's or kind's width range and of every landmark. The building
## index pads its queries by half of it (WorldStructures.near), so a wide building whose edge a query reaches is never missed. 0 when
## the data is not loaded.
static func widest() -> float:
	if _widest < 0.0:
		var d: Dictionary = data()
		var w: float = 0.0
		for s in d.get("settlements", []):
			for dd in s.get("districts", []):
				w = maxf(w, float(dd.width_bh[1]))
				for kd in dd.get("kinds", []):
					if kd.has("width_bh"):
						w = maxf(w, float(kd.width_bh[1]))
		for lm in d.get("landmarks", []):
			w = maxf(w, float(lm.width_bh))
		_widest = w * BH
	return _widest


## Half the diagonal of the widest footprint the data can make, in units: the widest width by the deepest lane (a footprint is never deeper than its lane, nor a landmark deeper than 0.9 of its width). A swing turns a footprint as drawn
## (SimBox), and a turned corner reaches this far from the centre, so the building index pads its queries by it (WorldStructures.near). 0 when the data is not loaded.
static func widestDiag() -> float:
	if _widestDiag < 0.0:
		var wide: float = widest()
		laneOfRow(0)
		var deep: float = 0.0
		for l in _lanes:
			deep = maxf(deep, (float(l.top) - float(l.bottom)) * BH)
		_widestDiag = SimBox.halfDiag(wide, minf(deep, wide))
	return _widestDiag


## The 1-based landmark index of a key (0 is none), as stored on a building.
static func landmarkIndex(key: String) -> int:
	var lms: Array = data().get("landmarks", [])
	for i in range(lms.size()):
		if lms[i].key == key:
			return i + 1
	return 0


static func _num(v) -> bool:
	return v is float or v is int


static func _range2(v, where: String, lo: float, hi: float) -> void:
	if not (v is Array) or v.size() != 2 or not _num(v[0]) or not _num(v[1]):
		_err(where + ": expected [min, max]")
	elif v[0] > v[1] or v[0] < lo or v[1] > hi:
		_err(where + ": [%s, %s] outside %s to %s or not ascending" % [str(v[0]), str(v[1]), str(lo), str(hi)])


static func _hdist(v, where: String) -> void:
	if not (v is Dictionary):
		_err(where + ": expected {median, spread, min, max}")
		return
	for k in ["median", "spread", "min", "max"]:
		if not v.has(k) or not _num(v[k]):
			_err(where + ": missing " + k)
			return
	if v.min > v.max or v.median < v.min or v.median > v.max or v.spread < 0.0:
		_err(where + ": min <= median <= max and spread >= 0 needed")
	if v.max * BH > SimConst.CEILING * CEILING_FRAC:
		_err(where + ": max %s bh is above %.0f%% of the flight ceiling" % [str(v.max), CEILING_FRAC * 100.0])


static func _validate(d: Dictionary) -> void:
	if d.get("schema", "") != SCHEMA:
		_err("schema: expected \"%s\", got \"%s\"" % [SCHEMA, str(d.get("schema", ""))])
	if not d.has("pop_height_exp") or not _num(d.pop_height_exp) or d.pop_height_exp < 0.0 or d.pop_height_exp > 1.0:
		_err("pop_height_exp: a number from 0 to 1 (people grow with height to this power)")
	if not d.has("pop0") or not _num(d.pop0) or d.pop0 < 1:
		_err("pop0: a positive number of whole people is needed")
	var shapes: Array = d.get("shapes", [])
	if shapes.is_empty():
		_err("shapes: the closed list of render shapes is missing")
	var lm_keys: Array = []
	var lm_seen := {}
	for l in d.get("landmarks", []):
		var w: String = "landmarks/" + str(l.get("key", "?"))
		if not l.has("key") or lm_seen.has(l.key):
			_err(w + ": missing or repeated key")
			continue
		lm_seen[l.key] = true
		lm_keys.append(l.key)
		if not shapes.has(l.get("shape", "")):
			_err(w + ": unknown shape")
		if not l.has("height_bh") or not _num(l.height_bh) or l.height_bh * BH > SimConst.CEILING * CEILING_FRAC:
			_err(w + ": height_bh missing or above the ceiling share")
		if not l.has("width_bh") or not _num(l.width_bh) or l.width_bh < 0.5 or l.width_bh > 40.0:
			_err(w + ": width_bh missing or outside 0.5 to 40")
		for k in ["hp_mult", "pop_mult"]:
			if not l.has(k) or not _num(l[k]) or l[k] <= 0.0:
				_err(w + ": " + k + " must be positive")
	var pop_total: float = 0.0
	var ids := {}
	for s in d.get("settlements", []):
		var sid: String = str(s.get("id", "?"))
		if ids.has(sid) or sid == "?":
			_err("settlements: missing or repeated id " + sid)
		ids[sid] = true
		_range2(s.get("span", null), sid + "/span", 0.0, 9600.0)
		pop_total += float(s.get("pop_share", 0.0))
		var share: float = 0.0
		var names := {}
		for dd in s.get("districts", []):
			var dn: String = sid + "/" + str(dd.get("name", "?"))
			if names.has(dd.get("name", "?")):
				_err(dn + ": repeated district name")
			names[dd.get("name", "?")] = true
			share += float(dd.get("share", 0.0))
			var rows: Array = dd.get("rows", [])
			if rows.is_empty():
				_err(dn + "/rows: none")
			for rw in rows:
				if not (rw is int or rw is float) or int(rw) < 0 or int(rw) > 3:
					_err(dn + "/rows: rows are 0 to 3")
			var wsum: float = 0.0
			for kd in dd.get("kinds", []):
				wsum += float(kd.get("weight", 0.0))
				if not (kd.get("kind", "") in ["tower", "house"]):
					_err(dn + "/kinds: kind is tower or house")
				if not shapes.has(kd.get("shape", "")):
					_err(dn + "/kinds: unknown shape " + str(kd.get("shape", "")))
				if kd.has("height_bh"):
					_hdist(kd.height_bh, dn + "/kinds/height_bh")
				if kd.has("width_bh"):
					_range2(kd.width_bh, dn + "/kinds/width_bh", 0.5, 40.0)
			if wsum <= 0.0:
				_err(dn + "/kinds: weights sum to zero")
			_hdist(dd.get("height_bh", null), dn + "/height_bh")
			_range2(dd.get("width_bh", null), dn + "/width_bh", 0.5, 40.0)
			_range2(dd.get("depth_fill", null), dn + "/depth_fill", 0.1, 1.0)
			_range2(dd.get("gap_bh", null), dn + "/gap_bh", 0.0, 40.0)
			_range2(dd.get("block_bh", null), dn + "/block_bh", 4.0, 200.0)
			_range2(dd.get("avenue_bh", null), dn + "/avenue_bh", 1.0, 40.0)
			var rh = dd.get("row_h", null)
			if not (rh is Array) or rh.size() != 4:
				_err(dn + "/row_h: four factors, one per row")
			if not _num(dd.get("pop_density", null)) or dd.pop_density < 0.0:
				_err(dn + "/pop_density: a number >= 0")
			var rpop = dd.get("row_pop", null)
			if rpop != null and (not (rpop is Array) or rpop.size() != 4):
				_err(dn + "/row_pop: four factors, one per row")
			for lm in dd.get("landmarks", []):
				if not lm_keys.has(lm.get("key", "")):
					_err(dn + "/landmarks: unknown key " + str(lm.get("key", "")))
				if not (lm.get("place", "") in PLACES):
					_err(dn + "/landmarks: place is centre, start or end")
				if not (lm.get("row", -1) in rows):
					_err(dn + "/landmarks: the landmark's row is not one of the district's rows")
		if absf(share - 1.0) > SHARE_EPS:
			_err(sid + "/districts: shares sum to %.3f, not 1" % share)
	if absf(pop_total - 1.0) > SHARE_EPS:
		_err("settlements: pop_share sums to %.3f, not 1" % pop_total)


# ===================================================================== the generator (scratch: plain dictionaries)

static func _gauss(r: SimRng) -> float:
	return (r.next() + r.next() + r.next() + r.next() - 2.0) * 1.7320508


static func _pick(kinds: Array, u: float) -> Dictionary:
	var tot: float = 0.0
	for k in kinds:
		tot += float(k.weight)
	var t: float = u * tot
	for k in kinds:
		t -= float(k.weight)
		if t < 0.0:
			return k
	return kinds[kinds.size() - 1]


## The trimmed span [x start, x end] in world units of settlement s on a world whose platforms are already in S.base (the
## trim reads the ground; on the lifted ground it gives the same answer as WorldTerrain._platforms, which runs first).
static func span(S: SimState, s: Dictionary) -> Array:
	var PS: float = SimConst.PS
	var COL: float = SimConst.COL
	var NC: int = SimConst.NC
	var i0: int = int(s.span[0] * PS / COL)
	var i1: int = int(s.span[1] * PS / COL)
	while i0 < i1 and S.base[i0 % NC] < WorldTerrain.TRIM_G:
		i0 += 1
	while i1 > i0 and S.base[i1 % NC] < WorldTerrain.TRIM_G:
		i1 -= 1
	return [float(i0) * COL, float(i1) * COL]


## People: whole, by largest remainder, weighted by footprint x density x height to a data power (pop_height_exp); the place's share of pop0 is `popShare`. Sets `pop` on each building of `out`. (generate's own
## step, taken out so a plan laid on a ring (WorldPlan) can share out a place's people among the buildings that stand on it.)
static func assignPeople(out: Array, popShare: float) -> void:
	var pop: float = float(int(round(popShare * float(data().pop0))))
	var wts: Array = []
	var wsum: float = 0.0
	for b in out:
		var wt: float = (b.w / BH) * (b.d / BH) * b.dens * WorldPure.pow(b.h / BH, float(data().pop_height_exp)) * b.pop_mult
		wts.append(wt)
		wsum += wt
	var shares: Array = []
	var given: int = 0
	for i in range(out.size()):
		var exact: float = pop * wts[i] / maxf(wsum, 0.000001)
		out[i].pop = int(floor(exact))
		given += int(out[i].pop)
		shares.append([exact - floor(exact), i])
	shares.sort_custom(func(p, q): return p[0] > q[0] or (p[0] == q[0] and p[1] < q[1]))
	var left: int = int(pop) - given
	for k in range(mini(maxi(left, 0), shares.size())):
		out[shares[k][1]].pop += 1


## Whether the block holding x (the blocks of district `name`, between its avenues) is left as a park: a draw by the block's number alone, so every
## row of the block agrees and no other draw moves.
static func _park(s: Dictionary, name: String, avenues: Array, x: float) -> bool:
	var n: int = 0
	for av in avenues:
		if av[1] <= x:
			n += 1
	return SimRng.keyed(int(s.get("parkSeed", 0)), "park:%s:%s" % [s.id, name], n) < float(s.parkShare)


## Generate settlement s (an entry of data().settlements). Returns {"buildings": Array of Dictionary, "span": [a, b],
## "districts": Array of {name, look, a, b, avenues: [[x0, x1], ...]}, "rejected": int}. A building is {x, w, d, h, kind,
## shape, row, z, district, landmark, seed, floors, maxhp, pop}. It changes nothing in S.
## A building's height, floors and hit points from what it is: its height held to a small planet's play height (sizes.json maxBuildingShare; medium's are as they were), the floors that height makes, and the hit points of that
## many units. generate ends with it on every building, and WorldPlan.oneSet again on a landmark that went back to the plain building it was.
static func sizeUp(b: Dictionary) -> void:
	b.h = WorldPlanetSize.capHeight(b.h)
	b.floors = WorldBrunt.floorCount(b.h)
	var h0: float = b.h / SimConst.WS
	b.maxhp = h0 * (6.0 if b.kind == "tower" else 3.0) * b.hp_mult


## Notes for checks, nothing in the sim reads them, by settlement id (town_room on): how many times it was laid, and what its gaps came out at
## [the mean gap laid, bh; the mean gap the look asked; parks given up; cross streets and blocks back to today's; the gap cut].
static var layingOf: Dictionary = {}
static var gapOf: Dictionary = {}


## The settlement s laid. With town_room on, a city strip is laid twice and no more: once as today lays it, which gives the count, and once as the look has
## it, fitted first by sums so that it keeps at least shortShare (town-room.json) of today's houses.
static func generate(S: SimState, s: Dictionary) -> Dictionary:
	if not s.has("short"):
		return _generate(S, s)
	var short: Dictionary = s.short
	var now: Dictionary = (short.today as Dictionary).duplicate(true)   # today's settings, on this very strip under this very name
	now["id"] = s.id
	now["span"] = s.span
	now["pop_share"] = s.get("pop_share", 0.0)
	layingOf[String(s.id)] = 0
	var today: Array = _generate(S, now).buildings
	return _generate(S, _fit(S, now, s, today, float(short.share), float(short.gap)))


## s as it is to be laid: the look's own where the sums say the strip keeps `share` of today's houses, else it gives way in this order, each only as far as
## the sums need: its parks, then its wider cross streets and shorter blocks, and last the gap between houses, never under floorBh.
static func _fit(S: SimState, now: Dictionary, s: Dictionary, today: Array, share: float, floorBh: float) -> Dictionary:
	var t: Dictionary = s.duplicate(true)
	t.erase("short")
	var asked: float = _meanGap(s)
	var noParks: bool = false
	var streets: bool = false
	var cut: bool = false
	if not today.is_empty():
		var wm: float = 0.0
		for bd in today:
			wm += float(bd.w)
		wm /= float(today.size())
		var need: float = share * _slots(S, now, wm, -1.0)
		if float(t.get("parkShare", 0.0)) > 0.0 and _slots(S, t, wm, -1.0) < need:
			t["parkShare"] = 0.0
			noParks = true
		if _slots(S, t, wm, -1.0) < need:
			streets = true
			for i in range(t.districts.size()):
				var td: Dictionary = t.districts[i]
				var nd: Dictionary = now.districts[i]
				td["avenue_bh"] = (nd.avenue_bh as Array).duplicate()
				td["block_bh"] = [maxf(float(td.block_bh[0]), float(nd.block_bh[0])), maxf(float(td.block_bh[1]), float(nd.block_bh[1]))]
		if _slots(S, t, wm, -1.0) < need:
			cut = true
			var lo: float = floorBh
			var hi: float = maxf(asked, floorBh)
			for n in range(12):
				var mid: float = 0.5 * (lo + hi)
				if _slots(S, t, wm, mid) >= need:
					lo = mid
				else:
					hi = mid
			for dd in t.districts:
				dd["gap_bh"] = [minf(float(dd.gap_bh[0]), lo), minf(float(dd.gap_bh[1]), lo)]
			t["gapFloor"] = floorBh * BH
	gapOf[String(s.id)] = [_meanGap(t), asked, noParks, streets, cut]
	return t


static func _meanGap(s: Dictionary) -> float:
	var sum: float = 0.0
	for dd in s.districts:
		sum += 0.5 * (float(dd.gap_bh[0]) + float(dd.gap_bh[1]))
	return sum / float(maxi(1, (s.districts as Array).size()))


## About how many houses of mean width wm the strip holds, by sums, nothing laid: each block of each row between its cross streets, parks left out.
## gapBh under 0: each district's own mean gap. Only for comparing one way of laying the same strip with another.
static func _slots(S: SimState, s: Dictionary, wm: float, gapBh: float) -> float:
	var sp: Array = span(S, s)
	var len_: float = sp[1] - sp[0]
	var cum: float = 0.0
	var n: float = 0.0
	for dd in s.districts:
		var da: float = sp[0] + cum * len_
		cum += float(dd.share)
		var db: float = sp[0] + cum * len_
		var g: float = (gapBh if gapBh >= 0.0 else 0.5 * (float(dd.gap_bh[0]) + float(dd.gap_bh[1]))) * BH
		var avenues: Array = _avenues(s, dd, da, db)
		var a: float = da
		for i in range(avenues.size() + 1):
			var z: float = float(avenues[i][0]) if i < avenues.size() else db
			if not (float(s.get("parkShare", 0.0)) > 0.0 and _park(s, String(dd.name), avenues, a)):
				n += maxf(0.0, (z - a + g) / maxf(wm + g, 1.0) - 0.5) * float((dd.rows as Array).size())
			if i < avenues.size():
				a = float(avenues[i][1])
	return n


## The cross streets of district dd of s between da and db: decided once per district, shared by every row.
static func _avenues(s: Dictionary, dd: Dictionary, da: float, db: float) -> Array:
	var ra := SimRng.new(SimRng.deriveSeed(LAYOUT_SEED, "settle:%s:%s:avenues" % [s.id, dd.name]))
	var avenues: Array = []
	var ax: float = da
	while true:
		ax += ra.range_(dd.block_bh[0], dd.block_bh[1]) * BH
		if ax >= db - float(dd.avenue_bh[1]) * BH:
			break
		var aw: float = ra.range_(dd.avenue_bh[0], dd.avenue_bh[1]) * BH
		avenues.append([ax, ax + aw])
		ax += aw
	return avenues


static func _generate(S: SimState, s: Dictionary) -> Dictionary:
	if layingOf.has(String(s.id)):
		layingOf[String(s.id)] += 1
	var WS: float = SimConst.WS
	var sp: Array = span(S, s)
	var span_len: float = sp[1] - sp[0]
	var out: Array = []
	var dinfo: Array = []
	var rejected: int = 0
	var cum: float = 0.0
	var di: int = 0
	var lms: Array = data().landmarks
	var ends: Dictionary = {}   # with a gap floor (town-room.json): each row's last right edge, so the floor holds across two districts too
	for dd in s.districts:
		var da: float = sp[0] + cum * span_len
		cum += float(dd.share)
		var db: float = sp[0] + cum * span_len
		var dc: float = 0.5 * (da + db)
		var half: float = maxf(0.5 * (db - da), 1.0)
		var avenues: Array = _avenues(s, dd, da, db)
		dinfo.append({"name": dd.name, "look": dd.look, "a": da, "b": db, "avenues": avenues, "rows": dd.rows, "traffic": float(dd.get("traffic", 0.0))})
		var first: int = out.size()
		for row in dd.rows:
			if int(row) == 0 and not bool(data().get("foreground", true)):
				continue   # the foreground row stands between the camera and the fight: empty until Camera frames it (each row has its own stream, so no other building moves)
			var r := SimRng.new(SimRng.deriveSeed(LAYOUT_SEED, "settle:%s:%s:row%d" % [s.id, dd.name, int(row)]))
			var x: float = da + r.range_(0.0, 6.0) * BH
			if s.has("gapFloor") and ends.has(int(row)):
				x = maxf(x, float(ends[int(row)]) + float(s.gapFloor))
			while x < db:
				# one fixed set of draws per candidate, used or not
				var uk: float = r.next()
				var kd: Dictionary = _pick(dd.kinds, uk)
				var uw: float = r.next()
				var ua: float = r.next()
				var g: float = _gauss(r)
				var ug: float = r.next()
				var seed_: float = r.next()
				var wr: Array = kd.width_bh if kd.has("width_bh") else dd.width_bh
				var hd: Dictionary = kd.height_bh if kd.has("height_bh") else dd.height_bh
				var w: float = (wr[0] + uw * (wr[1] - wr[0])) * BH
				var fillf: float = dd.depth_fill[0] + ua * (dd.depth_fill[1] - dd.depth_fill[0])
				var gap: float = (dd.gap_bh[0] + ug * (dd.gap_bh[1] - dd.gap_bh[0])) * BH
				var blocked: bool = false
				for av in avenues:
					if x < av[1] and x + w > av[0]:
						x = av[1]
						blocked = true
						break
				if blocked:
					continue
				if x + w > db:
					break
				var cx: float = x + w * 0.5
				var cen: float = maxf(0.0, 1.0 - absf(cx - dc) / half)
				var h_bh: float = hd.median * SimDetMath.exp(hd.spread * g) * (1.0 + float(hd.get("centre_bump", dd.height_bh.centre_bump)) * cen)
				h_bh = clampf(h_bh, hd.min, hd.max) * float(dd.row_h[int(row)])
				h_bh = minf(h_bh, SimConst.CEILING * CEILING_FRAC / BH)
				if int(row) == 0:
					h_bh = minf(h_bh, WorldTerrain.FG_H_MAX_BH)
				x += w + gap
				if float(s.get("parkShare", 0.0)) > 0.0 and _park(s, String(dd.name), avenues, cx):
					continue   # its block is a park (town-room.json)
				if not WorldTerrain._footOk(S, cx, w):
					rejected += 1
					continue
				var h: float = h_bh * BH
				# L1: the footprint lies inside its lane; the blocks are flush to their street, the scenery rows centred
				var ln: Dictionary = laneOfRow(int(row))
				if int(row) == 3 and s.has("rearDepth"):   # the rear row half as deep, not gone (town-room.json)
					ln = {"kind": ln.kind, "top": float(ln.top), "bottom": float(ln.top) - (float(ln.top) - float(ln.bottom)) * float(s.rearDepth)}
				var lw: float = float(ln.top) - float(ln.bottom)
				var dd_bh: float = clampf(lw * fillf, _dmin, lw)
				var amax: float = float(kd.get("aspect_max", data().get("aspect_max", 0.0)))
				if amax > 0.0:
					h = minf(h, amax * minf(w, dd_bh * BH))   # the aspect rule: no tower is thinner than a believable ratio of its height
				var zc: float = (float(ln.top) - dd_bh * 0.5) if ln.kind == "block" else 0.5 * (float(ln.top) + float(ln.bottom))
				ends[int(row)] = cx + w * 0.5
				out.append({"x": cx, "w": w, "d": dd_bh * BH, "h": h, "kind": kd.kind, "shape": kd.shape, "row": int(row),
					"z": zc * BH,
					"district": di, "landmark": 0, "seed": seed_, "hp_mult": 1.0, "pop_mult": 1.0, "dens": float(dd.pop_density) * float(dd.get("row_pop", [1.0, 1.0, 1.0, 1.0])[int(row)])})
		# landmarks: by rule, not by draw
		for lmr in dd.landmarks:
			var li: int = landmarkIndex(lmr.key)
			var lm: Dictionary = lms[li - 1]
			for n in range(int(lmr.get("count", 1))):
				var best: int = -1
				var bestd: float = 1.0e30
				var target: float = dc if lmr.place == "centre" else (da if lmr.place == "start" else db)
				for i in range(first, out.size()):
					var b: Dictionary = out[i]
					if b.landmark != 0 or b.row != int(lmr.row):
						continue
					var dist: float = absf(b.x - target)
					var lw2: float = float(lm.width_bh) * BH * 0.5
					var crosses: bool = false
					for av in avenues:
						if b.x - lw2 < av[1] and b.x + lw2 > av[0]:
							crosses = true
					if crosses:
						continue
					if dist < bestd:
						bestd = dist
						best = i
				var shift_x: float = NAN
				if best < 0:
					# no building of the row holds the landmark between the avenues: slide it into the nearest block that is wide enough
					# (a tight grid leaves a landmark of 9 fighter heights no candidate; the ones that fit above are unchanged)
					var lw3: float = float(lm.width_bh) * BH * 0.5
					for i in range(first, out.size()):
						var c: Dictionary = out[i]
						if c.landmark != 0 or c.row != int(lmr.row):
							continue
						var lo: float = da
						var hi: float = db
						for av in avenues:
							if av[1] <= c.x and av[1] > lo:
								lo = av[1]
							if av[0] >= c.x and av[0] < hi:
								hi = av[0]
						if hi - lo < lw3 * 2.0:
							continue
						var nx: float = clampf(c.x, lo + lw3, hi - lw3)
						var dist2: float = absf(nx - target)
						if dist2 < bestd:
							bestd = dist2
							best = i
							shift_x = nx
				if best < 0:
					continue
				var b2: Dictionary = out[best]
				if not is_nan(shift_x):
					b2.x = shift_x
				b2["was"] = {"shape": b2.shape, "h": b2.h, "w": b2.w, "d": b2.d, "kind": b2.kind, "hp_mult": b2.hp_mult, "pop_mult": b2.pop_mult}   # what it was before it became the landmark (WorldPlan.oneSet)
				b2.landmark = li
				b2.shape = lm.shape
				b2.h = float(lm.height_bh) * BH
				b2.w = float(lm.width_bh) * BH
				var lnl: Dictionary = laneOfRow(int(b2.row))
				b2.d = minf(b2.w * 0.9, (float(lnl.top) - float(lnl.bottom)) * BH)
				if lnl.kind == "block":
					b2.z = (float(lnl.top) * BH) - b2.d * 0.5
				b2.kind = "tower" if lm.height_bh >= 12.0 else "house"
				b2.hp_mult = float(lm.hp_mult)
				b2.pop_mult = float(lm.pop_mult)
				if s.has("gapFloor"):
					ends[int(b2.row)] = maxf(float(ends.get(int(b2.row), -1.0e30)), float(b2.x) + float(b2.w) * 0.5)
				# the landmark's footprint takes the room it needs: the neighbours it overlaps in its row go
				var low: int = 0 if s.has("gapFloor") else first   # with a floor, the district before it gives way too
				for i in range(out.size() - 1, low - 1, -1):
					if i != best and out[i].row == b2.row and absf(out[i].x - b2.x) < (out[i].w + b2.w) * 0.5 + float(s.get("gapFloor", 0.0)):
						out.remove_at(i)
						if i < first:
							first -= 1
						if i < best:
							best -= 1
				# a plaza: the foreground row is cleared in front of it
				for i in range(out.size() - 1, first - 1, -1):
					var f: Dictionary = out[i]
					if f.row == 0 and absf(f.x - b2.x) < (f.w + b2.w) * 0.5 + 2.0 * BH:
						out.remove_at(i)
						if i < best:
							best -= 1
		di += 1
	assignPeople(out, float(s.pop_share))
	for b in out:
		sizeUp(b)
	out.sort_custom(func(p, q): return p.x < q.x or (p.x == q.x and p.row < q.row))
	return {"buildings": out, "span": sp, "districts": dinfo, "rejected": rejected}


## RL-214: whether landmark `index` (1-based, as a building's `landmark`; 0 is none) is never a target for a launch or an arrival (its data line `noTarget`). The director's candidate lists and arrival scores skip it.
static func noTarget(index: int) -> bool:
	var lms: Array = data().get("landmarks", [])
	if index < 1 or index > lms.size():
		return false
	return bool(lms[index - 1].get("noTarget", false))
