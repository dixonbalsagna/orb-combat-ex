class_name WorldDeep
extends RefCounted
## Deep open seas behind shallow coasts (data/biomes/ocean.json; docs/world/deep-oceans-and-rivers.md). Gen 3 only, and only with enabled: off, nothing here runs, no hash and no key moves.
##
## The rule, for a point under the sea: with `dist` the way to the nearest land in body heights, T = min(capBh, baseBh + slope * dist), and the bed goes down by max(0, T - typicalBh), faded in over rampBh from fromBh of the
## bed's own depth, and never past T or maxBh (a bed already that deep stays). The bed's own bumps keep their size below T, and from reliefFromBh out they come back past it too (all of them by reliefFromBh + reliefOverBh).
## Land and places are untouched.
##
## THE SLOPED FOOT (footSlope over 0; docs/world/pending/fifth-finds/proposal-sea-walls.md). Fading the deepening in by the bed's own depth multiplied the ground's slope and stood walls at shores and round the
## sea ice. With the foot, the depth added at a point is instead at most footSlope body heights for each body height of way past the nearest floe or berg (from their own circles) and past the nearest land (on the
## field: from the bake's nodes), and at most footTimes the bed's own depth below fromBh (for an islet no map catches). footSlope 0: the fade, as before (the checks' control).
##
## On the field the rule is laid on the ground read BETWEEN the nodes (WorldField.sample, block), never on a node: it keeps every height at or above 0 and takes 0 to 0, so the coastline is where it was to the bit.
## (Deepening the nodes themselves tilted each coast triangle and moved the line by up to half a body height.)
##
## `dist` is worked once a planet on the climate grid (192 by 96 cells, equal areas, about 11 bh across at medium): only bodies of water of at least minCells cells deepen; a smaller sea, an inland hollow, and every lake
## or river bed (they are cut from land, or lie in a small body) keeps the ground it had. Pure: from the planet's own heights, the same on every machine.

const PATH := "res://data/biomes/ocean.json"
const SCHEMA := "biomes.ocean/1"
const NUMS: Array = ["minCells", "baseBh", "slope", "capBh", "typicalBh", "fromBh", "rampBh", "maxBh", "reliefFromBh", "reliefOverBh", "footSlope", "footTimes", "roughnessFloor", "iceSparesLand"]
const BH: float = 75.0
const FAR: float = 1.0e9
const POLAR_MARGIN: float = 0.08   # the polar zone's edge wobbles (land.json polar.amp): past this the surface itself is read
const ICE_MARGIN: float = 128.0    # units, one canonical node: the field draws an ice edge between two nodes, so nothing is added within one of them
const ICE_GRAD: float = 0.025      # a body height: more than the north pack's concentration changes over one (its latitude term and its noise, at medium and big)
const ICE_GRAD_SOUTH: float = 0.05 # ... and than the south's ice mask changes
const FOOT_PAD: int = 6            # bake cells round a cell that are searched for land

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
	if float(j.roughnessFloor) > 100.0:
		_errors.append("ocean.json: roughnessFloor is at most 100 units")
		return
	if float(j.footSlope) > 1.0:
		_errors.append("ocean.json: footSlope is at most 1 (45 degrees)")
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


## TWO EDGES OF THE NATURAL GROUND, on a planet with the deep seas only (today's planets keep theirs, to the bit).
## A land node's height after its surface roughness (rough), its own height being h. Where the roughness would put it under the sea (the deepening made a saw of those), it stands at min(h, roughnessFloor)
## instead. Every node the roughness left dry keeps it to the bit.
static func dry(P: WorldPlanet.Planet, rough: float, h: float) -> float:
	if not P.deepSea or rough >= 0.0 or h < 0.0:
		return rough
	var least: float = float(_d.roughnessFloor)
	return rough if least <= 0.0 else minf(h, least)


## A floe or a berg of height ice over ground of height ground: is it laid? Not where it would cut a hole into higher land.
static func iceLaid(P: WorldPlanet.Planet, ice: float, ground: float) -> bool:
	return not P.deepSea or int(_d.iceSparesLand) == 0 or ice > ground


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


