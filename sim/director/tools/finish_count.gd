extends SceneTree
## Section 2a's counts in whole Pile-On matches (Game Design, docs/design/rulings-2026-12-20.md section 2a), the aimed finish on and off: two
## scripted pads that break a body, carry it one to four blows and finish it with B, each with its own habit for the left stick, on the 8 view
## seeds. Prints every finish by way and stick, the hits a juggle, the waves' lengths, the houses standing, the set pieces that arrive, and how
## far a low body slides; and each finishing B from its press: how soon its blow lands, by how far off the body was, and what spoilt it. Reads only; no
## verdict but the zeros. --quick=off and --stop=off play it without the quicker B and without the stop at the blow; --high=off without what brings
## a high fight back down.
## --alone: one player. The body lost to the pack is read for each enemy beaten and in the waves played to their end.
## --waves=2,3,4: whole runs of that many waves, each length by itself, with the aimed finish on: the body each player loses over a run, in 100ths of a
## whole body (rulings-2026-12-20.md section 2a, "Harder for two": 25 to 40 for two), and each wave's length. The body is filled again every tick, so
## nobody goes down and the pack plays for two throughout. Needs play.hostWaves and toughByWave (Orb's state). --before: with the numbers of before
## 27 December.
##   godot --headless --path . --script res://sim/director/tools/finish_count.gd [-- --seeds=1,2 --ticks=5400 --only=on --quick=off --stop=off --high=off --alone]

const BH: float = 75.0
const SEEDS: Array = [1017191, 2210477, 4400003, 5550123, 4400005, 6600007, 7700009, 8800011]
var _alone: bool = false
var _run: int = 0   # --waves: how many waves this run has (0: the data's own, for --ticks)
const HABITS: Array = ["rest", "toward", "aims"]


