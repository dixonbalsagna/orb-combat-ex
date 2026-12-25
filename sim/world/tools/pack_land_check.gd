extends "res://sim/world/tools/check_base.gd"
# A felled or broken pack body's landing by the sender's tier (docs/design/rulings-2026-12-11.md section 1c; WorldBrunt.packScope, data/biomes/packland.json). Ends on "PACKLAND: N check(s) failed".
#   godot --headless --path . --script res://sim/world/tools/pack_land_check.gd [-- --negative-control]
# The negative control leaves the rule off where the rows turn it on, and takes away the sparing of a holed house: the low tier rows and the holed row must fail.

const PLAY: Dictionary = {"horde": true, "v2": [true, true], "assists": [[], []], "aiLevel": "medium", "planet": 7, "touch": 3, "planetGen": 3, "intro": false}
const PLAY_J: Dictionary = {"horde": true, "v2": [true, true], "assists": [[], []], "aiLevel": "medium", "planet": 7, "touch": 3, "planetGen": 3, "intro": false, "juggle": true}   # the juggle on, as in Orb's state: a heavy blow breaks a body open (phase 8) instead of felling it (rulings 2026-12-21 section 1)
const BH: float = 75.0

var bad: int = 0
var control: bool = false


func ok(c: bool, what: String) -> void:
	print("  ", "ok  " if c else "FAIL", " ", what)
	if not c:
		bad += 1


func _on(v: bool) -> void:
	WorldBrunt.setPackLand(v and not control)


## Spots over streets with houses close by, along the fight's plane.
func _spots(S: SimState) -> Array:
	var out: Array = []
	var last: float = -1.0e9
	for h in S.buildings:
		if h.floors >= WorldBrunt.FLOORS_MIN or not h.alive or absf(h.z) > 520.0 or absf(h.x - last) < 1500.0:
			continue
		last = h.x
		out.append(SimWrap.wrap(h.x + h.w * 0.5 + 90.0))
		if out.size() >= 4:
			break
	return out


## One fall: a body (slot `slot`: 2 is a pack body, 1 the second seat) sent straight down at x by slot 0 at the given tier and power. Returns what it did to the buildings and the crater's radius.
func _fall(x: float, tier: float, power: float, slot: int, broken: bool = false) -> Dictionary:
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 11, {"p1": false, "p2": slot != 1}, PLAY_J if broken else PLAY)
	var A = S.fighters[0]
	var M = S.fighters[slot]
	A.tier = tier
	A.power = power
	M.out = false
	if slot >= 2:
		M.hd.phase = 6
	M.x = x
	M.z = 0.0
	M.y = WorldTerrain.groundY(S, x) + 600.0
	A.x = SimWrap.wrap(x - 150.0)
	A.y = M.y
	A.face = 1.0
	var hp: Dictionary = {}
	for b in S.buildings:
		if b.alive and absf(SimWrap.sdx(x, b.x)) < 4000.0:
			hp[b.idx] = b.hp
	var force: float = SimPower.sendForce(S, A, 1800.0, "koFallback")
	DirLaunch.doLaunch(S, A, M, {"name": "DRIVE DOWN", "ux": 0.12, "uy": -1.0}, force, false)
	if broken and slot >= 2:
		M.hd.phase = 8   # a heavy break is the planner's launch with the body then marked broken (DirHorde._break): its landing is this launch's
	var craters: Array = []
	var flight: Dictionary = {}
	for t in range(240):
		S.out.fx.clear()
		SimCore.step(S, [null, null, null, null, null])
		_flight(S, flight)
		for e in S.out.fx:
			if String(e.type) == "crater" and String(e.cause) == "impact" and absf(SimWrap.sdx(x, e.x)) < 1500.0:
				craters.append([float(e.x), float(e.r)])
		if M.state != "launched" and t > 5:
			break
	var hurt: Array = []
	var outside: int = 0
	for bi in hp:
		var b = S.buildings[bi]
		if b.hp < hp[bi] - 0.001 or not b.alive:
			hurt.append(bi)
			var near: bool = false
			for c in craters:
				if SimDetMath.hypot(maxf(0.0, absf(SimWrap.sdx(c[0], b.x)) - SimBox.halfX(b)), maxf(0.0, absf(b.z) - SimBox.halfZ(b))) <= c[1] + 1.0:
					near = true
			if not near and not flight.has(bi):   # a house the body itself struck on its way is the flight's, not the landing's
				outside += 1
	hurt.sort()
	var out: Dictionary = {"hurt": hurt, "craters": craters, "outside": outside, "state": M.state, "tier": WorldBrunt.sendTier(S, A), "phase": M.hd.phase if slot >= 2 else -1, "passed": _front(S, flight)}
	SimCore.dispose(S)
	return out


