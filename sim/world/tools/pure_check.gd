extends "res://sim/world/tools/check_base.gd"
## WorldPure against the Simulation reads it copies (docs/world/thread-step-grants.md, routes G1 and G2; sim/world/pure.gd). Ends on "PURE: N check(s) failed".
##   godot --headless --path . --script res://sim/world/tools/pure_check.gd
## 1. pow: bit for bit on random pairs, the special cases, and pairs that share a memo slot (the memo is hit, missed and overwritten).
## 2. halfX, halfZ, square, meets: bit for bit on random square and turned footprints and random points.
## 3. Controls: a copy one step off is seen as different by the same comparison (the check can fail), for pow and for meets.
## 4. A worker thread runs WorldPure.pow while the main thread hammers SimDetMath.pow on colliding slots: the worker's answers are the reference's.
## 5. WorldPure writes no static: SimBox's slots and pow's memo are the same before and after a run of it.

const N: int = 20000

var fails: int = 0
var _ref: PackedFloat64Array = PackedFloat64Array()
var _xs: PackedFloat64Array = PackedFloat64Array()
var _ys: PackedFloat64Array = PackedFloat64Array()
var _wk: PackedFloat64Array = PackedFloat64Array()


class Box extends RefCounted:
	var x: float = 0.0
	var z: float = 0.0
	var w: float = 1.0
	var d: float = 1.0
	var fax: float = 1.0
	var faz: float = 0.0
	var fbx: float = 0.0
	var fbz: float = 1.0


func ok(c: bool, w: String) -> void:
	print("  %s  %s" % ["ok  " if c else "FAIL", w])
	if not c:
		fails += 1


func _same(a: float, b: float) -> bool:
	return (is_nan(a) and is_nan(b)) or a == b


