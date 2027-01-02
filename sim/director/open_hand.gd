class_name DirOpenHand
extends RefCounted
## The grab in Pile-On (Game Design's docs/design/the-open-hand.md sections 2 to 5 and 9; docs/director/open-hand-build.md, step 1: grab and let go).
## A tapped with an enemy in reach: the player steps in through a tell, the hand closes, the two fly on as one body (SimPair, Simulation's), and
## holdTicks later the player lets go along the left stick. The held body stays phase 5, with G_BY its holder, so nothing that sorts the pack has to
## learn a new kind; its place stays taken. One function ends every hold (_end), so the pair, the marks and the cue always go together.
## The cue horde_grab, actor the seat, source the body's keys: "reach", "catch", then one of "miss", "throw", "drop", "lost". Each of those four
## means the grab is over (Controls' latch), and the cue's cause says why (CAUSES). Numbers: data/fight/horde.json grab. Float64, the sim's own trig, no draw from S.rng.

const G_AT: int = 132     # (DirHorde's list, past the finish's 119 to 130) on a seat: the press's tick plus 1 while the hand reaches; 0 none
const G_TO: int = 133     # ... the body it reaches for or holds, plus 1 (it follows the body into a flight slot: DirHorde._carryRefs); 0 nobody
const G_HELD: int = 134   # ... the tick the hand closed, plus 1; 0 holding nobody
const G_VX: int = 135     # ... the speed the player had at the press, in thousandths of a unit a second
const G_VY: int = 136
const G_WX: int = 137     # ... the way to the body at the press, in thousandths: the pair's way when it's slow and the stick is at rest
const G_WY: int = 138
const G_OPEN: int = 139   # ... the tick the opening after a miss ends, plus 1; 0 none
const G_SPENT: int = 140  # ... 1 after a hold, until a blow or a shot of theirs has touched somebody
const G_WAIT: int = 141   # ... the tick an A began to wait for the blow on its way, plus 1; 0 none
const G_LAST: int = 143   # ... the body they let go of last, plus 1; 0 none
const G_LAT: int = 144    # ... the tick of it
const G_BY: int = 142     # on a pack body: the seat that holds it, plus 1; 0 nobody

## Why a grab ended, on the end's cue: time (holdTicks), guard (a fresh LB), holder (hit, down, sent or gone), taken (a blow or a body struck the held one),
## gone (the held one isn't there any more), wall, house, ground (met at the pair's struck speed or more), run (the run is over), reach (never closed).
const CAUSES: Array = ["time", "guard", "holder", "taken", "gone", "wall", "house", "ground", "run", "reach"]

static var _force: int = -1   # a check's switch: 1 on, 0 off, -1 the data's
static var blind: String = ""   # checks only: the mend left out ("met", "owner", "wait", "newest", "even", "past"), so a row can be seen to fail without it


static func setForce(v: int) -> void:
	_force = v


static func cfg() -> Dictionary:
	return SimHorde.data().get("grab", {})


## It needs the pair (data/fight/pair.json), the juggle (a beaten body flies), tougher enemies by wave, and body hits (a survivor's fall and its way back).
static func on(S: SimState) -> bool:
	if not S.hordeOn or not S.pairOn or not S.jugOn or not S.bodyHitOn or not DirHorde.toughOn():
		return false
	return _force == 1 or (_force < 0 and bool(cfg().get("enabled", false)))


static func reaching(A) -> bool:
	return _g(A, G_AT) != 0


static func holding(A) -> bool:
	return _g(A, G_HELD) != 0


## Open after a miss: the guard stays down and a blow waits.
static func opened(A) -> bool:
	return _g(A, G_OPEN) != 0


static func held(M) -> bool:
	return _g(M, G_BY) != 0


## For the views: the body seat A holds, or null; the seat that holds body M, or null; the live ticks since the hand closed, -1 holding nobody.
static func bodyOf(S: SimState, A):
	return S.fighters[_g(A, G_TO) - 1] if holding(A) else null


static func holderOf(S: SimState, M):
	return S.fighters[_g(M, G_BY) - 1] if held(M) else null


static func since(S: SimState, A) -> int:
	return S.tick - (_g(A, G_HELD) - 1) if holding(A) else -1


# ---- the presses

