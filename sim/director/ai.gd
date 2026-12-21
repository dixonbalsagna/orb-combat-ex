class_name DirAI
## Opponent AI (Encounter Systems): born as the twin of ai.js (pickW, aiInput); since ADR 0006 it has its own tempo and
## fight-location rules (balance-targets.md section 10): a slower attack cadence, the hero's lure toward empty land
## instead of the sea, fighters who stay at the surface unless hiding, and escape cover that prefers forest and ridge.
## Timers count down by the fixed DT.


static var roamLedForTests: int = 0   # tests only (plain_fight_check): ticks the roam led a computer's input; the check resets it


## True while f is the defender of a signature whose outcome is still to be decided at its fire beat (step 2b).
static func _beamTell(S: SimState, f) -> bool:
	var ex = S.dirS.ex
	return ex != null and ex.kind == "sig" and ex.D == f and ex.branch == "" and DirData.beamAtFire()


## Index drawn with probability proportional to its weight. One draw from S.rng.
static func pickW(S: SimState, w: Array) -> int:
	var s: float = 0.0
	for v in w:
		s += v
	var r: float = S.rng.next() * s
	for k in range(w.size()):
		r -= w[k]
		if r <= 0.0:
			return k
	return 0


## The AI's holds of a ready step (hero-forms.md section 4b, re-ruled 2026-10-18): with forms on and steps of its own,
## it takes a ready step at its first break unless it holds on purpose, for its level's forms.holdS seconds at most of
## the step held, and only while each of its level's conditions holds: its rival's tier above its own (forms.whenAbove),
## its coil under forms.coilUnder, and no region of its own battered (forms.untilBattered). Then it releases at the next
## break. Off with forms off, and for a fighter without steps.
static func _formHold(S: SimState, f, o) -> bool:
	if not S.formsOn or f.form == null or not SimForms.has(S, f):
		return false
	var fh: Dictionary = lv().get("forms", {})
	var most: float = float(fh.get("holdS", 0.0)) * DirData.TICKS_PER_SEC
	if most <= 0.0 or float(f.form.holdT) >= most:
		return false
	if bool(fh.get("whenAbove", false)) and not (o.tier > f.tier):
		return false   # it holds only while its rival is above it
	if fh.has("coilUnder") and f.form.coil >= float(fh.coilUnder):
		return false   # ... until its coil reaches this
	if bool(fh.get("untilBattered", false)):
		for r in [SimWounds.HEAD, SimWounds.CORE, SimWounds.ARMS, SimWounds.LEGS]:
			if SimWounds.battered(f, r):
				return false   # ... or a region of its own is battered
	return true


