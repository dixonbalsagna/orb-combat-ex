extends "res://sim/world/tools/check_base.gd"
# No two buildings stand in one another (World, 2026-11-30; sim/world/plan.gd _clears): two walls in one place flicker. From the repo root:
#   godot --headless --path . --script res://sim/world/tools/overlap_check.gd -- [--negative-control]
# On every planet of data/biomes/world.json's pool at every offered size, and on the hand-made arena:
#   place     no two footprints of a place overlap, whatever their rows: a place of the first ring in the strip's coordinates (where it is drawn from), any other in its own plan's (u along the street, v across it)
#   across    no two footprints of different places overlap: two of the first ring in the strip's coordinates, any other pair as rectangles on the sphere, each turned along its own street
#   people    the planet holds the same people as with the old placing; a landmark that no longer stands is one whose ground a building of another, first-ring, town holds (the first ring is laid first: its lanes and people)
# --negative-control places as before (every building the plan or the ring turned away still stands): the place rows must fail.

var fails: int = 0
var negative: bool = false
const SLACK: float = 1.0   # footprints that overlap by less than this along an axis only touch


func ok(c: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if c else "FAIL", what])
	if not c:
		fails += 1


func _match(planet: int, size: String, touch: int) -> SimState:
	WorldClimate.useGen(3)
	WorldPlanet.forget()
	var S := SimCore.createSim()
	var su: Dictionary = {"intro": false}
	if planet >= 0:
		su.merge({"planet": planet, "touch": touch, "planetGen": 3, "planetSize": size})
	SimCore.newMatch(S, 12345, {"p1": true, "p2": true}, su)
	return S


# the unit direction on the planet in which the strip's x grows at (x, z)
func _stripWay(S: SimState, x: float, z: float) -> Array:
	SimField.placeAt(S, x - 50.0, z)
	var a: Array = [SimField.ox, SimField.oy, SimField.oz]
	SimField.placeAt(S, x + 50.0, z)
	var d: Array = [SimField.ox - a[0], SimField.oy - a[1], SimField.oz - a[2]]
	var l: float = sqrt(d[0] * d[0] + d[1] * d[1] + d[2] * d[2])
	return [d[0] / l, d[1] / l, d[2] / l]


# do two rectangles on the planet overlap by more than SLACK? Each: unit direction q, the tangent t its width runs along, w and d. In the tangent plane at the first: each one's corners projected on both's axes.
func _rect(R: float, q: Array, ta: Array, wa: float, da: float, r: Array, tb: Array, wb: float, db: float) -> bool:
	var dq: Array = [r[0] - q[0], r[1] - q[1], r[2] - q[2]]
	if (dq[0] * dq[0] + dq[1] * dq[1] + dq[2] * dq[2]) * R * R > 1200.0 * 1200.0:
		return false
	var e2: Array = WorldPlanet._cross(q, ta)
	var axisB := Vector2(tb[0] * ta[0] + tb[1] * ta[1] + tb[2] * ta[2], tb[0] * e2[0] + tb[1] * e2[1] + tb[2] * e2[2]).normalized()
	var at := Vector2((dq[0] * ta[0] + dq[1] * ta[1] + dq[2] * ta[2]) * R, (dq[0] * e2[0] + dq[1] * e2[1] + dq[2] * e2[2]) * R)
	var corners := func(centre: Vector2, u: Vector2, w: float, d: float) -> Array:
		var v := Vector2(-u.y, u.x)
		return [centre + u * w * 0.5 + v * d * 0.5, centre + u * w * 0.5 - v * d * 0.5, centre - u * w * 0.5 + v * d * 0.5, centre - u * w * 0.5 - v * d * 0.5]
	var ca: Array = corners.call(Vector2.ZERO, Vector2(1, 0), wa, da)
	var cb: Array = corners.call(at, axisB, wb, db)
	for ax in [Vector2(1, 0), Vector2(0, 1), axisB, Vector2(-axisB.y, axisB.x)]:
		var lo: Array = [INF, INF]
		var hi: Array = [-INF, -INF]
		for k in range(4):
			lo[0] = minf(lo[0], ax.dot(ca[k]))
			hi[0] = maxf(hi[0], ax.dot(ca[k]))
			lo[1] = minf(lo[1], ax.dot(cb[k]))
			hi[1] = maxf(hi[1], ax.dot(cb[k]))
		if minf(hi[0], hi[1]) - maxf(lo[0], lo[1]) <= SLACK:
			return false
	return true


