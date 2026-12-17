extends SceneTree
## The flee rules' acceptance (brief 5 of the combat overhaul directive; Game Design, docs/design/grab-and-charges.md section 3 and
## docs/design/energy-stamina-body.md section 13), headless, with the rules on for each match by its setup ("flee": true; main's data has
## them off). The golden with the switch off is parity's golden check. Built on the ballistic follow-up (s10); --ballistic forces shots.json's
## ballistic model on as well (Orb's trial build has both).
##   F1  the wind: LT and the stick away spends 6 a second and a full meter is empty in about 17 s; winded, flat out is x0.8 at 900, 3,000 and
##       9,000 units, at level 0 and the top, and when the wind runs out mid-run; winded until the wind is back to 15; flat out toward a rival
##       beyond 4,500 spends nothing (row 13 kept), within 4,500 it spends, and away beyond 4,500 it spends (F1's change; off, it doesn't)
##   R2  opening the gap without flat-out flight (LT, the stick at 0.45) spends openPerSec (4 a second) on every opening tick, and a low wind
##       is empty when the rate says; with flatOutWhenOpening off a flat-out run away spends the plain rate; a held beam that plants him spends
##       nothing (row S); openPerSec 0 spends nothing, as before (Game Design's wave 1 balance read)
##   R3  the wind rests only restDelaySec (1.5 s) after the last spend: it holds 90 ticks after a run and rises on the next; runs of 0.75 s with
##       stops of 1 s never rest between them and the wind keeps falling (with restDelaySec 0 it rises in every stop); a run followed by a real
##       stop (10 s) is back to full
##   F2  the wind rests at 12 x (0.6 + 0.6 x body), x0.85 with the legs battered, standing, circling or closing; not while opening the gap
##       (restWhenOpening true rests, with openPerSec 0: a spend comes first); never inside the running exchange (the computer matches)
##   F3  opening the gap beyond 12.5 bh, no free energy regen; inside 12.5 bh it is untouched; the rules off, untouched everywhere
##   F4  the guard holds through 90 ticks of opening the gap and not after; back on the 13th tick after he stops (12 of turning); a run of 60
##       never drops it; a bolt that reaches a guarding runner after 90 ticks hits (off, or after 50 ticks, it is guarded); the real pad's LB
##       after a run waits the same 12
##   QA  QA's runner from the baseline (orbs_player's flee pad: the stick away, against the computer on the default world, Easy), and the same
##       pad with LT held: every tick as ruled (the wind's spend and rest, no regen beyond mid range while opening, no guard while turned); the
##       LT runner loses all three; QA's stick-only runner reported
##   ST  a fighter who stands and fights is unaffected: two pads fighting, the rules on and off, the same match tick for tick; a fighting pad
##       against the computer never opens the gap or spends wind (the match reported)
##   D   no new draws: a run with the rules on draws what the same run with them off draws; a match with them on replays through text
##   B2  each change is told once, on its tick, with a cue ("winded" / "turned_back", "on" / "off") and a feed line; none while standing and fighting
##   S   a held beam that plants him spends no wind (LT and the stick held); the same hold without the beam spends
##   W   the real sidestep (section 10 row 3) flown winded against a bolt from 2,400, with shots' ballistic model on: the map beside the fresh one
##   M1  the count drains 3 a tick: a one-tick let-go keeps the back turned and it turns again 3 ticks on; 12 ticks stopped give the guard back
##       (the count at 54); 30 clear it; it holds while he is down
##   F5  the escape rolls' penalty through DirData._penalties: 0.25 turned, 0.10 winded, stacked with the legs; none with the rules off; the
##       stack never takes a chance under the floor (0.05) with the rules on, and the rules off leave the wounds' path as it was
##   SL  in the running exchange (a slip's flight among its beats) he never opens the gap: the LT runner against the computer
##   F7  wounds: the runner's wear doesn't fade (out below battered, breath above it) on any tick his back is turned, and does before; the rules
##       off fade it every tick; a fighter whose back never turns fades exactly as with the rules off; a bolt in a turned back wears the core (the
##       part's draw still made), at x1.5 with the lever; not turned, the same part and wear as with the rules off
##   F6  flee.brink loads (turnedBackOpens true, caughtIsDecisive "turnedBack"); the accessors Encounter reads follow the brink and the turned back,
##       and are false with the rules off
##   BATCH  (-- --batch only, not CI's size: 24 full matches, 8 at each level) the computer against the computer on the default planet, the
##       rules on by the setup (R3's rows): a computer is winded in more than 0 of the 24, and no fighter, the chaser included, is winded more
##       than 15% of a match's live time. --open=N and --delay=S override openPerSec and restDelaySec for the batch (Game Design's levers);
##       --levels=easy,hard runs a subset (the first row then reads "more than 0 of those")
## Run from the repo root (import once first):  godot --headless --path . --script res://sim/core/tools/flee_check.gd [-- --ballistic] [--batch [--open=N] [--delay=S] [--levels=L,...]]
## Ends on the verdict line "FLEE: N check(s) failed" (tools/gate.mjs --verdict).

const BH: float = 75.0
const DT: float = 1.0 / 60.0
var fails: int = 0
var checks: int = 0
var QUIET := SimIntent.new()
var CUES: Array = []    # [S.tick, actor, kind, text] of the flee cues, filled by _step0
var FEEDS: Array = []   # [S.tick, tag] of the flee feed lines
const FEED_ENDS: Array = [" IS WINDED", " HAS THE WIND BACK", " RUNS WITH THE BACK TURNED", " TURNS ROUND"]


## The flee cues and feed lines of this tick, into CUES and FEEDS.
func _logCues(S: SimState) -> void:
	for e in S.out.fx:
		if e.type == "cue" and (String(e.kind) == "winded" or String(e.kind) == "turned_back"):
			CUES.append([S.tick, int(e.actor), String(e.kind), String(e.text)])
	for l in S.out.feed:
		for end in FEED_ENDS:
			if String(l.tag).ends_with(end):
				FEEDS.append([S.tick, String(l.tag)])


## The cues of kind and text in CUES: their ticks.
func _cueTicks(kind: String, text: String) -> Array:
	var out: Array = []
	for c in CUES:
		if c[2] == kind and c[3] == text:
			out.append(int(c[0]))
	return out


## The feed lines ending with end in FEEDS: their ticks.
func _feedTicks(end: String) -> Array:
	var out: Array = []
	for l in FEEDS:
		if String(l[1]).ends_with(end):
			out.append(int(l[0]))
	return out


func _ok(cond: bool, what: String) -> void:
	checks += 1
	print(("ok    " if cond else "FAIL  ") + what)
	if not cond:
		fails += 1


func _hold(f, x: float, y: float, vx: float = 0.0, vy: float = 0.0) -> void:
	f.x = SimWrap.wrap(x)
	f.y = y
	f.vx = vx
	f.vy = vy


## The highest of the ground and the water over the span from x0 by dx.
func _top(S: SimState, x0: float, dx: float) -> float:
	var m: float = -INF
	var n: int = int(ceil(absf(dx) / SimConst.COL)) + 1
	for i in range(n + 1):
		var x: float = SimWrap.wrap(x0 + signf(dx) * minf(float(i) * SimConst.COL, absf(dx)))
		m = maxf(m, maxf(WorldTerrain.groundY(S, x), WorldWater.surfaceAt(S, x)))
	return m


## A pad match on the arena: pad 7 drives slot 0 (and pad 8 slot 1 when two), both slots v2; the computer off; the rules on unless extra says.
func _padMatch(extra: Dictionary = {}, two: bool = false) -> Array:
	var hub := SimInputHub.new()
	hub.set_humans(true, two)
	hub.pad_button(7, "south", true)
	hub.pad_button(7, "south", false)
	if two:
		hub.pad_button(8, "south", true)
		hub.pad_button(8, "south", false)
	hub.take_joins()
	hub.set_humans(true, two)
	var su: Dictionary = hub.setup()
	su["intro"] = false
	su["world"] = "arena"
	su["flee"] = true
	su["horde"] = false   # one on one, as written: in Orb's state the data's default is a Pile-On
	for k in extra:
		su[k] = extra[k]
	var S := SimCore.createSim()
	SimCore.newMatch(S, 41, {"p1": false, "p2": false}, su)
	DirInterrupt.si(S.fighters[1], DirInterrupt.BLAST_AT, S.tick)   # a blast press has been made, as in play (DirBlast.rules)
	return [S, hub]


## One tick with the pad's intent for slot 0 (or the given one) and slot 1 held at (xs, ys).
func _step0(S: SimState, hub, xs: float, ys: float, i0 = null) -> void:
	_hold(S.fighters[1], xs, ys)
	SimCore.step(S, [hub.intent(0) if i0 == null else i0, QUIET])
	hub.consumed()
	_logCues(S)
	S.out.fx.clear()
	S.out.feed.clear()


## A start high over dry ground, clear of everything for 1,000 units.
func _start(S: SimState) -> Array:
	var x0: float = 0.0
	while x0 < SimConst.W:
		var dry: bool = true
		var k: float = 0.0
		while k <= 1000.0 and dry:
			var xk: float = SimWrap.wrap(x0 + k)
			dry = WorldWater.surfaceAt(S, xk) <= WorldTerrain.groundY(S, xk)
			k += 50.0
		if dry:
			break
		x0 += 400.0
	return [x0, _top(S, x0, 1000.0) + 6000.0]


func _setLevel(f, k: int) -> void:
	f.tier = [1, 3, 4][k]
	f.power = [0.0, 0.0, 100.0][k]


# ================================================================ F1: the wind

func _rowSpend() -> void:
	var m: Array = _padMatch()
	var S: SimState = m[0]
	var hub = m[1]
	var r = S.fighters[0]
	var at: Array = _start(S)
	_hold(r, at[0], at[1])
	hub.pad_stick(7, 1.0, 0.0)
	hub.pad_trigger(7, "lt", 1.0)
	CUES.clear()
	FEEDS.clear()
	var tick0: int = S.tick
	var backAt: int = -1
	var bad: int = 0
	var spent: int = 0
	var empty: int = -1
	var windedBad: int = 0
	var opened: int = 0
	for t in range(1100):
		var wb: float = r.fle.wind
		_step0(S, hub, r.x - 900.0, r.y)
		if r.fle.opening:
			opened += 1
		if r.fle.spent:
			spent += 1
			if absf(r.fle.wind - maxf(0.0, wb - SimFlee.flatPerSec * DT)) > 1e-9:
				bad += 1
		elif r.fle.wind != wb and wb > 0.0:
			bad += 1
		if empty < 0 and r.fle.wind <= 0.0:
			empty = t + 1
		if backAt < 0 and r.fle.back:
			backAt = S.tick
		if r.fle.winded != (empty >= 0):
			windedBad += 1
	print("  the LT runner: opening the gap %d of 1,100 ticks; spent on %d; empty at tick %d (%.2f s); his speed at the end %.0f" % [opened, spent, empty, float(empty) / 60.0, SimDetMath.hypot(r.vx, r.vy)])
	_ok(bad == 0 and spent >= 1000, "F1: LT and the stick away spends 6 a second on every tick of flat-out flight (%d ticks spent, %d off the rate)" % [spent, bad])
	_ok(empty >= 990 and empty <= 1020, "F1: a full meter is empty in about 17 s (%.2f s)" % (float(empty) / 60.0))
	_ok(windedBad == 0, "F1: winded from the tick the wind reaches 0, and still winded while it stays under 15 (%d ticks off)" % windedBad)
	var wOn: Array = _cueTicks("winded", "on")
	var bOn: Array = _cueTicks("turned_back", "on")
	_ok(wOn == [tick0 + empty] and _feedTicks(" IS WINDED") == wOn and _cueTicks("winded", "off").is_empty(),
		"B2: the runner's wind running out is told once, on its tick, with the cue \"winded\" \"on\" and the feed's IS WINDED (cue ticks %s, line ticks %s, empty at %d)" % [str(wOn), str(_feedTicks(" IS WINDED")), tick0 + empty])
	_ok(bOn == [backAt] and _feedTicks(" RUNS WITH THE BACK TURNED") == bOn, "B2: his back turning is told once, on its tick, with \"turned_back\" \"on\" and the feed's RUNS WITH THE BACK TURNED (%s at %d)" % [str(bOn), backAt])
	SimCore.dispose(S)


