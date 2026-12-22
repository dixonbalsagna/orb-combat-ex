extends Node3D
## The piece bench (Performance and Platform, 2026-12-21; ../README.md has what it answers and the numbers that would kill the plan).
## Flat broken-ground pieces handed over in rings, middle outward, over a smooth bowl: three ways to hand them over (a: a mesh per ring, b: a multimesh a crater,
## c: a mesh a crater rebuilt once a ring), each with the rule worked out on a second thread and in 1 ms slices on the main one, against the bowl alone.
## Scene 1: one crater. Scene 4: four overlapping craters and twelve moving stand-ins. The rule is a STAND-IN that costs --piece-us a piece; it draws nothing of the game.
## Its own project, so it touches nothing: ../run.mjs prepares and runs it.  -- --bench --out=<file> [--pieces=700] [--rings=12] [--piece-us=80] [--blows=8] [--sets=4] [--gap=75]

const RIM := 12                 # places round a piece's outline
const VERTS := 37               # the top's middle and rim, then the sides' two rims
const INDICES := 108            # 12 top triangles and 24 side ones
const R := 1095.0               # a full-power tier 4 hole (research/planet-ground/BUDGET.md)
const DEEP := 0.22              # the bowl's depth over its radius
const SLICE_US := 1000
const ARMS := ["bowl", "a-thread", "b-thread", "c-thread", "a-slice", "b-slice", "c-slice"]
const SPOTS := [Vector2(0, 0), Vector2(0.55, 0.25), Vector2(-0.35, 0.6), Vector2(0.2, -0.65)]   # in radii: they overlap


## The stand-in rule, one crater's worth. Touches no node and no server, so a thread may run it.
class Job:
	var crater                  # read by the main thread only
	var centres: PackedVector2Array
	var cx: float
	var cz: float
	var count: int
	var rings: int
	var iters: int
	var next: int = 0
	var spent_us: int = 0
	var held: Array = []

	static func burn(n: int) -> int:
		var h: int = 2166136261
		for i in n:
			h = ((h ^ i) * 16777619) & 0xFFFFFFFF
		return h

	static func rnd(i: int, salt: int) -> float:
		var h: int = ((i + 1) * 374761393 + salt * 668265263) & 0xFFFFFFFF
		h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
		return float(h ^ (h >> 16)) / 4294967295.0

	func finished() -> bool:
		return next >= count

	func ring_of(i: int) -> int:
		return mini(int(sqrt((float(i) + 0.5) / float(count)) * float(rings)), rings - 1)

	## One piece. Returns a ring's packet when this piece closes it, else null.
	func step():
		var t0: int = Time.get_ticks_usec()
		var i: int = next
		next += 1
		var sink: int = burn(iters)
		var spacing: float = R * sqrt(PI / float(count))
		var r: float = R * sqrt((float(i) + 0.5) / float(count))
		var a: float = float(i) * 2.39996323
		var x: float = cx + r * cos(a)
		var z: float = cz + r * sin(a)
		var y: float = 0.0
		for c in centres:
			var d2: float = (x - c.x) * (x - c.x) + (z - c.y) * (z - c.y)
			if d2 < R * R:
				y -= R * DEEP * (1.0 - d2 / (R * R))
		var tall: float = spacing * (0.25 + 0.35 * rnd(i, 1))
		var turn: Basis = Basis(Vector3(1, 0, 0), (rnd(i, 2) - 0.5) * 0.7) * Basis(Vector3(0, 0, 1), (rnd(i, 3) - 0.5) * 0.7)
		var bx: Vector3 = turn.x
		var by: Vector3 = turn.y * tall
		var bz: Vector3 = turn.z
		var o := Vector3(x, y + tall * 0.6, z)
		var tone: float = 0.75 + 0.3 * rnd(i, 4) + (0.000001 if sink == 0 else 0.0)
		var top := Color(0.55 * tone, 0.5 * tone, 0.42 * tone)
		var side := Color(top.r * 0.6, top.g * 0.6, top.b * 0.6)
		var verts := PackedVector3Array()
		var cols := PackedColorArray()
		var radii := PackedFloat32Array()
		verts.resize(VERTS)
		cols.resize(VERTS)
		radii.resize(RIM)
		verts[0] = o
		cols[0] = top
		var reach: float = 0.0
		for k in RIM:
			var w: float = spacing * 0.6 * (0.7 + 0.6 * rnd(i, 10 + k))
			radii[k] = w
			reach = maxf(reach, w)
			var ang: float = TAU * float(k) / float(RIM)
			var up: Vector3 = o + bx * (cos(ang) * w) + bz * (sin(ang) * w)
			verts[1 + k] = up
			cols[1 + k] = top
			verts[13 + k] = up
			cols[13 + k] = side
			verts[25 + k] = up - by
			cols[25 + k] = side
		var inst := PackedFloat32Array([bx.x, by.x, bz.x, o.x, bx.y, by.y, bz.y, o.y, bx.z, by.z, bz.z, o.z, top.r, top.g, top.b, 1.0])
		held.append([x, z, reach, verts, cols, inst, radii])
		var done: bool = next >= count
		var out = null
		if done or ring_of(next) != ring_of(i):
			out = {"job": self, "pieces": held, "last": done}
			held = []
		spent_us += Time.get_ticks_usec() - t0
		return out


