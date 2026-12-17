extends SceneTree
## The ballistic shots' acceptance (brief 4 of the combat overhaul directive, steps 1 to 3; Game Design's rows, docs/design/ballistic-shots.md
## section 6), headless, with the model forced on (SimShots.ballisticOverride; main's data has it off). Row 1, the golden with the switch off, is
## parity's golden check. On the arena, the computer off; the fighters are held where each row puts them, tick by tick.
##   0  the scene holds: a target placed with a velocity is where the script puts him, at that velocity, when the shots step (his own step damps
##      and moves him; the placement allows for it)
##   2  seekers hit what doesn't dodge: bolt, arc and charged, still or straight-flying targets, 600 to 6,000 units, 10 of 10 each
##   1  the real runner (LT and the stick away through the pad, the Escape stance; section 10): caught 10 of 10, 900 back, at three levels, per pair
##   2  unequal levels: a shooter at the top catches a runner at 0, 10 of 10; a shooter at 0 against a runner at the top, reported
##   3  the real sidestep (LT and up held 15, through the pad) from 2,400: the bolt in a run of 6 inside its last 15, the charged shot 8 inside its last
##      18 (the full map printed); LT and up held to arrival begun more than 12 ticks before a bolt arrives is hit (1,200 and 2,400); pressed before a
##      charged shot leaves and held, hit
##   4  the dodge window: an LT tap 0 to 12 ticks before a touch, the body held still, is hit (bolt, charged, lob; the control lets it by); a real
##      slip dodges a bolt only when begun 1 to 10 ticks before arrival (section 11; the charged shot's slip map reported)
##   5  overFlat: every bolt leaves at 1.15 or more of an equal rival's real flat out at every tier, forms included (section 11, corrected)
##   4  one pass (scripted): in 200 or more dodged seekers, none hits after its pass (the target flies back into its line)
##   5  cover: no shot through the ground or the water in computer matches on the planet (it fails when none met cover); a ridge and the water stop it
##   6  the lob: lands on still or straight targets 600 to 6,000; peaks lob.apexBh above the higher end; misses one that stops; clears a 2 bh wall;
##      over the arena's real buildings (structures on), the fighters flying 2.5 bh up over a town: it clears the buildings lower than its arc and lands
##      on him (a bolt fired at him stops on one of them), and a tower above its peak stops it. On the ground: the sites a lob clears, reported.
##      Over the roofs (lob.overRoofBh and towerLineBh, Game Design's C): from the ground it lands on him at every site where an arc
##      overRoofBh over every roof fits under the cap, passing over each roof by half a body height or more; no lob passes a building over
##      the tower line (on the ground or flying); the share of all sites it lands at, and its flight against the old peak, reported
##   7  the crater: a full heavy blast 2 bh, a tapped one smaller; one at a grounded target's feet; none from a hit in the air or another kind;
##      every charged shot that met the ground in the matches dug one
##   8  determinism: a match with the model on replays; a shot that flies and misses draws nothing from S.rng
## Run from the repo root (import once first):  godot --headless --path . --script res://sim/core/tools/ballistic_check.gd
## Ends on the verdict line "BALLISTIC: N check(s) failed" (tools/gate.mjs --verdict).

const BH: float = 75.0
const DT: float = 1.0 / 60.0
var fails: int = 0
var checks: int = 0


func _ok(cond: bool, what: String) -> void:
	checks += 1
	print(("ok    " if cond else "FAIL  ") + what)
	if not cond:
		fails += 1


func _sim(seed: int = 41) -> SimState:
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed, {"p1": false, "p2": false}, {"world": "arena", "intro": false, "horde": false})
	return S


func _hold(f, x: float, y: float, vx: float = 0.0, vy: float = 0.0) -> void:
	f.x = SimWrap.wrap(x)
	f.y = y
	f.vx = vx
	f.vy = vy


## A held body's own step damps his velocity by KX, KY and then moves him by it (measured by _measureK). _place sets him so that when the shots
## step he is at (x, y) moving at (vx, vy): the seeker's lead reads that velocity.
var KX: float = 1.0
var KY: float = 1.0


func _place(f, x: float, y: float, vx: float, vy: float) -> void:
	f.x = SimWrap.wrap(x - vx * DT)
	f.y = y - vy * DT
	f.vx = vx / KX
	f.vy = vy / KY


func _measureK() -> void:
	var S := _sim()
	var f = S.fighters[1]
	var x0: float = _dryX(S, 1000.0, 0.0)
	var y0: float = _top(S, x0, 1000.0) + 3000.0
	_hold(f, x0, y0, 1000.0, 1000.0)
	_hold(S.fighters[0], x0 - 5000.0, y0)
	SimCore.step(S, [null, null])
	KX = f.vx / 1000.0
	KY = f.vy / 1000.0
	SimCore.dispose(S)
	# the self-test: placed at a velocity a dash or a fast flyer has, he is there and at that speed when the shots step
	var worst: float = 0.0
	for v in [[1500.0, 2000.0], [-3400.0, 300.0], [0.0, -2400.0]]:
		var T := _sim()
		var g = T.fighters[1]
		_hold(T.fighters[0], x0 - 5000.0, y0)
		_place(g, x0, y0, float(v[0]), float(v[1]))
		SimCore.step(T, [null, null])
		worst = maxf(worst, maxf(absf(SimWrap.sdx(x0, g.x)) + absf(g.y - y0), absf(g.vx - float(v[0])) + absf(g.vy - float(v[1]))))
		SimCore.dispose(T)
	_ok(worst < 0.01, "0: a placed target is where the script puts him, at its velocity, when the shots step (step damping %.5f, %.5f; worst error %.6f)" % [KX, KY, worst])


## The highest of the ground and the water over the span from x0 by dx.
func _top(S: SimState, x0: float, dx: float) -> float:
	var m: float = -INF
	var k: float = 0.0
	var n: int = int(ceil(absf(dx) / SimConst.COL)) + 1
	for i in range(n + 1):
		var x: float = SimWrap.wrap(x0 + signf(dx) * minf(float(i) * SimConst.COL, absf(dx)))
		m = maxf(m, maxf(WorldTerrain.groundY(S, x), WorldWater.surfaceAt(S, x)))
	return m


## The first x (steps of 400) whose ground stays dry for span units ahead; -1 for none.
func _dryX(S: SimState, span: float, from: float = 0.0) -> float:
	var xs: float = from
	while xs < SimConst.W:
		var dry: bool = true
		var k: float = 0.0
		while k <= span and dry:
			var xk: float = SimWrap.wrap(xs + k)
			dry = WorldWater.surfaceAt(S, xk) <= WorldTerrain.groundY(S, xk)
			k += 50.0
		if dry:
			return xs
		xs += 400.0
	return -1.0


## The first x (steps of 200) whose ground is dry and within tol of its own height for span units ahead (a clear line along the ground); -1 for none.
func _flatX(S: SimState, span: float, tol: float = 20.0) -> float:
	var xs: float = 0.0
	while xs < SimConst.W:
		var g0: float = WorldTerrain.groundY(S, xs)
		var ok: bool = true
		var k: float = 0.0
		while k <= span and ok:
			var xk: float = SimWrap.wrap(xs + k)
			var gk: float = WorldTerrain.groundY(S, xk)
			ok = absf(gk - g0) <= tol and WorldWater.surfaceAt(S, xk) <= gk
			k += SimConst.COL
		if ok:
			return xs
		xs += 200.0
	return -1.0


## Steps S with the fighters where where(t) puts them ([x0, y0, x1, y1, vx1, vy1]) until shot sh ends or ticks run out. Returns
## {cause, t (ticks run), x, y, pass (the tick it stopped seeking, -1), hitAfterPass, maxY, craters (crater events), rng0, rng1}.
func _run(S: SimState, sh, where: Callable, ticks: int) -> Dictionary:
	var out := {"cause": "", "t": 0, "x": 0.0, "y": 0.0, "pass": -1, "hitAfterPass": false, "maxY": sh.y, "craters": [], "rng0": int(S.rng.a), "rng1": 0}
	var wasSeek: bool = sh.mode == SimShots.SEEK
	for t in range(ticks):
		var w: Array = where.call(t)
		_hold(S.fighters[0], float(w[0]), float(w[1]))
		_place(S.fighters[1], float(w[2]), float(w[3]), float(w[4]) if w.size() > 4 else 0.0, float(w[5]) if w.size() > 5 else 0.0)
		SimCore.step(S, [null, null])
		out.t = t + 1
		for e in S.out.fx:
			if e.type == "shot_end" and int(e.id) == sh.id:
				out.cause = String(e.cause)
			elif e.type == "crater":
				out.craters.append({"x": float(e.x), "r": float(e.r), "energy": float(e.energy)})
		S.out.fx.clear()
		S.out.feed.clear()
		if wasSeek and sh.mode == SimShots.LINE and int(out.pass) < 0:
			out.pass = t
		out.maxY = maxf(float(out.maxY), sh.y)
		if sh.dead:
			break
	if String(out.cause) == "hit" and int(out.pass) >= 0:
		out.hitAfterPass = true
	out.x = sh.x
	out.y = sh.y
	out.rng1 = int(S.rng.a)
	return out


# ================================================================ 2: seekers hit what doesn't dodge

