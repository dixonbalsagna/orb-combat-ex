extends "res://sim/world/tools/check_base.gd"
# The landmarks a point can see (World, 2026-11-28; sim/world/landmarks.gd, data/biomes/landmarks.json; Encounter's docs/director/launch-swing-world-needs.md). From the repo root:
#   godot --headless --path . --script res://sim/world/tools/landmarks_check.gd -- [--negative-control]
# On every planet of data/biomes/world.json's pool at medium, and the default planet at small and big (the fixed touch-down):
#   fields    each entry has exactly kind, id, q, rad, count, top, seenTo; q is a unit vector; a place's id is its index and its centre and radius are the planet's; a peak's id is P.n + its index
#   sight     over eyes spread round the planet at two heights, exactly the built places and the peaks within their own seenTo come back, and seenTo is the two horizons added (capped)
#   places    count is the standing buildings of the place, top the tallest of their roofs as WorldStructures reads them (ground plus standing height); with every building of a place down it still comes back, with
#             count 0 and the ground at its centre
#   peaks     at or above the data's least height, no two closer than its distance, no more than its most, tallest first, and no ground round a summit stands over it
#   pure      the state's hash is the same after the calls; a match stepped with the calls ends as one stepped without; the same answer inside the sim's far reads and after the memos are forgotten
# --negative-control drops the horizon (every landmark returned): the sight rows must fail.
var fails: int = 0
var negative: bool = false


func ok(c: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if c else "FAIL", what])
	if not c:
		fails += 1


func _match(planet: int, size: String, touch: int) -> SimState:
	WorldClimate.useGen(3)
	WorldPlanet.forget()
	WorldLandmarks.forget()
	var S := SimCore.createSim()
	SimCore.newMatch(S, 5, {"p1": true, "p2": true}, {"intro": false, "horde": false, "planet": planet, "touch": touch, "planetGen": 3, "planetSize": size})
	for t in range(3):
		SimCore.step(S)
	return S


func _arc(R: float, a: Array, b: Array) -> float:
	return R * acos(clampf(a[0] * b[0] + a[1] * b[1] + a[2] * b[2], -1.0, 1.0))


# 14 eyes spread over the sphere, and the first city's centre and the tallest peak
func _eyes(P, pk: Array) -> Array:
	var out: Array = [[1.0, 0.0, 0.0], [-1.0, 0.0, 0.0], [0.0, 1.0, 0.0], [0.0, -1.0, 0.0], [0.0, 0.0, 1.0], [0.0, 0.0, -1.0]]
	var s: float = 1.0 / sqrt(3.0)
	for x in [-s, s]:
		for y in [-s, s]:
			for z in [-s, s]:
				out.append([x, y, z])
	for pl in range(P.n):
		if P.kind[pl] == WorldPlanet.KIND_CITY:
			out.append([P.px[pl], P.py[pl], P.pz[pl]])
			break
	if not pk.is_empty():
		out.append(pk[0].q)
	return out


# every landmark of the world by its own reads: {id: {"q", "top", "count", "kind"}}
func _all(S: SimState, P) -> Dictionary:
	var out: Dictionary = {}
	for i in range(S.buildings.size()):
		var b = S.buildings[i]
		var pl: int = b.place
		if pl < 0 or pl >= P.n:
			continue
		if not out.has(pl):
			out[pl] = {"q": [P.px[pl], P.py[pl], P.pz[pl]], "top": -1.0e30, "count": 0, "kind": "city" if P.kind[pl] == WorldPlanet.KIND_CITY else "town"}
		if b.alive and b.fmask != 0:
			out[pl].top = maxf(out[pl].top, WorldStructures.baseY(S, b) + WorldStructures.curH(b))
			out[pl].count += 1
	for pl in out:
		if out[pl].count == 0:
			var q: Array = out[pl].q
			out[pl].top = WorldField.applyRecords(S, q[0], q[1], q[2], WorldField.height(P, q[0], q[1], q[2]), P) + (WorldStore.heightDelta(S, q[0], q[1], q[2]) if S.storeN > 0 else 0.0)
	var pk: Array = WorldLandmarks.peaks(P)
	for k in range(pk.size()):
		out[P.n + k] = {"q": pk[k].q, "top": pk[k].h, "count": 0, "kind": "peak"}
	return out


