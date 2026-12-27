extends SceneTree
## The body hit's contact (sim/core/bodyhit.gd; docs/architecture/body-hit-contact.md): the touch, the mover's loss, the
## marks, the chain, a rewind, and that off is off. What the struck one does is Encounter's
## (sim/director/tools/body_hit_check.gd). Each row stages a sent body and steps the match; the numbers are the data's.
##   godot --headless --path . --script res://sim/core/tools/body_contact_check.gd [-- --negative-control | --only=head,swept | --cost]
## Ends on the verdict line. --negative-control turns the swept test off (only where the bodies end the tick) and passes
## only if the pass-through row then misses.

const BH: float = 75.0
const PLAYS: Dictionary = {"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3, "juggle": true, "hordeFlight": true, "power": true, "meet": true, "walls": false, "v2": [true, true], "bodyHit": true}
const FODDER: int = 1
const BRUISER: int = 2
const FAR: int = 1000000
const OPEN_BACK: float = 20.0 * BH    # the stretch a row's flights can cover, behind and ahead of where the mover starts
const OPEN_AHEAD: float = 60.0 * BH

var failed: int = 0
var checks: int = 0
var negative: bool = false
var _bases: Dictionary = {}   # with the launch's pace or without -> [state, snapshot]
var _roofAt: Array = []      # _roof's answer: the same world every time


func _init() -> void:
	var only: Array = []
	var cost: bool = false
	for a in OS.get_cmdline_user_args():
		if a == "--negative-control":
			negative = true
		elif a == "--cost":
			cost = true
		elif a.begins_with("--only="):
			only = Array(a.substr(7).split(","))
	SimBodyHit._ensure()
	var rows: Array = [["head", _head], ["friends", _friends], ["graze", _graze], ["big", _big], ["swept", _swept], ["fast", _fast], ["placed", _placed], ["seam", _seam], ["swap", _swap],
		["chain", _chain], ["slam", _slam], ["launched", _launched], ["paced", _paced], ["least", _leastRow], ["rewind", _rewind], ["off", _off], ["still", _still], ["listed", _listed], ["fastsend", _fastSend], ["run", _run_row]]
	if negative:
		rows = [["swept", _swept]]
	if cost:
		rows = [["cost", _cost]]
	for r in rows:
		if only.is_empty() or only.has(r[0]):
			print("-- " + r[0])
			(r[1] as Callable).call()
	if checks == 0:
		failed = 1
		print("FAIL  no row ran")
	print("      %d checks run" % checks)
	print("BODY CONTACT: %d check(s) failed" % failed)   # the verdict tools/gate.mjs reads: nothing after "failed"
	quit(1 if failed > 0 else 0)


func _ok(good: bool, what: String) -> void:
	checks += 1
	print(("ok    " if good else "FAIL  ") + what)
	if not good:
		failed += 1


func _num(key: String) -> float:
	return float(SimBodyHit._d.get(key, 0.0))


## The share of its speed a mover keeps in a square hit on a body `mt` times as heavy (mm = 1).
func _keeps(mt: float) -> float:
	return maxf(0.0, 1.0 - (1.0 + _num("bounce")) * mt / (1.0 + mt))


func _quiet() -> Array:
	return [SimIntent.new(), SimIntent.new(), null, null, null]


## A height clear of everything a row's flights could meet: 10 body heights over the highest ground, water or roof along
## the stretch they cover from x. A send whose arc would land in under the juggle's hang is paced (sim/core/juggle.gd), so
## it shows less than its speed and can be under the least a hit needs; in Orb's state the seats start by a town.
func _sky(S: SimState, x: float, z: float) -> float:
	var top: float = -INF
	var d: float = -OPEN_BACK
	while d <= OPEN_AHEAD:
		top = maxf(top, SimJuggle._surface(S, SimWrap.wrap(x + d), SimConst.CEILING, z))
		d += 30.0
	return top + 10.0 * BH


## Two seats out of the way, a beaten fodder of seat 0's flying level at vx high in open air, and no other pack body.
func _scene(vx: float = 1800.0, paced: bool = false) -> Dictionary:
	if not _bases.has(paced):
		var B := SimCore.createSim()
		SimCore.newMatch(B, 21, {"p1": false, "p2": false}, PLAYS.merged({"flight": paced}, true))
		for _t in range(40):
			SimCore.step(B, _quiet())
		_bases[paced] = [B, NetSnapshot.take(B)]
	var S: SimState = _bases[paced][0]
	NetSnapshot.restore(S, _bases[paced][1])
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
	var x: float = S.fighters[0].x
	S.fighters[1].x = SimWrap.wrap(x - 20.0 * BH)
	S.fighters[0].x = SimWrap.wrap(x - 12.0 * BH)
	var m: int = _put(S, 0, FODDER, 1.0, 5, x + 3.0 * BH, 0.0)
	DirHorde._break(S, S.fighters[0], S.fighters[m], 2, 0)
	for k in range(SimHorde.placeEnd(), S.fighters.size()):
		if DirHorde.broken(S.fighters[k]):
			m = k
	var M = S.fighters[m]
	M.x = SimWrap.wrap(x + 3.0 * BH)
	M.y = _sky(S, M.x, M.z)
	SimJuggle.send(S, M, vx, 0.0, 0.0, {"by": S.fighters[0]})
	S.out.fx.clear()
	return {"S": S, "M": M, "x": x + 3.0 * BH, "y": M.y}


func _put(S: SimState, place: int, kind: int, worth: float, phase: int, x: float, h: float) -> int:
	var k: int = SimHorde.seats + place
	SimHorde.fresh(S, k, String(SimHorde.packCfg(kind).fighter), SimWrap.wrap(x), 0.0)
	var f = S.fighters[k]
	f.out = false
	SimHorde.clearBody(f.hd)
	f.hd.kind = kind
	f.hd.worth = worth
	f.hd.phase = phase
	f.hd.t = S.tick + FAR
	f.y = SimFighter.floorFor(S, f, f.x, f.z) + h * BH
	S.horde.mark[k] = 0
	return k


## A standing enemy (reeling, so it holds still) dx, dy body heights from where the mover starts.
func _stand(c: Dictionary, place: int, dx: float, dy: float = 0.0, kind: int = FODDER, worth: float = 50.0):
	var S: SimState = c.S
	var k: int = _put(S, place, kind, worth, 5, c.x + dx * BH, 6.0)
	var t = S.fighters[k]
	t.y = c.y + dy * BH
	return t


## Steps the match; every body_hit, with the slots' bodies and the mover's speed on the tick before.
func _go(S: SimState, ticks: int, watch = null) -> Array:
	var got: Array = []
	for _t in range(ticks):
		var was: float = watch.vx if watch != null else 0.0
		S.out.fx.clear()
		SimCore.step(S, _quiet())
		for e in S.out.fx:
			if e.type == "body_hit":
				got.append({"tick": S.tick, "m": S.fighters[int(e.actor)], "t": S.fighters[int(e.target)], "u": e.amount, "by": int(e.attacker), "kind": e.kind, "was": was,
					"now": watch.vx if watch != null else 0.0, "x": e.x, "y": e.y})
	return got


## body_hit is in the two lists every event has to be in: the hash's table (the online session digests each tick's events) and the view's consume.
func _listed() -> void:
	_ok(FileAccess.get_file_as_string("res://sim/core/view/fx.gd").contains("\"body_hit\""), "the view's consume lists body_hit (it spawns nothing for it)")
	var c := _scene()
	_stand(c, 1, 2.0)
	var S: SimState = c.S
	for _t in range(20):
		S.out.fx.clear()
		SimCore.step(S, _quiet())
		var hits: Array = S.out.fx.filter(func(e): return e.type == "body_hit")
		if hits.is_empty() or not SimHash.FX_FIELDS.has("body_hit"):
			continue
		var a := SimHash.Hasher.new()
		SimHash.hashFx(a, hits)
		hits[0].amount += 1.0
		var b := SimHash.Hasher.new()
		SimHash.hashFx(b, hits)
		_ok(a.hex() != b.hex(), "a body hit is part of the events' digest")
		return
	_ok(false, "a body hit is part of the events' digest")


func _head() -> void:
	var c := _scene()
	_ok(absf(c.M.vx - 1800.0) < 1.0, "the staged send shows its own speed: nothing is near enough to pace it (%.0f)" % c.M.vx)
	var T = _stand(c, 1, 2.0)
	var got := _go(c.S, 20, c.M)
	_ok(got.size() == 1 and got[0].m == c.M and got[0].t == T and got[0].by == 0 and got[0].kind == "", "one hit, from the flier on the one in its way, credited to the seat that sent it (%d)" % got.size())
	if got.is_empty():
		return
	var h: Dictionary = got[0]
	_ok(h.was > 900.0 and absf(h.u - h.was) < 40.0, "the closing speed is the speed the flier shows (%.0f against %.0f)" % [h.u, h.was])
	_ok(absf(h.now - h.was * _keeps(1.0)) < 40.0, "equal weights: it keeps %.2f of its speed (%.0f to %.0f)" % [_keeps(1.0), h.was, h.now])
	_ok(T.hd.worth < 50.0, "the struck one has been dealt with")
	_ok(_go(c.S, 60).filter(func(x): return x.m == c.M and x.t == T).is_empty(), "a flight hits a body once")


func _friends() -> void:
	var c := _scene()
	var P = c.S.fighters[1]
	P.x = SimWrap.wrap(c.x + 2.0 * BH)
	P.y = c.y
	var shown: float = c.M.vx
	var got := _go(c.S, 6, c.M)
	_ok(got.filter(func(x): return x.t == P).is_empty() and absf(c.M.vx - shown) < 1.0 and c.M.hitBits == 0, "a friend of the sender is passed through: no hit, no loss, no mark (%.0f to %.0f)" % [shown, c.M.vx])


## The same speed, square and at the edge: the graze counts for less and costs the sent one less.
func _graze() -> void:
	var a := _scene(2800.0)
	_stand(a, 1, 2.0)
	var square := _go(a.S, 20, a.M)
	var b := _scene(2800.0)
	_stand(b, 1, 2.0, 0.66)
	var graze := _go(b.S, 20, b.M)
	_ok(square.size() == 1 and graze.size() == 1, "a square touch and a touch at the edge are each one hit (%d, %d)" % [square.size(), graze.size()])
	if square.size() != 1 or graze.size() != 1:
		return
	var cs: float = square[0].was - square[0].now
	var cg: float = graze[0].was - graze[0].now
	_ok(cg > 0.0 and cg < 0.75 * cs, "what it costs the sent one: %.0f square, %.0f at the edge" % [cs, cg])
	_ok(graze[0].u < 0.75 * square[0].u, "and it counts for less (closing %.0f against %.0f)" % [graze[0].u, square[0].u])


func _big() -> void:
	var c := _scene()
	_stand(c, 1, 2.0, 0.0, BRUISER)
	var got := _go(c.S, 20, c.M)
	var w: float = float(SimBodyHit._d.get("weight", {}).get("bruiser", 1.0))
	_ok(got.size() == 1 and absf(got[0].now - got[0].was * _keeps(w)) < 40.0, "a heavier body takes more (weight %.0f: keeps %.2f; %.0f to %.0f)" % [w, _keeps(w), got[0].was if got.size() > 0 else -1.0, got[0].now if got.size() > 0 else -1.0])


## Contact 10 units, a mover covering 50 a tick: at every tick's end the two are 25 or more apart, and it must still hit.
func _swept() -> void:
	var d: Dictionary = SimBodyHit._d.duplicate(true)
	var thin: Dictionary = d.duplicate(true)
	thin["touch"] = 10.0
	SimBodyHit.use(thin)
	SimBodyHit.blind = 1 if negative else 0
	var c := _scene(2990.0)
	_stand(c, 1, 2.5 * c.M.vx / 60.0 / BH)
	var got := _go(c.S, 10, c.M)
	SimBodyHit.blind = 0
	SimBodyHit.use(d)
	if negative:
		_ok(got.is_empty(), "negative control: with no swept test the fast body passes through (%d hits), so the row below can fail" % got.size())
	else:
		_ok(got.size() == 1, "a fast body can't pass through between ticks (%d)" % got.size())


## A launched body at vx, as a blow's launch leaves it.
func _launch(c: Dictionary, vx: float) -> void:
	var M = c.M
	M.jug = null
	M.state = "launched"
	M.stateT = 0.0
	M.launchBy = c.S.fighters[0]
	M.launchN += 1
	M.vx = vx
	M.vy = 0.0


## The hardest send measured, 121 body heights a second: a tick takes it clean past a body, and the speed that counts stops
## at "most".
func _fast() -> void:
	var c := _scene()
	var S: SimState = c.S
	_launch(c, 121.0 * BH)
	var T = _stand(c, 1, 2.5 * 121.0 / 60.0)   # half a tick's flight from where any tick ends
	var got := _go(S, 6, c.M)
	_ok(got.size() == 1 and got[0].t == T, "at 121 body heights a second it can't pass through an enemy (%d)" % got.size())
	if got.size() != 1:
		return
	var most: float = float(SimBodyHit._d.get("most", SimBodyHit.MOST))
	var h: Dictionary = got[0]
	_ok(h.was > 2.0 * most and h.u <= most + 1.0 and h.u > 0.9 * most, "the speed that counts stops at %.0f (flying %.0f, counted %.0f)" % [most, h.was, h.u])
	var cost: float = h.was - h.now
	var due: float = (1.0 + _num("bounce")) * 0.5 * h.u
	_ok(absf(cost - due) < 0.02 * h.was, "and it loses only what that gives (%.0f, due %.0f)" % [cost, due])


## A body put somewhere, rather than flown there, hits nobody that tick; flown the same way, it does.
func _placed() -> void:
	var c := _scene()
	var S: SimState = c.S
	var T = _stand(c, 1, 8.0)
	var was: Array = SimBodyHit.before(S)
	c.M.x = SimWrap.wrap(T.x - 10.0)
	c.M.y = T.y
	S.out.fx.clear()
	SimBodyHit.step(S, was, 1.0 / 60.0)
	_ok(S.out.fx.filter(func(e): return e.type == "body_hit").is_empty() and c.M.hitBits == 0, "a body put onto another hits nobody that tick")
	var d := _scene()
	_stand(d, 1, 80.0 / BH)
	var was2: Array = SimBodyHit.before(d.S)
	d.M.x = SimWrap.wrap(d.M.x + d.M.vx / 60.0)
	d.S.out.fx.clear()
	SimBodyHit.step(d.S, was2, 1.0 / 60.0)
	_ok(d.S.out.fx.filter(func(e): return e.type == "body_hit").size() == 1, "flown a tick's flight onto the same place, it does")


func _seam() -> void:
	var c := _scene()
	var S: SimState = c.S
	c.M.x = SimWrap.wrap(-100.0)
	c.M.y = _sky(S, c.M.x, c.M.z)
	SimJuggle.send(S, c.M, 1800.0, 0.0, 0.0, {"by": S.fighters[0]})
	var T = _stand(c, 1, 2.0)
	T.x = SimWrap.wrap(50.0)
	T.y = c.M.y
	var got := _go(S, 20, c.M)
	_ok(got.size() == 1 and got[0].t == T and absf(SimWrap.sdx(got[0].x, SimWrap.wrap(20.0))) < 80.0, "a hit across the planet's seam, at the touch (%d, x %.0f)" % [got.size(), got[0].x if got.size() > 0 else -1.0])


## The struck one breaks and leaves its place for a flight slot in the middle of the pass.
func _swap() -> void:
	var c := _scene()
	var S: SimState = c.S
	var T = _stand(c, 1, 2.0, 0.0, FODDER, 0.5)
	var t0: int = S.fighters.find(T)
	var got := _go(S, 90, c.M)
	var t1: int = S.fighters.find(T)
	_ok(got.filter(func(x): return x.m == c.M and x.t == T).size() == 1, "one hit on it, broken or not")
	_ok(got.filter(func(x): return x.m == T and x.t == c.M).is_empty(), "the two don't hit each other back")
	_ok(t1 != t0 and got.size() > 0, "it changed slot (%d to %d), and the event names the body, not the old number" % [t0, t1])


func _chain() -> void:
	var c := _scene()
	var S: SimState = c.S
	var T = _stand(c, 1, 2.0, 0.0, FODDER, 0.5)
	var U = _stand(c, 2, 5.0, 0.0, FODDER, 0.5)
	var got := _go(S, 60)
	var a: Array = got.filter(func(x): return x.m == c.M and x.t == T)
	var b: Array = got.filter(func(x): return x.m == T and x.t == U)
	_ok(a.size() == 1 and b.size() == 1 and b[0].tick > a[0].tick, "the struck one flies on and hits the next, a tick or more later (%d, %d)" % [a.size(), b.size()])
	_ok(b.size() == 1 and b[0].by == 0, "the chain is credited to the seat that started it")


func _slam() -> void:
	var c := _scene()
	var S: SimState = c.S
	c.M.vx = 0.0
	SimJuggle.slam(S, c.M, S.fighters[0])
	var T = _stand(c, 1, 0.0, -2.0)
	var got := _go(S, 12)
	_ok(got.size() >= 1 and got[0].m == c.M and got[0].t == T, "a slammed body hits those under it (%d)" % got.size())
	_ok(c.M.jug.phase != SimJuggle.SLAM or c.M.vy <= -0.99 * SimJuggle._slamSpeed(), "a slam is driven: it keeps its speed (%.0f)" % c.M.vy)


func _launched() -> void:
	var c := _scene()
	var S: SimState = c.S
	var M = c.M
	_launch(c, 1800.0)
	var T = _stand(c, 1, 2.0)
	var got := _go(S, 20, M)
	_ok(got.size() == 1 and got[0].t == T, "a launched body hits (%d)" % got.size())
	if not got.is_empty():
		_ok(got[0].now < got[0].was * (_keeps(1.0) + 0.1) and got[0].now > 0.0, "and loses the speed it gave (%.0f to %.0f)" % [got[0].was, got[0].now])
		_go(S, 3)
		_ok(absf(M.vx) <= got[0].now * 1.01, "and the loss isn't paced back up (%.0f)" % M.vx)
		var marked: int = M.hitBits
		M.launchN += 1
		SimBodyHit.before(S)
		_ok(marked != 0 and M.hitBits == 0, "launched again, it starts with nothing struck")


## A launch's paced first leg (SimFlight): a hit ends it, so the pace can't give the loss back; a send that must still
## arrive keeps it, and keeps at least the speed it's given back.
func _paced() -> void:
	for arrives in [false, true]:
		var c := _scene(1800.0, true)
		var S: SimState = c.S
		_launch(c, 1800.0)
		var T = _stand(c, 1, 2.0)
		_go(S, 1)
		_ok(c.M.flt.on and c.M.flt.k != 1.0, "the launch is being paced (%.2f)" % c.M.flt.k)
		SimBodyHit.leastTest = 1500.0 if arrives else 0.0
		var got := _go(S, 20, c.M)
		SimBodyHit.leastTest = 0.0
		_ok(got.size() == 1 and got[0].t == T, "a launched body hits on its paced first leg (%d)" % got.size())
		if got.size() != 1:
			continue
		if arrives:
			_ok(absf(got[0].now) >= 1490.0 and c.M.flt.on,   # (vx alone; the floor is on the whole speed)
				 "a send that must still arrive keeps at least the speed it's given back, and stays on its paced course (%.0f at the hit)" % got[0].now)
		else:
			_ok(not c.M.flt.on and absf(c.M.vx) < got[0].was, "and the pace doesn't give the loss back (%.0f, was %.0f)" % [c.M.vx, got[0].was])


func _leastRow() -> void:
	var c := _scene()
	_stand(c, 1, 2.0)
	SimBodyHit.leastTest = 1500.0
	var got := _go(c.S, 20, c.M)
	SimBodyHit.leastTest = 0.0
	_ok(got.size() == 1 and absf(got[0].now - 1500.0) < 1.0, "a send that must still arrive keeps the least speed it's given back (%.0f)" % (got[0].now if got.size() > 0 else -1.0))


func _rewind() -> void:
	var c := _scene()
	var S: SimState = c.S
	_stand(c, 1, 2.0, 0.0, FODDER, 0.5)
	_stand(c, 2, 5.0, 0.0, FODDER, 0.5)
	_go(S, 2)
	var mark = NetSnapshot.take(S)
	var first := _go(S, 60)
	var a: String = SimHash.stateHash(S).gameplay
	NetSnapshot.restore(S, mark)
	var again := _go(S, 60)
	var b: String = SimHash.stateHash(S).gameplay
	_ok(first.size() >= 2 and again.size() == first.size() and a == b, "a rewind across the hits replays them to the same state (%d hits, %d again)" % [first.size(), again.size()])


func _off() -> void:
	var c := _scene()
	var S: SimState = c.S
	var T = _stand(c, 1, 2.0)
	S.bodyHitOn = false
	var shown: float = c.M.vx
	var got := _go(S, 6, c.M)
	_ok(got.is_empty() and absf(c.M.vx - shown) < 1.0 and c.M.hitBits == 0 and T.hd.worth == 50.0, "switched off, it passes through: no event, no loss, no mark (%.0f to %.0f)" % [shown, c.M.vx])


func _still() -> void:
	var c := _scene(600.0)   # under the data's least speed in the air
	var T = _stand(c, 1, 1.2)
	var got := _go(c.S, 30, c.M)
	_ok(got.is_empty() and T.hd.worth == 50.0 and absf(c.M.vx - 600.0) < 1.0, "a slow body changes nothing (%d hits)" % got.size())
	var f = c.S.fighters[SimHorde.seats]
	f.state = "free"
	f.rush = SimState.Rush.new()
	_ok(not SimBodyHit.flying(f), "a body on a rush, as on its way in, is no mover")


## A square standing building, 200 or more high and 130 or more wide, with nothing within 40 of its roof's height for the
## 500 units before its left face and a flat roof behind the face: [index, the face's x, the roof's height] or [].
func _roof(S: SimState) -> Array:
	if not _roofAt.is_empty():
		return _roofAt
	for i in range(S.buildings.size()):
		var b = S.buildings[i]
		if not b.alive or not SimBox.square(b) or b.w < 130.0 or WorldStructures.curH(b) < 200.0:
			continue
		var face: float = SimWrap.wrap(b.x - b.w * 0.5)
		var top: float = WorldStructures.baseY(S, b) + WorldStructures.curH(b)
		var clear: bool = true
		var d: float = -500.0
		while clear and d < 0.0:
			clear = SimJuggle._surface(S, SimWrap.wrap(face + d), SimConst.CEILING, b.z) < top - 40.0
			d += 20.0
		for k in [5.0, 65.0, 125.0]:
			clear = clear and absf(SimJuggle._surface(S, SimWrap.wrap(face + k), SimConst.CEILING, b.z) - top) < 1.0
		if clear:
			_roofAt = [i, face, top]
			break
	return _roofAt


## The mover put `along` units past a roof's face (under 0: short of it) and `above` its top, and sent at vx, or {}.
func _atRoof(vx: float, along: float, above: float) -> Dictionary:
	var c := _scene()
	var S: SimState = c.S
	var q := _roof(S)
	if q.is_empty():
		return {}
	var M = c.M
	M.x = SimWrap.wrap(q[1] + along)
	M.y = q[2] + above
	M.z = S.buildings[q[0]].z
	SimJuggle.send(S, M, vx, 0.0, 0.0, {"by": S.fighters[0]})
	S.out.fx.clear()
	return c


## A standing enemy `ahead` units along the mover's way, at the height the mover's arc has there.
func _inWay(c: Dictionary, ahead: float):
	var T = _stand(c, 1, 2.0)
	var t: float = ahead / maxf(1.0, absf(c.M.jug.vx))
	T.x = SimWrap.wrap(c.M.x + ahead)
	T.y = c.M.y - 0.5 * c.M.jug.g * t * t
	T.z = c.M.z
	return T


## A send of fullPaceFrom or more is never slowed with the body hit on (Game Design, rulings-2026-12-20.md section 2,
## "Into the pack"). The scene has a roof 16 ticks ahead of a body at 1,800, where the hang runs its clock at 16 / hangTicks.
func _fastSend() -> void:
	var jd: Dictionary = SimJuggle.data()
	var full: float = float(jd.get("fullPaceFrom", 0.0))
	var hang: float = SimJuggle.num("hangTicks", 40.0)
	var slowed: float = maxf(16.0 / hang, SimJuggle.num("paceFloor", 0.25))
	_ok(full > 0.0 and full <= float(SimBodyHit._d.get("least", {}).get("air", 0.0)), "no send that could bowl is slowed: fullPaceFrom %.0f is at or under the least speed in the air" % full)
	var probe := _atRoof(1800.0, -465.0, 18.0)
	_ok(not probe.is_empty(), "a roof with clear ground before it")
	if probe.is_empty():
		return
	for row in [0.0, full]:   # as the hang alone has it, then with the data's row
		jd["fullPaceFrom"] = row
		var hits: int = 0
		var k: float = 0.0
		var shown: float = 0.0
		for i in range(10):
			var c := _atRoof(1800.0, -465.0, 18.0)
			k = c.M.jug.k
			shown = c.M.vx
			var T = _inWay(c, 100.0 + 30.0 * i)
			hits += 1 if not _go(c.S, 14, c.M).filter(func(x): return x.m == c.M and x.t == T).is_empty() else 0
		if row == 0.0:
			_ok(absf(k - slowed) < 0.001 and hits == 0, "without the row, the roof 16 ticks off slows a send of 1,800 to %.2f and it bowls nobody (%.2f, %d of 10)" % [slowed, k, hits])
		else:
			_ok(k == 1.0 and absf(shown - 1800.0) < 1.0, "with it, a body sent at 1,800 toward that roof shows its full speed (%.0f)" % shown)
			_ok(hits >= 9, "and hits an enemy in its way 9 times in 10 (%d of 10)" % hits)
	jd["fullPaceFrom"] = full
	var blow := _atRoof(390.0, 5.0, 20.0)   # a juggle's blow, landing on the roof in under the hang
	var bk: float = blow.M.jug.k
	var B = _inWay(blow, 80.0)
	var none: bool = _go(blow.S, 20, blow.M).filter(func(x): return x.t == B).is_empty()
	jd["fullPaceFrom"] = 0.0
	var as0: float = _atRoof(390.0, 5.0, 20.0).M.jug.k
	jd["fullPaceFrom"] = full
	_ok(bk < 1.0 and bk == as0, "a juggle blow under 400 is slowed as before (%.2f, %.2f without the row)" % [bk, as0])
	_ok(none, "and bowls nobody")
	var under: float = _atRoof(full - 1.0, 5.0, 5.0).M.jug.k
	var over: float = _atRoof(full + 1.0, 5.0, 5.0).M.jug.k
	_ok(under < 1.0 and over == 1.0, "a send just under the row is slowed, just over it isn't (%.2f, %.2f)" % [under, over])
	var ks: Array = []
	var hashes: Array = []
	for row in [full, 0.0]:
		jd["fullPaceFrom"] = row
		var c := _atRoof(1800.0, -465.0, 18.0)
		c.S.bodyHitOn = false
		SimJuggle.send(c.S, c.M, 1800.0, 0.0, 0.0, {"by": c.S.fighters[0]})
		ks.append(c.M.jug.k)
		_go(c.S, 30)
		hashes.append(SimHash.stateHash(c.S).gameplay)
	jd["fullPaceFrom"] = full
	_ok(ks[0] == ks[1] and ks[0] < 1.0 and hashes[0] == hashes[1], "with the body hit off the row is not read: the same pace (%.2f) and the same state" % ks[0])


## A whole stretch of a pack fight with the switch on: no seat struck, no speed gained, and the same state on a second run
## and across rewinds.
func _run_row() -> void:
	var one: Dictionary = _play(false)
	var two: Dictionary = _play(true)
	print("      %d body hits and %d bodies broken open in %d ticks; most hits in a tick %d" % [one.hits, one.breaks, one.ticks, one.most])
	_ok(one.hits > 0, "the fight makes body hits (%d)" % one.hits)
	_ok(one.seats == 0, "no seat is ever struck (%d)" % one.seats)
	_ok(one.hash == two.hash and one.hits == two.hits, "the same match twice, one of them rewound %d times, ends the same (%s, %s)" % [two.rewinds, one.hash.substr(0, 8), two.hash.substr(0, 8)])


## The pad of sim/director/tools/horde_check.gd: at the nearest, light twice and a heavy.
func _pad(S: SimState, t: int) -> SimIntent:
	var i := SimIntent.new()
	var a = S.fighters[0]
	var best = null
	var bd: float = INF
	for k in range(SimHorde.seats, S.fighters.size()):
		var M = S.fighters[k]
		if M.out or M.hd.phase == 6:
			continue
		var d: float = DirBands.dist(a, M)
		if d < bd:
			bd = d
			best = M
	if best == null:
		return i
	var dx: float = SimWrap.sdx(a.x, best.x)
	if bd > DirHorde.lungeReach(S) * 0.7:
		i.mx = 1.0 if dx > 0.0 else -1.0
		i.my = clampf((best.y - a.y) / 400.0, -1.0, 1.0)
		i.dash = absf(dx) > 1500.0
	if bd <= DirHorde.lungeReach(S) and t % 15 == 0:
		var turn: int = (t / 45) % 8   # each send another way, so some go into the pack
		i.mx = [1.0, 0.7, 0.0, -0.7, -1.0, -0.7, 0.0, 0.7][turn]
		i.my = [0.0, 0.7, 1.0, 0.7, 0.0, -0.7, -1.0, -0.7][turn]
		if (t / 15) % 3 == 2:
			i.heavy = true
		else:
			i.light = true
	return i


func _play(rewind: bool) -> Dictionary:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 1017191, {"p1": false, "p2": true}, PLAYS)
	var ticks: int = 7200
	var r: Dictionary = {"hits": 0, "seats": 0, "ticks": ticks, "most": 0, "rewinds": 0, "hash": "", "breaks": 0, "why": {}}
	var t: int = 0
	while t < ticks:
		if rewind and t % 600 == 300:
			var mark = NetSnapshot.take(S)
			for u in range(t, t + 30):
				S.out.fx.clear()
				SimCore.step(S, [_pad(S, u), null, null, null, null])
			NetSnapshot.restore(S, mark)
			r.rewinds += 1
		S.out.fx.clear()
		SimCore.step(S, [_pad(S, t), null, null, null, null])
		var here: int = 0
		for e in S.out.fx:
			if e.type == "cue" and String(e.kind) == "horde_break":
				r.breaks += 1
			if e.type == "body_hit":
				here += 1
				if int(e.target) < SimHorde.seats:
					r.seats += 1
		r.hits += here
		r.most = maxi(r.most, here)
		t += 1
	r.hash = SimHash.stateHash(S).gameplay
	return r


