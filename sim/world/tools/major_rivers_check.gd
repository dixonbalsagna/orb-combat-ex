extends "res://sim/world/tools/check_base.gd"
## The big rivers (WorldCourse; data/biomes/rivers.json major; docs/world/rivers.md), read on the real ground and not the climate grid. Ends on "MAJORS: N check(s) failed".
##   godot --headless --path . --script res://sim/world/tools/major_rivers_check.gd [-- --quick]
## Twelve planets as they come, six wetter ones (the water dial at +2) and two cold and two hot: every river starts at the bar or over at a glacier or in a lake with higher ground round part of it, only ever
## falls, has water at every point of its course and across it, is held by its banks, ends in a sea over the size, keeps clear of every place and winds. Each of those rows has a control: a river spoiled on
## purpose must fail it. Then the match: the line's water agrees with the field, a hole in a bed fills, the cache gives back the courses to the byte, and with the switch off nothing moves.

const SEEDS: Array = [7, 4, 5, 9, 1, 2, 3, 6, 8, 10, 11, 12]
const WET: Array = [104, 163, 19, 72, 162, 120]
const CLIMATES: Array = [[7, -2], [4, -2], [7, 2], [4, 2]]
const BH: float = 75.0

var bad: int = 0


class Box:
	extends RefCounted
	var fieldRecs: Array = []


func ok(c: bool, what: String) -> void:
	print("  ", "ok  " if c else "FAIL", " ", what)
	if not c:
		bad += 1


static func _unit(x: float, y: float, z: float) -> Array:
	var l: float = sqrt(x * x + y * y + z * z)
	return [x / l, y / l, z / l]


static func _pt(r: Dictionary, i: int) -> Array:
	return [r.xyz[3 * i], r.xyz[3 * i + 1], r.xyz[3 * i + 2]]


## The records of one river (the module reads a planet's whole list: one river is lent to it).
func _box(P, r: Dictionary) -> Box:
	var was = P.majors
	P.majors = [r]
	var B := Box.new()
	B.fieldRecs = WorldWaterRec.majorRecords(P)
	P.majors = was
	return B


## [natural height, shaped height, the reading] at q.
func _ground(P, B: Box, q: Array) -> Array:
	var h: float = WorldField.height(P, q[0], q[1], q[2])
	var hit: Array = WorldWaterRec.majorPick(WorldWaterRec.near(B, q[0], q[1], q[2]), q[0], q[1], q[2])
	return [h, h if hit.is_empty() else WorldWaterRec.majorShape(h, hit), hit]


## The sea cells of bodies over the size on the climate grid (the polar zone read on the surface the game stands on).
func _bigSeas(P) -> PackedByteArray:
	var G = P.grid
	var w: int = G.w
	var h: int = G.h
	var wet := PackedByteArray()
	wet.resize(w * h)
	for i in range(w * h):
		var y: float = -1.0 + (float(i / w) + 0.5) * 2.0 / float(h)
		var ht: float = G.ht[i]
		if absf(y) > float(P.c.polarY) - 0.07:
			var th: float = SimMathx.TAU * (float(i % w) + 0.5) / float(w)
			var c: float = sqrt(maxf(0.0, 1.0 - y * y))
			WorldPlanet.surfAt(P, c * SimDetMath.cos(th), y, c * SimDetMath.sin(th))
			ht = -1.0 if P.outB == WorldPlanet.BIO_SEA_ICE else P.outH
		wet[i] = 1 if ht < 0.0 else 0
	var big := PackedByteArray()
	big.resize(w * h)
	var seen := PackedByteArray()
	seen.resize(w * h)
	for i in range(w * h):
		if wet[i] == 0 or seen[i] == 1:
			continue
		var body: Array = [i]
		seen[i] = 1
		var k: int = 0
		while k < body.size():
			var c2: int = body[k]
			k += 1
			for dr in range(-1, 2):
				var rr: int = c2 / w + dr
				if rr < 0 or rr >= h:
					continue
				for dk in range(-1, 2):
					var m: int = rr * w + posmod(c2 % w + dk, w)
					if wet[m] == 1 and seen[m] == 0:
						seen[m] = 1
						body.append(m)
		if body.size() >= int(WorldRivers.data().major.seaCells):
			for c3 in body:
				big[c3] = 1
	return big


