extends "res://sim/world/tools/check_base.gd"
## The planet's own water (water.json flood.enabled; WorldFill; docs/world/planet-water.md): a hole near water fills to its level, one level for the sim and for whatever draws it, keeps it through a turn and a rollback, and lifts, holds
## and slows nobody. Ends on "FLOODCHECK: N check(s) failed".
##   godot --headless --path . --script res://sim/world/tools/flood_check.gd [-- --negative-control]
## The negative control leaves the flood off in the rows that have it on: they must fail.

const FIELD := {"horde": false, "intro": false, "planet": 7, "touch": 3, "planetGen": 3, "planetSize": "medium"}
const E: float = 30.0

var bad: int = 0
var control: bool = false


func ok(c: bool, what: String) -> void:
	print("  ", "ok  " if c else "FAIL", " ", what)
	if not c:
		bad += 1


## Nothing moving: rising() is empty, and the same array every time (none is made).
func _still(S: SimState) -> bool:
	var a: Array = WorldStore.rising(S)
	return a.is_empty() and is_same(a, WorldStore.rising(S))


func _on(on_: bool) -> void:
	WorldFill.setFlood(on_ and not control)


func _mk() -> SimState:
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 77, {"p1": false, "p2": false}, FIELD)
	for t in range(3):
		SimCore.step(S)
	S.out.fx.clear()
	return S


func _x(i: int) -> float:
	return float(posmod(i, SimConst.NC)) * SimConst.COL


func _at(S: SimState, x: float) -> Array:
	SimField.pointAt(S, x)
	return [SimField.ox, SimField.oy, SimField.oz]


## A low coast (ground 20 to 60, the sea 6 to 20 columns on: its direction), a stretch of sea floor, and deep open sea; as columns, -1 for none.
func _spots(S: SimState) -> Dictionary:
	var NC: int = SimConst.NC
	var out: Dictionary = {"coast": -1, "way": 1, "floor": -1}
	for i in range(0, NC, 2):
		var h: float = WorldWater.builtCol(S, i)
		if out.floor < 0 and h < -200.0:
			out.floor = i
		if out.coast < 0 and h > 20.0 and h < 60.0:
			for way in [1, -1]:
				for d in range(6, 21):
					if WorldWater.builtCol(S, posmod(i + way * d, NC)) < WorldWater.SHORE_WET and out.coast < 0:
						out.coast = i
						out.way = way
		if out.coast >= 0 and out.floor >= 0:
			break
	return out


## An inland spot where a blow's hole would go below the sea and finds no water.
func _inland(S: SimState) -> int:
	var NC: int = SimConst.NC
	for i in range(5, NC, 37):
		var h: float = WorldWater.builtCol(S, i)
		if h > 20.0 and h < 120.0 and WorldFill.floodLevelFor(S, _at(S, _x(i)), 876.0, 193.0) <= WorldStore.DRY * 0.5:
			return i
	return -1


## The depth there is to draw at strip x: the record water there, else the sea's sheet where it belongs. (What the tile ground draws is Rendering's grant: docs/world/planet-water.md.)
func _drawn(S: SimState, x: float) -> float:
	var h: float = WorldTerrain.groundY(S, x)
	var q: Array = _at(S, x)
	var wet: float = WorldField.recordWater(S, q[0], q[1], q[2], h)
	if wet > 0.5:
		return wet
	return maxf(0.0, -h) if h - minf(0.0, WorldStore.heightDelta(S, q[0], q[1], q[2])) < 0.0 else 0.0   # the sea's: only over ground that was below it before the fight


## Over the columns within `cols` of column c: [the deepest water the sim holds, the worst the drawn differs from it, columns of strip water]
func _agree(S: SimState, c: int, cols: int) -> Array:
	var deep: float = 0.0
	var worst: float = 0.0
	var strip: int = 0
	for k in range(-cols, cols + 1):
		var i: int = posmod(c + k, SimConst.NC)
		var d: float = WorldWater.depthOf(S, i)
		deep = maxf(deep, d)
		worst = maxf(worst, absf(d - _drawn(S, _x(i))))
		if S.water[i] > 0.0:
			strip += 1
	return [deep, worst, strip]


