class_name WorldFill
extends RefCounted
## Water v2 (docs/world/water-v2.md; data/biomes/water.json, off by default): holes the fight digs fill with water where water would plausibly come from. The sea, a lake and water already standing are sources
## for ground close to them; wet biomes (wetland, beach, jungle, and taiga and tundra near water) have a water table a hole is dug through. The fill is a cheap local rate behind a front, in windows that open only
## where terrain was dug and close when nothing moves; it is a cosmetic backdrop to the fight (it never traps, lifts or slows a fighter, never does damage) with a cue for the renderer: the "water_fill" event.
## Windows are entries of S.waterWin with more than four elements (the flow model's have four, so with the switch off nothing here runs and the state is as it was):
##   fill [c0, half, quiet, age, 1, startTick, startCol, nearLevel, tableDepth, nearCol, doused]    wave [c0, half, quiet, age, 2, startTick, x, push, stepsLeft, surface, 0]
## Deterministic, float64, no draw; the per-tick cost is zero when no window is open and bounded by maxWindows x (2 halfMax + 1) columns every second tick when one is.

const PATH := "res://data/biomes/water.json"
const SCHEMA := "biomes.water/1"
const NONE: float = -1.0e9

static var _d: Dictionary = {}
static var _loaded: bool = false
static var _errors: Array = []
static var K_ON: bool = false
static var _tableD: Dictionary = {}   # biome name -> [depth, near]
static var _soaked: Array = []   # the biomes whose table fills a hole on the planet store (flood.groundWater; none named: all of them)
static var _sand: Array = []     # the ground the sea seeps through (flood.seep.biomes) ...
static var K_SEEP: float = 0.0   # ... to a hole whose middle is this far or less from the waterline (flood.seep.within; 0: none)
static var K_REACH: int = 36
static var K_RISE: float = 40.0
static var K_FRONT: float = 3.0
static var K_RATE: float = 9.0
static var K_MINDUG: float = 6.0
static var K_HALFMAX: int = 120
static var K_PAD: int = 6
static var K_MAXWIN: int = 4
static var K_AGEMAX: int = 400
static var K_SETTLE: int = 3
static var K_WADE: float = 75.0
static var K_WAVE_E: float = 6.0
static var K_WAVE_DEPTH: float = 40.0
static var K_WAVE_R: float = 600.0
static var K_WAVE_BAND: float = 100.0
static var K_WAVE_PUSH: float = 75.0
static var K_WAVE_STEPS: int = 6
static var K_DOUSE: float = 0.3
static var K_SURF_ON: bool = false
static var K_SURF_TICKS: int = 30
static var K_FLOOR_ON: bool = false
static var K_BUILT_BED: bool = false   # water.json floor.builtBed (water.gd bedAt)
static var K_FLOOD_ON: bool = false        # B1 on the planet store (water.json flood.enabled): a hole dug with a source of water near it holds water at the source's level
static var K_FLOOD_MINDUG: float = 6.0     # a hole dug less than this deep looks for no source
static var K_FLOOD_REACH: float = 1150.0   # the source is looked for this far (plus the hole's own radius) from its centre
static var K_FLOOD_RADII: int = 4          # ... at this many radii
static var K_FLOOD_BEARINGS: int = 8       # ... on this many of WorldGlobe's bearings (8 at most)
static var K_LIP_BEARINGS: int = 16        # the hole's own lip is read at this many points round it (water.json flood.lipBearings): with 8, water stood up to 2.9 bh over rim between two of them
static var bedUncapped: bool = false      # tests only: a hole whose middle is under the planet's water takes that water with no rim read, as before (rim_check --old-bed)
static var K_LIP_SPACING: float = 0.0     # a hole bigger than this many units of rim a point gets twice the points, twice again up to K_LIP_MOST (water.json flood.lipSpacing; 0: every hole the same)
const K_LIP_MOST: int = 64
static var K_LIP_FINE: int = 3             # ... and its this many lowest are read again on the fine ground (a fine read off the line is 0.35 ms)
static var K_WAY_STEP: float = 96.0        # the way in: the ground between a source and a hole is read this often, in units (never more than K_WAY_MOST places)
static var K_RIVER_STEP: float = 19.0      # a wet hole within a big river's banks stands at the river's surface there, rounded down to whole steps of this (0: the smooth surface; docs/world/river-holes.md)
static var K_WAY_TOL: float = 4.0          # ... and may stand this far over the water before it shuts it off
const K_WAY_MOST: int = 16


static func data() -> Dictionary:
	if not _loaded:
		_load()
	return _d


static func dataErrors() -> Array:
	if not _loaded:
		_load()
	return _errors


static func on() -> bool:
	if not _loaded:
		_load()
	return K_ON


## The surfacing rule (Game Design 2026-10-23b item 7): on, and in how many ticks a body that has gone under surfaces. Independent of the fill's switch.
static func surfaceOn() -> bool:
	if not _loaded:
		_load()
	return K_SURF_ON


static func surfaceTicks() -> int:
	if not _loaded:
		_load()
	return K_SURF_TICKS


## The floor of a lake or the sea (Game Design rulings 2026-10-30; docs/world/lake-floor.md): on, and wade.below read as the one line for a lake. Independent of the fill's switch.
static func floorOn() -> bool:
	if not _loaded:
		_load()
	return K_FLOOR_ON


## What is wrong with water.json's floor, or "": it is {enabled}, and with it on it needs both halves of the surfacing rule (Game Design rulings 2026-10-30 rows 3 and 10): surface.enabled here (a launched body is
## brought up) and water.enabled in data/director/interrupts.json (a drop is brought up and counts as landed). dropOn: the second.
static func floorProblem(j: Dictionary, dropOn: bool) -> String:
	if not j.has("floor"):
		return ""
	if not (j.floor is Dictionary):
		return "water.json: floor is {enabled}"
	if not bool(j.floor.get("enabled", false)):
		return ""
	var surf: bool = j.has("surface") and j.surface is Dictionary and bool(j.surface.get("enabled", false))
	if surf and dropOn:
		return ""
	return "water.json: the floor needs both halves of the surfacing rule, surface.enabled in water.json (a launched body is brought up) and water.enabled in data/director/interrupts.json (a drop is brought up and counts as landed); %s is off" % ("both are" if not surf and not dropOn else ("surface.enabled" if not surf else "interrupts.json water.enabled"))