func _sight(S: SimState, P, label: String) -> void:
	var cap: float = float(WorldLandmarks.data().sight.farDraw)
	var all: Dictionary = _all(S, P)
	var pk: Array = WorldLandmarks.peaks(P)
	var bad_fields: int = 0
	var bad_set: int = 0
	var bad_val: int = 0
	var returned: int = 0
	var worst: float = 0.0
	for eye in _eyes(P, pk):
		for alt in [200.0, 3000.0]:
			var got: Dictionary = {}
			for e in WorldLandmarks.inView(S, eye, alt):
				returned += 1
				if e.keys() != ["kind", "id", "q", "rad", "count", "top", "seenTo"] or got.has(e.id) or not all.has(e.id) or absf(e.q[0] * e.q[0] + e.q[1] * e.q[1] + e.q[2] * e.q[2] - 1.0) > 1.0e-9:
					bad_fields += 1
					continue
				got[e.id] = e
				var w: Dictionary = all[e.id]
				var peak: bool = int(e.id) >= P.n
				var rad: float = float(WorldLandmarks.data().peaks.footprint) if peak else P.rad[e.id]
				var seen: float = minf(P.R * (acos(P.R / (P.R + maxf(alt, 0.0))) + acos(P.R / (P.R + maxf(float(w.top), 0.0)))), cap)
				worst = maxf(worst, absf(float(e.top) - float(w.top)))
				if e.kind != w.kind or e.rad != rad or _arc(P.R, e.q, w.q) > 1.0 or e.count != w.count or absf(float(e.top) - float(w.top)) > 0.5 or absf(float(e.seenTo) - seen) > 1.0:
					bad_val += 1
			for id in all:
				var w: Dictionary = all[id]
				var seen: float = minf(P.R * (acos(P.R / (P.R + alt)) + acos(P.R / (P.R + maxf(float(w.top), 0.0)))), cap)
				var d: float = _arc(P.R, eye, w.q)
				if absf(d - seen) < 2.0:
					continue
				if (d <= seen) != got.has(id):
					bad_set += 1
	ok(bad_fields == 0 and bad_val == 0 and returned > 0, "%s fields and values: %d entries over the eyes, %d malformed, %d with a wrong kind, radius, centre, count, top or seenTo (tops within %.3f)" % [label, returned, bad_fields, bad_val, worst])
	ok(bad_set == 0, "%s sight: %d landmarks of %d returned out of sight or missed in sight" % [label, bad_set, all.size()])


func _peaks(P, label: String) -> void:
	var c: Dictionary = WorldLandmarks.data().peaks
	var pk: Array = WorldLandmarks.peaks(P)
	var close: int = 0
	var low: int = 0
	var order: int = 0
	var topped: int = 0
	for a in range(pk.size()):
		if pk[a].h < float(c.minHeight):
			low += 1
		if a > 0 and pk[a].h > pk[a - 1].h:
			order += 1
		for b in range(a):
			if _arc(P.R, pk[a].q, pk[b].q) < float(c.apart) - 1.0:
				close += 1
		var q: Array = pk[a].q
		var up: Array = [0.0, 0.0, 1.0] if absf(q[2]) < 0.9 else [1.0, 0.0, 0.0]
		var e1: Array = [q[1] * up[2] - q[2] * up[1], q[2] * up[0] - q[0] * up[2], q[0] * up[1] - q[1] * up[0]]
		var l: float = sqrt(e1[0] * e1[0] + e1[1] * e1[1] + e1[2] * e1[2])
		e1 = [e1[0] / l, e1[1] / l, e1[2] / l]
		var e2: Array = [q[1] * e1[2] - q[2] * e1[1], q[2] * e1[0] - q[0] * e1[2], q[0] * e1[1] - q[1] * e1[0]]
		for k in range(8):   # the bake's neighbours are 512 units off or more: nothing at half that stands over a summit's node by more than the 512 grid can miss
			var ang: float = TAU * k / 8.0
			var s: float = 256.0 / P.R
			var p: Array = [q[0] + (e1[0] * cos(ang) + e2[0] * sin(ang)) * s, q[1] + (e1[1] * cos(ang) + e2[1] * sin(ang)) * s, q[2] + (e1[2] * cos(ang) + e2[2] * sin(ang)) * s]
			var n: float = sqrt(p[0] * p[0] + p[1] * p[1] + p[2] * p[2])
			if WorldField.heightBake(P, p[0] / n, p[1] / n, p[2] / n) > pk[a].h + 1.0:
				topped += 1
				break
	ok(pk.size() > 0 and pk.size() <= int(c.max) and low == 0 and close == 0 and order == 0 and topped == 0, "%s peaks: %d (%.0f to %.0f); %d under %.0f, %d pairs closer than %.0f, %d out of order, %d topped by the ground round them" % [label, pk.size(), pk[0].h if not pk.is_empty() else 0.0, pk[-1].h if not pk.is_empty() else 0.0, low, c.minHeight, close, c.apart, order, topped])