func _nearSea(P, big: PackedByteArray, q: Array) -> bool:
	var w: int = P.grid.w
	var h: int = P.grid.h
	var r: int = clampi(int(floor((q[1] + 1.0) * 0.5 * float(h))), 0, h - 1)
	var k: int = clampi(int(floor(fposmod(atan2(q[2], q[0]), TAU) / TAU * float(w))), 0, w - 1)
	for dr in range(-1, 2):
		for dk in range(-1, 2):
			if r + dr >= 0 and r + dr < h and big[(r + dr) * w + posmod(k + dk, w)] == 1:
				return true
	return false


## One river against the ground: the rows' counts of faults and its numbers. `extra` is a made-up place [q, radius] for the control.
func audit(P, r: Dictionary, big: PackedByteArray, extra: Array = [], bare: bool = false) -> Dictionary:   # bare: the banks read on the ground as it lay, nothing raised (a control)
	var d: Dictionary = WorldRivers.data().major
	var out: Dictionary = {"bar": 0, "falls": 0, "dry": 0, "held": 0, "sea": 0, "place": 0, "basin": 0, "straight": 0.0, "drop": 0.0, "two": 0.0, "points": 0, "deepest": 0.0, "length": 0.0, "basinWays": 16}
	var n: int = r.level.size()
	var B: Box = _box(P, r)
	if r.level[0] < float(d.barLow) * BH:
		out.bar += 1
	for i in range(1, n):
		if r.level[i] > r.level[i - 1] + 0.01:
			out.falls += 1
		if r.level[i] > r.level[0]:
			out.bar += 1
		out.drop = maxf(out.drop, r.level[i - 1] - r.level[i])
		out.two = maxf(out.two, r.level[maxi(0, i - 2)] - r.level[i])
	if r.level[n - 1] > 0.01:
		out.falls += 1
	var heads := PackedFloat64Array()
	for i in range(n - 1):
		var a: Array = _pt(r, i)
		var b: Array = _pt(r, i + 1)
		var t_: Array = _unit(b[0] - a[0], b[1] - a[1], b[2] - a[2])
		var mid: Array = _unit(a[0] + b[0], a[1] + b[1], a[2] + b[2])
		var side: Array = _unit(mid[1] * t_[2] - mid[2] * t_[1], mid[2] * t_[0] - mid[0] * t_[2], mid[0] * t_[1] - mid[1] * t_[0])
		var up: Array = [-mid[0] * mid[1], 1.0 - mid[1] * mid[1], -mid[2] * mid[1]]
		var east: Array = [-mid[2], 0.0, mid[0]]
		heads.append(atan2(t_[0] * up[0] + t_[1] * up[1] + t_[2] * up[2], t_[0] * east[0] + t_[1] * east[1] + t_[2] * east[2]))
		out.length += sqrt(pow(a[0] - b[0], 2.0) + pow(a[1] - b[1], 2.0) + pow(a[2] - b[2], 2.0)) * P.R
		for s in [0.0, 0.5]:
			var q: Array = _unit(a[0] + (b[0] - a[0]) * s, a[1] + (b[1] - a[1]) * s, a[2] + (b[2] - a[2]) * s)
			var half: float = 0.5 * lerpf(r.w[i], r.w[i + 1], s)
			for o in [0.0, -0.7, 0.7]:
				var qq: Array = _unit(q[0] + side[0] * o * half / P.R, q[1] + side[1] * o * half / P.R, q[2] + side[2] * o * half / P.R)
				var g: Array = _ground(P, B, qq)
				out.points += 1
				if g[2].is_empty():
					out.dry += 1
					continue
				var depth: float = float(g[2][2]) - float(g[1])
				out.deepest = maxf(out.deepest, depth if float(g[0]) >= WorldWater.SHORE_WET else 0.0)
				var seaEnd: bool = float(g[2][6]) >= 0.999 and float(g[2][2]) <= 0.5   # a mouth's last reach: the sea itself stands there, shallow over the bar
				if depth < (32.0 if o == 0.0 and not seaEnd else 8.0) and float(g[1]) >= WorldWater.SHORE_WET and not (o != 0.0 and float(g[2][6]) >= 0.5):   # (the sides of a mouth's fan may show a bar: the channel loses its sides there; its middle stays checked)
					out.dry += 1
			for o2 in [-1.0, 1.0]:
				var far: float = o2 * (half + 48.0) / P.R
				var qf: Array = _unit(q[0] + side[0] * far, q[1] + side[1] * far, q[2] + side[2] * far)
				var g2: Array = _ground(P, B, qf)
				var lv: float = lerpf(r.level[i], r.level[i + 1], s)
				if not g2[2].is_empty():
					if float(g2[2][0]) < 0.0:
						continue   # water (a bend's other side)
					lv = float(g2[2][2])
				if float(g2[0 if bare else 1]) < lv - 4.0 and float(g2[0]) >= WorldWater.SHORE_WET:
					out.held += 1
			var places: Array = []
			for k in range(P.n):
				places.append([[P.px[k], P.py[k], P.pz[k]], float(P.rad[k])])
			if not extra.is_empty():
				places.append(extra)
			for pl in places:
				var dist: float = sqrt(pow(q[0] - pl[0][0], 2.0) + pow(q[1] - pl[0][1], 2.0) + pow(q[2] - pl[0][2], 2.0)) * P.R
				if dist < float(pl[1]) + half:
					out.place += 1
					break
	var last: Array = _pt(r, n - 1)
	if not (WorldField.height(P, last[0], last[1], last[2]) < WorldWater.SHORE_WET and _nearSea(P, big, last)):
		out.sea += 1
	if not r.cold:
		var head: Array = _pt(r, 0)
		var basis: Array = WorldGlobe.basis(head)
		var ways: int = 0
		for bi in range(16):
			var ang: float = TAU * float(bi) / 16.0
			var dir: Array = [basis[0] * cos(ang) + basis[3] * sin(ang), basis[1] * cos(ang) + basis[4] * sin(ang), basis[2] * cos(ang) + basis[5] * sin(ang)]
			for s2 in range(1, 9):
				var away: float = (0.5 * r.w[0] + float(d.basinReach) * BH * float(s2) / 8.0) / P.R
				var qb: Array = _unit(head[0] + dir[0] * away, head[1] + dir[1] * away, head[2] + dir[2] * away)
				if WorldField.height(P, qb[0], qb[1], qb[2]) >= r.level[0] + float(d.basinRise) * BH:
					ways += 1
					break
		out.basinWays = ways
		if ways < int(d.basinWays):
			out.basin += 1
	# the longest stretch that turns less than 5 degrees in all
	var from: int = 0
	var turned: float = 0.0
	var marks: Array = [0.0]
	for i in range(1, heads.size()):
		marks.append(marks[i - 1] + absf(angle_difference(heads[i - 1], heads[i])))
	for i in range(heads.size()):
		while marks[i] - marks[from] > deg_to_rad(5.0):
			from += 1
		turned = maxf(turned, float(i - from + 1))
	out.straight = turned * out.length / maxf(1.0, float(n - 1)) / BH
	return out


