class_name WorldBrunt
## The director-chosen building impact, the chain and Rampage-style floors (docs/world/b2-plan.md, buildings-in-depth.md).
##
## A launch is aimed at one building. The fighter's x and y physics are exactly SimFighter.stepLaunched's; his depth z is a
## kinematic function of his x progress between waypoints (the building faces). Everything geometric lives here, as pure
## functions over the sim state with no random draw, so the planner's lookahead (aim, chainPlan) and the runtime (hit,
## next) are the same code and a plan is always its own outcome.
##
## Floors (buildings of FLOORS_MIN floors or more): a bit mask of standing floors and a lazily allocated damage array; a
## brunt picks the floor at its hit height and either punches through, cracks it or only dents it; a cleared span longer
## than TUNNEL_MAX pancakes the floors above; blasts and beams still hit the building's core hp and implode it whole.

const WS: float = SimConst.WS
const BH: float = 75.0
# ---- candidates and aim ----
const BR_MIN: float = 20.0 * WS            # buildings nearer than this (in x) are not candidates
const BR_MAX: float = 1300.0 * WS          # nor farther than this
const BR_Z_FRONT: float = 750.0            # a field world: how far toward the camera a building may stand from him (lanes.json, the foreground's front)
const BR_Z_BACK: float = 2212.5            # ... and how far behind him (lanes.json, z_back)
const BR_PRESELECT: int = 2                # best per side by the cheap score
const AIM_UY: Array = [0.05, 0.12, 0.25, 0.4]
const AIM_MIN_SP: float = 500.0            # normalised arrival speed below which a brunt is not worth aiming
const FLIGHT_STEPS: int = 300              # the flight search horizon: 5 s at the fixed step
const FLIGHT_X_MAX: float = 40000.0
# ---- the hit ----
const FIGHTER_DMG: float = 0.012           # the fighter's damage per unit of normalised speed
const CHAIN_MIN_SP: float = 500.0
# ---- data/biomes/brunt.json (docs/world/destruction-hook.md, docs/design/buildings.md): the ladder, the chain, the lodge ----
const BRUNT_PATH: String = "res://data/biomes/brunt.json"
const BRUNT_SCHEMA: String = "biomes.brunt/1"
const BRUNT_KEYS: Dictionary = {   # the defaults: what the file may leave out (a key it does carry overrides)
	"bruntMul": 1.8, "heldMul": 1.0, "tierFactor": [0.12, 0.27, 0.47, 0.73], "specialTier": 4,
	"chainMax": [1, 2, 3, 4], "chainSpecial": 5, "houseLink": 0.5, "houseKeep": 0.6,
	"towerPunches": [0, 1, 99, 99], "giveWay": 2.0, "wallMemory": 0.25, "wallMin": 0.25, "heldDeathShare": 0.6,
	"lodgeSeconds": [0.5, 0.5, 0.7, 0.9], "lodgeSpecialSeconds": 0.9, "lodgeDump": 1.0,
	"keepHi": 0.8, "keepK": 0.45, "keepRef": 3000.0, "keepMin": 0.35, "keepFree": 0.95, "heavyKeep": 0.7,
	# the wall slam (buildings.md section 2): twice the building's hit, a stagger at the wall
	"wallSlamMul": 2.0, "wallStaggerTicks": 24,
	# the wall for pressing the fight into the city (Orb 2026-11-06): the share of his speed that comes back off the face (0.25 today, 0 none); the share of the hit-stop a wall freezes the whole fight for (1 today, 0 none: only he is held);
	# whether his depth stays at the face for the hold, with lodgeHold body (0 off, 1 on)
	"wallRebound": 0.25, "wallStop": 1.0, "wallDepthHold": 0,
	# the chain inside a tower (buildings.md section 7.3, world/interior.gd): 0 off (today's behaviour) or 1 on; the send's angle (tangents of 15 and 60 degrees),
	# the speed kept through a ceiling and through a slab or face that breaks, the contact and bounce caps, the face's stop in ticks, the cap in seconds,
	# the effective tier that reaches the ceiling and the tier whose far face breaks, the share of a hit's damage a slab does him
	"interiorChain": 0, "interiorTanMin": 0.26795, "interiorTanMax": 1.73205, "interiorCeilKeep": 0.4, "interiorFloorKeep": 0.7,
	"interiorMaxContacts": 5, "interiorMaxBounces": 3, "interiorFaceStop": 15, "interiorCapSeconds": 2.5, "interiorCeilTier": 3,
	"interiorExitTier": 3, "interiorHurt": 0.5,
	# a held slab bounces at interiorBounceSpeed or more between the two tangents (40 and 70 degrees), keeping interiorBounceKeep of the normal speed and interiorBounceTangent
	# of the along-slab speed; he leaves a tower by the far face into the next link with interiorLinkSpeed or more (buildings.md section 7.3, ruled 2026-10-18)
	"interiorBounceSpeed": 900.0, "interiorBounceTanMin": 0.8391, "interiorBounceTanMax": 2.7475, "interiorBounceKeep": 0.45, "interiorBounceTangent": 0.8, "interiorLinkSpeed": 900.0,
	# repeats escalate (Orb, homework 30): repeatMarks 0 off, else the most marks a building counts; repeatCraters 0 off, else the most repeats a crater grows on the strip world (the planet's is craters.json globe.repeats);
	# repeatCraterGrow the radius factor a repeat asks (the two are separate keys: the building's memory goes on with the walls, the old crater repeat with the strip world's gen 1 and 2)
	"repeatMarks": 0, "repeatCraters": 0, "repeatCraterGrow": 1.25, "reachBH": 0.0,
	# the power model (data/fight/power.json, docs/world/power-world.md): the tower height under which a tower takes its low-tower mass, over it the tall-tower mass
	"powerLowTowerMaxH": 1200.0,
}
const BRUNT_STRINGS: Dictionary = {   # the switches that are words: their values and the default (today's behaviour)
	"lodgeHold": [["world", "body"], "world"],   # does a lodge hold the whole fight (a hit-stop) or only the body (he is stunned, the fight goes on)
}
const MARK_TOWER: int = -1                 # in Fighter.splashed (a list of building ids): a -1 for each tower this flight went through ...
const MARK_HOUSE: int = -2                 # ... and a -2 for each house
const MARK_THROWN: int = -4                # ... and one -4 on a player's throw along the ground, with trench.json plow on: how it meets a crater (WorldContact)
const MARK_SIZED: int = -1000              # ... and MARK_SIZED minus the plan's trench share in hundredths on a send that carries its own trench size (trench.json sized; WorldContact.trenchShare)
const MARK_LANDED: int = -5                # ... and one -5 once that thrown body has had its first touch of the ground: a skip off water before it is not one (WorldContact)
const MARK_ROOF: int = -3                  # ... and one -3 on a launch aimed down into a roof (the roof send)
const MARK_DEEP: int = -7                  # ... and one -7 while a sent body sliding on a bed is slowed by the water (contact.json water.bed)
const MARK_CAUGHT: int = -6               # ... and one -6 once a body has come off a house of the front row: for the rest of this send the reach meets only what it would go through
const MARK_PASS: int = -500000             # ... and MARK_PASS minus a building's index on a flight that went through it with the projectile meeting on (S.meetOn): it is not met again
const MARK_DOWN: int = -100000             # ... and MARK_DOWN minus how far from its first touch a thrown body last came down again (WorldContact, the deeper trench: its stretch starts there)
const MARK_UP: int = -200000               # ... and MARK_UP minus how far from its first touch it last left the ground
const MARK_HOLED: int = -1000000           # ... and MARK_HOLED minus a building's index on a launch that holed it: its own landing spares that house
const ROOF_HOLE: int = 1 << 62             # in Building.fmask, a house only (it has under FLOORS_MIN floors, so the bit is free): a roof send has holed it
# ---- a felled pack body's landing: data/biomes/packland.json (docs/design/rulings-2026-12-11.md section 1c) ----
const PACK_PATH: String = "res://data/biomes/packland.json"
const PACK_SCHEMA: String = "biomes.packland/1"
static var _pkLoaded: bool = false
static var _pkOn: bool = false
static var _pkBowl: int = 3
static var _pkFull: int = 4
static var _pkHash: String = ""
# ---- the roof send: data/biomes/roof.json (docs/design/rulings-2026-12-11.md section 1) ----
const ROOF_PATH: String = "res://data/biomes/roof.json"
const ROOF_SCHEMA: String = "biomes.roof/1"
const ROOF_KEYS: Dictionary = {"reachBh": 30.0, "dropBh": 1.0, "minDeg": 10.0, "maxDeg": 70.0, "aimAt": [0.5, 0.25, 0.75], "wallTop": 0.3333, "pastBh": 1.0, "stopSeconds": 0.0, "startHouses": 10.0, "startUpBh": 8.0, "holeKeep": 0.5, "clearBodies": 3.0, "clearReachBh": 20.0, "holeTier": 3.0, "capBelowBh": 10.0, "capAsideBh": 10.0, "aimWall": [0.5, 0.15, 0.85]}
const ROOF_SQUARE: float = 0.28            # after the roof he meets the street within this tangent of its normal (the slam allows about 0.36)
const ROOF_CONE_DEG: float = 20.0          # only roofStart reads it (the planner applies its own cone to each send): a place is good when its houses lie inside it from the fight's plane
static var _rf: Dictionary = {}
static var _rfLoaded: bool = false
static var _rfHash: String = ""
static var _rfOn: bool = false
static var _c: Dictionary = {}
static var _cLoaded: bool = false
static var _cErrors: Array = []
static var _cHash: String = ""
const CHAIN_GAP: float = 260.0 * WS        # the next building's near edge within this of the last one's far edge
const CHAIN_DZ: float = 180.0 * WS         # and its depth within this of the last one's
# (the chain's length by tier is data: brunt.json chainMax, chainSpecial, houseLink)
const SPLASH_FRAC: float = 0.25            # buildings beside a hit take this share of its damage, once per launch
const SPLASH_W: float = 0.9
const SPLASH_Z: float = 120.0 * WS
const SPLASH_CAP: int = 16
const STOP_FIRST: float = 0.35             # hit-stop seconds on the first hit, then STOP_LINK on each further one
const STOP_LINK: float = 0.12
const STOP_TOTAL: float = 0.8
# ---- floors ----
const FLOOR_H: float = 150.0               # 2 bh
const FLOORS_MIN: int = 5
const FLOORS_CAP: int = 62
const FLOOR_STR: float = 1.0
const STR_GRAD: float = 0.5                # a floor is this much stronger per floor above it
const HIT_FLOORS: int = 2                  # the floors a fighter's body covers
const CORE_SHARE: float = 0.25             # local damage also wears the core hp by this share
const TUNNEL_MAX: int = 2                  # a cleared span up to this many floors is carried by the columns
const PANCAKE_K: float = 0.6               # a falling stack of m floors breaks a floor of strength s when K * m >= s
const FLOOR_DEATH: float = 1.0             # a cracked floor's occupants die in proportion ratio * this


# ===================================================================== the data

static func cfg() -> Dictionary:
	if not _cLoaded:
		_cLoad()
	return _c


static func dataErrors() -> Array:
	if not _cLoaded:
		_cLoad()
	return _cErrors


## The data's hash, folded into the replay's data hash (a file's change must change a replay's identity).
## The roof send's file and the pack landing's are part of it only while their switch is on: off, the hash is what it was.
static func dataHash() -> String:
	if not _cLoaded:
		_cLoad()
	var h: String = _cHash + "+" + _rfHash if roofOn() else _cHash
	return h + "+" + _pkHash if packLandOn() else h


## Is the pack landing's rule on? data/biomes/packland.json "enabled" (or setPackLand for a tool or check).
static func packLandOn() -> bool:
	if not _pkLoaded:
		_pkLoad()
	return _pkOn


static func setPackLand(on: bool) -> void:
	if not _pkLoaded:
		_pkLoad()
	_pkOn = on


static func _pkLoad() -> void:
	_pkLoaded = true
	_pkOn = false
	var fa := FileAccess.open(PACK_PATH, FileAccess.READ)
	if fa == null:
		return
	var j = JSON.parse_string(fa.get_as_text())
	if not (j is Dictionary) or j.get("schema", "") != PACK_SCHEMA:
		push_error("packland.json: not a %s object" % PACK_SCHEMA)
		return
	_pkBowl = int(j.get("bowlTier", 3))
	_pkFull = int(j.get("fullTier", 4))
	_pkOn = j.get("enabled", false) == true
	var h := SimHash.Hasher.new()
	h.text("biomes.packland")
	FighterData._canon(h, j)
	_pkHash = h.hex()


## The sender's tier, 1 to 4: under the power model the row of tierFactorOf nearest to level x 3 + 1 (Game Design, section 1c), else his tier.
static func sendTier(S: SimState, by) -> int:
	if by == null:
		return 1
	if S.powerOn:
		return clampi(int(floor(SimPower.level(by) * 3.0 + 1.5)), 1, 4)
	return clampi(int(by.tier), 1, 4)


## What f's landing, sent by `by`, may do to buildings: 0 as any landing (the rule off, not a felled pack body, or the sender at fullTier), 1 no building at all, 2 only what its bowl reaches.
static func packScope(S: SimState, f, by) -> int:
	if not packLandOn() or not S.hordeOn or f.hd == null or f.hd.kind == 0 or (f.hd.phase != 6 and f.hd.phase != 8):
		return 0
	var t: int = sendTier(S, by)
	if t >= _pkFull:
		return 0
	return 2 if t >= _pkBowl else 1


## The house f's launch holed, or -1: his landing's area leaves it alone, so a first roof send never brings a house down.
static func holedBy(f) -> int:
	for v in f.splashed:
		if v <= MARK_HOLED:
			return MARK_HOLED - v
	return -1


## Has a roof send holed this house? (Rendering's read: it stands, damaged, with its roof and floors broken where the body went in.)
static func holed(b) -> bool:
	return b.floors < FLOORS_MIN and (b.fmask & ROOF_HOLE) != 0


static func roofCfg() -> Dictionary:
	if not _rfLoaded:
		_rfLoad()
	return _rf


## Is the roof send on? data/biomes/roof.json "enabled" (or setRoof for a tool or check; the file is not touched).
static func roofOn() -> bool:
	if not _rfLoaded:
		_rfLoad()
	return _rfOn


static func setRoof(on: bool) -> void:
	if not _rfLoaded:
		_rfLoad()
	_rfOn = on


static func _rfLoad() -> void:
	_rfLoaded = true
	_rf = ROOF_KEYS.duplicate(true)
	_rfOn = false
	var fa := FileAccess.open(ROOF_PATH, FileAccess.READ)
	if fa == null:
		return
	var j = JSON.parse_string(fa.get_as_text())
	if not (j is Dictionary) or j.get("schema", "") != ROOF_SCHEMA:
		push_error("roof.json: not a %s object" % ROOF_SCHEMA)
		return
	for k in ROOF_KEYS:
		var dv = ROOF_KEYS[k]
		var v = j.get(k, dv)
		if (dv is Array and v is Array and v.size() > 0) or (dv is float and (v is float or v is int)):
			_rf[k] = v
		else:
			push_error("roof.json: %s" % k)
	_rfOn = j.get("enabled", false) == true
	var h := SimHash.Hasher.new()
	h.text("biomes.roof")
	FighterData._canon(h, j)
	_rfHash = h.hex()