## LT and the stick away for n ticks with the rival held gap behind; wind0 the start wind (winded when 0). His speed at the end.
func _windedRun(gap: float, k: int, wind0: float, n: int) -> float:
	var m: Array = _padMatch()
	var S: SimState = m[0]
	var hub = m[1]
	var r = S.fighters[0]
	_setLevel(r, k)
	_setLevel(S.fighters[1], k)
	var at: Array = _start(S)
	_hold(r, at[0], at[1])
	r.fle.wind = wind0
	r.fle.winded = wind0 <= 0.0
	hub.pad_stick(7, 1.0, 0.0)
	hub.pad_trigger(7, "lt", 1.0)
	for t in range(n):
		_step0(S, hub, r.x - gap, r.y)
	var sp: float = SimDetMath.hypot(r.vx, r.vy)
	SimCore.dispose(S)
	return sp


func _rowWinded() -> void:
	var worst: float = 0.0
	var at: String = ""
	var midWorst: float = -1.0
	for k in [0, 2]:
		for gap in [900.0, 3000.0, 9000.0]:
			var fresh: float = _windedRun(gap, k, 100.0, 140)
			var w: float = _windedRun(gap, k, 0.0, 140) / fresh
			var mid: float = _windedRun(gap, k, 1.0, 140) / fresh   # the wind runs out on his tenth tick, in the middle of the run
			if absf(w - 0.8) > absf(worst - 0.8) or at == "":
				worst = w
				at = "level step %d, %d units: %.0f fresh" % [k, int(gap), fresh]
			if midWorst < 0.0 or absf(mid - 0.8) > absf(midWorst - 0.8):
				midWorst = mid
	_ok(absf(worst - 0.8) <= 0.004, "F1: winded, LT and the stick away flies 0.8 of his fresh flat out at 900, 3,000 and 9,000 units, level 0 and the top (furthest off %.4f, %s)" % [worst, at])
	_ok(absf(midWorst - 0.8) <= 0.004, "F1: winded in the middle of a run, the kept top speed slows too (furthest off %.4f)" % midWorst)


func _rowRecover() -> void:
	var m: Array = _padMatch()
	var S: SimState = m[0]
	var hub = m[1]
	var r = S.fighters[0]
	var at: Array = _start(S)
	_hold(r, at[0], at[1])
	r.fle.wind = 0.0
	r.fle.winded = true
	CUES.clear()
	FEEDS.clear()
	var tick0: int = S.tick
	var back: int = -1
	var bad: int = 0
	var rate: float = SimFlee.restPerSec * (SimFlee.bodyRegen0 + SimFlee.bodyRegen1)
	for t in range(120):
		var wb: float = r.fle.wind
		_step0(S, hub, at[0] - 900.0, at[1])
		if absf(r.fle.wind - minf(SimFlee.windMax, wb + rate * DT)) > 1e-9:
			bad += 1
		if back < 0 and not r.fle.winded:
			back = t + 1
			if r.fle.wind < SimFlee.recoverAt or wb >= SimFlee.recoverAt:
				bad += 1000
	_ok(bad == 0 and back > 0, "F1: standing still, the winded fighter rests at 14.4 a second and is winded until the wind is back to 15 (tick %d, %.2f s; %d off)" % [back, float(back) / 60.0, bad])
	var wOff: Array = _cueTicks("winded", "off")
	_ok(wOff == [tick0 + back] and _feedTicks(" HAS THE WIND BACK") == wOff, "B2: the wind back is told once, on its tick, with \"winded\" \"off\" and the feed's HAS THE WIND BACK (%s, back at %d)" % [str(wOff), tick0 + back])
	SimCore.dispose(S)


## LT and the stick (dir: 1 away, -1 toward) for 120 ticks with the rival held gap from him on his line (positive: behind him). Returns
## [spent ticks, wind at the end, ticks spent at the flat-out rate, ticks spent at the opening rate] from a start of 50.
func _flatToward(gap: float, dir: float) -> Array:
	var m: Array = _padMatch()
	var S: SimState = m[0]
	var hub = m[1]
	var r = S.fighters[0]
	var at: Array = _start(S)
	_hold(r, at[0], at[1])
	r.fle.wind = 50.0
	hub.pad_stick(7, 1.0, 0.0)
	hub.pad_trigger(7, "lt", 1.0)
	var spent: int = 0
	var atFlat: int = 0
	var atOpen: int = 0
	for t in range(120):
		var wb: float = r.fle.wind
		_step0(S, hub, r.x - dir * gap, r.y)
		if r.fle.spent:
			spent += 1
			if absf(r.fle.wind - (wb - SimFlee.flatPerSec * DT)) <= 1e-9:
				atFlat += 1
			elif absf(r.fle.wind - (wb - SimFlee.openPerSec * DT)) <= 1e-9:
				atOpen += 1
	var out: Array = [spent, r.fle.wind, atFlat, atOpen]
	SimCore.dispose(S)
	return out


func _rowRow13() -> void:
	var toward: Array = _flatToward(9000.0, -1.0)
	_ok(int(toward[0]) == 0 and float(toward[1]) >= 50.0, "F1, row 13 kept: flat out toward a rival 9,000 units off spends nothing (%d ticks spent; the wind %.2f from 50)" % [int(toward[0]), float(toward[1])])
	var chase: Array = _flatToward(3000.0, -1.0)
	_ok(int(chase[0]) >= 115, "F1, row 13 kept: flat out toward a rival within 4,500 spends (chasing tires: %d of 120 ticks; the wind %.2f)" % [int(chase[0]), float(chase[1])])
	var away: Array = _flatToward(9000.0, 1.0)
	var keep: bool = SimFlee.flatWhenOpening
	var keepOpen: float = SimFlee.openPerSec
	SimFlee.flatWhenOpening = false
	var plain: Array = _flatToward(9000.0, 1.0)
	SimFlee.openPerSec = 0.0
	var before: Array = _flatToward(9000.0, 1.0)
	SimFlee.flatWhenOpening = keep
	SimFlee.openPerSec = keepOpen
	_ok(int(away[0]) >= 110 and int(away[2]) == int(away[0]) and int(before[0]) == 0, "F1's change: flat out away from a rival 9,000 units off spends the flat-out rate while it opens the gap (%d of 120 ticks, all at 6 a second); with flatOutWhenOpening off and openPerSec 0, as before, %d" % [int(away[0]), int(before[0])])
	_ok(SimFlee.openPerSec > 0.0 and int(plain[0]) >= 110 and int(plain[3]) == int(plain[0]), "R2: with flatOutWhenOpening off, the same run away spends the plain opening rate instead (%d of 120 ticks, %d at %.0f a second)" % [int(plain[0]), int(plain[3]), SimFlee.openPerSec])


# ================================================================ R3: the rest waits after a spend

## The pad through phases [[ticks, flat out away or standing], ...] with the rival held 900 behind on his line from the start; from wind0.
## Returns [{tick, wind, spent}] per tick.
func _windPhases(phases: Array, wind0: float) -> Array:
	var m: Array = _padMatch()
	var S: SimState = m[0]
	var hub = m[1]
	var r = S.fighters[0]
	var at: Array = _start(S)
	_hold(r, at[0], at[1])
	r.fle.wind = wind0
	var x1: float = at[0] - 900.0
	var out: Array = []
	var t: int = 0
	for ph in phases:
		var run: bool = bool(ph[1])
		hub.pad_stick(7, 1.0 if run else 0.0, 0.0)
		hub.pad_trigger(7, "lt", 1.0 if run else 0.0)
		for k in range(int(ph[0])):
			_step0(S, hub, x1, at[1])
			out.append({"t": t, "wind": r.fle.wind, "spent": r.fle.spent})
			t += 1
	SimCore.dispose(S)
	return out


## Ticks from the last spend to the first rise after it (0: no rise), in a trace.
func _waitAfter(tr: Array) -> int:
	var last: int = -1
	for e in tr:
		if bool(e.spent):
			last = int(e.t)
	if last < 0:
		return -1
	for i in range(last + 1, tr.size()):
		if float(tr[i].wind) > float(tr[i - 1].wind):
			return i - last
	return 0


func _rowDelay() -> void:
	var D: int = SimFlee.restDelayTicks
	var one: Array = _windPhases([[60, true], [300, false]], 100.0)
	var gap: int = _waitAfter(one)
	_ok(D == 90 and gap == D + 1, "R3: after a run the wind holds for restDelaySec (%.1f s, %d ticks) and rests from the next tick (first rise %d ticks after the last spend)" % [SimFlee.restDelaySec, D, gap])
	# repeated short runs: 45 ticks flat out, 60 ticks stopped (1 s, under the delay), six times
	var cyc: Array = []
	for k in range(6):
		cyc.append([45, true])
		cyc.append([60, false])
	var rep: Array = _windPhases(cyc, 100.0)
	var rises: int = 0
	for i in range(1, rep.size()):
		if float(rep[i].wind) > float(rep[i - 1].wind):
			rises += 1
	var keep: float = SimFlee.restDelaySec
	var keepT: int = SimFlee.restDelayTicks
	SimFlee.restDelaySec = 0.0
	SimFlee.restDelayTicks = 0
	var rep0: Array = _windPhases(cyc, 100.0)
	var gap0: int = _waitAfter(_windPhases([[60, true], [300, false]], 100.0))
	SimFlee.restDelaySec = keep
	SimFlee.restDelayTicks = keepT
	var rises0: int = 0
	for i in range(1, rep0.size()):
		if float(rep0[i].wind) > float(rep0[i - 1].wind):
			rises0 += 1
	print("  R3: six runs of 45 ticks with 60-tick stops: the wind %.2f at the end, rose on %d ticks; with restDelaySec 0: %.2f, rose on %d" % [float(rep[rep.size() - 1].wind), rises, float(rep0[rep0.size() - 1].wind), rises0])
	_ok(rises == 0 and float(rep[rep.size() - 1].wind) < float(rep0[rep0.size() - 1].wind), "R3: repeated short runs add up: runs of 0.75 s with 1 s stops never rest between them (rose on %d ticks; the wind %.2f, against %.2f with no delay)" % [rises, float(rep[rep.size() - 1].wind), float(rep0[rep0.size() - 1].wind)])
	_ok(rises0 > 0 and gap0 == 1, "R3: with restDelaySec 0 the wind rests the tick after the last spend, as before (first rise %d tick after; it rose on %d ticks of the same cycles)" % [gap0, rises0])
	var full: Array = _windPhases([[120, true], [600, false]], 100.0)
	var low: float = 100.0
	for e in full:
		low = minf(low, float(e.wind))
	_ok(low < 90.0 and float(full[full.size() - 1].wind) >= SimFlee.windMax, "R3: one run followed by a real stop still recovers in full (down to %.2f, back to %.2f after 10 s)" % [low, float(full[full.size() - 1].wind)])