func _row2() -> void:
	for kind in ["bolt", "arc", "charged"]:
		var hits: int = 0
		var why: String = ""
		var sps: float = float(SimShots.kinds[kind].speed) * 60.0
		for i in range(10):
			var S := _sim()
			var d: float = 600.0 * float(i + 1)
			var x0: float = _dryX(S, 7000.0, 0.0)
			var y: float = _top(S, x0, d + 600.0) + 1500.0
			# still, or flying a straight line at up to flat out (section 9: any speed up to flat out at his level; level 0 here): [angle from straight
			# away, share of flat out]: across at 90, toward at 120, partly away at 60, across at half speed, toward at three quarters
			var dirs: Array = [[90.0, 1.0], [120.0, 1.0], [60.0, 0.5], [90.0, 0.5], [120.0, 0.75]]
			var dv: Array = dirs[(i / 2) % dirs.size()]
			var ang: float = float(dv[0]) * SimMathx.PI / 180.0
			var sp1: float = float(dv[1]) * _flatOut(0.0)
			var vx1: float = 0.0 if i % 2 == 0 else SimDetMath.cos(ang) * sp1
			var vy1: float = 0.0 if i % 2 == 0 else SimDetMath.sin(ang) * sp1
			var x1: float = x0 + d
			_hold(S.fighters[0], x0, y - SimShots.chest)
			_hold(S.fighters[1], x1, y - SimShots.chest, vx1, vy1)
			var sh = SimShots.fire(S, 0, kind, {"target": 1})
			var path := func(t): return [x0, y - SimShots.chest, x1 + vx1 * DT * float(t + 1), y - SimShots.chest + vy1 * DT * float(t + 1), vx1, vy1]   # a straight line at his velocity
			var r: Dictionary = _run(S, sh, path, 600)
			SimCore.dispose(S)
			if String(r.cause) == "hit":
				hits += 1
			else:
				print("  %s at %d units, %s (%.0f, %.0f a second): ended '%s' after %d ticks" % [kind, int(d), "still" if i % 2 == 0 else "flying", vx1, vy1, String(r.cause), int(r.t)])
				if why == "":
					why = " (%d units, %s: ended '%s' after %d ticks)" % [int(d), "still" if i % 2 == 0 else "flying", String(r.cause), int(r.t)]
		_ok(hits == 10, "2: a %s hits a still target, or one flying straight at up to flat out, from 600 to 6,000 units: %d of 10%s" % [kind, hits, why])


# ================================================================ 3 and 4: the timed sidestep, and one pass

## LT's dash across the shot's path (power.json dash: about 1,000 units a second on its first tick, flat out, 3,500, by tick 12), held `held` ticks,
## from tick s0; then it stops (back: false) or flies back the same way (back: true). The offset across, in units, at tick t.
func _dashAt(t: int, s0: int, held: int, back: bool) -> float:
	var off: float = 0.0
	for k in range(1, t - s0 + 1):
		var sp: float = 0.0
		if k <= held:
			sp = minf(3500.0, 1000.0 + 2500.0 * float(k - 1) / 11.0)
		elif back and k <= 2 * held:
			sp = -minf(3500.0, 1000.0 + 2500.0 * float(k - held - 1) / 11.0)
		off += sp * DT
	return off


## The dash's speed across at tick t (units a second, signed), for the target's velocity.
func _dashV(t: int, s0: int, held: int, back: bool) -> float:
	var k: int = t - s0
	if k < 1:
		return 0.0
	if k <= held:
		return minf(3500.0, 1000.0 + 2500.0 * float(k - 1) / 11.0)
	if back and k <= 2 * held:
		return -minf(3500.0, 1000.0 + 2500.0 * float(k - held - 1) / 11.0)
	return 0.0


## A move of `dist` across at `speed` from tick s0 (the slip: 1.5 bh at 1,125 a second; a brawl step: 0.75 bh): [offset, speed] at tick t.
func _stepAt(t: int, s0: int, dist: float, speed: float) -> Array:
	var off: float = clampf(float(t - s0) * speed * DT, 0.0, dist) if t > s0 else 0.0
	return [off, speed if (t > s0 and off < dist) else 0.0]


## One shot of kind from 2,400 units at a target who moves across by move(t) ([offset in units, speed in units a second]; sign: dir), with that
## velocity. Variant v sets the height and the direction.
func _sidestep(kind: String, v: int, move: Callable, dist: float = 2400.0) -> Dictionary:
	var S := _sim()
	var x0: float = _dryX(S, 3200.0, 0.0)
	var y: float = _top(S, x0, 3000.0) + 6000.0 + 37.0 * float(v)   # high enough that a dash held downward to the end stays clear of the ground
	var dir: float = 1.0 if v % 2 == 0 else -1.0
	var x1: float = x0 + dist
	_hold(S.fighters[0], x0, y - SimShots.chest)
	var m0: Array = move.call(-1)   # where he is, and how fast he moves, when the shot leaves (a dash pressed before the fire is under way)
	_hold(S.fighters[1], x1, y - SimShots.chest + dir * float(m0[0]), 0.0, dir * float(m0[1]))
	var sh = SimShots.fire(S, 0, kind, {"target": 1})
	var path := func(t):
		var m: Array = move.call(t)
		return [x0, y - SimShots.chest, x1, y - SimShots.chest + dir * float(m[0]), 0.0, dir * float(m[1])]
	var r: Dictionary = _run(S, sh, path, 400)
	SimCore.dispose(S)
	return r


## Flat out at level L (power.json flight: flatOut times growth to the level), units a second.
func _flatOut(L: float) -> float:
	return 3500.0 * SimDetMath.pow(SimPower.flatGrowth, L)


## Both fighters at power level step k (0: tier 1 and no power, 1: tier 3, 2: tier 4 and full power, the top); returns SimPower.level of them.
func _setLevel(S: SimState, k: int) -> float:
	for f in S.fighters:
		f.tier = [1, 3, 4][k]
		f.power = [0.0, 0.0, 100.0][k]
	return SimPower.level(S.fighters[0])


## One pass (scripted: the seeker's own rule): LT's dash across the shot's path (the ramp, held 15 ticks) and then back into its line; in every run where
## the seeker passed him, it never hits him after.
## Section 10's seeker life: a bolt and a charged shot fired at a still target 20,000 units off reach him, 10 of 10 (the solved flight time plus 120).
func _rowLongRange() -> void:
	for kind in ["bolt", "charged"]:
		var hits: int = 0
		var why: String = ""
		for v in range(10):
			var S := _sim()
			var x0: float = _dryX(S, 1000.0, 0.0)
			var side: float = 1.0 if v % 2 == 0 else -1.0
			var x1: float = x0 + side * 20000.0
			var y: float = _top(S, x0, side * 20000.0) + 3000.0 + 53.0 * float(v)
			_hold(S.fighters[0], x0, y - SimShots.chest)
			_hold(S.fighters[1], x1, y - SimShots.chest)
			var sh = SimShots.fire(S, 0, kind, {"target": 1})
			var r: Dictionary = _run(S, sh, func(_t): return [x0, y - SimShots.chest, x1, y - SimShots.chest], 2000)
			SimCore.dispose(S)
			if String(r.cause) == "hit":
				hits += 1
			elif why == "":
				why = " (ended '%s' after %d ticks)" % [String(r.cause), int(r.t)]
		_ok(hits == 10, "seek life: a %s fired at a still target 20,000 units off reaches him: %d of 10%s" % [kind, hits, why])


func _rowOnePass() -> void:
	var dodged: int = 0
	var after: int = 0
	for kind in ["bolt", "charged"]:
		var base: Dictionary = _sidestep(kind, 0, func(_t): return [0.0, 0.0])
		var T: int = int(base.t) - 1
		for N in range(1, 31):
			var s0: int = T - N
			if s0 < 0:
				continue
			for v in range(10):
				var r2: Dictionary = _sidestep(kind, v, func(t): return [_dashAt(t, s0, 15, true), _dashV(t, s0, 15, true)])
				if String(r2.cause) != "hit" or bool(r2.hitAfterPass):
					if int(r2.pass) >= 0:
						dodged += 1
						if bool(r2.hitAfterPass):
							after += 1
	_ok(dodged >= 200 and after == 0, "4: one pass: %d dodged seekers whose target flew back into the line, %d hit after the pass" % [dodged, after])


# ================================================================ section 10: the real input path (a pad through SimInputHub)

## A match whose slot 0 is a human on pad 7 through SimInputHub (the game's input path: the stick, LT's dodge edge, its dash, the sprint and the
## Escape stance), slot 1 the shooter (no input; held by script). slots: [slot 0's fighter, slot 1's]. Returns [S, hub].
func _hubMatch(slots: Array, extra: Dictionary = {}) -> Array:
	var hub := SimInputHub.new()
	hub.set_humans(true, false)
	hub.pad_button(7, "south", true)
	hub.pad_button(7, "south", false)
	hub.take_joins()
	hub.set_humans(true, false)
	var su: Dictionary = hub.setup()
	su["intro"] = false
	su["world"] = "arena"
	su["horde"] = false   # one on one, as written: in Orb's state the data's default is a Pile-On
	if not slots.is_empty():
		su["slots"] = slots
	for k in extra:
		su[k] = extra[k]
	var S := SimCore.createSim()
	SimCore.newMatch(S, 41, {"p1": false, "p2": false}, su)
	DirInterrupt.si(S.fighters[1], DirInterrupt.BLAST_AT, S.tick)   # a blast press has been made, as in play: the director's rules decide what a shot that touches does (DirBlast.rules)
	return [S, hub]


var QUIET := SimIntent.new()
var UPY: float = 0.0   # the pad stick's y that flies him up (calibrated)


func _hubStep(S: SimState, hub, xs: float, ys: float) -> void:
	_hold(S.fighters[1], xs, ys)
	SimCore.step(S, [hub.intent(0), QUIET])
	hub.consumed()


## Which way the pad's stick y flies a fighter up: LT and the stick at y = 1 for 12 ticks, and the height he gained.
func _calibrate() -> void:
	var m: Array = _hubMatch([])
	var S: SimState = m[0]
	var hub = m[1]
	var x0: float = _dryX(S, 1000.0, 0.0)
	var y0: float = _top(S, x0, 1000.0) + 6000.0
	_hold(S.fighters[0], x0, y0)
	for t in range(5):
		_hubStep(S, hub, x0 - 3000.0, y0)
		_hold(S.fighters[0], x0, y0)
	hub.pad_stick(7, 0.0, 1.0)
	hub.pad_trigger(7, "lt", 1.0)
	for t in range(12):
		_hubStep(S, hub, x0 - 3000.0, y0)
	UPY = 1.0 if S.fighters[0].y > y0 else -1.0
	print("  the pad's stick y %+.0f flies him up (%.0f in 12 ticks with LT)" % [UPY, absf(S.fighters[0].y - y0)])
	SimCore.dispose(S)


