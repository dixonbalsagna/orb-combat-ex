extends "res://sim/world/tools/check_base.gd"
# A landmark barred by c09 (WorldSettle.noTarget: today the hill chapel; a school, hospital or place of worship if one is ever added), docs/world/landmark-spare.md:
# blasts (the meteor's, area damage, a shot's direct hit), splash, falls and the ground's paths spare it, and no planner or computer picks it (Legal RL-242, RL-519). A sent body: with walls solid
# (the meeting on) an unaimed one hits it like any other building, and its fall is told as any building's; with them not solid it passes it as air (RL-243). Both states are checked in one run.
#   godot --headless --path . --script res://sim/world/tools/landmark_spare_check.gd -- [--planet=7] [--touch=1]
var fails: int = 0


func ok(cond: bool, what: String) -> void:
	if cond:
		print("  ok   ", what)
	else:
		fails += 1
		print("  FAIL ", what)


func _match(planet: int, touch: int, meet: bool = false) -> SimState:
	WorldClimate.useGen(3)
	WorldPlanet.forget()
	var S := SimCore.createSim()
	SimCore.newMatch(S, 1, {}, {"intro": false, "horde": false, "planet": planet, "touch": touch, "planetGen": 3, "meet": meet})
	for i in range(30):
		SimCore.step(S)
	return S


## A cluster: the first standing building with at least three others within 600 units; returns [x, z, spared index, [others]] with one of its neighbours marked as the barred landmark.
func _setup(S: SimState, barred: int) -> Array:
	# a cluster on a block row (1 or 2): a blast reaches those; the scenery rows stand too far from the line for area damage. Neighbours within 500 first, then 900 (no two buildings stand in one another, so a row is sparser)
	for reach in [500.0, 900.0]:
		for i in range(mini(S.buildings.size(), S.bFirst if S.bFirst > 0 else S.buildings.size())):
			var a = S.buildings[i]
			if not a.alive or (int(a.row) != 1 and int(a.row) != 2):
				continue
			var ids: Array = []
			for j in WorldStructures.near(S, a.x, reach + 100.0):
				var b = S.buildings[j]
				if b.alive and int(j) != i and SimDetMath.hypot(SimWrap.sdx(a.x, b.x), float(b.z) - float(a.z)) <= reach:
					ids.append(int(j))
			if ids.size() >= 3:
				var spared: int = ids[0]
				S.buildings[spared].landmark = barred
				return [float(a.x), float(a.z), spared, ids.slice(1)]
	return []