static func _cLoad() -> void:
	_cLoaded = true
	_cErrors = []
	_c = BRUNT_KEYS.duplicate(true)
	for k in BRUNT_STRINGS:
		_c[k] = BRUNT_STRINGS[k][1]
	var f := FileAccess.open(BRUNT_PATH, FileAccess.READ)
	if f == null:
		_cErrors.append("brunt.json: cannot open " + BRUNT_PATH)
		return
	var j = JSON.parse_string(f.get_as_text())
	if not (j is Dictionary) or j.get("schema", "") != BRUNT_SCHEMA:
		_cErrors.append("brunt.json: not a %s object" % BRUNT_SCHEMA)
		return
	for k in BRUNT_KEYS:
		if not j.has(k):
			continue
		var dv = BRUNT_KEYS[k]
		var v = j[k]
		if dv is Array:
			if not (v is Array) or v.size() != dv.size():
				_cErrors.append("brunt.json: %s is %d numbers" % [k, dv.size()])
				continue
			var okA: bool = true
			for e in v:
				if not (e is float or e is int):
					okA = false
			if not okA:
				_cErrors.append("brunt.json: %s is numbers" % k)
				continue
		elif not (v is float or v is int):
			_cErrors.append("brunt.json: %s is a number" % k)
			continue
		_c[k] = v
	for k in BRUNT_STRINGS:
		if j.has(k):
			if BRUNT_STRINGS[k][0].has(str(j[k])):
				_c[k] = str(j[k])
			else:
				_cErrors.append("brunt.json: %s is one of %s" % [k, str(BRUNT_STRINGS[k][0])])
	if float(_c.reachBH) <= 0.0:
		j.erase("reachBH")   # off: the hash is as it was before the number was here
	var h := SimHash.Hasher.new()
	h.text("biomes.brunt")
	FighterData._canon(h, j)
	_cHash = h.hex()


## The tier index 0 to 3 a launch is read at: the launcher's tier, a finisher at least at specialTier.
static func tierIx(tier: float, special: bool) -> int:
	var t: int = clampi(int(tier), 1, 4)
	if special:
		t = maxi(t, int(cfg().specialTier))
	return t - 1


## The lodge's hold in seconds (the body is seen to stop in the wall): by tier, a finisher its own.
static func lodgeSeconds(tier: float, special: bool) -> float:
	var c: Dictionary = cfg()
	if special:
		return float(c.lodgeSpecialSeconds)
	return float(c.lodgeSeconds[tierIx(tier, false)])


## A building without floors (under FLOORS_MIN): a house, a shop, a hall. A body goes through it at any tier.
static func isHouse(b) -> bool:
	return b.floors < FLOORS_MIN


## What this flight has already gone through (Fighter.splashed carries a -1 for each tower and a -2 for each house, beside the ids splashed).
static func _count(f, mark: int) -> int:
	var n: int = 0
	for v in f.splashed:
		if v == mark:
			n += 1
	return n


## The links a flight has used: a tower is one, a house half a link (houseLink).
static func chainUsed(f) -> float:
	return float(_count(f, MARK_TOWER)) + float(cfg().houseLink) * float(_count(f, MARK_HOUSE))


static func _splashN(f) -> int:
	var n: int = 0
	for v in f.splashed:
		if v >= 0:
			n += 1
	return n


# ===================================================================== floors

## The floor count for a building of standing height h (set at generation).
static func floorCount(h: float) -> int:
	return clampi(int(round(h / FLOOR_H)), 1, FLOORS_CAP)


static func floorH(b) -> float:
	return b.h / float(b.floors)


static func isStanding(b, k: int) -> bool:
	return ((b.fmask >> k) & 1) == 1


static func topFloor(b) -> int:
	var k: int = b.floors - 1
	while k >= 0 and not isStanding(b, k):
		k -= 1
	return k


## Strength of floor k: stronger toward the ground (it carries more).
static func floorStr(b, k: int) -> float:
	return (b.maxhp / float(b.floors)) * FLOOR_STR * (1.0 + STR_GRAD * float(b.floors - 1 - k))


static func standingCount(b) -> int:
	var n: int = 0
	for k in range(b.floors):
		if isStanding(b, k):
			n += 1
	return n


## Living people on one standing floor: the building's people spread over its standing floors.
static func floorPop(b) -> float:
	var n: int = standingCount(b)
	return b.popAlive / float(n) if n > 0 else 0.0


# ===================================================================== geometry

## The depth of a building's face nearest the fighter plane.
static func faceZ(b) -> float:
	return b.z - signf(b.z) * SimBox.halfZ(b) if b.z != 0.0 else 0.0   # (SimBox: the footprint as drawn, its bounding box)


## The strip x where a body flying the way of dir (its sign) at depth z first meets the building: its near wall as drawn (SimBox.edge); square, b.x - dir w/2 to the bit.
static func nearEdge(b, dir: float, z: float) -> float:
	if SimBox.square(b):
		return SimWrap.wrap(b.x - dir * b.w * 0.5)
	return SimBox.edge(b, z, dir)


## ... and where it leaves it: the far wall (SimBox.farEdge); square, b.x + dir w/2 to the bit.
static func farEdgeAt(b, dir: float, z: float) -> float:
	if SimBox.square(b):
		return SimWrap.wrap(b.x + dir * b.w * 0.5)
	return SimBox.farEdge(b, z, dir)


## The building's width along the strip as drawn (SimBox's bounding box); square, w to the bit.
static func widthX(b) -> float:
	return 2.0 * SimBox.halfX(b)


## Did the segment ox -> x (the shortest way) cross the plane at edge, in direction dir? Returns the fraction along it, or -1.
static func crossFrac(ox: float, x: float, edge: float, dir: float) -> float:
	var total: float = SimWrap.sdx(ox, x) * dir
	if total <= 0.0:
		return -1.0
	var to: float = SimWrap.sdx(ox, edge) * dir
	if to < 0.0 or to > total:
		return -1.0
	return to / total


## The flight from (x0, y0) with velocity (vx0, vy0) (vx0 already carries the launch's traversal factor trav), to building
## b: the same integration as SimFighter.stepLaunched and DirLaunch.predictFlight without buildings. Returns {"ok": false}
## or {"ok": true, "t", "x" (the near edge), "y", "vx", "vy", "spN" (the normalised speed there), "dir"}. The flight must
## enter b's footprint from the near edge at a height between the ground and b's current top, before it lands.
static func flightTo(S: SimState, x0: float, y0: float, vx0: float, vy0: float, trav: float, b, z0: float = 0.0) -> Dictionary:
	SimField.far()
	var r: Dictionary = _flightToRead(S, x0, y0, vx0, vy0, trav, b, z0)
	SimField.near()
	return r


static func _flightToRead(S: SimState, x0: float, y0: float, vx0: float, vy0: float, trav: float, b, z0: float = 0.0) -> Dictionary:
	var dt: float = SimConst.DT
	var kAir: float = SimDetMath.pow(0.55, dt)
	var dir: float = -1.0 if vx0 < 0.0 else 1.0
	var edge: float = nearEdge(b, dir, faceZ(b))
	var ahead: float = SimWrap.sdx(x0, edge) * dir
	if ahead < 0.0 or ahead > FLIGHT_X_MAX:
		return {"ok": false}
	if not S.depthOn and _late(vx0, ahead, kAir):
		return {"ok": false}
	var gy: float = WorldStructures.baseY(S, b)
	var top: float = gy + WorldStructures.curH(b)
	if not S.depthOn and _wide(y0, vx0, vy0, ahead, kAir, gy, top):
		return {"ok": false}
	if y0 < WorldWater.surfaceAt(S, x0):
		return {"ok": false}
	if S.depthOn:
		return _flightToSwept(S, x0, y0, vx0, vy0, trav, b, z0, dir, edge, ahead)
	# The motion first, with nothing read: every no is the same no, so only a send that meets the face between its foot and its top is checked against the water and the ground on its way (_flightClear).
	var W: float = SimConst.W
	var x: float = x0
	var y: float = y0
	var vx: float = vx0
	var vy: float = vy0
	var t: float = 0.0
	var run: float = 0.0
	for n in range(FLIGHT_STEPS):
		var ox: float = x
		var oy: float = y
		t += dt
		vy -= 1000.0 * dt
		vx *= kAir
		var dx: float = vx * dt
		x = fmod(fmod(x + dx, W) + W, W)   # SimWrap.wrap, in line
		y += vy * dt
		run += absf(dx)
		if run >= ahead - 1.0:   # a step that can't have reached the face yet (by a unit, far more than the sums can drift) isn't asked
			var fr: float = crossFrac(ox, x, edge, dir)
			if fr >= 0.0:
				var yc: float = oy + (y - oy) * fr
				if yc > gy - 10.0 and yc < top and _flightClear(S, x0, y0, vx0, vy0, n):
					return {"ok": true, "t": t - dt * (1.0 - fr), "x": edge, "y": yc, "vx": vx, "vy": vy, "spN": SimDetMath.hypot(vx / trav, vy), "dir": dir, "aimD": ahead}
				return {"ok": false}
			if SimWrap.sdx(ox, x) * dir > 0.0 and SimWrap.sdx(edge, x) * dir > 0.0:
				return {"ok": false}
		if vy < 0.0 and y <= gy - 10.0:
			return {"ok": false}   # under the face's foot and falling: he only gets lower
	return {"ok": false}


## flightTo's two answers that need no flight, from the sums of its own steps (n steps on, his way is |vx0| dt k (1 - k^n) / (1 - k) and his height y0 + vy0 n dt - 1000 dt^2 n (n + 1) / 2), each with room far over what the
## steps' rounding can add up to. _late: the drag stops him short of the face for as long as a flight is followed.
static func _late(vx0: float, ahead: float, k: float) -> bool:
	return 1.0 - ahead * (1.0 - k) / maxf(absf(vx0) * SimConst.DT * k, 1.0e-9) < 0.99 * SimDetMath.pow(0.55, SimConst.DT * float(FLIGHT_STEPS))


## ... _wide: at the steps round the one that reaches the face he is over its top, or under its foot.
static func _wide(y0: float, vx0: float, vy0: float, ahead: float, k: float, gy: float, top: float) -> bool:
	var dt: float = SimConst.DT
	var m: float = SimDetMath.log(1.0 - ahead * (1.0 - k) / (absf(vx0) * dt * k)) / SimDetMath.log(k)
	var n0: float = maxf(0.0, floor(m) - 1.0)
	var n1: float = floor(m) + 3.0
	var ya: float = y0 + vy0 * n0 * dt - 500.0 * dt * dt * n0 * (n0 + 1.0)
	var yb: float = y0 + vy0 * n1 * dt - 500.0 * dt * dt * n1 * (n1 + 1.0)
	return minf(ya, yb) > top + 2.0 or maxf(ya, yb) < gy - 13.0   # (between the two his height is never 1 unit over the higher)


## flightTo's world: the same steps up to the one that meets the face (step last), with the water and the ground read at each. A flight that enters water (skim, buoyancy, drag) is the runtime's, not a brunt's; one that
## meets the ground first lands short.
static func _flightClear(S: SimState, x0: float, y0: float, vx0: float, vy0: float, last: int) -> bool:
	var dt: float = SimConst.DT
	var kAir: float = SimDetMath.pow(0.55, dt)
	var x: float = x0
	var y: float = y0
	var vx: float = vx0
	var vy: float = vy0
	for n in range(last + 1):
		vy -= 1000.0 * dt
		vx *= kAir
		x = SimWrap.wrap(x + vx * dt)
		y += vy * dt
		if y < WorldWater.surfaceAt(S, x) or (n < last and y <= WorldTerrain.groundY(S, x)):
			return false
	return true


## L3: the same flight with the body's real extent, in depth: z follows the waypoint to the target's face exactly as stepZ does (from the
## position at the start of each step), and the first building the swept body meets must be the target, or the flight is not a plan.
static func _flightToSwept(S: SimState, x0: float, y0: float, vx0: float, vy0: float, trav: float, b, z0: float, dir: float, edge: float, ahead: float) -> Dictionary:
	SimField.far()
	var r: Dictionary = _flightToSweptRead(S, x0, y0, vx0, vy0, trav, b, z0, dir, edge, ahead)
	SimField.near()
	return r


static func _flightToSweptRead(S: SimState, x0: float, y0: float, vx0: float, vy0: float, trav: float, b, z0: float, dir: float, edge: float, ahead: float) -> Dictionary:
	var dt: float = SimConst.DT
	var kAir: float = SimDetMath.pow(0.55, dt)
	var body: Array = WorldLanes.body()
	var z1: float = faceZ(b)
	var aimD: float = maxf(ahead, 1.0)
	var list: Array = WorldStructures.along(S, x0, SimWrap.wrap(x0 + dir * (ahead + widthX(b) + 200.0)), body[0] + 64.0)
	var x: float = x0
	var y: float = y0
	var vx: float = vx0
	var vy: float = vy0
	var t: float = 0.0
	for n in range(FLIGHT_STEPS):
		var ox: float = x
		var oy: float = y
		var zn: float = zAt(x0, z0, z1, aimD, ox)
		t += dt
		vy -= 1000.0 * dt
		vx *= kAir
		x = SimWrap.wrap(x + vx * dt)
		y += vy * dt
		if y < WorldWater.surfaceAt(S, x):
			return {"ok": false}
		var hr: Dictionary = WorldStructures.sweep(S, list, ox, oy, zn, x, y, zn, body[0], body[1], body[2], true)
		if hr.hit:
			if hr.b != b.idx:
				return {"ok": false}
			return {"ok": true, "t": t - dt * (1.0 - hr.t), "x": hr.x, "y": hr.y, "vx": vx, "vy": vy, "spN": SimDetMath.hypot(vx / trav, vy), "dir": dir, "aimD": ahead}
		if SimWrap.sdx(ox, x) * dir > 0.0 and SimWrap.sdx(edge, x) * dir > widthX(b) + 2.0 * body[0]:
			return {"ok": false}
		if y <= WorldTerrain.groundY(S, x, zn):
			return {"ok": false}
	return {"ok": false}


# ===================================================================== the power model: what a body goes through, by mass

const POWER_PATH: String = "res://data/fight/power.json"
static var _pw: Dictionary = {}
static var _pwLoaded: bool = false


## The power model's absorb masses (data/fight/power.json absorb: house, lowTower, tallTower; Game Design, docs/design/power-scale.md), in the unit a body's energy is in: (speed / speedUnit) squared. Only a match with
## S.powerOn reads them. The file is Simulation's switch and Game Design's numbers; its hash is SimPower's, so a replay on other masses is refused with it.
static func _absorb() -> Dictionary:
	if not _pwLoaded:
		_pwLoaded = true
		_pw = {"house": 1.0, "lowTower": 5.0, "tallTower": 15.0}
		var f := FileAccess.open(POWER_PATH, FileAccess.READ)
		if f != null:
			var j = JSON.parse_string(f.get_as_text())
			if j is Dictionary and j.get("absorb") is Dictionary:
				for k in _pw:
					if j.absorb.has(k) and (j.absorb[k] is float or j.absorb[k] is int):
						_pw[k] = float(j.absorb[k])
	return _pw


## What building b takes of a body's energy: a house its house mass, a tower under brunt.json powerLowTowerMaxH its low-tower mass, any other tower the tall-tower mass.
static func massOf(b) -> float:
	var a: Dictionary = _absorb()
	if isHouse(b):
		return float(a.house)
	return float(a.lowTower) if b.h < float(cfg().powerLowTowerMaxH) else float(a.tallTower)


## The size of a place for the terror gain: 0 a house, 1 a low tower, 2 a tall tower (massOf's own cut).
static func sizeClass(b) -> int:
	if isHouse(b):
		return 0
	return 1 if b.h < float(cfg().powerLowTowerMaxH) else 2


## The share of the speed a body keeps after a building takes m of its energy E: the root of what is left.
static func keepAfter(E: float, m: float) -> float:
	return clampf(sqrt(maxf(E - m, 0.0) / maxf(E, 1.0e-9)), 0.0, 1.0)


## A building's memory under the power model (Orb, homework 30: a send into a building already marked meets it one tier higher for each mark, up to repeatMarks; Game Design, buildings.md section 9: the building remembers, so
## the second and third sends bring it down). With the model on there is no tier to raise, so a mark is one tier of the model's own step, the level a tier is worth (SimPower.tierShare over the three steps between tier 1 and 4),
## and it shows as the building's weakening: it takes that much less of the body's energy to go through it. The factor is energyTop to the minus (tierShare / 3) per mark: about 0.51 for one, 0.26 for two. 1.0 with no marks or
## with repeatMarks 0 (marks are not counted then), so with the memory off nothing changes.
static var _memoryOff: bool = false   # tests only: the old behaviour (memory_model_check --negative-control)


static func _memory(b) -> float:
	var n: int = mini(b.marks, int(cfg().repeatMarks))
	if n <= 0 or _memoryOff:
		return 1.0
	return SimDetMath.pow(SimPower.energyTop, -(SimPower.tierShare / 3.0) * float(n))