# ================================================================ F2: resting

## The stick (sx, sy) with LT (lt) for n ticks, the rival held 900 behind on his line at the start's height; from a wind of 50, the body share
## and the legs as given. Returns {rest (ticks the wind rose), still (ticks it held), off (ticks off the rate when it rose), opening}.
func _rest(sx: float, sy: float, lt: float, body: float = 1.0, legs: bool = false, n: int = 60, wind0: float = 50.0) -> Dictionary:
	var m: Array = _padMatch()
	var S: SimState = m[0]
	var hub = m[1]
	var r = S.fighters[0]
	var at: Array = _start(S)
	_hold(r, at[0], at[1])
	r.fle.wind = wind0
	r.hp = r.maxhp * body
	if legs:
		r.wear[SimWounds.LEGS] = int((r.wd.stageAt[1] + r.wd.stageAt[2]) / 2)
		r.stage[SimWounds.LEGS] = 2
		r.breathT = S.T + 100.0   # no second breath in the run
	var rate: float = SimFlee.restPerSec * (SimFlee.bodyRegen0 + SimFlee.bodyRegen1 * body) * (SimFlee.legsMul if legs else 1.0)
	hub.pad_stick(7, sx, sy)
	hub.pad_trigger(7, "lt", lt)
	var out := {"rest": 0, "still": 0, "off": 0, "opening": 0, "rate": rate, "restOpen": 0, "openSpent": 0, "openOff": 0, "empty": -1, "windedBad": 0, "firstOpen": -1, "windOpen": 0.0}
	var x1: float = at[0] - 900.0
	for t in range(n):
		var wb: float = r.fle.wind
		_step0(S, hub, x1, at[1])
		if r.fle.opening:
			out.opening += 1
			if out.firstOpen < 0:
				out.firstOpen = t
				out.windOpen = wb
			if r.fle.spent:
				out.openSpent += 1
				if absf(r.fle.wind - maxf(0.0, wb - SimFlee.openPerSec * DT)) > 1e-9:
					out.openOff += 1
		if out.empty < 0 and r.fle.wind <= 0.0:
			out.empty = t + 1
		if out.empty >= 0 and r.fle.wind < SimFlee.recoverAt and not r.fle.winded:
			out.windedBad += 1
		if r.fle.wind > wb:
			out.rest += 1
			if r.fle.opening:
				out.restOpen += 1
			if absf(r.fle.wind - minf(SimFlee.windMax, wb + rate * DT)) > 1e-9:
				out.off += 1
		elif r.fle.wind == wb:
			out.still += 1
	SimCore.dispose(S)
	return out


func _rowRest() -> void:
	var a: Dictionary = _rest(0.0, 0.0, 0.0)
	var b: Dictionary = _rest(0.0, 0.0, 0.0, 0.5)
	var c: Dictionary = _rest(0.0, 0.0, 0.0, 1.0, true)
	_ok(a.rest == 60 and a.off == 0 and b.rest == 60 and b.off == 0 and c.rest == 60 and c.off == 0,
		"F2: standing, the wind rests at 12 x (0.6 + 0.6 x body): %.1f a second at a full body, %.1f at half, %.2f with the legs battered (off the rate: %d, %d, %d)" % [a.rate, b.rate, c.rate, a.off, b.off, c.off])
	var close: Dictionary = _rest(-1.0, 0.0, 0.0)   # the stick toward the rival (he is held 900 behind: toward is -1)
	var circ: Dictionary = _rest(0.0, 1.0, 0.0)
	_ok(close.rest == 60 and close.off == 0 and circ.rest == 60 and circ.off == 0, "F2: closing in or circling (the stick toward him, or up), the wind rests at the same rate (%d and %d of 60 ticks)" % [close.rest, circ.rest])
	# opening the gap without flat-out flight: LT with the stick at 0.45 (flat out needs it past 0.5)
	var open: Dictionary = _rest(0.45, 0.0, 1.0, 1.0, false, 120)
	_ok(open.opening >= 100 and open.restOpen == 0 and open.openSpent == open.opening and open.openOff == 0,
		"R2: opening the gap without flat-out flight (LT, the stick at 0.45) spends %.0f a second on every opening tick and never rests (%d ticks opening, spent on %d, %d off the rate, rose on %d; it rested on the %d ramp-up ticks before)" % [SimFlee.openPerSec, open.opening, open.openSpent, open.openOff, open.restOpen, open.rest])
	var low: Dictionary = _rest(0.45, 0.0, 1.0, 1.0, false, 240, 10.0)
	var lowAfter: int = int(low.empty) - int(low.firstOpen)
	var lowWant: int = int(ceil(float(low.windOpen) / (SimFlee.openPerSec * DT) - 1e-9))
	print("  R2: from a wind of 10, LT and the stick at 0.45: the gap opens on tick %d with the wind at %.2f (it rested on the way up), empty on tick %d: %d ticks of opening (%.2f s; the rate's own %d)" % [low.firstOpen, low.windOpen, low.empty, lowAfter, float(lowAfter) / 60.0, lowWant])
	_ok(low.firstOpen >= 0 and absi(lowAfter - lowWant) <= 1 and low.windedBad == 0, "R2: the wind is spent at 4 a second from the tick the gap opens: %.2f is empty in %d ticks (%.2f s; the rate's own %d), winded from that tick" % [low.windOpen, lowAfter, float(lowAfter) / 60.0, lowWant])
	var keep: bool = SimFlee.restWhenOpening
	var keepOpen: float = SimFlee.openPerSec
	SimFlee.restWhenOpening = true
	var spendsFirst: Dictionary = _rest(0.45, 0.0, 1.0, 1.0, false, 120)
	SimFlee.openPerSec = 0.0
	var lever: Dictionary = _rest(0.45, 0.0, 1.0, 1.0, false, 120)
	SimFlee.restWhenOpening = keep
	var asWas: Dictionary = _rest(0.45, 0.0, 1.0, 1.0, false, 120)
	SimFlee.openPerSec = keepOpen
	_ok(lever.restOpen >= 100 and spendsFirst.restOpen == 0 and spendsFirst.openSpent >= 100, "F2: with restWhenOpening true and openPerSec 0, the same run rests while it opens the gap (%d of 120 ticks); with openPerSec above 0 the spend comes first (rested %d, spent %d)" % [lever.restOpen, spendsFirst.restOpen, spendsFirst.openSpent])
	_ok(asWas.opening >= 100 and asWas.openSpent == 0 and asWas.restOpen == 0, "R2: with openPerSec 0 the same run spends nothing and doesn't rest while it opens the gap, as before (%d ticks opening, spent %d, rose %d)" % [asWas.opening, asWas.openSpent, asWas.restOpen])


# ================================================================ F3: energy

## LT and the stick away from 600 units off a rival held still. Returns {inside, far (ticks opening inside and beyond 12.5 bh), insideOff,
## farRose (ticks off the rule)}.
func _energyRun(flee: bool) -> Dictionary:
	var m: Array = _padMatch({"flee": flee})
	var S: SimState = m[0]
	var hub = m[1]
	var r = S.fighters[0]
	var at: Array = _start(S)
	_hold(r, at[0] + 600.0, at[1])
	r.ki = 50.0
	hub.pad_stick(7, 1.0, 0.0)
	hub.pad_trigger(7, "lt", 1.0)
	var out := {"inside": 0, "far": 0, "insideOff": 0, "farRose": 0, "all": 0, "allOff": 0, "g0": -1.0}
	for t in range(90):
		var kb: float = r.ki
		_step0(S, hub, at[0], at[1])
		var gain: float = r.ki - kb
		if out.g0 < 0.0:
			out.g0 = gain   # the free regen per tick, as the first tick has it (inside mid range, not yet opening)
		out.all += 1
		if absf(gain - out.g0) > 1e-9:
			out.allOff += 1
		if flee and r.fle.opening:
			if r.fle.far:
				out.far += 1
				if gain != 0.0:
					out.farRose += 1
			else:
				out.inside += 1
				if absf(gain - out.g0) > 1e-9:
					out.insideOff += 1
	SimCore.dispose(S)
	return out


func _rowEnergy() -> void:
	var on: Dictionary = _energyRun(true)
	var off: Dictionary = _energyRun(false)
	_ok(on.far >= 60 and on.farRose == 0, "F3: opening the gap beyond 12.5 bh, no energy comes back (%d ticks; it rose on %d)" % [on.far, on.farRose])
	_ok(on.inside >= 1 and on.insideOff == 0 and absf(on.g0 - off.g0) < 1e-12 and on.g0 > 0.0, "F3: opening the gap inside 12.5 bh, energy comes back as it does with the rules off (%.2f a second; %d ticks; off on %d)" % [on.g0 * 60.0, on.inside, on.insideOff])
	_ok(off.allOff == 0, "F3: with the rules off, the same run gets the same regen on every tick (off on %d of %d)" % [off.allOff, off.all])


# ================================================================ F4: the turned back

## A raw v2 intent for slot 0: the guard held, and flat out away (dash, the stick at mx) or not.
func _guardIntent(mx: float, dash: bool) -> SimIntent:
	var i := SimIntent.new()
	i.guard = true
	i.mx = mx
	i.dash = dash
	i.stanceMask = SimStance.DEFENSIVE
	return i


