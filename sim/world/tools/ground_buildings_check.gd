extends "res://sim/world/tools/check_base.gd"
## No building stands on ice or a peak (the planet toy's rule, 2026-12-19). Ends on "GROUND BUILDINGS: N check(s) failed".
##   godot --headless --path . --script res://sim/world/tools/ground_buildings_check.gd [-- --negative-control]
## Rows, on three medium planets: no building's own point is on mountains, ice sheet or sea ice (climate.json's fine list, by the bake); most buildings and every place are still there.
## The negative control lets them stand, as before: the first row must fail. Run it with a clean user folder (godot-run.sh --fresh): a cached town layout would keep the rule's.

var bad: int = 0


func ok(c: bool, what: String) -> void:
	print("  ", "ok  " if c else "FAIL", " ", what)
	if not c:
		bad += 1


func _init() -> void:
	WorldPlan.onIceAsBefore = OS.get_cmdline_user_args().has("--negative-control")
	for sd in [7, 11, 23]:
		var S: SimState = SimCore.createSim()
		SimCore.newMatch(S, sd, {"p1": false, "p2": false}, {"horde": false, "intro": false, "planet": sd, "touch": 3, "planetGen": 3, "planetSize": "medium"})
		var P: WorldPlanet.Planet = SimField._planet(S.frame.seed, S.frame.gen)
		var on: int = 0
		var places: Dictionary = {}
		for i in range(S.buildings.size()):
			places[S.buildings[i].place] = true
			if WorldPlan.BARRED_FINE.has(WorldField.fineBake(P, S.bDir[3 * i], S.bDir[3 * i + 1], S.bDir[3 * i + 2])):
				on += 1
		print("seed %d, %d buildings in %d places" % [sd, S.buildings.size(), places.size()])
		ok(on == 0, "no building stands on ice or a peak (%d of %d)" % [on, S.buildings.size()])
		ok(S.buildings.size() > 2500 and places.size() >= 48, "the places are still there")
		SimCore.dispose(S)
	WorldPlan.onIceAsBefore = false
	print("GROUND BUILDINGS: %d check(s) failed" % bad)
	end_check()
