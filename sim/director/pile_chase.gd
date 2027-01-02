class_name DirPileChase
extends RefCounted
## Pile-On: flying after the one you sent (Game Design, docs/design/chase-in-pile-on.md; Orb: "such a fun way to showboat your martial attacks", and of the first one: "get the flight
## speed and everything under control"). Behind data/fight/horde.json chase.enabled (off: nothing here runs and no slot is written).
##  - After a last hit (DirFinish) that body may be flown after once, for one blow, sent where the left stick points as it lands. Pointed elsewhere, never. With nobody else for this
##    press to hit, a stick toward it or at rest does it; with somebody else, only a stick pushed or turned toward it since the blow, and an enemy within nearBh that way comes first.
##    One that slides along the ground takes that push even with nobody else there: a mash never cuts a slide off. A grab's low release goes the same way (DirFinish.go).
##  - After a break by B or a held stick the body is hit as before (the juggle's six), but no sooner than catchTicks after it left: a mashed press flies after it.
##  - The flight eases in and out: slow to start, fastest half way, and beside the body at the body's own speed as the blow lands.
##  - The pack's clock runs on: one swing meant for the chaser goes to the partner, or one enemy flies after the chaser. One for each chase, always a new one.
## State: integers on act.dirI, hashed with the rest.

const P_BY: int = 160     # on a body a seat sent: that seat plus 1, and 8 x how (LAST, BREAK); 0 none
const P_AT: int = 161     # ... the tick it left, plus 1; 0 while its blow still holds it
const P_DONE: int = 162   # ... 1 once it has been flown after
const P_T0: int = 163     # ... the tick of its finish's own clock (DirFinish.F_AT) before that
const P_FOR: int = 164    # ... the seat flying at it, plus 1
const P_SX: int = 165     # on a seat: its left stick as its last sending blow landed, in thousandths
const P_SY: int = 166
const P_SAT: int = 167    # ... that tick, plus 1; 0 over
const P_FR: int = 168     # ... 1 once that stick has been let go, or turned past turnDeg, since
const P_ON: int = 169     # ... the chase it's on: LAST or BREAK; 0 none
const P_K: int = 170      # ... the tick its flight began, plus 1
const P_OWE: int = 171    # ... the tick a chase began whose swing is still owed, plus 1; 0 none
const P_X: int = 172      # on a pack body lent to the partner for one swing: the chaser's seat plus 1, and 8 more once it has begun; 0 none
const P_LOW: int = 173    # on a body a finish sent: 1 when it left along the ground, or to come down close by and slide (along); 0 it flies
const P_TOP: int = 174    # on a seat: the longest step its flight may make, in thousandths of a unit (limit)
const P_PX: int = 175     # ... where the flight stood at the end of the last tick, in thousandths (keep)
const P_PY: int = 176

const LAST: int = 1
const BREAK: int = 2

static var force: int = -1            # tools: -1 the data's switch, 0 off, 1 on
static var waitForTests: bool = true  # tests only: false, no wait for catchTicks
static var askForTests: bool = true   # tests only: false, any press flies after it, whoever else is there
static var slideForTests: bool = true   # tests only: false, one that slides is flown after like any other
static var sizeForTests: bool = false   # tests only: true, the trench's size alone says that it slides, as before
static var homeForTests: bool = true   # tests only: false, a lent body is given back in the seats' tick alone, as before
static var limitForTests: bool = true   # tests only: false, a flight held up on its way makes it up in one step, as before
static var boundForTests: bool = true   # tests only: false, a flight held up may take any time
static var shutForTests: bool = true   # tests only: false, that bound is read only while the flight still has a run, as before
static var capForTests: bool = true   # tests only: false, the plan as it was: straight on at the body's speed now, as fast as maxTicks ask
static var ownForTests: bool = true   # tests only: false, flight.mostSpeed alone, also for a player who flies faster than that
static var freeForTests: bool = false   # tests only: true, no such limit at all
static var lastForTests: bool = true   # tests only: false, the next step planned before the walls have had their say, and the last one not held to the limit
static var roofForTests: bool = true   # tests only: false, held over a roof it goes no further along it than its step down to the enemy would have, as before
static var closeForTests: bool = true   # tests only: false, with every place beside its body shut by a house it waits for its blow's tick, as before
static var easeForTests: bool = true  # tests only: false, the flight's steps as a lunge's


static func cfg() -> Dictionary:
	return DirHorde._c().get("chase", {})


static func on(S: SimState) -> bool:
	return S.hordeOn and S.jugOn and (bool(cfg().get("enabled", false)) if force < 0 else force == 1) and DirHorde.targetOn() and DirFinish.on(S)


static func _g(f, k: int) -> int:
	return DirHorde._tg(f, k)


