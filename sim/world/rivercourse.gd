class_name WorldCourse
extends RefCounted
## The big rivers' courses (docs/world/rivers.md; data/biomes/rivers.json major), worked once where a gen 3 planet is made and kept with it (WorldPlanet.PlanetJob, WorldPlanetCache). A river starts at least
## `bar` body heights above the sea, at a glacier (cold) or in a lake that lies in a basin (milder), and its water only falls from there to a sea of at least `seaCells` climate cells.
##
## The route is searched on the climate grid from the sea inward (the cheapest way down, never needing a cut over `gridCut`, never through a place or a polar ice cap), one search a planet. A head is then
## taken from the highest ground, two glaciers and two lakes where the planet has both. Its course is fitted to the real ground: the grid path is smoothed, moved sideways into the valleys, given gentle
## bends in the hills and wide ones on the flat, and one water level is laid along it, never rising. Where that level would need a deeper cut than `cut` or a higher bank than `levee`, the head is refused.
## No draw: the bends' phase is a hash of the seed. Pure in the planet and the data.

const BH: float = 75.0
## About what a planet's courses cost in the job's units (20 us each): 420 to 720 ms on planets 7, 4, 5 and 9. A loading screen's total counts it (sim/core/planet_load.gd).
const UNITS: int = 35000

## Heights of the climate grid as the search sees them: below zero is sea.
var _P: WorldPlanet.Planet
var _d: Dictionary
var _w: int = 0
var _h: int = 0
var _ph: int = 0
var _pos: int = 0
var done: bool = false
var out: Array = []
var spent: int = 0                 # units of work done (about 20 us each), for the planet job's budget
var fails: Dictionary = {}         # why heads were refused, by count (tools)

var _cx := PackedFloat64Array()
var _cy := PackedFloat64Array()
var _cz := PackedFloat64Array()
var _H := PackedFloat64Array()
var _blocked := PackedByteArray()
var _sea := PackedByteArray()      # 1: a sea cell of a body over the size
var _cost := PackedFloat64Array()
var _top := PackedFloat64Array()   # the highest ground on the way from this cell to the sea
var _next := PackedInt32Array()
var _len := PackedFloat64Array()   # the way's length to the sea, units
var _done := PackedByteArray()
var _hp := PackedFloat64Array()
var _hi := PackedInt32Array()
var _cands: Array = []
var _cold := PackedByteArray()     # 0 not asked, 1 mild, 2 cold
var _pass: int = 0
var _ci: int = 0
var _got: int = 0
var _tries: int = 0
var _used: Dictionary = {}         # grid cells the taken rivers run through
var _failed: Array = []            # heads refused, cells
var _build = null                  # the course being fitted (Build)
var _bar: float = 0.0   # the least height of a source in use, body heights: data's bar, or barLow on a second look


func _init(P: WorldPlanet.Planet) -> void:
	_P = P
	_d = WorldRivers.data().major
	_w = P.grid.w
	_h = P.grid.h


## The planet's big rivers, the whole of the work.
static func plan(P: WorldPlanet.Planet) -> Array:
	var j := WorldCourse.new(P)
	while not j.step(1 << 40):
		pass
	return j.out


## Spends about `budget` units (20 us); true when the rivers are made (`out`).
func step(budget: int) -> bool:
	var left: int = budget
	while not done and left > 0:
		var u: int = _stepOne(left)
		spent += u
		left -= u
	return done


func _stepOne(left: int) -> int:
	var n: int = _w * _h
	if _ph == 0:   # the cells: points, heights (in the polar zone the surface the game stands on), and what is closed to a river
		if _pos == 0:
			_cx.resize(n)
			_cy.resize(n)
			_cz.resize(n)
			_H.resize(n)
			_blocked.resize(n)
			_cold.resize(n)
		var r: int = _pos
		var y: float = -1.0 + (float(r) + 0.5) * 2.0 / float(_h)
		var c: float = sqrt(maxf(0.0, 1.0 - y * y))
		var polar: bool = absf(y) > float(_P.c.polarY) - 0.07
		var units: int = _w / 4
		var reachAdd: float = float(_d.margin) + 0.5 * float(_d.widthMouth)
		for k in range(_w):
			var i: int = r * _w + k
			var th: float = SimMathx.TAU * (float(k) + 0.5) / float(_w)
			var x: float = c * SimDetMath.cos(th)
			var z: float = c * SimDetMath.sin(th)
			_cx[i] = x
			_cy[i] = y
			_cz[i] = z
			var ht: float = _P.grid.ht[i]
			var closed: bool = false
			if polar:
				WorldPlanet.surfAt(_P, x, y, z)
				ht = -1.0 if _P.outB == WorldPlanet.BIO_SEA_ICE else _P.outH
				closed = ht >= 0.0 and _P.outB == WorldPlanet.BIO_ICE_SHEET
				units += 2
			_H[i] = ht
			if not closed and ht >= 0.0:
				closed = _nearPlace(x, y, z, reachAdd)
			_blocked[i] = 1 if closed else 0
		_pos += 1
		if _pos >= _h:
			_ph = 1
			_pos = 0
		return units
	if _ph == 1:   # the seas over the size
		_seas()
		_ph = 2
		return 400
	if _ph == 2:   # the search from the sea inward
		return _search(left)
	if _ph == 3:   # the heads, highest first
		_candidates()
		_ph = 4
		return 800
	if _ph == 4:
		return _take(left)
	done = true
	return 1


