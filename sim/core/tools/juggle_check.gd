extends SceneTree
## The pack's juggle, the core's side (sim/core/juggle.gd; docs/architecture/juggle.md; Game Design's rulings-2026-12-20.md
## section 2): godot --headless --path . --script res://sim/core/tools/juggle_check.gd
## Pile-On with the juggle and the flight slots on (the setup's "juggle" and "hordeFlight", whatever the data says):
## - the slots: four flight slots a seat with the juggle on, two without (13 bodies and 9)
## - a body stepped by SimJuggle alone (the director's side is Encounter's): a send flies its arc and lands where the arc lands;
##   a short send hangs hangTicks, a tiny one no slower than paceFloor; a long one keeps real pace; it lies still once down
## - the bounce: the first landing hops the send's length along its way, the next lies; a hop's own length
## - a face below the line rebounds mirrored at reboundKeep, the third in a row is a plain stop; at or above the line a plain
##   stop; down onto a roof it lands on the roof; ground sloped minSlope or more rebounds it (when the world has such ground)
## - the slam: straight down at slam.speed from any height, a crater dug, then it lies (SLAMMED)
## - a refused send: a seat, an away body, the juggle off
## - with the director running and the check's own sends, catches, hops and slams through a whole match: two runs give one
##   hash, a rollback mid-juggle replays the same ticks, the live state shares no arrays; with the juggle off by the setup it
##   is the data's off
## --negative-control takes the hang away (every arc at real pace), and the checks have to see it.

var fails: int = 0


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


## Flat dry ground on the line: within 3 units 200 either way, and no roof over it at depth 0 (x), or -1. (No building stands on
## the line on these worlds: they keep to the lanes either side.)
func _flat(S: SimState, from: float) -> float:
	for c in range(0, SimConst.NC, 7):
		var x: float = SimWrap.wrap(from + float(c) * SimConst.COL)
		var g: float = WorldTerrain.groundY(S, x, 0.0)
		var flat: bool = WorldWater.surfaceAt(S, x) <= g
		for d in [-200.0, -100.0, 100.0, 200.0]:
			var xd: float = SimWrap.wrap(x + d)
			flat = flat and absf(WorldTerrain.groundY(S, xd, 0.0) - g) < 3.0 and String(WorldStructures.standingAt(S, xd, g + 2000.0, 0.0).kind) == "ground"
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
	ok(absf(float(t) - hang) <= 2.0, "a short send hangs hangTicks (%d against %d)" % [t, int(hang)])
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
	ok(absf(SimWrap.sdx(h0, f.x) - 37.5) < 6.0, "... 0.5 bh along its way (%.1f)" % SimWrap.sdx(h0, f.x))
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


func _init() -> void:
	SimInputData.load_and_apply()
	var neg: bool = OS.get_cmdline_user_args().has("--negative-control")
	if neg:
		SimJuggle.blind = 1
	_arcs()
	_walls()
	var a: Array = _match(9, true, 1800, 900)
	var b: Array = _match(9, true, 1800)
	ok(a[0] == b[0], "a match with juggles, twice: one hash")
	print("  match: %d bodies juggled, %d sends by the check" % [a[1], _sent])
	ok(int(a[1]) > 0, "... bodies were juggled")
	var c: Array = _match(9, false, 600)
	var S2 := SimCore.createSim()
	SimCore.newMatch(S2, 9, {"p1": true, "p2": true}, {"horde": true, "intro": false, "hordeFlight": true})
	var hs2: Array = []
	for t in range(600):
		SimCore.step(S2)
		S2.out.fx.clear()
		S2.out.feed.clear()
		if (t + 1) % 60 == 0:
			hs2.append(str(SimHash.stateHash(S2).gameplay))
	ok(c[0] == hs2, "juggle off by the setup is the data's off")
	if neg:
		print("juggle_check negative control %s: no hang made %d checks fail" % ["PASS" if fails > 0 else "FAIL", fails])
		quit(0 if fails > 0 else 1)
		return
	print("juggle_check %s" % ("PASS" if fails == 0 else "FAIL"))
	print("JUGGLE CHECK: %d failed" % fails)   # the verdict line (node tools/gate.mjs --verdict)
	quit(1 if fails > 0 else 0)
