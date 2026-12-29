class_name VfxCollapseView
extends MultiMeshInstance3D
## One pane's drawing of collapse.gd: facade chunks and the base dust, all solid. One MultiMesh of quads with the transformation's shader (a disc and a hard wedge, unshaded, bent with the globe): no light,
## no fade and no blend. A chunk is a slab in the building's own tone with a darker strip across it (a row of windows); a puff is two discs, a shadow one and a lit one up and to the left, so a bank of them
## reads as cel dust. Reads only; a child of the layer (vfx_layer.gd).

const CAP := 1024
const STRIDE := 20
const SHAPE_DISC := 1.0
const SHAPE_SLAB := 6.0
const SHAPE_SIDED := 7.0                  # a slab with two sides turned from the light (wall_pieces)
const LIGHT := Vector2(-0.5, 0.8660254)   # where the light falls from: up and to the left, as on the chunks and the dust

var count: int = 0
var chunks_drawn: int = 0
var dust_drawn: int = 0
var _buf := PackedFloat32Array()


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
	mm.custom_aabb = AABB(Vector3(-40000.0, -12000.0, -4000.0), Vector3(80000.0, 40000.0, 8000.0))
	multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = preload("res://render/vfx/shaders/transform.gdshader")
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_buf.resize(CAP * STRIDE)


func clear() -> void:
	count = 0
	multimesh.visible_instance_count = 0


func update(hub: VfxHub, cam_x: float, half_w: float) -> void:
	chunks_drawn = 0
	dust_drawn = 0
	var col: VfxCollapse = hub.collapse
	var n: int = 0
	var dark: float = VfxCollapse.p("chunk", "dark")
	var sided: bool = VfxCollapse.wall_pieces_on()   # wall_pieces: a slab has a face the light falls on and two sides turned from it, so it reads against its own wall
	var lift: float = VfxCollapse.p("wall_pieces", "slab_lit") / VfxCollapse.p("wall_pieces", "face_k")
	var keep: float = VfxCollapse.p("wall_pieces", "slab_shade") / VfxCollapse.p("wall_pieces", "slab_lit")
	var edge: float = VfxCollapse.p("wall_pieces", "slab_edge")
	for c: VfxCollapse.Chunk in col.chunks:
		var dx: float = SimWrap.sdx(cam_x, c.x)
		if absf(dx) > half_w + 400.0 or n + 2 > CAP:
			continue
		var dir := Vector2(cos(c.rot), sin(c.rot))
		var row := Vector2(-dir.y, dir.x)
		var face: Color = c.col
		if sided:
			face = Color(c.col.r * lift, c.col.g * lift, c.col.b * lift)
			# The band's share of the length and of the height (the same width in the world), signed by the end and the side that are turned from the light.
			var end: float = edge * c.sy / maxf(c.sx, 1.0) * (1.0 if dir.dot(LIGHT) < 0.0 else -1.0)
			var side: float = edge * (1.0 if row.dot(LIGHT) >= 0.0 else -1.0)
			n = _put(n, Vector2(dx, c.y), dir, c.sx, c.sy, c.z, face, end, side, SHAPE_SIDED, keep)
		else:
			n = _put(n, Vector2(dx, c.y), dir, c.sx, c.sy, c.z, face, 1.0, 1.0, SHAPE_SLAB)
		n = _put(n, Vector2(dx, c.y) + row * (c.sy * 0.12), dir, c.sx * 0.72, c.sy * 0.26, c.z + 0.5, face.darkened(dark), 1.0, 1.0, SHAPE_SLAB)
		chunks_drawn += 1
	for d: VfxCollapse.Puff in col.dust:
		var dx2: float = SimWrap.sdx(cam_x, d.x)
		if absf(dx2) > half_w + 800.0 or n + 2 > CAP:
			continue
		var r: float = VfxCollapse.radius(d)
		if r < 1.0:
			continue
		var tall: float = VfxCollapse.p("dust", "flat")       # wider than tall: a bank rolling along the ground, not a ball
		var c2 := Vector2(dx2, d.y + r * tall * (0.6 + d.lift))
		var shadow: Color = VfxPalette.dust(d.biome, "shadow")
		var mid: Color = VfxPalette.dust(d.biome, "mid")
		shadow.a = 1.0
		mid.a = 1.0
		n = _put(n, c2, Vector2(1.0, 0.0), 2.0 * r, 2.0 * r * tall, d.z, shadow, 1.0, 0.0, SHAPE_DISC)
		n = _put(n, c2 + Vector2(-0.12, 0.2 * tall) * r, Vector2(1.0, 0.0), 1.55 * r, 1.55 * r * tall, d.z + 0.5, mid, 1.0, 0.0, SHAPE_DISC)
		dust_drawn += 1
	count = n
	multimesh.visible_instance_count = n
	if n > 0:
		multimesh.buffer = _buf


func _put(n: int, c: Vector2, dir: Vector2, l: float, w: float, z: float, col: Color, cx: float, cy: float, shape: float, cw: float = 0.0) -> int:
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
	_buf[o + 15] = 1.0
	_buf[o + 16] = cx
	_buf[o + 17] = cy
	_buf[o + 18] = shape
	_buf[o + 19] = cw
	return n + 1
