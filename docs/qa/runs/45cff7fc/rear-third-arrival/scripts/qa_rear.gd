extends SceneTree
## Encounter's rear-third count (Game Design rulings-2026-12-13.md section 5; the EP's order of 15 December), on the speed read, with the roaming pad, the near reading and the lunge's reach (Game Design section 4) (EP, 2026-12-14; Game Design rulings-2026-12-14.md section 1), on QA's Pile-On read (EP, 2026-12-11): scripted pads play whole horde runs with the host's own setup and the game's default world; one PILE {json} line a run. A reading, not a gate.
##   godot --headless --path <tree> --script res://qa/godot/pileon_read.gd -- --level=easy|medium|hard --pad=medium|mixed|mash [--two] [--seeds=10] [--base=1001]
## Pads (docs/ep/proposals/horde-trial-design.md section 9, as sim/director/tools/horde_probe.gd and Encounter's cut 2 probe have them):
##   medium: X only, 4 presses a second, 1 in 10 wide, defends half the blows due, goes for a wind-up seen 12 ticks.
##   mixed:  the same, its presses drawn X 60% (light), Y 20% (medium), B 20% (heavy).
##   mash:   X only, 6 a second, never defends, never goes wide.

var args: Dictionary = {}
var q: Dictionary = {}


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
	if a.out or a.hd.phase == 7 or p.kind == "still":
		return i   # still: a player who presses nothing (Camera's "two, together" scene stands its pair side by side)
	if p.kind == "roam" and t % 1200 < 180:
		i.mx = 1.0   # the roaming pad: every 20 s it flies off flat out for 3 s, then plays as the medium pad (X only)
		i.dash = true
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
	# the speed read: the pack circling (phase 2), its reversals and coin turns, and the stand-in's two eye numbers
	r["spdN"] = 0
	r["spdSum"] = 0.0
	var hist: Array = []
	hist.resize(241)
	hist.fill(0)
	r["rev"] = 0
	r["coin"] = 0
	r["coinAll"] = 0
	r["arrOn"] = []
	r["arrOff"] = 0
	r["fellGap"] = []
	r["nearN"] = 0
	r["nearSum"] = 0.0
	var histN: Array = []
	histN.resize(241)
	histN.fill(0)
	r["revN"] = 0
	r["catch"] = []
	r["uncaught"] = 0
	r["catchR"] = []
	r["uncaughtR"] = 0
	r["flightT"] = 0
	r["flightFree"] = 0
	# two seats (the EP, 2026-12-15): per seat, the pack's outcomes on it, its wind-ups, where its bodies sit (bh from the seat they're marked on: <2, 2-4, 4-8, 8-19, 19+; and circling, winding, open, reeling), and wave time with no body in lunge reach
	r["packS"] = [{}, {}]
	r["windS"] = [0, 0]
	r["distS"] = [[0, 0, 0, 0, 0], [0, 0, 0, 0, 0]]
	r["phaseS"] = [[0, 0, 0, 0], [0, 0, 0, 0]]
	r["noReachS"] = [0, 0]
	r["waveT"] = 0
	r["near8S"] = [0, 0]        # (EP, Game Design) wave ticks with the nearest body marked on the seat (arriving to sent excluded: circling, winding, open, reeling) within 8 bh of it
	r["freeNoneS"] = [0, 0]     # ... with a lane free at the seat and no circling body of its own within 8 bh (a wind-up could start, but nobody is in range)
	r["nearNoLaneS"] = [0, 0]   # ... with a body of its own within 8 bh and no lane free (near, but the lanes are shut)
	r["replace"] = []   # ticks from a place's fall to its replacement coming into a 20 bh picture round seat 1 (the EP, 2026-12-15)
	r["early"] = [0, 0]   # the pack's blows that came due on each seat in the first 1.7 minutes (Camera's "two, together" scene)
	r["earlyWind"] = [0, 0]
	var roamEndR: int = -1
	var reachU: float = DirHorde.lungeReach(S)
	var lastSigN: Dictionary = {}
	var roamEnd: int = -1
	var seenU: float = float(SimHorde.data().play.seenBh) * DirBands.BH
	var prevPos: Dictionary = {}   # pack slot -> [x, y, z, phase] last tick
	var lastSig: Dictionary = {}   # pack slot -> its last velocity over 2 bh a second, while circling
	var onAt: Dictionary = {}      # pack slot -> the tick an arrival first came into the picture
	var fallAt: Dictionary = {}    # pack slot -> the tick its body fell (a place, before its replacement)
	var arrWait: Dictionary = {}   # pack slot -> an arrival that hasn't wound up yet
	var lastFall: int = -1         # the last fall not yet followed by something for the eye
	var BHs: float = DirBands.BH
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
	var cap: int = int(args.get("ticks", str(DirHorde.capTicks() + 600)))
	q = {"pre": {}, "wind": {}, "run": {}, "heldMax": 0, "held2s": 0, "warnedNotRear": 0, "rearNotWarned": 0, "off": [], "leadMin": 1000000, "leadShort": 0, "warnedLanded": 0, "rearAtLandUnwarned": {}, "rearAtLand": {}, "blows": 0, "lastWarn": [-1000000, -1000000], "lastLand": [-1000000, -1000000], "warnGapMin": [1000000, 1000000], "landGapMin": [1000000, 1000000], "gapTicks": DirHorde.rearGap() if DirHorde.rearOn() else 0}
	for t in range(cap):
		var ins: Array = [null, null, null, null, null]
		for p in pads:
			ins[p.seat] = _intent(S, p, t)
		var pre: Array = []
		for s in range(n):
			var a = S.fighters[s]
			pre.append([a.x, a.rush != null, a.hd.at, a.hd.w])
		_heldScan(S, r, n)
		_qaPre(S, n)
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
							arrWait[actor] = true
							onAt.erase(actor)
						"horde_wind":
							_qaWind(S, actor, String(e.source) == "behind", n)
							r.windups += 1
							_hq(r)
							r.hq.warned[S.fighters[actor].get_instance_id()] = String(e.source) == "behind"   # (the body object: a carried one keeps its own across slots)
							if int(S.horde.mark[actor]) >= 0 and int(S.horde.mark[actor]) < n:
								_swing(S, r, int(S.horde.mark[actor]), actor, String(e.source) == "behind")
							if int(S.horde.mark[actor]) >= 0 and int(S.horde.mark[actor]) < 2:
								r.windS[int(S.horde.mark[actor])] += 1
								if t < 6120:
									r.earlyWind[int(S.horde.mark[actor])] += 1
							if arrWait.has(actor):
								if onAt.has(actor):
									r.arrOn.append(snappedf(float(S.tick - int(onAt[actor])) / 60.0, 0.01))
								else:
									r.arrOff += 1
								arrWait.erase(actor)
							if S.horde.mark[actor] == 0 and lastFall >= 0:
								r.fellGap.append(snappedf(float(S.tick - lastFall) / 60.0, 0.01))
								lastFall = -1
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
							if actor < SimHorde.placeEnd():
								fallAt[actor] = S.tick
							r.falls[key] = int(r.falls.get(key, 0)) + 1
							var h: Array = hits.get(actor, [0, false])
							var fk: String = who + (" heavy" if h[1] else " no-heavy " + str(mini(int(h[0]), 9)))
							r.feller[fk] = int(r.feller.get(fk, 0)) + 1
							r.maxAge = maxi(int(r.maxAge), S.tick - int(born.get(actor, S.tick)))
							if how == "launched":
								launched[actor] = [S.tick, false]
							lastFall = S.tick
						"horde_pack":
							_qaLand(S, actor, String(e.source), String(e.text), n)
							var tx: String = String(e.text)
							r.pack[tx] = int(r.pack.get(tx, 0)) + 1
							var ps: int = actor if actor < SimHorde.seats else (0 if String(e.source) == "p1" else 1)
							_hq(r)
							if ps >= 0 and ps < n and tx == "miss" and "reason" in e and String(e.reason) == "rear":
								r.hq.arrMiss[ps] += 1   # judged on arrival: an unwarned blow from the rear third, thrown and missed
							if ps >= 0 and ps < n and (tx == "hit" or tx == "guarded" or tx == "blocked"):
								var bb = null
								for kk in range(SimHorde.seats, S.fighters.size()):
									if String(S.fighters[kk].keys) == String(e.source):
										bb = S.fighters[kk]
								if bb != null and DirHorde.inRear(bb, S.fighters[ps]):
									r.hq.rearTouch[ps] += 1   # it touched from the seat's rear third, where it is and the way the seat faces as it lands
									if not bool(r.hq.warned.get(bb.get_instance_id(), false)):
										r.hq.rowBad[ps] += 1   # ... with no warning
							if lastLand.has(ps) and S.tick - int(lastLand[ps]) < int(SimHorde.data().play.spacingTicks):
								r.spacingBad += 1
							lastLand[ps] = S.tick
							if ps >= 0 and ps < 2:
								r.packS[ps][tx] = int(r.packS[ps].get(tx, 0)) + 1
								if t < 6120:
									r.early[ps] += 1
							if tx == "hit":
								hitAt[actor] = S.tick
								if lastFall >= 0 and actor == 0:
									r.fellGap.append(snappedf(float(S.tick - lastFall) / 60.0, 0.01))
									lastFall = -1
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
				"coin_plant":
					var ca: int = int(e.actor)
					if ca >= SimHorde.seats:
						r.coinAll += 1
						if S.fighters[ca].hd.phase == 2:
							r.coin += 1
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
		var P0 = S.fighters[0]
		for k in range(SimHorde.seats, S.fighters.size()):
			var f = S.fighters[k]
			var ph: int = -1 if f.out else int(f.hd.phase)
			var pp = prevPos.get(k, null)
			if pp != null and ph == 2 and int(pp[3]) == 2:
				var vx: float = SimWrap.sdx(float(pp[0]), f.x) / SimConst.DT / BHs
				var vy: float = (f.y - float(pp[1])) / SimConst.DT / BHs
				var vz: float = (f.z - float(pp[2])) / SimConst.DT / BHs
				var sp: float = sqrt(vx * vx + vy * vy + vz * vz)
				r.spdN += 1
				r.spdSum += sp
				hist[mini(int(sp / 0.5), 240)] += 1
				if DirBands.dist(f, P0) <= seenU:
					r.nearN += 1
					r.nearSum += sp
					histN[mini(int(sp / 0.5), 240)] += 1
					if sp > 2.0:
						if lastSigN.has(k):
							var ln: Array = lastSigN[k]
							if vx * float(ln[0]) + vy * float(ln[1]) + vz * float(ln[2]) < 0.0:
								r.revN += 1
						lastSigN[k] = [vx, vy, vz]
				else:
					lastSigN.erase(k)
				if sp > 2.0:
					if lastSig.has(k):
						var ls: Array = lastSig[k]
						if vx * float(ls[0]) + vy * float(ls[1]) + vz * float(ls[2]) < 0.0:
							r.rev += 1
					lastSig[k] = [vx, vy, vz]
			elif ph != 2:
				lastSig.erase(k)
			prevPos[k] = [f.x, f.y, f.z, ph]
			if arrWait.has(k) and not onAt.has(k) and not f.out and absf(SimWrap.sdx(P0.x, f.x)) <= 10.0 * BHs and absf(f.y - P0.y) <= 5.6 * BHs:
				if fallAt.has(k):
					r.replace.append(S.tick - int(fallAt[k]))
					fallAt.erase(k)
				onAt[k] = S.tick   # into the picture (about 20 bh across, about 11 tall, centred on the player: worked out, not Camera's)
				if lastFall >= 0:
					r.fellGap.append(snappedf(float(S.tick - lastFall) / 60.0, 0.01))
					lastFall = -1
		if kind == "roam":
			var inReach: int = 0
			for k in range(SimHorde.seats, S.fighters.size()):
				var f = S.fighters[k]
				if not f.out and f.hd.phase >= 2 and f.hd.phase <= 5 and DirBands.dist(f, P0) <= reachU:
					inReach += 1
			if t % 1200 < 180 and S.horde.rest == 0 and S.horde.wave > 0:
				r.flightT += 1
				r.flightFree += 1 if inReach == 0 else 0   # flying off: no body within the lunge's reach
			if t % 1200 == 180:
				if roamEnd >= 0:
					r.uncaught += 1
				roamEnd = t
				if roamEndR >= 0:
					r.uncaughtR += 1
				roamEndR = t
			if roamEndR >= 0 and inReach >= 2:
				r.catchR.append(snappedf(float(t - roamEndR) / 60.0, 0.01))
				roamEndR = -1
			if roamEnd >= 0:
				var nearC: int = 0
				for k in range(SimHorde.seats, S.fighters.size()):
					var f = S.fighters[k]
					if not f.out and f.hd.phase >= 2 and f.hd.phase <= 5 and DirBands.dist(f, P0) <= seenU:
						nearC += 1
				if nearC >= 2:
					r.catch.append(snappedf(float(t - roamEnd) / 60.0, 0.01))
					roamEnd = -1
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
			r.waveT += 1
			for s in range(n):
				var a = S.fighters[s]
				var anyR: bool = false
				var minD: float = INF
				var minC: float = INF
				for k2 in range(SimHorde.seats, S.fighters.size()):
					var g = S.fighters[k2]
					if g.out or g.hd.phase < 2 or g.hd.phase > 5 or S.horde.mark[k2] != s:
						continue
					var dg: float = DirBands.dist(a, g)
					minD = minf(minD, dg)
					if g.hd.phase == 2:
						minC = minf(minC, dg)
				var laneFree: bool = DirHorde._lane(S, a) >= 0
				if minD <= seenU:
					r.near8S[s] += 1
				if laneFree and minC > seenU:
					r.freeNoneS[s] += 1
				if not laneFree and minD <= seenU:
					r.nearNoLaneS[s] += 1
				for k in range(SimHorde.seats, S.fighters.size()):
					var f = S.fighters[k]
					if f.out or f.hd.phase < 2 or f.hd.phase > 5:
						continue
					var dd: float = DirBands.dist(a, f)
					if dd <= reachU:
						anyR = true
					if S.horde.mark[k] != s:
						continue
					var db: float = dd / BHs
					r.distS[s][0 if db < 2.0 else (1 if db < 4.0 else (2 if db < 8.0 else (3 if db < 19.0 else 4)))] += 1
					r.phaseS[s][int(f.hd.phase) - 2] += 1
				if not anyR:
					r.noReachS[s] += 1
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
		_stay(S, r, n)
		_qaHeld(S, r)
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
	r["hist"] = hist
	r["histN"] = histN
	r.nearSum = snappedf(float(r.nearSum), 0.01)
	r.spdSum = snappedf(float(r.spdSum), 0.01)
	_qaDone()
	r["qa"] = q
	_rearSum(r, n)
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
	if not (level in ["easy", "medium", "hard"]) or not (kind in ["medium", "mixed", "mash", "roam", "still"]):
		print("ERROR pileon_read: --level=easy|medium|hard --pad=medium|mixed|mash")
		quit(1)
		return
	var base: int = int(args.get("base", "1001"))
	for k in range(int(args.get("seeds", "10"))):
		var t0: int = Time.get_ticks_msec()
		var rr: Dictionary = _run(base + k, level, kind, args.has("two"))
		rr["wallS"] = (Time.get_ticks_msec() - t0) / 1000
		print("PILE " + JSON.stringify(rr))
	print("PILE_DONE")
	quit(0)


