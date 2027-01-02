class_name WorldStructures
## Buildings and civilians: the twin of structures.js (curH, damageBuilding, damageArea, explode, popNear,
## nearestBuilding), with a spatial index, depth rows (docs/world/buildings-in-depth.md), blast-levelled buildings that
## implode into their footprint and leave rubble heaps (its section 4c), and every death routed through
## WorldCollateral.scatter (nobody dies: docs/design/bystanders.md).

const WS: float = SimConst.WS
## The reads of "populated" are shares of the arena's lived-in structure mass, not counts of people (bystanders.md section 2; Game Design, balance-targets section 24): within a radius, 9% of the
## starting mass is "populated" (1.0); a building's own cap for the planner's care is 2% of it. data/biomes/settlements.json pop_refs {near_share, building_share}.
static func livedNearRef(S: SimState) -> float:
	return float(WorldSettle.data().get("pop_refs", {}).get("near_share", 0.09)) * maxf(S.world.mass0, 1.0)


static func buildingMassRef(S: SimState) -> float:
	return float(WorldSettle.data().get("pop_refs", {}).get("building_share", 0.02)) * maxf(S.world.mass0, 1.0)
## The nearest-building search skips buildings closer than this (the original 60, times WS: a building is WS times wider).
const NEAR_MIN: float = 60.0 * SimConst.WS
## Depth rows (a building's row field): 0 foreground, 1 the front street, 2 mid, 3 back. Until the director-chosen brunt
## (B2) replaces the incidental collision, only the front street collides with a launched fighter or is a BUILDING SMASH
## target: it is the row the prototype had on the fighter plane.
const PLANE_ROW: float = 1.0
## Blasts that are hits or impacts reach buildings this far in depth (from the plane to the nearest face); beams do not care.
static var capReach: float = 0.0   # the next area blast harms no house farther than this from its spot, along and in depth together (a landing's blast; 0: no limit)
static var capZ: float = 0.0       # that spot's depth
const Z_REACH: float = 260.0 * WS
const BEAM_Z_REACH: float = 46.0 * 75.0   # a beam runs through every row of a town's lanes (the back scenery ends at 44.5 body heights), and no farther to the side
## Spatial index: buildings by the bucket of their centre. A query reaches every bucket within r plus the widest half width.
const BUCKETS: int = 128
const MAX_HALF_W: float = 64.0 * WS / 2.0 + 8.0
# ---- implode and rubble (blast-levelled buildings, buildings-in-depth.md 4c) ----
const IMPLODE_SPEED: float = 1000.0 * WS   # the ripple's speed, units per second (cosmetic delay)
const IMPLODE_MAX_DELAY: float = 1.0
const IMPLODE_EVENT_CAP: int = 24          # building_fall events per blast; the rest fold into one summary
const BH: float = 75.0
const RUBBLE_H_FRAC: float = 0.06          # heap height as a share of the building's standing height
const RUBBLE_MIN: float = 0.5 * BH
const RUBBLE_MAX: float = 4.0 * BH
const RUBBLE_SPILL: float = 1.0            # the heap is 2 * this * w wide (a mound 2.0 w across the footprint; above about 1.1 a low chain flight lands on the heap and plan and outcome differ)
const RUBBLE_SLOPE: float = 0.6            # the heap's steepest slope (crest height is capped to it): a ramp a skid can climb (ground-contact.md)
const RUBBLE_CREST_K: float = 1.54         # the steepest slope of the (1 - u^2)^2 profile is this times crest over half width
const RUBBLE_ROW_MAX: float = 1.0          # only buildings in rows up to this leave a heap on the ground (the fighter plane's); deeper rows' heaps are the event's cosmetic ones
const RING_KEEP: float = 0.25               # a building past a blast's ring cap is left at this share of its hit points
const RUBBLE_BOWL_CAP: float = 0.3         # inside a fresh bowl the heap is at most this share of the local depth


# ---- the stages of a building's destruction (docs/world/staged-destruction.md) ----
const STAGES_PATH: String = "res://data/biomes/stages.json"
const STAGES_SCHEMA: String = "biomes.stages/1"
static var _hpAt: Array = [0.9, 0.65, 0.35]
static var _cutStage: int = 2
static var _leave: float = 0.0
static var _coreCap: float = 1.0
static var _stLoaded: bool = false
static var _stErrors: Array = []
static var _stHash: String = ""


static func stagesErrors() -> Array:
	if not _stLoaded:
		_stLoad()
	return _stErrors


static func stagesHash() -> String:
	if not _stLoaded:
		_stLoad()
	var h: String = _stHash + "+undermine:" + str(_umDrop) if _umOn else _stHash
	return h + "+beamreach:" + str(_brBh) + str(_brHit) if _brOn else h


## ---- beam_reach (stages.json beamReach): past its form's reach from the firer a beam scars a house and fells none, its own digging included ----
static var _brOn: bool = false
static var _brBh: PackedFloat64Array = PackedFloat64Array()   # units, by form
# Set by DirBeam around a beam's own harm and cleared in the same call: never carried over a tick. beamReach < 0: no limit.
static var beamReach: float = -1.0
static var beamFromX: float = 0.0
static var beamFromZ: float = 0.0
static var _brHit: PackedFloat64Array = PackedFloat64Array()   # units, by form: the circle round where it touched its enemy
static var beamHitR: float = -1.0
static var beamHitX: float = 0.0
static var beamHitZ: float = 0.0


## Checks only.
static func setBeamReach(on: bool) -> void:
	if not _stLoaded:
		_stLoad()
	_brOn = on


static func beamReachLive() -> bool:
	if not _stLoaded:
		_stLoad()
	return _brOn


## x: the firer's end. hitX, hitZ: where the beam touched its enemy (hitX < 0: nowhere).
static func beamReachOn(S: SimState, A, x: float, hitX: float = -1.0, hitZ: float = 0.0) -> void:
	if not _stLoaded:
		_stLoad()
	if _brOn and not _brBh.is_empty():
		beamReach = _brBh[clampi(int(A.tier) - 1, 0, _brBh.size() - 1)]
		beamFromX = x
		beamFromZ = float(A.z) if S.depthOn else 0.0
		var k: int = clampi(int(A.tier) - 1, 0, _brHit.size() - 1)
		beamHitR = _brHit[k] if hitX >= 0.0 and k >= 0 else -1.0
		beamHitX = hitX
		beamHitZ = hitZ


static func beamReachOff() -> void:
	beamReach = -1.0


const PAST_KEEP: float = 0.25   # a building past the limit is left at this share of its hit points


## Is b past the beam's harm: its nearest face farther from the firer than the reach, and outside the circle round the touch?
static func pastReach(b) -> bool:
	if beamReach < 0.0 or _faceDist(b, beamFromX, beamFromZ) <= beamReach:
		return false
	return beamHitR < 0.0 or _faceDist(b, beamHitX, beamHitZ) > beamHitR


static func _faceDist(b, x: float, z: float) -> float:
	return SimDetMath.hypot(maxf(0.0, absf(SimWrap.sdx(x, b.x)) - SimBox.halfX(b)), maxf(0.0, absf(b.z - z) - SimBox.halfZ(b)))


## ---- a small house whose ground is dug away (stages.json undermine; rulings-2026-12-22.md section 11) ----
static var _umOn: bool = false
static var _umDrop: float = 75.0   # units
static var holeKept: bool = false   # set and cleared inside one call (world/contact.gd): a felled pack body's landing at tiers 1 and 2 breaks no house by its hole. Never carried over a tick.
const UM_HALF: float = 600.0       # the widest a small house reaches from its middle
const UM_AT: Array = [[0.0, 0.0], [-1.0, 0.0], [1.0, 0.0], [0.0, -1.0], [0.0, 1.0]]   # the middle and the four sides, in half widths and half depths


static func underminedOn() -> bool:
	if not _stLoaded:
		_stLoad()
	return _umOn


## Tests only: the switch for this process. The file is untouched and the data hash follows the switch.
static func setUndermine(on: bool) -> void:
	if not _stLoaded:
		_stLoad()
	_umOn = on


## The furthest the ground under building bi's middle or a side has been dug below what it was built on: the planet store's marks there and the strip's.
## What the columns (or the depth rows) have taken at (x, z), read between columns and rows as WorldTerrain.groundY reads the ground: the nearest column and row alone miss a hole that lies
## between two rows, 300 units apart, and a house stood over it.
static func _digAt(S: SimState, x: float, z: float, rows: bool) -> float:
	var c: float = SimWrap.wrap(x) / SimConst.COL
	var f: float = c - floor(c)
	var i: int = int(floor(c))
	var j: int = (i + 1) % SimConst.NC
	if not rows or z == 0.0:
		return S.deform[i] + (S.deform[j] - S.deform[i]) * f
	var t: float = clampf((z - WorldTerrain.ROW_Z0) / WorldTerrain.ROW_STEP, 0.0, float(WorldTerrain.ROWS - 1))
	var k0: int = int(floor(t))
	var fz: float = t - float(k0)
	var k1: int = mini(k0 + 1, WorldTerrain.ROWS - 1)
	var a0: PackedFloat32Array = WorldTerrain.rowArr(S, k0)
	var d0: float = a0[i] + (a0[j] - a0[i]) * f
	if fz != 0.0 and k1 != k0:
		var a1: PackedFloat32Array = WorldTerrain.rowArr(S, k1)
		d0 += (a1[i] + (a1[j] - a1[i]) * f - d0) * fz
	return d0


