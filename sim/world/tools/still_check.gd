extends "res://sim/world/tools/check_base.gd"
## Still water worked out once (WorldStill, WorldStillLand; docs/world/still-water.md): the pass gives water.js's own answers square for square, and keeps the rules on real planets. Ends on "STILLCHECK: N check(s) failed".
##   bash tools/godot-run.sh --path . --script res://sim/world/tools/still_check.gd [-- --negative-control] [-- --quick]
## The negative control changes one number of the rule and forgets one neighbour across the cube's edges: the rows that compare must fail. --quick leaves the planets out.

const Flat := preload("res://sim/world/tools/still/flat.gd")
const Sites := preload("res://sim/world/tools/still/sites.gd")
const CASES := "res://sim/world/tools/still/cases.json.gz"

var bad: int = 0
var control: bool = false


func ok(c: bool, what: String) -> void:
	print("  ", "ok  " if c else "FAIL", " ", what)
	if not c:
		bad += 1


## Steps back to values, water.js's "none" to ours.
func _sum(a: Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(a.size())
	var v: int = 0
	for n in range(a.size()):
		v += int(a[n])
		out[n] = WorldStill.NONE if v == Flat.JS_NONE else v
	return out


func _recs(a: Array) -> Array:
	var out: Array = []
	for r in a:
		var o: Dictionary = {}
		for k in r:
			o[k] = r[k] if r[k] is String else int(r[k])
		out.append(o)
	return out


func _differ(a, b) -> int:
	if a.size() != b.size():
		return maxi(a.size(), b.size())
	var n: int = 0
	for k in range(a.size()):
		if int(a[k]) != int(b[k]):
			n += 1
	return n


## One pile played on the flat land. slice 0: each answer in one go. Returns [land, answers, layers in order].
func _play(base_: PackedInt32Array, lvl: PackedInt32Array, recs: Array, stride: int, by: int, slice: int) -> Array:
	var land = Flat.new(base_, lvl)
	var ans := WorldStill.Answers.new(land)
	var step: int = recs.size() if by < 0 else by
	for k in range(0, recs.size(), step):
		var set_: Array = recs.slice(k, k + step)
		for r in set_:
			land.dig(r)
		for g in ([set_] if by < 0 else WorldStill.groups(land, set_)):
			var j := WorldStill.Job.new(ans, g, k * 5, stride, (1 << 30) if stride > 0 else 0)
			while not j.run(slice if slice > 0 else 1 << 30):
				pass
	return [land, ans]


func _same() -> void:
	print("against water.js")
	var raw := FileAccess.get_file_as_bytes(CASES).decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)
	var J: Dictionary = JSON.parse_string(raw.get_string_from_utf8())
	var base_ := _sum(J.base)
	var lvl := _sum(J.lvl)
	ok(base_.size() == Flat.NC * Flat.NR and J.cases.size() > 80, "the exported land and %d piles are read" % J.cases.size())
	if control:
		WorldStill.on()
		WorldStill.K_FALL += 16
	var answers: int = 0
	var squares: int = 0
	var wet: int = 0
	var off: Dictionary = {"squares": 0, "level": 0, "ground": 0, "when": 0, "pool": 0, "arrive": 0, "stream": 0, "fresh": 0, "pools": 0, "everywhere": 0, "sliced": 0, "read": 0}
	var first: String = ""
	var t0: int = Time.get_ticks_msec()
	for n in range(J.cases.size()):
		var c: Dictionary = J.cases[n]
		var recs: Array = _recs(c.recs)
		var got: Array = _play(base_, lvl, recs, int(c.stride), int(c.by), 0)
		var land = got[0]
		var ans: WorldStill.Answers = got[1]
		var was: int = 0
		for v in off.values():
			was += v
		if ans.layers.size() != c.layers.size():
			off.squares += 1
		for a in range(mini(ans.layers.size(), c.layers.size())):
			var l: WorldStill.Layer = ans.layers[a]
			var e: Dictionary = c.layers[a]
			answers += 1
			squares += e.cells.size()
			off.squares += _differ(l.cells, _sum(e.cells)) + (0 if l.s == int(e.s) and l.t0 == int(e.t0) else 1)
			off.level += _differ(l.H, _sum(e.H))
			if e.arrive.size() > 0:
				off.ground += _differ(l.G, _sum(e.G))
				off.arrive += _differ(l.arrive, _sum(e.arrive))
				off.fresh += _differ(l.fresh, e.fresh)
			off.when += _differ(l.still, _sum(e.still))
			off.pool += _differ(l.pool, e.pool)
			off.stream += _differ(l.stream, e.stream)
			var ps: Array = []
			for p in l.pools:
				ps.append_array([p.low, p.level, p.vol, p.cells, p.fill, p.first, p.full])
			var es: Array = []
			for p in e.pools:
				es.append_array(p)
			off.pools += _differ(ps, es)
		# the level on every fine square, dug or not
		var where := _sum(c.wet)
		var level := _sum(c.level)
		var want: Dictionary = {}
		for k in range(where.size()):
			want[where[k]] = level[k]
		wet += where.size()
		var some: int = 0
		for q in range(land.dug.size()):
			if land.dug[q] < 1 or land.level[q] != WorldStill.NONE:
				off.everywhere += 1 if want.has(q) else 0
				continue
			var v: int = ans.levelAt(q, land.now[q])
			if v != want.get(q, WorldStill.NONE):
				off.everywhere += 1
			elif v != WorldStill.NONE:
				some += 1
				if some % 37 == 0:   # what a fight reads there, before and after
					var l: WorldStill.Layer = null
					var h: int = -1
					for k in range(ans.layers.size() - 1, -1, -1):
						h = ans.speaks(ans.layers[k], q, land.now[q])
						if h >= 0:
							l = ans.layers[k]
							break
					var full: int = l.t0 + l.still[h]
					off.read += 0 if ans.depthAt(q, land.now[q], full) == v - land.now[q] and (l.fresh[h] == 0 or ans.layers.size() > 1 or ans.depthAt(q, land.now[q], full - 1) == 0) else 1
		if n % 4 == 0:   # the same work cut into slices, a few steps at a time and one at a time
			var cutUp: Array = _play(base_, lvl, recs, int(c.stride), int(c.by), 1 if n % 8 == 0 else 97)
			var B: WorldStill.Answers = cutUp[1]
			for a in range(ans.layers.size()):
				off.sliced += _differ(ans.layers[a].cells, B.layers[a].cells) + _differ(ans.layers[a].H, B.layers[a].H) + _differ(ans.layers[a].still, B.layers[a].still) + _differ(ans.layers[a].arrive, B.layers[a].arrive)
		var isNow: int = 0
		for v in off.values():
			isNow += v
		if isNow > was and first == "":
			first = " (first in '%s')" % c.name
	print("  (%d answers, %d squares, %d wet columns, %.1f s)" % [answers, squares, wet, (Time.get_ticks_msec() - t0) / 1000.0])
	ok(off.squares == 0 and off.ground == 0, "the same squares in the same order: %d and %d differ%s" % [off.squares, off.ground, first])
	ok(off.level == 0 and wet > 20000, "the same level on each: %d differ" % off.level)
	ok(off.when == 0, "a fight may read each on the same tick: %d differ" % off.when)
	ok(off.pool == 0 and off.pools == 0 and off.fresh == 0 and off.stream == 0, "the same pools, new water and thin runs: %d, %d, %d, %d differ" % [off.pool, off.pools, off.fresh, off.stream])
	ok(off.arrive == 0, "the first water gets to each at the same moment: %d differ" % off.arrive)
	ok(off.everywhere == 0, "the level between the squares, on every 32-unit column of the land: %d differ" % off.everywhere)
	ok(off.read == 0, "a fight reads it dry, then at that depth: %d differ" % off.read)
	ok(off.sliced == 0, "the same however the work is cut up: %d differ" % off.sliced)
	WorldStill._loaded = false


