class_name DirBeamPlay
## The beam plays (agency-pass.md section 5; rule-of-cool.md section 2; Combat's wave 5 answers). A signature that is
## not answered in its tell leaves at the fire beat and reaches the defender travelTicks later, at any distance. What he
## did is read on the tick it reaches him:
##  - A late answer: his own signature, or a heavy energy attack, in the first late.ticks after it left stops the beam in
##    a struggle that starts late.scoreAdd down for him.
##  - A perfect block (a fresh guard press in the last ticks of the tell; perfectBlock.windows.beam) is a DEFLECT with
##    one of three looks, by the direction he holds as the beam reaches him: away, he swats it aside; level, it splits
##    round him; toward, he walks through it. None costs ki or takes damage.
##  - A dodge tap in the last dodge.beforeTicks of the tell or the first dodge.afterTicks of the beam avoids it. No roll.
##  - A held guard takes guard damage, as before. Held with the stick toward, he wades through at guard damage and is
##    not launched.
##  - Otherwise the old rules decide (the escape gamble, the hit).
## The walk and the wade take him to contact distance in front of the attacker, who is left walk.recoverTicks of recovery.
## State: the defender's BEAM_AI and BEAM_FIRE, the attacker's BEAM_TRAVEL and BEAM_REACH (DirInterrupt). Numbers:
## data/director/interrupts.json `beamPlays`; the AI's rates: data/director/ai.json.

const TOWARD: int = 1
const LEVEL: int = 0
const AWAY: int = 2
const AI_PERFECT: int = 1    # BEAM_AI: it perfect-blocks this beam
const AI_DODGE: int = 2      # ... its dodge, if it dodges, is in time
const AI_WADE: int = 4       # ... guarding, it holds toward
const AI_LOOK: int = 4       # ... the look of its perfect block, in bits 4 and 5 (LEVEL, TOWARD, AWAY)
const FRONT_SEC: float = 0.22   # a beam's time to its full length at its own speed (DirBeam.beamStep)


static func data() -> Dictionary:
	return DirInterrupt.data().get("beamPlays", {})


static func on() -> bool:
	return DirInterrupt.on() and data().get("enabled", false) and DirData.beamAtFire()


# ---------------------------------------------------------------- the front (rule-of-cool-map.md section 5, row 40)

static var _frontForce: int = -1   # tools: -1 the data's switch, 0 off, 1 on
static var _meetShift: float = 0.0  # from an answer to the struggle it starts, in one call stack


static func setFrontForce(v: int) -> void:
	_frontForce = v


static func frontCfg() -> Dictionary:
	return data().get("front", {})


## The hit is decided when the front arrives, and the window to answer runs from the hand to there.
static func frontOn() -> bool:
	return on() and (bool(frontCfg().get("enabled", false)) if _frontForce < 0 else _frontForce == 1)


## Ticks from hand to him: the row's floor, plus the distance at its speed, up to its ceiling. So it always arrives (pillar 3).
static func frontTicks(dist: float, row: String) -> int:
	var r: Dictionary = frontCfg().rows[row]
	return mini(int(r.ceil), int(r.floor) + int(round(dist / float(r.speed) * DirData.TICKS_PER_SEC)))


## The window's cues (UI's contract): text start or end, the shooter the actor, the receiver the target, n the ticks from hand to arrival,
## k the level (0 snap, 1 to 3, 4 the signature), amount the ticks before arrival a dodge counts from.
static func _windowCue(S: SimState, D, A, open: bool, tv: int) -> void:
	SimFx.cue(S, A, "beam_window", "start" if open else "end", "")
	var e = S.out.fx[S.out.fx.size() - 1]
	e.target = float(S.fighters.find(D))
	e.n = tv
	e.k = 4.0
	e.amount = float(data().front.dodgeBefore)


## The charge's cues: text start or end, the shooter the actor, the receiver the target. A warning, not the window.
static func chargeCue(S: SimState, ex, open: bool) -> void:
	if not frontOn():
		return
	SimFx.cue(S, ex.A, "beam_charge", "start" if open else "end", "")
	S.out.fx[S.out.fx.size() - 1].target = float(S.fighters.find(ex.D))


static func _arrival(D, A) -> int:
	return DirInterrupt.gi(D, DirInterrupt.BEAM_FIRE) + DirInterrupt.gi(A, DirInterrupt.BEAM_TRAVEL)


