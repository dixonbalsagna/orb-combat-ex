extends "res://sim/world/tools/check_base.gd"
# The chains of peaks (WorldRanges, data/biomes/ranges.json) against the JavaScript they were made in (ranges_vectors.json, from research/planet-gen/gen/game.mjs by ranges_vectors.mjs), bit for bit; then what they must
# not do: change a planet while they are off, step, or read differently for where the last reading was.
#   godot --headless --path . --script res://sim/world/tools/ranges_check.gd [-- --negative-control]     (the control reads every planet with the switch off and stops after the comparisons: the six with chains and giants must fail, and nothing else)
const OWN := {"cross": 0.0, "uneven": 0.0, "swellLo": 1.0, "swellHi": 1.0, "breaks": 0.0, "spur": 0.0, "topFrom": 0.0, "topCap": 0.0}   # World's own numbers, each at the value that leaves the JavaScript's chains as they are
const WAYS := ["own", "chains", "giants"]
var fails: int = 0


func ok(c: bool, w: String) -> void:
	print("  %s  %s" % ["ok  " if c else "FAIL", w])
	if not c:
		fails += 1


func _doubles(hex: String) -> PackedFloat64Array:
	return hex.hex_decode().to_float64_array()


func _use(way: String) -> void:
	WorldRanges.setOn(way != "own", 2 if way == "giants" else 0)


## The ground d units along the direction `way` from the place u.
func _along(P: WorldPlanet.Planet, u: Array, way: Array, d: float) -> float:
	var x: float = u[0] + way[0] * d / P.R
	var y: float = u[1] + way[1] * d / P.R
	var z: float = u[2] + way[2] * d / P.R
	var n: float = sqrt(x * x + y * y + z * z)
	return WorldPlanet.ground(P, x / n, y / n, z / n)


# The steps along a walk of 2,400 units, read every half unit: [how many, the highest]. Where two reads differ by over half a unit, the gap is halved toward the larger difference; what is left after 40 halvings is a step.
# The reads have to be this close: at 60 units apart a steep slope outweighs a step, the halving follows the slope, and half of the planted steps below are missed.
func _steps(at: Callable) -> Array:
	var steps: int = 0
	var worst: float = 0.0
	var prev: float = at.call(0.0)
	for m in range(1, 4801):
		var lo: float = 0.5 * (m - 1)
		var hi: float = 0.5 * m
		var hl: float = prev
		var hh: float = at.call(hi)
		prev = hh
		for q in range(40):
			if absf(hh - hl) <= 0.5:
				break
			var mid: float = (lo + hi) * 0.5
			var g: float = at.call(mid)
			if absf(g - hl) >= absf(hh - g):
				hi = mid
				hh = g
			else:
				lo = mid
				hl = g
		if not (absf(hh - hl) <= 0.5):
			steps += 1
			worst = maxf(worst, absf(hh - hl))
	return [steps, worst]


