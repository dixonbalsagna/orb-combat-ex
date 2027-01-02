class_name SimDepth
## Fighters in depth: the core's numbers (data/combat/depth.json; docs/architecture/depth-core.md). `enabled` is the one
## switch: SimCore.newMatch copies it into S.depthOn unless the match's setup has its own "depth". The rest is read only
## with depth on, where a fighter's depth is integrated (SimFighter.stepDepth) and where he meets a building
## (SimFighter.contact). The band, the streets and the body's half extents are World's (WorldLanes,
## data/biomes/lanes.json), read once here.

const PATH: String = "res://data/combat/depth.json"
const SCHEMA: String = "combat.depth/1"
const BH: float = 75.0     # a fighter height, in units
const SKIN: float = 0.01   # units left between a body and a face it stopped at, so a later step along the face starts clear of it
## The causes of depth a director may add (SimFighter.addDepth). capExempt in the data names the ones the cap does not hold.
const CAUSES: Array = ["push", "carry", "home", "magnet", "shove", "sidestep", "giveGround"]

static var _loaded: bool = false
static var _hash: String = ""
static var _errors: Array = []
static var _on: bool = false
static var _dash: bool = false      # "dashThrough".enabled: a high form's dash goes through houses (SimFighter.dashThrough)
static var _fall: bool = false      # "fallWhenDown".enabled: a body down or sliding falls into a new hole
static var _fallDrop: float = 0.5   # ... when the floor goes more than this many body heights in a tick
static var dashFromTier: float = 4.0
static var dashMinShare: float = 0.6
static var dashDamageShare: float = 1.0
static var _walls: bool = false     # ADR 0015's switch: the contact for every body, depth on or off (data "walls")
static var cap: float = 0.0          # the most a drift in depth moves a fighter, units a second
static var margin: float = 0.0       # his centre keeps this far from a standing building's face, units
static var exempt: Dictionary = {}   # cause -> true: the causes the cap does not hold
static var rx: float = 0.0           # the half extents a fighter outside a flight is swept with: the body's, and at least the margin in x and z
static var ry: float = 0.0
static var rz: float = 0.0
static var zFront: float = 0.0       # the band: nobody's centre passes these
static var zBack: float = 0.0
static var lanes: Array = []         # the street lanes as [top, bottom] in units, front to back
static var outAfter: int = 0         # the way out of a building (SimFighter.wayOut, only with the walls on; data "wayOut"): the ticks inside before the walk-out
static var outSpeed: float = 0.0     # ... its pace, units a second
static var outTurns: int = 0         # ... the times he may turn back and keep control
static var outDead: float = 0.0      # ... a stick under this asks for no way
static var outDrop: float = 0.0      # ... the most the ground past a face may fall under a body near the ground, units
static var _over: bool = false       # the turn up a wall (SimFighter.wallTurn, only with the walls on; data "wayOver"): its switch
static var _rushOver: bool = false  # a rush over the houses (data "rushOver")
static var overKeep: float = 1.0     # ... the share of the speed kept through it
static var overLead: int = 0         # ... the head start: the turn begins this many ticks' travel before the face
static var overEase: float = 1.0     # ... the share a tick the velocity comes round to where the turn wants it
static var overLeast: float = 0.0    # ... the slowest climb, units a second
static var overStart: float = 0.0    # ... slower than this toward the wall, with no stick toward it, nothing turns, units a second
static var overTouch: float = 0.0    # ... how near the face the touch is told, units


