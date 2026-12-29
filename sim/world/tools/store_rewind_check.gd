extends "res://sim/world/tools/check_base.gd"
# The planet store's index after a rollback (sim/world/store.gd, WorldStore.rewindCut; docs/perf/pending/rollback-store-index/). From the repo root:
#   godot --headless --path . --script res://sim/world/tools/store_rewind_check.gd -- [--negative-control]
# A rollback (net/snapshot.gd restore) writes an older store back into the same state. With the switch on, the index takes the dropped records off its lists instead of listing every record again. On planet 7, on ground
# crowded with every kind of record (some superseding others), saved and restored by net/snapshot.gd: the index that was cut back has the lists and the superseded set of one built from nothing, and every read (with the
# cull and near lists it kept) gives that one's bits, also where the ticks run again add other records and where the store comes back from another line of play or changed places (swapBlocks). The count of records
# listed into the index (WorldStore.listed) is printed with the switch off and on. An entry that carries water written on older records (World's joined water, not landed: its keys are put in by hand) or was listed at
# another planet size is built again, not cut. --negative-control leaves the dropped records on the lists and cuts entries that carry water: the rows must fail.
var fails: int = 0
var rng := RandomNumberGenerator.new()
var pool := NetSnapshot.Pool.new()


func ok(c: bool, w: String) -> void:
	print("  %s  %s" % ["ok  " if c else "FAIL", w])
	if not c:
		fails += 1


## A point within `reach` units of q.
func _point(q: Array, reach: float) -> Array:
	var d := Vector3(q[0], q[1], q[2])
	var t1: Vector3 = d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var t2: Vector3 = d.cross(t1)
	var R: float = WorldStore._R()
	var u: float = rng.randf_range(-reach, reach) / R
	var v: float = rng.randf_range(-reach, reach) / R
	var p: Array = [q[0] + t1.x * u + t2.x * v, q[1] + t1.y * u + t2.y * v, q[2] + t1.z * u + t2.z * v]
	var n: float = sqrt(p[0] * p[0] + p[1] * p[1] + p[2] * p[2])
	return [p[0] / n, p[1] / n, p[2] / n]


## Records are dry unless soak: a rewind that drops a record with water is built anew (its level moves older records'), so the rows that count a cut hold none.
var soak: bool = false


func _crater(S: SimState, p: Array, r: float, sup: int) -> void:
	var water: float = rng.randf_range(-50.0, 50.0) if rng.randf() < 0.2 and soak else WorldStore.DRY
	WorldStore.add(S, p[0], p[1], p[2], r, r * rng.randf_range(0.1, 0.6), 0.2, 1.0, 0, 0, 0.0, 0, sup, 0, water)


## One record of any kind near q (three craters in ten supersede an earlier record).
func _mark(S: SimState, q: Array, spread: float) -> void:
	var p: Array = _point(q, spread)
	var kind: int = rng.randi_range(0, 9)
	var r: float = rng.randf_range(40.0, 320.0)
	if kind <= 3:
		_crater(S, p, r, rng.randi_range(0, S.storeN - 1) if S.storeN > 0 and rng.randf() < 0.3 else -1)
	elif kind == 4:
		WorldStore.addScorch(S, p, r * 0.3, rng.randf_range(2.0, 30.0), 1.0, 0.0, 0)
	elif kind <= 6:
		WorldStore.addTrench(S, p, _point(p, 500.0), rng.randf_range(4.0, 40.0), 8.0, 0.0, 0, 6.0 if kind == 6 else 0.0)
	elif kind == 7:
		WorldStore.addScar(S, p, _point(p, 500.0), rng.randf_range(4.0, 40.0), 12.0, 0.0, 0, 5.0)
	elif kind == 8:
		WorldStore.addCrack(S, p, _point(p, 300.0), 1.0, WorldStore.CRACK_WIDTH, 0.0, 0)
	else:
		WorldStore._push(S, [WorldStore.KIND_HEAP if rng.randf() < 0.5 else WorldStore.KIND_MERGE, p[0], p[1], p[2], r, r * 0.3, 0.2])


