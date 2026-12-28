extends SceneTree
## The walls' director side (ADR 0015; Game Design's docs/design/rulings-2026-12-19.md sections 1, 4, 5 and 7; sim/director/walls.gd), on
## Simulation's switch (S.wallsOn; a setup's "walls"): godot --headless --path . --script res://sim/director/tools/walls_check.gd
## Every row stages its fight among the standing buildings the line meets on field planet 7 (planetGen 3 with no "touch": the default world (touch 3) never reaches a town in
## two minutes, and its unturned line meets almost none), and sets the walls itself, on and off. -- --only=w1,w3 runs those rows alone.
## W1: a lunge at a rival behind a building arcs over it: never inside it, over its roof by clearBh, and it closes (its blow lands, or it ends
##     in the blow's reach, out of the building). Off (the control): it goes through.
## W2: the climb: a body steered along the line at a building (an approach, a retreat) rises over the roof by clearBh and comes on, never
##     inside; without the climb (the control) it stands pressing the face.
## W3: a pack body's circling place inside a building takes the nearest open place on its circle.
## W4: each swing's own minimum (rest 45, the landmark's 20, a tip's): a swing the stop-short cuts below a rest's minimum isn't taken; one cut
##     above a launch's is taken at its clear angle.
## W5: AI duels and a Pile-On run in a town, the walls on: no body inside a standing building at any tick's end (a launched or down body is
##     World's brunt; a pack body while a swing eases it out is the swing's), and no computer body stuck pressing a face for 3 s.
## W6: a body sent by a blow (a point rush) never arcs, and once its rush has ended it is never inside a building at a tick's end.
## The projectile meeting (S.meetOn, data/fight/meet.json, 21 December) changes what a send does at a face: with it off the send is cut short when
## it's planned (DirWalls.stopShort); with it on it keeps its whole way and meets the face when it gets there (DirWalls._meetSend). So every row
## about a send (W9 to W14) sets the meeting itself, both ways, and holds each to its own rule; what follows the data's switch is W1 to W6 and W8.
## W7: the meeting after a dare arcs over a building between the two, and neither is ever inside it (with the projectile meeting off and on:
##     a dare's meeting is a closing rush, never a send).
## W8: the burst's shove (1,800 a second) into a building is a shove (Combat): it stops at the face, no brunt, no slam, no stagger, no damage. Off
##     (the control): it goes into the building.
## W9: a knock-back's drift at walls.sendLine or faster into a building: World's brunt takes him at it; when no flight reaches it, the
##     drift stops short of its face; under the line (tier 3) it stops short too (W11); with the walls off it is the rush it was.
## W10: a send stops a skin short of the first face (DirWalls.stopShort): a straight one through a building, a bowed one, and a spike down onto a
##      roof; the shorter way is clear, at the same speed; the walls off leave it as it was, and so does the projectile meeting on.
## W11: the sends end to end, the walls on and off: a tier-1 knock's slide at a face (DirLaunch.knock), and Pile-On's medium send (DirHorde._fell).
## W12-W14 (Combat's read): a send cut when it is planned shows its true end everywhere. W12 a knock's drift in the air (kind 3): the knockback
##      cue's distance and end tick, knocked's distance. W13 the heavy recoil's slide off the ground: knocked's distance, the reel (RC_BSL), the
##      cue's end. W14 the knock-back's flip in the air: its end, its air time (RC_AIR). (recoilFlip on for W13 and W14: off on main.)
##      With the projectile meeting on nothing is cut: the cue, the distance and the reel say the way as sent, the body meets the face on it, and
##      the building_hit cue at the face says where it was really stopped, thrown back or let through.
## W16: a player in a gap between two houses, or with a house at the back, is come down to and hit; no circling place is under a house.
## W17: a player high up against a tall house, every circling place on that side inside it: none is sent to the player's own place or hangs there,
##      it goes round to the other side, and a body that is at the player's own place is hit by X, Y and B. So is one just in front of a player whose
##      back is to that wall: no blow climbs the house because the step beside its body would be inside. A blow with no way beside its body stays at the
##      house and comes on its tick. One at a body behind a tall house goes over and arrives.
##      With play.standClear, an enemy that swings doesn't stay standing in the player either. Auto-target off, a tap misses there and a held X hits.
##      A blow that has to come from the body's other side still sends it where the stick points.
## W18: with play.clearCircle, no circling place is nearer the player than 2 bh, at any height, over a town or not, and no waiting body passes through.

const SECTIONS: Array = ["w1", "w2", "w3", "w4", "w5", "w6", "w7", "w8", "w9", "w10", "w11", "w12", "w13", "w14", "w15", "w16", "w17", "w18"]
var fails: int = 0
var checks: int = 0


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
		print("FAIL  " + what)
	else:
		print("ok    " + what)


func _initialize() -> void:
	var run: Array = SECTIONS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			run = a.substr(7).split(",")
	for nm in run:
		if not SECTIONS.has(String(nm)):
			ok(false, "--only: no section %s" % String(nm))
			continue
		call("_" + String(nm))
	print("walls_check: %d row(s) run" % checks)
	print("WALLS: %d check(s) failed" % fails)   # the verdict line (tools/gate.mjs)
	quit(1 if fails > 0 else 0)


## A duel on field planet 7, the walls as asked, both seats players (ai: both the computer's). Pile-On off by name: in Orb's state it is the
## default match, and a computer seat there is an empty one.
## meet: the projectile meeting, -1 as the data has it, 0 off, 1 on.
func _duel(seed: int, walls: bool, ai: bool = false, meet: int = -1) -> SimState:
	var S := SimCore.createSim()
	var o := {"planet": 7, "planetGen": 3, "intro": false, "walls": walls, "v2": [true, true], "horde": false}
	if meet >= 0:
		o["meet"] = meet == 1
	SimCore.newMatch(S, seed, {"p1": ai, "p2": ai}, o)
	return S


## A send followed to its end with the projectile meeting on: steps S for n ticks and reads body f's first building_hit ("" none), what tick
## it came, how far past the face w[1] f ends, and the ticks it ends inside a building after its rush is over and one more tick has passed
## (the contact, half a body's margin wider than the meeting's body, puts it out on the tick after).
func _meets(S: SimState, f, w: Array, n: int, pads: int = 2) -> Dictionary:
	var r := {"hit": "", "b": -1, "tick": -1, "past": 0.0, "inside": 0, "end": -1}
	var me: int = S.fighters.find(f)
	var still: int = 0
	var pad: Array = [SimIntent.new(), SimIntent.new()]
	while pad.size() < pads:
		pad.append(null)
	for t in range(n):
		SimCore.step(S, pad)
		for e in S.out.fx:
			if e.type == "building_hit" and int(e.actor) == me and String(r.hit) == "":
				r.hit = String(e.text)
				r.b = int(e.b)
				r.tick = S.tick
		S.out.fx.clear()
		S.out.feed.clear()
		if f.out:
			break
		still = still + 1 if f.rush == null else 0
		if still == 1:
			r.end = S.tick
		if still > 1 and DirWalls.inside(S, f.x, f.y, f.z) != null:
			r.inside += 1
		r.past = SimWrap.sdx(float(w[1]), f.x)
	return r


## The standing buildings the line meets at depth 0, as [index, near face x, far face x (the body's half width in), roof], the faces in +x
## order, lowest first. The geometry, the walls on or off (the same list both ways: with the walls on World's index takes every one of them).
func _across(S: SimState, minH: float, maxH: float, maxW: float) -> Array:
	var out: Array = []
	for bi in range(S.buildings.size()):
		var b = S.buildings[bi]
		if not b.alive or not SimBox.span(b, 0.0, SimDepth.rx, SimDepth.rz):
			continue
		var lo: float = b.x + SimBox.lo
		var hi: float = b.x + SimBox.hi
		var top: float = WorldStructures.baseY(S, b) + WorldStructures.curH(b)
		var h: float = top - WorldTerrain.groundY(S, b.x, 0.0)
		if h < minH or h > maxH or hi - lo > maxW:
			continue
		out.append([bi, SimWrap.wrap(lo), SimWrap.wrap(hi), top])
	out.sort_custom(func(a, b): return float(a[3]) < float(b[3]))
	return out


## The first of list whose staging spots (each [x from its near face, height over the ground]) are clear of every building; [] for none.
func _pick(S: SimState, list: Array, spots: Array) -> Array:
	for w in list:
		var good: bool = true
		for sp in spots:
			var x: float = SimWrap.wrap(float(w[1]) + float(sp[0]))
			var y: float = WorldTerrain.groundY(S, x, 0.0) + float(sp[1])
			for b in S.buildings:
				if _in(S, b, x, y):
					good = false
					break
			if not good:
				break
		if good:
			return w
	return []


## Whether a body at strip (x, y), depth 0, is inside building b (the contact's test), the walls on or off.
func _in(S: SimState, b, x: float, y: float) -> bool:
	if not b.alive or not SimBox.meets(b, x, 0.0, SimDepth.rx, SimDepth.rz):
		return false
	var gy: float = WorldStructures.baseY(S, b)
	return y >= gy - 2.0 * SimDepth.ry and y <= gy + WorldStructures.curH(b)


func _ground(S: SimState, f, x: float) -> void:
	f.x = SimWrap.wrap(x)
	f.y = WorldTerrain.groundY(S, f.x, 0.0)
	f.vx = 0.0
	f.vy = 0.0


## W1: seat 0 lunges from the middle band (DirBands.begin, as a press there starts it) at a rival standing past a building; both still otherwise.
func _w1() -> void:
	print("-- W1: a lunge at a rival behind a building arcs over it and lands its blow")
	var got: Array = []
	for walls in [true, false]:
		got.append(_w1run(walls))
	var on: Dictionary = got[0]
	var off: Dictionary = got[1]
	var cb: float = float(DirWalls.cfg().clearBh) * DirInterrupt.BH
	ok(bool(on.found) and int(on.inside) == 0 and float(on.over) >= float(on.roof) + 0.9 * cb and bool(on.landed),
		"W1 walls on: the lunge never inside the building (%d ticks), over its roof by %.0f at the least (clearBh %.0f; the roof %.0f), and it closed: in reach of the rival, out of the building, at tick %d (%s)" % [int(on.inside), float(on.over) - float(on.roof), cb, float(on.roof), int(on.at), String(on.how)])
	ok(bool(off.found) and int(off.inside) > 0,
		"W1 walls off (the control): the same lunge goes through the building (%d ticks inside)" % int(off.inside))


func _w1run(walls: bool) -> Dictionary:
	var S: SimState = _duel(5, walls)
	var r := {"found": false, "inside": 0, "over": INF, "roof": 0.0, "landed": false, "at": -1, "how": ""}
	var list: Array = _across(S, 120.0, 900.0, 380.0)
	if list.is_empty():
		SimCore.dispose(S)
		return r
	var w: Array = list[0]
	var b = S.buildings[int(w[0])]
	r.found = true
	r.roof = float(w[3])
	var A = S.fighters[0]
	var D = S.fighters[1]
	_ground(S, A, float(w[1]) - 240.0)
	_ground(S, D, float(w[2]) + 240.0)
	A.face = 1.0
	D.face = -1.0
	for t in range(150):
		if t == 2:
			DirBands.begin(S, A, D, SimAct.LIGHT, 0, S.tick)   # the lunge a middle-band press starts (the director's own, whatever the pad's layout)
		var i := SimIntent.new()
		i.mode = 0
		SimCore.step(S, [i, SimIntent.new()])
		if _in(S, b, A.x, A.y):
			r.inside = int(r.inside) + 1
		var s: float = SimWrap.sdx(float(w[1]), A.x)
		if s >= 0.0 and SimWrap.sdx(A.x, float(w[2])) >= 0.0:
			r.over = minf(float(r.over), A.y)
		for e in S.out.fx:
			if not bool(r.landed) and e.type == "damage" and int(e.victim) == 1 and int(e.attacker) == 0:
				r.landed = true
				r.at = S.tick
				r.how = "its blow landed"
		if not bool(r.landed) and t > 2 and A.rush == null and DirBands.dist(A, D) <= (float(DirBands.data().engageBh) + 1.0) * DirInterrupt.BH and not _in(S, b, A.x, A.y):
			r.landed = true   # the lunge is over and he's in the blow's reach (in Orb's build a blow is a press of its own: none is made here)
			r.at = S.tick
			r.how = "the lunge arrived %.0f from the rival" % DirBands.dist(A, D)
		S.out.fx.clear()
		S.out.feed.clear()
		if bool(r.landed):
			break
	SimCore.dispose(S)
	return r


## W2: a body steered along the line at a building, as the computer steers (DirWalls.steer on its stick), from either side.
func _w2() -> void:
	print("-- W2: the climb: a body steered at a building rises over it by 1 bh and comes on; without it, it presses the face")
	var cb: float = float(DirWalls.cfg().clearBh) * DirInterrupt.BH
	for way in [1.0, -1.0]:
		var on: Dictionary = _w2run(way, true)
		var off: Dictionary = _w2run(way, false)
		ok(bool(on.found) and bool(on.crossed) and int(on.inside) == 0 and float(on.over) >= float(on.roof) + cb * 0.9,
			"W2 %s: steered at a building, it climbs and crosses in %d ticks, never inside (%d), over the roof by %.0f at the least (clearBh %.0f)" % ["toward +x (an approach)" if way > 0.0 else "toward -x (a retreat)", int(on.ticks), int(on.inside), float(on.over) - float(on.roof), cb])
		ok(bool(off.found) and not bool(off.crossed) and float(off.still) >= 180.0,
			"W2 %s, the control (no climb): it presses the face for %d ticks and never crosses" % ["toward +x" if way > 0.0 else "toward -x", int(off.still)])


func _w2run(way: float, climb: bool) -> Dictionary:
	var S: SimState = _duel(9, true)
	S.wayOverOn = false   # W2 is the director's own climb, steered on a player's seat: Simulation's turn would take that seat too
	var r := {"found": false, "crossed": false, "inside": 0, "over": INF, "roof": 0.0, "ticks": 0, "still": 0}
	var list: Array = _across(S, 150.0, 700.0, 600.0)
	if list.is_empty():
		SimCore.dispose(S)
		return r
	var w: Array = list[list.size() - 1]
	var b = S.buildings[int(w[0])]
	r.found = true
	r.roof = float(w[3])
	var f = S.fighters[0]
	var o = S.fighters[1]
	var start: float = float(w[1]) - 300.0 if way > 0.0 else float(w[2]) + 300.0
	var past: float = float(w[2]) if way > 0.0 else float(w[1])
	_ground(S, f, start)
	_ground(S, o, start - way * 2500.0)   # the rival well behind it: nothing in its way but the building
	var lastX: float = f.x
	for t in range(600):
		var i := SimIntent.new()
		i.mode = 0
		i.mx = way
		if climb:
			DirWalls.steer(S, f, i)
		SimCore.step(S, [i, SimIntent.new()])
		S.out.fx.clear()
		S.out.feed.clear()
		if _in(S, b, f.x, f.y):
			r.inside = int(r.inside) + 1
		if SimWrap.sdx(float(w[1]), f.x) >= 0.0 and SimWrap.sdx(f.x, float(w[2])) >= 0.0:
			r.over = minf(float(r.over), f.y)
		r.still = int(r.still) + 1 if absf(SimWrap.sdx(lastX, f.x)) < 0.5 else 0
		lastX = f.x
		if SimWrap.sdx(past, f.x) * way > SimDepth.rx + 10.0:
			r.crossed = true
			r.ticks = t + 1
			break
	SimCore.dispose(S)
	return r


