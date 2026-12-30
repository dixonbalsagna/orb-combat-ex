extends SceneTree
## The field's memos by place (sim/core/field.gd): godot --headless --path . --script res://sim/core/tools/memo_check.gd
## A record joining the store forgets only the columns and buildings it can reach, so what's left must be what a read would give, to the bit. Everything the memos hold is compared
## with a fresh read: after records of each kind, size and place, including across the strip's wrap, and on every checked tick of an AI fight. A rollback and a second state lay them whole.
## The last biome point asked is kept too (_biomes): asked again on a turned line, after a rollback, on another planet and past a crater, it's what a sample of its own gives. And a
## plan's hold (SimField.hold) ends with the tick, and never answers for another state.
## --negative-control puts stale numbers back, and the comparison must see them.

var fails: int = 0
var negative: bool = false
const FIELD: Dictionary = {"intro": false, "horde": false, "planet": 7, "touch": 1, "planetGen": 3}   # (no Pile-On, whatever the data's switch says: two computers dig nothing there)


func ok(c: bool, what: String) -> void:
	if not c:
		fails += 1
		print("FAIL  " + what)


func _new(ai: bool, su: Dictionary = FIELD, seed: int = 77) -> SimState:
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed, {"p1": ai, "p2": ai}, su)
	return S


## What the memos hold that a fresh read wouldn't: the columns at both levels, the water on them, the buildings at both levels.
func _stale(S: SimState) -> int:
	SimField._fresh(S)
	var bad: int = 0
	var ser: int = SimField._serial
	for i in range(SimField._nc):
		if SimField._s1[i] == ser:
			SimField.pointAt(S, float(i) * SimConst.COL)
			var h1: float = SimField._ground(S, 1)
			if h1 != SimField._m1[i]:
				bad += 1
			if SimField._t1[i] == ser:
				SimField.pointAt(S, float(i) * SimConst.COL)
				if WorldField.recordWater(S, SimField.ox, SimField.oy, SimField.oz, h1) != SimField._w1[i]:
					bad += 1
		if SimField._s0[i] == ser:
			SimField.pointAt(S, float(i) * SimConst.COL)
			var h0: float = SimField._ground(S, SimField._stride)
			if h0 != SimField._m0[i]:
				bad += 1
			if SimField._t0[i] == ser:
				SimField.pointAt(S, float(i) * SimConst.COL)
				if WorldField.recordWater(S, SimField.ox, SimField.oy, SimField.oz, h0) != SimField._w0[i]:
					bad += 1
	if SimField._bKey == S.storeHash ^ (S.get_instance_id() << 8) ^ S.bDir.size():
		for k in SimField._bHave:
			var i: int = int(k) >> 1
			SimField.ox = S.bDir[i * 3]
			SimField.oy = S.bDir[i * 3 + 1]
			SimField.oz = S.bDir[i * 3 + 2]
			if SimField._ground(S, SimField._stride if int(k) & 1 else 1) != SimField._bHave[k]:
				bad += 1
	return bad


## Every memo filled: the coarse ring, the near columns and water around where the record lands, every building at both levels.
func _fill(S: SimState, x: float) -> void:
	SimField._fresh(S)
	SimField.far()
	for c in range(0, SimField._nc, SimField._st):
		SimField.nativeDepth(S, c, 0.0)
	SimField.near()
	var mid: int = int(x / SimConst.COL)
	for c in range(mid - 300, mid + 301):
		SimField.nativeDepth(S, posmod(c, SimField._nc), 0.0)
	for i in range(S.buildings.size()):
		SimField.buildingGround(S, i)
		SimField.far()
		SimField.buildingGround(S, i)
		SimField.near()


func _at(S: SimState, x: float, z: float) -> Array:
	SimField.placeAt(S, x, z)
	return [SimField.ox, SimField.oy, SimField.oz]


func _cold(S: SimState) -> int:
	var n: int = 0
	var ser: int = SimField._serial
	for c in range(0, SimField._nc, SimField._st):
		if SimField._s0[c] != ser:
			n += 1
	return n


