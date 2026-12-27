class_name SimDir
## The director's functions that the core's and the world's scripts call (docs/architecture/load-split.md). They are
## reached by the director script's path, not its class name, so that loading the core and the world does not compile
## the director: Rendering's boot entry loads the director's scripts in a frame of their own (2026-10-27). Each is the
## director's own function, called with the same arguments. A script is loaded the first time it is called and kept;
## in a match it is loaded already, since SimCore's step names the director's classes (the step, the intro, the replay
## and the controls are outside the core's graph and still name them). A new call from the core or the world into the
## director goes here: tools/load_split.gd fails if the core's load compiles any of the director, and checks that every
## function named here is in its script.

const _DIR: String = "res://sim/director/"
static var _got: Dictionary = {}   # a director script's file: the script, loaded once


static func _d(file: String):
	var s = _got.get(file)
	if s == null:
		s = load(_DIR + file)
		_got[file] = s
	return s


## The running exchange, from the director's one place for it (DirBrawl.exOf, for the 2v2 restructure: tools/ratchet-two-fighter.mjs). Read only.
static func exOf(S: SimState):
	return _d("brawl.gd").exOf(S)


## Whether f is in a struggle: one of a live beam clash's two fighters (DirBeam.inClash), or the fighter on the brink while a finisher's contest takes his presses (DirExchange._contestBeat with its
## struggle open). Read only. The host tells the input hub each tick while the right-hand attacks are on (hub.set_struggle, docs/controls/right-hand-attacks.md), from the sim's state before the intent is built.
static func inStruggle(S: SimState, f) -> bool:
	if _d("beam.gd").inClash(S, f):
		return true
	var ex = S.dirS.ex
	if ex == null:
		return false
	var cb = _d("exchange.gd")._contestBeat(ex)
	return cb != null and cb.args.has("sOpen") and f == (ex.D if cb.args.w == "A" else ex.A)


## DirStick.lineHeld: a throw along the ground is on its way, and the ring's line waits for the body to stop (SimSwing.ask).
static func lineHeld(S: SimState) -> bool:
	return _d("stick.gd").lineHeld(S)


## DirBands.pending: f's approach is on, from his press to its arrival (the well's draw waits for it).
static func approaching(f) -> bool:
	return _d("bands.gd").pending(f)


## Is f zipping, from his press to the end of his way out? (DirZip.zipping). The kick's overspeed waits for it.
static func zipping(f) -> bool:
	return _d("zip.gd").zipping(f)


## DirStick.holdMove: what holding a beam leaves of his flying speed.
static func holdMove(S: SimState, f) -> float:
	return _d("stick.gd").holdMove(S, f)


## DirBands.arrive: LT's high speed eases into striking distance (bands.arrive; Game Design overnight-2026-11-08.md (c)).
static func arrive(S: SimState, f, dt: float) -> void:
	_d("bands.gd").arrive(S, f, dt)


## DirBeamMove.refillHeld: while the stick holds a charge, his energy doesn't refill (Game Design, playable-build.md section 2).
static func refillHeld(f) -> bool:
	return _d("beam_move.gd").refillHeld(f)


## DirBrawl.pressInStun: a press a stun is about to clear.
static func pressInStun(S: SimState, f, i) -> void:
	_d("brawl.gd").pressInStun(S, f, i)


## DirEnding.wearMul: what the ending does to a wound's wear.
static func endingWearMul(f) -> float:
	return _d("ending.gd").wearMul(f)


## DirEnding.on: the ending's switch.
static func endingOn() -> bool:
	return _d("ending.gd").on()


## DirArc.step: a launched body on the closed-form arc.
static func arcStep(S: SimState, f, dt: float) -> bool:
	return _d("arc.gd").step(S, f, dt)


## DirBodyHits.bodyHit: a body in flight has touched another (sim/core/bodyhit.gd). push [x, y]: the speed the struck one
## would take from a square touch; line [dx, dy]: its centre less the mover's at the touch. True: a hit, and the struck one
## has been dealt with.
static func bodyHit(S: SimState, mover, target, push: PackedFloat64Array, line: PackedFloat64Array) -> bool:
	return _d("body_hits.gd").bodyHit(S, mover, target, push, line)


## DirBodyHits.square: how squarely the two meet, 0 to 1. Asked before bodyHit, which changes the struck one's speed.
static func bodySquare(mover, target, line: PackedFloat64Array) -> float:
	return _d("body_hits.gd").square(mover, target, line)


## DirBodyHits.leastSpeed: the least speed the mover keeps after a hit (0: none), for a send that still has to arrive.
static func bodyLeastSpeed(S: SimState, mover) -> float:
	return _d("body_hits.gd").leastSpeed(S, mover)


