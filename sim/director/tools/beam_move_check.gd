extends SceneTree
## The stick beam as its own move (DirBeamMove; docs/director/beams-own-move-plan.md step 1), by scripted RB holds on idle fighters:
##   godot --headless --path . --script res://sim/director/tools/beam_move_check.gd
## - the stage count by tier and power (power-scale.md's level); the stages by the clock, capped by what he can pay; the top's price,
##   stepping down; a hold that never fires by itself
## - nobody is locked by the charge; the release pays its stage, with no 45 and no signature wait, and fires; in a brawl the brawl gives
##   way at the release; the point-blank throw-back
## - the 0.3 s gate on a target who wasn't free, and the lit hand refused past its wait
## - a beam's hold armoured from its first tick; the beam's length by stage
## - stickOnly (Orb, 11-01): a face signature press fires no beam in a duel, and the computer's signature is its stick hold to the top
## - with the switch off, the stick's beam is the signature's request, as it was
## - a held stick beam keeps its charge when an exchange its fighter is the attacker of ends, and its let-go fires the beam, not the
##   quick blast (the bug of 2026-12-21: DirExchange.endEx dropped it); with the charge dropped by hand, the let-go is the quick
## Ends on the verdict line.

var failed: int = 0
var _cues: Array = []


func _init() -> void:
	DirBeamSpace.setForce(0)   # its rows are the beam without the trial (beam_trial_check has the trial)
	WorldPin.arena()   # (GW1b follow-up) its rows were written for the hand-made arena; on the planet the stand-off shove met a wall on any rising ground, a real fault parked on its own (docs/director/pending/beam-standoff-planet/)
	DirStick.setForce(1)
	DirBeamPlay.setFrontForce(1)
	DirBeamMove.setForce(1)
	_counts()
	_stages()
	_afford()
	_top()
	_free()
	_refillStrike()
	_brawl()
	_gate()
	_late()
	_armour()
	_stickOnly()
	_lastStand()
	_exchangeEnd()
	DirBeamMove.setForce(0)
	_off()
	DirBeamMove.setForce(-1)
	_switchCache()
	DirBeamPlay.setFrontForce(-1)
	DirStick.setForce(-1)
	print("BEAM MOVE: %d check(s) failed" % failed)
	quit(1 if failed > 0 else 0)


func _expect(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		failed += 1


func _fresh(gap: float, ki: float = 100.0) -> SimState:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 11, {"p1": false, "p2": false}, {"intro": false, "horde": false})
	for f in S.fighters:
		f.ai = null
		f.act.v2 = true
		f.hp = 100000.0
		f.ki = 100.0
	S.fighters[0].ki = ki
	S.fighters[1].x = SimWrap.wrap(S.fighters[0].x + gap)
	S.fighters[1].y = S.fighters[0].y
	S.out.fx.clear()
	for _k in range(30):
		_step(S)   # long enough that both have been free 0.3 s
	return S


func _step(S: SimState, a: SimIntent = null, b: SimIntent = null) -> void:
	SimCore.step(S, [a if a != null else SimIntent.new(), b if b != null else SimIntent.new()])
	for e in S.out.fx:
		if e.type == "cue":
			_cues.append([S.tick, String(e.kind), String(e.text), String(e.source), int(e.actor)])
	S.out.fx.clear()
	S.out.feed.clear()


func _rb(start: bool, release: bool, held: bool, lvl: int = 0) -> SimIntent:
	var i := SimIntent.new()
	i.rsStart = start
	i.rsRelease = release
	i.rsHeld = held
	i.rsDir = SimStrikeRead.RIGHT
	i.rsLevel = lvl
	i.rsMask = DirStick.RB
	i.stanceMask = DirStick.RB
	return i


## Holds RB and the stick for n live ticks (the start is the first); b: the other's intent each tick, or null.
func _hold(S: SimState, n: int, b = null) -> void:
	_step(S, _rb(true, false, true), b)
	for _k in range(n - 1):
		_step(S, _rb(false, false, true), b)


func _release(S: SimState) -> void:
	_step(S, _rb(false, true, false, 3))


