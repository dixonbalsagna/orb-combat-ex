extends SceneTree
## The swinging ring: the loop round the planet through the two fighters, and its tilt (DirSwing on the core's swing; encounter.md section 2;
## simulation.md section 11), on field worlds, in a one-on-one (Pile-On's ring has its own rows in horde_check, T17): the switch off asks nothing;
## a turn the score asks for brings its place onto the line; a plan's read of the end line leaves nothing behind; a match swings,
## twice the same, and at rest every building is where the line puts it; a landing's swing is at rest by its time; a rest rule
## rests it; a player flying flat out by choice keeps their line. The whole fights run on both arms of the landmark swing (swing.json landmark.enabled): the ring as main plays it, off, and as
## Orb's builds play it, on, where nothing under 20 degrees swings. The landmark's own rows are swing_landmark_check's.
## It was swing_check until 2026-12-12; net/tools/swing_check.gd, the same name, is another script (two players over a line).
##   godot --headless --path . --script res://sim/director/tools/ring_check.gd
## Ends on the verdict line.

const PLANETS := [7, 3, 11, 13]
const FIGHT_TICKS := 5400

var failed: int = 0


func _init() -> void:
	DirSwing.setForce(0)
	_off()
	DirSwing.setForce(1)
	_gen2()
	for p in PLANETS:
		_turnsOntoPlace(p)
		_planLeavesNothing(p)
	for lm in [0, 1]:
		DirSwing.setLmForce(lm)
		_match(7)
		_match(11)
	DirSwing.setLmForce(1)
	_flatOut()
	_chased()
	DirSwing.setLmForce(-1)
	_restRule()
	_restBy()
	_buildings()
	DirSwing.setForce(-1)
	print("RING: %d check(s) failed" % failed)
	quit(1 if failed > 0 else 0)


func _expect(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		failed += 1


func _setup(planet: int) -> Dictionary:
	return {"planet": planet, "touch": 1, "planetGen": 3, "intro": false, "horde": false}


func _start(planet: int, ai: bool = true) -> SimState:
	var S := SimCore.createSim()
	SimCore.newMatch(S, planet, {"p1": ai, "p2": ai}, _setup(planet))
	return S


func _step(S: SimState, n: int = 1) -> void:
	for _k in range(n):
		SimCore.step(S)
		S.out.fx.clear()
		S.out.feed.clear()


func _off() -> void:
	var S := _start(7)
	var picks: int = 0
	for _k in range(FIGHT_TICKS):
		SimCore.step(S)
		for e in S.out.fx:
			if e.type == "cue" and (e.kind == "swing_place" or e.kind == "swing_nudge"):
				picks += 1
		S.out.fx.clear()
		S.out.feed.clear()
		if S.game.ko != null:
			break
	_expect(picks == 0 and S.swing.n == 0, "the switch off: no pick, no swing (%d, %d)" % [picks, S.swing.n])
	# Another block's switch can size the integers past the swing's (a grapple's, say). What the switch off promises is that the swing wrote nothing there.
	var ints = S.fighters[0].act.dirI
	var wrote: int = 0
	for i in range(DirSwing._b(), mini(ints.size(), DirSwing._b() + DirSwing.W_N)):
		if int(ints[i]) != 0:
			wrote += 1
	_expect(wrote == 0, "the switch off: nothing in the swing's slots (%d)" % wrote)
	SimCore.dispose(S)


## The switch on, off a field world: nothing to turn.
func _gen2() -> void:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 7, {}, {"planet": 7, "touch": 1, "planetGen": 2, "intro": false, "horde": false})
	_expect(S.frame == null and not DirSwing.on(S), "gen 2: no line, so the switch does nothing")
	for _k in range(600):
		SimCore.step(S)
		for e in S.out.fx:
			if e.type == "cue" and e.kind == "swing_place":
				_expect(false, "gen 2: a pick")
		S.out.fx.clear()
		S.out.feed.clear()
	SimCore.dispose(S)


