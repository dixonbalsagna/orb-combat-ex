class_name SimCore
## The state object and the fixed-step tick: the twin of sim.js (createSim, newMatch, step, toggleAI).
## The GDScript core has one math mode, 'det' (detmath.gd): the JS core's 'native' mode uses V8's Math.sin and friends,
## which no other runtime reproduces, so parity with the prototype stays a JS-only check.


static func createSim(opts: Dictionary = {}) -> SimState:
	var fxRng: String = opts.get("fxRng", "shared")
	if fxRng != "shared":
		push_error("fxRng must be 'shared' (the only mode so far), got " + fxRng)
	var math: String = opts.get("math", "det")
	if math != "det":
		push_error("the GDScript core only has math 'det', got " + math)
	var S := SimState.new()
	S.opts = {"fxRng": fxRng, "math": math}
	S.rng = SimRng.new(7)          # the prototype's stream before its first newMatch
	S.base.resize(SimConst.NC)
	S.deform.resize(SimConst.NC)
	return S


## Break the references between a match's objects so GDScript's reference counting can free them. Fighters can point at
## each other (launchBy, rush.tgt), which is a cycle that JS's garbage collector frees and RefCounted never does.
## newMatch calls this on the outgoing match; a host that drops a sim calls it too.
static func dispose(S: SimState, keepWorld: bool = false) -> void:
	if SimField.cur == S:
		SimField.cur = null   # the field match's reference (a static) doesn't keep a disposed state alive
	if S.stage != null:
		SimStage.dispose(S)
	for f in S.fighters:
		f.launchBy = null
		f.rush = null
	S.game.ko = null
	S.game.clash = null
	S.dirS.ex = null
	S.beams.clear()
	if not keepWorld:
		WorldEpoch.release(S)   # World's derived data for this sim (the calm turn's ring jobs and preparations, and the worlds it left) lives in static dictionaries; a restored state keeps its own (a rollback restore)


## ai is {"p1": bool, "p2": bool}; a missing entry keeps the previous fighter's setting, or true with no fighters yet.
## With more than two slots, "p3" to "p5" say whether those bodies are the AI's; a missing one is false: he stands idle.
## setup (D1a; the replay header's `setup`): {"slots": [id, id]} picks any two fighters the data has, from the roster
## or the bench (default: the roster's first two; slots that are not such fighters play the default, with an error). Up
## to SimRoster.MAX_BODIES slots make a match of one versus many: slot 0 is the one, and slots 2 and up stand beyond the
## second (docs/director/one-v-many.md, stage 1),
## "names": [name, name] renames them (the mirror arms), "flip": true swaps the spawn sides. {} is the default match.
## Fight lanes: "depth": true makes depth physical for this match (S.depthOn).
## The air brake: "brake": true turns it on for this match (S.brakeOn).
## The skid's ways out (sim/core/skid.gd): "skid": true turns them on for this match (S.skidOn).
## ... its step 2, with them on: "takeOff": true the take-off (S.takeOffOn), "stamina": true the prices and their meter (S.staminaOn).
## The flee rules and the wind: "flee": true turns them on for this match (S.fleeOn).
## The beam stream: "beamSeg": true makes the beam in space a stream of segments for this match (S.beamSegOn).
## One energy model: "power" turns it on or off for this match (S.powerOn); "flatOut" tries another base for flat-out flight, in the data's range, and "travel" another
## factor along the line for a send (S.powerTravel, the page's ?travel= slider), in the data's range; "dash" makes LT held fast at
## any range (S.dashOn, power.json's dash; only with the model on); "slip" makes a dash let go before tick 6 ease to the slip's speed
## (S.slipOn, power.json's dash.slip; only with the dash on).
## The kick and the coin turn: "kick": true turns them on for this match (S.kickOn); "instant" and "climbTicks" try other values of the takeoff.
## The gravity well: "well": true turns it on for this match (S.wellOn); "wellDraw" ("rest", "capped" or "off") picks the draw's arm.
## Forms: "forms": true turns on the Protagonist's five steps and the slingshot for this match (S.formsOn).
## The intro phase: "intro": true plays the entrance before the clock; "intro": "skip" (the default) applies its effects at
## once; "intro": false starts flat, as matches did before.
## I2a: "v2": [bool, bool] marks the slots whose intents are v2 (the stance follows the held fields), and "assists":
## [[names], [names]] the Simple layout's assists per slot (SimAct.ASSISTS).
const DRY_TRIES: int = 8
const WET: float = 0.5                 # water over this under a fighter's start is a lake
static var plantWet: Array = []        # tests only: the depths startWet answers, in turn


## The deepest water either of the first two starts in; 0 when both are dry. Reads only.
static func startWet(S: SimState) -> float:
	if not plantWet.is_empty():
		return float(plantWet.pop_front())
	var d: float = 0.0
	for i in range(mini(2, S.fighters.size())):
		d = maxf(d, WorldWater.depthAt(S, S.fighters[i].x))
	return d if d > WET else 0.0


