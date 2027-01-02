class_name DirFinish
extends RefCounted
## Pile-On's finish goes where it's aimed (Game Design, docs/design/rulings-2026-12-20.md section 2a; the numbers are Combat's,
## docs/combat/pending/aimed-finish/finish.json; data: horde.json juggle.finish, off on main). With it off nothing here is called, no slot is
## written and a match is the same to the bit.
##
## A finish is the blow that ends a juggle: B tapped or held, the right stick held to level 2 or 3, the right stick down, or any blow past the
## cap (ends). Which way it sends the body is settled as the blow is thrown (press), from the stick (ask) or by the game's own table (_pick),
## and carried out as it lands (land). The spike is SimJuggle's slam, untouched. Every other way is an ordinary launch (DirLaunch.doLaunch) at a
## share of the striker's full launch speed: the body leaves the juggle, nobody can catch it, and it's counted down when it stops, or downTicks
## after it left if it's still going, so no wave ever waits for it (tick). The energy and the targets move on at the blow.
##
## How it lands (Game Design, section 2a, "How fast it lands"; juggle.finish.landing): a finishing B lands sooner (quicken), and at the blow the striker and
## the body hold still for stopTicks before the body goes (_hold to letGo). Nothing else stops: no clock, no partner, no pack. What the player presses
## meanwhile is kept, and acts on the tick the hold ends (keepPress, after). A dodge or a guard frees the striker at once and the body goes on its own tick
## (breakOff); a hit on the striker ends it for both (cut). The finish itself can't be taken back: the blow has landed.
##
## What it keeps is in the director's hashed integers (DirHorde._tg/_ts): on the body, who finished it, which way and when; on a seat, the way
## its blow in hand settled, its last two finishes, and the aim of a kept right-stick strike. No draw from the match's stream (keyed draws only).

const UP: int = 1
const UP_AWAY: int = 2
const ACROSS: int = 3
const DOWN_AWAY: int = 4
const INTO: int = 5
const SPIKE: int = 6
const PAST: int = 7          # back past the striker (finish.sendBack)
const NAMES: Array = ["", "up", "upAway", "across", "downAway", "into", "spike", "past"]   # the data's words and the cue's

const ASK_REST: int = 0      # what the stick asks for: nothing ...
const ASK_AWAY: int = 7      # ... or away from the enemy: the game picks from all four, or with finish.sendBack it goes back past the striker; else one of UP, UP_AWAY, ACROSS (toward), DOWN_AWAY, SPIKE

const F_BY: int = 119        # on a finished body: the seat that finished it plus 1, and 8 x the way; 0 none
const F_AT: int = 120        # ... the tick of the blow plus 1 (held first, the tick it left plus 1 from then on)
const F_PLAN: int = 121      # on a seat: its blow in hand's way, plus 8 for a low body at the press; 0 the blow is no finish. With finish.sendBack, for a blow somebody aimed: + 16, + 32 for a send to the left, + 64 x the plain way behind a set piece
const F_B: int = 122         # ... a set piece's building plus 1, or -1 for a mountainside; 0 none
const F_L1: int = 123        # ... the way its last finish went
const F_L2: int = 124        # ... and the one before
const F_KAIM: int = 125      # ... a kept right-stick strike's aim as it was let go, plus 1; 0 none
const F_HE: int = 127        # on a body its finish holds: the tick it's let go, plus 1; 0 not held
const F_HP: int = 128        # ... and its send, settled at the blow: 1 a low body, + 2 x the share's row, + 8 x the way, + 64 x the striker's seat, + 512 for a send to the left, + 1024 x (the set piece + 1), + 2^24 x the plain way behind it (finish.sendBack)
const F_HB: int = 129        # on a seat: the body its finish holds, plus 1; 0 none
const F_HK: int = 130        # ... and what it did meanwhile: 1 its kept press was made in the hold, 2 its charge was let go, + 4 x (a kept blast's kind + 1), + 16 x (that charge's aim + 1)
const F_ASK: int = 150       # on a seat, with finish.breakAim: where its charged blow in hand sends a body it breaks, settled as it's thrown: the way, + 8 a low body, + 16 for a send to the left, + 32 x the plain way behind a set piece, + 256 x (the set piece + 1); 0 the planner picks
const F_OWN: int = 151       # ... with finish.ownLast: the strike of its last finish that landed (its id's number, as DirHorde.jugPiece makes it)
const F_SAIM: int = 126      # ... a right-stick strike made while the seat couldn't act (DirStick's ST_BUF): its aim, plus 1, and 64 x its direction; 0 none

const F_TILT: int = 154      # with line.stick: on a seat, how far over level the stick points for its blow in hand, settled as it's thrown (tilt); on a body its finish holds, the same for its send. 0 nothing
const LEVEL: int = 361       # ... a level stick's number: a quarter of a degree a step, 1 straight down to 721 straight up

const F_TURN: int = 152      # line.slide: on the keeper (DirHorde._keeper), a tip waiting for a slide to stop: its seat plus 1, + 8 x (its building plus 1); 0 none
const F_TURNT: int = 153     # ... the tick it was asked on, plus 1

const INTO_DEG: float = 20.0      # a throw into something is a rising one, or one from above, past this many degrees off level (_intoWay)
const STEP_DEG: float = 2.0       # the across line is looked for in steps of this many degrees
const SLIDE_TRIES: int = 6       # line.slide: how many times the speed is worked out again for where the body then touches
const MARCH_TICKS: int = 90       # ... each at most this many ticks of flight
const PIECES: Array = ["BUILDING SMASH", "ROOF SMASH", "MOUNTAINSIDE"]   # the set pieces a finish can plan (launch.json setPieces decides which are on)

static var force: int = -1        # tests and tools only: 0 off, 1 on, -1 the data's
static var stuckForTests: bool = false   # tests only: a finished body is never taken away by the clock (finish_check's negative control)
static var ownSideForTests: bool = false     # tests only: a slide that lands in an old hole is planned by the hole's own side, as until 28 December (finish_check's negative control)
static var unsettledForTests: bool = false   # tests only: the slide's speed as its fourth round leaves it, from any height (finish_check's negative control)
static var whyForTests: Array = []       # the last pick's rows, [way, score]: tests and the debug feed


static func cfg() -> Dictionary:
	return DirHorde._jc().get("finish", {})


static func on(S: SimState) -> bool:
	if not S.jugOn:
		return false
	return force == 1 if force >= 0 else bool(cfg().get("enabled", false))


## finish.sendBack (section 2a, "until there's a send back past you"; off): a finish aimed at the side the enemy isn't on goes that way, past the
## striker. The side the stick asked for at the press is kept until the body leaves, whoever has moved past whom, and so is the plain way behind a set
## piece that can't be reached by then. The press still goes at an enemy on that side first, when one stands there (keeps).
static func sendBack() -> bool:
	return bool(cfg().get("sendBack", false))


## finish.breakAim (section 2a, "Where you point, they go"; off): a charged blow, level 1 and up, that breaks a body sends it where the stick points as it's
## let go, by the finish's own ways and speeds. It's still a break: the body can be caught and juggled. Straight down is the exception, the spike: a slam, and
## final. With the stick at rest, or away while sendBack is off, the planner picks as before.
static func breakAim(S: SimState) -> bool:
	return on(S) and bool(cfg().get("breakAim", false))


# ------------------------------------------------------------------------------------------------------------------ which blows finish

## Whether seat A's blow of weight w at broken body M ends its juggle. kd: the right stick's direction plus 1, 0 for X, Y or B; lvl: the level a
## held blow reached, -1 for none; at: the blow's contact tick (the cap's clock). In the air: B, a right-stick strike at holdLevel or more, the
## right stick down, or anything past the cap. On the ground: only B or a held strike aimed toward, which sends it along the ground.
static func ends(S: SimState, A, M, w: int, kd: int, lvl: int, at: int = -1) -> bool:
	var big: bool = (w >= 3 and kd == 0) or (kd > 0 and lvl >= int(cfg().holdLevel))
	if DirHorde._onGround(M):
		return big and A != null and ask(S, A, M, kd) == ACROSS
	return big or kd - 1 == SimStrikeRead.DOWN or DirHorde._capped(S, M, at)


## A press that would be a finish goes at the seat's own target while it's in reach, wherever the stick points (at rest and away, the order is
## today's): the target's slot, or -1.
static func keeps(S: SimState, A, w: int, kd: int, lvl: int) -> int:
	if not DirHorde.hasTarget(A):
		return -1
	var k: int = S.horde.mark[S.fighters.find(A)]
	var M = S.fighters[k]
	if not DirHorde._kept(M) or DirHorde._tg(M, DirHorde.T_JSB) != 0 or DirBands.dist(A, M) > DirHorde.leapReach(S, A, M) or not ends(S, A, M, w, kd, lvl):
		return -1
	var q: int = ask(S, A, M, kd)
	if q != ASK_REST and DirBands.dist(A, M) > DirHorde.lungeReach(S):   # beams.after: one only the longer leap reaches doesn't keep the blow from one the stick points at within the ordinary leap
		var to: PackedFloat64Array = _stick(A, kd)
		if DirHorde._pointPick(S, A, DirHorde.lungeReach(S), to[0], to[1], kd > 0) >= 0:
			return -1
	return -1 if q == ASK_REST or q == ASK_AWAY else k


# ----------------------------------------------------------------------------------------------------------------- what the stick asks

