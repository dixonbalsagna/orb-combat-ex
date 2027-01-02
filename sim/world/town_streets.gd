class_name WorldTownStreets
## The paint frames of every town the first ring does not hold (docs/world/pending/town-streets/CONTRACT.md), for the ground shader. Paint only: nothing here
## is sim state, is hashed or changes a height. Made once a match, from the plan (a place's id, its centre, its street's heading and its bands), and never changed.
## Data: data/biomes/town-streets.json (enabled: off on main).

const PATH := "res://data/biomes/town-streets.json"
const BH: float = 75.0
const HEADER: int = 16
const TOWN: int = 16
const BAND: int = 8
const PAD: float = 12.0 * BH        # how far past a town's reach a house is still tried against its streets
const ROADSIDE: float = 1.6 * BH   # a street's pavement and kerb on each side (data/biomes/lanes.json strips); the road is what is left
const REAR: float = -36.0 * BH   # deeper than this from a band's offset is the row behind the back street (data/biomes/lanes.json row 3, -36.5 to -44.5)

static var _data: Dictionary = {}
# What a match's towns are kept under, on the sim object itself: another sim made meanwhile (net/lan.gd's peer, a probe) cannot take them, and they go with it.
const NOTE := &"town_streets_note"
const TABLE := &"town_streets_table"
static var noCuts: bool = false   # checks only: the table with no street taken out


static func data() -> Dictionary:
	if _data.is_empty():
		var j = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_data = j if j is Dictionary else {"enabled": false}
	return _data


static func on() -> bool:
	return data().get("enabled", false) == true


## The trial switch.
static func setOn(v: bool) -> void:
	data()["enabled"] = v


## A new match's world is being made on this sim: what the last one left is gone (a rematch, an arena after a planet).
static func forget(S: SimState) -> void:
	for k in [NOTE, TABLE]:
		if S.has_meta(k):
			S.remove_meta(k)


## The planet generator, as it lays the far places: which planet, the first ring's line, the places that ring holds and the first district number past it.
static func note(S: SimState, P: WorldPlanet.Planet, circ: Dictionary, held: Dictionary, firstFar: int) -> void:
	forget(S)
	S.set_meta(NOTE, {"P": P, "circ": circ.duplicate(true), "held": held.duplicate(), "firstFar": firstFar})


## Made when the far places are laid, while the world's own numbers (planet size, climate) are this sim's: another sim stepping later cannot colour it.
static func seal(S: SimState, buildings: Array) -> void:
	if on() and S.has_meta(NOTE):
		var n: Dictionary = S.get_meta(NOTE)
		S.set_meta(TABLE, _build(n.P, n.circ, n.held, buildings))


## Empty when the switch is off, or this match has no towns outside the first ring (or its world is not made yet).
static func table(S: SimState) -> PackedFloat32Array:
	if not on() or S.planetGen < 3 or not S.has_meta(TABLE):
		return PackedFloat32Array()
	return S.get_meta(TABLE)


static func _streets() -> Array:
	var out: Array = []
	var j = JSON.parse_string(FileAccess.get_file_as_string("res://data/biomes/lanes.json"))
	for l in j.get("lanes", []):
		if String(l.get("kind", "")) == "street" and out.size() < 3:
			out.append([float(l.top) * BH, float(l.bottom) * BH])
	while out.size() < 3:
		out.append([0.0, 0.0])
	return out


## The three streets' edges in a band, [top, bottom] each, for a town whose streets are ex units wider than the lane table's (the contract's sums).
static func widened(streets: Array, ex: float) -> Array:
	var out: Array = []
	for st in range(3):
		out.append([float(streets[st][0]) + [0.5, -0.5, -1.5][st] * ex, float(streets[st][1]) + [-0.5, -1.5, -2.5][st] * ex])
	return out


## A town's street edge from the table: st 0 front, 1 mid, 2 back; edge 0 top, 1 bottom. townAt: where the town's floats start.
static func edge(tab: PackedFloat32Array, townAt: int, st: int, e: int) -> float:
	var ex: float = tab[townAt + 15]
	return tab[8 + 2 * st + e] + ([0.5, -0.5, -1.5][st] if e == 0 else [-0.5, -1.5, -2.5][st]) * ex


