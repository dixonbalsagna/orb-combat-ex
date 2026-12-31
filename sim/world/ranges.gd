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
const BIG := 4   # a giant's numbers in Plates.giants: its pair; where it stands along the edge; how far off it; its height as a share of giantH (1 without the rule)
const RULE_PATH := "res://data/biomes/giants.json"   # the giants' rule: each planet's giant stands `rise` units over the natural summit at its place
const RULE_SCHEMA := "biomes.giants/1"
const RULE_KEYS := ["count", "rise", "wide", "per"]
const RULE_STEPS := 20   # the ground is read on a square grid this many steps each way
# The crown of a giant on planets larger than medium (a medium planet's is as Orb saw it, to the bit): broken crest lines and one shoulder, sized from the mountain's radius.
const CREST := 0.35          # how far the crest lines move the crown's height, as a share of it
const CREST_WIDE := 0.3      # their spacing, in radii
const CROWN := 1.0           # how far out they reach, in radii
const SHOULDER_AT := 0.42    # the shoulder's middle, in radii from the summit
const SHOULDER_WIDE := 0.45  # its own radius, in radii
const SHOULDER_HIGH := 0.62  # its height, as a share of the mountain's
# The second peak beside a big planet's summit, along the line of flight (east and west at the giant), where the mountain has none of its own.
const SECOND_AT := [0.44, 0.55]     # radii from the summit, by the seed
const SECOND_UNDER := [0.14, 0.26]  # its top lies this share of the rise under the summit, ground and mountain together, by the seed
const SECOND_NARROW := 1.2          # the summit's own flank is this much narrower where a second peak is added
const SECOND_WIDE := 0.38           # its own radius, in radii
const SADDLE := 0.14                # the dip between them aims this share of the rise under the second top
static var secondOff: bool = false   # tests only: no second peak (ranges_check's control)
const RULE_NEAR := 0.05   # peaks this near the highest natural summit (a share of it) count as its equals: the strongest of them holds the giant
const RULE_LEAD := 1500.0  # units a giant clears the planet's highest natural ground by, at least (that ground is read as land and ranges; the finished ground differs by some hundreds)
static var raiseOff: bool = false   # tests only: no raise over the planet's high (ranges_check's control)
const RULE_LOOK := 48      # that ground is read on this many points a cube face edge, then again round the best LOOK_BEST
const LOOK_BEST := 12
const LOOK_KEEP := 96   # of them kept for _clear, which reads the built ground at each
const CLIMBS := 8
const RULE_CLEAR := 400.0   # units the built summit clears the highest built ground elsewhere by (the surface detail is 150 either way, and the looks are on a grid)
const RULE_FOOT := 3000.0   # units round a peak: the natural summit a giant rises over
const DOME := 11  # a giant's mountain in Plates.domes: its centre (3), its height there, its radius in units, how much of the big planet's crown it takes, its second peak (centre 3, height and the dip's floor as shares; height 0: none)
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
static var strongestFirst: bool = false   # tests only: the giant at the strongest peak, as until 29 December (ranges_check's control)
static var rule: Dictionary = {}    # the giants' rule in force; empty: none (giants.json off, and nothing here differs)
static var _rule: Dictionary = {}   # its file's numbers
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
	return "/ranges" + _hash + ("" if on.giants == _asked else "/%d" % on.giants) + ("" if rule.is_empty() else "/giants%s" % str(rule))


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
	if giants >= 0:
		rule = {}   # a count asked for by name is a tool's own: the giants' rule steps aside (setGiantRule puts it back)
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
	_loadRule()


static func _loadRule() -> void:
	var j = JSON.parse_string(FileAccess.get_file_as_string(RULE_PATH)) if FileAccess.file_exists(RULE_PATH) else null
	if j == null:
		return
	if not (j is Dictionary) or str(j.get("schema", "")) != RULE_SCHEMA or not (j.get("enabled") is bool):
		_errors.append("giants.json: not a %s object with enabled true or false" % RULE_SCHEMA)
		return
	var r: Dictionary = {}
	for k in RULE_KEYS:
		if not (j.get(k) is float):
			_errors.append("giants.json: %s is missing" % k)
			return
		r[k] = float(j[k])
	if r.count < 1.0 or r.rise <= 0.0 or r.wide <= 0.0 or r.per < 0.0 or r.per < 0.0:
		_errors.append("giants.json: count at least 1, rise and wide over 0, per not under 0")
		return
	_rule = r
	rule = r.duplicate() if j.enabled else {}


