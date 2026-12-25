extends SceneTree
## The walls (ADR 0015; sim/core/fighter.gd contactLine, sim/core/swing.gd's stop-short; docs/architecture/walls.md), with the walls on
## and depth off, on field planet 7 (buildings cross the fighters' line unturned):
##   godot --headless --path . --script res://sim/core/tools/walls_check.gd [-- --negative-control]
## - a step into a building's face stops a skin short of it, its speed into the face gone
## - a step up a wall slides up it, past the roof; a step down onto a roof stands on it
## - a body inside walks or flies out any way and it is a wall again once clear; after depth.json wayOut.afterTicks it keeps control while
##   it holds its way out (one turn back), is otherwise walked out, never through a second building or off an edge, and a rush that starts
##   inside is not lifted to the roof
## - a building beside the line isn't met
## - the turn up a wall (wayOver): a flight and a dash go over a house and a tower without stopping; the stick's rows (rest, 40 and
##   over 45 degrees below, away); a charge, a hit and a fall end it with no speed kept; a walk still stops; off, the face stops
## - a swing toward a building beside a kept body is cut at the last clear angle, and refused below the asker's minimum
## - a swing the per-tick backstop stops leaves the swing tick's standing cache off
## - the swing's sweep (SimSwing.clearAngle) tests each building only on the steps that can reach it: over random bodies, pivots, sizes
##   of turn and separations up to the widest the line allows, on two planets and after turns, it gives the whole walk's angle to the bit
## - its work at the widest separation is bounded (a duel, Pile-On's seats and a 2v2, on a medium and a big planet): the whole walk took
##   seconds there (Performance, 2026-12-21)
## - Pile-On with the juggle on: a juggled body sent at a face is moved only by its arc and the juggle's own contact, never left inside
##   a building by its flight body (WorldLanes.body(), as the juggle sweeps it); a juggled body a swing carried into one leaves with
##   its arc, and the arc's next tick doesn't put it back
## --negative-control blinds the line contact (SimFighter.wallsBlind: it meets nothing) and takes the sweep's reach away
## (SimSwing.sweepBlind), and the checks have to see each.
## Ends on the verdict line "WALLS CHECK: N failed".

var fails: int = 0
const P7: Dictionary = {"intro": false, "horde": false, "planet": 7, "touch": 1, "planetGen": 3, "walls": true, "wayOver": false, "depth": false}   # (the turn's rows set wayOver themselves)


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


## A building across the line at depth 0, at least 300 tall, with open air 400 before its left face at a body's height over its base
## (both: and 100 past its right face).
func _site(S: SimState, both: bool = false) -> Array:
	for i in range(S.buildings.size()):
		var b = S.buildings[i]
		if not b.alive or WorldStructures.curH(b) < 300.0 or not SimBox.span(b, 0.0, SimDepth.rx, SimDepth.rz):
			continue
		var lo: float = SimBox.lo
		var hi: float = SimBox.hi
		var y: float = WorldStructures.baseY(S, b) + 20.0
		var clear: bool = true
		for s in [40.0, 200.0, 400.0]:
			if _inside(S, SimWrap.wrap(b.x + lo - s), y):
				clear = false
		for s in ([1.0, 40.0, 100.0] if both else []):
			if _inside(S, SimWrap.wrap(b.x + hi + s), y):
				clear = false
		if clear:
			return [i, lo, hi]
	return []


## A free body at (x, y) as one knocked there would come to (wallIn -1: if that is inside a building, it walks out).
func _free(f, x: float, y: float) -> void:
	SimFighter.wallsForget(f)
	f.wallIn = -1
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


## A closing rush's climb (DirWalls._over): past the rush's end the line down holds the end's height, and a rush that begins just short of a
## face climbs cap a tick at most, is never inside the house while it climbs, and arrives where it was going.
func _climb(S: SimState, site: Array, cap: float) -> void:
	var walls = load("res://sim/director/walls.gd")
	var b = S.buildings[int(site[0])]
	var lo: float = float(site[1])
	var hi: float = float(site[2])
	var base: float = WorldStructures.baseY(S, b)
	var x1: float = SimWrap.wrap(b.x + hi + 20.0)
	var y1: float = _top(S, b) + 300.0
	var h: float = walls.need(S, SimWrap.wrap(b.x + lo - 300.0), base + 20.0, x1, y1, SimWrap.wrap(x1 + 60.0), 0.0)
	ok(h <= y1 + 0.001, "a body past its rush's end is not lifted above the end's height (%.0f against %.0f)" % [h, y1])
	var f = S.fighters[0]
	_free(f, b.x + lo - SimDepth.SKIN - 8.0, base + 20.0)
	var r := SimState.Rush.new()
	r.px = SimWrap.wrap(b.x + hi + 200.0)
	r.py = base + 20.0
	r.end = S.T + 30.0 * SimConst.DT
	f.rush = r
	var most: float = 0.0
	var within: int = 0
	var high: float = -INF
	for t in range(40):
		var y0: float = f.y
		SimFighter.stepRush(S, f, SimConst.DT)
		if f.rush == null:
			break
		walls._over(S, f)
		S.T += SimConst.DT
		most = maxf(most, f.y - y0)
		high = maxf(high, f.y)
		if _inside(S, f.x, f.y):
			within += 1
	ok(cap > 0.0 and most <= cap + 0.001, "a rush from just short of a face climbs %.0f a tick at most (%.0f)" % [cap, most])
	ok(within == 0 and high >= _top(S, b) - 0.02, "it is never inside the house while it climbs, and goes over it (%d ticks inside, %.0f of the roof's %.0f)" % [within, high, _top(S, b)])
	ok(f.rush == null and absf(SimWrap.sdx(r.px, f.x)) < 0.001, "and arrives where it was going (%.2f off)" % absf(SimWrap.sdx(r.px, f.x)))