static func _s(f, k: int, v: int) -> void:
	DirHorde._ts(f, k, v)


# ------------------------------------------------------------------------------------------------------------------------ the send

## Seat A's blow sends M (its last hit, or the break by B or a held stick), known at the blow; it leaves now, or as the blow's hold ends (left).
static func sent(S: SimState, A, M, how: int, now: bool) -> void:
	if not on(S) or A == null or A.hd == null or A.hd.kind != 0:
		return
	_s(M, P_BY, S.fighters.find(A) + 1 + 8 * how)
	_s(M, P_AT, S.tick + 1 if now else 0)
	_s(M, P_DONE, 0)
	_s(M, P_T0, 0)
	_s(M, P_FOR, 0)
	_s(A, P_SX, int(round(A.heldMx * 1000.0)))
	_s(A, P_SY, int(round(A.heldMy * 1000.0)))
	_s(A, P_SAT, S.tick + 1)
	_s(A, P_FR, 0)


## The hold at the blow is over: M leaves.
static func left(S: SimState, M) -> void:
	if on(S) and _g(M, P_BY) != 0 and _g(M, P_DONE) == 0:
		_s(M, P_AT, S.tick + 1)


## M leaves by a finish's plan, along the ground or to slide close by (yes), or flying. A finish across too high for a slide carries a trench's size too, for where it lands: the size
## alone doesn't say that it slides.
static func along(S: SimState, M, yes: bool) -> void:
	if on(S) and (yes or _g(M, P_LOW) != 0):
		_s(M, P_LOW, 1 if yes else 0)


## The body seat A finished last that can still be flown after, or null: in the air, not flown after yet, and it left no longer than windowTicks ago.
static func mine(S: SimState, A):
	var by: int = S.fighters.find(A) + 1 + 8 * LAST
	var best = null
	for k in range(SimHorde.seats, S.fighters.size()):
		var M = S.fighters[k]
		if M.out or M.hd == null or _g(M, P_BY) != by or _g(M, P_DONE) != 0 or _g(M, P_AT) == 0 or not DirFinish.sent(M) or M.state != "launched" or S.tick - (_g(M, P_AT) - 1) > int(cfg().windowTicks):
			continue
		if best == null or _g(M, P_AT) > _g(best, P_AT):
			best = M
	return best


# ------------------------------------------------------------------------------------------------------------------------ the press

## Where A's left stick points against M: 0 at rest, 1 toward it, -1 elsewhere. Beside it, the way it flies counts and not the way it lies.
static func points(A, M) -> int:
	var L: float = SimDetMath.hypot(A.heldMx, A.heldMy)
	if L <= float(DirHorde._tc().stickPast):
		return 0
	var dx: float = SimWrap.sdx(A.x, M.x)
	var dy: float = M.y - A.y
	if DirBands.dist(A, M) < float(cfg().nearBh) * DirBands.BH:
		dx = M.vx
		dy = M.vy
	var d: float = SimDetMath.hypot(dx, dy)
	return 1 if d > 1.0e-9 and dx * A.heldMx + dy * A.heldMy >= SimDetMath.cos(float(cfg().coneDeg) * SimMathx.PI / 180.0) * d * L else -1


## An enemy who could be hit within nearBh on the stick's side: it comes first, whatever the stick asks.
static func _onYou(S: SimState, A) -> bool:
	var r: float = float(cfg().nearBh) * DirBands.BH
	for k in range(SimHorde.seats, DirHorde._bodyEnd(S)):
		var M = S.fighters[k]
		if not DirHorde._gone(M) and DirBands.dist(A, M) <= r and DirHorde._inCone(A, M, A.heldMx, A.heldMy):
			return true
	return false


## Somebody else this press would hit as things are: the press's own order, or, for one kept from before the blow (kept: the body that blow sent), the step to the next (DirHorde._next).
static func other(S: SimState, A, kept) -> bool:
	if kept == null:
		return DirHorde.wouldPick(S, A) >= 0
	if DirHorde.manual(A):
		return false
	var r: float = float(DirHorde._tc().stringStepBh) * DirBands.BH
	for k in range(SimHorde.seats, DirHorde._bodyEnd(S)):
		var M = S.fighters[k]
		if M != kept and not DirHorde._gone(M) and DirBands.dist(A, M) <= r:
			return true
	return false


## A finished body that slides: sent to (from the blow on, still flying to where it touches), or it has touched the ground since and is low over it. One that bounced up high again isn't.
static func slides(S: SimState, M) -> bool:
	return (WorldContact.trenchShare(M) > 0.0 and (_g(M, P_LOW) != 0 or sizeForTests)) or (M.jContacts > 0 and DirFinish.height(S, M) < float(DirFinish.cfg().line.low.underBh) * DirBands.BH)