class Crater:
	var x: float
	var z: float
	var rings: Array = []
	var nodes: Array = []       # arm a: a mesh a ring
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var buf := PackedFloat32Array()
	var rad := PackedFloat32Array()
	var mesh: ArrayMesh         # arm c
	var node: MeshInstance3D
	var mm: MultiMesh           # arm b
	var mmi: MultiMeshInstance3D
	var tex: ImageTexture
	var img: Image
	var bowl: MeshInstance3D
	var cuts: Array = []        # later craters' middles: nothing of this one's is shown inside them
	var blown := false
	var blow_frame := -1
	var last_frame := -1
	var worst := -1.0e9


var _pieces := 700
var _rings := 12
var _piece_us := 80.0
var _blows := 8
var _sets := 4
var _gap := 75
var _out := ""

var _idx := PackedInt32Array()
var _flat: ShaderMaterial
var _inst_shader: Shader
var _template: ArrayMesh
var _iters := 0

var _thread := Thread.new()
var _sem := Semaphore.new()
var _mx := Mutex.new()
var _queue: Array = []          # jobs for the thread
var _done: Array = []           # ring packets waiting to be handed over
var _quit := false
var _slices: Array = []         # jobs for the main thread

var _craters: Array = []
var _fighters: Array = []
var _scene := 1
var _arm_i := 0
var _set_i := 0
var _phase := "warm"
var _n := 0                     # frames in this phase
var _frame := 0
var _t0 := 0
var _work := 0.0
var _gpu := 0.0
var _draws := 0
var _open: Array = []           # craters whose window the last frame was in
var _was_still := false
var _was_run := false
var _run: Dictionary = {}
var _results: Array = []


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pieces="):
			_pieces = int(a.substr(9))
		elif a.begins_with("--rings="):
			_rings = int(a.substr(8))
		elif a.begins_with("--piece-us="):
			_piece_us = float(a.substr(11))
		elif a.begins_with("--blows="):
			_blows = int(a.substr(8))
		elif a.begins_with("--sets="):
			_sets = int(a.substr(7))
		elif a.begins_with("--gap="):
			_gap = int(a.substr(6))
		elif a.begins_with("--out="):
			_out = a.substr(6)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 60                      # a frame is a game frame: "1 ms a frame" and "frames to the last ring" mean what they say
	get_window().size = Vector2i(1280, 720)
	RenderingServer.set_default_clear_color(Color(0.35, 0.55, 0.8))
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	RenderingServer.frame_post_draw.connect(_drawn)
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 1700, 2500)
	cam.look_at(Vector3(0, -100, 0))
	cam.fov = 55.0
	cam.near = 10.0
	cam.far = 20000.0
	cam.current = true
	var flat := Shader.new()
	flat.code = "shader_type spatial;\nrender_mode unshaded, cull_disabled;\nvoid fragment() { ALBEDO = COLOR.rgb; }\n"
	_flat = ShaderMaterial.new()
	_flat.shader = flat
	_inst_shader = Shader.new()
	_inst_shader.code = "shader_type spatial;\nrender_mode unshaded, cull_disabled;\nuniform sampler2D radii : filter_nearest;\nvoid vertex() {\n\tif (UV.x >= 0.0) { VERTEX.xz *= texelFetch(radii, ivec2(int(UV.x + 0.5), INSTANCE_ID), 0).r; }\n}\nvoid fragment() { ALBEDO = COLOR.rgb; }\n"
	_build_index()
	_build_template()
	_thread.start(_work_loop)
	_scene = 1
	_make_craters("b-thread")


