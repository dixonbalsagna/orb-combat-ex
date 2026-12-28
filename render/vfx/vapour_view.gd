class_name VfxVapourView
extends MultiMeshInstance3D
## Draws the dust and steam (vapour.gd) for one pane: one MultiMesh, one draw call, however many puffs there are. Dust first, then
## steam, each oldest first. Reads only.

const STRIDE := 20

var count: int = 0
var _buf := PackedFloat32Array()
var _cap: int = 0


func _ready() -> void:
	_cap = int(VfxVapour.cfg()["dust"]["cap"]) + int(VfxVapour.cfg()["steam"]["cap"])
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = q
	mm.instance_count = _cap
	mm.visible_instance_count = 0
	mm.custom_aabb = AABB(Vector3(-40000.0, -12000.0, -1200.0), Vector3(80000.0, 60000.0, 2400.0))
	multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = preload("res://render/vfx/shaders/vapour.gdshader")
	m.render_priority = 1          # behind the thrown pieces and the chunks
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_buf.resize(_cap * STRIDE)


func clear() -> void:
	count = 0
	if multimesh != null:
		multimesh.visible_instance_count = 0


## cam_x: this pane's wrapped camera x; half_w: half the visible width.
func update(hub: VfxHub, cam_x: float, half_w: float, pw = null) -> void:
	var v: VfxVapour = hub.vapour
	var tiles = pw.get("_tiles") if pw != null else null
	if tiles != null:
		v.field = tiles.field
	var cq: Callable = hub.debris.clear_query
	var use_cq: bool = cq.is_valid()
	var sway: float = 0.0 if v.still else float(VfxVapour.cfg()["steam"]["sway_bh"]) * VfxSkidSteps.BH
	var grow: Array = [float(VfxVapour.cfg()["dust"]["grow_s"]), float(VfxVapour.cfg()["steam"]["grow_s"])]
	var lim: float = half_w + 600.0
	var n: int = 0
	for pool in [v.dust, v.steam]:
		for p: VfxVapour.Puff in pool.ordered():
			if p.age >= p.life or n >= _cap:
				continue
			var vx: float = SimWrap.sdx(cam_x, p.x)
			if absf(vx) > lim:
				continue
			var g: float = clampf(p.age / grow[p.kind], 0.0, 1.0)
			var size: float = p.size * (0.45 + 0.55 * (1.0 - (1.0 - g) * (1.0 - g)))
			var f: float = p.age / p.life
			var c: Color = p.col
			var x: float = vx
			var sy: float = size
			if p.kind == VfxVapour.STEAM:
				size *= 1.0 + 0.5 * f
				sy = size * 1.15
				x += sway * f * sin(p.age * 5.0 + p.seed * TAU)
			else:
				sy = size * 0.82
			if use_cq:
				c.a *= clampf(float(cq.call(Vector3(p.x, p.y, p.z))), 0.0, 1.0)
				if c.a <= 0.004:
					continue
			var o: int = n * STRIDE
			_buf[o] = size
			_buf[o + 1] = 0.0
			_buf[o + 2] = 0.0
			_buf[o + 3] = x
			_buf[o + 4] = 0.0
			_buf[o + 5] = sy
			_buf[o + 6] = 0.0
			_buf[o + 7] = p.y
			_buf[o + 8] = 0.0
			_buf[o + 9] = 0.0
			_buf[o + 10] = 1.0
			_buf[o + 11] = p.z
			_buf[o + 12] = c.r
			_buf[o + 13] = c.g
			_buf[o + 14] = c.b
			_buf[o + 15] = c.a
			_buf[o + 16] = f
			_buf[o + 17] = p.seed
			_buf[o + 18] = float(p.kind)
			_buf[o + 19] = p.shade
			n += 1
	count = n
	multimesh.visible_instance_count = n
	if n > 0:
		multimesh.buffer = _buf
