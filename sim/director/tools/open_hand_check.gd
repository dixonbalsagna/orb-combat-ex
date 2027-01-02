extends SceneTree
## The grab in Pile-On, step 1 (docs/director/open-hand-build.md; sim/director/open_hand.gd; data/fight/horde.json grab): whom A takes, the reach, the
## hold's length, every way it ends, and the throw. Two players on a planet of the third generation, a few enemies put by hand, no walls (the "house" rows
## put them on) and no entrance.
## The pair's own rows are Simulation's (sim/core/tools/pair_check.gd); here it's taken, flown and let go for real.
##   godot --headless --path . --script res://sim/director/tools/open_hand_check.gd [-- --only=tap,reach,...] [--played]
## --played: every row with the walls and the finish as the data lies, for a run in Orb's state.
##   --only=many [--catches=200]: whole runs on the big planet, one player and two, until so many catches: every catch has one end, and none lasts too long.
##   It takes long, so it's played only when asked for.
## Ends on the verdict line.

const BH: float = 75.0
const PLAYS: Dictionary = {"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3, "juggle": true, "hordeFlight": true, "pair": true, "power": true, "meet": true, "walls": false, "v2": [true, true], "bodyHit": true}
const FODDER: int = 1
const BRUISER: int = 2

var failed: int = 0
var checks: int = 0
var _bases: Dictionary = {}   # [walls on or off, planet] -> [state, snapshot, where player one stands]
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
			["lt", _lt], ["beam", _beam], ["stolen", _stolen], ["over", _over], ["place", _place], ["house", _house], ["seam", _seam], ["rewind", _rewind], ["off", _off],
			["ways", _ways], ["ram", _ram], ["swap", _swap], ["wait", _wait], ["newest", _newest], ["others", _others], ["water", _water], ["hole", _hole], ["low", _low]]:
		if only.is_empty() or only.has(r[0]):
			print("-- " + r[0])
			(r[1] as Callable).call()
	if only.has("many"):
		print("-- many")
		_many()
	print("      %d checks" % checks)
	print("OPEN HAND: %d check(s) failed" % failed)   # (the gate's verdict line: nothing after "failed")
	quit(1 if failed > 0 or checks == 0 else 0)


func _ok(good: bool, what: String) -> void:
	checks += 1
	print(("ok    " if good else "FAIL  ") + what)
	if not good:
		failed += 1


var _planet: int = 7   # the planet a scene is played on (the house rows look on others too: _frontAt)


## Lowest and highest ground from 6 bh behind x to 17 ahead, in bh from the ground at x; [INF, INF] with water or a roof in it.
func _ground(S: SimState, x: float) -> Array:
	var g0: float = WorldTerrain.groundY(S, x, 0.0)
	var lo: float = 0.0
	var hi: float = 0.0
	for j in range(-6, 18):
		var tx: float = SimWrap.wrap(x + float(j) * BH)
		var g: float = WorldTerrain.groundY(S, tx, 0.0)
		if WorldTerrain.seaAt(S, tx) or SimJuggle._surface(S, tx, g + 40.0 * BH, 0.0) > g + 1.0:
			return [INF, INF]
		lo = minf(lo, (g - g0) / BH)
		hi = maxf(hi, (g - g0) / BH)
	return [lo, hi]


## Where player one stands in a scene: the planet's own starting place if its ground is level enough (2 bh up or down at most), or else the nearest open place that
## is. The starting places move with every bake of the planets, and a row that puts an enemy at the player's height needs no hill in the way. Printed.
func _stage(S: SimState) -> float:
	var x0: float = S.fighters[0].x
	var a: Array = _ground(S, x0)
	var said: String = "water or a roof in it" if a[0] == INF else "%.1f to %.1f bh" % a
	for i in range(1200):
		var x: float = SimWrap.wrap(x0 + float((i + 1) / 2) * (2.0 if i % 2 == 1 else -2.0) * BH)
		var b: Array = _ground(S, x)
		if b[0] >= -2.0 and b[1] <= 2.0:
			print("      the stage on planet %d: the start's ground goes %s; the rows stand %s, ground %.1f to %.1f bh" % [_planet, said, "there" if i == 0 else "%.0f bh off" % (SimWrap.sdx(x0, x) / BH), b[0], b[1]])
			return x
	print("      the stage on planet %d: the start's ground goes %s, and no level place was found: the rows stand at the start" % [_planet, said])
	return x0


## A match with both players apart, at rest `h` body heights up, and no enemy: each row puts its own.
func _scene(h: float = 3.0, walls: bool = _played and SimDepth.walls()) -> SimState:
	var key: Array = [walls, _planet]
	if not _bases.has(key):
		var B := SimCore.createSim()
		SimCore.newMatch(B, 21, {"p1": false, "p2": false}, PLAYS.merged({"walls": walls, "planet": _planet}, true))
		for _t in range(40):
			SimCore.step(B, [SimIntent.new(), SimIntent.new(), null, null, null])
		_bases[key] = [B, NetSnapshot.take(B), _stage(B)]
	var S: SimState = _bases[key][0]
	NetSnapshot.restore(S, _bases[key][1])
	S.fighters[0].x = _bases[key][2]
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


var _home: int = 0      # the planet with such a house, and which one it is; looked for once
var _homeAt: int = -1
func _frontAt() -> int:
	if _home == 0:
		for p in [7, 4, 5, 9, 1, 2, 3]:
			_home = p
			_planet = p
			_homeAt = _front(_scene(0.6, true))
			if _homeAt >= 0:
				break
		_planet = 7
		print("      the house rows: %s" % ("house %d on planet %d" % [_homeAt, _home] if _homeAt >= 0 else "no fitting house on seven planets"))
	return _homeAt