func _ruins(S: SimState, P, label: String) -> void:
	var city: int = -1
	for i in range(S.buildings.size()):
		var pl: int = S.buildings[i].place
		if pl >= 0 and pl < P.n and P.kind[pl] == WorldPlanet.KIND_CITY:
			city = pl
			break
	var eye: Array = [P.px[city], P.py[city], P.pz[city]]
	var find := func() -> Dictionary:
		for e in WorldLandmarks.inView(S, eye, 3000.0):
			if e.id == city:
				return e
		return {}
	var before: Dictionary = find.call()
	var half: int = 0
	var mine: Array = []
	for i in range(S.buildings.size()):
		if S.buildings[i].place == city and S.buildings[i].alive:
			mine.append(i)
	mine.sort_custom(func(a, b): return WorldStructures.baseY(S, S.buildings[a]) + WorldStructures.curH(S.buildings[a]) > WorldStructures.baseY(S, S.buildings[b]) + WorldStructures.curH(S.buildings[b]))
	S.buildings[mine[0]].alive = false   # the tallest falls
	var one: Dictionary = find.call()
	for i in mine:
		S.buildings[i].alive = false
	var none: Dictionary = find.call()
	var ground: float = WorldField.applyRecords(S, eye[0], eye[1], eye[2], WorldField.height(P, eye[0], eye[1], eye[2]), P)
	ok(not before.is_empty() and one.count == before.count - 1 and one.top <= before.top and not none.is_empty() and none.count == 0 and absf(float(none.top) - ground) < 0.5, "%s a city falling: %d standing, top %.0f; its tallest down: %d, top %.0f; all down: still returned with %d, top %.0f (the ground %.0f)" % [label, before.get("count", -1), before.get("top", 0.0), one.get("count", -1), one.get("top", 0.0), none.get("count", -1), none.get("top", 0.0), ground])


func _pure(planet: int, touch: int) -> void:
	var run := func(ask: bool) -> Array:
		var S: SimState = _match(planet, "medium", touch)
		var P = SimField._planet(S.frame.seed, S.frame.gen)
		var eye: Array = [S.bDir[0], S.bDir[1], S.bDir[2]]
		var same: bool = true
		for t in range(240):
			if ask and t % 60 == 0:
				var h0: String = str(SimHash.stateHash(S))
				if t == 0:
					WorldLandmarks.warm(S)
				var a: Array = WorldLandmarks.inView(S, eye, 800.0)
				SimField.far()
				var b: Array = WorldLandmarks.inView(S, eye, 800.0)
				SimField.near()
				WorldLandmarks.forget()
				var c: Array = WorldLandmarks.inView(S, eye, 800.0)
				same = same and str(SimHash.stateHash(S)) == h0 and str(a) == str(b) and str(a) == str(c) and not a.is_empty()
			SimCore.step(S)
		var h: String = str(SimHash.stateHash(S))
		SimCore.dispose(S)
		return [h, same]
	var plain: Array = run.call(false)
	var asked: Array = run.call(true)
	ok(asked[1], "pure: the state hashes the same after a call, and the answer is the same inside far reads, warm or cold")
	ok(plain[0] == asked[0], "pure: 240 ticks with the calls end as 240 without")


func _init() -> void:
	negative = Array(OS.get_cmdline_user_args()).has("--negative-control")
	if negative:
		WorldLandmarks.horizonOverride = 0
	WorldPlanetSize.heldOverride = true
	var w: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/biomes/world.json"))
	var pool: Array = (w.random.pool as Array).map(func(x): return int(x))
	if not pool.has(int(w.fixed.planet)):
		pool.append(int(w.fixed.planet))
	var touch: int = int(w.fixed.touch)
	var runs: Array = []
	for planet in pool:
		runs.append([planet, "medium"])
	runs.append([int(w.fixed.planet), "small"])
	runs.append([int(w.fixed.planet), "big"])
	for r in runs:
		var S: SimState = _match(r[0], r[1], touch)
		var label: String = "planet %d %s:" % [r[0], r[1]]
		if S.frame == null or S.bDir.size() != S.buildings.size() * 3:
			ok(WorldLandmarks.inView(S, [1.0, 0.0, 0.0], 100.0).is_empty(), "%s not a field world: nothing" % label)
			SimCore.dispose(S)
			continue
		var P = SimField._planet(S.frame.seed, S.frame.gen)
		_peaks(P, label)
		_sight(S, P, label)
		_ruins(S, P, label)
		SimCore.dispose(S)
	_pure(int(w.fixed.planet), touch)
	print("LANDMARKS: %d check(s) failed%s" % [fails, " (negative control)" if negative else ""])
	end_check(0)