## The inside rows, on the first planet with a building across the line that has open air either side.
func _inside_on() -> void:
	for planet in [7, 12, 4, 3, 9, 21]:
		var su: Dictionary = P7.duplicate()
		su["planet"] = planet
		var S := _new(su)
		var open: Array = _site(S, true)
		if open.is_empty():
			SimCore.dispose(S)
			continue
		print("  the inside rows: planet %d, building %d, %.0f tall" % [planet, int(open[0]), WorldStructures.curH(S.buildings[int(open[0])])])
		_inside_rows(S, open)
		SimCore.dispose(S)
		return
	ok(false, "a building across the line with open air either side")


## One tick of the line contact for a body that would move (dx, dy) of its own with the stick at (mx, my).
func _tick(S: SimState, f, mx: float, my: float, dx: float, dy: float) -> void:
	f.input.mx = mx
	f.input.my = my
	var x0: float = f.x
	var y0: float = f.y
	f.x = SimWrap.wrap(f.x + dx)
	f.y += dy
	SimFighter.contactLine(S, f, x0, y0)


## Ticks until the body is clear of every building, stick and own motion from say(t) -> [mx, my, dx, dy]; -1 if it never is.
func _until_out(S: SimState, f, limit: int, say: Callable) -> int:
	for t in range(limit):
		var v: Array = say.call(t)
		_tick(S, f, float(v[0]), float(v[1]), float(v[2]), float(v[3]))
		if not _inside(S, f.x, f.y):
			return t + 1
	return -1


