extends SceneTree
## Horde, first size: Game Design's build gates G3 to G9 (docs/design/horde-first-size.md section 7), on a tree with the horde built. Simulation.
##   godot --headless --path . --script res://sim/core/tools/horde_gates.gd -- [--from=0] [--to=1000] [--every=50] [--ticks=50000]
## Run i (from <= i < to) is seed 1000 + i at level ["easy", "medium", "hard"][i % 3], and by (i / 3) % 4: alone (0, 1), two from the start (2),
## or two with the second pad joining mid-run (3; half of those leave and come back). So a block of twelve is even over the levels and the
## seatings: half alone, a quarter two, a quarter two with a join. Every pad is the gate pad: the trial probe's medium pad (4 presses a second,
## one in ten wide, defending half the pack blows that come due) with, every 37 ticks, one keyed press of everything else a pad can send (B, the
## signature, the grab, RB with X and with B, the right stick's strike and its beam, a held press, a charge), so every way into an exchange is tried.
## Every --every-th run is recorded and replayed (G4).
## Each run prints one RUN line; the last line is the verdict, "HORDE GATES: N check(s) failed".
##
## What each run counts, every tick:
##   G3  the run ends by a ruled end (cleared 1, all down 2, Time 3) within --ticks, with no error (the batch's log is read for SCRIPT ERROR too);
##   G6  ticks with an exchange running (DirBrawl.exOf), and seats in the state "locked";
##   G7  an away body that changed between the start and the end of a tick it was away for both (not stepped, not moved, nothing filled), a damage
##       event on an away body, and ticks with any place's power above 0;
##   G8  a pack blow that gates input (a seat with stunTicks above 0 at all), a launch, knock-back or grab with a pack body as its actor, ticks with
##       the whole fight held (S.dirS.stop, S.pause.left), and a seat pushed against its held stick with a pack body in reach (no body is solid in
##       the sim: there is no body-against-body collision, so this is the reading's proxy);
##   G9  bystander deaths (S.world.casualties, retired at 0) and a death word in any horde cue of the run.
##   G8b homing: at a tick's end, a body whose rush targets an away body (Camera's find: a seat's lunge, and an entrance, kept homing on a body
##       parked 30,000 up and took the seat there); and a jump: a seat or pack body in the fight at both ends of a tick that moved more than JUMP
##       units in it. The largest step otherwise is kept, for the margin. A tick that places a body is not a step: an arrival's or a join's
##       (its cue), and a lodge's (World's `lodge` event: the brunt chain puts the body where it ends, past a building's face, in that tick;
##       the EP's ruling, window 9). Lodge ticks are counted on their own row;
## G5 is read once, from the source: no draw from the match's stream in the horde's two files.
## --jump-row [--negative-control]: the G8b row alone, on run 0 (seed 1000, Easy, alone: Camera's example) for 3,000 ticks. The negative control
## makes the fault itself: the first time a seat's rush targets a pack body, that body is parked by the core's park alone (not the director's
## _away, which ends what homes on it), and the row must see the homing and the jump.
## --prof[=two]: the frame record's sim half instead (design reading 12): one medium run by the gate pad (alone, or two), every SimCore.step timed
## (the pads' own reading is outside the timing); per wave the tick's mean, p50, p99 and max in ms, and wave 8's thickest minute (the 3,600 ticks with
## the most pack bodies in the fight). Run it on a quiet machine.

const PLAYS: Dictionary = {"horde": true, "v2": [true, true], "assists": [[], []]}   # the host's own setup (SimHub.setup: both slots v2), then the game's default world for the seed (WorldDefault.apply, as SimHost.new_match)
const LEVELS: Array = ["easy", "medium", "hard"]
const DEATH := ["kill", "dead", "death", "die", "dies", "died", "slain", "murder"]
## G8b's line: 650 in window 9 (the EP), once a seat's lunge is paced by its distance (Encounter's horde-lunge-pace). One kind of step above 600 is
## left: a rush held up by the floor over a ridge drops past its edge in one tick (SimFighter.stepRush; 604 in window 9's G3, run 598).
## docs/sim/pending/rush-drop-cap/ caps it, and the line goes back to 600 when that lands (the mood window).
const JUMP: float = 650.0   # units a tick: above any step a body takes (the tap chase, the fastest rush, is 20,000 a second: 333 a tick)