## For tools and checks: the giants' rule for this process (the file is not touched), `rise` other than the file's if given.
static func setGiantRule(yes: bool, rise: float = -1.0) -> void:
	if not _loaded:
		_load()
	rule = _rule.duplicate() if yes else {}
	if yes and rise > 0.0 and not rule.is_empty():
		rule.rise = rise
	WorldPlanet.forget()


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
	var want: int = q.giants if rule.is_empty() else int(rule.count)
	if want <= 0:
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
					best = [top, id, a, (_frac(r * 4096.0) - 0.5) * q.stray, x, y, z]
			if best[0] > 0.0:
				found.append(best)
	if not rule.is_empty():
		return _ruled(q, P, pl, found, want)
	for g in range(mini(q.giants, found.size())):
		var at: int = -1
		for m in range(found.size()):
			if found[m][0] > 0.0 and (at < 0 or found[m][0] > found[at][0]):
				at = m
		out.append_array(PackedFloat64Array([float(found[at][1]), found[at][2], found[at][3], 1.0]))
		found[at][0] = 0.0
	return out


## Under the rule, `count` giants among the pairs' strongest peaks: a mountain of its own at the chosen peak, round, `wide` + `per` * `rise` units in radius, its summit `rise` over the natural summit there.
## Which peak: the strongest, from the ground alone (no list of planets or of starts: any seed). Its chain term is 0.
static func _ruled(q: Numbers, P: WorldPlanet.Planet, pl: WorldLand.Plates, found: Array, want: int) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	var domes := PackedFloat64Array()
	var order: Array = range(found.size())
	order.sort_custom(func(a, b): return found[a][0] > found[b][0] or (found[a][0] == found[b][0] and a < b))
	var natural := PackedFloat64Array()
	natural.resize(found.size())
	var highest: float = -1.0e9
	for m in order:
		var top: float = -1.0e9
		var near: PackedFloat64Array = _around(P, found[m][4], found[m][5], found[m][6], RULE_FOOT, 12)
		for i in range(0, near.size(), 3):
			top = maxf(top, _standing(q, P, near[i], near[i + 1], near[i + 2]))
		natural[m] = top
		highest = maxf(highest, top)
	var look: Array = []   # the highest places of the simpler ground, for _clear
	var top_: float = _planetHigh(q, P, look)
	for g in range(mini(want, found.size())):
		var pick: int = -1
		var tallest: float = -1.0e9
		for m in order:
			if found[m][0] > 0.0:
				tallest = maxf(tallest, natural[m])
		for m in order:   # the strongest of the places within RULE_NEAR of the highest natural summit
			if found[m][0] > 0.0 and (strongestFirst or natural[m] >= tallest - RULE_NEAR * absf(tallest)):
				pick = m
				break
		if pick < 0:
			break
		var f: Array = found[pick]
		var target: float = maxf(natural[pick] + rule.rise, -1.0e9 if raiseOff else top_ + RULE_LEAD)   # a giant is the planet's highest: where a mountain the places did not hold is taller, it stands higher
		var rho: float = rule.wide + rule.per * (target - natural[pick])   # and wider by the same rule, so no steeper
		var add: float = INF
		var crown: float = 0.0
		if SimConst.PLANET_NC > SimConst.PLANET_NC_MEDIUM:
			crown = 1.0   # every big planet's giant, judged by eye (EP, 29 December; a measure on the ground's points could not tell a dome from a crest)
		var second := PackedFloat64Array([0.0, 0.0, 0.0, 0.0, 0.0])
		if crown > 0.0 and not secondOff:
			var trial := PackedFloat64Array([f[4], f[5], f[6], target - natural[pick], rho, crown, 0.0, 0.0, 0.0, 0.0, 0.0])
			if not secondTop(_outline(q, P, trial), target - natural[pick]):   # (the mountain as it would be has none: give it one)
				second = _secondPeak(q, P, f[4], f[5], f[6], rho / P.R, target, target - natural[pick])
		var one := PackedFloat64Array([f[4], f[5], f[6], 1.0, rho, crown])
		one.append_array(second)
		var under: PackedFloat64Array = _around(P, f[4], f[5], f[6], rho, RULE_STEPS * (2 if SimConst.PLANET_NC > SimConst.PLANET_NC_MEDIUM else 1))   # (crest lines need the finer grid)
		for i in range(0, under.size(), 3):
			var share: float = _dome(q, P, one, 0, under[i], under[i + 1], under[i + 2])
			if share > 0.05:
				add = minf(add, (target - _standing(q, P, under[i], under[i + 1], under[i + 2])) / share)
		add = 0.0 if add == INF else maxf(add, 0.0)
		domes.append_array(PackedFloat64Array([f[4], f[5], f[6], add, rho, crown]))
		domes.append_array(second)
		out.append_array(PackedFloat64Array([float(f[1]), f[2], f[3], 0.0]))
		pl.told = {"natural": natural[pick], "highest": highest, "add": add, "top": top_, "places": order.size(), "crown": crown, "second": second[3]}
		found[pick][0] = 0.0
	pl.domes = domes   # (only now: the natural ground above is read without them)
	if domes.size() >= DOME and not raiseOff:
		_clear(P, pl, look)
	return out


