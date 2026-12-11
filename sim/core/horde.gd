class_name SimHorde
extends RefCounted
## The horde's first size, the core's side (Game Design's page docs/design/horde-first-size.md; the mechanics docs/ep/proposals/horde-trial-design.md
## sections 6.1 to 6.3; ported from Encounter's trial by Simulation, 2026-12-06):
## five fixed slots, the seats (0 and 1) then the places (2 to 4). A seat is a player's; a place is a weak fighter's, and refills when its body falls.
## Nothing in a horde match starts an exchange; the director's side (sim/director/horde.gd) runs the pack and the run. An away body (`f.out`) is
## parked straight up, not stepped, reads no input and takes no hit.
##
## The switch is data/fight/horde.json "enabled" (off), which SimCore.newMatch copies into S.hordeOn unless the setup has its own "horde". Off, nothing
## here runs: no horde state exists or is hashed, no event is sent, and the file is not in a replay's data hash. No draw from S.rng anywhere here.
## This file names no director class (sim/core/tools/load_split.gd).

const FILE: String = "res://data/fight/horde.json"
const HASHED_BODY: Array = ["kind", "phase", "t", "worth", "at", "w", "buf", "ready", "ln", "due", "dg", "dgOk", "was", "taken", "downs", "worn"]
const HASHED_RUN: Array = ["wave", "up", "rest", "t", "over", "sent", "felled", "size2", "lone"]
const KINDS: Array = ["", "fodder", "bruiser", "speedster"]   # a body's kind: 0 a seat, then the pack's three
const BH_UNITS: float = 75.0   # a body height in units (the director's own constant; the core keeps the height in units, as it may not name a director class)

static var _d = null
static var _hash: String = ""
static var _errors: Array = []
static var on_: bool = false
static var seats: int = 2
static var places: int = 3
static var wholeFight: bool = false
static var parkBh: float = 400.0
static var staggerTicks: int = 20


static func _ensure() -> void:
	if _d != null:
		return
	_errors = []
	var h := SimHash.Hasher.new()
	var j = FighterData._load(FILE, "fight/horde.json") if FileAccess.file_exists(FILE) else null
	if not (j is Dictionary):
		_errors.append("fight/horde.json: missing, or not an object")
		_d = {}
		_hash = h.hex()
		return
	_d = j
	h.text("fight/horde.json")
	FighterData._canon(h, j)
	_hash = h.hex()
	on_ = j.get("enabled") == true
	seats = int(j.seats)
	places = int(j.places)
	wholeFight = j.hold.wholeFight == true
	parkBh = float(j.respawn.parkBh)
	staggerTicks = int(j.respawn.staggerTicks)
	if seats != 2 or places != 3:
		_errors.append("fight/horde.json: the first size plays two seats and three places (five slots, SimRoster.MAX_BODIES)")


static func enabled() -> bool:
	_ensure()
	return on_


static func dataHash() -> String:
	_ensure()
	return _hash


static func errors() -> Array:
	_ensure()
	return _errors


static func data() -> Dictionary:
	_ensure()
	return _d


## Tests only: read the file again on the next call.
static func reload() -> void:
	_d = null


## A pack kind's block (1 fodder, 2 bruiser, 3 speedster).
static func packCfg(kind: int) -> Dictionary:
	_ensure()
	return _d.pack[KINDS[kind]]


## A horde match's five slots from the setup's one or two fighters: the seats, then the places (SimCore._mFighters).
static func slots(setup: Dictionary) -> Array:
	_ensure()
	var s: Array = setup.get("slots", FighterData.order().slice(0, 2)).slice(0, seats)
	for k in range(places):
		s.append(String(packCfg(1).fighter))   # the fodder's fighter: a place's first body
	return s


## Each body's part for a new match (SimCore._mSetupsC, after the floor's start, which would set a parked body down).
static func setup(S: SimState, _setup: Dictionary) -> void:
	_ensure()
	if S.hordeOn and S.fighters.size() != seats + places:
		if not FighterData.quiet:
			push_error("SimHorde.setup: a horde match needs %d slots, this one has %d; the horde is off" % [seats + places, S.fighters.size()])
		S.hordeOn = false
	S.horde = SimState.HordeRun.new() if S.hordeOn else null
	for k in range(S.fighters.size()):
		var f = S.fighters[k]
		f.hd = SimState.HordeBody.new() if S.hordeOn else null
		if f.hd == null:
			continue
		f.hd.kind = 0 if k < seats else 1
		if k >= seats or f.ai != null:   # every place, and a seat with nobody on it, starts away, parked
			f.out = true
			park(f)
		else:
			f.hd.phase = 2
			f.hd.was = 1
	if not S.hordeOn:
		return
	S.horde.mix = PackedInt32Array([0, 0, 0])
	S.horde.lane.resize(seats * places)   # every lane free from tick 0
	S.horde.lane.fill(0)
	S.horde.mark.resize(S.fighters.size())
	for k in range(S.fighters.size()):
		S.horde.mark[k] = seats if k < seats else 0   # a seat marks the first place; a place marks the first seat
	S.horde.rest = staggerTicks   # the first wave starts after a beat