func _build_index() -> void:
	_idx.resize(_pieces * INDICES)
	var n := 0
	for p in _pieces:
		var o: int = p * VERTS
		for k in RIM:
			var j: int = (k + 1) % RIM
			for q in [0, 1 + k, 1 + j, 13 + k, 25 + k, 13 + j, 13 + j, 25 + k, 25 + j]:
				_idx[n] = o + q
				n += 1


## The multimesh's one shape: rims at a radius of 1 (the shader gives each instance its own), the top at 0 and the foot at -1. UV.x: the rim place, or -1 for the middle.
func _build_template() -> void:
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	v.resize(VERTS)
	c.resize(VERTS)
	uv.resize(VERTS)
	v[0] = Vector3.ZERO
	c[0] = Color.WHITE
	uv[0] = Vector2(-1, 0)
	for k in RIM:
		var ang: float = TAU * float(k) / float(RIM)
		var p := Vector3(cos(ang), 0, sin(ang))
		for at in [1 + k, 13 + k, 25 + k]:
			v[at] = p - Vector3(0, 1, 0) if at >= 25 else p
			c[at] = Color.WHITE if at < 13 else Color(0.6, 0.6, 0.6)
			uv[at] = Vector2(k, 0)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = _idx.slice(0, INDICES)
	_template = ArrayMesh.new()
	_template.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)


func _bowl_mesh(at: Vector2) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var around := 48
	var out := 12
	for j in out:
		for k in around:
			for q in [[j, k], [j + 1, k], [j + 1, k + 1], [j, k], [j + 1, k + 1], [j, k + 1]]:
				var rr: float = R * float(q[0]) / float(out)
				var ang: float = TAU * float(q[1]) / float(around)
				var y: float = -R * DEEP * (1.0 - (rr * rr) / (R * R))
				st.set_color(Color(0.36, 0.28, 0.2).lightened(0.1 * float(j % 2)))
				st.add_vertex(Vector3(at.x + rr * cos(ang), y, at.y + rr * sin(ang)))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _flat
	mi.visible = false
	add_child(mi)
	return mi


## The craters of one set, with everything that can be made ahead made ahead (the game would pool them).
func _make_craters(arm: String) -> void:
	_free_craters()
	for i in _scene:
		var cr := Crater.new()
		cr.x = SPOTS[i].x * R
		cr.z = SPOTS[i].y * R
		cr.bowl = _bowl_mesh(Vector2(cr.x, cr.z))
		if arm.begins_with("b-"):
			cr.mm = MultiMesh.new()
			cr.mm.transform_format = MultiMesh.TRANSFORM_3D
			cr.mm.use_colors = true
			cr.mm.mesh = _template
			cr.mm.instance_count = _pieces
			cr.mm.visible_instance_count = 0
			var zero := PackedFloat32Array()
			zero.resize(_pieces * RIM)
			cr.img = Image.create_from_data(RIM, _pieces, false, Image.FORMAT_RF, zero.to_byte_array())
			cr.tex = ImageTexture.create_from_image(cr.img)
			var mat := ShaderMaterial.new()
			mat.shader = _inst_shader
			mat.set_shader_parameter("radii", cr.tex)
			cr.mmi = MultiMeshInstance3D.new()
			cr.mmi.multimesh = cr.mm
			cr.mmi.material_override = mat
			cr.mmi.custom_aabb = AABB(Vector3(-3.0 * R, -2.0 * R, -3.0 * R), Vector3(6.0 * R, 4.0 * R, 6.0 * R))
			add_child(cr.mmi)
		elif arm.begins_with("c-"):
			cr.mesh = ArrayMesh.new()
			cr.node = MeshInstance3D.new()
			cr.node.mesh = cr.mesh
			cr.node.material_override = _flat
			add_child(cr.node)
		_craters.append(cr)


func _free_craters() -> void:
	for cr in _craters:
		for n in cr.nodes:
			if n != null:
				n.queue_free()
		for n in [cr.node, cr.mmi, cr.bowl]:
			if n != null:
				n.queue_free()
	_craters = []


