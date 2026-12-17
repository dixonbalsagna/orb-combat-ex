extends "res://sim/world/tools/check_base.gd"
# More rows for store_near_check (World; docs/world/pending/store-near-rows/): what the picture's short lists must also keep to the bit. From the repo root, with line-marks' store-near.patch applied:
#   godot --headless --path . --script res://sim/world/tools/store_near_rows_check.gd -- [--negative-control]
# Rows: (1) all three planet sizes; (2) points on and either side of the short lists' and the grid's box planes, round the axes; (3) reaches larger than the grid box, a trench of several boxes; (4) the edge of every kind's
# reach, a trench's lip out to 1.6 half widths; (5) a record superseded after the lists were built, also one whose superseder does not cover its boxes; (6) partsX with a record skipped; (7) a rollback to the same
# count with other records; (8) a dense cluster of overlapping bowls with the level floors on; (9) marksLessCarried's one pass equals the two scans it replaced (rebuilt here from noGuard and parts).
# --negative-control: a short list loses its last record: the rows must fail.
var fails: int = 0
var rng := RandomNumberGenerator.new()


func ok(c: bool, w: String) -> void:
	print("  %s  %s" % ["ok  " if c else "FAIL", w])
	if not c:
		fails += 1


func _unit(p: Array) -> Array:
	var n: float = sqrt(p[0] * p[0] + p[1] * p[1] + p[2] * p[2])
	return [p[0] / n, p[1] / n, p[2] / n]


## A unit direction within `reach` units of q (a random point of a square round it).
func _point(q: Array, reach: float) -> Array:
	var d := Vector3(q[0], q[1], q[2])
	var t1: Vector3 = d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
	var t2: Vector3 = d.cross(t1)
	var R: float = WorldStore._R()
	var u: float = rng.randf_range(-reach, reach) / R
	var v: float = rng.randf_range(-reach, reach) / R
	return _unit([q[0] + t1.x * u + t2.x * v, q[1] + t1.y * u + t2.y * v, q[2] + t1.z * u + t2.z * v])


func _match(size: String, flat: bool) -> SimState:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 77, {"p1": false, "p2": false}, {"intro": false, "horde": false, "planet": 7, "touch": 3, "planetGen": 3, "planetSize": size})
	for t in range(3):
		SimCore.step(S)
	WorldCraters.setFlatten(flat)
	return S


func _origin(S: SimState) -> Array:
	SimField.pointAt(S, S.fighters[0].x)
	return [SimField.ox, SimField.oy, SimField.oz]


## One mark of kind 0 to 9 (as store_near_check's mix): craters (some superseding), scorch, trenches (some with a lip), a scar, a crack, heaps and merged marks.
func _mark(S: SimState, q: Array, spread: float, rmax: float, kind: int = -1) -> void:
	var p: Array = _point(q, spread)
	if kind < 0:
		kind = rng.randi_range(0, 9)
	var r: float = rng.randf_range(40.0, rmax)
	if kind <= 3:
		var sup: int = rng.randi_range(0, S.storeN - 1) if S.storeN > 0 and rng.randf() < 0.3 else -1
		WorldStore.add(S, p[0], p[1], p[2], r, r * rng.randf_range(0.1, 0.6), 0.2, 1.0, 0, 0, 0.0, 0, sup)
	elif kind == 4:
		WorldStore.addScorch(S, p, r * 0.3, rng.randf_range(2.0, 30.0), 1.0, 0.0, 0)
	elif kind <= 6:
		WorldStore.addTrench(S, p, _point(p, rmax * 2.0), rng.randf_range(4.0, 40.0), rng.randf_range(8.0, 60.0), 0.0, 0, 6.0 if kind == 6 else 0.0)
	elif kind == 7:
		WorldStore.addScar(S, p, _point(p, rmax * 2.0), rng.randf_range(4.0, 40.0), 12.0, 0.0, 0, 5.0)
	elif kind == 8:
		WorldStore.addCrack(S, p, _point(p, 300.0), 1.0, WorldStore.CRACK_WIDTH, 0.0, 0)
	else:
		WorldStore._push(S, [WorldStore.KIND_HEAP if rng.randf() < 0.5 else WorldStore.KIND_MERGE, p[0], p[1], p[2], r, r * 0.3, 0.2])