## A slow, plain solver over one answer's squares, written another way: sweep until nothing changes. The level on each square, or NONE.
func _slow(land: WorldStill.Land, l: WorldStill.Layer, recs: Array) -> PackedInt32Array:
	var hit: Dictionary = {}
	for r in recs:
		var c: Array = land.cover(r, l.s, false)
		for k in c[0]:
			hit[k] = true
	var g: Dictionary = {}
	var cut: Dictionary = {}
	var sea: Dictionary = {}
	var see := func(k: int) -> void:
		if not g.has(k):
			land.look(k)
			g[k] = land.g
			cut[k] = land.cut
			sea[k] = land.lvl if land.lvl != WorldStill.NONE and land.g < land.lvl else WorldStill.NONE
	var by: Dictionary = {}
	for k in l.cells:
		see.call(k)
		var ns: Array = []
		for q in range(4):
			var m: int = land.nb(k, q, l.s)
			if m >= 0:
				see.call(m)
				ns.append(m)
		by[k] = ns
	var held: Dictionary = {}
	var top: Dictionary = {}
	for k in l.cells:
		held[k] = WorldStill.HIGH
		top[k] = sea[k] if hit.has(k) else WorldStill.NONE
	var moved: bool = true
	while moved:
		moved = false
		for k in l.cells:
			if sea[k] != WorldStill.NONE:
				continue
			var low: int = WorldStill.HIGH
			for m in by[k]:
				low = mini(low, sea[m] if sea[m] != WorldStill.NONE else (held[m] if held.has(m) else g[m]))
			low = maxi(low, g[k])
			if low < held[k]:
				held[k] = low
				moved = true
	moved = true
	while moved:
		moved = false
		for k in l.cells:
			if sea[k] != WorldStill.NONE:
				continue
			for m in by[k]:
				var head: int = sea[m] if sea[m] != WorldStill.NONE else top.get(m, WorldStill.NONE)
				if head == WorldStill.NONE or head <= g[k]:
					continue
				var rest: int = held[k] if held[k] > g[k] else g[k] + mini(WorldStill.K_STREAM, cut[k] / 2)
				var v: int = mini(head, maxi(rest, mini(head - WorldStill.K_FALL * l.s, g[k] + cut[k] - cut[k] / 4)))
				if v > g[k] and v > top[k]:
					top[k] = v
					moved = true
	var out := PackedInt32Array()
	for k in l.cells:
		out.append(top[k])
	return out


