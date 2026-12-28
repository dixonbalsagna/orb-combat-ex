extends SceneTree
## Whom the planet turns round in a Pile-On (data/fight/horde.json turnUnder, off; DirSwing._pointPick; Game Design, docs/world/ring-any-angle/game-design.md section 18). It sets the
## switch itself, and measures what a player sees: the ground under a fighter before a tick and after it, on the planet, and how far they are from the point.
##   one      one player in, the turn between waves, asked for by the run itself: still, flat out, there and back, climbing, landing half way; and the small turn after a knock-out
##   seats    a friend joins, or the player leaves, while it turns
##   two      two players in: who has the point (on the ground, then the slower, then whoever has waited longest), that it never changes hands, the wait with both on the ground,
##            a turn too slow to start and one too slow to go on, the nudge
##   godot --headless --path . --script res://sim/director/tools/turn_under_check.gd [-- --only=one,seats,two] [--negative-control]
## Each turn's line ends in the match's state after it: --only=one must print the same lines, those included, before and after a change that is for more players. More than two on one line:
## rings_n_check. The landmark launch is on, as in Orb's state. --negative-control: the switch stays off where a row turns it on. Every row about the rule must fail then, and every other row
## still hold: exit 0 when that's so.

const FAR: float = 1.0       # units: the furthest the point may be from its player
const SLIDE: float = 1.0     # units a second: the most the ground may slide under them
const HIGH: float = 3000.0   # units over the ground: clear of the buildings and most hills
const WAYS: Array = ["flat out", "there and back", "climbing"]

var fails: int = 0
var control: bool = false
var caught: int = 0


func ok(c: bool, what: String) -> void:
	print(("ok    " if c else "FAIL  ") + what)
	fails += 0 if c else 1


## A row about the rule: without it, it must fail.
func rule(c: bool, what: String) -> void:
	if not control:
		ok(c, what)
		return
	caught += 0 if c else 1
	ok(not c, "without the rule this row fails: " + what)


## 0 the switch off, 1 on with one player in, 2 with two as well.
func _switch(v: int) -> void:
	DirSwing.underForce = 0 if control else v


## A Pile-On before its first wave, over open land (the dry place with the fewest buildings within 5,000 units): seat 0 `up` units over it, and seat 1 `up1` units, 3,000 units
## ahead (parked over seat 0 with one player in).
func _stage(two: bool, up: float, up1: float = HIGH) -> SimState:
	SimInputData.load_and_apply()
	DirAI.level = "medium"
	DirSwing.underForce = 0
	DirSwing._lmForce = 1
	DirSwing.setRestForce(0)
	var S := SimCore.createSim()
	SimCore.newMatch(S, 7, {"p1": false, "p2": not two}, {"horde": true, "intro": false, "planet": 7, "planetSize": "small", "planetGen": 3, "touch": 2, "walls": false})   # (no walls: near a building they stop a turn or refuse it, which is another check's question)
	S.horde.rest = 100000   # no wave comes while a turn is staged
	for _t in range(5):
		SimCore.step(S, _pads(S, "still", "still", 0))
	var best: float = S.fighters[0].x
	var few: int = 1 << 30
	for k in range(int(SimConst.W / 1500.0)):
		var x: float = float(k) * 1500.0
		if not _dry(S, x) or not _dry(S, x + 3000.0):
			continue
		var n: int = WorldStructures.near(S, x, 5000.0).size()
		if n < few:
			few = n
			best = x
	for s in range(2):
		var P = S.fighters[s]
		P.x = SimWrap.wrap(best + (3000.0 * float(s) if two else 0.0))
		if P.out:
			continue   # (an empty seat keeps its parked height; its place still counts for the core's limits once both seats are empty)
		P.y = SimFighter.floorFor(S, P, P.x, 0.0) + (up if s == 0 else up1)
		P.vx = 0.0
		P.vy = 0.0
	S.out.fx.clear()
	S.out.feed.clear()
	return S


func _dry(S: SimState, x: float) -> bool:
	return SimFighter.floorFor(S, S.fighters[0], SimWrap.wrap(x), 0.0) > WorldWater.seaTop(S, SimWrap.wrap(x)) + 50.0


