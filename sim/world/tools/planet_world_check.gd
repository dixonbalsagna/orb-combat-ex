extends "res://sim/world/tools/check_base.gd"
# Planet window 2 (draft): a match on a slice. A smoke run, determinism, and the golden keys a regeneration would add.
#   godot --headless --path . --script res://sim/world/tools/planet_world_check.gd [-- <ticks>] [--sizes=medium,big] [--negative-control]
# The rows marked "generation 3" play the planets the game is to get (docs/world/generation-3-checks.md); the rows before them play the data's own generation. --negative-control spoils what each
# generation 3 row judges: every one of them must fail (the older rows are not touched).
var fails: int = 0


func ok(c: bool, w: String) -> void:
	print("  %s  %s" % ["ok  " if c else "FAIL", w])
	if not c:
		fails += 1


func planetMatch(seed: int, planet: int, touch: int) -> SimState:
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed, {}, {"intro": false, "horde": false, "planet": planet, "touch": touch})   # planet-gen: the data's own generation (2), as these rows were written; generation 3 has its own rows below
	S.out.fx.clear()
	return S


func run(S: SimState, ticks: int) -> int:
	var n: int = 0
	for t in range(ticks):
		SimCore.step(S)
		S.out.fx.clear()
		n += 1
		if (S.game.ko != null):
			break
	return n


## ---- generation 3 ----

func gen3_rows(ticks: int, control: bool, sizes: PackedStringArray) -> void:
	var G = load("res://sim/world/tools/gen3_ground.gd")
	var was: Dictionary = G.begin()
	if control:
		print("      negative control: every generation 3 row below must FAIL")
	for size in sizes:
		gen3_case(G, 7, size, ticks, control)
	gen3_case(G, 11, "medium", mini(ticks, 600), control)   # a second planet
	G.finish(was)


