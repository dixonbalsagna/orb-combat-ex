extends SceneTree
## A start never leaves a fighter in a lake (sim/core/sim.gd _dryStart).
var fails: int = 0


func _ok(c: bool, what: String) -> void:
	print(("ok    " if c else "FAIL  ") + what)
	if not c:
		fails += 1


func _su(planet: int, size: String) -> Dictionary:
	var su: Dictionary = {"horde": false, "intro": false, "planet": planet, "touch": 3, "planetGen": 3, "planetSize": size}
	var st: Dictionary = WorldStarts.baked(su)
	if not st.is_empty():
		su["arena"] = st.arena   # no pick: the planet's own arena plays, and the setup holds none
	return su


## In one go (newMatch), or in pieces as the game does; `bar` turns false if the loading bar ran backwards.
var bar: bool = true


func _lay(su: Dictionary, plant: Array = [], stepped: bool = false) -> SimState:
	var S := SimState.new()
	SimCore.plantWet = plant.duplicate()
	if not stepped:
		SimCore.newMatch(S, 7, {"p1": false, "p2": false}, su)
		return S
	var j = SimCore.beginMatch(S, 7, {"p1": false, "p2": false}, su)
	var top: float = 0.0
	while not j.step():
		var p: float = j.progress()
		bar = bar and p >= top
		top = p
	return S


func _hash(S: SimState) -> String:
	return str(SimHash.collect(S, "gameplay"))


func _run(S: SimState) -> String:
	for i in range(120):
		SimCore.step(S)
	return _hash(S)


func _init() -> void:
	WorldStarts.data()["enabled"] = true
	_ok(str(WorldStarts.data().get("set", "")) == "new-planet", "the new planets are on")
	var hu: Dictionary = SimInputHub.new().setup()   # as sim_host's new_match makes it
	hu.merge({"horde": false, "planetSize": "medium", "intro": false}, true)   # no planet key: the first match on a PC gets its planet, and the ground's touch, from WorldDefault
	hu = WorldDefault.apply(hu, 7, true)
	var U := _lay(hu, [], true)
	_ok(int(hu.get("planet", 0)) == 7 and SimCore.startWet(U) <= 0.0 and U.startMoved > 0, "the hub's own setup for a one-on-one on planet 7 medium starts dry (%d along; arena asked: %s)" % [U.startMoved, hu.has("arena")])
	var su: Dictionary = _su(7, "medium")
	var asked: String = str(su)
	_ok(WorldStarts.after(su).size() >= 2, "planet 7 medium has other baked starts: %d" % WorldStarts.after(su).size())
	var A := _lay(su)
	_ok(SimCore.startWet(A) <= 0.0 and A.startMoved > 0, "planet 7 medium starts dry, %d along the order" % A.startMoved)
	var B := _lay(su, [], true)
	_ok(_hash(A) == _hash(B) and str(su) == asked, "stepped and in one go are one match; the asked setup is left alone")
	_ok(_run(A) == _run(_lay(su)), "a replay of a moved start is the same match")
	var P := _lay(su, [30.0, 0.0], true)
	_ok(P.startMoved == 1 and P.startWet == 0.0 and _hash(P) == _hash(_lay(su, [30.0, 0.0])), "a planted wet pick moves to the next, both ways")
	var W := _lay(su, [50.0, 40.0, 10.0, 20.0, 60.0, 70.0, 80.0, 90.0, 95.0], true)
	_ok(W.startMoved == 2 and W.startWet == 10.0, "all wet takes the shallowest, and says so: %.0f at %d" % [W.startWet, W.startMoved])
	var D := _su(7, "big")
	var H := _lay(D, [], true)
	_ok(H.startMoved == 0 and _hash(H) == _hash(_lay(D)), "a dry start is not moved, and is one match both ways")
	_ok(WorldStarts.after(D).size() >= 1, "big has starts to move to: %d" % WorldStarts.after(D).size())
	_ok(bar, "the loading bar never ran backwards")
	var ring: float = float(SimConst.NC) * SimConst.COL
	_ok(WorldWater.depthAt(H, -40.0) == WorldWater.depthAt(H, ring - 40.0), "the seam reads the same from both sides")
	print("START WET CORE: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)