## data/director/interrupts.json water.enabled, read straight from the file (the floor's load check; the director's data is not loaded yet when this is).
static func _dropWaterOn() -> bool:
	var f := FileAccess.open("res://data/director/interrupts.json", FileAccess.READ)
	if f == null:
		return false
	var j = JSON.parse_string(f.get_as_text())
	return j is Dictionary and j.get("water") is Dictionary and bool(j.water.get("enabled", false))


## wade.below: water shallower than this is waded, and a fighter's floor in it is the bed to half of it.
static func wadeBelow() -> float:
	if not _loaded:
		_load()
	return K_WADE


## For tools and checks: the floor's switch for this process (the file is not touched).
static func setFloor(on: bool) -> void:
	if not _loaded:
		_load()
	K_FLOOR_ON = on


## For tools and checks: the surfacing rule's switch for this process (the file is not touched).
static func setSurface(on: bool) -> void:
	if not _loaded:
		_load()
	K_SURF_ON = on


static func parsed() -> Dictionary:
	return data()


## How far below the original ground a biome's water stands (water.json table), or NONE for a dry biome.
static func tableDepth(name: String) -> float:
	if not _loaded:
		_load()
	return float(_tableD[name][0]) if _tableD.has(name) else NONE


static func _load() -> void:
	_loaded = true
	_errors = []
	_d = {}
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		return   # no file: the water module is as it was
	var j = JSON.parse_string(f.get_as_text())
	if not (j is Dictionary) or j.get("schema", "") != SCHEMA:
		_errors.append("water.json: not a %s object" % SCHEMA)
		return
	for k in ["enabled", "table", "near", "fill", "wade", "wave", "douse"]:
		if not j.has(k):
			_errors.append("water.json: %s is missing" % k)
	if not _errors.is_empty():
		return
	var names: Array = []
	for g in WorldClimate.data().get("fine", []):
		names.append(String(g.name))
	for k in j.table:
		if not names.has(String(k)):
			_errors.append("water.json: table names %s, which climate.json does not have" % String(k))
	if j.has("surface") and (not (j.surface is Dictionary) or int(j.surface.ticks) < 2):
		_errors.append("water.json: surface is {enabled, ticks} with ticks at least 2")
	if j.has("flood") and (not (j.flood is Dictionary) or float(j.flood.get("minDug", 0.0)) <= 0.0 or float(j.flood.get("reach", 0.0)) <= 0.0 or int(j.flood.get("radii", 0)) < 1 or int(j.flood.get("bearings", 0)) < 1 or int(j.flood.get("bearings", 0)) > 8):
		_errors.append("water.json: flood is {enabled, minDug above 0, reach above 0, radii at least 1, bearings 1 to 8}")
	var fp: String = floorProblem(j, _dropWaterOn() if j.has("floor") and j.floor is Dictionary and bool(j.floor.get("enabled", false)) else true)
	if fp != "":
		_errors.append(fp)
	if int(j.fill.halfMax) < 4 or int(j.fill.maxWindows) < 1 or float(j.fill.rate) <= 0.0 or int(j.near.reach) < 1 or float(j.near.front) <= 0.0:
		_errors.append("water.json: fill.halfMax at least 4, maxWindows at least 1, rate above 0, near.reach at least 1, near.front above 0")
	if not _errors.is_empty():
		return
	_d = j
	K_ON = bool(j.enabled)
	_tableD = {}
	for k in j.table:
		_tableD[String(k)] = [float(j.table[k].depth), bool(j.table[k].near)]
	K_REACH = int(j.near.reach)
	K_RISE = float(j.near.maxRise)
	K_FRONT = float(j.near.front)
	K_RATE = float(j.fill.rate)
	K_MINDUG = float(j.fill.minDug)
	K_HALFMAX = int(j.fill.halfMax)
	K_PAD = int(j.fill.pad)
	K_MAXWIN = int(j.fill.maxWindows)
	K_AGEMAX = int(j.fill.ageMax)
	K_SETTLE = int(j.fill.settle)
	K_WADE = float(j.wade.below)
	K_WAVE_E = float(j.wave.minE)
	K_WAVE_DEPTH = float(j.wave.minDepth)
	K_WAVE_R = float(j.wave.radius)
	K_WAVE_BAND = float(j.wave.band)
	K_WAVE_PUSH = float(j.wave.push)
	K_WAVE_STEPS = int(j.wave.steps)
	K_DOUSE = float(j.douse.scorchMin)
	K_SURF_ON = bool(j.surface.enabled) if j.has("surface") else false
	K_SURF_TICKS = int(j.surface.ticks) if j.has("surface") else 30
	K_FLOOR_ON = bool(j.floor.enabled) if j.has("floor") else false
	K_BUILT_BED = bool(j.floor.get("builtBed", false)) if j.has("floor") else false
	K_FLOOD_ON = bool(j.flood.enabled) if j.has("flood") else false
	K_FLOOD_MINDUG = float(j.flood.minDug) if j.has("flood") else 6.0
	K_FLOOD_REACH = float(j.flood.reach) if j.has("flood") else 1150.0
	K_FLOOD_RADII = int(j.flood.radii) if j.has("flood") else 4
	K_FLOOD_BEARINGS = int(j.flood.bearings) if j.has("flood") else 8
	K_LIP_BEARINGS = int(j.flood.get("lipBearings", 16)) if j.has("flood") else 16
	K_LIP_SPACING = float(j.flood.get("lipSpacing", 0.0)) if j.has("flood") else 0.0
	K_LIP_FINE = int(j.flood.get("lipFine", 3)) if j.has("flood") else 3
	K_WAY_STEP = float(j.flood.get("wayStep", 96.0)) if j.has("flood") else 96.0
	K_WAY_TOL = float(j.flood.get("wayTol", 4.0)) if j.has("flood") else 4.0
	K_RIVER_STEP = float(j.flood.get("riverStep", 19.0)) if j.has("flood") else 19.0
	_soaked = Array(j.flood.get("groundWater", j.table.keys())) if j.has("flood") else []
	var seep: Dictionary = j.flood.get("seep", {}) if j.has("flood") else {}
	_sand = Array(seep.get("biomes", []))
	K_SEEP = float(seep.get("within", 0.0))