## W3: a seat stood beside a building so that a circling place falls inside it: DirHorde._openPlace gives the nearest open place on the circle.
func _w3() -> void:
	print("-- W3: a pack body's circling place inside a building takes the nearest open place on its circle")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 5, {"p1": false, "p2": true}, {"horde": true, "intro": false, "planet": 7, "planetGen": 3, "walls": true})
	var list: Array = _across(S, 150.0, 900.0, 900.0)
	var found: bool = false
	var good: bool = true
	var said: String = "no building across the line"
	list.reverse()   # the tallest that has open ground before it: a player who stands in the next house has no open place to give
	var at: float = -DirHorde._crowdR() * 0.5
	var w: Array = _pick(S, list, [[at, 0.0], [at, DirHorde._crowdY()]])
	if not w.is_empty():
		var P = S.fighters[0]
		_ground(S, P, float(w[1]) + at)
		var step: float = float(DirWalls.cfg().placeStepDeg) * SimMathx.PI / 180.0
		for n in range(72):
			var ph: float = float(n) * SimMathx.PI / 36.0
			var x: float = SimWrap.wrap(P.x + DirHorde._crowdR() * SimDetMath.sin(ph))
			var y: float = DirHorde._circleY(S, P, false, ph)
			if DirHorde._placeOpen(S, x, y, 0.0):
				continue
			found = true
			var op: Array = DirHorde._openPlace(S, P, 0.0, ph, 0.0)
			var open_: bool = not op.is_empty() and DirHorde._placeOpen(S, float(op[0]), float(op[1]), 0.0)
			# the nearest: no open place on the circle a smaller step away either way
			var k: int = 0
			for m in range(1, int(DirWalls.cfg().placeSteps) + 1):
				var q0: float = ph + float(m) * step
				var q1: float = ph - float(m) * step
				if DirHorde._placeOpen(S, SimWrap.wrap(P.x + DirHorde._crowdR() * SimDetMath.sin(q0)), DirHorde._circleY(S, P, false, q0), 0.0) \
						or DirHorde._placeOpen(S, SimWrap.wrap(P.x + DirHorde._crowdR() * SimDetMath.sin(q1)), DirHorde._circleY(S, P, false, q1), 0.0):
					k = m
					break
			var mine: float = 0.0
			if open_:
				mine = absf(SimWrap.sdx(x, float(op[0])))
			good = good and open_ and k > 0
			said = "place at %.0f deg inside; open place %s, %d step(s) round, %.0f units along" % [ph * 180.0 / SimMathx.PI, str(open_), k, mine]
			break
	ok(found and good, "W3: " + said)
	SimCore.dispose(S)


## W4: each swing's own minimum, and the core's cut that respects it.
func _w4() -> void:
	print("-- W4: each swing's own minimum (rest 45, the landmark's 20, a tip's), and the stop-short that respects it")
	var lm0: float = DirSwing._minDeg()
	DirSwing.setLmForce(1)
	var lm: float = DirSwing.wallMin("launch")
	DirSwing.setLmForce(-1)
	var rest: float = DirSwing.wallMin("rest")
	var tip: float = DirSwing.wallMin("tip")
	ok(rest == float(SimHorde.data().rest.swing.minDeg) and rest == 45.0 and lm == float(DirSwing.cfg().landmark.minDeg) and lm == 20.0 and tip == float(SimHorde.data().tip.minDeg) and DirSwing.wallMin("launch") == lm0,
		"W4: the minimums: a rest's %.0f, the landmark swing's %.0f (with it on), a tip's %.0f, a launch's %.0f now" % [rest, lm, tip, lm0])
	# A staged cut: both seats near a building beside the line; a 60-degree turn either way that the stop-short cuts between a launch's minimum and a rest's.
	var S: SimState = _duel(5, true)
	var A = S.fighters[0]
	var D = S.fighters[1]
	var best: Array = []
	for bi in range(S.buildings.size()):
		var b = S.buildings[bi]
		if not b.alive or SimBox.span(b, 0.0, SimDepth.rx, SimDepth.rz):
			continue
		if absf(b.z) > 700.0 or absf(b.z) < 150.0 or not WorldStructures.near(S, SimWrap.wrap(b.x), 1.0).has(bi):
			continue
		_ground(S, A, b.x - 60.0)
		_ground(S, D, b.x + 60.0)
		for pvOff in [-1500.0, 1500.0]:   # the pivot well back, as the swing's own is: a turn sweeps the pair through what stands beside the line
			for way in [1.0, -1.0]:
				var c: float = SimSwing.clearAngle(S, SimWrap.wrap(b.x + pvOff), 60.0, way)
				if c > lm0 + 1.0 and c < rest - 1.0:
					best = [bi, way, c, SimWrap.wrap(b.x + pvOff)]
					break
			if not best.is_empty():
				break
		if not best.is_empty():
			break
	if best.is_empty():
		ok(false, "W4: no staged cut found (a building beside the line that a turn cuts between %.0f and %.0f degrees)" % [lm0, rest])
		SimCore.dispose(S)
		return
	var pv: float = float(best[3])
	var restTaken: bool = DirSwing._take(S, "rest", A, {"turn": 60.0 * float(best[1]), "id": -1, "kind": "street", "s": 1.0}, {"deg": 60.0 * float(best[1]), "cause": "form", "pivotX": pv}, "pair")
	var restOn: bool = S.swing.active
	var launchTaken: bool = DirSwing._take(S, "launch", A, {"turn": 60.0 * float(best[1]), "id": -1, "kind": "street", "s": 1.0}, {"deg": 60.0 * float(best[1]), "cause": "launch", "pivotX": pv}, "pair")
	var deg: float = absf(float(S.swing.deg)) if S.swing.active else 0.0
	ok(not restTaken and not restOn and launchTaken and absf(deg - float(best[2])) < 0.5,
		"W4: a 60-degree turn the stop-short cuts to %.1f: as a rest (min %.0f) it isn't taken (%s); as a launch (min %.0f) it is, at %.1f" % [float(best[2]), rest, str(restTaken), lm0, deg])
	SimCore.dispose(S)


## W5: AI duels and a Pile-On run in a town, the walls on.
func _w5() -> void:
	print("-- W5: fights in a town, the walls on: nobody inside a building at a tick's end; no computer body stuck at a face")
	for sd in [3, 11]:
		var S: SimState = _duel(sd, true, true)
		var r: Dictionary = _w5run(S, 2400)
		ok(int(r.inside) == 0 and int(r.stuck) == 0 and int(r.near) > 0,
			"W5 duel seed %d: %d body-ticks within 2 bh of a face (%d at one), %d inside a building at a tick's end %s, %d stuck computer bodies (3 s at a face)" % [sd, int(r.near), int(r.atWall), int(r.inside), str(r.first), int(r.stuck)])
		SimCore.dispose(S)
	var H := SimCore.createSim()
	SimCore.newMatch(H, 7, {"p1": false, "p2": true}, {"horde": true, "intro": false, "planet": 7, "planetGen": 3, "walls": true, "v2": [true, true]})
	var hr: Dictionary = _w5run(H, 2400)
	ok(int(hr.inside) == 0 and int(hr.stuck) == 0 and int(hr.near) > 0,
		"W5 Pile-On: %d body-ticks within 2 bh of a face (%d at one), %d inside a building at a tick's end %s, %d stuck computer bodies" % [int(hr.near), int(hr.atWall), int(hr.inside), str(hr.first), int(hr.stuck)])
	SimCore.dispose(H)


## Every body starts in the town (the first seats beside a building across the line); the players stand, the computer and the pack play.
func _w5run(S: SimState, ticks: int) -> Dictionary:
	var r := {"inside": 0, "stuck": 0, "atWall": 0, "near": 0, "first": ""}
	var list: Array = _across(S, 100.0, 2000.0, 2000.0)
	if list.is_empty():
		r.inside = -1
		return r
	var w: Array = list[list.size() - 1]   # the tallest: a fight in the air meets it too
	for k in range(S.fighters.size()):
		var f = S.fighters[k]
		if S.hordeOn and f.out:
			continue
		_ground(S, f, (float(w[1]) - 150.0 - 40.0 * float(k)) if k % 2 == 0 else (float(w[2]) + 150.0 + 40.0 * float(k)))
	var still: Dictionary = {}
	var seen: Dictionary = {}
	for t in range(ticks):
		var ins: Array = []
		for k in range(mini(2, S.fighters.size())):
			ins.append(null if S.fighters[k].ai != null else SimIntent.new())
		for k in range(2, S.fighters.size()):
			ins.append(null)
		for k in range(mini(2, S.fighters.size())):
			var P = S.fighters[k]
			if P.ai == null:
				P.hp = P.maxhp
		var x0: Array = []
		for f in S.fighters:
			x0.append(f.x)
		SimCore.step(S, ins)
		S.out.fx.clear()
		S.out.feed.clear()
		if S.hordeOn and S.horde.over != 0:
			break
		for k in range(S.fighters.size()):
			var f = S.fighters[k]
			if (S.hordeOn and f.out) or f.state == "launched" or f.state == "down" or f.rush != null:
				still.erase(k)
				continue
			if S.hordeOn and f.hd != null and f.hd.kind != 0 and S.swing != null and S.swing.active:
				continue
			if DirWalls.inside(S, f.x, f.y, f.z) != null:
				r.inside = int(r.inside) + 1
				if String(r.first) == "":
					r.first = "(first: slot %d at tick %d, %s)" % [k, S.tick, String(f.state)]
			var steered: bool = f.ai != null or (S.hordeOn and f.hd != null and f.hd.kind != 0)
			var dir: float = signf(f.input.mx) if f.input != null else 0.0
			var face: bool = dir != 0.0 and DirWalls.ahead(S, f.x, f.y, f.z, dir, SimDepth.rx + 2.0) > -INF
			if face:
				r.atWall = int(r.atWall) + 1
			if DirWalls.ahead(S, f.x, f.y, f.z, 1.0, 2.0 * DirInterrupt.BH) > -INF or DirWalls.ahead(S, f.x, f.y, f.z, -1.0, 2.0 * DirInterrupt.BH) > -INF:
				r.near = int(r.near) + 1
			if steered and face and absf(SimWrap.sdx(float(x0[k]), f.x)) < 0.5 and absf(f.vy) < 1.0:
				still[k] = int(still.get(k, 0)) + 1
				if int(still[k]) == 180 and not seen.has(k):
					seen[k] = true
					r.stuck = int(r.stuck) + 1
			else:
				still.erase(k)
	return r


## W6: a body sent by a blow (a point rush, as a recoil shove's or Pile-On's medium send) through a building: it never arcs (Game Design's
## ruling on section 2, 19 December), and once its rush has ended it is never inside at a tick's end. (While it flies it goes through: its
## stop at a face below 1,500 units a second is the next cut's.)
func _w6() -> void:
	print("-- W6: a body sent by a blow never arcs, and is out of a building by the tick its rush ends")
	var S: SimState = _duel(5, true)
	var list: Array = _across(S, 150.0, 900.0, 900.0)
	if list.is_empty():
		ok(false, "W6: no building across the line")
		SimCore.dispose(S)
		return
	var w: Array = list[list.size() - 1]
	var b = S.buildings[int(w[0])]
	var A = S.fighters[0]
	_ground(S, A, float(w[1]) - 200.0)
	_ground(S, S.fighters[1], float(w[2]) + 2000.0)
	var mid: float = SimWrap.wrap(float(w[1]) + SimWrap.sdx(float(w[1]), float(w[2])) * 0.5)
	var r := SimState.Rush.new()
	r.px = mid
	r.py = WorldTerrain.groundY(S, mid, 0.0) + 10.0
	r.end = S.T + 6.0 * SimConst.DT
	A.rush = r
	var flying: int = 0
	var after: int = 0
	var ended: int = -1
	var top: float = -INF
	for t in range(12):
		SimCore.step(S, [SimIntent.new(), SimIntent.new()])
		S.out.fx.clear()
		S.out.feed.clear()
		if A.rush != null:
			top = maxf(top, A.y)
			if _in(S, b, A.x, A.y):
				flying += 1
		else:
			if ended < 0:
				ended = S.tick
			if _in(S, b, A.x, A.y):
				after += 1
	ok(ended > 0 and after == 0 and top < float(w[3]),
		"W6: a sent body's rush through a building (to tick %d) never arcs (its highest %.0f, the roof %.0f), and is never inside once it has ended (%d ticks; %d ticks inside while it flew, the next cut's)" % [ended, top, float(w[3]), after, flying])
	SimCore.dispose(S)


## W7: the meeting after a dare (DirBands.meet: both rush to the middle) with a building between them: both arc over it, and neither is ever
## inside it at a tick's end.
func _w7() -> void:
	print("-- W7: the meeting after a dare arcs over a building between the two")
	for meet in [0, 1]:
		_w7run(meet)


func _w7run(meet: int) -> void:
	var S: SimState = _duel(5, true, false, meet)
	var list: Array = _across(S, 120.0, 900.0, 380.0)
	if list.is_empty():
		ok(false, "W7: no building across the line")
		SimCore.dispose(S)
		return
	var w: Array = list[0]
	var b = S.buildings[int(w[0])]
	var A = S.fighters[0]
	var D = S.fighters[1]
	_ground(S, A, float(w[1]) - 240.0)
	_ground(S, D, float(w[2]) + 240.0)
	DirBands.meet(S, A, D, SimAct.LIGHT, 0, S.tick)
	var inside: int = 0
	var over: Array = [INF, INF]
	for t in range(60):
		SimCore.step(S, [SimIntent.new(), SimIntent.new()])
		S.out.fx.clear()
		S.out.feed.clear()
		for k in range(2):
			var f = S.fighters[k]
			if _in(S, b, f.x, f.y):
				inside += 1
			if f.rush != null and SimWrap.sdx(float(w[1]), f.x) >= 0.0 and SimWrap.sdx(f.x, float(w[2])) >= 0.0:
				over[k] = minf(float(over[k]), f.y)
	ok(inside == 0 and float(over[0]) >= float(w[3]) and float(over[1]) >= float(w[3]),
		"W7, the projectile meeting %s: neither inside the building at a tick's end (%d), each over its roof while over it (the lowest %.0f and %.0f, the roof %.0f)" % ["on" if meet == 1 else "off", inside, float(over[0]), float(over[1]), float(w[3])])
	SimCore.dispose(S)


