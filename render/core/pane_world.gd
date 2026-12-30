class_name PaneWorld
extends Node3D
## One camera's view of the world (docs/camera/split-screen.md section 11): the camera rig, the planet, the fighters,
## the beams, the particles and the sky, and the per-camera material state they draw with (RenderMats). The main
## scene holds one in its own world. Camera's split screen puts two in SubViewports with a World3D each
## (main.gd make_pane and move_pane0).
##
## The first pane runs the world's render-side logic: the ground uploads, the props, the flight and the startle, and
## the head flashes' state machines with their hooks to Audio and UI. A second pane has it as its `source`: it shares
## the planet's meshes, ground data and props, and its fighters' flashes follow the first pane's. Its own nodes and
## materials carry its camera (the floating origin, the curvature, the sky, the fore rule, the crowd's boost, the
## fighters' anchors), so a second pane costs nodes and draw submission, not memory or logic.

const SHADOW_SHADER: Shader = preload("res://render/shaders/shadow.gdshader")
## How a building between the camera and a fighter is opened (docs/rendering/README.md, "Occlusion").
const OCCL_HOLE := 0     # a round hole around him (Orb's pick)
const OCCL_STUB := 1     # the building cut down to a low stub

var mats := RenderMats.new()
var cam_rig := CameraRig.new()
var lens := Vector3.ZERO          # the lens the ground's sight line starts from: the rig's, less the shake with RenderTileGround.steady_lens (F1)
var env := WorldEnvironment.new()
var planet := PlanetView.new()
var fighters_root := Node3D.new()
var beams := BeamView.new()
var particles := ParticleView.new()
var vfx_layer := VfxLayer.new()    # VFX's drawing for this pane (render/vfx/); main sets its hub, which every pane shares
var fighter_views: Array = []
var _shadow_reads: Dictionary = {}   # the first pane's: slot -> [what it was read from, _shadow_ground's answer], this frame's
var shadow_reads: int = 0            # the times this pane read the ground for a shadow (the checks)
static var shadow_any: bool = false  # tests only: a view takes the last answer there is, whatever it was read from (shadow_share_check --negative-control)
var shadows: Array = []            # per fighter: the ground shadow under him (render/shaders/shadow.gdshader)
var other_views: Array = []        # 2v2: the other fights' bodies (SimHost.draw_others), a view each
var other_shadows: Array = []      # ... and their shadows
var _other_for: Array = []         # ... the body each view was built for
var fallen_views: Array = []       # the horde: the pool of fallen pictures, built with a horde match (RenderLook.HORDE_FALLEN_MAX; _horde_fallen)
var _fallen_at: Array = []         # ... what each shows: [x, y, the ground's y, z at the fall, the time it fell, its pose still moving, the frame it fell in (_frame_now), vx, vy, vz, the planet point it lies on (null while it flies), where it was drawn last (x, z, y)], or [] when free
var _fallen_settle: float = 0.0    # ... seconds after a knock-out at which Animation's lying pose is still (its data's in_ticks)
var _fallen_seen: int = -1         # ... the host's last fall this pane has taken (-1: none yet, so it starts from the host's latest)
var fallen_stolen: int = 0         # ... falls that took a picture still in view, every view being in use (for the checks)
var _fresh_seen := PackedInt32Array()   # the horde: per slot, the new bodies this pane has seen (SimHost.horde_fresh)
var _carry_seen: int = -1          # the horde's fall flight: the host's last carry this pane has taken (SimHost.carried; -1: none yet, so it starts from the host's latest)
var source: PaneWorld = null       # a second pane: the first, whose world it draws
var view_cam_x: float = 0.0        # this frame's camera's wrapped world x
var drift: float = 0.0             # the slow drift's angle this frame (radians; World's window 2), set by main; 0 off
var vis_plane: Dictionary = {}     # Camera's visible half-plane for this pane this frame (SplitFrame.visible_half_plane), set by main; {} draws everything
var far: FarLand = null            # the planet's own far land (render/core/far_land.gd), set by main; null off
var markers: bool = true           # the fighters' head markers (the stance badge); main's inset pane has none
var occlusion: int = OCCL_HOLE     # main sets it (a debug toggle)
## Camera's request for this pane's cut-away, each frame (docs/camera/camera-v2.md section 6). Every key is optional:
## request (false: no cut-away, for a shot that wants the wall whole), radius_px (the hole's radius; 0 or absent:
## RenderLook's rule), only (a fighter slot: only his; absent or -1: both fighters').
var cutaway: Dictionary = {}
var follows: int = -1   # the slot of one body more that no house may hide: the finished enemy the picture has gone over to (RenderSeeThrough.slide, followed); -1: nobody
var _also: Dictionary = {}     # ... the houses that hide it (_look_also),
var _also_near: Array = []     # ... those that can,
var _also_of: int = -1         # ... whose they are,
var _also_at: int = -1         # ... the tick of the last look, and how many there were
var _also_turn: int = 0
var also_us: int = 0           # ... and what the last one cost, us (for a check to read)
var focus_z: float = 0.0            # the depth of this pane's focus plane this frame (Camera's dolly: SplitFrame.focus_z, which main hands over when the frame carries it). 0: the fighter plane, as ever
var near_lobbies: bool = false       # Camera's depth follow is on (main sets it each frame): a tower near the lens in the middle of the view opens its lobby whether or not the fight is behind it (_open_floors)
var occluded: Array = []           # per fighter: a building stands between this pane's camera and him (for Camera)
var _join: float = 0.0             # 0 to 1: the two fighters' holes grown into one
var _join_t: float = -1.0
## The foreground row's patch as drawn (RenderLook.PATCH_*): the fighters' ends of it (wrapped world x, y), its reach
## past each, its radius in world units, the tick times before which each reach and the radius do not shrink, and the
## tick time it was last set (-1: the next one snaps). `patch` is this frame's, for tools and for Camera: {a, b: its ends in this pane's pixels, r: its
## radius in pixels, size: its area in square fighter heights, sink: {building: how far it is lowered, 0 to 1}}.
var _patch_a := Vector2.ZERO
var _patch_b := Vector2.ZERO
var _patch_ext := Vector2.ZERO
var _patch_r: float = 0.0
var _patch_hold := Vector3(-1.0, -1.0, -1.0)
var _patch_t: float = -1.0
var patch: Dictionary = {}
var _cue := PackedFloat32Array()   # per fighter: his lane cue, 0 to 1
var _cue_z := PackedFloat32Array() # ... his depth at the last tick seen,
var _cue_want: Array = []          # ... and whether the cue was wanted then
var _cue_t: float = -1.0
var _pair: float = 0.0             # the pair's mark: how far it is up, 0 to 1,
var _pair_t: float = -1.0
var _pair_lvl: float = 0.0         # ... its strength (steady, loud after a turn, quieter beside the lane cues),
var _pair_hold: float = -1.0e9     # ... the tick time it stays up to,
var _pair_ang: float = 0.0         # ... the line's angle when it last spoke up, in degrees,
var _pair_loud: float = -1.0e9     # ... and the tick time it is loud until
var _clear: Dictionary = {}        # this pane's see-through region for VFX's clear query (clear_at): the patch's capsule and the opened floors, on its screen
static var _drawing: PaneWorld = null   # the pane whose effects are being drawn: VFX's clear query is asked of it
static var _clear_live: Array = []      # the panes with a see-through region (a query outside a draw asks them all)
static var clouds_on: bool = true          # the sky's clouds (main's --noclouds)
static var sky_calm: bool = false          # reduced motion: the clouds stand still and nothing parts (main sets it)
static var sky_react_on: bool = false      # the clouds part for a fighter at tier 3 or more: off unless asked for (main's --skyreact; QA's GB-002)
static var _run_tick: int = -1            # _throw_calm's: the match's tick it was last worked out for, ...
static var _run: float = 0.0              # ... how much of the calm is on, ...
static var _run_at: Array = []            # ... where each fighter was then, ...
static var _run_mid: float = 0.2          # ... and the middle tone of the ground he's crossing, read as the throw begins
static var flash_calm: bool = false        # reduced flashing or reduced motion: the grooves' glow and char are drawn calm (main sets it)
static var pan_haze_on: bool = RenderLook.PAN_HAZE_DEFAULT   # the buildings melt toward the sky while this pane's camera travels fast (main's --panhaze and --nopanhaze)
var _tiles: RenderTileGround = null   # the tile ground (main's --tiles)
var apart: float = 0.0                     # how far the split screen is open, 0 to 1, while both halves show (main sets it)
var pan_haze: float = 0.0                  # 0 to 1, this frame
var pan_whip: float = 0.0                  # 0 to 1, this frame: the whip haze (RenderLook.PAN_WHIP), in every match
var fore_low := Vector2(NAN, NAN)          # the fighter plane's lowest ground and top in this pane's view, eased (RenderLook.FORE_FAR)
var fore_sweep: float = 0.0                # how far this pane's camera travels along x a tick, eased
var _fl_x: float = NAN                     # the camera's x and the time at the last frame the rule's reading saw
var _fl_t: float = NAN
var _sky_glows: int = 0                    # the town glows handed to the sky last frame
var _glow_seen: Dictionary = {}            # a town's index -> how far its glow has come into this pane's view, 0 to 1 (it comes in over SKY_GLOW_IN_S)
var _glow_t: float = NAN
static var calm_ahead: bool = true          # the calm begins with the blow, before the view moves (off only in town_calm_check's control)
static var calm_even: bool = true           # the ground never changes from a fast view's calm to a throw's in one tick (off only in town_calm_check's control)
var _earth := [0.0, 0.0, 1.0, 0.2]          # this pane's ground (_earth_calm): how much of the calm is on it, how far by the view's rule (1) and not by a throw's (0), how far it only comes down, the tone it goes toward
var _earth_out := [0.0, 0.0, 1.0, 0.2]      # ... and as drawn: a second pane's comes back to the first's as they join
var _earth_t: float = NAN
var _earth_own: bool = false                # a throw began it, and he hasn't slowed yet
var _earth_thrown: float = 0.0              # how much of a throw there was at the last frame
var _earth_mid: float = 0.2                 # that throw's tone
var own: int = -1                          # in a split, the fighter this pane goes with (main.gd); -1: one view
var slide_at := Vector3.ZERO              # how far the slide camera has moved this pane's camera from where it would stand without it, in the picture being drawn: x along the planet, y up, z out toward the viewer, in units (Camera sets it before render; zero: off or at rest). The fast-view calm leaves it out
var _town_at := Vector3.ZERO              # ... in the last picture _town_run read
var town_run := Vector2.ZERO               # 0 to 1, this frame: this pane's view moves fast past a town, behind the line and in front of it (_town_run)
var _town_t: float = NAN                    # the match's time at the last frame seen, the places it noted and where they were in the picture
var _town_pts: Array = []
var _town_pic: Array = []
var _town_mid: float = 0.2                 # the middle tone of the ground it passes, read as the calm begins
var _town_own: float = 1.0                 # how much of a second pane's calm is its own: all of it as the split opens, sky_own as it closes
var _town_sep: float = 0.0
var _town_rest := Vector2.ZERO             # for how long the view has been slower than its calm
var _town_goal := Vector2.ZERO   # what the calm is on its way to: a short dart is finished gently, not left half done
var _town_x: Array = [0, 0.0, 0.0, 0.0]     # the last tick seen, the camera's x at it, how far it went in it and how much farther than in the one before
var _pan_x: float = NAN                    # the camera's x and the time at the last frame seen
var _pan_t: float = NAN
var _pan_ground := Color.BLACK             # the ground's colour under the camera, eased (what a hazed wall melts toward below the horizon)
var _react := PackedFloat32Array()         # per fighter: the sky's reaction to him, 0 to 1 (tier 3 half, tier 4 full)
var _react_t: float = -1.0
var _sky_mat: ShaderMaterial
var _sky_st: Dictionary = {}               # this pane's place in the dynamic sky (SkyDrive.pane)
var sky_lead: PaneWorld = null             # in a split, the first pane (main.gd): this pane's sky leaves the lead's as the panes open and comes back to it as they join
var sky_own: float = 1.0                   # how much of this pane's sky is its own: SplitFrame.sep's smootherstep (main.gd); 0 is the lead's sky to the bit
var _stars_hour: float = SkyDrive.STAR_LOW   # stars high up: the hour's own strength, what ruin leaves of them, and how far the sky here has turned to space
var _stars_thin: float = 1.0
var _stars_space: float = 0.0
var _stars_up: bool = false               # ... and whether the sky has them so
var _sky_mixed: bool = false               # the sky was a blend with the lead's last frame (so the next frame sets its own colours again)
var _wl_body: Array = []                   # the world's light on the fighters' bodies, [mul, add] (SkyDrive.world_at)
var _wl_seen: Array = []                   # the world's light this pane last handed on (SkyDrive.world, shared by every pane)


func _init() -> void:
	name = "Pane"
	cam_rig.name = "Camera"
	env.name = "Environment"
	planet.name = "Planet"
	fighters_root.name = "Fighters"
	beams.name = "Beams"
	particles.name = "Particles"
	vfx_layer.name = "Vfx"
	planet.mats = mats
	for n in [cam_rig, env, planet, fighters_root, beams, particles, vfx_layer]:
		add_child(n)
	_setup_environment()


## A new match: the planet and the fighters. A second pane builds after the first.
func build(S: SimState) -> void:
	for st in build_steps(S):
		while not st.call():
			pass


## The build as steps (PlanetView.build_steps): the planet's, then a fighter's views a step, then VFX's layer.
func build_steps(S: SimState) -> Array:
	planet.source = source.planet if source != null else null
	var steps: Array = planet.build_steps(S)
	steps.append(_bs_fighters_begin)
	for i in range(S.fighters.size()):
		steps.append(_bs_fighter.bind(S, i))
	if S.hordeOn:
		steps.append(_bs_fallen.bind(S))
	steps.append(_bs_vfx.bind(S))
	return steps


func _bs_fighters_begin() -> bool:
	for v in fighter_views:
		fighters_root.remove_child(v)
		v.free()
	fighter_views.clear()
	for v in other_views:
		fighters_root.remove_child(v)
		v.free()
	other_views.clear()
	_other_for.clear()
	for sh in other_shadows:
		sh.visible = false
	for v in fallen_views:
		fighters_root.remove_child(v)
		v.free()
	fallen_views.clear()
	_fallen_at.clear()
	_fallen_seen = -1
	_fresh_seen = PackedInt32Array()
	_carry_seen = -1
	return true


func _bs_fighter(S: SimState, i: int) -> bool:
	_build_fighter(S, i)
	return true


## What a match first draws in the middle of a fight and the warm-up's squares can't stand for: the driver makes a program it loaded back from its cache ready at its first draw, and again for a mesh built
## another way, and a body's mesh (skinned, with colours) is like no square. The start draws each once in every view, on the match's own body, before anyone sees the view (RenderBoot, RenderWarmup).
## "under": a body under water (AnimBody.set_under's two passes). From the game's second start on, the first body to go into water held its frame up by 42 to 56 ms.
const ACTS: Array = ["under"]
var _act_was: Array = []   # an act's body: where the act put it, and where and how it was


## Act `name` of those on, for the next frame drawn, or off again. False: this view has nothing to draw it with.
func act(name: String, on: bool) -> bool:
	match name:
		"under":
			if fighter_views.is_empty() or fighter_views[0].anim_body == null:
				return false
			var fv: FighterView = fighter_views[0]
			if on:
				var was: Array = [fv.global_position, fv.visible]
				fv.global_position = cam_rig.global_position - cam_rig.global_basis.z * RenderLook.BOOT_ACT_FAR - Vector3(0.0, FighterView.PIVOT_Y, 0.0)
				fv.visible = true
				fv.anim_body.set_anchor(fv.pivot.global_position)
				fv.anim_body.set_under(true, 1.0e6)
				_act_was = [fv.global_position] + was
			elif not _act_was.is_empty():
				if fv.global_position == _act_was[0]:   # (else the view has placed him anew since)
					fv.anim_body.set_under(false, 0.0)
					fv.global_position = _act_was[1]
					fv.visible = _act_was[2]
					fv.anim_body.set_anchor(fv.pivot.global_position)
				_act_was = []
			return true
	return false