## The job's last step. A start can lie in a lake (World picks it before the match's water is laid): with a fighter in water and
## the arena one of the planet's baked ones, the same job lays the match again on the next in the pick's order (DRY_TRIES at
## most), else on the shallowest seen. A dry start is only read. False: the job goes on.
static func _dryStart(J: MatchJob) -> bool:
	if J.S.startAir > 0.0:   # a start in the air is over the water, not in it: the asked place stands
		J.S.startWet = 0.0
		J.S.startMoved = 0
		return true
	if J.last < 0:
		var wet: float = startWet(J.S)
		if J.at == 0:
			J.asked = J.setup
			if wet > 0.0:
				J.more = WorldStarts.after(J.setup).slice(0, DRY_TRIES)
		if wet < J.bestWet:
			J.bestWet = wet
			J.bestAt = J.at
		if wet > 0.0 and J.at < J.more.size():
			J.again(J.at + 1)
			return false
		if wet > 0.0 and J.bestAt != J.at:
			J.last = J.bestAt
			J.again(J.bestAt)
			return false
	J.S.startWet = J.bestWet      # over 0: no dry start was found, this is the shallowest
	J.S.startMoved = J.bestAt     # how far along the pick's order the start was taken; 0 is the asked one
	return true


static func newMatch(S: SimState, seed: int, ai: Dictionary = {}, setup: Dictionary = {}) -> void:
	var j := beginMatch(S, seed, ai, setup)
	while not j.step():
		pass


## A match's start in pieces (docs/architecture/match-start.md; Performance's phone freeze, 2026-10-26): a host steps one
## piece a frame and draws its loading screen between them. The pieces are newMatch's own work in its own order, cut at
## its seams: the head (with a planet's world, or the first piece of WorldTerrain's); the world (WorldTerrain's GenJob:
## the ground in slices, the smoothing, a settlement a piece, the rest); the fighters; the setups, a few a piece; the
## intro; the mood. newMatch is this job run to its end, so the state is the same however it is stepped. Each piece binds
## the match's statics first (the arena's length, a planet's biome columns, its generation), so another sim stepping
## between two pieces does not change it. A setup refused (SimPlanetLoad.strict, a gen 2 planet not made) is a job done at
## once that touched nothing.
static func beginMatch(S: SimState, seed: int, ai: Dictionary = {}, setup: Dictionary = {}) -> MatchJob:
	setup = WorldDefault.apply(setup, seed, true)   # a setup that names no planet plays the world the data says (data/biomes/world.json: the hand-made arena until GW1b, then the one fixed planet: tests and headless matches never draw); an explicit planet or world: "arena" wins. The host's quick match draws its planet itself (WorldDefault.part) and names it
	var j := MatchJob.new()
	j.S = S
	j.seed = seed
	j.ai = ai
	j.setup = setup
	if SimPlanetLoad.strict and not SimPlanetLoad.mayStart(setup):   # the game's host loads a gen 2 planet first (SimPlanetLoad): never made cold in a match's start
		SimPlanetLoad.refused += 1
		if not FighterData.quiet:
			push_error("SimCore.newMatch: planet %d (gen %d) is not made: load it first (SimPlanetLoad)" % [int(setup.planet), SimPlanetLoad.genOf(setup)])
		j.refused = true
		j.done = true
	return j