var args: Dictionary = {}
var fails: int = 0
var checks: int = 0


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
		print("FAIL  " + what)
	else:
		print("ok    " + what)


## The pad's memory between ticks, a seat each (the trial probe's medium pad).
class Pad:
	var seat: int = 0
	var seed: int = 1
	var plans: Dictionary = {}
	var seen: Dictionary = {}
	var lastPress: int = -1000


func _r(seed: int, key: String, n: int) -> float:
	return SimRng.keyed(seed, key, n)


func _near(S: SimState, s: int):
	var a = S.fighters[s]
	var best = null
	var bd: float = INF
	for k in range(SimHorde.seats, S.fighters.size()):
		var f = S.fighters[k]
		if f.out or f.hd.phase < 1 or f.hd.phase > 5:
			continue
		var d: float = DirBands.dist(a, f)
		if d < bd:
			bd = d
			best = f
	return best


## One of everything else a pad can send (horde_check's pad that presses everything), by a keyed draw.
func _odd(i: SimIntent, u: int) -> void:
	match u:
		0: i.heavy = true
		1: i.sig = true
		2: i.context = true
		3:
			i.mode = 1
			i.light = true
		4:
			i.mode = 1
			i.heavy = true
		5:
			i.rsStart = true
			i.rsHeld = true
			i.rsDir = 1
		6:
			i.rsStart = true
			i.rsHeld = true
			i.rsMask = 2
			i.rsDir = 1
		7:
			i.lightHeld = true
			i.upgrade = 1
		8: i.charge = true


func _intent(S: SimState, p: Pad, t: int) -> SimIntent:
	var i := SimIntent.new()
	i.mode = 0   # the physical family, as a real pad sends once RB is released (layout.gd); the RB presses below send 1
	var a = S.fighters[p.seat]
	if a.out or a.hd.phase == 7 or a.ai != null:
		return i
	if t % 37 == 0:
		_odd(i, int(_r(p.seed, "gate.odd", t) * 9.0) % 9)
		return i
	var M = _near(S, p.seat)
	var reach: float = DirHorde.lungeReach(S)
	if M != null:
		var d: float = DirBands.dist(a, M)
		var dx: float = SimWrap.sdx(a.x, M.x)
		if d > reach * 0.7:
			i.mx = 1.0 if dx > 0.0 else -1.0
			i.my = clampf((M.y - a.y) / 400.0, -1.0, 1.0)
			i.dash = absf(dx) > 1500.0
	var target = null
	for k in range(SimHorde.seats, S.fighters.size()):
		var f = S.fighters[k]
		if f.out or f.hd.phase != 3 or S.horde.mark[k] != p.seat:
			continue
		var key: int = k * 1000003 + f.hd.at
		if not p.seen.has(key):
			p.seen[key] = t
			var how: int = 0
			if _r(p.seed, "pad.defend", key) < 0.5:
				var u: float = _r(p.seed, "pad.how", key)
				how = 1 if u < 0.6 else (2 if u < 0.8 else 3)
			p.plans[key] = [how, f.hd.at]
		if t - int(p.seen[key]) >= 12 and target == null:
			target = f
	for key in p.plans.keys():
		var pl: Array = p.plans[key]
		var due: int = int(pl[1]) - S.tick
		if due < -3:
			p.plans.erase(key)
			continue
		match int(pl[0]):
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
	if i.guard or i.dodge:
		return i
	if t - p.lastPress >= 15 and M != null and (DirBands.dist(a, M) <= reach or target != null):
		p.lastPress = t
		if _r(p.seed, "pad.wide", t) < 0.1:
			return i
		if target != null:
			i.mx = 1.0 if SimWrap.sdx(a.x, target.x) > 0.0 else -1.0
		i.light = true
	return i


