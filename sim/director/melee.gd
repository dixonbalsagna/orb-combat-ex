class_name DirMelee
## Melee exchanges: the twin of melee.js (planMelee and its beat ops, clashWave, strike, launchBeat). The schedule
## calls keep melee.js's order exactly: beats with equal t run in scheduling order.


static func _strike(ex, t: float, a: String, d: String, dmg: float, o = null) -> void:
	DirExchange.schedule(ex, t, "strike", {"a": a, "d": d, "dmg": dmg, "o": o})


static func _launch(ex, t: float, force: float, who: String = "") -> void:
	DirExchange.schedule(ex, t, "launch", {"force": force, "rev": who == "D"})


## Plans a melee exchange from Combat's data (DirData, data/combat/templates.json).
static func planMelee(S: SimState, ex) -> String:
	return DirData.planMelee(S, ex)


## Beat "wind": the parry window opens; an AI defender may time a parry press.
static func opWind(S: SimState, ex, _args) -> void:
	var D = ex.D
	# The window is real only if a parryable strike by the attacker follows; its length is the time until that strike.
	var width: float = -1.0
	for b in ex.beats:
		# Step 2b: with strike classes, only the attacker's first strike after the wind beat can be parried.
		if not b.done and b.op == "strike" and b.args.a == "A" and (b.args.o == null or not b.args.o.get("noParry", false)):
			width = b.t - ex.t
			break
		if not b.done and b.op == "strike" and b.args.a == "A" and b.args.o != null and b.args.o.has("class"):
			break
	if DirData.ticked():
		# Controls' rule: no window without a cue. windowStart and the AI's press draw exist only with a window_open.
		if width < 0.0:
			return
		ex.windowStart = S.T
		# S3b stage penalty: a battered head narrows the parry window by 20% (its early part stops counting).
		if SimWounds.battered(D, SimWounds.HEAD):
			ex.windowStart = S.T + SimWounds.HEAD_PARRY_NARROW * width
	else:
		ex.windowStart = S.T
	if width >= 0.0:
		SimFx.windowOpen(S, D, "parry", width)
		SimFx.danger(S, D, "windup", width)
	# The stance is the exchange's snapshot (R8): a v2 slot's live stance follows its held states, and a dodge lapses mid-exchange.
	if DirInterrupt.on():
		return   # step 3: the perfect block replaces the parry; the AI presses by DirInterrupt, in the strike's window
	if D.ai != null and S.rng.next() < (0.5 if ex.sD == 1.0 else (0.3 if ex.sD == 0.0 else 0.12)):
		var pd: Array = DirData.aiParryDelay()
		DirExchange.schedule(ex, ex.t + S.rng.range_(float(pd[0]), float(pd[1])), "press", {"who": "D"})


## Hit-stop by weight (Simulation's SimHitstop; rulings-2026-10-19b 4a): the weight a hit names for the table, and for the
## freeze budget on any table (S.hsAny), which never cuts the weights in budgetAny.neverCut. Only while one of them is on: a
## hit's options are often a beat's, and a beat is hashed.
static func weigh(S: SimState, o, w: String) -> void:
	if (S.hitstopOn or S.hsAny) and o is Dictionary and not o.has("weight"):
		o["weight"] = w


## A planned strike's weight by its atom's class (Game Design's 5b table): a heavy or an ender a heavy's, a mid a
## medium's, an opener (or none) a light's. The launch after an ender holds its own stop at the send (holdSend).
static func weightOfClass(o) -> String:
	var cls: String = String(o.get("class", "")) if o is Dictionary else ""
	if cls == "heavy" or cls == "ender":
		return "heavy"
	return "medium" if cls == "mid" else "light"


## The send holds a launch's stop (14), a full launch's (16: launch anywhere's full power), or a set piece's
## decisive one (a break or finisher launch). Only while hit-stop by weight is on.
static func holdSend(S: SimState, special: bool, power: float) -> void:
	if not S.hitstopOn:
		return
	if special:
		SimHitstop.hold(S, "decisive")
	elif DirBrawl.anywhere() and power >= float(DirBrawl.la().get("full", 0.8)) - 0.0005:
		SimHitstop.hold(S, "launch_full")
	else:
		SimHitstop.hold(S, "launch")


## Beat "slip": the escaping defender breaks away from the pursuit.
static func opSlip(S: SimState, ex, _args) -> void:
	var A = ex.A
	var D = ex.D
	SimFx.afterimage(S, D)
	D.state = "free"
	D.vx = SimMathx.jsign(SimWrap.sdx(A.x, D.x)) * (1500.0 + D.tier * 200.0)
	D.vy = S.rng.range_(-150.0, 300.0)
	SimFx.banner(S, "SLIPPED AWAY", "#9fe0b0", 0.8)
	A.ki = SimMathx.jmax(0.0, A.ki - 3.0)