## The way the stick points, read as the blow is thrown: the right stick for its own strike, the left stick for B, X and Y. Up, down and toward
## count within straightDeg of straight, with a diagonal between them; on the side away from the enemy 45 degrees each way. ACROSS is "toward".
static func ask(S: SimState, A, M, kd: int) -> int:
	var q: PackedFloat64Array = _stick(A, kd)
	if q.is_empty():
		return ASK_REST
	var x: float = q[0] * _hx(A, M)
	var y: float = q[1]
	if x < -1.0e-9:
		return (UP if y > 0.0 else SPIKE) if absf(y) >= -x - 1.0e-9 else ASK_AWAY   # (a tie goes to up and down, as the stick's own read does)
	var ud: float = float(cfg().straightDeg.upDown) * SimMathx.PI / 180.0
	var tw: float = float(cfg().straightDeg.toward) * SimMathx.PI / 180.0
	if x * SimDetMath.cos(ud) <= absf(y) * SimDetMath.sin(ud):
		return UP if y > 0.0 else SPIKE
	if absf(y) * SimDetMath.cos(tw) <= x * SimDetMath.sin(tw):
		return ACROSS
	return UP_AWAY if y > 0.0 else DOWN_AWAY


## The stick behind the blow being thrown, [right, up]; nothing for a left stick at rest.
static func _stick(A, kd: int) -> PackedFloat64Array:
	if kd > 0:
		var a: int = strikeAim(A)
		if a >= 0:
			var an: float = float(a) * SimMathx.TAU / 32.0
			return PackedFloat64Array([SimDetMath.cos(an), SimDetMath.sin(an)])
		return PackedFloat64Array([-1.0 if kd - 1 == SimStrikeRead.LEFT else (1.0 if kd - 1 == SimStrikeRead.RIGHT else 0.0), 1.0 if kd - 1 == SimStrikeRead.UP else (-1.0 if kd - 1 == SimStrikeRead.DOWN else 0.0)])
	if SimDetMath.hypot(A.heldMx, A.heldMy) <= float(cfg().stickPast):
		return PackedFloat64Array()
	return PackedFloat64Array([A.heldMx, A.heldMy])


## line.stick (Game Design, docs/design/the-throw-in-pile-on.md section 0, "When you point a little up, or they're high"; off): a send across, a finish's or a
## charged break's, toward or back past the striker, follows the height the stick points at (_sendDeg).
static func stickOn() -> bool:
	return bool(cfg().line.get("stick", {}).get("enabled", false))


## How far over level the stick points for the blow being thrown, whichever side it points to: LEVEL and a quarter of a degree a step (the right stick's 32 aims
## are whole steps; a strike that only has its four directions is level). 0 with the stick at rest, or line.stick off. Read only.
static func tilt(A, kd: int) -> int:
	if not stickOn():
		return 0
	var q: PackedFloat64Array = _stick(A, kd)
	if q.is_empty():
		return 0
	var x: float = absf(q[0])
	var lo: int = 1
	var hi: int = 2 * LEVEL
	while hi - lo > 1:   # the last step whose lower edge the stick is over
		var mid: int = (lo + hi) >> 1
		var a: float = (float(mid - LEVEL) - 0.5) * SimMathx.PI / 720.0
		if q[1] * SimDetMath.cos(a) >= x * SimDetMath.sin(a):
			lo = mid
		else:
			hi = mid
	return lo


## The blow being thrown keeps its stick's height until its body leaves, as its way is kept.
static func _keepTilt(A, kd: int) -> void:
	var t: int = tilt(A, kd)
	if t != DirHorde._tg(A, F_TILT):
		DirHorde._ts(A, F_TILT, t)


## The right stick's exact aim for the strike being thrown, 0 to 31 (0 right, counter-clockwise), or -1: the strike's own direction, one of
## four. The aim is the one held as the stick was let go (switches.beamAim keeps it): this tick's on the let-go, a kept strike's from F_KAIM,
## the stick's own while it's still out. The computer has none.
static func strikeAim(A) -> int:
	if not SimInputData.beam_aim_on() or A.ai != null:
		return -1
	if DirHorde._tg(A, F_KAIM) > 0:
		return DirHorde._tg(A, F_KAIM) - 1
	var i = A.input
	return int(i.rsAim) if i != null and (i.rsRelease or i.rsHeld) else -1


## Once a live tick for a seat with a strike kept behind its blow in hand, or until it can act (stunned, launched, recovering): the aim as the
## stick is let go. The second kind goes with DirStick's own record of it, or with its refusal.
static func keepAim(A) -> void:
	var i = A.input
	if i == null or A.ai != null:
		return
	if A.hd.buf != 0 and DirHorde._tg(A, DirHorde.T_KBUF) != 0 and i.rsRelease:
		DirHorde._ts(A, F_KAIM, int(i.rsAim) + 1)
	if DirStick._g(A, DirStick.ST_BUF) != 0:
		if i.rsStart or i.rsHeld or i.rsRelease:
			DirHorde._ts(A, F_SAIM, int(i.rsAim) + 1 + 64 * int(i.rsDir))
	elif DirHorde._tg(A, F_SAIM) != 0:
		DirHorde._ts(A, F_SAIM, 0)


## What F_SAIM holds for the strike being asked for now; 0 when it isn't that one: it's made on this tick, or its stick is still out, so the
## stick itself says.
static func _waited(A) -> int:
	var i = A.input
	return DirHorde._tg(A, F_SAIM) if DirStick.asking and i != null and not i.rsStart and not i.rsHeld else 0


## The direction, one of four, of the strike being asked for now, or -1: the stick's own.
static func waitedDir(A) -> int:
	return _waited(A) / 64 if _waited(A) != 0 else -1


## A new press: whatever aim an older one kept goes. One that waited until the seat could act brings its own.
static func newPress(A) -> void:
	var a: int = _waited(A) % 64
	if DirHorde._tg(A, F_KAIM) != a:
		DirHorde._ts(A, F_KAIM, a)


# ---------------------------------------------------------------------------------------------------------------- the press: the way

## The finish seat A's blow in hand is, settled as it's thrown and kept for its contact (F_PLAN, F_B). Returns the way.
static func press(S: SimState, A, M, w: int, lvl: int) -> int:
	var kd: int = DirHorde._tg(A, DirHorde.T_KDIR)
	var a: int = ask(S, A, M, kd)
	var p: Array = settle(S, A, M, a, kd > 0, row(w, kd, lvl))
	var v: int = int(p[0]) + (8 if low(S, M) else 0)
	if sendBack() and a != ASK_REST:
		v += 16 + (32 if _hx(A, M) * (-1.0 if a == ASK_AWAY else 1.0) < 0.0 else 0) + 64 * (int(p[2]) if p.size() > 2 else 0)
	DirHorde._ts(A, F_PLAN, v)
	_keepTilt(A, kd)
	if int(p[1]) != 0 or DirHorde._tg(A, F_B) != 0:
		DirHorde._ts(A, F_B, int(p[1]))
	return int(p[0])


## Every blow, as it's thrown at M (DirHorde._throwAt): a charged one at a body that isn't broken yet keeps where the stick points now, for the break it may
## be (sendBroken). Any other blow keeps nothing.
static func pressBreak(S: SimState, A, M, w: int, lvl: int) -> void:
	if not breakAim(S):
		return
	var v: int = 0
	if w >= 3 and lvl >= 1 and M.hd.kind != 0 and not DirHorde.broken(M):
		var a: int = ask(S, A, M, DirHorde._tg(A, DirHorde.T_KDIR))
		if a != ASK_REST and (a != ASK_AWAY or sendBack()):
			var p: Array = settle(S, A, M, a, true, lvl)   # (toward is across with either stick)
			v = int(p[0]) + (8 if low(S, M) else 0) + (16 if _hx(A, M) * (-1.0 if a == ASK_AWAY else 1.0) < 0.0 else 0) + 32 * (int(p[2]) if p.size() > 2 else 0) + 256 * (int(p[1]) + 1)
			_keepTilt(A, DirHorde._tg(A, DirHorde.T_KDIR))
	if v != DirHorde._tg(A, F_ASK):
		DirHorde._ts(A, F_ASK, v)


## The way seat A's charged blow sends the body it breaks, or 0: the planner picks. Read only.
static func breakWay(S: SimState, A, lvl: int) -> int:
	return DirHorde._tg(A, F_ASK) & 7 if lvl >= 1 and breakAim(S) else 0


## Seat A's charged blow of level lvl breaks M, and the stick said where (any way but the spike: DirHorde._break). Sent now, as the finish of that way would be,
## with no hold and nothing remembered: it isn't a finish. Returns the plan flown, with "rising" for one that goes up.
static func sendBroken(S: SimState, A, M, lvl: int) -> Dictionary:
	var v: int = DirHorde._tg(A, F_ASK)
	DirHorde._ts(A, F_ASK, 0)
	var p: Dictionary = _plan(S, A, M, v & 7, v & 8 != 0, (v >> 8) - 1, row(3, 0, lvl), S.tick, -1.0 if v & 16 != 0 else 1.0, (v >> 5) & 7, DirHorde._tg(A, F_TILT), false)
	if int(p.way) == INTO:
		DirHorde._ts(A, DirHorde.T_ROOF, S.tick + 1)   # (one ration for every set piece a player sends)
	_leave(S, A, M, p, S.tick, "break ")
	var sent: Dictionary = p.plan.duplicate()
	sent.rising = int(p.way) == UP or int(p.way) == UP_AWAY
	return sent