class MatchJob extends RefCounted:
	const AFTER_WORLD: int = 8   # the pieces after the world's (for progress)
	var S: SimState
	var seed: int = 0
	var ai: Dictionary = {}
	var setup: Dictionary = {}
	var phase: int = 0
	var gj = null                # World's GenJob, while the world is made
	var pgj = null               # World's planet world (WorldPlanetWorld.GenJob), while it is made: a step is one of its units
	var hadPlanetWorld: bool = false   # the match's world came from a planet (for progress)
	var worldSteps: int = 0      # the steps the planet world took (they are not pieces of the estimate)
	var planetCols := PackedByteArray()
	var fineCols := PackedByteArray()
	var gen: int = 0
	var pieces: int = 0
	var done: bool = false
	var refused: bool = false
	var asked: Dictionary = {}    # the setup as asked (a replay keeps this one, and moves the same way)
	var more: Array = []          # the baked arenas after it
	var at: int = 0               # which is being laid; 0 is the asked one
	var last: int = -1            # the shallowest, being laid again
	var bestWet: float = INF
	var bestAt: int = 0
	var held: float = 0.0         # the loading bar's highest so far

	func again(i: int) -> void:
		at = i
		setup = asked
		if i > 0:
			setup = asked.duplicate(true)
			setup["arena"] = more[i - 1]
		phase = 0
		done = false
		gj = null
		pgj = null
		hadPlanetWorld = false
		worldSteps = 0
		pieces = 0
		planetCols = PackedByteArray()
		fineCols = PackedByteArray()
		gen = 0

	## One piece; true when the match has started (or was refused).
	func step() -> bool:
		if done:
			return true
		pieces += 1
		S.pace = SimHorde.paceOf(setup)
		SimHorde.bindPace(S)
		if phase > 0:   # the match's statics, as the head set them (another sim may have stepped since)
			SimConst.setPlanet(S.planetNC)
			SimConst.setArena(S.arenaCols)
			WorldBiomes.planetCols = planetCols
			WorldBiomes.fineCols = fineCols
			WorldClimate.curGen = gen
		match phase:
			0:
				SimCore._mHead(self)
			1:
				if pgj != null:
					worldSteps += 1
					if pgj.step():
						pgj = null
						phase = 2
				elif WorldTerrain.genStep(S, gj):
					gj = null
					phase = 2
			2:
				SimCore._mFighters(self)
			3:
				SimCore._mSetupsA(self)
			4:
				SimCore._mSetupsB(self)
			5:
				SimCore._mSetupsC(self)
			6:
				SimIntro.setup(S, setup) # the intro phase, when the setup asks for it
				phase = 7
			7:
				DirData.dataHash()   # the director's data, parsed once a process in a piece of its own (else the first live tick pays it: DirInterrupt.on); it changes no state
				phase = 8
			8:
				SimCore._mEnd(self)
		SimState.sealFresh()   # the world's generation records, sealed piece by piece (snapshots share them)
		planetCols = WorldBiomes.planetCols   # what this match's pieces have set, bound again at the next
		fineCols = WorldBiomes.fineCols
		gen = WorldClimate.curGen
		var over: bool = done and SimCore._dryStart(self)
		if over:   # the start is the one that stays (a wet one is laid again first)
			DirSwing.warmAtLoad(S)
		return over

	## How far the start is, 0 to 1, for a loading screen: the pieces done over an estimate of them all (the head, the
	## ground's slices, the smoothing, a piece a settlement, the lanes, the rest, and the pieces after the world).
	## Never runs backwards: while a moved start is laid again the bar holds where it got to.
	func progress() -> float:
		if done:
			return 1.0
		held = maxf(held, _progress())
		return held

	func _progress() -> float:
		if done:
			return 1.0
		if pgj != null:   # a planet's world: the head's piece, then the world's own steps (90% of the bar), then the pieces after
			return clampf(0.05 + 0.85 * pgj.progress(), 0.0, 0.9)
		if hadPlanetWorld:
			return clampf(0.9 + 0.1 * float(pieces - worldSteps - 1) / float(AFTER_WORLD), 0.9, 0.99)
		var est: int = 1 + int(ceil(float(SimConst.PLANET_NC) / float(WorldTerrain.HEIGHT_SLICE))) + 3 + WorldSettle.data().get("settlements", []).size() + AFTER_WORLD
		return clampf(float(pieces) / float(maxi(est, pieces + 1)), 0.0, 0.99)


static func _mHead(J: MatchJob) -> void:
	var S: SimState = J.S
	var setup: Dictionary = J.setup
	DirBeam.pushModes = DirBeam.pushModesOf(setup)   # each player's push in a beam struggle, his option (Game Design, playable-build.md section 3): the director's, with every match
	if setup.has("aiLevel"):   # the computer's level for this match, the start menu's choice (UI): a level of data/director/ai.json. The file's own level is "" (as a match with no key runs), so a match at it is the same as ever; the replay header names the level by the same rule (SimReplay.dataHash: DirAI.levelOf)
		DirAI.level = DirAI.levelOf(setup)
	S.game.seed = float(J.seed & 0xFFFFFFFF)
	S.rng = SimRng.new(J.seed & 0xFFFFFFFF)
	S.planetNC = WorldPlanetSize.colsOf(setup)   # the planet's size in columns (World, data/biomes/sizes.json): medium's 4,800 unless the setup names a size
	SimConst.setPlanet(S.planetNC)
	S.arenaCols = _arenaCols(setup)   # the arena's length in columns (World: a ring of the planet's; needs a planet), else the planet's own round (the size's cap past big)
	SimConst.setArena(S.arenaCols)
	WorldBiomes.planetCols = PackedByteArray()
	WorldBiomes.fineCols = PackedByteArray()
	WorldClimate.useGen(0)   # the data's generation unless the setup names one (WorldPlanetWorld.gen)
	S.planetRing = {}   # World: the planet match's ring (planet_world.gd sets it)
	S.epoch = null   # World's calm-moment turn (world/epoch.gd): a planet match with it on sets it
	S.bFirst = 0
	S.ringsOn = false   # two rings: set with the stage (SimRings.setup)
	S.meetOn = SimMeet.onFor(setup)   # the projectile meeting: data/fight/meet.json, or the setup's "meet" (sim/core/meet.gd); before the world is
	# made, since with it on the buildings' index takes those across the fighters' line (WorldStructures.inBand)
	S.wallsOn = setup.get("walls", SimDepth.walls()) == true   # ADR 0015, buildings collide: depth.json's "walls", or the setup's own for this match; before the world is made, since the buildings' index reads it (WorldStructures.inBand)
	S.wayOverOn = S.wallsOn and setup.get("wayOver", SimDepth.wayOver()) == true   # the turn up a wall (SimFighter.wallTurn), only with the walls: depth.json's "wayOver", or the setup's
	S.rushOverOn = S.wallsOn and setup.get("rushOver", SimDepth.rushOver()) == true   # a rush over the houses, only with the walls
	S.dashThroughOn = S.wallsOn and setup.get("dashThrough", SimDepth.dashThrough()) == true   # a high form's dash through houses (depth.json dashThrough)
	S.fallDownOn = setup.get("fallWhenDown", SimDepth.fallWhenDown()) == true
	S.waterFollowsOn = setup.get("waterFollows", SimSwing.data().get("waterFollows", false)) == true   # (data/fight/swing.json)
	S.frame = null   # a field world's line and swing (sim/core/field.gd): a gen 3 setup sets them
	S.frame0 = null
	S.swing = null
	S.bX = PackedFloat64Array()
	S.bZ = PackedFloat64Array()
	S.bJ = PackedFloat64Array()
	S.bDir = PackedFloat64Array()
	S.bList = PackedInt32Array()
	S.bListKey = -1
	S.bListN = -1
	S.fieldRecs = []
	S.store = PackedFloat64Array()
	S.storeN = 0
	S.storeHash = 0
	SimField.cur = null
	J.phase = 2
	if setup.has("planet"):   # a setup with a planet reads its world from the slice, in steps (WorldPlanetWorld.GenJob: the same work as WorldPlanetWorld.gen, a unit a step); without one, today's world
		J.pgj = WorldPlanetWorld.begin(S, setup)
		if J.pgj != null:
			J.hadPlanetWorld = true
			J.phase = 1
	if J.pgj == null:
		J.gj = WorldTerrain.genBegin(S)   # in pieces (WorldTerrain.genStep): genWorld's work in genWorld's order
		J.phase = 1


