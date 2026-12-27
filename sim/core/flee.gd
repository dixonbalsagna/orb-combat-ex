class_name SimFlee
extends RefCounted
## The flee rules (brief 5 of the combat overhaul directive; Game Design, docs/design/grab-and-charges.md section 3 and
## docs/design/energy-stamina-body.md section 13), with the one piece of the stamina model that prices flight: the wind.
##
## "Opening the gap" is one test for all four rules: he is free and under his own control (no rush, not in the running
## exchange, his stick away from the rival), and the part of his velocity along the shortest arc away from the rival (the
## plane's x by wrap math, and height) is at least minOpenSpeed. A send, a knock-back, a throw, a burst or a slip never counts:
## a sent fighter isn't free, a slip is the director's beat inside the exchange, and a send's tail after control comes back
## counts only while his own stick carries it on.
##   F1  the wind: flat-out flight (LT held, the stick past flatOutStick, not planted by a held beam) spends flatOutPerSec within flatOutWithin of the
##       rival, and at any distance while it is opening the gap. Opening the gap at any other speed spends openPerSec (R2,
##       Game Design's wave 1 balance read: the computer's escape opens it without the dash), but not while a held beam plants
##       him (row S: a planted beam-holder spends nothing). At zero he is winded: flat-out
##       flight is x flightMul, until the wind is back to recoverAt. Nothing else spends it yet, and no press is refused.
##   F2  the wind rests (regenPerSec x (bodyRegen[0] + bodyRegen[1] x his body share), x legsBatteredMul with the legs
##       battered) only when he is out of the running exchange (x restInExchange inside it), spending nothing, and not opening
##       the gap (restWhenOpening; a spend comes first, so with openPerSec above 0 an opening tick never rests), and only
##       restDelaySec after his last spend (R3: short pauses between runs don't rest, so repeated short runs add up; a real stop
##       still rests in full).
##   F3  no energy back: while opening the gap beyond energy.beyondBh, his energy's free regen is energy.regenWhenOpening.
##   F4  a turned back is open: from turnedBack.afterTicks ticks of opening the gap, and for turnTicks after he stops, his
##       guard doesn't hold (the guard press is gated out of his intent, so every guard the director reads is down). The
##       count stops at afterTicks; a free tick not opening the gap takes drainPerTick off it (M1), and it holds while he
##       isn't under his own control.
##   F5  the escape rolls (the pursuit's slip, the beam's escape) take escape.turnedBack off his chance while his back is
##       turned and escape.winded while he is winded, with the wounds' penalties (DirData._penalties reads slipPenalty); the
##       stack never takes a chance under escape.floor (DirData._adjust, with the rules on).
##   F7  wounds: while his back is turned no wear fades (wounds.fadeWhenTurned false; SimWounds.step), and a blow or shot that lands in a
##       turned back wears the core where it would have gone to another part (wounds.turnedBackToCore), its wear x wounds.turnedBackWearMul
##       (SimDamage.hurt). A fighter whose back never turns fades and is worn as before.
##       Extended (Game Design, wave1-balance-read.md section 7 item 1 (a)): no wear fades on either fighter while a running spell is on in
##       his fight, the flee or the chase (wounds.fadeInSpell false). A spell is the flee rules' own count: a fighter's opening count
##       above 0 (it rises while he opens the gap and drains after) or his back still turned. It's read for every fighter as the tick
##       begins (latch, from SimCore's fight tick), so the slot order changes nothing. Fade between exchanges, apart, stays.
##   F6  (Encounter's, from flee.brink; nothing here acts on it) a fighter on the brink whose back is turned is opened at once
##       (brinkOpensOnTurn), and a caught pursuit is decisive against him while his back is turned (caughtIsDecisive).
##
## Each change is told, with no meter: a cue (SimFx.cue, kind "winded" or "turned_back", text "on" or "off") and a feed line, when he
## is winded and when the wind is back, and when his back turns and when he has turned round. UI, VFX, Audio and Controls read the cues.
##
## The switch is data/fight/vitals.json flee.enabled (off), which SimCore.newMatch copies into S.fleeOn unless the setup
## has its own "flee". Off, nothing here runs: no flee state is hashed, and the file is not in a replay's data hash. No draw
## from S.rng anywhere here.

