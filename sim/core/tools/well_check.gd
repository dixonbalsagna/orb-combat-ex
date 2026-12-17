extends SceneTree
## The gravity well's core (sim/core/well.gd): godot --headless --path . --script res://sim/core/tools/well_check.gd
## The data and its sizes (tier, heft, charge, the cap), the snap's speed by level, the switch (off is the same as no word of
## it; on, the state and the draw's arm are hashed and the data is in the replay's key), the zones and their hysteresis, the
## draw's three arms (in silence, capped, off), the knock-back latch and the director's charge, the latch through a capped or
## committed snap (with Encounter's snap park), and with the well on: two runs, a rollback and a recorded replay for each arm.

var fails: int = 0


func ok(c: bool, what: String) -> void:
	if not c:
		fails += 1
		print("FAIL  " + what)


## Two human fighters, sep apart at one height, still, the well on.
func _mk(sep: float, more: Dictionary = {}) -> SimState:
	var S := SimCore.createSim()
	var su: Dictionary = {"well": true, "intro": false, "horde": false}   # one on one, as written: in Orb's state the data's default is a Pile-On
	su.merge(more, true)
	SimCore.newMatch(S, 77, {"p1": false, "p2": false}, su)
	var a = S.fighters[0]
	var b = S.fighters[1]
	a.x = 3000.0
	b.x = SimWrap.wrap(3000.0 + sep)
	a.y = 2500.0
	b.y = 2500.0
	for f in [a, b]:
		f.vx = 0.0
		f.vy = 0.0
	return S


func _gap(S: SimState) -> float:
	return absf(SimWrap.sdx(S.fighters[0].x, S.fighters[1].x))


## One tick with these sticks (hands off otherwise).
func _step(S: SimState, mx0: float = 0.0, mx1: float = 0.0, guard0: bool = false) -> void:
	var i0 := SimIntent.new()
	i0.mx = mx0
	i0.guard = guard0
	var i1 := SimIntent.new()
	i1.mx = mx1
	SimCore.step(S, [i0, i1])
	S.out.fx.clear()
	S.out.feed.clear()