func gen3_case(G, planet: int, size: String, ticks: int, control: bool) -> void:
	var tag: String = "generation 3, planet %d, %s" % [planet, size]
	var su: Dictionary = G.setup(planet, size)
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 1, {}, su)
	S.out.fx.clear()
	print("      %s: %s" % [tag, G.played(S)])
	if S.planetGen != 3 or S.frame == null:
		ok(false, "%s: the match is a generation 3 field world (it is not: no row on it can run)" % tag)
		SimCore.dispose(S)
		return
	# the town (the control reads an empty list of buildings)
	var list: Array = [] if control else S.buildings
	var street: int = 0
	var places: Dictionary = {}
	for b in list:
		if b.popAlive > 0.0:
			street += 1
			places[b.place] = true
	ok(street > 20 and S.world.pop0 > 100.0 and places.size() >= 1 and S.planetNC == WorldPlanetSize.colsOf(su), "%s: the match stands %d buildings with people in them (over 20), %d people (over 100), in %d places, on a planet of the size asked (%d columns)" % [tag, street, int(S.world.pop0), places.size(), S.planetNC])
	# the start (the control measures from the far side of the planet)
	var tx: float = float(WorldPlanet.touchCol()) * SimConst.COL + (SimConst.W * 0.5 if control else 0.0)
	var near: bool = true
	for f in S.fighters:
		if absf(SimWrap.sdx(tx, f.x)) > 1000.0:
			near = false
	ok(near, "%s: the fighters start astride the touch-down (x %.0f and %.0f)" % [tag, S.fighters[0].x, S.fighters[1].x])
	# the biomes under the line (the control reads the planet half way round)
	var P: WorldPlanet.Planet = SimField._planet(S.frame.seed, S.frame.gen)
	var F = WorldField.of(P)
	SimField.bindStep(S)
	var along: float = SimConst.W * 0.5 if control else 0.0
	var same: int = 0
	for i in range(0, SimConst.NC, 7):
		var x: float = float(i) * SimConst.COL + 1.0
		var said: String = WorldBiomes.biomeAt(x)
		SimField.pointAt(S, SimWrap.wrap(x + along))
		WorldField.sample(F, SimField.ox, SimField.oy, SimField.oz, WorldField.bakeStride())
		if said == WorldPlanetWorld.BIOME_NAME[F.ob] or said == "city" or said == "village":
			same += 1
	var asked: int = int(ceil(SimConst.NC / 7.0))
	ok(same * 100 >= 99 * asked, "%s: biomeAt reads the planet's biomes along the line (or village or city): %d of %d columns, at least 99 in 100" % [tag, same, asked])
	var inTown: int = 0
	for b in S.buildings:
		if b.popAlive > 0.0:
			var said2: String = WorldBiomes.biomeAt(b.x)
			if said2 == "city" or said2 == "village":
				inTown += 1
	print("      note, not judged: at %d of the street buildings biomeAt says village or city" % inTown)
	# place and plan (the control counts the first building twice)
	var placed: bool = S.buildings.size() > 0
	var seen := {}
	if control and S.buildings.size() > 0:
		seen["%d/%d" % [S.buildings[0].place, S.buildings[0].plan]] = true
	var twice: int = 0
	var unnamed: int = 0
	var outside: int = 0
	for b in S.buildings:
		var key: String = "%d/%d" % [b.place, b.plan]
		if b.place < 0 or b.plan < 0:
			unnamed += 1
		if seen.has(key):
			twice += 1
		seen[key] = true
		if b.x < 0.0 or b.x >= SimConst.W:
			outside += 1
	ok(placed and twice == 0 and unnamed == 0 and outside == 0, "%s: every one of %d buildings has a place and a plan index, unique, inside the world (%d repeated, %d without, %d outside)" % [tag, S.buildings.size(), twice, unnamed, outside])
	# dry ground, each at its own planet point: the fine ground with the records, which is what a match reads near the line (the control reads the point on the far side)
	var n_b: int = S.buildings.size()
	var stood := [0, 0]
	var wet := [0, 0]
	var bakeWet: int = 0
	var low: float = 0.0
	var pointed: bool = n_b > 0 and S.bDir.size() == n_b * 3
	if pointed:
		var way: float = -1.0 if control else 1.0
		for i in range(n_b):
			var qx: float = way * S.bDir[3 * i]
			var qy: float = way * S.bDir[3 * i + 1]
			var qz: float = way * S.bDir[3 * i + 2]
			var k: int = 0 if S.buildings[i].popAlive > 0.0 else 1
			stood[k] += 1
			var h: float = WorldField.applyRecords(S, qx, qy, qz, WorldField.height(P, qx, qy, qz), P)
			if h < WorldWater.SEA_LEVEL:
				wet[k] += 1
				low = minf(low, h)
			if WorldField.applyRecords(S, qx, qy, qz, WorldField.heightBake(P, qx, qy, qz), P) < WorldWater.SEA_LEVEL:
				bakeWet += 1
	ok(pointed and wet[0] == 0 and wet[1] == 0, "%s: every building stands on dry ground: %d of %d with people and %d of %d without are below the sea (the lowest %.1f); on the bake, which the placing reads, %d" % [tag, wet[0], stood[0], wet[1], stood[1], low, bakeWet])
	# a smoke run, twice (the control leaves this one unplayed)
	var began: Array = []
	for f in S.fighters:
		began.append([f.x, f.y])
	var ran: int = run(S, 0 if control else ticks)
	var moved: bool = false
	var finite: bool = true
	for j in range(S.fighters.size()):
		var f = S.fighters[j]
		if not is_finite(f.x) or not is_finite(f.y):
			finite = false
		if absf(SimWrap.sdx(began[j][0], f.x)) > 75.0 or absf(f.y - began[j][1]) > 75.0:
			moved = true
	ok((ran == ticks or S.game.ko != null) and S.T > 0.0 and moved and finite, "%s: ran %d of %d ticks (%.0f s of match), a fighter moved and none is off the number line; casualties %.1f, craters %d, structures lost %d" % [tag, ran, ticks, S.T, S.world.casualties, S.craters.size(), int(S.world.structuresLost)])
	var h1: String = SimHash.stateHash(S).gameplay
	SimCore.dispose(S)
	var S2: SimState = SimCore.createSim()
	SimCore.newMatch(S2, 1, {}, su)
	S2.out.fx.clear()
	run(S2, ticks)
	var h2: String = SimHash.stateHash(S2).gameplay
	ok(h1 == h2, "%s: the same setup and seed play to the same hash twice (%s, %s)" % [tag, h1, h2])
	SimCore.dispose(S2)