## ===================================================================== B1 on the planet store (terrain-globe-plan.md 4.3; docs/world/planet-water.md)
## The planet's own water (flood.enabled on a field world): a hole dug flood.minDug or more deep looks once for its level and keeps it in its record's water slot (hashed, truncated with the store by a rollback).
## The level: a hole under the sea or a lake holds that water. Else what it opens into (a record it overlaps that holds water, the sea or a lake inside it or on its lip); opening into none, the nearest water
## further out that no ridge shuts off, or the lower table of a wet biome where it is dug (beside the sea the table is the sea); and never above the lowest point of the hole's own lip (water doesn't stand up in a wall). No source: DRY. The read is the level less the ground there, inside the hole (floodDepth). Pure in the store and the
## field; never trapping, slowing or hurting anyone (Game Design 23b rows 15, 17). Off unless water.json flood.enabled, and then the old strip windows and strip water are not used (planetWater).

const K_LIP: float = 1.2     # the lip is read this far out, in the hole's radii (the dig's own relief ring), or half widths for a groove
const K_INSIDE: float = 0.6  # ... and water the hole breaks into is looked for this far out, in its radii, as well
const K_BETWEEN: int = 3     # a source further out: the ground is read at this many places between it and the hole


static func floodOn() -> bool:
	if not _loaded:
		_load()
	return K_FLOOD_ON


## Tests only: set the flood without the file.
static func setFlood(on_: bool) -> void:
	if not _loaded:
		_load()
	K_FLOOD_ON = on_


## Do holes fill from the big rivers (rivers.json on, major.craters, gen 3)? Read even with water.json flood off; then the rivers are the only source.
static func riverFill(S) -> bool:
	return S.planetGen >= 3 and WorldRivers.enabled() and WorldRivers.K_MAJ_N > 0 and WorldRivers.K_MAJ_CRATERS


## The level of the big river a hole of radius R at unit direction q opens into, or of a filled hole it overlaps; DRY for neither. The river at its middle, as drawn there; with the middle out of the channel, the
## lowest of the river at eight points at half and at all of its radius.
static func _riverLevel(S, q: Array, R: float) -> float:
	var lv: float = WorldStore.overlappingWater(S, q, R)
	if S.fieldRecs.is_empty() or S.planetRing == null or not S.planetRing.has("seed"):
		return lv
	var P: WorldPlanet.Planet = WorldPlanet.make(int(S.planetRing.seed))
	var mid: float = _riverAt(S, P, q)
	if mid > WorldStore.DRY * 0.5:
		return _lower(lv, mid)
	var b: Array = WorldGlobe.basis(q)
	for bi in range(WorldGlobe.bearings().size()):
		lv = _lower(lv, _riverAt(S, P, WorldGlobe.pointAt(q, b, bi, 0.5 * R)))
		lv = _lower(lv, _riverAt(S, P, WorldGlobe.pointAt(q, b, bi, R)))
	return lv


## A big river's surface at unit direction p (the reading nearest its middle: what recordWater gives), or DRY outside a channel.
static func _riverAt(S, P: WorldPlanet.Planet, p: Array) -> float:
	var hit: Array = WorldWaterRec.majorPick(WorldWaterRec.near(S, p[0], p[1], p[2]), p[0], p[1], p[2])
	return float(hit[2]) if not hit.is_empty() and float(hit[0]) < 0.0 else WorldStore.DRY


## Is this match's water the planet's own? The sea is the field's ground, a dug hole holds what its record says, and nothing is kept by strip column (no fill or flow windows, no S.water).
static func planetWater(S) -> bool:
	return S.frame != null and floodOn()


## The field (with World's records, never the store's holes) at unit direction p: [ground, the level of the sea, a lake or a river standing on it or DRY, the biome's table below the ground or DRY].
static func _at(S, p: Array, step: int) -> Array:
	if S.planetRing == null or not (S.planetRing is Dictionary) or S.planetRing.is_empty() or not S.planetRing.has("seed"):
		return [0.0, WorldStore.DRY, WorldStore.DRY]
	var P: WorldPlanet.Planet = WorldPlanet.make(int(S.planetRing.seed))
	var F = WorldField.of(P)
	WorldField.sample(F, p[0], p[1], p[2], step)
	var h: float = F.oh
	var fine: int = F.ofine
	if not S.fieldRecs.is_empty():
		h = WorldField.applyRecords(S, p[0], p[1], p[2], h)
	if h < WorldWater.SHORE_WET:
		return [h, WorldWater.SEA_LEVEL, WorldStore.DRY]
	var rd: float = WorldField.recordWater(S, p[0], p[1], p[2], h, null, false)
	if rd > 0.0:
		return [h, h + rd, WorldStore.DRY]
	var name: String = WorldClimate.fineName(fine)
	var td: float = tableDepth(name)
	return [h, WorldStore.DRY, h - td if td != NONE and not bool(_tableD[name][1]) and _soaked.has(name) else WorldStore.DRY]


## The level a source of water at unit direction p stands at, or DRY: the sea at its level, a lake at its surface, and with tableToo a wet biome's table below the ground.
static func floodSource(S, p: Array, tableToo: bool, step: int = 1) -> float:
	var a: Array = _at(S, p, step)
	return _lower(a[1], a[2]) if tableToo else a[1]


## The lower of two levels, DRY being none.
static func _lower(a: float, b: float) -> float:
	if b <= WorldStore.DRY * 0.5:
		return a
	if a <= WorldStore.DRY * 0.5:
		return b
	return minf(a, b)


## A lip point's surface: the water standing on it, else its ground; dry ground in the shore's band counts as at the sea's level (the sheet is drawn there).
static func _surface(a: Array) -> float:
	if float(a[1]) > WorldStore.DRY * 0.5:
		return float(a[1])
	var h: float = float(a[0])
	return WorldWater.SEA_LEVEL if h >= WorldWater.SHORE_WET and h < WorldWater.SEA_LEVEL else h