static func _mFighters(J: MatchJob) -> void:
	var S: SimState = J.S
	var ai: Dictionary = J.ai
	var setup: Dictionary = J.setup
	S.fineCols = WorldBiomes.fineCols
	S.planetGen = WorldClimate.curGen
	S.planetCols = WorldBiomes.planetCols   # the statics a world sets belong to this match: step takes them again when another match has built since
	S.worldId = WorldBiomes.claim()
	S.contactOn = WorldContact.enabled()   # World's ground contact (world/contact.gd): a copy of the data's switch
	var p1ai: bool = bool(ai["p1"]) if ai.has("p1") and ai["p1"] != null else (S.fighters[0].ai != null if S.fighters.size() > 0 else true)
	var p2ai: bool = bool(ai["p2"]) if ai.has("p2") and ai["p2"] != null else (S.fighters[1].ai != null if S.fighters.size() > 1 else true)
	dispose(S)
	S.stage = null
	var fights: int = SimStage.fightsOf(setup)   # two AI fights on one line (sim/core/stage.gd), else one
	var horde: bool = setup.get("horde", SimHorde.enabled()) == true   # the horde: five fixed slots, the seats then the places (sim/core/horde.gd)
	var slots: Array = SimHorde.slots(setup) if horde else setup.get("slots", SimStage.slotsFor() if fights == 2 else FighterData.order().slice(0, 2))
	if not SimRoster.slotsOk(slots, SimHorde.flightsFor(setup) if horde else 0):   # (a horde with GB-019's flight slots has them past the five)
		# slots that are not 2 to MAX_BODIES fighters the data has (the roster's or the bench's): the default pairing plays
		if not FighterData.quiet:
			push_error("SimCore.newMatch: the setup's slots %s are not 2 to %d fighters the data has; the default pairing plays" % [str(slots), SimRoster.MAX_BODIES])
		slots = FighterData.order().slice(0, 2)
	var start_x: float = SimConst.START_X
	if setup.get("start", "") == "crossing":   # a demo start astride a crossing of the city (World: lanes.json demo_start); default off
		start_x = WorldLanes.demoStartX(S, SimConst.START_GAP, SimConst.START_X)
	if setup.has("planet"):
		start_x = float(WorldPlanet.touchCol()) * SimConst.COL - SimConst.START_GAP * 0.5   # astride the touch-down
	var x0: float = start_x
	var x1: float = start_x + SimConst.START_GAP
	var flip: bool = setup.get("flip", false)
	S.fighters = [SimRoster.createFighter(FighterData.def(slots[0]), x1 if flip else x0, "p1", p1ai), SimRoster.createFighter(FighterData.def(slots[1]), x0 if flip else x1, "p2", p2ai)]
	# the bodies past the pair (one versus many): beyond the second, away from the first, facing back at him
	var away: float = -1.0 if flip else 1.0
	for k in range(2, slots.size()):
		var gx: float = SimWrap.wrap(S.fighters[1].x + away * SimRoster.GUARD_SPACING * float(k - 1))
		var key: String = "p%d" % (k + 1)
		S.fighters.append(SimRoster.createFighter(FighterData.def(slots[k]), gx, key, horde or ai.get(key, fights == 2) == true))
	if setup.has("names"):
		for k in range(mini(setup.names.size(), S.fighters.size())):
			S.fighters[k].name = setup.names[k]
	for k in range(S.fighters.size()):
		S.fighters[k].y = 60.0
		S.fighters[k].face = (-1.0 if flip else 1.0) if k == 0 else (1.0 if flip else -1.0)
		S.fighters[k].stance = 0.0
	if fights == 2 and S.fighters.size() == 4:
		SimStage.place(S)
	S.beams.clear()
	S.T = 0.0
	S.game.ko = null
	S.game.koT = 0.0
	S.game.ts = 1.0
	S.game.clash = null
	S.dirS.ex = null
	S.dirS.cool = 0.6
	S.dirS.stop = 0.0
	S.dirS.lastLaunch = ""
	S.dirS.lastLaunch2 = ""
	S.dirS.sinceBrunt = 0.0   # B2: the pity counter and the last brunt belong to a match
	S.dirS.lastBrunt = -1.0
	S.dirS.exN = 0
	S.dirS.biomeT = PackedFloat64Array()   # location variety (granted line): the director sizes it on the first tick
	S.dirS.craterT = PackedFloat64Array()   # Encounter's slice (a) (granted line)
	S.dirS.lineSin = 0.0   # D1: the director's line, carry, wait and sidestep belong to a match
	S.dirS.lineSide = 0
	S.dirS.carryZ = 0.0
	S.dirS.homeWait = 0
	S.dirS.sideT = 0
	S.dirS.sideWay = 0
	J.phase = 3