## The picture's reads of one point, the short lists on or off.
func _read(S: SimState, p: Array, near: bool, skip: int = -1) -> Array:
	WorldStore.noNear = not near
	var out: Array = [WorldStore.bowlsAt(S, p[0], p[1], p[2]), WorldStore.marksLessCarried(S, p[0], p[1], p[2]), WorldStore.fellBack]
	out.append_array(Array(WorldStore.partsX(S, p[0], p[1], p[2], skip)))
	WorldStore.noNear = false
	return out


## How many of `pts` read differently with the lists on and off.
func _differ(S: SimState, pts: Array, skip: int = -1) -> int:
	var bad: int = 0
	for p in pts:
		if _read(S, p, true, skip) != _read(S, p, false, skip):
			bad += 1
	return bad


func _points(q: Array, reach: float, n: int) -> Array:
	var out: Array = []
	for i in range(n):
		out.append(_point(q, reach))
	return out


## The old marksLessCarried, exactly as it was: the peek scan of the whole box with the guard off (so the new code stops at the peek), the guard tested on its sum, and the whole read where the guard fires.
func _oldMarksLessCarried(S: SimState, p: Array) -> float:
	WorldStore.noGuard = true
	var sum: float = WorldStore._scan(S, p[0], p[1], p[2], -1, true, true, false)
	WorldStore.noGuard = false
	var groove: float = WorldStore._pg
	var lip: float = WorldStore._pl
	var bowls: float = WorldStore._pb
	if WorldStore._lw > 0.0:
		if groove < 0.0 or sum + lip > WorldCraters.globeCeil() or sum + lip < WorldCraters.globeFloor():
			sum = WorldStore._scan(S, p[0], p[1], p[2], -1, true, false, false)
			groove = WorldStore._pg
			lip = WorldStore._pl
			bowls = WorldStore._pb
	return WorldStore.combine(sum, groove, lip, WorldStore._pf) - (sum - bowls)