## The window's open on him now.
static func windowOpen(S: SimState, f) -> bool:
	var ex = DirBrawl.exOf(S)
	return ex != null and ex.kind == "sig" and ex.D == f and ex.branch == "" and frontOn() and _beat(ex, "beamReach") != null


## True while the beam's still in the shooter's hand, with f its target: a press now answers it, and fires as he fires.
static func charging(S: SimState, f) -> bool:
	var ex = DirBrawl.exOf(S)
	return ex != null and ex.kind == "sig" and ex.D == f and ex.branch == "" and frontOn() and _beat(ex, "beamFire") != null


## A signature pressed against a beam he can't answer with: it says why (the rule: can't pay, no answer).
static func answerRefused(S: SimState, f) -> void:
	if not (charging(S, f) or windowOpen(S, f)) or SimFighter.sigFree(f):
		return
	if f.ki < 45.0:
		SimFx.cue(S, f, "answer_refused", "", "ki")
	elif S.T < f.sigReadyT:
		SimFx.cue(S, f, "answer_refused", "", "cooldown")


## The stick's fire-back, RB and toward him, in the charge or the window. False when it isn't one: no beam's coming.
static func stickAnswer(S: SimState, f) -> bool:
	if fireBack(S, f):
		return true
	if not (charging(S, f) or windowOpen(S, f)):
		return false
	if f.ki < answerCost():
		SimFx.cue(S, f, "answer_refused", "", "ki")
		return true
	SimAct.push(f, SimAct.HEAVY, 1, 0, S.tick)   # the lit hand: it answers when he fires (DirBeam._answer)
	SimFx.cue(S, f, "answer_held", "", "")
	return true


## Orb, on first play: "holding the right stick should start the charging, letting go should release the attack, the fighter should more or
## less remain stationary." With this on nothing moves him in a beam's charge: no rise to the rival's height and no stand-off.
static func stationary() -> bool:
	return frontOn() and bool(frontCfg().get("stationary", false))


## A beam from the stick's hold has started: the hold was its charge, so it goes when he lets go, after what's left of the charge's warning
## and at least releaseTell. held: the ticks he held it.
static func fromStick(S: SimState, f, held: int) -> void:
	if not stationary():
		return
	var ex = DirBrawl.exOf(S)
	if ex == null or ex.kind != "sig" or ex.A != f:
		f.beamCharge = null   # no beam came of it
		return
	DirBeamAim.bind(S, f, ex)   # the stick's throw is this beam's (a release that started no beam leaves nothing for the next)
	var fb = _beat(ex, "beamFire")
	if fb != null:
		var tell: int = maxi(int(frontCfg().releaseTell), int(round((float(fb.t) - ex.t) * DirData.TICKS_PER_SEC)) - held)
		if DirBeamMove.on():
			tell = int(frontCfg().releaseTell)   # the beam's own move: the hold was its charge, however short; it fires on the release
		fb.t = ex.t + float(tell) / DirData.TICKS_PER_SEC


## Fired wide of him (DirBeamAim): it goes where it was aimed and carves what it crosses. Nobody's answering it, so the exchange ends now and
## both are free.
static func _fireWide(S: SimState, ex, A, ux: float, uy: float, variant: String) -> void:
	var len: float = 4200.0 * SimConst.WS
	DirBeam.fireBeam(S, A, A.x, A.y + 38.0, ux, uy, len, variant)
	var tv: int = frontTicks(len, "signature")
	var b = S.beams[S.beams.size() - 1]
	b.life += float(tv) * SimConst.DT
	DirInterrupt.si(A, DirInterrupt.BEAM_TRAVEL, tv)
	DirInterrupt.si(A, DirInterrupt.BEAM_REACH, int(len))
	SimFx.cue(S, A, "beam_fire", "", "")
	SimFx.cue(S, A, "beam_wide", "", "")
	SimEvents.feed(S, A.sigName + " FIRES WIDE", "where he aimed, away from " + ex.D.name)
	for bt in ex.beats:
		bt.done = true
	DirExchange.schedule(ex, ex.t + SimConst.DT, "nop")