## A source under the bar is allowed only on a planet that gets fewer than two rivers without the second look: the faults where one is not.
func _underBar(P, list: Array) -> int:
	var d: Dictionary = WorldRivers.data().major
	var low: int = list.filter(func(r): return r.level[0] < float(d.bar) * BH).size()
	if low == 0:
		return 0
	var was: float = float(d.barLow)
	d.barLow = d.bar
	var strict: int = WorldCourse.plan(P).size()
	d.barLow = was
	print("  note: the second look: %d river(s) at %.0f bh, %d with it" % [strict, float(d.bar), list.size()])
	return low if strict >= 2 else 0


func _rows(tag: String, seeds: Array, setup: Dictionary) -> Dictionary:
	var sum: Dictionary = {"rivers": 0, "cold": 0, "lake": 0, "few": 0, "none": 0, "bar": 0, "falls": 0, "dry": 0, "held": 0, "sea": 0, "place": 0, "basin": 0, "straight": 0.0, "drop": 0.0, "two": 0.0, "points": 0, "deepest": 0.0, "lengths": []}
	for sd in seeds:
		var seed_: int = sd[0] if sd is Array else sd
		var use: Dictionary = setup.duplicate()
		if sd is Array:
			use["dialClimate"] = sd[1]
		var was: Array = WorldDials.use(use)
		WorldPlanet.forget()
		WorldClimate.useGen(3)
		var P = WorldPlanet.make(seed_)
		var list: Array = WorldRivers.majorsOf(P)
		var big: PackedByteArray = _bigSeas(P)
		var say: Array = []
		sum.bar += _underBar(P, list)
		sum.rivers += list.size()
		sum.few += 1 if list.size() < 3 else 0
		sum.none += 1 if list.is_empty() else 0
		for r in list:
			var a: Dictionary = audit(P, r, big)
			sum.cold += 1 if r.cold else 0
			sum.lake += 0 if r.cold else 1
			for k in ["bar", "falls", "dry", "held", "sea", "place", "basin", "points"]:
				sum[k] += a[k]
			for k in ["straight", "drop", "two", "deepest"]:
				sum[k] = maxf(sum[k], a[k])
			sum.lengths.append(a.length / BH)
			say.append("%s %.0f bh up, %.0f long" % ["glacier" if r.cold else "lake", r.level[0] / BH, a.length / BH])
		print("  note: %s %d: %d river(s): %s" % [tag, seed_, list.size(), "; ".join(say)])
		WorldDials.restore(was)
	sum.lengths.sort()
	return sum