## Water never passes an unbroken bank (Orb: water with a logical source). Does water standing at `level` at unit direction p have a way into the hole dug `d` deep round the line a to b (a crater: a is b) out to
## `r` from it? The ground from p toward the hole is read every flood.wayStep units and may nowhere stand more than flood.wayTol over the water: outside the hole it's the field's ground and the marks already
## dug there (a trench carries it in), inside it that less the bowl being dug. In as soon as a place inside the hole lies under the water.
static func _wayIn(S, a: Array, b: Array, p: Array, level: float, r: float, d: float) -> bool:
	var R: float = SimConst.PLANET_NC * SimConst.COL / (2.0 * SimMathx.PI)
	var ex: float = b[0] - a[0]
	var ey: float = b[1] - a[1]
	var ez: float = b[2] - a[2]
	var e2: float = ex * ex + ey * ey + ez * ez
	var t: float = 0.0
	if e2 > 1.0e-24:
		t = clampf(((p[0] - a[0]) * ex + (p[1] - a[1]) * ey + (p[2] - a[2]) * ez) / e2, 0.0, 1.0)
	var q: Array = [a[0] + ex * t, a[1] + ey * t, a[2] + ez * t]   # the hole's nearest place to p
	var dx: float = p[0] - q[0]
	var dy: float = p[1] - q[1]
	var dz: float = p[2] - q[2]
	var dist: float = sqrt(dx * dx + dy * dy + dz * dz) * R
	var n: int = clampi(int(ceil(dist / K_WAY_STEP)), 2, K_WAY_MOST)
	var step: int = WorldField.bakeStride()
	var flat: float = NONE   # craters that level their floor cut from the middle's height, not from the ground at each place
	if e2 <= 1.0e-24 and not WorldCraters.globeCutOnly():
		flat = float(_at(S, a, step)[0])
	for k in range(1, n + 1):
		var s: float = 1.0 - float(k) / float(n)   # the share of the way left, from the hole's place
		var x: float = q[0] + dx * s
		var y: float = q[1] + dy * s
		var z: float = q[2] + dz * s
		var m: float = sqrt(x * x + y * y + z * z)
		var at: Array = [x / m, y / m, z / m]
		var u: float = dist * s / r
		var h: float
		if u < 1.0 and flat != NONE:
			h = flat
		else:
			h = float(_at(S, at, step)[0])
			if int(S.storeN) > 0:
				h += minf(0.0, WorldStore.heightDelta(S, at[0], at[1], at[2]))
		if u < 1.0:
			var v: float = 1.0 - u * u
			h -= d * v * v
		if h > level + K_WAY_TOL:
			return false
		if u < 1.0 and h < level - K_WAY_TOL:
			return true
	return true


## Sand by the sea is a source of its own (anyone who has dug on a beach has seen the hole fill): a hole in it that goes under the sea's level fills through the sand, if its middle q is within
## flood.seep.within of the waterline. The sea's level, never above it, or DRY. `ground` is the field's ground at q, d the depth dug.
static func _seepLevel(S, q: Array, ground: float, d: float) -> float:
	if K_SEEP <= 0.0 or ground - d > WorldWater.SEA_LEVEL - 1.0 or S.planetRing == null or not S.planetRing.has("seed"):
		return WorldStore.DRY
	var F = WorldField.of(WorldPlanet.make(int(S.planetRing.seed)))
	var step: int = WorldField.bakeStride()
	WorldField.sample(F, q[0], q[1], q[2], step)
	if not _sand.has(WorldClimate.fineName(F.ofine)):
		return WorldStore.DRY
	var b: Array = WorldGlobe.basis(q)
	for k in range(1, 4):   # nearest first
		for bi in range(WorldGlobe.bearings().size()):
			var a: Array = _at(S, WorldGlobe.pointAt(q, b, bi, K_SEEP * float(k) / 3.0), step)
			if float(a[0]) < WorldWater.SHORE_WET and float(a[1]) == WorldWater.SEA_LEVEL:
				return WorldWater.SEA_LEVEL
	return WorldStore.DRY


## A hole that opens into no water: the nearest water further out (`far`) or the biome's table where it is dug, the lower; beside the sea the table is the sea's level.
static func _away(far: float, table: float) -> float:
	return far if far == WorldWater.SEA_LEVEL else _lower(far, table)


## The nearest water round unit direction q, out to R + flood.reach, ring by ring (the lowest of the first ring that has any), or DRY. The far bake's ground.
static func _around(S, q: Array, R: float, d: float, a: Array, b_: Array, r: float) -> float:
	var b: Array = WorldGlobe.basis(q)
	var step: int = WorldField.bakeStride()
	for ri in range(K_FLOOD_RADII):
		var rr: float = (R + K_FLOOD_REACH) * float(ri + 1) / float(K_FLOOD_RADII)
		var lv: float = WorldStore.DRY
		for bi in range(K_FLOOD_BEARINGS):
			var p: Array = WorldGlobe.pointAt(q, b, bi, rr)
			var s: float = floodSource(S, p, false, step)
			if s > WorldStore.DRY * 0.5 and (lv <= WorldStore.DRY * 0.5 or s < lv) and _wayIn(S, a, b_, p, s, r, d):
				lv = s
		if lv > WorldStore.DRY * 0.5:
			return lv
	return WorldStore.DRY


## The lowest surface at the points of a hole's lip (their surfaces on the far bake in `low`), for water at `level`: the bake's, unless the water comes near it, then the K_LIP_FINE lowest of them on the fine ground.
static func _lip(S, pts: Array, low: Array, level: float) -> float:
	var order: Array = range(low.size())
	order.sort_custom(func(i, j): return low[i] < low[j] or (low[i] == low[j] and i < j))
	if order.is_empty() or level < float(low[order[0]]) - K_RISE:
		return INF
	var lip: float = INF
	for k in range(mini(K_LIP_FINE, order.size())):
		lip = minf(lip, _surface(_at(S, pts[order[k]], 1)))
	return lip


