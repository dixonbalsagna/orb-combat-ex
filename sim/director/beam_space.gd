class_name DirBeamSpace
extends RefCounted
## Brief 2 of the combat overhaul, the beam you can read (docs/ep/proposals/combat-overhaul-directive.md section 1; the stand-in's
## beam-in-space-trial-design.html; Game Design's spike S1 rulings, docs/design/beam-physics.md). A TRIAL behind interrupts.json
## beamPlays.space.enabled (off on main, on in Orb's trial build). The stick beam is a thing in space, not an exchange: it leaves the
## hand on a fixed line (the stick's, snapped onto the rival within assistDeg), its front moves at its stage's speed, it spends itself
## past its reach and stops where it enters the ground. Touch is damage: its front's touch is touch.frontShare of the hit, with the
## hit's stop, and every tick after that the body is inside it is a share of touch.holdShare spread over the hold; whoever stands in all
## of it takes the whole hit and is launched along the beam's line as it ends. There is no tap window: LT's dash is how you get out,
## and "DODGED" is said only when no damage at all was taken. A body that can't act is passed through (a launched one takes one beam's
## touch a launch); a fresh guard press before the front is the powerful block's stop. Two fronts that meet, aimed within clash.meetDeg
## of each other, where the beams themselves meet, start the struggle where they met (DirBeam's, with the trial's struggle numbers).
## State: seven integers after grab-charge's on f.act.dirI (LT: a beam touched him in this launch; GP: his last fresh guard press, tick
## plus 1; PL: the tick his plant ends, plus 1; RL: his last real lock, live tick plus 1; AW: the computer's answer to a beam coming at
## it, the fire tick plus 1 times 4, plus 1 when it steps out, plus 2 when it fires back; AI: 1 while the computer's signature waits to
## start its hold, aiLater; FB: 1 when his last trial beam answered one of his rival's, power.fireBackMatches), and the beam's own fields (SimState.Beam: sv, hw, stage, touched, dealt, whole, holdT,
## hitAny, passed, clashing, off, reachS).

const CHEST: float = 36.0
const LT: int = 0
const GP: int = 1
const PL: int = 2
const RL: int = 3
const AW: int = 4
const AI: int = 5
const FB: int = 6   # his last trial beam answered one of his rival's (fired back): 1
const N: int = 7
static var _force: int = -1
static var meetMid: float = -1.0   # a clash in space: where the fronts met (0 at A's hands), read by DirBeam._startStruggle


static func setForce(v: int) -> void:
	_force = v


static func cfg() -> Dictionary:
	return DirBeamPlay.data().get("space", {})


## The beam trial's switch: the move's (the stick's, the front's, stationary), the aim's and the trial's own. Asked twice on every free step
## (SimDir.holdMove, planted), so it's read through _on's kept references: the same answer as onSlow, the chain it stands for, in fewer
## steps (Simulation's Pile-On tick profile, 2026-12-22: about 12% of the tick).
static func on() -> bool:
	return _on()


## The chain on() stands for, as it was: for the checks, which hold on() to it whatever they change.
static func onSlow() -> bool:
	return DirBeamMove.on() and DirBeamAim.on() and (bool(cfg().get("enabled", false)) if _force < 0 else _force == 1)


# on()'s kept references. Each is checked by identity on every call, so a replaced dictionary (a check's `data["space"] = {...}`, the grab
# charge's own copy of the data, a reload) is read again; the switches' values are read from them on every call, so a value changed in place
# (`cfg["stationary"] = false`, a check's sw["rightStick"] = true) is seen at once. What's kept between calls is only what's read from the
# templates (DirInterrupt.on and DirData.beamAtFire), which nothing writes after loading, keyed as DirData.perfectBlock is (the templates
# and their forced profile).
static var _kD = null
static var _kBp = null
static var _kFront = null
static var _kOm = null
static var _kAim = null
static var _kSpace = null
static var _kTim = null
static var _kSw = null
static var _kTpl = null
static var _kProf: String = ""
static var _kFixed: bool = false   # DirInterrupt.on() and DirData.beamAtFire(), for _kTpl and _kProf
static var _kOk: bool = false


