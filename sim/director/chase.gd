class_name DirChase
## The chase of a launch is the zip (Game Design's rulings-2026-10-22.md 7c; brawl-second-pass.md section 16, "chasing your
## own launch": a zip at a launched rival that follows the body as drawn travel and lands a blow that sends him on,
## nudged by the stick). Behind data/director/interrupts.json chase.enabled (false: nothing runs, no slot is written, no
## cue is sent).
##  - Who: a player pressing X or Y with LT held while his own launch flies (DirExchange.requestAttack, before the zip's),
##    or the AI, at a send of its own, on its level's chaseShare (data/director/ai.json; times chase.skyMul when the send
##    goes up into open sky), no sooner than its reaction time after the send. Either pays the zip's ki (the strike's 20,
##    the heavy's 30); without it there is no chase.
##  - The flight: a rush at the body, re-aimed each live tick, at speedMul (1.25) times the sent body's speed and never
##    under minSpeed (1,900 u/s). The approach cap of 4d doesn't hold it (the camera rides with it).
##  - The catch: within catchBh of him while he flies, the zip's blow lands (the strike's or the heavy's damage) and sends
##    him on: the launch planner from where he is, at sendForce, the chaser's stick its tilt. The chaser is free again in
##    the air, and may chase again with the ki.
##  - Too late: when his landing comes before the catch would, the chase flies to his landing and arrives there with it,
##    for the first move. It ends there, or at maxTicks.
## The cue: SimFx.cue kind "chase", text start, catch, landing or stopped, target the sent fighter's slot, n his launch
## number, amount the chase's speed.
## State: f.act.dirI slots after the wall kick's (sized only when the switch is on).

const CH_SEEN: int = 0    # the AI: the rival's launch number it has drawn for, plus 1
const CH_AT: int = 1      # the AI: the live tick it may start, plus 1; 0 no chase drawn
const CH_ON: int = 2      # the live tick his chase started, plus 1; 0 none
const CH_W: int = 3       # the chase's blow: 1 the strike (X), 2 the heavy (Y)
const CH_N: int = 4
const TILT_X: Array = [0.0, 0.7071, 1.0, 0.7071, 0.0, -0.7071, -1.0, -0.7071]   # the launch planner's tilts, 1 up then clockwise
const TILT_Y: Array = [1.0, 0.7071, 0.0, -0.7071, -1.0, -0.7071, 0.0, 0.7071]


static func cfg() -> Dictionary:
	return DirInterrupt.data().get("chase", {})


static func on() -> bool:
	return _own() or DirChaseTap.on()


## chase.enabled's own route: LT with a press, and the AI's. (On with the rally: 23d.)
static func _own() -> bool:
	return DirInterrupt.on() and (bool(cfg().get("enabled", false)) or DirRally.on())


static func _base() -> int:
	if _baseAt < 0:
		_baseAt = DirWallKick._base() + DirWallKick.WK_N
	return _baseAt   # a constant: the chain is walked once


static var _baseAt: int = -1


static func _g(f, k: int) -> int:
	var i: int = _base() + k
	return f.act.dirI[i] if i < f.act.dirI.size() else 0


static func _s(f, k: int, v: int) -> void:
	var b: int = _base()
	if f.act.dirI.size() < b + CH_N:   # sized: every part before this one is (it follows DirGrapple.END)
		DirGrapple._size(f)
		if f.act.dirI.size() < b + CH_N:
			f.act.dirI.resize(b + CH_N)
	f.act.dirI[b + k] = v


## True while f is chasing.
static func chasing(f) -> bool:
	return on() and _g(f, CH_ON) > 0


## The zip's price for the chase's blow.
static func _price(heavy: bool) -> float:
	var z: Dictionary = DirZip.cfg()
	return float((z.get("heavy", {}) if heavy else z.get("strike", {})).get("ki", 30.0 if heavy else 20.0))