## The rear third (Game Design's rulings-2026-12-13.md section 5): is body f in seat a's rear third, within 60 degrees of directly behind the way
## the seat faces (above and below count as in front), and how far, in body heights?  [past the back at all, in the cone, distance in bh]
func _rear(a, f) -> Array:
	var beh: float = -float(a.face) * SimWrap.sdx(a.x, f.x)
	var dy: float = f.y - a.y
	var hyp: float = sqrt(beh * beh + dy * dy)
	return [beh > 0.0, beh > 0.0 and beh >= 0.5 * hyp, DirBands.dist(a, f) / DirBands.BH]


## A pack wind-up at seat ps by body k, read at its start (the warning's tick): today's "behind", the cone, the cone within 4 bh, and what a
## gap of 5, 8 or 10 s at that seat would leave of the last (one at a time: a swing waits while the last is in flight).
func _swing(S: SimState, r: Dictionary, ps: int, k: int, cue: bool) -> void:
	if not r.has("q"):
		r["q"] = {"all": [0, 0], "cue": [0, 0], "cone": [0, 0], "rear": [0, 0], "left5": [0, 0], "left8": [0, 0], "left10": [0, 0], "last": {}, "ds": [], "above": [0, 0]}
	var q: Dictionary = r.q
	var a = S.fighters[ps]
	var f = S.fighters[k]
	var z: Array = _rear(a, f)
	q.all[ps] += 1
	_hq(r)
	if r.hq.held.has(k):
		r.hq.waited[ps] += 1   # this body was held back by its mark's rear-third gap since its last swing
		r.hq.held.erase(k)
	if cue and DirHorde.rearOn():
		var rw: int = int(SimHorde.data().play.rear.windupTicks)
		var at: int = int(f.hd.at) if int(f.hd.at) != 0 else int(S.fighters[ps].hd.ready) - DirHorde.rearGap() + rw   # (felled on the tick it wound up, its blow spoiled: the blow tick its mark's gap was set from, as T28 reads it)
		if int(f.hd.at) != 0 and int(f.hd.at) - S.tick < rw:
			r.hq.short[ps] += 1
		var lw: Array = r.hq.last[ps]
		if S.tick - int(lw[0]) < DirHorde.rearGap() or at - int(lw[1]) < DirHorde.rearGap():
			r.hq.close[ps] += 1
		r.hq.last[ps] = [S.tick, at]
	q.cue[ps] += 1 if cue else 0
	if cue and not bool(z[1]):
		q.above[ps] += 1   # today's behind, outside the cone: above or below, or past the side
	if bool(z[1]):
		q.cone[ps] += 1
		q.ds.append(snappedf(float(z[2]), 0.1))
	if not bool(z[1]) or float(z[2]) > 4.0:
		return
	q.rear[ps] += 1
	for g in [5, 8, 10]:
		var key: String = "%d %d" % [g, ps]
		if S.tick - int(q.last.get(key, -100000)) >= g * 60:
			q.last[key] = S.tick
			q["left%d" % g][ps] += 1