static func aiInput(S: SimState, f) -> void:
	var o = SimRoster.opp(S, f)
	var i: SimIntent = f.input
	var a = f.ai
	# I2b: the AI writes the v2 record. Its stance choice lives in a.st, and the held states below stand for it, so the
	# director reads the AI's stance through the same path as a player's (SimAct.stance). A ready form is taken at once,
	# unless it holds one on purpose (forms: _formHold).
	f.act.v2 = true
	i.mode = 0   # the physical family, unless this tick's press is a blast (below)
	if DirHorde.aiInput(S, f, i):
		return   # the horde: the pack's own play, and an empty seat presses nothing
	if DirOutside.aiAnswer(S, f, i):
		return   # 2v2: a beam of the other fight has it first on its line: it dodges
	if DirBeamSpace.aiStepOut(S, f, i):
		return   # the beam trial (M3): a beam coming at it, and it steps out
	if DirShotDodge.aiSidestep(S, f, i):
		return   # ballistic shots: a seeker coming at it, and it sidesteps with LT (ai.json levels dashOut)
	if DirOutside.aiRescue(S, f, i):
		return   # 2v2: its partner in the other fight is on the brink: it comes
	if DirBeamMove.aiHolding(S, f, i):
		return   # its beam's hold (the stick beam's own move): it charges, then lets go
	if DirBeamSpace.aiWaits(S, f, i):
		return   # the beam trial: the signature it couldn't start (in a brawl, say) starts its hold now
	if f.act.formReady and not _formHold(S, f, o):
		i.transform = true
	if DirBrawl.inBrawl(S, f):
		DirBrawl.aiInput(S, f)   # in a brawl it chooses at its beats, not on the stance timer
		return
	if DirZip.zipping(f):
		DirZip.aiZipping(S, f, i)   # its own zip: LT stays down, and the stick is its exit
		return
	if DirBrawl.aiSeesOut(S, f, i):
		return   # a charge on its way at it, and its answer has its input
	# The stance numbers are data (ai.json stance); the constants below stand in when the block is missing.
	var stn: Dictionary = skill().get("stance", {})
	var cir: Dictionary = stn.get("circle", {})
	var circleR: float = float(cir.get("r", CIRCLE_R))
	var circleX: float = float(cir.get("x", CIRCLE_X))
	var circleY: float = float(cir.get("y", CIRCLE_Y))
	var circleRate: float = float(cir.get("rate", CIRCLE_RATE))
	var swayRate: float = float(stn.get("swayRate", SWAY_RATE))
	var d: float = SimWrap.sdx(f.x, o.x)
	var dist: float = absf(d)
	# Since S2 the AI reads its wounds, not an HP bar: 1 fresh, 0 on the brink (SimWounds.vitality).
	var hpF: float = SimWounds.vitality(f)
	a.t -= SimConst.DT
	# The attack timer runs only between exchanges and is held at the stance minimum during one, so the cadence is
	# breathing room after a release.
	if S.dirS.ex == null and DirBands.who(S) < 0:
		a.atk -= SimConst.DT
		# No lull over about 10 s: GAP_URGE seconds after the last exchange, attack within GAP_SOON. The clock is the
		# exchange's (exT), not the last press: a press at a launched target is refused but still stamps lastAtkT, which
		# held the urge off through long flights (S3b: 18 of the 25 gaps over 10 s in 200 matches).
		if S.T - SimMathx.jmax(f.exT, o.exT) > urgeAfter(o) and a.atk > GAP_SOON:   # (brink-hunt: sooner with its rival on the brink, at once when he's open)
			a.atk = GAP_SOON
	else:
		a.atk = SimMathx.jmax(a.atk, CAD_MIN[int(a.st)])
	if a.st == 3.0 and not huntOf(o).is_empty() and o.brinkOpen:
		a.t = 0.0   # brink-hunt: its rival is open and the escape stance never attacks: it picks again now, and not that (below)
	if a.t <= 0.0:
		var rp: Array = stn.get("repick", [0.7, 1.6])
		a.t = S.rng.range_(float(rp[0]), float(rp[1]))
		var wp: Dictionary = stn.get("press", {})
		var wg: Dictionary = stn.get("guard", {})
		var we: Dictionary = stn.get("escape", {})
		var w: Array = [float(wp.get("fresh", 2.4)) if hpF > float(wp.get("hurtBelow", 0.35)) else float(wp.get("hurt", 1.0)), float(wg.get("hurt", 1.6)) if hpF < float(wg.get("hurtBelow", 0.55)) else float(wg.get("fresh", 0.7)), float(stn.get("evade", 1.2)), escapeHurt(S, f, we) if hpF < float(we.get("hurtBelow", 0.3)) else (float(we.get("lowKi", 1.2)) if f.ki < float(we.get("lowKiBelow", 25.0)) else float(we.get("rest", 0.25)))]
		# Step 3: against a rival that has opened three exchanges running with one weight, the AI guards more (its level's weight): the guard, the perfect
		# block and the punish window are the answers to a masher.
		if DirInterrupt.on() and DirInterrupt.gi(o, DirInterrupt.WEIGHT_RUN) >= 3:
			w[1] += float(lv().guardRepeat)
		# brink-hunt (Game Design, wave1-balance-read.md section 6 item 1): its rival on the brink, it presses: its level's brinkHunt.press in
		# place of its fresh or hurt weight. With him open it never picks the escape stance, which never attacks.
		var hunt: Dictionary = huntOf(o)
		if not hunt.is_empty():
			w[0] = float(hunt.get("press", w[0]))
			if o.brinkOpen:
				w[3] = 0.0
		# Open, it has dropped its guard (spec-wounds.md section 1b, the set-up: a visible stagger and a dropped guard): stance.guard.open in
		# place of its hurt or fresh weight.
		if f.brinkOpen and wg.has("open"):
			w[1] = float(wg.open)
		if o.hidden:
			w = [3.0, 0.3, 0.3, 0.1]
		# Stay in cover only while cover still heals: ki, or a battered region still fading (broken ones never do).
		if f.hidden and f.canHide and (f.ki < 85.0 or _healing(f)):
			w = [0.0, 0.0, 0.0, 1.0]
		if f.state == "free":
			a.st = float(pickW(S, w))
	# A charge is a held button: the AI keeps its button down while its taunt or its approach lasts.
	var hold: int = DirInterrupt.gi(f, DirInterrupt.AI_HOLD)
	if hold > 0:
		if DirBands.taunting(f) or DirBands.pending(f):
			i.lightHeld = hold == 1
			i.heavyHeld = hold == 2
		else:
			DirInterrupt.si(f, DirInterrupt.AI_HOLD, 0)
	# The rival is coming, or taunting (DirBands): the answer the AI chose, once its reaction time is up. It guards,
	# dodges, or presses to meet him.
	var bf: int = DirBury.aiFollow(S, f, o) if f.state == "free" else 0
	if bf != 0:
		i.heavy = true   # the free blow on a buried rival, at its level's rate: the dive, or the charged shot when the dive cannot land in time
		if bf == DirBury.BLAST:
			i.mode = 1
	if S.tick < DirInterrupt.gi(f, DirInterrupt.BAR_GUARD):
		a.st = 1.0   # a barrage is building on it: it guards until those bolts have left the window (DirBlast._barrage)
	var ans: int = DirBands.aiAnswer(f, o) if f.state == "free" else DirBands.R_NONE
	if ans == DirBands.R_GUARD:
		a.st = 1.0
	elif ans == DirBands.R_DODGE:
		a.st = 2.0
	elif ans == DirBands.R_LIGHT:
		i.light = true
	elif ans == DirBands.R_HEAVY:
		i.heavy = true
	# A zip is coming (DirZip): the answer the AI drew when it saw the tell.
	var za: int = DirZip.aiAnswer(S, f, o) if f.state == "free" else 0
	if za == 1:
		a.st = 1.0
	elif za == 2:
		a.st = 2.0
	elif za == 3:
		i.light = true
	elif za == 4:
		i.heavy = true
	elif za == 5:
		i.sig = true   # B with no stance held: the heavy, a flight strike's counter
	if f.state == "free" and (DirRecoil.aiPress(S, f) == 1 or DirWallKick.aiPress(S, f) == 1):
		i.light = true   # its counter-rush out of a recoil flip (DirRecoil), or its rush blow off a wall kick (DirWallKick)
	if a.st == 3.0 and DirRally.noEscape(S, f):
		a.st = 0.0   # 10-26 item 22(d): no Escape for the attacker while his rally runs, nor for its body while sent
	var st: float = a.st
	# The held states for the chosen stance: Guard holds guard; Dodge re-taps the dodge before its window lapses; Escape
	# sprints (and moves away, below); Press holds nothing. They are written in every state, so a downed AI keeps its guard.
	if st == 1.0:
		i.guard = true
	elif st == 2.0:
		# Never inside a melee exchange: there a dodge is the cancel (step 3). During a beam's tell it is the Dodge answer.
		i.dodge = (S.dirS.ex == null or _beamTell(S, f)) and S.tick - f.act.dodgeTick >= SimAct.dodgeWindow - 1 and DirBeamPlay.aiMayDodge(S, f)
	elif st == 3.0:
		i.sprint = true
		if _beamTell(S, f):
			i.mx = -SimMathx.jsign(d) if d != 0.0 else 1.0   # still sprinting away at the fire beat: the ESCAPE gamble
	var bd: float = DirBeamPlay.aiDir(S, f)
	if bd != 0.0:
		i.mx = bd   # the stick it holds as a beam reaches it: the look of its perfect block, or the wade
	var free: bool = f.state == "free" or f.state == "charging"
	if not free:
		return
	# Location (DirLocation.roam): the hero leads fights away from people and on from a biome it has overstayed; the villain
	# prowls toward towns at high tiers. A DEFENSIVE fighter low on ki charges first (the lure used to starve it of ki).
	var wantsCharge: bool = st == 1.0 and f.ki < 55.0 and dist > 350.0
	# The roam yields while the opponent is out of lock: a hunter sweeps for it (below) and never leads the fight away from
	# a target it has lost (QA: the roam ran before the hunt, so a roaming hunter did not search). It yields on the brink too
	# (Game Design, wave1-balance-read.md section 6 item 2): at the end a hurt hero fights where he stands, as F6 reads the brink,
	# with the flee rules on or off; led away with the dash held, his turned back opened him at once.
	var lure: float = 0.0
	if not DirPlainFight.on():   # the plain fight: no roam (rulings-2026-12-18.md section 1)
		lure = DirLocation.roam(S, f) if st != 3.0 and not wantsCharge and not o.hidden and DirBands.who(S) < 0 and not f.brink else 0.0
	var sea: bool = WorldTerrain.seaAt(S, f.x)
	var top: float = WorldWater.seaTop(S, f.x) if sea else 0.0   # the water's surface: 0 over the sea, a lake's own
	if lure != 0.0:
		roamLedForTests += 1
		i.mx = lure
		i.dash = true
		i.my = 1.0 if sea and f.y < top + SURFACE_Y else 0.0
	elif st == 0.0 and o.hidden and o.lastSeen != null:
		# Hunt: sweep random offsets around the last known position, re-rolled every 1.2 to 2.4 s.
		a.sT -= SimConst.DT
		if a.sT <= 0.0:
			a.sT = S.rng.range_(1.2, 2.4)
			a.sOff = S.rng.range_(-1700.0, 1700.0)
			SimFx.searching(S, f, o, o.lastSeen.x + a.sOff, "sweep")
		var tx: float = o.lastSeen.x + a.sOff
		var sd: float = SimWrap.sdx(f.x, tx)
		i.mx = SimMathx.jsign(sd) if absf(sd) > 60.0 else 0.0
		i.dash = absf(sd) > 1500.0
		# Sweep low over land; over the sea, sweep at the surface rather than diving.
		i.my = -1.0 if not sea else (1.0 if f.y < top + SURFACE_Y else 0.0)
	elif st == 0.0 and dist <= circleR:
		# In reach an AGGRESSIVE fighter never halts (dynamic feel): it circles the opponent on an ellipse, weaving,
		# until its attack beat. The two slots circle half a turn apart. No draws.
		var ph: float = S.T * circleRate + (3.14159265358979 if f == S.fighters[1] else 0.0)
		var cx: float = SimWrap.sdx(f.x, o.x + circleX * SimDetMath.sin(ph))
		var cy: float = SimMathx.jmax(o.y, top + SURFACE_Y) if sea else o.y
		cy = cy + circleY * SimDetMath.cos(ph) - f.y
		i.mx = SimMathx.jsign(cx) if absf(cx) > 20.0 else 0.0
		i.my = SimMathx.jsign(cy) if absf(cy) > 20.0 else 0.0
	elif st == 0.0:
		i.mx = SimMathx.jsign(d) if dist > 130.0 else 0.0
		i.dash = dist > 700.0
		# Close in on the opponent's height, but not below the surface: underwater is for hiding, not fighting.
		var ty: float = SimMathx.jmax(o.y, top + SURFACE_Y) if sea else o.y
		var dy: float = ty - f.y
		i.my = SimMathx.jsign(dy) if absf(dy) > 40.0 else 0.0
	elif st == 1.0:
		# DEFENSIVE holds its ground, but in reach it sways (a small step back and in, and a bob) rather than freezing.
		i.mx = 0.0
		if dist <= circleR:
			var sw: float = SimDetMath.sin(S.T * swayRate + (1.5707963267949 if f == S.fighters[1] else 0.0))
			i.mx = -0.5 * SimMathx.jsign(d) if sw > 0.3 else (0.5 * SimMathx.jsign(d) if sw < -0.3 else 0.0)
			i.my = 0.35 if SimDetMath.cos(S.T * swayRate) > 0.0 else -0.35
		if sea and f.y < 0.0:
			i.my = 1.0
		if f.ki < 55.0 and dist > 350.0:
			i.charge = true
	elif st == 2.0:
		i.mx = -SimMathx.jsign(d) if dist < float(stn.get("evadeBackoff", 500.0)) else SimMathx.jsign(d) * 0.5
		i.my = 1.0 if sea and f.y < 0.0 else SimDetMath.sin(S.T * 1.7 + f.x * 0.01)
	else:
		# Escape: head for cover (forest and ridge preferred over water, away from the opponent), then sink into it.
		var c = chooseCover(f.x, d)
		if c != null and absf(c.off) > 60.0:
			i.mx = SimMathx.jsign(c.off)
			i.dash = absf(c.off) > 300.0
			if sea and f.y < 0.0:
				i.my = 1.0
		else:
			i.mx = 0.0
			var g: float = WorldTerrain.groundY(S, f.x)
			if c != null and c.b == "ocean":
				i.my = -1.0 if f.y > -110.0 else 0.0
			else:
				i.my = -1.0 if f.y > g + 20.0 else 0.0
		# Escape is sprinting away from the opponent (ADR 0008). A cover run that stands still or heads toward the opponent
		# would read as Press, so the AI backs away instead: without the dash, which sent it so far that attacks became
		# long pursuits and matches ran about 40 s longer.
		if not f.canHide and i.mx * SimMathx.jsign(d) > -SimAct.awayDead:
			i.mx = -SimMathx.jsign(d) if d != 0.0 else 1.0
			i.dash = false
	# Underwater and not hiding there: dash for the surface (underwater is a hiding state, not a place to fight).
	if sea and f.y < top and i.my > 0.0:
		i.dash = true
	if st == 3.0 or not DirChase.steer(S, f, o, i):   # 7c: its chase of a launch it threw (not in Escape): the zip's rush, which the cap doesn't hold
		_capApproach(S, f, o, i)   # 4d: at a human, its free-flight approach is held near Camera's whip limit
	DirWalls.steer(S, f, i)   # the walls (ADR 0015): a building ahead in its way, approach or retreat, is climbed and crossed (sim/director/walls.gd)
	# A hunter sometimes swings blind at the last-seen spot (it pays the lock-lost cost: 2 ki and a 0.5 s cooldown).
	# A beat is not spent on a press the director would refuse (the cooldown, or a target in the air): it waits.
	var ready: bool = S.dirS.cool <= 0.0 and o.state != "launched" and o.state != "locked" and DirBands.who(S) < 0 and not DirBands.taunting(o)
	var blind: bool = a.atk <= 0.0 and ready and o.hidden and st == 0.0 and S.dirS.ex == null and S.rng.next() < BLIND_SWING
	if S.dirS.ex == null and DirBands.who(S) < 0 and sigDue(S, f, o):
		if not DirBeamMove.aiStart(S, f, i) and not DirBeamSpace.aiLater(S, f):   # (the stick beam's own move: a hold, as a player's; the trial: never the old beam)
			i.sig = true   # its first beam, on time: no beat of its own holds it back
			i.stanceMask |= 4
	elif a.atk <= 0.0 and ready and (not o.hidden or blind) and st != 3.0 and S.dirS.ex == null:
		# Each attack beat either attacks or holds (repositions, charges): holding fills the downtime between exchanges.
		var r: float = S.rng.next()
		var pa: float = P_ATTACK[int(st)]
		# No lull over about 10 s: GAP_URGE seconds after the last exchange, attack beats stop holding.
		if S.T - SimMathx.jmax(f.exT, o.exT) > urgeAfter(o):
			pa = 1.0
		if r < pa:
			var q: float = r / pa
			var sigPick: float = sigPickFor(S, f, o)
			var sigNow: bool = SimFighter.sigFree(f) or sigDue(S, f, o) or (f.ki >= 50.0 and q < sigPick and S.T >= f.sigReadyT)   # the signature cooldown (fighter.json sigCooldown); the AI takes its last stand
			if sigNow and not DirBeamMove.aiStart(S, f, i):   # (the stick beam's own move: a hold, as a player's)
				if DirBeamSpace.aiLater(S, f):
					sigNow = false   # the trial: never the old beam; its hold waits till it can start (aiWaits), and this beat is a blow
				else:
					i.sig = true
					i.stanceMask |= 4   # the charging stance: with no stance held, B is the heavy
			if sigNow:
				pass
			elif q < sigPick + (1.0 - sigPick) * (maxf(HEAVY_SHARE, float(lv().breakGuard)) if DirInterrupt.on() and DirInterrupt.gi(o, DirInterrupt.GUARDED) >= 2 else HEAVY_SHARE):
				i.heavy = true   # step 3: a rival that only guards gets the guard-breaker (a heavy) at the level's rate
			else:
				i.light = true
			if (i.light or i.heavy) and DirBlast.on() and DirBands.band(f, o) != DirBands.CLOSE and not DirBands.taunting(o) and S.rng.next() < float(lv().get("blastShare", 0.0)):
				i.mode = 1   # it fires instead: a volley of bolts for a light, a charged shot for a heavy (DirBlast)
			# Against a shooter (DirBrawl.shooter) it comes in with the approach a bolt does not stop, at its level's rate: the
			# heavy lunge from the mid band, the heavy charge from the far band.
			var vsHeavy: bool = (i.light or i.heavy) and DirBands.band(f, o) != DirBands.CLOSE and not DirBands.taunting(o) and DirBrawl.shooter(S, f, o) and S.rng.next() < float(lv().get("vsShooter", {}).get("heavyApproachShare", 0.0))
			if vsHeavy:
				i.heavy = true
				i.light = false
				i.mode = 0
			# In the mid band it zips at its level's rate (DirZip.aiUse): LT with X or Y, as a player presses it.
			if not vsHeavy and (i.light or i.heavy) and DirBands.band(f, o) == DirBands.MID and not DirBands.taunting(o):
				DirZip.aiUse(S, f, o, i)
			if not vsHeavy and (i.light or i.heavy) and DirBlast.minesOn() and DirBands.band(f, o) == DirBands.FAR and f.ki >= float(skill().get("mineMinKi", 40.0)) and S.rng.next() < float(lv().get("mineShare", 0.0)):
				i.light = false
				i.heavy = false
				i.mode = 1
				i.context = true   # a mine where it stands, in place of this beat's attack (DirBlast.layMine)
			elif (i.light or i.heavy) and DirBands.farOn() and DirBands.band(f, o) == DirBands.FAR and not DirBands.taunting(o):
				var u: float = S.rng.next()
				var ft: float = float(lv().get("farTaunt", 0.0)) if (not DirBands.tauntSpent(f) and not vsHeavy) else 0.0
				var urge: bool = S.T - SimMathx.jmax(f.exT, o.exT) > urgeAfter(o)   # no lull: after a long gap it always goes
				if u < ft and not urge:
					pass   # a tap: the taunt
				elif urge or u < ft + float(lv().get("farCharge", 1.0)):
					if i.heavy and not vsHeavy and S.rng.next() >= float(lv().get("farHeavy", 1.0)) * float(lv().get("earnerUse", 1.0)):   # a heavy charge is an earner too
						i.heavy = false   # the heavy charge is slow and committed: more often it charges light
						i.light = true
					DirInterrupt.si(f, DirInterrupt.AI_HOLD, 2 if i.heavy else 1)   # it holds the button: the charge
					i.lightHeld = i.light
					i.heavyHeld = i.heavy
				else:
					i.light = false   # it holds this beat
					i.heavy = false
			# The gravity well (Game Design 2026-12-02, the snap's miss rate): it doesn't snap at a rival flying flat out (faster than
			# ai.json snapFlee times his plain flight). It goes in with LT, the flight strike, when it can; else it follows him flat out.
			if (i.light or i.heavy) and DirBands.snapWould(S, f, o, i) and DirBands.fliesFlat(S, o):
				DirBands.aiNoSnap(S, f, o, i)
		# Attack cadence (dynamic feel): AGGRESSIVE every 0.5 to 1.2 s, DEFENSIVE 1.0 to 2.0 s, the others 0.8 to 1.6 s.
		# S2/S3b ran 1.2 to 2.5, 2.0 to 3.6 and 1.6 to 3.0; the prototype 0.35 to 1.0, 1.2 to 2.5 and 0.9 to 1.8.
		a.atk = S.rng.range_(0.5, 1.2) if st == 0.0 else (S.rng.range_(1.0, 2.0) if st == 1.0 else S.rng.range_(0.8, 1.6))
	elif a.atk <= 0.0 and ready:
		a.atk = 0.3


