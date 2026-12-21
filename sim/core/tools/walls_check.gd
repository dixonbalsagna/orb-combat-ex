extends SceneTree
## The walls (ADR 0015; sim/core/fighter.gd contactLine, sim/core/swing.gd's stop-short; docs/architecture/walls.md), with the walls on
## and depth off, on field planet 7 (buildings cross the fighters' line unturned):
##   godot --headless --path . --script res://sim/core/tools/walls_check.gd [-- --negative-control]
## - a step into a building's face stops a skin short of it, its speed into the face gone
## - a step up a wall slides up it, past the roof; a step down onto a roof stands on it; a body inside leaves by the nearest clear way
## - a building beside the line isn't met
## - a swing toward a building beside a kept body is cut at the last clear angle, and refused below the asker's minimum
## - a swing the per-tick backstop stops leaves the swing tick's standing cache off
## - Pile-On with the juggle on: a juggled body sent at a face is moved only by its arc and the juggle's own contact, never left inside
##   a building by its flight body (WorldLanes.body(), as the juggle sweeps it); a juggled body a swing carried into one leaves with
##   its arc, and the arc's next tick doesn't put it back
## --negative-control blinds the line contact (SimFighter.wallsBlind: it meets nothing), and the checks have to see it.
## Ends on the verdict line "WALLS CHECK: N failed".

var fails: int = 0
const P7: Dictionary = {"intro": false, "horde": false, "planet": 7, "touch": 1, "planetGen": 3, "walls": true, "depth": false}


func ok(c: bool, what: String) -> void:
	if not c:
		fails += 1
		print("FAIL  " + what)
	else:
		print("ok    " + what)


func _new(setup: Dictionary) -> SimState:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 4, {"p1": false, "p2": false}, setup)
	return S


func _top(S: SimState, b) -> float:
	return WorldStructures.baseY(S, b) + WorldStructures.curH(b) + SimDepth.SKIN


## Is a body at strip (x, y), depth 0, inside a standing building?
func _inside(S: SimState, x: float, y: float) -> bool:
	return SimFighter._lineIn(S, WorldStructures.near(S, x, SimDepth.rx + 400.0), x, y, 0.0) != null


## Is a body in flight (the flight body, WorldLanes.body(): a juggled or launched one, as the juggle and the brunt sweep it) at strip
## (x, y), depth 0, inside a standing building?
func _insideFlight(S: SimState, x: float, y: float) -> bool:
	var body: Array = WorldLanes.body()
	for bi in WorldStructures.near(S, x, float(body[0]) + 400.0):
		var b = S.buildings[bi]
		if not b.alive or not SimBox.meets(b, x, 0.0, float(body[0]), float(body[2])):
			continue
		var gy: float = WorldStructures.baseY(S, b)
		if y >= gy - 2.0 * float(body[1]) and y <= gy + WorldStructures.curH(b):
			return true
	return false


## A building across the line at depth 0, at least 300 tall, with open air 400 before its left face at a body's height over its base.
func _site(S: SimState) -> Array:
	for i in range(S.buildings.size()):
		var b = S.buildings[i]
		if not b.alive or WorldStructures.curH(b) < 300.0 or not SimBox.span(b, 0.0, SimDepth.rx, SimDepth.rz):
			continue
		var lo: float = SimBox.lo
		var y: float = WorldStructures.baseY(S, b) + 20.0
		var clear: bool = true
		for s in [40.0, 200.0, 400.0]:
			if _inside(S, SimWrap.wrap(b.x + lo - s), y):
				clear = false
		if clear:
			return [i, lo, SimBox.hi]
	return []


func _free(f, x: float, y: float) -> void:
	f.state = "free"
	f.x = SimWrap.wrap(x)
	f.y = y
	f.z = 0.0
	f.vx = 0.0
	f.vy = 0.0


