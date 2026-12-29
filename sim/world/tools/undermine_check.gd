extends "res://sim/world/tools/check_base.gd"
# A small house whose ground is dug away breaks with it (stages.json undermine; WorldStructures.undermined): on the dig's tick, with its people out, and
# its heap down in the hole; a tower and a landmark in the same hole keep their own rules; a shallow hole leaves it standing and small holes add up; a
# rollback stands it up again. The control: with the switch off the same dig leaves it standing over the hole.
# Played on the new planets: big, craters that only cut, heaps as records. In the game a dig's record lies on the line (depth 0); the digs here are set at the house's own depth, to reach under it.
#   godot --headless --path . --script res://sim/world/tools/undermine_check.gd -- [--planet=3] [--touch=3]
var fails: int = 0
var planet: int = 3
var touch: int = 3
var _bz: float = 0.0


func ok(cond: bool, what: String) -> void:
	if cond:
		print("  ok   ", what)
	else:
		fails += 1
		print("  FAIL ", what)


# The new planets as they play (the trial rows crater_cut_only and planet_change, with heap records), for this process; put back by _restore.
var _had: Array = []


func _newPlanets() -> void:
	_had = [WorldCraters.globeCutOnly(), WorldCraters.globeHeapRecords(), WorldCraters.globeFlattenHeld(), WorldDeep.on(), WorldRanges.isOn(), WorldFill.floodOn(), String(WorldStarts.data().get("set", ""))]
	WorldPin.newPlanet()
	WorldCraters.setHeapRecords(true)


func _restore() -> void:
	WorldCraters.setCutOnly(_had[0])
	WorldCraters.setHeapRecords(_had[1])
	WorldCraters.setFlattenHeld(_had[2])
	WorldDeep.setOn(_had[3])
	WorldRanges.setOn(_had[4])
	WorldFill.setFlood(_had[5])
	WorldStarts.data()["set"] = _had[6]
	WorldStarts._bakedLoaded = false
	WorldPlanet.forget()
	WorldField.forget()


# A fresh match and a lived-in small house on a block row, the nearest to the first fighter.
func _match(horde: bool = false) -> Array:
	WorldClimate.useGen(3)
	var S := SimCore.createSim()
	var setup: Dictionary = {"intro": false, "horde": horde, "juggle": false, "planet": planet, "touch": touch, "planetGen": 3, "planetSize": "big"}
	SimCore.newMatch(S, 1, {"p1": false, "p2": false} if horde else {}, setup)
	for i in range(10):
		SimCore.step(S)
	var best: int = -1
	var near: float = INF
	for i in range(S.buildings.size()):
		var b = S.buildings[i]
		var d: float = absf(SimWrap.sdx(S.fighters[0].x, b.x))
		if b.alive and b.popAlive > 0.0 and b.kind == "house" and b.landmark == 0 and WorldBrunt.isHouse(b) and int(b.row) == 1 and d < near:
			near = d
			best = i
	if best < 0:
		ok(false, "no lived-in small house on this planet: nothing tested")
	return [S, best]


func _at(S2: SimState, x: float, _z: float) -> Array:
	SimField.placeAt(S2, x, _bz)
	return [SimField.ox, SimField.oy, SimField.oz]


func _blow(S: SimState, x: float, tier: int) -> void:
	WorldCrater.pointHook = Callable(self, "_at")
	WorldCrater.dig(S, SimWrap.wrap(x), WorldCrater.explodeEnergy(tier), S.fighters[0], "beam", 0.0, 1.0, true, _bz)
	WorldCrater.pointHook = Callable()


# A wide bowl of `depth` under the house, put in the store by hand.
func _bowl(S: SimState, b, depth: float) -> void:
	SimField.placeAt(S, b.x, b.z)
	WorldStore.add(S, SimField.ox, SimField.oy, SimField.oz, 900.0, depth, 0.0, 1.0, 1, -1, S.T, 0)