const DODGE_OFF: float = 74.0         # the blink ends this far behind the attacker (the old profiles; the step-around reads the beat)
const DODGE_PAST: float = 10.0        # the step-around's pass point is this far past the attacker's centre, on the far side
const BODY_H: float = 75.0
const HEIGHT_TOL: float = 17.0        # contact: "the same height" is within this (a quarter of the reach)
const PLACE_FLIGHT_TICKS: float = 2.0  # contact: the placement limit is the block's placementReaches plus this many ticks of the target's flight


## Contact (contact-spacing.md section 5.1): a move's offset from its target is measured on the mover's own side of it,
## along the shortest arc, never from its facing; only side "cross" changes sides. A target in a move of its own is
## read at that move's end, so a re-close during a dodge takes the side the pair will end on. Never inside
## minSeparation. The old profiles (no contact block) keep the facing-based offset.
static func sideOff(mover, tgt, off: float, side: String) -> float:
	var ct: Dictionary = DirData.contact()
	if ct.is_empty():
		return -mover.face * off
	var tx: float = tgt.x
	if tgt.rush != null:
		tx = SimWrap.wrap(tgt.rush.tgt.x + tgt.rush.off) if tgt.rush.tgt != null else tgt.rush.px
	var s: float = SimDamage.jor(SimMathx.jsign(SimWrap.sdx(tx, mover.x)), -mover.face)
	return (-s if side == "cross" else s) * SimMathx.jmax(off, float(ct.minSeparation))


## Contact, once per tick of an exchange: each fighter faces the other (section 5.4), and two bodies at rest never
## overlap (5.3): closer than minSeparation at the same height, they are moved apart evenly, each on its own side. A
## body in an authored move or in flight is left alone: a move's end already respects the separation.
static func contactTick(S: SimState, ex) -> void:
	var ct: Dictionary = DirData.contact()
	if ct.is_empty() or ex.kind == "sig":
		return
	var A = ex.A
	var D = ex.D
	var dx: float = SimWrap.sdx(A.x, D.x)
	var s: float = SimDamage.jor(SimMathx.jsign(dx), A.face)
	A.face = s
	D.face = -s
	var minS: float = float(ct.minSeparation)
	if absf(dx) >= minS or absf(A.y - D.y) >= BODY_H or A.rush != null or D.rush != null or A.state == "launched" or D.state == "launched" or DirStick.carrying(A) or DirStick.carrying(D):
		return
	var push: float = (minS - absf(dx)) * 0.5
	A.x = SimWrap.wrap(A.x - s * push)
	D.x = SimWrap.wrap(D.x + s * push)


## Contact, on a damaging strike (section 5.2): the striker is at the contact offset, on its own side and at its
## target's height, on the contact tick. The closing move before it usually put it there; when the target moved on in
## the same tick, the strike itself places the striker. A catch always does: when the target is a body in flight, or the
## striker's closing move on it is still running (the move and the strike beat can land a tick apart). Otherwise, farther
## than placementReaches (the contact block) plus two ticks of the target's speed, it is left alone and the feed says so
## (5.5, the reach check).
static func _contact(S: SimState, a, d) -> void:
	var ct: Dictionary = DirData.contact()
	if ct.is_empty():
		return
	var dx: float = SimWrap.sdx(d.x, a.x)
	var dy: float = a.y - d.y
	var reach: float = float(ct.reach)
	if absf(dx) <= reach and absf(dx) >= float(ct.minSeparation) and absf(dy) <= HEIGHT_TOL:
		return
	var lim: float = reach * float(ct.placementReaches) + SimDetMath.hypot(d.vx, d.vy) * SimConst.DT * PLACE_FLIGHT_TICKS
	var catching: bool = d.state == "launched" or d.state == "down" or (a.rush != null and a.rush.tgt == d)   # "down": it hit a wall or stopped on this tick
	if not catching and (absf(dx) > lim or absf(dy) > lim):
		SimEvents.feed(S, "OUT OF REACH", a.name + " strikes from " + SimMathx.jstr(SimMathx.jround(absf(dx))) + " u, " + SimMathx.jstr(SimMathx.jround(absf(dy))) + " u off level")
		return
	var s: float = SimDamage.jor(SimMathx.jsign(dx), -a.face)
	a.x = SimWrap.wrap(d.x + s * float(ct.offset))
	a.y = DirWater.held(S, a, SimMathx.jmax(d.y, SimFighter.floorFor(S, a, a.x, 0.0)))
	a.rush = null
	a.vx = 0.0
	a.vy = 0.0