func _level(S: SimState) -> float:
	return S.store[(int(S.storeN) - 1) * WorldStore.STRIDE + WorldStore.O_WATER]


func _hole(name: String, i: int) -> void:
	_on(true)
	var S := _mk()
	var was: float = WorldWater.depthOf(S, i)
	var c = WorldCrater.dig(S, _x(i), E, S.fighters[0], "impact")
	S.T += 10.0   # (the pool has risen)
	for t in range(120):
		WorldWater.step(S)
	var a: Array = _agree(S, i, int(c.r / SimConst.COL) + 2)
	ok(_level(S) == 0.0 and WorldWater.depthOf(S, i) > was + 100.0, "%s: the hole holds the sea's level (level %.0f, %.0f deep where it was %.0f)" % [name, _level(S), WorldWater.depthOf(S, i), was])
	ok(a[1] < 3.0, "%s: across the hole the level there is to draw is the sim's to %.1f" % [name, a[1]])
	ok(a[2] == 0 and S.waterWin.is_empty(), "%s: no strip water and no window: nothing fills it a second time (%d columns, %d windows)" % [name, a[2], S.waterWin.size()])
	SimCore.dispose(S)


func _init() -> void:
	control = OS.get_cmdline_user_args().has("--negative-control")
	WorldFill.setFlood(false)
	var S0 := _mk()
	var sp: Dictionary = _spots(S0)
	SimCore.dispose(S0)
	var cut_was: bool = WorldCraters.globeCutOnly()
	WorldCraters.setCutOnly(true)   # as Orb's copies have it: a crater only cuts, so the low side stays open (with it off the levelled floor raises a bank against the sea)
	ok(sp.coast >= 0 and sp.floor >= 0, "planet 7 has a low coast and a sea floor on the line (%s)" % str(sp))

	print("off: as before")
	var Of := _mk()
	WorldCrater.dig(Of, _x(sp.coast), E, Of.fighters[0], "impact")
	ok(_level(Of) == WorldStore.DRY, "a hole keeps no water level")
	ok(WorldFill.wading(Of, _x(sp.floor)), "the open sea reads as waded (the strip water a field world doesn't keep)")
	var oq: Array = _at(Of, _x(sp.coast - int(sp.way) * 200))
	Of.out.fx.clear()
	for lv in [300.0, 100.0]:   # two marks holding water, the second lower: it changes the first one's
		WorldStore.add(Of, oq[0], oq[1], oq[2], 480.0, 180.0, 40.0, E, 0, 0, Of.T, 0, -1, 0, lv)
	ok(not Of.out.fx.any(func(e): return e.type == "water_level"), "and no water_level is sent: a match without holes fill has no new event, so it hashes as before")
	ok(not Of.out.fx.any(func(e): return e.type == "water_douse"), "nor a water_douse from a hole")
	SimCore.dispose(Of)

	print("holes")
	_hole("a crater at the coast", sp.coast)
	_hole("a crater in the sea floor", sp.floor)

	print("inland")
	_on(true)
	var I := _mk()
	var inl: int = _inland(I)
	ok(inl >= 0, "an inland spot with no water to reach is found (column %d)" % inl)
	if inl >= 0:
		var c = WorldCrater.dig(I, _x(inl), E, I.fighters[0], "impact")
		var g: float = WorldTerrain.groundY(I, _x(inl))
		var a: Array = _agree(I, inl, int(c.r / SimConst.COL) / 2)
		ok(g < -20.0 and a[0] == 0.0 and a[1] < 3.0, "the hole goes %.0f under the sea's level and is dry, to the sim and to what there is to draw (%.1f, %.1f)" % [-g, a[0], a[1]])
		ok(not WorldTerrain.seaAt(I, _x(inl)) and WorldWater.seaTop(I, _x(inl)) == WorldWater.NO_SEA, "... and is not sea to any rule")
		ok(absf(WorldWater.floorAt(I, _x(inl)) - g) < 0.01, "... with its floor at its ground")
	SimCore.dispose(I)

	print("a trench cut from the shore")
	_on(true)
	var T := _mk()
	var way: int = sp.way
	var levels: Array = []
	var from: int = sp.coast + way * 24
	for k in range(10):
		var a: Array = _at(T, _x(from - way * 4 * k))
		var b: Array = _at(T, _x(from - way * 4 * (k + 1)))
		var lv: float = WorldFill.floodLevelForSegment(T, a, b, 150.0, 2.0 * SimConst.COL)
		WorldStore.addTrench(T, a, b, 150.0, 2.0 * SimConst.COL, 5.0, -1, 0.0, lv)
		levels.append(lv)
	T.T += 10.0
	var high: float = -1.0e9
	var low: float = 1.0e9
	for lv in levels:
		high = maxf(high, lv)
		low = minf(low, lv)
	var wetAt: int = 0
	var wrong: float = 0.0
	for k in range(0, 40):
		var x: float = _x(from - way * k)
		var i: int = int(x / SimConst.COL)
		var d: float = WorldWater.depthOf(T, i)
		var g: float = WorldTerrain.groundY(T, x)
		if d > 1.0:
			wetAt += 1
			wrong = maxf(wrong, maxf(0.0, g + d))   # water standing above the sea's level
		wrong = maxf(wrong, absf(d - _drawn(T, x)))
	ok(high == 0.0 and low == 0.0, "every piece holds the sea's level (%.0f to %.0f)" % [low, high])
	ok(wetAt >= 30 and wrong < 3.0, "the water runs %d of 40 columns up it, never above the sea, and what there is to draw is the sim's (to %.1f)" % [wetAt, wrong])
	SimCore.dispose(T)

	print("a turn")
	_on(true)
	var R := _mk()
	WorldCrater.dig(R, _x(sp.coast), E, R.fighters[0], "impact")
	R.T += 10.0
	var q: Array = WorldStore.centreOf(R, int(R.storeN) - 1)
	var h0: float = float(WorldFill._at(R, q, 1)[0]) + WorldStore.heightDelta(R, q[0], q[1], q[2])
	var d0: float = WorldField.recordWater(R, q[0], q[1], q[2], h0)
	var turned: bool = SimSwing.ask(R, {"deg": 45.0, "cause": "launch", "pivotX": SimWrap.wrap(_x(sp.coast) + 6000.0)})
	var guard: int = 0
	while turned and guard < 900 and (guard == 0 or R.swing.active):
		SimCore.step(R)
		R.out.fx.clear()
		guard += 1
	ok(turned and d0 > 50.0 and absf(WorldField.recordWater(R, q[0], q[1], q[2], h0) - d0) < 0.01, "the pool is where it was, as deep, after a 45 degree turn (%.1f, %.1f)" % [d0, WorldField.recordWater(R, q[0], q[1], q[2], h0)])
	SimCore.dispose(R)

	print("two players")
	_on(true)
	var A := _mk()
	var B := _mk()
	var cols: Array = [sp.coast, sp.coast + 6, sp.floor]
	var snap: NetSnapshot = null
	for n in range(cols.size()):
		WorldCrater.dig(A, _x(cols[n]), E, A.fighters[0], "impact")
		if n == 1:
			snap = NetSnapshot.take(B)
		WorldCrater.dig(B, _x(cols[n]), E, B.fighters[0], "impact")
	NetSnapshot.restore(B, snap)   # B rolls back to before its second blow and plays it again
	for n in range(1, cols.size()):
		WorldCrater.dig(B, _x(cols[n]), E, B.fighters[0], "impact")
	A.T += 10.0
	B.T += 10.0
	var diff: float = 0.0
	for n in cols:
		for k in range(-30, 31, 3):
			diff = maxf(diff, absf(WorldWater.depthOf(A, posmod(n + k, SimConst.NC)) - WorldWater.depthOf(B, posmod(n + k, SimConst.NC))))
	ok(A.storeHash == B.storeHash and diff == 0.0 and WorldWater.depthOf(A, sp.coast) > 50.0, "after a rollback both hold the same pools (store %d, worst difference %.2f)" % [A.storeHash, diff])
	SimCore.dispose(A)
	SimCore.dispose(B)

	print("a pool rises")
	_on(true)
	var U := _mk()
	var was: float = WorldWater.depthOf(U, sp.coast)
	var c = WorldCrater.dig(U, _x(sp.coast), E, U.fighters[0], "impact")
	var t0: float = U.T
	var first: float = WorldWater.depthOf(U, sp.coast)
	var seen: Array = []
	for k in range(1, 9):
		U.T = t0 + 0.1 * k
		seen.append(WorldWater.depthOf(U, sp.coast))
	U.T = t0 + 10.0
	var full: float = WorldWater.depthOf(U, sp.coast)
	var up: bool = true
	for k in range(1, seen.size()):
		up = up and float(seen[k]) >= float(seen[k - 1]) - 0.01
	var mid: int = 0
	for v in seen:
		mid += 1 if float(v) > was + 8.0 and float(v) < full - 8.0 else 0
	ok(first < 8.0 + was and up and mid >= 2 and full > was + 80.0, "on the tick of the blow %.0f deep, then up through %s to %.0f" % [first, str(seen.map(func(v): return int(v))), full])
	U.T = t0 + 0.3
	var again: float = WorldWater.depthOf(U, sp.coast)
	ok(absf(again - float(seen[2])) < 0.01, "the clock turned back, the pool is as it was then (%.1f, %.1f): nothing is remembered that a rollback wouldn't undo" % [again, seen[2]])
	SimCore.dispose(U)

	print("no bank is passed")
	_on(true)
	var K := _mk()
	way = sp.way
	var shut: Array = []   # columns inland of the coast where a hole finds water only through unbroken ground
	var open_: int = 0
	var tol: float = WorldFill.K_WAY_TOL
	for i in range(3, SimConst.NC, 5):   # every dry place on the line
		var h: float = WorldWater.builtCol(K, i)
		if h < 20.0 or h > 150.0:
			continue
		WorldFill.K_WAY_TOL = 1.0e9
		var any: float = WorldFill.floodLevelFor(K, _at(K, _x(i)), 480.0, 180.0)
		WorldFill.K_WAY_TOL = tol
		var lv: float = WorldFill.floodLevelFor(K, _at(K, _x(i)), 480.0, 180.0)
		if any > WorldStore.DRY * 0.5 and lv <= WorldStore.DRY * 0.5:
			shut.append(i)
		elif lv > WorldStore.DRY * 0.5:
			open_ += 1
	ok(shut.size() > 0 and open_ > 0, "along the line, %d holes by water are wet (a way in) and %d would fill only through a bank and stay dry" % [open_, shut.size()])
	SimCore.dispose(K)
	print("a cut lets the water in")
	var W := _mk()
	var at_: int = shut[0] if not shut.is_empty() else posmod(sp.coast - way * 60, SimConst.NC)
	var hole: Array = _at(W, _x(at_))
	WorldStore.add(W, hole[0], hole[1], hole[2], 480.0, 180.0, 40.0, E, 0, 0, W.T, 0, -1, 0, WorldFill.floodLevelFor(W, hole, 480.0, 180.0))
	W.T += 10.0
	var dry: float = WorldWater.depthOf(W, at_)
	var len_: int = posmod((sp.coast - at_) * way, SimConst.NC) + 24
	var n: int = int(ceil(float(len_) / 4.0))
	for k in range(n):   # from the sea inland
		var i0: int = posmod(at_ + way * (len_ - 4 * k), SimConst.NC)
		var i1: int = posmod(at_ + way * maxi(0, len_ - 4 * (k + 1)), SimConst.NC)
		var a: Array = _at(W, _x(i0))
		var b: Array = _at(W, _x(i1))
		WorldStore.addTrench(W, a, b, 320.0, 3.0 * SimConst.COL, W.T, -1, 0.0, WorldFill.floodLevelForSegment(W, a, b, 320.0, 3.0 * SimConst.COL))
	W.T += 10.0
	var wet2: float = WorldWater.depthOf(W, at_)
	var wall: float = 0.0
	var r: int = int(480.0 / SimConst.COL)
	for k in range(-r, r):
		var i: int = posmod(at_ + k, SimConst.NC)
		var j: int = posmod(at_ + k + 1, SimConst.NC)
		var si: float = WorldTerrain.groundY(W, _x(i)) + WorldWater.depthOf(W, i)
		var sj: float = WorldTerrain.groundY(W, _x(j)) + WorldWater.depthOf(W, j)
		if WorldWater.depthOf(W, i) > 8.0 and WorldWater.depthOf(W, j) <= 0.0 and WorldTerrain.groundY(W, _x(j)) < si - 16.0:
			wall = maxf(wall, si - WorldTerrain.groundY(W, _x(j)))
	ok(dry < 1.0 and wet2 > 20.0, "a hole that stood dry behind its bank (%.0f) takes the water %.0f deep once a trench from the sea reaches it" % [dry, wet2])
	ok(wall <= 0.0, "with no wall of water at the trench's edge (%.0f)" % wall)
	SimCore.dispose(W)

	print("ground water")
	_on(true)
	var G := _mk()
	var soaked: Array = WorldFill._soaked.duplicate()
	var all_: Array = WorldFill._tableD.keys()
	var gi: int = -1
	var glv: float = 0.0
	var kept: int = 0
	var tried: int = 0
	for k in range(30, SimConst.NC - 30):   # inland of the coast, nearest first, then on round the line: a changed planet may have its wetland on the far side
		var i: int = posmod(sp.coast - way * k, SimConst.NC)
		var h: float = WorldWater.builtCol(G, i)
		if h < 20.0 or h > 150.0:
			continue
		WorldFill._soaked = all_
		var full_: float = WorldFill.floodLevelFor(G, _at(G, _x(i)), 480.0, 180.0)
		WorldFill._soaked = []
		var none_: float = WorldFill.floodLevelFor(G, _at(G, _x(i)), 480.0, 180.0)
		if full_ > 8.0 and none_ <= WorldStore.DRY * 0.5:
			gi = i
			glv = full_
			break
	WorldFill._soaked = all_
	ok(gi >= 0, "a hole with no way in that only ground water would fill is found (column %d, level %.0f)" % [gi, glv])
	ok(soaked.has("wetland") and not soaked.has("beach"), "... and the data names the ground that is soaked (%s)" % str(soaked))
	if gi >= 0:
		var q_: Array = _at(G, _x(gi))
		WorldStore.add(G, q_[0], q_[1], q_[2], 480.0, 180.0, 40.0, E, 0, 0, G.T, 0, -1, 0, glv)
		G.T += 10.0
		var before: float = WorldStore.waterLevelAt(G, q_[0], q_[1], q_[2])
		var len2: int = posmod((sp.coast - gi) * way, SimConst.NC) + 24
		var rec: int = int(G.storeN) - 1
		ok(_still(G), "with every pool at rest, rising() gives the shared empty list")
		var snapG: NetSnapshot = NetSnapshot.take(G)
		G.out.fx.clear()
		var cut := func():
			for k in range(int(ceil(float(len2) / 4.0))):
				var a: Array = _at(G, _x(posmod(gi + way * (len2 - 4 * k), SimConst.NC)))
				var b: Array = _at(G, _x(posmod(gi + way * maxi(0, len2 - 4 * (k + 1)), SimConst.NC)))
				WorldStore.addTrench(G, a, b, 320.0, 3.0 * SimConst.COL, G.T, -1, 0.0, WorldFill.floodLevelForSegment(G, a, b, 320.0, 3.0 * SimConst.COL))
		cut.call()
		var moving: Array = WorldStore.rising(G)
		var mine: Array = moving.filter(func(e): return e.rec == rec)
		var cues: Array = G.out.fx.filter(func(e): return e.type == "water_level")
		var said: Array = cues.filter(func(e): return e.n == rec)
		ok(said.size() == 1 and said[0].cause == "drain" and absf(said[0].y1 - glv) < 1.0 and absf(said[0].y) < 0.01 and said[0].dur > 0.0 and said[0].r == 480.0,
			"the cut sends water_level for the older hole, once: drain, from %.0f to the sea, over %.1f s (%d cues in all)" % [glv, said[0].dur if not said.is_empty() else 0.0, cues.size()])
		ok(cues.all(func(e): return e.n < int(G.storeN) - 1) and SimHash.FX_FIELDS.has("water_level") and SimHash.FX_FIELDS.get("water_level", []).all(func(f): return said.is_empty() or said[0].get(f) != null),
			"no cue names the newest mark, and every field the digest reads is on it")
		var lerped: bool = mine.size() == 1 and absf(float(mine[0].from) - glv) < 1.0 and absf(float(mine[0].to)) < 0.01 and mine[0].a == mine[0].b and float(mine[0].r) == 480.0
		if lerped:
			var T0: float = G.T
			G.T = float(mine[0].t0) + 0.5 * float(mine[0].secs)
			lerped = absf(WorldStore.waterNowAt(G, q_[0], q_[1], q_[2]) - lerpf(mine[0].from, mine[0].to, 0.5)) < 1.0
			G.T = T0
		ok(lerped, "rising() lists it, and the surface read halfway is the one its numbers give")
		var was_: String = var_to_str(moving)
		NetSnapshot.restore(G, snapG)
		ok(_still(G), "rolled back to before the cut, nothing moves")
		cut.call()
		ok(var_to_str(WorldStore.rising(G)) == was_, "... and cut again, the list is the same, number for number (%d entries)" % moving.size())
		var falling: float = WorldStore.waterNowAt(G, q_[0], q_[1], q_[2])
		G.T += 30.0
		var after: float = WorldStore.waterLevelAt(G, q_[0], q_[1], q_[2])
		ok(before == glv and absf(after) < 0.01, "a cut from the sea drains it from %.0f to the sea's level (%.0f): no wall of water at the cut" % [before, after])
		ok(falling > 1.0 and absf(WorldStore.waterNowAt(G, q_[0], q_[1], q_[2])) < 0.01, "... falling over time, not at once (%.0f on the cut's tick)" % falling)
		ok(_still(G), "when it is done, rising() is the shared empty list again")
		var douses := func() -> Array: return G.out.fx.filter(func(e): return e.type == "water_douse")
		NetSnapshot.restore(G, snapG)
		G.out.fx.clear()
		cut.call()
		ok(douses.call().is_empty(), "water over ground that never burned sends no water_douse")
		NetSnapshot.restore(G, snapG)
		G.out.fx.clear()
		G.scorch[posmod(gi + way * 4, SimConst.NC)] = 0.6
		cut.call()
		var d_: Array = douses.call()
		ok(d_.size() == 1 and d_[0].n > 0 and SimHash.FX_FIELDS.get("water_douse", []).all(func(f): return d_[0].get(f) != null),
			"the same water over a burnt column sends one water_douse (%d, %d wet columns)" % [d_.size(), d_[0].n if not d_.is_empty() else 0])
	SimCore.dispose(G)
	WorldFill._soaked = soaked

	print("sand by the sea")
	_on(true)
	WorldCraters.setCutOnly(false)   # the levelled floor banks the sea out: only the sand is left
	var D := _mk()
	var seep: float = WorldFill.K_SEEP
	var sand_i: int = -1
	var turf_i: int = -1
	for i in range(0, SimConst.NC):
		var h: float = WorldWater.builtCol(D, i)
		if h < 5.0 or h > 120.0:
			continue
		var near_: bool = false
		for dn in range(-int(1200.0 / SimConst.COL), int(1200.0 / SimConst.COL) + 1):
			near_ = near_ or WorldWater.builtCol(D, posmod(i + dn, SimConst.NC)) < WorldWater.SHORE_WET
		if not near_:
			continue
		var q_: Array = _at(D, _x(i))
		WorldFill.K_SEEP = 0.0
		var none_: float = WorldFill.floodLevelFor(D, q_, 480.0, 180.0)
		if none_ > WorldStore.DRY * 0.5:
			continue
		var F_ = WorldField.of(WorldPlanet.make(int(D.planetRing.seed)))
		WorldField.sample(F_, q_[0], q_[1], q_[2], WorldField.bakeStride())
		var is_sand: bool = WorldClimate.fineName(F_.ofine) == "beach"
		WorldFill.K_SEEP = seep
		var with_: float = WorldFill.floodLevelFor(D, q_, 480.0, 180.0)
		if sand_i < 0 and with_ == WorldWater.SEA_LEVEL:
			sand_i = i
		if turf_i < 0 and not is_sand and WorldFill._seepLevel(D, q_, h, 180.0) <= WorldStore.DRY * 0.5 and with_ <= WorldStore.DRY * 0.5:
			turf_i = i
		if sand_i >= 0 and turf_i >= 0:
			break
	ok(seep == 450.0 and sand_i >= 0, "a beach hole by the sea with no way in fills through the sand (column %d), to the sea's level" % sand_i)
	if sand_i >= 0:
		var q_: Array = _at(D, _x(sand_i))
		var g_: float = WorldWater.builtCol(D, sand_i)
		WorldFill.K_SEEP = 1.0
		var far_: float = WorldFill.floodLevelFor(D, q_, 480.0, 180.0)
		WorldFill.K_SEEP = seep
		ok(far_ <= WorldStore.DRY * 0.5, "... not when the waterline is farther than the data's reach")
		ok(WorldFill.floodLevelFor(D, q_, 480.0, maxf(WorldFill.K_FLOOD_MINDUG, g_ - 2.0)) <= WorldStore.DRY * 0.5, "... and not when the hole stops above the sea's level (ground %.0f)" % g_)
		var c_ = WorldCrater.dig(D, _x(sand_i), E, D.fighters[0], "impact")
		var lv_: float = D.store[(int(D.storeN) - 1) * WorldStore.STRIDE + WorldStore.O_WATER]
		ok(c_ != null and lv_ == WorldWater.SEA_LEVEL, "... a dug one holds the sea's level, never above it (%.1f)" % lv_)
	ok(turf_i >= 0, "a hole by the sea in other ground with no way in stays dry (column %d)" % turf_i)
	WorldFill.K_SEEP = seep
	WorldCraters.setCutOnly(true)
	SimCore.dispose(D)

	print("nobody is lifted, held or slowed")
	_on(true)
	var N := _mk()
	ok(not WorldFill.wading(N, _x(sp.floor)), "the open sea drags and surfaces a body, as its depth says")
	WorldCrater.dig(N, _x(sp.coast), E, N.fighters[0], "impact")
	N.T += 10.0
	var gp: float = WorldTerrain.groundY(N, _x(sp.coast))
	ok(WorldWater.depthOf(N, sp.coast) > 80.0 and absf(WorldWater.floorAt(N, _x(sp.coast)) - gp) < 0.01, "in a pool %.0f deep the floor is the hole's ground: nobody is stood on its water" % WorldWater.depthOf(N, sp.coast))
	ok(WorldFill.wading(N, _x(sp.coast)), "... and a body passes through it as through shallows: no drag")
	SimCore.dispose(N)

	WorldFill.setFlood(false)
	WorldCraters.setCutOnly(cut_was)
	print("FLOODCHECK: %d check(s) failed" % bad)
	end_check(0 if bad == 0 else 1)
