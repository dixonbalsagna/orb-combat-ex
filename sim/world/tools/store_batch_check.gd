extends "res://sim/world/tools/check_base.gd"
# The store's culled and batch reads against the whole scan of the box (the camera-turn frame drops, 2026-12-20; docs/world/store-batch.md). From the repo root:
#   godot --headless --path . --script res://sim/world/tools/store_batch_check.gd -- [--negative-control]
# A scan now reads in full only the records that can reach its point (WorldStore._pick), and marksLessCarriedBatch and bowlsAtBatch read many points at once. On planet 7, on ground crowded with every kind of record
# that adds height (lips and superseded ones with them) in the middle of a city, the sim's own read (heightDelta, heightDeltaX), parts, bowlsAt, marksLessCarried and both batch reads give the bits of the whole scan
# (noCull and noNear): at random points and along turning lines, with the level floors off, on and only cutting, while the store grows, after a rollback that puts other records in the same places, and after a swap
# of two blocks. --negative-control drops the last record of every cull: the rows must fail. The timings printed are for reading, not a row: they follow the machine.
var fails: int = 0
var rng := RandomNumberGenerator.new()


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


func _mark(S: SimState, q: Array, spread: float) -> void:
	var p: Array = _point(q, spread)
	var kind: int = rng.randi_range(0, 9)
	var r: float = rng.randf_range(40.0, 320.0)
	if kind <= 3:
		var sup: int = rng.randi_range(0, S.storeN - 1) if S.storeN > 0 and rng.randf() < 0.3 else -1
		WorldStore.add(S, p[0], p[1], p[2], r, r * rng.randf_range(0.1, 0.6), 0.2, 1.0, 0, 0, 0.0, 0, sup)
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


func _whole(on: bool) -> void:
	WorldStore.noCull = on
	WorldStore.noNear = on


## Every read at the points `at`, one after another: [heightDelta, heightDeltaX without record 0, parts (5), bowlsAt, marksLessCarried, fellBack] a point.
func _singles(S: SimState, at: PackedFloat64Array) -> Array:
	var out: Array = []
	for i in range(at.size() / 3):
		var x: float = at[i * 3]
		var y: float = at[i * 3 + 1]
		var z: float = at[i * 3 + 2]
		var row: Array = [WorldStore.heightDelta(S, x, y, z), WorldStore.heightDeltaX(S, x, y, z, 0)]
		row.append_array(Array(WorldStore.parts(S, x, y, z)))
		row.append(WorldStore.bowlsAt(S, x, y, z))
		row.append(WorldStore.marksLessCarried(S, x, y, z))
		row.append(WorldStore.fellBack)
		out.append(row)
	return out


## [points where a culled single read differs from the whole scan, points where a batch read differs from the whole scan's single].
func _compare(S: SimState, at: PackedFloat64Array) -> Array:
	_whole(true)
	var want: Array = _singles(S, at)
	_whole(false)
	var got: Array = _singles(S, at)
	var bowls: PackedFloat64Array = WorldStore.bowlsAtBatch(S, at)
	var marks: PackedFloat64Array = WorldStore.marksLessCarriedBatch(S, at)
	var bad: int = 0
	var badB: int = 0
	for i in range(at.size() / 3):
		if got[i] != want[i]:
			bad += 1
		if bowls[i] != want[i][7] or marks[i] != want[i][8]:
			badB += 1
	return [bad, badB]


func _cloud(q: Array, n: int, reach: float) -> PackedFloat64Array:
	var at := PackedFloat64Array()
	for k in range(n):
		at.append_array(PackedFloat64Array(_point(q, reach)))
	return at


## A sight line's 62 points through q, turned `turn` radians about it.
func _line(q: Array, turn: float) -> PackedFloat64Array:
	var c := Vector3(q[0], q[1], q[2])
	var h: Vector3 = c.cross(Vector3.UP if absf(c.y) < 0.9 else Vector3.RIGHT).normalized()
	var R: float = WorldStore._R()
	var at := PackedFloat64Array()
	for k in range(62):
		var a: float = lerpf(-3500.0, 3500.0, float(k) / 61.0) / R
		var ct: float = cos(turn)
		var st: float = sin(turn)
		var hd: Vector3 = h * ct + c.cross(h) * st
		var p: Vector3 = c * cos(a) + hd * sin(a)
		at.append(p.x)
		at.append(p.y)
		at.append(p.z)
	return at


func _add_rows(sums: Array, got: Array) -> void:
	sums[0] += got[0]
	sums[1] += got[1]


## The middle of the thickest of the buildings: the planet point of the building with the most others within 3,000 units.
func _city(S: SimState) -> Array:
	var best: int = 0
	var bestN: int = -1
	var chord: float = 3000.0 / WorldStore._R()
	var n: int = S.bDir.size() / 3
	for i in range(0, n, 7):
		var m: int = 0
		for j in range(n):
			var dx: float = S.bDir[i * 3] - S.bDir[j * 3]
			var dy: float = S.bDir[i * 3 + 1] - S.bDir[j * 3 + 1]
			var dz: float = S.bDir[i * 3 + 2] - S.bDir[j * 3 + 2]
			if dx * dx + dy * dy + dz * dz < chord * chord:
				m += 1
		if m > bestN:
			bestN = m
			best = i
	print("  the city: %d buildings within 3,000 units" % bestN)
	return [S.bDir[best * 3], S.bDir[best * 3 + 1], S.bDir[best * 3 + 2]]


