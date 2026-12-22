extends SceneTree
# NOTHING LOADS THIS FILE. It is Research's port of the lab's bedded-rock rule (`read` in ../kinds/layered.mjs) to GDScript: which block stands at a place, and how high its top is. For timing, and for whoever ports it for real.
# One round blow at 0, 0 on flat ground. No cracks, sag, tipped or loose slabs: this is what the match would read.
# Compare it with the lab, and time it: node research/planet-ground/godot/compare.mjs
const M := 0xFFFFFFFF
static var P: Dictionary
static var seed_: int = 7
static var jc: float; static var js: float
static var T: float; static var jit: float; static var hs: float
static var R: float; static var D: float; static var rimS: float; static var steep: float
static var dipc: float; static var dips: float
static var warp: float; static var wscale: float; static var sq: float; static var rough: float; static var rscale: float
static var sp1: float; static var sp2: float; static var minsp: float; static var jj: float; static var joined: float; static var slant: float; static var wob: float; static var wobs: float
static var K := PackedInt64Array(); static var V := PackedFloat64Array()
static func fm(x: int) -> int:
	x &= M
	x ^= x >> 16
	x = (x * 0xca6b + (((x * 0x85eb) & 0xFFFF) << 16)) & M
	x ^= x >> 13
	x = (x * 0xae35 + (((x * 0xc2b2) & 0xFFFF) << 16)) & M
	x ^= x >> 16
	return x & M
static func h1(s: int, a: int) -> float: return float(fm(s ^ a)) / 4294967296.0
static func h2(s: int, a: int, b: int) -> float: return float(fm(fm(s ^ a) ^ b)) / 4294967296.0
static func corner(x: int, y: int, s: int) -> float:
	var b: int = fm(fm(s ^ x) ^ y)
	return float(fm(b) + fm(b ^ 1)) / 4294967296.0 - 1.0
static func noise2(u: float, v: float, scale: float, s: int) -> float:
	var x: float = u / scale; var y: float = v / scale
	var i: int = floori(x); var j: int = floori(y)
	var p: float = x - i; var q: float = y - j
	p = p * p * (3.0 - 2.0 * p); q = q * q * (3.0 - 2.0 * q)
	var k: int = (i * 73856093 ^ j * 19349663 ^ s * 83492791) & 8191
	var t: int = k * 3; var w: int = k * 4
	if K[t] != i or K[t + 1] != j or K[t + 2] != s:
		K[t] = i; K[t + 1] = j; K[t + 2] = s
		V[w] = corner(i, j, s); V[w + 1] = corner(i + 1, j, s); V[w + 2] = corner(i, j + 1, s); V[w + 3] = corner(i + 1, j + 1, s)
	var a: float = V[w] + (V[w + 1] - V[w]) * p
	var b: float = V[w + 2] + (V[w + 3] - V[w + 2]) * p
	return a + (b - a) * q
static var c_i: int; static var c_lo: float; static var c_hi: float
static func cell1(x: float, S: float, j: float, s: int) -> void:
	var i: int = floori(x / S)
	var lo: float = S * (i + j * (h1(s, i) - 0.5)); var hi: float
	if x < lo:
		i -= 1; hi = lo; lo = S * (i + j * (h1(s, i) - 0.5))
	else:
		hi = S * (i + 1 + j * (h1(s, i + 1) - 0.5))
		if x >= hi:
			i += 1; lo = hi; hi = S * (i + 1 + j * (h1(s, i + 1) - 0.5))
	c_i = i; c_lo = lo; c_hi = hi
static func pair(S: float, j: float, s: int, share: float, salt: int) -> void:
	var p: int = floori(c_i / 2.0)
	if h2(salt, p, 5) >= share: return
	c_i = 2 * p; c_lo = S * (2 * p + j * (h1(s, 2 * p) - 0.5)); c_hi = S * (2 * p + 2 + j * (h1(s, 2 * p + 2) - 0.5))
