extends "res://sim/world/tools/check_base.gd"
## What the still water's pass costs in the game's language (WorldStill; docs/world/still-water.md). Milliseconds are the least of many runs. Ends on "STILLCOST: done".
##   bash tools/godot-run.sh --path . --script res://sim/world/tools/still_cost.gd [-- --planets=7,4,5,9 --runs=15 --shores=3 --one | --survey]
## --one: only the hole by the sea. --survey: no timing; how many shores let the sea in, and what wider squares change.
## first: the ground as a match holds it when the blow lands: every 512-unit node, the 128-unit nodes within the load's 10,000 units, and none of the 32-unit ones off the line. again: everything read before.

const Sites := preload("res://sim/world/tools/still/sites.gd")

var runs: int = 15
var snap: Array = []


func _hold(F: WorldField.Field) -> void:
	snap = [F.h.duplicate(), F.b.duplicate(), F.f.duplicate(), F.rf.duplicate(), F.sh.duplicate(), F.sb.duplicate(), F.shOld.duplicate(), F.sbOld.duplicate()]


func _forget(F: WorldField.Field) -> void:
	F.h = snap[0].duplicate()
	F.b = snap[1].duplicate()
	F.f = snap[2].duplicate()
	F.rf = snap[3].duplicate()
	F.sh = snap[4].duplicate()
	F.sb = snap[5].duplicate()
	F.shOld = snap[6].duplicate()
	F.sbOld = snap[7].duplicate()
	F.h[0] = F.h[0]   # (make the copies now, not in the timed run)
	F.b[0] = F.b[0]
	F.f[0] = F.f[0]
	F.rf[0] = F.rf[0]


func _least(a: Array) -> float:
	return a.min() / 1000.0


func _mid(a: Array) -> float:
	var b: Array = a.duplicate()
	b.sort()
	return b[b.size() / 2] / 1000.0


func _upTo(S, full: PackedFloat64Array, n: int) -> void:
	S.store = full.slice(0, n * WorldStore.STRIDE)
	S.storeN = n
	S.storeHash = hash(S.store)
	WorldStore._index(S)   # (derived again now: a match keeps it current as records come)


## Answers the groups of records, each on the ground as its own last blow leaves it. Only the answers are timed: [usec in all, squares, reads, heap steps, answers, wet, last full tick, widest square, each job, the worst one's usec, usec working out the squares each blow digs]
func _once(S, sets: Array, full: PackedFloat64Array, how: Dictionary) -> Array:
	var out: Array = [0, 0, 0, 0, 0, 0, 0, 0, [], 0]
	var t0: int = Time.get_ticks_usec()
	var land := WorldStillLand.new(S)
	for k in how:
		if k in land:
			land.set(k, how[k])
	var ans := WorldStill.Answers.new(land)
	out[0] = Time.get_ticks_usec() - t0
	for g in sets:
		if sets.size() > 1:
			_upTo(S, full, g[g.size() - 1] + 1)
		t0 = Time.get_ticks_usec()
		var j := WorldStill.Job.new(ans, g, 0, int(how.get("stride", 0)), (1 << 30) if how.has("stride") else 0)
		j.run(1 << 40)
		var us: int = Time.get_ticks_usec() - t0
		out[0] += us
		out[9] = maxi(out[9], us)
		out[1] += j.layer.cells.size()
		out[2] += j.looks
		out[3] += j.pops
		out[4] += 1
		out[5] += j.layer.wet
		out[7] = maxi(out[7], j.layer.s)
		for p in j.layer.pools:
			out[6] = maxi(out[6], WorldStill.K_DELAY + (int(p.full) + 15) / 16)
		out[8].append(j)
	return out


## The same squares read once more by themselves, in the same order: usec.
func _reading(S, sets: Array, full: PackedFloat64Array, jobs: Array, how: Dictionary) -> int:
	var land := WorldStillLand.new(S)
	for k in how:
		if k in land:
			land.set(k, how[k])
	var us: int = 0
	for n in range(sets.size()):
		if sets.size() > 1:
			_upTo(S, full, sets[n][sets[n].size() - 1] + 1)
		var keys: PackedInt32Array = jobs[n].cell
		var t0: int = Time.get_ticks_usec()
		for k in keys:
			land.look(k)
		us += Time.get_ticks_usec() - t0
	return us