static func _build(P: WorldPlanet.Planet, circ: Dictionary, held: Dictionary, buildings: Array) -> PackedFloat32Array:
	var streets: Array = _streets()
	var pitch: float = float(WorldField.data().get("plans", {}).get("pitchBH", 32.0)) * BH
	var towns: Array = []
	var bands: Array = []
	var laid: Array = []   # a town: {c, a, w: unit vectors, near: the least dot with c a house may have, bands: [vk, u0, u1, mask, top, bottom, [cuts a street]]}
	var style: PackedInt32Array = styles(P, int(data().get("styleNeighbours", 3)), int(data().get("styleForce", -1)))
	for id in range(P.px.size()):   # ascending place id: the contract's order
		if held.has(id):
			continue
		var geo: Dictionary = WorldPlan.geometry(P, id, 0.0, true)
		var ex: float = WorldTownRoom.extra(P, id)   # this town's streets over the lane table's (town_room): its edges and its pitch
		var sw: Array = widened(streets, ex)
		var bandPitch: float = pitch + 3.0 * ex
		var rear: float = REAR - 3.5 * ex
		var by: Dictionary = {}   # band -> [u0, u1, street mask, pavement top, pavement bottom] (top and bottom from the band's offset)
		for e in geo.b:
			var kb: int = int(e.get("band", 0))
			var u: float = float(e.x) - float(geo.xc)
			var hw: float = 0.5 * float(e.w)
			var deep: float = float(e.z) - float(kb) * bandPitch
			var r: Array = by.get(kb, [u - hw, u + hw, 3, float(sw[0][0]), float(sw[2][1]), false])
			if deep < rear:   # a house of the row behind the back street: it stands in the front block of the band below (kb - 1)
				r[5] = true
			r[3] = maxf(r[3], deep + 0.5 * float(e.d))   # the rows behind the back street are paved too
			r[4] = minf(r[4], deep - 0.5 * float(e.d))
			r[0] = minf(r[0], u - hw)
			r[1] = maxf(r[1], u + hw)
			if deep < float(sw[1][1]):   # something stands behind the mid street: the back street too
				r[2] = 7
			by[kb] = r
		if by.is_empty():
			continue
		var c: Array = [P.px[id], P.py[id], P.pz[id]]
		var yaw: float = WorldPlan.freeYaw(P, id, circ)
		var ee: Array = WorldPlanet._unit(WorldPlanet._cross([0.0, 1.0, 0.0], c))
		var nn: Array = WorldPlanet._cross(c, ee)
		var cy: float = SimDetMath.cos(yaw)
		var sy: float = SimDetMath.sin(yaw)
		var own: Array = []
		var reach: float = 0.0
		var keys: Array = by.keys()
		keys.sort()
		for kb in keys:
			var r: Array = by[kb]
			var vk: float = float(kb) * bandPitch
			if by.has(kb + 1) and by[kb + 1][5]:
				r[2] |= 8   # those houses reach over this band's middle street: no near pavement or kerb there, paving to the wall
			own.append([vk, float(r[0]), float(r[1]), int(r[2]), float(r[3]), float(r[4]), [[], [], []]])
			var far: float = maxf(absf(vk + float(r[3])), absf(vk + float(r[4])))
			reach = maxf(reach, Vector2(maxf(absf(r[0]), absf(r[1])), far).length())
		towns.append_array([c[0], c[1], c[2], reach,
			cy * ee[0] + sy * nn[0], cy * ee[1] + sy * nn[1], cy * ee[2] + sy * nn[2], float(style[id]),
			sy * ee[0] - cy * nn[0], sy * ee[1] - cy * nn[1], sy * ee[2] - cy * nn[2], 1.0 if int(P.kind[id]) == WorldPlanet.KIND_CITY else 0.0,
			0.0, 0.0, float(id), ex])   # first band and count: set once the streets are cut; ex: the streets' extra width
		laid.append({"c": c, "a": [towns[towns.size() - 12], towns[towns.size() - 11], towns[towns.size() - 10]], "w": [towns[towns.size() - 8], towns[towns.size() - 7], towns[towns.size() - 6]],
			"near": SimDetMath.cos((reach + PAD) / SimField.R), "bands": own, "streets": sw})
	if towns.is_empty():
		return PackedFloat32Array()
	if not noCuts:
		var h: float = _cellSize(laid)
		var cells: Dictionary = _grid(laid, h)
		for b in buildings:
			_cutUnder(P, circ, streets, laid, cells, h, b)
	for i in range(laid.size()):
		var first: int = bands.size() / BAND
		for band in laid[i].bands:
			_emit(bands, band)
		towns[i * TOWN + 12] = float(first)
		towns[i * TOWN + 13] = float(bands.size() / BAND - first)
	var out: Array = [1.0, float(towns.size() / TOWN), float(TOWN), float(bands.size() / BAND), float(BAND), float(HEADER), float(HEADER + towns.size()), float(SimField.R),
		streets[0][0], streets[0][1], streets[1][0], streets[1][1], streets[2][0], streets[2][1], 0.0, 0.0]
	out.append_array(towns)
	out.append_array(bands)
	return PackedFloat32Array(out)