## Up close, the firing throws the other back to the stand-off, ahead of the front, like a shock wave: no damage and no stun, and he keeps his
## hands, so he can still answer. It stops at a wall. Returns where he'll be.
static func _shove(S: SimState, A, D) -> float:
	if not stationary():
		return D.x
	var x: float = standoffX(S, D, A, D.y)
	if x == D.x:
		return x
	var r := SimState.Rush.new()
	r.px = x
	r.py = D.y
	r.pz = D.z
	r.end = S.T + float(frontCfg().shoveSec)
	r.send = true   # a shove is a send: it meets buildings like any (Rush.send)
	D.rush = r
	D.vx = 0.0
	D.vy = 0.0
	SimFx.cue(S, D, "beam_shove", "", "")
	return x


## Where the shooter's charge takes him: a signature from under the stand-off, by anyone, kicks him back, so the fronts don't meet at their
## hands. He stops at a wall: ground or a roof that stands above where he's rising to. Off, or already far enough, he stays where he is.
static func standoffX(S: SimState, A, D, y: float) -> float:
	if not frontOn():
		return A.x
	var gap: float = SimWrap.sdx(D.x, A.x)
	var need: float = float(frontCfg().standoffBh) * DirInterrupt.BH - absf(gap)
	if need <= 0.0:
		return A.x
	var side: float = SimDamage.jor(SimMathx.jsign(gap), -A.face)
	var x: float = A.x
	var went: float = 0.0
	var step: float = 32.0
	while went < need:
		var nx: float = SimWrap.wrap(x + side * minf(step, need - went))
		if SimFighter.floorFor(S, A, nx, A.z) > y:
			break
		x = nx
		went += step
	return x


## What a fire-back by the stick costs: level 1's ki (answerKi); with the beam's own move, its smallest stage's price ("a flick at once",
## beam-answers-2.md section 1).
static func answerCost() -> float:
	return float(DirBeamMove.cfg().price[0]) if DirBeamMove.on() else float(frontCfg().answerKi)


## A fire-back by the stick (RB, toward him): at once, at answerCost. False if the window's shut or he can't pay.
static func fireBack(S: SimState, f) -> bool:
	if not windowOpen(S, f) or f.ki < answerCost():
		return false
	f.ki -= answerCost()
	_stick = true
	_answerNow(S, DirBrawl.exOf(S), "heavy_blast")
	_stick = false
	return true


## fireback-draws: the answer now starting is the stick's fire-back, a beam (not a heavy blast pressed into the beam).
static var _stick: bool = false


## The struggle an answer starts: where the fronts meet. A's front has gone its share of the way, and his comes the rest to meet it.
static func _answerNow(S: SimState, ex, answer: String) -> void:
	var A = ex.A
	var D = ex.D
	var rb = _beat(ex, "beamReach")
	var tv: int = maxi(1, DirInterrupt.gi(A, DirInterrupt.BEAM_TRAVEL))
	var done: float = clampf(float(S.tick - DirInterrupt.gi(D, DirInterrupt.BEAM_FIRE)) / float(tv), 0.0, 1.0)
	rb.done = true
	for i in range(S.beams.size() - 1, -1, -1):
		if S.beams[i].A == A:
			S.beams.remove_at(i)
	DirInterrupt.si(A, DirInterrupt.BEAM_TRAVEL, 0)
	var res: Dictionary = DirData.beamOutcome(S, ex, float(rb.args.dist), answer, false)
	_meetShift = minf(float(frontCfg().meetMax), done * 0.5)
	_windowCue(S, D, A, false, tv)
	_decided(S, ex, "CLASH", "fired back (" + answer + "), the fronts meet " + str(int(round(_meetShift * 100.0))) + "% past the middle")
	SimFx.cue(S, D, "beam_late", "", "")
	DirBeam.fbStart = _stick or answer == "sig"   # fireback-draws: a beam fired back starts on tier and stage alone
	DirBeam.startClash(S, ex, String(rb.args.variant), float(res.dAdd))
	DirBeam.fbStart = false
	_meetShift = 0.0


## What the struggle's start adds to the meeting point: 0 with no front.
static func meetShift() -> float:
	return _meetShift


static func _beat(ex, op: String):
	for b in ex.beats:
		if not b.done and b.op == op:
			return b
	return null


## The direction f holds, relative to his rival o.
static func held(f, o) -> int:
	var m: float = f.input.mx * SimDamage.jor(SimMathx.jsign(SimWrap.sdx(f.x, o.x)), f.face)
	return TOWARD if m > SimAct.awayDead else (AWAY if m < -SimAct.awayDead else LEVEL)