func _count(kind: String, text: String = "") -> int:
	var n: int = 0
	for c in _cues:
		if c[1] == kind and (text == "" or c[2] == text or c[3] == text):
			n += 1
	return n


func _counts() -> void:
	var S := _fresh(800.0)
	var A = S.fighters[0]
	var rows: Array = [[1.0, 0.0, 2], [1.0, 100.0, 3], [2.0, 35.0, 3], [3.0, 65.0, 5], [4.0, 100.0, 6], [4.0, 0.0, 5]]
	var ok: bool = true
	var got: Array = []
	for r in rows:
		A.tier = float(r[0])
		A.power = float(r[1])
		got.append(DirBeamMove.stageCount(A))
		ok = ok and DirBeamMove.stageCount(A) == int(r[2])
	_expect(ok, "the stage count by tier and power, 2 + round(4 x level): %s (base 2, base at full power 3, tier 2 at 35%% 3, tier 3 at 65%% 5, the top 6)" % str(got))
	SimCore.dispose(S)


func _stages() -> void:
	_cues.clear()
	var S := _fresh(1200.0)
	var A = S.fighters[0]
	var D = S.fighters[1]
	A.tier = 4.0
	A.power = 100.0
	_hold(S, 125)
	var ups: Array = []
	for c in _cues:
		if c[1] == "stick_stage":
			ups.append(int(c[2]))
	var locked: bool = D.state != "free" or (S.dirS.ex != null)
	_expect(ups == [1, 2, 3, 4, 5, 6] and DirBeamMove.stage(A) == 6, "a top fighter's hold climbs six stages by the clock (12 to 120 ticks): %s" % str(ups))
	_expect(not locked, "nobody is locked while he charges: no exchange, his rival is free (%s)" % D.state)
	var ki0: float = A.ki
	var tick0: int = S.tick
	_release(S)
	var paid: float = ki0 - A.ki
	var started: bool = S.dirS.ex != null and S.dirS.ex.kind == "sig" and S.dirS.ex.A == A
	var fireAt: int = -1
	for _k in range(40):
		_step(S)
		if fireAt < 0 and _count("beam_fire") > 0:
			fireAt = S.tick
	_expect(started and absf(paid - 50.0) < 0.1 and A.sigReadyT <= 0.0, "the release starts the beam's exchange at once, for stage 6's 50 (paid %.1f), with no signature wait (ready at %.2f)" % [paid, A.sigReadyT])
	_expect(fireAt > 0 and fireAt - tick0 <= int(DirBeamPlay.frontCfg().releaseTell) + 2, "it fires on the release: %d ticks after it" % (fireAt - tick0))
	_expect(absf(DirBeamMove.hitDamage(A, 230.0) - 345.6) < 0.01 and absf(DirBeamMove.hitDamage(A, 200.0) - 300.52) < 0.01, "stage 6's hit is 96 x 3.6 = %.1f, its guarded hit the same share of the guard's (%.1f)" % [DirBeamMove.hitDamage(A, 230.0), DirBeamMove.hitDamage(A, 200.0)])
	SimCore.dispose(S)


func _afford() -> void:
	_cues.clear()
	var S := _fresh(1200.0, 25.0)
	var A = S.fighters[0]
	A.tier = 4.0
	A.power = 100.0
	_hold(S, 47)
	_expect(DirBeamMove.stage(A) == 2 and A.ki < 32.0 and _count("stick_stage", "capped") == 1, "with %.1f energy, under stage 3's 32, the stages stop at 2 as the clock reaches 3, told once: stage %d, told %d" % [A.ki, DirBeamMove.stage(A), _count("stick_stage", "capped")])
	SimCore.dispose(S)


