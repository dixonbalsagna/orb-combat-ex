extends "res://sim/world/tools/check_base.gd"
# No water face over lower dry ground and no building under a lake, on every planet of the pool at the three sizes (World, GB-011, 2026-11-28; sim/world/waterrec.gd). From the repo root:
#   godot --headless --path . --script res://sim/world/tools/lake_pool_check.gd -- [--negative-control] [--touches]
# For each planet of data/biomes/world.json's pool at small, medium and big (the fixed touch-down; --touches: all of the pool's), on the match's own records and ground: no building holds more than 1 unit of lake
# or river water at its centre or the middle of a side of its footprint; and across every lake's reach, on a grid of 64 units, no point under more than FACE units of water stands beside a dry point whose ground is
# more than FACE under its surface (a standing wall of water). Across the pool there are still lakes. --negative-control is the lakes as they were (no spill, no dig, no trim, no draw-down): the rows must fail.
var fails: int = 0
var negative: bool = false
const FACE: float = 37.5   # half a body
const STEP: float = 64.0


func ok(c: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if c else "FAIL", what])
	if not c:
		fails += 1


## At q: the direction of the match's first line and the direction across it, both of length 1.
func _lineAxes(S: SimState, q: Array) -> Array:
	var f = S.frame0 if S.frame0 != null else S.frame
	var n: Array = [f.ty * f.pz - f.tz * f.py, f.tz * f.px - f.tx * f.pz, f.tx * f.py - f.ty * f.px]
	var a: Array = [n[1] * q[2] - n[2] * q[1], n[2] * q[0] - n[0] * q[2], n[0] * q[1] - n[1] * q[0]]
	var l: float = sqrt(a[0] * a[0] + a[1] * a[1] + a[2] * a[2])
	if l < 1.0e-9:
		return _basis(q)
	a = [a[0] / l, a[1] / l, a[2] / l]
	return [a, [q[1] * a[2] - q[2] * a[1], q[2] * a[0] - q[0] * a[2], q[0] * a[1] - q[1] * a[0]]]


func _point(q: Array, a: float, b: float, e1: Array, e2: Array) -> Array:
	var p: Array = [q[0] + e1[0] * a + e2[0] * b, q[1] + e1[1] * a + e2[1] * b, q[2] + e1[2] * a + e2[2] * b]
	var l: float = sqrt(p[0] * p[0] + p[1] * p[1] + p[2] * p[2])
	return [p[0] / l, p[1] / l, p[2] / l]


func _basis(q: Array) -> Array:
	var up: Array = [0.0, 0.0, 1.0] if absf(q[2]) < 0.9 else [1.0, 0.0, 0.0]
	var e1: Array = [q[1] * up[2] - q[2] * up[1], q[2] * up[0] - q[0] * up[2], q[0] * up[1] - q[1] * up[0]]
	var l: float = sqrt(e1[0] * e1[0] + e1[1] * e1[1] + e1[2] * e1[2])
	e1 = [e1[0] / l, e1[1] / l, e1[2] / l]
	return [e1, [q[1] * e1[2] - q[2] * e1[1], q[2] * e1[0] - q[0] * e1[2], q[0] * e1[1] - q[1] * e1[0]]]


func _water(S: SimState, P, q: Array) -> Array:
	var h: float = WorldField.applyRecords(S, q[0], q[1], q[2], WorldField.height(P, q[0], q[1], q[2]), P)
	return [WorldField.recordWater(S, q[0], q[1], q[2], h, P), h]


