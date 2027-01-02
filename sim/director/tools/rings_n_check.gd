extends SceneTree
## Whom the planet turns round in a Pile-On, with 1, 2, 3, 5 and 8 players on one line (DirSwing._pointPick and what goes with it; Game Design, docs/world/ring-any-angle/game-design.md
## section 18, "The same rules for any number of players"). turn_under_check plays whole turns with the seats the game has; this asks the same functions about a line set up by hand: a
## match holds five bodies, and one added after its start has no part in the run, so nothing here steps a match with more than one player in.
##   godot --headless --path . --script res://sim/director/tools/rings_n_check.gd [-- --control=order|bits|clock|cap]
## The controls put one old rule back each (DirSwing.wrongForTests): `order` the last tie goes by the list, `bits` whose turn it is has two bits (it breaks from the fourth player), `clock`
## every player shares one flat-out clock, `cap` a turn names nobody whose ground it may not slide. Then that control's rows must fail and every other row still hold: 0 failed when that's so.

const NS: Array = [1, 2, 3, 5, 8]
const SEED: int = 28
const CASES: int = 480         # placings for each number of players
const APART: int = 250         # units between two places on the line: whole numbers, so every distance is exact
const HIGH: float = 3000.0     # over the ground: clear of most hills, as in turn_under_check
const CONTROLS: Array = ["order", "bits", "clock", "cap"]
const STICKS: Array = [[1.0, 0.0], [-1.0, 0.0], [0.6, 0.0], [1.0, 0.5]]   # each further from the next than the clock's dead zone
const SETUP: Dictionary = {"intro": false, "planet": 7, "planetSize": "small", "planetGen": 3, "touch": 2, "walls": false}

var fails: int = 0
var caught: int = 0
var control: String = ""
var about: String = ""         # what the draws are for: each part has its own, so a change to one leaves the others' as they were
var drawn: int = 0

var sim: SimState = null       # the match the line is set up in
var own: Array = []            # the match's own list, put back at the end
var players: Array = []        # eight, by their own number: the list the match reads is made of these, in any order
var foe = null                 # the one body past the players, away: everybody's rival, half the planet off
var home: int = 0              # a dry place with few buildings
var around: int = 0            # the line's length


func ok(c: bool, what: String) -> void:
	print(("ok    " if c else "FAIL  ") + what)
	fails += 0 if c else 1


## A row the control named must fail.
func rule(c: bool, what: String, by: String) -> void:
	if control != by:
		ok(c, what)
		return
	caught += 0 if c else 1
	ok(not c, "with the old rule this row fails: " + what)


func _draws(what: String) -> void:
	about = what
	drawn = 0


## 0 to most - 1, by the project's own seeded draw.
func _draw(most: int) -> int:
	drawn += 1
	return int(SimRng.keyed(SEED, about, drawn) * float(most))


# ---- the line --------------------------------------------------------------------------------------------

func _dry(S: SimState, x: float) -> bool:
	return SimFighter.floorFor(S, S.fighters[0], SimWrap.wrap(x), 0.0) > WorldWater.seaTop(S, SimWrap.wrap(x)) + 50.0


## The dry place with the fewest buildings about it, as turn_under_check looks for it.
func _place(S: SimState) -> float:
	var best: float = S.fighters[0].x
	var few: int = 1 << 30
	for k in range(int(SimConst.W / 1500.0)):
		var x: float = float(k) * 1500.0
		if not _dry(S, x) or not _dry(S, x + 3000.0):
			continue
		var n: int = WorldStructures.near(S, x, 5000.0).size()
		if n < few:
			few = n
			best = x
	return best


func _open() -> void:
	DirSwing.setRestForce(0)   # no turn while the match settles
	sim = SimCore.createSim()
	SimCore.newMatch(sim, 7, {"p1": false, "p2": false}, SETUP.merged({"horde": true}))
	sim.horde.rest = 100000
	for _t in range(5):
		SimCore.step(sim, [])
	DirSwing.setRestForce(1)
	own = sim.fighters
	home = int(_place(sim))
	around = int(SimConst.W)
	foe = sim.fighters[SimHorde.seats]
	foe.x = SimWrap.wrap(float(home + around / 2))
	for q in range(8):
		if q < SimHorde.seats:
			players.append(sim.fighters[q])
			continue
		var P = SimRoster.createFighter(FighterData.def(FighterData.order()[q % 2]), float(home), "s%d" % (q + 1), false)   # (a name each: the core holds a turn by them)
		P.hd = SimState.HordeBody.new()
		P.hd.was = 1
		SimHorde._bodySetups(sim, P, sim.fighters[0].act.v2, sim.fighters[0].act.assist)
		players.append(P)


