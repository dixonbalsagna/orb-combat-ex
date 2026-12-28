extends SceneTree
## Game Design's docs/design/press-decides.md, each rule behind its own switch, on an idle dummy with real presses: a released charge closes the
## gap; a press waits for the blow in hand and a hold builds while it waits, and a stun clears it; one rule for B; the circle's price and what
## stops it; the stick's steal. Off, nothing changes.
##   godot --headless --path . --script res://sim/director/tools/press_decides_check.gd
## Ends on the verdict line.

var failed: int = 0
var _cues: Array = []
var _tapped: Array = []


func _init() -> void:
	var fk0: bool = bool(DirStick.cfg().get("flickKeep", {}).get("enabled", false))
	if DirStick.cfg().has("flickKeep"):
		DirStick.cfg().flickKeep.enabled = false   # the 9-tick buffer and its refusals, as built (flick_keep_check has the keep)
	DirZip.setFsForce(0)   # the flight strikes off: with them on, LT pressed and a face button inside 4 ticks is a flight strike (flight_strike_check has that)
	DirStick.setForce(1)
	DirStance.setForce(1)
	var b: Dictionary = DirBrawl.cfg()
	if b.has("chargeClose"):
		_close(b)
	if b.has("pressWait"):
		_wait(b)
	if b.has("oneRuleB"):
		_rule(b)
	if DirStance.cfg().has("circle"):
		_circle(DirStance.cfg())
	if DirStick.cfg().has("steal"):
		_steal(DirStick.cfg())
	_burstSaid(b)
	_burstMatch()
	_holdOn(b)
	_holdComputer(b)
	_holdWorth()
	if DirStick.cfg().has("pendFollow"):
		_pend(DirStick.cfg(), b)
		_swept(DirStick.cfg())
		_sweptQuiet(DirStick.cfg())
	if DirStick.cfg().has("flickRun"):
		_flickRun(DirStick.cfg())
	DirStance.setForce(-1)
	DirStick.setForce(-1)
	print("PRESS: %d check(s) failed" % failed)
	if DirStick.cfg().has("flickKeep"):
		DirStick.cfg().flickKeep.enabled = fk0
	DirZip.setFsForce(-1)
	quit(1 if failed > 0 else 0)


func _expect(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		failed += 1


func _pair(gap: float = 58.0, brawl: bool = true) -> SimState:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 1, {"p1": false, "p2": false}, {"intro": false})
	for f in S.fighters:
		f.ai = null
		f.act.v2 = true
		f.ki = 100.0
		f.hp = 100000.0
	S.fighters[1].x = SimWrap.wrap(S.fighters[0].x + gap)
	S.fighters[1].y = S.fighters[0].y + 200.0
	S.fighters[0].y = S.fighters[1].y
	for _k in range(5):
		_step(S)
	if brawl:
		_tap(S, _press(true, false, false))
		for _k in range(30):
			_step(S)
	return S


func _step(S: SimState, a: SimIntent = null, d: SimIntent = null) -> bool:
	_cues = []
	var live: bool = SimCore.step(S, [a if a != null else SimIntent.new(), d if d != null else SimIntent.new()])
	for e in S.out.fx:
		if e.type == "cue":
			_cues.append(String(e.kind) + ":" + String(e.text))
			if String(e.kind) == "stick_refused" and int(e.actor) == 0:
				_cues.append("refused/" + String(e.get("source")))
			if String(e.kind) == "stick_release" and int(e.actor) == 0:
				_cues.append("rlevel/" + String(e.get("source")))
		elif e.type == "launch_plan":
			_cues.append("send:" + String(e.chosen))
	S.out.fx.clear()
	S.out.feed.clear()
	return live


func _tap(S: SimState, i: SimIntent, d: SimIntent = null) -> void:
	for _k in range(30):
		if _step(S, i, d):
			_tapped = _cues.duplicate()
			return


func _press(light: bool, heavy: bool, sig: bool, mask: int = 0) -> SimIntent:
	var i := SimIntent.new()
	i.light = light
	i.heavy = heavy
	i.sig = sig
	i.stanceMask = mask
	return i


