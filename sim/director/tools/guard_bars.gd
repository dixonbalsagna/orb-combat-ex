extends SceneTree
## A held guard in Pile-On over whole runs: the bars of docs/design/swarm.md section 8 (horde.json spoils, off on main; on for every pad here but the one that reads today's rule).
##   godot --headless --path . --script res://sim/director/tools/guard_bars.gd [-- --only=late,toggled,alone,mash,blind] [-- --swarm=1] [-- --most=18000]
## Easy with slower attacks, runs of two, three and four waves at big planets 7, 4, 5 and 9, nothing refilled. The pads:
##   mixed    QA's own, line for line (qa/godot/pile_reads.gd _intent, "mixed"): a press every 15 ticks, X 60, Y 20 and B 20 in 100, half the blows answered. The time the others are read against.
##   late     somebody who needs half a second: guard up 30 ticks after a warning began, down when no warning is left, X every 15 ticks the rest of the time. Read with the strong block off.
##   toggled  never reacts: guard on all along, two taps of X every 90 ticks.
##   alone    guard on all along and nothing else, 3 minutes.
##   mash     X every 8 ticks with the guard held, 3 waves.
##   blind    no guard: LT every 31 ticks, 3 minutes, and nothing else. It has to lose more than `alone`; its control is a dodge whose cover never ends.
##   weave    no guard: X every 8 ticks, and LT every 31 or at once after a dodge that beat something. Nobody has set it a bar: it's printed beside `mash`, with the switch on and off.
## Each has the same pad without its guard as its control, and `alone` a guard that covers only the front as well, so the blows past a guard can be seen to count. `late` is only for the swarm, whose
## warnings are all 32 ticks or more. --planets=7,4 plays only those: a pad's runs are long, so a job can take a few. --swarm=1 turns the swarm on where the tree has it (the bars are the swarm's); the first line says what was on.

const PLAYS: Dictionary = {"horde": true, "intro": false, "touch": 2, "planetGen": 3, "juggle": true, "power": true, "dash": true, "slip": true, "kick": true, "flatOut": 3500.0, "v2": [true, true], "aiLevel": "easy", "pace": "slower", "planetSize": "big"}
const LATE: int = 30

var fails: int = 0
var checks: int = 0
var only: Array = []
var planets: Array = [7, 4, 5, 9]
var most: int = 18000   # a run's ticks: five minutes


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
	print(("ok    " if c else "FAIL  ") + what)


func _init() -> void:
	WorldPin.oldOpening()
	var swarm: int = -1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = Array(a.substr(7).split(","))
		elif a.begins_with("--most="):
			most = int(a.substr(7))
		elif a.begins_with("--swarm="):
			swarm = int(a.substr(8))
		elif a.begins_with("--planets="):
			planets = Array(a.substr(10).split(",")).map(func(p): return int(p))
	var d: Dictionary = SimHorde.data()
	if swarm >= 0 and d.has("swarm"):
		d.swarm["enabled"] = swarm == 1
	if swarm == 1:
		ok(d.has("swarm") and bool(d.swarm.enabled), "--swarm=1: this tree has the swarm, and it's on")
	print("spoils %s; the swarm %s; charge %s, a held X %s, beams %s" % [str(d.get("spoils", {})), str(d.swarm.enabled) if d.has("swarm") else "not in this tree", str(d.charge.enabled), str(d.blow.held.enabled), str(d.beams.enabled)])
	DirHorde.setSpoilsForce(1)
	if only.is_empty() or only.has("late"):
		if d.has("swarm") and bool(d.swarm.enabled):
			_late(_arm("mixed", true, [2, 3, 4], most))
		else:
			ok(only.is_empty(), "the late guard is the swarm's bar, and the swarm isn't on (--swarm=1): not played")
	if only.is_empty() or only.has("toggled"):
		_toggled()
	if only.is_empty() or only.has("alone"):
		_alone()
	if only.is_empty() or only.has("mash"):
		_mash()
	if only.is_empty() or only.has("blind"):
		_blind()
	DirHorde.setSpoilsForce(-1)
	print("GUARD BARS: %d check(s), %d failed" % [checks, fails])   # (the gate's verdict line)
	quit(1 if fails > 0 or checks < 2 else 0)


