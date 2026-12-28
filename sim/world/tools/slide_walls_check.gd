extends "res://sim/world/tools/check_base.gd"
## A body sliding on the ground meets a building as a flying one does (docs/world/slide-walls.md; WorldBrunt.slideMeet): with the walls on (a setup's "meet") a fast slide brings a house down and goes on,
## a slow one stops at the face, a tower takes it at the floor he meets, a barred landmark stops him and takes nothing; with the walls off nothing is met. Ends on "SLIDE WALLS: N check(s) failed".
##   godot --headless --path . --script res://sim/world/tools/slide_walls_check.gd [-- --negative-control]
## The houses of a town stand behind the line, so the rows use brunt.json reachBH (3 here): a house of the front row is met as he passes in front of it. With the reach at 0 he passes it.
## The negative control leaves the walls off in every row: the walls-on rows must fail.

var bad: int = 0
var control: bool = false


func ok(c: bool, what: String) -> void:
	print("  ", "ok  " if c else "FAIL", " ", what)
	if not c:
		bad += 1


const REACH: float = 3.0


func _mk(walls: bool, planet: int = 7, touch: int = 3) -> SimState:
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 7, {"p1": false, "p2": false}, {"horde": false, "intro": false, "planet": planet, "touch": touch, "planetGen": 3, "planetSize": "medium", "meet": walls and not control})
	return S


## Does b stand on the fighters' line (a walker meets it), or in the front row behind it (within the reach)?
func _onLine(b) -> bool:
	return absf(b.z) - SimBox.halfZ(b) <= float(WorldLanes.body()[2])


func _front(b) -> bool:
	var back: float = -b.z - SimBox.halfZ(b)
	return back > float(WorldLanes.body()[2]) and back <= REACH * 75.0


## The first building of the kind (0 a house, 1 a low tower) in the front row (or on the line) with nothing of either in the 4 body heights before it, or -1.
func _find(S: SimState, size: int, onLine: bool = false) -> int:
	var body: Array = WorldLanes.body()
	for i in range(S.buildings.size()):
		var b = S.buildings[i]
		if not b.alive or WorldBrunt.sizeClass(b) != size or WorldSettle.noTarget(b.landmark) or not (_onLine(b) if onLine else _front(b)):
			continue
		var near: float = WorldBrunt.nearEdge(b, 1.0, 0.0)
		var from_: float = SimWrap.wrap(near - 4.0 * 75.0)
		var met: Array = WorldStructures.along(S, from_, SimWrap.wrap(near - 1.0), float(body[0])).filter(func(j): return j != i and (_onLine(S.buildings[j]) or _front(S.buildings[j])))
		if met.is_empty() and not WorldTerrain.seaAt(S, from_):
			return i
	return -1


## f already skidding at x, eastward at `speed` (the speed the ground brakes), its travel boosted by tv as a flat launch's is.
func _throw(S: SimState, f, x: float, speed: float, tv: float = 1.5) -> void:
	S.powerOn = true
	f.launchBy = S.fighters[0]
	f.launchT = tv
	f.launchTier = 3.0
	f.launchSpecial = false
	f.slideFeet = false
	f.state = "launched"
	f.x = x
	f.z = 0.0
	f.y = WorldTerrain.groundY(S, x)
	f.vx = speed * tv
	f.vy = 0.0
	f.slide = speed
	f.slideX0 = x
	f.tumbleT = -1
	f.bounces = 0.0
	f.jContacts = 1
	f.jT = 1
	f.jV0 = speed
	f.jLips = 0
	f.hopped = false
	f.stateT = 0.0
	f.splashed = PackedInt32Array()
	f.meetB = -1
	f.aimB = -1


## A body sliding at `speed` toward building bi from just short of its face, run until its journey ends. {alive, hp (share left), past (units beyond the near face it ended), out (the meeting's outcome), end, ticks}
func _go(S: SimState, bi: int, speed: float) -> Dictionary:
	var b = S.buildings[bi]
	var near: float = WorldBrunt.nearEdge(b, 1.0, 0.0)
	var f = S.fighters[1]
	_throw(S, f, SimWrap.wrap(near - float(WorldLanes.body()[0]) - 40.0), speed, 1.0)
	var hp0: float = b.hp
	var r := {"alive": true, "hp": 1.0, "past": 0.0, "out": "", "end": "", "ticks": 0}
	for _t in range(900):
		S.out.fx.clear()
		WorldContact.stepFighter(S, f, SimConst.DT)
		S.tick += 1
		r.ticks += 1
		for e in S.out.fx:
			if String(e.type) == "building_hit" and int(e.b) == bi and r.out == "":
				r.out = String(e.text)
			if String(e.type) == "journey_end":
				r.end = String(e.kind)
		if r.end != "" or f.state != "launched":
			break
	r.alive = b.alive
	r.hp = b.hp / hp0
	r.past = SimWrap.sdx(near, f.x)
	return r


