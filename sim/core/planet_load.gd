class_name SimPlanetLoad
extends RefCounted
## A planet made before a match, in steps (docs/architecture/planet-load.md). Performance's gen 2 bench: a cold gen 2
## planet takes 1.7 s on this PC, 9.5 s on an old laptop and 16 s on a phone, so it is never made inside a match's
## start. The host begins a load, spends a bounded slice a frame on it (SimRun.planetUnitsPerRead units, the data's:
## about 5 ms here, a unit is about 20 microseconds of World's) and reads progress() and phase for its loading screen;
## then SimCore.newMatch finds the planet made and the match's ring read. The steps:
##   plates   gen 2's plates (and Research's B plates when on), a step of their own: the first ground read makes them;
##   climate  World's PlanetJob: the climate grid, a slice of cells a step, then the wind's carry;
##   rivers   the flow field when rivers are on (World's job makes it as a step of its own);
##   places   the cities and towns, a try-set a step;
##   bake     gen 3 only: the field's bake (WorldField), a node a step of WorldField.NODE_UNITS units, after the planet is whole;
##   ring     a match's ring read (beginFor only): World's RingJob (an arena that names its ring) or SliceJob (a
##            touch-down's), a slice of columns a step, memoised where the match finds it.
## The planet and the ring are the same however they are stepped (make(seed) is World's job run to the end). Behind
## gen 2: a gen 1 planet is quick, and newMatch still makes it as it always did.
## strict: the game's host sets it. SimCore.newMatch then refuses a setup whose gen 2 planet is not made (it is left as
## it was, and `refused` counts it); tools leave it off and make their planets as before.

const COLUMN_UNITS: int = 4   # a ring column's read, in World's units (gen 2 about 60 to 80 microseconds on this PC)

static var strict: bool = false
static var refused: int = 0


## The generation a match's setup makes its planet by: its planetGen, else the data's (WorldPlanetWorld.gen).
static func genOf(setup: Dictionary) -> int:
	var g: int = int(setup.get("planetGen", 0))
	return g if g > 0 else int(WorldClimate.data().get("gen", 1))


## Whether a planet is ready for a match's start: made (World's memo) and, with rivers on, its flow field made.
static func ready(seed: int, gen: int) -> bool:
	var was: int = WorldClimate.curGen
	WorldClimate.useGen(gen)
	var ok: bool = WorldPlanet.isMade(seed)
	if ok and gen >= 2 and WorldRivers.enabled():
		ok = WorldPlanet.make(seed).flow != null
	if ok and gen >= 3:   # a gen 3 planet's bake is read whole before a match (docs/world/ring-any-angle/research.md T6 stage 3)
		ok = WorldField.bakeReady(seed)
	WorldClimate.useGen(was)
	return ok


## Whether SimCore.newMatch may start this setup without making a planet cold: no planet, a gen 1 one, or a gen 2 one
## already made.
static func mayStart(setup: Dictionary) -> bool:
	if not setup.has("planet"):
		return true
	var g: int = genOf(setup)
	if g < 2:
		return true
	var nc0: int = SimConst.PLANET_NC
	SimConst.setPlanet(WorldPlanetSize.colsOf(setup))   # the planet is made, and asked for, at the size the setup names (World, data/biomes/sizes.json); the host's own static goes back
	var dials0: Array = WorldDials.use(setup)   # the planet dials this setup names: its planet is the one made with them
	var ok: bool = ready(int(setup.planet), g)
	WorldDials.restore(dials0)
	SimConst.setPlanet(nc0)
	return ok


## A load of planet `seed` by generation `gen` (0: the generation planets are made by now, a tool's or the data's).
static func begin(seed: int, gen: int = 0) -> Job:
	return Job.new(seed, gen if gen > 0 else WorldClimate.genNow(), {})


## The load of a match's setup: its planet by its generation, then its ring. Null when it has no planet.
static func beginFor(setup: Dictionary) -> Job:
	return Job.new(int(setup.planet), genOf(setup), setup) if setup.has("planet") else null