func _late(mixed: Dictionary) -> void:
	var w: Dictionary = DirInterrupt.data().perfectBlock.windows
	var strong: int = int(w.blow)
	w["blow"] = -1   # (a warning of 32 ticks, read at 30, would meet the strong block by the luck of the numbers)
	ok(DirHorde.blockTicks() == -1, "the strong block is off for this pad")
	var on: Dictionary = _arm("late", true, [2, 3, 4], most)
	var off: Dictionary = _arm("late", false, [2, 3, 4], most)
	w["blow"] = strong
	_arm("late", true, [2, 3, 4], most, "the strong block on")   # (only printed)
	ok(on.won == on.runs and on.left >= 30.0 * on.runs, "late guard: clears %d of %d runs (all), %.0f in 100 of its body left on average (30 at least)" % [on.won, on.runs, on.left / on.runs])
	ok(mixed.won == mixed.runs and on.ticks >= 1.5 * mixed.ticks, "... and takes %.2f times as long as the mixed pad (1.5 at least), which clears %d of %d" % [float(on.ticks) / maxf(mixed.ticks, 1.0), mixed.won, mixed.runs])
	ok(_rate(off) > _rate(on), "... the control, without its guard: %.1f of its body a minute, %.1f with it" % [_rate(off), _rate(on)])
	ok(on.past == 0, "... %d blows got past a guard that was up (0)" % on.past)


func _toggled() -> void:
	var on: Dictionary = _arm("toggled", true, [2, 3, 4], most)
	var off: Dictionary = _arm("toggled", false, [2, 3, 4], most)
	ok(on.won == on.runs, "toggled guard, two taps of X every 90 ticks: clears %d of %d runs (all), %.0f in 100 of its body left on average" % [on.won, on.runs, on.left / on.runs])
	ok(_rate(off) > _rate(on), "... the control, without its guard: %.1f of its body a minute, %.1f with it" % [_rate(off), _rate(on)])
	ok(on.past == 0, "... %d blows got past a guard that was up (0)" % on.past)


func _alone() -> void:
	var on: Dictionary = _arm("alone", true, [3], 10800)
	var off: Dictionary = _arm("alone", false, [3], 10800)
	ok(on.up == on.runs and on.beaten == 0 and on.ticks == 10800 * on.runs, "guard alone: still up after 3 minutes in %d of %d runs (all), enemies beaten %d (0)" % [on.up, on.runs, on.beaten])
	ok(_rate(off) > 2.0 * _rate(on), "... the control, standing there without it: %.1f of its body a minute, over twice the %.1f with it" % [_rate(off), _rate(on)])
	ok(on.past == 0 and on.taken > 0, "... %d of its %d blows got past the guard (0)" % [on.past, on.taken])
	var front: Dictionary = _arm("alone", true, [3], 10800, "covering only the front", true)
	ok(front.past > 0, "... the control, a guard that covers only the front: %d of %d got past it (not 0)" % [front.past, front.taken])


func _mash() -> void:
	var bare: Dictionary = _arm("mash", false, [3], most)
	var on: Dictionary = _arm("mash", true, [3], most)
	DirHorde.setSpoilsForce(0)
	var was: Dictionary = _arm("mash", true, [3], most, "today's rule")
	DirHorde.setSpoilsForce(1)
	ok(_rate(bare) > 0.0 and _rate(on) >= 0.8 * _rate(bare), "mashing X with the guard held loses %.1f of its body a minute, %.1f without (8 in 10 at least: %.2f)" % [_rate(on), _rate(bare), _rate(on) / maxf(_rate(bare), 0.001)])
	var weave: Dictionary = _arm("weave", false, [3], most)
	DirHorde.setSpoilsForce(0)
	var before: Dictionary = _arm("weave", false, [3], most, "today's rule")
	DirHorde.setSpoilsForce(1)
	print("  X and LT together: %.1f of its body a minute, %.1f under today's rule; X alone %.1f (no bar yet)" % [_rate(weave), _rate(before), _rate(bare)])
	ok(_rate(was) < 0.6 * _rate(bare), "... the control, today's rule: %.2f (about 0.4)" % [_rate(was) / maxf(_rate(bare), 0.001)])


func _blind() -> void:
	var alone: Dictionary = _arm("alone", true, [3], 10800)
	var blind: Dictionary = _arm("blind", false, [3], 10800)
	var c: Dictionary = SimHorde.data().spoils
	var was: int = int(c.dodgeCoverTicks)
	c["dodgeCoverTicks"] = 1000000
	var ever: Dictionary = _arm("blind", false, [3], 10800, "a cover that never ends")
	c["dodgeCoverTicks"] = was
	ok(alone.taken > 0 and _rate(blind) > _rate(alone), "dodging blind, a tap every 31 ticks: %.1f of its body a minute, more than the guard alone (%.1f)" % [_rate(blind), _rate(alone)])
	ok(_rate(ever) < 0.2 * _rate(blind), "... the control, a cover that never ends: next to nothing, %.1f (under a fifth)" % _rate(ever))


