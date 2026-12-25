class_name SimDamage
## Damage model: the twin of damage.js (hurt, hit, ko). Hit options o are a Dictionary like the JS object literal
## (ignoreStance, big, stop, shake, kb, noParry); a missing key reads as JS undefined.

const STANCE_MUL: Array = [1.12, 0.38, 1.0, 1.25]
const SPARK_UP: float = 34.0   # a hit's spark is spawned this far above the struck fighter's feet; the render reads it to put a launcher's hand in the spark
## D1b: the meters' damage effects (menace's damage_mul, anguish's comeback and composure) are A.md, and the tier's
## damage step is A.ld (data/fighters/<id>/meters.json and ladder.json).


## JS `v || d` for a number: d when v is 0, -0 or NaN.
static func jor(v: float, d: float) -> float:
	return v if (v != 0.0 and v == v) else d


## fam: the wounds hit family (wounds.gd family()); kind, col and number describe the damage event. The defaults are a
## landing or collision: spread over the body, kind "impact", no damage number.
## Returns the region the damage wore, or -1.
## form: what kind of blow it was, for the mood (brawl, skill, or empty). block: what was blocked, for a guard hit's wear
## (SimWounds.BLOCK_HEAVY and the rest). named: the region a landed blow names (0 to 3), or -1 to draw it by the family.
## weight: the blow's weight for the event (light, medium, heavy), or empty.
static func hurt(S: SimState, f, amt: float, by, fam: String = "spread", kind: String = "impact", col: String = "", number: bool = false, form: String = "", block: int = 0, named: int = -1, weight: String = "") -> int:
	if S.formsOn:   # forms: patience and his guard's step gain on what reaches him; the coil counts what is traded
		amt = SimForms.taken(S, f, amt, fam)
		SimForms.traded(S, f, by, amt)
	# Since S2 hp is a readout only (the HUD bar): it floors at 0, and wounds and finishers decide the match.
	f.hp = f.hp - amt if SimWounds.HP_ENDS_MATCH else SimMathx.jmax(0.0, f.hp - amt)
	f.hurtT = S.T
	if f.turnDir != 0:   # a hit ends a climb up a wall (SimFighter.wallTurn drops it on his next step)
		f.turnV = -1.0
	if number:   # a hit (a blow or a shot, landed or blocked; not a landing or a collision): his second breath waits again
		f.breathT = S.T
	var region: int = -1
	if amt > 0.0:
		region = named if (named >= 0 and named < 4 and fam != "guard") else SimWounds.pickRegion(S, f, fam)
		if region >= 0 and region != SimWounds.CORE and SimFlee.backToCore and SimFlee.backHit(f, number, fam):
			region = SimWounds.CORE   # the flee rules (F7): a blow or shot in a turned back wears the core (the part's draw is still made)
	SimFx.damage(S, f, by, amt, SimWounds.REGIONS[region] if region >= 0 else "", kind, col, number, form, weight)
	if region >= 0:
		if fam == "guard":
			SimWounds.addGuardWear(S, f, amt, block)   # by what was blocked: a heavy blow, a light one, a bolt or a heavy shot
		elif SimFlee.backHit(f, number, fam):
			SimWounds.addWear(S, f, region, amt * SimFlee.backWearMul)   # ... at wounds.turnedBackWearMul
		else:
			SimWounds.addWear(S, f, region, amt)
	# The Wounds hook (wounds-plan.md S1/S2): the HP bar ends the match until Encounter's S2 flips HP_ENDS_MATCH; then
	# only a finisher can KO (spec-wounds.md §1, "The end").
	if SimWounds.HP_ENDS_MATCH and f.hp <= 0.0 and S.game.ko == null:
		ko(S, f, by if by != null else SimRoster.opp(S, f))
	return region