static func _ensure() -> void:
	if _loaded:
		return
	_loaded = true
	_errors = []
	var j = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not (j is Dictionary):
		_err("data/combat/depth.json is missing or not valid JSON")
		j = {}
	var h := SimHash.Hasher.new()
	h.text("depth")
	_rushOver = j.get("rushOver", false) == true
	var hashed: Dictionary = j
	if not _rushOver:   # off, it is not there: matches saved before it still play
		hashed = j.duplicate()
		hashed.erase("rushOver")
		hashed.erase("_rushOver")
	FighterData._canon(h, hashed)
	_hash = h.hex()
	if j.get("schema", "") != SCHEMA:
		_err("schema: expected " + SCHEMA + ", got " + str(j.get("schema", "")))
	var on = j.get("enabled", false)
	if not (on is bool):
		_err("enabled: must be true or false, got " + str(on))
	_on = on is bool and on
	var wl = j.get("walls", false)
	if not (wl is bool):
		_err("walls: must be true or false, got " + str(wl))
	_walls = wl is bool and wl
	var dt = j.get("dashThrough", {})
	if not (dt is Dictionary):
		_err("dashThrough: must be a block")
		dt = {}
	_dash = dt.get("enabled", false) == true
	var fw: Dictionary = j.get("fallWhenDown", {})
	_fall = fw.get("enabled", false) == true
	_fallDrop = float(fw.get("minDrop", 0.5))
	dashFromTier = float(dt.get("fromTier", 4))
	dashMinShare = float(dt.get("minShare", 0.6))
	dashDamageShare = float(dt.get("damageShare", 1.0))
	cap = _num("maxBhPerSec", j.get("maxBhPerSec"), false) * BH
	margin = _num("faceMarginBh", j.get("faceMarginBh"), true) * BH
	var wo = j.get("wayOut", {})
	if not (wo is Dictionary):
		_err("wayOut: must be a block of numbers")
		wo = {}
	outAfter = int(_num("wayOut.afterTicks", wo.get("afterTicks"), true))
	outSpeed = _num("wayOut.bhPerSec", wo.get("bhPerSec"), false) * BH
	outTurns = int(_num("wayOut.turns", wo.get("turns"), true))
	outDead = _num("wayOut.stickDead", wo.get("stickDead"), true)
	outDrop = _num("wayOut.dropBh", wo.get("dropBh"), true) * BH
	var wv = j.get("wayOver", {})
	if not (wv is Dictionary):
		_err("wayOver: must be a block")
		wv = {}
	var ov = wv.get("enabled", false)
	if not (ov is bool):
		_err("wayOver.enabled: must be true or false, got " + str(ov))
	_over = ov is bool and ov
	overKeep = _num("wayOver.keep", wv.get("keep"), false)
	overLead = int(_num("wayOver.leadTicks", wv.get("leadTicks"), false))
	overEase = _num("wayOver.ease", wv.get("ease"), false)
	overLeast = _num("wayOver.leastBhPerSec", wv.get("leastBhPerSec"), false) * BH
	overStart = _num("wayOver.startBhPerSec", wv.get("startBhPerSec"), true) * BH
	overTouch = _num("wayOver.touchBh", wv.get("touchBh"), true) * BH
	exempt = {}
	var ce = j.get("capExempt", [])
	if not (ce is Array):
		_err("capExempt: must be a list of causes")
		ce = []
	for c in ce:
		if not CAUSES.has(c):
			_err("capExempt: unknown cause " + str(c) + " (the causes are " + ", ".join(CAUSES) + ")")
		else:
			exempt[c] = true
	var body: Array = WorldLanes.body()
	rx = maxf(float(body[0]), margin)
	ry = float(body[1])
	rz = maxf(float(body[2]), margin)
	var lim: Array = WorldLanes.limits()
	zFront = float(lim[0])
	zBack = float(lim[1])
	if zFront <= zBack:   # no lane table: the band the core held before it had one
		zFront = SimConst.Z_FRONT
		zBack = SimConst.Z_BACK
	lanes = WorldLanes.streets()


## The data's switch. A match's setup may set its own ("depth": true or false).
static func enabled() -> bool:
	_ensure()
	return _on


## ADR 0015's switch ("walls"): buildings collide for every body, depth on or off. A match's setup may set its own
## ("walls": true or false). Off when the data names none.
static func dashThrough() -> bool:
	_ensure()
	return _dash


static func fallWhenDown() -> bool:
	_ensure()
	return _fall


static func fallDrop() -> float:
	_ensure()
	return _fallDrop * BH


static func walls() -> bool:
	_ensure()
	return _walls


## The turn up a wall ("wayOver".enabled), a switch under the walls'. A match's setup may set its own ("wayOver").
static func rushOver() -> bool:
	_ensure()
	return _rushOver


static func wayOver() -> bool:
	_ensure()
	return _over


static func dataHash() -> String:
	_ensure()
	return _hash


static func errors() -> Array:
	_ensure()
	return _errors


## True when the cap does not hold this cause (capExempt in the data).
static func isExempt(cause: String) -> bool:
	_ensure()
	return exempt.has(cause)


## True when a body at depth za and at depth zb is, both times, inside one street lane with its half depth and the
## margin to spare. World builds nothing in a street lane, so a step between two such depths can meet no building and
## needs no sweep.
static func clearStreet(za: float, zb: float) -> bool:
	for l in lanes:
		var hi: float = float(l[0]) - rz - SKIN
		var lo: float = float(l[1]) + rz + SKIN
		if za >= lo and za <= hi and zb >= lo and zb <= hi:
			return true
	return false


static func _err(msg: String) -> void:
	_errors.append(msg)
	push_error("SimDepth: " + msg)


## A number of the data, in fighter heights: above 0, or 0 and above when zero is allowed.
static func _num(where: String, x, zero: bool) -> float:
	if not (x is float or x is int) or float(x) < 0.0 or (float(x) == 0.0 and not zero):
		_err(where + ": must be a number " + ("of 0 or more" if zero else "above 0") + ", got " + str(x))
		return 0.0
	return float(x)
