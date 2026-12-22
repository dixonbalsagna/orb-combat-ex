extends SceneTree
## QA 2026-12-21 (EP): the Pile-On event count (Narrative audit) and Game Design two reads (docs/design/pile-on-waves.md): wave length for one player and two, and how far apart the two players are when one of them breaks an enemy.
## A copy of docs/qa/pending/pileon-read/pileon_read4.gd (the scripted pads) with two records added; prints PILEX {json} a run. Run: --script res://qa/godot/pile_reads.gd -- --level=medium --pad=mixed [--two] --seeds=6 --base=1001
## QA's Pile-On house count control (EP, 2026-12-11): the same collector with --lan (the LAN build's setup: power, travel, dash, slip, the ring baked), --control (fell one start-town house on purpose and watch the count) and every structure that falls (kind, wave, distance from the fight, the sender's tier).
## QA's Pile-On read of Orb's newest build (EP, 2026-12-11): the re-read's collector with the heavy pad, empty-field stretches, roof sends and the start town's houses.
## QA's Pile-On re-read (EP, 2026-12-12): the pads follow their kept target; flight (GB-019) and the grunt shrug (GB-020) are read.
## (first version: pileon_read.gd, 2026-12-11, whose pads flew to the nearest body)
## QA's Pile-On read (EP, 2026-12-11): scripted pads play whole horde runs with the host's own setup and the game's default world; one PILE {json} line a run. A reading, not a gate.
##   godot --headless --path <tree> --script res://qa/godot/pileon_read4.gd -- --level=easy|medium|hard --pad=medium|mixed|mixedn|heavy|mash [--two] [--seeds=10] [--base=1001]
## Pads (docs/ep/proposals/horde-trial-design.md section 9, as sim/director/tools/horde_probe.gd and Encounter's cut 2 probe have them):
##   medium: X only, 4 presses a second, 1 in 10 wide, defends half the blows due, goes for a wind-up seen 12 ticks.
##   mixed:  the same, its presses drawn X 60% (light), Y 20% (medium), B 20% (heavy).
##   mash:   X only, 6 a second, never defends, never goes wide.

var args: Dictionary = {}
var _xc: Dictionary = {}     # event name -> count, this run
var _xh: Array = []          # at each wave start: [wave, houses in roof reach of each seated player (WorldBrunt.roofCandidates, the director own test for a roof send)]
var _xj: Dictionary = {}     # body slot -> the juggle open on it: wave, hits (the breaking blow and every later blow a seat lands on it), the seats with a hand in it, hand-overs
var _xd: Array = []          # each juggle once ended: [wave, hits, seats with a hand in it, hand-overs]
var _xp: Array = []          # each horde_down: [wave, seat]
var _xr: Array = []          # wave 1, once a second while it is fought: 1 when any seated player has a house in roof reach, else 0
var _xs: Array = []          # at each horde_break with two players: [wave, distance apart in body heights, breaker slot, cause]


func _xend(slot: int) -> void:
	if _xj.has(slot):
		var j: Dictionary = _xj[slot]
		_xd.append([j.wave, j.hits, j.hands.size(), j.passes])
		_xj.erase(slot)


# A juggle runs from horde_break until the slot breaks again (or the run ends). Blows after the break: horde_juggle (a catch), horde_bounce (a ground hop, not its "land" form), horde_slam.
func _xjug(S: SimState, e, name: String) -> void:
	if name == "cue:horde_down":
		_xp.append([int(S.horde.wave), int(e.actor)])
		return
	var slot: int = int(e.actor)
	if name == "cue:horde_break":
		_xend(slot)
		_xj[slot] = {"wave": int(S.horde.wave), "hits": 1, "hands": {int(e.attacker): true}, "last": int(e.attacker), "passes": 0}
	elif _xj.has(slot) and (name == "cue:horde_juggle" or name == "cue:horde_slam" or (name == "cue:horde_bounce" and str(e.text) != "land")):
		var j: Dictionary = _xj[slot]
		var by: int = int(e.attacker)
		j.hits += 1
		j.hands[by] = true
		if by != int(j.last):
			j.passes += 1
			j.last = by