func _say(tag: String, s: Dictionary, everyOne: bool = true) -> void:   # a wetter planet may have little ground over the bar, and then few rivers or none
	if not everyOne and String(WorldStarts.data().get("set", "")) != "new-planet":   # the wetter planets' river count is asked of the new planets (their ranges feed glaciers): their commit's row
		print("  not judged, the new planets are off: %s: %d planet(s) with no river, %d rivers, 6 asked" % [tag, s.none, s.rivers])
	else:
		ok(s.none == 0 if everyOne else s.rivers >= 6, "%s: every planet has a river (%d have none; %d have under 3); %d rivers, %d from glaciers, %d from lakes, %.0f bh long in the middle" % [tag, s.none, s.few, s.rivers, s.cold, s.lake, s.lengths[s.lengths.size() / 2] if not s.lengths.is_empty() else 0.0])
	ok(s.rivers > 0 and s.bar == 0, "%s: every source is at the bar or over and its river's highest point (%d faults)" % [tag, s.bar])
	ok(s.rivers > 0 and s.falls == 0, "%s: the water only falls, and ends at the sea's level (%d faults; the biggest drop in one section %.1f bh)" % [tag, s.falls, s.drop / BH])
	var most: float = float(WorldRivers.data().major.get("dropMost", 0.0))
	ok(s.rivers > 0 and (most <= 0.0 or s.two <= most * BH + 0.01), "%s: no fall over %.0f bh in one section or two together (the most %.1f bh; 0: no limit)" % [tag, most, s.two / BH])
	ok(s.points > 0 and s.dry == 0, "%s: no dry point on the ground, along or across (%d of %d; deepest %.1f bh)" % [tag, s.dry, s.points, s.deepest / BH])
	ok(s.points > 0 and s.held == 0, "%s: the banks hold the water (%d places where the ground beside stands under it)" % [tag, s.held])
	ok(s.rivers > 0 and s.sea == 0, "%s: every river reaches a sea over the size (%d do not)" % [tag, s.sea])
	ok(s.points > 0 and s.place * 500 <= s.points, "%s: a river all but keeps off town ground (%d of %d points on it: one may run by or between towns, and their buildings stay dry, lake_pool_check)" % [tag, s.place, s.points])
	ok(s.basin == 0, "%s: every source lake has higher ground round part of it (%d have not)" % [tag, s.basin])
	ok(s.rivers > 0 and s.straight <= 24.0, "%s: no straight stretch over 24 bh (the longest turning under 5 degrees: %.0f bh)" % [tag, s.straight])
	ok(s.deepest <= 375.0 + 1.0, "%s: no water over 5 bh deep (%.1f)" % [tag, s.deepest / BH])


