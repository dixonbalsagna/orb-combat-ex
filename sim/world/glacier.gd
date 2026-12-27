class_name WorldGlacier
extends RefCounted
## The glaciers that feed the cold rivers (docs/world/rivers.md; data/biomes/rivers.json major.ice). Painted ground, no new height: ice sheet (climate.json's fine biome, so it is drawn and skated as ice and
## nothing is built, grown or started on it) down the valley from the river's source to a snout where the water starts, a basin at the top and a short foot that lies along the first of the water. Laid from the planet's courses the first time
## the field is read after they are made; no draw, pure in the planet, the courses and the data.

const BH: float = 75.0
const SIN_T: float = 0.5   # a turn of 30 degrees, for the walk's five headings


## One glacier a cold course: {"p": PackedFloat64Array unit points, "w": PackedFloat32Array half widths at them, "c": [x, y, z] its middle, "far": how far from the middle it reaches, units, "seed": for its edge}.
static func lay(P: WorldPlanet.Planet, majors: Array) -> Array:
	var d: Dictionary = WorldRivers.data().major.ice
	var out: Array = []
	for r in majors:
		if not bool(r.cold):
			continue
		out.append(_one(P, r, d))
	return out


static func _one(P: WorldPlanet.Planet, r: Dictionary, d: Dictionary) -> Dictionary:
	var R: float = P.R
	var xyz: PackedFloat64Array = r.xyz
	var n: int = xyz.size() / 3
	var ice: PackedFloat64Array = r.get("ice", PackedFloat64Array())
	if ice.size() < 3:
		ice = xyz.slice(0, 3)
	var mi: int = ice.size() / 3
	var head: Array = [ice[0], ice[1], ice[2]]
	var pts := PackedFloat64Array()
	var ws := PackedFloat32Array()
	# the foot: down the course from the snout, the water and a little of each bank under the ice
	var along: float = 0.0
	var k: int = 1
	var foot: Array = []
	while k < n and along < float(d.foot) * BH:
		var a: Array = [xyz[3 * k], xyz[3 * k + 1], xyz[3 * k + 2]]
		along += _chord([xyz[3 * k - 3], xyz[3 * k - 2], xyz[3 * k - 1]], a, R)
		foot.append([a, 0.5 * float(r.w[k]) + float(d.bank) * BH * (1.0 - clampf(along / (float(d.foot) * BH), 0.0, 1.0))])
		k += 1
	for i in range(foot.size() - 1, -1, -1):
		_add(pts, ws, foot[i][0], foot[i][1])
	# the tongue: up the valley the river runs down, from the snout to the source, broadening
	for i2 in range(mi - 1, -1, -1):
		var t: float = float(i2) / float(maxi(1, mi - 1))
		var half: float = float(d.topW) + (float(d.footW) - float(d.topW)) * t
		_add(pts, ws, [ice[3 * i2], ice[3 * i2 + 1], ice[3 * i2 + 2]], (half + (float(d.bank) if i2 == mi - 1 else 0.0)) * BH)
	# above the source: up the valley while there is one, away from the way the water goes; of five headings, the one that lies deepest between its sides and rises most like a valley floor
	var back: PackedFloat64Array = ice if mi > 1 else xyz
	var q4: int = mini(4, back.size() / 3 - 1)
	var down: Array = [back[3 * q4], back[3 * q4 + 1], back[3 * q4 + 2]]
	var at: Array = head
	var v: Array = _tangent(at, [at[0] - down[0], at[1] - down[1], at[2] - down[2]])
	var h: float = WorldField.heightBake(P, at[0], at[1], at[2])
	var step: float = float(d.step) * BH
	var steps: int = int(float(d.length) / float(d.step))
	var went: int = 0
	for s in range(steps):
		var best: Array = []
		var bestV: Array = []
		var bestH: float = 0.0
		var bestScore: float = -1.0e18
		for turn in [0, 1, -1, 2, -2]:
			var w: Array = _turn(at, v, turn)
			var q: Array = _unit([at[0] + w[0] * step / R, at[1] + w[1] * step / R, at[2] + w[2] * step / R])
			var hq: float = WorldField.heightBake(P, q[0], q[1], q[2])
			var score: float = _hollow(P, q, w, hq, float(d.side) * BH) - absf(hq - h - float(d.rise) * step) - 0.1 * BH * float(absi(turn))
			if score > bestScore:
				bestScore = score
				best = q
				bestV = w
				bestH = hq
		if bestH < h - float(d.drop) * BH or _nearPlace(P, best, float(d.cirque) * BH + float(WorldRivers.K_MAJ_MARGIN)):   # over the ridge, or a place
			break
		at = best
		h = bestH
		v = _tangent(at, bestV)
		went += 1
		_add(pts, ws, at, float(d.topW) * BH)
	ws[ws.size() - 1] = float(d.cirque) * BH if went > 1 else float(d.cap) * BH   # the basin it gathers in; a source on a summit has only a cap of ice
	var c: Array = [0.0, 0.0, 0.0]
	var m: int = ws.size()
	for i in range(m):
		for j in range(3):
			c[j] += pts[3 * i + j]
	c = _unit(c)
	var far: float = 0.0
	for i2 in range(m):
		far = maxf(far, _chord(c, [pts[3 * i2], pts[3 * i2 + 1], pts[3 * i2 + 2]], R) + float(ws[i2]) * (1.0 + float(d.edge)))
	return {"p": pts, "w": ws, "c": c, "far": far, "seed": P.seed + 7741 + int(r.head), "edge": float(d.edge), "wave": float(d.wave) * BH}