## Upper floors stay weaker under the energy model (Game Design, buildings.md, 2026-11-28; data brunt.json upperMass, off until it lands): the mass a send has to beat in a tower with floors is the building from the
## struck floors up, its share of standing floors from the lowest floor the body covers to the top, over all its floors. At the base of a whole tower that is the whole mass; near the top, a small part of it.
static var _upper: int = -1   # tests only: 0 or 1 forces the switch (upper_floor_check)
static var _noCrown: bool = false   # tests only: without the crown's floor (upper_floor_check --negative-crown)


static func _upperMass(b, hit: Array) -> float:
	var on: int = _upper if _upper >= 0 else int(cfg().get("upperMass", 0))
	if on == 0 or b.floors < FLOORS_MIN:
		return 1.0
	var n: int = 0
	for j in range(int(hit.min()), b.floors):
		if isStanding(b, j):
			n += 1
	return float(n) / float(b.floors)


## The mass a body has to beat to go through a tower with floors, when the struck floors are only a share of it: the share of the mass, never less than the crown's floor (Game Design, buildings.md: a house's mass, weakened by
## the tower's own marks as a house would be).
static func _throughMass(b, m: float, share: float, mem: float) -> float:
	var mu: float = m * share
	if not _noCrown:
		mu = maxf(mu, float(_absorb().house) * mem)
	return mu


## The memory a strength is weakened by: the marks' (_memory), or none with the projectile meeting on, where what the building has taken (Building.taken) does that job and nothing counts twice.
static func _mem(S: SimState, b) -> float:
	return 1.0 if S.meetOn else _memory(b)


## What a building holds against a body meeting it at height y, in the unit a body's energy is in ((speed / speedUnit) squared): the mass it takes (a house 1, a low tower 5, a tall tower 15) less its marks (_memory), and for a
## tower with floors the share from the struck floors up (_upperMass, the crown's floor). A body with at least this much goes through (_outcomePower reads the same number). 0 where the floors there are gone: nothing holds him.
## Pure. The projectile meeting's strength (docs/architecture/projectile-meet.md): SimMeet.decide reads it and takes Building.taken off. With the meeting on the marks do not weaken it (_mem).
static func strength(S: SimState, b, y: float) -> float:
	var mem: float = _mem(S, b)
	var m: float = massOf(b) * mem
	if isHouse(b):
		return m
	var probe: Dictionary = outcomeDmg(S, b, y, 1.0)
	if not probe.floors:
		return m
	if probe.hit.is_empty():
		return 0.0
	var share: float = _upperMass(b, probe.hit)
	return _throughMass(b, m, share, mem) if share < 1.0 else m


## The strength class of a building: 0 a house, 1 a low tower, 2 a tall tower or skyscraper (sizeClass).
static func strengthClass(b) -> int:
	return sizeClass(b)


## An embed's hold in seconds: the lodge's (by the sender's tier, a finisher its own), as the brunt holds a body a wall stops. The body-only hold itself is holdBody.
static func lodgeSecs(tier: float = 1.0, special: bool = false) -> float:
	return lodgeSeconds(tier, special)


## The ladder under the power model: a building takes its mass of the body's energy, (spN / speedUnit) squared. A body with at least that much goes through (a house collapses, a tower is punched through) and keeps the root of what is
## left; with less it is held, a crack or a dent by how much of the mass it had. No tier, link or punch table is read: the energy is the whole budget, so a send can only go through what it can pay for.
static func _outcomePower(S: SimState, b, y: float, spN: float) -> Dictionary:
	var m: float = massOf(b) * _memory(b)
	var u: float = SimPower.speedUnit
	var E: float = spN * spN / (u * u)
	var through: bool = E >= m
	var keep: float = keepAfter(E, m) if through else 0.0
	if isHouse(b):
		if through:
			return {"floors": false, "dmg": b.hp, "ratio": 999.0, "outcome": "collapse", "pass": true, "keep": keep}
		return {"floors": false, "dmg": E / m * b.maxhp * 0.5, "ratio": E / m, "outcome": "crack", "pass": false, "keep": 0.0}
	var probe: Dictionary = outcomeDmg(S, b, y, 1.0)
	if not probe.floors:   # a tower too short to have floors: the whole building by the energy
		var w: Dictionary = outcomeDmg(S, b, y, (2.0 if through else E / m) * b.maxhp)
		w.keep = keep if w.pass else 0.0
		return w
	if probe.hit.is_empty():
		return probe   # its floors there are gone: nothing to hold him
	var share: float = _upperMass(b, probe.hit)
	if share < 1.0:   # the mass to beat, and what going through costs him, is from the struck floors up; a held hit's damage below is still read against the whole mass, as before
		var mu: float = _throughMass(b, m, share, _memory(b))
		through = E >= mu
		keep = keepAfter(E, mu) if through else 0.0
	var hm: float = float(cfg().heldMul)
	var oc: Dictionary = outcomeDmg(S, b, y, 2.0 * probe.sumS if through else (E / m * hm * probe.sumS0 if hm > 1.0 else E / m * probe.sumS))   # a held body stops in the building: all its energy goes into the few floors it covers, by what they were (heldMul 2: twice E over the mass of their undamaged strength, so each hit weakens them for the next; 1: as before)
	if through:
		oc.keep = keep
	else:
		oc.pass = false
		oc.keep = 0.0
		oc.held = true
	return oc


# ===================================================================== the outcome of one hit (pure)

## What hitting building b at height y with normalised speed spN and launcher tier does, without changing anything.
## Returns {"floors": bool, "k", "hit": Array of standing floors covered, "sumS", "dmg", "ratio", "outcome" (punch, crack,
## dent for floors; collapse, heavy, wreck, crack for whole buildings), "pass": continues through, "keep"}.
##
## The ladder (docs/design/buildings.md section 1): a house is always gone through (a collapse, the speed kept houseKeep); a tower the tier's
## towerPunches already went through this flight (punched) holds the body, unless its covered floors have already taken giveWay times their
## own strength in damage (a building that remembers its walls): the held hit is a crack or a dent, the body comes off the face.
static func outcomeOf(S: SimState, b, y: float, spN: float, tier: float, punched: int = 0, special: bool = false) -> Dictionary:
	if S.powerOn:   # one energy model: the body's energy and the building's mass, no tier table
		return _outcomePower(S, b, y, spN)
	var c: Dictionary = cfg()
	var ti: int = tierIx(tier, special)
	var dmg: float = spN * float(c.tierFactor[ti]) * float(c.bruntMul)
	if isHouse(b):
		var r: float = dmg / b.maxhp
		return {"floors": false, "dmg": maxf(dmg, b.hp), "ratio": r, "outcome": "collapse", "pass": true, "keep": float(c.houseKeep)}
	var oc: Dictionary = outcomeDmg(S, b, y, dmg)
	if oc.outcome == "punch" and oc.hit.size() > 0 and punched >= int(c.towerPunches[ti]) and not _weak(b, oc.hit):
		var held: Dictionary = oc.duplicate()
		held.outcome = "crack"
		held.pass = false
		held.keep = 0.0
		held.held = true
		return held
	return oc


## Have the floors a body covers already taken giveWay times their own strength in damage (the remembered walls)?
static func _weak(b, hit: Array) -> bool:
	if b.fdmg.size() != b.floors:
		return false
	var taken: float = 0.0
	var own: float = 0.0
	for j in hit:
		taken += b.fdmg[j]
		own += floorStr(b, j)
	return taken >= float(cfg().giveWay) * own


## The same by the damage itself (a brunt's from its speed and tier, a shot's from its kind: WorldBlast.shotBuilding).
static func outcomeDmg(S: SimState, b, y: float, dmg: float) -> Dictionary:
	if b.floors >= FLOORS_MIN:
		var gy: float = WorldStructures.baseY(S, b)
		var fh: float = floorH(b)
		var pos: float = (y - gy) / fh
		var k: int = clampi(int(floor(pos)), 0, b.floors - 1)
		var nb: int = k + 1 if pos - float(k) >= 0.5 else k - 1
		var hit: Array = []
		var cand: Array = [k, nb] if nb > k else [nb, k]
		for j in cand:
			if j >= 0 and j < b.floors and isStanding(b, j):
				hit.append(j)
		if hit.is_empty():
			return {"floors": true, "k": k, "hit": hit, "sumS": 0.0, "dmg": dmg, "ratio": 999.0, "outcome": "punch", "pass": true, "keep": float(cfg().keepFree)}
		var sumS: float = 0.0
		var sumS0: float = 0.0   # the same floors undamaged: a held hit under the energy model is by this (heldMul), so the walls' memory shows
		var cm: Dictionary = cfg()
		var haveD: bool = b.fdmg.size() == b.floors
		for j in hit:
			var st: float = floorStr(b, j)
			sumS0 += st
			if haveD and b.fdmg[j] > 0.0:   # a building that remembers its walls: damage already taken weakens the floor (not below wallMin of it)
				st = maxf(st * float(cm.wallMin), st - float(cm.wallMemory) * b.fdmg[j])
			sumS += st
		var ratio: float = dmg / sumS
		if ratio >= 1.0:
			var keep: float = clampf(float(cm.keepHi) - float(cm.keepK) * sumS / float(cm.keepRef), float(cm.keepMin), float(cm.keepHi))
			return {"floors": true, "k": k, "hit": hit, "sumS": sumS, "sumS0": sumS0, "dmg": dmg, "ratio": ratio, "outcome": "punch", "pass": true, "keep": keep}
		if ratio >= 0.4:
			return {"floors": true, "k": k, "hit": hit, "sumS": sumS, "sumS0": sumS0, "dmg": dmg, "ratio": ratio, "outcome": "crack", "pass": false, "keep": 0.0}
		return {"floors": true, "k": k, "hit": hit, "sumS": sumS, "sumS0": sumS0, "dmg": dmg, "ratio": ratio, "outcome": "dent", "pass": false, "keep": 0.0}
	var r: float = dmg / b.maxhp
	var cw: Dictionary = cfg()
	var keepw: float = clampf(float(cw.keepHi) - float(cw.keepK) * b.maxhp / float(cw.keepRef), float(cw.keepMin), float(cw.keepHi))
	if r >= 1.0:
		return {"floors": false, "dmg": dmg, "ratio": r, "outcome": "collapse", "pass": true, "keep": keepw}
	if r >= 0.6:
		return {"floors": false, "dmg": dmg, "ratio": r, "outcome": "heavy", "pass": true, "keep": keepw * float(cw.heavyKeep)}
	if r >= 0.4:
		return {"floors": false, "dmg": dmg, "ratio": r, "outcome": "wreck", "pass": false, "keep": 0.0}
	return {"floors": false, "dmg": dmg, "ratio": r, "outcome": "crack", "pass": false, "keep": 0.0}


static func chainCap(tier: float, special: bool, S: SimState = null) -> float:
	if S != null and S.powerOn:   # the energy is the budget, not a link count
		return 99.0
	var c: Dictionary = cfg()
	return float(c.chainSpecial) if special else float(c.chainMax[tierIx(tier, false)])


## The next building on the line after b, for a fighter leaving b's far edge with velocity (vx, vy) at height y (vx
## carries the traversal factor trav): the nearest building ahead within CHAIN_GAP in x and CHAIN_DZ in depth whose
## footprint the flight enters. Returns {"b": index, "r": flightTo result} or {"b": -1}.
static func next(S: SimState, b, y: float, vx: float, vy: float, trav: float) -> Dictionary:
	var dir: float = -1.0 if vx < 0.0 else 1.0
	var far: float = farEdgeAt(b, dir, faceZ(b))
	var best: Array = []
	for bi in WorldStructures.near(S, SimWrap.wrap(far + dir * CHAIN_GAP * 0.5), CHAIN_GAP * 0.5 + 64.0):
		var nb = S.buildings[bi]
		if not nb.alive or nb == b or WorldSettle.noTarget(nb.landmark):
			continue
		var gap: float = SimWrap.sdx(far, nb.x) * dir - nb.w * 0.5 if SimBox.square(nb) else SimWrap.sdx(far, nearEdge(nb, dir, faceZ(nb))) * dir
		if gap < 0.0 or gap > CHAIN_GAP or absf(nb.z - b.z) > CHAIN_DZ:
			continue
		best.append([gap, bi])
	best.sort_custom(func(p, q): return p[0] < q[0] or (p[0] == q[0] and p[1] < q[1]))
	for e in best:
		var cand = S.buildings[e[1]]
		var fr: Dictionary = flightTo(S, far, y, vx, vy, trav, cand, faceZ(b))
		if fr.ok:
			return {"b": e[1], "r": fr}
	return {"b": -1}


## The chain a launch would make: starting from the first hit fr (a flightTo result) on building b, by a launcher of the given
## tier (special: a finisher may chain up to chainSpecial links, a house half a link). Returns an Array of {"b", "spN", "y", "dmg", "ratio",
## "outcome", "keep", "t", "lodge"}; length 1 is a plain brunt; "lodge" is true on the last link when the body goes through it and
## ends inside it. A pure lookahead: nothing is changed.
static func chainPlan(S: SimState, tier: float, special: bool, b, fr: Dictionary, trav: float) -> Array:
	var out: Array = []
	var cap: float = chainCap(tier, special, S)
	var cur = b
	var r: Dictionary = fr
	var t0: float = fr.t
	var punched: int = 0
	var used: float = 0.0
	var hl: float = float(cfg().houseLink)
	while true:
		var oc: Dictionary = outcomeOf(S, cur, r.y, r.spN, tierAt(S, cur, tier), punched, special)
		var entry: Dictionary = {"b": cur.idx, "spN": r.spN, "y": r.y, "dmg": oc.dmg, "ratio": oc.ratio, "outcome": oc.outcome, "keep": oc.keep, "t": t0, "lodge": false}
		out.append(entry)
		if out.size() == 1 and WorldInterior.fits(S, cur, r.vx / trav, r.vy):
			entry.lodge = true   # the chain inside a tower (interior.gd) takes him: the plan ends here (it plans its own exit)
			break
		if not oc.pass:
			break
		if isHouse(cur):
			used += hl
		else:
			used += 1.0
			punched += 1
		var vx2: float = r.vx * oc.keep
		var vy2: float = r.vy * oc.keep
		if used >= cap - 0.0001 or SimDetMath.hypot(vx2 / trav, vy2) < CHAIN_MIN_SP:
			entry.lodge = true
			break
		var nx: Dictionary = next(S, cur, r.y, vx2, vy2, trav)
		if nx.b < 0:
			entry.lodge = true
			break
		cur = S.buildings[nx.b]
		r = nx.r
		t0 += nx.r.t
	return out


## The structure mass a chain brings down (the planner's read, bystanders.md section 2): the mass of each building it collapses or goes through whole. Nothing here reads a person.
static func chainMass(S: SimState, chain: Array) -> float:
	var m: float = 0.0
	for e in chain:
		if e.outcome == "collapse":
			m += massOf(S.buildings[int(e.b)])
	return m


# ===================================================================== candidates and aim (the planner's interface)

## A four-row table (brunt.json tierFactor, lodgeSeconds) read at a place along its rows: row 0 to 3, a straight line between two rows.
static func _tableAt(tbl: Array, row: float) -> float:
	var i: int = clampi(int(floor(row)), 0, tbl.size() - 1)
	var j: int = mini(i + 1, tbl.size() - 1)
	return float(tbl[i]) + (float(tbl[j]) - float(tbl[i])) * (row - float(i))


## The damage a body does per unit of speed, tierFactor at the send's tier. Under the power model (S.powerOn) there is no tier: it is the table read along its rows by the sender's level (SimPower.level, 0 at base with no power to 1 at the top
## with all of it), so a lodge's last hit, a slab's break and a thrown wreck grow with the level and not in steps (docs/world/power-world.md).
static func tierFactorOf(S: SimState, by, tier: float, special: bool) -> float:
	var c: Dictionary = cfg()
	if S != null and S.powerOn and by != null:
		return _tableAt(c.tierFactor, SimPower.level(by) * 3.0)
	return float(c.tierFactor[tierIx(tier, special)])