## One record of each kind, size and place, against every memo. The serial must stand still, and few columns go cold.
## Every kept column value against a fresh read after each dig. Columns are read BEFORE the dig, or nothing is kept.
func _kept() -> void:
	var was: bool = WorldFill.floodOn()
	WorldFill.setFlood(true)
	var S := _new(false)
	print("      kept: planet 7, ring %d, generation 3, flood on" % int(SimConst.NC * SimConst.COL))
	SimField._fresh(S)
	var shore: float = -1.0
	for i in range(SimField._nc):
		SimField.pointAt(S, float(i) * SimConst.COL)
		var g: float = SimField._ground(S, 1)
		if g > WorldWater.SEA_LEVEL + 5.0 and g < WorldWater.SEA_LEVEL + 30.0:
			shore = float(i) * SimConst.COL
			break
	ok(shore >= 0.0, "kept: a shore to dig on")
	var n: Dictionary = {"ground": 0, "water": 0, "holes": 0, "buildings": 0, "older pools changed": 0}
	var dry: float = S.fighters[0].x
	for d in [["dry", dry, 0.0], ["flooded", shore, 0.0], ["trench", dry + 600.0, 900.0]]:
		var x: float = d[1]
		_fill(S, x)
		for k in range(-40, 41):
			SimField.holeAt(S, posmod(int(x / SimConst.COL) + k, SimField._nc))
		var wet: Array = []
		for r in range(S.storeN):
			wet.append(S.store[r * WorldStore.STRIDE + WorldStore.O_WATER])
		var q: Array = _at(S, x, 0.0)
		if d[2] > 0.0:
			WorldStore.addTrench(S, q, _at(S, x + d[2], 0.0), 20.0, 120.0, 0.0, 0)
		else:
			WorldStore.add(S, q[0], q[1], q[2], 300.0, 90.0, 30.0, 1.0, 0, 0, 0.0, 0)
		for r in range(wet.size()):
			n["older pools changed"] += int(S.store[r * WorldStore.STRIDE + WorldStore.O_WATER] != wet[r])
		_after(S, d[0], n)
	# An older DRY hole that a newer wet one fills (Rendering's rebake_reach_check, row 9). _spread writes ent.eff, never
	# O_WATER, so the level is asked as the game asks it.
	var S2: SimState = _new(false)
	SimField._fresh(S2)
	var at0: float = -1.0
	for i in range(0, SimField._nc, 4):
		var x: float = float(i) * SimConst.COL
		var gx: float = _land(S2, x)
		if gx > WorldWater.SEA_LEVEL + 60.0 and absf(_land(S2, x - 420.0) - gx) < 12.0 and absf(_land(S2, x + 560.0) - gx) < 12.0:
			at0 = x
			break
	ok(at0 >= 0.0, "kept: even dry ground for the two holes")
	var g0: float = _land(S2, at0)
	var far: Array = _at(S2, at0 - 200.0, 0.0)
	var qa: Array = _at(S2, at0, 0.0)
	var qb: Array = _at(S2, at0 + 430.0, 0.0)
	WorldStore.add(S2, qa[0], qa[1], qa[2], 400.0, 180.0, 0.0, 1.0, 0, 0, S2.T, 0)
	_fill(S2, at0 - 260.0)
	_fill(S2, at0)
	var lv0: float = WorldStore.waterLevelAt(S2, far[0], far[1], far[2])
	# Kept water in the older hole (400 across the radius), beyond the small newer one's reach (it clears from 156 along). A game read takes _w by _t alone.
	var ser0: int = SimField._serial
	var band: Array = []
	for i in range(SimField._nc):
		var d0: float = SimWrap.sdx(at0, float(i) * SimConst.COL)
		if d0 > -380.0 and d0 < 100.0:
			if SimField._t1[i] == ser0:
				band.append([i, 1, SimField._w1[i]])
			if SimField._t0[i] == ser0:
				band.append([i, 0, SimField._w0[i]])
	print("      kept: band before the join, serial %d, values %s" % [ser0, str(band.map(func(e): return e[2]))])
	ok(band.size() > 0, "kept: %d water values kept in the band" % band.size())
	WorldStore.add(S2, qb[0], qb[1], qb[2], 100.0, 150.0, 0.0, 1.0, 0, 0, S2.T, 0, -1, 0, g0 - 10.0)
	S2.T += 1000.0
	var lv1: float = WorldStore.waterLevelAt(S2, far[0], far[1], far[2])
	var outside: int = 0
	for i in range(SimField._nc):
		var off: float = SimWrap.sdx(at0, float(i) * SimConst.COL)
		outside += int(off > -380.0 and off < 100.0)
	print("      kept: older hole at x %d, level %.1f before and %.1f after" % [int(at0), lv0, lv1])
	ok(outside > 0, "kept: %d columns in the older hole, outside the newer one's reach" % outside)
	n["older pools changed"] += int(lv1 != lv0)
	SimField._fresh(S2)
	var ser1: int = SimField._serial
	var held: int = 0
	var stale: int = 0
	for e in band:
		var i: int = e[0]
		if (SimField._t1[i] if e[1] == 1 else SimField._t0[i]) != ser1:
			continue
		held += 1
		var old: float = SimField._w1[i] if e[1] == 1 else SimField._w0[i]   # the kept value first, then the fresh one
		SimField.pointAt(S2, float(i) * SimConst.COL)
		var hh: float = SimField._ground(S2, 1 if e[1] == 1 else SimField._stride)
		stale += int(WorldField.recordWater(S2, SimField.ox, SimField.oy, SimField.oz, hh) != old)
	print("      kept: band after the join, serial %d, still kept %d of %d" % [ser1, held, band.size()])
	ok(stale == 0, "kept: %d stale water values in the band" % stale)
	for k in n:
		ok(n[k] > 0, "kept: compared %d %s" % [n[k], k])
	WorldFill.setFlood(was)