## The blow in hand is no finish.
static func clear(A) -> void:
	if DirHorde._tg(A, F_PLAN) != 0:
		DirHorde._ts(A, F_PLAN, 0)


## The way of seat A's blow in hand, for the views (the strike's pose): one of NAMES, "" when it isn't a finish. Read only.
static func pressWay(S: SimState, A) -> String:
	if A == null or A.hd == null or A.hd.at == 0 or not on(S):
		return ""
	return String(NAMES[DirHorde._tg(A, F_PLAN) & 7])


## Combat's pool for a way's strike: rising, across, the ground's for a low body, the turned ones for a send past the striker, or today's slam pools (DirHorde.PIECE_POOLS' index).
static func pool(A, w: int) -> int:
	var v: int = DirHorde._tg(A, F_PLAN)
	match v & 7:
		UP:
			return 4
		UP_AWAY, INTO:
			return 5
		ACROSS:
			return 1 if v & 8 else 5
		PAST:
			return 6
	return 2 if w >= 3 else 3


## finish.ownLast (section 2a, "Where you point, they go"; Combat's rule and pools, docs/combat/pending/last-strike; off): a finish draws its strike from its
## way's own pool (DirHorde.PIECE_POOLS), and never the strike of this player's own last finish that landed, whichever enemy, button or way that was. The
## memory is on the player, read at the press and written at the contact, so a miss leaves it as it was. A pool with nothing else plays it again.
static func ownLast(S: SimState) -> bool:
	return on(S) and bool(cfg().get("ownLast", false))


## The pool for the finish just pressed (its way settled, press): up; across, for a low body, and up and away after a blow that sent the body up (no rising
## strike after a rising one); down, and the spike; past. A throw into something takes its line's own way (_intoWay), so one down into a house isn't a level blow.
static func lastPool(S: SimState, A, M) -> int:
	var way: int = DirHorde._tg(A, F_PLAN) & 7
	if way == INTO:
		way = _intoWay(S, A, M)
	match way:
		UP:
			return LAST_UP_AFTER if DirHorde._tg(M, DirHorde.T_JR) == 1 else 7
		UP_AWAY:
			return 8 if DirHorde._tg(M, DirHorde.T_JR) == 1 else 7
		ACROSS, INTO:
			return 8
		PAST:
			return 10
	return 9


const LAST_UP_AFTER: int = 11   # DirHorde.PIECE_POOLS' place of the strikes for straight up after a rising blow


## finish.upAgain (Game Design, section 2a, "Straight up after a rising blow"; off): pointed straight up, a body goes straight up after a rising blow too, thrown
## with a strike of a pool of its own, none of which rises. It takes ownLast, and that pool in this fighter's data: without either the strike would be a second
## rising one, so it goes up and away, as today.
static func upAgain(S: SimState, A) -> bool:
	return ownLast(S) and bool(cfg().get("upAgain", false)) and lastStrike(S, A, DirHorde.PIECE_POOLS[LAST_UP_AFTER]) != ""


## The way a finish planned into something goes, by its planned line: over INTO_DEG up, over INTO_DEG down, or across. Animation picks its hit frame by the same line
## and the same angle (AnimFighter._fin_angle_way), so the strike and the frame agree. Planned as the blow will send it: at its own level's speed, and the plain
## way it keeps when the thing is gone. Read only.
static func _intoWay(S: SimState, A, M) -> int:
	var v: int = DirHorde._tg(A, F_PLAN)
	var p: Dictionary = _plan(S, A, M, INTO, v & 8 != 0, DirHorde._tg(A, F_B), pressRow(A), S.tick, _hx(A, M), v >> 6, DirHorde._tg(A, F_TILT))
	if int(p.way) != INTO:
		return int(p.way)
	var a: float = INTO_DEG * SimMathx.PI / 180.0
	var y: float = float(p.plan.uy) * SimDetMath.cos(a)
	var x: float = absf(float(p.plan.ux)) * SimDetMath.sin(a)
	return UP_AWAY if y > x else (DOWN_AWAY if y < -x else ACROSS)


## The strike drawn from `pool` for seat A, or "" when the fighter has no such pool.
static func lastStrike(S: SimState, A, pool: String) -> String:
	var list = DirRecipe.rec().get("pools", {}).get(DirRecipe.poolKey(A), {}).get(pool)
	if not (list is Array) or (list as Array).is_empty():
		return ""
	var n: int = (list as Array).size()
	var own: int = DirHorde._tg(A, F_OWN)
	var start: int = int(SimRng.keyed(int(S.game.seed), "finish.last", S.tick * 4 + S.fighters.find(A)) * float(n)) % n
	for step in range(n):
		var id: String = String(list[(start + step) % n].id)
		if (id.hash() & 0x7fffffff) + 1 != own:
			return id
	return String(list[start].id)


## Seat A's finish landed with strike `id`.
static func struck(S: SimState, A, id: String) -> void:
	if ownLast(S) and id != "":
		DirHorde._ts(A, F_OWN, (id.hash() & 0x7fffffff) + 1)


## The share table's row: past the cap (X, Y or a flick) 0, B tapped or level 1 1, level 2 2, level 3 3.
static func row(w: int, kd: int, lvl: int) -> int:
	return lvl if lvl >= 2 else (1 if w >= 3 else 0)


## The row of the blow seat A has in hand, from its press to its contact, its charge level in it (the views' too: AnimFighter._fin_plan_deg). Read only.
static func pressRow(A) -> int:
	return row(int(A.hd.w), DirHorde._tg(A, DirHorde.T_KDIR), DirHorde._tg(A, DirHorde.T_CL) - 1 if DirHorde.chargeOn() else -1)


const ROWS: Array = ["light", "heavy", "level2", "level3"]


## [way, set piece] for what the stick asked. Straight up after a rising blow goes up and away, or straight up with a strike of its own (upAgain). Toward: the right stick's is across, the left
## stick's is the data's word (across since 27 December; forward: the game picks, never up). Down and away on a low body is across's slide. A set piece inside the aim beats the plain line, when the seat's ration is ready.
static func settle(S: SimState, A, M, a: int, right: bool, r: int) -> Array:
	match a:
		UP:
			return [UP_AWAY if DirHorde._tg(M, DirHorde.T_JR) == 1 and not upAgain(S, A) else UP, 0]
		UP_AWAY, SPIKE:
			return [a, 0]
		ACROSS:
			var word: String = "across" if right else String(cfg().toward)
			if word == "forward":
				return _pick(S, A, M, r, true)
			if word == "pick":
				return _pick(S, A, M, r, false)
			var tw: float = float(cfg().straightDeg.toward)
			return _aimed(S, A, M, r, ACROSS, -tw, tw)
		DOWN_AWAY:
			return _aimed(S, A, M, r, ACROSS if low(S, M) else DOWN_AWAY, -90.0 + float(cfg().straightDeg.upDown), -float(cfg().straightDeg.toward))
		ASK_AWAY:
			if sendBack():
				return [PAST, 0]   # (never planned into something at first: what's on its line is met by the ordinary rule)
	return _pick(S, A, M, r, false, a == ASK_REST)


static func _aimed(S: SimState, A, M, r: int, way: int, lo: float, hi: float) -> Array:
	if DirHorde._roofReady(S, A):
		var p: Dictionary = _setPiece(S, A, M, r, lo, hi, _hx(A, M))
		if not p.is_empty():
			return [INTO, int(p.id), way]
	return [way, 0]


# ------------------------------------------------------------------------------------------------ high up: what brings the fight back down

## f's height over the ground or the water under it: a roof isn't ground here (Game Design: "up").
static func over(S: SimState, f) -> float:
	return f.y - maxf(WorldTerrain.groundY(S, f.x, f.z), WorldWater.surfaceAt(S, f.x))


## How far into finish.high's band f is, 0 at fromBh over the ground or the water to 1 at fullBh; 0 with the finish off (section 2a, "How high the
## fight sits"). Today's slam brought the players down after each body; a finish doesn't, and each juggle lifts them, so without this a fight
## climbs for good.
static func highShare(S: SimState, f) -> float:
	var c: Dictionary = cfg().get("high", {})
	if c.is_empty() or f == null or not on(S):
		return 0.0
	var from: float = float(c.fromBh)
	return clampf((over(S, f) / DirBands.BH - from) / maxf(float(c.fullBh) - from, 0.01), 0.0, 1.0)


## How far the middle of the pack's circle round seat P sinks (DirHorde._circleY). Only where the places steer: nobody is moved.
static func sink(S: SimState, P) -> float:
	var h: float = highShare(S, P)
	return h * float(cfg().high.sinkBh) * DirBands.BH if h > 0.0 else 0.0


## The juggle's ceiling for body M, bh over its base (DirHorde._overCeiling): `cb`, or nearer finish.high's own the higher the body is.
static func ceiling(S: SimState, M, cb: float) -> float:
	var h: float = highShare(S, M)
	return cb + (minf(cb, float(cfg().high.ceilingBh)) - cb) * h if h > 0.0 else cb


