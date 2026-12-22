extends "res://sim/world/tools/check_base.gd"
# The planet's value noise against its reference (the lattice hashed corner by corner, no memo):
#   godot --headless --path . --script res://sim/world/tools/noise_check.gd
# WorldPlanet._vn keeps the corners of the cell it read last at each seed and hashes the shared parts once; both are exact, so every answer must match the reference bit for bit, in any order.
var fails: int = 0


func ok(c: bool, w: String) -> void:
	print("  %s  %s" % ["ok  " if c else "FAIL", w])
	if not c:
		fails += 1


func ref(x: float, y: float, z: float, s: int) -> float:
	var fx: float = floor(x)
	var fy: float = floor(y)
	var fz: float = floor(z)
	var ix: int = int(fx)
	var iy: int = int(fy)
	var iz: int = int(fz)
	var tx: float = x - fx
	var ty: float = y - fy
	var tz: float = z - fz
	tx = tx * tx * (3.0 - 2.0 * tx)
	ty = ty * ty * (3.0 - 2.0 * ty)
	tz = tz * tz * (3.0 - 2.0 * tz)
	var c000: float = WorldPlanet._lat(ix, iy, iz, s)
	var c100: float = WorldPlanet._lat(ix + 1, iy, iz, s)
	var c010: float = WorldPlanet._lat(ix, iy + 1, iz, s)
	var c110: float = WorldPlanet._lat(ix + 1, iy + 1, iz, s)
	var c001: float = WorldPlanet._lat(ix, iy, iz + 1, s)
	var c101: float = WorldPlanet._lat(ix + 1, iy, iz + 1, s)
	var c011: float = WorldPlanet._lat(ix, iy + 1, iz + 1, s)
	var c111: float = WorldPlanet._lat(ix + 1, iy + 1, iz + 1, s)
	var a: float = c000 + (c100 - c000) * tx
	var b: float = c010 + (c110 - c010) * tx
	var c: float = c001 + (c101 - c001) * tx
	var d: float = c011 + (c111 - c011) * tx
	var e: float = a + (b - a) * ty
	var f: float = c + (d - c) * ty
	return e + (f - e) * tz


