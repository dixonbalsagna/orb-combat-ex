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
static var K_FLOOD_ON: bool = false        # B1 on the planet store (water.json flood.enabled): a hole dug with a source of water near it holds water at the source's level
static var K_FLOOD_MINDUG: float = 6.0     # a hole dug less than this deep looks for no source
static var K_FLOOD_REACH: float = 1150.0   # the source is looked for this far (plus the hole's own radius) from its centre
static var K_FLOOD_RADII: int = 4          # ... at this many radii
static var K_FLOOD_BEARINGS: int = 8       # ... on this many of WorldGlobe's bearings (8 at most)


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
	K_FLOOD_ON = bool(j.flood.enabled) if j.has("flood") else false
	K_FLOOD_MINDUG = float(j.flood.minDug) if j.has("flood") else 6.0
	K_FLOOD_REACH = float(j.flood.reach) if j.has("flood") else 1150.0
	K_FLOOD_RADII = int(j.flood.radii) if j.has("flood") else 4
	K_FLOOD_BEARINGS = int(j.flood.bearings) if j.has("flood") else 8


## ===================================================================== B1 on the planet store (terrain-globe-plan.md 4.3; docs/world/low-impact-water.md section 3)
## When a crater, a trench or a groove is dug at least flood.minDug deep it looks once for a source of water round it: the sea (the base field under the shore line), a lake (World's lake records), or the biome's water
## table (water.json table, at the hole itself), at flood.bearings bearings and flood.radii radii out to flood.reach beyond its own radius. It also takes the level of any record that overlaps it and already holds water (the lowest level wins: water finds the lowest it is connected to),
## so a trench cut on from the coast fills along its length and a bowl dug in a flooded crater fills. The level goes into the record's own water slot (hashed, truncated with the store by a rollback); no source leaves
## the slot DRY and the hole dry. The read is WorldStore.waterLevelAt: the level less the ground there, where positive, inside the hole (floodDepth). Pure in the store and the field; never trapping, slowing or
## hurting anyone (Game Design 23b rows 15, 17). Off unless water.json flood.enabled.

static func floodOn() -> bool:
	if not _loaded:
		_load()
	return K_FLOOD_ON


## Tests only: set the flood without the file.
static func setFlood(on_: bool) -> void:
	if not _loaded:
		_load()
	K_FLOOD_ON = on_


## The level a source of water at unit direction p stands at (the field's own ground there, never the store's holes), or DRY: the sea at its level, a lake at its surface, a wet biome's table below the ground.
static func floodSource(S, p: Array, tableToo: bool) -> float:
	if S.planetRing == null or not (S.planetRing is Dictionary) or S.planetRing.is_empty() or not S.planetRing.has("seed"):
		return WorldStore.DRY
	var P: WorldPlanet.Planet = WorldPlanet.make(int(S.planetRing.seed))
	var F = WorldField.of(P)
	WorldField.sample(F, p[0], p[1], p[2], 1)
	var h: float = F.oh
	var fine: int = F.ofine
	if not S.fieldRecs.is_empty():
		h = WorldField.applyRecords(S, p[0], p[1], p[2], h)
	if h < WorldWater.SHORE_WET:
		return WorldWater.SEA_LEVEL
	var rd: float = WorldField.recordWater(S, p[0], p[1], p[2], h)   # (the flood's own term is not in it: floodDepth reads the store, and h here is the field's)
	if rd > 0.0:
		return h + rd
	if tableToo:
		var td: float = tableDepth(WorldClimate.fineName(fine))
		if td != NONE and not bool(_tableD[WorldClimate.fineName(fine)][1]):
			return h - td
	return WorldStore.DRY


## The lower of two levels, DRY being none: water finds the lowest level it is connected to (a hole beside the sea and a lake on the hill holds the sea's level, not the lake's).
static func _lower(a: float, b: float) -> float:
	if b <= WorldStore.DRY * 0.5:
		return a
	if a <= WorldStore.DRY * 0.5:
		return b
	return minf(a, b)


## The level a hole of radius R and depth d dug at unit direction q holds water at, or DRY. Off, or too shallow, or with no source: DRY.
static func floodLevelFor(S, q: Array, R: float, d: float) -> float:
	if not floodOn() or d < K_FLOOD_MINDUG:
		return WorldStore.DRY
	var lv: float = WorldStore.overlappingWater(S, q, R)
	lv = _lower(lv, floodSource(S, q, true))
	var b: Array = WorldGlobe.basis(q)
	for ri in range(K_FLOOD_RADII):
		var rr: float = (R + K_FLOOD_REACH) * float(ri + 1) / float(K_FLOOD_RADII)
		for bi in range(K_FLOOD_BEARINGS):
			lv = _lower(lv, floodSource(S, WorldGlobe.pointAt(q, b, bi, rr), false))
	return lv


## The same for a groove from planet point a to b, half width hw, cut depth deep: the search is round its middle, out to its half length and its width.
static func floodLevelForSegment(S, a: Array, b: Array, depth: float, hw: float) -> float:
	if not floodOn() or depth < K_FLOOD_MINDUG:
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
	var half: float = 0.5 * sqrt(ex * ex + ey * ey + ez * ez) * SimConst.PLANET_NC * SimConst.COL / (2.0 * SimMathx.PI)
	var lv: float = _lower(floodLevelFor(S, m, half + hw, depth), floodSource(S, a, true))
	return _lower(lv, floodSource(S, b, true))


## The depth of the flood at unit direction q whose ground (the field's and the store's) is h: the level of the water held in the holes there, less h, where positive; 0 for none. Read by WorldField.recordWater.
static func floodDepth(S, qx: float, qy: float, qz: float, h: float) -> float:
	if not floodOn() or int(S.storeN) == 0:
		return 0.0
	var lv: float = WorldStore.waterLevelAt(S, qx, qy, qz)
	return maxf(0.0, lv - h) if lv > WorldStore.DRY * 0.5 else 0.0


## Water shallower than this at x is waded: a body passing through it is not dragged or sunk (it still skims). False with water v2 off, unless the floor is on: wade.below is the floor's line too (rulings 2026-10-30 row 4).
static func wading(S: SimState, x: float) -> bool:
	if not (on() or K_FLOOR_ON):
		return false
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
static func slam(S: SimState, x: float, E: float) -> void:
	if not on() or E < K_WAVE_E:
		return
	var NC: int = SimConst.NC
	var c: int = int(floor(SimWrap.wrap(x) / SimConst.COL)) % NC
	var depth: float = S.water[c]
	if depth < K_WAVE_DEPTH:
		return
	for w in S.waterWin:
		if w.size() > 4 and int(w[4]) == 2 and absi(WorldWater.colDelta(c, int(w[0]))) < 4:
			return   # a wave is already running here
	var surface: float = WorldTerrain.baseAt(S, c) + WorldTerrain.lowD(S)[c] + depth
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