static func holeDrop(S: SimState, bi: int, b) -> float:
	var planet: bool = S.planetGen >= 3 and "store" in S and S.frame != null and S.bDir.size() == S.buildings.size() * 3
	var rows: bool = S.depthOn and not S.deformZ.is_empty()
	var low: float = 0.0
	for at in UM_AT:
		var px: float = SimWrap.wrap(b.x + float(at[0]) * 0.5 * b.w)
		var pz: float = b.z + float(at[1]) * 0.5 * b.d
		var d: float = 0.0
		if planet and int(S.storeN) > 0:
			if float(at[0]) == 0.0 and float(at[1]) == 0.0:
				d = WorldStore.heightDelta(S, S.bDir[bi * 3], S.bDir[bi * 3 + 1], S.bDir[bi * 3 + 2])
			else:
				SimField.placeAt(S, px, pz)
				d = WorldStore.heightDelta(S, SimField.ox, SimField.oy, SimField.oz)
		d += _digAt(S, px, pz, rows)
		low = minf(low, d)
	return -low


## A dig has changed the ground within `reach` of strip x: every small house there whose ground is gone breaks now, with no wait and nothing left standing. Its people run first, as
## in any fall. Landmarks, towers and buildings of five floors and more keep their own rules. Returns how many broke. All it changes is the usual state of a fall, so a rollback
## stands the house up again.
## The houses the fight's index leaves out, found once a tick and read by every undermining call of that tick (late beams make a dozen calls in one). The key is what their places come
## from: the tick, the store, the swung frame and the walls. Not state: it only saves the pass.
static var _frontKey: Array = []
static var _frontList := PackedInt32Array()
static var frontEach: bool = false   # tests only: a pass at every call, as before
static var frontPasses: int = 0      # tests only


static func _frontHouses(S: SimState) -> PackedInt32Array:
	var key: Array = [S.get_instance_id(), S.tick, S.storeHash, S.buildings.size(), S.wallsOn, S.meetOn]
	if S.frame != null:
		var f = S.frame
		key.append_array([f.x0, f.tx, f.ty, f.tz, f.px, f.py, f.pz])
	if frontEach or key != _frontKey:
		_frontKey = key
		_frontList = PackedInt32Array()
		frontPasses += 1
		for bi in range(S.buildings.size()):
			var o = S.buildings[bi]
			if o.kind == "house" and not inBand(S, o.z, o.d, o.w):
				_frontList.append(bi)
	return _frontList


static func undermined(S: SimState, x: float, reach: float, cause) -> int:
	if not underminedOn() or holeKept or S.buildings.is_empty():
		return 0
	if cause != null and cause.hd != null and cause.hd.kind != 0 and WorldBrunt.sendTier(S, cause) <= 2:   # a pack body's own blast at tiers 1 and 2: the town keeps its houses
		return 0
	# Only a house the dig itself reaches can have lost ground to it. A dig's records lie at WorldCrater's point for its strip x, so a house whose nearest side is further than `reach` from that point's
	# depth is skipped unread. (The dig's own depth is no bound: small holes add up.)
	var fell: int = 0
	var ask: Array = []
	for bi in near(S, x, reach + UM_HALF):
		ask.append(bi)
	# And the houses the fight's index leaves out, those posed in front of the line (inBand): nothing may strike them, but their ground can still be dug away, and they stood over the hole.
	for bi in _frontHouses(S):
		var o = S.buildings[bi]
		if o.alive and absf(SimWrap.sdx(x, o.x)) <= reach + UM_HALF:
			ask.append(bi)
	for bi in ask:
		var b = S.buildings[bi]
		if not b.alive or b.kind != "house" or b.landmark > 0 or not WorldBrunt.isHouse(b):
			continue
		if absf(SimWrap.sdx(x, b.x)) - 0.5 * b.w > reach:
			continue
		# (No cut by depth: it measured from the fight's line, not from the hole, so a row of houses behind the line was never asked. holeDrop reads the ground at the house's own depth.)
		if pastReach(b) or holeDrop(S, bi, b) <= _umDrop:   # (beam_reach: a beam's digging past its reach takes no house)
			continue
		damageBuilding(S, b, b.hp, cause, "burst", x, 0.0)
		fell += 1
	return fell


## The mouths of the holes made on this tick: the store's crater and scorch records stamped S.T, newest first, [x, y, z, radius] each. A beam records its groove and its strike before its blast, so at the
## blast these are the beam's own hole. Read from state, so a rollback reads it the same. The look back is bounded (the heaps of houses that just fell lie between).
static func _holesNow(S: SimState) -> PackedFloat64Array:
	var a := PackedFloat64Array()
	if not underminedOn() or S.planetGen < 3 or not ("store" in S) or S.frame == null:
		return a
	var k: int = int(S.storeN) - 1
	var seen: int = 0
	while k >= 0 and seen < 256:
		var o: int = k * WorldStore.STRIDE
		var kd: int = int(S.store[o])
		if kd == WorldStore.KIND_CRATER or kd == WorldStore.KIND_SCORCH:
			if S.store[o + (8 if kd == WorldStore.KIND_CRATER else 7)] != S.T:
				break
			a.append_array([S.store[o + 1], S.store[o + 2], S.store[o + 3], S.store[o + 4]])
		k -= 1
		seen += 1
	return a


## Is small house bi's middle or a side inside one of those mouths?
static func _inMouth(S: SimState, holes: PackedFloat64Array, bi: int, b) -> bool:
	if holes.is_empty() or b.kind != "house" or b.landmark > 0 or not WorldBrunt.isHouse(b) or S.bDir.size() != S.buildings.size() * 3:
		return false
	var R: float = WorldStore._R()
	for at in UM_AT:
		var qx: float = S.bDir[bi * 3]
		var qy: float = S.bDir[bi * 3 + 1]
		var qz: float = S.bDir[bi * 3 + 2]
		if float(at[0]) != 0.0 or float(at[1]) != 0.0:
			SimField.placeAt(S, SimWrap.wrap(b.x + float(at[0]) * 0.5 * b.w), b.z + float(at[1]) * 0.5 * b.d)
			qx = SimField.ox
			qy = SimField.oy
			qz = SimField.oz
		for i in range(0, holes.size(), 4):
			var dx: float = (qx - holes[i]) * R
			var dy: float = (qy - holes[i + 1]) * R
			var dz_: float = (qz - holes[i + 2]) * R
			if dx * dx + dy * dy + dz_ * dz_ < holes[i + 3] * holes[i + 3]:
				return true
	return false


static func _stLoad() -> void:
	_stLoaded = true
	_stErrors = []
	var f := FileAccess.open(STAGES_PATH, FileAccess.READ)
	if f == null:
		_stErrors.append("stages.json: cannot open " + STAGES_PATH)
		return
	var j = JSON.parse_string(f.get_as_text())
	if not (j is Dictionary) or j.get("schema", "") != STAGES_SCHEMA:
		_stErrors.append("stages.json: not a %s object" % STAGES_SCHEMA)
		return
	var hp = j.get("hpAt")
	if not (hp is Array) or hp.size() != 3 or not (hp[0] > hp[1] and hp[1] > hp[2] and hp[2] > 0.0 and hp[0] < 1.0):
		_stErrors.append("stages.json: hpAt is three numbers, strictly decreasing, in (0, 1)")
		return
	var um: Dictionary = j.get("undermine", {})
	_umOn = bool(um.get("enabled", false))
	_umDrop = float(um.get("dropBh", 1.0)) * BH
	var br: Dictionary = j.get("beamReach", {})
	_brOn = bool(br.get("enabled", false))
	_brBh = PackedFloat64Array()
	for v in br.get("bh", []):
		_brBh.append(float(v) * BH)
	_brHit = PackedFloat64Array()
	for v in br.get("hitBh", []):
		_brHit.append(float(v) * BH)
	var kept: Dictionary = j.duplicate()
	kept.erase("undermine")   # its part of the hash is added by stagesHash, only while on
	kept.erase("beamReach")   # the same
	var h := SimHash.Hasher.new()
	h.text("biomes.stages")
	FighterData._canon(h, kept)
	_stHash = h.hex()
	_hpAt = [float(hp[0]), float(hp[1]), float(hp[2])]
	_cutStage = clampi(int(j.get("cutFloorsStage", 2)), 1, 3)
	_leave = clampf(float(j.get("leaveFrac", 0.0)), 0.0, 0.9)
	_coreCap = clampf(float(j.get("coreCapShare", 1.0)), 0.05, 1.0)


