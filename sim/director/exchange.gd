class_name DirExchange
## Exchange director: the twin of exchange.js (STN, newEx, schedule, requestAttack, runBeat, openWindow, chain, endEx,
## dirUpdate). Beats are data (SimState.Beat); args is a Dictionary like the JS object, or null.

const STN: Array = ["AGGRESSIVE", "DEFENSIVE", "EVASIVE", "ESCAPE"]


static func newEx(A, D, kind: String) -> SimState.Exchange:
	var ex := SimState.Exchange.new()
	ex.A = A
	ex.D = D
	ex.kind = kind
	return ex


## The JS push-then-stable-sort by t: the new beat goes after every beat with t <= its t. (GDScript's sort is not
## stable, so the insert is explicit.)
static func schedule(ex, t: float, op: String, args = null) -> void:
	var b := SimState.Beat.new()
	b.t = t
	b.op = op
	b.args = args
	b.done = false
	var i: int = ex.beats.size()
	while i > 0 and ex.beats[i - 1].t > t:
		i -= 1
	ex.beats.insert(i, b)


const QUEUE_LIFE: int = 36   # ticks a queued request waits to start (control-rules.md §6); the attacker's links wait through its own exchange
const KIND: Array = ["light", "heavy", "sig"]   # SimAct.LIGHT, HEAVY, SIG
const STARTED: int = 0
const DROPPED: int = 1
const WAIT: int = 2
const APPROACH: int = 3   # the request began an approach (DirBands): it is spent, and the exchange starts when the approach ends


## An attack press. For a v2 slot it is one request (ADR 0008): it joins the fighter's queue (SimAct, depth queueMax), and
## the director starts the oldest request as soon as it can (_drain: here, and every tick). A press the queue has no room
## for is ignored. A slot that is not v2 starts its attack directly, as before.
## An attack press (SimControl.control): the director's request, then a player's acknowledgement on its own tick
## (Controls' T1: started, or queued with the tick it is due).
static func requestAttack(S: SimState, A, kind: String) -> void:
	var ex0 = S.dirS.ex
	var who0: int = DirBands.who(S)
	_request(S, A, kind)
	_ack(S, A, kind, ex0, who0)


static func _request(S: SimState, A, kind: String) -> void:
	# A press during a live clash belongs to the clash (docs/controls/tech-and-pulse-input.md section 2): it is spent,
	# never queued, so mashed clash presses do not fire as attacks after it.
	if DirBeam.inClash(S, A):
		return
	if DirDriver.takes(S, A, kind):
		return   # RB + B: the Driver gathers
	if DirHorde.takes(S, A, kind):
		return   # the horde: a press is a pack blow, never a request (sim/director/horde.gd)
	if DirOutside.takes(S, A, kind):
		return   # 2v2: a blow from outside, on an enemy of the other fight
	var big: bool = DirBrawl.isB(A, kind)   # B with no stance held is the heavy (brawl-second-pass.md section 2)
	if not DirBrawl.holding:
		DirAlchemy.log(S, A, SimAct.HEAVY if big else KIND.find(kind), A.act.mode, big)   # the press log (a hold's own press is the director's, and not in it)
	if DirRally.queues(S, A, kind) or DirChaseTap.holds(S, A, kind):
		return   # 10-26 item 7: a link press while his rally's send still holds him waits for his first free tick
	if DirBrawl.takes(S, A, kind):
		return   # a brawl is on and he is in it: the press is a blow on his own line, never a request
	if not DirBrawl.holding:
		DirBrawl.pressedOut(S, A, kind)   # an X that stays down is a hold; any other press ends one
	if DirChase.takes(S, A, kind):
		return   # 7c: LT with X or Y while his own launch flies: the chase, a zip at the body
	if DirZip.takes(S, A, kind):
		return   # a zip: its start with LT held in the mid band, a zipper's own press, or his rival's answer where he stands
	if DirBrawl.moveLocked(S, A) and (kind != "sig" or big) and A.act.mode != 1 and DirBands.band(A, SimRoster.opp(S, A)) != DirBands.CLOSE:
		if DirBrawl.keeps(S, A):
			if big:
				DirBrawl.noteBig(A, S.tick)
			if not SimAct.push(A, SimAct.HEAVY if big else KIND.find(kind), A.act.mode, 0, S.tick):
				DirRefuse.burst(S, A, "queue_full")
			return   # a skid they may yet pay their way out of: the press is kept for the tick of control
		DirBrawl.moveRefused(S, A, kind)
		return   # the first move is the rival's (the fourth round): sent by his blow, he can't start an approach yet. He can shoot, and strike in reach
	if big:
		# Out of reach B is the heavy's lunge: it travels as today's heavy lunge does, and it arrives as the heavy.
		DirBrawl.noteBig(A, S.tick)
		kind = "heavy"
	if not A.act.v2:
		_start(S, A, kind)
		return
	if A.act.mode == 1 and kind != "sig" and DirBlast.on() and DirBrawl.keeps(S, A):
		if not SimAct.push(A, KIND.find(kind), 1, 0, S.tick):
			DirRefuse.burst(S, A, "queue_full")
		return   # an energy press in a skid's dig, get-up or take-off: kept for the tick of control too (DirBlast.keptOut)
	var m: float = A.input.mx * SimMathx.jsign(SimWrap.sdx(A.x, SimRoster.opp(S, A).x))
	var entry: int = 1 if m > SimAct.awayDead else (-1 if m < -SimAct.awayDead else 0)   # toward, neutral or away (step 4 reads it)
	if kind != "sig" and A.act.mode == 1 and DirBlast.press(S, A, KIND.find(kind)):
		return   # the energy family, outside an exchange: the press fires a blast from where he stands, in any band
	if kind != "sig" and DirBands.meetReturn(S, A, KIND.find(kind), entry):
		return   # his rival is on his way back from a send: they meet in the middle (bands.return)
	if kind != "sig" and not DirBury.followUp(S, A, SimRoster.opp(S, A)) and DirBands.farPressNow(S, A, KIND.find(kind), entry):
		return   # the far band: the press fires on its tick as a taunt, an answer or (held) a charge; it never waits
	if kind == "sig":
		DirBeamPlay.answerRefused(S, A)
	if not SimAct.push(A, KIND.find(kind), A.act.mode, entry, S.tick):
		var why: String = cantWhy(S, A)
		DirRefuse.burst(S, A, "queue_full" if why == "busy" else why)   # three wait already: this one goes, and says why, once a burst
	_drain(S)


## Why he can't act on a press now, as a reason code for Controls' table (docs/controls/refusals.md): launched (flying from a launch or
## a drop), down, stunned, or locked (in an exchange, his or a planned one); busy for anything else.
static func cantWhy(S: SimState, f) -> String:
	if f.state == "launched" or f.state == "dropped":
		return "launched"
	if f.state == "down":
		return "down"
	if f.stunTicks > 0:
		return "stunned"
	if f.state == "locked" or DirBrawl.exOf(S) != null:
		return "locked"
	return "busy"


## Controls' refusal contract (docs/controls/refusals.md; press.refusedCue): a player's press the director lets go of, said at that tick as
## the cue press_refused, actor the presser, source the code: stun_limit, queue_expired or block_lockout. Never the computer's.
static func refused(S: SimState, f, code: String) -> void:
	if f == null or f.ai != null or not bool(pressCfg().get("refusedCue", false)):
		return
	SimFx.cue(S, f, "press_refused", "", code)


## The press block (data/director/interrupts.json press): a player's attack press reacts on its own tick.
static func pressCfg() -> Dictionary:
	return DirInterrupt.data().get("press", {})


## A player's request still waiting after the drain, on its press tick: the cue press_ack "queued" (source its cell),
## n the tick it is due to start when the wait is the cooldown (else -1) and amount the ticks to it. Animation shows the
## anticipation from it, and the HUD marks the cell. The AI's presses are not acknowledged.
## A player's attack press, on its tick: press_ack "started" when it began an exchange or an approach (ex0 and who0: the
## exchange and the approach before it), "queued" when it waits (n the tick it is due when the wait is the cooldown, else
## -1; amount the ticks to it); nothing when the brawl, the zip or the chase acknowledged it already, or it was a blow on a
## brawl's line (its own events say so). The AI's presses are not acknowledged.
static func _ack(S: SimState, A, kind: String, ex0, who0: int) -> void:
	if A.ai != null or not bool(pressCfg().get("ackQueued", false)):
		return
	var slot: int = S.fighters.find(A)
	for e0 in S.out.fx:
		if String(e0.type) == "cue" and String(e0.kind) == "press_ack" and int(e0.actor) == slot:
			return
	var q: Array = A.act.queue
	var queued: bool = not q.is_empty() and int(q[q.size() - 1][3]) == S.tick
	var started: bool = (ex0 == null and S.dirS.ex != null and S.dirS.ex.A == A) or (who0 != slot and DirBands.who(S) == slot)
	if not queued and not started:
		return
	var e = DirBrawl._ev(S, A, "press_ack", "queued" if queued else "started", DirBrawl._cell(kind))
	e.target = float(S.fighters.find(SimRoster.opp(S, A)))
	var wait: int = 0 if started else (DirPress.waitTicks(S, A) if (S.dirS.ex == null and DirPress.held(S, A)) else -1)   # 7a: a player's capped wait
	e.n = S.tick + wait if wait >= 0 else -1
	e.amount = float(wait)


## The entry of the request being started (+1 toward, 0, -1 away); 0 outside _drain. Not state: it lives for one call.
static var planEntry: int = 0
## Step 3, for the plan of the exchange being started (not state; each lives for one _start): the context template to
## plan from ("riposte"), whether that riposte launches, and the ticks staleness adds to the wind-up.
static var planContext: String = ""
static var planLaunch: bool = false
static var planStale: int = 0
static var planTick: int = -1   # the tick of the request being started (its press in the log), -1 outside _drain
static var engaging: bool = false   # true while an approach's end starts its exchange (DirBands._engage); not state
static var ownBeam: bool = false    # true while the stick beam's own move starts its exchange (DirBeamMove): no 45, no signature wait, no cooldown; not state
static var planFu: bool = false     # ... and whether it was the free blow at a buried rival (DirBands.hold)
static var planOpen: int = 0        # ... and the opening that approach began with (DirInterrupt.OPEN_*, or 0)
static var planDefStance: int = -1   # ... and the stance a buried defender is read in (DirBury.stance), -1 otherwise
static var planMeet: bool = false   # ... and whether it is the meeting after an answered taunt: the rival is pressing too
static var planMeetEdge: float = 0.0   # ... and the edge of a rival met while he held a heavy charge (off the attacker's clash chance)
static var planCharge: bool = false   # ... and whether the approach was a held charge: it keeps its template (DirBrawl.starts)