## The game's pick, by section 2a's own table: base, what suits the body's height, a keyed noise, and less for the ways this player's last two
## finishes went. Never straight down. It reads and writes nothing of the planner's. rest: no stick asked for anything; with line.slide on, across then has slide.atRest more where the body would come
## down in view and slide, and no way comes a third time running while another is open.
static func _pick(S: SimState, A, M, r: int, forward: bool, rest: bool = false) -> Array:
	var c: Dictionary = cfg().pick
	var lowB: bool = low(S, M)
	var bh: float = height(S, M) / DirBands.BH
	var suits: String = String(c.suitsAt.low if bh < float(c.lowBh) else (c.suitsAt.high if bh > float(c.highBh) else c.suitsAt.middle))
	var ways: Array = [UP, DOWN_AWAY, ACROSS, INTO]
	if forward:
		ways = ways.filter(func(q): return (c.forward as Array).has(NAMES[q]))
	var best: int = ACROSS
	var top: float = -INF
	var piece: int = 0
	var s: int = S.fighters.find(A)
	var more: float = float(cfg().line.slide.get("atRest", 0.0)) if rest and slideOn() else 0.0
	whyForTests = []
	for q in ways:
		if q == UP and DirHorde._tg(M, DirHorde.T_JR) == 1:
			continue   # never a rising blow after a rising blow
		if q == DOWN_AWAY and lowB:
			continue   # on a low body it would be the same thing as across
		if more > 0.0 and DirHorde._tg(A, F_L1) == q and DirHorde._tg(A, F_L2) == q:
			continue   # twice running is enough
		var sc: float = float(c.base) + (float(c.suits) if suits == NAMES[q] else 0.0)
		if q == INTO:
			if not DirHorde._roofReady(S, A):
				continue
			var p: Dictionary = _setPiece(S, A, M, r, -90.0, float(cfg().straightDeg.toward) if forward else 90.0, _hx(A, M))
			if p.is_empty():
				continue
			piece = int(p.id)
			sc = float(c.into)
		if q == ACROSS and more > 0.0 and _slides(S, A, M, r):
			sc += more
		sc += float(c.noise) * SimRng.keyed(int(S.game.seed), "horde.finish", (S.tick * 4 + s) * 8 + q)
		if DirHorde._tg(A, F_L1) == q:
			sc -= float(c.repeat[0])
		if DirHorde._tg(A, F_L2) == q:
			sc -= float(c.repeat[1])
		whyForTests.append([NAMES[q], sc])
		if sc > top:
			top = sc
			best = q
	return [best, piece if best == INTO else 0]


## Whether M, sent across now by this row's blow with the stick at rest, comes down on open ground in view and slides there: _plan's own two tests, as M stands now.
static func _slides(S: SimState, A, M, r: int) -> bool:
	if not overGround(S, M):
		return false
	var view: float = float(cfg().line.stick.viewBh) * DirBands.BH
	var hx: float = _hx(A, M)
	var lowB: bool = low(S, M)
	if not lowB and _touch(S, M, _line(float(cfg().line.slide.toDeg), hx), _levelSpeed(S, A, r, true), view) < 0.0:
		return false
	return float(slidePlan(S, A, M, hx, r, lowB)[2]) <= view


# --------------------------------------------------------------------------------------------------------------- the blow: the send

## Seat A's finish lands on M: the way its press settled, carried out. True when the body was sent; false for the spike, which is the slam's own
## (DirHorde._claimSlam).
static func land(S: SimState, A, M, w: int, lvl: int) -> bool:
	var v: int = DirHorde._tg(A, F_PLAN)
	var way: int = v & 7
	DirHorde._ts(A, F_PLAN, 0)
	if way == SPIKE or way == 0:
		_remember(A, SPIKE)
		return false   # (its own hold: DirHorde._claimSlam)
	var kd: int = DirHorde._tg(A, DirHorde.T_KDIR)
	var r: int = row(w, kd, lvl)
	go(S, A, M, way, (v & 8) != 0, DirHorde._tg(A, F_B), r, "B" if w >= 3 and kd == 0 else ("stick" if kd > 0 else "cap"), holdFor(r), v >> 4, DirHorde._tg(A, F_TILT))
	return true


## A shot past the cap: nobody's stick is behind it, so the game picks, at the lightest row.
static func shot(S: SimState, A, M) -> void:
	var p: Array = _pick(S, A, M, 0, false)
	go(S, A, M, int(p[0]), low(S, M), int(p[1]), 0, "shot")


## The blow of a finish that isn't the spike: everything but the send is done now, and the body goes, or is held n ticks first (_hold).
## piece: the set piece settled at the press. kept: what the stick asked for (F_PLAN past its low bit: 1, + 2 for the left, + 4 x the plain way), 0 nothing.
## t: how high it pointed (tilt).
static func go(S: SimState, A, M, way: int, lowAtPress: bool, piece: int, r: int, by: String, n: int = 0, kept: int = 0, t: int = 0, far: float = 0.0) -> void:   # far: how far it slides, in body heights, in the place of r's length (0: r's; a grab let go low)
	var s: int = S.fighters.find(A)
	var k: int = S.fighters.find(M)
	var hx: float = _hx(A, M) if kept & 1 == 0 else (-1.0 if kept & 2 != 0 else 1.0)
	var p: Dictionary = _plan(S, A, M, way, lowAtPress, piece, r, S.tick, hx, kept >> 2, t, true, false, far)
	way = int(p.way)
	_remember(A, ACROSS if way == PAST else way)
	if way == INTO:
		DirHorde._ts(A, DirHorde.T_ROOF, S.tick + 1)   # the ration's clock: a set piece a player every roof.rationTicks
	if M.state == "launched":
		WorldBrunt.endFlight(S, M)   # a launched break finished on its way: its old flight is over (its aim, its chain, the room it was in)
	M.wallZ = 0
	M.embedT = 0
	M.stunTicks = 0
	M.hd.phase = 6   # sent, as a heavy's fall is: nobody's press, shot or beam meets it again
	DirHorde._ts(M, DirHorde.T_JOK, 0)
	DirHorde._ts(M, DirHorde.T_JSP, 0)
	SimHorde.unaim(S, M)
	for q in range(SimHorde.seats):
		var Q = S.fighters[q]
		if not Q.out and Q != A and Q.hd.at != 0 and Q.hd.t > 0 and DirHorde._blowBody(S, Q) == M:
			Q.hd.t = 0   # a lunge still winding up at it never flies, as at a fall
	if n > 0:
		_hold(S, A, M, n, way, bool(p.low) or (way == PAST and lowAtPress and _lowNow(S, M, true)), piece, r, hx, kept >> 2, t)
	else:
		_leave(S, A, M, p, S.tick)
	DirHorde._ts(M, F_BY, s + 1 + 8 * way)
	DirHorde._ts(M, F_AT, S.tick + 1)
	SimFx.cue(S, M, "horde_finish", String(NAMES[way]), by)
	var e = S.out.fx[S.out.fx.size() - 1]
	e.attacker = float(s)
	e.stage = r
	e.face = hx   # the side it's sent to, known at the blow (Camera): 1 right, -1 left, as the launch event says it when the body leaves
	e.cause = "low" if p.low else ""
	e.n = n   # the ticks it's held before it leaves (a hit on the striker cuts them short: the launch event is the leaving); 0, it leaves now
	if bool(p.slide):
		var sl: Dictionary = cfg().line.slide
		e.amount = far if far > 0.0 else float(sl.sets[String(sl.set)].bh[r])   # ... and how far it's meant to slide, in body heights, for the room Camera makes from the blow on
	if by == DirPileChase.AGAIN:
		return   # flown after and hit once more: it was paid, and the targets moved on, at its last hit
	DirPileChase.sent(S, A, M, DirPileChase.LAST, n <= 0)
	DirHorde.paid(A, M, true)
	if DirHorde.targetOn():
		DirHorde._fallen(S, k, A)