## The way out of a building (SimFighter.wayOut): walk or fly through from inside, solid once clear, the walk-out after
## wayOut.afterTicks, control while the way is held, one turn, never through a second building or off an edge.
func _inside_rows(S: SimState, site: Array) -> void:
	var b = S.buildings[int(site[0])]
	var lo: float = float(site[1])
	var hi: float = float(site[2])
	var base: float = WorldStructures.baseY(S, b)
	var f = S.fighters[0]
	var mid: float = SimWrap.wrap(b.x + (lo + hi) * 0.5)
	var quarter: float = SimWrap.wrap(b.x + lo + (hi - lo) * 0.25)
	var y: float = base + 20.0
	var step: float = SimDepth.outSpeed * SimConst.DT
	var after: int = SimDepth.outAfter
	var bound: int = after + int(ceil(3.0 * (hi - lo) / step)) + 120
	# from inside he walks through it, and it is a wall again once he is clear
	_free(f, mid, y)
	_tick(S, f, 1.0, 0.0, 8.0, 0.0)
	ok(absf(SimWrap.sdx(mid, f.x) - 8.0) < 1.0e-6 and f.wallIn == 2, "a body inside a building moves as it likes (%.3f of 8 along, marked and counted %d)" % [SimWrap.sdx(mid, f.x), f.wallIn])
	_free(f, b.x + lo + 5.0, y)
	_tick(S, f, -1.0, 0.0, -40.0, 0.0)
	var clear: bool = not _inside(S, f.x, f.y) and f.wallIn == 0
	_tick(S, f, 1.0, 0.0, 60.0, 0.0)
	var off: float = absf(SimWrap.sdx(SimWrap.wrap(b.x + lo - SimDepth.SKIN), f.x))
	ok(clear and off < 0.02, "once clear of it, it is a wall again (clear %s, %.3f off the face)" % [clear, off])
	# the grace, then the walk-out
	_free(f, quarter, y)
	for t in range(after):
		_tick(S, f, 0.0, 0.0, 0.0, 0.0)
	var held0: bool = absf(SimWrap.sdx(quarter, f.x)) < 1.0e-9 and f.y == y
	_tick(S, f, 0.0, 0.0, 0.0, 0.0)
	var gone: float = absf(SimWrap.sdx(quarter, f.x)) + (f.y - y)
	ok(held0 and absf(gone - step) < 1.0e-6, "nothing for %d ticks inside, then the walk-out at its pace (still %s, moved %.3f of %.3f)" % [after, held0, gone, step])
	var n: int = _until_out(S, f, bound, func(_t): return [0.0, 0.0, 0.0, 0.0])
	ok(n >= 0, "a body that stands still inside is walked out (in %d more ticks)" % n)
	# holding his way, it is his own motion; creeping, he is topped up to the pace
	_free(f, mid, y)
	f.wallIn = after + 5
	_tick(S, f, -1.0, 0.0, -20.0, 0.0)
	var own: float = -SimWrap.sdx(mid, f.x)
	_free(f, mid, y)
	f.wallIn = after + 5
	_tick(S, f, -1.0, 0.0, -0.2, 0.0)
	var crept: float = -SimWrap.sdx(mid, f.x)
	ok(absf(own - 20.0) < 1.0e-6 and absf(crept - step) < 1.0e-6, "holding his way out he keeps control, and creeping is topped up to the pace (%.3f of 20; %.3f of %.3f)" % [own, crept, step])
	# one turn back is his; a second is not
	_free(f, quarter, y)   # nearer the left face, making for the right one
	f.wallIn = after + 5
	for t in range(3):
		_tick(S, f, 1.0, 0.0, 3.0, 0.0)
	var x1: float = f.x
	_tick(S, f, -1.0, 0.0, -3.0, 0.0)
	var turn1: float = SimWrap.sdx(x1, f.x)
	x1 = f.x
	var y1: float = f.y
	_tick(S, f, 1.0, 0.0, 3.0, 0.0)
	var turn2: float = SimWrap.sdx(x1, f.x)
	ok(absf(turn1 + 3.0) < 1.0e-6 and f.wallTurns == 2 and turn2 <= 0.0, "one turn back is his, a second is the walk-out's (%.3f of -3; then %.3f along and %.3f up of +3 asked, turns %d)" % [turn1, turn2, f.y - y1, f.wallTurns])
	# whoever won't leave still ends outside: wiggling, and pushing down
	_free(f, mid, y)
	n = _until_out(S, f, bound, func(t): return [1.0, 0.0, 3.0, 0.0] if (t / 20) % 2 == 0 else [-1.0, 0.0, -3.0, 0.0])
	ok(n >= 0, "a body wiggling to stay in is walked out (in %d ticks)" % n)
	_free(f, mid, y)
	n = _until_out(S, f, bound, func(_t): return [0.0, -1.0, 0.0, 0.0])   # (the floor holds him: the stick down, no movement)
	ok(n >= 0 and f.y >= y - 0.001, "a body pushing down to stay in is walked out (in %d ticks)" % n)
	# up and out onto the roof
	_free(f, mid, y)
	n = _until_out(S, f, bound + int(ceil(WorldStructures.curH(b) / step)), func(_t): return [0.0, 1.0, 0.0, 0.5])
	ok(n >= 0 and f.y >= _top(S, b) - 0.02, "a body holding up leaves by the roof (in %d ticks, %.2f over it)" % [n, f.y - _top(S, b)])
	# only while he can move
	_free(f, mid, y)
	f.state = "locked"
	_tick(S, f, 0.0, 0.0, 0.0, 0.0)
	var held_in: int = f.wallIn
	f.state = "free"
	f.stunTicks = 5
	for t in range(after + 5):
		_tick(S, f, 0.0, 0.0, 0.0, 0.0)
	f.stunTicks = 0
	ok(held_in == -1 and f.wallIn == 1 and absf(SimWrap.sdx(mid, f.x)) < 1.0e-9, "nothing changes while he is locked, and the count waits while he is stunned (locked %d, stunned %d)" % [held_in, f.wallIn])
	# put inside some other way (no knock): he may walk through, and nothing counts or walks him (DirWalls puts him out)
	_free(f, mid, y)
	f.wallIn = 0
	for t in range(after + 5):
		_tick(S, f, 0.0, 0.0, 0.0, 0.0)
	_tick(S, f, 1.0, 0.0, 8.0, 0.0)
	ok(f.wallIn == 0 and absf(SimWrap.sdx(mid, f.x) - 8.0) < 1.0e-6, "a body put inside without a knock is not counted or walked out by the core (counted %d, moved %.3f of 8)" % [f.wallIn, SimWrap.sdx(mid, f.x)])
	# knocked down inside, through the whole step: he gets up there, walks out with no jump
	var floor_y: float = WorldTerrain.groundY(S, mid) + 1.0
	SimFighter.wallsForget(f)
	_free(f, mid, floor_y)
	f.state = "down"
	f.stateT = 0.0
	f.input.mx = 0.0
	f.input.my = 0.0
	f.input.charge = false
	var jump: float = 0.0
	var up_at: int = -1
	n = -1
	for t in range(bound + 120):
		var x2: float = f.x
		var y2: float = f.y
		SimFighter.stepFighter(S, f, SimConst.DT)
		if t > 0:
			jump = maxf(jump, absf(SimWrap.sdx(x2, f.x)) + absf(f.y - y2))
		if up_at < 0 and f.state == "free":
			up_at = t
		if not _inside(S, f.x, f.y):
			n = t + 1
			break
	ok(up_at >= 0 and n > up_at + after and jump <= step + 1.0, "knocked down inside, he gets up and is walked out with no jump (up at tick %d, out at %d, the longest step %.2f of %.2f)" % [up_at, n, jump, step])
	# a rush that starts inside arcs over nothing
	var walls = load("res://sim/director/walls.gd")
	var h: float = walls.need(S, mid, y, SimWrap.wrap(b.x + lo - 40.0), y, SimWrap.wrap(b.x + lo + 5.0), 0.0)
	ok(h < y, "a rush that starts inside is not lifted to the roof (arc height %.0f at a body at %.0f)" % [h, y])
	# never off an edge: the ground past the left face dug away, a body on the ground just inside it
	var sx: float = SimWrap.wrap(b.x + lo + 20.0)
	_free(f, sx, WorldTerrain.groundY(S, sx) + 1.0)
	var was_in: bool = _inside(S, f.x, f.y)
	var keep: PackedFloat32Array = S.deform.duplicate()
	for k in range(-1, 40):   # the face's own column and the next one too: the ground just past the face falls; where he stands holds
		var col: int = int(floor(SimWrap.wrap(b.x + lo - float(k) * SimConst.COL) / SimConst.COL)) % SimConst.NC
		S.deform[col] -= 600.0
	n = _until_out(S, f, bound, func(_t): return [0.0, 0.0, 0.0, 0.0])
	var past: float = -SimWrap.sdx(SimWrap.wrap(b.x + lo), f.x)
	ok(was_in and n >= 0 and past <= 0.0, "the walk-out takes no body off an edge (inside %s, out in %d ticks, %.1f past the left face)" % [was_in, n, past])
	S.deform = keep
	# a walk-out moves him and no more: a charge goes on through it (the whole step; last, as a power-up can break ground and buildings)
	var power: float = f.power
	_free(f, mid, y)
	f.power = 0.0
	f.ki = 10.0
	f.input.mx = 0.0
	f.input.my = 0.0
	f.input.charge = true
	var charging: bool = true
	n = -1
	for t in range(bound):
		SimFighter.stepFighter(S, f, SimConst.DT)
		charging = charging and f.state == "charging"
		if not _inside(S, f.x, f.y):
			n = t + 1
			break
	ok(n > after and charging and f.ki > 10.0, "a body charging inside is walked out and goes on charging (out in %d ticks, charging %s, ki %.0f from 10)" % [n, charging, f.ki])
	f.input.charge = false
	f.state = "free"
	f.power = power


