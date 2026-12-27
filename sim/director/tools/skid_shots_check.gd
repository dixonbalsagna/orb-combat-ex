extends SceneTree
## Shots at a skidding body don't count toward a barrage (interrupts.json blast.barrage.notInSkid, off; sim/director/blast.gd; docs/director/pending/skid-shots; Game Design's the-skid.md section 3,
## SK-22). The real throw (the stick held toward to its top and let go) on open starts, both ways, tiers 1 to 4; then the thrower only shoots, from a little above them. LT held to the stop, and never held; the switch on and off.
##   - on: no barrage closes before the fourth clean shot after control, and nothing is counted from the first touch until control
##   - off, as the control: shots in the skid are counted
##   - the shots' damage up to control is the same, on and off
##   - three shots counted on the way down and one more after control: a barrage with the switch off, none with it on
##   - three shots that land after control and one more: a barrage either way
##   - off: no slot of its state is written
##   - printed, no bar: how often a full charged shot knocks them back in the first ticks of control, fired one after another and timed for it; and a guard held as they come up meets the timed one
##   godot --headless --path . --script res://sim/director/tools/skid_shots_check.gd [-- --ci]
## --ci: fewer throws. Ends on the verdict line.

const FIRST: int = 12   # ticks after control
const EVERY: int = 10   # ticks between bolts: measured ones, which don't spray (blast.spray)
const UP: float = 225.0   # how high the shooter hangs over the body, so that neither the ground nor the dirt it ploughed up is in the way
var fails: int = 0
var none := SimIntent.new()


func ok(c: bool, what: String) -> void:
	if not c:
		fails += 1
	print(("ok    " if c else "FAIL  ") + what)