## Players `who` (their own numbers) are the line, in this order.
func _seat(who: Array) -> void:
	var list: Array = who.map(func(q): return players[q])
	list.append(foe)
	sim.fighters = list
	SimHorde.seats = who.size()
	sim.horde.mark.resize(list.size())
	sim.horde.mark.fill(who.size())
	sim.horde.mark[who.size()] = 0


## The first n of them, each new to the match, hanging still over their own place; no turn runs.
func _line(n: int) -> void:
	SimSwing.halt(sim)
	_seat(range(n))
	sim.T = 100.0
	for q in range(n):
		_fresh(players[q])
		_put(players[q], home + APART * q, HIGH)
	sim.out.fx.clear()
	sim.out.feed.clear()


func _fresh(P) -> void:
	P.act.dirI = PackedInt32Array()
	P.state = "free"
	P.stateT = 0.0
	P.embedT = 0
	P.hd.phase = 2
	P.rush = null
	P.out = false
	P.ai = null
	P.vx = 0.0
	P.vy = 0.0
	P.z = 0.0
	P.input = SimIntent.new()


func _put(P, x: int, up: float) -> void:
	P.x = float(posmod(x, around))
	P.y = 1.0e5
	P.y = SimFighter.floorFor(sim, P, P.x, 0.0) + up


func _tick() -> void:
	sim.T += SimConst.DT


func _now() -> int:
	return int(round(sim.T * 60.0))


func _askNow(h: int) -> bool:
	return DirSwing._askRound(sim, {"deg": 60.0, "cause": "form"}, h)


## The turn that runs is over: the core stops it, and the director's tick sees that.
func _over() -> void:
	SimSwing.halt(sim)
	_tick()
	DirSwing._pointTick(sim)


# ---- whose it is -----------------------------------------------------------------------------------------

## One placing: a table, a player each. `left`: ticks until they get up, 0 not lying. The six kinds are there so that every rule gets to decide.
func _deal(n: int, c: int) -> Array:
	var kind: int = c % 6
	var out: Array = []
	for q in range(n):
		var t := {"x": home + APART * _draw(13), "up": HIGH + 100.0 * float(_draw(3)), "pose": "air", "v": 0, "left": 0, "had": 10, "out": false}
		if kind <= 2:
			t.out = n > 1 and _draw(12) == 0
			t.had = [10, 10, 500, 3000][_draw(4)]
			t.v = [0, 40, 75, 76, 150, 700][_draw(6)]
		match kind:
			0:
				t.pose = ["lies", "lies", "dug in", "out of body", "stands", "air", "air", "rolls"][_draw(8)]
				var some: int = _draw(3)
				if t.pose == "lies":
					t.left = [45, 30, 15][some]
				elif t.pose == "dug in":
					t.left = [27, 27, 61][some]   # (6 or 40 ticks in the ground, and 21 after)
				elif t.pose == "out of body":
					t.left = 1 << 20
				if int(t.left) > 0:
					t.v = 0
			1:
				t.pose = ["stands", "stands", "air", "lunges"][_draw(4)]
			2:
				t.pose = ["air", "air", "lunges", "knocked out in the air"][_draw(4)]
			3:
				t.had = [10, 500, 3000][_draw(3)]
			4:
				t.pose = "stands"
				t.v = [0, 700][_draw(2)]
			5:
				t.x = home + (around / n * q if c % 12 == 5 else APART * _draw(2))   # evenly right round the planet, or on two spots
		if t.pose == "lunges":
			t.v = 100000
		out.append(t)
	return out


func _onGround(t: Dictionary) -> bool:
	return ["lies", "dug in", "out of body", "stands"].has(t.pose)


func _seatAll(table: Array) -> void:
	for q in range(table.size()):
		var t: Dictionary = table[q]
		var P = players[q]
		_fresh(P)
		P.out = t.out
		match String(t.pose):
			"lies":
				P.state = "down"
				P.stateT = float(45 - int(t.left)) / 60.0
			"dug in":
				P.state = "down"
				P.embedT = int(t.left) - 21
			"out of body", "knocked out in the air":
				P.hd.phase = 7
			"rolls":
				P.state = "launched"
			"lunges":
				P.rush = SimState.Rush.new()
		_put(P, int(t.x), 0.0 if _onGround(t) or t.pose == "rolls" else float(t.up))
		if t.pose != "lunges":
			P.vx = float(t.v) * (1.0 if q % 2 == 0 else -1.0)
		DirHorde._ts(P, DirSwing.P_HAD, 2 * int(t.had))
		t.x = int(P.x)
		t.y = P.y


## From a to b the shorter way round, in whole units.
func _ring(a: int, b: int) -> int:
	var d: int = b - a
	if 2 * d > around:
		return d - around
	return d + around if 2 * d < -around else d