## How long a body that's in the fight stays in a seat's rear third within 4 bh at a stretch, in ticks; and the share of ticks a seat has one there.
func _stay(S: SimState, r: Dictionary, n: int) -> void:
	if not r.has("st"):
		r["st"] = {"on": {}, "runs": [], "any": [0, 0], "ticks": [0, 0]}
	for s in range(n):
		var a = S.fighters[s]
		if a.out or a.hd.phase == 7:
			continue
		r.st.ticks[s] += 1
		var some: bool = false
		for k in range(SimHorde.seats, S.fighters.size()):
			var f = S.fighters[k]
			var key: int = k * 8 + s
			var inn: bool = not f.out and f.hd.phase >= 2 and f.hd.phase <= 3 and S.horde.mark[k] == s
			var z: Array = _rear(a, f) if inn else [false, false, 99.0]
			if inn and bool(z[1]) and float(z[2]) <= 4.0:
				r.st.on[key] = int(r.st.on.get(key, 0)) + 1
				some = true
			elif r.st.on.has(key):
				r.st.runs.append(r.st.on[key])
				r.st.on.erase(key)
		if some:
			r.st.any[s] += 1


func _q(a: Array, f: float) -> float:
	if a.is_empty():
		return -1.0
	var b: Array = a.duplicate()
	b.sort()
	return float(b[mini(b.size() - 1, int(f * float(b.size())))])