func _init() -> void:
	var ci: bool = "--ci" in OS.get_cmdline_user_args()
	var planets: Array = [2] if ci else [1, 2, 5, 7, 9]
	DirStick.throwForce = 1
	DirHands.setForce(1)
	var need: int = int(DirBlast.data().barrage.enderAfter)
	for lt in [false, true]:
		var n: int = 0
		var flew: int = 0              # never touched the ground: not a skid, and not in
		var early: Array = [0, 0]      # barrages that closed before the fourth clean shot after control: off, on
		var closed: Array = [0, 0]
		var counted: Array = [0, 0]    # throws with a shot counted between the touch and control
		var landed: int = 0
		var same: int = 0
		var least: Array = [999, 999]  # ticks from control to a barrage
		var wrote: int = 0
		for p in planets:
			for way in [1.0, -1.0]:
				for tier in range(1, 5):
					var dmg: Array = [0.0, 0.0]
					var sent := true
					for on in [0, 1]:
						DirBlast.skidForce = on
						var r: Dictionary = _throw(p, way, tier, "bolt", lt)
						if r.sent and not r.touched:
							flew += 1 - on
						if not r.sent or not r.touched:
							sent = false
							break
						dmg[on] = r.dmg
						closed[on] += 1 if r.closedAt >= 0 else 0
						early[on] += 1 if r.closedAt >= 0 and r.closedOn < need else 0
						counted[on] += 1 if r.counted > 0 else 0
						if r.closedAt >= 0:
							least[on] = mini(least[on], r.closedAt)
						if on == 1:
							landed += r.inSkid
						else:
							wrote += 1 if r.wrote else 0
					if sent:
						n += 1
						same += 1 if absf(dmg[0] - dmg[1]) < 0.001 else 0
		var who: String = "LT held to the stop" if lt else "LT never held"
		ok(n + flew == planets.size() * 8 and n >= (7 if ci else 32) and landed > 0, "%s: %d throws, and %d bolts land on them before they have control (%d more never touched the ground)" % [who, n, landed, flew])
		ok(early[1] == 0 and closed[1] * 4 >= n * 3, "... the switch on: %d barrages, none before the %dth clean shot after control (%d were), the soonest %d ticks after control" % [closed[1], need, early[1], least[1]])
		ok(counted[1] == 0 and counted[0] > 0, "... nothing is counted from the touch to control (off: counted in %d of %d, and %d barrages of %d closed early, the soonest %d ticks after control)" % [counted[0], n, early[0], closed[0], least[0]])
		ok(same == n, "... and the damage up to control is the same, on and off, in %d of %d" % [same, n])
		ok(wrote == 0, "... off, no slot of its state is written")
	var window: float = float(DirBlast.data().barrage.window)
	DirBlast.data().barrage["window"] = 600   # (the whole skid fits, whatever its length: only the rule can empty the count)
	for on in [0, 1]:
		DirBlast.skidForce = on
		var f: Dictionary = _throw(planets[0], 1.0, 1, "one", false, "air")
		var a: Dictionary = _throw(planets[0], 1.0, 1, "one", false, "up")
		ok((f.closedAt >= 0) == (on == 0), "the switch %s: three shots counted before the touch and one after control: %s" % ["on" if on == 1 else "off", "a barrage" if f.closedAt >= 0 else "none"])
		ok(a.closedAt >= 0, "... three counted since control and one more: %s" % ("a barrage" if a.closedAt >= 0 else "none"))
	DirBlast.data().barrage["window"] = window
	DirBlast.skidForce = 1
	for who in ["charge", "timed"]:
		var knocks: int = 0
		var met: int = 0       # ... and the same shot against a guard held as they come up
		var through: int = 0
		var all: int = 0
		var at: Array = []
		for p in planets:
			for way in [1.0, -1.0]:
				for tier in range(1, 5):
					var r: Dictionary = _throw(p, way, tier, who, false)
					for _q in range(3 if who == "timed" else 0):   # the same throw again, fired so that it lands two ticks after control
						if r.shotAt < 0 or r.ctrlK < 0 or (r.knockAt >= 0 and r.knockAt <= 3):
							break
						r = _throw(p, way, tier, who, false, "", maxi(1, int(r.at) - int(r.shotAt) + int(r.ctrlK) + 2))
					all += 1
					if r.knockAt >= 0:
						at.append(r.knockAt)
						knocks += 1 if r.knockAt <= FIRST else 0
						if who == "timed" and r.knockAt <= FIRST:
							met += 1
							through += 1 if _throw(p, way, tier, "timed", false, "", int(r.at), true).knockAt >= 0 else 0
		at.sort()
		print("      printed, no bar: %s, a full charged shot knocks them back within %d ticks of control in %d of %d; the first knock comes %s ticks after control" % ["charged shots one after another" if who == "charge" else "one timed to land as they come up", FIRST, knocks, all, ("%d to %d, %d in the middle one," % [at[0], at[-1], at[at.size() / 2]]) if not at.is_empty() else "never, in"])
		if who == "timed":
			ok(met > 0 and through == 0, "... the same shots against a guard held as they come up: %d of %d knock them back" % [through, met])
	print("SKID SHOTS: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)


func _word(dir: int, start: bool, release: bool, held: bool, lvl: int) -> SimIntent:
	var i := SimIntent.new()
	i.rsStart = start
	i.rsRelease = release
	i.rsHeld = held
	i.rsDir = dir
	i.rsLevel = lvl
	return i


## One throw, and what the thrower's shots do until 100 ticks after control. `give`: the shooter is given three counted shots, "air" as the body is sent, "up" as it has control. `at`: when "timed" presses its one shot, in ticks from the send. `guard`: the body holds guard all the way, so that it's up on the first tick of control.
func _throw(planet: int, way: float, tier: int, who: String, lt: bool, give: String = "", at: int = 1, guard: bool = false) -> Dictionary:
	var su: Dictionary = {"horde": false, "intro": "skip", "planet": planet, "touch": 3, "planetGen": 3, "planetSize": "medium", "v2": [true, true]}
	var st: Dictionary = WorldStarts.baked(su)
	if not st.is_empty():
		su["arena"] = st.arena
	var S: SimState = SimCore.createSim()
	SimIntro._ensure()
	SimCore.newMatch(S, 7, {"p1": false, "p2": false}, su)
	var A = S.fighters[0]
	var D = S.fighters[1]
	for f in S.fighters:
		f.ai = null
		f.hp = 100000.0
	for _k in range(1200):
		if S.intro == null or S.intro.left <= 0:
			break
		_step(S, none, none)
	A.tier = tier
	A.power = 50.0
	var d: float = way * (1.0 if SimWrap.sdx(A.x, D.x) >= 0.0 else -1.0)
	A.x = SimWrap.wrap(D.x - d * 58.0)
	A.y = WorldTerrain.groundY(S, A.x, A.z)
	D.y = WorldTerrain.groundY(S, D.x, D.z)
	for _k in range(10):
		_step(S, none, none)
	var r: Dictionary = {"sent": false, "dmg": 0.0, "counted": 0, "inSkid": 0, "closedAt": -1, "closedOn": 0, "knockAt": -1, "wrote": false, "at": at, "shotAt": -1, "ctrlK": -1, "touched": false}
	var dir: int = SimStrikeRead.RIGHT if d > 0.0 else SimStrikeRead.LEFT
	var held: int = 0
	var top: int = 0
	var gone := false
	for _k in range(420):
		var w: SimIntent = none
		var lvl: int = int(DirStick._reader().level_at(held))
		if not gone and (top >= 6 or held >= 300):
			w = _word(dir, false, true, false, lvl)
			gone = true
		elif not gone:
			w = _word(dir, held == 0, false, true, lvl)
			held += 1
		A.ki = 100.0
		_step(S, w, none)
		if not gone and DirBeamMove._g(A, DirBeamMove.M_COUNT) > 0 and DirBeamMove.stage(A) >= DirBeamMove._g(A, DirBeamMove.M_COUNT):
			top += 1
		if D.state == "launched":
			break
	if D.state != "launched":
		SimCore.dispose(S)
		return r
	r.sent = true
	if give == "air":
		_give(S, A)
	var live: int = 0
	var ctrl: int = -1
	var clean: int = 0   # clean shots since control
	var k: int = 0
	var chg: int = 0
	while k < 700 and (ctrl < 0 or live - ctrl < 100):
		k += 1
		var ia := SimIntent.new()
		ia.mode = 1
		ia.stanceMask = 2
		if who == "bolt":
			ia.light = k % EVERY == 0
		elif who == "one":
			ia.light = ctrl >= 0 and live - ctrl == 2
		elif who == "charge":   # pressed, held to its full charge, let go, and again
			chg = (chg + 1) % 48
			ia.heavy = chg == 1
			ia.heavyHeld = chg >= 1 and chg < 44
		elif who == "timed":    # one, held until it's at its full charge
			if chg > 0 and k == chg + 1 and DirInterrupt.gi(A, DirInterrupt.BLAST_LEFT) <= 0:
				chg = 0   # not taken yet: the thrower is still in the throw
			if chg == 0 and k >= at:
				chg = k
				r.at = k
				ia.heavy = true
			ia.heavyHeld = chg > 0 and k < chg + 90 and ((DirInterrupt.gi(A, DirInterrupt.BLAST_REQ) >> DirBlast.CHARGE_SHIFT) & 127) <= int(DirBlast.data().heavy.chargeTicks)
		var ib := SimIntent.new()
		if lt and ctrl < 0:
			ib.dodgeHeld = true
			ib.stanceMask = DirZip.LT
		elif guard:
			ib.guard = true
			ib.stanceMask = 1
		A.ki = 100.0
		if live > 20 and A.state == "free":   # (out of the throw)
			A.y = maxf(D.y, WorldTerrain.groundY(S, A.x, A.z)) + UP
			A.vy = 0.0
		var hp: float = D.hp
		var t0: float = S.T
		SimCore.step(S, [ia, ib])
		live += 1 if S.T > t0 else 0
		var shot: int = 0   # (two can land on one tick)
		var ended := false
		for e in S.out.fx:
			if String(e.type) == "damage" and int(e.victim) == 1 and int(e.attacker) == 0 and String(e.kind) == "blast":
				shot += 1
			elif String(e.type) == "cue" and String(e.kind) == "barrage_ender":
				ended = true
		var knocked := false
		for e in S.out.feed:
			knocked = knocked or String(e.tag) == "CHARGED SHOT: KNOCK BACK"
		S.out.fx.clear()
		S.out.feed.clear()
		if shot > 0 and r.shotAt < 0:
			r.shotAt = k
		r.touched = r.touched or (D.state == "launched" and D.slideEvt != 0.0)
		if ctrl < 0 and (D.state == "free" or D.state == "charging") and D.stunTicks <= 0:
			ctrl = live
			r.ctrlK = k
			if give == "up":
				_give(S, A)
		if ctrl < 0 and not ended:   # (a barrage only closes on one that's up: that shot came with control)
			r.dmg += maxf(0.0, hp - D.hp)
			if r.touched:
				r.inSkid += shot
				r.counted += 1 if DirInterrupt.gi(A, DirInterrupt.BAR_1) != 0 else 0
		else:
			clean += shot
		if ended and r.closedAt < 0:
			r.closedAt = live - ctrl if ctrl >= 0 else 0
			r.closedOn = clean
			break
		if knocked and ctrl >= 0:
			r.knockAt = live - ctrl
			break
		r.wrote = r.wrote or DirHorde._tg(D, DirHorde.T_BS) != 0
	SimCore.dispose(S)
	return r


## Three shots counted, all on this tick, as if they'd landed clean.
func _give(S, A) -> void:
	for q in [DirInterrupt.BAR_1, DirInterrupt.BAR_2, DirInterrupt.BAR_3]:
		DirInterrupt.si(A, q, S.tick << 12)


func _step(S, a: SimIntent, b: SimIntent) -> void:
	SimCore.step(S, [a, b])
	S.out.fx.clear()
	S.out.feed.clear()
