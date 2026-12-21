extends SceneTree
## The projectile meeting (sim/core/meet.gd; Game Design's rulings-2026-12-19.md section 2; docs/architecture/projectile-meet.md), with the
## meet on by the setup, on the default world's buildings:
##   godot --headless --path . --script res://sim/core/tools/meet_check.gd [-- --negative-control]
## - the decision, for a fighter: a shallow hit glances (back off the face only above the floor); head-on, energy at or above the
##   strength goes through at the speed the rest carries; an embed needs both half the strength and 1,500 into the face, so a house
##   never embeds and a low tower under the line bounces; under half it bounces at 0.4, and under the floor it stops
## - for a broken pack body: it bounces at 0.6 above its floor of 60, and stops under it
## - applied: the building takes the energy (its taken grows) and a repeat embed then goes through; an embed hurts 2 x the speed into
##   the face x 0.012 and a crash through 2 HP a unit of strength; a pack body is never hurt; each meeting sends one building_hit
##   event with its fields, and a run of throughs counts on
## - a juggled body meets a face by the same rule (planet 7 with the walls on, where houses stand across the line): a
##   crash through a house at 1,200, carrying on at the speed the rest carries, and a stop at 600; with the meet off, no
##   building_hit at all; at a tall tower (depth off, the body at its depth), past the run's maxInRow a bounce sends it no way back
##   (it slides down the face), and coming down onto the roof it lies there with no meeting (juggle_check runs these with the meet off)
## --negative-control makes every building unbreakable (SimMeet.blind: no through, no embed), and the checks have to see it.
## Ends on the verdict line "MEET CHECK: N failed".

var fails: int = 0


func ok(c: bool, what: String) -> void:
	if not c:
		fails += 1
		print("FAIL  " + what)
	else:
		print("ok    " + what)


func _new(setup: Dictionary) -> SimState:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 4, {"p1": false, "p2": false}, setup)
	return S


## A standing building of strength class c (0 a house, 1 a low tower, 2 a tall tower) with floors to meet at 40 over its base, or null.
func _of(S: SimState, c: int):
	for b in S.buildings:
		if b.alive and not WorldSettle.noTarget(b.landmark) and WorldBrunt.strengthClass(b) == c and WorldBrunt.strength(S, b, WorldStructures.baseY(S, b) + 40.0) > 0.0:
			return b
	return null


## A standing building the fighters' line crosses (it spans depth 0 by the flight body), or null. On planet 7 they're houses.
func _across(S: SimState):
	for b in S.buildings:
		if b.alive and not WorldSettle.noTarget(b.landmark) and SimBox.span(b, 0.0, 22.5, 22.5) and WorldBrunt.strength(S, b, WorldStructures.baseY(S, b) + 40.0) > 0.0:
			return b
	return null


## The speed that gives energy r x the building's strength left there (unboosted).
func _sp(S: SimState, b, y: float, r: float) -> float:
	var s: float = WorldBrunt.strength(S, b, y) - b.taken
	return SimPower.speedUnit * sqrt(r * s)