func _surface(mesh: ArrayMesh, v: PackedVector3Array, c: PackedColorArray) -> void:
	mesh.clear_surfaces()
	if v.is_empty():
		return
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_COLOR] = c
	@warning_ignore("integer_division")
	arr[Mesh.ARRAY_INDEX] = _idx.slice(0, v.size() / VERTS * INDICES)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)


func _ring_mesh(mesh: ArrayMesh, pieces: Array) -> void:
	var v := PackedVector3Array()
	var c := PackedColorArray()
	for p in pieces:
		v.append_array(p[3])
		c.append_array(p[4])
	_surface(mesh, v, c)


func _upload_b(cr: Crater) -> void:
	var full: PackedFloat32Array = cr.buf.duplicate()
	full.resize(_pieces * 16)
	cr.mm.buffer = full
	var rad: PackedFloat32Array = cr.rad.duplicate()
	rad.resize(_pieces * RIM)
	cr.img.set_data(RIM, _pieces, false, Image.FORMAT_RF, rad.to_byte_array())
	cr.tex.update(cr.img)
	@warning_ignore("integer_division")
	cr.mm.visible_instance_count = cr.buf.size() / 16


## A ring arrives.
func _hand(cr: Crater, arm: String, pieces: Array) -> void:
	cr.rings.append(pieces)
	if arm.begins_with("a-"):
		var mi: MeshInstance3D = null
		if not pieces.is_empty():
			var mesh := ArrayMesh.new()
			_ring_mesh(mesh, pieces)
			mi = MeshInstance3D.new()
			mi.mesh = mesh
			mi.material_override = _flat
			add_child(mi)
		cr.nodes.append(mi)
	elif arm.begins_with("b-"):
		for p in pieces:
			cr.buf.append_array(p[5])
			cr.rad.append_array(p[6])
		_upload_b(cr)
	else:
		for p in pieces:
			cr.v.append_array(p[3])
			cr.c.append_array(p[4])
		_surface(cr.mesh, cr.v, cr.c)


## A later blow takes what it reaches, on its own frame: what each way must redo is part of what is being compared.
func _drop(cr: Crater, arm: String, at: Vector2) -> void:
	var any := false
	for k in cr.rings.size():
		var kept: Array = cr.rings[k].filter(func(p) -> bool: return Vector2(p[0], p[1]).distance_to(at) >= R)
		if kept.size() == cr.rings[k].size():
			continue
		any = true
		cr.rings[k] = kept
		if arm.begins_with("a-") and cr.nodes[k] != null:
			_ring_mesh(cr.nodes[k].mesh, kept)
	if not any or arm.begins_with("a-"):
		return
	if arm.begins_with("b-"):
		cr.buf = PackedFloat32Array()
		cr.rad = PackedFloat32Array()
		for ring in cr.rings:
			for p in ring:
				cr.buf.append_array(p[5])
				cr.rad.append_array(p[6])
		_upload_b(cr)
	else:
		cr.v = PackedVector3Array()
		cr.c = PackedColorArray()
		for ring in cr.rings:
			for p in ring:
				cr.v.append_array(p[3])
				cr.c.append_array(p[4])
		_surface(cr.mesh, cr.v, cr.c)


func _work_loop() -> void:
	while true:
		_sem.wait()
		var job = null
		_mx.lock()
		var stop: bool = _quit
		if not _queue.is_empty():
			job = _queue.pop_front()
		_mx.unlock()
		if stop:
			return
		if job == null:
			continue
		while not job.finished():
			var packet = job.step()
			if packet != null:
				_mx.lock()
				_done.append(packet)
				_mx.unlock()


func _blow(i: int, arm: String) -> void:
	var cr: Crater = _craters[i]
	cr.blown = true
	cr.blow_frame = _frame
	cr.bowl.visible = true
	var at := Vector2(cr.x, cr.z)
	if arm == "bowl":
		cr.last_frame = _frame
		return
	var centres := PackedVector2Array()
	for j in i + 1:
		centres.append(Vector2(_craters[j].x, _craters[j].z))
	for j in i:
		_craters[j].cuts.append(at)
		_drop(_craters[j], arm, at)
	var job := Job.new()
	job.crater = cr
	job.centres = centres
	job.cx = cr.x
	job.cz = cr.z
	job.count = _pieces
	job.rings = _rings
	job.iters = _iters
	_run["jobs"].append(job)
	if arm.ends_with("thread"):
		_mx.lock()
		_queue.append(job)
		_mx.unlock()
		_sem.post()
	else:
		_slices.append(job)