## The table's own answer, worked out from section 18's rules and not from the director's code: [the player, the rule that decided].
func _model(table: Array, by: int) -> Array:
	var here: Array = []
	var longest: int = 0
	var slowest: int = 1 << 30
	var stands: bool = false
	for q in range(table.size()):
		if table[q].out:
			continue
		here.append(q)
		longest = maxi(longest, int(table[q].left))
		slowest = mini(slowest, int(table[q].v))
		stands = stands or table[q].pose == "stands"
	if here.size() < 2:
		return [here[0] if here.size() == 1 else -1, "alone"]
	var left: Array = []
	for q in here:
		var t: Dictionary = table[q]
		var stays: bool = int(t.v) <= slowest + 75
		if longest > 0:
			stays = int(t.left) == longest
		elif stands:
			stays = t.pose == "stands"
		if stays:
			left.append(q)
	if left.size() == 1:
		return [left[0], "lying" if longest > 0 else "stillest"]
	if left.has(by):
		return [by, "blow"]
	var first: int = 1 << 30
	for q in left:
		first = mini(first, int(table[q].had))
	left = left.filter(func(q): return int(table[q].had) == first)
	if left.size() == 1:
		return [left[0], "wait"]
	var near: int = 1 << 30
	var reach: Dictionary = {}
	for q in left:
		reach[q] = 0
		for p in here:
			reach[q] = maxi(int(reach[q]), absi(_ring(int(table[q].x), int(table[p].x))))
		near = mini(near, int(reach[q]))
	left = left.filter(func(q): return int(reach[q]) == near)
	var ahead: Dictionary = {}
	for q in left:
		ahead[q] = 0
		for p in left:
			ahead[q] += 1 if _ring(int(table[q].x), int(table[p].x)) > 0 else 0
	var best: int = left[0]
	for q in left:
		var by_ahead: int = int(ahead[best]) - int(ahead[q])
		var by_x: int = int(table[q].x) - int(table[best].x)
		if by_ahead > 0 or (by_ahead == 0 and (by_x > 0 or (by_x == 0 and float(table[q].y) < float(table[best].y)))):
			best = q
	return [best, "place"]


func _shuffled(n: int) -> Array:
	var out: Array = range(n)
	for k in range(n - 1, 0, -1):
		var j: int = _draw(k + 1)
		var was: int = out[k]
		out[k] = out[j]
		out[j] = was
	return out


## The player the director picks with the list in this order, by their own number; -1 nobody.
func _picked(order: Array, by) -> int:
	_seat(order)
	var h: int = DirSwing._pointPick(sim, by)
	return order[h] if h >= 0 else -1


func _pick(n: int) -> void:
	_line(n)
	_draws("pick %d" % n)
	var by_rule := {"alone": 0, "lying": 0, "stillest": 0, "blow": 0, "wait": 0, "place": 0}
	var wrong: int = 0
	var moved: int = 0
	var placeWrong: int = 0
	var placeMoved: int = 0
	var badStage: int = 0
	var straight: Array = range(n)
	var back: Array = range(n)
	back.reverse()
	for c in range(CASES):
		var table: Array = _deal(n, c)
		_seatAll(table)
		for q in range(n):
			badStage += 0 if table[q].out or SimSwing._standing(sim, players[q]) == _onGround(table[q]) else 1
		var by: int = _draw(2 * n) if c % 6 <= 3 else -1   # half the time somebody's blow made the turn
		by = by if by < n else -1
		var B = players[by] if by >= 0 else null
		var want: Array = _model(table, by)
		by_rule[want[1]] += 1
		var got: int = _picked(straight, B)
		var same: bool = true
		for order in [back, straight.slice(1) + [0], _shuffled(n)]:
			same = same and _level(table, _picked(order, B), got)
		if want[1] == "place":
			placeWrong += 0 if _level(table, got, int(want[0])) else 1
			placeMoved += 0 if same else 1
		else:
			wrong += 0 if got == int(want[0]) else 1
			moved += 0 if same else 1
	ok(badStage == 0, "%d in: every placing stands, lies or flies as it was set (%d don't)" % [n, badStage])
	if n == 1:
		ok(wrong == 0 and moved == 0 and int(by_rule.alone) == CASES, "1 in: it's always theirs (%d placings, %d wrong)" % [int(by_rule.alone), wrong])
		return
	var before: int = CASES - int(by_rule.place)
	var all: bool = int(by_rule.lying) > 0 and int(by_rule.stillest) > 0 and int(by_rule.blow) > 0 and int(by_rule.wait) > 0
	ok(all and wrong == 0 and moved == 0, "%d in: %d placings settled before the last tie: %d not whom the rules name, %d change with the list's order (lying %d, stillest %d, blow %d, wait %d, one left %d)" % [n, before, wrong, moved, int(by_rule.lying), int(by_rule.stillest), int(by_rule.blow), int(by_rule.wait), int(by_rule.alone)])
	rule(int(by_rule.place) > 0 and placeWrong == 0 and placeMoved == 0, "%d in: %d last ties go by where they are: %d not whom the rules name, %d change with the list turned round, moved on by one or shuffled" % [n, int(by_rule.place), placeWrong, placeMoved], "order")


