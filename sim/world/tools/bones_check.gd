extends "res://sim/world/tools/check_base.gd"
# The bones (World, sim/world/bones.gd; data/biomes/bones.json; docs/world/planet-with-bones.md section 1): the same column whatever order the points are read in, on a cold and a warm cache and from a
# worker; no step between lattice cells; beds that line up between two craters; climate changing only what lies above the rock; the ring of a blow fixed by the blow; the cache bounded; the switch off.
# The COST lines are what a column costs on the machine that ran it (printed, never a failure).
#   godot --headless --path . --script res://sim/world/tools/bones_check.gd
var fails: int = 0
const SEED: int = 7
const NP: int = 200
const APART: float = 1275.0   # two craters 17 body heights apart (Game Design's picture)


func ok(cond: bool, what: String) -> void:
	if cond:
		print("  ok   ", what)
	else:
		fails += 1
		print("  FAIL ", what)


func _points(n: int) -> Array:
	var out: Array = []
	var golden: float = SimMathx.PI * (3.0 - sqrt(5.0))
	for i in range(n):
		var y: float = 1.0 - (float(i) + 0.5) * 2.0 / float(n)
		var r: float = sqrt(maxf(0.0, 1.0 - y * y))
		var th: float = golden * float(i)
		out.append([cos(th) * r, y, sin(th) * r])
	return out


func _row(c: WorldBones.Column) -> PackedFloat64Array:
	return PackedFloat64Array([c.surf, c.snow, c.ice, float(c.skin), c.skinDepth, float(c.loose), c.looseDepth, float(c.rock), c.rockTop, float(c.seq), c.bed, c.warp, c.wet, c.tableY, c.frost, c.temp, c.moist, c.repose, c.reposeRock, float(c.fine), c.jointDir, c.iceUnder])


## The columns at `pts` read in the order `order`, handed back in the points' own order.
func _readAll(P: WorldPlanet.Planet, pts: Array, order: PackedInt32Array) -> PackedByteArray:
	var rows: Array = []
	rows.resize(pts.size())
	var col := WorldBones.Column.new()
	for i in order:
		WorldBones.read(P, pts[i][0], pts[i][1], pts[i][2], col)
		rows[i] = _row(col)
	var all := PackedFloat64Array()
	for r in rows:
		all.append_array(r)
	return all.to_byte_array()


func _cold(P: WorldPlanet.Planet) -> void:
	P.bones = null
	WorldField.forget()


## The point `units` from q along a fixed heading.
func _off(P: WorldPlanet.Planet, q: Array, units: float) -> Array:
	var u: Array = WorldPlanet._unit(WorldPlanet._cross([0.0, 1.0, 0.0] if absf(q[1]) < 0.9 else [1.0, 0.0, 0.0], q))
	var a: float = units / P.R
	return WorldPlanet._unit([q[0] * cos(a) + u[0] * sin(a), q[1] * cos(a) + u[1] * sin(a), q[2] * cos(a) + u[2] * sin(a)])


## The elevation of the top of the first rust bed under y, or INF.
func _rustUnder(col: WorldBones.Column, y: float) -> float:
	var b := WorldBones.Bed.new()
	var at: float = y
	for i in range(64):
		WorldBones.bedAt(col, at - 0.001, b)
		if b.rust:
			return b.top
		at = b.bottom
	return INF