## The directions a hole's lip is read on: WorldGlobe's eight bearings, and between each neighbouring two the middle one, again and again until there are lipBearings of them (a sum, a root and a
## division, so the same on every machine).
static func _lipDirs(want: int) -> Array:
	var out: Array = WorldGlobe.bearings()
	while out.size() < want:
		var next: Array = []
		for i in range(out.size()):
			var a: Array = out[i]
			var b: Array = out[(i + 1) % out.size()]
			var cx: float = a[0] + b[0]
			var cy: float = a[1] + b[1]
			var n: float = sqrt(cx * cx + cy * cy)
			next.append(a)
			next.append([cx / n, cy / n])
		out = next
	return out


## How many points round a hole of radius r: lipBearings, doubled while a point has more than lipSpacing units of rim (16, 32, 64); lipFine of them are read again on the fine ground whatever the
## size (measured: 3 holds the water as 8 did). Only a big hole pays.
static func _lipCount(r: float) -> int:
	var n: int = K_LIP_BEARINGS
	while K_LIP_SPACING > 0.0 and n < K_LIP_MOST and 2.0 * SimMathx.PI * K_LIP * r / float(n) > K_LIP_SPACING:
		n *= 2
	return n


## The points a round hole's lip is read at: K_LIP radii out from its middle q.
static func _lipRound(q: Array, r: float) -> Array:
	var b: Array = WorldGlobe.basis(q)
	var s: float = r * K_LIP / WorldGlobe._R()
	var out: Array = []
	for d in _lipDirs(_lipCount(r)):
		out.append(WorldPlanet._unit([q[0] + (b[0] * d[0] + b[3] * d[1]) * s, q[1] + (b[1] * d[0] + b[4] * d[1]) * s, q[2] + (b[2] * d[0] + b[5] * d[1]) * s]))
	return out


## The points a groove's lip is read at: `off` to either side (along sx, sy, sz) of the line a to b (m its middle), at its ends and between them: three places a side with eight bearings (the first
## reading), half of lipBearings and one with more.
static func _lipAlong(a: Array, m: Array, b: Array, sx: float, sy: float, sz: float, off: float) -> Array:
	var n: int = 3 if K_LIP_BEARINGS <= 8 else K_LIP_BEARINGS / 2 + 1
	var out: Array = []
	for k in range(n):
		var c: Array = a
		if k == n - 1:
			c = b
		elif 2 * k == n - 1:
			c = m
		elif k > 0:
			var t: float = float(k) / float(n - 1)
			c = WorldPlanet._unit([a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t])
		for side in [-1.0, 1.0]:
			out.append(WorldPlanet._unit([c[0] + sx * off * side, c[1] + sy * off * side, c[2] + sz * off * side]))
	return out


## Water in a hole never stands over the hole's own way out, whatever the level of the water it came from (EP, 28 December): lv, capped at the lowest of the lip's points pts. Where every point is
## under that water (a hole whole within a lake or the sea) they read its level and nothing is lowered.
static func _held(S, pts: Array, lv: float, step: int) -> float:
	var low: Array = []
	for p in pts:
		low.append(_surface(_at(S, p, step)))
	return minf(lv, _lip(S, pts, low, lv))


## _held for a round hole: its points by its size.
static func _heldRound(S, q: Array, R: float, lv: float, step: int) -> float:
	return _held(S, _lipRound(q, R), lv, step)


## The level a hole of radius R and depth d dug at unit direction q holds water at, or DRY. Off, or too shallow, or with no source: DRY.
static func floodLevelFor(S, q: Array, R: float, d: float) -> float:
	if not floodOn():
		return _riverLevel(S, q, R) if riverFill(S) and d >= K_FLOOD_MINDUG else WorldStore.DRY
	if d < K_FLOOD_MINDUG:
		return WorldStore.DRY
	var own: Array = _at(S, q, 1)
	var step: int = WorldField.bakeStride()
	if float(own[1]) > WorldStore.DRY * 0.5:   # a hole in the sea's floor or a lake's bed: that water, as far as its rim holds it (a big one breaks out past the shore)
		return float(own[1]) if bedUncapped else _heldRound(S, q, R, float(own[1]), step)
	var lv: float = WorldStore.overlappingWater(S, q, R)
	var b: Array = WorldGlobe.basis(q)
	for bi in range(K_FLOOD_BEARINGS):
		lv = _lower(lv, _at(S, WorldGlobe.pointAt(q, b, bi, R * K_INSIDE), step)[1])
		var p: Array = WorldGlobe.pointAt(q, b, bi, R * K_LIP)
		var a: Array = _at(S, p, step)
		if float(a[1]) > WorldStore.DRY * 0.5 and (lv <= WorldStore.DRY * 0.5 or float(a[1]) < lv) and _wayIn(S, q, q, p, float(a[1]), R, d):
			lv = float(a[1])
	if lv <= WorldStore.DRY * 0.5:
		lv = _away(_around(S, q, R, d, q, q, R), own[2])
	if lv <= WorldStore.DRY * 0.5:
		lv = _seepLevel(S, q, float(own[0]), d)
	if lv <= WorldStore.DRY * 0.5:
		return WorldStore.DRY
	return _heldRound(S, q, R, lv, step)