## A player's attack press (DirExchange.requestAttack, before the zip's): true when the chase takes it. LT with X or Y while
## his own launch flies starts it; a press during it is spent.
static func takes(S: SimState, A, kind: String) -> bool:
	if not on() or A.ai != null:
		return false
	if DirChaseTap.on() and DirChaseTap.takes(S, A, kind):
		return true   # power-scale.md section 4: no LT
	if not _own():
		return false
	if kind == "sig":
		return _spikePress(S, A)   # 23d 6: B from above him in a rally is the spike
	if chasing(A):
		DirBrawl._ev(S, A, "press_ack", "chase", DirBrawl._cell(kind)).n = S.tick
		return true
	var D = SimRoster.opp(S, A)
	if (A.input.stanceMask & DirZip.LT) == 0 or D.state != "launched" or D.launchBy != A or D.launchSpecial or DirChaseTap.bJourney(A, D) or DirHands.leaving(D):
		return false
	if A.state != "free" or A.stunTicks > 0 or S.dirS.ex != null or S.game.ko != null:
		return false
	var heavy: bool = kind == "heavy"
	if A.ki < _price(heavy):
		DirBrawl._ev(S, A, "press_ack", "chase_no_ki", DirBrawl._cell(kind)).n = S.tick
		return true   # no ki, no chase (the press is spent: a launched rival has no other answer)
	_begin(S, A, D, heavy)
	return true


## A player's B (kind "sig"): in a rally of his, with his rival in flight and him above, the spike link (23d 6): a
## chase whose catch slams him straight down. Pressed during a chase, it makes that chase's catch the spike. False
## otherwise: B is what it always was.
static func _spikePress(S: SimState, A) -> bool:
	if not DirRally.on() or not DirBrawl.isB(A, "sig"):
		return false
	var D = SimRoster.opp(S, A)
	if not DirRally._owner(S, A, D) or D.state != "launched" or D.launchBy != A or DirHands.leaving(D):
		return false
	if chasing(A):
		_s(A, CH_W, 3)
		DirBrawl._ev(S, A, "press_ack", "spike", "b").n = S.tick
		return true
	if A.state != "free" or A.stunTicks > 0 or S.dirS.ex != null or S.game.ko != null or A.y <= D.y + float(DirRally.cfg().get("spikeAboveBh", 0.5)) * DirInterrupt.BH:
		return false
	_begin(S, A, D, false, true)
	return true


## A link press that waited for his first free tick (DirRally.queues; 10-26 item 7): its chase starts now. k: 1 X,
## 2 Y, 3 B.
static func startQueued(S: SimState, A, D, k: int) -> void:
	if k == 3:
		_spikePress(S, A)
		return
	if chasing(A) or D.state != "launched" or D.launchBy != A or D.launchSpecial or DirChaseTap.bJourney(A, D) or DirHands.leaving(D):
		return
	var heavy: bool = k == 2
	if A.ki < _price(heavy):
		DirBrawl._ev(S, A, "press_ack", "chase_no_ki", DirBrawl._cell("heavy" if heavy else "light")).n = S.tick
		return
	_begin(S, A, D, heavy)


## The AI (DirAI.aiInput, before the approach cap): its draw at a send of its own, and its start. True while it chases
## (its rush moves it; the cap doesn't hold it).
static func steer(S: SimState, f, o, i: SimIntent) -> bool:
	if not _own() or f.ai == null or o == null:
		return false
	if chasing(f):
		return true
	if o.state != "launched" or o.launchBy != f or o.launchSpecial or DirHands.leaving(o):
		return false
	if _g(f, CH_SEEN) != o.launchN + 1:
		_s(f, CH_SEEN, o.launchN + 1)
		_s(f, CH_AT, 0)
		var sh: float = float(DirAI.lv().get("chaseShare", 0.0))
		if _sky(S, o):
			sh *= float(cfg().get("skyMul", 1.0))
		if DirRally._owner(S, f, o):
			sh = float(DirRally._ai().get("link", sh))   # 23d: in a rally of its own, its level's link share
		if (f.ki >= _price(false) or DirRally.waitsKi(S, f, o)) and SimRng.keyed(int(S.game.seed), "chase.ai", o.launchN * 4 + S.fighters.find(f)) < sh:
			var rt: int = int(DirAI.skill().get("reactTicks", 14))
			if DirRally._owner(S, f, o):
				rt = maxi(0, rt - DirRally.sinceSend(S, f))   # 10-26 item 7: in a rally its reaction runs from the send, not from when it was free
			_s(f, CH_AT, S.tick + rt + 1)
	if _g(f, CH_AT) == 0 or S.tick + 1 < _g(f, CH_AT) or f.state != "free" or f.rush != null or S.dirS.ex != null:
		return false
	if f.ki < _price(false) and DirRally.waitsKi(S, f, o):
		return false   # 10-26 item 40: in its own rally its drawn link waits for the ki while he flies
	_s(f, CH_AT, 0)
	if f.ki < _price(false):
		return false
	_begin(S, f, o, false)
	return true