func _after(S: SimState, name: String, n: Dictionary) -> void:
	SimField._fresh(S)
	var ser: int = SimField._serial
	for i in range(SimField._nc):
		var a: bool = SimField._s0[i] == ser
		var b: bool = SimField._s1[i] == ser
		n.ground += int(a) + int(b)
		n.water += int(a and SimField._t0[i] == ser) + int(b and SimField._t1[i] == ser)
	if SimField._bKey == S.storeHash ^ (S.get_instance_id() << 8) ^ S.bDir.size():
		n.buildings += SimField._bHave.size()
	var holes: int = 0
	if SimField._holesAt == ser:
		for i in SimField._holes:
			SimField.pointAt(S, float(i) * SimConst.COL)
			n.holes += 1
			holes += int(WorldStore.heightDelta(S, SimField.ox, SimField.oy, SimField.oz) != SimField._holes[i])
	var other: int = _stale(S)
	ok(holes == 0 and other == 0, "kept, %s: %d stale holes, %d other stale values" % [name, holes, other])


func _land(S: SimState, x: float) -> float:
	SimField.pointAt(S, x)
	return SimField._ground(S, 1)


func _dig(S: SimState, x: float, r: float) -> void:
	var q: Array = _at(S, x, 0.0)
	WorldStore.add(S, q[0], q[1], q[2], r, maxf(_land(S, x) - WorldWater.SEA_LEVEL + 80.0, 60.0), 30.0, 1.0, 0, 0, 0.0, 0)


func _read(S: SimState, x: float) -> void:
	_fill(S, x)
	for k in range(-40, 41):
		SimField.holeAt(S, posmod(int(x / SimConst.COL) + k, SimField._nc))


