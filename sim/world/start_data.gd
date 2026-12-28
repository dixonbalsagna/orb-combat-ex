class_name WorldStartData
extends RefCounted
## data/biomes/starts.json, read once. In its own script, naming no other class: the match's world (planet_world.gd openingHover) reads levelBH, and it is part of the core's first load, which must
## not pull the director in (sim/core/tools/load_split.gd). WorldStarts, which does name the core, reads the same numbers through here.

const PATH := "res://data/biomes/starts.json"
const SCHEMA := "biomes.starts/1"
const BH := 75.0

static var _d: Dictionary = {}
static var _loaded: bool = false
static var _errors: Array = []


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
		_errors.append("starts.json: cannot open " + PATH)
		return
	var j = JSON.parse_string(f.get_as_text())
	if not (j is Dictionary) or j.get("schema", "") != SCHEMA:
		_errors.append("starts.json: not a %s object" % SCHEMA)
		return
	for k in ["points", "bearings", "keep", "enough", "stepBH", "levelBH", "standDeg", "patchBH", "first", "any", "sea", "town", "repeat", "seen", "river"]:
		if not j.has(k):
			_errors.append("starts.json: no " + k)
			return
	_d = j
