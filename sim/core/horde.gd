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
##
## GB-019's flight slots (Game Design, docs/design/rulings-2026-12-11.md section 2; switch flight.enabled, off): a felled body leaves its place
## when it falls and flies on in a flight slot past the places, flight.perSeat a seat, so its place can refill while it flies (carry). The
## flight slots are fighters like the places (slots 5 to 8 with two seats and two a seat), away and parked while free: the body changes slot
## and nothing else, so its flight is the one it had in its place, stepped and read by the same code (sim/core/tools/fall_flight_check.gd).
## Off, no flight slot exists: a horde match has its five slots, as before.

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
const PLACES: int = 3   # the enemy places of a match whose setup names none; the data must say the same
static var placesData: int = PLACES   # horde.json "places" (absent: PLACES): what a setup that names none gets
static var places: int = PLACES   # the running match's (S.hordePlaces): SimCore.step, setup and start keep it
static var wholeFight: bool = false
static var parkBh: float = 400.0
static var staggerTicks: int = 20
static var flightOn_: bool = false
static var perSeat: int = 2
static var perSeatJuggle: int = 2   # ... a seat's flight slots with the juggle on (flight.perSeatJuggle; perSeat without it)
static var paceNow: String = ""     # the attack speed in force, the sim's that is being stepped (bindPace), as the planet's size is; "" the file's own numbers
static var _paced: Dictionary = {}  # a set's name -> the file with that set in it, made once
static var jugOn_: bool = false     # the data's juggle switch (juggle.enabled), for a setup's slot count


static func _ensure() -> void:
	if _d != null:
		return
	_errors = []
	_paced = {}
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
	placesData = int(j.get("places", PLACES))
	places = placesData
	wholeFight = j.hold.wholeFight == true
	parkBh = float(j.respawn.parkBh)
	staggerTicks = int(j.respawn.staggerTicks)
	var fl: Dictionary = j.get("flight", {})   # GB-019's flight slots: no block, none
	flightOn_ = fl.get("enabled") == true
	perSeat = int(fl.get("perSeat", 0))
	perSeatJuggle = int(fl.get("perSeatJuggle", perSeat))
	var jg = j.get("juggle", {})
	jugOn_ = jg is Dictionary and jg.get("enabled") == true
	if seats != 2 or placesData < PLACES or seats + placesData > SimRoster.MAX_BODIES:
		_errors.append("fight/horde.json: the first size plays two seats and three places (two seats; places from three up to what the body limit leaves)")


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
	return _d if paceNow == "" else _pacedData(paceNow)


## The pack's attack speed, one choice a match (Combat, docs/combat/game-speed.md): a setup's "pace" names a set of horde.json pace.sets, and
## while that match is stepped data() is the file with the set's numbers in place of its own: the gap between wind-ups, each kind's wind-up and
## blow, and the shortest wind-up from behind. No "pace", or a name the file has no set for: "", the file's own, the same to the bit. The host
## sets it, so it goes to the other PC and into the replay with the rest of the setup, and the numbers are in dataHash() either way.
static func paceOf(setup: Dictionary) -> String:
	_ensure()
	var n: String = str(setup.get("pace", ""))
	return n if _d.get("pace", {}).get("sets", {}).get(n) is Dictionary else ""


static func bindPace(S: SimState) -> void:
	paceNow = S.pace


static func _pacedData(n: String) -> Dictionary:
	if not _paced.has(n):
		var set: Dictionary = _d.pace.sets[n]
		var out: Dictionary = _d.duplicate(true)
		out.play.gapTicks = set.gapTicks
		out.play.behindWindupMin = set.behindWindupMin
		for k in KINDS.slice(1):
			out.pack[k].blow.windup = set.windup[k]
			out.pack[k].blow.damage = set.damage[k]
		_paced[n] = out
	return _paced[n]


## The host sets the run's waves (horde.json play.hostWaves; off on main): read by the setup, the hash and the director.
static func hostWaves() -> bool:
	_ensure()
	return bool(_d.get("play", {}).get("hostWaves", false))


## Tests only: read the file again on the next call.
static func reload() -> void:
	_d = null


## How many flight slots a horde match of this setup has: flight.perSeat a seat with the switch on (the data's, or the setup's "hordeFlight"), else 0.
static func flightsFor(setup: Dictionary) -> int:
	_ensure()
	var per: int = perSeatJuggle if setup.get("juggle", jugOn_) == true else perSeat   # the juggle on: flight.perSeatJuggle (GD rulings-2026-12-20 section 6)
	return seats * per if setup.get("hordeFlight", flightOn_) == true else 0


