extends "res://sim/world/tools/check_base.gd"
# The first match a process lays has the same lakes as every later one (World, 2026-12-02; Netcode's finding: two PCs with different build histories could part after a turn). From the repo root:
#   godot --headless --path . --script res://sim/world/tools/lake_first_build_check.gd -- [--negative-control]
# Netcode's setup (planet 7, Small, no intro), seeds 4242, 77 and 999: with the planet and its field forgotten, a match is built, then built again; every record of S.fieldRecs (the lakes' nodes and dug floors among
# them) is the same bytes, and so is a third build. The same on Medium (seed 4242). --negative-control reads a lake's twin nodes without filling them first (WorldWaterRec.twinsUnfilled), as before: the Small rows
# must fail.

var fails: int = 0


func ok(c: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if c else "FAIL", what])
	if not c:
		fails += 1


func _recs(seed_: int, size: String) -> Array:
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed_, {"p1": true, "p2": true}, {"v2": [true, true], "assists": [[], []], "intro": false, "horde": false, "planet": seed_, "planetSize": size})
	var out: Array = []
	for r in S.fieldRecs:
		out.append(var_to_bytes(r))
	SimCore.dispose(S)
	return out


## The indices of the records that differ (and -1 when the counts differ).
func _differ(a: Array, b: Array) -> Array:
	var out: Array = []
	if a.size() != b.size():
		out.append(-1)
	for i in range(mini(a.size(), b.size())):
		if a[i] != b[i]:
			out.append(i)
	return out


func _row(seed_: int, size: String) -> void:
	WorldPlanet.forget()
	var first: Array = _recs(seed_, size)
	var second: Array = _recs(seed_, size)
	var third: Array = _recs(seed_, size)
	var d12: Array = _differ(first, second)
	var d23: Array = _differ(second, third)
	ok(first.size() > 0 and d12.is_empty() and d23.is_empty(), "%s, seed %d: the first build's %d records are the later builds' (records that differ, first against second %s; second against third %s)" % [size, seed_, first.size(), str(d12), str(d23)])


func _init() -> void:
	var negative: bool = Array(OS.get_cmdline_user_args()).has("--negative-control")
	WorldWaterRec.twinsUnfilled = negative
	WorldFieldCache.enabledOverride = 0
	for seed_ in [4242, 77, 999]:
		_row(seed_, "small")
	_row(4242, "medium")
	_row(4242, "big")
	print("LAKEFIRST: %d check(s) failed%s" % [fails, " (negative control)" if negative else ""])
	end_check(0)