## Fires kind from slot 1 at slot 0 and steps with ctl.call(t) setting the pad each tick, until the shot ends. Returns {cause, t, A (its hit tick
## index, -1)}. hold: [x, y] of the shooter (held), and the runner is free.
func _hubShot(S: SimState, hub, kind: String, o: Dictionary, ctl: Callable, xs: float, ys: float, ticks: int = 800) -> Dictionary:
	var sh = SimShots.fire(S, 1, kind, o)
	var out := {"cause": "", "t": 0}
	if sh == null:
		out.cause = "not fired"
		return out
	for t in range(ticks):
		ctl.call(t)
		_hubStep(S, hub, xs, ys)
		out.t = t + 1
		for e in S.out.fx:
			if e.type == "shot_end" and int(e.id) == sh.id:
				out.cause = String(e.cause)
		S.out.fx.clear()
		S.out.feed.clear()
		if sh.dead:
			break
	return out


func _pairs() -> Array:
	var ids: Array = FighterData.order().slice(0, 2)
	var out: Array = []
	for a in ids:
		for b in ids:
			out.append([a, b])
	return out


## The real runner: slot 0 (the runner, at level kR) holds LT and the stick away for 80 ticks with the shooter (level kS) held 900 back and following;
## then the shooter stops and fires a bolt. Returns {cause, speed (his speed at the fire)}.
func _realRunner(pair: Array, kS: int, kR: int, v: int) -> Dictionary:
	var m: Array = _hubMatch([pair[0], pair[1]])
	var S: SimState = m[0]
	var hub = m[1]
	var r = S.fighters[0]
	var s = S.fighters[1]
	r.tier = [1, 3, 4][kR]
	r.power = [0.0, 0.0, 100.0][kR]
	s.tier = [1, 3, 4][kS]
	s.power = [0.0, 0.0, 100.0][kS]
	var side: float = 1.0 if v % 2 == 0 else -1.0
	var x0: float = _dryX(S, 1000.0, 0.0)
	var y: float = _top(S, x0, 1000.0) + 6000.0 + 41.0 * float(v)
	_hold(r, x0, y)
	hub.pad_stick(7, side, 0.0)
	hub.pad_trigger(7, "lt", 1.0)
	for t in range(80):
		_hubStep(S, hub, r.x - side * 900.0, r.y)   # the shooter keeps 900 behind him while he gets up to flat out
	var xs: float = SimWrap.wrap(r.x - side * 900.0)
	var ys: float = r.y
	var speed: float = SimDetMath.hypot(r.vx, r.vy)
	var res: Dictionary = _hubShot(S, hub, "bolt", {"target": 0}, func(_t): pass, xs, ys)
	res["speed"] = speed
	SimCore.dispose(S)
	return res


func _rowRealRunner() -> void:
	for k in range(3):
		for pair in _pairs():
			var hits: int = 0
			var sp: float = 0.0
			var why: String = ""
			for v in range(10):
				var r: Dictionary = _realRunner(pair, k, k, v)
				sp = float(r.speed)
				if String(r.cause) == "hit":
					hits += 1
				elif why == "":
					why = " (ended '%s' after %d ticks)" % [String(r.cause), int(r.t)]
			_ok(hits == 10, "1: the real runner (LT and the stick away, through the pad), level step %d, %s running from %s's bolt, 900 back: caught %d of 10 (he flies %.0f a second)%s" % [k, pair[0], pair[1], hits, sp, why])
	# unequal levels: shooter at the top against a runner at 0, caught; shooter at 0 against a runner at the top, reported
	var pr: Array = _pairs()[0]
	var up: int = 0
	var down: int = 0
	for v in range(10):
		if String(_realRunner(pr, 2, 0, v).cause) == "hit":
			up += 1
		if String(_realRunner(pr, 0, 2, v).cause) == "hit":
			down += 1
	_ok(up == 10, "2: unequal levels: a shooter at the top (level 1) catches a runner at level 0, 900 back: %d of 10" % up)
	# section 10, B1: LT and the stick away flies the level's flat out at any gap (900, 3,000 and 9,000 units), the Escape stance adding nothing
	var worstB1: float = 0.0
	var atB1: String = ""
	for k2 in range(3):
		for gap in [900.0, 3000.0, 9000.0]:
			var mb: Array = _hubMatch([])
			var Sb: SimState = mb[0]
			var hb = mb[1]
			for f in Sb.fighters:
				f.tier = [1, 3, 4][k2]
				f.power = [0.0, 0.0, 100.0][k2]
			var xb: float = _dryX(Sb, 1000.0, 0.0)
			var yb: float = _top(Sb, xb, 1000.0) + 6000.0
			_hold(Sb.fighters[0], xb, yb)
			hb.pad_stick(7, 1.0, 0.0)
			hb.pad_trigger(7, "lt", 1.0)
			for t in range(80):
				_hubStep(Sb, hb, Sb.fighters[0].x - gap, yb)
			var fo: float = SimDetMath.hypot(Sb.fighters[0].vx, Sb.fighters[0].vy)
			var want: float = SimShots.flatOut(Sb, Sb.fighters[0])
			var over: float = fo / want
			if absf(over - 1.0) > absf(worstB1 - 1.0) or atB1 == "":
				worstB1 = over
				atB1 = "level step %d, %d units: %.0f against %.0f, stance %s" % [k2, int(gap), fo, want, str(Sb.fighters[0].stance)]
			SimCore.dispose(Sb)
	_ok(absf(worstB1 - 1.0) <= 0.005, "1: B1: LT and the stick away (the Escape stance) flies the level's flat out at 900, 3,000 and 9,000 units, the stance adding nothing (the furthest off: %.4f, %s)" % [worstB1, atB1])
	print("  2: reported: a shooter at level 0 against a runner at the top (level 1), 900 back: caught %d of 10 (power has weight)" % down)


## The real sidestep: slot 0 is still until tick s0 (counted from the fire), then LT and the stick up are held `held` ticks (400: to the end) and let
## go. Returns the shot's cause. dist: the gap; v: the height.
func _realSide(kind: String, dist: float, s0: int, held: int, v: int, tap: bool = false, dir: float = 1.0, pre: int = 0) -> Dictionary:
	var m: Array = _hubMatch([])
	var S: SimState = m[0]
	var hub = m[1]
	var x0: float = _dryX(S, 3200.0, 0.0)
	var y: float = _top(S, x0, 3000.0) + 6000.0 + 37.0 * float(v)
	var xs: float = x0 - dist
	_hold(S.fighters[0], x0, y)
	for t in range(3):
		_hubStep(S, hub, xs, y)
		_hold(S.fighters[0], x0, y)
	if pre > 0:   # pressed before the fire, and held
		hub.pad_stick(7, 0.0, UPY * dir)
		hub.pad_trigger(7, "lt", 1.0)
		for t in range(pre):
			_hubStep(S, hub, xs, S.fighters[0].y)
	var ctl := func(t):
		if pre > 0:
			return
		if t == s0:
			hub.pad_stick(7, 0.0, UPY * dir)
			hub.pad_trigger(7, "lt", 1.0)
		if t == s0 + held:
			hub.pad_trigger(7, "lt", 0.0)
			hub.pad_stick(7, 0.0, 0.0)
	var o: Dictionary = {"target": 0} if kind != "lob" else {"lobAt": 0}
	var res: Dictionary = _hubShot(S, hub, kind, o, ctl, xs, y if pre == 0 else S.fighters[0].y)
	SimCore.dispose(S)
	return res


func _rowRealSidestep() -> void:
	for spec in [["bolt", 15, 6], ["charged", 18, 8]]:
		var kind: String = spec[0]
		var last: int = int(spec[1])
		var need: int = int(spec[2])
		var base: Dictionary = _realSide(kind, 2400.0, 10000, 0, 0)
		var A: int = int(base.t) - 1
		if String(base.cause) != "hit":
			_ok(false, "3: a %s at a still target 2,400 off did not hit him ('%s')" % [kind, String(base.cause)])
			continue
		var map: Array = []
		var full: Array = []
		for N in range(1, 31):
			if A - N < 0:
				continue
			var dg: int = 0
			for v in range(10):
				if String(_realSide(kind, 2400.0, A - N, 15, v).cause) != "hit":
					dg += 1
			map.append("%d:%d" % [N, dg])
			if dg == 10:
				full.append(N)
		var best: int = 0
		var run: int = 0
		for N in range(1, last + 1):
			run = run + 1 if full.has(N) else 0
			best = maxi(best, run)
		print("  3: the real sidestep (LT and up held 15) against a %s from 2,400 (it reaches him %d ticks after its fire): pressed N ticks before : dodged of 10 = %s" % [kind, A, ", ".join(map)])
		_ok(best >= need, "3: the real sidestep dodges a %s for every start in a run of %d inside its last %d (the longest run: %d)" % [kind, need, last, best])
		if kind == "bolt":
			for dist in [1200.0, 2400.0]:
				var b2: Dictionary = _realSide(kind, dist, 10000, 0, 0)
				var A2: int = int(b2.t) - 1
				var bad: Array = []
				for N in range(13, A2 + 1):
					for v in [0, 5]:
						if String(_realSide(kind, dist, A2 - N, 400, v).cause) != "hit":
							bad.append(N)
							break
				_ok(bad.is_empty(), "3: from %d, the real LT and up held to arrival, begun more than 12 ticks before the bolt arrives, is hit%s" % [int(dist), "" if bad.is_empty() else " (dodged when begun " + str(bad) + " before)"])
		else:
			var hit10: int = 0
			for v in range(10):
				if String(_realSide(kind, 2400.0, 0, 0, v, false, 1.0, 12 + 2 * v).cause) == "hit":
					hit10 += 1
			_ok(hit10 == 10, "3: the real LT and up pressed 12 to 30 ticks before a charged shot leaves and held is hit: %d of 10" % hit10)


