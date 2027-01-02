extends SceneTree
## The pack's juggle, the core's side (sim/core/juggle.gd; docs/architecture/juggle.md; Game Design's rulings-2026-12-20.md
## section 2): godot --headless --path . --script res://sim/core/tools/juggle_check.gd
## Pile-On with the juggle and the flight slots on (the setup's "juggle" and "hordeFlight", whatever the data says):
## - the slots: four flight slots a seat with the juggle on, two without (13 bodies and 9)
## - a body stepped by SimJuggle alone (the director's side is Encounter's): a send flies its arc and lands where the arc lands;
##   a short send hangs hangTicks, a tiny one no slower than paceFloor; a long one keeps real pace; it lies still once down
## - the bounce: the first landing hops the send's length along its way, the next lies; a hop's own length
## - a face below the line rebounds mirrored at reboundKeep, the third in a row is a plain stop; at or above the line a plain
##   stop; down onto a roof it lands on the roof; ground sloped minSlope or more rebounds it (when the world has such ground);
##   these are the rule with the projectile meeting off, so they run with it off whatever the data says (meet_check.gd checks it on)
## - the slam: straight down at slam.speed from any height, a crater dug, then it lies (SLAMMED)
## - a refused send: a seat, an away body, the juggle off
## - with the director running and the check's own sends, catches, hops and slams through a whole match: two runs give one
##   hash, a rollback mid-juggle replays the same ticks, the live state shares no arrays; with the juggle off by the setup it
##   is the data's off (where the data has it on, as in Orb's state, the data's switch is set off for that one run)
## - Encounter's slice B find: a body grazing a falling slope with its rebounds spent lands (the 2-unit backstop, and with its forecast passed);
##   a hang whose forecast has passed in the air falls on at real pace; a body another system takes out of the juggle has its phase closed;
##   a rush set on a juggled body is dropped
## - the landing forecast's short list of buildings (juggle.gd _under): at every step it gives the surface that testing every
##   building near gives, to the bit, so the forecast is the same: a body's width in from each end of a roof, over the seam, a
##   launch that crosses depth, a long flight, the building fallen (before the send and in flight), many flights over the check's
##   world and a town planet, and every forecast of the matches below
## --negative-control takes the hang away (every arc at real pace) and leaves the building under each forecast row off the short
## list, and the checks have to see both.

var fails: int = 0
var _neg: bool = false
var _rnd: int = 0


func ok(c: bool, what: String) -> void:
	if not c:
		fails += 1
		print("FAIL  " + what)


func _new(seed: int, jug: bool, ai: bool = false) -> SimState:
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed, {"p1": ai, "p2": true}, {"horde": true, "intro": false, "hordeFlight": true, "juggle": jug})
	return S


## A place's body made ready for the core alone: in the fight, a fodder, at (x, y, z), still.
func _body(S: SimState, x: float, y: float, z: float = 0.0):
	var f = S.fighters[2]
	f.out = false
	f.hd.kind = 1
	f.x = SimWrap.wrap(x)
	f.y = y
	f.z = z
	f.vx = 0.0
	f.vy = 0.0
	f.rush = null
	f.state = "free"
	return f


## Steps f by the core alone until it lies (GROUND or SLAMMED) or n ticks pass: the ticks it took, -1 for never.
func _fly(S: SimState, f, n: int) -> int:
	for t in range(n):
		SimJuggle.step(S, f, SimConst.DT)
		if f.jug.phase == SimJuggle.GROUND or f.jug.phase == SimJuggle.SLAMMED:
			return t + 1
	return -1


## Flat dry ground on the line: within 1 unit every 25 for 300 either way, dry, and no roof over it at depth 0 (x), or -1. (No building
## stands on the line on these worlds: they keep to the lanes either side.) Every 25, so a heap, a plinth or a rise between samples
## can't hide in it; the rows' landings then differ from the arc's only by LAND_EPS.
func _flat(S: SimState, from: float) -> float:
	for c in range(0, SimConst.NC, 7):
		var x: float = SimWrap.wrap(from + float(c) * SimConst.COL)
		var g: float = WorldTerrain.groundY(S, x, 0.0)
		var flat: bool = WorldWater.surfaceAt(S, x) <= g
		for k in range(-12, 13):
			var d: float = float(k) * 25.0
			if not flat:
				break
			var xd: float = SimWrap.wrap(x + d)
			flat = flat and absf(WorldTerrain.groundY(S, xd, 0.0) - g) < 1.0 and WorldWater.surfaceAt(S, xd) <= g and String(WorldStructures.standingAt(S, xd, g + 2000.0, 0.0).kind) == "ground"
		if flat:
			return x
	return -1.0


