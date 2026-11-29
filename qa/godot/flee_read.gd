extends RefCounted
## The flee rules' reading (Simulation, for the stand-in's B1 and M2, docs/ep/reviews/flee-check.md): orbs_player.gd --fleeread feeds it each tick;
## it reads, never writes. Per side (0 the scripted player, 1 the computer), per match: health lost, the KO's tick, shots and bolts that landed on him
## (and in a turned back), the presses that reached him (attacks on him; the pursuits caught and slipped), and, with the rules on, the lowest wind
## and the ticks winded, turned back and opening the gap; his health at each minute and when it first reached 0. One line a match: "FLEE {json}".

var _m: Dictionary = {}
var _last: int = -1


func start(S: SimState) -> void:
	_last = S.tick
	_m = {"fleeOn": S.fleeOn, "ballistic": SimShots.ballistic(), "sides": []}
	for f in S.fighters.slice(0, 2):
		_m.sides.append({"name": str(f.name), "hp0": f.hp, "maxhp": f.maxhp, "hpEnd": f.hp, "ko": -1, "live": 0,
			"shotsHit": 0, "boltsHit": 0, "boltsHitBack": 0, "shotsDodged": 0, "attacks": 0, "slips": 0, "caught": 0, "slipsBack": 0, "caughtBack": 0,
			"minWind": 100.0, "winded": 0, "back": 0, "open": 0, "zero": -1.0, "hpAt": [], "brinkAt": -1.0, "coreMax": 0})


func feed(S: SimState) -> void:
	if S.tick == _last:
		return   # a frozen tick: nothing stepped
	_last = S.tick
	for e in S.out.fx:
		if e.type == "shot_hit":
			var v: int = int(e.victim)
			if v < 0 or v > 1:
				continue
			var sd: Dictionary = _m.sides[v]
			if String(e.outcome) == "hit":
				sd.shotsHit += 1
				if String(e.kind) == "bolt":
					sd.boltsHit += 1
					var fl = S.fighters[v].fle
					if fl != null and fl.back:
						sd.boltsHitBack += 1
			elif String(e.outcome) == "dodge":
				sd.shotsDodged += 1
		elif e.type == "attack":
			var tg: int = int(e.target)
			if tg < 0 or tg > 1:
				continue
			var sd2: Dictionary = _m.sides[tg]
			sd2.attacks += 1
			var tpl: String = String(e.template)
			if tpl.contains("PURSUIT"):
				var fb = S.fighters[tg].fle
				var turned: bool = fb != null and fb.back
				if tpl.contains("SLIPS"):
					sd2.slips += 1
					if turned:
						sd2.slipsBack += 1
				elif tpl.contains("CAUGHT"):
					sd2.caught += 1
					if turned:
						sd2.caughtBack += 1
	for i in range(2):
		var f = S.fighters[i]
		var sd3: Dictionary = _m.sides[i]
		sd3.live += 1
		sd3.hpEnd = f.hp
		if sd3.zero < 0.0 and f.hp <= 0.0:
			sd3.zero = S.T   # match seconds when his health first reached 0 (the KO comes later, through the brink and the finisher)
		while float(sd3.hpAt.size()) * 60.0 <= S.T:
			sd3.hpAt.append(f.hp)   # his health at each minute of match time, from 0
		if sd3.brinkAt < 0.0 and f.brink:
			sd3.brinkAt = S.T   # match seconds when he first reached the brink
		sd3.coreMax = maxi(int(sd3.coreMax), int(f.wear[SimWounds.CORE]))
		if sd3.ko < 0 and S.game.ko == f:
			sd3.ko = S.tick
		var fl2 = f.fle
		if fl2 != null:
			sd3.minWind = minf(float(sd3.minWind), fl2.wind)
			if fl2.winded:
				sd3.winded += 1
			if fl2.back:
				sd3.back += 1
			if fl2.opening:
				sd3.open += 1


func end(S: SimState, result: int) -> Dictionary:
	_m["len"] = S.T
	_m["ticks"] = S.tick
	_m["result"] = result
	return _m