func _nearPlace(x: float, y: float, z: float, add: float) -> bool:
	var P := _P
	for i in range(P.n):
		var reach: float = (P.rad[i] + add) / P.R
		var dx: float = P.px[i] - x
		var dy: float = P.py[i] - y
		var dz: float = P.pz[i] - z
		if dx * dx + dy * dy + dz * dz < reach * reach:
			return true
	return false


func _nb(c: int, out_: PackedInt32Array) -> void:
	var r: int = c / _w
	var k: int = c - r * _w
	out_.clear()
	for dr in range(-1, 2):
		var rr: int = r + dr
		if rr < 0 or rr >= _h:
			continue
		for dk in range(-1, 2):
			if dr != 0 or dk != 0:
				out_.append(rr * _w + posmod(k + dk, _w))


func _gap(a: int, b: int) -> float:
	var dx: float = _cx[a] - _cx[b]
	var dy: float = _cy[a] - _cy[b]
	var dz: float = _cz[a] - _cz[b]
	return sqrt(dx * dx + dy * dy + dz * dz) * _P.R


func _seas() -> void:
	var n: int = _w * _h
	_sea.resize(n)
	var seen := PackedByteArray()
	seen.resize(n)
	var nb := PackedInt32Array()
	var least: int = int(_d.seaCells)
	for i in range(n):
		if seen[i] != 0 or _H[i] >= 0.0:
			continue
		var body := PackedInt32Array([i])
		seen[i] = 1
		var q: int = 0
		while q < body.size():
			_nb(body[q], nb)
			q += 1
			for m in nb:
				if seen[m] == 0 and _H[m] < 0.0:
					seen[m] = 1
					body.append(m)
		if body.size() >= least:
			for c in body:
				_sea[c] = 1


func _search(left: int) -> int:
	var n: int = _w * _h
	if _cost.is_empty():
		_cost.resize(n)
		_cost.fill(1.0e18)
		_top.resize(n)
		_next.resize(n)
		_next.fill(-1)
		_len.resize(n)
		_len.fill(0.0)
		_done.resize(n)
		for i in range(n):
			if _sea[i] == 1:
				_cost[i] = 0.0
				WorldRivers.Flow._push(_hp, _hi, 0.0, i)
		return 200
	var units: int = 0
	var cutMax: float = float(_d.gridCut) * BH
	var climb: float = float(_d.climbCost)
	var nb := PackedInt32Array()
	while _hi.size() > 0 and units < left:
		var c: int = _hi[0]
		WorldRivers.Flow._pop(_hp, _hi)
		if _done[c] == 1:
			continue
		_done[c] = 1
		units += 1
		_nb(c, nb)
		var hc: float = maxf(0.0, _H[c])
		for a in nb:
			if _done[a] == 1 or _H[a] < 0.0 or _blocked[a] == 1:
				continue
			var ha: float = _H[a]
			if ha < _top[c] - cutMax:   # water from here would have to climb that far on its way down
				continue
			var nc: float = _cost[c] + _gap(a, c) / BH * (1.0 + ha / (12.0 * BH)) + climb * maxf(0.0, hc - ha) / BH
			if nc < _cost[a]:
				_cost[a] = nc
				_top[a] = maxf(_top[c], ha)
				_next[a] = c
				_len[a] = _len[c] + _gap(a, c)
				WorldRivers.Flow._push(_hp, _hi, nc, a)
	if _hi.is_empty():
		_ph = 3
	return maxi(1, units)


func _candidates() -> void:
	if _bar <= 0.0:
		_bar = float(_d.bar)
	_cands.clear()
	var bar: float = (_bar + 3.0) * BH   # the grid's cell stands over the ground the course will find there
	for i in range(_w * _h):
		if _H[i] >= bar and _next[i] >= 0:
			_cands.append(i)
	var H := _H
	_cands.sort_custom(func(a, b): return H[a] > H[b] or (H[a] == H[b] and a < b))


func _isCold(c: int) -> bool:
	if _cold[c] == 0:
		var T: float = float(WorldClimate.climateAt(_P, _cx[c], _cy[c], _cz[c], _H[c])[0])
		_cold[c] = 2 if T < float(_d.glacierT) else 1
	return _cold[c] == 2


## Higher ground round part of the cell, on the grid: of its eight ways, at least three rise by `rise` within three cells.
func _basinGrid(c: int) -> bool:
	var r: int = c / _w
	var k: int = c - r * _w
	var need: float = _H[c] + float(_d.basinRise) * BH
	var up: int = 0
	for dr in range(-1, 2):
		for dk in range(-1, 2):
			if dr == 0 and dk == 0:
				continue
			for s in range(1, 4):
				var rr: int = r + dr * s
				if rr < 0 or rr >= _h:
					break
				if _H[rr * _w + posmod(k + dk * s, _w)] >= need:
					up += 1
					break
	return up >= 3