## The same player, or two on one spot at one height, whom nothing tells apart.
func _level(table: Array, a: int, b: int) -> bool:
	return a == b or (a >= 0 and b >= 0 and int(table[a].x) == int(table[b].x) and float(table[a].y) == float(table[b].y))


# ---- whose it stays --------------------------------------------------------------------------------------

func _keeps(n: int) -> void:
	var stays: int = 0
	var next: int = 0
	for k in range(n):
		_line(n)
		DirSwing._pointTick(sim)   # everybody has come in
		for q in range(n):
			players[q].vx = 0.0 if q == k else 900.0
		var good: bool = DirSwing._pointPick(sim, null) == k and _askNow(k) and sim.swing.active
		for q in range(n):
			players[q].vx = 900.0 if q == k else 0.0   # they fly off, and everybody else stops
		for _t in range(3):
			players[k].x = SimWrap.wrap(players[k].x + 400.0)
			_tick()
			DirSwing._pointTick(sim)
			good = good and float(sim.swing.pivotX) == float(players[k].x) and DirSwing._pointPick(sim, players[(k + 1) % n]) == k
		stays += 1 if good else 0
		_over()
		players[k].vx = 0.0
		next += 1 if DirSwing._pointPick(sim, null) != k else 0
	var what: String = "%d in, each the stillest in turn: it stays theirs as they fly off and the rest stop: %d of %d" % [n, stays, n]
	if n > 1:
		what += "; the next one, all of them still, is somebody else's: %d of %d" % [next, n]
	rule(stays == n and (n == 1 or next == n), what, "bits" if n >= 4 else "none")


## Two on one spot: one turn, and it counts for both. And whoever comes in later waits behind those who were there.
func _waits(n: int) -> void:
	if n < 2:
		return
	_line(n)
	for q in range(n):
		_put(players[q], home if q < 2 else home + 5 + APART * (q - 2), HIGH)   # (the third is five units off: near isn't the same)
		DirHorde._ts(players[q], DirSwing.P_HAD, 2 * (5 if q < 2 else 10))
	var h: int = DirSwing._pointPick(sim, null)
	var asked: bool = h >= 0 and _askNow(h)
	_over()
	var had: Array = range(n).map(func(q): return DirHorde._tg(players[q], DirSwing.P_HAD) / 2)
	var now: int = _now() + 1
	var rest: bool = true
	for q in range(2, n):
		rest = rest and int(had[q]) == 10
	var after: int = DirSwing._pointPick(sim, null)
	ok(asked and h < 2 and int(had[0]) == now and int(had[1]) == now and rest and (n == 2 or after >= 2), "%d in, two on one spot: the turn is number %d's and counts for both: they wait from %d and %d (now %d), the others still from 10; the next is number %d's" % [n, h, int(had[0]), int(had[1]), now, after])
	_line(n)
	DirSwing._pointTick(sim)
	for _t in range(50):
		_tick()
	var late: int = n - 1   # (the furthest along: with two in, the last tie alone would give it to them)
	players[late].act.dirI = PackedInt32Array()   # (as SimHorde.park leaves one who goes)
	DirSwing._pointTick(sim)
	h = DirSwing._pointPick(sim, null)
	ok(h >= 0 and h != late, "%d in, number %d came in 50 ticks after the rest: the turn is number %d's" % [n, late, h])


# ---- the flat-out clocks ---------------------------------------------------------------------------------

## f flies flat out with stick k, or hangs still with -1.
func _hold(S: SimState, f, k: int) -> void:
	f.input = SimIntent.new()
	f.vx = 0.0
	if k < 0:
		return
	f.input.dash = true
	f.input.mx = STICKS[k][0]
	f.input.my = STICKS[k][1]
	f.vx = signf(float(STICKS[k][0])) * 2.0 * SimFighter.flightSpeed(S, f, true)


## Now and then a player changes what they hold: a stick, or nothing.
func _next(k: int) -> int:
	if _draw(70) > 0:
		return k
	return _draw(STICKS.size() + 1) - 1