static var m_u: float; static var m_v: float
static func middle(i: int, t: float, u: float, v: float) -> void:
	var a: float = u * jc + v * js + wob * noise2(u, v, wobs, seed_ + 91)
	var b: float = -u * js + v * jc + wob * noise2(v, u, wobs, seed_ + 93)
	var S: float = maxf(minsp, sp1 * t); var S2: float = maxf(minsp, sp2 * t)
	var sa: int = seed_ + 53 + i * 7; var sb: int = seed_ + 61 + i * 13
	cell1(a, S, jj, sa); pair(S, jj, sa, joined * 0.6, sa + 3)
	var A: int = c_i; var ca: float = (c_lo + c_hi) / 2.0
	var sh: float = h2(seed_ + 59, i, A) * S2
	var bb: float = b + sh + slant * (h2(seed_ + 95, i, A) - 0.5) * 2.0 * (a - ca)
	cell1(bb, S2, jj, sb + A * 17); pair(S2, jj, sb + A * 17, joined, sb + A * 31)
	var cb: float = (c_lo + c_hi) / 2.0 - sh
	m_u = ca * jc - cb * js; m_v = ca * js + cb * jc
static func q_of(u: float, v: float) -> float:
	var r: float = sqrt(u * u + v * v); var q: float = r / R
	if q <= 0.02 or q >= 3.0: return q
	var a: float = (u * jc + v * js) / r; var c: float = (-u * js + v * jc) / r
	return q * (1.0 + sq * (absf(a) + absf(c) - 1.2) + rough * noise2(u + 911.0, v - 577.0, R * rscale, seed_ + 97))
static func cut(q: float) -> float:
	if q >= 1.0: return 0.0
	var w: float = 1.0 - pow(q * q, steep)
	return D * w * w
static func rise(q: float, u: float, v: float) -> float:
	if q <= 0.86 or q >= 2.0: return 0.0
	var f: float
	if q < 1.0:
		f = (q - 0.86) / (1.0 - 0.86); f = f * f * (3.0 - 2.0 * f)
	else: f = clampf((1.0 / (q * q * q) - 0.125) / 0.875, 0.0, 1.0)
	return D * 0.4 * f * (0.72 + 0.4 * noise2(u + 331.0, v - 173.0, R * 0.55, seed_ + 211)) * rimS
static func lie(u: float, v: float) -> float: return u * dipc + v * dips + warp * noise2(u, v, wscale, seed_ + 31)
static func hard(i: int) -> bool: return h1(seed_ + 43, i) < (hs * 1.5 if i & 1 else hs * 0.5)
static func top(u: float, v: float) -> float:   # the height of the ground there, over the old ground
	var q: float = q_of(u, v); var L: float = rise(q, u, v); var d: float = cut(q)
	if L - d >= 0.0: return L - d
	var o: float = lie(u, v); var g: float = L - d - o
	cell1(-o, T, jit, seed_ + 41)
	var i: int = c_i; var lo: float = c_lo; var hi: float = c_hi
	for k in 40:
		if hard(i):
			middle(i, hi - lo, u, v)
			var mu: float = m_u; var mv: float = m_v
			var mq: float = q_of(mu, mv); var dc: float = cut(mq)
			if dc <= 0.5 or rise(mq, mu, mv) - dc - lie(mu, mv) >= (lo + hi) / 2.0: return minf(0.0, hi + o)
		elif g >= lo: return minf(0.0, g + o)
		hi = lo; i -= 1; lo = T * (i + jit * (h1(seed_ + 41, i) - 0.5))
	return g + o
# The shared grid: a cell is worked out the first time anyone needs it, then kept.
const G := 16.0
static var cells := PackedFloat32Array(); static var made := PackedByteArray(); static var side: int; static var half: int
static func cell(u: float, v: float) -> float:
	var k: int = (floori(u / G) + half) * side + floori(v / G) + half
	if made[k] == 0: made[k] = 1; cells[k] = top((floorf(u / G) + 0.5) * G, (floorf(v / G) + 0.5) * G)
	return cells[k]