const FILE: String = "res://data/fight/vitals.json"
const BH: float = 75.0   # a body height in units (DirInterrupt.BH)
## The flee state the gameplay hash reads, only while S.fleeOn (hash.gd).
const HASHED: Array = ["wind", "winded", "openT", "backLeft", "back", "opening", "far", "spent", "restWait"]
## ... and what of Fighter.stm it reads, only while S.staminaOn and the flee rules are off.
const METER: Array = ["wind", "winded", "restWait"]

static var _d = null
static var _hash: String = ""
static var _errors: Array = []
static var on_: bool = false
# the wind (stamina's flight piece)
static var windMax: float = 100.0
static var restPerSec: float = 12.0
static var bodyRegen0: float = 0.6
static var bodyRegen1: float = 0.6
static var legsMul: float = 0.85
static var restInEx: float = 0.0
static var flatPerSec: float = 6.0
static var openPerSec: float = 0.0   # R2: opening the gap without flat-out flight (stamina.openPerSec; 0: it spends nothing, as before)
static var restDelaySec: float = 0.0   # R3: the wind rests only this long after the last spend (stamina.restDelaySec; 0: the tick after, as before)
static var restDelayTicks: int = 0     # ... in whole ticks
static var flatWithin: float = 4500.0
static var flatStick: float = 0.5
static var windedFlight: float = 0.8
static var recoverAt: float = 15.0
# the flee rules
static var minOpen: float = 600.0
static var flatWhenOpening: bool = true
static var restWhenOpening: bool = false
static var energyBeyond: float = 937.5   # units (beyondBh x BH)
static var regenOpening: float = 0.0
static var afterTicks: int = 90
static var turnTicks: int = 12
static var drain: int = 3
static var escTurned: float = 0.25
static var escWinded: float = 0.1
static var escFloor: float = 0.05
static var brinkOpens: bool = true             # F6: flee.brink.turnedBackOpens
static var caughtDecisive: String = "turnedBack"   # F6: flee.brink.caughtIsDecisive, "turnedBack", "brink" (the lever: any fighter on the brink) or "none"
static var fadeWhenTurned: bool = false       # F7: flee.wounds.fadeWhenTurned
static var backToCore: bool = true            # F7: flee.wounds.turnedBackToCore
static var backWearMul: float = 1.0           # F7: flee.wounds.turnedBackWearMul (the lever: 1.5)
static var fadeInSpell: bool = true          # F7 (a): flee.wounds.fadeInSpell; false, no wear fades on either fighter during a running spell


