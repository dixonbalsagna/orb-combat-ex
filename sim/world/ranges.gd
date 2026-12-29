class_name WorldRanges
## Mountain ranges as chains of peaks (Research's option 2, Orb's pick; research/planet-gen/README.md, "Orb's pick on today's planets"), in place of the ridged ranges land.gd raises where its plates close. Off as it
## ships (data/biomes/ranges.json `enabled`), and then nothing here runs and no planet's key changes. Which plates count, how fast an edge closes, the wobble and the rifts stay land.gd's; so do the continents, the
## climate and the water dial. `giants`, 0 as it ships: how many of a planet's strongest peaks stand well above the rest.
## A line for line port of belts() in research/planet-gen/gen/game.mjs, the same expressions in the same order, + - * / sqrt floor only; ranges_check.gd compares the two bit for bit.
## What a planet's plates are to each other, its giants and the short list of plates near the last read are kept on its WorldLand.Plates, none of it here.

const PATH := "res://data/biomes/ranges.json"
const SCHEMA := "biomes.ranges/1"
const REACH := 1.28   # how far from its edge a range is read, in shares of its width: a peak off the line reaches FLANK + half of `stray`
const FLANK := 1.0771   # where flank() reaches 0
const EASE := 0.5   # how gently ranges that cross come to share the ground
const PAIR := 13   # a pair's numbers in Plates.pairs: the centres' difference (3); the range's half-width there; the direction along the edge, not of length 1 (3); its length; 1 if the first plate has the foothills; how far from the edge the pair is read; the middle of the edge (3)
const BIG := 3   # a giant's numbers in Plates.giants: its pair; where it stands along the edge; how far off it
const WAVE := 2.9   # segments between the turns of the noise that spaces the peaks unevenly
const SWELL := 5.5   # segments between the turns of a range's high and low parts
const BREAK := 3.3   # and of its breaks
const SPUR := 1.3   # and of its spurs' lengths
const SOFT := 0.14   # how much of the break noise a range takes to sink to nothing and to rise again
const BALL := 0.02   # how far from the place it was made (on a planet of radius 1; about 490 units) the short list of plates holds

static var _loaded: bool = false
static var _errors: Array = []
static var _hash: String = ""
static var _n: Numbers = null    # the file's numbers
static var _asked: int = 0       # the file's giants
static var on: Numbers = null    # in force; null: land.gd's own ranges
static var plain: bool = false   # tools only (ground_read_check.gd): the waves drawn afresh and no pair left early
static var cut: float = 0.0      # tools only: that check's control, a pair left from here on, which is too near
const STREAMS := 5   # the streams tabled: the peaks' (stream) and the four waves' (stream + 1 to + 4)


class Numbers extends RefCounted:
	var half: float = 1.0
	var short: float = 1.0
	var full: float = 1.0
	var join: float = 1.0
	var smooth: float = 1.0
	var rangeH: float = 1.0
	var apron: float = 0.0
	var crestLo: float = 1.0
	var knee: float = 0.0
	var upCap: float = 1.0
	var cross: float = 0.0
	var uneven: float = 0.0   # World's own from here: peaks spaced unevenly (share of a segment)
	var swellLo: float = 1.0   # a range's height along it runs between these
	var swellHi: float = 1.0
	var breaks: float = 0.0   # the share of the break noise under which a range is gone
	var spur: float = 0.0   # how much shorter the shortest spurs are
	var topFrom: float = 0.0   # over this a summit is pressed toward topCap, so that a knot is no giant (0: never)
	var topCap: float = 0.0
	var seg: float = 1.0
	var sway: float = 0.0
	var saddle: float = 0.0
	var low: float = 1.0
	var stray: float = 0.0
	var stream: int = 0
	var peakScale: float = 1.0
	var peakOct: int = 1
	var peakLo: float = 0.0
	var peakW: float = 1.0
	var roughScale: float = 1.0
	var roughOct: int = 1
	var sRough: int = 0
	var giants: int = 0
	var giantH: float = 0.0
	var giantW: float = 1.0
	var giantY: float = 1.0