func _contact(S: SimState, site: Array) -> void:
	var b = S.buildings[int(site[0])]
	var lo: float = float(site[1])
	var face: float = SimWrap.wrap(b.x + lo - SimDepth.SKIN)
	var base: float = WorldStructures.baseY(S, b)
	var top: float = _top(S, b)
	var f = S.fighters[0]
	# a step into the face
	_free(f, b.x + lo - 200.0, base + 20.0)
	var x0: float = f.x
	var y0: float = f.y
	f.x = SimWrap.wrap(b.x + lo + 30.0)
	f.vx = 600.0
	SimFighter.contactLine(S, f, x0, y0)
	var off: float = absf(SimWrap.sdx(face, f.x))
	ok(off < 0.02 and f.vx == 0.0, "a step into a face stops a skin short of it, its speed into the face gone (%.3f off, vx %.1f)" % [off, f.vx])
	# up the wall, past the roof
	_free(f, face, base + 20.0)
	x0 = f.x
	y0 = f.y
	f.x = SimWrap.wrap(face + 40.0)
	f.y = top + 60.0
	SimFighter.contactLine(S, f, x0, y0)
	off = absf(SimWrap.sdx(face, f.x))
	ok(off < 0.02 and absf(f.y - (top + 60.0)) < 0.001, "a step up a wall slides up it past the roof (%.3f off the face, %.2f over the roof)" % [off, f.y - top])
	# down onto the roof
	var mid: float = SimWrap.wrap(b.x + (lo + float(site[2])) * 0.5)
	_free(f, mid, top + 100.0)
	x0 = f.x
	y0 = f.y
	f.y = top - 40.0
	f.vy = -300.0
	SimFighter.contactLine(S, f, x0, y0)
	ok(absf(f.y - top) < 0.02 and f.vy >= 0.0, "a step down onto a roof stands on it (%.3f off the roof, vy %.1f)" % [f.y - top, f.vy])
	# inside: out by the nearest clear way
	_free(f, mid, base + 30.0)
	var moved: bool = SimFighter.contactLine(S, f, f.x, f.y)
	ok(moved and not _inside(S, f.x, f.y), "a body inside a building leaves by the nearest clear way (moved %s, now %.0f along, %.0f up)" % [moved, SimWrap.sdx(mid, f.x), f.y - base - 30.0])


func _beside(S: SimState) -> void:
	var f = S.fighters[0]
	for i in range(S.buildings.size()):
		var b = S.buildings[i]
		if not b.alive or SimBox.span(b, 0.0, SimDepth.rx, SimDepth.rz):
			continue
		if absf(S.bZ[i]) > SimBox.halfDiag(b.w, b.d) + SimDepth.rz + 300.0:
			continue
		var y: float = WorldStructures.baseY(S, b) + 20.0
		var any: bool = false
		for s in range(-30, 31):
			if _inside(S, SimWrap.wrap(b.x + float(s) * 10.0), y):
				any = true
				break
		if any:
			continue   # another building across the line there: not the case
		_free(f, b.x - 300.0, y)
		var x0: float = f.x
		f.x = SimWrap.wrap(b.x + 300.0)
		var moved: bool = SimFighter.contactLine(S, f, x0, y)
		ok(not moved and absf(SimWrap.sdx(f.x, SimWrap.wrap(b.x + 300.0))) < 1.0e-9, "a building beside the line (%.0f off it) isn't met (moved %s)" % [absf(S.bZ[i]), moved])
		return
	ok(false, "a building beside the line: none found on planet 7")


