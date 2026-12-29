extends "res://sim/world/tools/check_base.gd"
## No crater on the line for a fall that ends inside a house (World, 29 December; contact.json houseFallNoCrater). A downward send with the roof send's two marks
## put on the flight by hand (not a throw through a real roof): with the switch on it digs nothing and buries nobody, and he is not left flying or held; with it off
## the same fall digs (the control). A fall without the marks digs the same with the switch either way.
##   godot --headless --path . --script res://sim/world/tools/house_fall_check.gd

const FIELD: Dictionary = {"intro": false, "horde": false, "planet": 7, "touch": 1, "planetGen": 3}
var fails: int = 0


func ok(c: bool, what: String) -> void:
	print(("  ok    " if c else "  FAIL  ") + what)
	if not c:
		fails += 1


func _fall(on: bool, marks: bool, off_: float) -> Dictionary:
	WorldContact.data()["houseFallNoCrater"] = on
	WorldClimate.useGen(3)
	WorldPlanet.forget()
	var S := SimCore.createSim()
	SimCore.newMatch(S, 77, {"p1": false, "p2": false}, FIELD)
	for t in range(5):
		SimCore.step(S)
	var a = S.fighters[0]
	var tg = S.fighters[1]
	var x: float = SimWrap.wrap(a.x + off_)
	a.x = SimWrap.wrap(x - 110.0)
	a.y = WorldTerrain.groundY(S, a.x) + 10.0
	a.tier = 3.0
	tg.x = SimWrap.wrap(x)
	tg.y = WorldTerrain.groundY(S, tg.x) + 300.0
	tg.tier = 3.0
	for f in [a, tg]:
		f.vx = 0.0
		f.vy = 0.0
	var n0: int = S.out.fx.size()
	var col: int = int(x / SimConst.COL)
	var at: String = "x %.0f, base %.0f, ground %.0f, may bury (little water) %s" % [x, WorldTerrain.baseAt(S, col), WorldTerrain.groundY(S, x), str(WorldWater.burialOK(S, x))]
	DirLaunch.doLaunch(S, a, tg, {"ux": 0.0, "uy": -1.0, "name": "SLAM DOWN"}, 4000.0, false)
	if marks:
		tg.splashed.append(WorldBrunt.MARK_ROOF)
		tg.splashed.append(WorldBrunt.MARK_HOUSE)
	var embed: float = 0.0
	for t in range(240):
		SimCore.step(S)
		embed = maxf(embed, float(tg.embedT))
	var craters: int = 0
	var said: Array = []
	for i in range(n0, S.out.fx.size()):
		var e = S.out.fx[i]
		if e.type == "crater":
			craters += 1
			said.append("crater: energy %.2f, r %.0f, depth %.0f" % [e.energy, e.r, e.depth])
		elif e.type == "crater_refused":
			said.append("dig REFUSED (%s): energy %.2f, r %.0f, depth already there %.0f" % [str(e.cause), e.energy, e.r, e.depth])
		elif e.type == "land" or e.type == "bounce":
			said.append("%s %s on %s: normal speed %.0f, dig energy at it %.2f" % [e.type, str(e.kind), str(e.surface), e.vn, WorldCrater.impactEnergy(e.vn, tg.tier, S)])
		elif e.type == "splash":
			said.append("splash")
	var got := {"craters": craters, "embed": embed, "state": str(tg.state), "over": tg.y - WorldTerrain.groundY(S, tg.x), "hash": str(SimHash.stateHash(S).gameplay), "said": "%s; %s" % [at, "; ".join(said) if not said.is_empty() else "no contact, no dig asked"]}
	SimCore.dispose(S)
	return got


func _init() -> void:
	WorldPin.newPlanet()   # the planet the game will have, whatever rows the job switched
	var h0: String = WorldContact.dataHash()
	WorldContact.data()["houseFallNoCrater"] = true
	var h1: String = WorldContact.dataHash()
	WorldContact.data().erase("houseFallNoCrater")
	ok(h1 != h0 and WorldContact.dataHash() == h0, "the switch on is in a replay's data hash, and off it is as if the key were not there")
	# the stage: the first spot along the line where the open fall, switch off, digs (each try printed)
	var spot: float = 0.0
	for k in range(16):
		var off_: float = 900.0 + 1700.0 * float(k)
		var tried: Dictionary = _fall(false, false, off_)
		print("  stage %d: %d crater(s). %s" % [k, tried.craters, tried.said])
		if tried.craters >= 1:
			spot = off_
			break
	ok(spot > 0.0, "the stage: a spot where the open fall digs was found (without one the rows below prove nothing)")
	if spot > 0.0:
		var inside: Dictionary = _fall(true, true, spot)
		var off: Dictionary = _fall(false, true, spot)
		print("  marked, switch off: ", off.said, "\n  marked, switch on: ", inside.said)
		ok(off.craters >= 1, "control: with the switch off the same fall digs on the line (%d crater(s), buried for %.0f ticks)" % [off.craters, off.embed])
		if off.craters >= 1:
			ok(inside.craters == 0 and inside.embed == 0.0, "switch on, the fall ends in a house: no crater and no burial (%d, %.0f)" % [inside.craters, inside.embed])
			ok(inside.state != "launched" and inside.over < 75.0, "... and he is down on the ground, not stuck: state %s, %.0f over the line\u0027s ground" % [inside.state, inside.over])
		var open: Dictionary = _fall(true, false, spot)
		var was: Dictionary = _fall(false, false, spot)
		ok(open.craters >= 1 and open.hash == was.hash, "a fall in the open digs the same with the switch on or off (%d crater(s))" % open.craters)
	WorldContact.data()["houseFallNoCrater"] = false
	print("HOUSEFALL: %d check(s) failed" % fails)
	end_check(1 if fails > 0 else 0)