## The same for a groove from planet point a to b, half width hw, cut depth deep: the lip is read either side of its ends and its middle, and a source further out is looked for round its middle.
static func floodLevelForSegment(S, a: Array, b: Array, depth: float, hw: float) -> float:
	if depth < K_FLOOD_MINDUG or not (floodOn() or riverFill(S)):
		return WorldStore.DRY
	var mx: float = a[0] + b[0]
	var my: float = a[1] + b[1]
	var mz: float = a[2] + b[2]
	var mn: float = sqrt(mx * mx + my * my + mz * mz)
	if mn < 1.0e-9:
		return WorldStore.DRY
	var m: Array = [mx / mn, my / mn, mz / mn]
	var ex: float = b[0] - a[0]
	var ey: float = b[1] - a[1]
	var ez: float = b[2] - a[2]
	if not floodOn():   # big rivers alone (riverFill): the river at the middle and at both ends
		return _lower(_riverLevel(S, m, hw), _lower(_riverLevel(S, a, hw), _riverLevel(S, b, hw)))
	var R: float = SimConst.PLANET_NC * SimConst.COL / (2.0 * SimMathx.PI)
	var half: float = 0.5 * sqrt(ex * ex + ey * ey + ez * ez) * R
	var sx: float = m[1] * ez - m[2] * ey   # across the groove
	var sy: float = m[2] * ex - m[0] * ez
	var sz: float = m[0] * ey - m[1] * ex
	var sn: float = sqrt(sx * sx + sy * sy + sz * sz)
	if sn < 1.0e-12:
		return floodLevelFor(S, m, half + hw, depth)
	var off: float = hw * K_LIP / R / sn
	var mid: Array = _at(S, m, 1)
	var step: int = WorldField.bakeStride()
	if float(mid[1]) > WorldStore.DRY * 0.5:
		return float(mid[1]) if bedUncapped else _held(S, _lipAlong(a, m, b, sx, sy, sz, off), float(mid[1]), step)
	var lv: float = WorldStore.overlappingWater(S, m, half + hw)
	var table: float = mid[2]
	for c in [a, m, b]:
		var end: Array = _at(S, c, step)
		lv = _lower(lv, end[1])
		table = _lower(table, end[2])
		for side in [-1.0, 1.0]:
			var px: float = c[0] + sx * off * side
			var py: float = c[1] + sy * off * side
			var pz: float = c[2] + sz * off * side
			var pn: float = sqrt(px * px + py * py + pz * pz)
			var p: Array = [px / pn, py / pn, pz / pn]
			var at: Array = _at(S, p, step)
			if float(at[1]) > WorldStore.DRY * 0.5 and (lv <= WorldStore.DRY * 0.5 or float(at[1]) < lv) and _wayIn(S, a, b, p, float(at[1]), hw, depth):
				lv = float(at[1])
	if lv <= WorldStore.DRY * 0.5:
		lv = _away(_around(S, m, half + hw, depth, a, b, hw), table)
	if lv <= WorldStore.DRY * 0.5:
		lv = _seepLevel(S, m, float(mid[0]), depth)
	if lv <= WorldStore.DRY * 0.5:
		return WorldStore.DRY
	return _held(S, _lipAlong(a, m, b, sx, sy, sz, off), lv, step)


## The depth of the flood at unit direction q whose ground (the field's and the store's) is h: the level of the water held in the holes there, less h, where positive; 0 for none. Read by WorldField.recordWater.
static func floodDepth(S, qx: float, qy: float, qz: float, h: float) -> float:
	if int(S.storeN) == 0 or not (floodOn() or riverFill(S)):
		return 0.0
	var lv: float = WorldStore.waterNowAt(S, qx, qy, qz)
	return maxf(0.0, lv - h) if lv > WorldStore.DRY * 0.5 else 0.0


## How long a pool `depth` deep in a hole of radius (or half width) `r` takes to rise, seconds: the run-in's own length, as its cue says it.
static func riseTime(depth: float, r: float) -> float:
	var half: int = mini(K_HALFMAX, int(ceil(r / SimConst.COL)) + K_PAD)
	return (depth / K_RATE + float(half) / K_FRONT) * float(WorldWater.STEP_TICKS) * SimConst.DT


## The ground-water level of a hole round the line a to b (a crater: a is b): the lowest of the biome's table at its ends and middle, or DRY.
static func tableWater(S, a: Array, b: Array) -> float:
	var t: float = _at(S, a, 1)[2]
	if a != b:
		t = _lower(t, _at(S, b, 1)[2])
		t = _lower(t, _at(S, WorldPlanet._unit([a[0] + b[0], a[1] + b[1], a[2] + b[2]]), 1)[2])
	return t


## The lowest surface round a hole's lip, on the far bake: the cap of a hole that water reaches after it was dug (store._spread).
static func lipLevel(S, a: Array, b: Array, r: float) -> float:
	var step: int = WorldField.bakeStride()
	var low: float = INF
	var pts: Array = []
	if a == b:
		pts = _lipRound(a, r)
	else:
		var R: float = SimConst.PLANET_NC * SimConst.COL / (2.0 * SimMathx.PI)
		var m: Array = WorldPlanet._unit([a[0] + b[0], a[1] + b[1], a[2] + b[2]])
		var sx: float = m[1] * (b[2] - a[2]) - m[2] * (b[1] - a[1])
		var sy: float = m[2] * (b[0] - a[0]) - m[0] * (b[2] - a[2])
		var sz: float = m[0] * (b[1] - a[1]) - m[1] * (b[0] - a[0])
		var sn: float = sqrt(sx * sx + sy * sy + sz * sz)
		if sn < 1.0e-12:
			return lipLevel(S, a, a, r)
		pts = _lipAlong(a, m, b, sx, sy, sz, r * K_LIP / R / sn)
	for p in pts:
		low = minf(low, _surface(_at(S, p, step)))
	return low


## The planet's water's cue for a pool (the old windows' "water_fill", so the run-in is still drawn and sounded): x its middle, y its level, r its half width, dug the water's depth there.
static func cuePool(S, x: float, level: float, r: float, dug: float) -> void:
	var e := SimFx._ev(S, "water_fill")
	var COL: float = SimConst.COL
	var stepS: float = float(WorldWater.STEP_TICKS) * SimConst.DT
	var half: int = mini(K_HALFMAX, int(ceil(r / COL)) + K_PAD)
	e.x = x
	e.y = level
	e.n = half * 2 + 1
	e.r = float(half) * COL
	e.spd = K_FRONT * COL / stepS
	e.k = K_RATE / stepS
	e.amount = dug
	e.dur = (dug / K_RATE + float(half) / K_FRONT) * stepS
	e.cause = "sea" if level == WorldWater.SEA_LEVEL else "water"