static func _mSetupsA(J: MatchJob) -> void:
	var S: SimState = J.S
	var setup: Dictionary = J.setup
	SimAct.setup(S, setup)   # I2a: each fighter's action state
	S.cata = null   # no catastrophe yet (the tier-5 window sets it up from the stage's ceiling)
	S.depthOn = setup.get("depth", SimDepth.enabled()) == true   # fighters in depth: the data's switch (data/combat/depth.json), or the setup's own for this match
	S.brakeOn = setup.get("brake", SimBrake.enabled()) == true   # the air brake: the data's switch (data/fight/brake.json), or the setup's own for this match
	SimBrake.setup(S)   # each fighter's brake state while the brake is on
	S.skidOn = setup.get("skid", SimSkid.enabled()) == true   # the skid's ways out: the data's switch (data/fight/skid.json), or the setup's own for this match
	S.takeOffOn = SimSkid.takeOffFor(S, setup)   # ... step 2's parts, only with the ways on
	S.staminaOn = SimSkid.staminaFor(S, setup)
	SimSkid.setup(S)   # each fighter's skid state while they are on
	S.fleeOn = setup.get("flee", SimFlee.enabled()) == true   # the flee rules and the wind: the data's switch (data/fight/vitals.json flee), or the setup's own for this match
	SimFlee.setup(S)   # each fighter's wind while they are on
	S.beamSegOn = setup.get("beamSeg", SimBeamSeg.defaultOn()) == true   # the beam stream: on with the beam trial, or by the data's switch (data/fight/beamseg.json), or the setup's own for this match
	SimPower.setup(S, setup)   # one energy model: the data's switch (data/fight/power.json), or the setup's "power"; "flatOut" tries another base, "travel" another factor along the line
	S.kickOn = setup.get("kick", SimKick.enabled()) == true   # the kick and the coin turn: the data's switch (data/fight/kick.json), or the setup's
	S.walkOn = setup.get("walk", SimWalk.enabled()) == true   # the walk's climb limit: the data's switch (data/fight/walk.json), or the setup's own for this match
	S.wellOn = setup.get("well", SimWell.enabled()) == true   # the gravity well: the data's switch (data/fight/well.json), or the setup's; "wellDraw" the draw's arm
	SimWell.setup(S, setup)
	SimKick.setup(S, setup)
	S.hordeOn = setup.get("horde", SimHorde.enabled()) == true   # the horde: the data's switch (data/fight/horde.json), or the setup's
	S.hordePlaces = SimHorde.placesOf(setup) if S.hordeOn else SimHorde.PLACES
	SimHorde.places = S.hordePlaces
	S.jugOn = SimJuggle.onFor(S, setup)   # the pack's juggle: horde.json juggle.enabled, or the setup's "juggle" (sim/core/juggle.gd)
	S.fallOn = S.hordeOn and SimHorde.flightsFor(setup) > 0   # GB-019's flight slots: horde.json flight.enabled, or the setup's "hordeFlight" (sim/core/horde.gd carry)
	S.pairOn = setup.get("pair", SimPair.enabled()) == true   # two bodies held together: data/fight/pair.json's switch, or the setup's "pair" (sim/core/pair.gd)
	SimPair.setup(S)
	S.bodyHitOn = S.hordeOn and setup.get("bodyHit", SimBodyHit.enabled()) == true   # bodies hit bodies: data/fight/bodyhit.json's switch, or the setup's "bodyHit" (sim/core/bodyhit.gd)
	J.phase = 4