func _data() -> void:
	ok(SimWell.errors().is_empty(), "well.json loads: " + str(SimWell.errors()))
	print("the well's switch in the data: %s (main's is off; Orb's state turns it on, the trial row)" % ("on" if SimWell.enabled() else "off"))
	ok(SimWell.drawArm({}) == SimWell.DRAW_REST and SimWell.drawArm({"wellDraw": "capped"}) == SimWell.DRAW_CAPPED \
		and SimWell.drawArm({"wellDraw": "off"}) == SimWell.DRAW_OFF and SimWell.drawArm({"wellDraw": "nonsense"}) == SimWell.DRAW_REST,
		"the draw's arms: the data's \"rest\", a setup's \"capped\" and \"off\", and an unknown name reads the data's")
	var S := _mk(900.0)
	var a = S.fighters[0]
	var want: Array = [937.5, 1031.25, 1125.0, 1218.75]   # 12.5 bh x (1 + 0.1 x (tier - 1))
	for t in range(4):
		a.tier = float(t + 1)
		ok(absf(SimWell.radius(S, a) - want[t]) < 1.0e-6, "tier %d's well: %.2f against %.2f" % [t + 1, SimWell.radius(S, a), want[t]])
	a.tier = 1.0
	a.wel.chg = 30
	ok(absf(SimWell.radius(S, a) - 1171.875) < 1.0e-6, "a full charge at tier 1: 15.6 bh (%.1f)" % SimWell.radius(S, a))
	a.wel.chg = 15
	ok(absf(SimWell.radius(S, a) - 937.5 * 1.125) < 1.0e-6, "half a charge: half the growth (%.1f)" % SimWell.radius(S, a))
	a.wel.chg = 30
	a.tier = 4.0
	ok(SimWell.radius(S, a) == 1500.0, "a full charge at tier 4 is held at the cap, 20 bh (%.1f)" % SimWell.radius(S, a))
	a.tier = 1.0
	a.wel.chg = 0
	ok(SimWell.heft(S, a) == 100.0, "heft with forms off: the base, 100")
	SimCore.dispose(S)
	# heft: base plus a step a form, with forms on (the Protagonist has his own steps)
	var F := _mk(900.0, {"forms": true})
	var p = null
	for f in F.fighters:
		if SimForms.has(F, f):
			p = f
	ok(p != null, "a match with forms on has a fighter with his own steps")
	if p != null:
		var hw: Array = [[0, 937.5], [1, 937.5 * sqrt(1.25)], [2, 937.5 * sqrt(1.5)], [3, 937.5 * sqrt(1.75)]]
		var got: Array = []
		for row in hw:
			p.form.step = int(row[0])
			p.tier = 1.0
			ok(SimWell.heft(F, p) == 100.0 + 25.0 * float(row[0]) and absf(SimWell.radius(F, p) - float(row[1])) < 1.0e-6,
				"heft at form step %d: %.0f, a %.1f well (want %.1f)" % [row[0], SimWell.heft(F, p), SimWell.radius(F, p), row[1]])
			got.append("%.2f bh" % (SimWell.radius(F, p) / 75.0))
		p.form.step = 0
		print("well: tier 1 by form step (heft 100, 125, 150, 175): %s" % str(got))
	SimCore.dispose(F)
	# the snap's speed (S2's ruling 1, Encounter's to fly): the faster of 4,000 and flat out for the level
	var P := _mk(900.0)
	var b = P.fighters[0]
	var row2: Array = []
	for t in range(4):
		b.tier = float(t + 1)
		b.power = 0.0
		var fl: float = SimPower.flatFor(P, b)
		ok(absf(fl - P.powerFlat * SimDetMath.pow(SimPower.flatGrowth, SimPower.level(b)) * b.spd) < 1.0e-9, "flatFor reads the level")
		row2.append(roundi(maxf(float(SimWell.cfg().snap.floorSpeed), fl)))
	b.tier = 1.0
	ok(row2[1] >= row2[0] and row2[2] >= row2[1] and row2[3] >= row2[2] and row2[3] > row2[0], "the snap's speed rises with tier: %s" % str(row2))
	print("well: the snap's speed by tier (power 0, flat out %.0f): %s" % [P.powerFlat, str(row2)])
	var sn: Dictionary = SimWell.cfg().snap
	ok(sn.get("enabled") == true and float(sn.get("trackMax", -1.0)) == 1.5 and float(sn.get("missSlackBh", -1.0)) == 0.5 and float(sn.get("maxStepBh", -1.0)) == 3.0,
		"the snap's numbers for Encounter: enabled, trackMax 1.5, missSlackBh 0.5, maxStepBh 3 (%s)" % str(sn))
	SimCore.dispose(P)


func _run(setup_: Dictionary, ticks: int, rollAt: int = -1) -> Dictionary:
	var S := SimCore.createSim()
	var su: Dictionary = {"intro": false, "horde": false}
	su.merge(setup_, true)
	SimCore.newMatch(S, 12345, {"p1": true, "p2": true}, su)
	var snap: NetSnapshot = null
	var at: Array = []
	var inT: int = 0
	var drawn: int = 0
	for t in range(ticks):
		if t == rollAt:
			snap = NetSnapshot.take(S)
		SimCore.step(S)
		if rollAt >= 0 and t >= rollAt:
			at.append(SimHash.stateHash(S).gameplay)
		if S.wellOn:
			if S.fighters[0].wel.zone == SimWell.IN:
				inT += 1
			if S.fighters[0].wel.dx != 0 or S.fighters[1].wel.dx != 0:
				drawn += 1
		S.out.fx.clear()
		S.out.feed.clear()
	var bad: int = 0
	if rollAt >= 0:
		NetSnapshot.restore(S, snap)
		for t in range(rollAt, ticks):
			SimCore.step(S)
			if SimHash.stateHash(S).gameplay != at[t - rollAt]:
				bad += 1
			S.out.fx.clear()
			S.out.feed.clear()
	var h: String = SimHash.stateHash(S).gameplay
	var on: bool = S.wellOn
	var w = S.fighters[0].wel
	SimCore.dispose(S)
	return {"h": h, "bad": bad, "on": on, "wel": w, "in": inT, "drawn": drawn}