## The horde: the pool of fallen pictures, built with the match so that nothing is built in a fight, from the pack's body (the last place's fighter).
func _bs_fallen(S: SimState) -> bool:
	var f = S.fighters[SimHorde.placeEnd() - 1 if S.fallOn else S.fighters.size() - 1]   # with the fall flight's slots past the places, the last place's
	for j in range(RenderLook.HORDE_FALLEN_MAX):
		var fv := FighterView.new()
		fighters_root.add_child(fv)
		fv.markers = false
		fv.build(f)
		fv.visible = false
		fallen_views.append(fv)
		_fallen_at.append([])
	RenderAnim.lying_pose(0.0)   # its wave read now, not at the first fall
	_fallen_settle = float(AnimData.horde.get("fallen", {}).get("in_ticks", 0)) / 60.0
	return true


func _bs_vfx(S: SimState) -> bool:
	vfx_layer.build(S)
	return true


## The fighters' views, built from the sim's fighters for a new match. (A lane colour that changes later, a
## colour-blind preset, is taken by the same views: FighterView.set_lane.)
func build_fighters(S: SimState) -> void:
	_bs_fighters_begin()
	for i in range(S.fighters.size()):
		_build_fighter(S, i)


func _build_fighter(S: SimState, i: int) -> void:
	var v := FighterView.new()
	fighters_root.add_child(v)
	v.markers = markers
	v.build(S.fighters[i])
	if source != null and i < source.fighter_views.size():
		v.flash_view.set_leader(source.fighter_views[i].flash_view)
	fighter_views.append(v)
	if i >= shadows.size():
		shadows.append(_new_shadow("Shadow%d" % i))


## A fighter's ground shadow, kept across matches (its material is tracked for the pane's bend once).
func _new_shadow(nm: String) -> MeshInstance3D:
	var sh := MeshInstance3D.new()
	sh.name = nm
	sh.mesh = _shadow_mesh()
	var sm := ShaderMaterial.new()
	sm.shader = SHADOW_SHADER
	mats.track(sm)
	sh.material_override = sm
	sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fighters_root.add_child(sh)
	return sh


## How much of the throw's calm the ground wears, 0 to 1 (RenderLook.CALM_THROW): by the speed of the fastest fighter in a launch, up at once and
## down no faster than over CALM_THROW_BACK ticks. The same in both halves, so the ground's tone doesn't change at the divider. Reads the match, never writes it.
func _throw_calm(S: SimState) -> float:
	if S.tick == _run_tick:
		return _run
	var dt: int = S.tick - _run_tick
	var v: float = 0.0
	var flies: float = 0.0   # ... how fast he has really moved
	var now_at: Array = []
	var from: Variant = null
	var soft: bool = flash_calm and RenderSeeThrough.calm   # calm_town: it begins with the blow and comes over a few ticks, not in one (RenderLook.CALM_FAST_IN_S)
	for i in range(S.fighters.size()):
		var f = S.fighters[i]
		now_at.append(Vector2(f.x, f.y))
		if f.state == "launched" and dt > 0 and dt < 8 and i < _run_at.size():
			var sp: float = Vector2(SimWrap.sdx(_run_at[i].x, f.x), f.y - _run_at[i].y).length() / (float(dt) * SimConst.DT)
			flies = maxf(flies, sp)
			if soft:
				sp = maxf(sp, Vector2(f.vx, f.vy).length())   # from the blow, before he moves
			if sp > v:
				v = sp
				from = f
	var was: float = _run if dt > 0 and dt < 8 else 0.0
	_run = maxf(smoothstep(RenderLook.CALM_THROW_SPEED.x, RenderLook.CALM_THROW_SPEED.y, v), was - float(maxi(dt, 0)) / RenderLook.CALM_THROW_BACK)
	if soft:
		# gently while he hangs in the blow; once he moves it is all there, as without calm_town: thrown by a beam that goes out he flies at once, and a hill that darkened after it was one change more
		_run = minf(_run, maxf(was + float(maxi(dt, 1)) * SimConst.DT / RenderLook.CALM_FAST_IN_S, smoothstep(RenderLook.CALM_THROW_SPEED.x, RenderLook.CALM_THROW_SPEED.y, flies)))
	if was <= 0.0 and _run > 0.0 and from != null and planet.tile_field != null:
		# the tone it goes toward: the middle of the ground's own, where he is and along his way, on the line and nearer the camera
		_run_mid = _ground_mid(from.x, from.z, signf(from.vx), S.frame)
	_run_tick = S.tick
	_run_at = now_at
	return _run


## Draw one frame from a camera: its wrapped world x (float64), cam.y and cam.z (the reference camera's height and
## zoom, as SimHost.camera gives them), its screen shake in pixels and its pitch in degrees (CameraRig). The first pane
## also applies the world's changes.
func render(host: SimHost, a: float, cam_x: float, cam: Vector3, jitter: Vector2, pitch: float = 0.0, roll: float = 0.0) -> void:
	var S: SimState = host.S
	var lap: int = RenderFrameParts.start()
	var vp: Vector2 = get_viewport().get_visible_rect().size
	view_cam_x = cam_x
	cam_rig.frame(cam.y, cam.z, jitter, vp.y, pitch, focus_z)
	if roll != 0.0:
		cam_rig.basis = cam_rig.basis * Basis(Vector3.BACK, deg_to_rad(roll))   # the climaxes' dutch tilt (RenderCameraRoll), about the view axis
	planet.set_focus(focus_z)
	planet.set_drift(tan(drift))
	if far != null:
		planet.set_far(far)
	if _sky_mat != null:
		_sky_mat.set_shader_parameter("sky_turn", drift)
	planet.set_crowd_near(S.depthOn)
	_pan_haze(host, a, cam_x, vp)
	_sky_drive(host, a, cam_x)
	lens = cam_rig.position
	if RenderTileGround.steady_lens and jitter != Vector2.ZERO:
		# F1: CameraRig.frame's shake offset taken back out: the ground's sight line (and the tiles' choice) from the lens the shake moves
		var pr: float = deg_to_rad(pitch)
		var oy: float = jitter.y / cam.z
		lens -= Vector3(-jitter.x / cam.z, oy * cos(pr), -oy * sin(pr))
	planet.set_camera(lens)
	_fore_low(host, a, cam_x, vp)
	planet.set_calm(flash_calm)
	planet.set_apart(apart)
	var fast: Vector2 = _town_run(host, a, cam_x)
	var tone: float = _town_mid if sky_lead == null or sky_lead == self else lerpf(sky_lead._town_mid, _town_mid, _town_own)
	planet.set_town_run(fast, tone, clampf(SkyDrive.stars_at(fposmod(float(_sky_st.get("p", 0.0)), 1.0)), 0.0, 1.0))
	_earth_calm(host, a, fast.y, _throw_calm(S), tone)
	planet.set_pace(flash_calm and RenderSeeThrough.calm and RenderSeeThrough.run, S.hordeOn)   # run_calm: by the match's mode, which holds for the whole of it
	_view_cues(cam, vp)
	if source == null and host.vfx.enabled and host.vfx.react_enabled:
		planet.blow_windows(S, host.vfx.react.blowouts)   # the facades' windows go out with VFX's glass
	if source == null:
		host.vfx.forestfire.kind_of = planet.trees.kind_at   # a burning tree's fire follows its crown (VFX, forest_fire.gd)
	# A second pane's first frame (Camera's strip opening at a clash) has no tile ground yet, so no view cap: its sweep
	# would fall back to the frustum, which reaches about 100,000 units along the line (2,416 buildings, 40 ms on the web).
	# It waits for the tile ground made below and sweeps by its cap (about 141). Nothing is drawn in between.
	var sweep_late: bool = PlanetView.pane_sweep and planet.source != null and _tiles == null and RenderTileGround.on and planet.tile_field != null
	if PlanetView.pane_sweep and not sweep_late:
		_sweep(host, S, cam_x, vp)
	lap = RenderFrameParts.lap("sky, camera, cues", lap)
	planet.update(S, cam_x, host.impact.heat, host.impact.heat_changed)
	lap = RenderFrameParts.lap("houses, trees, people", lap)
	if _tiles != null and _tiles.field != planet.tile_field:
		_tiles.drop()
		_tiles = null
		_sky_mat.set_shader_parameter("sky_lean", Vector2(0.0, 1.0))   # (air_above is the globe's: RenderTileGround.air_edge)
		mats.set_sky("sky_lean", Vector2(0.0, 1.0))
		mats.set_sky("air_thin", 0.0)
	if RenderTileGround.on and planet.tile_field != null:
		if _tiles == null:
			_tiles = RenderTileGround.new(self, planet.tile_field)
		_tiles.apply(host, cam_x, vp, a)
		if sweep_late:
			_sweep(host, S, cam_x, vp)
	else:
		planet.cull_to(cam_rig, vis_plane)   # the split's culling: chunks wholly on this pane's hidden side are not drawn
	lap = RenderFrameParts.lap("THE GROUND", lap)
	if S.hordeOn:
		_horde_carry(host, (float(host.ticks) + a) * SimConst.DT)   # first: a body carried is drawn by its own view in its new slot (after the falls before it)
		_horde_fallen(host, a, cam_x, vp)   # first: a new fall's picture takes its slot's pose as last drawn, before the slot's view moves on
	for i in range(fighter_views.size()):
		var v: FighterView = fighter_views[i]
		if host.away(i):   # the horde: an away body (parked straight up, out of the run) is not drawn, nor its shadow
			v.visible = false
			shadows[i].visible = false
			continue
		if S.hordeOn:
			_horde_fresh(host, i, v)
		var pose: Vector3 = host.fighter_pose(i, a)
		var wx: float = host.fighter_x(i, a)
		var vx: float = SimWrap.sdx(cam_x, wx)
		v.depth = host.fighter_z(i, a)
		v.sag = mats.sag(vx, v.depth)
		if _tiles != null:
			_tiles.unseen = absf(vx) > cam_rig.half_width(vp.x, v.depth - focus_z) * RenderLook.OTHER_VIEW_MARGIN + RenderLook.OTHER_VIEW_PAD   # (the other fights' bodies aren't drawn past it: _draw_others)
			v.sag -= _tiles.body_lift(S, wx, pose.y, v.depth, host.ground_under(i, a)) * _roof_lift(S, i, pose.y)   # the body offset: he stands on what this pane draws
		v.markers = markers and not host.intro_running()   # no head badge before the clock: UI's HUD is hidden too
		# The intro: a fighter is out of sight until his fall starts (the sim holds him high above his spot until
		# then), and so is his shadow on the ground he will land on.
		v.visible = not host.intro_held(i)
		v.hit_white_T = host.hit_flash_T[i] if i < host.hit_flash_T.size() else -INF
		v.hit_quiet_T = host.hit_quiet_T[i] if i < host.hit_quiet_T.size() else -INF
		v.beam_lit_T = host.beam_lit_T[i] if i < host.beam_lit_T.size() else -INF
		v.beam_lit_white = i < host.beam_lit_white.size() and bool(host.beam_lit_white[i])
		v.update(S, S.fighters[i], pose, vx, cam.z)
		_place_shadow(S, i, wx, vx + v.jolt_x, pose.y, v.depth, v.visible)
		if _tiles != null:
			_tiles.unseen = false
	if SimHost.draw_others:
		_draw_others(host, a, cam_x, cam, vp)
	lap = RenderFrameParts.lap("the bodies", lap)
	_occlusion(S, cam_x, vp)
	_lane_cues(host, a)
	_pair_mark(host, a)
	_sky_react(host, cam_x)
	lap = RenderFrameParts.lap("see-through houses, lane marks", lap)
	_drawing = self   # VFX's clear query is this pane's while its effects are drawn
	vfx_layer.update(host, a, cam_x, cam.z, vp.x)
	_drawing = null
	beams.update(S, cam_x, cam.z, host)
	particles.deep = S.depthOn
	particles.widen = cam_rig.half_width(vp.x) / maxf(cam_rig.dist, 1.0) if S.depthOn else 0.0
	ParticleView.owner_drawn_only = S.fallOn   # the fall flight: an away view (a carried or landed body's, where it was last drawn) owns no after-image
	particles.update(host.fxv, host.impact, cam_x, cam.z, cam_rig.half_width(vp.x, RenderLook.Z_PARTICLES - focus_z), fighter_views)
	RenderFrameParts.lap("effects, beams, particles", lap)


## Stars high up (SkyDrive.stars_up): asked again when the hour or the height has moved. Off, nothing here touches the sky.
func _stars(space: float) -> void:
	_stars_space = space
	if SkyDrive.high_on or _stars_up:
		_stars_up = SkyDrive.high_on
		_sky_mat.set_shader_parameter("star_low", SkyDrive.stars_up(_stars_hour, _stars_thin, space))
		_sky_mat.set_shader_parameter("star_px", SkyDrive.HIGH_PX if _stars_up else Vector2.ZERO)


## The dynamic sky for this pane's camera (render/core/sky_drive.gd; docs/rendering/dynamic-sky.md): the four bands'
## colours for its place round the planet, the drift and the mood, rate limited, to the sky and to every material that
## fogs toward it; the stars' strength; and the glow of up to two wrecked towns on its screen.
func _sky_drive(host: SimHost, a: float, cam_x: float) -> void:
	var t_now: float = (float(host.ticks) + a) * SimConst.DT
	var lead_st: Dictionary = sky_lead._sky_st if sky_lead != null and sky_lead != self else {}
	# The sky goes with the camera (Camera's split plan): a pane that was not being drawn leads off from the lead's sky, not a snap to its own.
	if not lead_st.is_empty() and (_sky_st.is_empty() or is_nan(float(_sky_st.get("t", NAN))) or t_now - float(_sky_st.t) > 0.5 or t_now < float(_sky_st.t)):
		_sky_st = lead_st.duplicate(true)
	var out: Dictionary = host.sky.pane(_sky_st, cam_x, t_now)
	var cols: Array = out.cols
	var star_low: float = out.star_low
	var sp: float = float(_sky_st.p)
	_stars_thin = float(_sky_st.get("star_thin", 1.0))
	var mixing: bool = not lead_st.is_empty() and sky_own < 1.0 and lead_st.has("cols")
	if mixing:   # the lead's colours, blended toward this pane's own as the panes open; at sky_own 0 the lead's to the bit
		cols = []
		for bi in range(4):
			cols.append((lead_st.cols[bi] as Color).lerp(out.cols[bi], sky_own))
		star_low = lerpf(float(lead_st.star_low), out.star_low, sky_own)
		sp = float(lead_st.p) + (fposmod(sp - float(lead_st.p) + 0.5, 1.0) - 0.5) * sky_own
	if out.changed or mixing or _sky_mixed:
		for bi in range(4):
			_sky_mat.set_shader_parameter(SkyDrive.UNIFORMS[bi], cols[bi])
			mats.set_sky(SkyDrive.UNIFORMS[bi], cols[bi])
		_sky_mat.set_shader_parameter("star_low", star_low)
		_sky_mat.set_shader_parameter("star_turn", RenderLook.STAR_TURN * sp)
		_stars_hour = star_low
		_stars(_stars_space)
	_sky_mixed = mixing
	if host.sky.world != _wl_seen:   # the world's light, one for every pane (SkyDrive._light)
		_wl_seen = host.sky.world
		planet.set_world_light(host.sky.world, host.sky.win)
		_wl_body = host.sky.world[RenderLook.WORLD_LAYERS.find("bodies")]
	for v in fighter_views:
		v.set_world_light(_wl_body)
	for v in fallen_views:
		v.set_world_light(_wl_body)
	# A town's glow comes into view over at least SKY_GLOW_IN_S, however fast the camera brings the town onto the
	# screen, and leaves the same way; a pane that was not being drawn starts from what is in front of it.
	var now: float = (float(host.ticks) + a) * SimConst.DT
	var gdt: float = now - _glow_t
	var snap: bool = is_nan(gdt) or gdt < 0.0 or gdt > 0.5
	_glow_t = now
	var glows: Array = [Vector4(0.0, 0.0, -1.0, 0.0), Vector4(0.0, 0.0, -1.0, 0.0)]
	var n: int = 0
	for ti in range(host.sky.towns.size()):
		var tw: Dictionary = host.sky.towns[ti]
		var at := Vector3(SimWrap.sdx(cam_x, float(tw.x)), 0.0, 0.0)
		var on: float = _on_screen(at) if float(tw.glow) > 0.004 else 0.0
		var seen: float = on if snap else move_toward(float(_glow_seen.get(ti, 0.0)), on, gdt / RenderLook.SKY_GLOW_IN_S)
		_glow_seen[ti] = seen
		var w: float = float(tw.glow) * minf(seen, on)   # never more than is on the screen now
		if w > 0.0 and n < 2:
			var d: Vector3 = (at - cam_rig.position).normalized()
			glows[n] = Vector4(d.x, d.y, d.z, w)
			n += 1
	if n > 0 or _sky_glows > 0:
		_sky_mat.set_shader_parameter("sky_glow", glows)
	_sky_glows = n