func _at(S: SimState, i: int) -> Array:
	return [S.bDir[3 * i], S.bDir[3 * i + 1], S.bDir[3 * i + 2]]

# {pairs, same, worst, text, across, n, people, landmarks}
func _read(S: SimState) -> Dictionary:
	var n: int = S.buildings.size()
	var field: bool = S.frame != null and S.bDir.size() == n * 3
	var P = SimField._planet(S.frame.seed, S.frame.gen) if field else null
	var by: Dictionary = {}
	var ring: Dictionary = {}
	var people: float = 0.0
	var landmarks: int = 0
	for i in range(n):
		var b = S.buildings[i]
		var pl: int = b.place
		if not by.has(pl):
			by[pl] = []
		by[pl].append(i)
		if not field or i < S.bFirst:
			ring[pl] = true
		people += b.pop
		if b.landmark > 0:
			landmarks += 1
	var pairs: int = 0
	var same: int = 0
	var worst: float = 0.0
	var text: String = ""
	for pl in by:
		var idx: Array = by[pl]
		var pos: Array = []
		var onRing: bool = ring.has(pl)
		var geo: Dictionary = {} if onRing else WorldPlan.geometry(P, pl, 0.0)
		for i in idx:
			var b = S.buildings[i]
			if onRing:
				pos.append([b.g.x, b.g.z])
			else:
				var e: Dictionary = geo.b[b.g.plan]
				pos.append([float(e.x) - float(geo.xc), float(e.z)])
		for a in range(idx.size()):
			var A = S.buildings[idx[a]]
			for c in range(a + 1, idx.size()):
				var B = S.buildings[idx[c]]
				var dx: float = absf(SimWrap.sdx(pos[a][0], pos[c][0])) if onRing else absf(pos[a][0] - pos[c][0])
				var ox: float = (A.g.w + B.g.w) * 0.5 - dx
				var oz: float = (A.g.d + B.g.d) * 0.5 - absf(pos[a][1] - pos[c][1])
				if ox > SLACK and oz > SLACK:
					pairs += 1
					if int(A.row) == int(B.row):
						same += 1
					if minf(ox, oz) > worst:
						worst = minf(ox, oz)
						text = "B%d and B%d of place %d, %.0f by %.0f" % [idx[a], idx[c], pl, ox, oz]
	var across: int = 0
	if field:
		var way: Array = []
		for i in range(n):
			var b0 = S.buildings[i]
			var q: Array = [S.bDir[3 * i], S.bDir[3 * i + 1], S.bDir[3 * i + 2]]
			way.append(_stripWay(S, b0.g.x, b0.g.z) if ring.has(b0.place) else WorldPlan.streetAt(P, b0.place, WorldPlan.yawOf(P, b0.place), q))
		var order: Array = range(n)
		order.sort_custom(func(a, b): return S.bDir[3 * a] < S.bDir[3 * b])
		for a in range(n):
			var i: int = order[a]
			var A = S.buildings[i]
			for c in range(a + 1, n):
				var j: int = order[c]
				if (S.bDir[3 * j] - S.bDir[3 * i]) * P.R > 1200.0:
					break
				var B = S.buildings[j]
				if A.place == B.place:
					continue
				if ring.has(A.place) and ring.has(B.place):
					if (A.g.w + B.g.w) * 0.5 - absf(SimWrap.sdx(A.g.x, B.g.x)) > SLACK and (A.g.d + B.g.d) * 0.5 - absf(A.g.z - B.g.z) > SLACK:
						across += 1
				elif _rect(P.R, _at(S, i), way[i], A.g.w, A.g.d, _at(S, j), way[j], B.g.w, B.g.d):
					across += 1
	var named: Dictionary = {}   # "place/plan" -> [direction, street way, w, d, place]
	var firstRing: Array = []   # [direction, way, w, d, place] of the first-ring towns' buildings
	if field:
		for i in range(n):
			var b1 = S.buildings[i]
			var q1: Array = _at(S, i)
			if ring.has(b1.place):
				firstRing.append([q1, _stripWay(S, b1.g.x, b1.g.z), b1.g.w, b1.g.d, b1.place])
			if b1.landmark > 0:
				named["%d/%d" % [b1.place, b1.plan]] = [q1, _stripWay(S, b1.g.x, b1.g.z) if ring.has(b1.place) else WorldPlan.streetAt(P, b1.place, WorldPlan.yawOf(P, b1.place), q1), b1.g.w, b1.g.d, b1.place]
	return {"named": named, "first": firstRing, "R": P.R if field else 0.0, "pairs": pairs, "same": same, "worst": worst, "text": text, "across": across, "n": n, "people": people, "landmarks": landmarks}