func _switch() -> void:
	var dataOn: bool = SimWell.enabled()
	SimWell.on_ = false   # the data's switch held off, as on main (Orb's state turns it on): a match that says nothing follows it
	var off: Dictionary = _run({"well": false}, 600)
	var dflt: Dictionary = _run({}, 600)
	ok(off.h == dflt.h and off.wel == null and dflt.wel == null, "off: the same as a match with no word of it, and no well state")
	var off2: Dictionary = _run({"well": false, "wellDraw": "capped"}, 600)
	ok(off2.h == dflt.h, "off: a draw arm named with the well off changes nothing")
	var on: Dictionary = _run({"well": true}, 600)
	ok(on.on and on.wel != null, "on: each fighter has a well")
	SimWell.on_ = true
	var dOn: Dictionary = _run({}, 600)
	SimWell.on_ = false
	ok(dOn.on and dOn.h == on.h, "with the data's switch on, a match that says nothing is the same as one that names it on")
	print("well: AI against AI, 600 ticks, ticks the first slot stood in the rival's well: %d" % on["in"])
	var S := _mk(900.0)
	_step(S)
	var h0: String = SimHash.stateHash(S).gameplay
	S.fighters[1].wel.quiet += 1
	ok(SimHash.stateHash(S).gameplay != h0, "the well's state is in the gameplay hash")
	S.fighters[1].wel.quiet -= 1
	S.wellDraw = SimWell.DRAW_CAPPED
	ok(SimHash.stateHash(S).gameplay != h0, "... and the draw's arm")
	SimCore.dispose(S)
	ok(SimReplay.dataHash({"well": true}) != SimReplay.dataHash({"well": false}), "the replay's key folds well.json with the well on")
	ok(SimReplay.dataHash({"well": false}) == SimReplay.dataHash({}), "... and not with it off")
	SimWell.on_ = dataOn


func _zones() -> void:
	for row in [[900.0, SimWell.IN], [1050.0, SimWell.EDGE], [1250.0, SimWell.OUT]]:
		var S := _mk(row[0], {"wellDraw": "off"})
		_step(S)
		ok(S.fighters[0].wel.zone == row[1] and S.fighters[1].wel.zone == row[1], "at %.0f units, tier 1 against tier 1: zone %d (want %d)" % [row[0], S.fighters[0].wel.zone, row[1]])
		ok(SimWell.zoneNow(S, S.fighters[0], S.fighters[1]) == row[1], "... and zoneNow reads it straight from the distance")
		SimCore.dispose(S)
	# a bigger well reaches the smaller fighter first; the bigger one stands on the small well's edge
	var B := _mk(1100.0, {"wellDraw": "off"})
	B.fighters[1].tier = 4.0
	_step(B)
	ok(B.fighters[0].wel.zone == SimWell.IN and B.fighters[1].wel.zone == SimWell.EDGE, "tier 1 at 14.7 bh from tier 4: the small one inside the big well (%d), the big one on the small well's edge (%d)" % [B.fighters[0].wel.zone, B.fighters[1].wel.zone])
	ok(B.fighters[1].wel.r == 1219 and B.fighters[0].wel.r == 938, "each well's radius is written whole (%d, %d)" % [B.fighters[0].wel.r, B.fighters[1].wel.r])
	SimWell.cfg().zones.either = true
	_step(B)
	ok(B.fighters[1].wel.zone == SimWell.IN, "zones.either: either inside the other's well and both fight close")
	SimWell.cfg().zones.either = false
	SimCore.dispose(B)
	# hysteresis: inside at 12.5 bh + 0.2 stays inside; from the edge band it isn't inside until 0.25 bh in
	var H := _mk(937.5 + 15.0, {"wellDraw": "off"})
	H.fighters[0].wel.zone = SimWell.IN
	H.fighters[1].wel.zone = SimWell.EDGE
	_step(H)
	ok(H.fighters[0].wel.zone == SimWell.IN and H.fighters[1].wel.zone == SimWell.EDGE, "hysteresis: 0.2 bh past the edge, inside stays inside and the edge band stays the edge band")
	SimCore.dispose(H)
	# the seam: the same gap across the planet's wrap reads the same
	var Wp := _mk(900.0, {"wellDraw": "off"})
	Wp.fighters[0].x = SimWrap.wrap(-450.0)
	Wp.fighters[1].x = SimWrap.wrap(450.0)
	_step(Wp)
	ok(Wp.fighters[0].wel.zone == SimWell.IN and Wp.fighters[1].wel.zone == SimWell.IN, "across the seam, 12 bh apart: both inside (shortest arc)")
	SimCore.dispose(Wp)
	# mirror: the slots swapped, the zones swap
	var M1 := _mk(1200.0, {"wellDraw": "off"})
	M1.fighters[0].tier = 4.0
	_step(M1)
	var z1: Array = [M1.fighters[0].wel.zone, M1.fighters[1].wel.zone]
	SimCore.dispose(M1)
	var M2 := _mk(1200.0, {"wellDraw": "off"})
	M2.fighters[1].tier = 4.0
	_step(M2)
	ok(z1 == [M2.fighters[1].wel.zone, M2.fighters[0].wel.zone], "the zones mirror with the slots swapped: %s" % str(z1))
	SimCore.dispose(M2)


