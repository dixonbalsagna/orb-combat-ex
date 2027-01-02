extends "res://sim/world/tools/check_base.gd"
## No building stands in the sea (Orb, 2026-12-19; docs/world/playtest-1219.md). Ends on "SEA BUILDINGS: N check(s) failed".
##   godot --headless --path . --script res://sim/world/tools/sea_buildings_check.gd [-- --negative-control]
## Rows, on three medium planets: every building's ground at its own planet point is at or over the sea (the bake with the records), street buildings and far ones counted apart; most buildings are still there.
## A third row reads the fine ground (what is drawn near the line) under each centre and four corners. The placing reads the bake only (the fine read cost over a second of every match start), so a few corners at a shore may still dip: under 1 in 150.
## The negative control judges them as before: the rows must fail.

var bad: int = 0


func ok(c: bool, what: String) -> void:
	print("  ", "ok  " if c else "FAIL", " ", what)
	if not c:
		bad += 1


func _init() -> void:
	WorldPlan.wetAsBefore = OS.get_cmdline_user_args().has("--negative-control")
	var streets: int = 0   # planets read whose fight street stands over 150 buildings: three are needed, and every planet looked at keeps every row
	for sd in [7, 11, 23, 29, 31, 42, 5, 9]:
		if streets >= 3:
			break
		var S: SimState = SimCore.createSim()
		SimCore.newMatch(S, sd, {"p1": false, "p2": false}, {"horde": false, "intro": false, "planet": sd, "touch": 3, "planetGen": 3, "planetSize": "medium"})
		var P: WorldPlanet.Planet = SimField._planet(S.frame.seed, S.frame.gen)
		print("seed %d, %d buildings" % [sd, S.buildings.size()])
		var wet := [0, 0]
		var n := [0, 0]
		var fineWet: int = 0
		for i in range(S.buildings.size()):
			var k: int = 0 if S.buildings[i].pop > 0.0 else 1
			n[k] += 1
			var h: float = WorldField.applyRecords(S, S.bDir[3 * i], S.bDir[3 * i + 1], S.bDir[3 * i + 2], WorldField.heightBake(P, S.bDir[3 * i], S.bDir[3 * i + 1], S.bDir[3 * i + 2]), P)
			if h < -0.5:
				wet[k] += 1
			var b = S.buildings[i]
			var c: Array = [S.bDir[3 * i], S.bDir[3 * i + 1], S.bDir[3 * i + 2]]
			var e: Array = WorldPlanet._unit(WorldPlanet._cross([0.0, 1.0, 0.0], c))
			var nn: Array = WorldPlanet._cross(c, e)
			for p in [[0.0, 0.0], [-0.5, -0.5], [-0.5, 0.5], [0.5, -0.5], [0.5, 0.5]]:
				var u: float = p[0] * minf(b.g.w, b.g.d) / P.R
				var v: float = p[1] * minf(b.g.w, b.g.d) / P.R
				var q: Array = WorldPlanet._unit([c[0] + u * e[0] + v * nn[0], c[1] + u * e[1] + v * nn[1], c[2] + u * e[2] + v * nn[2]])
				if WorldField.applyRecords(S, q[0], q[1], q[2], WorldField.height(P, q[0], q[1], q[2]), P) < -0.5:
					fineWet += 1
					break
		if n[0] > 150:
			streets += 1
		ok(wet[0] == 0, "no street building stands in the sea (%d of %d)" % [wet[0], n[0]])
		ok(wet[1] == 0 and n[1] > 2000, "no far building stands in the sea (%d of %d)" % [wet[1], n[1]])
		ok(fineWet * 150 <= S.buildings.size(), "on the fine ground, under 1 building in 150 has its centre or a corner below the sea (%d of %d)" % [fineWet, S.buildings.size()])
		SimCore.dispose(S)
	ok(streets >= 3, "three planets with a fight street of over 150 buildings are found (%d)" % streets)
	WorldPlan.wetAsBefore = false
	print("SEA BUILDINGS: %d check(s) failed" % bad)
	end_check()