## {"drowned": buildings with water, "faces": count, "worst": the highest, "wet": wet grid points, "lakes": lakes with water, "buildings"}
func _config(planet: int, size: String, touch: int) -> Dictionary:
	WorldClimate.useGen(3)
	WorldPlanet.forget()
	var S := SimCore.createSim()
	SimCore.newMatch(S, 5, {"p1": false, "p2": false}, {"intro": false, "horde": false, "planet": planet, "touch": touch, "planetGen": 3, "planetSize": size})
	if S.frame == null or S.bDir.size() != S.buildings.size() * 3:   # no field world at this size (its ring is not one the field holds): the strip, with no lake records
		var nf: Dictionary = {"field": false, "buildings": S.buildings.size()}
		SimCore.dispose(S)
		return nf
	var P = WorldPlanet.make(planet)
	var R: float = SimConst.PLANET_NC * SimConst.COL / (2.0 * SimMathx.PI)
	var drowned: int = 0
	for i in range(S.buildings.size()):
		var q: Array = [S.bDir[3 * i], S.bDir[3 * i + 1], S.bDir[3 * i + 2]]
		var half: float = 0.5 * float(S.buildings[i].w) / R   # its footprint: w along the line, d across it, middle, ends and corners
		var deep: float = 0.5 * float(S.buildings[i].g.d) / R
		var e: Array = _lineAxes(S, q)
		for off in [[0.0, 0.0], [1.0, 0.0], [-1.0, 0.0], [0.0, 1.0], [0.0, -1.0], [1.0, 1.0], [1.0, -1.0], [-1.0, 1.0], [-1.0, -1.0], [0.5, 0.0], [-0.5, 0.0]]:
			var p: Array = _point(q, float(off[0]) * half, float(off[1]) * deep, e[0], e[1])
			var near: Array = WorldWaterRec.near(S, p[0], p[1], p[2])
			var any: bool = false
			for rec in near:
				if rec.k == "lake" or rec.k == "river":
					any = true
			if any and float(_water(S, P, p)[0]) > 1.0:
				drowned += 1
				break
	var faces: int = 0
	var worst: float = 0.0
	var wet: int = 0
	var lakes: int = 0
	for rec in S.fieldRecs:
		if rec.k != "lake" or (rec.nodes as Dictionary).is_empty():
			continue
		var c: Array = rec.c
		var e: Array = _basis(c)
		var n: int = int(ceil(float(rec.r) / STEP))
		var prev: Array = []
		prev.resize(2 * n + 1)
		var mine: int = 0
		for iy in range(-n, n + 1):
			var left: Array = []
			for ix in range(-n, n + 1):
				var q: Array = _point(c, float(ix) * STEP / R, float(iy) * STEP / R, e[0], e[1])
				var here: Array = _water(S, P, q)
				if float(here[0]) > 0.0:
					wet += 1
					mine += 1
				for other in [left, prev[ix + n] if prev[ix + n] != null else []]:
					if other.is_empty():
						continue
					for pair in [[here, other], [other, here]]:
						var w: Array = pair[0]
						var d: Array = pair[1]
						if float(w[0]) > FACE and float(d[0]) <= 0.0:
							var drop: float = float(w[1]) + float(w[0]) - float(d[1])
							if drop > FACE:
								faces += 1
								worst = maxf(worst, drop)
				left = here
				prev[ix + n] = here
		if mine > 20:
			lakes += 1
	var out: Dictionary = {"field": true, "drowned": drowned, "faces": faces, "worst": worst, "wet": wet, "lakes": lakes, "buildings": S.buildings.size()}
	SimCore.dispose(S)
	return out


func _init() -> void:
	var args: Array = Array(OS.get_cmdline_user_args())
	negative = args.has("--negative-control")
	WorldFieldCache.enabledOverride = 0
	if negative:
		WorldWaterRec.spillOverride = 0
		WorldWaterRec.digOverride = 0
		WorldWaterRec.drainOverride = 0
		WorldPlan.lakeMaxOverride = -1.0
	WorldPlanetSize.heldOverride = true   # the three sizes, offered or held
	var w: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/biomes/world.json"))
	var pool: Array = (w.random.pool as Array).map(func(x): return int(x))
	if not pool.has(int(w.fixed.planet)):
		pool.append(int(w.fixed.planet))
	var touches: Array = (w.random.touches as Array).map(func(x): return int(x)) if args.has("--touches") else [int(w.fixed.touch)]
	var lakes_all: int = 0
	var wet_all: int = 0
	var not_field: Array = []
	for planet in pool:
		for size in ["small", "medium", "big"]:
			for touch in touches:
				var r: Dictionary = _config(planet, size, touch)
				if not bool(r.field):
					not_field.append("planet %d %s touch %d (%d buildings)" % [planet, size, touch, r.buildings])
					continue
				lakes_all += int(r.lakes)
				wet_all += int(r.wet)
				ok(r.drowned == 0 and r.faces == 0, "planet %d %s touch %d: %d buildings, %d under water; %d standing faces (worst %d); %d lakes, %d wet points" % [planet, size, touch, r.buildings, r.drowned, r.faces, int(r.worst), r.lakes, r.wet])
	if not not_field.is_empty():
		print("  note  not played on the field, so no lake record to check (the strip): %s" % ", ".join(PackedStringArray(not_field)))
	ok(lakes_all >= pool.size() and wet_all >= 2000 * pool.size(), "there are still lakes: %d with water across the pool's planets and sizes, %d wet grid points (a lake per planet and 2,000 points per planet at the least)" % [lakes_all, wet_all])
	print("LAKEPOOL: %d check(s) failed%s" % [fails, " (negative control)" if negative else ""])
	end_check(0)