## An away body, straight up by respawn.parkBh, still: clear of the fight, of beams and of thrown bodies.
static func park(f) -> void:
	f.y = parkBh * BH_UNITS
	f.vx = 0.0
	f.vy = 0.0
	f.z = 0.0
	f.rush = null
	if f.hd != null and f.hd.kind != 0:
		f.power = 0.0   # a place keeps no power while away (G7; a seat's is its own and is kept for its return)
	f.act.dirI = PackedInt32Array()   # no pending action of the director's goes with it (a blast on its way, a charge, a hold): a new body's integers
	f.beamCharge = null


## A body is out of the fight, or on its way out: every rush aimed at it ends where it is, whoever made it, so nobody homes on a body
## parked straight up (Camera's find, 2026-12-06: a seat's lunge carried it to the parked body; an entrance followed the seat). The director
## calls it where a body leaves the fight: a place falling (_away), one sent by a heavy (_fell), a seat let go.
static func unaim(S: SimState, f) -> void:
	for g in S.fighters:
		if g != f and g.rush != null and g.rush.tgt == f:
			g.rush = null
			g.vx = 0.0
			g.vy = 0.0


## The side a body is on: 0 a seat, 1 a place.
static func side(S: SimState, k: int) -> int:
	return 0 if S.fighters[k].hd.kind == 0 else 1


## Slot k made fresh, in place: every field as a new match would give it (SimRoster.createFighter, then each set-up's one-body form), at x, y.
## The caller sets the body's part in the run (its kind, phase, toughness) and its mark.
static func fresh(S: SimState, k: int, id: String, x: float, y: float) -> void:
	var f = S.fighters[k]
	var hd = f.hd
	var v2: bool = f.act.v2 if k < seats else false   # a seat keeps the setup's v2 and assists; a place's are a new match's (none)
	var assist: int = f.act.assist if k < seats else 0
	var n = SimRoster.createFighter(FighterData.def(id), x, f.keys, f.ai != null)
	for p in n.get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			f.set(p.name, n.get(p.name))   # (as SimStage._copy walks a record, stage.gd:106-120)
	f.y = maxf(y, SimFighter.floorFor(S, f, x, 0.0))   # never inside the ground: a place comes in at its mark's height 40 bh away, where a hill may stand higher (it was made in the hill and the floor lifted it 987 units on its first step)
	f.hd = hd
	_bodySetups(S, f, v2, assist)


## One body's share of a new match's set-ups (SimCore._mFighters' stance, then SimAct, SimBrake, SimFlee, SimWell, SimKick, SimForms, SimFlight,
## SimMood's style), touching no other body. A set-up added to newMatch later needs its line here: sim/core/tools/horde_body_check.gd turns on
## every switch state.gd holds a body's state for and fails without it (horde_check's reading 3 runs with the data's switches, off on main).
static func _bodySetups(S: SimState, f, v2: bool, assist: int) -> void:
	f.stance = 0.0
	var a := SimState.ActState.new()
	a.v2 = v2
	a.assist = assist
	f.act = a
	f.brk = SimState.BrakeState.new() if S.brakeOn else null
	if f.brk != null:
		f.brk.n = f.launchN
	f.fle = SimState.FleeState.new() if S.fleeOn else null   # (SimFlee.setup's: a fresh body's wind is full)
	if f.fle != null:
		f.fle.wind = SimFlee.windMax
	f.wel = SimState.WellState.new() if S.wellOn else null   # (SimWell.setup's)
	f.kik = SimState.KickState.new() if S.kickOn else null
	f.form = SimState.FormState.new() if S.formsOn else null
	f.fd = SimForms.def(f.id) if S.formsOn else null
	f.flt = SimState.FlightState.new() if S.flightOn else null
	if f.flt != null:
		f.flt.n = f.launchN
	f.style = SimMood.newStyle()


## A body's part in the run back to a new body's, in place (the same object).
static func clearBody(h) -> void:
	h.phase = 0
	h.t = 0
	h.worth = 0.0
	h.at = 0
	h.w = 0
	h.buf = 0
	h.ready = 0
	h.ln = -1


## The roof send's start (Game Design's rulings 2026-12-11 section 1c; World's WorldBrunt.roofStart; one switch, World's data/biomes/roof.json):
## with it on, a horde match starts by the town World picks from the first seat in the fight. The seats in the fight move there in match setup
## (SimCore._mEnd, once the structures are bound), each kept at its height over the ground, so the first tick, the camera and an intro start
## there: no jump on the first live tick. The first seat lands on the spot itself, so the director's own read of roofStart from it finds the
## same spot (a move of 0). Off, or no pick, nothing moves. No draw from S.rng; no new state.
static func start(S: SimState) -> void:
	if not S.hordeOn or not WorldBrunt.roofOn():
		return
	var ins: Array = []
	for s in range(seats):
		if not S.fighters[s].out:
			ins.append(S.fighters[s])
	if ins.is_empty():
		return
	var p: Dictionary = WorldBrunt.roofStart(S, ins[0].x)
	if not bool(p.ok) or int(p.place) < 0:
		return
	var dx: float = SimWrap.sdx(ins[0].x, float(p.x))
	for P in ins:
		var up: float = P.y - WorldTerrain.groundY(S, P.x)
		P.x = float(p.x) if P == ins[0] else SimWrap.wrap(P.x + dx)
		P.y = maxf(WorldTerrain.groundY(S, P.x) + up, SimFighter.floorFor(S, P, P.x, 0.0))
		P.vx = 0.0
		P.vy = 0.0