static func _ensure() -> void:
	if _d != null:
		return
	_errors = []
	var h := SimHash.Hasher.new()
	var j = FighterData._load(FILE, "fight/vitals.json") if FileAccess.file_exists(FILE) else null
	if not (j is Dictionary):
		_err("missing, or not an object")
		_d = {}
		_hash = h.hex()
		return
	_d = j
	h.text("fight/vitals.json")
	FighterData._canon(h, j)
	_hash = h.hex()
	var st = j.get("stamina", {})
	if not (st is Dictionary):
		_err("stamina must be an object")
		st = {}
	windMax = _num("stamina.max", st.get("max"), 1.0, 1000.0)
	restPerSec = _num("stamina.regenPerSec", st.get("regenPerSec"), 0.0, 1000.0)
	var br = st.get("bodyRegen", [])
	if not (br is Array) or br.size() != 2:
		_err("stamina.bodyRegen: two numbers")
		br = [0.6, 0.6]
	bodyRegen0 = _num("stamina.bodyRegen[0]", br[0], 0.0, 10.0)
	bodyRegen1 = _num("stamina.bodyRegen[1]", br[1], 0.0, 10.0)
	legsMul = _num("stamina.legsBatteredMul", st.get("legsBatteredMul"), 0.0, 1.0)
	restInEx = _num("stamina.restInExchange", st.get("restInExchange"), 0.0, 1.0)
	flatPerSec = _num("stamina.flatOutPerSec", st.get("flatOutPerSec"), 0.0, 1000.0)
	openPerSec = _num("stamina.openPerSec", st.get("openPerSec"), 0.0, 1000.0)
	restDelaySec = _num("stamina.restDelaySec", st.get("restDelaySec"), 0.0, 60.0)
	restDelayTicks = int(floor(restDelaySec / SimConst.DT + 0.5))
	flatWithin = _num("stamina.flatOutWithin", st.get("flatOutWithin"), 0.0, 1000000.0)
	flatStick = _num("stamina.flatOutStick", st.get("flatOutStick"), 0.0, 1.0)
	var w = st.get("winded", {})
	if not (w is Dictionary):
		_err("stamina.winded must be an object")
		w = {}
	windedFlight = _num("stamina.winded.flightMul", w.get("flightMul"), 0.0, 1.0)
	recoverAt = _num("stamina.winded.recoverAt", w.get("recoverAt"), 0.0, windMax)
	var fj = j.get("flee", {})
	if not (fj is Dictionary):
		_err("flee must be an object")
		fj = {}
	if not (fj.get("enabled") is bool):
		_err("flee.enabled must be true or false")
	on_ = fj.get("enabled") == true
	minOpen = _num("flee.minOpenSpeed", fj.get("minOpenSpeed"), 0.0, 100000.0)
	flatWhenOpening = _bool("flee.flatOutWhenOpening", fj.get("flatOutWhenOpening"))
	restWhenOpening = _bool("flee.restWhenOpening", fj.get("restWhenOpening"))
	var ej = fj.get("energy", {})
	if not (ej is Dictionary):
		_err("flee.energy must be an object")
		ej = {}
	energyBeyond = _num("flee.energy.beyondBh", ej.get("beyondBh"), 0.0, 10000.0) * BH
	regenOpening = _num("flee.energy.regenWhenOpening", ej.get("regenWhenOpening"), 0.0, 1000.0)
	var tj = fj.get("turnedBack", {})
	if not (tj is Dictionary):
		_err("flee.turnedBack must be an object")
		tj = {}
	afterTicks = _int("flee.turnedBack.afterTicks", tj.get("afterTicks"), 1)
	turnTicks = _int("flee.turnedBack.turnTicks", tj.get("turnTicks"), 0)
	drain = _int("flee.turnedBack.drainPerTick", tj.get("drainPerTick"), 0)
	var xj = fj.get("escape", {})
	if not (xj is Dictionary):
		_err("flee.escape must be an object")
		xj = {}
	escTurned = _num("flee.escape.turnedBack", xj.get("turnedBack"), 0.0, 1.0)
	escWinded = _num("flee.escape.winded", xj.get("winded"), 0.0, 1.0)
	escFloor = _num("flee.escape.floor", xj.get("floor"), 0.0, 1.0)
	var bj = fj.get("brink", {})
	if not (bj is Dictionary):
		_err("flee.brink must be an object")
		bj = {}
	brinkOpens = _bool("flee.brink.turnedBackOpens", bj.get("turnedBackOpens"))
	var cd = bj.get("caughtIsDecisive")
	if not (cd is String) or not (cd in ["turnedBack", "brink", "none"]):
		_err("flee.brink.caughtIsDecisive: \"turnedBack\", \"brink\" or \"none\"")
		cd = "none"
	caughtDecisive = String(cd)
	var wj = fj.get("wounds", {})
	if not (wj is Dictionary):
		_err("flee.wounds must be an object")
		wj = {}
	fadeWhenTurned = _bool("flee.wounds.fadeWhenTurned", wj.get("fadeWhenTurned"))
	backToCore = _bool("flee.wounds.turnedBackToCore", wj.get("turnedBackToCore"))
	backWearMul = _num("flee.wounds.turnedBackWearMul", wj.get("turnedBackWearMul"), 0.0, 10.0)
	fadeInSpell = _bool("flee.wounds.fadeInSpell", wj.get("fadeInSpell"))


static func enabled() -> bool:
	_ensure()
	return on_


static func dataHash() -> String:
	_ensure()
	return _hash