func _sent(list: Array) -> String:
	for c in list:
		if String(c).begins_with("send:"):
			return String(c).substr(5)
	return ""


## Holds B for `hold` ticks, the rival stepping back if `walk`, then lets go. Returns [what was sent, whether it missed, damage].
func _charge(S: SimState, hold: int, walk: bool) -> Array:
	var A = S.fighters[0]
	var D = S.fighters[1]
	var away: float = signf(SimWrap.sdx(A.x, D.x))
	var first := _press(false, false, true)
	first.sigHeld = true
	_tap(S, first)
	var hp: float = D.hp
	for _k in range(hold):
		var h := SimIntent.new()
		h.sigHeld = true
		var m := SimIntent.new()
		if walk:
			m.mx = away
		_step(S, h, m)
	var sent: String = ""
	var missed: bool = false
	for _k in range(30):
		var m2 := SimIntent.new()
		if walk:
			m2.mx = away
		_step(S, null, m2)
		missed = missed or _cues.has("miss:gave_ground") or _cues.has("miss:reach")
		if sent == "":
			sent = _sent(_cues)
	return [sent, missed, hp - D.hp]


## (2) A released charge, at a rival stepping back: off it can miss; on, it closes up to 3 bh past the first flash and 6 at the full flash.
func _close(b: Dictionary) -> void:
	for on_ in [false, true]:
		b.chargeClose.enabled = on_
		for hold in [36, 46]:
			var S := _pair()
			var r: Array = _charge(S, hold, true)
			print("      charge close %s, held %d, rival stepping back: sent '%s', missed %s, %.0f taken" % [str(on_), hold, r[0], str(r[1]), r[2]])
			if on_:
				_expect(not bool(r[1]) and float(r[2]) > 0.0, "charge close on, held %d: it reaches him" % hold)
			SimCore.dispose(S)
	# Too far: past fullBh it doesn't fly.
	b.chargeClose.enabled = true
	var S2 := _pair()
	S2.fighters[1].x = SimWrap.wrap(S2.fighters[0].x + 58.0 + 8.0 * DirInterrupt.BH)
	var r2: Array = _charge(S2, 46, false)
	print("      8 bh away: sent '%s', %.0f taken" % [r2[0], r2[2]])
	_expect(float(r2[2]) == 0.0, "past fullBh it doesn't travel to him")
	SimCore.dispose(S2)
	b.chargeClose.enabled = false


## (3) and (5): a press waits for the blow in hand, and a hold builds while it waits; a stun clears it, and a press in a stun is told.
func _wait(b: Dictionary) -> void:
	for on_ in [false, true]:
		b.pressWait.enabled = on_
		var S := _pair()
		var y := _press(false, true, false)
		y.heavyHeld = true
		_tap(S, y)
		var first := _press(false, false, true)
		first.sigHeld = true
		first.heavyHeld = true
		_tap(S, first)
		var lapsed: bool = false
		var full: int = -1
		for k in range(80):
			var h := SimIntent.new()
			h.sigHeld = true
			h.heavyHeld = k < 13
			_step(S, h)
			lapsed = lapsed or _cues.has("press_ack:lapsed")
			if full < 0 and _cues.has("charge_full:"):
				full = k + 1
		print("      press wait %s: B held from during Y's wind-up: lapsed %s, full charge %d ticks after the B" % [str(on_), str(lapsed), full])
		if on_:
			_expect(not lapsed and full > 0 and full <= 48, "press wait on: the hold built since the press, so the flash comes on time (%d)" % full)
		else:
			_expect(lapsed and full < 0, "press wait off: the press lapses and the hold comes to nothing")
		SimCore.dispose(S)
	b.pressWait.enabled = true
	# A stun clears the waiting press, and says so.
	var S2 := _pair()
	var A2 = S2.fighters[0]
	var y2 := _press(false, true, false)
	y2.heavyHeld = true
	_tap(S2, y2)
	_tap(S2, _press(false, false, true))
	A2.stunTicks = 10
	var told: bool = false
	var heavies: int = 0
	for _k in range(40):
		_step(S2)
		told = told or _cues.has("press_ack:stunned")
		if _cues.has("blow:heavy"):
			heavies += 1
	_expect(told and heavies == 0, "a stun clears the waiting press, and says so")
	SimCore.dispose(S2)
	# A press in a stun is told.
	var S3 := _pair()
	S3.fighters[0].stunTicks = 8
	_step(S3, _press(false, true, false))
	_expect(_cues.has("press_ack:stunned"), "a press in a stun is told, not silent")
	SimCore.dispose(S3)
	b.pressWait.enabled = false


