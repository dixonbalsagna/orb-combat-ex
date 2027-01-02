class_name WorldTownRoom
extends RefCounted
## Room between buildings (data/biomes/town-room.json; docs/world/pending/town-room/). The switch works on a place's copy of its archetype, as
## WorldDensity does, before the place is laid: a floor under the gaps, a low row on the street, a shallow rear row and one of three looks
## (block length, gap, parks). Off: apply does nothing and nothing here is hashed.

const PATH := "res://data/biomes/town-room.json"
const NARROW: float = 5.0   # bh: the lane table's street (data/biomes/lanes.json)

static var _d: Dictionary = {}


static func data() -> Dictionary:
	if _d.is_empty():
		var j = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_d = j if j is Dictionary else {"enabled": false}
	return _d


static func on() -> bool:
	return data().get("enabled", false) == true


## For checks.
static func setOn(v: bool) -> void:
	data()["enabled"] = v


## Place id's look, 0 to 2: the data's forced one, else the town's own field, else drawn from the planet's seed and the place.
static func look(P: WorldPlanet.Planet, id: int) -> int:
	var n: int = (data().get("looks", []) as Array).size()
	if n == 0:
		return 0
	var force: int = int(data().get("look", -1))
	if force >= 0:
		return mini(force, n - 1)
	if id < P.townLook.size() and P.townLook[id] >= 0:
		return mini(P.townLook[id], n - 1)
	return mini(int(SimRng.keyed(P.seed, "town.look", id) * float(n)), n - 1)


## Place id's street width by its look, bh, to the quarter: drawn between the look's least and most. The fight's own street does not use it.
static func streetBh(P: WorldPlanet.Planet, id: int) -> float:
	var r: Array = data().looks[look(P, id)].streetBh
	var w: float = float(r[0]) + (float(r[1]) - float(r[0])) * SimRng.keyed(P.seed, "town.street", id)
	return floorf(w * 4.0 + 0.5) / 4.0


## How much wider than the lane table's a far place's streets are, units. 0 with the switch off.
static func extra(P: WorldPlanet.Planet, id: int) -> float:
	if not on() or WorldClimate.genNow() < 2:
		return 0.0
	var ex: float = maxf(0.0, streetBh(P, id) - NARROW) * 75.0
	if ex <= 0.0 or int(P.kind[id]) != WorldPlanet.KIND_CITY:
		return ex
	# a city's wider streets push its strips apart, and the outer ones get shorter or no longer fit in it: the widening gives way until the strips hold
	# stripKeep (town-room.json) of the length they have at today's streets
	var least: float = float(data().stripKeep) * stripLen(P, id, 0.0)
	for i in range(10, 0, -1):
		if stripLen(P, id, ex * float(i) / 10.0) >= least:
			return ex * float(i) / 10.0
	return 0.0


## The length of a city's strips at street width ex, in columns (plan.gd lays the same strips).
static func stripLen(P: WorldPlanet.Planet, id: int, ex: float) -> float:
	var pd: Dictionary = WorldField.data().get("plans", {})
	var kmax: int = int(pd.get("bandsCity", 2))
	var pitch: float = float(pd.get("pitchBH", 32.0)) * 75.0 + 3.0 * ex
	var rr: float = float(P.rad[id])
	var sum: float = 0.0
	for kb in range(-kmax, kmax + 1):
		var vk: float = float(kb) * pitch
		if absf(vk) >= rr:
			continue
		var half: int = mini(int(sqrt(rr * rr - vk * vk) / SimConst.COL), SimConst.NC / 2 - 2)
		if half >= 20:
			sum += float(half)
	return sum


## Where a plan's row moves, across, when its streets are ex units wider: the front street opens about its middle, each row behind stands
## back by the streets in front of it. The two scenery rows keep today's place against the neighbouring band's block rows (a band
## is 3 ex wider): the foreground row against the block of the band behind, the rear row against the block of the band in front.
static func rowShift(row: int, ex: float) -> float:
	match row:
		0:
			return 1.5 * ex
		1:
			return -0.5 * ex
		2:
			return -1.5 * ex
	return -3.5 * ex


## The rear scenery lane's share of its depth: 1 with the switch off.
static func rearShare() -> float:
	return float(data().rearDepth) if on() and WorldClimate.genNow() >= 2 else 1.0


## Makes the archetype's copy `sd` (the caller owns it; already through WorldDensity.apply) a place of look lk. seed_: the planet's, for the parks.
static func apply(sd: Dictionary, city: bool, lk: int, seed_: int) -> void:
	if not on() or WorldClimate.genNow() < 2:
		return
	var today: Dictionary = sd.duplicate(true) if city else {}   # the city as it is laid without town_room
	var d: Dictionary = data()
	var kind: String = "city" if city else "town"
	var L: Dictionary = d.looks[lk]
	var least: float = maxf(float(d.gapFloorBh[kind]), float(L.gapBh[kind]))
	var gm: float = 1.0
	if city and WorldDensity.on():
		gm = float(d.cityGapMul) / maxf(float(WorldDensity.data().city.gapMul), 0.01)
	var cap: float = float(d.frontMaxBh)
	var lms: Array = WorldSettle.data().get("landmarks", [])
	var back: int = int(d.frontLandmarkRow)
	for dd in sd.districts:
		var g: Array = dd.gap_bh
		dd.gap_bh = [maxf(float(g[0]) * gm, least), maxf(float(g[1]) * gm, least)]
		var bl: Array = dd.block_bh
		dd.block_bh = [float(bl[0]) * float(L.blockMul), float(bl[1]) * float(L.blockMul)]
		# the row on the street: its heights scaled so the tallest it could draw is the cap
		var tall: float = float(dd.height_bh.max)
		for kd in dd.kinds:
			if kd.has("height_bh"):
				tall = maxf(tall, float(kd.height_bh.max))
		var rh: Array = (dd.row_h as Array).duplicate()
		rh[1] = minf(float(rh[1]), cap / maxf(tall, 0.01))
		dd.row_h = rh
		var rows: Array = []
		for r in dd.rows:
			rows.append(int(r))
		var marks: Array = []
		for lmr in dd.get("landmarks", []):
			var m: Dictionary = (lmr as Dictionary).duplicate()
			var li: int = WorldSettle.landmarkIndex(String(m.key))
			if int(m.row) == 1 and li > 0 and float(lms[li - 1].height_bh) > cap:
				m.row = back
				if not rows.has(back):
					rows.append(back)
					rows.sort()
			marks.append(m)
		dd.rows = rows
		dd.landmarks = marks
	sd["gapFloor"] = least * 75.0
	sd["rearDepth"] = float(d.rearDepth)
	sd["parkShare"] = float(L.parkShare)
	sd["parkSeed"] = seed_
	if city:
		sd["short"] = {"gap": float(d.gapFloorBh.city), "share": float(d.shortShare), "today": today}