## ex becomes the running exchange, numbered for keyed draws (D1a): a zip's (startZip) and the beam trial's struggle (DirBeamSpace).
static func install(S: SimState, ex) -> void:
	S.dirS.ex = ex
	S.dirS.exN += 1; ex.n = S.dirS.exN


## A zip's arrival (DirZip): the exchange its ticks in reach run in. It is made as _start makes one, with no approach,
## no cooldown and no template; the zip fills it (DirBrawl.beginQuiet). A zipper has no guard in reach.
static func startZip(S: SimState, A, D, kind: String):
	if S.hordeOn:
		return null   # the horde: no exchange (reached only through DirZip.takes; belt and braces)
	var ex := newEx(A, D, kind)
	A.exT = S.T
	D.exT = S.T
	ex.sA = 0.0
	ex.sD = D.stance
	A.face = SimDamage.jor(SimMathx.jsign(SimWrap.sdx(A.x, D.x)), A.face)
	D.face = -A.face
	var dState: String = D.state
	A.state = "locked"
	D.state = "locked"
	D.dPrev = dState
	install(S, ex)
	SimWounds.onExchangeStart(S, ex)
	DirAlchemy.markFlow(A)
	DirAlchemy.markFlow(D)
	for s in range(S.fighters.size()):
		if S.fighters[s].brink:
			ex.startBrink |= 1 << s
	DirInterrupt.onStart(S, ex, KIND.find(kind), A.act.mode, 0)
	return ex


## Starts a queued request the director can take. When both fighters have one waiting, the fighter who did not start
## the last exchange goes first; if neither did, the older request, then the slots alternating. A request
## that cannot start yet (the cooldown, an exchange running, a target in the air) waits in its queue until it expires.
static func _drain(S: SimState) -> void:
	if S.dirS.ex != null or S.game.ko != null:
		return
	# Step 3: a fighter with an opening (a riposte, a reversal, a punish) starts through the cooldown.
	if S.dirS.cool > 0.0 and DirInterrupt.opening(S, S.fighters[0]) == 0 and DirInterrupt.opening(S, S.fighters[1]) == 0 and not DirBury.followUp(S, S.fighters[0], S.fighters[1]) and not DirBury.followUp(S, S.fighters[1], S.fighters[0]) and not DirPress.anyFree(S):
		return   # (a player's request free of the cooldown goes on: DirPress)
	var q0: Array = SimAct.peek(S.fighters[0])
	var q1: Array = SimAct.peek(S.fighters[1])
	if q0.is_empty() and q1.is_empty():
		return
	var order: Array = [0, 1]
	var l0: int = DirInterrupt.gi(S.fighters[0], DirInterrupt.LAST_START)
	var l1: int = DirInterrupt.gi(S.fighters[1], DirInterrupt.LAST_START)
	# The starts floor (agency-pass.md section 11, 4): when both have a press waiting, the one who did not start the
	# last exchange starts this one, whichever press is older. A patient player is not shut out by a masher.
	if q0.is_empty() or (not q1.is_empty() and (l1 < l0 or (l1 == l0 and (q1[3] < q0[3] or (q1[3] == q0[3] and S.tick % 2 == 1))))):
		order = [1, 0]
	for k in order:
		var f = S.fighters[k]
		while not SimAct.peek(f).is_empty():
			planEntry = int(SimAct.peek(f)[2])   # step 2b: the direction held at the press, for the plan's atkEntry
			planTick = int(SimAct.peek(f)[3])
			var r: int = _start(S, f, KIND[int(SimAct.peek(f)[0])])
			planEntry = 0
			planTick = -1
			if r == WAIT:
				break
			SimAct.pop(f)
			if r == STARTED or r == APPROACH:
				return


## Once per live tick, from dirUpdate: the layout's upgrade edge (a hold or a swipe makes the newest request heavier, or
## queues a new one if it has already started), the expiry of waiting requests, and the drain.
static func _queues(S: SimState) -> void:
	for f in S.fighters:
		if not f.act.v2:
			continue
		var up: int = f.input.upgrade
		if up > 0 and (DirHorde.takes(S, f, "heavy" if up == 1 else "sig") or DirBrawl.takes(S, f, "heavy" if up == 1 else "sig")):   # (the horde is asked first, as the brawl is)
			continue   # in a brawl the hold's edge is a heavy press of its own
		if up > 0 and not SimAct.upgrade(f, SimAct.HEAVY if up == 1 else SimAct.SIG) and not DirBands.upgrade(S, f, SimAct.HEAVY if up == 1 else SimAct.SIG) and not DirBlast.upgrade(S, f, SimAct.HEAVY if up == 1 else SimAct.SIG):
			SimAct.push(f, SimAct.HEAVY if up == 1 else SimAct.SIG, f.act.mode, 0, S.tick)
		if up == 1:
			DirAlchemy.held(f)   # the press log: the newest press was held
		# A waiting request expires, except the attacker's own links during its exchange, and the defender's answer during
		# a beam's tell (step 2b: the tell is longer than the expiry). Nothing expires during an approach: the approaching
		# fighter's later presses are his links, and the rival's press is his answer, read when the exchange starts.
		var ex = S.dirS.ex
		if not (ex != null and (ex.A == f or (ex.kind == "sig" and ex.D == f and ex.branch == ""))) and DirBands.who(S) < 0:
			var n0: int = f.act.queue.size()
			SimAct.expire(f, S.tick, SimSkid.keepLife(S, f, QUEUE_LIFE))   # (a skid keeps the presses of its dig's end and its get-up for the tick of control; else QUEUE_LIFE)
			if f.act.queue.size() < n0:
				refused(S, f, "queue_expired")   # his request ran out before it could start
		DirBlast.keptOut(S, f)
	_drain(S)


