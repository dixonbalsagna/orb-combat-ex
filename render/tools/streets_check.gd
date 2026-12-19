extends SceneTree
## Streets where they were laid (docs/rendering/pending/streets-laid; World's docs/world/road-paint.md; Orb's playtest of a6e1b168): the tile
## ground paints the lane table's streets on the line they were laid on (S.frame0), not on the fight's line, which the turntable turns. Headless.
## 1. off: with the switch off the tile material paints in the strip's frame (street_laid 0) and its districts are the strip ground's;
## 2. pick: with it on, the districts sent are those nearest the camera's ground on the laid line, nearest first, none wider than half the world
##    (a seam town taken as the whole world, World's plan.gd: x 180 to 153,204 of 153,600 on the default planet);
## 3. seam: a stretch over the seam (World's lanes-seam: x1 past W) covers both sides of it in the shader's reading, and so does a cross street
##    that starts below 0; World's no stretch (x0 > x1, as 1, 0) is no street anywhere;
## 4. laid: through a forced rest swing a fixed planet point keeps its place on the laid line (at most LAID_MAX units a frame, the vertex stage's
##    reading on the material's own uniforms) while its place in the strip's frame moves (at least SLID_MIN in a frame: the swing turned), and that
##    place is World's (WorldLanes.laid, the line the table was laid on) to within AGREE_MAX units.
##   godot --headless --path . --script res://render/tools/streets_check.gd [-- --negative-control]
## --negative-control: the switch off for rows 2 and 4: exactly 2 rows must fail.

const LAID_MAX: float = 0.05
const SLID_MIN: float = 2.0
const AGREE_MAX: float = 0.5
const SWING_TICKS: int = 5000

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


func _pad(t: int) -> SimIntent:
	var i := SimIntent.new()
	i.mode = 0
	i.mx = 1.0 if t % 240 < 60 else (-1.0 if t % 240 >= 120 and t % 240 < 180 else 0.0)
	if t % 50 == 0:
		i.heavy = true
	elif t % 8 == 0:
		i.light = true
	return i


## The vertex stage's street place of a planet direction (tile_vertex.gdshaderinc v_spx), on the material's own uniforms.
func _spx(tg: RenderTileGround, d: Vector3) -> Vector2:
	var m: ShaderMaterial = tg.mat
	var W: float = SimConst.W
	var laid = m.get_shader_parameter("street_laid")
	if laid == null or float(laid) <= 0.5:
		return _px(tg, d)
	var r: float = float(m.get_shader_parameter("laid_r"))
	var x: float = float(m.get_shader_parameter("laid_x0")) + r * atan2(d.dot(m.get_shader_parameter("laid_t")), d.dot(m.get_shader_parameter("laid_p")))
	return Vector2(x - W * floor(x / W), r * asin(clampf(d.dot(m.get_shader_parameter("laid_n")), -1.0, 1.0)))


## World's place for a planet direction on the line the lane table was laid on (sim/world/lanes.gd laid: z = r asin(q . n), x = wrap(x0 + r atan2(q . t, q . p))).
func _world(L: Dictionary, d: Vector3) -> Vector2:
	var p := Vector3(L.p[0], L.p[1], L.p[2])
	var t := Vector3(L.t[0], L.t[1], L.t[2])
	var n := Vector3(L.n[0], L.n[1], L.n[2])
	return Vector2(SimWrap.wrap(float(L.x0) + float(L.r) * atan2(d.dot(t), d.dot(p))), float(L.r) * asin(clampf(d.dot(n), -1.0, 1.0)))


## The strip's frame place (v_px), whatever the switch.
func _px(tg: RenderTileGround, d: Vector3) -> Vector2:
	var m: ShaderMaterial = tg.mat
	var W: float = SimConst.W
	var x: float = float(m.get_shader_parameter("strip_x")) + atan2(d.dot(m.get_shader_parameter("hd0")), d.dot(m.get_shader_parameter("pv0"))) * tg._reff
	return Vector2(x - W * floor(x / W), asin(clampf(d.dot(m.get_shader_parameter("sd0")), -1.0, 1.0)) * tg._reff)


## The ground shader's reading of one stretch (ground.gdshaderinc street_weight, block_paint), the edge left out: in it or not.
func _in(s: Vector4, x: float, W: float) -> bool:
	return fposmod(x - s.x, W) <= s.y - s.x