## The foreground rule's reading near the lens (RenderLook.FORE_FAR): the fighter plane's lowest ground and top within
## FORE_LOW_REACH half widths of this pane's camera, and how far the camera travels along x a tick, each eased over
## FORE_LOW_S of match time (a new match or a seek takes them at once). Presentation only: it reads the sim's profile.
func _fore_low(host: SimHost, a: float, cam_x: float, vp: Vector2) -> void:
	var S: SimState = host.S
	var t: float = (float(host.ticks) + a) * SimConst.DT
	var dt: float = t - _fl_t
	if not is_nan(_fl_t) and dt == 0.0:
		return   # the same instant again (a frozen tick)
	var reach: float = RenderLook.FORE_LOW_REACH * cam_rig.half_width(vp.x)
	var nc: int = SimConst.NC
	var c0: int = int(floor((cam_x - reach) / SimConst.COL))
	var c1: int = int(ceil((cam_x + reach) / SimConst.COL))
	var lo_g: float = INF
	var lo_t: float = INF
	for c in range(c0, c1 + 1):
		var i: int = posmod(c, nc)
		var gy: float = S.base[i] + S.deform[i]
		var wd: float = S.water[i]
		lo_g = minf(lo_g, gy)
		lo_t = minf(lo_t, gy + (wd if wd >= WorldWater.MIN_DEPTH else 0.0))
	var sweep: float = 0.0
	if is_nan(_fl_x) or dt < 0.0 or dt > 0.5:
		fore_low = Vector2(lo_g, lo_t)
		fore_sweep = 0.0
	else:
		sweep = absf(SimWrap.sdx(_fl_x, cam_x)) / dt * SimConst.DT
		var k: float = clampf(dt / RenderLook.FORE_LOW_S, 0.0, 1.0)
		fore_low = fore_low.lerp(Vector2(lo_g, lo_t), k)
		fore_sweep = lerpf(fore_sweep, sweep, k)
	_fl_x = cam_x
	_fl_t = t
	planet.set_fore_low(fore_low.x, fore_low.y, fore_sweep)


## How far what this pane's view passes is calmed, 0 to 1, behind the fighters' line and in front of it (RenderLook.CALM_FAST): by where the last frame's places are in this one's picture,
## so a camera that travels, climbs or zooms all count, and in a split by how fast the pane's own fighter has just been sent (or the other's, while it opens), which is how fast the view is about to go. By match time,
## evenly: on over a few ticks, off slowly. A second pane begins with the first pane's, whose picture was the whole screen's until then, and as the split closes its calm becomes the
## first pane's again, so the town has one tone at the divider when they join. Presentation only.
func _town_run(host: SimHost, a: float, cam_x: float) -> Vector2:
	if not (flash_calm and RenderSeeThrough.calm):
		_town_t = NAN
		town_run = Vector2.ZERO
		return town_run
	var t: float = (float(host.ticks) + a) * SimConst.DT
	var dt: float = t - _town_t
	var lead: PaneWorld = sky_lead if sky_lead != self else null
	var by: Vector3 = slide_at - _town_at if not is_nan(_town_t) else Vector3.ZERO   # the slide camera's own move since the last picture: a place moved by as much stands where the view without it would have it
	var x_own: float = cam_x if slide_at.x == 0.0 else SimWrap.wrap(cam_x - slide_at.x)
	_town_at = slide_at
	var gone: int = host.ticks - int(_town_x[0])
	if gone < 0 or gone > 6:
		_town_x = [host.ticks, x_own, 0.0, 0.0]
	elif gone > 0:
		var far: float = absf(SimWrap.sdx(_town_x[1], x_own)) / float(gone)
		_town_x = [host.ticks, x_own, far, maxf(far - float(_town_x[2]), 0.0)]
	if is_nan(_town_t) or dt < 0.0 or dt > 0.1:
		town_run = Vector2.ZERO   # a new match, a seek, or a pane that comes on
		_town_rest = Vector2.ZERO
		_town_goal = Vector2.ZERO
		_town_pts = []
		_town_own = 1.0
		if lead != null and not is_nan(lead._town_t):
			town_run = lead.town_run
			_town_goal = lead._town_goal
			_town_pts = lead._town_pts
			_town_pic = lead._town_pic
			_town_mid = lead._town_mid
			dt = SimConst.DT
	if dt > 0.0 and not _town_pts.is_empty():
		var px := Vector2.ZERO
		for i in range(_town_pts.size()):
			var p: Vector3 = _town_pts[i]
			px[i >> 1] = maxf(px[i >> 1], _pic(Vector3(SimWrap.sdx(cam_x, p.x) + by.x, p.y + by.y, p.z + by.z)).distance_to(_town_pic[i]) / maxf(dt / SimConst.DT, 0.25))
		if px.x < RenderLook.CALM_FAST_CUT:
			var way: float = SimWrap.sdx(_town_pts[0].x, cam_x) - by.x
			var f = host.S.fighters[own] if calm_ahead and own >= 0 else null
			if f != null and f.state != "launched" and apart < 1.0:
				f = host.S.fighters[1 - own]   # as the split opens the other half's view leaves too
			if calm_ahead and own < 0:   # one view: it goes after either of them, or opens as a split, once he is sent hard enough (Camera's own limit)
				for g in host.S.fighters.slice(0, 2):
					if g.state == "launched" and Vector2(g.vx, g.vy).length() >= CamParams.LAUNCH_MIN_SPEED:
						f = g
			if f != null and f.state == "launched":
				way = f.vx
				for k in range(2):
					var z: float = RenderLook.CALM_FAST_Z[k]
					px[k] = maxf(px[k], (_pic(Vector3(f.vx * SimConst.DT, cam_rig.position.y + f.vy * SimConst.DT, minf(z, 0.4 * cam_rig.position.z))) - _pic(Vector3(0.0, cam_rig.position.y, minf(z, 0.4 * cam_rig.position.z)))).length())
			var was: float = maxf(town_run.x, town_run.y)
			for k in range(2):
				var from: Vector2 = RenderLook.CALM_FAST * (RenderLook.CALM_FAST_FRONT if k == 1 else 1.0)
				if calm_ahead and px[k] >= from.x * 0.5:   # a view that gathers speed is taken at the speed it is about to have
					px[k] += RenderLook.CALM_FAST_AHEAD * _town_x[3] * 360.0 / (tan(deg_to_rad(cam_rig.fov) * 0.5) * (cam_rig.position.z - minf(RenderLook.CALM_FAST_Z[k], 0.4 * cam_rig.position.z)))
				var want: float = smoothstep(from.x, from.y, px[k])
				_town_rest[k] = 0.0 if want >= _town_goal[k] else _town_rest[k] + dt
				if want > _town_goal[k]:
					_town_goal[k] = move_toward(_town_goal[k], want, dt / RenderLook.CALM_FAST_IN_S)   # (a jolt of a tick or two hardly counts)
				elif _town_rest[k] > RenderLook.CALM_FAST_HOLD_S:   # two bursts close together are one: it doesn't come and go between them
					_town_goal[k] = want
				town_run[k] = move_toward(town_run[k], _town_goal[k], dt * lerpf(RenderLook.CALM_FAST_SOFT, 1.0, smoothstep(from.y, 2.0 * from.y, px[k])) / RenderLook.CALM_FAST_IN_S if _town_goal[k] > town_run[k] else dt / RenderLook.CALM_FAST_OUT_S)
			if was <= 0.0 and maxf(town_run.x, town_run.y) > 0.0 and planet.tile_field != null:
				_town_mid = _ground_mid(cam_x, focus_z, signf(way), host.S.frame)
	if dt != 0.0:
		_town_t = t
		_town_pts = []
		_town_pic = []
		var hh: float = 0.5 * cam_rig.half_width(720.0)
		for z in [RenderLook.CALM_FAST_Z.x, minf(RenderLook.CALM_FAST_Z.y, 0.4 * cam_rig.position.z)]:   # (never at the lens)
			for dx in [-hh, hh]:
				_town_pts.append(Vector3(SimWrap.wrap(cam_x + dx), cam_rig.position.y, z))
				_town_pic.append(_pic(Vector3(dx, cam_rig.position.y, z)))
	if lead == null:
		return town_run
	_town_own = minf(_town_own, sky_own) if sky_own < _town_sep else maxf(_town_own, sky_own)
	_town_sep = sky_own
	return lead.town_run.lerp(town_run, _town_own)


## The ground under this pane's calm. A view that moves fast only brings down what is brighter; a throw takes all of it to the middle tone, up or down, since a groove is dark and pale earth in layers.
## Whichever begins it keeps it: a blow in a view that is calm already changes nothing on the ground but how far the calm is on. From a still view a throw takes what is pale down as fast as he
## leaves, and only then brings what is dark up, over CALM_EARTH_TICKS; once he has landed the ground goes over to the view's rule as his calm would have gone (CALM_THROW_BACK). By match time.
func _earth_calm(host: SimHost, a: float, view: float, thrown: float, tone: float) -> void:
	if not (flash_calm and RenderSeeThrough.calm):
		_earth_t = NAN
		planet.set_run(thrown, _run_mid)
		return
	var lead: PaneWorld = sky_lead if sky_lead != self else null
	var t: float = (float(host.ticks) + a) * SimConst.DT
	var n: float = (t - _earth_t) / SimConst.DT   # ticks since the last frame
	if is_nan(_earth_t) or n < 0.0 or n > 6.0:   # a new match, a seek, or a pane that comes on
		_earth = [0.0, 0.0, 1.0, 0.2]
		_earth_own = false
		n = 1.0
		if lead != null and not is_nan(lead._earth_t):
			_earth = lead._earth.duplicate()
			_earth_own = lead._earth_own
			_earth_mid = lead._earth_mid
			_earth_thrown = lead._earth_thrown
			n = 0.0
	_earth_t = t
	var was: float = _earth[0]
	var want: float = maxf(thrown, view)
	if was <= 0.0:
		_earth_own = thrown > 0.0
		_earth_mid = _run_mid
		_earth = [want, 0.0 if _earth_own else 1.0, 1.0, _run_mid if _earth_own else tone * RenderLook.CALM_EARTH]
	else:
		var step: float = n / RenderLook.CALM_EARTH_TICKS
		_earth_own = _earth_own and thrown >= _earth_thrown
		_earth[0] = want if _earth_own else minf(want, maxf(view, was + step))
		if view > 0.0 and thrown < 1.0 and not _earth_own:
			_earth[1] = move_toward(_earth[1], 1.0, n / RenderLook.CALM_THROW_BACK)
		if _earth[0] <= was or _earth[1] > 0.0:
			_earth[2] = move_toward(_earth[2], _earth[1], step)
		_earth[3] = move_toward(_earth[3], lerpf(_earth_mid, tone * RenderLook.CALM_EARTH, _earth[1]), n * RenderLook.CALM_EARTH_STEP)
	_earth_thrown = thrown
	if not calm_even:   # as it was: the rule changes in the tick he moves
		_earth = [want, 1.0 - thrown, view * (1.0 - thrown), lerpf(_run_mid, tone * RenderLook.CALM_EARTH, 1.0 - thrown)]
	_earth_out = _earth.duplicate()
	if lead != null and _town_own < 1.0:
		for i in range(4):
			_earth_out[i] = lerpf(lead._earth_out[i], _earth[i], _town_own)
	planet.set_run(_earth_out[0], _earth_out[3], _earth_out[2], _earth_out[1])


## The middle tone of the ground from here on along the way (on: 1 or -1), on the line and nearer the camera (RenderLook.CALM_THROW_AHEAD, _NEAR).
func _ground_mid(x: float, z: float, on: float, frame) -> float:
	var mid: float = 0.0
	for q in range(6):
		mid += RenderBiomeLook.mid_y(planet.tile_field.palette_at(planet.tile_field.dir_at(x + on * RenderLook.CALM_THROW_AHEAD * float(q % 3), z + (RenderLook.CALM_THROW_NEAR if q > 2 else 0.0), frame))) / 6.0
	return mid


## Where a place is in this pane's picture, in pixels at 720 lines from its middle (x across from the camera, y up, z in depth).
func _pic(at: Vector3) -> Vector2:
	var p: Vector3 = cam_rig.global_transform.affine_inverse() * at
	return Vector2(p.x, p.y) * 360.0 / (tan(deg_to_rad(cam_rig.fov) * 0.5) * maxf(-p.z, 1.0))


## The pan haze (RenderLook.PAN_HAZE_*; docs/rendering/flash-sources.md): how fast this pane's camera travels along the
## ground, in screen widths a second of match time, eased in quickly and out slowly, for building.gdshader. A facade
## that sweeps past flips its window grid and its edge against the sky many times a second; hazed, it does not.
## Presentation only: it reads the camera this pane was given and writes a shader parameter.
func _pan_haze(host: SimHost, a: float, cam_x: float, vp: Vector2) -> void:
	var t: float = (float(host.ticks) + a) * SimConst.DT
	var dt: float = t - _pan_t
	var ground: Color = RenderLook.col(RenderLook.BIOME[WorldBiomes.biomeAt(SimWrap.wrap(cam_x))])
	if is_nan(_pan_x) or dt < 0.0 or dt > 0.5:
		pan_haze = 0.0   # a new match, or a seek
		pan_whip = 0.0
		_pan_ground = ground
	elif dt > 0.0:
		_pan_ground = _pan_ground.lerp(ground, clampf(dt / RenderLook.PAN_HAZE_OUT_S, 0.0, 1.0))
		var speed: float = absf(SimWrap.sdx(_pan_x, cam_x)) / maxf(2.0 * cam_rig.half_width(vp.x), 1.0) / dt
		if speed < RenderLook.PAN_HAZE_CUT:
			var want: float = smoothstep(RenderLook.PAN_HAZE_FROM, RenderLook.PAN_HAZE_FULL, speed) if pan_haze_on else 0.0
			pan_haze = move_toward(pan_haze, want, dt / (RenderLook.PAN_HAZE_IN_S if want > pan_haze else RenderLook.PAN_HAZE_OUT_S))
			var whip: float = smoothstep(RenderLook.PAN_WHIP.x, RenderLook.PAN_WHIP.y, speed) if RenderLook.PAN_WHIP_ON else 0.0
			pan_whip = move_toward(pan_whip, whip, dt / (RenderLook.PAN_HAZE_IN_S if whip > pan_whip else RenderLook.PAN_HAZE_OUT_S))
	else:
		return   # the same instant again (a frozen tick): nothing moves
	_pan_x = cam_x
	_pan_t = t
	mats.set_haze(pan_haze, _pan_ground, pan_whip)


## A pane's cut-away request for this frame, from Camera's frame: its `cutaway` a pane (request, only, radius_px), with
## `cut` set when its `clear` a pane says the picture has cut (docs/camera/city-in-depth.md section 3): on that frame
## the patch, the stubs, the lobbies and the towers' shares are at their targets. The rest of `clear` is not read yet.
## The dictionary given is not changed.
static func request(cutaway_i: Dictionary, clear_i) -> Dictionary:
	if clear_i is Dictionary and bool((clear_i as Dictionary).get("cut", false)) and not bool(cutaway_i.get("cut", false)):
		var r: Dictionary = cutaway_i.duplicate()
		r["cut"] = true
		return r
	return cutaway_i


