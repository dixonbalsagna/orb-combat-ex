extends SceneTree
## The ballistic shots' acceptance (brief 4 of the combat overhaul directive, steps 1 to 3; Game Design's rows, docs/design/ballistic-shots.md
## section 6), headless, with the model forced on (SimShots.ballisticOverride; main's data has it off). Row 1, the golden with the switch off, is
## parity's golden check. On the arena, the computer off; the fighters are held where each row puts them, tick by tick.
##   0  the scene holds: a target placed with a velocity is where the script puts him, at that velocity, when the shots step (his own step damps
##      and moves him; the placement allows for it)
##   2  seekers hit what doesn't dodge: bolt, arc and charged, still or straight-flying targets, 600 to 6,000 units, 10 of 10 each
##   3  the late change of course (sections 8 and 9), LT's ramp held 15 ticks: from 2,400 the bolt is dodged for a run of 10 or more starts in its last
##      18 ticks, the charged shot 12 in its last 20; from 1,200 and 2,400 a dash begun more than 12 ticks before a bolt arrives and held to arrival
##      is hit; a dash pressed before a charged shot leaves and held is hit; slips and brawl steps: at most 12 of 240 dodge a bolt, all in its last 6
##   runner (section 9), at levels 0, about 0.53 and 1, both fighters at that level: flat out straight away from 900 back is caught by a bolt, and
##      flat out across at 90 degrees from 2,400, held from before the fire, is hit, 10 of 10 each
##   4  one pass: in 200 or more dodged seekers, none hits after its pass (the target flies back into its line)
##   5  cover: no shot through the ground or the water in three computer matches; a target behind a ridge or under the water is not hit
##   6  the lob: lands on still or straight targets 600 to 6,000; peaks lob.apexBh above the higher end; misses one that stops; clears a 2 bh wall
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
	SimCore.newMatch(S, seed, {"p1": false, "p2": false}, {"world": "arena", "intro": false})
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


func _row3and4() -> void:
	var dodged: int = 0
	var after: int = 0
	for spec in [["bolt", 18, 10], ["charged", 20, 12]]:
		var kind: String = spec[0]
		var last: int = int(spec[1])
		var need: int = int(spec[2])
		for dist in ([2400.0, 1200.0] if kind == "bolt" else [2400.0]):
			var base: Dictionary = _sidestep(kind, 0, func(_t): return [0.0, 0.0], dist)
			var T: int = int(base.t) - 1   # A: the tick (counted from its fire's) on which it reaches a still target
			if String(base.cause) != "hit":
				_ok(false, "3: a %s at a still target %d units off did not hit it ('%s')" % [kind, int(dist), String(base.cause)])
				continue
			var full: Array = []
			for N in range(1, 31):
				var s0: int = T - N   # LT pressed on tick s0 = A - N; he moves from the next
				if s0 < 0:
					continue
				var dg: int = 0
				for v in range(10):
					var r: Dictionary = _sidestep(kind, v, func(t): return [_dashAt(t, s0, 15, false), _dashV(t, s0, 15, false)], dist)
					if String(r.cause) != "hit":
						dg += 1
					if dist == 2400.0:
						var r2: Dictionary = _sidestep(kind, v, func(t): return [_dashAt(t, s0, 15, true), _dashV(t, s0, 15, true)], dist)   # 4: he flies back into the line after the pass
						if String(r2.cause) != "hit" or bool(r2.hitAfterPass):
							if int(r2.pass) >= 0:
								dodged += 1
								if bool(r2.hitAfterPass):
									after += 1
				if dg == 10:
					full.append(N)
			var best: int = 0
			var run: int = 0
			for N in range(1, last + 1):
				run = run + 1 if full.has(N) else 0
				best = maxi(best, run)
			print("  %s from %d: reaches a still target on tick %d after its fire; LT held 15 ticks dodges it 10 of 10 when pressed %s ticks before" % [kind, int(dist), T, str(full)])
			if dist == 2400.0:
				_ok(best >= need, "3: a %s is dodged for every start in a run of %d ticks inside its last %d (the longest run: %d)" % [kind, need, last, best])
			if kind == "bolt":
				# section 9: a dash begun more than 12 ticks before arrival and held to arrival is hit; and one let go before the last 18 ticks is hit
				var bad: Array = []
				for N in range(13, 31):
					var s0b: int = T - N
					if s0b < 0:
						continue
					for h in [400, 5, 10]:
						if h < N and N - h <= last:
							continue   # let go inside the last ticks: either way is fair
						for v in range(0, 10, 3):
							var r3: Dictionary = _sidestep(kind, v, func(t): return [_dashAt(t, s0b, h, false), _dashV(t, s0b, h, false)], dist)
							if String(r3.cause) != "hit":
								bad.append("%d/%s" % [N, "held" if h >= N else str(h)])
								break
				_ok(bad.is_empty(), "3: from %d, a dash begun more than 12 ticks before a bolt arrives is hit when held to arrival, or let go before its last 18 ticks%s" % [int(dist), "" if bad.is_empty() else " (dodged, pressed N before/held or let go after h: " + ", ".join(bad) + ")"])
		if kind == "charged":
			# section 9: a dash pressed before it leaves and held is hit (one begun after it leaves may dodge)
			var hit10: int = 0
			for v in range(10):
				var pre: int = 12 + 2 * v
				var r5: Dictionary = _sidestep(kind, v, func(t): return [_dashAt(t, -pre, 400, false), _dashV(t, -pre, 400, false)], 2400.0)
				if String(r5.cause) == "hit":
					hit10 += 1
			_ok(hit10 == 10, "3: a dash pressed 12 to 30 ticks before a charged shot leaves and held is hit: %d of 10" % hit10)
	# slips and brawl steps: at most 12 of 240 dodge a bolt, all in its last 6 ticks
	var base2: Dictionary = _sidestep("bolt", 0, func(_t): return [0.0, 0.0])
	var T2: int = int(base2.t) - 1
	var slipDodged: int = 0
	var lateOnly: bool = true
	var runs: int = 0
	var at: Array = []
	for spec2 in [[1.5 * BH, 1125.0], [0.75 * BH, 1125.0]]:
		for N in range(1, 31):
			if T2 - N < 0:
				continue
			for v in range(0, 10, 3):
				var s1: int = T2 - N
				var r4: Dictionary = _sidestep("bolt", v, func(t): return _stepAt(t, s1, float(spec2[0]), float(spec2[1])))
				runs += 1
				if String(r4.cause) != "hit":
					slipDodged += 1
					at.append(N)
					if N > 6:
						lateOnly = false
	_ok(slipDodged <= 12 and lateOnly, "3: slips (1.5 bh) and brawl steps (0.75 bh): %d of %d dodge a bolt (at most 12, all in its last 6 ticks; dodged when begun %s ticks before)" % [slipDodged, runs, str(at)])
	_ok(dodged >= 200 and after == 0, "4: one pass: %d dodged seekers whose target flew back into the line, %d hit after the pass" % [dodged, after])