func _clocks(n: int) -> void:
	_line(n)
	_draws("clocks %d" % n)
	var second: int = int(float(DirSwing.cfg().nudge.steadySec) * 60.0)
	var held: Array = []
	var since: Array = []
	for q in range(n):
		held.append(_draw(STICKS.size()))
		since.append(-1)
	var wrong: int = 0
	var none: int = 0
	var passed: int = 0
	var mixed: int = 0
	for t in range(900):
		_tick()
		for q in range(n):
			var k: int = _next(held[q]) if t > 0 else held[q]
			if k < 0:
				since[q] = -1
			elif k != held[q] or int(since[q]) < 0:
				since[q] = t
			held[q] = k
			_hold(sim, players[q], k)
		DirSwing._nudgeTick(sim)
		var over_: int = 0
		var under: int = 0
		for q in range(n):
			var yes: bool = int(since[q]) >= 0 and t - int(since[q]) >= second
			wrong += 0 if DirSwing._steady(sim, players[q]) == yes else 1
			over_ += 1 if yes else 0
			under += 1 if int(since[q]) >= 0 and not yes else 0
		none += 0 if (DirSwing._flyingByChoice(sim) != null) == (over_ > 0) else 1
		passed += 1 if over_ > 0 else 0
		mixed += 1 if over_ > 0 and under > 0 else 0
	rule(passed > 0 and (n == 1 or mixed > 0) and wrong == 0 and none == 0, "%d in, 900 ticks of flying, turning and stopping: %d of %d clocks read wrong, the line's answer wrong on %d ticks (somebody past their second on %d ticks, on %d of them with somebody else not yet)" % [n, wrong, 900 * n, none, passed, mixed], "clock" if n > 1 else "none")


# ---- the turn between waves ------------------------------------------------------------------------------

## Ticks of a rest until its turn starts, or `most`: who is on the ground stays as they are.
func _rest(at: int, most: int) -> int:
	var all: int = int(SimHorde.data().rest.ticks)
	for t in range(most):
		_tick()
		DirSwing.atRest(sim, all - at - t, all)
		if sim.swing.active:
			return t
		DirSwing._pointTick(sim)
	return most


func _wait(n: int) -> void:
	_line(n)
	var air: int = int(DirSwing._underCfg().airTicks)
	var last: int = n - 1   # the one who stays down, where a turn has somewhere to go
	for q in range(n):
		_put(players[q], home if q == last else home + APART * (q + 1), 0.0)
	if n == 1:
		var at: int = _rest(0, 40)
		ok(at == 0 and float(sim.swing.pivotX) == float(players[0].x), "1 in, on the ground: the turn between waves doesn't wait (%d ticks) and goes round them" % at)
		return
	var all: int = _rest(0, 40)
	var two: int = 40
	if n > 2:
		for q in range(n - 2):
			players[q].y += HIGH
		players[n - 2].state = "down"   # lying counts as on the ground
		two = _rest(40, 40)
	var early: bool = sim.swing.active
	for q in range(n - 1):
		if SimSwing._standing(sim, players[q]):
			players[q].state = "free"
			players[q].y += HIGH
	var one: int = _rest(80, 60) if not early else -1
	ok(all == 40 and two == 40 and one == air and float(sim.swing.pivotX) == float(players[last].x), "%d in: all on the ground, no turn between waves in %d ticks; two on it, one of them lying, none in %d; one left on it, it starts after %d (%d wanted), round them" % [n, all, two, one, air])


# ---- a hard blow's small turn, and a tip that waits ------------------------------------------------------

func _blow(n: int) -> void:
	if n < 2:
		return
	_line(n)
	DirSwing._lmForce = 0   # (a blow turns nothing with the landmark launch on)
	for q in range(n):
		_put(players[q], home + 1000 * q, HIGH)
	if n > 2:
		_put(players[n - 1], home + 500, 0.0)
	var c: Dictionary = DirSwing.cfg()
	var want: float = float(c.jolt.maxDeg)
	for q in range(1, n):
		var far: float = absf(SimWrap.sdx(players[0].x, players[q].x))
		want = minf(want, rad_to_deg((float(c.sweep.smallStanding) if SimSwing._standing(sim, players[q]) else float(c.sweep.smallAirborne)) / far))
	DirSwing.atBlow(sim, players[0], players[1], 1.0)
	var got: float = absf(float(DirSwing._joltDue.get("deg", sim.swing.left)))
	DirSwing._joltDue = {}
	DirSwing._lmForce = 1
	ok(absf(got - want) < 0.001 and (n == 2) == (want == float(c.jolt.maxDeg)), "%d in: a hard blow's small turn is %.3f degrees, %.3f allowed by whoever may slide least" % [n, got, want])