func _init() -> void:
	var control: bool = OS.get_cmdline_user_args().has("--negative-control")
	ok(WorldRanges.dataErrors().is_empty(), "ranges.json is clean (%s)" % str(WorldRanges.dataErrors()))
	var ref = JSON.parse_string(FileAccess.get_file_as_string("res://sim/world/tools/ranges_vectors.json"))
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/biomes/ranges.json"))
	ok((WorldRanges.on == null) == (not d.enabled) and (WorldRanges.tag() == "") == (not d.enabled), "the file's switch is in force (%s); while it is off it is in no data hash" % ("on" if d.enabled else "off"))
	var bad: Array = []
	for k in WorldRanges.KEYS:
		if not d.has(k) or (not OWN.has(k) and (not ref.numbers.has(k) or float(d[k]) != float(ref.numbers[k]))):
			bad.append(k)
	ok(bad.is_empty() and ref.numbers.size() == WorldRanges.KEYS.size() - OWN.size(), "the file's %d numbers are Research's, and %d more are World's own (%s)" % [ref.numbers.size(), OWN.size(), str(bad)])
	WorldClimate.useGen(2)
	var wasB: bool = WorldLand.plateB()
	WorldLand.setB(false)
	WorldRanges.setOn(false)   # (reads the file)
	var mine: Dictionary = {}   # the JavaScript has none of World's own numbers: the comparison is made without them, and they are checked apart, in _own
	for k in OWN:
		mine[k] = WorldRanges._n.get(k)
		WorldRanges._n.set(k, OWN[k])
	var keys: Dictionary = {}
	var kept: Dictionary = {}
	for way in WAYS:
		_use(way if not control else "own")
		keys[way] = WorldPlanet.dataHash()
		for rs in ref.seeds:
			var P := WorldPlanet.make(int(rs.seed))
			var h: PackedFloat64Array = _doubles(rs[way].h)
			var sr: PackedFloat64Array = _doubles(rs[way].range)
			var sf: PackedFloat64Array = _doubles(rs[way].rift)
			var got := PackedFloat64Array()
			var exact: int = 0
			var strong: int = 0
			var worst: float = 0.0
			for i in range(rs.k.size()):
				var u: Array = WorldPlateB._randUnit(int(rs.seed), 9999, int(rs.k[i]))
				got.append(WorldPlanet.ground(P, u[0], u[1], u[2]))
				var st: PackedFloat64Array = WorldLand.strengthAt(P, u[0], u[1], u[2])
				exact += 1 if got[i] == h[i] else 0
				strong += 1 if st[0] == sr[i] and st[1] == sf[i] else 0
				worst = maxf(worst, absf(got[i] - h[i]))
			kept["%s%d" % [way, int(rs.seed)]] = got
			ok(h.size() == 300 and exact == h.size() and strong == h.size(), "%s, planet %d: %d of %d heights and %d strengths are the JavaScript's to the last bit (largest difference %s units)" % [way, int(rs.seed), exact, h.size(), strong, String.num_scientific(worst)])
	if not control:
		_rest(ref, keys, kept)
		_own(ref, mine)
	for k in OWN:
		WorldRanges._n.set(k, mine[k])
	WorldRanges.setOn(d.enabled)
	WorldLand.setB(wasB)
	WorldClimate.useGen(0)
	WorldPlanet.forget()
	print("RANGES: %d check(s) failed" % fails)
	end_check(1 if fails > 0 else 0)


## World's own numbers: the share of the crossing stack only raises; with them all, the ranges break and stand unevenly, and no summit drops far under the one today's ranges give nor becomes a giant.
func _heights(seed_: int, ks: Array) -> PackedFloat64Array:
	_use("chains")
	var P := WorldPlanet.make(seed_)
	var row := PackedFloat64Array()
	for k in ks:
		var u: Array = WorldPlateB._randUnit(seed_, 9999, int(k))
		row.append(WorldPlanet.ground(P, u[0], u[1], u[2]))
	return row


