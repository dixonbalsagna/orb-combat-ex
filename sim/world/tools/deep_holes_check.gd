extends "res://sim/world/tools/check_base.gd"
## Holes stop at a limit and grow wider (craters.json globe.deep; Game Design, docs/design/ground-that-breaks.md 3.4; sim/world/crater.gd). On a new planet, full blows dug into one spot, the rule on and off:
## on, the hole is never deeper than the limit under the ground that was there; each blow at the limit leaves it wider with a rim no lower; and it stays a bowl (halfway to the lip the ground stands at least
## half a body above the deepest point). Off, the same blows never widen one hole (the control).
## And an ordinary blow widens no further than ordinaryBh, where a special one still does.
##   godot --headless --path . --script res://sim/world/tools/deep_holes_check.gd
## With -- --time=1 it times one widening blow at a radius of about 1,100 and at 1,500 beside today's crater from the same blow (the EP's bar: at 1,500 no more than 2 ms dearer):
##   godot --headless --path . --script res://sim/world/tools/deep_holes_check.gd -- --time=1

const BH: float = 75.0
const BLOWS: int = 4
const ENERGY: float = 2.2      # a special blow: E x 9, a bowl of about 9.5 bh
const ORDINARY: float = 16.0   # an ordinary blow at its widest, 8 bh
const SPOTS: int = 7
const APART: float = 6000.0
const BAR_MS: float = 2.0
var _bad: int = 0


func _ok(good: bool, what: String) -> void:
	print("  %s %s" % ["ok  " if good else "FAIL", what])
	if not good:
		_bad += 1


## How far the crater marks take the ground down at q (units; the grooves left out, and the level floor's lift).
func _down(S: SimState, q: Array) -> float:
	return maxf(0.0, -WorldStore.heightDeltaX(S, q[0], q[1], q[2], -1, false, true))


## BLOWS blows at one spot with the rule forced on or off: per blow, the hole's radius (the newest widest record there), its rim, the depth at its middle, and the lowest rise halfway out.
func _run(over: int) -> Array:
	WorldCraters.deepOverride = over
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 7, {"p1": false, "p2": false}, {"planet": 7, "touch": 1, "planetGen": 3, "intro": false, "horde": false})
	SimCore.step(S)
	var out: Array = []
	var x: float = S.fighters[0].x
	SimField.pointAt(S, x)
	var q: Array = [SimField.ox, SimField.oy, SimField.oz]
	for i in range(BLOWS):
		WorldCrater.dig(S, x, ENERGY, S.fighters[1], "impact", 0.0, 1.0, true)
		var k: int = WorldStore.bowlToWiden(S, q[0], q[1], q[2], 0.0)
		if k < 0:
			break
		var c: Array = WorldStore.centreOf(S, k)
		var r: float = WorldStore.radiusOf(S, k)
		var deepest: float = _down(S, c)
		var rise: float = INF
		var b: Array = WorldGlobe.basis(c)
		for bi in range(WorldGlobe.bearings().size()):
			rise = minf(rise, deepest - _down(S, WorldGlobe.pointAt(c, b, bi, 0.5 * r)))
		out.append({"r": r, "rim": WorldStore.rimOf(S, k), "deep": maxf(deepest, _down(S, q)), "rise": rise, "n": WorldStore.repeatsOf(S, k)})
		print("  PROBE %s, blow %d: radius %.1f bh, rim %.2f bh, deepest %.2f bh, halfway out %.2f bh above it" % ["on " if over == 1 else "off", i + 1, r / BH, WorldStore.rimOf(S, k) / BH, deepest / BH, rise / BH])
	SimCore.dispose(S)
	WorldCraters.deepOverride = -1
	return out


func _match() -> SimState:
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 7, {"p1": false, "p2": false}, {"planet": 7, "touch": 1, "planetGen": 3, "intro": false, "horde": false})
	SimCore.step(S)
	return S


func _radiusAt(S: SimState, x: float) -> float:
	SimField.pointAt(S, x)
	var k: int = WorldStore.bowlToWiden(S, SimField.ox, SimField.oy, SimField.oz, 0.0)
	return WorldStore.radiusOf(S, k) if k >= 0 else 0.0


