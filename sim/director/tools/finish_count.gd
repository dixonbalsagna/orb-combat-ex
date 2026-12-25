extends SceneTree
## Section 2a's counts in whole Pile-On matches (Game Design, docs/design/rulings-2026-12-20.md section 2a), the aimed finish on and off: two
## scripted pads that break a body, carry it one to four blows and finish it with B, each with its own habit for the left stick, on the 8 view
## seeds. Prints every finish by way and stick, the hits a juggle, the waves' lengths, the houses standing, the set pieces that arrive, and how
## far a low body slides. Reads only; no verdict but the zeros.
##   godot --headless --path . --script res://sim/director/tools/finish_count.gd [-- --seeds=1,2 --ticks=5400 --only=on]

const BH: float = 75.0
const SEEDS: Array = [1017191, 2210477, 4400003, 5550123, 4400005, 6600007, 7700009, 8800011]
const HABITS: Array = ["rest", "toward", "aims"]


func _init() -> void:
	var seeds: Array = SEEDS
	var ticks: int = 5400
	var which: Array = [1, 0]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seeds="):
			seeds = Array(a.substr(8).split(",")).map(func(q): return int(q))
		elif a.begins_with("--ticks="):
			ticks = int(a.substr(8))
		elif a.begins_with("--only="):
			which = [1] if a.substr(7) == "on" else [0]
	DirHorde.setChargeForce(1)
	DirBeamMove.setStrikeForce(1)
	DirInterrupt.data().target.enabled = true
	var bad: int = 0
	for on_ in which:
		DirFinish.force = on_
		var T: Dictionary = {"ways": {}, "juggles": 0, "catches": 0, "finishes": 0, "again": 0, "late": 0, "longest": 0, "uncounted": 0, "into": 0, "arrived": 0, "low": [[], [], [], []], "waves": [], "houses": [0, 0], "three": 0, "runs": 0, "longRun": 0, "missed": [], "upToward": [], "first": [0, 0]}
		for sd in seeds:
			_match(int(sd), ticks, T)
		print("== the aimed finish %s, %d matches of %d ticks, two pads" % ["on" if on_ == 1 else "off", seeds.size(), ticks])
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
		print("  %d juggles, %.2f blows each before the finish; bodies hit again after a finish %d; the same way three times running %d of %d; the longest run of one way %d" % [int(T.juggles), float(T.catches) / maxf(1.0, float(T.juggles)), int(T.again), int(T.three), int(T.runs), int(T.longRun)])
		print("  from the blow until it's counted down: %d ticks at the longest; over the limit %d; finished and never counted %d" % [int(T.longest), int(T.late), int(T.uncounted)])
		print("  planned into something %d, arrived %d %s" % [int(T.into), int(T.arrived), str(T.missed)])
		for q in range(4):
			var l: Array = T.low[q]
			if not l.is_empty():
				l.sort()
				print("  low, row %d: %d, from the striker to where it stops, bh: least %.1f, middle %.1f, most %.1f" % [q, l.size(), l[0], l[l.size() / 2], l[-1]])
		print("  plain across that meets the ground within 8 bh: %d of %d" % [int(T.first[0]), int(T.first[1])])
		var wv: Array = T.waves
		wv.sort()
		print("  waves cleared %d, ticks each: middle %s; houses standing at the end %d of %d" % [wv.size(), str(wv[wv.size() / 2]) if not wv.is_empty() else "none", int(T.houses[0]), int(T.houses[1])])
		if on_ == 1:
			bad = int(T.again) + int(T.late) + int(T.uncounted)
	DirFinish.force = -1
	DirHorde.setChargeForce(-1)
	DirBeamMove.setStrikeForce(-1)
	print("FINISH COUNT: %d that must be nought" % bad)
	quit(1 if bad > 0 else 0)


func _match(sd: int, ticks: int, T: Dictionary) -> void:
	var S := SimCore.createSim()
	SimCore.newMatch(S, sd, {"p1": false, "p2": false}, {"horde": true, "intro": false, "juggle": true, "power": true, "dash": true, "slip": true, "kick": true, "flatOut": 3500.0, "v2": [true, true]})
	var houses: int = 0
	for b in S.buildings:
		houses += 1 if b.alive else 0
	T.houses[1] += houses
	var pad: Array = [{"n": 0, "want": 0, "hold": 0, "stick": Vector2.ZERO, "habit": "rest", "said": "rest", "last": 0}, {"n": 0, "want": 0, "hold": 0, "stick": Vector2.ZERO, "habit": "rest", "said": "rest", "last": 0}]
	var live: Dictionary = {}   # a finished body -> [the tick of its blow, its way, row, low, the striker's x, the set piece, its building's health then]
	var mem: Array = [[], []]
	var wave0: int = S.tick
	for t in range(ticks):
		if S.horde.over != 0:
			break
		var ins: Array = []
		for s in range(2):
			ins.append(_pad(S, s, pad[s], t))
			var P = S.fighters[s]
			P.hp = P.maxhp
			P.ki = maxf(P.ki, 60.0)
		var plan: Array = [DirHorde._tg(S.fighters[0], DirFinish.F_B), DirHorde._tg(S.fighters[1], DirFinish.F_B)]
		SimCore.step(S, [ins[0], ins[1], null, null, null])
		for e in S.out.fx:
			if e.type == "damage" and live.has(S.fighters[int(e.actor)] if int(e.actor) >= 0 and int(e.actor) < S.fighters.size() else null) and int(e.attacker) in [0, 1] and String(e.kind) in ["light", "medium", "heavy"]:
				T.again += 1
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
					live[f] = [S.tick, String(e.text), int(e.stage), String(e.cause) == "low", S.fighters[s].x, b, (S.buildings[b].hp + S.buildings[b].floors * 1000.0) if b >= 0 else 0.0, -1.0]
				"horde_slam":
					var s2: int = int(e.attacker)
					_said(T, pad[s2].said if String(e.source) == "B" else "stick or cap", "spike", mem[s2])
				"horde_wave":
					wave0 = S.tick
				"horde_rest":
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
				if not hit:
					T.missed.append("%d at %d, %s" % [sd, S.tick, "a building" if b2 >= 0 else "a mountain"])
			live.erase(f)
		S.out.fx.clear()
		S.out.feed.clear()
	T.uncounted += live.keys().filter(func(f): return S.tick - int(live[f][0]) > int(DirFinish.cfg().downTicks) + 1).size()
	for b in S.buildings:
		T.houses[0] += 1 if b.alive else 0
	SimCore.dispose(S)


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
		if m[-1] == m[-2] and m[-2] == m[-3]:
			T.three += 1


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
	i.mx = p.stick.x
	i.my = p.stick.y
	return i
