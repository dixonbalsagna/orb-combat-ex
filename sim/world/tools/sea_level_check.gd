extends "res://sim/world/tools/check_base.gd"
# No settled water stands above the sea on an ocean column (World, 2026-11-28; sim/world/water.gd touched). From the repo root:
#   godot --headless --path . --script res://sim/world/tools/sea_level_check.gd -- [--negative-control]
# On a field world a dig runs on far (coarse) ground reads, and the sea's depth stored from them stayed on the sea as steps above its level. On every planet of the pool (data/biomes/world.json), on the fight line:
#   sea      after craters at coasts and in open sea, a trench into the land and a beam's scorch along a coast, with the water settled, no ocean column's surface is above the sea
#   depth    every depth stored on an ocean column reaches exactly the sea's level from the fine ground (it stays stored: fire and the aftermaths read it as wet)
#   wet      the ocean columns a blow touched still hold a depth
#   land     a trench cut from the sea into the land still gets water
# --negative-control makes the depth from the far read again: the sea and depth rows must fail.

var fails: int = 0


func ok(c: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if c else "FAIL", what])
	if not c:
		fails += 1


func _settle(S: SimState) -> void:
	var n: int = 0
	while not S.waterWin.is_empty() and n < 6000:
		WorldWater.step(S)
		n += 1
	S.out.fx.clear()


# [columns standing above the sea, the highest surface, ocean columns with a stored depth, ocean columns read, stored depths that do not end at the sea's level]
func _sea(S: SimState) -> Array:
	var above: int = 0
	var high: float = 0.0
	var held: int = 0
	var seen: int = 0
	var off: int = 0
	for i in range(SimConst.NC):
		if WorldTerrain.baseAt(S, i) >= WorldWater.RESERVOIR_BASE:
			continue
		seen += 1
		var s: float = WorldWater.surfaceAt(S, (float(i) + 0.5) * SimConst.COL)
		if s > WorldWater.SEA_LEVEL + 0.5:
			above += 1
			high = maxf(high, s)
		if S.water[i] > 0.0:
			held += 1
			if absf(WorldTerrain.baseAt(S, i) + WorldTerrain.lowD(S)[i] + S.water[i] - WorldWater.SEA_LEVEL) > 0.5:
				off += 1
	return [above, high, held, seen, off]


## How far the ground of the 8 columns next to the sea stands over it at the most: what a trench 120 deep has to get under to let the sea in.
func _near(S, c: Array) -> float:
	var top: float = -1.0e18
	for j in range(0, 8):
		top = maxf(top, WorldTerrain.baseAt(S, posmod(int(c[0]) + int(c[1]) * j, SimConst.NC)) - WorldWater.SEA_LEVEL)
	return top


## The highest ground within the trench's 30 columns inland of a coast [land column, way inland].
func _rise(S, c: Array) -> float:
	var top: float = -1.0e18
	for j in range(1, 31):
		top = maxf(top, WorldTerrain.baseAt(S, posmod(int(c[0]) + int(c[1]) * j, SimConst.NC)))
	return top


