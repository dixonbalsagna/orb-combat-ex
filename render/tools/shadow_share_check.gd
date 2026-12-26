extends SceneTree
## The fighters' ground shadows read once a frame for every view (PaneWorld._shadow_ground). A Pile-On with two players who part and meet, so the second view opens
## and closes; the ground is marked as a brawl marks it. On every frame, for every view shown and every body in the fight, headless:
## 1. the shadow drawn (its place, its slope, its strength, whether it shows) is exactly the one the view would have made by reading the ground itself, on the frames
##    the second view opens, a mark lands, or a tile is stored too. A body off a view's picture is left out: the view gives him the shared table's height and not its own mesh's
##    (RenderTileGround.unseen), and this check doesn't take the view's word for it: it asks the camera whether any of the shadow is in the picture;
## 2. both views' ground is ONE object, its data and its tiles: they can't disagree about it;
## 3. the second view reads nothing of its own, and what was read for an earlier frame is never taken (this check spoils it after each frame).
##   godot --headless --path . --script res://render/tools/shadow_share_check.gd [-- --ticks=1500] [--negative-control]   (any answer is taken, whatever it was read from: 1 must fail)

class StandIn:
	extends RefCounted
	var last: SplitFrame = null
	func present(f: SplitFrame) -> void:
		last = f
	func pane_jitter(_i: int) -> Vector2:
		return Vector2.ZERO

var main: Node
var fails: int = 0
var ticks: int = 1500


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ticks="):
			ticks = int(a.substr(8))
		elif a == "--negative-control":
			PaneWorld.shadow_any = true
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


## Apart for four seconds, striking, then four flying at each other. The meeting steers by where the other one is and strikes nothing (a press
## lunges at the nearest pack body and takes the stick), so the players meet whatever the pack does, and the second view closes and opens again
## (with the old blind turn and blows all the way, the slower pack of Game Design 2026-12-14 left them 2,300 units apart at best: it never closed).
func _pad(t: int, seat: int, S: SimState) -> SimIntent:
	var i := SimIntent.new()
	i.mode = 0
	if t % 480 < 240:
		i.mx = -1.0 if seat == 0 else 1.0
	else:
		var dx: float = SimWrap.sdx(float(S.fighters[seat].x), float(S.fighters[1 - seat].x))
		var dy: float = float(S.fighters[1 - seat].y) - float(S.fighters[seat].y)
		var d: float = maxf(sqrt(dx * dx + dy * dy), 1.0)
		i.mx = dx / d
		i.my = dy / d
	i.dash = t % 60 < 30
	if t % 480 >= 240:   # no blows on the way in
		return SimIntent.canon(i)
	if t % 50 == 25:
		i.heavy = true
	elif t % 10 == 0:
		i.light = true
	return SimIntent.canon(i)


func _mark(S: SimState, rng: RandomNumberGenerator) -> void:
	var f = S.fighters[rng.randi_range(0, 1)]
	var fd: RenderTileField = main.pane.planet.tile_field
	var q: Vector3 = fd.dir_at(SimWrap.wrap(float(f.x) + rng.randf_range(-200.0, 200.0)), rng.randf_range(-120.0, 120.0), S.frame)
	var r: float = rng.randf_range(60.0, 220.0)
	if rng.randf() < 0.5:
		WorldStore.add(S, q.x, q.y, q.z, r, r * 0.35, 0.2, 1.0, 0, 0, S.T, 0)
	else:
		var e: Vector3 = fd.dir_at(SimWrap.wrap(float(f.x) + rng.randf_range(-500.0, 500.0)), 0.0, S.frame)
		WorldStore.addTrench(S, [q.x, q.y, q.z], [e.x, e.y, e.z], rng.randf_range(8.0, 30.0), SimConst.COL, S.T, 0, 6.0 if rng.randf() < 0.5 else 0.0)


## How far a shadow is off this view's picture, in pixels (0: some of it is in it). By the camera, over the box its plane lies in.
func _off(pw: PaneWorld, sh: MeshInstance3D) -> float:
	var vp: Vector2 = pw.cam_rig.get_viewport().get_visible_rect().size
	var box := Rect2()
	var any: bool = false
	for q in [Vector3(-0.5, 0.0, -0.5), Vector3(0.5, 0.0, -0.5), Vector3(-0.5, 0.0, 0.5), Vector3(0.5, 0.0, 0.5), Vector3.ZERO]:
		var p: Vector3 = sh.position + sh.basis * q
		if pw.cam_rig.is_position_behind(p):
			continue
		var s: Vector2 = pw.cam_rig.unproject_position(p)
		box = box.expand(s) if any else Rect2(s, Vector2.ZERO)
		any = true
	return maxf(maxf(-box.end.x, box.position.x - vp.x), 0.0) if any else INF   # (sideways alone: the bend moves what's far up and down)