## A press of X, Y or B (w) by seat A: true when it flies after the body its last hit sent.
static func takes(S: SimState, A, w: int, kept = null) -> bool:
	if not on(S):
		return false
	var M = mine(S, A)
	if M == null or (kept != null and kept != M) or DirBands.dist(A, M) > DirHorde.lungeReach(S):
		return false
	if askForTests:
		var p: int = points(A, M)
		if p < 0:
			return false
		var fresh: bool = p == 1 and _g(A, P_SAT) != 0 and (_g(A, P_FR) == 1 or _turned(A))
		if other(S, A, kept):
			if p != 1 or not (fresh or bool(cfg().heldInCrowd)) or _onYou(S, A):
				return false
		elif not fresh and (p == 1 and not bool(cfg().heldAlone) or slides(S, M) and slideForTests):
			return false
	var n: int = ticks(S, A, M)
	if n <= 0:
		return false   # it can't be met in time: an ordinary press, never a flight to nothing
	var s: int = S.fighters.find(A)
	_s(A, DirHorde.T_BLOW, S.fighters.find(M) + 1)
	_s(A, DirHorde.T_MID, 0)
	_s(A, DirHorde.T_KDIR, 0)   # (the left stick's, as it stands when the blow lands: lands)
	var lvl: int = _g(A, DirHorde.T_CL) - 1 if DirHorde.chargeOn() and DirHorde._releasing else -1   # a charged B let go: its level flies with it
	if lvl < 0 and _g(A, DirHorde.T_CL) != 0:
		_s(A, DirHorde.T_CL, 0)
	A.hd.w = w
	A.hd.t = 0
	A.hd.at = S.tick + n
	DirQuickTap.thrown(S, A, M, w, lvl, DirHorde._heldFor if DirHorde._releasing else 0, 0)   # quickTap: it keeps its ticks, and the next quick B counts from it
	DirFinish.press(S, A, M, w, lvl)
	DirHorde.notePiece(S, A, M, DirFinish.pool(A, w))
	_s(M, P_DONE, 1)
	_s(M, P_T0, _g(M, DirFinish.F_AT))
	SimFx.cue(S, A, "horde_blow", "start", String(M.keys))
	S.out.fx[S.out.fx.size() - 1].cause = DirFinish.pressWay(S, A)
	begin(S, A, M, LAST)
	return true


# ----------------------------------------------------------------------------------------------------------------------- the flight

## The ticks from now to the blow: the fewest, from minTicks to maxTicks, whose fastest step stays under flight.speed, or under twice the body's own speed when that is more; and never
## sooner than catchTicks after the body left (people need 18 to 24 ticks to see something and press). No step is ever over the most (most): where maxTicks are too few for that, the fewest after
## them that do, while the body is still in the air. 0: it can't be met like that within heldTicks, or before the house it's sent into, so the press is an ordinary one from the start.
static func ticks(S: SimState, A, M) -> int:
	var c: Dictionary = cfg().flight
	var lo: int = int(c.minTicks)
	if waitForTests:
		lo = maxi(lo, int(cfg().catchTicks) - (S.tick - (_g(M, P_AT) - 1)))
	var hi: int = maxi(lo, int(c.maxTicks))
	var last: int = maxi(hi, int(c.heldTicks))
	var w: Array = _ahead(S, A, M, last)
	var top: float = _top(S, A, M)
	for n in range(lo, hi):
		if capForTests and n > int(w[2]):
			return 0
		if _peak(w[0], n) <= top:
			return n
	if not capForTests:
		return hi
	for n in range(hi, last + 1):
		if n > int(w[2]) or (n > hi and n > int(w[1])):
			return 0
		if _peak(w[0], n) <= most(S, A):
			return n
	return 0


## The longest step a flight after M is planned with, while its ticks are enough: never over the most.
static func _top(S: SimState, A, M) -> float:
	var v: float = maxf(float(cfg().flight.speed), 2.0 * SimDetMath.hypot(M.vx, M.vy)) * SimConst.DT
	return minf(v, most(S, A)) if capForTests else v


## The most any step of a flight by A may be: flight.mostSpeed, or A's own flat out where that's more (the highest form). Nobody named: flight.mostSpeed.
static func most(S: SimState = null, A = null) -> float:
	if freeForTests:
		return INF
	var v: float = float(cfg().flight.mostSpeed)
	if S != null and S.powerOn and ownForTests:
		v = maxf(v, SimPower.flatFor(S, A))
	return v * SimConst.DT