# ---------------------------------------------------------------- the beam on its way

## The fire beat with no answer in the tell (DirBeam.opBeamFire): the beam leaves. Nothing is decided yet.
static func fire(S: SimState, ex, args) -> void:
	var A = ex.A
	var D = ex.D
	var aimed: Array = DirBeamAim.wide(S, A, A.x, A.y + 38.0, D.x, D.y + 36.0)
	if not aimed.is_empty():
		_fireWide(S, ex, A, float(aimed[0]), float(aimed[1]), String(args.variant))
		return
	var toX: float = _shove(S, A, D)
	var dist: float = maxf(float(args.dist), absf(SimWrap.sdx(A.x, toX))) if frontOn() else float(args.dist)   # (the stand-off has moved him since it was planned)
	var tv: int = frontTicks(dist, "signature") if frontOn() else int(data().travelTicks)
	var len: float = SimMathx.jmin(4200.0 * SimConst.WS, dist + float(A.ld.beamOvershoot[DirBeam._tierIx(A)]) * SimConst.WS)
	var ox: float = A.x
	var oy: float = A.y + 38.0
	var dxs: float = SimWrap.sdx(ox, toX)
	var dyy: float = (D.y + 36.0) - oy
	var L: float = SimDamage.jor(SimDetMath.hypot(dxs, dyy), 1.0)
	DirBeam.fireBeam(S, A, ox, oy, dxs / L, dyy / L, len, String(args.variant))
	var b = S.beams[S.beams.size() - 1]
	var lasts: float = DirBeamMove.lasts(A)
	if lasts >= 0.0:
		b.life = lasts + float(tv) * SimConst.DT   # the stick beam's own move: its stage's length past him
	else:
		b.life += float(tv) * SimConst.DT   # it lasts as long past him as it did
	DirInterrupt.si(A, DirInterrupt.BEAM_TRAVEL, tv)
	DirInterrupt.si(A, DirInterrupt.BEAM_REACH, int(SimMathx.jmin(L, len)))
	DirInterrupt.si(D, DirInterrupt.BEAM_FIRE, S.tick)
	DirInterrupt.si(D, DirInterrupt.BEAM_DODGED, 1 if D.act.dodgeTick >= S.tick - int(data().dodge.beforeTicks) and not frontOn() else 0)   # a tap in the last ticks of the tell
	var perfect: bool = (args.get("perfect", false) and not frontOn()) or (D.ai != null and (DirInterrupt.gi(D, DirInterrupt.BEAM_AI) & AI_PERFECT) != 0)
	if frontOn():
		_windowCue(S, D, A, true, tv)
	SimEvents.feed(S, A.sigName + " FIRES", "it reaches " + D.name + " in " + str(tv) + " ticks")
	SimFx.cue(S, A, "beam_fire", "", "")
	DirExchange.schedule(ex, ex.t + float(tv + (int(data().front.dodgeAfter) if frontOn() else 0)) / DirData.TICKS_PER_SEC, "beamReach", {"perfect": perfect, "ux": dxs / L, "uy": dyy / L, "dist": dist, "variant": String(args.variant)})
	DirCamIntent.exchange(S, ex, "beam")   # the camera-intent feed: the beam on its way


## The ticks beam b takes to reach the defender, when it is a fighter's main beam under the plays; otherwise 0.
static func travel(S: SimState, b) -> int:
	var tv: int = DirInterrupt.gi(b.A, DirInterrupt.BEAM_TRAVEL)
	if tv <= 0:
		return 0
	for o in S.beams:
		if o.A == b.A:
			return tv if o == b else 0   # his first beam is the main one; a split's forks follow it
	return 0


## How far along its length that beam's front is: it reaches the defender at tv ticks, then goes on at a beam's own speed.
static func front(b, tv: int) -> float:
	var t1: float = float(tv) * SimConst.DT
	var share: float = SimMathx.jmin(1.0, float(DirInterrupt.gi(b.A, DirInterrupt.BEAM_REACH)) / b.len)
	if b.t <= t1:
		return share * b.t / t1
	return SimMathx.jmin(1.0, share + (b.t - t1) / FRONT_SEC)


static func _main(S: SimState, A):
	for b in S.beams:
		if b.A == A:
			return b
	return null


