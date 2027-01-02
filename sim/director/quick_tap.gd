class_name DirQuickTap
extends RefCounted
## A tapped B in Pile-On lands as it's let go (Game Design, docs/design/what-a-charge-buys.md, "A tapped B lands as you let go"; docs/combat/pending/quick-tap). Off on main: data/fight/horde.json
## quickTap.enabled. It needs the crowd's charges (charge.enabled), which is what makes a B thrown at its let-go.
## It lands pressTicks after the press, or releaseTicks after the let-go if that's later; a lunge's flight comes on top. Two quick ones, taps or first flashes, land apartTicks apart at least: one
## let go too early is kept and comes when it may, and nothing else waits for it: X, Y, a longer charge, a grab. A dodge or a press of guard calls it off, so does keepTicks with no chance to
## come, a newer B let go takes its place, and it goes when its player goes down. A blow at an enemy already broken open keeps the times it has (finish.landing, the chase) and never waits; the next B counts from it all the same.
## The strike is picked at the press, so its raise can start there (cue horde_b_piece, for Animation), from the fighter's own list and never one of the last two thrown. No draw from S.rng.

const POOL: String = "brawl.heavy.advance"
const T_LAST: int = 234   # on a seat: the tick its last quick B landed, plus 1; 0 none. Past every other slot (232 and 233 are DirChargeAround's), written only with the switch on
const T_KEPT: int = 235   # ... a quick B kept until it may come: twice the tick it was let go on, and its flash (0 or 1), plus 1; 0 none
const T_HAND: int = 236   # ... 1 while the blow in hand is a quick B
const T_UP: int = 237     # ... the strike raised at the press: its place in the fighter's list, plus 1; 0 none
const T_P0: int = 238     # ... the last strike thrown by a tap, the same way
const T_P1: int = 239     # ... and the one before it

static var _force: int = -1   # tools: -1 the data's switch, 0 off, 1 on


static func setForce(v: int) -> void:
	_force = v


static func _c() -> Dictionary:
	return DirHorde._c().get("quickTap", {})


static func on() -> bool:
	return (bool(_c().get("enabled", false)) if _force < 0 else _force == 1) and DirHorde.chargeOn()


static func _list(A) -> Array:
	var l = DirRecipe.rec().get("pools", {}).get(DirRecipe.poolKey(A), {}).get(POOL)
	return l if l is Array else []


## B is pressed (DirHorde._chargeStart), or a B kept behind another blow is due: its strike is picked and said.
static func pressed(S: SimState, A) -> void:
	if not on():
		return
	var l: Array = _list(A)
	var n: int = l.size()
	if n == 0:
		return
	var s: int = S.fighters.find(A)
	var at: int = int(SimRng.keyed(int(S.game.seed), "horde.tap", S.tick * 4 + s) * float(n)) % n
	var pick: int = at
	for q in range(n):
		var c: int = (at + q) % n + 1
		if c != DirHorde._tg(A, T_P0) and c != DirHorde._tg(A, T_P1):
			pick = c - 1
			break
	DirHorde._ts(A, T_UP, pick + 1)
	SimFx.cue(S, A, "horde_b_piece", String(l[pick].id), "")


## A tap, or a first flash, of B (w its weight, lvl its flash, -1 and 0 none): never the right stick's.
static func _quick(w: int, lvl: int) -> bool:
	return w >= 3 and lvl <= 1 and not DirStick.asking


## The ticks from now to a quick B's landing in reach, `held` ticks after its press.
static func _lead(lvl: int, held: int) -> int:
	return maxi(int(_c().pressTicks) - held, int(_c().releaseTicks)) if lvl < 1 else int(_c().releaseTicks)


## The first tick from now on which a quick B may land.
static func _free(S: SimState, A) -> int:
	var t: int = DirHorde._tg(A, T_LAST)
	return t - 1 + int(_c().apartTicks) if t != 0 else S.tick


## A blow is about to be thrown at body M (DirHorde._throwAt, before anything of it is set). True when it's a quick B too soon after the last one: it's kept, and comes at its time (tick). One at a
## body already broken open never waits. Whoever it was for, it goes at the one a press would choose when it comes.
static func keeps(S: SimState, A, M, w: int, lvl: int, held: int) -> bool:
	if not on() or not _quick(w, lvl) or DirHorde.broken(M) or S.tick + _lead(lvl, held) >= _free(S, A):
		return false
	if not DirHorde._releasing:
		pressed(S, A)   # (pressed during another blow, which has just landed: its raise starts now)
	DirHorde._ts(A, T_KEPT, 2 * S.tick + maxi(0, lvl) + 1)
	return true


