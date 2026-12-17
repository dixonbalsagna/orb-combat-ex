extends "res://sim/world/tools/check_base.gd"
# Far towns' streets turn to the starting line (World, 2026-12-01; sim/world/plan.gd freeYaw): the view draws every building square to the strip, so a town whose street runs along the strip keeps its drawn boxes
# clear of each other; one at an angle stands in itself. From the repo root:
#   godot --headless --path . --script res://sim/world/tools/far_streets_check.gd -- [--negative-control]
# Planet 7 at Medium, every town the first ring does not hold:
#   axis      its street axis is the strip's x direction at the town's centre, to a hundredth of a degree
#   drawn     with the claim rule off, the drawn overlaps (pairs of far buildings in the strip's coordinates) are at most half of what unturned towns have (the strip's direction drifts across a town, so a street lines up exactly only at its centre; the claim rule clears the rest)
# --negative-control keeps the planet's own yaw (WorldPlan.freeTurnOff): both rows must fail.

var fails: int = 0


func ok(c: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if c else "FAIL", what])
	if not c:
		fails += 1


func _match(turned: bool) -> SimState:
	WorldClimate.useGen(3)
	WorldPlanet.forget()
	WorldPlan.freeTurnOff = not turned
	var S := SimCore.createSim()
	SimCore.newMatch(S, 12345, {"p1": true, "p2": true}, {"intro": false, "horde": false, "planet": 7, "touch": 3, "planetGen": 3, "planetSize": "medium"})
	return S


# overlapping pairs among the far buildings, in the strip's coordinates
func _pairs(S: SimState) -> int:
	var ring: Dictionary = {}
	for i in range(S.bFirst):
		ring[S.buildings[i].place] = true
	var free: Array = []
	for i in range(S.buildings.size()):
		if not ring.has(S.buildings[i].place):
			free.append(i)
	free.sort_custom(func(a, c): return S.buildings[a].g.x < S.buildings[c].g.x)
	var n: int = 0
	for a in range(free.size()):
		var A = S.buildings[free[a]]
		for c in range(a + 1, free.size()):
			var B = S.buildings[free[c]]
			var dx: float = B.g.x - A.g.x
			if dx > 700.0:
				break
			if (A.g.w + B.g.w) * 0.5 - absf(dx) > 1.0 and (A.g.d + B.g.d) * 0.5 - absf(A.g.z - B.g.z) > 1.0:
				n += 1
	return n


func _init() -> void:
	var negative: bool = Array(OS.get_cmdline_user_args()).has("--negative-control")
	WorldPlan.overlapAllowed = true   # the claim rule off: what the streets alone do
	var T := _match(not negative)
	var P := WorldPlanet.make(7)
	var circ: Dictionary = WorldRingPick.ringFrom(T.planetRing.c, int(T.planetRing.cols), T.planetRing.t)
	var ring: Dictionary = {}
	for i in range(T.bFirst):
		ring[T.buildings[i].place] = true
	var worst: float = 0.0
	var towns: int = 0
	for id in range(P.n):
		if ring.has(id):
			continue
		var c0: Array = [P.px[id], P.py[id], P.pz[id]]
		var ee: Array = WorldPlanet._unit(WorldPlanet._cross([0.0, 1.0, 0.0], c0))
		var nn: Array = WorldPlanet._cross(c0, ee)
		var y: float = WorldPlan.freeYaw(P, id, circ)
		var axis: Array = [cos(y) * ee[0] + sin(y) * nn[0], cos(y) * ee[1] + sin(y) * nn[1], cos(y) * ee[2] + sin(y) * nn[2]]
		var t: Array = WorldPlan.ringTangent(circ, c0)
		var dot: float = clampf(absf(axis[0] * t[0] + axis[1] * t[1] + axis[2] * t[2]), 0.0, 1.0)
		worst = maxf(worst, rad_to_deg(acos(dot)))
		towns += 1
	ok(worst < 0.01, "axis: the street axis of each of %d far towns is the strip's x direction at its centre, %.4f degrees off at the worst" % [towns, worst])
	var turned: int = _pairs(T)
	SimCore.dispose(T)
	var U := _match(false)
	var unturned: int = _pairs(U)
	SimCore.dispose(U)
	WorldPlan.freeTurnOff = false
	WorldPlan.overlapAllowed = false
	ok(turned * 2 <= unturned, "drawn: with the claim rule off, %d overlapping pairs of far buildings%s, against %d with the planet's own yaw" % [turned, " (the planet's own yaw)" if negative else "", unturned])
	print("FARSTREETS: %d check(s) failed%s" % [fails, " (negative control)" if negative else ""])
	end_check(0)
