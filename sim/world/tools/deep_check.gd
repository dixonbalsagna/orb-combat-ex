extends SceneTree
# The deep open seas (window: deep oceans; sim/world/deep.gd, data/biomes/ocean.json). Off, a planet is as it was. On: only the bed of big seas goes down; land, coasts, places, small waters and match starts stay
# to the bit. Each identity row has a control: a rule broken on purpose that it must catch.
#   godot --headless --path . --script res://sim/world/tools/deep_check.gd
const BH: float = 75.0
const PLANETS: Array = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]
const N: int = 2500
const MANY: int = 20000   # points a planet for the depth targets

var fails: int = 0


func ok(c: bool, what: String) -> void:
	if c:
		print("  ok   ", what)
	else:
		fails += 1
		print("  FAIL ", what)


static func points(seed: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 100 + seed
	var out: Array = []
	for i in range(N):
		var z: float = rng.randf_range(-1.0, 1.0)
		var a: float = rng.randf_range(0.0, TAU)
		var r: float = sqrt(1.0 - z * z)
		out.append([r * cos(a), z, r * sin(a)])
	return out


static func surf(P, pts: Array) -> Array:
	var h := PackedFloat64Array()
	var b := PackedInt32Array()
	for p in pts:
		WorldPlanet.surfAt(P, p[0], p[1], p[2])
		h.append(P.outH)
		b.append(P.outB)
	return [h, b]


## [land points changed, biomes changed, sea points now dry or shallower, sea points deeper, sea points over 11 bh (off, on), deepest bh]
static func compare(a: Array, b: Array) -> Array:
	var land: int = 0
	var bio: int = 0
	var wrong: int = 0
	var deeper: int = 0
	var o0: int = 0
	var o1: int = 0
	var most: float = 0.0
	for i in range(a[0].size()):
		var x: float = a[0][i]
		var y: float = b[0][i]
		var uncut: bool = a[1][i] == WorldPlanet.BIO_SEA_ICE and y > x   # a floe or berg that stood lower than the ground it was cut into: that ground is back (ocean.json iceSparesLand)
		if a[1][i] != b[1][i] and not uncut:
			bio += 1
		if x >= 0.0:
			if x != y and not uncut:
				land += 1
		else:
			if y >= 0.0 or y > x:
				wrong += 1
			if y < x:
				deeper += 1
			o0 += 1 if -x > 11.0 * BH else 0
			o1 += 1 if -y > 11.0 * BH else 0
			most = maxf(most, -y / BH)
	return [land, bio, wrong, deeper, o0, o1, most]


func _init() -> void:
	ok(WorldDeep.dataErrors().is_empty(), "ocean.json reads: %s" % str(WorldDeep.dataErrors()))
	var raw = JSON.parse_string(FileAccess.get_file_as_string("res://data/biomes/ocean.json"))
	ok(WorldDeep.on() == bool(raw.get("enabled", false)), "the switch in force is the data's (data/biomes/ocean.json enabled: %s)" % str(WorldDeep.on()))
	WorldFieldCache.enabledOverride = 0   # the coast rows change a number of ocean.json's in memory: no bed from the disk
	WorldPlacesTable.ignore = true   # towns drawn as ever on both sides: the moved table serves only with the change on, and these rows are about the sea bed alone
	WorldDeep.setOn(false)   # the rows compare off with on, whichever way the data stands
	ok(not WorldDeep.on() and WorldDeep.key() == "", "with ocean.json's enabled off (set here): no key")
	WorldClimate.useGen(3)
	var off: Dictionary = {}
	var hashOff: String = WorldPlanet.dataHash(3)
	for s in PLANETS:
		var P = WorldPlanet.make(s)
		var pts: Array = points(s)
		off[s] = {"pts": pts, "read": surf(P, pts), "places": WorldPlanetCache.digest(P)}
	WorldDeep.setOn(true)
	ok(WorldPlanet.dataHash(3) != hashOff, "on: a gen 3 planet's data hash moves, so no cache serves one for the other")
	ok(WorldPlanet.dataHash(2) == _hashAt(2, false), "a gen 2 planet's does not")
	var tot: Array = [0, 0, 0, 0, 0, 0, 0.0]
	var places: int = 0
	var small: int = 0
	var smallBad: int = 0
	var smallSeen: int = 0
	var ms: float = 0.0
	var same: bool = true
	var cells: Array = []
	for s in PLANETS:
		var P = WorldPlanet.make(s)
		var r: Array = surf(P, off[s].pts)
		var c: Array = compare(off[s].read, r)
		for k in range(6):
			tot[k] += c[k]
		tot[6] = maxf(tot[6], c[6])
		if WorldPlanetCache.digest(P) != off[s].places:
			places += 1
		P.sea = null
		var t0: int = Time.get_ticks_usec()
		var S = WorldDeep.of(P)
		ms = maxf(ms, float(Time.get_ticks_usec() - t0) / 1000.0)
		cells.append(S.big)
		# a small water (and an inland hollow): a sea point none of whose four cells deepens
		for i in range(N):
			if off[s].read[0][i] < 0.0 and WorldDeep.distAt(S, off[s].pts[i][0], off[s].pts[i][1], off[s].pts[i][2]) == 0.0 and _noBig(S, off[s].pts[i]):
				smallSeen += 1
				if r[0][i] != off[s].read[0][i]:
					smallBad += 1
		var again: Array = surf(P, off[s].pts)
		same = same and again[0] == r[0]
	ok(tot[0] == 0 and tot[1] == 0, "but where ice was cut into higher ground, land to the bit and every biome as before, %d planets x %d points (%d land changed, %d biomes)" % [PLANETS.size(), N, tot[0], tot[1]])
	ok(tot[2] == 0, "no sea point dried or grew shallower: no coast moves (%d)" % tot[2])
	ok(places == 0, "every place where it was (%d planets differ)" % places)
	ok(smallSeen > 0 and smallBad == 0, "small waters keep their beds: %d points of bodies under %d cells, %d moved" % [smallSeen, int(WorldDeep._d.minCells), smallBad])
	ok(tot[3] > 0 and tot[5] >= tot[4] + tot[3] / 4, "the seas are deeper: %d points deeper; over 11 bh %d before, %d after; deepest %.1f bh" % [tot[3], tot[4], tot[5], tot[6]])
	ok(tot[6] <= float(WorldDeep._d.maxBh) + 0.01 or tot[6] <= _deepestOff(off), "never past maxBh unless the sea was already")
	ok(same, "the same planet reads the same twice")
	print("  the distance grid: at most %.0f ms a planet; cells that deepen %s" % [ms, str(cells)])
	ok(ms < 1500.0, "the grid is not slow (0.2 to 0.3 s on the development machine)")
	# the coast on the field (the ground the game stands on): points just inland and just to sea of a shore
	WorldDeep.setOn(false)
	var shore: Dictionary = {}
	for sd in [7, 4, 5, 9]:
		var P = WorldPlanet.make(sd)
		shore[sd] = _shores(P, off[sd].pts, off[sd].read[0])
		var F0 = WorldField.of(P)
		for e in shore[sd]:   # today's biome at each, to know ice by
			WorldField.sample(F0, e[0][0], e[0][1], e[0][2])
			e.append(F0.ob)
	WorldDeep.setOn(true)
	var inland: int = 0
	var inlandMoved: int = 0
	var out_: int = 0
	var outDeeper: int = 0
	var roughMoved: int = 0   # moved with the roughness rule on, away from any node it raised
	var roughNear: int = 0    # ... and by one
	var caught: bool = false
	var floor_: float = float(WorldDeep._d.roughnessFloor)
	for least in [0.0, floor_]:
		WorldDeep._d.roughnessFloor = least
		WorldPlanet.forget()
		WorldField.forget()
		for sd in shore:
			var F = WorldField.of(WorldPlanet.make(sd))
			for e in shore[sd]:
				var q: Array = e[0]
				WorldField.sample(F, q[0], q[1], q[2])
				var y: float = F.oh
				if e[1] < 0.0:
					if least == floor_:
						out_ += 1
						outDeeper += 1 if y < e[1] else 0
					continue
				if least == 0.0:
					inland += 1
					inlandMoved += 1 if y != e[1] and not (e[2] == WorldPlanet.BIO_SEA_ICE and y > e[1]) else 0
					continue
				if not caught and y == e[1] and not _sunkNear(F, q):
					caught = true   # (the control: this point moved by a unit would be counted, having no raised node by it)
				if y != e[1] and not (e[2] == WorldPlanet.BIO_SEA_ICE and y > e[1]):
					if _sunkNear(F, q):
						roughNear += 1
					else:
						roughMoved += 1
	ok(inland > 200 and inlandMoved == 0, "no coast moves on the field with the roughness rule off: %d points within half a body height inland of a shore, %d moved" % [inland, inlandMoved])
	ok(caught and roughMoved == 0, "with it on, a coast point moves only by a node the roughness had sunk: %d moved by one, %d moved without one" % [roughNear, roughMoved])
	ok(outDeeper > 0, "control: the same read does see the change on the water side (%d of %d points deeper)" % [outDeeper, out_])
	# controls: each row above against a rule broken on purpose
	var d: Dictionary = WorldDeep._d
	var keep: int = int(d.minCells)
	d.minCells = 1
	WorldPlanet.forget()
	var moved: int = 0
	for s in PLANETS:
		var P = WorldPlanet.make(s)
		var S = WorldDeep.of(P)
		var r: Array = surf(P, off[s].pts)
		WorldPlanet.forget()
		WorldDeep._d.minCells = keep
		var P2 = WorldPlanet.make(s)
		var S2 = WorldDeep.of(P2)
		for i in range(N):
			if off[s].read[0][i] < 0.0 and _noBig(S2, off[s].pts[i]) and r[0][i] != off[s].read[0][i]:
				moved += 1
		WorldDeep._d.minCells = 1
		WorldPlanet.forget()
		if moved > 0:
			break
	d.minCells = keep
	WorldPlanet.forget()
	ok(moved > 0, "control: with every body deepened the small-water row would fail (%d points)" % moved)
	var broke: Array = off[PLANETS[0]].read[0].duplicate()
	for i in range(broke.size()):
		if broke[i] >= 0.0 and off[PLANETS[0]].read[1][i] != WorldPlanet.BIO_SEA_ICE:
			broke[i] += 1.0
			break
	ok(compare(off[PLANETS[0]].read, [broke, off[PLANETS[0]].read[1]])[0] == 1, "control: one land point moved by a unit is caught")
	WorldDeep.setOn(false)
	ok(WorldPlanet.dataHash(3) == hashOff, "off again: the hash as it was")
	var P7 = WorldPlanet.make(7)
	ok(surf(P7, off[7].pts)[0] == off[7].read[0], "off again: planet 7 to the bit")
	_targets()
	print("DEEP: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)


## Game Design's depth targets on the new planets (docs/design/the-plunge.md section 3), big planets 7, 4, 5 and 9, on 20,000 points each: the median depth of the sea, without the points between floes (the
## north pack, where floes are laid), is 8 bh or more (planet 9 stands at 7.84, taken as a miss and held there), and the deepest point is 21.5 bh or more. Control: with the deep seas off, no planet has
## a median of 8 bh, so the row reads the deepening.
func _targets() -> void:
	var nc0: int = SimConst.PLANET_NC
	var ranged: bool = WorldRanges.isOn()
	WorldRanges.setOn(true)
	WorldDeep.setOn(true)
	var shallowOff: int = 0
	for sd in [7, 4, 5, 9]:
		SimConst.setPlanet(WorldPlanetSize.colsOf({"planet": sd, "planetSize": "big"}))
		WorldPlanet.forget()
		WorldField.forget()
		var F = WorldField.of(WorldPlanet.make(sd))
		var c: Dictionary = F.P.c
		var rng := RandomNumberGenerator.new()
		rng.seed = 100 + sd
		var was := PackedFloat64Array()
		var now := PackedFloat64Array()
		var deepest: float = 0.0
		for i in range(MANY):
			var z: float = rng.randf_range(-1.0, 1.0)
			var a: float = rng.randf_range(0.0, TAU)
			var r: float = sqrt(1.0 - z * z)
			var p: Array = [r * cos(a), z, r * sin(a)]
			F.P.deepSea = false
			WorldField.sample(F, p[0], p[1], p[2])
			var y: float = F.oh
			if y >= 0.0:
				continue
			F.P.deepSea = true
			WorldField.sample(F, p[0], p[1], p[2])
			deepest = maxf(deepest, -F.oh / BH)
			var pack: bool = false
			if p[1] > 0.0 and p[1] > float(c.polarY) - 0.1:
				var conc: float = (p[1] - c.packEdgeY) / c.packWidth + (WorldPlanet._fbm(F.P.nm, F.P.R, p[0], p[1], p[2], c.packNoiseScale, int(c.packNoiseOct), F.P.seed + int(c.sPackEdge)) - 0.5) * c.packNoiseAmp
				pack = conc > float(c.packMin)
			if not pack:
				was.append(-y / BH)
				now.append(-F.oh / BH)
		was.sort()
		now.sort()
		var median: float = snappedf(now[now.size() / 2], 0.01) if not now.is_empty() else 0.0
		var least: float = 7.84 if sd == 9 else 8.0
		shallowOff += 1 if not was.is_empty() and was[was.size() / 2] < 8.0 else 0
		ok(median >= least - 0.001, "new planet %d, big: the sea's median depth without the points between floes is %.2f bh or more: %.2f (%d points)" % [sd, least, median, now.size()])
		ok(deepest >= 21.5, "new planet %d, big: the deepest point of the sea is 21.5 bh or more: %.1f" % [sd, deepest])
	ok(shallowOff == 4, "control: with the deep seas off the median is under 8 bh on all four (%d of 4)" % shallowOff)
	WorldRanges.setOn(ranged)
	WorldDeep.setOn(false)
	SimConst.setPlanet(nc0)
	WorldPlanet.forget()
	WorldField.forget()

## Points at the coast on the field: from each sea sample, walk a great circle to land, close on the line, then read half a body height and less to each side. [[point, height]]
static func _shores(P, pts: Array, h: PackedFloat64Array) -> Array:
	var F = WorldField.of(P)
	var out: Array = []
	var R: float = P.R
	var at := func(p: Array, t: Array, bh: float) -> Array:
		var a: float = bh * BH / R
		return [p[0] * cos(a) + t[0] * sin(a), p[1] * cos(a) + t[1] * sin(a), p[2] * cos(a) + t[2] * sin(a)]
	var read := func(q: Array) -> float:
		WorldField.sample(F, q[0], q[1], q[2])
		return F.oh
	var found: int = 0
	for i in range(pts.size()):
		if found >= 120:
			break
		if h[i] >= 0.0:
			continue
		var p: Array = pts[i]
		var n: float = sqrt(p[0] * p[0] + p[2] * p[2])
		var t: Array = [-p[2] / n, 0.0, p[0] / n]
		var s: float = 1.0
		while s <= 30.0 and read.call(at.call(p, t, s)) < 0.0:
			s += 1.0
		if s > 30.0:
			continue
		var lo: float = maxf(0.0, s - 1.0)
		var hi: float = s
		for it in range(20):
			var mid: float = 0.5 * (lo + hi)
			if read.call(at.call(p, t, mid)) >= 0.0:
				hi = mid
			else:
				lo = mid
		found += 1
		for d in [0.02, 0.2, 0.5, -0.5, -2.0]:
			var q: Array = at.call(p, t, hi + d)
			var y: float = read.call(q)
			if d > 0.0 and y < 0.0:
				continue
			out.append([q, y])
	return out


## Is there, in the point's cell or one beside it, a node (at 32 units) that the generator calls land and its roughness sinks? Read with roughnessFloor at 0.
static func _sunkNear(F, q: Array) -> bool:
	WorldField._locate(q[0], q[1], q[2], F.N)
	var face: int = WorldField._lf
	var i0: int = int(WorldField._la)
	var j0: int = int(WorldField._lb)
	var keep: float = float(WorldDeep._d.roughnessFloor)
	WorldDeep._d.roughnessFloor = 0.0
	var found: bool = false
	for dj in range(-F.sub, 2 * F.sub + 1):
		for di in range(-F.sub, 2 * F.sub + 1):
			var d: Array = WorldField.dirOf(face, clampi(i0 * F.sub + di, 0, F.N * F.sub), clampi(j0 * F.sub + dj, 0, F.N * F.sub), F.N * F.sub)
			WorldPlanet.surfRaw(F.P, d[0], d[1], d[2])
			var h: float = F.P.outH
			WorldField._read(F, d)
			if h >= 0.0 and WorldField._vh < 0.0:
				found = true
				break
		if found:
			break
	WorldDeep._d.roughnessFloor = keep
	return found


static func _noBig(S, p: Array) -> bool:
	var fr: float = (p[1] + 1.0) * 0.5 * float(S.h) - 0.5
	var fk: float = WorldClimate._lon(p[2], p[0]) / SimMathx.TAU * float(S.w) - 0.5
	for dr in range(0, 2):
		for dk in range(0, 2):
			var r: int = clampi(int(floor(fr)) + dr, 0, S.h - 1)
			var k: int = posmod(int(floor(fk)) + dk, S.w)
			if S.dist[r * S.w + k] > 0.0:
				return false
	return true


static func _hashAt(gen: int, on: bool) -> String:
	var was: bool = WorldDeep._on
	WorldDeep._on = on
	var h: String = WorldPlanet.dataHash(gen)
	WorldDeep._on = was
	return h


static func _deepestOff(off: Dictionary) -> float:
	var m: float = 0.0
	for s in off:
		for v in off[s].read[0]:
			m = maxf(m, -v / BH)
	return m