## Called by the director as a melee attack starts against D, before it is planned: the AI defender's press (ai.json pressReact).
## No draw for a human, or in a stance that does not press.
static func react(S: SimState, D, state: String) -> void:
	if D.ai == null or (state != "free" and state != "charging"):
		return
	var p: float = skill().pressReact[int(D.ai.st)]
	if p > 0.0 and S.rng.next() < p:
		DirAlchemy.log(S, D, SimAct.LIGHT, D.act.mode)
		SimAct.push(D, SimAct.LIGHT, D.act.mode, 0, S.tick)


## True while hiding still mends a wound: a battered region above the hidden fade floor (spec-wounds.md §1 Recovery).
static func _healing(f) -> bool:
	for w in f.wear:
		if w > SimWounds.FADE_HIDDEN_FLOOR and w < SimWounds.STAGE_AT[2]:
			return true
	return false


# Tempo (balance-targets.md section 10).
## The AI's skill numbers (data/director/ai.json), read once: pressReact by stance (the chance it has an attack request
## in when attacked: its Press, stance-matrix.md §7.2), beamAnswer (the chance it answers a beam with its own signature when
## it can) and sigPick (the chance an attack is the signature when it can be). vsHuman: how it paces its beams against a human. They are the AI's inputs made by a number,
## as a player's are made by hand: the outcome still goes through the same rules.
const SKILL_PATH: String = "res://data/director/ai.json"
static var _skill = null
static var _skillOn = null   # with grabCharge on: the merge of ai.json's grabCharge.set
static var _skillOnOf = null
static var _skillText: String = ""


