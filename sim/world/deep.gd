class_name WorldDeep
extends RefCounted
## Deep open seas behind shallow coasts (data/biomes/ocean.json; docs/world/deep-oceans-and-rivers.md). Gen 3 only, and only with enabled: off, nothing here runs, no hash and no key moves.
##
## The rule, for a point under the sea: with `dist` the way to the nearest land in body heights, T = min(capBh, baseBh + slope * dist), and the bed goes down by max(0, T - typicalBh), faded in over rampBh from fromBh of the
## bed's own depth, and never past T or maxBh (a bed already that deep stays). The bed's own bumps keep their size below T, and from reliefFromBh out they come back past it too (all of them by reliefFromBh + reliefOverBh).
## Land and places are untouched.
##
## On the field the rule is laid on the ground read BETWEEN the nodes (WorldField.sample, block), never on a node: it keeps every height at or above 0 and takes 0 to 0, so the coastline is where it was to the bit.
## (Deepening the nodes themselves tilted each coast triangle and moved the line by up to half a body height.)
##
## `dist` is worked once a planet on the climate grid (192 by 96 cells, equal areas, about 11 bh across at medium): only bodies of water of at least minCells cells deepen; a smaller sea, an inland hollow, and every lake
## or river bed (they are cut from land, or lie in a small body) keeps the ground it had. Pure: from the planet's own heights, the same on every machine.

const PATH := "res://data/biomes/ocean.json"
const SCHEMA := "biomes.ocean/1"
const NUMS: Array = ["minCells", "baseBh", "slope", "capBh", "typicalBh", "fromBh", "rampBh", "maxBh", "reliefFromBh", "reliefOverBh"]
const BH: float = 75.0
const FAR: float = 1.0e9
const POLAR_MARGIN: float = 0.08   # the polar zone's edge wobbles (land.json polar.amp): past this the surface itself is read

static var _loaded: bool = false
static var _errors: Array = []
static var _d: Dictionary = {}
static var _hash: String = ""
static var _on: bool = false


static func _load() -> void:
	_loaded = true
	_errors = []
	_d = {}
	_on = false
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		_errors.append("ocean.json: cannot open " + PATH)
		return
	var text: String = f.get_as_text()
	var j = JSON.parse_string(text)
	if not (j is Dictionary) or j.get("schema", "") != SCHEMA:
		_errors.append("ocean.json: not a %s object" % SCHEMA)
		return
	if not (j.get("enabled", null) is bool):
		_errors.append("ocean.json: enabled is true or false")
		return
	for k in NUMS:
		var v = j.get(k, null)
		if not (v is float or v is int) or float(v) < 0.0:
			_errors.append("ocean.json: %s is a number, 0 or more" % k)
			return
	if float(j.slope) > 1.0 or float(j.rampBh) <= 0.0 or float(j.reliefOverBh) <= 0.0 or float(j.minCells) < 1.0:
		_errors.append("ocean.json: slope is at most 1 (45 degrees), rampBh and reliefOverBh over 0, minCells at least 1")
		return
	_d = j
	_hash = str(text.hash())
	_on = bool(j.enabled)


static func dataErrors() -> Array:
	if not _loaded:
		_load()
	return _errors


static func on() -> bool:
	if not _loaded:
		_load()
	return _on


## Tests and tools: the switch without the file. Planets made before are forgotten.
static func setOn(v: bool) -> void:
	if not _loaded:
		_load()
	_on = v and not _d.is_empty()
	WorldPlanet.forget()


## Folded into a gen 3 planet's data hash: "" while off, so nothing moves.
static func key() -> String:
	return "/deep" + _hash if on() else ""


class Sea extends RefCounted:
	var w: int = 0
	var h: int = 0
	var dist := PackedFloat32Array()   # at each cell's centre: the way to the nearest land, in bh; 0 on land and in every small body
	var half: float = 0.0              # half a cell, in bh: what a centre's distance overstates by
	var big: int = 0                   # cells that deepen (for checks)


static func _isWater(P: WorldPlanet.Planet, G, i: int, cx: float, y: float, cz: float) -> bool:
	var polarY: float = float(P.c.polarY)
	if absf(y) < polarY - POLAR_MARGIN:
		return G.ht[i] < 0.0
	WorldPlanet.surfRaw(P, cx, y, cz)   # in the polar zone the surface is not the continents' ground: the sea there is water under floes, the south's dome is land
	if P.outB == WorldPlanet.BIO_ICE_SHEET:
		return false
	return P.outH < 0.0 or P.outB == WorldPlanet.BIO_SEA_ICE


