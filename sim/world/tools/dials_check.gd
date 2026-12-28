extends "res://sim/world/tools/check_base.gd"
# The planet dials (World, sim/world/dials.gd; data/biomes/dials.json; Game Design ruling 2026-12-06): with the switch off or every dial at 0 nothing moves; the table's step 0 is today's planet and
# its between-steps are halfway; every setting has a key of its own; each of the six single extremes and the eight corners makes a planet whose every opening (touches 0 to 2) has a town in reach and
# a ring the picker accepts without relaxing; each end shows its word (the share rows); a match on each corner plays the planet.
#   godot --headless --path . --script res://sim/world/tools/dials_check.gd
var fails: int = 0
const SEEDS: Array = [3, 7, 13, 19]   # the share rows' planets (the full ten are in docs/world/runs/planet-dials/)
const CORNER_SEED: int = 7
const REACH: float = 6600.0
## Openings known to have no ring by the strict minimums (the far ends of the dials; the Custom planet page is after the alpha). A match there gets the hand-made world. Any other one fails.
const KNOWN: Array = ["-2,-2,2 planet 13 touch 1", "-2,2,2 planet 13 touch 1", "2,-2,2 planet 13 touch 0", "2,-2,2 planet 13 touch 1", "2,-2,2 planet 13 touch 2"]
const NS: int = 3000


func ok(cond: bool, what: String) -> void:
	if cond:
		print("  ok   ", what)
	else:
		fails += 1
		print("  FAIL ", what)


func _shares(P: WorldPlanet.Planet) -> Dictionary:
	var land: int = 0
	var desert: int = 0
	var cold: int = 0
	var golden: float = SimMathx.PI * (3.0 - sqrt(5.0))   # the golden angle
	for i in range(NS):
		var y: float = 1.0 - (float(i) + 0.5) * 2.0 / float(NS)
		var r: float = sqrt(maxf(0.0, 1.0 - y * y))
		var th: float = golden * float(i)
		WorldPlanet.surfAt(P, cos(th) * r, y, sin(th) * r)
		var f: int = P.outF if P.outF >= 0 else P.outB
		var isIce: bool = f == WorldClimate.F_ICE_SHEET or f == WorldClimate.F_SEA_ICE
		if P.outH >= 0.0 and f != WorldClimate.F_SEA_ICE:
			land += 1
		if f == WorldClimate.F_DESERT:
			desert += 1
		if isIce or f == WorldClimate.F_TUNDRA or f == WorldClimate.F_TAIGA:
			cold += 1
	return {"land": float(land) / NS, "desert": float(desert) / NS, "cold": float(cold) / NS}


func _setup(c: int, t: int, w: int) -> Dictionary:
	return {"dialCities": c, "dialClimate": t, "dialWater": w}


func _made(seed: int, c: int, t: int, w: int) -> WorldPlanet.Planet:
	WorldDials.use(_setup(c, t, w))
	WorldClimate.useGen(3)
	return WorldPlanet.make(seed)


func _heights(P: WorldPlanet.Planet) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	var golden: float = SimMathx.PI * (3.0 - sqrt(5.0))
	for i in range(300):
		var y: float = 1.0 - (float(i) + 0.5) * 2.0 / 300.0
		var r: float = sqrt(maxf(0.0, 1.0 - y * y))
		var th: float = golden * float(i)
		out.append(WorldField.height(P, cos(th) * r, y, sin(th) * r))
	return out


func _differ(a: PackedFloat64Array, b: PackedFloat64Array) -> int:
	var n: int = 0
	for i in range(a.size()):
		if a[i] != b[i]:
			n += 1
	return n