func _x(S: SimState, two: bool) -> void:
	if S.horde.wave == 1 and S.horde.rest == 0 and S.tick % 60 == 0:
		var any: int = 0
		for s in range(2 if two else 1):
			if WorldBrunt.roofCandidates(S, S.fighters[s]).size() > 0:
				any = 1
		_xr.append(any)
	for e in S.out.fx:
		var ty: String = str(e.type)
		var name: String = ("cue:" + str(e.kind)) if ty == "cue" else ty
		_xc[name] = int(_xc.get(name, 0)) + 1
		_xjug(S, e, name)
		if two and name == "cue:horde_break":
			var a = S.fighters[0]
			var b = S.fighters[1]
			var d: float = Vector2(SimWrap.sdx(a.x, b.x), b.y - a.y).length() / 75.0
			_xs.append([int(S.horde.wave), snappedf(d, 0.1), int(e.attacker), str(e.cause), bool(a.out or b.out)])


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
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		var M = S.fighters[k]
		if M.out or M.hd.phase == 6:
			continue
		var d: float = DirBands.dist(a, M)
		if d < bd:
			bd = d
			best = M
	return best


## Where the pad flies: its kept target, as a person does (the nearest body when it has none, or with --nearest, the first read's pad).
func _aim(S: SimState, p: Pad):
	var a = S.fighters[p.seat]
	if not args.has("nearest") and p.kind != "mixedn" and DirHorde.targetOn() and DirHorde.hasTarget(a):
		var k: int = int(S.horde.mark[p.seat])
		if k >= SimHorde.seats and k < SimHorde.placeEnd():
			var T = S.fighters[k]
			if not T.out and T.hd.phase != 6:
				return T
	return _near(S, p.seat)