func _init() -> void:
	var seeds: Array = SEEDS
	var ticks: int = 5400
	var which: Array = [1, 0]
	var runs: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seeds="):
			seeds = Array(a.substr(8).split(",")).map(func(q): return int(q))
		elif a.begins_with("--ticks="):
			ticks = int(a.substr(8))
		elif a.begins_with("--only="):
			which = [1] if a.substr(7) == "on" else [0]
		elif a == "--alone":
			_alone = true
		elif a.begins_with("--waves="):
			runs = Array(a.substr(8).split(",")).map(func(q): return int(q))
		elif a == "--before":
			var hd: Dictionary = SimHorde.data()
			hd.pack.twoPlayers.damageByWaves = []
			hd.toughByWave.twoMul = 1.25
			hd.toughByWave.guard.fromWave = 3
		elif a == "--quick=off":
			DirFinish.cfg().landing.pressTicks = 0
		elif a == "--stop=off":
			DirFinish.cfg().landing.stopTicks = [0, 0, 0, 0]
		elif a == "--high=off":
			DirFinish.cfg().erase("high")
	DirHorde.setChargeForce(1)
	DirBeamMove.setStrikeForce(1)
	DirInterrupt.data().target.enabled = true
	if not runs.is_empty():
		quit(_runs(seeds, runs))
		return
	print("the finish's landing: %s" % str(DirFinish.cfg().landing))
	var bad: int = 0
	for on_ in which:
		DirFinish.force = on_
		var T: Dictionary = _tally()
		for sd in seeds:
			_match(int(sd), ticks, T)
		print("== the aimed finish %s, %d matches of %d ticks, %s" % ["on" if on_ == 1 else "off", seeds.size(), ticks, "one pad, alone" if _alone else "two pads"])
		for h in T.ways:
			var all: int = 0
			for w in T.ways[h]:
				all += int(T.ways[h][w])
			var parts: PackedStringArray = []
			for w in T.ways[h]:
				parts.append("%s %d (%.0f in 100)" % [w, int(T.ways[h][w]), 100.0 * float(T.ways[h][w]) / float(all)])
			print("  the stick %s: %d finishes: %s" % [h, all, ", ".join(parts)])
		if not T.upToward.is_empty():
			print("  up with the stick toward: what the press read, by DirFinish's words (0 at rest, 7 away, 3 toward): %s" % str(T.upToward))
		print("  %d juggles, %.2f blows each before the finish; bodies hit again after a finish %d; the same way three times running %d of %d, with B and the stick at rest %d of %d; the longest run of one way %d" % [int(T.juggles), float(T.catches) / maxf(1.0, float(T.juggles)), int(T.again), int(T.three), int(T.runs), int(T.rest[0]), int(T.rest[1]), int(T.longRun)])
		print("  from the blow until it's counted down: %d ticks at the longest; over the limit %d; finished and never counted %d" % [int(T.longest), int(T.late), int(T.uncounted)])
		print("  planned into something %d, arrived %d, into another building in front of it %d; met nothing %s" % [int(T.into), int(T.arrived), int(T.other), str(T.missed)])
		for q in range(4):
			var l: Array = T.low[q]
			if not l.is_empty():
				l.sort()
				print("  low, row %d: %d, from the striker to where it stops, bh: least %.1f, middle %.1f, most %.1f" % [q, l.size(), l[0], l[l.size() / 2], l[-1]])
		print("  plain across that meets the ground within 8 bh: %d of %d" % [int(T.first[0]), int(T.first[1])])
		var pt: PackedStringArray = []
		for q in [["arm", "at arm's length"], ["near", "up to 3 bh off"], ["far", "further"]]:
			var l2: Array = T.press[q[0]]
			l2.sort()
			if not l2.is_empty():
				pt.append("%s %d: middle %d, a quarter over %d" % [q[1], l2.size(), l2[l2.size() / 2], l2[(l2.size() * 3) / 4]])
		print("  a tapped finishing B from its press to its blow, ticks: %s" % "; ".join(pt))
		var ends: int = 0
		for q in T.end:
			ends += int(T.end[q])
		print("  %d finishing Bs pressed: %s; stops %d, %d of them cut short by a hit" % [ends, ", ".join(PackedStringArray(T.end.keys().map(func(q): return "%s %d (%.0f in 100)" % [q, int(T.end[q]), 100.0 * float(T.end[q]) / float(ends)]))), int(T.stops[0]), int(T.stops[1])])
		var wv: Array = T.waves
		wv.sort()
		print("  waves cleared %d, ticks each: middle %s; houses standing at the end %d of %d" % [wv.size(), str(wv[wv.size() / 2]) if not wv.is_empty() else "none", int(T.houses[0]), int(T.houses[1])])
		print("  body lost to the pack: %.0f in %d hits over %d minutes of play and %d enemies beaten: %.0f for 40 beaten, %.0f a minute; in the %d waves played to their end %.0f a wave" % [T.lost, int(T.hits), int(T.ticks) / 3600, int(T.felled),
			float(T.lost) * 40.0 / maxf(1.0, float(T.felled)), float(T.lost) * 3600.0 / float(T.ticks), wv.size(), float(T.waveLost) / maxf(1.0, float(wv.size()))])
		var hi: Array = T.high
		hi.sort()
		print("  a player's height over the ground, bh: a quarter under %.1f, the middle %.1f, a quarter over %.1f; over 12 bh %.0f in 100 of the time" % [hi[hi.size() / 4], hi[hi.size() / 2], hi[hi.size() * 3 / 4], 100.0 * float(hi.filter(func(q): return q > 12.0).size()) / float(hi.size())])
		if on_ == 1:
			bad = int(T.again) + int(T.late) + int(T.uncounted)
	DirFinish.force = -1
	DirHorde.setChargeForce(-1)
	DirBeamMove.setStrikeForce(-1)
	print("FINISH COUNT: %d that must be nought" % bad)
	quit(1 if bad > 0 else 0)


func _tally() -> Dictionary:
	return {"ways": {}, "juggles": 0, "catches": 0, "finishes": 0, "again": 0, "late": 0, "longest": 0, "uncounted": 0, "into": 0, "arrived": 0, "other": 0, "low": [[], [], [], []], "waves": [], "houses": [0, 0], "three": 0, "runs": 0, "rest": [0, 0], "longRun": 0, "press": {"arm": [], "near": [], "far": []}, "end": {}, "stops": [0, 0], "high": [], "lost": 0.0, "waveLost": 0.0, "felled": 0, "hits": 0, "ticks": 0, "missed": [], "upToward": [], "first": [0, 0]}