## Rulings-2026-10-19b 4d, with Camera's limit (docs/camera/whip-pan.md): flying at a human rival, the AI's free-flight
## speed is held at approachCap.speed by its stick's reach, so his view never whips after it. The traversal dash
## still carries it most of the way. At another AI the demo's camera rides the flight, so nothing is held
## (approachCap.vsHumanOnly). Off: nothing changes.
static func _capApproach(S: SimState, f, o, i: SimIntent) -> void:
	var c: Dictionary = skill().get("approachCap", {})
	if not bool(c.get("enabled", false)) or f.state != "free" or o == null:
		return
	if bool(c.get("vsHumanOnly", true)) and o.ai != null:
		return
	if i.mx * SimWrap.sdx(f.x, o.x) <= 0.0:
		return   # not flying at him
	var sp: float = SimFighter.flightSpeed(S, f, i.dash) * SimDetMath.hypot(i.mx, i.my * 0.85)
	var cap: float = float(c.get("speed", 4000.0))
	if sp > cap:
		i.mx *= cap / sp
		i.my *= cap / sp


static func skill() -> Dictionary:
	if _skill == null:
		_skillText = FileAccess.get_file_as_string(SKILL_PATH)
		var j = JSON.parse_string(_skillText)
		if j == null:
			push_error("DirAI: could not parse " + SKILL_PATH)
			j = {"pressReact": {}, "beamAnswer": 0.0, "sigPick": 0.0}
		var pr: Array = []
		for name in DirExchange.STN:
			pr.append(float(j.pressReact.get(name, 0.0)))
		_skill = {"pressReact": pr, "beamAnswer": float(j.beamAnswer), "sigPick": float(j.sigPick), "level": String(j.get("level", "medium")), "levels": j.get("levels", {}), "perfectBlock": j.get("perfectBlock", {}),
			"digInBy": j.get("digInBy", {}), "digInBoth": bool(j.get("digInBoth", false)), "digInMax": int(j.get("digInMax", -1)), "digInRestS": float(j.get("digInRestS", 0.0))}   # the brawl's dig-in keys (DirBrawl.aiInput)
		# Every other top-level key is carried as it is written, so no key of ai.json is dead (reactTicks, answerTicks,
		# mineMinKi, stance, beamLook, and whatever comes after them).
		for jk in j.keys():
			if not _skill.has(jk):
				_skill[jk] = j[jk]
	if DirInterrupt.grabChargeOn():   # brief 1's switch: ai.json grabCharge.set merged in (DirInterrupt.data)
		if _skillOn == null or not is_same(_skillOnOf, _skill):
			_skillOn = (_skill as Dictionary).duplicate(true)
			DirInterrupt.applySet(_skillOn, _skill.get("grabCharge", {}).get("set", {}))
			_skillOnOf = _skill
		return _skillOn
	return _skill