## The main beam ends where it has reached.
static func _stop(A, b) -> void:
	DirInterrupt.si(A, DirInterrupt.BEAM_TRAVEL, 0)
	if b != null:
		b.len = SimMathx.jmax(1.0, b.p * b.len)
		b.p = 1.0


## A beam that comes off src at (ox, oy): a fork of a split, or a swatted beam. It keeps src's colour, variant, structure
## factor and what is left of its life; owner is credited with what it does.
static func _spawn(S: SimState, src, owner, ox: float, oy: float, ux: float, uy: float, len: float, wMul: float, pwMul: float, cap: int) -> void:
	var b := SimState.Beam.new()
	b.A = owner; b.ox = ox; b.oy = oy; b.ux = ux; b.uy = uy; b.len = len
	b.p = 0.0; b.t = 0.0; b.life = SimMathx.jmax(0.3, src.life - src.t)
	b.w = src.w * wMul; b.variant = src.variant; b.col = src.col
	b.pw = src.pw * pwMul; b.sf = src.sf; b.cap = cap
	S.beams.append(b)


# ---------------------------------------------------------------- the late answer

## Once a live tick of a signature (DirExchange.dirUpdate): while the beam is on its way, a dodge tap in its first ticks
## is kept (a later tap does not undo it), and the defender's own signature or heavy energy attack stops it in a
## struggle. He starts late.scoreAdd down, on top of a heavy blast's own handicap.
static func lateTick(S: SimState, ex) -> void:
	if ex.kind != "sig" or ex.branch != "" or S.game.ko != null or not on():
		return
	var rb = _beat(ex, "beamReach")
	if rb == null:
		return
	var A = ex.A
	var D = ex.D
	if frontOn():
		var at: int = _arrival(D, A)
		var c: Dictionary = data()
		var ai: bool = D.ai != null and (DirInterrupt.gi(D, DirInterrupt.BEAM_AI) & AI_DODGE) != 0
		if D.act.dodgeTick == S.tick and (ai or S.tick >= at - int(c.front.dodgeBefore)):
			DirInterrupt.si(D, DirInterrupt.BEAM_DODGED, DirInterrupt.gi(D, DirInterrupt.BEAM_DODGED) | 1)   # too early, and the beam follows him
		if D.input.guardPress and S.tick >= at - int(DirInterrupt.data().perfectBlock.windows.beam) and S.tick <= at:
			DirInterrupt.si(D, DirInterrupt.BEAM_DODGED, DirInterrupt.gi(D, DirInterrupt.BEAM_DODGED) | 2)   # a perfect block, moved to the arrival
		if S.tick > at:
			return   # the front's there: no answer now
		var fired: String = DirBeam._answer(S, D)
		if fired != "none":
			_answerNow(S, ex, fired)
		return
	if D.act.dodgeTick == S.tick and S.tick - DirInterrupt.gi(D, DirInterrupt.BEAM_FIRE) <= int(data().dodge.afterTicks):
		DirInterrupt.si(D, DirInterrupt.BEAM_DODGED, 1)
	if S.tick - DirInterrupt.gi(D, DirInterrupt.BEAM_FIRE) > int(data().late.ticks):
		return
	var answer: String = DirBeam._answer(S, D)
	if answer == "none":
		return
	rb.done = true
	for i in range(S.beams.size() - 1, -1, -1):
		if S.beams[i].A == A:
			S.beams.remove_at(i)
	DirInterrupt.si(A, DirInterrupt.BEAM_TRAVEL, 0)
	var res: Dictionary = DirData.beamOutcome(S, ex, float(rb.args.dist), answer, false)
	_decided(S, ex, "CLASH", "a late answer (" + answer + "): " + D.name + " starts " + str(int(round(-(float(res.dAdd) + float(data().late.scoreAdd))))) + " down")
	SimFx.cue(S, D, "beam_late", "", "")
	DirBeam.fbStart = answer == "sig"   # fireback-draws: his own signature fired back, late, starts on tier and stage alone too
	DirBeam.startClash(S, ex, String(rb.args.variant), float(res.dAdd) + float(data().late.scoreAdd))
	DirBeam.fbStart = false


static func _decided(S: SimState, ex, out: String, how: String) -> void:
	ex.branch = out
	ex.tag += " → " + out
	DirBeam._setLoser(S, ex, out)
	SimEvents.feed(S, ex.A.sigName + " → " + out, how)
	SimFx.beamOutcome(S, ex.A, ex.D, out)