## --waves: each length's runs, one line a run and one for them all. The exit code is 1 when the data's switches aren't Orb's.
func _runs(seeds: Array, runs: Array) -> int:
	var d: Dictionary = SimHorde.data()
	print("run by run, %s, Medium: x%.2f to break for two, the pack's blows by the run's waves %s, bruisers guard from wave %d; hostWaves %s, toughByWave %s" % ["one pad, alone" if _alone else "two pads",
		float(d.toughByWave.twoMul), str(d.pack.twoPlayers.damageByWaves), int(d.toughByWave.guard.fromWave), str(d.play.hostWaves), str(d.toughByWave.enabled)])
	if not bool(d.play.hostWaves) or not bool(d.toughByWave.enabled):
		print("FINISH COUNT: the data isn't Orb's state, so nothing is counted")
		return 1
	DirFinish.force = 1
	for n in runs:
		_run = int(n)
		var each: Array = []
		var by: Array = []
		for w in range(_run):
			by.append([])
		for sd in seeds:
			var T: Dictionary = _tally()
			T["by"] = [0.0, 0.0]
			_match(int(sd), 60000, T)
			var part: PackedStringArray = []
			for s in range(1 if _alone else 2):
				each.append(100.0 * float(T.by[s]))
				part.append("%.1f" % each[-1])
			for w in range(mini(T.waves.size(), _run)):
				by[w].append(int(T.waves[w]))
			print("  %d waves, seed %d: body lost %s in 100; waves cleared %d%s, ticks %s; hits %d, enemies beaten %d" % [_run, int(sd), " and ".join(part), T.waves.size(), "" if int(T.over) == 1 else " (NOT TO ITS END: over %d)" % int(T.over), str(T.waves), int(T.hits), int(T.felled)])
		each.sort()
		var sum: float = 0.0
		for q in each:
			sum += q
		print("== %d waves, %d runs: body lost by each player %.1f in 100 (least %.1f, middle %.1f, most %.1f); each wave's ticks, the mean: %s" % [_run, seeds.size(), sum / float(each.size()), each[0], each[each.size() / 2], each[-1],
			str(by.map(func(q): return int(round(float(q.reduce(func(x, y): return x + y, 0)) / maxf(1.0, float(q.size()))))))])
	DirFinish.force = -1
	DirHorde.setChargeForce(-1)
	DirBeamMove.setStrikeForce(-1)
	print("FINISH COUNT: the runs are counted")
	return 0