## Beat "dodge": the evasive defender gets behind the attacker. With a contact block and side "cross" it is a physical
## step-around (teleporting is on hold): two short moves, over the attacker (under it at the ceiling) and down behind
## it at its height. The beat gives its length (dur), how far over it passes (rise) and where it ends (off). Otherwise
## it is the old blink.
static func opDodge(S: SimState, ex, _args) -> void:
	var A = ex.A
	var D = ex.D
	SimFx.afterimage(S, D)
	if _args != null and String(_args.get("side", "")) == "cross" and not DirData.contact().is_empty():
		var far: float = -SimDamage.jor(SimMathx.jsign(SimWrap.sdx(A.x, D.x)), A.face)   # the side D ends on, from A
		var leg: float = float(_args.dur) * 0.5
		var rise: float = float(_args.rise)
		var over: bool = A.y + rise <= SimConst.CEILING or A.y - rise < WorldWater.floorAt(S, A.x) + BODY_H
		var r := SimState.Rush.new()
		r.px = SimWrap.wrap(A.x + far * DODGE_PAST)
		r.py = A.y + (rise if over else -rise)
		var fl: float = WorldWater.floorAt(S, r.px, D.z)
		if over and r.py <= fl and fl > WorldTerrain.groundY(S, r.px, D.z) + 0.001:
			r.py = fl + 1.0   # on a lake's floor the hop over him rises out of the water: his own move, never the floor lifting him (floorlift_check)
		r.end = S.T + leg
		D.rush = r
		D.vx = 0.0
		D.vy = 0.0
		DirExchange.schedule(ex, ex.t + leg, "dodgeLand", {"far": far, "dur": leg, "off": float(_args.off)})
		SimFx.rush(S, D, A, S.tick + int(leg * 2.0 / SimConst.DT))
		return
	D.x = SimWrap.wrap(A.x - A.face * DODGE_OFF)
	D.y = DirWater.held(S, D, SimMathx.jmax(SimFighter.floorFor(S, D, D.x, 0.0), A.y + S.rng.range_(-30.0, 70.0)))
	D.vx = 0.0
	D.vy = 0.0
	SimFx.ring(S, D.x, D.y + 34.0, 500.0, "#9fe0ff", 0.3, 8.0)


## The attacker's arrival side (interrupts.json arrival): a human who holds the stick up or down as he presses comes in
## over (or under) the rival and lands on the far side, in two moves like the dodge's step-around. True when it took
## the approach. Only the exchange's first move, and only with a contact block.
static func approachOver(S: SimState, ex, a) -> bool:
	var A = ex.A
	var D = ex.D
	if A.ai != null or not A.act.v2 or ex.t > SimConst.DT * 1.5 or ex.combo > 1.0 or DirData.contact().is_empty():
		return false
	var ar: Dictionary = DirInterrupt.data().get("arrival", {})
	if ar.is_empty() or absf(A.input.my) <= float(ar.tiltDead):
		return false
	var far: float = -SimDamage.jor(SimMathx.jsign(SimWrap.sdx(D.x, A.x)), -A.face)   # the far side of the rival, from where he is now
	var rise: float = float(ar.riseBh) * BODY_H
	var over: bool = A.input.my > 0.0 or D.y - rise < WorldWater.floorAt(S, D.x) + BODY_H
	var leg: float = float(a.dur) * float(ar.overShare)
	var r := SimState.Rush.new()
	r.px = SimWrap.wrap(D.x + far * DODGE_PAST)
	r.py = D.y + (rise if over else -rise)
	r.end = S.T + leg
	A.rush = r
	DirExchange.schedule(ex, ex.t + leg, "rushLand", {"far": far, "dur": float(a.dur) - leg, "off": a.off})
	SimFx.rush(S, A, D, S.tick + int(float(a.dur) / SimConst.DT))
	return true


## The approach's second move after coming in over the rival: down on the far side, at its height.
static func opRushLand(S: SimState, ex, args) -> void:
	if ex.A.state == "launched" or ex.A.state == "down":
		return
	var r := SimState.Rush.new()
	r.tgt = ex.D
	r.off = float(args.far) * maxf(float(args.off), float(DirData.contact().minSeparation))
	r.end = S.T + float(args.dur)
	ex.A.rush = r


## The step-around's second move: down behind the attacker, at its height.
static func opDodgeLand(S: SimState, ex, args) -> void:
	var r := SimState.Rush.new()
	r.tgt = ex.A
	r.off = float(args.far) * float(args.off)
	r.end = S.T + float(args.dur)
	ex.D.rush = r
	SimFx.ring(S, ex.D.x, ex.D.y + 34.0, 500.0, "#9fe0ff", 0.3, 8.0)