## The stage of a building, 0 to 4: 0 intact, 1 windows out, 2 a part gone, 3 a shell, 4 rubble (not alive). A pure function of its hit points and its
## cut floors (and so of the hashed state): Rendering calls it every frame, a seek or a late join needs nothing saved.
static func stage(b) -> int:
	if not _stLoaded:
		_stLoad()
	if not b.alive:
		return 4
	var f: float = b.hp / b.maxhp
	var s: int = 0
	if f < float(_hpAt[0]):
		s = 1
		if f < float(_hpAt[1]):
			s = 2
			if f < float(_hpAt[2]):
				s = 3
	if b.floors >= WorldBrunt.FLOORS_MIN and b.fmask != (1 << b.floors) - 1:
		s = maxi(s, _cutStage)
	elif b.floors >= WorldBrunt.FLOORS_MIN and b.fdmg.size() > 0:   # a damaged floor counts like a cut one (Game Design, section 24): the tower empties sooner, as intended
		for v in b.fdmg:
			if v > 0.0:
				s = maxi(s, _cutStage)
				break
	return s


## The most of a building's hit points one floors hit may take from its core (stages.json coreCapShare; 1 is off): a tower of a few floors does not
## fall whole to the first cut.
static func coreCap() -> float:
	if not _stLoaded:
		_stLoad()
	return _coreCap


## The share of its hit points a blast must leave a standing building (stages.json leaveFrac; 0 off).
static func leaveFrac() -> float:
	if not _stLoaded:
		_stLoad()
	return _leave


## Is the point (x, y) at depth z inside the ground or a standing building, or within `margin` of either? (The zip's exit point: margin 1 body height,
## BH.) The ground is the wrapped heightfield's height at x (heaps, craters and the rubble of a fallen building included); a building blocks inside its box
## widened by the margin, from its ground to its standing height now (curH: a damaged building or a shell is lower), when its nearest face is within
## Z_REACH in depth of z (the reach of every blast). A skyscraper's cleared floors are open where the whole margin fits in the gap (the cleared run's
## height, clear of the walls by the margin). Water does not block. Pure: no draw, no state, no event; nothing calls it yet but the zip's checks.
static func blockedAt(S: SimState, x: float, y: float, z: float = 0.0, margin: float = 75.0) -> bool:
	if y - margin < WorldTerrain.groundY(S, x, z):
		return true
	for bi in near(S, x, margin):
		var b = S.buildings[bi]
		if not b.alive:
			continue
		var dx: float = absf(SimWrap.sdx(x, b.x))
		var sq: bool = SimBox.square(b)   # turned (SimBox): the footprint as drawn, its width at this depth; square, the same sums as ever
		if sq:
			if dx > b.w * 0.5 + margin or maxf(0.0, absf(z - b.z) - b.d * 0.5) > Z_REACH:
				continue
		elif maxf(0.0, absf(z - b.z) - SimBox.halfZ(b)) > Z_REACH:
			continue
		else:
			SimBox.span(b, z, margin, 0.0)
			var off: float = SimWrap.sdx(b.x, x)
			if off < SimBox.lo or off > SimBox.hi:
				continue
		var gy: float = baseY(S, b)
		if y < gy - margin or y > gy + curH(b) + margin:
			continue
		var inner: bool = dx <= b.w * 0.5 - margin   # clear of the walls by the margin
		if not sq:
			SimBox.local(b, x, z)
			inner = absf(SimBox.u) <= b.w * 0.5 - margin
		if b.floors >= WorldBrunt.FLOORS_MIN and b.fmask != (1 << b.floors) - 1 and inner:
			var fh: float = WorldBrunt.floorH(b)
			var k: int = clampi(int(floor((y - gy) / fh)), 0, b.floors - 1)
			if not WorldBrunt.isStanding(b, k):
				var lo: int = k
				while lo > 0 and not WorldBrunt.isStanding(b, lo - 1):
					lo -= 1
				var hi: int = k
				while hi < b.floors - 1 and not WorldBrunt.isStanding(b, hi + 1):
					hi += 1
				if y - margin >= gy + float(lo) * fh and y + margin <= gy + float(hi + 1) * fh:
					continue   # inside a cleared run of floors with the whole margin in the gap: open
		return true
	return false


## Send building_stage when the building's stage is no longer s0 (taken before the damage). n: the floors lost in the step.
static func stageEmit(S: SimState, b, s0: int, cause, cx: float, n: int = 0) -> void:
	var s1: int = stage(b)
	if s1 != s0:
		SimFx.buildingStage(S, b, s0, s1, cx, WorldCrater._slot(S, cause), n, curH(b))


## Standing height shrinks with damage to 30 percent of full; a destroyed building is gone (the rubble heap is ground).
static func curH(b) -> float:
	if not b.alive:
		return 1.0
	if b.floors >= WorldBrunt.FLOORS_MIN and b.fmask != (1 << b.floors) - 1:
		# a skyscraper with floors gone stands as tall as its top standing floor
		return float(WorldBrunt.topFloor(b) + 1) * WorldBrunt.floorH(b)
	return b.h * (0.3 + 0.7 * b.hp / b.maxhp)


## The ground a building stands on: the highest ground over its footprint (T4; Rendering draws footings the same way), so a
## heap or a rim beside it never leaves it floating at one edge or half buried.
static func baseY(S: SimState, b) -> float:
	var NC: int = SimConst.NC
	var COL: float = SimConst.COL
	var own: bool = S.frame != null and b._h != null and S.bDir.size() == S.buildings.size() * 3   # a field world: the ground at its own planet point, its pad's; the strip's marks over its footprint on top
	var fg: float = SimField.buildingGround(S, b._i) if own else 0.0
	var hx: float = SimBox.halfX(b)   # the footprint as drawn (SimBox): its bounding box's columns and rows; square, w/2 and d/2 to the bit
	var hz: float = SimBox.halfZ(b)
	if S.depthOn and not S.deformZ.is_empty():   # T: the highest ground over the footprint in x and in depth (the rows inside its interval)
		var m2: float = -1.0e9
		var ca: int = int(floor((b.x - hx) / COL))
		var cb: int = int(floor((b.x + hx) / COL)) + 1
		var any: bool = false
		for k in range(WorldTerrain.ROWS):
			var zk: float = WorldTerrain.rowZOf(k)
			if zk > b.z - hz - 0.001 and zk < b.z + hz + 0.001:
				any = true
				var ar: PackedFloat32Array = WorldTerrain.rowArr(S, k)
				for c in range(ca, cb + 1):
					var ic: int = posmod(c, NC)
					m2 = maxf(m2, (fg if own else WorldTerrain.baseAt(S, ic)) + ar[ic])
		if any:
			return m2
		var ar2: PackedFloat32Array = WorldTerrain.rowArr(S, WorldTerrain.rowOfZ(b.z))
		for c in range(ca, cb + 1):
			var ic2: int = posmod(c, NC)
			m2 = maxf(m2, (fg if own else WorldTerrain.baseAt(S, ic2)) + ar2[ic2])
		return m2
	var c0: int = int(floor((b.x - hx) / COL))
	var c1: int = int(floor((b.x + hx) / COL)) + 1
	var m: float = -1.0e9
	for c in range(c0, c1 + 1):
		var i: int = posmod(c, NC)
		m = maxf(m, (fg if own else WorldTerrain.baseAt(S, i)) + S.deform[i])
	return m


## Which of the columns c0 - half .. c0 + half lie under a standing building's footing (its footprint and the one column each side
## that baseY reads)? 1 for those, 0 for the rest. The terrain relaxation leaves them alone and a heap never lands on them.
static func pinned(S: SimState, c0: int, half: int) -> PackedByteArray:
	var NC: int = SimConst.NC
	var COL: float = SimConst.COL
	var cnt: int = mini(2 * half + 1, NC)
	var out := PackedByteArray()
	out.resize(cnt)
	out.fill(0)
	var xc: float = float(c0) * COL
	for bi in near(S, xc, float(half) * COL + COL):
		var b = S.buildings[bi]
		if not b.alive:
			continue
		var hz: float = SimBox.halfZ(b)   # (SimBox: the footprint as drawn, its bounding box)
		if not is_nan(WorldTerrain.rowZ) and (WorldTerrain.rowZ < b.z - hz - 0.001 or WorldTerrain.rowZ > b.z + hz + 0.001):
			continue   # T: a building is a footing only for the rows inside its depth interval
		var hx: float = SimBox.halfX(b)
		var k0: int = int(floor((b.x - hx) / COL)) - 1
		var k1: int = int(floor((b.x + hx) / COL)) + 2
		for c in range(k0, k1 + 1):
			var k: int = posmod(c - (c0 - half), NC)
			if k < cnt:
				out[k] = 1
	return out


## Build the spatial index (once per world; off a field world the buildings never move). With places everywhere, only the buildings in the fight's band of depth: a free
## place is thousands of units off the line, its z test would drop it, and a query would walk 80 of them for nothing. A swing moves one in or out (SimSwing._poseThese).
static func buildIndex(S: SimState) -> void:
	S.bIdx = []
	for i in range(BUCKETS):
		S.bIdx.append(PackedInt32Array())
	for i in range(S.buildings.size()):
		var b = S.buildings[i]
		b.idx = i
		if not inBand(S, b.z, b.d, b.w):
			continue
		var k: int = mini(int(SimWrap.wrap(b.x) / (SimConst.W / 128.0)), BUCKETS - 1)
		S.bIdx[k].append(i)


