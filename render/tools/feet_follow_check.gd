extends SceneTree
## What stands behind the fight's line (trees, grass, rocks, a match's props) stands on the ground that's drawn (RenderTileField._feet_ask, _feet_slice; docs/rendering/feet-follow.md). A headless run keeps no MultiMesh
## data, so the check stands its own things: PER of them behind the line some way from the start, set as the load sets the others. Then the fighters go there, the fine tiles come, and every one has to be on the new ground.
##   1. found: the ground under at least LEAST of them changed by MOVED or more, or there's nothing to follow;
##   2. feet: each stands on the drawn ground, or is gone where the fine ground has water;
##   3. late: none is behind its ground at the end of more than LATE frames in a row.
##   godot --headless --path . --script res://render/tools/feet_follow_check.gd [-- --as-before]
## --as-before: they stay as the load set them, as before: rows 2 and 3 must fail. --inslices: one tile's things a frame at least, the rest as the fill's time allows: row 3 must fail.
## It tells what the dearest frame cost. Headless that's this check's own things; on a screen the match's own stand there too. The last line is "FEET FOLLOW: N check(s) failed".

const PER: int = 240
const LEAST: int = 24
const MOVED: float = 5.0     # units
const TOL: float = 0.01
const LATE: int = 2          # frames
const WAIT: int = 900        # frames for the fine tiles at each place

var main: Node
var fails: int = 0


func _initialize() -> void:
	RenderTileField.feet_follow = not OS.get_cmdline_user_args().has("--as-before")
	RenderTileField.feet_soon = not OS.get_cmdline_user_args().has("--inslices")
	RenderTileField.feet_record = true
	UiHud.notice_auto = false   # on a screen the notice would hold the match
	var vpn := SubViewport.new()
	vpn.size = Vector2i(1280, 720)
	root.add_child(vpn)
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	vpn.add_child(main)
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		fails += 1


func _frame(S: SimState, x: float) -> void:
	for i in range(2):
		var f = S.fighters[i]
		f.x = SimWrap.wrap(x - 90.0 + 180.0 * i)
		f.y = maxf(WorldTerrain.groundY(S, f.x), 0.0)
		f.vx = 0.0
		f.vy = 0.0
	main.host.film_in = [SimIntent.new(), SimIntent.new()]
	main.frame(1.0 / 60.0)


func _run() -> void:
	await process_frame
	RenderTileField.steady_fill = true   # the fill on its work clock: the same frames whatever else the machine is doing
	main.started = true
	main.start_match(1, {"p1": false, "p2": false}, {"horde": false, "planet": 7, "touch": 3, "planetGen": RenderTileGround.gen, "intro": "skip"})
	while main.host.loading() or not main._build_queue.is_empty():
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var tf: RenderTileField = main.pane._tiles.field if main.pane._tiles != null else null
	if tf == null or S.frame == null:
		_ok(false, "the round planet's ground is there")
		quit(1)
		return
	var x0: float = float(S.fighters[0].x)
	for k in range(60):
		_frame(S, x0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = PER
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var on: Array = []       # [the thing, its height, frames behind, the ground under it at the start]
	for k in range(PER):
		var x: float = SimWrap.wrap(x0 + 16000.0 * (1 + k % 3) + rng.randf_range(-1500.0, 1500.0))
		var z: float = rng.randf_range(-1700.0, -260.0)
		var d: Vector3 = tf.dir_at(x, z, S.frame0)
		var e: Array = [mm, k, x, z, d]
		var h: float = tf.height_at(d)
		if h < WorldWater.SHORE_WET:
			continue
		tf._standing.append(e)
		var key: int = tf.key_at(d, RenderLook.TILE_GROOVE_LEVEL)
		if not tf._stand_by.has(key):
			tf._stand_by[key] = []
		tf._stand_by[key].append(e)
		on.append([e, h, 0, h])
	var late: int = 0
	var moved: int = 0
	var worst: float = 0.0
	var off: int = 0
	var gone: int = 0
	var us: int = 0
	for p in range(1, 4):
		var x: float = x0 + 16000.0 * p
		var quiet: int = 0
		var ver: int = -1
		for k in range(WAIT):
			_frame(S, x)
			us = maxi(us, tf.fill_us)
			for a in on:
				var e: Array = a[0]
				if tf.feet_set.has([mm, e[1]]):
					a[1] = tf.feet_set[[mm, e[1]]]
				if int(e[1]) >= 0 and absf(a[1] - tf.height_at(e[4])) > TOL:
					a[2] += 1
					late = maxi(late, a[2])
				else:
					a[2] = 0
			quiet = quiet + 1 if tf.version == ver else 0
			ver = tf.version
			if quiet > 60:
				break
	for a in on:
		var e: Array = a[0]
		var h: float = tf.height_at(e[4])
		if absf(h - a[3]) >= MOVED:
			moved += 1
		if int(e[1]) < 0 or tf.feet_wet.has([e[0], int(e[1])]):
			gone += 1
			if h >= WorldWater.SHORE_WET and WorldField.recordWater(S, e[4].x, e[4].y, e[4].z, h) <= 0.0:
				off += 1
			continue
		var by: float = absf(a[1] - h)
		worst = maxf(worst, by)
		if by > TOL:
			off += 1
	_ok(moved >= LEAST, "found: %d things behind the line at 3 places; the ground under %d of them moved by %.0f units or more once its fine tiles came (%d wanted)" % [on.size(), moved, MOVED, LEAST])
	_ok(off == 0, "feet: %d of them stand off the ground that's drawn, by %.1f units at most; %d are gone where the fine ground has water" % [off, worst, gone])
	_ok(late <= LATE, "late: %d frames at most between the ground and what stands on it (%d allowed)" % [late, LATE])
	print("     the longest fill: %.1f ms on its work clock" % (us / 1000.0))
	print("     told: the frame that took longest over what stands there: %d tiles, %d things read, %d set, %d us by the clock on the wall; %d things stand on the ground in all" % (tf.feet_cost + [tf._standing.size()]))
	print("FEET FOLLOW: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)