## A in Pile-On (DirGrapple.press), once a press. It always answers.
static func press(S: SimState, A) -> void:
	if reaching(A) or holding(A):
		return   # (step 2 reads A held; until then a hold lets go by itself)
	if opened(A):
		DirExchange.refused(S, A, "cooling")
		return
	if _g(A, G_SPENT) != 0:
		DirExchange.refused(S, A, "horde_grab_blow")   # one blow between grabs
		return
	if A.state != "free" or DirStick._g(A, DirStick.ST_ON) == 3 or SimBeamSeg.steers(S, A):   # (a beam charging on the stick, or pouring, keeps the hands)
		DirExchange.refused(S, A, DirExchange.cantWhy(S, A))
		return
	if DirHorde.holdOn() and DirHorde._tg(A, DirHorde.T_HOLD) != 0:
		DirHorde._holdEnd(S, A, "press", "a grab: a new choice", DirHorde._tg(A, DirHorde.T_GO) == 1)
	if DirHorde.chargeOn() and DirHorde._tg(A, DirHorde.T_CH) != 0 and not DirFinish.holding(A):
		DirHorde._chargeRelease(S, A)   # a held blow goes now, as at any other press, and the grab waits for it
	if _blowComing(A):
		if _g(A, G_WAIT) == 0 or blind != "newest":
			_s(A, G_WAIT, S.tick + 1)   # (a second A is the newest press: it waits its own time)
		return
	_reach(S, A)


static func _blowComing(A) -> bool:
	return A.hd.at != 0 or A.hd.buf != 0 or DirFinish.holding(A) or (DirHorde.chargeOn() and DirHorde._tg(A, DirHorde.T_CH) != 0) or DirChargeAround.coming(A)


## A blow's press (DirHorde.takes), before anything else reads it. True: it's the grab's. While the hand reaches, or is open after a miss, it's kept, one
## deep, and thrown after a miss; once the hand closes it was the release. While holding it's the release, which comes by itself in this step.
static func takes(S: SimState, A, kind: String) -> bool:
	if not on(S):
		return false
	if holding(A):
		return true
	if not reaching(A) and not opened(A):
		_s(A, G_WAIT, 0)   # the newest press: a grab still waiting for a blow gives way to it
		return false
	if A.input != null and A.input.upgrade > 0 and not (A.input.light or A.input.heavy or A.input.sig):
		return true   # a held button's own later edge, never a press
	var big: bool = DirBrawl.isB(A, kind)
	if (kind == "sig" and not big) or A.act.mode == 1:
		DirExchange.refused(S, A, "busy")
		return true
	var w: int = 3 if big else (2 if kind == "heavy" else 1)
	if w == 1:
		DirHorde._keptLight(S, A)
	A.hd.buf = w
	DirHorde._ts(A, DirHorde.T_KBUF, DirHorde._kdirNow(A))
	DirHorde._ts(A, DirHorde.T_FLICK, 0)
	return true


## The energy layer's stick (a beam, DirStick._start) and its A (a mine, DirBlast.context) never come through takes: neither starts while the hand reaches,
## holds or is open after a miss, and one that starts while an A waits is the newest press.
static func handsFull(A) -> bool:
	if reaching(A) or holding(A) or opened(A):
		return true
	_s(A, G_WAIT, 0)
	return false


## A blow or a shot of seat A's has touched somebody, guarded or not: A may grab again.
static func touched(A) -> void:
	_s(A, G_SPENT, 0)


# ---- whom A takes

## The body A would take now, -1 nobody: the one the left stick points at, else the target, else the nearest in front, the order a blow uses; only one
## the hand can take, inside grab.reachBh. It never changes the target. Read only.
static func choose(S: SimState, A) -> int:
	var reach: float = float(cfg().reachBh) * DirBands.BH
	if DirHorde.targetOn():
		var p: int = DirHorde._pointPick(S, A, reach, A.heldMx, A.heldMy, false)
		if p >= 0 and _can(S.fighters[p]):
			return p
		var t: int = S.horde.mark[S.fighters.find(A)] if DirHorde._live(S, A) else -1
		if t >= 0 and _can(S.fighters[t]) and DirBands.dist(A, S.fighters[t]) <= reach:
			return t
		if DirHorde.manual(A):
			return -1   # (auto-target off: only whom the player pointed at or chose)
	var best: int = -1
	var bd: float = reach
	for k in range(SimHorde.seats, DirHorde._bodyEnd(S)):
		var M = S.fighters[k]
		if not _can(M) or SimWrap.sdx(A.x, M.x) * A.face < 0.0:
			continue
		var d: float = DirBands.dist(A, M)
		if d <= bd and (best < 0 or d < bd):
			best = k
			bd = d
	return best