## The planet's highest natural ground, wherever it is (every seed's; no places, no rules): a coarse grid on the six cube faces, then finer round its best points.
static func _planetHigh(q: Numbers, P: WorldPlanet.Planet, keep: Array) -> float:
	var best: Array = []   # [height, x, y, z], the highest first
	for f in range(6):
		var c: float = 1.0 if f % 2 == 0 else -1.0
		for i in range(RULE_LOOK):
			var a: float = -1.0 + 2.0 * (float(i) + 0.5) / float(RULE_LOOK)
			for j in range(RULE_LOOK):
				var b: float = -1.0 + 2.0 * (float(j) + 0.5) / float(RULE_LOOK)
				var x: float = c if f < 2 else a
				var y: float = a if f < 2 else (c if f < 4 else b)
				var z: float = b if f < 4 else c
				var l: float = sqrt(x * x + y * y + z * z)
				var h: float = _standing(q, P, x / l, y / l, z / l)
				if best.size() < LOOK_KEEP or h > float(best[-1][0]):
					var at: int = best.size()
					while at > 0 and h > float(best[at - 1][0]):
						at -= 1
					best.insert(at, [h, x / l, y / l, z / l])
					if best.size() > LOOK_KEEP:
						best.pop_back()
	var high: float = -1.0e9
	keep.append_array(best)
	for e in best.slice(0, LOOK_BEST):
		var near: PackedFloat64Array = _around(P, e[1], e[2], e[3], 2.0 * P.R / float(RULE_LOOK), 8)
		high = maxf(high, float(e[0]))
		for i in range(0, near.size(), 3):
			high = maxf(high, _standing(q, P, near[i], near[i + 1], near[i + 2]))
	return high


## The first giant stands over the planet's built ground everywhere else. The solve above reads a simpler ground than the one that is built (_standing: no relief noise,
## no shoreline or plateaus), so the built one is measured here and the mountain raised until it clears it. A planet that already clears it keeps its numbers to the bit.
static func _clear(P: WorldPlanet.Planet, pl: WorldLand.Plates, look: Array) -> void:
	var m: PackedFloat64Array = pl.domes
	var r: float = m[4] / P.R
	var far: Array = []   # [built height, x, y, z] outside the mountain
	for g in range(DOME, m.size(), DOME):
		look.append([0.0, m[g], m[g + 1], m[g + 2]])
	for e in look:
		var dx: float = float(e[1]) - m[0]
		var dy: float = float(e[2]) - m[1]
		var dz: float = float(e[3]) - m[2]
		if dx * dx + dy * dy + dz * dz > r * r:
			far.append([WorldPlanet.ground(P, e[1], e[2], e[3]), e[1], e[2], e[3]])
	far.sort_custom(func(a, b): return float(a[0]) > float(b[0]))
	var other: float = -1.0e9
	for e in far.slice(0, CLIMBS):
		other = maxf(other, _climbBuilt(P, e[1], e[2], e[3], 2.0 * P.R / float(RULE_LOOK), m, false))
	for pass_ in range(3):
		var summit: float = _climbBuilt(P, m[0], m[1], m[2], 0.2 * m[4], m, true)
		if m[9] > 0.0:
			summit = maxf(summit, _climbBuilt(P, m[6], m[7], m[8], 0.1 * m[4], m, true))
		var short: float = other + RULE_CLEAR - summit
		if short <= 0.0:
			return
		m[3] += 1.1 * short
		pl.domes = m
		pl.told["add"] = m[3]


