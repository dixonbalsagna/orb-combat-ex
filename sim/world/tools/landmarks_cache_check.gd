extends "res://sim/world/tools/check_base.gd"
## WorldLandmarks keeps each place's skyline between calls (Performance's half-second spike, docs/perf/half-second-spike-2026-12-18.md). Does inView answer exactly as a fresh walk of the buildings does, whatever has
## happened to the match? Ends on "LANDMARKS CACHE: N check(s) failed".
##   godot --headless --path . --script res://sim/world/tools/landmarks_cache_check.gd [-- --negative-control] [-- --seeds=8]
## Pile-On matches on the 8 view seeds (Encounter's T30; two unless --seeds=8). On each: the start; the fight as it runs; buildings hurt, felled and cut down a floor; new craters, one superseding another; the course turned; a mark on the strip
## under a building, then the course turned again; a rollback. After each, from several eyes and heights, the kept answer and the walked one must be equal, value for value. The negative control never brings the kept
## skylines up to date: the rows after a change must fail.

const SEEDS: Array = [7, 11, 23, 3, 5, 13, 17, 19]

var bad: int = 0
var control: bool = false
var asked: int = 0


func ok(c: bool, what: String) -> void:
	print("  ", "ok  " if c else "FAIL", " ", what)
	if not c:
		bad += 1


func _eyes(S: SimState, P: WorldPlanet.Planet) -> Array:
	var out: Array = []
	for f in S.fighters.slice(0, 2):
		SimField.placeIn(S.frame, float(f.x), 0.0)
		out.append([SimField.ox, SimField.oy, SimField.oz])
	for k in range(3):
		var pl: int = (k * 17 + 3) % P.n
		out.append([P.px[pl], P.py[pl], P.pz[pl]])
	return out


## How many of the asks differ from a fresh walk.
func _differ(S: SimState, P: WorldPlanet.Planet) -> int:
	var n: int = 0
	for M in _eyes(S, P):
		for alt in [0.0, 300.0, 3000.0]:
			var kept: Array = WorldLandmarks.inView(S, M, alt)
			WorldLandmarks.noCache = true
			var walked: Array = WorldLandmarks.inView(S, M, alt)
			WorldLandmarks.noCache = false
			asked += 1
			if kept != walked:
				n += 1
	return n


## The standing buildings of the places nearest the first eye: a change there shows in the answers.
func _near(S: SimState, P: WorldPlanet.Planet, count: int) -> Array:
	var M: Array = _eyes(S, P)[0]
	var found: Array = []
	for i in range(S.buildings.size()):
		var b = S.buildings[i]
		if b.alive and b.fmask != 0:
			var dot: float = S.bDir[3 * i] * M[0] + S.bDir[3 * i + 1] * M[1] + S.bDir[3 * i + 2] * M[2]
			found.append([dot, i])
	found.sort_custom(func(p, q): return p[0] > q[0])
	var out: Array = []
	for f in found.slice(0, count):
		out.append(f[1])
	return out


## The tallest standing building of each of the places nearest the first eye: changing it changes the place's top.
func _tallest(S: SimState, P: WorldPlanet.Planet, places: int) -> Array:
	var best: Dictionary = {}
	var order: Array = []
	for i in _near(S, P, 600):
		var b = S.buildings[i]
		if not best.has(b.place):
			order.append(b.place)
			best[b.place] = i
		elif WorldStructures.curH(b) > WorldStructures.curH(S.buildings[best[b.place]]):
			best[b.place] = i
	var out: Array = []
	for pl in order.slice(0, places):
		out.append(best[pl])
	return out


func _crater(S: SimState, i: int, depth: float, sup: int) -> int:
	return WorldStore.add(S, S.bDir[3 * i], S.bDir[3 * i + 1], S.bDir[3 * i + 2], 700.0, depth, 30.0, 4.0, 0, 0, S.T, 0, sup)


## The landmark work is done while the match loads (swing.json landmark.warmAtLoad, forced on here; --no-load-warm forces it off, and these rows
## must then fail): after the job and before tick 1 the peak list stands, tick 1 reads no building, the match is the same to the hash either way,
## and the next match on the same state, on another planet, is warmed too (--negative-control leaves this part alone).
func _loadRow(sd: int, next: int) -> void:
	var hashes: Array = []
	var on_: int = 0 if OS.get_cmdline_user_args().has("--no-load-warm") else 1
	var kept: SimState = null
	for force in [on_, 0]:
		DirSwing.setLmForce(1)
		DirSwing.setLoadWarmForce(force)
		WorldLandmarks.forget()
		DirSwing._warmed = []
		DirSwing._warmedId = 0
		var S: SimState = SimCore.createSim()
		var job = SimCore.beginMatch(S, sd, {"p1": false, "p2": false}, {"horde": true, "intro": false, "planet": sd, "touch": 2, "planetGen": 3, "planetSize": "medium"})
		while not job.step():
			pass
		var listed: bool = WorldLandmarks._pkF != null
		var w: int = WorldLandmarks.walked
		SimCore.step(S)
		if hashes.is_empty():
			ok(listed, "the peak list is made before tick 1")
			ok(WorldLandmarks.walked == w, "tick 1 reads no building (%d read)" % (WorldLandmarks.walked - w))
		for t in range(59):
			SimCore.step(S)
		hashes.append(SimHash.stateHash(S).gameplay)
		kept = S if kept == null else kept
	ok(hashes[0] == hashes[1], "the same match after 60 ticks with the work in the loading or in tick 1")
	DirSwing.setLoadWarmForce(on_)
	var before = WorldLandmarks._pkF
	var job2 = SimCore.beginMatch(kept, next, {"p1": false, "p2": false}, {"horde": true, "intro": false, "planet": next, "touch": 2, "planetGen": 3, "planetSize": "medium"})
	while not job2.step():
		pass
	ok(WorldLandmarks._pkF != null and not is_same(WorldLandmarks._pkF, before), "the same state's next match has its peak list before tick 1")
	DirSwing.setLmForce(-1)
	DirSwing.setLoadWarmForce(-1)
	WorldLandmarks.forget()


