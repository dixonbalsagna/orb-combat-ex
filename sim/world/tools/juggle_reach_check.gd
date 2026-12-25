extends "res://sim/world/tools/check_base.gd"
## A juggled send meets the front-row house it passes in front of only when it would go through it (docs/world/slide-walls.md; WorldBrunt.reachHit, called by SimJuggle). Ends on "JUGGLE REACH: N check(s) failed".
##   godot --headless --path . --script res://sim/world/tools/juggle_reach_check.gd [-- --negative-control]
## The negative control leaves brunt.json reachBH at 0: the row where a fast send breaks the house must fail.

const BH: float = 75.0

var bad: int = 0
var control: bool = false


func ok(c: bool, what: String) -> void:
	print("  ", "ok  " if c else "FAIL", " ", what)
	if not c:
		bad += 1


func _front(b) -> bool:
	var back: float = -b.z - SimBox.halfZ(b)
	return back > float(WorldLanes.body()[2]) and back <= 3.0 * BH


## A front-row house with no other front or on-line building from 6 body heights before it to 6 after its near face, on dry ground.
func _find(S: SimState) -> int:
	var body: Array = WorldLanes.body()
	for i in range(S.buildings.size()):
		var b = S.buildings[i]
		if not b.alive or WorldBrunt.sizeClass(b) != 0 or WorldSettle.noTarget(b.landmark) or not _front(b):
			continue
		var near: float = WorldBrunt.nearEdge(b, 1.0, 0.0)
		var from_: float = SimWrap.wrap(near - 6.0 * BH)
		var met: Array = WorldStructures.along(S, from_, SimWrap.wrap(near - 1.0), float(body[0])).filter(func(j): return j != i and (_front(S.buildings[j]) or absf(S.buildings[j].z) - SimBox.halfZ(S.buildings[j]) <= float(body[2])))
		if met.is_empty() and not WorldTerrain.seaAt(S, from_):
			return i
	return -1


## A pack body juggled east at (vx, vy) from 3 body heights short of a front house, by a player (or by nobody): {found, hit (the meeting's outcome), alive, past (units beyond the near face it got)}
func _send(vx: float, meet: bool = true, vy: float = 200.0, byPlayer: bool = true) -> Dictionary:
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 7, {"p1": false, "p2": true}, {"horde": true, "intro": false, "hordeFlight": true, "juggle": true, "planet": 7, "touch": 3, "planetGen": 3, "planetSize": "medium", "meet": meet})
	var r := {"found": false, "hit": "", "alive": true, "past": 0.0}
	var bi: int = _find(S)
	if bi >= 0:
		r.found = true
		var b = S.buildings[bi]
		var near: float = WorldBrunt.nearEdge(b, 1.0, 0.0)
		var f = S.fighters[2]
		f.out = false
		f.hd.kind = 1
		f.x = SimWrap.wrap(near - 3.0 * BH)
		f.y = WorldTerrain.groundY(S, f.x) + 0.5 * BH
		f.z = 0.0
		f.vx = 0.0
		f.vy = 0.0
		f.rush = null
		f.state = "free"
		S.out.fx.clear()
		if not SimJuggle.send(S, f, vx, vy, 0.0, {"by": S.fighters[0]} if byPlayer else {}):
			r.found = false
		for _t in range(180):
			SimJuggle.step(S, f, SimConst.DT)
			S.tick += 1
			for e in S.out.fx:
				if String(e.type) == "building_hit" and int(e.b) == bi and r.hit == "":
					r.hit = String(e.text)
			S.out.fx.clear()
			r.past = maxf(r.past, SimWrap.sdx(near, f.x))
			if f.jug.phase != SimJuggle.AIR:
				break
		r.alive = b.alive
	SimCore.dispose(S)
	return r


## A swung line turns the faces (tests only, as meet_check does: the footprint's axes, S.bJ). The house turned 45 degrees, and reachHit asked about one tick's move into it
## by a juggled body going (vx, vy): {found, hit}. At 45 degrees either face it can meet takes the same share of the sideways speed.
func _turned(vx: float, vy: float) -> Dictionary:
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 7, {"p1": false, "p2": true}, {"horde": true, "intro": false, "hordeFlight": true, "juggle": true, "planet": 7, "touch": 3, "planetGen": 3, "planetSize": "medium", "meet": true})
	var r := {"found": false, "hit": false}
	var bi: int = _find(S)
	if bi >= 0:
		var b = S.buildings[bi]
		var j: int = b.idx * 4
		var c: float = sqrt(0.5)
		S.bJ[j] = c
		S.bJ[j + 1] = c
		S.bJ[j + 2] = -c
		S.bJ[j + 3] = c
		S.hold.bJ = S.bJ
		r.found = not SimBox.square(b) and _front(b)
		var y: float = WorldStructures.baseY(S, b) + BH
		var x0: float = SimWrap.wrap(b.x - SimBox.halfX(b) - 60.0)
		var f = S.fighters[2]
		f.z = 0.0
		r.hit = bool(WorldBrunt.reachHit(S, f, [bi], {"hit": false}, x0, y, b.x, y, true, vx, vy, S.fighters[0]).hit)
	SimCore.dispose(S)
	return r


func _init() -> void:
	control = OS.get_cmdline_user_args().has("--negative-control")
	var was = WorldBrunt.cfg().reachBH
	WorldBrunt.cfg()["reachBH"] = 0.0 if control else 3.0
	var r := _send(1300.0)
	ok(r.found, "a front house with a clear run, and a body to send at it")
	ok(r.hit == "through" and not r.alive and r.past > 0.0, "a send at 1,300 u/s breaks the house it passes in front of and goes on (%s, %.0f units past)" % [r.hit, r.past])
	r = _send(600.0)
	ok(r.hit == "" and r.alive and r.past > 0.0, "a send at 600 u/s passes in front, as before (%s, standing %s, %.0f units past)" % [r.hit, r.alive, r.past])
	r = _send(800.0, true, 500.0)
	ok(r.hit == "" and r.alive, "940 u/s whole but 800 into the face: not a hard send, so it passes (%s, standing %s)" % [r.hit, r.alive])
	r = _send(1300.0, true, 200.0, false)
	ok(r.hit == "" and r.alive, "no player sent it: it passes (%s)" % r.hit)
	var t := _turned(1500.0, 1000.0)
	ok(t.found and not t.hit, "a house turned 45 degrees (a swung line), a send 34 degrees up: into that face it would only glance, so it passes in front (turned %s, met %s)" % [t.found, t.hit])
	t = _turned(1500.0, 200.0)
	ok(t.found and t.hit, "the same house, a send nearly level: it would go through, so it is met (turned %s, met %s)" % [t.found, t.hit])
	r = _send(1300.0, false)
	ok(r.hit == "" and r.alive, "walls off: nothing is met (%s)" % r.hit)
	WorldBrunt.cfg()["reachBH"] = 0.0
	r = _send(1300.0)
	ok(r.hit == "" and r.alive, "reach 0: nothing is met (%s)" % r.hit)
	WorldBrunt.cfg()["reachBH"] = was
	print("JUGGLE REACH: %d check(s) failed" % bad)
	end_check(0 if bad == 0 else 1)
