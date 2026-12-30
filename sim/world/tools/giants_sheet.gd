extends SceneTree
## The giants' sheet and figures (data/biomes/giants.json): each planet made with no giant and with the rule's, printed as height grids and profiles that giants_sheet.mjs draws. Headless.
##   godot --headless --path . --script res://sim/world/tools/giants_sheet.gd -- --size=big --seeds=1,2,3 [--rise=4000]
## Run node tools/orb-state.mjs . first, so the planets are the new ones. --rise other than giants.json's.

const FOOT := 0.35   # radians round a summit that the figures are read in
const MW := 160
const MH := 80
const PN := 481

var bad: bool = false


func ok(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FAIL ") + what)
	bad = bad or not cond


func _arg(name: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % name):
			return a.get_slice("=", 1)
	return fallback


func _make(seed: int, giants: bool, rise: float) -> WorldPlanet.Planet:
	WorldDeep.setOn(true)
	WorldRanges.setOn(true, 0)
	WorldRanges.setGiantRule(giants, rise)
	return WorldPlanet.make(seed)


func _h(P: WorldPlanet.Planet, v: Vector3) -> float:
	return WorldField.height(P, v.x, v.y, v.z)


## The giant's peak point and numbers, from the planet's own list: [point, [pair, along, off, share]] (empty: none).
func _giant(P: WorldPlanet.Planet) -> Array:
	var pl = P.plates
	if pl == null or pl.giants.is_empty():
		return []
	var g: PackedFloat64Array = pl.giants
	var o: int = int(g[0]) * WorldRanges.PAIR
	var T: PackedFloat64Array = pl.pairs
	var a: float = g[1]
	var e: float = sqrt(1.0 - a * a)
	var c := [T[o + 10] * e + T[o + 4] / T[o + 7] * a, T[o + 11] * e + T[o + 5] / T[o + 7] * a, T[o + 12] * e + T[o + 6] / T[o + 7] * a]
	return [c, g.slice(0, 4)]


func _east(c: Vector3) -> Vector3:
	var u := Vector3(c.z, 0.0, -c.x)
	return Vector3.RIGHT if u.length() < 1.0e-6 else u.normalized()


func _near(c: Vector3, u: float, v: float) -> Vector3:
	var e: Vector3 = _east(c)
	return (c + e * u + c.cross(e) * v).normalized()


func _summit(P: WorldPlanet.Planet, c: Vector3) -> Array:
	var best: Vector3 = c
	var top: float = -1.0e9
	for reach in [[FOOT, 24], [FOOT / 12.0, 10]]:
		var mid: Vector3 = best
		var n: int = reach[1]
		for i in range(-n, n + 1):
			for j in range(-n, n + 1):
				var p: Vector3 = _near(mid, reach[0] * i / n, reach[0] * j / n)
				var h: float = _h(P, p)
				if h > top:
					top = h
					best = p
	return [best, top]


func _map(P: WorldPlanet.Planet, seed: int, state: String) -> void:
	var out := PackedByteArray()
	out.resize(MW * MH)
	for j in range(MH):
		var lat: float = PI * (0.5 - (j + 0.5) / MH)
		for i in range(MW):
			var lon: float = TAU * (i + 0.5) / MW - PI
			var h: float = _h(P, Vector3(cos(lat) * sin(lon), sin(lat), cos(lat) * cos(lon)))
			out[j * MW + i] = clampi(roundi((h + 8000.0) / 125.0), 0, 255)
	print("GS M %d %s %s" % [seed, state, Marshalls.raw_to_base64(out)])


## Heights along the east-west great circle through c: the drawn stretch (0.6 rad each way), and the share of the whole circle over each height.
func _line(P: WorldPlanet.Planet, c: Vector3, seed: int, state: String) -> Array:
	var e: Vector3 = _east(c)
	# P: the outline a player sees from the side, each column's highest point over the giant's whole depth. C: the one cut through its middle.
	var n: Vector3 = c.cross(e).normalized()
	var deep: float = 6800.0 / P.R   # a giant's radius
	var out := PackedInt32Array()
	var cut := PackedInt32Array()
	for i in range(PN):
		var t: float = 1.2 * i / (PN - 1) - 0.6
		var v: Vector3 = c * cos(t) + e * sin(t)
		cut.append(roundi(_h(P, v)))
		var top: int = cut[i]
		for j in range(-34, 35):
			var s: float = deep * float(j) / 34.0
			top = maxi(top, roundi(_h(P, v * cos(s) + n * sin(s))))
		out.append(top)
	print("GS P %d %s %s" % [seed, state, Marshalls.raw_to_base64(out.to_byte_array())])
	print("GS C %d %s %s" % [seed, state, Marshalls.raw_to_base64(cut.to_byte_array())])
	var over := [0, 0, 0, 0]
	for i in range(1440):
		var t: float = TAU * i / 1440.0
		var h: float = _h(P, c * cos(t) + e * sin(t))
		for k in range(4):
			if h > 8000.0 + 4000.0 * k:
				over[k] += 1
	return over.map(func(n): return snappedf(100.0 * n / 1440.0, 0.1))


## Steepness (degrees, over 128 units) on a grid over the footprint: [steepest, share over 45], with the heights.
func _ground(P: WorldPlanet.Planet, c: Vector3) -> Dictionary:
	var hs := PackedFloat64Array()
	var steep: float = 0.0
	var many: int = 0
	var d: float = 64.0 / P.R
	for i in range(-30, 31):
		for j in range(-30, 31):
			var p: Vector3 = _near(c, FOOT * i / 30.0, FOOT * j / 30.0)
			var e: Vector3 = _east(p)
			var n: Vector3 = p.cross(e)
			var gx: float = (_h(P, (p + e * d).normalized()) - _h(P, (p - e * d).normalized())) / 128.0
			var gy: float = (_h(P, (p + n * d).normalized()) - _h(P, (p - n * d).normalized())) / 128.0
			var deg: float = rad_to_deg(atan(sqrt(gx * gx + gy * gy)))
			steep = maxf(steep, deg)
			if deg > 45.0:
				many += 1
			hs.append(_h(P, p))
	return {"h": hs, "steep": snappedf(steep, 0.1), "over45": snappedf(100.0 * many / 3721.0, 0.1)}


func _places(P: WorldPlanet.Planet, c: Vector3) -> Dictionary:
	var near: float = 1.0e18
	var within := 0
	for i in range(P.n):
		if P.kind[i] != WorldPlanet.KIND_CITY and P.kind[i] != WorldPlanet.KIND_TOWN:
			continue
		var a: float = acos(clampf(c.dot(Vector3(P.px[i], P.py[i], P.pz[i])), -1.0, 1.0))
		near = minf(near, a * P.R)
		if a < FOOT:
			within += 1
	return {"nearest": roundi(near), "within": within}


func _raised(off: WorldPlanet.Planet, on: WorldPlanet.Planet, c: Vector3) -> int:
	var n := 0
	for i in range(off.n):
		if off.kind[i] != WorldPlanet.KIND_CITY and off.kind[i] != WorldPlanet.KIND_TOWN:
			continue
		var p := Vector3(off.px[i], off.py[i], off.pz[i])
		if acos(clampf(c.dot(p), -1.0, 1.0)) < FOOT and _h(on, p) - _h(off, p) > 100.0:
			n += 1
	return n


func _init() -> void:
	var size: String = _arg("size", "big")
	SimConst.setPlanet(WorldPlanetSize.colsOf({"planet": 1, "planetGen": 3, "planetSize": size}))
	WorldRanges.isOn()
	ok(WorldRanges.dataErrors().is_empty(), "ranges.json and giants.json load: %s" % str(WorldRanges.dataErrors()))
	var over: float = float(_arg("rise", "-1"))   # (the rise asked for; -1: the file's)
	var seeds: PackedStringArray = _arg("seeds", "1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18").split(",", false)
	var chosen: int = 0
	for s in seeds:
		var seed: int = int(s)
		var off: WorldPlanet.Planet = _make(seed, false, over)
		_h(off, Vector3.FORWARD)
		ok(off.plates.giants.is_empty(), "planet %d with the rule off has no giant" % seed)
		var was: String = WorldPlanetCache.digest(off)
		_map(off, seed, "off")
		var on: WorldPlanet.Planet = _make(seed, true, over)
		_h(on, Vector3.FORWARD)
		var g: Array = _giant(on)
		if g.is_empty():
			ok(false, "planet %d with the rule on has a giant" % seed)
			continue
		var c := Vector3(g[0][0], g[0][1], g[0][2]).normalized()
		var one: PackedFloat64Array = g[1]
		var told: Dictionary = on.plates.told
		var rise: float = float(WorldRanges.rule.rise)
		var top: Array = _summit(on, c)
		var at: Vector3 = top[0]
		_map(on, seed, "on")
		var lineOn: Array = _line(on, at, seed, "on")
		var gOn: Dictionary = _ground(on, at)
		var pOn: Dictionary = _places(on, at)
		WorldRanges.setGiantRule(false)
		var offAgain: WorldPlanet.Planet = _make(seed, false, over)
		ok(WorldPlanetCache.digest(offAgain) == was, "planet %d is the same to the bit with the rule switched off again" % seed)
		var lineOff: Array = _line(offAgain, at, seed, "off")
		var gOff: Dictionary = _ground(offAgain, at)
		var sea := 0
		for i in range(gOff.h.size()):
			if gOff.h[i] < 0.0 and gOn.h[i] >= 0.0:
				sea += 1
		var raised: int = _raised(offAgain, on, at)   # (each planet keeps the giants it was made with)
		chosen += 1
		print("PLACE planet %d: natural summit %.0f, the highest of %d places %.0f" % [seed, told.natural, told.places, told.highest])
		print("GS G %d %s" % [seed, JSON.stringify({"crown": snappedf(on.plates.told.get("crown", -1.0), 0.01), "lat": snappedf(rad_to_deg(asin(clampf(at.y, -1.0, 1.0))), 0.1), "lon": snappedf(rad_to_deg(atan2(at.x, at.z)), 0.1),
				"natural": roundi(told.natural), "highest": roundi(told.highest), "rise": roundi(rise),
				"summit": roundi(top[1]), "summitOff": roundi(_summit(offAgain, c)[1]), "steep": gOn.steep, "steepOff": gOff.steep, "over45": gOn.over45, "over45Off": gOff.over45,
				"places": pOn.within, "nearest": pOn.nearest, "placesRaised": raised, "seaFilled": snappedf(100.0 * sea / 3721.0, 0.1), "circleOver": lineOn, "circleOverOff": lineOff})])
		print("RISE planet %d: built summit %.0f, natural %.0f, asked %.0f over it" % [seed, top[1], told.natural, rise])
		ok(top[1] < SimConst.CEILING, "planet %d's summit %.0f is under the flight ceiling %.0f" % [seed, top[1], SimConst.CEILING])
	if seeds.has("3"):   # why big planet 3 is other ground than research's: the same planet with World's own range numbers at the values that leave the JavaScript's ground
		var mine: Dictionary = {}
		var plain: Dictionary = {"cross": 0.0, "uneven": 0.0, "swellLo": 1.0, "swellHi": 1.0, "breaks": 0.0, "spur": 0.0, "topFrom": 0.0, "topCap": 0.0}
		var with_: WorldPlanet.Planet = _make(3, false, over)
		_h(with_, Vector3.FORWARD)
		var at: Vector3 = Vector3(cos(deg_to_rad(-1.0)) * sin(deg_to_rad(-34.1)), sin(deg_to_rad(-1.0)), cos(deg_to_rad(-1.0)) * cos(deg_to_rad(-34.1)))
		var a: float = _summit(with_, at)[1]
		for k in plain:
			mine[k] = WorldRanges._n.get(k)
			WorldRanges._n.set(k, plain[k])
		WorldPlanet.forget()
		var bare: WorldPlanet.Planet = WorldPlanet.make(3)
		_h(bare, Vector3.FORWARD)
		var b: float = _summit(bare, at)[1]
		for k in mine:
			WorldRanges._n.set(k, mine[k])
		WorldPlanet.forget()
		print("OWN planet 3 at %s: highest ground within %.2f rad of the first giant's place: %.0f as the game has it, %.0f with World's own range numbers out (research's rule)" % [size, FOOT, a, b])
	ok(chosen == seeds.size(), "every planet asked has its giant (%d of %d)" % [chosen, seeds.size()])
	print("GIANTS SHEET: size %s, rise %s: %s" % [size, _arg("rise", "the file's"), "1 check(s) failed" if bad else "done"])
	quit(1 if bad else 0)
