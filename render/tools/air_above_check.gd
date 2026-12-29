extends SceneTree
## The band of air round the planet from high up (RenderTileGround.air_edge, RenderTileGround.air_above; docs/rendering/from-high-up.md). By numbers, headless:
##   1. low: under air.from (60 body heights) what the sky is handed is today's to the last bit, with the switch on and off, and neither the lean nor the houses' haze has begun;
##   2. the edge: from air.to on the sky begins where the globe ends, straight ahead and to both sides, within half a pixel of a picture 1,200 high;
##   3. between: from air.from to air.to and on up, no climb of a tenth of a body height moves the line by more than a pixel and a half;
##   4. the shader's own sums are the ones used here: skycol.gdshaderinc has them, line for line.
## In a window (a runner's own screen will do; headless prints that it was left out), the game's picture on big planet 7:
##   5. nothing moves by itself: the same moment twice with the switch off is the same picture, to the bit;
##   6. at 20 body heights the picture with the switch on is the one with it off, to the bit;
##   7. at 200 and 305 it isn't: at least SEEN pixels are other.
##   8. the stage of row 7: the camera is tipped so far that the globe's edge stands a quarter down the picture; if it doesn't, row 7 isn't judged.
##   godot --headless --path . --script res://render/tools/air_above_check.gd [-- --asbefore]
## --asbefore: the switch does nothing, as before: row 2 must fail (and 7 in a window). The last line is "AIR ABOVE: N check(s) failed".

const BH: float = 75.0
const PX: float = 2239.0          # so many units off, a unit is one pixel at 1200 high
const SEEN: int = 1000
const LENSES: Array = [1200.0, 2000.0, 3000.0]   # units the lens stands before the line
const SIZES: Array = [24446.2, 48892.4]          # medium and big

var fails: int = 0
var main: Node
var vpn: SubViewport


func _initialize() -> void:
	UiHud.notice_auto = false   # on a screen the notice would hold the match, and the camera with it (29 December 2026: three pictures of nothing)
	vpn = SubViewport.new()
	vpn.size = Vector2i(960, 540)
	vpn.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vpn)
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	vpn.add_child(main)
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		fails += 1


func _switch(on: bool) -> void:
	RenderTileGround.air_above = on and not "--asbefore" in OS.get_cmdline_user_args()


## skycol.gdshaderinc's elevation(v).
func _elevation(v: Vector3, lean: Vector2) -> float:
	var up: float = v.y * lean.y + v.z * lean.x
	return up / maxf(0.0001, Vector2(v.x, v.z * lean.y - v.y * lean.x).length())


## The way from the lens to the globe's edge, `side` round from straight ahead, by nothing but the globe: the ray that only just touches it.
func _rim(lens: Vector3, r: float, side: float) -> Vector3:
	var mid := Vector3(0.0, -r, 0.0) - lens
	var down: Vector3 = mid.normalized()
	var ahead: Vector3 = (Vector3(0.0, 0.0, -1.0) - down * down.dot(Vector3(0.0, 0.0, -1.0))).normalized()
	var out: Vector3 = ahead.rotated(down, side)
	var half: float = asin(r / mid.length())
	return down * cos(half) + out * sin(half)


func _low() -> void:
	var other: int = 0
	var asked: int = 0
	for r in SIZES:
		for z in LENSES:
			for h in [1.0, 5.0, 20.0, 40.0, 59.0]:
				if h * BH > RenderTileGround.air_span.x:
					continue
				var at := Vector3(0.0, h * BH, z)
				_switch(false)
				var was: Array = RenderTileGround.air_edge(at, r)
				_switch(true)
				var now: Array = RenderTileGround.air_edge(at, r)
				asked += 1
				if was[0] != now[0] or was[1] != now[1] or now[0] != Vector2(0.0, 1.0) or now[1] != -tan(acos(r / (r + at.y))):
					other += 1
	_ok(asked == 30 and other == 0 and RenderLook.HIGH_FROM >= RenderTileGround.air_span.x, "1. low: at %d of %d lenses up to 59 body heights the sky is handed anything other than today (0 of 30); the houses' haze begins to go at %.0f body heights (%.0f or over)" % [other, asked, RenderLook.HIGH_FROM / BH, RenderTileGround.air_span.x / BH])


func _edge() -> void:
	_switch(true)
	var worst: float = 0.0
	var where: String = ""
	for r in SIZES:
		for z in LENSES:
			for h in [120.0, 194.0, 305.0]:
				var at := Vector3(0.0, h * BH, z)
				var got: Array = RenderTileGround.air_edge(at, r)
				for side in [-0.5, -0.25, 0.0, 0.25, 0.5]:
					var px: float = absf(atan(_elevation(_rim(at, r, side), got[0])) - atan(got[1])) * PX
					if px > worst:
						worst = px
						where = "%.0f body heights up, %.0f before the line, R %.0f, %.2f to the side" % [h, z, r, side]
	_ok(worst <= 0.5, "2. the edge: the sky begins %.2f pixels off the globe's edge at worst (0.5)%s" % [worst, "" if where == "" else ": " + where])


func _between() -> void:
	_switch(true)
	var worst: float = 0.0
	var where: float = 0.0
	for r in SIZES:
		for z in LENSES:
			var last: float = NAN
			for n in range(500, 3200):
				var at := Vector3(0.0, float(n) * 0.1 * BH, z)
				var got: Array = RenderTileGround.air_edge(at, r)
				var line: float = (atan(got[1]) - atan2((got[0] as Vector2).x, (got[0] as Vector2).y)) * PX   # straight ahead, from level
				if not is_nan(last) and absf(line - last) > worst:
					worst = absf(line - last)
					where = float(n) * 0.1
				last = line
	_ok(worst > 0.0 and worst <= 1.5, "3. between: a tenth of a body height moves the line by %.2f pixels at most (1.5), at %.1f body heights" % [worst, where])