## A river spoiled on purpose must fail its row.
func _controls() -> void:
	WorldPlanet.forget()
	WorldClimate.useGen(3)
	var P = WorldPlanet.make(7)
	var list: Array = WorldRivers.majorsOf(P)
	var big: PackedByteArray = _bigSeas(P)
	var r: Dictionary = list[0]
	var n: int = r.level.size()
	var copy := func() -> Dictionary:
		var c: Dictionary = r.duplicate()
		for k in ["xyz", "level", "w", "d", "bank"]:
			c[k] = r[k].duplicate()
		return c
	var a: Dictionary = copy.call()
	a.level[n / 2] = a.level[0] + 10.0
	ok(audit(P, a, big).falls > 0, "control: a level raised half way down fails 'only falls'")
	var steep: Dictionary = copy.call()
	for i in range(n / 2):
		steep.level[i] += 900.0
	ok(audit(P, steep, big).two > 4.0 * BH, "control: a step of 12 bh half way down is more than 4 bh in two sections")
	var b: Dictionary = copy.call()
	for i in range(n / 3, n / 3 + 4):
		b.d[i] = 0.0
	ok(audit(P, b, big).dry > 0, "control: four sections with no depth fail 'no dry point'")
	var c_: Dictionary = copy.call()
	for i in range(n):
		c_.level[i] += 900.0
	ok(audit(P, c_, big, [], true).held > 0, "control: the water raised with no banks fails 'the banks hold it'")
	var e: Dictionary = copy.call()
	var keep: int = n / 2
	e.xyz.resize(3 * keep)
	for k in ["level", "w", "d", "bank"]:
		e[k].resize(keep)
	ok(audit(P, e, big).sea > 0, "control: a river cut off half way fails 'reaches a sea'")
	ok(audit(P, r, big, [_pt(r, n / 2), 600.0]).place > 0, "control: a place put on the course fails 'none through a place'")
	var f: Dictionary = copy.call()
	for i in range(n):
		f.level[i] = minf(f.level[i], float(WorldRivers.data().major.barLow) * BH - 10.0)
	ok(audit(P, f, big).bar > 0, "control: a source under the bar fails 'at the bar'")
	var g: Dictionary = copy.call()
	g.cold = false
	for i in range(n):
		g.level[i] += 3000.0
	ok(audit(P, g, big).basin > 0, "control: a lake with no ground over it fails 'higher ground round part of it'")
	var h: Dictionary = copy.call()
	var from: Array = _pt(r, 0)
	var to: Array = _pt(r, n - 1)
	for i in range(n):
		var t: float = float(i) / float(n - 1)
		var q: Array = _unit(from[0] + (to[0] - from[0]) * t, from[1] + (to[1] - from[1]) * t, from[2] + (to[2] - from[2]) * t)
		for k in range(3):
			h.xyz[3 * i + k] = q[k]
	ok(audit(P, h, big).straight > 24.0, "control: a ruled line fails 'no straight stretch'")


func _mk(sd: int, touch: int) -> SimState:
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 7, {"p1": false, "p2": false}, {"horde": false, "intro": false, "planet": sd, "touch": touch, "planetGen": 3, "planetSize": "medium"})
	S.out.fx.clear()
	return S


## A short match's hash: the first seed's, nobody playing.
func _short() -> int:
	var S: SimState = _mk(SEEDS[0], 1)
	for _t in range(120):
		SimCore.step(S)
		S.out.fx.clear()
	var h: int = hash(str(SimHash.stateHash(S)))
	SimCore.dispose(S)
	return h


func _spans(S: SimState) -> Array:
	var out: Array = []
	for lk in S.planetRing.get("lakes", []):
		if lk.size() > 4:
			out.append(lk)
	return out


## [ground, water] at column x of the line.
func _at(S: SimState, x: float) -> Array:
	var h: float = WorldTerrain.groundY(S, x)
	var p: Array = WorldCrater._pointOf(S, x)
	return [h, WorldField.recordWater(S, p[0], p[1], p[2], h)]