const KEYS := ["half", "short", "full", "join", "smooth", "rangeH", "apron", "crestLo", "knee", "upCap", "seg", "sway", "saddle", "low", "stray", "stream", "peakScale", "peakOct", "peakLo", "peakW", "roughScale", "roughOct", "sRough",
	"giants", "giantH", "giantW", "giantY", "cross", "uneven", "swellLo", "swellHi", "breaks", "spur", "topFrom", "topCap"]


static func dataErrors() -> Array:
	if not _loaded:
		_load()
	return _errors


## What land.gd's data hash gains: nothing while the switch is off.
static func tag() -> String:
	if not _loaded:
		_load()
	if on == null:
		return ""
	return "/ranges" + _hash + ("" if on.giants == _asked else "/%d" % on.giants)


## For tools and checks: the switch for this process (the file is not touched), and how many giants (-1: the file's number). The made planets are forgotten, so the next one is made under it.
## Are the ranges in force (ranges.json enabled, or setOn)?
static func isOn() -> bool:
	if not _loaded:
		_load()
	return on != null


static func setOn(yes: bool, giants: int = -1) -> void:
	if not _loaded:
		_load()
	on = _n if yes else null
	if _n != null:
		_n.giants = _asked if giants < 0 else giants
	WorldPlanet.forget()


static func _load() -> void:
	_loaded = true
	_errors = []
	_n = null
	on = null
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		_errors.append("ranges.json: cannot open " + PATH)
		return
	var text: String = f.get_as_text()
	var j = JSON.parse_string(text)
	if not (j is Dictionary) or j.get("schema", "") != SCHEMA:
		_errors.append("ranges.json: not a %s object" % SCHEMA)
		return
	if not (j.get("enabled") is bool):
		_errors.append("ranges.json: enabled is true or false")
	var q := Numbers.new()
	for k in KEYS:
		if not (j.get(k) is float or j.get(k) is int):
			_errors.append("ranges.json: %s is missing" % k)
			continue
		q.set(k, int(j[k]) if q.get(k) is int else float(j[k]))
	if q.half <= 0.0 or q.short <= 0.0 or q.short > 1.0 or q.full <= 0.0 or q.join <= 0.0 or q.smooth <= 0.0 or q.rangeH <= 0.0 or q.seg <= 0.0 or q.peakScale <= 0.0 or q.peakOct < 1 or q.peakW <= 0.0 or q.roughScale <= 0.0 or q.roughOct < 1:
		_errors.append("ranges.json: the lengths, heights and shares are above 0, short at most 1, the octaves at least 1")
	if q.upCap <= q.knee:
		_errors.append("ranges.json: upCap is over knee")
	if q.stray < 0.0 or FLANK + 0.5 * q.stray > REACH:
		_errors.append("ranges.json: stray is in [0, 0.4]: a peak farther off would be cut at its range's outer edge")
	if q.cross < 0.0 or q.cross > 1.0:
		_errors.append("ranges.json: cross is a share, 0 to 1")
	if q.uneven < 0.0 or q.uneven > 0.7 or q.spur < 0.0 or q.spur > 0.7 or q.breaks < 0.0 or q.breaks > 0.5 or q.swellLo <= 0.0 or q.swellLo > q.swellHi:
		_errors.append("ranges.json: uneven and spur are in [0, 0.7], breaks in [0, 0.5], swellLo above 0 and at most swellHi")
	if q.topFrom < 0.0 or (q.topFrom > 0.0 and q.topCap <= q.topFrom):
		_errors.append("ranges.json: topFrom is not under 0, and topCap over it")
	if q.giants < 0 or q.giantW <= 0.0 or q.giantH < 0.0:
		_errors.append("ranges.json: giants and giantH are not under 0, giantW above it")
	if not _errors.is_empty():
		return
	_hash = str(text.hash())
	_n = q
	_asked = q.giants
	on = q if j.enabled else null


## 1 at 0, 0 from 1 on, eased at both ends.
static func _fall(t: float) -> float:
	var a: float = -t if t < 0.0 else t
	return 0.0 if a >= 1.0 else WorldPlanet._ss(1.0 - a)


