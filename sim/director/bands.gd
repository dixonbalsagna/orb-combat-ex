class_name DirBands
## The ranged press (agency-pass.md section 1; docs/director/agency-slice-2.md and agency-slice-3.md): three bands by
## distance, the approach that comes before an exchange, and the far band's taunt and charge.
##  - A strike never exists at range: an exchange is planned only inside the close band.
##  - The exchange starts at the wind-up: a press from farther off starts only the attacker's own move, a lunge in the
##    mid band and a flight in the far band. The rival is free while it comes. When it ends the exchange is planned
##    from where both then stand and what the rival is then doing, exactly as a close press is.
##  - In the far band a tap is a taunt and a hold is a charge. The taunt is a challenge: the rival's attack press
##    while it plays answers it, and both rush and meet in the middle. A held light is a fast charge that stops, for
##    nothing, when the button is let go; a held heavy is slower, committed, and can earn a launch.
## None of it is an exchange: S.dirS.ex stays null. It lives in the fighter's director state (f.act.dirI:
## DirInterrupt.APPR_*, TAUNT_*) and in his rush. One approach at a time: while it is on, his own later presses wait as
## his links, the rival's press waits to be read at the engage, and only the rival's signature starts (it ends the
## approach). Numbers: data/director/interrupts.json `bands`. Nothing here runs in a profile without the perfect block.

const CLOSE: int = 0
const MID: int = 1
const FAR: int = 2
const NAMES: Array = ["close", "mid", "far"]
const BH: float = 75.0
const SLOPE_STEPS: Array = [1.0, 0.66, 0.4]   # shares of engageBh tried for the approach's end point on a slope
const CHARGE: int = 1 << 6    # APPR_REQ: the approach is a held charge
const MEET: int = 1 << 7      # APPR_REQ: the approach is the answer to a taunt: both rush to the middle
const CHARGED: int = 1 << 8   # APPR_REQ: ... and the rival was holding a heavy charge when he was met: he enters with an edge
const FREE: int = 1 << 9      # APPR_REQ: the free approach a deflect earned: no shot stops it (DirBlast.hit)
const SNAP: int = 1 << 10     # APPR_REQ: the approach is a snap, a press in the rival's gravity well (the well on; see the snap below)
const COMMIT: int = 1 << 11   # APPR_REQ: ... and a slip committed it: it flies on to its point and follows the rival no more
const PAYS: Array = ["half", "quarter", "eighth"]   # what an ignored far taunt pays: the first, the second, the third
# The AI's answer to a rival who is coming, or to his taunt (DirInterrupt.AI_REACT).
const R_NONE: int = 0
const R_GUARD: int = 1
const R_DODGE: int = 2
const R_LIGHT: int = 3
const R_HEAVY: int = 4


const HOLD: int = 1 << 12     # APPR_REQ: no approach: a press beside his rival, still held, waits to be told a flick from a hold (DirBrawl.holdRead)
const HOLD_MEET: int = 1 << 14   # APPR_REQ, with HOLD: the answer to the rival's taunt, still held (answerHold)
const HOLD_RET: int = 1 << 16    # APPR_REQ, with HOLD: a press meeting the rival on his way back from a send, still held (returnHold)
const HOLD_AT: int = 1 << 15     # APPR_REQ, with HOLD: its line is the tick in APPR_WIND, counted from his arrival (DirBrawl.holdAtArrival), not from the push
const LATE: int = 1 << 20     # APPR_REQ: a lunge over a building, each tick later than it was told (DirWalls._overPaced; five bits, only with walls.overPace on)
const SHUT: int = 1 << 26     # ... and its building takes too long to cross: it ends at the face
const HOLD_FU: int = 1 << 13  # APPR_REQ: ... and it's the free blow at a buried rival


static func data() -> Dictionary:
	return DirInterrupt.data().get("bands", {})


static func on() -> bool:
	return DirInterrupt.on() and data().get("enabled", false)


## True when a far press is a taunt or a charge (bands.taunt.enabled); off, a far press flies in on a tap.
static func farOn() -> bool:
	return on() and data().get("taunt", {}).get("enabled", false)


## The distance the bands are measured on: centre to centre, the shortest arc and the height together.
static func dist(a, b) -> float:
	if a.z != b.z and (a.zT != 0.0 or b.zT != 0.0):   # D1: in three axes. A home depth is set only with depth on; a flight into a building moves a fighter's depth with it off too, and that must read as it does today
		return SimDetMath.hypot(SimDetMath.hypot(SimWrap.sdx(a.x, b.x), b.y - a.y), b.z - a.z)
	return SimDetMath.hypot(SimWrap.sdx(a.x, b.x), b.y - a.y)


## The arrival (bands.arrive, off; Game Design's overnight ruling (c), docs/design/overnight-2026-11-08.md): LT's high speed eases into
## striking distance (engageBh, where an approach ends) over the last arrive.easeBh, never through it. Called from the free flight's step
## (SimDir.arrive) after his velocity is steered and before he moves: flying with the dash held, the part of his velocity that closes on his
## rival may close all the room down to the ease's edge, then easeK of what is left of the ease, and at least floorUnits (to the mark). At
## the mark it closes nothing. The rest of his velocity (up, down, past at another height) is his own.
static func arriveOn() -> bool:
	return on() and bool(data().get("arrive", {}).get("enabled", false))


## The slip (power.json dash.slip, Simulation's; only with it on): a dash let go before its underTicks eases to the slip's speed
## (SimPower.slipping), then free flight takes him on. Its carry eases into striking distance too, never through it: the brake's
## ticks, and after them any speed above his own flight's top (the plain flight a stick gives him, a diagonal's included). Plain
## flight is never faster than that, so it is untouched.
static var blindSlip: bool = false   # tests only: the slip's carry left unread
## The slip's hold (arrive.slipHoldTicks): one slot after DirPace's on f.act.dirI, the dash's press tick plus 1, written only with
## the slip on.
const AH_PRESS: int = 0
const AH_N: int = 1


static var _at_hb: int = -1
static func _hb() -> int:
	if _at_hb < 0:
		_at_hb = DirPace._b() + DirPace.PC_N
	return _at_hb


static func _hg(f) -> int:
	var i: int = _hb() + AH_PRESS
	return f.act.dirI[i] if i < f.act.dirI.size() else 0


static func _hs(f, v: int) -> void:
	DirPlane._size(f)
	if f.act.dirI.size() < _hb() + AH_N:
		f.act.dirI.resize(_hb() + AH_N)
	f.act.dirI[_hb() + AH_PRESS] = v


# ---------------------------------------------------------------- the snap (the gravity well: docs/director/snap-rules-spec.md)

## A press inside the rival's gravity well, or on its edge, snaps in: the middle band's approach at the well's speed (Game Design's S2
## ruling 1). Its rules (Research's three questions, Game Design 2026-12-01): it follows the rival at most snap.trackMax over its flight;
## a slip (his dodge, or LT pressed, while it flies) commits it; at the engage, a rival past engageBh + snap.missSlackBh is a miss; and
## with the stick held away a press in the well is the far tap and never turns him. All of it only with the well on (S.wellOn) and its
## snap (well.json snap.enabled): with the well off nothing here is read or written, and the bands are as they were.
## The snap's slots on f.act.dirI, after DirShotDodge's, written only while the snap is on, so a match without the well sizes and hashes
## the integers as before. On a snap's attacker: SN_AX, SN_AY where its end point was as it started moving (the anchor); SN_LX, SN_LY,
## SN_LZ where it aimed on the last tick (the commit flies on to it); all in sixteenths of a unit. SN_F: the flags below.
const SN_AX: int = 0
const SN_AY: int = 1
const SN_LX: int = 2
const SN_LY: int = 3
const SN_LZ: int = 4
const SN_F: int = 5
const SN_CT: int = 6     # after an escape miss: the tick his carry ends (0: none); Game Design 2026-12-03
const SN_CVX: int = 7    # ... the carry's velocity at its start, in sixteenths of a unit a second
const SN_CVY: int = 8
const SN_N: int = 9
const SNF_LT: int = 1     # on the attacker: the defender's LT was down when last read (an LT press is its edge: LT held from before is none)
const SNF_AWAY: int = 2   # on a taunter: his taunt began from a press held away inside the rival's well (snap-rules 2b)
const SNF_HOLD: int = 4   # ... and its held charge waits where he stands while the stick stays away
const SNF_ESC: int = 8    # on the attacker: the rival made a deliberate escape during this snap: flat out, or his flee run (Game Design 2026-12-02)
const SN_FX: float = 16.0


static var _at_sb: int = -1
static func _sb() -> int:
	if _at_sb < 0:
		_at_sb = DirShotDodge._b() + DirShotDodge.N
	return _at_sb


static func _sg(f, k: int) -> int:
	var i: int = _sb() + k
	return f.act.dirI[i] if i < f.act.dirI.size() else 0


static func _ss(f, k: int, v: int) -> void:
	DirPlane._size(f)
	if f.act.dirI.size() < _sb() + SN_N:
		f.act.dirI.resize(_sb() + SN_N)
	f.act.dirI[_sb() + k] = v


## The snap is on for this match: the well, and its snap (well.json snap.enabled).
## The rival o flies flat out (Game Design 2026-12-02, the snap's miss rate): free, in no rush of his own, faster than ai.json snapFlee
## times his plain flight (DirBrawl._flySpeed: his own speed, tier, legs and the sea, no stance, no dash). Pure.
static func fliesFlat(S: SimState, o) -> bool:
	return o.state == "free" and o.rush == null and SimDetMath.hypot(o.vx, o.vy) > float(DirAI.skill().snapFlee) * DirBrawl._flySpeed(S, o)


## A deliberate escape from a snap that isn't a slip (a dodge or LT's press commit it): flat out, or his flee run (the flee rules'
## turned back). A snap that misses him then is his escape, not a drift. Pure.
static func escaping(S: SimState, o) -> bool:
	return fliesFlat(S, o) or (S.fleeOn and o.fle != null and o.fle.back)