func _row(walls: bool, size: int, speed: float) -> Dictionary:
	var S := _mk(walls)
	var bi: int = _find(S, size)
	var r: Dictionary = {} if bi < 0 else _go(S, bi, speed)
	SimCore.dispose(S)
	return r


## Once a body has come off a front house, the next one doesn't catch it (WorldBrunt.MARK_CAUGHT): a flight into a house at 600 u/s, then the reach asked about a house again, slow and fast.
func _caught() -> void:
	var S := _mk(true)
	var bi: int = _find(S, 0)
	if bi >= 0:
		var b = S.buildings[bi]
		var near: float = WorldBrunt.nearEdge(b, 1.0, 0.0)
		var f = S.fighters[1]
		_throw(S, f, SimWrap.wrap(near + 5.0), 600.0, 1.0)
		f.slide = 0.0
		f.y = WorldStructures.baseY(S, b) + 0.5 * WorldStructures.curH(b)
		var x0: float = SimWrap.wrap(near - 40.0)
		var ask := func(v: float) -> bool: return bool(WorldBrunt.reachHit(S, f, [bi], {"hit": false}, x0, f.y, SimWrap.wrap(near + 5.0), f.y, false, v, 0.0, S.fighters[0]).hit)
		var first: bool = ask.call(600.0)
		WorldBrunt.checkHit(S, f, x0, f.y)
		var marked: bool = f.splashed.has(WorldBrunt.MARK_CAUGHT)
		var slow: bool = ask.call(600.0)
		var fast: bool = ask.call(2000.0)
		ok(first and marked and not slow and fast, "after a bounce off a front house the reach meets only what the body would go through (met before %s, marked %s, met again at 600 %s, at 2,000 %s)" % [first, marked, slow, fast])
	SimCore.dispose(S)


## A tower the slider fells brings no barred building down: every building within 40 body heights of it barred, then the slide that fells it.
func _neighbours(barred: int) -> void:
	var S := _mk(true)
	var bi: int = _find(S, 1)
	if bi >= 0:
		var near: Dictionary = {}
		for j in range(S.buildings.size()):
			var o = S.buildings[j]
			if j != bi and o.alive and absf(SimWrap.sdx(S.buildings[bi].x, o.x)) < 40.0 * 75.0:
				o.landmark = barred
				near[j] = o.hp
		var q: Dictionary = _go(S, bi, 3000.0)
		var hurt: int = 0
		for j in near:
			if not S.buildings[j].alive or S.buildings[j].hp < float(near[j]):
				hurt += 1
		ok(not q.alive and hurt == 0, "a tower the slider fells takes no barred neighbour with it (%d of %d hurt, the tower standing %s)" % [hurt, near.size(), q.alive])
	SimCore.dispose(S)


## Does a slide in a town end at a wall? Slides from 8 body heights before houses 40 body heights or more apart, at 1,200 to 3,000 u/s, with the walls on and off (the EP's read: a throw that stops dead every time
## feels worse than one that goes through). Counted, not passed or failed: ends within 3 body heights of a standing building's face (or inside its footprint), slides stopped by a building, and the median length.
func _towns() -> void:
	for row in [[true, REACH, "walls on, reach 3"], [true, 0.0, "walls on, reach 0"], [false, REACH, "walls off"]]:
		var walls: bool = row[0]
		WorldBrunt.cfg()["reachBH"] = row[1]
		var S := _mk(walls)
		var up0: int = S.buildings.filter(func(o): return o.alive).size()
		var body: Array = WorldLanes.body()
		var xs: Array = []
		for i in range(S.buildings.size()):
			var b = S.buildings[i]
			if b.alive and WorldBrunt.isHouse(b) and _front(b):
				if xs.all(func(o): return absf(SimWrap.sdx(o, b.x)) >= 40.0 * 75.0):
					xs.append(b.x)
			if xs.size() >= 24:
				break
		var speeds: Array = [1200.0, 1800.0, 2400.0, 3000.0]
		var n: int = 0
		var atWall: int = 0
		var stopped: int = 0
		var lens: Array = []
		for k in range(xs.size()):
			var f = S.fighters[1]
			var x: float = SimWrap.wrap(float(xs[k]) - 8.0 * 75.0)
			if WorldTerrain.seaAt(S, x):
				continue
			var v: float = speeds[k % speeds.size()]
			_throw(S, f, x, v)
			var last: String = ""
			var run: float = 0.0
			var px: float = x
			for _t in range(900):
				S.out.fx.clear()
				WorldContact.stepFighter(S, f, SimConst.DT)
				S.tick += 1
				run += absf(SimWrap.sdx(px, f.x))
				px = f.x
				for e in S.out.fx:
					if String(e.type) == "building_hit":
						last = String(e.text)
				if f.state != "launched":
					break
			n += 1
			lens.append(run / 75.0)
			if last in ["stop", "bounce", "glance", "embed"]:
				stopped += 1
			for bi in WorldStructures.near(S, f.x, 3.0 * 75.0):
				var o = S.buildings[bi]
				if o.alive and (_onLine(o) or _front(o)) and absf(SimWrap.sdx(f.x, o.x)) - SimBox.halfX(o) <= 3.0 * 75.0:
					atWall += 1
					break
		lens.sort()
		var down: int = up0 - S.buildings.filter(func(o): return o.alive).size()
		print("  town slides, %s: %d slides, %d buildings down, %d end within 3 bh of a wall, %d stopped by a building, median %.1f bh, mean %.1f" % [row[2], n, down, atWall, stopped, lens[lens.size() / 2] if n > 0 else 0.0, lens.reduce(func(a, v): return a + v, 0.0) / maxi(1, n)])
		SimCore.dispose(S)


