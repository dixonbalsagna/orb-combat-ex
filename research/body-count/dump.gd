# Reads the game's own body and every pose, and writes them to one json for run.mjs. Changes nothing in the project.
#   bash tools/godot-run.sh --headless --path <an imported tree> --script <this file> -- --out=<this folder>/dump.json
extends SceneTree
func _initialize() -> void:
	var out: String = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	AnimRig.setup()
	# 1. what one body costs to build and to hold
	var times: Array = []
	var bytes: Array = []
	var tris := 0
	for i in range(24):
		var c := Color.from_hsv(float(i) / 24.0, 0.5, 0.6)
		var pal := {"body": c, "legs": c, "arms": c, "skin": c, "gear": c, "accent": c, "hair": c}
		var t0 := Time.get_ticks_usec()
		var m: ArrayMesh = AnimRig.mesh_for(pal)
		times.append(Time.get_ticks_usec() - t0)
		var arr: Array = m.surface_get_arrays(0)
		var b := 0
		for x in arr:
			if x == null:
				continue
			b += var_to_bytes(x).size()
		bytes.append(b)
		tris = int(m.surface_get_array_len(0) / 3.0)
	var t1 := Time.get_ticks_usec()
	for i in range(200):
		var sk := AnimRig.make_skeleton()
		sk.free()
	var sk_us := (Time.get_ticks_usec() - t1) / 200.0
	# 2. every pose, as local turns and the pelvis offset
	AnimData.load_every_wave()
	var ps := {}
	for id in AnimData.poses:
		var p: AnimPose = AnimData.poses[id]
		var qs: Array = []
		for q in p.q:
			qs.append_array([q.x, q.y, q.z, q.w])
		ps[id] = {"q": qs, "hips": [p.hips.x, p.hips.y, p.hips.z], "add": p.additive, "fam": p.family}
	var rest: Array = []
	for v in AnimRig.rest_local:
		rest.append([v.x, v.y, v.z])
	var parts: Array = []
	for part in AnimRig._parts():
		parts.append([part[0], [part[1].x, part[1].y, part[1].z], [part[2].x, part[2].y, part[2].z], part[3], part[4], part[5], part[6]])
	var names: Array = []
	for b in AnimRig.BONES:
		names.append(b[0])
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(JSON.stringify({"names": names, "parent": Array(AnimRig.parent), "rest": rest, "parts": parts, "poses": ps, "build_us": times, "bytes": bytes, "tris": tris, "skeleton_us": sk_us}))
	f.close()
	print("bodies: ", ps.size(), " poses, ", tris, " triangles, build us ", times, ", bytes ", bytes[0], ", skeleton us ", sk_us)
	quit()