## The fields an away body must keep across a tick it is away for (not stepped, not moved, nothing filled).
func _still(f) -> Array:
	return [f.x, f.y, f.z, f.vx, f.vy, f.power, f.ki, f.hp, f.tier, f.state, f.stunTicks]


## One run to its end, with its counters. A recorded run is replayed after.
func _run(i: int, maxTicks: int, record: bool, inject: bool = false) -> Dictionary:
	var lv: String = LEVELS[i % 3]
	var mode: int = (i / 3) % 4
	var seed: int = 1000 + i
	var su: Dictionary = PLAYS.duplicate(true)
	su["aiLevel"] = lv
	su = WorldDefault.apply(su, seed, true)
	var two: bool = mode == 2
	var S := SimCore.createSim()
	var rec: SimReplay = null
	if record:
		rec = SimReplay.recorder(S, seed, {"p1": false, "p2": not two}, su)
	else:
		SimCore.newMatch(S, seed, {"p1": false, "p2": not two}, su)
	var joinAt: int = -1
	var leaveAt: int = -1
	var backAt: int = -1
	if mode == 3:
		joinAt = 600 + int(_r(seed, "gate.join", 0) * 8400.0)
		if _r(seed, "gate.leave", 0) < 0.5:
			leaveAt = joinAt + 900 + int(_r(seed, "gate.leave", 1) * 1800.0)
			backAt = leaveAt + 300 + int(_r(seed, "gate.leave", 2) * 900.0)
	var pads: Array = []
	for s in range(2):
		var p := Pad.new()
		p.seat = s
		p.seed = seed * 31 + s
		pads.append(p)
	var c := {"ex": 0, "locked": 0, "awayMoved": 0, "awayHit": 0, "placePower": 0, "gated": 0, "packLaunch": 0, "packKnock": 0, "packGrab": 0,
		"held": 0, "pushed": 0, "deathWords": 0, "toggles": 0, "blasts": 0, "refused": 0, "stunAny": 0, "packHits": 0, "jumps": 0, "stepMax": 0.0, "homing": 0, "lodges": 0, "lodgeMax": 0.0}
	var end: int = 0
	var t: int = 0
	var prevMove: Array = [0.0, 0.0]
	while t < maxTicks:
		if t == joinAt or t == leaveAt or t == backAt:
			if rec != null:
				rec.toggle(1)
			else:
				SimCore.toggleAI(S, 1)
			c.toggles += 1
		var ins: Array = [null, null, null, null, null]
		for p in pads:
			ins[p.seat] = _intent(S, p, t)
		var away: Dictionary = {}
		for k in range(S.fighters.size()):
			if S.fighters[k].out:
				away[k] = _still(S.fighters[k])
		var pre: Array = []
		for s in range(SimHorde.seats):
			pre.append([S.fighters[s].x, S.fighters[s].rush != null, S.fighters[s].stunTicks])
		var at: Array = []
		for f in S.fighters:
			at.append([f.x, f.y, f.out])
		if rec != null:
			rec.step(ins)
		else:
			SimCore.step(S, ins)
		if inject and int(c.get("injected", 0)) == 0:   # the negative control: park the body a seat is rushing at, by the core's park alone
			for s in range(SimHorde.seats):
				var A = S.fighters[s]
				if not A.out and A.rush != null and A.rush.tgt != null and A.rush.tgt.hd != null and A.rush.tgt.hd.kind != 0 and not A.rush.tgt.out:
					var M = A.rush.tgt
					M.out = true
					M.hd.phase = 0
					M.hd.t = S.tick + 2
					SimHorde.park(M)
					c["injected"] = t
					break
		# G6: an exchange, a locked seat
		if DirBrawl.exOf(S) != null:
			c.ex += 1
		for s in range(SimHorde.seats):
			var P = S.fighters[s]
			if not P.out and P.state == "locked":
				c.locked += 1
			if not P.out and P.stunTicks > 0:
				c.stunAny += 1   # (for information: a stun of the player's own, from his own press)
		# G7: away bodies untouched (a place that came in this tick and fell again within it was in the fight between); places' power
		var came: Dictionary = {}
		var lodged: Dictionary = {}   # G8b: World's lodge placed the body this tick
		for e in S.out.fx:
			if e.type == "cue" and (String(e.kind) == "horde_arrive" or String(e.kind) == "horde_join"):
				came[int(e.actor)] = true
			elif e.type == "lodge":
				lodged[int(e.actor)] = true
		for k in away.keys():
			if S.fighters[k].out and not came.has(k) and _still(S.fighters[k]) != away[k]:
				c.awayMoved += 1
		for g in S.fighters:   # G8b: nothing homes on an away body at a tick's end
			if not g.out and g.rush != null and g.rush.tgt != null and g.rush.tgt.out:
				c.homing += 1
		for k in range(S.fighters.size()):   # ... and no body in the fight jumps
			var f = S.fighters[k]
			if f.out or bool(at[k][2]) or came.has(k):
				continue
			var step: float = SimDetMath.hypot(SimWrap.sdx(float(at[k][0]), f.x), f.y - float(at[k][1]))
			if lodged.has(k):   # a placement, not a step: counted on its own row
				c.lodges += 1
				c.lodgeMax = maxf(float(c.lodgeMax), step)
				continue
			if step > JUMP:
				c.jumps += 1
				if c.jumps <= 3:
					print("JUMP t%d slot %d from (%.0f, %.0f) to (%.0f, %.0f), %.0f units" % [t, k, float(at[k][0]), float(at[k][1]), f.x, f.y, step])
			else:
				c.stepMax = maxf(float(c.stepMax), step)
		for k in range(SimHorde.seats, S.fighters.size()):
			if S.fighters[k].power > 0.0:
				c.placePower += 1
				break
		# G8: the whole fight held
		if S.dirS.stop > 0.0 or S.pause.left > 0:
			c.held += 1
		for e in S.out.fx:
			match e.type:
				"damage":
					var v: int = int(e.victim)
					if away.has(v) and S.fighters[v].out and not came.has(v):
						c.awayHit += 1
				"shot_hit":
					if int(e.victim) >= SimHorde.seats and String(e.outcome) == "hit":
						c.blasts += 1
				"launch":
					if int(e.target) >= SimHorde.seats and int(e.actor) < SimHorde.seats and int(e.actor) >= 0:
						c.packLaunch += 1   # (a launch event's actor is the sent body, its target the launcher)
				"knockback":
					if int(e.attacker) >= SimHorde.seats and int(e.victim) < SimHorde.seats:
						c.packKnock += 1
				"cue":
					var kd: String = String(e.kind)
					if kd.begins_with("horde"):
						var words: String = (kd + " " + String(e.text) + " " + String(e.source)).to_lower()
						for w in DEATH:
							if (" " + words.replace("_", " ") + " ").contains(" " + w + " "):
								c.deathWords += 1
					if kd.contains("grab") and int(e.actor) >= SimHorde.seats:
						c.packGrab += 1
					if kd == "press_refused":
						c.refused += 1
					if kd == "horde_pack" and String(e.text) == "hit":
						c.packHits += 1
						var ps: int = int(e.actor)   # (the cue's actor is the struck seat; its source the striker's keys)
						if S.fighters[ps].stunTicks > int(pre[ps][2]):
							c.gated += 1   # G8: a pack blow that landed and gated the seat's input (its stun rose on that tick)
		# G8: a seat pushed against its held stick with a pack body in reach (the solid-body reading's proxy)
		for s in range(SimHorde.seats):
			var a = S.fighters[s]
			var ii: SimIntent = ins[s]
			if a.out or a.hd.phase == 7 or ii == null or absf(ii.mx) < 0.5 or pre[s][1] or a.rush != null or a.state != "free":
				continue
			var moved: float = SimWrap.sdx(float(pre[s][0]), a.x)
			var was: float = float(prevMove[s])
			prevMove[s] = moved
			if moved * ii.mx < -2.0 and moved * ii.mx < was * ii.mx - 1.0 and _near(S, s) != null and DirBands.dist(a, _near(S, s)) <= 4.0 * DirBands.BH:
				c.pushed += 1   # speeding up against the held stick (braking after a flip is the fighter's own momentum: the trial probe's reading 7)
		S.out.fx.clear()
		S.out.feed.clear()
		t += 1
		if SimCore.ended(S):
			end = S.horde.over
			break
	var r := {"i": i, "seed": seed, "level": lv, "world": WorldDefault.describe(S), "mode": ["alone", "alone", "two", "join"][mode], "end": end, "ticks": t, "wave": S.horde.wave,
		"runT": S.horde.t, "felled": S.horde.felled, "taken": [S.fighters[0].hd.taken, S.fighters[1].hd.taken], "downs": [S.fighters[0].hd.downs, S.fighters[1].hd.downs],
		"lost": [snappedf(1.0 - S.fighters[0].hp / S.fighters[0].maxhp, 0.001), snappedf(1.0 - S.fighters[1].hp / S.fighters[1].maxhp, 0.001)],
		"casualties": S.world.casualties if S.world != null else 0.0, "c": c, "hash": SimHash.stateHash(S).gameplay}
	if rec != null:
		var rp: Dictionary = rec.finish().duplicate(true)
		var res: Dictionary = SimReplay.play(rp)
		r["replay"] = {"ok": bool(res.ok), "reason": String(res.reason), "firstBad": int(res.firstBadTick), "toggles": rp.toggles.size()}
	return r