func _init() -> void:
	control = OS.get_cmdline_user_args().has("--negative-control")
	var reachWas = WorldBrunt.cfg().reachBH
	WorldBrunt.cfg()["reachBH"] = REACH
	var r := _row(true, 0, 2000.0)
	ok(not r.is_empty(), "a house with a clear run up to it")
	if not r.is_empty():
		ok(r.out == "through" and not r.alive and r.past > 0.0, "walls on, a house at 2,000 u/s: it comes down and he slides on (%s, %.0f units past its face, ends %s)" % [r.out, r.past, r.end])
		r = _row(true, 0, 700.0)
		ok(r.out == "stop" and r.alive and r.past < 0.0, "walls on, a house at 700 u/s: he stops at the face and it stands (%s, %.0f units past, hp %.2f)" % [r.out, r.past, r.hp])
		r = _row(false, 0, 2000.0)
		ok(r.out == "", "walls off, the same house at 2,000 u/s: nothing is met, as before (%s)" % r.out)
	r = _row(true, 1, 1200.0)
	if not r.is_empty():
		ok(r.out in ["stop", "bounce", "glance"] and r.alive and r.past < 0.0, "walls on, a low tower at 1,200 u/s: he stops at its face and it stands (%s, hp %.2f)" % [r.out, r.hp])
		r = _row(true, 1, 3000.0)
		ok(r.out == "through" and r.hp < 1.0, "walls on, a low tower at 3,000 u/s: it takes the hit (%s, standing %s, hp %.2f, %.0f units past)" % [r.out, r.alive, r.hp, r.past])
	else:
		print("  (no low tower with a clear run up to it on this planet)")
	WorldBrunt.cfg()["reachBH"] = 0.0
	r = _row(true, 0, 2000.0)
	ok(not r.is_empty() and r.out == "" and r.alive, "reach 0: the same front house is passed in front of, as before (%s)" % r.get("out", "?"))
	WorldBrunt.cfg()["reachBH"] = REACH
	var barred: int = 0
	for id in range(1, 64):
		if WorldSettle.noTarget(id):
			barred = id
			break
	if barred > 0:
		var S := _mk(true)
		var bi: int = _find(S, 0)
		if bi >= 0:
			S.buildings[bi].landmark = barred
			var q: Dictionary = _go(S, bi, 3000.0)
			ok(q.alive and q.hp >= 1.0 and q.out == "" and q.past > 0.0, "a barred landmark behind the line is passed in front of (%s, %.0f units past)" % [q.out, q.past])
		SimCore.dispose(S)
		S = null
		var lined: int = 9
		for pl in [9, 7, 4, 1, 2, 3, 5, 8]:   # a planet with a house standing on the line
			if S != null:
				SimCore.dispose(S)
			lined = pl
			S = _mk(true, pl, 1)
			bi = _find(S, 0, true)
			if bi >= 0:
				break
		ok(bi >= 0, "a house standing on the line (planet %d)" % lined)
		if bi >= 0:
			S.buildings[bi].landmark = barred
			var q: Dictionary = _go(S, bi, 3000.0)
			ok(q.alive and q.hp >= 1.0 and q.past < 0.0 and q.end == "wall" and q.out == "", "a barred landmark on the line at 3,000 u/s stops him as any wall does and takes nothing: no building event (\"%s\", hp %.2f, ends %s)" % [q.out, q.hp, q.end])
		SimCore.dispose(S)
		_neighbours(barred)
	_caught()
	_towns()
	WorldBrunt.cfg()["reachBH"] = reachWas
	print("SLIDE WALLS: %d check(s) failed" % bad)
	end_check(0 if bad == 0 else 1)
