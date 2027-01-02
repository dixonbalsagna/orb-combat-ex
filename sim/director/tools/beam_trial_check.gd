extends SceneTree
## Brief 2 of the combat overhaul, the beam you can read (docs/ep/proposals/combat-overhaul-directive.md section 1, brief 2's acceptance),
## a TRIAL behind interrupts.json beamPlays.space.enabled (DirBeamSpace). Rows:
##   - the switch is on in main
##   - a fighter who never enters the beam takes nothing (and is told DODGED); one who stands in all of it takes today's hit to within 2%
##     and is launched along its line; one who leaves halfway takes between 40% and 75%; health falls on each tick he is inside
##   - two beams aimed within 15 degrees of each other always start a struggle and never pass through (gaps and angles)
##   - M2: two level beams at different heights, whose fronts pass each other, never start a struggle
##   - the struggle (Game Design's re-target, beam-physics.md): a script that only holds beats Easy at least 70 in 100 with at most 10 draws;
##     one that holds and flicks on every pulse (good, not sharp) wins at least 90 against Easy and beats only holding against Medium;
##     flooding presses does no better than holding; doing nothing wins none; the draws are reported; replays reproduce
##   - B1: the trial's slots sit after grab-charge's: a write of all of them leaves RT's window, the hold record and grab-charge's as they were
##   - M1 (S1 ruling 2 amended): a stage-2 beam let go in a brawl touches a rival standing still, every tick counts, and all of it launches;
##     a rival in a blow's stun is passed by the front, his ticks count from when he can act, and there is no launch; one who dashes out
##     the tick he can act takes only the ticks before it
##   - M3: the computer steps out of a beam coming at it, more often the higher its level
##   - grabCharge C5: a beam's touch ends a charge in place
##   - N1 (Game Design): firing back 15 ticks after beam_coming from 1,500, 3,000 and 4,000 starts a struggle each time (a lit beam is
##     met), at the middle plus power's head start (the point from the first tick; VFX draws the knot's slide), beam_meet keeping the
##     raw meeting place; holding alone then beats Easy at least 70 in 100; the
##     computer fires back at its level's aiFireBack and steps out of the rest at its level's dashOut (ai.json)
##   - N1 on the old fire-back (Game Design, 2026-11-28): the stick's fire-back at today's travelling beam starts at the middle plus
##     power's head start, answered early or late; holding alone then beats Easy at least 70 in 100
##   - struggle-balance (Game Design's wave 1 balance read, S1 to S5, and the rulings of 2026-11-30): the bigger beam starts ahead whatever ki is left,
##     a tier adds, capped at headMax, and a fire-back counts the higher of its own stage and its rival's (it never narrows); both holding, the point stays; the hold pushes on the count-in
##     (S3 withdrawn); a sliver lead at time-out detonates; the old struggle unchanged
##   - the face-button layout's steady push: a script that only holds X beats Easy as one holding the stick does; two holding at equal
##     power send struggle_hold "both" and the point stays
##   godot --headless --path . --script res://sim/director/tools/beam_trial_check.gd [-- --tries=100] [-- --ci]
## --ci is CI's size: 12 tries, the computer's rows 20 a level, the fire-back 12 tries, the brawl rows 3 seeds; every row as at full size.
## The beam in space is main's own beam since batch 2, and this check is what watches it. Its rows were measured in fights of two without the switches that came on with it, so those are
## held off here (_hold), each by its own pin. --played: no pins, every row in the state the data is in (to see what that state does; the bars were not set for it).
## Ends on the verdict line.

var fails: int = 0
var tries: int = 100
var m3Tries: int = 40   # the computer at a stage-2 beam, a level (--ci: 20)
var fbTries: int = 100   # the player's fire-back, over the three gaps (--ci: 12)
var bsSeeds: Array = [3, 5, 7, 9, 11]   # the computer's signature in a brawl (--ci: three)
var _ev: Array = []
var _played: bool = false   # --played


## The fights these rows were measured in: no walls, bodies that don't meet, no fleeing and no wells; a level shot, no plain fight, no charge in a grab, no kept target and no swing to a landmark.
func _hold() -> void:
	if _played:
		print("      --played: nothing held off; walls %s, meet %s, plain fight %s" % [SimDepth.walls(), SimMeet.enabled(), DirPlainFight.on()])
		return
	SimShots.ballisticOverride = 0
	DirPlainFight.setForce(0)
	DirInterrupt.setGrabChargeForce(0)
	DirInterrupt.data().target.enabled = false
	DirSwing.setLmForce(0)


## A match's setup with the same held off. The beam's stream goes with the beam in space, as it did: on with it, off with the old beam.
func _setup(more: Dictionary) -> Dictionary:
	if _played:
		return more
	return {"walls": false, "meet": false, "flee": false, "well": false, "beamSeg": DirBeamSpace.on()}.merged(more, true)


func ok(c: bool, what: String) -> void:
	if not c:
		fails += 1
	print(("ok    " if c else "FAIL  ") + what)


func _step(S: SimState, a, b) -> void:
	SimCore.step(S, [a, b])
	for e in S.out.fx:
		_ev.append([S.tick, String(e.type), String(e.kind), String(e.text) if "text" in e else "", int(e.actor) if "actor" in e else -1, int(e.attacker) if "attacker" in e else -1, int(e.victim) if "victim" in e else -1, float(e.amount) if "amount" in e else 0.0])
	S.out.fx.clear()
	S.out.feed.clear()


## The two in the air, gap apart (dy: the rival that much higher), free long enough to act; both scripted.
func _air(gap: float, dy: float = 0.0, seed: int = 11) -> SimState:
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed, {"p1": false, "p2": false}, _setup({"intro": false}))
	for f in S.fighters:
		f.ai = null
		f.act.v2 = true
		f.hp = 100000.0
		f.ki = 100.0
		f.tier = 4.0
		if "power" in f:
			f.power = 100.0
	var A = S.fighters[0]
	var D = S.fighters[1]
	for _k in range(5):
		_step(S, SimIntent.new(), SimIntent.new())
	A.y = WorldTerrain.groundY(S, A.x, A.z) + 600.0
	D.x = SimWrap.wrap(A.x + gap)
	D.y = A.y + dy
	for f in S.fighters:
		f.vx = 0.0
		f.vy = 0.0
	for _k in range(40):
		_step(S, SimIntent.new(), SimIntent.new())
		A.y = WorldTerrain.groundY(S, A.x, A.z) + 600.0
		D.y = A.y + dy
	_ev.clear()
	return S


## A stick beam's intent at tick t of its hold (holdT ticks, then released), aimed at the rival.
func _beam(S: SimState, f, o, t: int, holdT: int, level: bool = false) -> SimIntent:
	var a := SimIntent.new()
	a.rsDir = SimStrikeRead.RIGHT if SimWrap.sdx(f.x, o.x) >= 0.0 else SimStrikeRead.LEFT
	a.rsMask = DirStick.RB
	a.stanceMask = DirStick.RB
	a.rsAim = (0 if SimWrap.sdx(f.x, o.x) >= 0.0 else 16) if level else DirBeamSpace.sectorTo(S, f, o)
	if t == 0:
		a.rsStart = true
		a.rsHeld = true
	elif t < holdT:
		a.rsHeld = true
	elif t == holdT:
		a.rsRelease = true
	else:
		a = SimIntent.new()
	return a