## W8: seat 1 stands a little short of a building's face on the ground, seat 0 behind it bursts (DirInterrupt.burst): the shove carries him to the
## face and no further.
func _w8() -> void:
	print("-- W8: the burst's shove into a building stops at the face: no brunt, no slam, no stagger, no damage")
	var got: Array = []
	for walls in [true, false]:
		got.append(_w8run(walls))
	var on: Dictionary = got[0]
	var off: Dictionary = got[1]
	ok(bool(on.found) and bool(on.shoved) and int(on.inside) == 0 and float(on.reach) < 2.0 and not bool(on.slammed),
		"W8 walls on: the burst shoved him (%s) to the face (%.1f short of it at the nearest) and never inside (%d ticks); no brunt, slam, stagger or damage (%s)" % [str(on.shoved), float(on.reach), int(on.inside), String(on.why)])
	ok(bool(off.found) and int(off.inside) > 0, "W8 walls off (the control): the same shove goes into the building (%d ticks)" % int(off.inside))


func _w8run(walls: bool) -> Dictionary:
	var S: SimState = _duel(5, walls)
	var r := {"found": false, "shoved": false, "inside": 0, "reach": INF, "slammed": false, "why": "none"}
	var list: Array = _across(S, 120.0, 900.0, 900.0)
	if list.is_empty():
		SimCore.dispose(S)
		return r
	var w: Array = list[0]
	var b = S.buildings[int(w[0])]
	r.found = true
	var f = S.fighters[0]
	var o = S.fighters[1]
	_ground(S, o, float(w[1]) - 90.0)
	_ground(S, f, float(w[1]) - 210.0)
	f.face = 1.0
	o.face = -1.0
	SimCore.step(S, [SimIntent.new(), SimIntent.new()])
	S.out.fx.clear()
	S.out.feed.clear()
	f.ki = 100.0
	var hp0: float = o.hp
	r.shoved = DirInterrupt.burst(S, f) and o.vx > 0.0
	for t in range(90):
		SimCore.step(S, [SimIntent.new(), SimIntent.new()])
		for e in S.out.fx:
			if e.type == "cue" and int(e.actor) == 1 and (String(e.kind) == "knock_wall" or String(e.kind).contains("slam")):
				r.slammed = true
				r.why = "cue " + String(e.kind)
		S.out.fx.clear()
		S.out.feed.clear()
		if _in(S, b, o.x, o.y):
			r.inside = int(r.inside) + 1
		r.reach = minf(float(r.reach), absf(SimWrap.sdx(o.x, float(w[1]))))
		if o.state == "launched" or int(o.aimB) >= 0 or o.stunTicks > 0 or o.hp < hp0:
			r.slammed = true
			r.why = "state %s, aimB %d, stun %d, hp %.0f of %.0f" % [String(o.state), int(o.aimB), int(o.stunTicks), o.hp, hp0]
	SimCore.dispose(S)
	return r


## W9: seat 1 in the air short of a building, seat 0 behind him knocks him back toward it (DirLaunch.knock, its aimed wall off): a tier-4 drift
## (8 bh in driftTicks, 1,800 a second) at or over the line; a tier-3 one under it.
func _w9() -> void:
	print("-- W9: a knock-back's drift at or over walls.sendLine into a building takes World's brunt there; under the line, or the walls off, it's the rush it was")
	var a: Dictionary = _w9run(4.0, true)
	var b: Dictionary = _w9run(4.0, false)
	var c: Dictionary = _w9run(3.0, true, false, 0)
	ok(bool(a.found) and int(a.aim) == int(a.b) and String(a.state) == "launched" and not bool(a.rush),
		"W9 tier 4 (%.0f a second, the line %.0f), walls on: the brunt takes him at the building in his way (aimed at %d, the building %d; %s)" % [float(a.sp), float(DirWalls.cfg().sendLine), int(a.aim), int(a.b), String(a.state)])
	ok(bool(b.found) and int(b.aim) < 0 and bool(b.rush), "W9 tier 4, walls off (the control): the rush it was (aimed at %d, a rush %s)" % [int(b.aim), str(b.rush)])
	ok(bool(c.found) and int(c.aim) < 0 and bool(c.rush) and float(c.gap) >= 0.0 and float(c.gap) < 1.0 and int(c.inside) == 0, "W9 tier 3 (%.0f a second, under the line), walls on: no brunt (aimed at %d), a rush (%s) that stops short of the face (it ends %.2f from it), never inside (%d)" % [float(c.sp), int(c.aim), str(c.rush), float(c.gap), int(c.inside)])
	var d: Dictionary = _w9run(4.0, true, true, 0)
	ok(bool(d.found) and int(d.aim) < 0 and bool(d.rush) and float(d.gap) >= 0.0 and float(d.gap) < 1.0 and int(d.inside) == 0,
		"W9 tier 4, walls on, no flight reaching the building (World's fallback): the drift stops short of its face (it ends %.2f from it) and is never inside (%d ticks)" % [float(d.gap), int(d.inside)])
	for row in [[3.0, false, "tier 3"], [4.0, true, "tier 4, no flight reaching"]]:   # the meeting on: the drift keeps its whole way and meets that building
		var m: Dictionary = _w9run(float(row[0]), true, bool(row[1]), 1)
		ok(bool(m.found) and int(m.aim) < 0 and bool(m.rush) and float(m.gap) < 0.0 and _met(m.meets, int(m.b)),
			"W9 %s, walls on, the projectile meeting on: no brunt (aimed at %d), its whole way kept (it was sent %.0f past the face), and %s" % [String(row[2]), int(m.aim), -float(m.gap), _metSaid(m.meets)])


## A send met building b's face (_meets) and went where the meeting's word says: past the face only through it, else on this side (a body's half
## width in at most: the meeting's own face is a little inside the contact's), and never left inside a building.
func _met(m: Dictionary, b: int) -> bool:
	if int(m.b) != b or int(m.inside) != 0:
		return false
	match String(m.hit):
		"through":
			return float(m.past) > 0.0
		"bounce", "embed", "stop", "glance":
			return float(m.past) < SimDepth.rx
	return false


func _metSaid(m: Dictionary) -> String:
	if String(m.hit) == "":
		return "it met nothing; it ended %.0f past the face, inside a building %d ticks" % [float(m.past), int(m.inside)]
	return "it met building %d (%s) at tick %d and ended %.0f %s the face, inside a building %d ticks" % [int(m.b), String(m.hit), int(m.tick), absf(float(m.past)), "past" if float(m.past) > 0.0 else "before", int(m.inside)]


func _w9run(tier: float, walls: bool, noPlan: bool = false, meet: int = -1) -> Dictionary:
	var S: SimState = _duel(5, walls, false, meet)
	var r := {"found": false, "aim": -1, "b": -1, "state": "", "rush": false, "sp": 0.0, "gap": -1.0, "inside": 0}
	var w: Array = _pick(S, _across(S, 400.0, 3000.0, 900.0), [[-150.0, 200.0], [-260.0, 200.0]])
	if w.is_empty():
		SimCore.dispose(S)
		return r
	r.found = true
	r.b = int(w[0])
	var A = S.fighters[0]
	var D = S.fighters[1]
	_ground(S, D, float(w[1]) - 150.0)
	_ground(S, A, float(w[1]) - 260.0)
	D.y += 200.0
	A.y += 200.0
	A.face = 1.0
	D.face = -1.0
	A.tier = tier
	var kb: Dictionary = DirLaunch.data().knockBack
	r.sp = float(kb.distBh[int(tier) - 1]) * DirLaunch.BH / (float(kb.driftTicks) * SimConst.DT)
	DirLaunch.setWallForce(0)
	DirLaunch.wallsNoPlanForTests = noPlan
	DirLaunch.knock(S, A, D)
	DirLaunch.wallsNoPlanForTests = false
	DirLaunch.setWallForce(-1)
	r.aim = int(D.aimB)
	r.state = String(D.state)
	r.rush = D.rush != null
	if D.rush != null:
		r.gap = SimWrap.sdx(D.rush.px, float(w[1]))   # the rush's end short of the face (the face counts the body's half width)
	var b = S.buildings[int(w[0])]
	if meet == 1:
		r["meets"] = _meets(S, D, w, 40)
		SimCore.dispose(S)
		return r
	for t in range(40):
		SimCore.step(S, [SimIntent.new(), SimIntent.new()])
		S.out.fx.clear()
		S.out.feed.clear()
		if _in(S, b, D.x, D.y):
			r.inside = int(r.inside) + 1
	SimCore.dispose(S)
	return r


## W10: DirWalls.stopShort on rushes made here, against the lowest building across the line.
func _w10() -> void:
	print("-- W10: a send stops a skin short of the first face: straight, bowed, and a spike onto a roof")
	var S: SimState = _duel(5, true, false, 0)
	var list: Array = _across(S, 150.0, 900.0, 900.0)
	if list.is_empty():
		ok(false, "W10: no building across the line")
		SimCore.dispose(S)
		return
	var w: Array = list[0]
	var b = S.buildings[int(w[0])]
	var f = S.fighters[0]
	_ground(S, S.fighters[1], float(w[2]) + 3000.0)
	var gy: float = WorldTerrain.groundY(S, float(w[1]), 0.0)
	# (a) straight, at a third of the roof's height, from 200 before the face to 200 past the far one
	_ground(S, f, float(w[1]) - 200.0)
	f.y = gy + (float(w[3]) - gy) / 3.0
	var r := SimState.Rush.new()
	r.px = SimWrap.wrap(float(w[2]) + 200.0)
	r.py = f.y
	var len0: float = absf(SimWrap.sdx(f.x, r.px))
	var t: float = DirWalls.stopShort(S, f, r, 30.0)
	var gap: float = SimWrap.sdx(r.px, float(w[1]))
	ok(gap >= 0.0 and gap < 1.0 and DirWalls._firstIn(S, f.x, f.y, r.px, r.py, 0.0, 0.0) > 1.0 and absf(t - round(30.0 * 200.0 / len0)) <= 1.0,
		"W10 straight: ends %.3f short of the face, its way clear, in %.0f of its 30 ticks (the same speed: %.1f)" % [gap, t, 30.0 * 200.0 / len0])
	# (b) bowed (1 bh up), the same way
	var rb := SimState.Rush.new()
	rb.px = SimWrap.wrap(float(w[2]) + 200.0)
	rb.py = f.y
	rb.arc = DirInterrupt.BH
	var tb: float = DirWalls.stopShort(S, f, rb, 30.0)
	ok(tb >= 1.0 and tb < 30.0 and DirWalls._firstIn(S, f.x, f.y, rb.px, rb.py, rb.arc, 0.0) > 1.0 and DirWalls.inside(S, rb.px, rb.py, 0.0) == null,
		"W10 bowed: stops short in %.0f ticks, its shorter way clear and its end outside (bow %.0f of %.0f)" % [tb, rb.arc, DirInterrupt.BH])
	# (c) a spike straight down from 300 over the roof's middle to the ground under it
	var mid: float = SimWrap.wrap(float(w[1]) + SimWrap.sdx(float(w[1]), float(w[2])) * 0.5)
	f.x = mid
	f.y = float(w[3]) + 300.0
	var rs := SimState.Rush.new()
	rs.px = mid
	rs.py = WorldTerrain.groundY(S, mid, 0.0)
	var ts: float = DirWalls.stopShort(S, f, rs, 12.0)
	ok(rs.py >= float(w[3]) and rs.py - float(w[3]) < 1.0 and ts < 12.0,
		"W10 spike: stops on the roof (%.3f over it) in %.0f of 12 ticks" % [rs.py - float(w[3]), ts])
	# (d) the walls off: untouched
	var S2: SimState = _duel(5, false)
	var f2 = S2.fighters[0]
	f2.x = SimWrap.wrap(float(w[1]) - 200.0)
	f2.y = gy + 50.0
	var r2 := SimState.Rush.new()
	r2.px = SimWrap.wrap(float(w[2]) + 200.0)
	r2.py = f2.y
	var px0: float = r2.px
	ok(DirWalls.stopShort(S2, f2, r2, 30.0) == 30.0 and r2.px == px0, "W10 walls off: the rush as it was")
	SimCore.dispose(S2)
	# (e) the walls on and the projectile meeting on: all three as they were, and a bowed one flown meets the face (W15 flies the straight one and the spike)
	var S3: SimState = _duel(5, true, false, 1)
	var f3 = S3.fighters[0]
	_ground(S3, S3.fighters[1], float(w[2]) + 3000.0)
	_ground(S3, f3, float(w[1]) - 200.0)
	f3.y = gy + (float(w[3]) - gy) / 3.0
	var kept: bool = true
	for bow in [0.0, DirInterrupt.BH]:
		var r3 := SimState.Rush.new()
		r3.px = SimWrap.wrap(float(w[2]) + 200.0)
		r3.py = f3.y
		r3.arc = bow
		var px3: float = r3.px
		kept = kept and DirWalls.stopShort(S3, f3, r3, 30.0) == 30.0 and r3.px == px3 and r3.arc == bow
		if bow != 0.0:
			r3.end = S3.T + 30.0 * SimConst.DT
			f3.rush = r3
			f3.state = "hit"
	var rs3 := SimState.Rush.new()
	rs3.px = mid
	rs3.py = WorldTerrain.groundY(S3, mid, 0.0)
	var spiked: float = rs3.py
	var fx3: float = f3.x
	var fy3: float = f3.y
	f3.x = mid
	f3.y = float(w[3]) + 300.0
	kept = kept and DirWalls.stopShort(S3, f3, rs3, 12.0) == 12.0 and rs3.py == spiked
	f3.x = fx3
	f3.y = fy3
	ok(kept, "W10 the projectile meeting on: a straight send, a bowed one and a spike keep their whole way")
	var m3: Dictionary = _meets(S3, f3, w, 50)
	ok(_met(m3, int(w[0])), "W10 the projectile meeting on: the bowed one flown: %s" % _metSaid(m3))
	SimCore.dispose(S3)
	SimCore.dispose(S)


## W11: the real sends. A tier-1 knock-back on the ground 120 before a face (its slide: 3.5 bh in slideTicks, under the line), and Pile-On's
## medium send of a pack body 40 before one (1 bh in 6 ticks). Each is followed until it has ended.
func _w11() -> void:
	print("-- W11: the sends end to end: a knock's slide and Pile-On's medium send stop at a face")
	for walls in [true, false]:
		var k: Dictionary = _w11knock(walls, 0)
		var h: Dictionary = _w11send(walls, 0)
		if walls:
			ok(bool(k.found) and int(k.inside) == 0 and float(k.near) < 2.0,
				"W11 walls on, a tier-1 knock's slide: never inside (%d ticks), it reached the face (%.2f short at the nearest)" % [int(k.inside), float(k.near)])
			ok(bool(h.found) and int(h.inside) == 0 and bool(h.sent) and float(h.gap) >= 0.0 and float(h.gap) < 1.0,
				"W11 walls on, Pile-On's medium send: never inside before it went away (%d ticks; sent %s, %.2f short of the face at its end)" % [int(h.inside), str(h.sent), float(h.gap)])
		else:
			ok(bool(k.found) and (int(k.inside) > 0 or bool(k.bump)), "W11 walls off (the control), the knock's slide: into the building (%d ticks), or World's bump stopped it (%s)" % [int(k.inside), str(k.bump)])
			ok(bool(h.found) and int(h.inside) > 0, "W11 walls off (the control), the medium send: into the building (%d ticks)" % int(h.inside))
	var km: Dictionary = _w11knock(true, 1)
	ok(bool(km.found) and _met(km.meets, int(km.b)), "W11 walls on, the projectile meeting on, a tier-1 knock's slide: %s" % _metSaid(km.meets))
	var hm: Dictionary = _w11send(true, 1)
	ok(bool(hm.found) and bool(hm.sent) and _met(hm.meets, int(hm.b)), "W11 walls on, the projectile meeting on, Pile-On's medium send: %s" % _metSaid(hm.meets))