## The seconds a lodge or a wall holds a body: lodgeSeconds at the tier, or under the power model along its rows by the sender's level.
static func lodgeSecondsOf(S: SimState, by, tier: float, special: bool) -> float:
	if S != null and S.powerOn and by != null:
		return _tableAt(cfg().lodgeSeconds, SimPower.level(by) * 3.0)
	return lodgeSeconds(tier, special)


## A cheap score used to choose which buildings are worth an aim search: tall, lived-in, undamaged (the housing, never who is inside).
static func _cheap(S: SimState, b, massCap: float) -> float:
	return b.h / (BH * WS) + minf(WorldCollateral.livedMass(S, b), massCap) + (2.0 if b.hp >= b.maxhp else 0.0)


## The buildings worth trying for a launch of D by A: alive, BR_MIN to BR_MAX away in x on either side, in any row, with
## the top above D's height minus 40, the best BR_PRESELECT per side by the cheap score. Ordered by side (-1 then 1) and
## score, then index, so the order is fixed.
## side: 1 or -1 for that side alone (the planner's cone never lets the other through), 0 for both.
static func candidates(S: SimState, D, side: int = 0) -> Array:
	SimField.far()
	var r: Array = _candidatesRead(S, D, side)
	SimField.near()
	return r


static func _candidatesRead(S: SimState, D, side: int = 0) -> Array:
	if S.frame != null and S.swing.active:
		SimSwing.posesNear(S, D.x)   # a field world mid-swing: this plan looks past the pair's reach
	var popCap: float = WorldStructures.buildingMassRef(S)
	var sides: Array = [[], []]
	for bi in WorldStructures.near(S, D.x, BR_MAX):
		var b = S.buildings[bi]
		if not b.alive:
			continue
		var dx: float = SimWrap.sdx(D.x, b.x)
		if side != 0 and (dx < 0.0) != (side < 0):
			continue
		if S.frame != null:
			if b.z - D.z > BR_Z_FRONT or D.z - b.z > BR_Z_BACK:
				continue   # a turned world: rows mean nothing, and the flight can't dart this far in depth
		elif WorldSettle.enabled() and b.row != 1.0 and b.row != 2.0:
			continue   # D1: the scenery rows (0 and 3) are not brunt targets
		if WorldSettle.noTarget(b.landmark):
			continue   # RL-214: a landmark so marked is never aimed at
		var d: float = absf(dx) - b.w * 0.5 if SimBox.square(b) else absf(SimWrap.sdx(D.x, nearEdge(b, -1.0 if dx < 0.0 else 1.0, faceZ(b))))
		if d < BR_MIN or d > BR_MAX:
			continue
		sides[0 if dx < 0.0 else 1].append([_cheap(S, b, popCap), bi, d])
	var out: Array = []
	for s in sides:
		# Whether his height clears a building is the costly part (its ground), so it's only asked of those the choice reaches: the highest
		# scores in turn, then the nearest in turn. A building it isn't asked of couldn't have changed the choice.
		s.sort_custom(func(p, q): return p[0] > q[0] or (p[0] == q[0] and p[1] < q[1]))
		var clears: Dictionary = {}
		var took: int = 0
		for e in s:
			if took >= BR_PRESELECT:
				break
			if _clears(S, D, e[1], clears):
				out.append(e[1])
				took += 1
		if took == 0:
			continue   # none clears: no nearest either
		s.sort_custom(func(p, q): return p[2] < q[2] or (p[2] == q[2] and p[1] < q[1]))
		for e in s:   # the nearest building on this side, whatever its score: the street's own front
			if _clears(S, D, e[1], clears):
				if not out.has(e[1]):
					out.append(e[1])
				break
	return out


## He isn't above this building's top by more than the margin. memo: this side's answers so far.
static func _clears(S: SimState, D, bi: int, memo: Dictionary) -> bool:
	var v = memo.get(bi)
	if v != null:
		return v
	var b = S.buildings[bi]
	var r: bool = D.y <= WorldStructures.baseY(S, b) + WorldStructures.curH(b) + 40.0
	memo[bi] = r
	return r


## The launch that brings the target D (launched by A with the given force and tier factor) into building b, or null:
## the first uy in AIM_UY whose flight enters b above the ground and below its top at AIM_MIN_SP or more. The result has
## the plan fields the launch needs (ux, uy, fm) and "brunt": {"b", "hit", "chain", "mass", "z1", "aimD"}.
static func aim(S: SimState, A, D, b, force: float, tierF: float, special: bool = false):
	return _aimBy(S, A, D, b, force, tierF, special, AIM_UY, false)


## The planner's send aimed inside the interior chain's gate (sim/director/launch.gd interiorAim; World's finding of
## 2026-10-19): as aim, over the planner's uys, and only a flight whose arrival fits WorldInterior's angle band.
## Its "brunt" carries "inside": true. Null when none does.
static func aimInside(S: SimState, A, D, b, force: float, tierF: float, special: bool, uys: Array):
	return _aimBy(S, A, D, b, force, tierF, special, uys, true)


static func _aimBy(S: SimState, A, D, b, force: float, tierF: float, special: bool, uys: Array, inside: bool):
	var sign_: float = 1.0 if SimWrap.sdx(D.x, b.x) >= 0.0 else -1.0
	for uy in uys:
		var trav: float = WorldSlide.launchTravel(sign_, uy)
		var fa: float = SimPower.fit(S, force, sign_, uy)   # what doLaunch will fly
		var fr: Dictionary = flightTo(S, D.x, D.y, WorldSlide.launchVX(sign_, uy, fa * tierF), uy * fa * tierF, trav, b, D.z)
		if fr.ok and fr.spN >= AIM_MIN_SP and (not inside or WorldInterior.fits(S, b, fr.vx / trav, fr.vy)):
			var chain: Array = chainPlan(S, tierOf(A, D), special, b, fr, trav)
			var edge: float = nearEdge(b, sign_, faceZ(b))
			var plan := {"ux": sign_, "uy": float(uy), "fm": 1.0, "name": "BUILDING SMASH",
				"brunt": {"b": b.idx, "hit": fr, "chain": chain, "mass": chainMass(S, chain), "z1": faceZ(b), "aimD": absf(SimWrap.sdx(D.x, edge))}}
			if inside:
				plan.brunt["inside"] = true
			return plan
	return null



## The kept buildings' aims with one flight an arc a side (Encounter's launch cuts: docs/design/buildings.md section 8): {building index:
## its plan, or null}, each the plan aim gives it. On a flat world a flight doesn't depend on the building it's asked about (it ends at
## that building's face, the water or the ground), so each arc is flown once a side and every building's crossing is read from the one
## flight, by the same steps as flightTo. With depth on each target has its own depth waypoint, so each building is aimed alone.
static func aimShared(S: SimState, A, D, bis: Array, force: float, tierF: float, special: bool = false) -> Dictionary:
	var out: Dictionary = {}
	if S.depthOn:
		for bi in bis:
			out[bi] = aim(S, A, D, S.buildings[bi], force, tierF, special)
		return out
	for sign_ in [-1.0, 1.0]:
		var left: Array = []
		for bi in bis:
			if (1.0 if SimWrap.sdx(D.x, S.buildings[bi].x) >= 0.0 else -1.0) == sign_:
				left.append(bi)
		for uy in AIM_UY:
			if left.is_empty():
				break
			var trav: float = WorldSlide.launchTravel(sign_, uy)
			var fa: float = SimPower.fit(S, force, sign_, uy)   # what doLaunch will fly
			var hits: Dictionary = _flightToAll(S, D.x, D.y, WorldSlide.launchVX(sign_, uy, fa * tierF), uy * fa * tierF, trav, left)
			var still: Array = []
			for bi in left:
				var fr: Dictionary = hits[bi]
				if fr.ok and fr.spN >= AIM_MIN_SP:
					var b = S.buildings[bi]
					var chain: Array = chainPlan(S, tierOf(A, D), special, b, fr, trav)
					var edge: float = nearEdge(b, sign_, faceZ(b))
					out[bi] = {"ux": sign_, "uy": float(uy), "fm": 1.0, "name": "BUILDING SMASH",
						"brunt": {"b": b.idx, "hit": fr, "chain": chain, "mass": chainMass(S, chain), "z1": faceZ(b), "aimD": absf(SimWrap.sdx(D.x, edge))}}
				else:
					still.append(bi)
			left = still
		for bi in left:
			out[bi] = null
	return out


## flightTo for several buildings at once on a flat world: one integration, and each building's result as flightTo gives it.
static func _flightToAll(S: SimState, x0: float, y0: float, vx0: float, vy0: float, trav: float, bis: Array) -> Dictionary:
	SimField.far()
	var r: Dictionary = _flightToAllRead(S, x0, y0, vx0, vy0, trav, bis)
	SimField.near()
	return r


static func _flightToAllRead(S: SimState, x0: float, y0: float, vx0: float, vy0: float, trav: float, bis: Array) -> Dictionary:
	var dt: float = SimConst.DT
	var kAir: float = SimDetMath.pow(0.55, dt)
	var dir: float = -1.0 if vx0 < 0.0 else 1.0
	var res: Dictionary = {}
	var live: Array = []
	for bi in bis:
		var b = S.buildings[bi]
		var edge: float = nearEdge(b, dir, faceZ(b))
		var ahead: float = SimWrap.sdx(x0, edge) * dir
		if ahead < 0.0 or ahead > FLIGHT_X_MAX:
			res[bi] = {"ok": false}
			continue
		var gy: float = WorldStructures.baseY(S, b)
		live.append([bi, edge, gy, gy + WorldStructures.curH(b), ahead])
	if live.is_empty():
		return res
	if y0 < WorldWater.surfaceAt(S, x0):
		for e in live:
			res[e[0]] = {"ok": false}
		return res
	var x: float = x0
	var y: float = y0
	var vx: float = vx0
	var vy: float = vy0
	var t: float = 0.0
	for n in range(FLIGHT_STEPS):
		var ox: float = x
		var oy: float = y
		t += dt
		vy -= 1000.0 * dt
		vx *= kAir
		x = SimWrap.wrap(x + vx * dt)
		y += vy * dt
		if y < WorldWater.surfaceAt(S, x):
			break   # a flight that enters water is the runtime's, not a brunt's
		var keep: Array = []
		for e in live:
			var fr: float = crossFrac(ox, x, float(e[1]), dir)
			if fr >= 0.0:
				var yc: float = oy + (y - oy) * fr
				if yc > float(e[2]) - 10.0 and yc < float(e[3]):
					res[e[0]] = {"ok": true, "t": t - dt * (1.0 - fr), "x": float(e[1]), "y": yc, "vx": vx, "vy": vy, "spN": SimDetMath.hypot(vx / trav, vy), "dir": dir, "aimD": float(e[4])}
				else:
					res[e[0]] = {"ok": false}
				continue
			if SimWrap.sdx(ox, x) * dir > 0.0 and SimWrap.sdx(float(e[1]), x) * dir > 0.0:
				res[e[0]] = {"ok": false}
				continue
			keep.append(e)
		live = keep
		if live.is_empty():
			return res
		if y <= WorldTerrain.groundY(S, x):
			break
	for e in live:
		res[e[0]] = {"ok": false}
	return res


# ===================================================================== the roof send: a felled body down into a house (the planner's interface)

## A house a roof send may take, by what it is (not by where the body is): standing, under FLOORS_MIN floors, in rows 1 or 2 on a settled world (D1: never the scenery rows), never a landmark marked not to be aimed at (RL-214).
static func roofTarget(b) -> bool:
	if not b.alive or not isHouse(b) or WorldSettle.noTarget(b.landmark):
		return false
	return not WorldSettle.enabled() or b.row == 1.0 or b.row == 2.0


## The houses a roof send of the body D may be aimed at, nearest first (by the x distance to the near wall, then the index): roofTarget, within reach in x, its roof at least dropBh below him. Empty with the switch off.
## For a felled pack body only: nothing in a fight's launch asks. The planner applies its cone to each (as it does for BUILDING SMASH), orders them by its own care, and asks aimDown.
## A: the player whose blow sent the body (Game Design, rulings 2026-12-11 section 8). With him a roof is a candidate only if it can be touched within capBelowBh below and capAsideBh aside of HIM (the camera frames the player,
## not the body): its roof top at most that far below him, and its nearest wall at most that far aside. Without him, as before: only the body's reach. aimDown checks the real contact.
static func roofCandidates(S: SimState, D, A = null) -> Array:
	if not roofOn():
		return []
	SimField.far()
	var r: Array = _roofCandidatesRead(S, D, A)
	SimField.near()
	return r


static func _roofCandidatesRead(S: SimState, D, A = null) -> Array:
	if S.frame != null and S.swing.active:
		SimSwing.posesNear(S, D.x)
	var c: Dictionary = roofCfg()
	var reach: float = float(c.reachBh) * BH
	var out: Array = []
	for bi in WorldStructures.near(S, D.x, reach + 800.0):
		var b = S.buildings[bi]
		var dx: float = SimWrap.sdx(D.x, b.x)
		if absf(dx) - 0.5 * (b.w + b.d) > reach or not roofTarget(b):   # (half the width and the depth: no footprint reaches further along the strip, however it is turned)
			continue
		if S.frame != null and (b.z - D.z > BR_Z_FRONT or D.z - b.z > BR_Z_BACK):
			continue
		var d: float = maxf(0.0, absf(dx) - widthX(b) * 0.5)
		if d > reach or (A != null and maxf(0.0, absf(SimWrap.sdx(A.x, b.x)) - widthX(b) * 0.5) > float(c.capAsideBh) * BH):
			continue   # out of reach, or outside the box round the player to a side: said before the ground under it is read
		var top: float = WorldStructures.baseY(S, b) + WorldStructures.curH(b)
		if top > D.y - float(c.dropBh) * BH or (A != null and A.y - top > float(c.capBelowBh) * BH):
			continue   # his roof isn't below him, or it's outside the box downward
		out.append([d, bi])
	out.sort_custom(func(p, q): return p[0] < q[0] or (p[0] == q[0] and p[1] < q[1]))
	return out.map(func(e): return e[1])


## One step of a segment (s0, y0) to (s1, y1) against a house's box, s the distance along the send's way: near and far its walls, top its roof, low the bottom of the part of the near wall that counts, base its foot.
## Returns {} (no contact yet), {"miss": true} (he is past it, or meets the wall too low), or {"fr": the share of the step, "y": the height, "s": the place, "wall": entered by the near wall}.
static func roofEntry(s0: float, y0: float, s1: float, y1: float, near: float, far: float, top: float, low: float, base: float) -> Dictionary:
	if s0 < near and s1 >= near:
		var fr: float = (near - s0) / (s1 - s0)
		var yc: float = y0 + (y1 - y0) * fr
		if yc <= top:
			if yc < low or yc < base - 10.0:
				return {"miss": true}
			return {"fr": fr, "y": yc, "s": near, "wall": true}
	if y0 > top and y1 <= top:
		var fy: float = (y0 - top) / (y0 - y1)
		var sc: float = s0 + (s1 - s0) * fy
		if sc > far:
			return {"miss": true}
		if sc >= near:
			return {"fr": fy, "y": top, "s": sc, "wall": false}
	if s0 > far:
		return {"miss": true}
	return {}


## The launch direction's uy (ux is 1) whose velocity is deg below level: launchVX carries the traversal factor, so tan(deg) = a / launchTravel(1, a), solved for a.
static func _downUy(deg: float) -> float:
	var rad: float = deg * SimMathx.PI / 180.0
	var t: float = SimDetMath.sin(rad) / SimDetMath.cos(rad)
	var T: float = SimPower.trav
	return (-(1.0 - t) + sqrt((1.0 - t) * (1.0 - t) + 4.0 * T * t)) * 0.5


## How far along its way a send at deg below level has gone when it has fallen drop units (no ground, no buildings): the same integration as the flight.
static func _runAt(S: SimState, deg: float, force: float, tierF: float, sign_: float, drop: float) -> float:
	var uy: float = _downUy(deg)
	var fa: float = SimPower.fit(S, force, sign_, uy)
	var vx: float = absf(WorldSlide.launchVX(sign_, -uy, fa * tierF))
	var vy: float = -uy * fa * tierF
	var dt: float = SimConst.DT
	var kAir: float = SimDetMath.pow(0.55, dt)
	var s: float = 0.0
	var y: float = 0.0
	for n in range(FLIGHT_STEPS):
		var os: float = s
		var oy: float = y
		vy -= 1000.0 * dt
		vx *= kAir
		s += vx * dt
		y += vy * dt
		if y <= -drop:
			return os + (s - os) * ((oy + drop) / (oy - y))
	return s