## Body lost a minute, in 100ths.
func _rate(a: Dictionary) -> float:
	return a.lost * 3600.0 / maxf(a.ticks, 1.0)


## One pad over its runs, summed: runs, won, up (not down at the end), left and lost (body, 100ths), ticks, beaten (enemies), taken (blows met by a guard or not), past (landed though the guard was up).
func _arm(pad: String, guard: bool, waves: Array, ticks: int, note: String = "", front: bool = false) -> Dictionary:
	var sum := {"runs": 0, "won": 0, "up": 0, "left": 0.0, "lost": 0.0, "ticks": 0, "beaten": 0, "taken": 0, "past": 0}
	for n in waves:
		for p in planets:
			var r: Dictionary = _run(pad, guard, p, n, ticks, front)
			print("  %s%s%s, big %d, %d waves: %s in %d ticks, body left %.0f, lost %.1f, enemies beaten %d, blows %d, past the guard %d" % [pad, "" if guard or pad in ["mixed", "blind", "weave"] else " without its guard", "" if note == "" else ", " + note, p, n,
				"cleared" if r.won == 1 else ("went down" if r.up == 0 else "still going"), r.ticks, r.left, r.lost, r.beaten, r.taken, r.past])
			sum.runs += 1
			for k in r:
				sum[k] += r[k]
	return sum


## past: a blow that lands on a player who has asked for the guard for long enough that it must be up: a fresh press since their last blow, or guardBackTicks and one more since it ended. Judged from
## the pad and not from the game's own word for a hit, which is only said of a guard that's down. front: the guard is let go for the tick a blow from behind lands on.
func _run(pad: String, guard: bool, planet: int, waves: int, ticks: int, front: bool = false) -> Dictionary:
	var S := SimCore.createSim()
	var sd: int = 300 + planet * 10 + waves
	SimCore.newMatch(S, sd, {"p1": false, "p2": true}, PLAYS.merged({"planet": planet, "waves": waves}, true))
	var A = S.fighters[0]
	var r := {"won": 0, "up": 1, "left": 0.0, "lost": 0.0, "ticks": 0, "beaten": 0, "taken": 0, "past": 0}
	var st := {"seen": {}, "plans": {}, "up": false, "press": -1000, "beat": false}
	var hp: float = A.hp
	var back: int = int(SimHorde.data().spoils.guardBackTicks)
	var own: int = -1000      # the last tick they had a blow of their own pressed or on its way
	var fresh: int = -1000    # ... and the last fresh press of guard
	for t in range(ticks):
		var i: SimIntent = _pad(S, pad, guard, t, sd, st)
		if i.light or i.lightHeld or i.heavy or i.sig or A.hd.at != 0 or A.hd.buf != 0 or DirFinish.holding(A) or A.hd.phase == 7:
			own = t
		if i.guardPress:
			fresh = t
		var up: bool = i.guard and (fresh >= own or t - own > back + 1)
		if front and i.guard:
			for k in range(SimHorde.seats, SimHorde.placeEnd()):
				var f = S.fighters[k]
				if not f.out and f.hd.phase == 3 and S.horde.mark[k] == 0 and f.hd.at <= S.tick + 1 and SimWrap.sdx(A.x, f.x) * A.face < 0.0:
					i.guard = false
					i.guardPress = false
		SimCore.step(S, [i, null, null, null, null])
		r.ticks += 1
		r.lost += maxf(0.0, hp - A.hp) / A.maxhp * 100.0
		hp = A.hp
		for e in S.out.fx:
			if e.type == "cue" and String(e.kind) == "horde_pack" and String(e.text) == "dodged" and String(e.source) == String(A.keys):
				st.beat = true
			if e.type == "cue" and String(e.kind) == "horde_pack" and int(e.actor) == 0 and String(e.text) in ["hit", "guarded", "blocked"]:
				r.taken += 1
				r.past += 1 if String(e.text) == "hit" and up else 0
		S.out.fx.clear()
		S.out.feed.clear()
		if S.horde.over != 0:
			break
	r.beaten = S.horde.felled
	r.won = 1 if S.horde.over == 1 else 0
	r.up = 0 if S.horde.over == 2 or A.hd.phase == 7 else 1
	r.left = maxf(0.0, A.hp) / A.maxhp * 100.0
	SimCore.dispose(S)
	return r