## (1) One rule for B.
func _rule(b: Dictionary) -> void:
	b.oneRuleB.enabled = true
	var S := _pair()
	_tap(S, _press(false, false, true))
	var said: Array = []
	for _k in range(40):
		_step(S)
		said.append_array(_cues)
	_expect(said.has("stagger:heavy") and _sent(said) == "", "a tapped B in a brawl is a stagger (%s)" % str(said.filter(func(c): return String(c).begins_with("stagger") or String(c).begins_with("send") or String(c).begins_with("recoil"))))
	SimCore.dispose(S)
	var S2 := _pair(160.0, false)
	_tap(S2, _press(false, false, true))
	var said2: Array = []
	for _k in range(80):
		_step(S2)
		said2.append_array(_cues)
	var sent2: String = _sent(said2)
	print("      a tapped B starting an exchange from 160: sent '%s', his stun %d" % [sent2, S2.fighters[1].stunTicks])
	_expect(sent2 != "KNOCK BACK", "a tapped B starting an exchange isn't a knock-back")
	SimCore.dispose(S2)
	for row in [[36, "KNOCK BACK"], [46, ""]]:
		var S3 := _pair()
		var r: Array = _charge(S3, int(row[0]), false)
		print("      held %d: sent '%s'" % [row[0], r[0]])
		if String(row[1]) == "KNOCK BACK":
			_expect(r[0] == "KNOCK BACK", "past the first flash: a knock-back")
		else:
			_expect(r[0] != "" and r[0] != "KNOCK BACK", "the full flash: a send (%s)" % r[0])
		SimCore.dispose(S3)
	b.oneRuleB.enabled = false


## (4) The circle: 10 ki, x1.5 inside 3 s; a light doesn't stop it.
func _circle(st: Dictionary) -> void:
	var c: Dictionary = st.circle
	c.enabled = true
	var S := _pair()
	var A = S.fighters[0]
	var D = S.fighters[1]
	var paid: Array = []
	for _n in range(3):
		A.ki = 100.0
		_tap(S, _press(false, true, false, 8))
		paid.append(snappedf(100.0 - A.ki, 0.1))
		for _k in range(40):
			_step(S)
	print("      three in a row: paid %s" % str(paid))
	_expect(paid.size() == 3 and absf(paid[0] - 10.0) < 1.5 and absf(paid[1] - 15.0) < 1.5 and absf(paid[2] - 22.5) < 1.5, "10 ki, then x1.5 each inside 3 s")
	SimCore.dispose(S)
	var S2 := _pair()
	var A2 = S2.fighters[0]
	var D2 = S2.fighters[1]
	var side: float = SimWrap.sdx(D2.x, A2.x)
	_tap(S2, _press(false, true, false, 8))
	var landed: bool = false
	var hp: float = D2.hp
	for k in range(30):
		_step(S2, null, _press(true, false, false) if k == 3 else null)
		landed = landed or D2.hp < hp
	print("      a light at him as he rises: he's on side %.0f, his medium landed %s" % [SimWrap.sdx(D2.x, A2.x), str(landed)])
	_expect(landed and signf(SimWrap.sdx(D2.x, A2.x)) == -signf(side), "a light doesn't stop it")
	SimCore.dispose(S2)
	c.enabled = false


