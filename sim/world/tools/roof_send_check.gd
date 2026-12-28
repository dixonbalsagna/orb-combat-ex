extends "res://sim/world/tools/check_base.gd"
# The roof send (docs/design/rulings-2026-12-11.md section 1; WorldBrunt, data/biomes/roof.json): a body sent down into a house, through it to the street. Ends on "ROOFSEND: N check(s) failed".
#   godot --headless --path . --script res://sim/world/tools/roof_send_check.gd [-- --negative-control]
# The negative control flies each planned send with the roof mark taken off (an ordinary brunt): the street rows must fail.

const PLAY: Dictionary = {"planet": 7, "touch": 2, "planetGen": 3, "power": true, "intro": false, "horde": false}
const BH: float = 75.0

var bad: int = 0
var control: bool = false
const CAP_B: float = 10.0   # roof.json capBelowBh and capAsideBh as ruled (section 8); the negative control widens the data's, not these
const CAP_A: float = 10.0


func ok(c: bool, what: String) -> void:
	print("  ", "ok  " if c else "FAIL", " ", what)
	if not c:
		bad += 1


func _match() -> SimState:
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 7, {"p1": false, "p2": false}, PLAY)
	return S


## Where the checks put the body: beside houses of the opening world, at a few distances and heights.
func _spots(S: SimState, most: int) -> Array:
	var out: Array = []
	var last: float = -1.0e9
	for h in S.buildings:
		if not WorldBrunt.roofTarget(h) or absf(h.z) > 800.0 or absf(h.x - last) < 400.0:
			continue
		last = h.x
		for dx in [-700.0, -500.0, -350.0, 350.0, 500.0, 700.0]:   # inside the box round the player (roof.json capAsideBh, 10 bh = 750)
			for up in [200.0, 450.0, 600.0]:
				out.append([SimWrap.wrap(h.x + dx), WorldStructures.baseY(S, h) + WorldStructures.curH(h) + up, h.idx])
		if out.size() >= most:
			break
	return out


func _put(S: SimState, spot: Array) -> void:
	var D = S.fighters[1]
	var A = S.fighters[0]
	var face: float = 1.0 if SimWrap.sdx(spot[0], S.buildings[spot[2]].x) >= 0.0 else -1.0
	D.x = spot[0]
	D.y = spot[1]
	D.z = 0.0
	D.vx = 0.0
	D.vy = 0.0
	A.x = SimWrap.wrap(D.x - face * 150.0)
	A.y = D.y
	A.face = face


## Does any angle between minDeg and maxDeg, a degree apart, plan a send of D into b? (Houses out of every angle's reach are passed over without a flight.)
func _anyAngle(S: SimState, A, D, b, force: float, tierF: float) -> bool:
	var c: Dictionary = WorldBrunt.roofCfg()
	c = {"minDeg": c.minDeg, "maxDeg": c.maxDeg, "wallTop": c.wallTop, "capBelowBh": CAP_B, "capAsideBh": CAP_A}   # the ruled box, whatever the negative control did to the data
	var sign_: float = 1.0 if SimWrap.sdx(D.x, b.x) >= 0.0 else -1.0
	var near: float = SimWrap.sdx(D.x, WorldBrunt.nearEdge(b, sign_, b.z)) * sign_
	var base: float = WorldStructures.baseY(S, b)
	var top: float = base + WorldStructures.curH(b)
	if WorldBrunt._runAt(S, float(c.minDeg), force, tierF, sign_, D.y - (top - (top - base) * float(c.wallTop))) < near or WorldBrunt._runAt(S, float(c.maxDeg), force, tierF, sign_, D.y - top) > near + WorldBrunt.widthX(b):
		return false
	var deg: float = float(c.minDeg)
	while deg <= float(c.maxDeg) + 0.001:
		var uy: float = WorldBrunt._downUy(deg)
		var fa: float = SimPower.fit(S, force, sign_, -uy)
		var fr: Dictionary = WorldBrunt._flightRoof(S, D, b, WorldSlide.launchVX(sign_, -uy, fa * tierF), -uy * fa * tierF, WorldSlide.launchTravel(sign_, -uy))
		if fr.ok and A.y - float(fr.y) <= float(c.capBelowBh) * BH and absf(SimWrap.sdx(A.x, float(fr.x))) <= float(c.capAsideBh) * BH:   # inside the box round the player, as aimDown asks
			return true
		deg += 1.0
	return false