## The bed of a sea point of height y (below 0) at p: the new height, never above y. From the planet alone (surfAt): the way to land is the climate grid's.
static func bed(P: WorldPlanet.Planet, px: float, py: float, pz: float, y: float) -> float:
	return _bed(P, null, px, py, pz, y)


## The same for the field's ground (sample, block, the still water): with the foot, the way to land is also read from the bake's nodes, so the added depth has its own slope from the shore the field draws.
static func bedOnField(F: WorldField.Field, px: float, py: float, pz: float, y: float) -> float:
	return _bed(F.P, F, px, py, pz, y)


static func _bed(P: WorldPlanet.Planet, F: WorldField.Field, px: float, py: float, pz: float, y: float) -> float:
	var S: Sea = of(P)
	var dist: float = distAt(S, px, py, pz)
	var rule: float = minf(float(_d.capBh), float(_d.baseBh) + float(_d.slope) * dist)   # the most this far from land
	var add: float = rule - float(_d.typicalBh)
	var d: float = -y / BH
	# far from land the floor keeps its own hollows below the rule, so the open ocean is not one flat plain
	var most: float = rule + maxf(0.0, d - float(_d.typicalBh)) * clampf((dist - float(_d.reliefFromBh)) / float(_d.reliefOverBh), 0.0, 1.0)
	if add <= 0.0 or d >= most:
		return y
	var foot: float = float(_d.footSlope)
	var a: float
	if foot <= 0.0:   # no foot: the deepening fades in by the bed's own depth
		var t: float = clampf((d - float(_d.fromBh)) / float(_d.rampBh), 0.0, 1.0)
		a = t * t * (3.0 - 2.0 * t) * add
	else:
		a = minf(add, float(_d.footTimes) * maxf(0.0, d - float(_d.fromBh)))
		if a > 0.0:
			a = minf(a, foot * iceWay(P, px, py, pz, a / foot))
		if a > 0.0 and F != null:
			a = minf(a, foot * landWay(F, px, py, pz, a / foot))
		if a <= 0.0:
			return y
	var deep: float = minf(d + a, minf(most, float(_d.maxBh)))
	return minf(y, -BH * deep)


## ===================================================================== the way to land, from the bake's nodes
## The way from p to the nearest land node of the bake's lattice, less one node's spacing, in bh, never past `limit`. A node is land when it is at or above the sea and is not floating ice. The nodes are the
## field's own (read once, whoever asks first), so this is the same whatever was read before. The sample's place on the lattice (WorldField._lf, _la, _lb) is put back: cellKey reads it after a sample.
static func landWay(F: WorldField.Field, px: float, py: float, pz: float, limit: float) -> float:
	var keepF: int = WorldField._lf
	var keepA: float = WorldField._la
	var keepB: float = WorldField._lb
	var m: int = F.N / F.stride
	WorldField._locate(px, py, pz, m)
	var face: int = WorldField._lf
	var i: int = clampi(int(WorldField._la), 0, m - 1)
	var j: int = clampi(int(WorldField._lb), 0, m - 1)
	var key: int = (face * m + j) * m + i
	var near = F.footCells.get(key)
	if near == null:
		near = _landNear(F, face, i, j, m)
		F.footCells[key] = near
	WorldField._lf = keepF
	WorldField._la = keepA
	WorldField._lb = keepB
	var best: float = 1.0e18
	for k in range(0, near.size(), 3):
		var ex: float = near[k] - px
		var ey: float = near[k + 1] - py
		var ez: float = near[k + 2] - pz
		best = minf(best, ex * ex + ey * ey + ez * ez)
	if best > 1.0e17:
		return limit
	var margin: float = F.P.R * SimMathx.TAU * 0.25 / float(m)   # the bake's node spacing
	return minf(limit, maxf(0.0, sqrt(best) * F.P.R - margin) / BH)