## A tap's chase (DirChaseTap): at the price it's worked out. pick: 1 the strike, 2 the heavy, 3 drives him down.
static func startTap(S: SimState, A, D, pick: int, cost: float) -> void:
	A.ki -= cost
	_s(A, CH_ON, DirBrawl._now(S) + 1)
	setBlow(A, pick)
	DirRally.commitStick(S, A, D)
	_cue(S, A, D, "start")
	DirSwing.atChase(S, A, D)
	SimEvents.feed(S, A.name + " CHASES", "after " + D.name + "'s flight (" + str(int(cost)) + " ki): at " + str(int(_speed(D))) + " u/s")


static func setBlow(A, pick: int) -> void:
	_s(A, CH_W, pick)


static func _begin(S: SimState, A, D, heavy: bool, spike: bool = false) -> void:
	if not spike:
		A.ki -= _price(heavy)   # (the rally's spike is a B: no zip price)
	_s(A, CH_ON, DirBrawl._now(S) + 1)
	_s(A, CH_W, 3 if spike else (2 if heavy else 1))
	DirRally.commitStick(S, A, D)   # the stick's class, read once at the commit (Controls' rule)
	_cue(S, A, D, "start")
	DirSwing.atChase(S, A, D)
	SimEvents.feed(S, A.name + " CHASES", "a zip after " + D.name + "'s flight (" + str(int(_price(heavy))) + " ki): at " + str(int(_speed(D))) + " u/s")


## The chase's speed now: speedMul times the sent body's, never under minSpeed.
static func _speed(D) -> float:
	var c: Dictionary = cfg()
	return maxf(float(c.get("minSpeed", 1900.0)), float(c.get("speedMul", 1.25)) * SimDetMath.hypot(D.vx, D.vy))