## The stick's steal: a quick flick on a rival with a run takes it.
func _steal(sc: Dictionary) -> void:
	sc.steal.enabled = true
	var S := _pair()
	var A = S.fighters[0]
	var D = S.fighters[1]
	DirBrawl._s(D, DirBrawl.RUN, 3 * DirBrawl.RUN_U)
	var w := SimIntent.new()
	w.rsStart = true
	w.rsHeld = true
	w.rsDir = SimStrikeRead.LEFT if SimWrap.sdx(A.x, D.x) < 0.0 else SimStrikeRead.RIGHT
	_step(S, w)
	var stole: String = ""
	for k in range(30):
		if stole == "":
			DirBrawl._s(D, DirBrawl.RUN, 3 * DirBrawl.RUN_U)   # a trade on: both have landed lately, so his run holds
			DirBrawl._s(D, DirBrawl.LL_AT, S.tick)
			DirBrawl._s(A, DirBrawl.LL_AT, S.tick)
		var h := SimIntent.new()
		if k < 3:
			h.rsHeld = true
			h.rsDir = w.rsDir
		elif k == 3:
			h.rsRelease = true
			h.rsDir = w.rsDir
		_step(S, h)
		for c in _cues:
			if String(c).begins_with("stick_steal:"):
				stole = String(c).substr(12)
	print("      the steal: took '%s', his run now %d, mine %d" % [stole, DirBrawl._g(D, DirBrawl.RUN), DirBrawl._g(A, DirBrawl.RUN)])
	_expect(stole == "3" and DirBrawl._g(D, DirBrawl.RUN) == 0, "a quick flick takes his run")
	SimCore.dispose(S)
	sc.steal.enabled = false


## A stick strike waiting for its blow follows its request: told at once when refused or answered.
func _pend(sc: Dictionary, _b: Dictionary) -> void:
	for on_ in [false, true]:
		sc.pendFollow.enabled = on_
		# Refused: the first move is his rival's, and the flick is out of reach.
		var S := _pair(400.0, false)
		var A = S.fighters[0]
		DirBrawl._s(A, DirBrawl.MOVE_AT, S.tick + 300)
		var when: Dictionary = _flick(S, 30)
		print("      pendFollow %s, refused by the first move: %s" % [str(on_), str(when)])
		if on_:
			_expect(when.get("refused/not_yours", -1) == 0 and not when.has("refused/late"), "pendFollow on: a refused flick is told at once, as not_yours (the first move is his rival's)")
		else:
			_expect(when.get("refused/not_yours", -1) == 0 and not when.has("refused/late"), "pendFollow off: a refused flick is told at once too, as not_yours (one report, with its knock)")
		SimCore.dispose(S)
	sc.pendFollow.enabled = false


## A quick flick toward him, then n ticks: the first tick of each cue of his, from the flick.
func _flick(S: SimState, n: int) -> Dictionary:
	var A = S.fighters[0]
	var D = S.fighters[1]
	var w := SimIntent.new()
	w.rsStart = true
	w.rsHeld = true
	w.rsDir = SimStrikeRead.LEFT if SimWrap.sdx(A.x, D.x) < 0.0 else SimStrikeRead.RIGHT
	var seen: Dictionary = {}
	for k in range(n):
		var h: SimIntent = w if k == 0 else SimIntent.new()
		if k > 0 and k < 3:
			h.rsHeld = true
			h.rsDir = w.rsDir
		elif k == 3:
			h.rsRelease = true
			h.rsDir = w.rsDir
		_step(S, h)
		for c in _cues:
			if String(c).begins_with("stick") or String(c).begins_with("refused/"):
				var key: String = String(c) if String(c).begins_with("refused/") else String(c).split(":")[0] + ":"
				if not seen.has(key):
					seen[key] = k
	return seen


## A hold swept up by a planned exchange goes on his first free tick, and its level counts from then.
func _swept(sc: Dictionary) -> void:
	sc.pendFollow.enabled = true
	var S := _pair()
	var A = S.fighters[0]
	var D = S.fighters[1]
	var dir: int = DirStick.TOWARD
	DirStick.sweep(S, A, dir | (1 << 3))
	A.stunTicks = 20   # (what the planned exchange's answer did to him)
	var w := SimIntent.new()
	w.rsHeld = true
	w.rsDir = SimStrikeRead.LEFT if SimWrap.sdx(A.x, D.x) < 0.0 else SimStrikeRead.RIGHT
	var startAt: int = -1
	var released: int = -1
	var lvl: int = -1
	var k: int = 0
	while k < 120 and released < 0:
		var h := SimIntent.new()
		h.rsDir = w.rsDir
		if startAt < 0 or k - startAt < 20:
			h.rsHeld = true
			h.rsLevel = 3   # the stick's own count runs from the first press: well past level 1
		else:
			h.rsRelease = true
			h.rsLevel = 3
		_step(S, h)
		for c in _cues:
			if String(c).begins_with("stick_start") and startAt < 0:
				startAt = k
			if String(c).begins_with("rlevel/") and released < 0:
				released = k
				lvl = int(String(c).substr(7))
		k += 1
	print("      a swept hold: it went at %d (his stun was 20), released at %d; the level kept %d" % [startAt, released, lvl])
	_expect(startAt >= 18 and startAt <= 24, "a swept hold goes on his first free tick")
	_expect(lvl >= 0 and lvl < 3, "... and its level counts from then, not from the first press (%d)" % lvl)
	SimCore.dispose(S)
	sc.pendFollow.enabled = false