## Beat "guardBreak": the defensive guard shatters.
static func opGuardBreak(S: SimState, ex, _args) -> void:
	var D = ex.D
	if ex.cancel:
		return
	D.ki = SimMathx.jmax(0.0, D.ki - 25.0)
	SimFx.banner(S, "GUARD BREAK", "#ffd45a", 0.8)
	SimFx.shake(S, 12.0, D.x)


static func clashWave(S: SimState, ex) -> void:
	var A = ex.A
	var D = ex.D
	SimFx.clashDraw(S, A, D)
	var mx: float = SimWrap.wrap(A.x + SimWrap.sdx(A.x, D.x) / 2.0)
	var my: float = (A.y + D.y) / 2.0 + 34.0
	SimFx.ring(S, mx, my, 1400.0, "#ffffff", 0.6, 20.0)
	SimFx.ring(S, mx, my, 800.0, "#ffd45a", 0.8, 10.0)
	SimFx.spark(S, mx, my, 30, "#fff3c0", 900.0)
	A.vx = -A.face * 900.0
	D.vx = A.face * 900.0
	SimDamage.hit(S, ex, A, D, 18.0, {"ignoreStance": true, "stop": 0.1})
	SimDamage.hit(S, ex, D, A, 18.0, {"ignoreStance": true, "stop": 0.02})
	var tier: float = SimMathx.jmax(A.tier, D.tier)
	if my < WorldTerrain.groundY(S, mx) + 200.0 * SimConst.WS:
		WorldCrater.dig(S, mx, WorldCrater.clashEnergy(tier), A, "impact")
	WorldStructures.damageArea(S, mx, my, (160.0 + tier * 40.0) * SimConst.WS, 110.0 + tier * 80.0, A)
	SimFx.banner(S, "CLASH", "#ffffff", 0.7)
	SimFx.shake(S, 18.0, mx)


const BREAK_LAUNCH_AT: float = 0.1   # the break launch follows the breaking strike after this
const BREAK_FORCE: float = 2400.0    # ... with this template force (the planner scales long hauls)