func _w11knock(walls: bool, meet: int) -> Dictionary:
	var S: SimState = _duel(5, walls, false, meet)
	var r := {"found": false, "inside": 0, "near": INF, "bump": false, "b": -1, "meets": {"hit": "", "past": 0.0, "inside": 0}}
	var w: Array = _pick(S, _across(S, 150.0, 900.0, 900.0), [[-120.0, 0.0], [-230.0, 0.0]])
	if w.is_empty():
		SimCore.dispose(S)
		return r
	var b = S.buildings[int(w[0])]
	r.found = true
	var A = S.fighters[0]
	var D = S.fighters[1]
	_ground(S, D, float(w[1]) - 120.0)
	_ground(S, A, float(w[1]) - 230.0)
	A.face = 1.0
	D.face = -1.0
	A.tier = 1.0
	DirLaunch.setWallForce(0)
	DirLaunch.knock(S, A, D)
	DirLaunch.setWallForce(-1)
	r.bump = DirInterrupt.gi(D, DirInterrupt.BUMP_AT) > 0
	r.b = int(w[0])
	if meet == 1:
		r.meets = _meets(S, D, w, 40)
		SimCore.dispose(S)
		return r
	for t in range(40):
		SimCore.step(S, [SimIntent.new(), SimIntent.new()])
		S.out.fx.clear()
		S.out.feed.clear()
		if _in(S, b, D.x, D.y):
			r.inside = int(r.inside) + 1
		r.near = minf(float(r.near), absf(SimWrap.sdx(D.x, float(w[1]))))
	SimCore.dispose(S)
	return r


func _w11send(walls: bool, meet: int) -> Dictionary:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 5, {"p1": false, "p2": true}, {"horde": true, "intro": false, "planet": 7, "planetGen": 3, "walls": walls, "meet": meet == 1, "hordeFlight": false})
	var r := {"found": false, "inside": 0, "sent": false, "gap": -1.0, "b": -1, "meets": {"hit": "", "past": 0.0, "inside": 0}}
	var M = null
	for t in range(1200):   # the first wave's bodies in the crowd (felling one before then clears an empty wave)
		SimCore.step(S, [SimIntent.new(), SimIntent.new(), null, null, null])
		S.out.fx.clear()
		S.out.feed.clear()
		for k in range(SimHorde.seats, SimHorde.seats + SimHorde.places):
			if not S.fighters[k].out and S.fighters[k].hd.phase == 2 and int(S.horde.up) >= 2:
				M = S.fighters[k]
				break
		if M != null:
			break
	var w: Array = _pick(S, _across(S, 150.0, 900.0, 900.0), [[-40.0, 0.0], [-140.0, 0.0]])
	if w.is_empty() or M == null:
		SimCore.dispose(S)
		return r
	var b = S.buildings[int(w[0])]
	r.found = true
	var A = S.fighters[0]
	_ground(S, M, float(w[1]) - 40.0)
	_ground(S, A, float(w[1]) - 140.0)
	A.face = 1.0
	M.hd.phase = 2
	DirHorde._fell(S, A, M, 2)
	r.sent = M.rush != null
	if M.rush != null:
		r.gap = SimWrap.sdx(M.rush.px, float(w[1]))
	r.b = int(w[0])
	if meet == 1:
		r.meets = _meets(S, M, w, 12, 5)
		SimCore.dispose(S)
		return r
	for t in range(12):
		SimCore.step(S, [SimIntent.new(), SimIntent.new(), null, null, null])
		S.out.fx.clear()
		S.out.feed.clear()
		if M.out:
			break
		if _in(S, b, M.x, M.y):
			r.inside = int(r.inside) + 1
	SimCore.dispose(S)
	return r


## W12: seat 1 in the air 60 short of a building's face, knocked back toward it at tier 3 (a drift, under the line).
func _w12() -> void:
	print("-- W12: a knock's drift in the air cut short: its cue, its windows and its distance see the true end")
	for meet in [0, 1]:
		_w12run(meet)


func _w12run(meet: int) -> void:
	var S: SimState = _duel(5, true, false, meet)
	var w: Array = _pick(S, _across(S, 400.0, 3000.0, 900.0), [[-60.0, 200.0], [-170.0, 200.0]])
	if w.is_empty():
		ok(false, "W12: no staging")
		SimCore.dispose(S)
		return
	var A = S.fighters[0]
	var D = S.fighters[1]
	_ground(S, D, float(w[1]) - 60.0)
	_ground(S, A, float(w[1]) - 170.0)
	D.y += 200.0
	A.y += 200.0
	A.face = 1.0
	A.tier = 3.0
	DirLaunch.setWallForce(0)
	DirLaunch.knock(S, A, D)
	DirLaunch.setWallForce(-1)
	var cue = null
	for e in S.out.fx:
		if e.type == "knockback" and int(e.victim) == 1:
			cue = e
	var trueD: float = absf(SimWrap.sdx(D.x, D.rush.px)) if D.rush != null else -1.0
	var endT: int = int(round((D.rush.end - S.T) / SimConst.DT)) + S.tick if D.rush != null else -1
	if meet == 1:
		var full: float = float(DirLaunch.data().knockBack.distBh[2]) * DirLaunch.BH
		var said: bool = cue != null and String(cue.kind) == "drift" and absf(float(cue.amount) - full) < 0.01 and int(cue.n) == endT
		var m: Dictionary = _meets(S, D, w, 40)
		ok(said and _met(m, int(w[0])) and int(m.tick) <= endT and int(m.end) <= endT,
			"W12, the projectile meeting on: the cue says the drift as sent (%.0f of %.0f, ending tick %d); %s, its rush over by tick %d" % [float(cue.amount) if cue != null else -1.0, full, endT, _metSaid(m), int(m.end)])
		SimCore.dispose(S)
		return
	ok(D.rush != null and cue != null and String(cue.kind) == "drift" and absf(float(cue.amount) - trueD) < 0.01 and int(cue.n) == endT and trueD < 61.0,
		"W12: the drift's cue says %.2f (the true way %.2f, cut from %.0f) ending tick %d (the rush's %d)" % [float(cue.amount) if cue != null else -1.0, trueD, float(DirLaunch.data().knockBack.distBh[2]) * DirLaunch.BH, int(cue.n) if cue != null else -1, endT])
	SimCore.dispose(S)


## A duel with the recoil flips on (off on main and in Orb's state: the rows turn them on as their own setup, before the match sizes them).
func _recoilDuel(seed: int, meet: int) -> SimState:
	var c: Dictionary = DirRecoil.cfg()
	var was: bool = bool(c.get("enabled", false))
	c["enabled"] = true
	var S: SimState = _duel(seed, true, false, meet)
	c["enabled"] = was
	return S


## W13: the heavy recoil's slide (DirRecoil.heavyRecoil) of seat 1 in the air, 40 short of a face, 1.5 bh due.
func _w13() -> void:
	print("-- W13: the heavy recoil's slide off the ground cut short: knocked's distance, the reel and the cue see the true end")
	for meet in [0, 1]:
		_w13run(meet)


func _w13run(meet: int) -> void:
	var c: Dictionary = DirRecoil.cfg()
	var was: bool = bool(c.get("enabled", false))
	var S: SimState = _recoilDuel(5, meet)
	c["enabled"] = true
	var w: Array = _pick(S, _across(S, 400.0, 3000.0, 900.0), [[-40.0, 200.0], [-150.0, 200.0]])
	if w.is_empty():
		c["enabled"] = was
		ok(false, "W13: no staging")
		SimCore.dispose(S)
		return
	var f = S.fighters[0]
	var o = S.fighters[1]
	_ground(S, o, float(w[1]) - 40.0)
	_ground(S, f, float(w[1]) - 150.0)
	o.y += 200.0
	f.y += 200.0
	f.face = 1.0
	o.face = -1.0
	var ex := SimState.Exchange.new()
	ex.A = f
	ex.D = o
	var took: bool = DirRecoil.heavyRecoil(S, ex, f, o)
	var trueD: float = absf(SimWrap.sdx(o.x, o.rush.px)) if o.rush != null else -1.0
	var ticks: int = int(round((o.rush.end - S.T) / SimConst.DT)) if o.rush != null else -1
	var dist: int = DirRecoil._g(o, DirRecoil.RC_DIST)
	var bsl: int = DirRecoil._g(o, DirRecoil.RC_BSL)
	var inside: int = 0
	if meet == 1:
		var m: Dictionary = _meets(S, o, w, 30)
		c["enabled"] = was
		ok(took and absf(trueD - 1.5 * DirInterrupt.BH) < 0.01 and dist == int(trueD) and bsl == ticks and _met(m, int(w[0])) and int(m.end) >= 0,
			"W13, the projectile meeting on: the recoil (%s) keeps its 1.5 bh (%.1f, knocked's distance %d) and its %d ticks (the reel %d); %s" % [str(took), trueD, dist, ticks, bsl, _metSaid(m)])
		SimCore.dispose(S)
		return
	for t in range(30):
		SimCore.step(S, [SimIntent.new(), SimIntent.new()])
		S.out.fx.clear()
		S.out.feed.clear()
		if DirWalls.inside(S, o.x, o.y, 0.0) != null:
			inside += 1
	c["enabled"] = was
	ok(took and trueD >= 0.0 and trueD < 41.0 and dist == int(trueD) and bsl == ticks and ticks < 8 and inside == 0,
		"W13: the recoil (%s) cut to %.2f of 1.5 bh over %d of 8 ticks; knocked's distance %d, the reel %d, never inside (%d)" % [str(took), trueD, ticks, dist, bsl, inside])
	SimCore.dispose(S)


## W14: the knock-back's flip (DirRecoil._flip) in the air, out of a drift cut at a face: it lands a skin short of it.
func _w14() -> void:
	print("-- W14: the knock-back's flip in the air cut short: its end and its air time see the true end")
	for meet in [0, 1]:
		_w14run(meet)


func _w14run(meet: int) -> void:
	var c: Dictionary = DirRecoil.cfg()
	var was: bool = bool(c.get("enabled", false))
	var S: SimState = _recoilDuel(5, meet)
	c["enabled"] = true
	var w: Array = _pick(S, _across(S, 400.0, 3000.0, 900.0), [[-30.0, 200.0], [-140.0, 200.0]])
	if w.is_empty():
		c["enabled"] = was
		ok(false, "W14: no staging")
		SimCore.dispose(S)
		return
	var A = S.fighters[0]
	var D = S.fighters[1]
	_ground(S, D, float(w[1]) - 30.0)
	_ground(S, A, float(w[1]) - 140.0)
	D.y += 200.0
	A.y += 200.0
	A.face = 1.0
	A.tier = 1.0
	DirLaunch.setWallForce(0)
	DirLaunch.knock(S, A, D)
	DirLaunch.setWallForce(-1)
	DirRecoil._flip(S, D)   # at once: the drift, cut at the face, is two ticks long
	var flipped: bool = D.rush != null and DirRecoil._g(D, DirRecoil.RC_AIR) > 0
	var gap: float = SimWrap.sdx(D.rush.px, float(w[1])) if D.rush != null else -1.0
	var air: int = DirRecoil._g(D, DirRecoil.RC_AIR)
	var ticks: int = int(round((D.rush.end - S.T) / SimConst.DT)) if D.rush != null else -1
	var inside: int = 0
	if meet == 1:
		var m: Dictionary = _meets(S, D, w, 30)
		c["enabled"] = was
		ok(flipped and gap < 0.0 and air == ticks and ticks == int(c.flipTicks) and _met(m, int(w[0])),
			"W14, the projectile meeting on: the flip (%s) keeps its whole way (sent %.0f past the face) and its %d ticks in the air (RC_AIR %d); %s" % [str(flipped), -gap, ticks, air, _metSaid(m)])
		SimCore.dispose(S)
		return
	for t in range(30):
		SimCore.step(S, [SimIntent.new(), SimIntent.new()])
		S.out.fx.clear()
		S.out.feed.clear()
		if DirWalls.inside(S, D.x, D.y, 0.0) != null:
			inside += 1
	c["enabled"] = was
	ok(flipped and gap >= 0.0 and gap < 1.0 and air == ticks and ticks < int(c.flipTicks) and inside == 0,
		"W14: the flip (%s) lands %.3f short of the face, in the air for %d of %d ticks (RC_AIR %d), never inside (%d)" % [str(flipped), gap, ticks, int(c.flipTicks), air, inside])
	SimCore.dispose(S)


## W15 (the projectile meeting, docs/architecture/projectile-meet.md, Encounter's part): with the meet on, a send meets the first face on
## its way through SimMeet.meet, and goes on by what it decides. Each row sends a body as a point rush straight at a face on field planet 7,
## its speed set from the building's own strength at that height (E = (speed / 900)^2 against it), so the outcome it's after is the one
## the rules give: a bounce and an embed on a tower, a crash through a house, a glance off a tower, a stop at a tower, a spike onto a roof.
## Read: the building_hit it sent (its text, the outcome) and where the body goes after. Then the same bounce with the meet off: the old
## stop a skin short, no meeting.
func _w15() -> void:
	print("-- W15: a send meets a face as a projectile (the meet on): bounce, embed, through, glance, stop, a roof")
	var probe: SimState = _duel(5, true)
	var all: Array = _across(probe, 150.0, 4000.0, 900.0)
	var tower: Array = []
	var house: Array = []
	for w in all:
		var b = probe.buildings[int(w[0])]
		if tower.is_empty() and WorldBrunt.strengthClass(b) >= 1 and float(w[3]) - WorldTerrain.groundY(probe, float(w[1]), 0.0) > 400.0:
			tower = _pick(probe, [w], [[-100.0, 150.0], [-60.0, 150.0]])
		if house.is_empty() and WorldBrunt.isHouse(b):
			house = _pick(probe, [w], [[-100.0, 60.0], [-60.0, 60.0]])
	SimCore.dispose(probe)
	if tower.is_empty() or house.is_empty():
		ok(false, "W15: field planet 7 has a tower (%s) and a house (%s) across the line" % [str(not tower.is_empty()), str(not house.is_empty())])
		return
	var rows: Array = [
		["bounce", tower, 150.0, 0.3, 0.0, true],
		["embed", tower, 150.0, 0.75, 0.0, true],
		["through", house, 60.0, 1.6, 0.0, true],
		["glance", tower, 150.0, 0.3, 1.5, true],
		["stop", tower, 150.0, -1.0, 0.0, true],
	]
	for row in rows:
		var r: Dictionary = _w15send(row)
		ok(bool(r.ok), "W15 %s: %s" % [String(row[0]), String(r.said)])
	var rr: Dictionary = _w15roof(tower)
	ok(bool(rr.ok), "W15 a spike onto a roof: %s" % String(rr.said))
	var off: Dictionary = _w15send(["bounce", tower, 150.0, 0.3, 0.0, false])
	ok(bool(off.ok), "W15 the meet off (the control): %s" % String(off.said))