## Where M will be on each of the next n ticks, as SimFighter flies a launched body, from A's place now: [x and y by turns, the tick it first touches the ground or the water, the tick it reaches
## the house it's sent into (both past n: not by then)]. From the ground on it goes along it. Reads only.
static func _ahead(S: SimState, A, M, n: int) -> Array:
	var at := PackedFloat64Array()
	var vx: float = M.vx
	var vy: float = M.vy
	var x: float = SimWrap.sdx(A.x, M.x)
	var y: float = M.y
	var touch: int = n + 1
	var wall: int = n + 1
	var on_: bool = false
	for k in range(n + 1):
		at.append(x)
		at.append(y - A.y)
		if not capForTests:
			x += vx * SimConst.DT
			y += vy * SimConst.DT
			continue
		vy = 0.0 if on_ else vy - 1000.0 * SimConst.DT
		vx *= SimDetMath.pow(0.55, SimConst.DT)
		x += vx * SimConst.DT
		y += vy * SimConst.DT
		var px: float = SimWrap.wrap(A.x + x)
		var g: float = maxf(WorldTerrain.groundY(S, px, M.z), WorldWater.surfaceAt(S, px))
		if y <= g or on_:
			y = g
			on_ = true
			touch = mini(touch, k + 1)
		if M.aimB >= 0 and wall > n and absf(SimWrap.sdx(M.aimX0, px)) >= M.aimD:
			wall = k + 1
	return [at, touch, wall]


## The longest step of a flight of n ticks to a body whose places are `at` (_ahead).
static func _peak(at: PackedFloat64Array, n: int) -> float:
	var long_: float = 0.0
	var px: float = 0.0
	var py: float = 0.0
	for k in range(n):
		var u: float = _ease(float(k + 1) / float(n))
		var i: int = 2 * k   # (a seat steps before the pack: its step goes by where the body stood)
		var x: float = u * at[i]
		var y: float = u * at[i + 1]
		long_ = maxf(long_, SimDetMath.hypot(x - px, y - py))
		px = x
		py = y
	return long_


## A blow thrown the ordinary way at body M (DirHorde._throwAt): the ticks to its landing when it's a chase, one sent by this seat's own break and still flying; 0, it's any blow.
static func breakTicks(S: SimState, A, M) -> int:
	if _g(A, P_ON) != 0:
		off(S, A, "hit")
	if not on(S) or not waitForTests or A.hd.kind != 0 or not DirHorde.broken(M) or M.state != "launched" or _g(M, P_BY) != S.fighters.find(A) + 1 + 8 * BREAK or S.tick - (_g(M, P_AT) - 1) > int(cfg().windowTicks):
		return 0
	return ticks(S, A, M)


## The flight begins: a run to beside M that follows it, on the side A is on, its blow's tick set (A.hd.at).
static func begin(S: SimState, A, M, how: int) -> void:
	if _g(A, P_ON) != 0:
		off(S, A, "hit")
	var r := SimState.Rush.new()
	r.tgt = M
	r.off = DirHorde._beside(S, A, M, SimDamage.jor(SimMathx.jsign(SimWrap.sdx(M.x, A.x)), -A.face))
	_s(A, P_ON, how)
	_s(A, P_K, S.tick + 1)
	_s(M, P_FOR, S.fighters.find(A) + 1)
	var n: int = maxi(1, A.hd.at - S.tick)
	var long_: float = maxf(_top(S, A, M), _peak(_ahead(S, A, M, n)[0], n))
	_s(A, P_TOP, int(floor(1000.0 * (minf(long_, most(S, A)) if capForTests else long_))))
	_stood(A)
	A.rush = r
	A.vx = 0.0
	A.vy = 0.0
	r.end = eased(S, A)
	if bool(cfg().owed):
		_s(A, P_OWE, S.tick + 1)
	SimFx.cue(S, A, "horde_chase", "start", "last" if how == LAST else "break")
	var e = S.out.fx[S.out.fx.size() - 1]
	e.target = S.fighters.find(M)
	e.n = A.hd.at - S.tick   # the ticks to its blow
	e.amount = DirBands.dist(A, M) / DirBands.BH


static func flying(A) -> bool:
	return A.hd != null and A.hd.kind == 0 and A.hd.at != 0 and _g(A, P_ON) != 0


## When the run should end for its next step to be the eased one. The chaser is 3u^2 - 2u^3 of the way from where the flight began to the body as it is now: at rest at first, and at the body's
## own speed at the last. A run moves after the clock, dt / (end - T) of what's left. No step is longer than the flight's own limit: what a house or a bank held up is flown, slowing toward the
## body, never made up at once (needs puts the blow off where the ticks left are too few for it).
static func eased(S: SimState, A) -> float:
	var left_: int = A.hd.at - S.tick
	if not easeForTests or (left_ <= 1 and not limitForTests):
		return DirHorde._rushEnd(S, A.hd.at)
	var w: PackedFloat64Array = _way(S, A)
	var share: float = _share(S, A, w, left_)
	if limitForTests and share * w[0] > limit(A):
		share = minf(limit(A) / w[0], 2.0 / float(left_ + 1))
	return DirHorde._rushEnd(S, A.hd.at) if share >= 1.0 else S.T + SimConst.DT * (1.0 + 1.0 / share)