## The guard held while flying flat out away for runT ticks, then held with the stick at rest. Returns {first (the first tick opening), lost (the
## first tick his stance is not the guard), stop (the first tick not opening after the run), back (the first tick after it in the guard again),
## dropped (ticks off the guard while he opened for less than 90)}.
func _guardRun(runT: int, flee: bool = true) -> Dictionary:
	var m: Array = _padMatch({"flee": flee})
	var S: SimState = m[0]
	var hub = m[1]
	var r = S.fighters[0]
	var at: Array = _start(S)
	_hold(r, at[0], at[1])
	var out := {"first": -1, "lost": -1, "stop": -1, "back": -1, "early": 0, "on": [], "off": [], "fOn": [], "fOff": [], "tick0": S.tick}
	CUES.clear()
	FEEDS.clear()
	var go: SimIntent = _guardIntent(1.0, true)
	var rest: SimIntent = _guardIntent(0.0, false)
	for t in range(runT + 60):
		var i0: SimIntent = go if t < runT else rest
		var c := SimIntent.new()
		SimIntent.applyIntent(c, i0)
		_step0(S, hub, at[0] - 900.0, at[1], c)
		var opening: bool = r.fle.opening if flee else false
		if opening and out.first < 0:
			out.first = t
		if r.stance != 1.0:
			if out.lost < 0:
				out.lost = t
			if out.first >= 0 and t - out.first < SimFlee.afterTicks:
				out.early += 1
		if t >= runT and out.stop < 0 and not opening:
			out.stop = t
		if out.stop >= 0 and t > out.stop and r.stance == 1.0 and out.back < 0:
			out.back = t
	for c in _cueTicks("turned_back", "on"):
		out.on.append(c - int(out.tick0) - 1)   # as the loop's t
	for c in _cueTicks("turned_back", "off"):
		out.off.append(c - int(out.tick0) - 1)
	for c in _feedTicks(" RUNS WITH THE BACK TURNED"):
		out.fOn.append(c - int(out.tick0) - 1)
	for c in _feedTicks(" TURNS ROUND"):
		out.fOff.append(c - int(out.tick0) - 1)
	SimCore.dispose(S)
	return out


func _rowGuard() -> void:
	var g: Dictionary = _guardRun(150)
	var after: int = int(g.lost) - int(g.first)
	var turn: int = int(g.back) - int(g.stop)
	print("  the guard and flat out away: opening from tick %d, the guard lost at tick %d, stopped opening at tick %d, the guard back at tick %d" % [g.first, g.lost, g.stop, g.back])
	_ok(g.first >= 0 and after == SimFlee.afterTicks and g.early == 0, "F4: the guard holds through 90 ticks of opening the gap and is gone on the 91st (lost %d ticks after the first)" % after)
	_ok(turn == SimFlee.turnTicks + 1, "F4: and back on the 13th tick after the first tick he isn't opening the gap: 12 ticks of turning after he stops (%d)" % turn)
	_ok(g.on == [int(g.lost) - 1] and g.off == [int(g.back) - 1] and g.fOn == g.on and g.fOff == g.off,
		"B2: the back turning and turning round are told once each, with their feed lines, on the tick before the guard goes and the tick before it comes back (on %s, off %s; the guard lost at %d, back at %d)" % [str(g.on), str(g.off), g.lost, g.back])
	var short: Dictionary = _guardRun(60)
	_ok(short.first >= 0 and short.lost < 0 and short.on.is_empty(), "F4: a run of 60 ticks never drops the guard, and tells nothing (lost at %d; cues %s)" % [short.lost, str(short.on)])
	var off: Dictionary = _guardRun(150, false)
	_ok(off.lost < 0, "F4: the rules off, the guard holds through the whole run (lost at %d)" % off.lost)


## A guarding runner moving 1,000 a second away, his stick away, the shooter held 300 behind; after runT ticks a bolt at him. The shot's outcome.
func _shotAtRunner(runT: int, flee: bool) -> String:
	var m: Array = _padMatch({"flee": flee})
	var S: SimState = m[0]
	var hub = m[1]
	var r = S.fighters[0]
	var at: Array = _start(S)
	var x: float = at[0]
	var outcome: String = ""
	var sh = null
	for t in range(runT + 120):
		x += 1000.0 * DT
		_hold(r, x, at[1], 1000.0, 0.0)
		_hold(S.fighters[1], x - 300.0, at[1])
		if t == runT:
			sh = SimShots.fire(S, 1, "bolt", {"target": 0})
		var c := SimIntent.new()
		SimIntent.applyIntent(c, _guardIntent(1.0, false))
		SimCore.step(S, [c, QUIET])
		hub.consumed()
		for e in S.out.fx:
			if e.type == "shot_hit" and sh != null and int(e.id) == sh.id:
				outcome = String(e.outcome)
		S.out.fx.clear()
		S.out.feed.clear()
		if outcome != "":
			break
	SimCore.dispose(S)
	return outcome if outcome != "" else ("not fired" if sh == null else "no touch")


func _rowShot() -> void:
	var on: String = _shotAtRunner(100, true)
	var off: String = _shotAtRunner(100, false)
	var early: String = _shotAtRunner(50, true)
	_ok(on == "hit" and off == "guard" and early == "guard", "F4: a bolt that reaches a guarding runner after 100 ticks of opening the gap hits ('%s'); the rules off it is guarded ('%s'), and after 50 ticks too ('%s')" % [on, off, early])


## The real pad: LT and the stick away for 120 ticks, then both let go and LB pressed: the first tick in the guard, from the first tick not opening.
func _rowPadGuard() -> void:
	var lat: int = _padGuardAt(false)
	var on: int = _padGuardAt(true)
	print("  the real pad: LB pressed as LT and the stick are let go: in the guard %d ticks after with the rules off, %d with them on" % [lat, on])
	_ok(lat <= 1 and on == SimFlee.turnTicks + 1, "F4, the real pad: after 120 ticks of LT and the stick away, LB pressed as both are let go holds from the 13th tick after he stops opening (%d; with the rules off, %d)" % [on, lat])


## ... the first tick in the guard, counted from the first tick he isn't opening the gap (from the release with the rules off).
func _padGuardAt(flee: bool) -> int:
	var m: Array = _padMatch({"flee": flee})
	var S: SimState = m[0]
	var hub = m[1]
	var r = S.fighters[0]
	var at: Array = _start(S)
	_hold(r, at[0], at[1])
	hub.pad_stick(7, 1.0, 0.0)
	hub.pad_trigger(7, "lt", 1.0)
	var stop: int = -1
	var guardAt: int = -1
	var lostDuringRun: bool = false
	for t in range(200):
		if t == 120:
			hub.pad_stick(7, 0.0, 0.0)
			hub.pad_trigger(7, "lt", 0.0)
			hub.pad_button(7, "lb", true)
		_step0(S, hub, r.x - 900.0, r.y)
		if t >= 120 and stop < 0 and (not flee or not r.fle.opening):
			stop = t
		if stop >= 0 and guardAt < 0 and r.stance == 1.0:
			guardAt = t
	hub.pad_button(7, "lb", false)
	SimCore.dispose(S)
	return guardAt - stop if stop >= 0 and guardAt >= 0 else -1


# ================================================================ S: a held beam's plant

## LT and the stick away, with or without a stick beam held (RB and the right stick, as Encounter's beam_front_check holds one), 3,000 units from the
## rival, for 120 ticks, the beam trial's stationary front on. Returns {planted (ticks the director's holdMove planted him), spentPlanted, spent}.
func _beamPlant(beam: bool) -> Dictionary:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 11, {"p1": false, "p2": false}, {"intro": false, "world": "arena", "flee": true, "horde": false})
	for f in S.fighters:
		f.ai = null
		f.act.v2 = true
		f.hp = 100000.0
		f.ki = 100.0
	var r = S.fighters[0]
	S.fighters[1].x = SimWrap.wrap(r.x + 3000.0)
	S.fighters[1].y = r.y
	r.fle.wind = 50.0
	var out := {"planted": 0, "spentPlanted": 0, "spent": 0}
	for t in range(121):
		var h := SimIntent.new()
		if beam:
			h.rsStart = t == 0
			h.rsHeld = true
			h.rsDir = SimStrikeRead.RIGHT
			h.rsMask = DirStick.RB
			h.stanceMask = DirStick.RB
		h.mx = -1.0
		h.dash = true
		var planted: bool = SimDir.holdMove(S, r) < 1.0
		SimCore.step(S, [h, SimIntent.new()])
		S.out.fx.clear()
		S.out.feed.clear()
		if r.fle.spent:
			out.spent += 1
		if planted:
			out.planted += 1
			if r.fle.spent:
				out.spentPlanted += 1
	SimCore.dispose(S)
	return out


func _rowBeamPlant() -> void:
	DirStick.setForce(1)
	DirBeamPlay.setFrontForce(1)
	var bs: Dictionary = DirBeam._bs()
	var bsWas = bs.get("enabled", false)
	bs["enabled"] = true
	var cfg: Dictionary = DirBeamPlay.frontCfg()
	var stWas = cfg.get("stationary", false)
	cfg["stationary"] = true
	var held: Dictionary = _beamPlant(true)
	var plain: Dictionary = _beamPlant(false)
	cfg["stationary"] = stWas
	bs["enabled"] = bsWas
	DirBeamPlay.setFrontForce(-1)
	DirStick.setForce(-1)
	SimInputData.load_and_apply()
	_ok(held.planted >= 60 and held.spentPlanted == 0 and plain.spent >= 110, "S: planted by a held beam (the director's holdMove, %d of 121 ticks), LT and the stick spend no wind (%d); the same without the beam spends (%d of 121)" % [held.planted, held.spentPlanted, plain.spent])


# ================================================================ W: the real sidestep, winded

var UPY: float = 0.0   # the pad stick's y that flies him up (calibrated)


func _calibrate() -> void:
	var m: Array = _padMatch()
	var S: SimState = m[0]
	var hub = m[1]
	var at: Array = _start(S)
	_hold(S.fighters[0], at[0], at[1])
	for t in range(5):
		_step0(S, hub, at[0] - 3000.0, at[1])
		_hold(S.fighters[0], at[0], at[1])
	hub.pad_stick(7, 0.0, 1.0)
	hub.pad_trigger(7, "lt", 1.0)
	for t in range(12):
		_step0(S, hub, at[0] - 3000.0, at[1])
	UPY = 1.0 if S.fighters[0].y > at[1] else -1.0
	SimCore.dispose(S)


## ballistic_check's real sidestep (LT and up held `held` ticks from s0, through the pad) against a bolt fired from dist; winded or fresh. The shot's end.
func _realSide(dist: float, s0: int, held: int, v: int, winded: bool) -> Dictionary:
	var m: Array = _padMatch()
	var S: SimState = m[0]
	var hub = m[1]
	var at: Array = _start(S)
	var x0: float = at[0]
	var y: float = at[1] + 37.0 * float(v)
	var xs: float = x0 - dist
	var r = S.fighters[0]
	_hold(r, x0, y)
	for t in range(3):
		_step0(S, hub, xs, y)
		_hold(r, x0, y)
	if winded:
		r.fle.wind = 0.0
		r.fle.winded = true
	var sh = SimShots.fire(S, 1, "bolt", {"target": 0})
	var out := {"cause": "", "t": 0, "winded": true}
	if sh == null:
		out.cause = "not fired"
		SimCore.dispose(S)
		return out
	for t in range(800):
		if t == s0:
			hub.pad_stick(7, 0.0, UPY)
			hub.pad_trigger(7, "lt", 1.0)
		if t == s0 + held:
			hub.pad_trigger(7, "lt", 0.0)
			hub.pad_stick(7, 0.0, 0.0)
		_hold(S.fighters[1], xs, y)
		SimCore.step(S, [hub.intent(0), QUIET])
		hub.consumed()
		out.t = t + 1
		if winded and t >= s0 and t < s0 + held and not r.fle.winded:
			out.winded = false
		for e in S.out.fx:
			if e.type == "shot_end" and int(e.id) == sh.id:
				out.cause = String(e.cause)
		S.out.fx.clear()
		S.out.feed.clear()
		if sh.dead:
			break
	SimCore.dispose(S)
	return out


