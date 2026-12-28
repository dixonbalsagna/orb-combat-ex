extends RefCounted
## Tests only: what World's generation 3 rows share (docs/world/generation-3-checks.md). Load it at run time (load(), it has no class_name).
## They play the planets the game is to get: generation 3 with the planet change on (WorldPin.newPlanet, the trial rows crater_cut_only and planet_change, in memory),
## at the first fight's baked start where the file has one (the starts switched on in memory too). begin() switches that on and returns what was there;
## finish(was) puts it back and forgets the planets made, so a check's other rows play what they played before.


static func begin() -> Dictionary:
	var was: Dictionary = {
		"cut": WorldCraters.globeCutOnly(), "held": WorldCraters.globeFlattenHeld(), "deep": WorldDeep.on(), "ranges": WorldRanges.isOn(), "flood": WorldFill.floodOn(),
		"startSet": WorldStarts.data().get("set", ""), "starts": WorldStarts.data().get("enabled", false), "planetNC": SimConst.PLANET_NC, "nc": SimConst.NC}
	WorldPin.newPlanet()
	WorldStarts.data()["enabled"] = true
	return was


static func finish(was: Dictionary) -> void:
	WorldCraters.setCutOnly(was.cut)
	WorldCraters.setFlattenHeld(was.held)
	WorldDeep.setOn(was.deep)
	WorldRanges.setOn(was.ranges)
	WorldFill.setFlood(was.flood)
	WorldStarts.data()["set"] = was.startSet
	WorldStarts.data()["enabled"] = was.starts
	WorldStarts._bakedLoaded = false
	WorldPlanet.forget()
	WorldField.forget()
	WorldBiomes.planetCols = PackedByteArray()
	WorldBiomes.fineCols = PackedByteArray()
	SimConst.setPlanet(int(was.planetNC))
	SimConst.setArena(int(was.nc))
	WorldClimate.useGen(0)


## A match's setup on `planet` at `size`: the whole ring of the baked start, as the trial build starts a match; the touch-down where the file has none, and that is said.
static func setup(planet: int, size: String) -> Dictionary:
	var su: Dictionary = {"planet": planet, "touch": 3, "planetGen": 3, "planetSize": size, "intro": false, "horde": false}
	var st: Dictionary = WorldStarts.baked(su)
	if st.is_empty():
		print("      planet %d, %s: no baked start (none in the file, or it is stale): the match is at the touch-down" % [planet, size])
	else:
		su["arena"] = st.arena
	return su


## What the sim has, for the log.
static func played(S: SimState) -> String:
	return "the sim plays generation %d, %d columns, %s, %d buildings" % [S.planetGen, S.planetNC, "a field world" if S.frame != null else "NOT a field world", S.buildings.size()]
