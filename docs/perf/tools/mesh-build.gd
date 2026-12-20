extends SceneTree
# Time to build one fighter mesh (parts + outline bake) at given triangle targets, and its vertex count.
#   bash tools/godot-run.sh --headless --path <project copy> --script <this file> -- [2500,3500] [reps]
# Uses AnimRig's own _parts/_emit/_count, so it follows the body as it is on the tree it runs in.

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var targets: PackedStringArray = (a[0] if a.size() > 0 else "2500,3500").split(",")
	var reps: int = int(a[1]) if a.size() > 1 else 12
	var rig: GDScript = load("res://render/anim/anim_rig.gd")
	var bake: GDScript = load("res://render/core/outline_bake.gd")
	rig.setup()
	var parts: Array = rig._parts()
	for ts in targets:
		var target := int(ts)
		var sub := 1
		for s in range(1, 9):
			if rig._count(parts, s) <= int(target * 1.08):
				sub = s
		var emit_us: Array = []
		var bake_us: Array = []
		var tris := 0
		for r in range(reps):
			var t0 := Time.get_ticks_usec()
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for part in parts:
				rig._emit(st, part, sub, Color(0.1 * r, 0.5, 0.5, 1.0))
			var m: ArrayMesh = st.commit()
			var t1 := Time.get_ticks_usec()
			m = bake.bake(m)
			var t2 := Time.get_ticks_usec()
			emit_us.append(t1 - t0)
			bake_us.append(t2 - t1)
			tris = int(m.surface_get_array_len(0) / 3.0)
		emit_us.sort()
		bake_us.sort()
		print("target %d: sub %d, %d triangles, parts+commit median %.1f ms, outline bake median %.1f ms (%d builds)" % [
			target, sub, tris, emit_us[reps / 2] / 1000.0, bake_us[reps / 2] / 1000.0, reps])
	quit()