func _rowWindedSidestep() -> void:
	var was: int = SimShots.ballisticOverride
	SimShots.ballisticOverride = 1
	_calibrate()
	var maps: Array = []
	var fulls: Array = []
	var still: bool = true
	var stayed: bool = true
	for winded in [false, true]:
		var base: Dictionary = _realSide(2400.0, 10000, 0, 0, winded)
		var A: int = int(base.t) - 1
		if String(base.cause) != "hit":
			still = false
		var map: Array = []
		var full: int = 0
		for N in range(1, 31):
			if A - N < 0:
				continue
			var dg: int = 0
			for v in range(10):
				var rr: Dictionary = _realSide(2400.0, A - N, 15, v, winded)
				if String(rr.cause) != "hit":
					dg += 1
				if not bool(rr.winded):
					stayed = false
			map.append("%d:%d" % [N, dg])
			if dg == 10:
				full += 1
		maps.append(", ".join(map))
		fulls.append(full)
	SimShots.ballisticOverride = was
	print("  W: the real sidestep (LT and up held 15) against a bolt from 2,400, pressed N ticks before it arrives : dodged of 10")
	print("    fresh:  %s" % maps[0])
	print("    winded: %s" % maps[1])
	_ok(still and stayed, "W: the real sidestep flown winded (reported): starts dodged 10 of 10, fresh %d, winded %d (the bolt hits a still target in both; winded through every sidestep)" % [fulls[0], fulls[1]])


# ================================================================ M1: the draining count

## The guard and flat out away through phases [[ticks, running], ...]: per tick [opening, openT, in the guard].
func _phases(phases: Array) -> Array:
	var m: Array = _padMatch()
	var S: SimState = m[0]
	var hub = m[1]
	var r = S.fighters[0]
	var at: Array = _start(S)
	_hold(r, at[0], at[1])
	var go: SimIntent = _guardIntent(1.0, true)
	var rest: SimIntent = _guardIntent(0.0, false)
	var out: Array = []
	for ph in phases:
		for k in range(int(ph[0])):
			var c := SimIntent.new()
			SimIntent.applyIntent(c, go if bool(ph[1]) else rest)
			_step0(S, hub, at[0] - 900.0, at[1], c)
			out.append([r.fle.opening, r.fle.openT, r.stance == 1.0])
	SimCore.dispose(S)
	return out


func _rowDrain() -> void:
	var tr: Array = _phases([[100, true], [1, false], [10, true], [40, false]])
	var rel: int = 100   # the let-go tick
	var guardBack: int = 0
	for t in range(rel, rel + 11):
		if bool(tr[t][2]):
			guardBack += 1
	var again: int = -1
	for t in range(rel + 1, rel + 11):
		if int(tr[t][1]) == SimFlee.afterTicks:
			again = t - rel
			break
	_ok(int(tr[rel][1]) == SimFlee.afterTicks - SimFlee.drain and guardBack == 0 and again == 3,
		"M1: a one-tick let-go takes 3 off the count (%d), the guard doesn't come back (%d ticks in it), and the count is full again 3 ticks on (%d)" % [int(tr[rel][1]), guardBack, again])
	var st: int = rel + 11   # the long stop's first tick
	var back: int = -1
	for t in range(st, st + 40):
		if back < 0 and bool(tr[t][2]):
			back = t - st
	_ok(back == SimFlee.turnTicks + 1 and int(tr[st + 11][1]) == SimFlee.afterTicks - 12 * SimFlee.drain and int(tr[st + 29][1]) == 0 and int(tr[st + 28][1]) > 0,
		"M1: stopped, the guard is back on the 13th tick (%d) with the count at %d after 12 ticks, and 30 ticks clear it (%d after 29, %d after 30)" % [back, int(tr[st + 11][1]), int(tr[st + 28][1]), int(tr[st + 29][1])])


func _rowHold() -> void:
	var m: Array = _padMatch()
	var S: SimState = m[0]
	var hub = m[1]
	var r = S.fighters[0]
	var at: Array = _start(S)
	_hold(r, at[0], at[1])
	for t in range(100):
		var c := SimIntent.new()
		SimIntent.applyIntent(c, _guardIntent(1.0, true))
		_step0(S, hub, at[0] - 900.0, at[1], c)
	var full: int = r.fle.openT
	r.state = "down"
	r.stateT = 0.0
	var downT: int = 0
	var moved: int = 0
	while r.state == "down" and downT < 200:
		var c2 := SimIntent.new()
		SimIntent.applyIntent(c2, _guardIntent(1.0, true))
		_step0(S, hub, at[0] - 900.0, at[1], c2)
		if r.state == "down":
			downT += 1
			if r.fle.openT != full:
				moved += 1
	SimCore.dispose(S)
	_ok(full == SimFlee.afterTicks and downT >= 30 and moved == 0, "M1: the count holds while he isn't under his own control (down %d ticks: it moved on %d; %d before)" % [downT, moved, full])


# ================================================================ F5: the escape rolls' penalty

func _rowEscape() -> void:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 41, {"p1": false, "p2": false}, {"intro": false, "world": "arena", "flee": true, "horde": false})
	var r = S.fighters[0]
	var got: Array = []
	for st in [[false, false, false], [true, false, false], [false, true, false], [true, true, false], [true, true, true]]:
		r.fle.back = bool(st[0])
		r.fle.winded = bool(st[1])
		r.stage[SimWounds.LEGS] = 2 if bool(st[2]) else 0
		var ctx: Dictionary = {}
		DirData._penalties(ctx, r)
		got.append(float(ctx.slipPen))
	# the floor kept: the full stack (0.45) from 0.30 stops at 0.05; from 0.62, 0.17; a chance already under it (0.03) isn't taken lower; the attacker's side stops at 0.95
	var full: Dictionary = {}
	DirData._penalties(full, r)
	var fl: Array = [DirData._adjust(0.30, full, "escape"), DirData._adjust(0.62, full, "escape"), DirData._adjust(0.03, full, "escape"), DirData._adjust(0.80, full, "attacker_escape")]
	r.stage[SimWounds.LEGS] = 0
	SimCore.dispose(S)
	var T := SimCore.createSim()
	SimCore.newMatch(T, 41, {"p1": false, "p2": false}, {"intro": false, "world": "arena", "flee": false, "horde": false})
	var ctx2: Dictionary = {}
	T.fighters[0].stage[SimWounds.LEGS] = 2
	DirData._penalties(ctx2, T.fighters[0])
	var offLegs: float = DirData._adjust(0.08, ctx2, "escape")   # the rules off: the wounds' path as it was, down to 0
	T.fighters[0].stage[SimWounds.LEGS] = 0
	var ctx3: Dictionary = {}
	DirData._penalties(ctx3, T.fighters[0])
	var off: float = float(ctx3.slipPen)
	SimCore.dispose(T)
	var want: Array = [0.0, 0.25, 0.1, 0.35, 0.45]
	var near: bool = got.size() == want.size()
	for q in range(mini(got.size(), want.size())):
		near = near and absf(float(got[q]) - float(want[q])) < 1e-9
	_ok(near and off == 0.0, "F5: the escape rolls take 0.25 for a turned back, 0.10 winded, stacked with the legs' 0.10 (%s); with the rules off, %.2f" % [str(got), off])
	var fwant: Array = [0.05, 0.17, 0.03, 0.95]
	var fnear: bool = true
	for q in range(4):
		fnear = fnear and absf(float(fl[q]) - float(fwant[q])) < 1e-9
	_ok(fnear and offLegs == 0.0, "F5: the floor is kept: the full stack from 0.30 stops at 0.05, from 0.62 gives 0.17, 0.03 stays 0.03, the attacker's side stops at 0.95 (%s); with the rules off the legs' path is as it was (0.08 to %.2f)" % [str(fl), offLegs])


# ================================================================ F7: wounds

## A pad match: slot 0 with the arms worn under battered (out fades) and the legs battered (breath fades, quiet for long), then LT and the stick away
## (run) or nothing, for n ticks. Per tick: [arms, legs, back turned].
func _fadeRun(flee: bool, run: bool, n: int) -> Array:
	var m: Array = _padMatch({"flee": flee})
	var S: SimState = m[0]
	var hub = m[1]
	var r = S.fighters[0]
	var at: Array = _start(S)
	_hold(r, at[0], at[1])
	r.wear[SimWounds.ARMS] = 300000
	r.wear[SimWounds.LEGS] = 400000
	SimWounds.updateStages(S, r)
	r.exT = S.T - 100.0
	r.breathT = S.T - 100.0
	if run:
		hub.pad_stick(7, 1.0, 0.0)
		hub.pad_trigger(7, "lt", 1.0)
	var out: Array = []
	for t in range(n):
		_step0(S, hub, r.x - 900.0 if run else at[0] - 900.0, r.y if run else at[1])
		out.append([int(r.wear[SimWounds.ARMS]), int(r.wear[SimWounds.LEGS]), r.fle.back if flee else false])
	SimCore.dispose(S)
	return out


func _rowF7Fade() -> void:
	var keepSpell: bool = SimFlee.fadeInSpell
	SimFlee.fadeInSpell = true   # F7 as it was: only the turned back holds the fade (F7 (a)'s rows are _rowF7Spell)
	var on: Array = _fadeRun(true, true, 300)
	var off: Array = _fadeRun(false, true, 300)
	var backT: int = 0
	var fadedBack: int = 0
	var fadedBefore: int = 0
	for t in range(1, on.size()):
		var faded: bool = int(on[t][0]) < int(on[t - 1][0]) or int(on[t][1]) < int(on[t - 1][1])
		if bool(on[t][2]):
			backT += 1
			if faded:
				fadedBack += 1
		elif faded:
			fadedBefore += 1
	var offFaded: int = 0
	for t in range(1, off.size()):
		if int(off[t][0]) < int(off[t - 1][0]) and int(off[t][1]) < int(off[t - 1][1]):
			offFaded += 1
	_ok(backT >= 150 and fadedBack == 0 and fadedBefore > 0 and offFaded >= 250,
		"F7 (with fadeInSpell true, as it was): the runner's wear fades before his back turns (%d ticks) and on none of the %d ticks it's turned (%d), out and breath alike; the rules off fade both on %d of 299" % [fadedBefore, backT, fadedBack, offFaded])
	SimFlee.fadeInSpell = keepSpell
	var stillOn: Array = _fadeRun(true, false, 300)
	var stillOff: Array = _fadeRun(false, false, 300)
	var same: bool = stillOn.size() == stillOff.size()
	for t in range(mini(stillOn.size(), stillOff.size())):
		same = same and int(stillOn[t][0]) == int(stillOff[t][0]) and int(stillOn[t][1]) == int(stillOff[t][1])
	_ok(same and int(stillOn[299][0]) < 300000, "F7: a fighter whose back never turns fades exactly as with the rules off (arms %d, legs %d after 300 ticks)" % [int(stillOn[299][0]), int(stillOn[299][1])])