func _path(c: int) -> PackedInt32Array:
	var p := PackedInt32Array([c])
	while _next[c] >= 0:
		c = _next[c]
		p.append(c)
	return p


## The heads: two from glaciers, two from lakes, then whatever is left, each fitted to the ground; up to `count` rivers, heads and mouths apart and no cell shared.
func _take(left: int) -> int:
	if _build != null:
		var u: int = _build.step(left)
		if _build.done:
			var res: Dictionary = _build.result
			if res.has("fail"):
				fails[res.fail] = int(fails.get(res.fail, 0)) + 1
				_failed.append(_build.cells[0])
			else:
				out.append(res)
				_got += 1
				for c in _build.cells:
					_used[c] = true
			_build = null
		return u
	var passes: Array = [[3, int(_d.get("longWant", 0))], [2, 2], [1, 2], [0, 4]]   # [3 long, 2 cold, 1 mild, 0 either; how many]
	var longLen: float = float(_d.get("longShare", 0.0)) * SimMathx.TAU * _P.R
	var count: int = int(_d.count)
	if _pass >= passes.size() and out.size() < 2 and _bar > float(_d.barLow):   # a planet with fewer than two rivers looks again from lower ground, never below barLow
		_bar = float(_d.barLow)
		out.clear()
		_used.clear()
		_candidates()
		_failed.clear()
		_pass = 0
		_ci = 0
		_got = 0
		_tries = 0
		return 1
	if _pass >= passes.size() or out.size() >= count:
		_ph = 5
		return 1
	var want: int = passes[_pass][0]
	var units: int = 0
	while units < 200:
		if _ci >= _cands.size() or _got >= int(passes[_pass][1]) or _tries >= int(_d.tries):
			_pass += 1
			_ci = 0
			_got = 0
			_tries = 0
			return units + 1
		var s: int = _cands[_ci]
		_ci += 1
		units += 1
		var apart: float = float(_d.apart)
		var near: bool = false
		for c in out:
			if _gap(s, int(c.head)) < apart:
				near = true
		if absf(_cy[s]) > float(_d.get("polarHead", 2.0)):   # not all at the poles
			var high: int = 0
			for c in out:
				if absf(_cy[int(c.head)]) > float(_d.polarHead):
					high += 1
			if high >= int(_d.get("polarMost", 0)) or want == 3:
				near = true
		if want == 3 and _len[s] < longLen:
			near = true
		for f in _failed:
			if _gap(s, f) < 3000.0:
				near = true
		if near:
			continue
		var cold: bool = _isCold(s)
		if (want == 2 and not cold) or (want == 1 and cold):
			continue
		if not cold and not _basinGrid(s):
			continue
		if _len[s] < float(_d.minLen) * BH:
			continue
		var cells: PackedInt32Array = _path(s)
		var shared: bool = false
		for i in range(cells.size()):
			if _used.has(cells[i]):
				shared = true
				break
		if shared:
			continue
		var mouth: int = cells[cells.size() - 2]
		for c in out:
			if _gap(mouth, int(c.mouth)) < 0.5 * apart:
				shared = true
		if shared:
			continue
		_tries += 1
		_build = Build.new(self, cells, cold)
		return units + 1
	return units


