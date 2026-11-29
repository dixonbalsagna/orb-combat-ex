extends SceneTree
## F6, a runner on the brink is finished (Game Design, docs/design/grab-and-charges.md section 3), behind the flee switch, reading
## Simulation's keys (SimFlee.brinkOpensOnTurn, SimFlee.caughtIsDecisive; vitals.json flee.brink). Main's data has the rules off, so each
## match turns them on by its setup ("flee": true). Rows:
##   1  a fighter on the brink with his back turned is opened at once, as the idle push opens one (DirEnding.tick: "IS OPEN", the
##      brink_open call-out, the stagger), with no set-up; his back not turned, or the rules off, he isn't
##   2  a caught pursuit of a turned back is decisive: QA's LT runner (LT and the stick away, the pad) against the computer, every pursuit
##      caught with his back turned at the catch launches as earned ("run down") and is a decisive win against him; with the rules off no
##      catch is "run down"
##   3  the finisher's escape odds take F5's penalties and the escape's floor (DirExchange.fleeCut): from 0.30, fresh 0.30, winded 0.20,
##      turned back 0.05, both 0.05 (the floor), a chance already under it kept; the rules off, untouched
##   godot --headless --path . --script res://sim/director/tools/flee_brink_check.gd
## Ends on the verdict line "FLEE BRINK: N check(s) failed".

var fails: int = 0


func ok(c: bool, what: String) -> void:
	if not c:
		fails += 1
	print(("ok    " if c else "FAIL  ") + what)


func _match(flee: bool, seed: int = 41) -> SimState:
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed, {"p1": false, "p2": false}, {"intro": false, "world": "arena", "flee": flee})
	return S


## Row 1: [opened, the stagger he was given, the brink_open call-outs, the IS OPEN lines, his own stagger length], for the brink and
## the turned back as given.
func _open(flee: bool, brink: bool, back: bool) -> Array:
	var S: SimState = _match(flee)
	var r = S.fighters[0]
	r.brink = brink
	if r.fle != null:
		r.fle.back = back
	r.stunTicks = 0
	S.out.fx.clear()
	S.out.feed.clear()
	DirEnding.tick(S)
	var calls: int = 0
	for e in S.out.fx:
		if e.type == "brink_open" and int(e.actor) == 0:
			calls += 1
	var lines: int = 0
	for fl in S.out.feed:
		if String(fl.tag).ends_with("IS OPEN"):
			lines += 1
	var out: Array = [bool(r.brinkOpen), int(r.stunTicks), calls, lines, int(r.wd.staggerTicks)]
	SimCore.dispose(S)
	return out


## Row 2: QA's LT runner against the computer for n ticks. {caught: pursuits caught, back: caught with his back turned at the catch,
## runDown: of those, launched as "run down" (the rest earned by their own rule), decisive: of those, a decisive win against him,
## how: what each of those led to, other: run down when
## his back wasn't turned}. A catch's launch and its decisive win are read within 120 ticks of it.
func _runner(flee: bool, seed: int, n: int) -> Dictionary:
	var hub := SimInputHub.new()
	hub.set_humans(true, false)
	hub.pad_button(7, "south", true)
	hub.pad_button(7, "south", false)
	hub.take_joins()
	hub.set_humans(true, false)
	var su: Dictionary = hub.setup()
	su["intro"] = false
	su["flee"] = flee
	su["world"] = "arena"
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed, {"p1": false, "p2": true}, su)
	var r = S.fighters[0]
	var c = S.fighters[1]
	hub.pad_trigger(7, "lt", 1.0)
	var res := {"caught": 0, "back": 0, "runDown": 0, "decisive": 0, "other": 0, "how": {}}
	var open: Dictionary = {}   # the latest catch: its tick, his back at the catch, run down seen, decisive seen
	for t in range(n):
		hub.pad_stick(7, -signf(SimWrap.sdx(r.x, c.x)), 0.0)
		var pausing: bool = S.pause.left > 0
		var live: bool = SimCore.step(S, [hub.intent(0), null])
		if live:
			hub.consumed()
		elif pausing:
			if S.pause.left > 0:
				hub.drop_edges()
			else:
				hub.resume()
		if live:
			for e in S.out.fx:
				if e.type == "attack" and int(e.target) == 0 and String(e.template).contains("CAUGHT"):
					_close(res, open)
					open = {"t": S.tick, "back": r.fle != null and r.fle.back, "run": false, "dec": false, "how": ""}
				elif e.type == "decisive" and int(e.loser) == 0 and not open.is_empty() and S.tick - int(open.t) <= 120:
					open.dec = true   # a decisive win against him within two seconds of the catch (its launch beat's)
			for fl in S.out.feed:
				if not open.is_empty() and S.tick - int(open.t) <= 120:
					if String(fl.tag).contains("(earned: run down)"):
						open.run = true
					var tg: String = String(fl.tag)
					if String(open.how) == "" and (tg.begins_with("LAUNCH") or tg.begins_with("KNOCK BACK") or tg.begins_with("STAYS IN REACH") or tg.begins_with("BLUR ENDER") or tg.begins_with("STAGGERED")):
						open.how = tg.substr(0, tg.find(":")) if tg.begins_with("LAUNCH") else tg
						if tg.begins_with("LAUNCH"):
							open.how = "LAUNCH (" + (tg.substr(tg.find("(earned: ") + 9).trim_suffix(")") if tg.contains("(earned: ") else "planned") + ")"
		S.out.fx.clear()
		S.out.feed.clear()
		if S.game.ko != null:
			break
	_close(res, open)
	SimCore.dispose(S)
	return res