static func _mSetupsB(J: MatchJob) -> void:
	var S: SimState = J.S
	var setup: Dictionary = J.setup
	S.formsOn = setup.get("forms", SimForms.enabled()) == true   # forms: the data's switch (data/fight/forms.json), or the setup's own for this match
	SimForms.setup(S)   # each fighter's form state while forms are on, and his own steps when his data has them
	SimBoons.apply(S, setup)   # the run's rare boons (the setup's "boons"): none in versus
	if setup.has("startTier"):   # a training start at this tier (rule-of-cool-map.md row 5): both fighters, on the ladder's own start
		for f in S.fighters:
			SimBoons._start(S, f, int(setup.startTier) - 1)
	S.flightOn = setup.get("flight", SimFlight.enabled()) == true   # the launch's curve: the data's switch (data/fight/flight.json), or the setup's own
	SimFlight.setup(S)   # each fighter's flight state while the curve is on
	J.phase = 5


static func _mSetupsC(J: MatchJob) -> void:
	var S: SimState = J.S
	var setup: Dictionary = J.setup
	S.hitstopOn = setup.get("hitstop", SimHitstop.enabled()) == true   # hit-stop by weight: the data's switch (data/fight/hitstop.json), or the setup's own
	S.hsAny = setup.get("hitstopBudget", SimHitstop.anyEnabled()) == true and not SimHitstop.blindAny   # the freeze budget on whichever table is live (hitstop.json's budgetAny, or the setup's own)
	SimHitstop.setup(S)   # the freeze budget while it is on
	S.ricOn = setup.get("ricochet", SimRicochet.enabled()) == true   # the ricochet's glance: the data's switch (data/fight/ricochet.json), or the setup's own
	if S.swing != null:   # a field world's motion (full, slow, off): a setup value, the data's otherwise (sim/core/swing.gd)
		S.swing.motion = SimSwing.motionOf(setup)
	WorldTerrain.initRows(S)   # T: the depth rows exist only when depth is on
	if WorldFill.floorOn():   # a flat start stands on the floor of a lake or the sea, not under it (docs/world/lake-floor.md). Read here, not with the 60 above: the water's level reads this match's depth switch and rows, a reused state still holds the last match's until now
		for f in S.fighters:
			f.y = maxf(60.0, WorldWater.floorAt(S, f.x))
	SimPause.reset(S)        # Q10: the pause bank
	SimShots.reset(S)        # no shots in flight
	SimHorde.setup(S, setup)   # the horde's run and each body's part; away bodies parked (after the floor's start above, which would set them down)
	S.startAir = SimIntro.airHeight(setup)   # a start in the air (data/fight/intro.json manyStarts): the intro places it
	J.phase = 6


static func _mEnd(J: MatchJob) -> void:
	var S: SimState = J.S
	SimMood.reset(S)   # M1: the mood, the act and each fighter's style
	S.out.feed.clear()
	S.out.fx.clear()
	S.tick = 0
	S.dt = 0.0
	if SimStage.fightsOf(J.setup) == 2 and S.fighters.size() == 4:
		SimStage.open(S, J.seed, J.setup)
	S.bindStructures()   # the world's buildings and trees: their per-tick fields into the state's arrays (snapshots share the records)
	SimSwing.warmIndex(S)   # a field world: the swing index's cells, a loading screen's 15 ms rather than the first turn's
	SimHorde.start(S, J.setup)   # the roof send's start: a horde match by World's town, before the first tick (World's roof.json switch, off), unless the ground was picked
	if J.setup.has("thrower"):   # a match set up for the computer thrower (sim/director/thrower.gd): nothing else asks for one
		SimDir.thrower(S, J.setup)
	J.done = true


## The arena's columns from the setup, guarded: setup.arena {"cols": n, "side": 1 or -1} with a setup.planet, n a whole number from 600 to 4,800 and a multiple of 8 (the ground's largest stride: Rendering's chunks and copies; a ring a fight fits in); anything else is the planet's own 4,800, with an error (World: docs/world/shifting-arena-design.md section 3).
static func _arenaCols(setup: Dictionary) -> int:
	var arena = setup.get("arena", null)
	if arena == null:
		return mini(SimConst.PLANET_NC, WorldPlanetSize.arenaCap(SimConst.PLANET_NC))
	var n = arena.get("cols", null) if arena is Dictionary else null
	var ok: bool = setup.has("planet") and (n is int or n is float) and float(n) == floorf(float(n)) and float(n) >= 600.0 and float(n) <= float(SimConst.PLANET_NC) and int(n) % 8 == 0
	if not ok:
		if not FighterData.quiet:
			push_error("SimCore.newMatch: setup.arena %s needs a planet and cols a whole number from 600 to %d, a multiple of 8; the planet's own arena plays" % [str(arena), SimConst.PLANET_NC])
		return SimConst.PLANET_NC
	return int(n)


