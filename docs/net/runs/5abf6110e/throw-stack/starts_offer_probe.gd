extends SceneTree
## Two PCs whose baked-start files differ (Netcode, 2026-12-22): does the joining PC refuse the host's match, or play the same one? On the game's real
## main scene, headless: main.lan_match composes the host's {seed, setup} with the host's file in place; main.lan_start, the joining PC's way in, then
## starts that setup with the joiner's file in place and no memo of the host's ring. "Same" is the whole state's hash at the start and after 180 ticks,
## against the host's own start of it. No link, no socket, no address look-up: neither call touches the network.

const TICKS: int = 180
var main: Node
var fails: int = 0


func _init() -> void:
	_run.call_deferred()


func ok(c: bool, what: String) -> void:
	if not c:
		fails += 1
	print("%s  %s" % ["  ok" if c else "FAIL", what])


func _file(d: Dictionary, on: bool) -> void:
	WorldStarts._baked = d
	WorldStarts._bakedLoaded = true
	WorldStarts.data()["enabled"] = on


## What the joining or hosting PC plays when started from this setup: [hash at the start, hash after TICKS, the arena].
func _start(seed: int, setup: Dictionary, slot: int) -> Array:
	WorldPlanet._slices.clear()   # the two are two PCs: neither has the other's ring read
	main.lan_start(seed, NetLan.AI.duplicate(), setup.duplicate(true), slot)
	var guard: int = 0
	while main.host.loading() and guard < 100000:
		main.frame(SimConst.DT)
		guard += 1
	var S: SimState = main.host.S
	var h0: String = str(SimHash.stateHash(S).gameplay)
	for t in range(TICKS):
		SimCore.step(S, [SimIntent.new(), SimIntent.new()])
		S.out.fx.clear()
		S.out.feed.clear()
	return [h0, str(SimHash.stateHash(S).gameplay), str(setup.get("arena", "none")), S.arenaCols]


func _run() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(1280, 720)
	root.add_child(vp)
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	vp.add_child(main)
	await process_frame
	var real: Dictionary = WorldStarts.bakedData().duplicate(true)
	var have: Array = real.get("starts", []).filter(func(e): return e.has("arena"))
	ok(have.size() >= 2, "the baked file has %d planets with a start" % have.size())
	if have.size() < 2:
		print("STARTS OFFER: %d check(s) failed" % fails)
		quit(1)
		return
	var planet: int = int(have[0].planet)
	var cfg: Dictionary = {"planet": planet, "planetGen": int(real.gen), "touch": 3, "p1_fighter": "PROTAGONIST", "p2_fighter": "RIVAL", "intros": false}

	var other: Dictionary = real.duplicate(true)   # the same planet with another planet's arena: a file baked differently
	var none: Dictionary = real.duplicate(true)    # no start for this planet
	var stale: Dictionary = real.duplicate(true)   # baked on other ground data
	stale["ground"] = "stale"
	for e in other.starts:
		if int(e.planet) == planet:
			e["arena"] = (have[1].arena as Dictionary).duplicate(true)
	none["starts"] = none.starts.filter(func(e): return int(e.planet) != planet)

	var cases: Array = [
		{"what": "the joiner's file gives this planet another arena", "host": real, "join": other, "joinOn": true},
		{"what": "the joiner's file has no start for this planet", "host": real, "join": none, "joinOn": true},
		{"what": "the joiner's starts are off", "host": real, "join": real, "joinOn": false},
		{"what": "the host's file is stale and the joiner's is good", "host": stale, "join": real, "joinOn": true},
	]
	for c in cases:
		_file(c.host, true)
		var m: Dictionary = main.lan_match(cfg)
		var seed: int = int(m.seed)
		var setup: Dictionary = (m.setup as Dictionary).duplicate(true)
		var key: String = SimReplay.dataHash(setup)
		var atHost: Array = _start(seed, setup, 0)
		_file(c.join, bool(c.joinOn))
		var own: Dictionary = WorldStarts.baked({"planet": planet, "planetGen": int(real.gen), "touch": 3})   # what the joiner's own file would have put in
		main.host.prefetch(main.planet_part(cfg))   # its menu has made its own planet ahead, on its own arena
		for i in range(2000):
			main.host.prefetch_step()
		var keyJoin: String = SimReplay.dataHash(setup)
		var atJoin: Array = _start(seed, setup, 1)
		var mine: String = str(own.get("arena", "none"))
		ok((atHost[2] == "none") == (c.host == stale) and mine != atHost[2], "%s: the host's offer carries %s, the joiner's own file says %s" % [c.what, "an arena" if atHost[2] != "none" else "no arena", "another" if mine != "none" else "none"])
		ok(key == keyJoin, "%s: the data hash in the hello is the same on both, so it is not refused (%s)" % [c.what, key.left(12)])
		ok(atHost[0] == atJoin[0] and atHost[1] == atJoin[1], "%s: the joiner plays the host's match, the same at the start and after %d ticks (%s, %d columns)" % [c.what, TICKS, str(atJoin[1]).left(12), atJoin[3]])

	# the control: had the joiner started its own composition instead of the host's, this check must see it
	_file(real, true)
	var mh: Dictionary = main.lan_match(cfg)
	_file(other, true)
	var mj: Dictionary = main.lan_match(cfg)
	var sj: Dictionary = (mj.setup as Dictionary).duplicate(true)
	var a: Array = _start(int(mh.seed), mh.setup, 0)
	var b: Array = _start(int(mh.seed), sj, 1)
	ok(a[1] != b[1], "control: a joiner that started its own file's arena would play another match (%s and %s)" % [str(a[1]).left(12), str(b[1]).left(12)])
	print("STARTS OFFER: %d check(s) failed" % fails)
	quit(0 if fails == 0 else 1)