func _init() -> void:
	var planet: int = 7
	var touch: int = 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--planet="):
			planet = int(a.substr(9))
		elif a.begins_with("--touch="):
			touch = int(a.substr(8))
	var barred: int = 0
	var lm: Array = WorldSettle.data().get("landmarks", [])
	for k in range(lm.size()):
		if WorldSettle.noTarget(k + 1):
			barred = k + 1
			break
	ok(barred > 0, "a landmark is barred in the data (noTarget %d)" % barred)
	# the meteor's blast
	var S := _match(planet, touch)
	var cl: Array = _setup(S, barred)
	ok(not cl.is_empty(), "a cluster of buildings to blast, one of them marked barred")
	var sp = S.buildings[cl[2]]
	var hp0: float = sp.hp
	DirArc._blast(S, cl[0], cl[1], 600.0, null, {"blastKeep": 0.2})
	var others_gone: int = 0
	for j in cl[3]:
		if not S.buildings[j].alive:
			others_gone += 1
	ok(sp.alive and sp.hp == hp0, "the meteor's blast leaves the barred landmark standing with its hp (%.0f of %.0f)" % [sp.hp, hp0])
	ok(others_gone >= 1, "and takes the others in reach (%d of %d fall)" % [others_gone, cl[3].size()])
	# area damage
	var S2 := _match(planet, touch)
	var cl2: Array = _setup(S2, barred)
	var sp2 = S2.buildings[cl2[2]]
	var hp2: float = sp2.hp
	var hp2o: Array = []
	for j in cl2[3]:
		hp2o.append(float(S2.buildings[j].hp))
	S2.fighters[0].z = cl2[1]   # the blast is made at the cluster's depth (a blast reaches by its distance in plan, from its own)
	WorldStructures.damageArea(S2, cl2[0], 100.0, 600.0, 1.0e6, S2.fighters[0])
	var gone2: int = 0
	for j in cl2[3]:
		if not S2.buildings[j].alive or S2.buildings[j].hp < float(hp2o[cl2[3].find(j)]):
			gone2 += 1
	ok(sp2.alive and sp2.hp == hp2, "area damage (a beam, a power-up) leaves it standing (%.0f of %.0f)" % [sp2.hp, hp2])
	ok(gone2 >= 1, "and hurts the others (%d of %d lose hp or fall)" % [gone2, cl2[3].size()])
	# a shot's direct hit (an energy blast on the building itself)
	for mark in [barred, 0]:
		var S8 := _match(planet, touch)
		var cl8: Array = _setup(S8, mark)
		var sp8 = S8.buildings[cl8[2]]
		var hp8: float = sp8.hp
		var fm8: int = sp8.fmask
		var out: Array = []
		for n in range(8):
			if sp8.alive:
				out.append(WorldBlast.shotBuilding(S8, 0, "charged", 1.0, sp8, sp8.x, WorldStructures.baseY(S8, sp8) + 40.0, sp8.z, 2000.0, 0.0, 1.0).outcome)
		if mark == barred:
			ok(sp8.alive and sp8.hp == hp8 and sp8.fmask == fm8, "a shot's direct hit on it, eight times over, leaves it standing (%.0f of %.0f, %s)" % [sp8.hp, hp8, out.slice(0, 2)])
		else:
			ok(not sp8.alive or sp8.hp < hp8 or sp8.fmask != fm8, "control: the same shots damage it when it is not barred")
	# the crater's block fall
	var S3 := _match(planet, touch)
	var cl3: Array = _setup(S3, barred)
	var sp3 = S3.buildings[cl3[2]]
	var hp3: float = sp3.hp
	# levelIn comes with crater-collapse (docs/world/pending/crater-collapse); until it lands, this part is skipped
	var ws: Script = load("res://sim/world/structures.gd")
	if ws.get_script_method_list().any(func(m): return m.name == "levelIn"):
		ws.call("levelIn", S3, cl3[0], cl3[1], 600.0, S3.fighters[0], 99, 0.2)
		ok(sp3.alive and sp3.hp == hp3, "the crater's block fall leaves it standing (%.0f of %.0f)" % [sp3.hp, hp3])
	# a brunt's splash
	var S4 := _match(planet, touch)
	var cl4: Array = _setup(S4, barred)
	var sp4 = S4.buildings[cl4[2]]
	var hp4: float = sp4.hp
	var hit_b = S4.buildings[cl4[3][0]]
	var f = S4.fighters[0]
	f.splashed.clear()
	WorldBrunt._splash(S4, f, hit_b, 1.0e6, f, 0.0, f.x, hit_b.x, 1.0, false)
	ok(sp4.alive and sp4.hp == hp4, "the splash of a brunt on its neighbours leaves it standing (%.0f of %.0f)" % [sp4.hp, hp4])
	# a body that meets it, and the meteor passing: walls not solid (the meeting off), it is air (RL-243); solid (on), an unaimed body hits it like any other building (RL-519)
	for meet in [false, true]:
		var walls: String = "walls solid" if meet else "walls not solid"
		var S6 := _match(planet, touch, meet)
		ok(S6.meetOn == meet, "%s: the match has the meeting %s" % [walls, "on" if meet else "off"])
		var cl6: Array = _setup(S6, barred)
		var sp6 = S6.buildings[cl6[2]]
		var hp6: float = sp6.hp
		var f6 = S6.fighters[0]
		f6.vx = 3000.0
		f6.vy = 100.0
		f6.launchT = 1.0
		var fx0: int = S6.out.fx.size()
		var vx0: float = f6.vx
		var vy0: float = f6.vy
		WorldBrunt.through(S6, f6, sp6, WorldStructures.baseY(S6, sp6) + 40.0, sp6.x, 1.0, 1.0)
		ok(sp6.alive and sp6.hp == hp6 and S6.out.fx.size() == fx0 and f6.vx == vx0 and f6.vy == vy0, "%s: the meteor, a staged move, passes it: its hp, the events and his velocity are as they were" % walls)
		# the flight itself: the same body flown through the same building, every other building down so that only it can be met
		for mark in [barred, 0]:
			var S7 := _match(planet, touch, meet)
			var cl7: Array = _setup(S7, mark)
			var bb = S7.buildings[cl7[2]]
			for i in range(S7.buildings.size()):
				if i != int(cl7[2]):
					S7.buildings[i].alive = false
			var hp7: float = bb.hp
			var g7: float = WorldStructures.baseY(S7, bb) + 0.5 * minf(bb.h, 300.0)
			var f7 = S7.fighters[0]
			f7.launchBy = S7.fighters[1]
			f7.launchT = 1.0
			f7.flightHits = 0
			f7.aimB = -1 if meet else int(cl7[2])   # solid: unaimed. Not solid: the old paths only meet an aimed one (a barred one is never aimed at by the planner; this is a chain or a test)
			f7.state = "launched"
			f7.z = bb.z
			f7.y = g7
			f7.vy = 0.0
			f7.vx = 2400.0
			f7.x = SimWrap.wrap(bb.x - bb.w * 0.5 - 200.0)
			var hits: int = 0
			var fx7: int = S7.out.fx.size()
			for t in range(30):
				var ox: float = f7.x
				var oy: float = f7.y
				f7.x = SimWrap.wrap(f7.x + f7.vx * SimConst.DT)
				if WorldBrunt.checkHit(S7, f7, ox, oy):
					hits += 1
			var struck: bool = hits >= 1 and (not bb.alive or bb.hp < hp7)
			if mark == 0:
				ok(struck, "%s, control: the flight through the building when it is not barred strikes it (%d hits)" % [walls, hits])
			elif meet:
				ok(struck, "%s: flown at a barred landmark unaimed, the body hits it like any building (%d hits, hp %.0f of %.0f, vx %.0f)" % [walls, hits, bb.hp, hp7, f7.vx])
				var extra: int = 0
				for e in S7.out.fx.slice(fx7):
					if e.type == "building_fall" and e.landmark == true:
						extra += 1
				WorldStructures.collapse(S7, bb, S7.fighters[1], "burst", bb.x, 0.0)
				var falls: int = 0
				for e in S7.out.fx.slice(fx7):
					if e.type == "building_fall":
						falls += 1
						if e.landmark == true:
							extra += 1
				ok(falls >= 1 and extra == 0, "%s: its fall is told as any building's, not a landmark's (%d falls, %d marked)" % [walls, falls, extra])
			else:
				ok(hits == 0 and S7.out.fx.size() == fx7 and bb.alive and bb.hp == hp7 and f7.vx == 2400.0, "%s: flown through a barred landmark the body is not struck and keeps its speed (%d hits, vx %.0f)" % [walls, hits, f7.vx])
		# the other two ways a sent body meets a wall follow the same rule: a knock-back's rush (DirWalls) and a juggled body (SimJuggle)
		for way_ in ["rush", "juggled"]:
			var S10: SimState
			if way_ == "rush":
				S10 = _match(planet, touch, meet)
			else:
				S10 = SimCore.createSim()
				SimCore.newMatch(S10, 1, {}, {"intro": false, "horde": true, "hordeFlight": true, "juggle": true, "planet": planet, "touch": touch, "planetGen": 3, "meet": meet})
			var cl10: Array = _setup(S10, barred)
			var b10 = S10.buildings[cl10[2]]
			for i in range(S10.buildings.size()):
				if i != int(cl10[2]):
					S10.buildings[i].alive = false
			var mid: float = WorldStructures.baseY(S10, b10) + 0.5 * minf(b10.h, 300.0)
			var f10 = S10.fighters[0] if way_ == "rush" else S10.fighters[2]
			if way_ == "juggled":
				f10.out = false
				f10.hd.kind = 1
				f10.state = "free"
			f10.x = SimWrap.wrap(b10.x - b10.w * 0.5 - 200.0)
			f10.y = mid
			f10.z = b10.z
			var met: bool = false
			if way_ == "rush":
				var r := SimState.Rush.new()
				r.px = SimWrap.wrap(b10.x + b10.w * 0.5 + 200.0)
				r.py = mid
				r.end = S10.T + 2.0 * SimConst.DT
				f10.rush = r
				met = DirWalls._meetSend(S10, f10)
			else:
				SimJuggle.send(S10, f10, 2400.0, 300.0)
				for t in range(40):
					SimJuggle.step(S10, f10, SimConst.DT)
				for e in S10.out.fx:
					met = met or e.type == "building_hit"   # (through, a dent or a stop: each is a meeting)
			var name_: String = "a knock-back's rush" if way_ == "rush" else "a juggled body"
			ok(met == meet, "%s: %s %s it" % [walls, name_, "meets" if meet else "passes"])
			SimCore.dispose(S10)
		# no planner or computer picks it, solid or not
		var S9 := _match(planet, touch, meet)
		var cl9: Array = _setup(S9, barred)
		var sp9 = S9.buildings[cl9[2]]
		var f9 = S9.fighters[0]
		var picked: int = 0
		var others: int = 0
		for off in [-2400.0, -1200.0, -600.0, 600.0, 1200.0, 2400.0]:
			f9.x = SimWrap.wrap(sp9.x + off)
			f9.z = sp9.z
			f9.y = WorldStructures.baseY(S9, sp9) + 60.0
			for bi in WorldBrunt.candidates(S9, f9, 0):
				if int(bi) == int(cl9[2]):
					picked += 1
				else:
					others += 1
		ok(picked == 0 and others >= 1, "%s: the aim list never offers it (%d picks of %d offers)" % [walls, picked, picked + others])
		ok(not WorldBrunt.roofTarget(sp9), "%s: nor is it a house a roof send may take" % walls)
	# control: the same blast on an unmarked cluster takes the building
	var S5 := _match(planet, touch)
	var cl5: Array = _setup(S5, 0)
	var u = S5.buildings[cl5[2]]
	DirArc._blast(S5, cl5[0], cl5[1], 600.0, null, {"blastKeep": 0.2})
	ok(not u.alive, "control: the same blast takes the building when it is not barred")
	print("LANDMARKSPARE: %d check(s) failed" % fails)
	end_check(0 if fails == 0 else 1)