## Would a press A makes now (the intent i) snap at D? The well on, A's press plain (no LT, no blast) and the press's band the
## middle band (wellBand). A press the computer means to hold into a charge snaps there too: inside the well it isn't the far
## band's tap. Pure: a counter-rush (DirRecoil.counter, DirWallKick.rushBlow) is begin's to read, as those reads spend it. The
## computer reads this on its attack beat.
static func snapWould(S: SimState, A, D, i: SimIntent) -> bool:
	return snapOn(S) and A.wel != null and i.mode != 1 and (i.stanceMask & DirZip.LT) == 0 and wellBand(S, A, D) == MID


## The computer doesn't snap at a rival flying flat out (Game Design 2026-12-02): its press goes in with LT, the flight strike (or
## the zip), when it can pay for one in range; else it presses nothing this beat and follows him flat out.
static func aiNoSnap(S: SimState, f, o, i: SimIntent) -> void:
	var fly: bool = DirZip.aiInstead(S, f, o, i)
	SimEvents.feed(S, f.name + " WON'T SNAP", o.name + " is flying flat out: " + ("it goes in with LT" if fly else "it follows him flat out"))
	if fly:
		return
	i.light = false
	i.heavy = false
	i.lightHeld = false
	i.heavyHeld = false
	i.dash = true
	var d: float = SimWrap.sdx(f.x, o.x)
	i.mx = SimMathx.jsign(d) if d != 0.0 else 1.0


static func snapOn(S: SimState) -> bool:
	return S.wellOn and bool(SimWell.cfg().get("snap", {}).get("enabled", false))


## The band with the well (S2's shape; docs/sim/well-api.md): outside the close band, the middle if A stands inside D's well or on its
## edge (his zone against it, written once a tick; read straight from the distance before the first write), else the far. With the snap
## off it is the band. The flight a press starts (begin) and grabCharge's crouch read this; a press reads pressBand, which adds the stick.
static func wellBand(S: SimState, A, D) -> int:
	var b: int = band(A, D)
	if b == CLOSE or D == null or A.wel == null or not snapOn(S):
		return b
	var z: int = A.wel.zone
	if z < 0:
		z = SimWell.zoneNow(S, A, D)
	return MID if z <= SimWell.EDGE else FAR


## The band a press is read in (snap-rules 2): the well's, except that with A's stick held away from D (SimWell.heldAway, the same
## holding away the walk-out reads) a press inside the well or on its edge is the far tap. It doesn't snap, and it doesn't turn him.
static func pressBand(S: SimState, A, D) -> int:
	var b: int = wellBand(S, A, D)
	return FAR if (b == MID and heldAwayIn(S, A, D)) else b


## A stands inside D's well or on its edge with his stick held away from him. False with the snap off.
static func heldAwayIn(S: SimState, A, D) -> bool:
	return snapOn(S) and D != null and A.wel != null and band(A, D) != CLOSE and wellBand(S, A, D) == MID and SimWell.heldAway(A, D)


## LT down: the stance mask's manoeuvre bit (a player's dodge control sets it as it goes down).
static func _ltDown(f) -> bool:
	return f.input != null and (int(f.input.stanceMask) & SimStance.MANOEUVRE) != 0


## Reads the defender's LT for A's snap, from its press through its crouch and flight: true on the tick it goes down.
static func _ltPress(A, D) -> bool:
	var fl: int = _sg(A, SN_F)
	var lt: bool = _ltDown(D)
	if lt != ((fl & SNF_LT) != 0):
		_ss(A, SN_F, (fl & ~SNF_LT) | (SNF_LT if lt else 0))
	return lt and (fl & SNF_LT) == 0


static func _snapAim(A, x: float, y: float, z: float) -> void:
	_ss(A, SN_LX, roundi(x * SN_FX))
	_ss(A, SN_LY, roundi(y * SN_FX))
	_ss(A, SN_LZ, roundi(z * SN_FX))


## The snap starts moving (its rush, after the crouch): where its end point is now is its anchor, and its first aim.
static func _snapAnchor(A, D) -> void:
	if A.rush == null or D == null:
		return
	var x: float = SimWrap.wrap(D.x + A.rush.off)
	_ss(A, SN_AX, roundi(x * SN_FX))
	_ss(A, SN_AY, roundi(D.y * SN_FX))
	_snapAim(A, x, D.y, D.z + A.rush.offZ)


## Once a live tick while A's snap flies, after its crouch and before its engage. A slip commits it. Otherwise it follows D as any
## approach does, but its end point never drifts more than snap.trackMax from the anchor, measured as a length (the shortest arc
## along the street, the height plainly), so a diagonal drift isn't allowed more than a straight one. While the cap holds it, the
## rush flies to the capped point.
static func _snapTick(S: SimState, A, req: int) -> void:
	var D = DirBrawl.rivalOf(S, A)
	if D == null or A.rush == null:
		return
	if escaping(S, D):
		_ss(A, SN_F, _sg(A, SN_F) | SNF_ESC)   # his deliberate escape: a miss now is his, not a drift
	var lt: bool = _ltPress(A, D)
	if (req & COMMIT) != 0:
		return   # committed: it flies on to its point
	if lt or D.act.dodgeTick == S.tick:
		snapCommit(S, A, D, "LT" if lt else "his dodge")
		return
	var point: bool = A.rush.tgt == null
	var first: bool = S.fighters.find(A) < S.fighters.find(D)   # he moves first in the tick: his rush steps before the rival does
	var lead: float = D.vx * SimConst.DT if ((first or point) and D.rush == null and D.state == "free") else 0.0
	var side: float = SimDamage.jor(SimMathx.jsign(SimWrap.sdx(D.x, A.x)), SimMathx.jsign(A.rush.off))   # his own side of the rival, as it now is
	var off: float = _endOff(S, D, side) + lead
	A.rush.off = off
	var ax: float = float(_sg(A, SN_AX)) / SN_FX
	var ay: float = float(_sg(A, SN_AY)) / SN_FX
	var dx: float = SimWrap.sdx(ax, D.x + off)
	var dy: float = D.y - ay
	var dr: float = SimDetMath.hypot(dx, dy)
	var cap: float = float(SimWell.cfg().snap.trackMax) * BH
	if dr <= cap and not point:
		_snapAim(A, SimWrap.wrap(D.x + off), D.y, D.z + A.rush.offZ)
		return   # inside the cap: it follows him
	if not point and DirWalls.pacesOver(S) and DirWalls.onWay(S, A):
		_snapAim(A, SimWrap.wrap(D.x + off), D.y, D.z + A.rush.offZ)
		return   # over a house it follows them past the cap, until its ticks are up (docs/design/lunge-over-a-house.md; DirWalls._overPaced ends it). A slip still commits it
	var k: float = minf(1.0, cap / maxf(dr, 0.001))
	if not point:
		A.rush.tgt = null
		SimEvents.feed(S, A.name + " SNAP CAPPED", D.name + " has drifted " + SimMathx.fixed(dr / BH, 1) + " bh from where it aimed: it follows him no more than " + SimMathx.fixed(float(SimWell.cfg().snap.trackMax), 1) + " bh")
	A.rush.px = SimWrap.wrap(ax + dx * k)
	A.rush.py = ay + dy * k
	A.rush.pz = D.z + A.rush.offZ
	_snapAim(A, A.rush.px, A.rush.py, A.rush.pz)


## A slip commits A's snap (snap-rules 1): D's dodge, or his LT pressed, while it flies. It flies on to the point it last aimed at and
## follows him no more. One-way.
static func snapCommit(S: SimState, A, D, how: String) -> void:
	DirInterrupt.si(A, DirInterrupt.APPR_REQ, DirInterrupt.gi(A, DirInterrupt.APPR_REQ) | COMMIT)
	A.rush.tgt = null
	A.rush.px = float(_sg(A, SN_LX)) / SN_FX
	A.rush.py = float(_sg(A, SN_LY)) / SN_FX
	A.rush.pz = float(_sg(A, SN_LZ)) / SN_FX
	SimEvents.feed(S, A.name + " SNAP COMMITTED", D.name + " slipped it with " + how + ": it flies on to where it aimed and follows him no more")


## The engage of a snap (snap-rules 1, Game Design 2026-12-01): a rival further than engageBh + snap.missSlackBh is a miss. No exchange
## starts: the approach drops, with the feed's line and the snap_miss cue (an overshoot and a brake, read on the attacker's own body;
## its text "commit" or "drift", its target the rival's slot, its amount the distance in bh). No punish window. True when it missed.
static func _snapMissed(S: SimState, A, req: int) -> bool:
	var D = DirBrawl.rivalOf(S, A)
	if D == null:
		return false
	var d: float = dist(A, D)
	var lim: float = (float(data().engageBh) + float(SimWell.cfg().snap.missSlackBh)) * BH
	if d <= lim:
		return false
	DirBrawl.gcMissed(S, A, "dodged" if (req & COMMIT) != 0 else "reach")   # a charge let go on this snap met nothing: he slipped it, or he's out of its reach (QA's "on the way" fault, stick, seed 38)
	DirBrawl.gcLanded(A)
	drop(S, A, "the snap missed: " + D.name + " is " + SimMathx.fixed(d / BH, 1) + " bh away, past " + SimMathx.fixed(lim / BH, 1) + ("; he slipped it" if (req & COMMIT) != 0 else ("; he escaped it, flat out or on a run" if (_sg(A, SN_F) & SNF_ESC) != 0 else "; he drifted past what it follows")))
	SimFx.cue(S, A, "snap_miss", "commit" if (req & COMMIT) != 0 else ("escape" if (_sg(A, SN_F) & SNF_ESC) != 0 else "drift"), "")
	var e = S.out.fx[S.out.fx.size() - 1]
	e.target = float(S.fighters.find(D))
	e.amount = d / BH
	if (req & COMMIT) == 0 and (_sg(A, SN_F) & SNF_ESC) != 0:
		_carryStart(S, A, D)
	return true


## A lunge over a house whose rival got away (docs/design/lunge-over-a-house.md, 2): the blow is thrown toward them where the attacker is, over the house if it's still under, and the
## attacker carries on after them as an escaped snap does, easing off over bands.escapeCarry.ticks, any input taking over.
static func overMissed(S: SimState, A, over: bool) -> void:
	var req: int = DirInterrupt.gi(A, DirInterrupt.APPR_REQ)
	var D = A.rush.tgt if A.rush.tgt != null else DirBrawl.rivalOf(S, A)
	DirBrawl.gcMissed(S, A)
	DirBrawl.gcLanded(A)
	drop(S, A, D.name + " got away over the house, " + SimMathx.fixed(dist(A, D) / BH, 1) + " bh off")
	DirBrawl.lungeMiss(S, A, D, req & 3)
	_carryStart(S, A, D)
	if over:
		_ss(A, SN_CVY, maxi(0, _sg(A, SN_CVY)))   # not down into the roof


