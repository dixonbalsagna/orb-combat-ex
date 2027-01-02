class_name WorldWaterRec
extends RefCounted
## Lakes and rivers as planet records on the field (docs/world/gen3-field.md; research.md T6 stage 8, first cut). On gen 2 a lake is a valley of the ring's own line and a river a crossing of it, so both are planned on
## the line and would blink when the line turns. Here each is a record at planet points, read at any point of the sphere:
##   lake   {"k": "lake", "id", "c": [x, y, z], "r": reach in units, "level", "nodes": {node index: true}}. The basin is the set of canonical nodes the lake's flood reaches (connected, ground under the level, from the
##          seed cell); a point has the lake's water where its cell touches the set and the ground there is under the level: depth = level - ground. The level is flat, as the ring's plan has it.
##   river  {"k": "river", "c", "r", "a": [x, y, z], "b": [x, y, z], "flow"}: one segment of the planet's drainage (WorldRivers.Flow), from a cell centre to its receiver. A point within half the river's width of the
##          segment is in the channel: the level is the lower of the two banks (a few columns either side, across the river) less a freeboard, flat across the channel and changing along it, and the bed is the level less
##          the depth with the ring plan's profile (WorldRivers.depthOf; flat in the middle, easing to the bank).
## The records are planned once, at the match's start, in the neighbourhood of its ring (lakes: the ones the ring's plan found, flooded in two dimensions; rivers: the drainage segments within a band of the ring), and
## are constant for the match (S.fieldRecs). Reads are pure functions of the records and the field. Off gen 3 nothing here runs. Lakes beyond the ring's neighbourhood are not planned: water out of a swing's path.

const BOX: float = 1024.0
const BIG: float = 2048.0           # a record reaching further than this is not in the fine grid
const SHORE_K: float = 2.0           # a spill lake's depth is at most this many times what its cell's corners are under the level (a crater dug at a shore; the natural ground is filled to the cell, shoreFill)
const BOX2: float = 4096.0          # ... but in a coarse one (a platform is a few thousand units across: a point is in one or two of them, not scanned against all fifty)
const BIG_MAX: float = 16384.0      # a record reaching further than this is scanned every read (none today)
static var scanBig: bool = false    # tests only: every record past BIG at every read, as before the coarse grid (rec_check)
const MAX_NODES: int = 8000         # a lake's flood stops here (a basin that large is a sea)
const BAND: float = 9000.0          # rivers are planned within this lateral distance of the ring

static var _ix: Dictionary = {}     # state instance id -> {recs (the array), grid, big}
static var spillOverride: int = -1   # tests only: -1 the data's plans.lakeSpill, 0 off, 1 on


static func _R() -> float:
	return SimConst.PLANET_NC * SimConst.COL / (2.0 * SimMathx.PI)


## The grid's box key: the box's three indices packed 20 bits each, offset so none is negative. It is exact for any box within 524,288 boxes of the centre (half a billion units), so no planet size and no reach can give two boxes one key (the offset that grew with the radius left a margin of two boxes, and a record is listed out to twice its own radius: at huge a crater wider than about 1,280 units near an axis listed past it, and from about 2,300 its key was a real box's on the far side; GW1c readiness C-24). The same packing as SimField's box key. A key is only looked up, never walked or hashed, so its values change nothing a match computes.
const _KOFF: int = 1 << 19
const _KM: int = 1 << 20
static var oldKeyOffset: int = 0   # tests only: above 0, the old key (this offset, twice its width an index), so a check can show the aliasing the packing removes (size_check --negative-control)


static func _key(ix: int, iy: int, iz: int) -> int:
	if oldKeyOffset > 0:
		var m: int = oldKeyOffset * 2
		return ((ix + oldKeyOffset) * m + (iy + oldKeyOffset)) * m + (iz + oldKeyOffset)
	return ((ix + _KOFF) * _KM + (iy + _KOFF)) * _KM + (iz + _KOFF)


static func _box2(v: float) -> int:
	return int(floor(v / BOX2))


static func _box(v: float) -> int:
	return int(floor(v / BOX))


## ===================================================================== the dig (GW2)
## With plans.lakeSpill a lake sits at its spill level, which on most of the generator's lakes is far under the ring plan's: the plan read a valley on one line and the planet's own ground does not hold it. The dig makes the
## lake the plan meant, without a wall: inside the lake's PLANNED footprint (what the old flood reaches at the plan's level, out to maxr) the ground at most maxDepth above the lake's level and joined to its seed is cut into a
## bowl: the new shore is the edge of that ground, the floor falls from the level at no more than slope (1 in 3) to at most maxDepth under it; ground higher than that stays shore or island. The bowl is then flooded with the
## same priority flood as the spill (so its level may fall again where its edge opens onto lower ground outside the bound, a sea or an earlier lake) until the level holds; a lake whose dug water is under minNodes (40: about 25 to 30 body heights across, a lake a fight can cross) is not dug and stays the real basin the
## spill made (Game Design: a share of the footprint punished a lake for the size of the old flood). The bowl is a field record on the lake (`dug`: node -> floor height; the ground of a point is the field's less what the four nodes round it take off).
static var digOverride: int = -1   # tests only: -1 the data's plans.lakeDig.on, 0 off, 1 on (with the data's numbers)
static var digLog: Array = []      # tests only: one line per lake the dig looked at (the footprint, the passes, why it stopped)


static func _edgeLen(F: WorldField.Field, a: int, b: int) -> float:
	var s2: int = F.side * F.side
	var fa: int = a / s2
	var ra: int = a - fa * s2
	var ja: int = ra / F.side
	var ia: int = ra - ja * F.side
	var fb: int = b / s2
	var rb: int = b - fb * s2
	var jb: int = rb / F.side
	var ib: int = rb - jb * F.side
	var da: Array = WorldField.dirOf(fa, ia, ja, F.N)
	var db: Array = WorldField.dirOf(fb, ib, jb, F.N)
	return _R() * sqrt((da[0] - db[0]) * (da[0] - db[0]) + (da[1] - db[1]) * (da[1] - db[1]) + (da[2] - db[2]) * (da[2] - db[2]))


const DIG_DEFAULTS: Dictionary = {"maxDepth": 300.0, "slope": 0.33, "minNodes": 40}   # the numbers Game Design ruled; plans.lakeDig in field.json (a key a data row adds: no key in the file is off) overrides them
static var digCfgOverride: Dictionary = {}   # tests only: numbers over the defaults and the data's (a control that makes the dig deeper, or asks for more water)
static var digNoTwins: bool = false             # tests only: no twins (the negative control for the edge row)
static var digEdgeAliases: int = 0           # tests only: how many dug nodes were also stored under their twin on the next face of the cube


## The dig's numbers, or {} where it is off (no plans.lakeDig key, or on false, unless a test forces it).
static func digCfg() -> Dictionary:
	var d = WorldField.data().get("plans", {}).get("lakeDig", null)
	var on: bool = d is Dictionary and bool(d.get("on", false))
	if digOverride == 0 or (digOverride < 0 and not on):
		return {}
	var out: Dictionary = DIG_DEFAULTS.duplicate()
	if d is Dictionary:
		for k in ["maxDepth", "slope", "minNodes"]:
			if d.has(k):
				out[k] = d[k]
	for k in digCfgOverride:
		out[k] = digCfgOverride[k]
	return out

static var goneLog: Array = []       # tools: each lake of the plan under way that the bank rule let go, and why (cleared with the plan's first lake)
static var steepStand: float = 0.0   # tools: the steepest shore the lowering made (rise over run) on a lake of the plan under way that stands
static var steepGone: float = 0.0    # tools: and on one it let go
static var bankOverride: int = -1   # tools: 0 a lake stands at its spill level as before, -1 as lakes.json's bank says


## The bank rule's numbers (lakes.json bank; World, 28 December; EP), or {} where it is off. A lake stands no higher than the ground within bandBh of its water, to underBh. Where the lake the flood and the
## dig made stands higher, its level comes down to that and its bed comes down by the same, so it keeps its shape and depth and only sits lower; the shore comes down with it, the whole fall beside the water
## and nothing at fall / shoreSlope from it. It is let go where that would stand a wall over the water (rise over run above wallRise along more than wallShare of the shore, where there was none), where a big
## river would be left hanging over it, or where the way out is at the sea.
static func bankCfg() -> Dictionary:
	var d = WorldLakes.data().get("bank", null)
	if bankOverride == 0 or not (d is Dictionary) or not bool(d.get("on", false)):
		return {}
	return d


## The highest level no higher than `top` at which no ground of the band stands more than tol under it. band: node -> [the level over which water stands within reach of it, its distance to that water];
## wet: node -> the level over which the node is water itself. A node below the sea's level, or in `skip`, is water already and doesn't count.
static func bankTop(F: WorldField.Field, top: float, band: Dictionary, wet: Dictionary, skip: Dictionary, tol: float) -> float:
	var bad: Array = []   # [above, to]: the levels in (to, above] leave this node dry and low beside water
	for n in band:
		if skip.has(n):
			continue
		var h: float = F.h[n]
		if h < WorldWater.SEA_LEVEL:
			continue
		var lo: float = maxf(h + tol, float(band[n][0]))
		var hi: float = float(wet.get(n, 1.0e18))
		if lo < hi and lo < top:
			bad.append([hi, lo])
	bad.sort_custom(func(a, b): return float(a[0]) > float(b[0]) or (float(a[0]) == float(b[0]) and float(a[1]) < float(b[1])))
	var L: float = top
	for iv in bad:
		if L > float(iv[1]) and L <= float(iv[0]):
			L = float(iv[1])
	return L


