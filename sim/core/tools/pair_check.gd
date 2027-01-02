extends SceneTree
## The grab's pair (sim/core/pair.gd; docs/architecture/pair.md): taking and letting go, the gap, the stick and the drive, the ground, a wall, a front-row
## house, a slot swap, a rewind, and that off is off. Who takes and what a hit on a wall does is Encounter's. Each row stages two bodies in a Pile-On and
## steps the match; the numbers are the data's.
##   godot --headless --path . --script res://sim/core/tools/pair_check.gd [-- --negative-control | --only=gap,house]
## Ends on the verdict line. --negative-control never closes the gap and passes only if the gap row then misses.

const BH: float = 75.0
const PLAYS: Dictionary = {"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3, "juggle": true, "hordeFlight": true, "power": true, "meet": true, "flee": true, "walls": false, "v2": [true, true], "pair": true}
const FODDER: int = 1
const FAR: int = 1000000

var failed: int = 0
var checks: int = 0
var negative: bool = false
var _bases: Dictionary = {}   # walls on or off -> [state, snapshot]
var i0 := SimIntent.new()     # the holder's pad


func _init() -> void:
	var only: Array = []
	for a in OS.get_cmdline_user_args():
		if a == "--negative-control":
			negative = true
		elif a.begins_with("--only="):
			only = Array(a.substr(7).split(","))
	SimPair._ensure()
	var rows: Array = [["take", _take], ["gap", _gap], ["drive", _drive], ["keep", _keep], ["most", _mostRow], ["skim", _skim], ["dive", _dive], ["wall", _wall], ["house", _house], ["end", _end], ["drop", _dropRow],
		["swap", _swap], ["rewind", _rewind], ["wind", _wind], ["contract", _contract], ["left", _left], ["over", _over], ["steep", _steep]]
	if negative:
		rows = [["gap", _gap]]
		SimPair.blind = 1
	for r in rows:
		if only.is_empty() or only.has(r[0]):
			print("-- " + r[0])
			(r[1] as Callable).call()
	SimPair.blind = 0
	if checks == 0:
		failed = 1
		print("FAIL  no row ran")
	print("      %d checks run" % checks)
	print("PAIR: %d check(s) failed" % failed)   # the verdict tools/gate.mjs reads: nothing after "failed"
	quit(1 if failed > 0 else 0)


func _ok(good: bool, what: String) -> void:
	checks += 1
	print(("ok    " if good else "FAIL  ") + what)
	if not good:
		failed += 1


func _num(key: String) -> float:
	return float(SimPair._d.get(key, 0.0))


## --------------------------------------------------------------------- staging

## A Pile-On with every pack body away and no refill: {S, H (seat 0), E (one reeling enemy, one body height east of him)}, both at rest at (x, their floor + h).
func _scene(walls: bool = false, x: float = NAN, h: float = 0.0, sky: bool = false) -> Dictionary:
	if not _bases.has(walls):
		var B := SimCore.createSim()
		SimCore.newMatch(B, 21, {"p1": false, "p2": false}, PLAYS.merged({"walls": walls}, true))
		for _t in range(40):
			SimCore.step(B, [SimIntent.new(), SimIntent.new(), null, null, null])
		_bases[walls] = [B, NetSnapshot.take(B)]
	var S: SimState = _bases[walls][0]
	NetSnapshot.restore(S, _bases[walls][1])
	i0 = SimIntent.new()
	var R = S.horde
	R.rest = 0
	R.wave = maxi(R.wave, 1)
	R.mix = PackedInt32Array([0, 0, 0])
	R.up = 2
	for k in range(SimHorde.seats, S.fighters.size()):
		if not S.fighters[k].out:
			DirHorde._away(S, k, "check")
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		S.fighters[k].hd.t = S.tick + FAR   # no place refills
	var H = S.fighters[0]
	var at: float = H.x if is_nan(x) else x
	_stand(S, H, at, h, sky)
	_stand(S, S.fighters[1], SimWrap.wrap(at - 40.0 * BH), 0.0, false)
	var k: int = SimHorde.seats
	SimHorde.fresh(S, k, String(SimHorde.packCfg(FODDER).fighter), SimWrap.wrap(at + BH), 0.0)
	var E = S.fighters[k]
	E.out = false
	SimHorde.clearBody(E.hd)
	E.hd.kind = FODDER
	E.hd.worth = 50.0
	E.hd.phase = 5   # reeling: it holds still
	E.hd.t = S.tick + FAR
	S.horde.mark[k] = 0
	_stand(S, E, SimWrap.wrap(at + BH), h, sky)
	if h > 0.0:
		E.y = H.y
	return {"S": S, "H": H, "E": E}


## f at rest at x, h units over the floor there (sky: over the highest ground for 60 body heights each way).
func _stand(S: SimState, f, x: float, h: float, sky: bool) -> void:
	f.x = SimWrap.wrap(x)
	f.z = 0.0
	var fl: float = SimFighter.floorFor(S, f, f.x, 0.0)
	if sky:
		var d: float = -60.0 * BH
		while d <= 60.0 * BH:
			fl = maxf(fl, WorldTerrain.groundY(S, SimWrap.wrap(x + d)))
			d += SimConst.COL
	f.y = fl + h
	f.vx = 0.0
	f.vy = 0.0
	f.rush = null
	f.state = "free"
	f.stunTicks = 0


func _floor(S: SimState, f) -> float:
	return SimFighter.floorFor(S, f, f.x, f.z, f.y)


func _go(S: SimState, ticks: int) -> void:
	for _t in range(ticks):
		S.out.fx.clear()
		SimCore.step(S, [i0, SimIntent.new(), null, null, null])


func _speed(f) -> float:
	return SimDetMath.hypot(f.vx, f.vy)


## A scene high in the air, taken at (vx, vy).
func _flying(vx: float = 430.0, vy: float = 0.0) -> Dictionary:
	var c := _scene(false, NAN, 20.0 * BH, true)
	SimPair.take(c.S, c.H, c.E, vx, vy)
	return c


## A stretch of dry, gentle ground 14 body heights long, from the first seat eastward: its start, or NAN.
func _flat(S: SimState) -> float:
	var x0: float = S.fighters[0].x
	for n in range(0, 2000):
		var x: float = SimWrap.wrap(x0 + 64.0 * n)
		var good: bool = true
		var prev: float = WorldTerrain.groundY(S, x)
		var d: float = 0.0
		while good and d < 14.0 * BH:
			d += SimConst.COL
			var g: float = WorldTerrain.groundY(S, SimWrap.wrap(x + d))
			good = absf(g - prev) < 6.0 and not WorldTerrain.seaAt(S, SimWrap.wrap(x + d))
			prev = g
		if good:
			return x
	return NAN


## --------------------------------------------------------------------- rows

func _take() -> void:
	var c := _scene()
	var S: SimState = c.S
	S.pairOn = false
	_ok(not SimPair.take(S, c.H, c.E, 430.0, 0.0) and c.H.pr == null, "switched off, nobody is taken")
	S.pairOn = true
	c.E.state = "launched"
	_ok(not SimPair.take(S, c.H, c.E, 430.0, 0.0), "a body that isn't on its feet isn't taken")
	c.E.state = "free"
	_ok(not SimPair.take(S, c.H, c.H, 430.0, 0.0), "nobody takes themselves")
	_ok(SimPair.take(S, c.H, c.E, 430.0, 0.0) and SimPair.holding(c.H) and SimPair.held(c.E), "taken")
	_ok(SimPair.partner(S, c.H) == c.E and SimPair.partner(S, c.E) == c.H, "each names the other")
	_ok(not SimPair.take(S, c.H, c.E, 430.0, 0.0) and not SimPair.take(S, S.fighters[1], c.E, 430.0, 0.0), "no second hold on either")
	var from_: float = c.H.x
	i0.charge = true
	_go(S, 12)
	_ok(c.H.state == "free" and c.E.state == "free" and SimWrap.sdx(from_, c.H.x) > 0.0, "the holder stays free, and a held charge button neither stops the pair nor starts a charge (%s)" % c.H.state)


func _gap() -> void:
	var c := _flying()
	var S: SimState = c.S
	var mid: float = SimWrap.wrap(c.H.x + SimWrap.sdx(c.H.x, c.E.x) * 0.5)
	_go(S, 1)
	var now: float = SimWrap.wrap(c.H.x + SimWrap.sdx(c.H.x, c.E.x) * 0.5)
	_ok(absf(SimWrap.sdx(mid, now) - 430.0 * SimConst.DT) < 0.01, "the pair's one point moves at its speed, each moving half (%.3f)" % SimWrap.sdx(mid, now))
	_go(S, int(_num("gapTicks")) - 1)
	var apart: float = SimWrap.sdx(c.H.x, c.E.x)
	var good: bool = absf(apart - _num("gap")) < 0.01 and absf(c.E.y - c.H.y) < 0.01
	_ok(good != negative, "after %d ticks they are %.0f apart and level (%.2f, %.2f)%s" % [int(_num("gapTicks")), _num("gap"), apart, c.E.y - c.H.y, ": unclosed, as the control wants" if negative else ""])
	if negative:
		return
	_ok(c.H.face == 1.0 and c.E.face == -1.0, "they face each other")
	_go(S, 30)
	_ok(absf(SimWrap.sdx(c.H.x, c.E.x) - _num("gap")) < 0.01, "and stay so")


func _drive() -> void:
	var c := _flying(100.0)
	var S: SimState = c.S
	_go(S, 1)
	_ok(absf(c.H.vx - (100.0 + _num("push"))) < 0.01, "the stick at rest pushes the way the holder faces, %.0f a tick (%.0f)" % [_num("push"), c.H.vx])
	_go(S, 20)
	_ok(absf(c.H.vx - _num("drive")) < 0.01 and c.H.vx == c.E.vx, "to the drive and no further, both (%.0f)" % c.H.vx)
	i0.dash = true
	_go(S, 30)
	_ok(absf(c.H.vx - _num("dash")) < 0.01, "with LT, %.0f in 30 ticks (%.0f)" % [_num("dash"), c.H.vx])
	i0.dash = false
	_go(S, 5)
	_ok(absf(c.H.vx - _num("dash")) < 0.01, "LT let go, the pair keeps what it has (%.0f)" % c.H.vx)
	i0.mx = -1.0
	_go(S, 5)
	_ok(absf(c.H.vx - (_num("dash") - 5.0 * _num("push"))) < 0.01, "the stick back takes it down (%.0f)" % c.H.vx)
	i0.mx = 0.0
	i0.my = 1.0
	var y0: float = c.H.y
	_go(S, 10)
	_ok(c.H.vy > 100.0 and c.H.y > y0, "and up is up (%.0f)" % c.H.vy)


func _keep() -> void:
	var c := _flying(1200.0)
	var S: SimState = c.S
	_go(S, 10)
	_ok(absf(c.H.vx - 1200.0) < 0.01, "a pair caught faster than the drive keeps its speed without LT (%.0f)" % c.H.vx)
	i0.mx = -1.0
	_go(S, 4)
	i0.mx = 1.0
	_go(S, 10)
	_ok(absf(c.H.vx - 1200.0) < 0.01, "and the stick takes it back to that, no further (%.0f)" % c.H.vx)


func _mostRow() -> void:
	var c := _flying(30000.0)
	var x0: float = c.H.x
	_go(c.S, 1)
	_ok(absf(_speed(c.H) - _num("mostPerTick") / SimConst.DT) < 1.0 and SimWrap.sdx(x0, c.H.x) <= _num("mostPerTick") + _num("gap"), "no further than %.0f units in a tick (%.0f a second)" % [_num("mostPerTick"), _speed(c.H)])


func _skim() -> void:
	var probe := _scene()
	var at: float = _flat(probe.S)
	_ok(not is_nan(at), "a stretch of gentle ground")
	if is_nan(at):
		return
	var c := _scene(false, at)
	var S: SimState = c.S
	SimPair.take(S, c.H, c.E, 430.0, 0.0)
	_go(S, 6)
	var worst: float = 0.0
	for _t in range(60):
		_go(S, 1)
		var clear: float = minf(c.H.y - _floor(S, c.H), c.E.y - _floor(S, c.E))
		worst = maxf(worst, absf(clear - _num("lift")))
	_ok(worst < 0.5 and c.H.vy == 0.0 and c.H.pr != null and c.H.pr.skim == 1, "caught on the ground, they skim %.1f over it, up and down with it (off by %.2f at most)" % [_num("lift"), worst])
	_ok(absf(c.H.y - c.E.y) < 0.01, "level")
	i0.my = 1.0
	_go(S, 20)
	_ok(c.H.pr.skim == 0 and c.H.y - _floor(S, c.H) > _num("lift") + 20.0, "a stick pushed up takes them off it (%.0f over)" % (c.H.y - _floor(S, c.H)))


func _dive() -> void:
	var probe := _scene()
	var at: float = _flat(probe.S)
	var c := _scene(false, at, 4.0 * BH)
	var S: SimState = c.S
	SimPair.take(S, c.H, c.E, 0.0, -1750.0)
	var was: Array = []
	var n: int = 0
	while n < 30 and SimPair.met(c.H) == SimPair.MET_NONE:
		was = [c.H.x, c.H.y, c.E.x, c.E.y]
		_go(S, 1)
		n += 1
	var v := SimPair.metVelocity(c.H)
	_ok(SimPair.met(c.H) == SimPair.MET_GROUND and v[1] <= -_num("struck"), "a dive at the ground is told (met %d, %.0f down, tick %d)" % [SimPair.met(c.H), -v[1], n])
	_ok(c.H.x == was[0] and c.H.y == was[1] and c.E.x == was[2] and c.E.y == was[3], "and the pair hasn't moved that tick")
	_go(S, 1)
	_ok(SimPair.met(c.H) == SimPair.MET_NONE and c.H.pr != null and c.H.vy == 0.0 and minf(c.H.y - _floor(S, c.H), c.E.y - _floor(S, c.E)) > _num("lift") - 0.5, "held on to, it slides along the ground")
	var d := _scene(false, at, 4.0 * BH)
	SimPair.take(d.S, d.H, d.E, 100.0, -500.0)
	i0.my = -1.0   # held down: the pair turns into the ground, slowly
	var told: int = 0
	for _t in range(60):
		_go(d.S, 1)
		told += 1 if SimPair.met(d.H) != SimPair.MET_NONE else 0
	_ok(told == 0 and d.H.pr.skim == 1 and d.H.vy == 0.0, "coming down slower, it lands into the skim and tells nothing")


## The planet's towns stand behind the fight's line, so for this row one front-row house is brought onto it, after the scene is restored (a restore puts it back).
func _atFace(bi: int, vx: float) -> Dictionary:
	var probe := _scene(true)
	var face: float = WorldBrunt.nearEdge(probe.S.buildings[bi], 1.0, 0.0)
	var c := _scene(true, SimWrap.wrap(face - 400.0), 100.0)
	var b = c.S.buildings[bi]
	if b._h != null and not b._h.bZ.is_empty():   # a swung world keeps each building's depth in the line as it is now beside its own
		b._h.bZ[b._i] = 0.0
	else:
		b.z = 0.0
	c["face"] = face
	SimPair.take(c.S, c.H, c.E, vx, 0.0)
	return c


func _wall() -> void:
	var probe := _scene(true)
	var bi: int = _find(probe.S)
	_ok(bi >= 0, "a house with clear ground before it, brought onto the line")
	if bi < 0:
		return
	var c := _atFace(bi, 1750.0)
	var S: SimState = c.S
	var n: int = 0
	while n < 30 and SimPair.met(c.H) == SimPair.MET_NONE:
		_go(S, 1)
		n += 1
	_ok(SimPair.met(c.H) == SimPair.MET_WALL and SimPair.metVelocity(c.H)[0] >= _num("struck") and SimWrap.sdx(c.E.x, c.face) > 0.0, "driven into it, it is told (met %d, tick %d), the pair short of the face" % [SimPair.met(c.H), n])
	_go(S, 20)
	_ok(SimPair.met(c.H) == SimPair.MET_NONE and SimWrap.sdx(c.E.x, c.face) >= -0.01, "held on to, it stops against the face (%.1f short)" % SimWrap.sdx(c.E.x, c.face))
	var d := _atFace(bi, 430.0)
	var told: int = 0
	for _t in range(90):
		_go(d.S, 1)
		told += 1 if SimPair.met(d.H) != SimPair.MET_NONE else 0
	_ok(told == 0 and SimWrap.sdx(d.E.x, d.face) >= -0.01 and SimWrap.sdx(d.E.x, d.face) < 60.0, "slower, it comes to the face, stays outside and tells nothing (%.1f short)" % SimWrap.sdx(d.E.x, d.face))


func _front(b) -> bool:
	var back: float = -b.z - SimBox.halfZ(b)
	return back > float(WorldLanes.body()[2]) and back <= 3.0 * BH


## A front-row house with no other front or on-line building from 6 body heights before it, on dry ground (juggle_reach_check's), and standing level with the
## line's ground before it (many stand on a rise, and a low pair passes under those): its index, or -1.
func _find(S: SimState) -> int:
	var body: Array = WorldLanes.body()
	for i in range(S.buildings.size()):
		var b = S.buildings[i]
		if not b.alive or WorldBrunt.sizeClass(b) != 0 or WorldSettle.noTarget(b.landmark) or not _front(b):
			continue
		var near: float = WorldBrunt.nearEdge(b, 1.0, 0.0)
		var from_: float = SimWrap.wrap(near - 6.0 * BH)
		var met: Array = WorldStructures.along(S, from_, SimWrap.wrap(near - 1.0), float(body[0])).filter(func(j): return j != i and (_front(S.buildings[j]) or absf(S.buildings[j].z) - SimBox.halfZ(S.buildings[j]) <= float(body[2])))
		var level: bool = true
		for k in range(13):
			level = level and absf(WorldTerrain.groundY(S, SimWrap.wrap(from_ + 0.5 * BH * k)) - WorldStructures.baseY(S, b)) < 60.0
		if met.is_empty() and level and not WorldTerrain.seaAt(S, from_):
			return i
	return -1


func _atHouse(vx: float) -> Dictionary:
	var probe := _scene()
	var bi: int = _find(probe.S)
	if bi < 0:
		return {}
	var near: float = WorldBrunt.nearEdge(probe.S.buildings[bi], 1.0, 0.0)
	var c := _scene(false, SimWrap.wrap(near - 4.0 * BH), 0.5 * BH)
	c["b"] = bi
	c["near"] = near
	SimPair.take(c.S, c.H, c.E, vx, 0.0)
	return c


func _house() -> void:
	var was = WorldBrunt.cfg().reachBH
	WorldBrunt.cfg()["reachBH"] = 3.0   # World's reach to the front row, off in main's data and on in Orb's
	var c := _atHouse(1750.0)
	_ok(not c.is_empty(), "a house of the front row")
	if c.is_empty():
		WorldBrunt.cfg()["reachBH"] = was
		return
	var S: SimState = c.S
	var told: Array = []
	for _t in range(30):
		_go(S, 1)
		if SimPair.met(c.H) == SimPair.MET_HOUSE and c.H.pr.skip == c.b:
			told.append(SimWrap.sdx(c.near, c.E.x))
	_ok(told.size() == 1 and told[0] <= 0.0, "a pair flying past in front tells that house, once, before the held one is past its face (%s)" % str(told))
	_ok(c.H.pr != null and SimWrap.sdx(c.near, c.E.x) > 0.0, "held on to, it flies on past")
	var e := _atHouse(1750.0)
	var n2: int = 0
	while n2 < 30 and SimPair.met(e.H) != SimPair.MET_HOUSE:
		_go(e.S, 1)
		n2 += 1
	var at: float = e.H.x
	_go(e.S, 1)
	_ok(SimPair.met(e.H) != SimPair.MET_HOUSE and SimWrap.sdx(at, e.H.x) > 0.0, "and it moves on the very next tick")
	var d := _atHouse(430.0)
	var n: int = 0
	for _t in range(60):
		_go(d.S, 1)
		n += 1 if SimPair.met(d.H) != SimPair.MET_NONE else 0
	_ok(n == 0, "slower, it passes in front and tells nothing")
	WorldBrunt.cfg()["reachBH"] = was


func _end() -> void:
	var c := _flying(600.0)
	var S: SimState = c.S
	_go(S, 10)
	_ok(SimPair.end(S, c.H) and c.H.pr == null and c.E.pr == null and c.H.vx == c.E.vx and c.H.vx > 599.9, "let go: nobody is held, and both keep the pair's speed (%.0f)" % c.H.vx)
	_ok(not SimPair.end(S, c.H), "letting go twice does nothing")
	var d := _flying(600.0)
	_go(d.S, 10)
	_ok(SimPair.end(d.S, d.H, true) and d.H.vx == 0.0 and d.H.vy == 0.0 and d.E.vx > 599.9, "stopped: the holder rests, the other keeps it")


func _dropRow() -> void:
	for who in ["E", "H"]:
		var c := _flying()
		_go(c.S, 10)
		c[who].state = "down"
		c[who].stateT = 0.0
		_go(c.S, 1)
		_ok(c.H.pr == null and c.E.pr == null, "another system takes %s (down): the hold is over" % ("the held one" if who == "E" else "the holder"))


func _swap() -> void:
	var c := _flying()
	var S: SimState = c.S
	_go(S, 10)
	var k: int = S.fighters.find(c.E)
	SimHorde._swap(S, k, k + 1)
	_ok(SimPair.partner(S, c.H) == c.E and S.fighters.find(c.E) == k + 1, "the held one changes slot (%d to %d) and is still the held one" % [k, k + 1])
	_go(S, 5)
	_ok(c.H.pr != null and absf(SimWrap.sdx(c.H.x, c.E.x) - _num("gap")) < 0.01, "and still held")


func _rewind() -> void:
	var c := _flying()
	var S: SimState = c.S
	_go(S, 3)
	var mark = NetSnapshot.take(S)
	i0.dash = true
	i0.my = -0.5
	_go(S, 40)
	var a: String = SimHash.stateHash(S).gameplay
	NetSnapshot.restore(S, mark)
	_go(S, 40)
	_ok(a == SimHash.stateHash(S).gameplay and SimPair.holding(S.fighters[0]), "a rewind to the middle of a hold replays to the same state")
	var h0: String = SimHash.stateHash(S).gameplay
	S.fighters[0].pr.keep += 1.0
	_ok(SimHash.stateHash(S).gameplay != h0, "and the hold is in the hash")


func _wind() -> void:
	var c := _flying()
	var S: SimState = c.S
	_ok(S.fleeOn and c.H.fle != null, "the flee rules are on")
	if c.H.fle == null:
		return
	var w: float = c.H.fle.wind
	i0.dash = true
	i0.mx = 1.0
	_go(S, 40)
	_ok(c.H.fle.wind >= w, "a carry at full stick with LT costs no wind (%.1f to %.1f)" % [w, c.H.fle.wind])


## Encounter's contract (docs/director/pending/open-hand-1/README.md): both stay free, both carry the pair's speed, letting go leaves both clear with it
## still on them, and all the pair remembers is in the hash.
func _contract() -> void:
	var probe := _scene()
	var at: float = _flat(probe.S)
	for where in ["air", "ground"]:
		var c := _flying(700.0) if where == "air" else _scene(false, at)
		var S: SimState = c.S
		if where == "ground":
			SimPair.take(S, c.H, c.E, 700.0, 0.0)
		i0.dash = true
		var free: bool = true
		var same: bool = true
		var clear: bool = true
		for _t in range(90):
			_go(S, 1)
			free = free and c.H.state == "free" and c.E.state == "free" and SimPair.holding(c.H) and SimPair.partner(S, c.H) == c.E
			same = same and c.H.vx == c.E.vx and c.H.vy == c.E.vy
			clear = clear and c.H.y >= WorldTerrain.groundY(S, c.H.x) - 0.01 and c.E.y >= WorldTerrain.groundY(S, c.E.x) - 0.01   # (over water it rises out at a free fighter's rate)
		_ok(free, "%s: for 90 ticks with LT, both stay free and held" % where)
		_ok(same and _speed(c.H) > 0.0, "%s: both carry the pair's speed on every tick (%.0f, %.0f)" % [where, c.H.vx, c.H.vy])
		_ok(clear, "%s: and neither is ever under the ground" % where)
		var vx: float = c.H.vx
		var vy: float = c.H.vy
		_ok(SimPair.end(S, c.H) and c.H.vx == vx and c.H.vy == vy and c.E.vx == vx and c.E.vy == vy and c.H.pr == null and c.E.pr == null, "%s: let go, the speed is still on both" % where)
	var missing: Array = []
	for p in SimState.PairState.new().get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and not SimPair.HASHED.has(p.name):
			missing.append(p.name)
	_ok(missing.is_empty(), "everything the pair keeps is hashed (%s)" % ("%d numbers" % SimPair.HASHED.size() if missing.is_empty() else str(missing)))


## A body left behind by a hit that landed after the director's tick flies its own way on the very next tick, not one later.
func _left() -> void:
	for who in ["E", "H"]:
		var c := _flying()
		_go(c.S, 10)
		var other = c.H if who == "E" else c.E
		c[who].state = "down"
		c[who].stateT = 0.0
		var x0: float = other.x
		var v0: float = other.vx
		_go(c.S, 1)
		_ok(other.pr == null and other.x != x0 and other.vx < v0, "%s flies on its own the same tick the other is knocked down (%.0f to %.0f)" % ["the holder" if who == "E" else "the held one", v0, other.vx])


func _over() -> void:
	var c := _flying()
	_go(c.S, 5)
	c.S.horde.over = 1
	_go(c.S, 1)
	_ok(c.H.pr == null and c.E.pr == null, "the Pile-On's run over, nobody is left holding")
	_ok(not SimPair.take(c.S, c.H, c.E, 430.0, 0.0), "and nobody is taken after it")


## The nearest stretch eastward that climbs steeply (over 35 degrees for five columns, dry): its foot, or NAN.
func _climb(S: SimState) -> float:
	var x0: float = S.fighters[0].x
	var n: int = int(SimConst.W / SimConst.COL)
	for k in range(8, n):
		var x: float = SimWrap.wrap(x0 + SimConst.COL * k)
		var good: bool = true
		for j in range(5):
			var a: float = SimWrap.wrap(x + SimConst.COL * j)
			good = good and (WorldTerrain.groundY(S, SimWrap.wrap(a + SimConst.COL)) - WorldTerrain.groundY(S, a)) / SimConst.COL > 0.7 and not WorldTerrain.seaAt(S, a)
		if good:
			return x
	return NAN


func _steep() -> void:
	var probe := _scene()
	var at: float = _climb(probe.S)
	_ok(not is_nan(at), "a steep climb somewhere in this world")
	if is_nan(at):
		return
	var c := _scene(false, SimWrap.wrap(at - 200.0))
	var S: SimState = c.S
	SimPair.take(S, c.H, c.E, 1750.0, 0.0)
	i0.dash = true
	var told: Array = []
	var still: int = 0
	var x0: float = c.H.x
	for t in range(40):
		var was: float = c.H.x
		_go(S, 1)
		if c.H.pr == null:
			break
		if SimPair.met(c.H) == SimPair.MET_GROUND:
			told.append(t)
		still += 1 if c.H.x == was else 0
	_ok(told.size() >= 1 and told.size() <= 6 and still == told.size(), "held on to up a steep climb, each telling costs it the speed into the slope, so it is not told on every other tick (%s)" % str(told))
	_ok(SimWrap.sdx(x0, c.H.x) > 200.0 and c.H.y >= WorldTerrain.groundY(S, c.H.x) - 0.01, "and climbs on, over the ground (%.0f along)" % SimWrap.sdx(x0, c.H.x))