func _top() -> void:
	# The top's price, against a twin holding with the move off (energy refills 5 a second while he's free, on both).
	var spent: Array = []
	for force in [1, 0]:
		_cues.clear()
		DirBeamMove.setForce(force)
		var S := _fresh(1200.0, 30.0)
		var A = S.fighters[0]
		A.tier = 1.0
		A.power = 0.0
		_hold(S, 29)
		var ki0: float = A.ki
		_hold_on(S, 60)
		spent.append(ki0 - A.ki)
		if force == 1:
			var st0: int = DirBeamMove.stage(A)
			A.ki = 19.5   # under the top's 20
			_hold_on(S, 1)
			var down: int = DirBeamMove.stage(A)
			_hold_on(S, 300)
			_expect(st0 == 2 and down == 1, "at the top (2 of 2) with less than its price, it steps down a stage: %d to %d" % [st0, down])
			_expect(DirStick._g(A, DirStick.ST_ON) == 3 and _count("beam_fire") == 0, "held for 6 s, it never fires by itself")
		SimCore.dispose(S)
	DirBeamMove.setForce(1)
	_expect(absf(float(spent[0]) - 4.0) < 0.01 and float(spent[1]) < -4.0, "a second at the top costs 4, with no refill while he holds it (%.2f); the same hold without the move refills (%.2f)" % [spent[0], spent[1]])


func _refillStrike() -> void:
	# A plain strike's hold doesn't refill either, from the press to the release (Game Design, playable-build.md section 2).
	var got: Array = []
	for force in [1, 0]:
		DirBeamMove.setForce(force)
		DirBeamMove.setStrikeForce(0)   # the plain hold's stages off (the page turns them on: their top drains): this is the move's refill rule
		var S := _fresh(58.0, 60.0)
		var A = S.fighters[0]
		var light := SimIntent.new()
		light.light = true
		_step(S, light)
		for _k in range(8):
			_step(S)
		var w := SimIntent.new()
		w.rsStart = true
		w.rsHeld = true
		w.rsDir = SimStrikeRead.RIGHT
		_step(S, w)
		var ki0: float = A.ki
		for _k in range(40):
			var h := SimIntent.new()
			h.rsHeld = true
			h.rsDir = SimStrikeRead.RIGHT
			_step(S, h)
		got.append(A.ki - ki0)
		SimCore.dispose(S)
	DirBeamMove.setForce(1)
	DirBeamMove.setStrikeForce(-1)
	_expect(absf(float(got[0])) < 0.001 and float(got[1]) > 2.0, "a plain strike's hold doesn't refill with the move on (%+.2f in 40 ticks), and does off (%+.2f)" % [got[0], got[1]])


func _hold_on(S: SimState, n: int) -> void:
	for _k in range(n):
		_step(S, _rb(false, false, true))


func _free() -> void:
	# His rival can still hit him, guard and move while he charges: a light starts the brawl on him.
	_cues.clear()
	var S := _fresh(58.0)
	var A = S.fighters[0]
	var D = S.fighters[1]
	var light := SimIntent.new()
	light.light = true
	_hold(S, 20)
	_step(S, _rb(false, false, true), light)
	for _k in range(10):
		_step(S, _rb(false, false, true))
	var ex = S.dirS.ex
	_expect(ex != null and DirBrawl.isBrawl(ex) and ex.A == D, "his rival's light starts a brawl on the charger: he isn't locked out of it")
	SimCore.dispose(S)


func _brawl() -> void:
	_cues.clear()
	var S := _fresh(58.0)
	var A = S.fighters[0]
	var D = S.fighters[1]
	var light := SimIntent.new()
	light.light = true
	_step(S, light)
	for _k in range(8):
		_step(S)
	var inBrawl: bool = S.dirS.ex != null and DirBrawl.isBrawl(S.dirS.ex)
	_hold(S, 40)
	var stillBrawl: bool = S.dirS.ex != null and DirBrawl.isBrawl(S.dirS.ex)
	var x0: float = SimWrap.sdx(A.x, D.x)
	_release(S)
	var beam: bool = S.dirS.ex != null and S.dirS.ex.kind == "sig"
	for _k in range(30):
		_step(S)
	var x1: float = SimWrap.sdx(A.x, D.x)
	_expect(inBrawl and stillBrawl, "in a brawl the charge doesn't end the brawl")
	_expect(beam, "the release ends the brawl and starts the beam's exchange (point blank)")
	_expect(_count("beam_shove") >= 1 and absf(x1) > absf(x0) + 100.0 and signf(x1) == signf(x0), "the firing throws him back the way he already was, never through: %.0f to %.0f" % [x0, x1])
	SimCore.dispose(S)