static func strike(S: SimState, ex, a, d, dmg: float, o = null) -> void:
	if o == null:
		o = {}
	if ex.cancel or S.game.ko != null:
		return
	a.face = SimDamage.jor(SimMathx.jsign(SimWrap.sdx(a.x, d.x)), a.face)
	var pb: Dictionary = DirData.parryBlock()
	var early: float = float(pb.bufferTicks) / DirData.TICKS_PER_SEC if not pb.is_empty() else 0.0
	var armed: bool = ex.windowStart >= 0.0
	var winStart: float = ex.windowStart
	if a == ex.A and o.has("class"):
		ex.windowStart = -1.0   # step 2b: the window serves the attacker's first strike after a wind beat, and no later one
	if o.get("perfect", false):
		DirBrawl.noteTouch(S, ex, a, d)   # blocked: it touched
		DirInterrupt.perfectBlock(S, ex, a, d, o)   # step 3: the timed guard press landed in this strike's window
		return
	if a == ex.A and not o.get("noParry", false) and armed and d.lastAtkT >= winStart - early and not DirInterrupt.on():
		ex.cancel = true
		ex.loser = S.fighters.find(a)
		if pb.is_empty():
			# parity: the code's reward
			SimDamage.hit(S, ex, d, a, 18.0, {"ignoreStance": true, "stop": 0.12, "shake": 9.0})
			a.vx = -a.face * 520.0
			d.ki = SimMathx.jmin(100.0, d.ki + 8.0)
		else:
			# spaced: Controls' widths and Combat's rewards; a press in the last clean ticks before the strike is a clean parry
			var cleanT: float = float(pb.cleanTicks["heavy" if ex.kind == "heavy" else "light"]) / DirData.TICKS_PER_SEC
			var rw: Dictionary = pb.cleanReward if d.lastAtkT >= S.T - cleanT else pb.reward
			SimDamage.hit(S, ex, d, a, float(rw.damage), {"ignoreStance": true, "stop": float(rw.stopTicks) / DirData.TICKS_PER_SEC, "shake": 9.0})
			a.vx = -a.face * float(rw.pushback)
			d.ki = SimMathx.jmin(100.0, d.ki + float(rw.ki))
			SimFx.cue(S, d, String(rw.cue), "", "")
			# A parry ends the string (contact-spacing.md section 7): no strike, step-in or chain window runs after it,
			# and the exchange closes this tick. Only in the profiles with a parry block, so parity is unchanged.
			for b in ex.beats:
				b.done = true
			ex.ext = null
		SimFx.ring(S, a.x + a.face * 30.0, a.y + 34.0, 700.0, "#9fe0ff", 0.4, 10.0)
		SimFx.banner(S, "PARRY", "#9fe0ff", 0.8)
		SimEvents.feed(S, d.name + " PARRIES", "Timed the wind-up. Rest of the exchange cancelled.")
		SimFx.parry(S, d, a)
		return
	if (a.state == "launched" or a.state == "down") and not DirData.contact().is_empty():
		return   # a fighter in flight or down throws no blow (a blow scheduled before it was launched)
	if d.state == "launched" and DirHands.off(S, d):
		return   # a blow planned before it was sent finds it skidding: hands off
	if dmg > 0.0 and not o.get("placed", false):   # a brawl's blow places its own attacker, a closing step at most (DirBrawl.contact)
		_contact(S, a, d)
	if d.state == "launched" or d.state == "down":
		d.state = "locked"
		d.vx *= 0.1
		d.vy *= 0.1
	var brokenBefore: int = _broken(d)
	if dmg > 0.0:
		DirInterrupt.si(d, DirInterrupt.HIT_AT, S.tick)
		# Mashed lights do blur.strikeMul of a light each (section 13, rule 5): the blow of a light press that was mashed.
		var bl: Dictionary = DirLaunch.data().get("blur", {})
		if not bl.is_empty() and DirInterrupt.on():
			var pp: int = DirLaunch.phrase(S, ex, a)
			DirBlur.onBlow(S, a)   # a blur string's cadence counts from this blow
			if DirBlur.live(S, a) and ex.combo > 1.0:
				# Section 22: an on-beat blur strike lands clean at once (timedMul); off the beat it does strikeMul.
				dmg *= float(DirBlur.cfg().get("timedMul", 1.0)) if (pp >= 0 and ((pp >> 8) & 3) == DirAlchemy.TIMED) else float(bl.strikeMul)
			elif pp >= 0 and (pp & 1) == SimAct.LIGHT and ((pp >> 8) & 3) == DirAlchemy.MASHED:
				dmg *= float(bl.strikeMul)
			# Clean and hard (section 2): in the combo style a strike from a timed press does comboMul.
			var tm: Dictionary = DirRecipe.cfg().get("timing", {})
			if pp >= 0 and ((pp >> 8) & 3) == DirAlchemy.TIMED and tm.has("comboMul") and DirRecipe.style(S, a) == "combo":
				dmg *= float(tm.comboMul)
			# Section 22: flow adds damage, dmgPer for each point, on every strike of his.
			dmg *= 1.0 + float(DirRecipe.cfg().get("flow", {}).get("dmgPer", 0.0)) * float(a.act.flow)
	SimDamage.hit(S, ex, a, d, dmg, o)
	if dmg > 0.0:
		DirBrawl.noteTouch(S, ex, a, d)   # it hit or was guarded: it touched (grabCharge's hold count)
	if bool(o.get("jolt", false)) and dmg > 0.0 and (ex.sD if d == ex.D else ex.sA) != 1.0:
		DirSwing.atBlow(S, a, d, 0.3)   # a heavy that landed: the world jolts round it (game-design.md section 10)
	if dmg > 0.0 and DirBlast.minesOn() and not S.shots.is_empty():
		SimShots.tripNear(S, d.x, d.y + SimShots.chest, float(DirBlast.data().mine.blowR), "blow", S.fighters.find(a))   # a blow on a mine sets it off in the striker's face
	if dmg > 0.0 and not o.get("ignoreStance", false) and (ex.sD if d == ex.D else ex.sA) == 1.0:
		DirInterrupt.onBlock(S, ex, d)   # a normal block: the reversal's window
	elif dmg > 0.0:
		DirInterrupt.si(a, DirInterrupt.LANDED, DirInterrupt.gi(a, DirInterrupt.LANDED) + 1)   # a landed strike: the earned launch counts them
		DirInterrupt.si(d, DirInterrupt.TAKEN, DirInterrupt.gi(d, DirInterrupt.TAKEN) + 1)
	d.vx += a.face * SimDamage.jor(o.get("kb", 0.0), 220.0)
	if _broken(d) > brokenBefore and not DirExchange.finisherPlanned(ex):
		_breakChapter(S, ex, a, d)


## Regions of f at the broken stage.
static func _broken(f) -> int:
	var n: int = 0
	for st in f.stage:
		if st == 3:
			n += 1
	return n


## Breaks are chapters (spec-wounds.md §1): the strike that breaks a region ends the exchange with a break launch, long
## by rule (the planner's long-haul candidates only). The exchange's own pending launches and chain window are dropped.
static func _breakChapter(S: SimState, ex, a, d) -> void:
	# With a contact block the break ends the string: every pending beat is dropped, not only the launches and the
	# window. A leftover step-in used to drag the launched fighter back, and a leftover blow hit it from far off.
	var all: bool = not DirData.contact().is_empty()
	for b in ex.beats:
		if not b.done and (all or b.op == "launch" or b.op == "window"):
			if b.op == "strike" and b.args != null and bool(b.args.get("double", false)):
				continue   # the other blow of a double hit lands on this tick too, whatever this one broke (DirBrawl.contact)
			b.done = true
	ex.ext = null
	DirExchange.schedule(ex, ex.t + BREAK_LAUNCH_AT, "breakLaunch", {"w": "A" if a == ex.A else "D", "force": BREAK_FORCE})