## The buildings the body struck in flight or sliding this tick (building_hit: the meeting), kept apart from what the landing does: index -> [outcome, speed], the first meeting of each.
func _flight(S: SimState, into: Dictionary) -> void:
	for e in S.out.fx:
		if String(e.type) == "building_hit" and not into.has(int(e.b)):
			into[int(e.b)] = [String(e.text), float(e.spd)]


## Of those, the houses of the front row (behind the line: met only through brunt.json reachBH): [outcome, speed, still standing] each.
func _front(S: SimState, flight: Dictionary) -> Array:
	var out: Array = []
	for bi in flight:
		var b = S.buildings[bi]
		if -b.z - SimBox.halfZ(b) > float(WorldLanes.body()[2]):
			out.append([flight[bi][0], roundi(flight[bi][1]), b.alive])
	return out


## A heavy blow breaks the body at x open (the juggle on, DirHorde._break: the planner's launch, then phase 8) and the launch flies to its landing: what its landing hurt, and the front houses it struck on the way.
func _break(x: float, tier: float, face: float) -> Dictionary:
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 11, {"p1": true, "p2": true}, PLAY_J)
	var A = S.fighters[0]
	var M = S.fighters[2]
	A.tier = tier
	A.power = 0.0
	M.out = false
	M.x = x
	M.z = 0.0
	M.y = WorldTerrain.groundY(S, x) + 300.0
	A.x = SimWrap.wrap(x - face * 150.0)
	A.y = M.y
	A.z = 0.0
	A.face = face
	var hp: Dictionary = {}
	for b in S.buildings:
		if b.alive and absf(SimWrap.sdx(x, b.x)) < 4500.0:
			hp[b.idx] = b.hp
	DirHorde._break(S, A, M, 3, 1, 0)
	var phase: int = M.hd.phase
	var flight: Dictionary = {}
	for t in range(420):
		S.out.fx.clear()
		SimCore.step(S, [null, null, null, null, null])
		_flight(S, flight)
		if t > 20 and M.state != "launched" and M.state != "juggled":
			break
	var hurt: int = 0
	for bi in hp:
		var b = S.buildings[bi]
		if (b.hp < hp[bi] - 0.001 or not b.alive) and not flight.has(bi):
			hurt += 1
	var passed: Array = _front(S, flight)
	SimCore.dispose(S)
	return {"hurt": hurt, "phase": phase, "passed": passed}


## Roof sends by a pack body at base tier (the rule on or off): what became of each holed house over the whole send, its landing and any skid.
func _holes(rule: bool, most: int) -> Dictionary:
	_on(rule)
	var out: Dictionary = {"flown": 0, "holed": 0, "down": 0, "worn": 0, "missed": 0, "unholed": 0}
	var Q: SimState = SimCore.createSim()   # one match to ask for plans: only a position with a plan gets a match of its own
	SimCore.newMatch(Q, 11, {"p1": false, "p2": true}, PLAY)
	var planned: Array = []
	var last: float = -1.0e9
	for h in Q.buildings:
		if planned.size() >= most:
			break
		if not WorldBrunt.roofTarget(h) or absf(h.z) > 800.0 or absf(h.x - last) < 600.0:
			continue
		last = h.x
		for dx in [-650.0, -500.0, -350.0, 350.0, 500.0, 650.0]:   # inside the box round the player (roof.json capAsideBh)
			for up in [200.0, 300.0, 450.0]:
				if planned.size() >= most:
					break
				var Mq = Q.fighters[2]
				var Aq = Q.fighters[0]
				Mq.x = SimWrap.wrap(h.x + dx)
				Mq.y = WorldStructures.baseY(Q, h) + WorldStructures.curH(h) + up
				Mq.z = 0.0
				Aq.face = 1.0 if SimWrap.sdx(Mq.x, h.x) >= 0.0 else -1.0
				Aq.x = SimWrap.wrap(Mq.x - Aq.face * 150.0)   # the player stands by the body: the box is measured from him
				Aq.y = Mq.y
				if WorldBrunt.aimDown(Q, Aq, Mq, h, SimPower.sendForce(Q, Aq, 1800.0, "koFallback"), SimForms.launchMul(Q, Aq)) != null:
					planned.append([Mq.x, Mq.y, h.idx])
	SimCore.dispose(Q)
	for tr in planned:
		var S: SimState = SimCore.createSim()
		SimCore.newMatch(S, 11, {"p1": false, "p2": true}, PLAY)
		var A = S.fighters[0]
		var M = S.fighters[2]
		var b = S.buildings[tr[2]]
		M.out = false
		M.hd.phase = 6
		M.x = tr[0]
		M.y = tr[1]
		M.z = 0.0
		A.face = 1.0 if SimWrap.sdx(M.x, b.x) >= 0.0 else -1.0
		A.x = SimWrap.wrap(M.x - A.face * 150.0)
		A.y = M.y
		var force: float = SimPower.sendForce(S, A, 1800.0, "koFallback")
		var plan = WorldBrunt.aimDown(S, A, M, b, force, SimForms.launchMul(S, A))
		if plan == null:
			SimCore.dispose(S)
			continue
		DirLaunch.doLaunch(S, A, M, plan, force, false)
		out.flown += 1   # every flown send must reach its house: the plan is the outcome
		var left: float = -1.0
		for t in range(480):
			S.out.fx.clear()
			SimCore.step(S, [null, null, null, null, null])
			if left < 0.0 and WorldBrunt.holed(b):
				left = float(WorldBrunt.roofCfg().holeKeep) * b.maxhp
				if control:
					var kept := PackedInt32Array()
					for v in M.splashed:
						if v > WorldBrunt.MARK_HOLED:
							kept.append(v)
					M.splashed = kept
			if M.state != "launched" and t > 5:
				break
		if left < 0.0:
			if b.alive and b.hp >= b.maxhp - 0.001:
				out.missed += 1   # the house untouched: not a roof hit
				print("      untouched: the body ended %s, %.0f from the house, at tick of phase %d" % [M.state, SimWrap.sdx(M.x, b.x), M.hd.phase])
			else:
				out.unholed += 1   # hurt or down without being holed: the fault the row is for
				print("      NOT HOLED: alive %s, hp %.0f of %.0f" % [str(b.alive), b.hp, b.maxhp])
		else:
			out.holed += 1
			out.down += 0 if b.alive else 1
			out.worn += 1 if b.alive and b.hp < left - 0.001 else 0
		SimCore.dispose(S)
	return out


