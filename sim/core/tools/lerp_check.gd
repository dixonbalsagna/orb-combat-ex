extends SceneTree
## SimMathx.jlerp against the engine's lerpf (sim/core/mathx.gd; the Mac read of 2026-12-20): godot --headless --path . --script
## res://sim/core/tools/lerp_check.gd
## On x64 the two give the same bits for every input: ordinary values, wide ones, signed zeros, weights outside 0 to 1, the
## infinities and the edges. So a sim call switched from lerpf to jlerp changes no hash on x64 (World's blast.gd, Encounter's
## brawl.gd). On a machine that fuses a multiply-add (Apple silicon) the engine's may differ: that's the point of jlerp, and this
## check reports the count there rather than proving anything.
## --negative-control compares with a fused version (a + (b - a) * t in one rounding is what an FMA gives; emulated here by an
## error-free product), and the check has to see differences.

var fails: int = 0


func ok(c: bool, what: String) -> void:
	if not c:
		fails += 1
		print("FAIL  " + what)


## A double from a 64-bit pattern.
func _d(hi: int, lo: int) -> float:
	var b := PackedByteArray()
	b.resize(8)
	b.encode_u32(0, lo & 0xFFFFFFFF)
	b.encode_u32(4, hi & 0xFFFFFFFF)
	return b.decode_double(0)


## a + p * q with one rounding (Dekker's split and two-product), what an FMA machine gives for the engine's lerp.
func _fused(a: float, p: float, q: float) -> float:
	var s: float = 134217729.0   # 2^27 + 1
	var ph: float = p * s
	ph = ph - (ph - p)
	var pl: float = p - ph
	var qh: float = q * s
	qh = qh - (qh - q)
	var ql: float = q - qh
	var prod: float = p * q
	var err: float = ((ph * qh - prod) + ph * ql + pl * qh) + pl * ql
	var sum: float = a + prod
	var bb: float = sum - a
	var serr: float = (a - (sum - bb)) + (prod - bb)
	return sum + (serr + err)


func _init() -> void:
	var neg: bool = OS.get_cmdline_user_args().has("--negative-control")
	var rng := SimRng.new(20261220)
	var n: int = 0
	var differ: int = 0
	var first: String = ""
	var specials: Array = [0.0, -0.0, 1.0, -1.0, 0.5, 1e-300, -1e-300, 1e300, -1e300, 3.0, 1.0 / 3.0, 2.5e-324, INF, -INF]
	var cases: Array = []
	for a in specials:
		for b in specials:
			for t in [0.0, -0.0, 1.0, 0.5, 0.25, 2.0, -0.5, 1.0 / 3.0]:
				cases.append([a, b, t])
	for i in range(200000):
		var k: int = i % 4
		var a: float
		var b: float
		var t: float
		if k == 0:   # the sim's ordinary: units, seconds and shares
			a = (rng.next() - 0.5) * 20000.0
			b = (rng.next() - 0.5) * 20000.0
			t = rng.next()
		elif k == 1:   # weights outside 0 to 1
			a = (rng.next() - 0.5) * 1000.0
			b = (rng.next() - 0.5) * 1000.0
			t = (rng.next() - 0.5) * 6.0
		elif k == 2:   # any bits (but NaN)
			a = _d(int(rng.next() * 4294967296.0) & 0x7FEFFFFF, int(rng.next() * 4294967296.0))
			b = _d(int(rng.next() * 4294967296.0) & 0x7FEFFFFF, int(rng.next() * 4294967296.0))
			t = rng.next()
			if rng.next() < 0.5: a = -a
			if rng.next() < 0.5: b = -b
		else:   # near-equal ends, where a fused rounding shows most
			a = (rng.next() - 0.5) * 2.0
			b = a + (rng.next() - 0.5) * 1e-9
			t = rng.next()
		cases.append([a, b, t])
	for c in cases:
		var a: float = c[0]
		var b: float = c[1]
		var t: float = c[2]
		var want: float = _fused(a, b - a, t) if neg else lerpf(a, b, t)
		var got: float = SimMathx.jlerp(a, b, t)
		n += 1
		if SimMathx.bits(got) != SimMathx.bits(want) and not (is_nan(got) and is_nan(want)):
			differ += 1
			if first == "":
				first = "lerp(%s, %s, %s): jlerp %s, the other %s" % [SimMathx.bits(a), SimMathx.bits(b), SimMathx.bits(t), SimMathx.bits(got), SimMathx.bits(want)]
	print("  %d inputs, %d differ%s" % [n, differ, "" if first == "" else "; the first: " + first])
	if neg:
		print("lerp_check negative control %s: a fused lerp differs on %d inputs" % ["PASS" if differ > 0 else "FAIL", differ])
		quit(0 if differ > 0 else 1)
		return
	ok(differ == 0, "jlerp gives lerpf's bits on this machine (%d of %d differ)" % [differ, n])
	print("LERP CHECK: %d failed" % fails)
	quit(1 if fails > 0 else 0)
