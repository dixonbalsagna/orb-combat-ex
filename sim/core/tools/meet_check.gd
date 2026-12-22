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
## - one contact is one meeting (GB-034), planet 7 with depth off and one house turned 60 degrees, so what's left of a body's speed after
##   the meeting still points into the face: a juggled body and a launched one each send ONE building_hit and slide down to the foot, the
##   wall taking one loss; a body that comes away and hits again sends a second; a new send at the same wall is a new meeting; and a
##   snapshot taken on the face plays on to the same hash after a restore
## - with the walls off and the meet on (planet 7, the line unturned): the index holds the buildings across the fighters' line, and a
##   juggled body, a launched one and a knocked player all meet them; a fighter's own rush (no send) passes as before
## - the index under the meet: a crossing building is in it before and after a swing; a state reused for a match with the meet the other
##   way round (off after on, on after off) builds the same index and plays to the same hashes as a fresh one
## --negative-control makes every building unbreakable (SimMeet.blind: no through, no embed), and the checks have to see it; and it takes
## the buildings across the line back out of the index and clears the knock's send mark, and the walls-off rows have to see that.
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
	# a stop dents too (a bounce that doesn't come back): the building takes what the body lost, and the body no hurt
	var house = _of(S, 0)
	if house == null:
		ok(false, "a stop dents: a house to meet")
		return
	var yh: float = WorldStructures.baseY(S, house) + 10.0
	var hp2: float = house.hp
	var t1: float = house.taken
	var fh: float = f.hp
	var soft: Dictionary = SimMeet.meet(S, f, house, yh, 600.0, 0.0, null, "end", house.x, 0.0)
	ok(soft.outcome == "stop" and float(soft.lost) > 0.0 and absf(house.taken - t1 - float(soft.lost)) < 1e-9 and house.hp < hp2 and f.hp == fh, "a stop dents: the building takes what the body lost, the body no hurt (%s, taken %.2f, hp %.1f to %.1f)" % [soft.outcome, house.taken - t1, hp2, house.hp])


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


## ===================================================================== the meeting with the walls off (ADR 0015: the meet before the walls)
const OFF: Dictionary = {"intro": false, "horde": false, "planet": 7, "touch": 1, "planetGen": 3, "walls": false, "depth": false, "meet": true}


## The buildings the fighters' line crosses, as index numbers.
func _crossing(S: SimState) -> Array:
	var out: Array = []
	for i in range(S.buildings.size()):
		if S.buildings[i].alive and SimBox.span(S.buildings[i], 0.0, SimDepth.rx, SimDepth.rz):
			out.append(i)
	return out


func _indexed(S: SimState, i: int) -> bool:
	for k in S.bIdx:
		if k.has(i):
			return true
	return false


## A match with the walls off and the meet on; blind (the negative control): the buildings across the line taken back out of the index.
func _newOff(blind: bool, horde: bool = false) -> SimState:
	var su: Dictionary = OFF.duplicate()
	su["horde"] = horde
	if horde:
		su["juggle"] = true
	var S := _new(su)
	if blind:
		var gone: Array = _crossing(S)
		for k in range(S.bIdx.size()):
			var keep := PackedInt32Array()
			for i in S.bIdx[k]:
				if not gone.has(i):
					keep.append(i)
			S.bIdx[k] = keep
	S.out.fx.clear()
	return S


## The first standing building across the line a fighter can be sent through, and its west face's strip x.
func _site(S: SimState) -> Array:
	for i in _crossing(S):
		var b = S.buildings[i]
		if WorldStructures.curH(b) >= 300.0 and not WorldSettle.noTarget(b.landmark):
			SimBox.span(b, 0.0, SimDepth.rx, SimDepth.rz)
			return [b, SimWrap.wrap(b.x + SimBox.lo)]
	return []


func _place(f, x: float, y: float) -> void:
	f.state = "free"
	f.x = SimWrap.wrap(x)
	f.y = y
	f.z = 0.0
	f.vx = 0.0
	f.vy = 0.0


func _collect(S: SimState, into: Array) -> void:
	for e in S.out.fx:
		if e.type == "building_hit":
			into.append(String(e.text))
	S.out.fx.clear()