## `n` records, the first a crater that supersedes one already there, so that dropping them again has a superseded record to bring back.
func _marks(S: SimState, q: Array, n: int) -> void:
	if n > 0 and S.storeN > 0:
		_crater(S, _point(q, 900.0), 200.0, rng.randi_range(0, S.storeN - 1))
		n -= 1
	for k in range(n):
		_mark(S, q, 900.0)


func _cloud(q: Array, n: int, reach: float) -> PackedFloat64Array:
	var at := PackedFloat64Array()
	for k in range(n):
		at.append_array(PackedFloat64Array(_point(q, reach)))
	return at


## Whether a list holds a record the store no longer has (only --negative-control's lists do): a read of it would run off the store's end.
func _stale(S: SimState) -> bool:
	for lst in WorldStore._index(S).grid.values():
		for k in lst:
			if k >= S.storeN:
				return true
	return false


## Every read of the store at the points `at`: a row a point, then the two batch reads.
func _reads(S: SimState, at: PackedFloat64Array) -> Array:
	var out: Array = []
	if WorldStore.rewindNoCut and _stale(S):
		return out
	for i in range(at.size() / 3):
		var x: float = at[i * 3]
		var y: float = at[i * 3 + 1]
		var z: float = at[i * 3 + 2]
		var row: Array = [WorldStore.heightDelta(S, x, y, z), WorldStore.heightDeltaX(S, x, y, z, 0), WorldStore.parts(S, x, y, z), WorldStore.bowlsAt(S, x, y, z), WorldStore.marksLessCarried(S, x, y, z)]
		row.append_array([WorldStore.crackAt(S, x, y, z), WorldStore.scorchAt(S, x, y, z), WorldStore.trenchAt(S, x, y, z), WorldStore.holeAt(S, x, y, z), WorldStore.rubbleAt(S, x, y, z)])
		row.append_array([WorldStore.waterLevelAt(S, x, y, z), WorldStore.recentImpact(S, x, y, z, 0.8), WorldStore.at(S, x, y, z), WorldStore.overlappingWater(S, [x, y, z], 120.0)])
		out.append(row)
	out.append(WorldStore.bowlsAtBatch(S, at))
	out.append(WorldStore.marksLessCarriedBatch(S, at))
	return out


## [boxes whose list differs, records superseded in one and not the other].
func _lists(a: Dictionary, b: Dictionary) -> Array:
	var boxes: Dictionary = {}
	for key in a.grid:
		boxes[key] = true
	for key in b.grid:
		boxes[key] = true
	var bad: int = 0
	for key in boxes:
		if not a.grid.has(key) or not b.grid.has(key) or a.grid[key] != b.grid[key]:
			bad += 1
	var sup: int = 0
	for k in a.sup:
		if not b.sup.has(k):
			sup += 1
	for k in b.sup:
		if not a.sup.has(k):
			sup += 1
	return [bad, sup]


## The cull and near lists both hold, after the same reads: how many differ (a near list may still hold a superseded record, which a scan passes over, so those are left out).
func _cached(a: Dictionary, b: Dictionary) -> int:
	var bad: int = 0
	for key in a.cull:
		if b.cull.has(key) and a.cull[key].at == b.cull[key].at and (a.cull[key].k != b.cull[key].k or a.cull[key].x != b.cull[key].x or a.cull[key].r2 != b.cull[key].r2):
			bad += 1
	var an: Dictionary = a.get("near", {})
	var bn: Dictionary = b.get("near", {})
	for key in an:
		if not bn.has(key) or an[key][0] != bn[key][0]:
			continue
		var x: Array = Array(an[key][1]).filter(func(k) -> bool: return not a.sup.has(k))
		var y: Array = Array(bn[key][1]).filter(func(k) -> bool: return not b.sup.has(k))
		if x != y:
			bad += 1
	return bad


