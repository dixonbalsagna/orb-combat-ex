extends SceneTree
## The planet's height ceiling (SimField.planetCeilAt): godot --headless --path . --script res://sim/core/tools/ceil_check.gd
## It must be a true upper bound: never under a far read of the ground or the sea it stands for, on any line (the launch plan's reads). groundCeilAt adds a stretch's highest
## ground to its deepest water, from different columns, so beside a lake it stands above any read and the table's lake level can be under it, still true: that's reported. Tried in AI fights on the line and on turned
## lines, after craters with rims, across a rollback and on a second state. Every flight the planner reads it for is the same with the table and without it: whether it can say
## hangs on how much of the bake a machine has done, so a flight that changed would part two players. The read's own ceiling (groundCeilAt) is tried the same way, over its whole stretch and over
## the planner's short one: a thrown body's steps are run without a read while he's above it. --negative-control breaks the bound three ways and lowers the short stretch's, and the comparison must see each. Over levelled floors (craters.json globe.flatten) the table says nothing near a crater, so the rims' rows and the breaks turn them off, and one
## pass with them on asks that it stays silent there (field_static_check walks the levelled ground itself).

var fails: int = 0
var negative: bool = false
const FIELD: Dictionary = {"intro": false, "horde": false, "planet": 7, "touch": 1, "planetGen": 3}


func ok(c: bool, what: String) -> void:
	if not c:
		fails += 1
		print("FAIL  " + what)


func _new(ai: bool, su: Dictionary = FIELD) -> SimState:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 77, {"p1": ai, "p2": ai}, su)
	return S


## A stretch it says something for, near the fight, and the point at its middle.
func _said(S: SimState) -> int:
	var n: int = int(SimField.data().ceilCols)
	var c0: int = int(S.fighters[0].x / SimConst.COL) / n * n
	for k in range(SimConst.NC / n):
		var c: int = posmod(c0 + k * n, SimConst.NC)
		if SimField.planetCeilAt(S, c) != INF:
			return c
	return -1


## The table whole, now.
func _ready_(S: SimState) -> void:
	SimField._fresh(S)
	WorldField.bakeStep(SimField._F, 1 << 40)
	for k in range(6000):
		SimField._ceilStep(S, 64)
		if SimField._ctK >= 6 * SimField._ctN * SimField._ctN and SimField._crI >= SimField._crN:
			break


## Every stretch of the line S is on: [stretches it says something for, under groundCeilAt, under a far read, the worst of those].
func _walk(S: SimState, step: int = 1) -> Array:
	var n: int = int(SimField.data().ceilCols)
	var said: int = 0
	var underC: int = 0
	var underR: int = 0
	var worst: float = 0.0
	var slack: float = 0.0
	var c: int = 0
	var low: int = 0
	while c < SimConst.NC:
		var b: float = SimField.planetCeilAt(S, c)
		if b != INF:
			said += 1
			SimField.far()
			var e: float = SimField.groundCeilAt(S, c)
			if b < e:
				underC += 1
				worst = maxf(worst, e - b)
			slack += b - e
			var k: int = 0
			while k < n:
				var x: float = float(c + k) * SimConst.COL
				var top: float = maxf(WorldTerrain.groundY(S, x), WorldWater.seaTop(S, x))
				if top > b:
					underR += 1
					worst = maxf(worst, top - b)
				k += step
			SimField.near()
		low += 1
		c += n
	return [said, underC, underR, worst, low, slack / float(maxi(said, 1))]


## groundCeilAt over stretches of n columns, against what a flight reads there: the ground between columns too, the sea's top and any water's surface. [stretches, reads, reads over it, the worst, stretches
## whose ceiling is over the long stretch's, reads of a lake's or a pool's water]
func _short(S: SimState, n: int, cut: float = 0.0) -> Array:
	var r: Array = [0, 0, 0, 0.0, 0, 0]
	SimField.far()
	for c in range(0, SimConst.NC, n):
		var e: float = SimField.groundCeilAt(S, c, n) - cut
		r[0] += 1
		r[4] += 1 if e > SimField.groundCeilAt(S, c) else 0
		for k in range(n):
			for part in [0.0, 0.5, 0.97]:
				var x: float = (float(c + k) + part) * SimConst.COL
				var wet: float = WorldWater.surfaceAt(S, x)
				var top: float = maxf(maxf(WorldTerrain.groundY(S, x), WorldWater.seaTop(S, x)), wet)
				r[1] += 1
				r[5] += 1 if wet > WorldWater.SEA_LEVEL + 1.0 else 0
				if top > e:
					r[2] += 1
					r[3] = maxf(r[3], top - e)
	SimField.near()
	return r


