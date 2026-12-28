extends "res://sim/world/tools/check_base.gd"
# (with the rise: a body under his floor rises at most wade.below / riseTicks a tick, rulings 2026-10-30 row 9)
# The floor of a lake or the sea as a fighter meets it (docs/world/lake-floor.md; the grant lines in sim/core/fighter.gd): a free fighter holds the stick toward a lake, and down, and swims in; with the floor off he sinks to the bed.
#   godot --headless --path . --script res://sim/world/tools/floor_walk_probe.gd
var fails: int = 0


func ok(c: bool, w: String) -> void:
	print("  %s  %s" % ["ok  " if c else "FAIL", w])
	if not c:
		fails += 1


func gen2_match(sd: int, touch: int) -> SimState:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 1, {"p1": false, "p2": false}, {"planet": sd, "touch": touch, "arena": {"cols": 2400}, "planetGen": 2, "intro": false, "horde": false})   # a duel (Orb's data deals Pile-On by default)
	return S


## The ring and the lake: the widest lake of a ring that holds one at least 100 deep.
func find() -> Array:
	for sd in [7, 3, 11, 21, 25, 42]:
		for touch in [0, 1, 2]:
			var S: SimState = gen2_match(sd, touch)
			for lk in S.planetRing.get("lakes", []):
				var mx: float = 0.0
				for k in range(int(lk[3])):
					mx = maxf(mx, S.water[(int(lk[0]) + k) % SimConst.NC])
				if mx >= 100.0 and int(lk[3]) >= 14 and float(lk[2]) > 5.0:
					var x0: float = (float(int(lk[0]) - 24) + 0.5) * SimConst.COL   # where walk() sets him down: it has to be dry, or he starts under the sheet and rises to it
					water(true)
					var wet: float = WorldWater.floorDepth(S, x0, 0.0)
					water(false)
					if wet > 0.0:
						print("      seed %d, touch %d, the lake at column %d: the walk would start in water %.0f deep, passed over" % [sd, touch, int(lk[0]), wet])
						continue
					return [sd, touch, int(lk[0]), int(lk[3])]
	return []


## Walk: from 24 columns left of the lake's first column, stick right and down, ticks ticks. Returns the track of [x, y, floor, ground, depth].
func water(on: bool, riseTicks: int = 10) -> void:
	WorldFill.setSurface(on)
	WorldFill.setFloor(on)
	DirInterrupt.data()["water"]["enabled"] = on   # the floor needs both halves of the surfacing rule (row 10)
	DirInterrupt.data()["water"]["riseTicks"] = riseTicks


func walk(sd: int, touch: int, c0: int, cols: int, floorOn: bool, ticks: int) -> Array:
	var S: SimState = gen2_match(sd, touch)
	water(floorOn)
	var f = S.fighters[0]
	f.x = (float(c0 - 24) + 0.5) * SimConst.COL
	f.y = WorldTerrain.groundY(S, f.x) + 10.0
	f.state = "free"
	f.vx = 0.0
	f.vy = 0.0
	f.z = 0.0
	f.input.mx = 1.0
	f.input.my = -1.0
	var out: Array = []
	for t in range(ticks):
		SimFighter.stepFighter(S, f, SimConst.DT)
		S.tick += 1
		out.append([f.x, f.y, WorldWater.floorAt(S, f.x, f.z), WorldTerrain.groundY(S, f.x, f.z), WorldWater.floorDepth(S, f.x, f.z), WorldWater.seaTop(S, f.x)])
	water(false)
	return out


## The hand-made world's beach: a column c where the sea's water begins as dir walks (dry behind it, open sea 60 columns ahead), or -1.
func beach(S: SimState, dir: int) -> int:
	var NC: int = SimConst.NC
	for c in range(70, NC - 70):
		if S.water[c] >= WorldWater.MIN_DEPTH and S.water[c - dir] < WorldWater.MIN_DEPTH and S.base[c - dir] >= WorldWater.SHORE_WET and S.water[c + dir * 60] >= 100.0 and S.base[c + dir * 60] < WorldWater.RESERVOIR_BASE:
			return c
	return -1