# ---------------------------------------------------------------- the beam reaches him

## Beat "beamReach": the outcome, from what the defender did and what he holds now.
static func opReach(S: SimState, ex, args) -> void:
	var A = ex.A
	var D = ex.D
	if S.game.ko != null:
		return
	var c: Dictionary = data()
	var dir: int = held(D, A)
	var dodged: bool = (DirInterrupt.gi(D, DirInterrupt.BEAM_DODGED) & 1) != 0   # a tap in the window, kept when it came (fire, lateTick)
	if frontOn():
		_windowCue(S, D, A, false, DirInterrupt.gi(A, DirInterrupt.BEAM_TRAVEL))
		if (DirInterrupt.gi(D, DirInterrupt.BEAM_DODGED) & 2) != 0:
			args.perfect = true
	var out: String = "DODGE"
	var look: String = ""
	var how: String = "a dodge in time"
	if args.perfect:
		out = "DEFLECT"
		look = "walk" if dir == TOWARD else ("swat" if dir == AWAY else "split")
		how = "a perfect block, " + ("the stick toward: he walks through it" if dir == TOWARD else ("the stick away: he swats it aside" if dir == AWAY else "the stick level: it splits round him"))
	elif not dodged:
		out = String(DirData.beamOutcome(S, ex, float(args.dist), "none", false, true).out)
		how = "no answer"
		if out == "GUARD":
			how = "a held guard"
			if dir == TOWARD:
				look = "wade"
				how = "a held guard, the stick toward: he wades through it"
	_decided(S, ex, out, how)
	var after: float = float(c.afterTicks) / DirData.TICKS_PER_SEC
	var b = _main(S, A)
	if look == "":
		if out == "HIT" or out == "GUARD":
			if out == "GUARD":
				ex.sD = 1.0   # the guard he holds now, not his state when the tell began
			DirBeam.opBeamImpact(S, ex, {"out": out, "ux": args.ux, "uy": args.uy})
		elif out == "DODGE":
			DirBeam.opBeamDodge(S, ex, null)
		else:
			DirBeam.opBeamEscape(S, ex, null)
		DirExchange.schedule(ex, ex.t + after, "nop")
		return
	if look == "split" or look == "swat":
		DirInterrupt.deflect(S, D)
		SimFx.cue(S, D, "beam_" + look, "", "")
		_stop(A, b)
		if b != null and look == "split":
			_split(S, b, A, D, args)
		elif b != null:
			_swat(S, b, A, D)
		DirExchange.schedule(ex, ex.t + after, "nop")
		return
	# The walk (clean) and the wade (at guard damage): he advances through the beam to contact distance.
	if look == "wade":
		ex.sD = 1.0
		SimDamage.hit(S, ex, A, D, 200.0 * DirBeam.sigDamageMul(), {"stop": 0.08, "shake": 12.0, "big": true})
		if S.game.ko != null:
			return
		D.state = "locked"
	else:
		DirInterrupt.deflect(S, D)
	SimFx.cue(S, D, "beam_" + look, "", "")
	ex.loser = S.fighters.find(A)
	var w: Dictionary = c.walk
	var far: float = SimDetMath.hypot(SimWrap.sdx(D.x, A.x), A.y - D.y)
	var n: int = clampi(int(ceil(far / float(w.speed) * DirData.TICKS_PER_SEC)), int(w.minTicks), int(w.maxTicks))
	var r := SimState.Rush.new()
	r.tgt = A
	r.off = DirMelee.sideOff(D, A, float(DirData.contact().get("offset", 60.0)), "own")
	r.end = S.T + float(n) * SimConst.DT
	D.rush = r
	SimFx.rush(S, D, A, S.tick + n)
	if b != null:
		b.life = SimMathx.jmax(b.life, b.t + float(n) * SimConst.DT)   # the beam lasts as long as his walk
	DirExchange.schedule(ex, ex.t + float(n) / DirData.TICKS_PER_SEC, "beamArrive", {"look": look})