## The highest built ground found from a place, by halved steps, kept inside the first giant's mountain or outside it.
static func _climbBuilt(P: WorldPlanet.Planet, x: float, y: float, z: float, step: float, m: PackedFloat64Array, inside: bool) -> float:
	var r: float = m[4] / P.R
	var bx: float = x
	var by: float = y
	var bz: float = z
	var high: float = WorldPlanet.ground(P, x, y, z)
	while step > 60.0:
		var near: PackedFloat64Array = _around(P, bx, by, bz, step, 3)
		for i in range(0, near.size(), 3):
			var dx: float = near[i] - m[0]
			var dy: float = near[i + 1] - m[1]
			var dz: float = near[i + 2] - m[2]
			if (dx * dx + dy * dy + dz * dz <= r * r) != inside:
				continue
			var h: float = WorldPlanet.ground(P, near[i], near[i + 1], near[i + 2])
			if h > high:
				high = h
				bx = near[i]
				by = near[i + 1]
				bz = near[i + 2]
		step *= 0.5
	return high


## The outline in numbers (secondTop's): where its highest column stands, and on each side the local top between 0.25 and 0.75 of the radius with the deepest dip before it.
static func secondRead(o: PackedFloat64Array, rise: float) -> String:
	var at: int = 0
	for i in range(o.size()):
		if o[i] > o[at]:
			at = i
	var said: String = "highest column %.2f radius off centre, rise %.0f" % [0.02 * float(at - 40), rise]   # det-ok: words a check prints, never the ground
	for way in [-1, 1]:
		var low: float = o[at]
		var i: int = at + way
		var deepest: float = -1.0
		var found: String = "no top"
		while i > 0 and i < o.size() - 1:
			var d: float = 0.02 * absf(float(i - at))
			low = minf(low, o[i])
			if d >= 0.25 and d <= 0.75 and o[i] >= o[i - 1] and o[i] >= o[i + 1] and o[i] - low > deepest:
				deepest = o[i] - low
				found = "at %.2f, %.3f under, dip %.3f" % [d, (o[at] - o[i]) / maxf(rise, 1.0), deepest / maxf(rise, 1.0)]   # det-ok: words a check prints, never the ground
			i += way
		said += "; %s: %s" % ["left" if way < 0 else "right", found]
	return said


## Points on a square grid round a place, `radius` units out, `steps` each way. Three numbers a point.
static func _around(P: WorldPlanet.Planet, x: float, y: float, z: float, radius: float, steps: int) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	var ux: float = z
	var uz: float = -x
	var ul: float = sqrt(ux * ux + uz * uz)
	if ul < 1.0e-6:
		ux = 1.0
		uz = 0.0
		ul = 1.0
	ux /= ul
	uz /= ul
	var vx: float = y * uz
	var vy: float = z * ux - x * uz
	var vz: float = -y * ux
	var step: float = radius / P.R / float(steps)
	for i in range(-steps, steps + 1):
		for j in range(-steps, steps + 1):
			if i * i + j * j > steps * steps:
				continue
			var px: float = x + (ux * i + vx * j) * step
			var py: float = y + vy * j * step
			var pz: float = z + (uz * i + vz * j) * step
			var l: float = sqrt(px * px + py * py + pz * pz)
			out.append(px / l)
			out.append(py / l)
			out.append(pz / l)
	return out


## What a giant's mountain adds at a place: a flank from its centre to its radius, its face broken a little by noise.
static func _dome(q: Numbers, P: WorldPlanet.Planet, m: PackedFloat64Array, g: int, px: float, py: float, pz: float) -> float:
	var dx: float = px - m[g]
	var dy: float = py - m[g + 1]
	var dz: float = pz - m[g + 2]
	var d2: float = dx * dx + dy * dy + dz * dz
	var r: float = m[g + 4] / P.R
	if d2 >= r * r:
		return 0.0
	var t: float = sqrt(d2) / r
	var share: float = _flank(FLANK * t)
	if m[g + 5] > 0.0:   # (nought on medium and smaller)
		share = _crowned(q, P, m, g, px, py, pz, r, t, share)
	return m[g + 3] * share * (1.0 + 0.2 * (WorldPlanet._fbm(P.nm, P.R, px, py, pz, 1400.0, 2, P.seed + q.sRough + 31) - 0.5))