func _records() -> void:
	var S := _new(false)
	var x0: float = S.fighters[0].x
	var wrap: float = SimWrap.wrap(S.frame.x0 + SimConst.W * 0.5)
	var cases: Array = []
	for at in [x0, wrap, 16.0, SimConst.W - 16.0]:
		for z in [0.0, 200.0, -900.0, 5000.0]:
			for r in [40.0, 300.0, 1500.0]:
				cases.append(["crater", at, z, r])
			cases.append(["scorch", at, z, 90.0])
			cases.append(["trench", at, z, 60.0])
			cases.append(["crack", at, z, 24.0])
	var worstCold: int = 0
	var bad: int = 0
	var ser0: int = 0
	var bound: int = 0
	for cs in cases:
		_fill(S, float(cs[1]))
		ser0 = SimField._serial
		var q: Array = _at(S, float(cs[1]), float(cs[2]))
		var e: Array = _at(S, SimWrap.wrap(float(cs[1]) + 700.0), float(cs[2]) + 150.0)
		var r: float = float(cs[3])
		match String(cs[0]):
			"crater":
				WorldStore.add(S, q[0], q[1], q[2], r, r * 0.3, r * 0.1, 1.0, 0, 0, 0.0, 0)
			"scorch":
				WorldStore._push(S, [WorldStore.KIND_SCORCH, q[0], q[1], q[2], r, 12.0, 1.0, 0.0, 0])
			"trench":
				WorldStore.addTrench(S, q, e, 20.0, r, 0.0, 0)
			"crack":
				WorldStore.addCrack(S, q, e, 1.0, r, 0.0, 0)
		SimField._fresh(S)
		if SimField._serial != ser0:
			bound += 1
		worstCold = maxi(worstCold, _cold(S))
		bad += _stale(S)
	print("records: %d cases, %d stale, %d laid whole, at most %d of %d coarse columns cold" % [cases.size(), bad, bound, worstCold, SimField._nc / SimField._st])
	ok(bad == 0, "what a record can't reach is what a read gives (%d stale)" % bad)
	ok(bound == 0, "no record lays the memos whole (%d)" % bound)
	ok(worstCold < SimField._nc / SimField._st / 4, "a record leaves most of the ring warm (%d cold)" % worstCold)
	SimCore.dispose(S)


## An AI fight: every memo against a fresh read, every 4th tick, and the binds it took against the records. The fight must write records of its own, or it doesn't test a record joining
## the store in play: a seed whose fight stops digging (a director or world change can do that) is the check's premise lost, not a pass, so it fails until another seed is picked.
func _fight(su: Dictionary, seed: int = 77) -> void:
	var S := _new(true, su, seed)
	var bad: int = 0
	var n0: int = S.storeN
	var b0: int = SimField._serial
	var checks: int = 0
	var worst: int = 0
	for t in range(3000):
		SimCore.step(S)
		S.out.fx.clear()
		S.out.feed.clear()
		if t % 4 == 0:
			var a: int = _stale(S)
			bad += a
			checks += 1
			if a > 0 and worst == 0:
				worst = t
	print("fight planet %d seed %d: %d ticks checked, %d stale (first %d); %d records, %d binds" % [int(su.planet), seed, checks, bad, worst, S.storeN - n0, SimField._serial - b0])
	ok(bad == 0, "planet %d: an AI fight's memos are what a read gives (%d stale, first at tick %d)" % [int(su.planet), bad, worst])
	ok(S.storeN - n0 > 0, "planet %d seed %d: it wrote records (none: this fight no longer tests the memos under its own records; pick a seed whose fight digs)" % [int(su.planet), seed])
	SimCore.dispose(S)