static func _on() -> bool:
	var d: Dictionary = DirInterrupt.data()
	var bp = d.get("beamPlays")
	var front = bp.get("front") if bp is Dictionary else null
	var tim: Dictionary = SimInputData.timing
	if not (_kOk and is_same(d, _kD) and is_same(bp, _kBp) and is_same(front, _kFront) and is_same(tim, _kTim) and is_same(DirData._tpl, _kTpl) and DirData.templatesProfile == _kProf \
			and (not (front is Dictionary) or (is_same(front.get("ownMove"), _kOm) and is_same(front.get("aim"), _kAim))) and (not (bp is Dictionary) or is_same(bp.get("space"), _kSpace)) \
			and is_same(tim.get("switches"), _kSw)):
		_kD = d
		_kBp = bp
		_kFront = front
		_kOm = front.get("ownMove") if front is Dictionary else null
		_kAim = front.get("aim") if front is Dictionary else null
		_kSpace = bp.get("space") if bp is Dictionary else null
		_kTim = tim
		_kSw = tim.get("switches")
		_kTpl = DirData._tpl
		_kProf = DirData.templatesProfile
		_kFixed = DirInterrupt.on() and DirData.beamAtFire()
		_kTpl = DirData._tpl   # (read again: DirData loads its templates on the first ask)
		_kOk = true
	if not _kFixed or not (bp is Dictionary) or not bool(bp.get("enabled", false)):
		return false   # DirBeamPlay.on()
	if not _switch(front, DirBeamPlay._frontForce):
		return false   # DirBeamPlay.frontOn()
	if not (front is Dictionary) or not bool(front.get("stationary", false)):
		return false   # DirBeamPlay.stationary()
	if DirStick._force >= 0:
		if DirStick._force != 1:
			return false
	elif _kSw is Dictionary and (_kSw as Dictionary).has("rightStick"):
		if not bool(_kSw["rightStick"]):
			return false   # DirStick.on(): SimInputData.right_stick_on(), read where it lives
	elif not SimInputData.right_stick_on():
		return false   # (no such key in the data: its fallbacks)
	if not _switch(_kOm, DirBeamMove._force):
		return false   # DirBeamMove.on()
	if not _switch(_kAim, DirBeamAim._force):
		return false   # DirBeamAim.on()
	return _switch(_kSpace, _force)   # the trial's own


## A block's switch, as each of the chain's reads it: its force when set, else its data's "enabled" (none: off).
static func _switch(c, force: int) -> bool:
	if force >= 0:
		return force == 1
	return bool(c.get("enabled", false)) if c is Dictionary else false


static func speed(st: int) -> float:
	return float(cfg().frontSpeed.base) + float(cfg().frontSpeed.perStage) * float(st - 1)


static func half(st: int) -> float:
	return float(cfg().hitHalfWidth.base) + float(cfg().hitHalfWidth.perStage) * float(st - 1)


## The trial beam's carve (the EP's destruction read, 2026-11-30: with the trial on, Easy's falls went from 127 a match to 40, 82 of the 87 lost from
## the beam's own carve: the trial beam stops at the ground and reaches 4,200 to 10,200 whatever the tier, where the old beam's carve ran on
## its whole line, the distance to him plus its tier's overshoot x WS). through: once its front has stopped, at the ground or its reach, its
## carve runs on along its line to the old beam's length, at the old beam's pace (DirBeam.beamStep); the beam itself and its touch are as they
## were. variant: the biome under the rival picks its signature variant (sigvariants.json: its groove, its structure factor, its trees and its
## looks), as the old signature's did.
static func carveCfg() -> Dictionary:
	return cfg().get("carve", {})


## His trial beam answers one of his rival's (Game Design's ruling, 2026-11-30: power.fireBackMatches): a trial beam of his rival's was out
## when his hold began (DirStick's start tick against that beam's fire). Written at the fire (FB), read by the struggle (DirBeam._answerStage).
static func _firesBack(S: SimState, A, mine) -> bool:
	var at: int = DirStick._g(A, DirStick.ST_AT) - 1
	var o = DirBrawl.rivalOf(S, A)
	for x in S.beams:
		if x != mine and x.A == o and x.sv > 0.0 and x.t < x.life and at >= DirBrawl._now(S) - int(round(x.t * DirData.TICKS_PER_SEC)):
			return true
	return false


static func firedBack(f) -> bool:
	return _g(f, FB) == 1