## A fires a stage-`stage` beam at D; D stands, dashes up from the start, or dashes up `leaveAt` ticks after the front's touch.
func _shot(stage: int, gap: float, how: String, leaveAt: int = -1) -> Dictionary:
	var S: SimState = _air(gap)
	var A = S.fighters[0]
	var D = S.fighters[1]
	var holdT: int = int(DirBeamMove.cfg().stageTicks[stage - 1]) + 2
	var r := {"dmg": 0.0, "touch": -1, "fire": -1, "out": "", "ticks": [], "insideTicks": 0, "total": 0.0, "launched": false}
	var ref: SimState = _air(gap)
	var hpR: float = ref.fighters[1].hp
	SimDamage.hit(ref, null, ref.fighters[0], ref.fighters[1], DirBeamSpace._total(ref.fighters[0], false), {"kind": "beam", "ignoreStance": true, "stop": 0.14, "shake": 16.0, "big": true})
	r.total = hpR - ref.fighters[1].hp   # today's HIT for this pair, its blow's own scaling included
	SimCore.dispose(ref)
	var hp0: float = D.hp
	for t in range(holdT + 300):
		var d := SimIntent.new()
		var leave: bool = (how == "dashing" and int(r.fire) >= 0) or (how == "leave" and int(r.touch) >= 0 and S.tick >= int(r.touch) + leaveAt)
		if leave:
			d.my = 1.0
			d.dash = true
			d.sprint = true
		_step(S, _beam(S, A, D, t, holdT), d)
		for e in _ev:
			if e[1] == "cue" and e[2] == "beam_fire" and e[4] == 0 and int(r.fire) < 0:
				r.fire = e[0]
			elif e[1] == "cue" and e[2] == "beam_touch" and e[4] == 1 and int(r.touch) < 0:
				r.touch = e[0]
			elif e[1] == "cue" and e[2] == "beam_inside" and e[4] == 1:
				r.insideTicks = int(r.insideTicks) + 1
				(r.ticks as Array).append(e[0])
			elif e[1] == "beam_outcome" and e[4] == 0 and r.out == "":
				r.out = e[2]
			elif e[1] == "cue" and e[2] == "launch":
				r.launched = true
		_ev.clear()
		if D.state == "launched":
			r.launched = true   # read before the loop can end: the launch and the outcome come on the same tick
		if r.out != "" and t > holdT + 5:
			break
	r.dmg = hp0 - D.hp
	SimCore.dispose(S)
	return r


## Both fire a stage-`stage` beam at each other on the same tick, D dy higher: did a struggle start, and did either beam touch anyone?
func _meet(gap: float, dy: float, stage: int, level: bool = false) -> Dictionary:
	var S: SimState = _air(gap, dy)
	var A = S.fighters[0]
	var D = S.fighters[1]
	var holdT: int = int(DirBeamMove.cfg().stageTicks[stage - 1]) + 2
	var r := {"meet": false, "touch": false, "deg": 0.0}
	r.deg = absf(atan2(dy, gap)) * 180.0 / PI
	for t in range(holdT + 200):
		_step(S, _beam(S, A, D, t, holdT, level), _beam(S, D, A, t, holdT, level))
		for e in _ev:
			if e[1] == "cue" and e[2] == "beam_meet":
				r.meet = true
			elif e[1] == "cue" and (e[2] == "beam_touch" or e[2] == "beam_inside"):
				r.touch = true
		_ev.clear()
		if bool(r.meet) or (t > holdT + 120):
			break
	SimCore.dispose(S)
	return r


## A struggle from fronts meeting in the middle, the player (slot 0) scripted against the computer at the level: "hold" (the stick held
## toward him), "flood" (a flick toward every 4 ticks, never held), "none". Returns [the winner's slot, or -1 a draw, the end].
func _struggle(seed: int, script: String, level: String) -> Array:
	DirAI.level = level
	var S := SimCore.createSim()
	var su: Dictionary = {"intro": false, "v2": [true, true]}
	if script == "holdX":
		su["pushMode"] = ["face", "stick"]   # the player on the face-button layout (the setup names it, as a match does)
	SimCore.newMatch(S, seed, {"p1": false, "p2": true}, _setup(su))
	var A = S.fighters[0]
	var D = S.fighters[1]
	for f in S.fighters:
		f.hp = 100000.0
		f.ki = 100.0
	D.x = SimWrap.wrap(A.x + 1500.0)
	D.y = A.y
	for _k in range(5):
		_step(S, SimIntent.new(), null)
	_ev.clear()
	var ex = DirExchange.newEx(A, D, "sig")
	A.state = "locked"
	D.state = "locked"
	S.dirS.ex = ex
	S.dirS.exN += 1
	ex.n = S.dirS.exN
	DirBeamSpace.meetMid = 0.5
	DirBeam.startClash(S, ex, "", 0.0)
	DirBeamSpace.meetMid = -1.0
	var toward: int = SimStrikeRead.RIGHT if SimWrap.sdx(A.x, D.x) >= 0.0 else SimStrikeRead.LEFT
	var win: int = -2
	var how: String = ""
	var flick: Array = []
	for t in range(500):
		var a := SimIntent.new()
		a.rsDir = toward
		if script == "hold":
			a.rsStart = t == 0
			a.rsHeld = true
		elif script == "flood":
			a.rsStart = t % 4 == 0
			a.rsHeld = t % 4 == 0
		elif script == "holdX":
			a.light = t == 0
			a.lightHeld = true   # the face-button layout: X held is the steady push
		elif script == "pulse":
			a.rsStart = t == 0 or flick.has(S.tick + 1)
			a.rsHeld = true
		_step(S, a, null)
		for e in _ev:
			if e[1] == "cue" and e[2] == "beam_pulse" and e[4] == 0:
				flick.append(int(e[0]) + 4)   # a flick 4 ticks after the pulse: inside the good window, outside the sharp one
			if e[1] == "cue" and e[2] == "beam_end" and win == -2:
				win = int(e[4])
				how = e[3]
		_ev.clear()
		if win != -2:
			break
	SimCore.dispose(S)
	return [win if win != -2 else -3, how]


## Two players both holding the stick toward each other from the start, at equal power: the struggle_hold cues ("both") and where the point is.
func _bothHold() -> Dictionary:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 3, {"p1": false, "p2": false}, _setup({"intro": false, "v2": [true, true]}))
	var A = S.fighters[0]
	var D = S.fighters[1]
	for f in S.fighters:
		f.ai = null
		f.hp = 100000.0
		f.ki = 100.0
		f.tier = 1.0
	D.x = SimWrap.wrap(A.x + 1500.0)
	D.y = A.y
	for _k in range(5):
		_step(S, SimIntent.new(), SimIntent.new())
	_ev.clear()
	var ex = DirExchange.newEx(A, D, "sig")
	A.state = "locked"
	D.state = "locked"
	DirExchange.install(S, ex)
	DirBeamSpace.meetMid = 0.5
	DirBeam.startClash(S, ex, "", 0.0)
	DirBeamSpace.meetMid = -1.0
	var r := {"both": 0, "mids": [], "even": DirBeam._power(A) == DirBeam._power(D)}
	for t in range(300):
		var a := SimIntent.new()
		a.rsDir = SimStrikeRead.RIGHT if SimWrap.sdx(A.x, D.x) >= 0.0 else SimStrikeRead.LEFT
		a.rsStart = t == 0
		a.rsHeld = true
		var d := SimIntent.new()
		d.rsDir = SimStrikeRead.RIGHT if SimWrap.sdx(D.x, A.x) >= 0.0 else SimStrikeRead.LEFT
		d.rsStart = t == 0
		d.rsHeld = true
		_step(S, a, d)
		for e in _ev:
			if e[1] == "cue" and e[2] == "struggle_hold" and e[3] == "both":
				r.both = int(r.both) + 1
				(r.mids as Array).append(snappedf(float(S.game.clash.mid) if S.game.clash != null else -1.0, 0.001))
		_ev.clear()
		if S.game.clash == null:
			break
	SimCore.dispose(S)
	return r