## Both players' scene with player one `short` body heights before that house and one enemy `off` ahead of them; `line`: the house is brought onto the fight's line.
func _atHouse(short: float, off: float, line: bool, worth: float) -> Dictionary:
	var bi: int = _frontAt()
	if bi < 0:
		return {}
	_planet = _home
	var S := _scene(0.6, true)
	_planet = 7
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
## and what happens today is printed. That one isn't beaten: it falls, lies, gets up and flies back to its place round the player, which can lie past the face, over the roof. So how far it
## gets is read while it's off its feet, and from the throw to the end it's never inside a standing house. Two guards keep it
## out while it falls: the walls' own contact (SimFighter.contactLine), and DirWalls.tick, which puts a body found inside a house out on the same tick. A row for the second one alone, and a control with both off,
## which has to get in.
func _house() -> void:
	var was: float = float(WorldBrunt.cfg().reachBH)
	WorldBrunt.cfg()["reachBH"] = 3.0   # (a front-row house counts for a sent body: brunt.json, 0 as the data ships, 3 in Orb's state)
	for line in [false, true]:
		var where: String = "a house on the fight's line" if line else "a front-row house, behind the line"
		for worth in [6.0, 12.0]:
			for row in [[0.0, 3.5, false, false], [0.0, 6.0, false, false], [3500.0, 6.0, false, false], [3500.0, 11.0, true, false], [0.0, 3.5, false, true, false], [0.0, 3.5, false, true, true]]:
				var blind: bool = row[3]   # a thrown one with toughness left, the walls' contact switched off as it leaves
				var both: bool = blind and row[4]   # ... and DirWalls leaves it alone too
				if blind and not (line and worth > 6.0):
					continue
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
				var flew: float = -INF   # the same while it's off its feet
				var within: int = 0      # the ticks after the throw it's inside a standing house
				var said: Array = ["", ""]   # when it's first inside one, and when it's first past the face
				var met: bool = false   # the hold ended because the pair met that house (_ram)
				for t in range(140):
					S.out.fx.clear()
					if both and threw >= 0:
						M.wallIn = -1   # (as one knocked in: DirWalls passes it by)
					_step(S, _in("", 1.0, 0.0, lt) if threw < 0 else _in())
					met = met or S.out.fx.any(func(e): return e.type == "cue" and String(e.kind) == "horde_grab" and String(e.cause) in ["wall", "house"])
					words.append_array(_words(S))
					held += 1 if DirOpenHand.held(M) else 0
					pair = maxf(pair, absf(A.vx)) if DirOpenHand.held(M) else pair
					wrong += 1 if _inside(S, A) or (DirOpenHand.held(M) and _inside(S, M)) else 0
					if threw < 0 and words.has("throw"):
						threw = t
						out = SimDetMath.hypot(M.vx, M.vy)
						SimFighter.wallsBlind = 1 if blind else 0
					if hit != "" and M.jug != null:
						back = maxf(back, -M.jug.vx)
					far = maxf(far, SimWrap.sdx(c.face, M.x) / BH) if not M.out else far
					if threw >= 0 and not M.out:
						var off: bool = DirOffFeet.on(M)
						flew = maxf(flew, SimWrap.sdx(c.face, M.x) / BH) if off else flew
						var h: float = (M.y - WorldStructures.baseY(S, S.buildings[c.b]) - WorldStructures.curH(S.buildings[c.b])) / BH
						var how: String = "%d ticks after the throw, %s, %s%s, %.1f bh over the roof" % [t - threw, "off its feet" if off else "on its feet", M.state, " on a rush" if M.rush != null else "", h]
						if _inside(S, M):
							within += 1
							said[0] = how if said[0] == "" else said[0]
						if SimWrap.sdx(c.face, M.x) > 0.0 and said[1] == "":
							said[1] = how
					for e in S.out.fx:
						if threw < 0:
							continue
						if hit == "" and e.type == "building_hit":   # (whatever its slot: a beaten body changes places as it leaves)
							hit = "into a house %d ticks after the throw" % (t - threw)
						fell += 1 if e.type == "building_fall" else 0
				var say: String = "%s, %.1f body heights off, %.0f toughness, coming in at %.0f" % [where, row[1], worth, row[0]]
				SimFighter.wallsBlind = 0
				if both:
					_ok(words.has("throw") and flew > 0.0 and within > 0, "  control, both guards off as it's thrown: off its feet it gets %.1f body heights past the face, and it's inside the house for %d ticks" % [flew, within])
					continue
				if blind:
					_ok(words.has("throw") and flew < 0.0 and within == 0, "  the walls' contact off as it's thrown: DirWalls alone keeps it out, off its feet it gets %.1f body heights past the face, and it's inside the house for %d ticks" % [flew, within])
					continue
				_ok((held >= 15 or met) and wrong == 0 and words.has("throw"), "%s: carried toward it for %d ticks at up to %.0f, and nobody ends up in it (%s)" % [say, held, pair, ", ".join(PackedStringArray(words))])
				var what: String = "leaves at %.0f, %s, %d fell; it gets %.1f body heights past the face" % [out, hit if hit != "" else "meets no house", fell, far]
				if row[2] and worth <= 6.0:
					_ok(hit != "" and fell > 0, "... and the throw goes through it: " + what)
				elif row[0] == 0.0 and worth <= 6.0 and line:
					_ok(hit != "" and back > 50.0 and fell == 0 and far < 0.0, "... and the throw bounces off it, back at %.0f: %s" % [back, what])
				elif row[0] == 0.0 and line:
					_ok(fell == 0 and flew < 0.0 and flew > -1.0 and within == 0, "... and the throw stops at its face: leaves at %.0f, %s, %d fell; off its feet it gets %.1f body heights past the face, and it's inside the house for %d ticks%s; by the end it has been %.1f past the face%s" % [out, hit if hit != "" else "meets no house", fell, flew, within, " (first: %s)" % said[0] if said[0] != "" else "", far, " (first: %s)" % said[1] if said[1] != "" else ""])
				elif row[0] == 0.0:
					_ok(hit == "" and far > 0.0, "... and the throw passes in front of it: " + what)
				else:
					print("      ... the throw: " + what + ("; off its feet %.1f, inside the house for %d ticks%s" % [flew, within, " (first: %s)" % said[0] if said[0] != "" else ""] if worth > 6.0 else ""))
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


