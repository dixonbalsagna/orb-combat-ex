class_name RenderTileGround
extends RefCounted
## The tile ground, one per pane, behind a switch (main's --tiles, ?tiles=1 on a local page; off, nothing here runs and
## nothing the game draws changes): the ground as planet-keyed tiles (RenderTileField) on a true globe at every zoom, in
## place of the strip's terrain, water and far towns. Everything else in the world takes the same placement
## (bend.gdshaderinc globe_place). docs/world/ring-any-angle/rendering.md, research.md T6 stage 4.
##
## A level sets what's drawn, never what the sim computes (ADR 0012). This is Standard: 128 units of data round the pivot,
## on the triangles the sim will read, with finer mesh over those same triangles so a crater has vertices to dig.
##
## The view's frame is the strip's own at the camera, so the world rolls under the camera as a planet does. With no swing
## yet (T6 stage 6), --tilerate=<deg/s> turns the planet about the point the fight stands at, for the view alone: a test.

static var on: bool = false
static var rate: float = 0.0            # the view-only test turn, degrees a second; 0: none
static var quick: bool = false          # ... as small swings
static var near_mode: int = RenderLook.TILE_NEAR_DEFAULT
static var share: float = 1.0           # 1: the true globe. --tileshare=95: 95 percent at the closest zoom, to compare
var _cb: Array = []                    # the store's craters so far: [x, y, z, r, depth, rim, made], planet direction first; made: when it was first seen, by _clock
var _cb_by: Dictionary = {}           # ... each by its record's place in the store (_floors)
var _cb_fresh: bool = true            # the list is starting (a new match, or a rollback shortened the store): what it reads now is open already
var _clock: float = 0.0               # the render's own clock (the host's ticks, in seconds) that the bowls open by: S.T stands at 0 through the opening
var _cb_seen: int = 0                  # the store's records read
var _cb_due: int = 0
static var most_bowls: int = RenderLook.TILE_BOWLS   # tests only: 16 is what it was (crater_still_check --few)
static var in_picture_first: bool = true   # tests only: false is what it was until 2026-12-27 (crater_still_check --by-nearness)
var _cb_q := PackedVector3Array()      # their planet directions once more, for _picture_first
var _cb_pv := Vector3.ZERO             # the camera's ground point at the last choice
var _cb_back: float = 0.0              # ... and the side the view came from then: -1 the left, 1 the right, 0 it stood still (_picture_first)
var _cb_wait := PackedInt32Array()     # ... the craters just outside the picture there was no place for: the choice is made again in the frame one of them comes in,
var _cb_left: bool = false             # ... and whether one in the picture had none: made again a few frames later, places may have come free
var _cb_was := Vector3i.ZERO           # ... and how many were in the picture, how many about to come in, and the places (for a check's log)
static var soon_first: bool = false    # tests only: true is what it was until 2026-12-28, big ones about to come in before small ones in the picture (crater_still_check --soon-first)
static var choose_on_turn: bool = true   # tests only: false is what it was until 2026-12-28 (crater_still_check's row 11)
var _cb_a := PackedVector4Array()
var _cb_b := PackedVector4Array()
var marks: RenderGroundMarks = null   # ground B, G0: the marks' table (ground_marks), or null with the switch off
var _scar_w := PackedFloat32Array()    # per column: how much of a scar's width is left (scar_tex)
var _scar_on := PackedByteArray()      # the scan in hand: which columns are scar
var _scar_was := PackedByteArray()     # the last whole scan: the table is made again only when it changes
var _scar_i: int = 0
var _scar_img: Image
var _scar_tex: ImageTexture
var scars: RenderGroundScars = null   # ground scars (ground B step 3): the store's scorch, glow and slide cracks where they lie (RenderGroundScars.on)
static var near_floor: bool = RenderLook.NEAR_FLOOR   # the near ground's darkest step lifted (RenderLook.NEAR_FLOOR). --nonearfloor to compare
static var fore_relief: bool = RenderLook.FORE_RELIEF   # the near ground keeps its relief (RenderLook.FORE_RELIEF). --noforerelief to compare
static var water_edge: bool = RenderLook.TILE_WATER_EDGE   # the water's tiles end at their edge (RenderLook.TILE_WATER_EDGE); --nowateredge
static var street_dry: bool = RenderLook.TILE_STREET_DRY   # no street paint under the sea (RenderLook.TILE_STREET_DRY); --nostreetdry
static var crater_look: bool = false   # Art's crater (docs/art/crater-look.md). --craterlook
static var deep_skirts: bool = true   # RenderLook.TILE_SKIRT_STAND. false: as it was, a hole wherever a stand-in's edge lies over its neighbour's by more than the skirt
static var pause_still: bool = true    # a paused match's ground stands as it was in the pause's first frame (the one that cuts in the end of a trench): no tile is made or put in, and no house or tree is set on one. Before a match's first tick the picture behind a menu still fills in. false: it goes on being made (tools)
static var stands: bool = false        # a body stands on the ground drawn under him however far off the line he is, and never rises as he falls (body_lift; data/render/still-ground.json bodiesStand)
static var above: bool = true          # no body is drawn under the ground on screen (body_lift). slide_feet_check --bury to compare
static var fore_tone: bool = true      # one tone in front of the plane: the facets there are a swing's flash. --nofore to compare
static var steady_lens: bool = RenderLook.STEADY_LENS   # F1: the sight line from the lens without the shake (RenderLook.STEADY_LENS). --steadylens
static var street_laid: bool = false   # streets-laid (docs/rendering/pending/streets-laid): the streets painted on the line they were laid on, S.frame0 (data/render/streets.json laid; --streetlaid)
const COPY_NOT: Array = ["ww_n", "ww_a", "ww_b", "wf_n", "wf_a", "wf_b", "wf_c", "fore_tone", "fore_relief", "fore_tone_k", "fore_tone_ramp", "fore_flat_span", "near_floor", "near_floor_k", "near_floor_band", "hts", "ids", "plane_tex", "pv", "pv0", "pvp", "hdp", "sdp", "hd", "sd", "hd0", "sd0", "strip_x", "plane_span", "globe_sx", "globe_off", "globe_lift_on", "globe_m"]   # the strip ground's uniforms the tiles never take (_copy_to)
static var _copy_names: Dictionary = {}   # a shader's instance id -> the names _copy_to takes from it: asked of the shader and gone through once, not every time
const STREET_OWN: Array = ["span_n", "street_spans", "avenue_n", "avenues"]   # ... and the uniforms it then sets itself, not copied from the strip ground
static var crack_planet: bool = RenderLook.CRACK_PLANET   # F5: the paving cracks keyed to the planet (RenderLook.CRACK_PLANET). --crackplanet
static var planet_line: bool = RenderLook.PLANET_LINE   # F2: the sight line's points fixed to the planet (RenderLook.PLANET_LINE). --planetline
static var _sight: Dictionary = {}
static var soft_line: bool = false    # soft-line: the hold comes in over FORE_SOFT units in front of the fighters' line, not all at once at the line itself (data/render/sight-line.json softLine; --softline)
const FORE_SOFT: float = 32.0          # (half of 64 units, the points' spacing where the flicker was counted)
static var swing_line: bool = false   # swing-line: through a swing the sight line is read every frame (data/render/sight-line.json swingLine; --swingline)
static var line_water: bool = false   # the sight line ends on the water's top, not on a lake's bed (data/render/sight-line.json endsOnWater; --linewater; docs/rendering/pending/line-water)
static var rims: bool = false   # closed edges between tiles of any size (RenderTileRims; data/render/still-ground.json rims; --groundrims)
static var rim_room: float = 256.0   # ... and the units round the picture in which the sizes are still the distance's own, so a tile seen has true neighbours
static var all_round: bool = false   # tests only: every tile of the planet is drawn, in the picture or not (ground_rim_check)
static var turn_share: float = RenderLook.LINE_TURN_SHARE   # ... and its points' share of the way to the ground they're over (RenderLook.LINE_TURN_SHARE; 1: at once, crater_still_check --as-before)
static var turn_snap: bool = false    # ... and its turning line on a grid along the strip (RenderLook.LINE_TURN_SNAP; --noturnsnap, ?noturnsnap=1 on a local page: off)
static var ground_marks: bool = RenderLook.GROUND_MARKS   # ground B, G0: the marks' table and the place chart (RenderLook.GROUND_MARKS). --gmarks
static var gm_view: int = 0             # G0's developer look (--gmarkview=1 the chart's cells, 2 the marks' reach); never in Orb's builds
static var gen: int = 3                 # the world it draws: 3 a field world, on the sim's frame; --tilegen=2 the gen 2 ring, to compare

const TILE_MAX_LEVEL: int = 4           # mesh levels: 12,800 down to 800 across
const EASE: int = 20
const HOLD: int = 40
const MAX_TILES: int = 512
const PLANET_LINE_N: int = 128         # F2: the sight line's points (64 about the camera without it)

var pane: PaneWorld
var field: RenderTileField
var mat: ShaderMaterial
var mm: MultiMesh
var _node: MultiMeshInstance3D
var _started: bool = false
var _pivot_x: float = 0.0
var _pv0 := Vector3.ZERO
var _pvp := Vector3.ZERO
var _hdp := Vector3.ZERO
var _sdp := Vector3.ZERO
var _turn_sent: float = 1.0e9
var _reff: float = -1.0
var _l0: int = -1             # the level 0 the materials hold (tile_l0)
var _drawn: int = 0
var _buf := PackedFloat32Array()
var _prof_wait: int = 0
var _prof_x: float = 0.0
var _prof_w: float = -1.0           # the view's width, the store's length, the tiles' version and the heading the sight line was read at
var _prof_n: int = -1
var _prof_v: int = -1
var _prof_hd := Vector3.ZERO
var _prof_at := PackedVector3Array()   # ... where its points were,
var _prof_u: float = NAN               # ... the camera's place on the kept line (RenderLineMarks; NAN: the line was turning, and the store was asked),
var _prof_half: float = 0.0            # ... how far it reached either side,
var _prof_seq: int = -1                # ... and the last change of the line's ground it had
var _prof_o: float = 0.0               # F2 (planet_line): the first point's place on the line, and the spacing (0: the points are about the camera, as before)
var _prof_d: float = 0.0
var _turn: bool = false                 # swing-line's turning line (RenderLook.LINE_TURN_SNAP): its points a whole spacing apart along the strip from
var _turn_u: float = NAN                # ... where the turn began (_turn_u, the camera's x unwrapped since then; _turn_x, its x last frame), so they
var _soft := PackedFloat32Array()       # ... each point's height as last drawn (_soften), empty where a turn begins,
var _soft_dug := PackedFloat32Array()   # ... its groove,
var _soft_o: float = 0.0                # ... the first point's place then, the spacing, the clock and how many marks the match had
var _soft_d: float = 0.0
var _soft_t: float = 0.0
var _soft_n: int = 0
var _turn_x: float = 0.0                # ... don't slide over the ground as the camera moves
var _line_turn: bool = false            # the line the texture holds was a turning one (a change either way eases, as a change of spacing does)
var line_count := PackedInt64Array([0, 0, 0, 0, 0])   # ... since the match began: readings, points read of the ground, sums of the new craters' floors for them, their rims, points or columns asked of the store (line_count_check)
var line_reads: int = 0                # the times it was read (the checks)
var _fill_at: int = 0
var _fill_dt: float = float(RenderLook.TILE_FILL_TARGET_US)
var _walk_x: float = 1.0e18
var _walk_hd := Vector3.ZERO
var _walk_v: int = -1
var _paused_at: int = -1             # the tick the match is held at, once a frame of the pause has been drawn (pause_still)
var _m_sent := Basis.IDENTITY
var _st_sent: int = -1                   # see-through: the switch and the lens's depth as last sent to the buildings
var _st_lens: float = 0.0
var _walk_z: float = -1.0
var _walk_y: float = -1.0
var _world_mats: Array = []
var _chunks: Array = []
var _chunk_x: float = 1.0e18
var _prof := PackedFloat32Array()
var _street_x: float = NAN              # streets-laid: the laid line's place the nearest districts were picked about, the state they were picked from,
var _street_s: SimState = null
var _laid: Dictionary = {}              # ... and World's read of the laid line for that state (WorldLanes.laid: {} off a field world, painted as before)
var _prof_top := PackedFloat32Array()    # line_water: the water's top at each of the profile's points
var _prof_dug := PackedFloat32Array()    # how deep a groove is at each of the profile's points
var _dug: bool = false                   # ... and whether any is
var _prof_rows := PackedFloat32Array()   # the profile and four rows of its lowest within 1, 2, 4 and 8 points either side (tile_fore's window); with F2 a fifth, 16
var _prof_img: Image
# swing-line's ease (docs/rendering/pending/swing-ease): a swing's first frame swaps F2's 128 points fixed to the planet for 64 about the camera,
# and its last swaps them back; the near ground jumped 32 to 55 px on that one frame, and 22 to 37 px where a zoom halved or doubled F2's
# spacing (crater_still, 2026-12-18). The line the texture held is
# kept as a second texture, and the shader mixes the two lines' heights (plane_mix) over RenderLook.LINE_EASE_FRAMES frames: on the frame the
# points change the picture is the old line's. 64 points can't hold 128's crater front, so the mix is the shader's, not a re-read.
var _line_n: int = 0                     # the line the texture holds: its points and rows, and its spacing (0: about the camera),
var _line_nr: int = 0
var _line_d: float = 0.0
var _line_pv := Vector3.ZERO             # ... the great circle its points lie on: a0 + k * da radians from pv towards hd
var _line_hd := Vector3.ZERO
var _line_a0: float = 0.0
var _line_da: float = 0.0
var _ease_left: int = 0                  # frames left of the ease, and the old line: its great circle, its texture and (for the twins) its rows
var _ease_pv := Vector3.ZERO
var _ease_hd := Vector3.ZERO
var _ease_a0: float = 0.0
var _ease_da: float = 1.0
var _old_tex: ImageTexture
var _old_rows := PackedFloat32Array()
var _old_n: int = 0
var ramp: RenderNearRamp = null          # the near ground held by place, in the sight line's stead (RenderNearRamp.on); null while it isn't
var _mix: float = 1.0                    # plane_mix as set: 1 the line alone
var _prof_tex: ImageTexture
var _q := PackedFloat32Array()
var _copy_t: int = 0
var _hd := Vector3.ZERO
var _sd := Vector3.ZERO
var _pv := Vector3.ZERO
var _hd0 := Vector3.ZERO
var _sd0 := Vector3.ZERO
var _reach: float = 1.0e9
var _ahead_tick: int = -1
var water_mat: ShaderMaterial
var mm_w: MultiMesh
var _node_w: MultiMeshInstance3D
var _buf_w := PackedFloat32Array()
var _drawn_w: int = 0
var _rings: Array = []
var _mark_tick: int = -1
var _mark_y: Dictionary = {}
var _mark_t: Dictionary = {}
var _tan: float = 0.5


func _init(p: PaneWorld, f: RenderTileField) -> void:
	pane = p
	field = f


## data/render/sight-line.json, read once (empty when missing): the sight line's switches (swingLine).
static func sight_data() -> Dictionary:
	if _sight.is_empty():
		var t: String = FileAccess.get_file_as_string("res://data/render/sight-line.json")
		var d = JSON.parse_string(t) if t != "" else null
		_sight = d if d is Dictionary else {"_none": true}
	return _sight


## data/render/still-ground.json, read once (empty when missing): still ground's switches (rims).
static var _still: Dictionary = {}
static func still_data() -> Dictionary:
	if _still.is_empty():
		var t: String = FileAccess.get_file_as_string("res://data/render/still-ground.json")
		var d = JSON.parse_string(t) if t != "" else null
		_still = d if d is Dictionary else {"_none": true}
	return _still


## The match's setup with the switch on: a Whole ring of a planet (the one great circle a strip can lie on).
static func setup_of(su: Dictionary) -> Dictionary:
	var out: Dictionary = su.duplicate()
	if not out.has("planet"):
		out["planet"] = RenderLook.TILE_PLANET
		out["touch"] = 3
	out["planetGen"] = gen
	var a = out.get("arena")   # a whole ring the arena names (the start call's pick) is a great circle too: kept
	var n = a.get("cols") if a is Dictionary else null
	if not (a is Dictionary and a.has("c") and a.has("t") and (n is int or n is float) and int(n) == WorldPlanetSize.colsOf(out)):
		out.erase("arena")
	return out


## The frame to draw: the rig's shown heading when it has one (SplitFrame.place), else the sim's.
static var shown: PackedFloat64Array = PackedFloat64Array()


static func _shown_frame(S: SimState):
	if shown.size() != 7 or S.frame == null:
		return S.frame
	var fr := SimState.Frame.new()
	fr.px = shown[0]; fr.py = shown[1]; fr.pz = shown[2]
	fr.tx = shown[3]; fr.ty = shown[4]; fr.tz = shown[5]
	fr.x0 = shown[6]
	return fr


## The horde's fall flight (PaneWorld._horde_carry): slots p and q changed bodies, and each body's water mark goes with it.
func carry_marks(p: int, q: int) -> void:
	for d in [_mark_y, _mark_t]:
		var a = d.get(p, null)
		var b = d.get(q, null)
		d.erase(p)
		d.erase(q)
		if a != null:
			d[q] = a
		if b != null:
			d[p] = b