func _gate() -> void:
	_cues.clear()
	var S := _fresh(1200.0)
	var A = S.fighters[0]
	var D = S.fighters[1]
	_hold(S, 40)
	D.stunTicks = 10   # something holds him: not free to act
	var t0: int = S.tick
	_release(S)
	var fireStart: int = -1
	for _k in range(60):
		if fireStart < 0 and S.dirS.ex != null and S.dirS.ex.kind == "sig":
			fireStart = S.tick
		_step(S)
	var freeAt: int = t0 + 10
	_expect(fireStart > 0 and fireStart - freeAt >= int(DirBeamMove.cfg().freeTicks) - 1 and fireStart - freeAt <= int(DirBeamMove.cfg().freeTicks) + 3, "a target held when the release came: the lit hand waits till he's been free 0.3 s (fired %d ticks after he was free)" % (fireStart - freeAt))
	_expect(_count("stick_refused", "soon") == 1, "and it says why as it starts waiting, once: soon (%d)" % _count("stick_refused", "soon"))
	SimCore.dispose(S)


func _late() -> void:
	_cues.clear()
	var S := _fresh(1200.0)
	var A = S.fighters[0]
	var D = S.fighters[1]
	_hold(S, 40)
	var ki0: float = A.ki
	D.stunTicks = 200
	_release(S)
	for _k in range(120):
		_step(S)
	_expect(_count("stick_refused", "late") == 1 and _count("beam_fire") == 0 and A.ki >= ki0 - 0.001, "held past its wait, it's refused and says so, and costs nothing (%d told)" % _count("stick_refused", "late"))
	SimCore.dispose(S)


func _armour() -> void:
	# Armour's own switch held off (the page turns it on as chargeArmour): the beam's hold is armoured by the move alone.
	DirStick.setArmourForce(0)
	var S := _fresh(1200.0)
	var A = S.fighters[0]
	_hold(S, 2)
	var on: bool = DirStick.armoured(S, A)
	DirBeamMove.setForce(0)
	var off: bool = DirStick.armoured(S, A)
	DirBeamMove.setForce(1)
	var aOff: bool = not DirStick.armourOn()
	DirStick.setArmourForce(-1)
	_expect(on and not off and aOff, "with armour's own switch off, a beam's hold is armoured from its first tick by the move (%s), and not without it (%s)" % [str(on), str(off)])
	SimCore.dispose(S)
	# A light on a beam's hold in a brawl, armour's switch off: the hold goes on.
	var S2 := _fresh(58.0)
	var A2 = S2.fighters[0]
	var light := SimIntent.new()
	light.light = true
	_step(S2, light)
	for _k in range(8):
		_step(S2)
	_hold(S2, 4)
	for k in range(30):
		_step(S2, _rb(false, false, true), light if k == 2 else null)
	_expect(DirStick._g(A2, DirStick.ST_ON) == 3, "a jab on a beam's hold in a brawl, armour's switch off: it holds")
	SimCore.dispose(S2)


func _off() -> void:
	_cues.clear()
	var S := _fresh(1200.0)
	var A = S.fighters[0]
	_hold(S, 40)
	var ki0: float = A.ki
	_release(S)
	var sig: bool = S.dirS.ex != null and S.dirS.ex.kind == "sig"
	_expect(sig and absf(ki0 - A.ki - 45.0) < 0.2 and A.sigReadyT > 0.0, "off, the stick's beam is the signature's request: 45 and its wait (paid %.1f)" % (ki0 - A.ki))
	SimCore.dispose(S)



