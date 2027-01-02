extends SceneTree
## What a sent body's touch does to the pack (docs/director/body-hits.md; sim/director/body_hits.gd; data/fight/bodyhit.json). Each row stages one
## touch and calls DirBodyHits.bodyHit as Simulation's contact does, with the contact itself off (Orb's state has it on, and it would get there first); only the
## last part of "arrives" plays the contact. Its own rows, whole flights and "off is the same match" are Simulation's (sim/core/tools/body_contact_check.gd).
##   godot --headless --path . --script res://sim/director/tools/body_hit_check.gd [-- --only=who,speed,...]
## Ends on the verdict line.

const BH: float = 75.0
const PLAYS: Dictionary = {"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3, "juggle": true, "hordeFlight": true, "power": true, "meet": true, "walls": false, "v2": [true, true], "bodyHit": false}
const FODDER: int = 1
const BRUISER: int = 2
const SPEEDSTER: int = 3

var failed: int = 0
var checks: int = 0
var _base: Dictionary = {}
var _flights: bool = true   # the pack's flight slots, on as Orb plays it
var _town: bool = false     # bodies meet buildings, the front row included (the row "arrives")
var _at: float = -1.0       # where the fight stands; -1 where the match put the first player
var _level: bool = false    # the next scene on level ground: the nearest place where it changes less than half a body height from the first player to 18 ahead (14 past the enemy), no house, no water
var _found: bool = false    # ... and there was one


func _init() -> void:
	DirFinish.force = 1
	var only: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = Array(a.substr(7).split(","))
	for r in [["who", _who], ["speed", _speed], ["worth", _worth], ["broken", _broken], ["knocked", _knocked], ["pushed", _pushed], ["offFeet", _offFeet], ["arriving", _arriving], ["skid", _skid], ["sentOn", _sentOn], ["turned", _turned], ["said", _said], ["arrives", _arrives], ["again", _again]]:
		if only.is_empty() or only.has(r[0]):
			print("-- " + r[0])
			(r[1] as Callable).call()
	DirFinish.force = -1
	print("      %d checks" % checks)
	print("BODY HITS: %d check(s) failed" % failed)   # (the gate's verdict line: nothing after "failed")
	quit(1 if failed > 0 or checks == 0 else 0)


func _ok(good: bool, what: String) -> void:
	checks += 1
	print(("ok    " if good else "FAIL  ") + what)
	if not good:
		failed += 1


## Two players apart from the fight, a beaten body sent by seat `by` at (x, h) flying at (vx, vy), and an enemy `dx`, `dy` body heights from it. {S, M, T, t}.
func _scene(kind: int = FODDER, worth: float = 6.0, phase: int = 2, h: float = 6.0, dx: float = 0.7, dy: float = 0.0, by: int = 0, sent: int = FODDER) -> Dictionary:
	var bk: String = "%s %s" % [_flights, _town]
	if not _base.has(bk):
		var B := SimCore.createSim()
		SimCore.newMatch(B, 21, {"p1": false, "p2": false}, PLAYS.merged({"hordeFlight": _flights, "walls": _town}, true))
		for _t in range(40):
			SimCore.step(B, [SimIntent.new(), SimIntent.new(), null, null, null])
		_base[bk] = [B, NetSnapshot.take(B)]
	var S: SimState = _base[bk][0]
	NetSnapshot.restore(S, _base[bk][1])
	var R = S.horde
	R.rest = 0
	R.wave = maxi(R.wave, 1)
	R.mix = PackedInt32Array([0, 0, 0])
	R.up = 2
	for k in range(SimHorde.seats, S.fighters.size()):
		if not S.fighters[k].out:
			DirHorde._away(S, k, "check")
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		S.fighters[k].hd.t = S.tick + 1000000   # no place refills
	R.up = 2
	if _at >= 0.0:
		S.fighters[0].x = _at
	if _level:
		var at: float = _levelAt(S)
		_found = at >= 0.0
		if _found:
			var up: float = S.fighters[0].y - WorldTerrain.groundY(S, S.fighters[0].x, S.fighters[0].z)
			S.fighters[0].x = at
			S.fighters[0].y = WorldTerrain.groundY(S, at, S.fighters[0].z) + up   # (as high over it as the match put them)
	var x: float = S.fighters[0].x
	S.fighters[1].x = SimWrap.wrap(x + 6.0 * BH if _at < 0.0 else x + 60000.0)
	var gap: float = 3.0 if _at < 0.0 else 1.2
	var m: int = _put(S, 0, sent, 1.0, 5, x + gap * BH, h)
	DirHorde._break(S, S.fighters[by], S.fighters[m], 2, 0)
	for k in range(SimHorde.placeEnd(), S.fighters.size()):
		if DirHorde.broken(S.fighters[k]):
			m = k
	var M = S.fighters[m]
	M.x = SimWrap.wrap(x + gap * BH)
	M.y = SimFighter.floorFor(S, M, M.x, M.z) + h * BH
	S.fighters[0].y = maxf(M.y, SimFighter.floorFor(S, S.fighters[0], x, 0.0)) if _at >= 0.0 else S.fighters[0].y
	var t: int = _put(S, 1, kind, worth, phase, x + (gap + dx) * BH, h + dy)
	if h > 0.0:
		S.fighters[t].y = M.y + dy * BH   # (level with the sent body, whatever the ground does under the two)
	S.out.fx.clear()
	return {"S": S, "M": M, "T": S.fighters[t], "t": t, "m": m}


## The first place along the line from the first player's where a fall has level ground to come down on; -1, none on this planet.
func _levelAt(S: SimState) -> float:
	var z: float = S.fighters[0].z
	var n: int = int(SimField.R * SimMathx.TAU / (2.0 * BH))
	for j in range(n):
		var x: float = SimWrap.wrap(S.fighters[0].x + float(j) * 2.0 * BH)
		var lo: float = INF
		var hi: float = -INF
		for q in range(73):   # every quarter of a body height
			var px: float = SimWrap.wrap(x + float(q) * 0.25 * BH)
			var g: float = WorldTerrain.groundY(S, px, z)
			lo = minf(lo, g)
			hi = maxf(hi, g)
			if hi - lo >= 0.5 * BH or SimJuggle._surface(S, px, g + 20.0 * BH, z) > g + 1.0:   # (a roof or water over the ground)
				lo = -INF
				break
		if lo != -INF:
			return x
	return -1.0


func _put(S: SimState, place: int, kind: int, worth: float, phase: int, x: float, h: float) -> int:
	var k: int = SimHorde.seats + place
	SimHorde.fresh(S, k, String(SimHorde.packCfg(kind).fighter), SimWrap.wrap(x), 0.0)
	var f = S.fighters[k]
	f.out = false
	SimHorde.clearBody(f.hd)
	f.hd.kind = kind
	f.hd.worth = worth
	f.hd.phase = phase
	f.hd.t = S.tick + 40
	f.y = SimFighter.floorFor(S, f, f.x, f.z) + h * BH
	S.horde.mark[k] = 0
	if phase == 3:   # winding up: a lane and a blow on its way
		f.hd.at = S.tick + 9
		f.hd.ln = 0
		S.horde.lane[0] = S.tick + 1000000
	return k


## The sent body flies to the right at `speed` and touches the other, whose centre lies `deg` degrees over its way. The push is the
## core's sum: along the sent body's way, by both weights. Whether it was a hit; the speed the struck one should be given is in `gave`.
var gave: float = 0.0
func _touch(c: Dictionary, speed: float, deg: float = 0.0, T = null) -> bool:
	if T == null:
		T = c.T
	c.M.vx = speed
	c.M.vy = 0.0
	var mm: float = DirBodyHits.weight(c.M)
	var a: float = deg_to_rad(deg)
	var shown: float = SimBodyHit.velocity(c.M)[0]   # (its own speed, but on a paced first leg: _paced)
	var push: float = (1.0 + float(DirBodyHits.data().bounce)) * mm / (mm + DirBodyHits.weight(T)) * minf(shown, float(DirBodyHits.data().most))
	var line := PackedFloat64Array([60.0 * cos(a), 60.0 * sin(a)])
	gave = push * DirBodyHits.square(c.M, T, line)
	return DirBodyHits.bodyHit(c.S, c.M, T, PackedFloat64Array([push, 0.0]), line)


## The body's on a paced first leg (sim/core/flight.gd): it shows k of its own speed.
func _paced(f, k: float) -> void:
	f.flt = SimState.FlightState.new()
	f.flt.on = true
	f.flt.k = k


func _cues(S: SimState) -> Array:
	return S.out.fx.filter(func(e): return e.type == "cue").map(func(e): return String(e.kind))


func _hash(S: SimState) -> String:
	return str(SimHash.stateHash(S))


func _play(S: SimState, n: int, until: Callable = Callable()) -> void:
	for _t in range(n):
		if until.is_valid() and until.call():
			break
		SimCore.step(S, [SimIntent.new(), SimIntent.new(), null, null, null])


func _who() -> void:
	var c := _scene()
	var S: SimState = c.S
	c.M.vx = 2500.0
	c.M.vy = 0.0
	var h0: String = _hash(S)
	for s in range(2):
		_ok(not _touch(c, 2500.0, 0.0, S.fighters[s]), "a player is never hit: %s (%s)" % [["the sender", "the partner"][s], DirBodyHits.last])
	_ok(_hash(S) == h0, "and nothing about the match changes")
	c.T.out = true
	_ok(not _touch(c, 2500.0), "one that's away isn't hit (%s)" % DirBodyHits.last)
	c = _scene()
	c.T.hd.phase = 6
	_ok(not _touch(c, 2500.0), "one already finished isn't hit (%s)" % DirBodyHits.last)
	c = _scene()
	c.S.fighters[0].out = true
	_ok(not _touch(c, 2500.0), "with its sender gone it hits nobody (%s)" % DirBodyHits.last)
	for ph in [2, 3, 4, 5]:
		c = _scene(FODDER, 99.0, ph)
		_ok(_touch(c, 2100.0), "one that's %s is hit" % ["waiting", "winding up", "open after a swing", "reeling"][ph - 2])


func _speed() -> void:
	for k in [FODDER, BRUISER, SPEEDSTER]:
		var c := _scene(k, 99.0)
		_ok(not _touch(c, 895.0) and _touch(c, 905.0), "a %s: nothing at 895 units a second, a hit at 905" % SimHorde.KINDS[k])
	var q := _scene(FODDER, 99.0)
	q.M.vx = 2000.0
	q.M.vy = 0.0
	for r in [[60.0, 0.0, 1.0], [30.0, 51.9615, 0.5], [0.0, 60.0, 0.0], [-10.0, 59.0, 0.0]]:
		_ok(absf(DirBodyHits.square(q.M, q.T, PackedFloat64Array([r[0], r[1]])) - float(r[2])) < 1e-4, "a touch with the other's centre at (%.0f, %.0f) is %.1f square" % r)
	_ok(DirBodyHits.sender(q.M) == 0 and DirBodyHits.sender(q.T) == -1 and DirBodyHits.sender(q.S.fighters[0]) == -1, "the sent body names its sender; one nobody sent, or a player, names nobody")
	var d := _scene(FODDER, 99.0)
	d.T.vx = 450.0
	_ok(not _touch(d, 1300.0), "one flying the same way counts by how fast they close: nothing at 1,300 behind one at 450")
	d.T.vx = -450.0
	_ok(_touch(d, 600.0), "and a hit at 600 against one coming on at 450")
	var e := _scene(FODDER, 99.0)
	_paced(e.M, 0.4)
	_ok(not _touch(e, 2200.0) and DirBodyHits.last == "slow", "on a paced first leg the speed it shows is what counts: nothing at 2,200 shown as 880 (%s)" % DirBodyHits.last)
	_ok(_touch(e, 2300.0), "a hit at 2,300 shown as 920")
	e = _scene(FODDER, 99.0)
	_paced(e.M, 1.5)
	_ok(_touch(e, 620.0), "and at 620 shown as 930")
	e = _scene(FODDER, 99.0)
	_paced(e.M, 0.5)
	e.M.vx = 2000.0
	e.M.vy = 0.0
	e.T.vx = 0.0
	e.T.vy = -1000.0
	_ok(absf(DirBodyHits.square(e.M, e.T, PackedFloat64Array([60.0, 0.0])) - sqrt(0.5)) < 1e-4, "how square it is goes by that speed too: 2,000 shown as 1,000 across one falling at 1,000 is 0.71 (%.2f)" % DirBodyHits.square(e.M, e.T, PackedFloat64Array([60.0, 0.0])))


## [who is sent, who is struck, the sent one's speed, the toughness it takes]: Combat's table, docs/combat/body-hit-numbers.md.
func _worth() -> void:
	for r in [[FODDER, FODDER, 1500.0, 6.0], [FODDER, FODDER, 2100.0, 8.4], [FODDER, BRUISER, 2100.0, 5.6], [BRUISER, FODDER, 1500.0, 8.0], [BRUISER, FODDER, 3000.0, 12.0], [SPEEDSTER, SPEEDSTER, 1500.0, 6.0]]:
		var c := _scene(int(r[1]), 99.0, 2, 6.0, 0.7, 0.0, 0, int(r[0]))
		_touch(c, float(r[2]))
		_ok(absf(99.0 - c.T.hd.worth - float(r[3])) < 0.01, "a %s into a %s at %.0f takes %.1f (%.2f)" % [SimHorde.KINDS[int(r[0])], SimHorde.KINDS[int(r[1])], r[2], r[3], 99.0 - c.T.hd.worth])


func _broken() -> void:
	var c := _scene(FODDER, 6.0, 3)
	var S: SimState = c.S
	var T = c.T
	var f0: int = S.horde.felled
	_ok(_touch(c, 2400.0) and DirBodyHits.last == "broken", "toughness gone: it breaks open (%s)" % DirBodyHits.last)
	_ok(DirHorde.broken(T) and T.state == "juggled", "and it's in the air, beaten")
	_ok(absf(sqrt(T.jug.vx * T.jug.vx + T.jug.vy * T.jug.vy) - gave) < 1.0, "at the speed the hit gave it (%.0f of %.0f)" % [sqrt(T.jug.vx * T.jug.vx + T.jug.vy * T.jug.vy), gave])
	_ok(S.fighters.find(T) >= SimHorde.placeEnd(), "in a flight slot, so its place refills")
	_ok(int(S.horde.lane[0]) < S.tick + 1000000, "the swing it had started is off and its lane is free")
	_ok(DirHorde._tg(T, DirHorde.T_JA) == 1, "it counts for the player who sent the first body")
	var e = S.out.fx.filter(func(q): return q.type == "cue" and q.kind == "horde_break")
	_ok(e.size() == 1 and String(e[0].cause) == "body" and int(e[0].attacker) == 0, "horde_break says a body did it, and whose")
	_ok(S.horde.felled == f0, "it isn't counted felled yet")
	_play(S, 600, func(): return S.horde.felled >= f0 + 2)
	_ok(S.horde.felled == f0 + 2, "both are counted once, when they're down (%d)" % (S.horde.felled - f0))
	c = _scene(FODDER, 6.0, 2, 6.0, 0.7, 0.0, 1)
	_touch(c, 2400.0)
	_ok(DirHorde._tg(c.T, DirHorde.T_JA) == 2, "sent by the partner, it counts for the partner")
	_flights = false
	c = _scene()
	S = c.S
	f0 = S.horde.felled
	_touch(c, 2400.0)
	_ok(DirHorde.broken(c.T) and S.fighters[c.t] == c.T, "with no flight slots it flies in its own place")
	_play(S, 600, func(): return S.horde.felled >= f0 + 2)
	_ok(S.horde.felled == f0 + 2, "and both are counted once all the same (%d)" % (S.horde.felled - f0))
	_flights = true


func _knocked() -> void:
	for r in [[950.0, 1.01], [1450.0, 1.55]]:   # the slide: from the speed it's given to nothing over 16 ticks
		var c := _scene(FODDER, 40.0, 3)
		var S: SimState = c.S
		var x0: float = c.T.x
		var y0: float = c.T.y
		_ok(_touch(c, float(r[0])) and DirBodyHits.last == "knocked", "toughness left: knocked (%s, given %.1f body heights a second)" % [DirBodyHits.last, gave / BH])
		_ok(c.T.hd.phase == 5 and c.T.hd.at == 0 and c.T.hd.ln == -1 and int(S.horde.lane[0]) < S.tick + 1000000, "it reels, its swing is off and its lane is free")
		_ok(_cues(S).has("horde_knock"), "horde_knock is said")
		var end: int = c.T.hd.t
		_play(S, end - S.tick - 1)
		var d: float = sqrt(pow(SimWrap.sdx(x0, c.T.x), 2.0) + pow(c.T.y - y0, 2.0)) / BH
		_ok(absf(d - float(r[1])) < 0.15, "it slid %.2f body heights (%.2f)" % [d, r[1]])
		_play(S, 3)
		_ok(c.T.hd.phase != 5, "and it's back in the fight when the reel is over")


func _pushed() -> void:
	var c := _scene(BRUISER, 20.0, 3)
	var at: int = c.T.hd.at
	_ok(_touch(c, 905.0) and DirBodyHits.last == "pushed", "a big one given under 5 body heights a second is only pushed (%s, %.1f)" % [DirBodyHits.last, gave / BH])
	_ok(c.T.hd.phase == 3 and c.T.hd.at == at and c.T.rush == null and c.T.hd.worth < 20.0, "its swing still comes from where it stands, and its toughness went down (%.1f)" % c.T.hd.worth)
	_ok(_cues(c.S).has("horde_shrug"), "horde_shrug is said")
	c = _scene(BRUISER, 20.0, 3)
	_touch(c, 950.0)
	_ok(DirBodyHits.last == "knocked" and c.T.hd.at == 0, "given 5 it reels, and its swing is off (%s, %.1f)" % [DirBodyHits.last, gave / BH])
	c = _scene(FODDER, 20.0, 3)
	_touch(c, 1000.0, 60.0)
	_ok(DirBodyHits.last == "pushed" and c.T.hd.at != 0, "a small one that's only grazed is pushed too (%s, %.1f)" % [DirBodyHits.last, gave / BH])
	c = _scene(FODDER, 20.0, 2)
	var x0: float = c.T.x
	_touch(c, 1000.0, 60.0)
	_ok(c.T.hd.phase == 2 and c.T.rush != null and absf(SimWrap.sdx(x0, c.T.rush.px)) > 10.0, "one that's waiting gives way a little, and stays in the fight")
	c = _scene(BRUISER, 1.0, 3)
	_touch(c, 905.0)
	_ok(DirBodyHits.last == "broken", "one with too little toughness left breaks all the same (%s)" % DirBodyHits.last)


## Given 12 body heights a second or more with toughness left: it flies, lies 30 ticks, gets up and comes back, and can be hit all the while.
func _offFeet() -> void:
	_level = true
	var c := _scene(FODDER, 40.0, 3)
	_level = false
	_ok(_found, "there is a place on this planet with 18 body heights of level ground, no house and no water, to measure the fall on%s" % ("" if _found else ": NONE FOUND, so the distance below says nothing"))
	var S: SimState = c.S
	var T = c.T
	_ok(_touch(c, 2100.0) and DirBodyHits.last == "off its feet", "given %.1f body heights a second it's off its feet (%s)" % [gave / BH, DirBodyHits.last])
	_ok(T.state == "dropped" and absf(Vector2(T.vx, T.vy).length() - gave) < 1.0, "it flies at the speed the hit gave it")
	_ok(T.hd.at == 0 and T.hd.ln == -1 and int(S.horde.lane[0]) < S.tick + 1000000, "its swing is off and its lane is free")
	_ok(_cues(S).has("horde_knock") and S.out.fx.any(func(e): return e.type == "drop_start" and int(e.actor) == c.t), "horde_knock and the fall's drop_start are said")
	var x0: float = T.x
	var y0: float = T.y
	var v0 := PackedFloat64Array([T.vx, T.vy])
	_play(S, 240, func(): return DirOffFeet.lying(T))
	var t0: int = S.tick
	# How far the same throw goes before it's down at the height it landed at, by the fall's own numbers (SimFighter's drop: DROP_GRAV, and 0.55 of its speed kept a second). Measured on level
	# ground: where the match starts, a slope ahead of it ended the fall at 2.4 body heights (joined-15).
	var want: float = 0.0
	var fx: float = 0.0
	var fy: float = y0
	var n: int = 0
	while fy > T.y + 1.0 and n < 240:
		v0[1] -= SimFighter.DROP_GRAV * SimConst.DT
		v0[0] *= SimDetMath.pow(0.55, SimConst.DT)
		fx += v0[0] * SimConst.DT
		fy += v0[1] * SimConst.DT
		n += 1
	want = absf(fx) / BH
	var far: float = absf(SimWrap.sdx(x0, T.x)) / BH
	_ok(DirOffFeet.lying(T) and T.hd.phase == 5 and _found and want > 8.0 and absf(far - want) < 0.6, "it lands %.1f body heights off and lies there: as far as its speed carries it (%.1f) down to what it landed on, %.1f body heights below it (the ground there is %.1f below, and was %.1f below where it was hit)" % [far, want, (y0 - T.y) / BH, (y0 - WorldTerrain.groundY(S, T.x, T.z)) / BH, (y0 - WorldTerrain.groundY(S, x0, T.z)) / BH])
	var w: float = T.hd.worth
	_play(S, 60, func(): return T.hd.phase != 5)
	_ok(S.tick - t0 == 30 and T.hd.phase == 2 and T.state == "free" and not DirOffFeet.on(T), "it gets up after 30 ticks (%d), back in the fight" % (S.tick - t0))
	_ok(T.hd.worth == w and S.fighters[c.t] == T, "the landing took nothing, and it kept its place")
	S.fighters[0].y = maxf(S.fighters[0].y, T.y)
	_play(S, 240, func(): return DirBands.dist(T, S.fighters[int(S.horde.mark[c.t])]) < 6.0 * BH)
	_ok(DirBands.dist(T, S.fighters[int(S.horde.mark[c.t])]) < 6.0 * BH, "and it comes back to its player")
	for lie in [false, true]:   # struck in the air, and struck where it lies
		c = _scene(FODDER, 40.0, 2)
		S = c.S
		T = c.T
		_touch(c, 2100.0)
		_play(S, 240 if lie else 6, func(): return DirOffFeet.lying(T))
		DirHorde._ts(T, DirHorde.T_JA, 0)
		T.vx = 0.0   # (one flying the same way would close too slowly for a hit)
		_touch(c, 1300.0)
		_ok(DirBodyHits.last == "knocked" and T.state == "free" and T.rush != null and not DirOffFeet.on(T), "%s, a softer hit makes it reel from where it is (%s)" % ["lying there" if lie else "in the air", DirBodyHits.last])
		_touch(c, 2100.0)
		_ok(DirBodyHits.last == "off its feet" and T.state == "dropped", "and a hard one sends it off again")
		T.hd.worth = 1.0
		T.vx = 0.0
		_touch(c, 2100.0)
		_ok(DirHorde.broken(T) and T.state == "juggled" and not DirOffFeet.on(T), "and one that takes its last toughness breaks it open")
	# a grab's release (not built): the landing takes toughness, and the last of it breaks it where it lies
	for w0 in [20.0, 5.0]:
		c = _scene(FODDER, w0, 2)
		S = c.S
		T = c.T
		_ok(DirOffFeet.start(S, S.fighters[1], T, 1500.0, 300.0, 6.0) and T.hd.worth == w0, "sent with a landing that costs 6: nothing yet")
		_play(S, 240, func(): return T.hd.worth != w0 or DirHorde.broken(T))
		if w0 > 6.0:
			_ok(absf(T.hd.worth - 14.0) < 1e-6 and DirOffFeet.lying(T), "it's taken where it lands (%.1f left)" % T.hd.worth)
		else:
			_ok(DirHorde.broken(T) and T.jug.vy > 0.0 and DirHorde._tg(T, DirHorde.T_JA) == 2, "or it breaks there and pops up, for the player who sent it")
	var snap = null
	c = _scene(FODDER, 40.0, 2)
	S = c.S
	_touch(c, 2100.0)
	_play(S, 20)
	snap = NetSnapshot.take(S)
	var out: Array = []
	for _r in range(2):
		NetSnapshot.restore(S, snap)
		_play(S, 120)
		out.append(_hash(S))
	_ok(out[0] == out[1], "a flight like that from a saved moment plays the same, to the bit")


func _arriving() -> void:
	var c := _scene(FODDER, 20.0, 1)
	_ok(_touch(c, 2100.0) and c.T.hd.phase == 1 and c.T.hd.worth < 20.0, "one still on its way in is hurt and comes on")
	c = _scene(FODDER, 2.0, 1)
	_touch(c, 2100.0)
	_ok(DirHorde.broken(c.T), "or breaks, with its toughness gone")


func _skid() -> void:
	var c := _scene(FODDER, 6.0, 2, 0.0, 0.7, 0.5)
	c.M.slide = 1.0
	_ok(not _touch(c, 295.0), "along the ground: nothing at 295 units a second (%s)" % DirBodyHits.last)
	_ok(_touch(c, 305.0) and DirBodyHits.last == "broken", "at 305 it takes a heavy's toughness: a fresh small enemy breaks (%s)" % DirBodyHits.last)
	var deg: float = rad_to_deg(atan2(c.T.jug.vy, absf(c.T.jug.vx))) if c.T.jug != null else 0.0
	_ok(absf(deg - 75.0) < 0.5, "and pops up, at %.0f degrees" % deg)
	c = _scene(FODDER, 20.0, 2, 0.0, 0.7, 0.5)
	c.M.slide = 1.0
	_touch(c, 400.0)
	_ok(DirBodyHits.last == "knocked" and absf(c.T.hd.worth - 14.0) < 1e-6, "with toughness left it's knocked aside, for 6 (%s, %.1f)" % [DirBodyHits.last, 20.0 - c.T.hd.worth])
	c = _scene(FODDER, 6.0, 2, 0.0, 0.3, 1.1)
	c.M.slide = 1.0
	_ok(not _touch(c, 1200.0), "one over a body height up isn't touched (%s)" % DirBodyHits.last)


func _sentOn() -> void:
	var c := _scene(FODDER, 1.0, 5)
	var S: SimState = c.S
	DirHorde._break(S, S.fighters[1], c.T, 2, 0)
	SimJuggle.send(S, c.T, -100.0, 200.0)
	DirHorde._ts(c.T, DirHorde.T_JH, 3)
	var v0 := Vector2(c.T.vx, c.T.vy)
	_ok(_touch(c, 1500.0) and DirBodyHits.last == "sent on", "a beaten one in the air is sent on (%s)" % DirBodyHits.last)
	_ok((Vector2(c.T.jug.vx, c.T.jug.vy) - v0 - Vector2(gave, 0.0)).length() < 1.0, "by the push on top of its own way")
	_ok(DirHorde._tg(c.T, DirHorde.T_JH) == 3, "it isn't one of its six blows")
	_ok(DirHorde._tg(c.T, DirHorde.T_JA) == 1, "it counts for whoever sent the body that hit it")
	c = _scene(FODDER, 1.0, 5)
	DirHorde._break(c.S, c.S.fighters[1], c.T, 2, 0)
	c.T.vx = 1500.0
	_touch(c, 3000.0)
	_ok(absf(Vector2(c.T.jug.vx, c.T.jug.vy).length() - 2500.0) < 1.0, "and never faster than 2,500 (%.0f)" % Vector2(c.T.jug.vx, c.T.jug.vy).length())
	c = _scene(FODDER, 1.0, 5)
	DirHorde._break(c.S, c.S.fighters[1], c.T, 2, 0)
	c.T.state = "launched"
	c.T.vx = 1000.0
	c.T.vy = 0.0
	_paced(c.T, 0.5)
	_ok(_touch(c, 1500.0) and absf(c.T.jug.vx - 500.0 - gave) < 1.0, "one on a paced first leg goes on from the speed it shows: 1,000 shown as 500, and the push (%.0f)" % c.T.jug.vx)
	c = _scene(FODDER, 1.0, 5)
	DirHorde._break(c.S, c.S.fighters[1], c.T, 2, 0)
	c.T.jug.phase = SimJuggle.GROUND
	_ok(not _touch(c, 1500.0), "one lying on the ground isn't hit (%s)" % DirBodyHits.last)
	c = _scene(FODDER, 1.0, 5)
	DirHorde._break(c.S, c.S.fighters[1], c.T, 2, 0)
	DirHorde._ts(c.T, DirHorde.T_JC, 2)
	_ok(not _touch(c, 1500.0), "nor one waiting for a slam already pressed (%s)" % DirBodyHits.last)
	c = _scene(FODDER, 1.0, 5)
	DirHorde._break(c.S, c.S.fighters[1], c.T, 2, 0)
	DirHorde._ts(c.T, DirFinish.F_HE, S.tick + 8)
	_ok(not _touch(c, 1500.0), "nor one held still by a finish about to send it (%s)" % DirBodyHits.last)
	DirHorde._ts(c.T, DirFinish.F_HE, 0)
	c.T.state = "launched"
	DirHorde._ts(c.T, DirHorde.T_JSP, 1)
	_ok(not _touch(c, 1500.0), "nor one on its own way into a building (%s)" % DirBodyHits.last)


func _turned() -> void:
	for r in [[0.0, 0.0], [20.0, 20.0], [50.0, 30.0], [-50.0, -30.0]]:
		var c := _scene(FODDER, 1.0)
		_touch(c, 2400.0, float(r[0]))
		var deg: float = rad_to_deg(atan2(c.T.jug.vy, c.T.jug.vx))
		_ok(absf(deg - float(r[1])) < 0.1 and absf(Vector2(c.T.jug.vx, c.T.jug.vy).length() - gave) < 1.0, "touched %.0f degrees off its way, it leaves at %.1f, no slower" % [r[0], deg])
	var g := _scene(FODDER, 1.0, 2, 0.0, 0.7, 0.0)
	_touch(g, 2400.0)
	_ok(absf(rad_to_deg(atan2(g.T.jug.vy, absf(g.T.jug.vx))) - 20.0) < 0.1, "one standing on the ground leaves 20 degrees up")


## The struck body's damage, for Audio and the views: a landing's kind, so no fist is heard over the thud.
func _said() -> void:
	var c := _scene(FODDER, 20.0, 3)
	var draws: int = c.S.rng.a
	_touch(c, 1500.0)
	var e: Array = c.S.out.fx.filter(func(q): return q.type == "damage")
	_ok(e.size() == 1 and String(e[0].kind) == "impact" and int(e[0].victim) == c.t and int(e[0].attacker) == 0 and float(e[0].amount) > 0.0 and not e[0].number, "one damage event: kind impact, the struck one its victim, the sender its attacker")
	_ok(c.S.rng.a == draws, "and no random number is drawn for it")


## Sends into a building that meet somebody on the way: a hit like any other, and they still get there and do what was planned (the EP: 95 in 100).
func _arrives() -> void:
	var was: float = float(WorldBrunt.cfg().reachBH)
	WorldBrunt.cfg()["reachBH"] = 3.0
	var wasRoof: bool = WorldBrunt.roofOn()
	WorldBrunt.setRoof(true)   # (roof sends are off as the data ships)
	_town = true
	var edges: Array = []
	var c := _scene()
	for b in c.S.buildings:
		if b.alive and not WorldSettle.noTarget(b.landmark):
			edges.append(WorldBrunt.nearEdge(b, 1.0, 0.0))
	var n: int = 0
	var tries: int = 0
	var roofs: int = 0
	var slowed: int = 0   # ... of them that lose speed to the hit, and still get there
	var hits: int = 0
	var got: Dictionary = {"flown on": 0, "hit": 0, "hit, with no least speed": 0, "met by the contact": 0}
	var put: int = 0    # an enemy put in the way of the contact itself (sim/core/bodyhit.gd) ...
	var met: int = 0    # ... that it hit
	var there: int = 0  # ... and the sent one still got to its building
	var keeps: Array = []
	var worst: int = 0
	for q in range(400):
		if n >= 60:
			break
		var h: float = 1.5 + float(q % 4) * 2.5
		_at = SimWrap.wrap(float(edges[(q * 7) % edges.size()]) - (3.0 + float(q % 5) * 2.0) * BH)
		c = _scene(FODDER, 99.0, 2, h, 1.0)
		var S: SimState = c.S
		var A = S.fighters[0]
		A.tier = 1.0 + float(q % 3)
		A.face = 1.0
		var p: Dictionary = DirFinish._setPiece(S, A, c.M, q % 4, -90.0, 90.0, 1.0)
		if p.is_empty() or int(p.id) <= 0:
			continue
		DirFinish.go(S, A, c.M, DirFinish.INTO, false, int(p.id), q % 4, "B")
		if c.M.state != "launched" or c.M.aimB < 0:
			continue
		var b: int = c.M.aimB
		var snap = NetSnapshot.take(S)
		var said: Dictionary = {}
		var kept: float = 1.0
		var real: Array = [false, false]   # the contact's turn: one was put in the way, and was hit
		for how in got:
			NetSnapshot.restore(S, snap)
			S.bodyHitOn = false
			said[how] = ""
			var M = S.fighters[c.m]
			var T = S.fighters[c.t]
			for t in range(200):
				if t == 2 and how == "met by the contact" and M.state == "launched" and M.flightHits == 0:
					# where it will be once it's 1.2 body heights on: a send into a roof leaves the line's depth at once (houses stand behind it), so straight
					# ahead at its own depth is beside its way, and the contact is right to miss there (the trial's 42 of 57, 27 December 2026)
					var now = NetSnapshot.take(S)
					var from := PackedFloat64Array([M.x, M.y, M.z])
					T.x = SimWrap.wrap(M.x + 60000.0)   # (out of its way meanwhile)
					var to := from
					for _k in range(6):
						SimCore.step(S, [SimIntent.new(), SimIntent.new(), null, null, null])
						to = PackedFloat64Array([M.x, M.y, M.z])
						if SimDetMath.hypot(SimDetMath.hypot(SimWrap.sdx(from[0], to[0]), to[1] - from[1]), to[2] - from[2]) >= 1.2 * BH:
							break
					NetSnapshot.restore(S, now)
					M = S.fighters[c.m]
					T = S.fighters[c.t]
					T.x = SimWrap.wrap(to[0])
					T.y = to[1]
					T.z = to[2]
					S.bodyHitOn = true
					real[0] = true
				elif t == 2 and how != "flown on" and M.state == "launched" and M.flightHits == 0:
					var sp: float = SimDetMath.hypot(M.vx, M.vy)
					var least: float = DirBodyHits.leastSpeed(S, M) if how == "hit" else 0.0
					T.x = SimWrap.wrap(M.x + 0.8 * BH * M.vx / sp)
					T.y = M.y + 0.8 * BH * M.vy / sp
					var push: float = 0.6 * minf(sp, 3000.0)
					var yes: bool = DirBodyHits.bodyHit(S, M, T, PackedFloat64Array([push * M.vx / sp, push * M.vy / sp]), PackedFloat64Array([60.0 * M.vx / sp, 60.0 * M.vy / sp]))
					var keep: float = maxf(0.4, least / sp)   # (the contact's part: a square hit between equal weights, and never under the least speed)
					if how == "hit":
						tries += 1
						hits += 1 if yes else 0
						keeps.append(keep)
						kept = keep
					M.vx *= keep
					M.vy *= keep
				SimCore.step(S, [SimIntent.new(), SimIntent.new(), null, null, null])
				for e in S.out.fx:
					if (e.type == "building_hit" or e.type == "brunt") and int(e.b) == b and int(e.actor) == S.fighters.find(M) and said[how] == "":
						said[how] = String(e.kind) + "/" + String(e.text)   # (a wall says what became of the body in text, a roof only its kind)
					if e.type == "body_hit" and int(e.actor) == S.fighters.find(M) and int(e.target) == S.fighters.find(T):
						real[1] = true
				S.out.fx.clear()
				if said[how] != "" or M.out:
					break
		if said["flown on"] == "":
			worst += 1
			continue   # (it wouldn't have got there anyway)
		n += 1
		if String(p.name) == "ROOF SMASH":
			roofs += 1
			slowed += 1 if kept < 1.0 and said["hit"] == said["flown on"] else 0
		for how in got:
			got[how] += 1 if said[how] == said["flown on"] else 0
		put += 1 if real[0] else 0
		met += 1 if real[1] else 0
		there += 1 if real[1] and said["met by the contact"] == said["flown on"] else 0
	c.S.bodyHitOn = false
	keeps.sort()
	print("      %d sends that get there with nobody in the way, %d of them into a roof (%d that don't, left out); they keep %.2f / %.2f / %.2f of their speed (least, median, most)" % [n, roofs, worst, keeps[0] if keeps.size() > 0 else 0.0, keeps[keeps.size() / 2] if keeps.size() > 0 else 0.0, keeps[-1] if keeps.size() > 0 else 0.0])
	_ok(n >= 30 and hits == tries, "each one hits who's in its way (%d of %d)" % [hits, tries])
	_ok(n >= 30 and got["hit"] * 100 >= n * 95, "and still gets to its building and does what was planned: %d of %d" % [got["hit"], n])
	_ok(got["hit, with no least speed"] < got["hit"], "which it wouldn't at the speed it had left: %d of %d (the control)" % [got["hit, with no least speed"], n])
	_ok(roofs >= 10 and slowed * 2 > roofs, "one going into a roof is slowed too: %d of %d" % [slowed, roofs])
	_ok(put >= 30 and met * 10 >= put * 9, "the contact itself hits one that's put in a send's way: %d of %d" % [met, put])
	_ok(met >= 30 and there * 100 >= met * 95, "and the send still gets to its building and does what was planned: %d of %d (95 in 100)" % [there, met])
	c = _scene()
	_ok(DirBodyHits.leastSpeed(c.S, c.M) == 0.0, "a send with nothing planned has no least speed")
	_at = -1.0
	_town = false
	WorldBrunt.cfg()["reachBH"] = was
	WorldBrunt.setRoof(wasRoof)


func _again() -> void:
	var c := _scene(FODDER, 6.0, 3)
	var S: SimState = c.S
	var snap = NetSnapshot.take(S)
	var out: Array = []
	for _r in range(2):
		NetSnapshot.restore(S, snap)
		c.M = S.fighters[c.m]
		c.T = S.fighters[c.t]
		_touch(c, 2400.0)
		_play(S, 120)
		out.append(_hash(S))
	_ok(out[0] == out[1], "the same touch from a saved moment plays the same, to the bit")
