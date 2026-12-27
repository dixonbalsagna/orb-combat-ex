class_name DirHands
## Hands off a skidding body that holds LT (docs/design/the-skid.md section 3; the Executive Producer's brief of 23 December 2026). Behind interrupts.json handsOff.enabled (false: nothing here runs,
## no slot is sized, and every match is as it was).
##  - While a body sent by a blow skids with LT down, nothing its rival does lands on it but energy: no blow, catch, grab or throw. From the touch if LT was already down, else from the tick it goes down;
##    in the hops too; and while it gets up. LT up: as today, and it's caught where it is.
##  - Held to the stop, or freed on the way, it keeps that until it has had control for `fromControl` live ticks. An attack of its own ends them.
##  - With LT never held, nothing here is written: every tick is as it was.
##  - `whileLT` false: every skid, whatever is pressed (the brief as first given). `knockBacks` false: not the short skid on the feet after a knock-back.
##  - Left out: a finisher's or a crippling blow's send (launchSpecial), and Pile-On. The computer's LT doesn't count until it sends Simulation's own signal (brakeHeld).
##  - LT let go with no way out isn't punished at once, so both can see it: nothing lands before `fallGap` (18) live ticks after a let-go that ends in a fall, nor before `letGoGap` (6) after one that
##    does nothing. The chaser closes in meanwhile. LT down again inside the 6 is safe on. After a fall it is from tick 20 (Simulation's), but not from a chaser that was already closing in.
##  - The chaser flies in and rides with the body: a little behind it and above it, lower and closer as it slows, and down beside it as it stops. The blow the player picked lands on the first tick it may
##    (DirChaseTap._rising). A guard turns it as any blow; a dodge tapped since control came back makes it miss. If LT comes up, it catches.
##    `ride.waitAtStop` true: it flies on ahead instead, to where the body will stop, and waits over that place.
##  - A press made too soon waits in the queue as any press does (DirExchange._start), and starts on the first tick it may.
##  - `leaves` is for a body that takes off (the-skid.md step 2): the chase ends there with no follow-up, a blow already waiting goes too, and it has the same ticks from the moment it has control. The chase ends with the skid's `takeOff` on, whatever this switch says.
## State: five director integers in the T_ block (DirHorde: T_HF to T_HX), sized when first written.

static var _force: int = -1   # tools: -1 the data's switch, 0 off, 1 on


static func setForce(v: int) -> void:
	_force = v


static func cfg() -> Dictionary:
	return DirInterrupt.data().get("handsOff", {})


static func on(S: SimState) -> bool:
	return not S.hordeOn and (_force == 1 if _force >= 0 else bool(cfg().get("enabled", false)))


## Has this body skidded on the flight it's on? True from its first touch that skids to the end of its journey, hops and all.
static func _skids(f) -> bool:
	return f.state == "launched" and f.slideEvt != 0.0 and not f.launchSpecial and (not f.slideFeet or bool(cfg().get("knockBacks", true)))


## Is it fighting the skid: LT down, getting up, or taking off? Not in a fall. With the skid's ways out on, Simulation says it (SimSkid.handsOff, docs/sim/pending/skid-ways/CONTRACT.md); without them LT is the
## player's own, as a flight strike reads it. (handsOff goes on for its graceTicks after control. That part isn't read: the ticks after control are `fromControl`, live ones, and an attack ends them.)
static func _fights(S: SimState, f) -> bool:
	if not bool(cfg().get("whileLT", true)):
		return true
	var k = f.get("skd")
	if k != null:
		return f.state == "launched" and k.n == f.launchN and SimSkid.handsOff(S, f)   # (n: not the last send's record)
	var b = f.input.get("brakeHeld")   # (the computer's too, once it sends it)
	return (b != null and bool(b)) or (f.ai == null and DirZip._ltHeld(f))