func _arcs() -> void:
	var S := _new(5, true)
	ok(S.jugOn and SimHorde.flights(S) == 8 and S.fighters.size() == 13, "juggle on: 4 flight slots a seat, 13 bodies (%d, %d)" % [SimHorde.flights(S), S.fighters.size()])
	var S0 := _new(5, false)
	ok(not S0.jugOn and SimHorde.flights(S0) == 4 and S0.fighters.size() == 9, "juggle off: 2 a seat, 9 bodies (%d, %d)" % [SimHorde.flights(S0), S0.fighters.size()])
	ok(not SimJuggle.send(S0, S0.fighters[2], 100.0, 100.0), "juggle off: a send is refused")
	ok(not SimJuggle.send(S, S.fighters[0], 100.0, 100.0), "a seat is never juggled")
	var x: float = _flat(S, S.fighters[0].x)
	ok(x >= 0.0, "a flat stretch to fly over")
	if x < 0.0:
		return
	var g: float = WorldTerrain.groundY(S, x, 0.0)
	var hang: float = SimJuggle.num("hangTicks", 40.0)
	var gr: float = SimJuggle.G_BASE * SimJuggle.num("hangGrav", 0.6)
	# a short send: real flight 2 vy / g, slowed to the hang
	var f = _body(S, x, g)
	ok(SimJuggle.send(S, f, 300.0, 100.0), "a place's body is sent")
	var real: float = 2.0 * 100.0 / gr * 60.0
	var t: int = _fly(S, f, 400)
	print("  short send: real %.1f ticks, flew %d (forecast %d), pace %.3f" % [real, t, f.jug.left if t < 0 else 0, f.jug.k])
	var early: float = ceil(SimJuggle.LAND_EPS / (100.0 * f.jug.k * SimConst.DT))   # (LAND_EPS: it lands that close above the ground, coming down at 100 a second at its pace)
	ok(float(t) >= hang - early - 1.0 and float(t) <= hang + 2.0, "a short send hangs hangTicks (%d against %d, up to %d early by LAND_EPS)" % [t, int(hang), int(early)])
	ok(absf(SimWrap.sdx(x, f.x) - 300.0 * 2.0 * 100.0 / gr) < 12.0, "... and lands where its arc lands (%.1f along, the arc's %.1f)" % [SimWrap.sdx(x, f.x), 300.0 * 2.0 * 100.0 / gr])
	ok(f.jug.phase == SimJuggle.GROUND and f.jug.lands == 1 and f.state == "juggled", "... and lies there, live (phase %d)" % f.jug.phase)
	var y0: float = f.y
	var x0: float = f.x
	for k in range(30):
		SimJuggle.step(S, f, SimConst.DT)
	ok(f.x == x0 and f.y == y0, "a lying body stays put")
	# a tiny send: no slower than the floor
	f = _body(S, x, g)
	SimJuggle.send(S, f, 0.0, 20.0)
	var realT: float = 2.0 * 20.0 / gr * 60.0
	t = _fly(S, f, 400)
	ok(float(t) <= ceil(realT / SimJuggle.num("paceFloor", 0.25)) + 2.0 and float(t) < hang, "a tiny send hangs no slower than paceFloor (%d ticks, real %.1f)" % [t, realT])
	# a long send keeps real pace
	f = _body(S, x, g)
	SimJuggle.send(S, f, 0.0, 700.0)
	ok(f.jug.k == 1.0, "a long send keeps real pace (%.3f)" % f.jug.k)
	t = _fly(S, f, 600)
	ok(absf(float(t) - 2.0 * 700.0 / gr * 60.0) <= 2.0, "... and lands on time (%d, the arc's %.1f)" % [t, 2.0 * 700.0 / gr * 60.0])
	# the bounce
	f = _body(S, x, g)
	var l0: int = f.jug.lands   # (landings count from a body's first send)
	SimJuggle.send(S, f, 200.0, 150.0, 0.0, {"bounce": 112.5})
	var firstAt: float = -1.0
	for k in range(600):
		SimJuggle.step(S, f, SimConst.DT)
		if firstAt < 0.0 and f.jug.lands == l0 + 1:
			firstAt = f.x
		if f.jug.phase == SimJuggle.GROUND:
			break
	ok(f.jug.lands == l0 + 2 and f.jug.phase == SimJuggle.GROUND, "a send with a bounce: lands, hops, lies (lands %d from %d)" % [f.jug.lands, l0])
	ok(absf(SimWrap.sdx(firstAt, f.x) - 112.5) < 8.0, "... the hop's length along its way (%.1f)" % SimWrap.sdx(firstAt, f.x))
	# a hop
	var h0: float = f.x
	ok(SimJuggle.hop(S, f, 37.5), "a hop from the ground")
	_fly(S, f, 400)
	ok(absf(SimWrap.sdx(h0, f.x) - 37.5) < 9.0, "... 0.5 bh along its way (%.1f; a hop lands up to LAND_EPS short)" % SimWrap.sdx(h0, f.x))
	# the slam from high up
	f = _body(S, x, g + 900.0)
	SimJuggle.send(S, f, 0.0, 0.0)
	var nc: int = S.craters.size()
	var cr: int = int(S.storeN)
	ok(SimJuggle.slam(S, f, S.fighters[0]), "a juggled body is slammed")
	t = _fly(S, f, 200)
	ok(t > 0 and absf(float(t) - 900.0 / SimJuggle._slamSpeed() * 60.0) <= 2.0, "... straight down at slam.speed (%d ticks)" % t)
	ok(f.jug.phase == SimJuggle.SLAMMED and absf(f.x - x) < 0.001, "... and lies where it struck (phase %d)" % f.jug.phase)
	ok(S.craters.size() > nc or int(S.storeN) > cr, "... in a crater it dug")