static func _frac(v: float) -> float:
	return v - floor(v)


## A smooth run of seeded values along a range: 0 to 1, a new draw at each whole t.
static func _wave(seed: int, stream: int, id: int, t: float) -> float:
	var f: float = floor(t)
	var i: int = int(f)
	var a: float = WorldPlateB.draw(seed, stream, id * 256 + (i & 255))
	var b: float = WorldPlateB.draw(seed, stream, id * 256 + ((i + 1) & 255))
	return a + (b - a) * WorldPlanet._ss(t - f)


## A mountain's side: pointed at the top, easing out into its foot; 1 at t = 0 and 0 from |t| = FLANK.
static func _flank(t: float) -> float:
	var r: float = sqrt(t * t + 0.0064) - 0.08
	return 0.0 if r >= 1.0 else (1.0 - r) * (1.0 - r) * (1.0 + 0.5 * r)


## What each two plates are to each other, worked out once for a planet.
static func _pairs(q: Numbers, seed: int, pl: WorldLand.Plates) -> PackedFloat64Array:
	var n: int = pl.n
	var wa: float = WorldLand.K_WOB_AMP
	var narrow: float = 2.5 * WorldLand.K_F_WIDTH + wa   # as far as a rift is read
	var out := PackedFloat64Array()
	out.resize(n * n * PAIR)
	for i in range(n):
		for k in range(i + 1, n):
			var nx: float = pl.cx[i] - pl.cx[k]
			var ny: float = pl.cy[i] - pl.cy[k]
			var nz: float = pl.cz[i] - pl.cz[k]
			var mx: float = pl.cx[i] + pl.cx[k]
			var my: float = pl.cy[i] + pl.cy[k]
			var mz: float = pl.cz[i] + pl.cz[k]
			var ln: float = sqrt(nx * nx + ny * ny + nz * nz)
			var mm: float = sqrt(mx * mx + my * my + mz * mz)
			var o: int = (i * n + k) * PAIR
			out[o] = nx
			out[o + 1] = ny
			out[o + 2] = nz
			out[o + 3] = ln * q.half
			out[o + 4] = ny * mz - nz * my
			out[o + 5] = nz * mx - nx * mz
			out[o + 6] = nx * my - ny * mx
			out[o + 7] = mm * ln
			out[o + 8] = 1.0 if WorldPlateB.draw(seed, q.stream + 1, i * n + k) < 0.5 else 0.0
			# How far from its edge a pair is read. A pair whose plates part, however the drift turns inside a range's width, raises none: it is read only as far as a rift goes. (Twice the closing rate at a share s of
			# the way from the edge is (c + s * the drift along the ground) / sqrt(1 - s * s), c its value on the edge; so it is never over (c + s * v) / sqrt(1 - s * s).)
			var wide: float = maxf(narrow, REACH * out[o + 3] + wa)
			var dx: float = pl.vx[i] - pl.vx[k]
			var dy: float = pl.vy[i] - pl.vy[k]
			var dz: float = pl.vz[i] - pl.vz[k]
			var s: float = wide / ln
			var parts: bool = s < 1.0 and -(dx * nx + dy * ny + dz * nz) / ln + s * sqrt(dx * dx + dy * dy + dz * dz) < 1.99 * WorldLand.K_R_MINCONV * sqrt(maxf(0.0, 1.0 - s * s))
			out[o + 9] = narrow if parts else wide
			out[o + 10] = mx / mm
			out[o + 11] = my / mm
			out[o + 12] = mz / mm
	return out


## The draws belt() takes along each pair's edge, made once with the planet's pairs: the same draw() calls, kept. A place along an edge is at most 1 / seg segments from its middle either way (the edge's direction
## is at right angles to the line between the plates), so a row holds every whole number belt() can ask for.
static func _waveHalf(q: Numbers) -> int:
	return int(ceil(1.0 / q.seg)) + 3