func _intent(S: SimState, p: Pad, t: int) -> SimIntent:
	var i := SimIntent.new()
	var a = S.fighters[p.seat]
	if a.out or a.hd.phase == 7:
		return i
	var gap: int = 10 if p.kind == "mash" else 15
	var defend: float = 0.0 if p.kind == "mash" else 0.5
	var M = _aim(S, p)
	var reach: float = DirHorde.lungeReach(S)
	if M != null:
		var d: float = DirBands.dist(a, M)
		var dx: float = SimWrap.sdx(a.x, M.x)
		if d > reach * 0.7:
			i.mx = 1.0 if dx > 0.0 else -1.0
			i.my = clampf((M.y - a.y) / 400.0, -1.0, 1.0)
			i.dash = absf(dx) > 1500.0
	var target = null
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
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
		var u: float = _r(p.seed, "pad.button", t) if p.kind == "mixed" or p.kind == "mixedn" or p.kind == "heavy" else 0.0
		if p.kind == "heavy":
			# the heavy pad: light 20%, medium 20%, heavy 60%
			if u < 0.2:
				i.light = true
			elif u < 0.4:
				i.heavy = true
			else:
				i.sig = true
			return i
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
	if args.has("lan"):
		su = NetLan.SETUP.duplicate(true)
		su["horde"] = true
		su["aiLevel"] = level
	SimCore.newMatch(S, seed, {"p1": false, "p2": not two}, su)
	if args.has("lan") and SimField._F != null:
		WorldField.bakeStep(SimField._F, 1 << 40)   # the host's load bakes the ring; a bare newMatch does not
	var pads: Array = []
	for s in range(n):
		var p := Pad.new()
		p.kind = kind
		p.seat = s
		p.seed = seed * 31 + s
		pads.append(p)
	var r := {"seed": seed, "level": level, "pad": kind, "two": two, "levelRead": DirHorde.level(), "targetOn": DirHorde.targetOn(), "lanes": DirHorde.perPlayer(), "gap": DirHorde.gapTicks(S),
		"waveTicks": [], "twoIn": [], "noneIn": [], "noReach": [], "falls": {}, "feller": {}, "f12": -1, "windups": 0, "pack": {}, "blowCue": {}, "heavy": 0, "heavySpoiled": 0,
		"bHits": 0, "launchedHit": 0, "plans": {}, "swingTicks": 0, "swings": {}, "spacingBad": 0, "overLanes": 0, "against": 0, "noAnswer": 0, "maxAge": 0, "maxY": 0.0, "ups": 0, "lone": 0, "downAt": [],
		"flights": 0, "carried": 0, "maxFly": 0, "heldPlace": 0, "heldFree": 0, "heldBusy": 0, "heldSame": 0, "heldUnknown": 0, "lightOnGrunt": 0, "lightSpoil": 0, "shrug": 0, "fewer": 0,
		"emptyN": 0, "emptyTicks": 0, "emptyMax": 0, "emptyLong": [], "emptyAfterHeavy": 0, "thinN": 0, "thinTicks": 0, "thinMax": 0, "activeTicks": 0,
		"heavyFalls": 0, "heavyTown": 0, "heavyCap": 0, "roofSends": 0, "roofOffered": 0, "roofSendsTown": 0, "roofSendsCap": 0, "roofHits": 0, "halfFodder": 0, "town": {}, "lan": args.has("lan"), "powerOn": S.powerOn, "nBuild": S.buildings.size(), "lostEnd": 0.0, "structFalls": [], "reach": {}, "reachIdx": [], "tierMax": 1, "tierHeavy": {}, "control": {}}
	var nfl: int = S.fighters.size() - SimHorde.placeEnd()
	var perSeat: int = nfl / SimHorde.seats
	r.flights = nfl
	var lastHitter: Dictionary = {}
	var roofTick: Dictionary = {}   # tick -> a ROOF SMASH plan was chosen for a pack body that tick
	var emptyRun: int = 0
	var thinRun: int = 0
	var emptyFrom: int = -1
	var lastHeavyFall: int = -100000
	var townPlace: int = -1
	var townAll: Array = []
	var a0 = S.fighters[0]
	var bd0: float = INF
	for bi0 in range(S.buildings.size()):
		var b0 = S.buildings[bi0]
		var d0: float = absf(SimWrap.sdx(a0.x, b0.x))
		if b0.alive and d0 < bd0:
			bd0 = d0
			townPlace = int(b0.place)
	for bi1 in range(S.buildings.size()):
		if int(S.buildings[bi1].place) == townPlace:
			townAll.append(bi1)
	r.town = {"place": townPlace, "n0": townAll.size(), "alive0": townAll.filter(func(i): return S.buildings[i].alive).size(), "atWave": [], "t50": -1.0, "t10": -1.0, "firstFall": -1.0, "end": 0, "startDist": snappedf(bd0 / 75.0, 0.1)}
	var reachSet: Array = WorldBrunt.roofCandidates(S, S.fighters[0])   # the houses in roof reach of the start spot (rulings 2026-12-11 section 1c (4)): what a roof send could hit from where the player arrives
	var near10: Array = []
	for bi3 in range(S.buildings.size()):
		var b3 = S.buildings[bi3]
		if b3.alive and WorldBrunt.isHouse(b3) and absf(SimWrap.sdx(a0.x, b3.x)) <= 750.0:
			near10.append(bi3)
	r.reachIdx = reachSet.duplicate()
	r.reach = {"x0": a0.x, "n0": reachSet.size(), "near10": near10.size(), "atWave": [], "n10atWave": [], "t50": -1.0, "first": -1.0, "end": -1, "n10end": -1, "placesNear": []}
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
	var cap: int = DirHorde.capTicksOf(S) + 600
	var prevAlive: PackedByteArray = PackedByteArray()
	prevAlive.resize(S.buildings.size())
	for bi2 in range(S.buildings.size()):
		prevAlive[bi2] = 1 if S.buildings[bi2].alive else 0
	var lostPrev: Array = [S.world.structuresLost]
	for t in range(cap):
		var ins: Array = [null, null, null, null, null]
		for p in pads:
			ins[p.seat] = _intent(S, p, t)
		var pre: Array = []
		for s in range(n):
			var a = S.fighters[s]
			pre.append([a.x, a.rush != null, a.hd.at, a.hd.w])
		var preG: Dictionary = {}   # a grunt winding up before the step: its slot -> the tick its blow is due
		for k in range(SimHorde.seats, SimHorde.placeEnd()):
			var g0 = S.fighters[k]
			if not g0.out and g0.hd.kind > 1 and g0.hd.phase == 3 and g0.hd.at != 0:
				preG[k] = int(g0.hd.at)
		var tk: int = S.tick
		if args.has("control") and t == 120 and not townAll.is_empty():
			_control(S, r, townAll, prevAlive)
		var preBusy: Array = [0, 0]   # a seat's busy flight slots before the step
		for s in range(n):
			for q in range(perSeat):
				if not S.fighters[SimHorde.placeEnd() + s * perSeat + q].out:
					preBusy[s] += 1
		SimCore.step(S, ins)
		_structs(S, r, pads, townAll, prevAlive, t)
		var kinds: Dictionary = {}   # a body -> the kinds of every blow that damaged it this tick
		for e in S.out.fx:
			if String(e.type) == "cue" and String(e.kind) == "horde_carry":
				var cj: int = int(e.actor)
				var cf: int = int(String(e.text))
				r.carried += 1
				hits[cj] = hits.get(cf, [0, false])
				born[cj] = born.get(cf, S.tick)
				lastHitter[cj] = lastHitter.get(cf, -1)
		var answered: Dictionary = {}
		var landedHeavy: Dictionary = {}
		for e in S.out.fx:
			if String(e.type) == "damage":
				var v: int = int(e.victim)
				var at: int = int(e.attacker)
				if v >= SimHorde.seats:
					if not kinds.has(v):
						kinds[v] = []
					kinds[v].append(String(e.kind))
				if v >= SimHorde.seats and at >= 0 and at < SimHorde.seats and bool(e.number):
					lastHitter[v] = at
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
						"horde_shrug":
							r.shrug += 1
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
							if who != "fodder" and not (h[1]) and int(h[0]) < (3 if who == "bruiser" else 2):
								r.fewer += 1   # a grunt felled by fewer presses than its row (bruiser 3, speedster 2, a heavy 1)
							if nfl > 0 and (how == "sent" or how == "launched") and actor < SimHorde.placeEnd() and not S.fighters[actor].out:
								r.heldPlace += 1   # felled and still in its place: the carry was refused
								var sf: int = int(lastHitter.get(actor, -1))
								if sf < 0 or sf >= SimHorde.seats:
									r.heldUnknown += 1
								else:
									var busy: int = 0
									for q in range(perSeat):
										if not S.fighters[SimHorde.placeEnd() + sf * perSeat + q].out:
											busy += 1
									if busy < perSeat and int(preBusy[sf]) >= perSeat:
										r.heldSame += 1   # both slots were busy before the tick, and one landed during it, after the carry was tried
									elif busy < perSeat:
										r.heldFree += 1   # a flight slot of the felling seat was free: the hard row
										if not r.has("heldInfo"):
											r["heldInfo"] = []
										if r.heldInfo.size() < 6:
											var fo: Array = []
											for q2 in range(nfl):
												fo.append(1 if S.fighters[SimHorde.placeEnd() + q2].out else 0)
											r.heldInfo.append([S.tick, S.horde.wave, how, sf, actor, who, fo])
									else:
										r.heldBusy += 1
							if how == "launched":
								r.heavyFalls += 1
								lastHeavyFall = S.tick
								var rs: int = int(lastHitter.get(actor, -1))
								var mb = S.fighters[actor]
								var inReach: int = 0
								var inCap: int = 0
								for bi in range(S.buildings.size()):
									var bb = S.buildings[bi]
									if not bb.alive or bb.floors >= 5:
										continue
									if absf(SimWrap.sdx(mb.x, bb.x)) > 2250.0:
										continue
									var roofY: float = WorldTerrain.groundY(S, bb.x) + WorldStructures.curH(bb)
									if roofY > mb.y - 75.0:
										continue
									inReach += 1
									if rs >= 0 and rs < SimHorde.seats:
										var sa = S.fighters[rs]
										if absf(SimWrap.sdx(sa.x, bb.x)) <= 750.0 and sa.y - roofY <= 750.0 and sa.y - roofY >= 0.0:
											inCap += 1
								if inReach > 0:
									r.heavyTown += 1
								if inCap > 0:
									r.heavyCap += 1
								var isRoof: bool = roofTick.has(S.tick)
								if isRoof and inReach > 0:
									r.roofSendsTown += 1
								if isRoof and inCap > 0:
									r.roofSendsCap += 1
								launched[actor] = [S.tick, false, isRoof]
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
							if bt == "half":
								for kq in range(SimHorde.seats, SimHorde.placeEnd()):
									if String(S.fighters[kq].keys) == String(e.source) and S.fighters[kq].hd.kind == 1:
										r.halfFodder += 1
						"press_refused":
							answered[actor] = true
				"building_hit":
					var b: int = int(e.actor)
					if b >= SimHorde.seats:
						r.bHits += 1
						if launched.has(b) and not launched[b][1] and S.tick - int(launched[b][0]) <= 240:
							launched[b][1] = true
							r.launchedHit += 1
							if launched[b][2]:
								r.roofHits += 1
				"launch_plan":
					if int(e.target) >= SimHorde.seats:
						r.plans[String(e.chosen)] = int(r.plans.get(String(e.chosen), 0)) + 1
						if String(e.text).contains("ROOF SMASH"):
							r.roofOffered += 1
						if String(e.chosen) == "ROOF SMASH":
							roofTick[S.tick] = true
							r.roofSends += 1
		for k in preG.keys():   # a light on a winding grunt must not spoil its wind-up (GB-020's hard row): it is still winding, or its blow is within 3 ticks
			var ks: Array = kinds.get(k, [])
			if ks.is_empty() or ks.any(func(x): return x != "light"):
				continue
			r.lightOnGrunt += 1
			var gk = S.fighters[k]
			if int(preG[k]) - tk >= 3 and not gk.out and gk.hd.phase != 6 and (gk.hd.at == 0 or gk.hd.phase != 3):
				r.lightSpoil += 1
		var fly: int = 0
		for s in range(n):
			var b2: int = 0
			for q in range(perSeat):
				if not S.fighters[SimHorde.placeEnd() + s * perSeat + q].out:
					b2 += 1
			fly = maxi(fly, b2)
		r.maxFly = maxi(int(r.maxFly), fly)
		_x(S, two)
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
			for k in range(SimHorde.seats, SimHorde.placeEnd()):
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
			var inReach: Array = []
			for s in range(n):
				inReach.append(WorldBrunt.roofCandidates(S, S.fighters[s]).size())
			_xh.append([int(curWave), inReach, int(S.horde.t)])
			r.town.atWave.append(townAll.filter(func(i): return S.buildings[i].alive).size())
			r.reach.atWave.append(reachSet.filter(func(i): return S.buildings[i].alive).size())
			r.reach.n10atWave.append(near10.filter(func(i): return S.buildings[i].alive).size())
			waveT = 0
			wTwo = 0
			wNone = 0
			nr = [0, 0]
		if S.horde.rest != 0 or S.horde.wave == 0:
			if emptyRun > 0:
				_stretch(r, "empty", emptyRun, emptyFrom - lastHeavyFall <= 180)
				emptyRun = 0
			if thinRun > 0:
				_stretch(r, "thin", thinRun, false)
				thinRun = 0
		if t % 30 == 0:
			var alive: int = townAll.filter(func(i): return S.buildings[i].alive).size()
			var sec: float = snappedf(float(S.horde.t) / 60.0, 0.1)
			if alive < int(r.town.alive0) and float(r.town.firstFall) < 0.0:
				r.town.firstFall = sec
			if alive * 2 <= int(r.town.alive0) and float(r.town.t50) < 0.0:
				r.town.t50 = sec
			if alive * 10 <= int(r.town.alive0) and float(r.town.t10) < 0.0:
				r.town.t10 = sec
			r.town.end = alive
			var ra: int = reachSet.filter(func(i): return S.buildings[i].alive).size()
			if ra < int(r.reach.n0) and float(r.reach.first) < 0.0:
				r.reach.first = sec
			if ra * 2 <= int(r.reach.n0) and float(r.reach.t50) < 0.0:
				r.reach.t50 = sec
		if S.horde.rest == 0 and S.horde.wave > 0:
			waveT += 1
			var inn: int = 0
			for k in range(SimHorde.seats, SimHorde.placeEnd()):
				var f = S.fighters[k]
				if not f.out and f.hd.phase >= 2 and f.hd.phase <= 5:
					inn += 1
			if inn >= 2:
				wTwo += 1
			if inn == 0:
				wNone += 1
			r.activeTicks += 1
			if inn == 0:
				if emptyRun == 0:
					emptyFrom = S.tick
				emptyRun += 1
			elif emptyRun > 0:
				_stretch(r, "empty", emptyRun, emptyFrom - lastHeavyFall <= 180)
				emptyRun = 0
			if inn < 2:
				thinRun += 1
			elif thinRun > 0:
				_stretch(r, "thin", thinRun, false)
				thinRun = 0
			for s in range(n):
				var a = S.fighters[s]
				if a.out or a.hd.phase == 7:
					continue
				var any: bool = false
				for k in range(SimHorde.seats, SimHorde.placeEnd()):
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
	if emptyRun > 0:
		_stretch(r, "empty", emptyRun, emptyFrom - lastHeavyFall <= 180)
	if thinRun > 0:
		_stretch(r, "thin", thinRun, false)
	r.town.end = townAll.filter(func(i): return S.buildings[i].alive).size()
	r.lostEnd = S.world.structuresLost
	r.reach.end = reachSet.filter(func(i): return S.buildings[i].alive).size()
	r.reach.n10end = near10.filter(func(i): return S.buildings[i].alive).size()
	r.erase("lp")
	r.erase("reachIdx")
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


