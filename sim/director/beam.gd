class_name DirBeam
## Signature beams: the twin of beam.js (planBeam and its beat ops, startClash, fireBeam, sampleBeam, beamStep).


## Plans a signature from Combat's data (DirData).
static func planBeam(S: SimState, ex) -> void:
	var out: String = DirData.planBeam(S, ex)
	_setLoser(S, ex, out)


static func _setLoser(S: SimState, ex, out: String) -> void:
	if out == "HIT" or out == "GUARD":
		ex.loser = S.fighters.find(ex.D)
	elif out == "DODGE" or out == "ESCAPE":
		ex.loser = S.fighters.find(ex.A)


## Beat "beamCharge": the attacker rises above the defender and charges.
static func opBeamCharge(S: SimState, ex, args) -> void:
	var A = ex.A
	var D = ex.D
	var still: bool = DirBeamPlay.stationary()
	if not still or A.beamCharge == null:   # (a stick's hold has been charging already)
		A.beamCharge = S.T
	DirBeamPlay.chargeCue(S, ex, true)
	SimFx.banner(S, A.sigName.to_upper(), A.aura, 1.1, SimFx.slotOf(S, A))
	if still:
		A.vx = 0.0
		A.vy = 0.0
	else:
		var r := SimState.Rush.new()
		r.py = SimMathx.jmin(SimConst.CEILING - 200.0, D.y + args.rise)
		r.px = DirBeamPlay.standoffX(S, A, D, r.py)
		r.end = S.T + 0.55
		A.rush = r
	SimFx.ring(S, A.x, A.y + 40.0, 260.0, A.aura, 0.8, 10.0, 0.0, SimFx.slotOf(S, A))
	# Step 2b: an AI defender may answer the beam, by the same rule as a player: its own signature (45 ki and the cooldown
	# over), or else a heavy blast (40 ki). How often is its difficulty (control-rules.md §10); the press comes in the tell.
	var answers: bool = false
	if DirData.beamAtFire() and D.ai != null:
		var canSig: bool = (D.ki >= 45.0 and S.T >= D.sigReadyT) or SimFighter.sigFree(D)   # the last stand answers free
		if (canSig or D.ki >= 40.0) and S.rng.next() < float(DirAI.lv().beamAnswer):
			answers = true
			DirExchange.schedule(ex, ex.t + S.rng.range_(0.15, 0.6), "press", {"who": "D", "sig": canSig, "blast": not canSig})
	DirBeamPlay.aiPlan(S, ex, answers)   # the beam plays: its perfect block and its look, its dodge, its wade, a late answer


## True while f is one of the two fighters of a live clash (the beam struggle). The host and the input layer read it
## (docs/controls/tech-and-pulse-input.md): clash presses are the clash's, and the Simple layout fires on press.
## Game Design's provisional signature limit (agency-pass.md section 5; interrupts.json `signature`): with the switch on,
## a signature recharges in cooldownSec (not the fighter's own sigCooldown) and does damageMul of its damage, because
## there will be several times as many. Off, or in a profile without the perfect block, both are as they were.
static func sigCooldown(f) -> float:
	var sg: Dictionary = DirInterrupt.data().get("signature", {})
	return float(sg.cooldownSec) if DirInterrupt.on() and sg.get("provisional", false) else f.sigCooldown


static func sigDamageMul() -> float:
	var sg: Dictionary = DirInterrupt.data().get("signature", {})
	return float(sg.damageMul) if DirInterrupt.on() and sg.get("provisional", false) else 1.0


static func inClash(S: SimState, f) -> bool:
	return S.game.clash != null and (S.game.clash.A == f or S.game.clash.D == f)


## Beat "beamFire": fire, or start a beam clash; the outcome was decided when the beam was planned.
static func opBeamFire(S: SimState, ex, args) -> void:
	var A = ex.A
	var D = ex.D
	var out: String = args.out
	var variant: String = args.variant
	var dist: float = args.dist
	A.beamCharge = null
	DirBeamPlay.chargeCue(S, ex, false)
	if S.game.ko != null:
		return
	var dAdd: float = 0.0
	var answered: bool = false
	if out == "":
		# Step 2b: the outcome is decided now, from what the defender did during the tell (DirData.beamOutcome).
		var answer: String = _answer(S, D)
		if answer == "none" and DirBeamPlay.on():
			DirBeamPlay.fire(S, ex, args)   # the beam plays: it leaves now, and the outcome is read when it reaches him
			return
		var res: Dictionary = DirData.beamOutcome(S, ex, dist, answer, args.get("perfect", false))
		out = res.out
		dAdd = res.dAdd
		answered = true
		ex.branch = out
		ex.tag += " → " + out
		_setLoser(S, ex, out)
		SimEvents.feed(S, A.sigName + " → " + out, "the defender's answer: " + answer)
		SimFx.beamOutcome(S, A, D, out)
	var len: float = SimMathx.jmin(4200.0 * SimConst.WS, dist + float(A.ld.beamOvershoot[_tierIx(A)]) * SimConst.WS)   # the tier gate: was 2000 + 400 x tier
	var ox: float = A.x
	var oy: float = A.y + 38.0
	var aimY: float = D.y + 36.0
	if out == "CLASH":
		if not answered:
			D.ki -= 40.0   # the old profiles' automatic clash; an answering request has paid its own cost
		startClash(S, ex, variant, dAdd)
		return
	var dxs: float = SimWrap.sdx(ox, D.x)
	var dyy: float = aimY - oy
	var L: float = SimDamage.jor(SimDetMath.hypot(dxs, dyy), 1.0)
	var ux: float = dxs / L
	var uy: float = dyy / L
	fireBeam(S, A, ox, oy, ux, uy, len, variant)
	var reach: float = SimMathx.jmin(0.2, dist / len * 0.22)
	if out == "DEFLECT":
		DirInterrupt.deflect(S, D)   # step 3: a perfect block of the fire beat; the beam is turned aside
	elif out == "HIT" or out == "GUARD":
		DirExchange.schedule(ex, ex.t + reach, "beamImpact", {"out": out, "ux": ux, "uy": uy})
	elif out == "DODGE":
		DirExchange.schedule(ex, ex.t + 0.02, "beamDodge")
	else:
		DirExchange.schedule(ex, ex.t + 0.02, "beamEscape")
	DirExchange.schedule(ex, ex.t + 0.9, "nop")
	DirCamIntent.exchange(S, ex, "beam:" + out)   # the camera-intent feed: the beam's plan, its outcome known


## The defender's answer to a beam, taken from its queue at the fire beat (stance-matrix.md §7.2): its own signature
## (45 ki, the cooldown over), or a heavy energy attack with 40 ki. The request is spent and its cost paid here. A light
## blast or a physical attack is no answer: the beam goes through.
static func _answer(S: SimState, D) -> String:
	var q: Array = D.act.queue
	for k in range(q.size()):
		if int(q[k][0]) == SimAct.SIG and ((D.ki >= 45.0 and S.T >= D.sigReadyT) or SimFighter.sigFree(D)):
			q.remove_at(k)
			if SimFighter.sigFree(D):
				SimFighter.lastStandUse(S, D)   # the last stand: no cost, and the window closes
			else:
				D.ki -= 45.0
			D.sigReadyT = S.T + sigCooldown(D)
			return "signature"
	for k in range(q.size()):
		if int(q[k][0]) == SimAct.HEAVY and int(q[k][1]) == 1 and D.ki >= 40.0:
			q.remove_at(k)
			D.ki -= 40.0
			return "heavy_blast"
	return "none"


## Beat "beamImpact": the beam connects (HIT) or is blocked (GUARD).
static func opBeamImpact(S: SimState, ex, args) -> void:
	var A = ex.A
	var D = ex.D
	var out: String = args.out
	if S.game.ko != null:
		return
	# Biomes W2: the row's twist (sigvariants.json `twist`) lands on the aftermath, so its impact waits for the carve.
	var tw: Dictionary = DirSigAfter.twistFor(S, A, out)
	if not tw.is_empty() and DirSigAfter.waiting(S, A) and int(args.get("wait", 0)) < DirSigAfter.WAIT_MAX:
		var a2: Dictionary = args.duplicate()
		a2["wait"] = int(args.get("wait", 0)) + 1
		DirExchange.schedule(ex, ex.t + SimConst.DT, "beamImpact", a2)
		return
	if D.state == "locked":
		D.state = "free"
	SimDamage.hit(S, ex, A, D, DirBeamMove.hitDamage(A, (200.0 if out == "GUARD" else 230.0) * sigDamageMul()), {"ignoreStance": out != "GUARD", "stop": 0.14, "shake": 16.0, "big": true})   # the stick beam's own move: by its stage
	_blast(S, A, D.x, D.y + 30.0, 60.0 + A.tier * 30.0)
	if S.game.ko == null:
		D.state = "locked"
		var force: float = SimPower.sendForce(S, A, 1300.0 if out == "GUARD" else 2600.0, "beam.guarded" if out == "GUARD" else "beam.signature")
		var kind: String = String(tw.get("kind", ""))
		var twisted: bool = false
		if kind == "under":
			twisted = DirSigAfter.under(S, A, D)
		elif kind == "wall":
			twisted = DirSigAfter.wall(S, A, D, tw, args.ux, force)
		if not twisted:
			DirLaunch.doLaunch(S, A, D, {"ux": args.ux, "uy": args.uy * 0.6 + 0.12}, force, true)
			if kind == "skate":
				DirSigAfter.skate(S, A, D, tw)
		DirExchange.decisive(S, ex, A, D, "beam")