## Starts A's attack if the director can take it now. STARTED: an exchange began. DROPPED: the request was spent without
## one (no ki for a signature, the signature still recharging, lock lost). WAIT: not yet (a queued request keeps waiting).
static func _start(S: SimState, A, kind: String) -> int:
	if S.hordeOn:
		return DROPPED   # the horde: in a horde match nothing starts an exchange; the request is spent (sim/director/horde.gd)
	if kind == "sig" and not ownBeam and DirBeamMove.stickOnly():
		DirBrawl.noteBig(A, S.tick)
		kind = "heavy"   # stickOnly: a signature that isn't the stick's own beam is B's heavy (a face route that reached the queue, the Simple layouts' hold edge): RT + B is the plain B, with no refusal word (rulings-2026-12-20 section 7)
	if S.dirS.ex != null or S.game.ko != null:
		return WAIT
	# An approach is on (DirBands): every request waits for its end, except the rival's signature, which ends it.
	if not engaging and DirBands.who(S) >= 0 and (kind != "sig" or DirBands.pending(A)):
		return WAIT
	var opn: int = planOpen if engaging else (DirInterrupt.opening(S, A) if kind != "sig" else 0)   # an approach carries its opening to the engage
	var D = SimRoster.opp(S, A)
	# The buried fighter (DirBury): his rival's first press in time is the free follow-up, through the cooldown and from
	# where he stands; and a fighter just out of his crater is safe for a moment.
	var fu: bool = kind != "sig" and (not engaging or planFu) and DirBury.followUp(S, A, D)
	if DirBury.safe(S, D):
		return WAIT
	if kind != "sig" and DirHands.off(S, D):
		return WAIT   # a body that skids with LT down, or is just up from it: the press waits (energy isn't held)
	if opn == 0 and not fu and not ownBeam and DirPress.held(S, A):   # the cooldown, as it holds him (the stick beam fires on its release) (DirPress: a player's cap, and the opening skip)
		return WAIT   # (a player's press is not held by the match's opening cooldown: no exchange yet, the opening beat is the intro's)
	if A.stunTicks > 0 and DirInterrupt.on():
		return WAIT   # step 3: a staggered fighter's requests wait
	if A.state != "free" and A.state != "charging":
		return WAIT
	if DirRecoil.flipping(S, A):
		return WAIT   # in the air of his recoil flip: the press waits for his landing
	if DirWallKick.pushing(S, A):
		return WAIT   # in his wall kick's push: the press waits for its end (5c)
	if D.state == "launched" or D.state == "locked" or DirZip.untouchable(D) or DirZip.leaving(S, D):
		return WAIT   # (no strike reaches a zipper on his way out, or about to leave)
	if kind == "sig" and not ownBeam and A.ki < 45.0 and not SimFighter.sigFree(A):   # the last stand's signature is free
		if A.ai == null:
			SimFx.banner(S, "NEED 45 KI", "#9fb4ff", 0.6)
			if DirStick.firing and bool(pressCfg().get("refusedCue", false)):
				SimFx.cue(S, A, "stick_refused", "beam", "ki")   # the stick's beam on the signature's path: said, with UI's word
		return DROPPED
	# The signature cooldown (questionnaire 5; fighter.json sigCooldown): 2 to 4 signatures a match, each an event.
	if kind == "sig" and not ownBeam and S.T < A.sigReadyT and not SimFighter.sigFree(A):   # ... and off cooldown
		if A.ai == null:
			SimFx.banner(S, "SIGNATURE RECHARGING", "#9fb4ff", 0.6)
			if DirStick.firing and bool(pressCfg().get("refusedCue", false)):
				SimFx.cue(S, A, "stick_refused", "beam", "cooling")   # recharging: UI's "Cooling" (hud-spec section 84)
		return DROPPED
	if kind == "heavy" and A.ki < 4.0:
		kind = "light"
	if D.hidden:
		A.ki = SimMathx.jmax(0.0, A.ki - 2.0)
		S.dirS.cool = 0.5
		DirPress.onCool(S)
		if A.ai == null:
			SimFx.banner(S, "LOCK LOST — TARGET HIDDEN", "#9fb4ff", 0.9)
		SimFx.lockLost(S, A, D)
		SimFx.searching(S, A, D, D.lastSeen.x if D.lastSeen != null else D.x)
		return DROPPED
	# A hold is always a charge (rulings-2026-12-13.md section 7): beside his rival, a press still held waits for the line between a flick and a hold before a planned exchange starts, or plants.
	if kind != "sig" and not engaging and not ownBeam and DirBands.on() and (fu or DirBands.pressBand(S, A, D) == DirBands.CLOSE):
		var hp: int = planTick if planTick >= 0 else S.tick
		DirBrawl.notePress(A, hp)
		var hr: int = DirBrawl.holdRead(S, A, D, kind, hp, opn, fu)
		if hr == 2 and DirBrawl.plantClose(S, A, hp):
			return APPROACH
		if hr == 1:
			DirBands.hold(S, A, D, KIND.find(kind), planEntry, hp, opn, fu)
			return APPROACH
	# The ranged press (agency-pass.md section 1): outside the close band only the attacker's approach starts. Nothing
	# is decided, and the rival stays free, until it ends; the exchange then starts here again (engaging). An opening
	# (a riposte, a reversal, a punish) begins its approach through the cooldown and is kept for the engage.
	if kind != "sig" and not engaging and DirBands.on() and not fu:
		var pt: int = planTick if planTick >= 0 else S.tick
		var bd: int = DirBands.pressBand(S, A, D)   # (the gravity well: the press's band, with the stick held away inside it the far tap)
		# The far taunt is a challenge: the rival's attack press while it plays answers it, and both rush to meet.
		if DirBands.taunting(D) and opn == 0 and not DirBands.heldAwayIn(S, A, D):
			if bd != DirBands.CLOSE:
				if not DirBands.answerHold(S, A, D, KIND.find(kind), planEntry, pt):
					DirBands.meet(S, A, D, KIND.find(kind), planEntry, pt)
				return APPROACH
			DirBands.endTaunt(S, D, true)   # already in reach: the exchange itself is the answer
		# A far press fires on its own tick (requestAttack): a taunt, an answer or a charge. A request that waited in the
		# queue and comes up in the far band was pressed somewhere else, and is dropped.
		if bd == DirBands.FAR and opn == 0 and A.act.v2 and DirBands.farOn() and not DirBrawl.keptOver(S, A, pt):
			return DROPPED
		if bd != DirBands.CLOSE:
			DirBands.begin(S, A, D, KIND.find(kind), planEntry, pt, opn)
			if opn != 0:
				DirInterrupt.si(A, DirInterrupt.OPEN_UNTIL, 0)
			return APPROACH
	DirBands.endTaunt(S, A, false, "cut")   # his own taunt, if one was playing, ends as his attack starts
	if A.hidden:
		if A.canHide:
			A.hidden = false
			if A.hiddenFor > 1.8:
				A.ambushUntil = S.T + 1.0
		else:
			SimHiding.regainLock(S, A)   # the target attacking brings the lock back (spec-wounds.md §1c)
	if S.T < A.ambushUntil:
		A.ambush = true
		A.ambushUntil = 0.0
		SimFx.banner(S, "AMBUSH FROM COVER", "#ffd45a", 1.1)
	A.hideT = 0.0
	A.state = "free"
	if fu:
		kind = "heavy"   # the follow-up is a heavy blow whatever was pressed, and it is free
	elif kind == "heavy":
		A.ki -= 4.0
	if kind == "sig" and not ownBeam:   # (the stick beam's own move pays its stage's price, and has no signature wait)
		if SimFighter.sigFree(A):
			SimFighter.lastStandUse(S, A)   # the last stand: no cost, and the window closes
		else:
			A.ki -= 45.0
		A.sigReadyT = S.T + DirBeam.sigCooldown(A)
	if DirBands.pending(D):
		DirBands.drop(S, D, A.name + "'s signature stops it", "his signature")
	var ex := newEx(A, D, kind)
	A.exT = S.T
	D.exT = S.T
	ex.sA = A.stance   # R8: the stances hit() uses for the whole exchange
	ex.sD = D.stance
	planDefStance = -1 if fu else DirBury.stance(D)   # a buried defender guards only from the ruled tick, and never dodges or presses
	if planDefStance >= 0:
		ex.sD = float(planDefStance)
	A.face = SimDamage.jor(SimMathx.jsign(SimWrap.sdx(A.x, D.x)), A.face)
	D.face = -A.face
	var dState: String = D.state
	A.state = "locked"
	D.state = "locked"
	D.dPrev = dState
	S.dirS.ex = ex
	S.dirS.exN += 1; ex.n = S.dirS.exN   # D1a (granted line): the exchange index for keyed draws (SimRng.keyed)
	SimWounds.onExchangeStart(S, ex)   # pitch A: which limbs were already battered (only those can be crippled)
	DirAlchemy.markFlow(A)   # section 22: the flow each held as it began counts in its contests
	DirAlchemy.markFlow(D)
	# The brink chapter: who was on the brink as it began (the exchange that causes a brink never sets up or finishes).
	for s in range(S.fighters.size()):
		if S.fighters[s].brink:
			ex.startBrink |= 1 << s
	# The brawl (DirBrawl): in the close band a light or a heavy against a rival who stands or guards is the first blow
	# of a brawl, not a planned exchange. Both fighters then have a strike line, and every press is a blow.
	if DirBrawl.starts(S, ex, kind, opn, fu, dState):
		DirInterrupt.onStart(S, ex, KIND.find(kind), A.act.mode, planEntry)
		DirBrawl.begin(S, ex, kind)
		SimFx.attack(S, A, D, kind, STN[int(D.stance)], ex.tag, A.ambush)
		if A.ambush:
			SimFx.ambush(S, A, D)
			SimFx.danger(S, D, "ambush", 0.0)
		planDefStance = -1   # cleared as the plan's path clears it: it is read only inside _start, so none is carried out of it
		return STARTED
	if kind != "sig" and DirData.hasNeutral() and opn == 0 and not fu and planDefStance < 0:
		DirAI.react(S, D, dState)   # step 2b: the AI defender's press, before the plan reads defQueued (dState: its state before the lock)
	# Step 3: staleness, and an opening spent on this attack (the riposte plans from its own template).
	planStale = DirInterrupt.onStart(S, ex, KIND.find(kind), A.act.mode, planEntry)
	planContext = "riposte" if (opn == DirInterrupt.OPEN_RIPOSTE or opn == DirInterrupt.OPEN_RIPOSTE_LAUNCH) else ""
	if planCharge:
		DirBrawl.noteCharge(A, ex)   # a far charge's arrival: its first blow is worth more (DirBrawl.worth)
	planLaunch = opn == DirInterrupt.OPEN_RIPOSTE_LAUNCH
	if opn != 0:
		DirInterrupt.si(A, DirInterrupt.OPEN_UNTIL, 0)
	if kind != "sig" and DirInterrupt.on():
		DirAlchemy.report(S, ex)
	var chk = null
	if planCheck.is_valid():
		chk = _planByCode(S, ex, "sig" if kind == "sig" else "melee")
	if kind == "sig":
		DirBeam.planBeam(S, ex)
	elif fu:
		DirBury.plan(S, ex)   # the director's interim piece: one heavy blow he cannot answer, no launch
		DirData.defLabel = "BURIED"
		ex.loser = S.fighters.find(D)
	else:
		var fav: String = DirMelee.planMelee(S, ex)
		if DirBrawl.returning(S, A):
			DirBrawl.returnTell(S, ex, A, D)   # his first blow back from a send has a tell (bands.return)
		ex.loser = S.fighters.find(D) if fav == "attacker" else (S.fighters.find(A) if fav == "defender" else -1)
	planDefStance = -1
	planContext = ""
	planLaunch = false
	planStale = 0
	if chk != null:
		planCheck.call(chk, ex, S.rng.a, "sig" if kind == "sig" else "melee")
	DirBlur.onStart(S, ex, kind)   # a light press in the blur style starts a blur string: its cadence and its pattern
	DirRecipe.dress(S, ex)   # the alchemist: each strike of the plan takes a piece from the pool its fighter's style calls
	DirCamIntent.exchange(S, ex)   # the camera-intent feed: the planned beats and their climax (render-only)
	var stanceLabel: String = DirData.defLabel if DirData.defLabel != "" else ("CHARGING" if dState == "charging" else STN[int(D.stance)])   # step 2b: NEUTRAL too
	SimEvents.feed(S, A.name + " " + kind.to_upper() + " vs " + stanceLabel, ex.tag + ("  (ambush)" if A.ambush else ""))
	SimFx.attack(S, A, D, kind, stanceLabel, ex.tag, A.ambush)
	if A.ambush:
		SimFx.ambush(S, A, D)
		SimFx.danger(S, D, "ambush", 0.0)
	return STARTED


## The stick beam's own move starts its exchange (DirBeamMove.tryFire, with ownBeam set): the signature's plan, from its fire.
static func startBeam(S: SimState, A) -> int:
	return _start(S, A, "sig")