## The split: the beam parts round him. Two lesser beams leave from where he stands, either side of its line, and scar
## the ground behind him. They are the attacker's, and share what is left of the beam's cap on buildings.
static func _split(S: SimState, b, A, D, args) -> void:
	var c: Dictionary = data().split
	var a: float = float(c.spreadDeg) * SimMathx.PI / 180.0
	var cs: float = SimDetMath.cos(a)
	var sn: float = SimDetMath.sin(a)
	var ux: float = args.ux
	var uy: float = args.uy
	var rem: int = maxi(0, b.cap - b.levelled) if b.cap >= 0 else -1
	var len: float = float(c.lenBh) * DirInterrupt.BH
	_spawn(S, b, A, D.x, D.y + 36.0, ux * cs - uy * sn, ux * sn + uy * cs, len, float(c.widthMul), float(c.powerMul), (rem + 1) / 2 if rem >= 0 else -1)
	_spawn(S, b, A, D.x, D.y + 36.0, ux * cs + uy * sn, -ux * sn + uy * cs, len, float(c.widthMul), float(c.powerMul), rem / 2 if rem >= 0 else -1)


## The swat: the beam is turned aside from where he stands, and the director picks where it goes. A fighter pressured by
## collateral sends it at the sky; one who feeds on collateral sends it at the nearest standing building in reach; anyone
## else, or with no building near, into the ground beyond him. It is the swatter's: it counts against the beam's own cap
## and what it does is credited to him.
static func _swat(S: SimState, b, A, D) -> void:
	SimField.far()
	_swatRead(S, b, A, D)
	SimField.near()


static func _swatRead(S: SimState, b, A, D) -> void:
	var c: Dictionary = data().swat
	var len: float = float(c.lenBh) * DirInterrupt.BH
	var away: float = -SimDamage.jor(SimMathx.jsign(SimWrap.sdx(D.x, A.x)), D.face)
	var oy: float = D.y + 36.0
	var g: float = float(c.groundDeg) * SimMathx.PI / 180.0
	var ux: float = away * SimDetMath.cos(g)
	var uy: float = -SimDetMath.sin(g)
	var where: String = "into the ground"
	var plain := DirPlainFight.on()   # the plain fight: into the ground for both, by no role (rulings-2026-12-18.md section 1)
	if not plain and D.hasAnguish:
		var s: float = float(c.skyDeg) * SimMathx.PI / 180.0
		ux = away * SimDetMath.cos(s)
		uy = SimDetMath.sin(s)
		where = "at the sky"
	elif not plain and D.hasMenace:
		var best = null
		var bestD: float = len
		var nearBy: Array = WorldStructures.near(S, D.x, len)
		nearBy.sort()   # in index order: a tie goes to the same building as a walk of them all
		for bi in nearBy:
			var bd = S.buildings[bi]
			if not bd.alive:
				continue
			var dx: float = absf(SimWrap.sdx(D.x, bd.x))
			if dx < bestD and dx > SimBox.halfX(bd):   # past its footprint's width along the line, as drawn (SimBox)
				bestD = dx
				best = bd
		if best != null:
			var tx: float = SimWrap.sdx(D.x, best.x)
			var ty: float = WorldTerrain.groundY(S, best.x) + best.h * 0.5 - oy
			var l: float = SimDamage.jor(SimDetMath.hypot(tx, ty), 1.0)
			ux = tx / l
			uy = ty / l
			where = "at a building"
	SimEvents.feed(S, D.name + " SWATS IT", where)
	_spawn(S, b, D, D.x, oy, ux, uy, len, 1.0, 1.0, maxi(0, b.cap - b.levelled) if b.cap >= 0 else -1)


## Beat "beamArrive": he is through. The beam ends, and the attacker is left in recovery.
static func opArrive(S: SimState, ex, args) -> void:
	var A = ex.A
	var D = ex.D
	D.rush = null
	for b in S.beams:
		if b.A == A:
			b.life = SimMathx.jmin(b.life, b.t)
	if S.game.ko != null:
		return
	var n: int = int(data().walk.recoverTicks)
	A.stunTicks = maxi(A.stunTicks, n)
	SimFx.cue(S, D, "beam_arrive", "", "")
	SimEvents.feed(S, D.name + (" WADES THROUGH" if String(args.look) == "wade" else " WALKS THROUGH"), A.name + " has " + str(n) + " ticks of recovery left")