## How fast the ground may slide under everybody else (section 18: `mostSlide`, 1,000 a second). The core's own limits are on here, and in the air they allow ten times that.
func _held(n: int) -> void:
	var u: Dictionary = DirSwing._underCfg()
	var most: float = float(u.mostSlide)
	var edge: float = most / float(u.leastRate) * 180.0 / PI   # how far off somebody may be before a turn is too slow to start
	_line(n)
	for q in range(1, n):
		_put(players[q], home + int(5000.0 * float(q) / float(n - 1)), HIGH)
	SimField.data()["limitOff"] = false
	var slow: Array = []
	for d in [edge - 100.0, edge + 100.0]:
		if n > 1:
			_put(players[n - 1], home + int(d), HIGH)
		slow.append(DirSwing._pointSlow(sim, 0))
	if n > 1:
		_put(players[n - 1], home + 5000, HIGH)
	var named: bool = _askNow(0)
	var worst: float = 0.0
	var ran: int = 0
	while sim.swing.active and ran < 1500:
		var want: Array = range(1, n).filter(func(q): return not players[q].out).map(func(q): return players[q].keys)
		named = named and Array(sim.swing.capWho) == want and (want.is_empty() or float(sim.swing.capSpeed) == most)
		var off: Array = range(1, n).map(func(q): return 0.0 if players[q].out else absf(SimWrap.sdx(players[0].x, players[q].x)))
		SimSwing.tick(sim)
		for d in off:
			worst = maxf(worst, deg_to_rad(float(sim.swing.rate)) * float(d))
		ran += 1
		if ran == 60 and n > 1:
			players[n - 1].out = true   # the furthest one leaves in the middle of it
		_tick()
		DirSwing._pointTick(sim)
	SimField.data()["limitOff"] = true
	SimSwing.halt(sim)
	if n == 1:
		ok(named and ran > 60 and slow == [false, false], "1 in: a turn names nobody and runs as before (%d ticks)" % ran)
		return
	rule(named and ran > 60, "%d in: a turn names everybody else from its first tick to its last, and nobody who has left (%d ticks)" % [n, ran], "cap")
	rule(worst <= most * 1.001 and worst >= most * 0.9, "%d in: the ground slides %.0f units a second under the others at most (%.0f allowed)" % [n, worst, most], "cap")
	rule(slow == [false, true], "%d in: a turn starts with somebody %.0f units off, and not at %.0f, where it would be under %.0f degrees a second (%s)" % [n, edge - 100.0, edge + 100.0, float(u.leastRate), str(slow)], "cap")


func _words() -> void:
	var wrong: int = 0
	var old: int = 0
	var n: int = 0
	for seat in range(8):
		for bi in [-1, 0, 5, 4000]:
			n += 1
			var v: int = DirSwing._slideWord(seat, bi)
			wrong += 0 if DirSwing._slideRead(v) == [seat, bi] else 1
			old += 0 if seat == 7 or v == seat + 1 + 8 * (bi + 1) else 1
	ok(wrong == 0 and old == 0, "a tip that waits for a slide names its player and building, eight players: %d of %d wrong, %d of the first seven's words not as before" % [wrong, n, old])


# ---- one player: as it was -------------------------------------------------------------------------------

## A real run with one player in, flat out through the turn between waves: with `two` on it plays as with it off.
func _alone() -> void:
	DirSwing.setRestForce(0)   # no turn before the rest begins
	var S := SimCore.createSim()
	SimCore.newMatch(S, 7, {"p1": false, "p2": true}, SETUP.merged({"horde": true}))
	S.horde.rest = 100000
	for _t in range(5):
		SimCore.step(S, [])
	var P = S.fighters[0]
	P.x = SimWrap.wrap(_place(S))
	P.y = SimFighter.floorFor(S, P, P.x, 0.0) + 3000.0
	S.horde.rest = int(SimHorde.data().rest.ticks)
	DirSwing.setRestForce(1)
	var snap = NetSnapshot.take(S)
	var ran: Array = []
	for v in [1, 2]:
		NetSnapshot.restore(S, snap)
		DirSwing.underForce = v
		P = S.fighters[0]
		var out: Array = []
		var turned: float = 0.0
		var off: float = 0.0
		for t in range(500):
			var i := SimIntent.new()
			i.dash = true
			i.mx = 1.0
			i.my = 0.0 if (t / 90) % 2 == 0 else 0.5
			P.hp = P.maxhp
			P.ki = 100.0
			SimCore.step(S, [i])
			out.append([P.x, P.y, P.vx, P.vy, S.frame.x0, S.frame.px, S.frame.py, S.frame.pz, S.swing.left, S.swing.rate])
			if S.swing.active:
				turned = maxf(turned, absf(float(S.swing.left)))
				off = maxf(off, absf(SimWrap.sdx(float(S.swing.pivotX), P.x)))
			S.out.fx.clear()
			S.out.feed.clear()
		ran.append([out, turned, off])
	DirSwing.underForce = 2
	var differ: int = 0
	for t in range(500):
		differ += 0 if ran[0][0][t] == ran[1][0][t] else 1
	ok(float(ran[0][1]) >= 40.0 and float(ran[0][2]) <= 1.0 and differ == 0, "1 in, a real run: a turn of %.0f degrees, its point at most %.2f units off them; with `two` on, %d of 500 ticks play differently" % [float(ran[0][1]), float(ran[0][2]), differ])
	SimCore.dispose(S)