## Runs one beat (module-spec section 4). Fighters are read from ex when the beat runs.
static func runBeat(S: SimState, ex, b) -> void:
	var A = ex.A
	var D = ex.D
	var a = b.args
	match b.op:
		"rush":
			if (A.state == "launched" or A.state == "down") and not DirData.contact().is_empty():
				return   # a fighter in flight or down makes no closing move
			if DirMelee.approachOver(S, ex, a):
				return   # the stick was up or down at the press: he comes in over (or under) the rival and lands on the far side
			if carryStops(S, ex, A, a):
				for bb in ex.beats:
					bb.done = true   # carryRound: he let go of him: he stays where he is, the set piece is over, and he is free
				SimFx.cue(S, A, "carry_round", "stayed", "")
				return
			var r := SimState.Rush.new()
			r.tgt = D
			r.off = DirMelee.sideOff(A, D, a.off, String(a.get("side", "own")))
			r.end = S.T + a.dur
			A.rush = r
			SimFx.rush(S, A, D, S.tick + int(a.dur / SimConst.DT))
		"wind":
			DirMelee.opWind(S, ex, a)
		"press":
			var who = A if a.who == "A" else D
			# The AI's ender: a heavy once the string is full. How often it uses an earner is its level's earnerUse (section 13, rule 7).
			var ender: bool = a.get("queue", false) and DirInterrupt.on() and DirLaunch.data().get("earned", {}).get("enabled", false) and DirLaunch.aiEnder(who) and S.rng.next() < float(DirAI.lv().get("earnerUse", 1.0))
			if a.get("queue", false) or a.get("blast", false):
				DirAlchemy.aiBeat = (1 if a.onBeat else 0) if a.has("onBeat") else -1
				DirAlchemy.log(S, who, SimAct.HEAVY if (a.get("blast", false) or ender) else SimAct.LIGHT, 1 if a.get("blast", false) else who.act.mode)
				DirAlchemy.aiBeat = -1
			if a.get("sig", false):
				SimAct.push(who, SimAct.SIG, who.act.mode, 0, S.tick)   # step 2b: the AI answers a beam with its own signature
			elif a.get("blast", false):
				SimAct.push(who, SimAct.HEAVY, 1, 0, S.tick)   # ... or with a heavy blast when its signature is not ready
			elif a.get("queue", false):
				SimAct.push(who, SimAct.HEAVY if ender else SimAct.LIGHT, who.act.mode, 0, S.tick)   # the AI's chain press is a queued request, as a player's is; a heavy when the string is full (its ender)
			else:
				who.lastAtkT = S.T
		"strike":
			if a.get("brawl", false):
				if DirBrawl.sureWaits(S, ex, b) or DirBrawl.chargeWaits(S, ex, b):
					return   # a sure blow still out of reach comes a tick later, and so does a charge whose last step alone fell short
				DirBrawl.contact(S, ex, b)   # a brawl's blow: it lands, and its line, its string and its close follow
				DirBrawl.carryOn(ex)   # the strike placed its attacker and stopped him: the pair's drift carries on
				DirBrawl.afterBlow(S, ex, b)   # a press kept behind this blow is thrown as it lands
			else:
				DirMelee.weigh(S, a.o, DirMelee.weightOfClass(a.o))   # hit-stop by weight: by the atom's class (5b)
				DirMelee.strike(S, ex, A if a.a == "A" else D, A if a.d == "A" else D, DirBrawl.worth(S, ex, b, a.dmg), a.o)   # outside a brawl a blow is worth its form
		"launch":
			DirMelee.launchBeat(S, ex, D if a.rev else A, A if a.rev else D, a.force, false, a)
		"window":
			openWindow(S, ex)
		"buryDeepen":
			DirBury.opDeepen(S, ex)
		"nop":
			pass
		"slip":
			DirMelee.opSlip(S, ex, a)
		"dodge":
			DirMelee.opDodge(S, ex, a)
		"dodgeLand":
			DirMelee.opDodgeLand(S, ex, a)
		"rushLand":
			DirMelee.opRushLand(S, ex, a)
		"knockBack":
			DirLaunch.knock(S, D if a.get("w", "A") == "D" else A, A if a.get("w", "A") == "D" else D)   # Combat's op (brawl endings): w sends the other
		"stagger":
			var sg = A if a.get("w", "D") == "A" else D
			sg.stunTicks = maxi(sg.stunTicks, int(a.get("ticks", 0)))   # Combat's op: w cannot act for ticks
		"guardBreak":
			DirMelee.opGuardBreak(S, ex, a)
		"clashWave":
			DirMelee.clashWave(S, ex)
		"chainStrike":
			var lo := {"noParry": true, "ignoreStance": true, "big": true, "stop": 0.08}
			DirMelee.weigh(S, lo, "light")   # hit-stop by weight: a link's blow is a light's
			DirMelee.strike(S, ex, A, D, DirBrawl.worth(S, ex, b, 52.0 + ex.combo * 7.0), lo)   # with the brawl on, a link's blow is one brawl light
		"beamCharge":
			DirBeam.opBeamCharge(S, ex, a)
		"beamFire":
			DirBeam.opBeamFire(S, ex, a)
		"beamImpact":
			DirBeam.opBeamImpact(S, ex, a)
		"beamDodge":
			DirBeam.opBeamDodge(S, ex, a)
		"beamDodgeStep":
			DirBeam.opBeamDodgeStep(ex, a)
		"beamEscape":
			DirBeam.opBeamEscape(S, ex, a)
		"clashResolve":
			DirBeam.opClashResolve(S, ex, a)
		"beamReach":
			DirBeamPlay.opReach(S, ex, a)
		"beamArrive":
			DirBeamPlay.opArrive(S, ex, a)
		"finisher":
			_opFinisher(S, ex, a)
		"cue":
			_opCue(S, ex, a)
		"contestOpen":
			_opContestOpen(S, ex, a)
		"finalBlow":
			_opFinalBlow(S, ex, a)
		"fixedLaunch":
			var fw2 = A if a.w == "A" else D
			var fl2 = D if a.w == "A" else A
			DirLaunch.doLaunch(S, fw2, fl2, {"ux": a.ux * (fw2.face if a.get("faceRelative", false) else 1.0), "uy": a.uy}, SimPower.sendForce(S, fw2, a.force, "finisher.fixed"), true)
		"separate":
			var sw = A if a.w == "A" else D
			var sl = D if a.w == "A" else A
			sw.vx = -sw.face * a.speed
			sl.vx = sw.face * a.speed
		"finRush":
			var fw = A if a.w == "A" else D
			if (fw.state == "launched" or fw.state == "down") and not DirData.contact().is_empty():
				return   # a fighter in flight or down makes no closing move
			var fr := SimState.Rush.new()
			fr.tgt = D if a.w == "A" else A
			fr.off = DirMelee.sideOff(fw, fr.tgt, a.off, String(a.get("side", "own")))
			fr.end = S.T + a.dur
			fw.rush = fr
			SimFx.rush(S, fw, fr.tgt, S.tick + int(a.dur / SimConst.DT))
		"breakLaunch":
			DirMelee.launchBeat(S, ex, A if a.w == "A" else D, D if a.w == "A" else A, a.force, true, {"share": "breakLaunch"})
		"contest":
			if a.get("mode", "ko_now") == "branch":
				_opContestBranch(S, ex, a)
			else:
				_opContest(S, ex, a)
		_:
			push_error("runBeat: unknown op " + b.op)


## No chain window when the launched target is already out of reach: a chain rush is a 0.24 s blink, and catching a
## long haul in mid-air would cut it short (balance-targets.md section 10: long gap closes are pursuit flights).
const CHAIN_REACH: float = 2500.0


static func openWindow(S: SimState, ex) -> void:
	if ex.D.state == "launched" and absf(SimWrap.sdx(ex.A.x, ex.D.x)) > CHAIN_REACH:
		return
	if DirInterrupt.lastBlowBlocked(S, ex):
		return   # step 3: a blocked string opens no chain window; its attacker is left behind (DirInterrupt.onEnd)
	if DirInterrupt.on() and DirInterrupt.gi(ex.A, DirInterrupt.LAST_END) == DirInterrupt.END_KNOCK and not DirLaunch.data().knockBack.get("chain", false):
		return   # a knock-back opens no chain window: the rival was sent off, not juggled
	var e := SimState.Ext.new()
	e.start = S.T
	e.until = S.T + 0.6
	ex.ext = e
	SimFx.windowOpen(S, ex.A, "chain", 0.6, int(ex.combo))
	if ex.A.ai != null and S.rng.next() < SimMathx.jclamp(0.62 - 0.14 * ex.combo, 0.05, 0.6):
		var pa: Dictionary = {"who": "A", "queue": ex.A.act.v2}
		var late: float = S.rng.range_(0.12, 0.35)
		schedule(ex, ex.t if DirBlur.aiPress(S, ex, pa) else ex.t + late, "press", pa)   # in a blur string its press is on the beat at its level's rate


static func chain(S: SimState, ex) -> void:
	var A = ex.A
	ex.combo += 1.0
	ex.ext = null
	A.ki -= 6.0
	var t: float = ex.t
	var before: Array = ex.beats.duplicate()   # the link's own beats are the ones planned after this (DirBlur.onLink)
	SimFx.banner(S, SimMathx.jstr(ex.combo) + " HIT CHAIN", "#ffd45a", 0.7)
	var chk = null
	if planCheck.is_valid():
		chk = _planByCode(S, ex, "chain")
	DirData.planChain(ex, S.powerOn)
	if chk != null:
		planCheck.call(chk, ex, S.rng.a, "chain")
	DirBlur.onLink(S, ex, before)   # in a blur string the link's blow lands on the cadence
	DirRecipe.dress(S, ex)   # the link's strikes take their pieces
	DirInterrupt.onChainLink(S, ex)   # step 3: the defender's burst at its link (the AI, the Simple layout's autoBurst)


## A blur always closes (agency-pass.md section 13, rule 2). True when the chain window has just lapsed with no link
## taken and the string stands at enderAfter landed strikes or more with both fighters still in reach. Once a string, and inside the chain's
## cap (blur-loop, 2026-11-30): an ender that stays (a guard break's launch beat reads its light as a heavy, and one rule for B staggers)
## opens another window, and it used to play again at every lapse, link after link, for as long as nobody pressed.
static func _blurDue(S: SimState, ex) -> bool:
	var bl: Dictionary = DirLaunch.data().get("blur", {})
	if bl.is_empty() or not DirInterrupt.on() or ex.kind == "sig" or ex.cancel or S.game.ko != null or finisherPlanned(ex):
		return false
	var A = ex.A
	if A.state != "locked" or A.stunTicks > 0 or ex.D.state == "launched":
		return false
	if ex.combo >= 5.0 or _closed(ex):
		return false   # blur-loop: the chain's cap holds on its own links too, and the string has had its closing blow
	return DirInterrupt.gi(A, DirInterrupt.LAST_END) == DirInterrupt.END_STAY and DirInterrupt.gi(A, DirInterrupt.LANDED) >= int(bl.enderAfter)


## blur-loop: the string's closing blow has played in this exchange, a pressed closer or the blur's own ender (DirRecipe.dress marks it
## args.closing). Without the recipes nothing is marked, and the link cap alone holds.
static func _closed(ex) -> bool:
	for b in ex.beats:
		if b.done and b.args is Dictionary and bool(b.args.get("closing", false)) and (b.op == "chainStrike" or String(b.args.get("a", "A")) == "A"):
			return true
	return false


## The blur's own ender: one more link the player did not press and does not pay for. Its launch beat is the knock-back
## (DirMelee.launchBeat: a light after enderAfter landed strikes).
static func _blurEnder(S: SimState, ex) -> void:
	ex.ext = null
	ex.combo += 1.0
	DirInterrupt.si(ex.A, DirInterrupt.PHRASE_P, SimAct.LIGHT)
	SimEvents.feed(S, ex.A.name + " BLUR CLOSES", "no press came: the blur plays its ender")
	var chk = null
	if planCheck.is_valid():
		chk = _planByCode(S, ex, "chain")
	DirData.planChain(ex, S.powerOn)
	if chk != null:
		planCheck.call(chk, ex, S.rng.a, "chain")
	DirRecipe.dress(S, ex, true)   # the blur's own ender takes its piece


## carryRound (interrupts.json, off; Game Design, beams-third-play.md, the dodge exchange): you only go round after him if you're still
## pressing toward him. True when this rush is the attacker's follow after the defender stepped round to the far side (a dodge with side
## cross, then a rush with a side), the attacker is a player, and he isn't pressing toward the defender: the left stick past deadZone
## toward him, or an attack button or the strike stick still held.
static func carryStops(S: SimState, ex, A, a) -> bool:
	var c: Dictionary = DirInterrupt.data().get("carryRound", {})
	if not bool(c.get("enabled", false)) or A.ai != null or a == null or not a.has("side"):
		return false
	var crossed: bool = false
	for bb in ex.beats:
		if bb.done and bb.op == "dodge" and bb.args != null and String(bb.args.get("side", "")) == "cross":
			crossed = true
			break
	if not crossed:
		return false
	var i = A.input
	if i == null:
		return true
	var toward: bool = i.mx * SimMathx.jsign(SimWrap.sdx(A.x, ex.D.x)) > float(c.get("deadZone", 0.3))
	return not (toward or i.lightHeld or i.heavyHeld or i.sigHeld or i.rsHeld)