const DODGE_DRIFT_X: float = 420.0   # the dodger's drift after the beam dodge, units per second
const DODGE_DRIFT_Y: float = 180.0
const DODGE_UP: float = 300.0        # how far up the dodge goes, units


## Beat "beamDodge".
static func opBeamDodge(S: SimState, ex, _args) -> void:
	var D = ex.D
	SimFx.afterimage(S, D)
	if DirGrapple.flyOn():   # the same way up in ticks, at a throw's speed (grapple.throw.fly)
		var step: float = DirGrapple.flyStep()
		var n: int = maxi(1, int(ceil(DODGE_UP / step - 1.0e-6)))
		D.y += DODGE_UP / float(n)
		for k in range(1, n):
			DirExchange.schedule(ex, ex.t + (float(k) - 0.5) * SimConst.DT, "beamDodgeStep", {"up": DODGE_UP / float(n)})   # (half a tick early: one a tick, whatever the clock rounds to)
	else:
		D.y += DODGE_UP
	# CC-005: freed at the dodge, drifting up and away from the beam (it hung locked for 0.9 s). No draw.
	D.state = "free"
	D.vx = SimMathx.jsign(SimWrap.sdx(ex.A.x, D.x)) * DODGE_DRIFT_X
	D.vy = DODGE_DRIFT_Y
	SimFx.banner(S, "DODGED", "#9fe0ff", 0.7)


## Beat "beamDodgeStep": the dodge's way up, one tick of it. Hit or held in the meantime, the rest of it is dropped.
static func opBeamDodgeStep(ex, args) -> void:
	if ex.D.state == "free":
		ex.D.y += float(args.up)


## Beat "beamEscape".
static func opBeamEscape(S: SimState, ex, _args) -> void:
	var A = ex.A
	var D = ex.D
	SimFx.afterimage(S, D)
	D.state = "free"
	D.vx = SimMathx.jsign(SimWrap.sdx(A.x, D.x)) * 1600.0
	D.vy = S.rng.range_(-100.0, 300.0)
	SimFx.banner(S, "ESCAPED", "#9fe0b0", 0.7)


## beam.js startClash sc(f): one draw per call, attacker first.
static func _clashScore(S: SimState, f) -> float:
	return f.tier * 10.0 + f.ki * 0.35 + S.rng.range_(0.0, 16.0) + (0.0 if DirPlainFight.on() else (f.menace * f.md.menaceBeam if f.hasMenace else 0.0)) + DirExchange.flowEdge(f)   # D1b: meters.json beam_power; section 22: his flow


## dAdd: added to the defender's score (an answering heavy blast clashes at -10).
static func startClash(S: SimState, ex, variant: String, dAdd: float = 0.0) -> void:
	if struggleOn():
		_startStruggle(S, ex, variant, dAdd)
		return
	var A = ex.A
	var D = ex.D
	var aw: bool = _clashScore(S, A) > _clashScore(S, D) + dAdd
	var c := SimState.Clash.new()
	c.A = A
	c.D = D
	c.t0 = S.T
	c.dur = 1.6
	c.aw = aw
	S.game.clash = c
	DirCalm.atSetPiece(S, ex, S.tick + int(round((c.dur + 1.0) * DirData.TICKS_PER_SEC)))   # (rulings-2026-10-23 3: its end is a calm moment; ask now)
	SimFx.banner(S, "BEAM CLASH", "#ffffff", 1.2)
	DirExchange.schedule(ex, ex.t + 1.6, "clashResolve", {"aw": aw, "variant": variant})
	DirExchange.schedule(ex, ex.t + 2.6, "nop")
	DirCamIntent.exchange(S, ex, "clash")   # the camera-intent feed: the beam clash's plan


# ---------------------------------------------------------------- the beam struggle (rule-of-cool.md section 2, 2026-10-16)

static var _bsOn = null
static var _bsOnOf = null


## beamStruggle; with the beam trial on (DirBeamSpace), the trial's struggle numbers over it (interrupts.json beamPlays.space.struggle).
static func _bs() -> Dictionary:
	var b: Dictionary = DirInterrupt.data().get("beamStruggle", {})
	if not DirBeamSpace.on():
		return b
	if _bsOn == null or not is_same(_bsOnOf, b):
		_bsOn = b.duplicate(true)
		var tr: Dictionary = DirBeamSpace.cfg().get("struggle", {})
		for k in tr.keys():
			if not String(k).begins_with("_"):
				_bsOn[k] = tr[k]
		_bsOnOf = b
	return _bsOn


static func struggleOn() -> bool:
	return bool(_bs().get("enabled", false))


## A fighter's power for the head start: tier, ki, menace and flow, as the old score had them, with no draw. Under the beam trial with its
## struggle's power (S1, Game Design's wave 1 balance read, 2026-11-30) it reads what was fired, not what is left: tier x power.tier, the
## beam's stage x power.stage (DirBeamMove.fired; power.noStage for a beam that came from no staged hold) and ki left x power.kiLeft, menace
## and flow as before. st: the stage to count in place of his own (a fire-back counts its rival's: _answerStage; 0 counts as noStage).
static func _power(f, st: int = -1) -> float:
	var pw = _bs().get("power", null)
	if pw is Dictionary:
		var stg: int = st if st >= 0 else DirBeamMove.fired(f)
		return f.tier * float(pw.tier) + float(stg if stg > 0 else int(pw.get("noStage", 3))) * float(pw.stage) + f.ki * float(pw.kiLeft) + (0.0 if DirPlainFight.on() else (f.menace * f.md.menaceBeam if f.hasMenace else 0.0)) + DirExchange.flowEdge(f)
	return f.tier * 10.0 + f.ki * 0.35 + (0.0 if DirPlainFight.on() else (f.menace * f.md.menaceBeam if f.hasMenace else 0.0)) + DirExchange.flowEdge(f)


## fireback-draws (Game Design's ruling (a), 2026-11-30): the struggle starting now came from a fire-back. Set by its caller around
## startClash, as DirBeamSpace.meetMid is: the stick's fire-back and his own signature fired back at a travelling beam (DirBeamPlay), and a
## trial beam fired back at a trial beam (DirBeamSpace.firedBack). Air meets that aren't answers, the old exchange's clash and a heavy blast
## pressed into a beam leave it false.
static var fbStart: bool = false


## A fire-back isn't a heavy blast (Game Design, 2026-11-30, as narrowed): under the trial's power block with power.fireBackMatches, its head
## start drops the answer's handicap. The stick's fire-back is booked as a heavy_blast answer, whose template rule takes 10 off the defender's
## score (templates.json clashScoreAdd), so an early held answer against Easy started 0.05 down and drew 23 times in 100, every one 0.01 past
## the middle. Its _power stays whole: menace and flow count (pillar 5).
static func _fbLevel() -> bool:
	var pw = _bs().get("power", null)
	return pw is Dictionary and bool(pw.get("fireBackMatches", false))


## Game Design's ruling (2026-11-30, power.fireBackMatches): a fire-back counts the higher of its own stage and its rival's, so it never narrows
## (beam-physics.md, width rule 5): a stage 1 answering a stage 3 starts level, a stage 6 answering a stage 1 keeps its own and starts ahead,
## as unanswered beams would. Each is read as _power reads it (0 as power.noStage). D answered A: the struggle's other side where it came
## from an answer (the old fire-back, the stick's answer to a travelling beam), or, where two trial beams met, the later one if his hold
## began after A's beam had left (DirBeamSpace.firedBack). -1: his own stage.
static func _answerStage(A, D) -> int:
	var pw = _bs().get("power", null)
	if not (pw is Dictionary) or not bool(pw.get("fireBackMatches", false)):
		return -1
	if DirBeamSpace.meetMid >= 0.0 and not DirBeamSpace.firedBack(D):
		return -1
	var ns: int = int(pw.get("noStage", 3))
	var riv: int = DirBeamMove.fired(A)
	var own: int = DirBeamMove.fired(D)
	return riv if (riv if riv > 0 else ns) > (own if own > 0 else ns) else -1