## The planned flight of a send down into house b, or {"ok": false}: it must enter the roof or the top of the near wall before the ground or water, at AIM_MIN_SP or more, within reach, and pass through no other standing
## building on the way (the picture must not show him go through one he does not break). vx0 and vy0 are the launch's.
static func _flightRoof(S: SimState, D, b, vx0: float, vy0: float, trav: float) -> Dictionary:
	var c: Dictionary = roofCfg()
	var dt: float = SimConst.DT
	var kAir: float = SimDetMath.pow(0.55, dt)
	var dir: float = -1.0 if vx0 < 0.0 else 1.0
	var near: float = SimWrap.sdx(D.x, nearEdge(b, dir, b.z)) * dir
	var far: float = SimWrap.sdx(D.x, farEdgeAt(b, dir, b.z)) * dir
	var base: float = WorldStructures.baseY(S, b)
	var top: float = base + WorldStructures.curH(b)
	var low: float = top - (top - base) * float(c.wallTop)
	if far <= 0.0 or D.y < WorldWater.surfaceAt(S, D.x):
		return {"ok": false}
	var body: Array = WorldLanes.body()
	var aimD: float = maxf(near, 1.0)
	var others: Array = []   # the other buildings on the way, each read once: [centre x, half width, centre z, half depth and the body's, foot, top]
	for oi in WorldStructures.along(S, D.x, SimWrap.wrap(D.x + dir * (maxf(far, 0.0) + 200.0)), body[0] + 64.0):
		var o = S.buildings[oi]
		var hz: float = SimBox.halfZ(o) + body[2]
		if oi == b.idx or not o.alive or o.z - hz > maxf(D.z, b.z) + 1.0 or o.z + hz < minf(D.z, b.z) - 1.0:   # his depth stays between his own and the house's (zAt)
			continue
		var oBase: float = WorldStructures.baseY(S, o)
		others.append([o.x, SimBox.halfX(o), o.z, hz, oBase, oBase + WorldStructures.curH(o)])
	var s: float = 0.0
	var y: float = D.y
	var vx: float = absf(vx0)
	var vy: float = vy0
	var t: float = 0.0
	for n in range(FLIGHT_STEPS):
		var os: float = s
		var oy: float = y
		var ox: float = SimWrap.wrap(D.x + dir * os)
		var zn: float = zAt(D.x, D.z, b.z, aimD, ox)
		t += dt
		vy -= 1000.0 * dt
		vx *= kAir
		s += vx * dt
		y += vy * dt
		var x: float = SimWrap.wrap(D.x + dir * s)
		var e: Dictionary = roofEntry(os, oy, s, y, near, far, top, low, base)
		var upTo: float = float(e.get("fr", 1.0))
		var my: float = oy + (y - oy) * upTo * 0.5
		var ms: float = os + (s - os) * upTo * 0.5
		for o in others:
			if my > o[5] or my < o[4] or absf(zn - o[2]) > o[3]:
				continue
			if absf(SimWrap.sdx(o[0], SimWrap.wrap(D.x + dir * ms))) < o[1]:
				return {"ok": false}
		if e.has("miss"):
			return {"ok": false}
		if e.has("fr"):
			var spN: float = SimDetMath.hypot(vx / trav, vy)
			if spN < AIM_MIN_SP or float(e.s) > float(c.reachBh) * BH:
				return {"ok": false}
			return {"ok": true, "t": t - dt * (1.0 - float(e.fr)), "x": SimWrap.wrap(D.x + dir * float(e.s)), "y": float(e.y), "vx": vx * dir, "vy": vy, "spN": spN, "dir": dir, "aimD": aimD, "wall": e.wall, "s": float(e.s)}
		if y < WorldWater.surfaceAt(S, x) or y <= WorldTerrain.groundY(S, x):
			return {"ok": false}
	return {"ok": false}


## The launch that sends D (felled by A, with the given force and tier factor) down into house b, or null. Up to one arc for each point of the roof in aimAt, solved for the angle between minDeg and maxDeg
## below level that passes through it; the first whose flight enters counts. The plan is as aim's (ux, uy below 0, fm, "brunt") with "name" "ROOF SMASH" and "roof": true. The planner applies its cone first.
## The plan reads the ground the flight will meet (the live level, not the far one the upward aims read): a send down skims close to the ground, and a rise the coarse read misses puts him into the street short of the house.
static func aimDown(S: SimState, A, D, b, force: float, tierF: float):
	if not roofOn() or not roofTarget(b):
		return null
	var farOpen: int = SimField._far   # a caller may stand in a far read: leave it for the plan, and give it back
	for i in range(farOpen):
		SimField.near()
	var r = _aimDownRead(S, A, D, b, force, tierF)
	for i in range(farOpen):
		SimField.far()
	return r


static func _aimDownRead(S: SimState, A, D, b, force: float, tierF: float):
	var c: Dictionary = roofCfg()
	var sign_: float = 1.0 if SimWrap.sdx(D.x, b.x) >= 0.0 else -1.0
	var near: float = SimWrap.sdx(D.x, nearEdge(b, sign_, b.z)) * sign_
	var wide: float = widthX(b)
	var top: float = WorldStructures.baseY(S, b) + WorldStructures.curH(b)
	var drop: float = D.y - top
	if drop < float(c.dropBh) * BH:
		return null
	var capB: float = float(c.capBelowBh) * BH
	var capA: float = float(c.capAsideBh) * BH
	if A.y - top > capB or maxf(0.0, absf(SimWrap.sdx(A.x, b.x)) - wide * 0.5) > capA:
		return null   # no contact on it can be inside the box round the player (section 8)
	var minD: float = float(c.minDeg)
	var maxD: float = float(c.maxDeg)
	# Most houses are out of the angles' reach: say so before any flight. The shallowest send is below the counted wall before the house, or the steepest passes over it.
	var base: float = WorldStructures.baseY(S, b)
	if _runAt(S, minD, force, tierF, sign_, D.y - (top - (top - base) * float(c.wallTop))) < near or _runAt(S, maxD, force, tierF, sign_, drop) > near + wide:
		return null
	# The arcs' targets: the roof (the near quarter, the middle and the far quarter: aimAt) and then the top third of the near wall (aimWall). Each is [where along, how far he has fallen there]. A target outside the box
	# round the player, or out of reach of every angle, is passed over without a flight: with the box on, a house just inside it has only its near wall to touch.
	var targets: Array = []
	for share in c.aimAt:
		targets.append([near + wide * float(share), drop, top])
	var wallH: float = (top - base) * float(c.wallTop)
	for share in c.aimWall:
		var yw: float = top - wallH * float(share)
		targets.append([near, D.y - yw, yw])
	var tried: Array = []
	for tg in targets:
		var want: float = tg[0]
		if A.y - float(tg[2]) > capB or absf(SimWrap.sdx(A.x, SimWrap.wrap(D.x + sign_ * want))) > capA:
			continue
		if _runAt(S, minD, force, tierF, sign_, tg[1]) < want - 1.0 or _runAt(S, maxD, force, tierF, sign_, tg[1]) > want + 1.0:
			continue
		var lo: float = minD
		var hi: float = maxD
		for it in range(8):   # steeper lands shorter
			var mid: float = (lo + hi) * 0.5
			if _runAt(S, mid, force, tierF, sign_, tg[1]) > want:
				lo = mid
			else:
				hi = mid
		var deg: float = (lo + hi) * 0.5
		if tried.any(func(d): return absf(d - deg) < 0.5):
			continue   # the angle is at a limit: the same arc again
		tried.append(deg)
		var uy: float = _downUy(deg)
		var trav: float = WorldSlide.launchTravel(sign_, -uy)
		var fa: float = SimPower.fit(S, force, sign_, -uy)
		var fr: Dictionary = _flightRoof(S, D, b, WorldSlide.launchVX(sign_, -uy, fa * tierF), -uy * fa * tierF, trav)
		if not fr.ok:
			continue
		if A.y - float(fr.y) > capB or absf(SimWrap.sdx(A.x, float(fr.x))) > capA:
			continue   # this arc touches it outside the box round the player: another may not (section 8)
		var oc: Dictionary = outcomeOf(S, b, fr.y, fr.spN, tierAt(S, b, tierOf(A, D)), 0, false)
		var chain: Array = [{"b": b.idx, "spN": fr.spN, "y": fr.y, "dmg": b.hp, "ratio": oc.ratio, "outcome": "collapse", "keep": float(cfg().houseKeep), "t": fr.t, "lodge": false}]
		return {"ux": sign_, "uy": -uy, "fm": 1.0, "name": "ROOF SMASH", "roof": true, "deg": deg,
			"brunt": {"b": b.idx, "hit": fr, "chain": chain, "mass": chainMass(S, chain), "z1": b.z, "aimD": fr.aimD}}
	return null


## A start's clear ground (25 December 2026: a dealt Pile-On stood the player in a gap between two houses narrower than the body, and nothing could reach them): no standing building within clearBodies body widths of
## either side of a body standing at x on the fight's plane. Reads only.
static func clearAt(S: SimState, x: float) -> bool:
	var w: float = float(roofCfg().clearBodies) * 2.0 * SimDepth.rx
	for bi in WorldStructures.near(S, x, w + 800.0):
		var b = S.buildings[bi]
		if not b.alive or not SimBox.span(b, 0.0, SimDepth.rx, SimDepth.rz):
			continue
		var at: float = SimWrap.sdx(x, b.x)
		if at + SimBox.lo < w and at + SimBox.hi > -w:
			return false
	return true


## May the start be at x: clear for the first seat in the fight there, and for every other seat where it stands beside that one (they keep their places when they move). With the walls off, any x.
static func startClearAt(S: SimState, x: float) -> bool:
	if not S.wallsOn or S.depthOn or float(roofCfg().clearBodies) <= 0.0:
		return true
	var first = null
	for k in range(SimHorde.seats):
		var f = S.fighters[k]
		if f.out:
			continue
		if first == null:
			first = f
		if not clearAt(S, SimWrap.wrap(x + SimWrap.sdx(first.x, f.x))):
			return false
	return true


## x where it may be a start, else the nearest dry x along the ground that may, within clearReachBh (a column at a time, +x first at each distance); NAN where there is none.
static func startNear(S: SimState, x: float) -> float:
	if startClearAt(S, x):
		return x
	for k in range(1, int(float(roofCfg().clearReachBh) * BH / SimConst.COL) + 1):
		for way in [1.0, -1.0]:
			var at: float = SimWrap.wrap(x + way * float(k) * SimConst.COL)
			if startClearAt(S, at) and not WorldTerrain.seaAt(S, at) and WorldWater.surfaceAt(S, at) <= WorldTerrain.groundY(S, at) + 1.0:
				return at
	return NAN


## Where a Pile-On may start with roofs in reach: {"ok", "x", "houses", "sends", "place", "small"}. The whole ring is searched (Game Design, rulings 2026-12-11 section 1b). houses: the houses in roof reach of a body
## startUpBh over the ground at x, on the fight's plane (roofCandidates' count). sends: how many of them a send from there takes, both ways (inside the cone, with an angle between minDeg and maxDeg that comes down on
## the house, at the first fighter's send speed). The pick: a spot with startHouses or more in reach before one with fewer, then the most sends, then the nearest to wantX (Game Design, section 1c: also where no
## spot has startHouses). small: the planet had no spot with startHouses. place: the planet's place id of the nearest house with a send. A pure read of the world as built; Encounter's
## setup calls it and moves the seats.
static func roofStart(S: SimState, wantX: float) -> Dictionary:
	SimField.far()   # a look far round the planet: the planner's read, as roofCandidates'
	var r: Dictionary = _roofStartRead(S, wantX)
	if r.ok and not startClearAt(S, float(r.x)):   # the spot as picked, moved along the ground to clear ground; with none near, the best spot that is clear
		# a clear wantX that near the pick is kept: the director reads again from the seat already moved, and has to get that spot back
		var near_: bool = absf(SimWrap.sdx(wantX, float(r.x))) <= float(roofCfg().clearReachBh) * BH and startClearAt(S, wantX)
		var at: float = wantX if near_ else startNear(S, float(r.x))
		if is_nan(at):
			r = _roofStartRead(S, wantX, true)
		else:
			r.x = at
	SimField.near()
	return r


static func _roofStartRead(S: SimState, wantX: float, clearOnly: bool = false) -> Dictionary:
	var c: Dictionary = roofCfg()
	var reach: float = float(c.reachBh) * BH
	var slope: float = SimDetMath.sin(ROOF_CONE_DEG * SimMathx.PI / 180.0) / SimDetMath.cos(ROOF_CONE_DEG * SimMathx.PI / 180.0)
	var force: float = SimPower.sendForce(S, S.fighters[0], 1800.0, "koFallback")
	var tierF: float = SimForms.launchMul(S, S.fighters[0])
	var want: int = int(c.startHouses)
	var seen: Dictionary = {}
	var pick: Dictionary = {"ok": false, "x": wantX, "houses": 0, "sends": 0, "place": -1, "small": true}
	var key1: int = 0
	var far: float = 0.0
	var homes: Array = []      # the houses near the fight's plane, and each one's roof height, width and distance off the plane: read once (a house's ground is the costly part)
	var info: Dictionary = {}  # building index -> [roof y, width, off]
	for bi in range(S.buildings.size()):
		var b = S.buildings[bi]
		if not roofTarget(b) or b.z > BR_Z_FRONT or -b.z > BR_Z_BACK:
			continue
		homes.append(b)
		info[bi] = [WorldStructures.baseY(S, b) + WorldStructures.curH(b), widthX(b), maxf(0.0, absf(b.z) - SimBox.halfZ(b))]
	for h in homes:
		for off in [-1650.0, -900.0, 0.0, 900.0, 1650.0]:   # spots round every house near the fight's plane, one to 4 bh of ring
			var x: float = SimWrap.wrap(h.x + off)
			var cell: int = int(x / 300.0)
			if seen.has(cell) or (clearOnly and not startClearAt(S, x)):
				continue
			seen[cell] = true
			var up: float = WorldTerrain.groundY(S, x) + float(c.startUpBh) * BH
			var n: int = 0
			var open: Array = []   # [along, building, drop]: in reach and inside the cone
			for bi in WorldStructures.near(S, x, reach + 800.0):
				var v = info.get(bi)
				if v == null:
					continue
				var b = S.buildings[bi]
				var along: float = maxf(0.0, absf(SimWrap.sdx(x, b.x)) - v[1] * 0.5)
				if along > reach or up - v[0] < float(c.dropBh) * BH:
					continue
				n += 1
				if v[2] <= slope * along:
					open.append([along, b, up - v[0], v[1]])
			var k1: int = 1 if n >= want else 0
			var d: float = absf(SimWrap.sdx(wantX, x))
			if k1 < key1 or (k1 == key1 and (open.size() < int(pick.sends) or (open.size() == int(pick.sends) and d >= far and pick.ok))):
				continue   # it cannot beat the pick: no flights asked
			var sends: int = 0
			var place: int = -1
			var best: float = 1.0e18
			for e in open:
				var sign_: float = 1.0 if SimWrap.sdx(x, e[1].x) >= 0.0 else -1.0
				if _runAt(S, float(c.minDeg), force, tierF, sign_, e[2]) < e[0] or _runAt(S, float(c.maxDeg), force, tierF, sign_, e[2]) > e[0] + e[3]:
					continue
				sends += 1
				if e[0] < best:
					best = e[0]
					place = e[1].place
			if n == 0 or (pick.ok and k1 == key1 and (sends < int(pick.sends) or (sends == int(pick.sends) and d >= far))):
				continue
			key1 = k1
			far = d
			pick = {"ok": true, "x": x, "houses": n, "sends": sends, "place": place, "small": n < want}
	return pick


# ===================================================================== the runtime