func _own(ref: Dictionary, mine: Dictionary) -> void:
	var lower: int = 0
	var higher: int = 0
	var broken: int = 0
	var raised: int = 0
	for rs in ref.seeds:
		var plain: PackedFloat64Array = _heights(int(rs.seed), rs.k)
		WorldRanges._n.cross = mine.cross
		var stacked: PackedFloat64Array = _heights(int(rs.seed), rs.k)
		for k in OWN:
			WorldRanges._n.set(k, mine[k])
		var all: PackedFloat64Array = _heights(int(rs.seed), rs.k)
		for k in OWN:
			WorldRanges._n.set(k, OWN[k])
		for i in range(rs.k.size()):
			lower += 1 if stacked[i] < plain[i] else 0
			higher += 1 if stacked[i] > plain[i] else 0
			broken += 1 if plain[i] > 2000.0 and all[i] < 0.5 * plain[i] else 0
			raised += 1 if all[i] > plain[i] + 500.0 else 0
	ok(mine.cross > 0.0 and lower == 0 and higher > 20, "the share of the crossing stack (%s) lowers no point and raises the ground where ranges cross (%d of %d points)" % [str(mine.cross), higher, 300 * ref.seeds.size()])
	ok(broken > 5 and raised > 5, "with all of World's numbers the ranges stand unevenly: %d points of the plain chains at under half their height, %d at 500 units over" % [broken, raised])
	for k in OWN:
		WorldRanges._n.set(k, mine[k])
	var most: float = 0.0
	var low: Array = []
	var today: float = 0.0
	var all_: PackedStringArray = []
	for planet in range(1, 13):
		var top: Array = []
		for way in ["own", "chains"]:
			_use(way)
			top.append(_summit(WorldPlanet.make(planet)))
		most = maxf(most, top[1])
		today = maxf(today, top[0])
		all_.append("%d: %d to %d" % [planet, int(top[0]), int(top[1])])
		if top[1] < 0.8 * top[0]:
			low.append("planet %d: %d of %d" % [planet, int(top[1]), int(top[0])])
	print("  note  highest summit, today to now: %s" % ", ".join(all_))
	ok(low.is_empty() and most <= today * 1.02, "twelve planets: every highest summit is at least four fifths of the one today's ranges give (%s), and none tops today's tallest, %d (highest %d)" % [str(low), int(today), int(most)])
	for k in OWN:
		WorldRanges._n.set(k, OWN[k])


## The highest ground found: a coarse grid of the sphere, then closer round the best.
func _summit(P: WorldPlanet.Planet) -> float:
	var best: float = -1.0e18
	var at := Vector2.ZERO
	var span: float = PI / 180.0
	for j in range(180):
		for i in range(360):
			var lat: float = -0.5 * PI + (float(j) + 0.5) * span
			var lon: float = float(i) * span
			var h: float = WorldPlanet.ground(P, cos(lat) * cos(lon), sin(lat), cos(lat) * sin(lon))
			if h > best:
				best = h
				at = Vector2(lon, lat)
	for pass_ in range(3):
		span *= 0.25
		var c: Vector2 = at
		for j2 in range(-4, 5):
			for i2 in range(-4, 5):
				var lat2: float = c.y + float(j2) * span
				var lon2: float = c.x + float(i2) * span
				var h2: float = WorldPlanet.ground(P, cos(lat2) * cos(lon2), sin(lat2), cos(lat2) * sin(lon2))
				if h2 > best:
					best = h2
					at = Vector2(lon2, lat2)
	return best