## May no blow, catch, grab or throw land on f now? Read only.
static func off(S: SimState, f) -> bool:
	if f == null or not on(S):
		return false
	var h: int = DirHorde._tg(f, DirHorde.T_HF)
	if f.state == "launched":
		return (_skids(f) and _fights(S, f)) or h == -(f.launchN + 1) or (h == f.launchN + 1 and _gap(S, f))
	return h != 0


## LT came up with no way out: is it still within the gap? (T_HC below 0 is the tick it came up; 0 is this very tick, before `tick` has written it.)
static func _gap(S: SimState, f) -> bool:
	var at: int = DirHorde._tg(f, DirHorde.T_HC)
	return int(cfg().fallGap if _falls(f) else cfg().letGoGap) > (0 if at == 0 else DirBrawl._now(S) + at + 1)


## Is it flat after a failed stand (Simulation's fallT, 20 ticks)?
static func _falls(f) -> bool:
	var k = f.get("skd")
	return k != null and k.fallT > 0


## Is A closing in on a body that has let go: inside the gap, or since a fall it was there for? `off` still says whether anything may land on the body; for this A the catch comes though LT is down again.
static func _closes(S: SimState, A, D) -> bool:
	return DirHorde._tg(A, DirHorde.T_HR) == -1 or (D.state == "launched" and DirHorde._tg(D, DirHorde.T_HF) == D.launchN + 1 and not _fights(S, D))


## Is hands off D for A's chase? As `off`, but for a chaser that was closing in as they fell.
static func offFrom(S: SimState, A, D) -> bool:
	return off(S, D) and not (DirHorde._tg(A, DirHorde.T_HR) == -1 and _fights(S, D) and not _rises(D))


## Is it getting up (Simulation's stopT)?
static func _rises(f) -> bool:
	var k = f.get("skd")
	return k != null and k.stopT > 0


## The take-off's (the-skid.md section 3): SimSkid calls it, through SimDir, on the tick the body lets go to leave the ground, and only with the skid's `takeOff` on. Its rival's chase stops there with no
## blow to follow, whatever handsOff's own switch says. With that on, hands stay off the body too, LT or not, until it has had control for fromControl ticks.
## S.fighters is one fight's two bodies (SimStage), so in two against two a chase in the other fight goes on.
static func leaves(S: SimState, f) -> void:
	if S.hordeOn:
		return
	if on(S):
		_mark(f, -(f.launchN + 1))
	for A in S.fighters:
		if A == f:
			continue
		if DirChase.chasing(A):
			DirChase._end(S, A, f, "stopped")
		DirChaseTap.forget(A)   # (it was at the landing first, and its blow waits there)


## Has it let go to take off, its last ticks on the ground still to run (Simulation's offT)? No chase starts on it then: it would only end as it leaves, with a blow to follow.
static func leaving(f) -> bool:
	return f.skd != null and f.skd.offT > 0


## Did a chase's blow have to wait for this body (DirChaseTap._rising)? 0 no; 1 yes; 2 yes, and it tapped a dodge since control came back.
static func waited(f) -> int:
	return DirHorde._tg(f, DirHorde.T_HD)


## Is f attacking: a press, or a hold? In the queue too: a press kept from before comes out on the first tick it can.
static func _attacks(f) -> bool:
	var i = f.input
	return i.light or i.heavy or i.sig or i.context or i.lightHeld or i.heavyHeld or i.sigHeld or i.special > 0 or i.rsStart or i.rsHeld or i.rsRelease or not f.act.queue.is_empty()