func _run() -> void:
	await process_frame
	var W: float = SimConst.W
	# 1. off
	RenderTileGround.street_laid = false
	main.start_match(4, {"p1": false, "p2": false}, {"horde": true})
	var tg: RenderTileGround = main.pane._tiles
	for t in range(40):
		main.host.film_in = [_pad(t), _pad(t + 4)]
		main.frame(1.0 / 60.0)
	var lv = tg.mat.get_shader_parameter("street_laid")
	var ss: Array = tg.mat.get_shader_parameter("street_spans")
	var ps: Array = main.pane.planet._terrain_mat.get_shader_parameter("street_spans")
	_ok(lv != null and float(lv) == 0.0 and ss.size() > 0 and ps.size() > 0 and ss[0] == ps[0], "off: the switch off, the tile ground paints in the strip's frame and takes the strip ground's districts (the first: x %.0f to %.0f)" % [ss[0].x if ss.size() > 0 else -1.0, ss[0].y if ss.size() > 0 else -1.0])

	# 2. pick
	RenderTileGround.street_laid = not negative
	main.start_match(4, {"p1": false, "p2": false}, {"horde": true})
	var S: SimState = main.host.S
	tg = main.pane._tiles
	for t in range(40):
		main.host.film_in = [_pad(t), _pad(t + 4)]
		main.frame(1.0 / 60.0)
	var n: int = int(tg.mat.get_shader_parameter("span_n"))
	ss = tg.mat.get_shader_parameter("street_spans")
	var lx: float = tg._street_x   # where on the laid line it picked them (again once the camera moves RenderLook.STREET_PICK_STEP); NAN: never picked
	var tab: PackedFloat32Array = RenderLanes.table(S)
	var wide: int = 0
	var empty: int = 0
	var valid: int = 0
	for k in range(int(tab[3])):
		var o: int = int(tab[12]) + 6 * k
		var sp: Vector2 = RenderLanes.stretch(tab[o], tab[o + 1], W)
		if sp.x > sp.y:
			empty += 1
		elif sp.y - sp.x > 0.5 * W:
			wide += 1
		else:
			valid += 1
	var ordered: bool = true
	var worst_w: float = 0.0
	var last: float = -1.0
	for k in range(n):
		var g: float = RenderLanes.span_gap(Vector2(ss[k].x, ss[k].y), lx, W)
		ordered = ordered and g >= last - 0.01
		last = g
		worst_w = maxf(worst_w, ss[k].y - ss[k].x)
	_ok(not is_nan(lx) and n == mini(PlanetView.STREET_SPANS, valid) and ordered and worst_w <= 0.5 * W, "pick: %d districts sent of %d (%d empty and %d wider than half the world left out), nearest the camera's ground on the laid line first (the farthest %.0f units off), the widest %.0f units" % [n, int(tab[3]), empty, wide, last, worst_w])

	# 3. seam
	var b := RenderLanes.stretch(W - 300.0, W + 200.0, W)
	var sb := Vector4(b.x, b.y, 0, 0)
	var sv := Vector4(-50.0, 20.0, 0, 0)   # a cross street on its district's side, starting below 0
	var both: bool = _in(sb, 100.0, W) and _in(sb, W - 100.0, W) and not _in(sb, 400.0, W) and not _in(sb, W - 400.0, W) and _in(sv, W - 30.0, W) and _in(sv, 10.0, W) and not _in(sv, 100.0, W) and not _in(sv, W - 100.0, W)
	var t3 := PackedFloat32Array(RenderLanes.NONE)
	t3[3] = 4.0
	t3[12] = 13.0
	t3.append_array([1000.0, 2000.0, 0.0, 6.0, 0.0, 0.0, W - 300.0, W + 200.0, 0.0, 6.0, 0.0, 0.0, 1.0, 0.0, 0.0, 6.0, 0.0, 0.0, W - 300.0, 200.0, 0.0, 6.0, 0.0, 0.0])
	var picked: Array = RenderLanes.near_districts(t3, 16, 0.0, W)
	var idx: Array = []
	for p in picked:
		idx.append(p[1])
	_ok(both and idx == [1, 0], "seam: a stretch over the seam (x1 past W) and a cross street from below 0 cover both sides of it and no more; World's no stretch (x0 > x1, both ways round) is no street (picked %s of 4)" % str(idx))

	# 4. laid: a forced rest swing
	DirSwing.setRestForce(1)
	main.start_match(4, {"p1": false, "p2": false}, {"horde": true})
	S = main.host.S
	tg = main.pane._tiles
	var pts: Array = []
	var prev_l: Array = []
	var prev_s: Array = []
	var laid_max: float = 0.0
	var slid_max: float = 0.0
	var frames: int = 0
	var swung: bool = false
	var agree: float = 0.0
	var L: Dictionary = WorldLanes.laid(S)
	for t in range(SWING_TICKS):
		main.host.film_in = [_pad(t), _pad(t + 4)]
		main.frame(1.0 / 60.0)
		if S.horde.over != 0:
			break
		var on: bool = S.swing != null and S.swing.active
		if on and pts.is_empty():
			pts = [tg._pv, (tg._pv + tg._hd * (300.0 / tg.field.R) + tg._sd * (150.0 / tg.field.R)).normalized(), (tg._pv - tg._hd * (600.0 / tg.field.R) - tg._sd * (400.0 / tg.field.R)).normalized()]
		if on:
			swung = true
			var nl: Array = []
			var ns: Array = []
			for p in pts:
				nl.append(_spx(tg, p))
				ns.append(_px(tg, p))
				var dw: Vector2 = _spx(tg, p) - _world(L, p)
				dw.x -= W * round(dw.x / W)
				agree = maxf(agree, dw.length())
			if not prev_l.is_empty():
				frames += 1
				for k in range(pts.size()):
					var dl: Vector2 = nl[k] - prev_l[k]
					dl.x -= W * round(dl.x / W)
					var ds: Vector2 = ns[k] - prev_s[k]
					ds.x -= W * round(ds.x / W)
					laid_max = maxf(laid_max, dl.length())
					slid_max = maxf(slid_max, ds.length())
			prev_l = nl
			prev_s = ns
		elif swung:
			break
	DirSwing.setRestForce(-1)
	RenderTileGround.street_laid = false
	_ok(not L.is_empty() and frames >= 30 and slid_max >= SLID_MIN and laid_max <= LAID_MAX and agree <= AGREE_MAX, "laid: over %d frames of a rest swing three fixed planet points moved at most %.3f units a frame on the laid line (at most %.2f; switch %s) and up to %.1f in the strip's frame (at least %.1f: the swing turned); their place is World's laid line's to %.3f units (at most %.1f)" % [frames, laid_max, LAID_MAX, "off: the negative control" if negative else "on", slid_max, SLID_MIN, agree, AGREE_MAX])
	print("STREETS LAID: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)