## The pass's own cost: every pack body in the fight and every flight slot flying (13 bodies), far apart and in a heap.
func _cost() -> void:
	for heap in [false, true]:
		var c := _scene()
		var S: SimState = c.S
		var n: int = 0
		for k in range(SimHorde.seats, S.fighters.size()):
			var f = S.fighters[k]
			f.out = false
			if f.hd.kind == 0:
				f.hd.kind = FODDER
			f.state = "juggled"
			if f.jug == null:
				f.jug = SimState.JugState.new()
			f.jug.phase = SimJuggle.AIR
			f.x = SimWrap.wrap(c.x + (n * 3.0 if heap else n * 400.0))
			f.y = c.y
			f.vx = 400.0 if heap else 1800.0   # a heap moves as one: every pair touches and is weighed, none closes
			f.vy = 0.0
			n += 1
		var was: Array = SimBodyHit.before(S)
		var rounds: int = 20000
		var t0: int = Time.get_ticks_usec()
		for _i in range(rounds):
			SimBodyHit.step(S, was, 1.0 / 60.0)
		var one: float = float(Time.get_ticks_usec() - t0) / float(rounds)
		print("      %d bodies, %s: %.1f microseconds a tick (the pass alone)" % [S.fighters.size(), "in a heap" if heap else "apart", one])
		_ok(one < 1000.0, "the worst that can be asked of it stays under a millisecond (%.1f us)" % one)
	var c2 := _scene()
	var S2: SimState = c2.S
	_stand(c2, 1, 6.0)
	var was2: Array = SimBodyHit.before(S2)
	var t1: int = Time.get_ticks_usec()
	for _i in range(20000):
		SimBodyHit.step(S2, was2, 1.0 / 60.0)
	var two: float = float(Time.get_ticks_usec() - t1) / 20000.0
	print("      one flier and one standing body: %.1f microseconds a tick" % two)
	_ok(two < 100.0, "a usual tick is inside Performance's 0.1 ms (%.1f us)" % two)
