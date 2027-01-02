extends "res://sim/world/tools/check_base.gd"
# The far land's two follow-ups: the match's ring in unhashed state (S.planetRing) and the settlements in the far map (WorldPlanet.farPlaces, WorldFarMap.sites):
#   godot --headless --path . --script res://sim/world/tools/farsites_check.gd [-- --sizes=medium,big] [-- --negative-control]
# The rows marked "generation 3" play the planets the game is to get (docs/world/generation-3-checks.md), and run first: the pins below put generation 1 in memory for the older rows.
# A field world has no calm turn, so the turn rows have no generation 3 row. --negative-control spoils what each generation 3 row judges: every one of them must fail (the older rows are not touched).
var fails: int = 0


func ok(c: bool, w: String) -> void:
	print("  %s  %s" % ["ok  " if c else "FAIL", w])
	if not c:
		fails += 1


func ring_of(P: WorldPlanet.Planet, cols: int, a: float, b: float) -> Dictionary:
	SimConst.setArena(cols)
	var T: Array = WorldPlanet.unitFromDraws(a, b)
	var spec: Dictionary = WorldRingPick.roundSpec(T, cols, 0.9) if cols < 4800 else WorldRingPick.throughSpec(T, cols, 0.9)
	return WorldRingPick.ringFrom(spec.c, cols, spec.t)


## ---- generation 3 ----

## How far farColumn's (column, z) is from place q's own point, units. z: q's lateral offset as farPlaces gives it (the negative control flips its sign).
func miss_of(P: WorldPlanet.Planet, ring: Dictionary, q: Dictionary, z: float) -> float:
	var ci: int = int(round(q.col)) % SimConst.NC
	var p: Array = WorldPlanet.columnPoint(P, ring, ci)
	var m: Array = ring.get("c", ring.n)
	var d: float = m[0] * p[0] + m[1] * p[1] + m[2] * p[2]
	var t: Array = WorldPlanet._unit([m[0] - p[0] * d, m[1] - p[1] * d, m[2] - p[2] * d])
	var a: float = z / P.R
	var qx: float = p[0] * cos(a) + t[0] * sin(a)
	var qy: float = p[1] * cos(a) + t[1] * sin(a)
	var qz: float = p[2] * cos(a) + t[2] * sin(a)
	return P.R * sqrt(pow(qx - q.dir[0], 2) + pow(qy - q.dir[1], 2) + pow(qz - q.dir[2], 2))


## The far map's settlement layer judged against P's places: [every centre's texel marked as its kind or better, every marked texel inside a radius or holding a centre, texels marked].
func layer_of(fm: WorldFarMap, P: WorldPlanet.Planet) -> Array:
	var centres: bool = true
	for i in range(P.n):
		var want: int = 2 if int(P.kind[i]) == WorldPlanet.KIND_CITY else 1
		if fm.site(P.px[i], P.py[i], P.pz[i]) < want:
			centres = false
	var marked: int = 0
	var inside: bool = true
	for k in range(fm.sites.size()):
		if fm.sites[k] == 0:
			continue
		marked += 1
		var dd: Array = WorldFarMap.decode((float(k % fm.n) + 0.5) / float(fm.n), (float(k / fm.n) + 0.5) / float(fm.n))
		var found: bool = false
		for i in range(P.n):
			var want2: int = 2 if int(P.kind[i]) == WorldPlanet.KIND_CITY else 1
			if want2 < int(fm.sites[k]):
				continue
			var t: Vector2 = fm._uv(P.px[i], P.py[i], P.pz[i])
			if P.R * sqrt(pow(dd[0] - P.px[i], 2) + pow(dd[1] - P.py[i], 2) + pow(dd[2] - P.pz[i], 2)) - P.rad[i] <= 1.0 or int(floor(t.x + 0.5)) + fm.n * int(floor(t.y + 0.5)) == k:
				found = true
				break
		if not found:
			inside = false
	return [centres, inside, marked]