## An escape miss carries him on (Game Design 2026-12-03): no exchange and no second catch, but he keeps the snap's speed after the
## fleeing rival for bands.escapeCarry.ticks, easing off to nothing, as main's pursuit kept the attacker chasing a target that slipped
## away. It's momentum, not a lock: _carryTick hands it to his own flight on the first tick he gives any input. Drift and commit
## misses keep the brake.
static func _carryStart(S: SimState, A, D) -> void:
	var n: int = int(data().get("escapeCarry", {}).get("ticks", 0))
	if n <= 0:
		return
	var sw: Dictionary = SimWell.cfg().snap
	var sp: float = maxf(float(sw.floorSpeed), SimPower.flatFor(S, A))   # the snap's own speed (begin)
	var dx: float = SimWrap.sdx(A.x, D.x)
	var dy: float = D.y - A.y
	var dd: float = maxf(SimDetMath.hypot(dx, dy), 0.001)
	_ss(A, SN_CVX, int(roundf(sp * dx / dd * SN_FX)))
	_ss(A, SN_CVY, int(roundf(sp * dy / dd * SN_FX)))
	_ss(A, SN_CT, S.tick + n)
	SimEvents.feed(S, A.name + " CARRIES ON", "after " + D.name + " at the snap's speed, easing off over " + str(n) + " ticks, unless he takes over")


## Any input of his this tick (Game Design: his stick and LT stay live from the first tick): the stick off rest, a held stance or
## trigger (LT, guard, sprint, power, the dash, a charge), or a fresh press. A button held from the snap's own press is none.
static func _carryInput(i: SimIntent) -> bool:
	return i.mx != 0.0 or i.my != 0.0 or i.stanceMask != 0 or i.guard or i.guardPress or i.dodge or i.dodgeHeld or i.sprint or i.power or i.powerPress or i.dash or i.charge or i.light or i.heavy or i.sig or i.context or i.transform or i.rsStart or i.brace


## The carry's tick, inside his own free step after the stick has steered him (SimFighter.stepFighter, through SimDir.arrive): with no
## input his velocity is the carry's, eased from the whole of it on its first tick toward nothing on its last; any input ends it at
## once and leaves this tick's steering as it is: LT flies on, the stick away or let back to rest brakes, as his own flight does.
static func _carryTick(S: SimState, f) -> void:
	if not _carryWatch(S, f):
		return
	var k: float = float(_sg(f, SN_CT) - S.tick) / float(maxi(1, int(data().escapeCarry.ticks)))
	f.vx = float(_sg(f, SN_CVX)) / SN_FX * k
	f.vy = float(_sg(f, SN_CVY)) / SN_FX * k


## Whether f's carry still runs this tick. It ends, once and for good, when its ticks are up, or the first tick he gives any input or
## isn't in his own free flight (a charge, a rush, a hit): read in his step (_carryTick) and again in the bands' tick, so a tick his
## free step skips still ends it.
static func _carryWatch(S: SimState, f) -> bool:
	var end: int = _sg(f, SN_CT)
	if end <= 0:
		return false
	var left: int = end - S.tick
	if left > 0 and f.state == "free" and f.rush == null and f.input != null and not _carryInput(f.input):
		return true
	_ss(f, SN_CT, 0)
	if left > 0:
		SimEvents.feed(S, f.name + " TAKES OVER", ("his own flight from here, " if f.state == "free" and f.rush == null else "the carry ends (" + String(f.state) + "), ") + str(left) + " ticks before its end")
	return false


## The held charge that waits where he stands (snap-rules 2b, Game Design 2026-12-01): his taunt began from a press held away inside
## the rival's well, and was held into a charge with the stick still away. It flies in (the charge's own flight, which turns him) on the
## first tick the stick is at rest or toward him with the button still down; let go first, it ends for nothing. With grabCharge on or
## off alike: grabCharge's charge in place is B's or the stick's, and a taunt's hold is X's or Y's.
static func _holdTick(S: SimState, f) -> void:
	var fl: int = _sg(f, SN_F)
	if (fl & SNF_HOLD) == 0:
		return
	var o = DirBrawl.rivalOf(S, f)
	var req: int = DirInterrupt.gi(f, DirInterrupt.APPR_REQ)
	var w: int = req & 3
	if o == null or S.game.ko != null or DirBrawl.exOf(S) != null or f.state != "free" or f.stunTicks > 0 or pending(f) or taunting(f):
		_ss(f, SN_F, fl & ~SNF_HOLD)
		SimEvents.feed(S, f.name + " CHARGE IN PLACE ENDS", "something else took him")
		return
	var held: bool = f.input.heavyHeld if w == SimAct.HEAVY else f.input.lightHeld
	if w == SimAct.HEAVY and DirBlast.padAnswers(f) and DirBrawl.bigLunge(f, DirInterrupt.gi(f, DirInterrupt.APPR_TICK)):
		held = f.input.sigHeld   # B's press, as _tauntTick reads it: it's B that's down, not Y
	if not held:
		_ss(f, SN_F, fl & ~SNF_HOLD)
		SimFx.cue(S, f, "charge_feint", "", "")
		SimEvents.feed(S, f.name + " LETS THE CHARGE GO", "held away, it never flew: it costs nothing")
		return
	if SimWell.heldAway(f, o) or who(S) >= 0 or o.state == "launched" or o.state == "locked" or o.hidden:
		return   # it waits where he stands
	_ss(f, SN_F, fl & ~SNF_HOLD)
	begin(S, f, o, w, ((req >> 2) & 3) - 1, DirInterrupt.gi(f, DirInterrupt.APPR_TICK), 0, true)   # the stick came back: it flies in


## press.padAnswers: whether A steers away from D, in his well or beyond it, so the right stick mustn't fly him there.
static func steersAway(S: SimState, A, D) -> bool:
	return snapOn(S) and D != null and A.wel != null and SimWell.heldAway(A, D)


## The director's own charges (docs/sim/well-api.md, SimWell.charged): his well swells while he holds one, as for a power-up or a beam's
## gather. They are B's hold (grabCharge's charge in place, the brawl's heavy wound past its wind-up, the held charge above) and a stick
## strike held past its dwell. Once a live tick, with the well on.
static func _charges(S: SimState) -> void:
	for f in S.fighters:
		if f.wel == null:
			continue
		var chg: int = DirBrawl._g(f, DirBrawl.CHG)
		if DirBrawl.inPlace(f) or chg == 1 or chg == 2 or (_sg(f, SN_F) & SNF_HOLD) != 0 or DirStick.chargedAt(S, f):
			SimWell.charged(f)


## With the slip on: notes the dash's press (its first held tick: SimPower.slip has counted it as 1), and says the hold is on (the
## press was less than slipHoldTicks ago).
static func slipHold(S: SimState, f) -> bool:
	if not S.slipOn or blindSlip:
		return false
	if f.input.dash and f.dashT == 1:
		_hs(f, S.tick + 1)
	var at: int = _hg(f) - 1
	return at >= 0 and S.tick - at < int(data().arrive.get("slipHoldTicks", 0))


static func slipCarry(S: SimState, f) -> bool:
	if not S.slipOn or blindSlip:
		return false
	var own: float = SimFighter.flightSpeed(S, f, false) * maxf(1.0, SimDetMath.hypot(f.input.mx, 0.85 * f.input.my))
	return SimPower.slipping(f) or SimDetMath.hypot(f.vx, f.vy) > own + 1.0


static func arrive(S: SimState, f, dt: float) -> void:
	if S.wellOn or DirWalls.pacesOver(S):
		_carryTick(S, f)   # an escape miss's carry, before the arrival reads his flight (its own switch, the well's)
	if not arriveOn() or f.state != "free" or f.rush != null or f.input == null or dt <= 0.0:
		return
	if S.hordeOn and f.hd.kind != 0:
		return   # the horde: the pack's own play steps it in to its 1.5 bh reach; the dash's ease would hold it at engageBh (2.5 bh)
	var hold: bool = slipHold(S, f)   # (it notes the press, so it is asked first)
	if not f.input.dash and not hold and not slipCarry(S, f):
		return   # neither the dash held nor its slip's carry: his own flight
	var o = DirBrawl.rivalOf(S, f)
	if o == null or o == f:
		return
	if S.hordeOn and DirOpenHand.past(S, f, o):
		return   # the one they just let go of from a grab: that never stops them (Orb, 26 December); toward everybody else it eases as ever
	var c: Dictionary = data().arrive
	var dx: float = SimWrap.sdx(f.x, o.x)
	var dy: float = o.y - f.y
	var d: float = SimDetMath.hypot(dx, dy)
	if d < 0.001:
		return
	var ux: float = dx / d
	var uy: float = dy / d
	var vc: float = f.vx * ux + f.vy * uy   # how fast he closes on him
	if vc <= 0.0:
		return
	var ease: float = float(c.get("easeBh", 1.5)) * BH
	var room: float = maxf(0.0, d - float(data().engageBh) * BH)
	var step: float = maxf(0.0, room - ease) + float(c.get("easeK", 0.5)) * minf(room, ease)
	step = minf(room, maxf(step, float(c.get("floorUnits", 4.0))))
	var cut: float = vc - step / dt
	if cut > 0.0:
		# Only speed taken away (Game Design, rulings-2026-12-02.md 1, window 5): removing the closing part of a diagonal dash used to
		# leave more on the other axis than the stick asked for (a dash up and across at a rival below climbed 3,127 a second against
		# the stick's 2,507). Each axis now ends between nothing and what his own flight gave it this tick, never turned round.
		var vx0: float = f.vx
		var vy0: float = f.vy
		f.vx = _shrink(vx0 - cut * ux, vx0)
		f.vy = _shrink(vy0 - cut * uy, vy0)


