class_name VfxBurstView
extends MultiMeshInstance3D
## One pane's drawing of burst.gd's core: solid discs on the transformation's shader (hard edge, no light, no blend, bent with the globe), behind the fighters.
## Reads only; a child of the layer (vfx_layer.gd).

const CAP := 96
const STRIDE := 20

var count: int = 0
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
	m.render_priority = -1          # behind the smoke, the clods and the spray
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_buf.resize(CAP * STRIDE)


func update(hub: VfxHub, cam_x: float, half_w: float, a: float) -> void:
	var n: int = 0
	for b: VfxBurst.Boom in hub.burst.booms:
		var dx: float = SimWrap.sdx(cam_x, b.x)
		if absf(dx) > half_w + b.R * 2.0:
			continue
		var z: float = b.z - VfxBurst.pf("z_back")
		for d in VfxBurst.discs(b, float(b.age) + a):
			if n >= CAP:
				break
			var o: int = n * STRIDE
			var w: float = float(d[2]) * 2.0
			var c: Color = d[3]
			_buf[o] = w
			_buf[o + 1] = 0.0
			_buf[o + 2] = 0.0
			_buf[o + 3] = dx + float(d[0])
			_buf[o + 4] = 0.0
			_buf[o + 5] = w
			_buf[o + 6] = 0.0
			_buf[o + 7] = b.y + float(d[1])
			_buf[o + 8] = 0.0
			_buf[o + 9] = 0.0
			_buf[o + 10] = 1.0
			_buf[o + 11] = z
			_buf[o + 12] = c.r
			_buf[o + 13] = c.g
			_buf[o + 14] = c.b
			_buf[o + 15] = 1.0
			_buf[o + 16] = 1.0      # a ring as thick as its radius: a solid disc
			_buf[o + 17] = 0.0
			_buf[o + 18] = 1.0
			_buf[o + 19] = 0.0
			n += 1
	count = n
	multimesh.visible_instance_count = n
	if n > 0:
		multimesh.buffer = _buf