## Reads this frame's camera and places the world. After the planet's update, in place of the split's culling (which
## would put the strip's ground back).
func apply(host: SimHost, cam_x: float, vp: Vector2, a: float = 1.0) -> void:
	_got_x = NAN   # (surface_here)
	_picture = [cam_x, vp, a]
	var S: SimState = host.S
	if S == null or not (S.planetRing is Dictionary) or S.planetRing.is_empty():
		return
	var lap: int = RenderFrameParts.start()
	if not _started:
		_begin()
		_started = true
	var tk: int = host.ticks
	var turned: float = _turn_at(tk)
	var wcx: float = SimWrap.wrap(cam_x)
	var fr: Array = field.frame_at(wcx, _shown_frame(S))
	_pv0 = fr[0]
	_hd0 = fr[1]
	_sd0 = fr[2]
	# Where the world's things were laid: the plan's frame at the same x. The sim's swing is the difference.
	var fp: Array = field.frame_at(wcx, S.frame0) if S.frame != null else fr
	_pvp = fp[0]
	_hdp = fp[1]
	_sdp = fp[2]
	# The turn about the pivot, in the camera's frame (along the line, up, toward the camera). At the camera it is
	# x' = x c - z s, z' = x s + z c.
	if turned == 0.0 or absf(SimWrap.sdx(cam_x, _pivot_x)) > 3000.0:
		_pivot_x = RenderTileField.middle_x(S)
	var ap: float = SimWrap.sdx(cam_x, _pivot_x) / field.R
	var m := Basis.IDENTITY if turned == 0.0 else Basis(Vector3(sin(ap), cos(ap), 0.0).normalized(), -deg_to_rad(turned))
	# On (along the line, up, toward the camera): from the plan's frame to the view's.
	var plan := Basis(Vector3(_hdp.dot(_hd0), _hdp.dot(_pv0), _hdp.dot(_sd0)), Vector3(_pvp.dot(_hd0), _pvp.dot(_pv0), _pvp.dot(_sd0)), Vector3(_sdp.dot(_hd0), _sdp.dot(_pv0), _sdp.dot(_sd0)))
	var world_m: Basis = m * plan
	_hd = (_hd0 * m.x.x + _pv0 * m.y.x + _sd0 * m.z.x).normalized()
	_pv = (_hd0 * m.x.y + _pv0 * m.y.y + _sd0 * m.z.y).normalized()
	_sd = (_hd0 * m.x.z + _pv0 * m.y.z + _sd0 * m.z.z).normalized()
	var width: float = 2.0 * pane.cam_rig.half_width(vp.x)
	var reff: float = field.R / _share_at(width)
	if absf(reff - _reff) > 1.0e-3 * reff:
		_reff = reff
		RenderingServer.global_shader_parameter_set("globe_r", reff)
	pane.mats.set_globe(reff, cam_x, field.off_tex)
	if world_m != _m_sent:
		_m_sent = world_m
		for wm in _world_mats:
			wm.set_shader_parameter("globe_m", world_m)
	var st: int = 1 if RenderSeeThrough.acts(host.S) else 0   # see-through: the band stands every building, and clears the lens
	if st != _st_sent or (st == 1 and absf(pane.cam_rig.position.z - _st_lens) > 0.5):
		_st_sent = st
		_st_lens = pane.cam_rig.position.z
		for wm in [pane.planet._bld_mat, pane.planet._front_mat]:
			if wm != null:
				wm.set_shader_parameter("st_on", st)
				wm.set_shader_parameter("st_lens", Vector2(_st_lens, RenderSeeThrough.lens_clear()))
	if turned != _turn_sent:
		_turn_sent = turned
		if pane._sky_mat != null:
			pane._sky_mat.set_shader_parameter("sky_turn", deg_to_rad(turned))
	var lens: Vector3 = pane.lens if steady_lens else pane.cam_rig.position   # F1: the tiles' choice without the shake too
	var cam_d: float = lens.z
	var cam_h: float = maxf(lens.y, 1.0)
	mat.set_shader_parameter("pv", _pv)
	mat.set_shader_parameter("pv0", _pv0)
	mat.set_shader_parameter("pvp", _pvp)
	mat.set_shader_parameter("hdp", _hdp)
	mat.set_shader_parameter("sdp", _sdp)
	mat.set_shader_parameter("hd", _hd)
	mat.set_shader_parameter("sd", _sd)
	mat.set_shader_parameter("hd0", _hd0)
	mat.set_shader_parameter("sd0", _sd0)
	mat.set_shader_parameter("strip_x", SimWrap.wrap(cam_x))
	_paint_towns(S)
	if street_laid:
		_pick_streets(S, wcx)
	elif _street_s != null:   # the switch turned off: the strip's frame and the strip ground's districts again
		_street_s = null
		_laid = {}
		mat.set_shader_parameter("street_laid", 0.0)
		_copy_ground(pane.planet._terrain_mat)
	if _l0 != RenderTileField.LEVEL0:   # the vertex stage's level 0 (tile_read.gdshaderinc tile_l0): the planet's size, set when it changes
		_l0 = RenderTileField.LEVEL0
		mat.set_shader_parameter("tile_l0", float(_l0))
		water_mat.set_shader_parameter("tile_l0", float(_l0))
	if rims != _rims_sent:
		_rims_sent = rims
		_walk_v = -1
		mat.set_shader_parameter("tile_rims", 1.0 if rims else 0.0)
		water_mat.set_shader_parameter("tile_rims", 1.0 if rims else 0.0)
	for wk in ["pv", "pv0", "hd", "sd", "hd0", "sd0", "pvp", "hdp", "sdp", "strip_x"]:
		water_mat.set_shader_parameter(wk, mat.get_shader_parameter(wk))
	for ck in ["calm_step", "calm_part", "calm_run", "calm_fall", "calm_own", "calm_pace"]:   # they come and go with the split (PlanetView.set_apart): every frame, not with the ground's copy every 30
		mat.set_shader_parameter(ck, pane.planet._terrain_mat.get_shader_parameter(ck))
	for k in ["wl_mul", "wl_add", "fore_cam"]:
		mat.set_shader_parameter(k, pane.planet._terrain_mat.get_shader_parameter(k))
		water_mat.set_shader_parameter(k, pane.planet._terrain_mat.get_shader_parameter(k))
	water_mat.set_shader_parameter("crater_now", S.T)
	water_mat.set_shader_parameter("shore_line", pane.planet._water_mat.get_shader_parameter("shore_line"))   # run_calm's: with the ground's calm_pace, in the same frame
	_water_marks(S, tk)
	var held: bool = pause_still and host.paused and host.ticks > 0 and host.ticks == _paused_at
	_paused_at = host.ticks if host.paused else -1
	if not held:
		pane.planet._tile_foot_slice(S, _pv)
	if crater_look:
		_scar_slice(S)
	_clock = (float(host.ticks) + host.acc / SimConst.DT) * SimConst.DT
	_bowls(S)
	if marks != null:
		var feet: Array = []
		for f in (SimStage.bodies(S) if S.stage != null else S.fighters):
			feet.append(field.dir_at(float(f.x), float(f.z) if "z" in f else 0.0, S.frame))
		if marks.update(S, _clock, _pv, feet, func(q: Vector3, r: float) -> bool: return _under_feet(S, q, r), field):
			mat.set_shader_parameter("gm_n", marks.n)
	mat.set_shader_parameter("cb_now", _clock)   # by the render's clock: the opening's craters (S.T held at 0) open under the fighters standing in them
	mat.set_shader_parameter("crater_now", S.T)   # a record's colours open by it (crater_new): every frame, not with the ground's copy every 30
	if scars != null:
		mat.set_shader_parameter("gs_now", S.T)
		mat.set_shader_parameter("gs_r", SimField.R)
		if scars.update(S, _pv, S.T):
			mat.set_shader_parameter("gs_n", scars.counts)
	_copy_t += 1
	if _copy_t % 30 == 1:
		_copy_ground(pane.planet._terrain_mat)
		_copy_to(water_mat, pane.planet._water_mat)
	if RenderTileField.door_on:
		if host.ticks > 0:   # (nobody has seen the ground before the first tick)
			_look_out(cam_d, cam_h, reff, vp)
		else:
			_eye_now = []
			_eye_was = []
	if pane.planet.source == null and not held:
		# This frame's tiles first, then what's drawn of them, then the bodies' lift from it: filled last, a tile was in the lift a frame before it was in the picture.
		_look_ahead(S, tk)
		field.first = _under_bodies(host, a)
		field.touch = _touching(host, a) if RenderTileField.door_on else {}
		field.new_from = host.marks_before()
		field.own_lines = host.plough.lines(field, S) if RenderPlough.on and RenderPlough.cut_first else []
		field.still = host.paused
		field.cut_all = field.cut_all or (host.paused and pause_still)   # (what's left of a trench, all of it in the pause's first frame)
		field.last_fill = host.paused and pause_still and host.ticks > 0   # (before the first tick the fill goes on behind the menu: held)
		field.plough_off()
		lap = RenderFrameParts.lap("- before the ground's work", lap)
		field.hold_cards = rims and RenderTileRims.lean
		var fill0: int = RenderTileField.clock_us()
		field.fill(_fill_slice() if _load_us == 0 else _load_us)
		_fill_used = RenderTileField.clock_us() - fill0
		pane.planet.feet_now(S, _pv)
		lap = RenderFrameParts.lap("- the ground's work, grooves and all", lap)
		if rims:
			field.sealed_at = RenderTileRims.seal(field, field.sealed_at)
		lap = RenderFrameParts.lap("- edges laid", lap)
		field.cards_go()
		lap = RenderFrameParts.lap("- edges: to the graphics card", lap)
		_floors()
		if RenderPlough.on:
			field.plough_on(host.plough.shown(host, a))
		lap = RenderFrameParts.lap("- new craters' floors, the body's furrow", lap)
		if field.kept != null:
			field.kept.send()   # what all that changed there, in the frame it changed, as the 800 places are
		lap = RenderFrameParts.lap("- kept sizes: to the graphics card", lap)
	# The tiles again once the view has moved enough to change them.
	if absf(cam_x - _walk_x) > RenderLook.TILE_WALK_STEP or _hd.dot(_walk_hd) < 0.99999 or absf(cam_d - _walk_z) > 0.02 * cam_d or absf(cam_h - _walk_y) > 0.05 * cam_h or field.walks != _walk_v:
		_walk_hd = _hd
		_walk_v = field.walks
		_walk_x = cam_x
		_walk_z = cam_d
		_walk_y = cam_h
		_select(cam_d, cam_h, reff, vp)
	lap = RenderFrameParts.lap("- which tiles are drawn", lap)
	# The foreground rule's line (_profile). The shader reads it from where the camera is now, so out of a turn it is read again
	# once the camera has moved FORE_PROFILE_STEP along the line or zoomed by FORE_PROFILE_ZOOM, or the ground or the heading
	# under it changed (a mark or a tile anywhere else on the planet is no reason while the camera stands still: _line_edited). Read only when the tiles were chosen again, it kept an earlier, wider view's line while the camera
	# eased in, and a fighter landing under it had his feet behind the ground in front (Orb's intro, 2026-11-07). While the
	# line turns: every TILE_PROFILE_FRAMES frames, or on a move of TILE_PROFILE_MOVE, as before.
	_prof_wait -= 1
	var along: float = absf(SimWrap.sdx(_prof_x, cam_x))
	var due: bool = _prof_wait <= 0 or along > RenderLook.TILE_PROFILE_MOVE
	if not (S.swing != null and S.swing.active):
		due = (due and not field.field_world) or along > RenderLook.FORE_PROFILE_STEP or absf(width - _prof_w) > RenderLook.FORE_PROFILE_ZOOM * width or _hd.dot(_prof_hd) < 0.9999999 or _line_edited(S, along != 0.0 or width != _prof_w or _hd != _prof_hd)
	# F2 (planet_line): the points are the planet's, a whole spacing apart from a snapped start, so the line is read again only when its window
	# moves a whole spacing, its spacing changes, the heading turns or the ground changed (an edit after the camera has moved at all is read again,
	# as before: a rollback's records in the same places are only seen that way). NAN: the points about the camera, as before (in a swing, or for
	# the frame the kept line is laid again).
	var lu: float = _line_u(S, cam_x) if planet_line and not (S.swing != null and S.swing.active) else NAN
	var turn: bool = swing_line and planet_line and turn_snap and S.swing != null and S.swing.active and field.field_world
	if turn:
		if not _turn:
			_soft.clear()
		_turn_u = cam_x if not _turn else _turn_u + SimWrap.sdx(_turn_x, cam_x)
		_turn_x = cam_x
	_turn = turn
	if not is_nan(lu):
		var step: float = _line_step(width)
		var o: float = floor((lu - 1.4 * width) / step) * step
		due = o != _prof_o or step != _prof_d or _hd.dot(_prof_hd) < 0.9999999 or _line_edited(S, along != 0.0 or width != _prof_w or _hd != _prof_hd)
		_prof_o = o
		_prof_d = step
	elif turn:
		# The turning line (LINE_TURN_SNAP): 64 points a whole spacing apart along the strip, counted from where the turn began. The strip's x is the
		# sim's place on the line, which the turn swings about its pivot, so a point stays where it is on the ground while the camera moves.
		var tstep: float = _turn_step(width)
		_prof_o = floor((_turn_u - 1.4 * width) / tstep) * tstep
		_prof_d = tstep
		lu = _turn_u
		due = true
	elif _prof_d > 0.0:
		_prof_d = 0.0
		due = true
	if swing_line and S.swing != null and S.swing.active:
		# swing-line (docs/rendering/pending/swing-line): through a swing the heading turns every frame; a line read only every
		# TILE_PROFILE_FRAMES was sampled along the old heading in between, so the ground in front of the fighters sank and snapped back by up
		# to 54 px every 4 frames (crater_still in Orb's state, 2026-12-18). Read every frame while it turns.
		due = true
	var ramped: bool = RenderNearRamp.on and field.field_world
	if due and not ramped:
		_prof_wait = RenderLook.TILE_PROFILE_FRAMES
		_prof_x = cam_x
		_prof_w = width
		_prof_n = int(S.storeN)
		_prof_v = field.version
		_prof_hd = _hd
		_profile(S, cam_x, width, lu)
	lap = RenderFrameParts.lap("- the line in front of the fighters", lap)
	if _prof_d > 0.0:   # F2: the shader reads by where the camera is now, and picks its window by distance: today's points were 2.8 widths / 63 apart
		var pk: float = log(2.8 * width / 63.0 / _prof_d) / log(2.0)
		mat.set_shader_parameter("plane_o", _prof_o - lu)
		water_mat.set_shader_parameter("plane_o", _prof_o - lu)
		mat.set_shader_parameter("plane_k", pk)
		water_mat.set_shader_parameter("plane_k", pk)
		mat.set_shader_parameter("fore_soft", FORE_SOFT if soft_line else 0.0)
		water_mat.set_shader_parameter("fore_soft", FORE_SOFT if soft_line else 0.0)
	_ease(width)
	if ramped:
		if ramp == null:
			ramp = RenderNearRamp.new()
		ramp.update(S, field, _pv, _hd, _sd, 0.5 * width, S.swing != null and S.swing.active, RenderNearRamp.spread(pane.cam_rig.transform, tan(deg_to_rad(pane.cam_rig.fov * 0.5)), vp.x / maxf(vp.y, 1.0)), _mark_open if RenderNearRamp.settles else Callable())
		ramp.uniforms([mat, water_mat], _pv, field.R)
		_dug = ramp.dug
	elif ramp != null:   # switched off: the sight line's texture and its own points again
		ramp = null
		_prof_o = NAN
		_prof_w = -1.0
		for rm in [mat, water_mat]:
			rm.set_shader_parameter("ramp_n", 0)
			rm.set_shader_parameter("plane_tex", _prof_tex)
	_cull_chunks(cam_x, cam_h, reff)
	# The sky's horizon is the globe's, from the camera's height over the ground below it.
	var edge_at: Array = air_edge(Vector3(0.0, cam_h, cam_d), reff)
	if pane._sky_mat != null:
		pane._sky_mat.set_shader_parameter("horizon", edge_at[1])
		pane._sky_mat.set_shader_parameter("sky_lean", edge_at[0])
	pane.mats.set_sky("horizon", edge_at[1])
	pane.mats.set_sky("sky_lean", edge_at[0])
	pane.mats.set_sky("air_thin", 1.0 if air_above else 0.0)
	if pane.planet.source == null:
		field.bodies = host.bodies_drawn(a)
		field.keep_off(cam_x, RenderLook.TILE_OFF_COLS / 2 if S.swing != null and S.swing.active else RenderLook.TILE_OFF_COLS)
	RenderFrameParts.lap("- the rest of the ground", lap)


static var air_above: bool = false                  # data/render/sight-line.json air.on; --airabove
static var air_span := Vector2(4500.0, 9000.0)      # ... air.from and air.to, in units: under the first nothing changes, from the second on the edge is the globe's own