static func hit(S: SimState, ex, A, D, dmg: float, o = null) -> float:
	if S.hordeOn and (D.out or D.hd.phase == 7):
		return 0.0   # the horde: away or down, nothing lands on them, whatever threw it
	if o == null:
		o = {}
	var m: float = A.dmgMul * SimForms.damageMul(S, A)   # the tier's step (with forms: his own steps, by the coil's factor on his form)
	if A.hasMenace and not SimDir.plainFight():   # (plain_fight: a hit reads no meter, rulings-2026-12-18 section 1)
		m *= 1.0 + A.md.menaceDmgCap * (A.menace / 100.0)   # 0 in data since Orb's decision 6 (2026-11-13): the old meters change nothing (the code goes after Alpha)
	# Comeback (GD-B09; Orb's decision 6, 2026-11-13: a rule for every fighter, not his meter's): stronger the closer he is
	# to the brink (S2: wounds replace hp / maxhp). A fighter whose data names none has 0, and nothing changes for him.
	if A.md.comeback != 0.0:
		m *= 1.0 + A.md.comeback * SimDetMath.pow(1.0 - SimWounds.vitality(A), 2.0)
	# Composure (balance-targets.md section 9, S0 fallback): the hero hits harder while collateral has not rattled him.
	if A.hasAnguish and A.anguish < A.md.composureBelow and not SimDir.plainFight():
		m *= 1.0 + A.md.composureBonus
	m *= 1.0 + 0.12 * ((ex.combo if ex != null else 1.0) - 1.0)
	if A.ambush:
		m *= 1.5
	# S3b stage penalty (spec-wounds.md §1): the exchange attacker with broken arms deals x0.8 with heavies and signatures.
	if ex != null and A == ex.A and (ex.kind == "heavy" or ex.kind == "sig") and SimWounds.broken(A, SimWounds.ARMS):
		m *= A.wd.armsBrokenMul
	# Pitch A: a broken arm turns feral, so its lights hit harder.
	if ex != null and A == ex.A and ex.kind == "light" and SimWounds.broken(A, SimWounds.ARMS):
		m *= A.wd.armsBrokenLightMul
	# The third weight (brawl-second-pass.md section 2): a medium thrown with a broken arm has its own multiplier.
	if ex != null and A == ex.A and ex.kind == "medium" and SimWounds.broken(A, SimWounds.ARMS):
		m *= A.wd.armsBrokenMediumMul
	# S3b (R8): inside an exchange the stances are the ones frozen at requestAttack; outside, the live stance.
	var dStance: float = D.stance
	if ex != null and (D == ex.D or D == ex.A):
		dStance = ex.sD if D == ex.D else ex.sA
	var sm: float = 1.0
	if not o.get("ignoreStance", false):
		sm = STANCE_MUL[int(dStance)]
		# S3b stage penalty: battered arms weaken the guard (DEFENSIVE 0.38 becomes 0.55).
		if dStance == 1.0 and SimWounds.battered(D, SimWounds.ARMS):
			sm = D.wd.armsGuardMul
		# Pitch A: broken legs plant the fighter, so the guard is stronger.
		if dStance == 1.0 and SimWounds.broken(D, SimWounds.LEGS):
			sm *= D.wd.legsBrokenGuardScale
		if D.state == "charging":
			sm = 1.35
	var dd: float = dmg * m * sm
	if D.state == "charging":
		D.state = "free"
	if dStance == 1.0 and not o.get("ignoreStance", false):
		D.ki = SimMathx.jmax(0.0, D.ki - dd * 0.08)
	if not (S.hordeOn and A.out):   # (the horde: an away body is inert, so a shot of its own that lands after it left feeds it nothing)
		A.ki = SimMathx.jmin(100.0, A.ki + dd * 0.04)
	if not (S.hordeOn and D.hd.kind != 0):   # (the horde: a pack body's power stays at nothing, sim/core/horde.gd)
		D.power = SimMathx.jmin(100.0, D.power + dd * D.ld.taken)   # ladder.json takenPerDamage, dealtPerDamage: a hit feeds both ladders
	if not (S.hordeOn and (A.hd.kind != 0 or A.out)):
		A.power = SimMathx.jmin(100.0, A.power + dd * A.ld.dealt)
	SimFx.spark(S, D.x, D.y + SPARK_UP, 18 if o.get("big", false) else 9, "#fff3c0", 600.0, D.z)
	SimClock.hold(S, SimHitstop.forHit(S, o, jor(o.get("stop", 0.0), 0.05)) if S.hitstopOn else (SimHitstop.cutPassed(S, o, jor(o.get("stop", 0.0), 0.05), ex.kind if ex != null else "") if S.hsAny else jor(o.get("stop", 0.0), 0.05)), A, D)   # hit-stop by weight: the table's for o.weight
	SimFx.shake(S, jor(o.get("shake", 0.0), 6.0), D.x, D.z)
	var fam: String = SimWounds.family(ex, D, o, dStance)
	var kind: String = o.get("kind", "") if o.get("kind", "") != "" else ("guard" if fam == "guard" else ("beam" if ex != null and ex.kind == "sig" else ("heavy" if ex != null and ex.kind == "heavy" else ("medium" if ex != null and ex.kind == "medium" else "light"))))
	# The blow's form, for the mood: the director may name it (o.form: skill; brawl_light, brawl_medium or brawl_heavy
	# for a hit that is not a blow, such as a point-blank shot); a blow of a brawl is brawl. A blocked hit loses a named
	# weight: on a guard it feeds the mood nothing, as a blocked blow does.
	var form: String = String(o.get("form", "brawl" if (ex != null and ex.tpl == "brawl") else ""))
	if fam == "guard" and form.begins_with("brawl_"):
		form = ""
	# What was blocked, for the wear: a shot (kind blast) by its power, which the director's blast rules pass as o.shot
	# (a shot with none is taken as a heavy one); a blow by its exchange's kind.
	var block: int = SimWounds.BLOCK_HEAVY
	if kind == "blast":
		var sp = o.get("shot")
		block = SimWounds.BLOCK_SHOT if ((sp is float or sp is int) and float(sp) < SimWounds.SHOT_HEAVY) else SimWounds.BLOCK_SHOT_HEAVY
	elif ex != null and (ex.kind == "light" or ex.kind == "medium"):   # a blocked medium is worn as a blocked light
		block = SimWounds.BLOCK_LIGHT
	# A blow may name where it lands (o.region: head, core, arms or legs). A landed blow then wears that region, with no
	# draw; a blocked blow ignores it, and the block's rule decides.
	var named: int = SimWounds.REGIONS.find(String(o.get("region", ""))) if fam != "guard" else -1
	# The blow's weight, for the event: the exchange's kind, kept when the blow is guarded (the event's kind is then guard).
	var weight: String = ex.kind if (ex != null and (ex.kind == "light" or ex.kind == "medium" or ex.kind == "heavy")) else ""
	var st0: Array = D.stage.duplicate() if S.hitstopOn or S.hsAny else []
	var n0: int = S.out.fx.size()
	var region: int = hurt(S, D, dd, A, fam, kind, "#ffd45a" if o.get("ignoreStance", false) else "#ffffff", true, form, block, named, weight)
	if fam == "guard" and S.formsOn:
		SimForms.guarded(S, D, dmg * m)   # plain_fight: a blow he guards fills Witness by its damage unguarded (rulings-2026-12-18 section 6)
	if S.hitstopOn:
		SimHitstop.afterHit(S, D, st0)   # a blow that breaks a region holds decisive
	elif S.hsAny:
		SimHitstop.uncutAfter(S, A, D, st0, jor(o.get("stop", 0.0), 0.05))   # the budget on any table: a blow that breaks a region, or KOs, keeps its whole stop
	if n0 < S.out.fx.size() and S.out.fx[n0].type == "damage":   # view fields outside the hash (Animation): the hit-stop in force after this hit, and the hitter's tier
		S.out.fx[n0].stop = SimFx.stopTicks(SimClock.left(S), S.hs != null)   # whole ticks whenever the freeze budget's frozen() drops the residue
		S.out.fx[n0].tier = A.tier
	if kind == "heavy" and dd > 0.0:
		SimWounds.stagger(S, D)
	SimWounds.noteBlow(S, ex, A, D, region, kind, o)
	return dd


