extends "res://sim/world/tools/check_base.gd"
## Flat buildings (Orb, 2026-12-19; docs/world/playtest-1219.md): a building far to the side of the first line was squeezed by the strip map to a sliver. Ends on "FLAT BUILDINGS: N check(s) failed".
##   godot --headless --path . --script res://sim/world/tools/flat_buildings_check.gd [-- --negative-control]
## Rows, on three medium planets: every building is as wide on the planet (its map width by cos(z / R)) as a building is meant to be, but for those at the map's very poles; far buildings are many, so the row
## is not vacuous; no two buildings of one place and row stand in each other; a beam's damage reaches a street building at its x and leaves one far to the side alone. The negative control lays them as before:
## the width row must fail.

const LEAST: float = 85.0    # no building is planned narrower than this (a chimney, about 90)
const MOST: float = 850.0    # ... or wider (a warehouse, about 830)

var bad: int = 0


func ok(c: bool, what: String) -> void:
	print("  ", "ok  " if c else "FAIL", " ", what)
	if not c:
		bad += 1


func _init() -> void:
	WorldPlan.noMapWidth = OS.get_cmdline_user_args().has("--negative-control")
	for sd in [7, 23, 3]:
		var S: SimState = SimCore.createSim()
		SimCore.newMatch(S, sd, {"p1": false, "p2": false}, {"horde": false, "intro": false, "planet": sd, "touch": 3, "planetGen": 3, "planetSize": "medium"})
		var P: WorldPlanet.Planet = SimField._planet(S.frame.seed, S.frame.gen)
		var R: float = SimField.R
		print("seed %d, %d buildings" % [sd, S.buildings.size()])
		var far: int = 0
		var thin: int = 0
		var wide: int = 0
		var least: float = 1.0e9
		var by: Dictionary = {}
		for b in S.buildings:
			var c: float = cos(float(b.g.z) / R)
			var tw: float = float(b.g.w) * c
			if c < 0.99:
				far += 1
			if c >= 0.1:
				least = minf(least, tw)
				if tw < LEAST:
					thin += 1
				if tw > MOST:
					wide += 1
			var k: String = "%d:%d" % [b.place, int(b.row)]
			if not by.has(k):
				by[k] = []
			by[k].append(b)
		ok(far > 1000, "far buildings are many (%d of %d stand where the map narrows by more than 1%%)" % [far, S.buildings.size()])
		ok(thin == 0 and wide == 0, "every building's true width is a building's: none under %.0f, none over %.0f (%d thin, %d wide; the narrowest %.0f)" % [LEAST, MOST, thin, wide, least])
		var over: int = 0
		for k in by:
			var L: Array = by[k]
			L.sort_custom(func(p, q): return float(p.g.x) < float(q.g.x))
			for i in range(L.size() - 1):
				var p = L[i]
				var q = L[i + 1]
				if absf(SimWrap.sdx(p.g.x, q.g.x)) < (float(p.g.w) + float(q.g.w)) * 0.5 - 2.0 and absf(float(p.g.z) - float(q.g.z)) < (float(p.g.d) + float(q.g.d)) * 0.5 - 2.0:
					over += 1
		ok(over <= S.buildings.size() / 200, "no building stands in the next one of its place and row, but for a few at the map's seams of bands (%d of %d)" % [over, S.buildings.size()])
		var near_i: int = -1
		var far_i: int = -1
		for i in range(S.buildings.size()):
			var b = S.buildings[i]
			if not b.alive or WorldSettle.noTarget(b.landmark):
				continue
			if near_i < 0 and b.pop > 0.0 and absf(float(b.z)) < 800.0:
				near_i = i
			if far_i < 0 and absf(float(b.z)) > 12000.0:
				far_i = i
		for pair in [[near_i, true, "a street building"], [far_i, false, "a building %.0f to the side" % absf(float(S.buildings[far_i].z))]]:
			var b = S.buildings[pair[0]]
			var hp0: float = b.hp
			WorldStructures.damageArea(S, b.x, WorldStructures.baseY(S, b) + 50.0, 400.0, 1.0e6, S.fighters[0], true)
			ok((S.buildings[pair[0]].hp < hp0) == pair[1], "a beam at its x %s %s (hit points %.0f to %.0f)" % ["reaches" if pair[1] else "leaves alone", pair[2], hp0, S.buildings[pair[0]].hp])
		SimCore.dispose(S)
	WorldPlan.noMapWidth = false
	print("FLAT BUILDINGS: %d check(s) failed" % bad)
	end_check()