## The ticks A's flight still needs: those it has, while its next step is inside its limit or it can slow down in time; else the fewest that do either.
static func needs(S: SimState, A) -> int:
	var left_: int = maxi(1, A.hd.at - S.tick)
	if not limitForTests or not easeForTests:
		return left_
	var w: PackedFloat64Array = _way(S, A)
	var top: float = limit(A)
	if _share(S, A, w, left_) * w[0] <= top:
		return left_
	var slow: int = int(ceil(2.0 * w[0] / top)) - 1   # from top to rest beside it in even parts
	for n in range(left_ + 1, slow):
		if _share(S, A, w, n) * w[0] <= top:
			return n
	return maxi(left_, slow)


## Held up for so long (flight.heldTicks in all) that it ends here, short of its body: a miss, and the stick steers again on this tick.
static func spent(S: SimState, A) -> bool:
	return boundForTests and S.tick < A.hd.at and flown(S, A) >= int(cfg().flight.heldTicks)


## The part of the way left the next step takes with n ticks to go, by the flight's own clock.
static func _share(S: SimState, A, w: PackedFloat64Array, n: int) -> float:
	if n <= 1 or w[0] <= 1.0e-6:
		return 1.0
	var k: int = flown(S, A)   # (by the clock, so asking twice in a tick changes nothing)
	return clampf(1.0 - (1.0 - _ease(float(k + 1) / float(k + n))) * w[1] / w[0], 1.0e-3, 1.0)


## A's way to the place beside its body: what's left of it (a seat steps before the pack, so the next step goes by this very place), and the whole of it from where the flight began.
static func _way(S: SimState, A) -> PackedFloat64Array:
	var r = A.rush
	var tx: float = SimWrap.wrap(r.tgt.x + r.off)
	var ty: float = DirHorde._endY(S, A, r.tgt, r.off)
	var dx: float = SimWrap.sdx(A.x, tx)
	var still: float = SimDetMath.hypot(dx, ty - A.y)
	return PackedFloat64Array([still, SimDetMath.hypot(SimWrap.sdx(r.x0, tx), ty - r.y0) if r.dur > 0.0 else still])   # (the core keeps where a run began, from its first step)


## The longest step A's flight may make: what it was planned with as it began.
static func limit(A) -> float:
	return absf(float(_g(A, P_TOP))) / 1000.0


static func _stood(A) -> void:
	_s(A, P_PX, int(round(A.x * 1000.0)))
	_s(A, P_PY, int(round(A.y * 1000.0)))


## Before a flight's next step is planned and before its blow is read (DirHorde.tick): the chaser is put where the walls will have it at the end of this tick, and no further from where it stood than
## its limit. Its own step takes it down from over a roof, and the walls lift it back; planned from the low place in between, the last step was the whole way down at once (29 December: 263 units).
static func stands(S: SimState, A) -> void:
	if shutForTests and on(S) and flying(A) and A.rush == null and spent(S, A):
		A.hd.at = S.tick   # its run was taken away on the way (a house shuts the place beside its body off, or the body left the fight), so nothing paced it any more: over at heldTicks all the same
	if not lastForTests or not limitForTests or not on(S) or not flying(A):
		return
	if A.rush != null and A.rush.tgt != null and S.wallsOn and not S.depthOn:
		var y: float = A.y
		var went: float = SimDetMath.hypot(SimWrap.sdx(float(_g(A, P_PX)) / 1000.0, A.x), y - float(_g(A, P_PY)) / 1000.0)
		DirWalls._over(S, A)
		if roofForTests and A.y > y:
			_along(S, A, went)
	_kept(S, A)


## A roof has held it up: the part of its step that was to take it down goes on along the roof, toward its place beside the enemy and never past it, so its step stays as long as it was planned. Without
## it a place close by the far wall was never reached: each step took a share of the little way left across, the blow was put off tick by tick, and it stood over the roof until its time was up.
static func _along(S: SimState, A, went: float) -> void:
	var left_: float = SimWrap.sdx(A.x, SimWrap.wrap(A.rush.tgt.x + A.rush.off))
	var up: float = A.y - float(_g(A, P_PY)) / 1000.0
	var more: float = sqrt(maxf(0.0, went * went - up * up)) - absf(SimWrap.sdx(float(_g(A, P_PX)) / 1000.0, A.x))
	if more <= 0.0:
		return
	A.x = SimWrap.wrap(A.x + clampf(left_, -more, more))
	DirWalls._over(S, A)   # (the height the way asks for there)