## The signs: for each place a candidate names, the turn asked brings the line's way onto it, either side of the pivot. With the
## law off: two idle fighters standing far apart would only slow it.
func _turnsOntoPlace(planet: int) -> void:
	SimField.data()["limitOff"] = true
	DirSwing.everyPlace = true
	var S := _start(planet, false)
	if S.frame == null:
		_expect(false, "planet %d has no field world" % planet)
		SimCore.dispose(S)
		return
	var done: int = 0
	for side in [1, -1]:
		_step(S, 2)
		var pv: float = float(S.fighters[0].x)
		var list: Array = DirSwing.candidates(S, pv, side, 150.0, 30000.0)
		var one = null
		for c in list:
			if int(c.id) >= 0 and absf(float(c.turn)) >= 20.0:
				one = c
				break
		if one == null:
			continue
		SimSwing.ask(S, {"deg": float(one.turn), "cause": "launch", "pivotX": pv})
		var limit: int = 0
		while S.swing.active and limit < 6000:
			_step(S)
			limit += 1
		_expect(not S.swing.active, "planet %d: it came to rest (%d ticks)" % [planet, limit])
		var found: bool = false
		for pl in DirSwing.places(S, DirSwing._planet(S), DirSwing._frame(S, pv), 1.0e9):
			if int(pl.id) == int(one.id):
				found = true
				var off: float = absf(fposmod(float(pl.phi) - (0.0 if side > 0 else 180.0) + 180.0, 360.0) - 180.0)   # worked out here, not by DirSwing._turnFor, which the turn came from
				_expect(off < 1.0, "planet %d side %d: a %.1f degree turn brings %s %d onto the line (%.3f off)" % [planet, side, float(one.turn), String(one.kind), int(one.id), off])
		_expect(found, "planet %d: the place is still listed" % planet)
		done += 1
	_expect(done > 0, "planet %d: a place to turn onto" % planet)
	SimField.data()["limitOff"] = false
	SimCore.dispose(S)


## A plan's read of the end line, and a running swing's, changes nothing the state keeps.
func _planLeavesNothing(planet: int) -> void:
	DirSwing.everyPlace = false
	var S := _start(planet, false)
	_step(S, 2)
	var A = S.fighters[0]
	var h0 = SimHash.stateHash(S)
	var bx0: PackedFloat64Array = S.bX.duplicate()
	var fr = S.frame.copy()
	SimSwing._applyTurn(fr, float(A.x), 60.0)
	var was = S.frame
	DirSwing._planOn(S, fr, float(S.fighters[1].x))
	var g1: float = WorldTerrain.groundY(S, float(A.x) + 3000.0, 0.0)
	var moved: bool = S.bX != bx0
	DirSwing._planOff(S)
	var g0: float = WorldTerrain.groundY(S, float(A.x) + 3000.0, 0.0)
	_expect(S.frame == was and DirSwing._was == null, "planet %d: the frame is back" % planet)
	_expect(SimHash.stateHash(S) == h0, "planet %d: the hash is the same after a plan's read" % planet)
	var same: bool = S.bX.size() == bx0.size()
	for i in range(S.bX.size() if same else 0):
		same = same and absf(S.bX[i] - bx0[i]) < 0.001
	_expect(same, "planet %d: the poses are back" % planet)
	moved = moved or DirSwing._posed.is_empty()   # no building within a plan's reach: nothing to move
	_expect(moved and g1 != g0, "planet %d: the plan read another line: the ground 3000 on, %.1f against %.1f" % [planet, g1, g0])
	SimCore.dispose(S)


