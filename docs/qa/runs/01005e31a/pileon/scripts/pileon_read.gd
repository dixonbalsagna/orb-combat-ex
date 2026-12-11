extends SceneTree
## QA's Pile-On read (EP, 2026-12-11): scripted pads play whole horde runs with the host's own setup and the game's default world; one PILE {json} line a run. A reading, not a gate.
##   godot --headless --path <tree> --script res://qa/godot/pileon_read.gd -- --level=easy|medium|hard --pad=medium|mixed|mash [--two] [--seeds=10] [--base=1001]
## Pads (docs/ep/proposals/horde-trial-design.md section 9, as sim/director/tools/horde_probe.gd and Encounter's cut 2 probe have them):
##   medium: X only, 4 presses a second, 1 in 10 wide, defends half the blows due, goes for a wind-up seen 12 ticks.
##   mixed:  the same, its presses drawn X 60% (light), Y 20% (medium), B 20% (heavy).
##   mash:   X only, 6 a second, never defends, never goes wide.

var args: Dictionary = {}


class Pad:
	var kind: String = "medium"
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
		var M = S.fighters[k]
		if M.out or M.hd.phase == 6:
			continue
		var d: float = DirBands.dist(a, M)
		if d < bd:
			bd = d
			best = M
	return best


func _intent(S: SimState, p: Pad, t: int) -> SimIntent:
	var i := SimIntent.new()
	var a = S.fighters[p.seat]
	if a.out or a.hd.phase == 7:
		return i
	var gap: int = 10 if p.kind == "mash" else 15
	var defend: float = 0.0 if p.kind == "mash" else 0.5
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
			if _r(p.seed, "pad.defend", key) < defend:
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
	if t - p.lastPress >= gap and M != null and (DirBands.dist(a, M) <= reach or target != null):
		p.lastPress = t
		if p.kind != "mash" and _r(p.seed, "pad.wide", t) < 0.1:
			return i
		if target != null:
			i.mx = 1.0 if SimWrap.sdx(a.x, target.x) > 0.0 else -1.0
		var u: float = _r(p.seed, "pad.button", t) if p.kind == "mixed" else 0.0
		if u < 0.6:
			i.light = true
		elif u < 0.8:
			i.heavy = true
		else:
			i.sig = true
	return i