## M1: the player starts a brawl with a light, then holds a stage-2 stick beam in reach and lets it go; the rival stands still. stun: the
## rival is put in a blow's stun that long at the release; dash: he dashes out the tick he can act. What he took, and how it ended.
func _brawlBeam(stun: int, dash: bool) -> Dictionary:
	var S: SimState = _air(float(DirData.contact().offset) + 20.0)
	var A = S.fighters[0]
	var D = S.fighters[1]
	var holdT: int = int(DirBeamMove.cfg().stageTicks[1]) + 2
	var r := {"brawl": false, "ended": -1, "fire": -1, "touch": false, "pass": false, "out": "", "ticks": [], "launched": false, "can": -1, "dashAt": -1}
	var hp0: float = D.hp
	var dashing: bool = false
	for t in range(240):
		var a: SimIntent = _beam(S, A, D, t - 2, holdT) if t >= 2 else SimIntent.new()
		a.light = t == 0
		var d := SimIntent.new()
		if t == 2 + holdT and stun > 0:
			D.stunTicks = stun
		if int(r.fire) >= 0 and int(r.can) < 0 and DirBeamSpace._canAct(S, D):
			r.can = S.tick + 1
			if dash:
				dashing = true
				r.dashAt = S.tick + 1
		if dashing:
			d.my = 1.0
			d.dash = true
			d.sprint = true
		_step(S, a, d)
		for e in _ev:
			if e[1] == "cue" and e[2] == "brawl_start":
				r.brawl = true
			elif e[1] == "cue" and e[2] == "brawl_end" and int(r.ended) < 0:
				r.ended = e[0]
			elif e[1] == "cue" and e[2] == "beam_fire" and e[4] == 0 and int(r.fire) < 0:
				r.fire = e[0]
			elif e[1] == "cue" and e[2] == "beam_touch" and e[4] == 1:
				r.touch = true
			elif e[1] == "cue" and e[2] == "beam_inside" and e[4] == 1:
				(r.ticks as Array).append(e[0])
			elif e[1] == "beam_outcome" and e[4] == 0:
				if e[2] == "PASS":
					r.pass = true
				elif r.out == "":
					r.out = e[2]
		_ev.clear()
		if D.state == "launched":
			r.launched = true
		if r.out != "" and t > 2 + holdT + 10:
			break
	r["dmg"] = hp0 - D.hp
	SimCore.dispose(S)
	return r


## M3: the player fires a stage-2 beam at a computer of the level from 1,500 units, the computer given its brain just before the release.
## [how the beam ended for it ("" for none: a struggle, the beam still out), whether it drew the step out].
func _aiShot(seed: int, level: String) -> Array:
	DirAI.level = level
	var S: SimState = _air(1500.0, 0.0, seed)
	var A = S.fighters[0]
	var D = S.fighters[1]
	var holdT: int = int(DirBeamMove.cfg().stageTicks[1]) + 2
	var out: String = ""
	var stepped: bool = false
	var backed: bool = false
	var across: bool = false
	var lateIn: bool = false
	for t in range(holdT + 200):
		if t == holdT + int(DirBeamPlay.frontCfg().releaseTell) - 1:
			D.ai = SimState.AiState.new()   # the computer from the fire's tick: the draw is made then
		_step(S, _beam(S, A, D, t, holdT), null if D.ai != null else SimIntent.new())
		stepped = stepped or (DirBeamSpace._g(D, DirBeamSpace.AW) & 1) == 1
		backed = backed or (DirBeamSpace._g(D, DirBeamSpace.AW) & 2) == 2
		if stepped and D.input != null and D.input.dash and S.beams.size() > 0 and not across:
			var bm = S.beams[S.beams.size() - 1]
			across = absf(D.input.mx * bm.ux + D.input.my * bm.uy) < 0.2   # its dash goes across the beam's line
		var stopped: bool = S.beams.size() > 0 and float(S.beams[S.beams.size() - 1].p) >= 1.0
		for e in _ev:
			if stepped and stopped and e[1] == "cue" and (e[2] == "beam_inside" or e[2] == "beam_touch") and e[4] == 1:
				lateIn = true   # back inside the lit beam after its front stopped
			if e[1] == "beam_outcome" and e[4] == 0 and out == "" and e[2] != "PASS":
				out = e[2]
			elif e[1] == "cue" and e[2] == "beam_meet" and out == "":
				out = "STRUGGLE"
		_ev.clear()
		if out != "" and t > holdT + 5:
			break
	SimCore.dispose(S)
	return [out, stepped, across, backed, lateIn]


## N1: A (the shooter, an Easy computer in the struggle) fires a stage-2 beam at D from `gap`; D starts a stick beam on the beam_coming
## warning and lets go 15 ticks after it, then only holds toward A. [the struggle started, the point after the count-in, D won, the start
## when it began, beam_meet's raw place].
func _fireBack(gap: float, seed: int) -> Array:
	DirAI.level = "easy"
	var S: SimState = _air(gap, 0.0, seed)
	var A = S.fighters[0]
	var D = S.fighters[1]
	for f in S.fighters:
		f.tier = 1.0
		if "power" in f:
			f.power = 0.0   # (the shared staging fills the power ladder; here neither has a form to take)
	var holdA: int = int(DirBeamMove.cfg().stageTicks[1]) + 2
	var warnAt: int = -1
	var relAt: int = -1
	var inClash: bool = false
	var start: float = -1.0
	var start0: float = -1.0
	var raw: float = -1.0
	var win: int = -2
	var pulses: int = 0
	for t in range(holdA + 500):
		var d := SimIntent.new()
		if warnAt >= 0 and not inClash:
			if relAt < 0 and t - warnAt >= 15 and DirBeamMove.stage(D) >= 1:
				relAt = t - warnAt   # let go at 15 ticks, or as its stage 1 comes if later (a front's hit-stop holds its clock)
			d = _beam(S, D, A, t - warnAt, relAt if relAt >= 0 else 1 << 20)
		if inClash:
			d.rsDir = SimStrikeRead.RIGHT if SimWrap.sdx(D.x, A.x) >= 0.0 else SimStrikeRead.LEFT
			d.rsHeld = true
		if t == holdA + 1:
			A.ai = SimState.AiState.new()
		_step(S, null if A.ai != null else _beam(S, A, D, t, holdA), d)
		for e in _ev:
			if e[1] == "cue" and e[2] == "beam_coming" and e[4] == 1 and warnAt < 0:
				warnAt = t + 1
			elif e[1] == "cue" and e[2] == "beam_meet":
				inClash = true
				raw = float(int(e[3])) / 100.0   # VFX's contract: the raw meeting place
				start0 = float(S.game.clash.mid) if S.game.clash != null else -1.0   # ... and Clash.mid already the start
			elif e[1] == "cue" and e[2] == "beam_pulse" and inClash:
				pulses += 1
				if pulses == int(DirBeamSpace.cfg().struggle.countIn) + 1 and start < 0.0 and S.game.clash != null:
					start = float(e[7])   # the point at the first pulse past the count-in, before its holds move it
			elif e[1] == "cue" and e[2] == "beam_end" and inClash and win == -2:
				win = int(e[4])
		_ev.clear()
		if win != -2:
			break
	SimCore.dispose(S)
	return [inClash, start, win == 1, start0, raw]