## One send at building w (row: [outcome, w, height over the ground, E as a share of the strength there (-1: a stop's 600 a second),
## how many times faster it goes along the face than into it (0: straight in), the meet on]).
func _w15send(row: Array) -> Dictionary:
	var want: String = String(row[0])
	var w: Array = row[1]
	var meet: bool = bool(row[5])
	var S := SimCore.createSim()
	SimCore.newMatch(S, 5, {"p1": false, "p2": false}, {"planet": 7, "planetGen": 3, "intro": false, "walls": true, "meet": meet, "v2": [true, true], "horde": false})
	var b = S.buildings[int(w[0])]
	var f = S.fighters[0]
	_ground(S, S.fighters[1], float(w[2]) + 3000.0)
	var gy: float = WorldTerrain.groundY(S, float(w[1]), 0.0)
	_ground(S, f, float(w[1]) - 100.0)
	f.y = gy + float(row[2])
	var st: float = WorldBrunt.strength(S, b, f.y) - b.taken
	var vi: float = 600.0 if float(row[3]) < 0.0 else 900.0 * sqrt(float(row[3]) * st)
	if want == "embed":
		vi = maxf(vi, 1550.0)   # (an embed needs embedLine, 1,500, into the face)
	var up: float = vi * float(row[4])
	var T: float = 0.6
	var r := SimState.Rush.new()
	r.px = SimWrap.wrap(f.x + vi * T)
	r.py = f.y + up * T
	var ticks: float = DirWalls.stopShort(S, f, r, T * 60.0)   # (as every send site calls it: the meeting on, it leaves the send whole)
	var whole: bool = absf(ticks - T * 60.0) < 0.001
	r.end = S.T + ticks * SimConst.DT
	f.rush = r
	f.state = "hit"
	var x0: float = f.x
	var hits: Array = []
	var after: Array = []
	for t in range(80):
		f.hp = f.maxhp
		SimCore.step(S, [SimIntent.new(), SimIntent.new()])
		for e in S.out.fx:
			if e.type == "building_hit" and int(e.actor) == 0:
				hits.append(String(e.text))
		S.out.fx.clear()
		S.out.feed.clear()
		if not hits.is_empty() and after.is_empty():
			after = [f.x, f.y, f.stunTicks, f.rush != null]
		if hits.size() > 0 and t > 40:
			break
	var face: float = float(w[1])
	var xEnd: float = f.x
	var past: bool = SimWrap.sdx(face, xEnd) > 1.0
	var back: bool = SimWrap.sdx(xEnd, face) > 30.0
	var out := {"ok": false, "said": ""}
	if not meet:
		out.ok = hits.is_empty() and not past and not whole and SimWrap.sdx(xEnd, face) < 40.0
		out.said = "no meeting (%d), the send stopped short of the face (%.1f before it, in %.0f of its %.0f ticks)" % [hits.size(), SimWrap.sdx(xEnd, face), ticks, T * 60.0]
	else:
		var first: String = String(hits[0]) if not hits.is_empty() else "none"
		var moved: String = "%.0f past the face" % SimWrap.sdx(face, xEnd) if past else "%.0f before it" % SimWrap.sdx(xEnd, face)
		match want:
			"bounce":
				out.ok = first == "bounce" and back and whole
			"embed":
				out.ok = first == "embed" and not after.is_empty() and int(after[2]) > 0 and not bool(after[3]) and absf(SimWrap.sdx(xEnd, face)) < 40.0
			"through":
				out.ok = first == "through" and past
			"glance":
				out.ok = first == "glance" and f.y > float(row[2]) + gy + 20.0
			"stop":
				out.ok = first == "stop" and not past and absf(SimWrap.sdx(xEnd, face)) < 40.0
		out.said = "into the face at %.0f a second (E %.2f against the building's %.2f): the meeting says %s; it ends %s%s" % [vi, (vi / 900.0) * (vi / 900.0), st, first, moved, (", held %d ticks" % int(after[2])) if want == "embed" and not after.is_empty() else ""]
	SimCore.dispose(S)
	return out


## A spike straight down from 300 over the tower's roof to the ground under it: it stops on the roof, with no meeting.
func _w15roof(w: Array) -> Dictionary:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 5, {"p1": false, "p2": false}, {"planet": 7, "planetGen": 3, "intro": false, "walls": true, "meet": true, "v2": [true, true], "horde": false})
	var f = S.fighters[0]
	_ground(S, S.fighters[1], float(w[2]) + 3000.0)
	var mid: float = SimWrap.wrap(float(w[1]) + SimWrap.sdx(float(w[1]), float(w[2])) * 0.5)
	f.x = mid
	f.y = float(w[3]) + 300.0
	var r := SimState.Rush.new()
	r.px = mid
	r.py = WorldTerrain.groundY(S, mid, 0.0)
	r.end = S.T + 0.3
	f.rush = r
	f.state = "hit"
	var hits: int = 0
	for t in range(40):
		f.hp = f.maxhp
		SimCore.step(S, [SimIntent.new(), SimIntent.new()])
		for e in S.out.fx:
			hits += 1 if e.type == "building_hit" and int(e.actor) == 0 else 0
		S.out.fx.clear()
		S.out.feed.clear()
	var on: float = f.y - float(w[3])
	SimCore.dispose(S)
	return {"ok": hits == 0 and on >= -1.0 and on < 30.0, "said": "it ends %.1f over the roof, %d meeting(s)" % [on, hits]}


## W16: a player close to houses is reached (docs/audio/pending/leave-check-stuck: 99 wind-ups in 90 s, none landed). The match Audio saved: its first seat starts between two
## houses with less than two bodies' room, and stands still. Then the two rules behind it, on field planet 7.
func _w16() -> void:
	print("-- W16: a player in a gap between two houses, or with a house at the back, is come down to and hit")
	var S := SimCore.createSim()
	SimCore.newMatch(S, 13807805, {"p1": false, "p2": true}, {"aiLevel": "medium", "arena": {"c": ["bfebbbb2881d6a7b", "3fdcf775732f9856", "bfcadd18c366db3c"], "cols": 4800,
		"t": ["bfdbb84c50243e38", "bfec860944800000", "bfc11d5c1fc7a639"]}, "assists": [[], []], "horde": true, "intro": false, "planet": 4, "planetGen": 3, "planetSize": "medium",
		"slots": ["PROTAGONIST", "RIVAL"], "touch": 1, "v2": [true, true], "waves": 4, "walls": true})
	var P = S.fighters[0]
	_ground(S, P, 131000.0)
	var room: Array = _room(S, P)   # how far P can go either way before a house stops it
	var pad: Array = [SimIntent.new(), null, null, null, null]
	var wind: int = 0
	var hits: int = 0
	var first: int = -1
	var most: int = 0   # the most pack bodies within half a body of another at one tick, while no blow holds them (read, not judged)
	var stood: bool = true
	for t in range(1800):
		P.hp = P.maxhp   # (an idle seat outlives the count)
		SimCore.step(S, pad)
		for e in S.out.fx:
			if e.type == "cue" and e.kind == "horde_wind":
				wind += 1
			elif e.type == "cue" and e.kind == "horde_pack" and int(e.actor) == 0 and String(e.text) == "hit":
				hits += 1
				first = t if first < 0 else first
		S.out.fx.clear()
		S.out.feed.clear()
		stood = stood and absf(SimWrap.sdx(131000.0, P.x)) < DirBands.BH
		var close: int = 0
		for i in range(SimHorde.seats, SimHorde.placeEnd()):
			for j in range(i + 1, SimHorde.placeEnd()):
				var a = S.fighters[i]
				var b = S.fighters[j]
				if not a.out and not b.out and a.hd.phase == 2 and b.hd.phase == 2 and DirBands.dist(a, b) < 0.5 * DirBands.BH:
					close += 1
		most = maxi(most, close)
	var narrow: bool = float(room[0]) + float(room[1]) < 2.0 * SimDepth.rx
	ok(narrow and stood and hits >= 5, "W16 the gap: room for %.0f units left and %.0f right; in 30 s %d wind-ups, %d hits (5 or more), the first at %.1f s" % [
		float(room[0]), float(room[1]), wind, hits, float(first) / 60.0])
	print("W16 read (not judged): at most %d pair(s) of circling bodies in one place at a tick" % most)
	SimCore.dispose(S)

	S = SimCore.createSim()
	SimCore.newMatch(S, 5, {"p1": false, "p2": true}, {"horde": true, "intro": false, "planet": 7, "planetGen": 3, "walls": true})
	var w: Array = _pick(S, _across(S, 150.0, 900.0, 900.0), [[-1.0, 0.0], [-3.0 * DirBands.BH, 0.0]])
	if w.is_empty():
		ok(false, "W16: field planet 7 has a house across the line with open ground before it")
		SimCore.dispose(S)
		return
	P = S.fighters[0]
	_ground(S, P, float(w[1]) - 1.0)   # the house at P's back
	var f = S.fighters[2]
	_ground(S, f, float(w[1]) - 3.0 * DirBands.BH)
	f.state = "free"
	f.rush = null
	var dx: float = SimWrap.sdx(f.x, P.x)
	var near_ := SimIntent.new()
	near_.mx = 0.35
	DirWalls.steer(S, f, near_, absf(dx))
	var far_ := SimIntent.new()
	far_.mx = 0.35
	DirWalls.steer(S, f, far_, absf(SimWrap.sdx(f.x, float(w[2]))) + 10.0)
	ok(near_.my == 0.0 and near_.mx == 0.35 and far_.my == 1.0, "W16 a house at the player's back: the step in stays level (up %.0f); going past the house, it climbs (up %.0f)" % [near_.my, far_.my])

	var under: int = 0
	var blocked: int = 0
	for n in range(72):
		var ph: float = float(n) * SimMathx.PI / 36.0
		var x: float = SimWrap.wrap(P.x + DirHorde._crowdR() * SimDetMath.sin(ph))
		var y: float = DirHorde._circleY(S, P, false, ph)
		if DirHorde._placeOpen(S, x, y, 0.0):
			under += 1 if DirWalls.inside(S, x, maxf(y, WorldTerrain.groundY(S, x, 0.0)), 0.0) != null else 0
			continue
		blocked += 1
		var op: Array = DirHorde._openPlace(S, P, 0.0, ph, 0.0)
		if op.is_empty() or DirWalls.inside(S, float(op[0]), maxf(float(op[1]), WorldTerrain.groundY(S, float(op[0]), 0.0)), 0.0) != null:
			under += 1
	ok(under == 0 and blocked > 0, "W16 circling beside a house: of 72 places %d are in or under it, and each is moved to one that isn't (%d left there)" % [blocked, under])
	SimCore.dispose(S)


## How far seat f can go along the line before a standing building stops it: [left, right], up to 600 units.
func _room(S: SimState, f) -> Array:
	var out: Array = [600.0, 600.0]
	for b in S.buildings:
		if not b.alive or not SimBox.span(b, f.z, SimDepth.rx, SimDepth.rz) or f.y > WorldStructures.baseY(S, b) + WorldStructures.curH(b):
			continue
		var lo: float = SimWrap.sdx(f.x, b.x + SimBox.lo)
		var hi: float = SimWrap.sdx(f.x, b.x + SimBox.hi)
		if lo > 0.0:
			out[1] = minf(out[1], lo)
		elif hi < 0.0:
			out[0] = minf(out[0], -hi)
		else:
			out = [0.0, 0.0]
	return out


## W17: a player high up against a tall house's wall, the houses the pack leans to on that side: every circling place there is inside the house.
func _w17() -> void:
	print("-- W17: a player against a tall house: no circling body is sent to the player's own place, none hangs there, and one that is there is hit")
	var was: bool = WorldBrunt.roofOn()
	WorldBrunt.setRoof(true)   # the fold and its lean down are the roof send's
	var at: Array = _wallSpot()
	if at.is_empty():
		ok(false, "W17: a tall house on planets 7, 4, 5 or 9 with the fold's side at its wall and open air on the other")
		WorldBrunt.setRoof(was)
		return
	var S: SimState = at[0]
	var side: float = at[1]
	var x0: float = at[2]
	var y0: float = at[3]
	var P = S.fighters[0]
	print("W17 where: planet %d, %.1f bh over the ground, the wall on side %.0f, the nearest house's roof %.1f bh down" % [int(at[4]), (y0 - WorldTerrain.groundY(S, x0, 0.0)) / DirBands.BH, side, (y0 - DirHorde._roofTop(S, P)) / DirBands.BH])
	_w17places(S, P, side)
	var play: Dictionary = SimHorde.data().play
	var wasOn: bool = play.get("standClear", false) == true
	play["standClear"] = false
	var off: Array = _w17stands(S, P, side, x0, y0)
	play["standClear"] = true
	var on: Array = _w17stands(S, P, side, x0, y0)
	play["standClear"] = wasOn
	ok(int(on[0]) < 15 and int(off[0]) >= 15 and int(on[1]) > 0, "W17 play.standClear: an enemy that swings doesn't stay standing in the player: %d ticks still there at most (under 15); with it off %d (15 or more). Swings %d, %d of them hit; with it off %d, %d hit" % [int(on[0]), int(off[0]),
		int(on[1]), int(on[2]), int(off[1]), int(off[2])])
	ok(int(on[3]) * 10 <= int(off[3]) and int(off[3]) >= 100, "W17 the way in with play.standClear: an enemy stops beside the player and doesn't fly through: %d body-ticks within 0.3 bh (at most a tenth of the %d with it off, and those 100 or more)" % [int(on[3]), int(off[3])])
	_w17blows(S, P, side, x0, y0)
	var snap = NetSnapshot.take(S)
	_w17coast(S, side, x0, y0)
	NetSnapshot.restore(S, snap)
	_w17over(S, x0, y0)
	NetSnapshot.restore(S, snap)
	_w17roof(S, x0, y0)
	NetSnapshot.restore(S, snap)
	_w17sends(S, side, x0, y0)
	SimCore.dispose(S)
	WorldBrunt.setRoof(was)