static func endEx(S: SimState, ex) -> void:
	DirBrawl.over(S, ex, "ko" if S.game.ko != null else "ended")   # a brawl that was not closed yet says so (every brawl_start has its brawl_end)
	if ex.A.state == "locked":
		ex.A.state = "free"
	if ex.D.state == "locked":
		ex.D.state = "free"
	ex.A.rush = null
	if DirStick._g(ex.A, DirStick.ST_ON) != 3:
		ex.A.beamCharge = null   # (a stick beam's hold that is still on, charging or let go and waiting to fire, keeps its charge: dropped, its let-go was the quick blast, not the beam)
	ex.A.ambush = false
	if ex.D.dPrev != null and ex.D.dPrev != "":
		ex.D.dPrev = null
	S.game.clash = null
	if ex.combo > 1.0:
		SimEvents.feed(S, "CHAIN x" + SimMathx.jstr(ex.combo) + " ended", ex.A.name + " landed " + SimMathx.jstr(ex.combo) + " linked exchanges")
		SimFx.chainEnd(S, ex.A, int(ex.combo))
	ex.A.exT = S.T
	ex.D.exT = S.T
	# S3b: a broken head dazes the fighter who lost the exchange (SimWounds.daze checks the head).
	if ex.loser >= 0 and S.game.ko == null:
		SimWounds.daze(S, S.fighters[ex.loser])
	if DirInterrupt.on() and S.game.ko == null:
		var le: int = DirInterrupt.gi(ex.A, DirInterrupt.LAST_END)
		SimFx.exchangeEnd(S, ex.A, "launch" if le == DirInterrupt.END_LAUNCH else ("knockback" if le == DirInterrupt.END_KNOCK else "continue"))
	S.dirS.ex = null
	S.dirS.cool = DirBrawl.coolAfter(ex) if DirBrawl.isBrawl(ex) else cooldownAfter(ex)   # no pause after a brawl, except after a launch
	DirPress.onEnd(S, ex)   # 7a: the cooldown holds a player at most a beat (the AI keeps all of it)
	DirCalm.onSetPieceEnd(S, ex)   # (rulings-2026-10-23 3: a beam struggle's or a clash exchange's end is a calm moment)
	DirBeamPlay.onEnd(S, ex)   # no pause after a walk through a beam
	DirInterrupt.onEnd(S, ex)   # step 3: a fully blocked string leaves its attacker behind
	DirBury.onEnd(S, ex)   # a defender taken in his crater is out of it, with his safety


## Breathing room after an exchange (balance-targets.md section 10): 0.8 s after a quick exchange, rising with its
## length (ex.t, request to release) to at most 1.5 s. Was a flat 0.22 s.
const COOL_MIN: float = 0.25   # dynamic feel (docs/combat/dynamic-feel.md §2.2): was 0.8 + 0.3 per s, at most 1.5
const COOL_PER_SEC: float = 0.1
const COOL_MAX: float = 0.6


## The numbers are data (interrupts.json pace.cooldown); the constants above stand in when the block is missing.
static func cooldownAfter(ex) -> float:
	var c: Dictionary = DirInterrupt.data().get("pace", {}).get("cooldown", {})
	var lo: float = float(c.get("min", COOL_MIN))
	return SimMathx.jclamp(lo + float(c.get("perSec", COOL_PER_SEC)) * ex.t, lo, float(c.get("max", COOL_MAX)))


static func dirUpdate(S: SimState, dt: float) -> void:
	_update(S, dt)
	DirWindows.afterTick(S)   # 4c: a freeze that starts now leaves every open window its live ticks (hit-stop by weight only)
	DirCalm.tick(S)   # 7b: the calm turn notes when each fighter came to rest
	DirBrawl.laTick(S)   # 10c: launch anywhere notes when each fighter came down from a launch
	DirWater.tick(S)   # a drop into the water surfaces within water.surfaceTicks (rulings-2026-10-26 row 6)
	DirRally.tick(S)   # 23d: the daze, and each rally's end
	DirPlane.tick(S, dt)   # with depth off, a fighter eases back to the plane after a flight (rulings-2026-10-30f row 9)
	DirSwing.tick(S, dt)   # the choreographer's swing (docs/world/ring-any-angle/encounter.md)
	DirStick.tick(S, dt)   # the right stick's strike (docs/design/right-hand-attacks-rulings.md section 2)
	DirOutside.tick(S, dt)   # 2v2: a blow from outside lands on an opening, waits or whiffs
	DirHorde.tick(S, dt)   # the horde: the run, the waves, the refills, the pack (sim/director/horde.gd)
	DirWalls.tick(S)   # the walls (ADR 0015), last: the rushes arc over, and a body left inside a building is put out
	DirPileChase.keep(S)   # ... and a chase the walls or the ground held up stays inside its own step (sim/director/pile_chase.gd)


static func _update(S: SimState, dt: float) -> void:
	DirLocation.record(S, dt)   # location variety: the fight's time per biome   # city-ai: the fight's time in each biome, the same for both fighters (the swing's biome room, section 4)
	# The time-cap stand-in (granted write): past contest.timeCapAt every decisive win against a fighter on the brink is a
	# finisher (decisive()). The full 11:00 event is Game Design's and Simulation's.
	var cap: float = DirData.timeCapAt()
	var now: float = S.T
	if SimCross.on(S):   # 2v2: one cap for both fights, on the stage's clock (Simulation's cross.json timeCapAt, S.stage.clock)
		cap = SimCross.timeCap()
		now = S.stage.clock
	if cap > 0.0 and not S.game.timeCap and now >= cap and not S.hordeOn:   # (the horde: the run has its own backstop, horde.json cap)
		S.game.timeCap = true
		SimPause.request(S, SimPause.TIMECAP, -1)   # Q10 (granted): the planet giving way always pauses, outside the bank
		SimEvents.feed(S, "TIME CAP", "every decisive win on the brink is a finisher")
	DirEnding.tick(S)   # how a match always ends (docs/design/spec-wounds.md 1b-end)
	DirDriver.tick(S)   # RB + B
	_transforms(S)
	DirRefuse.presses(S)   # every press answered: the power press and the transform, after the director's own
	DirPace.note(S)   # paceMatch: the player's own pace, for easy's strings
	DirBeamSpace.tick(S)   # the beam trial (brief 2): guard presses, launches, fronts that meet
	if S.dirS.cool > 0.0:
		S.dirS.cool -= dt
	DirBands.tick(S)   # the approach before an exchange: it counts down, and the exchange starts at its end
	DirBrawl.sentTick(S)   # the first move after a launch or a knock-back is the rival's
	DirBrawl.holdTick(S)   # a held X that outlives its brawl presses again, as a tap does (burst.holdCarries)
	DirZip.tick(S)   # a zip's phases: the tell, the way in, the ticks in reach, the way out
	DirAlchemy.tick(S)   # the flow count lapses
	DirBlast.tick(S)   # blasts winding up leave; the AI weighs a perfect block against a shot about to arrive
	DirBury.tick(S)   # a burial starts and ends
	DirLaunch.tick(S)   # an upright slide that ends early against an obstacle: the bump
	DirRecoil.tick(S)   # recoil flips: the window out of a knock-back, the flip, the landing and the counter-rush
	DirWallKick.tick(S)   # the wall kick: a dodge tap just before a sent body meets a wall that holds arms it
	DirHands.tick(S)   # hands off a skidding body: who is, since when, and until when
	DirChase.tick(S)   # 7c: each chase is re-aimed, catches, or arrives at the landing
	_setupLapse(S)   # the part of a set-up lapses with the brink
	_queues(S)   # step 2: upgrades, expiry, and the next queued request once the director can take it
	var ex = S.dirS.ex
	if ex == null:
		DirInterrupt.tick(S)   # step 3: a burst, or a guard press outside any window (the lockout), between exchanges
		return
	ex.t += dt
	DirInterrupt.tick(S)   # step 3: this tick's inputs inside the exchange (perfect block, reversal, dodge-cancel, burst)
	DirBrawl.lineEnter(S, ex)   # D1, with depth on: the pair is put in its line's frame for the brawl's part of the tick
	DirBrawl.tick(S, ex)   # a brawl's lines: held presses and heavies, the magnet, and what ends it
	DirBrawl.tellTick(S, ex)   # a signature's tell: its defender may move
	if S.dirS.ex != ex:
		DirBrawl.lineLeave(S)
		return
	DirBeamPlay.lateTick(S, ex)   # a late answer to a beam on its way
	DirMelee.contactTick(S, ex)   # contact: facing follows the opponent, and resting bodies never overlap
	var i: int = 0
	while i < ex.beats.size():
		var b = ex.beats[i]
		if not b.done and b.t <= ex.t:
			b.done = true
			runBeat(S, ex, b)
			if S.dirS.ex != ex:
				DirBrawl.lineLeave(S)
				return
		i += 1
	DirBrawl.lineLeave(S)   # D1: the frame closes, and each is put back on the line in the world
	_struggleTick(S, ex)
	DirBeam.clashTick(S, ex)   # the beam struggle: its pulses, the presses, its end
	if ex.ext != null and S.T < ex.ext.until:
		var A = ex.A
		var inReach: bool = not (ex.D.state == "launched" and absf(SimWrap.sdx(A.x, ex.D.x)) > CHAIN_REACH) and not DirHands.off(S, ex.D)   # (no link lands on a body that skids with LT down)
		# The link: a v2 slot's next queued light or heavy request (pressed before or during the window: repeats queue a short
		# combo, with no timed press); otherwise a press inside the window, as before.
		var head: Array = SimAct.peek(A)
		var pressed: bool = (not head.is_empty() and int(head[0]) != SimAct.SIG) if A.act.v2 else A.lastAtkT >= ex.ext.start
		if pressed and ex.combo < 5.0 and A.ki >= 6.0 and inReach:
			if A.act.v2:
				var rq: Array = SimAct.pop(A)
				var lp: int = DirAlchemy.at(A, int(rq[3]))
				DirInterrupt.si(A, DirInterrupt.PHRASE_P, lp if lp >= 0 and (lp & 1) == mini(int(rq[0]), 1) else mini(int(rq[0]), 1))   # the link's press, for the earned launch
			chain(S, ex)
	elif ex.ext != null and _blurDue(S, ex):
		_blurEnder(S, ex)   # the window lapsed unpressed after a blur's four landed strikes: it plays its own ender
	var pending: bool = false
	for b in ex.beats:
		if not b.done:
			pending = true
			break
	if not pending and not (ex.ext != null and S.T < ex.ext.until) and not DirBrawl.holds(S, ex):   # a brawl has no set length
		endEx(S, ex)


# ---------------------------------------------------------------- decisive exchanges and finishers (S2)
# spec-wounds.md §1: a decisive exchange ends with the loser launched (however the launch lands), a heavy or beam clash
# won, or a GUARD BREAK. A "no launch" shove is not decisive unless the exchange also meets another clause. When the
# opponent of a fighter on the brink wins a decisive exchange, the winner's finisher replaces the normal ending, and the
# fighter on the brink survives it on a contest roll. A KO happens only there.
# The finisher below is a placeholder set piece until Combat's finisher templates arrive as data.

