class_name WorldPin
extends RefCounted
## Tests only (GW1a, A1): pins World's data in memory to the values main shipped before the golden window "Main is the game" (GW1a), so a check written for the old defaults keeps testing the old path while the data
## plays the new ones. The values are the 9 November build's differences from the old main (docs/world/world-default.md): climate.json gen 1, water v2 off (enabled, surface, floor, flowWarm 0), contact settle off,
## field plans everywhere off, the arena's calm turn off (rings.json turn.on 0, interrupts calmTurn and water off), and the energy model and the dash off (power.json). A check that tests the new default does not
## call it; one that tests the old path calls it first. It changes this process's memory only, never a file.
##   WorldPin.shipped()


static var _on0 = null     # the model's and the dash's switches as the data has them, kept at the first call (a check that runs both ways calls shipped twice)
static var _dash0 = null


## power false: the energy model and the dash off, as main shipped them before GW1a. power true: they stay as the data has them (Orb's real path); a check that runs a body both ways calls shipped(false) then shipped(true).
static func shipped(power: bool = false) -> void:
	# each module's data is loaded first (a module that loads on its first call would write the file's values over these)
	var fw = WorldFill.data().get("flowWarm", null)
	SimPower._ensure()
	if _on0 == null:
		_on0 = SimPower.on_
		_dash0 = SimPower.dashOn_
	WorldClimate.data()["gen"] = 1
	WorldClimate.useGen(0)
	WorldFill.K_ON = false
	WorldFill.K_SURF_ON = false
	WorldFill.K_FLOOR_ON = false
	if fw is Dictionary:
		fw["cols"] = 0
	WorldContact.K_PERTIER = WorldContact.data().bounce.perTier
	WorldContact.K_MAXC = 8
	WorldPlan.everywhereOverride = 0
	var tn = WorldRingPick.cfg().get("turn", null)
	if tn is Dictionary:
		tn["on"] = 0
	var di: Dictionary = DirInterrupt.data()
	if di.get("calmTurn") is Dictionary:
		di["calmTurn"]["enabled"] = false
	if di.get("water") is Dictionary:
		di["water"]["enabled"] = false
	SimPower.on_ = bool(_on0) if power else false
	SimPower.dashOn_ = bool(_dash0) if power else false
	DirLaunch.forceBiome = 0   # the planner does not read the ground (launch_biome.json biome.enabled)


## Tests only (GW1b): the launch's travel as it was before GW1b's energy addendum (data/fight/power.json launchTravel 2.0, now 1.5). A check that stages a send at a tower 3,000 units away was written for it: at 1.5 the aim finds no plan and the check reads no hit at all. Memory only.
static var _travel0 = null   # the data's launch travel, kept at the first call


static func launchTravelOld() -> void:
	SimPower._ensure()
	if _travel0 == null:
		_travel0 = SimPower.launchTravel
	SimPower.launchTravel = 2.0


## Tests only (GW1b): the launch travel back at the data's shipped value (1.5) after launchTravelOld: the wall rows that run at it (landing review W-2). Memory only.
static func launchTravelShipped() -> void:
	SimPower._ensure()
	if _travel0 != null:
		SimPower.launchTravel = float(_travel0)


## Tests only (window 8): the default world's opening and every planet's touch-down as they were before planet.json touchClear (the clear opening, docs/world/pending/opening-distance/). A check whose rows stand on the old ring (fixed columns, lakes, towns, pinned hashes of planet 7 touch 3) calls it first. Planets are memoised by seed and copy the data when made, so the memo is cleared too. Memory only: each check is its own process, so nothing is put back.
static func oldOpening() -> void:
	WorldPlanet.cfg()["touchClear"] = 0.0
	WorldPlanet.forget()


## Tests only (the planet change, 27 December 2026): today's planet, with the change OFF: no deep ocean, no rounded ranges, holes don't flood from the table, and today's baked starts.
## For a check whose rows stage bodies and effects by hand at fixed places. Such a check tests nothing of the new ground: it keeps one row on it (new_ground.gd, newPlanet).
static func oldPlanet() -> void:
	_planetChange(false)
	print("PIN WorldPin.oldPlanet: this check plays TODAY'S planet, the planet change OFF. Only a row that says 'new ground' sees the new one.")


## Tests only: the change ON again, for that one row.
static func newPlanet() -> void:
	_planetChange(true)
	print("PIN WorldPin.newPlanet: the planet change ON for the rows that follow, the giants' rule with it when the tree has one.")


static var _heldHad = null
static var _cutHad = null   # craters that only cut, as the checkout had it (the trial row crater_cut_only may be on by itself)
static var _giantHad = null   # the giants' rule as the run had it


static func _planetChange(on: bool) -> void:
	if _cutHad == null:
		_cutHad = WorldCraters.globeCutOnly()
	if _heldHad == null:
		_heldHad = WorldCraters.globeFlattenHeld()
	WorldCraters.setFlattenHeld(on or bool(_heldHad))
	WorldCraters.setCutOnly(on or bool(_cutHad))   # the change goes on with craters that only cut: the two are one commit when the data says on
	WorldDeep.setOn(on)
	WorldRanges.setOn(on)
	if FileAccess.file_exists("res://data/biomes/giants.json"):   # the new planets are played with their giants
		if _giantHad == null:
			if not WorldRanges._loaded:
				WorldRanges._load()
			_giantHad = not WorldRanges.rule.is_empty()
		WorldRanges.setGiantRule(on or bool(_giantHad))
	WorldFill.setFlood(on)
	var bank = WorldLakes.data().get("bank")   # the lakes' bank rule is the new planets' (lakes.json bank.on is false until the re-recording)
	if bank is Dictionary:
		bank["on"] = on
	WorldStarts.data()["set"] = "new-planet" if on else ""
	WorldStarts._bakedLoaded = false
	WorldPlanet.forget()
	WorldField.forget()


## Tests only (GW1b): a setup that names no planet plays the hand-made arena, as it did before the default world moved to the round planet (data/biomes/world.json mode). For a check that tests the arena or a default world.
static func arena() -> void:
	WorldDefault.setForTest("arena", false)
