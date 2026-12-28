extends "res://sim/world/tools/check_base.gd"
# The shared ground finder (sim/world/tools/find_ground.gd): on planet 7 at medium, as the data has it, a long gentle run each way, a hill and open ground in a town are
# found and are what they say (read here again, not by the finder), and what isn't on the planet is refused with the nearest miss. It prints where each was found.
#   godot --headless --path . --script res://sim/world/tools/find_ground_check.gd
var fails: int = 0


func ok(cond: bool, what: String) -> void:
	if cond:
		print("  ok   ", what)
	else:
		fails += 1
		print("  FAIL ", what)


func _init() -> void:
	var F = load("res://sim/world/tools/find_ground.gd")
	var setup := {"intro": false, "horde": false, "planet": 7, "touch": 3, "planetGen": 3, "planetSize": "medium"}
	WorldClimate.useGen(3)
	WorldPlanet.forget()
	var S := SimCore.createSim()
	SimCore.newMatch(S, 7, {}, setup.duplicate(true))
	for from in [[23200.0, 1.0], [26400.0, -1.0]]:
		var at: Dictionary = F.run(S, from[0], from[1])
		ok(at.ok, at.why)
		if not at.ok:
			continue
		var wet: int = 0
		var steep: float = 0.0
		var was: float = WorldTerrain.groundY(S, at.x)
		for i in range(1, 61):
			var x: float = SimWrap.wrap(at.x + at.d * 75.0 * float(i))
			wet += 1 if WorldTerrain.seaAt(S, x) else 0
			var y: float = WorldTerrain.groundY(S, x)
			steep = maxf(steep, absf(y - was) / 75.0)
			was = y
		ok(wet == 0 and steep <= 0.25, "  read again: 60 bh dry, the steepest step %.2f" % steep)
		var under: int = 0
		for b in S.buildings:
			if b.alive and absf(float(b.z)) - 0.5 * float(b.d) <= 60.0:
				var on: float = SimWrap.sdx(at.x, b.x) * at.d
				if on > 0.0 and on < 4500.0:
					under += 1
		ok(under == 0, "  and no building on the line along it (%d)" % under)
	var h: Dictionary = F.hill(S, 23200.0, 600.0)
	ok(h.ok, h.why)
	if h.ok:
		var top: float = WorldTerrain.groundY(S, h.x)
		var left: float = top
		var right: float = top
		for i in range(1, 41):
			left = minf(left, WorldTerrain.groundY(S, SimWrap.wrap(h.x - 75.0 * float(i))))
			right = minf(right, WorldTerrain.groundY(S, SimWrap.wrap(h.x + 75.0 * float(i))))
		ok(top - left >= 600.0 and top - right >= 600.0, "  read again: it falls %.0f to the left and %.0f to the right" % [top - left, top - right])
	var t: Dictionary = F.town(S, 23200.0)
	ok(t.ok, t.why)
	if t.ok:
		var near: int = 0
		var on: int = 0
		for b in S.buildings:
			var d: float = absf(SimWrap.sdx(t.x, b.x))
			near += 1 if b.alive and d <= 2250.0 else 0
			on += 1 if b.alive and absf(float(b.z)) - 0.5 * float(b.d) <= 60.0 and d <= 0.5 * float(b.w) + 225.0 else 0
		ok(near >= 8 and on == 0, "  read again: %d buildings about it, %d on the line there" % [near, on])
	var so: Dictionary = {}
	var soiled: bool = false
	for planet in [7, 4, 5, 9]:   # not every planet has open soil: the pool's first that has, and each before it says it has none
		var P: SimState = S
		if planet != 7:
			var on: Dictionary = setup.duplicate(true)
			on["planet"] = planet
			WorldPlanet.forget()
			P = SimCore.createSim()
			SimCore.newMatch(P, 7, {}, on)
		so = F.soil(P, 0.0)   # as finish_check asks it
		if so.ok:
			soiled = true
			ok(true, "planet %d: %s" % [planet, so.why])
			var lo: float = INF
			var hi: float = -INF
			for i in range(-20, 21):
				var g: float = WorldTerrain.groundY(P, SimWrap.wrap(so.x + 75.0 * float(i)))
				lo = minf(lo, g)
				hi = maxf(hi, g)
			var by: int = 0
			for b in P.buildings:
				by += 1 if b.alive and WorldStructures.inBand(P, b.z, b.d, b.w) and absf(SimWrap.sdx(so.x, b.x)) <= 30.0 * SimConst.WS * 9.375 else 0   # (in the fight's band of depth: the others nothing can touch)
			ok(absf(hi - lo - so.span) < 1.0 and by == 0, "  read again: %.0f from lowest to highest (as said), %d buildings within 30 bh" % [hi - lo, by])
			break
		ok(String(so.why).begins_with("no open soil on this planet"), "planet %d, refused: %s" % [planet, so.why])
		if planet != 7:
			SimCore.dispose(P)
	ok(soiled, "a planet of the pool has open soil")
	var no4: Dictionary = F.soil(S, 0.0, SimConst.W)
	ok(not no4.ok, "refused: " + no4.why)
	# what isn't there is refused, and says what came nearest
	var no1: Dictionary = F.run(S, 23200.0, 1.0, 4500.0, 0.0001)
	ok(not no1.ok and no1.why.contains("longest"), "refused: " + no1.why)
	var no2: Dictionary = F.hill(S, 23200.0, 100000.0)
	ok(not no2.ok and no2.why.contains("highest"), "refused: " + no2.why)
	var no3: Dictionary = F.town(S, 23200.0, 225.0, 2250.0, 100000)
	ok(not no3.ok, "refused: " + no3.why)
	# and a fits call holds a place to it: the sea is no run
	var sea_x: float = -1.0
	for i in range(int(SimConst.W / 600.0)):
		if WorldTerrain.seaAt(S, 600.0 * float(i)):
			sea_x = 600.0 * float(i)
			break
	ok(sea_x >= 0.0 and F.runFits(S, sea_x, 1.0).begins_with("sea"), "a place in the sea is refused as a run (%s)" % F.runFits(S, sea_x, 1.0))
	SimCore.dispose(S)
	var turn: Dictionary = F.turningFight(setup, [2, 3, 12345, 1, 5, 7])
	ok(turn.ok, turn.why)
	var still: Dictionary = F.turningFight(setup, [2], 60, 90.0)
	ok(not still.ok, "refused: " + still.why)
	print("FINDGROUND: %d check(s) failed" % fails)
	end_check(0 if fails == 0 else 1)