func _row(name: String, S, sets: Array, F, how: Dictionary = {}, times: int = 0) -> void:
	var full: PackedFloat64Array = PackedFloat64Array(S.store)
	var first: Array = []
	var again: Array = []
	var rf: Array = []
	var ra: Array = []
	var worst: Array = []
	var e: Array = []
	var cold: int = 0              # nodes of the planet worked out for the first time
	for k in range(times if times > 0 else runs):
		_forget(F)
		var made: int = F.reads + F.subReads
		e = _once(S, sets, full, how)
		cold = F.reads + F.subReads - made
		first.append(e[0])
		worst.append(e[9])
		again.append(_once(S, sets, full, how)[0])
		ra.append(_reading(S, sets, full, e[8], how))
		_forget(F)
		rf.append(_reading(S, sets, full, e[8], how))
	_upTo(S, full, full.size() / WorldStore.STRIDE)
	print("  %-34s %2d answers %5d squares of %3d (%4d wet) %5d reads %5d steps %4d cold nodes | first %6.1f (middle %.1f; the worst answer %.1f), reading %3.0f%% | again %6.1f, reading %3.0f%% | full by tick %d" % [name, e[4], e[1], e[7] * 32, e[5], e[2], e[3], cold, _least(first), _mid(first), _least(worst), 100.0 * _least(rf) / _least(first), _least(again), 100.0 * _least(ra) / _least(again), e[6]])


## Where a square read's time goes, in microseconds a square, the least of the runs.
func _parts(S, key: PackedInt32Array, F) -> void:
	var land := WorldStillLand.new(S)
	var n: int = key.size()
	var best: Array = [1.0e9, 1.0e9, 1.0e9, 1.0e9, 1.0e9, 1.0e9, 1.0e9]
	var at: Array = []
	for k in key:
		land.dirOf(k)
		at.append([land.dx, land.dy, land.dz, land.pf, land.pi, land.pj, 0.0])
	for r in range(runs):
		_forget(F)
		var t: Array = [Time.get_ticks_usec()]
		for k in key:
			land.dirOf(k)
		t.append(Time.get_ticks_usec())
		for a in at:
			a[6] = land.fieldAt(a[3], a[4], a[5])
		t.append(Time.get_ticks_usec())
		for a in at:
			land.fieldAt(a[3], a[4], a[5])
		t.append(Time.get_ticks_usec())
		for a in at:
			WorldField.applyRecords(S, a[0], a[1], a[2], a[6], land.P)
		t.append(Time.get_ticks_usec())
		for a in at:
			WorldField.recordWater(S, a[0], a[1], a[2], a[6], land.P)
		t.append(Time.get_ticks_usec())
		for a in at:
			WorldStore.heightDelta(S, a[0], a[1], a[2])
		t.append(Time.get_ticks_usec())
		for a in at:
			WorldStore.heightDeltaX(S, a[0], a[1], a[2], -1, false)
		t.append(Time.get_ticks_usec())
		for q in range(7):
			best[q] = minf(best[q], float(t[q + 1] - t[q]) / n)
	print("    a square read, microseconds: its direction %.1f, the field first %.1f and again %.1f, the world's records %.1f, their water %.1f, the marks %.1f (without the level floor %.1f)" % best)


## The groups of records as one list of answers: those that touch share one.
func _share(S, recs: Array) -> Array:
	return WorldStill.groups(WorldStillLand.new(S), recs)


func _hole(S, q: Array, like: Array) -> int:
	return WorldStore.add(S, q[0], q[1], q[2], like[0], like[1], like[2], like[3], 0, 0, S.T, 0)


func _fresh(S) -> void:
	S.store = PackedFloat64Array()
	S.storeN = 0
	S.storeHash = 0


## A real blow's radius, depth and rim, as the game digs it at the match's start.
func _like(S, e: float, kind: String) -> Array:
	_fresh(S)
	var c = WorldCrater.dig(S, S.frame.x0, e, S.fighters[0], kind)
	return [c.r, c.depth, c.rim, e] if c != null else []