## Where and how fast M goes: {way, low, plan, v, high, slide}. high: too high to come down in view, so it goes where the stick points (line.stick), or part of the way there (blendBh). slide: it comes down close and slides its length (line.slide). A set piece is planned again from where the body is now; if it no longer arrives, `plain`, or across.
## Past the striker is never low: across's slide would plough through the striker's own feet. From low down it keeps that slide's speed, and rises just enough to
## come down behind them (_pastDeg).
## fin false: a break's send, not a finish (sendBroken): no line.slide for it.
## settled: the blow already said whether it's low (letGo), so lowAtPress is that, whatever the body's height by now.
## at and hx: the blow's tick and its side (the drawn degrees and the way forward are its own, wherever the striker is by the time the body goes).
static func _plan(S: SimState, A, M, way: int, lowAtPress: bool, piece: int, r: int, at: int, hx: float, plain: int = 0, t: int = 0, fin: bool = true, settled: bool = false, far: float = 0.0) -> Dictionary:
	var s: int = S.fighters.find(A)
	var c: Dictionary = cfg()
	var plan: Dictionary = {}
	var full: float = SimPower.fullSpeed(A)
	var sh: Array = c.share[ROWS[r]]
	var v: float = float(sh[0]) * full   # into something: no limit
	if way == INTO:
		plan = _setPiece(S, A, M, r, -90.0, 90.0, hx, piece)
		if plan.is_empty():
			way = plain if plain != 0 else ACROSS
	var isLow: bool = (way == ACROSS or way == DOWN_AWAY) and _lowNow(S, M, lowAtPress, settled)   # read at the press and again now
	var line: Array = [0.0, false]   # a send across: its angle, and whether it's too high
	match way:
		UP, UP_AWAY:
			v = float(sh[1]) * minf(full, float(c.fullMaxUp))
			var ur: Array = c.riseDeg.up
			plan = _line(float(ur[0]) + (float(ur[1]) - float(ur[0])) * _draw(S, s, at) if way == UP else float(c.riseDeg.upAway), hx)
		ACROSS:
			v = _levelSpeed(S, A, r, fin)
			if not isLow:
				line = _sendDeg(S, A, M, hx, v, t)
				plan = _line(float(line[0]), hx)
		PAST:
			if _lowNow(S, M, lowAtPress, settled):
				v = float(c.line.low.speed[r])
				plan = _line(_pastDeg(S, M, hx, v), hx)
			else:
				v = _levelSpeed(S, A, r, fin)
				line = _sendDeg(S, A, M, hx, v, t)
				plan = _line(float(line[0]), hx)
		DOWN_AWAY:
			v = _levelSpeed(S, A, r, fin)
			var dr: Array = c.line.downAway
			plan = _line(float(dr[0]) + (float(dr[1]) - float(dr[0])) * _draw(S, s, at), hx)
	if isLow:   # along the ground, down and away the same
		v = float(c.line.low.speed[r])
		plan = lowPlan(S, M, hx, r)
	var slide: bool = false
	if fin and way == ACROSS and slideOn() and overGround(S, M):   # (over a roof or the water, across as it is: a roof ends, and nobody slides on the water)
		if not isLow and not bool(line[1]) and t == 0 and not unsettledForTests:   # (a stick at rest: as for a level one, and it goes on across's own line)
			line[1] = _touch(S, M, _line(float(c.line.slide.toDeg), hx), v, float(c.line.stick.viewBh) * DirBands.BH) < 0.0
		if not bool(line[1]):
			var sl: Array = slidePlan(S, A, M, hx, r, isLow, t, far)
			slide = isLow or unsettledForTests or float(sl[2]) <= float(c.line.stick.viewBh) * DirBands.BH
			if slide:
				plan = sl[0]
				v = float(sl[1])
			else:   # in view at its own speed, but not at the slide's
				line = [float(line[0]) if t == 0 else (_stickDeg(t) if _blend() <= 0.0 else _tiltRange(t)[0]), true]   # (with blendBh the steepest, as the slide's own line is just under this height)
				plan = _line(float(line[0]), hx)
		if not slide:   # too high to come down in view: it flies, and ploughs where it lands, as every finish across does
			plan.trenchShare = float(sh[0])
			plan["throw"] = true
	if not plan.has("name"):
		plan.name = "FINISH"
	return {"way": way, "low": isLow, "plan": plan, "v": v, "high": bool(line[1]), "slide": slide}


## The speed of a send across, past the striker or down and away, by the blow's row. A finish's: its share of what the player has, fullMax at most, so it stays in the picture. A break's (fin
## false: sendBroken, always a charged blow) with finish.breakAtLeast on is never under what the same blow let go with the stick at rest sends with, which has no such limit (DirHorde._send by
## _launchShare): at forms 3 and 4 that's the faster one (Game Design, what-a-charge-buys.md: "An aimed B is never weaker than one that isn't"). DirHorde.beamSpeed goes by the same two.
static func _levelSpeed(S: SimState, A, r: int, fin: bool) -> float:
	var v: float = float(cfg().share[ROWS[r]][0]) * minf(SimPower.fullSpeed(A), float(cfg().fullMax))
	if fin or not S.powerOn or not breakAtLeast():
		return v
	return maxf(v, SimPower.speed(A, SimPower.share("koFallback")) * DirHorde._launchShare(r))   # (r: a charged blow's row is its level)


static var _leastForce: int = -1   # tools: -1 the data's switch (finish.breakAtLeast), 0 off, 1 on


static func setBreakAtLeastForce(v: int) -> void:
	_leastForce = v


static func breakAtLeast() -> bool:
	return bool(cfg().get("breakAtLeast", false)) if _leastForce < 0 else _leastForce == 1


static func _leave(S: SimState, A, M, p: Dictionary, at: int, what: String = "finish ") -> void:
	SimFx.launchPlan(S, A, M, what + NAMES[int(p.way)] + (" low" if p.low else ""), String(p.plan.name))   # the debug feed's line
	DirLaunch.doLaunch(S, A, M, p.plan, forceFor(S, A, M, p.plan, float(p.v)), false, (at * 4 + S.fighters.find(A)) & 0x3fffffff)
	DirPileChase.along(S, M, bool(p.low) or bool(p.slide))   # (chase)


# ------------------------------------------------------------------------------------------------------- the feel: the quick B and the hold

## A finishing B's own clock (landing.pressTicks; 0: off, and it takes any B's): the blow lands pressTicks after the press, or releaseTicks after the
## let-go if that's later, and a lunge's flight comes on top. held: the ticks since the press; fl: a lunge's flight, 0 at arm's length. Called as the
## blow is thrown (DirHorde._throwAt), its way settled.
static func quicken(S: SimState, A, held: int, fl: int) -> void:
	var c: Dictionary = cfg().get("landing", {})
	if int(c.get("pressTicks", 0)) <= 0:
		return
	var due: int = S.tick + maxi(int(c.pressTicks) - held, int(c.releaseTicks))
	if fl > 0:
		A.hd.t = due   # (the wind-up's end: DirHorde._fly)
	A.hd.at = due + fl


## The hold's ticks for a finish of the share table's row r (landing.stopTicks; 0 or no list: none). A shot's finish has none: nobody struck.
static func holdFor(r: int) -> int:
	var h: Array = cfg().get("landing", {}).get("stopTicks", [])
	return int(h[r]) if r < h.size() else 0


## Whether seat A stands still for it on this step (DirStick.holdMove): not on the tick it dodges or guards, which frees it (seatTick, after the step).
static func pinned(A) -> bool:
	return holding(A) and not _frees(A)


static func _frees(A) -> bool:
	return A.input != null and (A.input.dodge or A.input.guardPress)


## Whether seat A is in its finish's hold, and whether body M is held by one.
static func holding(A) -> bool:
	return DirHorde._tg(A, F_HB) != 0


static func held(M) -> bool:
	return DirHorde._tg(M, F_HE) != 0


## The hold begins: the body stands where it was struck (its juggle's arc waits), the striker where it struck from (DirStick.holdMove), until letGo.
static func _hold(S: SimState, A, M, n: int, way: int, isLow: bool, piece: int, r: int, hx: float = 0.0, plain: int = 0, t: int = 0) -> void:
	if M.jug == null or M.state != "juggled":
		SimJuggle.send(S, M, 0.0, 0.0, 0.0, {"by": A})   # a launched break: juggled first, as for the slam
	M.jug.hold = n + 2   # (past its end: letGo ends it)
	M.vx = 0.0
	M.vy = 0.0
	A.vx = 0.0
	A.vy = 0.0
	A.vz = 0.0
	A.vzX = 0.0
	A.zT = A.z
	DirHorde._ts(M, F_HE, S.tick + n + 1)
	DirHorde._ts(M, F_HP, (1 if isLow else 0) + 2 * r + 8 * way + 64 * S.fighters.find(A) + (512 if (hx if hx != 0.0 else _hx(A, M)) < 0.0 else 0) + 1024 * (piece + 1) + 16777216 * plain)
	if t != DirHorde._tg(M, F_TILT):
		DirHorde._ts(M, F_TILT, t)   # (the striker may dodge away and throw another blow before the body leaves)
	DirHorde._ts(A, F_HB, S.fighters.find(M) + 1)
	DirHorde._ts(A, F_HK, 0)


## The spike's hold (DirHorde._claimSlam): false when it has none, and it's driven down now.
static func holdSpike(S: SimState, A, M, w: int, lvl: int) -> bool:
	var r: int = row(w, DirHorde._tg(A, DirHorde.T_KDIR), lvl)
	if holdFor(r) <= 0:
		return false
	_hold(S, A, M, holdFor(r), SPIKE, false, 0, r)
	return true


## The hold ends: the body goes, by what its blow settled.
static func letGo(S: SimState, M) -> void:
	var v: int = DirHorde._tg(M, F_HP)
	var A = S.fighters[(v >> 6) & 7]
	DirHorde._ts(M, F_HE, 0)
	DirHorde._ts(M, F_HP, 0)
	if DirHorde._tg(A, F_HB) == S.fighters.find(M) + 1:
		DirHorde._ts(A, F_HB, 0)
	M.jug.hold = 0
	if (v >> 3) & 7 == SPIKE:
		SimJuggle.slam(S, M, A)
		return
	var at: int = DirHorde._tg(M, F_AT) - 1
	var t: int = DirHorde._tg(M, F_TILT)
	if t != 0:
		DirHorde._ts(M, F_TILT, 0)
	_leave(S, A, M, _plan(S, A, M, (v >> 3) & 7, v & 1 == 1, ((v >> 10) & 16383) - 1, (v >> 1) & 3, at, -1.0 if v & 512 != 0 else 1.0, v >> 24, t, true, true), at)
	DirHorde._ts(M, F_AT, S.tick + 1)   # its downTicks start as it goes
	DirPileChase.left(S, M)


## Once a live tick for a seat (DirHorde.tick): it faces the body it holds, until the hold is over; then the body goes and the seat's presses act.
static func seatTick(S: SimState, A) -> void:
	if not holding(A):
		return
	if _frees(A):
		breakOff(S, A)
		return
	var M = S.fighters[DirHorde._tg(A, F_HB) - 1]
	var can: bool = (A.state == "free" or A.state == "charging") and A.stunTicks <= 0
	if can and S.tick < DirHorde._tg(M, F_HE) - 1:
		A.face = _hx(A, M)
		return
	letGo(S, M)
	if can:
		after(S, A, M)
	else:   # something took the striker: what was pressed goes with it, as a charge does
		A.hd.buf = 0
		DirHorde._ts(A, F_HK, 0)