func _drawRest() -> void:
	var S := _mk(10.0 * 75.0)
	ok(S.wellDraw == SimWell.DRAW_REST, "the default arm is the draw in silence")
	var g0: float = _gap(S)
	var cap: float = 0.25 * SimFighter.flightSpeed(S, S.fighters[0], false)
	var most: float = 0.0
	for t in range(11):
		_step(S)
	ok(S.fighters[0].wel.quiet >= 1 and S.fighters[0].wel.quiet <= 12, "silence counts up, to quietTicks (%d after 11 ticks)" % S.fighters[0].wel.quiet)
	for t in range(60):
		var x0: float = S.fighters[0].x
		_step(S)
		most = maxf(most, absf(SimWrap.sdx(x0, S.fighters[0].x)) * 60.0)
	ok(_gap(S) < g0, "two who let go inside a well drift together: %.0f to %.0f" % [g0, _gap(S)])
	ok(most <= cap + 1.0e-6, "the draw is at most a quarter of plain flight: %.1f against %.1f" % [most, cap])
	for t in range(1800):
		_step(S)
	ok(_gap(S) >= 2.5 * 75.0 - 1.0e-6, "the draw stops short of 2.5 bh: the gap is %.1f" % _gap(S))
	print("well: rest: two who let go at 10 bh are %.2f bh apart after 31 s; the fastest draw was %.1f a second (cap %.1f)" % [_gap(S) / 75.0, most, cap])
	SimCore.dispose(S)
	# the stick ends it on the tick
	var T := _mk(10.0 * 75.0)
	for t in range(30):
		_step(T)
	_step(T, 0.2)
	ok(T.fighters[0].wel.dx == 0 and T.fighters[0].wel.quiet == 0, "a held stick: no draw on that tick (dx %d, quiet %d)" % [T.fighters[0].wel.dx, T.fighters[0].wel.quiet])
	ok(T.fighters[1].wel.dx != 0, "... while the rival, silent, is still drawn")
	_step(T, 0.0, 0.0, true)
	ok(T.fighters[0].wel.dx == 0, "hands on the guard: no draw")
	SimCore.dispose(T)
	# the latch: after something else moves him, no draw for either until his own input
	var L := _mk(10.0 * 75.0)
	for t in range(30):
		_step(L)
	SimWell.sent(L.fighters[1])
	for t in range(30):
		_step(L)
	ok(L.fighters[0].wel.dx == 0 and L.fighters[1].wel.dx == 0, "after a knock-back: no draw on him or on the one who sent him")
	_step(L, 0.0, 0.5)
	for t in range(20):
		_step(L)
	ok(L.fighters[1].wel.own == 1 and L.fighters[0].wel.dx != 0 and L.fighters[1].wel.dx != 0, "... until his own input, then both are drawn again")
	SimCore.dispose(L)
	# outside the well, nothing
	var F := _mk(14.0 * 75.0)
	for t in range(30):
		_step(F)
	ok(F.fighters[0].wel.dx == 0 and F.fighters[1].wel.dx == 0, "outside the well (14 bh at tier 1): no draw")
	SimCore.dispose(F)