static func errors() -> Array:
	_ensure()
	return _errors


## Tests only: read the file again on the next call.
static func reload() -> void:
	_d = null


## Each fighter's flee state for a new match (SimCore.newMatch), while the rules are on: a full wind.
static func setup(S: SimState) -> void:
	_ensure()
	for f in S.fighters:
		f.fle = SimState.FleeState.new() if S.fleeOn else null
		if f.fle != null:
			f.fle.wind = windMax


## The nearest rival in the roster: slot 0 is the one and the others share a side (docs/director/one-v-many.md), so the one's
## rival is the nearest of the others, and each of theirs is the one. A body out of the match is no one's rival; null for none.
static func rival(S: SimState, f):
	var me: int = S.fighters.find(f)
	var best = null
	var bd: float = INF
	for k in range(S.fighters.size()):
		var g = S.fighters[k]
		if g == f or g.out or (me > 0 and k > 0):
			continue
		var dx: float = SimWrap.sdx(f.x, g.x)
		var dy: float = g.y - f.y
		var d2: float = dx * dx + dy * dy
		if d2 < bd:
			bd = d2
			best = g
	return best


## Free and under his own control: his own flight moves him (not a rush, a send, a hold, a stun, or the running exchange, whose
## beats move him: a slip's flight is one).
static func own(S: SimState, f) -> bool:
	if f.state != "free" or f.rush != null or f.stunTicks > 0 or f.pr != null:   # (a carry costs no wind)
		return false
	var ex = SimDir.exOf(S)
	return ex == null or (ex.A != f and ex.D != f)


## Each live tick, every fighter while the rules are on (SimFighter.stepFighter, before the energy regen): this tick's
## opening test, the turned-back count, and the wind's spend or rest. The velocity read is the one he moved with last tick,
## the stick this tick's.
static func tick(S: SimState, f, dt: float) -> void:
	var fl = f.fle
	var wasWinded: bool = fl.winded
	var wasBack: bool = fl.back
	var o = rival(S, f)
	var ax: float = 0.0
	var ay: float = 0.0
	var d: float = INF   # no rival: nothing to open a gap from
	if o != null:
		ax = SimWrap.sdx(o.x, f.x)   # from the rival to him, the shortest arc
		ay = f.y - o.y
		d = SimDetMath.hypot(ax, ay)
	var i: SimIntent = f.input
	var mine: bool = own(S, f)
	fl.opening = false
	if mine and d > 0.0 and o != null:
		var away: float = (f.vx * ax + f.vy * ay) / d
		var stick: float = i.mx * ax + i.my * ay
		fl.opening = away >= minOpen and stick > 0.0
	fl.far = d > energyBeyond
	# F4: the turned back
	if fl.opening:
		fl.openT = mini(fl.openT + 1, afterTicks)
		if fl.openT >= afterTicks:
			fl.backLeft = turnTicks
		fl.back = fl.openT >= afterTicks or fl.backLeft > 0   # (M1: running on inside the turn keeps the back turned; the turn counts down only while he isn't opening the gap)
	else:
		if mine:
			fl.openT = maxi(0, fl.openT - drain)   # M1: a free tick not opening the gap drains the count; it holds while he isn't under his own control
		fl.back = fl.backLeft > 0
		if fl.backLeft > 0:
			fl.backLeft -= 1
	# F1: flat-out flight spends the wind near the rival, and anywhere while it opens the gap; R2: opening the gap at any speed spends openPerSec
	var flat: bool = mine and i.dash and SimDetMath.hypot(i.mx, i.my) > flatStick and SimDir.holdMove(S, f) == 1.0   # (a held beam plants him and drops the dash: SimFighter.flightSpeed's own test)
	var flatSpend: bool = flat and (d <= flatWithin or (flatWhenOpening and fl.opening))
	var openSpend: bool = not flatSpend and fl.opening and openPerSec > 0.0 and SimDir.holdMove(S, f) == 1.0   # (row S: a held beam plants him and he spends nothing)
	fl.spent = flatSpend or openSpend
	if fl.spent:
		fl.wind = maxf(0.0, fl.wind - (flatPerSec if flatSpend else openPerSec) * dt)
		fl.restWait = restDelayTicks
	elif fl.restWait > 0:
		fl.restWait -= 1   # R3: no rest until restDelaySec after the last spend
	elif restWhenOpening or not fl.opening:
		# F2: resting, out of the running exchange, spending nothing, not opening the gap
		_rest(S, f, fl, dt)
	_breath(fl)
	if fl.winded != wasWinded:
		_tell(S, f, "winded", fl.winded)
	if fl.back != wasBack:
		_tell(S, f, "turned_back", fl.back)