## A body the hand can close on: one of the pack, in the fight, on its feet and in nobody's hands.
static func _can(M) -> bool:
	return not M.out and M.hd != null and M.hd.kind != 0 and M.hd.phase >= 2 and M.hd.phase <= 5 and M.state == "free" and not DirOffFeet.on(M) and not held(M)


# ---- once a live tick for a seat (DirHorde.tick), before its dodge is read and before the pack moves

static func seatTick(S: SimState, A) -> void:
	if _g(A, G_AT) == 0 and _g(A, G_HELD) == 0 and _g(A, G_OPEN) == 0 and _g(A, G_WAIT) == 0:
		return
	if reaching(A):
		_tell(S, A)
	elif holding(A):
		_carry(S, A)
	elif opened(A):
		if S.tick < _g(A, G_OPEN) - 1:
			_guardOff(A)
			return
		_s(A, G_OPEN, 0)
		_guardBack(S, A)
		_kept(S, A)
	elif S.tick > _g(A, G_WAIT) - 1 and _newer(A) and blind != "newest":
		_s(A, G_WAIT, 0)   # the newest press wins (docs/design/control-rules.md): the grab gives way to it, unsaid, as to a blow's
	elif not _blowComing(A):
		_s(A, G_WAIT, 0)
		if A.state == "free" and A.stunTicks <= 0:
			_reach(S, A)
	elif S.tick - (_g(A, G_WAIT) - 1) >= int(cfg().get("waitTicks", 60)) and blind != "wait":
		_s(A, G_WAIT, 0)   # the blow it waited for never came: the press is let go of, and says so
		DirExchange.refused(S, A, "busy")


## A press that isn't a blow's (takes has those) came while an A waits: a fresh LB, a dodge, a charge, a loadout press. (The right stick
## clears it through takes.)
static func _newer(A) -> bool:
	var i = A.input
	return i != null and (i.guardPress or i.dodge or i.powerPress or i.charge or i.special > 0)


## The press acts: the body is chosen, the player's speed is noted, the guard goes down and the step in starts. Nobody in reach: the hand goes out all the same.
static func _reach(S: SimState, A) -> void:
	var k: int = choose(S, A)
	_s(A, G_AT, S.tick + 1)
	_s(A, G_TO, k + 1)
	_s(A, G_VX, int(round(A.vx * 1000.0)))
	_s(A, G_VY, int(round(A.vy * 1000.0)))
	_s(A, G_WX, int(A.face * 1000.0))
	_s(A, G_WY, 0)
	_guardOff(A)
	if k < 0:
		SimFx.cue(S, A, "horde_grab", "reach", "")
		return
	var M = S.fighters[k]
	var dx: float = SimWrap.sdx(A.x, M.x)
	var dy: float = M.y - A.y
	var d: float = SimDetMath.hypot(dx, dy)
	if d > 0.0:
		_s(A, G_WX, int(round(dx / d * 1000.0)))
		_s(A, G_WY, int(round(dy / d * 1000.0)))
	A.face = SimMathx.jsign(dx) if dx != 0.0 else A.face
	var r := SimState.Rush.new()
	r.tgt = M
	r.off = -A.face * float(cfg().gap)
	r.end = DirHorde._rushEnd(S, S.tick + int(cfg().tellTicks))
	A.rush = r
	A.vx = 0.0
	A.vy = 0.0
	SimFx.cue(S, A, "horde_grab", "reach", String(M.keys))