## A standing building in the index, square, tall, its face to strike: [b, its index] or []. The body is put at its depth (with depth
## off a juggled body's depth stays what it is), since no building stands on the line itself on these worlds.
func _building(S: SimState) -> Array:
	for i in range(S.buildings.size()):
		var b = S.buildings[i]
		if b.alive and SimBox.square(b) and WorldStructures.curH(b) > 200.0 and b.w > 60.0 and not WorldSettle.noTarget(b.landmark) and WorldStructures.along(S, b.x, b.x, 10.0).has(i):
			var clear: bool = true
			for d in [-260.0, -140.0]:
				clear = clear and WorldStructures.blocked(S, SimWrap.wrap(b.x - b.w * 0.5 + d), WorldStructures.baseY(S, b) + 10.0, b.z, 25.0, 40.0, 25.0) < 0
			if clear:
				return [b, i]
	return []


func _walls() -> void:
	var S := _new(5, true)
	S.meetOn = false   # the meet-off rule (a plain stop, the ricochet line): with the meeting on a face is SimMeet's, and a building keeps what
	                   # it takes, so these rows' one building would be weakened row by row (data/fight/meet.json; Orb's state may turn it on)
	var q: Array = _building(S)
	ok(not q.is_empty(), "a building to meet")
	if q.is_empty():
		return
	var b = q[0]
	var base: float = WorldStructures.baseY(S, b)
	var hgt: float = WorldStructures.curH(b)
	var face: float = SimWrap.wrap(b.x - b.w * 0.5)
	# below the line: mirrored at reboundKeep
	var f = _body(S, face - 220.0, base + hgt * 0.35, b.z)
	SimJuggle.send(S, f, 700.0, 250.0)
	var hit: bool = false
	for k in range(120):
		SimJuggle.step(S, f, SimConst.DT)
		if f.jug.rebounds > 0:
			hit = true
			break
	ok(hit and absf(f.jug.vx + 700.0 * SimJuggle.num("reboundKeep", 0.6)) < 1.0, "a face below the line: mirrored at reboundKeep (vx %.1f)" % f.jug.vx)
	ok(SimWrap.sdx(f.x, b.x) > b.w * 0.5, "... from outside the face (%.1f short of the middle)" % SimWrap.sdx(f.x, b.x))
	# the row: the third in a row is a plain stop
	f.jug.rebounds = SimJuggle._ricRow()
	var f2 = f
	f2.x = SimWrap.wrap(face - 220.0)
	f2.y = base + hgt * 0.35
	f2.jug.phase = SimJuggle.AIR
	SimJuggle._arc(S, f2, f2.jug, 700.0, 250.0, 0.0, true)
	for k in range(120):
		SimJuggle.step(S, f2, SimConst.DT)
		if f2.jug.vx == 0.0:
			break
	ok(f2.jug.vx == 0.0 and f2.jug.rebounds == SimJuggle._ricRow(), "past maxInRow: a plain stop at the face (vx %.1f)" % f2.jug.vx)
	t_down(S, f2, "... and it falls to the ground")
	# at or above the line: a plain stop
	f = _body(S, face - 300.0, base + hgt * 0.35, b.z)
	SimJuggle.send(S, f, SimJuggle._ricLine() + 200.0, 150.0)
	for k in range(60):
		SimJuggle.step(S, f, SimConst.DT)
		if f.jug.vx == 0.0:
			break
	ok(f.jug.vx == 0.0 and f.jug.rebounds == SimJuggle._ricRow(), "at or above the line: a plain stop (vx %.1f, rebounds %d)" % [f.jug.vx, f.jug.rebounds])
	# the ground before the face: a steep descent that dips under the ground in the tick it reaches a face (Animation's find, 2026-12-21)
	var rx: float = float(WorldLanes.body()[0])
	var x0: float = SimWrap.wrap(face - rx - 20.0)
	var f3 = _body(S, x0, SimJuggle._surface(S, x0, base + 3000.0, b.z) + 6.0, b.z)
	SimJuggle.send(S, f3, 1500.0, -900.0)
	f3.jug.k = 1.0   # at real pace, so the tick's step reaches the face
	f3.jug.left = 40
	SimJuggle.step(S, f3, SimConst.DT)
	var s3: float = SimJuggle._surface(S, f3.x, f3.y, f3.z)
	ok(f3.y >= s3 - 1.0e-6 and SimWrap.sdx(f3.x, b.x) >= b.w * 0.5, "a body that dips under the ground as it reaches a face lands at the face's foot, never under its floor (%.2f under, phase %d)" % [maxf(0.0, s3 - f3.y), f3.jug.phase])
	# down onto the roof
	f = _body(S, b.x, base + hgt + 150.0, b.z)
	SimJuggle.send(S, f, 0.0, 50.0)
	_fly(S, f, 400)
	ok(f.jug.phase == SimJuggle.GROUND and absf(f.y - (base + hgt)) < 0.5, "down onto a roof: lies on it (%.1f, the roof %.1f)" % [f.y, base + hgt])
	# a slope
	var sx: float = -1.0
	for c in range(SimConst.NC):
		var x: float = float(c) * SimConst.COL
		var s: float = (WorldTerrain.groundY(S, x + SimConst.COL, 0.0) - WorldTerrain.groundY(S, x - SimConst.COL, 0.0)) / (2.0 * SimConst.COL)
		if absf(s) >= SimJuggle._ricTan() * 1.3 and String(WorldStructures.standingAt(S, x, WorldTerrain.groundY(S, x, 0.0) + 2000.0, 0.0).kind) == "ground" and WorldWater.surfaceAt(S, x) <= WorldTerrain.groundY(S, x, 0.0):
			sx = x
			break
	if sx < 0.0:
		print("  (no ground steep enough on this world: the slope's rebound unread)")
	else:
		f = _body(S, sx, WorldTerrain.groundY(S, sx, 0.0) + 60.0)
		SimJuggle.send(S, f, 0.0, -200.0)
		var r: bool = false
		for k in range(60):
			SimJuggle.step(S, f, SimConst.DT)
			if f.jug.rebounds > 0:
				r = true
				break
		ok(r, "ground sloped minSlope or more rebounds a body coming down on it")


