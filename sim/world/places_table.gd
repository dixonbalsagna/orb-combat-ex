class_name WorldPlacesTable
## Where the towns of the changed planets stand (data/biomes/places-new-planet.json; docs/world/towns-on-new-ground.md): today's towns, each where it stood unless the changed ground would cost it
## buildings, then moved a short way. Written by sim/world/tools/places_bake.gd. It is read only for a generation 3 planet with no dials, at a size and seed the file holds, and only while the ground
## data is what the file was made on (its "made": one mark for each data file it depends on). Otherwise a planet's towns are drawn as ever, and with the planet
## change on that is said in the log, naming each file that changed.

const PATH := "res://data/biomes/places-new-planet.json"

static var ignore: bool = false   # the bake tool only: draw as ever
static var _loaded: bool = false
static var _d: Dictionary = {}
static var _file: String = ""
static var _marks: Dictionary = {}   # this process's marks, read once (rivers.json: see made())
static var _said: String = ""       # the warning already given


static func data() -> Dictionary:
	if not _loaded:
		_loaded = true
		var text: String = FileAccess.get_file_as_string(PATH) if FileAccess.file_exists(PATH) else ""
		var j = JSON.parse_string(text) if text != "" else null
		_d = j if j is Dictionary else {}
		_file = text.sha256_text().left(16)
	return _d


## What the towns' places depend on, file by file: {data file: a mark of what was read from it}. A file the planet change switches (ocean, ranges, rivers) is marked by its
## numbers alone, without "enabled" and "_about", so a switch thrown in the file or in the process leaves the mark as it was. rivers.json is marked only while the big
## rivers are on: rows made with them keep back from a course that is then not cut, so they serve with the rivers off; rows made without them do not serve with them on.
static func made() -> Dictionary:
	if _marks.is_empty():
		var sizes: Array = []
		for name in WorldPlanetSize.names(true):
			sizes.append(JSON.stringify(WorldPlanetSize.placesFor(WorldPlanetSize.colsOf({"planet": 1, "planetSize": name}))))
		WorldLand.dataHash()   # loads land.json
		_marks = {
			"climate.json": _mark(WorldClimate.dataHash()),
			"land.json": _mark(WorldLand._hash),
			"sites.json": _mark(WorldSites.dataHash()),
			"ocean.json": _numbers("res://data/biomes/ocean.json"),
			"ranges.json": _numbers("res://data/biomes/ranges.json"),
			"planet.json": _filed(WorldPlanet.PATH),
			"sizes.json": _mark("|".join(PackedStringArray(sizes))),
		}
		if WorldLand.K_B_ON:
			_marks["plates-b.json"] = _mark(WorldPlateB.dataHash())
		_marks["rivers.json"] = _numbers("res://data/biomes/rivers.json")
	var out: Dictionary = _marks.duplicate()
	if not WorldRivers.enabled():
		out.erase("rivers.json")
	if WorldRanges.isOn() and not WorldRanges.rule.is_empty():   # the giants move the ground the places were laid on; off, the file is not listed and nothing is stale
		out["giants.json"] = _mark(str(WorldRanges.rule))
	return out


static func _mark(text: String) -> String:
	return text.sha256_text().left(16)


## planet.json as the FILE has it, not as this process holds it: a check pins the opening in memory (WorldPin.oldOpening writes touchClear), no town stands by those
## settings, and a table refused for it played towns and pads no player gets. The same mark as the bake's (WorldPlanet.cfg() is the file, parsed).
static func _filed(path: String) -> String:
	var j = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	return _mark(JSON.stringify(j) if j is Dictionary else "")


static func _numbers(path: String) -> String:
	var j = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if not (j is Dictionary):
		return _mark("")
	j.erase("enabled")
	j.erase("_about")
	return _mark(JSON.stringify(j))


## The data files whose numbers are not what the table was made on, in name order; empty: the table is in date.
static func changed() -> PackedStringArray:
	var was: Dictionary = data().get("made", {}) if data().get("made", {}) is Dictionary else {}
	var now: Dictionary = made()
	var out := PackedStringArray()
	for f in now:
		if str(was.get(f, "")) != str(now[f]):
			out.append("data/biomes/" + str(f))
	out.sort()
	return out


## The planet change that the towns moved for (its deep sea and its ranges) is on.
static func wanted() -> bool:
	return WorldDeep.on() and WorldRanges.tag() != ""


static func used() -> bool:
	if ignore or data().is_empty() or WorldDials.keyInt() != 0 or not wanted():
		return false
	var off: PackedStringArray = changed()
	if off.is_empty():
		return true
	var say: String = "%s is out of date: %s changed since it was made. The planets' towns are drawn as if there were no table (make it again: sim/world/tools/places_bake.gd)." % [PATH.trim_prefix("res://"), ", ".join(off)]
	if say != _said:
		_said = say
		push_warning(say)
	return false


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