## The dodge window: an LT tap k ticks before the shot touches, the body held where he is by script: hit, for the bolt, the charged shot and the
## lob (the control: with the window passing shots, the same tap lets it by).
func _tapHeld(kind: String, k: int, v: int) -> Dictionary:
	var m: Array = _hubMatch([])
	var S: SimState = m[0]
	var hub = m[1]
	var x0: float = _flatX(S, 2600.0, 40.0) if kind == "lob" else _dryX(S, 3200.0, 0.0)
	var xs: float = x0 - 2400.0
	if kind == "lob":   # the lob's scene on one flat, dry stretch: the shooter at its start, him 2,400 along
		xs = x0
		x0 = x0 + 2400.0
	var y: float = (WorldTerrain.groundY(S, x0) if kind == "lob" else _top(S, x0, 3000.0) + 6000.0) + 31.0 * float(v)
	var ys: float = y if kind != "lob" else WorldTerrain.groundY(S, xs)
	_hold(S.fighters[0], x0, y)
	var A: int = -1
	if k >= 0:
		# the touch tick: the same scene with no tap
		var m2: Array = _hubMatch([])
		var S2: SimState = m2[0]
		var hub2 = m2[1]
		_hold(S2.fighters[0], x0, y)
		_hold(S2.fighters[1], xs, ys)
		var o2: Dictionary = {"target": 0} if kind != "lob" else {"lobAt": 0}
		var b: Dictionary = _hubShot(S2, hub2, kind, o2, func(_t): _hold(S2.fighters[0], x0, y), xs, ys)
		A = int(b.t) - 1
		SimCore.dispose(S2)
	var ctl := func(t):
		_hold(S.fighters[0], x0, y)
		if t == A - k:
			hub.pad_trigger(7, "lt", 1.0)
		if t == A - k + 1:
			hub.pad_trigger(7, "lt", 0.0)
	var o: Dictionary = {"target": 0} if kind != "lob" else {"lobAt": 0}
	_hold(S.fighters[1], xs, ys)
	var res: Dictionary = _hubShot(S, hub, kind, o, ctl, xs, ys)
	res["A"] = A
	SimCore.dispose(S)
	return res


func _rowDodgeWindow() -> void:
	for kind in ["bolt", "charged", "lob"]:
		var hits: int = 0
		var miss: Array = []
		var ks: Array = [0, 1, 2, 3, 4, 6, 8, 10, 11, 12]
		for v in range(10):
			var r: Dictionary = _tapHeld(kind, int(ks[v]), v)
			if String(r.cause) == "hit":
				hits += 1
			else:
				miss.append("%d:%s" % [int(ks[v]), String(r.cause)])
		_ok(hits == 10, "4: an LT tap 0 to 12 ticks before a %s touches, the body held still: hit %d of 10%s" % [kind, hits, "" if miss.is_empty() else " (" + ", ".join(miss) + ")"])
	var was: bool = SimShots.balDodgePasses
	SimShots.balDodgePasses = true
	var c: Dictionary = _tapHeld("bolt", 3, 0)
	SimShots.balDodgePasses = was
	_ok(String(c.cause) != "hit", "4: the control: with the dodge window passing shots, the same tap 3 ticks before lets the bolt by (it ended '%s')" % String(c.cause))
	# how far a real tap carries him (LT tapped 2 or 4 ticks with the stick up, no shot): the slip's own distance, for the report
	for tap in [2, 4]:
		var mm: Array = _hubMatch([])
		var Sm: SimState = mm[0]
		var hm = mm[1]
		var xm: float = _dryX(Sm, 1000.0, 0.0)
		var ym: float = _top(Sm, xm, 1000.0) + 6000.0
		_hold(Sm.fighters[0], xm, ym)
		for t in range(3):
			_hubStep(Sm, hm, xm - 3000.0, ym)
			_hold(Sm.fighters[0], xm, ym)
		hm.pad_stick(7, 0.0, UPY)
		hm.pad_trigger(7, "lt", 1.0)
		for t in range(40):
			if t == tap:
				hm.pad_trigger(7, "lt", 0.0)
				hm.pad_stick(7, 0.0, 0.0)
			_hubStep(Sm, hm, xm - 3000.0, ym)
		print("  4: a real LT tap of %d ticks with the stick up carries him %.0f units (%.2f bh; Game Design's slip: 1.5 bh)" % [tap, Sm.fighters[0].y - ym, (Sm.fighters[0].y - ym) / BH])
		SimCore.dispose(Sm)
	# real slips (section 11: a real late dodge): LT tapped 2 or 4 ticks with the stick up or down, the body free, from 1,200 and 2,400. Against a bolt,
	# a slip dodges only when begun 1 to 10 ticks before arrival, never earlier (the tap with the body held still never dodges: the rows above).
	# Against the charged shot, the map is reported.
	for kind in ["bolt", "charged"]:
		var slipped: int = 0
		var runs: int = 0
		var early: Array = []
		var map: Array = []
		for dist in [1200.0, 2400.0]:
			var b: Dictionary = _realSide(kind, dist, 10000, 0, 0)
			var A: int = int(b.t) - 1
			var row: Array = []
			for N in range(1, 31):
				if A - N < 0:
					continue
				var dg: int = 0
				for v in range(4):
					var r2: Dictionary = _realSide(kind, dist, A - N, 2 if v % 2 == 0 else 4, v, true, 1.0 if v < 2 else -1.0)
					runs += 1
					if String(r2.cause) != "hit":
						dg += 1
						slipped += 1
						if N > 10:
							early.append("%d@%d" % [N, int(dist)])
				row.append("%d:%d" % [N, dg])
			map.append("from %d (it arrives on tick %d): %s" % [int(dist), A, ", ".join(row)])
		print("  4: real slips against a %s, begun N ticks before arrival : dodged of 4: %s" % [kind, "; ".join(map)])
		if kind == "bolt":
			_ok(runs >= 188 and early.is_empty(), "4: a real slip (LT tapped 2 or 4 ticks, up or down) dodges a bolt only when begun 1 to 10 ticks before arrival: %d of %d dodge, none begun earlier%s" % [slipped, runs, "" if early.is_empty() else " (begun earlier: " + ", ".join(early) + ")"])
		else:
			print("  4: reported: real slips against the charged shot: %d of %d dodge%s" % [slipped, runs, "" if early.is_empty() else " (begun more than 10 ticks before: " + ", ".join(early) + ")"])


## overFlat holds the margin: at the three level steps and with flat out at 3,500 and 7,000 on the setup's slider, for every pair on the roster,
## the shooter's bolt leaves at 1.15 or more of an equal rival's real flat out at every tier, forms included (section 11 and its correction note: the
## top-tier exception is dropped; the real runner row is what binds). The rival flies LT and away 80 ticks through the pad.
func _rowOverFlat() -> void:
	var worsts: Array = [INF, INF, INF]
	var ats: Array = ["", "", ""]
	for flat in [3500.0, 7000.0]:
		for k in range(3):
			for pair in _pairs():
				var m: Array = _hubMatch([pair[0], pair[1]], {"flatOut": flat})
				var S: SimState = m[0]
				var hub = m[1]
				for f in S.fighters:
					f.tier = [1, 3, 4][k]
					f.power = [0.0, 0.0, 100.0][k]
				var x0: float = _dryX(S, 1000.0, 0.0)
				var y: float = _top(S, x0, 1000.0) + 6000.0
				_hold(S.fighters[0], x0, y)
				hub.pad_stick(7, 1.0, 0.0)
				hub.pad_trigger(7, "lt", 1.0)
				for t in range(80):
					_hubStep(S, hub, S.fighters[0].x - 3000.0, y)
				var fo: float = SimDetMath.hypot(S.fighters[0].vx, S.fighters[0].vy)
				var sh = SimShots.fire(S, 1, "bolt", {"target": 0})
				var bs: float = SimDetMath.hypot(sh.vx, sh.vy) if sh != null else 0.0
				var ratio: float = bs / maxf(fo, 0.000001)
				if ratio < float(worsts[k]):
					worsts[k] = ratio
					ats[k] = "flat out %d, %s's bolt %.0f against %s's flight %.0f" % [int(flat), pair[1], bs, pair[0], fo]
				SimCore.dispose(S)
	_ok(minf(float(worsts[0]), float(worsts[1])) >= 1.15, "5: overFlat: at levels 0 and 0.5 (flat out 3,500 and 7,000), every bolt leaves at 1.15 or more of an equal rival's real flat out (the least: %.3f at level 0, %s; %.3f at 0.5, %s)" % [float(worsts[0]), ats[0], float(worsts[1]), ats[1]])
	_ok(float(worsts[2]) >= 1.15, "5: overFlat: at the top tier, forms included, every bolt leaves at 1.15 or more of an equal rival's real flat out (the least: %.3f, %s)" % [float(worsts[2]), ats[2]])


# ================================================================ 5 and 7 (batch): three computer matches