func _hq(r: Dictionary) -> void:
	if not r.has("hq"):
		r["hq"] = {"held": {}, "waited": [0, 0], "heldTicks": [0, 0], "short": [0, 0], "close": [0, 0], "last": [[-100000, -100000], [-100000, -100000]], "warned": {}, "arrMiss": [0, 0], "rearTouch": [0, 0], "rowBad": [0, 0]}


## The rear third's gap (DirHorde.rearHeld, as control reads it: the step counts its tick first): which pack bodies are held back now.
func _heldScan(S: SimState, r: Dictionary, n: int) -> void:
	_hq(r)
	if not DirHorde.rearOn():
		return
	S.tick += 1
	for k in range(SimHorde.seats, S.fighters.size()):
		var b = S.fighters[k]
		if not b.out and b.hd != null and b.hd.phase == 2 and DirHorde.rearHeld(S, b):
			r.hq.held[k] = true
			var m: int = int(S.horde.mark[k])
			if m >= 0 and m < n:
				r.hq.heldTicks[m] += 1
	S.tick -= 1


func _rearSum(r: Dictionary, n: int) -> void:
	_hq(r)
	if not r.has("q"):
		r["q"] = {"all": [0, 0], "cue": [0, 0], "cone": [0, 0], "rear": [0, 0], "left5": [0, 0], "left8": [0, 0], "left10": [0, 0], "last": {}, "ds": [], "above": [0, 0]}
	if not r.has("st"):
		r["st"] = {"on": {}, "runs": [], "any": [0, 0], "ticks": [0, 0]}
	var q: Dictionary = r.q
	var st: Dictionary = r.st
	for key in st.on:
		st.runs.append(st.on[key])
	r["rear"] = {"all": q.all.slice(0, n), "cue": q.cue.slice(0, n), "above": q.above.slice(0, n), "cone": q.cone.slice(0, n), "rear": q.rear.slice(0, n), "left5": q.left5.slice(0, n), "left8": q.left8.slice(0, n), "left10": q.left10.slice(0, n),
		"dsMed": _q(q.ds, 0.5), "ds75": _q(q.ds, 0.75), "ds90": _q(q.ds, 0.9), "stays": st.runs.size(), "stayMed": _q(st.runs, 0.5), "stay75": _q(st.runs, 0.75), "stay90": _q(st.runs, 0.9), "stayMax": _q(st.runs, 1.0),
		"anyShare": [0, 1].slice(0, n).map(func(s): return snappedf(float(st.any[s]) / maxf(1.0, float(st.ticks[s])), 0.001))}
	r.rear["waited"] = r.hq.waited.slice(0, n)
	r.rear["heldTicks"] = r.hq.heldTicks.slice(0, n)
	r.rear["short"] = r.hq.short.slice(0, n)
	r.rear["close"] = r.hq.close.slice(0, n)
	r.rear["arrMiss"] = r.hq.arrMiss.slice(0, n)
	r.rear["rearTouch"] = r.hq.rearTouch.slice(0, n)
	r.rear["rowBad"] = r.hq.rowBad.slice(0, n)
	r.rear["on"] = DirHorde.rearOn()
	r.erase("q")
	r.erase("st")
	r.erase("hq")