## The index as it stands against one built from nothing for the same store: [boxes, superseded, reads and kept lists] that differ. The reads run only where the lists agree (a list with a dropped record on it
## points past the store's end).
func _fresh(S: SimState, at: PackedFloat64Array) -> Array:
	var id: int = S.get_instance_id()
	var kept: Dictionary = WorldStore._index(S)
	WorldStore._ix.erase(id)
	var built: Dictionary = WorldStore._index(S)
	var out: Array = _lists(kept, built)
	var bad: int = -1
	if out == [0, 0]:
		var want: Array = _reads(S, at)
		WorldStore._ix[id] = kept
		var got: Array = _reads(S, at)
		bad = _cached(kept, built)
		for i in range(want.size()):
			if got[i] != want[i]:
				bad += 1
	WorldStore._ix[id] = kept
	out.append(bad)
	return out


func _sum(total: Array, got: Array) -> void:
	for i in range(3):
		total[i] += absi(got[i])


## A record's water level as an entry has it: the one that came later, where World's joined water has written one (eff), or the record's own.
func _level(S: SimState, ent: Dictionary, k: int) -> float:
	var e = ent.get("eff", {}).get(k)
	return float(S.store[k * WorldStore.STRIDE + WorldStore.O_WATER]) if e == null else float(e[0])


## Records whose water level the index as it stands gives otherwise than one built from nothing.
func _levels(S: SimState) -> int:
	var id: int = S.get_instance_id()
	var kept: Dictionary = WorldStore._index(S)
	WorldStore._ix.erase(id)
	var built: Dictionary = WorldStore._index(S)
	WorldStore._ix[id] = kept
	var bad: int = 0
	for k in range(S.storeN):
		if _level(S, kept, k) != _level(S, built, k):
			bad += 1
	return bad


## Records listed by the next read of the index.
func _listed(S: SimState) -> int:
	var was: int = WorldStore.listed
	WorldStore._index(S)
	return WorldStore.listed - was


## Records the sim's ticks and reads would list over one rollback of `dropped` records: [restore then read, restore then the ticks run again add as many then read].
func _figures(S: SimState, q: Array, dropped: int) -> Array:
	WorldStore._index(S)
	var save: NetSnapshot = NetSnapshot.take(S, pool)
	_marks(S, q, dropped)
	WorldStore._index(S)
	NetSnapshot.restore(S, save, pool)
	var a: int = _listed(S)
	_marks(S, q, dropped)
	WorldStore._index(S)
	NetSnapshot.restore(S, save, pool)
	var was: int = WorldStore.listed
	_marks(S, q, dropped)
	WorldStore._index(S)
	var b: int = WorldStore.listed - was
	NetSnapshot.restore(S, save, pool)
	WorldStore._index(S)
	return [a, b]