func gen3_rows(control: bool, sizes: PackedStringArray) -> void:
	var G = load("res://sim/world/tools/gen3_ground.gd")
	var was: Dictionary = G.begin()
	if control:
		print("      negative control: every generation 3 row below must FAIL")
	WorldClimate.useGen(3)
	SimConst.setPlanet(SimConst.PLANET_NC_MEDIUM)
	# farPlaces on the whole ring (the only ring the game names)
	var worst: float = 0.0
	var listed: int = 0
	var sortedOk: bool = true
	for pl in [7, 3, 25]:
		var P := WorldPlanet.make(pl)
		var ring: Dictionary = ring_of(P, SimConst.PLANET_NC_MEDIUM, 0.37 + 0.05 * float(pl % 7), 0.62)
		var ps: Array = WorldPlanet.farPlaces(P, ring)
		if ps.size() != P.n:
			sortedOk = false
		var last: int = -1
		for q in ps:
			if int(q.id) <= last:
				sortedOk = false
			last = int(q.id)
			worst = maxf(worst, miss_of(P, ring, q, -float(q.z) if control else float(q.z)))
			listed += 1
	ok(sortedOk and listed > 0 and worst < 90.0, "generation 3: farPlaces lists every place of 3 planets on a whole ring (%d%s), by id, and farColumn's (column, z) is where each stands: the worst miss is %.1f units (under 90, the older row's limit)" % [listed, "" if listed > 0 else ", none found", worst])
	# the settlement layer (the control judges planet 7's map against planet 3's places)
	var P7 := WorldPlanet.make(7)
	var fm := WorldFarMap.new(P7, 128)
	var lay: Array = layer_of(fm, WorldPlanet.make(3) if control else P7)
	ok(lay[0] and lay[1] and int(lay[2]) > 0, "generation 3: the settlement layer (planet 7, 128 square): every place's centre is marked as its kind or better (%s), and every marked texel is inside a place's radius or holds a centre (%s); %d texels marked" % [str(lay[0]), str(lay[1]), int(lay[2])])
	for size in sizes:
		gen3_match(G, size, control)
	G.finish(was)