func _init() -> void:
	var fails: int = 0
	var a: PackedStringArray = OS.get_cmdline_user_args(); var dir: String = a[0]
	P = JSON.parse_string(FileAccess.get_file_as_string(dir + "/rules.json"))
	jc = cos(0.35); js = sin(0.35); T = P.T; jit = P.jitter; hs = P.hardShare; steep = P.steep; rimS = P.rim
	dipc = P.dip * cos(P.dipDir); dips = P.dip * sin(P.dipDir); warp = P.warp; wscale = P.warpScale; sq = P.square; rough = P.rough; rscale = P.roughScale
	sp1 = P.spacing; sp2 = P.spacing2; minsp = P.minSpacing; jj = P.jointJitter; joined = P.joined; slant = P.slant; wob = P.wander; wobs = P.wanderScale
	K.resize(8192 * 3); K.fill(-4611686018427387904); V.resize(8192 * 4)
	for set_ in JSON.parse_string(FileAccess.get_file_as_string(dir + "/want.json")):
		R = set_.R; D = set_.D; var bad: int = 0; var worst: float = 0.0; var n: int = 0
		for p in set_.pts:
			var e: float = absf(top(p[0], p[1]) - p[2]); worst = maxf(worst, e); n += 1
			if e > 1e-6: bad += 1; fails += 1
		var pu := PackedFloat64Array(); var pv := PackedFloat64Array()
		for p in set_.pts: pu.append(p[0]); pv.append(p[1])
		var times: Array = []; var sum: float = 0.0
		for rep in 400:
			var j0: int = (rep * 50) % (n - 50); var t0: int = Time.get_ticks_usec()
			for k in 50: sum += top(pu[j0 + k], pv[j0 + k])
			times.append((Time.get_ticks_usec() - t0) / 50.0)
		times.sort(); print("R %d D %d: %d places, %d differ (worst %.7f); one read: best %.1f, middle %.1f, worst tenth %.1f millionths of a second" % [int(R), int(D), n, bad, worst, times[0], times[200], times[360]])
		half = ceili(R * 1.2 / G) + 2; side = half * 2 + 1; cells.resize(side * side); made.resize(side * side); made.fill(0); K.fill(-4611686018427387904)
		var fill: Array = []; var cnt: int = 0; var all: int = 0; var ring: float = 0.0
		while ring < R * 1.1:                                      # from the middle outward, timed 50 cells at a time
			var m: int = maxi(1, int(6.2832 * ring / G * 1.2)); var t1: int = Time.get_ticks_usec(); var was: int = cnt
			for q in m:
				var cu: float = cos(6.2832 * q / m) * ring; var cv: float = sin(6.2832 * q / m) * ring
				var kk: int = (floori(cu / G) + half) * side + floori(cv / G) + half
				if made[kk] == 0: cnt += 1
				sum += cell(cu, cv)
			var dt: int = Time.get_ticks_usec() - t1; all += dt
			if cnt > was: fill.append(float(dt) / (cnt - was))
			ring += G * 0.7
		fill.sort()
		var look: Array = []
		for rep in 200:
			var t2: int = Time.get_ticks_usec()
			for k in 500: sum += cell(pu[(rep * 7 + k) % n] * 0.9, pv[(rep * 7 + k) % n] * 0.9)
			look.append((Time.get_ticks_usec() - t2) / 500.0)
		look.sort(); print("   grid of %d cells filled in %.1f ms, cold: %.1f a cell in the middle ring; looking one up: best %.2f, middle %.2f millionths of a second" % [cnt, all / 1000.0, fill[fill.size() / 2], look[0], look[100]])
	quit(1 if fails > 0 else 0)
