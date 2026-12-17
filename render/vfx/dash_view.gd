class_name VfxDashView
extends MultiMeshInstance3D
## One pane's drawing of dash.gd: the solid copies of the body's pose, the tracer and the incoming blow's tracer. One MultiMesh of quads with the transformation's shader (a disc and a hard
## tapered wedge); no light, no fade and no blend between pieces: everything is opaque, stands behind the fighter's depth and goes in a single step. A copy is the body's own ten capsules as
## the pane drew them at that moment (AnimCapsules), so it is the pose he really had. Reads only. Made as a child of the layer (vfx_layer.gd), which updates it after the pane has placed its
## fighters. It does not follow the picture's quality level: it shows at the lowest too.

const CAP := 420
const STRIDE := 20
const SHAPE_DISC_FULL := 1.0      # the ring shape with its thickness the whole radius
const SHAPE_WEDGE := 6.0

var count: int = 0                # instances drawn last frame (the tests)
var copies_drawn: int = 0         # copies drawn last frame
var tracers_drawn: int = 0
var threats_drawn: int = 0
var source: Callable = Callable()  # tests set this: Callable(slot) -> an object with anchor, seg and rad, or null; unset it reads the pane's drawn body
var kept: Dictionary = {}         # leg id -> {"wait": snapshot, mark index: snapshot}
var _buf := PackedFloat32Array()
var _caps: Array = []             # AnimCapsules.Caps per player slot
var _pane = null


func _init() -> void:
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = q
	mm.instance_count = CAP
	mm.visible_instance_count = 0
	mm.custom_aabb = AABB(Vector3(-40000.0, -12000.0, -2000.0), Vector3(80000.0, 40000.0, 4000.0))
	multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = preload("res://render/vfx/shaders/transform.gdshader")
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_buf.resize(CAP * STRIDE)


func clear() -> void:
	kept.clear()
	count = 0
	multimesh.visible_instance_count = 0


## a: the frame's interpolation between the last two ticks. host: anything with .S and fighter_x / fighter_pose / fighter_z. pane: the PaneWorld, for the drawn body (null in the tests).
func update(hub: VfxHub, host, a: float, cam_x: float, zoom: float, half_w: float, pane = null) -> void:
	copies_drawn = 0
	tracers_drawn = 0
	threats_drawn = 0
	_pane = pane
	var dash: VfxDash = hub.dash
	if dash.legs.is_empty():
		kept.clear()
		count = 0
		multimesh.visible_instance_count = 0
		return
	var S: SimState = host.S
	var n: int = 0
	var minpx: float = 1.0 / maxf(zoom, 1e-6)
	var live: Dictionary = {}
	for l: VfxDash.Leg in dash.legs:
		live[l.id] = true
		if l.path.is_empty() or (absf(SimWrap.sdx(cam_x, l.path[l.path.size() - 1].x)) > half_w + 2000.0 and absf(SimWrap.sdx(cam_x, l.path[0].x)) > half_w + 2000.0):
			continue
		if l.kind == "threat":
			n = _threat(n, S, dash, l, cam_x, minpx)
			continue
		if dash.copies_on:
			n = _copies(n, S, host, dash, l, a, cam_x)
		n = _tracer(n, S, hub, dash, l, host, a, cam_x, minpx)
	for id in kept.keys():
		if not live.has(id):
			kept.erase(id)
	count = n
	multimesh.visible_instance_count = n
	if n > 0:
		multimesh.buffer = _buf


## The body of a slot as this pane draws it now, held relative to its fighter's place so it can be set down anywhere; {} when there is no body to read.
func _snapshot(host, slot: int, a: float, cam_x: float) -> Dictionary:
	var c = null
	if source.is_valid():
		c = source.call(slot)
	elif _pane != null:
		while _caps.size() <= slot:
			_caps.append(AnimCapsules.Caps.new())
		if AnimCapsules.read_slot(_pane, slot, _caps[slot]):
			c = _caps[slot]
	if c == null:
		return {}
	var here := Vector3(SimWrap.sdx(cam_x, host.fighter_x(slot, a)), host.fighter_pose(slot, a).y, host.fighter_z(slot, a))
	return {"seg": (c.seg as PackedVector4Array).duplicate(), "rad": (c.rad as PackedFloat32Array).duplicate(), "off": (c.anchor as Vector3) - here}


func _copies(n: int, S: SimState, host, dash: VfxDash, l: VfxDash.Leg, a: float, cam_x: float) -> int:
	if not kept.has(l.id):
		kept[l.id] = {}
	var k: Dictionary = kept[l.id]
	if l.state == "wait":
		var w: Dictionary = _snapshot(host, l.slot, a, cam_x)
		if not w.is_empty():
			k["wait"] = w
		return n
	var up: PackedInt32Array = dash.copies_up(l)
	if up.is_empty():
		return n
	var m: PackedFloat32Array = VfxDash.marks(l.plan)
	var lane: Color = VfxPress.lane_of(S, l.slot)
	for i in up:
		if not k.has(i):
			var s: Dictionary = k["wait"] if (i == 0 and k.has("wait")) else _snapshot(host, l.slot, a, cam_x)
			if s.is_empty():
				continue
			var c2: Dictionary = s.duplicate()
			c2["at"] = VfxDash.point_at(l, m[i])
			k[i] = c2
		var snap: Dictionary = k[i]
		var at: Vector3 = snap["at"]
		var base: Vector3 = Vector3(SimWrap.sdx(cam_x, SimWrap.wrap(at.x)), at.y, at.z) + (snap["off"] as Vector3)
		var col: Color = lane.darkened(VfxDash.p("copy_dark") + VfxDash.p("older_dark") * float(maxi(m.size() - 1 - i, 0)))
		col.a = 1.0
		var z: float = base.z - VfxDash.p("keep_back") - 0.4 * float(m.size() - 1 - i)
		var seg: PackedVector4Array = snap["seg"]
		var rad: PackedFloat32Array = snap["rad"]
		for j in range(seg.size()):
			var pa := Vector2(base.x + seg[j].x, base.y + seg[j].y)
			var pb := Vector2(base.x + seg[j].z, base.y + seg[j].w)
			var r: float = rad[j]
			n = _disc(n, pa, r, z, col)
			n = _disc(n, pb, r, z, col)
			n = _wedge(n, pa, pb, 2.0 * r, 2.0 * r, z, col)
		copies_drawn += 1
	return n