func _init() -> void:
	WorldPin.arena()   # GW1b: this check tests the hand-made arena or the old default world (data/biomes/world.json mode is planet now); WorldPin sets it in memory
	var ticks: int = 1800
	var control: bool = false
	var sizes: PackedStringArray = ["medium", "big"]
	for a in OS.get_cmdline_user_args():
		if a == "--negative-control":
			control = true
		elif a.begins_with("--sizes="):
			sizes = a.substr(8).split(",")
		elif not a.begins_with("--"):
			ticks = int(a)
	# ---- the hand-made world is as it was
	var S0 := SimCore.createSim()
	SimCore.newMatch(S0, 1, {}, {"intro": false, "horde": false})
	ok(S0.buildings.size() == 118 and WorldBiomes.planetCols.size() == 0 and WorldBiomes.biomeAt(50000.0) == "city", "the hand-made arena is today's world (118 buildings, the city at x 50,000): a set-up that names it, as the default is the planet now")
	# ---- the planet world
	var S := planetMatch(1, 7, 3)
	var sl: WorldPlanet.Slice = WorldPlanet.sliceFor(7, 3)
	ok(S.buildings.size() > 20 and S.world.pop0 > 100.0, "a match on planet 7, touch 3: %d buildings, %d people, %d places held" % [S.buildings.size(), int(S.world.pop0), sl.held.size()])
	var near: bool = true
	for f in S.fighters:
		if absf(SimWrap.sdx(float(WorldPlanet.touchCol()) * SimConst.COL, f.x)) > 1000.0:
			near = false
	ok(near, "the fighters start astride the touch-down (x %.0f and %.0f)" % [S.fighters[0].x, S.fighters[1].x])
	var same: int = 0
	for i in range(0, SimConst.NC, 7):
		var b: String = WorldBiomes.biomeAt(float(i) * SimConst.COL + 1.0)
		if b == WorldPlanetWorld.BIOME_NAME[sl.biomes[i]] or b == "city" or b == "village":
			same += 1
	ok(same * 100 >= 99 * int(ceil(SimConst.NC / 7.0)), "biomeAt reads the slice's biomes (and a settlement's ground as village or city)")
	var placed: bool = true
	var seen := {}
	for b in S.buildings:
		var key: String = "%d/%d" % [b.place, b.plan]
		if b.place < 0 or b.plan < 0 or seen.has(key):
			placed = false
		seen[key] = true
		if b.x < 0.0 or b.x >= SimConst.W:
			placed = false
	ok(placed, "every building has a place and a plan index, unique, inside the world")
	var groundOk: bool = true
	for b in S.buildings:
		if WorldTerrain.groundY(S, b.x) < 0.0:
			groundOk = false
	ok(groundOk, "every building stands on dry ground")
	# ---- a smoke run, twice (determinism)
	var n: int = run(S, ticks)
	var h1: String = SimHash.stateHash(S).gameplay
	var S2 := planetMatch(1, 7, 3)
	run(S2, ticks)
	var h2: String = SimHash.stateHash(S2).gameplay
	ok(n == ticks or (S.game.ko != null), "ran %d ticks (%.0f s of match) without an error; casualties %.1f, craters %d, structures lost %d" % [n, S.T, S.world.casualties, S.craters.size(), int(S.world.structuresLost)])
	ok(h1 == h2, "the same planet, touch and seed play to the same hash twice (%s)" % h1)
	# ---- a second slice
	var S3 := planetMatch(2, 11, 2)
	run(S3, 600)
	ok(S3.buildings.size() > 0, "planet 11, touch 2: %d buildings, %d people; 600 ticks run" % [S3.buildings.size(), int(S3.world.pop0)])
	# ---- the golden keys a regeneration would add
	print("GOLDEN KEYS (planet window 2):")
	for pt in [[7, 3], [7, 9], [11, 2]]:
		print("  planetSlice %d/%d: slice hash %08x" % [pt[0], pt[1], WorldPlanet.sliceHash(WorldPlanet.sliceFor(pt[0], pt[1]))])
	for pt in [[7, 3], [11, 2]]:
		var St := planetMatch(1, pt[0], pt[1])
		print("  tick 0 of %d/%d: gameplay hash %s" % [pt[0], pt[1], SimHash.stateHash(St).gameplay])
	print("  AI match 7/3 seed 1 after %d ticks: %s" % [n, h1])
	gen3_rows(ticks, control, sizes)
	print("PLANETWORLD: %d check(s) failed" % fails)
	end_check()