## How many shores let the sea into a hole, by how far inland its middle is, under the ground's rules as they stand and as switches that exist would have them.
func _survey(planet: int) -> void:
	var S: SimState = Sites.match_(planet)
	var land := WorldStillLand.new(S)
	var sites: Array = Sites.shores(S, 14, 3000.0, 0.0)
	for rule in ["as the game is", "craters only cut", "no level floor", "no floor, no rim"]:
		WorldCraters.setFlatten(rule == "as the game is" or rule == "craters only cut")
		WorldCraters.setCutOnly(rule == "craters only cut")
		for big in [[480.0, 106.0, 42.0], [975.0, 214.0, 86.0]]:
			var line: String = "  %-18s radius %3.0f, wet at" % [rule, big[0]]
			for d in [0.0, 100.0, 200.0, 300.0, 400.0]:
				var n: int = 0
				for s in sites:
					_fresh(S)
					_hole(S, Sites.along(s[0], s[1], d, land.R), [big[0], big[1], 0.0 if rule == "no floor, no rim" else big[2], 9.0])
					n += 1 if WorldStill.solve(WorldStill.Answers.new(land), [0], 0).wet > 0 else 0
				line += "  %.0f in: %d of %d" % [d, n, sites.size()]
			print(line)
	WorldCraters.setFlatten(true)
	WorldCraters.setCutOnly(false)
	# squares of 128 units against squares of 64, on the places both of them have
	var n: int = 0
	var flips: int = 0
	var both: int = 0
	var off: int = 0
	var parted: int = 0
	var most: int = 0
	for d in [0.0, 100.0, 200.0, 300.0]:
		for s in sites:
			_fresh(S)
			_hole(S, Sites.along(s[0], s[1], d, land.R), [480.0, 105.6, 42.24, 9.0])
			var a: WorldStill.Layer = _wide(land, 2)
			var b: WorldStill.Layer = _wide(land, 4)
			n += 1
			flips += 1 if (a.wet > 0) != (b.wet > 0) else 0
			for h in range(b.cells.size()):
				var k: int = a.at.get(b.cells[h], -1)
				if k < 0:
					continue
				var wa: bool = a.H[k] != WorldStill.NONE
				var wb: bool = b.H[h] != WorldStill.NONE
				if wa != wb:
					parted += 1
				elif wa:
					both += 1
					if a.H[k] != b.H[h]:
						off += 1
						most = maxi(most, absi(a.H[k] - b.H[h]))
	print("  squares of 128 against 64, %d holes: %d are wet by one and dry by the other; of the squares they share %d are wet in both, %d of them at another level (%.1f units at most), %d wet in only one" % [n, flips, both, off, most / 16.0, parted])
	SimCore.dispose(S)


func _wide(land: WorldStillLand, s: int) -> WorldStill.Layer:
	var j := WorldStill.Job.new(WorldStill.Answers.new(land), [0], 0, s, 1 << 30)
	j.run(1 << 40)
	return j.layer


func _init() -> void:
	var planets: Array = [7, 4, 5, 9]
	var most: int = 1
	var survey: bool = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--planets="):
			planets = Array(a.trim_prefix("--planets=").split(",")).map(func(x): return int(x))
		if a.begins_with("--runs="):
			runs = int(a.trim_prefix("--runs="))
		if a.begins_with("--shores="):
			most = int(a.trim_prefix("--shores="))
		survey = survey or a == "--survey"
	for planet in planets:
		print("planet %d" % planet)
		if survey:
			_survey(planet)
			continue
		var S0: SimState = Sites.match_(planet)
		var land0 := WorldStillLand.new(S0)
		var sites: Array = []
		for s in Sites.shores(S0, 14, 3000.0, 60.0):   # the nearest shores where the hole takes the sea in
			_fresh(S0)
			_hole(S0, s[0], [480.0, 106.0, 42.0, 9.0])
			if sites.size() < most and WorldStill.solve(WorldStill.Answers.new(land0), [0], 0).wet > 0:
				sites.append(s)
		SimCore.dispose(S0)
		for site in sites:
			_shore(planet, site)
	print("STILLCOST: done")
	end_check()


## Holes on dry land anywhere on the planet: how many the quick look calls dry at once, and what it takes; how many of the rest the sea, a lake or a river does get into.
func _dry(S, F, like: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var land := WorldStillLand.new(S)
	var all: Array = []
	var inland: int = 0
	var wet: int = 0
	var lowGround: int = 0
	var above: int = 0
	while inland < 150:
		var q: Array = Sites.unit([rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)])
		land.dirOf(land.keyOf(q))
		var p: Array = land.planetAt()
		if int(p[2]) != WorldStill.NONE:
			continue
		inland += 1
		_fresh(S)
		_hole(S, q, like)
		if land.mayFill(0):
			var l: WorldStill.Layer = WorldStill.solve(WorldStill.Answers.new(land), [0], 0)
			wet += 1 if l.wet > 0 else 0
			if l.wet == 0:
				var recs: Array = S.fieldRecs   # why the quick look let it by: a lake or river near, or only low ground
				S.fieldRecs = []
				lowGround += 1 if land.mayFill(0) else 0
				S.fieldRecs = recs
				land.dirOf(land.keyOf(q))
				var floor_: float = 1.0e9
				for k in l.cells:
					land.look(k)
					floor_ = minf(floor_, land.g / 16.0)
				above += 1 if floor_ > WorldWater.SHORE_WET else 0
			continue
		var best: int = 1 << 30
		for k in range(runs):
			var t0: int = Time.get_ticks_usec()
			land.mayFill(0)
			best = mini(best, Time.get_ticks_usec() - t0)
		all.append(best)
	_forget(F)
	print("  150 holes anywhere on dry land: %d are dry at the quick look (middle %.2f ms, worst %.2f), %d take water, %d are looked at in full and stay dry (%d for low ground, the rest only for a lake or river near; the whole of %d stands above the shore)" % [all.size(), _mid(all), all.max() / 1000.0, wet, 150 - all.size() - wet, lowGround, above])