## The land nodes that can be the nearest to a point of bake cell (i, j), as unit directions: those no further from the cell's middle than the nearest is, plus the cell's own width.
static func _landNear(F: WorldField.Field, face: int, i: int, j: int, m: int) -> PackedFloat64Array:
	var mid: Array = WorldField.dirOf(face, 2 * i + 1, 2 * j + 1, 2 * m)
	var half: float = 0.0   # the furthest corner from the middle, units
	for q in [WorldField.dirOf(face, i, j, m), WorldField.dirOf(face, i + 1, j, m), WorldField.dirOf(face, i, j + 1, m), WorldField.dirOf(face, i + 1, j + 1, m)]:
		half = maxf(half, _chord(mid, q) * F.P.R)
	var reach: float = F.P.R * SimMathx.TAU * 0.25 / float(m) + half + maxf(0.0, float(_d.capBh) - float(_d.typicalBh)) / float(_d.footSlope) * BH
	var found: Array = []
	var away := PackedFloat64Array()
	var least: float = 1.0e18
	for dj in range(-FOOT_PAD, FOOT_PAD + 2):
		for di in range(-FOOT_PAD, FOOT_PAD + 2):
			var e = _landDir(F, face, i + di, j + dj, m)
			if not (e is Array):
				continue
			var u: float = _chord(mid, e) * F.P.R
			if u > reach:
				continue
			found.append(e)
			away.append(u)
			least = minf(least, u)
	var out := PackedFloat64Array()
	for k in range(found.size()):
		if away[k] <= least + 2.0 * half:
			out.append(found[k][0])
			out.append(found[k][1])
			out.append(found[k][2])
	return out


## Bake node (i, j) of a face, past its edges too (then the neighbour face's node nearest that direction): its direction when it is land, else false.
static func _landDir(F: WorldField.Field, face: int, i: int, j: int, m: int):
	var w: int = m + 2 * FOOT_PAD + 3
	var key: int = (face * w + j + FOOT_PAD + 1) * w + i + FOOT_PAD + 1
	var v = F.footNodes.get(key)
	if v == null:
		var f: int = face
		var a: int = i
		var b: int = j
		if i < 0 or i > m or j < 0 or j > m:
			var q: Array = WorldField.dirOf(face, i, j, m)
			WorldField._locate(q[0], q[1], q[2], m)
			f = WorldField._lf
			a = clampi(int(floor(WorldField._la + 0.5)), 0, m)
			b = clampi(int(floor(WorldField._lb + 0.5)), 0, m)
		var idx: int = WorldField.ensure(F, f, a * F.stride, b * F.stride)
		v = false
		if F.h[idx] >= 0.0 and F.b[idx] != WorldPlanet.BIO_SEA_ICE:
			v = WorldField.dirOf(f, a, b, m)
		F.footNodes[key] = v
	return v


static func _chord(a: Array, b: Array) -> float:
	var x: float = a[0] - b[0]
	var y: float = a[1] - b[1]
	var z: float = a[2] - b[2]
	return sqrt(x * x + y * y + z * z)


## ===================================================================== the way to floating ice
## At least how far the nearest floe or berg's edge is from p, less ICE_MARGIN, in bh, never past `limit`: worked from the pieces' own circles with the generator's own tests (WorldPlanet.surfRaw), so it
## needs no map. It is never more than the true way, and it changes no faster than the way walked (where a piece would only exist some way off in a thicker pack, the way to that thickness counts).
static func iceWay(P: WorldPlanet.Planet, px: float, py: float, pz: float, limit: float) -> float:
	var c: Dictionary = P.c
	if absf(py) < float(c.polarY) - POLAR_MARGIN:
		return limit
	var s: int = P.seed
	var best: float = limit * BH + ICE_MARGIN
	if py > 0.0:
		var conc: float = (py - c.packEdgeY) / c.packWidth + (WorldPlanet._fbm(P.nm, P.R, px, py, pz, c.packNoiseScale, int(c.packNoiseOct), s + int(c.sPackEdge)) - 0.5) * c.packNoiseAmp
		if (float(c.packMin) - conc) / ICE_GRAD * BH < best:
			best = _pieces(P, 0, px, py, pz, conc, best)
		if maxf(float(c.bergBandLo) - conc, conc - float(c.bergBandHi)) / ICE_GRAD * BH < best:
			best = _pieces(P, 1, px, py, pz, conc, best)
	else:
		var m: float = (-py - c.southMaskY) / c.southWidth + (WorldPlanet._fbm(P.nm, P.R, px, py, pz, c.southMaskScale, int(c.southMaskOct), s + int(c.sSouthMask)) - 0.5) * c.southMaskAmp
		if (float(c.southBergFrom) - m) / ICE_GRAD_SOUTH * BH < best:
			best = _pieces(P, 2, px, py, pz, m, best)
	return clampf((best - ICE_MARGIN) / BH, 0.0, limit)