## A knock-back is a decisive exchange (agency-pass.md section 13, rule 1): being driven back means he lost it. It
## counts for the brink's set-up and the finisher as a launch does. The kind is the exchange's own clause when it has
## one (a clash won, a guard break, a charge interrupt), and otherwise knockback.
static func _knockDecisive(S: SimState, ex, att, tgt, setup: String = "") -> void:
	var why: String = "knockback"
	if ex.tag.begins_with("HEAVY CLASH"):
		why = "clash"
	elif ex.tag == "GUARD BREAK":
		why = "guard_break"
	elif ex.tag == "CHARGE INTERRUPT":
		why = "interrupt"
	DirExchange.decisive(S, ex, att, tgt, why, setup)


## longOnly: a break or finisher launch, chosen among the long-haul candidates only (no "no launch").
## args (the launch beat's own): "ends" and "sends" are Combat's hooks (alchemist-content.md): a piece that ends "level"
## never sends the rival away, and "sends" keeps only the launch candidates in that direction.
## A launch beat's share: the caller's, the launcher's by its power, or its template's.
static func _powerShare(ex, args, lpow: float, force: float) -> float:
	var key: String = String(args.get("share", "")) if args != null else ""
	if key != "":
		return SimPower.share(key)
	if lpow >= 0.0:
		return SimPower.shareBetween("brawl.launchAnywhere", lpow)
	return SimPower.templateShare(String(ex.tpl), String(ex.kind), force)


## F6 (Game Design, grab-and-charges.md section 3, the flee rules): a caught pursuit's launch beat whose catch was decisive against
## the runner (SimFlee.caughtIsDecisive at the catch: his back turned, by flee.brink.caughtIsDecisive). DirData.planMelee marks it
## then, since a caught runner stops and his back turns round before the beat. Never marked with the rules off.
static func _runDown(args) -> bool:
	return args is Dictionary and bool(args.get("runDown", false))