## Last in the tick, after the walls and the ground have had their say: a flight they lifted or put aside further than its limit goes only that far, on the tick it ends too. On along its way where
## that's free; else across first, on its way down past a corner; else straight up, at the foot of a wall.
static func keep(S: SimState) -> void:
	if not S.hordeOn or not on(S):
		return
	for k in range(SimHorde.seats):
		var A = S.fighters[k]
		if A.out or _g(A, P_TOP) <= 0 or (not lastForTests and (not flying(A) or A.rush == null)):
			continue
		if limitForTests:
			_kept(S, A)
			if lastForTests and flying(A) and A.rush != null and A.rush.tgt != null and A.hd.at > S.tick:
				A.rush.end = eased(S, A)   # its next step planned again from here: the walls and the limit had their last say after the plan, so it was off by a hair (0.6 units over the limit)
		_stood(A)
		if not flying(A):
			_s(A, P_TOP, -_g(A, P_TOP))   # (over, and kept this once: the limit can still be read)


static func _kept(S: SimState, A) -> void:
	var ox: float = float(_g(A, P_PX)) / 1000.0
	var oy: float = float(_g(A, P_PY)) / 1000.0
	var dx: float = SimWrap.sdx(ox, A.x)
	var dy: float = A.y - oy
	var d: float = SimDetMath.hypot(dx, dy)
	var top: float = limit(A)
	if d <= top + 0.01:
		return
	for part in [1.0, 0.75, 0.5, 0.25]:
		for down in [dy * top / d, maxf(0.0, dy) * top / d]:
			var x: float = SimWrap.wrap(ox + dx * top / d * part)
			var y: float = maxf(oy + down * part, SimFighter.floorFor(S, A, x, A.z))
			if SimDetMath.hypot(dx * top / d * part, y - oy) <= top + 0.01 and DirWalls.openAt(S, x, y, A.z):
				A.x = x
				A.y = y
				return
	A.x = SimWrap.wrap(ox)
	A.y = oy + clampf(dy, 0.0, top)


## The body it flies at is gone (down, or its place another's): the blow is spent now.
static func lost(S: SimState, A) -> bool:
	if not flying(A):
		return false
	var M = DirHorde._blowBody(S, A)
	return M.out or _g(M, P_FOR) != S.fighters.find(A) + 1 or (_g(A, P_ON) == BREAK and DirHorde._gone(M))


## The ticks of A's flight so far.
static func flown(S: SimState, A) -> int:
	return maxi(0, S.tick - (_g(A, P_K) - 1))


static func _ease(u: float) -> float:
	return u * u * (3.0 - 2.0 * u)


## A broken body somebody is flying after waits for the blow: no window of its own closes on the way (DirHorde._jugTick).
static func waits(S: SimState, M) -> bool:
	var s: int = _g(M, P_FOR) - 1
	if s < 0:
		return false
	var A = S.fighters[s]
	if A.out or not flying(A) or DirHorde._blowBody(S, A) != M:
		_s(M, P_FOR, 0)
		return false
	return true


# ------------------------------------------------------------------------------------------------------------------------ the blow

## The speed the body has as the blow meets it, for the chaser to ride on (after); empty: it's no chase.
static func meets(A, M) -> PackedFloat64Array:
	return PackedFloat64Array([M.vx, M.vy]) if _g(A, P_ON) != 0 and M != null else PackedFloat64Array()


## The blow of a chase after a last hit lands (tol: how near is near enough). False: it isn't one, or the body is gone, and the blow is judged as any.
static func lands(S: SimState, A, M, w: int, lvl: int, tol: float) -> bool:
	if _g(A, P_ON) != LAST or M == null or M.out or _g(M, P_FOR) != S.fighters.find(A) + 1 or not DirFinish.sent(M) or M.state != "launched" or DirBands.dist(A, M) > tol:
		return false
	A.face = SimDamage.jor(SimMathx.jsign(SimWrap.sdx(A.x, M.x)), A.face)
	SimDamage.hit(S, null, A, M, float(DirBrawl.cfg().light.damage) * DirHorde._blowWorth(w, lvl), {"kind": DirHorde.WEIGHT[w], "weight": DirHorde.WEIGHT[w], "region": "core"})
	DirHorde._landCue(S, A, M, w, lvl, false)
	DirFinish.press(S, A, M, w, lvl)   # where it goes: the stick as it's held now, never as it was when it asked for the chase
	var v: int = _g(A, DirFinish.F_PLAN)
	_s(A, DirFinish.F_PLAN, 0)
	var way: int = v & 7
	if way == 0 or way == DirFinish.SPIKE:
		way = DirFinish.DOWN_AWAY   # (straight down is a slam, and a slam counts the body once more: down and away instead)
	var r: int = DirFinish.row(w, 0, lvl)
	S.out.fx[S.out.fx.size() - 1].n = DirFinish.holdFor(r)
	_catch(S, A, M)
	DirFinish.go(S, A, M, way, (v & 8) != 0, _g(A, DirFinish.F_B), r, AGAIN, DirFinish.holdFor(r), v >> 4, _g(A, DirFinish.F_TILT))
	return true


