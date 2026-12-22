extends SceneTree
## The broken-ground faults that are about what is drawn (docs/qa/planet-ground-audit.md; EP, 2026-12-21), as checks. Each FAILS today and passes when fixed.
## Headless, through the game's own main on the tile ground. Run on a tree in Orb's state, from the repo root:
##   bash tools/godot-run.sh --path <tree> --script res://qa/godot/ground_faults_drawn.gd [-- --case=hb1,cr4]
##   hb1  a building beside a crater has no air under its walls      (Rendering)
##   cr4  every crater in view is a hole in the drawn ground         (Rendering)
## "Drawn ground" is what the screen shows: the tile's height, the strip rows' offset and the bowls in the tile material's own uniforms
## (the same read as render/tools/feet_check.gd). "control" rows prove the method; a case whose control fails reads INVALID.

var main: Node
var _started: bool = false
var _ended: bool = false
var _late: int = 0
var fails: int = 0
var bad_control: bool = false
var results: Array = []
var want: PackedStringArray = ["hb1", "cr4"]


func control(c: bool, w: String) -> void:
	print("    control %s  %s" % ["ok  " if c else "BAD ", w])
	if not c:
		bad_control = true


func row(c: bool, w: String) -> void:
	print("    %s  %s" % ["pass" if c else "FAIL", w])
	if not c:
		fails += 1


## A script error stops _run part way and a headless SceneTree nobody quits runs for ever: two frames after the start without an end, the run fails.
func _process(_delta: float) -> bool:
	if _started and not _ended:
		_late += 1
		if _late > 2:
			print("GROUND FAULTS (drawn): the script stopped before its end (see SCRIPT ERROR above)")
			quit(1)
	return false


func end_check(code: int) -> void:
	_ended = true
	quit(code)


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--case="):
			want = a.substr(7).split(",", false)
	var vpn := SubViewport.new()
	vpn.size = Vector2i(1280, 720)
	root.add_child(vpn)
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	vpn.add_child(main)
	_run.call_deferred()


func _start() -> SimState:
	main.start_match(4, {"p1": true, "p2": true}, main._match_setup(4).merged({"horde": false, "intro": false}))
	while main.host.loading():
		main.frame(1.0 / 60.0)
	return main.host.S


func _frames(n: int) -> void:
	for i in range(n):
		main.frame(1.0 / 60.0)


func _stand(S: SimState, cx: float) -> void:
	for k in range(2):
		var f = S.fighters[k]
		f.x = SimWrap.wrap(cx + (-250.0 if k == 0 else 250.0))
		f.y = WorldTerrain.groundY(S, f.x)
		f.vx = 0.0
		f.vy = 0.0


## tile_read.gdshaderinc tile_bowls, from the tile material's own uniforms (as feet_check._bowls).
func _bowls(tg, d: Vector3) -> float:
	var m: ShaderMaterial = tg.mat
	var n: int = int(m.get_shader_parameter("cb_n"))
	if n <= 0:
		return 0.0
	var A = m.get_shader_parameter("cb_a")
	var B = m.get_shader_parameter("cb_b")
	var now: float = float(m.get_shader_parameter("cb_now"))
	var opn: float = float(m.get_shader_parameter("cb_open"))
	var rim: Vector2 = m.get_shader_parameter("cb_rim")
	var R: float = float(tg._reff)
	var s: float = 0.0
	for k in range(n):
		var a: Vector4 = A[k]
		var b: Vector4 = B[k]
		var u: float = (d - Vector3(a.x, a.y, a.z)).length() * R / a.w
		if u >= 1.0 + rim.y:
			continue
		var h: float = 0.0
		if u < 1.0:
			var t: float = 1.0 - u * u
			h = -b.x * t * t
			var lo: float = 1.0 - rim.x
			if u > lo:
				var q: float = (u - lo) / rim.x
				h += b.y * q * q * (3.0 - 2.0 * q)
		else:
			var w: float = (u - 1.0) / rim.y
			h = b.y * (1.0 - w * w * (3.0 - 2.0 * w))
		var o: float = clampf((now - b.z) / opn, 0.0, 1.0)
		s += h * o * o * (3.0 - 2.0 * o)
	return s


# ---------------------------------------------------------------- hb1

## [the plinth's bottom, the air under it at the worst of its nine points, the lowest drawn ground, the sim's base, the deepest bowl under a point].
func _plinth(S: SimState, bi: int) -> Array:
	var P = main.pane.planet
	var tg = main.pane._tiles
	var tf = P.tile_field
	var b = S.buildings[bi]
	var zd: Vector2 = P._depth(b)
	var base: float = WorldStructures.baseY(S, b)
	var bottom: float = minf(P._footing(S, b, bi).x, base)
	var air: float = -1.0e30
	var lowest: float = 1.0e30
	var dug: float = 0.0   # the deepest a drawn bowl lies under one of the nine points
	for x in [b.g.x - b.w * 0.5, b.g.x, b.g.x + b.w * 0.5]:
		for z in [b.g.z + zd.y * 0.5, b.g.z, b.g.z - zd.y * 0.5]:
			var d: Vector3 = tf.dir_at(x, z, S.frame0)
			var bowl: float = _bowls(tg, d)
			var ground: float = tf.height_at(d) + bowl
			dug = maxf(dug, -bowl)
			lowest = minf(lowest, ground)
			air = maxf(air, bottom - ground)
	return [bottom, air, lowest, base, dug]