## stickOnly (Orb, 2026-11-01: beams from the right stick only; rulings-2026-12-20 section 5), each against it off: (1) a player's face
## signature press (RT + B: the charging stance held) in a duel makes a beam with it off, and with it on none (beams from a face press: 0),
## and nothing is refused: RT + B is the plain B (section 7); (2) the computer still fires its signature, from its stick hold at the top stage, and never presses the
## face signature.
func _stickOnly() -> void:
	SimInputData.ensure()
	var nb = SimInputData.timing.switches.bNoBeam
	SimInputData.timing.switches.bNoBeam = false   # the pad's own rule (bNoBeam) makes a player's B a heavy first; off here, so the face press reaches the director
	var seen: Array = []
	for on in [false, true]:
		DirBeamMove.setStickOnlyForce(1 if on else 0)
		var S := _fresh(700.0)
		_cues.clear()
		var i := SimIntent.new()
		i.sig = true
		i.stanceMask = 4   # the charging stance held: RT + B is the signature, not B's heavy
		_step(S, i)
		var beam: bool = false
		for _k in range(300):
			S.fighters[0].ki = 100.0
			_step(S)
			beam = beam or S.beams.size() > 0
		seen.append([beam, _count("press_refused", "sig_stick")])
		SimCore.dispose(S)
	var edge: Array = []
	for on in [false, true]:
		DirBeamMove.setStickOnlyForce(1 if on else 0)
		var S := _fresh(700.0)
		_cues.clear()
		var j := SimIntent.new()
		j.upgrade = 2   # the Simple layouts' hold edge to the signature
		_step(S, j)
		var beam2: bool = false
		for _k in range(300):
			S.fighters[0].ki = 100.0
			_step(S)
			beam2 = beam2 or S.beams.size() > 0
		edge.append([beam2, _count("press_refused", "sig_stick")])
		SimCore.dispose(S)
	_expect(edge[0][0] and not edge[1][0] and edge[1][1] == 0, "stickOnly: the Simple layouts' hold edge to the signature: off (the control), a beam %s; on, a beam %s, and no refusal word (%d)" % [str(edge[0][0]), str(edge[1][0]), edge[1][1]])
	SimInputData.timing.switches.bNoBeam = nb
	_expect(seen[0][0] and not seen[1][0] and seen[1][1] == 0, "stickOnly: a face signature press (RT + B) that reaches the director in a duel: off (the control), a beam %s; on, a beam %s (beams from a face press, 0), the plain B with no refusal word (%d)" % [str(seen[0][0]), str(seen[1][0]), seen[1][1]])
	var ai: Array = []
	for on in [false, true]:
		DirBeamMove.setStickOnlyForce(1 if on else 0)
		var faces: int = 0
		var fires: int = 0
		var tops: int = 0
		for sd in [21, 4, 12345]:
			var S := SimCore.createSim()
			SimCore.newMatch(S, sd, {"p1": true, "p2": true}, {"intro": false, "horde": false})
			var was: Array = [0, 0]
			for _t in range(5400):
				for q in range(2):
					S.fighters[q].ki = 100.0
					S.fighters[q].hp = S.fighters[q].maxhp
				SimCore.step(S, [null, null])
				for q in range(2):
					var C = S.fighters[q]
					if C.input != null and C.input.sig and (int(C.input.stanceMask) & 4) != 0:
						faces += 1   # the computer pressed the face signature
					var st: int = DirBeamMove.fired(C)
					if st > 0 and int(was[q]) == 0:
						fires += 1
						if st == DirBeamMove.stageCount(C):
							tops += 1
					was[q] = st
				S.out.fx.clear()
				S.out.feed.clear()
			SimCore.dispose(S)
		ai.append([faces, fires, tops])
	_expect(ai[1][0] == 0 and ai[1][1] > 0 and ai[1][2] == ai[1][1], "stickOnly: the computer against the computer, three seeds, 90 s each: off (the control) %d face presses, %d signatures fired, %d at the top; on, %d face presses (0), %d fired (some), %d at the top (all)" % [ai[0][0], ai[0][1], ai[0][2], ai[1][0], ai[1][1], ai[1][2]])
	DirBeamMove.setStickOnlyForce(-1)



