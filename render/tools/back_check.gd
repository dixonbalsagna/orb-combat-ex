extends SceneTree
## The walls set back (PlanetView.back_of, the draw rule that keeps two buildings' shared front wall from strobing) against the old
## sweep it replaced, on real matches: the same value for every building, both ways a building's place is read (the tile ground's
## generation place, and the sim's x). The new search reads bands of front depth instead of every building within the widest one's
## width (docs/rendering/big-planet-load-stall-2026-12-21.md), and must give the old result. The old sweep is kept here, as it was.
##   godot --headless --script res://render/tools/back_check.gd [--big] [--negative-control]
## --big: the Big planet too (about 30 s more: its 6,954 buildings, the case the change was made for).
## --negative-control: each case that has a pair has one of the old sweep's set-backs zeroed; the check must fail once for each.
## Today's worlds lay no two walls on one line, so seeded rows of made-up buildings read the pairs: shared fronts, overlaps, chains of
## three, one building a fifth of the line wide, rows across the line's seam; and the two ways the bands step aside (a building off
## the wrapped line, and one wider than half the line), where the old sweep runs.

const COPLANAR_NEAR: float = 4.0
const COPLANAR_BACK: float = 8.0

var fails: int = 0
var neg: bool = false
var paired: int = 0


func _initialize() -> void:
	var big: bool = false
	for a in OS.get_cmdline_user_args():
		if a == "--big":
			big = true
		elif a == "--negative-control":
			neg = true
	FighterData.quiet = true
	var cases: Array = [
		["the hand-made arena (its city)", 1, {"world": "arena", "horde": false}],
		["the default world, seed 1", 1, {"horde": false}],
		["the default world, seed 5", 5, {"horde": false}],
		["a gen 2 planet's ring (planet 7, touch 3)", 1, {"planet": 7, "touch": 3, "arena": {"cols": 2400}, "planetGen": 2, "horde": false}],
		["the small planet", 1, {"planetSize": "small", "horde": false}],
	]
	if big:
		cases.append(["the Big planet", 1, {"planetSize": "big", "horde": false}])
	for sd in [1, 2, 3]:
		for mode in ["rows", "off the line", "wider than half"]:
			var T: SimState = _made(sd, mode)
			for tiles in [true, false]:
				_case("made-up rows %d, %s, %s" % [sd, mode, "the generation place" if tiles else "the sim's x"], T, tiles)
	for c in cases:
		var S := SimCore.createSim()
		SimCore.newMatch(S, int(c[1]), {}, c[2])
		for tiles in [true, false]:
			_case("%s, %s" % [c[0], "the generation place" if tiles else "the sim's x"], S, tiles)
	_ok(paired > 0, "some case has a pair of walls on one line (else the order of the pairs is never read): %d" % paired)
	if neg:
		print("BACK CHECK (negative control): %d check(s) failed" % fails)
	elif fails == 0:
		print("BACK CHECK: all passed")
	else:
		print("BACK CHECK: %d check(s) failed" % fails)
	quit(0 if fails == 0 else 1)


## Seeded rows of made-up buildings on today's line (SimConst.W): about 30 rows of 4 to 12, each a run of overlapping footprints on
## one front (some 1 to 3 units off it, inside COPLANAR_NEAR), a few rows across the seam, one building a fifth of the line wide.
func _made(sd: int, mode: String) -> SimState:
	var S := SimCore.createSim()
	S.buildings.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var w: float = SimConst.W
	for r in range(30):
		var x0: float = rng.randf_range(0.0, w) if r >= 3 else w - rng.randf_range(0.0, 300.0)
		var fr: float = float(rng.randi_range(-6, 6)) * 40.0
		var x: float = x0
		for k in range(rng.randi_range(4, 12)):
			var b := SimState.Building.new()
			b.w = rng.randf_range(40.0, 260.0)
			b.h = float(rng.randi_range(2, 12)) * 40.0
			b.d = rng.randf_range(20.0, 80.0)
			var f: float = fr + (rng.randf_range(-3.0, 3.0) if rng.randf() < 0.3 else 0.0)
			b.z = f - 0.5 * b.d
			b.x = fposmod(x, w)
			b.kind = "house"
			S.buildings.append(b)
			x += b.w * rng.randf_range(0.2, 0.7)
	var big := SimState.Building.new()
	big.w = w * (0.55 if mode == "wider than half" else 0.2)
	big.h = 80.0
	big.d = 40.0
	big.z = 400.0
	big.x = rng.randf_range(0.0, w)
	big.kind = "house"
	S.buildings.append(big)
	if mode == "off the line":
		S.buildings[5].x = -120.0
	return S