func t_down(S: SimState, f, what: String) -> void:
	var t: int = _fly(S, f, 600)
	ok(t > 0 and f.jug.phase == SimJuggle.GROUND, what + " (%d ticks)" % t)


## A flight for the forecast alone: from (x0, y0, z0) at (vx, vy, vz).
func _flight(x0: float, y0: float, z0: float, vx: float, vy: float, vz: float = 0.0) -> SimState.JugState:
	var j := SimState.JugState.new()
	j.x0 = SimWrap.wrap(x0)
	j.y0 = y0
	j.z0 = z0
	j.vx = vx
	j.vy = vy
	j.vz = vz
	j.g = SimJuggle.G_BASE * SimJuggle.num("hangGrav", 0.6)
	return j


## The forecast of a flight that testing every building near gives, and the building it comes down on there (-1 for none).
func _long(S: SimState, j) -> Array:
	SimJuggle.wholeTest = true
	var n: int = SimJuggle._landTicks(S, j)
	SimJuggle.wholeTest = false
	var t: float = float(n) * SimConst.DT
	var st: Dictionary = WorldStructures.standingAt(S, SimWrap.wrap(j.x0 + j.vx * t), j.y0 + j.vy * t - 0.5 * j.g * t * t, j.z0 + j.vz * t)
	return [n, int(st.b)]


## Whether the short list gives the flight what testing every building near gives: the same forecast (n), and the same surface at
## every step to it.
func _same(S: SimState, j, n: int) -> bool:
	if SimJuggle._landTicks(S, j) != n:
		return false
	var under = null
	for m in range(1, n + 1):
		if (m - 1) % SimJuggle.LIST_STEPS == 0:
			under = SimJuggle._under(S, j, m, mini(m + SimJuggle.LIST_STEPS - 1, SimJuggle.MARCH_MAX))
		var t: float = float(m) * SimConst.DT
		var x: float = SimWrap.wrap(j.x0 + j.vx * t)
		var y: float = j.y0 + j.vy * t - 0.5 * j.g * t * t
		var z: float = j.z0 + j.vz * t
		if SimJuggle._surface(S, x, y, z, under) != SimJuggle._surface(S, x, y, z):
			return false
	return true


