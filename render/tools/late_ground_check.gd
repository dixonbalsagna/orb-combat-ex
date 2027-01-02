extends SceneTree
## Ground nobody touched doesn't change shape in the picture because a finer tile is done (RenderTileField.door_on and queue_on; docs/rendering/pending/late-ground/README.md). Big planet 4, played by nobody.
##   0. the stage: the finer tiles the picture has are taken away, so wider ones stand in;
##   1. the camera still, the ground made on: no point in the picture moves by half a pixel or more in a frame;
##   2. ... and tiles that would have moved it wait;
##   3. the camera gone and back: they're in the ground, and nobody saw it;
##   4. in a dash some tiles are there before the picture has them;
##   5. the tile under a fighter high up is made, and waits like any other;
##   6. a tenth of a second before he lands on it, it goes in, seen or not (Legal's RL-594).
##
##   godot --headless --path . --script res://render/tools/late_ground_check.gd [-- --nogrounddoor]   (the door off, as today: row 1 must fail)

const PX_AT: float = 2239.0
const LONG: int = 900

var main: Node
var tg: RenderTileGround
var fd: RenderTileField
var S: SimState
var fails: int = 0


func _initialize() -> void:
	var vpn := SubViewport.new()
	vpn.size = Vector2i(1280, 720)
	root.add_child(vpn)
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	vpn.add_child(main)
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	fails += 0 if cond else 1


func _frame(x: float) -> void:
	main.host._marks0 = int(S.storeN)
	main.host.acc += SimConst.DT
	tg.apply(main.host, x, Vector2(1920, 1200))


## Every fighter this far over the ground, going up or down so fast: only as the picture has him, the match isn't played on.
func _put(over: float, vy: float) -> void:
	for i in range(S.fighters.size()):
		var f = S.fighters[i]
		f.y = WorldTerrain.groundY(S, f.x, f.z) + over
		f.vx = 0.0
		f.vy = vy
		main.host._cur[i * 3 + 1] = f.y
		main.host._prev[i * 3 + 1] = f.y


## Points on the ground in the picture: [direction, how far from the camera].
func _points() -> Array:
	var out: Array = []
	var cam_d: float = main.pane.cam_rig.position.z
	var high: float = maxf(main.pane.cam_rig.position.y, 1.0)
	for z in range(-2000, int(cam_d) - 300, 150):
		var half: float = (cam_d - float(z)) * tg._tan * 0.95
		for a in range(-12, 13):
			var x: float = half * float(a) / 12.0
			out.append([(tg._pv + (tg._hd * x + tg._sd * float(z)) / fd.R).normalized(), maxf(200.0, Vector3(x, high, cam_d - float(z)).length())])
	return out


func _heights(pts: Array) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	for p in pts:
		out.append(fd.height_at(p[0]))
	return out


## The finer tiles over these points, out of the ground: how many.
func _take(pts: Array, from: int) -> int:
	var n: int = 0
	for p in pts:
		for L in range(from, RenderTileField.LEVELS):
			var k: int = RenderTileField.key_at(p[0], L)
			var lay: int = fd.layer_of(k)
			if lay >= 0:
				fd._layer.erase(k)
				fd._keys[lay] = -1
				n += 1
	fd.version += 1
	tg._walk_v = -1
	return n