## The rows read on a match of planet 7 at `size`.
func gen3_match(G, size: String, control: bool) -> void:
	var tag: String = "generation 3, planet 7, %s" % size
	var su: Dictionary = G.setup(7, size)
	var arena: Dictionary = su.get("arena", {"cols": WorldPlanetSize.colsOf(su)}).duplicate()
	arena["turn"] = true   # asked for, to see that a field world starts no turn
	su["arena"] = arena
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 1, {}, su)
	print("      %s: %s" % [tag, G.played(S)])
	if S.planetGen != 3 or S.frame == null or not S.planetRing.has("c"):
		ok(false, "%s: the match is a field world with its ring in S.planetRing (it is not: no row on this match can run)" % tag)
		SimCore.dispose(S)
		return
	var P: WorldPlanet.Planet = SimField._planet(S.frame.seed, S.frame.gen)
	var R: Dictionary = S.planetRing
	var ring: Dictionary = WorldRingPick.ringFrom(R.c, int(R.cols), R.t)   # as far_land.gd reads it
	# S.planetRing is the line the match plays on (the control reads the next column, 32 units on)
	var shift: int = 1 if control else 0
	var apart: float = 0.0
	for i in range(0, SimConst.NC, 240):
		var p: Array = WorldPlanet.columnPoint(P, ring, i + shift)
		SimField.pointIn(S.frame0, float(i) * SimConst.COL)
		apart = maxf(apart, P.R * sqrt(pow(p[0] - SimField.ox, 2) + pow(p[1] - SimField.oy, 2) + pow(p[2] - SimField.oz, 2)))
	ok(S.epoch == null and int(R.seed) == 7 and int(R.cols) == S.planetNC and apart < 1.0, "%s: S.planetRing is the whole ring the match's line was laid on (%d columns; its columns are at most %.3f units off the line, under 1), and no turn is begun though the setup asks" % [tag, int(R.cols), apart])
	# not hashed (the control moves a fighter, which is)
	var h0: String = str(SimHash.stateHash(S).gameplay)
	S.planetRing = {}
	if control:
		S.fighters[0].x += 1.0
	var h1: String = str(SimHash.stateHash(S).gameplay)
	if control:
		S.fighters[0].x -= 1.0
	S.planetRing = R
	ok(h0 == h1, "%s: S.planetRing is not hashed" % tag)
	# the towns the match lays stand where farPlaces says (the control holds each against the next place's)
	var far: Array = WorldPlanet.farPlaces(P, ring)
	var sum: Dictionary = {}
	var n: int = S.buildings.size()
	var stray: int = 0
	if S.bDir.size() == n * 3:
		for i in range(n):
			var pid: int = S.buildings[i].place
			if pid < 0 or pid >= far.size():
				stray += 1
				continue
			var v: Array = sum.get(pid, [0.0, 0.0, 0.0, 0])
			v[0] += S.bDir[3 * i]
			v[1] += S.bDir[3 * i + 1]
			v[2] += S.bDir[3 * i + 2]
			v[3] += 1
			sum[pid] = v
	var out: int = 0
	var few: int = 0
	var most: float = 0.0
	var at: int = -1
	for pid in sum:
		var q: Dictionary = far[(int(pid) + 1) % far.size()] if control else far[pid]
		var c: Array = WorldPlanet._unit(sum[pid])
		var share: float = P.R * sqrt(pow(c[0] - q.dir[0], 2) + pow(c[1] - q.dir[1], 2) + pow(c[2] - q.dir[2], 2)) / float(q.rad)
		# fewer than 5 houses laid (the rest would stand in the sea or on a slope): a middle of so few may lie by the rim, so up to 1.5 radii (EP, 29 December)
		var small: bool = int(sum[pid][3]) < 5
		few += 1 if small else 0
		if share > (1.5 if small else 1.0):
			out += 1
		if share > most:
			most = share
			at = int(pid)
	ok(sum.size() > 0 and stray == 0 and out == 0, "%s: every town the match lays (%d places%s, %d buildings) has its middle within its own radius of where farPlaces puts it: %d do not, %d buildings name no listed place; the furthest is place %d at %.2f radii; %d places of fewer than 5 houses, held to 1.5" % [tag, sum.size(), "" if sum.size() > 0 else ", none found", n, out, stray, at, most, few])
	# the far map's field shows a settlement at each (the control empties the layer)
	var fm := WorldFarMap.new(P, 128)
	if control:
		var none := PackedByteArray()
		none.resize(fm.sites.size())
		none.fill(0)
		fm.sites = none
	var unseen: int = 0
	for q in far:
		var f: Dictionary = fm.field(ring, int(round(q.col)) % SimConst.NC, 1, 1, PackedFloat64Array([q.z]))
		if int(f.s[0]) < (2 if int(q.kind) == WorldPlanet.KIND_CITY else 1):
			unseen += 1
	ok(far.size() > 0 and unseen == 0, "%s: the far map's field shows a settlement of the right kind or better at the (column, z) of every place farPlaces lists (%d listed, %d not shown)" % [tag, far.size(), unseen])
	SimCore.dispose(S)