## A building beside the line near a kept body: turning the line about a far pivot brings it across him one way.
func _swing() -> void:
	var S := _new(P7)
	var A = S.fighters[0]
	var B = S.fighters[1]
	var found: bool = false
	for i in range(S.buildings.size()):
		var b = S.buildings[i]
		var z: float = S.bZ[i]
		if not b.alive or SimBox.span(b, 0.0, SimDepth.rx, SimDepth.rz) or absf(z) > 900.0 or absf(z) < 150.0:
			continue
		var y: float = WorldStructures.baseY(S, b) + 20.0
		_free(A, b.x, y)
		_free(B, b.x - 3000.0, y)
		if _inside(S, A.x, A.y) or _inside(S, B.x, B.y):
			continue
		var cuts: Array = []
		for way in [1.0, -1.0]:
			cuts.append(SimSwing.clearAngle(S, B.x, 40.0, way))
		var w: float = 1.0 if float(cuts[0]) < float(cuts[1]) else -1.0
		var c: float = minf(float(cuts[0]), float(cuts[1]))
		if c >= 40.0 or c <= 1.0:
			continue
		found = true
		var refused: bool = not SimSwing.ask(S, {"deg": 40.0 * w, "cause": "launch", "pivotX": B.x, "min": c + 1.0})
		var taken: bool = SimSwing.ask(S, {"deg": 40.0 * w, "cause": "launch", "pivotX": B.x, "min": 0.0})
		var deg: float = absf(float(S.swing.deg)) if S.swing != null else -1.0
		ok(refused and taken and absf(deg - c) < 0.5, "a swing toward a building %.0f off the line is cut from 40 to %.1f degrees (asked: %.1f), and refused with a minimum above that (%s)" % [absf(z), c, deg, refused])
		break
	if not found:
		ok(false, "a swing toward a building: no site on planet 7")
	SimCore.dispose(S)


## The backstop: a swing asked with the walls off (no cut), then the walls on, stops where the next tick would carry a kept body into a
## building; the swing tick's standing cache is off after it.
func _backstop() -> void:
	var S := _new(P7)
	var A = S.fighters[0]
	var B = S.fighters[1]
	for i in range(S.buildings.size()):
		var b = S.buildings[i]
		var z: float = S.bZ[i]
		if not b.alive or SimBox.span(b, 0.0, SimDepth.rx, SimDepth.rz) or absf(z) > 900.0 or absf(z) < 150.0:
			continue
		var y: float = WorldStructures.baseY(S, b) + 20.0
		_free(A, b.x, y)
		_free(B, b.x - 3000.0, y)
		if _inside(S, A.x, A.y) or _inside(S, B.x, B.y):
			continue
		var w: float = 1.0 if SimSwing.clearAngle(S, B.x, 40.0, 1.0) < SimSwing.clearAngle(S, B.x, 40.0, -1.0) else -1.0
		S.wallsOn = false
		var asked: bool = SimSwing.ask(S, {"deg": 40.0 * w, "cause": "launch", "pivotX": B.x})
		S.wallsOn = true
		if not asked:
			continue
		var stopped: int = -1
		for t in range(400):
			A.vx = 0.0
			A.vy = 0.0
			B.vx = 0.0
			B.vy = 0.0
			SimCore.step(S)
			if S.swing == null or not S.swing.active:
				stopped = t
				break
		var inside: bool = _inside(S, A.x, A.y)
		ok(stopped >= 0 and not inside and not SimSwing._stOn, "a swing the backstop stops (at tick %d) leaves no kept body inside, and the standing cache off (%s)" % [stopped, SimSwing._stOn])
		SimCore.dispose(S)
		return
	ok(false, "the backstop: no site on planet 7")
	SimCore.dispose(S)


