extends "res://sim/world/tools/check_base.gd"
# The picture's reads of the store scan the short list of the records near the point (WorldStore._near), not the whole grid box. From the repo root:
#   godot --headless --path . --script res://sim/world/tools/store_near_check.gd -- [--negative-control]
# Proves on planet 7 that bowlsAt, marksLessCarried and parts give the same bits either way: over every kind of record that adds height, lips and superseded ones with them, crowded where a brawl would crowd them;
# with the lists read while the store grows (each is carried on from where it stopped); after a rollback that puts other records in the same places; and that the lists are short, so the row is not vacuous.
# marksLessCarried's whole read, taken in the same pass, is parts' own sum. The sim's read (heightDelta) never builds a list. --negative-control drops the last record of every list: the rows must fail.
var fails: int = 0
var rng := RandomNumberGenerator.new()


func ok(c: bool, w: String) -> void:
	print("  %s  %s" % ["ok  " if c else "FAIL", w])
	if not c:
		fails += 1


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


func _mark(S: SimState, q: Array) -> void:
	var p: Array = _point(q, 900.0)
	var kind: int = rng.randi_range(0, 9)
	var r: float = rng.randf_range(40.0, 320.0)
	if kind <= 3:
		var sup: int = rng.randi_range(0, S.storeN - 1) if S.storeN > 0 and rng.randf() < 0.3 else -1
		WorldStore.add(S, p[0], p[1], p[2], r, r * rng.randf_range(0.1, 0.6), 0.2, 1.0, 0, 0, 0.0, 0, sup)
	elif kind == 4:
		WorldStore.addScorch(S, p, r * 0.3, rng.randf_range(2.0, 30.0), 1.0, 0.0, 0)
	elif kind <= 6:
		var e: Array = _point(p, 500.0)
		WorldStore.addTrench(S, p, e, rng.randf_range(4.0, 40.0), 8.0, 0.0, 0, 6.0 if kind == 6 else 0.0)
	elif kind == 7:
		WorldStore.addScar(S, p, _point(p, 500.0), rng.randf_range(4.0, 40.0), 12.0, 0.0, 0, 5.0)
	elif kind == 8:
		WorldStore.addCrack(S, p, _point(p, 300.0), 1.0, WorldStore.CRACK_WIDTH, 0.0, 0)
	else:
		WorldStore._push(S, [WorldStore.KIND_HEAP if rng.randf() < 0.5 else WorldStore.KIND_MERGE, p[0], p[1], p[2], r, r * 0.3, 0.2])


func _read(S: SimState, p: Array, near: bool) -> Array:
	WorldStore.noNear = not near
	var out: Array = [WorldStore.bowlsAt(S, p[0], p[1], p[2]), WorldStore.marksLessCarried(S, p[0], p[1], p[2])]
	out.append(WorldStore.fellBack)
	out.append_array(Array(WorldStore.parts(S, p[0], p[1], p[2])))
	WorldStore.noNear = false
	return out


## Points where the two reads differ, of n round q; and the worst gap of marksLessCarried from parts' own sum.
func _compare(S: SimState, q: Array, n: int) -> Array:
	var bad: int = 0
	var off: float = 0.0
	for k in range(n):
		var p: Array = _point(q, 1500.0)
		var a: Array = _read(S, p, true)
		if a != _read(S, p, false):
			bad += 1
		off = maxf(off, absf(float(a[1]) - (WorldStore.combine(a[3], a[4], a[5], a[7]) - (float(a[3]) - float(a[6])))))
	return [bad, off]


func _initialize() -> void:
	rng.seed = 3
	WorldStore.nearShort = "--negative-control" in OS.get_cmdline_user_args()
	WorldClimate.useGen(3)
	for flat in [false, true]:
		var S := SimCore.createSim()
		SimCore.newMatch(S, 77, {"p1": false, "p2": false}, {"intro": false, "horde": false, "planet": 7, "touch": 3, "planetGen": 3})
		for t in range(5):
			SimCore.step(S)
		WorldCraters.setFlatten(flat)
		SimField.pointAt(S, S.fighters[0].x)
		var q: Array = [SimField.ox, SimField.oy, SimField.oz]
		var tag: String = "level floors %s" % ("on" if flat else "off")
		var bad: int = 0
		var off: float = 0.0
		for k in range(400):
			_mark(S, q)
			if k % 4 == 0:
				var c: Array = _compare(S, q, 10)
				bad += c[0]
				off = maxf(off, c[1])
		ok(bad == 0, "%s: the same bits at 1,000 points read while the store grew to %d records (%d differ)" % [tag, S.storeN, bad])
		var w: Array = _compare(S, q, 4000)
		ok(w[0] == 0, "%s: the same bits at 4,000 points over the whole store (%d differ)" % [tag, w[0]])
		ok(maxf(off, w[1]) < 1.0e-9, "%s: marksLessCarried is parts' own sum (worst %.12f)" % [tag, maxf(off, w[1])])
		var keep: PackedFloat64Array = S.store.slice(0, 200 * WorldStore.STRIDE)
		var h: int = 0
		for k in range(200):
			h = WorldStore._fold(h, Array(keep.slice(k * WorldStore.STRIDE, (k + 1) * WorldStore.STRIDE)))
		S.store = keep
		S.storeN = 200
		S.storeHash = h
		for k in range(200):
			_mark(S, q)
		w = _compare(S, q, 2000)
		ok(w[0] == 0, "%s: the same bits at 2,000 points after a rollback to 200 records and 200 others (%d differ)" % [tag, w[0]])
		var ent: Dictionary = WorldStore._index(S)
		var whole: float = 0.0
		for l in ent.grid.values():
			whole = maxf(whole, float((l as PackedInt32Array).size()))
		var sum: float = 0.0
		for e in ent.near.values():
			sum += float((e[1] as PackedInt32Array).size())
		var mean: float = sum / maxf(float(ent.near.size()), 1.0)
		ok(ent.near.size() > 50 and mean < whole * 0.5, "%s: %d short lists of %.0f records on average, against %.0f in the fullest box" % [tag, ent.near.size(), mean, whole])
		WorldStore._ix.clear()
		WorldStore.heightDelta(S, q[0], q[1], q[2])
		ok(not WorldStore._index(S).has("near"), "%s: the sim's read builds no list" % tag)
		SimCore.dispose(S)
	print("STORE NEAR: %d check(s) failed" % fails)
	end_check(1 if fails > 0 else 0)