func _init() -> void:
	var control: bool = false
	var sizes: PackedStringArray = ["medium", "big"]
	for a in OS.get_cmdline_user_args():
		if a == "--negative-control":
			control = true
		elif a.begins_with("--sizes="):
			sizes = a.substr(8).split(",")
	gen3_rows(control, sizes)
	WorldPin.shipped(true)   # GW1a: the energy model and the dash stay on, as in Orb's build (this check passes with them on); the rest of the pin keeps the path main shipped before the data went on; docs/world/pins-and-the-model.md
	WorldPin.arena()   # GW1b: this check tests the hand-made arena or the old default world (data/biomes/world.json mode is planet now: no planet in a set-up plays planet 7); WorldPin sets it in memory
	# --- the places beside a ring: farColumn(ring, col, z) is where the place stands
	var worst: float = 0.0
	var listed: int = 0
	var sortedOk: bool = true
	for pl in [7, 3, 25]:
		var P := WorldPlanet.make(pl)
		for cols in [4800, 2400, 1200]:
			var ring: Dictionary = ring_of(P, cols, 0.37 + 0.05 * float(pl % 7), 0.62)
			var ps: Array = WorldPlanet.farPlaces(P, ring)
			if ps.size() != P.n:
				sortedOk = false
			var last: int = -1
			var m: Array = ring.get("c", ring.n)
			for q in ps:
				if int(q.id) <= last:
					sortedOk = false
				last = int(q.id)
				var ci: int = int(round(q.col)) % cols
				var p: Array = WorldPlanet.columnPoint(P, ring, ci)
				var d: float = m[0] * p[0] + m[1] * p[1] + m[2] * p[2]
				var t: Array = WorldPlanet._unit([m[0] - p[0] * d, m[1] - p[1] * d, m[2] - p[2] * d])
				var a: float = q.z / P.R
				var qx: float = p[0] * cos(a) + t[0] * sin(a)
				var qy: float = p[1] * cos(a) + t[1] * sin(a)
				var qz: float = p[2] * cos(a) + t[2] * sin(a)
				var dist: float = P.R * sqrt(pow(qx - q.dir[0], 2) + pow(qy - q.dir[1], 2) + pow(qz - q.dir[2], 2))
				worst = maxf(worst, dist)
				listed += 1
			var near: Array = WorldPlanet.farPlaces(P, ring, 20000.0)
			for q in near:
				if absf(q.z) > 20000.0:
					sortedOk = false
	ok(sortedOk and listed > 100 and worst < 90.0, "farPlaces lists every place of 3 planets x 3 rings (%d), by id, and farColumn's (column, z) is where each stands: the worst miss is %.1f units, from rounding the column to a whole one (a column is 32 units on the ring and fans out with the lateral offset); the lateral limit holds" % [listed, worst])
	# --- the map's settlement layer
	var P7 := WorldPlanet.make(7)
	var fm := WorldFarMap.new(P7, 128)
	var centres: bool = true
	var cityMax: int = 0
	var towns: int = 0
	var cities: int = 0
	for i in range(P7.n):
		var d: Array = [P7.px[i], P7.py[i], P7.pz[i]]
		var want: int = 2 if int(P7.kind[i]) == WorldPlanet.KIND_CITY else 1
		if fm.site(d[0], d[1], d[2]) < want:
			centres = false
		if want == 2:
			cities += 1
		else:
			towns += 1
	var marked: int = 0
	var inside: bool = true
	for k in range(fm.sites.size()):
		if fm.sites[k] == 0:
			continue
		marked += 1
		var dd: Array = WorldFarMap.decode((float(k % 128) + 0.5) / 128.0, (float(k / 128) + 0.5) / 128.0)
		var best: float = 1.0e18
		for i in range(P7.n):
			var want2: int = 2 if int(P7.kind[i]) == WorldPlanet.KIND_CITY else 1
			if want2 < int(fm.sites[k]):
				continue
			var dist2: float = P7.R * sqrt(pow(dd[0] - P7.px[i], 2) + pow(dd[1] - P7.py[i], 2) + pow(dd[2] - P7.pz[i], 2)) - P7.rad[i]
			best = minf(best, dist2)
		if best > 1.0:   # a marked texel is within some place's radius, or is the texel that holds a place's centre (a place smaller than a texel)
			var holds: bool = false
			for i in range(P7.n):
				var t: Vector2 = fm._uv(P7.px[i], P7.py[i], P7.pz[i])
				if int(floor(t.x + 0.5)) + 128 * int(floor(t.y + 0.5)) == k:
					holds = true
			if not holds:
				inside = false
	ok(centres and inside and marked > P7.n, "the settlement layer (128 square): the texel under every place's centre is marked as its kind or better (%d towns, %d cities), and every marked texel is inside a place's radius or holds a centre; %d texels marked of %d" % [towns, cities, marked, 128 * 128])
	var ring7: Dictionary = ring_of(P7, 2400, 0.37, 0.62)
	var fm2 := WorldFarMap.new(P7, 64)
	fm2.step(100000)
	var f: Dictionary = fm2.field(ring7, 100, 60, 8, PackedFloat64Array([-6000.0, 0.0, 6000.0, 20000.0]))
	ok(f.has("s") and f.s.size() == f.h.size() and fm2.places(ring7, 30000.0).size() <= P7.n, "the map's field also returns the settlement under each sample (\"s\", same layout as \"h\"), and places() is farPlaces")
	# --- the match's ring, in unhashed state
	var S := SimCore.createSim()
	SimCore.newMatch(S, 1, {}, {"planet": 7, "touch": 3, "arena": {"cols": 2400}, "intro": false, "horde": false})   # planet-gen: the pinned generation 1: the game names no short ring
	var Se := SimCore.createSim()
	SimCore.newMatch(Se, 1, {}, {"planet": 7, "touch": 3, "arena": {"cols": 2400, "turn": true}, "intro": false, "horde": false})   # planet-gen: the pinned generation 1: a generation 3 match has no calm turn
	var same: bool = S.epoch == null and Se.epoch != null and not S.planetRing.is_empty() and S.planetRing.cols == 2400 and S.planetRing.seed == 7
	for k in range(3):
		if S.planetRing.c[k] != Se.epoch.ring.c[k] or S.planetRing.t[k] != Se.epoch.ring.t[k]:
			same = false
	ok(same, "a planet match with the turn off keeps its ring in S.planetRing, the one a turning match keeps in its epoch (the axis, the touch-down point, the columns, the seed)")
	var h0: String = str(SimHash.stateHash(S).gameplay)
	S.planetRing = {}
	ok(h0 == str(SimHash.stateHash(S).gameplay), "S.planetRing is not hashed")
	var Sg := SimCore.createSim()
	SimCore.newMatch(Sg, 1, {}, {"planet": 7, "touch": 3, "arena": {"cols": 4800}, "intro": false, "horde": false})   # planet-gen: the pinned generation 1: generation 3 has its own rows above
	var Sh := SimCore.createSim()
	SimCore.newMatch(Sh, 1, {}, {"intro": false, "horde": false})
	ok(Sg.planetRing.cols == 4800 and Sh.planetRing.is_empty(), "a Whole ring's too (a great circle, 4,800 columns); the hand-made world has none")
	# --- and it follows a turn
	var before: Array = Se.epoch.ring.c.duplicate()
	for t in range(30):
		SimCore.step(Se)
	Se.T = 100.0
	var mid: float = 0.5 * (Se.fighters[0].x + Se.fighters[1].x)
	if not WorldEpoch.ask(Se, "t", mid, 1, 0).is_empty():
		WorldEpoch.choose(Se, 3)
		Se.epoch.next.k = 100000
		var warmG: int = 0
		while WorldEpoch.warmAngles(Se).size() < Se.epoch.warm.size() and warmG < 100:   # read at once; a ring counts as warm prepTicks ticks later
			WorldEpoch.tick(Se, false)
			warmG += 1
		WorldEpoch.tick(Se, true)
	var moved: bool = Se.epoch.n == 1 and (Se.planetRing.c[0] != before[0] or Se.planetRing.c[1] != before[1] or Se.planetRing.c[2] != before[2])
	for k in range(3):
		if Se.planetRing.c[k] != Se.epoch.ring.c[k] or Se.planetRing.t[k] != Se.epoch.ring.t[k]:
			moved = false
	ok(moved, "after a turn S.planetRing is the new ring (the epoch's)")
	print("FARSITES: %d check(s) failed" % fails)
	end_check()