## DirBodyHits.sender: the slot of the seat whose blow sent the mover, -1 for none.
static func bodySender(mover) -> int:
	return _d("body_hits.gd").sender(mover)


## DirOutside.landed: a blow from another fight has landed on D, in his fight (SimCross._land).
static func outsideLanded(S: SimState, A, D, o: Dictionary) -> void:
	_d("outside.gd").landed(S, A, D, o)


## DirHands.leaves: f lets go of a skid to take off (sim/core/skid.gd): hands stay off them, and a chase on them ends.
static func leaves(S: SimState, f) -> void:
	_d("hands.gd").leaves(S, f)


## DirExchange.endEx: the running exchange ends (a K.O. inside one).
static func endEx(S: SimState, ex) -> void:
	_d("exchange.gd").endEx(S, ex)


## DirExchange.transformSource: what a form's ready tell names as its source.
static func transformSource(f) -> String:
	return _d("exchange.gd").transformSource(f)


## DirExchange.formBreak: the rival in reach is pushed back at a form's break.
static func formBreak(S: SimState, f) -> void:
	_d("exchange.gd").formBreak(S, f)


## DirLaunch.doLaunch: a launch (the K.O.'s).
static func doLaunch(S: SimState, att, tgt, plan: Dictionary, force: float, special: bool = false) -> void:
	_d("launch.gd").doLaunch(S, att, tgt, plan, force, special)


## DirLaunch.flightHook: World's read of f's launch plan for the flight hooks ({} when f's launch carries none).
static func flightHook(S: SimState, f) -> Dictionary:
	return _d("launch.gd").flightHook(S, f)


## DirLaunch.brokenProps: the columns of the props broken in this match, for World's prop query.
static func brokenProps(S: SimState) -> PackedInt32Array:
	return _d("launch.gd").brokenProps(S)


## DirWater.under: f went under water in a drop and is not back up yet (the floor of a lake or the sea waits for him: SimFighter.floorFor).
static func waterUnder(f) -> bool:
	return _d("water.gd").under(f)


## DirWater.riseTicks: the surfacing's rise time (the floor's rate for a body under it: wade.below over this).
static func waterRiseTicks() -> int:
	return _d("water.gd").riseTicks()


## DirLaunch.propBroke: World's flight broke f's PROP SMASH prop (the director keeps it broken).
static func propBroke(S: SimState, f) -> void:
	_d("launch.gd").propBroke(S, f)


## DirBands.who: the fighter a band holds, or -1.
static func bandsWho(S: SimState) -> int:
	return _d("bands.gd").who(S)


## DirBlast.rules: the director's blast rules are on.
static func blastRules(S: SimState) -> bool:
	return _d("blast.gd").rules(S)


## DirBlast.firedBy: the director's blast rules are on and f has made a blast press (a shot from outside: its shooter's).
static func blastBy(f) -> bool:
	return f != null and _d("blast.gd").firedBy(f)


## DirBlast.hit: a shot meets a fighter under the director's blast rules.
static func blastHit(S: SimState, sh, f) -> bool:
	return _d("blast.gd").hit(S, sh, f)


## DirBrawl.shotScale: what the director's blasts multiply a kind's damage by (melee-press-feel.md 9d), so a shot's share of a full one can be read.
static func shotScale() -> float:
	return float(_d("brawl.gd").shotScale())


## DirCalm.atReady: a form's ready tell, for the calm turn's warm.
static func calmAtReady(S: SimState, f) -> void:
	_d("calm.gd").atReady(S, f)


## DirBrawl.payMul: what a launcher's send pays in a wall or ground contact.
static func brawlPayMul(f) -> float:
	return _d("brawl.gd").payMul(f)


## DirWallKick.atWall: an armed wall kick takes the face.
static func wallKickAt(S: SimState, f, b, edge: float, dir: float, spN: float) -> bool:
	return _d("wallkick.gd").atWall(S, f, b, edge, dir, spN)


## DirWallKick.damageMul: a wall kick's slam, as a share of a slam.
static func wallKickMul() -> float:
	return _d("wallkick.gd").damageMul()


## DirBeamSpace.on: whether the beam trial is on (its switch, or a check's force). SimBeamSeg.defaultOn reads it: the stream is part of the trial.
static func beamTrialOn() -> bool:
	return _d("beam_space.gd").on()


## DirPlainFight.on: the plain fight's switch (Game Design's rulings-2026-12-18.md section 1; ADR 0014), or a check's force.
## SimForms (Witness's fill, the Witness form's care), SimDamage (the meters' reads) and SimMood (the casualty impulse) read it.
static func plainFight() -> bool:
	return _d("plain_fight.gd").on()


## DirThrower.setup: a match set up for the computer thrower turns it on.
static func thrower(S: SimState, setup: Dictionary) -> void:
	_d("thrower.gd").setup(S, setup)