## Does a query need a building at this depth? All do, but for places everywhere. Behind the line: out to indexBand, or the background lane's far edge if that is further (plans.indexBackBH: the first ring's row 3 stands at 3,037, past 3,000). In front of it (z positive,
## toward the camera): only a building whose FRONT FACE (z + half its depth, d) is no further than plans.indexFrontBH, as Rendering's rule tests it (it brings a building down as its front face goes from -150 to -30), so a building
## struck is one the view has not lowered. A planet-fixed building posed in front of that stands between the camera and the fight, and the first ring never lays one there (a free place has no lane; docs/world/front-limit.md).
## The pose (SimSwing._poseThese) passes the building's depth too, as the index build does: one predicate, or a rebucket would insert a building twice.
## With the walls or the meeting on (ADR 0015, S.wallsOn or S.meetOn), a building whose footprint can reach the fighters' line (its half diagonal, any turn, within
## the body's half depth of it) is indexed too: one a fighter can touch is drawn and struck, and met (SimFighter.contactLine), never
## hidden by the front limit; Rendering's see-through model answers the view. w is its width (0: d alone). SimSwing._poseThese has
## the same sums.
static func inBand(S: SimState, z: float, d: float = 0.0, w: float = 0.0) -> bool:
	if S.bFirst == 0:
		return true
	if not (z >= -WorldPlan.indexBack(float(SimSwing.data().indexBand))):
		return false
	return z + 0.5 * d <= WorldPlan.indexFront() or ((S.wallsOn or S.meetOn) and z - (SimBox.halfDiag(w, d) if w > 0.0 else 0.5 * d) <= SimDepth.rz)


## How many buildings a share of "all of them" counts: the first ring's, since a far town isn't in this fight's budget.
static func ringCount(S: SimState) -> int:
	return S.bFirst if S.bFirst > 0 else S.buildings.size()


## The indices of the buildings whose centres are within r + the widest half width of x, in bucket order (then index).
static func near(S: SimState, x: float, r: float) -> Array:
	var out: Array = []
	var reach: float = r + maxf(MAX_HALF_W, WorldSettle.widestDiag() + 8.0)   # the data's widest footprint turned as far as a swing can turn it (its half diagonal), so a landmark is never missed
	if reach * 2.0 >= SimConst.W:
		for i in range(S.buildings.size()):
			out.append(i)
		return out
	var bw: float = SimConst.W / 128.0   # a bucket is a 128th of the arena
	var k0: int = int(floor((SimWrap.wrap(x) - reach) / bw))
	var k1: int = int(floor((SimWrap.wrap(x) + reach) / bw))
	for k in range(k0, k1 + 1):
		for i in S.bIdx[posmod(k, BUCKETS)]:
			out.append(i)
	return out


## L3: the standing buildings whose x extent can meet a flight from xa to xb (padded by pad), as indices in ascending order. Made once
## per flight or per tick; the sweep then tests only these.
static func along(S: SimState, xa: float, xb: float, pad: float) -> Array:
	var d: float = SimWrap.sdx(xa, xb)
	var mid: float = SimWrap.wrap(xa + d * 0.5)
	var half: float = absf(d) * 0.5 + pad
	var out: Array = []
	for bi in near(S, mid, half):
		var b = S.buildings[bi]
		if b.alive and absf(SimWrap.sdx(mid, b.x)) - SimBox.halfX(b) <= half:   # (SimBox: its bounding box)
			out.append(bi)
	out.sort()
	return out


## The earliest crossing of the segment (x0, y0, z0) to (x1, y1, z1) by a body of half extents (rx, ry, rz), y its feet (it spans y to y + 2 ry), against the boxes of the
## buildings in list (a footprint in x and z, from the ground it stands on to its standing top): the slab method, one division an
## axis, no trigonometry. Ties go to the lower index. A box the body already overlaps at the start is reported at t = 0 with the
## face of least penetration, or skipped when skipInside is set (the hit test: a body leaving the building it just crossed).
## Returns {"hit": false} or {"hit": true, "b", "t" (0 to 1), "x", "y", "z", "face" ("end", "top", "bottom", "front", "back"), "nx", "nz"}.
static func sweep(S: SimState, list: Array, x0: float, y0: float, z0: float, x1: float, y1: float, z1: float, rx: float, ry: float, rz: float, skipInside: bool = false) -> Dictionary:
	var best: Dictionary = {"hit": false}
	var bt: float = 2.0
	var d0: float = SimWrap.sdx(x0, x1)
	var d1: float = y1 - y0
	var d2: float = z1 - z0
	for bi in list:
		var b = S.buildings[bi]
		if not b.alive:
			continue
		if not SimBox.square(b):   # turned (SimBox): the footprint as drawn, its own slabs
			var hr: Dictionary = _sweepTurned(S, b, bi, x0, y0, z0, d0, d1, d2, rx, ry, rz, skipInside)
			if hr.hit and float(hr.t) < bt:
				bt = float(hr.t)
				best = hr
			continue
		var cx: float = SimWrap.sdx(x0, b.x)
		var gy: float = baseY(S, b)
		var lo0: float = cx - b.w * 0.5 - rx
		var hi0: float = cx + b.w * 0.5 + rx
		var lo1: float = gy - 2.0 * ry   # y is the body's feet (the sim's point: standing is y == groundY): the body spans y to y + 2 ry
		var hi1: float = gy + curH(b)
		var lo2: float = b.z - b.d * 0.5 - rz
		var hi2: float = b.z + b.d * 0.5 + rz
		var inside: bool = lo0 <= 0.0 and 0.0 <= hi0 and lo1 <= y0 and y0 <= hi1 and lo2 <= z0 and z0 <= hi2
		var t: float = 0.0
		var axis: int = -1
		var sgn: float = 0.0
		if inside:
			if skipInside:
				continue
			var pen0: float = minf(0.0 - lo0, hi0 - 0.0)
			var pen1: float = minf(y0 - lo1, hi1 - y0)
			var pen2: float = minf(z0 - lo2, hi2 - z0)
			if pen0 <= pen1 and pen0 <= pen2:
				axis = 0
				sgn = -1.0 if (0.0 - lo0) < (hi0 - 0.0) else 1.0
			elif pen1 <= pen2:
				axis = 1
				sgn = -1.0 if (y0 - lo1) < (hi1 - y0) else 1.0
			else:
				axis = 2
				sgn = -1.0 if (z0 - lo2) < (hi2 - z0) else 1.0
		else:
			var tmin: float = 0.0
			var tmax: float = 1.0
			var miss: bool = false
			for a in range(3):
				var p: float = 0.0 if a == 0 else (y0 if a == 1 else z0)
				var dd: float = d0 if a == 0 else (d1 if a == 1 else d2)
				var lo: float = lo0 if a == 0 else (lo1 if a == 1 else lo2)
				var hi: float = hi0 if a == 0 else (hi1 if a == 1 else hi2)
				if absf(dd) < 1.0e-9:
					if p < lo or p > hi:
						miss = true
						break
					continue
				var ta: float = (lo - p) / dd
				var tb: float = (hi - p) / dd
				var sg: float = -1.0
				if ta > tb:
					var tt: float = ta
					ta = tb
					tb = tt
					sg = 1.0
				if ta > tmin:
					tmin = ta
					axis = a
					sgn = sg
				if tb < tmax:
					tmax = tb
				if tmin > tmax:
					miss = true
					break
			if miss or axis < 0:
				continue
			t = tmin
		if t < bt:
			bt = t
			var face: String = "end" if axis == 0 else ("top" if axis == 1 and sgn > 0.0 else ("bottom" if axis == 1 else ("front" if sgn > 0.0 else "back")))
			best = {"hit": true, "b": bi, "t": t, "x": SimWrap.wrap(x0 + d0 * t), "y": y0 + d1 * t, "z": z0 + d2 * t, "face": face, "nx": sgn if axis == 0 else 0.0, "nz": sgn if axis == 2 else 0.0}
			if axis != 1:   # a wall: its axis (0 its ends, 1 its front and back) and outward sign, as SimBox reads them
				best["k"] = 0 if axis == 0 else 1
				best["sg"] = sgn
	return best


