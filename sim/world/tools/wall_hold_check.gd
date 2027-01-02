extends "res://sim/world/tools/check_base.gd"
# The wall slam without ping-pong (World, sim/world/brunt.gd, data/biomes/brunt.json wallRebound, wallStop, wallDepthHold with lodgeHold body and repeatMarks; docs/world/wall-hold.md): Orb, 2026-11-06,
# "the fighter that collided with a building bounced back into the plane like a ping pong ball". Today a face that holds him freezes the whole fight (the hit-stop and the lodge's seconds), throws him back at a quarter of his
# speed and eases his depth home in a third of a second. Set on, only he is held, he stays at the face for the hold and his depth with him, and the building remembers, so repeats break it. Defaults are today's behaviour.
#   godot --headless --path . --script res://sim/world/tools/wall_hold_check.gd
var fails: int = 0


func ok(cond: bool, what: String) -> void:
	if cond:
		print("  ok   ", what)
	else:
		fails += 1
		print("  FAIL ", what)


func _setv(on: bool) -> void:
	var c: Dictionary = WorldBrunt.cfg()
	c.lodgeHold = "body" if on else "world"
	c.wallRebound = 0.0 if on else 0.25
	c.wallStop = 0.0 if on else 1.0
	c.wallDepthHold = 1 if on else 0


func _tower(S: SimState, k: int = 0, gap: float = 3000.0):   # the k-th tower of 9 to 15 floors in the front row with a clear level approach `gap` long (find_ground.gd)
	if _on < 0:   # the control's stage only: the first such tower, nothing taken out of its run-up
		if k == 0:
			for o in S.buildings:
				if o.floors >= 9 and o.floors <= 15 and int(o.row) == 1:
					return o
		return null
	var F = load("res://sim/world/tools/find_ground.gd")
	var seen: int = 0
	var fits: int = 0
	var miss: String = "no tower of 9 to 15 floors in the front row"
	for b in S.buildings:
		if b.floors >= 9 and b.floors <= 15 and int(b.row) == 1:
			var why: String = F.approachFits(S, b, gap)
			if why != "" and not why.begins_with("another building"):   # (it reads the ground and the sea first: houses alone leave the tower usable, _clearRun)
				miss = why
				continue
			fits += 1
			if seen == k:
				_clearRun(S, b, gap)
				return b
			seen += 1
	if k == 0 and fits == 0:
		print("      no tower with a clear level approach of %.0f units on this planet (the last looked at: %s)" % [gap, miss])
	return null


var _on: int = -1   # the planet the slams are staged on: the pool's first with a tower on level ground (-1: the match's own default)


func _setup() -> Dictionary:
	var d: Dictionary = {"intro": false, "horde": false}
	if _on >= 0:
		d.merge({"planet": _on, "touch": 3, "planetGen": 3})
	return d


var _pool: Array = []   # [hp, planet, k]: the towers to stage on, over today's planets (generation 3, medium), heaviest first
var _used: Dictionary = {}


func _findPlanet() -> void:
	_pool = []
	var F = load("res://sim/world/tools/find_ground.gd")
	for planet in [7, 4, 5, 9, 3, 11]:
		_on = planet
		var S := SimCore.createSim()
		SimCore.newMatch(S, 1, {}, _setup())
		var fit: int = 0
		for b in S.buildings:
			if b.floors >= 9 and b.floors <= 15 and int(b.row) == 1:
				var why: String = F.approachFits(S, b, 3000.0)
				if why == "" or why.begins_with("another building"):
					_pool.append([float(b.hp), planet, fit])
					fit += 1
		SimCore.dispose(S)
		print("      planet %d: %d tower(s) of 9 to 15 floors with level ground for 3,000 before them" % [planet, fit])
	_pool.sort_custom(func(a, b) -> bool: return a[0] > b[0] if a[0] != b[0] else a[1] * 100 + a[2] < b[1] * 100 + b[2])
	_on = int(_pool[0][1]) if not _pool.is_empty() else 7
	ok(not _pool.is_empty(), "saw towers to stage on: %d over today's planets" % _pool.size())
	_on = -1