func _init() -> void:
	var r := SimRng.new(12345)
	# 1. pow
	var xs := PackedFloat64Array([0.0, 1.0, 2.0, 0.5, -1.0, 4096.0, 0.55, 0.001])
	var ys := PackedFloat64Array([0.0, 1.0, 2.0, 0.5, -2.0, 1.0 / 3.0, 977.0, 4.5])
	for k in range(N):
		xs.append(r.range_(0.0, 3.0) if k % 7 != 0 else r.range_(-1.0, 0.0))
		ys.append(r.range_(-3.0, 6.0) if k % 5 != 0 else float(int(r.range_(-3.0, 4.0))))
	_xs = xs
	_ys = ys
	var bad: int = 0
	var first: String = ""
	for k in range(xs.size()):
		var a: float = SimDetMath.pow(xs[k], ys[k])
		_ref.append(a)
		var b: float = WorldPure.pow(xs[k], ys[k])
		if not _same(a, b):
			bad += 1
			first = "%s^%s: %s vs %s" % [xs[k], ys[k], a, b]
	ok(bad == 0, "pow: %d pairs, bit for bit (%d differ %s)" % [xs.size(), bad, first])
	# again in the other order, so the memo sees hits of the first pass's slots
	bad = 0
	for k in range(xs.size() - 1, -1, -1):
		if not _same(SimDetMath.pow(xs[k], ys[k]), WorldPure.pow(xs[k], ys[k])):
			bad += 1
	ok(bad == 0, "pow: the same pairs backwards, with the memo hot (%d differ)" % bad)
	# 2. the footprint reads
	var tot: int = 0
	var diffs: int = 0
	var turned: int = 0
	var meetsT: int = 0
	var meetsF: int = 0
	for k in range(N):
		var b := Box.new()
		b.x = r.range_(0.0, 9600.0)
		b.z = r.range_(-200.0, 400.0)
		b.w = r.range_(20.0, 400.0)
		b.d = r.range_(20.0, 400.0)
		if k % 3 != 0:   # a footprint turned and sheared as a swing leaves it
			var a: float = r.range_(-1.2, 1.2)
			var s: float = r.range_(0.4, 1.0)
			b.fax = cos(a) / s
			b.faz = sin(a)
			b.fbx = -sin(a) / s
			b.fbz = cos(a)
			turned += 1
		var px: float = b.x + r.range_(-300.0, 300.0)
		var pz: float = b.z + r.range_(-300.0, 300.0)
		var rx: float = r.range_(0.0, 40.0)
		var rz: float = r.range_(0.0, 40.0)
		var m0: bool = SimBox.meets(b, px, pz, rx, rz)
		var m1: bool = WorldPure.meets(b, px, pz, rx, rz)
		var h0: float = SimBox.halfX(b)
		var v0: float = SimBox.halfZ(b)
		tot += 1
		if m0 != m1 or not _same(h0, WorldPure.halfX(b)) or not _same(v0, WorldPure.halfZ(b)) or SimBox.square(b) != WorldPure.square(b):
			diffs += 1
		meetsT += 1 if m0 else 0
		meetsF += 0 if m0 else 1
	ok(diffs == 0, "footprints: %d random (%d turned), halfX, halfZ, square and meets agree (%d differ)" % [tot, turned, diffs])
	ok(meetsT > 1000 and meetsF > 1000, "the points are on both sides of the walls (%d meet, %d miss)" % [meetsT, meetsF])
	# 3. controls: the same comparison sees a copy that is one step off
	var cdiff: int = 0
	for k in range(xs.size()):
		if not _same(_ref[k], WorldPure.pow(xs[k], ys[k]) * (1.0 + 2.0e-16) if _ref[k] != 0.0 and _ref[k] == _ref[k] and absf(_ref[k]) < INF else _ref[k] + 1.0):
			cdiff += 1
	ok(cdiff > 1000, "control: a pow copy one step off is seen by the comparison (%d of %d differ)" % [cdiff, xs.size()])
	var mdiff: int = 0
	for k in range(2000):
		var b2 := Box.new()
		b2.x = r.range_(0.0, 100.0)
		b2.w = r.range_(20.0, 100.0)
		b2.d = r.range_(20.0, 100.0)
		b2.fax = 0.8
		b2.faz = 0.6
		b2.fbx = -0.6
		b2.fbz = 0.8
		var qx: float = b2.x + r.range_(-80.0, 80.0)
		var qz: float = r.range_(-80.0, 80.0)
		if SimBox.meets(b2, qx, qz, 5.0, 5.0) != WorldPure.meets(b2, qx, qz + 3.0, 5.0, 5.0):   # a point moved 3 units
			mdiff += 1
	ok(mdiff > 20, "control: meets at a point moved 3 units is seen (%d of 2000 differ)" % mdiff)
	# 4. a worker beside the main thread's memo
	_wk.resize(xs.size())
	var th := Thread.new()
	th.start(_work)
	var spin: int = 0
	var junk: float = 0.0
	while th.is_alive() or spin < 3:
		for k in range(xs.size()):   # slots that collide with the worker's, written and read as the tick does
			junk += SimDetMath.pow(0.55 + 0.001 * float(k % 13), 0.016 + 0.001 * float(k % 7))
		spin += 1
		if spin > 400:
			break
	th.wait_to_finish()
	var wbad: int = 0
	for k in range(xs.size()):
		if not _same(_wk[k], _ref[k]):
			wbad += 1
	ok(wbad == 0 and junk != 0.0, "a worker's WorldPure.pow beside the main thread's SimDetMath.pow hammering the memo: %d differ of %d (main passes %d)" % [wbad, xs.size(), spin])
	# 5. no static written
	var before: Array = _statics()
	for k in range(2000):
		WorldPure.pow(r.range_(0.1, 2.0), r.range_(0.1, 3.0))
		var b3 := Box.new()
		b3.fax = 0.8
		b3.faz = 0.6
		b3.fbx = -0.6
		b3.fbz = 0.8
		WorldPure.meets(b3, 3.0, 4.0, 1.0, 1.0)
		WorldPure.halfX(b3)
		WorldPure.halfZ(b3)
	ok(str(before) == str(_statics()), "WorldPure leaves SimBox's slots and pow's memo as they were")
	print("PURE: %d check(s) failed" % fails)
	end_check(1 if fails > 0 else 0)


func _work() -> void:
	for k in range(_xs.size()):
		_wk[k] = WorldPure.pow(_xs[k], _ys[k])


func _statics() -> Array:
	var out: Array = []
	var bx = load("res://sim/core/box.gd")
	for n in ["u", "v", "x", "z", "lo", "hi", "gu", "gv", "nx", "nz", "hw", "t0", "t1", "k", "sg", "_n0x", "_kk", "_sq", "_hx", "_hz", "_e0x", "_h0"]:
		out.append(bx.get(n))
	var dm = load("res://sim/core/detmath.gd")
	for n in ["_px", "_py", "_pr"]:
		out.append(Array(dm.get(n)))
	return out