## sweep's test of one turned building: the slabs of its footprint as drawn (SimBox.axis, 4 of them) and its height. Returns {"hit": false} or sweep's hit, with "k" (the axis: 0 its ends, 1 its front and back, 2 and 3 a corner) and "sg"
## (the sign) for a wall, and "nx", "nz" the face's outward normal in the strip. A body that starts inside is put out through the face of least penetration, or skipped when skipInside is set.
static func _sweepTurned(S: SimState, b, bi: int, x0: float, y0: float, z0: float, d0: float, d1: float, d2: float, rx: float, ry: float, rz: float, skipInside: bool) -> Dictionary:
	var px: float = SimWrap.sdx(b.x, x0)   # the body from the building's centre
	var pz: float = z0 - b.z
	var gy: float = baseY(S, b)
	var lo1: float = gy - 2.0 * ry
	var hi1: float = gy + curH(b)
	var nax: int = SimBox.axes(b)
	var inside: bool = lo1 <= y0 and y0 <= hi1
	var penP: float = INF
	var pk: int = 0
	var psg: float = -1.0
	for a in range(nax):
		SimBox.axis(b, a, rx, rz)
		var p: float = px * SimBox.nx + pz * SimBox.nz
		var hw: float = SimBox.hw
		if p < -hw or p > hw:
			inside = false
		elif hw - absf(p) < penP:
			penP = hw - absf(p)
			pk = a
			psg = -1.0 if p < 0.0 else 1.0
	var t: float = 0.0
	var axis: int = -1   # 0 to 3 the footprint's slabs, 4 its height
	var sgn: float = 0.0
	if inside:
		if skipInside:
			return {"hit": false}
		var pen1: float = minf(y0 - lo1, hi1 - y0)
		if penP <= pen1:
			axis = pk
			sgn = psg
		else:
			axis = 4
			sgn = -1.0 if (y0 - lo1) < (hi1 - y0) else 1.0
	else:
		var tmin: float = 0.0
		var tmax: float = 1.0
		for a in range(nax + 1):
			var p2: float
			var dd: float
			var lo: float
			var hi: float
			if a < nax:
				SimBox.axis(b, a, rx, rz)
				p2 = px * SimBox.nx + pz * SimBox.nz
				dd = d0 * SimBox.nx + d2 * SimBox.nz
				hi = SimBox.hw
				lo = -hi
			else:
				p2 = y0
				dd = d1
				lo = lo1
				hi = hi1
			var an: int = a if a < nax else 4
			if absf(dd) < 1.0e-9:
				if p2 < lo or p2 > hi:
					return {"hit": false}
				continue
			var ta: float = (lo - p2) / dd
			var tb: float = (hi - p2) / dd
			var sg: float = -1.0
			if ta > tb:
				var tt: float = ta
				ta = tb
				tb = tt
				sg = 1.0
			if ta > tmin:
				tmin = ta
				axis = an
				sgn = sg
			if tb < tmax:
				tmax = tb
			if tmin > tmax:
				return {"hit": false}
		if axis < 0:
			return {"hit": false}
		t = tmin
	var hit: Dictionary = {"hit": true, "b": bi, "t": t, "x": SimWrap.wrap(x0 + d0 * t), "y": y0 + d1 * t, "z": z0 + d2 * t}
	if axis == 4:
		hit["face"] = "top" if sgn > 0.0 else "bottom"
		hit["nx"] = 0.0
		hit["nz"] = 0.0
		return hit
	SimBox.normal(b, axis, sgn)
	hit["face"] = "end" if axis == 0 else ("corner" if axis > 1 else ("front" if sgn > 0.0 else "back"))
	hit["nx"] = SimBox.nx
	hit["nz"] = SimBox.nz
	hit["k"] = axis
	hit["sg"] = sgn
	return hit


## The surface under a body at (x, z): the ground, or the roof of a standing building whose footprint holds (x, z) (grown by rx) and whose top is
## at or below y + up (the body is on it or above it). {"y": height of the surface, "kind": "ground" or "roof", "b": the building's index or -1}.
## Rendering's fighter shadow reads it. A pure read. among: the only buildings to test, for a caller that knows nothing else can hold (x, z) (the juggle's landing forecast); null, every building near.
static func standingAt(S: SimState, x: float, y: float, z: float, rx: float = 0.0, up: float = 6.0, among = null) -> Dictionary:
	var best_y: float = WorldTerrain.groundY(S, x, z)
	var out: Dictionary = {"y": best_y, "kind": "ground", "b": -1}
	for bi in (near(S, x, rx) if among == null else among):
		var b = S.buildings[bi]
		if not b.alive:
			continue
		if SimBox.square(b):
			if absf(SimWrap.sdx(x, b.x)) > b.w * 0.5 + rx or absf(z - b.z) > b.d * 0.5 + rx:
				continue
		elif not SimBox.meets(b, x, z, rx, rx):   # turned (SimBox): the footprint as drawn
			continue
		var top: float = baseY(S, b) + curH(b)
		if top <= y + up and top > best_y:
			best_y = top
			out = {"y": top, "kind": "roof", "b": bi}
	return out


## "The nearest face" (docs/design/depth.md): the face of the building nearest to a body at (x, y, z) within reach units in plan, or {}.
## {"b": index, "d": plan distance to the face (0 inside the footprint), "face": "front" (toward the camera), "back" or "end", "nx", "nz": the face's
## outward normal, the way the body is pushed off it}. A body above a building's standing top has no face on that building; a fallen
## building has none. Ties go to the lower index. A pure read.
static func nearestFace(S: SimState, x: float, y: float, z: float, reach: float) -> Dictionary:
	var best: Dictionary = {}
	var bd: float = reach
	for bi in near(S, x, reach):
		var b = S.buildings[bi]
		if not b.alive:
			continue
		var gy: float = baseY(S, b)
		if y > gy + curH(b):
			continue
		var ex: float = SimWrap.sdx(x, b.x)   # the building's centre minus the body's
		var dx: float
		var dz: float
		var d: float
		var sq: bool = SimBox.square(b)
		if sq:
			dx = maxf(absf(ex) - b.w * 0.5, 0.0)
			dz = maxf(absf(z - b.z) - b.d * 0.5, 0.0)
			d = sqrt(dx * dx + dz * dz)
		else:   # turned (SimBox): the distance in plan to the footprint as drawn, and past its ends and past its front or back
			d = SimBox.gap(b, x, z)
			dx = SimBox.gu
			dz = SimBox.gv
		if d > bd or (not best.is_empty() and d == bd and bi > int(best.b)):
			continue
		bd = d
		var fz: float = z - b.z   # positive: the body is nearer the camera than the building's middle
		var face: String
		var nx: float = 0.0
		var nz: float = 0.0
		if not sq:
			SimBox.local(b, x, z)
			var lu: float = SimBox.u
			var lv: float = SimBox.v
			var isEnd: bool = dx > dz or (dx == dz and dx > 0.0)
			face = "end" if isEnd else ("front" if lv >= 0.0 else "back")
			SimBox.normal(b, 0 if isEnd else 1, (-1.0 if lu < 0.0 else 1.0) if isEnd else (1.0 if lv >= 0.0 else -1.0))
			nx = SimBox.nx
			nz = SimBox.nz
		elif dx > dz or (dx == dz and dx > 0.0):
			face = "end"
			nx = -1.0 if ex > 0.0 else 1.0
		elif fz >= 0.0:
			face = "front"
			nz = 1.0
		else:
			face = "back"
			nz = -1.0
		best = {"b": bi, "d": d, "face": face, "nx": nx, "nz": nz}
	return best


## The index of the lowest building whose box the body overlaps right now, or -1.
static func blocked(S: SimState, x: float, y: float, z: float, rx: float, ry: float, rz: float) -> int:
	for bi in along(S, x, x, rx):
		var b = S.buildings[bi]
		var gy: float = baseY(S, b)
		var inPlan: bool = SimBox.meets(b, x, z, rx, rz) if not SimBox.square(b) else (absf(SimWrap.sdx(x, b.x)) <= b.w * 0.5 + rx and z >= b.z - b.d * 0.5 - rz and z <= b.z + b.d * 0.5 + rz)   # turned (SimBox): the footprint as drawn
		if inPlan and y >= gy - 2.0 * ry and y <= gy + curH(b):
			return bi
	return -1


## Depth from the fighter plane to the building's nearest face.
static func dz(b) -> float:
	return maxf(0.0, absf(b.z) - SimBox.halfZ(b))   # (SimBox: the footprint as drawn, its bounding box)


## local: the damage is a brunt's local floor damage (its people are handled by the floors), so only the collapse below applies.
static func damageBuilding(S: SimState, b, d: float, cause, mode: String = "burst", cx: float = 0.0, evt: float = 0.0, local: bool = false, keep: float = 0.0) -> void:
	# keep (the beam tier gate, balance-targets.md §15): the blow leaves the building standing at keep x maxhp at least.
	if keep > 0.0:
		d = SimMathx.jmin(d, b.hp - keep * b.maxhp)
	if not b.alive or d <= 0.0:
		return
	var s0: int = stage(b)
	var first: bool = WorldCollateral.occupied(S, b)   # lived-in and untouched: this blow empties it
	b.hp -= d
	if first:
		WorldCollateral.emptied(S, b, cause)
	if b.popAlive > 0.0 and not local:
		WorldCollateral.scatter(S, b.idx, b.popAlive, cause, evt, cx)   # a building's first damage empties it: they stream out and run (docs/design/bystanders.md)
	var gy: float = baseY(S, b)
	if b.hp <= 0.0:
		b.alive = false
		S.world.structuresLost += 1.0
		WorldCollateral.fell(S, b, cause)   # the meters read the city wrecked: menace and power, anguish, the budget (bystanders.md sections 3 and 4)
		if S.formsOn:   # forms: what fell and who brought it down, for the hero's Witness fill (sim/core/forms.gd; CD-05: the city wrecked, not the dead)
			SimForms.wrecked(S, b, cause)
		if b.popAlive > 0.0:
			WorldCollateral.scatter(S, b.idx, b.popAlive, cause, evt, cx, -1, "flung")   # a building that falls kills no one: whoever is still inside is thrown clear
		b.popAlive = 0.0
		SimFx.debris(S, b.x, gy + b.h * 0.5, 14, "#77808f" if b.kind == "tower" else "#8a6a4a", 620.0)
		SimFx.dust(S, b.x, gy, 5, "#a89f92")
		if b.h > 200.0:
			SimFx.shake(S, 10.0, b.x)
		var heap: float = _heap(S, b)
		var delay: float = 0.0
		if mode == "implode":
			delay = clampf(absf(SimWrap.sdx(cx, b.x)) / IMPLODE_SPEED, 0.0, IMPLODE_MAX_DELAY)
			if S.world.fallTick != float(S.tick):
				S.world.fallTick = float(S.tick)
				S.world.fallN = 0.0
				S.world.fallFold = 0.0
		if mode != "implode" or S.world.fallN < float(IMPLODE_EVENT_CAP):
			S.world.fallN += 1.0
			SimFx.buildingFall(S, b.idx, b.x, b.z, b.w, b.h, mode, delay, cx, heap, 1.0, b.landmark > 0 and not WorldSettle.noTarget(b.landmark), _heapR)   # a barred landmark falls as any building: nothing extra follows (RL-519)
		else:
			S.world.fallFold += 1.0
	else:
		SimFx.debris(S, b.x, gy + curH(b), 4, "#77808f", 300.0)
	if not local:   # (a collapse called by a floors path is reported by that path)
		stageEmit(S, b, s0, cause, cx)