func _drawCapped() -> void:
	var S := _mk(8.0 * 75.0, {"wellDraw": "capped"})
	_step(S, -1.0, -1.0)   # the first slot holds away from the rival (on its right); the second holds toward
	var toward: float = absf(float(S.fighters[1].wel.dx)) / SimFighter.flightSpeed(S, S.fighters[1], false)   # each against his own plain flight: the fighters' speeds differ
	var away: float = absf(float(S.fighters[0].wel.dx)) / SimFighter.flightSpeed(S, S.fighters[0], false)
	ok(away > 0.0 and toward > 0.0 and absf(away * 2.0 - toward) <= 0.01 * toward, "the capped arm: on with the stick held, halved on a fighter holding away (%.4f against %.4f of his flight)" % [away / 16.0, toward / 16.0])
	SimCore.dispose(S)


## Draw 0 (Research's third arm): nobody is moved, and the zones are still written for the snap.
func _drawOff() -> void:
	var S := _mk(10.0 * 75.0, {"wellDraw": "off"})
	var g0: float = _gap(S)
	var any: int = 0
	for t in range(240):
		_step(S)
		if S.fighters[0].wel.dx != 0 or S.fighters[1].wel.dx != 0 or S.fighters[0].wel.dy != 0 or S.fighters[1].wel.dy != 0:
			any += 1
	ok(any == 0 and absf(_gap(S) - g0) < 1.0e-9, "draw 0: two who let go at 10 bh are not moved (%d ticks drawn, gap %.1f to %.1f)" % [any, g0, _gap(S)])
	ok(S.fighters[0].wel.zone == SimWell.IN and S.fighters[1].wel.zone == SimWell.IN, "... and the zones are still written")
	SimCore.dispose(S)


## The director's charge (SimWell.charged): his well swells from the next tick, over chargeRiseTicks, and falls over chargeFallTicks.
func _charge() -> void:
	var S := _mk(14.0 * 75.0, {"wellDraw": "off"})
	_step(S)
	var r0: int = S.fighters[0].wel.r
	for t in range(30):
		SimWell.charged(S.fighters[0])
		_step(S)
	ok(S.fighters[0].wel.chg == 30 and S.fighters[0].wel.r == roundi(937.5 * 1.25), "a director's charge held 30 ticks: full, a %d well (from %d)" % [S.fighters[0].wel.r, r0])
	ok(S.fighters[1].wel.chg == 0, "... and only his")
	for t in range(15):
		_step(S)
	ok(S.fighters[0].wel.chg == 0 and S.fighters[0].wel.r == r0, "... falling back in 15 ticks once it stops (chg %d)" % S.fighters[0].wel.chg)
	SimCore.dispose(S)
	var N := SimCore.createSim()
	SimCore.newMatch(N, 77, {"p1": false, "p2": false}, {"well": false, "intro": false, "horde": false})
	SimWell.charged(N.fighters[0])
	SimWell.sent(N.fighters[0])
	ok(N.fighters[0].wel == null and SimWell.drawX(N, N.fighters[0]) == 0.0, "with the well off, the director's hooks are no-ops")
	SimCore.dispose(N)