## The planet's water reaching burnt ground (the old windows' "water_douse", which only they sent): a hole that takes water over a scorched line puts the fire out, and the renderer steams it. x, r: the hole on
## the strip. One cue a tick for a stretch (a trench is many records), when a burnt column of the hole holds water; n is the hole's wet columns. Ground that lay under open water as the match was laid never counts: nothing burns there.
static func douse(S, x: float, r: float) -> void:
	var NC: int = SimConst.NC
	if not (S is SimState) or S.scorch.size() != NC:
		return
	var COL: float = SimConst.COL
	var half: int = mini(K_HALFMAX, int(ceil(r / COL)) + K_PAD)
	var c0: int = int(floor(SimWrap.wrap(x) / COL))
	var n: int = 0
	var burnt: bool = false
	for k in range(-half, half + 1):
		var i: int = posmod(c0 + k, NC)
		if WorldTerrain.baseAt(S, i) >= WorldWater.RESERVOIR_BASE and WorldWater.depthOf(S, i) >= WorldWater.MIN_DEPTH:
			n += 1
			burnt = burnt or S.scorch[i] >= K_DOUSE
	if not burnt:
		return
	for was in S.out.fx:
		if was.type == "water_douse" and was.tick == S.tick and absf(SimWrap.sdx(float(was.x), x)) < float(was.w):
			return
	var e := SimFx._ev(S, "water_douse")
	e.x = (float(c0) + 0.5) * COL
	e.w = float(half) * 2.0 * COL
	e.n = n


## Water shallower than this at x is waded: a body passing through it is not dragged or sunk (it still skims). False with water v2 off, unless the floor is on: wade.below is the floor's line too (rulings 2026-10-30 row 4).
static func wading(S: SimState, x: float) -> bool:
	if not (on() or K_FLOOR_ON):
		return false
	if planetWater(S):
		return WorldWater.floorDepth(S, x) < K_WADE   # the sea's and a lake's own depth (the ring's water); a hole a fight filled is never more than waded
	var d: float = S.water[int(floor(SimWrap.wrap(x) / SimConst.COL)) % SimConst.NC]
	return d < K_WADE


static var _shoreFree: bool = false   # tests only: the old reading (shore_level_check --negative-control)


## The level of the open water at column i, or NONE. Water over ground that lies below the shore line as the match was laid is the sea's (floodSource's own rule), so it never reads above sea level: a blow's
## raised apron lifts the shallows and their water for a moment, and a hole beside them must not fill to that (a village bay stood 31 above the sea that way, World 2026-11-28).
static func _openLevel(S: SimState, i: int) -> float:
	var NC: int = SimConst.NC
	var g: float = WorldTerrain.baseAt(S, i)
	if g < WorldWater.RESERVOIR_BASE:
		return WorldWater.SEA_LEVEL
	if S.water[i] >= WorldWater.MIN_DEPTH:
		var lv: float = g + WorldTerrain.lowD(S)[i] + S.water[i]
		return minf(lv, WorldWater.SEA_LEVEL) if g < WorldWater.SHORE_WET and not _shoreFree else lv
	return NONE


## Terrain changed round column c0 (half width cols): if ground in it is dug well below its original height, open (or widen) a fill window.
static func open(S: SimState, c0: int, cols: int) -> void:
	var NC: int = SimConst.NC
	var dfm: PackedFloat32Array = WorldTerrain.lowD(S)
	var deepC: int = -1
	var deepest: float = -K_MINDUG
	for k in range(-cols, cols + 1):
		var i: int = (c0 + k + NC) % NC
		if dfm[i] <= deepest:
			deepest = dfm[i]
			deepC = i
	if deepC < 0:
		return
	var hw: int = mini(K_HALFMAX, cols + K_PAD)
	var nfill: int = 0
	for w in S.waterWin:
		if w.size() > 4 and int(w[4]) == 1:
			nfill += 1
			if absi(WorldWater.colDelta(deepC, int(w[0]))) <= int(w[1]) + hw:
				w[1] = mini(K_HALFMAX, maxi(int(w[1]), absi(WorldWater.colDelta(deepC, int(w[0]))) + hw))
				w[2] = 0
				return
	if nfill >= K_MAXWIN:
		return
	# the biome's water table at the deepest hole, and the open water in reach
	var td: float = NONE
	var needNear: bool = false
	var nm: String = WorldBiomes.fineNameAt((float(deepC) + 0.5) * SimConst.COL)
	if _tableD.has(nm):
		td = _tableD[nm][0]
		needNear = _tableD[nm][1]
	var srcCol: int = -1
	var nearLevel: float = NONE
	var dugLo: int = deepC   # the dug span's two ends: open water in reach of either end feeds the whole run of dug ground (a scar joins the sea to its far end)
	var dugHi: int = deepC
	for k in range(-cols, cols + 1):
		var ik: int = (c0 + k + NC) % NC
		if dfm[ik] <= -K_MINDUG:
			dugLo = ik if absi(WorldWater.colDelta(c0, ik)) >= 0 and (WorldWater.colDelta(c0, ik) < WorldWater.colDelta(c0, dugLo)) else dugLo
			dugHi = ik if (WorldWater.colDelta(c0, ik) > WorldWater.colDelta(c0, dugHi)) else dugHi
	for d in range(0, K_REACH + 1):
		for e in [dugLo, dugHi]:
			for sgn in [1, -1]:
				var j: int = posmod(e + sgn * d, NC)
				var lv: float = _openLevel(S, j)
				if lv != NONE and WorldTerrain.baseAt(S, deepC) <= lv + K_RISE:
					srcCol = j
					nearLevel = lv
					break
			if srcCol >= 0:
				break
		if srcCol >= 0:
			break
	if srcCol < 0 and (td == NONE or needNear):
		return   # no water would come: a dry hole stays dry
	var entry: Array = [c0, hw, 0, 0, 1, S.tick, srcCol if srcCol >= 0 else deepC, nearLevel, td if (srcCol >= 0 or not needNear) else NONE, srcCol, 0]
	S.waterWin.append(entry)
	_cue(S, entry, deepest)


static func _cue(S: SimState, w: Array, dug: float) -> void:
	var e := SimFx._ev(S, "water_fill")
	var COL: float = SimConst.COL
	var stepS: float = float(WorldWater.STEP_TICKS) * SimConst.DT
	var start: int = int(w[6])
	e.x = (float(start) + 0.5) * COL
	e.y = float(w[7]) if float(w[7]) != NONE else WorldTerrain.baseAt(S, start) - float(w[8])
	e.n = int(w[1]) * 2 + 1
	e.r = float(w[1]) * COL
	e.spd = K_FRONT * COL / stepS if int(w[9]) >= 0 else 0.0   # a seeping table has no front
	e.k = K_RATE / stepS
	e.amount = absf(dug)
	e.dur = (absf(dug) / K_RATE + (float(w[1]) / K_FRONT if int(w[9]) >= 0 else 0.0)) * stepS
	e.cause = "sea" if (int(w[9]) >= 0 and float(w[7]) == WorldWater.SEA_LEVEL) else ("water" if int(w[9]) >= 0 else "table")