## A dodge or a guard in the hold: the striker is free, and the body goes on its own tick (bodyTick). It's the newest press, so what was pressed before it
## in the hold is off, as a lunge is; a charge still held goes on.
static func breakOff(S: SimState, A) -> void:
	if DirHorde._tg(A, F_HK) & 2 != 0:
		DirHorde._chargeSpoil(S, A)
	A.hd.buf = 0
	DirHorde._ts(A, F_HB, 0)
	DirHorde._ts(A, F_HK, 0)


## Once a live tick for a held body, after the seats': it goes when its time is up (its striker dodged away), or its striker is gone from the match, or down.
static func bodyTick(S: SimState, M) -> void:
	var A = S.fighters[(DirHorde._tg(M, F_HP) >> 6) & 7]
	if A.out or A.hd.phase == 7 or S.tick >= DirHorde._tg(M, F_HE) - 1:
		letGo(S, M)


## A hit on the striker: the hold ends now. The body that went, or null.
static func cut(S: SimState, A):
	if not holding(A):
		return null
	var M = S.fighters[DirHorde._tg(A, F_HB) - 1]
	letGo(S, M)
	return M


## A press made in the hold (DirHorde.takes): it acts on the tick the hold ends. B and a stick's strike start their charge now, as they would, and go no
## sooner than that tick; any other blow is kept, the newest only, behind a charge still held.
static func keepPress(S: SimState, A, w: int, big: bool) -> void:
	if DirHorde.chargeOn() and (big or DirStick.asking) and DirHorde._tg(A, DirHorde.T_CH) == 0:
		A.hd.buf = 0
		DirHorde._ts(A, DirHorde.T_KDIR, DirHorde._kdirNow(A))
		DirHorde._chargeStart(S, A, big)
		return
	if w == 1:
		DirHorde._keptLight(S, A)   # the flurry counts from this press, not from the hold's end: a steady pace stays whole
	A.hd.buf = w
	DirHorde._ts(A, DirHorde.T_KBUF, DirHorde._kdirNow(A))
	DirHorde._ts(A, DirHorde.T_FLICK, 0)
	DirHorde._ts(A, F_HK, DirHorde._tg(A, F_HK) | 1)


## A blast pressed in the hold (kind: DirExchange.KIND's index), the newest only.
static func keepBlast(A, kind: int) -> void:
	DirHorde._ts(A, F_HK, (DirHorde._tg(A, F_HK) & ~12) | ((kind + 1) << 2))


## A charge let go in the hold waits for its end, with its level and its stick's aim as they were.
static func chargeWaits(A, isHeld: bool, stick: bool) -> bool:
	if not holding(A):
		return false
	var v: int = DirHorde._tg(A, F_HK)
	if v & 2 == 0 and not isHeld:
		DirHorde._ts(A, F_HK, (v & 15) | 2 | ((int(A.input.rsAim) + 1) << 4 if stick and A.ai == null and A.input != null and SimInputData.beam_aim_on() else 0))
	return DirHorde._tg(A, F_HK) & 2 != 0


## The hold is over: what was pressed in it acts now, a charge first (let go, or with a press behind it), then a blast, then the kept blow. A press from
## before the blow is thrown as any kept press; one from the hold as if it were made now.
static func after(S: SimState, A, M) -> void:
	var v: int = DirHorde._tg(A, F_HK)
	DirHorde._ts(A, F_HK, 0)
	if DirHorde._tg(A, DirHorde.T_CH) != 0 and (v & 2 != 0 or A.hd.buf != 0):
		var aim: int = DirHorde._tg(A, F_KAIM)
		if v & 2 != 0:
			DirHorde._ts(A, F_KAIM, v >> 4)
		DirHorde._chargeRelease(S, A)
		DirHorde._ts(A, F_KAIM, aim)
	if (v >> 2) & 3 != 0:
		DirHorde._blast(S, A, ((v >> 2) & 3) - 1)
	if A.hd.buf != 0 and A.hd.at == 0 and DirHorde._tg(A, DirHorde.T_CH) == 0:
		var w: int = A.hd.buf
		A.hd.buf = 0
		if v & 1 != 0:
			DirHorde._throwKept(S, A, w)
		else:
			DirHorde._next(S, A, w, M)


## Once a live tick for a finished body (DirHorde.tick, the sent bodies' place): it's down when it stops, or downTicks after the blow.
static func sent(f) -> bool:
	return f.hd.phase == 6 and DirHorde._tg(f, F_BY) != 0


static func tick(S: SimState, k: int) -> void:
	var f = S.fighters[k]
	if held(f):
		bodyTick(S, f)
		return
	var late: bool = S.tick - (DirPileChase.since(f, DirHorde._tg(f, F_AT)) - 1) >= int(cfg().get("downTicks", 210)) and not stuckForTests
	if not late and (f.state == "launched" or f.rush != null):
		return
	if f.state == "launched":
		WorldBrunt.endFlight(S, f)
	DirHorde._ts(f, F_BY, 0)
	DirHorde._ts(f, F_AT, 0)
	DirHorde.finished(S, k)


# ------------------------------------------------------------------------------------------------------------------------- the lines

static func _hx(A, M) -> float:
	var dx: float = SimWrap.sdx(A.x, M.x)
	return SimMathx.jsign(dx) if dx != 0.0 else SimMathx.jsign(A.face)


## The body's height over what it would come down on: the ground, a roof or the water.
static func height(S: SimState, M) -> float:
	return maxf(0.0, M.y - SimJuggle._surface(S, M.x, M.y, M.z))


## Low: lying on the ground in its juggle, or under line.low.underBh of what's under it. With no juggle, the height alone says it: the rule for a broken body
## (DirHorde._onGround) takes any enemy who isn't broken yet for one lying down, flying or not.
static func low(S: SimState, M) -> bool:
	return (M.jug != null and DirHorde._onGround(M)) or height(S, M) < float(cfg().line.low.underBh) * DirBands.BH


## Whether a body struck now goes along the ground: it's low now, or it was at the press and is no higher than line.low.pressBh by now (Game Design, section 2a,
## "Low at the press, up as the blow lands"; 0, off: however high it is by now). settled: that has been read already, so lowAtPress stands.
static func _lowNow(S: SimState, M, lowAtPress: bool, settled: bool = false) -> bool:
	if low(S, M):
		return true
	var top: float = float(cfg().line.low.get("pressBh", 0.0))
	return lowAtPress and (settled or top <= 0.0 or height(S, M) <= top * DirBands.BH)


static func _draw(S: SimState, s: int, at: int) -> float:
	return SimRng.keyed(int(S.game.seed), "horde.finish.deg", at * 4 + s)


## A unit line `deg` degrees above level, away from the striker.
static func _line(deg: float, hx: float) -> Dictionary:
	var a: float = deg * SimMathx.PI / 180.0
	return {"ux": hx * SimDetMath.cos(a), "uy": SimDetMath.sin(a)}


## The low finish's plan: along the ground, with World's share for its trench (sized by the sender's tier times this, whatever the speed).
static func lowPlan(S: SimState, M, hx: float, r: int) -> Dictionary:
	var p: Dictionary = _alongGround(S, M, hx, float(cfg().line.low.groundDeg))
	p.trenchShare = float(cfg().share[ROWS[r]][0])
	return p


## Whether what's under body M is the ground itself, and not a roof or the water.
static func overGround(S: SimState, M) -> bool:
	return SimJuggle._surface(S, M.x, M.y, M.z) <= WorldTerrain.groundY(S, M.x, M.z) + 1.0


## `deg` degrees down into the ground as it lies under the body and one body height ahead; a roof and the water are level, whatever the ground does beneath.
static func _alongGround(S: SimState, M, hx: float, deg: float) -> Dictionary:
	var rise: float = 0.0
	if overGround(S, M):
		rise = (WorldTerrain.groundY(S, SimWrap.wrap(M.x + hx * DirBands.BH), M.z) - WorldTerrain.groundY(S, M.x, M.z)) / DirBands.BH
	var n: float = SimDetMath.hypot(1.0, rise)
	var cs: float = SimDetMath.cos(deg * SimMathx.PI / 180.0)
	var sn: float = SimDetMath.sin(deg * SimMathx.PI / 180.0)
	return {"ux": hx * maxf(0.05, (cs + sn * rise) / n), "uy": (cs * rise - sn) / n}


## The across line: from fromDeg down to toDeg, the first that meets the ground within touchBh. From too high for any, toDeg.
static func _acrossDeg(S: SimState, A, M, hx: float, v: float) -> float:
	var l: Dictionary = cfg().line.across
	var d: float = float(l.fromDeg)
	while d > float(l.toDeg):
		var p: Dictionary = _line(d, hx)
		if _touch(S, M, p, v, float(l.touchBh) * DirBands.BH) >= 0.0:
			return d
		d -= STEP_DEG
	return float(l.toDeg)