## A whole fight, twice: swings happen, the frame stays unit and square, nothing leaks out of a plan, poses at rest match the line.
func _match(planet: int) -> void:
	var a: Array = _fight(planet)
	var b: Array = _fight(planet)
	print("      planet %d, the ring as %s" % [planet, "Orb's builds play it (the landmark swing on)" if DirSwing.lmOn() else "main plays it (the landmark swing off)"])
	_expect(a[0] == b[0], "planet %d: two runs, one hash" % planet)
	_expect(int(a[1]) > 0, "planet %d: swings ran (%d, of which %d big, on %d ticks)" % [planet, int(a[1]), int(a[2]), int(a[3])])
	var least: float = float(DirSwing.cfg().landmark.minDeg) if DirSwing.lmOn() else float(DirSwing.cfg().minDeg)   # from the data, not the code that keeps it
	_expect(float(a[8]) >= least, "planet %d: no swing was asked under this ring's least, %.0f degrees (the least asked was %.1f)" % [planet, least, float(a[8])])
	_expect(int(a[4]) == 0, "planet %d: no plan left its frame in place (%d)" % [planet, int(a[4])])
	_expect(float(a[5]) < 0.5, "planet %d: at rest, once the far poses are done, the worst pose is %.3f off the line (%d rests)" % [planet, float(a[5]), int(a[7])])
	_expect(float(a[6]) < 0.5, "planet %d: on the rest's own tick, the worst pose a plan can ask about is %.3f off the line" % [planet, float(a[6])])


func _fight(planet: int) -> Array:
	var S := _start(planet)
	var big: int = 0
	var leak: int = 0
	var ticks: int = 0
	var worst: float = 0.0
	var worstNear: float = 0.0
	var rests: int = 0
	var was: bool = false
	var due: bool = false
	var least: float = 999.0   # the smallest turn a swing began with
	for _k in range(FIGHT_TICKS):
		SimCore.step(S)
		for e in S.out.fx:
			if e.type == "cue" and e.kind == "swing_place":
				big += 1
		S.out.fx.clear()
		S.out.feed.clear()
		if DirSwing._was != null:
			leak += 1
		if S.swing.active:
			if not was:
				least = minf(least, absf(float(S.swing.deg)))
			ticks += 1
			due = false
		elif was:
			due = true
			for i in SimSwing._poseList(S):   # the buildings a plan can ask about are right at once. With places everywhere the far ones follow, a share a tick (SimSwing._posesFar)
				SimField.strip(S, S.bDir[i * 3], S.bDir[i * 3 + 1], S.bDir[i * 3 + 2])
				worstNear = maxf(worstNear, absf(SimWrap.sdx(SimField.sx, S.bX[i])))
		if due and S.swing.poseK < 0:
			due = false
			rests += 1
			for i in range(S.bX.size()):
				SimField.strip(S, S.bDir[i * 3], S.bDir[i * 3 + 1], S.bDir[i * 3 + 2])
				worst = maxf(worst, absf(SimWrap.sdx(SimField.sx, S.bX[i])))
		was = S.swing.active
		if S.game.ko != null:
			break
	var out: Array = [SimHash.stateHash(S), S.swing.n, big, ticks, leak, worst, worstNear, rests, least]
	SimCore.dispose(S)
	return out


## A rest rule (a KO, say) eases a running swing out, once.
func _restRule() -> void:
	var S := _start(7, false)
	_step(S, 2)
	SimSwing.ask(S, {"deg": 170.0, "cause": "launch"})
	_step(S, 40)
	_expect(S.swing.active and S.swing.rate > 0.0, "a running swing before the rule")
	S.fighters[0].interior = S.buildings[0]   # a tower chain
	_step(S, 1)
	var t: float = float(S.swing.ticks)
	_expect(DirSwing._resting(S.swing), "a rest rule rests it (%s)" % DirSwing.restRule(S))
	_step(S, 1)
	_expect(float(S.swing.ticks) == t or not S.swing.active, "and doesn't ask again")
	S.fighters[0].interior = null
	_step(S, int(DirSwing.cfg().restOut) + 2)
	_expect(not S.swing.active, "it's down in its ease")
	SimCore.dispose(S)


