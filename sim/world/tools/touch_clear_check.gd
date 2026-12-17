extends "res://sim/world/tools/check_base.gd"
# The clear opening (World, sim/world/planet.gd touchPoint with planet.json touchClear on; docs/world/pending/opening-distance/): with it off the touch-down is the old pick bit for bit,
# with it on the pick is at least touchClear from every place's edge (every size), the old pick is kept when it already stands clear, and where nothing in the draws is clear the pick that breaks the band least is taken.
#   godot --headless --path . --script res://sim/world/tools/touch_clear_check.gd
var fails: int = 0
var FLOOR: float = 1800.0   # the floor under test: the data's own touchClear when it is on (the opening band is data, planet.json)


func ok(cond: bool, what: String) -> void:
	if cond:
		print("  ok   ", what)
	else:
		fails += 1
		print("  FAIL ", what)


## The pick as it was before touchClear existed (a copy of the old touchPoint).
func _old(P: WorldPlanet.Planet, touch: int, reach: float) -> Array:
	var tries: int = int(P.c.touchTries)
	var p: Array = []
	var best: Array = []
	var bestD: float = 1.0e30
	for k in range(tries):
		var a: float = SimRng.keyed(P.seed, "touch-a", touch * 64 + k)
		var b: float = SimRng.keyed(P.seed, "touch-b", touch * 64 + k)
		p = WorldPlanet.unitFromDraws(a, b)
		WorldPlanet.surfAt(P, p[0], p[1], p[2])
		if P.outH >= 0.0 and P.outB != WorldPlanet.BIO_SEA_ICE:
			if reach <= 0.0:
				return p
			var dn: float = WorldPlanet.nearestPlace(P, p)
			if dn <= reach:
				return p
			if dn < bestD:
				bestD = dn
				best = p
	return best if not best.is_empty() else p


func _violation(P: WorldPlanet.Planet, p: Array, reach: float) -> float:
	var dn: float = WorldPlanet.nearestPlace(P, p)
	var v: float = maxf(FLOOR - dn, 0.0)
	if reach > 0.0 and dn > reach:
		v = 1.0e6 + (dn - reach)
	return v


## Every draw the rule may take, in its order (the land ones), as unit vectors.
func _draws(P: WorldPlanet.Planet, touch: int) -> Array:
	var out: Array = []
	var tries: int = int(P.c.touchTries)
	for k in range(tries + int(P.c.touchScan)):
		var a: float
		var b: float
		if k < tries:
			a = SimRng.keyed(P.seed, "touch-a", touch * 64 + k)
			b = SimRng.keyed(P.seed, "touch-b", touch * 64 + k)
		else:
			a = SimRng.keyed(P.seed, "touch-x", touch * 512 + k)
			b = SimRng.keyed(P.seed, "touch-y", touch * 512 + k)
		var p: Array = WorldPlanet.unitFromDraws(a, b)
		WorldPlanet.surfAt(P, p[0], p[1], p[2])
		if P.outH >= 0.0 and P.outB != WorldPlanet.BIO_SEA_ICE and P.outB != WorldPlanet.BIO_ICE_SHEET:
			out.append(p)
	return out