## Give a launched fighter his aim from the plan (doLaunch): the building, the depth waypoints and the chain token.
static func arm(S: SimState, f, att, plan: Dictionary) -> void:
	f.aimB = -1
	f.aimX0 = f.x
	f.aimZ0 = f.z if S.depthOn else 0.0
	f.aimZ1 = 0.0
	f.aimD = 1.0
	f.chainEvt = 0.0
	f.flightHits = 0
	f.splashed = PackedInt32Array()
	f.meetB = -1   # the projectile meeting: no face held (a new launch's contact with the same wall is a new meeting)
	f.meetFace = 0
	if bool(plan.get("throw", false)) and WorldContact.plowOn():
		f.splashed.append(MARK_THROWN)
	var share: float = float(plan.get("trenchShare", 0.0))
	if share > 0.0 and WorldTrench.sizedOn():
		f.splashed.append(MARK_SIZED - clampi(roundi(share * 100.0), 1, 200))
	# a new launch starts a new journey (world/contact.gd) and takes the next launch number, which its events carry
	f.jContacts = 0
	f.jT = 0
	f.jV0 = 0.0
	f.tumbleT = -1
	f.contactT = 0
	f.jLips = 0
	f.slideDmg = 0.0
	f.launchN += 1
	var slot: float = float(S.fighters.find(f))
	for i in range(S.out.fx.size() - 1, -1, -1):
		var le = S.out.fx[i]
		if le.type == "launch" and le.actor == slot:
			le.n = f.launchN
			break
	if not plan.has("brunt"):
		return
	var br: Dictionary = plan.brunt
	if plan.get("roof", false):
		f.splashed.append(MARK_ROOF)
	f.aimB = br.b
	f.aimZ1 = br.z1
	f.aimD = maxf(br.aimD, 1.0)
	if br.chain.size() > 1:
		f.chainEvt = WorldCollateral.beginEvent(S, "chain", att)
	var b = S.buildings[br.b]
	SimFx.launchDepth(S, f, att, br.hit.x, br.hit.y, br.z1, br.b, br.hit.t, br.chain.size())


## The fighter's depth for this tick: a smoothstep of his x progress toward the aimed building's face, easing back to the
## plane when he is not aimed. A function of state; it enters no physics.
static func zAt(x0: float, z0: float, z1: float, d: float, x: float) -> float:
	var p: float = clampf(absf(SimWrap.sdx(x0, x)) / d, 0.0, 1.0)
	return z0 + (z1 - z0) * p * p * (3.0 - 2.0 * p)


static func stepZ(S: SimState, f, dt: float) -> void:
	if f.aimB >= 0:
		f.z = zAt(f.aimX0, f.aimZ0, f.aimZ1, f.aimD, f.x)
	elif f.jContacts == 0 and f.splashed.has(MARK_ROOF) and f.splashed.has(MARK_HOUSE):
		pass   # down through a roof (roofHit set him to the house's depth): he keeps it to the street, so he never leaves the house by a wall he did not break; it eases back as ever once he has met the ground
	elif S.meetOn and f.flightHits > 0 and f.wallZ <= 0:
		pass   # a flight that has met a building keeps its depth: the next buildings on the street are on his path (the projectile meeting)
	elif f.wallZ > 0:
		if S.meetOn:   # an embed (holdBody): he hangs at the face for the hold, then falls
			f.vx = 0.0
			f.vy = 0.0
	elif f.z != 0.0:
		f.z *= SimDetMath.pow(0.001, dt)
		if absf(f.z) < 0.5:
			f.z = 0.0


## The flight is over (a landing, a slide, water, a rebound): drop the aim, close the chain's token, release the depth.
static func endFlight(S: SimState, f) -> void:
	f.interior = null
	f.aimB = -1
	if f.chainEvt != 0.0:
		WorldCollateral.endEvent(S, f.chainEvt)
		f.chainEvt = 0.0


## Called each tick of a launched flight after the move, with the position before it (ox, oy): did the fighter cross the
## aimed building's near edge? If so, resolve the hit and carry on, rebound or end. Returns true if a hit happened.
static func checkHit(S: SimState, f, ox: float, oy: float) -> bool:
	if S.meetOn and not f.splashed.has(MARK_ROOF):
		return _checkMeet(S, f, ox, oy)   # B2 lifted: any building the swept body meets, not only the aimed one; SimMeet decides
	if S.depthOn:
		return _checkHitSwept(S, f, ox, oy)
	if f.aimB < 0:
		return false
	var b = S.buildings[f.aimB]
	if not b.alive or WorldSettle.noTarget(b.landmark):   # RL-243: a landmark barred by c09 is not struck: he flies on, nothing shown
		f.aimB = -1
		return false
	var dir: float = -1.0 if f.vx < 0.0 else 1.0
	if f.splashed.has(MARK_ROOF) and isHouse(b):
		return _checkRoof(S, f, b, ox, oy, dir)
	var edge: float = nearEdge(b, dir, faceZ(b))
	var fr: float = crossFrac(ox, f.x, edge, dir)
	if fr < 0.0:
		if SimWrap.sdx(edge, f.x) * dir > widthX(b):
			f.aimB = -1   # flew past without touching it
		return false
	var yc: float = oy + (f.y - oy) * fr
	var gy: float = WorldStructures.baseY(S, b)
	if yc < gy - 10.0 or yc > gy + WorldStructures.curH(b):
		f.aimB = -1
		return false
	if S.ricOn and SimRicochet.offFace(S, f, b, yc, edge, dir):
		return true   # Simulation's ricochet: he glanced off the face, and struck nothing
	hit(S, f, b, yc, edge, dir)
	return true


## Has this flight gone through building i (the projectile meeting)?
static func _passed(f, i: int) -> bool:
	return f.splashed.has(MARK_PASS - i)


## The projectile meeting for a launched flight (S.meetOn; docs/architecture/projectile-meet.md): any standing building the swept body meets this tick, from where it was (ox, oy) to where it is, at the depth it was
## moved at, aimed or not. The face's normal splits his unboosted speed (the flight's own, over the launch's travel) into the speed into the face and the speed in its plane; SimMeet.meet decides and applies it (World's `take`
## on the building, the body's hurt, the building_hit event), and the body flies on by what it returns: through at the speed left, held at the face (an embed, `holdBody`), or back off the face and along it. A roof or a floor
## is not a face meeting (he lands, as today). A building he has gone through is not met again; the launch's aim and chain are the planner's alone.
static func _checkMeet(S: SimState, f, ox: float, oy: float) -> bool:
	# one contact is one meeting (SimMeet): on the face it met, he slides along it. A flight has no speed in depth, so a move into the
	# face loses its part along the street and he goes straight up or down it. True then too: his place and speed changed.
	var slid: bool = false
	if f.meetB >= 0 and SimMeet.onFace(S, f, ox, oy, f.z):
		SimMeet.faceNormal(S, f)
		if SimWrap.sdx(ox, f.x) * SimBox.nx < -SimMeet.INTO:
			f.x = ox
			f.vx = 0.0
			slid = true
	var body: Array = WorldLanes.body()
	var list: Array = WorldStructures.along(S, ox, f.x, body[0] + 64.0)
	list = list.filter(func(i): return not passes(S, S.buildings[i]) and not _passed(f, i) and i != f.meetB)
	if list.is_empty():
		return slid
	var hr: Dictionary = _sweepReach(S, f, list, ox, oy, f.x, f.y, f.vx / (f.launchT if f.launchT > 0.0 else 1.0), f.vy, _sender(S, f))
	if not hr.hit:
		return slid
	var face: String = String(hr.face)
	if face == "top" or face == "bottom":
		return slid
	var b = S.buildings[int(hr.b)]
	var trav: float = f.launchT if f.launchT > 0.0 else 1.0
	var vx: float = f.vx / trav
	var vy: float = f.vy
	var nx: float = float(hr.get("nx", 0.0))
	var nz: float = float(hr.get("nz", 0.0))
	var nl: float = sqrt(nx * nx + nz * nz)
	if nl <= 0.0:
		nx = -1.0 if vx > 0.0 else 1.0
		nz = 0.0
	else:
		nx /= nl
		nz /= nl
	var dn: float = vx * nx   # (the face's normal points out of it: into the face is dn < 0; a flight has no speed in depth)
	var vi: float = maxf(0.0, -dn)
	var px: float = vx - dn * nx
	var pz: float = -dn * nz
	var vp: float = sqrt(px * px + vy * vy + pz * pz)
	var y: float = float(hr.y)
	f.x = float(hr.x)
	f.y = y
	var by = _sender(S, f)
	var d: Dictionary = SimMeet.meet(S, f, b, y, vi, vp, by, face, f.x, f.z)
	SimMeet.hold(f, int(hr.b), hr, String(d.outcome))
	f.flightHits += 1
	match String(d.outcome):
		"through":
			f.splashed.append(MARK_PASS - b.idx)
			var m: float = float(d.throughMul)
			f.vx *= m
			f.vy *= m
			if f.aimB == b.idx:
				f.aimB = -1
		"embed":
			holdBody(S, f, float(d.hold))
			f.vx = 0.0
			f.vy = 0.0
			endFlight(S, f)
		_:
			if not S.depthOn and f.z - b.z - SimBox.halfZ(b) > float(body[2]):   # off a house of the front row
				f.splashed.append(MARK_CAUGHT)
			var am: float = float(d.alongMul)
			var away: float = float(d.away)
			f.vx = (px * am + nx * away) * trav
			f.vy = vy * am
			endFlight(S, f)
	return true


## A body sliding along the ground meets a building the way a flying one does (S.meetOn; Orb, 2026-12-24: "I want to see the building destruction"): the flight's own sweep and SimMeet's own rule, on the slide's ground
## speed. With the force to go through it, a house comes down and a tower takes the hit at the floor he meets (and falls if that spends it), and he slides on with what is left; with less, the slide ends at the face (an
## embed holds him there; on the ground a bounce doesn't come back off it). A landmark barred by c09 stops him as a wall of ground does and takes nothing. Called by WorldContact.stepFighter after a tick's slide from
## (xa, ya) to where the body is now, before the trench is cut; it changes the body, not the fighter's place.
static func slideMeet(S: SimState, f, b: WorldContact.Body, xa: float, ya: float, ev: Array) -> void:
	var body: Array = WorldLanes.body()
	var list: Array = WorldStructures.along(S, xa, b.x, body[0] + 64.0)
	list = list.filter(func(i): return not _passed(f, i) and i != f.meetB)
	if list.is_empty():
		return
	# a thrown body's line runs under the ground in its own trench: a building is met from the ground around it
	var y0: float = maxf(ya, WorldContact.aroundY(S, xa, f.z))
	var y1: float = maxf(b.y, WorldContact.aroundY(S, b.x, f.z))
	var hr: Dictionary = _sweepReach(S, f, list, xa, y0, b.x, y1, b.dir * b.vN, 0.0, _sender(S, f))
	if not hr.hit or hr.face == "top" or hr.face == "bottom":
		return
	var bld = S.buildings[int(hr.b)]
	if WorldSettle.noTarget(bld.landmark):
		_stopSlide(b, xa, float(hr.x))
		if b.vN < WorldContact.K_WALLHALT and not b.feet:
			b.end = "stop"   # a slow skid against it just halts, as against a wall of ground (stepContact)
			return
		b.end = "wall"
		ev.append({"k": "wall", "x": b.x, "y": b.y, "speed": b.vN})
		return
	var dir: float = b.dir
	var nx: float = float(hr.get("nx", 0.0))
	var nz: float = float(hr.get("nz", 0.0))
	var nl: float = sqrt(nx * nx + nz * nz)
	if nl <= 0.0:
		nx = -dir
		nz = 0.0
	else:
		nx /= nl
		nz /= nl
	var vx: float = dir * b.vN
	var dn: float = vx * nx   # into the face is dn < 0, as a flight's (_checkMeet)
	var px: float = vx - dn * nx
	var pz: float = -dn * nz
	f.x = float(hr.x)   # the building's half reads his place and way (the splash, the fall's ripple)
	f.y = float(hr.y)
	f.vx = vx * b.launchT
	var d: Dictionary = SimMeet.meet(S, f, bld, f.y, maxf(0.0, -dn), sqrt(px * px + pz * pz), _sender(S, f), String(hr.face), f.x, f.z)
	var out: String = String(d.outcome)
	SimMeet.hold(f, int(hr.b), hr, out)
	f.flightHits += 1
	if f.aimB == bld.idx:
		f.aimB = -1
	if out == "through":
		f.splashed.append(MARK_PASS - bld.idx)
		b.vN *= float(d.throughMul)
		b.vx = dir * b.vN * b.launchT
		if not bld.alive:
			b.y = maxf(b.y, WorldTerrain.groundY(S, b.x, b.z))   # it fell: onto the rubble, not into it (a step up there would read as a wall of ground)
		if b.vN <= WorldContact.K_STOP and not b.done:
			b.done = true
			b.end = "stop"
		return
	_stopSlide(b, xa, float(hr.x))
	b.end = "stop"
	b.vN = 0.0
	if out == "embed":
		holdBody(S, f, float(d.hold))


## The earliest building this tick's move meets (WorldStructures.sweep's answer): one on the mover's own line, or a front-row one (reachHit).
static func _sweepReach(S: SimState, f, list: Array, x0: float, y0: float, x1: float, y1: float, vx: float, vy: float, by) -> Dictionary:
	var body: Array = WorldLanes.body()
	var hr: Dictionary = WorldStructures.sweep(S, list, x0, y0, f.z, x1, y1, f.z, body[0], body[1], body[2], true)
	return reachHit(S, f, list, hr, x0, y0, x1, y1, false, vx, vy, by)


## The speed into a face that breaks a fresh house, by the meeting's own numbers (power.json speedUnit and its house's mass): 900.
static func houseBreakSpeed() -> float:
	return SimPower.speedUnit * sqrt(float(_absorb().house))


## hr (the sweep on the mover's line), or an earlier meeting with a building of the front row that he passes in front of on screen: it stands behind the line, its near face within brunt.json reachBH body heights (0: hr as it is),
## and it is swept at its own depth, a side wall only. The mover stays on the line. A barred one (c09) is simply passed: it was never in his way. Only with depth off, where everything sent flies the line itself.
## The mover goes at (vx, vy), sent by `by`. A fighter meets it at any speed (bounce or stick, as on the line). A pack body only on a player's hard send: houseBreakSpeed or more into the face, and only a building it would go through,
## so a plain fall, a landing or a light pop never wears one (the EP's rule, 2026-12-25). through (a juggled send) asks the same of anyone: a juggle isn't stopped by a wall behind it.
## So does a body that has already come off a front house this send (MARK_CAUGHT): the next one doesn't catch it, so it can't rattle between two.
static func reachHit(S: SimState, f, list: Array, hr: Dictionary, x0: float, y0: float, x1: float, y1: float, through: bool = false, vx: float = 0.0, vy: float = 0.0, by = null) -> Dictionary:
	var reach: float = float(cfg().reachBH) * WorldTrench.BH
	if reach <= 0.0 or S.depthOn or absf(f.z) > 1.0:
		return hr
	var pack: bool = SimMeet.isPack(f)
	if pack and (by == null or SimMeet.isPack(by)):   # only a player's send wears a house a pack body passes
		return hr
	var body: Array = WorldLanes.body()
	var best: float = float(hr.t) if hr.hit else 2.0
	for bi in list:
		var bld = S.buildings[bi]
		var back: float = f.z - bld.z - SimBox.halfZ(bld)   # how far behind the mover's line its near face stands
		if back <= float(body[2]) or back > reach or WorldSettle.noTarget(bld.landmark):
			continue
		var h: Dictionary = WorldStructures.sweep(S, [bi], x0, y0, bld.z, x1, y1, bld.z, body[0], body[1], body[2], true)
		if not h.hit or String(h.face) in ["top", "bottom"] or float(h.t) >= best:   # a side wall only: nothing lands on a roof he only passes in front of
			continue
		# a skyward launch (rising, steeper than 45 degrees) passes in front too, unless it would go through: a house behind his line never cuts it short
		if through or pack or f.splashed.has(MARK_CAUGHT) or vy > absf(vx):   # asked as the meeting will ask it: the speed into the face it would meet, and the speed along it (a turned face takes less than the whole sideways speed)
			var nx: float = float(h.get("nx", 0.0))
			var nz: float = float(h.get("nz", 0.0))
			var nl: float = sqrt(nx * nx + nz * nz)
			if nl <= 0.0:
				nx = -1.0 if vx > 0.0 else 1.0
				nz = 0.0
			else:
				nx /= nl
				nz /= nl
			var dn: float = vx * nx   # (the normal points out of the face, so into it is dn < 0; depth is off here: no speed in z)
			var px: float = vx - dn * nx
			var pz: float = -dn * nz
			if pack and -dn < houseBreakSpeed():   # not a hard send
				continue
			if String(SimMeet.decide(S, f, bld, float(h.y), maxf(0.0, -dn), sqrt(px * px + vy * vy + pz * pz), by).outcome) != "through":
				continue
		best = float(h.t)
		hr = h
	return hr