func _tracer(n: int, S: SimState, hub: VfxHub, dash: VfxDash, l: VfxDash.Leg, host, a: float, cam_x: float, minpx: float) -> int:
	var span: PackedFloat32Array = dash.tracer_span(l, hub.reduced_motion)
	if span.is_empty():
		return n
	var t0: float = span[0]
	var t1: float = span[1]
	if t1 - t0 < 1.0:
		return n
	var cuts := PackedFloat32Array([t0])
	for d in l.run:
		if d > t0 and d < t1:
			cuts.append(d)
	cuts.append(t1)
	var lane: Color = VfxPress.lane_of(S, l.slot)
	lane.a = 1.0
	var core: Color = lane.lightened(VfxDash.p("tracer_lighten"))
	var wide: float = maxf(VfxDash.p("tracer_w"), minpx * 3.0)
	var thin: float = maxf(VfxDash.p("tracer_tail_w"), minpx)
	var rise: float = VfxDash.p("tracer_y")
	var x0: float = l.path[0].x
	var shift: float = SimWrap.sdx(cam_x, x0) - x0      # from the path's unwrapped x to this view's
	var prev := Vector2.ZERO
	var pw: float = 0.0
	var pz: float = 0.0
	for i in range(cuts.size()):
		var q: Vector3 = VfxDash.point_at(l, cuts[i])
		var at := Vector2(q.x + shift, q.y + rise)
		var w: float = lerpf(thin, wide, clampf((cuts[i] - t0) / (t1 - t0), 0.0, 1.0))
		var z: float = q.z - VfxDash.p("keep_back") + 2.0
		if i > 0:
			n = _wedge(n, prev, at, pw, w, pz, lane)
			n = _wedge(n, prev, at, pw * VfxDash.p("tracer_core"), w * VfxDash.p("tracer_core"), pz + 0.3, core)
		prev = at
		pw = w
		pz = z
	tracers_drawn += 1
	return n


func _threat(n: int, S: SimState, dash: VfxDash, l: VfxDash.Leg, cam_x: float, minpx: float) -> int:
	if not dash.threat_on or l.f == null or l.at_slot < 0 or l.at_slot >= S.fighters.size():
		return n
	var ends: Array = dash.threat_ends(S, l)
	var head: Vector3 = ends[1]
	var tail: Vector3 = ends[0]
	var hx: float = SimWrap.sdx(cam_x, SimWrap.wrap(head.x))
	var rise: float = VfxDash.p("threat_y")
	var ph := Vector2(hx, head.y + rise)
	var pt := Vector2(hx + (tail.x - head.x), tail.y + rise)
	var col: Color = RenderLook.col(String(l.f.aura))
	col.a = 1.0
	var z: float = head.z - VfxDash.p("keep_back")
	var w: float = maxf(VfxDash.p("threat_w"), minpx * 3.0)
	var w0: float = maxf(VfxDash.p("threat_tail_w"), minpx)
	n = _wedge(n, pt, ph, w0, w, z, col)
	n = _wedge(n, pt, ph, w0 * VfxDash.p("tracer_core"), w * VfxDash.p("tracer_core"), z + 0.3, col.lightened(VfxDash.p("tracer_lighten")))
	threats_drawn += 1
	return n


func _disc(n: int, c: Vector2, r: float, z: float, col: Color) -> int:
	return _put(n, c, Vector2(1.0, 0.0), 2.0 * r, 2.0 * r, z, col, 1.0, 0.0, SHAPE_DISC_FULL)


## A hard wedge from a to b, w0 wide at a and w1 at b.
func _wedge(n: int, a: Vector2, b: Vector2, w0: float, w1: float, z: float, col: Color) -> int:
	var d: Vector2 = b - a
	var ln: float = d.length()
	if ln < 0.01:
		return n
	var w: float = maxf(maxf(w0, w1), 0.01)
	return _put(n, (a + b) * 0.5, d / ln, ln, w, z, col, w1 / w, w0 / w, SHAPE_WEDGE)


func _put(n: int, c: Vector2, dir: Vector2, l: float, w: float, z: float, col: Color, cx: float, cy: float, shape: float) -> int:
	if n >= CAP:
		return n
	var o: int = n * STRIDE
	_buf[o] = dir.x * l
	_buf[o + 1] = -dir.y * w
	_buf[o + 2] = 0.0
	_buf[o + 3] = c.x
	_buf[o + 4] = dir.y * l
	_buf[o + 5] = dir.x * w
	_buf[o + 6] = 0.0
	_buf[o + 7] = c.y
	_buf[o + 8] = 0.0
	_buf[o + 9] = 0.0
	_buf[o + 10] = 1.0
	_buf[o + 11] = z
	_buf[o + 12] = col.r
	_buf[o + 13] = col.g
	_buf[o + 14] = col.b
	_buf[o + 15] = col.a
	_buf[o + 16] = cx
	_buf[o + 17] = cy
	_buf[o + 18] = shape
	_buf[o + 19] = 0.0
	return n + 1
