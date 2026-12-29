class_name VfxCarryView
extends Node3D
## Draws the carry-ons (beam_carry.gd) for one pane: the beam's own three layers (BeamView.prism_mesh, beam_look.gd) from the line's tail to its head, as wide as the beam, with its strength, its seed and its pattern
## carried on, square at the end it takes over from and round at its head. No head sprite and no draw while there is none.

var _pool: Array = []          # per line: three MeshInstance3D
var _mesh: CylinderMesh
var shown: int = 0


func update(hub: VfxHub, host: SimHost, cam_x: float, zoom: float) -> void:
	var n: int = 0
	var S: SimState = host.S if host != null else null
	for l in hub.carry.lines:
		if S == null or l.b == null:
			continue
		n = place(n, S, l, cam_x, zoom, hub.reduced_flashing or hub.reduced_motion or not host.beam_flash(l.b))
	shown = n
	for i in range(n, _pool.size()):
		for mi in _pool[i]:
			mi.visible = false


## Lay line l in slot n; returns the next slot.
func place(n: int, S: SimState, l, cam_x: float, zoom: float, calm: bool) -> int:
	if l.at - l.tail < 1.0:
		return n
	_grow(n)
	var b = l.b
	var k: float = BeamView.strength(b.t, b.life, VfxBeamLook.calm_rise() if calm else 0.0, BeamView.whole_s(b))
	var u := Vector2(l.ux, l.uy)
	var over: float = VfxBeamLook.edge("overhang")
	# While it is joined, the prism begins where the beam's own prism ends (each reaches half the overhang past its ends).
	var from: float = l.tail if l.done_t >= 0.0 else minf(over, l.at)
	var drawn: float = l.at - from
	if drawn < 1.0:
		return n
	var x0: float = SimWrap.sdx(cam_x, l.x)
	var a := Vector2(x0 + u.x * from, l.y + u.y * from)
	var e := Vector2(x0 + u.x * l.at, l.y + u.y * l.at)
	var za: float = l.z0 + l.zs * from
	var ze: float = l.z0 + l.zs * l.at
	var hex: String = String(b.col)
	for j in range(3):
		var mi: MeshInstance3D = _pool[n][j]
		VfxBeamStream.straight(mi)
		mi.visible = true
		var th: float = VfxBeamLook.thickness(l.who, b.w, j, zoom, false, -1.0, l.half)
		var deep: float = minf(th, VfxBeamLook.edge("depth_cap"))
		var dir := Vector3(e.x - a.x, e.y - a.y, ze - za)
		var l3: float = dir.length()
		dir /= l3
		var side := Vector3(u.y, -u.x, 0.0)
		mi.transform = Transform3D(Basis(side * th, dir * (l3 + minf(th * 0.5, over)), side.cross(dir) * deep), Vector3((a.x + e.x) * 0.5, (a.y + e.y) * 0.5, RenderLook.Z_BEAMS + (za + ze) * 0.5))
		var m: ShaderMaterial = mi.material_override
		VfxBeamLook.set_layer(m, l.who, VfxAura.lane_color(hex), j, k, calm, float(S.T), drawn, false, float(l.slot), false, l.half)
		m.set_shader_parameter("flat_head", 0.0)
		m.set_shader_parameter("flat_tail", 1.0 if l.done_t < 0.0 else 0.0)
		m.set_shader_parameter("phase_off", l.phase + from)
	return n + 1


func _grow(i: int) -> void:
	if _mesh == null:
		_mesh = BeamView.prism_mesh()
	while _pool.size() <= i:
		var layers: Array = []
		for j in range(3):
			var mi := MeshInstance3D.new()
			mi.mesh = _mesh
			mi.material_override = VfxBeamLook.new_material(j)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
			layers.append(mi)
		_pool.append(layers)