## ... on clean ground, then over craters with rims (their floors levelled, as the game digs them), heaps and pools, on turned lines. lake: the lines are ones that cross a lake.
func _shorts(su: Dictionary, degs: Array, lake: bool = false) -> void:
	var S := _new(false, su)
	_ready_(S)
	var st: int = int(SimField.data().farStride)
	for dug in [false, true]:
		if dug:
			for k in range(0, 64, 3):
				SimField.placeAt(S, float(k) * SimConst.W / 64.0 + 700.0, 40.0 * float(k % 5))
				WorldStore.add(S, SimField.ox, SimField.oy, SimField.oz, 120.0 + 60.0 * float(k % 8), 100.0, 25.0 * float(1 + k % 6), 1.0, 0, 0, 0.0, 0)
			for c in range(0, SimConst.NC, 7):   # a blow's heap, or the water it left, on the strip itself: on every column of a stretch in turn
				S.deform[c] = 60.0 if c % 2 == 0 else 0.0
				S.water[c] = 45.0 if c % 2 == 1 else 0.0
		for deg in degs:
			for n in [st, int(SimField.data().ceilCols)]:
				var r: Array = _turned(S, deg, func(): return _short(S, n))
				var on: String = "planet %d, %s, the line turned %.0f, stretches of %d columns" % [int(su.planet), "over craters, heaps and pools" if dug else "clean", deg, n]
				print("ceiling, %s: %d stretches, %d reads (%d of a lake or a pool), %d over it, worst %.3f" % [on, r[0], r[1], r[5], r[2], r[3]])
				ok(r[2] == 0 and r[1] > 10000, "%s: nothing a flight reads is over the read's ceiling (%d of %d, worst %.3f)" % [on, r[2], r[1], r[3]])
				ok(r[4] == 0, "%s: and it's never over the long stretch's (%d)" % [on, r[4]])
				ok(r[5] > 200 or not (lake or dug), "%s: and water was read there (%d)" % [on, r[5]])
	SimCore.dispose(S)


func _turned(S: SimState, deg: float, f: Callable) -> Array:
	var was = S.frame
	var fr = S.frame.copy()
	SimSwing._applyTurn(fr, S.fighters[0].x, deg)
	S.frame = fr
	var out: Array = f.call()
	S.frame = was
	return out


## AI fights, swings on: the line and three turned lines, again and again as the store grows. Returns the records they left.
func _fights(su: Dictionary) -> int:
	DirSwing.setForce(1)
	var S := _new(true, su)
	_ready_(S)
	var said: int = 0
	var all: int = 0
	var underC: int = 0
	var underR: int = 0
	var worst: float = 0.0
	var slack: float = 0.0
	var walks: int = 0
	for t in range(2400):
		SimCore.step(S)
		S.out.fx.clear()
		S.out.feed.clear()
		if t % 120 == 0:
			var lines: Array = [_walk(S, 8)]
			for deg in [17.0, -41.0, 88.0]:
				lines.append(_turned(S, deg, func(): return _walk(S, 8)))
			for r in lines:
				said += r[0]
				underC += r[1]
				underR += r[2]
				worst = maxf(worst, r[3])
				all += r[4]
				slack += r[5]
				walks += 1
	print("fight planet %d: %d of %d stretches said, %d under the read's ceiling, %d under a far read, worst %.3f; it stands %.0f above the read's ceiling on average; %d records" % [int(su.planet), said, all, underC, underR, worst, slack / float(maxi(walks, 1)), S.storeN])
	ok(underR == 0, "planet %d: a true upper bound on every far read in a fight (%d under it; %d stretches under the read's own ceiling, worst %.3f)" % [int(su.planet), underR, underC, worst])
	ok(said > all / 2, "planet %d: it says something over most of the planet (%d of %d)" % [int(su.planet), said, all])
	ok(said * 10 >= all * 9, "planet %d: near a face's edge and beside a lake too, it says something over nine in ten (%d of %d)" % [int(su.planet), said, all])
	var dug: int = S.storeN
	SimCore.dispose(S)
	DirSwing.setForce(-1)
	return dug