## A landed quick flick adds a light's point to its striker's run.
func _flickRun(sc: Dictionary) -> void:
	for on_ in [false, true]:
		sc.flickRun.enabled = on_
		var S := _pair()
		var A = S.fighters[0]
		var D = S.fighters[1]
		var run0: int = DirBrawl._g(A, DirBrawl.RUN)
		var w := SimIntent.new()
		w.rsStart = true
		w.rsHeld = true
		w.rsDir = SimStrikeRead.LEFT if SimWrap.sdx(A.x, D.x) < 0.0 else SimStrikeRead.RIGHT
		_step(S, w)
		var hit: bool = false
		var after: int = run0
		for k in range(30):
			var h := SimIntent.new()
			h.rsDir = w.rsDir
			if k < 2:
				h.rsHeld = true
			elif k == 2:
				h.rsRelease = true
			_step(S, h)
			if not hit and _cues.any(func(c): return String(c).begins_with("stick_hit")):
				hit = true
				after = DirBrawl._g(A, DirBrawl.RUN)
		print("      flickRun %s: the flick landed %s; his run %d to %d quarters" % [str(on_), str(hit), run0, after])
		if on_:
			_expect(hit and after - run0 == int(round(float(sc.flickRun.points) * float(DirBrawl.RUN_U))), "flickRun on: a landed flick adds flickRun.points to his run")
		else:
			_expect(hit and after == run0, "flickRun off: a flick builds no run of his own")
		SimCore.dispose(S)
	sc.flickRun.enabled = false


## A swept hold doesn't go again while a planned exchange holds him, and its press is told once at most.
func _sweptQuiet(sc: Dictionary) -> void:
	sc.pendFollow.enabled = true
	var S := _pair(400.0, false)
	var A = S.fighters[0]
	var D = S.fighters[1]
	var w := SimIntent.new()
	w.rsDir = SimStrikeRead.LEFT if SimWrap.sdx(A.x, D.x) < 0.0 else SimStrikeRead.RIGHT
	DirStick.sweep(S, A, DirStick.TOWARD | (1 << 3))
	var refused: int = 0
	var acks: int = 0
	var went: int = -1
	for k in range(90):
		var h := SimIntent.new()
		h.rsHeld = true
		h.rsDir = w.rsDir
		var ex = S.dirS.ex
		_step(S, h)
		for c in _cues:
			if String(c).begins_with("stick_refused"):
				refused += 1
			if String(c).begins_with("press_ack"):
				acks += 1
		if went < 0 and DirStick._g(A, DirStick.ST_BUF) == 0:
			went = k
	print("      a swept hold, the stick held 90 ticks from 400 away: it went at %d; refusals said %d, press acks %d" % [went, refused, acks])
	_expect(refused <= 1 and acks <= 2, "a swept hold goes once: no refusal every tick (%d)" % refused)
	SimCore.dispose(S)
	sc.pendFollow.enabled = false