## The check's own world only: the other front-row houses in the run-up are taken out, so the slam meets the tower first. On these planets' towns one nearly always
## stands before it (_withHouses prints what that does).
func _clearRun(S: SimState, tw, gap: float) -> void:
	for o in S.buildings:
		if o != tw and o.alive and o.row == tw.row:
			var back: float = SimWrap.sdx(float(o.x), float(tw.x))
			if back > 0.0 and back < gap + 0.5 * float(o.w):
				o.alive = false


## Not judged, only printed: one place a planet with the houses standing, at the shipped launch travel. What the body does on the way to the tower.
func _withHouses() -> void:
	WorldPlan.overlapAllowed = false
	WorldPin.launchTravelShipped()
	WorldPin.shipped(true)
	print("--- with the houses standing (not judged): a tier 2 slam from 2250 before a tower")
	var F = load("res://sim/world/tools/find_ground.gd")
	for planet in [7, 4, 5, 9]:
		var S := SimCore.createSim()
		SimCore.newMatch(S, 1, {}, {"intro": false, "horde": false, "planet": planet, "touch": 3, "planetGen": 3})
		var A = S.fighters[1]
		var D = S.fighters[0]
		A.tier = 2.0
		D.hp = 1.0e9
		A.hp = 1.0e9
		var tw = null
		var plan = null
		for b in S.buildings:
			if not (b.alive and b.floors >= 9 and b.floors <= 15 and int(b.row) == 1):
				continue
			var why: String = F.approachFits(S, b, 2250.0)
			if why != "" and not why.begins_with("another building"):
				continue
			D.x = SimWrap.wrap(b.x - 2250.0)
			D.y = WorldTerrain.groundY(S, D.x) + 100.0
			plan = WorldBrunt.aim(S, A, D, b, 2000.0, 1.0 + A.ld.launch, false)
			if plan != null:
				tw = b
				break
		if tw == null:
			print("      planet %d: no tower with level ground before it takes an aimed send" % planet)
			SimCore.dispose(S)
			continue
		var way: Array = []
		var was: Array = []
		for o in S.buildings:
			if o != tw and o.alive and o.row == tw.row:
				var back: float = SimWrap.sdx(float(o.x), float(tw.x))
				if back > 0.0 and back < 2250.0 + 0.5 * float(o.w):
					way.append(o)
					was.append(float(o.hp))
		var towerHp: float = float(tw.hp)
		var towerWear: float = float(tw.wear)
		DirLaunch.doLaunch(S, A, D, plan, 2000.0)
		var at_: int = -1
		for g in range(900):
			SimCore.step(S, null)
			if at_ < 0 and (float(tw.hp) < towerHp or float(tw.wear) > towerWear or not tw.alive):
				at_ = g + 1
			if D.state != "launched" and g > 10:
				break
		var through: int = 0
		for i in range(way.size()):
			if not way[i].alive or float(way[i].hp) < float(was[i]):
				through += 1
		print("      planet %d: %d house(s) in the run-up, %d of them struck; the tower %s; he ends %.0f units %s the tower's middle, %s" % [planet, way.size(), through, ("struck after %.2f s" % (float(at_) / 60.0)) if at_ >= 0 else "never struck", absf(SimWrap.sdx(D.x, tw.x)), "short of" if SimWrap.sdx(D.x, tw.x) > 0.0 else "past", D.state])
		SimCore.dispose(S)
	WorldPin.launchTravelOld()


## One slam at a tower, then 150 ticks: [freeze seconds at the hit, peak distance off the face while he is stunned, ticks until his depth is within 20 of the line, hash], or [] when it was not a wall.
func _slam(seed: int, tier: float, gap: float = 3000.0) -> Array:
	var home: int = _on
	var r: Array = []
	for c in _pool.slice(0, 8):   # the first of the eight heaviest towers a slam from there walls
		_on = int(c[1])
		r = _slamAt(seed, tier, gap, int(c[2]))
		if not r.is_empty():
			if not _used.has(c):
				_used[c] = true
				print("      stage: planet %d (medium), tower %d with a clear approach, %.0f hp" % [int(c[1]), int(c[2]), float(c[0])])
			break
	_on = home
	return r