## One on one with a computer: the clock's two integers on the first body are, tick for tick, what the one clock for everybody held there.
func _duel() -> void:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 7, {"p1": false, "p2": true}, SETUP.merged({"horde": false}))   # (named: Orb's switches turn the data's Pile-On on, and a match that doesn't say takes the data's)
	SimCore.step(S, [])
	print("      its stage: a Pile-On %s, %d bodies" % [str(S.hordeOn), S.fighters.size()])
	if S.hordeOn or S.fighters.size() != 2:
		ok(false, "one on one with a computer: NO STAGE, the match isn't one on one, so nothing was read")
		SimCore.dispose(S)
		return
	var P = S.fighters[0]
	var C = S.fighters[1]
	C.x = SimWrap.wrap(P.x + 5000.0)
	for lm in [1, 0]:
		_draws("duel %d" % lm)
		DirSwing._lmForce = lm
		S.T = 100.0
		var stick: int = DirSwing._g(S, DirSwing.N_STICK)
		var since: int = 0
		DirSwing._s(S, DirSwing.N_SINCE, 0)
		var held: Array = [0, -1]
		var wrong: int = 0
		var choice: int = 0
		var passed: int = 0
		var theirs: int = 0
		for t in range(900):
			S.T += SimConst.DT
			for s in range(2):
				held[s] = _next(held[s])
				S.fighters[s].state = "free"
				_hold(S, S.fighters[s], held[s])
			# the rule as it was: whoever flies, the player before the computer (the computer only where the nudge runs)
			var k: int = held[0] if int(held[0]) >= 0 else (held[1] if lm == 0 else -1)
			if k < 0:
				since = 0
			else:
				var word: int = (int(round(float(STICKS[k][0]) * 127.0)) + 128) * 512 + (int(round(float(STICKS[k][1]) * 127.0)) + 128) * 2 + 1
				if since == 0 or word != stick:
					stick = word
					since = int(round(S.T * 60.0)) + 1
			DirSwing._nudgeTick(S)
			var same: bool = DirSwing._g(S, DirSwing.N_STICK) == stick and DirSwing._g(S, DirSwing.N_SINCE) == since
			if not same and wrong == 0:   # the first tick that differs says why: who flies by the rule's own reading, and what it reads
				var who = DirSwing._flyer(S)
				print("      the first that differs, tick %d: held %s; the clock %d since %d, as it was %d since %d; the flier %s; the computer: %s, dash %s, stick %.2f, speed %.0f of %.0f, flat out %s, flies %s, %.0f from its rival (body %d); landmarks %s, a Pile-On %s, %d bodies" % [
					t, str(held), DirSwing._g(S, DirSwing.N_STICK), DirSwing._g(S, DirSwing.N_SINCE), stick, since, "none" if who == null else str(S.fighters.find(who)), str(C.state), str(C.input.dash), float(C.input.mx), C.vx, SimFighter.flightSpeed(S, C, true),
					str(DirSwing._flat(S, C)), str(DirSwing._flies(S, C)), SimWrap.sdx(C.x, DirBrawl.rivalOf(S, C).x), S.fighters.find(DirBrawl.rivalOf(S, C)), str(DirSwing.lmOn()), str(S.hordeOn), S.fighters.size()])
			wrong += 0 if same else 1
			var yes: bool = since > 0 and int(held[0]) >= 0 and int(round(S.T * 60.0)) - (since - 1) >= 60
			choice += 0 if (DirSwing._flyingByChoice(S) != null) == yes else 1
			passed += 1 if yes else 0
			theirs += 1 if int(held[0]) < 0 and int(held[1]) >= 0 else 0
		var none: bool = DirSwing._own(C, DirSwing.N_STICK) == 0 and DirSwing._own(C, DirSwing.N_SINCE) == 0
		ok(wrong == 0 and choice == 0 and passed > 0 and theirs > 0 and none, "one on one with a computer, the nudge %s: the clock's integers differ from before on %d of 900 ticks, its answer on %d (the player past their second on %d ticks, only the computer flying on %d); none on the computer's own: %s" % ["on" if lm == 0 else "off", wrong, choice, passed, theirs, "yes" if none else "no"])
	DirSwing._lmForce = 1
	SimCore.dispose(S)