const AGAIN: String = "chase"   # what a finish's cue says of such a blow: nothing is paid and nobody's target moves


## A seat's blow lands on a broken body: from now on it goes by this blow, no longer by the break (no wait at the next). A chase's: a finish's way is settled again by the stick as it's held
## now, and the juggle's clock stood still for the flight.
static func breakLands(S: SimState, A, M, w: int, lvl: int) -> void:
	if _g(M, P_BY) != 0:
		_s(M, P_BY, 0)
	if _g(A, P_ON) != BREAK:
		return
	if _g(A, DirFinish.F_PLAN) != 0 and _g(A, DirHorde.T_KDIR) == 0:
		DirFinish.press(S, A, M, w, lvl)
	if _g(M, DirHorde.T_J0) != 0:
		_s(M, DirHorde.T_J0, mini(S.tick + 1, _g(M, DirHorde.T_J0) + flown(S, A)))
	_catch(S, A, M)


static func _catch(S: SimState, A, M) -> void:
	SimFx.cue(S, A, "horde_chase", "catch", "last" if _g(A, P_ON) == LAST else "break")
	var e = S.out.fx[S.out.fx.size() - 1]
	e.target = S.fighters.find(M)
	e.n = S.tick - (_g(M, P_AT) - 1)   # the ticks since it left
	e.amount = float(flown(S, A))


## The chase's blow is over. Met: the chaser rides on with part of the body's speed. Not met: it goes on at its own. The stick takes over from there.
static func after(S: SimState, A, M, v: PackedFloat64Array, met: bool) -> void:
	if v.is_empty():
		return
	var how: int = _g(A, P_ON)
	var long_: bool = flown(S, A) >= int(cfg().flight.heldTicks)
	_s(A, P_ON, 0)
	var mine_: bool = M != null and not M.out and _g(M, P_FOR) == S.fighters.find(A) + 1
	if mine_:
		_s(M, P_FOR, 0)
	if not met and mine_ and how == BREAK and DirHorde._gone(M):
		_end(S, A, "off", "partner")   # (it waits for this blow, so only the partner's can have finished it)
	elif not met:
		_end(S, A, "miss", "long" if long_ else ("reach" if mine_ and M.state == "launched" else "late"))
	if DirFinish.holding(A) or A.state != "free":
		return
	if not met and lastForTests:   # a miss: on at the speed of its own last step
		A.vx = SimWrap.sdx(float(_g(A, P_PX)) / 1000.0, A.x) / SimConst.DT
		A.vy = (A.y - float(_g(A, P_PY)) / 1000.0) / SimConst.DT
	else:
		A.vx = v[0] * float(cfg().flight.ride)
		A.vy = v[1] * float(cfg().flight.ride)


## Every chase that starts ends in one line of its cue: catch, miss (late: the body is down; reach: the blow didn't get to it; long: held up for flight.heldTicks) or off (dodge, guard, hit, partner).
static func _end(S: SimState, A, text: String, why: String) -> void:
	SimFx.cue(S, A, "horde_chase", text, why)
	S.out.fx[S.out.fx.size() - 1].target = _g(A, DirHorde.T_BLOW) - 1


## A's chase is called off before its blow.
static func off(S: SimState, A, why: String) -> void:
	if _g(A, P_ON) == 0:
		return
	_s(A, P_ON, 0)
	_end(S, A, "off", why)


## At the start of a live tick: a chase whose blow is gone was ended by a blow that landed on the chaser (a dodge and a guard say so themselves).
static func ends(S: SimState) -> void:
	if not on(S):
		return
	for s in range(SimHorde.seats):
		var A = S.fighters[s]
		if A.hd != null and A.hd.at == 0 and _g(A, P_ON) != 0:
			off(S, A, "hit")


## The tick a finished body's time counts from: a chase never starts it again.
static func since(M, at: int) -> int:
	return _g(M, P_T0) if _g(M, P_DONE) == 1 and _g(M, P_T0) != 0 else at


# ------------------------------------------------------------------------------------------------------- the stick since, and what's owed