static func _tell(S: SimState, A) -> void:
	if A.input != null and (A.input.guardPress or A.input.dodge) and S.tick > _g(A, G_AT) - 1:
		A.hd.buf = 0   # called off by the player's own dodge or guard, as a blow's step in is (LB and A down on one tick is an A)
		_end(S, A, "lost", "reach")
		return
	if A.state != "free" or A.stunTicks > 0:
		_end(S, A, "lost", "reach")
		return
	_guardOff(A)
	var M = S.fighters[_g(A, G_TO) - 1] if _g(A, G_TO) != 0 else null
	if M != null and (not _can(M) or DirBands.dist(A, M) > float(cfg().reachBh) * DirBands.BH + _tol(M)):
		_s(A, G_TO, 0)   # it went down, somebody else has it, or it's out of reach: the hand closes on nothing
		A.rush = null
		M = null
	if S.tick < _g(A, G_AT) - 1 + int(cfg().tellTicks):
		return
	if M != null and DirBands.dist(A, M) <= _tol(M):
		_catch(S, A, M)
		return
	_end(S, A, "miss", "reach")
	_s(A, G_OPEN, S.tick + int(cfg().missTicks) + 1)
	_guardOff(A)


## How near counts as a touch: a pack blow's own (DirHorde._land), with the way the body moves in a tick (a seat steps before the pack).
static func _tol(M) -> float:
	return maxf(float(DirData.contact().reach), DirHorde._offset() * 1.5) + SimDetMath.hypot(M.vx, M.vy) * SimConst.DT


## The hand closes. The two go on at the average of the player's speed at the press and the body's now (section 2), startSpeed at the least: along the
## left stick, or the way the player stepped in.
static func _catch(S: SimState, A, M) -> void:
	var c: Dictionary = cfg()
	var vx: float = (float(_g(A, G_VX)) / 1000.0 + M.vx) * 0.5
	var vy: float = (float(_g(A, G_VY)) / 1000.0 + M.vy) * 0.5
	if SimDetMath.hypot(vx, vy) < float(c.startSpeed):
		var u: PackedFloat64Array = _stick(A)
		if u.is_empty():
			u = PackedFloat64Array([float(_g(A, G_WX)) / 1000.0, float(_g(A, G_WY)) / 1000.0])
		var n: float = SimDetMath.hypot(u[0], u[1])
		vx = u[0] / n * float(c.startSpeed)
		vy = u[1] / n * float(c.startSpeed)
	DirHorde._spoil(S, M)   # it gives up its swing; its place stays taken
	M.rush = null
	A.rush = null
	if not SimPair.take(S, A, M, vx, vy):   # (never while on(S) says yes and the match runs)
		_end(S, A, "lost", "reach")
		_reel(S, M)
		return
	A.hd.buf = 0   # (a blow pressed while the hand was reaching is the release)
	DirHorde._ts(A, DirHorde.T_KBUF, 0)
	M.hd.phase = 5
	M.hd.t = S.tick + 2   # (kept ahead by _carry: a body whose holder is gone some way nobody foresaw is back in the fight two ticks later)
	_s(M, G_BY, S.fighters.find(A) + 1)
	_s(A, G_AT, 0)
	_s(A, G_HELD, S.tick + 1)
	SimFx.cue(S, A, "horde_grab", "catch", String(M.keys))


static func _carry(S: SimState, A) -> void:
	var M = S.fighters[_g(A, G_TO) - 1]
	if A.state != "free" or A.stunTicks > 0 or _g(M, G_BY) != S.fighters.find(A) + 1 or not SimPair.holding(A):
		_drop(S, A, "gone" if not _mine(S, A, M) else "holder")   # (the core lets go by itself when either is launched or starts a rush, and says nothing: it's asked here)
		return
	if M.hd.phase != 5:
		_end(S, A, "lost", "gone")   # (back in the fight by its own clock, with nobody asking for the hold meanwhile: it's nobody's)
		return
	if A.input != null and A.input.guardPress:
		_drop(S, A, "guard")   # a fresh LB: no throw, and the same press raises the guard
		return
	var met: int = SimPair.met(A)
	if met != SimPair.MET_NONE and blind != "met":
		_ram(S, A, M, met)
		return
	_guardOff(A)
	if A.act.dodgeTick == S.tick:
		A.act.dodgeTick = A.hd.dg   # LT only means faster in a hold: no dodge (this runs before DirHorde reads the tap)
	M.hd.t = S.tick + 2
	_faces(A, M)
	if S.tick >= _g(A, G_HELD) - 1 + int(cfg().holdTicks):
		_throw(S, A, M)


# ---- the ends