## Where the sky begins from `lens` over a globe of radius reff, its top at 0, 0, 0: [how far "up" leans toward the lens, as sine and cosine; the tan of the edge's elevation from there]. Straight up and the lens's height
## alone, as ever, put the edge too low, since the lens stands before the globe's top and not over it: from 305 body heights by 38 to 96 pixels, and the thin band of air was behind the land (docs/rendering/from-high-up.md).
static func air_edge(lens: Vector3, reff: float) -> Array:
	var hz: float = -tan(acos(reff / (reff + lens.y)))
	var part: float = smoothstep(air_span.x, air_span.y, lens.y) if air_above else 0.0
	if part <= 0.0:
		return [Vector2(0.0, 1.0), hz]
	var lean: float = part * atan2(lens.z, reff + lens.y)
	var down: float = lerpf(acos(reff / (reff + lens.y)), acos(reff / Vector2(reff + lens.y, lens.z).length()), part)
	return [Vector2(sin(lean), cos(lean)), -tan(down)]


var _picture: Array = []     # the last picture's camera, window and share of a tick
var _load_us: int = 0        # the load's slice for the fill (at_load), 0: play's own
var _fill_used: int = 0      # what the last fill took


## The load's: the last picture looked at once more, with so much time for the tiles it wants (render/core/ground_second.gd). What the fill took of it; 0 before a first picture.
func at_load(host: SimHost, us: int) -> int:
	if _picture.is_empty():
		return 0
	field.frame_room = false
	_fill_used = 0
	_load_us = us
	apply(host, _picture[0], _picture[1], _picture[2])
	_load_us = 0
	_fill_at = 0   # (the first frame of play isn't measured from the load)
	return _fill_used


## The fill's slice: its least, and a share of the room this machine has under the frame's target, by the frame time smoothed over a few frames.
func _fill_slice() -> int:
	var now: int = Time.get_ticks_usec()
	if _fill_at > 0:
		_fill_dt = lerpf(_fill_dt, float(now - _fill_at), 0.1)
	_fill_at = now
	field.frame_room = RenderTileField.steady_room if RenderTileField.steady_fill else _fill_dt < float(RenderLook.TILE_FILL_TARGET_US)
	if RenderTileField.steady_fill:   # a capture: its slow frames are its own, not the machine's room; its slice is play's at an ordinary frame, on the work clock
		return RenderTileField.steady_slice
	return clampi(RenderLook.TILE_FILL_US + int(RenderLook.TILE_FILL_ROOM * (float(RenderLook.TILE_FILL_TARGET_US) - _fill_dt)), RenderLook.TILE_FILL_US, RenderLook.TILE_FILL_MAX_US)


## Is a bowl at q, radius r, under a body on the ground? Then it's drawn open at once: the sim digs it at once, and an opening
## drawn under him has his feet in the ground for a quarter second (A1 clipping).
func _under_feet(S: SimState, q: Vector3, r: float) -> bool:
	for f in (SimStage.bodies(S) if S.stage != null else S.fighters):
		if float(f.y) - WorldTerrain.groundY(S, float(f.x)) > RenderLook.BOWL_FEET_LIFT:
			continue
		if field.dir_at(float(f.x), float(f.z) if "z" in f else 0.0, S.frame).distance_to(q) * field.R < r * (1.0 + WorldCrater.RIM_OUT):
			return true
	return false


## The bowls the vertex stage draws: World's store is append-only, so a frame reads only what's new, and the nearest few to the camera are chosen again now and then. A rollback that shortens the store starts the list again.
## A bowl opens over TILE_BOWL_OPEN from when the render first saw it, by its own clock (_clock): the record's time is the sim's
## clock, which stands at 0 through the opening, so the first-meteor landing's craters never opened while the fighters stood in
## them (Orb's play, 2026-11-07; World's docs/world/orb-looks-1107.md). Less the record's own age if the sim's clock ran since it
## was dug (a pane that came late); one already there when the list starts is open.
func _bowls(S: SimState) -> void:
	var fresh: bool = false
	# A body on a new crater's level floor stands on it from the tick it's dug, as in its bowl: the floor opens with the bowl, so it's looked for as far out as the floor goes.
	var wide: float = maxf(1.0, WorldCraters.globeFlattenFade() / (1.0 + WorldCrater.RIM_OUT)) if RenderTileField.together and RenderTileField.floor_now and WorldCraters.globeFlatten() else 1.0
	if S.storeN < _cb_seen:
		_cb.clear()
		_cb_q.clear()
		_cb_by.clear()
		_cb_seen = 0
		_cb_fresh = true
	while _cb_seen < S.storeN:
		var o: int = _cb_seen * WorldStore.STRIDE
		if int(S.store[o]) == WorldStore.KIND_CRATER:
			var made: float = _clock - RenderLook.TILE_BOWL_OPEN - 1.0 if (_cb_fresh or _under_feet(S, Vector3(S.store[o + 1], S.store[o + 2], S.store[o + 3]), float(S.store[o + 4]) * wide)) else _clock - maxf(S.T - float(S.store[o + 8]), 0.0)
			_cb.append([S.store[o + 1], S.store[o + 2], S.store[o + 3], S.store[o + 4], S.store[o + 5], S.store[o + 6], made])
			_cb_q.append(Vector3(S.store[o + 1], S.store[o + 2], S.store[o + 3]))
			_cb_by[_cb_seen] = _cb[_cb.size() - 1]
			fresh = true
		_cb_seen += 1
	_cb_fresh = false
	# A bowl still opening snaps open once a body stands in it: the sim dug it at once (A1 clipping).
	for e in _cb:
		if float(e[6]) > _clock - RenderLook.TILE_BOWL_OPEN and _under_feet(S, Vector3(e[0], e[1], e[2]), float(e[3]) * wide):
			e[6] = _clock - RenderLook.TILE_BOWL_OPEN - 1.0
			fresh = true
	_cb_due -= 1
	var full: bool = _cb.size() > most_bowls and in_picture_first
	if not fresh and _cb_due > 0 and not (full and (_pv.distance_to(_cb_pv) * _reff > RenderLook.BOWL_FULL_STEP or _set_off() or _came_in())):
		return
	_cb_due = RenderLook.TILE_BOWL_FRAMES
	_cb_wait.clear()
	_cb_left = false
	var near: Array = []
	var feet: Array = []   # where the bodies stand: a bowl under one is drawn before any nearer the camera (A1 clipping)
	for f in (SimStage.bodies(S) if S.stage != null else S.fighters):
		feet.append(field.dir_at(float(f.x), float(f.z) if "z" in f else 0.0, S.frame))
	if full:
		near = _picture_first(feet)
	for k in range(_cb.size() if not full else 0):
		var e: Array = _cb[k]
		var q := Vector3(e[0], e[1], e[2])
		var dd: float = _pv.distance_squared_to(q)
		for fd in feet:
			if (fd as Vector3).distance_to(q) * field.R < 2.0 * float(e[3]) + RenderLook.BOWL_FEET_REACH:
				dd -= 16.0   # before every bowl by distance alone (a squared chord is under 4)
				break
		near.append([dd, k])
	if not full:
		near.sort()
	_cb_pv = _pv
	var n: int = mini(near.size(), mini(most_bowls, 16)) if not full else near.size()
	var far: float = maxf(RenderLook.TILE_BOWL_REACH, 3.0 * pane.cam_rig.half_width(1280.0)) / field.R
	for k in range(n, near.size()):   # then every other one that can be in the picture
		var e: Array = _cb[int(near[k][1])]
		if n >= most_bowls:
			break
		if _pv.distance_to(Vector3(e[0], e[1], e[2])) - float(e[3]) * (1.0 + WorldCrater.RIM_OUT) / field.R <= far:
			near[n] = near[k]
			n += 1
	_cb_a.resize(RenderLook.TILE_BOWLS)
	_cb_b.resize(RenderLook.TILE_BOWLS)
	for k in range(n):
		var e: Array = _cb[int(near[k][1])]
		_cb_a[k] = Vector4(e[0], e[1], e[2], e[3])
		_cb_b[k] = Vector4(e[4], e[5], e[6], 0.0)
	mat.set_shader_parameter("cb_n", n)
	mat.set_shader_parameter("cb_a", _cb_a)
	mat.set_shader_parameter("cb_b", _cb_b)
	mat.set_shader_parameter("cb_rim", Vector2(WorldCrater.RIM_IN, WorldCrater.RIM_OUT))
	mat.set_shader_parameter("cb_open", RenderLook.TILE_BOWL_OPEN)


## How far open the store's record k is in the picture, for the land in front of it (RenderNearRamp, settles). A crater's bowl is drawn by the vertex stage from the blow on (tile_bowls' curve), long before the tiles have
## the crater: asked of the tiles first, the land waited until the bowl stood open. All else is there once the tiles have it (1), and until then it isn't (under 0).
func _mark_open(k: int) -> float:
	var c = _cb_by.get(k)
	if c == null:
		return -1.0 if k >= field._marks_n or field._hide_all.has(k) else 1.0
	var o: float = clampf((_clock - float(c[6])) / RenderLook.TILE_BOWL_OPEN, 0.0, 1.0)
	return o * o * (3.0 - 2.0 * o)


## Has the view set off across the picture since the last choice of bowls, or turned round? A choice made at rest gives the places left over to the biggest craters just outside either side, and one made
## on the way left looks to the left alone. Kept for BOWL_FULL_STEP after that, it left out a big one the view was going to while smaller ones were drawn (crater_still_check's row 10 on alpha-1, 2026-12-28).
func _set_off() -> bool:
	var x: float = chart(_cb_pv).x
	return choose_on_turn and absf(x) > RenderLook.BOWL_TURN_STEP and signf(x) != _cb_back


## Has a crater come into the picture that had no place at the last choice, or was one in it left without for BOWL_LEFT_FRAMES? Until 2026-12-28 the choice stood for up to 15 frames all the same: two small ones behind
## the fight stayed shut in the picture for the sake of bigger ones that were only about to come in (crater_still_check's row 10 in Orb's state).
func _came_in() -> bool:
	if soon_first or not choose_on_turn:
		return false
	if _cb_left and _cb_due <= RenderLook.TILE_BOWL_FRAMES - RenderLook.BOWL_LEFT_FRAMES:
		return true
	if _cb_wait.is_empty():
		return false
	var dist: float = pane.cam_rig.dist
	var half: float = pane.cam_rig.half_width(1280.0)
	for k in _cb_wait:
		if k < _cb_q.size() and _outside(chart(_cb_q[k]), float(_cb[k][3]) * (1.0 + WorldCrater.RIM_OUT), dist, half) <= 0.0:
			return true
	return false


## How far outside the picture the edge of a crater lies that reaches r round p, in units at the fight's own depth.
func _outside(p: Vector2, r: float, dist: float, half: float) -> float:
	return (absf(p.x) - r) * dist / maxf(dist - p.y, 0.1 * dist) - half


## More craters than the vertex stage draws: the ones to draw, as _bowls' [key, which]. By nearness alone, craters beside, before and behind the picture, and those round bodies nobody sees, took the
## places of one at its edge, and it came in late as the camera went to it (crater_still_check's row 8 on a match with 50 of them, 2026-12-27). So: those in the picture under a body; then the biggest
## in it; then the biggest of those that can come in before the next choice (which is made in the frame one of them does, if it had no place); then the nearest to its edge; last those too small to see, too far off or under the horizon.
## feet: where the bodies stand.
func _picture_first(feet: Array) -> Array:
	var rig = pane.cam_rig
	var dist: float = rig.dist
	var zoom: float = rig.zoom
	var half: float = rig.half_width(1280.0)
	var sees: float = sqrt(2.0 * _reff) * (sqrt(maxf(rig.position.y, 1.0)) + sqrt(RenderLook.BOWL_HORIZON_HILL))   # as far off as the ground still shows over the horizon
	var stand := PackedVector3Array()   # the bodies in the picture, or nearly
	for fd in feet:
		if _pv.distance_to(fd) * _reff < sees:
			var b: Vector2 = chart(fd)
			if absf(b.x) * dist < (half + RenderLook.BOWL_SOON_REACH) * maxf(dist - b.y, 0.1 * dist):
				stand.append(fd)
	var back: float = signf(chart(_cb_pv).x) if _pv.distance_to(_cb_pv) * _reff > 1.0 else 0.0   # the side the view comes from: what is out of the picture there isn't about to come in
	_cb_back = back
	var keys := PackedInt64Array()   # a key in millionths, the smallest first, and which: numbers alone sort many times faster than pairs
	for k in range(_cb_q.size()):
		var q: Vector3 = _cb_q[k]
		var r: float = float(_cb[k][3]) * (1.0 + WorldCrater.RIM_OUT)
		var off: float = _pv.distance_to(q) * _reff
		if off - r > sees:
			keys.append(int(3.0e11 + off * 1.0e6) * 65536 + k)
			continue
		var p: Vector2 = chart(q)
		var away: float = dist - p.y   # from the lens, in depth
		var s: float = dist / maxf(away, 0.1 * dist)
		var size: float = r * s
		if away < -r or size * zoom < RenderLook.BOWL_SMALL_PX:
			keys.append(int(3.0e11 + off * 1.0e6) * 65536 + k)
			continue
		var out: float = _outside(p, r, dist, half)
		var key: float = 1.0 / (1.0 + size)
		if out > 0.0:
			var soon: bool = out < RenderLook.BOWL_SOON_REACH * s and p.x * back <= 0.0
			key = (1.0 if soon_first and back != 0.0 else 2.0) + key if soon else 4.0 + out
		else:
			key += 1.0
			var by: float = (r + RenderLook.BOWL_FEET_NEAR) / field.R
			for fd in stand:
				if q.distance_squared_to(fd) < by * by:
					key -= 1.0
					break
		keys.append(int(key * 1.0e6) * 65536 + k)
	keys.sort()
	_cb_was = Vector3i(0, 0, most_bowls)
	for k in range(keys.size()):
		var sure: int = keys[k] / 65536   # under 2,000,000: in the picture; under 4,000,000: about to come in
		if sure >= 4000000:
			break
		if sure < 2000000:
			_cb_was.x += 1
			_cb_left = _cb_left or k >= most_bowls
		else:
			_cb_was.y += 1
			if k >= most_bowls:
				_cb_wait.append(keys[k] % 65536)
	var near: Array = []
	for k in range(mini(keys.size(), most_bowls)):
		near.append([0.0, keys[k] % 65536])
	return near


## The level floors of the craters no tile has yet (RenderTileField.floors), each as open as its bowl, by the same clock and the same curve (tile_bowls), and all of them to every pane's ground.
func _floors() -> void:
	for e in field.floors:
		var c = _cb_by.get(e[0])
		var t: float = clampf((_clock - float(c[6])) / RenderLook.TILE_BOWL_OPEN, 0.0, 1.0) if c != null else 1.0
		e[4] = t * t * (3.0 - 2.0 * t)
	field.floors_send()


## Art's scar tapers to a point over the last quarter of its run at both ends. How far a column is from its run's ends isn't in the sim, so the view works it out from the sim's scorch, a slice a frame, and only reads.
func _scar_slice(S: SimState) -> void:
	var n: int = SimConst.NC
	var stop: int = mini(_scar_i + RenderLook.SCAR_SLICE, n)
	while _scar_i < stop:
		_scar_on[_scar_i] = 1 if S.scorch[_scar_i] >= RenderLook.SCAR_MIN else 0
		_scar_i += 1
	if _scar_i < n:
		return
	_scar_i = 0
	if _scar_on == _scar_was:
		return
	_scar_was = _scar_on.duplicate()
	_scar_w.fill(0.0)
	var i: int = 0
	while i < n:
		if _scar_on[i] == 0:
			i += 1
			continue
		var j: int = i
		while j < n and _scar_on[j] != 0:
			j += 1
		var q: float = maxf(float(j - i) * 0.25, 1.0)
		for k in range(i, j):
			_scar_w[k] = minf(1.0, minf(float(k - i) + 0.5, float(j - k) - 0.5) / q)
		i = j
	_scar_img.set_data(n, 1, false, Image.FORMAT_RF, _scar_w.to_byte_array())
	_scar_tex.update(_scar_img)