## Craters with rims, big and small, stacked on one place and at the highest ground near: the bound moves up with them, and a rollback takes it down again, still true.
## level: their floors are levelled, and the table says nothing for their stretch instead.
func _craters(level: bool) -> void:
	var was: bool = WorldCraters.globeFlatten()
	WorldCraters.setFlatten(level)
	var on: String = "levelled floors" if level else "no levelled floors"
	var S := _new(false)
	_ready_(S)
	var col: int = _said(S)
	ok(col >= 0, "%s: it says something somewhere" % on)
	var x: float = float(col + 32) * SimConst.COL
	var b0: float = SimField.planetCeilAt(S, col)
	var snap: NetSnapshot = NetSnapshot.take(S)
	SimField.placeAt(S, x, 0.0)
	var q: Array = [SimField.ox, SimField.oy, SimField.oz]
	for rim in [40.0, 400.0, 900.0, 900.0, 2500.0]:
		WorldStore.add(S, q[0], q[1], q[2], 500.0, 100.0, rim, 1.0, 0, 0, 0.0, 0)
		var r: Array = _walk(S, 4)
		ok(r[2] == 0 and r[0] * 10 >= r[4] * 9, "%s: true after a rim of %.0f (%d under a read; %d under the read's ceiling, worst %.3f; %d of %d stretches said)" % [on, rim, r[2], r[1], r[3], r[0], r[4]])
	var b1: float = SimField.planetCeilAt(S, col)
	print("craters, %s: the bound over them %.0f, with rims of 4,740 in all %.0f" % [on, b0, b1])
	if level:
		ok(b1 == INF, "%s: it says nothing where a level floor can reach (%.0f)" % [on, b1])
	else:
		ok(b1 > b0 + 4000.0 and b1 != INF, "%s: the rims lift it (%.0f to %.0f)" % [on, b0, b1])
	NetSnapshot.restore(S, snap)
	ok(SimField.planetCeilAt(S, col) == b0, "%s: a rollback takes them off (%.0f, %.0f)" % [on, SimField.planetCeilAt(S, col), b0])
	var r2: Array = _walk(S, 4)
	ok(r2[2] == 0, "%s: true after the rollback (%d, %d)" % [on, r2[2], r2[1]])
	WorldStore.add(S, q[0], q[1], q[2], 500.0, 100.0, 1500.0, 1.0, 0, 0, 0.0, 0)
	var r3: Array = _walk(S, 4)
	ok(r3[2] == 0, "%s: true after a crater on the rolled back store (%d, %d)" % [on, r3[2], r3[1]])
	# a second state, its store its own
	var B := _new(false)
	_ready_(B)
	var r4: Array = _walk(B, 8)
	ok(r4[2] == 0, "%s: true on a second state (%d, %d)" % [on, r4[2], r4[1]])
	var r5: Array = _walk(S, 8)
	ok(r5[2] == 0, "%s: and on the first, read after it (%d, %d)" % [on, r5[2], r5[1]])
	SimCore.dispose(S)
	SimCore.dispose(B)
	WorldCraters.setFlatten(was)


## The table's one reader is the planner's flight (DirLaunch.predictFlight, where a thrown body comes down): with the table and without it, every flight is the same. From
## places all round the planet, up, flat and down, weak and strong, on clean ground and over craters with rims. [flights, ones that differ, ones the table spoke for where they begin]
func _compare(S: SimState) -> Array:
	var n: int = 0
	var differ: int = 0
	var said: int = 0
	for k in range(64):
		var x: float = float(k) * SimConst.W / 64.0 + 40.0
		var y: float = maxf(WorldTerrain.groundY(S, x), WorldWater.seaTop(S, x)) + 75.0 + 75.0 * float(k % 5)
		for v in [[900.0, 600.0], [-2500.0, 1800.0], [4000.0, 300.0], [-6000.0, 2500.0], [1500.0, -800.0], [0.0, 3000.0]]:
			var a: Dictionary = DirLaunch.predictFlight(S, x, y, v[0], v[1])
			said += 1 if SimField.planetCeilAt(S, int(x / SimConst.COL)) != INF else 0
			var F = SimField._ctF
			SimField._ctF = null
			var b: Dictionary = DirLaunch.predictFlight(S, x, y, v[0], v[1])
			SimField._ctF = F
			n += 1
			differ += 1 if a != b else 0
	return [n, differ, said]