## The AI's level for this run: "" follows ai.json's "level". A host or a test sets it before the match (step 4 makes it
## a per-slot setup key). It is part of the data hash, so a replay made at another level has another header.
static var level: String = ""


## The AI's beams against a human (ai.json vsHuman). Against another AI, or off, it's plain sigPick, and nothing else here draws or moves.
static func _vs(f, o) -> Dictionary:
	if f.ai == null or o.ai != null:
		return {}
	var c = skill().get("vsHuman", {})
	return c if c is Dictionary and bool(c.get("enabled", false)) else {}


## When the AI's first beam comes in this match, seeded.
static func _firstAt(S: SimState, c: Dictionary) -> float:
	return float(c.firstMin) + (float(c.firstMax) - float(c.firstMin)) * SimRng.keyed(int(S.game.seed), "ai.firstBeam", 0)


static func _fired(f) -> bool:
	return f.sigReadyT > 0.0


## This choice's chance of the signature: leaning toward a clash, and none before its first beam or inside the gap after its last.
static func sigPickFor(S: SimState, f, o) -> float:
	var c: Dictionary = _vs(f, o)
	if c.is_empty():
		return skill().sigPick
	if not _fired(f) or S.T - (f.sigReadyT - DirBeam.sigCooldown(f)) < float(c.gapSec):
		return 0.0
	return float(c.sigPick) * (float(c.kiHigh) if o.ki >= float(c.kiAt) else float(c.kiLow))