## see-through: where a body thrown fast will be over the next GHOST_AHEAD_S. What he will pass behind there opens before it comes into the picture
## (one that came in solid and opened there flashed, a wall's width of it at a time), and only then: _occlusion leaves what is in the picture alone.
static func _thrown(S: SimState, chest: Array, who: Array) -> Array:
	var pts: Array = []
	for i in who:
		var f = S.fighters[i]
		if f.hd != null and int(f.hd.kind) != 0:
			continue   # (a pack's body)
		var v := Vector3(f.vx, f.vy, 0.0)
		if v.length() < RenderLook.GHOST_AHEAD_V:
			continue
		var go: Vector3 = v * RenderLook.GHOST_AHEAD_S
		var parts: int = clampi(ceili(go.length() / RenderLook.GHOST_AHEAD_STEP), 1, 10)
		for m in range(1, parts + 1):
			pts.append(chest[i] + go * (float(m) / parts))
	return pts


## ... and with a hole for each player (RenderSeeThrough.own), as the lens will see him there, because it flies along with him: [the lens, his feet] at each step ahead, both carried round the planet's middle.
## (Seen from where the lens is now, a house well off his way opened for nobody.)
func _flight(S: SimState, i: int, c: Vector3, eye: Vector3) -> Array:
	var f = S.fighters[i]
	var v := Vector2(f.vx, f.vy)
	if v.length() < RenderLook.GHOST_AHEAD_V or (f.hd != null and int(f.hd.kind) != 0):
		return []
	var r: float = _tiles._reff if _tiles._reff > 0.0 else _tiles.field.R
	var go: Vector2 = v * RenderLook.GHOST_AHEAD_S
	var parts: int = clampi(ceili(go.length() / RenderLook.GHOST_AHEAD_STEP), 1, 10)
	var out: Array = []
	for m in range(1, parts + 1):
		var on: Vector2 = go * (float(m) / parts)
		var up := Vector3(0.0, r + on.y, 0.0)
		var turn := Basis(Vector3(0.0, 0.0, 1.0), -on.x / r)
		out.append([turn * (eye + up) - Vector3(0.0, r, 0.0), turn * (c - Vector3(0.0, 0.45 * FighterView.HEIGHT, 0.0) + up) - Vector3(0.0, r, 0.0)])
	return out


## see-through: while two beams meet, the whole stretch between their fighters, in every half and from the first tick: the lens pulls back and
## across to show the struggle, and a tower that came into the picture solid hid it and flashed as it opened.
static func _struggle(S: SimState, chest: Array) -> Array:
	var pts: Array = []
	var c = S.game.clash
	var ia: int = S.fighters.find(c.A) if c != null else -1
	if ia >= 0 and ia < chest.size():
		var to := Vector3(SimWrap.sdx(c.A.x, c.D.x), c.D.y - c.A.y, c.D.z - c.A.z)
		var parts: int = clampi(ceili(to.length() / RenderLook.GHOST_AHEAD_STEP), 1, 12)
		for m in range(1, parts):
			pts.append(chest[ia] + to * (float(m) / parts))
	return pts


## The points of a player's body that a building in front of them must not hide: their middle, head, feet and each side as drawn, and the side they move toward where it will be OWN_AHEAD_S from now.
func _body_points(S: SimState, i: int, c: Vector3) -> Array:
	var h: float = 0.45 * FighterView.HEIGHT
	var f = S.fighters[i]
	var go: Vector3 = (Vector3(f.vx, f.vy, 0.0) * RenderLook.OWN_AHEAD_S).limit_length(RenderLook.OWN_AHEAD_MOST)
	return [c, c + Vector3(0.0, h, 0.0), c - Vector3(0.0, h, 0.0), c + Vector3(h, 0.0, 0.0), c - Vector3(h, 0.0, 0.0), c + go + go.normalized() * h]   # (with only the middle's place, the arm in front got there while the house was still opening)


## see-through: the slots whose bodies a building must not hide: the players, and in a Pile-On the one each of them is fighting. Never the rest of the pack: with ten of it about, half a street stood open.
static func _watched(S: SimState, n: int) -> Array:
	var out: Array = []
	for i in range(mini(n, S.fighters.size())):
		if S.fighters[i].hd == null or int(S.fighters[i].hd.kind) == 0:
			out.append(i)
	if S.hordeOn:
		for i in out.duplicate():
			var t: int = int(S.horde.mark[i]) if i < S.horde.mark.size() and DirHorde.hasTarget(S.fighters[i]) else -1
			if t >= 0 and t < n and not out.has(t):
				out.append(t)
	return out


## see-through: the houses that hide the body the picture has gone over to (follows). Looked at by itself, so the players' own houses are asked for and opened as they'd be without it, and in four turns, one a tick: first which
## houses can be in the way, then a third of those each. So a house opens up to four ticks later than for a player, and one that no longer hides the body is let go of as late.
func _look_also(S: SimState, c: Vector3, eye: Vector3, cam_x: float, aim: int) -> Dictionary:
	if follows != _also_of:
		_also = {}
		_also_near = []
		_also_turn = 0
		_also_at = -1
		_also_of = follows
	if follows < 0 or S.tick == _also_at:
		return _also
	var us: int = Time.get_ticks_usec()
	_also_at = S.tick
	var turn: int = _also_turn % 4
	_also_turn += 1
	var pts: Array = _body_points(S, follows, c)
	if turn == 0:
		_also_near = planet.in_way(S, _tiles, eye, cam_x, pts)
		for bi in _also.keys():
			if not _also_near.has(bi):
				_also.erase(bi)
	else:
		for q in range(turn - 1, _also_near.size(), 3):
			var bi: int = _also_near[q]
			if bi != aim and planet.covers(S, _tiles, eye, cam_x, bi, pts, RenderLook.OWN_NEAR):   # (the house it's thrown at stays whole)
				_also[bi] = true
			else:
				_also.erase(bi)
	also_us = Time.get_ticks_usec() - us
	return _also


## Keep the fighters in view behind buildings, by this pane's method. Either way a building counts as in front of a
## fighter when it stands between this pane's camera and his chest, and the building a launched fighter is aimed at
## stays whole (its cut floors show him inside).
## The hole: a dithered circle around each fighter, cutting whatever of a building is nearer the camera than he is. It
## is always there, so a wall is eaten as he passes behind it and nothing pops. When both fighters are in view within
## HOLE_JOIN of the screen's width and buildings are in front of at least two of the three points (each fighter and
## the point between them), each hole stretches to the other fighter, so one opening shows both and the gap between
## them. A fighter behind a wall and one out in the open keep two round holes.
## The stub: the buildings near a fighter's sight line, and those in front of the stretch between two fighters in view
## together, sink to low stubs and stand again when no longer in the way.
func _occlusion(S: SimState, cam_x: float, vp: Vector2) -> void:
	var n: int = fighter_views.size()
	var eye: Vector3 = cam_rig.position
	var on: bool = bool(cutaway.get("request", true))
	var only: int = int(cutaway.get("only", -1))
	if bool(cutaway.get("cut", false)):
		# Camera's cut flag: nothing eases across a cut. The patch, the stubs and the open floors are at their targets
		# on this frame.
		planet.snap_stubs()
		planet.snap_open()
		_patch_t = -1.0
		_join_t = -1.0
	var chest: Array = []
	var px: Array = []
	var tall := PackedFloat32Array()
	var seen: Array = []
	var aim := PackedInt32Array()
	var near_view := Rect2(-0.25 * vp, 1.5 * vp)
	var xa: float = eye.x
	var xb: float = eye.x
	var z_min: float = INF
	for i in range(n):
		var v: FighterView = fighter_views[i]
		var c: Vector3 = v.position + Vector3(0.0, FighterView.HEIGHT * 0.5, 0.0)
		var vis: bool = not cam_rig.is_position_behind(c) and not (S.hordeOn and S.fighters[i].out)   # (the horde: an away body is not drawn)
		var p: Vector2 = cam_rig.unproject_position(c) if vis else Vector2.ZERO
		vis = vis and near_view.has_point(p)
		chest.append(c)
		px.append(p)
		tall.append(absf(cam_rig.unproject_position(v.position + Vector3(0.0, FighterView.HEIGHT, 0.0)).y - cam_rig.unproject_position(v.position).y) if vis else 0.0)
		seen.append(vis)
		var f = S.fighters[i]
		aim.append(int(f.aimB) if int(f.aimB) >= 0 and int(f.aimB) < S.buildings.size() else -1)
		if aim[i] < 0 and WorldBrunt.roofOn():
			aim[i] = _roof_aim(S, i)   # the house a roof send put him into: kept whole, as an aimed building is
			if RenderSeeThrough.own and _tiles != null and RenderSeeThrough.acts(S) and String(f.state) != "launched":
				aim[i] = -1   # (once his flight is over he's in it like anyone else)
		if vis:
			xa = minf(xa, c.x)
			xb = maxf(xb, c.x)
			z_min = minf(z_min, c.z)
	if RenderTileGround.on and not S.depthOn and not planet._stub_tex.is_empty():
		var bodies: Array = []
		for i in range(n):
			if not (S.hordeOn and S.fighters[i].out):
				bodies.append([chest[i], S.fighters[i].vx])
		planet.fore_houses(S, _tiles if _tiles != null and RenderSeeThrough.near and RenderSeeThrough.acts(S) else null, eye, cam_x, cam_rig.half_width(vp.x), bodies)
	var cand: Array = planet.occluder_candidates(S, cam_x, xa, xb, z_min, RenderLook.STUB_MARGIN) if z_min < INF else []
	occluded.resize(n)
	for i in range(n):
		occluded[i] = seen[i] and not cand.is_empty() and planet.occluders(S, cand, eye, cam_x, chest[i], RenderLook.OCCL_MARGIN, aim[i], {})
	var pair: bool = n == 2 and only < 0 and seen[0] and seen[1] and (px[0] as Vector2).distance_to(px[1]) < RenderLook.HOLE_JOIN * vp.x
	# The stubs.
	var want: Dictionary = {}
	if on and occlusion == OCCL_STUB and not cand.is_empty():
		for i in range(n):
			if seen[i] and (only < 0 or only == i):
				planet.occluders(S, cand, eye, cam_x, chest[i], RenderLook.STUB_MARGIN, aim[i], want)
		if pair:
			var steps: int = clampi(int((chest[0] as Vector3).distance_to(chest[1]) / RenderLook.STUB_SPAN), 1, 8)
			for k in range(1, steps):
				planet.occluders(S, cand, eye, cam_x, (chest[0] as Vector3).lerp(chest[1], float(k) / steps), RenderLook.OCCL_MARGIN, -1, want)
			for bi in aim:
				want.erase(bi)
	# see-through (docs/rendering/pending/see-through; Orb's playtest 3, 6, 17): what may be taken out of the way is what stands between the
	# lens and a fighter in view, or the gap between two neighbouring ones on the screen, as the pose stands now. The front row was taken
	# whole under a big patch, and a swing re-poses its houses: behind the fighters they went too.
	var own: bool = RenderSeeThrough.own and not S.depthOn and _tiles != null and RenderSeeThrough.acts(S)   # each player's own hole, in what stands in front of them and in nothing else: no patch
	var los: Dictionary = {}
	if on and not own and not cand.is_empty():
		var by_x: Array = []
		for i in range(n):
			if seen[i] and (only < 0 or only == i):
				planet.occluders(S, cand, eye, cam_x, chest[i], RenderLook.STUB_MARGIN, aim[i], los)
				by_x.append(i)
		by_x.sort_custom(func(p, q): return (px[p] as Vector2).x < (px[q] as Vector2).x)
		for k in range(by_x.size() - 1):
			var c0: Vector3 = chest[by_x[k]]
			var c1: Vector3 = chest[by_x[k + 1]]
			var steps: int = clampi(int(c0.distance_to(c1) / RenderLook.STUB_SPAN), 1, 8)
			for m in range(1, steps):
				planet.occluders(S, cand, eye, cam_x, c0.lerp(c1, float(m) / steps), RenderLook.OCCL_MARGIN, -1, los)
		for bi in aim:
			los.erase(bi)
	# Row 0, the foreground: one patch for the whole action, and the buildings under a big one lowered.
	# With depth on the same patch works through every row in front of the action, and a tall building opens floors
	# (RenderLook.OPEN_*): the pane's own hole and stubs are for a match with depth off.
	var soft: Dictionary = {}
	var deep: bool = S.depthOn
	var front: Array = [] if own else _row0_patch(S, cam_x, vp, chest, seen, tall, soft, only, aim) if on and (deep or planet.has_row0()) else []
	if front.is_empty():
		patch = {}
		_patch_t = -1.0
	for bi in soft.keys():
		if not los.has(bi):
			soft.erase(bi)
	var who: Array = []      # own: the slots of the players whose holes they are,
	var body: Array = []     # ... each one's points that must be seen
	var near_b: Array = []   # ... and the buildings that can be in the way
	if own:
		for i in range(n):
			if who.size() < 2 and (S.fighters[i].hd == null or int(S.fighters[i].hd.kind) == 0):
				who.append(i)
				body.append(_body_points(S, i, chest[i]) if on and seen[i] else [])
	if on and own:
		# One question for a house's film and its holes: does it, as drawn, stand between the lens and one of the bodies watched (_watched)? (The stretches between neighbours opened houses that hid nobody.)
		var them: Array = _watched(S, n).filter(func(i: int) -> bool: return seen[i])
		var push: Array = _struggle(S, chest)
		var fly: Array = []
		var pts: Array = []
		var all: Array = push.duplicate()
		for i in them:
			fly.append(_flight(S, i, chest[i], eye))
			pts.append(body[who.find(i)] if who.has(i) else _body_points(S, i, chest[i]))
			all.append_array(pts.back())
			for e in fly.back():
				all.append_array(e)
		near_b = planet.in_way(S, _tiles, eye, cam_x, all)
		var los_b: Dictionary = {}
		var half: float = cam_rig.half_width(vp.x)
		for k in range(them.size()):
			var i: int = them[k]
			for bi in near_b:
				if bi != aim[i] and not los_b.has(bi) and planet.covers(S, _tiles, eye, cam_x, bi, pts[k], RenderLook.OWN_NEAR):   # (the house he's thrown at stays whole for him alone)
					los_b[bi] = true
			for bi in (near_b if not fly[k].is_empty() else []):   # what he is about to pass behind, before it comes into the picture
				if bi == aim[i] or los_b.has(bi) or planet.in_picture(S, _tiles, bi, eye, cam_x, half):
					continue
				for e in fly[k]:
					if planet.covers(S, _tiles, e[0], cam_x, bi, [e[1]], RenderLook.OWN_NEAR, 0.5 * RenderLook.GHOST_AHEAD_STEP):
						los_b[bi] = true
						break
		planet.occluders_bent(S, _tiles, eye, cam_x, push, RenderLook.STUB_MARGIN, Array(aim), los_b, false, near_b)
		if (follows >= 0 or _also_of >= 0) and not them.has(follows):
			var hides: Dictionary = _look_also(S, chest[follows] if follows >= 0 else Vector3.ZERO, eye, cam_x, aim[follows] if follows >= 0 else -1)
			for bi in (hides if follows >= 0 and seen[follows] else {}):
				los_b[bi] = true
		for bi in los_b:
			soft[bi] = 1.0
	elif on and not deep and _tiles != null and RenderSeeThrough.acts(S):
		# see-through over the tile ground's band (RenderSeeThrough): the band no longer brings a building down, so what stands in the way as the
		# ground draws it (bent, and turned in a swing: the plan's own test reads a pose the turn has moved) is the see-through model
		var pts: Array = []
		var on_x: Array = []
		for i in range(n):
			if seen[i] and (only < 0 or only == i or S.fighters[i].hd == null or int(S.fighters[i].hd.kind) == 0):   # (in a split, a half opens for every player in its view; a pack's body only in one picture)
				pts.append(chest[i])
				on_x.append(i)
		on_x.sort_custom(func(p, q): return (px[p] as Vector2).x < (px[q] as Vector2).x)
		var gaps: Array = []
		for k in range(on_x.size() - 1):
			var c0: Vector3 = chest[on_x[k]]
			var c1: Vector3 = chest[on_x[k + 1]]
			var steps: int = clampi(int(c0.distance_to(c1) / RenderLook.STUB_SPAN), 1, 8)
			for m in range(1, steps):
				gaps.append(c0.lerp(c1, float(m) / steps))
		pts.append_array(_struggle(S, chest))
		var los_b: Dictionary = {}
		planet.occluders_bent(S, _tiles, eye, cam_x, pts, RenderLook.STUB_MARGIN, Array(aim), los_b)
		planet.occluders_bent(S, _tiles, eye, cam_x, gaps, RenderLook.STUB_MARGIN, Array(aim), los_b, true)   # (a wall between two of them hides neither)
		var fly: Array = _thrown(S, chest, on_x)
		if not fly.is_empty():
			var los_a: Dictionary = {}
			planet.occluders_bent(S, _tiles, eye, cam_x, fly, RenderLook.STUB_MARGIN, Array(aim), los_a)
			for bi in los_a:
				if not planet.in_picture(S, _tiles, bi, eye, cam_x, cam_rig.half_width(vp.x)):
					los_b[bi] = true
		for bi in los_b:
			soft[bi] = 1.0
	var gone: Dictionary = {}
	if deep:
		want.clear()
		# Camera's near-clip rule (RenderLook.NEAR_CLIP): a building of the patch's kind too near the lens is not
		# something to open. Nearer than the first distance it is not drawn; nearer than the second it is its stub.
		for fc in planet.row0_faces(S, cam_x, cam_rig.half_width(vp.x) + 600.0, true):
			var d_lens: float = eye.z - float(fc[5])
			# see-through: the stub's distance takes only a building in the way (its see-through model); the first still takes any, in sight or
			# not, so the lens never stands inside a block's walls (Camera's caution, 2026-12-19)
			if d_lens < RenderLook.NEAR_CLIP.x or (d_lens < RenderLook.NEAR_CLIP.y and los.has(int(fc[0]))):
				soft[int(fc[0])] = 1.0
				if d_lens < RenderLook.NEAR_CLIP.x:
					gone[int(fc[0])] = true
	planet.set_stubs(S, want, soft, gone)
	if own:
		planet.set_own(S, _tiles, eye, cam_x, body, near_b)
	else:
		planet.no_own()
	_open_floors(S, cam_x, vp, aim)
	_clear_region(S, cam_x, cand, eye, chest, seen, front)
	# The holes.
	var holes: Array = []
	var inv: Transform3D = cam_rig.transform.affine_inverse()
	for i in range(n):
		if not on or occlusion != OCCL_HOLE or not seen[i] or (only >= 0 and only != i):
			holes.append([Vector3.ZERO, 0.0, 0.0, Vector3.ZERO, 0.0, 0.0])
			continue
		var r: float = float(cutaway.get("radius_px", 0.0))
		if r <= 0.0:
			r = maxf(RenderLook.HOLE_PX, RenderLook.HOLE_BODY * tall[i])
		var near: float = -(inv * (chest[i] as Vector3)).z - RenderLook.HOLE_GAP
		if aim[i] >= 0:
			var b = S.buildings[aim[i]]
			if b.d > 0.0:
				near = minf(near, -(inv * Vector3(SimWrap.sdx(cam_x, b.x), (chest[i] as Vector3).y, b.z + b.d * 0.5)).z - RenderLook.HOLE_GAP)
		holes.append([chest[i], r, near, chest[i], r, near])
	var join: bool = false
	if pair and on and occlusion == OCCL_HOLE and not cand.is_empty() and (occluded[0] or occluded[1]):
		var mid: bool = planet.occluders(S, cand, eye, cam_x, ((chest[0] as Vector3) + chest[1]) * 0.5, RenderLook.OCCL_MARGIN, -1, {})
		join = int(occluded[0]) + int(occluded[1]) + int(mid) >= 2
	var dt: float = clampf(PlanetView.tick_time(S) - _join_t, 0.0, 0.1) if _join_t >= 0.0 else 1.0e3
	_join_t = PlanetView.tick_time(S)
	_join = move_toward(_join, 1.0 if join else 0.0, dt / RenderLook.HOLE_JOIN_S)
	if _join > 0.0 and n == 2 and float(holes[0][1]) > 0.0 and float(holes[1][1]) > 0.0:
		# Each hole reaches toward the other fighter, its radius and its depth easing to his along the way.
		var e: float = _join * _join * (3.0 - 2.0 * _join)
		var r0: Array = [holes[0][1], holes[0][2]]
		var r1: Array = [holes[1][1], holes[1][2]]
		holes[0][3] = (chest[0] as Vector3).lerp(chest[1], e)
		holes[0][4] = lerpf(r0[0], r1[0], e)
		holes[0][5] = lerpf(r0[1], r1[1], e)
		holes[1][3] = (chest[1] as Vector3).lerp(chest[0], e)
		holes[1][4] = lerpf(r1[0], r0[0], e)
		holes[1][5] = lerpf(r1[1], r0[1], e)
	if deep:
		var none: Array = [Vector3.ZERO, 0.0, 0.0, Vector3.ZERO, 0.0, 0.0]
		holes = [front if not front.is_empty() else none, none]
	if own:   # (each cuts only the buildings open for it, by set_own's share; the wall he's behind may be nearer than his arms)
		holes = []
		for k in range(who.size()):
			var i: int = who[k]
			if not on or not seen[i]:
				holes.append([Vector3.ZERO, 0.0, 0.0, Vector3.ZERO, 0.0, 0.0])
				continue
			var r: float = float(cutaway.get("radius_px", 0.0))
			if r <= 0.0:
				r = maxf(RenderLook.HOLE_PX, RenderLook.HOLE_BODY * tall[i])
			var to: float = -(inv * (chest[i] as Vector3)).z + RenderLook.OWN_BACK
			holes.append([chest[i], r, to, chest[i], r, to])
	planet.set_holes(holes, front, deep)


