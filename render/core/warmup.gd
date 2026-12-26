class_name RenderWarmup
extends Node
## A warm-up draw at boot (Performance's audit, docs/perf/audit-2026-10-16.md 3.6: single frames of 150 to 510 ms at the
## same ticks of every match). Each of those ticks is the first time a shader is drawn in the match (Rendering's
## first-draw probe, docs/rendering/warmup.md): VFX's trail at the beam scene's tick 427; in the ring, VFX's crack at 211
## and the beam, its glow and Camera's inset mask at 279. The graphics driver compiles a shader the first time it is
## drawn. So at boot, behind the flashing-effects notice, every effect's shader is drawn once here, and no first draw
## is left for a fight.
##
## Nothing the game shows changes. The warm-up draws into its own small viewport, which no one shows, sharing the
## pane's world so the shaders are built as the game builds them. Its camera and quads stand WARM_DEPTH under the
## planet, far outside every game camera's view, and are freed WARM_FRAMES frames after the first draw. Presentation
## only: it reads nothing of the sim.

## [shader, how the game draws it]: "mesh" (a MeshInstance3D), "multimesh" (a MultiMeshInstance3D, drawn with each
## mix of instance colours and custom data, as the effects' pools differ), "canvas" (a CanvasItem). Another director's
## effect is added here when it is new (Performance's budget table: "no new first-use hitch").
## A third word says what the game's own mesh has beside its corners, "uv" or "color", and the warm-up then draws a square made the same way (quad_of). The driver makes a
## program ready again for a mesh built another way: 16 to 27 ms for a throw's flung earth and 11 to 18 for its slabs, in the first throw of a run (2026-12-24).
## A material that draws only faces turned away (the beams', the glows', the hulls') gets the plain square turned round, by rule (turned): until 2026-12-25 not a pixel of one was drawn here.
const SHADERS: Array = [
	["res://render/vfx/shaders/beam.gdshader", "mesh"],          # VFX: the beams (ring tick 279)
	["res://render/vfx/shaders/beam_glow.gdshader", "mesh"],
	["res://render/vfx/shaders/crack.gdshader", "mesh"],         # VFX: ground cracks (ring tick 211)
	["res://render/vfx/shaders/trail.gdshader", "multimesh"],    # VFX: trails (beam scene tick 427)
	["res://render/vfx/shaders/shard.gdshader", "multimesh"],    # VFX: shards
	["res://render/vfx/shaders/transform.gdshader", "multimesh"],   # VFX: shots and the transformation
	["res://render/vfx/shaders/hole.gdshader", "multimesh"],     # VFX: holes in facades (VFX's warm-up.md)
	["res://render/vfx/shaders/dust.gdshader", "multimesh"],     # VFX: the tremor's dust curtains (dust_view.gd)
	["res://render/vfx/shaders/beam_scar.gdshader", "multimesh"],  # VFX: the scar a beam leaves in the air (scar_view.gd)
	["res://render/vfx/shaders/cloud.gdshader", "multimesh"],    # VFX: the blast cloud's body (docs/vfx/blast-cloud.md)
	["res://render/vfx/shaders/cloud_core.gdshader", "multimesh"], # VFX: the blast cloud's fireball (additive)
	["res://render/vfx/shaders/clash_air.gdshader", "mesh"],       # VFX: a beam clash's air, full (A-RENDER-08: first drawn at the clash scene's tick 141; set on
	                                                                 # its node only at a clash, so the staged boot's sweep of the panes never met it)
	["res://render/vfx/shaders/clash_air_lite.gdshader", "mesh"],  # VFX: the same air, lite
	["res://render/vfx/shaders/clash_glow.gdshader", "mesh"],      # VFX: the clash's glow (tick 141)
	["res://render/vfx/shaders/meteor.gdshader", "mesh"],          # VFX: the meteor trail (on by default since GW1a; an empty mesh until a fighter burns)
	["res://render/vfx/shaders/energy_head.gdshader", "multimesh"],   # VFX: the heads of blasts, charged shots and travelling beams (energy_head.gd)
	["res://render/vfx/shaders/skid.gdshader", "mesh", "color"],   # VFX: the slabs and sods beside a thrown body's trench (skid_view.gd), first drawn in the middle of a throw
	["res://render/vfx/shaders/plough.gdshader", "multimesh", "uv"],   # VFX: the earth a thrown body throws up (plough_view.gd), first drawn 3 ticks after he is sent
	["res://render/vfx/shaders/struggle_trial.gdshader", "multimesh"],   # VFX: the beam trial's struggle (struggle_trial_view.gd)
	["res://render/vfx/shaders/blow_dust.gdshader", "multimesh"],   # VFX: a blow's puff and pieces under Reduce flashing (reads the screen), first drawn at a match's first big blow
	["res://render/vfx/shaders/blow_star.gdshader", "multimesh"],   # VFX: the star where a blow lands under Reduce flashing (reads the screen), first drawn at a match's first blow
	["res://render/shaders/particle.gdshader", "multimesh"],     # Rendering: particles
	["res://render/shaders/flash.gdshader", "multimesh"],        # Rendering: hit flashes
	["res://render/shaders/glow.gdshader", "mesh"],              # Rendering: glows
	["res://render/shaders/guard.gdshader", "mesh"],             # Rendering: the guard's look
	["res://render/shaders/fighter_under.gdshader", "mesh"],     # Rendering: a fighter under deep water
	["res://render/shaders/fighter_hull_under.gdshader", "mesh"],
	["res://render/camera/panel_mask.gdshader", "canvas"],       # Camera: the inset panel (ring tick 279)
	["res://render/camera/split_mask.gdshader", "canvas"],       # Camera: the split
]
## VFX's look (the Look Profile's trial, L3), drawn only while its switch is on (VfxLookProfile.on()): with it off the warm-up is as it was. The
## player's start compiles it in the staged boot; this covers the starts that skip the boot (the capture hook, a bench, a scripted or headless run),
## where its program linked at the first draw of a look (Performance's L13 counts, 2026-11-29: a 2.3 s frame).
const LOOK_SHADER: Array = ["res://render/vfx/look/shaders/energy.gdshader", "mesh"]
## The two switches the list reads, by path, not by class (Performance's boot split, docs/perf/boot-split.md): named as RenderTileGround and
## VfxLookProfile they made loading this script, and so the boot's entry, compile the tile ground's and VFX's look's whole script graphs before
## the boot's line could draw (about 9 s of 11 headless). They are loaded by the time the warm-up runs (boot_entry.gd's STEPS, or main's own load).
const TILE_GROUND: String = "res://render/core/tile_ground.gd"
const LOOK_PROFILE: String = "res://render/vfx/look/look_profile.gd"
const WARM_DEPTH: float = -1.0e6
const WARM_FRAMES: int = 3