## The share of a big planet's giant at a place: the flank, or the shoulder where that stands higher, broken into crest lines toward the summit. The mountain's height is
## solved from this shape (_ruled), so the summit stays `rise` over the natural one.
static func _crowned(q: Numbers, P: WorldPlanet.Planet, m: PackedFloat64Array, g: int, px: float, py: float, pz: float, r: float, t: float, share: float) -> float:
	var x: float = m[g]
	var y: float = m[g + 1]
	var z: float = m[g + 2]
	if m[g + 9] > 0.0:   # a second peak of its own: a narrower summit, a dip toward the peak (the crest lines fade in the dip and on the peak's tip), and no shoulder
		share = _flank(FLANK * SECOND_NARROW * t)
		var mx: float = x + m[g + 6]
		var my: float = y + m[g + 7]
		var mz: float = z + m[g + 8]
		var ml: float = sqrt(mx * mx + my * my + mz * mz)
		var ex: float = px - mx / ml
		var ey: float = py - my / ml
		var ez: float = pz - mz / ml
		var k: float = 1.0 - WorldPlanet._ss(sqrt(ex * ex + ey * ey + ez * ez) / (0.2 * r))
		share -= k * maxf(0.0, share - m[g + 10])
		ex = px - m[g + 6]
		ey = py - m[g + 7]
		ez = pz - m[g + 8]
		share = maxf(share, m[g + 9] * _flank(FLANK * sqrt(ex * ex + ey * ey + ez * ez) / (SECOND_WIDE * r)))
		var tip: float = 1.0 - WorldPlanet._ss(sqrt(ex * ex + ey * ey + ez * ez) / (0.15 * r))
		return share * (1.0 + m[g + 5] * (1.0 - k) * (1.0 - tip) * _crest(q, P, m[g + 4], px, py, pz, t))
	var v: Array = WorldPlateB._randUnit(P.seed, q.sRough + 58, 0)   # the shoulder's side of the mountain, seeded (no sine or cosine: the sim's rule)
	var along: float = v[0] * x + v[1] * y + v[2] * z
	var tx: float = v[0] - along * x
	var ty: float = v[1] - along * y
	var tz: float = v[2] - along * z
	var step: float = SHOULDER_AT * r / maxf(sqrt(tx * tx + ty * ty + tz * tz), 1.0e-9)
	var dx: float = px - (x + tx * step)
	var dy: float = py - (y + ty * step)
	var dz: float = pz - (z + tz * step)
	var w: float = m[g + 5]
	share += w * maxf(0.0, SHOULDER_HIGH * _flank(FLANK * sqrt(dx * dx + dy * dy + dz * dz) / (SHOULDER_WIDE * r)) - share)
	return share * (1.0 + w * _crest(q, P, m[g + 4], px, py, pz, t))


## What the crest lines add to a share of 1 at a place t radii from the summit: up along a line, down between, from the planet's seed alone.
static func _crest(q: Numbers, P: WorldPlanet.Planet, rho: float, px: float, py: float, pz: float, t: float) -> float:
	var n: float = WorldPlanet._fbm(P.nm, P.R, px, py, pz, CREST_WIDE * rho, 2, P.seed + q.sRough + 57)
	return CREST * 2.0 * (1.0 - absf(2.0 * n - 1.0) - 0.7) * (1.0 - WorldPlanet._ss(t / CROWN))


## The second peak: east or west of the summit (the seed), its distance the seed's, a little off the line. Its height and the dip's floor are sized from the ground under
## each, so that the two together stand where a second top and a dip should: the ground falls away from the summit by far more than any share of the mountain.
static func _secondPeak(q: Numbers, P: WorldPlanet.Planet, x: float, y: float, z: float, r: float, target: float, rise: float) -> PackedFloat64Array:
	var ul: float = maxf(sqrt(x * x + z * z), 1.0e-9)
	var ax: float = z / ul
	var az: float = -x / ul
	var side: float = 1.0 if WorldPlateB.draw(P.seed, q.sRough + 59, 0) < 0.5 else -1.0
	var u: float = side * SimMathx.jlerp(SECOND_AT[0], SECOND_AT[1], WorldPlateB.draw(P.seed, q.sRough + 59, 1)) * r
	var v: float = (WorldPlateB.draw(P.seed, q.sRough + 59, 2) - 0.5) * 0.12 * r
	var px: float = x + ax * u + (y * az) * v
	var py: float = y + (z * ax - x * az) * v
	var pz: float = z + az * u + (-y * ax) * v
	var l: float = sqrt(px * px + py * py + pz * pz)
	px /= l
	py /= l
	pz /= l
	var mx: float = x + px
	var my: float = y + py
	var mz: float = z + pz
	var ml: float = sqrt(mx * mx + my * my + mz * mz)
	var top: float = target - SimMathx.jlerp(SECOND_UNDER[0], SECOND_UNDER[1], WorldPlateB.draw(P.seed, q.sRough + 59, 3)) * rise
	var high: float = clampf((top - _standing(q, P, px, py, pz)) / maxf(rise, 1.0), 0.4, 1.4)
	var floor_: float = maxf(0.0, (top - SADDLE * rise - _standing(q, P, mx / ml, my / ml, mz / ml)) / maxf(rise, 1.0))
	return PackedFloat64Array([px, py, pz, high, floor_])


