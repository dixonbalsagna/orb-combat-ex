class_name VfxCrackView
extends Node3D
## One pane's ground cracks (docs/vfx/plan.md section 3). The hub keeps the crack sets (one per crater or slide record);
## this pane keeps a MeshInstance3D for each, sharing the set's mesh with every other pane, one material per pane
## (it carries this pane's curvature through RenderMats.track and the sim time). The first pane to draw a frame builds
## the meshes the hub has queued, a couple per frame, from the ground as drawn (planet.ground), so a crack is draped
## on the ground the renderer has just uploaded. Only the nearest few sets are visible at once. Reads only.

var mats: RenderMats               # this pane's material state (the curvature)
var ground: GroundField            # the planet's ground field, for building meshes
var mat: ShaderMaterial
var stand_mats: Array = []            # the standing cracks' own materials, one a slot: they spread slowly and fade (react.gd)
var built_frame: int = -1          # for the tests
var visible_count: int = 0
var built_now: int = 0
var _items: Dictionary = {}        # set key -> MeshInstance3D
var _frame: int = 0                # this view's own count of frames, for following the ground


func _init() -> void:
	name = "Cracks"
	mat = ShaderMaterial.new()
	mat.shader = preload("res://render/vfx/shaders/crack.gdshader")
	mat.render_priority = 0
	mat.set_shader_parameter("grow_t", VfxLook.CRACK_GROW_S)
	for i in range(2):
		var sm := ShaderMaterial.new()
		sm.shader = mat.shader
		sm.render_priority = 0
		sm.set_shader_parameter("grow_t", 2.5)
		stand_mats.append(sm)


func attach(p_mats: RenderMats, p_ground: GroundField) -> void:
	ground = p_ground
	if p_mats != mats:
		mats = p_mats
		if mats != null:
			mats.track(mat)
			for sm in stand_mats:
				mats.track(sm)


## cam_x: this pane's wrapped camera x; half_w: half the visible width at the fighter plane (world units); zoom: pixels per unit there.
func update(hub: VfxHub, S: SimState, cam_x: float, half_w: float, zoom: float) -> void:
	if RenderTileGround.on and S.frame != null and S.swing != null and S.swing.active and not hub.crack_drape and not hub.crack_sets.is_empty():
		hub.crack_sets.clear()   # the tile ground: a set lies on the strip, not the planet, so it goes as the line moves off it (no fade: the EP's ruling)
	visible_count = 0
	built_now = 0
	mat.set_shader_parameter("now", hub.fx_now(S))
	mat.set_shader_parameter("clip_front", 1.0 if hub.crack_drape else 0.0)
	for sm in stand_mats:
		sm.set_shader_parameter("clip_front", 1.0 if hub.crack_drape else 0.0)
	for i in range(stand_mats.size()):
		stand_mats[i].set_shader_parameter("now", hub.fx_now(S))
		stand_mats[i].set_shader_parameter("fade", hub.react.level[i])
		stand_mats[i].set_shader_parameter("grow_t", 0.45 if hub.reduced_motion else VfxReact.p("cracks", "grow_s"))
	# Build what the hub has queued (any pane may; the mesh is shared). A build needs the ground field.
	var built: int = 0
	while built < VfxLook.CRACK_BUILD_PER_FRAME and not hub.crack_pending.is_empty() and ground != null:
		hub.build_next_crack(S, ground)
		built += 1
	built_now = built
	# Drop instances whose set the hub no longer keeps.
	if _items.size() > hub.crack_sets.size():
		var live: Dictionary = {}
		for cs in hub.crack_sets:
			live[cs.id] = true
		for k in _items.keys():
			if not live.has(k):
				_items[k].queue_free()
				_items.erase(k)
	# Nearest sets, up to the cap.
	var cand: Array = []
	for cs in hub.crack_sets:
		if cs.mesh == null:
			continue
		var pl: Array = cs.laid.placement(S, ground, cs.x) if (hub.crack_drape and cs.laid != null and ground != null) else []
		var vx: float = SimWrap.sdx(cam_x, float(pl[0]) if not pl.is_empty() else cs.x)
		var near: float = absf(vx) - cs.reach
		if near > half_w * 1.3:
			continue
		cand.append([near, vx, cs, pl])
	cand.sort_custom(func(a, b): return a[0] < b[0])
	var seen: Dictionary = {}
	var shown: Array = []
	for i in range(mini(cand.size(), VfxLook.CRACK_VISIBLE_MAX)):
		var cs = cand[i][2]
		var mi: MeshInstance3D = _items.get(cs.id)
		if mi == null:
			mi = MeshInstance3D.new()
			mi.mesh = cs.mesh
			mi.material_override = stand_mats[clampi(cs.slot, 0, 1)] if cs.kind == 2 else mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)
			_items[cs.id] = mi
		if mi.mesh != cs.mesh:
			mi.mesh = cs.mesh     # laid again (this pane's doing or another's)
		mi.visible = true
		var pl2: Array = cand[i][3]
		if pl2.is_empty():
			mi.position = Vector3(cand[i][1], 0.0, 0.0)
			mi.basis = Basis.IDENTITY
		else:
			# the line has turned: the set stays on its place on the planet (moved and turned as the line has)
			mi.position = Vector3(cand[i][1], 0.0, pl2[1])
			mi.basis = Basis(Vector3(pl2[2], 0.0, pl2[4]), Vector3.UP, Vector3(pl2[3], 0.0, pl2[5]))
		shown.append(cs)
		seen[cs.id] = true
		visible_count += 1
	for k in _items:
		if not seen.has(k):
			_items[k].visible = false
	# The ground goes on changing under a laid set (finer tiles stream in; a later blow digs across it). Every visible set is glanced at, one in turn is checked after a dig, and at most one is laid again a frame.
	_frame += 1
	if hub.crack_drape and ground != null and built == 0 and not shown.is_empty():
		for k in range(shown.size()):
			var at: int = (_frame + k) % shown.size()
			var cs = shown[at]
			if hub.follow_ground(S, ground, cs, _frame, _frame, k == 0):
				_items[cs.id].mesh = cs.mesh
				break


func clear() -> void:
	for k in _items:
		_items[k].queue_free()
	_items.clear()