var _vp: SubViewport
var _frames: int = 0
var views: Callable = Callable()   # a bench's start (no loading screen): the views once the first match is built, [] till then, for PaneWorld.ACTS, a frame each. Not set: none are drawn (a capture's or a tool's pictures stay as they were)
var _seen: Dictionary = {}   # ... the views' own visibility, given back
var _act: int = -1
var acts: Array = []         # ... those drawn (RenderBoot.acts)
var drawn: Array = []        # the shaders drawn (for the checks)


## Draws the warm-up into world (the pane's) and frees itself WARM_FRAMES frames later. A shader file that is missing
## is skipped.
func start(world: World3D) -> void:
	_vp = SubViewport.new()
	_vp.size = Vector2i(64, 64)
	_vp.world_3d = world
	_vp.transparent_bg = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	var cam := Camera3D.new()
	cam.position = Vector3(0.0, WARM_DEPTH, 0.0)
	cam.near = 0.05
	cam.far = 100.0
	_vp.add_child(cam)
	cam.current = true
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 1.0)
	var k: int = 0   # its place in a grid the camera sees whole (_place); a row half a unit apart ran out of the view past the 17th entry
	var list: Array = SHADERS + ([["res://render/shaders/terrain_tile.gdshader", "multimesh"], ["res://render/shaders/water_tile.gdshader", "multimesh"]] if bool(load(TILE_GROUND).get("on")) else [])   # RenderTileGround.on
	if bool(load(LOOK_PROFILE).call("on")):   # VfxLookProfile.on()
		list.append(LOOK_SHADER)   # the look's program, only while the look is on
	for e in list:
		if not ResourceLoader.exists(str(e[0])):
			continue
		var sh: Shader = load(str(e[0]))
		if sh == null:
			continue
		var mat := ShaderMaterial.new()
		mat.shader = sh
		var square: Mesh = quad_of(str(e[2])) if (e as Array).size() > 2 else (quad_of("back") if turned(mat) else quad)
		match str(e[1]):
			"mesh":
				var mi := MeshInstance3D.new()
				mi.mesh = square
				mi.material_override = mat
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mi.position = _place(k)
				_vp.add_child(mi)
			"multimesh":
				for flags in [[false, false], [true, false], [false, true], [true, true]]:
					var mm := MultiMesh.new()
					mm.transform_format = MultiMesh.TRANSFORM_3D
					mm.use_colors = flags[0]
					mm.use_custom_data = flags[1]
					mm.mesh = square
					mm.instance_count = 1
					mm.set_instance_transform(0, Transform3D.IDENTITY)
					var mmi := MultiMeshInstance3D.new()
					mmi.multimesh = mm
					mmi.material_override = mat
					mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					mmi.position = _place(k)
					_vp.add_child(mmi)
			"canvas":
				var r := ColorRect.new()
				r.size = Vector2(8.0, 8.0)
				r.material = mat
				_vp.add_child(r)
		drawn.append(str(e[0]))
		k += 1