## v held between 0 and was: no faster on its axis than it was, and not turned round. Pure.
static func _shrink(v: float, was: float) -> float:
	return clampf(v, minf(0.0, was), maxf(0.0, was))


## The band a press by a on b falls in now. It is held state (both fighters carry it), set once a live tick with
## hysteresisBh across each edge, so a pair hovering on a line does not flip between bands. Before the first tick of
## a match it is read straight from the distance.
static func band(a, b) -> int:
	var st: int = DirInterrupt.gi(a, DirInterrupt.BAND)
	return st - 1 if st > 0 else _bandAt(dist(a, b), -1)


## The band at distance d for a pair now in band cur (-1: none yet). An edge is crossed only half the hysteresis
## beyond it: going out it sits further out, coming in it sits further in.
static func _bandAt(d: float, cur: int) -> int:
	var c: Dictionary = data()
	var h: float = float(c.get("hysteresisBh", 0.0)) * BH * 0.5 if cur >= 0 else 0.0
	var e0: float = float(c.closeBh) * BH + (h if cur == CLOSE else -h)
	var e1: float = float(c.midBh) * BH + (h if cur <= MID else -h)
	return CLOSE if d <= e0 else (MID if d <= e1 else FAR)


static func _bandTick(S: SimState) -> void:
	if S.hordeOn:   # the horde: each body's band is to its own mark
		for f in S.fighters:
			if not f.out:
				DirInterrupt.si(f, DirInterrupt.BAND, _bandAt(dist(f, DirBrawl.rivalOf(S, f)), DirInterrupt.gi(f, DirInterrupt.BAND) - 1) + 1)
		return
	var a = S.fighters[0]
	var b = S.fighters[1]
	var nb: int = _bandAt(dist(a, b), DirInterrupt.gi(a, DirInterrupt.BAND) - 1)
	DirInterrupt.si(a, DirInterrupt.BAND, nb + 1)
	DirInterrupt.si(b, DirInterrupt.BAND, nb + 1)


static func pending(f) -> bool:
	return DirInterrupt.gi(f, DirInterrupt.APPR_LEFT) > 0


## True while f's far taunt plays (and his hold may still become a charge).
static func taunting(f) -> bool:
	return DirInterrupt.gi(f, DirInterrupt.TAUNT_AGE) > 0


## True when f's next ignored far taunt would pay nothing (the guard against farming).
static func tauntSpent(f) -> bool:
	return DirInterrupt.gi(f, DirInterrupt.TAUNT_N) >= PAYS.size()


## The slot whose approach is on, or -1.
static func who(S: SimState) -> int:
	for k in range(S.fighters.size()):
		if pending(S.fighters[k]):
			return k
	return -1


static func _weightName(weight: int) -> String:
	return "heavy" if weight == SimAct.HEAVY else "light"


## A's press from outside the close band: his move toward D starts and nothing else is decided. It ends engageBh from
## D, on A's own side and at D's height, after the band's ticks: the lunge's, the far flight's, or the charge's for
## his weight. opn is the opening the press held (a riposte, a reversal, a punish): it is kept for the engage.
static func begin(S: SimState, A, D, weight: int, entry: int, pressTick: int, opn: int = 0, charge: bool = false, flight: Dictionary = {}, noCrouch: bool = false) -> void:
	var c: Dictionary = data()
	var d: float = dist(A, D)
	var b: int = wellBand(S, A, D)   # (the gravity well: inside it the middle band reaches as far as the well and its edge)
	var eng: float = float(c.engageBh) * BH
	var m: Dictionary = c.lunge
	# The stick's own flick or hold from far, where the press would have opened a taunt. A chase of his own (pursuit, his
	# recoil or wall kick, a follow) flies as it did, and a punish or a riposte (opn) keeps its own way in.
	var rs: bool = b == FAR and opn == 0 and not charge and not noCrouch and DirStick.asking and DirBlast.padAnswers(A) and not (DirBrawl.pursues(S, A, D) or DirRecoil.due(S, A) or DirWallKick.due(S, A) or DirFollow.due(S, A))
	if b == FAR:
		m = c.charge.light if rs else (c.charge[_weightName(weight)] if charge else c.far[_weightName(weight)])
		if noCrouch and flight.is_empty() and DirBlast.padAnswers(A):
			m = c.charge.heavy   # a charge in place let go from far flies at the held heavy's speed
	# The stick's charge in place, let go: it arrives as a heavy does, so its strike reads it (DirStick.overlay) wherever the
	# rival has got to by then. As a light it landed as a tap from far or up close, and said "late".
	if noCrouch and DirStick.pending(A) and DirBlast.padAnswers(A):
		weight = SimAct.HEAVY
	var cr: bool = not charge and (DirRecoil.counter(S, A) or DirWallKick.rushBlow(S, A))   # out of his recoil flip (or his wall kick's push toward the rival, 5c): the counter-rush, at its own speed
	if cr:
		m = DirRecoil.cfg().counterRush
	if not flight.is_empty():
		m = flight   # grabCharge R4: a charge in place let go full flies over its own keys
	var n: int = clampi(int(ceil(maxf(0.0, d - eng) / float(m.speed) * DirData.TICKS_PER_SEC)), int(m.minTicks), int(m.maxTicks))
	var snap: bool = b == MID and not charge and not cr and flight.is_empty() and A.wel != null and snapOn(S)
	if snap:
		# The snap (the gravity well; Game Design's S2 ruling 1): the middle band's approach at the faster of the lunge's floorSpeed and
		# flat out for his level, with no 20-tick ceiling, but never more than maxStepBh a tick. At tier 1 it is today's lunge.
		var sw: Dictionary = SimWell.cfg().snap
		var sp: float = maxf(float(sw.floorSpeed), SimPower.flatFor(S, A))
		n = maxi(int(m.minTicks), int(ceil(maxf(0.0, d - eng) / sp * DirData.TICKS_PER_SEC)))
		n = maxi(n, int(ceil(maxf(0.0, d - eng) / (float(sw.maxStepBh) * BH))))
	# The mid-band lunge winds up before it moves (melee-press-feel.md section 2b): a crouch the defender can read.
	var wind: int = int(c.lunge.get("windupTicks", {}).get("light" if DirStick.pending(A) else _weightName(weight), 0)) if ((b == MID or rs) and not charge and not cr and not noCrouch) else 0   # (the counter-rush has no crouch; nor a charge in place's release)
	if b == MID and weight == SimAct.HEAVY and not charge and not cr and not noCrouch and bool(DirInterrupt.gcCharge().get("heavyWindOnArrival", false)) and DirBrawl.bigLunge(A, pressTick):
		DirBrawl._gcS(A, DirBrawl.GC_LM, pressTick + 1)   # grabCharge R7: its wind-up starts as it arrives (DirBrawl.begin)
	var ret: bool = DirBrawl.returning(S, A) and not cr
	if ret:
		# His approach back from a send (bands.return): long enough to read, and a crouch before it moves.
		var rc: Dictionary = c.get("return", {})
		n = maxi(n, int(rc.get("minTicks", 40)))
		wind = maxi(wind, int(rc.get("windTicks", 10)))
	var shut: bool = false
	if DirWalls.pacesOver(S):   # a building on the way: the ticks its crossing takes, counted now, so what is told below is the true arrival
		var ox: float = SimWrap.wrap(D.x + _endOff(S, D, SimMathx.jsign(DirMelee.sideOff(A, D, eng, "own"))))
		var over: int = DirWalls.overTicks(S, A, A.x, A.y, ox, D.y, A.x, A.y)
		shut = over > DirWalls.overMost(n - 1)
		n = DirWalls.faceTicks(S, A, ox, D.y) + 1 if shut else maxi(n, over + 1)
	A.state = "free"
	A.hideT = 0.0
	A.face = SimDamage.jor(SimMathx.jsign(SimWrap.sdx(A.x, D.x)), A.face)
	A.rush = null
	A.breathT = S.T   # an attack of his own, from its tell: his second breath waits again (SimWounds.step; spec-wounds.md section 1c)
	if wind == 0:
		_startRush(S, A, D, n)
	DirInterrupt.si(A, DirInterrupt.TAUNT_AGE, 0)
	DirInterrupt.si(A, DirInterrupt.APPR_WIND, wind)
	DirInterrupt.si(A, DirInterrupt.APPR_LEFT, wind + n)
	var free: bool = S.tick < DirInterrupt.gi(A, DirInterrupt.FREE_UNTIL)   # a deflect's free approach: this charge or lunge uses it
	if free:
		DirInterrupt.si(A, DirInterrupt.FREE_UNTIL, 0)
	DirInterrupt.si(A, DirInterrupt.APPR_REQ, weight | ((entry + 1) << 2) | (opn << 4) | (CHARGE if charge else 0) | (FREE if free else 0) | (SNAP if snap else 0) | (SHUT if shut else 0))
	DirInterrupt.si(A, DirInterrupt.APPR_TICK, pressTick)
	DirBrawl.notePress(A, pressTick)   # (the stick's push it came from, for section 7's "still held")
	if snap:
		_ss(A, SN_F, (SNF_LT if _ltDown(D) else 0) | (SNF_ESC if escaping(S, D) else 0))   # LT held as he presses is no slip; flat out or on a run already, his escape
		if wind == 0:
			_snapAnchor(A, D)
	SimFx.rush(S, A, D, S.tick + wind + n)
	if rs:
		_startCue(S, A, D, "charge_light", "charge", wind, n)
	elif charge or b == MID:
		_startCue(S, A, D, ("charge_" if charge else "lunge_") + _weightName(weight), "charge" if charge else "lunge", wind, n)
		if snap:
			S.out.fx[S.out.fx.size() - 1].source = "snap"   # Animation's dart (docs/animation/snap-poses.md); the cue is otherwise the lunge's
	if ret:
		_startCue(S, A, D, "return", "charge" if charge else ("lunge" if b == MID else "far"), wind, n)   # for Camera to catch him, and VFX and Animation to show him coming
	var what: String = ": CHARGES" if charge else (": LUNGE" if b == MID else ": FLIES IN")
	SimEvents.feed(S, A.name + " " + String(DirExchange.KIND[weight]).to_upper() + what, NAMES[b] + " band, " + SimMathx.jstr(SimMathx.jround(d / BH)) + " bh; " + ("he winds up for " + str(wind) + " ticks; " if wind > 0 else "") + "the exchange starts at the wind-up, in " + str(wind + n) + " ticks")
	if snap:
		SimEvents.feed(S, A.name + " SNAP", SimMathx.jstr(SimMathx.jround(d / BH)) + " bh into a well of " + SimMathx.jstr(SimMathx.jround(float(D.wel.r) / BH)) + " bh, in " + str(wind + n) + " ticks")
	_aiChoose(S, D, wind + n)