static func launchBeat(S: SimState, ex, att, tgt, force: float, longOnly: bool = false, args = null) -> void:
	var authored: float = force   # what the move says, ahead of any multiplier: a share reads this
	if ex.cancel or S.game.ko != null:
		return
	var ends: String = String(args.get("ends", "")) if args != null else ""
	# forced (the brawl's launcher, and its heavy charged to full): a launch whatever was earned, and never a knock-back,
	# aimed by args.tilt as a stick aims one (1 up, then clockwise by eighths; 0 the planner's own pick).
	var forced: bool = args != null and bool(args.get("forced", false))
	var gate: Dictionary = DirLaunch.data().get("earned", {})
	var why: String = "the gate is off"
	if not longOnly and (gate.get("enabled", false) or ends == "level") and not DirData.contact().is_empty():
		# The earned launch (agency-pass.md section 3): not earned, a heavy gives the knock-back and a light leaves both
		# fighters in reach, so the brawl goes on.
		why = String(args.get("why", "forced")) if forced else (DirLaunch.earned(S, ex, att, tgt) if ends != "level" else "")
		if why == "" and _runDown(args):
			why = "run down"   # F6 (the flee rules): a caught pursuit of a turned back is decisive, whatever its launch's force reads
		if why == "":
			var heavy: bool = DirLaunch.heavyBlow(S, ex, att) and ends != "level"
			if heavy and DirBrawl.oneRule() and not forced:
				# one rule for B: a tapped heavy starting an exchange staggers, as in a brawl; it isn't a knock-back
				DirInterrupt.si(ex.A, DirInterrupt.LAST_END, DirInterrupt.END_STAY)
				SimFx.launchPlan(S, att, tgt, "", "STAY")
				tgt.stunTicks = maxi(tgt.stunTicks, int(DirBrawl.cfg().heavy.staggerTicks))
				SimEvents.feed(S, "STAGGERED", "a tapped heavy: one rule for B")
				return
			# A blur always closes (section 13): the light that follows enderAfter landed strikes is the blur's own ender,
			# a knock-back the player did not have to earn, at enderDist of the distance. Never a launch.
			var bl: Dictionary = DirLaunch.data().get("blur", {})
			var ender: bool = not heavy and ends != "level" and not bl.is_empty() and DirInterrupt.gi(att, DirInterrupt.LANDED) - 1 >= int(bl.enderAfter)
			var sent: bool = heavy or ender
			DirInterrupt.si(ex.A, DirInterrupt.LAST_END, DirInterrupt.END_KNOCK if sent else DirInterrupt.END_STAY)
			SimFx.launchPlan(S, att, tgt, "", "KNOCK BACK" if sent else "STAY")
			if sent:
				# The blur's full ender (section 22): at flow fullEnderFlow or more as it plays, it goes the full distance and is
				# a full set-up; below that it goes enderDist and is half of one.
				var perfect: bool = ender and att.act.flow >= int(DirBlur.cfg().get("fullEnderFlow", 99))
				DirLaunch.knock(S, att, tgt, 1.0 if heavy else (float(bl.get("perfectDist", 1.0)) if perfect else float(bl.enderDist)))
				if heavy:
					DirSwing.atBlow(S, att, tgt, 0.5)   # the world jolts round a heavy landing (game-design.md section 10)
				SimEvents.feed(S, "KNOCK BACK" if heavy else "BLUR ENDER", "a heavy, but no launch was earned" if heavy else ("at flow " + str(att.act.flow) + ": the pattern's closing blow and the full knock-back" if perfect else "the light after " + str(DirInterrupt.gi(att, DirInterrupt.LANDED) - 1) + " landed strikes: the blur closes with its own knock-back"))
				_knockDecisive(S, ex, att, tgt, "" if (heavy or perfect) else "blurPlain")   # a plain blur's ender is half a set-up (section 14.4); at flow fullEnderFlow it is a full one
			else:
				SimEvents.feed(S, "STAYS IN REACH", "a light: the brawl goes on")
			return
		force *= float(gate.get("forceMul", 1.0))
	# The stick picks the direction and the planner snaps to the most dramatic target near it (a human's press only).
	var pt: int = DirLaunch.phrase(S, ex, att) if (att.ai == null and not longOnly and not DirData.contact().is_empty()) else -1
	var tilt: int = int(args.get("tilt", 0)) if forced else ((pt >> 4) & 15 if pt >= 0 else 0)
	var lpow: float = float(args.get("power", -1.0)) if args != null else -1.0   # the brawl's launcher (launch anywhere); -1 for any other launch
	if S.powerOn:
		force = SimPower.speed(att, _powerShare(ex, args, lpow, authored))   # one energy model: the share Combat gave the move, of what he has
	if lpow >= 0.0:
		if not S.powerOn:
			force *= lpow
		if "launchPower" in tgt:
			tgt.launchPower = lpow * (DirBrawl.freshMul(S, tgt, 4) if DirBrawl.freshHurts() else 1.0)   # for World's building aim (when granted)
	DirRally.openNoDown(S, att, tgt, lpow, longOnly, tilt)   # 10-26 item 22(b): a rally's opening send is never down on a neutral stick
	var thrown: Array = DirLaunch.throwLine(S, att, tgt, tilt, args)   # (the stick's throw: read before the swing's plan turns the line. They meet the ground two ticks on, so it's the ground as it lies now)
	DirSwing.atLaunch(S, att, tgt, force, tilt)   # the swing is decided first, on one line; the plan runs on the line it ends on (brief 3: the stick held down keeps it here)
	var r: Dictionary = DirLaunch.chooseLaunch(S, att, tgt, force, longOnly, String(args.get("sends", "")) if args != null else "", tilt, forced or (gate.get("enabled", false) and not DirData.contact().is_empty()), lpow >= 0.0, args != null and bool(args.get("crater", false)), -1, false, 0.0, 1.0, thrown)
	DirRally.clearNoDown()
	DirSwing.atPlanned(S, r.best)
	var parts: PackedStringArray = []
	for k in r.top:
		parts.append(k.name + " " + SimMathx.jstr(SimMathx.jround(k.s)))
	if DirLaunch.biomeOn():
		# Biomes W3: every biome candidate offered prints its score with the top three, on the same line.
		var bp: PackedStringArray = []
		for k in r.all:
			if k.get("bio", false) and not r.top.has(k):
				bp.append(k.name + " " + SimMathx.jstr(SimMathx.jround(k.s)))
		if not bp.is_empty():
			parts.append("biome: " + ", ".join(bp))
	var all: PackedStringArray = []
	for k in r.all:
		all.append(k.name + ("#" + str(k.brunt.b) if k.has("brunt") else "") + " " + SimMathx.jstr(SimMathx.jround(k.s)))   # B2: which building
	SimFx.launchPlan(S, att, tgt, "|".join(all), r.best.name)
	if r.best.name == "KNOCK BACK":
		# Nothing scored above holding back: the strike knocks the target back instead of launching it.
		if "launchPower" in tgt:
			tgt.launchPower = 1.0   # no launch: no power carried
		DirInterrupt.si(ex.A, DirInterrupt.LAST_END, DirInterrupt.END_KNOCK)
		if DirData.contact().is_empty():
			DirLaunch.knockBack(S, att, tgt)   # the old profiles keep the shove
		else:
			DirLaunch.knock(S, att, tgt)
		DirSwing.atBlow(S, att, tgt, 0.5)
		SimEvents.feed(S, "KNOCK BACK", "  |  ".join(parts))
		if not DirData.contact().is_empty():
			_knockDecisive(S, ex, att, tgt)
		# In the old profiles a shove is decisive only when the exchange meets another clause: a heavy clash won, a
		# GUARD BREAK, or a CHARGE INTERRUPT (it stops a fill).
		elif _runDown(args):
			DirExchange.decisive(S, ex, att, tgt, "knockback")   # F6: run down with his back turned, the shove is decisive too
		elif ex.tag.begins_with("HEAVY CLASH") or ex.tag == "GUARD BREAK" or ex.tag == "CHARGE INTERRUPT":
			DirExchange.decisive(S, ex, att, tgt, "clash" if ex.tag.begins_with("HEAVY CLASH") else ("guard_break" if ex.tag == "GUARD BREAK" else "interrupt"))
		return
	# With launch anywhere every launch marks its kind on the fighter it sends; the launcher's send is x its freshness, as planned.
	var lkind: int = DirBrawl.kindOfSend(r.best)
	var kf: float = 1.0
	if lpow >= 0.0:
		kf = DirBrawl.freshMul(S, tgt, lkind)
		force *= kf
		if "launchPower" in tgt:
			tgt.launchPower = lpow * (kf if DirBrawl.freshHurts() else 1.0)   # for the building ladder and the flight's recovery (Simulation's and World's, when granted)
	DirCamIntent.launch(S, att, tgt, r.best)   # the camera-intent feed: the send's plan (render-only)
	if S.brakeOn and tgt.brk != null:   # the air brake's air sense: the marks of this kind already on him (SimBrake spends them)
		tgt.brk.marks = DirBrawl.freshMarks(S, tgt, lkind)
	DirLaunch.doLaunch(S, att, tgt, r.best, force, longOnly)
	if lpow >= 0.0:
		DirBrawl.paySend(tgt, lpow * kf)   # 9a: a launcher's send pays on its journey (after the send: its launch number)
	DirRally.onSend(S, att, tgt, (lpow * kf) if lpow >= 0.0 else -1.0, args, r.best)   # 23d 6: a full send opens a rally
	DirBrawl.powerCue(S, att, tgt, lkind, (lpow * kf) if lpow >= 0.0 else 1.0)
	holdSend(S, longOnly or (args != null and bool(args.get("decisive", false))), (lpow * kf) if lpow >= 0.0 else 1.0)   # hit-stop by weight: the send holds a launch's stop
	DirCamIntent.launched(S, tgt)   # the camera-intent feed: with the launch curve, the touchdown is the curve's
	DirCalm.atSend(S, att, tgt, r.best)   # the calm-moment turn: the moment after this landing is coming, so World is asked now
	DirSwing.atSend(S, att, tgt, r.best)   # the swing starts as the hit-stop ends, and rests before contact
	DirBrawl.markKind(S, tgt, lkind)
	# The showcase (section 2): a string's ender launched at flow showcaseAt is the showcase ender. The cue is the panel's;
	# Combat's showcase rows and the extra impact wear wait for their data and for a wear hook on a launch.
	if not longOnly and (why.begins_with("the ender of a string") or why == "a heavy with the stick, landing clean") and att.act.flow >= int(DirRecipe.cfg().get("flow", {}).get("showcaseAt", 99)):
		SimFx.cue(S, att, "showcase_ender", "", "")
		SimEvents.feed(S, att.name + " SHOWCASE ENDER", ("a string's ender" if why.begins_with("the ender") else "a lone heavy") + " at flow " + str(att.act.flow))
	if r.best.has("p") and r.best.p.get("building", false):
		SimFx.hazardTelegraph(S, tgt, "brunt", r.best.p.t, r.best.p.x)
	S.dirS.lastLaunch2 = S.dirS.lastLaunch
	S.dirS.lastLaunch = r.best.name
	DirInterrupt.si(ex.A, DirInterrupt.LAST_END, DirInterrupt.END_LAUNCH)
	SimEvents.feed(S, "LAUNCH: " + r.best.name + (" (earned: " + why + ")" if gate.get("enabled", false) and not longOnly else ""), "  |  ".join(parts))
	DirExchange.decisive(S, ex, att, tgt, "launch", "", args != null and bool(args.get("own", false)))   # own: a blow by hand held to full (DirBrawl._send)
