class_name SimWalk
extends RefCounted
## The walk's climb limit (Game Design, docs/design/rulings-2026-12-22.md section 14; docs/architecture/walk-climb.md): a fighter on their feet never climbs
## more than maxClimb units a tick, or their own stride if that is longer (freeSlope 1), so a steep hillside is walked slowly instead of at full sideways speed. Walking and running only: a lunge (a rush), a
## brawl's own drift (locked), a dash, a send, a skid and a take-off keep their speeds, and the stick up flies off at once. Players, rivals and the pack
## alike. A pack body holds its dash flag to go its own pace, so for the pack that flag isn't a dash; only its step in to a blow (a wind-up) is let
## through, for an attack has to arrive.
## The switch is data/fight/walk.json "enabled" (off), which SimCore.newMatch copies into S.walkOn unless the match's setup has its own "walk". Off,
## nothing here is called. Nothing is kept: the tick's sideways step is cut from where the fighter stands.

const FILE: String = "res://data/fight/walk.json"
const HALVINGS: int = 8   # a cut step is found to 1 part in 256 of the stride
const SLACK: float = 0.005   # units: the ground's heights are 32-bit, so a climb of exactly the stride reads a hair over it (a slope of exactly freeSlope)

static var _d = null
static var _hash: String = ""
static var _errors: Array = []
static var on_: bool = false
static var maxClimb: float = 7.5
static var freeSlope: float = 1.0
static var onFootWithin: float = 37.5
static var liftAbove: float = 0.35
static var _force: int = -1   # the trial setup's: 1 on, 0 off, -1 the data's


static func _ensure() -> void:
	if _d != null:
		return
	_errors = []
	var h := SimHash.Hasher.new()
	var j = FighterData._load(FILE, "fight/walk.json") if FileAccess.file_exists(FILE) else null
	if not (j is Dictionary):
		_errors.append("fight/walk.json: missing, or not an object")
		_d = {}
		on_ = false
		_hash = h.hex()
		return
	_d = j
	h.text("fight/walk.json")
	FighterData._canon(h, j)
	_hash = h.hex()
	on_ = j.get("enabled") == true
	maxClimb = float(j.maxClimb)
	freeSlope = float(j.freeSlope)
	onFootWithin = float(j.onFootWithin)
	liftAbove = float(j.liftAbove)


static func enabled() -> bool:
	_ensure()
	return _force == 1 if _force >= 0 else on_


static func setForce(v: int) -> void:
	_force = v


static func dataHash() -> String:
	_ensure()
	return _hash


static func errors() -> Array:
	_ensure()
	return _errors


## Tests only: read the file again on the next call.
static func reload() -> void:
	_d = null


## The sideways speed this tick's step takes, of the f.vx they have: all of it, or the share of it that climbs no more than the limit. Read before the
## step moves them. The limit is maxClimb a tick, or freeSlope times the step's own sideways length if that is more: ground no steeper than freeSlope (rise
## over run; 1 in the data, 45 degrees) is never slowed, however fast the walker.
static func sideways(S: SimState, f, i, dt: float) -> float:
	_ensure()
	var dx: float = f.vx * dt
	if dx == 0.0 or i.my > liftAbove:
		return f.vx   # not moving sideways, or flying off
	var pack: bool = f.hd != null and f.hd.kind != 0
	if (i.dash and not pack) or (pack and f.hd.phase == 3):
		return f.vx   # a dash, or the pack's step in to a blow
	var under: float = _floor(S, f, f.x)
	if f.y - under > onFootWithin:
		return f.vx   # in the air
	var feet: float = maxf(f.y, under)
	var most: float = maxf(maxClimb, freeSlope * absf(dx) + (SLACK if freeSlope > 0.0 else 0.0))
	if _floor(S, f, SimWrap.wrap(f.x + dx)) - feet <= most:
		return f.vx
	var lo: float = 0.0
	var hi: float = 1.0
	for n in range(HALVINGS):
		var mid: float = (lo + hi) * 0.5
		if _floor(S, f, SimWrap.wrap(f.x + dx * mid)) - feet <= most:
			lo = mid
		else:
			hi = mid
	return f.vx * lo


## The floor a walker stands on at x: the ground, or the water's floor where the floor of the water is on (SimFighter.floorFor, unhurried).
static func _floor(S: SimState, f, x: float) -> float:
	return SimFighter.floorFor(S, f, x, f.z, SimConst.CEILING)