func _pad(way: String, t: int) -> SimIntent:
	var i := SimIntent.new()
	match way:
		"flat out":
			i.dash = true
			i.mx = 1.0
		"there and back":
			i.dash = true
			i.mx = 1.0 if (t / 40) % 2 == 0 else -1.0
		"climbing":
			i.dash = true
			i.mx = 1.0
			i.my = 0.6
		"slow":
			i.mx = 0.6
		"down":
			i.my = -1.0
		"drops":
			i.my = -1.0 if t >= 10 else 0.0
		"lands":   # flat out, then down to the ground
			i.dash = t < 10
			i.mx = 1.0 if t < 10 else 0.0
			i.my = 0.0 if t < 10 else -1.0
		"sets off":
			i.dash = t >= 40
			i.mx = 1.0 if t >= 40 else 0.0
		"stops":
			i.dash = t < 40
			i.mx = 1.0 if t < 40 else 0.0
	return i


## Every slot's input at tick t: what each seat does. An empty seat and the pack get none.
func _pads(S: SimState, way: String, way1: String, t: int) -> Array:
	var out: Array = [_pad(way, t), _pad(way1, t) if S.fighters[1].ai == null else null]
	while out.size() < S.fighters.size():
		out.append(null)
	return out


## The ground at strip x of a line, as a direction from the planet's middle.
func _ground(fr, x: float) -> Array:
	var a: float = SimWrap.sdx(fr.x0, x) / SimField.R
	return [fr.px * cos(a) + fr.tx * sin(a), fr.py * cos(a) + fr.ty * sin(a), fr.pz * cos(a) + fr.tz * sin(a)]


## Plays both seats' ways of flying until the turn that starts within `wait` ticks is at rest, or `most` ticks of it have run. Each measure is an array, a seat each: `off` the
## furthest the point was from them, `slide` the fastest the ground slid under them, `flown`, `stood` the tick they were first on the ground. mid(S, n), if given, is called before
## the turn's tick n.
func _turn(S: SimState, way: String, way1: String = "still", wait: int = 120, most: int = 900, mid: Callable = Callable()) -> Dictionary:
	var r := {"deg": 0.0, "plan": 0, "ticks": 0, "waited": 0, "jump": 0.0, "step": 0.0, "done": false, "off": [0.0, 0.0], "slide": [0.0, 0.0], "flown": [0.0, 0.0], "stood": [-1, -1]}
	var last: float = NAN
	for t in range(wait + most):
		var n: int = int(r.ticks)
		var was: bool = S.swing.active
		if was and n == 0:
			r.deg = absf(float(S.swing.left))
			r.plan = int(ceil(float(S.swing.ticks)))
			r.waited = t
		if was and mid.is_valid():
			mid.call(S, n)
		var x: Array = []
		var g: Array = []
		for q in range(2):
			var P = S.fighters[q]
			P.hp = P.maxhp
			P.ki = 100.0
			x.append(float(P.x))
			g.append(_ground(S.frame, float(P.x)))
		var live: bool = SimCore.step(S, _pads(S, way, way1, n if was else 0))
		S.out.feed.clear()
		S.out.fx.clear()
		if not was:
			if n > 0 or t >= wait:
				break
			continue
		if not live:
			continue
		r.ticks = n + 1
		for q in range(2):
			var P = S.fighters[q]
			var h: Array = _ground(S.frame, float(x[q]))
			r.slide[q] = maxf(float(r.slide[q]), sqrt(pow(h[0] - g[q][0], 2.0) + pow(h[1] - g[q][1], 2.0) + pow(h[2] - g[q][2], 2.0)) * SimField.R * 60.0)
			r.off[q] = maxf(float(r.off[q]), absf(SimWrap.sdx(S.frame.x0, float(x[q]))))   # (the core puts the line's own mark at the point of each tick's turn)
			r.flown[q] = float(r.flown[q]) + absf(SimWrap.sdx(float(x[q]), P.x))
			if not P.out:
				r.step = maxf(float(r.step), absf(SimWrap.sdx(float(x[q]), P.x)))
			if int(r.stood[q]) < 0 and P.y <= SimFighter.floorFor(S, P, P.x, P.z) + 1.0:
				r.stood[q] = n + 1
		if not is_nan(last):
			r.jump = maxf(float(r.jump), absf(SimWrap.sdx(last, S.frame.x0)))
		last = S.frame.x0
		if not S.swing.active:
			r.done = true
			break
		if n + 1 >= most:
			break
	r["state"] = String(SimHash.stateHash(S).gameplay).left(12)
	return r