## One step of a fill or wave window; true when it is done and should be dropped.
static func stepWindow(S: SimState, w: Array) -> bool:
	if int(w[4]) == 2:
		return _stepWave(S, w)
	var NC: int = SimConst.NC
	var base: PackedFloat32Array = S.base
	var dfm: PackedFloat32Array = WorldTerrain.lowD(S)
	var wat: PackedFloat32Array = S.water
	var lo: int = int(w[0]) - int(w[1])
	var hi: int = int(w[0]) + int(w[1])
	var age: int = int(w[3])
	var start: int = int(w[6])
	var near: float = float(w[7])
	var td: float = float(w[8])
	var nearCol: int = int(w[9])
	var reach: float = K_FRONT * float(age + 1)
	var moved: float = 0.0
	var wetNew: int = 0
	var scorchHit: bool = false
	var pending: bool = false
	var elig := PackedByteArray()   # near water: a column is fed if it is within reach of the source or in an unbroken run of ground below the source's level that is (a dug scar joins the sea to its far end)
	if near != NONE:
		elig.resize(hi - lo + 1)
		var runStart: int = -1
		var runIn: bool = false
		for j in range(lo, hi + 2):
			var below: bool = false
			if j <= hi:
				var ii: int = posmod(j, NC)
				below = WorldTerrain.baseAt(S, ii) >= WorldWater.RESERVOIR_BASE and WorldTerrain.baseAt(S, ii) + dfm[ii] < near
			if below:
				if runStart < 0:
					runStart = j
					runIn = false
				if absi(WorldWater.colDelta(nearCol, posmod(j, NC))) <= K_REACH and WorldTerrain.baseAt(S, posmod(j, NC)) <= near + K_RISE:
					runIn = true
			elif runStart >= 0:
				if runIn:
					for q in range(runStart, j):
						elig[q - lo] = 1
				runStart = -1
	for j in range(lo, hi + 1):
		var i: int = posmod(j, NC)
		if WorldTerrain.baseAt(S, i) < WorldWater.RESERVOIR_BASE:
			continue
		var g: float = WorldTerrain.baseAt(S, i) + dfm[i]
		var tl: float = NONE
		if near != NONE and elig[j - lo] == 1:
			tl = near
			if float(absi(WorldWater.colDelta(start, i))) > reach:
				pending = true   # the front has not got here yet: the window stays open for it
				continue
		if td != NONE:
			tl = maxf(tl, WorldTerrain.baseAt(S, i) - td)
		if tl == NONE or tl <= g:
			continue
		var want: float = tl - g
		var cur: float = wat[i]
		if cur >= want:
			continue
		var add: float = minf(K_RATE, want - cur)
		if cur < WorldWater.MIN_DEPTH and cur + add >= WorldWater.MIN_DEPTH:
			wetNew += 1
			if S.scorch.size() == NC and S.scorch[i] >= K_DOUSE:
				scorchHit = true
		wat[i] = cur + add
		moved += add
	S.water = wat
	w[3] = age + 1
	if scorchHit and int(w[10]) == 0:
		w[10] = 1
		var e := SimFx._ev(S, "water_douse")   # a fill reached a scorched line: the fire goes out (the renderer's steam)
		e.x = (float(w[6]) + 0.5) * SimConst.COL
		e.w = float(w[1]) * 2.0 * SimConst.COL
		e.n = wetNew
	if moved < 0.05 and not pending:
		w[2] = int(w[2]) + 1
	else:
		w[2] = 0
	return int(w[2]) >= K_SETTLE or int(w[3]) >= K_AGEMAX


## A slam of impact energy E at x: if it lands in water standing deep enough, a ring wave pushes whatever is at the surface near it outward (rule of cool: Game Design 23b row 16), over a few steps.
static func slam(S: SimState, x: float, E: float, stood: float = NONE, stoodAt: float = NONE) -> void:
	if not on() or E < K_WAVE_E:
		return
	var NC: int = SimConst.NC
	var c: int = int(floor(SimWrap.wrap(x) / SimConst.COL)) % NC
	var depth: float = S.water[c] if stood == NONE else stood   # stood: the planet's water as it was before this blow dug (stoodAt its level)
	if depth < K_WAVE_DEPTH:
		return
	for w in S.waterWin:
		if w.size() > 4 and int(w[4]) == 2 and absi(WorldWater.colDelta(c, int(w[0]))) < 4:
			return   # a wave is already running here
	var surface: float = WorldTerrain.baseAt(S, c) + WorldTerrain.lowD(S)[c] + depth if stoodAt == NONE else stoodAt
	S.waterWin.append([c, int(ceil(K_WAVE_R / SimConst.COL)), 0, 0, 2, S.tick, SimWrap.wrap(x), K_WAVE_PUSH, K_WAVE_STEPS, surface, 0])
	var e := SimFx._ev(S, "water_wave")
	e.x = SimWrap.wrap(x)
	e.y = surface
	e.r = K_WAVE_R
	e.amount = K_WAVE_PUSH
	e.n = K_WAVE_STEPS
	e.dur = float(K_WAVE_STEPS) * float(WorldWater.STEP_TICKS) * SimConst.DT
	e.spd = K_WAVE_R / e.dur


static func _stepWave(S: SimState, w: Array) -> bool:
	var left: int = int(w[8])
	var x0: float = float(w[6])
	var surface: float = float(w[9])
	var per: float = float(w[7]) / float(K_WAVE_STEPS)
	for f in S.fighters:
		var dx: float = SimWrap.sdx(x0, f.x)
		if absf(dx) <= K_WAVE_R and absf(f.y - surface) <= K_WAVE_BAND:
			f.x = SimWrap.wrap(f.x + (1.0 if dx >= 0.0 else -1.0) * per)   # outward, a little each step: never a hold or a lift
	w[8] = left - 1
	w[3] = int(w[3]) + 1
	return int(w[8]) <= 0
