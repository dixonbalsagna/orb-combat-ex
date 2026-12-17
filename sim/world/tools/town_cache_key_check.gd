extends "res://sim/world/tools/check_base.gd"
# The town a match builds does not depend on what was played before it (World, 2026-11-30; sim/world/plan.gd groundDigest): two machines with different histories must start the same match in the same state, or online play and
# replays part ways. From the repo root:
#   godot --headless --path . --script res://sim/world/tools/town_cache_key_check.gd -- [--negative-control]
# At Small, Medium and Big on planet 7, the same last match (touch 3) three ways: with nothing kept (fresh), after a match at touch 0, and after a match at touch 1. The state hash at tick 0 must be one and the same.
# --negative-control reuses the kept places whatever ground they were laid on, as before: the Big rows must fail.

var fails: int = 0


func ok(c: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if c else "FAIL", what])
	if not c:
		fails += 1


# [state hash at tick 0, buildings] of a match at `touch`
func _match(size: String, touch: int) -> Array:
	WorldClimate.useGen(3)
	WorldPlanet.forget()
	var S := SimCore.createSim()
	SimCore.newMatch(S, 12345, {"p1": true, "p2": true}, {"intro": false, "horde": false, "planet": 7, "touch": touch, "planetGen": 3, "planetSize": size})
	var out: Array = [str(SimHash.stateHash(S).gameplay), S.buildings.size()]
	SimCore.dispose(S)
	return out


func _clear() -> void:
	for fn in DirAccess.get_files_at(WorldFieldCache.dir()):
		DirAccess.remove_absolute(WorldFieldCache.dir() + fn)


func _init() -> void:
	var negative: bool = Array(OS.get_cmdline_user_args()).has("--negative-control")
	var t0: int = Time.get_ticks_msec()
	WorldPlan.keptAnyGround = negative
	WorldFieldCache.dirOverride = "user://field-cache-town-key-check/"
	WorldFieldCache.enabledOverride = 1
	DirAccess.make_dir_recursive_absolute(WorldFieldCache.dir())
	for size in ["small", "medium", "big"]:
		_clear()
		var fresh: Array = _match(size, 3)   # nothing kept: the town this match should build on every machine
		for first in [0, 1]:
			_clear()
			_match(size, first)
			var after: Array = _match(size, 3)
			ok(after[0] == fresh[0], "%s, touch 3 after touch %d: hash %s, %d buildings (fresh %s, %d)" % [size, first, after[0], after[1], fresh[0], fresh[1]])
	_clear()
	DirAccess.remove_absolute(WorldFieldCache.dir())
	WorldFieldCache.dirOverride = ""
	WorldFieldCache.enabledOverride = -1
	WorldPlan.keptAnyGround = false
	print("  info %.0f s" % [(Time.get_ticks_msec() - t0) / 1000.0])
	print("TOWNCACHEKEY: %d check(s) failed%s" % [fails, " (negative control)" if negative else ""])
	end_check(0 if fails == 0 else 1)