static func _waveTable(q: Numbers, seed: int, n: int) -> PackedFloat64Array:
	var half: int = _waveHalf(q)
	var row: int = 2 * half + 2
	var out := PackedFloat64Array()
	out.resize(n * n * STREAMS * row)
	for i in range(n):
		for k in range(i + 1, n):
			var id: int = i * n + k
			for w in range(STREAMS):
				for j in range(-half, half + 2):
					out[(id * STREAMS + w) * row + j + half] = WorldPlateB.draw(seed, q.stream + w, id * (64 if w == 0 else 256) + (j & (63 if w == 0 else 255)))
	return out


## _wave() from a row of the table: `zero` is the row's place for 0.
static func _at(W: PackedFloat64Array, zero: int, t: float) -> float:
	var f: float = floor(t)
	var j: int = zero + int(f)
	var a: float = W[j]
	return a + (W[j + 1] - a) * WorldPlanet._ss(t - f)


## The planet's giants: its `giants` strongest peaks, one to a pair of plates at most, on the stored continents' land and nearer the equator than giantY. Worked out once, from the ranges without them.
static func _giants(q: Numbers, P: WorldPlanet.Planet, pl: WorldLand.Plates) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	if q.giants <= 0:
		return out
	var n: int = pl.n
	var T: PackedFloat64Array = pl.pairs
	var c: Dictionary = P.c
	var mc: float = WorldLand.K_R_MINCONV
	var wg: float = 0.5 * maxf(WorldLand.K_R_WIDTH, WorldLand.K_F_WIDTH)
	var most: int = int(floor(1.0 / q.seg))
	var found: Array = []   # [how strong, pair, along, off]
	for i in range(n):
		for k in range(i + 1, n):
			var id: int = i * n + k
			var o: int = id * PAIR
			var ln: float = T[o + 3] / q.half
			var c0: float = SimMathx.jclamp(-((pl.vx[i] - pl.vx[k]) * T[o] + (pl.vy[i] - pl.vy[k]) * T[o + 1] + (pl.vz[i] - pl.vz[k]) * T[o + 2]) / ln * 0.5, -1.0, 1.0)   # the closing rate, the same all along the edge
			if c0 <= mc:
				continue
			var best: Array = [0.0, id, 0.0, 0.0]
			for j in range(-most - 1, most + 1):
				var r: float = WorldPlateB.draw(P.seed, q.stream, id * 64 + (j & 63))
				var w: float = (r - 0.5) * q.sway
				var a: float = (float(j) + 1.0 / (1.0 + w + sqrt(1.0 + w * w))) * q.seg   # where in its stretch the peak stands
				if a <= -1.0 or a >= 1.0:
					continue
				var e: float = sqrt(1.0 - a * a)
				var x: float = T[o + 10] * e + T[o + 4] / T[o + 7] * a
				var y: float = T[o + 11] * e + T[o + 5] / T[o + 7] * a
				var z: float = T[o + 12] * e + T[o + 6] / T[o + 7] * a
				if absf(y) >= q.giantY:
					continue
				var b1: float = -2.0
				for m in range(n):
					b1 = maxf(b1, x * pl.cx[m] + y * pl.cy[m] + z * pl.cz[m])
				var lead: float = b1 - maxf(x * pl.cx[i] + y * pl.cy[i] + z * pl.cz[i], x * pl.cx[k] + y * pl.cy[k] + z * pl.cz[k])
				if lead >= 2.5 * wg:
					continue
				var h0: float = ((WorldPlanet._fbm(P.nm, P.R, x, y, z, c.contScale, int(c.contOct), P.seed) - 0.5) * 2.0 + c.seaShift) * c.hMul
				if h0 <= 0.0:
					continue
				var lift: float = belt(P, x, y, z)
				var top: float = WorldPlanet._ss((c0 - mc) / q.full) * WorldLand._bump(lead, wg) * (h0 + lift * (WorldLand.K_R_SEA + (1.0 - WorldLand.K_R_SEA) * WorldPlanet._ss((h0 + 600.0) / 900.0)))
				if top > best[0]:
					best = [top, id, a, (_frac(r * 4096.0) - 0.5) * q.stray]
			if best[0] > 0.0:
				found.append(best)
	for g in range(mini(q.giants, found.size())):
		var at: int = -1
		for m in range(found.size()):
			if found[m][0] > 0.0 and (at < 0 or found[m][0] > found[at][0]):
				at = m
		out.append_array(PackedFloat64Array([float(found[at][1]), found[at][2], found[at][3]]))
		found[at][0] = 0.0
	return out