## The same nodes under their canonical numbers.
static func canonSet(F: WorldField.Field, d: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for n in d:
		out[_canon(F, int(n))] = true
	return out


## The ground within `reach` units (straight) of some water, in steps: from sources [[node, the level over which it is water], ...], lowest level first. out: node -> [the level of the lowest source
## that reaches it, the distance to the nearest source found].
class BandJob extends RefCounted:
	const CH: int = 192   # nodes a step
	var F: WorldField.Field
	var sources: Array
	var reach: float
	var out: Dictionary = {}
	var queue: Array = []
	var head: int = 0
	var k: int = 0
	var at: Array = []
	var lvl: float = 0.0
	var R: float = 0.0
	var from: Dictionary = {}   # one front: node -> the direction of the source it was reached from
	const BOX := 800.0          # units: the boxes the water's shore nodes are sorted into for the settling
	var boxes: Dictionary = {}
	var order: Array = []       # the nodes to settle, then the ones taken in after
	var at_k: int = -1          # -1: the front still runs
	var turned: Dictionary = {}   # tried and out of reach

	func _init(F_: WorldField.Field, sources_: Array, reach_: float) -> void:
		F = F_
		sources = sources_
		reach = reach_
		R = WorldWaterRec._R()

	func _dir(idx: int) -> Array:
		var s2: int = F.side * F.side
		var f: int = idx / s2
		var rem: int = idx - f * s2
		var j: int = rem / F.side
		return WorldField.dirOf(f, rem - j * F.side, j, F.N)

	## All the sources at once: one front, each node keeping the nearest source it was reached from. The old way (floodOneByOne) flooded out again from every node of the
	## water, most of the disc each time.
	func _front() -> bool:
		while k < sources.size():
			var s0: int = WorldWaterRec._canon(F, int(sources[k][0]))
			if not out.has(s0):
				out[s0] = [float(sources[k][1]), 0.0]
				from[s0] = _dir(s0)
				queue.append(s0)
			k += 1
		var far: float = reach - (WorldWaterRec.shortBy(F) if WorldWaterRec.floodShort else 0.0)   # (tests only: the control)
		var n: int = 0
		while n < CH:
			if head >= queue.size():
				return _settleStep()
			var cur: int = queue[head]
			head += 1
			n += 1
			var src: Array = from[cur]
			var level_: float = float(out[cur][0])
			for ni in WorldWaterRec._nb4(F, cur):
				var p: Array = _dir(ni)
				var dx: float = p[0] - src[0]
				var dy: float = p[1] - src[1]
				var dz: float = p[2] - src[2]
				var dist: float = sqrt(dx * dx + dy * dy + dz * dz) * R
				if dist > far:
					continue
				if out.has(ni):
					if float(out[ni][1]) <= dist + 0.5:
						continue
					out[ni] = [level_, dist]
				else:
					out[ni] = [level_, dist]
				from[ni] = src
				queue.append(ni)
		return false

	func step() -> bool:
		var from_: int = Time.get_ticks_usec()   # det-ok: a clock for a check's cost line, never read by the match
		var done: bool = _flood()
		WorldWaterRec.bandUs += Time.get_ticks_usec() - from_   # det-ok: a clock for a check's cost line, never read by the match
		if done and WorldWaterRec.bandAudit:
			_audit()
		return done

	## Tests only: every node's distance against the true nearest source, and nodes inside the reach that the flood never took.
	func _audit() -> void:
		var at_: Array = sources.map(func(e): return _dir(WorldWaterRec._canon(F, int(e[0]))))
		var near := func(idx: int) -> float:
			var p: Array = _dir(idx)
			var best: float = 1.0e18
			for a in at_:
				var dx: float = p[0] - a[0]
				var dy: float = p[1] - a[1]
				var dz: float = p[2] - a[2]
				best = minf(best, dx * dx + dy * dy + dz * dz)
			return sqrt(best) * R
		var missed: Dictionary = {}
		for idx in out.keys():
			WorldWaterRec.bandOver = maxf(WorldWaterRec.bandOver, float(out[idx][1]) - near.call(idx))
			for ni in WorldWaterRec._nb4(F, idx):
				if not out.has(ni) and not missed.has(ni) and near.call(ni) <= reach:
					missed[ni] = true
		WorldWaterRec.bandMissing += missed.size()

	## After the front: every node's distance to the nearest of the water's shore nodes, looked for in the boxes within the distance it already has, then any node
	## within reach the front never took. Exact, and the same whatever order the front ran in.
	func _settleStep() -> bool:
		if at_k < 0:
			var wet: Dictionary = {}
			for e in sources:
				wet[WorldWaterRec._canon(F, int(e[0]))] = true
			for w in wet:
				for ni in WorldWaterRec._nb4(F, w):
					if not wet.has(ni):
						var a: Array = _dir(w)
						var b := _box(a)
						if not boxes.has(b):
							boxes[b] = []
						boxes[b].append(a)
						break
			order = out.keys()
			at_k = 0
			return false
		var n: int = 0
		while n < CH:
			if at_k >= order.size():
				return true
			var cur: int = order[at_k]
			at_k += 1
			n += 1
			var d: float = float(out[cur][1])
			if d > 0.0:
				out[cur] = [out[cur][0], _nearest(_dir(cur), d)]
			for ni in WorldWaterRec._nb4(F, cur):
				if out.has(ni) or turned.has(ni):
					continue
				var dn: float = _nearest(_dir(ni), reach + 1.0)
				if dn <= reach - (WorldWaterRec.shortBy(F) if WorldWaterRec.floodShort else 0.0):
					out[ni] = [out[cur][0], dn]
					order.append(ni)
				else:
					turned[ni] = true
		return false

	func _box(a: Array) -> Vector3i:
		return Vector3i(floori(a[0] * R / BOX), floori(a[1] * R / BOX), floori(a[2] * R / BOX))

	## The distance to the nearest shore node, or `within` when none is nearer.
	func _nearest(p: Array, within: float) -> float:
		var w: float = within / R
		var best: float = w * w
		var lo := _box([p[0] - w, p[1] - w, p[2] - w])
		var hi := _box([p[0] + w, p[1] + w, p[2] + w])
		for i in range(lo.x, hi.x + 1):
			for j in range(lo.y, hi.y + 1):
				for l in range(lo.z, hi.z + 1):
					var near_ = boxes.get(Vector3i(i, j, l))
					if near_ == null:
						continue
					for a in near_:
						var dx: float = p[0] - a[0]
						var dy: float = p[1] - a[1]
						var dz: float = p[2] - a[2]
						best = minf(best, dx * dx + dy * dy + dz * dz)
		return sqrt(best) * R

	func _flood() -> bool:
		var n: int = 0
		if not WorldWaterRec.floodOneByOne:
			return _front()
		while n < CH:
			if head >= queue.size():
				if k >= sources.size():
					return true
				var idx: int = WorldWaterRec._canon(F, int(sources[k][0]))
				lvl = float(sources[k][1])
				k += 1
				if out.has(idx):
					if float(out[idx][1]) <= 0.0:
						continue
					out[idx][1] = 0.0
				else:
					out[idx] = [lvl, 0.0]
				at = _dir(idx)
				queue = [idx]
				head = 0
			var cur: int = queue[head]
			head += 1
			n += 1
			for ni in WorldWaterRec._nb4(F, cur):
				var p: Array = _dir(ni)
				var dx: float = p[0] - at[0]
				var dy: float = p[1] - at[1]
				var dz: float = p[2] - at[2]
				var dist: float = sqrt(dx * dx + dy * dy + dz * dz) * R
				if dist > reach:
					continue
				if out.has(ni):
					if float(out[ni][1]) <= dist + 0.5:
						continue
					out[ni][1] = dist
				else:
					out[ni] = [lvl, dist]
				queue.append(ni)
		return false


## The other numbers of a node on an edge of the cube's faces: a point on an edge has one index on each face it touches (face, i, j), and a reader looks a cell's corners up by the face the point is on. The twins hold the same direction
## (to half a unit); none for a node inside its face. Found by stepping out of the face from the node and asking which face and node that lands on.
static func _twins(F: WorldField.Field, idx: int) -> Array:
	var s2: int = F.side * F.side
	var f: int = idx / s2
	var rem: int = idx - f * s2
	var j: int = rem / F.side
	var i: int = rem - j * F.side
	var out: Array = []
	if i > 0 and i < F.N and j > 0 and j < F.N:
		return out
	var d0: Array = WorldField.dirOf(f, i, j, F.N)
	for dd in [[-1, 0], [1, 0], [0, -1], [0, 1], [-1, -1], [1, 1], [-1, 1], [1, -1]]:
		var ii: int = i + int(dd[0])
		var jj: int = j + int(dd[1])
		if ii >= 0 and ii <= F.N and jj >= 0 and jj <= F.N:
			continue   # still on this face
		var p: Array = WorldField.dirOf(f, ii, jj, F.N)
		var qx: float = d0[0] + 0.01 * (p[0] - d0[0])
		var qy: float = d0[1] + 0.01 * (p[1] - d0[1])
		var qz: float = d0[2] + 0.01 * (p[2] - d0[2])
		var ln: float = sqrt(qx * qx + qy * qy + qz * qz)
		WorldField._locate(qx / ln, qy / ln, qz / ln, F.N)
		var g: int = WorldField._lf
		if g == f:
			continue
		var i2: int = clampi(int(round(WorldField._la)), 0, F.N)
		var j2: int = clampi(int(round(WorldField._lb)), 0, F.N)
		var d2: Array = WorldField.dirOf(g, i2, j2, F.N)
		var dx: float = (d2[0] - d0[0]) * _R()
		var dy: float = (d2[1] - d0[1]) * _R()
		var dz: float = (d2[2] - d0[2]) * _R()
		if dx * dx + dy * dy + dz * dz > 0.25:
			continue
		# the twin is filled where it is found: the flood and the dig read its height by number (F.h), and a node nothing had read yet is blank (the first match a process laid had other lakes than every later one)
		var tw: int = g * s2 + j2 * F.side + i2
		if not twinsUnfilled:
			WorldField.ensure(F, g, i2, j2)
		twinsNamed += 1
		if F.b[tw] == WorldField.UNKNOWN:
			twinsBlank += 1
		if not out.has(tw):
			out.append(tw)
	return out


static var twinsNamed: int = 0   # tests only: twins found, and how many of them were handed on still blank (lake_first_build_check)
static var twinsBlank: int = 0
static var floodOneByOne: bool = false   # tests only: the band flood as it was, one source at a time (lake_front_check)
static var bandUs: int = 0           # tests only: time in the band floods, and what their audit found
static var bandAudit: bool = false
static var bandOver: float = 0.0
static var bandMissing: int = 0
static var floodShort: bool = false      # tests only: the one front stops a node early (lake_front_check's control)


static func shortBy(F: WorldField.Field) -> float:
	return float(SimConst.PLANET_NC) * SimConst.COL / 4.0 / float(F.N)


static var twinsUnfilled: bool = false   # tests only: a twin node is named but not read from the field, as before (lake_first_build_check --negative-control)
static var _twinMemo: Dictionary = {}   # node -> its twins (the nodes of the same point on the next face of the cube). Finding a twin also reads it into the field, so the memo must never outlive that field: cleared as each lake begins and when the field is another one
static var _twinFor: int = 0            # the field the memo was filled from (its instance id)
static var twinMemoKept: bool = false   # tests only: the memo outlives its lake and its field, as before (lake_twice_check --keep-memo)
static var planStale: bool = false      # tests only: the ring's list of lakes is not told what became of them (lake_twice_check --stale-plan)


static func _twinsOf(F: WorldField.Field, idx: int) -> Array:
	if F.get_instance_id() != _twinFor and not twinMemoKept:
		_twinMemo.clear()
		_twinFor = F.get_instance_id()
	if _twinMemo.has(idx):
		return _twinMemo[idx]
	var tw: Array = _twins(F, idx)
	_twinMemo[idx] = tw
	return tw


## The one number of a node: the lowest of its own and its twins' (a node inside a face is its own).
static func _canon(F: WorldField.Field, idx: int) -> int:
	var c: int = idx
	for t in _twinsOf(F, idx):
		c = mini(c, int(t))
	return c


## The dig's graph is on canonical nodes, so a point on an edge of the cube's faces is one node whichever face a neighbour reaches it from (two numbers had two independent depths and a step between them).
static func _nb4(F: WorldField.Field, idx: int) -> Array:
	var s2: int = F.side * F.side
	var f: int = idx / s2
	var rem: int = idx - f * s2
	var j: int = rem / F.side
	var i: int = rem - j * F.side
	return [_canon(F, _nodeAcross(F, f, i - 1, j)), _canon(F, _nodeAcross(F, f, i + 1, j)), _canon(F, _nodeAcross(F, f, i, j - 1)), _canon(F, _nodeAcross(F, f, i, j + 1)), _canon(F, _nodeAcross(F, f, i + 1, j - 1)), _canon(F, _nodeAcross(F, f, i - 1, j + 1))]


## The nodes the old flood reaches at the plan's level: joined to the seed, ground under it, inside the bound, not held by an earlier lake (capped at MAX_NODES).
static func _footprint(F: WorldField.Field, best: int, planLevel: float, q: Array, maxr: float, claimed: Dictionary) -> Dictionary:
	return FootJob.new(F, best, planLevel, q, maxr, claimed).finish()


## The priority flood of the spill on the given ground (g: node -> height where it is not the field's). {"level", "members": {node: true} under it}.
static func _spillFlood(F: WorldField.Field, best: int, level: float, q: Array, maxr: float, claimed: Dictionary, g: Dictionary) -> Dictionary:
	return FloodJob.new(F, best, level, q, maxr, claimed, g).finish()


## The dug lake, or {} where it is not dug: {"level", "nodes" (the water), "dug" (node -> floor), "area" (water nodes), "planned" (footprint nodes)}.
## The level is the lake's spill level (level0). The ground the bowl may take: inside the footprint, joined to the seed, at most maxD over the level, and not the ground beyond a pass: a node whose natural ground is under
## the level and which the natural flood did not reach (X: the lower ground the water would run to) is never dug, and neither is a node that touches one (the rim: it keeps its height, so the level holds). Digging the
## rim down is what made the level crawl down a valley's exit; with it kept, a lake on a slope is a pit above its rim, and a hollow is the hollow, deepened.
static func _digLake(F: WorldField.Field, q: Array, maxr: float, best: int, planLevel: float, level0: float, claimed: Dictionary, cfg: Dictionary) -> Dictionary:
	return DigJob.new(F, q, maxr, best, planLevel, level0, claimed, cfg).finish()


## ===================================================================== lakes
## Whether a lake's level is held to what the land holds in 2D (field.json plans.lakeSpill; off: the ring plan's level, flooded 2D out to a distance, as before). The ring's plan reads a valley on one line and its level is that
## line's rim; in 2D the basin may open sideways below it, and the flood used to stop at a distance, so the water met dry land far above its shore (a slab of water over a hillside, up to 2,900 units). With it on the level is the
## lower of the plan's and the spill (the lowest pass out of the basin: out of its bound, into a lake planned before it, or down to the sea), and the water is the nodes the flood reaches below that.
static func spillOn() -> bool:
	if spillOverride >= 0:
		return spillOverride == 1
	return bool(WorldField.data().get("plans", {}).get("lakeSpill", false))


## A lake record from a ring lake entry [first column, last column, level, width]: the seed is the lowest of its columns' points; the flood runs on the field's canonical nodes from the seed's cell.
## `claimed` is shared by the lakes of one plan, planned from the lowest level up: nodes a lake holds are not entered by the next.
static func lakeOf(P: WorldPlanet.Planet, F: WorldField.Field, circ: Dictionary, lk: Array, base: PackedFloat32Array, id: int, claimed: Dictionary = {}) -> Dictionary:
	return LakeJob.new(P, F, circ, lk, base, id, claimed).finish()


## The ground of a point under a dug lake's bowl (units): the field's `h` less what the dug nodes of its cell take off, each by its weight in the cell and its own depth under h (a convex mix of the ground and the floors, so
## never under the lowest floor, and the ground where no corner is dug).
static func dugGround(F: WorldField.Field, rec: Dictionary, qx: float, qy: float, qz: float, h: float) -> float:
	WorldField._locate(qx, qy, qz, F.N)
	var fa: float = WorldField._la
	var fb: float = WorldField._lb
	var i: int = clampi(int(fa), 0, F.N - 1)
	var j: int = clampi(int(fb), 0, F.N - 1)
	var u: float = clampf(fa - float(i), 0.0, 1.0)
	var v: float = clampf(fb - float(j), 0.0, 1.0)
	var dug: Dictionary = rec.dug
	var base: int = WorldField._lf * F.side * F.side
	var take: float = 0.0
	var hit: bool = false
	for k in range(4):
		var di: int = k & 1
		var dj: int = k >> 1
		var fl = dug.get(base + (j + dj) * F.side + (i + di))
		if fl == null:
			continue
		hit = true
		var w: float = (u if di == 1 else 1.0 - u) * (v if dj == 1 else 1.0 - v)
		if h > float(fl):
			take += w * (h - float(fl))
	return h - take if hit else h


## The depth of a lake record's water at a point whose ground is h (units; 0 when the lake does not hold the point).
static func lakeDepth(F: WorldField.Field, rec: Dictionary, qx: float, qy: float, qz: float, h: float) -> float:
	if h >= float(rec.level):
		return 0.0
	WorldField._locate(qx, qy, qz, F.N)
	var i: int = clampi(int(WorldField._la), 0, F.N - 1)
	var j: int = clampi(int(WorldField._lb), 0, F.N - 1)
	var s2: int = F.side * F.side
	var nodes: Dictionary = rec.nodes
	if bool(rec.get("tight", false)):
		return _spillDepth(F, rec, WorldField._lf, i, j, WorldField._la - float(i), WorldField._lb - float(j), h)
	# the cell's four corners and the ring of nodes round them: a gorge narrower than a cell, or a shore cell whose exact ground dips under the level between nodes above it, is still the lake's
	var tight: bool = bool(rec.get("tight", false))   # a spill lake: only a cell with a corner under the water (the flood closed round it, so past it no ground stands under the level that the water could not reach)
	for dj in (range(0, 2) if tight else range(-1, 3)):
		for di in (range(0, 2) if tight else range(-1, 3)):
			var ii: int = i + di
			var jj: int = j + dj
			if ii < 0 or jj < 0 or ii > F.N or jj > F.N:
				continue
			if nodes.has(WorldField._lf * s2 + jj * F.side + ii):
				return float(rec.level) - h
	return 0.0


## How much a spill lake raises the ground at a point (GB-011): in a cell with a corner under its water, ground under both the cell's own two triangles and the level is brought up to the lower of the two. The cell's
## corners say what the water can reach; a crease read between them at 32 units could dip far under it and either held water in a gully the flood never closed (a face in the air) or showed dry ground below the
## surface. `hn` is the field's own ground there, before the craters, so a crater dug at a shore stays dug. 0 outside the lake's cells.
static func shoreFill(F: WorldField.Field, rec: Dictionary, qx: float, qy: float, qz: float, hn: float) -> float:
	if hn >= float(rec.level):
		return 0.0
	WorldField._locate(qx, qy, qz, F.N)
	var face: int = WorldField._lf
	var fa: float = WorldField._la
	var fb: float = WorldField._lb
	var i: int = clampi(int(fa), 0, F.N - 1)
	var j: int = clampi(int(fb), 0, F.N - 1)
	var canon: float = _canonGround(F, rec, face, i, j, fa - float(i), fb - float(j))
	if is_inf(canon):
		return 0.0
	var own: float = dugGround(F, rec, qx, qy, qz, hn) if rec.has("dug") else hn
	return maxf(0.0, minf(canon, float(rec.level)) - own)


## Whether the point's cell has a corner spill lake rec holds: off one, shoreFill is 0 whatever the ground (_canonGround is INF), so a caller needn't read the planet's height for it.
## The cell is shoreFill's own (the same locate and the same four nodes).
static func shoreCell(F: WorldField.Field, rec: Dictionary, qx: float, qy: float, qz: float) -> bool:
	WorldField._locate(qx, qy, qz, F.N)
	var i: int = clampi(int(WorldField._la), 0, F.N - 1)
	var j: int = clampi(int(WorldField._lb), 0, F.N - 1)
	var nodes: Dictionary = rec.nodes
	var k00: int = WorldField._lf * F.side * F.side + j * F.side + i
	return nodes.has(k00) or nodes.has(k00 + 1) or nodes.has(k00 + F.side) or nodes.has(k00 + F.side + 1)


## The ground of a spill lake's cell at (u, v) as its four corners make it (the two triangles, a dug node at its floor), or INF for a cell with no corner the lake holds.
static func _canonGround(F: WorldField.Field, rec: Dictionary, face: int, i: int, j: int, u: float, v: float) -> float:
	var nodes: Dictionary = rec.nodes
	var dug: Dictionary = rec.get("dug", {})
	var s2: int = F.side * F.side
	var k00: int = face * s2 + j * F.side + i
	var k10: int = k00 + 1
	var k01: int = k00 + F.side
	var k11: int = k01 + 1
	if not (nodes.has(k00) or nodes.has(k10) or nodes.has(k01) or nodes.has(k11)):
		return INF
	var g00: float = float(dug[k00]) if dug.has(k00) else F.h[WorldField.ensure(F, face, i, j)]
	var g10: float = float(dug[k10]) if dug.has(k10) else F.h[WorldField.ensure(F, face, i + 1, j)]
	var g01: float = float(dug[k01]) if dug.has(k01) else F.h[WorldField.ensure(F, face, i, j + 1)]
	var g11: float = float(dug[k11]) if dug.has(k11) else F.h[WorldField.ensure(F, face, i + 1, j + 1)]
	return g00 + (g10 - g00) * u + (g01 - g00) * v if u + v <= 1.0 else g11 + (g01 - g11) * (1.0 - u) + (g10 - g11) * (1.0 - v)


## A spill lake's water at (u, v) of cell (i, j) of a face: only where the cell has a corner under the water, and where the cell's own ground (its corners as two triangles, a dug node at its floor) is under the
## level. The ground itself is already filled up to that (shoreFill), so the surface lies flat at the level; SHORE_K only shallows a crater dug at a shore, so no dig ever stands water over dry ground beside it.
static func _spillDepth(F: WorldField.Field, rec: Dictionary, face: int, i: int, j: int, u: float, v: float, h: float) -> float:
	var level: float = float(rec.level)
	var canon: float = _canonGround(F, rec, face, i, j, u, v)
	if canon >= level:
		return 0.0
	return minf(level - h, SHORE_K * (level - canon))


## ===================================================================== no building under a lake
static var drainOverride: int = -1   # tests only: 0 never draws a lake down (lake_pool_check's negative control); -1 as the data says (with plans.lakeSpill)


## No building stands under a lake (GB-011). The lakes are planned before the places are laid, and the trim of plan.gd (lakeMax) reaches only the places laid on the planet, so once the buildings and their pads are in
## the records, every spill lake that holds water over one (anywhere on its footprint: w along the match's line, d across it; the centre, the ends, the corners and half way along) is drawn down to that ground. Lowering a spill lake only takes water away (it stays closed), so one
## pass is enough. Returns how many lakes were drawn down. Nothing with plans.lakeSpill off.
static func drainUnder(S, P: WorldPlanet.Planet, buildings: Array, dirs: Array, line: Array = []) -> int:
	if not drainOn():
		return 0
	var drawn: Dictionary = {}
	drainStep(S, P, buildings, dirs, 0, mini(buildings.size(), dirs.size()), drawn, line)
	return drawn.size()


## Whether the drain is on (plans.lakeSpill, and not a test's override).
static func drainOn() -> bool:
	return spillOn() and drainOverride != 0


## drainUnder's loop over buildings k0 to k1 (exclusive), `drawn` the lakes drawn down so far (by id): the stepped start reads a chunk of buildings a step, the whole function all of them at once.
static func drainStep(S, P: WorldPlanet.Planet, buildings: Array, dirs: Array, k0: int, k1: int, drawn: Dictionary, line: Array = []) -> void:   # line: the normal of the match's line, [] with none
	var R: float = _R()
	var F: WorldField.Field = WorldField.of(P)
	for k in range(k0, k1):
		var q: Array = dirs[k]
		var half: float = 0.5 * float(buildings[k].w)
		var deep: float = 0.5 * float(buildings[k].d)
		var up: Array = [0.0, 0.0, 1.0] if absf(q[2]) < 0.9 else [1.0, 0.0, 0.0]
		var ex: float = q[1] * up[2] - q[2] * up[1]
		var ey: float = q[2] * up[0] - q[0] * up[2]
		var ez: float = q[0] * up[1] - q[1] * up[0]
		var el: float = sqrt(ex * ex + ey * ey + ez * ez)
		ex /= el
		ey /= el
		ez /= el
		if not line.is_empty():   # the footprint lies along the match's line, as the building is drawn and met
			var ax: float = line[1] * q[2] - line[2] * q[1]
			var ay: float = line[2] * q[0] - line[0] * q[2]
			var az: float = line[0] * q[1] - line[1] * q[0]
			var al: float = sqrt(ax * ax + ay * ay + az * az)
			if al >= 1.0e-9:
				ex = ax / al
				ey = ay / al
				ez = az / al
		var fx: float = q[1] * ez - q[2] * ey
		var fy: float = q[2] * ex - q[0] * ez
		var fz: float = q[0] * ey - q[1] * ex
		for off in [[0.0, 0.0], [1.0, 0.0], [-1.0, 0.0], [0.0, 1.0], [0.0, -1.0], [1.0, 1.0], [1.0, -1.0], [-1.0, 1.0], [-1.0, -1.0], [0.5, 0.0], [-0.5, 0.0]]:
			var a: float = float(off[0]) * half / R
			var b: float = float(off[1]) * deep / R
			var px: float = q[0] + ex * a + fx * b
			var py: float = q[1] + ey * a + fy * b
			var pz: float = q[2] + ez * a + fz * b
			var pl: float = sqrt(px * px + py * py + pz * pz)
			px /= pl
			py /= pl
			pz /= pl
			var reach: Array = near(S, px, py, pz)
			var lake: bool = false
			for rec in reach:
				if rec.k == "lake":
					lake = true
			if not lake:
				continue
			var h: float = WorldField.applyRecords(S, px, py, pz, WorldField.height(P, px, py, pz), P)
			for rec in reach:
				if rec.k == "lake" and lakeDepth(F, rec, px, py, pz, h) > 0.0:
					rec.level = h
					drawn[int(rec.id)] = true


## ===================================================================== rivers
## The drainage segments within BAND of the ring as river records (rivers.json on; none otherwise). Each segment is a cell centre to its receiver, above the sea and with at least the river threshold of flow.
static func riversNear(P: WorldPlanet.Planet, circ: Dictionary) -> Array:
	var out: Array = []
	if not WorldRivers.enabled():
		return out
	if WorldRivers.majorOn(P):   # the big rivers, whole: they are few, and the line turns
		return majorRecords(P)
	var F: WorldRivers.Flow = WorldRivers.flowOf(P)
	if F == null or P.grid == null:
		return out
	var R: float = _R()
	var G: WorldClimate.Grid = P.grid
	for i in range(F.w * F.h):
		var rc: int = F.recv[i]
		if rc < 0 or G.ht[i] < 0.0 or F.flow[i] < WorldRivers.K_RIVER:
			continue
		var mx: float = F.px[i] + F.px[rc]
		var my: float = F.py[i] + F.py[rc]
		var mz: float = F.pz[i] + F.pz[rc]
		var ml: float = sqrt(mx * mx + my * my + mz * mz)
		if ml < 1.0e-9:
			continue
		mx /= ml
		my /= ml
		mz /= ml
		if absf(WorldPlanet.lateral(P, circ, mx, my, mz)) > BAND:
			continue
		var dx: float = (F.px[i] - F.px[rc]) * R
		var dy: float = (F.py[i] - F.py[rc]) * R
		var dz: float = (F.pz[i] - F.pz[rc]) * R
		var half: float = 0.5 * sqrt(dx * dx + dy * dy + dz * dz)
		var wcols: int = clampi(int(round(WorldRivers.K_W0 + WorldRivers.K_W1 * sqrt(float(F.flow[i]) / WorldRivers.K_REF))), WorldRivers.K_MIN_COLS, WorldRivers.K_MAX_COLS)
		out.append({"k": "river", "c": [mx, my, mz], "r": half + 0.5 * float(wcols) * SimConst.COL, "a": [F.px[i], F.py[i], F.pz[i]], "b": [F.px[rc], F.py[rc], F.pz[rc]], "flow": float(F.flow[i]), "w": float(wcols) * SimConst.COL})
	return out


const CREST: float = 96.0
const BLEND: float = 128.0

## The big rivers as records, one a section of a course (WorldRivers.majorsOf), planet-wide: the axis ends "a" and "b" with the water's level, width, depth and cut slope at each. "maj" marks them: the point of a
## record nearest the middle of its channel shapes the ground (majorPick, majorShape), and the level is the course's own, never read from the ground.
static func majorRecords(P: WorldPlanet.Planet) -> Array:
	var courses: Array = WorldRivers.majorsOf(P)
	if P.majorRecs != null and is_same(P.majorRecsOf, courses):   # made once a planet: the start search asks a line at a time. Nothing writes into a record
		return P.majorRecs.duplicate()
	var out: Array = []
	var R: float = _R()
	var pieces: int = int(WorldRivers.data().major.bendPieces)
	for r in courses:
		var xyz: PackedFloat64Array = r.xyz
		var last: int = r.level.size() - 1
		for k in range(last):
			# a section that turns is laid as short pieces on a curve through the same points, so a bend is round; a straight one stays one piece
			var parts: int = pieces if _bends(xyz, k, last) or _bends(xyz, k + 1, last) else 1
			var from: Array = [xyz[3 * k], xyz[3 * k + 1], xyz[3 * k + 2]]
			for j in range(parts):
				var t0: float = float(j) / float(parts)
				var t1: float = float(j + 1) / float(parts)
				var to: Array = _curve(xyz, k, last, t1) if j < parts - 1 else [xyz[3 * k + 3], xyz[3 * k + 4], xyz[3 * k + 5]]
				var ax: float = from[0]
				var ay: float = from[1]
				var az: float = from[2]
				var bx: float = to[0]
				var by: float = to[1]
				var bz: float = to[2]
				from = to
				var mx: float = ax + bx
				var my: float = ay + by
				var mz: float = az + bz
				var ml: float = sqrt(mx * mx + my * my + mz * mz)
				var dx: float = (ax - bx) * R
				var dy: float = (ay - by) * R
				var dz: float = (az - bz) * R
				var wa: float = SimMathx.jlerp(float(r.w[k]), float(r.w[k + 1]), t0)
				var wb: float = SimMathx.jlerp(float(r.w[k]), float(r.w[k + 1]), t1)
				var ba: float = SimMathx.jlerp(float(r.bank[k]), float(r.bank[k + 1]), t0)
				var bb: float = SimMathx.jlerp(float(r.bank[k]), float(r.bank[k + 1]), t1)
				var da: float = SimMathx.jlerp(float(r.d[k]), float(r.d[k + 1]), t0)
				var db: float = SimMathx.jlerp(float(r.d[k]), float(r.d[k + 1]), t1)
				var w: float = maxf(wa, wb)
				var fa: float = SimMathx.jlerp(float(r.f[k]), float(r.f[k + 1]), t0)
				var fb: float = SimMathx.jlerp(float(r.f[k]), float(r.f[k + 1]), t1)
				out.append({"k": "river", "maj": true, "fa": fa, "fb": fb, "c": [mx / ml, my / ml, mz / ml], "r": 0.5 * sqrt(dx * dx + dy * dy + dz * dz) + 0.5 * w + CREST + maxf(ba, bb), "a": [ax, ay, az], "b": [bx, by, bz], "la": SimMathx.jlerp(float(r.level[k]), float(r.level[k + 1]), t0), "lb": SimMathx.jlerp(float(r.level[k]), float(r.level[k + 1]), t1), "wa": wa, "wb": wb, "da": da, "db": db, "ba": ba, "bb": bb, "w": w, "flow": db})
	P.majorRecs = out
	P.majorRecsOf = courses
	return out.duplicate()


## Does a course turn at its point k (by more than 8 degrees)? `last` is its last point.
static func _bends(xyz: PackedFloat64Array, k: int, last: int) -> bool:
	if k <= 0 or k >= last:
		return false
	var ux: float = xyz[3 * k] - xyz[3 * k - 3]
	var uy: float = xyz[3 * k + 1] - xyz[3 * k - 2]
	var uz: float = xyz[3 * k + 2] - xyz[3 * k - 1]
	var vx: float = xyz[3 * k + 3] - xyz[3 * k]
	var vy: float = xyz[3 * k + 4] - xyz[3 * k + 1]
	var vz: float = xyz[3 * k + 5] - xyz[3 * k + 2]
	var dot: float = ux * vx + uy * vy + uz * vz
	return dot < 0.99 * sqrt((ux * ux + uy * uy + uz * uz) * (vx * vx + vy * vy + vz * vz))


## The point t of the way from a course's point k to the next, on the curve through the points either side (Catmull-Rom), a unit direction.
static func _curve(xyz: PackedFloat64Array, k: int, last: int, t: float) -> Array:
	var i0: int = maxi(0, k - 1)
	var i3: int = mini(last, k + 2)
	var out: Array = [0.0, 0.0, 0.0]
	for c in range(3):
		var p0: float = xyz[3 * i0 + c]
		var p1: float = xyz[3 * k + c]
		var p2: float = xyz[3 * k + 3 + c]
		var p3: float = xyz[3 * i3 + c]
		out[c] = 0.5 * (2.0 * p1 + (p2 - p0) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t + (3.0 * p1 - p0 - 3.0 * p2 + p3) * t * t * t)
	var l: float = sqrt(out[0] * out[0] + out[1] * out[1] + out[2] * out[2])
	return [out[0] / l, out[1] / l, out[2] / l]


## A big river's record at a unit direction: [the distance past the water's edge (below zero in the channel), the distance from the axis, the level, the depth, the half width, the cut slope's width] there, or []
## beyond the slope.
static func majorAt(rec: Dictionary, qx: float, qy: float, qz: float) -> Array:   # CREST: the flat top of a raised bank, between the water's edge and its fall
	var a: Array = rec.a
	var b: Array = rec.b
	var ex: float = b[0] - a[0]
	var ey: float = b[1] - a[1]
	var ez: float = b[2] - a[2]
	var e2: float = ex * ex + ey * ey + ez * ez
	if e2 < 1.0e-18:
		return []
	var t: float = clampf(((qx - a[0]) * ex + (qy - a[1]) * ey + (qz - a[2]) * ez) / e2, 0.0, 1.0)
	var R: float = _R()
	var dx: float = (qx - (a[0] + ex * t)) * R
	var dy: float = (qy - (a[1] + ey * t)) * R
	var dz: float = (qz - (a[2] + ez * t)) * R
	var d: float = sqrt(dx * dx + dy * dy + dz * dz)
	var half: float = 0.5 * SimMathx.jlerp(float(rec.wa), float(rec.wb), t)
	var bank: float = SimMathx.jlerp(float(rec.ba), float(rec.bb), t)
	if d >= half + CREST + bank:
		return []
	return [d - half, d, SimMathx.jlerp(float(rec.la), float(rec.lb), t), SimMathx.jlerp(float(rec.da), float(rec.db), t), half, bank, SimMathx.jlerp(float(rec.fa), float(rec.fb), t)]


## One reading from the readings of the records that reach a point: the one nearest the middle of its channel, eased into any other within BLEND of it, so two sections of a course meet at a joint or a bend without
## a crease in the ground. [] for none.
static func majorBlend(hits: Array) -> Array:
	if hits.size() < 2:
		return [] if hits.is_empty() else hits[0]
	var least: float = float(hits[0][0])
	var near_: float = float(hits[0][1])   # the distance from the course itself: the nearest section's, never an average (that would bead the water's edge)
	for h in hits:
		least = minf(least, float(h[0]))
		near_ = minf(near_, float(h[1]))
	var sum: Array = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	var total: float = 0.0
	for h2 in hits:
		var w: float = 1.0 - (float(h2[0]) - least) / BLEND
		if w <= 0.0:
			continue
		w *= w
		total += w
		for k in range(2, 7):
			sum[k] += w * float(h2[k])
	for k2 in range(2, 7):
		sum[k2] /= total
	sum[1] = near_
	sum[0] = float(sum[1]) - float(sum[4])
	return sum


## The blended reading of the big-river records among `recs` at a point, or [].
static func majorPick(recs: Array, qx: float, qy: float, qz: float) -> Array:
	var hits: Array = []
	for rec in recs:
		if rec.k == "river" and rec.has("maj"):
			var hit: Array = majorAt(rec, qx, qy, qz)
			if not hit.is_empty():
				hits.append(hit)
	return majorBlend(hits)


## The channel's share of its depth at u (0 the axis, 1 the water's edge): flat in the middle, easing to the bank.
static func majorProfile(u: float, fan: float = 0.0) -> float:
	var flat: float = 0.4 * (1.0 - fan)   # a mouth's fan has less and less of a flat bed, and at 1 none: its sides are the whole width
	if u <= flat:
		return 1.0
	var s: float = clampf((u - flat) / (1.0 - flat), 0.0, 1.0)
	return 1.0 - s * s * (3.0 - 2.0 * s)


## The ground in a big river from the ground `h` there: in the channel its own bed, whatever lay there (so no point of it is dry); beside it the bank stands over the water and eases back to the ground across the
## cut slope, down into a hillside or up over a dip. At the sea (the ground under the shore's line, the level near the sea's) it only ever cuts: no bank is raised in the sea.
static func majorShape(h: float, hit: Array) -> float:
	var d: float = float(hit[1])
	var level: float = float(hit[2])
	var half: float = float(hit[4])
	var sea: bool = h < WorldWater.SHORE_WET and (level < 75.0 or float(hit[6]) > 0.0)   # (in a mouth's fan the sea's floor is the sea's whatever the river's level: nothing is raised in it)
	if d < half:
		var bed: float = level - float(hit[3]) * majorProfile(d / half, float(hit[6]))
		return minf(h, bed) if sea else bed
	if sea:
		return h
	var edge: float = level + float(WorldRivers.data().major.freeboard) * minf(1.0, (d - half) / 64.0)
	var t: float = clampf((d - half - (CREST if h < edge else 0.0)) / float(hit[5]), 0.0, 1.0)   # over a dip the bank has a flat top before it falls away
	return edge + (h - edge) * t * t * (3.0 - 2.0 * t)


## The strip's side of the big rivers, read from the same records as the field: the ground of the columns in a channel or its slopes is shaped as the field shapes it, and the wet runs are returned as lake entries
## [first column, last column, level, count, flow]. A run is split where the level moves more than 20.
static func majorStrip(P: WorldPlanet.Planet, circ: Dictionary, base: PackedFloat32Array, lakes: Array, wt := PackedFloat32Array()) -> Array:   # wt: a turned ring's weights; where it keeps the old ground (0) that ground is shaped already
	var n: int = base.size()
	var R: float = _R()
	var stf: float = circ.get("st", 1.0)
	var u: Array = circ.u
	var v: Array = circ.v
	var hits: Dictionary = {}   # column -> the readings of the records that reach it
	for rec in majorRecords(P):
		var c: Array = rec.c
		if absf(WorldPlanet.lateral(P, circ, c[0], c[1], c[2])) > float(rec.r):
			continue
		var along: float = WorldPlanet.atan2f(c[0] * v[0] + c[1] * v[1] + c[2] * v[2], c[0] * u[0] + c[1] * u[1] + c[2] * u[2])
		var mid: int = WorldPlanet.touchCol() + int(round(along * R * stf / SimConst.COL))
		var span: int = int(ceil(float(rec.r) / SimConst.COL)) + 2
		for k in range(-span, span + 1):
			var i: int = posmod(mid + k, n)
			var q: Array = WorldPlanet.columnPoint(P, circ, i)
			var hit: Array = majorAt(rec, q[0], q[1], q[2])
			if not hit.is_empty():
				if not hits.has(i):
					hits[i] = []
				hits[i].append(hit)
	var cols: Array = hits.keys()
	cols.sort()
	var out: Array = []
	var first: int = -1
	var last: int = -1
	var level: float = 0.0
	var flow: float = 0.0
	for i in cols:
		var hit: Array = majorBlend(hits[i])
		if wt.is_empty() or wt[i] > 0.0:
			base[i] = majorShape(base[i], hit)
		var lv: float = float(hit[2])
		if float(hit[0]) >= 0.0 or lv <= base[i] or lv <= 0.0:
			continue
		var inLake: bool = false
		for lk in lakes:
			if posmod(i - int(lk[0]), n) < int(lk[3]):
				inLake = true
				break
		if inLake:
			continue
		if first >= 0 and i == last + 1 and absf(lv - level) <= 20.0:
			last = i
			level = minf(level, lv)
			flow = maxf(flow, float(hit[3]))
			continue
		if first >= 0:
			out.append([first, last, level, last - first + 1, flow])
		first = i
		last = i
		level = lv
		flow = float(hit[3])
	if first >= 0:
		out.append([first, last, level, last - first + 1, flow])
	return out


## A river record's channel at a unit direction: [distance from the river's axis in units, the closest point's unit direction, the along-river unit tangent], or [] when the point is outside the record's reach.
static func _axis(rec: Dictionary, qx: float, qy: float, qz: float) -> Array:
	var a: Array = rec.a
	var b: Array = rec.b
	var ex: float = b[0] - a[0]
	var ey: float = b[1] - a[1]
	var ez: float = b[2] - a[2]
	var e2: float = ex * ex + ey * ey + ez * ez
	if e2 < 1.0e-18:
		return []
	var t: float = clampf(((qx - a[0]) * ex + (qy - a[1]) * ey + (qz - a[2]) * ez) / e2, 0.0, 1.0)
	var px: float = a[0] + ex * t
	var py: float = a[1] + ey * t
	var pz: float = a[2] + ez * t
	var pl: float = sqrt(px * px + py * py + pz * pz)
	px /= pl
	py /= pl
	pz /= pl
	var dx: float = (qx - px) * _R()
	var dy: float = (qy - py) * _R()
	var dz: float = (qz - pz) * _R()
	var el: float = sqrt(e2)
	return [sqrt(dx * dx + dy * dy + dz * dz), [px, py, pz], [ex / el, ey / el, ez / el]]


## The river's level at its axis point p with along-tangent t: the lower bank, a few columns each side across the river, less the freeboard. NAN where the banks are below WorldRivers.K_FLOOR (no river there).
static func _level(P: WorldPlanet.Planet, p: Array, t: Array) -> float:
	var nx: float = p[1] * t[2] - p[2] * t[1]
	var ny: float = p[2] * t[0] - p[0] * t[2]
	var nz: float = p[0] * t[1] - p[1] * t[0]
	var nl: float = sqrt(nx * nx + ny * ny + nz * nz)
	if nl < 1.0e-12:
		return NAN
	nx /= nl
	ny /= nl
	nz /= nl
	var s: float = float(WorldRivers.K_BANK) * SimConst.COL / _R()
	var ax: float = p[0] + nx * s
	var ay: float = p[1] + ny * s
	var az: float = p[2] + nz * s
	var al: float = sqrt(ax * ax + ay * ay + az * az)
	var bx: float = p[0] - nx * s
	var by: float = p[1] - ny * s
	var bz: float = p[2] - nz * s
	var bl: float = sqrt(bx * bx + by * by + bz * bz)
	var lv: float = minf(WorldField.height(P, ax / al, ay / al, az / al), WorldField.height(P, bx / bl, by / bl, bz / bl)) - WorldRivers.K_FREE
	return lv if lv >= WorldRivers.K_FLOOR else NAN


## The bed of a river record at a point and the level there: [bed, level] or [] outside the channel.
static func riverBed(P: WorldPlanet.Planet, rec: Dictionary, qx: float, qy: float, qz: float) -> Array:
	if rec.has("maj"):
		var hit: Array = majorAt(rec, qx, qy, qz)
		if hit.is_empty() or float(hit[0]) >= 0.0:
			return []
		return [float(hit[2]) - float(hit[3]) * majorProfile(float(hit[1]) / float(hit[4]), float(hit[6])), float(hit[2])]
	var ax: Array = _axis(rec, qx, qy, qz)
	if ax.is_empty():
		return []
	var half: float = 0.5 * float(rec.w)
	var d: float = float(ax[0])
	if d >= half:
		return []
	var level: float = _level(P, ax[1], ax[2])
	if is_nan(level):
		return []
	var u: float = d / half
	var p: float = 1.0
	if u > 0.5:
		var s: float = (u - 0.5) / 0.5
		p = 1.0 - s * s * (3.0 - 2.0 * s)
	return [level - WorldRivers.depthOf(float(rec.flow)) * p, level]


## ===================================================================== the index and the reads
static func _index(S) -> Dictionary:
	var id: int = S.get_instance_id()
	var ent: Dictionary = _ix.get(id, {})
	if ent.is_empty() or not is_same(ent.recs, S.fieldRecs) or int(ent.n) != S.fieldRecs.size():   # the records grow while a match is planned (pads after platforms): the index follows the array
		var grid: Dictionary = {}
		var big: Array = []
		var bgrid: Dictionary = {}
		var wide: Array = []        # every record past BIG: what scanBig reads
		var R: float = _R()
		for k in range(S.fieldRecs.size()):
			var rec: Dictionary = S.fieldRecs[k]
			var c: Array = rec.get("c", [])
			if c.is_empty():
				c = [rec.get("px", 0.0), rec.get("py", 0.0), rec.get("pz", 0.0)]
			var reach: float = float(rec.get("r", 0.0)) + float(rec.get("blend", 0.0))
			if reach > BIG:
				wide.append(k)
			if reach > BIG_MAX:
				big.append(k)
				continue
			if reach > BIG:
				var bx: float = c[0] * R
				var by: float = c[1] * R
				var bz: float = c[2] * R
				var far: float = (reach + float(rec.get("bs", 0.0))) * 1.05   # all it can reach, as a scan read it: a bank across the street, and the sphere's bulge off its plane
				for ix2 in range(_box2(bx - far), _box2(bx + far) + 1):
					for iy2 in range(_box2(by - far), _box2(by + far) + 1):
						for iz2 in range(_box2(bz - far), _box2(bz + far) + 1):
							var key2: int = _key(ix2, iy2, iz2)
							var lst2: PackedInt32Array = bgrid.get(key2, PackedInt32Array())
							lst2.append(k)
							bgrid[key2] = lst2
				continue
			var cx: float = c[0] * R
			var cy: float = c[1] * R
			var cz: float = c[2] * R
			for ix in range(_box(cx - reach), _box(cx + reach) + 1):
				for iy in range(_box(cy - reach), _box(cy + reach) + 1):
					for iz in range(_box(cz - reach), _box(cz + reach) + 1):
						var key: int = _key(ix, iy, iz)
						var lst: PackedInt32Array = grid.get(key, PackedInt32Array())
						lst.append(k)
						grid[key] = lst
		ent = {"recs": S.fieldRecs, "n": S.fieldRecs.size(), "grid": grid, "bgrid": bgrid, "big": big, "merged": {}, "wide": wide}
		if _ix.size() > 16:
			_ix.clear()
		_ix[id] = ent
	return ent


## The records that can reach a unit direction: the grid's box and the big ones.
static func near(S, qx: float, qy: float, qz: float) -> Array:
	if S.fieldRecs.is_empty():
		return []
	var ent: Dictionary = _index(S)
	var R: float = _R()
	var key: int = _key(_box(qx * R), _box(qy * R), _box(qz * R))
	if scanBig:
		var all := PackedInt32Array()
		if ent.grid.has(key):
			all.append_array(ent.grid[key])
		all.append_array(PackedInt32Array(ent.wide))
		all.sort()
		var was: Array = []
		for k in all:
			was.append(S.fieldRecs[k])
		return was
	var hit = ent.merged.get(key)   # the box records and the big ones, in plan order, made once a box and index: the ground is read hundreds of times a tick
	if hit != null:
		return hit
	var ids := PackedInt32Array()
	if ent.grid.has(key):
		ids.append_array(ent.grid[key])
	var key2: int = _key(_box2(qx * R), _box2(qy * R), _box2(qz * R))
	var coarse: bool = ent.bgrid.has(key2)
	if coarse:
		ids.append_array(ent.bgrid[key2])
	ids.append_array(PackedInt32Array(ent.big))
	if coarse or ent.big.size() > 0:
		ids.sort()   # the records apply in the order they were planned (a platform before the pads on it), whichever list holds them
	var out: Array = []
	for k in ids:
		out.append(S.fieldRecs[k])
	ent.merged[key] = out
	return out


## The index of the node at (i, j) of `face`, where i or j may be one past the face (-1 or N + 1): across the face's edge it is the node of the neighbouring face nearest the same direction.
static func _nodeAcross(F: WorldField.Field, face: int, i: int, j: int) -> int:
	if i >= 0 and j >= 0 and i <= F.N and j <= F.N:
		return WorldField.ensure(F, face, i, j)
	var d: Array = WorldField.dirOf(face, i, j, F.N)
	WorldField._locate(d[0], d[1], d[2], F.N)
	return WorldField.ensure(F, WorldField._lf, clampi(int(round(WorldField._la)), 0, F.N), clampi(int(round(WorldField._lb)), 0, F.N))


## Is node idx within `maxr` units of the unit direction q?
static func _within(F: WorldField.Field, idx: int, q: Array, maxr: float) -> bool:
	var s2: int = F.side * F.side
	var f: int = idx / s2
	var rem: int = idx - f * s2
	var j: int = rem / F.side
	var i: int = rem - j * F.side
	var d: Array = WorldField.dirOf(f, i, j, F.N)
	var R: float = _R()
	var dx: float = (d[0] - q[0]) * R
	var dy: float = (d[1] - q[1]) * R
	var dz: float = (d[2] - q[2]) * R
	return dx * dx + dy * dy + dz * dz <= maxr * maxr


## ===================================================================== a lake's records in steps (the stepped match start, docs/world/stepped-world.md)
## lakeOf, _digLake, _footprint and _spillFlood are each their job run to its end (a loop of a flood a chunk of nodes a step), the same statements in the same order with their locals kept in the job, so a lake's
## record is the same however it is stepped. A lake at Big is 100 to 700 ms in one piece; a step is a few milliseconds.

## The nodes the old flood reaches at the plan's level, in steps (see _footprint).
class FootJob extends RefCounted:
	const CH: int = 96   # nodes taken off the stack a step
	var F: WorldField.Field
	var best: int
	var planLevel: float
	var q: Array
	var maxr: float
	var claimed: Dictionary
	var out: Dictionary = {}
	var stack: Array = []
	var done: bool = false

	func _init(F_: WorldField.Field, best_: int, planLevel_: float, q_: Array, maxr_: float, claimed_: Dictionary) -> void:
		F = F_
		best = best_
		planLevel = planLevel_
		q = q_
		maxr = maxr_
		claimed = claimed_
		out = {best: true}
		stack = [best]

	func step() -> bool:
		if done:
			return true
		var n: int = 0
		var Fl: WorldField.Field = F   # (locals in the loop: a member read is slower than a local one, and a flood reads these for every node)
		var st: Array = stack
		var o: Dictionary = out
		var cl: Dictionary = claimed
		var qq: Array = q
		var mr: float = maxr
		var pl: float = planLevel
		while not st.is_empty() and o.size() < WorldWaterRec.MAX_NODES and n < CH:
			n += 1
			var cur: int = st.pop_back()
			for ni in WorldWaterRec._nb4(Fl, cur):
				if o.has(ni) or cl.has(ni) or not WorldWaterRec._within(Fl, ni, qq, mr):
					continue
				if float(Fl.h[ni]) < pl:
					o[ni] = true
					st.append(ni)
		done = st.is_empty() or o.size() >= WorldWaterRec.MAX_NODES
		return done

	func finish() -> Dictionary:
		while not step():
			pass
		return out


## The priority flood of the spill on the given ground (g: node -> height where it is not the field's), in steps (see _spillFlood). result: {"level", "members": {node: true} under it}.
class FloodJob extends RefCounted:
	const CH: int = 48   # nodes taken off the front of the list a step
	var F: WorldField.Field
	var best: int
	var level: float
	var q: Array
	var maxr: float
	var claimed: Dictionary
	var g: Dictionary
	var bh: float = 0.0
	var heap: Array = []
	var seen: Dictionary = {}
	var spill: float = 1.0e18
	var members: Array = []
	var running: bool = true
	var done: bool = false
	var result: Dictionary = {}

	func _init(F_: WorldField.Field, best_: int, level_: float, q_: Array, maxr_: float, claimed_: Dictionary, g_: Dictionary) -> void:
		F = F_
		best = best_
		level = level_
		q = q_
		maxr = maxr_
		claimed = claimed_
		g = g_
		bh = float(g.get(best, F.h[best]))
		heap = [[bh, best]]
		seen = {best: true}

	func step() -> bool:
		if done:
			return true
		var n: int = 0
		var Fl: WorldField.Field = F   # (locals in the loop: a member read is slower than a local one)
		var hp: Array = heap
		var sn: Dictionary = seen
		var mem: Array = members
		var gg: Dictionary = g
		var cl: Dictionary = claimed
		var qq: Array = q
		var mr: float = maxr
		var sp: float = spill
		var run: bool = running
		while run and not hp.is_empty() and n < CH:
			n += 1
			var top: Array = hp.pop_front()
			var pp: float = float(top[0])
			if pp >= minf(level, sp):
				run = false
				break
			if mem.size() >= WorldWaterRec.MAX_NODES:
				sp = minf(sp, pp)
				run = false
				break
			var cur: int = int(top[1])
			mem.append([cur, pp])
			for nj in WorldWaterRec._nb4(Fl, cur):
				if sn.has(nj):
					continue
				sn[nj] = true
				var hj: float = float(gg.get(nj, Fl.h[nj]))
				var p2: float = maxf(pp, hj)
				if cl.has(nj) or not WorldWaterRec._within(Fl, nj, qq, mr) or float(Fl.h[nj]) < WorldTerrain.TRIM_G:
					sp = minf(sp, p2)
					continue
				var lo: int = 0
				var hi: int = hp.size()
				while lo < hi:
					var mid: int = (lo + hi) / 2
					if float(hp[mid][0]) <= p2:
						lo = mid + 1
					else:
						hi = mid
				hp.insert(lo, [p2, nj])
		spill = sp
		running = run
		if running and not heap.is_empty():
			return false
		var lvl: float = maxf(minf(level, spill), bh)
		var inside: Dictionary = {}
		for mm in members:
			if float(mm[1]) < lvl:
				inside[int(mm[0])] = true
		result = {"level": lvl, "members": inside}
		done = true
		return true

	func finish() -> Dictionary:
		while not step():
			pass
		return result


## The dug lake in steps (see _digLake): result {} where it is not dug.
class DigJob extends RefCounted:
	const CH: int = 48    # nodes of a flood or a search a step
	const CI: int = 256   # items of a plain loop a step
	var F: WorldField.Field
	var q: Array
	var maxr: float
	var best: int
	var planLevel: float
	var level0: float
	var claimed: Dictionary
	var cfg: Dictionary
	var ph: int = 0
	var done: bool = false
	var result: Dictionary = {}
	var fpj = null
	var fp: Dictionary = {}
	var maxD: float = 0.0
	var slope: float = 0.0
	var minNodes: int = 0
	var L: float = 0.0
	var natj = null
	var nat: Dictionary = {}
	var C: Dictionary = {}
	var stack: Array = []
	var dug: Dictionary = {}
	var keys: Array = []
	var ki: int = 0
	var dist: Dictionary = {}
	var heap: Array = []
	var g: Dictionary = {}
	var seed: int = -1
	var sg: float = 1.0e18
	var flj = null
	var fl: Dictionary = {}
	var tg: Dictionary = {}
	var tm: Dictionary = {}

	func _init(F_: WorldField.Field, q_: Array, maxr_: float, best_: int, planLevel_: float, level0_: float, claimed_: Dictionary, cfg_: Dictionary) -> void:
		F = F_
		q = q_
		maxr = maxr_
		best = best_
		planLevel = planLevel_
		level0 = level0_
		claimed = claimed_
		cfg = cfg_

	func _end(r: Dictionary) -> bool:
		result = r
		done = true
		return true

	func finish() -> Dictionary:
		while not step():
			pass
		return result

	func step() -> bool:
		if done:
			return true
		match ph:
			0:
				if not WorldWaterRec.twinMemoKept:
					WorldWaterRec._twinMemo.clear()
				best = WorldWaterRec._canon(F, best)
				fpj = FootJob.new(F, best, planLevel, q, maxr, claimed)
				ph = 1
			1:
				if fpj.step():
					fp = fpj.out
					if fp.size() < 2:
						return _end({})
					maxD = float(cfg.get("maxDepth", 300.0))
					slope = 0.97 * float(cfg.get("slope", 0.33)) / sqrt(2.0)   # the distance below is the length of the way along the grid (4-neighbours): a diagonal covers up to 1.41 times its straight length
					minNodes = int(cfg.get("minNodes", 40))
					L = level0
					natj = FloodJob.new(F, best, L, q, maxr, claimed, {})   # the water the natural ground holds at the level
					ph = 2
			2:
				if natj.step():
					nat = natj.result.members
					# the ground the bowl may take: joined to the seed through nodes of the footprint at most maxD over the level, other than the lower ground the natural flood did not hold
					C = {best: true}
					stack = [best]
					ph = 3
			3:
				var n: int = 0
				while not stack.is_empty() and n < CH:
					n += 1
					var cur: int = stack.pop_back()
					for ni in WorldWaterRec._nb4(F, cur):
						if C.has(ni) or not fp.has(ni):
							continue
						var hn: float = float(F.h[ni])
						if hn > L + maxD or (hn < L and not nat.has(ni)):
							continue
						C[ni] = true
						stack.append(ni)
				if stack.is_empty():
					keys = C.keys()
					ki = 0
					ph = 4
			4:   # the nodes that may be cut: not the rim
				var k1: int = mini(keys.size(), ki + CI)
				while ki < k1:
					var n = keys[ki]
					ki += 1
					var rim: bool = false
					for ni in WorldWaterRec._nb4(F, n):
						if float(F.h[ni]) < L and not nat.has(ni) and not C.has(ni):
							rim = true
							break
						if float(F.h[ni]) < L and not nat.has(ni):
							rim = true
							break
					if not rim:
						dug[n] = true
				if ki >= keys.size():
					if dug.is_empty():
						WorldWaterRec.digLog.append("footprint %d, cut %d: every node is the rim: not dug" % [fp.size(), C.size()])
						return _end({})
					# the distance of each cut node from the new shore (a cut node that touches a node not cut is the shore: 0), along the grid in units (a priority search)
					keys = dug.keys()
					ki = 0
					ph = 5
			5:
				var k2: int = mini(keys.size(), ki + CI)
				while ki < k2:
					var n2 = keys[ki]
					ki += 1
					for ni in WorldWaterRec._nb4(F, n2):
						if not dug.has(ni):
							dist[n2] = 0.0
							heap.append([0.0, n2])
							break
				if ki >= keys.size():
					ph = 6
			6:
				var n3: int = 0
				while not heap.is_empty() and n3 < CH:
					n3 += 1
					var top: Array = heap.pop_front()
					var cn: int = int(top[1])
					var dn: float = float(top[0])
					if dn > float(dist[cn]):
						continue
					for ni in WorldWaterRec._nb4(F, cn):
						if not dug.has(ni):
							continue
						var nd2: float = dn + WorldWaterRec._edgeLen(F, cn, ni)
						if not dist.has(ni) or nd2 < float(dist[ni]):
							dist[ni] = nd2
							var lo: int = 0
							var hi: int = heap.size()
							while lo < hi:
								var mid: int = (lo + hi) / 2
								if float(heap[mid][0]) <= nd2:
									lo = mid + 1
								else:
									hi = mid
							heap.insert(lo, [nd2, ni])
				if heap.is_empty():
					keys = dug.keys()
					ki = 0
					ph = 7
			7:
				var k3: int = mini(keys.size(), ki + CI)
				while ki < k3:
					var n4 = keys[ki]
					ki += 1
					var gd: float = L - minf(maxD, slope * float(dist.get(n4, 0.0)))
					var gn: float = minf(gd, float(F.h[n4]))
					if gd < float(F.h[n4]):
						g[n4] = gd
					if gn < sg:
						sg = gn
						seed = n4
				if ki >= keys.size():
					if seed < 0 or sg >= L:
						WorldWaterRec.digLog.append("footprint %d, cut %d, dug %d: nothing under the level: not dug" % [fp.size(), C.size(), dug.size()])
						return _end({})
					flj = FloodJob.new(F, seed, L, q, maxr, claimed, g)
					ph = 8
			8:
				if flj.step():
					fl = flj.result
					var L2: float = float(fl.level)
					var share: float = float(fl.members.size()) / float(fp.size())
					WorldWaterRec.digLog.append("footprint %d, cut %d, dug %d (rim %d), water %d (%.2f of the footprint), level %.1f (plan %.1f)%s%s" % [fp.size(), C.size(), g.size(), C.size() - dug.size(), fl.members.size(), share, L, planLevel, "" if L2 >= L - 0.001 else ", still leaks to %.1f" % L2, "" if fl.members.size() >= minNodes else ", under minNodes"])   # det-ok: a log for the tools (digLog), never read by the sim or hashed
					if L2 < L - 0.001 or fl.members.size() < minNodes:
						return _end({})
					if WorldWaterRec.digNoTwins:
						return _end({"level": L, "nodes": fl.members, "dug": g, "area": fl.members.size(), "planned": fp.size()})
					# a node on an edge of the cube is stored under its twin on the next face too (the water's nodes and the dug floors): a reader looks a cell's corners up by the face the point is on
					keys = g.keys()
					ki = 0
					ph = 9
			9:
				var k4: int = mini(keys.size(), ki + CI)
				while ki < k4:
					var n5 = keys[ki]
					ki += 1
					for t in WorldWaterRec._twinsOf(F, int(n5)):
						tg[t] = g[n5]
				if ki >= keys.size():
					for t in tg:
						g[t] = tg[t]
					keys = fl.members.keys()
					ki = 0
					ph = 10
			10:
				var k5: int = mini(keys.size(), ki + CI)
				while ki < k5:
					var n6 = keys[ki]
					ki += 1
					for t in WorldWaterRec._twinsOf(F, int(n6)):
						tm[t] = true
				if ki >= keys.size():
					for t in tm:
						fl.members[t] = true
					WorldWaterRec.digEdgeAliases += tg.size()
					return _end({"level": L, "nodes": fl.members, "dug": g, "area": fl.members.size(), "planned": fp.size()})
		return done


## One lake's record in steps (see lakeOf): result is the record.
class LakeJob extends RefCounted:
	const CH: int = 48    # nodes of a flood a step
	const CI: int = 256   # items of a plain loop a step
	var P: WorldPlanet.Planet
	var F: WorldField.Field
	var circ: Dictionary
	var lk: Array
	var base: PackedFloat32Array
	var id: int
	var claimed: Dictionary
	var ph: int = 0
	var done: bool = false
	var result: Dictionary = {}
	var nc: int = 0
	var first: int = 0
	var w: int = 0
	var level: float = 0.0
	var planLevel: float = 0.0
	var m: int = 0
	var bm: float = 1.0e18
	var q: Array = []
	var face: int = 0
	var ci: int = 0
	var cj: int = 0
	var nodes: Dictionary = {}
	var maxr: float = 0.0
	var s2: int = 0
	var best: int = -1
	var bh: float = 1.0e18
	var heap: Array = []
	var seen2: Dictionary = {}
	var spill: float = 1.0e18
	var members: Array = []
	var lastp: float = 0.0
	var running: bool = true
	var stack: Array = []
	var seen: Dictionary = {}
	var dug: Dictionary = {}
	var dcfg: Dictionary = {}
	var dj = null
	var R: float = 0.0
	var far2: float = 0.0
	var keys: Array = []
	var ki: int = 0
	var bank: Dictionary = {}       # bankCfg(), or {}
	var bandJ = null                # a BandJob, while one runs
	var held: Dictionary = {}       # node -> the level no later lake's shore is cut under (the banks of the lakes planned before), the plan's own
	var L0: float = 0.0             # the level the flood and the dig gave: the lake before the bank rule
	var fall: float = 0.0           # how far the bank rule brought it down: the bed comes down by the same
	var band: Dictionary = {}       # the ground round the water (BandJob), held at this lake's level once it stands
	var cut: Dictionary = {}        # the shore's cut ground (node -> height): goes into the record's dug, never claimed
	var outcome: String = ""        # kept, lowered or none ("" with the rule off or no lake at the spill)
	var steep: float = 0.0          # the steepest shore the lowering made here, rise over run (tools)

	func _init(P_: WorldPlanet.Planet, F_: WorldField.Field, circ_: Dictionary, lk_: Array, base_: PackedFloat32Array, id_: int, claimed_: Dictionary, held_: Dictionary = {}) -> void:
		P = P_
		F = F_
		circ = circ_
		lk = lk_
		base = base_
		id = id_
		claimed = claimed_
		held = held_

	func finish() -> Dictionary:
		while not step():
			pass
		return result

	func step() -> bool:
		if done:
			return true
		match ph:
			0:
				_setup()
			1:
				_spillStep()
			2:
				_stackStep()
			3:
				_digStart()
			4:
				if dj.step():
					var dg: Dictionary = dj.result
					dj = null
					dug = {}
					if not dg.is_empty():
						level = float(dg.level)
						var keep: Dictionary = {}
						for k2 in dg.nodes:
							keep[k2] = true
						nodes = keep
						dug = dg.dug
					_afterDig()
			5:
				_far()
			6:
				if bandJ.step():
					_lower()
			7:
				if bandJ.step():
					_shore()
		return done

	func _edge() -> float:
		return WorldWaterRec._edgeLen(F, best, int(WorldWaterRec._nb4(F, best)[0]))

	func _dirNode(n: int) -> Array:
		var s2n: int = F.side * F.side
		var f: int = n / s2n
		var rem: int = n - f * s2n
		var j: int = rem / F.side
		return WorldField.dirOf(f, rem - j * F.side, j, F.N)

	func _from() -> Array:
		return nodes.keys().map(func(n): return [n, -1.0e18])

	## The lake as the dig leaves it is the one the bank rule starts from: look at the ground round its water.
	func _afterDig() -> void:
		if bank.is_empty():
			_claim()
		else:
			L0 = level
			bandJ = BandJob.new(F, _from(), float(bank.bandBh) * WorldTerrain.BH + _edge())   # a node's spacing more: the waterline lies up to that far outside the outermost water node
			ph = 6

	## The level comes down to what the ground round the water holds, and the bed comes down with it.
	func _lower() -> void:
		var skip: Dictionary = claimed.duplicate()
		skip.merge(WorldWaterRec.canonSet(F, nodes))
		skip.merge(WorldWaterRec.canonSet(F, dug))
		var to: float = WorldWaterRec.bankTop(F, level, bandJ.out, {}, skip, float(bank.underBh) * WorldTerrain.BH)
		band = bandJ.out
		bandJ = null
		if to >= L0 - 0.5:
			outcome = "kept"
			_holdBank()
			_claim()
			return
		fall = L0 - to
		level = to
		if level <= WorldWater.SEA_LEVEL + 1.0:
			_letGo("its way out is at the sea")
			return
		var bed: Dictionary = {}
		for n in nodes:
			bed[n] = float(dug.get(n, F.h[n])) - fall
		dug.merge(bed, true)
		bandJ = BandJob.new(F, _from(), fall / float(bank.shoreSlope) + 2.0 * _edge())
		ph = 7

	## The shore comes down with the water: the whole fall at the first dry node, less further off, nothing at fall / shoreSlope; never under the new level, nor under an earlier lake's bank.
	func _shore() -> void:
		var water: Dictionary = WorldWaterRec.canonSet(F, nodes)
		var edge: float = _edge()
		var run: float = fall / float(bank.shoreSlope)
		for n in bandJ.out:
			if water.has(n) or claimed.has(n):
				continue
			var share: float = 1.0 - maxf(0.0, float(bandJ.out[n][1]) - edge) / run
			if share <= 0.0:
				continue
			var h: float = float(dug.get(n, F.h[n]))
			var to: float = maxf(maxf(level, h - fall * share), float(held.get(n, -1.0e18)))
			if to < h:
				cut[n] = to
		bandJ = null
		var why: String = _walls(water)
		if why == "":
			why = _river(water)
		if why != "":
			WorldWaterRec.steepGone = maxf(WorldWaterRec.steepGone, steep)
			_letGo(why)
			return
		WorldWaterRec.steepStand = maxf(WorldWaterRec.steepStand, steep)
		outcome = "lowered"
		_holdBank()
		_claim()

	## A wall the lowering would make: shore standing over the water beside it more steeply than wallRise (1 is 45 degrees) where it did not before. "" while that is no more than wallShare of the shore.
	func _walls(water: Dictionary) -> String:
		var pairs: int = 0
		var walls: int = 0
		for wn in water:
			for s in WorldWaterRec._nb4(F, int(wn)):
				if water.has(s):
					continue
				pairs += 1
				var span: float = WorldWaterRec._edgeLen(F, int(wn), int(s))
				var most: float = span * float(bank.wallRise)
				var was: float = float(dug.get(s, F.h[s]))
				if was - L0 > most:
					continue   # a wall already
				var rise: float = float(cut.get(s, was)) - level
				if rise > maxf(was - L0, 0.0) + 1.0:
					steep = maxf(steep, rise / span)
				if rise > most:
					walls += 1
		if float(walls) > float(bank.wallShare) * float(pairs):
			return "a wall over the water along %d of %d of its shore" % [walls, pairs]
		return ""

	## A big river whose water reaches the lake, level with it or above its new level: lowered, the river's end would hang over it.
	func _river(water: Dictionary) -> String:
		if not WorldRivers.majorOn(P):
			return ""
		var R_: float = WorldWaterRec._R()
		var near: Array = []
		for rec in WorldWaterRec.majorRecords(P):
			var c: Array = rec.c
			var dx: float = c[0] - q[0]
			var dy: float = c[1] - q[1]
			var dz: float = c[2] - q[2]
			if sqrt(dx * dx + dy * dy + dz * dz) * R_ < float(rec.r) + maxr:
				near.append(rec)
		if near.is_empty():
			return ""
		var edge: float = _edge()
		var tol: float = float(bank.underBh) * WorldTerrain.BH
		for wn in water:
			var p: Array = _dirNode(int(wn))
			for rec in near:
				var hit: Array = WorldWaterRec.majorAt(rec, p[0], p[1], p[2])
				if not hit.is_empty() and float(hit[0]) <= edge and float(hit[2]) > level + tol and float(hit[2]) <= L0 + WorldTerrain.BH:
					return "a river meets it above its new level"
		return ""

	## The ground round a standing lake is held: no later lake's shore is cut under it.
	func _holdBank() -> void:
		var water: Dictionary = WorldWaterRec.canonSet(F, nodes)
		var least: float = level - float(bank.underBh) * WorldTerrain.BH
		for n in band:
			if not water.has(n):
				held[n] = maxf(float(held.get(n, -1.0e18)), least)

	func _letGo(why: String) -> void:
		outcome = "none"
		WorldWaterRec.goneLog.append({"id": id, "why": why, "plan": planLevel, "L0": L0, "level": level, "nodes": nodes.size()})
		nodes = {}
		dug = {}
		cut = {}
		_claim()

	func _setup() -> void:
		if id == 0:
			WorldWaterRec.goneLog.clear()
			WorldWaterRec.steepStand = 0.0
			WorldWaterRec.steepGone = 0.0
		if not WorldWaterRec.twinMemoKept:   # the bank pass reads twins before the first dig clears them: nothing of the last lake or the last match is read
			WorldWaterRec._twinMemo.clear()
		nc = base.size()
		first = int(lk[0])
		w = int(lk[3])
		level = float(lk[2])
		planLevel = level   # the ring plan's level, before the spill lowers it (the dig's footprint is what this reaches)
		m = first
		bm = 1.0e18
		for k in range(w):
			var c: int = (first + k) % nc
			if base[c] < bm:
				bm = base[c]
				m = c
		q = WorldPlanet.columnPoint(P, circ, m)
		WorldField._locate(q[0], q[1], q[2], F.N)
		face = WorldField._lf
		ci = clampi(int(WorldField._la), 0, F.N - 1)
		cj = clampi(int(WorldField._lb), 0, F.N - 1)
		maxr = clampf(2.0 * float(w) * SimConst.COL, 800.0, 6000.0)   # the 2D basin is bounded to twice the lake's width on the line: the ring's plan reads a valley on one line, and its
		s2 = F.side * F.side
		best = -1
		bh = 1.0e18
		for dj2 in range(2):
			for di in range(2):
				var idx: int = WorldField.ensure(F, face, ci + di, cj + dj2)
				nodes[idx] = true   # the seed cell's corners always count, so a lake narrower than a cell still has its cell
				if F.h[idx] < bh:
					bh = F.h[idx]
					best = idx
		if bh < level and WorldWaterRec.spillOn():
			heap = [[bh, best]]   # [pass height, node], ascending: the lowest pass out of the seed first (a node's pass is the highest ground on the best way to it)
			seen2 = {best: true}
			spill = 1.0e18
			members = []
			lastp = bh
			ph = 1
		elif bh < level:
			stack = [best]
			seen = {best: true}
			ph = 2
		else:
			ph = 3

	func _spillStep() -> void:
		var n: int = 0
		var Fl: WorldField.Field = F   # (locals in the loop: a member read is slower than a local one)
		var hp: Array = heap
		var sn: Dictionary = seen2
		var mem: Array = members
		var cl: Dictionary = claimed
		var qq: Array = q
		var mr: float = maxr
		var s2l: int = s2
		var sp: float = spill
		var run: bool = running
		while run and not hp.is_empty() and n < CH:
			n += 1
			var top: Array = hp.pop_front()
			var pp: float = float(top[0])
			if pp >= minf(level, sp):
				run = false
				break
			if mem.size() >= WorldWaterRec.MAX_NODES:
				sp = minf(sp, pp)   # a basin that large is a sea: the level is held where the flood stopped
				run = false
				break
			var cur2: int = int(top[1])
			mem.append([cur2, pp])
			lastp = pp
			var cf2: int = cur2 / s2l
			var rem3: int = cur2 - cf2 * s2l
			var j3: int = rem3 / Fl.side
			var i3: int = rem3 - j3 * Fl.side
			for nb2 in [[i3 - 1, j3], [i3 + 1, j3], [i3, j3 - 1], [i3, j3 + 1], [i3 + 1, j3 - 1], [i3 - 1, j3 + 1]]:   # six: the ground is two triangles a cell, so water also passes along their diag
				var nj: int = WorldWaterRec._nodeAcross(Fl, cf2, nb2[0], nb2[1])
				if sn.has(nj):
					continue
				sn[nj] = true
				var p2: float = maxf(pp, float(Fl.h[nj]))
				if cl.has(nj) or not WorldWaterRec._within(Fl, nj, qq, mr) or float(Fl.h[nj]) < WorldTerrain.TRIM_G:
					sp = minf(sp, p2)   # out of its bound, into a lake planned before it, or down to the sea: the water cannot stand above this pass
					continue
				var lo: int = 0
				var hi: int = hp.size()
				while lo < hi:
					var mid: int = (lo + hi) / 2
					if float(hp[mid][0]) <= p2:
						lo = mid + 1
					else:
						hi = mid
				hp.insert(lo, [p2, nj])
		spill = sp
		running = run
		if running and not heap.is_empty():
			return
		var lvl: float = minf(level, spill)
		level = maxf(lvl, bh)   # never under the seed's own ground
		nodes.clear()   # only what the flood holds under the level: a corner the water cannot reach would stand it over dry ground (GB-011)
		for mm in members:
			if float(mm[1]) < level:   # a node whose pass out of the seed is the level or more is not under water at it: the water would run off through it
				nodes[int(mm[0])] = true
		ph = 3
		bank = WorldWaterRec.bankCfg()

	func _stackStep() -> void:
		var n: int = 0
		while not stack.is_empty() and seen.size() < WorldWaterRec.MAX_NODES and n < CH:
			n += 1
			var cur: int = stack.pop_back()
			nodes[cur] = true
			var cf: int = cur / s2
			var rem: int = cur - cf * s2
			var j: int = rem / F.side
			var i: int = rem - j * F.side
			for nb in [[i - 1, j], [i + 1, j], [i, j - 1], [i, j + 1]]:
				var ni: int = WorldWaterRec._nodeAcross(F, cf, nb[0], nb[1])
				if seen.has(ni):
					continue
				seen[ni] = true
				if claimed.has(ni) or not WorldWaterRec._within(F, ni, q, maxr):
					continue
				if F.h[ni] < level:
					stack.append(ni)
		if stack.is_empty() or seen.size() >= WorldWaterRec.MAX_NODES:
			ph = 3

	func _digStart() -> void:
		dcfg = WorldWaterRec.digCfg()
		if not dcfg.is_empty() and WorldWaterRec.spillOn() and bh < planLevel:
			dj = DigJob.new(F, q, maxr, best, planLevel, level, claimed, dcfg)
			ph = 4
		else:
			_afterDig()

	## The nodes this lake holds are claimed: a lake planned after it (a higher level) stops at its shore.
	func _claim() -> void:
		for idx in nodes:
			claimed[idx] = true
		if not bank.is_empty():
			claimed.merge(WorldWaterRec.canonSet(F, nodes))
		# the reach: the farthest node from the seed, and a cell for the shore
		R = WorldWaterRec._R()
		far2 = 0.0
		for idx in dug:   # the dug nodes are held too, and inside the lake's reach
			claimed[idx] = true
		if outcome == "lowered":
			dug.merge(cut, true)
			var lowered: Array = cut.keys()
			lowered.append_array(nodes.keys())
			for n in lowered:
				if dug.has(n):
					for t in WorldWaterRec._twinsOf(F, int(n)):
						dug[t] = dug[n]
		keys = nodes.keys()
		keys.append_array(dug.keys())
		ki = 0
		ph = 5

	func _far() -> void:
		var k1: int = mini(keys.size(), ki + CI)
		while ki < k1:
			var idx = keys[ki]
			ki += 1
			var f2: int = int(idx) / s2
			var rem2: int = int(idx) - f2 * s2
			var j2: int = rem2 / F.side
			var i2: int = rem2 - j2 * F.side
			var d: Array = WorldField.dirOf(f2, i2, j2, F.N)
			var dx: float = (d[0] - q[0]) * R
			var dy: float = (d[1] - q[1]) * R
			var dz: float = (d[2] - q[2]) * R
			far2 = maxf(far2, dx * dx + dy * dy + dz * dz)
		if ki < keys.size():
			return
		var rec: Dictionary = {"k": "lake", "id": id, "c": q, "r": sqrt(far2) + 2.0 * float(F.N > 0) * (float(SimConst.PLANET_NC) * SimConst.COL / 4.0 / float(F.N)), "level": level, "nodes": nodes, "face": face, "tight": WorldWaterRec.spillOn()}
		if not dug.is_empty():
			rec["dug"] = dug
		if outcome != "":
			rec["bank"] = outcome   # for tools
		result = rec
		done = true