## Once a live tick (DirExchange.dirUpdate): each chase is re-aimed, catches, or arrives at the landing.
static func tick(S: SimState) -> void:
	if not on():
		return
	var c: Dictionary = cfg()
	DirChaseTap.tick(S)
	for A in S.fighters:
		if _g(A, CH_ON) <= 0:
			continue
		var D = SimRoster.opp(S, A)
		var tap: bool = DirChaseTap.on() and A.ai == null
		if A.state != "free" or S.game.ko != null or S.dirS.ex != null or (DirBrawl._now(S) - (_g(A, CH_ON) - 1) > int(c.get("maxTicks", 120)) and not DirRally._owner(S, A, D) and not tap):
			_end(S, A, D, "stopped")
			continue
		if D.state != "launched":
			if DirHands.settles(S, A, D):
				continue   # it rode with a skidding body (DirHands): down beside them first
			if A.rush == null:
				if tap:
					DirChaseTap.landed(S, A, D, _g(A, CH_W) != 1)
				_end(S, A, D, "landing")   # he came down before the catch: the chaser arrives at his landing, for the first move
			continue
		if tap and DirChaseTap.onCurve(A):
			if A.rush == null:
				DirChaseTap.landed(S, A, D, false)
				_end(S, A, D, "landing")
			continue   # it's on its way to the landing, with no catch
		var offs: bool = DirHands.offFrom(S, A, D)
		if DirHands.ride(S, A, D, offs):
			continue   # hands off a skidding body that holds LT: it rides with it, and its blow waits (DirChaseTap._rising)
		var d: float = DirBands.dist(A, D)
		# within catchBh of him, plus the gap he opens in one live tick: the rush steps to where he is before he moves,
		# so a chaser that has caught him reads one tick behind (at a fast send, more than catchBh)
		var since: int = DirBrawl._now(S) - (_g(A, CH_ON) - 1)
		if d <= float(c.get("catchBh", 1.5)) * DirInterrupt.BH + SimDetMath.hypot(D.vx, D.vy) * SimConst.DT and not offs and (not tap or since >= int(c.tap.minCatchTicks)):
			_catch(S, A, D)
			continue
		var v: float = _speed(D)
		var n: int = maxi(1, int(ceil(d / (v * SimConst.DT))))
		var least: int = 1
		if tap:
			var ease: float = minf(1.0, float(since + 1) / maxf(1.0, float(c.tap.easeTicks)))   # the rush builds, so the picture doesn't jump after him
			least = maxi(1, int(ceil(d / (float(c.tap.maxSpeed) * ease * SimConst.DT))))   # it never jumps
			n = maxi(least, mini(n, int(c.tap.arriveTicks) - since))   # you rush him: it's a blow, and not a long flight behind him
		var tl: int = DirChaseTap.landingIn(S, A, D) if tap and not offs else 0   # (a body that has skidded has landed: no forecast)
		if not tap and not offs:
			var land: Dictionary = DirLaunch.predictFlight(S, D.x, D.y, D.vx / maxf(D.launchT, 0.001), D.vy, D.launchT)   # (his vx carries the traversal factor)
			tl = int(ceil(float(land.get("t", 99.0)) * DirData.TICKS_PER_SEC))
		var r := SimState.Rush.new()
		r.tgt = D
		if tap:
			if tl > 1 and tl < n and tl - 1 >= least:
				n = tl - 1   # at him before his landing, if it can without a jump; else at him as he's landed, and the blow lands there
			r.off = 0.0
		elif tl > 0 and tl < n and DirRally._owner(S, A, D):
			n = maxi(1, tl - 1)   # 10-26 item 22(e): a rally's chase always arrives, at him before his landing
			r.off = 0.0
		elif tl > 0 and tl < n:
			r.off = DirBands._endOff(S, D, SimMathx.jsign(SimWrap.sdx(D.x, A.x)) if SimWrap.sdx(D.x, A.x) != 0.0 else -D.face)   # beside him where he lands
			n = tl
		else:
			r.off = 0.0   # at him
		r.end = S.T + float(n) * SimConst.DT
		if S.depthOn:
			r.offZ = DirBrawl.arriveOff(S, D, r.off)
		A.rush = r
		A.vx = 0.0
		A.vy = 0.0


## The catch: the zip's blow lands and sends him on, the chaser's stick its tilt.
static func _catch(S: SimState, A, D) -> void:
	var c: Dictionary = cfg()
	var kind: String = DirRally.linkKind(S, A, D, _g(A, CH_W) == 3, _g(A, CH_W) == 2) if DirRally.on() else ("spike" if _g(A, CH_W) == 3 else "chase")   # 23d 6, 17 to 19: the link's kind (a tap's B drives him down)
	if DirRally.on() and DirRally.teched(S, A, D, kind):
		A.rush = null
		_end(S, A, D, "teched")
		return   # 23d 8: he teched its arrival
	if DirChaseTap.on() and A.ai == null:
		DirChaseTap.carry(S, A, D)   # (before the blow sends him on: the speed it caught him at)
	blow(S, A, D, _g(A, CH_W) == 2 or kind == "spike")
	if DirChaseTap.on() and A.ai == null:
		DirChaseTap.caught(S, A, D)
	if D.state != "launched" and D.state != "free" and D.state != "down":
		_end(S, A, D, "catch")
		return
	var force: float = SimPower.sendForce(S, A, float(c.get("sendForce", 1600.0)), "chase")
	var tilt: int = _tilt(A)
	if kind == "spike":
		tilt = 5   # straight down
	elif kind == "palm_turn":
		tilt = DirRally.palmTilt(A)   # the Protagonist's open palm turns him across his flight (23d item 21)
	elif kind == "overtake":
		tilt = 7 if D.vx > 0.0 else 3   # back the way he came: the zip passes him and meets him head-on
		A.x = SimWrap.wrap(D.x + SimMathx.jsign(D.vx) * float(c.get("catchBh", 1.5)) * DirInterrupt.BH)
		A.face = -SimMathx.jsign(D.vx)
	var r: Dictionary
	if kind == "plate_chase":
		var pl: Dictionary = DirRally.plateLine(S, A, D)   # the Rival's exact line, with no bend (23d item 19)
		r = {"best": pl, "top": [pl], "all": [pl]}
	else:
		DirRally.linkNoDown(tilt, kind, DirChaseTap.on() and A.ai == null)   # 10-26 item 32: on a neutral stick no link's send is down (the spike aside); a tap chase's catch too (Game Design 16b)
		DirSwing.atLaunch(S, A, D, force)
		r = DirLaunch.chooseLaunch(S, A, D, force, false, "", tilt, true)
		DirSwing.atPlanned(S, r.best)
		DirRally.clearNoDown()
	var all: PackedStringArray = []
	for k in r.all:
		all.append(k.name + " " + SimMathx.jstr(SimMathx.jround(k.s)))
	SimFx.launchPlan(S, A, D, "|".join(all), r.best.name)
	if r.best.name != "KNOCK BACK":   # (never with noKnock; a send as melee's, with no launcher's power carried)
		var lkind: int = DirBrawl.kindOfSend(r.best)
		DirCamIntent.launch(S, A, D, r.best)
		if S.brakeOn and D.brk != null:
			D.brk.marks = DirBrawl.freshMarks(S, D, lkind)
		DirLaunch.doLaunch(S, A, D, r.best, force)
		DirCamIntent.launched(S, D)
		DirCalm.atSend(S, A, D, r.best)
		DirSwing.atSend(S, A, D, r.best)
		DirBrawl.markKind(S, D, lkind)
		DirRally.onLink(S, A, D, kind, r.best)   # 23d 6: a rally's link
		if _g(A, CH_W) == 3:
			DirChaseTap.ended(A)   # B at a catch is the chain's full stop: no chase takes this journey (Game Design, 2026-12-07)
		if DirChaseTap.on() and A.ai == null:
			DirChaseTap.caught(S, A, D)   # (he's on a new launch number now)
			DirChaseTap.hang(S, A, D, kind == "spike")
	_end(S, A, D, "catch")