func _run() -> void:
	await process_frame
	RenderTileField.steady_fill = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	main.start_match(4, {"p1": false, "p2": false}, {"horde": true})
	var S: SimState = main.host.S
	var size := Vector2i(1280, 720)
	main.add_child(main.move_pane0(size))
	main.add_child(main.make_pane(size))
	var comp := StandIn.new()
	main.compositor = comp
	var own := MeshInstance3D.new()   # the shadow a view makes by reading the ground itself
	var m := ShaderMaterial.new()
	m.shader = load("res://render/shaders/shadow.gdshader")
	own.material_override = m
	var n: Dictionary = {"shadows": 0, "bad": 0, "two": 0, "opens": 0, "marks": 0, "tiles": 0, "reads": 0, "apart": 0, "sloped": 0, "off": 0, "off_other": 0}
	var nearest: float = INF   # the one off the picture that differs and is nearest to it
	var was_two: bool = false
	var hash0: int = S.storeHash
	var ver0: int = -1
	var worst: String = ""
	for t in range(ticks):
		main.host.film_in = [_pad(t, 0, S), _pad(t, 1, S)]
		if t > 30 and t % 20 == 0:
			_mark(S, rng)
		var r1: int = main.panes[1].shadow_reads
		main.frame(1.0 / 60.0)
		var two: bool = comp.last.shows(1)
		var fd: RenderTileField = main.panes[0].planet.tile_field
		if two:
			n.two += 1
			n.opens += 0 if was_two else 1
			n.marks += 1 if S.storeHash != hash0 else 0
			n.tiles += 1 if fd.version != ver0 else 0
			n.reads += main.panes[1].shadow_reads - r1
			if not is_same(main.panes[0].planet.ground, main.panes[1].planet.ground) or not is_same(fd, main.panes[1].planet.tile_field):
				n.apart += 1
		was_two = two
		hash0 = S.storeHash
		ver0 = fd.version
		var a: float = main.host.alpha()
		for i in ([0, 1] if two else [0]):
			var pw: PaneWorld = main.panes[i]
			for k in range(pw.fighter_views.size()):
				if main.host.away(k):
					continue
				var wx: float = main.host.fighter_x(k, a)
				var v: FighterView = pw.fighter_views[k]
				pw._shadow_at(own, S, wx, SimWrap.sdx(pw.view_cam_x, wx) + v.jolt_x, main.host.fighter_pose(k, a).y, v.depth, v.visible)
				var sh: MeshInstance3D = pw.shadows[k]
				var same: bool = sh.transform == own.transform and sh.visible == own.visible and (sh.material_override as ShaderMaterial).get_shader_parameter("strength") == m.get_shader_parameter("strength")
				var out: float = _off(pw, sh)
				if out > 0.0:
					n.off += 1
					if not same:
						n.off_other += 1
						nearest = minf(nearest, out)
					continue
				n.shadows += 1
				n.sloped += 1 if absf(sh.basis.x.y) > 0.01 else 0
				if not same:
					n.bad += 1
					if worst == "":
						worst = "; the first at tick %d, view %d, body %d: %s against %s" % [S.tick, i, k, sh.position, own.position]
		for k in main.panes[0]._shadow_reads:   # spoilt: the next frame must read again
			(main.panes[0]._shadow_reads[k][1] as PackedFloat64Array).fill(1.0e6)
			main.panes[0]._shadow_reads[k][1] = PackedFloat64Array([1.0e6, 0.0, 0.0, 0.0, 0.0])
	_ok(n.two > 200 and n.opens >= 2 and n.marks > 10 and n.tiles > 50, "the second view opened %d times and was up for %d frames, %d of them with a mark just landed and %d with a tile just stored" % [n.opens, n.two, n.marks, n.tiles])
	_ok(n.shadows > 2000 and n.sloped > 500 and n.bad == 0, "exact: %d shadows in a picture (%d on a slope), %d other than the view's own read%s" % [n.shadows, n.sloped, n.bad, worst])
	print("     (%d more off the picture and not judged; %d of them at the shared height, the nearest %.0f px outside)" % [n.off, n.off_other, nearest if n.off_other > 0 else 0.0])
	_ok(n.apart == 0, "one ground: both views draw from the same ground and tiles on every frame (%d not)" % n.apart)
	_ok(n.reads == 0, "once a frame: the second view read the ground for a shadow %d times in %d frames" % [n.reads, n.two])
	own.free()
	print("SHADOW SHARE: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)