## 200 shots aimed down into the arena, spread along it (land, slopes and sea), each kind in turn, at angles from 10 to 80 degrees below level:
## none goes through the ground or the water, each stops on one or the other, and every charged one that meets the ground digs a crater.
func _batchScripted() -> void:
	var through: int = 0
	var stoppedN: int = 0
	var lifeN: int = 0
	var chargedGround: int = 0
	var chargedDug: int = 0
	var kinds2: Array = ["bolt", "arc", "charged", "lob", "shard"]
	for i in range(200):
		var S := _sim()
		var x0: float = float(i) * SimConst.W / 200.0
		var y0: float = maxf(WorldTerrain.groundY(S, x0), WorldWater.surfaceAt(S, x0)) + 300.0
		var kind: String = kinds2[i % kinds2.size()]
		var ang: float = (10.0 + 70.0 * float((i * 7) % 20) / 19.0) * SimMathx.PI / 180.0
		var side: float = 1.0 if i % 2 == 0 else -1.0
		_hold(S.fighters[0], x0, y0 - SimShots.chest)
		_hold(S.fighters[1], x0 + 5000.0, y0 + 4000.0)
		var sh = SimShots.fire(S, 0, kind, {"ux": side * SimDetMath.cos(ang), "uy": -SimDetMath.sin(ang)})
		var px: float = sh.x
		var py: float = sh.y
		var cause: String = ""
		var dug: bool = false
		for t in range(400):
			_hold(S.fighters[0], x0, y0 - SimShots.chest)
			_hold(S.fighters[1], x0 + 5000.0, y0 + 4000.0)
			SimCore.step(S, [null, null])
			for e in S.out.fx:
				if e.type == "shot_end" and int(e.id) == sh.id:
					cause = String(e.cause)
				elif e.type == "crater":
					dug = true
			S.out.fx.clear()
			S.out.feed.clear()
			if not sh.dead:
				var dx: float = SimWrap.sdx(px, sh.x)
				var n: int = maxi(1, int(ceil(absf(dx) / 2.0)))
				for j in range(n + 1):
					var q: float = float(j) / float(n)
					var x: float = SimWrap.wrap(px + dx * q)
					var y: float = py + (sh.y - py) * q
					if y < WorldTerrain.groundY(S, x) - 0.01 or y < WorldWater.surfaceAt(S, x) - 0.01:
						through += 1
						break
			px = sh.x
			py = sh.y
			if sh.dead:
				break
		SimCore.dispose(S)
		if cause == "ground" or cause == "water":
			stoppedN += 1
		elif cause == "life":
			lifeN += 1   # (a shard's 24 ticks can run out before it comes down: a burst in the air, not a pass)
		if kind == "charged" and cause == "ground":
			chargedGround += 1
			if dug:
				chargedDug += 1
	_ok(through == 0 and stoppedN + lifeN == 200 and stoppedN > 0, "5: 200 shots aimed down into the land and the sea: %d stopped on the ground or the water, %d burst at the end of their life in the air, %d went through" % [stoppedN, lifeN, through])
	_ok(chargedGround > 0 and chargedGround == chargedDug, "7: every charged shot of them that met the ground dug a crater (%d of %d)" % [chargedDug, chargedGround])


func _batch() -> void:
	var through: int = 0
	var stopped: int = 0
	var chargedGround: int = 0
	var chargedDug: int = 0
	var flew: int = 0
	var matches: int = 0
	# computer matches on the default planet, until shots have met the ground or the water and a charged shot the ground (at most 60). A computer's
	# charged shot meets the ground in about one match in ten (seeds 51 to 110: 7 on main 7ac72811, the first at 60; 5 on window 4's combined tree,
	# the first at 77, so 20 found none there)
	for seed in range(51, 111):
		if stopped >= 5 and chargedGround >= 1:
			break
		matches += 1
		var S := SimCore.createSim()
		SimCore.newMatch(S, seed, {"p1": true, "p2": true}, {"intro": false, "horde": false})
		var last: Dictionary = {}
		for t in range(3000):
			SimCore.step(S)
			var ends: Dictionary = {}
			var dug: Array = []
			for e in S.out.fx:
				if e.type == "shot_end":
					ends[int(e.id)] = [String(e.cause), String(e.kind), float(e.x)]
				elif e.type == "crater":
					dug.append(float(e.x))
			for id in ends:
				var c: Array = ends[id]
				if c[0] == "ground" or c[0] == "water":
					stopped += 1
				if c[1] == "charged" and c[0] == "ground":
					chargedGround += 1
					for cx in dug:
						if absf(SimWrap.sdx(float(c[2]), cx)) <= 3.0 * float(SimShots.kinds.charged.r):
							chargedDug += 1
							break
			S.out.fx.clear()
			S.out.feed.clear()
			var now: Dictionary = {}
			for sh in S.shots:
				if sh.dead or sh.mode == SimShots.MINE or sh.wild:
					continue
				now[sh.id] = [sh.x, sh.y]
				if last.has(sh.id):
					flew += 1
					var p: Array = last[sh.id]
					var dx: float = SimWrap.sdx(float(p[0]), sh.x)
					var n: int = maxi(1, int(ceil(absf(dx) / 2.0)))
					for j in range(n + 1):
						var q: float = float(j) / float(n)
						var x: float = SimWrap.wrap(float(p[0]) + dx * q)
						var y: float = float(p[1]) + (sh.y - float(p[1])) * q
						if y < WorldTerrain.groundY(S, x, sh.z) - 0.01 or y < WorldWater.surfaceAt(S, x) - 0.01:
							through += 1
							break
			last = now
		SimCore.dispose(S)
	print("  %d computer matches on the planet: %d shot-ticks flown, %d shots stopped by the ground or the water, %d charged shots met the ground" % [matches, flew, stopped, chargedGround])
	_ok(flew > 0 and stopped > 0 and through == 0, "5: computer matches: shots met the ground or the water (%d) and none passed through (%d shot-ticks; %d through; it fails on none met)" % [stopped, flew, through])
	_ok(chargedGround > 0 and chargedGround == chargedDug, "7: computer matches: every charged shot that met the ground dug a crater (%d of %d; it fails on none)" % [chargedDug, chargedGround])


# ================================================================ 5: a ridge and the water between

func _row5() -> void:
	# a ridge: a bolt at a target behind a ridge as high as their line plus 300 meets the ridge, not him
	var S := _sim()
	var x0: float = _dryX(S, 3000.0, 0.0)
	var y: float = _top(S, x0, 2400.0) + 400.0
	var mid: int = int(SimWrap.wrap(x0 + 1200.0) / SimConst.COL)
	for c in range(mid - 3, mid + 4):
		S.deform[(c + SimConst.NC) % SimConst.NC] += (y + 300.0) - WorldTerrain.groundY(S, float(c) * SimConst.COL)
	var raised: bool = WorldTerrain.groundY(S, float(mid) * SimConst.COL) >= y + 299.0
	_hold(S.fighters[0], x0, y - SimShots.chest)
	_hold(S.fighters[1], x0 + 2400.0, y - SimShots.chest)
	var sh = SimShots.fire(S, 0, "bolt", {"target": 1})
	var r: Dictionary = _run(S, sh, func(_t): return [x0, y - SimShots.chest, x0 + 2400.0, y - SimShots.chest], 300)
	SimCore.dispose(S)
	_ok(raised and String(r.cause) == "ground", "5: a target behind a ridge is not hit through it (the bolt ended '%s'%s)" % [String(r.cause), "" if raised else "; the ridge was not raised"])
	# under the water: a bolt from above at a target under the surface meets the water
	var W := _sim()
	var xs: float = -1.0
	var x: float = 0.0
	while x < SimConst.W and xs < 0.0:
		if WorldWater.surfaceAt(W, x) - WorldTerrain.groundY(W, x) > 600.0 and WorldWater.surfaceAt(W, x + 1500.0) - WorldTerrain.groundY(W, x + 1500.0) > 600.0:
			xs = x
		x += 400.0
	if xs < 0.0:
		_ok(false, "5: the arena has no water 600 deep for the under-the-surface row")
		return
	var sea: float = WorldWater.surfaceAt(W, xs + 1500.0)
	_hold(W.fighters[0], xs, sea + 500.0 - SimShots.chest)
	_hold(W.fighters[1], xs + 1500.0, sea - 300.0)
	var s2 = SimShots.fire(W, 0, "bolt", {"target": 1})
	var r2: Dictionary = _run(W, s2, func(_t): return [xs, sea + 500.0 - SimShots.chest, xs + 1500.0, sea - 300.0], 300)
	SimCore.dispose(W)
	_ok(String(r2.cause) == "water", "5: a target under the water is not hit through it (the bolt ended '%s')" % String(r2.cause))


# ================================================================ 6: the lob

func _row6() -> void:
	var lands: int = 0
	var why: String = ""
	var apexOk: bool = true
	var apexWhy: String = ""
	for i in range(10):
		var S := _sim()
		var d: float = 600.0 * float(i + 1)
		var flying: bool = i % 2 == 1
		var x0: float = _dryX(S, 7000.0, 0.0) if flying else _flatX(S, d + 200.0, 40.0)
		var g0: float = WorldTerrain.groundY(S, x0)
		var x1: float = x0 + d
		var vx1: float = (800.0 if i % 4 == 1 else -800.0) if flying else 0.0
		var y1: float = (_top(S, x0, d + 1500.0) + 500.0) if flying else WorldTerrain.groundY(S, x1)
		_hold(S.fighters[0], x0, g0)
		_hold(S.fighters[1], x1, y1, vx1, 0.0)
		var sh = SimShots.fire(S, 0, "lob", {"lobAt": 1})
		var top: float = maxf(sh.y, sh.py) + float(SimShots.balApex)
		var path := func(t): return [x0, g0, x1 + vx1 * DT * float(t + 1), y1, vx1, 0.0]
		var r: Dictionary = _run(S, sh, path, 1200)
		var tx: float = x1 + vx1 * DT * float(int(r.t))   # (where the script had him on the shot's last tick)
		var near: bool = SimDetMath.hypot(SimWrap.sdx(tx, float(r.x)), float(r.y) - (y1 + SimShots.chest)) <= 1.5 * BH
		SimCore.dispose(S)
		if String(r.cause) == "hit" or near:
			lands += 1
		elif why == "":
			why = " (%d units, %s: ended '%s' %.0f off)" % [int(d), "flying" if flying else "still", String(r.cause), absf(SimWrap.sdx(tx, float(r.x)))]
		if absf(float(r.maxY) - top) > 1.0:
			apexOk = false
			apexWhy = " (%d units: peaked %.2f, the rule %.2f)" % [int(d), float(r.maxY), top]
	_ok(lands == 10, "6: a lob lands within its burst of a still or straight-flying target from 600 to 6,000 units: %d of 10%s" % [lands, why])
	_ok(apexOk, "6: every lob peaks lob.apexBh (%.0f) above the higher end%s" % [float(SimShots.balApex), apexWhy])
	# a target that stops after the release: missed, and more than 2 bh from the solved point
	var M := _sim()
	var mx0: float = _dryX(M, 4000.0, 0.0)
	var my: float = _top(M, mx0, 4000.0) + 500.0
	_hold(M.fighters[0], mx0, WorldTerrain.groundY(M, mx0))
	_hold(M.fighters[1], mx0 + 1800.0, my, 1500.0, 0.0)
	var ms = SimShots.fire(M, 0, "lob", {"lobAt": 1})
	var spx: float = ms.px
	var mr: Dictionary = _run(M, ms, func(_t): return [mx0, WorldTerrain.groundY(M, mx0), mx0 + 1800.0, my, 0.0, 0.0], 1200)
	SimCore.dispose(M)
	var off: float = absf(SimWrap.sdx(mx0 + 1800.0, spx))
	_ok(String(mr.cause) != "hit" and off > 2.0 * BH, "6: a lob misses a target that stops after the release, %.0f units (more than 2 bh) from the solved point (it ended '%s')" % [off, String(mr.cause)])
	# a 2 bh wall midway: the lob clears it and lands on him
	var Wl := _sim()
	var wx0: float = _flatX(Wl, 1400.0, 20.0)
	var wg0: float = WorldTerrain.groundY(Wl, wx0)
	var wx1: float = wx0 + 1200.0
	var wg1: float = WorldTerrain.groundY(Wl, wx1)
	var mid: int = int(SimWrap.wrap(wx0 + 600.0) / SimConst.COL)
	var wallTop: float = maxf(wg0, wg1) + 2.0 * BH
	for c in range(mid - 1, mid + 2):
		Wl.deform[(c + SimConst.NC) % SimConst.NC] += wallTop - WorldTerrain.groundY(Wl, float(c) * SimConst.COL)
	_hold(Wl.fighters[0], wx0, wg0)
	_hold(Wl.fighters[1], wx1, wg1)
	var ws = SimShots.fire(Wl, 0, "lob", {"lobAt": 1})
	var wr: Dictionary = _run(Wl, ws, func(_t): return [wx0, wg0, wx1, wg1], 1200)
	SimCore.dispose(Wl)
	_ok(String(wr.cause) == "hit", "6: a lob clears a 2 bh wall standing midway and lands on him (it ended '%s')" % String(wr.cause))