func _slamAt(seed: int, tier: float, gap: float, k: int) -> Array:
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed, {}, _setup())
	S.out.fx.clear()
	var A = S.fighters[1]
	var D = S.fighters[0]
	var tw = _tower(S, k, gap)
	if tw == null:
		if k == 0:
			print("      seed %d tier %.0f: no tower to stage on" % [seed, tier])
		return []
	A.tier = tier
	D.hp = 1.0e9
	A.hp = 1.0e9
	D.x = SimWrap.wrap(tw.x - gap)
	D.y = WorldTerrain.groundY(S, D.x) + 100.0
	var plan = WorldBrunt.aim(S, A, D, tw, 2000.0, 1.0 + A.ld.launch * (tier - 1.0), false)
	if plan == null:
		SimCore.dispose(S)
		return []
	DirLaunch.doLaunch(S, A, D, plan, 2000.0)
	var wall: bool = false
	var hit: bool = false
	var g: int = 0
	while g < 900 and not hit:
		SimCore.step(S, null)
		g += 1
		for e in S.out.fx:
			if e.type == "building_hit":
				hit = true
				if String(e.outcome) == "wall":
					if absf(SimWrap.sdx(float(tw.x), float(e.x))) < 1.0:
						wall = true
					else:   # the distances below are from the stage's tower: a wall on another building is not this case
						print("      seed %d tier %.0f: a wall on another building, %.0f units before the tower" % [seed, tier, SimWrap.sdx(float(e.x), float(tw.x))])
	if not wall:
		print("      seed %d tier %.0f: no wall (a building was %s; the tower at x %.0f, %d floors; he ended at x %.0f; the ground %.0f at the start, the tower's base %.0f)" % [seed, tier, "hit" if hit else "never hit", tw.x, tw.floors, D.x, WorldTerrain.groundY(S, SimWrap.wrap(tw.x - gap)), WorldStructures.baseY(S, tw)])
		SimCore.dispose(S)
		return []
	var freeze: float = float(S.dirS.stop)
	var tHit: int = S.tick
	var faceX: float = tw.x - tw.w * 0.5
	var peak: float = 0.0
	var home: int = -1
	var stunned: bool = true
	for t in range(150):
		SimCore.step(S, null)
		if stunned and D.stunTicks <= 0:
			stunned = false
		if stunned:
			peak = maxf(peak, faceX - D.x)
		if home < 0 and absf(D.z) < 20.0:
			home = S.tick - tHit
	var h: String = str(SimHash.stateHash(S).gameplay)
	SimCore.dispose(S)
	return [freeze, peak, home, h]


func _towerAt(S: SimState, idx: int):
	for b in S.buildings:
		if b.idx == idx:
			_clearRun(S, b, 3000.0)
			return b
	return null


## The model-off repeats row needs a tower that three sends with the memory off leave standing at both tiers: a lighter one falls at tier 2 by its own worn floors, memory or none, and the row then says
## nothing about the memory. The lightest such front-row tower (9 floors or more, a clear approach) on the pool's planets: [planet, idx, floors, hp]; empty when none stands (the row fails).
func _heavyTower() -> Array:
	var F = load("res://sim/world/tools/find_ground.gd")
	var cands: Array = []
	for planet in [7, 4, 5, 9, 3, 11]:
		var S := SimCore.createSim()
		SimCore.newMatch(S, 1, {}, {"intro": false, "horde": false, "planet": planet, "touch": 3, "planetGen": 3})
		for b in S.buildings:
			if b.floors >= 9 and int(b.row) == 1:
				var why: String = F.approachFits(S, b, 3000.0)
				if why == "" or why.begins_with("another building"):
					cands.append([float(b.maxhp), planet, int(b.idx), int(b.floors)])
		SimCore.dispose(S)
	cands.sort_custom(func(a, b): return a[0] < b[0] if a[0] != b[0] else a[1] * 100000 + a[2] < b[1] * 100000 + b[2])
	for c in cands:
		if _repeats(0, c[2], c[1], 1) == 0:
			print("      the repeats tower: planet %d, %d floors, %.0f hp (of %d towers looked at)" % [c[1], c[3], c[0], cands.size()])
			return [c[1], c[2], c[3], c[0]]
	print("      no tower of the %d on the pool's planets stands three sends with the memory off" % cands.size())
	return []


