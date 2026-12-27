extends RefCounted
## Shared by still_check and still_cost: matches that touch down on a shore, on real planets.

const FIELD := {"horde": false, "intro": false, "touch": 3, "planetGen": 3, "planetSize": "medium"}


static func match_(planet: int, more: Dictionary = {}) -> SimState:
	var S: SimState = SimCore.createSim()
	var setup: Dictionary = FIELD.duplicate(true)
	setup["planet"] = planet
	setup.merge(more, true)
	SimCore.newMatch(S, 77, {"p1": false, "p2": false}, setup)
	return S


static func unit(v: Array) -> Array:
	var l: float = sqrt(v[0] * v[0] + v[1] * v[1] + v[2] * v[2])
	return [v[0] / l, v[1] / l, v[2] / l]


static func cross(a: Array, b: Array) -> Array:
	return [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]


static func dist(a: Array, b: Array, R: float) -> float:
	return sqrt((a[0] - b[0]) * (a[0] - b[0]) + (a[1] - b[1]) * (a[1] - b[1]) + (a[2] - b[2]) * (a[2] - b[2])) * R


## The point `d` units from q along the unit tangent h.
static func along(q: Array, h: Array, d: float, R: float) -> Array:
	return unit([q[0] + h[0] * d / R, q[1] + h[1] * d / R, q[2] + h[2] * d / R])


## Up to `most` shores of the planet the state plays on, nearest its touch-down first and `apart` units from each other: [the point `inland` units in from the water's edge, the heading inland there].
static func shores(S: SimState, most: int, apart: float, inland: float) -> Array:
	var P: WorldPlanet.Planet = WorldPlanet.make(int(S.planetRing.seed))
	var F: WorldField.Field = WorldField.of(P)
	var R: float = SimConst.PLANET_NC * SimConst.COL / (2.0 * SimMathx.PI)
	var st: int = F.stride
	var here: Array = [S.frame.px, S.frame.py, S.frame.pz]
	var list: Array = []
	for f in range(6):
		for j in range(st, F.N - st, st):
			for i in range(st, F.N - st, st):
				var h: float = F.h[WorldField.ensure(F, f, i, j)]
				if h < 10.0 or h > 150.0:
					continue
				for d in [[st, 0], [-st, 0], [0, st], [0, -st]]:
					if F.h[WorldField.ensure(F, f, i + d[0], j + d[1])] < -60.0:
						var a: Array = WorldField.dirOf(f, i, j, F.N)
						list.append([dist(a, here, R), a, WorldField.dirOf(f, i + d[0], j + d[1], F.N)])
						break
	list.sort_custom(func(x, y): return x[0] < y[0])
	var out: Array = []
	for c in list:
		if out.size() >= most:
			break
		var near: bool = false
		for o in out:
			if dist(o[0], c[1], R) < apart:
				near = true
		if near:
			continue
		var sea: Array = c[2]
		var land: Array = c[1]
		var hd: Array = unit([land[0] - sea[0], land[1] - sea[1], land[2] - sea[2]])
		var edge: float = -1.0
		var len: float = dist(sea, land, R)
		for k in range(int(len / 16.0)):
			var p: Array = along(sea, hd, k * 16.0, R)
			if WorldField.height(P, p[0], p[1], p[2]) > 0.0:
				edge = k * 16.0
				break
		if edge < 0.0:
			continue
		var q: Array = along(sea, hd, edge + inland, R)
		var t: float = hd[0] * q[0] + hd[1] * q[1] + hd[2] * q[2]
		out.append([q, unit([hd[0] - q[0] * t, hd[1] - q[1] * t, hd[2] - q[2] * t])])
	return out


## A match whose line runs from the shore straight inland, touching down at the site.
static func ashore(planet: int, site: Array) -> SimState:
	return match_(planet, {"arena": WorldRingPick.arenaOf({"cols": SimConst.PLANET_NC, "c": cross(site[0], site[1]), "t": site[0]})})