# ================================================================ 6, buildings: over the houses, stopped by a tower

const LOB_FLY: float = 2.5 * BH   # the fighters fly this far above the ground for the rows: the arena's houses stand 3 to 4.6 bh, and a lob peaks
                                  # lob.apexBh above the higher chest
const LOB_GAP: float = 3.0 * BH   # the fighters are this far outside the footprint of the building a site is made around


## Lobs across the arena's real buildings, with structures on (as in a match): the site is made around one building in reach of the fight plane,
## the fighters LOB_GAP outside its footprint either side, over a field level with their feet, neither inside any building's footprint. Every
## standing building in reach between them is in the lob's way, and it meets each by touch as it flies (the lob's own solve, stepped by hand).
## Flying LOB_FLY up over a town (the rows):
##   - where the lob's arc clears every building between them by half a body height, it lands on him, and a bolt fired straight at him from
##     the same place stops on one of those buildings (so they are really in the way);
##   - where the building the site is made around has its roof half a body height above the lob's peak (and the arc clears the rest), it stops
##     the lob on its face, and he takes nothing.
## Reported, not a row: how many sites a lob clears with the fighters on the ground, and LOB_FLY up. The arena's buildings near the plane are 3 bh
## tall or more. Without lob.overRoofBh a lob peaks 3 bh above the higher chest (lob.apexBh), and from the ground it cleared none of them.
func _row6Buildings() -> void:
	var st0: bool = SimShots.structures
	SimShots.structures = true
	var S := _sim()
	var ins: Array = []   # the standing buildings in reach of the fight plane
	for bi in range(S.buildings.size()):
		var b = S.buildings[bi]
		if b.alive and WorldStructures.dz(b) <= WorldStructures.Z_REACH:
			ins.append(bi)
	var low: Dictionary = {}
	var tall: Dictionary = {}
	var sites: int = 0
	var groundSites: int = 0
	var groundClear: int = 0
	var flyClear: int = 0
	for bi in ins:
		var site: Dictionary = _lobSite(S, ins, bi, LOB_FLY)
		if not site.is_empty():
			sites += 1
			if float(site.clear) >= 0.0:
				flyClear += 1
			if low.is_empty() and bool(site.low):
				low = site
			if tall.is_empty() and bool(site.tall):
				tall = site
		var gs: Dictionary = _lobSite(S, ins, bi, 0.0)
		if not gs.is_empty():
			groundSites += 1
			if float(gs.clear) >= 0.0:
				groundClear += 1
	SimCore.dispose(S)
	print("ballistic: lob over buildings: %d buildings in reach of the plane; flying %.1f bh up, %d sites; a low one: %s; a tower: %s" % [ins.size(), LOB_FLY / BH, sites, _siteText(low), _siteText(tall)])
	print("ballistic: lob over buildings (reported): a lob clears every building between them at %d of %d sites with the fighters on the ground, at %d of %d with them %.1f bh up" % [groundClear, groundSites, flyClear, sites, LOB_FLY / BH])
	if low.is_empty() or tall.is_empty():
		_ok(false, "6: flying %.1f bh up over the arena's towns there is a site where a lob clears the buildings between and one with a tower above its peak (low %s, tower %s)" % [LOB_FLY / BH, str(not low.is_empty()), str(not tall.is_empty())])
		SimShots.structures = st0
		return
	var rb: Dictionary = _lobAt(low, "bolt", {"target": 1})
	var rl: Dictionary = _lobAt(low, "lob", {"lobAt": 1})
	var rt: Dictionary = _lobAt(tall, "lob", {"lobAt": 1})
	SimShots.structures = st0
	_ok(String(rb.cause) == "building" and int(rb.on) >= 0, "6: flying %.1f bh up over a town, a bolt fired at him stops on a building between them (it ended '%s'%s)" % [LOB_FLY / BH, String(rb.cause), " on building %d" % int(rb.on) if int(rb.on) >= 0 else ", on none of them"])
	_ok(String(rl.cause) == "hit", "6: a lob from the same place clears the %d building(s) between them (the highest roof %.1f bh above their feet, %.1f above the ground; the arc %.1f bh above the closest roof, its touch allowed for) and lands on him (it ended '%s' after %d ticks)" % [int(low.n), float(low.h) / BH, float(low.h) / BH + LOB_FLY / BH, float(low.clear) / BH, String(rl.cause), int(rl.t)])
	_ok(String(rt.cause) == "building" and int(rt.on) == int(tall.bi) and float(rt.y) < float(tall.roof), "6: a tower whose roof is %.1f bh above their feet, %.1f bh above the lob's peak, stops the lob on its face (it ended '%s'%s, %.1f bh below the roof)" % [float(tall.h) / BH, (float(tall.roof) - float(tall.peak)) / BH, String(rt.cause), " on building %d" % int(rt.on) if int(rt.on) >= 0 else ", on no building", (float(tall.roof) - float(rt.y)) / BH])


## The site made around building bi, the fighters fly above the ground: {} when there is none (the ground wet or uneven, a fighter inside a
## footprint, nothing between them). Else {bi, x, w, xa, ya, xb, yb (the fighters' feet), between (indices), n, roof (bi's), h (the tallest
## roof between, above the higher foot), clear (the least of the lob's lowest point over a footprint, less its touch, above that roof), peak,
## low (it clears every one by half a body height, and one of them stands across a bolt's line chest to chest), tall (bi's roof half a body
## height above the peak, and the arc clears the rest by half a body height)}. The arc is the lob's own solve, stepped as the shots step it
## (its gravity, then the move), in this scene; the shot is then taken back out.
func _lobSite(S: SimState, ins: Array, bi: int, fly: float) -> Dictionary:
	var b = S.buildings[bi]
	var hw: float = float(b.w) * 0.5
	var xa: float = SimWrap.wrap(float(b.x) - hw - LOB_GAP)
	var xb: float = SimWrap.wrap(float(b.x) + hw + LOB_GAP)
	var span: float = 2.0 * (hw + LOB_GAP)
	if _dryX(S, span, xa) != xa:
		return {}
	var ga: float = WorldTerrain.groundY(S, xa)
	var gb: float = WorldTerrain.groundY(S, xb)
	if _top(S, xa, span) > minf(ga, gb) + 10.0:   # a field level with their feet: the bolt's line and the lob's ends are clear of the ground
		return {}
	var tr: float = float(SimShots.bal.lob.touch)
	var between: Array = []
	for oi in ins:
		var o = S.buildings[oi]
		var da: float = SimWrap.sdx(xa, float(o.x))
		var ow: float = float(o.w) * 0.5
		if absf(da) < ow + SimShots.bodyR + 10.0 or absf(SimWrap.sdx(xb, float(o.x))) < ow + SimShots.bodyR + 10.0:
			return {}   # a fighter inside (or against) a footprint
		if da > -ow - tr and da < span + ow + tr:
			between.append(oi)
	if between.is_empty():
		return {}
	var ya: float = ga + fly
	var yb: float = gb + fly
	_hold(S.fighters[0], xa, ya)
	_hold(S.fighters[1], xb, yb)
	var sh = SimShots.fire(S, 0, "lob", {"lobAt": 1})
	var g: float = SimFighter.DROP_GRAV * float(SimShots.bal.lob.gravity)
	var x: float = float(sh.x)
	var y: float = float(sh.y)
	var vx: float = float(sh.vx)
	var vy: float = float(sh.vy)
	var top0: float = y + vy * vy / (2.0 * g)   # the solved top
	var peak: float = y
	var over: Dictionary = {}
	for t in range(int(sh.left) + 2):
		vy -= g * DT
		x = SimWrap.wrap(x + vx * DT)
		y += vy * DT
		peak = maxf(peak, y)
		for oi in between:
			var o = S.buildings[oi]
			if absf(SimWrap.sdx(float(o.x), x)) <= float(o.w) * 0.5 + tr:
				over[oi] = minf(float(over.get(oi, INF)), y)
	var ticks: int = int(sh.total)
	S.shots.erase(sh)
	S.out.fx.clear()
	S.out.feed.clear()
	var foot: float = maxf(ya, yb)
	var line: float = foot + SimShots.chest + float(SimShots.bal.bolt.touch)   # the top of a bolt flying chest to chest
	var clear: float = INF          # the least clearance over the buildings between
	var clearRest: float = INF      # ... over all but bi
	var across: bool = false        # one of them stands across the bolt's line
	var hTop: float = -INF
	for oi in between:
		var o = S.buildings[oi]
		var roof: float = WorldStructures.baseY(S, o) + WorldStructures.curH(o)
		var c: float = float(over.get(oi, INF)) - tr - roof
		clear = minf(clear, c)
		if oi != bi:
			clearRest = minf(clearRest, c)
		across = across or (roof >= line + 10.0 and WorldStructures.baseY(S, o) <= minf(ya, yb) + SimShots.chest - float(SimShots.bal.bolt.touch) - 10.0)
		hTop = maxf(hTop, roof - foot)
	var roofB: float = WorldStructures.baseY(S, b) + WorldStructures.curH(b)
	return {"bi": bi, "x": float(b.x), "w": float(b.w), "xa": xa, "ya": ya, "xb": xb, "yb": yb, "between": between, "n": between.size(), "roof": roofB, "h": hTop, "clear": clear, "peak": peak, "ticks": ticks, "top": top0,
		"low": clear >= 0.5 * BH and across, "tall": roofB >= peak + 0.5 * BH and clearRest >= 0.5 * BH}


