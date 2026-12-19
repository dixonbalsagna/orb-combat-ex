class_name RenderLanes
extends RefCounted
## World's lane table for the renderer (ADR 0009; docs/world/fight-lanes-world.md sections 2 and 10; World's
## docs/world/rendering-brief-lanes.md): the band of two streets and two block rows, the street strips (sidewalk, kerb
## parking, carriageway), the districts' x intervals and the avenues that cross the blocks. It is S.lanes, a flat packed
## array the sim derives with the world (not hashed). Reads the sim only; never writes it.
##
## The array (World's layout): a header of 13 floats (version, nLanes, nStrips, nDistricts, nAvenues, nRows, rowZ0,
## rowStep, zFront, zBack, offLanes, offStrips, offDistricts); lanes, 4 floats each (zTop, zBottom, kind: 0 street, 1
## block, 2 scenery, 3 ridge, row); strips, 4 each (lane, zTop, zBottom, kind: 0 sidewalk, 1 kerb parking, 2
## carriageway); districts, 6 each (x0, x1, look, laneMask, traffic, settlement); avenues, 3 each (x0, x1, district),
## after the districts.

const HEADER := 13
static var _data: Dictionary = {}
const NONE: Array = [1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 13.0, 13.0, 13.0]   # a table with nothing in it


## Rendering's switch for the streets (data/render/streets.json): laid, the streets painted on the line they were laid on (RenderTileGround.street_laid).
static func data() -> Dictionary:
	if _data.is_empty():
		var s: String = FileAccess.get_file_as_string("res://data/render/streets.json")
		var d = JSON.parse_string(s) if s != "" else null
		_data = d if d is Dictionary else {"_none": true}
	return _data


## The lane table: the sim's, or an empty one for a world with no settlements (nothing is painted then).
static func table(S: SimState) -> PackedFloat32Array:
	var t: PackedFloat32Array = S.lanes
	return t if t.size() >= HEADER else PackedFloat32Array(NONE)


## The street strips for the ground shader: (zTop, zBottom, kind, the street's centre z), at most `cap`.
static func strips(t: PackedFloat32Array, cap: int) -> Array:
	var out: Array = []
	var off_lanes: int = int(t[10])
	var off_strips: int = int(t[11])
	for k in range(mini(int(t[2]), cap)):
		var o: int = off_strips + 4 * k
		var lane: int = off_lanes + 4 * int(t[o])
		out.append(Vector4(t[o + 1], t[o + 2], t[o + 3], (t[lane] + t[lane + 1]) * 0.5))
	return out


## The districts' x intervals for the ground shader: (x0, x1, laneMask, look), at most `cap` (the widest first).
static func districts(t: PackedFloat32Array, cap: int) -> Array:
	var out: Array = []
	var off: int = int(t[12])
	for k in range(int(t[3])):
		var o: int = off + 6 * k
		out.append(Vector4(t[o], t[o + 1], t[o + 3], t[o + 2]))
	if out.size() > cap:
		out.sort_custom(func(a, b): return a.y - a.x > b.y - b.x)
		out.resize(cap)
	return out


## The streets where they were laid (docs/rendering/pending/streets-laid): the districts nearest x on the laid line, nearest first, at most `cap`,
## each [Vector4(x0, x1, laneMask, look) as districts() gives them, its index in the table]. World's stretches (sim/world/plan.gd, lanes-seam):
## [x0, x1] with x0 < x1, x1 past w for a town over the seam; x0 > x1 is no stretch (a place off the ring: planet_world.gd writes 1, 0). A stretch
## wider than half the world is left out too: before World's lanes-seam a town over the seam came as the whole world.
static func near_districts(t: PackedFloat32Array, cap: int, x: float, w: float) -> Array:
	var cand: Array = []
	var off: int = int(t[12])
	for k in range(int(t[3])):
		var o: int = off + 6 * k
		var s: Vector2 = stretch(t[o], t[o + 1], w)
		if s.x > s.y or s.y - s.x > 0.5 * w:
			continue
		cand.append([span_gap(s, x, w), k, Vector4(s.x, s.y, t[o + 3], t[o + 2])])
	cand.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	var out: Array = []
	for c in cand.slice(0, cap):
		out.append([c[2], c[1]])
	return out


## The avenues of the given districts (their table indices), nearest x first, at most `cap`: (x0, x1, their district, 0), a stretch as near_districts has it
## (World writes a cross street on its district's side, so over the seam it can start below 0 or end past w).
static func near_avenues(t: PackedFloat32Array, cap: int, x: float, w: float, dists: Array) -> Array:
	var cand: Array = []
	var off: int = int(t[12]) + 6 * int(t[3])
	for k in range(int(t[4])):
		var o: int = off + 3 * k
		if o + 2 >= t.size() or not (int(t[o + 2]) in dists):
			continue
		var s: Vector2 = stretch(t[o], t[o + 1], w)
		if s.x > s.y:
			continue
		cand.append([span_gap(s, x, w), k, Vector4(s.x, s.y, t[o + 2], 0.0)])
	cand.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	var out: Array = []
	for c in cand.slice(0, cap):
		out.append(c[2])
	return out


## A stretch along the line as the shader reads it: x0 brought into [0, w), x1 = x0 + its length (past w over the seam). (1, 0) for World's
## no stretch (x0 > x1). The shader asks fposmod(x - x0, w) <= x1 - x0, which reads it either way.
static func stretch(a: float, b: float, w: float) -> Vector2:
	if a > b:
		return Vector2(1.0, 0.0)
	var a0: float = a - w * floor(a / w)
	return Vector2(a0, a0 + (b - a))


## How far x is from a span (0 inside), round the world either way.
static func span_gap(s: Vector2, x: float, w: float) -> float:
	var xw: float = x - w * floor(x / w)
	var xx: float = xw + w if xw < s.x else xw
	if xx <= s.y:
		return 0.0
	var d0: float = fposmod(s.x - xw, w)
	var d1: float = fposmod(xw - s.y, w)
	return minf(d0, d1)


## The avenues, the cross streets that part the blocks, for the ground shader: (x0, x1, their district, 0), at most `cap`.
static func avenues(t: PackedFloat32Array, cap: int) -> Array:
	var out: Array = []
	var off: int = int(t[12]) + 6 * int(t[3])
	for k in range(mini(int(t[4]), cap)):
		var o: int = off + 3 * k
		if o + 2 < t.size():
			out.append(Vector4(t[o], t[o + 1], t[o + 2], 0.0))
	return out


## The block lanes (kind 1) for the ground shader's paved lots: (zTop, zBottom) each, front to back, at most two.
static func blocks(t: PackedFloat32Array) -> Array:
	var out: Array = []
	var off: int = int(t[10])
	for k in range(int(t[1])):
		var o: int = off + 4 * k
		if int(t[o + 2]) == 1 and out.size() < 2:
			out.append(Vector2(t[o], t[o + 1]))
	return out


## The fighters' band, front to back (zFront, zBack).
static func band(t: PackedFloat32Array) -> Vector2:
	return Vector2(t[8], t[9])
