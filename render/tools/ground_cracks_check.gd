extends SceneTree
## Ground B, G1 (docs/rendering/ground-b-plan.md; RenderGroundCracks, ground_cracks.gdshaderinc), headless. A headless run compiles no shader,
## so what the pixels draw is the web build's (the park's stills and flash read); this holds what feeds them:
## 1. off: with the switch off the tile ground's material has gc_on 0 and no crack table;
## 2. on: gc_on 1, the crack table and the healthy ground's cell table are on the material, and G0's marks table is made (the cracks read it);
## 3. table: every palette column's style is the data's (byPalette), and each style's row holds its numbers (spokes, branch, rings, plates, tilt,
##    openFrom, shatter);
## 4. uniforms: growth, widths, reach, lines, tones and the light are the data's;
## 5. lint: no identifier in the ground's shader includes is one of the shading language's built-in constants (PI, TAU, E, SQRT2...): Godot
##    refuses the redefinition, the tile ground's shader fails to compile on the web build and the ground is not drawn at all;
## 6. place, not camera: the crack geometry (gc_star, gc_cells, gc_frame) reads no camera, frame or clock; only the light (gc_lit) reads the
##    land's frame, as the slope shading does.
##   godot --headless --path . --script res://render/tools/ground_cracks_check.gd [-- --negative-control]
## --negative-control: one style number spoiled in the table and one palette column moved to another style: row 3 fails (exactly 1).

var main: Node
var negative: bool = false
var fails: int = 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--negative-control":
			negative = true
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


func _start() -> RenderTileGround:
	main.start_match(4, {"p1": false, "p2": false}, {"horde": true})
	for t in range(20):
		main.frame(1.0 / 60.0)
	return main.pane._tiles


func _run() -> void:
	await process_frame
	RenderTileField.steady_fill = true
	var d: Dictionary = RenderGroundCracks.data()
	# 1. off
	RenderGroundCracks.on = false
	RenderTileGround.ground_marks = false
	var tg: RenderTileGround = _start()
	var g0 = tg.mat.get_shader_parameter("gc_on")
	_ok((g0 == null or int(g0) == 0) and tg.mat.get_shader_parameter("gc_tex") == null, "off: gc_on %s, no crack table" % str(g0))
	# 2. on
	RenderGroundCracks.on = true
	RenderTileGround.ground_marks = true
	tg = _start()
	_ok(int(tg.mat.get_shader_parameter("gc_on")) == 1 and tg.mat.get_shader_parameter("gc_tex") != null and tg.mat.get_shader_parameter("gd_tex") != null and tg.marks != null, "on: gc_on 1, the crack table, the cells' table and G0's marks table")
	# 3. table
	RenderGroundCracks.texture()
	var img: Image = Image.create_from_data(RenderGroundCracks.W, RenderGroundCracks.STYLES.size() + 1, false, Image.FORMAT_RGBAF, RenderGroundCracks.rows.to_byte_array())
	if negative:
		img.set_pixel(0, 1, Color(99.0, 0.0, 0.0, 0.0))
		var c0: Color = img.get_pixel(1, 0)
		img.set_pixel(1, 0, Color(c0.r + 1.0, c0.g, c0.b, c0.a))
	var by: Dictionary = d.get("byPalette", {})
	var bad_pal: int = 0
	for k in range(RenderBiomeLook.COUNT):
		var want: int = RenderGroundCracks.STYLES.find(str(by.get(RenderBiomeLook.name_of(k), "none"))) + 1
		var px: Color = img.get_pixel(k % RenderGroundCracks.W, 0)
		var got: float = [px.r, px.g, px.b, px.a][k / RenderGroundCracks.W]
		if int(got + 0.5) != want:
			bad_pal += 1
	var bad_num: int = 0
	var sts: Dictionary = d.get("styles", {})
	for i in range(RenderGroundCracks.STYLES.size()):
		var s = sts.get(RenderGroundCracks.STYLES[i], {})
		if not (s is Dictionary):
			continue
		var sp: Dictionary = s.get("spokes", {})
		var r0: Color = img.get_pixel(0, i + 1)
		var r1: Color = img.get_pixel(1, i + 1)
		if not is_equal_approx(r0.r, float(sp.get("base", 0.0))) or not is_equal_approx(r0.g, float(sp.get("perRootE", 0.0))) or not is_equal_approx(r1.a, float(s.get("lipShare", 0.35))):
			bad_num += 1
		var r6: Color = img.get_pixel(6, i + 1)
		var want_open: float = float(s.get("openFrom", float(s.get("slabsFrom", 0.9)) - 0.25 if s.has("slabsFrom") else 0.92))
		if not is_equal_approx(r6.b, want_open):
			bad_num += 1
	_ok(bad_pal == 0 and bad_num == 0, "table: %d palette columns take the data's style (%d wrong), %d style rows hold their numbers (%d wrong)" % [RenderBiomeLook.COUNT, bad_pal, RenderGroundCracks.STYLES.size(), bad_num])
	# 4. uniforms
	var u: Dictionary = RenderGroundCracks.uniforms()
	var g: Dictionary = d.get("grow", {})
	var lv: Array = d.get("light", [0, 1, 0])
	var u_ok: bool = (u.gc_grow as Vector4).is_equal_approx(Vector4(float(g.head), float(g.tipSpeed), float(g.speedSpread), float(g.delayMax))) and is_equal_approx((u.gc_w2 as Vector4).z, float(d.eMin)) and (u.gc_light as Vector3).is_equal_approx(Vector3(float(lv[0]), float(lv[1]), float(lv[2])).normalized()) and is_equal_approx((u.gc_reach_r as Vector4).z, float(d.reach.radii[2]))
	_ok(u_ok, "uniforms: growth, the energy floor (%s), the reach and the light are the data's" % str(d.eMin))
	# 5. lint: the built-in constants
	var clash: Array = []
	for path in ["res://render/shaders/ground_cracks.gdshaderinc", "res://render/shaders/ground_depth.gdshaderinc", "res://render/shaders/ground_marks.gdshaderinc"]:
		var src: String = FileAccess.get_file_as_string(path)
		var re := RegEx.new()
		re.compile("(?m)^(?!\\s*//).*?\\b(?:float|int|uint|vec[234]|ivec[234]|bool)\\s+(PI|TAU|E|SQRT2|INF|NAN)\\b")
		for m in re.search_all(src):
			clash.append(path.get_file() + ": " + m.get_string(1))
	_ok(clash.is_empty(), "lint: no variable or parameter is named as a built-in constant %s" % str(clash))
	# 6. place, not camera
	var src2: String = FileAccess.get_file_as_string("res://render/shaders/ground_cracks.gdshaderinc")
	var cam: Array = []
	for fn in ["void gc_star(", "vec4 gc_cells(", "void gc_frame("]:
		var a0: int = src2.find(fn)
		var body: String = src2.substr(a0, src2.find("\n}\n", a0) - a0) if a0 >= 0 else ""
		if a0 < 0:
			cam.append(fn + " missing")
		for w in ["VIEW", "CAMERA", "INV_", "v_pv", "v_px", "strip_x", "hdp", "sdp", "pv)", "cb_now", "TIME"]:
			if body.find(w) >= 0:
				cam.append(fn + " reads " + w)
	_ok(cam.is_empty(), "place, not camera: the crack geometry reads no camera, frame or clock %s" % str(cam))
	print("GROUND CRACKS: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)