# A felled pack body's landing beside a house, sent by the game's launch at tier 1 or 2 and stepped by the game, so the contact step itself keeps the house. The house already sits over 65 of hole.
# The pack landing rule is on for the row, so the landing's area damage spares buildings and only the hole could bring it down.
func _pack() -> void:
	var had: bool = WorldBrunt.packLandOn()
	WorldBrunt.setPackLand(true)
	var m: Array = _match(true)
	var S: SimState = m[0]
	if int(m[1]) >= 0:
		var bi: int = m[1]
		var b = S.buildings[bi]
		_bz = float(b.z)
		var A = S.fighters[0]
		var M = S.fighters[2]
		A.tier = 2.0
		_bowl(S, b, 65.0)
		ok(b.alive and M.hd != null and M.hd.kind != 0 and WorldStructures.holeDrop(S, bi, b) <= 75.0, "a pack body, and a house standing over a shallow hole (%.0f)" % WorldStructures.holeDrop(S, bi, b))
		M.out = false
		M.hd.phase = 6
		M.x = SimWrap.wrap(b.x + 0.5 * b.w + 90.0)
		M.z = b.z
		M.y = WorldTerrain.groundY(S, M.x, M.z) + 600.0
		A.x = SimWrap.wrap(M.x - 150.0)
		A.y = M.y
		A.z = b.z
		A.face = 1.0
		ok(WorldBrunt.sendTier(S, A) <= 2, "sent at tier %d" % WorldBrunt.sendTier(S, A))
		DirLaunch.doLaunch(S, A, M, {"name": "DRIVE DOWN", "ux": 0.02, "uy": -1.0}, SimPower.sendForce(S, A, 1800.0, "koFallback"), false)
		var dug: int = 0
		WorldCrater.pointHook = Callable(self, "_at")
		for t in range(240):
			S.out.fx.clear()
			SimCore.step(S, [null, null, null, null, null])
			for e in S.out.fx:
				if String(e.type) == "crater" and String(e.cause) == "impact" and absf(SimWrap.sdx(b.x, e.x)) < 900.0:
					dug += 1
			if M.state != "launched" and t > 5:
				break
		WorldCrater.pointHook = Callable()
		var drop: float = WorldStructures.holeDrop(S, bi, b)
		ok(dug > 0 and drop > 75.0, "its landing beside the house digs past the line (%d craters, %.0f; else nothing was tested)" % [dug, drop])
		ok(b.alive, "and the house stands: a felled pack body's landing breaks none by its hole")
		WorldStructures.undermined(S, b.x, 900.0, A)
		ok(not b.alive, "the same ground, with no pack body's landing, brings it down")
	WorldBrunt.setPackLand(had)