func _rest(ref: Dictionary, keys: Dictionary, kept: Dictionary) -> void:
	ok(keys.own != keys.chains and keys.chains != keys.giants and keys.own != keys.giants, "off, on and on with giants each have a data hash of their own")
	var ks: Array = ref.seeds[0].k
	# read in another order, on a planet object of its own: a pure function of the seed and the place
	_use("giants")
	var P := WorldPlanet.make(3)
	var again: bool = true
	for i in range(ks.size() - 1, -1, -1):
		var u: Array = WorldPlateB._randUnit(3, 9999, int(ks[i]))
		if WorldPlanet.ground(P, u[0], u[1], u[2]) != kept.giants3[i]:
			again = false
	ok(again, "a new planet object read backwards gives the same heights")
	# the short list of plates: a ring's columns in a row, read as a match reads them and with the list made anew for each
	for seed in [3, 7]:
		var A := WorldPlanet.make(seed)
		var same: int = 0
		var raised: int = 0
		var made: int = 0
		var fast := PackedFloat64Array()
		var pts: Array = []
		for y in [0.1, -0.45, 0.68]:
			var c: float = sqrt(1.0 - y * y)
			for k in range(0, 4800, 3):
				var lon: float = float(k) / 4800.0 * SimMathx.TAU
				pts.append([c * SimDetMath.cos(lon), y, c * SimDetMath.sin(lon)])
		var last: float = -9.0
		for u in pts:
			fast.append(WorldPlanet.ground(A, u[0], u[1], u[2]))
			if A.plates.lx != last:
				made += 1
				last = A.plates.lx
		for k in range(pts.size()):
			A.plates.lr2 = -1.0
			var g: float = WorldPlanet.ground(A, pts[k][0], pts[k][1], pts[k][2])
			same += 1 if g == fast[k] else 0
			raised += 1 if WorldLand._rA > 0.0 else 0
		ok(same == pts.size() and raised > 300 and made < pts.size() / 2, "planet %d: %d of %d heights round three rings are the same with the plates near the last reading remembered (%d lists made) and forgotten each time; %d stand on a range" % [seed, same, pts.size(), made, raised])
	# the giants: two of them, each higher than the chains by a good part of giantH, and nothing changed far from them
	_use("chains")
	var P1 := WorldPlanet.make(3)
	WorldPlanet.ground(P1, 1.0, 0.0, 0.0)
	_use("giants")
	var P2 := WorldPlanet.make(3)
	WorldPlanet.ground(P2, 1.0, 0.0, 0.0)
	ok(P1.plates.giants.is_empty() and P2.plates.giants.size() == 2 * WorldRanges.BIG and P2.plates.giants[0] != P2.plates.giants[WorldRanges.BIG], "no giants asked, none made; two asked, two made, on two edges")
	var most: float = 0.0
	var moved: int = 0
	var down: int = 0
	for k in range(6000):
		var u: Array = WorldPlateB._randUnit(3, 8888, k)
		var g1: float = WorldPlanet.ground(P1, u[0], u[1], u[2])   # (a planet keeps the giants it was made with)
		var g2: float = WorldPlanet.ground(P2, u[0], u[1], u[2])
		most = maxf(most, g2 - g1)
		moved += 1 if g2 != g1 else 0
		down += 1 if g2 < g1 - 500.0 else 0
	ok(most > 0.4 * WorldRanges._n.giantH and moved > 0 and moved < 600 and down == 0, "planet 3's two giants raise the ground by up to %.0f units, over %.1f%% of the planet" % [most, moved / 60.0])
	# no step in the ground: a walk east and one north from every twentieth of planet 3's places on a range. Some are walked again with a step of 5 units planted, which the search has to find.
	# (research/planet-gen/check-walk.mjs walks from all of them on three planets; the heights are the same to the last bit.)
	for way in ["chains", "giants"]:
		_use(way)
		var P3 := WorldPlanet.make(3)
		var steps: int = 0
		var worst: float = 0.0
		var walks: int = 0
		var planted: int = 0
		var seen: int = 0
		for i in range(60, ks.size(), 20):
			var u: Array = WorldPlateB._randUnit(3, 9999, int(ks[i]))
			var l: float = sqrt(u[0] * u[0] + u[2] * u[2])
			if l < 0.2:
				continue
			for to in [[-u[2] / l, 0.0, u[0] / l], [-u[0] * u[1] / l, l, -u[2] * u[1] / l]]:
				walks += 1
				var r: Array = _steps(func(dist: float) -> float: return _along(P3, u, to, dist))
				steps += r[0]
				worst = maxf(worst, r[1])
				if walks % 4 == 0:
					planted += 1
					var t: Array = _steps(func(dist: float) -> float: return _along(P3, u, to, dist) + (5.0 if dist > 1234.5 else 0.0))
					seen += 1 if t[0] == r[0] + 1 and t[1] > 4.5 else 0
		ok(steps == 0 and walks >= 20, "%s: no step in the ground along %d walks over planet 3's ranges (%d found, the highest %.1f units)" % [way, walks, steps, worst])
		ok(planted >= 5 and seen == planted, "%s: and the search finds a step of 5 units planted in %d of %d of those walks" % [way, seen, planted])
	# Research's plates (land.json b) raise their own ranges: with them on, this file is not read
	WorldLand.setB(true)
	WorldRanges.setOn(false)
	var kb: String = WorldPlanet.dataHash()
	WorldRanges.setOn(true)
	ok(WorldLand.plateB() and WorldRanges.on != null and WorldPlanet.dataHash() == kb, "with Research's plates on, the switch changes no hash")
	WorldLand.setB(false)