## Where the k-th warm-up quad stands: seven a row, a unit apart, 5 units in front of the camera, which sees 3.8 units either side at that depth (75
## degrees), so 35 entries fit and every one is drawn.
static func _place(k: int) -> Vector3:
	return Vector3(-3.0 + float(k % 7), WARM_DEPTH - 1.5 + floorf(float(k) / 7.0), -5.0)


## Whether a material draws only the faces turned away from the camera.
static func turned(m: Material) -> bool:
	if m is ShaderMaterial:
		return (m as ShaderMaterial).shader != null and (m as ShaderMaterial).shader.code.contains("cull_front")
	return m is BaseMaterial3D and (m as BaseMaterial3D).cull_mode == BaseMaterial3D.CULL_FRONT


## A square a unit wide that has its corners and one thing more, as a mesh of the game's own has: "uv" or "color". Or "back": the plain square with its faces turned away.
static func quad_of(what: String) -> Mesh:
	if what == "back":
		var q := QuadMesh.new()
		q.size = Vector2(1.0, 1.0)
		q.flip_faces = true
		return q
	var at := PackedVector3Array([Vector3(-0.5, -0.5, 0.0), Vector3(-0.5, 0.5, 0.0), Vector3(0.5, 0.5, 0.0), Vector3(-0.5, -0.5, 0.0), Vector3(0.5, 0.5, 0.0), Vector3(0.5, -0.5, 0.0)])
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = at
	if what == "uv":
		var uv := PackedVector2Array()
		uv.resize(at.size())
		arr[Mesh.ARRAY_TEX_UV] = uv
	else:
		var col := PackedColorArray()
		col.resize(at.size())
		col.fill(Color.WHITE)
		arr[Mesh.ARRAY_COLOR] = col
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh


func _process(_delta: float) -> void:
	if _vp == null:
		return
	_frames += 1
	if _frames < WARM_FRAMES:
		return
	if views.is_valid():
		var ps: Array = views.call()
		if ps.is_empty():
			return
		if _act < 0:
			for p in ps:
				_seen[p] = p.visible
		_act = RenderBoot.act_on(ps, _act, acts)
		if _act >= 0:
			return
		for p in _seen:
			p.visible = _seen[p]
	queue_free()