## The chase's blow lands: the strike's or the heavy's damage.
static func blow(S: SimState, A, D, heavy: bool) -> void:
	var dmg: float = float(DirZip.cfg().get("heavy", {}).get("damage", 132.0)) if heavy else float(DirBrawl.cfg().get("light", {}).get("damage", 26.0))
	dmg *= DirRally.linkWorth(S, A, D)   # 10-26 item 33: a link deals its share of the blow
	A.rush = null
	A.face = SimDamage.jor(SimMathx.jsign(SimWrap.sdx(A.x, D.x)), A.face)
	SimDamage.hit(S, null, A, D, dmg, {"kind": "zip", "ignoreStance": true, "noParry": true, "stop": 0.08 if heavy else 0.05, "shake": 9.0 if heavy else 5.0})


## The chaser's stick as the launch planner's tilt (1 up, then clockwise by eighths; 0 neutral). The AI leaves it to the
## planner.
static func _tilt(A) -> int:
	if A.ai != null:
		return 0
	var mx: float = A.input.mx
	var my: float = A.input.my
	if SimDetMath.hypot(mx, my) <= SimAct.awayDead:
		return 0
	var best: int = 0
	var bd: float = -INF
	for k in range(8):
		var dot: float = mx * float(TILT_X[k]) + my * float(TILT_Y[k])
		if dot > bd:
			bd = dot
			best = k + 1
	return best


## The send goes up into open sky: he rises faster than he travels, and no building stands over him.
static func _sky(S: SimState, o) -> bool:
	if o.vy <= absf(o.vx):
		return false
	for bi in WorldStructures.near(S, o.x, 0.0):
		var b = S.buildings[bi]
		if b.alive and absf(SimWrap.sdx(o.x, b.x)) <= SimBox.halfX(b) and b.h + WorldTerrain.groundY(S, b.x) > o.y:   # (its footprint's width along the line, as drawn: SimBox)
			return false
	return true


static func _end(S: SimState, A, D, why: String) -> void:
	_s(A, CH_ON, 0)
	DirHands.done(A)
	if why == "stopped" and A.rush != null and A.rush.tgt == D:
		A.rush = null
	_cue(S, A, D, why)


static func _cue(S: SimState, A, D, text: String) -> void:
	SimFx.cue(S, A, "chase", text, "")
	var e = S.out.fx[S.out.fx.size() - 1]
	e.target = float(S.fighters.find(D))
	e.n = D.launchN
	e.amount = _speed(D)