## The one end of every reach and every hold: the pair parts, every mark goes, the guard is the player's again, and it's said. The body that was held, or null;
## what becomes of it is the caller's.
static func _end(S: SimState, A, word: String, cause: String):
	var M = bodyOf(S, A)
	var to: int = _g(A, G_TO)
	if M != null:
		SimPair.end(S, A)
		if _mine(S, A, M):
			_s(M, G_BY, 0)   # (a body that came into its place since may be in the partner's hands: that mark is theirs)
		_s(A, G_SPENT, 1)
	else:
		A.rush = null   # (the step in)
	for i in range(G_AT, G_OPEN):
		_s(A, i, 0)
	_guardBack(S, A)
	SimFx.cue(S, A, "horde_grab", word, String(S.fighters[to - 1].keys) if to != 0 else "")
	S.out.fx[S.out.fx.size() - 1].cause = cause
	return M


## Whether the body in A's hand's place is still the one A took.
static func _mine(S: SimState, A, M) -> bool:
	return blind == "owner" or _g(M, G_BY) == S.fighters.find(A) + 1


## Let go with a throw, along the left stick.
static func _throw(S: SimState, A, M) -> void:
	var c: Dictionary = cfg()
	var u: PackedFloat64Array = _stick(A)
	var v: PackedFloat64Array = throwSpeed(S, M, A.vx, A.vy, u, M.hd.worth <= float(c.toll) + 1.0e-9)
	_end(S, A, "throw", "time")
	_go(S, A, M, v, _wayOf(u))
	_let(S, A, M)


## The pair met something at the pair's struck speed or more (SimPair.met): the hold is over and the enemy goes on into it at the pair's speed, with no send
## added. The player keeps that speed too (Orb, 26 December: a grab never halts the fight) and only their own flight answers what is in THEIR way: a wall on
## the line stops them there, a house of the front row or the ground doesn't.
static func _ram(S: SimState, A, M, met: int) -> void:
	var v: PackedFloat64Array = SimPair.metVelocity(A)
	_end(S, A, "throw", "wall" if met == SimPair.MET_WALL else ("house" if met == SimPair.MET_HOUSE else "ground"))
	_go(S, A, M, v, 0)
	_let(S, A, M)


## Body M leaves the hand at velocity v. A body whose toughness the throw spends breaks open and flies as a beaten one, or, let go near the ground, goes along it
## (_low); any other flies, pays where it lands, lies and comes back. way: 1 thrown up, -1 down, 0 anything else.
static func _go(S: SimState, A, M, v: PackedFloat64Array, way: int) -> void:
	var toll: float = float(cfg().toll)
	if M.hd.worth > toll + 1.0e-9:
		if not DirOffFeet.start(S, A, M, v[0], v[1], toll):
			_reel(S, M)
		return
	M.hd.worth -= toll
	var sp: float = SimDetMath.hypot(v[0], v[1])
	var along: bool = way == 0 and _low(S, M)   # (asked before the break: a broken body near the ground is read as one lying)
	DirHorde._break(S, A, M, 2, 0, -1, PackedFloat64Array([v[0] / sp, v[1] / sp]) if sp > 0.0 else PackedFloat64Array([A.face, 0.0]), "grab", 0, maxf(sp, 1.0))
	if along:
		# the finish across on a low body, with its slide as the data has it: kept 1 aimed, + 2 to the left, + 4 x the plain way
		# n is 0, the body leaves at once: the length passed in holds only then. Held some ticks first, the finish plans again as it leaves, and the length is lost
		DirFinish.go(S, A, M, DirFinish.ACROSS, true, 0, _row(sp), "grab", 0, 1 + (2 if v[0] < 0.0 else 0) + 4 * DirFinish.ACROSS, 0, 0.0 if blind == "even" else _far(sp))
	elif way < 0:   # down: the slam a juggle's down strike gives
		SimJuggle.slam(S, M, A)
		DirHorde._ts(M, DirHorde.T_JSB, (S.fighters.find(A) + 1) | (2 << 3))
		DirHorde._ts(M, DirHorde.T_JOK, 0)


## Let go near the ground: under the finish's own low line, over the ground itself, with the finish and its slide on (horde.json juggle.finish.line.slide). With
## either off it's the plain throw.
static func _low(S: SimState, M) -> bool:
	return DirFinish.on(S) and DirFinish.slideOn() and DirFinish.overGround(S, M) and DirFinish.height(S, M) < float(DirFinish.cfg().line.low.underBh) * DirBands.BH