## Its first beam's time has come: when the human can pay, and at the latest at firstWait.
static func sigDue(S: SimState, f, o) -> bool:
	var c: Dictionary = _vs(f, o)
	if c.is_empty() or _fired(f) or f.ki < 45.0:
		return false
	return S.T >= _firstAt(S, c) and (o.ki >= float(c.kiAt) or S.T >= float(c.firstWait))


## The level's numbers (ai.json levels): beamAnswer, perfectBlockMul, guardRepeat, punish, reversal, breakGuard, riposte,
## burstAtLink.
static func lv() -> Dictionary:
	var sk: Dictionary = skill()
	return sk.levels[level if level != "" else sk.level]


## brink-hunt (Game Design, wave1-balance-read.md section 6 item 1, 2026-11-30): with its rival on the brink the computer moves in for the
## kill. Its level's brinkHunt {press, urge}: press, its press stance's weight in place of its fresh or hurt one; urge, the seconds since the
## last exchange after which its attack beats stop holding and come within GAP_SOON (GAP_URGE otherwise: the lull shortens). With him open
## (the set-up won) it goes straight for the finisher: no lull at all, and never the escape stance. {} when its rival isn't on the brink, or
## its level sets none.
static func huntOf(o) -> Dictionary:
	if o == null or not o.brink:
		return {}
	var h = lv().get("brinkHunt", null)
	return h if h is Dictionary else {}