## A press beside his rival that would start a planned exchange, and is still held: it waits here, where the middle band's crouch waits, for at most the crouch's ticks (_holdRead). Its opening counts from the push, as an approach's does.
static func hold(S: SimState, A, D, weight: int, entry: int, pressTick: int, opn: int, fu: bool) -> void:
	A.state = "free"
	A.hideT = 0.0
	A.face = SimDamage.jor(SimMathx.jsign(SimWrap.sdx(A.x, D.x)), A.face)
	A.rush = null
	DirInterrupt.si(A, DirInterrupt.TAUNT_AGE, 0)
	DirInterrupt.si(A, DirInterrupt.APPR_WIND, 1)
	DirInterrupt.si(A, DirInterrupt.APPR_LEFT, 2)
	DirInterrupt.si(A, DirInterrupt.APPR_REQ, weight | ((entry + 1) << 2) | (opn << 4) | HOLD | (HOLD_FU if fu else 0))
	DirInterrupt.si(A, DirInterrupt.APPR_TICK, pressTick)
	DirBrawl.notePress(A, pressTick)   # (the stick's push it came from, for section 7's "still held")
	if opn != 0:
		DirInterrupt.si(A, DirInterrupt.OPEN_UNTIL, 0)
	SimEvents.feed(S, A.name + " " + String(DirExchange.KIND[weight]).to_upper() + ": HELD", "a flick or a hold? the exchange waits for the release, or he plants")


## ... each live tick of it. True when it's over: the exchange has started, or he's planted.
static func _holdRead(S: SimState, f, req: int) -> bool:
	if (req & HOLD_RET) != 0:
		return _returnRead(S, f, req)
	if (req & HOLD_MEET) != 0:
		return _answerRead(S, f, req)
	var o = DirBrawl.rivalOf(S, f)
	var pt: int = DirInterrupt.gi(f, DirInterrupt.APPR_TICK)
	var fu: bool = (req & HOLD_FU) != 0
	f.vx = 0.0
	f.vy = 0.0
	if fu and DirBury.buried(o):   # the free blow's window stands still while his press is read: a flick never loses it to the wait
		DirInterrupt.si(o, DirInterrupt.BURY_N, DirBury.since(o) - 1)
		o.embedT += 1
	var h: int = DirBrawl.holdRead(S, f, o, DirExchange.KIND[req & 3], pt, (req >> 4) & 3, fu, DirInterrupt.gi(f, DirInterrupt.APPR_WIND) if (req & HOLD_AT) != 0 else -1)
	if h == 1:
		return false
	if h == 2 and DirBrawl.plantClose(S, f, pt):
		DirInterrupt.si(f, DirInterrupt.APPR_LEFT, 0)
		DirInterrupt.si(f, DirInterrupt.APPR_WIND, 0)
		return true
	if DirStick.pending(f) and f.input != null and f.input.rsHeld:
		DirStick.plantIn(f)   # an ordinary brawl after all, and the hold goes on in it: its wind-up counts from the push
	DirInterrupt.si(f, DirInterrupt.APPR_LEFT, 0)
	DirInterrupt.si(f, DirInterrupt.APPR_WIND, 0)
	DirExchange.planFu = fu
	_engage(S, f)
	DirExchange.planFu = false
	return true


## ... a hold that arrived by a flight in (DirBrawl.holdAtArrival): its line is `lineAt`, a tick counted from the arrival.
static func holdFrom(f, lineAt: int) -> void:
	DirInterrupt.si(f, DirInterrupt.APPR_REQ, DirInterrupt.gi(f, DirInterrupt.APPR_REQ) | HOLD_AT)
	DirInterrupt.si(f, DirInterrupt.APPR_WIND, lineAt)


## R's press answering T's taunt, a stick or a B still held, with grabCharge on (Game Design, rulings-2026-12-13.md section 7, 15 December):
## it waits where he stands for the line between a flick and a hold (_answerRead), with T's taunt kept open meanwhile. True when it waits.
static func answerHold(S: SimState, R, T, weight: int, entry: int, pressTick: int) -> bool:
	if not DirInterrupt.grabChargeOn() or DirBrawl.pressHeld(S, R, pressTick, weight) == 0:
		return false
	hold(S, R, T, weight, entry, pressTick, 0, false)
	DirInterrupt.si(R, DirInterrupt.APPR_REQ, DirInterrupt.gi(R, DirInterrupt.APPR_REQ) | HOLD_MEET)
	return true


## ... each live tick of it. Let go inside the line (the stick's dwell, B the lunge's crouch), the challenge is answered now, counted from the push,
## even if the taunt has ended meanwhile. Still held at it, he plants and charges where he stands (DirBrawl.plantAnswer), and the taunt goes
## unanswered: its taunter keeps its credit, as when it's ignored. False always (the meeting isn't an exchange yet).
static func _answerRead(S: SimState, f, req: int) -> bool:
	var T = SimRoster.opp(S, f)
	var pt: int = DirInterrupt.gi(f, DirInterrupt.APPR_TICK)
	var w: int = req & 3
	f.vx = 0.0
	f.vy = 0.0
	var held: int = DirBrawl.pressHeld(S, f, pt, w)
	var line: bool = (DirStick.heldFor(S, f) >= SimInputData.ti(["strike", "dwell"], 12)) if held == 2 else (S.tick - pt >= int(data().lunge.get("windupTicks", {}).get("heavy", 10)))
	if held != 0 and not line:
		return false
	DirInterrupt.si(f, DirInterrupt.APPR_LEFT, 0)
	DirInterrupt.si(f, DirInterrupt.APPR_WIND, 0)
	DirInterrupt.si(f, DirInterrupt.APPR_REQ, w)
	if held == 0:
		meet(S, f, T, w, ((req >> 2) & 3) - 1, pt)   # a flick: it answers him now
	else:
		endTaunt(S, T, false)
		DirBrawl.plantAnswer(S, f, pt, held, (req >> 2) & 3)
	return false


## R's press meeting T on his way back from a send, a stick or a B still held, with grabCharge on (Game Design, rulings-2026-12-13.md section 7,
## "A third kind", 17 December): the push claims the meeting (meetMinTicks was judged at it) and T flies on; it waits where R stands for the
## line (_returnRead), and T, landing first, waits for it there (_claimed). True when it claims.
static func returnHold(S: SimState, R, T, weight: int, entry: int, pressTick: int) -> bool:
	if not DirInterrupt.grabChargeOn() or DirBrawl.pressHeld(S, R, pressTick, weight) == 0:
		return false
	hold(S, R, T, weight, entry, pressTick, 0, false)
	DirInterrupt.si(R, DirInterrupt.APPR_REQ, DirInterrupt.gi(R, DirInterrupt.APPR_REQ) | HOLD_RET)
	return true


## ... each live tick of it. Let go inside the line: the meeting, on this tick, in the middle of what's left of the gap, or beside him if
## he has landed (the cue return_met now). Still held at it: he charges where he stands, the meeting is off, and T comes in as if nothing
## had been pressed. False always (a meeting isn't an exchange yet).
static func _returnRead(S: SimState, f, req: int) -> bool:
	var T = SimRoster.opp(S, f)
	var pt: int = DirInterrupt.gi(f, DirInterrupt.APPR_TICK)
	var w: int = req & 3
	f.vx = 0.0
	f.vy = 0.0
	var held: int = DirBrawl.pressHeld(S, f, pt, w)
	var line: bool = (DirStick.heldFor(S, f) >= SimInputData.ti(["strike", "dwell"], 12)) if held == 2 else (S.tick - pt >= int(data().lunge.get("windupTicks", {}).get("heavy", 10)))
	if held != 0 and not line:
		return false
	DirInterrupt.si(f, DirInterrupt.APPR_LEFT, 0)
	DirInterrupt.si(f, DirInterrupt.APPR_WIND, 0)
	DirInterrupt.si(f, DirInterrupt.APPR_REQ, w)
	if held != 0:
		DirBrawl.plantAnswer(S, f, pt, held, (req >> 2) & 3)
	elif T != null and pending(T) and DirBrawl.returning(S, T):
		_metReturn(S, f, T, w, ((req >> 2) & 3) - 1, pt)
	return false


## True while a press of T's rival claims the meeting with T on his way back (returnHold): T doesn't start his first blow yet.
static func _claimed(S: SimState, T) -> bool:
	var R = SimRoster.opp(S, T)
	return R != null and pending(R) and (DirInterrupt.gi(R, DirInterrupt.APPR_REQ) & (HOLD | HOLD_RET)) == (HOLD | HOLD_RET)


## True while T's taunt has an answer still held (answerHold).
static func _answering(S: SimState, T) -> bool:
	var R = SimRoster.opp(S, T)
	return pending(R) and (DirInterrupt.gi(R, DirInterrupt.APPR_REQ) & (HOLD | HOLD_MEET)) == (HOLD | HOLD_MEET)


## The start cue of a lunge or a charge, for Camera and VFX (docs/camera/lunge-framing.md). The cue's name gives the
## kind and the weight (lunge_light, lunge_heavy, charge_light, charge_heavy). On the same event: text is the kind
## (lunge or charge), target the rival's slot, amount the wind-up's ticks and n the ticks of the move after it.
static func _startCue(S: SimState, A, D, name: String, kind: String, wind: int, out: int) -> void:
	SimFx.cue(S, A, name, kind, "")
	var e = S.out.fx[S.out.fx.size() - 1]
	e.target = float(S.fighters.find(D))
	e.amount = float(wind)
	e.n = out


## The approach's move: A is carried to engageBh from D, on his own side, over n ticks.
static func _startRush(S: SimState, A, D, n: int) -> void:
	var r := SimState.Rush.new()
	r.tgt = D
	r.off = _endOff(S, D, SimMathx.jsign(DirMelee.sideOff(A, D, float(data().engageBh) * BH, "own")))
	r.end = S.T + float(n) * SimConst.DT
	if S.depthOn:
		r.offZ = DirBrawl.arriveOff(S, D, r.off)   # D1: he arrives a little to one side in depth, on the brawl's line
	A.rush = r