func _say(r: Dictionary, q: int = 0) -> String:
	return "%.0f degrees in %d ticks (planned %d), %.0f units flown: the point at most %.1f units off, the ground sliding at most %.1f units a second (%s)" % [float(r.deg), int(r.ticks), int(r.plan), float(r.flown[q]), float(r.off[q]), float(r.slide[q]), String(r.state)]


## Did the whole turn go round seat q?
func _round(r: Dictionary, q: int) -> bool:
	return int(r.ticks) > 0 and float(r.off[q]) <= FAR and float(r.slide[q]) <= SLIDE


## The rest begins: ten seconds, and the run asks for its turn by itself.
func _restNow(S: SimState) -> void:
	DirSwing.setRestForce(1)
	S.horde.rest = int(SimHorde.data().rest.ticks)


func _one() -> void:
	print("-- one player in")
	var S: SimState = _stage(false, HIGH)
	_restNow(S)
	var snap = NetSnapshot.take(S)
	_switch(1)
	var r: Dictionary = _turn(S, "still")
	ok(bool(r.done) and float(r.deg) >= 44.9 and _round(r, 0), "between waves, still in the air: " + _say(r))
	for way in WAYS:
		NetSnapshot.restore(S, snap)
		_switch(0)
		print("      %s, the switch off: %s" % [way, _say(_turn(S, way))])
		NetSnapshot.restore(S, snap)
		_switch(1)
		r = _turn(S, way)
		rule(bool(r.done) and float(r.deg) >= 44.9 and float(r.flown[0]) >= 1000.0 and _round(r, 0), "between waves, %s: %s" % [way, _say(r)])
	SimCore.dispose(S)
	S = _stage(false, 150.0)
	_restNow(S)
	snap = NetSnapshot.take(S)
	_switch(0)
	print("      landing, the switch off: %s" % _say(_turn(S, "lands")))
	NetSnapshot.restore(S, snap)
	_switch(1)
	r = _turn(S, "lands")
	ok(int(r.stood[0]) > 0 and int(r.stood[0]) <= int(r.plan) - 20, "landing half way: on the ground from tick %d of a turn planned over %d" % [int(r.stood[0]), int(r.plan)])
	rule(bool(r.done) and int(r.ticks) <= int(r.plan) + 2, "landing half way doesn't hold the turn up: %s" % _say(r))
	SimCore.dispose(S)
	_tip()


func _tip() -> void:
	var S: SimState = _stage(false, HIGH)
	DirSwing.setTipForce(1)
	DirSwing.sightAllForTests = true   # (as horde_check's own tips: whether the picture shows the place is another row's question)
	var P = S.fighters[0]
	var snap = null
	for k in range(int(SimConst.W / 300.0)):
		P.x = float(k) * 300.0
		P.y = SimFighter.floorFor(S, P, P.x, 0.0) + 400.0
		if DirSwing._tipAim(S, P, float(P.x)).is_empty():
			continue
		for t in range(15):
			SimCore.step(S, _pads(S, "flat out", "still", t))   # up to speed
		var at = NetSnapshot.take(S)
		DirSwing._tipGo(S, P, -1)
		var goes: bool = S.swing.active and absf(float(S.swing.left)) >= 3.0
		NetSnapshot.restore(S, at)
		if goes:
			snap = at
			break
	ok(snap != null, "a place where a knock-out's turn has somewhere to go")
	if snap != null:
		_switch(0)
		DirSwing._tipGo(S, S.fighters[0], -1)
		print("      after a knock-out, flat out, the switch off: %s" % _say(_turn(S, "flat out")))
		NetSnapshot.restore(S, snap)
		_switch(1)
		DirSwing._tipGo(S, S.fighters[0], -1)
		var r: Dictionary = _turn(S, "flat out")
		rule(bool(r.done) and float(r.deg) >= 2.9 and float(r.flown[0]) >= 300.0 and _round(r, 0), "after a knock-out, flat out: %s" % _say(r))
		NetSnapshot.restore(S, snap)
		_switch(1)
		var x0: float = P.x
		S.fighters[S.horde.mark[0]].x = SimWrap.wrap(x0 - 20000.0)   # nobody in reach
		DirSwing.setTipForce(0)   # (with the tips on, every place flown past would count as seen by now, and a tip have nowhere to go)
		for t in range(75):
			P.ki = 100.0
			SimCore.step(S, _pads(S, "flat out", "still", t))
		DirSwing.setTipForce(1)
		P.x = x0   # back where a turn has somewhere to go
		P.y = SimFighter.floorFor(S, P, x0, 0.0) + 400.0
		var own: bool = DirSwing._flyingByChoice(S) != null
		var there: bool = not DirSwing._tipAim(S, P, float(P.x)).is_empty()
		DirSwing._tipGo(S, P, -1)
		ok(own and there, "a player over a second into their own flight, with a place for a turn to go")
		rule(own and there and not S.swing.active, "after a second of a player's own flight, flat out with the stick held still, it doesn't start")
	DirSwing.sightAllForTests = false
	DirSwing.setTipForce(-1)
	SimCore.dispose(S)