func _init() -> void:
	control = OS.get_cmdline_user_args().has("--negative-control")

	print("switch and tier")
	WorldBrunt.setPackLand(false)   # the row sets its own switch: the data says off on main, on in a trial build (Orb's), and the game is right in both
	ok(not WorldBrunt.packLandOn(), "off: setPackLand(false) turns the pack landing off, whatever the data says")
	var offHash: String = WorldBrunt.dataHash()
	WorldBrunt.setPackLand(true)
	ok(WorldBrunt.dataHash() != offHash and WorldBrunt.dataHash().begins_with(offHash), "on: the data's hash carries packland.json (off: as before)")
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 11, {"p1": false, "p2": true}, PLAY)
	var got: Array = []
	for tp in [[1, 0], [1, 100], [2, 0], [2, 100], [3, 0], [3, 100], [4, 0], [4, 100]]:
		S.fighters[0].tier = float(tp[0])
		S.fighters[0].power = float(tp[1])
		got.append(WorldBrunt.sendTier(S, S.fighters[0]))
	ok(got == [1, 2, 2, 2, 3, 3, 3, 4], "the sender's tier at tiers 1 to 4, power empty and full: %s" % str(got))
	var spots: Array = _spots(S)
	SimCore.dispose(S)
	WorldBrunt.setPackLand(false)

	print("landings (%d spots beside houses)" % spots.size())
	var offN: Array = [0, 0, 0]
	var lowN: int = 0
	var lowCraters: bool = true
	var midN: int = 0
	var midOutside: int = 0
	var midOffOutside: int = 0
	var topSame: bool = true
	var fighterSame: bool = true
	var allLanded: bool = true
	for x in spots:
		_on(false)
		var off1: Dictionary = _fall(x, 1.0, 0.0, 2)
		var off3: Dictionary = _fall(x, 3.0, 0.0, 2)
		var off4: Dictionary = _fall(x, 4.0, 100.0, 2)
		var offF: Dictionary = _fall(x, 1.0, 0.0, 1)
		_on(true)
		var on1: Dictionary = _fall(x, 1.0, 0.0, 2)
		var on3: Dictionary = _fall(x, 3.0, 0.0, 2)
		var on4: Dictionary = _fall(x, 4.0, 100.0, 2)
		var onF: Dictionary = _fall(x, 1.0, 0.0, 1)
		offN[0] += off1.hurt.size()
		offN[1] += off3.hurt.size()
		offN[2] += off4.hurt.size()
		lowN += on1.hurt.size()
		lowCraters = lowCraters and str(on1.craters) == str(off1.craters) and not on1.craters.is_empty()
		midN += on3.hurt.size()
		midOutside += on3.outside
		midOffOutside += off3.outside
		topSame = topSame and str(on4.hurt) == str(off4.hurt)
		fighterSame = fighterSame and str(onF.hurt) == str(offF.hurt)
		allLanded = allLanded and on1.state != "launched" and on1.phase != -1
	ok(allLanded and offN[0] > 0 and offN[1] > 0, "rule off, the same falls damage buildings: tier 1 %d, tier 3 %d, tier 4 %d" % [offN[0], offN[1], offN[2]])
	ok(lowN == 0, "tier 1: no building damaged by a pack landing: %d" % lowN)
	ok(lowCraters, "tier 1: the crater is as it was")
	ok(midOutside == 0 and midN < offN[1], "tier 3: none outside the bowl's reach: %d (%d damaged, %d with the rule off, %d of those outside it)" % [midOutside, midN, offN[1], midOffOutside])
	ok(topSame, "tier 4: the area damage is as it was")
	ok(fighterSame, "a fighter's own landing is as it was")

	print("a broken body's landing (the juggle on: phase 8) reads as a felled one's (rulings 2026-12-21 section 1)")
	var brOffN: int = 0
	var brLowN: int = 0
	var brMidOutside: int = 0
	var brMidN: int = 0
	var brSame: bool = true
	var brLowCraters: bool = true
	var brLanded: bool = true
	var brTopSame: bool = true
	for x in spots:
		_on(false)
		var boff1: Dictionary = _fall(x, 1.0, 0.0, 2, true)
		var boff3: Dictionary = _fall(x, 3.0, 0.0, 2, true)
		_on(true)
		var fon1: Dictionary = _fall(x, 1.0, 0.0, 2)
		var fon3: Dictionary = _fall(x, 3.0, 0.0, 2)
		var fon4: Dictionary = _fall(x, 4.0, 100.0, 2)
		var bon1: Dictionary = _fall(x, 1.0, 0.0, 2, true)
		var bon3: Dictionary = _fall(x, 3.0, 0.0, 2, true)
		var bon4: Dictionary = _fall(x, 4.0, 100.0, 2, true)
		brOffN += boff1.hurt.size() + boff3.hurt.size()
		brLowN += bon1.hurt.size()
		brLowCraters = brLowCraters and str(bon1.craters) == str(boff1.craters) and not bon1.craters.is_empty()
		brMidN += bon3.hurt.size()
		brMidOutside += bon3.outside
		brSame = brSame and str(bon1.hurt) == str(fon1.hurt) and str(bon3.hurt) == str(fon3.hurt)
		brTopSame = brTopSame and str(bon4.hurt) == str(fon4.hurt)
		brLanded = brLanded and bon1.state != "launched" and bon1.phase == 8
	ok(brLanded and brOffN > 0, "rule off, a broken body's landing damages buildings, as any landing (the hole): %d" % brOffN)
	ok(brLowN == 0, "tier 1: a broken body's landing damages no building: %d" % brLowN)
	ok(brLowCraters, "tier 1: its crater is as it was")
	ok(brMidOutside == 0 and brMidN > 0, "tier 3: none outside the bowl's reach: %d (%d damaged)" % [brMidOutside, brMidN])
	ok(brSame, "tiers 1 and 3: the same buildings as a felled body's landing")
	ok(brTopSame, "tier 4: the full area, as a felled body's")
	var brkN: int = 0
	var brkHurt: int = 0
	var passed: Array = []
	for x in spots:
		for face in [1.0, -1.0]:
			_on(true)
			var bk: Dictionary = _break(x, 1.0, face)
			brkN += 1
			brkHurt += bk.hurt
			passed.append_array(bk.passed)
	ok(brkN > 0 and brkHurt == 0, "tier 1: %d heavy breaks beside houses, buildings hurt by their landing: %d" % [brkN, brkHurt])
	ok(passed.all(func(p): return p[0] == "through" and not p[2]), "tier 1: every front house a heavy break's body struck on its way broke, none was only worn (%d struck: %s [outcome, speed, standing])" % [passed.size(), str(passed)])
	var worn: Array = []
	for x in spots:
		_on(true)
		worn.append_array(_fall(x, 1.0, 0.0, 2).passed)
		worn.append_array(_fall(x, 3.0, 0.0, 2).passed)
	ok(worn.is_empty(), "a plain fall past a front house strikes none, at tier 1 or 3 (%s)" % str(worn))

	print("a holed house and its own send (a pack body at base tier)")
	WorldBrunt.setRoof(true)
	for rule in [false, true]:
		var h: Dictionary = _holes(rule, 10)
		ok(h.holed >= 8 and h.holed == h.flown and h.down == 0 and h.worn == 0, "rule %s: brought down by its own send's landing or splash %d, worn further %d, of %d holed (%d flown, %d never reached the house, %d hurt without a hole)" % ["on" if rule else "off", h.down, h.worn, h.holed, h.flown, h.missed, h.unholed])
	WorldBrunt.setRoof(false)

	print("PACKLAND: %d check(s) failed" % bad)
	end_check(1 if bad > 0 else 0)
