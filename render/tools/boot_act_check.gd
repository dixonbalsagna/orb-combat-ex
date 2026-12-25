extends SceneTree
## What a match first draws in the middle of a fight, on a mesh no plain square stands for, is drawn at the game's start (docs/rendering/geometry-and-warmup.md): from the second start on, a program the driver
## loads back from its cache is made ready only at its first draw, so the first body to go into water held a frame of the fight up by 42 to 56 ms. A Pile-On is built, and the staged boot (RenderBoot) runs over its views:
##   1. every act of PaneWorld.ACTS is drawn, in every view, on one frame each, in front of that view's camera;
##   2. afterwards nothing of it shows, and every view and its first fighter are as they were;
##   3. a bench's start (RenderWarmup.views) draws the same acts;
##   4. a material that draws only faces turned away is drawn on a square turned round, at either start;
##   5. every shader made for a fighter's body (render/shaders/fighter_*.gdshader) is on the bodies the start draws: a new one needs an act of its own, or the first body to take it holds a frame up.
##   godot --headless --path . --script res://render/tools/boot_act_check.gd [-- --leave-out]
## --leave-out: the act is left out, as until 2026-12-25: rows 1, 3 and 5 must fail.
## The last line is "BOOT ACTS: N check(s) failed".

var main: Node
var failed: int = 0
var worn := {}   # the shaders on a body drawn at the start, in its picture


func _initialize() -> void:
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	failed += 0 if cond else 1
	print(("ok   " if cond else "FAIL ") + what)


## What shows of an act now: the views that show it, and those of them that have it in their picture.
func _shown() -> Vector2i:
	var n: int = 0
	var inside: int = 0
	for p in main.all_panes():
		var fv: FighterView = p.fighter_views[0]
		if fv.anim_body._hull.next_pass != null:
			n += 1
			inside += int(p.visible and fv.visible and p.cam_rig.is_position_in_frustum(fv.pivot.global_position))
			var m: Material = fv.anim_body.mi.material_override
			while m is ShaderMaterial and p.visible and fv.visible:
				worn[(m as ShaderMaterial).shader.resource_path.get_file()] = true
				m = m.next_pass
	return Vector2i(n, inside)


func _run() -> void:
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	root.add_child(main)
	await process_frame
	main.split_view = SplitView.new()   # the split picture's views too
	main.add_child(main.split_view)
	main.split_view.attach(main)
	main.start_match(4, {"p1": true, "p2": true}, {"planet": 4, "intro": "skip", "horde": true})
	while main.host.loading() or not main._build_queue.is_empty():
		main.frame(1.0 / 60.0)
	main.frame(1.0 / 60.0)
	var panes: Array = main.all_panes()
	if OS.get_cmdline_user_args().has("--leave-out"):
		RenderBoot.leave = PackedStringArray(PaneWorld.ACTS)
	var was: Array = _as_is(panes)
	var b := RenderBoot.new()
	root.add_child(b)
	b.begin(panes, "x")
	b.compile(panes, main.pane.get_world_3d())
	var on: Array = await _watch(func() -> bool: return b.running())
	var want: Array = PaneWorld.ACTS.map(func(a: String) -> Array: return [a, panes.size()])
	_ok(panes.size() > 1 and b.acts == want and on == [Vector2i(panes.size(), panes.size())], "the game's start: acts drawn %s of %s; the body under water showed on %d frame(s), in the views and in their pictures %s" % [b.acts, want, on.size(), on])
	_ok(_shown() == Vector2i.ZERO and _as_is(panes) == was, "after it: %d views show it, the views and their fighters are as they were: %s" % [_shown().x, _as_is(panes) == was])
	var warm := RenderWarmup.new()
	root.add_child(warm)
	warm.views = func() -> Array: return main.all_panes()
	warm.start(main.pane.get_world_3d())
	on = await _watch(func() -> bool: return is_instance_valid(warm) and not warm.is_queued_for_deletion())
	_ok(on == [Vector2i(panes.size(), panes.size())] and _shown() == Vector2i.ZERO and _as_is(panes) == was, "a bench's start: the body showed on %d frame(s), in the views and in their pictures %s, and then on none" % [on.size(), on])
	var back: int = 0
	var wrong: Array = []
	for j in b.jobs:
		if RenderWarmup.turned(j[0]):
			back += 1
			var n: Node = b_draw(b, j)
			var m: Mesh = (n as MultiMeshInstance3D).multimesh.mesh if n is MultiMeshInstance3D else (n as MeshInstance3D).mesh
			if not (m is QuadMesh and (m as QuadMesh).flip_faces):
				wrong.append((j[0] as ShaderMaterial).shader.resource_path if j[0] is ShaderMaterial else str(j[0]))
			n.free()
	_ok(back >= 3 and wrong.is_empty(), "turned round: %d programs draw only faces turned away, on a plain square: %s" % [back, wrong])
	var made: Array = Array(DirAccess.get_files_at("res://render/shaders")).filter(func(f: String) -> bool: return f.begins_with("fighter_") and f.ends_with(".gdshader"))
	var left: Array = made.filter(func(f: String) -> bool: return not worn.has(f))
	_ok(made.size() >= 4 and left.is_empty(), "a fighter's body: %d shaders are made for it, and those the start doesn't draw on one: %s" % [made.size(), left])
	print("BOOT ACTS: %d check(s) failed" % failed)
	quit(1 if failed > 0 else 0)


## Each view: whether it shows, and where and how its first fighter is.
func _as_is(panes: Array) -> Array:
	return panes.map(func(p) -> Array: return [p.visible, p.fighter_views[0].visible, p.fighter_views[0].global_position])


## One job's square as the boot draws it.
func b_draw(b: RenderBoot, j: Array) -> Node:
	b._vp = SubViewport.new()
	var n: Node = b._draw(j, 0)
	b._vp.remove_child(n)
	b._vp.free()
	b._vp = null
	return n


## Frames until `going` is false: what showed on each frame that showed anything.
func _watch(going: Callable) -> Array:
	var out: Array = []
	var n: int = 0
	while going.call() and n < 3000:
		await process_frame
		n += 1
		if _shown().x > 0:
			out.append(_shown())
	return out