## F7 (a): slot 0 runs for runN ticks (LT and the stick away) then lets go for the rest of n; slot 1, the chaser, is held 900 behind him. Both
## have the arms worn under battered (out fades) and the legs battered (breath fades, quiet for long). Per tick: [runner's arms, legs, back,
## spell as latched, chaser's arms, legs].
func _spellRun(flee: bool, runN: int, n: int) -> Array:
	var m: Array = _padMatch({"flee": flee})
	var S: SimState = m[0]
	var hub = m[1]
	var r = S.fighters[0]
	var c = S.fighters[1]
	var at: Array = _start(S)
	_hold(r, at[0], at[1])
	for f in [r, c]:
		f.wear[SimWounds.ARMS] = 300000
		f.wear[SimWounds.LEGS] = 400000
		SimWounds.updateStages(S, f)
		f.exT = S.T - 100.0
		f.breathT = S.T - 100.0
	hub.pad_stick(7, 1.0, 0.0)
	hub.pad_trigger(7, "lt", 1.0)
	var out: Array = []
	for t in range(n):
		if t == runN:
			hub.pad_stick(7, 0.0, 0.0)
			hub.pad_trigger(7, "lt", 0.0)
		_step0(S, hub, r.x - 900.0, r.y)
		out.append([int(r.wear[SimWounds.ARMS]), int(r.wear[SimWounds.LEGS]), r.fle.back if flee else false, r.fle.run if flee else false,
			int(c.wear[SimWounds.ARMS]), int(c.wear[SimWounds.LEGS])])
	SimCore.dispose(S)
	return out


func _faded(a: Array, b: Array, k: int) -> bool:
	return int(b[k]) < int(a[k]) or int(b[k + 1]) < int(a[k + 1])


func _rowF7Spell() -> void:
	_ok(SimFlee.errors().is_empty() and not SimFlee.fadeInSpell, "F7 (a): vitals.json flee.wounds.fadeInSpell loads, false: no wear fades in a running spell")
	var runN: int = 150
	var on: Array = _spellRun(true, runN, 300)
	var spellT: int = 0
	var runFaded: int = 0
	var chaseFaded: int = 0
	var firstSpell: int = -1
	var firstStillR: int = -1
	var firstStillC: int = -1
	var endT: int = -1
	var againR: int = -1
	var againC: int = -1
	for t in range(1, on.size()):
		var fr: bool = _faded(on[t - 1], on[t], 0)
		var fc: bool = _faded(on[t - 1], on[t], 4)
		if bool(on[t][3]):
			spellT += 1
			if firstSpell < 0:
				firstSpell = t
			if fr:
				runFaded += 1
			if fc:
				chaseFaded += 1
		if firstStillR < 0 and not fr and t < runN:
			firstStillR = t
		if firstStillC < 0 and not fc and t < runN:
			firstStillC = t
		if t > runN and endT < 0 and not bool(on[t][3]) and not bool(on[t][2]):
			endT = t
		if endT > 0 and t >= endT:
			if againR < 0 and fr:
				againR = t
			if againC < 0 and fc:
				againC = t
	_ok(spellT >= 140 and runFaded == 0 and chaseFaded == 0,
		"F7 (a): through the running spell (%d ticks) neither the runner's wear (%d ticks faded) nor the chaser's (%d) fades, out and breath alike" % [spellT, runFaded, chaseFaded])
	_ok(firstSpell > 0 and firstStillR == firstStillC and firstStillR <= firstSpell,
		"F7 (a): the runner and the chaser stop fading on the same tick (%d and %d), as the spell is latched (tick %d)" % [firstStillR, firstStillC, firstSpell])
	_ok(endT > runN and endT - runN <= 31 + SimFlee.turnTicks and againR >= endT and againR - endT <= 1 and againC >= endT and againC - endT <= 1,
		"F7 (a): once he lets go the spell ends as his count drains (%d ticks after) and both fade again (runner %d, chaser %d)" % [endT - runN, againR - endT, againC - endT])
	var off: Array = _spellRun(false, runN, 300)
	var offC: int = 0
	for t in range(1, off.size()):
		if _faded(off[t - 1], off[t], 4):
			offC += 1
	SimFlee.fadeInSpell = true
	var was: Array = _spellRun(true, runN, 300)
	SimFlee.fadeInSpell = false
	var wasC: int = 0
	for t in range(1, was.size()):
		if _faded(was[t - 1], was[t], 4):
			wasC += 1
	_ok(offC >= 250 and wasC >= 250, "F7 (a): the chaser fades on %d of 299 ticks with the rules off and %d with fadeInSpell true (F7 as it was)" % [offC, wasC])
	# the slots: a spell latched on either slot holds both fighters' fade, and the latch reads the count as the tick began
	var m: Array = _padMatch({"flee": true}, true)
	var S: SimState = m[0]
	var rows: Array = []
	for k in [0, 1]:
		for f in S.fighters:
			f.fle.openT = 0
			f.fle.back = false
		S.fighters[k].fle.openT = 1
		SimFlee.latch(S)
		rows.append([SimFlee.fadeHeld(S, S.fighters[0]), SimFlee.fadeHeld(S, S.fighters[1])])
		S.fighters[k].fle.openT = 0
		SimFlee.latch(S)
		rows.append([SimFlee.fadeHeld(S, S.fighters[0]), SimFlee.fadeHeld(S, S.fighters[1])])
	SimCore.dispose(S)
	_ok(rows == [[true, true], [false, false], [true, true], [false, false]],
		"F7 (a): a spell on either slot holds both fighters' fade, and none holds it with no spell: %s" % str(rows))


## A guarding runner moving 1,000 a second away (the shooter 300 behind), a bolt after runT ticks: {outcome, region (the damage event's), dw (the wear
## each part gained)}.
func _shotWear(runT: int, flee: bool) -> Dictionary:
	var m: Array = _padMatch({"flee": flee})
	var S: SimState = m[0]
	var hub = m[1]
	var r = S.fighters[0]
	var at: Array = _start(S)
	var x: float = at[0]
	var out := {"outcome": "", "region": "", "dw": [0, 0, 0, 0]}
	var sh = null
	var w0: Array = []
	for t in range(runT + 120):
		x += 1000.0 * DT
		_hold(r, x, at[1], 1000.0, 0.0)
		_hold(S.fighters[1], x - 300.0, at[1])
		if t == runT:
			sh = SimShots.fire(S, 1, "bolt", {"target": 0})
			w0 = r.wear.duplicate()
		var c := SimIntent.new()
		SimIntent.applyIntent(c, _guardIntent(1.0, false))
		SimCore.step(S, [c, QUIET])
		hub.consumed()
		var hit: bool = false
		for e in S.out.fx:
			if e.type == "damage" and int(e.victim) == 0 and bool(e.number) and sh != null:
				out.region = String(e.region)
			if e.type == "shot_hit" and sh != null and int(e.id) == sh.id:
				out.outcome = String(e.outcome)
				hit = true
		S.out.fx.clear()
		S.out.feed.clear()
		if hit:
			for q in range(4):
				out.dw[q] = int(r.wear[q]) - int(w0[q])
			break
	SimCore.dispose(S)
	return out


func _rowF7Core() -> void:
	var on: Dictionary = _shotWear(100, true)
	var keep: float = SimFlee.backWearMul
	SimFlee.backWearMul = 1.5
	var lever: Dictionary = _shotWear(100, true)
	SimFlee.backWearMul = keep
	var early: Dictionary = _shotWear(50, true)
	var earlyOff: Dictionary = _shotWear(50, false)
	var core: int = SimWounds.CORE
	var others: int = 0
	for q in range(4):
		if q != core:
			others += absi(int(on.dw[q]))
	var ratio: float = float(lever.dw[core]) / maxf(1.0, float(on.dw[core]))
	_ok(on.outcome == "hit" and on.region == "core" and int(on.dw[core]) > 0 and others == 0 and absf(ratio - 1.5) < 0.01,
		"F7: a bolt in a turned back wears the core ('%s', %d units; the other parts %d), and x%.2f with the lever at 1.5" % [on.region, int(on.dw[core]), others, ratio])
	_ok(early.outcome != "" and early.outcome == earlyOff.outcome and early.region == earlyOff.region and early.dw == earlyOff.dw, "F7: not yet turned (50 ticks: his guard still holds), the bolt does as with the rules off: '%s' on '%s' against '%s' on '%s', wear %s against %s" % [early.outcome, early.region, earlyOff.outcome, earlyOff.region, str(early.dw), str(earlyOff.dw)])


# ================================================================ F6: the brink keys, for Encounter

func _rowBrinkKeys() -> void:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 41, {"p1": false, "p2": false}, {"intro": false, "world": "arena", "flee": true, "horde": false})
	var r = S.fighters[0]
	var opens: Array = []
	var decisive: Array = []
	for st in [[false, false], [true, false], [false, true], [true, true]]:   # [on the brink, back turned]
		r.brink = bool(st[0])
		r.fle.back = bool(st[1])
		opens.append(SimFlee.brinkOpensOnTurn(S, r))
		decisive.append(SimFlee.caughtIsDecisive(S, r))
	r.brink = false
	r.fle.back = false
	SimCore.dispose(S)
	var T := SimCore.createSim()
	SimCore.newMatch(T, 41, {"p1": false, "p2": false}, {"intro": false, "world": "arena", "flee": false, "horde": false})
	var g = T.fighters[0]
	g.brink = true
	var off: bool = SimFlee.brinkOpensOnTurn(T, g) or SimFlee.caughtIsDecisive(T, g)
	g.brink = false
	SimCore.dispose(T)
	_ok(SimFlee.brinkOpens and SimFlee.caughtDecisive == "turnedBack" and opens == [false, false, false, true] and decisive == [false, false, true, true] and not off,
		"F6: flee.brink loads (turnedBackOpens %s, caughtIsDecisive %s); opened only on the brink with the back turned %s; a caught pursuit decisive while the back is turned %s; nothing with the rules off (%s)" % [str(SimFlee.brinkOpens), SimFlee.caughtDecisive, str(opens), str(decisive), str(off)])


# ================================================================ SL: a slip's flight never counts