## The places themselves, 72 round the circle (none on a whole step, so no step falls exactly over or under the player): toward the wall, away from
## it, and not folded.
func _w17places(S: SimState, P, side: float) -> void:
	var closed: int = 0
	var shut: int = 0      # the fold's whole side is closed
	var round_: int = 0    # ... and the place given is on the other side
	var bad: int = 0       # none given, or one inside a building
	var own: int = 0       # nearer the player than the circle's inner edge
	var above: int = 0     # a leaning place above the player (Game Design, rulings-2026-12-11 section 8b: never)
	var least: float = INF
	var edge: float = float(SimHorde.data().play.crowdBh[0]) * DirBands.BH - 1.0
	var steps: int = int(DirWalls.cfg().placeSteps)
	var step: float = float(DirWalls.cfg().placeStepDeg) * SimMathx.PI / 180.0
	for fs in [side, -side, 0.0]:
		for n in range(72):
			var ph: float = (float(n) + 0.5) * SimMathx.PI / 36.0
			var p: Array = _circlePlace(S, P, fs, ph)
			if DirHorde._placeOpen(S, float(p[0]), float(p[1]), 0.0):
				continue
			closed += 1
			var op: Array = DirHorde._openPlace(S, P, fs, ph, 0.0)
			if op.is_empty() or not DirHorde._placeOpen(S, float(op[0]), float(op[1]), 0.0):
				bad += 1
				continue
			var away: float = _awayFrom(S, P, op)
			least = minf(least, away)
			own += 1 if away < edge else 0
			above += 1 if fs != 0.0 and float(op[1]) > P.y + 0.01 else 0
			var free_: bool = false
			for m in range(1, steps + 1):
				for way in [1.0, -1.0]:
					var t: Array = _circlePlace(S, P, fs, ph + way * float(m) * step)
					free_ = free_ or (DirHorde._placeOpen(S, float(t[0]), float(t[1]), 0.0) and _awayFrom(S, P, t) >= edge)
			if fs != 0.0 and not free_:
				shut += 1
				round_ += 1 if SimWrap.sdx(P.x, float(op[0])) * fs < -1.0 else 0
	ok(shut > 0 and bad == 0 and own == 0 and above == 0, "W17 the places: of 216, %d are inside the house, %d of them with that whole side closed; %d sent nearer the player than the circle's inner edge (the nearest %.2f bh), %d nowhere or into a building, %d above a leaning circle" % [
		closed, shut, own, least / DirBands.BH, bad, above])
	ok(shut > 0 and round_ == shut, "W17 with the whole side closed it goes round to the other side: %d of %d" % [round_, shut])


## Thirty seconds beside that wall, the player pressing nothing: the longest a body waiting its turn stood still at the player's own place. One that swings comes in to swing, and hangs open where it
## stopped (rulings-2026-12-20.md section 2a leaves them out): their longest is printed apart, with where they stood.
## Returns [that longest spell, the swings that came due, those that hit, the body-ticks within 0.3 bh of the player, moving or not].
func _w17stands(S: SimState, P, side: float, x0: float, y0: float) -> Array:
	var pad: Array = [SimIntent.new(), null, null, null, null]
	var lastX: Array = []
	var lastY: Array = []
	var run: Array = []
	var busy: Array = []
	for f in S.fighters:
		lastX.append(f.x)
		lastY.append(f.y)
		run.append(0)
		busy.append(0)
	var most: int = 0
	var longest: int = 0
	var swings: int = 0
	var hits: int = 0
	var seen: int = 0
	var inside: int = 0
	for t in range(1800):
		_hang(P, x0, y0)
		SimCore.step(S, pad)
		for e in S.out.fx:
			if e.type == "cue" and String(e.kind) == "horde_pack" and String(e.text) in ["hit", "miss", "dodged", "blocked", "guarded"]:
				swings += 1
				hits += 1 if String(e.text) == "hit" else 0
		S.out.fx.clear()
		S.out.feed.clear()
		var there: bool = false
		for k in range(SimHorde.seats, SimHorde.placeEnd()):
			var f = S.fighters[k]
			var in_: bool = not f.out and f.state == "free" and int(f.hd.phase) >= 2 and int(f.hd.phase) <= 4
			there = there or in_
			var on: bool = in_ and DirBands.dist(P, f) < 0.3 * DirBands.BH
			inside += 1 if on else 0
			var still: bool = absf(SimWrap.sdx(float(lastX[k]), f.x)) < 0.5 and absf(f.y - float(lastY[k])) < 0.5
			var waits: bool = int(f.hd.phase) == 2
			run[k] = int(run[k]) + 1 if on and still and waits else 0
			busy[k] = int(busy[k]) + 1 if on and still and not waits else 0
			if int(busy[k]) == 30:
				print("W17 read (not judged), swinging or open, still for 30 ticks: phase %d (3 winding up, 4 open after its swing), %.0f across and %.0f up from the player" % [int(f.hd.phase), SimWrap.sdx(P.x, f.x), f.y - P.y])
			most = maxi(most, int(run[k]))
			longest = maxi(longest, int(busy[k]))
			lastX[k] = f.x
			lastY[k] = f.y
		seen += 1 if there and DirHorde._foldSide(S, P, SimHorde.seats) == side and not is_nan(DirHorde._leanRoof(S, P)) else 0
	ok(seen >= 300, "W17 the player is where it happens: for %d of 1800 ticks a body is in the fight and the fold leans to the wall (300 or more)" % seen)
	ok(most < 30, "W17 nobody hangs in the player: the longest a body waiting its turn stood still at the player's own place is %d ticks (under 30)" % most)
	print("W17 read (not judged): one that swung, or was about to, %d ticks at most; %d body-ticks within 0.3 bh of the player, moving or not" % [longest, inside])
	return [longest, swings, hits, inside]


## A body at the player's very place, the player with nobody marked: each of the three blows takes it, whichever way the player faces. The body is held
## there until it's hit: let go, the circle takes it 2 bh off within a Y's or a B's wind-up, and the row would be about chasing it. The same 18 with
## the body let go are printed, each miss with whom the blow was thrown at and how far off they were as it was spent; not judged.
func _w17blows(S: SimState, P, side: float, x0: float, y0: float) -> void:
	var f = null
	for t in range(600):
		for k in range(SimHorde.seats, SimHorde.placeEnd()):
			var e = S.fighters[k]
			if f == null and not e.out and e.state == "free" and int(e.hd.phase) == 2:
				f = e
		if f != null:
			break
		_idle(S, P, x0, y0)
	if f == null:
		ok(false, "W17 the blows: a body in the fight to stand in the player")
		return
	var landed: int = 0
	var missed: Array = []
	var free_: Array = [0, 0, 0]   # let go: this body hit, another hit, nobody hit
	for b in ["X", "Y", "B"]:
		for face in [1, -1]:
			for up in [0.0, -8.0, 6.5]:
				if String(_w17press(S, P, f, b, face, up, x0, y0, false, 1, true)[0]) == "it":
					landed += 1
				else:
					missed.append("%s facing %d, %.1f up" % [b, face, up])
				var r: Array = _w17press(S, P, f, b, face, up, x0, y0, false, 1, false)
				free_[["it", "another", "nobody"].find(String(r[0]))] += 1
				if String(r[0]) != "it":
					print("W17 read (not judged), let go: %s facing %d, %.1f up: hit %s; %s" % [b, face, up, r[0], r[1]])
	ok(landed == 18, "W17 a body held at the player's own place is hit by X, Y and B: %d of 18%s" % [landed, "" if missed.is_empty() else " (missed: " + ", ".join(missed) + ")"])
	print("W17 read (not judged), the body let go: %d of 18 hit it, %d hit another, %d hit nobody" % free_)
	var hit: int = 0
	var shut: int = 0      # the distances at which the step beside the body, on the player's side, is inside the house
	var high: float = 0.0
	missed.clear()
	for far in [0.3, 0.5, 0.7]:
		var out: float = -side * float(far) * DirBands.BH
		shut += int(not DirWalls.openAt(S, SimWrap.wrap(x0 + out + side * DirHorde._offset()), y0, P.z))
		for b in ["X", "Y", "B"]:
			for face in [1, -1]:
				var q: Array = _w17press(S, P, f, b, face, 0.0, x0, y0, false, 1, true, out)
				high = maxf(high, float(q[2]))
				if String(q[0]) == "it":
					hit += 1
				else:
					missed.append("%s facing %d, %.1f bh in front: %s, %s" % [b, face, far, q[0], q[1]])
	ok(shut >= 2 and hit == 18 and high < 1.0, "W17 the player's back to the wall, a body held just in front (the step beside it inside the house at %d of 3 distances): X, Y and B hit it %d of 18 times, the player never more than %.1f bh up for it (under 1)%s" % [shut, hit, high, "" if missed.is_empty() else "; missed: " + "; ".join(missed)])
	var tap: Array = _w17press(S, P, f, "X", 1, -8.0, x0, y0, true, 1, true)
	var keep: Array = _w17press(S, P, f, "X", 1, -8.0, x0, y0, true, 40, true)
	if not DirHorde.targetOn() or not DirHorde.holdOn():
		print("W17 read (not judged): hold to go is off in this data, so auto-target off isn't asked")
	else:
		ok(String(tap[0]) == "nobody" and String(keep[0]) == "it", "W17 auto-target off (rulings-2026-12-19.md section 8.4), the body held there: a tap of X swings at the air and hits %s; X held for 40 ticks takes it and hits %s%s" % [tap[0], keep[0], "" if String(keep[1]) == "" else " (" + String(keep[1]) + ")"])
	DirHorde.besideForTests = false
	var spent: Array = []
	var top: float = 0.0
	for b in ["Y", "B"]:
		for face in [1, -1]:
			var q: Array = _w17press(S, P, f, b, face, 0.0, x0, y0, false, 1, true)
			top = maxf(top, float(q[2]))
			spent.append(String(q[0]) if String(q[0]) != "nobody" else String(q[1]))
	DirHorde.besideForTests = true
	ok(not DirWalls.openAt(S, SimWrap.wrap(x0 + side * DirHorde._offset()), y0, P.z) and spent.all(func(q): return q == "it" or q == "another") and spent.count("it") >= 2 and top < 1.0,
		"W17 a blow with no way beside its body (the step into the house again, tests only) isn't carried up the wall: the player at most %.1f bh up (under 1), each of 4 lands within 60 ticks: %s" % [top, str(spent)])


## One press with body f put at the player's place, `up` units over it and `out` along the line, and kept there until it's hit (stay) or let go: [whom it hit ("it", "another" or
## "nobody"), what is known of a miss, how far up the player got on the way, bh].
func _w17press(S: SimState, P, f, button: String, face: int, up: float, x0: float, y0: float, manual: bool, held: int, stay: bool, out: float = 0.0) -> Array:
	for t in range(240):
		if P.hd.at == 0 and P.hd.buf == 0 and P.state == "free" and P.rush == null and not f.out and f.state == "free" and int(f.hd.phase) == 2:
			break
		_idle(S, P, x0, y0)
	if f.out or int(f.hd.phase) != 2:
		return ["nobody", "the body wasn't in the fight", 0.0]
	_hang(P, x0, y0)
	P.face = face
	f.rush = null
	DirHorde._ts(P, DirHorde.T_ON, 0)   # nobody marked, as after the last one fell
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		S.fighters[k].hd.worth = 1000.0   # (none falls to these)
	var at: int = -1        # whom the blow was thrown at
	var told: String = "no blow was thrown"
	var high: float = 0.0
	for t in range(60):
		var i := SimIntent.new()
		i.targetManual = manual
		if t < held:
			i.light = t == 0 and button == "X"
			i.heavy = t == 0 and button == "Y"
			i.sig = t == 0 and button == "B"
			i.lightHeld = button == "X"
			i.heavyHeld = button == "Y"
			i.sigHeld = button == "B"
		_calm(S)
		P.hp = P.maxhp
		if stay or t == 0:
			f.x = SimWrap.wrap(x0 + out)
			f.y = y0 + up
			f.vx = 0.0
			f.vy = 0.0
		SimCore.step(S, [i, null, null, null, null])
		high = maxf(high, (P.y - y0) / DirBands.BH)
		if DirHorde._tg(P, DirHorde.T_BLOW) > 0:
			at = DirHorde._tg(P, DirHorde.T_BLOW) - 1
		for e in S.out.fx:
			if e.type == "cue" and String(e.kind) == "horde_blow" and int(e.actor) == 0 and String(e.text) in ["whiff", "air"]:
				var M = S.fighters[at] if at >= 0 else f
				told = "%s after %d ticks, thrown at %s, now %.2f bh from the player (%.0f across, %.0f up); the player moved %.0f across, %.0f up" % [String(e.text), t + 1, "nobody" if at < 0 else "it" if M == f else "another",
					DirBands.dist(P, M) / DirBands.BH, SimWrap.sdx(P.x, M.x), M.y - P.y, SimWrap.sdx(x0, P.x), P.y - y0]
		S.out.fx.clear()
		S.out.feed.clear()
		if f.hd.worth < 1000.0:
			return ["it", "", high]
		for k in range(SimHorde.seats, SimHorde.placeEnd()):
			if not S.fighters[k].out and S.fighters[k].hd.worth < 1000.0 and S.fighters[k].hd.worth > 900.0:
				return ["another", "%.2f bh from the player after %d ticks, the first one %.2f; last thrown at %s; before it: %s" % [DirBands.dist(P, S.fighters[k]) / DirBands.BH, t + 1, DirBands.dist(P, f) / DirBands.BH, "the first one" if at == S.fighters.find(f) else "that one" if at == k else "body %d" % at, told], high]
	return ["nobody", told, high]


## The first body in the fight, waiting its turn, within ten seconds; null, none.
func _w17body(S: SimState, x0: float, y0: float):
	for t in range(600):
		for k in range(SimHorde.seats, SimHorde.placeEnd()):
			var e = S.fighters[k]
			if not e.out and e.state == "free" and int(e.hd.phase) == 2:
				return e
		_idle(S, S.fighters[0], x0, y0)
	return null


## DirHorde.COAST is the core's own number (SimFighter.stepFighter), written a second time: a body open after its swing, 12 bh from anybody, let go at 900 units a second, slows by it.
func _w17coast(S: SimState, side: float, x0: float, y0: float) -> void:
	var f = _w17body(S, x0, y0)
	if f == null:
		ok(false, "W17 the coast: a body in the fight to let go")
		return
	f.hd.phase = 4
	f.hd.t = S.tick + 60
	f.x = SimWrap.wrap(x0 - side * 12.0 * DirBands.BH)
	f.y = y0
	f.vx = 900.0
	f.vy = 0.0
	SimCore.step(S, [SimIntent.new(), null, null, null, null])
	var want: float = 900.0 * SimDetMath.pow(DirHorde.COAST, SimConst.DT)
	ok(absf(f.vx - want) < 1.0, "W17 the coast: a body let go at 900 units a second goes %.2f a tick later; the way in counts on %.2f" % [f.vx, want])
	S.out.fx.clear()
	S.out.feed.clear()