func _siteText(site: Dictionary) -> String:
	if site.is_empty():
		return "none"
	return "around building %d at %.0f (%.0f wide), %d between them, the highest roof %.1f bh above the feet; the arc %.1f bh above the closest roof, its peak %.1f bh above the higher foot" % [int(site.bi), float(site.x), float(site.w), int(site.n), float(site.h) / BH, float(site.clear) / BH, (float(site.peak) - maxf(float(site.ya), float(site.yb))) / BH]


## A shot of this kind from the near fighter at the far one across the site, in a fresh scene: _run's result, with on (the building between
## them it ended on, within its half width and the touch of its centre; -1 for none).
func _lobAt(site: Dictionary, kind: String, o: Dictionary) -> Dictionary:
	var S := _sim()
	var xa: float = float(site.xa)
	var ya: float = float(site.ya)
	var xb: float = float(site.xb)
	var yb: float = float(site.yb)
	_hold(S.fighters[0], xa, ya)
	_hold(S.fighters[1], xb, yb)
	var sh = SimShots.fire(S, 0, kind, o)
	var r: Dictionary = _run(S, sh, func(_t): return [xa, ya, xb, yb], 1200)
	r.on = -1
	for oi in site.between:
		var b = S.buildings[oi]
		if r.on < 0 and absf(SimWrap.sdx(float(b.x), float(r.x))) <= float(b.w) * 0.5 + float(SimShots.bal[kind].touch) + 1.0:
			r.on = oi
	SimCore.dispose(S)
	return r


# ================================================================ 6, the lob over the roofs (lob.overRoofBh and towerLineBh)

## The lob over the roofs (Game Design, docs/design/ballistic-shots.md, "The lob and a tower"; as built, C): it passes lob.overRoofBh over every
## roof edge between its ends whose building is no taller than lob.towerLineBh (b.h, with SimShots.LOB_LINE_TOL), and rises at most to the tower
## line plus overRoofBh over those buildings' ground. On the arena's sites as _lobSite makes them, structures on:
##   - from the ground, at every site with no building over the tower line between them where the arc fits under the cap (its solved top below
##     it), a lob fired at him lands on him, and its arc passes half a body height or more over every roof between (its touch allowed for);
##   - at every site with a building over the line between them (on the ground, and LOB_FLY up), no lob passes it: none hits him, and none
##     ends beyond the tallest one's far side;
##   - reported: the share of all the ground sites where it lands, the capped ones, and its flight against the same lob without the rise
##     (lob.apexBh above the higher end only): the median and the longest where it rises, and the sum for a roof on the tower line over level
##     ground with both on the ground.
func _row6Peak() -> void:
	if SimShots.balOverRoof < 0.0:
		_ok(false, "6: the lob's rise over the roofs is in the data (ballistic.lob.overRoofBh and towerLineBh)")
		return
	var st0: bool = SimShots.structures
	SimShots.structures = true
	var line: float = SimShots.balTowerLine + SimShots.LOB_LINE_TOL
	var S := _sim()
	var ins: Array = []
	for bi in range(S.buildings.size()):
		var b = S.buildings[bi]
		if b.alive and WorldStructures.dz(b) <= WorldStructures.Z_REACH:
			ins.append(bi)
	var houseSites: Array = []   # [site, the old flight's ticks, the cap]
	var towerSites: Array = []   # [site, the tallest building between, fly, the buildings over the line between]
	var ground: int = 0          # all the ground sites
	for fly in [0.0, LOB_FLY]:
		for bi in ins:
			var site: Dictionary = _lobSite(S, ins, bi, fly)
			if site.is_empty():
				continue
			if fly == 0.0:
				ground += 1
			var tallest: int = -1
			var cap: float = -INF
			var towers: Array = []
			for oi in site.between:
				var o = S.buildings[oi]
				if float(o.h) > line:
					towers.append(oi)
					if tallest < 0 or float(o.h) > float(S.buildings[tallest].h):
						tallest = oi
				else:
					cap = maxf(cap, WorldStructures.baseY(S, o) + line + SimShots.balOverRoof)
			if tallest >= 0:
				towerSites.append([site, tallest, fly, towers])
			elif fly == 0.0:
				var keep: float = SimShots.balOverRoof
				SimShots.balOverRoof = -1.0
				var old: Dictionary = _lobSite(S, ins, bi, fly)
				SimShots.balOverRoof = keep
				houseSites.append([site, int(old.ticks), cap])
	var towerX: Array = []
	for t in towerSites:
		var o = S.buildings[int(t[1])]
		towerX.append([float(o.x), float(o.w)])
	SimCore.dispose(S)
	var fits: int = 0
	var lands: int = 0
	var landsAll: int = 0
	var miss: Array = []
	var capped: Array = []
	var ratios: Array = []
	var highest: Array = [0.0, 0, 0]   # the highest roof between above the higher foot, its ticks, the old ticks (sites that fit)
	for c in houseSites:
		var site: Dictionary = c[0]
		var r: Dictionary = _lobAt(site, "lob", {"lobAt": 1})
		var fit: bool = float(site.top) < float(c[2]) - 0.01
		if String(r.cause) == "hit":
			landsAll += 1
		if fit:
			fits += 1
			if String(r.cause) == "hit" and float(site.clear) >= 0.5 * BH:
				lands += 1
			else:
				miss.append("site %d ended '%s'%s, the arc %.2f bh over the closest roof" % [int(site.bi), String(r.cause), (" on building %d" % int(r.on)) if int(r.on) >= 0 else "", float(site.clear) / BH])
			if int(site.ticks) > int(c[1]):
				ratios.append(float(site.ticks) / float(c[1]))
			if float(site.h) > float(highest[0]):
				highest = [float(site.h), int(site.ticks), int(c[1])]
		else:
			capped.append("%d '%s'" % [int(site.bi), String(r.cause)])
	var passed: Array = []
	var onTower: int = 0
	var ends: Dictionary = {}   # where the lobs at the tower sites ended
	for i in range(towerSites.size()):
		var site: Dictionary = towerSites[i][0]
		var r: Dictionary = _lobAt(site, "lob", {"lobAt": 1})
		var dir: float = 1.0 if SimWrap.sdx(float(site.xa), float(site.xb)) > 0.0 else -1.0
		var far: float = SimWrap.sdx(float(site.xa), float(towerX[i][0])) * dir + float(towerX[i][1]) * 0.5
		var at: float = SimWrap.sdx(float(site.xa), float(r.x)) * dir
		if String(r.cause) == "hit" or at > far + 1.0:
			passed.append("site %d (%.1f bh up) ended '%s' %.0f past the tower's far side" % [int(site.bi), float(towerSites[i][2]) / BH, String(r.cause), at - far])
		elif int(r.on) >= 0 and (towerSites[i][3] as Array).has(int(r.on)):
			onTower += 1
		var e: String = "a tower" if int(r.on) >= 0 and (towerSites[i][3] as Array).has(int(r.on)) else ("a house" if int(r.on) >= 0 else String(r.cause))
		ends[e] = int(ends.get(e, 0)) + 1
	ratios.sort()
	var med: float = float(ratios[ratios.size() / 2]) if not ratios.is_empty() else 0.0
	var most: float = float(ratios[ratios.size() - 1]) if not ratios.is_empty() else 0.0
	var atLine: float = sqrt((SimShots.balTowerLine + SimShots.balOverRoof - SimShots.chest) / SimShots.balApex)   # both on level ground: both legs scale alike
	SimShots.structures = st0
	print("ballistic: lob over the roofs: tower line %.1f bh (b.h), %.1f bh over the roofs; the ground sites: %d, of them %d with nothing over the line between (%d fit under the cap, %d capped), %d with a building over it; %d tower sites %.1f bh up" % [SimShots.balTowerLine / BH, SimShots.balOverRoof / BH, ground, houseSites.size(), fits, capped.size(), ground - houseSites.size(), towerSites.size() - (ground - houseSites.size()), LOB_FLY / BH])
	print("ballistic: lob over the roofs (reported): from the ground it lands at %d of all %d ground sites (%.0f%%); the capped ones end: %s" % [landsAll, ground, 100.0 * float(landsAll) / float(maxi(1, ground)), ", ".join(capped) if not capped.is_empty() else "none"])
	print("ballistic: lob over the roofs, the flight (reported): it rises at %d of the %d sites that fit; against the old peak the median %.2f times, the longest %.2f; the highest roof between, %.1f bh above the feet, %d ticks against %d; a roof on the tower line, both on level ground, %.2f times" % [ratios.size(), fits, med, most, float(highest[0]) / BH, int(highest[1]), int(highest[2]), atLine])
	_ok(fits > 0 and lands == fits, "6: from the ground, a lob lands on him at every site where an arc 1 bh over every roof fits under the cap, passing half a body height or more over each: %d of %d%s" % [lands, fits, "" if miss.is_empty() else " (" + "; ".join(miss) + ")"])
	_ok(not towerSites.is_empty() and passed.is_empty(), "6: no lob passes a building over the tower line: %d of %d sites (%d ended on a tower; all ended: %s)%s" % [passed.size(), towerSites.size(), onTower, str(ends), "" if passed.is_empty() else " (" + "; ".join(passed) + ")"])