static func reach(st: int) -> float:
	return float(cfg().length.base) + float(cfg().length.perStage) * float(st - 1)


static var _at_b: int = -1
static func _b() -> int:
	if _at_b < 0:
		_at_b = DirBrawl._hvB() + DirBrawl.HV_N + DirBrawl.SL_N + DirBrawl.GC_N
	return _at_b   # after grab-charge's four (the stand-in's B1: RT's window and the hold record follow DirBands')


static func _g(f, k: int) -> int:
	var i: int = _b() + k
	return f.act.dirI[i] if i < f.act.dirI.size() else 0


static func _s(f, k: int, v: int) -> void:
	DirPlane._size(f)
	if f.act.dirI.size() < _b() + N:
		f.act.dirI.resize(_b() + N)
	f.act.dirI[_b() + k] = v


## Each live tick (DirExchange._update): a launch's beam touch clears once he's no longer launched; a fresh guard press is noted; and
## two fronts that have met start the struggle.
static func tick(S: SimState) -> void:
	if not on():
		return
	var now: int = DirBrawl._now(S)
	for f in S.fighters:
		if f.state != "launched" and _g(f, LT) != 0:
			_s(f, LT, 0)
		if _locked(S, f):
			_s(f, RL, now + 1)
		if f.input != null and f.input.guardPress:
			_s(f, GP, S.tick + 1)
	_clashCheck(S)


## The shooter is planted from the release for the tell and the stage's lit time.
static func plant(S: SimState, f, st: int) -> void:
	var lit: float = maxf(0.0, DirBeamMove.lasts(f))
	_s(f, PL, S.tick + int(DirBeamPlay.frontCfg().releaseTell) + int(ceil(lit * DirData.TICKS_PER_SEC)) + 1)


static func planted(S: SimState, f) -> bool:
	return on() and S.tick < _g(f, PL) - 1


## The computer's stick: the nearest of the 32 directions to its rival's chest (0 is right, counter-clockwise, 11.25 degrees apart).
static func sectorTo(S: SimState, f, o) -> int:
	var dx: float = SimWrap.sdx(f.x, o.x)
	var dy: float = (o.y + CHEST) - (f.y + 38.0)
	var best: int = 0
	var bd: float = -2.0
	for k in range(32):
		var r: float = float(k) * 11.25 * SimMathx.PI / 180.0
		var d: float = SimDetMath.cos(r) * dx + SimDetMath.sin(r) * dy
		if d > bd:
			bd = d
			best = k
	return best


## The line: where the stick was thrown, snapped onto the rival's chest within assistDeg; with nothing thrown, at him.
static func _line(S: SimState, A, D, ox: float, oy: float) -> Array:
	var tx: float = SimWrap.sdx(ox, D.x)
	var ty: float = (D.y + CHEST) - oy
	var L: float = maxf(SimDetMath.hypot(tx, ty), 1.0)
	var a: int = DirBeamAim._g(A, DirBeamAim.B_THROW) & 63
	DirBeamAim._s(A, DirBeamAim.B_THROW, 0)
	if a == 0:
		return [tx / L, ty / L]
	var r: float = float(a - 1) * 11.25 * SimMathx.PI / 180.0
	var ux: float = SimDetMath.cos(r)
	var uy: float = SimDetMath.sin(r)
	if (ux * tx + uy * ty) / L >= SimDetMath.cos(float(cfg().assistDeg) * SimMathx.PI / 180.0):
		return [tx / L, ty / L]
	return [ux, uy]


## The ground stops a beam where it enters (Game Design: it doesn't run on underground): the first point of its line under the ground.
static func _groundStop(S: SimState, ox: float, oy: float, ux: float, uy: float, len: float) -> float:
	var s: float = 36.0
	while s < len:
		if oy + uy * s < WorldTerrain.groundY(S, SimWrap.wrap(ox + ux * s)):
			return s
		s += 36.0
	return len


## The whole of a beam's hit on f, as today's HIT (a guard's as today's GUARD).
static func _total(A, guard: bool) -> float:
	return DirBeamMove.hitDamage(A, (200.0 if guard else 230.0) * DirBeam.sigDamageMul())