const FIN_RUSH: float = 0.35         # the winner closes in
const FIN_HIT1: Array = [0.4, 40.0]  # [time, damage] of the first finishing strike
const FIN_HIT2: Array = [0.75, 55.0] # ... and the second
const FIN_LAUNCH: Array = [0.8, 2600.0]   # [time, force] of the break launch (long, planner's long-haul candidates)
const FIN_CONTEST: float = 1.6       # the contest resolves while the loser flies
const FIN_END: float = 2.1
const CONTEST_BASE: float = 0.30     # survival chance
const CONTEST_TILT: float = 0.10     # ... minus this per minute past the contest's tiltAfter (finishers.json contest.tiltAfter, the authored contest's own), floor 0


## W won a decisive exchange against L (why: launch, clash, guard_break, beam, beam_clash).
## own: W won it with a blow by hand held to full (DirBrawl._send), which ends the match itself where his finisher would have started (ownEnding).
static func decisive(S: SimState, ex, W, L, why: String, setup: String = "", own: bool = false) -> void:
	if S.game.ko != null or ex == null:
		return
	DirCamIntent.decisive(S, W, L, why)   # the camera-intent feed: the decisive moment, told as it happens
	SimFx.decisive(S, W, L, why)
	SimWounds.onDecisive(S, ex, W, L, why)   # S4: Spite; pitch A: the crippling roll
	ex.loser = S.fighters.find(L)
	# The brink chapter (spec-wounds.md §1b). A win by the fighter on the brink closes its opening (Spite, above, fired
	# first; a Rally has already reset it). A win against it finishes it only once it is open, and in a later exchange
	# than the set-up; before that, a win is a set-up, and the exchange that caused the brink is neither.
	_winCloses(S, W)
	if not L.brink or finisherPlanned(ex):
		return
	if S.game.timeCap or (L.brinkOpen and L.brinkEx != ex.n):
		if own and ownEndingFor(W):
			DirAlchemy.markFlow(W)   # his flow as it lands: it comes off the rival's chance, as it does as a finisher starts
			ownWon = true
		else:
			startFinisher(S, ex, W, L)
	elif not L.brinkOpen and (ex.startBrink & (1 << S.fighters.find(L))) != 0 and L.brinkEx != ex.n:
		_setup(S, W, L, setup if setup != "" else why, ex.n)


# ---------------------------------------------------------------- the player's own ending (Game Design, docs/design/finisher-choice.md, its smallest first version; interrupts.json ownEnding)
# Against a rival who is open on the brink (or past the time cap), a person's blow by hand held to full, B or the right stick's top stage, needs no finisher: it lands, he flies the way it sent him, and it's the last blow of the match,
# or he holds on at the one chance every ending has (finishers.json contest.struggle.person.chance, the same tilts, one draw) and the opening closes. Any other win starts the finisher, as ever. The computer never ends one this way.

static var _ownForce: int = -1   # tools only: 1 on, 0 off, -1 the file's ownEnding.enabled
static var ownWon: bool = false   # decisive's answer to DirBrawl._send, in one call stack: this blow is the ending. Set and read inside one beat, so it's never state


static func setOwnForce(v: int) -> void:
	_ownForce = v


static func ownEnding() -> bool:
	return bool(DirInterrupt.data().get("ownEnding", {}).get("enabled", false)) if _ownForce < 0 else _ownForce == 1


static func ownEndingFor(W) -> bool:
	return ownEnding() and W.ai == null


## True when W's blow landing on L now would end the match its own way, were it one held to full: what decisive asks, asked ahead of the send (DirBrawl._bigLanded: the rally's daze gives way to it).
static func ownEndingDue(S: SimState, ex, W, L) -> bool:
	return ownEndingFor(W) and not S.hordeOn and S.game.ko == null and L.brink and not finisherPlanned(ex) and (S.game.timeCap or (L.brinkOpen and L.brinkEx != ex.n))


## The blow has landed, he's on his way and the brawl has closed (DirBrawl._send): does he hold on?
static func ownEnd(S: SimState, W, L) -> void:
	if S.game.ko != null:
		return
	var cs: Dictionary = DirData.contest()
	var late: float = SimMathx.jmax(0.0, (S.T - float(cs.tiltAfter)) / 60.0)
	var base: float = float(DirData.struggle().get("person", {}).get("chance", cs.base))
	var held: bool = _contest(S, W, L, base - float(cs.tiltPerMinute) * late, "his rival's own blow")
	SimFx.cue(S, W, "own_ending", "held" if held else "ko", "")
	if held:
		_holdsOn(S, L)
	else:
		SimDamage.ko(S, L, W)   # he's flying already: the launch he was sent on is the one that stands
		if S.game.ko == L:
			_ownKoSet(L)   # (only once it has taken: a mark on a man still standing would shorten his next, ordinary K.O.)


## True while f lies knocked out by his rival's own ending: from the tick of that K.O. for as long as it stands, so for the match-over card's wait (UI) and the flight's shot (Camera). It goes with the K.O. itself: when a rollback takes it
## back, when the last two standing of a two-against-two match are paired (SimStage.rejoin), and in a new match. It's state, so a tick run again, a save, a restore and a replay all carry it, where the cue own_ending "ko" can be dropped.
## It only reads, and must stay so: UI and Camera ask it on one PC, so no SimStage.enter here and nothing that can size his list (DirInterrupt.gi).
static func ownKo(S: SimState, f) -> bool:
	var i: int = DirHorde._tb()
	if S.hordeOn or i >= f.act.dirI.size() or f.act.dirI[i] != 1:
		return false
	if S.stage == null:
		return S.game.ko == f
	for k in range(S.stage.fights.size()):   # f may be in the fight S doesn't hold
		var here: bool = k == S.stage.cur
		if (S.game if here else S.stage.fights[k].game).ko == f:
			for o in (S.fighters if here else S.stage.fights[k].fighters):
				if not o.out:
					return true   # (two who are out, put together as the last two were paired: that K.O. is over)
	return false


## How long this fight's K.O. slows it, in seconds of fight time (SimCore, koT): KO_SLOW, and interrupts.json ownEnding.koSlowSec after an own ending (Game Design, docs/design/finisher-choice.md, "How the K.O. plays").
const KO_SLOW: float = 2.2

static func koSlow(S: SimState) -> float:
	if not ownEnding():
		return KO_SLOW   # (first, so nothing else is looked at with the switch off)
	return float(DirInterrupt.data().get("ownEnding", {}).get("koSlowSec", KO_SLOW)) if ownKo(S, S.game.ko) else KO_SLOW


## One slot at the end of the director's per-fighter integers (hashed, snapshotted), written by an own ending only, so nothing else's hash moves. The Pile-On's own block sits at the same place: it has no brink, and the two never meet.
static func _ownKoSet(f) -> void:
	DirPlane._size(f)
	var i: int = DirHorde._tb()
	if f.act.dirI.size() <= i:
		f.act.dirI.resize(i + 1)
	f.act.dirI[i] = 1


## A win by a fighter on the brink closes its opening and starts the set-up count against it over.
static func _winCloses(S: SimState, W) -> void:
	if W.brink and (W.brinkOpen or W.brinkSetups > 0 or DirInterrupt.gi(W, DirInterrupt.SETUP_FRAC) > 0):
		if W.brinkOpen:
			SimFx.brinkClose(S, W, "won")
		W.brinkOpen = false
		W.brinkSetups = 0
		DirInterrupt.si(W, DirInterrupt.SETUP_FRAC, 0)


## A set-up against L, on the brink, in exchange n (agency-pass.md section 14.4): worth launch.json setup.weight of its
## kind (1, and a plain blur's ender half of one). Whole set-ups are the fighter's count; the part left over is the
## director's state. Without the data every set-up is worth 1, as before.
static func _setup(S: SimState, W, L, kind: String, n: int) -> void:
	var wt: Dictionary = DirLaunch.data().get("setup", {}).get("weight", {})
	var fr: int = DirInterrupt.gi(L, DirInterrupt.SETUP_FRAC) + int(round(float(wt.get(kind, wt.get("default", 1.0))) * 1000.0))
	L.brinkSetups += fr / 1000
	DirInterrupt.si(L, DirInterrupt.SETUP_FRAC, fr % 1000)
	L.brinkEx = n
	if fr % 1000 != 0:
		SimEvents.feed(S, "PART OF A SET-UP", kind + " against " + L.name + ": " + str(L.brinkSetups * 1000 + fr % 1000) + " thousandths of " + str(DirData.brinkSetups()))
	if L.brinkSetups >= DirData.brinkSetups():
		_openBrink(S, W, L)


## A shot knocked L back (DirBlast: a fully charged shot, why blast; a barrage's ender, why barrage): decisive, outside
## any exchange. The brink chapter is decisive()'s: it closes the shooter's own opening; against a fighter who was on
## the brink before it landed (brink0) it is a set-up, worth setup.weight of 'setup' (or of why); and against one who
## is open (or past the time cap) it starts the shooter's finisher, as an exchange of its own.
## n: a number no exchange has (the shot's id, negated).
static func decisiveShot(S: SimState, W, L, n: int, brink0: bool, why: String = "blast", setup: String = "") -> void:
	if S.game.ko != null:
		return
	DirCamIntent.decisive(S, W, L, why)   # the camera-intent feed: the decisive moment, told as it happens
	SimFx.decisive(S, W, L, why)
	SimWounds.onDecisive(S, null, W, L, why)
	_winCloses(S, W)
	if not L.brink or not brink0:
		return
	if S.game.timeCap or (L.brinkOpen and L.brinkEx != n):
		_shotFinisher(S, W, L)
	elif not L.brinkOpen and L.brinkEx != n:
		_setup(S, W, L, setup if setup != "" else why, n)