## One resting tick (F2): the flee rules' wind, and the skid's meter.
static func _rest(S: SimState, f, fl, dt: float) -> void:
	var ex = SimDir.exOf(S)
	var r: float = restPerSec * (bodyRegen0 + bodyRegen1 * SimMathx.jclamp(f.hp / f.maxhp, 0.0, 1.0))
	if SimWounds.battered(f, SimWounds.LEGS):
		r *= legsMul
	if ex != null and (ex.A == f or ex.D == f):
		r *= restInEx
	fl.wind = minf(windMax, fl.wind + r * dt)


## Out of breath at 0, and until the wind is back to recoverAt.
static func _breath(fl) -> void:
	if fl.wind <= 0.0:
		fl.winded = true
	elif fl.winded and fl.wind >= recoverAt:
		fl.winded = false


# ------------------------------------------------------------------ the stamina meter
# The wind as the skid's stamina (docs/design/the-skid.md section 7; S.staminaOn). Where the flee rules run it is their wind,
# and their tick rests it. Where they don't it is Fighter.stm, with none of their rules: a spend, the rest and out of breath.

## A new fighter's meter, full.
static func newMeter() -> SimState.FleeState:
	_ensure()
	var m := SimState.FleeState.new()
	m.wind = windMax
	return m


## The meter a spend comes from: the flee rules' wind where they run, else the skid's own; null with neither.
static func meterOf(f):
	return f.fle if f.fle != null else f.stm


## Spend up to `amount` of the meter and say what was paid. A spend starts the wait before rest; one that empties it winds them.
static func spend(S: SimState, f, amount: float) -> float:
	var m = meterOf(f)
	var paid: float = clampf(amount, 0.0, m.wind)
	if paid <= 0.0:
		return 0.0
	m.wind -= paid
	m.restWait = restDelayTicks
	if m.wind <= 0.0 and not m.winded:
		m.winded = true
		_tell(S, f, "winded", true)
	return paid


## Each live tick of Fighter.stm while the flee rules are off (SimFighter.stepFighter, where their tick would be).
static func meterTick(S: SimState, f, dt: float) -> void:
	var m = f.stm
	var was: bool = m.winded
	if m.restWait > 0:
		m.restWait -= 1
	else:
		_rest(S, f, m, dt)
	_breath(m)
	if m.winded != was:
		_tell(S, f, "winded", m.winded)


## A change told: the cue (kind, "on" or "off") and the feed's line.
static func _tell(S: SimState, f, kind: String, on: bool) -> void:
	SimFx.cue(S, f, kind, "on" if on else "off", "")
	if kind == "winded":
		if on:
			SimEvents.feed(S, f.name + " IS WINDED", "out of wind: flat out at " + SimMathx.jstr(SimMathx.jround(windedFlight * 100.0)) + "% until the wind is back to " + SimMathx.jstr(recoverAt))
		else:
			SimEvents.feed(S, f.name + " HAS THE WIND BACK", "the wind is back to " + SimMathx.jstr(recoverAt) + ": flat out at full speed again")
	elif on:
		SimEvents.feed(S, f.name + " RUNS WITH THE BACK TURNED", str(afterTicks) + " ticks opening the gap: the guard won't hold until " + str(turnTicks) + " ticks after the run stops")
	else:
		SimEvents.feed(S, f.name + " TURNS ROUND", "the guard holds again")


## F3: his energy's free regen this tick (regen as SimFighter.stepFighter has it), or regenWhenOpening while he opens the
## gap beyond energy.beyondBh. The charge's refill and a hit's gain are untouched.
static func regen(f, r: float) -> float:
	var fl = f.fle
	if fl != null and fl.opening and fl.far:
		return regenOpening
	return r