## N1 on the old fire-back: A (an Easy computer in the struggle) fires today's travelling signature beam at D from 9,000; D fires back
## with the stick (DirBeamPlay.fireBack, as RB and toward him does) `k` ticks after the beam's window opens, then only holds toward A.
## [the struggle started, its start (read from its record at once), D won, where the fronts met (the feed's "the fronts meet N% past the
## middle")].
func _oldFireBack(seed: int, k: int) -> Array:
	DirAI.level = "easy"
	var S: SimState = _air(9000.0, 0.0, seed)
	var A = S.fighters[0]
	var D = S.fighters[1]
	for f in S.fighters:
		f.tier = 1.0
		if "power" in f:
			f.power = 0.0
	var open: int = -1
	var inClash: bool = false
	var start: float = -1.0
	var met: float = -1.0
	var win: int = -2
	for t in range(800):
		var a := SimIntent.new()
		if t == 0:
			a.sig = true
			a.stanceMask = 4   # the charging stance: B is the signature
			a.powerPress = true
		if open >= 0 and not inClash and t == open + k:
			A.ai = SimState.AiState.new()   # A plays the struggle as Easy (its pulses are drawn at the struggle's start)
			inClash = DirBeamPlay.fireBack(S, D)
			if inClash:
				for bt in DirBrawl.exOf(S).beats:
					if bt.op == "clashResolve" and bt.args != null and bt.args.has("bs"):
						var st: Dictionary = bt.args.bs
						start = float(st.mid)
				var rx := RegEx.new()
				rx.compile("the fronts meet (\\d+)% past the middle")
				for fd in S.out.feed:
					var mm: RegExMatch = rx.search(String(fd.sub))
					if mm != null:
						met = 0.5 + float(mm.get_string(1)) / 100.0
		var d := SimIntent.new()
		if inClash:
			d.rsDir = SimStrikeRead.RIGHT if SimWrap.sdx(D.x, A.x) >= 0.0 else SimStrikeRead.LEFT
			d.rsHeld = true
		_step(S, null if A.ai != null else a, d)
		for e in _ev:
			if e[1] == "cue" and e[2] == "beam_window" and e[3] == "start" and open < 0:
				open = t
			elif e[1] == "cue" and e[2] == "beam_end" and inClash and win == -2:
				win = int(e[4])
		_ev.clear()
		if win != -2 or (open < 0 and t > 400):
			break
	SimCore.dispose(S)
	DirAI.level = ""
	return [inClash, start, win == 1, met, win]


## grabCharge C5: the player charges B in place at 8 bh (the switch on); the rival fires a stage-1 beam at him. Was the charge lost to it?
## The computer's signature in a brawl (Game Design, beam-physics.md, 2026-11-28): the player starts a brawl with a light and then stands;
## the computer (Medium), its signature free (a last stand), picks it at its first choice. With the trial on it marks it, fights on, and
## starts its trial hold once it's out of the brawl; with it off it presses the old point-blank signature.
## {brawl, ended: its first end, marked: the tick it marked its signature, hold: the tick its hold started, old and space: its beams by kind}
func _brawlSig(trial: bool, seed: int) -> Dictionary:
	DirBeamSpace.setForce(1 if trial else 0)
	DirBeamMove.setStickOnlyForce(-1 if trial else 0)   # (the control, the trial off, is the old point-blank beam: it exists only with stickOnly off; with it on the computer marks its signature and waits for its stick hold, as with the trial)
	DirAI.level = "medium"
	var S: SimState = _air(float(DirData.contact().offset) + 20.0, 0.0, seed)
	var D = S.fighters[1]
	D.ai = SimState.AiState.new()
	D.lastStandLeft = 600
	var r := {"brawl": false, "ended": -1, "marked": -1, "hold": -1, "old": 0, "space": 0}
	for t in range(900):
		var a := SimIntent.new()
		a.light = t == 0
		_step(S, a, null)
		if int(r.marked) < 0 and DirBeamSpace._g(D, DirBeamSpace.AI) != 0:
			r.marked = S.tick
		if int(r.hold) < 0 and DirBeamMove._g(D, DirBeamMove.M_AIT) != 0:
			r.hold = S.tick
		for e in _ev:
			if e[1] == "cue" and e[2] == "brawl_start":
				r.brawl = true
			elif e[1] == "cue" and e[2] == "brawl_end" and int(r.ended) < 0:
				r.ended = e[0]
			elif e[1] == "cue" and e[2] == "beam_fire" and e[4] == 1:
				if e[3] == "space":
					r.space = int(r.space) + 1
				else:
					r.old = int(r.old) + 1
		_ev.clear()
		if int(r.old) + int(r.space) > 0:
			break
	SimCore.dispose(S)
	DirBeamSpace.setForce(1)
	DirBeamMove.setStickOnlyForce(-1)
	return r


func _chargeBeam() -> bool:
	DirInterrupt.setGrabChargeForce(1)
	var S: SimState = _air(float(DirData.contact().offset) + 8.0 * DirInterrupt.BH)
	var A = S.fighters[0]
	var D = S.fighters[1]
	var holdT: int = int(DirBeamMove.cfg().stageTicks[0]) + 2
	var lost: bool = false
	for t in range(120):
		var a := SimIntent.new()
		a.sig = t == 0
		a.sigHeld = true
		SimCore.step(S, [a, _beam(S, D, A, t - 10, holdT) if t >= 10 else SimIntent.new()])
		for fd in S.out.feed:
			if String(fd.sub).contains("a beam's touch"):
				lost = true
		S.out.fx.clear()
		S.out.feed.clear()
	SimCore.dispose(S)
	DirInterrupt.setGrabChargeForce(-1 if _played else 0)
	return lost


## Struggle-balance (Game Design's wave 1 balance read, S1 to S5, under the trial's struggle): two players (no computer), from the middle (the
## fronts met at 0.5), their fired stages (DirBeamMove.fired), tiers and ki set. hold: "both", "A" or "none". {start, mids: the point after
## each pulse, how: the ending (beam_end), win: its winner, -1 none}.
func _sb(stA: int, stD: int, tierA: float, tierD: float, kiA: float, kiD: float, hold: String, answered: bool = false) -> Dictionary:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 3, {"p1": false, "p2": false}, _setup({"intro": false, "v2": [true, true]}))
	var A = S.fighters[0]
	var D = S.fighters[1]
	for f in S.fighters:
		f.ai = null
		f.hp = 100000.0
	D.x = SimWrap.wrap(A.x + 1500.0)
	D.y = A.y
	for _k in range(5):
		_step(S, SimIntent.new(), SimIntent.new())
	A.tier = tierA
	D.tier = tierD
	A.ki = kiA
	D.ki = kiD
	DirBeamMove._s(A, DirBeamMove.M_FIRED, stA)
	DirBeamMove._s(D, DirBeamMove.M_FIRED, stD)
	if answered:
		DirBeamSpace._s(D, DirBeamSpace.FB, 1)   # D's beam answered A's (a fire-back)
	_ev.clear()
	var ex = DirExchange.newEx(A, D, "sig")
	A.state = "locked"
	D.state = "locked"
	DirExchange.install(S, ex)
	DirBeamSpace.meetMid = 0.5
	DirBeam.startClash(S, ex, "", 0.0)
	DirBeamSpace.meetMid = -1.0
	var r := {"start": snappedf(float(S.game.clash.mid), 0.0001) if S.game.clash != null else -1.0, "mids": [], "how": "", "win": -2}
	for t in range(400):
		var a := SimIntent.new()
		var d := SimIntent.new()
		if hold == "both" or hold == "A":
			a.rsDir = SimStrikeRead.RIGHT if SimWrap.sdx(A.x, D.x) >= 0.0 else SimStrikeRead.LEFT
			a.rsStart = t == 0
			a.rsHeld = true
		if hold == "both":
			d.rsDir = SimStrikeRead.RIGHT if SimWrap.sdx(D.x, A.x) >= 0.0 else SimStrikeRead.LEFT
			d.rsStart = t == 0
			d.rsHeld = true
		_step(S, a, d)
		for e in _ev:
			if e[1] == "cue" and e[2] == "beam_pulse":
				(r.mids as Array).append(snappedf(float(S.game.clash.mid) if S.game.clash != null else -1.0, 0.0001))
			if e[1] == "cue" and e[2] == "beam_end" and int(r.win) == -2:
				r.win = int(e[4])
				r.how = e[3]
		_ev.clear()
		if int(r.win) != -2:
			break
	SimCore.dispose(S)
	return r


