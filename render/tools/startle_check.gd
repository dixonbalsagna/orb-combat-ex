extends SceneTree
## Who a blast startles (PlanetView._startle_once; docs/rendering/beam-frames.md). Headless, in a town, by the pane's own pass. Three rows:
##   1. same: for blasts of one to eighteen blows all round the planet, its seam included, the pass startles exactly the figures that asking each figure at home against each blow gives, all until the same time;
##   2. homes: the list of buildings with figures at home (PlanetView._homes) is as the figures shown say, every half second of a fight with a blast a second among houses with people;
##   3. new: and so it is in the next match.
##   godot --headless --path . --script res://render/tools/startle_check.gd [-- --one-lost] [--planet=7] [--size=medium] [--seed=12345]
## --one-lost: the first building with people at home is taken off the list before rows 1 and 2, so both must fail.

const BLASTS: int = 120

var main: Node
var opt := {"planet": "7", "seed": "12345", "size": "medium"}
var lose: bool = false
var bad: int = 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		if kv.size() > 1:
			opt[kv[0]] = kv[1]
		elif kv[0] == "one-lost":
			lose = true
	var vpn := SubViewport.new()
	vpn.size = Vector2i(1280, 720)
	root.add_child(vpn)
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	vpn.add_child(main)
	_run.call_deferred()


func _row(ok: bool, text: String) -> void:
	print("%s %s" % ["ok  " if ok else "FAIL", text])
	bad += int(not ok)


func _match(planet: int, seed_: int) -> void:
	main.start_match(seed_, {"p1": true, "p2": true}, {"horde": false, "intro": false, "planet": planet, "touch": 3, "planetGen": 3, "planetSize": opt.size})
	while main.host.loading():
		main.frame(1.0 / 60.0)
	for k in range(5):
		main.frame(1.0 / 60.0)
	main.pane.planet.refresh(main.host.S, true)   # every building's people, wherever the camera is


## How many buildings the list has too many or too few of.
func _wrong(S: SimState) -> int:
	var pl: PlanetView = main.pane.planet
	var n: int = 0
	for bi in range(S.buildings.size()):
		n += int((pl._shown[bi] > 0) != pl._homes.has(bi))
	return n


## The figures at home within reach of one of these blows, each asked against each: [figure -> true].
func _asked(S: SimState, xs: Array) -> Dictionary:
	var pl: PlanetView = main.pane.planet
	var R: float = RenderLook.STARTLE_R
	var blows: Array = []      # a run of nearby blows counts once, as in the pass
	var seen: Dictionary = {}
	for bx in xs:
		var key: int = int(floor(SimWrap.wrap(bx) / (R * 0.5)))
		if not seen.has(key):
			seen[key] = true
			blows.append(bx)
	var out: Dictionary = {}
	for bi in range(S.buildings.size()):
		var b = S.buildings[bi]
		for j in range(maxi(pl._shown[bi], 0)):
			var ci: int = pl._crowd_first[bi] + j
			for bx in blows:
				if absf(SimWrap.sdx(bx, b.x)) <= R + b.w + RenderLook.CROWD_SPREAD and absf(SimWrap.sdx(bx, pl._crowd_x[ci])) < R and not pl.flight.running(ci):
					out[ci] = true
					break
	return out


func _run() -> void:
	await process_frame
	main.started = true
	_match(int(opt.planet), int(opt.seed))
	var S: SimState = main.host.S
	var pl: PlanetView = main.pane.planet
	if lose:
		pl._homes.erase(pl._homes.keys()[0])
	var lost: int = _wrong(S)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261227
	var with: Array = range(S.buildings.size()).filter(func(bi) -> bool: return pl._shown[bi] > 0)
	var apart: int = 0
	var late: int = 0
	var people: int = 0
	var hit: int = 0
	var seam: int = 0
	var us: Array = []
	var was: Array = []
	for n in range(BLASTS):
		var c: float = S.buildings[with[0 if n == 0 else rng.randi_range(0, with.size() - 1)]].x if n % 4 != 3 else rng.randf_range(-400.0, 400.0)   # by somebody's house; every fourth at the seam
		var xs: Array = []
		for k in range([1, 2, 6, 18][rng.randi_range(0, 3)]):
			xs.append(SimWrap.wrap(c + rng.randf_range(-1.0, 1.0) * (100.0 + 300.0 * float(k))))
		var want: Dictionary = _asked(S, xs)
		pl._startled = {}
		pl._calm_at = INF
		pl._blast_wait = false
		pl._blows = xs.duplicate()
		var t0: int = Time.get_ticks_usec()
		pl._startle(S)
		us.append(Time.get_ticks_usec() - t0)
		t0 = Time.get_ticks_usec()
		for bx in xs:   # for reading only: what finding every building near each blow takes, as the pass did it before
			pl._near_x(S, bx, RenderLook.STARTLE_R + pl._wmax + RenderLook.CROWD_SPREAD, PackedInt32Array())
		was.append(Time.get_ticks_usec() - t0)
		var got: Dictionary = pl._startled
		apart += int(got.size() != want.size() or not got.keys().all(func(ci) -> bool: return want.has(ci)))
		late += int(not got.values().all(func(t) -> bool: return t == S.T + RenderLook.STARTLE_S))
		people += want.size()
		hit += int(not want.is_empty())
		seam += int(n % 4 == 3 and not want.is_empty())
	us.sort()
	was.sort()
	print("     for reading only: the pass takes %.2f ms at the median, %.2f at the most; finding the buildings near each blow, as before, %.2f and %.2f; %d of %d buildings have figures at home" % [us[BLASTS / 2] / 1000.0, us[-1] / 1000.0, was[BLASTS / 2] / 1000.0, was[-1] / 1000.0, pl._homes.size(), S.buildings.size()])
	_row(hit > BLASTS / 2 and seam > 0 and apart == 0 and late == 0, "same: %d of %d blasts startled anybody (%d of them at the seam), %d figures in all; %d blasts not the same figures as asking each one, %d not all until the same time" % [hit, BLASTS, seam, people, apart, late])
	pl._startled = {}
	var looks: int = 1
	var gone: int = pl._homes.size()
	for k in range(1200):
		if k % 60 == 0:   # a blast a second in front of a house with people, near the fighters
			var near: Array = with.filter(func(bi) -> bool: return S.buildings[bi].alive and pl._shown[bi] > 0)
			near.sort_custom(func(m, n) -> bool: return absf(SimWrap.sdx(S.fighters[0].x, S.buildings[m].x)) < absf(SimWrap.sdx(S.fighters[0].x, S.buildings[n].x)))
			if not near.is_empty():
				var x: float = S.buildings[near[0]].x
				WorldStructures.explode(S, x, WorldTerrain.groundY(S, x) + 40.0, 300.0, S.fighters[1])
		main.frame(1.0 / 60.0)
		if k % 30 == 29:
			looks += 1
			lost += _wrong(S)
	var left: int = pl._homes.size()
	_row(lost == 0 and left < gone, "homes: %d looks in 20 s of a fight, %d buildings listed wrongly; figures at home in %d buildings before it and in %d after (some must be gone)" % [looks, lost, gone, left])
	_match(4 if int(opt.planet) != 4 else 7, int(opt.seed) + 1)
	lost = _wrong(main.host.S)
	_row(lost == 0 and main.pane.planet._homes.size() > 0, "new: in the next match %d buildings listed wrongly of the %d with figures at home" % [lost, main.pane.planet._homes.size()])
	print("STARTLE: %d check(s) failed" % bad)
	quit(int(bad > 0))