## The finisher after a decisive shot: there is no exchange to take over, so one starts here, the shooter its
## attacker. He closes in as any finisher's winner does. It needs the shooter free; otherwise the rival stays open.
static func _shotFinisher(S: SimState, W, L) -> void:
	if S.hordeOn:
		return   # the horde: no exchange
	if S.dirS.ex != null or (W.state != "free" and W.state != "charging") or W.stunTicks > 0:
		return
	DirBands.endTaunt(S, W, false, "cut")
	if DirBands.pending(W):
		DirBands.drop(S, W, "his finisher starts", "another attack")
	var ex := newEx(W, L, "heavy")
	W.exT = S.T
	L.exT = S.T
	ex.sA = W.stance
	ex.sD = L.stance
	W.face = SimDamage.jor(SimMathx.jsign(SimWrap.sdx(W.x, L.x)), W.face)
	L.face = -W.face
	W.state = "locked"
	if L.state == "free" or L.state == "charging":
		L.state = "locked"   # carried back by the knock-back, as in an exchange
	S.dirS.ex = ex
	S.dirS.exN += 1; ex.n = S.dirS.exN
	SimWounds.onExchangeStart(S, ex)
	for s in range(S.fighters.size()):
		if S.fighters[s].brink:
			ex.startBrink |= 1 << s
	DirInterrupt.onStart(S, ex, SimAct.SIG, W.act.mode, 0)   # no staleness: it is not a strike he chose
	ex.tag = "SHOT FINISHER"
	ex.loser = S.fighters.find(L)
	SimEvents.feed(S, W.name + " FINISHES FROM RANGE", ex.tag)
	SimFx.attack(S, W, L, "heavy", STN[int(L.stance)], ex.tag, false)
	startFinisher(S, ex, W, L)


## The part of a set-up lapses with the brink (SimWounds resets the whole count when a fighter enters or leaves it).
static func _setupLapse(S: SimState) -> void:
	for f in S.fighters:
		if not f.brink and DirInterrupt.gi(f, DirInterrupt.SETUP_FRAC) != 0:
			DirInterrupt.si(f, DirInterrupt.SETUP_FRAC, 0)


# ---------------------------------------------------------------- the placeholder transform (ADR 0008, I2b)

const TRANSFORM_HOLD: float = 0.8      # seconds: no exchange starts and the transformer holds still
const TRANSFORM_PUSH: float = 900.0    # the burst pushes an opponent within TRANSFORM_PUSH_R back at this speed
const TRANSFORM_PUSH_R: float = 700.0


## The input that takes a ready form: ai, power (the power hold: the Simple layout's assist, and today's keyboard and touch
## bridge, where it is the charge control) or triggers (the two-trigger chord of the v2 layouts).
static func transformSource(f) -> String:
	if f.ai != null:
		return "ai"
	if not f.act.v2 or f.act.assist != 0:
		return "power"
	return "triggers"


## Between exchanges, a fighter with a form ready takes it on the transform request: the transform edge, or, on a slot
## that has no v2 inputs yet (today's keyboard and touch bridge), the charge control held. The tier, the power-up burst
## and the push on a rival in reach come at the break, after the version's gather (SimFighter.formBreak, which calls
## formBreak below). For TRANSFORM_HOLD no exchange starts and the transformer holds still (its stun gate). One
## transform a tick.
static func _transforms(S: SimState) -> void:
	if S.dirS.ex != null or S.game.ko != null or DirBands.who(S) >= 0:
		return
	for f in S.fighters:
		if not f.act.formReady or (f.state != "free" and f.state != "charging"):
			continue
		var i: SimIntent = f.input
		if not (i.transform or (not f.act.v2 and f.ai == null and i.charge)):
			continue
		# Q10 (granted): the set piece asks for its version. Full and short pause the sim (the cinematic); live is the
		# hold below, as before. The tier, the burst and the push come at the break in every version.
		var pz: Dictionary = SimPause.request(S, SimPause.TRANSFORM, S.fighters.find(f))
		var hold: float = float(pz.ticks) / DirData.TICKS_PER_SEC
		SimFx.transform(S, f, SimForms.nextTier(S, f), transformSource(f), hold, SimPause.VERSIONS[pz.version])   # (forms: the tier his release brings)
		SimFighter.transform(S, f)
		f.state = "free"
		f.vx = 0.0
		f.vy = 0.0
		if pz.version == SimPause.LIVE:
			S.dirS.cool = SimMathx.jmax(S.dirS.cool, hold)
			DirPress.onCool(S)   # (a live form step's hold holds a player too)
			f.stunTicks = maxi(f.stunTicks, int(pz.ticks))
			if S.hordeOn and DirSwarm.on():
				DirSwarm.changes(S, f, int(pz.ticks))   # Pile-On as a swarm (off on main): none of this player's enemies lands a blow while it's held
		if int(pz.get("version", SimPause.LIVE)) != SimPause.LIVE:
			DirSwing.atPause(S, f)   # a form's pause: nothing moves, so it's the easiest place to turn
		DirCalm.atPause(S, f, pz)   # the calm-moment turn's first moment (Game Design's 5a): a pausing step, the pivot fixed as it starts
		SimEvents.feed(S, f.name + " TRANSFORMS", "tier " + SimMathx.jstr(f.tier))
		return


## The break of f's transformation (SimFighter.formBreak calls it, on a live tick or on a frozen tick inside the pause):
## the burst pushes a rival in reach back. It draws nothing and starts nothing; it only sets the rival's velocity.
static func formBreak(S: SimState, f) -> void:
	var o = SimRoster.opp(S, f)
	if S.hordeOn and o.out:
		return   # the horde: an away body is inert (sim/core/horde.gd); with no pack body in the fight the mark is an away place
	var d: float = SimWrap.sdx(f.x, o.x)
	if absf(d) < TRANSFORM_PUSH_R and (o.state == "free" or o.state == "charging"):
		o.vx = (1.0 if d >= 0.0 else -1.0) * TRANSFORM_PUSH


## The set-up is won: L, on the brink, is open to W's finisher. A stagger (the fighter's own stagger length) and a
## dropped guard (UI and Rendering, from the event); the finisher's kind telegraphs in brink_open.
static func _openBrink(S: SimState, W, L) -> void:
	L.brinkOpen = true
	L.stunTicks = maxi(L.stunTicks, L.wd.staggerTicks)
	SimFx.brinkOpen(S, L, W, DirData.finisherKind(W), DirData.finisherId(W))
	if ownEndingFor(W):
		SimFx.cue(S, W, "own_ending", "open", "")   # for the card's line (UI): a blow of his own, held to full, can end it too
	SimEvents.feed(S, L.name + " IS OPEN", W.name + " can finish on the next decisive win")


static func finisherPlanned(ex) -> bool:
	for b in ex.beats:
		if b.op == "finisher":
			return true
	return false


## The finisher replaces the rest of the exchange: pending beats are dropped and the chain window closes. A brawl it takes
## over ends first, with its cue ("finisher"): DirData.planFinisher rewrites the exchange's tpl and branch, and DirBrawl.over
## turns away anything that is no longer a running brawl (QA's window 5 read: 27 Medium brawls had no brawl_end).
static func startFinisher(S: SimState, ex, W, L) -> void:
	DirBrawl.over(S, ex, "finisher")
	DirAlchemy.markFlow(W)   # his flow as his finisher starts: it comes off the rival's chance to survive it
	for b in ex.beats:
		if not b.done:
			b.done = true
	ex.ext = null
	var chk = null
	if planCheck.is_valid():
		chk = _planByCode(S, ex, "finisher", W)
	DirData.planFinisher(ex, W)
	if chk != null:
		planCheck.call(chk, ex, S.rng.a, "finisher")
	DirCamIntent.exchange(S, ex, "finisher")   # the camera-intent feed: the finisher's plan


# ---------------------------------------------------------------- loader check (tools only)
## Set by sim/director/tools/loader_check.gd, never by the game: called after every plan with the plan the frozen copy
## of the parity data makes for the same exchange from the same RNG state (s3b-loader-note.md: the step 1 test kept as a
## regression). checkData is that frozen copy, [templates, finishers]. Invalid (the default) costs nothing.
static var planCheck: Callable = Callable()
static var checkData: Array = []


## Plans the exchange with the frozen parity data into a scratch copy, from the current RNG state, then restores the
## live data and that state. Returns {"ex", "rng"}: the frozen plan's beats and tag, and the RNG state after its draws.
static func _planByCode(S: SimState, ex, what: String, W = null) -> Dictionary:
	var r0: int = S.rng.a
	var c := newEx(ex.A, ex.D, ex.kind)
	c.t = ex.t
	c.combo = ex.combo
	c.tag = ex.tag
	for b in ex.beats:
		c.beats.append(b)
	var live: Array = DirData.swap(checkData[0], checkData[1])
	match what:
		"melee":
			DirData.planMelee(S, c)
		"sig":
			DirData.planBeam(S, c)
		"chain":
			DirData.planChain(c)
		"finisher":
			DirData.planFinisher(c, W)
	DirData.swap(live[0], live[1])
	var r1: int = S.rng.a
	S.rng.a = r0
	return {"ex": c, "rng": r1, "n0": ex.beats.size()}


static func _opFinisher(S: SimState, ex, a) -> void:
	var W = ex.A if a.w == "A" else ex.D
	var L = ex.D if a.w == "A" else ex.A
	W.face = SimDamage.jor(SimMathx.jsign(SimWrap.sdx(W.x, L.x)), W.face)
	SimFx.banner(S, "FINISHER", W.aura, 1.2, SimFx.slotOf(S, W))
	SimFx.finisherStart(S, W, L, DirData.finisherDur(W))
	SimEvents.feed(S, W.name + " FINISHER", L.name + " is on the brink")


## Flow counts in contests (agency-pass.md section 22): flow.contest points for each point of the flow f held as the
## exchange, or his finisher, started, up to flow.contestMax. It is added to his beam clash score, and it comes off
## the rival's chance, in points of a hundred, to survive his finisher.
static func flowEdge(f) -> float:
	var fl: Dictionary = DirRecipe.cfg().get("flow", {})
	if not DirInterrupt.on() or not fl.has("contest"):
		return 0.0
	return minf(float(fl.get("contestMax", 0.0)), float(fl.contest) * float(DirAlchemy.flowEx(f)))


## The flow's cut on a chance to survive a finisher (agency-pass.md sections 22 and 23): W's flowEdge points come off,
## and the cut never takes the chance below flow.contestFloor. A chance already below it is left as it is.
static func flowCut(chance: float, W) -> float:
	var fl: Dictionary = DirRecipe.cfg().get("flow", {})
	return minf(chance, maxf(float(fl.get("contestFloor", 0.0)), chance - flowEdge(W) / 100.0))


## F6 (Game Design, grab-and-charges.md section 3, behind the flee switch): the finisher keeps its contest, and the chance to survive
## it takes F5's penalties (a turned back, the wind: SimFlee.slipPenalty) and never goes under the escape's floor (flee.escape.floor,
## 0.05), a chance already under it staying as it is. The rules off, or no flee state: the chance as it was, bit for bit.
static func fleeCut(S: SimState, L, chance: float) -> float:
	if not S.fleeOn or L.fle == null:
		return chance
	return SimMathx.jclamp(chance - SimFlee.slipPenalty(L), minf(chance, SimFlee.escFloor), 1.0)