## Walk from 24 columns before the beach out over the sea, the stick one way and down: [x, y, floor, ground, depth, seaTop] a tick.
func sea_walk(S: SimState, c: int, dir: int, floorOn: bool, ticks: int) -> Array:
	WorldFill.setSurface(floorOn)
	WorldFill.setFloor(floorOn)
	DirInterrupt.data()["water"]["enabled"] = floorOn
	var f = S.fighters[0]
	f.x = (float(c - dir * 24) + 0.5) * SimConst.COL
	f.y = WorldTerrain.groundY(S, f.x) + 10.0
	f.state = "free"
	f.vx = 0.0
	f.vy = 0.0
	f.z = 0.0
	f.input.mx = float(dir)
	f.input.my = -1.0
	var out: Array = []
	for t in range(ticks):
		SimFighter.stepFighter(S, f, SimConst.DT)
		S.tick += 1
		out.append([f.x, f.y, WorldWater.floorAt(S, f.x, f.z), WorldTerrain.groundY(S, f.x, f.z), WorldWater.floorDepth(S, f.x, f.z), WorldWater.seaTop(S, f.x)])
	WorldFill.setSurface(false)
	WorldFill.setFloor(false)
	return out


## A column of one of the ring's lakes 60 to 70 deep (a lift of 45 to 65 from the bed to the floor), or -1.
func shoulder(S: SimState) -> int:
	for lk in S.planetRing.get("lakes", []):
		for k in range(int(lk[3])):
			var c: int = (int(lk[0]) + k) % SimConst.NC
			if S.water[c] >= 60.0 and S.water[c] <= 70.0 and S.water[(c + 1) % SimConst.NC] >= 60.0 and S.water[(c + SimConst.NC - 1) % SimConst.NC] >= 60.0:
				return c
	return -1


## A real get-up and a real drop's end on the bed of water 60 to 70 deep, with the surfacing's riseTicks as given: the largest change of height in one tick, the number of ticks he rose over, and where he ends against his floor.
func rise(riseTicks: int) -> Dictionary:
	var best: Dictionary = {}
	for sd in [7, 3, 11, 21, 25, 42]:
		for touch in [0, 1, 2]:
			var S: SimState = gen2_match(sd, touch)
			var c: int = shoulder(S)
			if c < 0:
				continue
			water(true, riseTicks)
			var x: float = (float(c) + 0.5) * SimConst.COL
			var out: Dictionary = {"lift": WorldWater.floorAt(S, x) - WorldTerrain.groundY(S, x)}
			for how in ["getup", "drop"]:
				var f = S.fighters[0]
				f.x = x
				f.z = 0.0
				f.vx = 0.0
				f.vy = 0.0
				f.input.mx = 0.0
				f.input.my = 0.0
				f.y = WorldTerrain.groundY(S, x)
				if how == "getup":
					f.state = "down"
					f.stateT = 0.0
					f.embedT = 0
				else:
					f.state = "free"
					SimFighter.drop(S, f, 20)
				var maxDy: float = 0.0
				var ticksRising: int = 0
				var prev: float = f.y
				for t in range(120):
					SimFighter.stepFighter(S, f, SimConst.DT)
					S.tick += 1
					maxDy = maxf(maxDy, f.y - prev)
					if f.y - prev > 0.01:
						ticksRising += 1
					prev = f.y
				out[how] = {"maxDy": maxDy, "ticks": ticksRising, "gap": WorldWater.floorAt(S, x) - f.y, "state": f.state}
			water(false)
			return out
	return best