## QA: the rule's geometry worked out here (within 60 degrees of directly behind the way the player faces, side view, no further than 4 body heights): [inside, the cosine off dead astern, the distance in body heights]
func _qaIn(a, f) -> Array:
	var beh: float = -float(a.face) * SimWrap.sdx(a.x, f.x)
	var dy: float = f.y - a.y
	var hyp: float = sqrt(beh * beh + dy * dy)
	var c: float = beh / hyp if hyp > 0.0 else 0.0
	var d: float = DirBands.dist(a, f) / DirBands.BH
	return [beh > 0.0 and c >= 0.5 and d <= 4.0, snappedf(c, 0.001), snappedf(d, 0.01)]


func _qaWind(S: SimState, k: int, warned: bool, n: int) -> void:
	var s: int = int(S.horde.mark[k])
	if s < 0 or s >= n:
		return
	var z: Array = _qaIn(S.fighters[s], S.fighters[k])
	var before: Array = q.pre.get(k, z)
	if warned != bool(z[0]) and warned != bool(before[0]):
		q["warnedNotRear" if warned else "rearNotWarned"] += 1
		if q.off.size() < 12:
			q.off.append([S.tick, warned, z[1], z[2]])
	q.wind[k] = [S.tick, warned, s, S.fighters[s].face]
	if warned:
		q.warnGapMin[s] = mini(int(q.warnGapMin[s]), S.tick - int(q.lastWarn[s]))
		q.lastWarn[s] = S.tick