## The contest roll (one S.rng draw): survive with CONTEST_BASE, less CONTEST_TILT per minute past the contest's tiltAfter (L2, Game Design's
## wave 1 balance read: one key for both contests, finishers.json contest.tiltAfter).
static func _opContest(S: SimState, ex, a) -> void:
	var W = ex.A if a.w == "A" else ex.D
	var L = ex.D if a.w == "A" else ex.A
	var late: float = SimMathx.jmax(0.0, (S.T - float(DirData.contest().tiltAfter)) / 60.0)
	var chance: float = fleeCut(S, L, flowCut(SimMathx.jmax(0.0, CONTEST_BASE - CONTEST_TILT * late), W))   # (F6: the flee rules' penalties)
	if S.game.timeCap:
		chance = 0.0   # Q10 (granted; spec-wounds.md section 5): no survival from the time cap; the draw is kept
	var survived: bool = S.rng.next() < chance
	SimFx.finisherContest(S, L, chance, survived)
	SimEvents.feed(S, L.name + (" SURVIVES" if survived else " FALLS"), "finisher contest, survival chance " + SimMathx.jstr(SimMathx.jround(chance * 100.0)) + "%")
	if survived:
		SimFx.banner(S, L.name + " HOLDS ON", L.aura, 1.2, SimFx.slotOf(S, L))
		_closeOnSurvival(S, L)
		SimWounds.onContestSurvived(S, L)   # S4: Second Wind
	else:
		SimDamage.ko(S, L, W)


# ---------------------------------------------------------------- authored finishers (Combat's data, S3b)

## A render-only cue: the named fighter (W, L, A, D, or both), the camera hint and the bark trigger. No state, no RNG.
static func _opCue(S: SimState, ex, a) -> void:
	var who: String = String(a.get("who", "both"))
	var f = null
	if who == "A":
		f = ex.A
	elif who == "D":
		f = ex.D
	var bark = a.get("bark", "")
	SimFx.cue(S, f, String(a.cue), String(a.get("cam", "")), "" if bark == null else str(bark))
	# A volley on the cue (Combat's finisher rows: {dmg, shape, count}): the named fighter's volley lands on the other
	# for dmg, whatever he holds. The shots are drawn from the cue volley_fire; count is the renderer's (by Pride).
	if f != null and a.get("volley") is Dictionary and S.game.ko == null and not ex.cancel:
		var tgt = ex.D if f == ex.A else ex.A
		SimFx.cue(S, f, "volley_fire", "", "")
		SimDamage.hit(S, ex, f, tgt, float(a.volley.get("dmg", 0.0)), {"kind": "blast", "ignoreStance": true, "noParry": true, "stop": 0.04, "shake": 5.0})


## The contest window opens (the struggle): a window_open of kind "contest" for the fighter on the brink, lasting until
## the contest beat, the struggle cue, and the struggle's record in the contest beat's args. An AI on the brink presses
## each beat with its hit chance (one draw per beat, here); a human's presses are scored as they come (_struggleTick),
## or, with contest.struggle.person.scored false, not at all: his chance is person.chance (Game Design, rulings-2026-12-13.md
## section 2: the beats were never shown). A person is a fighter the sim's own computer isn't playing as the contest opens
## (Fighter.ai, in the state and its hash: the setup's on both PCs, and a takeover's tick is in every packet). Set down here, so a
## takeover in the middle of a contest changes nothing in it.
static func _opContestOpen(S: SimState, ex, a) -> void:
	var L = ex.D if a.w == "A" else ex.A
	var cb = _contestBeat(ex)
	if cb == null:
		return
	SimFx.windowOpen(S, L, "contest", cb.t - ex.t)
	SimFx.cue(S, L, String(a.get("cue", "struggle")), "", "")
	var st: Dictionary = DirData.struggle()
	if st.is_empty():
		return
	cb.args["sOpen"] = S.T
	cb.args["sHits"] = 0.0
	cb.args["sStrays"] = 0.0
	cb.args["sLast"] = -99.0
	for i in range(3):
		cb.args["sBeat" + str(i)] = false
	var pr: Dictionary = st.get("person", {})
	if L.ai == null and not bool(pr.get("scored", true)):
		cb.args["sChance"] = float(pr.chance)
	if L.ai != null:
		var p: float = float(st.aiHitChance)
		for i in range(st.beatTicks.size()):
			if S.rng.next() < p:
				schedule(ex, ex.t + float(st.beatTicks[i]) / DirData.TICKS_PER_SEC, "press", {"who": "D" if L == ex.D else "A"})


static func _contestBeat(ex):
	for b in ex.beats:
		if not b.done and b.op == "contest":
			return b
	return null


## Scores the fighter on the brink's struggle presses (Controls' rulings section 8): a press matches the nearest unclaimed
## beat within the half-width (a hit), otherwise it is a stray; a press within the debounce of a scored press is ignored.
static func _struggleTick(S: SimState, ex) -> void:
	var cb = _contestBeat(ex)
	if cb == null or not cb.args.has("sOpen") or cb.args.has("sChance"):
		return   # (sChance: a person whose presses aren't scored)
	var L = ex.D if cb.args.w == "A" else ex.A
	if L.lastAtkT != S.T:
		return
	var st: Dictionary = DirData.struggle()
	var rel: float = (S.T - float(cb.args.sOpen)) * DirData.TICKS_PER_SEC
	if rel - float(cb.args.sLast) < float(st.debounceTicks):
		return
	var best: int = -1
	var bestD: float = 1e9
	for i in range(st.beatTicks.size()):
		var dd: float = absf(rel - float(st.beatTicks[i]))
		if not cb.args["sBeat" + str(i)] and dd <= float(st.halfWidthTicks) and dd < bestD:
			best = i
			bestD = dd
	cb.args.sLast = rel
	if best >= 0:
		cb.args["sBeat" + str(best)] = true
		cb.args.sHits = float(cb.args.sHits) + 1.0
		SimFx.strugglePress(S, L, "hit", best + 1)
	else:
		cb.args.sStrays = float(cb.args.sStrays) + 1.0
		SimFx.strugglePress(S, L, "stray", 0)


## The contest in "branch" mode: one S.rng draw, as today; the chance is a person's own (sChance), or comes from the struggle when the finisher opened one
## (base 23, +10 a hit, -5 a missed beat, -15 a stray press, floored at 8: finishers.json contest.struggle.scoring),
## otherwise from the contest's base; then the tilts: the time past 8:00, the Rallies used, and the winner's flow
## (flowCut). The outcome's beats (landed or survived) are scheduled from here; the KO happens at finalBlow.
static func _opContestBranch(S: SimState, ex, a) -> void:
	var W = ex.A if a.w == "A" else ex.D
	var L = ex.D if a.w == "A" else ex.A
	var cs: Dictionary = DirData.contest()
	var late: float = SimMathx.jmax(0.0, (S.T - float(cs.tiltAfter)) / 60.0)
	var chance: float
	if a.has("sChance"):
		chance = float(a.sChance) - float(cs.tiltPerMinute) * late   # a person, not scored
	elif a.has("sOpen"):
		var sc: Dictionary = DirData.struggle().scoring
		var beats: float = float(DirData.struggle().beatTicks.size())
		var misses: float = beats - float(a.sHits)
		# The press score is floored at scoring.floor, the score of a player who does not press, before the tilts come
		# off (Combat's docs/combat/struggle-scoring.md): flooding the struggle never does worse than not pressing.
		chance = maxf(float(sc.get("floor", 0.0)), float(sc.base) + float(sc.perHit) * float(a.sHits) + float(sc.perMiss) * misses + float(sc.perStray) * float(a.sStrays)) - float(cs.tiltPerMinute) * late
	else:
		chance = float(cs.base) - float(cs.tiltPerMinute) * late
	var survived: bool = _contest(S, W, L, chance, "finisher contest")
	if survived:
		_holdsOn(S, L)
	DirData.scheduleOutcome(ex, W, not survived)


## The rest of a contest, a finisher's or the player's own ending's: what comes off the chance, the one draw, and the word of it. True when L holds on.
static func _contest(S: SimState, W, L, chance: float, what: String) -> bool:
	var cs: Dictionary = DirData.contest()
	# The Rally tilt (spec-wounds.md §1; contest.rallyPenalty): each Rally the fighter has used costs it 10 points.
	chance -= float(cs.get("rallyPenalty", 0.0)) * float(L.rallies)
	chance = flowCut(chance, W)   # sections 22 and 23: the flow the winner held as his finisher started
	chance = SimMathx.jmax(float(cs.floor), chance)
	chance = fleeCut(S, L, chance)   # F6: the flee rules' penalties, to the escape's floor
	if S.game.timeCap:
		chance = 0.0   # Q10 (granted; spec-wounds.md section 5): no survival from the time cap; the draw is kept
	var survived: bool = S.rng.next() < chance
	SimFx.finisherContest(S, L, chance, survived)
	SimEvents.feed(S, L.name + (" SURVIVES" if survived else " FALLS"), what + ", survival chance " + SimMathx.jstr(SimMathx.jround(chance * 100.0)) + "%")
	return survived


static func _holdsOn(S: SimState, L) -> void:
	SimFx.banner(S, L.name + " HOLDS ON", L.aura, 1.2, SimFx.slotOf(S, L))
	_closeOnSurvival(S, L)
	SimWounds.onContestSurvived(S, L)   # S4: Second Wind


## The brink chapter: surviving a finisher closes the opening; the rival needs a new set-up.
static func _closeOnSurvival(S: SimState, L) -> void:
	if L.brinkOpen:
		SimFx.brinkClose(S, L, "survived")
	L.brinkOpen = false
	L.brinkSetups = 0
	DirInterrupt.si(L, DirInterrupt.SETUP_FRAC, 0)


## The final blow: a strike W to L, then the launch (fixed, or the planner's long-haul candidates), then the KO. The launch
## comes first so ko() keeps it.
static func _opFinalBlow(S: SimState, ex, a) -> void:
	var W = ex.A if a.w == "A" else ex.D
	var L = ex.D if a.w == "A" else ex.A
	if S.game.ko != null:
		return
	var fo = a.o
	if S.hitstopOn or S.hsAny:
		fo = (a.o as Dictionary).duplicate() if a.o is Dictionary else {}
		DirMelee.weigh(S, fo, "decisive")   # hit-stop by weight: the finisher's last blow is decisive (and the budget on any table never cuts it)
	DirMelee.strike(S, ex, W, L, float(a.dmg), fo)
	var ln: Dictionary = a.launch
	if ln.get("mode", "") == "fixed":
		DirLaunch.doLaunch(S, W, L, {"ux": float(ln.ux) * (W.face if ln.get("faceRelative", false) else 1.0), "uy": float(ln.uy)}, SimPower.sendForce(S, W, float(ln.force), "finisher.fixed"), true)
	else:
		DirMelee.launchBeat(S, ex, W, L, float(ln.force), true, {"share": "finisher.break"})
	SimDamage.ko(S, L, W)