## Buildings to aim a row at, the tallest first: standing, square to the line, one a body can meet.
func _tall(S: SimState) -> Array:
	var out: Array = []
	for i in range(S.buildings.size()):
		var b = S.buildings[i]
		if b.alive and SimBox.square(b) and WorldStructures.curH(b) > 200.0 and WorldStructures.along(S, b.x, b.x, 10.0).has(i):
			out.append(i)
	out.sort_custom(func(p, q): return WorldStructures.curH(S.buildings[p]) > WorldStructures.curH(S.buildings[q]))
	return out.slice(0, 40)


## One row: the first building that `make` (building, roof height) aims a flight onto, then the short list against every building
## near. In the negative control that building is left off the list. Its index, or -1.
func _row(S: SimState, what: String, make: Callable) -> int:
	for i in _tall(S):
		var b = S.buildings[i]
		var j = make.call(b, WorldStructures.baseY(S, b) + WorldStructures.curH(b))
		var w: Array = _long(S, j)
		if w[1] != i:
			continue
		SimJuggle.listDrop = i if _neg else -1
		ok(_same(S, j, w[0]), "the forecast's short list, %s: the same surface at every step, and the same landing (%d ticks)" % [what, w[0]])
		SimJuggle.listDrop = -1
		return i
	ok(false, "the forecast's short list, %s: no building to come down on" % what)
	return -1


func _rand() -> float:
	_rnd = (_rnd * 1103515245 + 12345) & 0x7fffffff
	return float(_rnd) / 2147483648.0


## Many flights over the buildings a body can meet (the index's), across depth and not: [flights, onto a roof, how many differ].
## Half are gentle drops onto a roof, half anything at all.
func _sweep(S: SimState, n: int) -> Array:
	_rnd = 4711
	var met: Array = []
	for bucket in S.bIdx:
		for i in bucket:
			if S.buildings[i].alive:
				met.append(i)
	var roofs: int = 0
	var bad: int = 0
	for done in range(n):
		var b = S.buildings[met[int(_rand() * float(met.size()))]]
		var top: float = WorldStructures.baseY(S, b) + WorldStructures.curH(b)
		var j
		if done % 2 == 0:
			j = _flight(b.x + (_rand() - 0.5) * b.w * 0.5, top + 2.0 + _rand() * 40.0, b.z + (_rand() - 0.5) * b.d * 0.5,
				(_rand() - 0.5) * 120.0, _rand() * 60.0, 0.0 if done % 3 != 0 else (_rand() - 0.5) * 30.0)
		else:
			j = _flight(b.x + (_rand() - 0.5) * 2400.0, top + _rand() * 600.0 - 100.0, b.z + (_rand() - 0.5) * 600.0,
				(_rand() - 0.5) * 5000.0, _rand() * 1800.0 - 600.0, 0.0 if done % 3 != 0 else (_rand() - 0.5) * 800.0)
		var w: Array = _long(S, j)
		if w[1] >= 0:
			roofs += 1
		if not _same(S, j, w[0]):
			bad += 1
	return [n, roofs, bad]