## Where the approach ends, as an offset from D on the given side: engageBh away. On a slope the ground there can stand
## well above D, so the point is brought in until the pair is inside the close band.
static func _endOff(S: SimState, D, side: float) -> float:
	var c: Dictionary = data()
	var eng: float = float(c.engageBh) * BH
	var minS: float = float(DirData.contact().get("minSeparation", 45.0))
	var off: float = eng
	for k in SLOPE_STEPS:
		off = maxf(eng * float(k), minS)
		var rise: float = maxf(0.0, WorldWater.floorAt(S, SimWrap.wrap(D.x + side * off)) - D.y)
		if SimDetMath.hypot(off, rise) <= float(c.closeBh) * BH:
			break
	return side * off


# ---------------------------------------------------------------- the far band: the taunt and the charge

## A v2 slot's attack press, on its own tick (DirExchange.requestAttack). True when it was a far press and is spent here:
## in the far band, with no exchange or approach running and A free, it answers the rival's taunt or opens A's own.
## A far press never waits in the queue.
static func farPressNow(S: SimState, A, weight: int, entry: int) -> bool:
	if not farOn() or S.dirS.ex != null or S.game.ko != null or who(S) >= 0:
		return false
	if (A.state != "free" and A.state != "charging") or A.stunTicks > 0 or DirInterrupt.opening(S, A) != 0 or DirRecoil.flipping(S, A) or DirWallKick.pushing(S, A):
		return false
	var D = SimRoster.opp(S, A)
	if pressBand(S, A, D) != FAR:
		return false
	A.state = "free"
	var rs: bool = DirStick.asking and DirBlast.padAnswers(A)   # the right stick's press never taunts (press.padAnswers)
	if rs and steersAway(S, A, D):
		# Held away, a press never turns him, and the stick's is no far tap either (gravity-well-reading.md section 2): no turn,
		# no snap, no flight, no taunt. It charges where he stands from the push (Orb: a held right stick charges in place);
		# DirBrawl._steerEnd says what its release does.
		endTaunt(S, A, false, "takeoff_light")   # his own tap's taunt, if one was playing
		if not DirInterrupt.grabChargeOn():   # nothing charges in place then
			DirStick.requestEnd(S, A, "steering", false)
			return true
		DirBrawl.notePress(A, S.tick)
		DirBrawl.plantAnswer(S, A, S.tick, 2, entry + 1)
		DirBrawl._gcS(A, DirBrawl.GC_IPK, DirBrawl._hvG(A, DirBrawl.GC_IPK) | DirBrawl.GC_STEER)
		DirStick.heard(S, A)   # the pad hears the push was answered
		return true
	if heldAwayIn(S, A, D):
		# snap-rules 2: inside his well with the stick held away, the press is the far tap. No snap, no meeting and no flight, so
		# it never turns him; against a taunting rival it plays the far kit. Its taunt's hold waits where he stands (_tauntTick).
		SimEvents.feed(S, A.name + " HELD AWAY", "a far tap inside the well, " + SimMathx.jstr(SimMathx.jround(dist(A, D) / BH)) + " bh; the well is " + SimMathx.jstr(SimMathx.jround(float(D.wel.r) / BH)) + " bh")
		if not taunting(A):
			_ss(A, SN_F, (_sg(A, SN_F) & ~SNF_HOLD) | SNF_AWAY)
		farPress(S, A, D, weight, entry, S.tick)
		return true
	if taunting(D):
		if not answerHold(S, A, D, weight, entry, S.tick):
			meet(S, A, D, weight, entry, S.tick)
	elif DirStick.keptOver or DirBrawl.pursues(S, A, D) or DirRecoil.due(S, A) or DirWallKick.due(S, A) or DirFollow.due(S, A):
		begin(S, A, D, weight, entry, S.tick)   # the first move is his: his press from afar flies in, where a tap would open a taunt
	elif rs:
		endTaunt(S, A, false, "takeoff_light")   # his own tap's taunt, if one was playing
		begin(S, A, D, weight, entry, S.tick)
	else:
		farPress(S, A, D, weight, entry, S.tick)
	return true


## A press of R's while his rival is returning from a send (bands.return), on his approach back and past its crouch, at
## least return.meetMinTicks before he arrives: the two meet in the middle, a trade (a clash for a heavy), as a far
## taunt that is answered does. So his arrival is never a free hit on a fighter who acted. False when it doesn't apply.
static func meetReturn(S: SimState, R, weight: int, entry: int) -> bool:
	if not on() or S.dirS.ex != null or S.game.ko != null:
		return false
	var k: int = who(S)
	if k < 0:
		return false
	var T = S.fighters[k]
	if T == R or not DirBrawl.returning(S, T) or DirInterrupt.gi(T, DirInterrupt.APPR_WIND) > 0:
		return false
	if DirInterrupt.gi(T, DirInterrupt.APPR_LEFT) < int(data().get("return", {}).get("meetMinTicks", 8)):
		return false   # he is all but there: the press waits, as any
	if (R.state != "free" and R.state != "charging") or R.stunTicks > 0:
		return false
	if returnHold(S, R, T, weight, entry, S.tick):
		return true   # held: the push claims the meeting, and he flies on (_returnRead)
	_metReturn(S, R, T, weight, entry, S.tick)
	return true


## The meeting with T on his way back: his approach ends, and the two meet in the middle of what's left of the gap.
static func _metReturn(S: SimState, R, T, weight: int, entry: int, pressTick: int) -> void:
	var tw: int = DirInterrupt.gi(T, DirInterrupt.APPR_REQ) & 3
	DirInterrupt.si(T, DirInterrupt.APPR_LEFT, 0)
	DirInterrupt.si(T, DirInterrupt.APPR_WIND, 0)
	DirInterrupt.si(T, DirInterrupt.APPR_REQ, tw)
	T.rush = null
	DirBrawl.gcLanded(T)
	meet(S, R, T, weight, entry, pressTick)
	SimFx.cue(S, R, "return_met", "", "")


## A's press from the far band (a v2 slot with no opening). It opens his taunt: the line and the gesture play for
## windowTicks while he keeps flying, and the rival may answer. If he is still holding the button holdTicks later the
## taunt becomes a charge of that weight (tick). A press while his own taunt plays is spent.
static func farPress(S: SimState, A, D, weight: int, entry: int, pressTick: int) -> void:
	if taunting(A):
		return
	if DirBlast.padAnswers(A) and DirBrawl.inPlace(A) and not (A.input != null and A.input.sig):
		DirExchange.refused(S, A, "charging")   # his charge is on: an X or a Y from far is no taunt beside it, and says why
		_ss(A, SN_F, _sg(A, SN_F) & ~SNF_AWAY)   # no taunt began, so no later hold is this press's
		return
	DirInterrupt.si(A, DirInterrupt.TAUNT_AGE, 1)
	DirInterrupt.si(A, DirInterrupt.APPR_REQ, weight | ((entry + 1) << 2))
	DirInterrupt.si(A, DirInterrupt.APPR_TICK, pressTick)
	DirBrawl.notePress(A, pressTick)   # (the stick's push it came from, for section 7's "still held")
	SimFx.cue(S, A, "taunt_start", "", "")
	SimEvents.feed(S, A.name + " TAUNTS", "far band, " + SimMathx.jstr(SimMathx.jround(dist(A, D) / BH)) + " bh: a challenge for " + str(int(data().taunt.windowTicks)) + " ticks; holding the button makes it a charge")
	# The AI rival answers by its level's rate, after its reaction time (one or two draws).
	if D.ai != null and S.rng.next() < float(DirAI.lv().get("answerTaunt", 0.0)):
		DirInterrupt.si(D, DirInterrupt.AI_REACT, R_HEAVY if S.rng.next() < DirAI.HEAVY_SHARE else R_LIGHT)
		DirInterrupt.si(D, DirInterrupt.REACT_AT, int(DirAI.skill().get("answerTicks", 28)))   # after a heavy's hold: it answers a taunt, not a charge being gathered
		SimEvents.feed(S, D.name + " WILL ANSWER", "an attack press " + str(int(DirAI.skill().get("answerTicks", 28))) + " ticks from now, if the taunt still plays")


## T's taunt ends. answered: the rival's attack press came while it played, and it pays in full. Otherwise it was
## ignored and pays a half, a quarter, an eighth, then nothing until the two have traded blows (DirInterrupt.onStart
## clears the count). how names the ending for the cue (finished, accepted, takeoff_light, takeoff_heavy, cut): a
## take-off and a taunt cut short pay nothing and count for nothing.
static func endTaunt(S: SimState, T, answered: bool, how: String = "") -> void:
	if not taunting(T):
		return
	DirInterrupt.si(T, DirInterrupt.TAUNT_AGE, 0)
	if (_sg(T, SN_F) & SNF_AWAY) != 0:
		_ss(T, SN_F, _sg(T, SN_F) & ~SNF_AWAY)
	if how == "":
		how = "accepted" if answered else "finished"
	SimFx.cue(S, T, "taunt_end_" + how, "", "")
	if how != "accepted" and how != "finished":
		return
	var n: int = DirInterrupt.gi(T, DirInterrupt.TAUNT_N)
	var pays: String = "full" if answered else (String(PAYS[n]) if n < PAYS.size() else "none")
	if not answered:
		DirInterrupt.si(T, DirInterrupt.TAUNT_N, n + 1)
	SimFx.cue(S, T, "taunt_credit_" + pays, "", "")
	SimEvents.feed(S, T.name + (" TAUNT ANSWERED" if answered else " TAUNT IGNORED"), "it pays " + ("in full" if answered else (("an " if pays == "eighth" else "a ") + pays if pays != "none" else "nothing: three ignored since blows were traded")))