func _init() -> void:
	control = OS.get_cmdline_user_args().has("--negative-control")
	_loadRow(SEEDS[0], SEEDS[1])
	var seeds: int = 2   # (CI: two of them; --seeds=8 for all)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seeds="):
			seeds = int(a.substr(8))
	for sd in SEEDS.slice(0, seeds):
		print("seed %d" % sd)
		var S: SimState = SimCore.createSim()
		SimCore.newMatch(S, sd, {"p1": false, "p2": false}, {"horde": true, "intro": false, "planet": sd, "touch": 2, "planetGen": 3, "planetSize": "medium"})
		var P: WorldPlanet.Planet = SimField._planet(S.frame.seed, S.frame.gen)
		WorldLandmarks.forget()
		WorldLandmarks.warm(S)
		WorldLandmarks.frozen = control
		ok(_differ(S, P) == 0, "at the start the kept answer is the walked one")
		var w: int = WorldLandmarks.walked
		WorldLandmarks.inView(S, _eyes(S, P)[0], 300.0)
		ok(WorldLandmarks.walked == w, "asked again with nothing changed, no building is read")
		var d: int = 0
		for k in range(4):
			for t in range(300):
				SimCore.step(S)
			d += _differ(S, P)
		ok(d == 0, "as the fight runs for 20 seconds (%d asks differ)" % d)
		for i in _tallest(S, P, 6):
			S.buildings[i].hp = S.buildings[i].maxhp * 0.25
		d = _differ(S, P)
		ok(d == 0, "the tallest of six places hurt (%d asks differ)" % d)
		var t6: Array = _tallest(S, P, 6)
		for k in range(t6.size()):
			var b = S.buildings[t6[k]]
			if k % 2 == 0:
				b.alive = false
			else:
				b.fmask = b.fmask >> 1
		d = _differ(S, P)
		ok(d == 0, "the tallest felled, or a floor gone (%d asks differ)" % d)
		var under: Array = _tallest(S, P, 5)
		var first: int = -1
		for i in under:
			var at: int = _crater(S, i, 220.0, -1)
			first = at if first < 0 else first
		d = _differ(S, P)
		ok(d == 0, "craters under the tallest of five places (%d asks differ)" % d)
		_crater(S, under[0], 60.0, first)
		d = _differ(S, P)
		ok(d == 0, "a crater that supersedes another (%d asks differ)" % d)
		SimSwing._applyTurn(S.frame, float(S.fighters[0].x), 40.0)
		SimSwing._poses(S, true)
		d = _differ(S, P)
		ok(d == 0, "the course turned 40 degrees (%d asks differ)" % d)
		for i in _tallest(S, P, 3):
			var b2 = S.buildings[i]
			S.deform[posmod(int(floor(b2.x / SimConst.COL)), SimConst.NC)] = 90.0
		d = _differ(S, P)
		ok(d == 0, "a mark on the strip under three of them (%d asks differ)" % d)
		SimSwing._applyTurn(S.frame, float(S.fighters[0].x), 25.0)
		SimSwing._poses(S, true)
		d = _differ(S, P)
		ok(d == 0, "turned again with the mark on the strip: the poses move the columns read (%d asks differ)" % d)
		for i in _tallest(S, P, 2):
			var b3 = S.buildings[i]
			S.deform[posmod(int(floor(b3.x / SimConst.COL)), SimConst.NC)] = -60.0
		d = _differ(S, P)
		ok(d == 0, "another mark, dug this time (%d asks differ)" % d)
		S.deform.fill(0.0)
		d = _differ(S, P)
		ok(d == 0, "every mark gone from the strip (%d asks differ)" % d)
		var snap = NetSnapshot.take(S)
		for i in _tallest(S, P, 4):
			S.buildings[i].alive = false
		_crater(S, _tallest(S, P, 6)[5], 180.0, -1)
		d = _differ(S, P)
		NetSnapshot.restore(S, snap)
		var d2: int = _differ(S, P)
		ok(d == 0 and d2 == 0, "changed, then rolled back (%d and %d asks differ)" % [d, d2])
		WorldLandmarks.frozen = false
	print("  %d asks compared" % asked)
	print("LANDMARKS CACHE: %d check(s) failed" % bad)   # (tools/gate.mjs --verdict reads this line: it ends at "failed")
	end_check()