## Three sends at one tower: [how many of the 24 towers fell].
var _broken: int = 0   # the last _repeats's towers that lost a floor or fell (a held hit under the energy model breaks the covered floors; the tower stands until its core goes)


func _repeats(marks: int, idx: int = -1, planet: int = -1, seeds: int = 12) -> int:
	_broken = 0
	WorldBrunt.cfg().repeatMarks = marks
	var down: int = 0
	for sd in range(1, seeds + 1):
		for tier in [1.0, 2.0]:
			var S := SimCore.createSim()
			SimCore.newMatch(S, sd, {}, _setup() if idx < 0 else {"intro": false, "horde": false, "planet": planet, "touch": 3, "planetGen": 3})
			S.out.fx.clear()
			WorldBrunt.cfg().heldMul = 2.0 if S.powerOn else 1.0   # Game Design's held hit (buildings.md section 9): with the model on, twice E over the mass
			var tw = _tower(S) if idx < 0 else _towerAt(S, idx)
			if tw == null:
				continue
			var A = S.fighters[1]
			var D = S.fighters[0]
			var up0: int = 0
			for j in range(tw.floors):
				if WorldBrunt.isStanding(tw, j):
					up0 += 1
			for k in range(3):
				if not tw.alive:
					break
				A.tier = tier
				D.hp = 1.0e9
				A.hp = 1.0e9
				D.state = "free"
				D.stunTicks = 0
				D.x = SimWrap.wrap(tw.x - 3000.0)
				D.y = WorldTerrain.groundY(S, D.x) + 100.0
				D.vx = 0.0
				D.vy = 0.0
				var plan = WorldBrunt.aim(S, A, D, tw, 2000.0, 1.0 + A.ld.launch * (tier - 1.0), false)
				if plan == null:
					break
				DirLaunch.doLaunch(S, A, D, plan, 2000.0)
				var g: int = 0
				while D.state == "launched" and g < 1800:
					S.dirS.stop = 0.0
					SimFighter.stepLaunched(S, D, SimConst.DT)
					S.out.fx.clear()
					g += 1
			if not tw.alive:
				down += 1
			var up1: int = 0
			for j in range(tw.floors):
				if tw.alive and WorldBrunt.isStanding(tw, j):
					up1 += 1
			if up1 < up0:
				_broken += 1
			SimCore.dispose(S)
	WorldBrunt.cfg().repeatMarks = 0
	WorldBrunt.cfg().heldMul = 1.0
	return down