## The lull before its attack beats stop holding: GAP_URGE; its rival on the brink, its level's brinkHunt.urge; open, none.
static func urgeAfter(o) -> float:
	var h: Dictionary = huntOf(o)
	if h.is_empty():
		return GAP_URGE
	return 0.0 if o.brinkOpen else float(h.get("urge", GAP_URGE))


## The escape stance's weight while it's hurt (stance.escape.hurt). On the brink with the flee rules on, its level's brinkEscape in its
## place (R1, Game Design's wave 1 balance read): a fighter on the brink fights for it, and running is a rare panic, likeliest on Easy.
static func escapeHurt(S: SimState, f, we: Dictionary) -> float:
	if S.fleeOn and f.brink and lv().has("brinkEscape"):
		return float(lv().brinkEscape)
	return float(we.get("hurt", 3.2))


## The data file's text, for DirData.dataHash() (the replay header). Not the level: DirData hashes once per process, so a level in it would be whichever the process's first match ran at; the
## level goes into SimReplay.dataHash(setup) by levelOf().
static func skillText() -> String:
	skill()
	return _skillText


## The level a match with this setup runs at, as the replay header names it: the setup's `aiLevel`, else the level a host or a tool set (`level`); "" for the data's own level (a Medium match
## is the match of no level at all) and for a level the data lacks.
static func levelOf(setup: Dictionary) -> String:
	var lvl: String = String(setup.aiLevel) if setup.has("aiLevel") else level
	var sk: Dictionary = skill()
	return "" if (lvl == String(sk.level) or not (sk.levels as Dictionary).has(lvl)) else lvl


