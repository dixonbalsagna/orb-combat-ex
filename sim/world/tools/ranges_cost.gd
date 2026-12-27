extends "res://sim/world/tools/check_base.gd"
# What a planet costs with land.gd's own ranges (own), with the chains of peaks (chains) and with two giants among them (giants): ground reads at random places, on the ranges and round a ring, a column at a time; a planet's
# set-up (plates, climate grid); the survey of a ring (evalCircle: 96 surface reads) and a ring's slice; and a whole generation 3 planet as a match loads it, without its ring (SimPlanetLoad: set-up, rivers, places and the
# bake of its field), nothing kept from the disk. Every way reads the same places and the same rings. The ways take turns, and the best of the rounds counts (the least disturbed one).
#   godot --headless --path . --script res://sim/world/tools/ranges_cost.gd -- [--seeds=3,4,7] [--rounds=5] [--reads=4000]
# On a busy machine the best rounds are upper bounds. The difference between two ways is worth more than either figure.
const WAYS := ["own", "chains", "giants"]
const PARTS := ["set-up ms", "random us", "ranges us", "ring us", "survey ms", "slice ms", "gen 3 load ms"]


func _use(way: String) -> void:
	WorldRanges.setOn(way != "own", 2 if way == "giants" else 0)   # forgets the made planets


func _read(P: WorldPlanet.Planet, pts: PackedFloat64Array) -> float:
	var n: int = pts.size() / 3
	var t0: int = Time.get_ticks_usec()
	for i in range(n):
		WorldPlanet.ground(P, pts[3 * i], pts[3 * i + 1], pts[3 * i + 2])
	return float(Time.get_ticks_usec() - t0) / float(n)


func _init() -> void:
	var opt: Dictionary = {"seeds": "3,4,7", "rounds": "5", "reads": "4000"}
	for a in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=")
		if kv.size() == 2 and opt.has(kv[0]):
			opt[kv[0]] = kv[1]
	var seeds: Array = Array(opt.seeds.split(",")).map(func(v): return int(v))
	var reads: int = int(opt.reads)
	SimPlanetLoad.strict = false
	WorldClimate.useGen(2)
	SimConst.setArena(SimConst.PLANET_NC)
	# the same places for every way: anywhere; where the chains move the ground by over 50 units; round a ring
	var where: Dictionary = {}
	var rings: Dictionary = {}
	for sd in seeds:
		var any := PackedFloat64Array()
		var high := PackedFloat64Array()
		var ring := PackedFloat64Array()
		_use("own")
		var P0 := WorldPlanet.make(sd)
		var own := PackedFloat64Array()
		var cand: Array = []
		for k in range(reads * 4):
			var u: Array = WorldPlateB._randUnit(sd, 7777, k)
			cand.append(u)
			own.append(WorldPlanet.ground(P0, u[0], u[1], u[2]))
			if k < reads:
				any.append_array(PackedFloat64Array(u))
		var T: Array = WorldPlanet.touchPoint(P0, 0)
		rings[sd] = [T, WorldPlanet.candidates(P0, T, 0, PackedByteArray()).slice(0, 6)]
		_use("chains")
		var P1 := WorldPlanet.make(sd)
		for k in range(cand.size()):
			if high.size() < reads * 3 and absf(WorldPlanet.ground(P1, cand[k][0], cand[k][1], cand[k][2]) - own[k]) > 50.0:
				high.append_array(PackedFloat64Array(cand[k]))
		for k in range(reads):
			var lon: float = float(k) / float(SimConst.PLANET_NC) * SimMathx.TAU   # a planet's own columns, 32 units apart
			ring.append_array(PackedFloat64Array([0.96 * SimDetMath.cos(lon), 0.28, 0.96 * SimDetMath.sin(lon)]))
		where[sd] = [any, high, ring]
		print("planet %d: %d places on ranges, %d rings to survey" % [sd, high.size() / 3, rings[sd][1].size()])
	var best: Dictionary = {}
	for r in range(int(opt.rounds)):
		for wi in range(WAYS.size()):
			var way: String = WAYS[(wi + r) % WAYS.size()]
			for sd in seeds:
				_use(way)
				var row: Array = []
				var t0: int = Time.get_ticks_usec()
				var P := WorldPlanet.make(sd)
				WorldClimate.gridOf(P)
				WorldLand.platesOf(P)
				row.append(float(Time.get_ticks_usec() - t0) / 1000.0)
				for w in where[sd]:
					row.append(_read(P, w))
				var circles: Array = rings[sd][1]
				t0 = Time.get_ticks_usec()
				for circ in circles:
					WorldPlanet.evalCircle(P, circ, PackedByteArray(), 0, 0)
				row.append(float(Time.get_ticks_usec() - t0) / 1000.0 / float(circles.size()))
				t0 = Time.get_ticks_usec()
				WorldPlanet.readSlice(P, WorldPlanet.ringThrough(circles[0], SimConst.NC, 1), rings[sd][0], PackedByteArray())
				row.append(float(Time.get_ticks_usec() - t0) / 1000.0)
				_use(way)
				WorldFieldCache.enabledOverride = 0
				t0 = Time.get_ticks_usec()
				SimPlanetLoad.Job.new(sd, 3, {}).finishNow()
				row.append(float(Time.get_ticks_usec() - t0) / 1000.0)
				WorldFieldCache.enabledOverride = -1
				WorldClimate.useGen(2)
				var key: String = "%s/%d" % [way, sd]
				if not best.has(key):
					best[key] = row
				else:
					for i in range(row.size()):
						best[key][i] = minf(best[key][i], row[i])
	print("way | planet | " + " | ".join(PARTS))
	for way in WAYS:
		var sum: Array = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
		for sd in seeds:
			var b: Array = best["%s/%d" % [way, sd]]
			print("%s | %d | %.0f | %.2f | %.2f | %.2f | %.2f | %.0f | %.0f" % [way, sd, b[0], b[1], b[2], b[3], b[4], b[5], b[6]])
			for i in range(PARTS.size()):
				sum[i] += b[i] / seeds.size()
		print("%s | mean | %.0f | %.2f | %.2f | %.2f | %.2f | %.0f | %.0f" % [way, sum[0], sum[1], sum[2], sum[3], sum[4], sum[5], sum[6]])
	WorldRanges.setOn(false)
	WorldClimate.useGen(0)
	WorldPlanet.forget()
	end_check()