## The exchange ends (DirExchange.endEx): after a walk or a wade there is no pause before the next exchange, so the
## attacker's recovery is the defender's to use.
static func onEnd(S: SimState, ex) -> void:
	if ex.kind == "sig" and _beat(ex, "beamFire") != null:
		chargeCue(S, ex, false)   # it never fired
	if ex.kind != "sig":
		return
	DirBeamMove.onEnd(S, ex)
	for b in ex.beats:
		if b.op == "beamArrive" or (b.op == "clashResolve" and b.args is Dictionary and b.args.get("bs", {}).get("burst", false) and not DirExchange.finisherPlanned(ex)):   # ... nor after a struggle's burst: the winner may go after him at once. A finisher it started has its own pause after it
			S.dirS.cool = 0.0


# ---------------------------------------------------------------- the AI defender

## As a signature starts charging at an AI (DirBeam.opBeamCharge): what it will do about this beam, drawn once.
## answers: it already chose to answer in the tell.
static func aiPlan(S: SimState, ex, answers: bool) -> void:
	var D = ex.D
	if not on() or D.ai == null:
		return
	var lv: Dictionary = DirAI.lv()
	var sk: Dictionary = DirAI.skill()
	var st: int = int(D.ai.st)
	var plan: int = 0
	var r5: Dictionary = sk.perfectBlock
	var p: float = float(r5.guard) if st == 1 else (float(r5.press) if st == 0 else 0.0)
	if p > 0.0:
		p += float(r5.heavyAdd)
	if S.rng.next() < p * float(lv.perfectBlockMul):
		plan |= AI_PERFECT
	var lk: Dictionary = sk.get("beamLook", {})
	plan |= DirAI.pickW(S, [float(lk.get("split", 1.0)), float(lk.get("walk", 1.0)), float(lk.get("swat", 1.0))]) << AI_LOOK
	if S.rng.next() < float(lv.get("beamDodge", 0.0)):
		plan |= AI_DODGE
	if S.rng.next() < float(lv.get("beamWade", 0.0)):
		plan |= AI_WADE
	DirInterrupt.si(D, DirInterrupt.BEAM_AI, plan)
	var canSig: bool = (D.ki >= 45.0 and S.T >= D.sigReadyT) or SimFighter.sigFree(D)
	var late: bool = S.rng.next() < float(lv.get("beamLate", 0.0))
	var fb = _beat(ex, "beamFire")
	if late and not answers and fb != null and (plan & AI_PERFECT) == 0 and (canSig or D.ki >= 40.0):
		var k: float = S.rng.range_(2.0, SimMathx.jmax(3.0, float(data().late.ticks) - 4.0))
		DirExchange.schedule(ex, fb.t + k / DirData.TICKS_PER_SEC, "press", {"who": "D", "sig": canSig, "blast": not canSig})


## False while an AI defender whose dodge is not in time would tap inside the window: it taps too early or too late.
static func aiMayDodge(S: SimState, f) -> bool:
	var ex = DirBrawl.exOf(S)
	if ex == null or ex.kind != "sig" or ex.D != f or ex.branch != "" or not on():
		return true
	if (DirInterrupt.gi(f, DirInterrupt.BEAM_AI) & AI_DODGE) != 0:
		return true
	var c: Dictionary = data().dodge
	var fb = _beat(ex, "beamFire")
	if frontOn():
		var fr: Dictionary = data().front
		return fb != null or S.tick < _arrival(f, ex.A) - int(fr.dodgeBefore) or S.tick > _arrival(f, ex.A) + int(fr.dodgeAfter)
	if fb != null:
		return (fb.t - ex.t) * DirData.TICKS_PER_SEC > float(c.beforeTicks) + 0.5
	return S.tick - DirInterrupt.gi(f, DirInterrupt.BEAM_FIRE) > int(c.afterTicks)


## The stick an AI defender holds as a beam comes: the look of its perfect block, or toward when it wades. 0: nothing.
static func aiDir(S: SimState, f) -> float:
	var ex = DirBrawl.exOf(S)
	if ex == null or ex.kind != "sig" or ex.D != f or ex.branch != "" or not on():
		return 0.0
	var plan: int = DirInterrupt.gi(f, DirInterrupt.BEAM_AI)
	var s: float = SimDamage.jor(SimMathx.jsign(SimWrap.sdx(f.x, ex.A.x)), f.face)
	if (plan & AI_PERFECT) != 0:
		var lk: int = (plan >> AI_LOOK) & 3
		return s if lk == TOWARD else (-s if lk == AWAY else 0.0)
	return s if (int(f.ai.st) == 1 and (plan & AI_WADE) != 0) else 0.0