func _decide(S: SimState) -> void:
	var f = S.fighters[0]
	var house = _of(S, 0)
	var low = _of(S, 1)
	var tall = _of(S, 2)
	if house == null or low == null or tall == null:
		ok(false, "the default world has a house, a low tower and a tall tower to meet (%s %s %s)" % [house != null, low != null, tall != null])
		return
	var yh: float = WorldStructures.baseY(S, house) + 40.0
	var yl: float = WorldStructures.baseY(S, low) + 40.0
	var yt: float = WorldStructures.baseY(S, tall) + 40.0
	print("  strengths: a house %.2f, a low tower %.2f, a tall tower %.2f" % [WorldBrunt.strength(S, house, yh), WorldBrunt.strength(S, low, yl), WorldBrunt.strength(S, tall, yt)])
	var d: Dictionary = SimMeet.decide(S, f, tall, yt, 300.0, 3000.0, null)
	ok(d.outcome == "glance" and float(d.away) == 0.0 and absf(float(d.alongMul) - 0.7) < 1e-9, "a shallow hit glances, along at 0.7, not back off the face under the floor (%s, away %.1f)" % [d.outcome, float(d.away)])
	d = SimMeet.decide(S, f, tall, yt, 1000.0, 5000.0, null)
	ok(d.outcome == "glance" and absf(float(d.away) - 400.0) < 1e-6, "... and back at 0.4 above it (%s, away %.1f)" % [d.outcome, float(d.away)])
	var sp: float = _sp(S, low, yl, 1.44)
	d = SimMeet.decide(S, f, low, yl, sp, 0.0, null)
	ok(d.outcome == "through" and absf(float(d.throughMul) - sqrt(1.0 - 1.0 / 1.44)) < 1e-6, "head-on with 1.44 times the strength, through at the speed the rest carries (%s, x%.4f)" % [d.outcome, float(d.throughMul)])
	d = SimMeet.decide(S, f, house, yh, 1500.0, 0.0, null)
	ok(d.outcome == "through", "a house at 1,500 is gone through: houses never embed (%s, energy %.2f)" % [d.outcome, float(d.ratio)])
	sp = _sp(S, tall, yt, 0.75)
	d = SimMeet.decide(S, f, tall, yt, sp, 0.0, null)
	ok(d.outcome == "embed" and float(d.hold) > 0.0, "a tall tower at 0.75 of its strength, %.0f into the face, embeds and holds %.2f s (%s)" % [sp, float(d.hold), d.outcome])
	sp = _sp(S, low, yl, 0.6)
	var dIn: Dictionary = SimMeet.decide(S, f, low, yl, sp, 0.0, null)
	var sp2: float = _sp(S, low, yl, 0.55)
	var dUnder: Dictionary = SimMeet.decide(S, f, low, yl, sp2, 0.0, null)
	ok(dIn.outcome == ("embed" if sp >= 1500.0 else "bounce") and (dUnder.outcome == "bounce" or sp2 >= 1500.0), "a low tower: both conditions decide its embed (0.6 at %.0f: %s; 0.55 at %.0f: %s)" % [sp, dIn.outcome, sp2, dUnder.outcome])
	d = SimMeet.decide(S, f, tall, yt, 1500.0, 0.0, null)
	ok(d.outcome == "bounce" and absf(float(d.away) - 600.0) < 1e-6, "under half the strength it bounces, back at 0.4 (%s, away %.1f)" % [d.outcome, float(d.away)])
	d = SimMeet.decide(S, f, tall, yt, 800.0, 0.0, null)
	ok(d.outcome == "stop" and float(d.away) == 0.0, "under a fighter's floor of 900 it stops (%s)" % d.outcome)


func _pack(S: SimState) -> void:
	var g = null
	for k in range(SimHorde.seats, S.fighters.size()):
		if S.fighters[k].hd != null and S.fighters[k].hd.kind != 0:
			g = S.fighters[k]
			break
	var tall = _of(S, 2)
	if g == null or tall == null:
		ok(false, "Pile-On: a pack body and a tall tower (%s %s)" % [g != null, tall != null])
		return
	var yt: float = WorldStructures.baseY(S, tall) + 40.0
	var d: Dictionary = SimMeet.decide(S, g, tall, yt, 200.0, 0.0, null)
	ok(d.outcome == "bounce" and absf(float(d.away) - 120.0) < 1e-6, "a broken pack body bounces at 0.6 (%s, away %.1f)" % [d.outcome, float(d.away)])
	d = SimMeet.decide(S, g, tall, yt, 50.0, 0.0, null)
	ok(d.outcome == "stop", "... and stops under its floor of 60 (%s)" % d.outcome)
	var hp0: float = g.hp
	var n0: int = S.out.fx.size()
	SimMeet.meet(S, g, tall, yt, 200.0, 0.0, null, "end", tall.x, 0.0)
	ok(g.hp == hp0, "a pack body takes no hurt from a building (%.1f to %.1f)" % [hp0, g.hp])