func _slipScene(sd: int) -> Array:
	var hub := SimInputHub.new()
	hub.set_humans(true, false)
	hub.pad_button(7, "south", true)
	hub.pad_button(7, "south", false)
	hub.take_joins()
	hub.set_humans(true, false)
	var su: Dictionary = hub.setup()
	su["intro"] = false
	su["world"] = "arena"
	su["flee"] = true
	su["horde"] = false   # one on one, as written: in Orb's state the data's default is a Pile-On
	var S := SimCore.createSim()
	SimCore.newMatch(S, sd, {"p1": false, "p2": true}, su)
	var r = S.fighters[0]
	var c = S.fighters[1]
	hub.pad_trigger(7, "lt", 1.0)
	var slips: int = 0
	var inEx: int = 0
	var bad: int = 0
	for t in range(3600):
		hub.pad_stick(7, -signf(SimWrap.sdx(r.x, c.x)), 0.0)
		var ex0 = SimDir.exOf(S)
		var was: bool = ex0 != null and (ex0.A == r or ex0.D == r)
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
				if e.type == "attack" and int(e.target) == 0 and String(e.template).contains("SLIPS"):
					slips += 1
		var ex1 = SimDir.exOf(S)
		var now: bool = ex1 != null and (ex1.A == r or ex1.D == r)
		if live and was and now:
			inEx += 1
			if r.fle.opening:
				bad += 1
		S.out.fx.clear()
		S.out.feed.clear()
		if S.game.ko != null:
			break
	SimCore.dispose(S)
	return [slips, inEx, bad]


## The SL scene from seed 47 on, until one has a slip (at most SL_SEEDS seeds): whether the computer ever lets him slip away moves with the data (in Orb's
## state seed 47's eight pursuits are all caught, the well drawing the two together; 48 to 54 each have slips). The rule holds in every match played.
const SL_SEEDS: int = 8

func _rowSlipFlight() -> void:
	var slips: int = 0
	var inEx: int = 0
	var bad: int = 0
	var seeds: Array = []
	for sd in range(47, 47 + SL_SEEDS):
		var r: Array = _slipScene(sd)
		seeds.append(sd)
		slips += int(r[0])
		inEx += int(r[1])
		bad += int(r[2])
		if slips > 0:
			break
	_ok(slips > 0 and inEx > 0 and bad == 0, "SL: in the running exchange he never opens the gap, so a slip's flight never counts (%d slips, %d ticks in an exchange, opening on %d; seeds %s)" % [slips, inEx, bad, str(seeds)])


# ================================================================ QA: the runner from the baseline, against the computer

## QA's runner (orbs_player's flee pad: the stick straight away from the rival) on the game's default world against the computer at Easy, seed s,
## for n ticks; lt holds LT as well. Audits every tick against the rules. Returns the counts.
func _qaRunner(seed: int, lt: bool, n: int) -> Dictionary:
	var hub := SimInputHub.new()
	hub.set_humans(true, false)
	hub.pad_button(7, "west", true)
	hub.pad_button(7, "west", false)
	hub.take_joins()
	hub.set_humans(true, false)
	var su: Dictionary = hub.setup()
	su["intro"] = false
	su["aiLevel"] = "easy"
	su["flee"] = true
	su["horde"] = false   # one on one, as written: in Orb's state the data's default is a Pile-On
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed, {"p1": false, "p2": true}, su)
	var r = S.fighters[0]
	var c = S.fighters[1]
	var out := {"open": 0, "spent": 0, "rest": 0, "minWind": 100.0, "farOpen": 0, "regenSeen": 0, "back": 0, "guardWhileBack": 0, "windOff": 0,
		"cOpen": 0, "cBack": 0, "ticks": 0, "ko": false, "maxOpen": 0}
	var wasBack: bool = false
	var run: int = 0
	var wait: int = 0   # R3: ticks left before the wind may rest, as the rule counts them
	if lt:
		hub.pad_trigger(7, "lt", 1.0)
	for t in range(n):
		var away: float = -signf(SimWrap.sdx(r.x, c.x))
		hub.pad_stick(7, away, 0.0)
		var wb: float = r.fle.wind
		var kb: float = r.ki
		var hb: float = r.hp
		var legs: bool = SimWounds.battered(r, SimWounds.LEGS)
		var ex0 = S.dirS.ex
		var inEx0: bool = ex0 != null and (ex0.A == r or ex0.D == r)
		var pausing: bool = S.pause.left > 0
		var live: bool = SimCore.step(S, [hub.intent(0), null])
		if live:
			hub.consumed()
		elif pausing:
			if S.pause.left > 0:
				hub.drop_edges()
			else:
				hub.resume()
		S.out.fx.clear()
		S.out.feed.clear()
		if not live:
			continue
		out.ticks += 1
		var fl = r.fle
		# the guard: a back turned at the last step means no guard stance this tick
		if wasBack and r.stance == 1.0:
			out.guardWhileBack += 1
		wasBack = fl.back
		if fl.back:
			out.back += 1
		if fl.opening:
			out.open += 1
			run += 1
			out.maxOpen = maxi(out.maxOpen, run)
		else:
			run = 0
		# the wind: spent at 6 a second, or rested at the rule's rate (none in the exchange), or held while opening
		if fl.spent:
			out.spent += 1
			var spendRate: float = SimFlee.flatPerSec if lt else SimFlee.openPerSec   # LT and the stick all the way: flat out; the stick alone opens the gap at the plain rate (R2)
			if absf(fl.wind - maxf(0.0, wb - spendRate * DT)) > 1e-9:
				out.windOff += 1
			wait = SimFlee.restDelayTicks
		elif wait > 0:
			wait -= 1
			if fl.wind != wb:
				out.windOff += 1   # R3: no rest inside the delay
		elif fl.opening and not SimFlee.restWhenOpening:
			if fl.wind != wb:
				out.windOff += 1
		else:
			var rate: float = SimFlee.restPerSec * (SimFlee.bodyRegen0 + SimFlee.bodyRegen1 * clampf(hb / r.maxhp, 0.0, 1.0)) * (SimFlee.legsMul if legs else 1.0)
			var want: float = minf(SimFlee.windMax, wb + rate * DT)
			var inEx: float = minf(SimFlee.windMax, wb + rate * SimFlee.restInEx * DT)
			if absf(fl.wind - want) > 1e-9 and absf(fl.wind - inEx) > 1e-9:
				out.windOff += 1
			elif inEx0 and absf(fl.wind - inEx) > 1e-9:
				out.windOff += 1   # in the running exchange before and through the tick: no rest
			if fl.wind > wb:
				out.rest += 1
		out.minWind = minf(out.minWind, fl.wind)
		# energy: beyond mid range while opening the gap, nothing comes back (the free regen is his only steady gain; a runner deals nothing)
		if fl.opening and fl.far:
			out.farOpen += 1
			if r.ki > kb:
				out.regenSeen += 1
		if c.fle.opening:
			out.cOpen += 1
		if c.fle.back:
			out.cBack += 1
		if S.game.ko != null:
			out.ko = true
			break
	SimCore.dispose(S)
	return out


func _rowQA() -> void:
	for lt in [false, true]:
		var sum := {"open": 0, "spent": 0, "minWind": 100.0, "farOpen": 0, "regenSeen": 0, "back": 0, "guardWhileBack": 0, "windOff": 0, "cOpen": 0, "cBack": 0, "ticks": 0, "kos": 0, "maxOpen": 0}
		for seed in [1, 2, 3, 4]:
			var q: Dictionary = _qaRunner(seed, lt, 3600)
			for k in ["open", "spent", "farOpen", "regenSeen", "back", "guardWhileBack", "windOff", "cOpen", "cBack", "ticks"]:
				sum[k] += int(q[k])
			sum.minWind = minf(sum.minWind, float(q.minWind))
			sum.maxOpen = maxi(sum.maxOpen, int(q.maxOpen))
			if q.ko:
				sum.kos += 1
		var who: String = "QA's runner with LT held" if lt else "QA's runner (the stick away, no LT)"
		print("  %s, 4 matches against the computer at Easy (%d live ticks): opening the gap %d ticks (longest run %d), spent %d, lowest wind %.1f, beyond mid range while opening %d, turned back %d; knocked out in %d. The computer opening %d ticks, turned back %d" % [
			who, sum.ticks, sum.open, sum.maxOpen, sum.spent, sum.minWind, sum.farOpen, sum.back, sum.kos, sum.cOpen, sum.cBack])
		_ok(sum.windOff == 0 and sum.regenSeen == 0 and sum.guardWhileBack == 0, "QA: %s: every tick as ruled (wind off the rule %d, free regen while opening beyond mid range %d, guard while turned back %d)" % [who, sum.windOff, sum.regenSeen, sum.guardWhileBack])
		if lt:
			_ok(sum.spent > 0 and sum.minWind < 100.0 and sum.farOpen > 0 and sum.back > 0, "QA: %s loses wind (lowest %.1f), energy regen (%d ticks) and the guard (%d ticks turned)" % [who, sum.minWind, sum.farOpen, sum.back])


# ================================================================ BATCH: the computer against the computer

## One match, the computer at level against the computer on the default planet as the game sets it up, the rules on, to KO or 660 s. Each
## fighter's winded spells split by the tick that emptied the wind (opening the gap: runner; not: chaser), his longest run and lowest wind.
func _cpuMatch(seed: int, level: String) -> Dictionary:
	var hub := SimInputHub.new()
	var su: Dictionary = hub.setup().duplicate()
	su["intro"] = false
	su["aiLevel"] = level
	su["flee"] = true
	su["horde"] = false   # one on one, as written: in Orb's state the data's default is a Pile-On
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed, {"p1": true, "p2": true}, su)
	var fs: Array = S.fighters
	var out := {"T": 0.0, "runW": 0, "chaseW": 0, "maxRun": 0, "minWind": 100.0, "live": 0, "windedT": [0, 0]}
	var run: Array = [0, 0]
	var was: Array = [false, false]
	for t in range(80000):
		var live: bool = SimCore.step(S, [null, null])
		S.out.fx.clear()
		S.out.feed.clear()
		if live:
			out.live += 1
			for k in range(2):
				var fl = fs[k].fle
				if fl.winded:
					out.windedT[k] += 1
				run[k] = run[k] + 1 if fl.opening else 0
				out.maxRun = maxi(out.maxRun, run[k])
				out.minWind = minf(out.minWind, fl.wind)
				if fl.winded and not was[k]:
					if fl.opening:
						out.runW += 1
					else:
						out.chaseW += 1
				was[k] = fl.winded
		if (S.game.ko != null and S.game.koT > 3.0) or S.T >= 660.0:
			break
	out.T = S.T
	SimCore.dispose(S)
	return out