func _init() -> void:
	var rng := SimRng.new(1234)
	var bad: int = 0
	var n: int = 0
	var seeds: Array = [0, 1, 7, 12345, 4294967295, 4294967296 + 5, 99999999]
	# random points, any order, positive and negative, small and large
	for t in range(60000):
		var s: int = seeds[int(rng.next() * seeds.size())] + 101 * int(rng.next() * 4)
		var span: float = [3.0, 60.0, 4000.0, 1.0e6][int(rng.next() * 4)]
		var x: float = (rng.next() - 0.5) * span
		var y: float = (rng.next() - 0.5) * span
		var z: float = (rng.next() - 0.5) * span
		n += 1
		if WorldPlanet._vn(null, x, y, z, s) != ref(x, y, z, s):
			bad += 1
	ok(bad == 0, "random points, seeds and scales (%d points): _vn is the reference's number" % n)
	# a walk, as a ring read goes: small steps along a line, then the same walk again, then backwards
	bad = 0
	n = 0
	for pass_ in range(3):
		for i in range(6000):
			var j: int = i if pass_ != 2 else 6000 - i
			var x: float = -40.0 + float(j) * 0.0137
			var y: float = 9.3 - float(j) * 0.0071
			var z: float = float(j) * 0.0093
			for s in [5, 106, 207]:
				n += 1
				if WorldPlanet._vn(null, x, y, z, s) != ref(x, y, z, s):
					bad += 1
	ok(bad == 0, "a walk along a line, again, and back (%d reads, three seeds interleaved): the same" % n)
	# more seeds than the memo holds: it starts over and stays exact
	bad = 0
	for s in range(5000):
		var x: float = float(s) * 0.37
		if WorldPlanet._vn(null, x, 1.5, 2.5, s) != ref(x, 1.5, 2.5, s) or WorldPlanet._vn(null, x + 0.01, 1.5, 2.5, s) != ref(x + 0.01, 1.5, 2.5, s):
			bad += 1
	ok(bad == 0, "5,000 seeds (more than the memo's slots): exact across the restart")
	# the fbm built on it, against a reference fbm
	bad = 0
	for t in range(4000):
		var x: float = (rng.next() - 0.5) * 3.0
		var y: float = (rng.next() - 0.5) * 3.0
		var z: float = (rng.next() - 0.5) * 3.0
		var sum: float = 0.0
		var amp: float = 0.5
		var tot: float = 0.0
		var k: float = 6371.0 / 1500.0
		for o in range(3):
			sum += amp * ref(x * k, y * k, z * k, 77 + o * 101)
			tot += amp
			amp *= 0.5
			k *= 2.0
		if WorldPlanet._fbm(null, 6371.0, x, y, z, 1500.0, 3, 77) != sum / tot:
			bad += 1
	ok(bad == 0, "3 octaves of it (_fbm, 4000 points): the same")
	# a build on a worker thread reads through a memo object of its own (Planet.nm): the same bits as the statics' (docs/world/thread-step-grants.md; step 2)
	var M := WorldPlanet.NoiseMemo.new()
	var odd: int = 0
	var wseeds: Array = [77, 5, 191, 77, 4001]
	for i in range(6000):   # a walk, as the ring read walks, over several seeds, and with octaves left out as farField leaves them
		var wx: float = 0.2 + 0.0007 * float(i)
		var wy: float = 0.4 - 0.0005 * float(i)
		var wz: float = 0.1 + 0.001 * float(i % 700)
		var sd: int = wseeds[i % wseeds.size()]
		if WorldPlanet._fbm(M, 6371.0, wx, wy, wz, 900.0, 4, sd) != WorldPlanet._fbm(null, 6371.0, wx, wy, wz, 900.0, 4, sd):
			odd += 1
		if WorldPlanet._vn(M, wx * 90.0, wy * 90.0, wz * 90.0, sd) != WorldPlanet._vn(null, wx * 90.0, wy * 90.0, wz * 90.0, sd):
			odd += 1
		if i % 3 == 0:
			M.off = 1
			WorldPlanet._octOff = 1
			if WorldPlanet._fbm(M, 6371.0, wx, wy, wz, 900.0, 4, sd) != WorldPlanet._fbm(null, 6371.0, wx, wy, wz, 900.0, 4, sd):
				odd += 1
			M.off = 0
			WorldPlanet._octOff = 0
	ok(odd == 0, "a memo object of its own gives the statics' bits (_fbm, _vn, octaves left out; %d differ)" % odd)
	var before_n: int = WorldPlanet._vcSlot.size()
	for i in range(500):
		WorldPlanet._fbm(M, 6371.0, 0.1 * float(i), 0.2, 0.3, 700.0, 3, 9000 + i)
	ok(WorldPlanet._vcSlot.size() == before_n, "reads through a memo object leave the statics' slots alone (%d before, %d after)" % [before_n, WorldPlanet._vcSlot.size()])
	var ctrl: int = 0
	var M2 := WorldPlanet.NoiseMemo.new()
	for i in range(300):   # control: a memo whose held corners are wrong (a write that raced, or a stale cell) gives a different noise on the next read in the same cell
		var cx: float = 0.3 + 0.01 * float(i)
		WorldPlanet._fbm(M2, 6371.0, cx, 0.5, 0.5, 900.0, 3, 77)
		for kk in range(M2.val.size()):
			M2.val[kk] = M2.val[kk] + 0.25
		if WorldPlanet._fbm(M2, 6371.0, cx, 0.5, 0.5, 900.0, 3, 77) != WorldPlanet._fbm(null, 6371.0, cx, 0.5, 0.5, 900.0, 3, 77):
			ctrl += 1
	ok(ctrl > 250, "control: a memo with a wrong corner is seen (%d of 300 differ)" % ctrl)
	print("NOISE: %d check(s) failed" % fails)
	end_check()