# ---- every way out (Combat, 28 December 2026; docs/combat/pending/grab-ways-out)

## The switches and numbers a row was read under, so a green row can't hide that something was off.
func _under(S: SimState) -> String:
	var c: Dictionary = DirOpenHand.cfg()
	return "[grab %s, pair %s, juggle %s, body hits %s, tough %s, walls %s, meet %s, front row %s bh, finish %s, slide %s; hold %d, wait %d ticks%s]" % [DirOpenHand.on(S), S.pairOn, S.jugOn, S.bodyHitOn, DirHorde.toughOn(),
		S.wallsOn, S.meetOn, str(WorldBrunt.cfg().get("reachBH", 0.0)), DirFinish.on(S), DirFinish.slideOn(), int(c.holdTicks), int(c.get("waitTicks", -1)), "" if DirOpenHand.blind == "" else "; WITHOUT the mend: " + DirOpenHand.blind]


## The end of player `q`'s last grab: [the word, why, ticks since its catch], or empty while there's none.
func _endOf(S: SimState, q: int = 0) -> Array:
	var at: int = -1
	var out: Array = []
	for e in S.out.fx:
		if e.type != "cue" or String(e.kind) != "horde_grab" or int(e.actor) != q:
			continue
		var t: int = S.tick if int(e.tick) == 0 else int(e.tick)   # (said between two ticks: _grabs' own rule)
		if String(e.text) == "catch":
			at = t
			out = []
		elif String(e.text) != "reach" and at >= 0:
			out = [String(e.text), String(e.cause), t - at]
			at = -1
	return out


## Nobody is left between two things: no hold, no pair, the player answers again, and the enemy is back on its feet in the fight or counted down and gone.
## n: the ticks they get for it.
func _settles(S: SimState, M, n: int = 900) -> bool:
	var A = S.fighters[0]
	for _t in range(n):
		if _clean(S) and not DirOpenHand.opened(A) and (M.out or (M.state == "free" and M.hd.phase <= 5 and not DirOffFeet.on(M))):
			return true
		_step(S)
	return false


## Each cause against the same hold without it, which has to run to its time: so the row reads the cause and not the clock.
func _ways() -> void:
	var hold: int = int(DirOpenHand.cfg().holdTicks)
	var rows: Array = [
		["a fresh LB", "drop", "guard", func(S, _M): _step(S, _in("LB"))],
		["the player goes down", "drop", "holder", func(S, _M): DirHorde._down(S, S.fighters[0])],
		["the player is hit", "drop", "holder", func(S, _M): DirOpenHand.cut(S, S.fighters[0])],
		["the player is sent flying", "drop", "holder", func(S, _M): S.fighters[0].state = "launched"],
		["the partner's blow", "lost", "taken", func(S, M): DirHorde._spoil(S, M)],
		["the held one is beaten by the partner", "lost", "taken", func(S, M): DirHorde._break(S, S.fighters[1], M, 2, 0)],
		["the held one leaves the field", "lost", "taken", func(S, M): DirHorde._away(S, S.fighters.find(M), "check")],
		["the run is over", "lost", "run", func(S, _M): DirHorde._end(S, 3)]]
	for row in rows:
		var got: Array = []
		var settled: bool = false
		var none: Array = []
		var under: String = ""
		for cause in [true, false]:
			var S := _scene(8.0)
			var M = S.fighters[_put(S, 0, 2.0, 0.0, 50.0)]
			_grab(S, 14)
			under = _under(S)
			if not DirOpenHand.holding(S.fighters[0]):
				_ok(false, "%s: nobody was caught, so nothing was read %s" % [row[0], under])
				return
			if cause:
				(row[3] as Callable).call(S, M)
			for _t in range(3 if cause else hold + 3):
				if S.horde.over == 0:
					_step(S)
			if cause:
				got = _endOf(S)
				settled = S.horde.over != 0 or S.fighters[0].hd.phase == 7 or S.fighters[0].state != "free" or _settles(S, M)
				settled = settled and _clean(S)
			else:
				none = _endOf(S)
		_ok(got.size() == 3 and got[0] == row[1] and got[1] == row[2] and got[2] < hold and settled, "%s ends the hold: %s, and nobody stays stuck (%s) %s" % [row[0], got, settled, under])
		_ok(none == ["throw", "time", hold], "   ... and without it the same hold runs to its time: %s" % [none])
	var was = DirOpenHand.cfg().holdTicks
	for n in [hold, 40]:   # the time itself: the data's number is the most a hold lasts
		DirOpenHand.cfg().holdTicks = n
		var S := _scene(8.0)
		_put(S, 0, 2.0, 0.0, 50.0)
		_grab(S, 14 + n)
		_ok(_endOf(S) == ["throw", "time", n], "the most a hold lasts is the data's number: %s for %d %s" % [_endOf(S), n, _under(S)])
	DirOpenHand.cfg().holdTicks = was


