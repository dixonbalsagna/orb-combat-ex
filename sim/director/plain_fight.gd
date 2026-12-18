class_name DirPlainFight
extends RefCounted
## The plain fight (Game Design, rulings-2026-12-18.md section 1; ADR 0014 and its amendment: pillar 5 leaves the fight). With it on,
## nothing in a fight reads a fighter's care, role or meters, or how lived-in a place is: the computer doesn't roam toward or away from
## towns, doesn't lean at walls, and every launch, throw and swing scores the same whichever fighter attacks. Off is today's game.
## The old terms stay in code and data behind it, for the campaign's events. Read by Encounter's code and by Simulation's and Combat's
## (DirPlainFight.on()). data/director/plain_fight.json "enabled"; tools/lint-city-ai.mjs checks the reads it covers.

const PATH: String = "res://data/director/plain_fight.json"

static var _d = null
static var _text: String = ""
static var _force: int = -1   # tools and the trial: -1 the data's switch, 0 off, 1 on


static func _ensure() -> void:
	if _d == null:
		_text = FileAccess.get_file_as_string(PATH)
		_d = JSON.parse_string(_text)
		if not (_d is Dictionary):
			push_error("DirPlainFight: could not parse " + PATH)
			_d = {}


static func dataText() -> String:
	_ensure()
	return _text


static func on() -> bool:
	if _force >= 0:
		return _force == 1
	_ensure()
	return bool(_d.get("enabled", false))


static func setForce(v: int) -> void:
	_force = v