func _flights(su: Dictionary) -> void:
	var S := _new(false, su)
	_ready_(S)
	for dug in [false, true]:
		if dug:
			for k in range(0, 64, 4):
				SimField.placeAt(S, float(k) * SimConst.W / 64.0 + 600.0, 0.0)
				WorldStore.add(S, SimField.ox, SimField.oy, SimField.oz, 500.0, 100.0, 60.0 * float(1 + k % 16), 1.0, 0, 0, 0.0, 0)
		var r: Array = _compare(S)
		var on: String = "planet %d, %s" % [int(su.planet), "over craters" if dug else "clean"]
		print("flights, %s: %d, %d differ, the table spoke for %d" % [on, r[0], r[1], r[2]])
		ok(r[1] == 0, "%s: every flight comes down the same with the table and without it (%d of %d differ)" % [on, r[1], r[0]])
		ok(r[2] * 2 > r[0], "%s: and it spoke for most of them (%d of %d)" % [on, r[2], r[0]])
	SimCore.dispose(S)


## The breaks: rims forgotten, the table cut, the records dropped. Each must show.
func _negative() -> void:
	WorldCraters.setFlatten(false)   # over a level floor the table says nothing, so a forgotten rim couldn't show
	var S := _new(false)
	_ready_(S)
	var x: float = float(_said(S) + 32) * SimConst.COL
	SimField.placeAt(S, x, 0.0)
	var q: Array = [SimField.ox, SimField.oy, SimField.oz]
	WorldStore.add(S, q[0], q[1], q[2], 500.0, 100.0, 6000.0, 1.0, 0, 0, 0.0, 0)
	ok(_walk(S, 4)[2] == 0, "clean before the breaks")
	SimField._rise.clear()
	var a: Array = _walk(S, 4)
	print("negative: rims forgotten, %d under the read's ceiling, %d under a read" % [a[1], a[2]])
	ok(a[1] > 0 and a[2] > 0, "forgotten rims are seen")
	SimField._riseBuild(S)
	ok(_walk(S, 4)[2] == 0, "clean again")
	var keep: PackedFloat32Array = SimField._ct.duplicate()
	for i in range(SimField._ct.size()):
		SimField._ct[i] -= 1500.0
	var b: Array = _walk(S, 4)
	print("negative: the table cut, %d under the read's ceiling, %d under a read" % [b[1], b[2]])
	ok(b[1] > 0 and b[2] > 0, "a cut table is seen")
	var fl: Array = _compare(S)
	print("negative: with the table cut, %d of %d flights differ" % [fl[1], fl[0]])
	ok(fl[1] > 0, "a cut table is seen in the flights")
	SimField._ct = keep
	var sh: Array = _short(S, int(SimField.data().farStride), 40.0)
	print("negative: the short stretch's ceiling 40 lower, %d of %d reads over it" % [sh[2], sh[1]])
	ok(sh[2] > 0, "a low ceiling on a short stretch is seen")
	var S2 := _new(false)
	_ready_(S2)
	SimField._cr.clear()
	for i in range(SimField._ct.size()):
		SimField._ct[i] -= 300.0
	var c: Array = _walk(S2, 4)
	print("negative: the records dropped and the table cut a little, %d under the read's ceiling, %d under a read" % [c[1], c[2]])
	ok(c[1] > 0, "dropped records are seen")
	SimField._ctF = null
	SimCore.dispose(S)
	SimCore.dispose(S2)
	print("CEIL negative control: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--negative-control":
			negative = true
	WorldClimate.useGen(3)
	if negative:
		_negative()
		return
	_craters(false)
	_craters(true)
	var dug: int = _fights(FIELD) + _fights({"intro": false, "horde": false, "planet": 12, "touch": 1, "planetGen": 3})
	ok(dug > 0, "the fights dig, so the bound was asked over new craters (%d records)" % dug)
	_flights(FIELD)
	_flights({"intro": false, "horde": false, "planet": 12, "touch": 1, "planetGen": 3})
	_shorts(FIELD, [0.0, 33.0])
	_shorts({"intro": false, "horde": false, "planet": 12, "touch": 1, "planetGen": 3}, [0.0, -74.0])
	_shorts({"intro": false, "horde": false, "planet": 2, "touch": 1, "planetGen": 3}, [36.0, -12.0], true)
	print("CEIL: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)