## Sends into nearest-row houses on the camera side of the line (b.z above 0), on planet 3, which has them, inside section 6's allowance (600 units off the line, bent up to 45 degrees): how many left the house's depth between the roof and the street.
## Houses in front of the line, planet by planet until four have flown (a new planet may have none in reach); what every place flew counts.
func _frontSends(most: int) -> Dictionary:
	var out: Dictionary = {"flown": 0, "out": 0, "landed": 0}
	for at in [[3, 3], [7, 3], [4, 3], [5, 3], [9, 3], [3, 1]]:
		_frontAt(out, most, at[0], at[1])
		if out.flown >= 4:
			break
	return out


func _frontAt(out: Dictionary, most: int, planet: int, touch: int) -> void:
	var fit: int = 0
	var asked: int = 0
	var had: int = out.flown
	var play: Dictionary = {"planet": planet, "touch": touch, "planetGen": 3, "power": true, "intro": false, "horde": false}
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 7, {"p1": false, "p2": false}, play)
	var last: float = -1.0e9
	for h in S.buildings:
		if out.flown >= most:
			break
		if not WorldBrunt.roofTarget(h) or h.z <= 0.0 or h.z - SimBox.halfZ(h) > 600.0 or h.z > WorldBrunt.BR_Z_FRONT or absf(h.x - last) < 600.0:
			continue
		fit += 1
		for tr in [[-650.0, 450.0], [650.0, 450.0], [-450.0, 600.0], [450.0, 600.0], [-650.0, 600.0], [650.0, 600.0]]:
			var spot: Array = [SimWrap.wrap(h.x + tr[0]), WorldStructures.baseY(S, h) + WorldStructures.curH(h) + tr[1], h.idx]
			_put(S, spot)   # ask first: only a position with a plan gets a match of its own
			if WorldBrunt.aimDown(S, S.fighters[0], S.fighters[1], h, SimPower.sendForce(S, S.fighters[0], 1800.0, "koFallback"), 1.0) == null:
				continue
			asked += 1
			var Sf: SimState = SimCore.createSim()
			SimCore.newMatch(Sf, 7, {"p1": false, "p2": false}, play)
			_put(Sf, spot)
			var D = Sf.fighters[1]
			var A = Sf.fighters[0]
			var b = Sf.buildings[h.idx]
			var force: float = SimPower.sendForce(Sf, A, 1800.0, "koFallback")
			var plan = null
			if DirLaunch._inConeDeg(45.0, DirLaunch._coneAt(Sf, D, h.idx, A.face, DirLaunch._lineSlope(A, D), DirSwing.actualFrame(Sf))):
				plan = WorldBrunt.aimDown(Sf, A, D, b, force, SimForms.launchMul(Sf, A))
			if plan == null:
				SimCore.dispose(Sf)
				continue
			DirLaunch.doLaunch(Sf, A, D, plan, force, false)
			if control:
				D.splashed = PackedInt32Array()
			var struck: bool = false
			var wasOut: bool = false
			for t in range(480):
				Sf.out.fx.clear()
				SimCore.step(Sf, [null, null])
				for e in Sf.out.fx:
					if String(e.type) == "building_hit" and int(e.actor) == 1 and int(e.b) == b.idx:
						struck = true
				if not struck:
					if D.state != "launched" and t > 5:
						break
					continue
				var off: float = absf(D.z - b.z) - SimBox.halfZ(b)
				if D.jContacts > 0 or D.state != "launched":
					out.flown += 1
					out.out += 1 if wasOut else 0
					out.landed += 1 if off <= 0.001 else 0
					break
				wasOut = wasOut or off > 0.001
			SimCore.dispose(Sf)
			last = h.x
			break
	SimCore.dispose(S)
	print("front houses on planet %d touch %d: %d in front of the line within 600, %d with a plan asked, %d flown" % [planet, touch, fit, asked, out.flown - had])