func _wallsOff(blind: bool) -> void:
	var S := _newOff(blind)
	var cross: Array = _crossing(S)
	var inIdx: int = 0
	for i in cross:
		if _indexed(S, i):
			inIdx += 1
	ok(cross.size() > 0 and inIdx == cross.size(), "walls off, meet on: the index holds the %d buildings across the line (%d)" % [cross.size(), inIdx])
	var q: Array = _site(S)
	SimCore.dispose(S)
	if q.is_empty():
		ok(false, "walls off: a building across the line to send through")
		return
	# a juggled body (a player as the body, the juggle on for it), as the walls-on rows send it
	var J := _newOff(blind)
	J.jugOn = true
	var s: Array = _site(J)
	if s.is_empty():   # (blind: it isn't in the index, but the geometry is the same)
		s = [J.buildings[cross[0]], SimWrap.wrap(J.buildings[cross[0]].x - J.buildings[cross[0]].w * 0.5)]
	var f = J.fighters[0]
	_place(f, float(s[1]) - 150.0, WorldStructures.baseY(J, s[0]) + 60.0)
	SimJuggle.send(J, f, 1200.0, 0.0)
	var hits: Array = []
	for t in range(60):
		SimJuggle.step(J, f, SimConst.DT)
		_collect(J, hits)
		if not hits.is_empty():
			break
	ok(not hits.is_empty(), "walls off: a juggled body at 1,200 meets a building across the line (%s)" % str(hits))
	SimCore.dispose(J)
	# a launched flight along the line
	var L := _newOff(blind)
	var b = L.buildings[cross[0]] if q.is_empty() else L.buildings[q[0].idx]
	var g = L.fighters[0]
	_place(g, float(q[1]) - 250.0, WorldStructures.baseY(L, b) + 0.4 * WorldStructures.curH(b))
	g.state = "launched"
	g.hp = 1.0e9
	g.launchT = 1.0
	g.launchPower = 1.0
	g.launchBy = L.fighters[1]
	g.aimB = -1
	g.stunTicks = 0
	g.wallZ = 0
	g.splashed = PackedInt32Array()
	g.flightHits = 0
	g.vx = 3000.0
	var lh: Array = []
	var t2: int = 0
	while g.state == "launched" and t2 < 90 and lh.is_empty():
		L.dirS.stop = 0.0
		SimFighter.stepLaunched(L, g, SimConst.DT)
		_collect(L, lh)
		t2 += 1
	ok(not lh.is_empty(), "walls off: a launched body along the line meets it (%s)" % str(lh))
	SimCore.dispose(L)
	# a knocked player: a point rush the send calls mark
	var K := _newOff(blind)
	var kb = K.buildings[q[0].idx]
	var T = K.fighters[0]
	var A = K.fighters[1]
	var y: float = WorldStructures.baseY(K, kb) + 40.0
	_place(T, float(q[1]) - 60.0, y)
	_place(A, float(q[1]) - 140.0, y)
	A.face = 1.0
	DirLaunch.knock(K, A, T, 2.0)
	if blind and T.rush != null:
		T.rush.send = false
	var kh: Array = []
	for t in range(60):
		SimCore.step(K)
		_collect(K, kh)
	ok(not kh.is_empty(), "walls off: a knocked player meets it (%s)" % str(kh))
	SimCore.dispose(K)
	if blind:
		return
	# a fighter's own rush (no send) passes as it does today
	var M := _newOff(false)
	var mb = M.buildings[q[0].idx]
	var o = M.fighters[0]
	_place(o, float(q[1]) - 200.0, WorldStructures.baseY(M, mb) + 40.0)
	var r := SimState.Rush.new()
	r.px = SimWrap.wrap(float(q[1]) + 300.0)
	r.py = o.y
	r.pz = o.z
	r.end = M.T + 0.25
	o.rush = r
	var mh: Array = []
	var hp0: float = o.hp
	for t in range(30):
		SimCore.step(M)
		_collect(M, mh)
	ok(mh.is_empty() and o.hp >= hp0 and absf(SimWrap.sdx(r.px, o.x)) < 40.0, "walls off: a fighter's own rush passes as today (hits %s, %.0f short of its end)" % [str(mh), absf(SimWrap.sdx(r.px, o.x))])
	SimCore.dispose(M)


## ===================================================================== one contact is one meeting (GB-034)
## The walls-off planet 7 duel (depth off) with the site's house turned 60 degrees where it stands (tests only: its footprint's axes,
## S.bJ), and the body 200 short of it and 200 over its foot. [S, house].
func _turned() -> Array:
	var S := _newOff(false)
	var s: Array = _site(S)
	if s.is_empty():
		SimCore.dispose(S)
		return []
	var b = s[0]
	var j: int = b.idx * 4
	var c: float = 0.5
	var sn: float = sqrt(0.75)
	S.bJ[j] = c
	S.bJ[j + 1] = sn
	S.bJ[j + 2] = -sn
	S.bJ[j + 3] = c
	S.hold.bJ = S.bJ
	return [S, b]


## A juggled body (a fighter, hurt beyond harm) 200 short of the turned house, sent at sp.
func _atTurned(S: SimState, b, sp: float):
	S.jugOn = true
	var f = S.fighters[0]
	_place(f, b.x - SimBox.halfX(b) - SimDepth.rx - 200.0, WorldStructures.baseY(S, b) + 200.0)
	f.hp = 1.0e9
	SimJuggle.send(S, f, sp, 0.0)
	return f