## Water's A1 (docs/world/low-impact-water.md), view only: a hollow ring where a body crosses or skims the surface, and a short V wake behind one
## flying low and fast. Read from the fighters' places, so nothing here is hashed. Rings no faster than 2 Hz a body.
func _water_marks(S: SimState, tk: int) -> void:
	if tk != _mark_tick:
		_mark_tick = tk
		var wa := PackedVector4Array()
		wa.resize(2)
		var wn: int = 0
		for i in range(S.fighters.size()):
			var f = S.fighters[i]
			if S.hordeOn and f.out:
				_mark_y.erase(i)   # the horde: an away body marks no water, and a new body there starts with no rise to ring
				continue
			var fx: float = float(f.x)
			var top: float = field.water_top(field.dir_at(fx, 0.0, S.frame))
			if top < -1.0e8:
				continue
			var over: float = float(f.y) - top
			var last: float = float(_mark_y.get(i, over))
			_mark_y[i] = over
			if ((last > 0.0) != (over > 0.0) or absf(over) < RenderLook.TILE_RING_NEAR) and absf(last - over) > RenderLook.TILE_RING_MOVE and tk - int(_mark_t.get(i, -1000)) >= RenderLook.TILE_RING_TICKS:
				_mark_t[i] = tk
				_rings.append(Vector4(fx, 0.0, float(S.T), clampf(120.0 + absf(last - over) * 12.0, 120.0, 420.0)))
				if _rings.size() > 6:
					_rings.pop_front()
			if wn < 2 and over > 0.0 and over < RenderLook.TILE_WAKE_UP and absf(float(f.vx)) > RenderLook.TILE_WAKE_SPEED:
				wa[wn] = Vector4(fx, 0.0, signf(float(f.vx)), minf(absf(float(f.vx)) * 0.25, 1500.0) * (1.0 - over / RenderLook.TILE_WAKE_UP))
				wn += 1
		var ra := PackedVector4Array()
		var rb := PackedVector4Array()
		ra.resize(6)
		rb.resize(6)
		var rn: int = 0
		for r in _rings:
			if float(S.T) - float(r.z) < RenderLook.TILE_RING_S:
				ra[rn] = r
				rb[rn] = Vector4(RenderLook.TILE_RING_LIFT, RenderLook.TILE_RING_S, 0.0, 0.0)
				rn += 1
		water_mat.set_shader_parameter("ww_n", rn)
		water_mat.set_shader_parameter("ww_a", ra)
		water_mat.set_shader_parameter("ww_b", rb)
		water_mat.set_shader_parameter("wk_n", wn)
		water_mat.set_shader_parameter("wk_a", wa)


## Anything flying fast will be over ground nothing has asked for yet: ask for it, a couple of seconds ahead of it.
func _look_ahead(S: SimState, tk: int) -> void:
	if tk == _ahead_tick or tk % RenderLook.TILE_AHEAD_TICKS != 0:
		return
	_ahead_tick = tk
	for f in S.fighters:
		if absf(float(f.vx)) > RenderLook.TILE_AHEAD_SPEED:
			field.ask_around(float(f.x) + float(f.vx) * RenderLook.TILE_AHEAD_S, S.frame)


## The tiles under every body near the ground and under where a fast one will be in the next moments, coarsest first. By distance from the camera and level by level they came last of all a view's,
## 160 of them, so a thrown body slid over ground of points 256 units apart, where a trench narrower than that is a row of pits. A level he'd have crossed before its tile is made is left out:
## on a slow machine a tile takes most of a second, and at full speed only the two coarsest are wide enough to be there in time. The finer ones come as he slows.
func _under_bodies(host: SimHost, a: float) -> Array:
	var out: Array = []
	var S: SimState = host.S
	if not field.field_world:
		return out
	var at: Array = []   # [direction, his speed]
	var by: Array = []   # where a throw being wound up will send the one beside him
	var step: float = maxf(RenderLook.TILE_FIRST_STEP_S, field.tile_frames / 60.0 * RenderLook.TILE_FIRST_STEP_X)
	for i in range(S.fighters.size()):
		var g: float = host.ground_under(i, a)
		if is_nan(g) or host.away(i) or host.fighter_pose(i, a).y - g > RenderLook.TILE_LIFT_TO:
			continue
		var v: float = float(S.fighters[i].vx)
		for s in range(RenderLook.TILE_FIRST_STEPS if absf(v) >= RenderLook.TILE_FIRST_SPEED else 1):
			at.append([field.dir_at(SimWrap.wrap(host.fighter_x(i, a) + v * step * float(s)), host.fighter_z(i, a), S.frame), absf(v)])
		if DirBeamMove.stage(S.fighters[i]) <= 0:
			continue
		for j in range(S.fighters.size()):   # he holds a charge: the wide tiles the other will slide over are made while it lasts, away from him first. Made as he slid, they changed the ground's shape beside the new trench
			var gap: float = SimWrap.sdx(float(S.fighters[i].x), float(S.fighters[j].x))
			if j == i or host.away(j) or absf(gap) > RenderLook.TILE_THROW_NEAR:
				continue
			for way in [1.0, -1.0]:
				for s in range(1, RenderLook.TILE_THROW_STEPS + 1):
					for z in [0.0, -RenderLook.TILE_THROW_BESIDE, RenderLook.TILE_THROW_BESIDE]:
						by.append(field.dir_at(SimWrap.wrap(float(S.fighters[j].x) + (1.0 if gap >= 0.0 else -1.0) * way * RenderLook.TILE_THROW_STEP * float(s)), z, S.frame))
	for L in range(1, RenderTileField.LEVELS):
		var over: float = field.edge() / float(RenderTileField.level_n(L)) * 60.0 / field.tile_frames   # the speed that crosses one of this level in the time it takes to make
		for e in at:
			if float(e[1]) > over and L > 1:
				continue
			var k: int = RenderTileField.key_at(e[0], L)
			if not field.has(k) and not out.has(k):
				out.append(k)
		for d in by if L < RenderLook.TILE_GROOVE_LEVEL else []:
			var k: int = RenderTileField.key_at(d, L)
			if not field.has(k) and not out.has(k):
				out.append(k)
	if RenderTileField.queue_on and RenderTileField.door_on:   # ... and with the door, which keeps a finished tile waiting, round every fighter, however high he flies, and where he'll be: he may come down there
		for L in range(1, RenderTileField.LEVELS - 1):
			for i in range(S.fighters.size()):
				if host.away(i):
					continue
				for ahead in [0.0, 0.5, 1.0]:
					for side in [0.0, -300.0, 300.0]:
						var k: int = RenderTileField.key_at(field.dir_at(SimWrap.wrap(host.fighter_x(i, a) + float(S.fighters[i].vx) * ahead + side), host.fighter_z(i, a), S.frame), L)
						if not field.has(k) and not out.has(k):
							out.append(k)
	return out


## The tiles the door lets in while they're seen (RenderTileField.touch): those a fighter touches now, his feet under TOUCH_NEAR units over the match's ground, or will within a tenth of a second as he goes. Never by the
## camera or by how much of the picture is new, and nothing wider without Legal (RL-594). What's under him higher up, or further ahead, is made first (_under_bodies) and waits outside.
const TOUCH_NEAR: float = 40.0
const TOUCH_SOON: Array = [0.0, 0.05, 0.1]
func _touching(host: SimHost, a: float) -> Dictionary:
	var out: Dictionary = {}
	var S: SimState = host.S
	if not field.field_world:
		return out
	for i in range(S.fighters.size()):
		if host.away(i):
			continue
		var y: float = host.fighter_pose(i, a).y
		var z: float = host.fighter_z(i, a)
		for s in TOUCH_SOON:
			var x: float = SimWrap.wrap(host.fighter_x(i, a) + float(S.fighters[i].vx) * float(s))
			if y + float(S.fighters[i].vy) * float(s) - WorldTerrain.groundY(S, x, z) > TOUCH_NEAR:
				continue
			var d: Vector3 = field.dir_at(x, z, S.frame)
			for L in range(1, RenderTileField.LEVELS):
				out[RenderTileField.key_at(d, L)] = true
	return out


## The planet is being built again, so its copies are going: this drive ends with them.
func drop() -> void:
	field.forget_wants(get_instance_id())
	field.eyes.erase(get_instance_id())
	for m in [mat, water_mat]:   # the next match's ground tracks its own: these kept the old field's textures in the pane's RenderMats (QA's hour run)
		if m != null:
			pane.mats.untrack(m)
			field.floor_mats.erase(m)
	if _node != null:
		_node.queue_free()
		_node = null
	if _node_w != null:
		_node_w.queue_free()
		_node_w = null
	_chunks.clear()


func _begin() -> void:
	var planet: PlanetView = pane.planet
	var big := AABB(Vector3(-4.0e6, -4.0e6, -4.0e6), Vector3(8.0e6, 8.0e6, 8.0e6))
	for c in planet._copies:
		var k: int = int(c.get_meta("k"))
		for g in c.get_children():
			if not (g is GeometryInstance3D):
				continue
			var nm: String = g.name
			if k != 0 or nm.begins_with("Terrain") or nm.begins_with("Water") or nm.begins_with("FarTowns"):
				(g as GeometryInstance3D).layers = 0
				continue
			var own: AABB = (g as MultiMeshInstance3D).multimesh.custom_aabb if g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh != null else AABB()
			(g as GeometryInstance3D).custom_aabb = big
			if own.size.x > 0.0 and own.size.x < SimConst.W * 0.5:
				_chunks.append([g, own.position.x + own.size.x * 0.5, own.size.x * 0.5])
	_world_mats = [planet._bld_mat, planet._front_mat, planet._tree_mat, planet._cover_mat]
	for m in planet._crowd_mats:
		_world_mats.append(m)
	_world_mats = _world_mats.filter(func(m): return m != null)
	for m in _world_mats:
		m.set_shader_parameter("globe_world", 1.0)
		m.set_shader_parameter("globe_near_mode", near_mode)
		m.set_shader_parameter("globe_band", RenderLook.TILE_BAND)
		m.set_shader_parameter("globe_small", 0.0 if m == planet._bld_mat or m == planet._front_mat else 1.0)
		if RenderSeeThrough.trees and (m == planet._tree_mat or m == planet._cover_mat):   # (the origin of each instance is its foot)
			m.set_shader_parameter("globe_foot", 1.0)
	_make_tiles()


## The planet's own points (RenderTileStore), for one of the two materials.
func _kept_to(m: ShaderMaterial) -> void:
	m.set_shader_parameter("tile_kept", 1.0 if field.kept != null else 0.0)
	if field.kept != null:
		m.set_shader_parameter("kept_h", field.kept.heights)
		m.set_shader_parameter("kept_c", field.kept.kinds)


func _make_tiles() -> void:
	mat = ShaderMaterial.new()
	mat.shader = load("res://render/shaders/terrain_tile.gdshader")
	_copy_ground(pane.planet._terrain_mat)
	mat.set_shader_parameter("hts", field.hts)
	mat.set_shader_parameter("ids", field.ids)
	_kept_to(mat)
	_prof.resize(64)
	_prof_rows.resize(64 * 6)
	_prof_img = Image.create_from_data(64, 6, false, Image.FORMAT_RF, _prof_rows.to_byte_array())
	_prof_tex = ImageTexture.create_from_image(_prof_img)
	mat.set_shader_parameter("plane_tex", _prof_tex)
	_old_tex = ImageTexture.create_from_image(_prof_img)
	mat.set_shader_parameter("plane_old_tex", _old_tex)
	mat.set_shader_parameter("crack_planet", 1.0 if crack_planet else 0.0)
	mat.set_shader_parameter("street_laid", 0.0)   # streets-laid: on with World's read of the laid line, at the first frame (_pick_streets)
	if ground_marks:
		marks = RenderGroundMarks.new(RenderLook.GROUND_MARKS_MAX_WEB if OS.has_feature("web") else RenderLook.GROUND_MARKS_MAX)
		mat.set_shader_parameter("gm_tex", marks.tex)
		mat.set_shader_parameter("gm_view", gm_view)
	if RenderGroundCracks.on:
		var cu: Dictionary = RenderGroundCracks.uniforms()
		for k in cu:
			mat.set_shader_parameter(k, cu[k])
		var du: Dictionary = RenderGroundDepth.uniforms()   # the cracks open the healthy ground's own cells: its table, whether or not it draws
		for k in ["gd_tex", "gd_k", "gd_oct", "gd_row"]:
			mat.set_shader_parameter(k, du[k])
	if RenderGroundDepth.on:
		var gu: Dictionary = RenderGroundDepth.uniforms()
		for k in gu:
			mat.set_shader_parameter(k, gu[k])
	if RenderCraterBands.on:
		var bu: Dictionary = RenderCraterBands.uniforms()   # crater bands: dug ground as its layers
		for k in bu:
			mat.set_shader_parameter(k, bu[k])
	var eu: Dictionary = RenderGroundBorders.uniforms()   # where two kinds of ground meet (both 0: as before). The strip ground's shader has neither, so _copy_ground leaves them alone
	for k in eu:
		mat.set_shader_parameter(k, eu[k])
	water_mat = ShaderMaterial.new()
	mat.set_shader_parameter("wet_step", RenderTileField.wet_step)   # (set in main.gd, before any pane)
	water_mat.set_shader_parameter("wet_step", RenderTileField.wet_step)
	water_mat.shader = load("res://render/shaders/water_tile.gdshader")
	water_mat.render_priority = RenderMats.WATER_PRIORITY
	_copy_to(water_mat, pane.planet._water_mat)
	water_mat.set_shader_parameter("hts", field.hts)
	water_mat.set_shader_parameter("ids", field.ids)
	_kept_to(water_mat)
	water_mat.set_shader_parameter("plane_tex", _prof_tex)
	water_mat.set_shader_parameter("plane_old_tex", _old_tex)
	water_mat.set_shader_parameter("water_skirt", 0.0 if water_edge else 1.0)
	pane.mats.track(water_mat)
	mat.set_shader_parameter("fore_tone", 1.0 if fore_tone else 0.0)
	mat.set_shader_parameter("fore_relief", 1.0 if fore_relief else 0.0)
	mat.set_shader_parameter("fore_tone_k", RenderLook.FORE_TONE_K)
	mat.set_shader_parameter("fore_tone_ramp", RenderLook.FORE_TONE_RAMP)
	mat.set_shader_parameter("fore_flat_span", RenderLook.FORE_FLAT_SPAN)
	mat.set_shader_parameter("near_floor", 1.0 if near_floor else 0.0)
	mat.set_shader_parameter("near_floor_k", RenderLook.NEAR_FLOOR_K)
	mat.set_shader_parameter("near_floor_band", RenderLook.NEAR_FLOOR_BAND)
	mat.set_shader_parameter("crater_look", 1.0 if crater_look else 0.0)
	mat.set_shader_parameter("street_dry", 1.0 if street_dry else 0.0)
	mat.set_shader_parameter("scar_look", RenderLook.SCAR_LOOK)
	mat.set_shader_parameter("scar_fringe", RenderLook.SCAR_FRINGE)
	mat.set_shader_parameter("ice_cap", RenderLook.TILE_ICE_CAP)
	_scar_w.resize(SimConst.NC)
	_scar_w.fill(0.0)
	_scar_on.resize(SimConst.NC)
	_scar_on.fill(0)
	_scar_was.resize(SimConst.NC)
	_scar_was.fill(0)
	_scar_img = Image.create_from_data(SimConst.NC, 1, false, Image.FORMAT_RF, _scar_w.to_byte_array())
	_scar_tex = ImageTexture.create_from_image(_scar_img)
	mat.set_shader_parameter("scar_tex", _scar_tex)
	scars = RenderGroundScars.new() if RenderGroundScars.on else null
	mat.set_shader_parameter("gs_on", 1 if scars != null else 0)
	if scars != null:
		mat.set_shader_parameter("gs_tex", scars.tex)
		mat.set_shader_parameter("gs_tau", ImpactFx.HEAT_TAU)
		mat.set_shader_parameter("gs_scar_min", RenderLook.SCAR_MIN)
		mat.set_shader_parameter("gs_col", SimConst.COL)
	mat.set_shader_parameter("crater_rings", RenderLook.CRATER_RINGS)
	mat.set_shader_parameter("crater_steps", RenderLook.CRATER_STEPS)
	pane.mats.track(mat)
	field.floor_mats.append(mat)
	field.floor_mats.append(water_mat)
	# The tile mesh: 26 by 26 and a ring outside it: the skirt.
	var n: int = RenderTileField.CELLS + 1
	var n2: int = n + 2
	var vs := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var cells: float = float(RenderTileField.CELLS)
	for b in range(n2):
		for a in range(n2):
			vs.append(Vector3(float(a), 0.0, float(b)))
			uv.append(Vector2(float(a - 1) / cells, float(b - 1) / cells))
	for b in range(n2 - 1):
		for a in range(n2 - 1):
			var q: int = b * n2 + a
			idx.append_array([q, q + 1, q + n2, q + n2, q + 1, q + n2 + 1])
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = am
	mm.instance_count = MAX_TILES
	mm.visible_instance_count = 0
	_node = MultiMeshInstance3D.new()
	_node.multimesh = mm
	_node.material_override = mat
	_node.custom_aabb = AABB(Vector3(-4.0e6, -4.0e6, -4.0e6), Vector3(8.0e6, 8.0e6, 8.0e6))
	pane.planet.add_child(_node)
	_buf.resize(MAX_TILES * 16)
	# The water: the tiles with water in them, a second time, with the water's own shader.
	mm_w = MultiMesh.new()
	mm_w.transform_format = MultiMesh.TRANSFORM_3D
	mm_w.use_custom_data = true
	mm_w.mesh = am
	mm_w.instance_count = MAX_TILES
	mm_w.visible_instance_count = 0
	_node_w = MultiMeshInstance3D.new()
	_node_w.multimesh = mm_w
	_node_w.material_override = water_mat
	_node_w.custom_aabb = _node.custom_aabb
	pane.planet.add_child(_node_w)
	_buf_w.resize(MAX_TILES * 16)


func _copy_ground(src: ShaderMaterial) -> void:
	_copy_to(mat, src)


## The uniforms the tiles' materials take from a strip shader: all of them but COPY_NOT.
static func copy_names(sh: Shader) -> Array:
	var id: int = sh.get_instance_id()
	if _copy_names.has(id):
		return _copy_names[id]
	var out: Array = []
	for u in sh.get_shader_uniform_list():
		if not (u.name in COPY_NOT):
			out.append(u.name)
	if not out.is_empty():
		_copy_names[id] = out
	return out