func _close(res: Dictionary, open: Dictionary) -> void:
	if open.is_empty():
		return
	res.caught += 1
	if bool(open.back):
		res.back += 1
		res.runDown += 1 if bool(open.run) else 0
		res.decisive += 1 if bool(open.dec) else 0
		var hw: String = String(open.how) if String(open.how) != "" else "none within 120 ticks"
		res.how[hw] = int(res.how.get(hw, 0)) + 1
	elif bool(open.run):
		res.other += 1
	open.clear()


## Row 3: DirExchange.fleeCut from `chance` for a fighter winded and turned as given.
func _cut(flee: bool, chance: float, winded: bool, back: bool) -> float:
	var S: SimState = _match(flee)
	var L = S.fighters[0]
	if L.fle != null:
		L.fle.winded = winded
		L.fle.back = back
	var v: float = DirExchange.fleeCut(S, L, chance)
	SimCore.dispose(S)
	return v


func _init() -> void:
	SimInputData.load_and_apply()
	if not SimFlee.errors().is_empty():
		print("FAIL  vitals.json did not load: %s" % "; ".join(SimFlee.errors()))
		print("FLEE BRINK: 1 check(s) failed")
		quit(1)
		return
	ok(not SimFlee.enabled(), "the flee rules are off on main (vitals.json flee.enabled false); every match here turns them on by its setup")
	ok(SimFlee.brinkOpens and SimFlee.caughtDecisive == "turnedBack" and SimFlee.escFloor == 0.05, "flee.brink as ruled: turnedBackOpens %s, caughtIsDecisive \"%s\"; escape.floor %.2f" % [str(SimFlee.brinkOpens), SimFlee.caughtDecisive, SimFlee.escFloor])
	# --- 1: the brink opens a turned back
	var o1: Array = _open(true, true, true)
	var o2: Array = _open(true, true, false)
	var o3: Array = _open(false, true, true)
	var o4: Array = _open(true, false, true)
	print("      [opened, stagger, call-outs, IS OPEN lines]: on the brink and turned %s; not turned %s; the rules off %s; turned, not on the brink %s" % [str(o1), str(o2), str(o3), str(o4)])
	ok(bool(o1[0]) and int(o1[1]) == int(o1[4]) and int(o1[2]) == 1 and int(o1[3]) == 1, "1: on the brink with his back turned he is opened at once, as the idle push does: the stagger (%d ticks, his own), the brink_open call-out, IS OPEN" % int(o1[1]))
	ok(not bool(o2[0]) and not bool(o3[0]) and not bool(o4[0]) and int(o2[2]) + int(o3[2]) + int(o4[2]) == 0, "1: his back not turned, or the rules off, or not on the brink, nothing opens")
	# --- 2: caught on a turned back is decisive
	var on: Array = []
	var off: Array = []
	for sd in [3, 47]:
		on.append(_runner(true, sd, 3600))
		off.append(_runner(false, sd, 3600))
	var back: int = 0
	var run: int = 0
	var dec: int = 0
	var other: int = 0
	var offRun: int = 0
	var hows: Dictionary = {}
	var caughtOn: int = 0
	var caughtOff: int = 0
	for r in on:
		caughtOn += int(r.caught)
		back += int(r.back)
		run += int(r.runDown)
		dec += int(r.decisive)
		other += int(r.other)
		for k in r.how:
			hows[k] = int(hows.get(k, 0)) + int(r.how[k])
	for r in off:
		caughtOff += int(r.caught)
		offRun += int(r.runDown) + int(r.other)
	print("      QA's LT runner against the computer, two runs of 3,600 ticks: the rules on, %d caught, %d with his back turned at the catch, %d of them run down, %d decisive (%s), %d run down with his back not turned; the rules off, %d caught, %d run down" % [caughtOn, back, run, dec, str(hows), other, caughtOff, offRun])
	ok(back > 0 and dec == back and run > 0 and other == 0 and offRun == 0, "2: every pursuit caught with his back turned is a decisive win against him (%d of %d; %d of them run down, the rest earned by their own rule); none run down with his back not turned, or with the rules off" % [dec, back, run])
	# --- 3: the finisher's escape odds
	var c: Array = [_cut(true, 0.30, false, false), _cut(true, 0.30, true, false), _cut(true, 0.30, false, true), _cut(true, 0.30, true, true), _cut(true, 0.03, true, true)]
	var coff: Array = [_cut(false, 0.30, true, true), _cut(false, 0.03, true, true)]
	print("      the contest's chance from 0.30: fresh %.2f, winded %.2f, turned back %.2f, both %.2f; from 0.03, both %.2f; the rules off: %.2f, %.2f" % [c[0], c[1], c[2], c[3], c[4], coff[0], coff[1]])
	ok(is_equal_approx(c[0], 0.30) and is_equal_approx(c[1], 0.20) and is_equal_approx(c[2], 0.05) and is_equal_approx(c[3], 0.05) and is_equal_approx(c[4], 0.03), "3: the finisher's escape odds take F5's penalties and never go under the floor: 0.30, 0.20, 0.05, 0.05, and 0.03 kept")
	ok(is_equal_approx(coff[0], 0.30) and is_equal_approx(coff[1], 0.03), "3: with the rules off the chance is untouched")
	print("FLEE BRINK: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)
