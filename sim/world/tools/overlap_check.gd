extends "res://sim/world/tools/check_base.gd"
# No two buildings stand in one another, as the view draws them (World, 2026-11-30, as drawn 2026-12-01; sim/world/plan.gd _clears, stripFree): two walls in one place flicker, and the view draws every building as a box
# square to the strip, at (b.g.x, b.g.z), b.g.w by b.g.d. From the repo root:
#   godot --headless --path . --script res://sim/world/tools/overlap_check.gd -- [--negative-control]
# On every planet of data/biomes/world.json's pool at every offered size, and on the hand-made arena, every pair of buildings in the strip's coordinates:
#   place     no two footprints of a place overlap (first-ring and far towns alike)
#   across    no two footprints of different places overlap
#   people    the planet holds the same people as with the old placing; a landmark that no longer stands is one whose ground a standing building holds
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
	var su: Dictionary = {"intro": false, "horde": false}
	if planet >= 0:
		su.merge({"planet": planet, "touch": touch, "planetGen": 3, "planetSize": size})
	SimCore.newMatch(S, 12345, {"p1": true, "p2": true}, su)
	return S


# {pairs, same, worst, text, across, n, people, landmarks, named (key -> [x, z, w, d]), boxes ([x, z, w, d] of every building, by x)}
func _read(S: SimState) -> Dictionary:
	var n: int = S.buildings.size()
	var span: float = float(SimConst.NC) * SimConst.COL
	var people: float = 0.0
	var landmarks: int = 0
	var named: Dictionary = {}
	var order: Array = range(n)
	order.sort_custom(func(a, b): return S.buildings[a].g.x < S.buildings[b].g.x)
	for i in range(n):
		var b = S.buildings[i]
		people += b.pop
		if b.landmark > 0:
			landmarks += 1
			named["%d/%d" % [b.place, b.plan]] = [b.g.x, b.g.z, b.g.w, b.g.d]
	var acc: Dictionary = {"pairs": 0, "same": 0, "worst": 0.0, "text": "", "across": 0}
	var wide: float = 0.0
	for bb in S.buildings:
		wide = maxf(wide, float(bb.g.w))
	for a in range(n):
		var i: int = order[a]
		var xa: float = S.buildings[i].g.x
		for c in range(a + 1, n):
			if S.buildings[order[c]].g.x - xa > wide:
				break
			_pair(S, i, order[c], acc)
		if xa < wide:   # the seam: the buildings at the far end of the loop that reach round to this one
			var c2: int = n - 1
			while c2 > a and span - S.buildings[order[c2]].g.x + xa <= wide:
				_pair(S, i, order[c2], acc)
				c2 -= 1
	var pairs: int = acc.pairs
	var same: int = acc.same
	var worst: float = acc.worst
	var text: String = acc.text
	var across: int = acc.across
	return {"named": named, "pairs": pairs, "same": same, "worst": worst, "text": text, "across": across, "n": n, "people": people, "landmarks": landmarks, "span": span}


## One pair of buildings, as drawn: counts it in acc when their strip boxes overlap by more than SLACK on both axes.
func _pair(S: SimState, i: int, j: int, acc: Dictionary) -> void:
	var A = S.buildings[i]
	var B = S.buildings[j]
	var ox: float = (A.g.w + B.g.w) * 0.5 - absf(SimWrap.sdx(A.g.x, B.g.x))
	var oz: float = (A.g.d + B.g.d) * 0.5 - absf(A.g.z - B.g.z)
	if ox <= SLACK or oz <= SLACK:
		return
	if A.place != B.place:
		acc.across += 1
		return
	acc.pairs += 1
	if int(A.row) == int(B.row):
		acc.same += 1
	if minf(ox, oz) > acc.worst:
		acc.worst = minf(ox, oz)
		acc.text = "B%d and B%d of place %d, %.0f by %.0f" % [i, j, A.place, ox, oz]


func _held(S: SimState, x: float, z: float, w: float, d: float) -> bool:
	for b in S.buildings:
		var dx: float = absf(SimWrap.sdx(x, b.g.x))
		if dx > (w + b.g.w) * 0.5 - SLACK:
			continue
		if (w + b.g.w) * 0.5 - dx > SLACK and (d + b.g.d) * 0.5 - absf(z - b.g.z) > SLACK:
			return true
	return false


func _world(planet: int, size: String, touch: int) -> void:
	var label: String = "the arena" if planet < 0 else "planet %d %s" % [planet, size]
	WorldPlan.overlapAllowed = negative
	var S: SimState = _match(planet, size, touch)
	var now: Dictionary = _read(S)
	var stood: Array = []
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
		if not _held(S, m[0], m[1], m[2], m[3]):
			unexplained.append(key)
	SimCore.dispose(S)
	ok(now.pairs == 0, "%s place: %d overlapping pairs (%d in one row) among %d buildings%s" % [label, now.pairs, now.same, now.n, "" if now.pairs == 0 else "; the worst " + now.text])
	ok(now.across == 0, "%s across: %d pairs of different places stand in one another" % [label, now.across])
	ok(absf(now.people - old.people) < 0.5 and unexplained.is_empty(), "%s people: %.0f (%.0f before); landmarks %d (%d), %d gone for a standing building, %d gone otherwise %s; buildings %d (%d before, %d fewer)" % [label, now.people, old.people, now.landmarks, old.landmarks, gone - unexplained.size(), unexplained.size(), str(unexplained.slice(0, 4)), now.n, old.n, old.n - now.n])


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
	SimCore.newMatch(A, 1, {}, {"intro": false, "horde": false})
	var r: Dictionary = _read(A)
	ok(r.pairs == 0, "the arena place: %d overlapping pairs among %d buildings%s" % [r.pairs, r.n, "" if r.pairs == 0 else "; the worst " + r.text])
	print("OVERLAP: %d check(s) failed%s" % [fails, " (negative control)" if negative else ""])
	end_check(0)