func _copy_to(to: ShaderMaterial, src: ShaderMaterial) -> void:
	for nm in copy_names(src.shader):
		if street_laid and not _laid.is_empty() and nm in STREET_OWN:
			continue   # streets-laid: the tile ground picks its own, the nearest the camera (_pick_streets)
		var v: Variant = src.get_shader_parameter(nm)
		if v != null:
			to.set_shader_parameter(nm, v)


## streets-laid: World's read of the line the streets were laid on, sent once a match (a turn sends nothing), and the districts and their avenues
## nearest the camera's ground on it (the vertex stage's v_spx.x), sent again once it has moved RenderLook.STREET_PICK_STEP along it. The strip
## ground's list was the 16 widest of the table, once a match: on a planet of 374 districts most towns had no streets, and a seam town taken as
## the whole world had them everywhere. Off a field world (World's {}) the streets are painted as before.
func _pick_streets(S: SimState, _wcx: float) -> void:
	if not is_same(S, _street_s):
		_street_s = S
		_street_x = NAN
		_laid = WorldLanes.laid(S)
		mat.set_shader_parameter("street_laid", 0.0 if _laid.is_empty() else 1.0)
		if _laid.is_empty():
			_copy_ground(pane.planet._terrain_mat)   # the strip ground's districts again
			return
		mat.set_shader_parameter("laid_p", Vector3(_laid.p[0], _laid.p[1], _laid.p[2]))
		mat.set_shader_parameter("laid_t", Vector3(_laid.t[0], _laid.t[1], _laid.t[2]))
		mat.set_shader_parameter("laid_n", Vector3(_laid.n[0], _laid.n[1], _laid.n[2]))
		mat.set_shader_parameter("laid_x0", float(_laid.x0))
		mat.set_shader_parameter("laid_r", float(_laid.r))
	if _laid.is_empty():
		return
	var lx: float = SimWrap.wrap(float(_laid.x0) + float(_laid.r) * atan2(_pv.dot(Vector3(_laid.t[0], _laid.t[1], _laid.t[2])), _pv.dot(Vector3(_laid.p[0], _laid.p[1], _laid.p[2]))))
	if not is_nan(_street_x) and absf(SimWrap.sdx(_street_x, lx)) < RenderLook.STREET_PICK_STEP:
		return
	_street_x = lx
	var t: PackedFloat32Array = RenderLanes.table(S)
	var near: Array = RenderLanes.near_districts(t, PlanetView.STREET_SPANS, lx, SimConst.W)
	var spans: Array = []
	var idx: Array = []
	for d in near:
		spans.append(d[0])
		idx.append(d[1])
	var av: Array = RenderLanes.near_avenues(t, PlanetView.STREET_AVENUES, lx, SimConst.W, idx)
	mat.set_shader_parameter("span_n", spans.size())
	mat.set_shader_parameter("avenue_n", av.size())
	while spans.size() < PlanetView.STREET_SPANS:
		spans.append(Vector4.ZERO)
	while av.size() < PlanetView.STREET_AVENUES:
		av.append(Vector4.ZERO)
	mat.set_shader_parameter("street_spans", spans)
	mat.set_shader_parameter("avenues", av)


## The towns off the match's line (RenderTownPaint): World's table and each tile's list of towns, sent once it's there, once a match. Only with the streets laid on the planet: the shader tells the line's
## own streets from theirs by the laid line.
var town: RenderTownPaint = null
var _town_s: SimState = null
func _paint_towns(S: SimState) -> void:
	if is_same(S, _town_s):
		return
	var tab: PackedFloat32Array = WorldTownStreets.table(S) if street_laid and PlanetView.streets else PackedFloat32Array()
	if tab.is_empty() and town != null:
		town = null   # (the last match's)
		mat.set_shader_parameter("tp_n", 0)
	if tab.is_empty() and street_laid and WorldTownStreets.on() and S.tick == 0:
		return   # the match is still being made: asked again
	_town_s = S
	if tab.is_empty():
		return
	town = RenderTownPaint.make(tab, RenderTileField.LEVEL0, field.R)
	town.send(mat, tab, field.R)


## The left-out chunks of the crowd and the cover: the turn needs their boxes gone, not the culling, so they go by reach.
func _cull_chunks(cam_x: float, cam_h: float, reff: float) -> void:
	if absf(cam_x - _chunk_x) < RenderLook.TILE_CHUNK_STEP:
		return
	_chunk_x = cam_x
	var reach: float = reff * (acos(reff / (reff + cam_h)) + acos(reff / (reff + RenderLook.TILE_CHUNK_TALL))) + pane.cam_rig.position.z
	for e in _chunks:
		if not is_instance_valid(e[0]):
			continue   # a chunk the view made again (the cover's, for a new world)
		(e[0] as GeometryInstance3D).layers = 1 if absf(SimWrap.sdx(_pivot_x if _turn_sent != 0.0 else cam_x, float(e[1]))) - float(e[2]) < reach else 0


## see-through: where a plan place (x from the camera along the line, z in depth) is drawn in the view, as the shader's globe_dir has it
## (the globe's radius, its turn in a swing): its x along the view and its depth.
func bent_place(xr: float, z: float) -> Vector2:
	var r: float = _reff if _reff > 0.0 else field.R
	var zr: float = z / r
	var xa: float = xr / r
	var d: Vector3 = _m_sent * Vector3(cos(zr) * sin(xa), cos(zr) * cos(xa), sin(zr))
	return Vector2(atan2(d.x, d.y) * r, asin(clampf(d.z, -1.0, 1.0)) * r)


## ... and the other way: the plan place drawn at x along the view and depth z.
func plan_place(x: float, z: float) -> Vector2:
	var r: float = _reff if _reff > 0.0 else field.R
	var d: Vector3 = _m_sent.transposed() * Vector3(cos(z / r) * sin(x / r), cos(z / r) * cos(x / r), sin(z / r))
	return Vector2(atan2(d.x, d.y) * r, asin(clampf(d.z, -1.0, 1.0)) * r)


## Where the buildings' shader draws a point of the strip's plan at height y (bend.gdshaderinc globe_place, a thing that turns with the planet): in this pane's world.
func bent_at(xr: float, y: float, z: float) -> Vector3:
	var r: float = _reff if _reff > 0.0 else field.R
	var zr: float = z / r
	var xa: float = xr / r
	var d: Vector3 = _m_sent * Vector3(cos(zr) * sin(xa), cos(zr) * cos(xa), sin(zr))
	return d * (r + y) - Vector3(0.0, r, 0.0)


func _share_at(w: float) -> float:
	if share >= 1.0:
		return 1.0
	return lerpf(share, 1.0, clampf((log(w) - log(950.0)) / (log(2700.0) - log(950.0)), 0.0, 1.0))


func _turn_at(t: int) -> float:
	if rate <= 0.0:
		return 0.0
	if quick:
		return _quick_at(t)
	var per: float = rate / 60.0
	var te: int = int(ceil(360.0 / per)) + EASE
	var c: int = t % (te + HOLD)
	if c >= te:
		return 0.0
	var peak: float = 360.0 / float(te - EASE)
	if c < EASE:
		return fposmod(0.5 * peak * float(c * c) / float(EASE), 360.0)
	if c < te - EASE:
		return fposmod(peak * (float(c) - 0.5 * float(EASE)), 360.0)
	var r: int = te - c
	return fposmod(360.0 - 0.5 * peak * float(r * r) / float(EASE), 360.0)


func _quick_at(t: int) -> float:
	if _q.is_empty():
		var per: float = rate / 60.0
		var cur: float = 0.0
		var sgn: float = 1.0
		var sizes: Array = [15.0, 5.0, 10.0]
		var k: int = 0
		while _q.size() < 1600:
			var deg: float = float(sizes[k % 3])
			var n: int = int(ceil(deg / per + 5.0))
			var peak: float = deg / (float(n) - 5.0)
			for c in range(n):
				var a: float
				if c < 5:
					a = 0.5 * peak * float(c * c) / 5.0
				elif c < n - 5:
					a = peak * (float(c) - 2.5)
				else:
					var r2: int = n - c
					a = deg - 0.5 * peak * float(r2 * r2) / 5.0
				_q.append(cur + sgn * a)
			cur += sgn * deg
			for c in range(24):
				_q.append(cur)
			sgn = -sgn
			k += 1
	return fposmod(_q[t % _q.size()], 360.0)


## What this pane's camera can show this frame, for the building sweep (PlanetView.see_cap), before apply: the planet
## under it, its axes, its depth, how far a tile can show from it and the width of its view, as _select and _walk read
## them. [] under a test turn (--tilerate): the sweep then goes by its span.
func view_cap(S: SimState, tk: int, cam_x: float, vp: Vector2) -> Array:
	if _turn_at(tk) != 0.0:
		return []
	var fr: Array = field.frame_at(SimWrap.wrap(cam_x), S.frame)
	var reff: float = field.R / _share_at(2.0 * pane.cam_rig.half_width(vp.x))
	var cam_d: float = pane.cam_rig.position.z
	var cam_h: float = maxf(pane.cam_rig.position.y, 1.0)
	var reach: float = cam_d + reff * (acos(reff / (reff + cam_h)) + acos(reff / (reff + RenderLook.TILE_TALLEST)))
	return [fr[0], fr[1], fr[2], cam_d, reach, tan(deg_to_rad(pane.cam_rig.fov * 0.5)) * vp.x / maxf(vp.y, 1.0)]


func _select(cam_d: float, cam_h: float, reff: float, vp: Vector2) -> void:
	field.begin_wants(get_instance_id())
	_reach = cam_d + reff * (acos(reff / (reff + cam_h)) + acos(reff / (reff + RenderLook.TILE_TALLEST)))
	_tan = tan(deg_to_rad(pane.cam_rig.fov * 0.5)) * vp.x / maxf(vp.y, 1.0)
	if RenderTileField.queue_on:
		for f in range(6):
			for j in range(RenderTileField.LEVEL0):
				for i in range(RenderTileField.LEVEL0):
					_ask_for(f, 0, i, j, cam_d, cam_h, 0)
	_drawn = 0
	_drawn_w = 0
	_stand = 0.0
	stand_ins = 0
	_mesh_at.clear()
	var n0: int = RenderTileField.LEVEL0
	if n0 != _centres_l0:
		_centres.clear()
		_centres_l0 = n0
	if rims:
		_sizes(cam_d)
	for f in range(6):
		for j in range(n0):
			for i in range(n0):
				if rims:
					_draw_sizes(f, 0, i, j, cam_d)
				else:
					_walk(f, 0, i, j, cam_d)
	if _stand > 0.0 and deep_skirts:
		var deep: float = minf(_stand / RenderLook.TILE_SKIRT_UNIT, 15.9)
		for o in range(15, _drawn * 16, 16):
			var dl: float = floorf(_buf[o] / 16.0) * 16.0
			_buf[o] = maxf(_buf[o], dl + deep)
	if field.kept != null:
		field.kept.send()
	mm.visible_instance_count = 0
	mm.buffer = _buf
	mm.visible_instance_count = _drawn
	mm_w.visible_instance_count = 0
	mm_w.buffer = _buf_w
	mm_w.visible_instance_count = _drawn_w


## The tile walk's centres, kept by key (RenderTileField.key_of) for one LEVEL0 (one planet's size): the walk runs again every frame of a swing
## (the swing cost, docs/perf/rotation-drops-2026-12-19.md), and a tile's centre never changes.
var _stand: float = 0.0          # how far a skirt must hang while a stand-in is drawn (RenderLook.TILE_SKIRT_STAND): 0 with none
var stand_ins: int = 0           # ... and how many are drawn
static var one_height: bool = true   # tests only: false works every height out as it was, all the craters at all three corners and again for the shadow (body_height_check --as-before)
var surface_reads: int = 0           # heights worked out (body_height_check counts them)
var unseen: bool = false             # the body asked about is off this pane's screen: it takes the shared table's lift, and its shadow too (PaneWorld)
var _got_x: float = NAN              # surface_here's last place and its height
var _got_z: float = NAN
var _got_h: float = NAN
var _in_surface: bool = false        # _surface_in is asking for its three corners: the craters in _reach_k and the settings in _fore_got are theirs
var _reach_k := PackedInt32Array()
var _fore_got: Array = []
var _mesh_at: Dictionary = {}   # the mesh tiles drawn: RenderTileField.key_of at the mesh's own level -> its instance (surface_at)
static var _centres: Dictionary = {}
static var _centres_l0: int = -1


static func _centre_of(f: int, L: int, n: int, i: int, j: int) -> Vector3:
	var k: int = RenderTileField.key_of(f, L, i, j)
	var c = _centres.get(k)
	if c == null:
		c = _center(f, n, i, j)
		_centres[k] = c
	return c


static func _center(f: int, n: int, i: int, j: int) -> Vector3:
	var size: float = 2.0 / float(n)
	var s: float = -1.0 + (float(i) + 0.5) * size
	var t: float = -1.0 + (float(j) + 0.5) * size
	var fc: Array = RenderTileField.FACES[f]
	return ((fc[0] as Vector3) + (fc[1] as Vector3) * tan(s * PI / 4.0) + (fc[2] as Vector3) * tan(t * PI / 4.0)).normalized()


## THE QUEUE (RenderTileField.queue_on). The tiles this view needs or will soon, each with how much it shows that it's late: how much further apart the ground's points stand there now than its own would, by how large it is
## in the picture. By its middle, not its nearest edge: some edge of a wide tile is always near, so the widest came first, all round the camera, and the finest never (planet 4 from 2,000 units up). Ground seen
## nearly edge-on takes little of the picture and counts less (further off than QUEUE_FLAT times the camera's height), and ground outside the picture comes after what's in it (QUEUE_OUT units out it counts a quarter). As
## _walk splits, but QUEUE_ROUND units outside the picture too and a little sooner: a tile asked for only once it's in the picture can't be there before it.
const QUEUE_ROUND: float = 3000.0
const QUEUE_SOON: float = 1.3
const QUEUE_FLAT: float = 3.0
const QUEUE_OUT: float = 300.0
func _ask_for(f: int, L: int, i: int, j: int, cam_d: float, cam_h: float, has_l: int) -> void:
	var n: int = RenderTileField.level_n(L)
	var w: float = RenderTileField.edge() / float(n)
	var c: Vector3 = _centre_of(f, L, n, i, j)
	var a: float = atan2(c.cross(_pv).length(), c.dot(_pv))
	var d: float = a * field.R
	var s: float = a / maxf(sin(a), 1.0e-5) * field.R
	var x: float = c.dot(_hd) * s
	var depth: float = cam_d - c.dot(_sd) * s
	var reach: float = w * 0.8
	var off: float = maxf(absf(x) - reach - (maxf(depth, 0.0) + reach) * _tan, maxf(-reach - depth, d - reach - _reach))
	if off > QUEUE_ROUND:
		return
	var k: int = RenderTileField.key_of(f, L, i, j)
	var now: int = L if field.has(k) else has_l
	if L > 0:
		var away: float = maxf(Vector3(x, cam_h, depth).length(), 200.0)
		var show: float = (float(1 << (L - now)) - 1.0) * w / away * minf(1.0, w * w / (away * away)) * minf(1.0, QUEUE_FLAT * cam_h / away) / pow(1.0 + maxf(off, 0.0) / QUEUE_OUT, 2.0)
		if RenderTileField.door_on and off <= 0.0:
			show *= 0.25   # (it would wait at the door: what isn't in the picture yet goes first)
		field.want(k, d, maxf(show, 1.0e-9))
	if L + 1 < RenderTileField.LEVELS and maxf(d - w * 0.75, 0.0) < RenderLook.TILE_K * w * QUEUE_SOON:
		for q in range(4):
			_ask_for(f, L + 1, i * 2 + (q & 1), j * 2 + (q >> 1), cam_d, cam_h, now)


## How near the nearest of tile k is to this view's camera; INF when it was out of the last picture and is out of this one (RenderTileField.eyes, the door). By its circle and a little more, up and down left out: it says
## "seen" too often, never too seldom.
const EYE_ROOM: float = 400.0
var _eye_now: Array = []   # [_pv, _hd, _sd, how far off and high the camera is, the picture's half width at one unit, how far the ground is seen]
var _eye_was: Array = []
func _eye_on(k: int) -> float:
	var n: int = RenderTileField.level_n((k >> 3) & 7)
	var c: Vector3 = _center(k & 7, n, (k >> 6) & 511, k >> 15)
	var reach: float = RenderTileField.edge() / float(n) * 0.8 + EYE_ROOM
	var near: float = INF
	for e in [_eye_now, _eye_was]:
		if e.is_empty():
			continue
		var a: float = c.angle_to(e[0])
		var s: float = a / maxf(sin(a), 1.0e-5) * field.R
		var x: float = c.dot(e[1]) * s
		var depth: float = float(e[3]) - c.dot(e[2]) * s
		if depth < -reach or absf(x) - reach > (maxf(depth, 0.0) + reach) * float(e[5]) * 1.1 or a * field.R - reach > float(e[6]):
			continue
		near = minf(near, maxf(Vector3(x, e[4], depth).length() - reach, 200.0))
	return near