## This match's flight slots (0 with the switch off).
static func flights(S: SimState) -> int:
	return seats * perSeatOf(S) if S.fallOn else 0


## This match's flight slots a seat.
static func perSeatOf(S: SimState) -> int:
	return perSeatJuggle if S.jugOn else perSeat


## The slot after the last place: the seats are 0 to seats - 1, the places from seats to here, the flight slots from here on.
static func placesIn(S: SimState) -> int:   # the enemy places of this match, for whoever holds the state
	return S.hordePlaces


static func placeEnd() -> int:
	return seats + places


## True for a flight slot.
static func isFlight(k: int) -> bool:
	return k >= seats + places


## A pack kind's block (1 fodder, 2 bruiser, 3 speedster).
static func packCfg(kind: int) -> Dictionary:
	_ensure()
	return data().pack[KINDS[kind]]


## A horde match's five slots from the setup's one or two fighters: the seats, then the places (SimCore._mFighters).
static func placesOf(setup: Dictionary) -> int:   # setup "places": 1 to what the body limit leaves beside the seats; outside it, an error and PLACES
	_ensure()
	var n: int = int(setup.get("places", placesData))
	if n != PLACES and (n < 1 or seats + n > SimRoster.bodyLimit):
		if not FighterData.quiet:
			push_error("SimHorde.placesOf: %d enemy places are not 1 to %d; the match plays %d" % [n, SimRoster.bodyLimit - seats, PLACES])
		return PLACES
	return n


static func slots(setup: Dictionary) -> Array:
	_ensure()
	var s: Array = setup.get("slots", FighterData.order().slice(0, 2)).slice(0, seats)
	for k in range(placesOf(setup) + flightsFor(setup)):
		s.append(String(packCfg(1).fighter))   # the fodder's fighter: a place's first body (and a flight slot's, never seen while it is free)
	return s


## Each body's part for a new match (SimCore._mSetupsC, after the floor's start, which would set a parked body down).
static func setup(S: SimState, setup_: Dictionary) -> void:
	_ensure()
	places = S.hordePlaces
	if S.hordeOn and S.fighters.size() != seats + places + flights(S):
		if not FighterData.quiet:
			push_error("SimHorde.setup: a horde match needs %d slots, this one has %d; the horde is off" % [seats + places + flights(S), S.fighters.size()])
		S.hordeOn = false
	if not S.hordeOn:
		S.fallOn = false
	S.horde = SimState.HordeRun.new() if S.hordeOn else null
	for k in range(S.fighters.size()):
		var f = S.fighters[k]
		f.hd = SimState.HordeBody.new() if S.hordeOn else null
		if f.hd == null:
			continue
		f.hd.kind = 0 if k < seats else 1
		if k >= seats or f.ai != null:   # every place (and every flight slot), and a seat with nobody on it, starts away, parked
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
	# the run's waves (Game Design, rulings-2026-12-20.md section 4): the host's "waves", 1 to 12 (play.hostWavesDefault when the setup names
	# none), with play.hostWaves on; off, the data's own list, as today
	S.horde.count = clampi(int(setup_.get("waves", _d.play.hostWavesDefault)), 1, 12) if hostWaves() else _d.waves.size()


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


## GB-019 (Game Design, docs/design/rulings-2026-12-11.md section 2): the body in place k, felled by seat s and sent (phase 6, a launch or a
## medium's 1 bh), leaves its place and flies on in a free flight slot of seat s. The two bodies change slots (_swap): the flier is the same
## object with every field it had, stepped and read by the same code as in its place, and place k holds the flight slot's away body, parked,
## for the caller's refill. Call it after the fall's own work (DirHorde._fell: the send armed, the targets and lunges moved off it), on the
## fall's tick. Returns the flight slot, or -1 with nothing changed: the switch off, k not a place, the body not sent, s not a seat, or both of
## the seat's flight slots busy (the body keeps its place until it lands, as with the switch off). Cue horde_carry: actor the flight slot,
## text the place it left, source its kind, for the picture (its view goes with it).
## The landing is the one it had: DirHorde.tick's sent body that is no longer launched and has no rush. In a flight slot the caller parks it with
## no refill, and the slot is free again (away). No draw from S.rng.
static func carry(S: SimState, k: int, s: int) -> int:
	if not S.fallOn or k < seats or k >= seats + places or s < 0 or s >= seats:
		return -1
	var f = S.fighters[k]
	if f.out or f.hd.phase != 6:
		return -1
	var per: int = perSeatOf(S)
	for i in range(per):
		var j: int = seats + places + s * per + i
		if not S.fighters[j].out:
			continue
		_swap(S, k, j)
		SimFx.cue(S, f, "horde_carry", str(k), KINDS[f.hd.kind])
		return j
	return -1