## Bring building b down now (its hp is spent): everything left in it is lost or flees, and it falls in the given mode.
static func collapse(S: SimState, b, cause, mode: String, cx: float, evt: float) -> void:
	b.hp = minf(b.hp, 0.0)
	damageBuilding(S, b, 0.001, cause, mode, cx, evt, true)


## The radius (on the ground) of the record the last _heap laid, 0 when it laid none: read at once, for the building_fall cue (rubbleR). Not sim state: nothing reads it later.
static var _heapR: float = 0.0


## The heap a fallen building leaves: a smooth mound over its footprint, added to the ground (S.deform) and recorded in
## S.rubble. Only buildings in the fighter plane's rows (RUBBLE_ROW_MAX) add to the ground: the planet has one heightfield,
## and a heap from a building 38 fighter heights behind the plane used to stack with the front rows' on the plane itself
## (docs/world/terrain-audit.md). The mound is gentle (crest capped to RUBBLE_SLOPE), skips columns under standing buildings,
## and is relaxed to the angle of repose. Inside a fresh bowl it is capped so it never quietly rebuilds the crater. Returns the
## crest height (the cosmetic heap for a deeper row).
static func _heap(S: SimState, b) -> float:
	_heapR = 0.0
	if WorldCraters.globeHeapRecords() and WorldCrater._globeLive(S) and not S.depthOn:
		return _heapRecord(S, b)
	if not S.depthOn or S.deformZ.is_empty():
		return _heapRow(S, b, false)
	# T: the heap goes on the rows strictly inside the footprint's depth interval (never on a street's row, so a carriageway stays
	# flat), once on each; a footprint with no row inside leaves only the cosmetic heap
	var H: float = 0.0
	for k in range(WorldTerrain.ROWS):
		var zk: float = WorldTerrain.rowZOf(k)
		if zk > b.z - SimBox.halfZ(b) and zk < b.z + SimBox.halfZ(b):
			var kk: int = WorldTerrain.enterRow(S, k)
			H = maxf(H, _heapRow(S, b, true))
			WorldTerrain.leaveRow(S, kk)
	if H <= 0.0:
		H = minf(clampf(RUBBLE_H_FRAC * b.h, RUBBLE_MIN, RUBBLE_MAX), RUBBLE_SLOPE * RUBBLE_SPILL * (2.0 * SimBox.halfX(b)) / RUBBLE_CREST_K)
	return H


## Heaps as records (craters.json globe.heapRecords; docs/world/heaps-as-records.md): the fallen house's rubble at its own planet point, so it turns with the planet under the line. The same size as the strip's mound (as wide as the
## house each way from its middle, the crest a share of its height, never steeper than RUBBLE_SLOPE, low inside a fresh bowl), round, and from any row. Its radius stops at the nearest standing building's footprint, so no
## neighbour is lifted; with no room, no heap. Returns the crest height.
## Sizes are on the ground, not on the strip map, where a width along the line covers cos(z / R) of the ground it says: the house's true width is its width x that cosine at where it was laid (frame0, as SimBox.footIn reads it),
## and a neighbour's clearance along the line is narrowed the same way at the house's depth now.
static func _heapRecord(S: SimState, b) -> float:
	var q: PackedFloat64Array = S.bDir
	var i: int = b.idx
	var radius: float = RUBBLE_SPILL * b.w * _mapCos(S, i)
	var zc: float = maxf(SimDetMath.cos(b.z / SimField.R), 0.1)
	for j in near(S, b.x, (radius + maxf(MAX_HALF_W, WorldSettle.widestDiag() + 8.0)) / zc):   # (in the strip's own units: a far neighbour's map width is wider than its true one)
		var o = S.buildings[j]
		if j == i or not o.alive or o.fmask == 0:
			continue
		var dx: float = maxf(0.0, absf(SimWrap.sdx(b.x, o.x)) - SimBox.halfX(o)) * zc
		var dz: float = maxf(0.0, absf(o.z - b.z) - SimBox.halfZ(o))
		radius = minf(radius, sqrt(dx * dx + dz * dz))
	var H: float = minf(clampf(RUBBLE_H_FRAC * b.h, RUBBLE_MIN, RUBBLE_MAX), RUBBLE_SLOPE * radius / RUBBLE_CREST_K)
	if 3 * i + 2 >= q.size():
		return H
	var here: float = WorldStore.heightDelta(S, q[3 * i], q[3 * i + 1], q[3 * i + 2])
	if here < -0.5 * H:
		H = minf(H, RUBBLE_BOWL_CAP * (-here))
	if radius < 0.5 * BH or H <= 0.0:
		return maxf(H, 0.0)
	if WorldStore.addHeap(S, [q[3 * i], q[3 * i + 1], q[3 * i + 2]], radius, H, S.T, -1) >= 0:
		_heapR = radius
	return H


## How much of its strip-map width a building covers on the ground: cos of its angle from the first line (frame0), where the map was laid; its depth is true already. 1 with no frame or no planet point.
static func _mapCos(S: SimState, i: int) -> float:
	var f0 = S.frame0
	if f0 == null or 3 * i + 2 >= S.bDir.size():
		return 1.0
	var a: float = S.bDir[3 * i] * (f0.ty * f0.pz - f0.tz * f0.py) + S.bDir[3 * i + 1] * (f0.tz * f0.px - f0.tx * f0.pz) + S.bDir[3 * i + 2] * (f0.tx * f0.py - f0.ty * f0.px)
	return sqrt(maxf(0.0, 1.0 - a * a))


static func _heapRow(S: SimState, b, anyRow: bool) -> float:
	var NC: int = SimConst.NC
	var COL: float = SimConst.COL
	var half: float = RUBBLE_SPILL * (2.0 * SimBox.halfX(b))   # (SimBox: its width along the strip as drawn)
	var H: float = minf(clampf(RUBBLE_H_FRAC * b.h, RUBBLE_MIN, RUBBLE_MAX), RUBBLE_SLOPE * half / RUBBLE_CREST_K)
	var c0: int = int(floor(SimWrap.wrap(b.x) / COL))
	var here: float = S.deform[c0]
	if here < -0.5 * H:
		H = minf(H, RUBBLE_BOWL_CAP * (-here))
	if H <= 0.0 or (b.row > RUBBLE_ROW_MAX and not anyRow):
		return maxf(H, 0.0)
	var n: int = int(ceil(half / COL))
	var pin: PackedByteArray = pinned(S, c0, n)
	var lim: float = WorldCrater.REPOSE_SLOPE * COL
	for k in range(-n, n + 1):
		var i: int = (c0 + k + NC) % NC
		var u: float = absf(float(k) * COL) / half
		if u >= 1.0 or pin[k + n] == 1:
			continue
		# the mound tapers toward a standing building's footing, so it never leaves a wall against it
		var gap: int = 1000
		for q in range(-n, n + 1):
			if pin[q + n] == 1:
				gap = mini(gap, absi(q - k))
		var t: float = 1.0 - u * u
		var add: float = minf(H * t * t, float(gap) * RUBBLE_SLOPE * COL)
		var v: float = minf(WorldCrater.DEFORM_CEIL, S.deform[i] + add)
		var got: float = v - S.deform[i]
		S.deform[i] = v
		S.rubble[i] += got
	WorldCrater.relax(S, c0, n + WorldCrater.REPOSE_PAD)
	WorldTerrain.lowRefresh(S, c0, n + WorldCrater.REPOSE_PAD)
	return H