## carve.structMul: how much harder the trial beam bites structures than the old beam's tier number (times its variant's own). One value a tier,
## 1 to 4, read at the firer's tier when it fires, as the beam's other tier numbers are. Game Design's ruling (c) (wave1-balance-read.md
## section 6 item 6): a trial beam bites like the old beam at the same tier, so its carve a beam is the old beam's; a single number is one
## for every tier.
static func structMul(A) -> float:
	var m = carveCfg().get("structMul", 1.0)
	if m is Array:
		return float(m[DirBeam._tierIx(A)])
	return float(m)


static func fire(S: SimState, A, st: int) -> void:
	var D = DirBrawl.rivalOf(S, A)
	var ox: float = A.x
	var oy: float = A.y + 38.0
	var d: Array = _line(S, A, D, ox, oy)
	var full: float = reach(st)
	var stop: float = _groundStop(S, ox, oy, float(d[0]), float(d[1]), full)
	DirBeam.fireBeam(S, A, ox, oy, float(d[0]), float(d[1]), stop, String(DirData.sigRow(DirData.sigKeyAt(D.x)).name) if bool(carveCfg().get("variant", false)) else "")   # (carve.variant: the biome under him picks it, as the old signature's)
	var b = S.beams[S.beams.size() - 1]
	b.sf *= structMul(A)   # carve.structMul: the trial beam bites structures this much harder, times its variant's own (Game Design, 2026-11-30), one value a tier
	_s(A, FB, 1 if _firesBack(S, A, b) else 0)   # power.fireBackMatches: this beam answers one of his rival's
	b.sv = speed(st) * SimConst.DT
	b.hw = half(st)
	b.stage = st
	b.reachS = full
	b.holdT = maxi(1, int(ceil(maxf(0.0, DirBeamMove.lasts(A)) * DirData.TICKS_PER_SEC)))
	b.life = stop / b.sv * SimConst.DT + maxf(0.0, DirBeamMove.lasts(A))
	SimFx.cue(S, A, "beam_fire", "space", str(st))
	var s: float = SimCross._along(b, 1.0, D.x, D.y + CHEST, D.z, b.hw + float(cfg().bodyR))
	if s >= 0.0 and s <= stop:
		SimFx.cue(S, D, "beam_coming", str(int(ceil(s / b.sv))), "space")   # ticks until the front reaches him (beam_warn stays the two-against-two warning's)
		if D.ai != null:
			var lv: String = DirAI.level if DirAI.level != "" else String(DirAI.skill().get("level", "medium"))   # the run's level, as beam.gd reads it
			var fb: Dictionary = cfg().get("aiFireBack", {})
			var back: bool = SimRng.keyed(int(S.game.seed), "beam.space.fireBack", S.tick * 8 + S.fighters.find(D)) < float(fb.get(lv, 0.0)) and D.ki >= float((DirBeamMove.cfg().get("price", [0.0]) as Array)[0])
			var goes: bool = not back and SimRng.keyed(int(S.game.seed), "beam.space.stepOut", S.tick * 8 + S.fighters.find(D)) < float(DirAI.lv().get("dashOut", 0.0))
			_s(D, AW, (S.tick + 1) * 4 + (1 if goes else 0) + (2 if back else 0))   # N1: it fires back first by its draw; the step out is for the rest
	if S.beamSegOn:
		SimBeamSeg.start(S, b, float(d[0]), float(d[1]), st >= (DirBeamMove.cfg().stageTicks as Array).size())   # brief 6: the beam as a stream of segments (Simulation's SimBeamSeg)


## The computer's signature under the trial (Game Design, beam-physics.md, 2026-11-28): it never falls back on the old travelling beam.
## Where its signature can't start its hold (DirBeamMove.aiStart: locked in a brawl, stunned, past its stage's reach), the caller asks
## here: with the trial on the signature is marked and its choice goes on (in a brawl, a blow), and aiWaits starts the hold as soon as
## it can, as a player has to. True when marked; false with the trial off, where the old press goes as before.
static func aiLater(S: SimState, f) -> bool:
	if not on() and not DirBeamMove.stickOnly():
		return false   # (stickOnly: never the face press either, trial or not)
	if _g(f, AI) == 0:
		_s(f, AI, 1)
		SimEvents.feed(S, f.name + " HOLDS ITS BEAM", "it can't start its beam's hold now: it fights on and starts it once it can")
	return true