func _rows() -> void:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 77, {"p1": false, "p2": false}, {"intro": false, "horde": false, "planet": 7, "touch": 3, "planetGen": 3})
	for t in range(5):
		SimCore.step(S)
	WorldStore.rewindCut = true
	var b0: int = S.bDir.size() / 6
	var q: Array = [S.bDir[b0 * 3], S.bDir[b0 * 3 + 1], S.bDir[b0 * 3 + 2]]
	var empty: NetSnapshot = NetSnapshot.take(S, pool)
	var at0: int = S.storeN
	while S.storeN < 600:
		_mark(S, q, 1400.0)
	var at: PackedFloat64Array = _cloud(q, 80, 1400.0)
	_reads(S, at)

	# 1. save, more records, restore
	var total: Array = [0, 0, 0]
	var back: int = 0
	var keptCull: int = 0
	var keptNear: int = 0
	var listed: int = 0
	for n in [1, 2, 3, 8, 20, 60, 1, 5, 150, 12]:
		var save: NetSnapshot = NetSnapshot.take(S, pool)
		_marks(S, q, n)
		_reads(S, at)   # the cull and near lists take the new records in
		var supWas: int = WorldStore._index(S).sup.size()
		NetSnapshot.restore(S, save, pool)
		listed += _listed(S)
		var ent: Dictionary = WorldStore._index(S)
		back += supWas - ent.sup.size()
		keptCull += ent.cull.size()
		keptNear += ent.get("near", {}).size()
		_sum(total, _fresh(S, at))
		_marks(S, q, rng.randi_range(0, 6))   # play goes on, so the next save is another one
		_reads(S, at)
	ok(total == [0, 0, 0], "10 saves and restores (1 to 150 records dropped): as a fresh index (boxes differ %d, superseded %d, reads and kept lists %d)" % [total[0], total[1], total[2]])
	ok(back > 0 and keptCull > 0 and keptNear > 0 and listed == 0, "not vacuous: %d superseded records came back, %d cull and %d near lists kept, %d records listed" % [back, keptCull, keptNear, listed])

	# 3. the ticks run again add other records, with no read between
	var save3: NetSnapshot = NetSnapshot.take(S, pool)
	var m3: int = S.storeN
	_marks(S, q, 10)
	_reads(S, at)
	total = [0, 0, 0]
	var counts: Array = []
	for n in [10, 3, 25, 1]:
		NetSnapshot.restore(S, save3, pool)
		var was: int = WorldStore.listed
		_marks(S, q, n)
		WorldStore._index(S)
		counts.append(WorldStore.listed - was)
		_sum(total, _fresh(S, at))
	ok(total == [0, 0, 0] and counts == [10, 3, 25, 1], "10, 3, 25 and 1 other records after a restore: as a fresh index (%d, %d, %d), records listed %s" % [total[0], total[1], total[2], str(counts)])
	# a save from another line of play: the first records are not the index's, so every record is listed again
	var far: NetSnapshot = NetSnapshot.take(S, pool)
	var farN: int = S.storeN
	total = [0, 0, 0]
	var whole: Array = []
	var want: Array = []
	for n in [40, 0]:
		NetSnapshot.restore(S, save3, pool)
		_marks(S, q, n if n > 0 else 2)
		_reads(S, at)
		NetSnapshot.restore(S, far, pool)
		whole.append(_listed(S))
		want.append(farN)
		_sum(total, _fresh(S, at))
	ok(total == [0, 0, 0] and whole == want, "a restore to another line, longer and shorter than it: as a fresh index (%d, %d, %d), records listed %s of %d" % [total[0], total[1], total[2], str(whole), farN])
	# two blocks change places (swapBlocks), then a restore
	NetSnapshot.restore(S, save3, pool)
	WorldStore.swapBlocks(S, m3 - 30)
	_reads(S, at)
	var swapped: NetSnapshot = NetSnapshot.take(S, pool)
	_marks(S, q, 9)
	_reads(S, at)
	NetSnapshot.restore(S, swapped, pool)
	var a: int = _listed(S)
	total = [0, 0, 0]
	_sum(total, _fresh(S, at))
	NetSnapshot.restore(S, save3, pool)
	var b: int = _listed(S)
	_sum(total, _fresh(S, at))
	ok(total == [0, 0, 0] and a == 0 and b == m3, "swapped blocks, saved and restored (%d listed), then back to before the swap (%d listed of %d): as a fresh index (%d, %d, %d)" % [a, b, m3, total[0], total[1], total[2]])
	# water written on older records, then a restore: built again where the entry carries a later level (eff) or a dropped record held water (moved), cut where only kept records did
	# real water among the dropped records: the water's tables are taken back with them. Same as a fresh index, bit for bit
	soak = true
	var fell0: int = WorldStore.rebuilt
	var held: int = 0
	var listedW: int = 0
	var off: int = 0
	var tables: int = 0
	for drop in [1, 8, 48]:
		var saveW: NetSnapshot = NetSnapshot.take(S, pool)
		var mW: int = S.storeN
		var wet: int = 0
		while wet < drop:
			_mark(S, q, 1400.0)
			if S.store[(S.storeN - 1) * WorldStore.STRIDE + WorldStore.O_WATER] > WorldStore.DRY * 0.5:
				wet += 1
		_reads(S, at)
		held = WorldStore._index(S).get("eff", {}).size()
		var ew: Dictionary = WorldStore._index(S)
		print("  note: %d wet dropped: %d writes in the log, it reaches back to record %d, the rollback goes to %d" % [drop, ew.undo.size(), ew.floor, mW])
		NetSnapshot.restore(S, saveW, pool)
		listedW += _listed(S)
		off += _levels(S)
		var id: int = S.get_instance_id()
		var kept: Dictionary = WorldStore._index(S)
		WorldStore._ix.erase(id)
		var built: Dictionary = WorldStore._index(S)
		for key in ["eff", "moved", "noted", "moves", "until"]:
			if kept[key] != built[key]:
				tables += 1
		WorldStore._ix[id] = kept
	var fell: int = WorldStore.rebuilt - fell0
	ok(held > 0 and listedW == 0 and off == 0 and tables == 0 and fell == 0, "water on real dropped records (1, 8 and 48 wet; %d levels held): taken back (%d listed again), levels as a fresh index's (%d differ), %d tables differ, built from nothing %d times" % [held, listedW, off, tables, fell])
	var cap: int = WorldStore.undoCap
	WorldStore.undoCap = 64
	var saveC: NetSnapshot = NetSnapshot.take(S, pool)
	var mC: int = S.storeN
	var wetC: int = 0
	while wetC < 48:
		_mark(S, q, 1400.0)
		if S.store[(S.storeN - 1) * WorldStore.STRIDE + WorldStore.O_WATER] > WorldStore.DRY * 0.5:
			wetC += 1
	_reads(S, at)
	var long: int = WorldStore._index(S).undo.size()
	NetSnapshot.restore(S, saveC, pool)
	var before: int = WorldStore.rebuilt
	var listedC: int = _listed(S)
	ok(long <= 64 and WorldStore.rebuilt == before + 1 and listedC == mC and _levels(S) == 0 and S.storeN == mC, "a log held to 64 writes (%d in it): a rollback further back than it reaches is built from nothing (%d times), same levels" % [long, WorldStore.rebuilt - before])
	WorldStore.undoCap = cap
	print("  note: the whole check took an index back %d times and built one over another %d times" % [WorldStore.rewound, WorldStore.rebuilt])
	soak = false
	# another planet size: a record's boxes follow it, so the entry is built again, both a current one and one a restore would have cut
	var nc: int = SimConst.PLANET_NC
	var save5: NetSnapshot = NetSnapshot.take(S, pool)
	var m5: int = S.storeN
	_marks(S, q, 5)
	WorldStore._index(S)
	var n5: int = S.storeN
	SimConst.PLANET_NC = nc * 2
	var sized: Array = [_listed(S)]
	SimConst.PLANET_NC = nc
	NetSnapshot.restore(S, save5, pool)
	sized.append(_listed(S))
	ok(sized == [n5, m5], "another planet size: built again, records listed %s of %d and %d" % [str(sized), n5, m5])
	# back to the match's first save
	NetSnapshot.restore(S, empty, pool)
	total = [0, 0, 0]
	_sum(total, _fresh(S, at))
	ok(total == [0, 0, 0] and S.storeN == at0, "back to the first save (%d records): as a fresh index (%d, %d, %d)" % [S.storeN, total[0], total[1], total[2]])

	# 2. records listed, the switch off and on
	while S.storeN < 600:
		_mark(S, q, 1400.0)
	_reads(S, at)
	for on in [false, true]:
		WorldStore.rewindCut = on
		WorldStore._ix.erase(S.get_instance_id())
		var m: int = S.storeN
		var f: Array = _figures(S, q, 12)
		var sum: Array = [0, 0]
		var was: int = WorldStore.listed
		for r in range(20):
			var save: NetSnapshot = NetSnapshot.take(S, pool)
			_marks(S, q, 8)
			WorldStore._index(S)
			NetSnapshot.restore(S, save, pool)
			_marks(S, q, 8)
			WorldStore._index(S)
			NetSnapshot.restore(S, save, pool)
			WorldStore._index(S)
		var loop: int = WorldStore.listed - was
		var word: String = "switch on " if on else "switch off"
		print("  count %s, %d records, 12 dropped: listed after restore and read %d, after restore, 12 run again and read %d; over 20 such rollbacks of 8 records, %d" % [word, m, f[0], f[1], loop])
		if on:
			ok(f[0] == 0 and f[1] <= 12 and loop <= 20 * 16, "switch on, a rollback lists only the records run again")
		else:
			ok(f[0] == m and f[1] == m + 12 and loop >= 20 * 2 * m, "switch off, a rollback lists the whole store (the figure the switch is for)")
	SimCore.dispose(S)
	pool.clear()


