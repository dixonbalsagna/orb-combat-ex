extends SceneTree
## The grab in Pile-On, step 1 (docs/director/open-hand-build.md; sim/director/open_hand.gd; data/fight/horde.json grab): whom A takes, the reach, the
## hold's length, every way it ends, and the throw. Two players on a planet of the third generation, a few enemies put by hand, no walls (the "house" rows
## put them on) and no entrance.
## The pair's own rows are Simulation's (sim/core/tools/pair_check.gd); here it's taken, flown and let go for real.
##   godot --headless --path . --script res://sim/director/tools/open_hand_check.gd [-- --only=tap,reach,...] [--played]
## --played: every row with the walls and the finish as the data lies, for a run in Orb's state.
## Ends on the verdict line.

const BH: float = 75.0
const PLAYS: Dictionary = {"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3, "juggle": true, "hordeFlight": true, "pair": true, "power": true, "meet": true, "walls": false, "v2": [true, true], "bodyHit": true}
const FODDER: int = 1
const BRUISER: int = 2

var failed: int = 0
var checks: int = 0
var _bases: Dictionary = {}   # walls on or off -> [state, snapshot]
var _played: bool = false


func _init() -> void:
	DirInterrupt.data().target.enabled = true   # the kept target and the toughness by wave, as Orb plays it; the finish off: its hold has its own rows
	DirHorde.setToughForce(1)
	DirFinish.force = 0
	DirBlast.setPadForce(1)   # Controls' press.padAnswers: an A on a held guard is a plain A (without it LB and A never grab)
	DirOpenHand.setForce(1)
	_played = OS.get_cmdline_user_args().has("--played")
	if _played:
		DirFinish.force = -1
	print("      walls %s, finish %s, see-through %s" % [SimDepth.walls() if _played else "off but in the house rows", DirFinish.force, "a picture's, not read here"])
	var only: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = Array(a.substr(7).split(","))
	for r in [["tap", _tap], ["reach", _reach], ["who", _who], ["sum", _sum], ["throw", _throw], ["miss", _miss], ["blow", _blow], ["waits", _waits], ["hit", _hit], ["guard", _guard], ["drop", _dropped],
			["lt", _lt], ["beam", _beam], ["stolen", _stolen], ["over", _over], ["place", _place], ["house", _house], ["seam", _seam], ["rewind", _rewind], ["off", _off]]:
		if only.is_empty() or only.has(r[0]):
			print("-- " + r[0])
			(r[1] as Callable).call()
	print("      %d checks" % checks)
	print("OPEN HAND: %d check(s) failed" % failed)   # (the gate's verdict line: nothing after "failed")
	quit(1 if failed > 0 or checks == 0 else 0)


func _ok(good: bool, what: String) -> void:
	checks += 1
	print(("ok    " if good else "FAIL  ") + what)
	if not good:
		failed += 1


## A match with both players apart, at rest `h` body heights up, and no enemy: each row puts its own.
func _scene(h: float = 3.0, walls: bool = _played and SimDepth.walls()) -> SimState:
	if not _bases.has(walls):
		var B := SimCore.createSim()
		SimCore.newMatch(B, 21, {"p1": false, "p2": false}, PLAYS.merged({"walls": walls}, true))
		for _t in range(40):
			SimCore.step(B, [SimIntent.new(), SimIntent.new(), null, null, null])
		_bases[walls] = [B, NetSnapshot.take(B)]
	var S: SimState = _bases[walls][0]
	NetSnapshot.restore(S, _bases[walls][1])
	S.bodyHitOn = true
	var R = S.horde
	R.rest = 0
	R.wave = maxi(R.wave, 1)
	R.mix = PackedInt32Array([0, 0, 0])
	for k in range(SimHorde.seats, S.fighters.size()):
		if not S.fighters[k].out:
			DirHorde._away(S, k, "check")
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		S.fighters[k].hd.t = S.tick + 1000000   # no place refills
	R.up = 6   # (the wave never ends in a row)
	for q in range(2):
		var P = S.fighters[q]
		P.x = SimWrap.wrap(S.fighters[0].x + q * 40.0 * BH)
		P.y = SimFighter.floorFor(S, P, P.x, 0.0) + h * BH
		P.vx = 0.0
		P.vy = 0.0
		P.face = 1.0
		P.hd.at = 0
		P.hd.buf = 0
		DirHorde._ts(P, DirHorde.T_ON, 0)
	S.out.fx.clear()
	return S


## An enemy `dx`, `dy` body heights from player one, in the fight, its lane and swing out of the way until the row asks.
func _put(S: SimState, place: int, dx: float, dy: float = 0.0, worth: float = 6.0, kind: int = FODDER) -> int:
	var k: int = SimHorde.seats + place
	var A = S.fighters[0]
	SimHorde.fresh(S, k, String(SimHorde.packCfg(kind).fighter), SimWrap.wrap(A.x + dx * BH), 0.0)
	var f = S.fighters[k]
	f.out = false
	SimHorde.clearBody(f.hd)
	f.hd.kind = kind
	f.hd.worth = worth
	f.hd.phase = 5   # (reeling: it hangs still and swings at nobody)
	f.hd.t = S.tick + 1000000
	f.y = A.y + dy * BH
	S.horde.mark[k] = 0
	return k


## It's still on its way in: a long, slow entrance to where it is.
func _arriving(S: SimState, k: int) -> void:
	var f = S.fighters[k]
	var r := SimState.Rush.new()
	r.px = SimWrap.wrap(f.x + 10.0)
	r.py = f.y
	r.pz = f.z
	r.end = S.T + 10.0
	f.rush = r
	f.hd.phase = 1


## Its swing at player `q`, due in n ticks, from where it hangs.
func _swing(S: SimState, k: int, n: int, q: int = 0) -> void:
	var f = S.fighters[k]
	f.hd.phase = 3
	f.hd.at = S.tick + n
	f.hd.ln = 0
	S.horde.mark[k] = q
	S.horde.lane[q * SimHorde.places] = -1


func _in(press: String = "", mx: float = 0.0, my: float = 0.0, held: Array = []) -> SimIntent:
	var i := SimIntent.new()
	i.mx = mx
	i.my = my
	match press:
		"A":
			i.context = true
		"X":
			i.light = true
		"LB":
			i.guard = true
			i.guardPress = true
		"LT":
			i.dodge = true
	for h in held:
		i.set(h, true)
	return i


func _step(S: SimState, i: SimIntent = null, j: SimIntent = null) -> void:
	SimCore.step(S, [i if i != null else _in(), j if j != null else _in(), null, null, null])


func _grabs(S: SimState) -> Array:
	return S.out.fx.filter(func(e): return e.type == "cue" and String(e.kind) == "horde_grab").map(func(e): return [String(e.text), S.tick if int(e.tick) == 0 else int(e.tick)])


func _words(S: SimState) -> Array:
	return _grabs(S).map(func(g): return g[0])


func _said(S: SimState, kind: String, source: String) -> int:
	return S.out.fx.filter(func(e): return e.type == "cue" and String(e.kind) == kind and String(e.source) == source).size()


## A pressed now, then n more ticks with the stick at (mx, my).
func _grab(S: SimState, n: int, mx: float = 0.0, my: float = 0.0, held: Array = []) -> int:
	var t0: int = S.tick + 1
	_step(S, _in("A", mx, my, held))
	for _t in range(n):
		_step(S, _in("", mx, my, held))
	return t0


func _clean(S: SimState) -> bool:
	for f in S.fighters:
		if DirOpenHand.reaching(f) or DirOpenHand.holding(f) or DirOpenHand.held(f) or f.pr != null:
			return false
	return true


func _tap() -> void:
	var S := _scene()
	var k: int = _put(S, 0, 2.5)
	var M = S.fighters[k]
	var x0: float = S.fighters[0].x
	var t0: int = _grab(S, 45)
	var g: Array = _grabs(S)
	_ok(_words(S) == ["reach", "catch", "throw"], "a tap reaches, catches and throws (%s)" % [_words(S)])
	if g.size() == 3:
		_ok(int(g[1][1]) - t0 == 10, "the hand closes 10 ticks after the press (%d)" % (int(g[1][1]) - t0))
		_ok(absi(int(g[2][1]) - t0 - 30) <= 2, "and lets go by itself 30 after it (%d)" % (int(g[2][1]) - t0))
	_ok(DirHorde.broken(M), "6 toughness is what a throw takes: a fresh small enemy breaks open")
	_ok(_clean(S), "and nothing of the hold is left")
	_ok(absf(SimWrap.sdx(x0, S.fighters[0].x)) > 0.5 * BH, "the player flew on with it (%.1f body heights)" % (absf(SimWrap.sdx(x0, S.fighters[0].x)) / BH))
	S = _scene()
	k = _put(S, 0, 2.5, 0.0, 7.5)
	M = S.fighters[k]
	_grab(S, 31)
	_ok(DirOffFeet.on(M) and not DirHorde.broken(M), "with 7.5 left it flies and doesn't break")
	for _t in range(260):
		_step(S)
	_ok(not DirOffFeet.on(M) and not M.out and M.state == "free" and M.hd.phase >= 2 and M.hd.phase <= 4 and absf(M.hd.worth - 1.5) < 0.001, "it lands, pays its 6, gets up and is back in the fight (phase %d, %.1f left)" % [M.hd.phase, M.hd.worth])


func _reach() -> void:
	var near: int = 0
	var far: int = 0
	var n: int = 0
	for a in range(8):
		for d in [0.6, 1.5, 2.5, 3.2, 3.95]:
			var S := _scene(8.0)
			var u := Vector2(cos(a * PI / 4.0), sin(a * PI / 4.0))
			_put(S, 0, u.x * d, u.y * d)
			S.fighters[0].face = 1.0 if u.x >= -0.01 else -1.0
			_grab(S, 12)
			n += 1
			near += 1 if _words(S) == ["reach", "catch"] else 0
		for d in [4.5, 5.5]:
			var S := _scene(8.0)
			var u := Vector2(cos(a * PI / 4.0), sin(a * PI / 4.0))
			_put(S, 0, u.x * d, u.y * d)
			S.fighters[0].face = 1.0 if u.x >= -0.01 else -1.0
			_grab(S, 12)
			far += 1 if _words(S) == ["reach", "miss"] else 0
	_ok(near == n, "from 0.6 to 4 body heights, any way, it catches (%d of %d)" % [near, n])
	_ok(far == 16, "from 4.5 it misses (%d of 16)" % far)


func _held(S: SimState) -> int:
	var M = DirOpenHand.bodyOf(S, S.fighters[0])
	return S.fighters.find(M) if M != null else -1


func _who() -> void:
	var S := _scene(8.0)
	var a: int = _put(S, 0, 2.2)
	var b: int = _put(S, 1, 0.3, 3.0)
	DirHorde._setTarget(S, S.fighters[0], a, "press")
	_grab(S, 12, 0.0, 1.0)
	_ok(_held(S) == b, "it takes the one the left stick points at, before the target")
	_ok(S.horde.mark[0] == a, "and the target stays who it was")
	S = _scene(8.0)
	a = _put(S, 0, 3.5)
	b = _put(S, 1, 1.0)
	DirHorde._setTarget(S, S.fighters[0], a, "press")
	_grab(S, 12)
	_ok(_held(S) == a, "with the stick at rest, the target before a nearer one")
	S = _scene(8.0)
	a = _put(S, 0, -1.0)
	b = _put(S, 1, 2.5)
	S.horde.mark[0] = _put(S, 2, 3.6)   # (nobody's the target: the one marked is only whom the player faces)
	_grab(S, 12)
	_ok(_held(S) == b, "with no target, the nearest in front, not a nearer one behind")
	S = _scene(8.0)
	a = _put(S, 0, 1.5)
	DirOffFeet.start(S, S.fighters[1], S.fighters[a], 0.0, 0.0)
	b = _put(S, 1, 3.0)
	_grab(S, 12)
	_ok(_held(S) == b, "never one that's off its feet")
	S = _scene(8.0)
	a = _put(S, 0, 1.5)
	DirHorde._ts(S.fighters[a], DirOffFeet.T_OF, 2)   # (lying on water: its fall is over, so it's "free")
	b = _put(S, 1, 3.0)
	_grab(S, 12)
	_ok(_held(S) == b, "nor one lying on the water, whose fall is over")
	S = _scene(8.0)
	a = _put(S, 0, 1.5)
	_arriving(S, a)
	b = _put(S, 1, 3.0)
	_grab(S, 12)
	_ok(_held(S) == b, "never one still flying in")
	S = _scene(8.0)
	a = _put(S, 0, 2.0)
	S.fighters[1].x = SimWrap.wrap(S.fighters[0].x + 4.0 * BH)
	S.fighters[1].y = S.fighters[0].y
	S.fighters[1].face = -1.0
	_step(S, null, _in("A"))
	for _t in range(11):
		_step(S)
	var by2: bool = DirOpenHand.holderOf(S, S.fighters[a]) == S.fighters[1]
	_step(S, _in("A"))
	for _t in range(12):   # (the hand would have closed by now, and the partner's hold isn't over)
		_step(S)
	_ok(by2 and DirOpenHand.holderOf(S, S.fighters[a]) == S.fighters[1] and _held(S) < 0, "never the one a partner holds, and never the partner")


func _near(v: PackedFloat64Array, x: float, y: float, tol: float = 1.0) -> bool:
	return absf(v[0] - x) <= tol and absf(v[1] - y) <= tol


## The sum by itself: no match runs.
func _sum() -> void:
	var S := _scene(8.0)
	var M = S.fighters[_put(S, 0, 1.0)]
	var none := PackedFloat64Array()
	var right := PackedFloat64Array([1.0, 0.0])
	var left := PackedFloat64Array([-1.0, 0.0])
	var up := PackedFloat64Array([0.0, 1.0])
	var down := PackedFloat64Array([0.0, -1.0])
	_ok(_near(DirOpenHand.throwSpeed(S, M, 430.0, 0.0, right, true), 825.0, 0.0), "onward: all of the pair's speed and 395 more (825)")
	_ok(_near(DirOpenHand.throwSpeed(S, M, 430.0, 0.0, none, true), 825.0, 0.0), "the stick at rest is the way the pair flies")
	_ok(_near(DirOpenHand.throwSpeed(S, M, 430.0, 0.0, left, true), -653.0, 0.0), "thrown back: 0.6 of it turned round, and 395 (653)")
	_ok(_near(DirOpenHand.throwSpeed(S, M, 1750.0, 0.0, right, true), 2145.0, 0.0), "at 1,750 it leaves at 2,145")
	_ok(_near(DirOpenHand.throwSpeed(S, M, 2300.0, 0.0, right, true), 2500.0, 0.0), "the send never brings it past 2,500")
	_ok(_near(DirOpenHand.throwSpeed(S, M, 3000.0, 0.0, right, true), 3000.0, 0.0), "and never slows a faster pair")
	_ok(_near(DirOpenHand.throwSpeed(S, M, 430.0, 0.0, up, true), 430.0, 600.0), "up: 600, which climbs 4 body heights, and the pair's speed along the ground stays")
	_ok(_near(DirOpenHand.throwSpeed(S, M, 430.0, 0.0, up, false), 430.0, sqrt(2.0 * 1000.0 * 4.0 * BH)), "one with toughness left falls faster, so it leaves faster for the same 4")
	_ok(_near(DirOpenHand.throwSpeed(S, M, 430.0, 0.0, down, true), 430.0, -2000.0), "down: 2,000")
	var worst: float = 0.0
	for a in range(8):
		var u := PackedFloat64Array([cos(a * PI / 4.0), sin(a * PI / 4.0)])
		var v: PackedFloat64Array = DirOpenHand.throwSpeed(S, M, 430.0 * u[0], 430.0 * u[1], u, true)
		worst = maxf(worst, rad_to_deg(absf(Vector2(v[0], v[1]).angle_to(Vector2(u[0], u[1])))))
	_ok(worst < 0.01, "a pair flying the stick's way leaves exactly along it, all eight ways (%.2f degrees off)" % worst)
	M.y = SimFighter.floorFor(S, M, M.x, M.z) + 0.3 * BH
	var low: PackedFloat64Array = DirOpenHand.throwSpeed(S, M, 430.0, 0.0, right, true)
	_ok(absf(low[1] - 214.0) < 0.01 and absf(Vector2(low[0], low[1]).length() - 825.0) < 0.01, "near the ground a level throw is turned up to 214 a second and gains no speed (%.0f, %.0f)" % [low[0], low[1]])
	var back: PackedFloat64Array = DirOpenHand.throwSpeed(S, M, 430.0, 0.0, left, true)
	_ok(back[0] < 0.0 and absf(back[1] - 214.0) < 0.01, "and one thrown back too")
	_ok(DirOpenHand.throwSpeed(S, M, 430.0, 0.0, down, true)[1] < -1999.0, "but never one thrown down")
	M.y = SimFighter.floorFor(S, M, M.x, M.z) + 1.9 * BH
	_ok(DirOpenHand.throwSpeed(S, M, 430.0, 0.0, right, true)[1] == 0.0, "from 1.9 body heights up it needs no lift")


func _throw() -> void:
	for row in [["right", 1.0, 0.0], ["left", -1.0, 0.0], ["up", 0.0, 1.0], ["down", 0.0, -1.0]]:
		for worth in [6.0, 12.0]:
			var S := _scene(8.0)
			var M = S.fighters[_put(S, 0, 1.0, 0.0, worth)]
			_step(S, _in("A"))
			for _t in range(28):
				_step(S)
			var pv := Vector2(S.fighters[0].vx, S.fighters[0].vy)
			var n: int = 0
			while DirOpenHand.held(M) and n < 6:
				_step(S, _in("", row[1], row[2]))
				n += 1
			var v := Vector2(M.vx, M.vy)
			var good: bool = v.x * row[1] > 100.0 if row[2] == 0.0 else v.y * row[2] > 400.0
			_ok(good and _words(S) == ["reach", "catch", "throw"], "%s, %.0f toughness: it leaves that way (%.0f, %.0f from a pair at %.0f, %.0f)" % [row[0], worth, v.x, v.y, pv.x, pv.y])
			_ok(DirHorde.broken(M) == (worth <= 6.0), "... %s" % ("broken open" if worth <= 6.0 else "with the rest of its toughness"))
			if worth <= 6.0 and row[0] == "down":
				_ok(M.jug != null and (int(M.jug.phase) == SimJuggle.SLAM or int(M.jug.phase) == SimJuggle.SLAMMED), "... as the slam a down strike gives")


func _miss() -> void:
	var S := _scene()
	_grab(S, 11)
	_ok(_words(S) == ["reach", "miss"], "with nobody in reach the hand goes out and closes on nothing (%s)" % [_words(S)])
	_step(S, _in("A"))
	_ok(_said(S, "press_refused", "cooling") == 1, "A is refused while the player is open")
	_step(S, _in("X"))
	var early: bool = S.fighters[0].hd.at != 0
	for _t in range(20):
		_step(S)
	_ok(not early and S.out.fx.any(func(e): return e.type == "cue" and String(e.kind) == "horde_blow"), "an X pressed meanwhile waits, and is thrown after")
	S = _scene()
	_grab(S, 31)
	S.out.fx.clear()
	_step(S, _in("A"))
	_ok(_words(S) == ["reach"], "after 20 ticks A reaches again: a miss needs no blow first")
	S = _scene()
	var k: int = _put(S, 0, 6.0)
	_grab(S, 12, 0.0, 0.0, ["guard"])
	var hp: float = S.fighters[0].hp
	S.fighters[k].x = SimWrap.wrap(S.fighters[0].x + 0.8 * BH)
	S.fighters[k].y = S.fighters[0].y
	_swing(S, k, 2)
	for _t in range(4):
		_step(S, _in("", 0.0, 0.0, ["guard"]))
	_ok(_said(S, "horde_pack", String(S.fighters[k].keys)) > 0 and S.fighters[0].hp < hp and not S.out.fx.any(func(e): return e.type == "cue" and String(e.kind) == "horde_pack" and String(e.text) in ["guarded", "blocked"]), "open: a guard held all along stops nothing")


func _blow() -> void:
	var S := _scene()
	_put(S, 0, 1.5)
	_grab(S, 40)
	var k: int = _put(S, 1, 1.0, 0.0, 50.0)
	S.fighters[k].y = S.fighters[0].y
	S.out.fx.clear()
	_step(S, _in("A"))
	_ok(_words(S).is_empty() and _said(S, "press_refused", "horde_grab_blow") == 1, "after a hold, A is refused until a blow has landed")
	_step(S, _in("X"))
	for _t in range(30):
		_step(S)
	var hit: bool = S.out.fx.any(func(e): return e.type == "cue" and String(e.kind) == "horde_blow" and String(e.text) == "land")
	S.out.fx.clear()
	_step(S, _in("A"))
	_ok(hit and _words(S) == ["reach"], "an X that lands, and it's ready again")


func _waits() -> void:
	var S := _scene()
	_put(S, 0, 1.0, 0.0, 50.0)
	_step(S, _in("X"))
	_step(S)
	var going: bool = S.fighters[0].hd.at != 0
	_step(S, _in("A"))
	var held_off: bool = _words(S).is_empty()
	for _t in range(60):
		_step(S)
	var land: int = -1
	var reach: int = -1
	for i in range(S.out.fx.size()):
		var e = S.out.fx[i]
		if e.type == "cue" and String(e.kind) == "horde_blow" and String(e.text) == "land" and land < 0:
			land = i
		if e.type == "cue" and String(e.kind) == "horde_grab" and reach < 0:
			reach = i
	_ok(going and held_off and land >= 0 and reach > land, "an A pressed while a blow is on its way waits for it, then reaches")


func _hit() -> void:
	for hold in [false, true]:
		var S := _scene()
		var M = S.fighters[_put(S, 0, 2.0)]
		var w0: float = M.hd.worth
		var k: int = _put(S, 1, 9.0)
		_grab(S, 15 if hold else 3)
		S.fighters[k].x = SimWrap.wrap(S.fighters[0].x + 0.9 * BH)   # (in front: an unwarned blow from behind misses by rule)
		S.fighters[k].y = S.fighters[0].y
		_swing(S, k, 1)
		_step(S)
		_step(S)
		_ok(_words(S) == (["reach", "catch", "drop"] if hold else ["reach", "lost"]), "a blow that lands on you %s (%s)" % ["breaks the hold: they fall" if hold else "stops the reach", _words(S)])
		_ok(_clean(S) and absf(M.hd.worth - w0) < 0.001 and (DirOffFeet.on(M) == hold), "... it costs them nothing, and nothing of the grab is left")


func _guard() -> void:
	var S := _scene()
	_put(S, 0, 2.0)
	for _t in range(30):
		_step(S, _in("", 0.0, 0.0, ["guard"]))
	var before: bool = S.fighters[0].act.guardSince >= 0
	_step(S, _in("A", 0.0, 0.0, ["guard"]))
	var down: bool = true
	for _t in range(28):
		_step(S, _in("", 0.0, 0.0, ["guard"]))
		down = down and S.fighters[0].act.guardSince < 0 and S.fighters[0].stance != 1.0
	_ok(before and down and _words(S) == ["reach", "catch"], "LB held all along: the guard is down from the press on, and it drops nobody (%s)" % [_words(S)])
	for _t in range(3):
		_step(S, _in("", 0.0, 0.0, ["guard"]))
	var P = S.fighters[0]
	_ok(_words(S).back() == "throw" and P.act.guardSince >= 0 and S.tick - P.act.guardSince > DirHorde.blockTicks(), "after the throw it's back by itself, as an ordinary guard and no perfect block")


func _dropped() -> void:
	var S := _scene()
	var M = S.fighters[_put(S, 0, 2.0)]
	_grab(S, 14)
	_step(S, _in("LB"))
	_ok(_words(S) == ["reach", "catch", "drop"] and DirOffFeet.on(M) and absf(M.hd.worth - 6.0) < 0.001, "a fresh LB drops them, at no cost to them")
	_ok(S.fighters[0].act.guardSince == S.tick - 1 or S.fighters[0].act.guardSince == S.tick, "and the same press raises the guard")
	S = _scene()
	M = S.fighters[_put(S, 0, 2.0)]
	_grab(S, 4)
	_step(S, _in("LB"))
	_ok(_words(S) == ["reach", "lost"] and _clean(S) and S.fighters[0].rush == null, "in the tell it calls the grab off")


func _lt() -> void:
	var S := _scene()
	_put(S, 0, 2.0)
	var k: int = _put(S, 1, 9.0)
	_grab(S, 14)
	S.fighters[k].x = SimWrap.wrap(S.fighters[0].x + 0.9 * BH)
	S.fighters[k].y = S.fighters[0].y
	_swing(S, k, 2)
	_step(S, _in("LT"))
	var kept: bool = DirOpenHand.holding(S.fighters[0])
	_step(S)
	_step(S)
	_ok(kept, "LT in a hold drops nobody")
	_ok(S.out.fx.any(func(e): return e.type == "cue" and String(e.kind) == "horde_pack" and String(e.text) == "hit") and not S.out.fx.any(func(e): return e.type == "cue" and String(e.kind) == "horde_pack" and String(e.text) == "dodged"), "and dodges no blow")


func _rb(start: bool) -> SimIntent:
	var i := SimIntent.new()
	i.mode = 0
	i.rsStart = start
	i.rsHeld = true
	i.rsMask = DirStick.RB
	i.stanceMask |= DirStick.RB
	i.rsDir = SimStrikeRead.RIGHT
	return i


func _beam() -> void:
	DirBeamSpace.setForce(1)
	DirBeamMove.setForce(1)
	DirBeamAim.setForce(1)
	DirHorde.setBeamsForce(1)
	_ok(DirHorde.beamsOn(), "the stick's beam is on in Pile-On")
	var S := _scene(6.0)
	_put(S, 0, 2.0)
	_grab(S, 14)
	_step(S, _rb(true))
	_step(S, _rb(false))
	var none: bool = DirStick._g(S.fighters[0], DirStick.ST_ON) == 0 and S.fighters[0].beamCharge == null
	for _t in range(20):
		_step(S, _rb(false))
	_ok(none and DirStick._g(S.fighters[0], DirStick.ST_ON) == 0 and S.beams.is_empty() and _said(S, "stick_refused", "busy") == 0 and _words(S) == ["reach", "catch", "throw"], "holding somebody, no beam starts from the stick with RB: it lets go as any blow does")
	S = _scene(6.0)
	_put(S, 0, 2.0)
	_grab(S, 3)
	_step(S, _rb(true))
	_ok(_said(S, "stick_refused", "busy") == 1 and DirStick._g(S.fighters[0], DirStick.ST_ON) == 0, "while the hand reaches a beam is refused, and says so")
	S = _scene(6.0)
	_put(S, 0, 2.0)
	_step(S, _rb(true))
	for _t in range(6):
		_step(S, _rb(false))
	var charging: bool = DirStick._g(S.fighters[0], DirStick.ST_ON) == 3
	var i := _rb(false)
	i.context = true
	_step(S, i)
	_ok(charging and _words(S).is_empty() and _said(S, "press_refused", "busy") == 1, "while a beam charges A is refused, and says so")
	S = _scene(6.0)
	_put(S, 0, 2.0)
	_grab(S, 14)
	i = _in("A")
	i.mode = 1
	_step(S, i)
	_ok(_said(S, "press_refused", "busy") == 1 and DirOpenHand.holding(S.fighters[0]), "nor a mine: RB and A is refused while you hold somebody")
	DirBeamSpace.setForce(-1)
	DirBeamMove.setForce(-1)
	DirBeamAim.setForce(-1)
	DirHorde.setBeamsForce(-1)


func _stolen() -> void:
	var S := _scene()
	var M = S.fighters[_put(S, 0, 2.0, 0.0, 50.0)]
	_grab(S, 14)
	var Q = S.fighters[1]
	Q.x = SimWrap.wrap(M.x + 1.0 * BH)
	Q.y = M.y
	Q.face = -1.0
	_step(S, null, _in("X"))
	var n: int = 0
	while DirOpenHand.held(M) and n < 14:
		_step(S)
		n += 1
	_ok(_words(S) == ["reach", "catch", "lost"] and _clean(S), "a partner's blow takes them out of your hands (%s)" % [_words(S)])
	_ok(not DirOffFeet.on(M) and M.hd.phase == 5 and M.hd.worth < 50.0, "and that blow decides what they do")
	S = _scene(8.0)   # the core lets go by itself, and the director was told nothing
	M = S.fighters[_put(S, 0, 2.0, 0.0, 12.0)]
	_grab(S, 16)
	var v0: float = M.vx
	S.fighters[0].state = "launched"
	S.fighters[0].vx = -3000.0
	S.fighters[0].vy = 1500.0
	_step(S)
	_step(S)
	_ok(_words(S) == ["reach", "catch", "drop"] and _clean(S) and DirOffFeet.on(M) and absf(M.vx - v0) < 200.0, "a holder sent flying lets go, and they fall at the pair's own speed (%d, was %d)" % [roundi(M.vx), roundi(v0)])
	S = _scene(8.0)
	M = S.fighters[_put(S, 0, 2.0, 0.0, 12.0)]
	_grab(S, 16)
	var r := SimState.Rush.new()
	r.px = SimWrap.wrap(M.x + 4.0 * BH)
	r.py = M.y
	r.pz = M.z
	r.end = S.T + 0.5
	M.rush = r
	_step(S)
	_ok(_words(S) == ["reach", "catch", "lost"] and _clean(S) and M.rush == r and not DirOffFeet.on(M), "one that something else moves is only let go of (%s)" % [_words(S)])


func _over() -> void:
	var S := _scene()
	_put(S, 0, 2.0)
	_grab(S, 14)
	DirHorde._down(S, S.fighters[0])
	_ok(_clean(S) and _words(S).back() == "drop", "going down lets go")
	S = _scene()
	var M = S.fighters[_put(S, 0, 2.0)]
	_grab(S, 14)
	DirHorde._end(S, 3)
	_ok(_clean(S) and _words(S).back() == "lost" and not DirOffFeet.on(M), "the run's end lets go of them where they are")
	S = _scene()
	M = S.fighters[_put(S, 0, 2.0)]
	_grab(S, 14)
	DirOpenHand.cut(S, S.fighters[0], true)
	S.fighters[0].out = true
	_ok(_clean(S) and DirOffFeet.on(M), "a player who leaves lets go first")
	S = _scene()
	M = S.fighters[_put(S, 0, 2.0)]
	_grab(S, 14)
	S.fighters[0].hd.phase = 7   # the holder stops being asked, and nobody of the director's ended the hold
	S.fighters[0].state = "down"
	for _t in range(5):
		_step(S)
	_ok(M.hd.phase <= 4, "a body whose holder is gone unsaid is back in the fight by itself")


## The held one keeps its place and swings at nobody, and the partner beside them is left alone.
func _place() -> void:
	var S := _scene(6.0)
	var k: int = _put(S, 0, 2.0, 0.0, 12.0)
	var M = S.fighters[k]
	var Q = S.fighters[1]
	Q.x = SimWrap.wrap(S.fighters[0].x + 1.0 * BH)
	Q.y = S.fighters[0].y + 0.4 * BH
	_swing(S, k, 200)   # (it was winding up when the hand closed)
	for _t in range(3):   # (the partner drifts to rest first)
		_step(S)
	var at := Vector2(Q.x, Q.y)
	var hp: float = Q.hp
	_step(S, _in("A"))
	var still: bool = true
	var swings: int = 0
	for t in range(29):
		_step(S)
		if t >= 10:
			still = still and S.fighters[k] == M and not M.out and M.hd.phase == 5
			swings += 1 if M.hd.at != 0 or M.hd.ln >= 0 else 0
	_ok(DirOpenHand.held(M) and still and swings == 0, "held, it keeps its place and no swing comes from it")
	_ok(absf(absf(SimWrap.sdx(S.fighters[0].x, M.x)) - SimPair._gap) < 0.5 and absf(M.y - S.fighters[0].y) < 0.5, "and the two fly as one: %d apart and level" % roundi(absf(SimWrap.sdx(S.fighters[0].x, M.x))))
	_ok(absf(SimWrap.sdx(at.x, Q.x)) < 1.0 and absf(Q.y - at.y) < 1.0 and Q.hp == hp and Q.state == "free", "a partner in the way is neither moved nor hurt")


## A front-row house on dry, level ground with nothing else before it (Simulation's pair_check finds its own the same way): its index, or -1.
func _front(S: SimState) -> int:
	for i in range(S.buildings.size()):
		var b = S.buildings[i]
		var back: float = -b.z - SimBox.halfZ(b)
		if not b.alive or WorldBrunt.sizeClass(b) != 0 or WorldSettle.noTarget(b.landmark) or back <= float(WorldLanes.body()[2]) or back > 3.0 * BH:
			continue
		var near: float = WorldBrunt.nearEdge(b, 1.0, 0.0)
		var from_: float = SimWrap.wrap(near - 12.0 * BH)
		var level: bool = not WorldTerrain.seaAt(S, from_) and WorldStructures.along(S, from_, SimWrap.wrap(near - 1.0), float(WorldLanes.body()[0])).filter(func(j): return j != i and -S.buildings[j].z - SimBox.halfZ(S.buildings[j]) <= 3.0 * BH).is_empty()
		for k in range(25):
			level = level and absf(WorldTerrain.groundY(S, SimWrap.wrap(from_ + 0.5 * BH * k)) - WorldStructures.baseY(S, b)) < 60.0
		if level:
			return i
	return -1


## Both players' scene with player one `short` body heights before that house and one enemy `off` ahead of them; `line`: the house is brought onto the fight's line.
func _atHouse(short: float, off: float, line: bool, worth: float) -> Dictionary:
	var bi: int = _front(_scene(0.6, true))
	if bi < 0:
		return {}
	var S := _scene(0.6, true)
	var b = S.buildings[bi]
	var face: float = WorldBrunt.nearEdge(b, 1.0, 0.0)
	if line:
		if b._h != null and not b._h.bZ.is_empty():
			b._h.bZ[b._i] = 0.0
		else:
			b.z = 0.0
	var A = S.fighters[0]
	A.x = SimWrap.wrap(face - short * BH)
	A.y = SimFighter.floorFor(S, A, A.x, 0.0) + 0.6 * BH
	S.fighters[1].x = SimWrap.wrap(A.x - 40.0 * BH)
	return {"S": S, "b": bi, "face": face, "k": _put(S, 0, off, 0.0, worth)}


func _inside(S: SimState, f) -> bool:
	return f.interior != null or DirHorde._insideBuilding(S, f)


## Walls on, a house ahead: the carry never puts anybody in it. A beaten enemy thrown from a pair flown flat out (LT held) goes through it. One thrown from
## a standstill (825) passes in front of a front-row house, which counts from 900 (WorldBrunt.reachHit), and bounces off one that stands on the fight's line.
## One with toughness left stops at that one's face (docs/design/the-open-hand.md section 4). Thrown at 900 or more it should break the house: that's step 2,
## and what happens today is printed.
func _house() -> void:
	var was: float = float(WorldBrunt.cfg().reachBH)
	WorldBrunt.cfg()["reachBH"] = 3.0   # (a front-row house counts for a sent body: brunt.json, 0 as the data ships, 3 in Orb's state)
	for line in [false, true]:
		var where: String = "a house on the fight's line" if line else "a front-row house, behind the line"
		for worth in [6.0, 12.0]:
			for row in [[0.0, 3.5, false], [0.0, 6.0, false], [3500.0, 6.0, false], [3500.0, 11.0, true]]:
				var c := _atHouse(row[1], 3.4 if row[0] > 0.0 else 1.0, line, worth)
				if c.is_empty():
					_ok(false, "a front-row house on level ground")
					return
				var S: SimState = c.S
				var A = S.fighters[0]
				var M = S.fighters[c.k]
				var lt: Array = ["dash"] if row[0] > 0.0 else []   # (flat out, LT stays down to the throw)
				A.vx = row[0]
				_step(S, _in("A", 1.0, 0.0, lt))
				var held: int = 0
				var wrong: int = 0
				var words: Array = []
				var hit: String = ""
				var fell: int = 0
				var back: float = 0.0   # the fastest it goes back the way it came, once it has met a house
				var threw: int = -1
				var pair: float = 0.0
				var out: float = 0.0
				var far: float = -INF
				for t in range(140):
					S.out.fx.clear()
					_step(S, _in("", 1.0, 0.0, lt) if threw < 0 else _in())
					words.append_array(_words(S))
					held += 1 if DirOpenHand.held(M) else 0
					pair = maxf(pair, absf(A.vx)) if DirOpenHand.held(M) else pair
					wrong += 1 if _inside(S, A) or (DirOpenHand.held(M) and _inside(S, M)) else 0
					if threw < 0 and words.has("throw"):
						threw = t
						out = SimDetMath.hypot(M.vx, M.vy)
					if hit != "" and M.jug != null:
						back = maxf(back, -M.jug.vx)
					far = maxf(far, SimWrap.sdx(c.face, M.x) / BH) if not M.out else far
					for e in S.out.fx:
						if threw < 0:
							continue
						if hit == "" and e.type == "building_hit":   # (whatever its slot: a beaten body changes places as it leaves)
							hit = "into a house %d ticks after the throw" % (t - threw)
						fell += 1 if e.type == "building_fall" else 0
				var say: String = "%s, %.1f body heights off, %.0f toughness, coming in at %.0f" % [where, row[1], worth, row[0]]
				_ok(held >= 15 and wrong == 0 and words.has("throw"), "%s: carried toward it for %d ticks at up to %.0f, and nobody ends up in it (%s)" % [say, held, pair, ", ".join(PackedStringArray(words))])
				var what: String = "leaves at %.0f, %s, %d fell; it gets %.1f body heights past the face" % [out, hit if hit != "" else "meets no house", fell, far]
				if row[2] and worth <= 6.0:
					_ok(hit != "" and fell > 0, "... and the throw goes through it: " + what)
				elif row[0] == 0.0 and worth <= 6.0 and line:
					_ok(hit != "" and back > 50.0 and fell == 0 and far < 0.0, "... and the throw bounces off it, back at %.0f: %s" % [back, what])
				elif row[0] == 0.0 and line:
					_ok(fell == 0 and far < 0.0 and far > -1.0, "... and the throw stops at its face: " + what)
				elif row[0] == 0.0:
					_ok(hit == "" and far > 0.0, "... and the throw passes in front of it: " + what)
				else:
					print("      ... the throw: " + what)
	WorldBrunt.cfg()["reachBH"] = was


func _seam() -> void:
	var S := _scene(6.0)
	var A = S.fighters[0]
	A.x = SimWrap.wrap(-0.5 * BH)
	A.y = SimFighter.floorFor(S, A, A.x, 0.0) + 6.0 * BH
	var M = S.fighters[_put(S, 0, 2.0)]
	var apart: bool = absf(A.x - M.x) > 100.0 * BH
	_grab(S, 45)
	_ok(apart and _words(S) == ["reach", "catch", "throw"] and SimWrap.sdx(A.x, M.x) > 0.0, "across the planet's seam it's the same grab (%s)" % [_words(S)])


func _rewind() -> void:
	var S := _scene()
	_put(S, 0, 2.0, 0.0, 12.0)
	_grab(S, 17, 0.7, 0.7)
	var half = NetSnapshot.take(S)
	var ends: Array = []
	for _r in range(2):
		NetSnapshot.restore(S, half)
		for _t in range(60):
			_step(S, _in("", 0.7, 0.7))
		ends.append(str(SimHash.stateHash(S)))
	_ok(ends[0] == ends[1], "a hold saved half way and played again ends the same")


func _off() -> void:
	DirOpenHand.setForce(0)
	var S := _scene()
	_put(S, 0, 2.0)
	_step(S, _in("A"))
	_ok(_words(S).is_empty() and _said(S, "press_refused", "horde_grab") == 1, "with the switch off A is refused as before")
	DirOpenHand.setForce(1)
	S = _scene()
	S.bodyHitOn = false
	_put(S, 0, 2.0)
	_step(S, _in("A"))
	_ok(_words(S).is_empty() and _said(S, "press_refused", "horde_grab") == 1, "and with the body hits off")
	S = _scene()
	S.pairOn = false
	_put(S, 0, 2.0)
	_step(S, _in("A"))
	_ok(_words(S).is_empty() and _said(S, "press_refused", "horde_grab") == 1, "and with the pair off")
	S.pairOn = true
	var ends: Array = []
	for v in [0, 1]:   # the switch alone, and no A pressed: the same match to the bit
		DirOpenHand.setForce(v)
		S = _scene()
		_put(S, 0, 1.0, 0.0, 20.0)
		for t in range(120):
			_step(S, _in("X" if t % 25 == 3 else "", 0.4 if t % 50 < 25 else -0.4))
		ends.append(str(SimHash.stateHash(S)))
	_ok(ends[0] == ends[1], "nobody grabs: a match with the switch on is the one with it off")
	DirOpenHand.setForce(1)