## Standing buildings whose footprint is within r and whose top reaches y - 0.6 r take dmg (30 percent at r); trees
## within 0.7 r burn when y is less than r above their ground. A hit, impact or blast reaches only buildings within
## Z_REACH in depth of the plane; a beam (beam = true) ignores depth. The buildings levelled by it implode. evt is the
## caller's set-piece token for the collateral allowance (0 for none).
## capLeft and keep (the beam tier gate): once this call has levelled capLeft buildings, each further one is left standing
## at keep x maxhp. capLeft -1 is no cap. Returns the number of buildings the call levelled.
## reachMul: the area's growth by the causing fighter's tier (docs/world/structure-reach.md): -1 takes cause.ld.reach, a number
## uses that (the beam's path samples pass 1.0: the beam has its own tier gate). The whole blast scales, its falloff too.
## ringCap (cause.ld.reachRingCap, -1 off): at most this many buildings levelled beyond the old reach per call.
## treeMode (the signature variant row's `trees`, docs/combat/biomes.md section 2): what the trees the area reaches become. "area" (the default) is what it always was: felled, with the fire cue. "burn": felled and charred
## (burn 1: the tree view draws a charred stump), with the fire cue. "fell": felled, no fire. "snap": felled with the crowns dropping (a debris cue at the crown), no fire. "none": the trees stand.
## A felled pack body's landing (WorldBrunt.packScope; set and cleared round the one call by packArea): 0 every building the area reaches, 1 none, 2 only those within _bowlR of (the blast's x, _bowlZ). Trees and fire are as ever.
static var _scope: int = 0
static var _bowlR: float = 0.0
static var _bowlZ: float = 0.0
static var _spare: int = -1   # the house this launch holed (WorldBrunt.holedBy)


## damageArea for a landing of f sent by `by`: as any landing, or with buildings held back by the pack's rule (and always without the house his own roof send holed). bowl: the radius of the bowl (or the trench's half width) it made.
static var _round: bool = false   # set for one call by bodyArea: the blow's circle reaches into depth as far as along the street, and no farther


## craters.json bodyDepth: a thrown body's landing and skid take only what they pass near, not everything far behind it.
static func bodyDepthOn() -> bool:
	var P: Dictionary = WorldCraters.parsed()
	return P.has("bodyDepth") and bool(P.bodyDepth.get("enabled", false))


## damageArea for a thrown body's own blow at depth z (the body's). With bodyDepth off it is the plain call.
static func bodyArea(S: SimState, x: float, y: float, r0: float, dmg: float, by, evt: float, z: float) -> int:
	_round = bodyDepthOn()
	var n: int = damageArea(S, x, y, r0, dmg, by, false, evt, -1, 0.0, -1.0, "area", z if _round else NAN)
	_round = false
	return n


static func packArea(S: SimState, f, by, x: float, y: float, r0: float, dmg: float, bowl: float, evt: float = 0.0) -> void:
	_scope = WorldBrunt.packScope(S, f, by)
	_bowlR = bowl
	_bowlZ = f.z
	_spare = WorldBrunt.holedBy(f)
	bodyArea(S, x, y, r0, dmg, by, evt, f.z)
	_scope = 0
	_spare = -1


static func damageArea(S: SimState, x: float, y: float, r0: float, dmg: float, cause, beam: bool = false, evt: float = 0.0, capLeft: int = -1, keep: float = 0.0, reachMul: float = -1.0, treeMode: String = "area", zAt: float = NAN) -> int:
	SimField.far()
	WorldCollateral.shelterScope(1)   # every scatter in it asks for shelter from x: its candidates are read once (WorldCollateral.shelter)
	var r: int = _damageAreaRead(S, x, y, r0, dmg, cause, beam, evt, capLeft, keep, reachMul, treeMode, zAt)
	WorldCollateral.shelterScope(-1)
	SimField.near()
	return r


static func _damageAreaRead(S: SimState, x: float, y: float, r0: float, dmg: float, cause, beam: bool = false, evt: float = 0.0, capLeft: int = -1, keep: float = 0.0, reachMul: float = -1.0, treeMode: String = "area", zAt: float = NAN) -> int:
	var levelled: int = 0
	S.world.fallTick = -1.0
	var tf: float = 1.0
	var ringCap: int = -1
	if reachMul >= 0.0:
		tf = reachMul
	elif cause != null and "ld" in cause and cause.ld != null:
		tf = float(cause.ld.reachStructure[clampi(int(cause.tier), 1, 4) - 1])
		ringCap = int(cause.ld.reachRingCap)
	var r: float = r0 * tf
	var ringLevelled: int = 0
	var cap: float = capReach   # taken by this call alone
	capReach = 0.0
	var zc: float = float(cause.z) if (S.depthOn and cause != null and "z" in cause) else 0.0
	var holes: PackedFloat64Array = _holesNow(S) if capLeft >= 0 else PackedFloat64Array()
	for bi in near(S, x, r):
		var b = S.buildings[bi]
		if not b.alive or WorldSettle.noTarget(b.landmark):   # RL-242: a landmark barred by c09 (school, hospital, place of worship) takes no area damage: out of every blast and fall, a data fact and nothing to see
			continue
		if bi == _spare:
			continue
		if _scope != 0 and (_scope == 1 or SimDetMath.hypot(maxf(0.0, absf(SimWrap.sdx(x, b.x)) - SimBox.halfX(b)), maxf(0.0, absf(_bowlZ - b.z) - SimBox.halfZ(b))) > _bowlR):
			continue   # a felled pack body's landing: no building, or only one its bowl reaches (the footprint within the radius)
		if cap > 0.0 and SimDetMath.hypot(maxf(0.0, absf(SimWrap.sdx(x, b.x)) - b.w / 2.0), maxf(0.0, absf(capZ - b.z) - SimBox.halfZ(b))) > cap:
			continue
		var d: float = absf(SimWrap.sdx(x, b.x)) - b.w / 2.0
		if d > r:
			continue
		if not is_nan(zAt) and not S.depthOn:   # with depth on a beam has no depth of its own yet (oz, zs are never set): the rule below measures from the firer
			# A beam's pass (craters.json beamDepth): it harms what it passes near, measured from its own depth at the spot, not every row behind it.
			var bg: float = maxf(0.0, absf(zAt - b.z) - SimBox.halfZ(b)) / (1.0 if _round else WorldCraters.beamDepthReach(int(cause.tier) if (cause != null and "tier" in cause) else 1))
			d = SimDetMath.hypot(maxf(d, 0.0), bg)
			if d > r:
				continue
		elif S.depthOn and not beam:
			# L3: a blast reaches a building by its distance in plan, from the blast's depth to the footprint's nearest point
			var gz: float = maxf(0.0, absf(zc - b.z) - b.d * 0.5)
			d = SimDetMath.hypot(maxf(d, 0.0), gz)
			if d > r:
				continue
		elif not beam and dz(b) > Z_REACH:
			continue
		elif beam and dz(b) > BEAM_Z_REACH:
			continue
		var top: float = baseY(S, b) + curH(b)
		if y - r * 0.6 > top:
			continue
		var lost0: float = S.world.structuresLost
		var inRing: bool = d > r0
		var own: bool = _inMouth(S, holes, bi, b)   # a small house in the beam's own hole is outside its level limit: not held by it, not counted (rulings-2026-12-22.md section 11)
		var kp: float = keep if (capLeft >= 0 and levelled >= capLeft and not own) else 0.0
		if inRing and ringCap >= 0 and ringLevelled >= ringCap:
			kp = RING_KEEP
		if pastReach(b):   # beam_reach: scarred and left standing
			kp = maxf(kp, maxf(keep, PAST_KEEP))   # a blow that carries no keep of its own leaves it standing too
		var dd: float = dmg * (1.0 - SimMathx.jclamp(d / r, 0.0, 1.0) * 0.7)
		var lv: float = leaveFrac()
		if not beam and lv > 0.0 and b.hp > lv * b.maxhp * 1.0001:   # a blast cannot finish a standing building (stages.json leaveFrac): it leaves it at that share and the next blast takes it (the factor: what the first blast left can sit a rounding bit above the cap, and the second must still finish it)
			dd = minf(dd, b.hp - lv * b.maxhp)
		damageBuilding(S, b, dd, cause, "implode", x, evt, false, kp)
		if S.world.structuresLost > lost0:
			if not own:
				levelled += 1
			if inRing:
				ringLevelled += 1
	if S.world.fallFold > 0.0:
		SimFx.buildingFall(S, -1, x, 0.0, 0.0, 0.0, "implode", 0.0, x, 0.0, S.world.fallFold)
		S.world.fallFold = 0.0
	if treeMode == "none":
		return levelled
	for i in S.treesNear(x, r * 0.7):   # by place: every tree that can be in reach, in the list's order
		var t = S.trees[i]
		if t.alive and absf(SimWrap.sdx(x, t.x)) < r * 0.7 and y < WorldTerrain.groundY(S, t.x) + r:
			t.alive = false
			if treeMode == "burn":
				t.burn = 1.0
			if treeMode == "snap":
				SimFx.debris(S, t.x, WorldTerrain.groundY(S, t.x) + t.h * 0.8, 6, "#6b4f2a", 320.0)
			elif treeMode != "fell":
				SimFx.fire(S, t.x, WorldTerrain.groundY(S, t.x), 2)
	if WorldFire.on() and (treeMode == "area" or treeMode == "burn"):   # window 18: the trees just beyond the felled ring may catch (the modes that carry the fire cue)
		WorldFire.ignite(S, x, y, r)
	return levelled


## A beam's own depth at a point of its path, or NAN with craters.json beamDepth off (the depth rules as before). b null: a blast with no live beam, on the fight's
## plane. A beam's depth is its origin's (oz) and its change along it (zs).
static func beamZ(b, x: float, y: float) -> float:
	if not WorldCraters.parsed().has("beamDepth"):
		return NAN
	if b == null:
		return 0.0
	return float(b.oz) + float(b.zs) * SimDetMath.hypot(SimWrap.sdx(b.ox, x), y - b.oy)