func _world(planet: int, size: String, touch: int) -> void:
	var label: String = "the arena" if planet < 0 else "planet %d %s" % [planet, size]
	WorldPlan.overlapAllowed = negative
	var S: SimState = _match(planet, size, touch)
	var now: Dictionary = _read(S)
	SimCore.dispose(S)
	ok(now.pairs == 0, "%s place: %d overlapping pairs (%d in one row) among %d buildings%s" % [label, now.pairs, now.same, now.n, "" if now.pairs == 0 else "; the worst " + now.text])
	ok(now.across == 0, "%s across: %d pairs of different places stand in one another" % [label, now.across])
	WorldPlan.overlapAllowed = true
	var O: SimState = _match(planet, size, touch)
	var old: Dictionary = _read(O)
	SimCore.dispose(O)
	WorldPlan.overlapAllowed = negative
	var gone: int = 0
	var unexplained: Array = []
	for key in old.named:
		if now.named.has(key):
			continue
		gone += 1
		var m: Array = old.named[key]
		if not now.first.any(func(o): return o[4] != m[4] and _rect(now.R, m[0], m[1], m[2], m[3], o[0], o[1], o[2], o[3])):
			unexplained.append(key)
	ok(absf(now.people - old.people) < 0.5 and unexplained.is_empty(), "%s people: %.0f (%.0f before); landmarks %d (%d), %d gone for a first-ring town's building, %d gone otherwise %s; buildings %d (%d before, %d fewer)" % [label, now.people, old.people, now.landmarks, old.landmarks, gone - unexplained.size(), unexplained.size(), str(unexplained.slice(0, 4)), now.n, old.n, old.n - now.n])


func _init() -> void:
	negative = Array(OS.get_cmdline_user_args()).has("--negative-control")
	var w: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/biomes/world.json"))
	var pool: Array = (w.random.pool as Array).map(func(x): return int(x))
	if not pool.has(int(w.fixed.planet)):
		pool.append(int(w.fixed.planet))
	var sizes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/biomes/sizes.json")).sizes
	var offered: Array = sizes.keys().filter(func(k): return bool(sizes[k].get("offered", false)))
	var touch: int = int(w.fixed.touch)
	for planet in pool:
		for size in offered:
			_world(planet, size, touch)
	for t in [0, 1]:   # two other landings of the default planet: the first ring holds other places
		if t != touch:
			_world(int(w.fixed.planet), "medium", t)
	WorldPlan.overlapAllowed = negative
	var A := SimCore.createSim()
	WorldPin.arena()
	SimCore.newMatch(A, 1, {}, {"intro": false})
	var r: Dictionary = _read(A)
	ok(r.pairs == 0, "the arena place: %d overlapping pairs among %d buildings%s" % [r.pairs, r.n, "" if r.pairs == 0 else "; the worst " + r.text])
	print("OVERLAP: %d check(s) failed%s" % [fails, " (negative control)" if negative else ""])
	end_check(0)
