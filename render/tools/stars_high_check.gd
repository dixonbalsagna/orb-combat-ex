extends SceneTree
## Stars high up (SkyDrive.stars_up, sky.gdshader star_px; docs/art/dynamic-sky.md, "Stars high up"; docs/rendering/high-sky.md). Headless:
##   1. where the sky has turned to space the stars come out at noon, in the golden hour and at sunset alike: to half the night's at 260 body heights, never less than the hour gives, never fewer the higher;
##   2. at night they are as they were, at every height, to the bit;
##   3. up to 64 body heights they are as they were at any hour, to the bit;
##   4. ruin still thins them;
##   5. a star is 2 to 3 pixels across at half its strength on a picture 1200 high, wherever the lens looks and wherever in the picture it stands, and as many times more or fewer on another;
##   6. none stands lower than the floor over the line where the sky begins;
##   7. the shader has the sums used here;
##   8. and the game's own sky is handed them: a match at noon and at night, on big planet 7, near the ground and high up.
##   godot --headless --path . --script res://render/tools/stars_high_check.gd [-- --asbefore]
## --asbefore: the switch does nothing: rows 1, 5 and 8 must fail. The last line is "STARS HIGH: N check(s) failed".

const BH: float = 75.0
const HOURS: Array = [["noon", 0.0], ["golden hour", 0.18], ["sunset", 0.32], ["night", 0.58]]
const TOLD: Array = [0.0, 64.0, 160.0, 260.0]

var fails: int = 0
var main: Node


func _initialize() -> void:
	UiHud.notice_auto = false
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	root.add_child(main)
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		fails += 1


func _switch(on: bool) -> void:
	SkyDrive.high_on = on and not "--asbefore" in OS.get_cmdline_user_args()


func _space(bh: float) -> float:
	return smoothstep(RenderLook.HIGH_FROM, RenderLook.HIGH_TO, bh * BH)


func _hour(phase: float, thin: float = 1.0) -> float:
	return minf(1.0, SkyDrive.STAR_LOW * SkyDrive.stars_at(phase) * thin / SkyDrive.SUNSET_STARS)


func _strength() -> void:
	var under: int = 0
	var down: int = 0
	var night: int = 0
	var low: int = 0
	var full: int = 0
	var ruined: bool = true
	for h in HOURS:
		var hour: float = _hour(h[1])
		var told: Array = []
		var last: float = 0.0
		for n in range(0, 3051):
			var bh: float = 0.1 * float(n)
			_switch(false)
			var was: float = SkyDrive.stars_up(hour, 1.0, _space(bh))
			_switch(true)
			var now: float = SkyDrive.stars_up(hour, 1.0, _space(bh))
			under += int(now < hour)
			down += int(now < last - 1.0e-9)
			last = now
			night += int(h[0] == "night" and now != was)
			low += int(bh <= 64.0 and (now != was or now != hour))
			if n % 10 == 0 and TOLD.has(bh):
				told.append("%.0f: %.2f (was %.2f)" % [bh, now, was])
			if n == 2600 and h[0] != "night":
				full += int(absf(now - 0.5) <= 0.02)
		print("     told, %s, body heights and strength (1 is the night's): %s" % [h[0], ", ".join(told)])
		var thin: float = 1.0 - RenderLook.SKY_RUIN_STARS
		if h[0] != "night":
			ruined = ruined and SkyDrive.stars_up(_hour(h[1], thin), thin, _space(260.0)) <= 0.5 * thin + 1.0e-6
	_ok(full == 3 and under == 0 and down == 0, "1. at 260 body heights %d of 3 lighter hours have half the night's stars; %d heights with fewer than the hour gives (0), %d where they go down on the way up (0)" % [full, under, down])
	_ok(night == 0, "2. at night %d of 3051 heights are other than before (0)" % night)
	_ok(low == 0 and _space(64.0) == 0.0, "3. up to 64 body heights %d strengths are other than before (0), and the sky there has turned to space by %.4f (0)" % [low, _space(64.0)])
	_ok(ruined, "4. with all in ruins they are thinned as the hour's are, to %.2f of it" % (1.0 - RenderLook.SKY_RUIN_STARS))


## How much of a star's light is left `off` (on the sky's plane) from its middle at p: sky.gdshader's own sums.
func _cover(p: Vector2, off: Vector2, space: float) -> float:
	var tan_half: float = tan(deg_to_rad(RenderLook.FOV_DEG) * 0.5)
	var star: float = 1.0 - smoothstep(0.08, 0.2, off.length() * 260.0)
	if SkyDrive.high_on and space > 0.0:
		var along: float = p.dot(off)
		var pp: float = 1.0 + p.dot(p)
		var wide: float = sqrt(maxf(pp * off.dot(off) - along * along, 0.0)) / pp / tan_half * 600.0
		star = lerpf(star, 1.0 - smoothstep(SkyDrive.HIGH_PX.x, SkyDrive.HIGH_PX.y, wide), minf(space * 20.0, 1.0))
	return star


## A star's width in pixels at half its strength, the least and the most of eight ways across, at `at` (-1 to 1 of the half picture, up is more) of a picture `lines` high whose lens is tipped down by `tip`.
func _across(at: Vector2, tip: float, lines: float, space: float) -> Vector2:
	var tan_half: float = tan(deg_to_rad(RenderLook.FOV_DEG) * 0.5)
	var lens := Basis(Vector3.RIGHT, -tip)
	var v: Vector3 = lens * Vector3(at.x * 1.6 * tan_half, at.y * tan_half, -1.0)
	var p := Vector2(v.x, v.y) / -v.z
	var out := Vector2(INF, 0.0)
	for k in range(8):
		var way := Vector2.from_angle(PI * float(k) / 8.0)
		var a: float = 0.0
		var b: float = 0.5 / 260.0
		for _n in range(40):
			var m: float = 0.5 * (a + b)
			if _cover(p, way * m, space) > 0.5:
				a = m
			else:
				b = m
		var ends: Array = []
		for s in [-1.0, 1.0]:
			var q: Vector2 = p + way * a * s
			var w: Vector3 = lens.inverse() * Vector3(q.x, q.y, -1.0)
			ends.append(Vector2(w.x, w.y) / -w.z / tan_half * 0.5 * lines)
		var px: float = (ends[1] as Vector2).distance_to(ends[0])
		out = Vector2(minf(out.x, px), maxf(out.y, px))
	return out