## One run of ticks with nobody (empty) or fewer than two (thin) in the fight, 12 ticks or longer: counted, summed, the longest kept, the long ones listed.
## The positive control: fell one start-town house on purpose (tick 120) and read the town's count, the world's structuresLost and the house's own alive flag.
func _control(S: SimState, r: Dictionary, townAll: Array, prevAlive: PackedByteArray) -> void:
	var bi: int = -1
	var bd: float = INF
	for i in townAll:
		var hb = S.buildings[i]
		if hb.alive:
			var d: float = absf(SimWrap.sdx(S.fighters[0].x, hb.x))
			if d < bd:
				bd = d
				bi = i
	if bi < 0:
		return
	var b = S.buildings[bi]
	var c := {"idx": bi, "kind": String(b.kind), "floors": int(b.floors), "maxhp": float(b.maxhp), "distBh": snappedf(bd / 75.0, 0.1),
		"townBefore": townAll.filter(func(i): return S.buildings[i].alive).size(), "lostBefore": S.world.structuresLost}
	WorldStructures.damageBuilding(S, b, float(b.maxhp) * 2.0, S.fighters[0], "implode", b.x, 0.0)
	c["aliveFlagAfter"] = b.alive
	c["townAfter"] = townAll.filter(func(i): return S.buildings[i].alive).size()
	c["lostAfter"] = S.world.structuresLost
	r.control = c


