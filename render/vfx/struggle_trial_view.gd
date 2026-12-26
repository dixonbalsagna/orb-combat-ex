class_name VfxStruggleTrialView
extends MultiMeshInstance3D
## Draws the beam trial's struggle (struggle_trial.gd): the knot, one bead a side and the pushing strokes, as one batch of flat quads over the two beams. A child of the clash view, which calls `draw_trial` with the beams' own ends each frame.
## Steady brightness: nothing here changes its light, only its place and shape. Under Reduce flashing the beads and strokes are quiet through the count-in (quiet_k).

const MAX_N: int = 40
const KNOT: float = 0.0
const BEAD: float = 1.0
const DASH: float = 2.0

var _mat: ShaderMaterial
var last: Dictionary = {}      # the last frame's composition, for the checks


func _init() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://render/vfx/shaders/struggle_trial.gdshader")
	_mat.render_priority = 7      # over the beams and the clash's shine: the knot is the gauge
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = MAX_N
	mm.visible_instance_count = 0
	multimesh = mm
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 16384.0
	visible = false


## The material, for the boot warm-up.
func warm_material() -> ShaderMaterial:
	return _mat


## One frame. trial: the hub's model; a_pos and d_pos: the two beams' origins (view x, world y); m: the meeting point; z0: its depth; wa, wd: the two beams' drawn half widths; sa, sd: the clash look's two sides; lead: -1 (D ahead) to +1.
func draw_trial(trial, a_pos: Vector2, d_pos: Vector2, m: Vector2, z0: float, wa: float, wd: float, sa: Dictionary, sd: Dictionary, lead: float, t: float, calm: bool, zoom: float, knot_w: float = -1.0) -> void:
	if trial == null or not trial.active:
		visible = false
		last = {}
		return
	visible = true
	var mm: MultiMesh = multimesh
	var n: int = 0
	var axis: Vector2 = d_pos - a_pos
	axis = axis.normalized() if axis.length() > 0.001 else Vector2.RIGHT
	var kr: float = maxf(maxf(wa, wd) * VfxStruggleTrial.p("knot_k"), VfxStruggleTrial.p("knot_min_px") / maxf(zoom, 0.05))
	if knot_w > 0.0:
		# beams drawn by their hit: the knot stands a little proud of the wider edge, and never takes more than a third of the way to a hand
		kr = minf(knot_w * VfxStruggleTrial.p("knot_edge_k"), minf(a_pos.distance_to(m), d_pos.distance_to(m)) * 0.33)
		kr = maxf(kr, VfxStruggleTrial.p("knot_min_px") / maxf(zoom, 0.05))
	var lean: float = clampf(lead * VfxStruggleTrial.p("lean_k"), -1.0, 1.0)
	var u: float = trial.bead_u()
	var beads: Array = []
	var dashes: int = 0
	for side in range(2):
		var hand: Vector2 = a_pos if side == 0 else d_pos
		var to: Vector2 = m - hand
		var L: float = to.length()
		var dir: Vector2 = to / L if L > 0.001 else (axis if side == 0 else -axis)
		var gap: float = minf(VfxStruggleTrial.p("hand_gap"), L * 0.4)
		var run: float = maxf(L - gap - kr * 0.7, 1.0)      # from just clear of the hand to the knot's near face
		var w: float = wa if side == 0 else wd
		# the pushing strokes: along his beam into the knot, only while he pushes; they grow out of nothing and shrink away, never fade
		var hk: float = float(trial.hold[side])
		if hk > 0.04:
			var every: float = VfxStruggleTrial.p("dash_gap")
			var s: float = fposmod(float(trial.flow[side]), every)
			while s < run and n < MAX_N - 4:
				var grow: float = hk * clampf(s / 90.0, 0.0, 1.0) * clampf((run - s) / 90.0, 0.0, 1.0)
				if grow > 0.05:
					var c: Vector2 = hand + dir * (gap + s)
					n = _put(mm, n, c, z0 + 1.0, dir, VfxStruggleTrial.p("dash_len") * 0.5 * (0.5 + 0.5 * grow), w * VfxStruggleTrial.p("dash_k") * grow, Color(DASH, float(side), 0.0, 0.0))
					dashes += 1
				s += every
		# the bead: leaves the hand as the last one arrives, and is at the knot on the pulse
		if u >= 0.0:
			var br: float = maxf(w * VfxStruggleTrial.p("bead_k"), VfxStruggleTrial.p("knot_min_px") * 0.5 / maxf(zoom, 0.05))
			var c2: Vector2 = hand + dir * (gap + run * u)
			var born: float = 0.4 + 0.6 * clampf(u / 0.12, 0.0, 1.0)      # small as it leaves the hand, never nothing
			n = _put(mm, n, c2, z0 + 2.0, dir, br * VfxStruggleTrial.p("bead_len") * born, br * born, Color(BEAD, float(side), float(trial.pulse_k() <= trial.countin), 0.0))
			beads.append(c2)
	var pk: float = 1.0 + float(trial.pop)
	n = _put(mm, n, m, z0 + 3.0, axis, kr * pk, kr * pk, Color(KNOT, 0.0, lean, float(trial.pop)))
	mm.visible_instance_count = n
	_mat.set_shader_parameter("ca0", sa["tint_a"])
	_mat.set_shader_parameter("ca1", sa["tint_b"])
	_mat.set_shader_parameter("cd0", sd["tint_a"])
	_mat.set_shader_parameter("cd1", sd["tint_b"])
	_mat.set_shader_parameter("time", t)
	_mat.set_shader_parameter("churn", 0.45 if calm else 1.0)
	var quiet: float = trial.quiet_k()
	_mat.set_shader_parameter("quiet", quiet)
	_mat.set_shader_parameter("quiet_a", VfxStruggleTrial.p("quiet_a"))
	_mat.set_shader_parameter("quiet_lift", VfxStruggleTrial.p("quiet_lift"))
	last = {"n": n, "knot": m, "knot_r": kr * pk, "lean": lean, "beads": beads, "dashes": dashes, "u": u, "quiet": quiet}


## One quad: centre c (view x, world y), its length axis dir, half length and half width.
func _put(mm: MultiMesh, i: int, c: Vector2, z: float, dir: Vector2, hl: float, hw: float, data: Color) -> int:
	if i >= MAX_N or hl <= 0.0 or hw <= 0.0:
		return i
	var x := Vector3(dir.x, dir.y, 0.0)
	var y := Vector3(-dir.y, dir.x, 0.0)
	mm.set_instance_transform(i, Transform3D(Basis(x * hl, y * hw, Vector3(0.0, 0.0, 1.0)), Vector3(c.x, c.y, RenderLook.Z_BEAMS + z)))
	mm.set_instance_custom_data(i, data)
	return i + 1