static func ko(S: SimState, D, A) -> void:
	if S.game.ko != null or S.hordeOn:   # (the horde: a pack body's fall and a seat going down are the run's own)
		return
	# One versus many: only a principal's KO ends the match. A guard's fall is the director's (he leaves the field, and
	# his place reopens after its cooldown). A principal felled by a guard's blow loses to the principal that guard
	# fights for.
	if not SimRoster.isPrincipal(S, D):
		return
	if not SimRoster.isPrincipal(S, A):
		A = S.fighters[1] if D == S.fighters[0] else S.fighters[0]
	S.game.ko = D
	S.game.koT = 0.0
	S.game.ts = 0.35
	if S.hitstopOn:
		SimHitstop.hold(S, "ko")   # hit-stop by weight: the KO holds the cap
	D.hp = 0.0
	var over: bool = SimCross.fallen(S, D) if S.stage != null and S.stage.cross else true   # 2v2: he's out, and the match ends only with his team
	SimFx.banner(S, ("K.O.  " + A.name + " WINS") if over else ("K.O.  " + D.name + " IS OUT"), "#ffd45a", 4.0)
	SimFx.ko(S, A, D, over, SimCross.winnersOf(S, A) if over else [])   # UI's card: the match over or not, and the winning team
	SimEvents.feed(S, ("K.O. — " + A.name + " wins") if over else ("K.O. — " + D.name + " is out"), "Structures lost " + SimMathx.jstr(S.world.structuresLost))
	if S.dirS.ex != null:
		SimDir.endEx(S, S.dirS.ex)
	A.state = "free" if A.state == "locked" else A.state
	if D.state != "launched":
		SimDir.doLaunch(S, A, D, {"ux": A.face * 0.9, "uy": 0.5}, SimPower.sendForce(S, A, 1800.0, "koFallback"))