## Each tick of the computer's input, after its hold (DirAI.aiInput): a signature that waits (aiLater) starts its hold once it can,
## out of a brawl. True when the hold starts this tick.
static func aiWaits(S: SimState, f, i) -> bool:
	if (not on() and not DirBeamMove.stickOnly()) or _g(f, AI) == 0 or DirBrawl.inBrawl(S, f):
		return false
	return DirBeamMove.aiStart(S, f, i)   # (its hold starting clears the mark: aiStarted)


## A hold the computer starts (its signature's, or a fire-back's) spends a signature that was waiting.
static func aiStarted(f) -> void:
	if _g(f, AI) != 0:
		_s(f, AI, 0)


## Each tick a beam in space moves its front from s0 to s1 (DirBeam.beamStep). The front's touch, then every tick inside the lit column.
static func touch(S: SimState, b, s0: float, s1: float) -> void:
	if S.hordeOn and DirHorde.beamsOn():
		DirHorde.beamTouch(S, b, s0, s1)   # Pile-On (section 5): the column touches every pack body on its line, never a player
		return
	if b.clashing:
		return
	var f = DirBrawl.rivalOf(S, b.A)
	var bt: int = SimCross.bit(f)
	var dx: float = SimWrap.sdx(b.ox, f.x)
	var dy: float = (f.y + CHEST) - b.oy
	var s: float = dx * b.ux + dy * b.uy
	var off: float = absf(dx * b.uy - dy * b.ux)
	var lit: float = s1 if b.stopAt < 0.0 else minf(s1, b.stopAt)
	var inside: bool = s > 0.0 and s <= lit and off <= b.hw + float(cfg().bodyR)
	var reached: bool = s > s0 and s <= s1
	if b.segOn:   # brief 6: the body against the chain of segments (SimBeamSeg)
		off = SimBeamSeg.dist(b, dx, dy)
		inside = off <= b.hw + float(cfg().bodyR)
		reached = SimBeamSeg.reached(b, dx, dy)
	if (b.touched & bt) == 0:
		if not reached:
			return   # the front hasn't reached him yet (or he is behind the shooter)
		b.touched |= bt
		b.off = off
		if not inside:
			return   # off its line as the front went by
		if not _canAct(S, f):
			if f.state == "launched" and _g(f, LT) == 0:
				_s(f, LT, 1)   # a launched body takes one beam touch per launch (Game Design, S1 ruling 2)
			else:
				SimFx.beamOutcome(S, b.A, f, "PASS")
				b.passed = true
				return
		var gp: int = _g(f, GP)
		if gp > 0 and S.tick - (gp - 1) <= int(cfg().perfectTicks):
			DirInterrupt.deflect(S, f)
			SimFx.beamOutcome(S, b.A, f, "DEFLECT")
			DirBeam.carryCut(S, b, "block")   # carryon-fx: the powerful block stops its carry-on with it
			b.stopAt = s
			b.hitAny = true
			return   # the powerful block: the beam stops at him
		var guard: bool = f.stance == 1.0
		var dmg: float = _total(b.A, guard) * float(cfg().touch.frontShare)
		var cur = DirBrawl.exOf(S)
		if cur != null and DirBrawl.isBrawl(cur) and (cur.A == f or cur.D == f):
			DirBrawl.end(S, cur, "beam")
		var stun0: int = f.stunTicks
		var got: float = SimDamage.hit(S, null, b.A, f, dmg, {"kind": "beam", "ignoreStance": not guard, "stop": 0.14, "shake": 16.0, "big": true})
		if bool(cfg().get("clash", {}).get("litMeets", false)) and DirStick._g(f, DirStick.ST_ON) == 3 and f.beamCharge != null:
			f.stunTicks = stun0   # N1: a beam he is charging isn't taken by the touch, so he can fire into the lit beam (its damage stands)
		b.whole = _total(b.A, false) * (got / dmg / (_guardMul(f) if guard else 1.0) if dmg > 0.0 else 1.0)   # the unguarded whole as the blow's own scaling makes it (today's HIT for this pair); a tick's guard is read on its tick
		if DirBrawl.inPlace(f):
			DirBrawl._ipLost(S, f, 2, "beam")   # grabCharge C5: a beam's touch ends a charge
			SimEvents.feed(S, f.name + "'S CHARGE IS LOST", "a beam's touch")
		b.dealt += got
		b.hitAny = true
		SimFx.cue(S, f, "beam_touch", "guard" if guard else "hit", str(b.stage))
		return
	if not inside or not _canAct(S, f):
		return   # (M1: a front that passed him skips only its own share; from the tick he can act, every tick inside counts)
	if b.whole <= 0.0:
		b.whole = _total(b.A, false) * _scale(S, b.A)   # passed by the front: the whole as the attacker's own scaling makes it
	var g2: bool = f.stance == 1.0
	var tot: float = _whole(b, f, g2)
	var room: float = tot - b.dealt
	if room <= 0.0:
		return
	var per: float = minf(room, tot * float(cfg().touch.holdShare) / float(maxi(1, b.holdT)))
	SimDamage.hurt(S, f, per, b.A, "guard" if g2 else "spread", "beam", "", false)
	b.dealt += per
	b.hitAny = true
	SimFx.cue(S, f, "beam_inside", "guard" if g2 else "hit", "")
	S.out.fx[S.out.fx.size() - 1].amount = per   # for UI and Audio: the drain, tick by tick