func _look_out(cam_d: float, cam_h: float, reff: float, vp: Vector2) -> void:
	RenderTileField.pixels = 2239.0 * maxf(vp.y, 1200.0) / 1200.0
	_eye_was = _eye_now
	_eye_now = [_pv, _hd, _sd, cam_d, cam_h, tan(deg_to_rad(pane.cam_rig.fov * 0.5)) * vp.x / maxf(vp.y, 1.0), cam_d + reff * (acos(reff / (reff + cam_h)) + acos(reff / (reff + RenderLook.TILE_TALLEST)))]
	field.eyes[get_instance_id()] = _eye_on


func _walk(f: int, L: int, i: int, j: int, cam_d: float) -> void:
	var n: int = RenderTileField.level_n(L)
	var w: float = RenderTileField.edge() / float(RenderTileField.level_n(L))   # a tile's width at level L, at the planet's size (12,800 / 2^L at medium)
	var c: Vector3 = _centre_of(f, L, n, i, j)
	var a: float = atan2(c.cross(_pv).length(), c.dot(_pv))
	var d: float = a * field.R
	var k: float = a / maxf(sin(a), 1.0e-5) * field.R
	var x: float = c.dot(_hd) * k
	var z: float = c.dot(_sd) * k
	var reach: float = w * 0.8
	var depth: float = cam_d - z
	if depth < -reach or absf(x) - reach > (maxf(depth, 0.0) + reach) * _tan:
		return
	if d - reach > _reach:
		return
	var split: bool = L < TILE_MAX_LEVEL and maxf(d - w * 0.75, 0.0) < RenderLook.TILE_K * w
	if split and L + 1 < RenderTileField.LEVELS and not RenderTileField.queue_on:
		# The mesh goes on whether or not the finer data are there, for what lies on the ground, and each part reads the finest it has (_emit). It waited for
		# all four of a finer level under 128: with one of them on its way, the ground under a fighter was drawn from points 256 units apart while his
		# lift was read from the finer tile already there (RenderTileField.height_at), and a thrown body slid up to 47 units over the ground.
		for q in range(4):
			field.want(RenderTileField.key_of(f, L + 1, i * 2 + (q & 1), j * 2 + (q >> 1)), d)
	if split:
		for q in range(4):
			_walk(f, L + 1, i * 2 + (q & 1), j * 2 + (q >> 1), cam_d)
		return
	_emit(f, L, i, j, w)


## One tile in the instance buffer: its face, its place on it, its layer and the data level, its morph.
## RIMS (RenderTileRims). Which tiles are drawn in four: _split. By distance alone, as _walk has it, for all that's in the picture or near it; then, since no tile may lie beside one more than a size
## wider, whatever that asks of the tiles round them. A tile goes in four once all four are made, the wide ones first (the fill makes them in that order).
var _split: Dictionary = {}
var _hope: Array = [{}, {}, {}, {}]        # by size: the tiles that would be in four if everything were made -> how far off they are
var _hoped := PackedInt32Array()           # what the picture itself asked for when _hope was made
var _split_at: Vector2i = Vector2i(-1, -1) # the ground's own count when _split was made (a tile stored, or let go)
var _rim_word: Dictionary = {}             # a drawn tile -> what it's told of the wider ones beside it
var _rims_sent: bool = false


func _sizes(cam_d: float) -> void:
	var asked := PackedInt32Array()
	var far := PackedFloat32Array()
	for f in range(6):
		for j in range(RenderTileField.LEVEL0):
			for i in range(RenderTileField.LEVEL0):
				_sizes_ask(RenderTileField.key_of(f, 0, i, j), cam_d, asked, far)
	var same: bool = asked == _hoped
	if same:
		for q in range(asked.size()):
			_hope[RenderTileRims.level(asked[q])][asked[q]] = far[q]
	else:
		_hoped = asked
		_hope = []
		for L in range(TILE_MAX_LEVEL):
			_hope.append({})
		for q in range(asked.size()):
			_hope[RenderTileRims.level(asked[q])][asked[q]] = far[q]
		for L in range(TILE_MAX_LEVEL - 1, 0, -1):
			for k in _hope[L]:
				_hope_for(RenderTileRims.parent(k), float(_hope[L][k]))
				for s in range(RenderTileRims.DA.size()):
					_hope_for(RenderTileRims.parent(RenderTileRims.beside(k, s)), float(_hope[L][k]))
	for L in range(TILE_MAX_LEVEL):
		for k in _hope[L]:
			for q in range(4):
				field.want(RenderTileRims.quarter(k, q), float(_hope[L][k]))
	var at := Vector2i(field.version, field.walks)
	if same and at == _split_at:
		return
	_split_at = at
	_split = {}
	_rim_word.clear()
	for L in range(TILE_MAX_LEVEL):
		for k in _hope[L]:
			if _can_split(k, L):
				_split[k] = true


func _hope_for(k: int, d: float) -> void:
	var at: Dictionary = _hope[RenderTileRims.level(k)]
	if not at.has(k):
		at[k] = d


## Its own four are made, and it and the four tiles of its size round it are there: none of them lies in a wider one.
func _can_split(k: int, L: int) -> bool:
	if L > 0 and not _split.has(RenderTileRims.parent(k)):
		return false
	for q in range(4):
		if not field.has(RenderTileRims.quarter(k, q)):
			return false
	if L > 0:
		for s in range(RenderTileRims.DA.size()):
			if not _split.has(RenderTileRims.parent(RenderTileRims.beside(k, s))):
				return false
	return true


func _sizes_ask(k: int, cam_d: float, asked: PackedInt32Array, far: PackedFloat32Array) -> void:
	var L: int = RenderTileRims.level(k)
	var w: float = RenderTileField.edge() / float(RenderTileField.level_n(L))
	var d: float = _in_picture(k, w, cam_d, rim_room)
	if d < 0.0 or maxf(d - w * 0.75, 0.0) >= RenderLook.TILE_K * w:
		return
	asked.append(k)
	far.append(d)
	if L + 1 < TILE_MAX_LEVEL:
		for q in range(4):
			_sizes_ask(RenderTileRims.quarter(k, q), cam_d, asked, far)


## How far a tile w wide is from the place under the camera, or -1 where neither it nor the ground `room` units round it can be in the picture: _walk's own test.
func _in_picture(k: int, w: float, cam_d: float, room: float) -> float:
	var c: Vector3 = _centre_of(k & 7, RenderTileRims.level(k), RenderTileField.level_n(RenderTileRims.level(k)), (k >> 6) & 511, (k >> 15) & 511)
	var a: float = atan2(c.cross(_pv).length(), c.dot(_pv))
	var d: float = a * field.R
	if all_round:
		return d
	var along: float = a / maxf(sin(a), 1.0e-5) * field.R
	var reach: float = w * 0.8 + room
	var depth: float = cam_d - c.dot(_sd) * along
	if depth < -reach or absf(c.dot(_hd) * along) - reach > (maxf(depth, 0.0) + reach) * _tan or d - reach > _reach:
		return -1.0
	return d


func _draw_sizes(f: int, L: int, i: int, j: int, cam_d: float) -> void:
	var k: int = RenderTileField.key_of(f, L, i, j)
	var w: float = RenderTileField.edge() / float(RenderTileField.level_n(L))
	if _in_picture(k, w, cam_d, 0.0) < 0.0:
		return
	if _split.has(k):
		for q in range(4):
			_draw_sizes(f, L + 1, i * 2 + (q & 1), j * 2 + (q >> 1), cam_d)
		return
	_emit(f, L, i, j, w)


## The three numbers a tile is told of the wider ones beside it (RenderTileRims.words), where the matrix has its face's third axis: the other two give that.
func _rim_words(o: int, k: int) -> void:
	var got = _rim_word.get(k)
	if got == null:
		got = RenderTileRims.words(k, _split, field)
		_rim_word[k] = got
	_buf[o + 2] = got.x
	_buf[o + 6] = got.y
	_buf[o + 10] = got.z


func _emit(f: int, L: int, i: int, j: int, w: float) -> void:
	if _drawn >= MAX_TILES:
		return
	var dl: int = mini(L, RenderTileField.LEVELS - 1)
	var di: int = i >> (L - dl)
	var dj: int = j >> (L - dl)
	var lay: int = field.layer_of(RenderTileField.key_of(f, dl, di, dj))
	while lay < 0 and dl > 0:
		dl -= 1
		di = i >> (L - dl)
		dj = j >> (L - dl)
		lay = field.layer_of(RenderTileField.key_of(f, dl, di, dj))
	if lay < 0:
		return
	if dl < mini(L, RenderTileField.LEVELS - 1):
		stand_ins += 1
		_stand = maxf(_stand, RenderLook.TILE_SKIRT_STAND * RenderTileField.edge() / float(RenderTileField.level_n(dl) * RenderTileField.CELLS))
	field.want(RenderTileField.key_of(f, dl, di, dj), 0.0)
	var fc: Array = RenderTileField.FACES[f]
	var nn: Vector3 = fc[0]
	var u: Vector3 = fc[1]
	var v: Vector3 = fc[2]
	var size: float = 2.0 / float(RenderTileField.level_n(L))
	var o: int = _drawn * 16
	_mesh_at[RenderTileField.key_of(f, L, i, j)] = o
	_buf[o] = nn.x
	_buf[o + 1] = u.x
	_buf[o + 2] = v.x
	_buf[o + 3] = -1.0 + float(i) * size
	_buf[o + 4] = nn.y
	_buf[o + 5] = u.y
	_buf[o + 6] = v.y
	_buf[o + 7] = -1.0 + float(j) * size
	_buf[o + 8] = nn.z
	_buf[o + 9] = u.z
	_buf[o + 10] = v.z
	_buf[o + 11] = size
	_buf[o + 12] = float(lay)
	_buf[o + 13] = (1.4 * RenderLook.TILE_K * w if L > 0 else 3.0e5) / 1000.0
	_buf[o + 14] = (1.95 * RenderLook.TILE_K * w if L > 0 else 3.1e5) / 1000.0
	_buf[o + 15] = float(dl) * 16.0 + RenderLook.TILE_SKIRT * w / RenderLook.TILE_SKIRT_UNIT   # the data level over the skirt's depth: instance data can be half floats, so a fraction on a large layer number would be lost
	if rims:
		_rim_words(o, RenderTileField.key_of(f, L, i, j))
	if field.tile_wet(lay):
		var ow: int = _drawn_w * 16
		for q in range(16):
			_buf_w[ow + q] = _buf[o + q]
		_drawn_w += 1
	_drawn += 1


## Is an edit a reason to read the sight line again: a new mark that reaches it, or a tile stored over one of its points? One anywhere else on the planet can't change
## it while the camera stands still. Where the camera has moved at all since (less than a step), any edit has it read from where the camera is now, as it always did:
## the line then steps along with the camera at the same frames as before, and its marks are the kept ones.
func _line_edited(S: SimState, moved: bool) -> bool:
	if int(S.storeN) == _prof_n and field.version == _prof_v:
		return false
	if moved:
		return true
	var hit: bool = false
	if int(S.storeN) != _prof_n:
		hit = is_nan(_prof_u) or not field.field_world
		if not hit:
			field.line.sync(S)
			hit = field.line.touched(_prof_seq, _prof_u, _prof_half)
	if not hit:
		hit = field.stored_under(_prof_v, _prof_at)
	if not hit:
		_prof_n = int(S.storeN)
		_prof_v = field.version
		_prof_seq = field.line.seq
	return hit


func _line_costs() -> PackedInt64Array:
	return PackedInt64Array([field.floor_sums, field.rim_sums, field.line.reads + field.line.asks])


## The line's own ground in view, 64 points: the foreground rule's sight lines end on it.
func _profile(S: SimState, cam_x: float, width: float, lu: float = NAN) -> void:
	var half: float = width * 1.4
	var marks: bool = field.field_world and int(S.storeN) > 0
	var u0: float = NAN
	if field.field_world:
		u0 = lu if _prof_d > 0.0 and not _turn else field.line.place(S, _pv, _hd)   # (a turning line's: NAN, the store's own read, as before)
		field.line.room = RenderLook.FORE_PROFILE_FRESH
	_prof_u = u0
	_prof_half = half
	var n: int = 64
	if _prof_d > 0.0:   # F2: 128 points, never further apart than the 64 about the camera were; the window's middle and reach on the line, for _line_edited
		n = PLANET_LINE_N if not _turn else 64   # (the turning line: 64, as about the camera, at the spacing that reaches as far)
		half = 0.5 * float(n - 1) * _prof_d
		_prof_u = _prof_o + half if field.field_world and not _turn else NAN
		_prof_half = half
	var nr: int = 6 if _prof_d > 0.0 else 5   # F2: a fifth window row (16 points either side): its points are up to twice as close
	if swing_line and _line_n > 0 and _ease_left == 0 and (_prof_d != _line_d or _turn != _line_turn):
		# the points change (a swing's start or stop, or F2's spacing halved or doubled by a zoom): the line the texture holds becomes the old one (a second change while it eases, the frame the kept line is laid
		# again, keeps the first old line and the ease's count, so the picture moves by the ease's share alone)
		_old_rows = _prof_rows.duplicate()
		_old_n = _line_n
		_old_tex.set_image(Image.create_from_data(_line_n, _line_nr, false, Image.FORMAT_RF, _old_rows.to_byte_array()))
		_ease_pv = _line_pv
		_ease_hd = _line_hd
		_ease_a0 = _line_a0
		_ease_da = _line_da
		_ease_left = RenderLook.LINE_EASE_FRAMES + 1
	if _prof.size() != n:
		_prof.resize(n)
	_prof_rows.resize(n * (nr + 1))   # the last row: how deep a groove is there (tile_fore)
	_prof_dug.resize(n)
	_prof_dug.fill(0.0)
	if line_water:
		_prof_top.resize(n)
	var dug: bool = field.field_world and field.grooves > 0
	_dug = dug
	_prof_seq = field.line.seq
	_prof_at.resize(n)
	line_reads += 1
	var c0: PackedInt64Array = _line_costs()
	# A turning line (u0 NAN: RenderLineMarks keeps nothing while it turns) asks the store once for all its points at or over the sea
	# (WorldStore.bowlsAtBatch: the bits the single read gives, one lookup a box; docs/world/store-batch.md). Most of the sight line's
	# cost on a turn was these 64 reads one at a time (docs/perf/rotation-drops-2026-12-19.md).
	var bat: bool = marks and is_nan(u0)
	var bat_k := PackedInt32Array()
	var bat_h := PackedFloat64Array()
	var bat_at := PackedFloat64Array()
	for k in range(n):
		var along: float = lerpf(-half, half, float(k) / 63.0) if _prof_d <= 0.0 else _prof_o + float(k) * _prof_d - lu
		var a: float = along / field.R
		var pd: Vector3 = _pv * cos(a) + _hd * sin(a)
		var h: float = field.height_at(pd)
		line_count[1] += 1
		if dug:
			_prof_dug[k] = field.dug_there()
		if line_water:
			_prof_top[k] = field.top_there(pd)   # (last of the reads at this place: on a coarse tile it reads the height again)
		_prof_at[k] = pd
		# A dent on the line is the sim's, not the tile's: on a field world it's in the store, and a read of the sim's ground here would cost a cold column every time a swing moves the frame.
		# The tile already carries every mark but the bowls, the grooves too: only the bowls are added (WorldStore.bowlsAt).
		if h < 0.0:
			_prof[k] = 0.0
		elif field.field_world:
			if not marks:
				_prof[k] = h
			elif bat:   # a turning line: asked below, all at once
				bat_k.append(k)
				bat_h.append(h)
				bat_at.append(pd.x)
				bat_at.append(pd.y)
				bat_at.append(pd.z)
			else:   # kept by column while the line holds still (RenderLineMarks): asked of the store at all 64 points a read, it was most of a brawl's frame
				_prof[k] = h + minf(field.line.marks_at(S, (_prof_o + float(k) * _prof_d) if _prof_d > 0.0 and not _turn else u0 + along, pd), 0.0)
		else:
			_prof[k] = minf(h, WorldTerrain.groundY(S, SimWrap.wrap(cam_x + along)))
	if not bat_k.is_empty():
		var got: PackedFloat64Array = WorldStore.bowlsAtBatch(S, bat_at)
		for i in range(bat_k.size()):
			_prof[bat_k[i]] = bat_h[i] + minf(got[i], 0.0)
	var c1: PackedInt64Array = _line_costs()
	line_count[0] += 1
	for q in range(3):
		line_count[2 + q] += c1[q] - c0[q] + (bat_k.size() if q == 2 else 0)
	if line_water:
		# On a lake the line runs over its water, as over the sea's: a body stands on that, or wades in it, and never on a deep bed. Ended on the bed, it pulled the water and the near bank in front of
		# the fighters down by up to the lake's depth. A trench on the bed opens nothing: the water lies level over it.
		for k in range(n):
			if _prof_top[k] > _prof[k]:
				_prof[k] = _prof_top[k]
				_prof_dug[k] = 0.0
	if _turn:
		_soften(S, n)
	line_rows(_prof, n, nr, _prof_rows)
	for k in range(n):   # over five points, so a groove's end doesn't step the ground in front of it
		_prof_rows[nr * n + k] = 0.2 * (_prof_dug[maxi(k - 2, 0)] + _prof_dug[maxi(k - 1, 0)] + _prof_dug[k] + _prof_dug[mini(k + 1, n - 1)] + _prof_dug[mini(k + 2, n - 1)]) if dug else 0.0
	nr += 1
	_line_n = n
	_line_nr = nr
	_line_d = _prof_d
	_line_turn = _turn
	_line_pv = _pv
	_line_hd = _hd
	_line_a0 = (-half if _prof_d <= 0.0 else _prof_o - lu) / field.R
	_line_da = (2.0 * half / 63.0 if _prof_d <= 0.0 else _prof_d) / field.R
	if _prof_img.get_width() != n or _prof_img.get_height() != nr:   # F2 on or off: the texture's size changes with the count
		_prof_img = Image.create_from_data(n, nr, false, Image.FORMAT_RF, _prof_rows.to_byte_array())
		_prof_tex.set_image(_prof_img)
	else:
		_prof_img.set_data(n, nr, false, Image.FORMAT_RF, _prof_rows.to_byte_array())
		_prof_tex.update(_prof_img)
	mat.set_shader_parameter("plane_span", half)
	mat.set_shader_parameter("plane_d", _prof_d)   # F2: 0, the points about the camera over plane_span
	water_mat.set_shader_parameter("plane_d", _prof_d)