func _run() -> void:
	await process_frame
	var args: PackedStringArray = OS.get_cmdline_user_args()
	RenderTileField.steady_fill = true
	main.start_match(4, {"p1": false, "p2": false}, {"horde": false, "intro": false, "planet": 4, "touch": 3, "planetGen": 3, "planetSize": "big"})
	while main.host.loading():
		main.frame(1.0 / 60.0)
	RenderTileField.door_on = "--nogrounddoor" not in args   # (whatever the data says: render/core/main.gd has read that by now)
	RenderTileField.queue_on = "--nogroundqueue" not in args
	S = main.host.S
	for t in range(60):
		main.host.film_in = [SimIntent.new(), SimIntent.new()]
		main.frame(1.0 / 60.0)
	tg = main.pane._tiles
	fd = tg.field
	print("LATE GROUND: door %s, queue %s, planet %d big, the match at tick %d: %s" % ["on" if RenderTileField.door_on else "OFF", "on" if RenderTileField.queue_on else "OFF", 4, S.tick, str(SimHash.stateHash(S)).left(60)])
	var x0: float = main.pane.view_cam_x
	_put(1000.0, 0.0)   # (nobody touches the ground, or his tiles would go in where rows 1 to 4 look)
	for t in range(300):
		_frame(x0)
	var pts: Array = _points()
	var whole: PackedFloat64Array = _heights(pts)
	var taken: int = _take(pts, 2)
	_frame(x0)
	var was: PackedFloat64Array = _heights(pts)
	var would: float = 0.0
	for i in range(pts.size()):
		would = maxf(would, absf(was[i] - whole[i]) * PX_AT / float(pts[i][1]))
	_ok(taken > 0 and would >= 2.0, "0. the stage: %d finer tiles taken from under the picture, the ground stands up to %.1f px off what it was (2 at least, or this proves nothing)" % [taken, would])
	var worst: float = 0.0
	var at: int = -1
	var moved: int = 0
	for t in range(LONG):
		_frame(x0)
		var now: PackedFloat64Array = _heights(pts)
		var here: float = 0.0
		for i in range(pts.size()):
			here = maxf(here, absf(now[i] - was[i]) * PX_AT / float(pts[i][1]))
		moved += 1 if here >= RenderTileField.HALF_PIXEL else 0
		if here > worst:
			worst = here
			at = t
		was = now
	_ok(worst < RenderTileField.HALF_PIXEL, "1. the camera still for %d frames: untouched ground moves by %.2f px at most in one (frame %d), %d frames of half a pixel or more; %d let in for a fighter who touches them" % [LONG, worst, at, moved, fd.door_forced])
	var wait: int = fd._door.size()
	_ok(wait > 0 or not RenderTileField.door_on, "2. ... %d finished tiles wait at the door" % wait)
	for t in range(30):
		_frame(SimWrap.wrap(x0 + 30000.0))
	var in_now: int = fd.door_in
	_ok((in_now > 0 and fd._door.size() < wait) or not RenderTileField.door_on, "3. the camera gone: %d of them are in the ground now, %d still wait, %d were dropped for a hit" % [in_now, fd._door.size(), fd.door_lost])
	for t in range(30):
		_frame(x0)
	# 4: along the line at 2,400 units a second
	var had: Dictionary = fd._layer.duplicate()
	var before: int = 0
	var after: int = 0
	for t in range(600):
		_frame(SimWrap.wrap(x0 + 40.0 * float(t)))
		for k in fd._layer:
			if not had.has(k):
				had[k] = true
				if tg._eye_on(k) == INF:
					before += 1
				else:
					after += 1
	_ok(before > 0 or not RenderTileField.queue_on or not RenderTileField.door_on, "4. a dash of 600 frames: %d tiles were there before the picture had them, %d came into it" % [before, after])
	# 5 and 6: a fighter's own ground, high over it and coming down on it
	for t in range(60):
		_frame(x0)
	var f0 = S.fighters[0]
	var d0: Vector3 = fd.dir_at(f0.x, f0.z, S.frame)
	var far: float = maxf(200.0, main.pane.cam_rig.position.length())
	_take([[d0, 1.0]], 2)
	_frame(x0)
	var k0: int = RenderTileField.key_at(d0, 3)
	var h0: float = fd.height_at(d0)
	var most: float = 0.0
	for t in range(600):
		_frame(x0)
		var h1: float = fd.height_at(d0)
		most = maxf(most, absf(h1 - h0) * PX_AT / far)
		h0 = h1
	var waits: bool = fd._door.has(k0)
	_ok(waits and most < RenderTileField.HALF_PIXEL, "5. a fighter 1,000 units up: the tile under him is made and waits: %s; the ground there moved by %.2f px at most in a frame" % [waits, most])
	_put(300.0, -4000.0)
	_frame(x0)
	_frame(x0)
	_ok(fd.has(k0), "6. ... a tenth of a second before he lands it goes in, though he's seen: %s; the drawn ground lies %.1f units off the match's there" % [fd.has(k0), absf(fd.height_at(d0) - WorldTerrain.groundY(S, f0.x, f0.z))])
	print("LATE GROUND: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)