## At most one finished ring a frame.
func _deliver(arm: String) -> void:
	var packet = null
	_mx.lock()
	if not _done.is_empty():
		packet = _done.pop_front()
	_mx.unlock()
	if packet == null:
		return
	var cr: Crater = packet["job"].crater
	var pieces: Array = packet["pieces"]
	for at in cr.cuts:
		pieces = pieces.filter(func(p) -> bool: return Vector2(p[0], p[1]).distance_to(at) >= R)
	_hand(cr, arm, pieces)
	if packet["last"]:
		cr.last_frame = _frame


func _drawn() -> void:
	_work = float(Time.get_ticks_usec() - _t0) / 1000.0
	_gpu = RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	_draws = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)


## What the frame just drawn counts toward.
func _record() -> void:
	if not _was_run:
		return
	_run["all"].append(_work)
	for cr in _open:
		cr.worst = maxf(cr.worst, _work)
	if _was_still:
		_run["still"].append(_work)
		_run["gpu"].append(_gpu)
		_run["draws"] = maxi(_run["draws"], _draws)


func _process(_delta: float) -> void:
	_record()
	_t0 = Time.get_ticks_usec()
	_frame += 1
	_n += 1
	_was_run = false
	_was_still = false
	_open = []
	var arm: String = ARMS[_arm_i]
	for i in _fighters.size():
		var phase: float = float(_frame) * 0.03 + float(i) * TAU / 12.0
		_fighters[i].position = Vector3(cos(phase) * R * 0.8, 120.0, sin(phase) * R * 0.8)

	if _phase == "warm":
		_warm()
		return
	if _phase == "clear":
		if _n >= 10:
			_phase = "blows"
			_n = 0
		return

	_was_run = true
	if _phase == "blows":
		var blown := 0
		for cr in _craters:
			blown += 1 if cr.blown else 0
		if blown < _scene and (_n - 1) % _gap == 0:
			_blow(blown, arm)
			blown += 1
		if not _slices.is_empty():
			var s: int = Time.get_ticks_usec()
			while not _slices.is_empty() and Time.get_ticks_usec() - s < SLICE_US:
				var packet = _slices[0].step()
				if packet != null:
					_done.append(packet)
				if _slices[0].finished():
					_slices.pop_front()
		_deliver(arm)
		var whole: bool = blown == _scene
		for cr in _craters:
			if cr.blown:
				if cr.last_frame < 0 or _frame <= cr.last_frame + 2:
					_open.append(cr)
				if cr.last_frame < 0:
					whole = false
		if whole and _open.is_empty():
			_phase = "still"
			_n = 0
		elif _n > 1800:
			_report_line("ABORTED in %s, scene %d: the rings never all arrived" % [arm, _scene])
			_finish()
	elif _phase == "still":
		_was_still = _n > 10
		if _n >= 40:
			_end_set(arm)
			_was_run = false          # this frame made the next set's things: not counted
			_was_still = false


func _warm() -> void:
	# every shader drawn once before anything is timed
	if _n == 5:
		_run = {"jobs": []}
		var cr: Crater = _craters[0]
		cr.bowl.visible = true
		var job := Job.new()
		job.centres = PackedVector2Array([Vector2.ZERO])
		job.count = 40
		job.rings = 1
		var packet = null
		while packet == null:
			packet = job.step()
		_hand(cr, "b-", packet["pieces"])
		_hand(cr, "a-", packet["pieces"])
	if _n == 90:
		var t: int = Time.get_ticks_usec()
		Job.burn(1000000)
		var per_us: float = 1000000.0 / float(maxi(Time.get_ticks_usec() - t, 1))
		_iters = int(_piece_us * per_us)
		_start_run()


func _start_run() -> void:
	var arm: String = ARMS[_arm_i]
	_run = {"all": [], "still": [], "gpu": [], "draws": 0, "worst": [], "last": [], "jobs": []}
	_set_i = 0
	if _scene == 4 and _fighters.is_empty():
		for i in 12:
			var body := Node3D.new()
			for part in [[Vector3(40, 60, 30), 0.0], [Vector3(26, 26, 26), 45.0], [Vector3(34, 50, 26), -55.0]]:
				var box := BoxMesh.new()
				box.size = part[0]
				var mi := MeshInstance3D.new()
				mi.mesh = box
				mi.position.y = part[1]
				body.add_child(mi)
			add_child(body)
			_fighters.append(body)
	_make_craters(arm)
	_phase = "clear"
	_n = 0