class Job extends RefCounted:
	var seed: int = 0
	var gen: int = 1
	var P: WorldPlanet.Planet = null
	var pj: WorldPlanet.PlanetJob = null
	var phase: String = "plates"   # plates, climate, rivers, places, ring, done
	var spent: int = 0             # units spent
	var total: int = 1             # the units in all: the grid's cells, the flow field's, a try-set's a place, the ring's columns
	var frames: int = 0
	var done: bool = false
	var _cells: int = 0
	var _flow: int = 0
	var _bake: int = 0             # gen 3: the bake's units (0: none, or it is read already)
	var _cacheTried: bool = false  # the bake cache was asked (once a load)
	var _poolStored: bool = false
	var _places: int = 0
	var _courses: int = 0          # the big rivers' courses, worked after the places (none when the planet comes made)
	var _setup: Dictionary = {}
	var _dialSetup: Dictionary = {}   # the setup the planet dials are read from (WorldDials.use around each piece, as the size is bound)
	var _cols: int = 0             # the match's arena, in columns (0: no ring to read)
	var _ring: Dictionary = {}     # its ring, when the arena names one
	var _rj = null                 # World's RingJob over it
	var _sj = null                 # World's SliceJob over a touch-down's ring
	var _ringDone: bool = true
	var _nc: int = 4800            # the planet's size in columns (the setup's size, else the static's): bound for every piece, the host's static put back after

	func _init(sd: int, g: int, setup: Dictionary) -> void:
		seed = sd
		gen = g
		var nc0: int = SimConst.PLANET_NC
		_nc = WorldPlanetSize.colsOf(setup) if setup.has("planet") else nc0
		_dialSetup = setup.duplicate()   # a copy: a host that edits its dictionary after the load starts must not change the planet
		SimConst.setPlanet(_nc)
		var dials0: Array = WorldDials.use(setup)
		_begin(sd, g, setup)
		WorldDials.restore(dials0)
		SimConst.setPlanet(nc0)

	func _begin(sd: int, g: int, setup: Dictionary) -> void:
		var was: int = WorldClimate.curGen
		WorldClimate.useGen(g)
		pj = WorldPlanet.makeJob(sd)
		P = pj.P
		if g >= 2:
			var gd: Dictionary = WorldClimate.data().grid
			_cells = int(gd.w) * int(gd.h)
			_flow = WorldRivers.FLOW_COST if WorldRivers.enabled() else 0
		_places = (int(P.c.cities) + int(P.c.towns) + 1) * WorldPlanet.PlanetJob.PLACE_COST
		if g >= 3 and not WorldField.bakeReady(sd):
			_bake = WorldField.bakeUnits(WorldField.of(P))
		if setup.has("planet"):
			_setup = setup
			_cols = SimCore._arenaCols(setup)
			var arena = setup.get("arena", {})
			_ring = WorldRingPick.ringOfArena(arena) if arena is Dictionary else {}
			var nc: int = SimConst.NC
			SimConst.setArena(_cols)   # the ring's memo is keyed by the arena's columns, as the match reads it
			_ringDone = not _ring.is_empty() and WorldPlanet.ringRead(sd, _ring)
			SimConst.setArena(nc)
		_courses = WorldCourse.UNITS if g >= 3 and not pj.done and WorldRivers.majorOn(P) else 0
		total = maxi(1, _cells + _flow + _places + _courses + _bake + (_cols * COLUMN_UNITS if _cols > 0 else 0))
		if g < 2 or pj.done:   # gen 1 has no grid or plates; a planet made already may want only its flow field or ring
			phase = "places"
		_settle()
		WorldClimate.useGen(was)

	## One frame's slice: up to `units` of World's units (the plates' step, the carry, the flow field and a try-set are
	## one piece each). True when the planet is ready for a match (and, from beginFor, its ring read). A budget of the
	## whole load or more (finishNow's) goes through every step in the one call.
	func step(units: int) -> bool:
		var nc0: int = SimConst.PLANET_NC
		SimConst.setPlanet(_nc)
		var dials0: Array = WorldDials.use(_dialSetup)
		var r: bool = _step(units)
		WorldDials.restore(dials0)
		SimConst.setPlanet(nc0)
		return r

	func _step(units: int) -> bool:
		if done:
			return true
		frames += 1
		var u: int = maxi(1, units)
		var whole: bool = u >= total
		var was: int = WorldClimate.curGen
		WorldClimate.useGen(gen)
		while true:
			if phase == "plates":   # gen 2's plates are small (made here in one piece); Research's B plates (46 ms) are made a slice at a time: the phase stays until they are
				WorldLand.platesOf(P)
				if not WorldLand.plateB() or WorldPlateB.step(P, u):
					phase = "climate"
				else:
					spent += u
			elif not pj.done:
				pj.step(u)
				spent += u   # World's job goes on where it left off (a try, a row of the carry, a few cells of the flow field): a step spends the slice
			elif _flow > 0 and P.flow == null:   # a planet made whole elsewhere, without its flow field
				WorldRivers.flowOf(P)
			elif _bake > 0:   # gen 3: the bake (the planet is whole, so its climate grid is made); a repeat visit reads it back from the cache (WorldFieldCache) and copies it in a slice at a time, a miss bakes and then writes it
				var bf: WorldField.Field = WorldField.of(P)
				if not _cacheTried:
					_cacheTried = true
					WorldFieldCache.load(bf)
				if WorldField.bakeStep(bf, u):
					_bake = 0
					if not bf.fromCache:
						WorldFieldCache.store(bf)
					WorldFieldPool.load(bf)   # the nodes earlier rings read on this planet (the ring read below finds them)
				spent += u
			elif not _ringDone:
				_readRing(u)
			_settle()
			if done or not whole:
				break
		WorldClimate.useGen(was)
		return done

	func finishNow() -> void:
		step(1 << 40)

	## How far the load is, 0 to 1, for a loading screen (by World's units: about even in time).
	func progress() -> float:
		return 1.0 if done else clampf(float(spent) / float(total), 0.0, 0.99)

	## The match's ring, read as newMatch reads it (its arena's columns and generation) and memoised where it finds it.
	func _readRing(u: int) -> void:
		var nc: int = SimConst.NC
		SimConst.setArena(_cols)
		if _ring.is_empty():   # a touch-down's ring: World's SliceJob (the pick a circle a step, the columns a slice, the held places), memoised where sliceFor finds it
			if _sj == null:
				var arena = _setup.get("arena", {})
				_sj = WorldPlanet.SliceJob.new(seed, int(_setup.get("touch", 0)), PackedByteArray(), false, int(arena.get("side", 1)) if arena is Dictionary else 1)
			if _sj.step(u):
				_ringDone = true
			spent += u
		else:
			if _rj == null:
				_rj = WorldPlanet.RingJob.new(P, _ring)
			if _rj.step(maxi(1, u / COLUMN_UNITS)):
				WorldPlanet.memoRing(seed, _ring, _rj.slice)
				_ringDone = true
			spent += u
		SimConst.setArena(nc)

	func _settle() -> void:
		var planetDone: bool = pj.done and (_flow == 0 or P.flow != null) and _bake == 0
		done = planetDone and _ringDone
		if done:
			phase = "done"
			if gen >= 3 and not _poolStored:   # this load may have read nodes the pool lacks: write them for the next ring and the next visit
				_poolStored = true
				WorldFieldPool.store(WorldField.of(P))
			spent = total
		elif phase == "plates":
			return
		elif P.grid == null and gen >= 2:
			phase = "climate"
		elif _flow > 0 and P.flow == null:
			phase = "rivers"
			spent = maxi(spent, _cells)
		elif not pj.done:
			phase = "places"
			spent = maxi(spent, _cells + _flow)
		else:
			phase = "ring"
			spent = maxi(spent, _cells + _flow + _places + _courses)