## A blow at a body behind a tall house, its own place open: the run goes up the face, a body height a tick at most (DirWalls._over), so for a while it gets no nearer. It still goes over and arrives.
func _w17over(S: SimState, x0: float, y0: float) -> void:
	var P = S.fighters[0]
	var f = _w17body(S, x0, y0)
	var spot: Array = []
	for b in S.buildings:
		if not b.alive or not SimBox.span(b, P.z, SimDepth.rx, SimDepth.rz):
			continue
		var lo: float = SimBox.lo
		var hi: float = SimBox.hi
		var y: float = WorldStructures.baseY(S, b) + WorldStructures.curH(b) - 10.0 * DirBands.BH
		var xa: float = SimWrap.wrap(b.x + lo - 10.0)
		var xb: float = SimWrap.wrap(b.x + hi + 2.0 * DirHorde._offset())
		if hi - lo + 4.0 * DirHorde._offset() > 0.9 * DirHorde.lungeReach(S) or y < maxf(WorldTerrain.groundY(S, xa, P.z), WorldTerrain.groundY(S, xb, P.z)) + DirBands.BH:
			continue
		if DirWalls.openAt(S, xa, y, P.z) and DirWalls.openAt(S, xb, y, P.z) and DirWalls.openAt(S, SimWrap.wrap(xb - DirHorde._offset()), y, P.z):
			spot = [xa, xb, y]
			break
	if f == null or spot.is_empty():
		ok(false, "W17 over a tall house: a body in the fight, and a house here to put it behind")
		return
	for t in range(240):   # as _w17press: the last blow is over first, or the player isn't put at the spot (_hang)
		if P.hd.at == 0 and P.hd.buf == 0 and P.state == "free" and P.rush == null and f.state == "free" and int(f.hd.phase) == 2:
			break
		_idle(S, P, x0, y0)
	var was: String = "%s, blow due %d, kept %d, a run on %s" % [P.state, P.hd.at, P.hd.buf, P.rush != null]
	_hang(P, float(spot[0]), float(spot[2]))
	var there: bool = absf(SimWrap.sdx(float(spot[0]), P.x)) < 0.5 and absf(P.y - float(spot[2])) < 0.5
	var over: float = (DirWalls.need(S, P.x, P.y, SimWrap.wrap(float(spot[1]) - DirHorde._offset()), P.y, SimWrap.wrap(P.x + 60.0), P.z) - P.y) / DirBands.BH   # what a run between the two has to climb
	var trace: Array = []
	P.face = 1.0
	f.rush = null
	DirHorde._ts(P, DirHorde.T_ON, 0)
	var least: float = INF
	var still: int = 0
	var most: int = 0
	var hit: int = -1
	var high: float = 0.0
	for t in range(120):
		_calm(S)
		P.hp = P.maxhp
		for k in range(SimHorde.seats, SimHorde.placeEnd()):   # the others wait far behind the player
			var e = S.fighters[k]
			e.hd.worth = 1000.0
			if e != f and not e.out:
				e.x = SimWrap.wrap(float(spot[0]) - 25.0 * DirBands.BH)
				e.y = float(spot[2])
		f.x = float(spot[1])
		f.y = float(spot[2])
		f.vx = 0.0
		f.vy = 0.0
		var i := SimIntent.new()
		i.heavy = t == 0
		i.heavyHeld = t == 0
		SimCore.step(S, [i, null, null, null, null])
		S.out.fx.clear()
		S.out.feed.clear()
		high = maxf(high, (P.y - float(spot[2])) / DirBands.BH)
		trace.append("%d: %.0f along, %.0f up, %s, %s%s" % [t + 1, SimWrap.sdx(float(spot[0]), P.x), P.y - float(spot[2]), P.state, "running" if P.rush != null else "no run", "" if DirWalls.openAt(S, P.x, P.y, P.z) else ", inside a house"])
		if f.hd.worth < 1000.0:
			hit = t + 1
			break
		if P.rush != null:
			var d: float = DirBands.dist(P, f)
			still = 0 if d < least else still + 1
			least = minf(least, d)
			most = maxi(most, still)
	ok(there and over > 8.0 and hit > 0 and most >= 8, "W17 a blow at a body behind a tall house goes over it and lands: %s, the player %.1f bh up on the way, %d ticks in a row no nearer (8 or more, or this row shows nothing)" % ["after %d ticks" % hit if hit > 0 else "it didn't", high, most])
	if not (there and over > 8.0 and hit > 0 and most >= 8):
		print("W17 the scene: the player before it: %s; put at the spot: %s; the house between asks for %.1f bh up; its faces %.0f apart" % [was, there, over, SimWrap.sdx(float(spot[0]), float(spot[1]))])
		print("W17 tick by tick: " + "; ".join(trace.slice(0, 60)))


## A blow at a body on a house's roof, or a little over it: the run comes down to it (DirWalls.need) and the blow lands. Held a body height over the roof, it waited there for as long as the
## body stayed. The player 3 bh off the house and 2 bh over its roof; the body over the middle of the house, kept there. With the mend and, for the row to show something, without.
func _w17roof(S: SimState, x0: float, y0: float) -> void:
	var P = S.fighters[0]
	var f = _w17body(S, x0, y0)
	var spot: Array = []   # [the player's x, the body's way along from it, the roof]
	for b in S.buildings:
		if f == null or not b.alive or not SimBox.span(b, P.z, SimDepth.rx, SimDepth.rz):
			continue
		var lo: float = SimBox.lo
		var hi: float = SimBox.hi
		var way: float = (hi - lo) * 0.5 + 3.0 * DirBands.BH
		var roof: float = WorldStructures.baseY(S, b) + WorldStructures.curH(b)
		var x: float = SimWrap.wrap(b.x + lo - 3.0 * DirBands.BH)
		var mid: float = SimWrap.wrap(x + way)
		if hi - lo < 6.0 * DirHorde._offset() or way > 0.8 * DirHorde.lungeReach(S) or roof < WorldTerrain.groundY(S, x, P.z) - DirBands.BH:
			continue
		if DirWalls.openAt(S, x, roof + 2.0 * DirBands.BH, P.z) and DirWalls.openAt(S, mid, roof + 1.0, P.z) and DirWalls.openAt(S, SimWrap.wrap(mid - DirHorde._offset()), roof + 1.0, P.z):
			spot = [x, way, roof]
			break
	if spot.is_empty():
		ok(false, "W17 over a roof: a body in the fight, and a house here to put it on")
		return
	var said: Array = []
	var got: Array = [0, 0]   # how many of them land: with the mend, without
	for j in [0, 1]:
		DirWalls.roofEndForTests = j == 0
		for up in [0.0, 0.01, 4.0, 40.0]:
			var q: Array = _w17press(S, P, f, "Y", 1, up - 2.0 * DirBands.BH, float(spot[0]), float(spot[2]) + 2.0 * DirBands.BH, false, 1, true, float(spot[1]))
			got[j] += 1 if String(q[0]) == "it" else 0
			said.append("%s%.2f up: %s" % ["" if j == 0 else "without, ", up, String(q[0])])
	DirWalls.roofEndForTests = true
	ok(got[0] == 4 and got[1] < 4, "W17 a blow at a body on a roof, or up to half a body height over it, lands within 60 ticks: %d of 4; without the mend %d (under 4, or this row shows nothing): %s" % [got[0], got[1], ", ".join(said)])


## A body just in front of a player whose back is to the wall is hit from its other side (DirHorde._beside), so the wall is behind it. It still goes where the stick points (the Executive
## Producer, 28 December: into the wall may be right, away from the stick isn't). Each from the same saved moment: a B let go at level 1 that breaks the body, and a B at one already broken; the stick
## level away from the wall, up and away from it, and level at the wall. At rest the stick asks for nothing: where the body goes then is printed, not judged.
func _w17sends(S: SimState, side: float, x0: float, y0: float) -> void:
	var fin: Dictionary = DirFinish.cfg()
	var target: Dictionary = DirInterrupt.data().target
	var was: Array = [fin.get("breakAim", false), fin.get("sendBack", false), target.enabled, DirFinish.force]
	fin["breakAim"] = true
	fin["sendBack"] = true
	target.enabled = true
	DirFinish.force = 1
	DirHorde.setChargeForce(1)
	DirBeamMove.setStrikeForce(1)
	S.jugOn = true   # (this match ends with the row)
	var P = S.fighters[0]
	var k: int = -1
	for t in range(900):
		k = -1
		for q in range(SimHorde.seats, SimHorde.placeEnd()):
			var e = S.fighters[q]
			if k < 0 and not e.out and e.state == "free" and int(e.hd.phase) == 2:
				k = q
		if k >= 0 and P.hd.at == 0 and P.hd.buf == 0 and P.state == "free" and P.rush == null:
			break
		_idle(S, P, x0, y0)
	var sent: int = 0
	var across: int = 0    # hit from the body's other side, the stick pointing away from the wall: what this row is about
	var against: Array = []
	var widest: float = 0.0
	var rest: Array = [0, 0]   # the stick at rest: sent, and those toward the wall
	if k >= 0:
		var snap = NetSnapshot.take(S)
		for far in [0.3, 0.5, 0.7]:
			for open in [false, true]:
				for st in [[-side, 0.0], [-side * 0.7071, 0.7071], [side, 0.0], [0.0, 0.0]]:
					var r: Array = _w17send(S, snap, k, open, -side * float(far) * DirBands.BH, float(st[0]), float(st[1]), x0, y0)
					var told: String = "%s, %.1f bh in front, the stick %.1f %.1f" % ["a finish" if open else "a break", far, st[0], st[1]]
					print("W17 read: %s: %s" % [told, "it wasn't sent (%s)" % r[4] if not r[0] else "sent %.2f %.2f, hit from %s side" % [r[1], r[2], "its other" if r[3] else "the player's"]])
					if float(st[0]) == 0.0:
						rest[0] += int(r[0])
						rest[1] += int(r[0] and float(r[1]) * side > 0.0)
						continue
					if not r[0]:
						against.append(told + ": not sent")
						continue
					sent += 1
					across += int(r[3] and float(st[0]) * side < 0.0)
					widest = maxf(widest, absf(rad_to_deg(Vector2(float(st[0]), float(st[1])).angle_to(Vector2(float(r[1]), float(r[2]))))))
					if float(r[1]) * float(st[0]) <= 0.0:
						against.append("%s: sent %.2f %.2f" % [told, r[1], r[2]])
	ok(sent == 18 and across > 0 and against.is_empty(), "W17 the wall behind the body: it goes to the side the stick points to, %d of 18 sent, %d of them hit from the body's other side with the stick away from the wall (at least 1), at most %.0f degrees off the stick (printed, not judged)%s" % [
		sent, across, widest, "" if against.is_empty() else "; not so: " + "; ".join(against)])
	print("W17 read (not judged), the stick at rest: %d of 6 sent, %d of them at the wall" % rest)
	fin["breakAim"] = was[0]
	fin["sendBack"] = was[1]
	target.enabled = was[2]
	DirFinish.force = int(was[3])
	DirHorde.setChargeForce(-1)
	DirBeamMove.setStrikeForce(-1)


## One B from the saved moment at body k, held `out` along the line from the player until the blow has it: [whether it was sent, the way it left (ux, uy), whether the blow came from its other side, what was seen of one that wasn't].
func _w17send(S: SimState, snap, k: int, open: bool, out: float, sx: float, sy: float, x0: float, y0: float) -> Array:
	NetSnapshot.restore(S, snap)
	S.out.fx.clear()
	S.out.feed.clear()
	var P = S.fighters[0]
	var f = S.fighters[k]
	var x: float = SimWrap.wrap(x0 + out)
	for q in range(SimHorde.seats, SimHorde.placeEnd()):
		S.fighters[q].hd.worth = 1000.0   # (nobody else falls to it)
	P.face = 1 if out > 0.0 else -1
	P.ki = 100.0
	S.horde.mark[0] = k
	DirHorde._ts(P, DirHorde.T_ON, 1)
	f.x = x
	f.y = y0
	if open:
		DirHorde._break(S, P, f, 1, 0)
	else:
		f.hd.worth = 0.01
	var hold: int = 0 if open else 14   # level 1's live ticks (finish_check's TICKS)
	var seen: Array = []
	for t in range(hold + 90):
		var i := SimIntent.new()
		i.sig = t == 0
		i.sigHeld = t < hold
		if t <= hold:
			i.mx = sx
			i.my = sy
		_calm(S)
		P.hp = P.maxhp
		if P.hd.at == 0 and not DirFinish.held(f):
			_hang(P, x0, y0)
		if not DirFinish.held(f):
			f.x = x
			f.y = y0
			if DirHorde.broken(f):   # it hangs there, fresh, as in finish_check's _pin
				SimJuggle.send(S, f, 0.0, 1.0)
				DirHorde._ts(f, DirHorde.T_JS, S.tick + 1)
				DirHorde._ts(f, DirHorde.T_J0, S.tick + 1)
				DirHorde._ts(f, DirHorde.T_JOK, 1)
			f.vx = 0.0
			f.vy = 0.0
		S.out.fx.clear()
		S.out.feed.clear()
		SimCore.step(S, [i, null, null, null, null])
		for e in S.out.fx:
			if e.type == "launch" and int(e.actor) >= 0 and S.fighters[int(e.actor)] == f:   # (broken, it goes on in a flight slot, and the tick's events with it: SimHorde.carry)
				return [true, e.ux, e.uy, SimWrap.sdx(P.x, x) * out < 0.0, ""]
			if e.type == "launch" or (e.type == "cue" and String(e.kind) in ["horde_blow", "horde_break", "horde_finish", "horde_carry"]):
				seen.append("%d %s %s of %d" % [t, e.kind if e.type == "cue" else "launch", e.text if e.type == "cue" else "", int(e.actor)])
	return [false, 0.0, 0.0, false, "body %d, now %d, state %s, phase %d, worth %.2f; seen: %s" % [k, S.fighters.find(f), f.state, int(f.hd.phase), f.hd.worth, "nothing" if seen.is_empty() else ", ".join(seen.slice(0, 12))]]


## One tick with nothing pressed and no wind-up begun.
func _idle(S: SimState, P, x0: float, y0: float) -> void:
	_calm(S)
	if P.hd.at == 0:
		_hang(P, x0, y0)
	SimCore.step(S, [SimIntent.new(), null, null, null, null])
	S.out.fx.clear()
	S.out.feed.clear()


func _calm(S: SimState) -> void:
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		S.fighters[k].hd.ready = S.tick + 600


## The player kept at a place in the air, unhurt.
func _hang(P, x: float, y: float) -> void:
	P.hp = P.maxhp
	if P.state != "free":
		return
	P.x = x
	P.y = y
	P.vx = 0.0
	P.vy = 0.0


## The place on P's circle at phase ph, on side fs of P (0: not folded), as DirHorde.aiInput has it.
func _circlePlace(S: SimState, P, fs: float, ph: float) -> Array:
	var sx: float = SimDetMath.sin(ph)
	if fs != 0.0:
		sx = fs * absf(sx)
	return [SimWrap.wrap(P.x + DirHorde._crowdR() * sx), DirHorde._circleY(S, P, fs != 0.0, ph)]