## A send across, by the stick's height t (tilt): [degrees over level, too high]. Low enough to land in the picture: the flattest line that touches within
## touchBh, never more than offDeg below the stick nor downDeg below level (nor flatter than offDeg over the stick). Too high, when even its steepest first touches
## past viewBh: the stick's own angle, held to upDeg over level and downDeg below; with blendBh, from the steepest evenly up to that, by how high the steepest still
## is over the ground as it leaves the picture (_clears), all of the way at blendBh. With the stick at rest or line.stick off, across's own line. The angles are the
## launch line's, as every way's: the flight itself is flatter, by the sideways factor every launch has (WorldSlide.launchTravel).
static func _sendDeg(S: SimState, A, M, hx: float, v: float, t: int) -> Array:
	if t == 0:
		return [_acrossDeg(S, A, M, hx, v), false]
	var c: Dictionary = cfg().line.stick
	var b: PackedFloat64Array = _tiltRange(t)
	if _touch(S, M, _line(b[0], hx), v, float(c.viewBh) * DirBands.BH) < 0.0:
		var deg: float = _stickDeg(t)
		var even: float = _blend()
		if even > 0.0:
			deg = b[0] + (deg - b[0]) * clampf(_clears(S, M, _line(b[0], hx), v, float(c.viewBh) * DirBands.BH) / even, 0.0, 1.0)
		return [deg, true]
	return [_flattest(S, M, hx, v, b[1], b[0], float(c.touchBh) * DirBands.BH), false]


## The stick's own angle by its height t, for an enemy too high to come down in view: held to upDeg over level and downDeg below.
static func _stickDeg(t: int) -> float:
	var c: Dictionary = cfg().line.stick
	return clampf(float(t - LEVEL) / 4.0, -float(c.downDeg), float(c.upDeg))


## line.stick.blendBh in units (Game Design, docs/design/rulings-2026-12-22.md section 16, part 3, rule 4: the line changes evenly with height and never jumps).
## 0, off: past viewBh the line is the stick's own at once.
static func _blend() -> float:
	return float(cfg().line.get("stick", {}).get("blendBh", 0.0)) * DirBands.BH


## The steepest and the flattest a send across may leave at, by the stick's height t, in degrees over level.
static func _tiltRange(t: int) -> PackedFloat64Array:
	var c: Dictionary = cfg().line.stick
	var at: float = float(t - LEVEL) / 4.0
	var lo: float = clampf(at - float(c.offDeg), -float(c.downDeg), float(c.upDeg))
	return PackedFloat64Array([lo, maxf(lo, minf(float(cfg().line.across.fromDeg), at + float(c.offDeg)))])


## The flattest line from `top` degrees down to `end` that touches within `reach` at speed v; `end` when none does. A flatter line lands further off, so the
## steps are halved, not walked.
static func _flattest(S: SimState, M, hx: float, v: float, top: float, end: float, reach: float) -> float:
	if _touch(S, M, _line(top, hx), v, reach) >= 0.0:
		return top
	var lo: int = 0   # steps down from the top: lo is too flat, hi touches (or is the end)
	var hi: int = int(ceil((top - end) / STEP_DEG))
	while hi - lo > 1:
		var mid: int = (lo + hi) >> 1
		if _touch(S, M, _line(top - STEP_DEG * mid, hx), v, reach) >= 0.0:
			hi = mid
		else:
			lo = mid
	return maxf(end, top - STEP_DEG * hi)


## line.slide (Game Design, docs/design/the-throw-in-pile-on.md section 0; off): a finish across comes down close to the striker and slides flat to a set
## length, whatever height it was hit at.
static func slideOn() -> bool:
	return bool(cfg().line.get("slide", {}).get("enabled", false))


## Whether a finished body is on its way along such a slide, or still flying to where it touches.
static func sliding(S: SimState) -> bool:
	for k in range(SimHorde.seats, S.fighters.size()):
		var f = S.fighters[k]
		if not f.out and f.state == "launched" and f.hd != null and sent(f) and WorldContact.trenchShare(f) > 0.0:
			return true
	return false


## The plan of a finish that slides, and the speed that gives its length on the ground ahead: [plan, speed]. It carries the size of its trench (a sized body
## neither rolls nor bounces) and the throw's mark (it ploughs through a crater's side). The speed and the place it touches hang on each other (faster, it touches
## further off, and has less room left), so it's a few rounds, each between the speeds that stopped short and those that went too far. Unsettled after the last
## one, it's the fastest that stopped short: never past the length meant. Returned third: where it touches, in units ahead of M (INF: nowhere in the march).
## t: the stick's height (line.stick); 0, at rest or with that off: line.slide.toDeg down at most.
static func slidePlan(S: SimState, A, M, hx: float, r: int, isLow: bool, t: int = 0, meant: float = 0.0) -> Array:
	var c: Dictionary = cfg().line.slide
	var st: Dictionary = c.sets[String(c.set)]
	var gap: float = SimWrap.sdx(A.x, M.x) * hx   # how far ahead of the striker it leaves from
	var v: float = float(cfg().share[ROWS[r]][0]) * minf(SimPower.fullSpeed(A), float(cfg().fullMax))
	var b: PackedFloat64Array = _tiltRange(t) if t != 0 else PackedFloat64Array([float(c.toDeg), float(cfg().line.across.fromDeg)])
	var p: Dictionary = {}
	var at: float = INF
	var slow: float = 0.0   # the fastest speed tried that stops short, its line and where it touches; and the slowest that goes too far
	var short: Array = []
	var fast: float = INF
	var settled: bool = false
	for _q in range(4 if unsettledForTests else SLIDE_TRIES):
		p = _alongGround(S, M, hx, float(cfg().line.low.groundDeg)) if isLow else _line(_flattest(S, M, hx, v, b[1], b[0], float(c.touchBh) * DirBands.BH), hx)
		var m: PackedFloat64Array = _meets(S, M, p, v, A)
		if m[1] <= 0.0:
			at = INF
			settled = true
			break   # it meets nothing in the march: at this speed, then
		at = m[0]
		var far: float = (meant if meant > 0.0 else float(st.bh[r])) * DirBands.BH
		if float(st.withinBh) > 0.0:
			far = minf(far, float(st.withinBh) * DirBands.BH - gap - m[0])
		var was: float = v
		v = clampf(v * _startFor(S, M, hx, m[0], maxf(far, DirBands.BH), WorldSlide.launchTravel(float(p.ux), float(p.uy))) / m[1], float(c.speed[0]), float(c.speed[1]))
		if absf(v - was) < 0.01 * was:
			settled = true
			break
		if unsettledForTests:
			continue
		if v > was and was > slow:
			slow = was
			short = [p, was, at]
		elif v < was:
			fast = minf(fast, was)
		if v <= slow or v >= fast:
			v = (maxf(slow, float(c.speed[0])) + minf(fast, float(c.speed[1]))) * 0.5
	if not settled and not unsettledForTests and not short.is_empty():
		p = short[0]
		v = float(short[1])
		at = float(short[2])
	p.name = "FINISH"
	p.trenchShare = float(cfg().share[ROWS[r]][0])
	p["throw"] = true
	return [p, v, at]


## Where a body sent on this line at speed v first meets the ground, by the launch's own law, and the speed it has along that ground: [how far off, speed];
## [0, 0] when it meets none in the march. by: who sends it, for a landing in an old hole (_landSlope); null, the ground as it lies.
static func _meets(S: SimState, M, p: Dictionary, v: float, by = null) -> PackedFloat64Array:
	var way: float = 1.0 if float(p.ux) >= 0.0 else -1.0
	var tv: float = WorldSlide.launchTravel(float(p.ux), float(p.uy))
	var vx: float = absf(float(p.ux)) * v
	var vy: float = float(p.uy) * v
	var x: float = 0.0
	var y: float = M.y
	for _q in range(MARCH_TICKS):
		vy -= 1000.0 * SimConst.DT
		vx *= SimDetMath.pow(0.55, SimConst.DT)
		x += vx * tv * SimConst.DT
		y += vy * SimConst.DT
		var at: float = SimWrap.wrap(M.x + way * x)
		if y <= WorldTerrain.groundY(S, at, M.z):
			var sl: float = (WorldContact._gslope(S, at, M.z) if by == null else _landSlope(S, M, at, SimDetMath.hypot(vx, vy), by)) * way
			return PackedFloat64Array([x, absf(vx + sl * vy) / (1.0 + sl * sl)])
	return PackedFloat64Array([0.0, 0.0])


## The ground's slope at x under a body thrown by `by` that lands there at speed sp, as WorldContact._land reads it: a throw goes through a hole that isn't too deep for it
## (trench.json plow), so it lands by the ground round the hole and not by the hole's own side.
static func _landSlope(S: SimState, M, x: float, sp: float, by) -> float:
	var own: float = WorldContact._gslope(S, x, M.z)
	if ownSideForTests or not WorldContact.plowOn() or WorldTerrain.seaAt(S, x):
		return own
	var hole: float = WorldContact._holeAt(S, x)
	if hole <= 0.0:
		return own
	var force: float = WorldCrater.impactEnergy(sp, by.tier, S)
	if hole > float(WorldTrench.data().plow.holeShare) * WorldTrench.depth(force, sp / maxf(1.0, sqrt(force) * WorldTrench.SPEED_REF), WorldContact.lookAt(S, x)):
		return own
	var e: float = 4.0 * SimConst.COL
	return (WorldContact.aroundY(S, SimWrap.wrap(x + e), M.z) - WorldContact.aroundY(S, SimWrap.wrap(x - e), M.z)) / (2.0 * e)