## G5 from the source: the horde's two files draw only by key (SimRng.keyed), never from the match's stream.
func _g5() -> void:
	for path in ["res://sim/core/horde.gd", "res://sim/director/horde.gd"]:
		var src: String = FileAccess.get_file_as_string(path)
		var bad: int = 0
		var keyed: int = 0
		for line in src.split("\n"):
			var code: String = line.split("#")[0]
			if code.contains("S.rng") or code.contains("randf") or code.contains("randi") or code.contains("RandomNumberGenerator") or code.contains(".next()"):
				bad += 1
			if code.contains("SimRng.keyed("):
				keyed += 1
		ok(bad == 0 and src.length() > 0, "G5: %s draws only by key (%d keyed draws, %d from a stream)" % [path, keyed, bad])


func _q(a: Array, p: float) -> float:
	var b: Array = a.duplicate()
	b.sort()
	return float(b[mini(b.size() - 1, int(floor(p * b.size())))]) if b.size() > 0 else 0.0


func _mean(a: Array) -> float:
	var t: float = 0.0
	for x in a:
		t += float(x)
	return t / float(maxi(1, a.size()))


## The frame record's sim half: one run, every tick timed.
func _prof(two: bool) -> void:
	var seed: int = 4001
	var su: Dictionary = PLAYS.duplicate(true)
	su["aiLevel"] = "medium"
	su = WorldDefault.apply(su, seed, true)
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed, {"p1": false, "p2": not two}, su)
	var pads: Array = []
	for s in range(2):
		var p := Pad.new()
		p.seat = s
		p.seed = seed * 31 + s
		pads.append(p)
	var byWave: Dictionary = {}
	var w8: Array = []      # [us, bodies in the fight] each tick of wave 8
	for t in range(50000):
		var ins: Array = [null, null, null, null, null]
		for p in pads:
			ins[p.seat] = _intent(S, p, t)
		var t0: int = Time.get_ticks_usec()
		SimCore.step(S, ins)
		var us: int = Time.get_ticks_usec() - t0
		S.out.fx.clear()
		S.out.feed.clear()
		var w: int = S.horde.wave
		if not byWave.has(w):
			byWave[w] = []
		byWave[w].append(us)
		if w == 8 and S.horde.rest == 0:
			var n: int = 0
			for k in range(SimHorde.seats, S.fighters.size()):
				if not S.fighters[k].out:
					n += 1
			w8.append([us, n])
		if SimCore.ended(S):
			break
	for w in byWave.keys():
		var a: Array = byWave[w]
		print("PROF wave %d: %d ticks, mean %.3f ms, p50 %.3f, p99 %.3f, max %.3f" % [w, a.size(), _mean(a) / 1000.0, _q(a, 0.5) / 1000.0, _q(a, 0.99) / 1000.0, _q(a, 1.0) / 1000.0])
	var best: int = -1
	var bn: int = -1
	var run: int = 0
	for i in range(w8.size()):
		run += int(w8[i][1])
		if i >= 3600:
			run -= int(w8[i - 3600][1])
		if i >= 3599 and run > bn:
			bn = run
			best = i - 3599
	if best >= 0:
		var m: Array = []
		for i in range(best, best + 3600):
			m.append(w8[i][0])
		print("PROF wave 8's thickest minute (%.2f pack bodies in the fight on average): mean %.3f ms, p99 %.3f ms, max %.3f ms (design reading 12: mean at most 1.0, p99 at most 2.5)" % [float(bn) / 3600.0, _mean(m) / 1000.0, _q(m, 0.99) / 1000.0, _q(m, 1.0) / 1000.0])
	else:
		print("PROF wave 8 is shorter than a minute (%d ticks): its ticks, mean %.3f ms, p99 %.3f ms" % [w8.size(), _mean(w8.map(func(x): return x[0])) / 1000.0, _q(w8.map(func(x): return x[0]), 0.99) / 1000.0])
	print("PROF the run: end %d at wave %d, %d ticks (%s)" % [S.horde.over, S.horde.wave, S.horde.t, "two" if two else "alone"])