## The line's points (row 0) and the lowest of the points 1, 2, 4, 8 and 16 either side (the rows after it), written into rows. Each row is the lower of two
## places in the row before, half its reach either side, which between them cover it: reading every point of every window was 8,600 reads a line.
static func line_rows(prof: PackedFloat32Array, n: int, nr: int, rows: PackedFloat32Array) -> void:
	for k in range(n):
		rows[k] = prof[k]
	for r in range(1, nr):
		var h: int = maxi(1 << (r - 1) >> 1, 1)
		var o: int = (r - 1) * n
		for k in range(n):
			var lo: float = minf(rows[o + maxi(k - h, 0)], rows[o + mini(k + h, n - 1)])
			rows[r * n + k] = lo if r > 1 else minf(lo, rows[k])


## A turning line's points, eased towards the ground they're over now (RenderLook.LINE_TURN_SHARE): the same places along the strip as last frame, a point new at the window's end as it is. Where a crater has
## just been dug the point takes the ground at once, so the earth in front of it is gone from the hit's own frame. So does a point somebody's feet hang on (_feet), where the new ground is the lower.
func _soften(S: SimState, n: int) -> void:
	var share: float = 1.0 - pow(1.0 - turn_share, maxf(_clock - _soft_t, 0.0) * 60.0) if turn_share < 1.0 else 1.0
	var on: int = roundi((_prof_o - _soft_o) / _prof_d)
	if share < 1.0 and _soft.size() == n and _soft_d == _prof_d and int(S.storeN) >= _soft_n:
		var dug: Array = []   # [direction, the cosine of its reach] of each crater since then
		for r in range(_soft_n, int(S.storeN)):
			var o: int = r * WorldStore.STRIDE
			if int(S.store[o]) == WorldStore.KIND_CRATER:
				dug.append([Vector3(S.store[o + 1], S.store[o + 2], S.store[o + 3]), cos(S.store[o + 4] * (1.0 + WorldCrater.RIM_OUT) / field.R)])
		var low := PackedByteArray()
		low.resize(n)
		for p in _feet(S):
			var at: float = (p.x + _turn_u - _prof_o) / _prof_d
			if at < -1.0 or at > float(n) or p.y - _prof[clampi(roundi(at), 0, n - 1)] > RenderLook.TILE_LIFT_TO:
				continue   # (out of the window, or up in the air)
			for k in range(maxi(int(floor(at)) - 1, 0), mini(int(floor(at)) + 3, n)):
				low[k] = 1
		for k in range(maxi(0, -on), mini(n, n - on)):
			if dug.any(func(c: Array) -> bool: return _prof_at[k].dot(c[0]) >= c[1]):
				continue
			var h: float = lerpf(_soft[k + on], _prof[k], share)
			var g: float = lerpf(_soft_dug[k + on], _prof_dug[k], share)
			_prof[k] = minf(h, _prof[k]) if low[k] == 1 else h
			_prof_dug[k] = maxf(g, _prof_dug[k]) if low[k] == 1 else g
	_soft = _prof.duplicate()
	_soft_dug = _prof_dug.duplicate()
	_soft_o = _prof_o
	_soft_d = _prof_d
	_soft_t = _clock
	_soft_n = int(S.storeN)


## Where the sight line from the lens to each body's feet meets the fighters' line, from the camera (x), and how high he is (y): the fighters, and the beaten ones lying there.
## A beaten one is where he was drawn last (PaneWorld._fallen_at, its last place): its first two numbers are where he was knocked out, and one beaten in the air counted as up there for good.
func _feet(S: SimState) -> PackedVector2Array:
	var out := PackedVector2Array()
	var far: float = maxf(pane.cam_rig.dist, 1.0)
	for f in S.fighters:
		out.append(Vector2(SimWrap.sdx(_prof_x, float(f.x)) / maxf(1.0 - float(f.z) / far, 0.1), float(f.y)))
	for e in pane._fallen_at:
		if (e as Array).is_empty():
			continue
		var last: Vector3 = e[11]
		if e[10] is Vector3 and S.frame != null:   # (he lies at a place on the planet, and the line turns over him)
			var d: Vector3 = e[10]
			out.append(Vector2(atan2(d.dot(_hd), d.dot(_pv)) * field.R / maxf(1.0 - d.dot(_sd) * field.R / far, 0.1), last.y))
		else:
			out.append(Vector2(SimWrap.sdx(_prof_x, last.x), last.y))
	return out


## swing-line's ease, each frame: the old line's place under the camera now (plane_old_o: its first point, units along the heading from the
## camera; plane_old_d its spacing; plane_old_k its row offset as plane_k has it) and its share, 1 - plane_mix: all of it on the frame the points
## changed, none after RenderLook.LINE_EASE_FRAMES. A cut off the old line, or the view turned round, takes the new line at once.
func _ease(width: float) -> void:
	var m: float = 1.0
	if _ease_left > 0 and swing_line:
		if _hd.dot(_ease_hd) > 0.0 and absf(_pv.dot(_ease_pv.cross(_ease_hd))) * field.R <= width:
			m = float(RenderLook.LINE_EASE_FRAMES + 1 - _ease_left) / float(RenderLook.LINE_EASE_FRAMES)
			var od: float = _ease_da * field.R
			var oo: float = (_ease_a0 - atan2(_pv.dot(_ease_hd), _pv.dot(_ease_pv))) * field.R
			var ok: float = log(2.8 * width / 63.0 / od) / log(2.0)
			for mm in [mat, water_mat]:
				mm.set_shader_parameter("plane_old_o", oo)
				mm.set_shader_parameter("plane_old_d", od)
				mm.set_shader_parameter("plane_old_k", ok)
		_ease_left -= 1
	if m >= 1.0:
		m = 1.0
		_ease_left = 0
	if m != _mix:
		_mix = m
		mat.set_shader_parameter("plane_mix", m)
		water_mat.set_shader_parameter("plane_mix", m)


## F2: the camera's place on the line the sight line's points are fixed to: the kept line's own (RenderLineMarks; NAN for the frame it's laid
## again), or the strip's x off a field world.
func _line_u(S: SimState, cam_x: float) -> float:
	if field.field_world:
		return field.line.place(S, _pv, _hd)
	return cam_x


## The turning line's spacing (LINE_TURN_SNAP): a power of two that keeps its 64 points over 1.4 widths either side, kept while the view needs
## more than RenderLook.PLANET_LINE_KEEP of it, as F2's.
func _turn_step(width: float) -> float:
	var need: float = 2.8 * width / 62.0
	if _prof_d > 0.0 and need <= _prof_d and need > _prof_d * RenderLook.PLANET_LINE_KEEP:
		return _prof_d
	return maxf(pow(2.0, ceil(log(need) / log(2.0))), RenderLineMarks.STEP)


## F2: the spacing of the line's points for a view this wide: a power of two that keeps the 64 points over 1.4 widths either side, kept while the
## view needs more than RenderLook.PLANET_LINE_KEEP of it, so a zoom changes it only now and then.
func _line_step(width: float) -> float:
	var need: float = 2.8 * width / float(PLANET_LINE_N - 2)
	if _prof_d > 0.0 and need <= _prof_d and need > _prof_d * RenderLook.PLANET_LINE_KEEP:
		return _prof_d
	return maxf(pow(2.0, ceil(log(need) / log(2.0))), RenderLineMarks.STEP)


## What the mesh draws at planet direction d (Camera's drawn-ground sampler, GW1c): the tile field's ground there under the foreground rule, from the
## values this pane last gave its material (its frame, camera and profile). Read only: it writes nothing, wants no tile and starts no fill.
## y: a ground of the caller's, else the field's (height_at). The vertex stage also adds the strip rows' dent and a bowl, which only lower the ground.
func drawn_at(d: Vector3, y: float = NAN) -> float:
	return fore_at(field.height_at(d) if is_nan(y) else y, chart(d))