func _applied(S: SimState) -> void:
	var f = S.fighters[0]
	var low = _of(S, 1)
	var tall = _of(S, 2)
	if low == null or tall == null:
		return
	var yl: float = WorldStructures.baseY(S, low) + 40.0
	var yt: float = WorldStructures.baseY(S, tall) + 40.0
	# an embed: hurt, taken, the event
	var sp: float = _sp(S, tall, yt, 0.75)
	var hp0: float = f.hp
	var t0: float = tall.taken
	var n0: int = S.out.fx.size()
	var d: Dictionary = SimMeet.meet(S, f, tall, yt, sp, 0.0, null, "end", tall.x, 0.0)
	var want: float = 2.0 * sp * WorldBrunt.FIGHTER_DMG
	ok(d.outcome == "embed" and absf((hp0 - f.hp) - want) < 0.01, "an embed hurts 2 x the speed into the face x 0.012 (%.2f, want %.2f)" % [hp0 - f.hp, want])
	ok(absf(tall.taken - t0 - float(d.lost)) < 1e-9 and float(d.lost) > 0.0, "... and the building keeps what it took (taken %.2f to %.2f)" % [t0, tall.taken])
	var ev = null
	for k in range(n0, S.out.fx.size()):
		if S.out.fx[k].type == "building_hit":
			ev = S.out.fx[k]
	ok(ev != null and ev.text == "embed" and absf(ev.k - sp) < 1e-6 and ev.cls == 2 and absf(ev.dur - float(d.hold)) < 1e-9 and ev.side == "end" and ev.b == float(tall.idx) and absf(ev.amount - float(d.ratio)) < 1e-9, "one building_hit event with its fields (outcome, k, class, hold, side, building, ratio)")
	# a low tower: two embeds of 0.75 of its strength, and the second goes through
	var e1: float = _sp(S, low, yl, 0.75)
	var first: Dictionary = SimMeet.meet(S, f, low, yl, e1, 0.0, null, "end", low.x, 0.0)
	var hp1: float = f.hp
	var s1: float = WorldBrunt.strength(S, low, yl) - low.taken
	var second: Dictionary = SimMeet.meet(S, f, low, yl, e1, 0.0, null, "end", low.x, 0.0)
	ok(first.outcome == "embed" and second.outcome == "through", "a repeat embed goes through: what the first took weakens it (%s, then %s)" % [first.outcome, second.outcome])
	ok(absf((hp1 - f.hp) - 2.0 * maxf(s1, 0.0)) < 0.01 and f.meetRun == 1, "a crash through hurts 2 HP a unit of strength (%.2f against %.2f), and starts a run (%d)" % [hp1 - f.hp, 2.0 * s1, f.meetRun])


## A juggled body sent at a building's face: the walls check's planet 7 duel with the walls on (houses stand across its line, and the
## walls index them), the juggle's switch set for the match (tests only: no duel runs it), a fighter as the body, at speed sp.
func _juggle(meet: bool, sp: float) -> Dictionary:
	var S := _new({"intro": false, "horde": false, "planet": 7, "touch": 1, "planetGen": 3, "walls": true, "depth": false, "meet": meet})
	S.jugOn = true
	var out: Dictionary = {"meetOn": S.meetOn}
	var tall = _across(S)
	if tall == null:
		print("  juggle row (meet %s): no tower across the line" % meet)
		out.ready = false
		SimCore.dispose(S)
		return out
	out.ready = true
	var J = S.fighters[0]
	SimBox.span(tall, 0.0, 22.5, 22.5)
	var face: float = SimWrap.wrap(tall.x + SimBox.lo)
	var base: float = WorldStructures.baseY(S, tall)
	J.state = "free"
	J.x = SimWrap.wrap(face - 150.0)
	J.y = base + 60.0
	J.z = 0.0
	J.vx = 0.0
	J.vy = 0.0
	SimJuggle.send(S, J, sp, 0.0)
	out.house = tall.idx
	var hits: Array = []
	for t in range(60):
		var n0: int = S.out.fx.size()
		SimJuggle.step(S, J, SimConst.DT)
		for k in range(n0, S.out.fx.size()):
			if S.out.fx[k].type == "building_hit":
				hits.append(S.out.fx[k].text)
		if not hits.is_empty() or (J.jug != null and J.jug.rebounds > 0):
			out.vxBack = J.jug.vx
			out.passed = J.jug.passed.has(tall.idx)
			break
	out.hits = hits
	SimCore.dispose(S)
	return out