# The beam's level limit (capLeft 0: used up) holds no small house in the mouth of this tick's hole, and does hold it once the hole is an older one.
func _limit() -> void:
	for old in [false, true]:
		var m: Array = _match()
		var S: SimState = m[0]
		if int(m[1]) < 0:
			return
		var bi: int = m[1]
		var b = S.buildings[bi]
		_bz = float(b.z)
		var A = S.fighters[0]
		WorldCrater.pointHook = Callable(self, "_at")
		WorldCrater.scorch(S, b.x, 4.0, "", A, _bz, [0.05, 1.0])
		WorldCrater.pointHook = Callable()
		ok(b.alive and WorldStructures.holeDrop(S, bi, b) <= 75.0, "a shallow groove under it leaves it standing")
		if old:
			SimCore.step(S)
		A.z = b.z
		var y: float = WorldStructures.baseY(S, b) + 10.0
		var n: int = WorldStructures.damageArea(S, b.x, y, 600.0, 1.0e7, A, false, 0.0, 0, 0.25, 1.0, "none")
		if old:
			ok(b.alive and b.hp >= 0.25 * b.maxhp - 0.001, "control, the hole a tick old: the used-up limit holds it (%.2f of its hp)" % (b.hp / b.maxhp))
		else:
			ok(b.hp <= WorldStructures.leaveFrac() * b.maxhp * 1.001 and n == 0, "in the beam's own hole the limit does not hold it (%.2f of its hp)" % (b.hp / b.maxhp))
			n = WorldStructures.damageArea(S, b.x, y, 600.0, 1.0e7, A, false, 0.0, 0, 0.25, 1.0, "none")
			ok(not b.alive and n == 0, "and the next blast takes it without counting it")


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--planet="):
			planet = int(a.substr(9))
		elif a.begins_with("--touch="):
			touch = int(a.substr(8))
	_newPlanets()
	# a deep hole under it
	WorldStructures.setUndermine(true)
	var m: Array = _match()
	var S: SimState = m[0]
	ok(int(m[1]) >= 0 and S.frame != null, "a small house on a big planet with its line")
	if int(m[1]) < 0 or S.frame == null:
		_finish()
		return
	var bi: int = m[1]
	var b = S.buildings[bi]
	_bz = float(b.z)
	var base0: float = WorldStructures.baseY(S, b)
	var tick0: int = S.tick
	var lived: float = b.popAlive
	var dead0: float = S.world.casualties
	_blow(S, b.x, 3)
	ok(WorldStructures.holeDrop(S, bi, b) > 75.0, "the blow digs out its ground (%.0f)" % WorldStructures.holeDrop(S, bi, b))
	ok(not b.alive and S.tick == tick0, "it is down on the tick of the dig")
	ok(lived > 0.0 and b.popAlive == 0.0, "the %d in it are out" % int(lived))
	ok(S.world.casualties == dead0, "nobody is counted hurt (RL-183, RL-186)")
	var fall = null
	for e in S.out.fx:
		if e.type == "building_fall" and int(e.b) == b.idx:
			fall = e
	ok(fall != null and float(fall.delay) == 0.0, "its fall is told with no wait")
	ok(WorldStructures.baseY(S, b) < base0 - 40.0, "what is left of it lies down in the hole (%.0f under)" % (base0 - WorldStructures.baseY(S, b)))
	var left: int = 0
	var others: int = 0
	for i in range(S.buildings.size()):
		var o = S.buildings[i]
		if i != bi and o.kind == "house" and o.landmark == 0 and WorldBrunt.isHouse(o) and absf(SimWrap.sdx(b.x, o.x)) < 900.0 and WorldStructures.holeDrop(S, i, o) > 75.0:
			others += 1
			if o.alive:
				left += 1
	ok(others > 0 and left == 0, "no other small house is left standing over more than a body height of hole (%d of %d; 0 of 0 means nothing was tested)" % [left, others])
	# what is not a small house keeps its own rules
	var m2: Array = _match()
	var S2: SimState = m2[0]
	var h = S2.buildings[int(m2[1])]
	h.landmark = 4   # a named building
	_bz = float(h.z)
	_blow(S2, h.x, 3)
	ok(h.alive and WorldStructures.holeDrop(S2, int(m2[1]), h) > 75.0, "a named building over the same hole is left to its own rules")
	var m7: Array = _match()
	var S7: SimState = m7[0]
	var ti: int = -1
	var near: float = INF
	for i in range(S7.buildings.size()):
		var o = S7.buildings[i]
		var d: float = absf(SimWrap.sdx(S7.fighters[0].x, o.x)) + absf(o.z)
		if o.alive and o.kind == "tower" and o.landmark == 0 and d < near:
			near = d
			ti = i
	if ti < 0:
		ok(false, "no tower on this planet: the tower rule is not tested")
	else:
		var tw = S7.buildings[ti]
		_bz = float(tw.z)
		_blow(S7, tw.x, 3)
		var td: float = WorldStructures.holeDrop(S7, ti, tw)
		ok(td > 75.0, "the blow digs out the ground under a tower (%.0f; under 75 means nothing was tested)" % td)
		ok(tw.alive, "and the tower does not fall by the hole")
	# a shallow hole, and a second on top of it
	var m3: Array = _match()
	var S3: SimState = m3[0]
	var s3 = S3.buildings[int(m3[1])]
	_bowl(S3, s3, 40.0)
	WorldStructures.undermined(S3, s3.x, 900.0, S3.fighters[0])
	ok(s3.alive and WorldStructures.holeDrop(S3, int(m3[1]), s3) > 0.0, "under a body height of drop it stands (%.0f)" % WorldStructures.holeDrop(S3, int(m3[1]), s3))
	_bowl(S3, s3, 60.0)
	WorldStructures.undermined(S3, s3.x, 900.0, S3.fighters[0])
	ok(not s3.alive, "two small holes add up to one that brings it down (%.0f)" % WorldStructures.holeDrop(S3, int(m3[1]), s3))
	_pack()
	_limit()
	# a rollback over the fall
	var m4: Array = _match()
	var S4: SimState = m4[0]
	var r = S4.buildings[int(m4[1])]
	_bz = float(r.z)
	var snap: NetSnapshot = NetSnapshot.take(S4)
	var hp0: float = r.hp
	var h0: String = str(SimHash.stateHash(S4).gameplay)
	_blow(S4, r.x, 3)
	ok(not r.alive, "the house is down before the rollback")
	NetSnapshot.restore(S4, snap)
	r = S4.buildings[int(m4[1])]
	ok(r.alive and r.hp == hp0, "a rollback stands it up again with its hp")
	ok(str(SimHash.stateHash(S4).gameplay) == h0, "and the state's hash is what it was")
	_blow(S4, r.x, 3)
	ok(not r.alive, "the same blow brings it down again")
	# a trench under it
	var m5: Array = _match()
	var S5: SimState = m5[0]
	var t = S5.buildings[int(m5[1])]
	_bz = float(t.z)
	WorldCrater.pointHook = Callable(self, "_at")
	WorldCrater.carveSegment(S5, SimWrap.wrap(t.x - 900.0), SimWrap.wrap(t.x + 900.0), 300.0, false, 0.0, _bz)
	WorldCrater.pointHook = Callable()
	ok(not t.alive, "a trench through its ground brings it down")
	# the control: the switch off
	WorldStructures.setUndermine(false)
	var m6: Array = _match()
	var S6: SimState = m6[0]
	var c = S6.buildings[int(m6[1])]
	_bz = float(c.z)
	_blow(S6, c.x, 3)
	ok(c.alive and WorldStructures.holeDrop(S6, int(m6[1]), c) > 75.0, "switch off: the same blow leaves it standing over the hole")
	_finish()


func _finish() -> void:
	_restore()
	print("undermine_check: %s" % ("ok" if fails == 0 else "%d check(s) failed" % fails))
	end_check(1 if fails > 0 else 0)