## End a tick's slide at x, short of where the step took him.
static func _stopSlide(b: WorldContact.Body, xa: float, x: float) -> void:
	b.slideD = maxf(0.0, b.slideD - absf(SimWrap.sdx(x, b.x)))
	b.x = x
	b.dxStep = SimWrap.sdx(xa, x)
	b.done = true


## L3: any building the body meets this tick (the swept body, from the position before the move to the position after, at the depth the
## tick was moved at), whether or not the launch was aimed at it. A body that starts inside a box (just out of the building it crossed)
## does not hit it again.
static func _checkHitSwept(S: SimState, f, ox: float, oy: float) -> bool:
	if f.flightHits > 0 and f.aimB < 0:
		return false   # the launch's chain is over (a rebound, the cap, nothing ahead): the rest of the flight is the ground's
	var body: Array = WorldLanes.body()
	var list: Array = WorldStructures.along(S, ox, f.x, body[0] + 64.0)
	list = list.filter(func(i): return not passes(S, S.buildings[i]))   # RL-243, walls not solid: no hit, bounce, flash, sound or mark; his flight is as if it were not there
	if list.is_empty():
		return false
	var hr: Dictionary = WorldStructures.sweep(S, list, ox, oy, f.z, f.x, f.y, f.z, body[0], body[1], body[2], true)
	if not hr.hit:
		return false
	var b = S.buildings[hr.b]
	var dir: float = -1.0 if f.vx < 0.0 else 1.0
	if f.aimB != hr.b:
		f.aimB = hr.b   # an unaimed flight met it: the hit and its chain read the aim fields
	if f.splashed.has(MARK_ROOF) and isHouse(b):
		roofHit(S, f, b, hr.y, hr.x, dir)
		return true
	if S.ricOn and SimRicochet.offFace(S, f, b, hr.y, hr.x, dir):
		return true   # Simulation's ricochet: he glanced off the face, and struck nothing
	hit(S, f, b, hr.y, hr.x, dir)
	return true


## A roof send's contact in a flat match: the plan's own test (roofEntry) on this tick's move.
static func _checkRoof(S: SimState, f, b, ox: float, oy: float, dir: float) -> bool:
	var s1: float = SimWrap.sdx(ox, f.x) * dir
	var near: float = SimWrap.sdx(ox, nearEdge(b, dir, b.z)) * dir
	var far: float = SimWrap.sdx(ox, farEdgeAt(b, dir, b.z)) * dir
	var base: float = WorldStructures.baseY(S, b)
	var top: float = base + WorldStructures.curH(b)
	var e: Dictionary = roofEntry(0.0, oy, s1, f.y, near, far, top, top - (top - base) * float(roofCfg().wallTop), base)
	if e.has("miss"):
		f.aimB = -1
		return false
	if not e.has("fr"):
		return false
	roofHit(S, f, b, float(e.y), SimWrap.wrap(ox + dir * float(e.s)), dir)
	return true


## A felled body goes down through a house to the street (Game Design, rulings 2026-12-11): the house breaks by the house rules (its memory, splash and event as any brunt's), he goes through at any tier as half a link,
## with no chain, lodge, wall or ricochet, and keeps falling: his speed along the street is trimmed so that he meets it inside or just past the footprint, close enough to square with the ground there to dig a crater
## (the contact rule slams within about 20 degrees of the ground's own normal; a steep hillside can still skid him).
static func roofHit(S: SimState, f, b, y: float, x: float, dir: float) -> void:
	if WorldSettle.noTarget(b.landmark):
		return
	var by = _sender(S, f)
	var trav: float = f.launchT
	var spN: float = SimDetMath.hypot(f.vx / trav, f.vy)
	var tierB: float = tierAt(S, b, tierOf(by, f))
	var oc: Dictionary = outcomeOf(S, b, y, spN, tierB, 0, false).duplicate()
	var keep: float = float(cfg().houseKeep)
	# Below holeTier the first roof send holes the house: it stands, hurt to holeKeep of its hit points and marked; the next one, or any hit that finishes it, brings it down (section 1c). From holeTier one body does.
	var holes: bool = sendTier(S, by) < int(roofCfg().holeTier) and not holed(b)
	var dmg: float = maxf(0.0, b.hp - float(roofCfg().holeKeep) * b.maxhp) if holes else maxf(float(oc.dmg), b.hp)
	var word: String = "punch" if holes else "collapse"
	oc.merge({"floors": false, "dmg": dmg, "outcome": word, "pass": true, "keep": keep}, true)   # a house takes him through at every tier
	if int(cfg().repeatMarks) > 0:
		b.marks += 1
	f.flightHits += 1
	var evt: float = f.chainEvt
	var far: float = farEdgeAt(b, dir, b.z)
	if holes:
		b.fmask |= ROOF_HOLE
		f.splashed.append(MARK_HOLED - b.idx)
	WorldStructures.damageBuilding(S, b, oc.dmg, by, "burst", x, evt)
	f.splashed.append(MARK_HOUSE)
	f.x = x
	f.y = y
	if not S.depthOn:
		f.z = b.z   # the house's own depth, on either side of the line; held there to the street (stepZ)
	SimFx.buildingHitB2(S, f, b, y, f.flightHits, by, oc, word, spN)
	if not holes:
		_splash(S, f, b, oc.dmg, by, evt, x, far, dir, false)
	SimDamage.hurt(S, f, spN * FIGHTER_DMG, by)
	SimFx.debris(S, x, y + 20.0, 6, "#77808f", 500.0)
	var stop: float = float(roofCfg().stopSeconds)
	if stop > 0.0:
		SimClock.hold(S, stop, f, by)
	f.vx *= keep
	f.vy = minf(f.vy * keep, 0.0)
	var h: float = maxf(y - WorldTerrain.groundY(S, x), 0.0)
	var down: float = -f.vy
	var t: float = maxf((-down + sqrt(down * down + 2000.0 * h)) / 1000.0, SimConst.DT)
	var vl: float = down + 1000.0 * t   # his falling speed at the street
	var ahead: float = (maxf(0.0, SimWrap.sdx(x, far) * dir) + float(roofCfg().pastBh) * BH) / t   # the most of his speed each way that keeps him in the footprint (and pastBh beyond)
	var back: float = maxf(0.0, SimWrap.sdx(nearEdge(b, dir, b.z), x) * dir) / t
	var slope: float = WorldContact._gslope(S, SimWrap.wrap(x + clampf(f.vx * dir, -back, ahead) * dir * t), f.z)
	var k: float = ROOF_SQUARE   # the tangent over the normal he lands within, inside the slam's own
	var lo: float = (slope - k) * vl / (1.0 + k * slope) * trav
	var hi: float = (slope + k) * vl / maxf(1.0 - k * slope, 0.1) * trav
	f.vx = clampf(clampf(f.vx, lo, hi) * dir, -back, ahead) * dir
	endFlight(S, f)


## The tier a launch meets buildings at: the launcher's tier x the launch's power, rounded, at least 1 (Encounter's
## launch anywhere, launch-anywhere.md section 4; buildings.md section 6.1). A launch with no power is the tier itself.
static func tierOf(by, f) -> float:
	if f == null or float(f.launchPower) == 1.0:
		return float(by.tier)
	return maxf(1.0, roundf(float(by.tier) * float(f.launchPower)))


## The tier a send meets building b at: tier (the launch's), one higher for each mark on b (a building an earlier send struck), at most repeatMarks (Orb's repeats escalate,
## buildings.md section 6.1). repeatMarks 0 is today's behaviour.
static func tierAt(S: SimState, b, tier: float) -> float:
	var m: int = int(cfg().repeatMarks)
	if m <= 0 or b.marks <= 0:
		return tier
	return tier + float(mini(b.marks, m))


## Who sent the body: the fighter whose launch it is, else the roster's opponent of it (the one place the brunt names SimRoster.opp).
static func _sender(S: SimState, f):
	return f.launchBy if f.launchBy != null else SimRoster.opp(S, f)


## Does a sent body pass b as if it were air? Only a barred landmark, and only where walls are not solid (the meeting off; RL-243). With the meeting on an unaimed body hits it like any other building
## (Legal RL-519). The planner, the computer and staged moves never pick it either way, and blasts, splash, falls and the ground's paths spare it either way (WorldSettle.noTarget).
static func passes(S: SimState, b) -> bool:
	return not S.meetOn and WorldSettle.noTarget(b.landmark)


## Resolve one hit on building b at height y on the near edge, and what happens to the fighter.
static func hit(S: SimState, f, b, y: float, edge: float, dir: float) -> void:
	if passes(S, b):   # a belt for the paths above
		return
	var by = _sender(S, f)
	var trav: float = f.launchT
	var spN: float = SimDetMath.hypot(f.vx / trav, f.vy)
	var tierB: float = tierAt(S, b, tierOf(by, f))   # one higher for each mark on this building (repeats escalate)
	var oc: Dictionary = outcomeOf(S, b, y, spN, tierB, _count(f, MARK_TOWER), f.launchSpecial)
	if int(cfg().repeatMarks) > 0:
		b.marks += 1   # a send has struck it: the next meets it one tier higher
	f.flightHits += 1
	var link: int = f.flightHits
	var slot: float = float(S.fighters.find(f))
	var hitText: String = oc.outcome
	var evt: float = f.chainEvt
	var cx: float = f.x
	# --- apply to the building ---
	var pancaked: bool = false
	var ap: Dictionary = _applyHit(S, f, b, y, oc, by, evt, cx)
	pancaked = ap.pancake
	if ap.text != "":
		hitText = ap.text
	# Under the energy model a body held by a tower (less energy than its mass) stays held when his hit brings it down (a collapse is the building's own energy, not his; Game Design, buildings.md, M-03): he holds at the face
	# for the hold and drops with the rubble at no added speed, and is never carried through at keepHi. With heldMul above 1 (the held hit that can break the covered floors); with 1 nothing changes here
	var passes: bool = oc.pass or ((hitText == "collapse" or hitText == "pancake") and not (S.powerOn and bool(oc.get("held", false)) and float(cfg().heldMul) > 1.0))
	var broke: bool = passes
	var inside: bool = WorldInterior.eligible(S, f, b)   # the chain inside a tower (world/interior.gd), behind brunt.json interiorChain: he goes on inside, the face is passed either way
	if inside:
		passes = true
	var far: float = farEdgeAt(b, dir, f.z)
	# --- what comes next: decided before the splash, so the splash can never take the next link of a chain away ---
	var cm: Dictionary = cfg()
	var keep: float = (oc.keep if oc.pass else float(cm.keepHi)) if passes else 0.0
	if passes:
		f.splashed.append(MARK_HOUSE if isHouse(b) else MARK_TOWER)   # this flight went through it
	var nx: Dictionary = {"b": -1}
	var spLeft: float = SimDetMath.hypot(f.vx * keep / trav, f.vy * keep)
	if passes and not inside and chainUsed(f) < chainCap(tierOf(by, f), f.launchSpecial, S) - 0.0001 and spLeft >= CHAIN_MIN_SP:
		nx = next(S, b, y, f.vx * keep, f.vy * keep, trav)
	# the lodge: the last building of a chain takes what is left; he ends inside it
	var lodge: bool = passes and nx.b < 0 and not inside
	var oce: Dictionary = oc
	if lodge:
		oce = oc.duplicate()
		oce.keep = 0.0   # (a building_hit that passes with keep 0 is a lodge: the body ends inside the building)
	if not passes:
		hitText = "wall"   # a building that holds him: a wall (the floor_hit says crack or dent)
	SimFx.buildingHitB2(S, f, b, y, link, by, oce, hitText, spN)
	# --- splash on the neighbours, once per launch ---
	_splash(S, f, b, oc.dmg, by, evt, cx, far, dir, passes and nx.b >= 0)
	# --- the fighter ---
	# The wall kick (Encounter's DirWallKick; rulings-2026-10-22 2b): an armed kick takes a face that holds. Its slam
	# is damageMul of a slam; no hold, rebound or stagger; his journey ends here.
	var kicked: bool = not passes and not inside and SimDir.wallKickAt(S, f, b, edge, dir, spN)
	var km: float = SimDir.wallKickMul() if kicked else 1.0
	SimDamage.hurt(S, f, spN * FIGHTER_DMG * km, by)
	SimFx.debris(S, f.x, y + 20.0, 6, "#77808f", 500.0)
	if not inside:
		var stop: float = STOP_FIRST if link == 1 else STOP_LINK
		if not passes:
			stop *= float(cm.wallStop)   # a face that holds him: the wall's share of the hit-stop (wallStop)
		if stop > 0.0:
			SimClock.hold(S, minf(stop, STOP_TOTAL), f, by)
	else:
		WorldInterior.begin(S, f, b, y, edge, dir, by, tierB, keep, broke)   # the face's stop is the data's ticks; the rest is the chain's (interior.gd step)
		return
	if lodge:
		# what is left of the launch is one more hit on the building (the core wears most), and he is held in the breach
		var tfac: float = tierFactorOf(S, by, tierB, f.launchSpecial)
		var rest: float = spLeft * tfac * float(cm.bruntMul) * float(cm.lodgeDump)
		if b.alive and rest > 0.0:
			WorldStructures.damageBuilding(S, b, minf(rest, WorldStructures.coreCap() * b.maxhp), by, "burst", cx, evt, true)
		SimDamage.hurt(S, f, spLeft * FIGHTER_DMG, by)
		var holdS: float = lodgeSecondsOf(S, by, tierB, f.launchSpecial)
		_hold(S, f, holdS)
		var bodyW: float = WorldLanes.body()[0]
		f.x = SimWrap.wrap(far - dir * (bodyW * 2.0))
		f.y = y
		f.vx = 0.0
		f.vy = 0.0
		SimFx.lodge(S, f, b, f.x, f.y, holdS, link, by)
		endFlight(S, f)
		return
	if not passes:
		if not kicked:
			_hold(S, f, lodgeSecondsOf(S, by, tierB, f.launchSpecial))   # held at the wall for the lodge's seconds, then he comes off it
		# the wall slam (buildings.md section 2): he takes the building's hit again over (wallSlamMul, Game Design's twice); the stagger is set below
		var slam: float = float(cm.wallSlamMul) - 1.0
		if slam > 0.0:
			SimDamage.hurt(S, f, spN * FIGHTER_DMG * slam * km, by)
	if passes:
		f.vx *= keep
		f.vy *= keep
		# out of the far face exactly where chainPlan's lookahead starts the next flight (plan and outcome stay one)
		f.x = far
		f.y = y
		f.aimX0 = f.x
		f.aimZ0 = faceZ(b)
		f.aimB = -1
		if nx.b >= 0:
			var nb = S.buildings[nx.b]
			f.aimB = nx.b
			f.aimZ1 = faceZ(nb)
			f.aimD = maxf(float(nx.r.get("aimD", absf(SimWrap.sdx(f.x, nx.r.x)))), 1.0)
			SimFx.chainLink(S, f, by, b, nb, y, nx.r, link + 1)
		else:
			endFlight(S, f)
	elif kicked:
		# the kick-off is the director's (his rush or his push, set in atWall): the journey ends at the face
		if S.contactOn:
			WorldContact.brakeEnd(S, f, "kick")
		else:
			f.state = "free"
			f.stateT = 0.0
			f.launchBy = null
			f.launchT = 1.0
			f.launchSpecial = false
			endFlight(S, f)
	else:
		# a rebound: a quarter of the speed backward, outside the near face; the chain ends
		var rb: float = float(cm.wallRebound)
		f.vx = -dir * absf(f.vx) * rb if rb > 0.0 else 0.0   # wallRebound 0: none (and never a -0 in the hash)
		f.vy *= 0.85
		f.x = SimWrap.wrap(edge - dir * 18.0)
		# the stagger (wallStaggerTicks): stunTicks counts down on every live tick, flight included, and not in the hit-stop, so it is set to the flight
		# to the ground and then the data's ticks: he is staggered that long after he lands. A max, never assigned or lowered; the core sends no event.
		f.stunTicks = maxi(f.stunTicks, int(cm.wallStaggerTicks) + _flightTicks(S, f))
		endFlight(S, f)


