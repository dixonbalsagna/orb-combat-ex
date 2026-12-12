extends SceneTree
## A fighter's outline never cracks: read from the meshes of the fighters a real match builds, with no picture (docs/rendering/outline-normals-plan.md). The outline is the body drawn again, every corner pushed
## outward. A faceted mesh has a copy of each corner for each face that meets there, so the outline stays whole only if every copy is pushed alike. OutlineBake writes that push into the mesh: its direction as the
## vertex NORMAL, its reach in UV2.x, the corner's bone in UV2.y. In a one-on-one (computer against computer) and in a Pile-On with one player (both said outright: with Orb's data a match that names no mode is a
## Pile-On), for every fighter's mesh:
##   whole    every copy of a corner (one place on one bone) has the same push;
##   thick    each face's plane moves out by the full width (a box's corner would else be drawn 42% thin), but where a corner is so sharp that the reach is capped at OUTLINE_F_MAX;
##   closed   on each bone the faces join edge to edge, none missing and none inside out: pushing a closed body's corners alike leaves it closed;
##   drawn    the body's material has the outline as its next pass, at RenderLook.OUTLINE_PX.
## And three planted faults that must be caught, every run: the mesh as it was before the bake, the reach left out, and a face taken away.
##
## NOT COVERED: the outline shaders themselves (fighter_hull.gdshaderinc, fighter_hull_under.gdshader). What they do with the push (its width in pixels, the projection, a fighter at depth or under water) shows only
## in a picture, so a change to them needs the look gate. Nor the seams between two bones, which open and close with the pose by design: the parts overlap there.
##   godot --headless --path . --script res://render/tools/outline_check.gd

const SAME: float = 0.001    # two pushes this close are one (a stored normal is good to about a ten-thousandth)
const FULL: float = 0.98     # of the width, what each face's plane must move out by
const ARMS: Array = [["one on one, computer against computer", {"p1": true, "p2": true}, {"horde": false}], ["a Pile-On with one player", {"p1": false, "p2": true}, {"horde": true}]]

var main: Node
var fails: int = 0


func _ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		fails += 1


func _initialize() -> void:
	var vpn := SubViewport.new()
	vpn.size = Vector2i(1280, 720)
	root.add_child(vpn)
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	vpn.add_child(main)
	_run.call_deferred()