func _match(sd: int, ticks: int, T: Dictionary) -> void:
	var S := SimCore.createSim()
	SimCore.newMatch(S, sd, {"p1": false, "p2": _alone}, {"horde": true, "intro": false, "juggle": true, "power": true, "dash": true, "slip": true, "kick": true, "flatOut": 3500.0, "v2": [true, true]}.merged({"waves": _run, "aiLevel": "medium"} if _run > 0 else {}))
	var houses: int = 0
	for b in S.buildings:
		houses += 1 if b.alive else 0
	T.houses[1] += houses
	var pad: Array = [{"n": 0, "want": 0, "hold": 0, "stick": Vector2.ZERO, "habit": "rest", "said": "rest", "last": 0, "fin": []}, {"n": 0, "want": 0, "hold": 0, "stick": Vector2.ZERO, "habit": "rest", "said": "rest", "last": 0, "fin": []}]
	var live: Dictionary = {}   # a finished body -> [the tick of its blow, its way, row, low, the striker's x, the set piece, its building's health then]
	var mem: Array = [[], []]
	var met: Dictionary = {}    # a body finished into a building -> it has met one, the planned one or another
	var stopOf: Array = [0, 0]
	var wave0: int = S.tick
	var lost0: float = T.lost
	for t in range(ticks):
		if S.horde.over != 0:
			break
		var ins: Array = []
		for s in range(2):
			var P = S.fighters[s]
			if P.out:
				ins.append(null)
				continue
			ins.append(_pad(S, s, pad[s], t))
			T.lost += maxf(0.0, P.maxhp - P.hp)   # (since it was filled, a tick ago)
			if T.has("by"):
				T.by[s] += maxf(0.0, P.maxhp - P.hp) / P.maxhp
			T.hits += 1 if P.hp < P.maxhp - 0.001 else 0
			T.ticks += 1
			T.high.append(DirFinish.over(S, P) / BH)
			P.hp = P.maxhp
			P.ki = maxf(P.ki, 60.0)
		var plan: Array = [DirHorde._tg(S.fighters[0], DirFinish.F_B), DirHorde._tg(S.fighters[1], DirFinish.F_B)]
		SimCore.step(S, [ins[0], ins[1], null, null, null])
		for s in range(2):
			if DirFinish.holding(S.fighters[s]) and stopOf[s] == 0:
				stopOf[s] = DirHorde._tg(S.fighters[DirHorde._tg(S.fighters[s], DirFinish.F_HB) - 1], DirFinish.F_HE) - 1
				T.stops[0] += 1
			elif stopOf[s] != 0 and not DirFinish.holding(S.fighters[s]):
				T.stops[1] += 1 if S.tick < stopOf[s] else 0
				stopOf[s] = 0
		for e in S.out.fx:
			if e.type == "cue" and int(e.actor) in [0, 1] and not pad[int(e.actor)].fin.is_empty():
				if String(e.kind) != "horde_pack" or not S.out.fx.any(func(q): return q.type == "cue" and String(q.kind) == "horde_charge" and String(q.text) == "shrug" and q.actor == e.actor):   # (a hit the charge outlasts spoils nothing)
					_ended(T, pad[int(e.actor)], e, S.tick)
			if e.type == "damage" and live.has(S.fighters[int(e.actor)] if int(e.actor) >= 0 and int(e.actor) < S.fighters.size() else null) and int(e.attacker) in [0, 1] and String(e.kind) in ["light", "medium", "heavy"]:
				T.again += 1
			if e.type == "building_hit" and int(e.actor) >= 2 and int(e.actor) < S.fighters.size():
				met[S.fighters[int(e.actor)]] = true
			if e.type != "cue":
				continue
			var f = S.fighters[int(e.actor)] if int(e.actor) >= 0 and int(e.actor) < S.fighters.size() else null
			match String(e.kind):
				"horde_blow":
					if String(e.text) == "start" and String(e.cause) == "up" and int(e.actor) < 2 and pad[int(e.actor)].said == "toward":
						var P2 = S.fighters[int(e.actor)]
						T.upToward.append(DirFinish.ask(S, P2, DirHorde._blowBody(S, P2), 0))
				"horde_break":
					T.juggles += 1
				"horde_juggle":
					T.catches += 1
					if live.has(f):
						T.again += 1
				"horde_finish":
					var s: int = int(e.attacker)
					_said(T, pad[s].said if String(e.source) == "B" else String(e.source), String(e.text), mem[s])
					var b: int = int(plan[s]) - 1 if String(e.text) == "into" else -9
					met.erase(f)
					live[f] = [S.tick + int(e.n), String(e.text), int(e.stage), String(e.cause) == "low", S.fighters[s].x, b, (S.buildings[b].hp + S.buildings[b].floors * 1000.0) if b >= 0 else 0.0, -1.0]
				"horde_slam":
					var s2: int = int(e.attacker)
					_said(T, pad[s2].said if String(e.source) == "B" else "stick or cap", "spike", mem[s2])
				"horde_wave":
					wave0 = S.tick
					lost0 = T.lost
				"horde_rest":
					T.waveLost += float(T.lost) - lost0
					T.waves.append(S.tick - wave0)
		for f in live.keys():
			var v: Array = live[f]
			if not f.out and v[7] < 0.0 and (f.jContacts > 0 or f.flightHits > 0):
				v[7] = absf(SimWrap.sdx(float(v[4]), f.x)) / BH
				if v[1] == "across" and not v[3]:
					T.first[1] += 1
					T.first[0] += 1 if v[7] <= 9.5 else 0   # (8 from the body, which was up to 1.5 from its striker)
			if not f.out and DirFinish.sent(f):
				v.resize(9)
				v[8] = absf(SimWrap.sdx(float(v[4]), f.x)) / BH
				if int(v[5]) == -2 and f.jContacts > 0 and WorldBiomes.biomeAt(f.x) == "mountains":
					v[6] = 1.0
				continue
			var took: int = S.tick - int(v[0])
			T.longest = maxi(T.longest, took)
			if took > int(DirFinish.cfg().downTicks) + 1:
				T.late += 1
			if v[3] and v.size() > 8 and v[8] != null:
				(T.low[int(v[2])] as Array).append(float(v[8]))
			if v[1] == "into":
				T.into += 1
				var b2: int = int(v[5])
				var hit: bool = (S.buildings[b2].hp + S.buildings[b2].floors * 1000.0) < float(v[6]) or not S.buildings[b2].alive if b2 >= 0 else float(v[6]) == 1.0
				T.arrived += 1 if hit else 0
				if not hit and met.has(f):
					T.other += 1   # another building stood in front of the planned one
				elif not hit:
					T.missed.append("%d at %d, %s" % [sd, S.tick, "a building" if b2 >= 0 else "a mountain"])
			live.erase(f)
		S.out.fx.clear()
		S.out.feed.clear()
	T.uncounted += live.keys().filter(func(f): return S.tick - int(live[f][0]) > int(DirFinish.cfg().downTicks) + 1).size()
	T.felled += S.horde.felled
	if _run > 0:
		T["over"] = S.horde.over
		if S.horde.over == 1:
			T.waves.append(S.tick - wave0)   # (the last wave ends the run, with no rest after it)
	for b in S.buildings:
		T.houses[0] += 1 if b.alive else 0
	SimCore.dispose(S)