## R's attack press while T's taunt plays: the challenge is answered. Each covers half the distance on a straight
## dash and they arrive on the same tick, engageBh apart about the midpoint. The exchange then starts as R's attack
## against a rival who is pressing too: a clash if either pressed a heavy, otherwise a trade (Combat's meeting; the
## interim pieces are today's HEAVY CLASH and TRADE BLOWS). A rival met while he held a heavy charge enters the clash
## with an edge for the charge he had built (meet.chargerEdge, on today's clash a tilt of the chance).
static func meet(S: SimState, R, T, weight: int, entry: int, pressTick: int) -> void:
	var c: Dictionary = data()
	var m: Dictionary = c.meet
	var tw: int = DirInterrupt.gi(T, DirInterrupt.APPR_REQ) & 3
	var charged: bool = tw == SimAct.HEAVY and T.input.heavyHeld   # met while he held a heavy charge (agency-pass.md section 12 c)
	endTaunt(S, T, true)
	var d: float = dist(R, T)
	var half: float = float(c.engageBh) * BH * 0.5
	var n: int = clampi(int(ceil(maxf(0.0, d * 0.5 - half) / float(m.speed) * DirData.TICKS_PER_SEC)), int(m.minTicks), int(m.maxTicks))
	var dx: float = SimWrap.sdx(T.x, R.x)
	var s: float = SimDamage.jor(SimMathx.jsign(dx), -T.face)   # R's side of T
	var mx: float = T.x + dx * 0.5
	var my: float = (T.y + R.y) * 0.5
	for k in range(2):
		var f = R if k == 0 else T
		var r := SimState.Rush.new()
		r.px = SimWrap.wrap(mx + (s if k == 0 else -s) * half)
		r.py = SimMathx.jmax(my, SimFighter.floorFor(S, f, r.px, 0.0))
		r.end = S.T + float(n) * SimConst.DT
		f.rush = r
		f.state = "free"
		f.hideT = 0.0
		f.face = s * (-1.0 if k == 0 else 1.0)
		SimFx.rush(S, f, T if k == 0 else R, S.tick + n)
	var w: int = SimAct.HEAVY if (weight == SimAct.HEAVY or tw == SimAct.HEAVY) else SimAct.LIGHT
	DirInterrupt.si(R, DirInterrupt.APPR_LEFT, n)
	DirInterrupt.si(R, DirInterrupt.APPR_REQ, w | ((entry + 1) << 2) | MEET | (CHARGED if charged else 0))
	DirInterrupt.si(R, DirInterrupt.APPR_TICK, pressTick)
	DirBrawl.notePress(R, pressTick)
	SimFx.cue(S, R, "challenge_answered", "", "")
	SimEvents.feed(S, R.name + " ANSWERS THE CHALLENGE", "both rush and meet in the middle in " + str(n) + " ticks: " + ("a clash" if w == SimAct.HEAVY else "a trade") + ("; " + T.name + " was charging and enters it with the edge" if charged else ""))


## The far taunt of f, once per live tick: it becomes a charge when the button of its weight has been held to
## holdTicks, and it ends, ignored, at windowTicks. An exchange or an approach of his own ends it too.
static func _tauntTick(S: SimState, f) -> void:
	var age: int = DirInterrupt.gi(f, DirInterrupt.TAUNT_AGE)
	if age <= 0:
		return
	var c: Dictionary = data()
	var o = SimRoster.opp(S, f)
	if S.game.ko != null or S.dirS.ex != null or f.state != "free" or f.stunTicks > 0:
		endTaunt(S, f, false, "cut")
		return
	var req: int = DirInterrupt.gi(f, DirInterrupt.APPR_REQ)
	var w: int = req & 3
	var held: bool = f.input.heavyHeld if w == SimAct.HEAVY else f.input.lightHeld
	var holdTicks: int = int(c.charge[_weightName(w)].holdTicks)
	var big: bool = w == SimAct.HEAVY and DirBlast.padAnswers(f) and DirBrawl.bigLunge(f, DirInterrupt.gi(f, DirInterrupt.APPR_TICK))   # B's press
	if big:
		held = f.input.sigHeld
		if _plantsFar(S, f):
			holdTicks = int(c.lunge.windupTicks.heavy)   # it plants where the middle band's B does
	if held and age >= holdTicks and who(S) < 0 and o.state != "launched" and o.state != "locked" and not o.hidden:
		var away: bool = (_sg(f, SN_F) & SNF_AWAY) != 0 and SimWell.heldAway(f, o)   # snap-rules 2b: a taunt from a press held away in the well
		endTaunt(S, f, false, "takeoff_" + _weightName(w))
		if away:
			_ss(f, SN_F, _sg(f, SN_F) | SNF_HOLD)
			SimFx.cue(S, f, "charge_in_place", _weightName(w), "")
			SimEvents.feed(S, f.name + " HOLDS THE CHARGE", "the stick held away: it waits where he stands, and flies in when the stick comes back")
			return
		if big and _plantsFar(S, f):
			DirBrawl.plantAnswer(S, f, DirInterrupt.gi(f, DirInterrupt.APPR_TICK), 1, (req >> 2) & 3)
			return
		begin(S, f, o, w, ((req >> 2) & 3) - 1, DirInterrupt.gi(f, DirInterrupt.APPR_TICK), 0, true)   # it sends charge_light or charge_heavy (_startCue)
		return
	if age >= int(c.taunt.windowTicks) and not held and not _answering(S, f):   # (a press answering it, still held, keeps it open until it's told a flick from a hold)
		endTaunt(S, f, false)
		return
	DirInterrupt.si(f, DirInterrupt.TAUNT_AGE, age + 1)


## Whether f's held B or stick charges where he stands from the far band: press.padAnswers, grabCharge on, and "far"
## among its inPlace.bands.
static func _plantsFar(S: SimState, f) -> bool:
	if not DirInterrupt.grabChargeOn() or not DirBlast.padAnswers(f):
		return false
	var ip: Dictionary = DirInterrupt.gcCharge().get("inPlace", {})
	return bool(ip.get("holdPastCrouch", false)) and (ip.get("bands", []) as Array).has("far") and wellBand(S, f, DirBrawl.rivalOf(S, f)) == FAR


## A stick's press from far, at its crouch's end: still out and under its strike dwell it holds the crouch, and held to
## the dwell he plants, as from the middle band. Let go sooner and it flies. True when the tick is spent here.
static func _farStickPlant(S: SimState, f, req: int, left: int) -> bool:
	if (req & (CHARGE | SNAP)) != 0 or not _plantsFar(S, f) or not DirStick.pending(f) or f.input == null or not f.input.rsHeld:
		return false
	if DirStick.heldFor(S, f) < SimInputData.ti(["strike", "dwell"], 12):
		DirInterrupt.si(f, DirInterrupt.APPR_WIND, 1)
		DirInterrupt.si(f, DirInterrupt.APPR_LEFT, left + 1)
		return true
	DirInterrupt.si(f, DirInterrupt.APPR_LEFT, 0)
	DirInterrupt.si(f, DirInterrupt.APPR_WIND, 0)
	DirBrawl.plantAnswer(S, f, DirInterrupt.gi(f, DirInterrupt.APPR_TICK), 2, (req >> 2) & 3)
	return true


# ---------------------------------------------------------------- once a live tick

## Once per live tick, before the queues: the approach counts down and, at its end, the exchange starts (the engage).
## An approach whose fighter was shoved, staggered or caught by something else ends with nothing started. The end point
## follows the rival: it is set again for the ground where he now is, and when the approaching fighter moves first in
## the tick (slot 0) it leads the rival by his next tick of flight, so both slots arrive the same distance away. A
## light charge stops the moment its button is let go: the feint. A Simple layout's hold, which turns the light into a
## heavy, is not a release; and with the autoCharge assist a charge never feints.
static func tick(S: SimState) -> void:
	_bandTick(S)
	if S.wellOn:
		_charges(S)
	for f in S.fighters:
		var ra: int = DirInterrupt.gi(f, DirInterrupt.REACT_AT)
		if ra > 0:
			DirInterrupt.si(f, DirInterrupt.REACT_AT, ra - 1)
		_tauntTick(S, f)
		_holdTick(S, f)
		if S.wellOn or DirWalls.pacesOver(S):
			_carryWatch(S, f)   # an escape miss's carry ends on any input, though his free step didn't run
	for f in S.fighters:
		if DirInterrupt.grabChargeOn():
			DirBrawl.inPlaceTick(S, f)   # grabCharge 2b: the charge in place
		var left: int = DirInterrupt.gi(f, DirInterrupt.APPR_LEFT)
		if left <= 0:
			continue
		var req: int = DirInterrupt.gi(f, DirInterrupt.APPR_REQ)
		var wind: int = DirInterrupt.gi(f, DirInterrupt.APPR_WIND)
		if S.game.ko != null or S.dirS.ex != null or f.state != "free" or f.stunTicks > 0 or (f.rush == null and left > 2 and wind == 0):
			drop(S, f, "he was stopped on the way")
			continue
		if (req & HOLD) != 0:
			if _holdRead(S, f, req):
				return
			continue
		if (req & CHARGE) != 0 and (req & 3) == SimAct.LIGHT and not f.input.lightHeld and not f.input.heavyHeld and f.input.upgrade == 0 and not SimAct.assisted(f, "autoCharge"):
			drop(S, f, "a feint: he let the button go, and it costs nothing")
			SimFx.cue(S, f, "charge_feint", "", "")
			continue
		if left <= 3 and wind == 0 and DirFollow.keepOn(S, f):
			f.rush.end = S.T + 3.0 * SimConst.DT   # row 42: he's caught him up in the air, and goes with him till he comes down
			continue
		left -= 1
		DirInterrupt.si(f, DirInterrupt.APPR_LEFT, left)
		if wind > 0:
			# The lunge's wind-up: he holds his crouch, and moves when it ends.
			if (req & SNAP) != 0:
				_ltPress(f, DirBrawl.rivalOf(S, f))   # (LT pressed in the crouch and held is no slip in the flight)
			wind -= 1
			DirInterrupt.si(f, DirInterrupt.APPR_WIND, wind)
			f.vx = 0.0
			f.vy = 0.0
			if wind == 0:
				if _farStickPlant(S, f, req, left):
					continue
				if DirInterrupt.grabChargeOn() and DirBrawl.stickWaits(S, f):
					DirInterrupt.si(f, DirInterrupt.APPR_WIND, 1)   # grabCharge 2d: a stick under its dwell holds the crouch
					DirInterrupt.si(f, DirInterrupt.APPR_LEFT, left + 1)
					continue
				if DirInterrupt.grabChargeOn() and DirBrawl.inPlaceStart(S, f):
					continue   # grabCharge R1: held past the crouch, he charges where he stands
				if DirInterrupt.grabChargeOn() and DirBrawl.holdAtCrouch(S, f):
					continue   # section 7: the crouch ended beside him, the press still held: it waits for the line there
				_startRush(S, f, SimRoster.opp(S, f), left)
				if (req & SNAP) != 0:
					_snapAnchor(f, f.rush.tgt)
			continue
		if left == 0:
			if DirInterrupt.grabChargeOn() and _claimed(S, f):
				DirInterrupt.si(f, DirInterrupt.APPR_LEFT, 1)
				continue   # section 7's third kind: a held press claims the meeting with him; he waits on landing until it's told a flick from a hold
			if DirInterrupt.grabChargeOn() and DirBrawl.holdAtArrival(S, f):
				continue   # section 7: arrived with the press still held: it waits for the line, counted from here
			_engage(S, f)
			return
		if (req & SNAP) != 0:
			_snapTick(S, f, req)   # capped homing, and the slip that commits it
			continue
		var o = f.rush.tgt if f.rush != null else null
		if o != null:
			var lead: float = o.vx * SimConst.DT if (S.fighters[0] == f and o.rush == null and o.state == "free") else 0.0
			var side: float = SimDamage.jor(SimMathx.jsign(SimWrap.sdx(o.x, f.x)), SimMathx.jsign(f.rush.off))   # his own side of the rival, as it now is
			f.rush.off = _endOff(S, o, side) + lead