## Once a live tick for a seat (DirHorde.tick).
static func seatTick(S: SimState, A) -> void:
	if not on(S):
		return
	var t0: int = _g(A, P_SAT)
	if t0 != 0:
		if S.tick - (t0 - 1) > int(cfg().windowTicks) + 30:
			_s(A, P_SAT, 0)
		elif _g(A, P_FR) == 0 and _turned(A):
			_s(A, P_FR, 1)
	if _g(A, P_OWE) != 0:
		_owed(S, A)
	_back(S, A)


static func _turned(A) -> bool:
	var past: float = float(DirHorde._tc().stickPast)
	var L: float = SimDetMath.hypot(A.heldMx, A.heldMy)
	var x0: float = float(_g(A, P_SX)) / 1000.0
	var y0: float = float(_g(A, P_SY)) / 1000.0
	var L0: float = SimDetMath.hypot(x0, y0)
	if L <= past or L0 <= past:
		return true
	return x0 * A.heldMx + y0 * A.heldMy < SimDetMath.cos(float(cfg().turnDeg) * SimMathx.PI / 180.0) * L * L0


## Section 1: an enemy whose turn comes (a lane of the chaser's is free, and it's ready) while the chaser is out of its reach takes the partner for one swing, if the partner is in reach;
## else, once the flight is over with nobody of the pack in reach there, the nearest one flies after the chaser. One for each chase. A swing already begun stays where it was.
static func _owed(S: SimState, A) -> void:
	var s: int = S.fighters.find(A)
	var seen: float = float(DirHorde._c().play.seenBh) * DirBands.BH
	var over: bool = not flying(A) and not DirFinish.holding(A)
	if A.out or A.hd.phase != 2 or S.tick - (_g(A, P_OWE) - 1) > int(cfg().owedTicks):
		_s(A, P_OWE, 0)
		return
	var give = null    # whom the partner gets
	var who: int = -1
	var gd: float = seen
	var near = null    # who would fly after
	var nd: float = INF
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		var f = S.fighters[k]
		if f.out or f.hd.kind == 0 or (f.hd.phase != 2 and f.hd.phase != 3) or S.horde.mark[k] != s:
			continue
		var d: float = DirBands.dist(f, A)
		if d <= seen:
			if over:
				_s(A, P_OWE, 0)   # somebody is in reach of the chaser: the ordinary clock has it
				return
			continue
		if f.hd.phase != 2 or S.tick < f.hd.ready or DirSwarmFour.leaving(f):
			continue
		if d < nd:
			nd = d
			near = f
		for q in range(SimHorde.seats):
			var P = S.fighters[q]
			if q != s and not P.out and P.hd.phase == 2 and DirBands.dist(f, P) <= gd and DirSwarmFour.room(S, q):
				gd = DirBands.dist(f, P)
				give = f
				who = q
	var ln: int = DirHorde._lane(S, A)
	if ln < 0:
		return
	if give != null:
		S.horde.mark[S.fighters.find(give)] = who
		S.horde.lane[s * SimHorde.places + ln] = S.tick + DirHorde.gapTicks(S)   # the chaser's own turn, spent on the partner
		_s(give, P_X, s + 1)
		_s(A, P_OWE, 0)
		_say(S, give, "partner", who)
	elif over and near != null:
		near.hd.phase = 1
		DirHorde._enter(S, near, A)
		_s(A, P_OWE, 0)
		_say(S, near, "follows", s)


## The one swing at the partner begins (DirHorde's wind-up) ...
static func swings(f) -> void:
	if _g(f, P_X) in range(1, 8):
		_s(f, P_X, _g(f, P_X) + 8)


## ... and once it's over that body is the chaser's again (one who is down gets nobody back). Asked before the body's own play as well (DirHorde.aiInput): there it may begin its next swing
## on the tick its opening ends, before the seats' tick comes round.
static func home(S: SimState, f) -> void:
	var v: int = _g(f, P_X)
	if v < 9 or f.hd.phase != 2 or not homeForTests:
		return
	_home(S, f, v - 9)


static func _home(S: SimState, f, s: int) -> void:
	_s(f, P_X, 0)
	if S.fighters[s].hd.phase == 2 and not S.fighters[s].out and DirSwarmFour.room(S, s):
		S.horde.mark[S.fighters.find(f)] = s


static func _back(S: SimState, A) -> void:
	var s: int = S.fighters.find(A)
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		var f = S.fighters[k]
		if not f.out and f.hd.phase == 2 and _g(f, P_X) == s + 9:
			_home(S, f, s)


static func _say(S: SimState, f, what: String, seat: int) -> void:
	SimFx.cue(S, f, "horde_chase", "owed", what)
	S.out.fx[S.out.fx.size() - 1].target = seat