## How far off the nearest level ground is, 13 body heights or more from every place tried: dry, no roof, from 1 body height behind the player to 12 before them no step over 1.5 units
## a column (32) and all of it within 6 of its start. Nowhere: the same with a tenth of a body height a column. NAN: none within 24,000 units.
func _toEven(S: SimState, tried: Array) -> float:
	for tol in [1.5, 0.1 * BH]:
		for k in range(6001):
			var sh: float = 8.0 * float((k + 1) / 2) * (1.0 if k % 2 == 1 else -1.0)
			var from: float = SimWrap.wrap(S.fighters[0].x + sh - BH)
			if tried.any(func(q): return absf(float(q) - sh) < 13.0 * BH):
				continue
			var g0: float = WorldTerrain.groundY(S, from, 0.0)
			var was: float = g0
			var even: bool = true
			var w: float = 0.0
			while even and w <= 13.0 * BH:
				var x: float = SimWrap.wrap(from + w)
				var g: float = WorldTerrain.groundY(S, x, 0.0)
				even = absf(g - was) <= float(tol) and absf(g - g0) <= 4.0 * float(tol) and not WorldTerrain.seaAt(S, x) and SimJuggle._surface(S, x, g + 40.0 * BH, 0.0) <= g + 1.0
				was = g
				w += SimConst.COL
			if even:
				return sh
	return NAN


## Moves both players sh units along the line, h body heights up.
func _shift(S: SimState, sh: float, h: float) -> void:
	for q in range(2):
		var P = S.fighters[q]
		P.x = SimWrap.wrap(P.x + sh)
		P.y = SimFighter.floorFor(S, P, P.x, 0.0) + h * BH


## Where the ground rows play: the stage's own place, then level ones, 6 at most. A place counts only if the fault shows there: without the mend the player stops.
func _groundSite(worth: float) -> Dictionary:
	var tried: Array = []
	var said: Array = []
	while tried.size() < 6:
		var sh: float = 0.0
		if not tried.is_empty():
			var L := _scene(3.0)
			sh = _toEven(L, tried)
			if is_nan(sh):
				break
		tried.append(sh)
		var r: Dictionary = _ramOne("ground", worth, "past", sh)
		var stops: bool = r.got.size() == 3 and r.got[1] == "ground" and float(r.after) >= 0.0 and float(r.after) < float(r.before) * 0.5
		said.append("%.0f units off: the pair at %d, the player at %d%s" % [sh, round(float(r.before)), round(float(r.after)), "" if bool(r.front) else ", the one let go not in front"])
		if stops:
			print("      the ground rows' stage, worth %.0f: place %d shows the fault: %s" % [worth, tried.size(), "; ".join(said)])
			return {"at": sh, "none": ""}
	print("      the ground rows' stage, worth %.0f: none of %d places shows the fault: %s" % [worth, tried.size(), "; ".join(said)])
	return {"at": 0.0, "none": "no stage: the fault showed at none of %d places: %s" % [tried.size(), "; ".join(said)]}


## One ram: what is met, by an enemy worth so much, with the mend or without it (blind), at units off the stage (the ground rows only). Empty: no house to meet.
func _ramOne(what: String, worth: float, blind: String, at: float) -> Dictionary:
	DirOpenHand.blind = blind
	var S: SimState
	var k: int
	var mx: float = 1.0
	var my: float = 0.0
	if what in ["time", "guard"]:
		S = _scene(10.0)
		k = _put(S, 0, 1.0, 0.0, worth)
		S.fighters[0].vx = 3500.0
	elif what == "ground":
		S = _scene(3.0)
		_shift(S, at, 3.0)
		k = _put(S, 0, 1.0, 0.0, worth)
		mx = 0.7
		my = -0.7
		S.fighters[0].vx = 1800.0   # (half of it is the pair's: down at 900 already, and across as fast)
		S.fighters[0].vy = -1800.0
	else:
		var c := _atHouse(9.0, 3.4, what == "wall", worth)
		if c.is_empty():
			return {}
		S = c.S
		k = c.k
		S.fighters[0].vx = 3500.0
	var A = S.fighters[0]
	var M = S.fighters[k]
	_step(S, _in("A", mx, my, ["dash"]))
	var before: float = 0.0   # the pair's speed the tick before the end
	var after: float = -1.0   # the player's, two ticks after it
	var n: int = 0
	var trace: String = ""
	var front: bool = true   # the one let go is the player's target and lies the way they push: else the easing has nobody to stop at
	for t in range(60):
		if DirOpenHand.holding(A):
			before = SimDetMath.hypot(A.vx, A.vy)
		_step(S, _in("LB" if what == "guard" and t == 14 else "", mx, my, ["dash"]))
		if not _endOf(S).is_empty():
			n += 1
			var O = SimRoster.opp(S, A)
			trace += " [tick +%d: %d, %d a second, %s, rush %s, stun %d, target %s %.1f bh off]" % [n - 1, round(A.vx), round(A.vy), A.state, A.rush != null, A.stunTicks, "the one let go" if O == M else "another", DirBands.dist(A, O) / BH]
			front = front and O == M and SimWrap.sdx(A.x, M.x) * mx + (M.y - A.y) * my > 0.0
			trace += " [it lies %.2f bh along and %.2f up]" % [SimWrap.sdx(A.x, M.x) / BH, (M.y - A.y) / BH]
			if n == 2:
				after = SimDetMath.hypot(A.vx, A.vy)
				break
	var got: Array = _endOf(S)
	var under: String = _under(S)
	var settled: bool = _settles(S, M) and not _inside(S, A)
	var said: String = "%s, %s, the pair at %d, the player at %d two ticks later, settled %s %s" % [got, "beaten" if worth <= 6.0 else "with toughness left", round(before), round(after), settled, under]
	print("      after it:" + trace)
	return {"got": got, "before": before, "after": after, "settled": settled, "said": said, "front": front, "trace": trace}