## This pane's see-through region, for VFX's clear query (docs/vfx/depth.md section 4; clear_at): the patch's capsule on
## this pane's screen, if a building of the patch's kind stands in front of a fighter (the patch is then a window
## through it), and the face of every opened floor. None with depth off, or with nothing opened and nothing in front.
func _clear_region(S: SimState, cam_x: float, cand: Array, eye: Vector3, chest: Array, seen: Array, front: Array) -> void:
	_clear = {}
	if not S.depthOn or not patch.has("wa"):
		_clear_live.erase(self)
		return
	var hide: Dictionary = {}
	for i in range(chest.size()):
		if seen[i]:
			planet.occluders(S, cand, eye, cam_x, chest[i], RenderLook.OCCL_MARGIN, -1, hide)
	var cuts: bool = false
	for bi in hide:
		cuts = cuts or planet.takes_patch(bi)
	var rects: Array = []
	for f in planet.open_faces(S, cam_x):
		var r := Rect2()
		var n: int = 0
		for sx in [-0.5, 0.5]:
			for y in [float(f[3]), float(f[4])]:
				var w := Vector3(float(f[0]) + sx * float(f[1]), y, float(f[2]))
				if cam_rig.is_position_behind(w):
					continue
				var s: Vector2 = cam_rig.unproject_position(w)
				r = Rect2(s, Vector2.ZERO) if n == 0 else r.expand(s)
				n += 1
		if n == 4:
			rects.append(r)
	if not cuts and rects.is_empty():
		_clear_live.erase(self)
		return
	_clear = {"wa": patch["wa"], "wb": patch["wb"], "pa": patch["a"], "pb": patch["b"], "pr": patch["r"], "patch": cuts and not front.is_empty(), "rects": rects}
	if not _clear_live.has(self):
		_clear_live.append(self)