func _forecast() -> void:
	var S := _new(5, true)
	var half: float = 0.5 * float(WorldLanes.body()[0])
	var i: int = -1
	for end in [["a body's width in from a roof's near end", -1.0], ["a body's width in from a roof's far end", 1.0]]:
		var side: float = end[1]
		i = _row(S, end[0], func(b, top): return _flight(b.x + side * (b.w * 0.5 - half) + side * 50.0, top + 74.0, b.z, -side * 100.0, 0.0))
	# the building fallen, before the send and in flight
	if i >= 0:
		var b = S.buildings[i]
		var top: float = WorldStructures.baseY(S, b) + WorldStructures.curH(b)
		var j = _flight(b.x + 50.0, top + 74.0, b.z, -100.0, 0.0)
		var up: int = _long(S, j)[0]
		b.alive = false
		var down: Array = _long(S, j)
		ok(down[0] > up and _same(S, j, down[0]), "the forecast's short list, the building fallen: the same, and it comes down later (%d ticks against %d)" % [down[0], up])
		b.alive = true
		var f = _body(S, j.x0, j.y0, b.z)
		SimJuggle.send(S, f, -100.0, 0.0)
		for k in range(5):
			SimJuggle.step(S, f, SimConst.DT)
		b.alive = false
		_fly(S, f, 600)
		ok(f.jug.phase == SimJuggle.GROUND and f.y < top - 1.0, "a building that falls with a body on its way to it: the body comes down under where its roof was (%.0f under)" % (top - f.y))
		b.alive = true
	_row(S, "a launch that crosses depth", func(b, top): return _flight(b.x - 75.0, top + 18.0, b.z - 900.0, 100.0, 200.0, 1200.0))
	_row(S, "a long flight, three lists in", func(b, top): return _flight(b.x - 1500.0 * 1.5, top - 225.0, b.z, 1500.0, 600.0))
	# the seam: the building moved to it, the body coming from the far side
	var at: float = 0.0
	var moved: int = -1
	for k in _tall(S):
		var b = S.buildings[k]
		at = b.x
		b.x = 3.0
		WorldStructures.buildIndex(S)
		var j = _flight(b.x - 750.0, WorldStructures.baseY(S, b) + WorldStructures.curH(b) + 74.0, b.z, 1500.0, 0.0)
		var w: Array = _long(S, j)
		if w[1] == k:
			SimJuggle.listDrop = k if _neg else -1
			ok(j.x0 > 3.0 and _same(S, j, w[0]), "the forecast's short list, over the seam: the same surface at every step, and the same landing (%d ticks)" % w[0])
			SimJuggle.listDrop = -1
			moved = k
		b.x = at
		WorldStructures.buildIndex(S)
		if moved >= 0:
			break
	ok(moved >= 0, "the forecast's short list, over the seam: a building to come down on")
	if not _neg:
		var a: Array = _sweep(S, 300)
		ok(a[2] == 0 and a[1] >= 60, "the forecast's short list, %d flights over the check's world, %d onto a roof: %d differ" % a)
		var T := SimCore.createSim()
		SimCore.newMatch(T, 6094669, {"p1": false, "p2": true}, {"horde": true, "intro": false, "hordeFlight": true, "juggle": true, "planet": 4, "planetGen": 3, "planetSize": "big", "redraw": true})
		var t: Array = _sweep(T, 300)
		ok(t[2] == 0 and t[1] >= 60, "the forecast's short list, %d flights over a town planet, %d onto a roof: %d differ" % t)
		print("  forecast sweeps: %d and %d flights, %d and %d onto a roof" % [a[0], t[0], a[1], t[1]])
		SimCore.dispose(T)
	SimCore.dispose(S)


## A whole match with the director running: the check's own sends, hops and slams on the pack, by tick.
func _match(seed: int, jug: bool, ticks: int, snapAt: int = -1) -> Array:
	var S := _new(seed, jug, true)
	var hs: Array = []
	var snap = null
	var tail: Array = []
	for t in range(ticks):
		if jug:
			_meddle(S)
			if t == 894:
				for k in range(SimHorde.seats, S.fighters.size()):   # one in the air at tick 900, where the rollback's snapshot is taken (in every run, so they compare)
					if not S.fighters[k].out and SimJuggle.send(S, S.fighters[k], 300.0, 900.0):
						break
		SimCore.step(S)
		S.out.fx.clear()
		S.out.feed.clear()
		if t == snapAt:
			snap = NetSnapshot.take(S)
			var air: int = 0
			for f in S.fighters:
				if f.state == "juggled" and f.jug.phase == SimJuggle.AIR:
					air += 1
			ok(air > 0, "a body in the air as the snapshot is taken (%d)" % air)
		if snapAt >= 0 and t > snapAt:
			tail.append(str(SimHash.stateHash(S).gameplay))
		if (t + 1) % 60 == 0:
			hs.append(str(SimHash.stateHash(S).gameplay))
	if snap != null:
		NetSnapshot.restore(S, snap)
		var same: bool = true
		for t in range(tail.size()):
			_meddle(S)
			SimCore.step(S)
			S.out.fx.clear()
			S.out.feed.clear()
			same = same and str(SimHash.stateHash(S).gameplay) == tail[t]
		ok(same, "a rollback mid-juggle replays the same %d ticks" % tail.size())
		ok(NetSnapshot.aliasAudit(S).is_empty(), "no shared arrays in the live state")
	var n: int = 0
	for f in S.fighters:
		if f.jug != null:
			n += 1
	return [hs, n]


static var _sent: int = 0
func _meddle(S: SimState) -> void:
	var t: int = S.tick
	for k in range(SimHorde.seats, S.fighters.size()):
		var f = S.fighters[k]
		if f.out:
			continue
		if t % 37 == 0 and (f.jug == null or f.state != "juggled"):
			if SimJuggle.send(S, f, 500.0 if (k + t) % 2 == 0 else -500.0, 600.0, 0.0, {"bounce": 112.5}):
				_sent += 1
			return
		if f.state == "juggled" and f.jug.phase == SimJuggle.AIR and t % 53 == 0:
			SimJuggle.slam(S, f, S.fighters[0])
			return
		if f.state == "juggled" and f.jug.phase == SimJuggle.GROUND and t % 41 == 0:
			SimJuggle.hop(S, f, 37.5)
			return


