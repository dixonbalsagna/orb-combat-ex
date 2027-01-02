extends "res://sim/world/tools/check_base.gd"
# How densely a gen 2 ring's places are built (docs/world/density.md, data/biomes/density.json): the archetype made denser for a gen 2 ring and never for gen 1; a gen 2 ring stands more structures with it on than off,
# the same twice; Half rings meet Game Design's target (at least 60 on average, aiming for 80); the other lengths scale with their columns.
#   godot --headless --path . --script res://sim/world/tools/density_check.gd
var fails: int = 0


func ok(c: bool, w: String) -> void:
	print("  %s  %s" % ["ok  " if c else "FAIL", w])
	if not c:
		fails += 1


func match_for(planet: int, touch: int, cols: int, gen: int) -> SimState:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 1, {}, {"planet": planet, "touch": touch, "arena": {"cols": cols}, "planetGen": gen, "intro": false, "horde": false})
	return S


func sig(S: SimState) -> String:
	var h: int = S.buildings.size()
	for b in S.buildings:
		h = (h * 31 + int(b.x * 8.0) + int(b.w) * 7 + int(b.row) * 13) % 1000000007
	return "%d/%d" % [S.buildings.size(), h]


func _init() -> void:
	WorldPin.oldOpening()   # the old opening: this check's rows stand on the old ring (planet.json touchClear 0 for this run)
	WorldPin.oldPlanet()   # its rows are of generation 2 rings, which no player's match plays (a match is generation 3): today's planet, where they were written
	var D: Dictionary = WorldDensity.data()
	ok(WorldDensity.errors().is_empty() and not D.is_empty(), "density.json loads with no errors")
	# the archetype: apply() makes a copy denser and the data does not move
	WorldClimate.useGen(2)
	var arch: Dictionary = {}
	for sd in WorldSettle.data().settlements:
		arch[sd.id] = sd
	var before: String = JSON.stringify(arch["outskirts"])
	var copy: Dictionary = arch["outskirts"].duplicate(true)
	WorldDensity.apply(copy, "town")
	var g0: Array = arch["outskirts"].districts[0].gap_bh
	var g1: Array = copy.districts[0].gap_bh
	ok(absf(float(g1[0]) - float(g0[0]) * float(D.town.gapMul)) < 1.0e-9 and absf(float(g1[1]) - float(g0[1]) * float(D.town.gapMul)) < 1.0e-9, "a town's gaps are the archetype's times gapMul")
	var w0: Array = arch["outskirts"].districts[0].width_bh
	var w1: Array = copy.districts[0].width_bh
	ok(absf(float(w1[0]) - float(w0[0]) * float(D.town.widthMul)) < 1.0e-9, "a town's houses are the archetype's width times widthMul")
	ok(copy.districts[0].rows.has(3) and not copy.districts[0].rows.has(0), "a village builds the back street and never the foreground row")
	ok(JSON.stringify(arch["outskirts"]) == before, "the archetype in settlements.json is untouched (apply works on the caller's copy)")
	# gen 1 never reads it
	WorldClimate.useGen(1)
	var c1: Dictionary = arch["outskirts"].duplicate(true)
	WorldDensity.apply(c1, "town")
	ok(JSON.stringify(c1) == before, "gen 1: apply() changes nothing (on() is false)")
	# a ring: gen 1 planet ring identical with the module on or off; gen 2 more with it on, the same twice
	var on0: bool = bool(D.enabled)
	D["enabled"] = true
	var a1: String = sig(match_for(7, 2, 2400, 1))
	D["enabled"] = false
	var a0: String = sig(match_for(7, 2, 2400, 1))
	ok(a1 == a0, "a gen 1 planet ring is laid the same with the module on or off (%s)" % a1)
	D["enabled"] = true
	var h1: SimState = match_for(7, 2, 2400, 2)
	D["enabled"] = false
	var h0: SimState = match_for(7, 2, 2400, 2)
	ok(h1.buildings.size() > h0.buildings.size(), "a gen 2 ring stands more structures with it on than off (%d against %d)" % [h1.buildings.size(), h0.buildings.size()])
	D["enabled"] = true
	ok(sig(match_for(7, 2, 2400, 2)) == sig(h1), "a gen 2 ring is laid the same twice")
	# the targets: QA's forty gen 2 Half rings (ten planets, four touches) on average. A ring with few places stands few (2 of the 40 have none), so the mean is the target: Game Design's at least 60, aiming for 80
	# A planet with no ring through the touch-down that meets the picker's strict minimums gets the hand-made world (about 120 structures), without a word: such a ring is left out of the figures and counted by name
	var tot: int = 0
	var n: int = 0
	var under: PackedStringArray = []
	var fell: PackedStringArray = []
	var strict: PackedStringArray = []
	for pl in [3, 7, 11, 13, 17, 19, 23, 25, 29, 31]:
		for touch in range(4):
			var M: SimState = match_for(pl, touch, 2400, 2)
			var tag: String = "planet %d touch %d" % [pl, touch]
			if not WorldPlanet.pick(WorldPlanet.make(pl), touch).ok:   # read while the ring's length is in force
				strict.append(tag)
			if M.planetCols.is_empty():
				fell.append(tag)
				continue
			tot += M.buildings.size()
			n += 1
			if M.buildings.size() < 40:
				under.append("%s: %d" % [tag, M.buildings.size()])
	var mean: float = float(tot) / float(maxi(1, n))
	print("      no ring by the strict minimums: %d of 40 (%s)" % [strict.size(), ", ".join(strict)])
	ok(fell.size() <= 5, "%d of the forty fall back to the hand-made world and are left out (%s); from six on the true average is under 60" % [fell.size(), ", ".join(fell)])
	ok(n > 0 and mean >= 60.0, "%d of QA's forty Half rings stand %.1f structures on average (Game Design: at least 60, aiming for 80)" % [n, mean])
	ok(under.size() <= 10, "%d of them stand under 40 (at most 10: %s)" % [under.size(), ", ".join(under)])
	# the other lengths scale with their columns
	var half: int = -1
	var whole: int = -1
	var at: String = "none"
	for pair in [[13, 3], [7, 3], [3, 3], [11, 3], [17, 3], [19, 3], [23, 3], [29, 3]]:   # the first with a ring of its own at both lengths
		var H: SimState = match_for(int(pair[0]), int(pair[1]), 2400, 2)
		var W: SimState = match_for(int(pair[0]), int(pair[1]), 4800, 2)
		if not H.planetCols.is_empty() and not W.planetCols.is_empty():
			half = H.buildings.size()
			whole = W.buildings.size()
			at = "planet %d touch %d" % pair
			break
		print("      planet %d touch %d passed over: the hand-made world at %s" % [pair[0], pair[1], "the Half ring" if H.planetCols.is_empty() else "the Whole ring"])
	ok(half >= 0 and whole >= half, "a Whole ring stands at least what a Half ring on the same touch does (%s: %d against %d)" % [at, whole, half])
	D["enabled"] = on0
	# --- the replay header's helpers (Simulation folds them in): the module's switch and a cached hash, the generation a setup names, and the planet's hash keyed on it
	ok(WorldDensity.enabled() == on0 and WorldDensity.dataHash() != "" and WorldDensity.dataHash() == WorldDensity.dataHash(), "WorldDensity.enabled() reads the switch and dataHash() is made once (%s)" % WorldDensity.dataHash())
	var keep: int = WorldClimate.curGen
	WorldClimate.useGen(1)
	var gA: int = WorldClimate.genFor({"planetGen": 2})
	WorldClimate.useGen(2)
	var gB: int = WorldClimate.genFor({})
	var gC: int = WorldClimate.genFor({"planetGen": 1})
	WorldClimate.useGen(0)
	var dataGen: int = int(WorldClimate.data().get("gen", 1))
	ok(gA == 2 and gC == 1 and gB == dataGen and WorldClimate.genFor({"planetGen": 0}) == dataGen, "genFor(setup) is the setup's planetGen, else climate.json's gen, whatever generation a tool has in force (%d, %d, %d)" % [gA, gB, gC])
	WorldClimate.useGen(1)
	var p1: String = WorldPlanet.dataHash()
	var p2: String = WorldPlanet.dataHash(2)
	WorldClimate.useGen(2)
	var p2n: String = WorldPlanet.dataHash()
	var p1g: String = WorldPlanet.dataHash(1)
	WorldClimate.useGen(keep)
	ok(p1 != p2 and p2n == p2 and p1g == p1 and WorldPlanet.dataHash(2) == p2, "WorldPlanet.dataHash(gen) follows the generation given, and 0 the one in force (gen 1 %s, gen 2 %s)" % [p1.substr(0, 10), p2.substr(0, 16)])
	print("DENSITY: %d check(s) failed" % fails)
	end_check()