## Once a live tick, before the chases (DirExchange._update).
static func tick(S: SimState) -> void:
	if not on(S):
		return
	for f in S.fighters:
		var h: int = DirHorde._tg(f, DirHorde.T_HF)
		if f.state == "launched":
			if h == -(f.launchN + 1):
				continue   # it's leaving the ground
			if _skids(f) and _fights(S, f):
				if h != f.launchN + 1 or DirHorde._tg(f, DirHorde.T_HC) != 0:
					_mark(f, f.launchN + 1)
			elif h == f.launchN + 1 and _gap(S, f):
				if DirHorde._tg(f, DirHorde.T_HC) == 0:
					DirHorde._ts(f, DirHorde.T_HC, -(DirBrawl._now(S) + 1))
			elif h != 0 or waited(f) != 0:
				_mark(f, 0)   # LT came up, or it was sent again
			continue
		if h == 0:
			continue
		var at: int = DirHorde._tg(f, DirHorde.T_HC)
		var now: int = DirBrawl._now(S)
		if at < 0:   # it stopped with LT up: the gap runs out, and no more
			if not _gap(S, f):
				_mark(f, 0)
			continue
		if at == 0:
			if f.state == "down" or f.state == "dropped" or f.stunTicks > 0:
				continue
			at = now + 1
			DirHorde._ts(f, DirHorde.T_HC, at)
			DirHorde._ts(f, DirHorde.T_HD, 1)
		if f.act.dodgeTick == S.tick:
			DirHorde._ts(f, DirHorde.T_HD, 2)
		if now - (at - 1) >= int(cfg().fromControl) or _attacks(f):
			DirHorde._ts(f, DirHorde.T_HF, 0)
			DirHorde._ts(f, DirHorde.T_HC, 0)   # (T_HD stays for the blow that waited, until the next send)


static func _mark(f, v: int) -> void:
	DirHorde._ts(f, DirHorde.T_HF, v)
	DirHorde._ts(f, DirHorde.T_HC, 0)
	DirHorde._ts(f, DirHorde.T_HD, 0)


# ---------------------------------------------------------------- the chaser, while it waits

## Is A riding with the body it chases, or coming down beside it? For Animation, Camera and QA.
static func riding(A) -> bool:
	return DirHorde._tg(A, DirHorde.T_HR) != 0


## A chase's tick on a body that's flying or skidding (DirChase.tick): true when A rode with it. False while hands are on it, or while A is still on its way: the chase's own flight goes on.
static func ride(S: SimState, A, D, offs: bool) -> bool:
	if not offs:
		if DirHorde._tg(A, DirHorde.T_HR) != -1:   # (that one stays on its way in, until its chase ends)
			done(A)
		return false   # it catches
	var c: Dictionary = cfg().ride
	var bh: float = DirInterrupt.BH
	var near: float = maxf(float(DirChase.cfg().get("catchBh", 1.5)), SimDetMath.hypot(float(c.behindBh), float(c.upBh)) + float(c.nearBh)) * bh
	if DirBands.dist(A, D) > near and not riding(A):
		return false
	if not riding(A):
		DirHorde._ts(A, DirHorde.T_HR, 1)
		if bool(c.waitAtStop):
			DirHorde._ts(A, DirHorde.T_HX, 0)
	var closes: bool = _closes(S, A, D)
	if _falls(D):
		DirHorde._ts(A, DirHorde.T_HR, -1)   # it's on its way in
	if bool(c.waitAtStop) and not closes:
		_ahead(S, A, D)
		return true
	var bx: float = D.vx * SimConst.DT   # the body's own next step
	var by: float = 0.0 if D.slide > 0.0 else D.vy * SimConst.DT   # (sliding, its height is followed and never foretold: the ground here is cut under it, so the slope to the ground ahead reads as a cliff)
	_step(S, A, D, 0.0 if closes else clampf(SimDetMath.hypot(D.vx, D.vy) / maxf(D.launchT, 0.001) / float(c.fromSpeed), 0.0, 1.0), bx, by)
	return true