func _blow(S: SimState, x: float, energy: float, special: bool):
	return WorldCrater.dig(S, x, energy, S.fighters[1], "impact", 0.0, 1.0, special)


## Ordinary blows into one spot until the hole stops growing, then one more and then a special one. An ordinary blow stops widening at ordinaryBh, or short of it once the walls are past reachRadii of its own radius
## (the EP: stopping short is within the ruling; the row holds the reason).
func _widths() -> void:
	WorldCraters.deepOverride = 1
	var deep: Dictionary = WorldCraters.data().globe.deep
	var lim: float = float(deep.ordinaryBh) * BH
	var S: SimState = _match()
	var x: float = S.fighters[0].x
	var blowR: float = 0.0   # the radius of an ordinary blow into a hole (no settling there)
	for i in range(30):
		var rec = _blow(S, x, ORDINARY, false)
		if rec != null and i > 0:
			blowR = rec.r
	var at30: float = _radiusAt(S, x)
	_blow(S, x, ORDINARY, false)
	var at31: float = _radiusAt(S, x)
	_blow(S, x, ENERGY, true)
	var after: float = _radiusAt(S, x)
	print("  PROBE widths: ordinary 30 blows %.1f bh, one more %.1f, then a special %.1f" % [at30 / BH, at31 / BH, after / BH])
	_ok(at30 > blowR and blowR > 0.0 and at30 <= lim + 1.0 and absf(at31 - at30) <= 1.0, "on: ordinary blows widen to at most %.0f bh, and one more leaves it as it is (%.1f, %.1f)" % [lim / BH, at30 / BH, at31 / BH])
	_ok(at30 >= lim - 1.0 or at30 > float(deep.reachRadii) * blowR, "on: short of that only because the walls are past %.0f radii of the blow (the hole %.1f bh, the blow %.1f)" % [float(deep.reachRadii), at30 / BH, blowR / BH])
	_ok(after > at31 + 1.0, "on: a special blow still widens it (%.1f bh)" % (after / BH))
	SimCore.dispose(S)
	WorldCraters.deepOverride = -1


func _median(a: Array) -> float:
	a.sort()
	return a[a.size() / 2]


## One blow into a hole built to about `target` under the rule, beside the same blow's crater in today's game on the same ground untouched: milliseconds each, the middle of SPOTS. special: past the ordinary limit only
## a special blow widens, so the hole is built with them too and the timed blow is one, aimed half way out (at the middle its own radius would not reach the walls).
func _time(target: float, special: bool) -> Array:
	var energy: float = ENERGY if special else ORDINARY
	var A: SimState = _match()   # holes, the rule on
	var B: SimState = _match()   # untouched, the rule off
	var x0: float = A.fighters[0].x
	WorldCraters.deepOverride = 1
	var built: Array = []
	for i in range(SPOTS + 1):   # (the first is a warm-up and isn't counted)
		var x: float = SimWrap.wrap(x0 + APART * float(i))
		var n: int = 0
		var last: float = -1.0
		while _radiusAt(A, x) < target - 100.0 and n < 40:
			var r: float = _radiusAt(A, x)
			if special and n > 0 and r <= last + 1.0:   # ordinary blows have stopped growing it
				_blow(A, SimWrap.wrap(x + 0.5 * r), ENERGY, true)
			else:
				_blow(A, x, ORDINARY, false)
			last = r
			n += 1
		built.append(x)
	var wide: Array = []
	var today: Array = []
	var radius: Array = []
	var grew: int = 0
	var dug: int = 0
	for i in range(SPOTS + 1):
		var x: float = built[i]
		var at: float = SimWrap.wrap(x + 0.5 * _radiusAt(A, x)) if special else x
		for turn in range(2):
			if (turn + i) % 2 == 0:
				WorldCraters.deepOverride = 1
				var was: float = _radiusAt(A, x)
				var t0: int = Time.get_ticks_usec()
				_blow(A, at, energy, special)
				var ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
				if i > 0:
					wide.append(ms)
					radius.append(_radiusAt(A, x))
					grew += 1 if float(radius[-1]) > was + 1.0 else 0
			else:
				WorldCraters.deepOverride = 0
				var t1: int = Time.get_ticks_usec()
				var rec = _blow(B, at, energy, special)
				var ms2: float = float(Time.get_ticks_usec() - t1) / 1000.0
				if i > 0:
					today.append(ms2)
					dug += 1 if rec != null else 0
	WorldCraters.deepOverride = -1
	SimCore.dispose(A)
	SimCore.dispose(B)
	return [_median(today), _median(wide), _median(radius), grew, dug]