func _qaPre(S: SimState, n: int) -> void:
	var m: Dictionary = {}
	for k in range(SimHorde.seats, S.fighters.size()):
		var t: int = int(S.horde.mark[k])
		if t >= 0 and t < n and not S.fighters[k].out:
			m[k] = _qaIn(S.fighters[t], S.fighters[k])
	q["pre"] = m


## A pack blow resolving (hit, guarded, blocked, miss or dodged): hit, guarded and blocked name the player as the actor and the body as the source.
func _qaLand(S: SimState, actor: int, source: String, outcome: String, n: int) -> void:
	var k: int = actor
	if actor < SimHorde.seats:
		k = -1
		for j in range(SimHorde.seats, S.fighters.size()):
			if String(S.fighters[j].keys) == source:
				k = j
	if k < 0 or not q.wind.has(k):
		q["unmatched"] = int(q.get("unmatched", 0)) + 1
		return
	var w: Array = q.wind[k]
	q.wind.erase(k)
	q.blows += 1
	var s: int = int(w[2])
	if bool(_qaIn(S.fighters[s], S.fighters[k])[0]) and bool(q.pre.get(k, [false])[0]):
		var key: String = ("warned " if bool(w[1]) else "unwarned ") + outcome
		q.rearAtLand[key] = int(q.rearAtLand.get(key, 0)) + 1
	if bool(w[1]):
		q.warnedLanded += 1
		var lead: int = S.tick - int(w[0])
		q.leadMin = mini(int(q.leadMin), lead)
		if lead < 30:
			q.leadShort += 1
		q.landGapMin[s] = mini(int(q.landGapMin[s]), S.tick - int(q.lastLand[s]))
		q.lastLand[s] = S.tick
	elif bool(_qaIn(S.fighters[s], S.fighters[k])[0]) and bool(q.pre.get(k, [false])[0]):
		var how: String = outcome + (", you turned" if S.fighters[s].face != w[3] else ", it came round")
		q.rearAtLandUnwarned[how] = int(q.rearAtLandUnwarned.get(how, 0)) + 1   # wound up outside the rear third, in it as it arrives


## How long one body is held back without a break (the rule's read).
func _qaHeld(S: SimState, r: Dictionary) -> void:
	if not DirHorde.rearOn():
		return
	for k in range(SimHorde.seats, S.fighters.size()):
		if r.hq.held.has(k) and S.fighters[k].hd.phase == 2 and DirHorde.rearHeld(S, S.fighters[k]):
			q.run[k] = int(q.run.get(k, 0)) + 1
		elif q.run.has(k):
			_qaEndRun(int(q.run[k]))
			q.run.erase(k)


func _qaEndRun(t: int) -> void:
	q.heldMax = maxi(int(q.heldMax), t)
	if t > 120:
		q.held2s += 1


func _qaDone() -> void:
	for k in q.run:
		_qaEndRun(int(q.run[k]))
	q.erase("run")
	q.erase("wind")
	q.erase("pre")