## One player's word, asked and over, twice: the numbers the two-bit layout gave.
func _oneWord() -> void:
	_line(1)
	DirSwing.underForce = 1
	var got: Array = []
	for _k in range(2):
		_askNow(DirSwing._pointPick(sim, null))
		got.append(DirSwing._pointWord(sim))
		_tick()
		DirSwing._pointTick(sim)
		got.append(DirSwing._pointWord(sim))
		_over()
		got.append(DirSwing._pointWord(sim))
	DirSwing.underForce = 2
	var size: int = players[0].act.dirI.size() - DirHorde._tb()
	ok(got == [1, 17, 4, 5, 21, 4] and size <= DirSwing.P_HAD, "1 in, `two` off: whose turn it is reads %s, as it did ([1, 17, 4, 5, 21, 4]), and nothing new is kept (%d integers, the new one is number %d)" % [str(got), size, DirSwing.P_HAD])


# ---- printed, not judged ---------------------------------------------------------------------------------

## How often a rest gets its turn, by the rules alone: players who take off and land by a seeded draw, scattered over 3,000 units. An invented way of playing, not anybody's: read the numbers
## against each other.
func _often() -> void:
	var d: Dictionary = SimSwing.data()
	var all: int = int(SimHorde.data().rest.ticks)
	var least: float = float(DirSwing._underCfg().leastRate)
	var rests: int = 100
	print("      how often the turn between waves starts, %d seeded rests each. Everybody is in the air or on the ground for 1 to 4 seconds at a time." % rests)
	print("      by the wait alone; and with every other player's limit as well (%.0f units a second standing, 1,000 in the air), at %.0f degrees a second or more:" % [float(d.standingLimit), least])
	var share: Dictionary = {}
	for n in [1, 2, 3, 4, 5, 8]:
		_draws("often %d" % n)
		var waits: int = 0
		var fits: int = 0
		var sum: int = 0
		for _r in range(rests):
			_line(n)
			var until: Array = []
			var up: Array = []
			for q in range(n):
				up.append(_draw(2) == 0)
				until.append(60 + _draw(180))
				_put(players[q], home + _draw(3000), HIGH if up[q] else 0.0)
				players[q].vx = float(_draw(600))
			var started: bool = false
			for t in range(all):
				if DirSwing.restMost(all - t) < float(DirSwing._restCfg().minDeg):
					break
				_tick()
				for q in range(n):
					if t >= int(until[q]):
						up[q] = not up[q]
						until[q] = t + 60 + _draw(180)
						players[q].y += HIGH if up[q] else -HIGH
				DirSwing._pointTick(sim)
				var h: int = DirSwing._pointPick(sim, null)
				if h < 0 or DirSwing._pointWaits(sim):
					continue
				if not started:
					started = true
					waits += 1
					sum += t
				var rate: float = INF
				for q in range(n):
					var far: float = absf(SimWrap.sdx(players[h].x, players[q].x))
					if q != h and far > 1.0:
						rate = minf(rate, rad_to_deg((1000.0 if up[q] else float(d.standingLimit)) / far))
				if rate >= least:
					fits += 1
					break
		share[n] = [waits, fits]
		print("      %d in: %d of %d by the wait (%.1f s into the rest on average), %d of %d with the limits" % [n, waits, rests, float(sum) / 60.0 / float(maxi(1, waits)), fits, rests])
	print("      four against two: %.2f times as often by the wait, %.2f with the limits (Game Design asked to hear of it under 0.50)" % [float(share[4][0]) / float(maxi(1, share[2][0])), float(share[4][1]) / float(maxi(1, share[2][1]))])


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--control="):
			control = a.trim_prefix("--control=")
	if control != "" and not CONTROLS.has(control):
		ok(false, "no such control: %s (there are %s)" % [control, ", ".join(CONTROLS)])
		print("RINGS N: %d check(s) failed" % fails)
		quit(1)
		return
	SimInputData.load_and_apply()
	DirAI.level = "medium"
	DirSwing.wrongForTests = CONTROLS.find(control) + 1
	DirSwing.underForce = 2
	DirSwing._lmForce = 1
	print("-- one player in: as it was")
	_alone()
	_duel()
	_open()
	SimField.data()["limitOff"] = true   # these rows are about whom, not about how fast; _held puts the limits back for its own
	_oneWord()
	for n in NS:
		print("-- %d in" % n)
		_pick(n)
		_keeps(n)
		_waits(n)
		_clocks(n)
		_wait(n)
		_blow(n)
		_held(n)
	_words()
	if control == "":
		_often()
	SimField.data()["limitOff"] = false
	SimSwing.halt(sim)
	sim.fighters = own
	SimHorde.seats = 2
	SimCore.dispose(sim)
	DirSwing.wrongForTests = 0
	DirSwing.underForce = -1
	DirSwing._lmForce = -1
	DirSwing.setRestForce(-1)
	DirAI.level = ""
	if control != "":
		ok(caught > 0, "negative control: %d rows see the old rule" % caught)
	print("RINGS N: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)