## Met at the pair's struck speed or more: the enemy goes on into it, the player flies on. Read with the mend and without.
func _ram() -> void:
	var was: float = float(WorldBrunt.cfg().reachBH)
	WorldBrunt.cfg()["reachBH"] = 3.0
	var sites: Dictionary = {}   # the ground rows' place by worth (_groundSite)
	for what in ["house", "wall", "ground", "time", "guard"]:   # (time: an ordinary throw in the air with LT held, nothing met; guard: LB drops them)
		for worth in [6.0, 50.0]:
			for blind in ["", "met", "past"]:   # (past: the dash's easing into its target, DirBands.arrive, takes the one just let go for one to stop at)
				if (blind == "met" and what in ["time", "guard"]) or (blind == "past" and what == "wall"):
					continue
				if what == "ground":
					if not sites.has(worth):
						sites[worth] = _groundSite(worth)
					if String(sites[worth].none) != "":
						_ok(false, "the ground row, %s, %s: %s" % ["beaten" if worth <= 6.0 else "with toughness left", "with the mend" if blind == "" else "without it (%s)" % blind, String(sites[worth].none)])
						continue
				var r: Dictionary = _ramOne(what, worth, blind, float(sites[worth].at) if what == "ground" else 0.0)
				if r.is_empty():
					_ok(false, "a house on level ground for the %s row" % what)
					continue
				var got: Array = r.got
				var before: float = r.before
				var after: float = r.after
				var settled: bool = r.settled
				var said: String = r.said
				var front: bool = r.front
				var trace: String = r.trace
				if blind == "past":
					_ok(got.size() == 3 and got[1] == what and after < before * 0.5, "   ... and without the mend the dash's easing stops them: %s%s" % ["" if front else "(NO STAGE for it: the one let go isn't in front of the player:%s) " % trace, said])
				elif blind == "":
					_ok(got.size() == 3 and got[1] == what and settled and (what == "wall" or after >= before * 0.5), "%s: the enemy goes on%s: %s" % ["thrown in the air" if what == "time" else ("dropped with LB" if what == "guard" else "met a " + what), "" if what == "wall" else " and the player flies on", said])
				else:
					_ok(got.size() < 3 or got[1] != what, "   ... and without the mend nobody notices: %s" % said)
	DirOpenHand.blind = ""
	WorldBrunt.cfg()["reachBH"] = was


## The held one's place is given to somebody else while the hand is closed, with nobody told.
func _swap() -> void:
	for blind in ["", "owner"]:
		DirOpenHand.blind = blind
		var S := _scene(8.0)
		var k: int = _put(S, 0, 2.0, 0.0, 50.0)
		_grab(S, 14)
		SimHorde.park(S.fighters[k])
		_put(S, 0, 6.0, 0.0, 50.0)
		var N = S.fighters[k]
		var y0: float = N.y
		_step(S)
		_step(S)
		var good: bool = _clean(S) and not DirOffFeet.on(N) and absf(N.y - y0) < 1.0 and _endOf(S).size() == 3 and _endOf(S)[1] == "gone"
		_ok(good == (blind == ""), "%s: %s, off its feet %s %s" % ["somebody new in the held one's place is left alone" if blind == "" else "   ... and without the mend they're dropped in its stead", _endOf(S), DirOffFeet.on(N), _under(S)])
	DirOpenHand.blind = ""


## An A that waits for a blow on its way, and the blow never comes.
func _wait() -> void:
	var most: int = int(DirOpenHand.cfg().get("waitTicks", 60))
	for blind in ["", "wait"]:
		DirOpenHand.blind = blind
		var S := _scene(8.0)
		_put(S, 0, 2.0, 0.0, 50.0)
		var A = S.fighters[0]
		A.hd.at = S.tick + 100000
		A.hd.t = S.tick + 100000
		_step(S, _in("A"))
		var began: bool = DirOpenHand._g(A, DirOpenHand.G_WAIT) != 0
		var n: int = 1
		while DirOpenHand._g(A, DirOpenHand.G_WAIT) != 0 and n < most + 30:
			A.hd.at = S.tick + 100000
			A.hd.t = S.tick + 100000
			_step(S)
			n += 1
		_ok(began and (absi(n - most) <= 2) == (blind == ""), "%s after %d ticks (it began to wait: %s) %s" % ["a grab that waits for a blow gives up" if blind == "" else "   ... and without the mend it still waits", n, began, _under(S)])
	DirOpenHand.blind = ""