func _run(seed: int, level: String, kind: String, two: bool) -> Dictionary:
	var S := SimCore.createSim()
	var n: int = 2 if two else 1
	var su: Dictionary = WorldDefault.apply({"horde": true, "v2": [true, true], "assists": [[], []], "aiLevel": level}, seed, true)
	SimCore.newMatch(S, seed, {"p1": false, "p2": not two}, su)
	var pads: Array = []
	for s in range(n):
		var p := Pad.new()
		p.kind = kind
		p.seat = s
		p.seed = seed * 31 + s
		pads.append(p)
	var r := {"seed": seed, "level": level, "pad": kind, "two": two, "levelRead": DirHorde.level(), "targetOn": DirHorde.targetOn(), "lanes": DirHorde.perPlayer(), "gap": DirHorde.gapTicks(S),
		"waveTicks": [], "twoIn": [], "noneIn": [], "noReach": [], "falls": {}, "feller": {}, "f12": -1, "windups": 0, "pack": {}, "blowCue": {}, "heavy": 0, "heavySpoiled": 0,
		"bHits": 0, "launchedHit": 0, "plans": {}, "swingTicks": 0, "swings": {}, "spacingBad": 0, "overLanes": 0, "against": 0, "noAnswer": 0, "maxAge": 0, "maxY": 0.0, "ups": 0, "lone": 0, "downAt": []}
	var hp0: Array = []
	for s in range(n):
		hp0.append(S.fighters[s].hp)
	var hits: Dictionary = {}      # pack slot -> [blows landed, a heavy among them] since it arrived
	var born: Dictionary = {}      # pack slot -> the tick it arrived
	var launched: Dictionary = {}  # pack slot -> [the fall's tick, hit a building yet]
	var lastLand: Dictionary = {}
	var hitAt: Dictionary = {}
	var prevMove: Dictionary = {}
	var curWave: int = 0
	var waveT: int = 0
	var wTwo: int = 0
	var wNone: int = 0
	var nr: Array = [0, 0]
	var wasSwing: bool = false
	var cap: int = DirHorde.capTicks() + 600
	for t in range(cap):
		var ins: Array = [null, null, null, null, null]
		for p in pads:
			ins[p.seat] = _intent(S, p, t)
		var pre: Array = []
		for s in range(n):
			var a = S.fighters[s]
			pre.append([a.x, a.rush != null, a.hd.at, a.hd.w])
		SimCore.step(S, ins)
		var answered: Dictionary = {}
		var landedHeavy: Dictionary = {}
		for e in S.out.fx:
			if String(e.type) == "damage":
				var v: int = int(e.victim)
				var at: int = int(e.attacker)
				if v >= SimHorde.seats and at >= 0 and at < SimHorde.seats and bool(e.number):
					var h: Array = hits.get(v, [0, false])
					h[0] += 1
					if String(e.kind) == "heavy":
						h[1] = true
						landedHeavy[at] = true
					hits[v] = h
		for e in S.out.fx:
			match String(e.type):
				"cue":
					var ck: String = String(e.kind)
					var actor: int = int(e.actor)
					match ck:
						"horde_arrive":
							hits[actor] = [0, false]
							born[actor] = S.tick
						"horde_wind":
							r.windups += 1
						"horde_up":
							r.ups += 1
						"horde_lone":
							r.lone += 1
						"horde_down":
							r.downAt.append([actor, S.horde.wave, snappedf(float(S.horde.t) / 60.0, 0.1)])
						"horde_fall":
							var how: String = String(e.text)
							if how == "sent" and S.fighters[actor].out:
								continue   # a sent or launched body landing, not a fall
							var who: String = String(e.source)
							var key: String = how + " " + who
							r.falls[key] = int(r.falls.get(key, 0)) + 1
							var h: Array = hits.get(actor, [0, false])
							var fk: String = who + (" heavy" if h[1] else " no-heavy " + str(mini(int(h[0]), 9)))
							r.feller[fk] = int(r.feller.get(fk, 0)) + 1
							r.maxAge = maxi(int(r.maxAge), S.tick - int(born.get(actor, S.tick)))
							if how == "launched":
								launched[actor] = [S.tick, false]
						"horde_pack":
							var tx: String = String(e.text)
							r.pack[tx] = int(r.pack.get(tx, 0)) + 1
							var ps: int = actor if actor < SimHorde.seats else (0 if String(e.source) == "p1" else 1)
							if lastLand.has(ps) and S.tick - int(lastLand[ps]) < int(SimHorde.data().play.spacingTicks):
								r.spacingBad += 1
							lastLand[ps] = S.tick
							if tx == "hit":
								hitAt[actor] = S.tick
								if actor < n and int(pre[actor][2]) != 0 and int(pre[actor][3]) == 3 and not landedHeavy.has(actor):
									r.heavySpoiled += 1
						"horde_blow":
							var bt: String = String(e.text)
							r.blowCue[bt] = int(r.blowCue.get(bt, 0)) + 1
							answered[actor] = true
							if bt == "start" and actor < n and int(S.fighters[actor].hd.w) == 3:
								r.heavy += 1
						"press_refused":
							answered[actor] = true
				"building_hit":
					var b: int = int(e.actor)
					if b >= SimHorde.seats:
						r.bHits += 1
						if launched.has(b) and not launched[b][1] and S.tick - int(launched[b][0]) <= 240:
							launched[b][1] = true
							r.launchedHit += 1
				"launch_plan":
					if int(e.target) >= SimHorde.seats:
						r.plans[String(e.chosen)] = int(r.plans.get(String(e.chosen), 0)) + 1
		S.out.fx.clear()
		S.out.feed.clear()
		if S.swing != null and S.swing.active:
			r.swingTicks += 1
			if not wasSwing or int(S.swing.age) == 0:
				r.swings[String(S.swing.cause)] = int(r.swings.get(String(S.swing.cause), 0)) + 1
		wasSwing = S.swing != null and S.swing.active
		for s in range(n):
			var a = S.fighters[s]
			r.maxY = maxf(float(r.maxY), a.y)
			var c: int = 0
			for k in range(SimHorde.seats, S.fighters.size()):
				var f = S.fighters[k]
				if not f.out and S.horde.mark[k] == s and f.hd.phase == 3:
					c += 1
			if c > DirHorde.perPlayer():
				r.overLanes += 1
			var ii: SimIntent = ins[s]
			if a.out or a.hd.phase == 7 or ii == null:
				continue
			var moved: float = SimWrap.sdx(float(pre[s][0]), a.x)
			var was: float = float(prevMove.get(s, 0.0))
			if absf(ii.mx) > 0.5 and moved * ii.mx < -2.0 and moved * ii.mx < was * ii.mx - 1.0 and not pre[s][1] and a.rush == null and a.state == "free":
				r.against += 1
			prevMove[s] = moved
			if (ii.light or ii.heavy or ii.sig) and hitAt.has(s) and S.tick - int(hitAt[s]) <= 6 and not answered.has(s):
				r.noAnswer += 1
		if S.horde.wave != curWave:
			if curWave > 0 and waveT > 0:
				_wave(r, waveT, wTwo, wNone, nr, n)
			curWave = S.horde.wave
			waveT = 0
			wTwo = 0
			wNone = 0
			nr = [0, 0]
		if S.horde.rest == 0 and S.horde.wave > 0:
			waveT += 1
			var inn: int = 0
			for k in range(SimHorde.seats, S.fighters.size()):
				var f = S.fighters[k]
				if not f.out and f.hd.phase >= 2 and f.hd.phase <= 5:
					inn += 1
			if inn >= 2:
				wTwo += 1
			if inn == 0:
				wNone += 1
			for s in range(n):
				var a = S.fighters[s]
				if a.out or a.hd.phase == 7:
					continue
				var any: bool = false
				for k in range(SimHorde.seats, S.fighters.size()):
					var f = S.fighters[k]
					if not f.out and f.hd.phase >= 2 and f.hd.phase <= 5 and DirBands.dist(a, f) <= DirHorde.lungeReach(S):
						any = true
				if not any:
					nr[s] += 1
		if S.horde.wave == 1 and S.horde.felled >= 12 and int(r.f12) < 0:
			r.f12 = S.horde.t
		if SimCore.ended(S):
			break
	if waveT > 0:
		_wave(r, waveT, wTwo, wNone, nr, n)
	r.over = S.horde.over
	r.wave = S.horde.wave
	r.felled = S.horde.felled
	r.runT = S.horde.t
	r.lost = []
	r.downs = []
	for s in range(n):
		var a = S.fighters[s]
		r.lost.append(snappedf(1.0 - a.hp / float(hp0[s]), 0.001))
		r.downs.append(a.hd.downs)
	r.maxY = snappedf(float(r.maxY), 1.0)
	SimCore.dispose(S)
	return r


func _wave(r: Dictionary, waveT: int, wTwo: int, wNone: int, nr: Array, n: int) -> void:
	r.waveTicks.append(waveT)
	r.twoIn.append(snappedf(float(wTwo) / float(waveT), 0.001))
	r.noneIn.append(snappedf(float(wNone) / float(waveT), 0.001))
	var w: float = 0.0
	for s in range(n):
		w = maxf(w, float(nr[s]) / float(waveT))
	r.noReach.append(snappedf(w, 0.001))


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var level: String = String(args.get("level", "medium"))
	var kind: String = String(args.get("pad", "medium"))
	if not (level in ["easy", "medium", "hard"]) or not (kind in ["medium", "mixed", "mash"]):
		print("ERROR pileon_read: --level=easy|medium|hard --pad=medium|mixed|mash")
		quit(1)
		return
	var base: int = int(args.get("base", "1001"))
	for k in range(int(args.get("seeds", "10"))):
		print("PILE " + JSON.stringify(_run(base + k, level, kind, args.has("two"))))
	print("PILE_DONE")
	quit(0)