## Section 7's last stand, stickOnly on: with the window open (lastStandLeft) and too little ki for its top, the first beam released at the
## top stage is free up to the cover (its price less 45, here nothing) and closes the window; the next top-stage beam pays in full. A beam
## released below its top pays its stage and keeps the free one (the next top is free). The computer's last stand fires its free top from
## the stick hold. QA's read: free beams past one a last stand, 0; a top-stage beam in the window charged more than its price less 45, 0.
func _lastStand() -> void:
	DirBeamMove.setStickOnlyForce(1)
	var lv: Array = DirBeamMove.cfg().price
	var cover: float = float(DirBeamMove.cfg().get("lastStandCover", 45.0))
	# (a) the first top-stage beam is free, the second pays
	var S := _fresh(2400.0, 5.0)
	_cues.clear()
	var A = S.fighters[0]
	A.lastStandLeft = 1200
	var top: int = DirBeamMove.stageCount(A)
	var price: float = float(lv[top - 1])
	var k0: float = A.ki
	var f1: int = _fireTo(S, top)
	var paid1: float = k0 - A.ki
	var closed: bool = A.lastStandLeft == 0
	for _k in range(200):
		_step(S)
	A.ki = 100.0
	var f2: int = _fireTo(S, top)
	var paid2: float = 100.0 - A.ki
	SimCore.dispose(S)
	var words: Array = []
	for c in _cues:
		if c[1] == "beam_stage" and c[4] == 0:
			words.append(c[3])
	_expect(words == ["free", "top"], "section 7: the beams' cue says which was the free one: beam_stage's sources %s (free, then top)" % [str(words)])
	_expect(f1 == top and paid1 < maxf(0.0, price - cover) + 0.01 and closed and f2 == top and paid2 >= price - 0.01,
		"section 7: in the last stand, with %.0f ki, the first beam at its top (stage %d of %d, price %.0f) fires for %.2f (no more than its price less %.0f) and closes the window (%s); the next (stage %d) pays %.2f (its price and the top's drain)" % [k0, f1, top, price, paid1, cover, str(closed), f2, paid2])
	# (b) a beam below its top pays and keeps the free one
	S = _fresh(2400.0, 100.0)
	A = S.fighters[0]
	A.power = 100.0   # (three stages)
	A.lastStandLeft = 1200
	top = DirBeamMove.stageCount(A)
	var fl: int = _fireTo(S, 1)
	var paidLow: float = 100.0 - A.ki
	var kept: bool = A.lastStandLeft > 0
	for _k in range(200):
		_step(S)
	A.ki = 10.0
	var ft: int = _fireTo(S, top)
	var paidTop: float = 10.0 - A.ki
	SimCore.dispose(S)
	_expect(top >= 2 and fl == 1 and absf(paidLow - float(lv[0])) < 0.01 and kept and ft == top and paidTop < maxf(0.0, float(lv[top - 1]) - cover) + 0.01,
		"section 7: a beam below its top (stage %d of %d) pays %.2f, its price, and keeps the free one (%s); with 10 ki the top (stage %d) then fires for %.2f, no more than its price less the cover" % [fl, top, paidLow, str(kept), ft, paidTop])
	# (c) the computer's last stand fires its free top from the stick hold
	S = SimCore.createSim()
	SimCore.newMatch(S, 21, {"p1": true, "p2": false}, {"intro": false, "horde": false})
	S.fighters[1].ai = null
	var C = S.fighters[0]
	var freeFired: int = 0
	var topSt: int = 0
	for t in range(3600):
		C.hp = C.maxhp
		S.fighters[1].hp = S.fighters[1].maxhp
		if t == 0:
			C.lastStandLeft = 1200
			C.ki = 15.0
		var was: int = C.lastStandLeft
		var st0: int = DirBeamMove.fired(C)
		SimCore.step(S, [null, SimIntent.new()])
		S.out.fx.clear()
		S.out.feed.clear()
		var st: int = DirBeamMove.fired(C)
		if st > 0 and st0 == 0 and was > 0 and C.lastStandLeft == 0:
			freeFired += 1
			topSt = st
			break
		if C.lastStandLeft == 0:
			break
	_expect(freeFired == 1 and topSt == DirBeamMove.stageCount(C), "section 7: the computer's last stand fires its free signature from the stick hold, at its top (stage %d of %d)" % [topSt, DirBeamMove.stageCount(C)])
	DirBeamMove.setStickOnlyForce(-1)