func _init() -> void:
	WorldPin.oldOpening()   # the old opening: this check's rows stand on the old ring (planet.json touchClear 0 for this run)
	WorldPin.arena()   # GW1b: this check tests the hand-made arena or the old default world (data/biomes/world.json mode is planet now); WorldPin sets it in memory
	var pick: Array = find()
	ok(not pick.is_empty(), "a ring with a lake at least 100 deep and 14 columns wide, and dry ground to start the walk from: %s" % str(pick))
	if pick.is_empty():
		end_check(1)
		return
	var sd: int = pick[0]
	var touch: int = pick[1]
	var c0: int = pick[2]
	var cols: int = pick[3]
	var ticks: int = int((float(cols + 48) * SimConst.COL) / (430.0 / 60.0 * 0.8)) + 120
	var on: Array = walk(sd, touch, c0, cols, true, ticks)
	var off: Array = walk(sd, touch, c0, cols, false, ticks)
	var below: int = 0
	var off_floor: int = 0
	var maxDy: float = 0.0
	var steepest: float = 0.0   # the steepest tick of walking the ground itself
	var inWater: int = 0
	var lag: int = 0
	var onSheet: int = 0
	var sunk: int = 0
	var slow: int = 0
	for k in range(on.size()):
		var r: Array = on[k]
		if float(r[1]) < float(r[2]) - 1.0e-6:
			below += 1
		if float(r[4]) > 0.0:
			inWater += 1
			var fall: float = float(r[2]) - float((on[k - 1] as Array)[2]) if k > 0 else 0.0
			if absf(float(r[1]) - float(r[2])) > 1.0e-6:
				if fall < -0.05:
					lag += 1   # the floor is falling away faster than his own descent: he follows it down, as he follows any slope
				else:
					off_floor += 1
		if float(r[5]) > -1.0e17 and float(r[1]) == float(r[5]):
			onSheet += 1
		if k > 0:
			# ending the tick on a floor that is the ground, a step as large as the ground's own change is its slope (a lake's bank as much as a dry hill): only what he moved beyond it counts
			var was: Array = on[k - 1]
			var moved: float = absf(float(r[1]) - float(was[1]))
			if absf(float(r[1]) - float(r[2])) < 1.0e-6 and absf(float(r[2]) - float(r[3])) < 1.0e-6:   # (a body lifted to a floor that did not move still counts in full)
				steepest = maxf(steepest, moved)
				moved -= absf(float(r[3]) - float(was[3]))
			maxDy = maxf(maxDy, moved)
	for r2 in off:
		if float((r2 as Array)[4]) > 0.0 and float((r2 as Array)[1]) < float((r2 as Array)[5]) - 1.0 and float((r2 as Array)[5]) > -1.0e17:
			sunk += 1
	print("      start: x %.1f y %.2f floor %.2f ground %.2f water %.1f" % [on[0][0], on[0][1], on[0][2], on[0][3], on[0][4]])
	var shown: int = 0
	for k in range(on.size()):   # the ticks behind a failing row, so it says where it happened
		var r3: Array = on[k]
		var dy: float = float(r3[1]) - float((on[k - 1] as Array)[1]) if k > 0 else 0.0
		if shown < 24 and (float(r3[1]) < float(r3[2]) - 1.0e-6 or absf(dy) > WorldWater.riseMax(10) + 1.0e-6):
			shown += 1
			print("      tick %d: x %.1f y %.2f floor %.2f ground %.2f water %.1f, moved %.2f" % [k, r3[0], r3[1], r3[2], r3[3], r3[4], dy])
	ok(inWater > 40, "%d ticks in the lake's water to read" % inWater)
	ok(below == 0, "never under the floor (%d ticks)" % below)
	ok(off_floor <= 3, "stick down in the water: on the floor every tick the floor does not fall away under him (%d ticks off it; %d ticks he is following a falling floor down)" % [off_floor, lag])
	ok(onSheet > 10, "and on the sheet where the lake is deep: %d ticks at exactly the surface rules ask about (seaTop), so never 'below' it" % onSheet)
	print("      walking the ground, the steepest tick moved him %.2f" % steepest)
	ok(maxDy <= WorldWater.riseMax(10) + 1.0e-6, "an ordinary walk stays on the floor: the largest change of height in one tick, past the ground's own slope where he walks it, is %.2f, under the rise limit %.1f (a fighter's own speed is %.2f a tick)" % [maxDy, WorldWater.riseMax(10), 430.0 / 60.0])
	ok(sunk > 10, "control, floor off: he sinks under the surface of the deep water (%d ticks under it)" % sunk)
	# --- row 9: a body below his floor rises over ticks, with the stick kept; the control (riseTicks 1: the whole depth in a tick) is the lift the review measured
	var real: Dictionary = rise(10)
	var ctl: Dictionary = rise(1)
	ok(not real.is_empty() and not ctl.is_empty() and float(real.lift) >= 45.0, "a lake with a 60 to 70 deep shoulder: the floor is %.1f above the bed there" % float(real.get("lift", 0.0)))
	for how in ["getup", "drop"]:
		var r: Dictionary = real.get(how, {})
		var c: Dictionary = ctl.get(how, {})
		ok(not r.is_empty() and float(r.maxDy) <= WorldWater.riseMax(10) + 1.0e-6 and int(r.ticks) >= 5 and absf(float(r.gap)) < 1.0e-6, "real %s: he rises at most %.2f a tick (limit %.1f) over %d ticks and ends on his floor (gap %.6f)" % [how, float(r.get("maxDy", -1.0)), WorldWater.riseMax(10), int(r.get("ticks", 0)), float(r.get("gap", 1.0))])
		ok(not c.is_empty() and float(c.maxDy) >= 16.0, "control %s, riseTicks 1 (no limit): he is lifted %.1f in one tick, the bug Simulation measured" % [how, float(c.get("maxDy", 0.0))])
	# --- the sea: a walk from the hand-made world's beach out over the open water (rulings 2026-10-30 row 7), the floor on and off
	var coasts: int = 0
	for dir in [1, -1]:
		var H := SimCore.createSim()
		SimCore.newMatch(H, 1, {"p1": false, "p2": false}, {"intro": false, "horde": false})
		var bc: int = beach(H, dir)
		if bc < 0:
			continue
		coasts += 1
		var sticks: int = int((float(120) * SimConst.COL) / (430.0 / 60.0 * 0.8)) + 120
		var son: Array = sea_walk(H, bc, dir, true, sticks)
		var H2 := SimCore.createSim()
		SimCore.newMatch(H2, 1, {"p1": false, "p2": false}, {"intro": false, "horde": false})
		var soff: Array = sea_walk(H2, bc, dir, false, sticks)
		var sbelow: int = 0
		var slimit: int = 0
		var smax: float = 0.0
		var ssheet: int = 0
		var swet: int = 0
		var soffFloor: int = 0
		for k in range(son.size()):
			var q: Array = son[k]
			if float(q[1]) < float(q[2]) - 1.0e-6:
				var rose: float = float(q[1]) - float((son[k - 1] as Array)[1]) if k > 0 else 0.0
				if absf(rose - WorldWater.riseMax(10)) < 1.0e-6:
					slimit += 1   # the floor outruns him on a steep shore: he rises at the limit, as row 9 says
				else:
					sbelow += 1
			if float(q[4]) > 0.0:
				swet += 1
			if float(q[5]) > -1.0e17 and float(q[1]) == float(q[5]):
				ssheet += 1
			if k > 0:
				var fup: float = maxf(0.0, float(q[2]) - float((son[k - 1] as Array)[2]))   # with the floor rise (floor-rise.diff) his one-tick lift is the rise limit plus what the floor itself rose that tick (docs/design/buildings.md: the lift is uncapped): a pop is the change beyond that
				smax = maxf(smax, absf(float(q[1]) - float((son[k - 1] as Array)[1])) - fup)
		for q2 in soff:
			if float((q2 as Array)[4]) > 100.0 and float((q2 as Array)[1]) < float((q2 as Array)[5]) - 50.0 and float((q2 as Array)[5]) > -1.0e17:
				soffFloor += 1
		var sl: Array = son[son.size() - 1]
		ok(swet > 40 and sbelow == 0, "%s from the beach: %d ticks in the sea's water, never under the floor except %d ticks the floor outruns the rise limit on a steep shore (%d otherwise)" % ["right" if dir > 0 else "left", swet, slimit, sbelow])
		ok(smax <= WorldWater.riseMax(10) + 1.0e-6 and ssheet > 40 and float(sl[1]) == float(sl[5]), "no pop on the way out (the largest change of height in a tick beyond what the floor itself rose %.2f, limit %.1f), and he ends on the sheet: %d ticks at exactly seaTop, ends at y %.3f (seaTop %.3f)" % [smax, WorldWater.riseMax(10), ssheet, float(sl[1]), float(sl[5])])
		ok(soffFloor > 40, "control, floor off: he sinks to the sea bed (%d ticks more than 50 under the surface of water over 100 deep)" % soffFloor)
	ok(coasts >= 1, "the hand-made world has a beach to walk out from (%d)" % coasts)
	var lastOff: Array = off[off.size() - 1]
	ok(true, "(floor off, end of the walk: x %.0f y %.1f ground %.1f)" % [float(lastOff[0]), float(lastOff[1]), float(lastOff[3])])
	print("FLOORWALK: %d check(s) failed" % fails)
	end_check(1 if fails > 0 else 0)