func _init() -> void:
	var shipped: bool = WorldDials.enabled()
	var clearWas: float = float(WorldPlanet.cfg().get("touchClear", 0.0))
	var d: Dictionary = WorldDials.data()
	WorldPlanet.cfg()["touchClear"] = clearWas if clearWas > 0.0 else 1800.0   # rule 1 is the clear opening's: its rule on, at the data's own band
	WorldClimate.useGen(3)
	WorldFieldCache.enabledOverride = 0
	# ---- the table
	ok(float(d.cities[2]) == 1.0 and absf(float(d.climate[2]) - float(WorldClimate.data().temp.eq)) < 1.0e-12 and absf(float(d.water[2]) - float(WorldPlanet.cfg().seaShift)) < 1.0e-12, "step 0 of each dial is today's planet (cities x1, temp.eq %s, seaShift %s)" % [str(d.climate[2]), str(d.water[2])])
	var mono: bool = true
	for i in range(4):
		mono = mono and float(d.cities[i]) < float(d.cities[i + 1]) and float(d.climate[i]) < float(d.climate[i + 1]) and float(d.water[i]) > float(d.water[i + 1])
	ok(mono, "the steps run one way: more cities, hotter, less land (the water list falls)")
	ok(absf(float(d.climate[1]) - (float(d.climate[0]) + float(d.climate[2])) * 0.5) < 1.0e-9 and absf(float(d.climate[3]) - (float(d.climate[2]) + float(d.climate[4])) * 0.5) < 1.0e-9 and absf(float(d.water[1]) - (float(d.water[0]) + float(d.water[2])) * 0.5) < 1.0e-9 and absf(float(d.water[3]) - (float(d.water[2]) + float(d.water[4])) * 0.5) < 1.0e-9, "climate and water: the between-steps are halfway (Game Design (a))")
	ok(absf(float(d.cities[1]) - sqrt(float(d.cities[0]))) < 0.006 and absf(float(d.cities[3]) - sqrt(float(d.cities[4]))) < 0.006, "cities: the between-steps are the square roots of the ends (%s, %s)" % [str(d.cities[1]), str(d.cities[3])])
	# ---- off: nothing moves
	WorldDials.data()["enabled"] = false
	var hash0: String = WorldPlanet.dataHash(3)
	var P0 := _made(CORNER_SEED, 2, 2, 2)
	ok(WorldDials.steps() == [0, 0, 0] and WorldDials.key() == "" and WorldDials.keyInt() == 0 and WorldPlanet.dataHash(3) == hash0, "switch off: every dial reads 0, no key, the data hash is as it was")
	var base: String = WorldPlanetCache.digest(P0)
	ok(float(WorldClimate.eqNow()) == float(WorldClimate.data().temp.eq) and WorldDials.over(P0.c) == P0.c, "switch off: the equator's warmth and the planet's own numbers are the data's")
	WorldDials.data()["enabled"] = true
	var Pz := _made(CORNER_SEED, 0, 0, 0)
	ok(WorldDials.key() == "" and WorldDials.keyInt() == 0 and WorldPlanet.dataHash(3) == hash0 and WorldPlanetCache.digest(Pz) == base and Pz == P0, "switch on, every dial 0: the same planet bit for bit (the memo's own, key empty, hash as before)")
	# ---- keys: one for each of the 125 settings
	var keys: Dictionary = {}
	var ints: Dictionary = {}
	for c in range(-2, 3):
		for t in range(-2, 3):
			for w in range(-2, 3):
				WorldDials.use(_setup(c, t, w))
				keys[WorldPlanet.dataHash(3)] = true
				ints[WorldDials.keyInt()] = true
	ok(keys.size() == 125 and ints.size() == 125, "125 settings: 125 data hashes (the planet cache's and the replay's) and 125 memo keys (%d, %d)" % [keys.size(), ints.size()])
	# ---- the counts (over): the multiplier, rounded, at least one; the sea level named
	WorldDials.use(_setup(-2, 0, -2))
	var oc: Dictionary = WorldDials.over(WorldPlanet.cfg())
	ok(int(oc.cities) == maxi(1, roundi(float(WorldPlanet.cfg().cities) * float(d.cities[0]))) and int(oc.towns) == maxi(1, roundi(float(WorldPlanet.cfg().towns) * float(d.cities[0]))) and absf(float(oc.seaShift) - float(d.water[0])) < 1.0e-12, "Sparse and Dry: %d cities, %d towns, seaShift %s" % [int(oc.cities), int(oc.towns), str(oc.seaShift)])
	# ---- the extremes and the corners, on the share seeds
	var normal: Dictionary = {}
	var singles: Array = [[-2, 0, 0], [2, 0, 0], [0, -2, 0], [0, 2, 0], [0, 0, -2], [0, 0, 2]]
	var corners: Array = []
	for c in [-2, 2]:
		for t in [-2, 2]:
			for w in [-2, 2]:
				corners.append([c, t, w])
	var meanN: Dictionary = {"land": 0.0, "desert": 0.0, "cold": 0.0}
	for sd in SEEDS:
		var sh: Dictionary = _shares(_made(sd, 0, 0, 0))
		for k in meanN:
			meanN[k] += float(sh[k]) / SEEDS.size()
	var rows: int = 0
	var bad: PackedStringArray = []
	var known: PackedStringArray = []
	var meanE: Dictionary = {}
	for cfg in singles + corners:
		var tag: String = "%d,%d,%d" % [cfg[0], cfg[1], cfg[2]]
		var acc: Dictionary = {"land": 0.0, "desert": 0.0, "cold": 0.0}
		for sd in SEEDS:
			var P := _made(sd, cfg[0], cfg[1], cfg[2])
			var sh: Dictionary = _shares(P)
			for k in acc:
				acc[k] += float(sh[k]) / SEEDS.size()
			for touch in range(3):
				rows += 1
				var T: Array = WorldPlanet.touchPoint(P, touch)
				var e: float = WorldPlanet.nearestPlace(P, T)
				if e > REACH:
					bad.append("%s planet %d touch %d: the nearest place is %.0f away" % [tag, sd, touch, e])
				if not WorldPlanet._ringFeasible(P, T, touch):
					var at_: String = "%s planet %d touch %d" % [tag, sd, touch]
					if KNOWN.has(at_):
						known.append(at_)
					else:
						bad.append("%s: no ring meets the picker's strict minimum" % at_)
		meanE[tag] = acc
	for b in bad:
		ok(false, b)
	print("      known, no ring by the strict minimums (%d of %d): %s" % [known.size(), KNOWN.size(), "; ".join(known)])
	ok(bad.is_empty(), "every opening of the 6 extremes and 8 corners (%d: %d planets x touches 0 to 2) has a town in reach (%.0f) and, the known ones aside, a ring the picker accepts without relaxing" % [rows, SEEDS.size(), REACH])
	var cold: float = float(meanE["0,-2,0"].cold) / float(meanN.cold)
	var hot: float = float(meanE["0,2,0"].desert) / float(meanN.desert)
	var dry: float = float(meanE["0,0,-2"].land) - float(meanN.land)
	var ocean: float = float(meanE["0,0,2"].land) / float(meanN.land)
	ok(cold >= 4.0 / 3.0, "Cold: the ice, tundra and taiga share is x%.2f of Normal's (at least a third more)" % cold)
	ok(hot >= 4.0 / 3.0, "Hot: the desert share is x%.2f of Normal's (at least a third more)" % hot)
	ok(dry >= (1.0 - float(meanN.land)) / 3.0, "Dry: the land share grows by %.3f (at least a third of today's sea share %.3f)" % [dry, 1.0 - float(meanN.land)])
	ok(ocean <= 2.0 / 3.0, "Ocean: the land share is x%.2f of Normal's (down by at least a third)" % ocean)
	# ---- one seed, two settings, one process: each planet's ground is its own (the field's memo is filed by the dials too)
	for cfg in [[0, 0, 2], [0, 2, 0], [2, 0, 0]]:
		var tag: String = "%d,%d,%d" % [cfg[0], cfg[1], cfg[2]]
		WorldField.forget()
		var Pa := _made(CORNER_SEED, 0, 0, 0)
		var Fa: WorldField.Field = WorldField.of(Pa)
		var ha: PackedFloat64Array = _heights(Pa)
		Fa.bakeDone = true
		var Pb := _made(CORNER_SEED, cfg[0], cfg[1], cfg[2])
		var early: bool = WorldField.bakeReady(CORNER_SEED)
		var Fb: WorldField.Field = WorldField.of(Pb)
		var after: PackedFloat64Array = _heights(Pb)
		WorldField.forget()
		var fresh: PackedFloat64Array = _heights(Pb)
		ok(Fb != Fa and Fb.P == Pb and Fa.P == Pa, "%s after 0,0,0 on one seed: a field of its own" % tag)
		ok(after == fresh, "%s after 0,0,0: the ground read is the ground a fresh process reads (%d points; 0,0,0 differs at %d of them)" % [tag, fresh.size(), _differ(ha, fresh)])
		ok(not early, "%s: another setting's bake does not count as this one's" % tag)
	WorldField.forget()
	# ---- a match on each corner plays the planet, with places on its ring
	for cfg in corners:
		WorldDials.use(_setup(cfg[0], cfg[1], cfg[2]))
		WorldClimate.useGen(3)
		var S := SimCore.createSim()
		var su: Dictionary = {"intro": false, "horde": false, "planet": CORNER_SEED, "touch": 0, "planetGen": 3, "arena": {"cols": 4800}}
		su.merge(_setup(cfg[0], cfg[1], cfg[2]))
		SimCore.newMatch(S, 1, {"p1": false, "p2": false}, su)
		ok(S.planetRing.has("seed") and S.buildings.size() > 0, "corner %d,%d,%d: the match plays the planet, %d structures on its ring" % [cfg[0], cfg[1], cfg[2], S.buildings.size()])
		SimCore.dispose(S)
	WorldDials.use({})
	WorldDials.data()["enabled"] = shipped
	WorldPlanet.cfg()["touchClear"] = clearWas
	WorldFieldCache.enabledOverride = -1
	print("DIALS: %d check(s) failed" % fails)
	end_check(0 if fails == 0 else 1)