## The engage: the exchange starts now, from the press that began the approach (its weight, entry and place in the
## press log), against the rival as he now stands. A charge's press was held. A meeting is planned against a rival who
## is pressing too.
static func _engage(S: SimState, f) -> void:
	var req: int = DirInterrupt.gi(f, DirInterrupt.APPR_REQ)
	if (req & SNAP) != 0 and _snapMissed(S, f, req):
		return
	if DirBrawl.gcDodged(S, f):
		return   # a charge that went after him, and his dodge beats it
	if (req & CHARGE) != 0:
		DirAlchemy.heldAt(f, DirInterrupt.gi(f, DirInterrupt.APPR_TICK), req & 3)
	DirExchange.planEntry = ((req >> 2) & 3) - 1
	DirExchange.planTick = DirInterrupt.gi(f, DirInterrupt.APPR_TICK)
	DirExchange.planOpen = (req >> 4) & 3
	DirExchange.planMeet = (req & MEET) != 0
	DirExchange.planMeetEdge = float(data().meet.get("chargerEdge", 0.0)) / 100.0 if (req & CHARGED) != 0 else 0.0   # points off the attacker's chance
	DirExchange.planCharge = (req & CHARGE) != 0
	var flown: bool = DirInterrupt.grabChargeOn() and DirBrawl.gcFlown(S, f)   # a charge let go outside a brawl, arriving
	DirExchange.engaging = true
	var r: int = DirExchange._start(S, f, DirExchange.KIND[req & 3])
	DirExchange.engaging = false
	if flown and r == DirExchange.STARTED and S.dirS.ex != null and not DirBrawl.isBrawl(S.dirS.ex):
		DirBrawl.noteChargeEx(f, S.dirS.ex)   # its planned exchange's blows are the charge's: they don't start the hold count again
	DirExchange.planOpen = 0
	DirExchange.planMeet = false
	DirExchange.planCharge = false
	DirExchange.planMeetEdge = 0.0
	DirExchange.planEntry = 0
	DirExchange.planTick = -1
	if r != DirExchange.STARTED:
		DirBrawl.gcMissed(S, f)
		f.rush = null
		if r == DirExchange.WAIT:
			SimEvents.feed(S, f.name + " APPROACH ENDS", "the director could not start the exchange")
	else:
		DirBrawl.gcPlanned(S, f)
	DirBrawl.gcLanded(f)   # (a brawl has read it by now; a planned exchange never does)


## The approach ends with nothing started. A meeting ends for both. cause: one word for a charge it stopped (DirBrawl.gcStopped), where the caller knows it.
static func drop(S: SimState, f, why: String, cause: String = "") -> void:
	DirBrawl.gcStopped(S, f, cause)   # grabCharge: a charge let go outside a brawl, stopped on its way, names what stopped it
	if (DirInterrupt.gi(f, DirInterrupt.APPR_REQ) & MEET) != 0:
		SimRoster.opp(S, f).rush = null
	DirInterrupt.si(f, DirInterrupt.APPR_LEFT, 0)
	DirInterrupt.si(f, DirInterrupt.APPR_WIND, 0)
	f.rush = null
	DirBrawl.gcLanded(f)
	# The stick's flight stopped on the way (press.padAnswers): its request ends here and says what stopped it, so it never
	# lapses "late" afterwards. His own dodge or guard ends it without a word.
	# (His rival's signature is left out: that flick is kept and goes on his first free tick, gauntlet-plan.md section 5.)
	if DirBlast.padAnswers(f) and DirStick.pending(f) and S.game.ko == null and cause != "his signature":
		var own: bool = cause == "another attack" or (f.input != null and (f.input.dodge or f.input.guardPress or f.input.rsCancel))
		DirStick.requestEnd(S, f, "" if own else "taken", true)
	SimEvents.feed(S, f.name + " APPROACH ENDS", why)


## f's dodge outside an exchange.
##  - During his own approach it calls it off: for nothing, with the short gap between dodges; but a heavy charge is
##    committed, and stopping it costs the dodge-cancel's ki and its cooldown.
##  - During the dash to a meeting either fighter's dodge ends it for both.
##  - During his own taunt it cuts the taunt short (it pays nothing); the dodge itself is an ordinary one.
static func cancel(S: SimState, f) -> bool:
	var o = SimRoster.opp(S, f)
	var c: Dictionary = DirInterrupt.data().dodgeCancel
	if not pending(f):
		if taunting(f):
			endTaunt(S, f, false, "cut")
		if pending(o) and (DirInterrupt.gi(o, DirInterrupt.APPR_REQ) & MEET) != 0 and f.rush != null and f.act.dodgeCool <= 0:
			f.act.dodgeCool = int(c.freeGapTicks)
			drop(S, o, f.name + " left the meeting")
			DirInterrupt.dash(f, o, float(c.dash))
			SimFx.afterimage(S, f)
			SimFx.cue(S, f, "dodge_cancel", "", "")
			return true
		return false
	if f.act.dodgeCool > 0:
		return false
	var req: int = DirInterrupt.gi(f, DirInterrupt.APPR_REQ)
	var paid: bool = (req & CHARGE) != 0 and (req & 3) == SimAct.HEAVY
	if paid:
		if f.ki < float(c.ki):
			return false
		f.ki -= float(c.ki)
	f.act.dodgeCool = int(c.cooldownTicks if paid else c.freeGapTicks)
	drop(S, f, "he calls it off" + ("; a heavy charge is committed, so it cost " + SimMathx.jstr(float(c.ki)) + " ki" if paid else "; nothing had started"))
	DirInterrupt.dash(f, o, float(c.dash))
	SimFx.afterimage(S, f)
	SimFx.cue(S, f, "dodge_cancel", "", "")
	SimEvents.feed(S, f.name + " DODGE-CANCEL", "he calls the approach off" + ("" if paid else "; nothing had started"))
	return true


## The layout's upgrade edge during f's approach or his taunt: a hold makes it a heavy. A signature ends either one,
## and the caller queues it. True when it took the upgrade.
static func upgrade(S: SimState, f, weight: int) -> bool:
	if not pending(f) and not taunting(f):
		return false
	if weight == SimAct.SIG:
		if pending(f):
			drop(S, f, "a signature instead", "another attack")
		endTaunt(S, f, false, "cut")
		return false
	DirInterrupt.si(f, DirInterrupt.APPR_REQ, (DirInterrupt.gi(f, DirInterrupt.APPR_REQ) & ~3) | weight)
	return true


# ---------------------------------------------------------------- the AI's use of the free time

## The rival A is coming at the AI fighter D over n ticks. Given time to react (ai.json reactTicks), it picks an
## answer once, by its level's rates (approachReact: guard, dodge, meet; otherwise it keeps doing what it was doing).
## One draw. A meeting needs no answer: he is already rushing in.
static func _aiChoose(S: SimState, D, n: int) -> void:
	DirInterrupt.si(D, DirInterrupt.AI_REACT, R_NONE)
	var rt: int = int(DirAI.skill().get("reactTicks", 14))
	var ar = DirAI.lv().get("approachReact", null)
	if D.ai == null or ar == null or n < rt + 2:
		return
	var u: float = S.rng.next()
	var pick: int = R_NONE
	if u < float(ar[0]):
		pick = R_GUARD
	elif u < float(ar[0]) + float(ar[1]):
		pick = R_DODGE
	elif u < float(ar[0]) + float(ar[1]) + float(ar[2]):
		pick = R_LIGHT
	DirInterrupt.si(D, DirInterrupt.AI_REACT, pick)
	DirInterrupt.si(D, DirInterrupt.REACT_AT, rt)
	if pick != R_NONE:
		SimEvents.feed(S, D.name + " SEES HIM COMING", "it will " + String(["", "guard", "dodge", "press to meet him"][pick]) + ", " + str(rt) + " ticks from now")


## The AI fighter f's answer to the rival o this tick (R_*), or R_NONE: nothing chosen, its reaction time is not up,
## or the rival is no longer coming or taunting. A press (R_LIGHT, R_HEAVY) is returned once.
static func aiAnswer(f, o) -> int:
	var r: int = DirInterrupt.gi(f, DirInterrupt.AI_REACT)
	if r == R_NONE:
		return R_NONE
	if not pending(o) and not taunting(o):
		DirInterrupt.si(f, DirInterrupt.AI_REACT, R_NONE)
		return R_NONE
	if DirInterrupt.gi(f, DirInterrupt.REACT_AT) > 0:
		return R_NONE
	if r >= R_LIGHT:
		DirInterrupt.si(f, DirInterrupt.AI_REACT, R_NONE)
	return r