## Seat 0 flies flat out along the line with the stick held one way (`my`: a little up or down), the other body kept 5,000 units behind. How many of the ticks it was flat out.
func _fly(S: SimState, n: int, my: float = 0.0, lt: bool = true) -> int:
	var P = S.fighters[0]
	var E = S.fighters[1]
	var flat: int = 0
	for _k in range(n):
		var i := SimIntent.new()
		i.mx = 1.0
		i.my = my
		i.dash = lt
		P.hp = P.maxhp
		P.ki = 100.0
		SimCore.step(S, [i, SimIntent.new()])
		S.out.fx.clear()
		S.out.feed.clear()
		E.x = SimWrap.wrap(P.x - 5000.0)
		E.y = P.y
		E.vx = 0.0
		E.vy = 0.0
		flat += 1 if P.state == "free" and absf(float(P.vx)) >= 0.9 * SimFighter.flightSpeed(S, P, true) else 0
	return flat


func _askFor(S: SimState, a: String) -> void:
	if a == "a chase":
		DirSwing.atChase(S, S.fighters[1], S.fighters[0])
	else:
		DirSwing.atPause(S, S.fighters[1])


## A player's own flight (docs/world/ring-any-angle/game-design.md sections 13 and 18.2), with the landmark swing on, as Orb's builds play it: once a player has flown flat out
## for a second with the stick held still and the other out of reach, no turn of the director's starts, and one that's running eases out; the turn between waves alone runs on.
## Each ask that must be refused is made again from the same tick with LT let go, and has to be taken there: else the row says nothing.
func _flatOut() -> void:
	var asks: Array = ["a chase", "a form's pause"]
	var spots: int = 0
	var began: Dictionary = {}
	var let: Dictionary = {}
	var early: Dictionary = {}
	for p in PLANETS:
		var S := _start(p, false)
		_step(S, 2)
		var fresh = NetSnapshot.take(S)
		var eased: bool = false   # the two running turns, once a planet
		for k in range(3):
			NetSnapshot.restore(S, fresh)
			var P = S.fighters[0]
			P.x = SimWrap.wrap(float(k) * SimConst.W / 3.0)
			P.y = SimFighter.floorFor(S, P, P.x, P.z) + 1500.0
			S.fighters[1].x = SimWrap.wrap(P.x - 5000.0)
			_fly(S, 60)
			if _fly(S, 75) < 75:
				continue   # (something in the way here: the rule isn't in force, so nothing to ask)
			spots += 1
			var snap = NetSnapshot.take(S)
			for a in asks:
				var n0: int = S.swing.n
				_askFor(S, a)
				_fly(S, 2)
				began[a] = int(began.get(a, 0)) + (1 if S.swing.n > n0 else 0)
				NetSnapshot.restore(S, snap)
				_fly(S, 1, 0.0, false)
				_askFor(S, a)
				_fly(S, 2, 0.0, false)
				let[a] = int(let.get(a, 0)) + (1 if S.swing.n > n0 else 0)
				NetSnapshot.restore(S, snap)
				_fly(S, 30, 0.25)   # the stick moved half a second ago: not a flight by choice yet
				_askFor(S, a)
				_fly(S, 2, 0.25)
				early[a] = int(early.get(a, 0)) + (1 if S.swing.n > n0 else 0)
				NetSnapshot.restore(S, snap)
			if not eased:
				eased = true
				_fly(S, 1, 0.25)   # the second starts again
				SimSwing.ask(S, {"deg": 170.0, "cause": "chase"})
				_fly(S, 45, 0.25)
				var runs: bool = S.swing.active and not DirSwing._resting(S.swing)
				_fly(S, 15 + int(DirSwing.cfg().restOut) + 3, 0.25)
				_expect(runs and not S.swing.active, "planet %d: a running turn eases out once a flight is the player's own (at three quarters of a second it ran: %s; %d ticks later it runs: %s)" % [p, runs, 18 + int(DirSwing.cfg().restOut), S.swing.active])
				NetSnapshot.restore(S, snap)
				var walls: bool = S.wallsOn
				S.wallsOn = false   # this row asks about the flight's rule alone: a building may stop any turn (rulings-2026-12-19.md section 5), and the next row asks about that
				var r: Array = _between(S, 170.0, 90)
				_expect(r[0] == RUNS, "planet %d: the turn between waves runs on through a flight of the player's own (%s)" % [p, _told(r)])
				if p == PLANETS[0]:   # the reader itself: a turn that ends by its plan, and two that are cut
					for c in [[25.0, "", DONE], [170.0, "rest", EASED], [170.0, "halt", CUT]]:
						NetSnapshot.restore(S, snap)
						S.wallsOn = false
						r = _between(S, c[0], 90, c[1])
						_expect(r[0] == c[2], "... a turn of %.0f degrees%s reads as: %s (%s)" % [c[0], "" if c[1] == "" else ", cut after 40 ticks (%s)" % c[1], c[2], _told(r)])
				if walls:   # as the match has them: a building may stop it or have it refused, and nothing else may
					NetSnapshot.restore(S, snap)
					S.wallsOn = true
					r = _between(S, 170.0, 90)
					_expect(r[0] in [RUNS, DONE, HOUSE, NEAR], "planet %d: with the walls, only a building ends it before its time (%s)" % [p, _told(r)])
				S.wallsOn = walls
		SimCore.dispose(S)
	_expect(spots >= 9, "a player flies flat out for over a second at %d of %d spots" % [spots, PLANETS.size() * 3])
	for a in asks:
		_expect(int(began.get(a, 0)) == 0, "%s's turn doesn't start under a player who has flown flat out for a second (%d of %d did)" % [a, int(began.get(a, 0)), spots])
		_expect(int(let.get(a, 0)) >= 3, "... the same ask is taken as LT is let go (%d of %d)" % [int(let.get(a, 0)), spots])
		_expect(int(early.get(a, 0)) >= 3, "... and half a second after the stick has moved (%d of %d)" % [int(early.get(a, 0)), spots])