## The plates that can matter within BALL of a place: both of every pair that could pass belt()'s tests there. Every dot product moves by at most the distance the point moves, so a difference of two by at most twice that.
## In index order, so the sums run as they would over all the plates. None: no edge reaches in here.
static func _gather(pl: WorldLand.Plates, px: float, py: float, pz: float, reach: float) -> void:
	var n: int = pl.n
	var cx: PackedFloat64Array = pl.cx
	var cy: PackedFloat64Array = pl.cy
	var cz: PackedFloat64Array = pl.cz
	var T: PackedFloat64Array = pl.pairs
	var dk: PackedFloat64Array = pl.dots
	var b1: float = -2.0
	for i in range(n):
		var d0: float = px * cx[i] + py * cy[i] + pz * cz[i]
		dk[i] = d0
		if d0 > b1:
			b1 = d0
	var s: float = 2.0 * BALL + 1.0e-9
	var use := PackedByteArray()
	use.resize(n)
	for near in range(n):
		var dn: float = dk[near]
		if b1 - dn >= reach + s:
			continue
		for far in range(n):
			var away: float = dn - dk[far]
			if far != near and away >= -s and away <= T[((near * n + far) if near < far else (far * n + near)) * PAIR + 9] + s:
				use[near] = 1
				use[far] = 1
	pl.list.clear()
	if use.has(1):   # belt() measures from the nearest plate, so any plate that can be the nearest in here is on the list whether or not a pair of its own is
		for i in range(n):
			if use[i] == 1 or b1 - dk[i] <= s:
				pl.list.append(i)
	pl.lx = px
	pl.ly = py
	pl.lz = pz
	pl.lr2 = BALL * BALL


