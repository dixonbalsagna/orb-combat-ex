class_name DirThrowerChase
extends RefCounted
## The computer thrower that chases (docs/design/the-skid.md step 2). A match whose setup says "thrower": {"chase": true} is the second round (X tapped after each throw), and the player has the skid's take-off as
## well, at its price in stamina:
##  - While they're sent the left stick is theirs too, so letting go of LT with it pushed up takes off.
##  - When they take off the thrower's chase ends there (DirHands.leaves). It flies after them flat out, and once hands may touch them again it presses X, every pressEvery ticks, as soon as they're within reachBh.
##  - One X that touches them, guarded or not, ends it; one that misses doesn't. After forTicks it gives up, and goes back to the clear line.
##  - All that time the player flies, guards and dodges. Then they're set down for the next throw, as after any.
## Numbers: data/director/thrower.json `chase`. State: three director integers on the thrower, sized only in a match set up for it.

const BH := 75.0
const C_ON: int = 102    # (DirHorde's T_ block, past DirBlast's) 1: this thrower chases
const C_AT: int = 103    # the tick it began to follow a take-off, plus 1; 0 none
const C_HP: int = 104    # ... and the health they had then, in tenths


static func _g(f, k: int) -> int:
	return DirHorde._tg(f, k)


static func _s(f, k: int, v: int) -> void:
	DirHorde._ts(f, k, v)


static func on(A) -> bool:
	return _g(A, C_ON) == 1


static func setup(A) -> void:
	_s(A, C_HP, 0)   # (the last slot: the block is sized once)
	_s(A, C_ON, 1)


## Has the player just taken off, or is the thrower still after them for it? `gone`: it has let go of its throw, and hasn't begun the next one.
static func away(A, V, gone: bool) -> bool:
	return on(A) and gone and (_g(A, C_AT) != 0 or (V.state == "free" and V.skd != null and V.skd.flyT > 0))


## The thrower's presses while it follows; false once it's over, or there's nobody to follow.
static func follow(S: SimState, A, V, i: SimIntent) -> bool:
	if not away(A, V, true):
		return false
	var c: Dictionary = DirThrower.data().chase
	if _g(A, C_AT) == 0:
		_s(A, C_AT, S.tick + 1)
		_s(A, C_HP, int(V.hp * 10.0))
	var since: int = S.tick + 1 - _g(A, C_AT)
	if since >= int(c.forTicks) or int(V.hp * 10.0) < _g(A, C_HP) or V.state == "launched":
		_s(A, C_AT, 0)
		return false
	if DirBrawl.exOf(S) != null:
		return true   # (its X is on its way: it plays out)
	var dx: float = SimWrap.sdx(A.x, V.x)
	var dy: float = V.y - A.y
	var d: float = maxf(1.0, SimDetMath.hypot(dx, dy))
	i.mx = dx / d
	i.my = dy / d
	i.sprint = true
	i.dash = true
	i.light = since % int(c.pressEvery) == 0 and d <= float(c.reachBh) * BH and not safe(S, V) and not DirBands.pending(A)
	return true


## The ticks after a take-off in which nothing lands: Simulation's count from the tick they left, on whether or not DirHands is.
static func safe(S: SimState, V) -> bool:
	return V.skd != null and V.skd.upTick >= 0 and S.tick - V.skd.upTick < SimSkid.graceTicks


## Stamina goes back to full for a throw, as wounds and energy do.
static func fresh(S: SimState, f) -> void:
	var m = SimFlee.meterOf(f) if S.staminaOn else null
	if m != null:
		m.wind = SimFlee.windMax
		m.winded = false
		m.restWait = 0