const RUNS: String = "still running"
const DONE: String = "came to its planned end"
const HOUSE: String = "stopped by a building"
const NEAR: String = "not taken, a building is nearer than its least"
const EASED: String = "eased out"
const CUT: String = "cut short"


## The turn between waves, asked now, with seat 0 flying flat out for up to n ticks: [what became of it, the ticks it ran, the degrees it turned, the degrees planned].
## The degrees are added up tick by tick, because the core sets what's left to 0 whenever a turn stops, whatever stopped it. A building's stop is asked for just before the
## tick, with the core's own test (SimSwing._wouldTrap). cut: after 40 ticks the turn is eased out ("rest") or stopped ("halt"), for the controls.
func _between(S: SimState, deg: float, n: int, cut: String = "") -> Array:
	if not DirSwing._take(S, "rest", S.fighters[0], {"id": -1, "s": 1.0, "kind": "open"}, {"deg": deg, "cause": "chase"}, "fighter"):
		var clear: float = SimSwing.clearAngle(S, SimSwing._pivotFree(S), deg, 1.0) if S.wallsOn else deg
		return [NEAR if clear < DirSwing.wallMin("rest") else "not taken", 0, 0.0, 0.0]
	var sw = S.swing
	var plan: float = float(sw.deg)
	var turned: float = 0.0
	for k in range(n):
		var next: float = SimSwing.at(sw, sw.tau + 1.0) - SimSwing.at(sw, sw.tau)
		var house: bool = S.wallsOn and SimSwing._wouldTrap(S, SimSwing._pivot(S), next * sw.way)
		var left: float = absf(sw.left)
		if k == 40 and cut == "rest":
			SimSwing.rest(S, 10)
		elif k == 40 and cut == "halt":
			SimSwing.halt(S)
		_fly(S, 1)
		if not sw.active:
			if house:
				return [HOUSE, k + 1, turned, plan]
			if left <= next + 0.01:
				return [DONE, k + 1, turned + left, plan]
			return [CUT, k + 1, turned, plan]
		if DirSwing._resting(sw):
			return [EASED, k + 1, turned, plan]
		turned += left - absf(sw.left)
	return [RUNS, n, turned, plan]