## The newest press wins: anything pressed after an A that waits takes its place at once, and a second A waits its own time.
func _newest() -> void:
	for blind in ["", "newest"]:
		for what in ["guardPress", "dodge", "rsStart", "powerPress", "charge", "special", "A"]:
			if blind != "" and what == "rsStart":
				continue   # (the right stick clears it as a blow's press does, with or without this mend: only watched)
			DirOpenHand.blind = blind
			var S := _scene(8.0)
			_put(S, 0, 2.0, 0.0, 50.0)
			var A = S.fighters[0]
			var most: int = int(DirOpenHand.cfg().get("waitTicks", 60))
			A.hd.at = S.tick + 100000
			A.hd.t = S.tick + 100000
			_step(S, _in("A"))
			var began: bool = DirOpenHand._g(A, DirOpenHand.G_WAIT) != 0
			for _t in range(20):
				A.hd.at = S.tick + 100000
				A.hd.t = S.tick + 100000
				_step(S)
			var still: bool = DirOpenHand._g(A, DirOpenHand.G_WAIT) != 0
			var i := _in("A") if what == "A" else _in()
			if what == "special":
				i.special = 1
			elif what != "A":
				i.set(what, true)
			A.hd.at = S.tick + 100000
			A.hd.t = S.tick + 100000
			_step(S, i)
			var n: int = 1   # ticks it still waits after that press
			while DirOpenHand._g(A, DirOpenHand.G_WAIT) != 0 and n < most + 30:
				A.hd.at = S.tick + 100000
				A.hd.t = S.tick + 100000
				_step(S)
				n += 1
			var good: bool = began and still and (absi(n - most) <= 2 if what == "A" else n <= 2)
			_ok(good == (blind == ""), "%s%s after an A that waits: it waits %d more ticks (it waited before: %s, %s) %s" % ["" if blind == "" else "   ... and without the mend, ", what, n, began, still, _under(S)])
	DirOpenHand.blind = ""


## The dash still eases into everybody else: another enemy in front right after a throw stops them as it always did.
func _others() -> void:
	var S := _scene(10.0)
	var k: int = _put(S, 0, 1.0, 0.0, 50.0)
	var A = S.fighters[0]
	A.vx = 3500.0
	_step(S, _in("A", 1.0, 0.0, ["dash"]))
	for _t in range(60):
		if not _endOf(S).is_empty():
			break
		_step(S, _in("", 1.0, 0.0, ["dash"]))
	var got: Array = _endOf(S)
	var before: float = SimDetMath.hypot(A.vx, A.vy)
	DirHorde._away(S, k, "check")
	var e: int = _put(S, 1, 1.5, 0.0, 50.0)
	S.horde.mark[0] = e
	_step(S, _in("", 1.0, 0.0, ["dash"]))
	var after: float = SimDetMath.hypot(A.vx, A.vy)
	_ok(got.size() == 3 and got[1] == "time" and SimRoster.opp(S, A) == S.fighters[e] and before > 900.0 and after < before * 0.5, "another enemy 1.5 bh ahead right after a throw: the dash still eases into them, from %d to %d (%s) %s" % [round(before), round(after), got, _under(S)])


## The flattest open ground on the planet, 17 bh of it, for a low release: its x, looked for once. NAN: none.
var _flat: float = INF
func _level(S: SimState) -> float:
	if _flat != INF:
		return _flat
	var best: float = INF
	_flat = NAN
	for i in range(600):
		var x: float = SimWrap.wrap(S.fighters[0].x + float(i) * 2.0 * BH)
		var lo: float = INF
		var hi: float = -INF
		for j in range(-1, 17):
			var tx: float = SimWrap.wrap(x + float(j) * BH)
			var g: float = WorldTerrain.groundY(S, tx, 0.0)
			if WorldTerrain.seaAt(S, tx) or SimJuggle._surface(S, tx, g + 40.0 * BH, 0.0) > g + 1.0:
				hi = INF
				break
			lo = minf(lo, g)
			hi = maxf(hi, g)
		if hi - lo < best:
			best = hi - lo
			_flat = x
	print("      the flattest open ground: %.2f bh from its lowest to its highest point over 17 bh" % (best / BH))
	return _flat


## Over water: pressed down on it the pair rides over it, and the hold ends as any does.
func _water() -> void:
	for worth in [6.0, 50.0]:
		var S := _scene(1.0)
		var A = S.fighters[0]
		var x: float = NAN
		for i in range(0, 1200):
			var tx: float = SimWrap.wrap(A.x + float(i) * 2.0 * BH)
			if WorldTerrain.seaAt(S, tx) and WorldTerrain.seaAt(S, SimWrap.wrap(tx + 20.0 * BH)) and WorldTerrain.seaAt(S, SimWrap.wrap(tx + 10.0 * BH)):
				x = tx
				break
		if is_nan(x):
			_ok(false, "20 body heights of water on this planet")
			return
		A.x = x
		A.y = SimFighter.floorFor(S, A, x, 0.0) + 0.6 * BH
		S.fighters[1].x = SimWrap.wrap(x + 60.0 * BH)
		var M = S.fighters[_put(S, 0, 1.0, 0.0, worth)]
		var low: float = INF
		_step(S, _in("A", 0.6, -0.6))
		for _t in range(40):
			if DirOpenHand.holding(A):
				low = minf(low, minf(A.y - SimFighter.floorFor(S, A, A.x, A.z), M.y - SimFighter.floorFor(S, M, M.x, M.z)))
			_step(S, _in("", 0.6, -0.6))
		var got: Array = _endOf(S)
		var under: String = _under(S)
		var settled: bool = _settles(S, M)
		_ok(got.size() == 3 and low > -1.0 and settled, "over water, %s: %s, never more than a unit under its floor (%.1f), and nobody stays in it (%s) %s" % ["beaten" if worth <= 6.0 else "with toughness left", got, low, settled, under])