## Encounter's slice B find (2026-12-20; horde_check T40 in Orb's state): after two hops and both rebounds, a body flew out over ground falling
## faster than its paced arc (k 0.25, its forecast landing long past), 1 to 2 units above it, and didn't land for hundreds of ticks. Rows: a
## body grazing a falling slope with its rebounds spent lands (the 2-unit backstop); a hang whose forecast landing has passed in the air
## falls on at real pace; a body another system takes out of the juggle has its phase closed; a rush set on a juggled body is dropped.
func _guards() -> void:
	var S := _new(5, true)
	var x: float = -1.0
	var way: float = 1.0
	var sl: float = 0.0
	for c in range(SimConst.NC):   # a steady slope: falling 0.8 to 2.5 a unit along all of +-64, dry ground for 200 either way, no roof
		var xx: float = float(c) * SimConst.COL
		var g0: float = WorldTerrain.groundY(S, xx, 0.0)
		var s: float = (WorldTerrain.groundY(S, SimWrap.wrap(xx + 32.0), 0.0) - WorldTerrain.groundY(S, SimWrap.wrap(xx - 32.0), 0.0)) / 64.0
		if absf(s) < 0.8 or absf(s) > 2.5:
			continue
		var steady: bool = String(WorldStructures.standingAt(S, xx, g0 + 2000.0, 0.0).kind) == "ground"
		for d in [-64.0, -32.0, 0.0, 32.0]:
			var a: float = WorldTerrain.groundY(S, SimWrap.wrap(xx + d), 0.0)
			var b: float = WorldTerrain.groundY(S, SimWrap.wrap(xx + d + 32.0), 0.0)
			var sd: float = (b - a) / 32.0
			steady = steady and sd * s > 0.0 and absf(sd) >= 0.8 and absf(sd) <= 2.5
		for d in [-200.0, -100.0, 0.0, 100.0, 200.0]:
			var xd: float = SimWrap.wrap(xx + d)
			steady = steady and WorldWater.surfaceAt(S, xd) <= WorldTerrain.groundY(S, xd, 0.0)
		if steady:
			x = xx
			way = -1.0 if s > 0.0 else 1.0   # down the slope
			sl = absf(s)
			break
	ok(x >= 0.0, "a steady falling slope")
	if x >= 0.0:
		for case in [["the backstop: its hang still on (left 20)", 20, 2], ["Encounter's case: its forecast passed (left 0)", 0, 60]]:
			# at the floor pace, rebounds spent, 1.0 above the ground, flying out over it less steeply than it falls
			var f = _body(S, x, WorldTerrain.groundY(S, x, 0.0) + 1.0)
			SimJuggle.send(S, f, 118.0 * way, -0.5 * sl * 118.0)
			f.jug.rebounds = SimJuggle._ricRow()
			f.jug.k = SimJuggle.num("paceFloor", 0.25)
			f.jug.left = int(case[1])
			var t: int = _fly(S, f, 2000)
			print("  a graze over a falling slope (%.2f down a unit along), %s: lies after %d ticks" % [sl, case[0], t])
			ok(t > 0 and t <= int(case[2]) and f.jug.phase == SimJuggle.GROUND and absf(f.y - SimJuggle._surface(S, f.x, f.y, f.z)) < 0.001, "a body grazing a falling slope, its rebounds spent, lands: %s (%d ticks, at most %d)" % [case[0], t, int(case[2])])
	# a spent hang: a hop's short forecast, then a long way down (as after a rebound off a cliff's edge): real pace once its forecast passes
	var xf: float = _flat(S, S.fighters[0].x)
	if xf >= 0.0:
		var gf: float = WorldTerrain.groundY(S, xf, 0.0)
		var h = _body(S, xf, gf)
		SimJuggle.hop(S, h, 37.5)
		var left0: int = h.jug.left
		h.y = gf + 400.0   # the way down is now long (a rebound keeps the hang's pace, and the cliff's foot is far below)
		SimJuggle._arc(S, h, h.jug, h.jug.vx, h.jug.vy, 0.0, false)
		var gr: float = SimJuggle.G_BASE * SimJuggle.num("hangGrav", 0.6)
		var vy0: float = h.jug.vy
		var real: float = (vy0 + sqrt(vy0 * vy0 + 2.0 * gr * 400.0)) / gr * 60.0   # real ticks to fall the 400
		var t2: int = _fly(S, h, 2000)
		print("  a spent hang: forecast %d ticks at pace %.2f, a fall of %.0f real ticks; lies after %d" % [left0, SimJuggle.num("paceFloor", 0.25) if left0 > 0 else 1.0, real, t2])
		ok(t2 > 0 and float(t2) <= float(left0) + real + 3.0, "a hang whose forecast has passed in the air falls on at real pace (%d ticks, at most %.0f)" % [t2, float(left0) + real + 3.0])
	var g = _body(S, S.fighters[0].x, WorldTerrain.groundY(S, S.fighters[0].x, 0.0) + 300.0)
	SimJuggle.send(S, g, 200.0, 300.0)
	g.state = "free"   # another system takes it out of the juggle (as a planner's launch would)
	SimFighter.stepFighter(S, g, SimConst.DT)
	ok(g.jug.phase == SimJuggle.NONE and g.jug.left == 0, "a body taken out of the juggle has its phase closed (phase %d)" % g.jug.phase)
	var hh = _body(S, S.fighters[0].x, WorldTerrain.groundY(S, S.fighters[0].x, 0.0) + 300.0)
	SimJuggle.send(S, hh, 200.0, 300.0)
	var r := SimState.Rush.new()
	r.px = SimWrap.wrap(hh.x + 900.0)
	r.py = hh.y
	r.end = S.T + 1.0
	hh.rush = r
	SimJuggle.step(S, hh, SimConst.DT)
	ok(hh.rush == null and absf(SimWrap.sdx(hh.jug.x0, hh.x) - hh.jug.vx * hh.jug.tau) < 1.0e-6, "a rush set on a juggled body is dropped, and the arc flies on")
	SimCore.dispose(S)