## Pile-On with the juggle on: a juggled body is moved only by its arc and the juggle's own contact; _packOut takes its arc with it.
func _juggle() -> void:
	var setup: Dictionary = P7.duplicate()
	setup["horde"] = true
	setup["juggle"] = true
	var S := SimCore.createSim()
	SimCore.newMatch(S, 4, {"p1": false, "p2": false}, setup)
	if not S.jugOn:
		ok(false, "Pile-On with the juggle on")
		SimCore.dispose(S)
		return
	var pack: Array = []
	for t in range(1800):   # the pack comes in waves: until two bodies are in
		pack.clear()
		for k in range(SimHorde.seats, S.fighters.size()):
			var g = S.fighters[k]
			if not g.out and g.hd != null and g.hd.kind != 0 and g.state != "juggled" and g.state != "launched":
				pack.append(g)
		if pack.size() >= 2:
			break
		SimCore.step(S)
	var site: Array = _site(S)
	if site.is_empty() or pack.size() < 2:
		ok(false, "Pile-On with the juggle on: a site and two pack bodies (%s, %d)" % [not site.is_empty(), pack.size()])
		SimCore.dispose(S)
		return
	var b = S.buildings[int(site[0])]
	var base: float = WorldStructures.baseY(S, b)
	# a send at the face
	var J = pack[0]
	_free(J, b.x + float(site[1]) - 300.0, base + 80.0)
	SimJuggle.send(S, J, 900.0, 300.0)
	var bad: int = 0
	var ins: int = 0
	var met: bool = false
	for t in range(150):
		SimCore.step(S)
		if J.jug == null or J.state != "juggled":
			break
		if J.jug.phase == SimJuggle.AIR:
			var ax: float = SimWrap.wrap(J.jug.x0 + J.jug.vx * J.jug.tau)
			if absf(SimWrap.sdx(ax, J.x)) > 1.0e-6:
				bad += 1
		if J.jug.rebounds > 0 or J.jug.lands > 0:
			met = true
		if _insideFlight(S, J.x, J.y):
			ins += 1
	ok(bad == 0 and ins == 0 and met, "a juggled body sent at a face is moved only by its arc and the juggle's own contact, never inside by its flight body (%d ticks off its arc, %d inside; it met the building or the ground: %s)" % [bad, ins, met])
	# carried in by a swing: out with its arc
	var P = pack[1]
	_free(P, b.x + (float(site[1]) + float(site[2])) * 0.5, base + 30.0)
	SimJuggle.send(S, P, 0.0, 300.0)
	P.x = SimWrap.wrap(b.x + (float(site[1]) + float(site[2])) * 0.5)
	P.y = base + 30.0
	P.jug.x0 = P.x
	P.jug.y0 = P.y
	P.jug.tau = 0.0
	var in0: bool = _inside(S, P.x, P.y)
	SimSwing._packOut(S, 1.0)
	var out1: bool = not _inside(S, P.x, P.y)
	SimJuggle.step(S, P, SimConst.DT)
	var out2: bool = not _inside(S, P.x, P.y)
	ok(in0 and out1 and out2, "a juggled body a swing carried into a building leaves with its arc, and the arc's next tick keeps it out (inside %s, out %s, out a tick on %s)" % [in0, out1, out2])
	SimCore.dispose(S)


func _init() -> void:
	SimInputData.load_and_apply()
	var neg: bool = OS.get_cmdline_user_args().has("--negative-control")
	if neg:
		SimFighter.wallsBlind = 1
	var S := _new(P7)
	if not S.wallsOn or S.depthOn:
		ok(false, "the walls on and depth off by the setup (walls %s, depth %s)" % [S.wallsOn, S.depthOn])
	var site: Array = _site(S)
	if site.is_empty():
		ok(false, "a building across the line on planet 7")
	else:
		print("  the site: building %d, %.0f tall, the line meets it from %.0f to %.0f of its x" % [int(site[0]), WorldStructures.curH(S.buildings[int(site[0])]), float(site[1]), float(site[2])])
		_contact(S, site)
	_beside(S)
	SimCore.dispose(S)
	if neg:
		print("walls_check negative control %s: the blind contact made %d checks fail" % ["PASS" if fails > 0 else "FAIL", fails])
		quit(0 if fails > 0 else 1)
		return
	_swing()
	_backstop()
	_juggle()
	print("WALLS CHECK: %d failed" % fails)
	quit(1 if fails > 0 else 0)