func _shore(planet: int, site: Array) -> void:
	WorldField.forget()
	var S: SimState = Sites.ashore(planet, site)
	var F: WorldField.Field = WorldField.of(WorldPlanet.make(planet))
	_hold(F)
	var R: float = WorldStillLand.new(S).R
	var small: Array = _like(S, 9.0, "impact")
	var big: Array = _like(S, 975.0 * 975.0 / 25600.0, "powerup")
	var largest: Array = _like(S, 2704.0, "powerup")
	var near: Array = Sites.shores(S, 10, 700.0, 60.0)
	print(" a shore, the ground there %.0f; blows %s, %s, %s (radius, depth, rim)" % [WorldField.height(F.P, site[0][0], site[0][1], site[0][2]), str(small.slice(0, 3)), str(big.slice(0, 3)), str(largest.slice(0, 3))])
	_like(S, 9.0, "impact")   # the game's own dig, as it stands in the store
	_row("one hole", S, [[0]], F, {"giveGround": false})
	_row("one hole, by the public read", S, [[0]], F, {"direct": false, "giveGround": false})
	if "giveGround" in WorldStillLand.new(S):
		_row("one hole, the ground given", S, [[0]], F, {"giveGround": true})
	_row("one hole, squares twice as wide", S, [[0]], F, {"stride": 4, "giveGround": false})
	if "giveGround" in WorldStillLand.new(S):
		_row("the same, the ground given", S, [[0]], F, {"stride": 4, "giveGround": true})
	_parts(S, _once(S, [[0]], PackedFloat64Array(S.store), {})[8][0].cell, F)
	_dry(S, F, small)
	_like(S, 9.0, "impact")
	if OS.get_cmdline_user_args().has("--one"):
		SimCore.dispose(S)
		return
	var hows: Array = [["", {"giveGround": false}]]
	if "giveGround" in WorldStillLand.new(S):
		hows.append([", given", {"giveGround": true}])
	for h in hows:
		for b in [["ten holes", small], ["ten at full power", big]]:
			_fresh(S)
			var recs: Array = []
			for s in near:
				recs.append(_hole(S, s[0], b[1]))
			_row(b[0] + h[0], S, _share(S, recs), F, h[1], maxi(3, runs / 4))
		_fresh(S)
		var cuts: Array = []
		for n in range(50):
			cuts.append(WorldStore.addTrench(S, Sites.along(site[0], site[1], -300.0 + n * 48.0, R), Sites.along(site[0], site[1], -252.0 + n * 48.0, R), 150.0, 150.0, S.T, 0))
		_row("50 cuts, each alone" + h[0], S, cuts.map(func(k): return [k]), F, h[1], maxi(3, runs / 8))
		var tens: Array = []
		for n in range(0, 50, 10):
			tens.append(cuts.slice(n, n + 10))
		_row("50 cuts, ten at a time" + h[0], S, tens, F, h[1], maxi(3, runs / 4))
		if not largest.is_empty():
			_fresh(S)
			_hole(S, site[0], largest)
			_row("the largest bowl there is" + h[0], S, [[0]], F, h[1], maxi(3, runs / 4))
		_fresh(S)
		var rng := RandomNumberGenerator.new()
		rng.seed = 3
		for n in range(60):
			_hole(S, Sites.along(Sites.along(site[0], site[1], rng.randf_range(-4000, 4000), R), Sites.unit(Sites.cross(site[0], site[1])), rng.randf_range(-4000, 4000), R), small)
		_hole(S, site[0], small)
		_row("one hole after 60 others" + h[0], S, [[60]], F, h[1], maxi(3, runs / 4))
	SimCore.dispose(S)