func _init() -> void:
	WorldFill.setFlood(false)   # (this is the old strip water's sea, which the planet's own water replaces: flood_check reads that)
	var negative: bool = Array(OS.get_cmdline_user_args()).has("--negative-control")
	if negative:
		WorldWater._seaFar = true
	var w: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/biomes/world.json"))
	var pool: Array = (w.random.pool as Array).map(func(x): return int(x))
	if not pool.has(int(w.fixed.planet)):
		pool.append(int(w.fixed.planet))
	var touch: int = int(w.fixed.touch)
	var seas: int = 0
	var lands: int = 0   # planets whose land row could be staged
	for planet in pool:
		WorldClimate.useGen(3)
		WorldPlanet.forget()
		var S := SimCore.createSim()
		SimCore.newMatch(S, 5, {}, {"intro": false, "horde": false, "planet": planet, "touch": touch, "planetGen": 3})
		S.out.fx.clear()
		var NC: int = SimConst.NC
		var coasts: Array = []   # [the land column next to the sea, +1 or -1 toward land]
		for i in range(NC):
			# the coast is where the ground crosses SHORE_WET, with the deep sea on its water side
			var here: bool = WorldTerrain.baseAt(S, i) < WorldWater.SHORE_WET
			var there: bool = WorldTerrain.baseAt(S, posmod(i + 1, NC)) < WorldWater.SHORE_WET
			if here != there:
				var land: int = posmod(i + 1 if here else i, NC)
				var inl: int = 1 if here else -1
				var k5: int = 1
				while k5 < NC and WorldTerrain.baseAt(S, posmod(land - inl * k5, NC)) < WorldWater.SHORE_WET and WorldTerrain.baseAt(S, posmod(land - inl * k5, NC)) >= WorldWater.RESERVOIR_BASE:
					k5 += 1
				if WorldTerrain.baseAt(S, posmod(land - inl * k5, NC)) < WorldWater.RESERVOIR_BASE and (coasts.is_empty() or absi(land - int(coasts[-1][0])) > 60):
					coasts.append([land, inl])
		var before: Array = _sea(S)
		if coasts.is_empty() or before[3] == 0:
			print("  planet %d: no sea on the line, skipped" % planet)
			SimCore.dispose(S)
			continue
		seas += 1
		# the trench is cut at the first coast: take the lowest land first, so a trench 120 deep can reach under the sea there
		coasts.sort_custom(func(a, b) -> bool: return _rise(S, a) < _rise(S, b))
		# where the lowest by that measure still stands too high at the water's edge, take the first that doesn't
		for k9 in range(coasts.size()):
			if _near(S, coasts[k9]) > 0.0 and _near(S, coasts[k9]) < 100.0:   # (dry land by the water: a shelf under the sea has nothing to wet)
				var fit: Array = coasts[k9]
				coasts.remove_at(k9)
				coasts.push_front(fit)
				break
		var low: float = _near(S, coasts[0])
		print("      planet %d: %d coasts looked at, took column %d, the ground beside it at most %.0f over the sea (the trench wants over 0 and under 100)" % [planet, coasts.size(), int(coasts[0][0]), low])
		print("      planet %d: the trench's coast at column %d, the ground next to the sea stands %.0f over it at the most (%d coasts)" % [planet, int(coasts[0][0]), low, coasts.size()])
		var blows: int = 0
		var landWet: int = -1
		for k in range(mini(coasts.size(), 6)):
			var c: Array = coasts[k]
			var xc: float = (float(c[0]) + 0.5) * SimConst.COL
			var inland: float = float(c[1]) * SimConst.COL
			WorldCrater.dig(S, SimWrap.wrap(xc + 12.0 * inland), 25.0, null, "impact", 0.0, 1.0)
			WorldCrater.dig(S, SimWrap.wrap(xc - 40.0 * inland), 25.0, null, "impact", 0.0, 1.0)
			blows += 2
			if k == 0:
				var dry: Array = []
				for j in range(1, 40):
					var col: int = posmod(int(c[0]) + int(c[1]) * j, NC)
					if WorldWater.depthOf(S, col) < WorldWater.MIN_DEPTH:
						dry.append(col)
				WorldCrater.carveSegment(S, SimWrap.wrap(xc - 20.0 * inland), SimWrap.wrap(xc + 30.0 * inland), 120.0, false, 0.0)
				_settle(S)
				var wet: Array = dry.filter(func(col): return WorldWater.depthOf(S, col) >= WorldWater.MIN_DEPTH)
				landWet = wet.size()
				var top: float = -1.0e18
				for col in wet:
					top = maxf(top, WorldWater.surfaceAt(S, (float(col) + 0.5) * SimConst.COL))
				print("      planet %d: %d dry columns before the trench, %d hold water after, the highest surface %.1f (expected: the sea's level %.1f, no higher)" % [planet, dry.size(), landWet, top if landWet > 0 else 0.0, WorldWater.SEA_LEVEL])
				for j in range(20):
					WorldCrater.scorch(S, SimWrap.wrap(xc + float(j - 10) * 60.0), 3.0, "GLASS TRENCH", null, NAN, [0.8, 1.3])
				blows += 2
			_settle(S)
		var after: Array = _sea(S)
		ok(after[0] == 0, "planet %d sea: %d of %d ocean columns above the sea after %d blows (highest %.2f; %d before any)" % [planet, after[0], after[3], blows, after[1], before[0]])
		ok(after[4] == 0, "planet %d depth: %d stored sea depths do not end at the sea's level" % [planet, after[4]])
		ok(after[2] > 0, "planet %d wet: %d ocean columns hold a depth" % [planet, after[2]])
		if low > 0.0 and low < 100.0:
			lands += 1
			ok(landWet > 0, "planet %d land: the trench from the sea wetted %d land columns that were dry" % [planet, landWet])
		else:
			print("      planet %d land: no coast on the line has dry land low enough for a trench 120 deep to let the sea in; not staged here" % planet)
		SimCore.dispose(S)
	ok(seas > 0, "%d planets of the pool have a sea on the line to read" % seas)
	ok(lands > 0, "%d of them have a coast low enough for the trench: the land row has been read" % lands)
	print("SEALEVEL: %d check(s) failed%s" % [fails, " (negative control)" if negative else ""])
	end_check(0)