## Bodies and players placed so that every house is outside the box round the player (10 bh aside), though inside the body's own 30 bh reach: no candidate and no plan.
func _beyondTheBox(S: SimState) -> Dictionary:
	var out: Dictionary = {"asked": 0, "planned": 0, "listed": 0}
	var last: float = -1.0e9
	for h in S.buildings:
		if out.asked >= 60:
			break
		if not WorldBrunt.roofTarget(h) or absf(h.z) > 800.0 or absf(h.x - last) < 600.0:
			continue
		last = h.x
		for dx in [-1900.0, 1900.0]:
			_put(S, [SimWrap.wrap(h.x + dx), WorldStructures.baseY(S, h) + WorldStructures.curH(h) + 450.0, h.idx])
			var D = S.fighters[1]
			var A = S.fighters[0]
			out.asked += 1
			if WorldBrunt.roofCandidates(S, D, A).has(h.idx):
				out.listed += 1
			if WorldBrunt.aimDown(S, A, D, h, SimPower.sendForce(S, A, 1800.0, "koFallback"), SimForms.launchMul(S, A)) != null:
				out.planned += 1
	return out


func _init() -> void:
	control = OS.get_cmdline_user_args().has("--negative-control")
	var S: SimState = _match()

	print("switch")
	WorldBrunt.setRoof(false)   # the rows set their own switches: the data says off on main, on in a trial build (Orb's), and the game is right in both
	var packWas: bool = WorldBrunt.packLandOn()
	WorldBrunt.setPackLand(false)   # the hash row asks what the roof's file adds: the pack landing's file comes after it in the hash
	ok(not WorldBrunt.roofOn(), "off: setRoof(false) turns the roof send off, whatever the data says")
	var offHash: String = WorldBrunt.dataHash()
	var spots: Array = _spots(S, 240)
	_put(S, spots[0])
	ok(WorldBrunt.roofCandidates(S, S.fighters[1]).is_empty() and WorldBrunt.aimDown(S, S.fighters[0], S.fighters[1], S.buildings[spots[0][2]], 1800.0, 1.0) == null, "off: no candidate and no plan")
	WorldBrunt.setRoof(true)
	ok(WorldBrunt.dataHash() != offHash and WorldBrunt.dataHash().begins_with(offHash), "on: the data's hash carries roof.json (off: as before)")
	WorldBrunt.setPackLand(packWas)   # the rest of the check runs in the state it was given
	if control:
		WorldBrunt.roofCfg().capBelowBh = 99.0   # the negative control: no box
		WorldBrunt.roofCfg().capAsideBh = 99.0

	print("candidates and plans (%d spots)" % spots.size())
	var rules: bool = true
	var aimed: int = 0
	var plans: Array = []
	var wallIn: int = 0
	var degLo: float = 999.0
	var degHi: float = -999.0
	var inReach: bool = true
	var byRow: Dictionary = {}
	var belows: Array = []
	var asides: Array = []
	var outsideCap: int = 0
	var missed: int = 0   # aimed roofs with no plan that some other angle would have planned
	for spot in spots:
		_put(S, spot)
		var D = S.fighters[1]
		var A = S.fighters[0]
		var force: float = SimPower.sendForce(S, A, 1800.0, "koFallback")
		var tierF: float = SimForms.launchMul(S, A)
		var cands: Array = WorldBrunt.roofCandidates(S, D, A)
		for bi in cands:
			var b = S.buildings[bi]
			var top: float = WorldStructures.baseY(S, b) + WorldStructures.curH(b)
			if not (b.alive and WorldBrunt.isHouse(b) and (b.row == 1.0 or b.row == 2.0) and not WorldSettle.noTarget(b.landmark) and top <= D.y - BH + 0.001 and absf(SimWrap.sdx(D.x, b.x)) - WorldBrunt.widthX(b) * 0.5 <= 30.0 * BH + 0.001 and A.y - top <= CAP_B * BH + 0.001 and maxf(0.0, absf(SimWrap.sdx(A.x, b.x)) - WorldBrunt.widthX(b) * 0.5) <= CAP_A * BH + 0.001):
				rules = false
			var cone: PackedFloat64Array = DirLaunch._coneAt(S, D, bi, A.face, DirLaunch._lineSlope(A, D), DirSwing.actualFrame(S))
			if (1.0 if SimWrap.sdx(D.x, b.x) >= 0.0 else -1.0) != A.face or not DirLaunch._inConeDeg(20.0, cone):
				continue
			aimed += 1
			var row: int = int(b.row)
			if not byRow.has(row):
				byRow[row] = [0, 0]
			byRow[row][0] += 1
			var plan = WorldBrunt.aimDown(S, A, D, b, force, tierF)
			if plan == null:
				missed += 1 if _anyAngle(S, A, D, b, force, tierF) else 0
				continue
			byRow[row][1] += 1
			var deg: float = float(plan.deg)
			degLo = minf(degLo, deg)
			degHi = maxf(degHi, deg)
			if absf(SimWrap.sdx(D.x, plan.brunt.hit.x)) > 30.0 * BH + 0.001:
				inReach = false
			var below: float = A.y - float(plan.brunt.hit.y)
			var aside: float = absf(SimWrap.sdx(A.x, float(plan.brunt.hit.x)))
			belows.append(below)
			asides.append(aside)
			if below > CAP_B * BH + 0.001 or aside > CAP_A * BH + 0.001:
				outsideCap += 1
			if plan.brunt.hit.wall:
				wallIn += 1
			if plans.size() < 400:
				plans.append([spot, bi])
	ok(rules, "every candidate is a standing house, a roof a bh or more below, rows 1 or 2, no barred landmark, within 30 bh")
	ok(aimed > 40 and plans.size() > 20, "houses aimed (inside the cone and ahead): %d, with a plan: %d (%.0f%%); by the wall's top: %d" % [aimed, plans.size(), 100.0 * plans.size() / maxf(aimed, 1.0), wallIn])
	for row in byRow:
		print("      row %d: %d aimed, %d planned" % [row, byRow[row][0], byRow[row][1]])
	ok(degLo >= 9.999 and degHi <= 70.001, "angles below level from %.1f to %.1f degrees (the ruled 10 to 70)" % [degLo, degHi])
	ok(inReach, "no hit more than 30 bh away in x")
	belows.sort()
	asides.sort()
	ok(outsideCap == 0 and not belows.is_empty(), "no roof send's contact more than %d bh below or %d bh aside of the player: %d of %d outside (contact %.1f to %.1f bh below, median %.1f; up to %.1f aside)" % [int(CAP_B), int(CAP_A), outsideCap, belows.size(), belows[0] / BH, belows[belows.size() - 1] / BH, belows[belows.size() / 2] / BH, asides[asides.size() - 1] / BH])
	var beyond: Dictionary = _beyondTheBox(S)
	ok(beyond.asked >= 20 and beyond.planned == 0 and beyond.listed == 0, "houses beyond the box get no plan and no place in the list: %d asked, %d planned, %d listed" % [beyond.asked, beyond.planned, beyond.listed])
	var total: int = 0
	for row in byRow:
		total += byRow[row][1]
	ok(missed <= int(ceil(0.02 * aimed)), "the plan share: %d of %d aimed roofs (%.1f%%); a sweep of every angle finds %d more (the arcs may miss 2%% of aimed at most, rounded up: one house of fifty is 2%%, and a town's landmarks moving shifts the sample by one)" % [total, aimed, 100.0 * total / maxf(aimed, 1.0), missed])

	print("flown (the plan against the match)")
	var hitIt: int = 0
	var other: int = 0
	var down: int = 0
	var crater: int = 0
	var inside: int = 0
	var flown: int = 0
	var worstPast: float = -1.0e9
	var step: int = maxi(1, plans.size() / 40)
	var hashes: Array = []
	var holed: int = 0
	var fellFirst: int = 0
	var second: int = 0
	var secondDown: int = 0
	var strong: int = 0
	var strongDown: int = 0
	var besides: int = 0
	var entered: int = 0     # roof hits followed to the street
	var left_: int = 0       # ... of them, the body seen outside the house's depth on the way down
	var landedIn: int = 0    # ... and still inside it at the first ground contact
	var worstOut: float = 0.0
	for rep in range(2):
		for k in range(0, plans.size(), step):
			var spot: Array = plans[k][0]
			var Sf: SimState = _match()
			_put(Sf, spot)
			var D = Sf.fighters[1]
			var A = Sf.fighters[0]
			var b = Sf.buildings[plans[k][1]]
			var force: float = SimPower.sendForce(Sf, A, 1800.0, "koFallback")
			var plan = WorldBrunt.aimDown(Sf, A, D, b, force, SimForms.launchMul(Sf, A))
			if plan == null:
				continue
			DirLaunch.doLaunch(Sf, A, D, plan, force, false)
			if control:
				D.splashed = PackedInt32Array()
			var struck: bool = false
			var cratered: bool = false
			var others: int = 0
			var landX: float = -1.0
			var wasOut: bool = false
			var atStreet: int = -1   # 1 inside the depth at the first contact, 0 not
			for t in range(480):
				Sf.out.fx.clear()   # the host drains the events: read each tick's own
				SimCore.step(Sf, [null, null])
				for e in Sf.out.fx:
					if String(e.type) == "building_hit" and int(e.actor) == 1:
						if int(e.b) == b.idx:
							struck = true
						else:
							others += 1
					elif String(e.type) in ["crater", "crater_refused"] and struck and String(e.cause) == "impact" and not cratered:
						cratered = true
						landX = e.x
				if struck and landX < 0.0 and D.y <= WorldTerrain.groundY(Sf, D.x) + 5.0:
					landX = D.x
				if struck and atStreet < 0:
					var off: float = absf(D.z - b.z) - SimBox.halfZ(b)
					if D.jContacts > 0 or D.state != "launched":
						atStreet = 1 if off <= 0.001 else 0
					elif off > 0.001:
						wasOut = true
						worstOut = maxf(worstOut, off)
				if D.state != "launched" and t > 5:
					break
			if rep == 0:
				flown += 1
				hitIt += 1 if struck else 0
				fellFirst += 1 if struck and not b.alive else 0
				holed += 1 if struck and b.alive and WorldBrunt.holed(b) and WorldStructures.stage(b) == 2 else 0
				other += others
				if landX >= 0.0:
					down += 1
					var dir: float = float(plan.ux)
					var past: float = SimWrap.sdx(WorldBrunt.farEdgeAt(b, dir, b.z), landX) * dir
					worstPast = maxf(worstPast, past)
					if past <= BH + 25.0:
						inside += 1
				crater += 1 if cratered else 0
				if struck:
					entered += 1
					left_ += 1 if wasOut else 0
					landedIn += 1 if atStreet == 1 else 0
				hashes.append(SimHash.stateHash(Sf).values())
				if struck and b.alive:   # a second send into the holed house, in the same match
					_put(Sf, spot)
					var again = WorldBrunt.aimDown(Sf, A, D, b, force, SimForms.launchMul(Sf, A))
					if again != null:
						second += 1
						DirLaunch.doLaunch(Sf, A, D, again, force, false)
						for t in range(240):
							Sf.out.fx.clear()
							SimCore.step(Sf, [null, null])
							if not b.alive:
								break
						secondDown += 0 if b.alive else 1
				var St: SimState = _match()   # the same send by a sender at tier 3: one body brings it down
				_put(St, spot)
				St.fighters[0].tier = 3.0
				var bt = St.buildings[plans[k][1]]
				var ft: float = SimPower.sendForce(St, St.fighters[0], 1800.0, "koFallback")
				var pt = WorldBrunt.aimDown(St, St.fighters[0], St.fighters[1], bt, ft, SimForms.launchMul(St, St.fighters[0]))
				if pt != null:
					strong += 1
					DirLaunch.doLaunch(St, St.fighters[0], St.fighters[1], pt, ft, false)
					for t in range(240):
						St.out.fx.clear()
						SimCore.step(St, [null, null])
						if not bt.alive:
							break
					strongDown += 0 if bt.alive else 1
				SimCore.dispose(St)
			else:
				var h: Array = SimHash.stateHash(Sf).values()
				if hashes.is_empty() or str(hashes.pop_front()) != str(h):
					ok(false, "the same send twice gives the same state")
					hashes.clear()
			SimCore.dispose(Sf)
	ok(flown >= 20 and hitIt == flown, "the planned house is struck: %d of %d" % [hitIt, flown])
	ok(fellFirst == 0 and holed == flown, "at base tier the first send holes it, standing, a part gone: %d of %d holed, %d brought down" % [holed, flown, fellFirst])
	ok(second > 0 and secondDown == second, "the next send brings it down: %d of %d" % [secondDown, second])
	ok(strong > 0 and strongDown == strong, "from tier 3 one body brings it down: %d of %d" % [strongDown, strong])
	ok(other == 0, "no other building struck on the way: %d" % other)
	ok(down == flown and inside == flown, "he meets the street inside or a bh past the house: %d of %d down, %d inside (worst %.0f units past the far wall)" % [down, flown, inside, worstPast])
	ok(crater >= int(ceil(0.9 * flown)), "a crater at the street: %d of %d" % [crater, flown])
	ok(entered >= 20 and left_ == 0 and landedIn == entered, "he keeps the house's depth from the roof to the street: %d of %d left it on the way (worst %.0f units outside), %d inside it at the first contact" % [left_, entered, worstOut, landedIn])
	var front: Dictionary = _frontSends(8)
	ok(front.flown >= 4 and front.out == 0 and front.landed == front.flown, "the same into houses in front of the line (rulings section 6's allowance): %d flown, %d left the depth, %d inside it at the street" % [front.flown, front.out, front.landed])

	print("the start")
	var Sa: SimState = _match()
	var before: Array = SimHash.stateHash(Sa).values()
	var st: Dictionary = WorldBrunt.roofStart(Sa, Sa.fighters[0].x)
	ok(bool(st.ok) and int(st.houses) >= 10 and int(st.sends) >= 1 and not st.small, "a start with %d houses in roof reach, %d with a send (place %d), %.0f units from the seat" % [st.houses, st.sends, st.place, absf(SimWrap.sdx(Sa.fighters[0].x, st.x))])
	ok(str(SimHash.stateHash(Sa).values()) == str(before), "asking changes nothing")
	_put(Sa, [st.x, WorldTerrain.groundY(Sa, st.x) + float(WorldBrunt.roofCfg().startUpBh) * BH, 0])
	Sa.fighters[1].x = st.x
	var there: int = WorldBrunt.roofCandidates(Sa, Sa.fighters[1]).size()
	ok(there == int(st.houses), "roofCandidates counts the same houses there: %d" % there)
	var near: int = 0   # the start town as a fight uses it: the pair standing at the spot and a few bh along it, either way. The cap limits a send, not the start (Game Design), so the spot itself may have its houses beyond the box.
	var places: int = 0
	for off in [-1500.0, -750.0, 0.0, 750.0, 1500.0]:
		var px: float = SimWrap.wrap(st.x + off)
		_put(Sa, [px, WorldTerrain.groundY(Sa, px) + float(WorldBrunt.roofCfg().startUpBh) * BH, 0])
		var here: int = 0
		for face in [-1.0, 1.0]:
			Sa.fighters[0].face = face
			Sa.fighters[0].x = SimWrap.wrap(px - face * 150.0)
			Sa.fighters[1].x = px
			for bi in WorldBrunt.roofCandidates(Sa, Sa.fighters[1], Sa.fighters[0]):
				if WorldBrunt.aimDown(Sa, Sa.fighters[0], Sa.fighters[1], Sa.buildings[bi], SimPower.sendForce(Sa, Sa.fighters[0], 1800.0, "koFallback"), 1.0) != null:
					here += 1
		near += here
		places += 1 if here > 0 else 0
	ok(places >= 2, "along the start town, %d of 5 places 750 units apart have a house inside the box with a plan (%d houses in all)" % [places, near])

	print("the start on each planet of the game's pool (landing 3)")
	for planet in [7, 12, 3, 13, 17]:
		var Sp: SimState = SimCore.createSim()
		SimCore.newMatch(Sp, 7, {"p1": false, "p2": false}, {"planet": planet, "touch": 3, "planetGen": 3, "power": true, "intro": false, "horde": false})
		var t0: int = Time.get_ticks_usec()
		var sp: Dictionary = WorldBrunt.roofStart(Sp, Sp.fighters[0].x)
		var ms: float = (Time.get_ticks_usec() - t0) / 1000.0
		ok(bool(sp.ok) and int(sp.houses) >= 10 and int(sp.sends) >= 1, "planet %d: %d houses in roof reach, %d with a send, %.0f units away (%.0f ms)" % [planet, sp.houses, sp.sends, absf(SimWrap.sdx(Sp.fighters[0].x, sp.x)), ms])
		SimCore.dispose(Sp)
	print("ROOFSEND: %d check(s) failed" % bad)
	end_check(1 if bad > 0 else 0)