## QA's mixed pad, as qa/godot/pile_reads.gd plays it for seat 0 (its keys, its draws and its order), so that the time the others are read against is QA's own.
func _mixed(S: SimState, t: int, sd: int, st: Dictionary) -> SimIntent:
	var i := SimIntent.new()
	var A = S.fighters[0]
	if A.out or A.hd.phase == 7:
		return i
	var M = _target(S)
	var reach: float = DirHorde.lungeReach(S)
	if M != null:
		var dx: float = SimWrap.sdx(A.x, M.x)
		if DirBands.dist(A, M) > reach * 0.7:
			i.mx = 1.0 if dx > 0.0 else -1.0
			i.my = clampf((M.y - A.y) / 400.0, -1.0, 1.0)
			i.dash = absf(dx) > 1500.0
	var winds = null
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		var f = S.fighters[k]
		if f.out or f.hd.phase != 3 or S.horde.mark[k] != 0:
			continue
		var key: int = k * 1000003 + f.hd.at
		if not st.seen.has(key):
			st.seen[key] = t
			var how: int = 0
			if SimRng.keyed(sd, "pad.defend", key) < 0.5:
				var h: float = SimRng.keyed(sd, "pad.how", key)
				how = 1 if h < 0.6 else (2 if h < 0.8 else 3)
			st.plans[key] = [how, f.hd.at]
		if t - int(st.seen[key]) >= 12 and winds == null:
			winds = f
	for key in st.plans.keys():
		var due: int = int(st.plans[key][1]) - S.tick
		if due < -3:
			st.plans.erase(key)
			continue
		match int(st.plans[key][0]):
			1:
				if due <= 10:
					i.guard = true
					i.guardPress = due == 10
			2:
				if due == 4:
					i.guard = true
					i.guardPress = true
			3:
				if due == 6:
					i.dodge = true
	if i.guard or i.dodge or t - int(st.press) < 15 or M == null or (DirBands.dist(A, M) > reach and winds == null):
		return i
	st.press = t
	if SimRng.keyed(sd, "pad.wide", t) < 0.1:
		return i
	if winds != null:
		i.mx = 1.0 if SimWrap.sdx(A.x, winds.x) > 0.0 else -1.0
	var u: float = SimRng.keyed(sd, "pad.button", t)
	i.light = u < 0.6
	i.heavy = u >= 0.6 and u < 0.8
	i.sig = u >= 0.8
	return i


## Seat 0's pad on tick t.
func _pad(S: SimState, pad: String, guard: bool, t: int, sd: int, st: Dictionary) -> SimIntent:
	if pad == "mixed":
		return _mixed(S, t, sd * 31, st)
	var i := SimIntent.new()
	i.mode = 0
	var A = S.fighters[0]
	if A.out or A.hd.phase == 7:
		return i
	var M = _target(S)
	var d: float = DirBands.dist(A, M) if M != null else INF
	var reach: float = DirHorde.lungeReach(S)
	var warned: bool = false   # an enemy winds up at this seat
	var late: bool = false     # ... one it has watched for LATE ticks
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		var f = S.fighters[k]
		if f.out or f.hd.phase != 3 or S.horde.mark[k] != 0:
			st.seen.erase(k)
			continue
		if not st.seen.has(k):
			st.seen[k] = t
		warned = true
		late = late or t - int(st.seen[k]) >= LATE
	if not (pad in ["alone", "blind"]) and M != null and d > reach * 0.7:
		i.mx = SimMathx.jsign(SimWrap.sdx(A.x, M.x))
		i.my = clampf((M.y - A.y) / 400.0, -1.0, 1.0)
	match pad:
		"late":
			var was: bool = st.up
			st.up = guard and (late or (was and warned))
			i.guard = st.up
			i.guardPress = st.up and not was
			if not st.up and t - int(st.press) >= 15 and d <= reach:
				st.press = t
				i.light = true
		"toggled":
			i.guard = guard
			i.guardPress = guard and t == 0
			i.light = t % 90 == 30 or t % 90 == 38
		"alone":
			i.guard = guard
			i.guardPress = guard and t == 0
		"blind":
			i.dodge = t % 31 == 0
		"weave":
			i.light = t % 8 == 0
			i.lightHeld = t % 8 < 3
			if st.beat or t - int(st.press) >= 31:
				i.dodge = true
				st.press = t
				st.beat = false
		"mash":
			i.guard = guard
			i.guardPress = guard and t == 0
			i.light = t % 8 == 0
			i.lightHeld = t % 8 < 3
	return i


## Who a person goes for: the kept target, or the nearest enemy still in the fight.
func _target(S: SimState):
	var A = S.fighters[0]
	if DirHorde.targetOn() and DirHorde.hasTarget(A):
		var T = S.fighters[S.horde.mark[0]]
		if T.hd.kind != 0 and not T.out and T.hd.phase != 6:
			return T
	var best = null
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		var M = S.fighters[k]
		if not M.out and M.hd.phase != 6 and (best == null or DirBands.dist(A, M) < DirBands.dist(A, best)):
			best = M
	return best