## The defender while the rival's approach flies (a snap, once Encounter builds it on top): in silence, no draw on either
## fighter from the press until it arrives; the capped arm draws him to meet it unless he guards.
func _drawApproach() -> void:
	for arm in ["rest", "capped"]:
		var S := _mk(8.0 * 75.0, {"wellDraw": arm, "v2": [true, true]})   # (presses go through intent v2)
		for t in range(30):
			_step(S)
		S.dirS.cool = 0.0
		var d0 = S.fighters[0]
		var a1 = S.fighters[1]
		var x0: float = d0.x
		var i1 := SimIntent.new()
		i1.light = true
		SimCore.step(S, [SimIntent.new(), i1])
		var flying: int = 0
		var drawn: int = 0
		for t in range(60):
			if not SimDir.approaching(a1):
				break
			flying += 1
			if d0.wel.dx != 0 or d0.wel.dy != 0:
				drawn += 1
			_step(S)
		var moved: float = absf(SimWrap.sdx(x0, d0.x))
		if arm == "rest":
			ok(flying > 0 and drawn == 0 and moved < 1.0e-9, "in silence, the defender while the rival's approach flies: no draw (%d of %d ticks drawn), not moved (%.3f)" % [drawn, flying, moved])
		else:
			ok(flying > 0 and drawn > 0, "the capped arm: the defender is drawn to meet the approach (%d of %d ticks)" % [drawn, flying])
		print("well: %s: a light pressed at 8 bh, approach in hand %d ticks, the defender drawn on %d, moved %.1f" % [arm, flying, drawn, moved])
		SimCore.dispose(S)


## A capped or committed snap flies as a point rush (Encounter's snap rules), and it's his own approach, so his latch stays his.
## A tap, then hands off: through the flight, its end and 30 quiet ticks his latch never drops, no point rush flies once his
## approach has ended, and both fighters count their silence to quietTicks, so the rest arm draws again. Needs the snap park.
func _latchSnap() -> void:
	var qt: int = int(SimWell.cfg().draw.quietTicks)
	for c in [["capped, it misses", 2.5, false], ["capped, it's caught", 1.9, false], ["committed by his dodge", 1.0, true]]:
		var S := SimCore.createSim()
		SimCore.newMatch(S, 41, {"p1": false, "p2": false}, {"v2": [true, true], "intro": false, "well": true, "wellDraw": "off", "horde": false})
		var feed: Array = []
		for _k in range(5):
			_snapStep(S, null, null, feed)
		var A = S.fighters[0]
		var D = S.fighters[1]
		D.x = SimWrap.wrap(A.x + 15.0 * 75.0)
		A.y = maxf(WorldTerrain.groundY(S, A.x), WorldTerrain.groundY(S, D.x)) + 900.0
		D.y = A.y
		for f in [A, D]:
			f.vx = 0.0
			f.vy = 0.0
			f.ki = 100.0
			f.hp = 100000.0
			f.rush = null
			f.state = "free"
			f.stunTicks = 0
		_snapStep(S, null, null, feed)
		var tap := SimIntent.new()
		tap.light = true
		tap.lightHeld = true
		_snapStep(S, tap, null, feed)
		for _t in range(40):
			if A.rush != null and SimDir.approaching(A):
				break
			_snapStep(S, null, null, feed)
		var flew: bool = A.rush != null and SimDir.approaching(A)
		var dx: float = float(c[1]) * 75.0 / float(maxi(1, DirInterrupt.gi(A, DirInterrupt.APPR_LEFT)))
		var point: int = 0   # ticks his point rush flew in his approach
		var stray: int = 0   # ... and after it had ended
		var down: int = 0    # ticks his latch was down
		var dodged: bool = false
		for _t in range(200):
			if not SimDir.approaching(A) and DirBrawl.exOf(S) == null and A.state == "free" and A.rush == null:
				break
			var b = null
			if c[2] and not dodged and SimDir.approaching(A) and A.rush != null:
				b = SimIntent.new()
				b.dodge = true
				dodged = true
			_snapStep(S, null, b, feed)
			if SimDir.approaching(A) and A.rush != null:
				D.x = SimWrap.wrap(D.x + dx)   # the rival drifts while it flies (by hand)
			if A.rush != null and A.rush.tgt == null:
				if SimDir.approaching(A):
					point += 1
				else:
					stray += 1
			if A.wel.own == 0:
				down += 1
		for _t in range(30):
			_snapStep(S, null, null, feed)
			if A.wel.own == 0:
				down += 1
		var word: String = "SNAP COMMITTED" if c[2] else "SNAP CAPPED"
		var fed: bool = false
		for l in feed:
			fed = fed or String(l).find(word) >= 0
		ok(flew and fed and point > 0 and stray == 0 and down == 0 and A.wel.own == 1 and A.wel.quiet == qt and D.wel.quiet == qt,
			"a snap %s, after a tap: his latch stays his (down %d ticks), its point rush flies only in his approach (%d in it, %d after), and both fall silent again (quiet %d and %d of %d)" % [c[0], down, point, stray, A.wel.quiet, D.wel.quiet, qt])
		print("well: snap latch: %s: %s fed, a point rush for %d ticks of his approach and %d after it, his latch down %d ticks, quiet %d and %d after 30 still ticks" % [c[0], word, point, stray, down, A.wel.quiet, D.wel.quiet])
		SimCore.dispose(S)