func _told(r: Array) -> String:
	return "%s; %d ticks, %.0f of %.0f degrees turned" % [r[0], r[1], r[2], r[3]]


## The same in a real fight, nothing staged: a player who only flies away flat out, one way, and a computer that comes after them. The computer flying flat out over 3,000 units
## behind asks for a turn every second (DirSwing._fleeTick), so on the code before this row they start.
func _chased() -> void:
	for p in [7, 11]:
		var S := SimCore.createSim()
		SimCore.newMatch(S, p, {"p1": false, "p2": true}, _setup(p))
		var P = S.fighters[0]
		var own: int = 0       # ticks they've been flat out with the other out of reach, up to now
		var held: int = 0      # ... ticks past their first second
		var starts: int = 0
		var others: int = 0
		for _t in range(2400):
			var i := SimIntent.new()
			i.mx = 1.0
			i.dash = true
			P.hp = P.maxhp
			P.ki = 100.0
			var n0: int = S.swing.n
			var live: bool = SimCore.step(S, [i, null])
			S.out.fx.clear()
			S.out.feed.clear()
			if not live:
				continue
			if S.swing.n > n0:
				if own > 60:
					starts += 1
				else:
					others += 1
			var flat: bool = P.state == "free" and absf(float(P.vx)) >= 0.9 * SimFighter.flightSpeed(S, P, true) and absf(SimWrap.sdx(P.x, S.fighters[1].x)) > 3000.0
			own = own + 1 if flat else 0
			held += 1 if own > 60 else 0
			if S.game.ko != null:
				break
		_expect(held >= 120, "planet %d: a player flies from the computer flat out, past their first second for %d ticks" % [p, held])
		_expect(starts == 0, "planet %d: no turn starts in those ticks (%d did; %d at other times)" % [p, starts, others])
		SimCore.dispose(S)


## A launch's ask, through a hit-stop, is at rest by its flight's time and has turned as far as that allowed. Also the guard: a
## swing the law has all but stopped gives up.
func _restBy() -> void:
	SimField.data()["limitOff"] = true
	var S := _start(7, false)
	_step(S, 2)
	var keep := [S.frame.tx, S.frame.ty, S.frame.tz]
	S.dirS.stop = 0.2
	var by: int = 90 - int(DirSwing.cfg().restTicks)
	var t0: int = S.tick
	_expect(DirSwing._take(S, "launch", S.fighters[0], {"id": -1, "s": 1.0, "kind": "open"}, {"deg": 170.0, "cause": "launch", "pivotX": float(S.fighters[0].x), "restBy": by, "later": true}, "launcher"), "the pick is taken")
	var asked: float = 0.0
	var at: int = -1
	for _k in range(240):
		_step(S)
		if S.swing.active:
			asked = float(S.swing.deg)
		elif asked > 0.0:
			at = S.tick - t0
			break
	_expect(at > 12 + by - 3 and at <= 12 + by + 2, "asked to rest %d live ticks after a 12-tick stop: rests at %d" % [by, at])
	_expect(asked < 170.0 and asked > 30.0, "the angle gave way to the time: %.1f" % asked)
	_expect(S.frame.tx != keep[0] or S.frame.ty != keep[1] or S.frame.tz != keep[2], "and the line moved")
	SimField.data()["limitOff"] = false
	SimCore.dispose(S)
	var S2 := _start(7, false)
	_step(S2, 2)
	SimSwing.ask(S2, {"deg": 170.0, "cause": "launch"})
	S2.swing.age = int(DirSwing.cfg().stallTicks)
	_step(S2, 1)
	_expect(DirSwing._resting(S2.swing), "a swing past stallTicks rests")
	SimCore.dispose(S2)