## One fixed step (sim.js step). inputs is [intent or null, ...] a slot, or null (AI fighters ignore it; a slot past the
## list's end has none). Returns
## false during hit-stop (no input consumed; the host keeps its key presses for the next tick), true otherwise.
static func step(S: SimState, inputs = null) -> bool:
	SimHorde.places = S.hordePlaces   # placeEnd and isFlight answer for the match being stepped (a restored one too)
	var live: bool = _step(S, inputs)
	S.bindCheck()   # a tick that replaced the buildings or the trees (a world's tool) binds them again; the calm turn binds its own
	SimState.sealFresh()   # the generation records this tick made (the calm turn's) are sealed before a snapshot can share them
	return live


static func _step(S: SimState, inputs) -> bool:
	if SimConst.PLANET_NC != S.planetNC:
		SimConst.setPlanet(S.planetNC)
	if SimConst.NC != S.arenaCols or WorldBiomes.worldId != S.worldId:   # the arena's length and a planet's biomes are statics: a match takes its own again, whatever another match has built since (two sims alive in one process)
		SimConst.setArena(S.arenaCols)
		WorldBiomes.planetCols = S.planetCols
		WorldBiomes.fineCols = S.fineCols
		WorldClimate.curGen = S.planetGen
		WorldBiomes.worldId = S.worldId
	SimField.bindStep(S)   # a field world's read: this match is the one reading, and no far scope is open
	SimPower.bindStep(S)
	SimHorde.bindPace(S)
	if S.stage != null:
		return _stepFights(S, inputs)
	var dtReal: float = SimConst.DT
	var dt: float = dtReal * S.game.ts
	S.dt = dt
	S.tick += 1
	if SimIntro.tick(S, inputs):   # the intro phase: pre-clock ticks; the sim holds as in a pause, and only a skip press is read
		SimFx.tickMark(S, dt, false)   # ... but effects run at full speed (not a pause's tenth), so the landing's dust and debris settle
		return false
	return _fightTick(S, inputs, dtReal, dt)


## A match of more than one fight (sim/core/stage.gd): the line's tick once, then each fight's, in slot order, on its own
## clock and its own holds. Fight 0 ends up in S.
static func _stepFights(S: SimState, inputs) -> bool:
	var held: int = S.stage.cur   # the fight a host held between ticks: its list is the host's to drain (NetLan holds its player's)
	SimStage.enter(S, 0)   # a host may have held another fight between ticks
	if held != 0 and SimCross.blind != 7:   # fight 0's list isn't the host's then: it keeps one tick's events, as the others' do (7: tests only, the old rule)
		S.out.feed.clear()
		S.out.fx.clear()
	S.tick += 1
	if SimIntro.tick(S, inputs):
		SimFx.tickMark(S, S.dt, false)
		return false
	if S.ringsOn:
		SimRings.read(S, inputs)   # two rings: each player's Up (sim/core/rings.gd)
		SimRings.tick(S)   # ... then part, follow, rejoin, join
	SimStage.swingTick(S)
	if S.stage.cross:
		SimStage.clockTick(S)   # 2v2: one clock for both fights' time cap and last event (data/fight/cross.json)
	var dtReal: float = SimConst.DT
	var live: bool = false
	for i in range(S.stage.fights.size()):
		SimStage.enter(S, i)
		if i > 0 and (i != held or SimCross.blind == 7):   # every other fight's list holds its own tick's events, for the picture (SimHost.other_events)
			S.out.feed.clear()
			S.out.fx.clear()
		if S.stage.split:
			SimStage.swingOwn(S)   # two rings: this fight's own line turns in its own tick
		var dt: float = dtReal * S.game.ts
		S.dt = dt
		if _fightTick(S, SimStage.inputsOf(inputs, i), dtReal, dt):
			live = true
		if S.stage.cross:
			SimCross.beams(S)   # 2v2: this fight's beams on the other fight's bodies
	SimStage.enter(S, 0)
	if S.stage.cross:
		SimCross.settle(S)   # 2v2: the two standing, one on each team, rejoined once both fights are finished
	SimField.warmStep(S)
	return live