func case_hb1() -> void:
	var S := _start()
	var P = main.pane.planet
	var tf = P.tile_field
	control(tf != null and main.pane._tiles != null, "the tile ground is drawn (%d buildings)" % S.buildings.size())
	if tf == null:
		return
	var tried: int = 0
	for bi in range(S.buildings.size()):
		var b = S.buildings[bi]
		if tried >= 8 or not b.alive or b.w < 60.0:
			continue
		# flat ground round it, so that only the crater can open a gap
		var zd: Vector2 = P._depth(b)
		var mn: float = 1.0e30
		var mx: float = -1.0e30
		for x in [b.g.x - b.w * 1.5, b.g.x, b.g.x + b.w * 1.5]:
			var h: float = tf.height_at(tf.dir_at(x, b.g.z, S.frame0))
			mn = minf(mn, h)
			mx = maxf(mx, h)
		if mx - mn > 12.0 or mn < 200.0:
			continue
		tried += 1
		_stand(S, b.x)
		_frames(240)
		var a: Array = _plinth(S, bi)
		if a[1] > 8.0:
			continue
		var R: float = b.w * 0.8
		var at: Vector3 = tf.dir_at(b.g.x + b.w * 0.5 + 0.4 * R, b.g.z, S.frame0)
		var added: int = WorldStore.add(S, at.x, at.y, at.z, R, 90.0, 6.0, 20.0, 0, 0, S.T, 0)
		_frames(240)
		var c: Array = _plinth(S, bi)
		if not b.alive:
			continue
		control(added >= 0 and c[4] > 25.0, "building %d (%d wide): a crater at its side puts a drawn bowl up to %d deep under its walls" % [bi, int(b.w), int(c[4])])
		control(a[1] <= 8.0, "before the crater it stands on the ground (%d of air at most)" % int(a[1]))
		control(absf(a[3] - c[3]) < 6.0, "its own height in the sim does not change (%d)" % int(c[3] - a[3]))
		row(c[1] <= 8.0, "after it, the air under its walls is %d units at the worst point (needs 8 or less)" % int(maxf(c[1], 0.0)))
		return
	control(false, "a standing building on flat ground was found (%d tried)" % tried)


# ---------------------------------------------------------------- cr4

## Digs `n` craters along the line round cx and returns [craters that show no hole, craters counted, bowls the material holds].
func _holes(S: SimState, spots: Array, cx: float) -> Array:
	_stand(S, cx)
	_frames(300)
	var P = main.pane.planet
	var tg = main.pane._tiles
	var tf = P.tile_field
	var fr = RenderTileGround._shown_frame(S)
	var missing: int = 0
	var counted: int = 0
	for s in spots:
		var x: float = SimWrap.wrap(s[0])
		var depth: float = s[1]
		if depth < 20.0:
			continue
		counted += 1
		var d: Vector3 = tf.dir_at(x, 0.0, fr)
		var col: int = int(x / SimConst.COL) % SimConst.NC
		var drawn: float = tf.height_at(d) + P.ground.offset_at(S, col, x, 0.0) + _bowls(tg, d)
		if drawn - WorldTerrain.groundY(S, x) > 0.5 * depth:
			missing += 1
	return [missing, counted, int((tg.mat as ShaderMaterial).get_shader_parameter("cb_n"))]


func case_cr4() -> void:
	for n in [10, 30]:
		var S := _start()
		var cx: float = float(S.fighters[0].x) + 250.0
		var spots: Array = []
		for k in range(n):
			var x: float = SimWrap.wrap(cx + (float(k) - float(n - 1) * 0.5) * 170.0)
			var before: float = WorldTerrain.groundY(S, x)
			WorldCrater.dig(S, x, 12.0, S.fighters[0], "impact")
			spots.append([x, before - WorldTerrain.groundY(S, x)])
		# the depth of each as the sim holds it once all are dug
		var h: Array = _holes(S, spots, cx)
		if n == 10:
			control(h[1] >= 7 and h[0] == 0, "10 craters in view: %d of %d counted show no hole (%d bowls drawn)" % [h[0], h[1], h[2]])
		else:
			control(h[1] >= 20, "30 craters dug, %d deep enough to count" % h[1])
			row(h[0] == 0, "30 craters in view: %d of %d show no hole (needs 0; the material holds %d bowls)" % [h[0], h[1], h[2]])


func _run() -> void:
	await process_frame
	_started = true
	main.started = true
	RenderTileField.steady_fill = true   # the fill on the work clock: the same every run, whatever the machine
	if not RenderTileGround.on:
		print("the tile ground is off: run on a tree in Orb's state")
		end_check(1)
		return
	var total: int = 0
	for c in want:
		print("  %s" % c.to_upper())
		bad_control = false
		var f0: int = fails
		call("case_" + c)
		var verdict: String = "INVALID" if bad_control else ("FAIL" if fails > f0 else "PASS")
		if verdict != "PASS":
			total += 1
		results.append("%s %s" % [c.to_upper(), verdict])
		print("  %s %s" % [c.to_upper(), verdict])
	print("GROUND FAULTS (drawn): %s" % ", ".join(results))
	end_check(1 if total > 0 else 0)