## Steps the juggle until it lies or ticks run out; every building_hit's text goes into `into`.
func _flyJug(S: SimState, f, ticks: int, into: Array) -> void:
	for t in range(ticks):
		SimJuggle.step(S, f, SimConst.DT)
		_collect(S, into)
		if f.jug.phase == SimJuggle.GROUND:
			break


func _oneContact() -> void:
	var q: Array = _turned()
	if q.is_empty():
		ok(false, "one contact: a house across the line to turn")
		return
	var S: SimState = q[0]
	var b = q[1]
	ok(not SimBox.square(b), "one contact: the house stands turned")
	var f = _atTurned(S, b, 600.0)
	var y0: float = f.y
	var hits: Array = []
	var t0: float = b.taken
	_flyJug(S, f, 1, hits)
	var t: int = 0
	while hits.is_empty() and t < 90:
		_flyJug(S, f, 1, hits)
		t += 1
	var tookOnce: float = b.taken - t0
	var x1: float = f.x
	var y1: float = f.y
	var snap = NetSnapshot.take(S)
	_flyJug(S, f, 300, hits)
	var h1: String = str(SimHash.stateHash(S).gameplay)
	var end: Array = [f.x, f.y, f.jug.phase]
	ok(hits.size() == 1 and absf((b.taken - t0) - tookOnce) < 1.0e-9, "a juggled body on a turned face sends one building_hit and the wall takes one loss (%d events %s; took %.3f, at the first %.3f)" % [hits.size(), str(hits.slice(0, 4)), b.taken - t0, tookOnce])
	var foot: float = WorldStructures.baseY(S, b)
	var under: float = WorldTerrain.groundY(S, f.x, f.z)   # the ground beside the house, where he lies (it may stand a little higher or lower)
	ok(y1 < y0 and y1 - foot > 20.0 and f.jug.phase == SimJuggle.GROUND and f.y <= foot + 5.0 and absf(f.y - under) <= 1.0 and SimWrap.sdx(f.x, x1) >= -1.0e-6, "... and slides down the face to lie at its foot, never into it (met %.0f over the house's foot, lies %.1f from it and %.1f off the ground there; %.3f past where it met)" % [y1 - foot, f.y - foot, f.y - under, SimWrap.sdx(x1, f.x)])
	NetSnapshot.restore(S, snap)
	var again: Array = []
	_flyJug(S, f, 300, again)
	ok(str(SimHash.stateHash(S).gameplay) == h1 and again.is_empty() and f.x == end[0] and f.y == end[1], "... and a snapshot taken on the face plays on to the same state after a restore (%s, %d events)" % [str(str(SimHash.stateHash(S).gameplay) == h1), again.size()])
	# the same wall, a new send: a new meeting
	var second: Array = []
	var f2 = _atTurned(S, b, 600.0)
	_flyJug(S, f2, 300, second)
	ok(second.size() == 1, "... and a new send at the same wall is a new meeting, again one (%d)" % second.size())
	SimCore.dispose(S)
	# comes away and hits again, in one flight: a wall strong enough to stop him (100 to spare, tests only, so no setting's strengths
	# send him through), and under a fighter's floor, so he stops at the face; then he is thrown back off it, and at it again
	var R := _newOff(false)
	R.jugOn = true
	var s: Array = _site(R)
	var wall = s[0]
	wall.taken = -100.0
	var g = R.fighters[0]
	_place(g, float(s[1]) - SimDepth.rx - 200.0, WorldStructures.baseY(R, wall) + 260.0)
	g.hp = 1.0e9
	SimJuggle.send(R, g, 600.0, 200.0)
	var two: Array = []
	var step: int = 0
	var held: int = -1
	var freed: bool = false
	for k in range(300):
		SimJuggle.step(R, g, SimConst.DT)
		_collect(R, two)
		if step == 0 and two.size() == 1:
			held = g.meetB
			SimJuggle._arc(R, g, g.jug, -600.0, 500.0, 0.0, false)
			step = 1
		elif step == 1 and SimWrap.sdx(g.x, float(s[1])) > SimDepth.rx + 60.0:
			freed = g.meetB == -1
			SimJuggle._arc(R, g, g.jug, 600.0, 300.0, 0.0, false)
			step = 2
		if two.size() >= 2 or g.jug.phase == SimJuggle.GROUND:
			break
	ok(step == 2 and two == ["stop", "stop"] and held == wall.idx and freed and g.meetB == wall.idx and g.jug.sends == 1, "a body that comes away and hits the same wall again, in one flight, is two meetings (%s, step %d, sends %d, freed between %s)" % [str(two), step, g.jug.sends, str(freed)])
	SimCore.dispose(R)
	# a launched flight
	var q2: Array = _turned()
	var L: SimState = q2[0]
	var lb = q2[1]
	var a = L.fighters[0]
	_place(a, lb.x - SimBox.halfX(lb) - SimDepth.rx - 120.0, WorldStructures.baseY(L, lb) + 220.0)
	a.state = "launched"
	a.hp = 1.0e9
	a.launchT = 1.0
	a.launchPower = 1.0
	a.launchBy = L.fighters[1]
	a.aimB = -1
	a.stunTicks = 0
	a.wallZ = 0
	a.splashed = PackedInt32Array()
	a.flightHits = 0
	a.vx = 900.0
	var lh: Array = []
	var lt0: float = lb.taken
	var t2: int = 0
	var met: float = 0.0
	var far: float = -1.0e9
	while a.state == "launched" and t2 < 200:
		L.dirS.stop = 0.0
		SimFighter.stepLaunched(L, a, SimConst.DT)
		var n0: int = lh.size()
		_collect(L, lh)
		if n0 == 0 and lh.size() > 0:
			met = a.x
		if not lh.is_empty():
			far = maxf(far, SimWrap.sdx(met, a.x))
		t2 += 1
		if not lh.is_empty() and a.y < WorldStructures.baseY(L, lb) + 30.0:
			break
	ok(lh.size() == 1 and far <= 1.0e-6, "a launched body on a turned face sends one building_hit and never goes into the face (%d events %s, %.3f past where it met; the wall took %.3f)" % [lh.size(), str(lh.slice(0, 4)), far, lb.taken - lt0])
	SimCore.dispose(L)