## A held X's burst (brawl-second-pass.md section 3) says its end however it ends, once, with the blows it threw: its last blow (the control:
## the rival counts as pressing, or the brawl runs out of presses first), the let-go (the control), a rival who presses nothing, the brawl
## ending under it, a stagger on him. Parted, X held on throws nothing (a new approach takes a new press); after a stagger inside the brawl
## it picks up again.
func _burstSaid(b: Dictionary) -> void:
	for how in ["last", "letgo", "still", "launch", "stagger"]:
		var S := _pair()
		var A = S.fighters[0]
		var D = S.fighters[1]
		var first := _press(true, false, false)
		first.lightHeld = true
		_tap(S, first)
		var starts: int = 1 if _cues.has("burst:start") else 0
		var ends: Array = []   # [the tick, the blows it says it threw]
		var cut: int = -1      # the tick it was cut on
		var n: int = 0         # the blows it had thrown by then
		var after: int = 0     # his blows after it
		for _k in range(140):
			if how == "last":
				DirBrawl._s(D, DirBrawl.LAST_AT, S.tick)
			elif cut < 0 and how != "still" and DirBrawl._g(A, DirBrawl.BURST_N) == 4:
				cut = S.tick
				n = 4
				if how == "launch":
					DirBrawl.end(S, S.dirS.ex, "launch")
				elif how == "stagger":
					DirBrawl._stagger(S, S.dirS.ex, D, A, 12, "flurry", true)
			var i := SimIntent.new()
			i.lightHeld = not (how == "letgo" and cut >= 0)
			var got: Array = _burstStep(S, i)
			starts += int(got[0])
			ends.append_array(got[1])
			if cut >= 0 and S.tick > cut + 2:
				after += int(got[2])
		if how == "last":
			n = (b.burst.lands as Array).size() + 1
		elif how == "still":
			n = maxi(2, int(ends[0][1]) if not ends.is_empty() else 0)
		_expect(starts == 1 and ends.size() == 1 and int(ends[0][1]) == n and (cut < 0 or int(ends[0][0]) - cut <= 8), "a held X, one on one, %s: one start (%d), and one end that says its %d blows (%s; cut on %d)" % [{"last": "to its last blow", "letgo": "let go after 4", "still": "the rival pressing nothing", "launch": "the brawl ends in a launch after 4", "stagger": "staggered after 4"}[how], starts, n, str(ends), cut])
		if how == "launch":
			_expect(after == 0, "... parted, X held on throws nothing (%d)" % after)
		elif how == "stagger":
			_expect(after >= 3, "... staggered, X held on picks up again (%d blows)" % after)
		SimCore.dispose(S)


## One tick with `i`: [the burst starts said, its ends as [tick, blows], his blows thrown]. The cues a cut said before the tick count too.
func _burstStep(S: SimState, i: SimIntent, rival: bool = true) -> Array:
	var got: Array = [0, [], 0]
	var before: int = S.tick
	var cut: int = S.out.fx.size()
	SimCore.step(S, [i, SimIntent.new() if rival else null])
	for k in range(S.out.fx.size()):
		var e = S.out.fx[k]
		if e.type != "cue" or int(e.actor) != 0:
			continue
		if String(e.kind) == "burst" and String(e.text) == "start":
			got[0] += 1
		elif String(e.kind) == "burst" and String(e.text) == "end":
			got[1].append([before if k < cut else S.tick, int(e.k)])
		elif String(e.kind) == "blow":
			got[2] += 1
	S.out.fx.clear()
	S.out.feed.clear()
	return got


## The same on real matches: X held 100 ticks in every 130 against the medium computer. Every burst's start has its end before the next.
func _burstMatch() -> void:
	var starts: int = 0
	var unsaid: Array = []
	for seed_ in [7, 11, 23]:
		var S := SimCore.createSim()
		SimCore.newMatch(S, seed_, {"p1": false, "p2": true}, {"intro": false})
		var A = S.fighters[0]
		A.act.v2 = true
		var open: int = -1
		for t in range(2400):
			var i := SimIntent.new()
			i.light = t % 130 == 0
			i.lightHeld = t % 130 < 100
			var got: Array = _burstStep(S, i, false)
			if not (got[1] as Array).is_empty():
				open = -1
			if int(got[0]) > 0:
				starts += 1
				if open >= 0:
					unsaid.append([seed_, open])
				open = S.tick
			if S.game.ko != null:
				break
		if open >= 0 and DirBrawl._g(A, DirBrawl.BURST_N) == 0:
			unsaid.append([seed_, open])
		SimCore.dispose(S)
	_expect(starts >= 12 and unsaid.is_empty(), "X held 100 ticks in every 130, three matches against the computer: %d bursts, every one said its end (without: %s)" % [starts, str(unsaid)])