## The outline of a mountain seen from the side of the line of flight: 81 columns out to 0.8 of its radius each way, each the highest point over its depth.
static func _outline(q: Numbers, P: WorldPlanet.Planet, m: PackedFloat64Array) -> PackedFloat64Array:
	var x: float = m[0]
	var y: float = m[1]
	var z: float = m[2]
	var r: float = m[4] / P.R
	var ul: float = maxf(sqrt(x * x + z * z), 1.0e-9)
	var ax: float = z / ul
	var az: float = -x / ul
	var out := PackedFloat64Array()
	for i in range(81):
		var u: float = (-0.8 + 0.02 * float(i)) * r
		var top: float = -1.0e9
		for j in range(-12, 13):
			var v: float = 0.05 * float(j) * r
			var px: float = x + ax * u + (y * az) * v
			var py: float = y + (z * ax - x * az) * v
			var pz: float = z + az * u + (-y * ax) * v
			var l: float = sqrt(px * px + py * py + pz * pz)
			top = maxf(top, _standing(q, P, px / l, py / l, pz / l) + _dome(q, P, m, 0, px / l, py / l, pz / l))
		out.append(top)
	return out


## Whether an outline (_outline's columns) has a second top a player would read: 0.25 to 0.75 of the radius from the summit, 0.1 to 0.35 of the rise under it,
## and a dip between them at least 0.06 of the rise under the second.
static func secondTop(o: PackedFloat64Array, rise: float) -> bool:
	var at: int = 0
	for i in range(o.size()):
		if o[i] > o[at]:
			at = i
	for way in [-1, 1]:
		var low: float = o[at]
		var i: int = at + way
		while i > 0 and i < o.size() - 1:
			var d: float = 0.02 * absf(float(i - at))
			low = minf(low, o[i])
			if d >= 0.25 and d <= 0.75 and o[i] >= o[i - 1] and o[i] >= o[i + 1] and o[i] >= o[at] - 0.35 * rise and o[i] <= o[at] - 0.1 * rise and o[i] - low >= 0.06 * rise:
				return true
			i += way
	return false


## The ground at a place as the giants are judged by it: the continent's height and the ranges on it.
static func _standing(q: Numbers, P: WorldPlanet.Planet, x: float, y: float, z: float) -> float:
	var c: Dictionary = P.c
	var h0: float = ((WorldPlanet._fbm(P.nm, P.R, x, y, z, c.contScale, int(c.contOct), P.seed) - 0.5) * 2.0 + c.seaShift) * c.hMul
	return h0 + belt(P, x, y, z) * (WorldLand.K_R_SEA + (1.0 - WorldLand.K_R_SEA) * WorldPlanet._ss((h0 + 600.0) / 900.0))


## The planet's giants' mountains (centre, height, radius), made if no read has made them yet. Empty without the rule.
static func domesOf(P: WorldPlanet.Planet) -> PackedFloat64Array:
	if on == null or rule.is_empty():
		return PackedFloat64Array()
	belt(P, 0.0, 0.0, 1.0)
	return P.plates.domes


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
	var lift: float = _chains(P, px, py, pz)
	var pl: WorldLand.Plates = P.plates if P.plates != null else WorldLand.platesOf(P)
	for g in range(0, pl.domes.size(), DOME):
		lift += _dome(on, P, pl.domes, g, px, py, pz)
	return lift


## The ranges' chains (and, without the rule, their giants).
static func _chains(P: WorldPlanet.Planet, px: float, py: float, pz: float) -> float:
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
					big += q.giantH * kk * _flank(sqrt(da * da + dx * dx)) * high[g + 3]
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