## ===================================================================== a course on the ground
## One head's course, fitted a few sections at a time: the grid path smoothed and read across at every section, moved into the low ground, given its bends, and one level laid along it.
class Build extends RefCounted:
	const BH: float = 75.0
	const SPACING: float = 260.0      # units between sections
	const BANK_STEP: float = 24.0   # the most a bank's width changes from one section to the next, going down
	const OFFS: int = 6               # cross offsets each side
	const OFF: float = 130.0          # units between cross offsets

	var J: WorldCourse
	var cells: PackedInt32Array
	var cold: bool = false
	var done: bool = false
	var result: Dictionary = {}
	var _base: Array = []             # section points, unit vectors [x, y, z]
	var _nrm: Array = []              # section normals
	var _hs := PackedFloat64Array()   # heights across: sections * (2 OFFS + 1)
	var _shut := PackedByteArray()    # 1: that point is too near a place
	var _k: int = -1

	func _init(j: WorldCourse, c: PackedInt32Array, isCold: bool) -> void:
		J = j
		cells = c
		cold = isCold

	static func _unit(x: float, y: float, z: float) -> Array:
		var l: float = sqrt(x * x + y * y + z * z)
		return [x / l, y / l, z / l]

	func _openSea(at: Array, side: Array, wide: float) -> bool:
		for o in [0.0, -0.18, 0.18, -0.35, 0.35, -0.5, 0.5]:
			if _height(at if o == 0.0 else _off(at, side, o * wide)) >= WorldWater.SHORE_WET:
				return false
		return true


	func _off(p: Array, n: Array, o: float) -> Array:
		var s: float = o / J._P.R
		return _unit(p[0] + n[0] * s, p[1] + n[1] * s, p[2] + n[2] * s)

	func _chord(a: Array, b: Array) -> float:
		var dx: float = a[0] - b[0]
		var dy: float = a[1] - b[1]
		var dz: float = a[2] - b[2]
		return sqrt(dx * dx + dy * dy + dz * dz) * J._P.R

	func _height(p: Array) -> float:
		return WorldField.height(J._P, p[0], p[1], p[2])

	## The sections' points and normals along a polyline of unit vectors, every SPACING units.
	func _resample(pts: Array) -> Array:
		var res: Array = [pts[0]]
		var carry: float = 0.0
		for i in range(1, pts.size()):
			var a: Array = pts[i - 1]
			var b: Array = pts[i]
			var l: float = _chord(a, b)
			var at: float = SPACING - carry
			while at < l:
				var t: float = at / l
				res.append(_unit(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t))
				at += SPACING
			carry = l - (at - SPACING)
		if _chord(res[res.size() - 1], pts[pts.size() - 1]) > 0.3 * SPACING:
			res.append(pts[pts.size() - 1])
		return res

	func _normals(pts: Array) -> Array:
		var res: Array = []
		var n: int = pts.size()
		for i in range(n):
			var a: Array = pts[maxi(0, i - 1)]
			var b: Array = pts[mini(n - 1, i + 1)]
			var p: Array = pts[i]
			var tx: float = b[0] - a[0]
			var ty: float = b[1] - a[1]
			var tz: float = b[2] - a[2]
			res.append(_unit(p[1] * tz - p[2] * ty, p[2] * tx - p[0] * tz, p[0] * ty - p[1] * tx))
		return res

	func step(left: int) -> int:
		if _k < 0:
			var pts: Array = []
			for c in cells:
				pts.append([J._cx[c], J._cy[c], J._cz[c]])
			for pass_ in range(3):   # corners cut, the ends kept
				var q: Array = [pts[0]]
				for i in range(pts.size() - 1):
					var a: Array = pts[i]
					var b: Array = pts[i + 1]
					q.append(_unit(0.75 * a[0] + 0.25 * b[0], 0.75 * a[1] + 0.25 * b[1], 0.75 * a[2] + 0.25 * b[2]))
					q.append(_unit(0.25 * a[0] + 0.75 * b[0], 0.25 * a[1] + 0.75 * b[1], 0.25 * a[2] + 0.75 * b[2]))
				q.append(pts[pts.size() - 1])
				pts = q
			_base = _resample(pts)
			_nrm = _normals(_base)
			_hs.resize(_base.size() * (2 * OFFS + 1))
			_shut.resize(_hs.size())
			_k = 0
			return 40
		var units: int = 0
		var reachAdd: float = float(J._d.margin) + 0.5 * float(J._d.widthMouth)
		while _k < _base.size() and units < left:
			for o in range(-OFFS, OFFS + 1):
				var q: Array = _off(_base[_k], _nrm[_k], OFF * float(o))
				_hs[_k * (2 * OFFS + 1) + o + OFFS] = WorldField.heightBake(J._P, q[0], q[1], q[2])
				_shut[_k * (2 * OFFS + 1) + o + OFFS] = 1 if J._nearPlace(q[0], q[1], q[2], reachAdd) else 0
			_k += 1
			units += 2 * OFFS + 1
		if _k < _base.size():
			return units
		_finish()
		done = true
		return units + 300

	func _fail(why: String) -> void:
		result = {"fail": why}

	func _finish() -> void:
		var d: Dictionary = J._d
		var P := J._P
		var n: int = _base.size()
		var m: int = 2 * OFFS + 1
		if n < 8:
			return _fail("short")
		# into the low ground: the cheapest run of offsets along the sections (low is cheap, a sharp move sideways is dear)
		var cost := PackedFloat64Array()
		cost.resize(n * m)
		var back := PackedInt32Array()
		back.resize(n * m)
		for o in range(m):
			cost[o] = 0.0 if o == OFFS else 1.0e9
		for i in range(1, n):
			for o in range(m):
				var tilt: float = absf(_hs[i * m + mini(m - 1, o + 3)] - _hs[i * m + maxi(0, o - 3)])   # a hillside's side is dear: a valley's floor is level across
				var here: float = (maxf(_hs[i * m + o], -BH) + 0.5 * tilt) / BH + 0.08 * absf(float(o - OFFS)) + (1.0e6 if _shut[i * m + o] == 1 else 0.0)
				var best: float = 1.0e18
				var bj: int = o
				for j in range(maxi(0, o - 2), mini(m, o + 3)):
					var c: float = cost[(i - 1) * m + j] + 1.2 * float((o - j) * (o - j))
					if c < best:
						best = c
						bj = j
				cost[i * m + o] = best + here
				back[i * m + o] = bj
		var off := PackedFloat64Array()
		off.resize(n)
		var at: int = 0
		for o in range(1, m):
			if cost[(n - 1) * m + o] < cost[(n - 1) * m + at]:
				at = o
		if cost[(n - 1) * m + at] >= 1.0e6:
			return _fail("place")
		for i in range(n - 1, -1, -1):
			off[i] = float(at - OFFS) * OFF
			if i > 0:
				at = back[i * m + at]
		for pass_ in range(2):
			var sm := off.duplicate()
			for i in range(1, n - 1):
				sm[i] = (off[i - 1] + 2.0 * off[i] + off[i + 1]) * 0.25
			off = sm
		# the bends: wide on the flat, gentle in the hills, none at the very ends
		var flat := PackedFloat64Array()
		flat.resize(n)
		for i in range(n):
			var lo: float = 1.0e18
			var hi: float = -1.0e18
			for o in range(m):
				lo = minf(lo, _hs[i * m + o])
				hi = maxf(hi, _hs[i * m + o])
			flat[i] = clampf((4.0 * BH - (hi - lo)) / (3.0 * BH), 0.0, 1.0)   # 1: under 1 bh of relief across, 0: over 4
		for pass_ in range(3):
			var sm2 := flat.duplicate()
			for i in range(1, n - 1):
				sm2[i] = (flat[i - 1] + flat[i] + flat[i + 1]) / 3.0
			flat = sm2
		var seed_: int = int(P.seed) * 977 + int(cells[0])
		var ph1: float = float(posmod(seed_ * 2654435761, 6283)) * 0.001
		var ph2: float = float(posmod(seed_ * 40503 + 17, 6283)) * 0.001
		var total: float = SPACING * float(n - 1)
		var bends: Array = [d.bendHill, d.bendFlat]
		var phase: float = 0.0
		var pts: Array = []
		for i in range(n):
			var f: float = flat[i]
			var amp: float = SimMathx.jlerp(float(bends[0].bh), float(bends[1].bh), f) * BH
			var wave: float = SimMathx.jlerp(float(bends[0].every), float(bends[1].every), f) * BH
			phase += SimMathx.TAU * SPACING / wave
			var s: float = SPACING * float(i)
			var taper: float = clampf(minf(s, total - s) / (8.0 * BH), 0.0, 1.0)
			var bend: float = amp * taper * (SimDetMath.sin(phase + ph1) + 0.4 * SimDetMath.sin(2.3 * phase + ph2)) / 1.2
			var q: Array = _off(_base[i], _nrm[i], off[i] + bend)
			if J._nearPlace(q[0], q[1], q[2], float(d.margin) + 0.5 * float(d.widthMouth)):
				q = _off(_base[i], _nrm[i], off[i])
				if J._nearPlace(q[0], q[1], q[2], float(d.margin) + 0.5 * float(d.widthMouth)):
					q = _base[i]
					if J._nearPlace(q[0], q[1], q[2], float(d.margin) + 0.5 * float(d.widthMouth)):
						return _fail("place")
			pts.append(q)
		_level(_ease(_resample(pts)))

	## A river turns no tighter than it is wide: any section turning more than `bendMost` degrees is drawn toward the middle of its neighbours, pass by pass, keeping off the places. Worked before the levels and the banks,
	## so every rule is read on the eased course.
	func _ease(pts: Array) -> Array:
		var d: Dictionary = J._d
		var least: float = SimDetMath.cos(float(d.bendMost) * SimMathx.PI / 180.0)
		for pass_ in range(24):
			var moved: bool = false
			for i in range(1, pts.size() - 1):
				var a: Array = pts[i - 1]
				var p: Array = pts[i]
				var b: Array = pts[i + 1]
				var u: Array = _unit(p[0] - a[0], p[1] - a[1], p[2] - a[2])
				var v: Array = _unit(b[0] - p[0], b[1] - p[1], b[2] - p[2])
				if u[0] * v[0] + u[1] * v[1] + u[2] * v[2] >= least:
					continue
				var q: Array = _unit(2.0 * p[0] + a[0] + b[0], 2.0 * p[1] + a[1] + b[1], 2.0 * p[2] + a[2] + b[2])
				if J._nearPlace(q[0], q[1], q[2], float(d.margin) + 0.5 * float(d.widthMouth)):
					continue
				pts[i] = q
				moved = true
			if not moved:
				break
		return pts

	## The width, depth and one level along the fitted course, the level never rising; ends it in the sea.
	func _level(pts: Array) -> void:
		var d: Dictionary = J._d
		var P := J._P
		var n: int = pts.size()
		var nrm: Array = _normals(pts)
		var wet: float = WorldWater.SHORE_WET
		# out to the sea: the grid's coast is only right to a cell, so where the course ends dry the real water is looked for round the end, ring by ring
		if not (_height(pts[n - 1]) < wet and _seaNear(pts[n - 1])):
			var end0: Array = pts[n - 1]
			var back_: Array = pts[maxi(0, n - 4)]
			var found: Array = []
			var basis: Array = WorldGlobe.basis(end0)
			for ring_ in range(1, 9):
				var best: float = 1.0e18
				for bi in range(16):
					var a: float = SimMathx.TAU * float(bi) / 16.0
					var ca: float = SimDetMath.cos(a)
					var sa: float = SimDetMath.sin(a)
					var q: Array = _off(end0, [basis[0] * ca + basis[3] * sa, basis[1] * ca + basis[4] * sa, basis[2] * ca + basis[5] * sa], 280.0 * float(ring_))
					var away: float = _chord(back_, q)   # the water further from where the course came, of two as near
					if _height(q) < wet and _seaNear(q) and -away < best:
						best = -away
						found = q
				if not found.is_empty():
					break
			if found.is_empty():
				return _fail("no sea")
			var l: float = _chord(end0, found)
			var steps: int = int(ceil(l / SPACING))
			for st in range(1, steps + 1):
				var t: float = float(st) / float(steps)
				pts.append(_unit(end0[0] + (found[0] - end0[0]) * t, end0[1] + (found[1] - end0[1]) * t, end0[2] + (found[2] - end0[2]) * t))
		n = pts.size()
		nrm = _normals(pts)
		var total: float = SPACING * float(n - 1)
		var size: float = clampf(sqrt(total / (250.0 * BH)), 0.6, 1.0)
		var fb: float = float(d.freeboard)
		var levee: float = float(d.levee) * BH
		var cutMax: float = float(d.cut) * BH
		var lakeLen: float = 0.0 if cold else float(d.lakeLen) * BH
		var W := PackedFloat32Array()
		var D := PackedFloat32Array()
		var L := PackedFloat32Array()
		var B := PackedFloat32Array()
		var ground: Array = []   # [lowest bank, highest of the three] a section
		var level: float = 1.0e18
		var end_: int = -1
		var worstCut: float = 0.0
		var worstBank: float = 0.0
		for i in range(n):
			var f: float = SPACING * float(i) / total
			var g: float = SimDetMath.pow(f, 0.8) if f > 0.0 else 0.0
			var w: float = SimMathx.jlerp(float(d.widthHead), float(d.widthMouth) * size, g)
			var dp: float = SimMathx.jlerp(float(d.depthHead), float(d.depthMouth) * size, g)
			if SPACING * float(i) < lakeLen:
				var u: float = SPACING * float(i) / lakeLen
				var bulge: float = 1.0 - u * u
				w = SimMathx.jlerp(w, float(d.lakeWidth), bulge)
				dp = SimMathx.jlerp(dp, float(d.lakeDepth), bulge)
			var p: Array = pts[i]
			var c: float = _height(p)
			if c < wet and _seaNear(p):
				end_ = i
			var half: float = 0.5 * w + 32.0
			var a: float = _height(_off(p, nrm[i], half))
			var b: float = _height(_off(p, nrm[i], -half))
			var lo: float = minf(c, minf(a, b))
			var hi: float = maxf(c, maxf(a, b))
			if end_ >= 0:
				level = 0.0
			else:
				level = minf(level, lo - fb + (levee if i > 0 else 0.0))
				level = maxf(level, 0.0)
				var cut: float = c - level - fb
				var bank: float = level + fb - minf(a, b)
				worstCut = maxf(worstCut, cut)
				worstBank = maxf(worstBank, bank)
				if cut > cutMax:
					return _fail("cut")
				if bank > levee + 0.5 * BH:
					return _fail("bank")
			W.append(w)
			D.append(dp)
			L.append(level)
			ground.append([c, lo, hi])
			if end_ >= 0:
				break
		if end_ < 4:
			return _fail("short")
		# a great fall is eased where the cut allows: the water upstream is let down into the ground, from the sea back up
		var step_: float = float(d.fall) * BH
		for i in range(L.size() - 2, -1, -1):
			var want: float = float(L[i + 1]) + step_
			if L[i] > want:
				L[i] = maxf(want, minf(float(L[i]), float(ground[i][0]) - fb - cutMax))
		# no fall over `dropMost` in one section or in two together (the EP, 27 December, until a fall has been seen drawn): the water upstream is cut down,
		# as deep as `gorge` allows, so a long drop comes down in steps with flatter water between; a course that would need more is refused
		var most: float = float(d.get("dropMost", 0.0)) * BH
		if most > 0.0:
			var deepMax: float = maxf(cutMax, float(d.get("gorge", 0.0)) * BH)
			for i in range(L.size() - 2, -1, -1):
				var top: float = float(L[mini(i + 2, L.size() - 1)]) + most
				if L[i] > top:
					if float(ground[i][0]) - fb - top > deepMax:
						return _fail("fall")
					L[i] = top
		worstCut = 0.0
		for i in range(L.size()):
			var lv: float = L[i]
			if lv > 0.0:
				worstCut = maxf(worstCut, float(ground[i][0]) - lv - fb)
			B.append(clampf(1.6 * maxf(maxf(float(ground[i][2]) - lv - fb, lv + fb - float(ground[i][1])), 0.0) + 96.0, 96.0, float(d.bankMax)))
		# neighbouring banks are near each other's width, only ever widened: a step between two sections leaves a notch in the ground beside a bend
		for i in range(1, B.size()):
			B[i] = maxf(float(B[i]), float(B[i - 1]) - BANK_STEP)
		for i in range(B.size() - 2, -1, -1):
			B[i] = maxf(float(B[i]), float(B[i + 1]) - BANK_STEP)
		# the lake is flat: its whole length at its lowest
		var lk: int = 0
		while lk < L.size() and SPACING * float(lk) < 0.6 * lakeLen:
			lk += 1
		for i in range(lk):
			L[i] = L[maxi(0, lk - 1)]
		if L[0] < J._bar * BH:
			return _fail("under the bar")
		if not cold and not _basin(pts[0], float(L[0]), 0.5 * W[0]):
			return _fail("no basin")
		# refused ground along the way (a volcano's)
		var WF = WorldField.of(P)
		for i in range(0, L.size(), 4):
			var p2: Array = pts[i]
			WorldField.sample(WF, p2[0], p2[1], p2[2], 1)
			var fine: int = WF.ofine
			if fine >= 0 and fine < WorldRivers._majRefuse.size() and WorldRivers._majRefuse[fine] == 1 and L[i] > 0.0:
				return _fail("refused ground")
		# the mouth runs out into the sea's own depth: on past the coast, wider and shallower to nothing, so the channel has no end of its own to show through the water
		var land: int = L.size()
		_runOut(pts, W, D, L, B, wet)
		var F := _fan(pts, W, D, L, wet)
		var mouthMost: float = float(d.get("dropMost", 0.0)) * BH   # the fan lowers the last sections: a course it leaves with a fall is refused
		if mouthMost > 0.0:
			for i in range(L.size() - 1):
				if float(L[i]) - float(L[mini(i + 2, L.size() - 1)]) > mouthMost + 0.01:
					return _fail("fall")
		var xyz := PackedFloat64Array()
		for i in range(L.size()):
			xyz.append(pts[i][0])
			xyz.append(pts[i][1])
			xyz.append(pts[i][2])
		# a glacier lies down the valley from a cold source (WorldGlacier): the water starts at its snout, still at the bar or over, and the river left is long enough
		var ice := PackedFloat64Array()
		if cold and bool(d.ice.on):
			var s: int = 0
			while s + 1 < L.size() and SPACING * float(s + 1) <= float(d.ice.down) * BH and L[s + 1] >= J._bar * BH and SPACING * float(land - 2 - s) >= float(d.minLen) * BH:
				s += 1
			ice = xyz.slice(0, 3 * (s + 1))
			xyz = xyz.slice(3 * s)
			L = L.slice(s)
			W = W.slice(s)
			D = D.slice(s)
			B = B.slice(s)
			F = F.slice(s)
		result = {"cold": cold, "xyz": xyz, "level": L, "w": W, "d": D, "bank": B, "f": F, "ice": ice, "head": cells[0], "mouth": cells[cells.size() - 2], "cut": worstCut, "levee": worstBank}

	## The mouth opens like a fan: from a few sections short of the sea to the end of the course the channel grows wider and shallower and its sides ease until there is no flat bed and no side left to see
	## (each section's fan, 0 the river's own shape, 1 an even bowl across the whole width). Changes W and D in place; returns the fans.
	func _fan(pts: Array, W: PackedFloat32Array, D: PackedFloat32Array, L: PackedFloat32Array, wet: float) -> PackedFloat32Array:
		var d: Dictionary = J._d
		var n: int = D.size()
		var F := PackedFloat32Array()
		F.resize(n)
		F.fill(0.0)
		var sea: int = n   # the first of the sections at the end that lie in the sea
		while sea > 0 and _height(pts[sea - 1]) < wet:
			sea -= 1
		if sea >= n:
			return F
		for i in range(maxi(1, sea - 3), n):   # short of the sea the surface comes down to the ground, so none stands over the sea's floor
			L[i] = minf(float(L[i]), minf(float(L[i - 1]), maxf(0.0, _height(pts[i]) - BH)))
		var from: int = maxi(1, sea - int(d.fanLead))
		var d0: float = D[from]
		for i in range(from, n):
			var g: float = float(i - from) / float(maxi(1, n - 1 - from))
			F[i] = minf(1.0, g * float(d.fanFull))
			var at: Array = pts[i]
			var to: Array = pts[mini(n - 1, i + 1)]
			var back: Array = pts[maxi(0, i - 1)]
			var side: Array = WorldPlanet._unit(WorldPlanet._cross(at, WorldGlacier._tangent(at, [to[0] - back[0], to[1] - back[1], to[2] - back[2]])))
			for share in [1.0, 0.5]:   # wider only over open sea (widening onto a shore would shave it to just under the sea's level: neither land nor water), and no wider where a place is close
				var wide: float = float(W[i]) * (1.0 + float(d.mouthSpread) * g * share)
				if _openSea(at, side, wide) and not J._nearPlace(at[0], at[1], at[2], float(d.margin) + 0.5 * wide):
					W[i] = wide
					break
			# never under fanDepth deep, so no point of it stands dry
			D[i] = minf(float(D[i]), maxf(d0 * (1.0 - g) * (1.0 - g), float(d.fanDepth) * BH))
		return F

	## Sections past the last one, out into the sea (a body height deep up to the last): aimed at the lowest ground near the end, each step the lowest of five headings, over a flat shore too (up to half a body height above the sea), as far as mouthLen or until the sea lies deeper than the river's bed or higher land is ahead. The depth goes to nothing over what is added. Appends to all five.
	func _runOut(pts: Array, W: PackedFloat32Array, D: PackedFloat32Array, L: PackedFloat32Array, B: PackedFloat32Array, wet: float) -> void:
		var d: Dictionary = J._d
		var e: int = L.size() - 1
		pts.resize(e + 1)
		var at: Array = pts[e]
		var from: Array = pts[maxi(0, e - 3)]
		var v: Array = WorldGlacier._tangent(at, [at[0] - from[0], at[1] - from[1], at[2] - from[2]])
		var count: int = int(float(d.mouthLen) * BH / SPACING)
		var dEnd: float = D[e]
		var wEnd: float = W[e]
		# aim at the sea: of the ways that turn no more than 120 degrees, the one whose ground a few sections on is lowest (a river can reach a coast running along it)
		var aim: Array = v
		var least: float = 1.0e18
		for a in [0, 1, -1, 2, -2, 3, -3, 4, -4]:
			var h0: Array = WorldGlacier._turn(at, v, clampi(a, -2, 2))
			if absi(a) > 2:
				h0 = WorldGlacier._turn(at, h0, a - 2 * signi(a))
			var q0: Array = _off(at, h0, 3.0 * SPACING)
			var c0: float = _height(q0) + 16.0 * float(absi(a))
			if c0 < least and not J._nearPlace(q0[0], q0[1], q0[2], (0.0 if _height(q0) < wet else float(d.margin)) + 0.5 * wEnd):
				least = c0
				aim = h0
		v = aim
		var out: Array = v                # the way it sets out: no step points over 60 degrees from it, so a runout never curls back beside itself
		var under := PackedByteArray()   # 1: that added section lies in the sea
		for k in range(1, count + 1):
			var best: Array = []
			var bestV: Array = []
			var low: float = 0.5 * BH
			for turn in [0, 1, -1, 2, -2]:
				var h: Array = WorldGlacier._turn(at, v, turn)
				if h[0] * out[0] + h[1] * out[1] + h[2] * out[2] < 0.45:
					continue
				var q: Array = _off(at, h, SPACING)
				var c: float = _height(q)
				if c < low and not J._nearPlace(q[0], q[1], q[2], (BH if c < wet else float(d.margin)) + 0.5 * wEnd):   # under the sea it need only miss the place itself
					low = c
					best = q
					bestV = h
			if best.is_empty():   # higher land or a place ahead on every side
				break
			at = best
			v = WorldGlacier._tangent(at, bestV)
			var f: float = float(k) / float(count)
			under.append(1 if low < wet and _seaNear(at) else 0)
			pts.append(at)
			W.append(wEnd)
			D.append(dEnd * (1.0 - f))
			L.append(0.0)
			B.append(maxf(96.0, B[B.size() - 1] - BANK_STEP))
			if under[under.size() - 1] == 1 and low < -dEnd * (1.0 - f):   # deeper than the bed already: nothing further would show
				break
		var added: int = under.size()
		while added > 0 and under[added - 1] == 0:   # a runout ends in the water or isn't made
			added -= 1
		pts.resize(e + 1 + added)
		W.resize(e + 1 + added)
		D.resize(e + 1 + added)
		L.resize(e + 1 + added)
		B.resize(e + 1 + added)
		if added == 0:   # no way out (a place at the mouth): it shallows over its own last sections instead
			var floor_: float = clampf(-_height(pts[e]), 0.5 * BH, dEnd)
			for j in range(0, mini(8, e)):
				D[e - j] = minf(D[e - j], SimMathx.jlerp(floor_, dEnd, float(j) / 8.0))
		for j in range(1, added + 1):
			var deep: float = dEnd * (1.0 - float(j) / float(added))
			D[e + j] = deep if j == added else maxf(deep, BH)   # only the very end has no depth: a shallow one short of it can leave a dry spot on a flat sea floor

	func _gridAt(p: Array) -> int:
		var r: int = clampi(int(floor((p[1] + 1.0) * 0.5 * float(J._h))), 0, J._h - 1)
		var th: float = WorldPlanet.atan2f(p[2], p[0])
		if th < 0.0:
			th += SimMathx.TAU
		return r * J._w + clampi(int(floor(th / SimMathx.TAU * float(J._w))), 0, J._w - 1)

	## A sea over the size in the cells round the point (the grid's coast is only right to a cell).
	func _seaNear(p: Array) -> bool:
		var nb := PackedInt32Array()
		J._nb(_gridAt(p), nb)
		for c in nb:
			if J._sea[c] == 1:
				return true
		return false

	## Higher ground round part of the lake, on the real ground: of sixteen ways out to `basinReach` past the water's edge, at least `basinWays` rise by basinRise over the water.
	func _basin(p: Array, level: float, half: float) -> bool:
		var d: Dictionary = J._d
		var b: Array = WorldGlobe.basis(p)
		var need: float = level + float(d.basinRise) * BH
		var up: int = 0
		for bi in range(0, 16):
			var a: float = SimMathx.TAU * float(bi) / 16.0
			var ca: float = SimDetMath.cos(a)
			var sa: float = SimDetMath.sin(a)
			var dir: Array = [b[0] * ca + b[3] * sa, b[1] * ca + b[4] * sa, b[2] * ca + b[5] * sa]
			for s in range(1, 9):
				if _height(_off(p, dir, half + float(d.basinReach) * BH * float(s) / 8.0)) >= need:
					up += 1
					break
		return up >= int(d.basinWays)