## The beam struggle: a tug of war on the pulse. The meeting point (S.game.clash.mid, 0 at A's hands, 1 at D's) starts in
## the middle, moved toward the weaker side by state (headMax of the line at most; dAdd is the defender's, as before).
## Every pulseTicks a pulse. It ends when the point reaches a fighter, when one lets go, or on time after the last pulse.
## The AI's presses are drawn here, one keyed draw a pulse: it hits its level's share, never inside sharpTicks of the
## pulse, and never lets go.
static func _startStruggle(S: SimState, ex, variant: String, dAdd: float) -> void:
	var bs: Dictionary = _bs()
	var A = ex.A
	var D = ex.D
	var fb: bool = fbStart and _fbLevel()   # fireback-draws: a fire-back isn't a heavy blast, so no answer's handicap (dAdd)
	var head: float = clampf((_power(A) - _power(D, _answerStage(A, D)) - (0.0 if fb else dAdd)) * float(bs.headPerPoint), -float(bs.headMax), float(bs.headMax))
	var n: int = int(bs.pulses)
	var pt: int = int(bs.pulseTicks)
	var endTicks: int = n * pt + int(bs.surgeTicks) + 1 + _runTicks()   # with the burst's run: the ticks from the close of pushing to the blast
	var c := SimState.Clash.new()
	c.A = A
	c.D = D
	c.t0 = S.T
	c.dur = float(endTicks) / DirData.TICKS_PER_SEC
	c.aw = head >= 0.0
	c.mid = clampf(0.5 + head + DirBeamPlay.meetShift(), 0.0, 1.0)   # a fire-back starts where the fronts meet
	var cc: Dictionary = DirBeamSpace.cfg().get("clash", {})
	var sm: float = float(cc.get("startMin", 0.25))
	if DirBeamSpace.meetMid >= 0.0:
		c.mid = clampf(DirBeamSpace.meetMid + head, sm, 1.0 - sm)   # in space: where the fronts met, plus power's head start, never so near a fighter that it's over before he can push
	if DirBeamSpace.on() and String(cc.get("startAt", "meet")) == "middle":
		# N1, and Game Design's ruling on the old fire-back (2026-11-28): under the trial every struggle starts at the middle plus power's
		# head start, wherever the fronts met; a late answer's shift toward the answerer is dropped. The point is the start from the first
		# tick: VFX draws the knot from beam_meet's raw place to it over the count-in (clash.easeToStart "countIn", docs/vfx knot-slide)
		c.mid = clampf(0.5 + head, sm, 1.0 - sm)
	S.game.clash = c
	DirCalm.atSetPiece(S, ex, S.tick + endTicks + int(round(DirData.TICKS_PER_SEC)))   # (rulings-2026-10-23 3: its end is a calm moment; ask now)
	SimFx.banner(S, "BEAM STRUGGLE", "#ffffff", 1.2)
	var st := {"t0": ex.t, "mid": c.mid, "head": head, "surgesA": 0, "surgesD": 0, "straysA": 0, "straysD": 0, "voidA": false, "voidD": false,
		"claimA": [], "claimD": [], "aiA": [], "aiD": [], "prevA": DirGrapple._bits(A.input), "prevD": DirGrapple._bits(D.input), "letGo": ""}
	var offs: Array = bs.aiOffsets
	var hit: float = float(bs.aiHit.get(DirAI.level if DirAI.level != "" else String(DirAI.skill().level), bs.aiHit.medium))
	for side in ["A", "D"]:
		if (A if side == "A" else D).ai == null:
			continue
		var at: Array = []
		for k in range(1, n + 1):
			var key: int = (S.tick * 32 + k) * 2 + (0 if side == "A" else 1)
			if bs.has("aiHold") and SimRng.keyed(int(S.game.seed), "beam.struggle.hold", key) < float(bs.aiHold.get(DirAI.level if DirAI.level != "" else String(DirAI.skill().level), 0.0)):
				st["aiHold" + side] = (st.get("aiHold" + side, []) as Array) + [k]   # the trial: the pulses it holds its stick toward him
			if SimRng.keyed(int(S.game.seed), "beam.struggle.hit", key) < hit:
				var j: int = mini(offs.size() - 1, int(SimRng.keyed(int(S.game.seed), "beam.struggle.at", key) * float(offs.size())))
				at.append(k * pt + int(offs[j]))
		st["ai" + side] = at
	if WorldStruggleMeet.on():
		# World's meeting point (docs/world/struggle-meet.md): the beams carve as they did until now, then stop where their fronts are; the point's heights for the end, and the ring clock
		st["ys"] = []
		st["lastRing"] = -1
		for b in S.beams:
			if b.A == A or b.A == D:
				carryCut(S, b, "struggle")   # carryon-fx: the struggle holds it still, its carry-on with it
				b.stopAt = b.p * b.len if b.stopAt < 0.0 else minf(b.stopAt, b.p * b.len)
	DirExchange.schedule(ex, ex.t + c.dur, "clashResolve", {"aw": c.aw, "variant": variant, "bs": st})
	var e = _cue(S, A, D, "beam_struggle", "start", c.mid)
	e.n = S.tick + endTicks
	DirCamIntent.exchange(S, ex, "clash")   # the camera-intent feed: the struggle's plan


## A cue of the struggle: actor, target, text, and the meeting point after it in x and amount.
static func _cue(S: SimState, f, o, name: String, text: String, mid: float, source: String = ""):
	SimFx.cue(S, f, name, text, source)
	var e = S.out.fx[S.out.fx.size() - 1]
	e.target = float(S.fighters.find(o)) if o != null else -1.0
	e.x = mid
	e.amount = mid
	return e


## The struggle's point in the world with A's hands at 0 and D's at 1: [x, y, z] (the cue's formula; arrays, not a Vector3, to stay in float64).
static func _meetPoint(A, D, mid: float) -> Array:
	return [SimWrap.wrap(A.x + SimWrap.sdx(A.x, D.x) * mid), A.y + 38.0 + (D.y - A.y) * mid, A.z + (D.z - A.z) * mid]


## One side of WorldStruggleMeet's event: his slot, and what his beam brought. A beam of the stick's own move (DirBeamMove) brings its stage of its
## count; any other (a signature's beam, the computer's old path) says nothing, which is all of his energy, and counts as a signature when its variant is one
## (x9 in World's meeting). `variant` is the attacker's beam's; the defender's is his live beam's.
static func _meetSide(S: SimState, f, variant: String) -> Dictionary:
	var out := {"slot": S.fighters.find(f)}
	var stg: int = DirBeamMove.fired(f)
	if stg > 0:
		out["stage"] = stg
		out["count"] = DirBeamMove.stageCount(f)
		out["sig"] = false
		return out
	var vn: String = variant
	if vn == "":
		for b in S.beams:
			if b.A == f:
				vn = b.variant
	out["sig"] = not DirData.sigByName(vn).is_empty()
	return out


## The end-of-struggle event of World's meeting point (docs/world/struggle-meet.md), built the same way for the ring and the end: the point, how it ended,
## the seconds it ran, the point's lowest height in the last second, and both sides.
static func _meetEvent(S: SimState, ex, st: Dictionary, how: String, mid: float, variant: String) -> Dictionary:
	var p: Array = _meetPoint(ex.A, ex.D, mid)
	var low: float = float(p[1])
	for y in st.get("ys", []):
		low = minf(low, float(y))
	return {"x": p[0], "y": p[1], "z": p[2], "how": how, "run": maxf(0.0, ex.t - float(st.t0)), "lowY": low,
		"a": _meetSide(S, ex.A, variant), "d": _meetSide(S, ex.D, "")}


## The struggle's end, for VFX's shockwave and World's crater (beamStruggle.endEvent; Orb's note): the cue beam_clash_end. text the
## outcome (win: overwhelmed or run out on his side; break: he let go; draw: they detonated), x, y, z the meeting point in the world,
## amount the point (0 at A's hands to 1 at D's), energy the clash's (both beams' damage at the pair's mean tier), winner and loser
## their slots (-1 at a draw), n the surges it took, source the ending as beam_end names it (time, overwhelmed, letgo, detonate). Called
## once for any ending. Off, nothing is emitted. (World's struggle-meeting-point call goes here, ahead of the switch: its own.)
## With World's meeting point on (`res`, WorldStruggleMeet.meet's return, made at the top of _resolveStruggle), the cue also carries r (the bowl's radius, 0 for a scorch
## or an air burst), rGlass (the wave's radius before the height cut), shape ("bowl", "scorch" or "air") and dug (the energy dug).
static func _clashEnd(S: SimState, A, D, W, L, outcome: String, how: String, mid: float, st: Dictionary, res: Dictionary = {}) -> void:
	if not bool(_bs().get("endEvent", false)):
		return
	SimFx.cue(S, W if W != null else A, "beam_clash_end", outcome, how)
	var e = S.out.fx[S.out.fx.size() - 1]
	e.x = SimWrap.wrap(A.x + SimWrap.sdx(A.x, D.x) * mid)
	e.y = A.y + 38.0 + (D.y - A.y) * mid
	e.z = A.z + (D.z - A.z) * mid
	e.amount = mid
	e.energy = 2.0 * 260.0 * sigDamageMul() * (float(A.tier) + float(D.tier)) * 0.5
	e.winner = float(S.fighters.find(W)) if W != null else -1.0
	e.loser = float(S.fighters.find(L)) if L != null else -1.0
	e.n = int(st.surgesA) + int(st.surgesD)
	if bool(res.get("on", false)):
		e.r = float(res.r)
		e.rGlass = float(res.glassR)
		e.shape = String(res.kind)
		e.dug = float(res.dug)


## struggle.pushMode (Game Design, playable-build.md section 3): what a player presses to push in a beam struggle, his own option, by slot from
## the match's setup (sim.gd's _mHead sets pushModes, as it sets DirAI.level). "stick": a flick of the right stick toward the rival on the beat
## pushes and one away lets go, and the face buttons do nothing; "face": X, Y or B, and A lets go. The same window and the same push. The
## computer is unaffected. Off (pushMode.enabled false): face for everyone, as it was.
static var pushModes: PackedStringArray = PackedStringArray()