## A house that stands on a road takes that stretch of it out: its footprint (the box square to the strip) against every town's streets that reach it, its own
## town's or a neighbour's. The stretch is its length along the street and a body height each side. A street's road is its middle, ROADSIDE in from each edge
## (beyond it, pavement and kerb: a wall may stand there).
static var bruteCut: bool = false   # checks only: every house tried against every town


## A town takes a house whose unit vector q has q . c >= near, so q is no farther from c than this chord (a little over, for rounding).
static func _chord(t: Dictionary) -> float:
	return sqrt(maxf(0.0, 2.0 - 2.0 * float(t.near))) + 0.001


static func _cellSize(laid: Array) -> float:
	var h: float = 0.02
	for t in laid:
		h = maxf(h, _chord(t))
	return h


## Cells of space, side h, each with the towns (in their order in laid) that could take a house in it.
static func _grid(laid: Array, h: float) -> Dictionary:
	var cells: Dictionary = {}
	for t in laid:
		var r: float = _chord(t)
		var c: Array = t.c
		for i in range(floori((float(c[0]) - r) / h), floori((float(c[0]) + r) / h) + 1):
			for j in range(floori((float(c[1]) - r) / h), floori((float(c[1]) + r) / h) + 1):
				for k in range(floori((float(c[2]) - r) / h), floori((float(c[2]) + r) / h) + 1):
					var key := Vector3i(i, j, k)
					if not cells.has(key):
						cells[key] = []
					cells[key].append(t)
	return cells


static func _cutUnder(P: WorldPlanet.Planet, circ: Dictionary, streets: Array, laid: Array, cells: Dictionary, h: float, b) -> void:
	var q: Array = WorldPlan.pointAtX(P, circ, float(b.x), float(b.z))
	var corners: Array = []
	var near: Array = laid if bruteCut else cells.get(Vector3i(floori(float(q[0]) / h), floori(float(q[1]) / h), floori(float(q[2]) / h)), [])
	for t in near:
		var c: Array = t.c
		if float(q[0]) * float(c[0]) + float(q[1]) * float(c[1]) + float(q[2]) * float(c[2]) < float(t.near):
			continue
		if corners.is_empty():
			for du in [-0.5, 0.5]:
				for dv in [-0.5, 0.5]:
					corners.append(WorldPlan.pointAtX(P, circ, float(b.x) + du * float(b.w), float(b.z) + dv * float(b.d)))
		var ulo: float = INF
		var uhi: float = -INF
		var vlo: float = INF
		var vhi: float = -INF
		for p in corners:
			var uv: Vector2 = _uv(c, t.a, t.w, p)
			ulo = minf(ulo, uv.x)
			uhi = maxf(uhi, uv.x)
			vlo = minf(vlo, uv.y)
			vhi = maxf(vhi, uv.y)
		for band in t.bands:
			if uhi < float(band[1]) or ulo > float(band[2]):
				continue
			var vk: float = band[0]
			for st in range(3):
				if int(band[3]) & (1 << st) and vhi - vk > float(t.streets[st][1]) + ROADSIDE and vlo - vk < float(t.streets[st][0]) - ROADSIDE:
					band[6][st].append([ulo - BH, uhi + BH])