## A rollback across records and a second state on another history: the memos are laid again, and they're right.
func _forks() -> void:
	var A := _new(false)
	var x: float = A.fighters[0].x
	_fill(A, x)
	var snap: NetSnapshot = NetSnapshot.take(A)
	var q: Array = _at(A, x, 0.0)
	WorldStore.add(A, q[0], q[1], q[2], 300.0, 90.0, 30.0, 1.0, 0, 0, 0.0, 0)
	var after: float = SimField.col(A, int(x / SimConst.COL))
	NetSnapshot.restore(A, snap)
	var back: float = SimField.col(A, int(x / SimConst.COL))
	ok(back != after, "a rollback across a crater reads the ground without it (%.3f, %.3f)" % [back, after])
	ok(_stale(A) == 0, "and every memo is right")
	var B := _new(false)   # the same match, another state
	_fill(A, x)
	q = _at(B, x + 40.0, 0.0)
	WorldStore.add(B, q[0], q[1], q[2], 200.0, 60.0, 20.0, 1.0, 0, 0, 0.0, 0)   # B's history moves on, A's stands
	ok(_stale(B) == 0, "a second state's record: its memos are right")
	ok(_stale(A) == 0, "and the first's, read after it")
	q = _at(A, x - 60.0, 0.0)
	WorldStore.add(A, q[0], q[1], q[2], 200.0, 60.0, 20.0, 1.0, 0, 0, 0.0, 0)   # A's own, on another history
	ok(_stale(A) == 0, "the first's own record")
	ok(_stale(B) == 0, "and the second's, read after it")
	SimCore.dispose(A)
	SimCore.dispose(B)


## The biome and the fine biome at x by a sample of their own, as a plain read takes them, with no memo laid for it.
func _sampled(S: SimState, x: float) -> Array:
	SimField.pointAt(S, x)
	var fl = WorldField.of(SimField._planet(S.frame.seed, S.frame.gen))
	WorldField.sample(fl, SimField.ox, SimField.oy, SimField.oz, WorldField.bakeStride())
	return [fl.ob, fl.ofine]


## Each step is asked the very point the step before it asked last, so a kept answer that should have gone is given again. [answers wrong, answers that moved from the step before's]
func _biome(S: SimState, B: SimState, x: float, undo: bool = false) -> Array:
	var bad: int = 0
	var moved: int = 0
	var was: Array = []
	var snap: NetSnapshot = NetSnapshot.take(S)
	for k in range(6):
		var on: SimState = S
		match k:
			1:
				SimSwing._applyTurn(S.frame, x, 57.0)   # the line turns under him, as a swing's tick turns it: about another point of it
				SimSwing._applyTurn(S.frame, SimWrap.wrap(x + SimConst.W * 0.25), 35.0)
			2:
				NetSnapshot.restore(S, snap)            # a rollback takes the turn back
			3:
				on = B                                  # another planet's match asks in between
			5:
				var q: Array = _at(S, x, 0.0)           # ... and a crater joins the store there
				WorldStore.add(S, q[0], q[1], q[2], 300.0, 90.0, 30.0, 1.0, 0, 0, 0.0, 0)
		if undo:   # the break: the kept point told it's still good
			SimField._fresh(on)
			SimField._lc = SimField._changes
		var got: Array = [SimField.biomeAt(on, x), SimField.fineAt(on, x)]   # (asked before the sample below: the ask itself has to see that the state moved)
		var want: Array = _sampled(on, x)
		var again: Array = [SimField.biomeAt(on, x), SimField.fineAt(on, x)]
		bad += 1 if got != want or again != want else 0
		moved += 1 if k > 0 and want != was else 0
		was = want
	NetSnapshot.restore(S, snap)
	return [bad, moved]


func _biomePlaces(undo: bool = false) -> Array:
	var S := _new(false)
	var B := _new(false, {"intro": false, "horde": false, "planet": 12, "touch": 1, "planetGen": 3})
	var r: Array = [0, 0]
	for k in range(48):
		var one: Array = _biome(S, B, SimWrap.wrap(S.fighters[0].x + float(k) * SimConst.W / 48.0), undo)
		r[0] += one[0]
		r[1] += one[1]
	SimCore.dispose(S)
	SimCore.dispose(B)
	return r