## The slide's row (the finish's: 0 a light one to 3 the longest) by how fast the throw leaves: lowFrom's last speed it reaches.
static func _row(sp: float) -> int:
	var from: Array = cfg().get("lowFrom", [0, 900, 1500, 2100])
	var r: int = 0
	for i in range(mini(4, from.size())):
		if sp >= float(from[i]):
			r = i
	return r


## Dropped: at the pair's speed, and it costs the body nothing. That speed is read off the body: the player's own may be a launch's by now. A body that
## something else has already sent or moved is only let go of.
## How far it slides, in body heights: the finish's four lengths, growing evenly between lowFrom's speeds (Game Design, 28 December: no steps).
static func _far(sp: float) -> float:
	var from: Array = cfg().get("lowFrom", [0, 900, 1500, 2100])
	var sl: Dictionary = DirFinish.cfg().line.slide
	var bh: Array = sl.sets[String(sl.set)].bh
	var n: int = mini(from.size(), bh.size())
	for i in range(1, n):
		if sp < float(from[i]):
			return SimMathx.jlerp(float(bh[i - 1]), float(bh[i]), clampf((sp - float(from[i - 1])) / (float(from[i]) - float(from[i - 1])), 0.0, 1.0))
	return float(bh[n - 1])


static func _drop(S: SimState, A, cause: String) -> void:
	var M = bodyOf(S, A)
	var mine: bool = M != null and not M.out and M.state == "free" and M.rush == null and _mine(S, A, M)
	_end(S, A, "drop" if mine else "lost", cause)
	if mine and not DirOffFeet.start(S, A, M, M.vx, M.vy):
		_reel(S, M)
	if mine:
		_let(S, A, M)


## M was let go of now (asked once it's in its place: a broken body changes places as it leaves).
static func _let(S: SimState, A, M) -> void:
	_s(A, G_LAST, S.fighters.find(M) + 1)
	_s(A, G_LAT, S.tick)


## Whether o is the enemy f just let go of, still reeling, falling or flying from it, for as long after as a hold lasts (holdTicks): the dash's easing into its
## target (DirBands.arrive) passes them by, or the player would stop dead in front of the one they threw. Pure.
static func past(S: SimState, f, o) -> bool:
	var k: int = _g(f, G_LAST) - 1
	return k >= 0 and blind != "past" and S.tick - _g(f, G_LAT) <= int(cfg().holdTicks) and k < S.fighters.size() and S.fighters[k] == o and o.hd.phase >= 5


static func _reel(S: SimState, M) -> void:
	M.hd.phase = 5
	M.hd.t = S.tick + int(DirHorde._c().play.reelTicks)


## Seat A was hit, went down, or left (DirHorde._strike, _down, _seats): a reach stops, a held body falls. gone: down or left, so nothing of the grab waits for
## their return.
static func cut(S: SimState, A, gone: bool = false) -> void:
	if holding(A):
		_drop(S, A, "holder")
	elif reaching(A):
		_end(S, A, "lost", "holder")
	if gone:
		for i in [G_OPEN, G_SPENT, G_WAIT, G_LAST]:
			_s(A, i, 0)


## Something else took body M (DirHorde._spoil: a partner's blow or shot, a body flying into it): the hold is over, and that blow decides what it does.
static func freed(S: SimState, M) -> void:
	if held(M):
		_end(S, holderOf(S, M), "lost", "taken")


## The run is over: whoever is held is let go where they are.
static func over(S: SimState) -> void:
	for q in range(SimHorde.seats):
		var A = S.fighters[q]
		if reaching(A) or holding(A):
			_end(S, A, "lost", "run")


# ---- the throw's sum