## Free to act: not in a real lock, and freeTicks since the last (M1: a brawl, playing or just ended, isn't a lock).
static func _canAct(S: SimState, f) -> bool:
	if _locked(S, f):
		return false
	return DirBrawl._now(S) - (_g(f, RL) - 1) >= int(DirBeamMove.cfg().freeTicks)


## A real lock (Game Design, beam-physics.md, S1 ruling 2 amended): down, stunned, launched, held in a grapple, or in an exchange that
## isn't a brawl (a planned one, a set piece).
static func _locked(S: SimState, f) -> bool:
	if f.state == "launched" or f.state == "down" or f.state == "dropped" or f.stunTicks > 0 or DirGrapple.holds(f):
		return true
	var ex = DirBrawl.exOf(S)
	if ex == null or (ex.A != f and ex.D != f) or ex.ext != null:
		return false
	return not DirBrawl.isBrawl(ex) or DirBrawl._setPiece(ex)


## The whole of the beam on f with his guard of the moment: the unguarded whole, or the guard's share of it (today's GUARD, through his guard).
static func _whole(b, f, guard: bool) -> float:
	return b.whole * ((_total(b.A, true) / maxf(1.0, _total(b.A, false))) * _guardMul(f) if guard else 1.0)


## His guard's share of a blow, as SimDamage.hit reads it (DEFENSIVE, battered arms, broken legs).
static func _guardMul(f) -> float:
	var sm: float = float(SimDamage.STANCE_MUL[1])
	if SimWounds.battered(f, SimWounds.ARMS):
		sm = f.wd.armsGuardMul
	if SimWounds.broken(f, SimWounds.LEGS):
		sm *= f.wd.legsBrokenGuardScale
	return sm


## The attacker's own factors of SimDamage.hit (his tier and forms, menace, comeback, composure), for a beam whose front passed (M1).
static func _scale(S: SimState, A) -> float:
	var m: float = A.dmgMul * SimForms.damageMul(S, A)
	var plain := DirPlainFight.on()   # the plain fight: no menace or composure factor (rulings-2026-12-18.md section 1; damage.gd's are Simulation's)
	if not plain and A.hasMenace:
		m *= 1.0 + A.md.menaceDmgCap * (A.menace / 100.0)
	if A.md.comeback != 0.0:
		m *= 1.0 + A.md.comeback * SimDetMath.pow(1.0 - SimWounds.vitality(A), 2.0)
	if not plain and A.hasAnguish and A.anguish < A.md.composureBelow:
		m *= 1.0 + A.md.composureBonus
	return m