## The height this pane's mesh draws at planet direction d, as its vertex stage builds it (tile_read.gdshaderinc tile_node and tile_fore, tile_vertex.gdshaderinc):
## the triangle over d of the tile drawn there, each corner at its morph's place, from the data its instance carries, with the strip rows' offset, the
## bowls as open as they're drawn and the foreground rule. NAN: no tile is drawn there. drawn_at is a height at a point; this is the flat triangle the
## screen shows between three of them, up to tens of units under it beside a trench. Read only.
func surface_at(S: SimState, d: Vector3) -> float:
	surface_reads += 1
	var o: int = _mesh_over(d)
	if o < 0:
		return NAN
	var h: float = _surface_in(S, o, d)
	if is_nan(h):
		# the morph moves a tile's far rim in by up to a cell, and the next tile's near one with it: the place is on that one
		var cell: float = _buf[o + 11] * PI / 4.0 / float(RenderTileField.CELLS)
		var u: Vector3 = Vector3(_buf[o + 1], _buf[o + 5], _buf[o + 9]) * cell
		var v: Vector3 = _third(o) * cell
		for w in [Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
			var q: int = _mesh_over((d + u * w.x + v * w.y).normalized())
			if q >= 0 and q != o:
				h = _surface_in(S, q, d)
				if not is_nan(h):
					break
	return h


## surface_at under what is drawn at strip x and depth z, kept for whoever asks next at the same place in the same frame: a body's feet ask it (body_lift), then its shadow. The view's own: another pane
## draws other triangles, and holds the near ground down by its own lens. NAN for a body off the screen (unseen), as where no tile is drawn.
func surface_here(S: SimState, x: float, z: float) -> float:
	if unseen and one_height:
		return NAN
	if not one_height or x != _got_x or z != _got_z:
		_got_h = surface_at(S, under(x, z))
		_got_x = x
		_got_z = z
	return _got_h


## The mesh tile drawn over planet direction d, its place in _buf; -1: none.
func _mesh_over(d: Vector3) -> int:
	for L in range(TILE_MAX_LEVEL, -1, -1):
		var o: int = int(_mesh_at.get(RenderTileField.key_at(d, L), -1))
		if o >= 0:
			return o
	return -1


func _surface_in(S: SimState, o: int, d: Vector3) -> float:
	var nn := Vector3(_buf[o], _buf[o + 4], _buf[o + 8])
	var u := Vector3(_buf[o + 1], _buf[o + 5], _buf[o + 9])
	var v: Vector3 = _third(o)
	var org := Vector2(_buf[o + 3], _buf[o + 7])
	var size: float = _buf[o + 11]
	var cells: float = float(RenderTileField.CELLS)
	var w: float = d.dot(nn)
	var p: Vector2 = (Vector2(atan(d.dot(u) / w), atan(d.dot(v) / w)) * (4.0 / PI) - org) / size * cells
	if p.x < -1.001 or p.y < -1.001 or p.x > cells + 0.001 or p.y > cells + 0.001:
		return NAN
	var ci: int = clampi(int(p.x), 0, RenderTileField.CELLS - 1)
	var cj: int = clampi(int(p.y), 0, RenderTileField.CELLS - 1)
	var odd := Vector2(fposmod(floor((org.x + 1.0) / size + 0.5), 2.0), fposmod(floor((org.y + 1.0) / size + 0.5), 2.0))
	# the nodes round him where the morph has them: it moves a node toward the lower side by up to a cell, so the triangle over him is in his cell or one of the three after it
	# (closed rims move an edge's the same way, by no more)
	var at: Array = []
	var on: Array = []
	for b in range(3):
		for a in range(3):
			if rims:
				on.append(RenderTileRims.point(_buf, o, mini(ci + a, RenderTileField.CELLS), mini(cj + b, RenderTileField.CELLS)))
				at.append(on[-1][0])
				continue
			var g := Vector2(minf(float(ci + a), cells), minf(float(cj + b), cells))
			var st: Vector2 = org + g / cells * size
			var d0: Vector3 = (nn + u * tan(st.x * PI / 4.0) + v * tan(st.y * PI / 4.0)).normalized()
			var mk: float = smoothstep(_buf[o + 13] * 1000.0, _buf[o + 14] * 1000.0, atan2(d0.cross(_pv).length(), d0.dot(_pv)) * _reff)
			at.append(g - Vector2(fposmod(g.x + odd.x, 2.0), fposmod(g.y + odd.y, 2.0)) * mk)
	for c in [0, 1, 3, 4]:
		for tri in [[c, c + 1, c + 3], [c + 3, c + 1, c + 4]]:
			var a0: Vector2 = at[tri[0]]
			var e: Vector2 = (at[tri[1]] as Vector2) - a0
			var f: Vector2 = (at[tri[2]] as Vector2) - a0
			var det: float = e.cross(f)
			if absf(det) < 1.0e-6:
				continue
			var k1: float = (p - a0).cross(f) / det
			var k2: float = e.cross(p - a0) / det
			if k1 < -1.0e-4 or k2 < -1.0e-4 or k1 + k2 > 1.0002:
				continue
			_fore_got = []
			if one_height:
				_bowls_round(d, size / cells * PI / 4.0)
			_in_surface = one_height
			if rims:
				var y0: float = _point_y(S, on[tri[0]])
				var y1: float = _point_y(S, on[tri[1]])
				var y2: float = _point_y(S, on[tri[2]])
				_in_surface = false
				return y0 + k1 * (y1 - y0) + k2 * (y2 - y0)
			var h0: float = _node_y(S, o, nn, u, v, org, org + a0 / cells * size)
			var h1: float = _node_y(S, o, nn, u, v, org, org + (at[tri[1]] as Vector2) / cells * size)
			var h2: float = _node_y(S, o, nn, u, v, org, org + (at[tri[2]] as Vector2) / cells * size)
			_in_surface = false
			return h0 + k1 * (h1 - h0) + k2 * (h2 - h0)
	return NAN


## The face's third axis of instance o: with closed rims its place in the matrix holds what the tile is told of the ones beside it.
func _third(o: int) -> Vector3:
	return Vector3(_buf[o], _buf[o + 4], _buf[o + 8]).cross(Vector3(_buf[o + 1], _buf[o + 5], _buf[o + 9])) if rims else Vector3(_buf[o + 2], _buf[o + 6], _buf[o + 10])


## One corner with closed rims: at is RenderTileRims.point's.
func _point_y(S: SimState, at: Array) -> float:
	return _laid_y(S, at[1], int(at[2]), float(at[3].x), float(at[3].y))


## One corner of it: the height the vertex stage gives the node of instance o (its tile's corner org on the face) at st.
func _node_y(S: SimState, o: int, nn: Vector3, u: Vector3, v: Vector3, org: Vector2, st: Vector2) -> float:
	var d: Vector3 = (nn + u * tan(st.x * PI / 4.0) + v * tan(st.y * PI / 4.0)).normalized()
	var ds: float = 2.0 / float(RenderTileField.level_n(int(_buf[o + 15] / 16.0)))
	var gx: float = (st.x - (floor((org.x + 1.0) / ds + 1.0e-3) * ds - 1.0)) / ds * float(RenderTileField.CELLS) + 1.0
	var gy: float = (st.y - (floor((org.y + 1.0) / ds + 1.0e-3) * ds - 1.0)) / ds * float(RenderTileField.CELLS) + 1.0
	return _laid_y(S, d, int(_buf[o + 12] + 0.01), gx, gy)


## ... from the layer it's read from and its place there.
func _laid_y(S: SimState, d: Vector3, lay: int, gx: float, gy: float) -> float:
	var h: float = field.layer_height(lay, gx, gy)
	h += field.layer_floor(lay, gx, gy, d, h)
	var xw: float = SimWrap.wrap(pane.view_cam_x + atan2(d.dot(_hd0), d.dot(_pv0)) * _reff)
	h += pane.planet.ground.offset_at(S, int(xw / SimConst.COL) % SimConst.NC, xw, asin(clampf(d.dot(_sd0), -1.0, 1.0)) * _reff) + _bowls_drawn(d)
	return fore_at(h, chart(d))


## tile_bowls' twin (tile_read.gdshaderinc), from what the material was last given: the bowls near the camera, as open as they are drawn.
func _bowls_drawn(d: Vector3) -> float:
	var s: float = 0.0
	var got = null if _in_surface else mat.get_shader_parameter("cb_n")
	for k in (_reach_k if _in_surface else range(int(got) if got != null else 0)):
		var a: Vector4 = _cb_a[k]
		var x: float = (d - Vector3(a.x, a.y, a.z)).length() * _reff / a.w
		if x >= 1.0 + WorldCrater.RIM_OUT:
			continue
		var b: Vector4 = _cb_b[k]
		var h: float = 0.0
		if x < 1.0:
			var t: float = 1.0 - x * x
			var q: float = maxf(x - (1.0 - WorldCrater.RIM_IN), 0.0) / WorldCrater.RIM_IN
			h = -b.x * t * t + b.y * q * q * (3.0 - 2.0 * q)
		else:
			var r: float = (x - 1.0) / WorldCrater.RIM_OUT
			h = b.y * (1.0 - r * r * (3.0 - 2.0 * r))
		var o: float = clampf((_clock - b.z) / RenderLook.TILE_BOWL_OPEN, 0.0, 1.0)
		s += h * o * o * (3.0 - 2.0 * o)
	return s


## The craters that can reach a corner of the triangle over d, in the list's own order, so the sum is the same number: a corner is at most two cells from d each way (its cell, the one after it, and the
## morph's move of up to one), taken as BOWL_CELLS here.
const BOWL_CELLS: float = 4.5
func _bowls_round(d: Vector3, cell: float) -> void:
	_reach_k.clear()
	var got = mat.get_shader_parameter("cb_n")
	var pad: float = BOWL_CELLS * cell * _reff
	for k in range(int(got) if got != null else 0):
		var a: Vector4 = _cb_a[k]
		if (d - Vector3(a.x, a.y, a.z)).length() * _reff < a.w * (1.0 + WorldCrater.RIM_OUT) + pad:
			_reach_k.append(k)


## The planet direction this pane's mesh has under what is drawn at strip x and depth z (bend.gdshaderinc globe_dir's place, in the mesh's own axes): through a swing they turn,
## and the match's frame (RenderTileField.dir_at) is up to a tick's turn away, which is another place on the ground.
func under(x: float, z: float) -> Vector3:
	var xr: float = SimWrap.sdx(pane.view_cam_x, x) / _reff
	var zr: float = z / _reff
	return (_pv * (cos(xr) * cos(zr)) + _hd * (sin(xr) * cos(zr)) + _sd * sin(zr)).normalized()


## What a body's height y at strip x and depth z is raised by in this pane, so that on the ground his feet are on what THIS pane draws under him: its mesh less g, the ground his
## drawn height stood on (SimHost.ground_under). The field's table (RenderTileField.lift) is one for every pane and by column: it can't know the mesh's triangles, nor the
## foreground rule, which each pane works out from its own lens. Off the ground (the table's fade), over water, or where nothing is drawn, it's the table's.
## A throw's line runs UNDER the match's own ground while it plows through a hole's side (trench.json plow), and the trench is cut behind him: at that height he was drawn inside the bank, up to 0.9 of a
## body height deep for 8 to 11 frames, five of them the hit's freeze. So his height counts as no lower than the ground: he slides up the side in full view, and the trench opens behind him as on flat ground.
## `stands`: the table's two fades are the table's, which knows the ground by column of the line and not in depth. This view knows the ground under him, so there's no fade by depth; and the fade by height is as long as the
## lift asks: over a fixed 75 units, a lift of 84 made a falling body hang for five ticks and rise before he hit (29 December).
func body_lift(S: SimState, x: float, y: float, z: float, g: float) -> float:
	if is_nan(g) or y - g >= (RenderLook.BODY_LIFT_TOP if stands else RenderLook.TILE_LIFT_TO) or (absf(z) >= RenderLook.TILE_LIFT_Z1 and not stands) or not field.field_world:
		return field.lift(x, y, z)
	var h: float = surface_here(S, x, z)
	if is_nan(h):
		return field.lift(x, y, z)
	if h < WorldWater.SHORE_WET:
		# Over water, or in a hole on low ground, which is dry: the ground there before a trench was cut into its tile says which (a bowl isn't in the tile's height). With the trench taken for the sea he
		# stood on the sea's level over it, up to 37 units off its floor (28 December, slide_feet_check on a new planet's shore).
		var bed: float = field.height_at(under(x, z))
		if bed + field.dug_there() < WorldWater.SHORE_WET:
			var sea: float = field.lift(x, y, z)
			var up: float = smoothstep(0.0, -g, y - g) if g < WorldWater.SHORE_WET else 1.0   # 0 on the match's sea bed, 1 at the water's top and over it
			if up >= 1.0:
				return sea
			# On the bed itself (a body that slides out through the shallows) he stands on the bed that's drawn, as on land; the higher in the water, the less it counts.
			return lerpf((h - (minf(g, y) if above else g)) * (1.0 - smoothstep(RenderLook.TILE_LIFT_Z0, RenderLook.TILE_LIFT_Z1, absf(z))), sea, up)
	return lifted(h - (minf(g, y) if above else g), y - g, z)


## What of a lift `up_by` a body takes `over` units over the match's ground and z beside the line (body_lift's own sum; body_fall_check asks it for every lift there is).
static func lifted(up_by: float, over: float, z: float) -> float:
	if stands:
		var ease_over: float = clampf(RenderLook.BODY_LIFT_SLOW * absf(up_by), RenderLook.TILE_LIFT_TO - RenderLook.TILE_LIFT_FROM, RenderLook.BODY_LIFT_TOP - RenderLook.TILE_LIFT_FROM)
		return up_by * (1.0 - smoothstep(RenderLook.TILE_LIFT_FROM, RenderLook.TILE_LIFT_FROM + ease_over, over))
	return up_by * (1.0 - smoothstep(RenderLook.TILE_LIFT_FROM, RenderLook.TILE_LIFT_TO, over)) * (1.0 - smoothstep(RenderLook.TILE_LIFT_Z0, RenderLook.TILE_LIFT_Z1, absf(z)))


## For the camera's lens (Camera's near-ground): the land, or the water over it, at a planet direction, as the near ramp leaves it, a hit's bowl taken off. It never depends on the lens, so a lens that reads it can't
## chase itself; with the ramp off it's the land unpressed.
func land_held(S: SimState, d: Vector3) -> float:
	var h: float = maxf(field.height_at(d) + WorldStore.bowlsAt(S, d.x, d.y, d.z), field.water_top(d))
	return h if ramp == null else ramp.hold(h, d, _pv, _hd, _sd, field.R)


## tile_chart's twin (tile_read.gdshaderinc): d's place in this pane's chart, along the view and toward the camera, in units.
func chart(d: Vector3) -> Vector2:
	var x: float = d.dot(_hd)
	var z: float = d.dot(_sd)
	var q: float = sqrt(x * x + z * z)
	var k: float = atan2(q, d.dot(_pv)) / q if q > 1.0e-5 else 1.0
	return Vector2(x, z) * k * _reff


## ... and the direction of a place in the chart.
func _dir_of(p: Vector2) -> Vector3:
	var l: float = p.length()
	if l < 1.0e-6:
		return _pv
	var q: float = l / _reff
	return _pv * cos(q) + (_hd * p.x + _sd * p.y) * (sin(q) / l)


## tile_fore's twin (tile_read.gdshaderinc), exactly: ground y at chart point p, held at or under the sight line from the lens to the line's own ground
## when it lies in front of the fighter plane. The profile's window rows as the texture holds them (_prof_rows), blended by depth with fore_relief;
## with F2 (plane_d > 0) the points fixed to the planet, the row picked by distance (plane_k) and a fifth row. A uniform this material doesn't hold
## reads as the shader's default.
func fore_at(y: float, p: Vector2) -> float:
	if p.y <= 0.0 or mat == null:
		return y
	if ramp != null:
		return ramp.hold(y, _dir_of(p), _pv, _hd, _sd, field.R)
	var s: Array = _fore_got if _in_surface and not _fore_got.is_empty() else _fore_settings()
	if s.is_empty():
		return y   # no camera yet: the pane hasn't drawn
	if _in_surface:
		_fore_got = s
	if _mix < 1.0:
		return fore_eval(y, p, s[0], s[1], s[2], s[3], s[4], s[5], s[6], _prof_rows, _prof.size(), _old_rows, _old_n, s[7], s[8], s[9], _mix)
	return fore_eval(y, p, s[0], s[1], s[2], s[3], s[4], s[5], s[6], _prof_rows, _prof.size())


## fore_at's settings as the material holds them: [the lens, the span, the drop, the relief, plane_d, plane_o, plane_k, and in a swing's ease the old line's o, d and k]; none before the pane has drawn.
func _fore_settings() -> Array:
	var fc = mat.get_shader_parameter("fore_cam")
	if fc == null:
		return []
	var out: Array = [fc]
	for u in [["plane_span", 3000.0], ["fore_drop", RenderLook.FORE_DROP], ["fore_relief", 1.0], ["plane_d", 0.0], ["plane_o", 0.0], ["plane_k", 0.0]]:
		var v = mat.get_shader_parameter(u[0])
		out.append(float(v) if v != null else float(u[1]))
	if _mix < 1.0:
		for k in ["plane_old_o", "plane_old_d", "plane_old_k"]:
			out.append(float(mat.get_shader_parameter(k)))
	return out


## The near ground's rule under a building (PlanetView.fore_houses), at the nine places its footing is read at. x: how far the rule holds its ground under its base, 0 while it stands on
## the fighters' line (they touch its walls), all of it once its back is FORE_AT_LINE in front; a trench on the line, which opens the near ground further, left out. y: the lowest the
## ground is held to under it, the trench too (1.0e9: nowhere under its base). z: how far its back is in front of the line. mid: its middle in the chart; bx, bz: its laid middle from the
## camera; w, dp: its width and depth. wide: by its middle alone. hold is house_hold's, once a frame. pts: its nine places on the planet where they are known already (PlanetView._places);
## without them they are worked out from bx and bz.
func house_fore(hold: Array, mid: Vector2, bx: float, bz: float, w: float, dp: float, base: float, wide: bool, pts := PackedVector3Array()) -> Vector3:
	var hd: float = 0.5 * (w + dp)
	if mid.y > hd:
		var over: float = _held_at(hold, mid, 1.0) - base
		if over > 100.0 + 3.0 * hd:
			return Vector3(0.0, 1.0e9, mid.y - hd)   # the sight line passes well over it: most of them, for one reading
		if wide:   # (half its half width lower at a corner than at its middle, say)
			return Vector3(maxf(-over, 0.0) * smoothstep(0.0, RenderLook.FORE_AT_LINE, mid.y - hd), base + over - 0.5 * hd if over < 0.5 * hd else 1.0e9, mid.y - hd)
	var r: float = _reff if _reff > 0.0 else field.R
	var at := PackedVector2Array()
	var low: float = 1.0e9
	var back: float = 1.0e9
	for d in pts:
		var p: Vector2 = chart(d)
		at.append(p)
		back = minf(back, p.y)
		low = minf(low, _held_at(hold, p, 1.0))
	for k in range(9 if pts.is_empty() else 0):
		var xa: float = (bx + (float(k % 3) - 1.0) * 0.5 * w) / r
		var zr: float = (bz + (float(k / 3) - 1.0) * 0.5 * dp) / r
		var d: Vector3 = _m_sent * Vector3(cos(zr) * sin(xa), cos(zr) * cos(xa), sin(zr))   # globe_dir, and tile_chart
		var q: float = sqrt(d.x * d.x + d.z * d.z)
		var p: Vector2 = Vector2(d.x, d.z) * (atan2(q, d.y) / q if q > 1.0e-5 else 1.0) * r
		at.append(p)
		back = minf(back, p.y)
		low = minf(low, _held_at(hold, p, 1.0))
	if low >= base:
		return Vector3(0.0, 1.0e9, back)
	var bare: float = low
	if _dug or _mix < 1.0:   # (a trench on the line, or one easing out)
		bare = 1.0e9
		for p in at:
			bare = minf(bare, _held_at(hold, p, 0.0))
	return Vector3(maxf(base - bare, 0.0) * smoothstep(0.0, RenderLook.FORE_AT_LINE, back), low, back)


## The near ground's rule as this pane's ground holds it now, for house_fore: empty before the pane has drawn.
func house_hold() -> Array:
	if mat == null or mat.get_shader_parameter("fore_cam") == null or _prof.is_empty():
		return []
	var out: Array = [mat.get_shader_parameter("fore_cam")]
	for u in [["plane_span", 3000.0], ["fore_drop", RenderLook.FORE_DROP], ["fore_relief", 1.0], ["plane_d", 0.0], ["plane_o", 0.0], ["plane_k", 0.0], ["plane_old_o", 0.0], ["plane_old_d", 1.0], ["plane_old_k", 0.0]]:
		var v = mat.get_shader_parameter(u[0])
		out.append(float(v) if v != null else u[1])
	return out


## ... the height it holds the ground to at a chart point (1.0e9: behind the line it holds nothing). opened: 0 leaves a trench on the line out of it.
func _held_at(h: Array, p: Vector2, opened: float) -> float:
	if p.y <= 0.0:
		return 1.0e9
	if ramp != null:
		return ramp.hold(1.0e9, _dir_of(p), _pv, _hd, _sd, field.R, opened)
	return fore_eval(1.0e9, p, h[0], h[1], h[2], h[3], h[4], h[5], h[6], _prof_rows, _prof.size(), _old_rows, _old_n if _mix < 1.0 else 0, h[7], h[8], h[9], _mix, opened)


## tile_fore, transcribed from the shader's text, on given numbers: rows is the profile texture's data (n points a row, 5 rows, or 6 with F2, and one more: how deep a groove is there).
## Shared by fore_at and render/tools/drawn_check.gd's independent evaluation. opened: 0 leaves a trench on the line out of it (house_fore).
static func fore_eval(y: float, p: Vector2, fc: Vector3, span: float, drop: float, relief: float, pd: float, po: float, pk: float, rows: PackedFloat32Array, n: int,
		old_rows := PackedFloat32Array(), old_n: int = 0, old_o: float = 0.0, old_d: float = 1.0, old_k: float = 0.0, mixv: float = 1.0, opened: float = 1.0) -> float:
	if p.y <= 0.0:
		return y
	var t: float = minf(p.y / fc.z, 0.95)
	var um: int = n - 1 if pd > 0.0 else 63
	var pu: float = clampf((p.x / (1.0 - t) - po) / pd, 0.0, float(um)) if pd > 0.0 else clampf((p.x / (1.0 - t) + span) / (2.0 * span), 0.0, 1.0) * 63.0
	var ua: int = int(pu)
	var ub: int = mini(ua + 1, um)
	var rm: int = 5 if pd > 0.0 else 4
	var at_line: float = minf(p.y / RenderLook.FORE_AT_LINE, 1.0)
	var lk: float = pk * at_line if pd > 0.0 else 0.0
	var dg: float = lerpf(rows[(rm + 1) * n + ua], rows[(rm + 1) * n + ub], pu - float(ua))   # how deep a groove is on the line there
	var l2: float = log(1.0 / (1.0 - t)) / log(2.0)
	var pr: int = clampi(int(floor(l2 + lk + 0.5)), 0, rm)
	var pl: float = lerpf(rows[pr * n + ua], rows[pr * n + ub], pu - float(ua))
	if relief > 0.5:
		var lv: float = clampf(l2 + lk, 0.0, float(rm))
		var r0: int = int(floor(lv))
		var r1: int = mini(r0 + 1, rm)
		var a0: float = lerpf(rows[r0 * n + ua], rows[r0 * n + ub], pu - float(ua))
		var a1: float = lerpf(rows[r1 * n + ua], rows[r1 * n + ub], pu - float(ua))
		pl = lerpf(a0, a1, lv - float(r0))
	if mixv < 1.0 and old_n > 0:   # swing-line's ease: the old line's height, mixed in (plane_mix)
		var om: int = old_n - 1
		var orm: int = old_rows.size() / old_n - 2
		var ou: float = clampf((p.x / (1.0 - t) - old_o) / old_d, 0.0, float(om))
		var oa: int = int(ou)
		var ob: int = mini(oa + 1, om)
		var ov: float = l2 + old_k * at_line
		if relief <= 0.5:
			ov = floor(ov + 0.5)
		ov = clampf(ov, 0.0, float(orm))
		var o0: int = int(floor(ov))
		var o1: int = mini(o0 + 1, orm)
		var b0: float = lerpf(old_rows[o0 * old_n + oa], old_rows[o0 * old_n + ob], ou - float(oa))
		var b1: float = lerpf(old_rows[o1 * old_n + oa], old_rows[o1 * old_n + ob], ou - float(oa))
		pl = lerpf(lerpf(b0, b1, ov - float(o0)), pl, mixv)
		dg = lerpf(lerpf(old_rows[(orm + 1) * old_n + oa], old_rows[(orm + 1) * old_n + ob], ou - float(oa)), dg, mixv)
	var held: float = lerpf(pl - dg * at_line * opened, fc.y, t) - drop * minf(p.y, 0.95 * fc.z)
	if soft_line and p.y < FORE_SOFT and y < 1.0e8 and pd > 0.0:   # (1.0e9 asks for the hold itself: _held_at)
		held = lerpf(y, held, p.y / FORE_SOFT)
	return minf(y, held)