## The building's half of a hit, as the brunt has it: the floors (punch, crack, dent, the core's wear, the occupants, the pancake) or the whole building's damage. Returns {"text": "collapse" or "pancake" when the hit brought
## it down, else "", "pancake": whether floors fell}. hit, through and take all call it.
static func _applyHit(S: SimState, f, b, y: float, oc: Dictionary, by, evt: float, cx: float) -> Dictionary:
	var text: String = ""
	var pancaked: bool = false
	if oc.floors:
		var res: Dictionary = applyFloors(S, b, oc, by, evt, cx, f, y)
		pancaked = res.pancake
		if res.collapse:
			text = "collapse"
		elif pancaked:
			text = "pancake"
	else:
		WorldStructures.damageBuilding(S, b, oc.dmg, by, "burst", cx, evt)
		if not b.alive:
			text = "collapse"
	return {"text": text, "pancake": pancaked}


## A sent body meets building b at height y and the building takes `lost` (docs/architecture/projectile-meet.md; SimMeet.meet calls it, the decision already made). lost is in the energy unit of strength(). outcome:
##   "through"      the building takes its strength: a house collapses, a tower is punched through at the floors covered, and its floors fall by the pancake rule or the core wearing out;
##   "embed"        the held hit: a crack or a dent by lost against the whole mass (heldMul as the held hit has it), the covered floors' occupants spared past heldDeathShare;
##   "bounce", "glance", "stop"   a dent by lost against the whole mass (nothing is cleared). A stop is a bounce that doesn't come back, so it dents too
##                  (meet_check holds it).
## It runs the floors, the core, the occupants, the marks (one for an impact that takes energy, at most repeatMarks, as a hit marks), the once-a-launch splash on the neighbours and the debris, as the brunt's own hit does. It moves no
## body, hurts none and sends no building_hit or lodge (SimMeet sends its own; the brunt's legacy building_hit is the meet-off path's). A building gone through is added to the flight's list (f.splashed), as hit does.
static func take(S: SimState, f, b, y: float, outcome: String, lost: float) -> void:
	if lost <= 0.0 or not b.alive or passes(S, b):
		return
	var by = _sender(S, f)
	var m: float = massOf(b) * _mem(S, b)
	var oc: Dictionary
	if outcome == "through":
		if isHouse(b):
			oc = {"floors": false, "dmg": b.hp, "ratio": 999.0, "outcome": "collapse", "pass": true, "keep": 0.0}
		else:
			var probe: Dictionary = outcomeDmg(S, b, y, 1.0)
			if not probe.floors:
				oc = outcomeDmg(S, b, y, 2.0 * b.maxhp)
			elif probe.hit.is_empty():
				oc = probe
			else:
				oc = outcomeDmg(S, b, y, 2.0 * probe.sumS)
			oc.keep = 0.0
	else:
		var held: bool = outcome == "embed"
		if isHouse(b):
			oc = {"floors": false, "dmg": lost / m * b.maxhp * 0.5, "ratio": lost / m, "outcome": "crack", "pass": false, "keep": 0.0}
		else:
			var pr: Dictionary = outcomeDmg(S, b, y, 1.0)
			if not pr.floors:
				oc = outcomeDmg(S, b, y, lost / m * b.maxhp)
			elif pr.hit.is_empty():
				return
			else:
				var hm: float = float(cfg().heldMul)
				oc = outcomeDmg(S, b, y, lost / m * hm * pr.sumS0 if (held and hm > 1.0) else lost / m * pr.sumS)
			oc.pass = false
			oc.keep = 0.0
			if held:
				oc.held = true
	if int(cfg().repeatMarks) > 0:
		b.marks += 1
	var evt: float = f.chainEvt
	var cx: float = f.x
	var dir: float = -1.0 if f.vx < 0.0 else 1.0
	var ap: Dictionary = _applyHit(S, f, b, y, oc, by, evt, cx)
	if outcome == "through" or ap.text != "":
		f.splashed.append(MARK_HOUSE if isHouse(b) else MARK_TOWER)
	_splash(S, f, b, oc.dmg, by, evt, cx, farEdgeAt(b, dir, f.z), dir, false)
	SimFx.debris(S, f.x, y + 20.0, 6, "#77808f", 500.0)
	# The fall rule: a building that has taken its whole mass (Building.taken, which SimMeet.meet adds `lost` to after this call) is spent and comes down, whether or not its floors went.
	if S.meetOn and b.alive and b.taken + lost >= massOf(b) - 1.0e-9:
		WorldStructures.collapse(S, b, by, "burst", cx, evt)


## The body-only hold at a face (an embed): he is stunned for `seconds` and his depth stays where it is, whatever brunt.json lodgeHold says (that key is the meet-off path's: a lodge that freezes the whole fight).
static func holdBody(S: SimState, f, seconds: float) -> void:
	f.stunTicks = maxi(f.stunTicks, int(ceil(seconds * 60.0)))
	f.wallZ = int(ceil(seconds * 60.0))


## A body that stays on its curve through a building (Encounter's meteor: DirArc steps him itself and calls this; docs/world/building-pass-through.md): `hit`'s building half and none of its fighter half. The
## ladder's outcome for the building (floors, collapse and pancake as `hit` has them), its damage capped at `capShare` of the building's hit points (DirArc's towerShare), the mark, the once-a-launch splash on
## the neighbours and the event Audio, VFX and the camera read, with the text "through" (or the ladder's "collapse" or "pancake"). Nothing of him changes: no velocity or position write, no chain, no lodge, no interior,
## no hit stop, no wear. `edge` and `dir` are `hit`'s: the near edge he meets and his way along x.
static func through(S: SimState, f, b, y: float, edge: float, dir: float, capShare: float) -> void:
	if WorldSettle.noTarget(b.landmark):   # RL-243: the meteor passes a barred landmark as it passes air
		return
	var by = _sender(S, f)
	var trav: float = f.launchT if f.launchT > 0.0 else 1.0
	var spN: float = SimDetMath.hypot(f.vx / trav, f.vy)
	var tierB: float = tierAt(S, b, tierOf(by, f))
	var oc: Dictionary = outcomeOf(S, b, y, spN, tierB, _count(f, MARK_TOWER), f.launchSpecial).duplicate()
	oc.dmg = minf(float(oc.dmg), capShare * float(b.maxhp))
	oc.keep = 1.0   # he goes on at the speed he had (the event's keep)
	if int(cfg().repeatMarks) > 0:
		b.marks += 1
	f.flightHits += 1
	var evt: float = f.chainEvt
	var cx: float = f.x
	var hitText: String = "through"
	if oc.floors:
		var res: Dictionary = applyFloors(S, b, oc, by, evt, cx, f, y)
		if res.collapse:
			hitText = "collapse"
		elif res.pancake:
			hitText = "pancake"
	else:
		WorldStructures.damageBuilding(S, b, oc.dmg, by, "burst", cx, evt)
		if not b.alive:
			hitText = "collapse"
	f.splashed.append(MARK_HOUSE if isHouse(b) else MARK_TOWER)
	SimFx.buildingHitB2(S, f, b, y, f.flightHits, by, oc, hitText, spN)
	_splash(S, f, b, oc.dmg, by, evt, cx, farEdgeAt(b, dir, f.z), dir, false)
	SimFx.debris(S, f.x, y + 20.0, 6, "#77808f", 500.0)



## The live ticks a body at (f.x, f.y) with f.vy takes to reach the ground under it (gravity 1000, as stepLaunched and flightTo), at most 240.
static func _flightTicks(S: SimState, f) -> int:
	var h: float = maxf(f.y - WorldTerrain.groundY(S, f.x), 0.0)
	var t: float = (f.vy + sqrt(f.vy * f.vy + 2.0 * 1000.0 * h)) / 1000.0
	return clampi(int(ceil(t / SimConst.DT)), 0, 240)


## The hold in a wall or a lodge: the whole sim stops for it (a hit-stop, today's behaviour) or only the body is held (lodgeHold "body": he is stunned for
## the seconds, the fight goes on around him). Orb's homework: which of the two.
static func _hold(S: SimState, f, seconds: float) -> void:
	if str(cfg().lodgeHold) == "body":
		f.stunTicks = maxi(f.stunTicks, int(ceil(seconds * 60.0)))
		if int(cfg().wallDepthHold) > 0:
			f.wallZ = int(ceil(seconds * 60.0))   # his depth stays where it is, at the face, for the hold (stepZ, DirPlane; wounds.gd counts it down with the stun)
	else:
		SimClock.hold(S, seconds, f)


## Splash: buildings beside b (within SPLASH_W of its width in x and SPLASH_Z in depth) take SPLASH_FRAC of the hit's damage,
## each at most once per launch (the launch keeps a small list), as area damage (they implode if levelled). While the flight
## goes on the buildings ahead of the hit are spared, so a chain is always its own plan (chainPlan reads pristine buildings).
static func _splash(S: SimState, f, b, dmg: float, by, evt: float, cx: float, far: float, dir: float, chainGoesOn: bool) -> void:
	if packScope(S, f, by) == 1:
		return   # a felled pack body below bowlTier breaks only what it enters (rulings 2026-12-11 section 1c)
	for bi in WorldStructures.near(S, b.x, widthX(b) * (0.5 + SPLASH_W) + 64.0):
		var nb = S.buildings[bi]
		if not nb.alive or nb == b or _splashN(f) >= SPLASH_CAP or WorldSettle.noTarget(nb.landmark):   # RL-242: a barred landmark takes no splash
			continue
		if f.splashed.has(bi) or nb.idx == f.aimB:
			continue
		if chainGoesOn and SimWrap.sdx(far, nb.x) * dir - SimBox.halfX(nb) >= 0.0:
			continue   # ahead of the hit while the flight goes on: the chain may need it standing
		if absf(SimWrap.sdx(b.x, nb.x)) - (widthX(b) + widthX(nb)) * 0.5 > SPLASH_W * widthX(b) or absf(nb.z - b.z) > SPLASH_Z:
			continue
		f.splashed.append(bi)
		WorldStructures.damageBuilding(S, nb, dmg * SPLASH_FRAC, by, "implode", cx, evt)


# ===================================================================== floors: applying a hit and the pancake

## Apply a floor outcome to building b: clear the punched floors, crack or dent, wear the core, kill the occupants of the
## floors lost (through the collateral module, so the budget and the token apply), then the pancake. Returns
## {"pancake": bool, "collapse": bool}.
static func applyFloors(S: SimState, b, oc: Dictionary, by, evt: float, cx: float, f, y: float) -> Dictionary:
	var s0: int = WorldStructures.stage(b)
	var fm0: int = b.fmask
	var r: Dictionary = _applyFloors(S, b, oc, by, evt, cx, f, y)
	WorldStructures.stageEmit(S, b, s0, by, cx, _bits(fm0 & ~b.fmask))
	return r


## The number of set bits.
static func _bits(m: int) -> int:
	var n: int = 0
	while m != 0:
		n += m & 1
		m >>= 1
	return n


static func _applyFloors(S: SimState, b, oc: Dictionary, by, evt: float, cx: float, f, y: float) -> Dictionary:
	var res := {"pancake": false, "collapse": false}
	var F: int = b.floors
	if b.fdmg.size() != F:
		b.fdmg = PackedFloat32Array()
		b.fdmg.resize(F)
		b.fdmg.fill(0.0)
	else:
		b.fdmg = b.fdmg.duplicate()   # Simulation (packed structures): a snapshot shares the array, so it is copied before the writes in place below
	var popF: float = floorPop(b)
	var slot: float = float(S.fighters.find(f))
	var lowest: int = oc.k
	if oc.outcome == "punch":
		var cleared: int = 0
		for j in oc.hit:
			b.fmask = b.fmask & ~(1 << j)
			b.fdmg[j] = 0.0
			cleared += 1
			lowest = mini(lowest, j)
		if cleared > 0:
			WorldCollateral.scatter(S, b.idx, popF * float(cleared), by, evt, cx, lowest, "flung")
		SimFx.floorHit(S, f, b, lowest, cleared, "punch", oc.ratio, y, by)
	elif oc.outcome == "crack":
		for j in oc.hit:
			b.fdmg[j] += oc.dmg
		var share: float = minf(1.0, oc.ratio * FLOOR_DEATH)
		if oc.get("held", false):
			share = minf(share, float(cfg().heldDeathShare))
		var d: float = popF * float(oc.hit.size()) * share
		if d > 0.0:
			WorldCollateral.scatter(S, b.idx, d, by, evt, cx, oc.hit[0], "flung")
		SimFx.floorHit(S, f, b, oc.hit[0], 0, "crack", oc.ratio, y, by)
	else:
		for j in oc.hit:
			b.fdmg[j] += oc.dmg
		SimFx.floorHit(S, f, b, oc.hit[0] if oc.hit.size() > 0 else oc.k, 0, "dent", oc.ratio, y, by)
	# local damage wears the core; the building goes when it is spent
	b.hp -= minf(CORE_SHARE * oc.dmg, WorldStructures.coreCap() * b.maxhp)   # the cap: one floors hit takes at most this share of the core
	if b.hp <= 0.0:
		res.collapse = true
		WorldStructures.collapse(S, b, by, "burst", cx, evt)
		return res
	if oc.outcome == "punch":
		var pk: Dictionary = pancake(S, b, by, evt, cx, f)
		res.pancake = pk.pancake
		res.collapse = pk.collapse
	return res


## A cleared span longer than TUNNEL_MAX drops the floors above it: the stack of m floors breaks each floor below while
## PANCAKE_K * m >= its strength, joining it. The floors it breaks, and the stack itself, are gone (their occupants die
## through the collateral module); if it reaches the ground the whole building goes. Returns {"pancake", "collapse"}.
static func pancake(S: SimState, b, by, evt: float, cx: float, f) -> Dictionary:
	var res := {"pancake": false, "collapse": false}
	var F: int = b.floors
	# the longest cleared run that contains a just-cleared floor and has standing floors above it
	var top: int = topFloor(b)
	if top < 0:
		return res
	var run_hi: int = -1
	var run_lo: int = -1
	var k: int = 0
	while k < top:
		if not isStanding(b, k):
			var lo: int = k
			while k < top and not isStanding(b, k):
				k += 1
			if k - lo > TUNNEL_MAX and k <= top:
				run_lo = lo
				run_hi = k - 1
				break
		else:
			k += 1
	if run_hi < 0:
		return res
	# the stack: every standing floor above the run
	var m: int = 0
	for j in range(run_hi + 1, F):
		if isStanding(b, j):
			m += 1
	var popF: float = floorPop(b)
	var from_floor: int = run_lo
	var lost: int = m
	# clear the stack
	for j in range(run_hi + 1, F):
		b.fmask = b.fmask & ~(1 << j)
	var j2: int = run_lo - 1
	var stack: float = float(m)
	while j2 >= 0:
		if isStanding(b, j2):
			if PANCAKE_K * stack >= floorStr(b, j2):
				b.fmask = b.fmask & ~(1 << j2)
				stack += 1.0
				lost += 1
				from_floor = j2
			else:
				break
		j2 -= 1
	res.pancake = true
	WorldCollateral.scatter(S, b.idx, popF * float(lost), by, evt, cx, from_floor, "flung")
	SimFx.floorsFall(S, b, from_floor, F - 1, lost + (run_hi - run_lo + 1))
	if standingCount(b) == 0:
		res.collapse = true
		b.hp = 0.0
		WorldStructures.collapse(S, b, by, "burst", cx, evt)
	return res