func _text() -> void:
	var sky: String = FileAccess.get_file_as_string("res://render/shaders/skycol.gdshaderinc")
	var house: String = FileAccess.get_file_as_string("res://render/shaders/building.gdshader")
	var gone: Array = []
	for e in ["uniform vec2 sky_lean = vec2(0.0, 1.0);", "uniform float air_thin = 0.0;", "float up = v.y * sky_lean.y + v.z * sky_lean.x;", "float off = v.z * sky_lean.y - v.y * sky_lean.x;", "return up / max(0.0001, length(vec2(v.x, off)));"]:
		if not sky.contains(e):
			gone.append(e)
	if not house.contains("v_look.z * (1.0 - air_thin * space)"):
		gone.append("the houses' haze")
	_ok(gone.is_empty(), "4. the shaders have the sums used here%s" % ("" if gone.is_empty() else "; not found: %s" % str(gone)))


## The same moment drawn with the switch on or off: no tick between.
func _picture(on: bool) -> PackedByteArray:
	_switch(on)
	main.pane._tiles.apply(main.host, main.pane.view_cam_x, Vector2(vpn.size))
	await process_frame
	await RenderingServer.frame_post_draw
	return vpn.get_texture().get_image().get_data()


func _other(a: PackedByteArray, b: PackedByteArray, bytes: int) -> int:
	if a.size() != b.size() or a.is_empty():
		return -1
	var n: int = 0
	for p in range(0, a.size(), bytes):
		for c in range(bytes):
			if a[p + c] != b[p + c]:
				n += 1
				break
	return n


## Where the globe's edge stands straight ahead, from level (radians, down is less), by the lens that drew the last picture.
func _edge_from_level() -> float:
	var way: Vector3 = _rim(main.pane.cam_rig.position, main.pane._tiles._reff, 0.0)   # by the globe alone, whatever the switch does
	return atan2(way.y, -way.z)


## ... and in 100 of the picture's height, from its top.
func _edge_at() -> float:
	return 50.0 - 50.0 * tan(_edge_from_level() + deg_to_rad(main.pane.cam_rig.pitch_deg)) / tan(deg_to_rad(0.5 * main.pane.cam_rig.fov))


func _pictures() -> void:
	RenderTileField.steady_fill = true
	main.started = true
	main.start_match(1, {"p1": false, "p2": false}, {"horde": false, "planet": 7, "planetGen": 3, "planetSize": "big", "intro": "skip"})
	while main.host.loading() or not main._build_queue.is_empty():
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var x0: float = float(S.fighters[0].x)
	_switch(false)
	for h in [20.0, 200.0, 305.0]:
		for t in range(360):
			for i in range(2):
				var f = S.fighters[i]
				f.x = SimWrap.wrap(x0 - 90.0 + 180.0 * i)
				f.y = h * BH
				f.vx = 0.0
				f.vy = 0.0
			main.host.film_in = [SimIntent.new(), SimIntent.new()]
			main.frame(1.0 / 60.0)
			if h >= 60.0:   # the game's own camera looks straight ahead, at nothing but space from here: it's tipped until the edge stands a quarter down the picture
				main.cam_pitch = rad_to_deg(atan(0.5 * tan(deg_to_rad(0.5 * main.pane.cam_rig.fov))) - _edge_from_level())
		var edge: float = _edge_at()
		var a: PackedByteArray = await _picture(false)
		var b: PackedByteArray = await _picture(false)
		var c: PackedByteArray = await _picture(true)
		_switch(false)
		var bytes: int = maxi(a.size() / (vpn.size.x * vpn.size.y), 1)
		var still: int = _other(a, b, bytes)
		var now: int = _other(a, c, bytes)
		var lit: Dictionary = {}
		for p in range(0, a.size(), bytes * 97):
			lit[a.decode_u8(p) << 16 | a.decode_u8(p + 1) << 8 | a.decode_u8(p + 2)] = true
		var up: float = main.pane.cam_rig.position.y / BH
		_ok(still == 0 and lit.size() > 20 and up > 0.5 * h and not main.host.paused, "5. at %.0f body heights (the lens %.0f up, %.0f before the line) the same moment twice, switch off: %d pixels other (0), %d colors in it (over 20)" % [h, up, main.pane.cam_rig.position.z, still, lit.size()])
		if h < 60.0:
			_ok(now == 0 and up * BH < RenderTileGround.air_span.x, "6. at %.0f body heights the switch changes %d pixels (0)" % [h, now])
			print("     told: the globe's edge would stand %.0f in 100 down the picture, the camera tipped by %.1f degrees" % [edge, main.pane.cam_rig.pitch_deg])
			continue
		var staged: bool = edge >= 20.0 and edge <= 30.0
		_ok(staged, "8. the stage: at %.0f body heights the globe's edge stands %.0f in 100 down the picture (20 to 30), the camera tipped by %.1f degrees" % [h, edge, main.pane.cam_rig.pitch_deg])
		if not staged:
			print("     7. not judged at %.0f body heights: the edge isn't where it can be seen" % h)
		else:
			_ok(now >= SEEN, "7. at %.0f body heights the switch changes %d pixels (%d or more)" % [h, now, SEEN])


func _run() -> void:
	await process_frame
	_low()
	_edge()
	_between()
	_text()
	if DisplayServer.get_name() == "headless":
		print("     5 to 7, the picture's rows: left out, there's no picture headless")
	else:
		await _pictures()
	print("AIR ABOVE: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)