## A player's held X keeps the brawl going (brawl-second-pass.md section 3, 27 December): on a rival who presses nothing and is open, it throws
## down the curve and then at the floor pace until X is let go, and only then does the idle clock run out. It is no grip: the rival's boost away,
## his dodge and a launch end the brawl under it, and X held on throws nothing after. Only blows that land keep it going: a miss doesn't, and a
## guard, from the start or taken up late, lets the clock run out, so nobody is pinned in front of a held button.
func _holdOn(b: Dictionary) -> void:
	for how in ["still", "guard", "late", "miss", "boost", "dodge", "launch"]:
		var S := _pair()
		var D = S.fighters[1]
		var first := _press(true, false, false)
		first.lightHeld = true
		_tap(S, first)
		var hp: float = D.hp
		var out: int = S.tick + (240 if how == "still" else 150)   # the tick X is let go, or the rival leaves: well past the idle clock
		var ended: Array = []   # [the tick the brawl ended, why]
		var at: Array = []      # the ticks of his blows
		var met: int = S.tick   # the tick of the last that got through: not a miss, not blocked
		for _k in range(330):
			var i := SimIntent.new()
			var d := SimIntent.new()
			i.lightHeld = not (how == "still" and S.tick >= out)
			d.guard = how == "guard" or (how == "late" and S.tick >= out)
			if S.tick >= out and ended.is_empty():
				if how == "launch":
					DirBrawl.end(S, S.dirS.ex, "launch")
				elif how == "boost" or how == "dodge":
					d.mx = SimMathx.jsign(SimWrap.sdx(S.fighters[0].x, D.x))
					d.sprint = how == "boost"
					d.dodge = how == "dodge" and S.tick % 10 == 0
			if how == "miss" and ended.is_empty():
				D.x = SimWrap.wrap(S.fighters[0].x + float(DirData.contact().offset) + 1.0 * DirInterrupt.BH)   # past a light's reach, inside the brawl's own
			SimCore.step(S, [i, d])
			for e in S.out.fx:
				if e.type == "cue" and String(e.kind) == "blow" and int(e.actor) == 0:
					at.append(S.tick)
				elif e.type == "cue" and String(e.kind) == "brawl_end" and ended.is_empty():
					ended = [S.tick, String(e.text)]
				elif e.type == "damage" and int(e.attacker) == 0 and String(e.kind) != "guard" and ended.is_empty():
					met = S.tick
			S.out.fx.clear()
			S.out.feed.clear()
		var late: int = at.filter(func(t): return t > (out if ended.is_empty() else mini(out, int(ended[0]))) + 3).size()   # (a blow in hand still lands)
		if how == "still":
			var wide: int = 0   # the widest gap once the burst is spent
			for k in range(8, at.size()):
				wide = maxi(wide, int(at[k]) - int(at[k - 1]))
			_expect(at.size() >= 24 and int(at[-1]) >= out - int(b.burst.floorGap) and wide <= int(b.burst.floorGap) + 1 and late == 0 and (ended.is_empty() or int(ended[0]) > out), "X held 4 s on a rival who does nothing: he throws until it's let go (%d blows, the last on %d of %d, the slow ones at most %d apart, %d after), and the brawl ends only then (%s)" % [at.size(), int(at[-1]) if not at.is_empty() else -1, out, wide, late, str(ended)])
			_expect(not ended.is_empty() and String(ended[1]) == "idle" and int(ended[0]) <= out + int(b.idleTicks) + 4, "... and let go, the idle clock runs out as ever (%s)" % str(ended))
		elif how == "guard" or how == "late":
			var by: int = met + int(b.idleTicks) + int(b.burst.floorGap)   # (a blow in hand finishes first)
			_expect(at.size() >= 5 and not ended.is_empty() and String(ended[1]) == "idle" and int(ended[0]) <= by and at.filter(func(t): return not ended.is_empty() and t > int(ended[0]) + 3).is_empty(), "... held into a guard %s: blocked blows don't keep it going, the idle clock runs out from the last that got through (on %d), and nothing is thrown after (%s; %d blows)" % ["from the start" if how == "guard" else "he takes up after 2.5 s", met, str(ended), at.size()])
		elif how == "miss":
			_expect(D.hp == hp and at.size() >= 5 and not ended.is_empty() and String(ended[1]) == "idle" and int(ended[0]) <= S.tick - 330 + int(b.idleTicks) + 4, "... held on somebody just out of reach, none of his %d blows meets them and the idle clock runs out as ever (%s)" % [at.size(), str(ended)])
		else:
			_expect(not ended.is_empty() and int(ended[0]) >= out and int(ended[0]) <= out + 30 and at.filter(func(t): return not ended.is_empty() and t > int(ended[0]) + 3).is_empty(), "... it is no grip: the rival's %s ends it, and X held on throws nothing after (%s; from %d)" % [how, str(ended), out])
		SimCore.dispose(S)