## F5: what the escape rolls take off his slip chance: escape.turnedBack while his back is turned, escape.winded while he is
## winded (DirData._penalties adds it to the wounds' slipPen). 0 with the rules off.
static func slipPenalty(f) -> float:
	var fl = f.fle
	if fl == null:
		return 0.0
	return (escTurned if fl.back else 0.0) + (escWinded if fl.winded else 0.0)


## F7: no wear fades on f this tick: his back is turned (with wounds.fadeWhenTurned false), or a running spell is on in his fight, his
## own or his rival's as the tick began (with wounds.fadeInSpell false). False with the rules off.
static func fadeHeld(S: SimState, f) -> bool:
	var fl = f.fle
	if fl == null:
		return false
	if fl.back and not fadeWhenTurned:
		return true
	if fadeInSpell:
		return false
	if fl.run:
		return true
	var o = rival(S, f)
	return o != null and o.fle != null and o.fle.run


## F7 (a): each fighter's running spell as the tick begins (his opening count above 0, or his back still turned), for every fighter
## before any of them steps, so a fighter reads his rival's spell from the same moment whichever slot he is in. Once a live tick
## from SimCore's fight tick, while S.fleeOn.
static func latch(S: SimState) -> void:
	for f in S.fighters:
		if f.fle != null:
			f.fle.run = f.fle.openT > 0 or f.fle.back


## F7: a hit that lands (number: a blow or a shot, not a landing or a collision; not a guard) in f's turned back. False with the rules off.
static func backHit(f, number: bool, fam: String) -> bool:
	var fl = f.fle
	return fl != null and number and fam != "guard" and fl.back


## F6, for Encounter: f is on the brink with his back turned, and flee.brink.turnedBackOpens says that opens the brink at once.
## False with the rules off.
static func brinkOpensOnTurn(S: SimState, f) -> bool:
	return S.fleeOn and brinkOpens and f.fle != null and f.brink and f.fle.back


## F6, for Encounter: a caught pursuit counts as decisive against f: while his back is turned ("turnedBack"), while he is on the
## brink ("brink", the lever), or never ("none"). False with the rules off.
static func caughtIsDecisive(S: SimState, f) -> bool:
	if not S.fleeOn or f.fle == null:
		return false
	if caughtDecisive == "turnedBack":
		return f.fle.back
	if caughtDecisive == "brink":
		return f.brink
	return false


## Winded flat-out flight: flightMul; else 1.
static func flightMul(f) -> float:
	var fl = f.fle
	return windedFlight if fl != null and fl.winded else 1.0


## F4, at the intent gate (SimWounds.gateIntent): while his back is turned the guard doesn't hold. The guard's held state
## and press leave the intent, so a v2 stance (SimAct.stance) isn't the guard; an old record's guard stance becomes the
## martial one (0) for as long, and his next press of it brings it back.
static func gate(f, i: SimIntent) -> void:
	var fl = f.fle
	if fl == null or not fl.back:
		return
	i.guard = false
	i.guardPress = false
	if not f.act.v2 and (i.stance == 1.0 or (i.stance < 0.0 and f.stance == 1.0)):
		i.stance = 0.0


static func _num(where: String, x, lo: float, hi: float) -> float:
	if not (x is float or x is int) or float(x) < lo or float(x) > hi:
		_err(where + ": a number from %s to %s" % [str(lo), str(hi)])
		return lo
	return float(x)


static func _int(where: String, x, lo: int) -> int:
	if not (x is float or x is int) or float(x) != floor(float(x)) or float(x) < float(lo):
		_err(where + ": a whole number, %d or more" % lo)
		return lo
	return int(x)


static func _bool(where: String, x) -> bool:
	if not (x is bool):
		_err(where + " must be true or false")
		return false
	return x


static func _err(msg: String) -> void:
	_errors.append("fight/vitals.json: " + msg)
	if not FighterData.quiet:
		push_error("SimFlee: fight/vitals.json: " + msg)