func _seats() -> void:
	print("-- a friend joins, or the player leaves, while it turns")
	var S: SimState = _stage(false, HIGH)
	_restNow(S)
	var snap = NetSnapshot.take(S)
	for who in [1, 0]:
		NetSnapshot.restore(S, snap)
		S.fighters[0].ai = null
		S.fighters[1].ai = SimState.AiState.new()
		_switch(1)
		var mid := func(T: SimState, n: int) -> void:
			if n == 40:
				SimCore.toggleAI(T, who)
		var r: Dictionary = _turn(S, "flat out", "still", 120, 900, mid)
		if who == 1:
			rule(int(r.ticks) > 60 and not S.fighters[1].out and _round(r, 0), "a friend joins: it goes on round the player who was there: %s" % _say(r))
		else:
			ok(float(r.jump) <= float(r.step) + 1.0, "the player leaves: the point never moves further in a tick than they flew in one (%.0f units, %.0f)" % [float(r.jump), float(r.step)])
			rule(bool(r.done) and int(r.ticks) >= 41 and int(r.ticks) - 41 <= int(DirSwing.cfg().restOut) + 6, "the player leaves: the turn is at rest %d ticks later" % (int(r.ticks) - 41))
	SimCore.dispose(S)


func _two() -> void:
	print("-- two players in")
	var S: SimState = _stage(true, HIGH)
	_restNow(S)
	var snap = NetSnapshot.take(S)
	var hs: Array = []
	var r: Dictionary = {}
	for v in [0, 1]:
		NetSnapshot.restore(S, snap)
		_switch(v)
		r = _turn(S, "flat out", "slow", 120, 240)
		hs.append(String(SimHash.stateHash(S).gameplay))
	ok(float(r.deg) >= 44.9 and hs[0] == hs[1], "with `two` off, the same turn to the bit (%.0f degrees)" % float(r.deg))
	# Who has it: the slower, whichever seat; the other's ground slides no faster than `mostSlide` (section 18.2: 1,000).
	for q in [0, 1]:
		NetSnapshot.restore(S, snap)
		_switch(2)
		DirSwing.setRestForce(0)   # up to speed before the ask
		for t in range(30):
			SimCore.step(S, _pads(S, "slow" if q == 0 else "flat out", "flat out" if q == 0 else "slow", t))
		_restNow(S)
		r = _turn(S, "slow" if q == 0 else "flat out", "flat out" if q == 0 else "slow")
		rule(_round(r, q), "both in the air, seat %d the slower: round them: %s" % [q, _say(r, q)])
		var most: float = float(DirSwing._underCfg().mostSlide)
		if control:
			print("      the other: %s" % _say(r, 1 - q))
		else:
			# (0.9: the limit has to be what holds it. How long the turn lasts isn't asked: held under leastRate for half a second it eases out)
			ok(float(r.slide[1 - q]) >= most * 0.9 and float(r.slide[1 - q]) <= most * 1.001, "the other flies off flat out: the limit holds their ground to %.0f units a second, %.0f allowed: %s" % [float(r.slide[1 - q]), most, _say(r, 1 - q)])
	# Somebody in a rush, a lunge or a held X's flight, is the faster one: it moves them with no speed of their own to read.
	NetSnapshot.restore(S, snap)
	_switch(2)
	S.fighters[0].rush = SimState.Rush.new()
	S.fighters[1].vx = 400.0
	rule(DirSwing._pointPick(S, S.fighters[0]) == 1, "one lunging, the other drifting at 400 a second: it's the drifting one's")
	# A tie goes to whoever didn't have the last one.
	NetSnapshot.restore(S, snap)
	_switch(2)
	var first: Dictionary = _turn(S, "still", "still")
	_restNow(S)
	var second: Dictionary = _turn(S, "still", "still")
	rule((_round(first, 0) and _round(second, 1)) or (_round(first, 1) and _round(second, 0)), "both hanging still, two turns: one round each (the point off seat 0 by %.0f, then %.0f)" % [float(first.off[0]), float(second.off[0])])
	# It never changes hands: the one who has it sets off, and the other stops.
	NetSnapshot.restore(S, snap)
	DirSwing.setRestForce(0)
	_switch(2)
	for t in range(30):
		SimCore.step(S, _pads(S, "still", "flat out", t))
	_restNow(S)
	r = _turn(S, "sets off", "stops")
	rule(_round(r, 0) and float(r.flown[0]) >= 500.0, "the one who has it flies off and the other stops: still round the same player: %s" % _say(r))
	SimCore.dispose(S)
	# One on the ground, the other flying off flat out: round the one on the ground.
	S = _stage(true, 0.0, HIGH)
	_settle(S, "down", "still")
	_switch(2)
	_restNow(S)
	r = _turn(S, "still", "flat out")
	ok(int(r.stood[0]) == 1 and _round(r, 0), "one on the ground: round them: %s" % _say(r))
	SimCore.dispose(S)
	# One knocked down and lying: round them, ahead of a partner who stands or flies, and ahead of whose blow it was (row 1a).
	for q in [0, 1]:
		S = _stage(true, 0.0, 0.0)
		_settle(S, "down", "down")
		_switch(2)
		DirHorde._down(S, S.fighters[q])
		_settle(S, "still", "still")
		var up: int = 1 - q
		rule(DirSwing._pointPick(S, S.fighters[up]) == q, "seat %d lying, seat %d standing and striking: it's the lying one's" % [q, up])
		S.fighters[up].y += 600.0
		rule(DirSwing._pointPick(S, S.fighters[up]) == q, "... and with seat %d in the air" % up)
		S.fighters[up].y -= 600.0
		S.fighters[q].y += 600.0
		rule(DirSwing._pointPick(S, S.fighters[q]) == up, "... but one knocked out in the air isn't lying yet: it's the standing one's")
		S.fighters[q].y -= 600.0
		if q == 0:
			S.fighters[0].hd.phase = 2
			S.fighters[0].state = "down"   # (thrown, and at rest where they landed)
			rule(DirSwing._pointPick(S, S.fighters[1]) == 0, "... and one at rest after a throw is lying")
			S.fighters[0].state = "free"
			S.fighters[0].hd.phase = 7
		snap = NetSnapshot.take(S)
		_restNow(S)
		r = _turn(S, "still", "still", 90, 30)
		rule(int(r.ticks) == 0, "one lying, the other standing: no turn between waves for a second and a half")
		NetSnapshot.restore(S, snap)
		_restNow(S)
		r = _turn(S, "climbing" if up == 0 else "still", "climbing" if up == 1 else "still", 120, 900, func(Q, n): if n == 20: Q.fighters[q].hd.phase = 2)
		rule(int(r.waited) >= int(DirSwing._underCfg().airTicks) and _round(r, q), "the other takes off: it starts %d ticks later round the one lying, and stays round them as they get up: %s" % [int(r.waited), _say(r, q)])
		SimCore.dispose(S)
	# Both on the ground: the turn between waves waits for one of them, and no other big turn starts where the limits would hold it under leastRate.
	S = _stage(true, 0.0, 0.0)
	_settle(S, "down", "down")
	_switch(2)
	snap = NetSnapshot.take(S)
	_restNow(S)
	r = _turn(S, "still", "still", 90, 30)
	rule(int(r.ticks) == 0, "both on the ground: no turn between waves for a second and a half")
	NetSnapshot.restore(S, snap)
	rule(not DirSwing._askRound(S, {"deg": 60.0, "cause": "form"}, DirSwing._pointPick(S, null)), "both on the ground, 3,000 units apart: a form's turn, which would crawl, doesn't start")
	NetSnapshot.restore(S, snap)
	_restNow(S)
	r = _turn(S, "still", "climbing")
	rule(int(r.waited) >= int(DirSwing._underCfg().airTicks) and _round(r, 0), "one takes off: it starts %d ticks later, round the one who stands: %s" % [int(r.waited), _say(r)])
	SimCore.dispose(S)
	# The other one lands in mid-turn: the limits hold it, and it doesn't crawl on. Both hang still, so the last tie says who has the turn: ask first, then let the other one drop.
	S = _stage(true, HIGH)
	_restNow(S)
	_switch(2)
	var has: int = maxi(0, DirSwing._pointPick(S, null))
	var o: int = 1 - has
	SimCore.dispose(S)
	for up in [150.0, 75.0, 30.0]:   # (the ground moves under them as it turns: the first height from which they're down in time)
		S = _stage(true, HIGH if has == 0 else up, HIGH if has == 1 else up)
		_restNow(S)
		_switch(2)
		r = _turn(S, "still" if has == 0 else "drops", "still" if has == 1 else "drops")
		if _landed(r, o) or up == 30.0:
			break
		SimCore.dispose(S)
	print("      round seat %d; the other lands at tick %d; the turn is at rest at tick %d (planned %d)" % [has, int(r.stood[o]), int(r.ticks), int(r.plan)])
	if _landed(r, o):
		rule(bool(r.done) and _round(r, has) and int(r.ticks) - int(r.stood[o]) <= int(DirSwing._underCfg().heldTicks) + int(DirSwing.cfg().restOut) + 4, "a turn the limits hold under leastRate for half a second eases out")
	else:
		ok(false, "the other lands while it turns")
	SimCore.dispose(S)
	_nudge()