## The struggle-balance rows (S1 to S5) and the old struggle unchanged with the trial off.
func _sbRows() -> void:
	var bs: Dictionary = DirBeam._bs()
	var pw: Dictionary = bs.get("power", {})
	print("      struggle-balance keys: power %s, holdBoth %s, holdInCountIn %s, headMax %s, drawBand %s, headPerPoint %s" % [str(pw), str(bs.get("holdBoth")), str(bs.get("holdInCountIn")), str(bs.get("headMax")), str(bs.get("drawBand")), str(bs.get("headPerPoint"))])
	var hp: float = float(bs.headPerPoint)
	var hm: float = float(bs.headMax)
	# S1 and S4: the bigger beam starts ahead, whatever ki is left; a tier more adds; the head start is capped at headMax
	var big: Dictionary = _sb(3, 1, 1.0, 1.0, 10.0, 100.0, "none")
	var small: Dictionary = _sb(1, 3, 1.0, 1.0, 100.0, 10.0, "none")
	var tier2: Dictionary = _sb(1, 1, 2.0, 1.0, 50.0, 50.0, "none")
	var most: Dictionary = _sb(3, 1, 3.0, 1.0, 50.0, 50.0, "none")
	var noSt: Dictionary = _sb(0, 3, 1.0, 1.0, 50.0, 50.0, "none")
	var w1: float = 0.5 + minf(hm, 2.0 * float(pw.get("stage", 0.0)) * hp)
	var w2: float = 0.5 + minf(hm, float(pw.get("tier", 0.0)) * hp)
	print("      starts: stage 3 with 10 ki left against stage 1 with 100: %.4f (want %.4f); mirrored %.4f; a tier more at the same stage %.4f (want %.4f); tier 3 stage 3 against tier 1 stage 1 %.4f (headMax %.2f); no staged hold against stage 3 %.4f" % [float(big.start), w1, float(small.start), float(tier2.start), w2, float(most.start), hm, float(noSt.start)])
	ok(absf(float(big.start) - w1) < 0.0005 and absf(float(small.start) - (1.0 - w1)) < 0.0005 and absf(float(tier2.start) - w2) < 0.0005, "S1: power reads what was fired: the bigger beam starts ahead (%.3f) though it has less ki left, mirrored for the other side (%.3f), and a tier more adds (%.3f)" % [float(big.start), float(small.start), float(tier2.start)])
	ok(absf(float(most.start) - (0.5 + hm)) < 0.0005 and absf(float(noSt.start) - 0.5) < 0.0005, "S4 and S1: the head start is capped at headMax (%.3f), and a beam from no staged hold counts as stage %d (%.3f against a stage 3)" % [float(most.start), int(pw.get("noStage", 3)), float(noSt.start)])
	# Game Design's ruling (2026-11-30): a fire-back counts its rival's stage (power.fireBackMatches)
	var ans: Dictionary = _sb(3, 1, 1.0, 1.0, 50.0, 50.0, "none", true)
	var ansT: Dictionary = _sb(3, 1, 1.0, 2.0, 50.0, 50.0, "none", true)
	print("      a stage 1 answering a stage 3 (a fire-back): starts %.4f; a tier more on the answer: %.4f; the same beams met unanswered: %.4f" % [float(ans.start), float(ansT.start), float(big.start)])
	ok(bool(pw.get("fireBackMatches", false)) and absf(float(ans.start) - 0.5) < 0.0005 and absf(float(ansT.start) - (1.0 - w2)) < 0.0005, "a fire-back counts its rival's stage: a stage 1 answering a stage 3 starts level (%.3f), where the same beams met unanswered start at %.3f; its tier still counts (%.3f)" % [float(ans.start), float(big.start), float(ansT.start)])
	# Game Design's follow-up (2026-11-30, beam-physics.md width rule 5): a fire-back never narrows; it counts the higher of the two stages
	var big6: Dictionary = _sb(1, 6, 1.0, 1.0, 50.0, 50.0, "none", true)
	var un6: Dictionary = _sb(1, 6, 1.0, 1.0, 50.0, 50.0, "none")
	var big3: Dictionary = _sb(1, 3, 1.0, 1.0, 50.0, 50.0, "none", true)
	var un3: Dictionary = _sb(1, 3, 1.0, 1.0, 50.0, 50.0, "none")
	print("      a stage 6 answering a stage 1: starts %.4f (unanswered %.4f); a stage 3 answering a stage 1: %.4f (unanswered %.4f)" % [float(big6.start), float(un6.start), float(big3.start), float(un3.start)])
	ok(float(big6.start) < 0.5 and absf(float(big6.start) - float(un6.start)) < 0.0005 and float(big3.start) < 0.5 and absf(float(big3.start) - float(un3.start)) < 0.0005, "a fire-back never narrows: a stage 6 answering a stage 1 starts on the answer's side (%.3f), by the same head start as unanswered beams (%.3f); a stage 3 answering a stage 1 too (%.3f, %.3f)" % [float(big6.start), float(un6.start), float(big3.start), float(un3.start)])
	# S2: both holding, the point stays where power put it
	var both: Dictionary = _sb(3, 1, 1.0, 1.0, 50.0, 50.0, "both")
	var still: bool = (both.mids as Array).size() >= 6
	for m in both.mids:
		still = still and absf(float(m) - float(both.start)) < 0.0005
	print("      both holding, stage 3 against stage 1: start %.4f, after each pulse %s, ended %s (winner %d)" % [float(both.start), str(both.mids), both.how, int(both.win)])
	ok(still, "S2: both holding, the point stays where it started (%.3f, %d pulses): the bigger beam's power had its say at the start" % [float(both.start), (both.mids as Array).size()])
	# S3, withdrawn (Game Design, 2026-11-30: holdInCountIn true): the hold pushes on the count-in as before
	var one: Dictionary = _sb(2, 2, 1.0, 1.0, 50.0, 50.0, "A")
	var ci: int = int(bs.get("countIn", 0))
	var ms: Array = one.mids
	var inCi: bool = bool(bs.get("holdInCountIn", true))
	var s3: bool = ms.size() > ci + 1
	for k in range(mini(ms.size(), ci + 1)):
		s3 = s3 and absf(float(ms[k]) - (0.5 + float(bs.hold) * float((k + 1) if inCi else maxi(0, k - ci + 1)))) < 0.0005
	print("      one holding at equal power: after each pulse %s (count-in %d pulses)" % [str(ms), ci])
	ok(s3 and inCi, "S3 withdrawn (holdInCountIn true): one holding alone pushes %.2f a pulse from the first, the count-in's %d included, as before" % [float(bs.hold), ci])
	# S5: a sliver lead at time-out detonates; more than drawBand is decisive
	var sliverTier: float = 1.0 + 0.8 * float(bs.drawBand) / (float(bs.headPerPoint) * float(pw.get("tier", 10.0)))   # a lead of 0.8 of the band, from a share of a tier
	var sliver: Dictionary = _sb(2, 2, sliverTier, 1.0, 50.0, 50.0, "none")
	var clear: Dictionary = _sb(3, 1, 1.0, 1.0, 50.0, 50.0, "none")
	print("      nobody pushes: from %.4f it ends %s (winner %d); from %.4f it ends %s (winner %d); drawBand %.3f" % [float(sliver.start), sliver.how, int(sliver.win), float(clear.start), clear.how, int(clear.win), float(bs.drawBand)])
	ok(sliver.how == "detonate" and absf(float(sliver.start) - 0.5) <= float(bs.drawBand) and clear.how == "time" and int(clear.win) == 0, "S5: a sliver lead at time-out (%.3f, within drawBand %.2f) detonates, and nobody wins it; a lead past it (%.3f) is decisive on time" % [float(sliver.start), float(bs.drawBand), float(clear.start)])
	# F: the old struggle stays as it was with the trial off
	DirBeamSpace.setForce(0)
	var old: Dictionary = DirBeam._bs()
	var oldOk: bool = not old.has("power") and not old.has("holdBoth") and not old.has("holdInCountIn") and float(old.headMax) == float(DirInterrupt.data().beamStruggle.headMax) and float(old.drawBand) == float(DirInterrupt.data().beamStruggle.drawBand)
	DirBeamSpace.setForce(1)
	DirBeam._bsOn = null
	ok(oldOk, "the old struggle (the trial off) is unchanged: none of S1 to S3's keys, headMax %s and drawBand %s from beamStruggle" % [str(old.get("headMax")), str(old.get("drawBand"))])