## In place of WorldLand._terms while the switch is on: how far the ranges raise the ground here, units. Leaves the ranges' strength and the rifts' in WorldLand._rA and _rB.
static func belt(P: WorldPlanet.Planet, px: float, py: float, pz: float) -> float:
	var q: Numbers = on
	var pl: WorldLand.Plates = P.plates if P.plates != null else WorldLand.platesOf(P)
	var n: int = pl.n
	if pl.pairs.is_empty():
		pl.dots.resize(n)
		pl.waves = _waveTable(q, P.seed, n)   # before pairs: a reader that finds the pairs made finds this made too
		pl.pairs = _pairs(q, P.seed, pl)
		pl.giants = _giants(q, P, pl)   # (reads the ranges, with no giants yet)
	var wf: float = WorldLand.K_F_WIDTH
	var wg: float = 0.5 * (WorldLand.K_R_WIDTH if WorldLand.K_R_WIDTH > wf else wf)
	var reach: float = 2.5 * wg
	var lx: float = px - pl.lx
	var ly: float = py - pl.ly
	var lz: float = pz - pl.lz
	if lx * lx + ly * ly + lz * lz >= pl.lr2:
		_gather(pl, px, py, pz, reach)
	WorldLand._rA = 0.0
	WorldLand._rB = 0.0
	var list: PackedInt32Array = pl.list
	var many: int = list.size()
	if many == 0:
		return 0.0
	var T: PackedFloat64Array = pl.pairs
	var dk: PackedFloat64Array = pl.dots
	var b1: float = -2.0
	var cx: PackedFloat64Array = pl.cx
	var cy: PackedFloat64Array = pl.cy
	var cz: PackedFloat64Array = pl.cz
	for a in range(many):
		var p: int = list[a]
		var d0: float = px * cx[p] + py * cy[p] + pz * cz[p]
		dk[p] = d0
		if d0 > b1:
			b1 = d0
	var wa: float = WorldLand.K_WOB_AMP
	var mc: float = WorldLand.K_R_MINCONV
	var vx: PackedFloat64Array = pl.vx
	var vy: PackedFloat64Array = pl.vy
	var vz: PackedFloat64Array = pl.vz
	var high: PackedFloat64Array = pl.giants
	var wob: float = 1.0e9
	var apr: float = 0.0
	var crest: float = 0.0
	var big: float = 0.0
	var gsum: float = 0.0
	var rift: float = 0.0
	var W: PackedFloat64Array = pl.waves
	var half: int = _waveHalf(q)
	var row: int = 2 * half + 2
	var past: float = FLANK + 0.5 * q.stray + 1.0e-9   # from this far off the line, in shares of the width, a peak adds exactly 0 wherever its draws put it (_fall and _flank are 0 there)
	if cut > 0.0:
		past = cut
	for near in list:
		var dn: float = dk[near]
		var lead: float = b1 - dn
		if lead >= reach:
			continue
		var gate: float = WorldLand._bump(lead, wg)
		for far in list:
			var df: float = dk[far]
			if far == near or df > dn or (df == dn and far < near):
				continue
			var i: int = near if near < far else far
			var k: int = far if near < far else near
			var id: int = i * n + k
			var o: int = id * PAIR
			var away: float = dn - df
			if away > T[o + 9]:
				continue
			var nx: float = T[o]
			var ny: float = T[o + 1]
			var nz: float = T[o + 2]
			var dp: float = -(nx * px + ny * py + nz * pz)
			var tx: float = -nx - dp * px
			var ty: float = -ny - dp * py
			var tz: float = -nz - dp * pz
			var tl: float = sqrt(tx * tx + ty * ty + tz * tz)
			if tl < 1.0e-9:
				continue
			var conv: float = SimMathx.jclamp(((vx[i] - vx[k]) * tx + (vy[i] - vy[k]) * ty + (vz[i] - vz[k]) * tz) / tl * 0.5, -1.0, 1.0)
			if conv <= mc and conv >= -mc:
				continue
			if wob > 1.0e8:
				wob = (WorldPlanet._fbm(P.nm, P.R, px, py, pz, WorldLand.K_WOB_SCALE, WorldLand.K_WOB_OCT, P.seed + WorldLand.K_WOB_SEED) - 0.5) * 2.0 * wa
			if conv < -mc:
				rift += (-conv - mc) / (1.0 - mc) * WorldLand._bump(away + wob, wf) * gate
				continue
			var xw: float = (dk[i] - dk[k] + wob) / T[o + 3]   # the distance from the edge, in shares of the range's width
			if xw > REACH or xw < -REACH:
				continue
			# one peak to each `seg` radians along the edge, of its own height and a little off the line, with a pass between each two; the full width, with the foothills, is on one side
			var along: float = (px * T[o + 4] + py * T[o + 5] + pz * T[o + 6]) / T[o + 7]
			var s: float = along / q.seg
			# World's own: uneven spacing, high and low parts, breaks, spurs of different lengths, each a smooth run along this range
			var high_: float = 1.0
			var long_: float = 1.0
			var zero: int = id * STREAMS * row + half   # this pair's place for 0 in its first row of the table
			var side: float = xw if (xw > 0.0) == (T[o + 8] > 0.5) else xw / q.short
			# A pair this far off its line raises nothing (a spur only takes it farther). It still counts where ranges cross, as far as 1.1 widths from the edge; past that too, it is left here.
			var gone: bool = not plain and (side >= past or side <= -past)
			if gone and (xw >= 1.1 or xw <= -1.1):
				continue
			if q.swellLo < 1.0 or q.swellHi > 1.0:
				high_ = q.swellLo + (q.swellHi - q.swellLo) * (_wave(P.seed, q.stream + 2, id, along / q.seg / SWELL) if plain else _at(W, zero + 2 * row, along / q.seg / SWELL))
			if q.breaks > 0.0:
				high_ *= WorldPlanet._ss(((_wave(P.seed, q.stream + 3, id, along / q.seg / BREAK) if plain else _at(W, zero + 3 * row, along / q.seg / BREAK)) - q.breaks) / SOFT)
			var xs: float = side
			if not gone:
				if q.spur > 0.0:
					long_ = 1.0 - q.spur * (_wave(P.seed, q.stream + 4, id, along / q.seg / SPUR) if plain else _at(W, zero + 4 * row, along / q.seg / SPUR))
				xs /= long_
				gone = not plain and (xs >= past or xs <= -past)
			var kk: float = WorldPlanet._ss((conv - mc) / q.full) * gate
			if gone:
				gsum += gate * WorldPlanet._ss((conv - mc) / q.join) * _fall(xw / 1.1) * minf(1.0, high_)
				continue
			if q.uneven > 0.0:
				s += q.uneven * (2.0 * (_wave(P.seed, q.stream + 1, id, s / WAVE) if plain else _at(W, zero + row, s / WAVE)) - 1.0)
			var jf: float = floor(s)
			var r: float = WorldPlateB.draw(P.seed, q.stream, id * 64 + (int(jf) & 63)) if plain else W[zero + int(jf)]
			var u0: float = s - jf
			var u: float = u0 + (r - 0.5) * q.sway * u0 * (1.0 - u0)
			var hump: float = _flank(FLANK * (2.0 * u - 1.0))
			var top: float = q.low + (1.0 - q.low) * _frac(r * 64.0)
			var off: float = (_frac(r * 4096.0) - 0.5) * q.stray
			gsum += gate * WorldPlanet._ss((conv - mc) / q.join) * _fall(xw / 1.1) * minf(1.0, high_)   # an edge that only begins to close has no say yet where ranges cross, or the ground would step there
			apr += q.rangeH * kk * q.apron * _fall(xs) * high_
			crest += q.rangeH * kk * (1.0 - q.apron) * (q.saddle + (top - q.saddle) * hump) * _flank(xs - off * hump) * high_
			for g in range(0, high.size(), BIG):   # a giant is a round mountain of its own over the chain, so its neighbours are its shoulders
				if int(high[g]) == id:
					var da: float = (along - high[g + 1]) / q.giantW
					var dx: float = xs - high[g + 2]
					big += q.giantH * kk * _flank(sqrt(da * da + dx * dx))
	WorldLand._rB = rift
	if apr + crest + big <= 0.0:
		return 0.0
	var ge: float = gsum - 1.0   # where ranges cross they are averaged, easing in
	var norm: float = 1.0 / (1.0 if ge <= 0.0 else (1.0 + ge * ge / (2.0 * EASE) if ge < EASE else gsum - EASE * 0.5))
	WorldLand._rA = norm * (apr + crest) / q.rangeH
	var rough: float = WorldPlanet._fbm(P.nm, P.R, px, py, pz, q.roughScale, q.roughOct, P.seed + q.sRough)
	var peaks: float = WorldPlateB._ridged(P.nm, P.R, (px - 4.0 * py + 8.0 * pz) / 9.0, (8.0 * px + 4.0 * py + pz) / 9.0, (-4.0 * px + 7.0 * py + 4.0 * pz) / 9.0, q.peakScale, q.peakOct, P.seed + q.sRough + 7)
	var cut: float = q.crestLo + (1.0 - q.crestLo) * WorldPlanet._ss((peaks - q.peakLo) / q.peakW)
	var tall: float = 0.6 + 0.8 * rough
	var lift: float = norm * (apr * (0.5 + rough) + crest * cut * tall)
	if lift > q.knee:
		var e: float = lift - q.knee
		lift = q.knee + e / (1.0 + e / (q.upCap - q.knee))
	if q.cross > 0.0 and norm < 1.0:   # where ranges cross, this share of what the average took off stands on top, over the limit: the tall summits are the knots
		lift += q.cross * (1.0 - norm) * (apr * (0.5 + rough) + crest * cut * tall)
	if q.topFrom > 0.0 and lift > q.topFrom:
		var over: float = lift - q.topFrom
		lift = q.topFrom + over / (1.0 + over / (q.topCap - q.topFrom))
	if big > 0.0:   # over the height limit, which would press it flat
		lift += norm * big * cut * tall
	return lift