func _init() -> void:
	var shipped: float = float(WorldPlanet.cfg().get("touchClear", 0.0))
	if shipped > 0.0:
		FLOOR = shipped
	var rows: int = 0
	var cleared: int = 0
	var kept: int = 0
	var sameOff: int = 0
	var bad: PackedStringArray = []
	for sz in ["medium", "small", "big"]:
		for planet in [3, 7, 11]:
			WorldPlanet.cfg()["touchClear"] = FLOOR
			WorldClimate.useGen(3)
			var S := SimCore.createSim()
			var setup: Dictionary = {"intro": false, "horde": false, "planet": planet, "touch": 0, "planetGen": 3}
			if sz != "medium":
				setup["planetSize"] = sz
			else:
				setup["arena"] = {"cols": 4800}
			SimCore.newMatch(S, 1, {"p1": false, "p2": false}, setup)
			ok(S.planetRing.has("seed"), "%s planet %d touch 0 with the rule on plays the planet (not the hand-made world)" % [sz, planet])
			var P := WorldPlanet.make(planet)
			var reach: float = WorldPlanet.bandReach(P)
			for touch in range(8):
				rows += 1
				P.c["touchClear"] = 0.0
				var off: Array = WorldPlanet.touchPoint(P, touch)
				var old: Array = _old(P, touch, WorldPlanetSize.spawnReach())
				if off == old:
					sameOff += 1
				else:
					bad.append("%s planet %d touch %d: off differs from the old pick" % [sz, planet, touch])
				P.c["touchClear"] = FLOOR
				var on: Array = WorldPlanet.touchPoint(P, touch)
				var again: Array = WorldPlanet.touchPoint(P, touch)
				if on != again:
					bad.append("%s planet %d touch %d: the pick is not repeatable" % [sz, planet, touch])
				var draws: Array = _draws(P, touch)
				var clearList: Array = []
				var rest: Array = []
				for i in range(draws.size()):
					var v: float = _violation(P, draws[i], reach)
					if v <= 0.0:
						clearList.append(draws[i])
					else:
						rest.append([v, i, draws[i]])
				var expected: Array = []
				var fromClear: bool = false
				for d in clearList:
					if WorldPlanet._ringFeasible(P, d, touch):
						expected = d
						fromClear = true
						break
				if expected.is_empty():
					rest.sort_custom(func(x, y): return x[0] < y[0] or (x[0] == y[0] and x[1] < y[1]))
					for e in rest:
						if WorldPlanet._ringFeasible(P, e[2], touch):
							expected = e[2]
							break
				if not expected.is_empty() and on != expected:
					bad.append("%s planet %d touch %d: not the first clear draw a ring can be played through, or else the least in breach that one can" % [sz, planet, touch])
				if expected.is_empty():
					bad.append("%s planet %d touch %d: no draw can be played through" % [sz, planet, touch])
				if fromClear:
					cleared += 1
				WorldPlanet.surfAt(P, on[0], on[1], on[2])
				if not (P.outH >= 0.0 and P.outB != WorldPlanet.BIO_SEA_ICE and P.outB != WorldPlanet.BIO_ICE_SHEET):
					bad.append("%s planet %d touch %d: the pick is not on land (nor on an ice sheet)" % [sz, planet, touch])
				WorldPlanet.surfAt(P, old[0], old[1], old[2])
				var oldIce: bool = P.outB == WorldPlanet.BIO_ICE_SHEET
				if not oldIce and _violation(P, old, reach) <= 0.0 and WorldPlanet._ringFeasible(P, old, touch):
					if on == old:
						kept += 1
					else:
						bad.append("%s planet %d touch %d: the old pick stood clear and was not kept" % [sz, planet, touch])
			P.c["touchClear"] = 0.0
			SimCore.dispose(S)
			WorldPlanet.cfg()["touchClear"] = FLOOR
			for mt in range(1, 3):
				WorldClimate.useGen(3)
				var S2 := SimCore.createSim()
				var setup2: Dictionary = setup.duplicate()
				setup2["touch"] = mt
				SimCore.newMatch(S2, 1, {"p1": false, "p2": false}, setup2)
				ok(S2.planetRing.has("seed"), "%s planet %d touch %d with the rule on plays the planet" % [sz, planet, mt])
				SimCore.dispose(S2)
	WorldPlanet.cfg()["touchClear"] = shipped   # the shared data as it was
	ok(sameOff == rows, "with touchClear 0 the pick is the old pick bit for bit (%d of %d)" % [sameOff, rows])
	for b in bad:
		ok(false, b)
	ok(bad.is_empty(), "with it on: land, repeatable, the first clear draw or else the least in breach, the old pick kept when clear (%d rows, %d clear, %d old picks kept)" % [rows, cleared, kept])
	ok(cleared > rows * 3 / 4, "most openings can stand clear (%d of %d)" % [cleared, rows])
	print("TOUCHCLEAR: %d check(s) failed" % fails)
	end_check(0 if fails == 0 else 1)