func _init() -> void:
	# The old opening (window 9b): World's opening band (planet.json touchClear 2400, touchReach 3100) moves where the fight starts, and its
	# beams, struggles and brawls were measured at the fixed places of the old one,
	# so this check runs on the opening it was written on, as parity's rows do (touchClear 0, the planets made so far forgotten). This process only.
	WorldPin.oldOpening()
	var triesSet: bool = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tries="):
			tries = int(a.substr(8))
			triesSet = true
		elif a == "--played":
			_played = true
		elif a == "--ci":
			m3Tries = 20
			fbTries = 12
			bsSeeds = [3, 5, 7]
			if not triesSet:
				tries = 12
	SimInputData.load_and_apply()
	_hold()
	ok(bool(DirBeamPlay.data().get("space", {}).get("enabled", false)), "the switch is on in main (interrupts.json beamPlays.space.enabled true)")
	DirBeamSpace.setForce(1)
	# --- touch is damage
	var never: Dictionary = _shot(1, 4000.0, "dashing")
	var stand: Dictionary = _shot(3, 1500.0, "stands")
	var half: Dictionary = _shot(3, 1500.0, "leave", 25)
	print("      never in it: %.1f (%s); stands in it: %.1f of %.1f (%s, launched %s, inside %d ticks); leaves 25 ticks after the touch: %.1f (%s)" % [float(never.dmg), never.out, float(stand.dmg), float(stand.total), stand.out, str(stand.launched), int(stand.insideTicks), float(half.dmg), half.out])
	ok(float(never.dmg) == 0.0 and never.out == "DODGE", "a fighter who never enters the beam takes nothing, and is told DODGED (%.1f, %s)" % [float(never.dmg), never.out])
	ok(absf(float(stand.dmg) - float(stand.total)) <= 0.02 * float(stand.total) and stand.out == "HIT" and bool(stand.launched), "one who stands in all of it takes today's hit to within 2%% (%.1f of %.1f) and is launched (%s, launched %s)" % [float(stand.dmg), float(stand.total), stand.out, str(stand.launched)])
	ok(float(half.dmg) >= 0.4 * float(half.total) and float(half.dmg) <= 0.75 * float(half.total) and half.out == "PART" and not bool(half.launched), "one who leaves halfway takes between 40%% and 75%% (%.0f%%), keeps it and isn't launched (%s, launched %s)" % [100.0 * float(half.dmg) / maxf(1.0, float(half.total)), half.out, str(half.launched)])
	var tk: Array = stand.ticks
	var gapless: bool = tk.size() > 5
	for k in range(1, tk.size()):
		gapless = gapless and int(tk[k]) - int(tk[k - 1]) <= 1
	ok(gapless, "health falls on each tick he is inside (%d ticks in a row, after the front's touch)" % tk.size())
	# --- fronts that meet
	var meets: Array = []
	var allMeet: bool = true
	for gap in [1500.0, 3000.0, 4500.0]:
		for dy in [0.0, 0.12, -0.2]:
			var m: Dictionary = _meet(gap, gap * dy, 3)
			meets.append("%d at %.0f deg: %s" % [int(gap), float(m.deg), "meet" if bool(m.meet) else ("TOUCH" if bool(m.touch) else "none")])
			allMeet = allMeet and bool(m.meet) and not bool(m.touch)
	ok(allMeet, "two beams aimed within 15 degrees of each other always start a struggle and never pass through: %s" % ", ".join(meets))
	var lv: Dictionary = _meet(1500.0, 700.0, 3, true)
	ok(not bool(lv.meet), "M2: two level beams 700 apart, whose fronts pass each other, never start a struggle (meet %s)" % str(lv.meet))
	# --- the struggle
	var holdW: int = 0
	var floodW: int = 0
	var noneW: int = 0
	var pulseW: int = 0
	var draws: int = 0
	var pDraws: int = 0
	var mHold: int = 0
	var mPulse: int = 0
	var mDraws: Array = [0, 0]
	for sd in range(1, tries + 1):
		var h: Array = _struggle(sd, "hold", "easy")
		var f: Array = _struggle(sd, "flood", "easy")
		var n: Array = _struggle(sd, "none", "easy")
		var pl: Array = _struggle(sd, "pulse", "easy")
		var mh: Array = _struggle(sd, "hold", "medium")
		var mp: Array = _struggle(sd, "pulse", "medium")
		holdW += 1 if int(h[0]) == 0 else 0
		floodW += 1 if int(f[0]) == 0 else 0
		noneW += 1 if int(n[0]) == 0 else 0
		pulseW += 1 if int(pl[0]) == 0 else 0
		draws += 1 if int(h[0]) == -1 else 0
		pDraws += 1 if int(pl[0]) == -1 else 0
		mHold += 1 if int(mh[0]) == 0 else 0
		mPulse += 1 if int(mp[0]) == 0 else 0
		mDraws[0] += 1 if int(mh[0]) == -1 else 0
		mDraws[1] += 1 if int(mp[0]) == -1 else 0
	var ea: float = float(DirBeamSpace.cfg().struggle.aiHit.easy)
	print("      against Easy (aiHit %.2f, drawBand %.3f), %d struggles: only holding wins %d (draws %d); holding and a flick on every pulse wins %d (draws %d); flooding presses wins %d; doing nothing wins %d" % [ea, float(DirBeamSpace.cfg().struggle.drawBand), tries, holdW, draws, pulseW, pDraws, floodW, noneW])
	print("      against Medium: only holding wins %d (draws %d); holding and flicking wins %d (draws %d)" % [mHold, int(mDraws[0]), mPulse, int(mDraws[1])])
	ok(holdW * 100 >= 70 * tries and draws * 100 <= 10 * tries, "the rule (Game Design, 2026-11-30), equal beams: a script that only holds the stick beats Easy at least 70 times in 100, with at most 10 draws (%d, %d draws)" % [holdW, draws])
	ok(pulseW * 100 >= 90 * tries and mPulse > mHold, "holding and flicking on every pulse wins at least 90 against Easy (%d), and beats only holding against Medium (%d against %d)" % [pulseW, mPulse, mHold])
	ok(floodW <= holdW and noneW == 0, "flooding presses does no better than holding (%d against %d), and doing nothing wins none (%d)" % [floodW, holdW, noneW])
	# --- B1: the trial's slots
	var S1: SimState = _air(1500.0)
	var F = S1.fighters[0]
	DirBrawl._gcS(F, DirBrawl.GC_LM, 0)   # sizes the record through grab-charge's four
	var lo: int = DirBrawl._rtB()
	var hi: int = DirBrawl._hvB() + DirBrawl.HV_N + DirBrawl.SL_N + DirBrawl.GC_N
	for k in range(lo, hi):
		F.act.dirI[k] = 1000 + k
	for k in range(DirBeamSpace.N):
		DirBeamSpace._s(F, k, 77)
	var kept: bool = DirBeamSpace._b() >= hi
	for k in range(lo, hi):
		kept = kept and F.act.dirI[k] == 1000 + k
	SimCore.dispose(S1)
	ok(kept, "B1: the trial's %d slots start at %d, after grab-charge's (RT's window from %d, the hold record, the slips and grab-charge's four end at %d); writing them all leaves those as they were" % [DirBeamSpace.N, DirBeamSpace._b(), lo, hi])
	# --- M1: a beam let go in a brawl
	var bStand: Dictionary = _brawlBeam(0, false)
	var bStun: Dictionary = _brawlBeam(8, false)
	var bDash: Dictionary = _brawlBeam(8, true)
	for pr in [["the rival standing still", bStand], ["the rival in a blow's stun", bStun], ["... who dashes out the tick he can act", bDash]]:
		var rr: Dictionary = pr[1]
		print("      a stage-2 beam let go in a brawl, %s: brawl %s (ended %d), fired %d, front touched %s, passed %s, can act from %d, %d ticks inside (from %d), took %.1f, %s, launched %s" % [pr[0], str(rr.brawl), int(rr.ended), int(rr.fire), str(rr.touch), str(rr.pass), int(rr.can), (rr.ticks as Array).size(), int(rr.ticks[0]) if not (rr.ticks as Array).is_empty() else -1, float(rr.dmg), rr.out, str(rr.launched)])
	ok(bool(bStand.brawl) and bool(bStand.touch) and not bool(bStand.pass) and (bStand.ticks as Array).size() > 5 and bStand.out == "HIT" and bool(bStand.launched), "M1: a stage-2 beam let go in a brawl touches the rival standing still, every tick counts (%d), and all of it launches (%s)" % [(bStand.ticks as Array).size(), bStand.out])
	ok(bool(bStun.pass) and not bool(bStun.touch) and (bStun.ticks as Array).size() > 0 and int(bStun.ticks[0]) >= int(bStun.can) - 1 and bStun.out == "PART" and not bool(bStun.launched), "... with the rival in a blow's stun the front passes, his ticks count from when he can act (%d, the first at %d), and there's no launch (%s)" % [int(bStun.can), int(bStun.ticks[0]) if not (bStun.ticks as Array).is_empty() else -1, bStun.out])
	# The yardstick is the beam's full hit on a rival standing in it, not the stunned rival's exposure: how long that lasts is how long the
	# let-go beam lasts (with the beam stream on it ends sooner, so that bar fell from about 31 to 12 while the dash-out was the same 2 ticks).
	var dTicks: Array = bDash.ticks as Array
	ok(bool(bDash.pass) and dTicks.size() <= 2 and (dTicks.is_empty() or int(dTicks.back()) <= int(bDash.can)) and float(bDash.dmg) < 0.25 * float(bStand.dmg) + 1.0 and float(bDash.dmg) < float(bStun.dmg), "... and dashing out the tick he can act he takes only the ticks up to it (%d, the last at %d, he can act from %d): under a quarter of what standing in the beam costs (%.1f against %.1f), and less than staying in it stunned (%.1f)" % [dTicks.size(), int(dTicks.back()) if not dTicks.is_empty() else -1, int(bDash.can), float(bDash.dmg), float(bStand.dmg), float(bStun.dmg)])
	# --- M3: the computer steps out
	var so: Dictionary = {}
	for lk in ["easy", "medium", "hard"]:
		so[lk] = float(DirAI.skill().levels[lk].get("dashOut", 0.0))   # the step out's chance: ai.json levels dashOut, the seeker sidestep's too
	var steps: Array = []
	var acr: Array = []
	var hitsL: Array = []
	var backs: Array = []
	var lates: int = 0
	var fbk: Dictionary = DirBeamSpace.cfg().get("aiFireBack", {})
	for lvl in ["easy", "medium", "hard"]:
		var hist: Dictionary = {}
		var st: int = 0
		var ac: int = 0
		var bk: int = 0
		for sd in range(1, m3Tries + 1):
			var r3: Array = _aiShot(sd, lvl)
			hist[r3[0]] = int(hist.get(r3[0], 0)) + 1
			st += 1 if bool(r3[1]) else 0
			ac += 1 if bool(r3[2]) else 0
			bk += 1 if bool(r3[3]) else 0
			lates += 1 if bool(r3[4]) else 0
		steps.append(st)
		acr.append(ac)
		backs.append(bk)
		hitsL.append(int(hist.get("HIT", 0)) + int(hist.get("STRUGGLE", 0)) * 0)
		print("      a stage-2 beam at the computer (%s, aiFireBack %.2f, dashOut %.2f), %d tries: it fires back in %d, steps out in %d (dashing across the line in %d); how it ended %s" % [lvl, float(fbk.get(lvl, 0.0)), float(so.get(lvl, 0.0)), m3Tries, bk, st, ac, str(hist)])
	DirAI.level = ""
	var near: bool = true
	for k in range(3):
		var lk: String = ["easy", "medium", "hard"][k]
		near = near and absf(float(steps[k]) / float(m3Tries) - (1.0 - float(fbk.get(lk, 0.0))) * float(so.get(lk, 0.0))) <= 0.2 and absf(float(backs[k]) / float(m3Tries) - float(fbk.get(lk, 0.0))) <= 0.2
	ok(int(steps[0]) < int(steps[1]) and int(steps[1]) < int(steps[2]) and near and int(acr[0]) == int(steps[0]) and int(acr[1]) == int(steps[1]) and int(acr[2]) == int(steps[2]) and int(hitsL[0]) >= int(hitsL[2]) and lates == 0, "M3 and N1 (%d steps back inside the lit beam after its front stopped): the computer fires back first at its level's aiFireBack (Easy %d, Medium %d, Hard %d, of %d each) and steps out of the rest at its level's dashOut (%d, %d, %d), each step with LT's dash across the beam's line; it takes the whole of it no more often the higher its level (%d, %d, %d)" % [lates, int(backs[0]), int(backs[1]), int(backs[2]), m3Tries, int(steps[0]), int(steps[1]), int(steps[2]), int(hitsL[0]), int(hitsL[1]), int(hitsL[2])])
	# --- C5
	ok(_chargeBeam(), "grabCharge C5: a beam's touch ends a charge in place")
	# --- N1: the player's fire-back
	var fbAll: bool = true
	var fbWins: int = 0
	var fbN: int = 0
	var fbStarts: Array = []
	var vfxOk: bool = true
	var raws: Array = []
	var rawAway: int = 0
	for gap in [1500.0, 3000.0, 4000.0]:
		var met: int = 0
		var wins: int = 0
		var sts: Array = []
		var nTry: int = maxi(1, int(round(float(34 if gap != 3000.0 else 32) * float(fbTries) / 100.0)))   # 34, 32, 34 (--ci: 4, 4, 4)
		for sd in range(1, nTry + 1):
			var fr: Array = _fireBack(gap, sd)
			met += 1 if bool(fr[0]) else 0
			wins += 1 if bool(fr[2]) else 0
			if float(fr[1]) >= 0.0:
				sts.append(snappedf(float(fr[1]), 0.01))
			if bool(fr[0]):
				vfxOk = vfxOk and absf(float(fr[3]) - 0.5) <= float(DirBeam._bs().headMax) + 0.001
				rawAway += 1 if absf(float(fr[4]) - float(fr[3])) >= 0.1 else 0
				if raws.size() < 6:
					raws.append([snappedf(float(fr[4]), 0.01), snappedf(float(fr[3]), 0.01)])
		fbAll = fbAll and met == nTry
		fbWins += wins
		fbN += nTry
		fbStarts.append_array(sts)
		print("      firing back 15 ticks after the warning (or at stage 1, if later) from %d: a struggle in %d of %d, the point after the count-in %s, holding alone wins %d" % [int(gap), met, nTry, str(sts.slice(0, 8)), wins])
	var mids: bool = true
	for m in fbStarts:
		mids = mids and absf(float(m) - 0.5) <= float(DirBeam._bs().headMax) + 0.001
	print("      VFX's knot-slide contract: [beam_meet's place, Clash.mid on that tick] %s; the meeting place 0.1 or more from the start in %d of the struggles" % [str(raws), rawAway])
	ok(vfxOk and rawAway > 0, "N1, VFX's contract: on the meeting tick Clash.mid is already the start (the middle plus the head start) while beam_meet's text keeps the raw meeting place (%d of the struggles met 0.1 or more from their start)" % rawAway)
	ok(fbAll and mids and fbWins * 100 >= 70 * fbN, "the rule (Game Design, 2026-11-30), after a fire-back: firing back 15 ticks after beam_coming from 1,500, 3,000 and 4,000 starts a struggle each time, at the middle plus power's head start with its rival's stage counted (power.fireBackMatches), and holding alone beats Easy %d times in %d (at least 70 in 100)" % [fbWins, fbN])
	# --- N1 on the old fire-back (Game Design, 2026-11-28)
	# (sig-off-face: the old travelling beam came from the face press, and RT + B is now the plain B, by Controls' bNoBeam and by
	# ownMove.stickOnly; under the trial the stick's beam is the beam in space. With either on there is no old travelling beam to answer, so
	# the row retires, as the face press did. The stick's fire-back at the stick's travelling beam, the trial off, is beam_front_check's.)
	if DirBeamMove.stickOnly() or SimInputData.b_no_beam():
		print("      the old fire-back: retired (sig-off-face: no face press fires the old travelling beam; stickOnly %s, bNoBeam %s)" % [str(DirBeamMove.stickOnly()), str(SimInputData.b_no_beam())])
	else:
		var ofb: Array = [[0, 0, 0, [], []], [0, 0, 0, [], []]]   # early, late: [struggles, wins, -, starts, where the fronts met]
		var oSame: bool = true
		var oMid: bool = true
		var oLevel: bool = true
		for sd3 in range(1, tries + 1):
			var e2: Array = _oldFireBack(sd3, 2)
			var l2: Array = _oldFireBack(sd3, 40)
			for q in range(2):
				var r: Array = e2 if q == 0 else l2
				ofb[q][0] += 1 if bool(r[0]) and float(r[1]) >= 0.0 else 0
				ofb[q][1] += 1 if bool(r[2]) else 0
				ofb[q][2] += 1 if int(r[4]) == -1 else 0   # fireback-draws: the detonations
				oLevel = oLevel and absf(float(r[1]) - 0.5) <= 0.0005   # (a): a fire-back isn't a heavy blast, so equal power starts level
				(ofb[q][3] as Array).append(snappedf(float(r[1]), 0.01))
				(ofb[q][4] as Array).append(snappedf(float(r[3]), 0.01))
				oMid = oMid and absf(float(r[1]) - 0.5) <= float(DirBeam._bs().headMax) + 0.001
			oSame = oSame and absf(float(e2[1]) - float(l2[1])) <= 0.02 and float(l2[3]) - float(e2[3]) >= 0.1   # the late one met nearer him, and starts where the early one does (ki's few ticks of regain apart)
		print("      the stick's fire-back at today's travelling beam (Easy, %d tries each): answered 2 ticks into the window, %d struggles, the fronts met at %s, it starts at %s, holding alone wins %d; answered 40 ticks in, %d struggles, met at %s, starts at %s, holding alone wins %d" % [tries, int(ofb[0][0]), str((ofb[0][4] as Array).slice(0, 6)), str((ofb[0][3] as Array).slice(0, 6)), int(ofb[0][1]), int(ofb[1][0]), str((ofb[1][4] as Array).slice(0, 6)), str((ofb[1][3] as Array).slice(0, 6)), int(ofb[1][1])])
		var oDec: int = int(ofb[0][0]) - int(ofb[0][2])
		ok(int(ofb[0][0]) == tries and int(ofb[1][0]) == tries and oSame and oMid and oLevel and int(ofb[0][1]) * 100 >= 70 * oDec and int(ofb[0][2]) * 100 <= 10 * tries, "the old fire-back (Game Design, 2026-11-30; fireback-draws, ruling (a)): the stick's fire-back at today's travelling beam starts level, early or late (a fire-back isn't a heavy blast: no answer's handicap); an early answer held alone beats Easy in at least 70%% of decided struggles with at most 10 detonations in 100 (%d won, %d lost, %d detonated); the late one: %d won, %d detonated" % [int(ofb[0][1]), oDec - int(ofb[0][1]), int(ofb[0][2]), int(ofb[1][1]), int(ofb[1][2])])
	# --- the computer's signature in a brawl (Game Design, 2026-11-28)
	var bsOn: Array = []
	var bsOff: Array = []
	for sd in bsSeeds:
		bsOn.append(_brawlSig(true, sd))
		bsOff.append(_brawlSig(false, sd))
	var onOk: bool = true
	var offOk: bool = true
	var onTxt: Array = []
	var offTxt: Array = []
	for r in bsOn:
		onOk = onOk and bool(r.brawl) and int(r.old) == 0 and int(r.space) == 1 and int(r.marked) >= 0 and int(r.ended) >= int(r.marked) and int(r.hold) > int(r.ended)
		onTxt.append("marked %d, brawl ended %d, hold %d, old %d, space %d" % [int(r.marked), int(r.ended), int(r.hold), int(r.old), int(r.space)])
	for r in bsOff:
		offOk = offOk and bool(r.brawl) and int(r.old) == 1 and int(r.marked) < 0
		offTxt.append("old %d, space %d" % [int(r.old), int(r.space)])
	print("      the computer's signature in a brawl, the trial on: %s; off: %s" % ["; ".join(onTxt), "; ".join(offTxt)])
	ok(onOk and offOk, "the computer's signature in a brawl: with the trial on it never fires the old beam; it marks its signature in the brawl, fights on, and starts its trial hold after the brawl ends (%d of %d); with the trial off it fires the old point-blank beam, as before (%d of %d)" % [bsOn.size(), bsSeeds.size(), bsOff.size(), bsSeeds.size()])
	# --- the face-button layout, and both holding at equal power
	var hx: int = 0
	for sd2 in range(1, tries + 1):
		hx += 1 if int(_struggle(sd2, "holdX", "easy")[0]) == 0 else 0
	print("      a script that only holds X (the face-button layout) beats Easy %d times in %d (holding the stick: %d)" % [hx, tries, holdW])
	ok(hx * 100 >= 70 * tries, "the rule (Game Design, 2026-11-30) on the face-button layout: only holding X beats Easy at least 70 in 100, as holding the stick does (%d against %d)" % [hx, holdW])
	var bh: Dictionary = _bothHold()
	var still: bool = true
	for m in bh.mids:
		still = still and absf(float(m) - 0.5) < 0.0015
	ok(bool(bh.even) and int(bh.both) >= 4 and still, "both holding at equal power: struggle_hold \"both\" on %d pulses, and the point stays at the middle (%s)" % [int(bh.both), str(bh.mids)])
	var r1: Array = _struggle(7, "hold", "medium")
	var r2: Array = _struggle(7, "hold", "medium")
	ok(r1 == r2, "the same inputs give the same struggle (replays reproduce): %s, %s" % [str(r1), str(r2)])
	_sbRows()
	DirBeamSpace.setForce(-1)
	DirAI.level = ""
	print("BEAM TRIAL: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)