## Where the body goes (section 4): the pair's speed split along the stick and across it. Across, all of it stays. Along it, all of it plus the send; against
## the stick, backShare of it turned round, plus the send. The stick at rest is the way the pair flies. The cap limits what the send adds, never what the
## pair had. A level throw that would land in under the juggle's hangTicks is turned up to `lift` a second, and gains no speed by it. Pure.
static func throwSpeed(S: SimState, M, vx: float, vy: float, stick: PackedFloat64Array, spent: bool) -> PackedFloat64Array:
	var c: Dictionary = cfg()
	var u: PackedFloat64Array = stick
	var pair: float = SimDetMath.hypot(vx, vy)
	if u.is_empty():
		u = PackedFloat64Array([vx / pair, vy / pair]) if pair > 0.0 else PackedFloat64Array([M.face * -1.0, 0.0])
	var way: int = _wayOf(stick)
	var g: float = 1000.0 * (SimJuggle.num("hangGrav", 0.6) if spent else 1.0)   # (a survivor falls as any dropped body: SimFighter.drop)
	var send: float = float(c.send)
	if way > 0:
		send = sqrt(2.0 * g * float(c.upBh) * DirBands.BH)
	elif way < 0:
		send = SimJuggle._slamSpeed()
	var al: float = vx * u[0] + vy * u[1]
	var cx: float = vx - al * u[0]
	var cy: float = vy - al * u[1]
	var kept: float = al if al >= 0.0 else -al * float(c.backShare)
	var cross2: float = cx * cx + cy * cy
	var most: float = sqrt(maxf(0.0, float(c.cap) * float(c.cap) - cross2))
	var go: float = maxf(kept, minf(kept + send, most))
	var ox: float = cx + go * u[0]
	var oy: float = cy + go * u[1]
	if way == 0 and absf(u[1]) <= SimDetMath.sin(float(c.straightDeg) * SimMathx.PI / 180.0):
		var lift: float = float(c.lift)
		var h: float = maxf(0.0, M.y - SimFighter.floorFor(S, M, M.x, M.z))
		var gh: float = 1000.0 * SimJuggle.num("hangGrav", 0.6)
		var sp: float = SimDetMath.hypot(ox, oy)
		if oy < lift and sp > lift and (oy + sqrt(oy * oy + 2.0 * gh * h)) / gh < SimJuggle.num("hangTicks", 40.0) * SimConst.DT:
			ox = (SimMathx.jsign(ox) if ox != 0.0 else SimMathx.jsign(u[0])) * sqrt(sp * sp - lift * lift)
			oy = lift
	return PackedFloat64Array([ox, oy])


## The left stick as a unit way, or empty when it's at rest.
static func _stick(A) -> PackedFloat64Array:
	var n: float = SimDetMath.hypot(A.heldMx, A.heldMy)
	if n <= float(DirHorde._tc().stickPast):
		return PackedFloat64Array()
	return PackedFloat64Array([A.heldMx / n, A.heldMy / n])


## 1 up, -1 down (within straightDeg of it), 0 anything else and at rest.
static func _wayOf(u: PackedFloat64Array) -> int:
	if u.is_empty() or absf(u[1]) < SimDetMath.cos(float(cfg().straightDeg) * SimMathx.PI / 180.0):
		return 0
	return 1 if u[1] > 0.0 else -1


# ---- small things

static func _faces(A, M) -> void:
	var dx: float = SimWrap.sdx(A.x, M.x)
	if dx != 0.0:
		A.face = SimMathx.jsign(dx)
	M.face = -A.face


## The guard is down, and seen to be, from the press to the release (and through the opening after a miss). LB still held keeps asking for it, so this is each tick's.
static func _guardOff(A) -> void:
	A.act.guardSince = -1
	if A.stance == 1.0:
		A.stance = 0.0


## The guard is the player's again. One held all along comes back as an ordinary guard, never a fresh one: a fresh one would block its first blow perfectly.
static func _guardBack(S: SimState, A) -> void:
	if A.input != null and A.input.guard and not A.input.guardPress:
		A.act.guardSince = maxi(0, S.tick - DirHorde.blockTicks() - 1)


## A blow kept through the reach and the opening after it, thrown as if it were pressed now.
static func _kept(S: SimState, A) -> void:
	var w: int = A.hd.buf
	if w == 0 or A.hd.at != 0 or A.state != "free" or A.stunTicks > 0:
		return
	A.hd.buf = 0
	DirHorde._throwKept(S, A, w)


static func _g(f, k: int) -> int:
	return DirHorde._tg(f, k)


## (A slot is sized when it's first written, so a match without a grab hashes as it did.)
static func _s(f, k: int, v: int) -> void:
	if DirHorde._tg(f, k) != v:
		DirHorde._ts(f, k, v)