## Never through a second building: a body inside one with another right past its right face.
func _second() -> void:
	for planet in [7, 12, 4, 3, 9, 21]:
		var su: Dictionary = P7.duplicate()
		su["planet"] = planet
		var S := _new(su)
		for i in range(S.buildings.size()):
			var b = S.buildings[i]
			if not b.alive or WorldStructures.curH(b) < 100.0 or not SimBox.span(b, 0.0, SimDepth.rx, SimDepth.rz):
				continue
			var lo: float = SimBox.lo
			var hi: float = SimBox.hi
			var y: float = WorldStructures.baseY(S, b) + 20.0
			var past: float = SimWrap.wrap(b.x + hi + 1.0)
			var j = SimFighter._lineIn(S, WorldStructures.near(S, past, SimDepth.rx + 400.0), past, y, 0.0)
			if j == null or j == b:
				continue
			var start: float = SimWrap.wrap(b.x + hi - 10.0)
			var ji: int = S.buildings.find(j)
			if SimFighter._lineIn(S, [ji], start, y, 0.0) != null:
				continue   # already in both
			var f = S.fighters[0]
			_free(f, start, y)
			var into: int = 0
			var n: int = -1
			for t in range(1200):
				_tick(S, f, 0.0, 0.0, 0.0, 0.0)
				if SimFighter._lineIn(S, [ji], f.x, f.y, 0.0) != null:
					into += 1
				if not _inside(S, f.x, f.y):
					n = t + 1
					break
			ok(n >= 0 and into == 0, "the walk-out never goes through a second building (planet %d, buildings %d and %d: out in %d ticks, %d inside the second)" % [planet, i, ji, n, into])
			SimCore.dispose(S)
			return
		SimCore.dispose(S)
	ok(false, "a walk-out past a second building: no pair found")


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
	S.meetOn = false   # these rows are the walls' own contact for juggled bodies; with the meet on a send takes from the building the next
	                   # row starts inside (data/fight/meet.json; Orb's state may turn it on: meet_check.gd tests the meeting)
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


## ===================================================================== the swing's sweep
const SWEEP_CASES: int = 120   # the random row (--sweep=N asks for more: the whole walk is what takes the time)
const SWEEP_FAR: int = 4       # ... more, out to the widest, with a small turn (the whole walk is slow there)
const SWEEP_LIMIT: int = 40000   # building tests one clearAngle may ask for, at the widest (measured a few thousand; the whole walk, millions)