## The squares of the lattice: every node has one key, its neighbours know it, and the steps are the length they should be, over the edges and corners of the cube too.
func _lattice(land: WorldStillLand, rng: RandomNumberGenerator) -> void:
	if control:
		WorldStillLand._across[1][0] = (int(WorldStillLand._across[1][0]) + 1) % 6
	var n: int = land.n4
	var wrong: int = 0
	var short: float = 1.0e9
	var long: float = 0.0
	var rims: int = 0
	var three: int = 0
	for t in range(3000):
		var s: int = [1, 2, 4, 8, 16][t % 5]
		var m: int = n / s
		var i: int = rng.randi_range(0, m) * s
		var j: int = rng.randi_range(0, m) * s
		if t % 3 == 1:
			i = 0 if t % 2 else n
		if t % 21 == 1:
			j = n if t % 4 > 1 else 0
		var f: int = rng.randi_range(0, 5)
		var k: int = land.join(f, i, j)
		if i == 0 or i == n or j == 0 or j == n:
			rims += 1
		var d: Array = WorldField.dirOf(f, i, j, n)
		land.dirOf(k)
		wrong += 0 if Sites.dist(d, [land.dx, land.dy, land.dz], land.R) < 1.0e-6 else 1
		wrong += 0 if land.keyOf(d) == k else 1
		var here: int = 0
		for q in range(4):
			var o: int = land.nb(k, q, s)
			if o < 0:
				continue
			here += 1
			var back: bool = false
			for p in range(4):
				back = back or land.nb(o, p, s) == k
			wrong += 0 if back else 1
			land.dirOf(o)
			var len: float = Sites.dist(d, [land.dx, land.dy, land.dz], land.R) / float(s)
			short = minf(short, len)
			long = maxf(long, len)
		three += 1 if here == 3 else 0
		wrong += 0 if here >= 3 else 1
	ok(wrong == 0 and rims > 800 and three > 10 and short > 20.0 and long < 33.0, "3,000 squares, %d on an edge of the cube and %d at a corner: one key each, neighbours both ways, steps of %.1f to %.1f units a column (%d wrong)" % [rims, three, short, long, wrong])