## The speed along the ground that a slide needs at `from` units ahead of M to stop `far` further on: World's own braking (WorldContact.stepContact), read
## backwards from the stop, a column at a time. Ground as steep as a wall or a cliff isn't counted: the rule for sent bodies meets that.
static func _startFor(S: SimState, M, hx: float, from: float, far: float, tv: float) -> float:
	var n: int = maxi(1, roundi(far / SimConst.COL))
	var e: float = far / float(n)
	var u: float = WorldContact.K_STOP
	var g1: float = WorldTerrain.groundY(S, SimWrap.wrap(M.x + hx * (from + far)), M.z)
	for q in range(n - 1, -1, -1):
		var x0: float = SimWrap.wrap(M.x + hx * (from + e * q))
		var g0: float = WorldTerrain.groundY(S, x0, M.z)
		var sl: float = (g1 - g0) / e
		if absf(sl) > WorldContact.K_WALL:
			sl = 0.0
		var a: float = WorldSlide.MU * WorldContact._brake(S, x0) + WorldSlide.KV * u + WorldSlide.GRAV * sl
		u = sqrt(maxf(WorldContact.K_STOP * WorldContact.K_STOP, u * u + 2.0 * a * e / tv))
		g1 = g0
	return u


## A low body's line past the striker: the flattest rise, from 2 degrees up, that first touches the ground line.past.lowClearBh away or more.
static func _pastDeg(S: SimState, M, hx: float, v: float) -> float:
	var clear: float = float(cfg().line.past.lowClearBh) * DirBands.BH
	var d: float = STEP_DEG
	while d < 45.0 and _touch(S, M, _line(d, hx), v, clear) >= 0.0:
		d += STEP_DEG
	return d


## How far along the ground (or the water) a body sent on this line at speed v first meets it, by the launch's own law; -1 past `reach`.
static func _touch(S: SimState, M, p: Dictionary, v: float, reach: float) -> float:
	var vx: float = float(p.ux) * v * WorldSlide.launchTravel(float(p.ux), float(p.uy))
	var vy: float = float(p.uy) * v
	var x: float = 0.0
	var y: float = M.y
	for q in range(MARCH_TICKS):
		vy -= 1000.0 * SimConst.DT
		vx *= SimDetMath.pow(0.55, SimConst.DT)
		x += vx * SimConst.DT
		y += vy * SimConst.DT
		if absf(x) > reach:
			return -1.0
		var at: float = SimWrap.wrap(M.x + x)
		if y <= maxf(WorldTerrain.groundY(S, at, M.z), WorldWater.surfaceAt(S, at)):
			return absf(x)
	return -1.0


## The least height a body sent on this line at speed v keeps over the ground (or the water) until it has gone `reach`, by the launch's own law, its last tick cut
## at `reach` itself: so it grows exactly as the body's own height does, whatever the ground. Under 0 when it's in the ground by then.
static func _clears(S: SimState, M, p: Dictionary, v: float, reach: float) -> float:
	var vx: float = float(p.ux) * v * WorldSlide.launchTravel(float(p.ux), float(p.uy))
	var vy: float = float(p.uy) * v
	var x: float = 0.0
	var y: float = M.y
	var least: float = INF
	for _q in range(MARCH_TICKS):
		vy -= 1000.0 * SimConst.DT
		vx *= SimDetMath.pow(0.55, SimConst.DT)
		var part: float = 1.0
		if absf(x + vx * SimConst.DT) > reach:
			part = (reach - absf(x)) / absf(vx * SimConst.DT)
		x += vx * SimConst.DT * part
		y += vy * SimConst.DT * part
		var at: float = SimWrap.wrap(M.x + x)
		least = minf(least, y - maxf(WorldTerrain.groundY(S, at, M.z), WorldWater.surfaceAt(S, at)))
		if part < 1.0:
			break
	return least


## The force that sends M on `plan` at speed v, whatever doLaunch multiplies it by.
static func forceFor(S: SimState, A, M, plan: Dictionary, v: float) -> float:
	var h: float = 1.0 if plan.has("id") else SimDetMath.hypot(float(plan.ux), float(plan.uy))   # (a set piece flies at the force it was aimed with)
	var m: float = (minf(1.0, h) if S.powerOn else h) * SimPower.fm(S, float(plan.get("fm", 1.0))) * SimForms.launchMul(S, A) * DirBrawl.planFresh(S, M, plan)
	return v / maxf(m, 1.0e-6)


## The up finish's speed for a blow of level lvl (Game Design: Pile-On's own UPPERCUT takes it, by its charge).
static func upSpeed(A, lvl: int) -> float:
	var c: Dictionary = cfg()
	return float(c.share[ROWS[row(3, 0, lvl)]][1]) * minf(SimPower.fullSpeed(A), float(c.fullMaxUp))


static func _remember(A, way: int) -> void:
	DirHorde._ts(A, F_L2, DirHorde._tg(A, F_L1))
	DirHorde._ts(A, F_L1, way)


# ------------------------------------------------------------------------------------------------------------------- into something

## The nearest set piece (launch.json setPieces) M can be sent into at this row's own speed, whose line leaves between lo and hi degrees, or {}.
## A building or a roof is World's own aim, which flies the arc; a mountainside is taken only where the arc meets rising ground. The plan has "id"
## (F_B). only: that one alone, planned again. A barred landmark is never in World's lists (RL-519).
static func _setPiece(S: SimState, A, M, r: int, lo: float, hi: float, hx: float, only: int = 0) -> Dictionary:
	var sp: Array = DirHorde.setPieces()
	var v: float = float(cfg().share[ROWS[r]][0]) * SimPower.fullSpeed(A)
	var tierF: float = SimForms.launchMul(S, A)
	var f: float = v / tierF
	var c: Array = []
	var face: float = A.face
	A.face = hx   # (the planner's cone reads the way the striker faces: the blow turns them to the body as it lands. Put back below)
	if only >= 0:
		var cone: float = float(DirLaunch.data().knockBack.get("wall", {}).get("wallCone", 0.0))
		var slope: float = DirLaunch._lineSlope(A, M)
		var fr = DirSwing.actualFrame(S)
		if sp.has("BUILDING SMASH"):
			for bi in (WorldBrunt.candidates(S, M, 1 if hx > 0.0 else -1) if only == 0 else [only - 1]):
				if only != 0 and not S.buildings[bi].alive:
					continue
				if only == 0 and cone > 0.0 and not DirLaunch._inConeDeg(cone, DirLaunch._coneAt(S, M, bi, hx, slope, fr)):
					continue
				var p = DirLaunch._byMeet(S, A, M, WorldBrunt.aim(S, A, M, S.buildings[bi], f, tierF, false))
				if p != null and float(p.ux) * hx > 0.0:
					c.append(p)
		if sp.has("ROOF SMASH") and WorldBrunt.roofOn() and only > 0:   # that house itself: the planner's offer stops at the first it reaches, which may be another
			var b1 = S.buildings[only - 1]
			var p1 = WorldBrunt.aimDown(S, A, M, b1, f, tierF) if b1.alive and SimWrap.sdx(M.x, b1.x) * hx >= 0.0 else null
			if p1 != null:
				c.append(p1)
		elif sp.has("ROOF SMASH") and WorldBrunt.roofOn():
			var rc: Array = []
			var dry: bool = DirLaunch.roofDry
			DirLaunch.roofDry = false
			DirLaunch._roofOffer(S, A, M, rc, f, tierF, hx, true, cone, slope, fr, 0.0)   # (the cone is the press's, as for a wall)
			DirLaunch.roofDry = dry
			c.append_array(rc)
	A.face = face
	var best: Dictionary = {}
	var near: float = INF
	for p in c:
		var t: float = float(p.brunt.hit.t)
		if t < near and _within(p, lo, hi):
			near = t
			best = p
			best.id = int(p.brunt.b) + 1
	if best.is_empty() and only <= 0 and sp.has("MOUNTAINSIDE"):
		var m: Dictionary = {"name": "MOUNTAINSIDE", "ux": hx, "uy": 0.05, "id": -1}
		if _within(m, lo, hi) and _mountain(S, M, m, v):
			best = m
	return best


static func _within(p: Dictionary, lo: float, hi: float) -> bool:
	var ax: float = absf(float(p.ux))
	var y: float = float(p.uy)
	var a: float = lo * SimMathx.PI / 180.0
	var b: float = hi * SimMathx.PI / 180.0
	return y * SimDetMath.cos(a) >= ax * SimDetMath.sin(a) and y * SimDetMath.cos(b) <= ax * SimDetMath.sin(b)


## The arc meets the mountains' own ground, rising against it by ricochet.json's least slope: a body sent there arrives.
static func _mountain(S: SimState, M, p: Dictionary, v: float) -> bool:
	var h: float = SimDetMath.hypot(float(p.ux), float(p.uy))
	var d: float = _touch(S, M, {"ux": float(p.ux) / h, "uy": float(p.uy) / h}, v, DirLaunch.MOUNTAIN_REACH * SimPower.distScale())
	if d < DirLaunch.MOUNTAIN_STEP:
		return false
	var hx: float = SimMathx.jsign(float(p.ux))
	var at: float = SimWrap.wrap(M.x + hx * d)
	if WorldBiomes.biomeAt(at) != "mountains":
		return false
	var rise: float = (WorldTerrain.groundY(S, SimWrap.wrap(at + hx * SimConst.COL), M.z) - WorldTerrain.groundY(S, SimWrap.wrap(at - hx * SimConst.COL), M.z)) / (2.0 * SimConst.COL)
	return rise >= SimJuggle._ricTan()