## One random swing question: bodies placed round a building and its partner s along the line, a pivot, a turn. [px, deg, way]
func _sweepCase(S: SimState, r: SimRng, far: bool) -> Array:
	var b = null
	while b == null or not b.alive:
		b = S.buildings[int(floor(r.next() * float(S.buildings.size())))]
	var A = S.fighters[0]
	var B = S.fighters[1]
	var half: float = SimConst.HALF
	var sep: float = (8000.0 + r.next() * (half - 8000.0)) if far else 100.0 * pow(80.0, r.next())
	var ay: float = WorldStructures.baseY(S, b) + r.next() * (WorldStructures.curH(b) + 120.0)
	_free(A, b.x + (r.next() - 0.5) * 1200.0, ay)
	var bx: float = SimWrap.wrap(A.x + (sep if r.next() < 0.5 else -sep))
	_free(B, bx, WorldTerrain.groundY(S, bx) + (0.0 if r.next() < 0.5 else r.next() * 900.0))
	var pick: float = r.next()
	var px: float = A.x if pick < 0.3 else (B.x if pick < 0.5 else (SimWrap.wrap(A.x + SimWrap.sdx(A.x, B.x) * 0.5) if pick < 0.8 else SimWrap.wrap(r.next() * SimConst.W)))
	var deg: float = (1.0 + r.next() * 19.0) if far else 1.0 + r.next() * 179.0
	return [px, deg, 1.0 if r.next() < 0.5 else -1.0]


## The narrowed walk against the whole one: [cases, cut short of the ask, differing]
func _sweepRuns(planet: int, n: int, nFar: int) -> Array:
	var su: Dictionary = P7.duplicate()
	su["planet"] = planet
	var S := _new(su)
	var r := SimRng.new(SimRng.deriveSeed(planet, "walls.sweep"))
	var cases: int = 0
	var cut: int = 0
	var bad: int = 0
	for c in range(n + nFar):
		if c % 40 == 39:   # a line that has turned, as a fight's has
			SimSwing._applyTurn(S.frame, SimWrap.wrap(r.next() * SimConst.W), (r.next() - 0.5) * 120.0)
		var q: Array = _sweepCase(S, r, c >= n)
		SimSwing.sweepWhole = true
		var whole: float = SimSwing.clearAngle(S, float(q[0]), float(q[1]), float(q[2]))
		SimSwing.sweepWhole = false
		var got: float = SimSwing.clearAngle(S, float(q[0]), float(q[1]), float(q[2]))
		cases += 1
		if whole < float(q[1]):
			cut += 1
		if got != whole:
			bad += 1
			if bad <= 3:
				print("  differs: planet %d case %d px %.1f deg %.2f way %.0f: %.4f against the whole walk's %.4f" % [planet, c, q[0], q[1], q[2], got, whole])
	SimCore.dispose(S)
	return [cases, cut, bad]