## `waitAtStop`: one tick toward the place over where the body will stop, on the side it comes from, and there it stands. The place is forecast from the body as it is, every landReadTicks (the trench it
## has yet to dig isn't in it, so it moves a little as the body comes).
static func _ahead(S: SimState, A, D) -> void:
	var c: Dictionary = cfg().ride
	var bh: float = DirInterrupt.BH
	var at: int = DirHorde._tg(A, DirHorde.T_HX)
	if at == 0 or DirBrawl._now(S) % int(DirChase.cfg().tap.landReadTicks) == 0:
		at = int(round(float(WorldContact.journey(S, WorldContact.toBody(S, D)).end.x))) + 1
		DirHorde._ts(A, DirHorde.T_HX, at)
	var wx: float = SimWrap.wrap(float(at - 1) - SimDamage.jor(SimMathx.jsign(D.vx), A.face) * float(DirData.contact().offset))
	var wy: float = SimFighter.floorFor(S, A, wx, A.z) + float(c.upBh) * bh
	var ex: float = SimWrap.sdx(A.x, wx)
	var ey: float = wy - A.y
	var e: float = SimDetMath.hypot(ex, ey)
	A.vx = 0.0
	A.vy = 0.0
	A.face = SimDamage.jor(SimMathx.jsign(SimWrap.sdx(A.x, D.x)), A.face)
	if e <= float(c.stopUnits):
		A.rush = null
		return
	var most: float = maxf(float(c.aheadLeast), float(c.aheadPace) * SimDetMath.hypot(D.vx, D.vy) * SimConst.DT)
	var k: float = minf(minf(1.0, most / e), maxf(float(c.close), float(c.leastUnits) / e))
	var r := SimState.Rush.new()
	r.px = SimWrap.wrap(A.x + ex * k)
	r.py = maxf(A.y + ey * k, SimFighter.floorFor(S, A, r.px, A.z))
	r.end = S.T + SimConst.DT
	if S.depthOn:
		r.pz = A.z + (D.z - A.z) * k
	A.rush = r


## The body has stopped, and A was riding with it: true while A comes down beside it.
static func settles(S: SimState, A, D) -> bool:
	var n: int = absi(DirHorde._tg(A, DirHorde.T_HR))
	if n == 0:
		return false
	if D.state != "launched" and n <= int(cfg().ride.settleTicks) and _step(S, A, D, 0.0, 0.0, 0.0) > float(cfg().ride.stopUnits):
		DirHorde._ts(A, DirHorde.T_HR, n + 1)
		return true
	done(A)
	A.rush = null
	return false


## The chase is over, however it ended.
static func done(A) -> void:
	if riding(A):
		DirHorde._ts(A, DirHorde.T_HR, 0)


## One tick toward A's place beside the body: `u` 1 riding (behindBh behind it and upBh up) to 0 standing (striking distance, at its height, or on the ground under it); bx, by the body's own next step.
## Returns how far off its place A was. A rush laid afresh each tick, as the chase's own flight is: the picture reads a body on a rush all the while.
static func _step(S: SimState, A, D, u: float, bx: float, by: float) -> float:
	var c: Dictionary = cfg().ride
	var bh: float = DirInterrupt.BH
	var dx: float = SimWrap.sdx(D.x, A.x)
	var side: float = SimDamage.jor(SimMathx.jsign(dx), SimDamage.jor(-SimMathx.jsign(D.vx), -A.face))   # the side it came from
	var wx: float = SimWrap.wrap(D.x + side * SimMathx.jlerp(float(DirData.contact().offset), float(c.behindBh) * bh, u))
	var wy: float = maxf(D.y + float(c.upBh) * bh * u, SimFighter.floorFor(S, A, wx, A.z))
	var ex: float = SimWrap.sdx(A.x, wx)
	var ey: float = wy - A.y
	var e: float = SimDetMath.hypot(ex, ey)
	var k: float = minf(1.0, maxf(float(c.close), float(c.leastUnits) / maxf(e, 0.001)))   # a share of what's left each tick, so it slows into its place
	var r := SimState.Rush.new()
	r.px = SimWrap.wrap(A.x + bx + ex * k)
	r.py = maxf(A.y + by + ey * k, SimFighter.floorFor(S, A, r.px, A.z))
	r.end = S.T + SimConst.DT
	if S.depthOn:
		r.pz = A.z + (D.z + DirBrawl.arriveOff(S, D, side * float(DirData.contact().offset)) - A.z) * k
	A.rush = r
	A.vx = 0.0
	A.vy = 0.0
	A.face = SimDamage.jor(-side, A.face)
	return e