func _match() -> void:
	var lines: int = 0
	var crossed: int = 0
	var cols: int = 0
	var dry: int = 0
	var found: Array = []   # [seed, touch, column] of one river on a line
	for sd in SEEDS:
		for touch in [1, 2, 3]:
			var S: SimState = _mk(sd, touch)
			lines += 1
			var sp: Array = _spans(S)
			if not sp.is_empty():
				crossed += 1
				for e in sp:
					for c in range(int(e[0]), int(e[1]) + 1):
						var at: Array = _at(S, SimConst.COL * float(c))
						cols += 1
						if float(at[1]) <= 0.0 or WorldWater.depthOf(S, posmod(c, SimConst.NC)) <= 0.0:
							dry += 1
					if found.is_empty() and int(e[3]) >= 6:
						found = [sd, touch, int(e[0]) + int(e[3]) / 2]
			SimCore.dispose(S)
	ok(crossed > 0, "some first line crosses a river (%d of %d do)" % [crossed, lines])
	ok(cols > 0 and dry * 20 <= cols, "where it does, the sim's water and the field's are there (%d of %d columns without: a run's ends)" % [dry, cols])
	if found.is_empty():
		ok(false, "a hole opened into a river fills to its level (no river on any line)")
		return
	var S2: SimState = _mk(found[0], found[1])
	S2.powerOn = true
	var x: float = SimConst.COL * float(found[2])
	var far: float = SimWrap.wrap(x + 40000.0)
	for step_ in range(400):   # far from any water: high ground with no sea or river column within 1,500 units of it
		var tryAt: float = SimWrap.wrap(x + 40000.0 + 320.0 * float(step_))
		var dryGround: bool = float(_at(S2, tryAt)[0]) > 300.0
		for o in range(-12, 13):
			var near: Array = _at(S2, SimWrap.wrap(tryAt + 128.0 * float(o)))
			dryGround = dryGround and float(near[0]) > 60.0 and float(near[1]) <= 0.0
		if dryGround:
			far = tryAt
			break
	var a0: Array = _at(S2, x)
	var f0: Array = _at(S2, far)
	var level: float = float(a0[0]) + float(a0[1])
	WorldCrater.dig(S2, x, 6.0, S2.fighters[0], "impact")
	WorldCrater.dig(S2, far, 6.0, S2.fighters[0], "impact")
	var a1: Array = _at(S2, x)
	var f1: Array = _at(S2, far)
	ok(float(a1[0]) < float(a0[0]) - 20.0 and absf(float(a1[0]) + float(a1[1]) - level) < 12.0, "a hole in the bed fills to the river's level: ground %.0f to %.0f, surface %.0f against %.0f" % [float(a0[0]), float(a1[0]), float(a1[0]) + float(a1[1]), level])
	ok(float(f0[1]) > 0.0 or float(f1[1]) <= 0.0, "a hole far from any water stays dry (%.0f)" % float(f1[1]))
	SimCore.dispose(S2)


func _init() -> void:
	var quick: bool = OS.get_cmdline_user_args().has("--quick")
	ok(WorldRivers.dataErrors().is_empty(), "rivers.json is clean (%s)" % str(WorldRivers.dataErrors()))
	ok(not WorldRivers.enabled(), "the rivers ship off")

	# off, on, off: the same match before and after
	var before: int = _short()
	WorldRivers.setOn(true)
	var withRivers: SimState = _mk(SEEDS[0], 1)
	SimCore.dispose(withRivers)
	WorldRivers.setOn(false)
	var after: int = _short()
	var O: SimState = _mk(SEEDS[0], 1)
	var recs: int = 0
	for r in O.fieldRecs:
		if r.k == "river":
			recs += 1
	ok(before == after and recs == 0 and _spans(O).is_empty(), "off: no river record, no river on the line, and a match is the same before and after they were on (%d records)" % recs)
	SimCore.dispose(O)

	WorldRivers.setOn(true)
	WorldDials.data()["enabled"] = true   # this process only: the dials the wet, cold and hot planets are named by
	_say("12 planets", _rows("planet", SEEDS.slice(0, 2) if quick else SEEDS, {}))
	if not quick:
		_say("wetter planets", _rows("water +2, planet", WET, {"dialWater": 2}), false)
		_say("cold and hot", _rows("climate, planet", CLIMATES, {}))
	_controls()

	# the courses are kept with the planet, to the byte, and made the same twice
	WorldPlanet.forget()
	WorldClimate.useGen(3)
	var P = WorldPlanet.make(7)
	var bytes: PackedByteArray = WorldPlanetCache._packCourses(WorldRivers.majorsOf(P))
	var back = WorldPlanetCache._unpackCourses(bytes, 0)
	ok(back != null and WorldPlanetCache._packCourses(back) == bytes and WorldPlanetCache._packCourses(WorldCourse.plan(P)) == bytes, "the courses are kept to the byte and planned the same twice (%d bytes)" % bytes.size())

	_match()

	WorldRivers.setOn(false)
	print("MAJORS: %d check(s) failed" % bad)
	end_check(0 if bad == 0 else 1)