# ================================================================ 7: the crater

func _crater(kind: String, dmgShare: float) -> Dictionary:
	var S := _sim()
	var x0: float = _flatX(S, 800.0, 20.0)
	var g0: float = WorldTerrain.groundY(S, x0)
	_hold(S.fighters[0], x0, g0 + 300.0 - SimShots.chest)
	_hold(S.fighters[1], x0 - 4000.0, g0 + 3000.0)
	var o: Dictionary = {"ux": 1.0, "uy": -1.0}
	if dmgShare > 0.0:
		o["dmg"] = float(SimShots.kinds[kind].dmg) * SimDir.shotScale() * dmgShare
	var sh = SimShots.fire(S, 0, kind, o)
	var r: Dictionary = _run(S, sh, func(_t): return [x0, g0 + 300.0 - SimShots.chest, x0 - 4000.0, g0 + 3000.0], 300)
	SimCore.dispose(S)
	return r


func _row7() -> void:
	var full: Dictionary = _crater("charged", 1.0)
	var tap: Dictionary = _crater("charged", 0.4)
	var fr: float = float(full.craters[0].r) if not full.craters.is_empty() else -1.0
	var tr: float = float(tap.craters[0].r) if not tap.craters.is_empty() else -1.0
	_ok(String(full.cause) == "ground" and absf(fr - 2.0 * BH) <= 0.5, "7: a full heavy blast that meets the ground digs a crater 2 bh across in radius (%.2f; it ended '%s')" % [fr, String(full.cause)])
	_ok(tr > 0.0 and tr < fr and absf(tr - 2.0 * BH * sqrt(0.4)) <= 0.5, "7: a tapped one (0.4 of the damage) digs a smaller one, by World's law (%.2f, the law %.2f)" % [tr, 2.0 * BH * sqrt(0.4)])
	for kind in ["bolt", "arc", "lob"]:
		var r: Dictionary = _crater(kind, 0.0)
		_ok(String(r.cause) == "ground" and r.craters.is_empty(), "7: a %s that meets the ground digs no crater (ended '%s', %d craters)" % [kind, String(r.cause), r.craters.size()])
	# a hit at his feet (standing on the ground) digs one there; a hit in the air digs none
	for air in [false, true]:
		var S := _sim()
		var x0: float = _flatX(S, 1400.0, 20.0)
		var g0: float = WorldTerrain.groundY(S, x0)
		var x1: float = x0 + 1200.0
		var y1: float = WorldTerrain.groundY(S, x1) + (4.0 * BH if air else 0.0)
		_hold(S.fighters[0], x0, g0 + (4.0 * BH if air else 0.0))
		_hold(S.fighters[1], x1, y1)
		var sh = SimShots.fire(S, 0, "charged", {"target": 1})
		var r2: Dictionary = _run(S, sh, func(_t): return [x0, g0 + (4.0 * BH if air else 0.0), x1, y1], 300)
		SimCore.dispose(S)
		if air:
			_ok(String(r2.cause) == "hit" and r2.craters.is_empty(), "7: a charged shot that hits a fighter 4 bh up digs no crater (ended '%s', %d craters)" % [String(r2.cause), r2.craters.size()])
		else:
			var at: bool = not r2.craters.is_empty() and absf(SimWrap.sdx(x1, float(r2.craters[0].x))) <= BH
			_ok(String(r2.cause) == "hit" and at, "7: a charged shot that hits a fighter on the ground digs a crater at his feet (ended '%s', %d craters)" % [String(r2.cause), r2.craters.size()])


# ================================================================ 8: determinism

func _row8() -> void:
	var R := SimCore.createSim()
	var rec := SimReplay.recorder(R, 61, {"p1": true, "p2": true}, {"world": "arena", "horde": false})
	var ended: int = 0
	for t in range(3000):
		rec.step([null, null])
		for e in R.out.fx:
			if e.type == "shot_end":
				ended += 1
		R.out.fx.clear()
		R.out.feed.clear()
	var rp: Dictionary = rec.finish()
	SimCore.dispose(R)
	var res: Dictionary = SimReplay.play(JSON.parse_string(JSON.stringify(rp)))
	_ok(ended > 0 and res.ok, "8: a computer match with the model on replays bit for bit through text (%d shots ended in it%s)" % [ended, "" if res.ok else "; " + String(res.reason) + " at tick " + str(res.firstBadTick)])
	# a dodged shot that flies on draws nothing from S.rng: the scene with it and the same scene with no shot end on the same draw; and twice is the same
	var draws: Array = []
	var finals: Array = []
	var dodgedIt: bool = true
	for k in range(3):
		var S := _sim()
		var x0: float = _dryX(S, 3200.0, 0.0)
		var y: float = _top(S, x0, 3000.0) + 900.0
		_hold(S.fighters[0], x0, y - SimShots.chest)
		_hold(S.fighters[1], x0 + 2400.0, y - SimShots.chest)
		var probe = SimShots.fire(S, 0, "bolt", {"target": 1})
		var s0: int = maxi(0, int(probe.left) - 11)   # the dash begins about 10 ticks before it arrives: inside the window
		if k == 2:
			SimShots.end(S, probe, "life")   # the scene with no shot
		var scene := func(t): return [x0, y - SimShots.chest, x0 + 2400.0, y - SimShots.chest + _dashAt(t, s0, 15, false), 0.0, _dashV(t, s0, 15, false)]
		var r: Dictionary = _run(S, probe, scene, 300)
		for t2 in range(int(r.t), 300):
			var w: Array = scene.call(t2)
			_hold(S.fighters[0], float(w[0]), float(w[1]))
			_place(S.fighters[1], float(w[2]), float(w[3]), float(w[4]), float(w[5]))
			SimCore.step(S, [null, null])
			S.out.fx.clear()
			S.out.feed.clear()
		if k < 2 and String(r.cause) == "hit":
			dodgedIt = false
		draws.append(int(S.rng.a))
		finals.append(SimHash.stateHash(S).gameplay)
		SimCore.dispose(S)
	_ok(dodgedIt and draws[0] == draws[2], "8: a dodged bolt that flies on draws nothing from S.rng (the same draw as the scene with no shot)")
	_ok(finals[0] == finals[1], "8: the same scene twice ends in the same state")


func _initialize() -> void:
	_run_all.call_deferred()


func _run_all() -> void:
	var was: int = SimShots.ballisticOverride
	SimShots.ballisticOverride = 1
	if not SimShots.ballistic() or SimShots.bal.is_empty() or not SimShots.errors().is_empty():   # (loads the data)
		print("FAIL  the ballistic rows did not load: %s" % "; ".join(SimShots.errors()))
		print("BALLISTIC: 1 check(s) failed")
		quit(1)
		return
	var st0: bool = SimShots.structures
	SimShots.structures = false   # the rows' scenes are about the ground, the water and the fighters; the batch turns buildings back on
	print("ballistic model forced on; turn rates: bolt %.0f, arc %.0f, charged %.0f degrees a tick; leadShare %.2f; lob apex %.0f; crater full energy %.4f" % [
		float(SimShots.bal.bolt.turn), float(SimShots.bal.arc.turn), float(SimShots.bal.charged.turn), float(SimShots.balLead), float(SimShots.balApex), float(SimShots.balCrater.fullE)])
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--lead="):
			SimShots.balLead = float(String(a).substr(7))   # a sweep's leadShare (the data's otherwise)
			print("leadShare set to %.2f for this run" % SimShots.balLead)
		elif String(a).begins_with("--turn="):   # a sweep's turn rate: --turn=kind:degrees
			var kv: PackedStringArray = String(a).substr(7).split(":")
			var deg: float = float(kv[1])
			var rad: float = deg * SimMathx.PI / 180.0
			SimShots.bal[kv[0]].turn = deg
			SimShots.bal[kv[0]].tc = SimDetMath.cos(rad)
			SimShots.bal[kv[0]].ts = SimDetMath.sin(rad)
			print("%s turn set to %.1f degrees a tick for this run" % [kv[0], deg])
	var P := _sim()
	print("the power model is %s on the arena; flight growth %.3f; overFlat bolt %.2f, arc %.2f, charged %.2f (the bolt %.1f units a tick at level 0); seekLife %s" % ["on" if P.powerOn else "OFF", SimPower.flatGrowth, float(SimShots.bal.bolt.overFlat), float(SimShots.bal.arc.overFlat), float(SimShots.bal.charged.overFlat), SimShots.balSpeed(P, "bolt", P.fighters[0]), "arrival plus life" if SimShots.balArrivalLife else "life"])
	SimCore.dispose(P)
	_measureK()
	_row2()
	_calibrate()
	_rowRealSidestep()
	_rowOnePass()
	_rowRealRunner()
	_rowDodgeWindow()
	_rowOverFlat()
	_rowLongRange()
	_row5()
	_row6()
	_row6Buildings()
	_row6Peak()
	_row7()
	_batchScripted()
	SimShots.structures = st0
	_batch()
	_row8()
	SimShots.ballisticOverride = was
	print("\nballistic_check: %s (%d checks)" % ["passed" if fails == 0 else "%d failed" % fails, checks])
	print("BALLISTIC: %d check(s) failed" % fails)
	quit(0 if fails == 0 else 1)
