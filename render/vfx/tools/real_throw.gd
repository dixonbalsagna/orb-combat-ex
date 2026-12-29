extends RefCounted
## For the checks of what lies on the ground: a real throw along it (the sim's own steps), then a turn of the line.

const TURN_DEG := 40.0
const PIVOT := 4000.0      # units past where the body stops


## A match on a field world with one body thrown low at the ground and followed to its stop. each.call(S) runs after every sim step.
static func run(tier: float, each: Callable, from: float = -1.0) -> SimState:
	var was_on: bool = WorldTrench.on()
	WorldTrench.setOn(true)
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 7, {"p1": false, "p2": false}, {"horde": false, "intro": false, "planet": 7, "touch": 3, "planetGen": 3, "planetSize": "medium"})
	S.powerOn = true
	var by = S.fighters[0]
	var f = S.fighters[1]
	by.tier = tier
	by.power = 50.0
	var x: float = from if from >= 0.0 else SimWrap.wrap(f.x + 2000.0)
	var speed: float = SimPower.speed(by, 1.0) * 0.8
	var a: float = deg_to_rad(8.0)
	f.launchBy = by
	f.launchT = 1.0
	f.launchTier = tier
	f.launchSpecial = false
	f.slideFeet = false
	f.state = "launched"
	f.x = x
	f.y = WorldTerrain.groundY(S, x) + 2.0
	f.vx = speed * cos(a)
	f.vy = -speed * sin(a)
	f.slide = 0.0
	f.tumbleT = -1
	f.bounces = 0.0
	f.jContacts = 0
	f.jT = 0
	f.jLips = 0
	f.hopped = false
	f.stateT = 0.0
	var after: int = 0
	for t in range(900):
		S.out.fx.clear()
		if f.state == "launched":
			WorldContact.stepFighter(S, f, SimConst.DT)
		else:
			f.slide = 0.0
			after += 1
		S.tick += 1
		each.call(S)
		if after > 3:
			break
	WorldTrench.setOn(was_on)
	return S


## The planet points of a list of kept (x, z) places.
static func points(S: SimState, places: Array) -> Array:
	var out: Array = []
	for p: Vector2 in places:
		SimField.placeIn(S.frame, p.x, p.y)
		out.append(PackedFloat64Array([SimField.ox, SimField.oy, SimField.oz]))
	return out


## The furthest any place now is from the planet point it had, units.
static func worst(S: SimState, places: Array, had: Array) -> float:
	var now: Array = points(S, places)
	var far: float = 0.0
	for i in range(had.size()):
		var d: float = 0.0
		for k in range(3):
			d += (now[i][k] - had[i][k]) * (now[i][k] - had[i][k])
		far = maxf(far, sqrt(d) * SimField.R)
	return far


static func turn(S: SimState) -> void:
	SimSwing._applyTurn(S.frame, SimWrap.wrap(S.fighters[1].x + PIVOT), TURN_DEG)
	SimSwing._poses(S, true)