static func pushOn() -> bool:
	return struggleOn() and bool(_bs().get("pushMode", {}).get("enabled", false))


## The setup's push modes: a list by slot, one word for all, or none (each takes the default).
static func pushModesOf(setup: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var v = setup.get("pushMode", null)
	if v is Array:
		for x in v:
			out.append(String(x))
	elif v is String:
		out.append(String(v))
	return out


## f's push mode: his slot's, or the default; never a reserved or unknown one.
static func pushModeOf(S: SimState, f) -> String:
	if not pushOn():
		return "face"
	var pm: Dictionary = _bs().pushMode
	var k: int = S.fighters.find(f)
	var m: String = ""
	if pushModes.size() == 1:
		m = pushModes[0]
	elif k >= 0 and k < pushModes.size():
		m = pushModes[k]
	return m if (pm.values as Array).has(m) else String(pm.default)


## A stick-mode push this tick: a flick toward is a surge, away a let-go (the reader's request edge: the stick has to come back under its
## release line before the next counts, so holding or scrubbing does nothing).
static func _stickPush(S: SimState, f) -> String:
	if not f.input.rsStart:
		return "none"
	var d: int = DirStick.relative(S, f, int(f.input.rsDir))
	return "surge" if d == DirStick.TOWARD else ("letgo" if d == DirStick.AWAY else "none")


static func _struggleBeat(ex):
	for b in ex.beats:
		if not b.done and b.op == "clashResolve" and b.args != null and b.args.has("bs"):
			return b
	return null


## Once a tick in a struggle (DirExchange's tick): the pulse's cue, the presses, and its end. A player's press is read
## from his intent by Controls' reader, so every layout surges and lets go as docs/controls/struggle-input.md says.
static func clashTick(S: SimState, ex) -> void:
	if S.game.clash == null:
		return
	var rb = _struggleBeat(ex)
	if rb == null:
		return
	var st: Dictionary = rb.args.bs
	var bs: Dictionary = _bs()
	var rel: int = int(round((ex.t - float(st.t0)) * DirData.TICKS_PER_SEC))
	var pt: int = int(bs.pulseTicks)
	if st.has("run"):   # pushing has closed: the point runs to its end, and no press, stick or guard is read any more
		_runTick(S, ex, rb, st)
		return
	if rel > 0 and rel % pt == 0 and rel / pt <= int(bs.pulses):
		var e = _cue(S, ex.A, ex.D, "beam_pulse", "countin" if (bs.has("countIn") and rel / pt <= int(bs.countIn)) else "", float(st.mid))
		e.k = rel / pt   # the pulse, 1 to pulses
		e.n = S.tick
		if bs.has("hold") and (bool(bs.get("holdInCountIn", true)) or not bs.has("countIn") or rel / pt > int(bs.countIn)):
			_holdStep(S, ex, st, bs, rel / pt)   # the trial: a stick held toward him pushes at each pulse (holdInCountIn false: not on the count-in's, S3)
	for side in ["A", "D"]:
		var f = ex.A if side == "A" else ex.D
		if f.ai != null:
			if (st["ai" + side] as Array).has(rel):
				_press(S, ex, f, side, rel, st, bs)
			continue
		var mode: String = pushModeOf(S, f)
		if rel == 1 and pushOn():
			SimFx.cue(S, f, "push_mode", mode, "")   # his mode, for the teaching in the left panel (UI)
		var what: String = "none"
		if rel > 0:   # a press on the tick it starts was for what came before
			what = _stickPush(S, f) if mode == "stick" else SimPressRead.struggle_press(DirGrapple._bitsIntent(int(st["prev" + side])), f.input)
		st["prev" + side] = DirGrapple._bits(f.input)
		if what == "letgo":
			_letGo(S, ex, f, side, rel - DirBrawl._waited(f), st, bs)
		elif what == "surge":
			_press(S, ex, f, side, rel - DirBrawl._waited(f), st, bs)
	var mid: float = float(st.mid)
	if st.has("ys"):
		# World's meeting point: the point's height for the last second (the end reads its lowest), and a ring at the point at most every ringMinGapSec
		var ys: Array = st.ys
		ys.append(float(_meetPoint(ex.A, ex.D, mid)[1]))
		if ys.size() > 60:
			ys.pop_front()
		if rel > 0 and WorldStruggleMeet.ringDue(int(st.lastRing), S.tick):
			var total: float = float(pt * int(bs.pulses) + int(bs.surgeTicks))
			WorldStruggleMeet.ring(S, _meetEvent(S, ex, st, "time", mid, ""), clampf(float(rel) / total, 0.0, 1.0))
			st.lastRing = S.tick
	if mid >= 1.0 or mid <= 0.0 or st.letGo != "":
		rb.t = ex.t   # it ends: the resolve beat runs on the next tick
	elif rel >= pt * int(bs.pulses) + int(bs.surgeTicks):
		if _runTicks() > 0:
			st["run"] = 0   # the last window is over: from the next tick the point runs (the burst)
		else:
			rb.t = ex.t


## The beam trial's steady pressure, at each pulse: a stick held toward the rival (on the face-button layout, X, Y or B held too) pushes
## bs.hold of the line; both holding, power decides by holdBoth (bs.hold without it; even power or holdBoth 0, the point stays: S2, power
## had its say at the start); letting go, he slides back.
static func _holdStep(S: SimState, ex, st: Dictionary, bs: Dictionary, k: int) -> void:
	var ha: bool = _holding(S, ex.A, st, "A", k)
	var hd: bool = _holding(S, ex.D, st, "D", k)
	var step: float = 0.0
	if ha and hd:
		step = signf(_power(ex.A) - _power(ex.D)) * float(bs.get("holdBoth", bs.hold))
	elif ha:
		step = float(bs.hold)
	elif hd:
		step = -float(bs.hold)
	if step == 0.0:
		if ha and hd:
			_cue(S, ex.A, ex.D, "struggle_hold", "both", float(st.mid)).k = k   # both hold at equal power (or holdBoth 0): the point stays, and the grind sounds (Audio)
		return
	var mid: float = clampf(float(st.mid) + step, 0.0, 1.0)
	st.mid = mid
	S.game.clash.mid = mid
	_cue(S, ex.A if step > 0.0 else ex.D, ex.D if step > 0.0 else ex.A, "struggle_hold", "both" if (ha and hd) else "one", mid).k = k


static func _holding(S: SimState, f, st: Dictionary, side: String, k: int) -> bool:
	if f.ai != null:
		return (st.get("aiHold" + side, []) as Array).has(k)
	if f.input == null:
		return false
	if pushModeOf(S, f) == "face" and (f.input.lightHeld or f.input.heavyHeld or f.input.sigHeld):
		return true   # the face-button layout's steady push: X, Y or B held (UI)
	return f.input.rsHeld and DirStick.relative(S, f, int(f.input.rsDir)) == DirStick.TOWARD


## The pulse a press at rel answers, or 0: the nearest, if it is within surgeTicks.
static func _pulseOf(rel: int, bs: Dictionary) -> int:
	var pt: int = int(bs.pulseTicks)
	var k: int = int(round(float(rel) / float(pt)))
	return k if k >= 1 and k <= int(bs.pulses) and absi(rel - k * pt) <= int(bs.surgeTicks) else 0


## One press of X, Y or B. The first in a pulse's window is a surge toward the rival, sharp within sharpTicks, and near
## his own hands (comebackZone) times comebackMul. A press off the pulse, or a second press in a window, is a stray: it
## moves nothing and voids his next surge, so a masher does as well as a fighter who doesn't press, and no worse.
static func _press(S: SimState, ex, f, side: String, rel: int, st: Dictionary, bs: Dictionary) -> void:
	var o = ex.D if side == "A" else ex.A
	var k: int = _pulseOf(rel, bs)
	var claim: Array = st["claim" + side]
	var was: float = float(st.mid)
	if bs.has("countIn") and rel <= int(bs.countIn) * int(bs.pulseTicks) + int(bs.surgeTicks):
		_cue(S, f, o, "beam_surge", "countin", was).k = k   # the trial's count-in: told whether it was on the pulse (k 0: it wasn't); it moves nothing and costs nothing
		return
	if k == 0 or claim.has(k):
		st["void" + side] = true
		st["strays" + side] = int(st["strays" + side]) + 1
		_cue(S, f, o, "beam_stray", "", was).k = k
		return
	claim.append(k)
	if st["void" + side]:
		st["void" + side] = false
		_cue(S, f, o, "beam_stray", "void", was).k = k
		return
	var sharp: bool = absi(rel - k * int(bs.pulseTicks)) <= int(bs.sharpTicks)
	var amt: float = float(bs.sharp) if sharp else float(bs.surge)
	if (was if side == "A" else 1.0 - was) <= float(bs.comebackZone):
		amt *= float(bs.comebackMul)   # the comeback: a surge from close to his own hands pushes harder
	var mid: float = clampf(was + (amt if side == "A" else -amt), 0.0, 1.0)
	st.mid = mid
	S.game.clash.mid = mid
	st["surges" + side] = int(st["surges" + side]) + 1
	_cue(S, f, o, "beam_surge", "sharp" if sharp else "surge", mid).k = k


## A press of A, the gamble for the side that is losing. On the pulse he slips aside (the resolve beat plays it). Off it
## he is caught letting go, and the point is at him.
static func _letGo(S: SimState, ex, f, side: String, rel: int, st: Dictionary, bs: Dictionary) -> void:
	if st.letGo != "":
		return
	if _pulseOf(rel, bs) != 0:
		st.letGo = side
		return
	var mid: float = 0.0 if side == "A" else 1.0
	st.mid = mid
	S.game.clash.mid = mid


## The struggle's end (the clashResolve beat with its state). The point at a fighter: he is overwhelmed, taking the
## winner's beam and part of his own, launched along the beam's line, which carves what is there. A let-go on the pulse:
## the rival's beam carries on past him and carves, and he takes a share of it with no launch. On time within drawBand of
## the middle: the beams detonate where they meet, both are thrown back and take a share of the other's beam, and the
## ground there craters by the higher tier. On time further over: the side it is on takes a share, with no launch. With the burst on
## (beamStruggle.burst), both endings on time go off at the point and throw them (_fling, _slideBack).
static func _resolveStruggle(S: SimState, ex, args) -> void:
	var A = ex.A
	var D = ex.D
	var st: Dictionary = args.bs
	var bs: Dictionary = _bs()
	var mid: float = float(st.mid)
	var at: float = float(S.game.clash.mid) if st.has("run") and S.game.clash != null else mid   # where the point has run to; who won, what it costs and the throw stay with mid, the point as pushing closed
	S.game.clash = null
	if S.game.ko != null:
		return
	var beam: float = 260.0 * sigDamageMul()
	var slip: bool = st.letGo != ""
	var burst: bool = burstOn()   # on time, the point goes off and throws them (below)
	var under: Array = [WorldWater.floorAt(S, A.x), WorldWater.floorAt(S, D.x)] if burst else [0.0, 0.0]   # the ground under each before the blast digs: how low he is, for the way he's thrown
	var res: Dictionary = {"on": false}   # World's meeting point (docs/world/struggle-meet.md): the wave and the crater, once, for any ending, before what the ending does
	var ev: Dictionary = {}
	if WorldStruggleMeet.on():
		var how: String = "letgo" if slip else ("overwhelmed" if (mid >= 1.0 or mid <= 0.0) else ("detonate" if absf(mid - 0.5) <= float(bs.drawBand) else "time"))
		ev = _meetEvent(S, ex, st, how, at, String(args.variant))
		res = WorldStruggleMeet.meet(S, ev)
	if slip or mid >= 1.0 or mid <= 0.0:
		var Wn = (D if st.letGo == "A" else A) if slip else (A if mid >= 1.0 else D)
		var Ls = A if Wn == D else D
		var dxs: float = SimWrap.sdx(Wn.x, Ls.x)
		var dyy: float = (Ls.y + 36.0) - (Wn.y + 38.0)
		var L: float = SimDamage.jor(SimDetMath.hypot(dxs, dyy), 1.0)
		var ux: float = dxs / L
		var uy: float = dyy / L
		var len: float = SimMathx.jmin(4200.0 * SimConst.WS, L + float(Wn.ld.beamOvershoot[_tierIx(Wn)]) * SimConst.WS)
		var wide: float = 0.0   # the winner's own beam in the struggle: how wide it hits, and is drawn
		for o in S.beams:
			if o.A == Wn and o.clashing:
				wide = o.hw
		if bool(res.on) and not slip:
			# overwhelmed: the winner's beam goes on from his hand through the loser, as without World's point, with its front already at the point: the stretch up to it had its
			# carve, which is not made again. (Aimed anew from the point it went straight down: the point is on him by now, two units over the spot aimed at.)
			fireBeam(S, Wn, Wn.x, Wn.y + 38.0, ux, uy, len, String(args.variant))
			var rest = S.beams[S.beams.size() - 1]
			rest.p = SimMathx.jmin(1.0, L / len)
			rest.t = 0.22 * rest.p   # beamStep's own time for a front this far out
			rest.life += rest.t      # and it lasts as long as one fired whole
		else:
			fireBeam(S, Wn, Wn.x, Wn.y + 38.0, ux, uy, len, String(args.variant))
		if burst and not slip:   # pushed all the way: it goes on as wide as it was, and closes as the blast's cloud is gone
			var on_him = S.beams[S.beams.size() - 1]
			on_him.hw = wide     # it has no speed of its own (sv 0), so this is its look alone
			on_him.life = float(bs.burst.through.life)
			if int(bs.burst.through.get("ticks", 0)) > 0:   # it starts as old as leaves it these ticks, however far he was: it closes at its own pace and ends on the same tick
				var lit: float = (float(int(bs.burst.through.ticks)) + 0.5) * SimConst.DT
				on_him.t = SimMathx.jmax(on_him.t, on_him.life - lit)   # never younger than its front, which would run back
				on_him.life = on_him.t + lit
		if slip:
			SimFx.afterimage(S, Ls)
			SimDamage.hit(S, ex, Wn, Ls, beam * float(bs.timeLoss.share), {"ignoreStance": true, "stop": 0.12, "shake": 12.0, "big": true})
			_cue(S, Wn, Ls, "beam_end", "time", mid, "letgo")
			_clashEnd(S, A, D, Wn, Ls, "break", "letgo", mid, st, res)
			SimEvents.feed(S, Ls.name + " LETS GO", "he slips aside and the beam carries on past him")
			if S.game.ko == null:
				DirExchange.decisive(S, ex, Wn, Ls, "beam_clash")
		else:
			var ov: Dictionary = bs.overwhelm
			Ls.state = "locked"
			SimDamage.hit(S, ex, Wn, Ls, beam * (float(ov.winnerBeam) + float(ov.ownBeam)), {"ignoreStance": true, "stop": float(bs.burst.run.freezeTicks) / DirData.TICKS_PER_SEC if burst else 0.16, "shake": 18.0, "big": true})
			_blast(S, Wn, Ls.x, Ls.y + 30.0, (70.0 + Wn.tier * 32.0) * SimConst.WS)
			_cue(S, Wn, Ls, "beam_end", "overwhelmed", mid, "burst" if burst else "")
			_clashEnd(S, A, D, Wn, Ls, "win", "overwhelmed", mid, st, res)
			SimEvents.feed(S, Ls.name + " OVERWHELMED", "the meeting point reached him")
			if S.game.ko == null:
				var aim: float = Wn.input.my * float(ov.stickUy) if Wn.ai == null else 0.0   # up or down aims the overwhelm
				DirLaunch.doLaunch(S, Wn, Ls, {"ux": ux, "uy": uy * 0.6 + 0.12 + aim}, SimPower.sendForce(S, Wn, 2600.0, "beam.struggleWon"), true)
				DirExchange.decisive(S, ex, Wn, Ls, "beam_clash")
	elif absf(mid - 0.5) <= float(bs.drawBand):
		var hi = A if A.tier >= D.tier else D
		if not bool(res.on):   # with World's meeting point the wave and the crater above are this blast
			_pointBlast(S, A, D, at)
		elif burst:
			_pointBlast(S, A, D, at, false)
		var share: float = float(bs.detonate.otherBeam)
		var stop: float = _runStop(st, 0.16)
		SimDamage.hit(S, ex, D, A, beam * share, {"ignoreStance": true, "stop": stop, "shake": 18.0, "big": true})
		if S.game.ko == null:
			SimDamage.hit(S, ex, A, D, beam * share, {"ignoreStance": true, "stop": stop, "shake": 18.0, "big": true})
		if S.game.ko == null:
			if burst:
				_fling(S, D, A, 0.0, float(under[0]))
				_fling(S, A, D, 0.0, float(under[1]))
			else:
				DirLaunch.knockBack(S, D, A)
				DirLaunch.knockBack(S, A, D)
		ex.loser = -1
		_cue(S, null, null, "beam_end", "detonate", mid, "burst" if burst else "").x = at
		_clashEnd(S, A, D, null, null, "draw", "detonate", at, st, res)
		SimEvents.feed(S, "THE BEAMS DETONATE", "the struggle ran out in the middle")
	else:
		var Wn2 = A if mid > 0.5 else D
		var Ls2 = D if mid > 0.5 else A
		if burst:
			_pointBlast(S, A, D, at, not bool(res.on))
		SimDamage.hit(S, ex, Wn2, Ls2, beam * float(bs.timeLoss.share), {"ignoreStance": true, "stop": _runStop(st, 0.12), "shake": 12.0, "big": true})
		_cue(S, Wn2, Ls2, "beam_end", "time", mid, "burst" if burst else "").x = at   # x where it goes off, amount the point as pushing closed (VFX sizes the blast by it)
		_clashEnd(S, A, D, Wn2, Ls2, "win", "time", at, st, res)
		SimEvents.feed(S, Ls2.name + " GIVES WAY", "the struggle ran out on his side")
		var lead: float = SimDetMath.pow(clampf((absf(mid - 0.5) - float(bs.drawBand)) / maxf(0.001, 0.5 - float(bs.drawBand)), 0.0, 1.0), float(bs.burst.curve)) if burst else 0.0
		if S.game.ko == null:
			if burst:
				_fling(S, Wn2, Ls2, lead, float(under[0 if Ls2 == A else 1]))
			DirExchange.decisive(S, ex, Wn2, Ls2, "beam_clash")
		if burst and S.game.ko == null and not DirExchange.finisherPlanned(ex):
			_slideBack(S, Wn2, Ls2, lead, float(under[0 if Wn2 == A else 1]))
	if burst and not slip and mid > 0.0 and mid < 1.0 and S.game.ko == null:
		st["burst"] = true   # no pause after it (DirBeamPlay.onEnd)
		return   # the burst is the end: with nothing left to play the exchange closes on this tick, and the winner can act at once
	DirExchange.schedule(ex, ex.t + 1.0, "nop")


## ---- the burst (beamStruggle.burst; Combat, docs/combat/pending/struggle-end; the EP, 2026-12-27). A struggle that ends on time goes off where
## the point stands, ahead or even, and throws each away from it along the beams' line: the nearer he is to it, the further. The loser is
## launched, from a tie's share of an overwhelm's force up to `near` with the point almost on him. The winner stays on his feet: he slides
## back, less the further ahead he was, faces the loser and can act on that tick. Even, both are launched, with the tie's share. Who wins and
## what it costs are as they were. An overwhelm and a let-go are untouched. It reads only where the point is, so it holds however the
## struggle comes to be fought. Off: a match is as it was, bit for bit.

static var burstForce: int = -1   # tools only: 1 on, 0 off, -1 the data's burst.enabled


static func burstOn() -> bool:
	var b = _bs().get("burst", null)
	return b is Dictionary and (bool(b.get("enabled", false)) if burstForce < 0 else burstForce == 1)


## The run (burst.run; Combat, with the EP's and the Stand-in's yes, 2026-12-28): when the last window closes, who won is settled, and the point runs for
## `ticks` ticks before it goes off. Ahead, it breaks through to shortBh body heights from the loser (ease above 1: it gathers speed), and the blast,
## the crater and the ending's cues are there. Even, it stands and swells (VFX). Only the point the pictures read (S.game.clash.mid) runs: st.mid
## keeps the point as pushing closed. 0 ticks: it goes off where it stands, on the tick after the window, as without the run.
static func _runTicks() -> int:
	return int((_bs().burst as Dictionary).get("run", {}).get("ticks", 0)) if burstOn() else 0


## One tick of it. The first tells it (the cue beam_close: actor and target the winner and the loser, none when even; text win or even; n the tick it goes off).
static func _runTick(S: SimState, ex, rb, st: Dictionary) -> void:
	var ru: Dictionary = _bs().burst.run
	var n: int = int(ru.ticks)
	var k: int = int(st.run) + 1
	st.run = k
	var mid: float = float(st.mid)
	var even: bool = absf(mid - 0.5) <= float(_bs().drawBand)
	if k == 1:
		var W = null if even else (ex.A if mid > 0.5 else ex.D)
		var e = _cue(S, W, null if even else (ex.D if W == ex.A else ex.A), "beam_close", "even" if even else "win", mid, "burst")
		e.n = S.tick + n
	if not even:
		var L: float = SimMathx.jmax(1.0, SimDetMath.hypot(SimWrap.sdx(ex.A.x, ex.D.x), ex.D.y - ex.A.y))
		var lead: float = SimMathx.jmax(absf(mid - 0.5), 0.5 - float(ru.shortBh) * DirInterrupt.BH / L)   # close in, it is already nearer than that: it stays
		var u: float = SimDetMath.pow(minf(1.0, float(k) / float(n)), float(ru.ease))
		S.game.clash.mid = SimMathx.jlerp(mid, 0.5 + (lead if mid > 0.5 else -lead), u)
		if st.has("ys"):
			st.ys = []   # World's meeting point digs where it goes off, at the height it has there
	if k >= n:
		rb.t = ex.t   # it goes off on the next tick


## The blow's freeze in seconds: freezeTicks after a run (the run has done the waiting; Game Design, energy-overhaul.md E102: 4, 6 at most), else as it was.
static func _runStop(st: Dictionary, was: float) -> float:
	return float(_bs().burst.run.freezeTicks) / DirData.TICKS_PER_SEC if st.has("run") else was


## The blast at the meeting point: the stronger fighter's, as a detonation's always was. digs false: World's meeting point has already done the
## damage (struggleMeet), so this is only the blast's look in the air, WorldStructures.explode's own, and there is one blast, never two.
static func _pointBlast(S: SimState, A, D, mid: float, digs: bool = true) -> void:
	var hi = A if A.tier >= D.tier else D
	var x: float = SimWrap.wrap(A.x + SimWrap.sdx(A.x, D.x) * mid)
	var y: float = A.y + 38.0 + (D.y - A.y) * mid - 8.0
	var r: float = (70.0 + hi.tier * 32.0) * SimConst.WS
	if digs:
		_blast(S, hi, x, y, r, false)
		return
	SimFx.spark(S, x, y, 26, "#fff1b5", 900.0)
	SimFx.ring(S, x, y, r * 2.6, "#ffe2a0", 0.5, 20.0)
	SimFx.ring(S, x, y, r * 1.5, "#ff8a3d", 0.7, 10.0)
	SimFx.fire(S, x, y, 10)
	SimFx.debris(S, x, y, 10, "#6d6a66", 700.0)
	SimFx.shake(S, 16.0, x)


## f's way off the point: along the beams' line, away from his rival o, turned toward level. up and down are the most it may climb or fall for a
## unit of travel, and under lowBh from the ground it climbs at least lowUp, so nobody is driven into the ground under him: `under`, the ground
## there before the blast dug, for the hole it makes is no height of his. One above the
## other, the two part left and right: whoever has the lower slot goes the way he has his back to.
static func _offPoint(S: SimState, f, o, under: float) -> Array:
	var g: Dictionary = _bs().burst.way
	var dx: float = SimWrap.sdx(o.x, f.x)
	var dy: float = f.y - o.y
	var s: float = SimMathx.jsign(dx)
	if s == 0.0:
		var first = f if S.fighters.find(f) < S.fighters.find(o) else o
		s = -first.face if first == f else first.face
	var uy: float = clampf(dy / SimDamage.jor(SimDetMath.hypot(dx, dy), 1.0), -float(g.down), float(g.up))
	if f.y - under < float(g.lowBh) * DirInterrupt.BH:
		uy = maxf(uy, float(g.lowUp))
	return [s * sqrt(1.0 - uy * uy), uy]


static func _fling(S: SimState, by, f, lead: float, under: float) -> void:
	var th: Dictionary = _bs().burst["throw"]
	var w: Array = _offPoint(S, f, by, under)
	DirLaunch.doLaunch(S, by, f, {"ux": w[0], "uy": w[1]}, SimPower.sendForce(S, by, 2600.0, "beam.struggleWon") * SimMathx.jlerp(float(th.tie), float(th.near), lead), false)   # not a set piece: he brakes and is chased as from any launch


static func _slideBack(S: SimState, W, L, lead: float, under: float) -> void:
	var sl: Dictionary = _bs().burst.slide
	var w: Array = _offPoint(S, W, L, under)
	SimWell.sent(W)   # no draw until his own next input
	W.vx = SimMathx.jsign(w[0]) * SimMathx.jlerp(float(sl.tie), float(sl.near), lead)
	W.vy = 0.0
	W.face = -SimMathx.jsign(w[0])


## Beat "clashResolve": the clash winner's beam overpowers the loser.
static func opClashResolve(S: SimState, ex, args) -> void:
	if args.has("bs"):
		_resolveStruggle(S, ex, args)
		return
	var A = ex.A
	var D = ex.D
	var variant: String = args.variant
	var Wn = A if args.aw else D
	var Ls = D if args.aw else A
	S.game.clash = null
	if S.game.ko != null:
		return
	var dxs: float = SimWrap.sdx(Wn.x, Ls.x)
	var dyy: float = (Ls.y + 36.0) - (Wn.y + 38.0)
	var L: float = SimDamage.jor(SimDetMath.hypot(dxs, dyy), 1.0)
	var ux: float = dxs / L
	var uy: float = dyy / L
	var len: float = SimMathx.jmin(4200.0 * SimConst.WS, L + float(Wn.ld.beamOvershoot[_tierIx(Wn)]) * SimConst.WS)
	fireBeam(S, Wn, Wn.x, Wn.y + 38.0, ux, uy, len, variant)
	Ls.state = "locked"
	SimDamage.hit(S, ex, Wn, Ls, 260.0 * sigDamageMul(), {"ignoreStance": true, "stop": 0.16, "shake": 18.0, "big": true})
	_blast(S, Wn, Ls.x, Ls.y + 30.0, (70.0 + Wn.tier * 32.0) * SimConst.WS)
	if S.game.ko == null:
		DirLaunch.doLaunch(S, Wn, Ls, {"ux": ux, "uy": uy * 0.6 + 0.12}, SimPower.sendForce(S, Wn, 2600.0, "beam.struggleWon"), true)
		DirExchange.decisive(S, ex, Wn, Ls, "beam_clash")


## Past its cap a beam leaves each further building standing at this share of its hp, scorched, so the path still reads.
const BEAM_KEEP: float = 0.25


static func _tierIx(f) -> int:
	return clampi(int(f.tier) - 1, 0, 3)


## A blast that belongs to A's beam (its impact, or a clash's end): the beam's structure factor and what is left of its
## cap apply, and the buildings it levels count against the beam. With no live beam of A, the gate is taken from A's tier.
static func _blast(S: SimState, A, x: float, y: float, r: float, hits: bool = true) -> void:
	var bm = null
	for b in S.beams:
		if b.A == A:
			bm = b
	# beam_reach (stages.json): a blast that hits him has its circle where it lands; the struggle's meeting blast has none of its own
	WorldStructures.beamReachOn(S, A, bm.ox if bm != null else A.x, x if hits else (bm.touchX if bm != null else -1.0), (float(A.z) if S.depthOn else 0.0) if hits else (bm.touchZ if bm != null else 0.0))
	if bm == null:
		WorldStructures.explode(S, x, y, r, A, float(A.ld.beamStructure[_tierIx(A)]), maxi(1, int(SimMathx.jround(float(A.ld.beamLevelCapShare[_tierIx(A)]) * WorldStructures.ringCount(S)))), BEAM_KEEP, WorldStructures.beamZ(null, x, y))
		WorldStructures.beamReachOff()
		return
	bm.levelled += WorldStructures.explode(S, x, y, r, A, bm.sf, maxi(0, bm.cap - bm.levelled), BEAM_KEEP, WorldStructures.beamZ(bm, x, y))
	WorldStructures.beamReachOff()


static func fireBeam(S: SimState, A, ox: float, oy: float, ux: float, uy: float, len: float, variant: String) -> void:
	var b := SimState.Beam.new()
	b.A = A; b.ox = ox; b.oy = oy; b.ux = ux; b.uy = uy; b.len = len
	b.p = 0.0; b.t = 0.0; b.life = 0.95; b.w = 24.0 + A.tier * 9.0; b.variant = variant; b.col = A.aura
	b.pw = WorldCrater.beamPower(A)
	# The tier gate (balance-targets.md §15), fixed at fire time from the firer's ladder: how hard the beam bites
	# structures, and how many buildings it may level (a share of all of them, at least one). The bite is times the
	# variant's structMul (data/combat/sigvariants.json), for the whole beam.
	b.sf = float(A.ld.beamStructure[_tierIx(A)]) * float(DirData.sigByName(variant).get("structMul", 1.0))
	b.cap = maxi(1, int(SimMathx.jround(float(A.ld.beamLevelCapShare[_tierIx(A)]) * WorldStructures.ringCount(S))))
	S.beams.append(b)
	if DirInterrupt.on():
		DirInterrupt.si(A, DirInterrupt.BEAM_TRAVEL, 0)   # a beam at its own speed, unless DirBeamPlay.fire says otherwise
	SimFx.shake(S, 14.0, ox)


static func sampleBeam(S: SimState, b, s: float) -> void:
	SimField.far()
	WorldStructures.beamReachOn(S, b.A, b.ox, b.touchX, b.touchZ)
	_sampleBeamRead(S, b, s)
	WorldStructures.beamReachOff()
	SimField.near()


static func _sampleBeamRead(S: SimState, b, s: float) -> void:
	_sampleRead(S, b, SimWrap.wrap(b.ox + b.ux * s), b.oy + b.uy * s, b.uy)


## The beam stream (brief 6, SimBeamSeg): a sample where its front went this tick, at (x, y), the front's slope uy. hurt false (stream-carve):
## a place the stream has carved already, under its front: the groove and the looks as every tick before, not the buildings and trees again.
static func sampleAt(S: SimState, b, x: float, y: float, uy: float, hurt: bool = true) -> void:
	SimField.far()
	WorldStructures.beamReachOn(S, b.A, b.ox, b.touchX, b.touchZ)
	_sampleRead(S, b, x, y, uy, hurt)
	WorldStructures.beamReachOff()
	SimField.near()


static func _sampleRead(S: SimState, b, x: float, y: float, uy: float, hurt: bool = true) -> void:
	var A = b.A
	var P: float = b.pw   # the beam-power scalar (world/crater.gd): tier and charge; it equals the tier mid-band
	var g: float = WorldTerrain.groundY(S, x)
	# The variant's row (data/combat/sigvariants.json): its groove factors, structure radius, trees and looks.
	var vr: Dictionary = DirData.sigByName(b.variant)
	var fx: Dictionary = vr.get("fx", {})
	var sc: Array = vr.get("scorch", [1.0, 1.0])
	var pm: Array = DirSigAfter.persMul(S, A, x)   # biomes W2: the personality term near people ([1, 1] off)
	if pm[0] != 1.0:
		sc = [sc[0], float(sc[1]) * pm[0]]
	if y < g + WorldCrater.beamReach(P):
		# Scorch: a groove carved to a target depth along the ground, not a crater per sample (sim quirk 7 is gone).
		WorldCrater.scorch(S, x, P, b.variant, A, NAN, sc)
		if not b.struck and uy <= -WorldCrater.BEAM_STRIKE_SLOPE:
			b.struck = true   # a steep beam digs one strike crater where it first meets the ground
			WorldCrater.dig(S, x, WorldCrater.beamStrikeEnergy(P), A, "beam", 0.0, 1.0, true)
		SimFx.dust(S, x, g + 8.0, 1, String(fx.get("dust", "#9b8f7e")))
		if fx.has("sparks"):
			SimFx.spark(S, x, g + 6.0, int(fx.sparks.n), String(fx.sparks.col), float(fx.sparks.speed))
	if hurt:
		b.levelled += WorldStructures.damageArea(S, x, y, (26.0 + P * 8.0) * SimConst.WS * float(vr.get("areaMul", 1.0)) * pm[0], (110.0 + P * 75.0) * b.sf * pm[1], A, false, 0.0, maxi(0, b.cap - b.levelled), BEAM_KEEP, 1.0, String(vr.get("trees", "area")), WorldStructures.beamZ(b, x, y))
	if y < WorldWater.seaTop(S, x) + 30.0:
		SimFx.beamSplash(S, x)   # the consumer rolls the prototype's 60% splash
	if fx.has("fire") and y < g + float(fx.fire.withinAbove) * SimConst.WS:
		SimFx.fire(S, x, g, 1)


## Tests only (beam_grid_check): a playing beam sampled at its front every tick, as before the grid.
static var gridOff: bool = false


## The trial beam's carve once its front has stopped, at the ground or its reach (beamPlays.space.carve.through): along its line to the old
## beam's length, the distance to him plus the tier's overshoot (ladder.json beam.overshoot, x WS; the 4,200 x WS cap), at the old beam's pace
## (its whole line in 0.22 s), from the tick the front stopped. The beam and its touch don't change; only the ground and what stands on it.
static func _carveOn(S: SimState, b, dt: float) -> void:
	var lo: float = _carveTo(S, b)
	if lo <= b.len:   # (no rival: -1)
		return
	var t0: float = ceil(b.len / b.sv) * dt   # the tick its front stopped
	var gg: float = SimBeamSeg.GRID   # 36 x WS, the beam's grid: the stream's carve on reads the same (Encounter's review of stream-carve)
	var sc: float = ceil((b.len + (lo - b.len) * clampf((b.t - dt - t0) / SimBeamSeg.PACE, 0.0, 1.0)) / gg) * gg
	var ce: float = b.len + (lo - b.len) * clampf((b.t - t0) / SimBeamSeg.PACE, 0.0, 1.0)
	while sc < ce:
		sampleBeam(S, b, sc)
		sc += gg


## The old beam's length for the trial's carve on: the distance from the beam's hands to the rival's chest plus the tier's overshoot
## (ladder.json beam.overshoot, x WS), at most 4,200 x WS; -1 with no rival.
static func _carveTo(S: SimState, b) -> float:
	var o = DirBrawl.rivalOf(S, b.A)
	if o == null:
		return -1.0
	return SimMathx.jmin(4200.0 * SimConst.WS, SimDetMath.hypot(SimWrap.sdx(b.ox, o.x), (o.y + 36.0) - b.oy) + float(b.A.ld.beamOvershoot[_tierIx(b.A)]) * SimConst.WS)


## The beam stream's carve on (stream-carve; Simulation's SimBeamSeg.carveOn): past the stop it carries on to the old beam's length, as
## _carveOn carves the trial beam's, at its pace from the first spent segment, along the newest spent segment's line only (Game Design's
## ruling (b)); a place the stream has carved isn't carved again.
static func _streamOn(S: SimState, b, dt: float) -> void:
	var lo: float = _carveTo(S, b)
	if lo < 0.0:
		return
	for q in SimBeamSeg.carveOn(S, b, lo, dt):
		sampleAt(S, b, float(q[0]), float(q[1]), float(q[2]))


## carryon-fx (Game Design section 6 item 6, 2026-12-01: the carry-on stays, but it must be seen). One cue, kind "carry_on", at each step of
## a trial beam's carry-on (beamPlays.space.carve.through: once its front has stopped, at the ground or its reach, its carve runs on along its
## line to the old beam's length at the old beam's pace, SimBeamSeg.PACE, 0.22 s), straight or a stream. text: "start" (the tick it begins),
## "handover" (a stream's newer spent segment takes it over along a line turned from the last: from, the emission index of the line it leaves;
## to, the one it takes), "end" (it
## reached its far end), "cut" (it stopped short; source says why). Its fields, outside the hash (a cue hashes actor, kind, text and source):
## actor, its owner; x, y, where its line starts (where the front stopped, or the newer line's stop); ux, uy, its direction; x1, y1, its far
## end, and k, that end's distance from x, y (a cut: where it got to); dur, the seconds it has left at its pace; w, the beam's hit half-width;
## n, its stage; source "beam" or "stream" ("life", "block" or "struggle" for a cut); tick, as every event. Scenery: nothing here changes
## what it carves, whom it touches, or its reach. A stop by SimCross (two against two) sends no cut.
static func _carryCue(S: SimState, b, phase: String, src: String, c: Array, r: float, left: float):
	SimFx.cue(S, b.A, "carry_on", phase, src)
	var e = S.out.fx[S.out.fx.size() - 1]
	var L: float = float(c[4]) * r
	e.x = SimWrap.wrap(float(c[0]))
	e.y = float(c[1])
	e.ux = float(c[2])
	e.uy = float(c[3])
	e.k = L
	e.x1 = SimWrap.wrap(float(c[0]) + float(c[2]) * L)
	e.y1 = float(c[1]) + float(c[3]) * L
	e.dur = left
	e.w = b.hw
	e.n = b.stage
	return e


## carryon-fx: b's carry-on as it stands: [start x (unwrapped), start y, ux, uy, its length, its progress a tick ago, its progress now], or []
## when it has none: no rival, the rival nearer than where the front stopped, a straight beam whose front hasn't stopped, a stream with no
## spent segment. Progress is the share of its length its pace has carved, by the time since its front stopped (a stream's first spend).
static func _carryAt(S: SimState, b, dt: float) -> Array:
	var lo: float = _carveTo(S, b)
	if b.segOn:
		if b.segThru.size() < SimBeamSeg.THRU or lo <= b.segThru[3]:
			return []
		var d: float = b.segThru[3]
		var t0: float = b.segThru[4]
		return [b.ox + b.segThru[1] * d, b.oy + b.segThru[2] * d, b.segThru[1], b.segThru[2], lo - d,
			clampf((b.t - dt - t0) / SimBeamSeg.PACE, 0.0, 1.0), clampf((b.t - t0) / SimBeamSeg.PACE, 0.0, 1.0)]
	if b.p < 1.0 or lo <= b.len:
		return []
	var ts: float = ceil(b.len / b.sv) * dt   # the tick its front stopped, as _carveOn reads it
	return [b.ox + b.ux * b.len, b.oy + b.uy * b.len, b.ux, b.uy, lo - b.len,
		clampf((b.t - dt - ts) / SimBeamSeg.PACE, 0.0, 1.0), clampf((b.t - ts) / SimBeamSeg.PACE, 0.0, 1.0)]


## carryon-fx: this tick's cues for b's carry-on, once it has carved (beamStep): its start; a stream's hand-over while it still runs, when the
## newer spent segment's line turns from the one before (th0: Beam.segThru before this tick's step; a held stream's segments spend along one
## line, a stop a few units on along it changing nothing that's seen, and it reads as the straight beam's); its end.
static func _carryCues(S: SimState, b, dt: float, th0: PackedFloat64Array) -> void:
	var c: Array = _carryAt(S, b, dt)
	if c.is_empty():
		return
	var src: String = "stream" if b.segOn else "beam"
	var pp: float = float(c[5])
	var pn: float = float(c[6])
	if pp <= 0.0 and pn > 0.0:
		_carryCue(S, b, "start", src, c, 1.0, SimBeamSeg.PACE)
	elif b.segOn and th0.size() >= SimBeamSeg.THRU and pn < 1.0 and (absf(b.segThru[1] - th0[1]) > 1e-6 or absf(b.segThru[2] - th0[2]) > 1e-6):
		var e = _carryCue(S, b, "handover", src, c, 1.0, SimBeamSeg.PACE * (1.0 - pn))
		e.from = th0[0]
		e.to = b.segThru[0]
	if pp < 1.0 and pn >= 1.0:
		_carryCue(S, b, "end", src, c, 1.0, 0.0)


## carryon-fx: b's carry-on stops short, why ("life", "block", "struggle"): a cut where it got to, if it was running (called before the stop).
static func carryCut(S: SimState, b, why: String) -> void:
	if b.sv <= 0.0 or b.stopAt >= 0.0 or not bool(DirBeamSpace.carveCfg().get("through", false)):
		return
	var c: Array = _carryAt(S, b, SimConst.DT)
	if c.is_empty():
		return
	var pn: float = float(c[6])
	if pn > 0.0 and pn < 1.0:
		_carryCue(S, b, "cut", why, c, pn, 0.0)


## beam_reach: where this beam first touched an enemy (the nearest along its line of those it has hit), kept for the circle round it.
static func _noteTouch(S: SimState, b) -> void:
	if b.touchX >= 0.0 or b.touched == 0 or not WorldStructures.beamReachLive():
		return
	var best: float = INF
	for f in S.fighters:
		if f == b.A or (b.touched & SimCross.bit(f)) == 0:
			continue
		var dx: float = SimWrap.sdx(b.ox, f.x)
		var dy: float = (f.y + DirBeamSpace.CHEST) - b.oy
		var off: float = SimBeamSeg.dist(b, dx, dy) if b.segOn else absf(dx * b.uy - dy * b.ux)
		var along: float = dx * b.ux + dy * b.uy
		if off <= b.hw + float(DirBeamSpace.cfg().bodyR) and along < best:
			best = along
			b.touchX = SimWrap.wrap(f.x)
			b.touchZ = float(f.z) if S.depthOn else 0.0


static func beamStep(S: SimState, dt: float) -> void:
	for i in range(S.beams.size() - 1, -1, -1):
		var b = S.beams[i]
		b.t += dt
		var np: float = SimMathx.jmin(1.0, b.t / 0.22)
		var tv: int = DirBeamPlay.travel(S, b)
		if tv > 0:
			np = DirBeamPlay.front(b, tv)   # the beam plays: it reaches the defender at a set tick, at any distance
		var path: Array = []
		var thru0: bool = b.segThru.size() >= SimBeamSeg.THRU   # stream-aftermath: had a segment of the stream been spent before this step
		var th0: PackedFloat64Array = b.segThru.duplicate() if thru0 else PackedFloat64Array()   # carryon-fx: its carry-on's line before this step
		if b.sv > 0.0:
			tv = 0
			if b.segOn:
				var p0: float = b.p
				path = SimBeamSeg.step(S, b)   # brief 6: the stream turns, flies, spends and pours (Simulation's SimBeamSeg)
				np = b.p
				b.p = p0
				DirBeamSpace.touch(S, b, 0.0, 0.0)   # its touch, by the chain of segments
			else:
				np = SimMathx.jmin(1.0, b.p + b.sv / maxf(1.0, b.len))   # the beam in space (brief 2 trial): its front at its own speed
				DirBeamSpace.touch(S, b, b.p * b.len, np * b.len)   # its touch: the front, then every tick inside it
			_noteTouch(S, b)
		var s0: float = b.p * b.len
		var s1: float = np * b.len
		if b.stopAt >= 0.0:
			s1 = minf(s1, b.stopAt)   # 2v2: it stopped on an enemy of the other fight (SimCross.beams)
		var was: float = b.p
		b.p = np
		var s: float = s0
		if b.segOn:
			s = s1   # the stream carves where its segments went (below), not along a line
			for q in path:   # stream-carve: every segment's flight this tick, a place once a beam; the front's looks every tick (SimBeamSeg.step)
				sampleAt(S, b, float(q[0]), float(q[1]), float(q[2]), bool(q[3]))
		if tv > 0 and not gridOff:
			s = ceil(s0 / (36.0 * SimConst.WS)) * (36.0 * SimConst.WS)   # a beam that plays crawls (a few units a tick near him): sampled once at each point of a fixed grid, not at its front every tick, or the ground by his hand takes a dozen hits
		while s < s1:
			sampleBeam(S, b, s)
			s += 36.0 * SimConst.WS
		if b.sv > 0.0 and b.stopAt < 0.0 and bool(DirBeamSpace.carveCfg().get("through", false)):
			if b.segOn:
				_streamOn(S, b, dt)   # stream-carve: the carry-on, along the newest spent segment's line
			elif np >= 1.0:
				_carveOn(S, b, dt)
			_carryCues(S, b, dt, th0)   # carryon-fx: its start, a stream's hand-over, its end (the cues VFX draws it by)
		if b.segOn:
			if not thru0 and b.segThru.size() >= SimBeamSeg.THRU:
				DirSigAfter.carved(S, b, SimWrap.wrap(b.ox + b.segThru[1] * b.segThru[3]))   # stream-aftermath: its first spent segment (the ground or its reach) ends the groove, once a beam
		elif was < 1.0 and np >= 1.0:
			DirSigAfter.carved(S, b)   # biomes W2: the path is carved; its row's aftermath is laid on the groove
		if b.t > b.life:
			carryCut(S, b, "life")   # carryon-fx: its life ran out before its carry-on reached its end
			if tv > 0:
				DirInterrupt.si(b.A, DirInterrupt.BEAM_TRAVEL, 0)
			if b.sv > 0.0:
				DirBeamSpace.ended(S, b)   # the beam in space: its launch, DODGED or MISS
			S.beams.remove_at(i)
	DirSigAfter.craterShapes(S)   # biomes W2: crater_shape for the shaped craters dug this tick