## M3: a computer told of a beam coming steps out of it when its draw said so (fire: its level's dashOut, ai.json levels, the one
## dash-out chance, a seeker's sidestep's too): LT's dash across the beam's line, away from it, until it is clear or the beam is gone.
static func aiStepOut(S: SimState, f, i) -> bool:
	if not on():
		return false
	var w: int = _g(f, AW)
	if w == 0 or (w & 3) == 0:
		return false
	if (w & 2) != 0:
		# N1: the fire-back. It waits its reaction time, then starts a stage 1 aimed at the shooter (DirBeamMove's own hold lets it go).
		var lv2: String = DirAI.level if DirAI.level != "" else String(DirAI.skill().get("level", "medium"))
		var react: int = int(cfg().get("aiFireBack", {}).get("reactTicks", {}).get(lv2, 12))
		var since: int = S.tick - ((w >> 2) - 1)
		if since < react:
			return true   # it reacts: nothing else this tick
		_s(f, AW, 0)
		if DirStick._g(f, DirStick.ST_ON) != 0 or (f.state != "free" and f.state != "charging") or f.stunTicks > 0 or f.ki < float((DirBeamMove.cfg().get("price", [0.0]) as Array)[0]):
			return false   # it can't now: its own plan goes on
		DirBeamMove._s(f, DirBeamMove.M_AIT, 1)
		aiStarted(f)   # (a fire-back starts a hold: a signature that was waiting is spent)
		DirBeamMove._aiStick(S, f, i)
		i.rsStart = true
		SimEvents.feed(S, f.name + " FIRES BACK", "along the beam coming at it")
		return true
	var b = null
	for x in S.beams:
		if x.A != f and x.sv > 0.0 and not x.clashing and x.t < x.life:   # while it is lit, its front out or not
			b = x
	var dx: float = SimWrap.sdx(b.ox, f.x) if b != null else 0.0
	var dy: float = ((f.y + CHEST) - b.oy) if b != null else 0.0
	var side: float = dx * b.uy - dy * b.ux if b != null else 0.0
	if b == null or S.tick - ((w >> 2) - 1) > 90:
		_s(f, AW, 0)
		return false
	if absf(side) > b.hw + float(cfg().bodyR) + 80.0:
		return true   # out of it: it waits there while the beam is out (its own plan would fly it straight back along the line)
	var sg: float = 1.0 if side >= 0.0 else -1.0
	i.mx = b.uy * sg
	i.my = -b.ux * sg
	i.dash = true
	i.sprint = true
	return true


## A beam's life ends. Who stood in all of it is launched along its line (today's HIT); who took nothing and was passed by the front off
## its line dodged it (the only DODGED there is); else MISS when it touched nobody.
static func ended(S: SimState, b) -> void:
	if b.clashing:
		return
	var f = DirBrawl.rivalOf(S, b.A)
	if b.hitAny and b.dealt > 0.0:
		var guard: bool = f.stance == 1.0
		if not b.passed and b.dealt >= _whole(b, f, guard) * 0.98 and S.game.ko == null and _canAct(S, f):   # (M1: one the front passed can't take all of it)
			DirLaunch.doLaunch(S, b.A, f, {"name": "BEAM", "ux": b.ux, "uy": b.uy * 0.6 + 0.12}, SimPower.sendForce(S, b.A, 1300.0 if guard else 2600.0, "beam.guarded" if guard else "beam.signature"))
			SimFx.beamOutcome(S, b.A, f, "GUARD" if guard else "HIT")
		else:
			SimFx.beamOutcome(S, b.A, f, "PART")   # he left it with part of it in him
		return
	if b.hitAny:
		return   # the block took it
	if b.passed:
		return   # it passed through him (PASS, said at the front)
	if (b.touched & SimCross.bit(f)) != 0 and not b.passed:
		SimFx.beamOutcome(S, b.A, f, "DODGE")
		return
	SimFx.beamOutcome(S, b.A, f, "MISS")
	SimFx.cue(S, b.A, "beam_miss", str(int(b.off)), "space")


## How far apart two beams are where they overlap: each front's distance from the other beam's lit length, the nearer (bD's hands at
## gx, gy from bA's).
static func _apart(bA, bD, gx: float, gy: float, sA: float, sD: float) -> float:
	var tDx: float = gx + bD.ux * sD
	var tDy: float = gy + bD.uy * sD
	var pA: float = clampf(tDx * bA.ux + tDy * bA.uy, 0.0, sA)
	var d1: float = SimDetMath.hypot(tDx - bA.ux * pA, tDy - bA.uy * pA)
	var tAx: float = bA.ux * sA - gx
	var tAy: float = bA.uy * sA - gy
	var pD: float = clampf(tAx * bD.ux + tAy * bD.uy, 0.0, sD)
	var d2: float = SimDetMath.hypot(tAx - bD.ux * pD, tAy - bD.uy * pD)
	return minf(d1, d2)