func _rowBatch(openSet: float, delaySet: float, levels: Array) -> void:
	var keep: float = SimFlee.openPerSec
	var keepD: float = SimFlee.restDelaySec
	var keepT: int = SimFlee.restDelayTicks
	if openSet >= 0.0:
		SimFlee.openPerSec = openSet
	if delaySet >= 0.0:
		SimFlee.restDelaySec = delaySet
		SimFlee.restDelayTicks = int(floor(delaySet / SimConst.DT + 0.5))
	var n: int = 0
	var windedM: int = 0
	var runW: int = 0
	var chaseW: int = 0
	var worst: float = 0.0
	var worstAt: String = "none"
	for lv in levels:
		var lows: Array = []
		var shares: Array = []
		var lvW: int = 0
		for seed in [1, 2, 3, 4, 5, 6, 7, 8]:
			var m: Dictionary = _cpuMatch(seed, String(lv))
			n += 1
			if int(m.runW) + int(m.chaseW) > 0:
				windedM += 1
				lvW += 1
			runW += int(m.runW)
			chaseW += int(m.chaseW)
			lows.append(snappedf(float(m.minWind), 0.1))
			for k in range(2):
				var sh: float = float(m.windedT[k]) / maxf(1.0, float(m.live))
				shares.append(snappedf(100.0 * sh, 0.1))
				if sh > worst:
					worst = sh
					worstAt = "%s seed %d slot %d" % [lv, seed, k]
		print("  BATCH %s: winded in %d of 8; lowest wind by match %s; winded share of live time by fighter, %% %s" % [lv, lvW, str(lows), str(shares)])
	print("  BATCH: %d computer matches, openPerSec %.1f, restDelaySec %.2f: winded in %d (runner spells %d, chaser spells %d); the most winded fighter %.1f%% of a match (%s)" % [n, SimFlee.openPerSec, SimFlee.restDelaySec, windedM, runW, chaseW, 100.0 * worst, worstAt])
	_ok(windedM > 0, "BATCH, R3: the computer is winded in some matches (%d of %d, openPerSec %.1f, restDelaySec %.2f)" % [windedM, n, SimFlee.openPerSec, SimFlee.restDelaySec])
	_ok(worst <= 0.15, "BATCH, R3: no fighter is winded more than 15%% of a match, the chaser included (the most %.1f%%, %s)" % [100.0 * worst, worstAt])
	SimFlee.openPerSec = keep
	SimFlee.restDelaySec = keepD
	SimFlee.restDelayTicks = keepT


# ================================================================ ST: standing and fighting

## Two pads fighting on the arena (each: the stick toward the other beyond 110, X tapped every 20 ticks, LB held 30 of every 120), the rules
## on or off. Returns the per-tick trace and the flee counts.
func _brawl(flee: bool, n: int) -> Dictionary:
	var m: Array = _padMatch({"flee": flee}, true)
	var S: SimState = m[0]
	var hub = m[1]
	var trace: PackedFloat64Array = PackedFloat64Array()
	var opened: int = 0
	var spent: int = 0
	var backT: int = 0
	var minWind: float = 100.0
	var blows: int = 0
	var hpWas: float = S.fighters[0].hp + S.fighters[1].hp
	var told: int = 0
	for t in range(n):
		for k in range(2):
			var dev: int = 7 + k
			var me = S.fighters[k]
			var foe = S.fighters[1 - k]
			var dx: float = SimWrap.sdx(me.x, foe.x)
			var dy: float = foe.y - me.y
			hub.pad_stick(dev, signf(dx) if absf(dx) > 110.0 else 0.0, signf(dy) if absf(dy) > 40.0 else 0.0)
			var ph: int = (t + 7 * k) % 20
			if ph == 0:
				hub.pad_button(dev, "west", true)
			elif ph == 2:
				hub.pad_button(dev, "west", false)
			var g: int = (t + 40 * k) % 120
			if g == 60:
				hub.pad_button(dev, "lb", true)
			elif g == 90:
				hub.pad_button(dev, "lb", false)
		var pausing: bool = S.pause.left > 0
		if SimCore.step(S, [hub.intent(0), hub.intent(1)]):
			hub.consumed()
		elif pausing:
			if S.pause.left > 0:
				hub.drop_edges()
			else:
				hub.resume()
		for e in S.out.fx:
			if e.type == "cue" and (String(e.kind) == "winded" or String(e.kind) == "turned_back"):
				told += 1
		var hpNow: float = S.fighters[0].hp + S.fighters[1].hp
		if hpNow < hpWas:
			blows += 1
		hpWas = hpNow
		S.out.fx.clear()
		S.out.feed.clear()
		for f in S.fighters:
			trace.append_array(PackedFloat64Array([f.x, f.y, f.vx, f.vy, f.hp, f.ki, f.power, f.tier, f.stance, float(["free", "charging", "locked", "down", "launched", "dropped"].find(f.state))]))
			if flee:
				if f.fle.opening:
					opened += 1
				if f.fle.spent:
					spent += 1
				if f.fle.back:
					backT += 1
				minWind = minf(minWind, f.fle.wind)
		trace.append(float(S.rng.state_i32()))
	SimCore.dispose(S)
	return {"trace": trace, "opened": opened, "spent": spent, "back": backT, "minWind": minWind, "blows": blows, "told": told}


func _rowStand() -> void:
	var on: Dictionary = _brawl(true, 3600)
	var off: Dictionary = _brawl(false, 3600)
	var first: int = -1
	var tr0: PackedFloat64Array = on.trace
	var tr1: PackedFloat64Array = off.trace
	for k in range(mini(tr0.size(), tr1.size())):
		if tr0[k] != tr1[k]:
			first = k / 21
			break
	print("  two pads fighting for 60 s: hit points fell on %d ticks; opening the gap %d fighter-ticks, spent %d, turned back %d, lowest wind %.1f" % [on.blows, on.opened, on.spent, on.back, on.minWind])
	_ok(on.blows > 0 and first < 0 and tr0.size() == tr1.size(), "ST: two fighters who stand and fight: the rules on and off give the same match, tick for tick (first difference at tick %d)" % first)
	_ok(on.opened == 0 and on.spent == 0 and on.back == 0 and on.told == 0, "ST: neither opens the gap, spends wind or turns his back, and nothing is told (%d, %d, %d; cues %d)" % [on.opened, on.spent, on.back, on.told])


# ================================================================ D: no new draws, and replays

func _rowDraws() -> void:
	var draws: Array = []
	for flee in [true, false]:
		var m: Array = _padMatch({"flee": flee})
		var S: SimState = m[0]
		var hub = m[1]
		var r = S.fighters[0]
		var at: Array = _start(S)
		_hold(r, at[0], at[1])
		hub.pad_stick(7, 1.0, 0.0)
		hub.pad_trigger(7, "lt", 1.0)
		for t in range(600):
			if t == 300:
				hub.pad_trigger(7, "lt", 0.0)
				hub.pad_stick(7, 0.0, 0.0)
				hub.pad_button(7, "lb", true)
			_step0(S, hub, at[0] - 900.0, at[1])
		hub.pad_button(7, "lb", false)
		draws.append(S.rng.state_i32())
		SimCore.dispose(S)
	_ok(draws[0] == draws[1], "D: no new draws: a run, a stop and a guard with the rules on leaves S.rng where the same run with them off does")
	# a match with the rules on replays through text: the LT runner, then LB, against the computer
	var hub := SimInputHub.new()
	hub.set_humans(true, false)
	hub.pad_button(7, "west", true)
	hub.pad_button(7, "west", false)
	hub.take_joins()
	hub.set_humans(true, false)
	var su: Dictionary = hub.setup()
	su["intro"] = false
	su["world"] = "arena"
	su["flee"] = true
	su["horde"] = false   # one on one, as written: in Orb's state the data's default is a Pile-On
	var R := SimCore.createSim()
	var rec := SimReplay.recorder(R, 63, {"p1": false, "p2": true}, su)
	var opened: int = 0
	var backT: int = 0
	hub.pad_trigger(7, "lt", 1.0)
	for t in range(2400):
		var r = R.fighters[0]
		var c = R.fighters[1]
		if t == 1200:
			hub.pad_trigger(7, "lt", 0.0)
			hub.pad_button(7, "lb", true)
		hub.pad_stick(7, -signf(SimWrap.sdx(r.x, c.x)) if t < 1200 else 0.0, 0.0)
		var pausing: bool = R.pause.left > 0
		if rec.step([hub.intent(0), null]):
			hub.consumed()
		elif pausing:
			if R.pause.left > 0:
				hub.drop_edges()
			else:
				hub.resume()
		if r.fle.opening:
			opened += 1
		if r.fle.back:
			backT += 1
		R.out.fx.clear()
		R.out.feed.clear()
	hub.pad_button(7, "lb", false)
	var rp: Dictionary = rec.finish()
	SimCore.dispose(R)
	var res: Dictionary = SimReplay.play(JSON.parse_string(JSON.stringify(rp)))
	_ok(opened > 0 and backT > 0 and res.ok, "D: a match with the rules on replays bit for bit through text (opening the gap %d ticks, turned back %d%s)" % [opened, backT, "" if res.ok else "; " + String(res.reason) + " at tick " + str(res.firstBadTick)])


func _initialize() -> void:
	_run_all.call_deferred()


func _run_all() -> void:
	var was: int = SimShots.ballisticOverride
	var batch: bool = false
	var openSet: float = -1.0
	var delaySet: float = -1.0
	var levels: Array = ["easy", "medium", "hard"]
	for a in OS.get_cmdline_user_args():
		if String(a) == "--ballistic":
			SimShots.ballisticOverride = 1
		elif String(a) == "--batch":
			batch = true
		elif String(a).begins_with("--open="):
			openSet = float(String(a).substr(7))
		elif String(a).begins_with("--delay="):
			delaySet = float(String(a).substr(8))
		elif String(a).begins_with("--levels="):
			levels = Array(String(a).substr(9).split(","))
	SimShots.ballistic()
	if not SimFlee.errors().is_empty():
		print("FAIL  vitals.json did not load: %s" % "; ".join(SimFlee.errors()))
		print("FLEE: 1 check(s) failed")
		quit(1)
		return
	print("the flee rules (on by each match's setup; the data's switch: %s, main's off, Orb's state on); shots' ballistic model %s; the stance %s into flat out" % ["on" if SimFlee.enabled() else "off", "on" if SimShots.ballistic() else "off", "carries" if SimShots.stanceIntoFlatOut() else "doesn't carry"])
	print("  wind %.0f, flat out %.1f a second within %.0f, rest %.1f x (%.2f + %.2f x body), winded x%.2f until %.0f; opening at %.0f a second; energy stops beyond %.1f units; the guard off after %d ticks and %d after" % [
		SimFlee.windMax, SimFlee.flatPerSec, SimFlee.flatWithin, SimFlee.restPerSec, SimFlee.bodyRegen0, SimFlee.bodyRegen1, SimFlee.windedFlight, SimFlee.recoverAt, SimFlee.minOpen, SimFlee.energyBeyond, SimFlee.afterTicks, SimFlee.turnTicks])
	_rowSpend()
	_rowWinded()
	_rowRecover()
	_rowRow13()
	_rowDelay()
	_rowRest()
	_rowEnergy()
	_rowGuard()
	_rowShot()
	_rowPadGuard()
	_rowStand()
	_rowDraws()
	_rowBeamPlant()
	_rowWindedSidestep()
	_rowDrain()
	_rowHold()
	_rowEscape()
	_rowBrinkKeys()
	_rowF7Fade()
	_rowF7Spell()
	_rowF7Core()
	_rowSlipFlight()
	_rowQA()
	if batch:
		_rowBatch(openSet, delaySet, levels)
	SimShots.ballisticOverride = was
	print("\nflee_check: %s (%d checks)" % ["passed" if fails == 0 else "%d failed" % fails, checks])
	print("FLEE: %d check(s) failed" % fails)
	quit(0 if fails == 0 else 1)