## sf, capLeft and keep (the beam tier gate): the structure-damage factor and the cap of the beam this blast belongs to,
## passed to damageArea. Returns the number of buildings levelled.
## zAt: the beam's depth where it ends (beamZ; NAN: as before).
static func explode(S: SimState, x: float, y: float, r: float, cause, sf: float = 1.0, capLeft: int = -1, keep: float = 0.0, zAt: float = NAN) -> int:
	SimFx.spark(S, x, y, 26, "#fff1b5", 900.0)
	SimFx.ring(S, x, y, r * 2.6, "#ffe2a0", 0.5, 20.0)
	SimFx.ring(S, x, y, r * 1.5, "#ff8a3d", 0.7, 10.0)
	SimFx.fire(S, x, y, 10)
	SimFx.debris(S, x, y, 10, "#6d6a66", 700.0)
	# The crater digs first, then the buildings it reaches are levelled and their heaps added.
	if y < WorldTerrain.groundY(S, x) + r:
		WorldCrater.dig(S, x, WorldCrater.explodeEnergy(cause.tier), cause, "beam", 0.0, 1.0, true)
	var levelled: int = damageArea(S, x, y, r * 1.8, (130.0 + cause.tier * 110.0) * sf, cause, false, 0.0, capLeft, keep, -1.0, "area", zAt)
	SimFx.shake(S, 16.0, x)
	SimClock.hold(S, 0.08, cause)
	return levelled


## The lived-in structure mass of the standing, untouched buildings centred within r of x, scaled so livedNearRef(S) or more reads 1. Housing and structure only: nothing here reads a person.
## seen: the caller's masses by building, for one read of many places while nothing changes (a launch's candidates): each building's mass is read once. Null: read every time.
static func livedNear(S: SimState, x: float, r: float, seen = null) -> float:
	var s: float = 0.0
	for bi in near(S, x, r):
		var b = S.buildings[bi]
		if seen != null:
			var m = seen.get(bi)
			if m == null:
				m = WorldCollateral.livedMass(S, b)
				seen[bi] = m
			if m != 0.0 and absf(SimWrap.sdx(x, b.x)) < r:
				s += m
			continue
		if absf(SimWrap.sdx(x, b.x)) < r:
			s += WorldCollateral.livedMass(S, b)
	return SimMathx.jclamp(s / livedNearRef(S), 0.0, 1.0)


## Nearest standing building on the front street on one side (sign), more than NEAR_MIN and less than maxD away, whose
## top is above y - 40. Returns {"b", "d"} or null.
static func nearestBuilding(S: SimState, x: float, sign: float, maxD: float, y: float):
	var best = null
	var bd: float = 1e9
	for bi in near(S, x, maxD):
		var b = S.buildings[bi]
		if not b.alive or b.row != PLANE_ROW:
			continue
		var d: float = SimWrap.sdx(x, b.x) * sign
		if d > NEAR_MIN and d < maxD and d < bd and y < baseY(S, b) + curH(b) + 40.0:
			bd = d
			best = b
	return {"b": best, "d": bd} if best != null else null


## ===================================================================== the street's axes against the fight's line
## Which way the street a building stands on runs, against the fight's line, for Encounter's turn on impact (docs/world/street-axis.md). A pure read: it writes nothing, not even SimField's scratch, and the same state
## answers the same. On a field world (a frame) the building's lot (S.fieldRecs, k "lot": the footprint of one street's run of buildings, with its along-street axis t and across-street axis s on the planet) gives the
## street's axes; each is carried to the building's own point and read in the fight's strip there (along the line, and toward the camera: the great circle's normal n = t x p of the frame, the side z above 0 is on)
## as a signed sine, positive toward the camera (toward the street, for the across axis: below):
##   alongSin  the along-street axis t, turned to face along the line (its cosine to T not negative; square to it, toward the camera): 0 when the street runs along the line (no turn needed), toward +1 or -1 as it
##             runs across it. The sign says which way the line would turn to run down the street. It jumps from +1 to -1 as a street crosses square to the line (the turn is then either way).
##   lineSin   the across-street axis s, turned to point from the line toward the street (away from the camera when the street lies behind it, toward it otherwise): its component toward the camera, so +1 for a
##             street in front and along the line, -1 for one behind it and along the line, and 0 when s runs along the line (the street runs across it). Continuous in the street's turn.
##   side      which side of the line the street lies: 1 toward the camera, -1 behind, 0 on the line (within one unit of depth)
##   found     false when there is no lot to read (a world with no frame, or a building no lot holds): lineSin 1, alongSin 0, as a street along the line, side from the building's own depth
static func streetAxis(S: SimState, bi: int) -> Dictionary:
	var out: Dictionary = {"lineSin": 1.0, "alongSin": 0.0, "side": 0, "found": false}
	if bi < 0 or bi >= S.buildings.size():
		return out
	var b = S.buildings[bi]
	var zb: float = float(b.z)
	if S.frame == null or S.fieldRecs.is_empty() or bi * 3 + 2 >= S.bDir.size():
		out.side = 0 if absf(zb) <= 1.0 else (1 if zb > 0.0 else -1)
		return out
	var R: float = SimField.R
	var fr = S.frame
	var qx: float = S.bDir[bi * 3]
	var qy: float = S.bDir[bi * 3 + 1]
	var qz: float = S.bDir[bi * 3 + 2]
	# the lot that holds him: his offset from its centre, along and across, inside its half lengths (and a sidewalk) by the least share
	var best = null
	var bs: float = 1.0e30
	for rec in S.fieldRecs:
		if rec.k != "lot":
			continue
		var dx: float = (qx - rec.c[0]) * R
		var dy: float = (qy - rec.c[1]) * R
		var dz: float = (qz - rec.c[2]) * R
		var al: float = absf(dx * rec.t[0] + dy * rec.t[1] + dz * rec.t[2])
		var ac: float = absf(dx * rec.s[0] + dy * rec.s[1] + dz * rec.s[2])
		if al > float(rec.hl) + 40.0 or ac > float(rec.hd) + 40.0:
			continue
		var share: float = maxf(al / maxf(float(rec.hl), 1.0), ac / maxf(float(rec.hd), 1.0))
		if share < bs or (share == bs and best != null and int(rec.id) < int(best.id)):
			bs = share
			best = rec
	# the strip's own orthonormal pair at his point: toward the camera m (the frame's normal n = t x p, carried to his point) and along the line ex = q x n (the way x grows at his depth; the line's tangent only on the line)
	var nx: float = fr.ty * fr.pz - fr.tz * fr.py
	var ny: float = fr.tz * fr.px - fr.tx * fr.pz
	var nz: float = fr.tx * fr.py - fr.ty * fr.px
	var nq: float = nx * qx + ny * qy + nz * qz
	var mx: float = nx - nq * qx
	var my: float = ny - nq * qy
	var mz: float = nz - nq * qz
	var ml: float = sqrt(mx * mx + my * my + mz * mz)
	zb = R * WorldPlanet.asinf(clampf(nq, -1.0, 1.0))
	out.side = 0 if absf(zb) <= 1.0 else (1 if zb > 0.0 else -1)
	if best == null or ml < 1.0e-9 or absf(nq) > 0.999999:
		return out
	mx /= ml
	my /= ml
	mz /= ml
	var ex0: float = qy * nz - qz * ny
	var ey0: float = qz * nx - qx * nz
	var ez0: float = qx * ny - qy * nx
	var el: float = sqrt(ex0 * ex0 + ey0 * ey0 + ez0 * ez0)
	ex0 /= el
	ey0 /= el
	ez0 /= el
	out.found = true
	out.alongSin = _axisSine(best.t, qx, qy, qz, ex0, ey0, ez0, mx, my, mz, 1)
	out.lineSin = _axisSine(best.s, qx, qy, qz, ex0, ey0, ez0, mx, my, mz, 0, int(out.side))
	return out


## One axis (a unit vector of the planet) at the point q: carried into the tangent plane there and its component toward the camera side m, signed by its orientation. mode 1: turned to face along the line (a cosine under 1e-5 is
## square: toward the camera). mode 0: turned to point toward the street's side (side -1: away from the camera; otherwise toward it).
static func _axisSine(ax: Array, qx: float, qy: float, qz: float, ex: float, ey: float, ez: float, mx: float, my: float, mz: float, mode: int, side: int = 0) -> float:
	var d: float = ax[0] * qx + ax[1] * qy + ax[2] * qz
	var px: float = ax[0] - d * qx
	var py: float = ax[1] - d * qy
	var pz: float = ax[2] - d * qz
	var l: float = sqrt(px * px + py * py + pz * pz)
	if l < 1.0e-9:
		return 0.0
	px /= l
	py /= l
	pz /= l
	var sn: float = px * mx + py * my + pz * mz
	if mode == 1:
		var c: float = px * ex + py * ey + pz * ez
		if c < -1.0e-5 or (absf(c) <= 1.0e-5 and sn < 0.0):
			sn = -sn
	else:
		if (side < 0 and sn > 0.0) or (side >= 0 and sn < 0.0):
			sn = -sn
	return sn