## How far a body sent to place p would be from P, held at the ground.
func _awayFrom(S: SimState, P, p: Array) -> float:
	return SimDetMath.hypot(SimWrap.sdx(P.x, float(p[0])), maxf(float(p[1]), WorldTerrain.groundY(S, float(p[0]), 0.0)) - P.y)


## [the match, the wall's side, x, y, the planet]: seat 0 in the air a step from the wall of a house wide enough to hold the circle's half and taller
## than the player is high, the nearest roof in reach on that same side and far enough down for the fold to lean, and open air on the other side. []
## for none.
func _wallSpot() -> Array:
	var R: float = DirHorde._crowdR()
	for planet in [7, 4, 5, 9]:
		var S := SimCore.createSim()
		SimCore.newMatch(S, 5, {"p1": false, "p2": true}, {"horde": true, "intro": false, "planet": planet, "planetGen": 3, "walls": true})
		var P = S.fighters[0]
		for w in _across(S, 10.0 * DirBands.BH, INF, INF):
			if SimWrap.sdx(float(w[1]), float(w[2])) < R + 2.0:
				continue
			for side in [1.0, -1.0]:
				var x: float = SimWrap.wrap(float(w[1]) - 1.0 if side > 0.0 else float(w[2]) + 1.0)
				for down in [3.0, 5.0, 8.0, 12.0]:
					var y: float = float(w[3]) - down * DirBands.BH
					if y - WorldTerrain.groundY(S, x, 0.0) < 6.0 * DirBands.BH or not _airAt(S, x, y, side, R):
						continue
					_hang(P, x, y)
					var c: Array = WorldBrunt.roofCandidates(S, P)
					if c.is_empty() or SimWrap.sdx(P.x, S.buildings[int(c[0])].x) * side < 0.0:
						continue
					DirHorde._ts(P, DirHorde.T_RNEAR, (int(c[0]) + 1) * int(side))   # as DirHorde._roofRead marks it
					if DirHorde._foldSide(S, P, SimHorde.seats) == side and not is_nan(DirHorde._leanRoof(S, P)):
						return [S, side, x, y, planet]
		SimCore.dispose(S)
	return []


## Open air at the player's place and round the half circle away from the wall; the wall's own half is inside the house.
func _airAt(S: SimState, x: float, y: float, side: float, R: float) -> bool:
	for up in [-300.0, -150.0, 0.0, 150.0]:
		if not DirHorde._placeOpen(S, x, y + up, 0.0):
			return false
		for part in [0.5, 1.0]:
			if not DirHorde._placeOpen(S, SimWrap.wrap(x - side * R * part), y + up, 0.0):
				return false
			if DirHorde._placeOpen(S, SimWrap.wrap(x + side * R * part), y + up, 0.0):
				return false
	return true


## W18 (Game Design, rulings-2026-12-20.md section 2a, "However low they circle"; play.clearCircle): the places a pack circles to, at every height in open
## country and folded and leaning in a town, and then the bodies themselves round a player who hangs still.
func _w18() -> void:
	print("-- W18: no enemy waiting its turn comes nearer the player than the circle's inner edge, or passes through")
	var wasRoof: bool = WorldBrunt.roofOn()
	var wasFin: int = DirFinish.force
	var play: Dictionary = SimHorde.data().play
	var wasClear: bool = play.get("clearCircle", false) == true
	DirFinish.force = 1   # the circle sinks from 4 bh up with the aimed finish on (section 2a, "How high the fight sits")
	WorldBrunt.setRoof(false)
	var edge: float = float(play.crowdBh[0]) * DirBands.BH - 3.0   # (a crest between two of the points the rule reads can take 2 units of it)
	var S: SimState = _pack(7)
	var x0: float = _openX(S)
	if is_nan(x0):
		ok(false, "W18: open country on field planet 7, no house within 20 bh")
	else:
		var least: Dictionary = {true: INF, false: INF}
		var jump: Dictionary = {true: 0.0, false: 0.0}
		for up in [0.0, 1.0, 1.9, 2.0, 3.0, 4.0, 4.5, 5.0, 6.0, 8.0, 20.0]:
			for on in [false, true]:
				play["clearCircle"] = on
				_w18turn(S, x0, up, 0.0, least, jump, on)
		ok(least[true] >= edge and least[false] < 0.1 * DirBands.BH, "W18 the places: open country, 11 heights from the ground to 20 bh, 20 seconds each: the nearest %.2f bh from the player (2 or more); the circle as it was: %.2f" % [least[true] / DirBands.BH, least[false] / DirBands.BH])
		ok(jump[true] < 0.3 * DirBands.BH, "W18 no jump: a place never moves more than %.2f bh in a tick (under 0.3), so it turns back and never skips across the player" % [jump[true] / DirBands.BH])
		_w18climb(S, x0, edge)
		_w18past(S, x0)
	SimCore.dispose(S)
	var kept: int = 0
	for up in [8.0, 6.0, 5.5, 0.0]:
		if is_nan(x0):
			break
		var got: Dictionary = {}
		for on in [false, true]:
			play["clearCircle"] = on
			var M: SimState = _pack(7)
			got[on] = _w18still(M, x0, WorldTerrain.groundY(M, x0, 0.0) + up * DirBands.BH)
			SimCore.dispose(M)
		_w18said("%.1f bh over open country" % up, got, true)
		kept += int(got[false].side)
	ok(kept == 0, "W18 off: no body keeps a side (%d)" % kept)
	WorldBrunt.setRoof(true)
	var at: Array = _wallSpot()
	if at.is_empty():
		ok(false, "W18: a town where the fold leans, on planets 7, 4, 5 or 9")
	else:
		var T: SimState = at[0]
		var least2: Dictionary = {true: INF, false: INF}
		var jump2: Dictionary = {true: 0.0, false: 0.0}
		for on in [false, true]:
			play["clearCircle"] = on
			_w18turn(T, float(at[2]), NAN, float(at[3]), least2, jump2, on)
		ok(least2[true] >= edge and least2[false] < 0.1 * DirBands.BH and jump2[true] < 0.3 * DirBands.BH, "W18 the places: over a town, two of three leaning to the houses: the nearest %.2f bh (2 or more), no jump over %.2f bh a tick; the circle as it was: %.2f" % [
			least2[true] / DirBands.BH, jump2[true] / DirBands.BH, least2[false] / DirBands.BH])
		SimCore.dispose(T)
		var got2: Dictionary = {}
		for on in [false, true]:
			play["clearCircle"] = on
			var M: SimState = _pack(int(at[4]))
			got2[on] = _w18still(M, float(at[2]), float(at[3]))
			SimCore.dispose(M)
		_w18said("against a tall house in a town", got2, false)   # (the mend of W17 already keeps them off there)
	play["clearCircle"] = wasClear
	DirFinish.force = wasFin
	WorldBrunt.setRoof(wasRoof)


func _pack(planet: int) -> SimState:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 5, {"p1": false, "p2": true}, {"horde": true, "intro": false, "juggle": true, "planet": planet, "planetGen": 3, "walls": true})
	return S


## Twenty seconds of the circle's places round seat 0 held still, `up` bh over the ground at x (or at height y with up NAN), as DirHorde.aiInput sets them.
func _w18turn(S: SimState, x: float, up: float, y: float, least: Dictionary, jump: Dictionary, on: bool) -> void:
	var P = S.fighters[0]
	_hang(P, x, y if is_nan(up) else WorldTerrain.groundY(S, x, 0.0) + up * DirBands.BH)
	var last: Dictionary = {}
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		S.fighters[k].x = SimWrap.wrap(P.x + (1.0 if k % 2 == 0 else -1.0) * DirHorde._crowdR())
	for t in range(1200):
		S.tick += 1
		S.T += SimConst.DT
		for k in range(SimHorde.seats, SimHorde.placeEnd()):
			var p: Array = _setPlace(S, P, k)
			var d: float = _awayFrom(S, P, p)
			least[on] = minf(float(least[on]), d)
			if last.has(k):
				jump[on] = maxf(float(jump[on]), SimDetMath.hypot(SimWrap.sdx(float(last[k][0]), float(p[0])), float(p[1]) - float(last[k][1])))
			last[k] = p
			S.fighters[k].x = SimWrap.wrap(P.x + clampf(SimWrap.sdx(P.x, float(p[0])), -0.9 * DirBands.BH, 0.9 * DirBands.BH))   # (on its side, and near enough that only the ends of the circle decide where it crosses)


## The place pack body k is set at this tick, before any wall: [x, y].
func _setPlace(S: SimState, P, k: int) -> Array:
	var ph: float = S.T * DirHorde.CIRCLE_RATE + 2.0 * SimMathx.PI * float(k - SimHorde.seats) / float(SimHorde.places)
	var fs: float = DirHorde._foldSide(S, P, k)
	var p: Array = _circlePlace(S, P, fs, ph)
	if DirHorde.clearOn():
		var sd: float = DirHorde._circleSide(S, P, S.fighters[k], fs, ph)
		p[0] = SimWrap.wrap(DirHorde._sideX(P, sd, float(p[1]), ph, DirHorde._sideGround(S, P, sd, 0.0)))
	return p


## The same while the player rises and sinks through every height the rule changes at: still never nearer than the edge, and never across the player.
func _w18climb(S: SimState, x: float, edge: float) -> void:
	SimHorde.data().play["clearCircle"] = true
	var P = S.fighters[0]
	var ground: float = WorldTerrain.groundY(S, x, 0.0)
	var least: float = INF
	var across: int = 0
	var last: Dictionary = {}
	for t in range(3600):
		S.tick += 1
		S.T += SimConst.DT
		_hang(P, x, ground + (4.0 - 4.0 * SimDetMath.cos(float(t) / 57.0)) * DirBands.BH)
		for k in range(SimHorde.seats, SimHorde.placeEnd()):
			var p: Array = _setPlace(S, P, k)
			least = minf(least, _awayFrom(S, P, p))
			var dx: float = SimWrap.sdx(P.x, float(p[0]))
			if last.has(k) and float(last[k]) * dx < 0.0 and absf(dx - float(last[k])) > DirBands.BH:
				across += 1
			last[k] = dx
			S.fighters[k].x = p[0]
	ok(least >= edge and across == 0, "W18 a player rising and sinking between the ground and 8 bh for a minute: the nearest place %.2f bh, %d skips across the player" % [least / DirBands.BH, across])


## The player on the ground dashes past the enemies on one side, 9 bh in 12 ticks, both ways, at eight moments of the circle's turn: an enemy that's now more than a body
## height behind is never given a place on the other side of the player, back through them.
func _w18past(S: SimState, x: float) -> void:
	SimHorde.data().play["clearCircle"] = true
	var P = S.fighters[0]
	var ground: float = WorldTerrain.groundY(S, x, 0.0)
	var passed: int = 0   # enemies the player went by: ahead as the dash starts, behind at its end
	var ahead: Dictionary = {}
	var back: Array = []
	for m in range(8):
		for way in [1.0, -1.0]:
			_hang(P, x, ground)
			for k in range(SimHorde.seats, SimHorde.placeEnd()):
				S.fighters[k].x = SimWrap.wrap(x + (1.0 if k % 2 == 0 else -1.0) * DirHorde._crowdR())
			for t in range(150 + 31 * m):
				S.tick += 1
				S.T += SimConst.DT
				var run: int = t - 90 - 31 * m
				if run >= 0 and run < 12:
					_hang(P, SimWrap.wrap(P.x + way * 0.75 * DirBands.BH), ground)
				for k in range(SimHorde.seats, SimHorde.placeEnd()):
					var dx: float = SimWrap.sdx(P.x, S.fighters[k].x)
					if DirHorde._foldSide(S, P, k) != 0.0:
						continue   # (a folded one keeps to the houses' side, wherever it is)
					var p: Array = _setPlace(S, P, k)
					if run < 0:
						S.fighters[k].x = p[0]
						continue
					if run == 0:
						ahead[k] = dx * way > 0.0
					passed += 1 if run == 11 and bool(ahead.get(k, false)) and dx * way < -DirBands.BH else 0
					if absf(dx) > DirBands.BH and dx * SimWrap.sdx(P.x, float(p[0])) < 0.0:
						back.append([m, way, run, k, snappedf(dx / DirBands.BH, 0.1)])
	ok(back.is_empty() and passed >= 16, "W18 dashed past: %d enemies left behind in 16 dashes (16 or more), and on %d ticks one of them had a place on the player's other side (0) %s" % [passed, back.size(), str(back.slice(0, 3))])


## The bodies themselves round a player who hangs still at (x, y), nobody winding up: body-ticks within 1 bh after each one's first full turn on the
## circle, and how many body-ticks were counted.
func _w18still(S: SimState, x: float, y: float) -> Dictionary:
	var P = S.fighters[0]
	var turn: int = int(ceil(2.0 * SimMathx.PI / DirHorde.CIRCLE_RATE / SimConst.DT))
	var on: Dictionary = {}
	var r := {"near": 0, "seen": 0, "least": INF, "side": 0}
	for t in range(1500):
		_calm(S)
		_hang(P, x, y)
		SimCore.step(S, [SimIntent.new(), null, null, null, null])
		S.out.fx.clear()
		S.out.feed.clear()
		for k in range(SimHorde.seats, SimHorde.placeEnd()):
			var f = S.fighters[k]
			on[k] = int(on.get(k, 0)) + 1 if not f.out and f.state == "free" and int(f.hd.phase) == 2 else 0
			if int(on[k]) > turn:
				var d: float = DirBands.dist(P, f)
				r.seen += 1
				r.near += 1 if d < DirBands.BH else 0
				r.least = minf(float(r.least), d)
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		r.side += 1 if DirHorde._tg(S.fighters[k], DirHorde.T_SIDE) != 0 else 0
	return r


## before: whether the circle as it was must have come within 1 bh there, or the row proves nothing.
func _w18said(where: String, got: Dictionary, before: bool) -> void:
	ok(int(got[true].seen) >= 1000 and int(got[true].near) == 0 and (not before or int(got[false].near) > 0), "W18 the enemies themselves, %s, the player still: %d of %d body-ticks within 1 bh (0), the nearest %.2f bh; the circle as it was: %d of %d, the nearest %.2f" % [
		where, got[true].near, got[true].seen, float(got[true].least) / DirBands.BH, got[false].near, got[false].seen, float(got[false].least) / DirBands.BH])


## A strip x in open country: land, no building within 20 bh, the ground within 1 bh of level for 4 bh either way; NAN for none.
func _openX(S: SimState) -> float:
	for c in range(0, int(SimConst.W / SimConst.COL), 8):
		var x: float = float(c) * SimConst.COL
		var g: float = WorldTerrain.groundY(S, x, 0.0)
		if WorldWater.surfaceAt(S, x) > g - 1.0 or not WorldStructures.near(S, x, 20.0 * DirBands.BH).is_empty():
			continue
		var level: bool = true
		for i in range(-4, 5):
			level = level and absf(WorldTerrain.groundY(S, SimWrap.wrap(x + float(i) * DirBands.BH), 0.0) - g) < DirBands.BH
		if level:
			return x
	return NAN