## A blow of weight w and flash lvl is thrown at body M (DirHorde._throwAt, its ticks set; DirPileChase.takes): a quick B's are set here, except at a body already broken open, where it keeps those it has.
## fl: a lunge's flight.
static func thrown(S: SimState, A, M, w: int, lvl: int, held: int, fl: int) -> void:
	if not on():
		return
	var quick: bool = _quick(w, lvl)
	if quick or DirHorde._tg(A, T_HAND) != 0:
		DirHorde._ts(A, T_HAND, 1 if quick else 0)
	if w < 3 or DirStick.asking:
		return
	if DirHorde._tg(A, T_KEPT) != 0:
		DirHorde._ts(A, T_KEPT, 0)   # the newest B is the one that comes
	if quick and lvl < 1:
		if not DirHorde._releasing or DirHorde._tg(A, T_UP) == 0:
			pressed(S, A)   # (as in keeps)
		DirHorde._ts(A, T_P1, DirHorde._tg(A, T_P0))
		DirHorde._ts(A, T_P0, DirHorde._tg(A, T_UP))
	if DirHorde._tg(A, T_UP) != 0:
		DirHorde._ts(A, T_UP, 0)   # (a hold that became a charge: what was raised at its press isn't used up)
	if not quick or DirHorde.broken(M) or M.hd.phase == 6:
		return
	var due: int = S.tick + _lead(lvl, held)
	if fl > 0:
		A.hd.t = due   # (the wind-up's end: DirHorde._fly)
	A.hd.at = due + fl


## The blow in hand lands or misses (DirHorde._land).
static func landed(S: SimState, A) -> void:
	if on() and DirHorde._tg(A, T_HAND) != 0:
		DirHorde._ts(A, T_HAND, 0)
		DirHorde._ts(A, T_LAST, S.tick + 1)


## One is kept.
static func kept(A) -> bool:
	return on() and DirHorde._tg(A, T_KEPT) != 0


## A newer B is let go (DirHorde._chargeRelease): the one kept makes way for it, unsaid, as a press kept behind a blow does (the raise is the newer one's since its press).
static func newer(A) -> void:
	if kept(A):
		DirHorde._ts(A, T_KEPT, 0)


## Once a live tick for a seat that is up: a kept one is thrown in time to land on its first free tick, at whoever a press would choose now. One that can't be for keepTicks is dropped, and said.
static func tick(S: SimState, A) -> void:
	if not on() or DirHorde._tg(A, T_KEPT) == 0:
		return
	if (A.input != null and (A.input.dodge or A.input.guardPress)) or S.tick - ((DirHorde._tg(A, T_KEPT) - 1) >> 1) > int(_c().keepTicks):
		DirHorde._ts(A, T_KEPT, 0)
		SimFx.cue(S, A, "horde_blow", "off", "")
		return
	if A.hd.at != 0 or A.state != "free" or A.stunTicks > 0 or DirFinish.holding(A) or DirHorde._tg(A, DirHorde.T_CH) != 0 or DirHorde._tg(A, DirHorde.H_N) != 0 \
			or DirOpenHand.reaching(A) or DirOpenHand.holding(A) or DirOpenHand.opened(A) or S.tick + int(_c().releaseTicks) < _free(S, A):
		return
	_go(S, A)


## A blow of weight w kept behind the one that has just landed is due, and so is a kept B, pressed before it: the B first, and the other behind it (DirHorde._next). True when it went.
static func first(S: SimState, A, w: int) -> bool:
	if w == 3 or not on() or DirHorde._tg(A, T_KEPT) == 0 or S.tick + int(_c().releaseTicks) < _free(S, A):
		return false
	_go(S, A)
	if A.hd.at == 0:
		return false
	A.hd.buf = w
	return true


static func _go(S: SimState, A) -> void:
	var lvl: int = (DirHorde._tg(A, T_KEPT) - 1) & 1
	DirHorde._ts(A, T_KEPT, 0)
	if DirHorde.knockOn() or S.jugOn:
		DirHorde._ts(A, DirHorde.T_KDIR, DirHorde._kdirNow(A))
	DirHorde._throwLetGo(S, A, lvl)


## A is down, or has left: what was kept goes with them.
static func drop(A) -> void:
	if on():
		for k in [T_KEPT, T_HAND, T_UP]:
			if DirHorde._tg(A, k) != 0:
				DirHorde._ts(A, k, 0)