## What this pane's see-through region leaves to be seen of a thing at world point p that a building threw (glass,
## cladding, stage dust): 1 all of it, 0 none. A point at the fight's depth or behind it is always 1: the fight's own
## effects are never hidden. Nearer the camera than the fight, a point over an opened floor's face is 0, and one inside
## the patch fades out toward its middle as the patch's own edge does.
func clear_at(p: Vector3) -> float:
	if _clear.is_empty():
		return 1.0
	var v := Vector3(SimWrap.sdx(view_cam_x, p.x), p.y, p.z)
	var wa: Vector3 = _clear["wa"]
	var wb: Vector3 = _clear["wb"]
	var t: float = clampf((v.x - wa.x) / (wb.x - wa.x), 0.0, 1.0) if absf(wb.x - wa.x) > 1.0 else 0.5
	if v.z <= lerpf(wa.z, wb.z, t) + RenderLook.CLEAR_GAP or cam_rig.is_position_behind(v):
		return 1.0
	var s: Vector2 = cam_rig.unproject_position(v)
	for r in _clear["rects"]:
		if (r as Rect2).has_point(s):
			return 0.0
	if bool(_clear["patch"]):
		var a: Vector2 = _clear["pa"]
		var ab: Vector2 = (_clear["pb"] as Vector2) - a
		var u: float = clampf((s - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		return smoothstep(RenderLook.PATCH_EDGE.x, RenderLook.PATCH_EDGE.x + RenderLook.PATCH_EDGE.y, (s - a - ab * u).length() / maxf(float(_clear["pr"]), 0.001))
	return 1.0


## VFX's clear query (VfxHub.clear_query; main sets it in a match with depth on): the pane being drawn answers. Asked
## outside a draw (a thing about to be thrown), the most any pane with a region would show of it; 1 with none.
static func clear_query(p: Vector3) -> float:
	if _drawing != null:
		return _drawing.clear_at(p)
	var best: float = -1.0
	for pw in _clear_live:
		if is_instance_valid(pw):
			best = maxf(best, (pw as PaneWorld).clear_at(p))
	return best if best >= 0.0 else 1.0


## The towers' lobbies (RenderLook.OPEN_*; Orb, 2026-10-12): with depth on, every tower with a lobby
## (PlanetView.opens) standing between this pane's camera and the line of the patch's capsule is asked two things.
## Is the action seen under its lobby's ceiling (the sight line to a fighter's feet passes under it): then the lobby
## opens. Is it seen over the ceiling (the sight line to OPEN_HEAD above his head passes over it): then the tower takes
## its share of the patch, as a low building does. The capsule is the patch's own as drawn (both fighters, the gap, what
## is travelling), so the two follow one action. A tower answers for the line itself (within OPEN_SIDE), not for the
## room the patch leaves round it: a pair standing clear in an avenue opens neither corner. No patch (no fighter in
## view, or Camera's request off): nothing is asked, and lobbies shut and shares fall after their holds. The building a
## launched fighter is aimed at stays whole. Presentation only.
func _open_floors(S: SimState, cam_x: float, vp: Vector2, aim: PackedInt32Array) -> void:
	if not S.depthOn:
		return
	var want: Dictionary = {}
	var left: float = -1.0
	var patch_px := Vector2.ZERO
	if patch.has("wa"):
		var eye: Vector3 = cam_rig.position
		var wa: Vector3 = patch["wa"]
		var wb: Vector3 = patch["wb"]
		var r: float = float(patch["wr"])
		left = float(patch["left"])
		patch_px = Vector2((patch["a"] as Vector2).distance_to(patch["b"]), float(patch["r"]))
		var feet: float = 0.5 * FighterView.HEIGHT
		var head: float = 0.5 * FighterView.HEIGHT + RenderLook.OPEN_HEAD
		for bi in planet.occluder_candidates(S, cam_x, minf(eye.x, minf(wa.x, wb.x) - r), maxf(eye.x, maxf(wa.x, wb.x) + r), minf(wa.z, wb.z), 0.0):
			if not planet.opens_floors(bi) or aim.has(bi):
				continue
			var span: Vector2 = planet.lobby_span(S, bi)
			if span == Vector2.ZERO:
				continue
			var ceil_y: float = span.y - RenderLook.OPEN_BEAM
			var b = S.buildings[bi]
			var zd: Vector2 = PlanetView._depth(b)
			var zf: float = zd.x + zd.y * 0.5
			var bx: float = SimWrap.sdx(cam_x, b.x)
			var hit: bool = false
			var under: bool = false
			var over: bool = false
			for k in range(7):
				var p: Vector3 = wa.lerp(wb, float(k) / 6.0)
				if zf <= p.z + 1.0 or eye.z - p.z < 1.0:
					continue   # the building does not stand in front of this part of the action
				for zface in [zf, maxf(zd.x - zd.y * 0.5, p.z)]:
					var s: float = (zface - p.z) / (eye.z - p.z)
					if absf(p.x + (eye.x - p.x) * s - bx) > 0.5 * b.w + RenderLook.OPEN_SIDE * (1.0 - s):
						continue
					hit = true
					under = under or lerpf(p.y - feet, eye.y, s) < ceil_y
					over = over or lerpf(p.y + head, eye.y, s) > ceil_y
			if hit:
				# The pixels a unit of its height covers on this pane's screen: its face's width in view, times the scale there.
				var c0: Vector2 = cam_rig.unproject_position(Vector3(bx - 0.5 * b.w, eye.y, zf))
				var c1: Vector2 = cam_rig.unproject_position(Vector3(bx + 0.5 * b.w, eye.y, zf))
				var wpx: float = maxf(minf(c1.x, vp.x) - maxf(c0.x, 0.0), 0.0)
				var ppu: float = absf(cam_rig.unproject_position(Vector3(bx, eye.y + 100.0, zf)).y - cam_rig.unproject_position(Vector3(bx, eye.y, zf)).y) / 100.0
				want[bi] = Vector3(1.0 if under else 0.0, 1.0 if over else 0.0, maxf(wpx * ppu, 0.001))
	if near_lobbies:
		# Camera's rule for a near tower (2026-10-13): its dolly brings the lens into the rows, and a face 340 units
		# from the lens is wider than the screen. A tower with a lobby whose near face is inside NEAR_CLIP.y of the
		# lens, and which stands in the middle NEAR_MID of the view, opens its lobby whether or not the fight is behind
		# it (one the fight is behind is in `want` already). One wholly behind the lens is not drawn at all.
		var lens: Vector3 = cam_rig.position
		var reach: float = RenderLook.NEAR_CLIP.y
		var mid: float = RenderLook.NEAR_MID * cam_rig.half_width(vp.x, lens.z - reach - focus_z)
		for bi in planet.occluder_candidates(S, cam_x, lens.x - mid, lens.x + mid, lens.z - reach, 400.0):
			if want.has(bi) or not planet.opens_floors(bi) or aim.has(bi) or planet.lobby_span(S, bi) == Vector2.ZERO:
				continue
			var b = S.buildings[bi]
			var zd: Vector2 = PlanetView._depth(b)
			if zd.x - zd.y * 0.5 >= lens.z:
				continue
			var far: float = maxf(lens.z - (zd.x + zd.y * 0.5), 60.0)   # the lens to its near face (the lens may stand inside it)
			var half: float = cam_rig.half_width(vp.x, lens.z - far - focus_z)
			if absf(SimWrap.sdx(cam_x, b.x) - lens.x) > 0.5 * b.w + RenderLook.NEAR_MID * half:
				continue
			var ppu: float = 0.5 * vp.x / maxf(half, 1.0)
			want[bi] = Vector3(1.0, 0.0, maxf(minf(b.w * ppu, vp.x) * ppu, 0.001))
	planet.set_open(S, want, vp, left, patch_px)


## The next frame's stubs, joined hole and lane cues jump to their targets instead of easing (for tools that pose a
## frame).
## The foreground row's patch (RenderLook.PATCH_*; Orb, 2026-10-11): one dithered window through row 0 for the whole
## action in this pane. Returns it as a hole for the row's material ([] when no fighter is in view), and fills `soft`
## with the buildings a big patch lowers ({building: 0 to 1}). chest, seen, tall: per fighter, his chest as drawn, whether
## this pane sees him, his drawn height in pixels; only: Camera's request (a fighter slot: the patch is his alone).
## Presentation only: it reads the sim and this pane's camera.
## With depth on (S.depthOn) it is the patch for every row: each end lies at its own fighter's depth, so the patch cuts
## what stands in front of their line, the building a launched fighter is aimed at stays whole (aim: per fighter, as for
## his own hole), and a big patch lowers the low buildings of any row that it covers in front of that line.
func _row0_patch(S: SimState, cam_x: float, vp: Vector2, chest: Array, seen: Array, tall: PackedFloat32Array, soft: Dictionary, only: int = -1, aim: PackedInt32Array = PackedInt32Array()) -> Array:
	var deep: bool = S.depthOn
	var ppu: float = 0.0
	var pts: Array = []
	var ends: Array = []   # per point: [his depth, his slot]
	var extra: Array = []
	var z_plane: float = -INF
	for i in range(chest.size()):
		if not seen[i] or (only >= 0 and only != i):
			continue
		var c: Vector3 = chest[i]
		pts.append(Vector2(c.x, c.y))
		ends.append([c.z, i])
		ppu = maxf(ppu, tall[i] / FighterView.HEIGHT)
		z_plane = maxf(z_plane, c.z)
		# Where he will be: a rush, a launch and a zip are in his velocity.
		var f = S.fighters[i]
		var ahead := Vector2(f.vx, f.vy) * RenderLook.PATCH_LOOK_S
		extra.append(Vector2(c.x, c.y) + ahead.limit_length(RenderLook.PATCH_LOOK_MAX))
	if pts.is_empty() or ppu <= 0.0:
		return []
	var hw: float = 0.5 * vp.x / ppu
	# What is travelling: each beam's stretch inside the view, each shot.
	for b in S.beams:
		var o := Vector2(SimWrap.sdx(cam_x, b.ox), b.oy)
		var d := Vector2(b.ux, b.uy)
		var s1: float = b.p * b.len
		var t0: float = 0.0
		var t1: float = s1
		if absf(d.x) > 0.001:
			var ta: float = (-hw - o.x) / d.x
			var tb: float = (hw - o.x) / d.x
			t0 = maxf(t0, minf(ta, tb))
			t1 = minf(t1, maxf(ta, tb))
		elif absf(o.x) > hw:
			continue
		if t1 > t0:
			extra.append(o + d * t0)
			extra.append(o + d * t1)
	for sh in S.shots:
		var sx: float = SimWrap.sdx(cam_x, sh.x)
		if absf(sx) < hw:
			extra.append(Vector2(sx, sh.y))
	# What is wanted: the fighters at its ends, reaching along their line for whatever lies past them, as wide as
	# whatever lies off it.
	var a: Vector2 = pts[0]
	var b2: Vector2 = pts[pts.size() - 1]
	var ea: Array = ends[0]
	var eb: Array = ends[ends.size() - 1]
	if b2.x < a.x:
		var tmp: Vector2 = a
		a = b2
		b2 = tmp
		var etmp: Array = ea
		ea = eb
		eb = etmp
	var u: Vector2 = (b2 - a).normalized() if a.distance_to(b2) > 1.0 else Vector2.RIGHT
	var len0: float = a.distance_to(b2)
	var r_min: float = RenderLook.PATCH_BODY * FighterView.HEIGHT
	var r_want: float = r_min
	var ext_want := Vector2.ZERO
	for p in extra:
		var q: Vector2 = p
		var t: float = (q - a).dot(u)
		ext_want.x = maxf(ext_want.x, -t)
		ext_want.y = maxf(ext_want.y, t - len0)
		r_want = maxf(r_want, absf((q - a).dot(Vector2(-u.y, u.x))) + RenderLook.PATCH_PAD)
	r_want = minf(r_want, maxf(r_min, RenderLook.PATCH_R_MAX * vp.y / ppu))
	ext_want = Vector2(minf(ext_want.x, 2.4 * hw), minf(ext_want.y, 2.4 * hw))
	# As drawn. Each end follows its fighter, and the reach past him and the radius grow, by area: never more than
	# PATCH_AREA_TICK pixels a tick in all, shared by what each asks for. A reach and the radius shrink the same way,
	# but only once nothing has asked them to grow for PATCH_HOLD_S.
	var now: float = PlanetView.tick_time(S)
	var da: Vector2 = Vector2(SimWrap.sdx(cam_x, _patch_a.x), _patch_a.y)
	var db: Vector2 = Vector2(SimWrap.sdx(cam_x, _patch_b.x), _patch_b.y)
	var ext: Vector2 = _patch_ext
	var dr: float = _patch_r
	var left: float = -1.0   # what this frame's area budget has left for the open floors (under 0: the patch jumped; all of theirs)
	var far: float = RenderLook.PATCH_RESEAT * hw
	if _patch_t < 0.0 or now < _patch_t or now - _patch_t > 0.5 or minf(da.x, db.x) > far or maxf(da.x, db.x) < -far:
		da = a
		db = b2
		ext = ext_want
		dr = r_want
		_patch_hold = Vector3(now, now, now)
	else:
		var ticks: float = (now - _patch_t) / SimConst.DT
		var budget: float = RenderLook.PATCH_AREA_TICK * (vp.x * vp.y) / (1024.0 * 768.0) * ticks   # pixels of area this frame
		var r_px: float = maxf(dr * ppu, 1.0)
		# What each part asks for: an end to follow its fighter, a reach to grow or (past its hold) shrink, the radius.
		var ask_a: float = da.distance_to(a)
		var ask_b: float = db.distance_to(b2)
		var grow := Vector3(ext_want.x - ext.x, ext_want.y - ext.y, r_want - dr)
		if grow.x > 0.5:
			_patch_hold.x = now + RenderLook.PATCH_HOLD_S
		elif now < _patch_hold.x:
			grow.x = 0.0
		if grow.y > 0.5:
			_patch_hold.y = now + RenderLook.PATCH_HOLD_S
		elif now < _patch_hold.y:
			grow.y = 0.0
		if grow.z > 0.25:
			_patch_hold.z = now + RenderLook.PATCH_HOLD_S
		elif now < _patch_hold.z:
			grow.z = 0.0
		# The area all of it would turn, and the share of it this frame's budget allows.
		var edge: float = 2.0 * (da.distance_to(db) + ext.x + ext.y) * ppu + TAU * r_px
		var need: float = (ask_a + ask_b + absf(grow.x) + absf(grow.y)) * ppu * 2.0 * r_px + absf(grow.z) * ppu * edge
		var k: float = minf(1.0, budget / maxf(need, 0.001))
		da = da.lerp(a, k)
		db = db.lerp(b2, k)
		ext += Vector2(grow.x, grow.y) * k
		dr += grow.z * k
		left = maxf(budget - need * k, 0.0)
	_patch_t = now
	_patch_a = Vector2(SimWrap.wrap(cam_x + da.x), da.y)
	_patch_b = Vector2(SimWrap.wrap(cam_x + db.x), db.y)
	_patch_ext = ext
	_patch_r = dr
	# Its two ends as drawn: each fighter's, pushed out along their line by its reach.
	var ud: Vector2 = (db - da).normalized() if da.distance_to(db) > 1.0 else Vector2.RIGHT
	da -= ud * ext.x
	db += ud * ext.y
	# Each end's depth: the nearer fighter's for the foreground row's patch; with depth on, its own fighter's.
	var za: float = float(ea[0]) if deep else z_plane
	var zb: float = float(eb[0]) if deep else z_plane
	# On this pane's screen.
	var pa: Vector2 = cam_rig.unproject_position(Vector3(da.x, da.y, za))
	var pb: Vector2 = cam_rig.unproject_position(Vector3(db.x, db.y, zb))
	var pr: float = dr * ppu
	var size: float = (2.0 * dr * da.distance_to(db) + PI * dr * dr) / (FighterView.HEIGHT * FighterView.HEIGHT)
	# The hybrid: a big patch lowers the buildings it covers.
	var big: float = smoothstep(RenderLook.PATCH_BIG.x, RenderLook.PATCH_BIG.y, size)
	var sink: Dictionary = {}
	if big > 0.0:
		var ab: Vector2 = pb - pa
		for fc in planet.row0_faces(S, cam_x, hw, deep):
			if fc.size() > 6:
				# A building of the rows behind: only if it stands in front of the fighters' line there.
				var tz: float = clampf((float(fc[1]) - da.x) / (db.x - da.x), 0.0, 1.0) if absf(db.x - da.x) > 1.0 else 0.5
				if float(fc[6]) <= lerpf(za, zb, tz) + 1.0:
					continue
			var inside: int = 0
			var shown: int = 0
			for ix in range(5):
				for iy in range(5):
					var wp := Vector3(float(fc[1]) + (float(ix) / 4.0 - 0.5) * float(fc[2]), lerpf(float(fc[3]), float(fc[4]), (float(iy) + 0.5) / 5.0), float(fc[5]))
					if cam_rig.is_position_behind(wp):
						continue
					var sp: Vector2 = cam_rig.unproject_position(wp)
					if sp.x < 0.0 or sp.x > vp.x or sp.y < 0.0 or sp.y > vp.y:
						continue
					shown += 1
					var t: float = clampf((sp - pa).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
					if (sp - pa - ab * t).length() < pr * 0.8:
						inside += 1
			if shown >= 4:
				var under: float = smoothstep(RenderLook.PATCH_UNDER.x, RenderLook.PATCH_UNDER.y, float(inside) / float(shown))
				if big * under > 0.0:
					soft[int(fc[0])] = big * under
					sink[int(fc[0])] = big * under
	patch = {"a": pa, "b": pb, "r": pr, "size": size, "sink": sink, "wa": Vector3(da.x, da.y, za), "wb": Vector3(db.x, db.y, zb), "wr": dr, "left": left}
	var inv: Transform3D = cam_rig.transform.affine_inverse()
	var near_a: float = -(inv * Vector3(da.x, da.y, za)).z - RenderLook.HOLE_GAP
	var near_b: float = near_a
	if deep:
		near_b = -(inv * Vector3(db.x, db.y, zb)).z - RenderLook.HOLE_GAP
		for e in [ea, eb]:
			var slot: int = int(e[1])
			if slot < aim.size() and aim[slot] >= 0:
				var ab = S.buildings[aim[slot]]
				if ab.d > 0.0:
					var lim: float = -(inv * Vector3(SimWrap.sdx(cam_x, ab.x), da.y, ab.z + ab.d * 0.5)).z - RenderLook.HOLE_GAP
					if e == ea:
						near_a = minf(near_a, lim)
					if e == eb:
						near_b = minf(near_b, lim)
	return [Vector3(da.x, da.y, za), pr, near_a, Vector3(db.x, db.y, zb), pr, near_b]


func snap_occlusion() -> void:
	planet.snap_stubs()
	planet.snap_open()
	_patch_t = -1.0
	_join_t = -1.0
	_cue_t = -1.0
	_pair_t = -1.0
	_react_t = -1.0
	for v in fighter_views:
		v.snap_damage()


## The sky (render/shaders/sky.gdshader): its clouds drift with the camera's place round the planet and a slow wind.
## That is all of it unless sky_react_on is set (off by default since QA's GB-002 came back: a gap that follows a
## fighter read as a glowing patch over him; docs/rendering/sky-gap-anchored.md is the version that would not follow).
## With it on, from tier 3 the clouds part for a fighter (docs/design/rule-of-cool.md feature 12; nothing below tier 3): a gap
## in the cloud band above him with its edge lit in his colour, half at tier 3 and full at tier 4, easing over
## SKY_REACT_S of tick time. Only for a fighter this pane shows: it fades out as he leaves the screen, so no gap hangs
## in the sky for someone the player cannot see (QA's GB-002). It never darkens the sky (Legal). It stands down while
## he charges or transforms, as VFX's rubble and cracks do (the stacking rule, rule 9 of the list: his own show has
## the moment). With reduced motion (sky_calm) nothing parts.
func _sky_react(host: SimHost, cam_x: float) -> void:
	var S: SimState = host.S
	var n: int = fighter_views.size()
	var now: float = PlanetView.tick_time(S)
	var snap: bool = _react_t < 0.0 or _react.size() != n
	var dt: float = 0.0 if snap else clampf(now - _react_t, 0.0, 0.1)
	_react_t = now
	if _react.size() != n:
		_react.resize(n)
		_react.fill(0.0)
	var dirs: Array = []
	var cols := PackedColorArray()
	for i in range(2):
		var w: float = 0.0
		var d := Vector3(0.0, 0.0, -1.0)
		var c := Color.BLACK
		if i < n:
			var f = S.fighters[i]
			var want: float = 0.0 if not sky_react_on or _busy(host, i) else clampf((float(f.tier) - 2.0) / 2.0, 0.0, 1.0)
			_react[i] = want if snap else move_toward(_react[i], want, dt / RenderLook.SKY_REACT_S)
			var v: FighterView = fighter_views[i]
			var chest: Vector3 = v.position + Vector3(0.0, FighterView.HEIGHT * 0.5, 0.0)
			d = (chest - cam_rig.position).normalized()
			c = v._aura_col
			w = _react[i] * _on_screen(chest)
		dirs.append(Vector4(d.x, d.y, d.z, w))
		cols.append(c)
	_sky_mat.set_shader_parameter("sky_react", dirs)
	_sky_mat.set_shader_parameter("sky_react_col", cols)
	_sky_mat.set_shader_parameter("cloud_on", 1.0 if clouds_on else 0.0)
	_sky_mat.set_shader_parameter("cloud_part", 1.0 if sky_react_on and not sky_calm else 0.0)
	_sky_mat.set_shader_parameter("cloud_shift", SimWrap.wrap(cam_x) / SimConst.W * RenderLook.CLOUD_PERIOD + (0.0 if sky_calm else now * RenderLook.CLOUD_WIND))


## How far a point of this pane's world is on its screen: 1 on it, falling to 0 over SKY_REACT_OFF of the screen's
## width past an edge (0 behind the camera).
func _on_screen(at: Vector3) -> float:
	if cam_rig.is_position_behind(at):
		return 0.0
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var p: Vector2 = cam_rig.unproject_position(at)
	var out: float = maxf(maxf(-p.x, p.x - vp.x), maxf(-p.y, p.y - vp.y))
	return 1.0 - smoothstep(0.0, RenderLook.SKY_REACT_OFF * vp.x, out)


## Whether fighter i is charging or transforming now (VFX's own test, render/vfx/react.gd, plus the sim's state for a
## build with VFX off).
static func _busy(host: SimHost, i: int) -> bool:
	var S: SimState = host.S
	var f = S.fighters[i]
	if f.state == "charging" or f.beamCharge != null or ("breakIn" in f.act and int(f.act.breakIn) >= 0) or (S.pause.left > 0 and int(S.pause.actor) == i):
		return true
	if host.vfx.enabled:
		for fm in host.vfx.xform.forms:
			if int(fm.slot) == i:
				return true
	return false


## The lane cue (RenderLook.LANE_CUE_*): a stripe on the ground at a fighter's depth, in his colour, while it says
## something: the two fighters are at different depths, or his own depth is changing. It eases on tick time (PlanetView.tick_time), from the
## sim's depths tick by tick (the drawn stripe follows his interpolated position).
func _lane_cues(host: SimHost, a: float) -> void:
	var S: SimState = host.S
	var n: int = fighter_views.size()
	if _cue.size() != n:
		_cue.resize(n)
		_cue.fill(0.0)
		_cue_z.resize(n)
		_cue_want.resize(n)
		_cue_want.fill(false)
		_cue_t = -1.0
	var snap: bool = _cue_t < 0.0
	var dt: float = 0.0 if snap else clampf(PlanetView.tick_time(S) - _cue_t, 0.0, 0.1)
	_cue_t = PlanetView.tick_time(S)
	var apart: bool = n == 2 and absf(S.fighters[0].z - S.fighters[1].z) > RenderLook.LANE_CUE_DZ
	var cues: Array = []
	for i in range(n):
		var z: float = S.fighters[i].z
		if snap:
			_cue_want[i] = apart
			_cue[i] = 1.0 if apart else 0.0
		elif dt > 0.0:
			_cue_want[i] = apart or absf(z - _cue_z[i]) / dt > RenderLook.LANE_CUE_VZ
			_cue[i] = move_toward(_cue[i], 1.0 if _cue_want[i] else 0.0, dt / (RenderLook.LANE_CUE_IN_S if _cue_want[i] else RenderLook.LANE_CUE_OUT_S))
		if snap or dt > 0.0:
			_cue_z[i] = z
		var v: FighterView = fighter_views[i]
		cues.append([host.fighter_x(i, a), v.depth, (_cue[i] if v.visible else 0.0) * RenderLook.LANE_CUE_ALPHA, v._aura_col])
	planet.set_lane_cues(cues)


## The pair's mark (RenderLook.PAIR_MARK_*): only in a match with depth on, a stroke on the ground between the two
## fighters while they are close, near the ground and at different depths. Its look and its timing are VFX's
## (docs/vfx/depth.md section 6): it fades on tick time, holds once up, is quiet while the line is steady and speaks up
## when the line turns. Presentation only: it reads the sim. With depth off it sets nothing.
func _pair_mark(host: SimHost, a: float) -> void:
	var S: SimState = host.S
	if not S.depthOn or fighter_views.size() != 2:
		if _pair_t >= 0.0:
			_pair = 0.0
			_pair_t = -1.0
			planet.set_pair_mark(Vector4.ZERO, 0.0)
		return
	var snap: bool = _pair_t < 0.0
	var now: float = PlanetView.tick_time(S)
	var dt: float = 0.0 if snap else clampf(now - _pair_t, 0.0, 0.1)
	_pair_t = now
	var x := PackedFloat64Array()
	var up := PackedFloat32Array()
	var shown: bool = true
	for i in range(2):
		var v: FighterView = fighter_views[i]
		var wx: float = host.fighter_x(i, a)
		x.append(wx)
		up.append(host.fighter_pose(i, a).y - maxf(planet.ground.ground_at(S, wx, v.depth), WorldWater.surfaceAt(S, wx)))
		shown = shown and v.visible
	var z0: float = (fighter_views[0] as FighterView).depth
	var z1: float = (fighter_views[1] as FighterView).depth
	var dx: float = SimWrap.sdx(x[0], x[1])
	# Up while they are a pair at an angle, and for PAIR_MARK_HOLD_S after the angle goes (a drift across the threshold
	# and back does not blink it); gone at once in its fade when they part or one leaves the ground.
	var near_pair: bool = shown and pair_wants(dx, RenderLook.PAIR_MARK_DZ, up[0], up[1])
	if near_pair and absf(z1 - z0) >= RenderLook.PAIR_MARK_DZ:
		_pair_hold = now + RenderLook.PAIR_MARK_HOLD_S
	var show: bool = near_pair and now < _pair_hold
	# Its strength: quiet while the line is steady, full for a moment when it turns, quieter beside the lane cues;
	# steady and unfaded in the calm modes.
	var ang: float = rad_to_deg(atan2((z1 - z0) * signf(dx), absf(dx)))
	if not show or _pair <= 0.0:
		_pair_ang = ang
	elif absf(ang - _pair_ang) >= RenderLook.PAIR_MARK_TURN_DEG:
		_pair_ang = ang
		_pair_loud = now + RenderLook.PAIR_MARK_LOUD_S
	var cues_up: bool = false
	for w in _cue_want:
		cues_up = cues_up or bool(w)
	var lvl: float = RenderLook.PAIR_MARK_CALM if flash_calm else (RenderLook.PAIR_MARK_CUES if cues_up else (1.0 if now < _pair_loud else RenderLook.PAIR_MARK_STEADY))
	if snap or flash_calm:
		_pair = 1.0 if show else 0.0
		_pair_lvl = lvl
	elif dt > 0.0:
		if _pair <= 0.0:
			_pair_lvl = lvl   # coming up: at its strength from the start
		else:
			_pair_lvl = move_toward(_pair_lvl, lvl, dt / (RenderLook.PAIR_MARK_LEVEL_S.x if lvl > _pair_lvl else RenderLook.PAIR_MARK_LEVEL_S.y))
		_pair = move_toward(_pair, 1.0 if show else 0.0, dt / (RenderLook.PAIR_MARK_IN_S if show else RenderLook.PAIR_MARK_OUT_S))
	# Its width by the nearer fighter's size against his size on the plane.
	var size: float = cam_rig.dist / maxf(cam_rig.dist - (maxf(z0, z1) - focus_z), 0.2 * cam_rig.dist)
	planet.set_pair_mark(Vector4(x[0], z0, x[1], z1), _pair * _pair_lvl, 0.5 * (RenderLook.PAIR_MARK_W.x + RenderLook.PAIR_MARK_W.y * size))


## Whether two fighters are a pair to mark: dx along the street and dz in depth between them, and each one's height above
## his ground.
static func pair_wants(dx: float, dz: float, up0: float, up1: float) -> bool:
	return absf(dx) <= RenderLook.PAIR_MARK_SEP and absf(dz) >= RenderLook.PAIR_MARK_DZ and maxf(up0, up1) <= RenderLook.PAIR_MARK_H


static func _shadow_mesh() -> PlaneMesh:
	var m := PlaneMesh.new()
	m.size = Vector2.ONE
	return m


## A fighter's ground shadow: on the ground as drawn under him at his depth (or the water over it), fainter and wider
## the higher he flies. It is what shows where he is over the ground when a launch carries him into the rows.
func _place_shadow(S: SimState, i: int, wx: float, vx: float, y: float, z: float, shown: bool = true) -> void:
	_shadow_at(shadows[i], S, wx, vx, y, z, shown, i)


## The horde: a new body in slot i (SimHost.horde_fresh moved) starts with none of the last body's marks, turn or cue pose.
func _horde_fresh(host: SimHost, i: int, v: FighterView) -> void:
	if _fresh_seen.size() != host.horde_fresh.size():
		_fresh_seen = host.horde_fresh.duplicate()
	if i < _fresh_seen.size() and _fresh_seen[i] != host.horde_fresh[i]:
		_fresh_seen[i] = host.horde_fresh[i]
		v.horde_fresh(host.S.fighters[i])


## The horde's fall flight (Simulation's SimHorde.carry; docs/sim/fall-flight-api.md): a felled body that leaves its place for a flight slot is the
## same body, so it keeps its picture. The two slots' views and shadows change places as the sim changed their bodies (its pose, turn, marks and
## animation body go on, nothing is built or started again) and the place takes the flight slot's spare view, away until its refill comes. Each
## view's head flashes answer to its new slot. The tile ground's water marks go with them.
func _horde_carry(host: SimHost, now: float) -> void:
	if _carry_seen < 0:
		_carry_seen = host.carry_seq
		return
	for c in host.carried:
		if int(c[0]) <= _carry_seen:
			continue
		_carry_seen = int(c[0])
		_take_falls(host, now, int(c[3]))   # the falls before it read the views as they were
		var p: int = int(c[1])
		var q: int = int(c[2])
		if p >= fighter_views.size() or q >= fighter_views.size():
			continue
		var v: FighterView = fighter_views[p]
		fighter_views[p] = fighter_views[q]
		fighter_views[q] = v
		if p < shadows.size() and q < shadows.size():
			var sh = shadows[p]
			shadows[p] = shadows[q]
			shadows[q] = sh
		for k in [p, q]:
			var fl: FlashView = (fighter_views[k] as FighterView).flash_view
			if fl == null:
				continue
			fl.actor = k
			if fl.pulses_fn.is_valid() and fl.pulses_fn.get_bound_arguments_count() > 0:
				fl.pulses_fn = Callable(fl.pulses_fn.get_object(), fl.pulses_fn.get_method()).bind(k)
		if _tiles != null:
			_tiles.carry_marks(p, q)


## The horde's fallen pictures (Game Design's page section 5: a pack body knocked out lies where it fell, is never faded or dissolved, and its picture
## is taken away once it is out of view). A new fall (SimHost.fallen) takes a free view of the pool, else the oldest (counted in fallen_stolen), with
## Animation's lying pose in its slot's facing and marks as last drawn (FighterView.lie: a light's body goes limp over the pose's own few ticks, a sent
## one lies as it fell). One knocked out in the air drops to the ground under it (the land, or the water's top) at the sim's drop gravity, then lies still. A picture wholly off this pane's screen is taken away; another pane keeps its own.
## Presentation only: it reads the sim.
func _horde_fallen(host: SimHost, a: float, cam_x: float, vp: Vector2) -> void:
	var S: SimState = host.S
	var now: float = (float(host.ticks) + a) * SimConst.DT
	_take_falls(host, now, 1 << 62)
	var near := Rect2(-RenderLook.HORDE_FALLEN_PAD * vp, (1.0 + 2.0 * RenderLook.HORDE_FALLEN_PAD) * vp)
	_draw_fallen(S, now, cam_x, near)


## The host's new falls up to seq `upto`, each a picture of the pool (the oldest's when none is free): its body's view's pose as last drawn.
func _take_falls(host: SimHost, now: float, upto: int) -> void:
	var S: SimState = host.S
	if _fallen_seen < 0:
		_fallen_seen = host.fallen_seq
	for e in host.fallen:
		if int(e[0]) <= _fallen_seen or int(e[0]) > upto:
			continue
		_fallen_seen = int(e[0])
		var k: int = int(e[1])
		if k >= fighter_views.size() or fallen_views.is_empty():
			continue
		var j: int = -1
		for q in range(_fallen_at.size()):
			if (_fallen_at[q] as Array).is_empty():
				j = q
				break
		if j < 0:
			j = 0
			for q in range(_fallen_at.size()):
				if float(_fallen_at[q][4]) < float(_fallen_at[j][4]):
					j = q
			fallen_stolen += 1
		var x: float = float(e[2])
		var z: float = float(e[4])
		var g: float = maxf(WorldTerrain.groundY(S, x, z), WorldWater.surfaceAt(S, x))
		var fv: FighterView = fallen_views[j]
		var dropped: bool = String(e[7]) == "dropped"
		var vel := Vector3(float(e[8]), float(e[9]), float(e[10])) if e.size() > 10 else Vector3.ZERO
		if float(e[3]) > g + RenderLook.HORDE_FALLEN_LIFT and vel.length() > RenderLook.HORDE_FALL_LEAST:
			dropped = true   # a finished body the match counts down on its way (DirFinish.tick: its time is up, "down"): nobody has seen it land yet
		var t0: float = 0.0 if dropped else 1.0e9   # a light knocks the body out as it goes; a sent body has lain in the felled pose since its fall
		var moving: bool = fv.lie(fighter_views[k], float(e[6]), t0) and t0 < _fallen_settle
		var fr: Array = _frame_now(S)
		var flies: bool = dropped and float(e[3]) > g + 1.0   # item 15: taken away in the air, it flies on; a landed body lies where it landed at once
		_fallen_at[j] = [x, maxf(float(e[3]), g), g, z, now, moving, fr, vel.x, vel.y, vel.z, null if flies else _planet_of(fr, x, z), Vector3(x, g, z)]
		fv.visible = true


## The line's frame as it is now (S.frame: [p, t, n, x0], WorldLanes.laid's terms), or [] off a field world (the strip's own x and z are the place).
func _frame_now(S: SimState) -> Array:
	if S.frame == null:
		return []
	var f = S.frame
	var p := Vector3(f.px, f.py, f.pz)
	var t := Vector3(f.tx, f.ty, f.tz)
	return [p, t, t.cross(p), float(f.x0)]


## The planet point at line x and depth z of frame fr (WorldLanes.laid's mapping, the other way); with no frame, (x, 0, z) itself.
func _planet_of(fr: Array, x: float, z: float) -> Vector3:
	if fr.is_empty():
		return Vector3(x, 0.0, z)
	var R: float = float(SimField.R)
	var a: float = SimWrap.sdx(float(fr[3]), x) / R
	var zr: float = z / R
	return ((fr[0] as Vector3) * cos(a) + (fr[1] as Vector3) * sin(a)) * cos(zr) + (fr[2] as Vector3) * sin(zr)


## Where planet point q lies on the line as it is now: its line x and depth (WorldLanes.laid); with no frame, q's own x and z.
func _line_now(S: SimState, q: Vector3) -> Vector2:
	var fr: Array = _frame_now(S)
	if fr.is_empty():
		return Vector2(q.x, q.z)
	var R: float = float(SimField.R)
	return Vector2(SimWrap.wrap(float(fr[3]) + R * atan2(q.dot(fr[1]), q.dot(fr[0]))), R * asin(clampf(q.dot(fr[2]), -1.0, 1.0)))


## The pictures taken, drawn where they lie: a flying one on its arc until it meets the ground, then each at its planet point on the line as it
## is now (item 15: a turn of the course carries it with the ground it lies on); one wholly off the screen is taken away, one outside the
## lanes' depth (HORDE_FALLEN_BAND past them) is not drawn.
func _draw_fallen(S: SimState, now: float, cam_x: float, near: Rect2) -> void:
	var band := Vector2(-INF, INF)
	if S.lanes.size() > 9:
		band = Vector2(float(S.lanes[9]) - RenderLook.HORDE_FALLEN_BAND, float(S.lanes[8]) + RenderLook.HORDE_FALLEN_BAND)
	for j in range(fallen_views.size()):
		var at: Array = _fallen_at[j]
		if at.is_empty():
			continue
		var fv: FighterView = fallen_views[j]
		var t: float = maxf(now - float(at[4]), 0.0)
		if bool(at[5]):
			fv.lie_pose(t)
			at[5] = t < _fallen_settle
		var x: float
		var z: float
		var y: float
		if at[10] == null:
			# its arc, in the frame it fell in: on from its last speed at the sim's drop gravity
			var fx: float = float(at[0]) + float(at[7]) * t
			var fz: float = float(at[3]) + float(at[9]) * t
			var fy: float = float(at[1]) + float(at[8]) * t - 0.5 * SimFighter.DROP_GRAV * t * t
			var q: Vector3 = _planet_of(at[6], fx, fz)
			var pl: Vector2 = _line_now(S, q)
			x = pl.x
			z = pl.y
			var g: float = maxf(WorldTerrain.groundY(S, x, z), WorldWater.surfaceAt(S, x))
			if fy <= g:
				at[10] = q   # it meets the ground: it lies here from now on
				y = g
			else:
				y = fy
		else:
			var pl: Vector2 = _line_now(S, at[10])
			x = pl.x
			z = pl.y
			y = maxf(WorldTerrain.groundY(S, x, z), WorldWater.surfaceAt(S, x))
		at[11] = Vector3(x, y, z)
		if z < band.x or z > band.y:
			fv.visible = false   # outside the drawn depth: kept, and drawn again if a turn brings it back
			continue
		fv.visible = true
		var vx: float = SimWrap.sdx(cam_x, x)
		var sag: float = mats.sag(vx, z)
		if _tiles != null:
			sag -= _tiles.field.lift(x, y, z)
		fv.lie_at(S, x, vx, y - sag, y, z)
		if not _lying_seen(fv, near):
			fv.visible = false
			if at[10] != null:   # (one still in the air is only out of sight: off the top it comes down again, and it's drawn when it does)
				_fallen_at[j] = []


## The house a body sent down into a roof went into (PlanetView.roof_in), for as long as that launch lasts, or -1: the occlusion keeps it whole as it
## keeps a launch's aimed building (World's flight drops the aim at the roof), so a house he is inside is not cut down round him; he is in it.
func _roof_aim(S: SimState, i: int) -> int:
	var f = S.fighters[i]
	if not f.splashed.has(WorldBrunt.MARK_ROOF):
		return -1
	var src: PlanetView = planet if planet.source == null else planet.source
	var at: Array = src.roof_in.get(i, [])
	if at.size() < 3 or float(at[1]) != float(f.launchN) or int(at[2]) < 0 or int(at[2]) >= S.buildings.size():
		return -1
	return int(at[2])


## The share of the tile lift a body sent down into a roof takes (World's roof send; PlanetView.roof_in): none on his way in, so he meets
## the roof as drawn (the lift is measured from the strip's ground, which on a hillside can be near a house's roof), and all of it at the
## ground: it comes in over his fall from where he went in. 1 for any other body, and for one whose entry this pane never saw (a seek).
func _roof_lift(S: SimState, i: int, y: float) -> float:
	if not WorldBrunt.roofOn():
		return 1.0
	var f = S.fighters[i]
	if String(f.state) != "launched" or not f.splashed.has(WorldBrunt.MARK_ROOF):
		return 1.0
	if not f.splashed.has(WorldBrunt.MARK_HOUSE):
		return 0.0
	var src: PlanetView = planet if planet.source == null else planet.source
	var at: Array = src.roof_in.get(i, [])
	if at.is_empty() or float(at[1]) != float(f.launchN):
		return 1.0
	var g: float = WorldTerrain.groundY(S, float(f.x))
	if RenderTileGround.stands:
		return roof_share(float(at[0]) - g, y - g)
	return clampf((float(at[0]) - y) / maxf(float(at[0]) - g, 1.0), 0.0, 1.0)


## ... `over` units over the match's ground, of one who went into a roof `roof` units over it. With RenderTileGround.stands it's whole a while before the ground, as every body's lift is (TILE_LIFT_FROM): the match takes
## some bodies away in the tick they hit, and the last pictures of them were up to 5.9 units short of it (29 December, two falls on planet 4). As before: whole at the ground itself.
static func roof_share(roof: float, over: float) -> float:
	var whole: float = minf(RenderLook.TILE_LIFT_FROM, maxf(0.25 * roof, minf(20.0, 0.5 * roof))) if RenderTileGround.stands else 0.0
	return clampf((roof - over) / maxf(roof - whole, 1.0), 0.0, 1.0)


## Whether any of a lying body is on this pane's screen: its middle or either end, inside near (the screen, padded).
func _lying_seen(fv: FighterView, near: Rect2) -> bool:
	var c: Vector3 = fv.pivot.global_position
	var half := Vector3(FighterView.HEIGHT * 0.6, 0.0, 0.0)
	for p in [c, c + half, c - half]:
		if not cam_rig.is_position_behind(p) and near.has_point(cam_rig.unproject_position(p)):
			return true
	return false


## 2v2: the other fights' bodies, each with a view and a shadow of its own, drawn through Animation's read-only view of
## his fight (RenderAnim.fight_view: its pair, exchange and clock), as fight 0's are through S. One off this pane's screen
## along the line is hidden and not posed: most of the time, since the other fight starts half a ring away.
func _draw_others(host: SimHost, a: float, cam_x: float, cam: Vector3, vp: Vector2) -> void:
	var S: SimState = host.S
	var n: int = host.other_count()
	var views: Dictionary = {}   # this frame's view of each other fight
	for j in range(n):
		var f = host.other_fighter(j)
		if j >= other_views.size() or _other_for[j] != f:
			# a new body here (a new match, or a trade): its view is built for him
			if j < other_views.size():
				fighters_root.remove_child(other_views[j])
				other_views[j].free()
			var nv := FighterView.new()
			fighters_root.add_child(nv)
			nv.markers = false
			nv.build(f)
			if j < other_views.size():
				other_views[j] = nv
				_other_for[j] = f
			else:
				other_views.append(nv)
				_other_for.append(f)
		if j >= other_shadows.size():
			other_shadows.append(_new_shadow("OtherShadow%d" % j))
	for j in range(other_views.size()):
		var v: FighterView = other_views[j]
		var sh: MeshInstance3D = other_shadows[j]
		if j >= n:
			v.visible = false
			sh.visible = false
			continue
		var wx: float = host.other_x(j, a)
		var vx: float = SimWrap.sdx(cam_x, wx)
		var z: float = host.other_z(j, a)
		var on: bool = absf(vx) <= cam_rig.half_width(vp.x, z - focus_z) * RenderLook.OTHER_VIEW_MARGIN + RenderLook.OTHER_VIEW_PAD
		v.visible = on
		if not on:
			sh.visible = false
			continue
		var pose: Vector3 = host.other_pose(j, a)
		v.depth = z
		v.sag = mats.sag(vx, z)
		if _tiles != null:
			v.sag -= _tiles.body_lift(S, wx, pose.y, z, host.other_ground_under(j, a))   # he stands on what's drawn, as the fighters above
		var k: int = host.other_k(j)
		if not views.has(k):
			views[k] = RenderAnim.fight_view(S, k)
		v.update(views[k], host.other_fighter(j), pose, vx, cam.z)
		_shadow_at(sh, S, wx, vx, pose.y, z, true)


var ground_asks: int = 0      # how often ground_drawn was asked (body_height_check: these aren't the bodies' own heights)


## The height of the ground this pane draws at strip x and depth z: the triangle that's on the screen (RenderTileGround.surface_at), the near ground held down as it is drawn. For what must stand on the
## picture's ground beside the line: WorldTerrain.groundY(S, x, z) gives the line's own there, a trench's floor while a body digs one. Nothing drawn there: the match's. Read only. It works out three
## corners of the mesh, so ask when a piece lands or now and then, not for every piece every frame; and what the bend shader draws gets the shared table's lift too (_shadow_at takes it off).
func ground_drawn(S: SimState, x: float, z: float) -> float:
	ground_asks += 1
	var h: float = _tiles.surface_at(S, _tiles.under(x, z)) if _tiles != null and RenderTileGround.on and S.frame != null else NAN
	return h if not is_nan(h) else WorldTerrain.groundY(S, x, z)


## Where the ground opens in front of a body that ploughs (RenderPlough.edge: its place, width and depth, the way he goes, how far he has gone and still goes), in the frame being drawn: i a fighter of the
## match, or past them the other fights' body i - fighters.size(). Empty when he doesn't. For VFX's pile and the earth he throws.
func plough_edge(host: SimHost, i: int, a: float) -> Dictionary:
	return host.plough.edge(host, i, a)


## A fighter's ground shadow, placed: see _place_shadow. slot: his place in the fight (-1: the other fights' bodies, read by each view).
func _shadow_at(sh: MeshInstance3D, S: SimState, wx: float, vx: float, y: float, z: float, shown: bool = true, slot: int = -1) -> void:
	var at: PackedFloat64Array = _shadow_ground(S, wx, y, z, shown, slot)
	var g: float = at[0]
	var up: float = clampf((y - g) / RenderLook.SHADOW_FADE_H, 0.0, 1.0)
	sh.visible = shown and (y >= g - 1.0 or (at[4] > 0.0 and _tiles != null and RenderTileGround.above))   # (under the match's ground on land, he's drawn on it: RenderTileGround.body_lift)
	var w: float = RenderLook.SHADOW_W * (1.0 + 0.5 * up)
	var d: float = RenderLook.SHADOW_D * (1.0 + 0.5 * up)
	sh.basis = Basis(Vector3(w, at[1] * w, 0.0), Vector3(0.0, 1.0, 0.0), Vector3(0.0, at[2] * d, d))
	var clear: float = RenderLook.SHADOW_LIFT + at[3]
	if at[4] > 0.0 and _tiles != null and up < 1.0 and sh.visible:
		# on this pane's own mesh, as his feet are (RenderTileGround.body_lift): its shader adds the shared table's lift, so that is taken off here
		var h: float = _tiles.surface_here(S, wx, z)
		if not is_nan(h):
			clear += h - g - _tiles.field.lift(wx, g, z)
	sh.position = Vector3(vx, g + clear, z)
	(sh.material_override as ShaderMaterial).set_shader_parameter("strength", RenderLook.SHADOW_ALPHA * lerpf(1.0, 0.25, up))


## What his shadow lies on: [its height, the ground's slope along the line and in depth, how far it's raised clear of a hollow, 1 on the tile ground's land]. Nothing in it is a
## view's own: every pane draws from the first's ground and tiles (PlanetView.ground and tile_field, one object each), so in a frame the first pane to
## ask reads it and the others take it. On ground a brawl has cratered that was a third of drawing the fighters, half of it the second view reading the
## same five points again. It is taken only while everything it was read from is the same: the body's place, the tick, the store, the tiles stored and
## the drawing ground itself; anything else and the pane reads for itself, as before.
func _shadow_ground(S: SimState, wx: float, y: float, z: float, shown: bool, slot: int) -> PackedFloat64Array:
	if slot < 0:
		return _read_shadow(S, wx, y, z, shown)
	var lead: PaneWorld = source if source != null else self
	var tf: RenderTileField = planet.tile_field
	var key: Array = [Engine.get_process_frames(), S.tick, S.storeHash, tf.version if tf != null else -1, planet.ground.get_instance_id(), wx, y, z, shown]
	var had: Array = lead._shadow_reads.get(slot, [])
	if not had.is_empty() and (had[0] == key or shadow_any):
		return had[1]
	var out: PackedFloat64Array = _read_shadow(S, wx, y, z, shown)
	lead._shadow_reads[slot] = [key, out]
	return out


func _read_shadow(S: SimState, wx: float, y: float, z: float, shown: bool) -> PackedFloat64Array:
	shadow_reads += 1
	var land: float = planet.ground.ground_at(S, wx, z)
	var g: float = maxf(land, WorldWater.surfaceAt(S, wx))
	var on_land: bool = g == land
	if S.depthOn:
		# Over a roof his shadow lies on the roof (World's standingAt), not on the ground under the building.
		var st: Dictionary = WorldStructures.standingAt(S, wx, y, z, 0.3 * FighterView.HEIGHT)
		if str(st.get("kind", "")) == "roof" and float(st["y"]) > g:
			g = float(st["y"])
			on_land = false
	var up: float = clampf((y - g) / RenderLook.SHADOW_FADE_H, 0.0, 1.0)
	var w: float = RenderLook.SHADOW_W * (1.0 + 0.5 * up)
	var d: float = RenderLook.SHADOW_D * (1.0 + 0.5 * up)
	# On the tile ground's land it lies along the ground's slope under it, read at its four edges, and clear of any hollow
	# under its edges: flat, a cross-slope would bury part of it and leave a cut hairline. Over water or a roof it lies flat.
	var sx: float = 0.0
	var sz: float = 0.0
	var lift: float = 0.0
	if on_land and shown and RenderTileGround.on:
		var gx0: float = planet.ground.ground_at(S, SimWrap.wrap(wx - 0.5 * w), z)
		var gx1: float = planet.ground.ground_at(S, SimWrap.wrap(wx + 0.5 * w), z)
		var gz0: float = planet.ground.ground_at(S, wx, z - 0.5 * d)
		var gz1: float = planet.ground.ground_at(S, wx, z + 0.5 * d)
		sx = (gx1 - gx0) / w
		sz = (gz1 - gz0) / d
		lift = maxf(0.0, maxf(0.5 * (gx0 + gx1), 0.5 * (gz0 + gz1)) - g)   # a hollow under him: the plane through his centre runs under its edges by this much
	return PackedFloat64Array([g, sx, sz, lift, 1.0 if on_land and RenderTileGround.on and S.frame != null else 0.0])


## A fighter's rectangle on this pane's screen (feet to the top of the head, a body's width), a little grown. (For
## Animation's tools.)
func _screen_rect(v: FighterView) -> Rect2:
	var feet: Vector3 = v.global_position
	var top: Vector3 = feet + Vector3(0.0, FighterView.HEIGHT, 0.0)
	if cam_rig.is_position_behind(feet):
		return Rect2()
	var a: Vector2 = cam_rig.unproject_position(feet)
	var b: Vector2 = cam_rig.unproject_position(top)
	var h: float = absf(a.y - b.y)
	return Rect2(Vector2(a.x - 0.3 * h, minf(a.y, b.y)), Vector2(0.6 * h, h)).grow(0.1 * h)


## The building sweep by view: this pane's camera is placed for the frame, so its view is known. The first pane
## hands it to its refresh; a second pane's is swept now (its source refreshed first: main draws pane 0 first).
func _sweep(host: SimHost, S: SimState, cam_x: float, vp: Vector2) -> void:
	var src: PlanetView = planet if planet.source == null else planet.source
	var cap: Array = _tiles.view_cap(S, host.ticks, cam_x, vp) if _tiles != null and _tiles.field == src.tile_field and src.cap_ready(S) else []
	var sp: PackedFloat64Array = src.view_span(cam_rig, cam_x, planet) if cap.is_empty() else PackedFloat64Array([0.0, -1.0])
	if planet.source != null:
		src.see_more(S, sp, cap)
	elif cap.is_empty():
		planet.see(sp)
	else:
		planet.see_cap(cap)


## Planet-scale cues and crowd legibility for this frame, from the zoom and the camera height (presentation only).
func _view_cues(c: Vector3, vp: Vector2) -> void:
	var wide: float = smoothstep(log(RenderLook.ZOOM_CLOSE), log(RenderLook.ZOOM_WIDE), log(maxf(c.z, 1e-6)))
	var high: float = smoothstep(RenderLook.HIGH_FROM, RenderLook.HIGH_TO, c.y)
	var d: float = lerpf(RenderLook.CURVE_NEAR, RenderLook.CURVE_WIDE, wide) + RenderLook.CURVE_HIGH * high
	# Every layer from full depth weight back sags d * vh pixels at its screen edge (bend.gdshaderinc).
	mats.set_bend(4.0 * d * vp.y * c.z / (vp.x * vp.x), cam_rig.dist, focus_z)
	# The horizon is the far edge of the ground: its elevation from the camera anchors the sky and the fog.
	var hz: float = (0.0 - cam_rig.position.y) / (cam_rig.position.z + RenderLook.FOG_FAR)
	for k in [["space", high], ["horizon", hz]]:
		_sky_mat.set_shader_parameter(k[0], k[1])
		mats.set_sky(k[0], k[1])
	_stars(high)
	var boost: float = clampf(RenderLook.CROWD_MIN_PX / (CrowdMesh.HEIGHT * RenderLook.CROWD_SCALE * c.z), 1.0, RenderLook.CROWD_BOOST_MAX)
	# The shell's push directions are unit corner diagonals, so each axis moves 1/sqrt(3) of the width.
	planet.set_crowd_view(boost, 1.732 * RenderLook.CROWD_OUTLINE_PX / (c.z * RenderLook.CROWD_SCALE))


func _setup_environment() -> void:
	_sky_mat = ShaderMaterial.new()
	_sky_mat.shader = preload("res://render/shaders/sky.gdshader")
	var skyp: Dictionary = {
		"sky_top": RenderLook.col(RenderLook.SKY[0]), "sky_upper": RenderLook.col(RenderLook.SKY[1]),
		"sky_lower": RenderLook.col(RenderLook.SKY[2]), "sky_horizon": RenderLook.col(RenderLook.SKY[3]),
		"sky_tan": tan(deg_to_rad(RenderLook.FOV_DEG) * 0.5), "sky_lower_at": RenderLook.SKY_LOWER_AT,
		"sky_upper_at": RenderLook.SKY_UPPER_AT, "sky_top_at": RenderLook.SKY_TOP_AT, "sky_thin": RenderLook.SKY_THIN,
		"haze_at": RenderLook.HAZE_AT, "haze_mix": RenderLook.HAZE_MIX, "haze_line": RenderLook.HAZE_LINE, "haze_sea": RenderLook.HAZE_SEA,
		"haze_value": RenderLook.HAZE_VALUE, "haze_sat": RenderLook.HAZE_SAT, "haze_sky": RenderLook.HAZE_SKY,
	}
	SkyDrive.ensure()
	_sky_mat.set_shader_parameter("glow_col", SkyDrive.ember)
	_sky_mat.set_shader_parameter("star_floor", RenderLook.STAR_FLOOR)
	_sky_mat.set_shader_parameter("star_period", RenderLook.STAR_TURN)
	_sky_mat.set_shader_parameter("star_dark", RenderLook.STAR_DARK)
	_sky_mat.set_shader_parameter("glow_mix", RenderLook.SKY_GLOW_MIX)
	_sky_mat.set_shader_parameter("glow_shape", RenderLook.SKY_GLOW_SHAPE)
	for k in [["cloud_period", RenderLook.CLOUD_PERIOD], ["cloud_cover", RenderLook.CLOUD_COVER], ["react_r", RenderLook.SKY_REACT_R], ["react_at", RenderLook.SKY_REACT_AT]]:
		_sky_mat.set_shader_parameter(k[0], k[1])
	for k in skyp:
		_sky_mat.set_shader_parameter(k, skyp[k])
		mats.set_sky(k, skyp[k])
	var sky := Sky.new()
	sky.sky_material = _sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky.process_mode = Sky.PROCESS_MODE_REALTIME
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.environment = e