## Mean microseconds a point over 30 turning lines: [the whole scan, a single read, the batch] for marksLessCarried, [the whole scan, now] for heightDelta.
func _time(S: SimState, q: Array) -> void:
	var us := PackedFloat64Array()
	us.resize(5)
	for f in range(30):
		var at: PackedFloat64Array = _line(q, float(f) * 0.035)
		for v in range(5):
			_whole(v == 0 or v == 3)
			var t0: int = Time.get_ticks_usec()
			if v == 2:
				WorldStore.marksLessCarriedBatch(S, at)
			else:
				for i in range(62):
					if v < 2:
						WorldStore.marksLessCarried(S, at[i * 3], at[i * 3 + 1], at[i * 3 + 2])
					else:
						WorldStore.heightDelta(S, at[i * 3], at[i * 3 + 1], at[i * 3 + 2])
			us[v] += float(Time.get_ticks_usec() - t0)
	_whole(false)
	for v in range(5):
		us[v] /= 30.0 * 62.0
	var ent: Dictionary = WorldStore._index(S)
	var most: int = 0
	for l in ent.grid.values():
		most = maxi(most, (l as PackedInt32Array).size())
	print("  time  %4d records (%d in the fullest box), us a point on a turning line: marksLessCarried whole scan %.1f, single %.1f, batch %.1f; heightDelta whole scan %.1f, now %.1f" % [S.storeN, most, us[0], us[1], us[2], us[3], us[4]])


func _initialize() -> void:
	rng.seed = 5
	WorldStore.cullShort = "--negative-control" in OS.get_cmdline_user_args()
	WorldClimate.useGen(3)
	var wasCut: bool = WorldCraters.globeCutOnly()
	var wasFlat: bool = WorldCraters.globeFlatten()
	for mode in ["level floors off", "level floors on", "floors only cutting"]:
		var S := SimCore.createSim()
		SimCore.newMatch(S, 77, {"p1": false, "p2": false}, {"intro": false, "horde": false, "planet": 7, "touch": 3, "planetGen": 3})
		for t in range(5):
			SimCore.step(S)
		WorldCraters.setFlatten(mode != "level floors off")
		WorldCraters.setCutOnly(mode == "floors only cutting")
		var q: Array = _city(S)
		var grown: Array = [0, 0]
		for k in range(300):
			_mark(S, q, 1400.0)
			if k % 3 == 0:
				_add_rows(grown, _compare(S, _cloud(q, 6, 1800.0)))
		ok(grown[0] == 0 and grown[1] == 0, "%s: 600 points read while the store grew to %d records, the whole scan's bits (single reads differ at %d, batch at %d)" % [mode, S.storeN, grown[0], grown[1]])
		var w: Array = _compare(S, _cloud(q, 1500, 2500.0))
		ok(w[0] == 0 and w[1] == 0, "%s: 1,500 random points (single reads differ at %d, batch at %d)" % [mode, w[0], w[1]])
		var lines: Array = [0, 0]
		for f in range(12):
			_add_rows(lines, _compare(S, _line(q, float(f) * 0.05)))
		ok(lines[0] == 0 and lines[1] == 0, "%s: 12 turning lines of 62 points (single reads differ at %d, batch at %d)" % [mode, lines[0], lines[1]])
		var reached: int = 0
		var cloud: PackedFloat64Array = _cloud(q, 1500, 1500.0)
		var m: PackedFloat64Array = WorldStore.marksLessCarriedBatch(S, cloud)
		for i in range(m.size()):
			if m[i] != 0.0:
				reached += 1
		ok(reached > 500, "%s: not vacuous, marks reach %d of 1,500 points" % [mode, reached])
		var keep: PackedFloat64Array = S.store.slice(0, 100 * WorldStore.STRIDE)
		var h: int = 0
		for k in range(100):
			h = WorldStore._fold(h, Array(keep.slice(k * WorldStore.STRIDE, (k + 1) * WorldStore.STRIDE)))
		S.store = keep
		S.storeN = 100
		S.storeHash = h
		for k in range(150):
			_mark(S, q, 900.0)
		w = _compare(S, _cloud(q, 1000, 1500.0))
		ok(w[0] == 0 and w[1] == 0, "%s: after a rollback to 100 records and 150 others (single reads differ at %d, batch at %d)" % [mode, w[0], w[1]])
		WorldStore.swapBlocks(S, 90)
		w = _compare(S, _cloud(q, 1000, 1500.0))
		ok(w[0] == 0 and w[1] == 0, "%s: after two blocks of records changed places (single reads differ at %d, batch at %d)" % [mode, w[0], w[1]])
		if mode == "floors only cutting":
			_time(S, q)
			while S.storeN < 700:
				_mark(S, q, 1400.0)
			_time(S, q)
		SimCore.dispose(S)
	WorldCraters.setFlatten(wasFlat)
	WorldCraters.setCutOnly(wasCut)
	var E := SimCore.createSim()
	SimCore.newMatch(E, 77, {"p1": false, "p2": false}, {"intro": false, "horde": false, "planet": 7, "touch": 3, "planetGen": 3})
	E.store.clear()
	E.storeN = 0
	E.storeHash = 0
	var z: Array = _compare(E, _cloud([0.0, 0.0, 1.0], 50, 500.0))
	ok(z[0] == 0 and z[1] == 0, "an empty store: the batch reads are the single reads")
	SimCore.dispose(E)
	print("STORE BATCH: %d check(s) failed" % fails)
	end_check(1 if fails > 0 else 0)