## The jump row alone (CI): run 0 for 3,000 ticks, the fix on (0 jumps) or off (--negative-control: a jump seen).
func _jumpRow(neg: bool) -> void:
	var r: Dictionary = _run(0, 3000, false, neg)
	if neg:
		ok(int(r.c.get("injected", 0)) > 0 and int(r.c.homing) > 0 and int(r.c.jumps) > 0, "NEGATIVE CONTROL: a body parked while a seat rushes at it (tick %d) is seen homed on (%d ticks) and a body jumps (%d)" % [int(r.c.get("injected", 0)), int(r.c.homing), int(r.c.jumps)])
	else:
		ok(int(r.c.homing) == 0 and int(r.c.jumps) == 0, "G8b: no rush homes on an away body at a tick's end (%d) and no seat or pack body in the fight moves more than %.0f units in a tick (%d jumps; the largest step %.0f; %d lodge ticks placed, not counted)" % [int(r.c.homing), JUMP, int(r.c.jumps), float(r.c.stepMax), int(r.c.lodges)])
	print("HORDE JUMP: %d check(s) failed" % fails)


func _init() -> void:
	if OS.get_cmdline_user_args().has("--jump-row"):
		_jumpRow(OS.get_cmdline_user_args().has("--negative-control"))
		quit(1 if fails > 0 else 0)
		return
	for a in OS.get_cmdline_user_args():
		if a == "--prof" or a.begins_with("--prof="):
			_prof(a == "--prof=two")
			quit(0)
			return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):
			var kv: PackedStringArray = a.substr(2).split("=", true, 1)
			args[kv[0]] = kv[1]
	var from: int = int(args.get("from", "0"))
	var to: int = int(args.get("to", "1000"))
	var every: int = int(args.get("every", "50"))
	var maxTicks: int = int(args.get("ticks", "50000"))
	var modes: String = String(args.get("modes", "0123"))   # (a sweep of some seatings only: 0 1 alone, 2 two, 3 a join)
	if args.get("g5", "1") == "1":
		_g5()
	var tot := {"runs": 0, "ended": 0, "ex": 0, "locked": 0, "awayMoved": 0, "awayHit": 0, "placePower": 0, "gated": 0, "packLaunch": 0, "packKnock": 0,
		"packGrab": 0, "held": 0, "pushed": 0, "deathWords": 0, "casualties": 0.0, "replays": 0, "replaysOk": 0, "blasts": 0, "stunAny": 0, "packHits": 0, "refused": 0, "jumps": 0, "stepMax": 0.0, "homing": 0, "lodges": 0, "lodgeMax": 0.0}
	var t0: int = Time.get_ticks_msec()
	for i in range(from, to):
		if not modes.contains(str((i / 3) % 4)):
			continue
		var rec: bool = every > 0 and i % every == 0
		var r: Dictionary = _run(i, maxTicks, rec)
		print("RUN " + JSON.stringify(r))
		tot.runs += 1
		if int(r.end) >= 1 and int(r.end) <= 3:
			tot.ended += 1
		for k in ["ex", "locked", "awayMoved", "awayHit", "placePower", "gated", "packLaunch", "packKnock", "packGrab", "held", "pushed", "deathWords", "blasts", "stunAny", "packHits", "refused", "jumps", "homing", "lodges"]:
			tot[k] += int(r.c[k])
		tot.stepMax = maxf(float(tot.stepMax), float(r.c.stepMax))
		tot.lodgeMax = maxf(float(tot.lodgeMax), float(r.c.lodgeMax))
		tot.casualties += float(r.casualties)
		if r.has("replay"):
			tot.replays += 1
			if bool(r.replay.ok):
				tot.replaysOk += 1
	print("TOTAL " + JSON.stringify(tot) + " in %d s" % ((Time.get_ticks_msec() - t0) / 1000))
	ok(tot.ended == tot.runs, "G3: every run ended by a ruled end (%d of %d)" % [tot.ended, tot.runs])
	ok(tot.replaysOk == tot.replays, "G4: recorded runs replay to the same hash (%d of %d)" % [tot.replaysOk, tot.replays])
	ok(tot.ex == 0 and tot.locked == 0, "G6: no exchange ever ran (%d ticks) and no seat was locked (%d)" % [tot.ex, tot.locked])
	ok(tot.awayMoved == 0 and tot.awayHit == 0 and tot.placePower == 0, "G7: away bodies inert (%d changed, %d hit) and places' power 0 (%d ticks above)" % [tot.awayMoved, tot.awayHit, tot.placePower])
	ok(tot.gated == 0 and tot.packLaunch == 0 and tot.packKnock == 0 and tot.packGrab == 0 and tot.held == 0, "G8: 0 seat ticks gated (%d), 0 pack launches (%d), knock-backs (%d) or grabs (%d), 0 whole-fight holds (%d)" % [tot.gated, tot.packLaunch, tot.packKnock, tot.packGrab, tot.held])
	ok(tot.homing == 0 and tot.jumps == 0, "G8b: no rush homed on an away body at a tick's end (%d) and no seat or pack body in the fight moved more than %.0f units in a tick (%d jumps; the largest step %.0f)" % [tot.homing, JUMP, tot.jumps, float(tot.stepMax)])
	print("note  G8b's lodge row: %d ticks a body was lodged in a building (World's lodge puts it past the face in one tick; the largest %.0f units) were placements, not steps (the EP, window 9)" % [int(tot.lodges), float(tot.lodgeMax)])
	ok(tot.pushed == 0, "G8: no seat pushed against its held stick with a pack body in reach (%d; the sim has no body-against-body collision)" % tot.pushed)
	ok(tot.casualties == 0.0 and tot.deathWords == 0, "G9: 0 bystander deaths (%.0f) and no death word in a horde cue (%d)" % [tot.casualties, tot.deathWords])
	print("HORDE GATES: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)