## Section 15, in a town: a standing building is offered, a turn that loses the town costs until two sends, and after a turn no
## building off the fight's depth is a target.
func _buildings() -> void:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 11, {"p1": false, "p2": false}, {"planet": 7, "touch": 2, "planetGen": 3, "intro": false, "horde": false})
	var A = S.fighters[0]
	var D = S.fighters[1]
	var target = null
	for b in S.buildings:
		if b.alive and b.row == 1.0 and not WorldSettle.noTarget(b.landmark) and (target == null or absf(SimWrap.sdx(A.x, b.x)) < absf(SimWrap.sdx(A.x, target.x))):
			target = b
	D.x = SimWrap.wrap(target.x - target.w * 0.5 - 600.0)
	D.y = WorldTerrain.groundY(S, D.x) + 80.0
	A.x = SimWrap.wrap(D.x - 58.0)
	A.y = D.y
	var list: Array = DirSwing.candidates(S, A.x, 1, 120.0, 13000.0)
	var offered: int = 0
	var costed: int = 0
	var most: float = 0.0
	for c in list:
		offered += 1 if c.has("bld") else 0
		costed += 1 if float(c.get("lost", 0.0)) > 0.0 else 0
		most = maxf(most, float(c.get("lost", 0.0)))
	_expect(offered > 0, "in a town, standing buildings are offered (%d)" % offered)
	_expect(costed > 0 and most > 0.0, "a turn that loses them costs (%d, most %.2f)" % [costed, most])
	var worst: Dictionary = {}
	for c in list:
		if float(c.get("lost", 0.0)) == most:
			worst = c
			break
	var dirNoCost: Dictionary = worst.duplicate()
	dirNoCost.erase("lost")
	var P = DirSwing._planet(S)
	var fr: Dictionary = DirSwing._frame(S, A.x)
	var a: float = float(DirSwing._direction(S, worst, A, 1, 13000.0, 120.0, P, fr).s)
	var b: float = float(DirSwing._direction(S, dirNoCost, A, 1, 13000.0, 120.0, P, fr).s)
	_expect(absf(b - a - float(DirSwing.cfg().buildings.leave) * most) < 0.0001, "the cost is leave times the share lost (%.2f)" % (b - a))
	DirSwing._s(S, DirSwing.W_SENDS, int(DirSwing.cfg().buildings.sends))
	var after: Array = DirSwing.candidates(S, A.x, 1, 120.0, 13000.0)
	var still: int = 0
	for c in after:
		still += 1 if c.has("lost") else 0
	_expect(still == 0, "after its sends, a turn costs nothing (%d)" % still)
	SimCore.dispose(S)
	var S2 := SimCore.createSim()
	SimCore.newMatch(S2, 11, {"p1": false, "p2": false}, {"planet": 7, "touch": 2, "planetGen": 3, "intro": false, "horde": false})
	SimSwing.ask(S2, {"deg": 60.0, "cause": "launch"})
	var guard: int = 0
	while S2.swing.active and guard < 900:
		_step(S2)
		guard += 1
	var D2 = S2.fighters[1]
	var bad: int = 0
	var seen: int = 0
	var step: int = 0
	while step < 40:
		D2.x = SimWrap.wrap(D2.x + 900.0)
		D2.y = WorldTerrain.groundY(S2, D2.x) + 80.0
		for bi in WorldBrunt.candidates(S2, D2):
			seen += 1
			var bz: float = float(S2.buildings[bi].z) - float(D2.z)
			if bz > WorldBrunt.BR_Z_FRONT or -bz > WorldBrunt.BR_Z_BACK:
				bad += 1
		step += 1
	_expect(guard < 900, "the turn rested (%d)" % guard)
	DirSwing.everyPlace = false
	var S3 := _start(7, false)
	var P3 = DirSwing._planet(S3)
	var all: int = P3.n
	var built: int = DirSwing.places(S3, P3, DirSwing._frame(S3, float(S3.fighters[0].x)), 200000.0).size()
	_expect(built > 0 and (built < all or S3.bFirst > 0), "only built places count as towns (%d of %d; with places everywhere, all of them are built)" % [built, all])
	SimCore.dispose(S3)
	_expect(bad == 0, "after a turn, no target stands off the fight's depth (%d of %d)" % [bad, seen])
	SimCore.dispose(S2)