func _timing() -> void:
	for target in [1100.0, 1500.0]:
		var r: Array = _time(target, target >= 1500.0)
		print("RESULT time at a radius of %d units: today's crater %.2f ms, the wider hole %.2f ms, %.2f ms dearer (middle of %d blows; %d widened, %d of today's dug)" % [int(r[2]), r[0], r[1], r[1] - r[0], SPOTS, r[3], r[4]])
		_ok(r[4] == SPOTS and r[3] >= SPOTS - 1, "time %d: both sides dug what they claim (%d widened, %d today's)" % [int(target), r[3], r[4]])
		if target >= 1500.0:
			_ok(r[1] - r[0] <= BAR_MS, "at 1,500 no more than %.0f ms dearer than today's (%.2f ms)" % [BAR_MS, r[1] - r[0]])


func _init() -> void:
	if "--time=1" in OS.get_cmdline_user_args():
		_timing()
		print("DEEP HOLES CHECK: %d check(s) failed" % _bad)
		end_check(1 if _bad > 0 else 0)
		return
	var cap: float = float(WorldCraters.data().globe.deep.floorBh) * BH
	var on: Array = _run(1)
	var off: Array = _run(0)
	_ok(on.size() == BLOWS and off.size() == BLOWS, "every blow leaves a hole (%d on, %d off)" % [on.size(), off.size()])
	if on.size() == BLOWS and off.size() == BLOWS:
		var deepest: float = 0.0
		var widen: int = 0
		var rims: bool = true
		var highest: float = 0.0
		var lip: float = float(WorldCraters.data().globe.deep.rimMax) * cap   # the rim keeps its share of the depth (the EP, 28 December): 1.2 bh at a limit of 3
		var atLimit: int = 0
		var bowl: bool = true
		for i in range(BLOWS):
			deepest = maxf(deepest, on[i].deep)
			highest = maxf(highest, on[i].rim)
			if i > 0 and float(on[i - 1].deep) >= cap - 1.0:
				atLimit += 1
				widen += 1 if float(on[i].r) > float(on[i - 1].r) + 1.0 else 0
				rims = rims and float(on[i].rim) >= float(on[i - 1].rim) - 0.01
			bowl = bowl and float(on[i].rise) >= 0.5 * BH
		_ok(deepest <= cap + 1.0, "on: never deeper than the limit (%.2f bh of %.0f)" % [deepest / BH, cap / BH])
		_ok(atLimit >= 2 and widen == atLimit, "on: every blow into a hole at the limit leaves it wider (%d of %d)" % [widen, atLimit])
		_ok(rims, "on: and its rim no lower")
		_ok(highest <= lip + 1.0, "on: and never higher than its share of the limit (%.2f bh of %.2f)" % [highest / BH, lip / BH])
		_ok(bowl, "on: the hole stays a bowl (halfway out at least half a body above the deepest)")
		_ok(int(on[BLOWS - 1].n) >= 1 and float(on[BLOWS - 1].r) > float(off[BLOWS - 1].r) + BH, "control: off, the same blows leave no wider hole (%.1f bh against %.1f)" % [off[BLOWS - 1].r / BH, on[BLOWS - 1].r / BH])
	_widths()
	print("DEEP HOLES CHECK: %d check(s) failed" % _bad)
	end_check(1 if _bad > 0 else 0)