func _end_set(arm: String) -> void:
	for cr in _craters:
		if arm != "bowl":
			_run["worst"].append(cr.worst)
			_run["last"].append(cr.last_frame - cr.blow_frame)
	_set_i += 1
	var sets: int = _blows if _scene == 1 else _sets
	if _set_i < sets:
		_make_craters(arm)
		_phase = "clear"
		_n = 0
		return
	var us := 0
	var made := 0
	for job in _run["jobs"]:
		us += job.spent_us
		made += job.next
	_run["arm"] = arm
	_run["scene"] = _scene
	_run["piece_us"] = float(us) / float(maxi(made, 1))
	_results.append(_run)
	_print_run(_run)
	_arm_i += 1
	if _arm_i >= ARMS.size():
		_arm_i = 0
		if _scene == 1:
			_scene = 4
		else:
			_verdict()
			_finish()
			return
	_start_run()


static func _median(a: Array) -> float:
	if a.is_empty():
		return 0.0
	var s: Array = a.duplicate()
	s.sort()
	@warning_ignore("integer_division")
	return float(s[s.size() / 2])


var _lines: PackedStringArray = []


func _report_line(line: String) -> void:
	print(line)
	_lines.append(line)
	_save()                  # as it goes: a run cut short keeps what it had


func _save() -> void:
	if _out == "":
		return
	var f := FileAccess.open(_out, FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(_lines) + "\n")
		f.close()


func _bowl_of(scene: int) -> Dictionary:
	for r in _results:
		if r["scene"] == scene and r["arm"] == "bowl":
			return r
	return {}


## The numbers ../README.md sets, before any result: over 2 / 20 / 0.5 is over budget, over 4 / 30 / 1.5 kills.
func _judge(run: Dictionary) -> Dictionary:
	var base: Dictionary = _bowl_of(run["scene"])
	var all: float = _median(base["all"])
	var out := {
		"worst": _median(run["worst"]) - all,
		"worst_max": (float(run["worst"].max()) - all) if not run["worst"].is_empty() else 0.0,
		"last": _median(run["last"]),
		"last_max": float(run["last"].max()) if not run["last"].is_empty() else 0.0,
		"still": _median(run["still"]) - _median(base["still"]),
		"gpu": _median(run["gpu"]) - _median(base["gpu"]),
		"draws": run["draws"] - base["draws"],
	}
	var resting: float = out["still"] + out["gpu"]
	if out["worst"] > 4.0 or out["last"] > 30.0 or resting > 1.5:
		out["word"] = "KILLS"
	elif out["worst"] > 2.0 or out["last"] > 20.0 or resting > 0.5:
		out["word"] = "over budget"
	else:
		out["word"] = "fits"
	return out


func _print_run(run: Dictionary) -> void:
	if run["arm"] == "bowl":
		_report_line("scene %d  bowl alone: frame %.2f ms (median), at rest %.2f ms + card %.2f ms, %d draw calls" % [run["scene"], _median(run["all"]), _median(run["still"]), _median(run["gpu"]), run["draws"]])
		return
	var j: Dictionary = _judge(run)
	_report_line("scene %d  %-8s worst frame +%.2f ms (max +%.2f) | last ring %d frames (max %d) | at rest +%.2f ms, card +%.2f ms | +%d draw calls | piece %.0f us | %s" % [run["scene"], run["arm"], j["worst"], j["worst_max"], int(j["last"]), int(j["last_max"]), j["still"], j["gpu"], j["draws"], run["piece_us"], j["word"]])


func _verdict() -> void:
	var alive: Array = []
	for r in _results:
		if r["scene"] == 4 and r["arm"] != "bowl" and _judge(r)["word"] != "KILLS":
			alive.append(r["arm"])
	_report_line("PLAN %s: %d pieces a crater, %d rings, window %dx%d" % ["ALIVE by " + ", ".join(alive) if not alive.is_empty() else "DEAD (no way of handing over survives four craters)", _pieces, _rings, get_window().size.x, get_window().size.y])


func _finish() -> void:
	set_process(false)
	_mx.lock()
	_quit = true
	_mx.unlock()
	_sem.post()
	_thread.wait_to_finish()
	get_tree().quit()