func _init() -> void:
	WorldClimate.useGen(3)
	WorldFieldCache.enabledOverride = 0
	var dialsWere: bool = WorldDials.enabled()
	ok(WorldBones.dataErrors().is_empty(), "bones.json loads (%s)" % ", ".join(WorldBones.dataErrors()))
	ok(not WorldBones.enabled() and WorldBones.dataHash() == "", "the switch is off: the bones join no hash")
	var P: WorldPlanet.Planet = WorldPlanet.make(SEED)
	var pts: Array = _points(NP)
	var fwd := PackedInt32Array()
	var back := PackedInt32Array()
	var mixed := PackedInt32Array()
	for i in range(NP):
		fwd.append(i)
		back.append(NP - 1 - i)
		mixed.append((i * 73) % NP)

	# ---- the same column in any order, cold or warm, and from a worker
	_cold(P)
	var A: PackedByteArray = _readAll(P, pts, fwd)
	ok(_readAll(P, pts, fwd) == A, "%d points read again on a warm cache: the same bytes" % NP)
	_cold(P)
	ok(_readAll(P, pts, back) == A, "read backwards on a cold cache and a cold field: the same bytes")
	_cold(P)
	ok(_readAll(P, pts, mixed) == A, "read in a mixed order: the same bytes")
	P.bones = null
	ok(_readAll(P, pts, mixed) == A, "cold cache over a warm field: the same bytes")
	_cold(P)
	var t := Thread.new()
	t.start(_readAll.bind(P, pts, back))
	var W: PackedByteArray = t.wait_to_finish()
	ok(W == A, "read on a worker while the main thread waits: the same bytes")

	# ---- bounded
	var col := WorldBones.Column.new()
	_cold(P)
	for i in range(100):
		for j in range(60):
			WorldBones.readNode(P, 0, i, j, col)
	var C: WorldBones.Cache = WorldBones.cacheOf(P)
	ok(C.slot.size() == WorldBones.CACHE_COLUMNS and C.fresh == 6000 and C.v.size() * 8 < 1048576, "6,000 node columns through a cache of %d: it holds %d, %d bytes of numbers" % [WorldBones.CACHE_COLUMNS, C.slot.size(), C.v.size() * 8])
	ok(_readAll(P, pts, fwd) == A, "after the oldest were written over: the same bytes")

	# ---- no step between lattice cells: half a unit of walk, on a line that crosses many
	var worst: Dictionary = {"surf": 0.0, "looseDepth": 0.0, "warp": 0.0, "snow": 0.0, "wet": 0.0}
	var last: Dictionary = {}
	for start in [pts[37], pts[101], pts[160]]:
		last = {}
		for k in range(1600):
			var q: Array = _off(P, start, 0.5 * k)
			WorldBones.read(P, q[0], q[1], q[2], col)
			var now: Dictionary = {"surf": col.surf, "looseDepth": col.looseDepth, "warp": col.warp, "snow": col.snow, "wet": col.wet}
			if not last.is_empty():
				for key in worst:
					worst[key] = maxf(worst[key], absf(float(now[key]) - float(last[key])))
			last = now
	ok(worst.surf < 12.0 and worst.looseDepth < 4.0 and worst.warp < 1.0 and worst.snow < 3.0 and worst.wet < 0.02, "walking 2,400 units in half units, the largest step is surf %.2f, loose %.2f, warp %.3f, snow %.2f, wet %.4f" % [worst.surf, worst.looseDepth, worst.warp, worst.snow, worst.wet])

	# ---- the material, the beds and the ledges agree
	var bad: int = 0
	var rows: Array = []
	for p in pts:
		WorldBones.read(P, p[0], p[1], p[2], col)
		var above: int = WorldBones.matAt(col, col.surf + 10.0)
		if above != (WorldBones.WATER if col.surf + 10.0 <= 0.0 else WorldBones.AIR):
			bad += 1
		WorldBones.beds(col, col.rockTop, col.rockTop - 600.0, rows)
		var at: float = col.rockTop
		for r in rows:
			if absf(float(r[1]) - at) > 1.0e-6 or float(r[2]) >= float(r[1]):
				bad += 1
			var mid: float = (float(r[1]) + float(r[2])) * 0.5
			if col.fine != WorldClimate.F_SEA_ICE and WorldBones.matAt(col, mid) != int(r[0]):
				bad += 1
			at = float(r[2])
		if absf(at - (col.rockTop - 600.0)) > 1.0e-6:
			bad += 1
	ok(bad == 0, "600 units of rock at %d points: the beds run unbroken and matAt agrees with them (%d wrong)" % [NP, bad])

	# ---- two craters' beds
	var pairs: int = 0
	var cross: int = 0
	var off: float = 0.0
	var seen: int = 0
	var b := WorldBones.Column.new()
	var joined: int = 0
	var wide: int = 0
	for p in pts:
		WorldBones.read(P, p[0], p[1], p[2], col)
		var q: Array = _off(P, p, APART)
		WorldBones.read(P, q[0], q[1], q[2], b)
		if col.seq != b.seq:
			cross += 1
			continue
		pairs += 1
		joined += 1 if col.jointDir == b.jointDir else 0
		wide += 1 if col.jointDir < 0.0 or col.jointDir >= SimMathx.PI or col.iceUnder < 0.0 or (col.iceUnder > 0.0 and col.fine != WorldClimate.F_SEA_ICE) else 0
		var ya: float = _rustUnder(col, col.rockTop)
		var yb: float = _rustUnder(b, ya + col.warp - b.warp + 100.0)
		off = maxf(off, absf((ya + col.warp) - (yb + b.warp)))   # one bed, tilted with the fold
		if col.rockTop - ya < 240.0:
			seen += 1
	ok(pairs > NP / 2 and off < 40.0, "%d pairs of points %.0f apart in one province: the rust bed is at most %.1f units off the fold's own tilt (%d pairs cross a province's edge)" % [pairs, APART, off, cross])
	ok(wide == 0 and joined * 10 >= pairs * 9, "cracks run one way across a province: %d of %d pairs share it; %d columns have a bearing or an ice depth out of range" % [joined, pairs, wide])
	print("  note: at %d of %d pairs a cut one crater of tier 4 deep into the rock (240 units) reaches the rust bed" % [seen, pairs])

	# ---- the rock follows the planet's history
	var inRange: int = 0
	var wrong: int = 0
	var lime: int = 0
	var limeFar: int = 0
	var flat: float = 0.0
	var tilted: float = 0.0
	var pv: Dictionary = WorldBones.data().provinces
	var many: int = 0
	for ix in range(2000):
		var z: float = 1.0 - (float(ix) + 0.5) / 1000.0
		var th: float = 2.399963 * float(ix)
		var rq: float = sqrt(maxf(0.0, 1.0 - z * z))
		var d: Array = [rq * cos(th), z, rq * sin(th)]
		if not WorldBones.read(P, d[0], d[1], d[2], col) or col.surf < 0.0:
			continue
		many += 1
		var st: PackedFloat64Array = WorldLand.strengthAt(P, d[0], d[1], d[2])
		var q: Array = _off(P, d, 200.0)
		WorldBones.read(P, q[0], q[1], q[2], b)
		var slope: float = absf(b.warp - col.warp) / 200.0
		if st[0] > float(pv.coreFrom) + 0.1:
			inRange += 1
			tilted = maxf(tilted, slope)
			wrong += 1 if col.rock != WorldBones.GRANITE and col.rock != WorldBones.BASALT else 0
		elif st[0] < float(pv.rangeFrom) * 0.5:
			flat = maxf(flat, slope)
		if col.rock == WorldBones.LIMESTONE:
			lime += 1
			var old: float = WorldBones.oldGround(P, d, col.surf)
			limeFar += 1 if old < float(pv.shoreLow) - 100.0 or old > float(pv.shoreHigh) + 100.0 else 0
	print("  note: %d land points: %d in a range's core, %d on limestone" % [many, inRange, lime])
	ok(inRange > 0 and wrong * 20 <= inRange, "a range's core is granite (or a volcano's basalt): %d of %d are not" % [wrong, inRange])
	ok(inRange > 0 and tilted > 0.2 and tilted < 1.1 and flat < 0.05, "beds fold in a range (steepest %.2f) and lie flat away from one (%.3f)" % [tilted, flat])
	ok(lime > 0 and limeFar * 10 <= lime, "limestone lies by the old shoreline (%d of %d columns are far from it)" % [limeFar, lime])

	# ---- climate changes only what lies above the rock
	WorldDials.data()["enabled"] = true
	var names: Array = ["cold", "hot"]
	var sets: Array = []
	for step in [-2, 2]:
		WorldDials.use({"dialClimate": step})
		var Pc: WorldPlanet.Planet = WorldPlanet.make(SEED)
		var got: Array = []
		for p in pts:
			var c := WorldBones.Column.new()
			WorldBones.read(Pc, p[0], p[1], p[2], c)
			got.append(c)
		sets.append(got)
	var other := WorldBones.Column.new()
	var refused: bool = not WorldBones.read(P, pts[0][0], pts[0][1], pts[0][2], other)   # the last dials are still in force; P was made with none
	WorldDials.use({})
	ok(refused, "a read under other dials than the planet was made with answers false")
	WorldDials.data()["enabled"] = dialsWere
	var rockDiff: int = 0
	var surfDiff: int = 0
	var aboveDiff: int = 0
	var ba := WorldBones.Bed.new()
	var bb := WorldBones.Bed.new()
	for i in range(NP):
		var c: WorldBones.Column = sets[0][i]
		var h: WorldBones.Column = sets[1][i]
		if absf(c.surf - h.surf) > 1.0e-9:
			surfDiff += 1
			continue
		var y: float = c.surf - 500.0
		WorldBones.bedAt(c, y, ba)
		WorldBones.bedAt(h, y, bb)
		if c.rock != h.rock or c.seq != h.seq or c.warp != h.warp or ba.mat != bb.mat or ba.top != bb.top:
			rockDiff += 1
		if c.snow != h.snow or c.frost != h.frost or c.wet != h.wet or c.skin != h.skin or c.looseDepth != h.looseDepth:
			aboveDiff += 1
	ok(rockDiff == 0 and aboveDiff > NP / 2, "%s and %s: the rock and its beds differ at %d points, the layers above them at %d of %d (the ground's height differs at %d)" % [names[0], names[1], rockDiff, aboveDiff, NP, surfDiff])

	# ---- the ring of a blow
	var r1: PackedFloat64Array = WorldBones.ring(P, pts[11][0], pts[11][1], pts[11][2], 600.0)
	var r2: PackedFloat64Array = WorldBones.ring(P, pts[11][0], pts[11][1], pts[11][2], 600.0)
	var n: int = int(WorldBones.data().ring.columns)
	var far: float = 0.0
	for k in range(1, n):
		var dot: float = r1[0] * r1[k * 3] + r1[1] * r1[k * 3 + 1] + r1[2] * r1[k * 3 + 2]
		far = maxf(far, absf(acos(clampf(dot, -1.0, 1.0)) * P.R - 600.0))
	ok(r1 == r2 and r1.size() == n * 3 and far < 0.01, "a blow's ring: %d points, the same twice, each on the circle (off by %.4f units at most)" % [n, far])

	# ---- what it costs here
	_cold(P)
	var nodes: int = 500
	var t0: int = Time.get_ticks_usec()
	for i in range(nodes):
		WorldBones.readNode(P, 1, i % 100, i / 100 * 3, col)
	var cold: float = float(Time.get_ticks_usec() - t0) / nodes
	P.bones = null
	t0 = Time.get_ticks_usec()
	for i in range(nodes):
		WorldBones.readNode(P, 1, i % 100, i / 100 * 3, col)
	var warmField: float = float(Time.get_ticks_usec() - t0) / nodes
	_readAll(P, pts, fwd)
	t0 = Time.get_ticks_usec()
	for k in range(10):
		for p in pts:
			WorldBones.read(P, p[0], p[1], p[2], col)
	var cached: float = float(Time.get_ticks_usec() - t0) / (10.0 * NP)
	var bed := WorldBones.Bed.new()
	t0 = Time.get_ticks_usec()
	for k in range(20000):
		WorldBones.bedAt(col, col.rockTop - float(k % 600), bed)
	var bedUs: float = float(Time.get_ticks_usec() - t0) / 20000.0
	var ringCold: float = 0.0
	var ringWarm: float = 0.0
	for i in range(10):
		var q: Array = pts[13 * i + 5]
		var rg: PackedFloat64Array = WorldBones.ring(P, q[0], q[1], q[2], 3000.0)
		_cold(P)
		t0 = Time.get_ticks_usec()
		for k in range(n):
			WorldBones.read(P, rg[k * 3], rg[k * 3 + 1], rg[k * 3 + 2], col)
		ringCold += float(Time.get_ticks_usec() - t0) / 10000.0
		t0 = Time.get_ticks_usec()
		for k in range(n):
			WorldBones.read(P, rg[k * 3], rg[k * 3 + 1], rg[k * 3 + 2], col)
		ringWarm += float(Time.get_ticks_usec() - t0) / 10000.0
	print("COST a node column, the field's node not yet read: %.1f us; the field warm: %.1f us; a column read from the cache (four nodes blended): %.1f us; a bed read: %.2f us" % [cold, warmField, cached, bedUs])
	print("COST a blow's ring of %d columns: %.2f ms with nothing read, %.2f ms warm" % [n, ringCold, ringWarm])
	WorldFieldCache.enabledOverride = -1
	print("BONES: %d check(s) failed" % fails)
	end_check(0 if fails == 0 else 1)