## The nearest piece of one kind (0 north floe, 1 north berg, 2 south berg) under `best` units, or `best`. `conc` is the pack's concentration at p (the south's mask for kind 2). The pieces' centres are read
## as _worley reads them, through the same caches.
static func _pieces(P: WorldPlanet.Planet, kind: int, px: float, py: float, pz: float, conc: float, best: float) -> float:
	var c: Dictionary = P.c
	var cell: float = float(c.floeCell) if kind == 0 else float(c.bergCell)
	var sd: int = P.seed + (int(c.sFloe) if kind == 0 else int(c.sBerg))
	var rmax: float = float(c.floeR0) + float(c.floeR1) if kind == 0 else float(c.bergRadius)
	var cache: Dictionary = P.wf if kind == 0 else P.wb
	var k: float = P.R / cell
	var qx: float = px * k
	var qy: float = py * k
	var qz: float = pz * k
	var reach: float = best / cell + rmax
	for cx in range(int(floor(qx - reach)), int(floor(qx + reach)) + 1):
		var bx: float = maxf(0.0, maxf(float(cx) - qx, qx - float(cx) - 1.0))
		for cy in range(int(floor(qy - reach)), int(floor(qy + reach)) + 1):
			var by: float = maxf(0.0, maxf(float(cy) - qy, qy - float(cy) - 1.0))
			if (sqrt(bx * bx + by * by) - rmax) * cell >= best:
				continue
			for cz in range(int(floor(qz - reach)), int(floor(qz + reach)) + 1):
				var bz: float = maxf(0.0, maxf(float(cz) - qz, qz - float(cz) - 1.0))
				if (sqrt(bx * bx + by * by + bz * bz) - rmax) * cell >= best:
					continue
				var key: int = ((cx + 4096) << 26) | ((cy + 4096) << 13) | (cz + 4096)
				var fp = cache.get(key)
				if fp == null:
					fp = [float(cx) + WorldPlanet._lat(cx, cy, cz, sd), float(cy) + WorldPlanet._lat(cx, cy, cz, sd + 11), float(cz) + WorldPlanet._lat(cx, cy, cz, sd + 23), WorldPlanet._lat(cx, cy, cz, sd + 37)]
					cache[key] = fp
				var away: float = sqrt((fp[0] - qx) * (fp[0] - qx) + (fp[1] - qy) * (fp[1] - qy) + (fp[2] - qz) * (fp[2] - qz)) * cell
				var t: float
				if kind == 0:
					var need: float = WorldPure.pow(fp[3] / float(c.floeCap), 1.0 / float(c.floePow))
					if need > 1.0:
						continue
					var edge: float = (away - (float(c.floeR0) + float(c.floeR1) * clampf(conc, 0.0, 1.0)) * cell) / (1.0 + float(c.floeR1) * cell * ICE_GRAD / BH)   # a floe grows with the pack on the way to it
					t = maxf(edge, maxf(need - conc, float(c.packMin) - conc) / ICE_GRAD * BH)
				elif kind == 1:
					if fp[3] >= float(c.bergRate):
						continue
					var band: float = (1.0 - fp[3] / float(c.bergRate)) / float(c.bergBandSlope)
					var short: float = maxf(absf(conc - float(c.bergBandMid)) - band, maxf(float(c.bergBandLo) - conc, conc - float(c.bergBandHi)))
					t = maxf(away - float(c.bergRadius) * cell, short / ICE_GRAD * BH)
				else:
					if fp[3] >= float(c.southBergRate):
						continue
					t = maxf(away - float(c.bergRadius) * cell, (float(c.southBergFrom) - conc) / ICE_GRAD_SOUTH * BH)
				best = minf(best, t)
	if cache.size() > 30000:
		cache.clear()
	return best