## A hole's edge: the pair flies on level over it, and the one let go over it isn't left hanging.
func _hole() -> void:
	for worth in [6.0, 50.0]:
		var S := _scene(0.3)
		var A = S.fighters[0]
		var x: float = SimWrap.wrap(A.x + 6.0 * BH)
		var g0: float = WorldTerrain.groundY(S, x, 0.0)
		WorldCrater.dig(S, x, 300.0, null, "impact", 0.0, 1.0)
		var deep: float = (g0 - WorldTerrain.groundY(S, x, 0.0)) / BH
		var M = S.fighters[_put(S, 0, 1.0, 0.0, worth)]
		_step(S, _in("A", 1.0, 0.0))
		var under_: int = 0
		for _t in range(60):
			_step(S, _in("", 1.0, 0.0))
			if A.y < SimFighter.floorFor(S, A, A.x, A.z) - 1.0:
				under_ += 1
		var got: Array = _endOf(S)
		var under: String = _under(S)
		var settled: bool = _settles(S, M)
		_ok(deep >= 0.5 and got.size() == 3 and under_ == 0 and settled, "over a hole %.1f bh deep, %s: %s, the player under the ground %d ticks, nobody left hanging (%s) %s" % [deep, "beaten" if worth <= 6.0 else "with toughness left", got, under_, settled, under])


## Let go near the ground: a beaten enemy goes along it as the finish across does, with that finish's slide on; with it off, or one with toughness left, or up
## high, it's the plain throw. The bar, set before any run: at least 3 bh along the ground, with its feet within 1 bh of it all the way.
func _low() -> void:
	var line: Dictionary = DirFinish.cfg().line
	var had: bool = bool(line.slide.enabled)
	var force: int = DirFinish.force
	# the slide needs the trench and its sized half (trial row pile_long_slide, "needs"): only a body that carries its trench's size slides to a stop; without, it bounces and rolls
	var trench: Array = [WorldTrench.on(), WorldTrench.data().get("sized", {}).get("enabled", false) == true]
	WorldTrench.setOn(true)
	WorldTrench.setSized(true)
	for row in [["beaten, low, the slide on", true, 0.3, 6.0, true], ["   ... the slide off: a plain throw", false, 0.3, 6.0, false], ["   ... with toughness left: a plain throw", true, 0.3, 50.0, false],
			["   ... 5 bh up: a plain throw", true, 5.0, 6.0, false]]:
		DirFinish.force = 1
		line.slide.enabled = row[1]
		var S := _scene(row[2])
		var x: float = _level(S)
		if is_nan(x):
			_ok(false, "17 body heights of open ground on this planet")
			break
		S.fighters[0].x = x
		S.fighters[0].y = SimFighter.floorFor(S, S.fighters[0], x, 0.0) + row[2] * BH
		S.fighters[1].x = SimWrap.wrap(x - 40.0 * BH)
		var M = S.fighters[_put(S, 0, 1.0, 0.0, row[3])]
		_step(S, _in("A", 1.0, 0.0))
		var x0: float = NAN
		var most: float = 0.0
		var far: float = 0.0
		var i: int = 0
		var up: float = INF   # the held one's height, and whether that's open ground, the tick before the release
		var open: bool = false
		while i < 200 and not M.out:
			if DirOpenHand.held(M):
				up = DirFinish.height(S, M) / BH
				open = DirFinish.overGround(S, M)
			_step(S, _in("", 1.0, -0.5 if i < 13 and row[2] < 1.0 else 0.0) if _endOf(S).is_empty() else _in())   # (carried down to the ground first, then level)
			i += 1
			if _endOf(S).is_empty() or M.out:
				continue
			if is_nan(x0):
				x0 = M.x
			most = maxf(most, (M.y - SimFighter.floorFor(S, M, M.x, M.z)) / BH)
			far = maxf(far, absf(SimWrap.sdx(x0, M.x)) / BH)
		var slid: bool = _said(S, "horde_finish", "grab") == 1
		var meant: float = 0.0
		for e in S.out.fx:
			if e.type == "cue" and String(e.kind) == "horde_finish" and String(e.source) == "grab":
				meant = e.amount
		var under: String = _under(S)
		var settled: bool = _settles(S, M)
		_ok(slid == row[4] and settled and open and (up < 1.0) == (row[2] < 1.0) and _endOf(S).size() == 3 and (not row[4] or (far >= 3.0 and most <= 1.0)), "%s: %s, let go %.2f bh up, over open ground %s; along the ground %s, meant to go %.2f bh, went %.1f bh, at most %.1f bh up, nobody stuck (%s) %s" % [row[0], _endOf(S), up, open, slid, meant, far, most, settled, under])
	line.slide.enabled = had
	DirFinish.force = force
	WorldTrench.setOn(trench[0])
	WorldTrench.setSized(trench[1])
	var from: Array = DirOpenHand.cfg().get("lowFrom", [0, 900, 1500, 2100])   # the length grows evenly: no step anywhere, and the finish's own four at the four speeds
	var bh: Array = line.slide.sets[String(line.slide.set)].bh
	var finest: float = 0.0
	var steps: float = 0.0   # the same by whole rows, as it was
	for sp in range(1, int(from[-1]) + 200):
		finest = maxf(finest, DirOpenHand._far(float(sp)) - DirOpenHand._far(float(sp - 1)))
		steps = maxf(steps, float(bh[DirOpenHand._row(float(sp))]) - float(bh[DirOpenHand._row(float(sp - 1))]))
	_ok(finest < 0.05 and range(4).all(func(q): return is_equal_approx(DirOpenHand._far(float(from[q])), float(bh[q]))), "a low release's length grows evenly with its speed: at most %.3f bh for one unit a second more, and %s bh at %s" % [finest, bh, from])
	_ok(steps >= 1.0, "   ... by whole rows it jumps by %.1f bh" % steps)