## The computer's held X is a burst and no more: it lets go at the burst's end and chooses again, and its burst doesn't hold the brawl on. Here every
## attack it chooses is a burst, on a rival who does nothing.
func _holdComputer(b: Dictionary) -> void:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 3, {"p1": true, "p2": false}, {"intro": false})
	var C = S.fighters[0]
	var D = S.fighters[1]
	D.ai = null
	for f in S.fighters:
		f.act.v2 = true
		f.ki = 0.0
		f.hp = 100000.0
	D.x = SimWrap.wrap(C.x + 58.0)
	var bl: Dictionary = DirAI.lv().brawl
	var was: float = float(bl.get("burst", 0.0))
	bl["burst"] = 1.0
	var run: int = 0
	var most: int = 0      # the longest it held X, in ticks
	var press: int = -1    # the tick its latest burst was pressed
	var bursts: int = 0
	var after: Array = []  # for each brawl that ran out: the ticks from that press to its end
	var on: int = 0        # the most ticks a brawl went on after a burst's press
	for _k in range(1500):
		SimCore.step(S, [null, SimIntent.new()])
		run = run + 1 if (C.input.lightHeld and DirBrawl.inBrawl(S, C)) else 0
		if run == 1:
			bursts += 1
			press = S.tick
		most = maxi(most, run)
		if press >= 0 and DirBrawl.inBrawl(S, C):
			on = maxi(on, S.tick - press)
		for e in S.out.fx:
			if e.type == "cue" and String(e.kind) == "brawl_end" and press >= 0:
				if String(e.text) == "idle":
					after.append(S.tick - press)
				press = -1
		S.out.fx.clear()
		S.out.feed.clear()
	bl["burst"] = was
	SimCore.dispose(S)
	var full: int = int((b.burst.lands as Array)[-1]) + 2
	_expect(bursts >= 3 and most <= full + 2 and not after.is_empty() and int(after.max()) <= int(b.idleTicks) + 4, "the computer lets go of X at its burst's end (%d bursts, held %d ticks at most) and the brawl runs out as it always has (%s ticks after the press, on a rival who does nothing)" % [bursts, most, str(after)])


## A long hold stays under tapping (the same section): over 4 s on a rival who does nothing, at most 90% of a tap every 8 ticks. Over it, burst.rate drops to 0.07.
func _holdWorth() -> void:
	var dealt: Array = []
	for tapped in [false, true]:
		var S := _pair()
		var hp: float = S.fighters[1].hp
		for t in range(240):
			var i := SimIntent.new()
			i.light = t % 8 == 0 if tapped else t == 0
			i.lightHeld = t % 8 < 3 if tapped else true
			SimCore.step(S, [i, SimIntent.new()])
			S.out.fx.clear()
			S.out.feed.clear()
		dealt.append(hp - S.fighters[1].hp)
		SimCore.dispose(S)
	var share: float = float(dealt[0]) / maxf(1.0, float(dealt[1]))
	_expect(share <= 0.9 and share >= 0.6, "a long hold stays under tapping: X held 4 s does %.1f, X tapped every 8 ticks %.1f (%d%%, at most 90%%)" % [dealt[0], dealt[1], roundi(share * 100.0)])
