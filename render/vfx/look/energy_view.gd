class_name VfxEnergyView
extends Node3D
## L3: one rectangle per looked fighter per pane, behind his body, drawn by shaders/energy.gdshader round Animation's ten capsules (docs/vfx/look-l3.md). It shows when the game's aura does (charging, attacking, a struggle) and through a
## transformation; the game's signals stay the game's: the tier swells it, a losing struggle flares it, low energy flickers it. With the switch off it makes nothing and draws nothing. Reads only.

const SLOTS: int = 2
const REACH: float = 80.0        # one body height past the outline, the furthest anything of a look goes
const NEAR_REACH: float = 60.0   # and for a look spent close to the body (VfxLookProfile.near): a third less rectangle to draw
const TIER_GROW: float = 0.09    # how much bigger each tier draws the aura
const TOP_GROW: float = 1.0 + 3.0 * TIER_GROW
const UNIT: float = 65.6
const BEHIND: float = 14.0       # how far behind its fighter the aura lies (the shader's depth)
const ECHO_S: float = 0.18       # how long before now the faint earlier moment of a look with trails is

var last: Array = [{}, {}]       # what each slot last drew, for the checks
var _quads: Array = []
var _caps: Array = []
var _rival: AnimCapsules.Caps = null
var _pane_mats = null


func _init() -> void:
	if not VfxLookProfile.on():
		return
	var shader: Shader = load("res://render/vfx/look/shaders/energy.gdshader")
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	for i in range(SLOTS):
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.render_priority = -3      # behind the beams and the fighters' effects: an aura sits behind its fighter
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 16384.0
		mi.visible = false
		add_child(mi)
		_quads.append(mi)
		_caps.append(AnimCapsules.Caps.new())
		_apply_look(mat, VfxLookProfile.packed())
	_rival = AnimCapsules.Caps.new()


static func _apply_look(mat: ShaderMaterial, p: Dictionary) -> void:
	mat.set_shader_parameter("uCount", int(p.get("count", 0)))
	for pair in [["uA", "A"], ["uB", "B"], ["uC", "C"], ["uD", "D"], ["uE", "E"], ["uPa", "pa"], ["uPb", "pb"], ["uPc", "pc"], ["uPd", "pd"]]:
		mat.set_shader_parameter(pair[0], p.get(pair[1]))
	mat.set_shader_parameter("uLinger", float(p.get("trail", 0.0)))


## How much of the looked aura shows for a slot (0 to 1) and how much bigger than rest: the game's signals only. Full strength from the first tier; a higher tier swells it. Through a transformation it takes the beat the old aura took
## (reserved signal, spec LP3): the old tier's size drawn in through the gather, the new tier's in one frame at the break. A losing struggle flares it, low energy flickers it.
static func signals(hub: VfxHub, S: SimState, slot: int, a: float) -> Dictionary:
	var lvl: float = smoothstep(0.0, 1.0, lerpf(hub.aura.prev[slot], hub.aura.level[slot], a))
	var f = S.fighters[slot]
	var tier: int = clampi(int(floor(float(f.tier) + 0.001)), 1, 4)
	var draw_in: float = 1.0
	for fm: VfxTransform.Form in hub.xform.forms:
		if fm.slot == slot:
			var t: float = fm.at(a)
			lvl = 1.0
			tier = clampi(fm.old_tier if VfxTransform.beat_of(fm, t) == 0 else fm.tier, 1, 4)
			draw_in = VfxTransform.aura_scale(fm, t)
	var flare: float = hub.struggle.flare(slot) if hub.struggle_enabled else 0.0
	var grow: float = (1.0 + TIER_GROW * float(tier - 1)) * (1.0 + flare) * draw_in
	if hub.flicker_enabled:
		lvl *= VfxReact.flicker(f, hub.aura.clock, slot, hub.reduced_motion)
	return {"level": lvl, "grow": grow, "tier": tier}