func _size() -> void:
	_switch(true)
	var said: Array = []
	var good: bool = true
	for lines in [1200.0, 720.0, 1440.0]:
		var all := Vector2(INF, 0.0)
		for bh in [160.0, 260.0]:
			for tip in [0.0, 15.0, 30.0, 42.0]:
				for x in [-1.0, -0.5, 0.0, 0.5, 1.0]:
					for y in [-0.5, 0.0, 0.5, 1.0]:
						var got: Vector2 = _across(Vector2(x, y), deg_to_rad(tip), lines, _space(bh))
						all = Vector2(minf(all.x, got.x), maxf(all.y, got.y))
		good = good and all.x >= 2.0 * lines / 1200.0 and all.y <= 3.0 * lines / 1200.0
		said.append("%.2f to %.2f at %.0f lines" % [all.x, all.y, lines])
	_ok(good, "5. a star is so many pixels across: %s (2 to 3 at 1200, and as many times more or fewer)" % ", ".join(said))


func _floor() -> void:
	var said: Array = []
	var wrong: int = 0
	for bh in [100.0, 160.0, 260.0]:
		var thin: float = 1.0 + RenderLook.SKY_THIN * _space(bh)
		var first: int = -1
		for px in range(0, 600):
			if smoothstep(RenderLook.STAR_FLOOR.x, RenderLook.STAR_FLOOR.y, float(px) / 600.0 * thin) > 0.0:
				first = px
				break
		wrong += int(first < 0 or float(first) / 600.0 * thin < 0.4)
		said.append("%d px at %.0f body heights" % [first, bh])
	_ok(wrong == 0 and RenderLook.STAR_FLOOR == Vector2(0.4, 0.8), "6. the lowest star stands over the line where the sky begins by %s of 1200 (the floor as it was: 0.4 of a half picture, thinned with the air)" % ", ".join(said))


func _text() -> void:
	var sky: String = FileAccess.get_file_as_string("res://render/shaders/sky.gdshader")
	var gone: Array = []
	for e in ["float star = step(0.994, hs) * (1.0 - smoothstep(0.08, 0.2, length(fract(g) - 0.5)));", "if (star_px.y > 0.0 && space > 0.0 && hs >= 0.994) {", "vec2 off = (fract(g) - 0.5) / 260.0;", "float wide = sqrt(max(pp * dot(off, off) - along * along, 0.0)) / pp / sky_tan * 600.0;", "star = mix(star, 1.0 - smoothstep(star_px.x, star_px.y, wide), min(space * 20.0, 1.0));", "float fade = smoothstep(star_floor.x, star_floor.y, h)", "c += vec3(star * fade * star_low"]:
		if not sky.contains(e):
			gone.append(e)
	_ok(gone.is_empty(), "7. the shader has the sums used here%s" % ("" if gone.is_empty() else "; not found: %s" % str(gone)))


func _game() -> void:
	RenderTileField.steady_fill = true
	main.started = true
	main.start_match(1, {"p1": false, "p2": false}, {"horde": false, "planet": 7, "planetGen": 3, "planetSize": "big", "intro": "skip"})
	while main.host.loading() or not main._build_queue.is_empty():
		main.frame(1.0 / 60.0)
	var S: SimState = main.host.S
	var x0: float = float(S.fighters[0].x)
	var said: Array = []
	var good: bool = true
	for h in [HOURS[0], HOURS[3]]:
		main.host.sky.hold_phase = float(h[1])
		for bh in [20.0, 260.0]:
			var got: Array = []
			for on in [false, true]:
				_switch(on)
				for t in range(240):
					for i in range(2):
						var f = S.fighters[i]
						f.x = SimWrap.wrap(x0 - 90.0 + 180.0 * i)
						f.y = bh * BH
						f.vx = 0.0
						f.vy = 0.0
					main.host.film_in = [SimIntent.new(), SimIntent.new()]
					main.frame(1.0 / 60.0)
				var m: ShaderMaterial = main.pane._sky_mat
				var px = m.get_shader_parameter("star_px")
				got.append([float(m.get_shader_parameter("star_low")), float(m.get_shader_parameter("space")), px if px != null else Vector2.ZERO])
			said.append("%s at %.0f body heights %.2f, was %.2f (turned to space by %.2f)" % [h[0], bh, got[1][0], got[0][0], got[1][1]])
			good = good and got[0][2] == Vector2.ZERO and got[1][2] == SkyDrive.HIGH_PX
			if bh < 64.0:
				good = good and got[1][1] == 0.0 and got[1][0] == got[0][0]
			elif h[0] == "noon":
				good = good and got[0][0] == 0.0 and got[1][1] > 0.8 and absf(got[1][0] - 0.5 * got[1][1]) < 0.001
			else:
				good = good and got[1][1] > 0.8 and got[1][0] == got[0][0]
	_ok(good, "8. what the game's sky is handed: %s" % "; ".join(said))


func _run() -> void:
	await process_frame
	SkyDrive.ensure()
	_strength()
	_size()
	_floor()
	_text()
	_game()
	print("STARS HIGH: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)
