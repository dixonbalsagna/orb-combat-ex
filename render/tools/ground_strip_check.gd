extends SceneTree
## The fight's own ground is made before anyone gets there (docs/rendering/ground-strip.md; RenderTileStrip), through the game's own main, on two sizes of planet:
##   the load: when a match starts, every tile on the line within reach either way is made, at every size, and none is a copy;
##   a full dash along the ring, six seconds in (a longer one outruns what one thread can make: the page says when): every frame, the tile under the body and under where it will be for the next half second is the finest and its own;
##   a full throw along the ring: the same for the thrown body from the hand to its rest, and none of the line's tiles within that reach is ever drawn from a wider one's copy;
##   a swing: once the ring has stopped, the tiles under both bodies and within a second of a dash are made within WITHIN_S seconds.
## The fill runs on the work clock, so a run is the same on any machine. It says what the load does for it as well: the tiles, and their time at 40 millionths of a second a point.
##   godot --headless --path . --script res://render/tools/ground_strip_check.gd [-- --off --sizes=medium,big --dash=1.5 --slow]
## --off: the switch off, as the game is without it: it must fail. --slow: play's least slice and no room, as on a 60 Hz screen: the strip's own shares are the same there.

const SEED: int = 7
const AHEAD_S: float = 0.5
const DASHES: float = 5000.0    # units a second: a dash that never gets here hasn't been tested
const WITHIN_S: float = 4.0
const STANDS: int = 360         # ticks before the dash: about an entrance, while the strip grows

var main: Node
var tf: RenderTileField
var opt := {"sizes": "medium,big", "dash": "1.5"}
var has := {}
var fails: int = 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		if kv.size() > 1:
			opt[kv[0]] = kv[1]
		else:
			has[kv[0]] = true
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


func _frame(w: SimIntent = null) -> void:
	main.host.film_in = [w if w != null else SimIntent.new(), SimIntent.new()]
	main.frame(1.0 / 60.0)


## The line's tiles from x to x + long, asked every 50 units: how many of this size there are, and how many aren't there with their own ground.
func _line(x: float, long: float, levels: Array) -> Array:
	var seen := {}
	var bad: int = 0
	for q in range(int(ceil(absf(long) / 50.0)) + 1):
		var d: Vector3 = tf.dir_at(SimWrap.wrap(x + signf(long) * minf(50.0 * float(q), absf(long))), 0.0, main.host.S.frame)
		for L in levels:
			var k: int = RenderTileField.key_at(d, L)
			if not seen.has(k):
				seen[k] = true
				bad += int(not (tf._layer.has(k) and not tf._drafts.has(k)))
	return [seen.size(), bad]


func _start(size: String) -> int:
	var at: int = RenderTileField.clock_us()
	main.start_match(SEED, {"p1": false, "p2": false}, {"horde": false, "intro": "skip", "planet": SEED, "touch": 3, "planetGen": 3, "planetSize": size})
	while main.host.loading() or not main._build_queue.is_empty():
		main.frame(1.0 / 60.0)
	tf = main.pane.planet.tile_field
	return RenderTileField.clock_us() - at


func _still(n: int) -> void:
	for k in range(n):
		for f in main.host.S.fighters:
			f.ai = null
			f.ki = 100.0
			f.hp = 100000.0
		_frame()


func _dash(size: String) -> void:
	var S: SimState = main.host.S
	var A = S.fighters[0]
	var way: float = -1.0 if SimWrap.sdx(A.x, S.fighters[1].x) > 0.0 else 1.0   # away from the other
	A.tier = 4
	var top: float = 0.0
	var frames: int = 0
	var bad: int = 0
	var first: String = ""
	for k in range(int(float(opt.dash) * 60.0)):
		var w := SimIntent.new()
		w.mx = way
		w.dash = true
		A.ki = 100.0
		_frame(w)
		top = maxf(top, absf(A.vx))
		if absf(A.vx) < 400.0:
			continue
		frames += 1
		var r: Array = _line(A.x, A.vx * AHEAD_S, [4])
		if int(r[1]) > 0:
			bad += 1
			if first == "":
				first = ", the first %.2f s in" % (float(k) / 60.0)
	_ok(top >= DASHES, "%s, a dash: it got to %.0f units a second (%.0f at least, or it's no test)" % [size, top, DASHES])
	_ok(bad == 0 and frames > 0, "%s, a dash of %s s: on %d of %d frames the ground under the body or under its next half second was plainer, or a copy%s" % [size, opt.dash, bad, frames, first])


func _word(dir: int, start: bool, release: bool, held: bool) -> SimIntent:
	var i := SimIntent.new()
	i.rsStart = start
	i.rsRelease = release
	i.rsHeld = held
	i.rsDir = dir
	return i