## Every structure that falls: its kind, the wave, how far from seat 0 and from the nearest body of the pack, the sender's tier. Read when the world's structuresLost moves.
func _structs(S: SimState, r: Dictionary, pads: Array, townAll: Array, prevAlive: PackedByteArray, t: int) -> void:
	if t % 30 == 0:
		for p in pads:
			var tv: int = WorldBrunt.sendTier(S, S.fighters[p.seat])
			if tv > int(r.tierMax):
				r.tierMax = tv
	if not r.control.is_empty() and (t == 121 or t == 600):
		r.control["townAt" + str(t)] = townAll.filter(func(i): return S.buildings[i].alive).size()
		r.control["lostAt" + str(t)] = S.world.structuresLost
	var lost: float = S.world.structuresLost
	if lost == float(r.get("lp", 0.0)):
		return
	r["lp"] = lost
	for bi in range(S.buildings.size()):
		var b = S.buildings[bi]
		var was: bool = prevAlive[bi] != 0
		if was and not b.alive:
			prevAlive[bi] = 0
			var dn: float = INF
			for k in range(SimHorde.seats, SimHorde.placeEnd()):
				var M = S.fighters[k]
				if not M.out and M.hd.phase != 6:
					dn = minf(dn, absf(SimWrap.sdx(M.x, b.x)))
			var tr2: int = 1
			for p in pads:
				tr2 = maxi(tr2, WorldBrunt.sendTier(S, S.fighters[p.seat]))
			if r.structFalls.size() < 400:
				r.structFalls.append({"t": snappedf(float(S.horde.t) / 60.0, 0.1), "w": int(S.horde.wave), "kind": String(b.kind), "fl": int(b.floors), "town": int(b.place) == int(r.town.get("place", -2)),
					"dStart": snappedf(absf(SimWrap.sdx(float(r.reach.x0), b.x)) / 75.0, 0.1), "inReach": int(bi) in r.reachIdx, "house": WorldBrunt.isHouse(b), "d0": snappedf(absf(SimWrap.sdx(S.fighters[0].x, b.x)) / 75.0, 0.1), "dBody": snappedf(dn / 75.0, 0.1) if dn < INF else -1.0, "tier": tr2, "ctl": args.has("control") and t == 120})