func _init() -> void:
	SimInputData.load_and_apply()
	WorldPin.oldPlanet()   # the rows stage bodies by hand over ground flat to 1 unit and test the juggle's arc, not the land (the new land had no such stretch): today's planet
	var neg: bool = OS.get_cmdline_user_args().has("--negative-control")
	_neg = neg
	if neg:
		SimJuggle.blind = 1
	_arcs()
	_walls()
	_guards()
	var had: int = fails
	_forecast()
	var listFails: int = fails - had
	SimJuggle.audit = true
	var a: Array = _match(9, true, 1800, 900)
	var b: Array = _match(9, true, 1800)
	SimJuggle.audit = false
	ok(a[0] == b[0], "a match with juggles, twice: one hash")
	print("  match: %d bodies juggled, %d sends by the check" % [a[1], _sent])
	ok(int(a[1]) > 0, "... bodies were juggled")
	ok(SimJuggle.audited > 0 and SimJuggle.auditBad == 0, "... every forecast in them the same as testing every building near (%d compared, %d differ)" % [SimJuggle.audited, SimJuggle.auditBad])
	print("  forecasts compared in the matches: %d, differ %d" % [SimJuggle.audited, SimJuggle.auditBad])
	var c: Array = _match(9, false, 600)
	# The data's off: where the data has the juggle on (Orb's state), its switch and SimHorde's copy (the setup's slot count reads
	# it) are set off for this run and put back after, as horde_check and net/tools/trial.gd set them.
	var jd: Dictionary = SimJuggle.data()
	var dataOn: bool = SimJuggle.enabled()
	var hordeWas: bool = SimHorde.jugOn_
	if dataOn:
		jd["enabled"] = false
		SimHorde.jugOn_ = false
	var S2 := SimCore.createSim()
	SimCore.newMatch(S2, 9, {"p1": true, "p2": true}, {"horde": true, "intro": false, "hordeFlight": true})
	var hs2: Array = []
	for t in range(600):
		SimCore.step(S2)
		S2.out.fx.clear()
		S2.out.feed.clear()
		if (t + 1) % 60 == 0:
			hs2.append(str(SimHash.stateHash(S2).gameplay))
	if dataOn:
		jd["enabled"] = true
		SimHorde.jugOn_ = hordeWas
	ok(c[0] == hs2, "juggle off by the setup is the data's off%s" % (" (the data has it on here: set off for that run)" if dataOn else ""))
	if neg:
		var seen: bool = fails - listFails > 0 and listFails >= 5
		print("juggle_check negative control %s: no hang made %d checks fail, a building left off the forecast's list made %d" % ["PASS" if seen else "FAIL", fails - listFails, listFails])
		quit(0 if seen else 1)
		return
	print("juggle_check %s" % ("PASS" if fails == 0 else "FAIL"))
	print("JUGGLE CHECK: %d failed" % fails)   # the verdict line (node tools/gate.mjs --verdict)
	quit(1 if fails > 0 else 0)