## Every building across the line is in the index, before and after a swing turns the line.
func _swingIndex() -> void:
	var S := _newOff(false)
	var n0: int = 0
	var miss0: int = 0
	for i in _crossing(S):
		n0 += 1
		miss0 += 0 if _indexed(S, i) else 1
	var asked: bool = SimSwing.ask(S, {"deg": 30.0, "cause": "launch"})
	for t in range(600):
		SimCore.step(S)
		S.out.fx.clear()
		if t > 30 and not S.swing.active:
			break
	for t in range(120):   # the far buildings take their new places a share a tick
		SimCore.step(S)
		S.out.fx.clear()
	var n1: int = 0
	var miss1: int = 0
	for i in _crossing(S):
		n1 += 1
		miss1 += 0 if _indexed(S, i) else 1
	ok(asked and n0 > 0 and n1 > 0 and miss0 == 0 and miss1 == 0, "walls off, meet on: a crossing building is in the index before a swing (%d, %d missing) and after it (%d, %d missing)" % [n0, miss0, n1, miss1])
	SimCore.dispose(S)


## A state reused for a match with the meet the other way round builds the same index and plays to the same hashes as a fresh one.
func _reused() -> void:
	for first in [true, false]:
		var sa: Dictionary = OFF.duplicate()
		sa["meet"] = first
		var sb: Dictionary = OFF.duplicate()
		sb["meet"] = not first
		var ai: Dictionary = {"p1": true, "p2": true}
		var S := SimCore.createSim()
		SimCore.newMatch(S, 4, ai, sa)
		for t in range(240):
			SimCore.step(S)
			S.out.fx.clear()
		SimCore.newMatch(S, 4, ai, sb)
		var F := SimCore.createSim()
		SimCore.newMatch(F, 4, ai, sb)
		var sameIdx: bool = str(S.bIdx) == str(F.bIdx)
		var apart: int = -1
		for t in range(600):
			SimCore.step(S)
			SimCore.step(F)
			S.out.fx.clear()
			F.out.fx.clear()
			if SimHash.stateHash(S).gameplay != SimHash.stateHash(F).gameplay:
				apart = t
				break
		ok(sameIdx and apart < 0, "a state reused, meet %s after %s: the same index as a fresh one (%s) and the same hashes (first apart at %d)" % ["on" if not first else "off", "on" if first else "off", str(sameIdx), apart])
		SimCore.dispose(S)
		SimCore.dispose(F)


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
		var unbreakable: int = fails
		_wallsOff(true)
		var walls: int = fails - unbreakable
		print("meet_check negative control %s: unbreakable buildings made %d checks fail, the blinded walls-off rows %d" % ["PASS" if unbreakable > 0 and walls >= 4 else "FAIL", unbreakable, walls])
		quit(0 if unbreakable > 0 and walls >= 4 else 1)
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
	_oneContact()
	_wallsOff(false)
	_swingIndex()
	_reused()
	print("MEET CHECK: %d failed" % fails)
	quit(1 if fails > 0 else 0)
