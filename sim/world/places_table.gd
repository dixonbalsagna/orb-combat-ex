class_name WorldPlacesTable
## Where the towns of the changed planets stand (data/biomes/places-new-planet.json; docs/world/towns-on-new-ground.md): today's towns, each where it stood unless the changed ground would cost it
## buildings, then moved a short way. Written by sim/world/tools/places_bake.gd. It is read only for a generation 3 planet with no dials, at a size and seed the file holds, and only while the ground
## data is what the file was made on (its key). Otherwise a planet's towns are drawn as ever.

const PATH := "res://data/biomes/places-new-planet.json"

static var ignore: bool = false   # the bake tool only: draw as ever
static var _loaded: bool = false
static var _d: Dictionary = {}
static var _file: String = ""


static func data() -> Dictionary:
	if not _loaded:
		_loaded = true
		var text: String = FileAccess.get_file_as_string(PATH) if FileAccess.file_exists(PATH) else ""
		var j = JSON.parse_string(text) if text != "" else null
		_d = j if j is Dictionary else {}
		_file = text.sha256_text().left(16)
	return _d


## What the towns' places depend on: the ground, the biomes, the site scores, the rivers (a town keeps back from a big one), the planet's numbers and each size's counts.
static func key() -> String:
	var parts: Array = [WorldClimate.dataHash(), WorldLand.dataHash(), WorldSites.dataHash(), WorldRivers.dataHash() if WorldRivers.enabled() else "", WorldDeep.key(), JSON.stringify(WorldPlanet.cfg())]
	for name in WorldPlanetSize.names(true):
		parts.append(JSON.stringify(WorldPlanetSize.placesFor(WorldPlanetSize.colsOf({"planet": 1, "planetSize": name}))))
	return "|".join(PackedStringArray(parts)).sha256_text()


static func used() -> bool:
	return not ignore and not data().is_empty() and WorldDials.keyInt() == 0 and str(data().get("key", "")) == key()


## The file's towns for this planet at the size in force: [[kind, x, y, z, radius], ...], x y z as bits. Empty when the file does not serve it.
static func rowsFor(P: WorldPlanet.Planet) -> Array:
	if P.gen < 3 or P.dials != 0 or not used():
		return []
	return (data().sizes as Dictionary).get(str(SimConst.PLANET_NC), {}).get(str(P.seed), [])


static func apply(P: WorldPlanet.Planet, rows: Array) -> void:
	P.n = rows.size()
	P.kind = PackedByteArray()
	P.px = PackedFloat64Array()
	P.py = PackedFloat64Array()
	P.pz = PackedFloat64Array()
	P.rad = PackedFloat64Array()
	P.people = PackedInt32Array()
	for r in rows:
		P.kind.append(int(r[0]))
		P.px.append(SimMathx.f64(str(r[1])))
		P.py.append(SimMathx.f64(str(r[2])))
		P.pz.append(SimMathx.f64(str(r[3])))
		P.rad.append(float(r[4]))
	P.people.resize(P.n)
	for k in range(P.n):
		P.people[k] = int(P.rad[k] * P.rad[k] / 1000000.0 * 100.0)


## Added to a planet's data hash and cache key while the file is in use.
static func tag() -> String:
	return "/towns" + _file if used() else ""