func _stretch(r: Dictionary, kind: String, ticks: int, afterHeavy: bool) -> void:
	if ticks < 12:
		return
	if kind == "empty":
		r.emptyN += 1
		r.emptyTicks += ticks
		r.emptyMax = maxi(int(r.emptyMax), ticks)
		if afterHeavy:
			r.emptyAfterHeavy += 1
		if ticks >= 30 and r.emptyLong.size() < 80:
			r.emptyLong.append(ticks)
	else:
		r.thinN += 1
		r.thinTicks += ticks
		r.thinMax = maxi(int(r.thinMax), ticks)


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
	if not (level in ["easy", "medium", "hard"]) or not (kind in ["medium", "mixed", "mixedn", "heavy", "mash"]):
		print("ERROR pileon_read: --level=easy|medium|hard --pad=medium|mixed|mash")
		quit(1)
		return
	var base: int = int(args.get("base", "1001"))
	for k in range(int(args.get("seeds", "10"))):
		_xc = {}
		_xs = []
		_xr = []
		_xj = {}
		_xd = []
		_xp = []
		_xh = []
		var r: Dictionary = _run(base + k, level, kind, args.has("two"))
		for slot in _xj.keys():
			_xend(slot)
		print("PILEX " + JSON.stringify({"seed": base + k, "two": args.has("two"), "level": level, "pad": kind, "wave": r.wave, "felled": r.felled, "over": r.over, "t": r.runT, "waveTicks": r.waveTicks, "downs": r.downs, "downAt": r.downAt, "breaks": _xs, "w1reach": _xr, "juggles": _xd, "seatDowns": _xp, "houses": _xh, "counts": _xc}))
	print("PILE_DONE")
	quit(0)