func _case(label: String, S: SimState, tiles: bool) -> void:
	var t0: int = Time.get_ticks_usec()
	var want: PackedFloat32Array = _old(S, tiles)
	var t1: int = Time.get_ticks_usec()
	var got: PackedFloat32Array = PlanetView.back_of(S, tiles)
	var t2: int = Time.get_ticks_usec()
	var set_back: int = 0
	for v in want:
		if v != 0.0:
			set_back += 1
	if set_back > 0:
		paired += 1
		if neg:
			for i in range(want.size()):
				if want[i] != 0.0:
					want[i] = 0.0
					break
	var same: int = 0
	for i in range(mini(want.size(), got.size())):
		if want[i] == got[i]:
			same += 1
	_ok(want.size() == got.size() and same == want.size(), "%s: %d buildings, %d set back, the same %d of %d (old %.1f ms, new %.1f ms)" % [label, S.buildings.size(), set_back, same, want.size(), (t1 - t0) / 1000.0, (t2 - t1) / 1000.0])


func _ok(c: bool, what: String) -> void:
	print(("  ok    " if c else "  FAIL  ") + what)
	if not c:
		fails += 1


## The old sweep (render/core/planet_view.gd's _find_back before 2026-12-21), unchanged but for its inputs.
static func _old(S: SimState, tiles_on: bool) -> PackedFloat32Array:
	var n: int = S.buildings.size()
	var back := PackedFloat32Array()
	back.resize(n)
	var x := PackedFloat64Array()
	var front := PackedFloat64Array()
	x.resize(n)
	front.resize(n)
	var wmax: float = 0.0
	for bi in range(n):
		var b = S.buildings[bi]
		var zd: Vector2 = PlanetView._depth(b)
		x[bi] = float(b.g.x) if tiles_on else b.x
		front[bi] = (float(b.g.z) if tiles_on else zd.x) + 0.5 * zd.y
		wmax = maxf(wmax, b.w)
	var by_x: Array = range(n)
	by_x.sort_custom(func(i, j): return x[i] < x[j] or (x[i] == x[j] and i < j))
	var near: Dictionary = {}
	for ii in range(n):
		var i: int = by_x[ii]
		for k in range(1, n):
			var j: int = by_x[(ii + k) % n]
			var dx: float = absf(SimWrap.sdx(x[i], x[j]))
			if dx > wmax:
				break
			if dx < 0.5 * (S.buildings[i].w + S.buildings[j].w) - 1.0 and absf(front[i] - front[j]) < COPLANAR_BACK * 3.0:
				if not near.has(i):
					near[i] = []
				if not near.has(j):
					near[j] = []
				near[i].append(j)
				near[j].append(i)
	var order: Array = near.keys()
	order.sort_custom(func(i, j):
		var a: float = S.buildings[i].w * S.buildings[i].h
		var c: float = S.buildings[j].w * S.buildings[j].h
		return a > c or (a == c and i < j))
	var placed: Dictionary = {}
	for i in order:
		var f: float = front[i]
		for _try in range(4):
			var moved: bool = false
			for j in near[i]:
				if placed.has(j) and absf(f - float(placed[j])) < COPLANAR_NEAR:
					f = float(placed[j]) - COPLANAR_BACK
					moved = true
			if not moved:
				break
		placed[i] = f
		back[i] = front[i] - f
	return back