## A level floor held (globe.flattenHeld) asks each crater record's hill ring once and keeps it by the record's index. A rewind that drops the record must drop the ring: another hole takes the index.
func _rings() -> void:
	var held: bool = WorldCraters.globeFlattenHeld()
	var cut: bool = WorldCraters.globeCutOnly()
	WorldCraters.setCutOnly(true)
	WorldCraters.setFlattenHeld(true)
	WorldStore.rewindCut = true
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 77, {"p1": false, "p2": false}, {"intro": false, "horde": false, "planet": 7, "touch": 3, "planetGen": 3})
	var hill: float = 0.0
	var rise: float = 0.0
	for i in range(int(SimConst.W / 320.0)):
		var x: float = float(i) * 320.0
		var r: float = WorldTerrain.groundY(S, x) - maxf(WorldTerrain.groundY(S, SimWrap.wrap(x + 700.0)), 0.0)
		if r > rise and not WorldTerrain.seaAt(S, x):
			rise = r
			hill = x
	var save: NetSnapshot = NetSnapshot.take(S, pool)
	WorldCrater.dig(S, hill, 30.0, S.fighters[0], "impact", 0.0, 1.0, false)
	_round_hole(S, hill)
	var stale: Dictionary = (WorldStore._index(S).get("hr", {}) as Dictionary).duplicate()
	NetSnapshot.restore(S, save, pool)
	var other: float = SimWrap.wrap(hill + 700.0)
	WorldCrater.dig(S, other, 30.0, S.fighters[0], "impact", 0.0, 1.0, false)
	var after: PackedFloat64Array = _round_hole(S, other)
	var ent: Dictionary = WorldStore._index(S)
	ent.erase("hr")
	ent.erase("fc")
	var fresh: PackedFloat64Array = _round_hole(S, other)
	ent["hr"] = stale.duplicate()
	var left: PackedFloat64Array = _round_hole(S, other)
	var apart: float = 0.0
	for q in range(fresh.size()):
		apart = maxf(apart, absf(left[q] - fresh[q]))
	if stale.is_empty() or apart == 0.0:
		ok(false, "no stage: a dropped record's hill ring changes nothing here (hill at x %.0f, %.0f units over the slope, %d rings held, %.3f apart)" % [hill, rise, stale.size(), apart])
	else:
		ok(after == fresh, "after a rewind, a new hole with a dropped one's index reads as with a fresh index (hill at x %.0f, %.0f units)" % [hill, rise])
		ok(left != fresh, "control: with the dropped rings left standing the heights differ, by %.3f units at most" % apart)
	ent.erase("hr")
	SimCore.dispose(S)
	WorldCraters.setFlattenHeld(held)
	WorldCraters.setCutOnly(cut)


func _round_hole(S: SimState, x: float) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	for j in range(-40, 41):
		SimField.pointAt(S, SimWrap.wrap(x + float(j) * 20.0))
		out.append_array(WorldStore.partsX(S, SimField.ox, SimField.oy, SimField.oz, -1))
	return out


func _initialize() -> void:
	rng.seed = 11
	WorldStore.rewindNoCut = "--negative-control" in OS.get_cmdline_user_args()
	WorldStore.rewindBlindWater = WorldStore.rewindNoCut
	WorldClimate.useGen(3)
	var wasRewind: bool = WorldStore.rewindCut
	_rows()
	_rings()
	WorldStore.rewindCut = wasRewind
	print("STORE REWIND: %d check(s) failed" % fails)
	end_check(1 if fails > 0 else 0)