## How far past the body's outline a look is drawn this frame, world units. A near look stops at NEAR_REACH at every tier; a struggle's flare, which draws the pattern bigger than the top tier does, takes the edge out with it.
static func reach_for(packed: Dictionary, grow: float) -> float:
	if not bool(packed.get("near", false)):
		return REACH
	return minf(REACH, NEAR_REACH * maxf(1.0, grow / TOP_GROW))


## Whether the other body stands so deep that the aura would be drawn over it (the aura lies BEHIND units behind its own fighter): then the aura is cut inside that body's outline.
static func deeper(own_z: float, other_z: float) -> bool:
	return other_z < own_z - BEHIND


func update(host: SimHost, a: float, pane) -> void:
	if _quads.is_empty():
		return
	var hub: VfxHub = host.vfx
	var S: SimState = host.S
	for i in range(SLOTS):
		var mi: MeshInstance3D = _quads[i]
		var show: bool = hub.standing_aura_enabled and pane != null and VfxLookProfile.looked(S, i)
		var sg: Dictionary = {}
		if show:
			sg = signals(hub, S, i, a)
			show = float(sg["level"]) > 0.01 and AnimCapsules.read_slot(pane, i, _caps[i])
		mi.visible = show
		last[i] = {}
		if not show:
			continue
		var caps: AnimCapsules.Caps = _caps[i]
		var mat: ShaderMaterial = mi.material_override
		if _pane_mats != pane.mats:
			_pane_mats = pane.mats
			for q in _quads:
				pane.mats.track(q.material_override)     # the globe's uniforms reach it
		var reach: float = reach_for(VfxLookProfile.packed(), float(sg["grow"]))
		var box: Rect2 = caps.box.grow(reach)
		mat.set_shader_parameter("anchor", caps.anchor)
		mat.set_shader_parameter("box", Vector4(box.position.x, box.position.y, box.size.x, box.size.y))
		mat.set_shader_parameter("middle", caps.box.get_center())
		mat.set_shader_parameter("seg", caps.seg)
		mat.set_shader_parameter("rad", caps.rad)
		mat.set_shader_parameter("unit", UNIT)
		mat.set_shader_parameter("reach_limit", reach)
		mat.set_shader_parameter("level", float(sg["level"]))
		mat.set_shader_parameter("grow", float(sg["grow"]))
		mat.set_shader_parameter("uTime", fmod(float(S.T), 3600.0))      # the sim's own clock (LP4): frozen when it is, slowed with it, so a still reproduces
		# the quality level's share (data/look/energy-quality.json): the noise detail, the layers, and the trail's stand-in (one earlier moment, faint, drawn in the same pass) for the looks that have trails
		var q: Dictionary = VfxLookProfile.detail(hub.quality)
		var echo: float = minf(0.7, float(VfxLookProfile.packed().get("trail", 0.0)) * 1.4) if bool(q["trail"]) else 0.0
		mat.set_shader_parameter("uOctaves", int(q["octaves"]))
		mat.set_shader_parameter("uFill", float(q["fill"]))
		mat.set_shader_parameter("uJitter", 1.0 if bool(q["jitter"]) else 0.0)
		mat.set_shader_parameter("uEcho", echo)
		mat.set_shader_parameter("uEchoS", ECHO_S)
		# a rival standing deeper than this aura is cut out of it: nothing darkens or lights another fighter's body
		var cut: bool = false
		for j in range(mini(SLOTS, S.fighters.size())):
			if j != i and AnimCapsules.read_slot(pane, j, _rival) and deeper(caps.anchor.z, _rival.anchor.z):
				cut = true
				mat.set_shader_parameter("anchor2", _rival.anchor)
				mat.set_shader_parameter("seg2", _rival.seg)
				mat.set_shader_parameter("rad2", _rival.rad)
		mat.set_shader_parameter("uCut", 1.0 if cut else 0.0)
		mat.set_shader_parameter("layers_max", float(q["layers"]))
		last[i] = {"level": float(sg["level"]), "grow": float(sg["grow"]), "echo": echo, "octaves": int(q["octaves"]), "box": box, "reach": reach, "tier": sg["tier"], "cut": cut, "t": fmod(float(S.T), 3600.0)}