## The juggle at a tall tower with the meet on (the default world, depth off, the body put at the tower's depth): past the run's
## maxInRow a bounce sends it no way back, and a body coming down onto the roof lies on it with no meeting. Two rows, or why not.
func _jugTower() -> void:
	var S := _new({"intro": false, "horde": false, "meet": true, "depth": false})
	S.jugOn = true
	var tw = _of(S, 2)
	if tw == null:
		ok(false, "a tall tower for the juggle's rows")
		SimCore.dispose(S)
		return
	var J = S.fighters[0]
	var base: float = WorldStructures.baseY(S, tw)
	var y: float = base + 60.0
	var sp: float = maxf(_sp(S, tw, y, 0.3), 1100.0)   # a bounce: under half the strength, over a fighter's floor
	var e: float = pow(sp / SimPower.speedUnit, 2.0)
	var s: float = WorldBrunt.strength(S, tw, y) - tw.taken
	SimBox.span(tw, tw.z, 22.5, 22.5)
	var face: float = SimWrap.wrap(tw.x + SimBox.lo)
	J.state = "free"
	J.x = SimWrap.wrap(face - 150.0)
	J.y = y
	J.z = tw.z
	J.vx = 0.0
	J.vy = 0.0
	SimJuggle.send(S, J, sp, 0.0)
	J.jug.rebounds = SimJuggle._ricRow()   # the run is spent
	var hits: Array = []
	for t in range(60):
		var n0: int = S.out.fx.size()
		SimJuggle.step(S, J, SimConst.DT)
		for k in range(n0, S.out.fx.size()):
			if S.out.fx[k].type == "building_hit":
				hits.append(S.out.fx[k].text)
		if not hits.is_empty():
			break
	ok(e < 0.5 * s and hits == ["bounce"] and absf(J.jug.vx) < 1e-6 and SimWrap.sdx(J.x, tw.x) > 0.0, "a juggled body past maxInRow: a bounce sends it no way back, it slides down the face (%s at %.0f, energy %.2f of %.2f; vx %.2f)" % [str(hits), sp, e, s, J.jug.vx])
	var top: float = base + WorldStructures.curH(tw)
	J.x = tw.x
	J.y = top + 150.0
	J.z = tw.z
	J.vx = 0.0
	J.vy = 0.0
	SimJuggle.send(S, J, 0.0, 50.0)
	var roofHits: int = 0
	for t in range(400):
		var n0: int = S.out.fx.size()
		SimJuggle.step(S, J, SimConst.DT)
		for k in range(n0, S.out.fx.size()):
			if S.out.fx[k].type == "building_hit":
				roofHits += 1
		if J.jug.phase == SimJuggle.GROUND:
			break
	ok(J.jug.phase == SimJuggle.GROUND and absf(J.y - top) < 0.5 and roofHits == 0, "... and coming down onto its roof it lies there, no meeting (%.1f, the roof %.1f, %d building_hit)" % [J.y, top, roofHits])
	SimCore.dispose(S)


func _init() -> void:
	SimInputData.load_and_apply()
	var neg: bool = OS.get_cmdline_user_args().has("--negative-control")
	if neg:
		SimMeet.blind = 1
	var S := _new({"intro": false, "horde": false, "meet": true})
	ok(S.meetOn, "the meet on by the setup")
	_decide(S)
	_applied(S)
	SimCore.dispose(S)
	if neg:
		print("meet_check negative control %s: unbreakable buildings made %d checks fail" % ["PASS" if fails > 0 else "FAIL", fails])
		quit(0 if fails > 0 else 1)
		return
	var P := _new({"intro": false, "horde": true, "meet": true})
	for t in range(600):
		SimCore.step(P)
		var any: bool = false
		for k in range(SimHorde.seats, P.fighters.size()):
			if P.fighters[k].hd != null and P.fighters[k].hd.kind != 0 and not P.fighters[k].out:
				any = true
		if any:
			break
	_pack(P)
	SimCore.dispose(P)
	var through: Dictionary = _juggle(true, 1200.0)
	var keep: float = 1200.0 * sqrt(1.0 - 1.0 / pow(1200.0 / SimPower.speedUnit, 2.0))
	ok(bool(through.get("ready", false)) and through.hits == ["through"] and absf(float(through.vxBack) - keep) < 0.01 * keep and float(through.vxBack) < 1200.0 and bool(through.get("passed", false)), "a juggled body at 1,200 crashes through a house on the same rule, flies on slower at about the speed the rest carries (its fall adds a little to the energy) and passes it (%s, vx %.1f against %.1f)" % [str(through.get("hits", [])), float(through.get("vxBack", 0.0)), keep])
	var stop: Dictionary = _juggle(true, 600.0)
	ok(bool(stop.get("ready", false)) and stop.hits == ["stop"] and absf(float(stop.vxBack)) < 1e-6, "... and at 600, under a fighter's floor, stops at the face (%s, vx %.2f)" % [str(stop.get("hits", [])), float(stop.get("vxBack", 0.0))])
	var off: Dictionary = _juggle(false, 1200.0)
	ok(bool(off.get("ready", false)) and off.hits.is_empty(), "with the meet off, no building_hit at all (%s)" % str(off.get("hits", [])))
	_jugTower()
	print("MEET CHECK: %d failed" % fails)
	quit(1 if fails > 0 else 0)