## Whole runs, as Orb plays them: the big planet, nothing put by hand. The players tap A whenever somebody can be taken, and X otherwise.
func _many() -> void:
	var want: int = 200
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--catches="):
			want = maxi(2, int(a.substr(10)))
	var hold: int = int(DirOpenHand.cfg().holdTicks)
	var picks: Dictionary = {"thrown in the air": [], "let go along the ground": [], "met a house, a wall or the ground": []}   # for a film's starts
	for two in [false, true]:
		var catches: int = 0
		var ends: Dictionary = {}
		var ended: int = 0
		var orphans: int = 0   # an end after a catch that had ended already
		var longest: int = 0
		var open: int = 0      # still held as a run stopped
		var ticks: int = 0
		var runs: int = 0
		var slides: int = 0
		var under: String = ""
		while catches < want / 2 and runs < 40:
			var S := SimCore.createSim()
			SimCore.newMatch(S, 2700 + runs, {"p1": false, "p2": not two}, PLAYS.merged({"touch": 3, "walls": SimDepth.walls()}, true))
			S.bodyHitOn = true
			runs += 1
			var rng := RandomNumberGenerator.new()
			rng.seed = 900 + runs
			var since: Array = [-1, -1]
			var way: Array = [Vector2.RIGHT, Vector2.LEFT]
			for _t in range(60 * 240):
				if S.horde.over != 0 or catches >= want / 2:
					break
				var ins: Array = [null, null]
				for q in range(2 if two else 1):
					var P = S.fighters[q]
					if S.tick % 45 == q:
						way[q] = Vector2.from_angle(rng.randf() * TAU) if rng.randf() < 0.6 else Vector2.ZERO
					var press: String = ""
					if S.tick % 8 == q and not DirOpenHand.holding(P) and not P.out:
						press = "A" if DirOpenHand._g(P, DirOpenHand.G_SPENT) == 0 and DirOpenHand.choose(S, P) >= 0 else "X"
					ins[q] = _in(press, way[q].x, way[q].y, ["dash"] if rng.randf() < 0.3 else [])
				S.out.fx.clear()
				_step(S, ins[0], ins[1])
				ticks += 1
				under = _under(S)
				for e in S.out.fx:
					if e.type != "cue":
						continue
					if String(e.kind) == "horde_finish" and String(e.source) == "grab":
						slides += 1
					if String(e.kind) != "horde_grab" or String(e.text) == "reach":
						continue
					var q: int = int(e.actor)
					if String(e.text) == "catch":
						if since[q] >= 0:
							orphans += 1
						catches += 1
						since[q] = S.tick
					elif String(e.cause) != "reach":
						if since[q] < 0:
							if not (String(e.text) == "lost" and String(e.cause) in ["holder", "run"]):   # (a reach that was cut says so too)
								orphans += 1
							continue
						ended += 1
						longest = maxi(longest, S.tick - since[q])
						var key: String = String(e.text) + " " + String(e.cause)
						ends[key] = int(ends.get(key, 0)) + 1
						var P = S.fighters[q]
						var kind: String = "met a house, a wall or the ground" if String(e.cause) in ["house", "wall", "ground"] else ("thrown in the air" if String(e.cause) == "time" else "")
						if kind == "thrown in the air" and S.out.fx.any(func(g): return g.type == "cue" and String(g.kind) == "horde_finish" and String(g.source) == "grab" and int(g.attacker) == q):
							kind = "let go along the ground"
						if kind != "":
							picks[kind].append([SimDetMath.hypot(P.vx, P.vy), (P.y - SimFighter.floorFor(S, P, P.x, P.z)) / BH, 2700 + runs - 1, int(since[q]), S.tick, "two" if two else "one", q + 1, String(e.cause)])
						since[q] = -1
			for q in range(2):
				if since[q] >= 0:
					open += 1
		_ok(catches >= want / 2 and ended + open == catches and orphans == 0 and open <= runs * 2 and longest <= hold + 1, "%s: %d catches in %d run(s), %d ticks; %d ended %s, %d still held as a run stopped, %d ends without a catch, the longest %d ticks (at most %d); %d went along the ground %s" % [
			"two players" if two else "one player", catches, runs, ticks, ended, ends, open, orphans, longest, hold + 1, slides, under])
	for kind in picks:   # the middle one by the pair's speed, so a film shows what usually happens
		var l: Array = picks[kind]
		if l.is_empty():
			print("      a film's start, %s: none in these runs" % kind)
			continue
		l.sort_custom(func(a, b): return a[0] < b[0])
		var m: Array = l[l.size() / 2]
		print("      a film's start, %s (the middle of %d by speed, %d to %d): %d units a second, %.1f bh up, match %d, caught at tick %d, let go at %d, %s player(s), player %d, %s" % [kind, l.size(), round(l[0][0]), round(l[-1][0]), round(m[0]), m[1], m[2], m[3], m[4], m[5], m[6], m[7]])