## How far the ground at q lies below the ground `side` units to each hand of the way v: above zero in a valley, below on a ridge.
static func _hollow(P: WorldPlanet.Planet, q: Array, v: Array, hq: float, side: float) -> float:
	var k: float = side / P.R
	var a: Array = [q[1] * v[2] - q[2] * v[1], q[2] * v[0] - q[0] * v[2], q[0] * v[1] - q[1] * v[0]]
	var l: Array = _unit([q[0] + a[0] * k, q[1] + a[1] * k, q[2] + a[2] * k])
	var r: Array = _unit([q[0] - a[0] * k, q[1] - a[1] * k, q[2] - a[2] * k])
	return 0.5 * (WorldField.heightBake(P, l[0], l[1], l[2]) + WorldField.heightBake(P, r[0], r[1], r[2])) - hq


static func _add(pts: PackedFloat64Array, ws: PackedFloat32Array, p: Array, w: float) -> void:
	pts.append(p[0])
	pts.append(p[1])
	pts.append(p[2])
	ws.append(w)


## Those of `list` that come within `reach` units of unit direction `c`.
static func near(list: Array, c: Array, reach: float, R: float) -> Array:
	var out: Array = []
	for g in list:
		if _chord(c, g.c, R) < float(g.far) + reach:
			out.append(g)
	return out


## Is unit direction (x, y, z) under one of the glaciers of `list` on planet P? The edge wavers by a slow noise.
static func at(P: WorldPlanet.Planet, list: Array, x: float, y: float, z: float) -> bool:
	var R: float = P.R
	for g in list:
		var c: Array = g.c
		var dx: float = (x - c[0]) * R
		var dy: float = (y - c[1]) * R
		var dz: float = (z - c[2]) * R
		var far: float = g.far
		if dx * dx + dy * dy + dz * dz > far * far:
			continue
		var pts: PackedFloat64Array = g.p
		var ws: PackedFloat32Array = g.w
		var wob: float = 1.0 + float(g.edge) * (2.0 * WorldPlanet._fbm(P.nm, R, x, y, z, float(g.wave), 2, int(g.seed)) - 1.0)
		for i in range(ws.size() - 1):
			var ax: float = pts[3 * i]
			var ay: float = pts[3 * i + 1]
			var az: float = pts[3 * i + 2]
			var ex: float = pts[3 * i + 3] - ax
			var ey: float = pts[3 * i + 4] - ay
			var ez: float = pts[3 * i + 5] - az
			var len2: float = ex * ex + ey * ey + ez * ez
			var t: float = clampf(((x - ax) * ex + (y - ay) * ey + (z - az) * ez) / len2, 0.0, 1.0) if len2 > 0.0 else 0.0
			var px: float = (x - ax - ex * t) * R
			var py: float = (y - ay - ey * t) * R
			var pz: float = (z - az - ez * t) * R
			var half: float = (float(ws[i]) + (float(ws[i + 1]) - float(ws[i])) * t) * wob
			if px * px + py * py + pz * pz < half * half:
				return true
		if ws.size() == 1:
			var qx: float = (x - pts[0]) * R
			var qy: float = (y - pts[1]) * R
			var qz: float = (z - pts[2]) * R
			var rr: float = float(ws[0]) * wob
			if qx * qx + qy * qy + qz * qz < rr * rr:
				return true
	return false


static func _nearPlace(P: WorldPlanet.Planet, p: Array, add: float) -> bool:
	for i in range(P.px.size()):
		if _chord(p, [P.px[i], P.py[i], P.pz[i]], P.R) < float(P.rad[i]) + add:
			return true
	return false


static func _chord(a: Array, b: Array, R: float) -> float:
	var x: float = a[0] - b[0]
	var y: float = a[1] - b[1]
	var z: float = a[2] - b[2]
	return sqrt(x * x + y * y + z * z) * R


static func _unit(v: Array) -> Array:
	var l: float = sqrt(v[0] * v[0] + v[1] * v[1] + v[2] * v[2])
	return [v[0] / l, v[1] / l, v[2] / l] if l > 0.0 else [1.0, 0.0, 0.0]


## v laid flat on the ground at p, unit; any way along it where v points straight up or is nothing.
static func _tangent(p: Array, v: Array) -> Array:
	var k: float = v[0] * p[0] + v[1] * p[1] + v[2] * p[2]
	var t: Array = [v[0] - k * p[0], v[1] - k * p[1], v[2] - k * p[2]]
	if t[0] * t[0] + t[1] * t[1] + t[2] * t[2] < 1.0e-18:
		t = [-p[2], 0.0, p[0]] if absf(p[1]) < 0.9 else [0.0, p[2], -p[1]]
	return _unit(t)


## The heading v at p turned by `turn` steps of 30 degrees (-2 to 2).
static func _turn(p: Array, v: Array, turn: int) -> Array:
	var w: Array = v
	for i in range(absi(turn)):
		var s: float = SIN_T if turn > 0 else -SIN_T
		var cos_t: float = sqrt(0.75)
		var cx: float = p[1] * w[2] - p[2] * w[1]
		var cy: float = p[2] * w[0] - p[0] * w[2]
		var cz: float = p[0] * w[1] - p[1] * w[0]
		w = [w[0] * cos_t + cx * s, w[1] * cos_t + cy * s, w[2] * cos_t + cz * s]
	return w