const HEAVY_SHARE: float = 0.375                # of the other attacks, the share that are heavies (it was 0.3 of all)
const P_ATTACK: Array = [0.9, 0.8, 0.85, 0.5]    # chance an attack beat attacks, per stance (ESCAPE never attacks); S3b 0.43 to 0.52
const BLIND_SWING: float = 0.25                  # chance a hunting AGGRESSIVE attack beat swings at a target out of lock
const GAP_URGE: float = 6.0                      # seconds since the last exchange (either fighter's exT)
const GAP_SOON: float = 0.5                      # ... after which the next attack beat comes within this
const CAD_MIN: Array = [0.5, 1.0, 0.8, 0.8]      # attack-timer floor per stance while an exchange runs (the cadence minimums)
const CIRCLE_R: float = 260.0                   # in reach: AGGRESSIVE circles, DEFENSIVE sways (dynamic feel)
const CIRCLE_X: float = 120.0                   # the circle's half-width ...
const CIRCLE_Y: float = 70.0                    # ... and half-height, around the opponent
const CIRCLE_RATE: float = 2.4                  # radians per second (a turn in about 2.6 s)
const SWAY_RATE: float = 5.0                    # DEFENSIVE sway, radians per second

# Fight location (balance-targets.md section 10). Underwater is a hiding state, not a place to fight.
const SURFACE_Y: float = 150.0         # over the sea, fighters who are not hiding hold at or above this height
const COVER_OCEAN: float = 1500.0 * SimConst.PS      # cover cost: water counts as this much farther than forest or ridge
const COVER_PAST_OPP: float = 1200.0 * SimConst.PS   # cover cost: running toward and past the opponent
## Where ESCAPE heads: forest canopy and mountain ridges break line of sight (spec-wounds.md §1c). The sea does not.
const COVER_KINDS: Array = ["forest", "mountains"]
const COVER_REACH: float = 4000.0 * SimConst.PS   # cover farther than this is not considered
const COVER_EDGE: float = 100.0                  # stepping just inside a biome entered from its far end


## Escape cover: the nearest way into ocean, forest or mountains in each direction, out to COVER_REACH, costed by
## distance, plus COVER_OCEAN for water and COVER_PAST_OPP when the opponent is on the way. {"off", "b"} or null.
## d is the signed shortest-arc distance to the opponent. Computed from the biome table (static layout only).
static func chooseCover(x: float, d: float):
	var best = null
	var bestCost: float = 1e9
	var xw: float = SimWrap.wrap(x)
	var here: String = WorldBiomes.biomeAt(xw)
	for s in [1.0, -1.0]:
		for b in COVER_KINDS:
			var off: float = 1e9
			if here == b:
				off = 0.0
			else:
				for seg in WorldBiomes.SEG:
					if seg[2] == b:
						# Forward: to the segment's start. Backward: to just inside its end (the end is exclusive).
						var o: float = SimWrap.wrap(seg[0] - xw) if s > 0.0 else SimWrap.wrap(xw - seg[1]) + COVER_EDGE
						off = SimMathx.jmin(off, o)
			if off > COVER_REACH:
				continue
			var cost: float = off + (COVER_OCEAN if b == "ocean" else 0.0)
			if off > 60.0 and SimMathx.jsign(d) == s and absf(d) < off:
				cost += COVER_PAST_OPP
			if cost < bestCost:
				bestCost = cost
				best = {"off": s * off, "b": b}
	return best