## Both seats down on the ground (or as said) with no turn.
func _settle(S: SimState, way: String, way1: String) -> void:
	for t in range(20):
		SimCore.step(S, _pads(S, way, way1, t))


func _landed(r: Dictionary, q: int) -> bool:
	return int(r.stood[q]) > 0 and int(r.stood[q]) <= int(r.plan) - 20


## The nudge, with the landmark launch off (it doesn't run otherwise): round whoever is flying it, whoever is stiller.
func _nudge() -> void:
	DirSwing._lmForce = 0
	var S: SimState = _stage(true, HIGH)
	DirSwing._lmForce = 0
	_switch(2)
	for t in range(20):
		SimCore.step(S, _pads(S, "still", "flat out", t))
	DirSwing._askRound(S, DirSwing._walled({"deg": 5.0, "rate": 3.0, "cause": "small"}, S, "nudge"), DirSwing._pointFlying(S, S.fighters[1]))
	var r: Dictionary = _turn(S, "still", "flat out", 2, 30)
	rule(_round(r, 1), "a nudge goes round the one who's flying it: %s" % _say(r, 1))
	DirSwing._lmForce = 1
	SimCore.dispose(S)


func _init() -> void:
	var only: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = Array(a.trim_prefix("--only=").split(","))
		elif a == "--negative-control":
			control = true
	if only.is_empty() or only.has("one"):
		_one()
	if only.is_empty() or only.has("seats"):
		_seats()
	if only.is_empty() or only.has("two"):
		_two()
	DirSwing.underForce = -1
	DirSwing._lmForce = -1
	DirSwing.setRestForce(-1)
	DirAI.level = ""
	if control:
		print("      without the rule %d rows about it fail" % caught)
		ok(caught > 0, "negative control: these rows can see the rule")
	print("TURN UNDER: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)