## Section 9, the runner, at power levels 0, about 0.53 and 1 (the top: SimPower.level runs 0 to 1), both fighters at that level: a fighter flying
## flat out straight away from 900 units back is caught by a bolt, 10 of 10; crossing at 90 degrees from 2,400, flat out from before the fire, hit,
## 10 of 10. The bolt's speed grows with its shooter's level, the flyer's with his.
func _rowRunner() -> void:
	for k in range(3):
		for spec in [["away", 900.0], ["across", 2400.0]]:
			var hits: int = 0
			var lv: float = 0.0
			var why: String = ""
			for v in range(10):
				var S := _sim()
				lv = _setLevel(S, k)
				var fo: float = _flatOut(lv)
				var x0: float = _dryX(S, 3000.0, 0.0)
				var y: float = _top(S, x0, 6000.0) + 6000.0 + 41.0 * float(v)
				var side: float = 1.0 if v % 2 == 0 else -1.0
				var d: float = float(spec[1])
				var x1: float = x0 + side * d
				var vx1: float = fo * side if spec[0] == "away" else 0.0
				var vy1: float = 0.0 if spec[0] == "away" else fo * (1.0 if (v / 2) % 2 == 0 else -1.0)
				_hold(S.fighters[0], x0, y - SimShots.chest)
				_hold(S.fighters[1], x1, y - SimShots.chest, vx1, vy1)   # already flat out when the bolt leaves
				var sh = SimShots.fire(S, 0, "bolt", {"target": 1})
				var path := func(t): return [x0, y - SimShots.chest, x1 + vx1 * DT * float(t + 1), y - SimShots.chest + vy1 * DT * float(t + 1), vx1, vy1]
				var r: Dictionary = _run(S, sh, path, 800)
				SimCore.dispose(S)
				if String(r.cause) == "hit":
					hits += 1
				elif why == "":
					why = " (ended '%s' after %d ticks)" % [String(r.cause), int(r.t)]
			_ok(hits == 10, "runner, level %.2f (flat out %.0f, bolt %.0f a second): flat out %s from %d units, held from before the fire: hit %d of 10%s" % [lv, _flatOut(lv), 73.0 * 60.0 * SimDetMath.pow(SimPower.flatGrowth, lv), "straight away" if spec[0] == "away" else "across at 90 degrees", int(spec[1]), hits, why])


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
	for seed in [51, 52, 53]:
		var S := SimCore.createSim()
		SimCore.newMatch(S, seed, {"p1": true, "p2": true}, {"world": "arena"})
		var last: Dictionary = {}
		for t in range(2400):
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
	print("  three computer matches: %d shot-ticks flown, %d shots stopped by the ground or the water, %d charged shots met the ground" % [flew, stopped, chargedGround])
	_ok(flew > 0 and through == 0, "5: no shot passes through the ground or the water in three computer matches (%d shot-ticks; %d through)" % [flew, through])
	_ok(chargedGround == chargedDug, "7: every charged shot that met the ground in the matches dug a crater (%d of %d)" % [chargedDug, chargedGround])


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
	var rec := SimReplay.recorder(R, 61, {"p1": true, "p2": true}, {"world": "arena"})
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
	print("the power model is %s on the arena; flight growth %.3f; bolt and arc fly %.0f units a tick at level 0" % ["on" if P.powerOn else "OFF", SimPower.flatGrowth, float(SimShots.bal.bolt.speed)])
	SimCore.dispose(P)
	_measureK()
	_row2()
	_row3and4()
	_rowRunner()
	_row5()
	_row6()
	_row7()
	_batchScripted()
	SimShots.structures = st0
	_batch()
	_row8()
	SimShots.ballisticOverride = was
	print("\nballistic_check: %s (%d checks)" % ["passed" if fails == 0 else "%d failed" % fails, checks])
	print("BALLISTIC: %d check(s) failed" % fails)
	quit(0 if fails == 0 else 1)