func _answersHash(ans: WorldStill.Answers) -> int:
	var h: int = 7
	for l in ans.layers:
		h = hash([h, l.s, l.cells, l.H, l.still, l.pool, l.arrive])
	return h


func _play2(S, sets: Array, units: int = 1 << 40) -> WorldStill.Answers:
	var ans := WorldStill.Answers.new(WorldStillLand.new(S))
	var tick: int = 0
	for g in sets:
		var j := WorldStill.Job.new(ans, g, tick)
		while not j.run(units):
			pass
		tick += 50
	return ans


func _hole(S, q: Array, r: float, deep: float) -> int:
	return WorldStore.add(S, q[0], q[1], q[2], r, deep, deep * 0.2, 9.0, 0, 0, S.T, 0)


func _planet(planet: int) -> void:
	print("planet %d" % planet)
	var S: SimState = Sites.match_(planet)
	var land := WorldStillLand.new(S)
	var F: WorldField.Field = land.F
	var rng := RandomNumberGenerator.new()
	rng.seed = 5 + planet
	if planet == 7:
		_lattice(land, rng)
	var sites: Array = Sites.shores(S, 3, 6000.0, 0.0)
	ok(sites.size() == 3, "three shores are found")

	var differ: int = 0
	var fine: int = 0
	for t in range(1500):   # the direct read is the public one: half at the shores, half anywhere
		var q: Array = Sites.unit([rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)])
		if t % 2:
			var o: Array = sites[t % 3]
			q = Sites.unit([o[0][0] + rng.randf_range(-0.05, 0.05), o[0][1] + rng.randf_range(-0.05, 0.05), o[0][2] + rng.randf_range(-0.05, 0.05)])
		land.dirOf(land.keyOf(q))
		var a: float = land.fieldAt(land.pf, land.pi, land.pj)
		WorldField.sample(F, land.dx, land.dy, land.dz)
		differ += 0 if absf(a - F.oh) < 1.0e-4 else 1
		fine += 1 if WorldField.cellRefined(F, land.pf, mini(land.pi / 4, F.N - 1), mini(land.pj / 4, F.N - 1)) else 0
	ok(differ == 0 and fine > 100, "the ground read at the node is the game's own read there: %d of 1,500 differ (%d in cells read at 32 units)" % [differ, fine])

	var sets: Array = []
	var line: Array = sites[0]
	for n in range(3):
		sets.append([_hole(S, sites[n][0], 480.0, 106.0)])
	sets.append([_hole(S, Sites.along(line[0], line[1], 800.0, land.R), 480.0, 106.0)])             # a second hole that opens into the first
	var cuts: Array = []
	for n in range(10):
		cuts.append(WorldStore.addTrench(S, Sites.along(line[0], line[1], 1000.0 + n * 90.0, land.R), Sites.along(line[0], line[1], 1090.0 + n * 90.0, land.R), 150.0, 150.0, S.T, 0))
	sets.append(cuts)                                                                                 # and a trench on from there, its cuts answered together
	sets.append([_hole(S, sites[1][0], 975.0, 214.0)])
	# each answer is made on the ground of its own blow: play the store up record by record
	var full: PackedFloat64Array = PackedFloat64Array(S.store)
	var ans := WorldStill.Answers.new(land)
	var bad2: Dictionary = {"slow": 0, "healthy": 0, "above": 0, "wall": 0, "wet": 0, "early": 0}
	var highest: int = 0
	var tick: int = 0
	for g in sets:
		_upTo(S, full, g[g.size() - 1] + 1)
		var l: WorldStill.Layer = WorldStill.solve(ans, g, tick)
		tick += 50
		var slow: PackedInt32Array = _slow(land, l, g)
		bad2.slow += _differ(l.H, slow)
		for h in range(l.cells.size()):
			land.look(l.cells[h])
			var lv: int = l.H[h]
			if lv != WorldStill.NONE:
				bad2.wet += 1
				bad2.healthy += 1 if land.cut < 1 and int(land.base[l.cells[h]][2]) == WorldStill.NONE else 0   # (sea bed that the blow's level floor raised is still under the sea)
				highest = maxi(highest, lv)
			elif land.g < 0 and land.lvl == WorldStill.NONE:
				for q in range(4):
					var m: int = l.at.get(land.nb(l.cells[h], q, l.s), -1)
					if m >= 0 and l.H[m] == 0:
						bad2.wall += 1   # dry below the sea's level, beside water that stands at it
						break
			if l.fresh[h] == 1 and l.still[h] < WorldStill.K_DELAY + WorldStill.K_FILL_MIN:
				bad2.early += 1
	ok(bad2.slow == 0 and bad2.wet > 400, "the slow solver's answer on the real ground, square for square: %d of %d wet squares differ" % [bad2.slow, bad2.wet])
	ok(bad2.healthy == 0 and bad2.wall == 0 and bad2.early == 0, "no water on ground that was dry and is not dug, no wall of water beside a dry square, none to be read before %d ticks: %d, %d, %d" % [WorldStill.K_DELAY + WorldStill.K_FILL_MIN, bad2.healthy, bad2.wall, bad2.early])
	var want: int = _answersHash(ans)

	if "giveGround" in land:   # (only with given-ground.patch: the store told the ground already read, or left to read it again)
		var other := WorldStillLand.new(S)
		other.set("giveGround", false)
		var apart: int = 0
		var asked: int = 0
		for l in ans.layers:
			for k in l.cells:
				land.look(k)
				other.look(k)
				asked += 1
				apart += 0 if land.g == other.g and land.cut == other.cut and land.lvl == other.lvl else 1
		ok(apart == 0 and asked > 800, "the ground is the same whether the store is told it or reads it again: %d of %d squares differ" % [apart, asked])

	# a rollback: cut to three blows, and play them again, on a planet whose nodes are read afresh and in another order, a few steps at a time
	WorldField.forget()
	_upTo(S, full, 3)
	var B := WorldStill.Answers.new(WorldStillLand.new(S))
	tick = 0
	for n in range(sets.size()):
		_upTo(S, full, sets[n][sets[n].size() - 1] + 1)
		if n == 2:
			WorldStill.solve(B, sets[n], tick)
			WorldStill.solve(B, sets[0], tick)   # an answer that a rollback then takes away
			B.cut(2)
		var j := WorldStill.Job.new(B, sets[n], tick)
		while not j.run(150):
			pass
		tick += 50
	ok(_answersHash(B) == want, "blows taken back and played again on a planet read afresh, in slices, give the same water")

	# the quick no
	var dry: int = 0
	var wrong: int = 0
	var n0: int = S.storeN
	for t in range(120):
		var q: Array = Sites.unit([rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)])
		var k: int = _hole(S, q, 300.0 + 5.0 * t, 60.0 + t)
		if not land.mayFill(k):
			dry += 1
			var l2 := _all(land, k)
			wrong += 1 if l2.wet > 0 else 0
		_upTo(S, PackedFloat64Array(S.store), n0)
	ok(wrong == 0 and dry > 5, "a hole the quick look calls dry is dry: %d of 120 anywhere on the planet, %d wrongly" % [dry, wrong])
	SimCore.dispose(S)


## One hole answered in full, whatever the quick look says.
func _all(land: WorldStillLand, k: int) -> WorldStill.Layer:
	var j := WorldStill.Job.new(WorldStill.Answers.new(land), [k], 0)
	j.phase = 1
	while not j.run(1 << 40):
		pass
	return j.layer


func _upTo(S, full: PackedFloat64Array, n: int) -> void:
	S.store = full.slice(0, n * WorldStore.STRIDE)
	S.storeN = n
	S.storeHash = hash(full.slice(0, n * WorldStore.STRIDE))   # (the store's index is derived again)


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	control = args.has("--negative-control")
	ok(WorldStill.dataErrors().is_empty() and not WorldStill.on(), "still.json reads, and is off %s" % str(WorldStill.dataErrors()))
	_same()
	if not args.has("--quick"):
		for planet in [7, 4, 5, 9]:
			_planet(planet)
	print("STILLCHECK: %d check(s) failed" % bad)
	end_check(0 if bad == 0 else 1)