## Combat's throw along the line: the right stick held toward him to its top stage, and let go (slide_feet_check's own).
func _throw(size: String) -> void:
	var S: SimState = main.host.S
	var A = S.fighters[0]
	var D = S.fighters[1]
	var x: float = A.x
	for k in range(60):
		for f in S.fighters:
			f.ai = null
			f.ki = 100.0
			f.hp = 100000.0
		A.tier = 4
		A.power = 50.0
		A.x = x
		D.x = SimWrap.wrap(x + 58.0)
		A.y = WorldTerrain.groundY(S, A.x, A.z)
		D.y = WorldTerrain.groundY(S, D.x, D.z)
		_frame()
	var held: int = 0
	var top: int = 0
	var gone: bool = false
	while D.state != "launched" and held < 1200:
		var go: bool = top >= 6 or held >= 300
		var w: SimIntent = _word(SimStrikeRead.RIGHT, held == 0, go, not go) if not gone else SimIntent.new()
		if not gone:
			w.rsLevel = int(DirStick._reader().level_at(mini(held, 300)))
		gone = go
		A.ki = 100.0
		if DirBeamMove._g(A, DirBeamMove.M_COUNT) > 0 and DirBeamMove.stage(A) >= DirBeamMove._g(A, DirBeamMove.M_COUNT):
			top += 1
		_frame(w)
		held += 1
	_ok(D.state == "launched", "%s, a throw: he was sent" % size)
	var frames: int = 0
	var bad: int = 0
	var copies: int = 0
	var fast: float = 0.0
	var dug: int = int(S.storeN)
	while D.state == "launched" and frames < 1200:
		_frame()
		frames += 1
		fast = maxf(fast, absf(D.vx))
		var on: float = D.vx * AHEAD_S if absf(D.vx) > 100.0 else 1.0
		bad += int(int(_line(D.x, on, [4])[1]) > 0)
		for d in tf._drafts:
			for q in range(0, 11):
				if RenderTileField.key_at(tf.dir_at(SimWrap.wrap(D.x + on * 0.1 * float(q)), 0.0, S.frame), (int(d) >> 3) & 7) == int(d):
					copies += 1
					break
	_ok(bad == 0 and frames > 30, "%s, a throw at up to %.0f units a second: on %d of %d frames the ground under him or under his next half second was plainer, or a copy" % [size, fast, bad, frames])
	_ok(copies == 0 and int(S.storeN) > dug, "%s, ... %d marks dug, and %d times a tile there stood as a copy" % [size, int(S.storeN) - dug, copies])


func _swing(size: String) -> void:
	var S: SimState = main.host.S
	var asked: bool = SimSwing.ask(S, {"deg": 70.0, "cause": "launch"})
	var spun: int = 0
	while S.swing.active and spun < 600:
		_frame()
		spun += 1
	_ok(asked and spun > 30, "%s, a swing: the ring turned for %d frames" % [size, spun])
	var took: int = 0
	var long: float = RenderTileStrip.num("reach", 6800.0)
	while took < 1200 and int(_line(S.fighters[0].x, long, [4])[1]) + int(_line(S.fighters[0].x, -long, [4])[1]) > 0:
		_frame()
		took += 1
	_ok(float(took) / 60.0 <= WITHIN_S, "%s, ... and the finest ground of the new ring, %.0f either way, was there %.1f s after it stopped (%.0f at most)" % [size, long, float(took) / 60.0, WITHIN_S])


func _run() -> void:
	await process_frame
	main.started = true
	RenderTileField.steady_fill = true
	if has.has("slow"):
		RenderTileField.steady_slice = RenderLook.TILE_FILL_US
		RenderTileField.steady_room = false
	for size in str(opt.sizes).split(","):
		RenderTileStrip.on = false
		var bare: int = _start(size)
		RenderTileStrip.on = not has.has("off")
		var with: int = _start(size)
		var S: SimState = main.host.S
		var x: float = RenderTileField.middle_x(S)
		var long: float = RenderTileStrip.num("reach", 6800.0)
		var a: Array = _line(x, long, [1, 2, 3, 4])
		var b: Array = _line(x, -long, [1, 2, 3, 4])
		_ok(int(a[1]) + int(b[1]) == 0, "%s, the load: %d of the line's %d tiles within %.0f either way aren't there; the load did %.2f s more work for them, by the work clock" % [size, int(a[1]) + int(b[1]), int(a[0]) + int(b[0]), long, float(with - bare) / 1.0e6])
		_still(STANDS)
		_dash(size)
		_start(size)
		_still(60)
		_throw(size)
		_still(120)
		_swing(size)
		if tf.strip != null:
			var n: Array = tf.strip.count(tf)
			print("     %s: %d of the strip's %d tiles made by the end, %d places in all" % [size, n[0], n[1], tf.pool])
	print("GROUND STRIP: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)