func _run(model: bool) -> void:
	WorldPin.launchTravelOld()   # GW1b: the staged send at a tower 3,000 units away was written for the launch travel 2.0 (now 1.5): memory only
	WorldPlan.overlapAllowed = true   # these two passes' staged tower (the first of 9 to 15 floors in a block row) and what its rows were measured on are the placing before no two buildings could stand in one another; the slam is what is tested, not the town (the shipped pass below runs on the town as it stands)
	WorldPin.shipped(model)   # GW1a: run twice, with the energy model and the dash off (the path main shipped before the data went on) and on (Orb's real path); docs/world/pins-and-the-model.md
	_findPlanet()   # under this section's own town layout (overlapAllowed changes which towers stand)
	print("--- the energy model and the dash %s" % ("ON (the energy model and the dash on, the staging at launch travel 2.0)" if model else "OFF (main before GW1a)"))
	var c: Dictionary = WorldBrunt.cfg()
	ok(WorldBrunt.dataErrors().is_empty(), "brunt.json loads clean (%s)" % str(WorldBrunt.dataErrors()))
	ok(c.lodgeHold == "world" and absf(float(c.wallRebound) - 0.25) < 1.0e-9 and float(c.wallStop) == 1.0 and int(c.wallDepthHold) == 0 and (int(c.repeatMarks) == 0 or int(c.repeatMarks) == 2), "the data's defaults are today's behaviour (lodgeHold %s, wallRebound %s, wallStop %s, wallDepthHold %s, repeatMarks %s)" % [c.lodgeHold, str(c.wallRebound), str(c.wallStop), str(c.wallDepthHold), str(c.repeatMarks)])
	var offN: int = 0
	var onN: int = 0
	var offFreeze: float = 0.0
	var onFreeze: float = 0.0
	var offFar: int = 0
	var onFar: int = 0
	var offHome: float = 0.0
	var onHome: float = 0.0
	var offPeak: float = 0.0
	var onPeak: float = 0.0
	var twice: bool = true
	for sd in range(1, 9):
		for tier in [1.0, 2.0, 3.0]:
			_setv(false)
			var a: Array = _slam(sd, tier)
			_setv(true)
			var b: Array = _slam(sd, tier)
			var b2: Array = _slam(sd, tier)
			if a.is_empty() or b.is_empty():
				continue
			twice = twice and str(b[3]) == str(b2[3])
			offN += 1
			onN += 1
			offFreeze += a[0]
			onFreeze += b[0]
			offPeak += a[1]
			onPeak += b[1]
			offHome += float(a[2])
			onHome += float(b[2])
			if a[1] > 150.0:
				offFar += 1
			if b[1] > 150.0:
				onFar += 1
	_setv(false)
	# control, printed and not judged: the same slams as main staged them (the old planet, its first tower): shows whether a red is the stage or the game
	var back: int = _on
	_on = -1
	for isOn in [false, true]:
		_setv(isOn)
		var cn: int = 0
		var cPeak: float = 0.0
		for sd in range(1, 9):
			for tier in [1.0, 2.0, 3.0]:
				var c0: Array = _slamAt(sd, tier, 3000.0, 0)
				if not c0.is_empty():
					cn += 1
					cPeak += c0[1]
		print("      control, not judged, main's stage, set %s: %d of 24 end as a wall, pushed %.0f units off the face on average (today's stage: %d, %.0f)" % ["on" if isOn else "off", cn, cPeak / maxf(1.0, float(cn)), onN if isOn else offN, (onPeak if isOn else offPeak) / maxf(1.0, float(onN if isOn else offN))])
	_setv(false)
	_on = back
	ok(offN >= 12, "%d wall slams staged on towers (seeds 1 to 8, tiers 1 to 3)" % offN)
	print("      today: the whole fight frozen %.2f s at the hit; pushed %.0f units off the face (more than 150 off in %d of %d); depth home in %.0f ticks" % [offFreeze / float(offN), offPeak / float(offN), offFar, offN, offHome / float(offN)])
	print("      set on: the whole fight frozen %.2f s; pushed %.0f units off the face (more than 150 off in %d of %d); depth home in %.0f ticks" % [onFreeze / float(onN), onPeak / float(onN), onFar, onN, onHome / float(onN)])
	if not model:
		ok(offFreeze / float(offN) >= 0.45 and offFar == offN, "today the fight freezes at the hit and he is thrown off the face (%d of %d)" % [offFar, offN])
	else:
		ok(offFreeze / float(offN) >= 0.45 and offPeak / float(offN) <= 150.0, "with the energy model on, until the wall-hold data: the fight still freezes at the hit (%.2f s) and he is pushed %.0f units off the face (the throw is no longer the 1,154 of the old path; ceiling 150 on the average, it may only come down)" % [offFreeze / float(offN), offPeak / float(offN)])
	ok(onFreeze == 0.0, "set on: nothing freezes the whole fight (only he is held)")
	ok(onFar == 0 and onPeak / float(onN) <= 40.0, "set on: he stays at the face for the hold (%.0f units off on average)" % [onPeak / float(onN)])
	ok(onHome / float(onN) > 28.0, "set on: his depth stays for the hold and then eases home (%.0f ticks)" % [onHome / float(onN)])
	ok(twice, "the same slam twice gives one hash")
	var hv: Array = [] if model else _heavyTower()
	var d0: int = _repeats(0) if hv.is_empty() else _repeats(0, hv[1], hv[0])
	var b0: int = _broken
	var d2: int = _repeats(2) if hv.is_empty() else _repeats(2, hv[1], hv[0])
	var b2: int = _broken
	print("      three sends at one tower, 24 towers: %d fall with the building's memory off, %d with repeatMarks 2; %d and %d lost a floor or fell" % [d0, d2, b0, b2])
	if not model:
		ok(not hv.is_empty() and d0 == 0 and d2 >= 20, "the building remembers: repeats break it (%d of 24 fall with the memory off, %d with repeatMarks 2; %s)" % [d0, d2, "no tower stands three sends without it" if hv.is_empty() else "%d floors, %.0f hp, the lightest tower that stands three sends without it" % [hv[2], hv[3]]])
	else:
		ok(b2 > b0 and d2 >= d0, "with the energy model on a mark is one model tier of the building's mass and a held hit does heldMul 2 (Game Design, buildings.md section 9; memory_model_check): three sends at the model's energy break the covered floors of %d of 24 towers with the memory against %d without (%d and %d fall)" % [b2, b0, d2, d0])