## Two fronts that meet start the struggle where they met: a beam of each fighter's, in space and still travelling, aimed within
## clash.meetDeg of each other (the aim assist pulls a fire-back onto the incoming beam), whose fronts have covered the gap between them.
static func _clashCheck(S: SimState) -> void:
	if S.game.clash != null or S.game.ko != null or S.fighters.size() < 2:
		return
	var bA = null
	var bD = null
	var lit: bool = bool(cfg().get("clash", {}).get("litMeets", false))
	for b in S.beams:
		if b.sv <= 0.0 or b.clashing or ((b.p >= 1.0 or b.hitAny) and not lit) or (lit and b.t >= b.life):
			continue   # (N1 litMeets: a beam still lit can be met along its length)
		if bA == null:
			bA = b
		elif bD == null and b.A != bA.A and b.A == DirBrawl.rivalOf(S, bA.A):
			bD = b   # a beam of his rival's
	if bA == null or bD == null:
		return
	var cosMax: float = SimDetMath.cos(float(cfg().clash.meetDeg) * SimMathx.PI / 180.0)
	if -(bA.ux * bD.ux + bA.uy * bD.uy) < cosMax:
		return   # not aimed at each other
	var gx: float = SimWrap.sdx(bA.ox, bD.ox)
	var gy: float = bD.oy - bA.oy
	var L: float = SimDetMath.hypot(gx, gy)
	var mid: float = -1.0
	if bA.segOn and bD.segOn:   # brief 6: the fronts of two streams, swept over the tick (SimBeamSeg)
		if L <= 0.0:
			return
		mid = SimBeamSeg.meetMid(bA, bD, gx, gy, bA.hw + bD.hw, lit)
		if mid < 0.0:
			return
	else:
		var sA: float = bA.p * bA.len
		var sD: float = bD.p * bD.len
		if lit and bA.p >= 1.0 and bD.p >= 1.0:
			return   # two beams both fully out: no front is travelling to meet anything
		if L <= 0.0 or sA + sD < L or (bA.stopAt >= 0.0 and bA.stopAt < sA and not lit) or (bD.stopAt >= 0.0 and bD.stopAt < sD and not lit):
			return
		if _apart(bA, bD, gx, gy, sA, sD) > bA.hw + bD.hw:
			return   # M2: the fronts have passed each other, but the beams never touch (two lines apart)
		mid = sA / maxf(1.0, sA + sD)
	var A = bA.A
	var D = bD.A
	var cur = DirBrawl.exOf(S)
	if cur != null:
		if DirBrawl.isBrawl(cur):
			DirBrawl.end(S, cur, "beam")
		else:
			return   # something else plays: the beams go on
	DirBeam.carryCut(S, bA, "struggle")   # carryon-fx: the struggle holds both beams still, their carry-ons with them
	DirBeam.carryCut(S, bD, "struggle")
	bA.clashing = true
	bD.clashing = true
	bA.stopAt = mid * L
	bD.stopAt = (1.0 - mid) * L
	if bA.segOn and bD.segOn:
		SimBeamSeg.clip(bA, bA.stopAt)   # the struggle holds both streams still, cut where they met
		SimBeamSeg.clip(bD, bD.stopAt)
	var ex = DirExchange.newEx(A, D, "sig")
	A.exT = S.T
	D.exT = S.T
	ex.sA = A.stance
	ex.sD = D.stance
	A.state = "locked"
	D.state = "locked"
	DirExchange.install(S, ex)
	for s in range(S.fighters.size()):   # the brink chapter: who was on the brink as it began, as every exchange start marks it
		if S.fighters[s].brink:
			ex.startBrink |= 1 << s
	meetMid = mid
	DirBeam.fbStart = firedBack(A) or firedBack(D)   # fireback-draws: a trial beam fired back at a trial beam; a plain air meet keeps the full power
	DirBeam.startClash(S, ex, "", 0.0)
	DirBeam.fbStart = false
	meetMid = -1.0
	var dur: float = S.game.clash.dur if S.game.clash != null else 4.0
	bA.life = bA.t + dur
	bD.life = bD.t + dur
	SimFx.cue(S, A, "beam_meet", str(int(round(mid * 100.0))), "space")
	SimEvents.feed(S, "THE BEAMS MEET", A.name + " and " + D.name + ": the struggle starts where the fronts met")