## One tick of _latchSnap's: these intents (none: hands off), the feed kept.
func _snapStep(S: SimState, a, b, feed: Array) -> void:
	SimCore.step(S, [a if a != null else SimIntent.new(), b if b != null else SimIntent.new()])
	for l in S.out.feed:
		feed.append("%s: %s" % [str(l.tag), str(l.sub)])
	S.out.fx.clear()
	S.out.feed.clear()


## Slot order changes nothing (S2's review): a rival stunned this tick stops the silent fighter's draw from either slot.
func _drawSlots() -> void:
	for stunned in [1, 0]:
		var S := _mk(8.0 * 75.0)
		for t in range(30):
			_step(S)
		S.fighters[stunned].stunTicks = 10
		_step(S)
		var w = S.fighters[1 - stunned].wel
		ok(w.dx == 0 and w.quiet == 0, "a rival stunned this tick (slot %d): the silent fighter is not drawn (dx %d, quiet %d), whichever slot he is in" % [stunned, w.dx, w.quiet])
		SimCore.dispose(S)


## A recorded match with a human slot and the computer, replayed from its file.
func _replay(arm: String) -> Dictionary:
	var su: Dictionary = {"intro": false, "well": true, "wellDraw": arm, "horde": false}
	var R := SimCore.createSim()
	var rec := SimReplay.recorder(R, 63, {"p1": false, "p2": true}, su)
	for t in range(1800):
		var i := SimIntent.new()
		var ph: int = (t / 90) % 4   # move, let go, guard, press: the draw's silence comes and goes
		i.mx = 0.6 if ph == 0 else 0.0
		i.guard = ph == 2
		i.light = ph == 3 and t % 30 == 0
		rec.step([i, null])
		R.out.fx.clear()
		R.out.feed.clear()
	var rp: Dictionary = rec.finish()
	SimCore.dispose(R)
	return SimReplay.play(JSON.parse_string(JSON.stringify(rp)))


func _whole() -> void:
	for arm in ["rest", "capped", "off"]:
		var a1: Dictionary = _run({"well": true, "wellDraw": arm}, 1200)
		var a2: Dictionary = _run({"well": true, "wellDraw": arm}, 1200)
		ok(a1.h == a2.h, "%s: two runs with the well on are the same" % arm)
		var r: Dictionary = _run({"well": true, "wellDraw": arm}, 900, 400)
		ok(r.bad == 0, "%s: a rollback across the wells replays the same (%d ticks differ)" % [arm, r.bad])
		var rp: Dictionary = _replay(arm)
		ok(rp.ok, "%s: a recorded match replays from its file (%s at tick %d)" % [arm, rp.reason, rp.firstBadTick])
		print("well: %s, AI against AI 1,200 ticks: %d ticks the first slot stood in the rival's well, %d ticks someone was drawn" % [arm, a1["in"], a1.drawn])
	var x: Dictionary = _run({"well": true, "wellDraw": "rest"}, 1200)
	var y: Dictionary = _run({"well": true, "wellDraw": "off"}, 1200)
	ok(x.h != y.h or x.drawn == 0, "the arms differ where a draw happened")


func _init() -> void:
	_data()
	_switch()
	_zones()
	_drawRest()
	_drawCapped()
	_drawOff()
	_charge()
	_drawApproach()
	_latchSnap()
	_drawSlots()
	_whole()
	print("WELL: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)