## The contract's mapping: a unit point to a town's (u, v).
static func _uv(c: Array, a: Array, w: Array, p: Array) -> Vector2:
	var dot: float = clampf(float(p[0]) * float(c[0]) + float(p[1]) * float(c[1]) + float(p[2]) * float(c[2]), -1.0, 1.0)
	var qx: float = float(p[0]) - float(c[0]) * dot
	var qy: float = float(p[1]) - float(c[1]) * dot
	var qz: float = float(p[2]) - float(c[2]) * dot
	var ql: float = sqrt(qx * qx + qy * qy + qz * qz)
	if ql < 1e-9:
		return Vector2.ZERO
	var k: float = SimField.R * WorldPlanet.acosf(dot) / ql
	return Vector2(k * (qx * float(a[0]) + qy * float(a[1]) + qz * float(a[2])), k * (qx * float(w[0]) + qy * float(w[1]) + qz * float(w[2])))


## A band as one or more entries in u order: where a street is taken out, that stretch is its own entry without that street's bit (the paving runs through).
static func _emit(bands: Array, band: Array) -> void:
	var u0: float = band[1]
	var u1: float = band[2]
	var ends: Array = [u0, u1]
	for st in range(3):
		for cut in band[6][st]:
			for e in cut:
				if e > u0 and e < u1:
					ends.append(float(e))
	ends.sort()
	var last: int = -1
	var mine: int = bands.size()
	for i in range(ends.size() - 1):
		var a: float = ends[i]
		var z: float = ends[i + 1]
		if z - a <= 0.5:
			continue
		var mid: float = 0.5 * (a + z)
		var mask: int = band[3]
		for st in range(3):
			for cut in band[6][st]:
				if mid >= float(cut[0]) and mid <= float(cut[1]):
					mask &= ~(1 << st)
		if mask == last and bands.size() > mine:
			bands[bands.size() - BAND + 2] = z
		else:
			bands.append_array([band[0], a, z, float(mask), 0.0, 0.0, band[4], band[5]])
			last = mask


## The style of every place on the planet (0, 1, 2), from the planet alone, so a town keeps its style whatever line a match starts on. k = 0: each place's own
## draw from where it stands. k > 0: in place-id order, each takes the style fewest of its k nearest neighbours (both ways, the very nearest counting four
## times) already have, then the least used so far, then its own draw.
static func styles(P: WorldPlanet.Planet, k: int, force: int) -> PackedInt32Array:
	var n: int = P.px.size()
	var out := PackedInt32Array()
	out.resize(n)
	var draw := PackedInt32Array()
	draw.resize(n)
	for i in range(n):
		draw[i] = posmod(int(floor(float(P.px[i]) * 7919.0 + float(P.py[i]) * 104729.0 + float(P.pz[i]) * 13007.0)), 3)
		out[i] = force if force >= 0 else draw[i]
	if force >= 0 or k <= 0 or n < 2:
		return out
	var link: Array = []   # place -> {neighbour: weight}
	for i in range(n):
		link.append({})
	for i in range(n):
		var taken: Dictionary = {i: true}
		for m in range(mini(k, n - 1)):
			var best: int = -1
			var bd: float = -2.0
			for j in range(n):
				if not taken.has(j):
					var d: float = float(P.px[i]) * float(P.px[j]) + float(P.py[i]) * float(P.py[j]) + float(P.pz[i]) * float(P.pz[j])
					if d > bd:
						bd = d
						best = j
			if best < 0:
				break
			taken[best] = true
			var w: int = 4 if m == 0 else 1
			link[i][best] = maxi(int(link[i].get(best, 0)), w)
			link[best][i] = maxi(int(link[best].get(i, 0)), w)
	var used: Array = [0, 0, 0]
	for i in range(n):
		var pick: int = 0
		var low: int = 1 << 60
		for s in range(3):
			var clash: int = 0
			for j in link[i]:
				if j < i and out[j] == s:
					clash += int(link[i][j])
			var score: int = (clash * 1000000 + int(used[s])) * 4 + posmod(s - draw[i], 3)
			if score < low:
				low = score
				pick = s
		out[i] = pick
		used[pick] += 1
	return out