## One fight's tick: its holds, its clock, its fighters, its director.
static func _fightTick(S: SimState, inputs, dtReal: float, dt: float) -> bool:
	if SimPause.frozenTick(S):   # Q10: a pausing set piece is a run of frozen ticks, ahead of the hit-stop
		if S.epoch != null:
			WorldEpoch.tick(S, false)   # the calm turn's warm runs under a pause too: no hold, so it only reads
		SimFx.tickMark(S, dt, true)
		return false
	if S.dirS.stop > 0.0:
		S.dirS.stop -= dtReal
		if S.hs != null:
			SimHitstop.frozen(S)   # the freeze budget counts every frozen tick of a hit-stop
		if S.epoch != null:
			WorldEpoch.tick(S, false)   # ... and the calm turn's warm, as under a pause
		SimFx.tickMark(S, dt, true)
		return false
	S.T += dt
	if S.stage != null and S.stage.cross:
		SimCross.deliver(S)   # 2v2: hits from another fight land on this one's live tick, on its clock
	if S.frame != null and S.stage == null:   # with fights, once a tick ahead of them (_stepFights)
		SimSwing.tick(S)   # the turntable: the line turns before anyone reads it this tick
	if S.epoch != null:
		WorldEpoch.tick(S, DirCalm.hold(S))   # the calm-moment turn: swap when decided, held (Encounter's DirCalm.hold) and calm
	if S.hs != null:
		SimHitstop.live(S)   # ... over the last minute of fight
	SimPause.liveTick(S)   # Q10: the pause bank accrues on match time
	if S.fleeOn:
		SimFlee.latch(S)   # F7 (a): each fighter's running spell as the tick begins, for the wear's fade
	if S.game.ko != null:
		S.game.koT += dt
		if S.game.koT > DirExchange.koSlow(S):   # 2.2 s of fight time, an own ending's less (the fight S holds: in two against two the other never slows)
			S.game.ts = 1.0
	var ord: Array = [0, 1] if S.rng.next() < 0.5 else [1, 0]
	for k in range(2, S.fighters.size()):   # the bodies past the pair, after it, in slot order: one draw a tick, as with two
		ord.append(k)
	for k in ord:
		SimControl.control(S, S.fighters[k], inputs[k] if inputs != null and k < inputs.size() else null)
	if S.wellOn:
		SimWell.tick(S)   # the wells: each fighter's zone against the rival's well, and the draw, from the bodies as the tick began
	if S.pairOn:
		SimPair.prune(S)   # a hold another system broke since the pairs last flew is over before anyone moves (sim/core/pair.gd)
	var bodies: Array = SimBodyHit.before(S) if S.bodyHitOn else []   # where each body is before it moves
	for f in S.fighters:
		if S.hordeOn and f.out:
			continue   # the horde: an away body is not stepped (no power fills, no tier rises, no pause from an empty slot)
		SimFighter.stepFighter(S, f, dt)
	if S.pairOn:
		SimPair.step(S, dt)   # held pairs fly from one point (sim/core/pair.gd); the director reads what they met this same tick
	if S.bodyHitOn:
		SimBodyHit.step(S, bodies, dt)   # bodies in flight meet bodies, in order of the time of touch (sim/core/bodyhit.gd)
	DirExchange.dirUpdate(S, dt)
	DirBeam.beamStep(S, dt)
	SimShots.step(S, dt)   # energy blasts in flight: they move, trade, and meet fighters and the ground
	if S.hordeOn:
		DirHorde.shots(S)   # the horde: this tick's blasts on the pack count as pack blows of their weight (sim/director/horde.gd)
	WorldWater.step(S)
	SimMood.tick(S)   # M1: reads this tick's events; writes only its own state and events
	if S.cata != null and S.cata.ashLeft > 0:
		SimCata.tick(S)   # the catastrophe's ash rises (a blast cloud started it)
	if S.formsOn:
		SimForms.events(S)   # forms: the Trial fill reads this tick's events (the opponent's forms, his blows, the opponent's commitments)
	WorldCollateral.tick(S)
	SimFx.tickMark(S, dt, false)
	if S.game.clash != null:
		var c = S.game.clash
		var p: float = SimMathx.jclamp((S.T - c.t0) / c.dur, 0.0, 1.0)
		var mid: float = c.mid if c.mid >= 0.0 else 0.5 + (1.0 if c.aw else -1.0) * 0.35 * p   # a struggle's meeting point, else the old clash's glide
		var ax: float = c.A.x
		var dx: float = SimWrap.sdx(ax, c.D.x)
		var sx: float = SimWrap.wrap(ax + dx * mid)
		var sz: float = c.A.z + (c.D.z - c.A.z) * mid
		SimFx.spark(S, sx, (c.A.y + (c.D.y - c.A.y) * mid) + 38.0, 3, "#ffffff", 700.0, sz)
		SimFx.shake(S, 7.0, sx, sz)
	if S.stage == null:
		SimField.warmStep(S)
	return true


## The match is over: its KO; or, with hits across two fights on (sim/core/cross.gd), a team with nobody standing, as one fight's KO
## isn't the match's end. What a host asks.
static func ended(S: SimState) -> bool:
	if S.hordeOn:
		return S.horde.over != 0   # the horde: the run's own end, never a KO
	if S.stage != null and S.stage.cross:
		return S.stage.over >= 0
	return S.game.ko != null


static func toggleAI(S: SimState, idx: int) -> void:
	var f = SimStage.bodies(S)[idx] if S.stage != null else S.fighters[idx]   # with fights, a slot of the match
	f.ai = null if f.ai != null else SimState.AiState.new()