func _initialize() -> void:
	rng.seed = 11
	WorldStore.nearShort = "--negative-control" in OS.get_cmdline_user_args()
	WorldClimate.useGen(3)

	print("planet sizes")
	for size in ["small", "medium", "big"]:
		var S: SimState = _match(size, true)
		var q: Array = _origin(S)
		for k in range(260):
			_mark(S, q, 900.0, 320.0)
		var bad: int = _differ(S, _points(q, 1500.0, 2500))
		ok(bad == 0, "%s planet (R %.0f): the same bits at 2,500 points over %d records (%d differ)" % [size, WorldStore._R(), S.storeN, bad])
		SimCore.dispose(S)

	var S: SimState = _match("medium", true)
	var q: Array = _origin(S)
	for k in range(300):
		_mark(S, q, 900.0, 320.0)
	var R: float = WorldStore._R()

	print("box planes")
	var pts: Array = []
	for plane in [WorldStore.NEAR, WorldStore.BOX]:
		for axis in range(3):
			var c: float = roundf(q[axis] * R / plane) * plane   # the plane of this spacing nearest the marks
			for eps in [0.0, 1.0e-9, -1.0e-9, 1.0e-6, -1.0e-6, 0.01, -0.01]:
				for i in range(24):
					var v: Array = _point(q, 800.0)
					var a: float = (c + eps) / R
					var b1: int = (axis + 1) % 3
					var b2: int = (axis + 2) % 3
					var rest: float = 1.0 - a * a - v[b1] * v[b1]
					if rest <= 0.0:
						continue
					var w: Array = [0.0, 0.0, 0.0]
					w[axis] = a
					w[b1] = v[b1]
					w[b2] = sqrt(rest) * (1.0 if q[b2] >= 0.0 else -1.0)
					pts.append(w)
	var bad: int = _differ(S, pts)
	ok(pts.size() > 800 and bad == 0, "on and either side of the short lists' and the grid's box planes: the same bits at %d points (%d differ)" % [pts.size(), bad])

	print("big reaches")
	var S2: SimState = _match("medium", true)
	var q2: Array = _origin(S2)
	for k in range(14):
		_mark(S2, q2, 600.0, 120.0, 0)   # filler craters, so the boxes' lists are long
	for rr in [1500.0, 3000.0, 6000.0]:
		var p: Array = _point(q2, 1500.0)
		WorldStore.add(S2, p[0], p[1], p[2], rr, rr * 0.3, 0.2, 1.0, 0, 0, 0.0, 0, -1)
		WorldStore.addScorch(S2, p, rr * 0.5, 20.0, 1.0, 0.0, 0)
		WorldStore.addTrench(S2, p, _point(p, 6000.0), 30.0, 80.0, 0.0, 0, 6.0)
		WorldStore._push(S2, [WorldStore.KIND_HEAP, p[0], p[1], p[2], rr * 0.4, rr * 0.1, 0.0])
	bad = _differ(S2, _points(q2, 14000.0, 900))
	ok(bad == 0, "craters of 1,500 to 6,000 units, scorches, a trench of 6,000 units with a lip, heaps: the same bits at 900 points over 14,000 units (%d differ)" % bad)
	SimCore.dispose(S2)

	print("the edge of each reach")
	var edge_bad: int = 0
	var edge_n: int = 0
	for kind in ["crater", "merge", "scorch", "heap", "trench", "lip"]:
		var S3: SimState = _match("medium", false)
		var q3: Array = _origin(S3)
		for k in range(12):
			_mark(S3, q3, 250.0, 60.0, 0)   # filler craters in the same grid box
		var p: Array = _point(q3, 100.0)
		var reach: float = 300.0
		var hw: float = 50.0
		var e: Array = _unit([p[0] + 0.0, p[1] + 0.0, p[2] + 0.0])
		if kind == "crater":
			WorldStore.add(S3, p[0], p[1], p[2], reach / 2.0, 40.0, 0.2, 1.0, 0, 0, 0.0, 0, -1)
		elif kind == "merge":
			WorldStore._push(S3, [WorldStore.KIND_MERGE, p[0], p[1], p[2], reach / 2.0, 40.0, 0.2])
		elif kind == "scorch":
			WorldStore.addScorch(S3, p, reach, 30.0, 1.0, 0.0, 0)
		elif kind == "heap":
			WorldStore._push(S3, [WorldStore.KIND_HEAP, p[0], p[1], p[2], reach, 40.0, 0.0])
		else:
			var b: Array = _point(p, 400.0)
			WorldStore.addTrench(S3, p, b, 30.0, hw, 0.0, 0, 8.0 if kind == "lip" else 0.0)
		var cpts: Array = []
		var base: float = (hw * 1.6) if (kind == "trench" or kind == "lip") else reach
		for f in [0.5, 0.9, 0.99, 0.999, 0.9999, 1.0, 1.0001, 1.001, 1.01, 1.05, 1.2, 1.5, 1.55, 1.59, 1.6, 1.61, 1.7, 2.0, 2.01]:
			for i in range(12):
				var dir: Array = _point(p, 1.0)   # (a random direction for the offset below)
				var d: float = base * f
				var off := Vector3(dir[0] - p[0], dir[1] - p[1], dir[2] - p[2]).normalized()
				var cp: Array = _unit([p[0] + off.x * d / R, p[1] + off.y * d / R, p[2] + off.z * d / R])
				cpts.append(cp)
		var bad2: int = _differ(S3, cpts)
		edge_bad += bad2
		edge_n += cpts.size()
		SimCore.dispose(S3)
	ok(edge_bad == 0, "a point at 0.5 to 2 times the reach of a crater, a merged mark, a scorch, a heap, a trench and a lip (to 1.6 half widths): the same bits at %d points (%d differ)" % [edge_n, edge_bad])

	print("superseded after the lists were built")
	var S4: SimState = _match("medium", true)
	var q4: Array = _origin(S4)
	for k in range(14):
		_mark(S4, q4, 500.0, 120.0, 0)
	var p4: Array = _point(q4, 100.0)
	var a: int = WorldStore.add(S4, p4[0], p4[1], p4[2], 300.0, 90.0, 0.2, 1.0, 0, 0, 0.0, 0, -1)
	var read1: Array = _points(q4, 700.0, 400)
	var before: int = _differ(S4, read1)   # the lists are built here
	WorldStore.add(S4, p4[0], p4[1], p4[2], 330.0, 100.0, 0.2, 1.0, 0, 0, 0.0, 0, a)   # a superseder that covers A
	var after1: int = _differ(S4, read1)
	var p5: Array = _point(p4, 600.0)
	var a2: int = WorldStore.add(S4, p5[0], p5[1], p5[2], 320.0, 90.0, 0.2, 1.0, 0, 0, 0.0, 0, -1)
	_differ(S4, _points(p5, 700.0, 300))
	WorldStore.add(S4, p5[0], p5[1], p5[2], 60.0, 20.0, 0.2, 1.0, 0, 0, 0.0, 0, a2)   # a superseder that does NOT cover A's boxes
	var after2: int = _differ(S4, _points(p5, 900.0, 600))
	ok(before + after1 + after2 == 0, "a record superseded after the lists were built, by one that covers it and by one that does not: the same bits at 1,300 points (%d differ)" % [before + after1 + after2])

	print("a record skipped")
	var skipped: int = 0
	var sk_n: int = 0
	for sk in [0, 3, 40, 100, 200, S.storeN - 1]:
		var sp: Array = _points(q, 1200.0, 150)
		skipped += _differ(S, sp, sk)
		sk_n += sp.size()
	ok(skipped == 0, "partsX with one of six records left out: the same bits at %d points (%d differ)" % [sk_n, skipped])

	print("a rollback to the same count")
	var n0: int = S.storeN
	var read2: Array = _points(q, 1500.0, 500)
	_differ(S, read2)   # lists built on the whole store
	var keep: PackedFloat64Array = S.store.slice(0, (n0 - 100) * WorldStore.STRIDE)
	var h: int = 0
	for k in range(n0 - 100):
		h = WorldStore._fold(h, Array(keep.slice(k * WorldStore.STRIDE, (k + 1) * WorldStore.STRIDE)))
	S.store = keep
	S.storeN = n0 - 100
	S.storeHash = h
	for k in range(100):
		_mark(S, q, 900.0, 320.0)
	bad = _differ(S, read2)
	ok(S.storeN == n0 and bad == 0, "the last 100 of %d records replaced by 100 others: the same bits at 500 points (%d differ)" % [n0, bad])

	print("a cluster of overlapping bowls, level floors on")
	var S5: SimState = _match("medium", true)
	var q5: Array = _origin(S5)
	for k in range(16):
		var pc: Array = _point(q5, 120.0)
		WorldStore.add(S5, pc[0], pc[1], pc[2], rng.randf_range(150.0, 320.0), rng.randf_range(20.0, 90.0), 0.2, 1.0, 0, 0, 0.0, 0, -1)
	WorldStore.addTrench(S5, _point(q5, 100.0), _point(q5, 900.0), 30.0, 40.0, 0.0, 0, 5.0)
	bad = _differ(S5, _points(q5, 700.0, 1500))
	ok(bad == 0, "16 overlapping bowls and a trench with a lip: the same bits at 1,500 points (%d differ)" % bad)
	var fell: int = 0
	for p in _points(q5, 350.0, 1500):
		WorldStore.marksLessCarried(S5, p[0], p[1], p[2])
		fell += 1 if WorldStore.fellBack else 0
	ok(fell > 10, "the row is not vacuous: marksLessCarried took the whole read at %d of 1,500 points" % fell)

	print("marksLessCarried's one pass against the two scans it replaced")
	var old_bad: int = 0
	var old_n: int = 0
	var guarded: int = 0
	for flat in [false, true]:
		var S6: SimState = _match("medium", flat)
		var q6: Array = _origin(S6)
		for k in range(200):
			_mark(S6, q6, 800.0, 300.0)
		for k in range(8):   # deep trenches without lips, so a groove cuts below the marks
			var pt: Array = _point(q6, 500.0)
			WorldStore.addTrench(S6, pt, _point(pt, 600.0), 60.0, 70.0, 0.0, 0, 0.0)
		for p in _points(q6, 1400.0, 2500):
			var nw: float = WorldStore.marksLessCarried(S6, p[0], p[1], p[2])
			var took: bool = WorldStore.fellBack
			var od: float = _oldMarksLessCarried(S6, p)
			old_n += 1
			guarded += 1 if took else 0
			if nw != od:
				old_bad += 1
		SimCore.dispose(S6)
	ok(old_bad == 0 and guarded > 50, "the same bits as the old two scans at %d points, the whole read taken at %d of them (%d differ)" % [old_n, guarded, old_bad])

	print("STORE NEAR ROWS: %d check(s) failed" % fails)
	end_check(1 if fails > 0 else 0)