## A finishing B's end, from the seat's own cues: its blow landed, a pack blow spoilt it (as it was held, or on its way), or it found nobody.
func _ended(T: Dictionary, p: Dictionary, e, tick: int) -> void:
	var how: String = ""
	match String(e.kind) + " " + String(e.text):
		"horde_blow land":
			how = "landed"
			if p.fin[2] <= 2:
				T.press["arm" if p.fin[1] <= 87.0 else ("near" if p.fin[1] <= 3.0 * BH else "far")].append(tick - int(p.fin[0]))
		"horde_charge spoiled":
			how = "spoilt while held"
		"horde_pack hit":
			how = "spoilt on its way"
		"horde_blow whiff", "horde_blow air":
			how = "found nobody"
	if how != "":
		T.end[how] = int(T.end.get(how, 0)) + 1
		p.fin = []


func _said(T: Dictionary, habit: String, way: String, m: Array) -> void:
	T.finishes += 1
	if not T.ways.has(habit):
		T.ways[habit] = {}
	T.ways[habit][way] = int(T.ways[habit].get(way, 0)) + 1
	m.append(way)
	var run: int = 0
	while run < m.size() and m[m.size() - 1 - run] == way:
		run += 1
	T.longRun = maxi(int(T.longRun), run)
	if m.size() >= 3:
		T.runs += 1
		var same: bool = m[-1] == m[-2] and m[-2] == m[-3]
		T.three += 1 if same else 0
		if habit == "rest":   # the game's own pick: section 2a's bar
			T.rest[1] += 1
			T.rest[0] += 1 if same else 0


## A pad: it flies at its target, taps X and Y until the body breaks, carries it `want` blows, then B with its habit's stick (held for a level
## now and then). The habit changes with each body.
func _pad(S: SimState, s: int, p: Dictionary, t: int) -> SimIntent:
	var i := SimIntent.new()
	var A = S.fighters[s]
	if A.out or A.hd.phase == 7:
		return i
	var k: int = S.horde.mark[s]
	var M = S.fighters[k]
	if M.out or M.hd.kind == 0:
		return i
	var dx: float = SimWrap.sdx(A.x, M.x)
	var dy: float = M.y - A.y
	var d: float = SimDetMath.hypot(dx, dy)
	if p.hold > 0:   # a held B
		p.hold -= 1
		i.sigHeld = p.hold > 0
		if p.said == "toward":
			p.stick.x = 1.0 if dx >= 0.0 else -1.0   # it stays toward the enemy, whichever side they're on by now
		i.mx = p.stick.x
		i.my = p.stick.y
		return i
	if d > 2.0 * BH:
		i.mx = clampf(dx / maxf(d, 1.0), -1.0, 1.0)
		i.my = clampf(dy / maxf(d, 1.0), -1.0, 1.0)
	if A.hd.at != 0 or t % 7 != s:
		return i
	if not DirHorde.broken(M):
		p.n = 0
		if d < 4.0 * BH:
			i.light = (t / 7) % 3 != 0
			i.heavy = not i.light
		return i
	if p.last != k * 100000 + S.horde.felled:
		p.last = k * 100000 + S.horde.felled
		p.n = 0
		var q: float = SimRng.keyed(int(S.game.seed), "pad", t * 2 + s)
		p.want = int(q * 4.0)
		p.habit = HABITS[int(q * 977.0) % 3]
	if not DirHorde.jugOk(M) or d > 4.0 * BH:
		return i
	if p.n < p.want and not DirHorde._onGround(M):
		p.n += 1
		i.light = true
		return i
	var fw: float = 1.0 if dx >= 0.0 else -1.0
	match String(p.habit):
		"toward":
			p.stick = Vector2(fw, 0.0)
		"aims":
			p.stick = [Vector2(0.0, 1.0), Vector2(fw, 1.0), Vector2(fw, -1.0), Vector2(0.0, -1.0), Vector2(fw, 0.0)][(t / 7) % 5]
		_:
			p.stick = Vector2.ZERO
	p.said = p.habit   # (the habit at the press: the partner's kill can change the next one while this blow still flies)
	i.sig = true
	i.sigHeld = true
	p.hold = [2, 2, 14, 32][(t / 35) % 4]
	p.fin = [S.tick + 1, d, p.hold]   # (the step that reads it moves the tick on first)
	i.mx = p.stick.x
	i.my = p.stick.y
	return i