## A plan's hold: while it's held a read is the state's that holds it; one left open (a plan that broke off) is closed by the next plan and by the next tick, whichever state that is.
func _holds() -> void:
	var A := _new(false)
	var B := _new(false, {"intro": false, "horde": false, "planet": 12, "touch": 1, "planetGen": 3})
	var cols: Array = []
	for k in range(64):
		cols.append(k * SimField._nc / 64)
	var of: Callable = func(S: SimState) -> Array: return cols.map(func(c): return SimField.col(S, c))
	var a: Array = of.call(A)
	var b: Array = of.call(B)
	ok(a != b, "two planets' ground differs at these columns, or the rows below show nothing")
	SimField.hold(A)
	var n0: int = SimField.asks
	ok(of.call(A) == a and SimField.asks - n0 == cols.size(), "held, a read is the holder's own, and each one is counted (%d of %d)" % [SimField.asks - n0, cols.size()])
	SimField.hold(B)
	ok(of.call(B) == b, "a hold left open, and the next state's plan begins: it reads its own ground")
	SimField.hold(A)
	SimCore.step(B)
	ok(not SimField._held and of.call(B) == b, "a hold left open ends with the tick")
	SimField.hold(A)
	SimField.letGo()
	ok(of.call(B) == b and of.call(A) == a, "let go, each state reads its own")
	SimCore.dispose(A)
	SimCore.dispose(B)


## The break: the numbers from before a record, put back. The comparison must see them.
func _negative() -> void:
	var S := _new(false)
	var x: float = S.fighters[0].x
	_fill(S, x)
	var s1: PackedInt32Array = SimField._s1.duplicate()
	var s0: PackedInt32Array = SimField._s0.duplicate()
	var q: Array = _at(S, x, 0.0)
	var have: Dictionary = SimField._bHave.duplicate()
	WorldStore.add(S, q[0], q[1], q[2], 600.0, 180.0, 60.0, 1.0, 0, 0, 0.0, 0)
	SimField._fresh(S)
	ok(_stale(S) == 0, "clean before the break")
	SimField._s1 = s1
	SimField._s0 = s0
	var bad: int = _stale(S)
	print("negative: columns put back, %d stale" % bad)
	ok(bad > 0, "stale columns are seen")
	var S2 := _new(false)
	_fill(S2, x)
	have = SimField._bHave.duplicate()
	q = _at(S2, S2.buildings[0].x, S2.buildings[0].z)
	WorldStore.add(S2, S2.bDir[0], S2.bDir[1], S2.bDir[2], 600.0, 180.0, 60.0, 1.0, 0, 0, 0.0, 0)
	SimField._fresh(S2)
	SimField._bHave = have
	var bb: int = _stale(S2)
	print("negative: buildings put back, %d stale" % bb)
	ok(bb > 0, "stale buildings are seen")
	var lb: Array = _biomePlaces(true)
	print("negative: the last biome point kept too long, %d wrong" % lb[0])
	ok(lb[0] > 0, "a stale biome is seen")
	SimCore.dispose(S)
	SimCore.dispose(S2)
	print("MEMO negative control: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--negative-control":
			negative = true
	WorldClimate.useGen(3)
	if negative:
		_negative()
		return
	_records()
	_forks()
	_kept()
	var lb: Array = _biomePlaces()
	print("the last biome point: 48 places, 6 steps each, %d wrong; the answer moved %d times" % [lb[0], lb[1]])
	ok(lb[0] == 0, "the last biome point asked is what a sample gives, on a turned line, after a rollback, beside another planet's match and past a crater (%d wrong)" % lb[0])
	ok(lb[1] >= 48, "and the answer moved between them, or that shows nothing (%d)" % lb[1])
	_holds()
	_fight(FIELD)
	# Planet 12 on seed 84 (Simulation, 2026-12-04, s476): since window 5 (the director's arrival clamp, zip and brawl-exit changes, and the crater flatten), seed 77's fight there
	# trades 11 shots and digs nothing in 3,000 ticks, so it no longer tests a record joining the store in play. Seed 84's writes 43 (scorches, trenches and a crater, the first
	# at tick 107); of seeds 78 to 85 it writes the most, of the most kinds (docs/sim/pending/s476-memo/README.md).
	_fight({"intro": false, "horde": false, "planet": 12, "touch": 1, "planetGen": 3}, 84)
	print("MEMO: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)