## Slots a and b change bodies, and every slot number the state holds for one of them changes with it: the marks (each slot's entry, and a
## seat fighting it), the shots' slots (owner, target, the one spared, the passed bits) and this tick's events (actor, attacker, victim,
## target, owner: what the fall made before the carry names the flier's new slot). Each slot keeps its key ("p3" stays slot 2's). Its own
## inverse: fall_flight_check.gd swaps a carried match back to compare it with the same match flown in place.
static func _swap(S: SimState, a: int, b: int) -> void:
	var f = S.fighters[a]
	var g = S.fighters[b]
	S.fighters[a] = g
	S.fighters[b] = f
	var key: String = f.keys
	f.keys = g.keys
	g.keys = key
	for h in S.fighters:   # who each flight has struck (sim/core/bodyhit.gd) follows the bodies
		var ha: int = (h.hitBits >> a) & 1
		var hb: int = (h.hitBits >> b) & 1
		h.hitBits = (h.hitBits & ~((1 << a) | (1 << b))) | (ha << b) | (hb << a)
		if h.pr != null:   # ... and who holds whom (sim/core/pair.gd)
			h.pr.other = _other(h.pr.other, a, b)
	var m: PackedInt32Array = S.horde.mark
	var t: int = m[a]
	m[a] = m[b]
	m[b] = t
	for i in range(m.size()):
		m[i] = _other(m[i], a, b)
	S.horde.mark = m
	for sh in S.shots:
		sh.owner = _other(sh.owner, a, b)
		sh.tgt = _other(sh.tgt, a, b)
		sh.safe = _other(sh.safe, a, b)
		var ba: int = (sh.passed >> a) & 1
		var bb: int = (sh.passed >> b) & 1
		sh.passed = (sh.passed & ~((1 << a) | (1 << b))) | (ba << b) | (bb << a)
	var fa: float = float(a)
	var fb: float = float(b)
	for e in S.out.fx:
		e.actor = fb if e.actor == fa else (fa if e.actor == fb else e.actor)
		e.attacker = fb if e.attacker == fa else (fa if e.attacker == fb else e.attacker)
		e.victim = fb if e.victim == fa else (fa if e.victim == fb else e.victim)
		e.target = fb if e.target == fa else (fa if e.target == fb else e.target)
		e.owner = fb if e.owner == fa else (fa if e.owner == fb else e.owner)


static func _other(v: int, a: int, b: int) -> int:
	return b if v == a else (a if v == b else v)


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
	f.skd = SimState.SkidState.new() if S.skidOn else null   # (SimSkid.setup's; the pack's stays idle)
	if f.skd != null:
		f.skd.n = f.launchN
	f.fle = SimState.FleeState.new() if S.fleeOn else null   # (SimFlee.setup's: a fresh body's wind is full)
	if f.fle != null:
		f.fle.wind = SimFlee.windMax
	f.stm = SimFlee.newMeter() if S.staminaOn else null   # (SimSkid.setup's)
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


## Was the ground picked by hand? Only a true "startPicked" says so (the setup comes from the other PC over a network: any other value is no).
static func picked(setup_: Dictionary) -> bool:
	var p = setup_.get("startPicked", false)
	return p is bool and p


## The roof send's start (Game Design's rulings 2026-12-11 section 1c; World's WorldBrunt.roofStart; one switch, World's data/biomes/roof.json):
## with it on, a horde match starts by the town World picks from the first seat in the fight. The seats in the fight move there in match setup
## (SimCore._mEnd, once the structures are bound), each kept at its height over the ground, so the first tick, the camera and an intro start
## there: no jump on the first live tick. The first seat lands on the spot itself, so the director's own read of roofStart from it finds the
## same spot (a move of 0). Off, or no town, nothing moves. No draw from S.rng; no new state.
## A ground the player picked by hand beats the town (Game Design, docs/design/where-a-fight-starts.md): nothing moves then either. The setup says so
## with "startPicked" true, set by the host, so the other PC and the replay decide the same. "startKind" isn't read: over the network it names the kind
## a "Surprise me" dealt too.
static func start(S: SimState, setup_: Dictionary = {}) -> void:
	places = S.hordePlaces
	if not S.hordeOn or not WorldBrunt.roofOn() or picked(setup_):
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