## Landing review W-2: the wall slam at the SHIPPED launch travel (1.5): the energy model and the dash on, the wall-hold data as it stands (off), the body staged 2,250 units from the tower (a force-2,000 send at 1.5 reaches about that), every seed and tier: the whole fight freezes at the hit and he is pushed off the face by no more than the ceiling the model-on pass has (150 on average), and the same slam twice gives one hash.
func _shipped() -> void:
	WorldPlan.overlapAllowed = false
	WorldPin.launchTravelShipped()
	WorldPin.shipped(true)
	_findPlanet()
	print("--- at the shipped launch travel %.1f (the energy model and the dash on, staged 2,250 from the tower)" % SimPower.launchTravel)
	_setv(false)
	var n: int = 0
	var freeze: float = 0.0
	var peak: float = 0.0
	var twice: bool = true
	for sd in range(1, 9):
		for tier in [1.0, 2.0, 3.0]:
			var a: Array = _slam(sd, tier, 2250.0)
			var a2: Array = _slam(sd, tier, 2250.0)
			if a.is_empty() or a2.is_empty():
				continue
			twice = twice and str(a[3]) == str(a2[3])
			n += 1
			freeze += a[0]
			peak += a[1]
	ok(n >= 6, "%d wall slams staged on towers at the shipped travel (seeds 1 to 8, tiers 1 to 3, 2,250 units out: the slams that end as a wall, the tier-1 ones; at least 12 of 24 at travel 2.0 and 3,000 units)" % n)
	if n > 0:
		ok(freeze / float(n) >= 0.45 and peak / float(n) <= 150.0, "at the shipped travel, with the energy model on and the wall-hold data as it stands: the fight freezes at the hit (%.2f s) and he is pushed %.0f units off the face (at most 150 on average)" % [freeze / float(n), peak / float(n)])
	ok(twice, "at the shipped travel the same slam twice gives one hash")
	WorldPin.launchTravelOld()


func _init() -> void:
	WorldPin.oldOpening()   # the old opening: this check's rows stand on the old ring (planet.json touchClear 0 for this run)
	print("the wall slams stage on a tower with level ground before it; the other front-row houses in that run-up are taken out of this check's own world (the houses standing: the last lines, not judged)")
	print("      with the houses standing, the longest dry clear run-up to a 9 to 15 floor front-row tower (units, planets 7, 4, 5, 9; measured 28 December): today's planets 750, 450, 450, 2250; the new planets 750, 375, 2250, 1275; none reaches the 3000 these slams take")
	_run(false)
	_run(true)
	_shipped()
	_withHouses()
	print("WALLHOLD: %d check(s) failed" % fails)
	end_check(0 if fails == 0 else 1)