## Holds RB and the stick to `stage` (its stageTicks and a little more), lets go, and steps on until the beam fires: the stage fired, or 0.
func _fireTo(S: SimState, stage: int) -> int:
	var hold: int = int((DirBeamMove.cfg().stageTicks as Array)[stage - 1]) + 2
	_hold(S, hold)
	_release(S)
	for _k in range(200):
		var st: int = DirBeamMove.fired(S.fighters[0])
		if st > 0:
			return st
		_step(S)
	return 0


## DirBeamSpace.on() reads the beam trial's switch through kept references (Simulation's Pile-On tick profile, 2026-12-22): it must give
## onSlow()'s answer, the chain it stands for, whatever changes between two asks. 400 seeded changes, each followed by both: every tool
## force (the stick, the front, the move, the aim, the trial, the grab charge), a switch changed in place in the data (the beam plays, the
## front, stationary, the move, the aim), the trial's block replaced, the right-hand switch changed in place with no invalidate, and the
## templates' profile. Everything is put back.
func _switchCache() -> void:
	var dataOff: Dictionary = DirInterrupt.data()
	DirInterrupt.setGrabChargeForce(1)
	var dataOn: Dictionary = DirInterrupt.data()
	DirInterrupt.setGrabChargeForce(-1)
	var saved: Array = []
	for d in [dataOff, dataOn]:
		var bp: Dictionary = d.beamPlays
		saved.append([bp, bp.get("enabled"), bp.get("space"), bp.front, bp.front.get("stationary"), bp.front.get("enabled"), bp.front.ownMove, bp.front.ownMove.get("enabled"), bp.front.aim, bp.front.aim.get("enabled")])
	SimInputData.ensure()
	var sw: Dictionary = SimInputData.timing.get("switches", {})
	var rsWas = sw.get("rightStick")
	for r in saved:   # (from everything on, so the chain's every link is met both ways)
		r[0]["enabled"] = true
		r[0]["space"] = {"enabled": true}
		r[3]["stationary"] = true
		r[3]["enabled"] = true
		r[6]["enabled"] = true
		r[8]["enabled"] = true
	sw["rightStick"] = true
	# each link alone: from everything on, turned off and back on, asked after each (a link read stale shows here at once)
	var oneBad: Array = []
	var oneN: int = 0
	for what in range(13):
		for on in [false, true]:
			_switchSet(what, -1 if on else 0, on, sw)
			if what < 6 and on:
				_switchSet(what, 1, true, sw)   # (a force: off, then on)
			oneN += 1
			if DirBeamSpace.on() != DirBeamSpace.onSlow():
				oneBad.append("change %d %s: on %s, the chain %s" % [what, str(on), str(DirBeamSpace.on()), str(DirBeamSpace.onSlow())])
			_switchSet(what, -1, true, sw)
	_expect(oneBad.is_empty() and DirBeamSpace.onSlow(), "the beam trial's switch, each of its thirteen links turned off alone and back on (from everything on, %d asks): the chain's answer every time%s" % [oneN, "" if oneBad.is_empty() else ": " + "; ".join(oneBad)])
	var x: int = 12345
	var bad: Array = []
	var seen: Dictionary = {true: 0, false: 0}
	for step in range(400):
		x = (x * 1103515245 + 12345) % 2147483648
		var what: int = (x >> 8) % 13
		var v: int = [-1, -1, -1, 1, 1, 1, 1, 0][(x >> 4) % 8]   # a force: the data's or on, off one time in eight
		var on: bool = (x >> 4) % 8 != 0   # a switch in the data: off one time in eight (thirteen links: the chain is on about a fifth of the time)
		_switchSet(what, v, on, sw)
		var fast: bool = DirBeamSpace.on()
		var slow: bool = DirBeamSpace.onSlow()
		seen[slow] = int(seen[slow]) + 1
		if fast != slow and bad.size() < 5:
			bad.append("step %d (change %d, %d, %s): on %s, the chain %s" % [step, what, v, str(on), str(fast), str(slow)])
	DirStick.setForce(-1)
	DirBeamMove.setForce(-1)
	DirBeamAim.setForce(-1)
	DirBeamSpace.setForce(-1)
	DirBeamPlay.setFrontForce(-1)
	DirInterrupt.setGrabChargeForce(-1)
	DirData.templatesProfile = ""
	for r in saved:
		var bp: Dictionary = r[0]
		_putBack(bp, "enabled", r[1])
		_putBack(bp, "space", r[2])
		bp["front"] = r[3]
		_putBack(r[3], "stationary", r[4])
		_putBack(r[3], "enabled", r[5])
		r[3]["ownMove"] = r[6]
		_putBack(r[6], "enabled", r[7])
		r[3]["aim"] = r[8]
		_putBack(r[8], "enabled", r[9])
	_putBack(sw, "rightStick", rsWas)
	SimInputData.invalidate()
	_expect(bad.is_empty() and int(seen[true]) > 20 and int(seen[false]) > 20, "the beam trial's switch, read through kept references, gives the chain's answer through 400 seeded changes (%d on, %d off)%s" % [int(seen[true]), int(seen[false]), "" if bad.is_empty() else ": " + "; ".join(bad)])
	_expect(DirBeamSpace.on() == DirBeamSpace.onSlow(), "and after everything is put back, the two agree (%s)" % str(DirBeamSpace.on()))