func _sweepSame(neg: bool) -> void:
	var tot: Array = [0, 0, 0]
	var t0: int = Time.get_ticks_msec()
	var many: int = SWEEP_CASES
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sweep="):
			many = maxi(2, int(a.substr(8)))
	for planet in [7, 12]:
		var v: Array = _sweepRuns(planet, many / 2, 0 if neg else SWEEP_FAR / 2)
		for k in range(3):
			tot[k] += v[k]
	if neg:
		ok(int(tot[2]) == 0, "the swing's sweep with its reach taken away must differ from the whole walk (%d of %d differ)" % [tot[2], tot[0]])
		return
	print("  the sweep's random row: %.0f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	ok(int(tot[2]) == 0 and int(tot[1]) >= tot[0] / 5, "the swing's sweep gives the whole walk's angle to the bit (%d of %d cases differ; %d of them cut short)" % [tot[2], tot[0], tot[1]])


## The work at the widest separation: every kept body, both ways, the pivot on a body and midway, half a turn asked.
func _sweepBound() -> void:
	var t1: int = Time.get_ticks_msec()
	var setups: Array = [["a duel", P7, false], ["Pile-On", P7.merged({"horde": true}, true), false], ["the LAN's 2v2 (this fight's pair)", NetLan.SETUP2X.merged({"walls": true, "depth": false, "intro": false, "horde": false}, true), true], ["a duel, big planet", P7.merged({"planetSize": "big"}, true), false]]
	var worst: int = 0
	var said: PackedStringArray = []
	for row in setups:
		var S := SimCore.createSim()
		var ai: Dictionary = {"p1": false, "p2": false, "p3": false, "p4": false} if bool(row[2]) else {"p1": false, "p2": false}
		SimCore.newMatch(S, 4, ai, row[1])
		var x0: float = S.fighters[0].x
		var kept: Array = SimSwing._kept(S)
		for k in range(kept.size()):
			var f = kept[k]
			var x: float = SimWrap.wrap(x0 + (0.0 if k % 2 == 0 else SimConst.HALF - 40.0) + float(k / 2) * 90.0)
			_free(f, x, WorldTerrain.groundY(S, x))
		var mine: int = 0
		var slow: int = 0   # the longest call, for reading only (a busy PC slows it)
		for px in [x0, SimWrap.wrap(x0 + SimConst.HALF * 0.5)]:
			for way in [1.0, -1.0]:
				var t0: int = SimSwing.sweepTests
				var u0: int = Time.get_ticks_usec()
				SimSwing.clearAngle(S, px, 180.0, way)
				slow = maxi(slow, Time.get_ticks_usec() - u0)
				mine = maxi(mine, SimSwing.sweepTests - t0)
		worst = maxi(worst, mine)
		said.append("%s (%d bodies, %d buildings) %d" % [row[0], kept.size(), S.buildings.size(), mine])
		print("  widest, %s: %d building tests, longest call %.1f ms" % [row[0], mine, slow / 1000.0])
		SimCore.dispose(S)
	print("  the work bound's row: %.0f s" % ((Time.get_ticks_msec() - t1) / 1000.0))
	ok(worst <= SWEEP_LIMIT, "at the widest the line allows one clearAngle asks for at most %d building tests (%s; the bound %d)" % [worst, "; ".join(said), SWEEP_LIMIT])


## ===================================================================== the turn up a wall
## SimFighter.wallTurn (depth.json wayOver), through the whole step. A site: a building minH to maxH tall with open air to its
## left, the ground there under the flight's line and level up to the face, and nothing taller just past it. [the state, the
## building's index, the x where its left face stops a body]
func _turnSite(minH: float, maxH: float) -> Array:
	for planet in [7, 12, 4, 3, 9, 21]:
		var su: Dictionary = P7.duplicate()
		su["planet"] = planet
		su["wayOver"] = true
		var S := _new(su)
		for i in range(S.buildings.size()):
			var b = S.buildings[i]
			var h: float = WorldStructures.curH(b)
			if not b.alive or h < minH or h >= maxH or not SimBox.span(b, 0.0, SimDepth.rx, SimDepth.rz):
				continue
			var face: float = SimWrap.wrap(b.x + SimBox.lo - SimDepth.SKIN)
			var base: float = WorldStructures.baseY(S, b)
			var from: float = SimWrap.wrap(face - 700.0)
			var y: float = base + 100.0
			var high: bool = false
			for back in [700.0, 500.0, 300.0, 120.0]:
				high = high or WorldTerrain.groundY(S, SimWrap.wrap(face - back)) > y - 20.0
			if high or _inside(S, from, y):
				continue
			var g0: float = WorldTerrain.groundY(S, SimWrap.wrap(face - 120.0))   # level up to the face, for the walk's row
			if absf(WorldTerrain.groundY(S, SimWrap.wrap(face - 60.0)) - g0) > 20.0 or absf(WorldTerrain.groundY(S, face) - g0) > 20.0:
				continue
			var past: float = SimWrap.wrap(face + 5.0)
			var first: Dictionary = WorldStructures.sweep(S, WorldStructures.along(S, from, past, SimDepth.rx), from, y, 0.0, past, y, 0.0, SimDepth.rx, SimDepth.ry, SimDepth.rz, true)
			if not first.hit or int(first.b) != i:
				continue
			var clear: bool = true
			for k in range(40):
				if _inside(S, SimWrap.wrap(face + float(k) * 20.0), _top(S, b) + 40.0):
					clear = false
					break
			if clear:
				return [S, i, face]
		SimCore.dispose(S)
	return []


## Player one free and still at (x, y), the rival well past the building, no climb running.
func _ready_at(S: SimState, face: float, x: float, y: float):
	var f = S.fighters[0]
	var o = S.fighters[1]
	var ox: float = SimWrap.wrap(face + 900.0)
	_free(o, ox, WorldTerrain.groundY(S, ox) + 1.0)
	SimFighter.wallTurnForget(f)
	_free(f, x, y)
	f.stunTicks = 0
	_stick(f, 0.0, 0.0, false)
	return f


func _stick(f, mx: float, my: float, dash: bool) -> void:
	f.input.mx = mx
	f.input.my = my
	f.input.dash = dash
	f.input.charge = false


func _step(S: SimState, f) -> void:
	SimFighter.stepFighter(S, f, SimConst.DT)


func _told(S: SimState) -> int:
	var n: int = 0
	for e in S.out.fx:
		if e.type == "wall_meet" and int(e.actor) == 0:
			n += 1
	return n


func _turnOver(S: SimState, site: Array, what: String, dash: bool) -> void:
	var b = S.buildings[int(site[1])]
	var face: float = float(site[2])
	var top: float = _top(S, b)
	var f = _ready_at(S, face, face - 500.0, WorldStructures.baseY(S, b) + 100.0)
	_stick(f, 1.0, 0.0, dash)
	S.out.fx.clear()
	var slowest: float = 1.0e9
	var high: float = -1.0e9
	var over: bool = false
	var near: bool = false   # it came to the face, under the roof: the touch that is told
	for t in range(900):
		var x0: float = f.x
		var y0: float = f.y
		_step(S, f)
		high = maxf(high, f.y)
		var gap: float = SimWrap.sdx(f.x, face)
		near = near or (f.y < top - 0.02 and gap >= -0.05 and gap <= SimDepth.overTouch)
		if f.turnDir != 0:
			slowest = minf(slowest, SimDetMath.hypot(SimWrap.sdx(x0, f.x), f.y - y0))
		if SimWrap.sdx(face, f.x) > 60.0 and f.turnDir == 0:
			over = true
			break
	var told: int = _told(S)
	var good: bool = over and slowest > 1.0 and slowest < 1.0e9 and high >= top - 0.02 and high <= top + 2.0 * SimDepth.BH and told == int(near) and (near or what != "a tower") and f.vx > 0.0
	ok(good, "a %s at %s (%.0f tall) goes over it and is never stopped (over %s, slowest tick %.1f, highest %.0f off the roof, touched %s, told %d, vx %.0f)" % ["dash" if dash else "flight", what, WorldStructures.curH(b), over, slowest, high - top, near, told, f.vx])


## A roof cleared short of its face: a dash just under it is over before it gets there, and nothing is told (a thud or
## dust with no touch would be wrong).
func _turnShort(S: SimState, site: Array, what: String) -> void:
	var face: float = float(site[2])
	var top: float = _top(S, S.buildings[int(site[1])])
	var f = _ready_at(S, face, face - 500.0, top - 12.0)
	_stick(f, 1.0, 0.0, true)
	S.out.fx.clear()
	var turned: bool = false
	var clearedAt: float = -1.0e9   # how far short of the face the feet passed the roof
	for t in range(240):
		_step(S, f)
		turned = turned or f.turnDir != 0
		if clearedAt <= -1.0e9 and f.y >= top - 0.02:
			clearedAt = SimWrap.sdx(f.x, face)
		if SimWrap.sdx(face, f.x) > 60.0 and f.turnDir == 0:
			break
	ok(turned and clearedAt > SimDepth.overTouch and _told(S) == 0, "a dash just under the roof of %s clears it short of the face and tells nothing (turned %s, over the roof %.0f short, told %d)" % [what, turned, clearedAt, _told(S)])


## Into a climb, a way up the face: flying at it with the stick toward, until the body is 200 over the building's base.
func _midClimb(S: SimState, site: Array):
	var b = S.buildings[int(site[1])]
	var face: float = float(site[2])
	var base: float = WorldStructures.baseY(S, b)
	var f = _ready_at(S, face, face - 500.0, base + 100.0)
	_stick(f, 1.0, 0.0, false)
	for t in range(400):
		_step(S, f)
		if f.turnDir != 0 and f.y > base + 200.0:
			return f
	return null


## The rows of the stick and of what ends a climb, on a tower.
func _turnStick(S: SimState, site: Array) -> void:
	var b = S.buildings[int(site[1])]
	var face: float = float(site[2])
	var base: float = WorldStructures.baseY(S, b)
	var top: float = _top(S, b)
	var f = _midClimb(S, site)
	if f == null:
		ok(false, "a flight at a tower climbs it (no climb started)")
	else:
		_stick(f, 0.0, 0.0, false)
		var over: bool = false
		for t in range(900):
			_step(S, f)
			if f.y >= top - 0.02 and SimWrap.sdx(face, f.x) > 0.0:
				over = true
				break
		ok(over, "with the stick at rest it still goes up and over (%.0f off the roof, %.0f past the face)" % [f.y - top, SimWrap.sdx(face, f.x)])
		f = _midClimb(S, site)
		_stick(f, 0.766, -0.643, false)   # 40 degrees below level: still up
		var y0: float = f.y
		for t in range(10):
			_step(S, f)
		ok(f.turnDir != 0 and f.y > y0, "a stick 40 degrees below level still climbs (%.0f up in 10 ticks)" % (f.y - y0))
		f = _midClimb(S, site)
		_stick(f, 0.3, -1.0, false)   # steeper than 45: down
		for t in range(900):
			_step(S, f)
			if f.turnDir == 0:
				break
		for t in range(30):
			_step(S, f)
		var above: float = f.y - SimFighter._turnUnder(S, f)
		var gap: float = SimWrap.sdx(face, f.x)
		ok(f.turnDir == 0 and above < 2.0 and gap <= 0.05 and gap > -200.0, "a stick steeper than 45 degrees below runs it down to the foot (%.1f over what it stands on, %.1f from the face, turn %d)" % [above, gap, f.turnDir])
		f = _midClimb(S, site)
		_stick(f, -1.0, 0.0, false)
		_step(S, f)
		ok(f.turnDir == 0 and f.vy == 0.0 and f.vx <= 0.0, "a stick away ends it there, no speed kept (turn %d, vx %.0f, vy %.0f)" % [f.turnDir, f.vx, f.vy])
		f = _midClimb(S, site)
		f.input.charge = true
		_step(S, f)
		var atX: float = f.x
		var atY: float = f.y
		for t in range(20):
			_step(S, f)
		ok(f.turnDir == 0 and f.state == "charging" and absf(SimWrap.sdx(atX, f.x)) < 0.001 and absf(f.y - atY) < 0.001 and not _inside(S, f.x, f.y), "a charge begun in the climb holds the body beside the face (turn %d, %s, moved %.2f)" % [f.turnDir, f.state, absf(f.y - atY)])
		f.input.charge = false
		f = _midClimb(S, site)
		_stick(f, 0.0, 0.0, false)
		SimDamage.hurt(S, f, 1.0, S.fighters[1])
		_step(S, f)
		var y1: float = f.y
		for t in range(5):
			_step(S, f)
		ok(f.turnDir == 0 and absf(f.y - y1) < 0.001, "a hit ends it there, no speed kept (turn %d, moved %.2f after)" % [f.turnDir, f.y - y1])
		f = _midClimb(S, site)
		_stick(f, 0.0, 0.0, false)
		b.alive = false
		_step(S, f)
		ok(f.turnDir == 0 and f.vx == 0.0 and f.vy == 0.0, "the building falling ends it there (turn %d, vx %.0f, vy %.0f)" % [f.turnDir, f.vx, f.vy])
		b.alive = true
	# a walk still stops
	var from: float = SimWrap.wrap(face - 120.0)
	f = _ready_at(S, face, from, WorldTerrain.groundY(S, from))
	_stick(f, 1.0, 0.0, false)
	var turned: bool = false
	for t in range(240):
		_step(S, f)
		turned = turned or f.turnDir != 0
	ok(not turned and SimWrap.sdx(face, f.x) <= 0.05 and f.y < base + 100.0, "a walk into it still stops (turned %s, %.2f from the face, %.0f over its base)" % [turned, SimWrap.sdx(face, f.x), f.y - base])
	# a rival in front of the wall: no climb while the rival is ahead
	var y: float = base + 100.0
	f = _ready_at(S, face, face - 600.0, y)
	var o = S.fighters[1]
	_free(o, face - 80.0, y)
	_stick(f, 1.0, 0.0, true)
	var near: bool = false
	var early: bool = false
	for t in range(240):
		var ahead: float = SimWrap.sdx(f.x, o.x)
		if ahead <= SimDepth.rx:
			break
		_step(S, f)
		near = near or SimWrap.sdx(f.x, o.x) < 200.0
		early = early or (f.turnDir != 0 and SimWrap.sdx(f.x, o.x) > SimDepth.rx)
	ok(near and not early, "a dash at a rival in front of a wall doesn't climb over the rival (near %s, turned early %s)" % [near, early])
	# a computer body is its director's to climb: no turn
	f = _ready_at(S, face, face - 500.0, y)
	f.ai = SimState.AiState.new()
	_stick(f, 1.0, 0.0, false)
	var took: bool = false
	for t in range(240):
		_step(S, f)
		took = took or f.turnDir != 0
	f.ai = null
	ok(not took and absf(SimWrap.sdx(face, f.x)) < 0.05, "the computer's body is left to its director's climb (turned %s, %.3f from the face)" % [took, SimWrap.sdx(face, f.x)])
	# the switch off: the walls as they were
	S.wayOverOn = false
	f = _ready_at(S, face, face - 500.0, y)
	_stick(f, 1.0, 0.0, false)
	for t in range(240):
		_step(S, f)
	ok(f.turnDir == 0 and absf(SimWrap.sdx(face, f.x)) < 0.05 and absf(f.y - y) < 1.0, "with wayOver off the flight stops at the face (%.3f from it)" % SimWrap.sdx(face, f.x))
	S.wayOverOn = true


func _turn() -> void:
	for row in [["a house", 180.0, 350.0], ["a tower", 400.0, 100000.0]]:
		var site: Array = _turnSite(float(row[1]), float(row[2]))
		if site.is_empty():
			ok(false, "the turn: no site for %s" % row[0])
			continue
		var S: SimState = site[0]
		print("  the turn's rows: %s, building %d, %.0f tall" % [row[0], int(site[1]), WorldStructures.curH(S.buildings[int(site[1])])])
		for dash in [false, true]:
			_turnOver(S, site, str(row[0]), dash)
		_turnShort(S, site, str(row[0]))
		if str(row[0]) == "a tower":
			_turnStick(S, site)
		SimCore.dispose(S)


func _init() -> void:
	SimInputData.load_and_apply()
	var neg: bool = OS.get_cmdline_user_args().has("--negative-control")
	if neg:
		SimFighter.wallsBlind = 1
		SimFighter.turnBlind = 1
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
	var climbRows: int = fails
	var walls = load("res://sim/director/walls.gd")
	var capWas = walls.cfg().get("riseBh", 0.0)
	var E := _new(P7)
	var at: Array = _site(E)
	if neg:
		walls.cfg()["riseBh"] = 0.0
	if at.is_empty():
		ok(false, "a building across the line on planet 7 for the climb rows")
	else:
		_climb(E, at, float(capWas) * DirInterrupt.BH)
	walls.cfg()["riseBh"] = capWas
	SimCore.dispose(E)
	climbRows = fails - climbRows
	_inside_on()
	if neg:
		var contact: int = fails - climbRows
		var mark: int = fails
		_turn()
		var turn: int = fails - mark
		mark = fails
		SimSwing.sweepBlind = 1
		_sweepSame(true)
		var sweep: int = fails - mark
		var caught: bool = contact > 0 and turn > 0 and sweep > 0 and climbRows > 0
		print("walls_check negative control %s: the blind contact made %d checks fail, the blind turn %d, the blind sweep %d, the climb at once %d" % ["PASS" if caught else "FAIL", contact, turn, sweep, climbRows])
		quit(0 if caught else 1)
		return
	_turn()
	_second()
	_swing()
	_backstop()
	_juggle()
	_sweepSame(false)
	_sweepBound()
	print("WALLS CHECK: %d failed" % fails)
	quit(1 if fails > 0 else 0)