## The bone a corner follows: its heaviest.
static func _bone(arr: Array, k: int) -> int:
	var b = arr[Mesh.ARRAY_BONES]
	var w = arr[Mesh.ARRAY_WEIGHTS]
	var per: int = b.size() / (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var best: int = 0
	for j in range(1, per):
		if w[k * per + j] > w[k * per + best]:
			best = j
	return int(b[k * per + best])


static func _tris(arr: Array) -> PackedInt32Array:
	if arr[Mesh.ARRAY_INDEX] != null and not (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
		return arr[Mesh.ARRAY_INDEX]
	return PackedInt32Array(range((arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()))


## What is wrong with one surface: corners whose copies are pushed apart, faces moved out by too little, edges with no partner, corners whose stored bone isn't theirs. And how many corners and faces there are, and
## how many sit at the reach's cap.
static func judge(arr: Array) -> Dictionary:
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
	var ix: PackedInt32Array = _tris(arr)
	var r := {"corners": 0, "faces": ix.size() / 3, "split": 0, "thin": 0, "least": INF, "capped": 0, "open": 0, "bone": 0}
	var at: Dictionary = {}       # (bone, place) -> its first copy
	var id := PackedInt32Array()
	id.resize(v.size())
	for k in range(v.size()):
		var b: int = _bone(arr, k)
		r.bone += 1 if int(roundf(uv[k].y)) != b else 0
		var key := Vector4i(b, roundi(v[k].x * OutlineBake.QUANT), roundi(v[k].y * OutlineBake.QUANT), roundi(v[k].z * OutlineBake.QUANT))
		if not at.has(key):
			at[key] = k
		id[k] = int(at[key])
		if (nm[k] * uv[k].x).distance_to(nm[id[k]] * uv[id[k]].x) > SAME or nm[k].length() < 0.5:
			r.split += 1
	r.corners = at.size()
	var edges: Dictionary = {}    # (from, to) -> how many faces run along it that way, less those the other way
	for t in range(0, ix.size(), 3):
		var tri: Array = [ix[t], ix[t + 1], ix[t + 2]]
		var n: Vector3 = (v[tri[2]] - v[tri[0]]).cross(v[tri[1]] - v[tri[0]]).normalized()   # (Godot's front faces wind clockwise)
		for j in range(3):
			var k: int = tri[j]
			if uv[k].x >= RenderLook.OUTLINE_F_MAX - 0.01:
				r.capped += 1
			else:
				var out: float = nm[k].dot(n) * uv[k].x
				r.least = minf(r.least, out)
				r.thin += 1 if out < FULL else 0
			var a: int = id[k]
			var b: int = id[tri[(j + 1) % 3]]
			if a != b:
				var e := Vector2i(mini(a, b), maxi(a, b))
				edges[e] = int(edges.get(e, 0)) + (1 if a < b else -1)
	for e in edges:
		r.open += 1 if int(edges[e]) != 0 else 0
	return r


func _run() -> void:
	await process_frame
	var one: Array = []   # a mesh's arrays, for the planted faults
	for arm in ARMS:
		main.start_match(1, arm[1], arm[2])
		for t in range(3):
			main.frame(1.0 / 60.0)
		var seen: Dictionary = {}
		var bare: int = 0
		var sum := {"corners": 0, "faces": 0, "split": 0, "thin": 0, "least": INF, "capped": 0, "open": 0, "bone": 0}
		for fv in main.fighter_views:
			if fv.anim_body == null or fv.anim_body.mi.mesh == null:
				bare += 1
				continue
			var m: ArrayMesh = fv.anim_body.mi.mesh
			var mat := fv.anim_body.mi.material_override as ShaderMaterial
			var hull: ShaderMaterial = mat.next_pass as ShaderMaterial if mat != null else null
			if hull == null or hull.shader == null or hull.shader.resource_path != "res://render/shaders/fighter_hull.gdshader" or not is_equal_approx(float(hull.get_shader_parameter("outline_px")), RenderLook.OUTLINE_PX):
				bare += 1
			if seen.has(m):
				continue
			seen[m] = true
			for s in range(m.get_surface_count()):
				var arr: Array = m.surface_get_arrays(s)
				if one.is_empty():
					one = arr
				var r: Dictionary = judge(arr)
				for k in r:
					sum[k] = minf(sum[k], r[k]) if k == "least" else sum[k] + r[k]
		var n: int = main.fighter_views.size()
		_ok(n == main.host.S.fighters.size() and n >= 2 and main.host.S.hordeOn == bool(arm[2].get("horde", false)), "%s: %d fighters, %d different meshes" % [arm[0], n, seen.size()])
		_ok(bare == 0, "%s, drawn: every fighter has a mesh, and the outline at %.1f px as its next pass (%d don't)" % [arm[0], RenderLook.OUTLINE_PX, bare])
		_ok(sum.corners > 100 and sum.split == 0 and sum.bone == 0, "%s, whole: every copy of each of %d corners is pushed alike (%d aren't; %d name another bone)" % [arm[0], sum.corners, sum.split, sum.bone])
		_ok(sum.faces > 100 and sum.thin == 0, "%s, thick: every face moves out by the full width (the least %.3f of it, %d under %.2f; %d corners at the reach's cap)" % [arm[0], sum.least, sum.thin, FULL, sum.capped])
		_ok(sum.faces > 100 and sum.open == 0, "%s, closed: the faces join edge to edge (%d edges without a partner)" % [arm[0], sum.open])
	if one.is_empty():
		_ok(false, "no mesh to plant a fault in")
	else:
		_planted(one)
	print("OUTLINE CHECK: %d check(s) failed" % fails)
	quit(0 if fails == 0 else 1)


func _planted(arr: Array) -> void:
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = _tris(arr)
	# as before the bake: each face's own normal, the width alone
	var raw: Array = arr.duplicate()
	var nm := PackedVector3Array()
	nm.resize(v.size())
	var uv: PackedVector2Array = (arr[Mesh.ARRAY_TEX_UV2] as PackedVector2Array).duplicate()
	for k in range(uv.size()):
		uv[k].x = 1.0
	for t in range(0, ix.size(), 3):
		var n: Vector3 = (v[ix[t + 2]] - v[ix[t]]).cross(v[ix[t + 1]] - v[ix[t]]).normalized()
		for j in range(3):
			nm[ix[t + j]] = n
	raw[Mesh.ARRAY_NORMAL] = nm
	raw[Mesh.ARRAY_TEX_UV2] = uv
	var r: Dictionary = judge(raw)
	_ok(r.split > 0, "planted: the mesh as it was before the bake is caught at %d corners' copies" % r.split)
	# the push's direction with its reach left out
	var flat: Array = arr.duplicate()
	flat[Mesh.ARRAY_TEX_UV2] = uv
	r = judge(flat)
	_ok(r.thin > 0, "planted: the reach left out is caught at %d corners (the least %.3f of the width)" % [r.thin, r.least])
	# a face taken away
	var holed: Array = arr.duplicate()
	holed[Mesh.ARRAY_INDEX] = ix.slice(0, ix.size() - 3)
	r = judge(holed)
	_ok(r.open == 3, "planted: a face taken away is caught as %d edges without a partner" % r.open)