## A key put back as it was: its value, or gone if it wasn't there.
func _putBack(d: Dictionary, k: String, v) -> void:
	if v == null:
		d.erase(k)
	else:
		d[k] = v


## One of the beam trial switch's thirteen links set: 0 to 5 the forces (v: -1 the data's, 0 off, 1 on: the stick, the front, the move, the
## aim, the trial, the grab charge), 6 to 12 the data (on: stationary, the beam plays, the trial's block replaced, the move, the aim, the
## right-hand switch in place with no invalidate, the templates' profile; parity has no beam at its fire, so the beam plays are off).
func _switchSet(what: int, v: int, on: bool, sw: Dictionary) -> void:
	var bp: Dictionary = DirInterrupt.data().beamPlays
	match what:
		0: DirStick.setForce(v)
		1: DirBeamPlay.setFrontForce(v)
		2: DirBeamMove.setForce(v)
		3: DirBeamAim.setForce(v)
		4: DirBeamSpace.setForce(v)
		5: DirInterrupt.setGrabChargeForce(v)
		6: bp.front["stationary"] = on
		7: bp["enabled"] = on
		8: bp["space"] = {"enabled": on}
		9: bp.front.ownMove["enabled"] = on
		10: bp.front.aim["enabled"] = on
		11: sw["rightStick"] = on
		12: DirData.templatesProfile = "" if on else "parity"


## The bug of 2026-12-21 (found by B2's trace, docs/director/pending/b2-answers): an exchange's end (DirExchange.endEx) dropped its attacker's
## beamCharge while the attacker's stick still held a beam, so the let-go was the quick blast, not the beam. A light exchange with the holder as
## its attacker is installed and ended mid-hold, past stage 1; then the holder lets go. Its negative control drops the charge by hand: the quick.
func _exchangeEnd() -> void:
	for control in [false, true]:
		var S := _fresh(800.0)
		var A = S.fighters[0]
		var D = S.fighters[1]
		_cues.clear()
		_hold(S, int(DirBeamMove.cfg().stageTicks[0]) + 4)
		var ex = DirExchange.newEx(A, D, "light")
		DirExchange.install(S, ex)
		DirExchange.endEx(S, ex)
		var kept: bool = A.beamCharge != null
		if control:
			A.beamCharge = null
		for _k in range(2):
			_step(S, _rb(false, false, true))
		_release(S)
		for _k in range(60):
			_step(S)
		var quick: int = 0
		var beam: int = 0
		for c in _cues:
			if c[4] == 0 and c[1] == "stick_release" and c[3] == "0":
				quick += 1
			elif c[4] == 0 and c[1] == "beam_stage":
				beam += 1
		if control:
			_expect(quick == 1 and beam == 0, "negative control: a held beam whose charge is dropped by hand lets go as the quick blast (%d quick, %d beam)" % [quick, beam])
		else:
			_expect(kept and beam == 1 and quick == 0, "a held stick beam keeps its charge when its fighter's exchange ends (%s), and its let-go fires the beam (%d beam, %d quick)" % [str(kept), beam, quick])
		SimCore.dispose(S)