static func of(P: WorldPlanet.Planet) -> Sea:
	if P.sea != null:
		return P.sea
	var G = WorldClimate.gridOf(P)
	var S := Sea.new()
	S.w = G.w
	S.h = G.h
	var w: int = S.w
	var h: int = S.h
	var n: int = w * h
	var water := PackedByteArray()
	water.resize(n)
	var cx := PackedFloat64Array()
	cx.resize(w)
	var cz := PackedFloat64Array()
	cz.resize(w)
	for k in range(w):
		var th: float = SimMathx.TAU * (float(k) + 0.5) / float(w)
		cx[k] = SimDetMath.cos(th)
		cz[k] = SimDetMath.sin(th)
	for r in range(h):
		var y: float = -1.0 + (float(r) + 0.5) * 2.0 / float(h)
		var c: float = sqrt(1.0 - y * y)
		for k in range(w):
			water[r * w + k] = 1 if _isWater(P, G, r * w + k, c * cx[k], y, c * cz[k]) else 0
	# the bodies (four ways, round in longitude): only those of at least minCells deepen
	var least: int = int(_d.minCells)
	var body := PackedByteArray()
	body.resize(n)   # 0 unread, 1 read
	S.dist.resize(n)
	var stack := PackedInt32Array()
	for i0 in range(n):
		if water[i0] == 0 or body[i0] != 0:
			continue
		body[i0] = 1
		stack.clear()
		stack.append(i0)
		var cells := PackedInt32Array()
		while not stack.is_empty():
			var a: int = stack[stack.size() - 1]
			stack.resize(stack.size() - 1)
			cells.append(a)
			var r: int = a / w
			var k: int = a - r * w
			for b in [r * w + (k + 1) % w, r * w + (k + w - 1) % w, a - w, a + w]:
				if b >= 0 and b < n and water[b] == 1 and body[b] == 0:
					body[b] = 1
					stack.append(b)
		if cells.size() >= least:
			S.big += cells.size()
			for a in cells:
				S.dist[a] = FAR
	# the way to land: two rounds of forward and backward sweeps (each crosses the seam), steps by the cells' own sizes
	var R: float = P.R
	var ew := PackedFloat64Array()   # east-west step on row r
	ew.resize(h)
	var ns := PackedFloat64Array()   # step from row r to r + 1
	ns.resize(h)
	var lat := PackedFloat64Array()
	lat.resize(h)
	for r in range(h):
		var y: float = -1.0 + (float(r) + 0.5) * 2.0 / float(h)
		ew[r] = R * SimMathx.TAU / float(w) * sqrt(1.0 - y * y) / BH
		lat[r] = WorldPlanet.asinf(y)
	for r in range(h - 1):
		ns[r] = R * (lat[r + 1] - lat[r]) / BH
	for round_ in range(2):
		for dir in [1, -1]:
			for rr in range(h):
				var r: int = rr if dir == 1 else h - 1 - rr
				var pr: int = r - dir   # the row already swept
				var vs: float = 0.0
				if pr >= 0 and pr < h:
					vs = ns[mini(r, pr)]
				for kk in range(w + 8):   # eight past the seam, so a distance carries over it
					var k: int = posmod(kk if dir == 1 else w - 1 - kk, w)
					var a: int = r * w + k
					var best: float = S.dist[a]
					if best <= 0.0:
						continue
					var pk: int = posmod(k - dir, w)
					best = minf(best, S.dist[r * w + pk] + ew[r])
					if pr >= 0 and pr < h:
						var dg: float = sqrt(vs * vs + ew[r] * ew[r])
						best = minf(best, S.dist[pr * w + k] + vs)
						best = minf(best, S.dist[pr * w + pk] + dg)
						best = minf(best, S.dist[pr * w + posmod(k + dir, w)] + dg)
					S.dist[a] = best
	S.half = 0.5 * R * SimMathx.TAU / float(w) / BH
	P.sea = S
	return S


## The way to land at unit direction p, in bh: between the cells' centres, less half a cell, never below 0.
static func distAt(S: Sea, px: float, py: float, pz: float) -> float:
	var w: int = S.w
	var h: int = S.h
	var fr: float = (py + 1.0) * 0.5 * float(h) - 0.5
	var r0: int = int(floor(fr))
	var tr: float = fr - float(r0)
	var ra: int = clampi(r0, 0, h - 1)
	var rb: int = clampi(r0 + 1, 0, h - 1)
	var fk: float = WorldClimate._lon(pz, px) / SimMathx.TAU * float(w) - 0.5
	var k0: int = int(floor(fk))
	var tk: float = fk - float(k0)
	var ka: int = posmod(k0, w)
	var kb: int = posmod(k0 + 1, w)
	var a: float = minf(S.dist[ra * w + ka], 1.0e6) * (1.0 - tk) + minf(S.dist[ra * w + kb], 1.0e6) * tk
	var b: float = minf(S.dist[rb * w + ka], 1.0e6) * (1.0 - tk) + minf(S.dist[rb * w + kb], 1.0e6) * tk
	return maxf(0.0, a * (1.0 - tr) + b * tr - S.half)


## The bed of a sea point of height y (below 0) at p: the new height, never above y.
static func bed(P: WorldPlanet.Planet, px: float, py: float, pz: float, y: float) -> float:
	var S: Sea = of(P)
	var dist: float = distAt(S, px, py, pz)
	var rule: float = minf(float(_d.capBh), float(_d.baseBh) + float(_d.slope) * dist)   # the most this far from land
	var add: float = rule - float(_d.typicalBh)
	var d: float = -y / BH
	# far from land the floor keeps its own hollows below the rule, so the open ocean is not one flat plain
	var most: float = rule + maxf(0.0, d - float(_d.typicalBh)) * clampf((dist - float(_d.reliefFromBh)) / float(_d.reliefOverBh), 0.0, 1.0)
	if add <= 0.0 or d >= most:
		return y
	var t: float = clampf((d - float(_d.fromBh)) / float(_d.rampBh), 0.0, 1.0)
	var deep: float = minf(d + t * t * (3.0 - 2.0 * t) * add, minf(most, float(_d.maxBh)))
	return minf(y, -BH * deep)
