class_name WorldDials
extends RefCounted
## The planet dials (Game Design ruling 2026-12-06; docs/world/planet-dials.md; data/biomes/dials.json). A match's setup names three steps, whole numbers from -2 to +2: dialCities,
## dialClimate, dialWater. use(setup) puts them in force for the planet the match makes (planet_world.gd gen; a host that loads a planet ahead of the match, and the replay header, do the same:
## docs/world/pending/planet-dials/). Step 0 on every dial, no step named, or enabled false in the data: nothing here changes anything, and key() is "" so no hash, cache key or planet memo moves.
## The steps change three numbers of a planet: its city and town counts (over, on the made planet's own data), its sea level (over) and the equator's warmth (WorldClimate.useEq).

const PATH := "res://data/biomes/dials.json"
const SCHEMA := "biomes.dials/1"
const KEYS: Array = ["dialCities", "dialClimate", "dialWater"]

static var _d: Dictionary = {}
static var _loaded: bool = false
static var _errors: Array = []
static var _hash: String = ""
static var _on: Array = [0, 0, 0]   # the steps in force: cities, climate, water


static func data() -> Dictionary:
	if not _loaded:
		_load()
	return _d


static func dataErrors() -> Array:
	if not _loaded:
		_load()
	return _errors


static func _load() -> void:
	_loaded = true
	_errors = []
	_d = {}
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		_errors.append("dials.json: cannot open " + PATH)
		return
	var text: String = f.get_as_text()
	var j = JSON.parse_string(text)
	if not (j is Dictionary) or j.get("schema", "") != SCHEMA:
		_errors.append("dials.json: not a %s object" % SCHEMA)
		return
	for k in ["cities", "climate", "water", "bearings"]:
		if k == "bearings" and not j.has(k):
			continue
		if not (j.get(k, null) is Array) or j[k].size() != 5:
			_errors.append("dials.json: %s needs five numbers (steps -2 to +2)" % k)
			return
		for v in j[k]:
			if not (v is float or v is int):
				_errors.append("dials.json: %s holds a value that is not a number" % k)
				return
	if float(j.cities[2]) != 1.0:
		_errors.append("dials.json: step 0 of cities is 1.0")
		return
	_d = j
	_hash = str(text.hash())


static func enabled() -> bool:
	return data().get("enabled", false) == true


## The three steps a setup names, each clamped to -2..+2; [0, 0, 0] with the switch off.
static func stepsOf(setup: Dictionary) -> Array:
	var out: Array = [0, 0, 0]
	if not enabled():
		return out
	for i in range(3):
		out[i] = clampi(int(setup.get(KEYS[i], 0)), -2, 2)
	return out


## Puts a setup's steps in force; returns the steps that were, for restore (a host that asks about another setup's planet puts them back, as it does the size).
static func use(setup: Dictionary) -> Array:
	var was: Array = _on.duplicate()
	_on = stepsOf(setup)
	_applyClimate()
	return was


static func restore(was: Array) -> void:
	_on = was.duplicate()
	_applyClimate()


static func steps() -> Array:
	return _on.duplicate()


static func active() -> bool:
	return _on[0] != 0 or _on[1] != 0 or _on[2] != 0


static func _applyClimate() -> void:
	if _on[1] != 0 and enabled():
		WorldClimate.useEq(float(data().climate[int(_on[1]) + 2]))
	else:
		WorldClimate.useEq(NAN)   # the data's own


## "" for step 0 on every dial (and with the switch off); else the data and the steps, folded into WorldPlanet.dataHash and the planet memo's key.
static func key() -> String:
	if not active():
		return ""
	return "/dials%d%d%d.%s" % [int(_on[0]) + 2, int(_on[1]) + 2, int(_on[2]) + 2, _hash]


## A small integer for the planet memo's key; 0 for no dials.
static func keyInt() -> int:
	if not active():
		return 0
	return (int(_on[0]) + 2) * 25 + (int(_on[1]) + 2) * 5 + (int(_on[2]) + 2) + 1


## The planet's own numbers with the steps in force laid over them: counts scaled (rounded, at least one), the sea level named. The same dictionary when no dial is on.
static func over(c: Dictionary) -> Dictionary:
	if not active():
		return c
	var o: Dictionary = c.duplicate()
	var d: Dictionary = data()
	if _on[0] != 0:
		var m: float = float(d.cities[int(_on[0]) + 2])
		o["cities"] = maxi(1, roundi(float(c.cities) * m))
		o["towns"] = maxi(1, roundi(float(c.towns) * m))
		if d.has("bearings"):   # fewer places need more candidate rings through the opening before one meets the picker's minimum (planet.json randomBearings; 0 in the table keeps the planet's own)
			var b: int = int(d.bearings[int(_on[0]) + 2])
			if b > 0:
				o["randomBearings"] = b
	if _on[2] != 0:
		o["seaShift"] = float(d.water[int(_on[2]) + 2])
	return o
