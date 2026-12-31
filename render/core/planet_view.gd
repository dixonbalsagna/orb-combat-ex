class_name PlanetView
extends Node3D
## The wrapped planet: the ground and water, one surface from the fighter plane to the horizon (the far part is the
## same planet's terrain, fading into the sky), and the buildings, trees and crowd. Everything anchored to the world is
## built once per match in world x [0, W) and drawn as copies one planet apart, placed at k * W - cam.x: the ground
## and water in 2 * PLANET_COPIES + 1 copies (the horizon is wide), the props in three, and more on a shorter arena
## (World's shifting arena: copies_each_side keeps the reach in world units). The ground's meshes are geometry only: each
## column's biome is read from the ground texture, so a new world on the same length (a planet match after another,
## World's turn) is an upload, not new meshes. The copies are identical, so the seam at x = 0 / W can never pop, at any zoom or separation, and a
## view wider than the planet (tiny zoom on an ultra-wide or phone screen) still shows every object at every place it
## appears. Per-frame cost is three node moves plus whatever changed in the sim since the last frame: the ground field
## (render/core/ground_field.gd: round crater bowls in depth, scorch, water) when craters dig, beams scorch or water
## flows, and the instances of damaged buildings, fallen trees and lost civilians, and of props on changed ground.
## Civilians who flee (World's evacuate events) run off as figures (render/core/crowd_flight.gd) instead of vanishing.
## Reads the sim only; never writes it.
##
## One per pane (render/core/pane_world.gd). The first pane's planet owns the world: the ground field, the meshes,
## the props and their logic. A second pane's planet has that one as its `source`: it shares all of that and draws it
## with its own copies and materials (from its pane's RenderMats), which carry its camera, so every change is made
## and uploaded once.

const TERRAIN_SHADER: Shader = preload("res://render/shaders/terrain.gdshader")
const WATER_SHADER: Shader = preload("res://render/shaders/water.gdshader")
const TERRAIN_FAR_SHADER: Shader = preload("res://render/shaders/terrain_far.gdshader")   # with the planet's own far map (set_far)
const WATER_FAR_SHADER: Shader = preload("res://render/shaders/water_far.gdshader")
const FAR_TOWN_SHADER: Shader = preload("res://render/shaders/far_town.gdshader")
const COVER_SHADER: Shader = preload("res://render/shaders/cover.gdshader")
const CROWD_SHADER: Shader = preload("res://render/shaders/crowd.gdshader")
const BUILDING_SHADER: Shader = preload("res://render/shaders/building.gdshader")
const STUB_WHOLE := 1.0e9     # a stub height that cuts nothing
static var fore_margin: bool = true   # house_foot_check --no-margin: off, a building leaves and returns at one distance
const FORE_PLACES: int = 128   # building.gdshader house_fore's length
const GHOST_BASE := 1.0e7     # see-through: stub_tex's r from this to GHOST_BASE + 1000 cuts nothing and draws the building see-through by (r - GHOST_BASE) / 1000
const OPEN_OFF := -2.0e9      # stub_tex's b for a building with no lobby (building.gdshader v_open),
const OPEN_SHUT := -1.0e9     # ... and for a tower with one, while this pane has nothing of it open (open, b is the lobby's top)
const STREET_STRIPS := 16     # the ground shader's array sizes (ground.gdshaderinc): three streets of five strips, and one to spare
const STREET_SPANS := 16
const STREET_AVENUES := 24
const BUILDING_TOP: float = 2600.0   # the buildings' culling box reaches this high, in WS (the tallest tower of the re-laid city is under 2,300)
const FRUSTUM_EDGES: Array = [[0, 1], [1, 2], [2, 3], [3, 0], [4, 5], [5, 6], [6, 7], [7, 4], [0, 4], [1, 5], [2, 6], [3, 7]]   # view_span's corners: near face, far face, sides
static var row_haze: bool = true     # the rows' haze (building.gdshader); a tool may switch it off to compare

static var streets: bool = true   # paint the lane table's streets on the ground (main's --nostreets, for A/B)
static var windows: bool = true   # draw the buildings' windows (main's --nowindows, for A/B)

var ground := GroundField.new()
var mats: RenderMats = RenderMats.new()   # this pane's material state (PaneWorld sets it)
var source: PlanetView = null         # a second pane's planet: the planet it draws (built first each match)
var _terrain_meshes: Array = []   # [ArrayMesh]: every chunk of the near and middle tiers, then the far tier
var _water_meshes: Array = []
var _water_cols := PackedInt32Array()   # per water mesh: its first and last column (-1, -1: the far mesh, the whole planet)
var _built_nc: int = 0                  # the arena's length in columns the ground's data, meshes and materials were made for
var _built_cols := PackedByteArray()    # the world's biome by column (S.planetCols; empty for the hand-made world) the far rows were made for
var _mesh_jobs: Array = []                # the ground's meshes still to make (_bs_meshes), a chunk each
var _water_nodes: Array = []            # this pane's water nodes per mesh, one a copy
var _water_drawn: int = -1              # the ground's water_version this pane last decided its water chunks for
var _crowd_mat: ShaderMaterial
var _terrain_mat: ShaderMaterial
var _water_mat: ShaderMaterial
var _lake_sent: float = 0.0   # the water material's lake_on
static var cull_on: bool = RenderLook.SPLIT_CULL_ON   # the split's culling (cull_to); main's --nocull turns it off
var _cull: Array = []                  # per copy: [copy, its chunks' union box, [[chunk node, box, left out]...]] (cull_to)
## The view update's short cuts (the coast's profile, 2026-10-27): the building sweep passes over a building as it was
## last set, and the culling over a copy whose chunks are all already on the side the copy is. The look is the same;
## main's --noviewfast turns them off (the A/B).
static var view_fast: bool = true
## The building sweep by view (2026-10-29; docs/rendering/view-update.md): the source's refresh visits every frame
## only the buildings a pane can show (see, see_more), the ones something this frame touched (an event naming one or
## throwing debris at it, its ground, the district flight, people on the way) and a slice of the rest. Nothing a pane
## can show waits; main's --nopanesweep turns it off (the A/B).
static var pane_sweep: bool = RenderLook.PANE_SWEEP_ON
static var record_writes: bool = false   # tools only (sweep_check): keep each building instance's last transform and colour
static var ctl_slice_only: bool = false  # tools only (sweep_check's failing control): the sweep visits its slice alone
var writes: Dictionary = {}              # ... in `writes`, Vector2i(row 0 or not, instance) -> [transform, colour]
var _xs := PackedFloat64Array()        # the buildings' x (wrapped), in order along the planet: the sweep's index
var _bx_seen := PackedFloat64Array()   # a field world's poses (S.bX) when _bx_sorted was made
var _bx_sorted := PackedFloat64Array() # ... and sorted: where a swing has moved the buildings to (_near_x)
var _xs_i := PackedInt32Array()        # ... and which building each is
var _reach: float = 0.0                # the farthest a building's parts or figures stand from its x, and SWEEP_PAD
var _wmax: float = 0.0                 # the widest building
var _zspan := Vector2.ZERO             # the props' depths, back and front (z), and SWEEP_PAD
var _span := PackedFloat64Array()      # this frame's own view (see): a start x and a length, wrapped
var _see_all: bool = false             # this frame's view could not be placed: the refresh visits everything
var _visit_at := PackedInt32Array()    # per building: the frame it was last visited
var _frame: int = 0                    # the refreshes so far: the frame a visit is stamped with
var _all_at: int = -1                  # the last frame that visited every building
var _slice_at: int = 0                 # where the slice of the rest goes on
var _cap: Array = []                   # this frame's view on the tile ground (see_cap): the refresh's visit goes by it
var _bins: Array = []                  # the tile ground's buildings by level 1 tile: [the tile's centre, the buildings]
var _bin_r: float = 0.0                # the angle from a bin's centre to its furthest building
var _bin_field: RenderTileField = null  # the ground the table was made for
var _dirs := PackedVector3Array()      # each building's planet point, as drawn
var _touched: Dictionary = {}          # buildings this frame's events named or threw debris at (consume)
var _owed: Dictionary = {}             # buildings still owed figures at their last visit (people on their way to it)
var _yielded: bool = false              # the last frame's off-screen visits were put off (RenderLook.OFFSCREEN_YIELD)
var _blast_wait: bool = false          # this frame dug a crater, and what can wait does (RenderLook.BLAST_WAIT)
static var blast_wait: bool = RenderLook.BLAST_WAIT   # (the checks turn it off)
var _moved_left: int = 0               # this frame's in-view visits left for buildings whose ground alone changed (RenderLook.VIEW_MOVED_N)
var _later: Dictionary = {}            # buildings whose visit was put off (off the screen: the frame's VISIT_SPARE_US ran out; in view: VIEW_MOVED_N), oldest first
var _moved_owed: Dictionary = {}       # ... of them, the ones whose ground changed meanwhile
var _view_at := PackedInt32Array()     # per building: the last frame its visit could not wait (_visit_list: in view, or the sim changed it)
var deferred: int = 0                  # visits put off this frame (a readout)
var _zone_last: Array = []             # the district flight's [x, shelter] at the last refresh, or []
var _unseen: bool = false              # the state changed without its events (unseen): the next refresh visits everything
var swept: int = 0                     # the buildings this frame's sweep visited (for tools and the bench)
var views: Array = []                  # this frame's views as the sweep took them (for tools)
var culled: int = 0                    # the chunks this pane left out of its last frame (for the checks and the bench)
var _town_mat: ShaderMaterial = null   # the distant towns' (far_town.gdshader): the ground's uniforms, for the far land they stand on
var _cover_mat: ShaderMaterial = null  # the biomes' cover (cover.gdshader): the ground's uniforms, for the ground it stands on
var cover := CoverView.new()           # the cover grown for this world (a second pane draws its source's)
static var cover_on: bool = RenderLook.COVER_ON   # biome rendering window 2; main's --nocover turns it off
var water_fill := RenderWaterFill.new()   # the fills' and waves' drama on the water (the first pane's; a second sends its source's)
var _water_cues: Array = []               # this frame's water cues, [event, T], read at the next update with the ground
var _wf_sent: int = -1                    # the water_fill version this pane's water material has
static var fill_on: bool = RenderLook.WATER_FILL_ON   # the water window; main's --nofill turns it off
static var calm_step_on: bool = RenderLook.CALM_STEP_ON   # the contrast knobs under Reduce flashing (RenderLook.CALM_*; main's calmstep, calmsnow, calmcrater)
static var calm_split_on: bool = RenderLook.CALM_SPLIT_ON   # ... A while the split screen is open (main's calmsplit)
static var calm_snow_on: bool = RenderLook.CALM_SNOW_ON
static var calm_crater_on: bool = RenderLook.CALM_CRATER_ON
static var ladder_on: bool = RenderLook.FAR_LADDER_ON   # biome rendering window 3; main's --noladder turns it off
var _town_nodes: Array = []            # each prop copy's FarTowns (set_far gives them the far land's towns)
var _bld: MultiMesh                  # every part of every building that is not in row 0: the bodies by building index, then the other parts
var trees := RenderTrees.new()       # the fellable trees in Art's silhouettes (tree_view.gd); a second pane draws its source's
var props := RenderProps.new()       # the match's props, with Combat's biome block on (prop_view.gd); a second pane draws its source's
var _tree_mat: ShaderMaterial        # this pane's trees (the cover's shader, their own material, so the world's light tints them alone)
var _wl: Array = []                  # the world's light (SkyDrive.world_at), kept for materials made later
var _wl_win: float = RenderLook.WINDOW_LIT_SHARE
var _crowd: RenderCrowdChunks        # the crowd, in chunks the camera culls (crowd_chunks.gd); shared by panes
var _crowd_mats: Array = []          # this pane's crowd material for each chunk (its first index: the hop's phase)
var _bld0: MultiMesh                 # row 0, in front of the fighter plane: its own MultiMesh (bodies by row-0 index, then the other parts)
var _parts: Array = []               # per building: its parts as it stands whole (RenderShapes.parts), the body first; shared by panes
var _inst: Array = []                # per building: each part's instance in its MultiMesh (PackedInt32Array, the body's first)
var _sides := PackedVector4Array()   # per building: how far its parts reach from its middle, [least x, most x, least z, most z] (covers), shared by panes
var _back := PackedFloat32Array()    # per building: how far back of its sim place it is drawn (_find_back; 0 for nearly all), shared by panes
var _look := PackedInt32Array()      # per building: its district's look
var _city := PackedFloat32Array()    # per building: its city look for building.gdshader (RenderShapes.city_code; 0: none)
var _n_inst: int = 1                 # instances in _bld
var _n_inst0: int = 1                # ... and in _bld0
var _row0 := PackedInt32Array()      # per building: its index in _bld0, or -1
var _row0_b := PackedInt32Array()    # per row-0 index: the building
var _front_mat: ShaderMaterial       # this pane's material for row 0 (its holes and stubs, by row-0 index)
var _bld_mat: ShaderMaterial         # ... and for the other rows (by building index)
var _stub_tex: Array = []            # [Image, ImageTexture]: this pane's cut height per building (building.gdshader stub_tex)
var _stub_tex0: Array = []           # ... and per row-0 index
var _stub := PackedFloat32Array()    # this pane's stubs, per building: 0 whole to 1 cut down to its stub
var _stub_live: Dictionary = {}      # the buildings whose stub is not 0, or is wanted
var _stub_t: float = -1.0
var _stub_hold: Dictionary = {}      # a building lowered by the foreground patch -> the tick time before which it does not stand again
var _sink_last: float = -1.0e9       # the tick time a building last sank under the patch (none stands again within the hold of it)
var _crowd_near: bool = false        # the crowd shader has the near-clip rule on (a match with depth on)
var _bld_soft: bool = false          # the rows' material has the patch's soft edge (a match with depth on)
var _focus_z: float = 0.0            # this pane's focus depth as last sent to the building shader
var _gx_of: SimState = null          # see-through: the match the laid-place index is of, and the index (laid x, sorted; the building)
var _gx_v := PackedFloat64Array()
var _gx_half: float = 0.0            # ... and half the widest building's width and depth together
var _gx_i := PackedInt32Array()
var _bsr: Dictionary = {}           # the stepped build's first refresh: the next building to visit, and what refresh's beginning read
var fore_down: Dictionary = {}       # see-through: a building on ground the near rule holds down -> how far it comes down with it (under 0: gone with its hill) and the lowest its foot reaches (fore_houses)
var _fore_at: Dictionary = {}        # ... -> its place in building.gdshader's house_fore, from 1 (one past the end: gone)
var _fore_was: Dictionary = {}       # ... every one looked at last frame -> 0 it stood, 1 gone with its hill, 2 too near the lens
var _fore_turned: Dictionary = {}    # ... and the tick each last went or came back in the picture
var _fore_by: Dictionary = {}        # ... and how far down in the picture each one's foot went
var _fore_full: int = -1000          # ... when more asked for a place than there are: until a second after, none that is gone comes back
var _fore_tick: int = -1000          # ... when this pane last looked, and from where
var _fore_seen: float = 0.0
var _fore_dirs := PackedVector3Array()   # every building's middle on the planet
var _fore_list: Array = []           # ... those looked at each frame (_fore_look): found when, from where, how far off and how turned
var _fore_scan: int = 0
var _fore_x: float = 0.0
var _fore_z: float = 0.0
var _fore_turn := Vector3.ZERO
var _fore_sent := PackedVector2Array()   # ... and house_fore as sent
var _gone: Dictionary = {}           # a building Camera's near-clip rule takes out of the picture -> how far gone it is, 0 (its stub) to 1 (under its footing)
var _open: Dictionary = {}           # this pane's lobbies and the towers' shares of the patch (set_open): building -> [the share of its lobby open, its share of the patch, the tick times each was last asked for, the pixels a unit of its height covers, its lobby's floor and top, the two shares wanted now]
var _open_t: float = -1.0
var _open_kind := PackedByteArray()  # per building, in a match with depth on: 1 a tower with a lobby (opens), 2 a tall building without one; 0 any other, and every building with depth off
var open_turned: float = 0.0         # the pixels the openings turned in the last set_open (for tools)
var _top := PackedFloat64Array()     # per building: the top of its walls, the sim's height as drawn (-INF when it does not stand), shared by panes
var _ridge := PackedFloat64Array()   # ... and of its highest part: a house's roof stands over the sim's height (-INF as above). _reach_top's
var _stands: Array = []              # ... and as last written: [how far it has sunk, each of its parts' bottom and top over its footing (RenderShapes.span; empty: not drawn)]. covers
var _cut: Array = []                 # [Image, ImageTexture, dirty]: each building's cut floors (building.gdshader), shared by panes
var _cut0: Array = []                # ... and the row-0 buildings', by row-0 index
var _win: Array = []                 # [Image, ImageTexture, dirty]: each building's windows (building.gdshader win_tex), shared by panes
var _win0: Array = []                # ... and the row-0 buildings'
var _blown: Array = []               # per building: a bit per floor whose windows have gone out (VFX's blow-outs), shared by panes
var _blow_seen: Dictionary = {}      # the blow-outs already taken: Vector2(building, its time)
var _holes_on: bool = false          # a porthole is open in this pane's building materials
var _own: Dictionary = {}            # see-through: building -> [how far it is open for the pane's first hole, for its second, the time each is held to (-1: closed), the time each was last in the way] (set_own)
var _own_t: float = -1.0
var _own_sent: float = 0.0
var _cues_on: bool = false           # a lane cue shows in this pane's ground materials
var _pair_on: bool = false           # the pair's mark shows in them
var _foot: Array = []                # per building: the lowest and highest ground under its footprint (shared by panes)
var _ft_lo := PackedFloat64Array()   # the tile ground: each footing's lowest and highest tile read, as of
var _ft_hi := PackedFloat64Array()
var _ft_ver := PackedInt32Array()    # ... this tile_field.version (-1: none)
var _fore_hd := PackedFloat32Array() # ... and half its width and depth together (fore_houses)
var _base_kept: Array = []            # each building's base as World has it (_base_y), and the place it was read at: [base, x, z, its four corner numbers]; null: to be read
var _base_of := PackedInt64Array()   # what those were read on: the state, World's records ...
var _base_rows: Array = []           # ... and the strip's marks, copies
static var base_keep: bool = true    # (house_seen_check: off, every base is worked out again at every look, as before; base_stuck: never again)
static var base_stuck: bool = false
var _cv_ver := PackedInt32Array()    # ... and the version its figures were last placed at
var _ft_field: RenderTileField = null   # the field those are of
var _ft_dirs: Array = []             # ... and each footing's nine points on the planet (PackedVector3Array)
# The plain footing (RenderCollapse.footing; docs/rendering/village-houses.md), per building:
var _deep := PackedFloat64Array()     # how far its footing goes under its floor: by the lot as it was before anything dug it
var _built := PackedFloat64Array()    # ... the floor it was built on, no mark in it
var _earth_id := PackedInt32Array()   # ... and its ground's palette column, for the earth under it
var _floor_at := PackedFloat64Array() # the floor it was last drawn standing on (NAN: not yet): it falls from there, whatever has gone from under it
var _over := PackedByteArray()        # 1: something has dug within its lot's reach: earth is drawn under it (_dug_under)
var _over_due: Dictionary = {}        # ... the ones first reached this frame: set on this frame, not put off
var _low: Array = []                  # the lowest it is drawn (NAN: not yet), shared by panes (covers)
var _dug_n: int = 0                   # the store's marks _dug_under has seen, ...
var _dug_hash: int = 0
var _dug_last: Array = []             # ... and the last of them
var _plan_x := PackedFloat64Array()   # the buildings' places along the match's first line, in order, ...
var _plan_i := PackedInt32Array()     # ... and whose each is
var _feet_due: Dictionary = {}        # the houses under a tile that has just come: their footings are read first (_feet_now), ...
var _feet_ver: int = -1               # ... and the tiles' version that was looked at last
static var feet_walk: bool = false    # tests only: footings are read only as the walk round all houses gets to them (village_houses_check --walk-only must fail)
var _falls: Dictionary = {}          # building -> [sim time its sink starts, standing height]: implodes in progress
var _coll: Dictionary = {}           # the collapse (RenderCollapse, on): building -> [VFX's plan, {tier: its pool instance}]: one of _falls coming down in its tiers
var _struck: Dictionary = {}         # building -> [where a sent body met it, the tick's time]: its fall breaks there first (VfxCollapse.struck)
var _air: Dictionary = {}            # ... building -> the box round its tiers in the air, on the strip (AABB): a body behind them is behind the house (shared by panes)
var _tier_is: Dictionary = {}        # this pane's: Vector2i(1 in the front row, a pool instance) -> the building whose texels it has in stub_tex (_tiers_share)
var _pool_free: Array = []           # ... the pool's free instances (RenderLook.COLLAPSE_POOL at the end of _bld; none with the collapse off)
var _pool_free0: Array = []          # ... and _bld0's (RenderLook.COLLAPSE_POOL0)
var _spread: Dictionary = {}         # building -> [x from its shell's middle, y over its base, the tick it started, the stage before, sharing]: a stage spreading over it from where it was hit (shared by panes)
var _marks: Dictionary = {}          # building -> its held hits' marks as written: [[first floor, floors, share, side, the share before, the tick it grows from, sharing], ...] (shared by panes)
var _busy: Dictionary = {}           # building -> the tick its spread or its mark's growth is over (shared by panes)
var _drops: Dictionary = {}          # building -> [the height it is coming down from, the tick it started]: a top coming down to its new height (RenderLook.DROP_SPEED)
var _blowing: Dictionary = {}        # building -> [the floors a blow-out has just put out (a bit a floor), x from its shell's middle, y over its base, the tick, sharing]: their panes go out as a wave
var _hit_last: Dictionary = {}       # building -> [x from its shell's middle, y over its base, the tick]: where it was last hit (a blow-out comes some ticks after the hit)
var _hit_at: Dictionary = {}         # building -> [world x or NAN, world y or NAN, rank, side]: where this frame's events hit it (consume; refresh empties it)
var _roof_ev: Array = []             # the roof send (World's roof.json on): this frame's building_hit events, [b, actor, y, entry x or NAN, uy, spd, keep, T], for _roof_resolve
var _roof_at: Dictionary = {}        # building -> [entry x, entry y, the tick]: where a roof send went into this house (its hole; shared by panes)
var roof_in: Dictionary = {}         # fighter slot -> [entry y, his launch's number, the house]: a roof send's body went in there (PaneWorld's lift and occlusion; shared by panes)
var _hit_side: Dictionary = {}       # building -> {floor: the side a held blow came from, -1 its left, 1 its right}
var _share_n: int = 1                # the buildings sharing a wave's area: always one (each building's wave has the whole area a tick; the rows still carry the number)
var _blasts: Array = []              # this frame's craters, [x, y]: a blast's wave starts at its height (consume; refresh empties it)
var _last_tick: int = -1             # the sim's tick at the last refresh (a seek back settles every spread)
var _spread_sent: float = -1.0       # the tick last sent to this pane's building shaders
var _fold: Array = []                # [cx, sim time]: a district of implodes folded into one event this tick
var _copies: Array = []
var tile_field: RenderTileField = null   # the tile ground's (main's --tiles); a second pane reads its source's
var _tile_for: SimState = null
var _tf_i: int = 0
var _tf_first: bool = true
var _tf_ver: int = -1
var _tb_list := PackedInt32Array()   # the buildings to stand on the tile ground before the match's first frame (stand_opening)
var _tb_at: int = -1                 # ... how far it has come (-1: not begun)
var _tb_for: SimState = null         # ... and the match they are of
var _bld_seen: Array = []          # per building: [curH, alive, fmask, hp, stage], the height and stage as it last stood
var _drawn: Array = []             # per building: [height, stage 0 to 3, standing] as drawn (a falling one keeps its last look)
var _grow := PackedInt32Array()    # this refresh's buildings with more people than figures at home
var _tree_z := PackedFloat64Array()
var _crowd_first := PackedInt32Array()
var _crowd_x := PackedFloat64Array()   # world x per person
var _crowd_z := PackedFloat64Array()
var _shown := PackedInt32Array()       # per building: figures standing at home, -1 before the first placement
var _homes: Dictionary = {}            # the buildings with figures at home, of _shown
var flight := CrowdFlight.new()
var _blows: Array = []                 # this frame's blows (x): craters, scorch, building damage
var _startled: Dictionary = {}         # crowd instance -> sim time it calms down (RenderLook.STARTLE_*)
var _calm_at: float = INF              # the earliest of those


## Build the planet for the match in S (after SimCore.newMatch).
func build(S: SimState) -> void:
	for st in build_steps(S):
		while not st.call():
			pass


## The build as steps for a caller that draws frames between them (main.gd, the first match of the game's own start on a
## screen): each a Callable that returns true when it is done (one that returns false goes again: the ground's meshes,
## a chunk a call). Run one after another they are build().
func build_steps(S: SimState) -> Array:
	var steps: Array = [_bs_begin.bind(S), _bs_materials, _bs_meshes, _bs_ground.bind(S), _bs_props.bind(S), _bs_back.bind(S), _bs_share.bind(S), _bs_setup.bind(S), _bs_copies, _bs_refresh.bind(S)]
	if RenderTileGround.on and S.planetRing is Dictionary and not S.planetRing.is_empty():
		steps.append(_bs_tiles.bind(S))
	return steps


## The tile ground's load (main's --tiles): the first pane's field, level 0 and the things' feet; a second pane reads it.
func _bs_tiles(S: SimState) -> bool:
	if source != null:
		tile_field = source.tile_field
		return true
	if tile_field == null or _tile_for != S:
		_tile_for = S
		tile_field = RenderTileField.new()
		tile_field.begin(S)
		_tf_i = 0
		_tf_first = true
		ground.tile_field = tile_field
		ground.rebuild(S)   # the rows were built before the tile field (_bs_share): a crater already made must be found to be the store's (GroundField.held), or the rows draw it twice
		tile_field.ground = ground
		for tm in trees.meshes:
			tile_field.add_feet(tm[1])
		for pm in props.meshes:
			tile_field.add_feet(pm[1])
		for cv in cover.meshes:
			tile_field.add_feet(cv[2])
		if _crowd != null:
			for cm in _crowd.chunks:
				tile_field.add_feet(cm, true)   # (_tile_foot_slice and _crowd_still see to them)
	if not tile_field.boot(RenderLook.TILE_BOOT_US):
		return false
	if not tile_field.boot_near(RenderLook.TILE_BOOT_US):
		return false
	tile_field.fill(RenderLook.TILE_BOOT_US)
	return tile_field.feet_left() == 0


## The tile ground's footings and figures before the match's first frame (main.gd _mb_opening, while the loading screen
## is up). The build's sweep stood the buildings on the strip's ground and the tiles' is a little different, so a first
## frame whose ground is all changed (an opening's) stood every one in view again at once. Each building the first
## picture's sweep had to visit (_view_at: in its view) is visited here as that frame would visit it, its ground changed,
## a share of the load's time at a time, and with every (the boot's load, in steps) every other building after them: the
## first frame finds them standing and their reads kept (RenderTileField.kept_since), and shows what it showed; the rest
## the sweep visits as it comes to them, as before. True when done (and when there is nothing to do).
func stand_opening(S: SimState, every: bool) -> bool:
	if source != null or tile_field == null or _view_at.size() != S.buildings.size():
		return true
	if _tb_at < 0 or _tb_for != S:
		_tb_for = S
		_tb_list = PackedInt32Array()
		var rest := PackedInt32Array()
		for bi in range(_view_at.size()):
			if _view_at[bi] == _frame:
				_tb_list.append(bi)
			elif every:
				rest.append(bi)
		_tb_list.append_array(rest)
		_tb_at = 0
	var t0: int = Time.get_ticks_usec()
	while _tb_at < _tb_list.size():
		if Time.get_ticks_usec() - t0 > RenderLook.TILE_BOOT_US:
			return false
		var bi: int = _tb_list[_tb_at]
		_tb_at += 1
		_moved_owed[bi] = true   # its ground changed: footing, building and figures as that visit has them
		_visit(S, bi, ground.dirty, true, false)
	_tb_at = -1
	return true


func _bs_begin(S: SimState) -> bool:
	_tb_at = -1   # a match started while the last one's buildings were still being stood (stand_opening) is often on the same SimState: its list is of the planet before
	tile_field = null   # the tile ground's: a build starts it again, once its copies are made
	_tile_for = null
	if ground != null and source == null:   # a second pane's ground is its source's, already linked this match by its build (GB-010)
		ground.tile_field = null
	for c in _copies:
		remove_child(c)
		c.free()
	_copies.clear()
	_town_nodes.clear()
	_far_sent = -1   # the new copies' towns come with the next set_far
	if _built_nc != SimConst.NC:
		# The arena's length changed (World's shifting arena; and the first build): the ground's data, its meshes and
		# the materials that read them are sized by it, so they are made again. A second pane takes the first's.
		_built_nc = SimConst.NC
		if source == null:
			if ground.tw * ground.rpl != SimConst.NC:
				ground = GroundField.new()
			_terrain_meshes = []
			_water_meshes = []
			_water_cols = PackedInt32Array()
		_terrain_mat = null
	if _built_cols != S.planetCols:
		# A new world on the same length (World's planet worlds, a match after another; World's turn, window 3): the
		# far rows follow its biomes. ground.rebuild below uploads them with the ground; the meshes carry no biome.
		_built_cols = S.planetCols.duplicate()
		if source == null:
			ground.far_again()
	if source != null:
		ground = source.ground
		_terrain_meshes = source._terrain_meshes
		_water_meshes = source._water_meshes
		_water_cols = source._water_cols
	return true


func _bs_materials() -> bool:
	if _terrain_mat == null:
		_make_materials()
		if source == null:
			_mesh_jobs = _ground_mesh_jobs()   # made a chunk a step (_bs_meshes)
		_crowd_mat = ShaderMaterial.new()
		_crowd_mat.shader = CROWD_SHADER
		_crowd_mat.set_shader_parameter("outline_col", RenderLook.col(RenderLook.CROWD_OUTLINE))
		_crowd_mat.set_shader_parameter("skin_a", RenderLook.col(RenderLook.CROWD_SKIN[0]))
		_crowd_mat.set_shader_parameter("skin_b", RenderLook.col(RenderLook.CROWD_SKIN[1]))
		_crowd_mat.set_shader_parameter("legs", RenderLook.col(RenderLook.CROWD_LEGS))
		_crowd_mat.set_shader_parameter("run_hz", RenderLook.RUN_STRIDE_HZ)
		_crowd_mat.set_shader_parameter("leg_swing", RenderLook.RUN_LEG_SWING)
		_crowd_mat.set_shader_parameter("arm_swing", RenderLook.RUN_ARM_SWING)
		_crowd_mat.set_shader_parameter("run_lean", RenderLook.RUN_LEAN)
		_crowd_mat.set_shader_parameter("run_bob", RenderLook.RUN_BOB)
		_crowd_mat.set_shader_parameter("startle_arms", RenderLook.STARTLE_ARMS)
		_crowd_mat.set_shader_parameter("startle_crouch", RenderLook.STARTLE_CROUCH)
		_crowd_mat.set_shader_parameter("startle_tremble", RenderLook.STARTLE_TREMBLE)
	return true


## The ground's meshes, a chunk a call (_ground_mesh_job); true when none is left.
func _bs_meshes() -> bool:
	if RenderTileGround.on:
		_mesh_jobs.clear()   # the tile ground draws in their place
	if not _mesh_jobs.is_empty():
		_ground_mesh_job(_mesh_jobs.pop_front())
	return _mesh_jobs.is_empty()


## The shared build's three long jobs, a step each (they were one step of 0.8 s on a Big planet's 6,954 buildings, QA's 1 s frame:
## docs/rendering/big-planet-load-stall-2026-12-21.md): the ground's rows, the props, the walls set back. A second pane takes the
## first's (_bs_share). In this order, as they ran inside _bs_share.
func _bs_ground(S: SimState) -> bool:
	if source == null:
		ground.rebuild(S)
	return true


func _bs_props(S: SimState) -> bool:
	if source == null:
		_make_props(S)
	return true


func _bs_back(S: SimState) -> bool:
	if source == null:
		_find_back(S)
	return true


func _bs_share(S: SimState) -> bool:
	if source == null:
		water_fill.clear()
		_water_cues.clear()
		if cover_on:
			cover.build(S, ground, hash(S.planetRing) if S.planetRing is Dictionary and not S.planetRing.is_empty() else 0)
		else:
			cover = CoverView.new()
	else:
		cover = source.cover
		_bld = source._bld
		_parts = source._parts
		_sides = source._sides
		_inst = source._inst
		_back = source._back
		_look = source._look
		_city = source._city
		_n_inst = source._n_inst
		_n_inst0 = source._n_inst0
		trees = source.trees
		props = source.props
		_crowd = source._crowd
		_bld0 = source._bld0
		_row0 = source._row0
		_row0_b = source._row0_b
		_foot = source._foot
		_low = source._low
		_top = source._top
		_ridge = source._ridge
		_stands = source._stands
		_falls = source._falls
		_coll = source._coll
		_struck = source._struck   # one list for both panes, so a new match's clear reaches it (_make_props)
		_air = source._air
		_roof_at = source._roof_at
		roof_in = source.roof_in
		_cut = source._cut
		_cut0 = source._cut0
		_win = source._win
		_win0 = source._win0
		_blown = source._blown
		_spread = source._spread
		_marks = source._marks
		_busy = source._busy
	return true


func _bs_setup(S: SimState) -> bool:
	if _front_mat == null:
		_front_mat = _building_mat()
		_bld_mat = _building_mat()
	_stub.resize(S.buildings.size())
	_stub.fill(0.0)
	_stub_live.clear()
	_gone.clear()
	_own.clear()
	_own_t = -1.0
	_own_sent = -1.0
	_tier_is.clear()
	fore_down.clear()
	_fore_at.clear()
	_fore_was.clear()
	_fore_turned.clear()
	_fore_dirs.clear()
	_fore_list.clear()
	_fore_tick = -1000
	_fore_full = -1000
	_fore_z = 0.0
	_fore_sent.clear()
	_apply_wl()
	_stub_t = -1.0
	_stub_tex = _stub_texture(_bld_mat, _n_inst)
	_stub_tex0 = _stub_texture(_front_mat, _n_inst0)
	_mark_open(S)
	_bld_mat.set_shader_parameter("cut_tex", _cut[1])
	_front_mat.set_shader_parameter("cut_tex", _cut0[1])
	_bld_mat.set_shader_parameter("win_tex", _win[1])
	_front_mat.set_shader_parameter("win_tex", _win0[1])
	for m in [_bld_mat, _front_mat]:
		m.set_shader_parameter("windows", 1.0 if windows else 0.0)
		m.set_shader_parameter("spread_now", 0.0)
	_spread_sent = -1.0
	_water_nodes.clear()
	_water_drawn = -1
	_set_lanes(S)
	# This pane's crowd material for each chunk, with the chunk's first index for the hop's phase (crowd_chunks.gd).
	_crowd_mats.clear()
	for c in range(_crowd.chunks.size()):
		var cm: ShaderMaterial = _crowd_mat.duplicate() as ShaderMaterial
		cm.set_shader_parameter("id_base", _crowd.firsts[c])
		_crowd_mats.append(cm)
	_cull.clear()
	return true


func _bs_copies() -> bool:
	var nk: int = copies_each_side()
	var np: int = prop_copies_each_side()
	for k in range(-nk, nk + 1):
		var n := Node3D.new()
		n.name = "Copy%d" % (k + nk)
		n.set_meta("k", k)
		add_child(n)
		for m in range(_terrain_meshes.size()):
			_mesh_child(n, "Terrain%d" % m, _terrain_meshes[m], _terrain_mat)
			_mesh_child(n, "Water%d" % m, _water_meshes[m], _water_mat)
			if _water_nodes.size() <= m:
				_water_nodes.append([])
			_water_nodes[m].append(n.get_node("Water%d" % m))
		if absi(k) <= np:
			_mm_child(n, "Buildings", _bld, _bld_mat)
			_mm_child(n, "Buildings0", _bld0, _front_mat)
			for tm in trees.meshes:
				_mm_child(n, tm[0], tm[1], _tree_mat)
			for pm in props.meshes:
				_mm_child(n, pm[0], pm[1], _cover_mat)
			for c in range(_crowd.chunks.size()):
				_mm_child(n, "Crowd%d" % c, _crowd.chunks[c], _crowd_mats[c])
			if not RenderTileGround.on:
				_mm_child(n, "FarTowns", null, _town_mat)
			for cv in cover.meshes:
				_mm_child(n, "Cover_%s_%d" % [cv[0], cv[1]], cv[2], _cover_mat)
			if not RenderTileGround.on:
				_town_nodes.append(n.get_node("FarTowns"))
				_town_nodes[-1].visible = false
		_copies.append(n)
		_cull_items(n)
	return true


func _bs_refresh(S: SimState) -> bool:
	# The match's first refresh visits every building (1.8 s on a medium planet's first match): in slices of RenderLook.BUILD_SLICE_MS a step,
	# the stepped build coming back to it until the last (docs/rendering/pending/stepped-build), as refresh(S, true) does it at once.
	if source != null:
		return true
	if _bsr.is_empty():
		var rb: Array = _refresh_begin(S, true)
		_bsr = {"i": 0, "dirty": rb[0], "dchg": rb[1]}
		_all_at = _frame
		swept = int(rb[3])
		_later.clear()
		_moved_owed.clear()
	var t0: int = Time.get_ticks_usec()
	var n: int = S.buildings.size()
	while int(_bsr["i"]) < n and Time.get_ticks_usec() - t0 < int(RenderLook.BUILD_SLICE_MS * 1000.0):
		_visit(S, int(_bsr["i"]), _bsr["dirty"], bool(_bsr["dchg"]), true)
		_bsr["i"] = int(_bsr["i"]) + 1
	if int(_bsr["i"]) < n:
		return false
	_refresh_end(S, bool(_bsr["dchg"]))
	_bsr = {}
	return true


## A copy's ground and water chunks for the split's culling (cull_to): a terrain chunk and the water chunk of the same mesh
## (the same columns and rows) as one box, from the meshes' own boxes (which the shaders' heights stay inside), kept as
## centres and half sizes; and the copy's whole box.
func _cull_items(n: Node3D) -> void:
	var nodes: Array = []
	var pk := PackedFloat32Array()   # per box: centre x, y, z, half size x, y, z
	var all := AABB()
	for m in range(_terrain_meshes.size()):
		var group: Array = []
		var box := AABB()
		for nm in ["Terrain%d" % m, "Water%d" % m]:
			var mi := n.get_node_or_null(nm) as MeshInstance3D
			if mi != null and mi.mesh != null:
				box = mi.mesh.get_aabb() if group.is_empty() else box.merge(mi.mesh.get_aabb())
				group.append(mi)
		if group.is_empty():
			continue
		all = box if nodes.is_empty() else all.merge(box)
		nodes.append(group)
		var e: Vector3 = box.size * 0.5
		var c: Vector3 = box.position + e
		pk.append_array(PackedFloat32Array([c.x, c.y, c.z, e.x, e.y, e.z]))
	var out := PackedByteArray()
	out.resize(nodes.size())
	_cull.append([n, all, nodes, pk, out, 0])   # ... and how many of its chunks are left out now


## The split's culling (Performance, 2026-10-23: each split pane draws the whole world, though only its side of the
## divider shows): this pane leaves out of its draw the ground's and water's chunks that lie wholly on the hidden side
## of its visible half-plane (Camera's SplitFrame.visible_half_plane: a screen point p can show only if n.p >= d, widened
## by the divider's feather, its line, the largest shake and a margin). A line on the screen is a plane through the
## camera, so a chunk is left out only when its whole box, widened by the planet's bend (mats.sag_max's bound), lies
## behind that plane: nothing that can show is lost. A chunk left out has its render layers cleared (`visible` stays the
## planet's own: the water's chunks show only where there is water). hp: {"n", "d"}, {"all"} or {} (draw everything),
## {"none"} (the pane is not drawn: left as it is).
func cull_to(cam: Camera3D, hp: Dictionary) -> void:
	if hp.has("none"):
		return
	var pl: Array = _view_plane(cam, hp) if cull_on and hp.has("n") else []
	culled = 0
	var bp: Vector3 = mats.bend_params()   # bend, the camera's distance, the focus depth
	for cc in _cull:
		var ox: float = (cc[0] as Node3D).position.x
		var out: PackedByteArray = cc[4]
		var pk: PackedFloat32Array = cc[3]
		var whole: int = 1
		if not pl.is_empty():
			var b: AABB = cc[1]
			var e: Vector3 = b.size * 0.5
			var c: Vector3 = b.position + e
			whole = _side(pl, bp, c.x + ox, c.y, c.z, e.x, e.y, e.z)   # 1 all can show, -1 none can, 0 test each chunk
		if view_fast and whole != 0 and int(cc[5]) == (0 if whole > 0 else out.size()):
			culled += int(cc[5])   # the whole copy on one side, and its chunks already so
			continue
		var ones: int = 0
		for j in range(out.size()):
			var o: int = 0
			if whole < 0:
				o = 1
			elif whole == 0:
				var q: int = j * 6
				o = 1 if _side(pl, bp, pk[q] + ox, pk[q + 1], pk[q + 2], pk[q + 3], pk[q + 4], pk[q + 5]) < 0 else 0
			if o != out[j]:
				out[j] = o
				for mi in cc[2][j]:
					(mi as MeshInstance3D).layers = 0 if o == 1 else 1
			culled += o
			ones += o
		cc[4] = out
		cc[5] = ones


## The world plane the pane's screen line lies in, through the camera: [its normal (toward what can show), the camera's
## place]; [] for a line it cannot place.
func _view_plane(cam: Camera3D, hp: Dictionary) -> Array:
	var n: Vector2 = hp["n"]
	var nn: float = n.length_squared()
	if nn < 1e-12:
		return []
	var p0: Vector2 = n * (float(hp["d"]) / nn)
	var t: Vector2 = Vector2(-n.y, n.x).normalized() * 4096.0
	var nrm: Vector3 = cam.project_ray_normal(p0 - t).cross(cam.project_ray_normal(p0 + t))
	if nrm.length_squared() < 1e-18:
		return []
	if nrm.dot(cam.project_ray_normal(p0 + n.normalized() * 64.0)) < 0.0:
		nrm = -nrm
	return [nrm, cam.global_position]


## Which side of the plane a box (centre cx, cy, cz, half sizes ex, ey, ez, in the pane's world) is on, widened by the
## bend (bp: mats.bend_params; RenderMats.sag_max's bound, inline): 1 wholly where it can show, -1 wholly where it
## cannot, 0 across.
static func _side(pl: Array, bp: Vector3, cx: float, cy: float, cz: float, ex: float, ey: float, ez: float) -> int:
	var x0: float = cx - ex
	var x1: float = cx + ex
	var b_far: float = maxf(bp.z - (cz - ez), 0.0)
	var b_near: float = maxf(bp.z - (cz + ez), 0.0)
	var drop: float = bp.x * maxf(x0 * x0, x1 * x1) * clampf((b_far - 60.0) / 1200.0, 0.0, 1.0) * bp.y / (bp.y + b_near)
	var nrm: Vector3 = pl[0]
	var o: Vector3 = pl[1]
	var s: float = nrm.x * (cx - o.x) + nrm.y * (cy - drop * 0.5 - o.y) + nrm.z * (cz - o.z)
	var r: float = absf(nrm.x) * ex + absf(nrm.y) * (ey + absf(drop) * 0.5) + absf(nrm.z) * ez
	if s - r >= 0.0:
		return 1
	return -1 if s + r < 0.0 else 0


## The ground's and water's copies each side of the camera: PLANET_COPIES planets of the whole planet's length, so a
## shorter arena (World's shifting arena) takes as many more as keep that reach in world units.
static func copies_each_side() -> int:
	return maxi(RenderLook.PLANET_COPIES, ceili(float(RenderLook.PLANET_COPIES * SimConst.PLANET_NC) / float(SimConst.NC)))


## The props' copies each side: one whole planet's length, the same way.
static func prop_copies_each_side() -> int:
	return maxi(1, ceili(float(SimConst.PLANET_NC) / float(SimConst.NC)))


## Which water chunks can draw anything, decided again whenever the water changes (Performance's audit, 2026-10-16:
## the water's grid is the terrain's, drawn whole under a city with no sea in view). A chunk's surface shows only on a
## column holding water, a land column within SHORE_COLS of one, or a far-row column whose far terrain the meander takes
## from up to MEANDER away; so a chunk with no column holding water within the wider of those reaches (and
## WATER_REACH_SLACK) of its own draws no pixel, and is hidden. The far mesh, the whole planet, is always drawn.
func _water_show(S: SimState) -> void:
	var nc: int = SimConst.NC
	if _water_nodes.is_empty() or S.water.size() < nc:
		return
	var reach: int = maxi(RenderLook.SHORE_COLS, int(ceil(RenderLook.MEANDER / SimConst.COL))) + RenderLook.WATER_REACH_SLACK
	var wet := PackedInt32Array()
	wet.resize(nc + 1)
	for i in range(nc):
		wet[i + 1] = wet[i] + (1 if S.water[i] > 0.0 else 0)
	for m in range(mini(_water_nodes.size(), _water_cols.size() / 2)):
		var c0: int = _water_cols[2 * m]
		var c1: int = _water_cols[2 * m + 1]
		var show: bool = c0 < 0
		if not show:
			for off in [-nc, 0, nc]:
				var a: int = clampi(c0 - reach + off, 0, nc)
				var b: int = clampi(c1 + reach + 1 + off, 0, nc)
				if b > a and wet[b] - wet[a] > 0:
					show = true
		for node in _water_nodes[m]:
			(node as Node3D).visible = show


## Per frame: place the copies around the camera's wrapped x and apply whatever changed in the world (the first
## pane's planet only; a second pane's draws what that one made). heat is the render-side glow of fresh grooves
## (ImpactFx).
func update(S: SimState, cam_x: float, heat: PackedFloat32Array = PackedFloat32Array(), heat_changed: bool = false) -> void:
	if RenderTileField.steady_fill:   # a capture: the figures run by the sim's clock, so a reel is the same every run (the shader's TIME is the wall's)
		for cm in _crowd_mats:
			cm.set_shader_parameter("crowd_time", S.T)
	if _terrain_mat != null and _crater_now != S.T:
		# A new crater's age, for its opening (and the calm form's colours): on both materials that draw the ground.
		_crater_now = S.T
		_terrain_mat.set_shader_parameter("crater_now", S.T)
		_water_mat.set_shader_parameter("crater_now", S.T)
	if _water_mat != null:
		var lake_on: float = 1.0 if GroundField.gen2_ring(S) else 0.0
		if lake_on != _lake_sent:
			_lake_sent = lake_on
			_water_mat.set_shader_parameter("lake_on", lake_on)
			for m in [_terrain_mat, _water_mat]:
				m.set_shader_parameter("fore_ease", RenderLook.FORE_EASE * lake_on)
	for c in _copies:
		c.position.x = float(c.get_meta("k")) * SimConst.W - cam_x
	if _towns_on:
		_town_mat.set_shader_parameter("town_cam_x", cam_x)   # where the copies stand, for the far land under each block
	if _cover_mat != null and (not cover.meshes.is_empty() or not props.meshes.is_empty()):
		_cover_mat.set_shader_parameter("cover_cam_x", cam_x)   # where the copies stand, for the ground under each shape
	if _tree_mat != null and not trees.meshes.is_empty():
		_tree_mat.set_shader_parameter("cover_cam_x", cam_x)    # ... and under each tree
	if ground != null and ground.water_version != _water_drawn:
		_water_drawn = ground.water_version
		_water_show(S)
	var wf: RenderWaterFill = water_fill if source == null else source.water_fill
	if source == null:
		for c in _water_cues:
			wf.take(S, c[0], c[1])
		_water_cues.clear()
		wf.expire(S.T)
	if wf.version != _wf_sent and _water_mat != null:
		_wf_sent = wf.version
		wf.apply(_water_mat)   # only when a fill or ring comes or goes
	if source != null:
		_send_spread(S, source)
		return
	ground.update(S, heat, heat_changed)
	flight.arrive(S, _crowd)
	refresh(S, false)
	flight.step(S, _crowd)
	_startle(S)
	_send_spread(S, self)


## The spread's clock for this pane's building shaders: the sim's tick (it runs through a hit-stop, so a wall slam's
## mark grows while the body is held). Sent only while something spreads, and once when the tick has gone back.
func _send_spread(S: SimState, src: PlanetView) -> void:
	var now: float = float(S.tick)
	if (src._busy.is_empty() and now >= _spread_sent) or now == _spread_sent or _bld_mat == null:
		return
	_spread_sent = now
	for m in [_bld_mat, _front_mat]:
		m.set_shader_parameter("spread_now", now)


## One tick's fx events at sim time T, as the host drains them: the evacuate events start the flight, blows startle
## the crowd, and implodes start their buildings' sink at the ripple's delay.
func consume(events: Array, T: float = 0.0, S: SimState = null) -> void:
	flight.consume(events)
	var into: bool = S != null and RenderCollapse.on and VfxCollapse.into_hole_on()   # (VFX's house_into_hole row: both halves of a fall read the hole under it)
	var roof: bool = WorldBrunt.roofOn()
	var met: Dictionary = {}   # the buildings a sent body met in this tick (its fall comes before the hit's event): their fall is tiered too, broken at the hit
	if RenderCollapse.on and VfxCollapse.hit_first():
		for e in events:
			if e.type == "building_hit" and VfxMeet.outcome_of(e) != "" and int(e.b) >= 0:
				met[int(e.b)] = true
				_struck[int(e.b)] = [{"side": e.side, "x": e.x, "y": e.y}, T]
	for e in events:
		if roof:
			if e.type == "building_hit":
				_roof_ev.append([int(e.b), int(e.actor), float(e.y), NAN, float(e.uy), float(e.spd), float(e.keep), T])
			elif e.type == "debris" and not _roof_ev.is_empty():
				var r: Array = _roof_ev[-1]
				if is_nan(float(r[3])) and float(r[7]) == T and int(e.n) == 6 and absf(float(e.y) - float(r[2]) - 20.0) < 0.01:
					r[3] = float(e.x)   # World's roof hit throws 6 bits from where he went in, 20 over it (WorldBrunt.roofHit)
		if pane_sweep:
			_touch(e)
		if fill_on and (e.type == "water_fill" or e.type == "water_wave"):
			_water_cues.append([e, T])   # World's water v2 cues: drawn from the next update, with the ground
		elif e.type == "crater" or e.type == "scorch" or e.type == "debris":
			_blows.append(e.x)
			if e.type == "crater":
				_blasts.append([float(e.x), float(e.y)])
		elif e.type == "building_fall" and into and int(e.b) >= 0:
			var hole: Vector2 = _fall_hole(S, e, int(e.b))
			if String(e.mode) == "implode" or met.has(int(e.b)) or hole.x >= VfxCollapse.p("into_hole", "hole_min"):   # (a house whose ground was dug away falls as "burst", World's undermine)
				_fall_into(S, e, int(e.b), hole, T)
		elif e.type == "building_fall" and (String(e.mode) == "implode" or met.has(int(e.b))):
			if int(e.b) >= 0:
				_falls[int(e.b)] = [T + float(e.delay), -1.0]
				if RenderCollapse.on:
					_coll_end(int(e.b))
					_coll[int(e.b)] = [RenderCollapse.plan_of(e), {}, T, float(e.x)]   # it comes down in its tiers on VFX's schedule (_set_building), its chunks and dust with it
			else:
				_fold = [float(e.cx), T]
		elif e.type == "lodge" or e.type == "building_hit" or e.type == "floor_hit" or e.type == "building_stage":
			_note_hit(e)


## The hole under a building that falls, in VFX's own numbers so the house, its pieces and its dust keep time: x how far the ground lies under the floor it stood on, y the deeper side. World's floorY, where the
## event or the building has one, is the floor it is drawn falling from too; without it that is the one it was last drawn standing on.
func _fall_hole(S: SimState, e, bi: int) -> Vector2:
	var b = S.buildings[bi]
	for src in [e, b]:
		var y = src.get("floorY")
		if y != null and not is_nan(float(y)):
			if bi < _floor_at.size():
				_floor_at[bi] = float(y)
			break
	return VfxCollapse.hole_under(S, float(e.x), b.z, float(e.w), VfxCollapse.floor_of(S, e, b))


## It falls into it: no wait for the ripple when its ground is gone, and its tiers go on down to the bottom, from the floor it is drawn on.
func _fall_into(S: SimState, e, bi: int, hole: Vector2, T: float) -> void:
	var b = S.buildings[bi]
	var deep: float = hole.x
	if _plain_foot(bi) and not is_nan(_floor_at[bi]):
		deep = VfxCollapse.hole_under(S, float(e.x), b.z, float(e.w), _floor_at[bi]).x
	_falls[bi] = [T + VfxCollapse.wait_of(float(e.delay), hole.x), -1.0]
	_coll_end(bi)
	_coll[bi] = [RenderCollapse.plan_of(e, hole), {}, T, float(e.x), deep]


## The buildings an event changed, for the sweep: the next refresh visits them wherever they stand. The sim's damage
## throws debris from the building's own x (WorldStructures.damageBuilding); its floors, falls, stages and lodges name
## the building; people who flee name theirs and the one they shelter in (WorldCollateral.kill).
func _touch(e) -> void:
	var t: String = String(e.type)
	if t == "debris":
		var near := PackedInt32Array()
		_along(float(e.x), 1.0, near)
		for bi in near:
			_touched[bi] = true
	elif t == "building_hit" or t == "floor_hit" or t == "floors_fall" or t == "lodge" or t == "building_stage" or t == "building_fall":
		if int(e.b) >= 0:
			_touched[int(e.b)] = true
	elif t == "evacuate":
		if int(e.b) >= 0:
			_touched[int(e.b)] = true
		if "dest" in e and int(e.dest) >= 0:
			_touched[int(e.dest)] = true


## Where one of this frame's events hit a building: a stage spreads from there, and a mark is on the side a held blow
## came from. A lodge says where the body is; a brunt or a shot through floors, the height and the side it came from;
## a stage change alone (a blast), the blast's x, at the building's foot. The best of them is kept until the next
## refresh.
func _note_hit(e) -> void:
	var bi: int = int(e.b)
	if bi < 0 or bi >= _parts.size():
		return
	var at: Array = _hit_at.get(bi, [NAN, NAN, 0, 0.0])
	var side: float = 0.0
	if (e.type == "building_hit" or e.type == "floor_hit") and absf(float(e.ux)) > 0.05:
		side = -1.0 if float(e.ux) > 0.0 else 1.0   # he came in by the side he was flying from
	if e.type == "lodge":
		at = [float(e.x), float(e.y), 3, at[3]]
	elif e.type == "building_stage":
		if int(at[2]) < 1:
			at = [float(e.cx), NAN, 1, at[3]]
	elif int(at[2]) < 2:
		at = [NAN, float(e.y), 2, at[3]]   # x: the edge of the side he came in by (_hit_place)
	if float(at[3]) == 0.0 and side != 0.0:
		at[3] = side
	_hit_at[bi] = at
	if e.type == "floor_hit" and side != 0.0 and (String(e.outcome) == "crack" or String(e.outcome) == "dent"):
		var sides: Dictionary = _hit_side.get(bi, {})
		for k in range(int(e.floor), int(e.floor) + WorldBrunt.HIT_FLOORS):
			sides[k] = side
		_hit_side[bi] = sides


## The roof sends among the ticks' building_hit events since the last refresh (World's roof.json on): a house hit by a body whose launch was
## aimed down into a roof (WorldBrunt.MARK_ROOF in his splashed). It breaks where he went in (_roof_hole; its stage spreads from there), and
## a house it brought down comes down with him (_falls, with his fall's start: from where he went in, at his speed down after the house took
## its share, World's houseKeep). His entry is the 6 bits World throws from it; a seek or a late join, which saw no event, takes the roof's middle.
func _roof_resolve(S: SimState) -> void:
	for r in _roof_ev:
		var bi: int = int(r[0])
		var k: int = int(r[1])
		if bi < 0 or bi >= S.buildings.size() or k < 0 or k >= S.fighters.size():
			continue
		var b = S.buildings[bi]
		var f = S.fighters[k]
		if not WorldBrunt.isHouse(b) or not f.splashed.has(WorldBrunt.MARK_ROOF):
			continue
		var ex: float = float(r[3]) if not is_nan(float(r[3])) else b.x
		_roof_at[bi] = [ex, float(r[2]), float(S.tick)]
		roof_in[k] = [float(r[2]), float(f.launchN), bi]
		_touched[bi] = true
		if _hit_at.has(bi):
			_hit_at[bi][0] = ex
		if not b.alive and not _falls.has(bi):
			_falls[bi] = [float(r[7]), -1.0, maxf(0.0, -float(r[5]) * float(r[4]) * float(r[6])), float(r[2])]
	_roof_ev.clear()


## A roof send's hole in house bi for building.gdshader (row 6, flag 16): x from its shell's middle, y over its base, the radius, the tick it
## opened. It is in the roof's top over where he went in (World's arcs mostly come in by the top of the near wall, at the house's middle
## depth, which the camera does not see), kept inside the house's width. Empty while the roof send is off, and on any house it has not holed
## or is not bringing down.
func _roof_hole(S: SimState, bi: int, b, h: float, stage: int) -> Array:
	if not WorldBrunt.roofOn() or not WorldBrunt.isHouse(b):
		return []
	var falling: bool = _falls.has(bi) and (_falls[bi] as Array).size() > 2
	if not falling and not (b.alive and WorldBrunt.holed(b)):
		return []
	var base: float = WorldStructures.baseY(S, b)
	var at: Array = _roof_at.get(bi, [b.x, base + h, -1.0e9])
	var ps: Array = _parts[bi]
	var r: float = minf(RenderLook.ROOF_HOLE_R, RenderLook.ROOF_HOLE_W * b.w)
	var inner: float = maxf(0.5 * b.w - 0.6 * r, 0.0)
	var dx: float = clampf(SimWrap.sdx(b.x, float(at[0])), -inner, inner) - float(ps[RenderShapes.shell(ps)][RenderShapes.X])
	return [dx, _drawn_top(bi, b, h, stage), r, float(at[2])]


## The top of house bi's parts as drawn at standing height H (RenderShapes.span): its roof stands over the sim's height, which is the walls'.
func _drawn_top(bi: int, b, H: float, stage: int) -> float:
	var top: float = 0.0
	var ps: Array = _parts[bi]
	for j in range(ps.size()):
		var sp: Array = RenderShapes.span(ps[j], j == 0, H, b.h, stage, false)
		if not sp.is_empty():
			top = maxf(top, float(sp[1]))
	return top


## Where this frame's events hit building bi, for the shader: across from its shell's middle (inside its width) and up
## from its base (the foot when the event had no height).
func _hit_place(S: SimState, bi: int, b) -> Vector2:
	var at: Array = _hit_at[bi]
	var x: float = float(at[0])
	if is_nan(x):
		x = b.x + float(at[3]) * 0.5 * b.w
	var ps: Array = _parts[bi]
	var dx: float = clampf(SimWrap.sdx(b.x, x), -0.5 * b.w, 0.5 * b.w) - float(ps[RenderShapes.shell(ps)][RenderShapes.X])
	var y: float = float(at[1])
	if is_nan(y):
		# A blast: the height of its crater (the nearest of this frame's along x), which is in the picture; the
		# building's own foot may be at the bottom of the bowl.
		var best: float = 400.0
		for bl in _blasts:
			var d: float = absf(SimWrap.sdx(float(bl[0]), x))
			if d < best:
				best = d
				y = float(bl[1])
	return Vector2(dx, 0.0 if is_nan(y) else clampf(y - WorldStructures.baseY(S, b), 0.0, WorldStructures.curH(b)))


## Building b's marks from its floors' damage (a held blow adds to World's fdmg; a floor that breaks is cleared and its
## damage forgotten): each run of standing floors that have taken damage from one side is a mark, [its first floor, its
## floors, the share of its strength the worst of them has taken, the side, the share before this hit, the tick it
## grows from, sharing]; the heaviest RenderLook.MARK_RUNS are kept. A mark that is new or heavier than the one written
## grows from the corner at the spread's pace when an event of this frame hit the building; with no event (a seek, a
## late join) it is whole at once, and its side, which only the event knew, is the building's own choice.
func _marks_of(S: SimState, bi: int, b) -> Array:
	var out: Array = []
	var F: int = int(b.floors)
	if not b.alive or F < WorldBrunt.FLOORS_MIN or b.fdmg.size() < F:
		return out
	var sides: Dictionary = _hit_side.get(bi, {})
	var k: int = 0
	while k < F:
		if b.fdmg[k] <= 0.0 or not WorldBrunt.isStanding(b, k):
			k += 1
			continue
		var side: float = float(sides.get(k, 0.0))
		var f0: int = k
		var q: float = 0.0
		while k < F and b.fdmg[k] > 0.0 and WorldBrunt.isStanding(b, k) and float(sides.get(k, 0.0)) == side:
			q = maxf(q, b.fdmg[k] / maxf(WorldBrunt.floorStr(b, k), 0.001))
			k += 1
		if side == 0.0:
			side = -1.0 if (bi * 7 + f0 * 3) % 2 == 0 else 1.0
		out.append([f0, k - f0, clampf(q, 0.0, 1.0), side, 0.0, -1.0e6, 1])
	out.sort_custom(func(a, c): return a[2] > c[2] or (a[2] == c[2] and a[0] < c[0]))
	if out.size() > RenderLook.MARK_RUNS:
		out.resize(RenderLook.MARK_RUNS)
	var live: bool = RenderLook.SPREAD_ON and _hit_at.has(bi)
	var grew: bool = false
	for run in out:
		var prev: Array = []
		for o in _marks.get(bi, []):
			if int(o[0]) < int(run[0]) + int(run[1]) and int(run[0]) < int(o[0]) + int(o[1]) and float(o[3]) == float(run[3]) and (prev.is_empty() or float(o[2]) > float(prev[2])):
				prev = o
		if not prev.is_empty() and float(prev[2]) >= float(run[2]) and int(prev[0]) == int(run[0]) and int(prev[1]) == int(run[1]):
			run[4] = prev[4]
			run[5] = prev[5]
			run[6] = prev[6]
		elif live:
			run[4] = float(prev[2]) if not prev.is_empty() else 0.0
			run[5] = float(S.tick)
			run[6] = _share_n
			grew = true
	if grew:
		_busy[bi] = maxf(float(_busy.get(bi, 0.0)), float(S.tick) + _spread_ticks())
	return out


## How far a top has come down `ticks` after it started (RenderLook.DROP_SPEED, reached over DROP_RAMP ticks; the
## slower pace with reduced flashing).
static func dropped(ticks: float, calm: bool) -> float:
	var r: float = float(RenderLook.DROP_RAMP)
	var k: float = maxf(ticks, 0.0)
	return RenderLook.DROP_SPEED * (RenderLook.SPREAD_CALM if calm else 1.0) * SimConst.DT * (k * k / (2.0 * r) if k <= r else k - 0.5 * r)


## The ticks a spread is given: RenderLook.SPREAD_TICKS, as many more at the slower pace of reduced flashing.
func _spread_ticks() -> float:
	return float(RenderLook.SPREAD_TICKS) / (RenderLook.SPREAD_CALM if _calm else 1.0)


## Every spread and every growing mark is over: each building as it stands, at once (the sim's tick went back).
func _settle(S: SimState) -> void:
	_roof_at.clear()   # the holes as the sim stands after the seek: a holed house's at its roof's middle (_roof_hole)
	roof_in.clear()
	var all: Dictionary = {}
	for bi in _busy:
		all[bi] = true
	for bi in _marks:
		all[bi] = true
	for bi in _blowing:
		all[bi] = true
	_blowing.clear()
	_hit_last.clear()
	_busy.clear()
	_spread.clear()
	_hit_at.clear()
	for bi in _drops.keys():
		_bld_seen[bi] = [-1.0, _bld_seen[bi][1], _bld_seen[bi][2], -1.0, _bld_seen[bi][4]]   # placed again at its own height
	_drops.clear()
	for bi in all:
		for run in _marks.get(bi, []):
			run[4] = 0.0
			run[5] = -1.0e6
		var b = S.buildings[bi]
		if b.alive and not _falls.has(bi):
			_write_windows(S, bi, b)


## Survivors standing near this frame's blows are startled for STARTLE_S; the calm ones go back to idle. A startled
## figure that starts running takes the flight's colours, and gets idle white again only if it is still home.
func _startle(S: SimState) -> void:
	var R: float = RenderLook.STARTLE_R
	var seen: Dictionary = {}
	if _blast_wait and not _blows.is_empty():
		return   # the next frame startles for both
	if RenderLook.STARTLE_ONCE:
		_startle_once(S, R)
		_blows.clear()   # the same as below, each figure looked at once
	for bx in _blows:
		var key: int = int(floor(SimWrap.wrap(bx) / (R * 0.5)))   # a beam's scorch comes in runs of nearby blows
		if seen.has(key):
			continue
		seen[key] = true
		var cand := PackedInt32Array()
		if _xs.size() == S.buildings.size():
			_near_x(S, bx, R + _wmax + RenderLook.CROWD_SPREAD, cand)   # the buildings near the blow: the set the test below keeps, and a few more
		else:
			cand = PackedInt32Array(range(S.buildings.size()))
		for bi in cand:
			if _shown[bi] <= 0:
				continue
			var b = S.buildings[bi]
			if absf(SimWrap.sdx(bx, b.x)) > R + b.w + RenderLook.CROWD_SPREAD:
				continue
			for j in range(_shown[bi]):
				var ci: int = _crowd_first[bi] + j
				if absf(SimWrap.sdx(bx, _crowd_x[ci])) < R and not flight.running(ci):
					if not _startled.has(ci):
						_crowd.set_instance_color(ci, Color(0.0, 1.0, 1.0, 1.0))
					_startled[ci] = S.T + RenderLook.STARTLE_S
					_calm_at = minf(_calm_at, S.T + RenderLook.STARTLE_S)
	_blows.clear()
	if S.T < _calm_at:
		return
	var calm: Array = []
	_calm_at = INF
	for ci in _startled:
		if S.T >= _startled[ci]:
			calm.append(ci)
		else:
			_calm_at = minf(_calm_at, _startled[ci])
	for ci in calm:
		_startled.erase(ci)
		if not flight.running(ci):
			_crowd.set_instance_color(ci, Color.WHITE)


## _startle's blows, each building and each of its figures looked at once (RenderLook.STARTLE_ONCE): a blow a key as there, the
## buildings with people at home that each reaches, then each figure against the blows that reach its building until one is
## within R. The same figures are startled with the same time. Few buildings have anybody at home, and finding every building
## near each of a blast's 18 blows by its place took nine tenths of the pass (docs/rendering/beam-frames.md).
func _startle_once(S: SimState, R: float) -> void:
	if _blows.is_empty() or _homes.is_empty():
		return
	var far: float = R + _wmax + RenderLook.CROWD_SPREAD
	var W: float = SimConst.W
	var seen: Dictionary = {}
	var at := PackedFloat64Array()   # the blows' places in order along the planet, one near the seam on both sides of it
	var by: Dictionary = {}          # ... and each one's own x
	for bx in _blows:
		var x: float = SimWrap.wrap(bx)
		var key: int = int(floor(x / (R * 0.5)))
		if seen.has(key):
			continue
		seen[key] = true
		for w in [x, x + W, x - W]:
			if w > -far and w < W + far:
				at.append(w)
				by[w] = bx
	at.sort()
	var until: float = S.T + RenderLook.STARTLE_S
	for bi in _homes:
		var b = S.buildings[bi]
		var x: float = SimWrap.wrap(b.x)
		var i: int = at.bsearch(x - far)
		var bl: Array = []
		while i < at.size() and at[i] <= x + far:
			var bx: float = by[at[i]]
			if absf(SimWrap.sdx(bx, b.x)) <= R + b.w + RenderLook.CROWD_SPREAD:
				bl.append(bx)
			i += 1
		if bl.is_empty():
			continue
		for j in range(_shown[bi]):
			var ci: int = _crowd_first[bi] + j
			var cx: float = _crowd_x[ci]
			for bx in bl:
				if absf(SimWrap.sdx(bx, cx)) < R:
					if not flight.running(ci):
						if not _startled.has(ci):
							_crowd.set_instance_color(ci, Color(0.0, 1.0, 1.0, 1.0))
						_startled[ci] = until
						_calm_at = minf(_calm_at, until)
					break


## Crowd legibility for this frame: boost scales each figure about its feet; outline is the shell width in units.
## Camera's near-clip rule for the crowd (RenderLook.NEAR_CLIP): on in a match with depth on, when the camera may stand
## in a street. Sent only when it changes.
func set_crowd_near(on: bool) -> void:
	if on == _crowd_near or _crowd_mat == null:
		return
	_crowd_near = on
	for m in [_crowd_mat] + _crowd_mats:
		m.set_shader_parameter("crowd_near", RenderLook.NEAR_CLIP if on else Vector2.ZERO)


func set_crowd_view(boost: float, outline: float) -> void:
	for m in [_crowd_mat] + _crowd_mats:
		m.set_shader_parameter("boost", boost)
		m.set_shader_parameter("outline", outline)


## The copy nodes, left to right (for tools and tests).
func copies() -> Array:
	return _copies


## The ground meshes: the near tier's chunks first (they hold the fighter-plane row), then the middle chunks and the
## far tier.
func terrain_meshes() -> Array:
	return _terrain_meshes


## How many of terrain_meshes() are finest-run chunks (the ones holding the fighter-plane row).
func near_chunks() -> int:
	return ceili(float(SimConst.NC) / float(RenderLook.CHUNK_COLS))   # the last may be partial on an arena that is not a multiple


## Props: buildings, roofs, trees and civilians whose state changed, or whose ground did (they stand on the ground as
## drawn at their own depth, so a bowl in depth does not leave them floating).
func refresh(S: SimState, force: bool) -> void:
	var rb: Array = _refresh_begin(S, force)
	var dirty: PackedByteArray = rb[0]
	var dchg: bool = rb[1]
	var all: bool = rb[2]
	var n: int = rb[3]
	var back: bool = rb[4]
	if all and not force and not back and pane_sweep and not _see_all and not _span.is_empty():
		# Every building wanted (a first sweep of them, or one asked for) with the view known: what it can show now,
		# the rest put off and visited over the next frames, as a pane comes to them or as the budget allows.
		var list: PackedInt32Array = _visit_list(S, dirty, dchg)
		swept = n
		for bi in range(n):
			if _visit_at[bi] != _frame:
				_defer(S, bi, dirty, dchg)
		_visit_budgeted(S, list, dirty, dchg)
	elif all:
		_all_at = _frame
		swept = n
		_later.clear()
		_moved_owed.clear()
		for bi in range(n):
			_visit(S, bi, dirty, dchg, force)
	else:
		# The sweep by view: what this pane can show, what this frame touched, and a slice of the rest. A second pane's
		# view is swept when it draws (see_more).
		var list: PackedInt32Array = _visit_list(S, dirty, dchg)
		swept = list.size()
		_visit_budgeted(S, list, dirty, dchg)
	_refresh_end(S, dchg)


## refresh's beginning (the stepped build runs it once, then its visits in slices, then its end): what the branches read.
func _refresh_begin(S: SimState, force: bool) -> Array:
	if not _roof_ev.is_empty():
		_roof_resolve(S)
	var dirty: PackedByteArray = ground.dirty
	var dchg: bool = force or ground.any_dirty
	_grow.clear()
	var back: bool = int(S.tick) < _last_tick
	if back:
		_settle(S)
	_last_tick = int(S.tick)
	_share_n = 1
	_frame += 1
	var n: int = S.buildings.size()
	var all: bool = force or back or not pane_sweep or _unseen or _see_all or _span.is_empty() or _visit_at.size() != n
	if force or _visit_at.size() != n:
		_sweep_index(S)
	all = all or _xs.size() != n
	if RenderCollapse.footing and tile_field != null and tile_field.field_world and _over.size() == n:
		_dug_under(S)
	deferred = 0
	_blast_wait = blast_wait and ground.dug_now and not _blast_wait   # never two running, so a run of craters can't starve them
	_moved_left = 0 if _blast_wait else RenderLook.VIEW_MOVED_N
	return [dirty, dchg, all, n, back]


## refresh's end: what follows the visits (the stepped build runs it after its last slice).
func _refresh_end(S: SimState, dchg: bool) -> void:
	_span = PackedFloat64Array()
	_cap = []
	_see_all = false
	_unseen = false
	_touched.clear()
	_grow_pass(S)
	trees.update(S)   # the fellable trees' states (tree_view.gd); the shader reads the ground under each foot
	props.update(S)   # a prop a launch broke is gone this frame (prop_view.gd)
	# A wave is over: what it has not reached changes now. A second wave inside it goes on alone; with none, the
	# building is as it stands, its marks whole.
	if not _busy.is_empty():
		for bi in _busy.keys():
			var done: bool = false
			if _spread.has(bi) and float(S.tick) >= float(_spread[bi][2]) + _spread_ticks():
				if (_spread[bi] as Array).size() > 5:
					_spread[bi] = (_spread[bi] as Array).slice(5)
				else:
					_spread.erase(bi)
				done = true
			if _blowing.has(bi) and float(S.tick) >= float(_blowing[bi][3]) + _spread_ticks():
				_blowing.erase(bi)
				done = true
			if float(S.tick) >= float(_busy[bi]):
				_busy.erase(bi)
				_spread.erase(bi)
				_blowing.erase(bi)
				for run in _marks.get(bi, []):
					run[4] = 0.0
					run[5] = -1.0e6
				done = true
			if done and S.buildings[bi].alive and not _falls.has(bi):
				_write_windows(S, bi, S.buildings[bi])
	for bi in _hit_at:
		var hp: Vector2 = _hit_place(S, bi, S.buildings[bi])
		_hit_last[bi] = [hp.x, hp.y, float(S.tick)]
	_hit_at.clear()
	_blasts.clear()
	_upload_cuts()
	if dchg:
		ground.dirty.fill(0)
		ground.any_dirty = false


## One building in the sweep, brought to the sim's state: its look when anything it is drawn from changed, its figures
## at home when its people did (refresh, see_more).
func _visit(S: SimState, bi: int, dirty: PackedByteArray, dchg: bool, force: bool) -> void:
	_visit_at[bi] = _frame
	_owed.erase(bi)
	_later.erase(bi)
	var b: SimState.Building = S.buildings[bi]
	var seen: Array = _bld_seen[bi]
	var moved: bool = (dchg and (force or _foot_dirty(dirty, b))) or _moved_owed.has(bi)
	_moved_owed.erase(bi)
	var due: bool = _over_due.erase(bi)   # something dug under it for the first time: its earth is drawn from this frame
	# The figures at home: the people it has, as many as it has figures. Fewer go now (they run or are gone, and the
	# runners may head for a building the sweep has passed); more wait for the second pass (_grow_pass).
	var have: int = clampi(int(b.popAlive), 0, _crowd_first[bi + 1] - _crowd_first[bi])
	var show: int = have if _shown[bi] < 0 else mini(have, _shown[bi])
	if have > show:
		_grow.append(bi)
	# A building as it was last set: standing or fallen as before, the same floors and (standing) the same hit points,
	# not sinking, its ground unchanged. Its height is what it was (WorldStructures.curH reads only these and what was
	# fixed at generation), so it is not set again; only its people can have changed. Most buildings, most frames.
	if view_fast and not moved and not due and b.alive == seen[1] and b.fmask == seen[2] and (not b.alive or b.hp == seen[3]) and not _falls.has(bi) and not _drops.has(bi):
		if show != _shown[bi]:
			_set_crowd(S, bi, b, show)
		return
	var h: float = WorldStructures.curH(b)
	if b.alive != seen[1] and not b.alive and seen[1] == true:
		# Levelled: an implode sinks from the height it last stood at (a folded one from its distance to the blast).
		if _falls.has(bi):
			_falls[bi][1] = seen[0]
		elif not _fold.is_empty() and absf(float(_fold[1]) - S.T) < 0.5:
			var delay: float = clampf(absf(SimWrap.sdx(float(_fold[0]), b.x)) / WorldStructures.IMPLODE_SPEED, 0.0, WorldStructures.IMPLODE_MAX_DELAY)
			_falls[bi] = [float(_fold[1]) + delay, seen[0]]
			if RenderCollapse.on and VfxCollapse.into_hole_on():   # past the sim's cap of fall events a tick: it falls like the rest, planned from the building itself (as VFX's _folded does)
				var fe: Dictionary = {"x": b.x, "w": b.w, "depth": b.h, "delay": delay, "cx": float(_fold[0])}
				_fall_into(S, fe, bi, _fall_hole(S, fe, bi), float(_fold[1]))
				_falls[bi][1] = seen[0]
	var footed: bool = force or due
	if moved or force:
		var fo: Vector2 = _footing(S, b, bi, RenderLook.TILE_FOOT_KEEP and not force)
		footed = footed or fo != _foot[bi]
		_foot[bi] = fo
	# A fallen building is set once, when it falls (and while it sinks): its height is not compared, so the fallen
	# ones cost nothing a frame. A standing one is set again when its height, floors or hit points change (a cut
	# tower's stage moves with its hit points alone), or its footing: ground that changed beside it, and not under it,
	# leaves it as it stands (a blow's dirty columns reach every building near it).
	if footed or (b.alive and (h != seen[0] or b.hp != seen[3])) or b.alive != seen[1] or b.fmask != seen[2] or _falls.has(bi) or _drops.has(bi):
		var st: int = _set_building(S, bi, b, h)
		_bld_seen[bi] = [h if b.alive else seen[0], b.alive, b.fmask, b.hp, st]
	# Its figures stand on the ground as drawn: on the tile ground the tiles', which no blow changes.
	if show != _shown[bi] or (moved and (force or not _crowd_still(bi))):
		_set_crowd(S, bi, b, show)


## The visits of a frame: the ones that cannot wait (_view_at: what this pane can show, and what the sim changed or set
## going) whole; the rest (off the screen: the slice, and ground that changed beyond the view) while
## RenderLook.VISIT_SPARE_US lasts, the ones put off longest first. What is left waits for a later frame (_later), and a
## pane that can show one visits it first (see_more): a building off the screen can lag a few frames, never one in view
## that anything changed. One in view whose ground alone changed (a blast's dirty columns reach a whole stand of them) is
## stood on it RenderLook.VIEW_MOVED_N a frame, the rest a frame or a few later.
func _visit_budgeted(S: SimState, list: PackedInt32Array, dirty: PackedByteArray, dchg: bool) -> void:
	var rest := PackedInt32Array()
	var put_off: bool = false   # this frame's in-view share for ground-only buildings ran out (a blast's frame)
	for bi in list:
		if _view_at[bi] == _frame:
			if RenderLook.VIEW_MOVED_N > 0 and _moved_only(S, bi, dirty, dchg):
				if _moved_left <= 0:
					_defer(S, bi, dirty, dchg)
					put_off = true
					continue
				_moved_left -= 1
			_visit(S, bi, dirty, dchg, false)
		else:
			rest.append(bi)
	# A frame that put in-view buildings off has no time for the ones off the screen either: they wait one frame (never two
	# running, so a long change of the ground can't starve them). Off the screen, so the picture is the same.
	if RenderLook.OFFSCREEN_YIELD and put_off and not _yielded:
		_yielded = true
		for bi in rest:
			_defer(S, bi, dirty, dchg)
		return
	_yielded = false
	var t0: int = RenderTileField.clock_us()   # a capture's visits by the work clock (RenderTileField.steady_fill)
	if not _later.is_empty():
		for bi in _later.keys():   # oldest first; a visit takes it out
			if RenderTileField.clock_us() - t0 > RenderLook.VISIT_SPARE_US:
				break
			if _visit_at[bi] != _frame:
				_visit(S, int(bi), dirty, dchg, false)
				RenderTileField.spend(RenderLook.VISIT_STEADY_US)
	for k in range(rest.size()):
		if RenderTileField.clock_us() - t0 > RenderLook.VISIT_SPARE_US:
			for q in range(k, rest.size()):
				_defer(S, rest[q], dirty, dchg)
			return
		_visit(S, rest[k], dirty, dchg, false)
		RenderTileField.spend(RenderLook.VISIT_STEADY_US)


## Whether building bi's visit would only stand it on ground that changed (RenderLook.VIEW_MOVED_N): its ground is dirty, and it is as
## last set (standing or fallen, floors, hit points, not sinking or dropping) with its people as shown (_visit's own test, less the ground).
func _moved_only(S: SimState, bi: int, dirty: PackedByteArray, dchg: bool) -> bool:
	if not view_fast or _falls.has(bi) or _drops.has(bi) or _over_due.has(bi):
		return false
	var b: SimState.Building = S.buildings[bi]
	var seen: Array = _bld_seen[bi]
	if b.alive != seen[1] or b.fmask != seen[2] or (b.alive and b.hp != seen[3]):
		return false
	if not ((dchg and _foot_dirty(dirty, b)) or _moved_owed.has(bi)):
		return false
	var have: int = clampi(int(b.popAlive), 0, _crowd_first[bi + 1] - _crowd_first[bi])
	return _shown[bi] >= 0 and have == _shown[bi]


## A visit put off: the building waits in _later (a pane that can show it visits it at once: its frame stamp is not this
## frame's), and keeps that its ground changed this frame.
func _defer(S: SimState, bi: int, dirty: PackedByteArray, dchg: bool) -> void:
	_later[bi] = true
	_visit_at[bi] = -1
	deferred += 1
	if dchg and not _moved_owed.has(bi) and _foot_dirty(dirty, S.buildings[bi]):
		_moved_owed[bi] = true


## People sheltering in a building (World's RELOCATE) are shown there as their runners arrive: one figure for each
## arrival (CrowdFlight.arrived), and all it is owed once no one is on the way. A figure that is still running (it
## left this building a moment ago) is not put back until its run is over. A building still owed figures is visited
## again next frame wherever it stands (_owed), as the whole sweep would.
func _grow_pass(S: SimState) -> void:
	for bi in _grow:
		var b = S.buildings[bi]
		var have: int = clampi(int(b.popAlive), 0, _crowd_first[bi + 1] - _crowd_first[bi])
		var want: int = have - _shown[bi]
		if flight.incoming[bi] > 0:
			want = mini(want, flight.arrived[bi])
		var add: int = 0
		while add < want and not flight.running(_crowd_first[bi] + _shown[bi] + add):
			add += 1
		if add > 0:
			flight.arrived[bi] = maxi(0, flight.arrived[bi] - add)
			_set_crowd(S, bi, b, _shown[bi] + add)
		if have > _shown[bi]:
			_owed[bi] = true


## The cut floors' and the windows' textures, uploaded once a frame when the sweep changed them.
func _upload_cuts() -> void:
	for ct in [_cut, _cut0, _win, _win0]:
		if ct[2]:
			(ct[1] as ImageTexture).update(ct[0])
			ct[2] = false


## The sweep's index (on a build, or when the sim's buildings are not the ones it was made for): the buildings in order
## along the planet; how far any of them reaches from its x (its parts as it stands whole, its figures' spots, and
## SWEEP_PAD for a figure's own size at the crowd's largest boost); and the depths its parts and figures stand at.
func _sweep_index(S: SimState) -> void:
	var n: int = S.buildings.size()
	_visit_at.resize(n)
	_visit_at.fill(-1)
	_view_at.resize(n)
	_view_at.fill(-1)
	_slice_at = 0
	_owed.clear()
	_later.clear()
	_moved_owed.clear()
	_touched.clear()
	_zone_last = []
	if _parts.size() != n or _crowd_first.size() != n + 1:
		_xs = PackedFloat64Array()
		_xs_i = PackedInt32Array()
		return
	var xs := PackedFloat64Array()
	xs.resize(n)
	for bi in range(n):
		xs[bi] = SimWrap.wrap(S.buildings[bi].x)
	var order: Array = range(n)
	order.sort_custom(func(a, c): return xs[a] < xs[c] or (xs[a] == xs[c] and a < c))
	_xs_i = PackedInt32Array(order)
	_xs.resize(n)
	var reach: float = 0.0
	var wmax: float = 0.0
	var zlo: float = INF
	var zhi: float = -INF
	for j in range(n):
		var bi: int = _xs_i[j]
		_xs[j] = xs[bi]
		var b: SimState.Building = S.buildings[bi]
		var zc: float = _depth(b).x
		wmax = maxf(wmax, b.w)
		for p in _parts[bi]:
			reach = maxf(reach, absf(float(p[RenderShapes.X])) + 0.5 * float(p[RenderShapes.W]))
			zlo = minf(zlo, zc + float(p[RenderShapes.Z]) - 0.5 * float(p[RenderShapes.D]))
			zhi = maxf(zhi, zc + float(p[RenderShapes.Z]) + 0.5 * float(p[RenderShapes.D]))
		for ci in range(_crowd_first[bi], _crowd_first[bi + 1]):
			reach = maxf(reach, absf(SimWrap.sdx(b.x, _crowd_x[ci])))
			zlo = minf(zlo, _crowd_z[ci])
			zhi = maxf(zhi, _crowd_z[ci])
	_reach = reach + RenderLook.SWEEP_PAD
	_wmax = wmax
	_zspan = Vector2(zlo - RenderLook.SWEEP_PAD, zhi + RenderLook.SWEEP_PAD) if n > 0 else Vector2.ZERO


## This frame's buildings to visit, in index order as the whole sweep goes, each once: those within the view (a
## building's parts and figures reach _reach from its x), those this frame's events touched (_touched), those a hit,
## a sink or a drop is under way on, those owed figures, the district flight's while it runs (its buildings and its
## shelter, this frame's and the last's: WorldCollateral.tick moves their people every tick, without an event for
## each), those on ground that changed, and SWEEP_SLICE of the rest in turn.
func _visit_list(S: SimState, dirty: PackedByteArray, dchg: bool) -> PackedInt32Array:
	var c := PackedInt32Array()
	if ctl_slice_only:
		_span = PackedFloat64Array([0.0, -1.0])
		_touched.clear()
		_hit_at.clear()
		dchg = false
	if not _cap.is_empty():
		_in_cap(_cap, c)
	elif _span.size() == 2 and _span[1] >= 0.0:
		_along_span(_span[0], _span[1], c)
	for d in [_touched, _hit_at, _falls, _drops, _owed]:
		for bi in d:
			c.append(int(bi))
	var zone: Array = []
	var w: SimState.World = S.world
	if w.heavyX >= 0.0 and S.T - w.heavyT <= WorldCollateral.EVAC_ACTIVE_S and not ctl_slice_only:
		zone = [w.heavyX, WorldCollateral.shelter(S, w.heavyX, 1.0)]
	for z in [zone, _zone_last]:
		if not z.is_empty():
			_near_x(S, float(z[0]), WorldCollateral.EVAC_R + 0.5 * _wmax, c)   # the poses as the sim has them: on a field world _along's index doesn't follow a swing
			if int(z[1]) >= 0:
				c.append(int(z[1]))
	_zone_last = zone
	# What this pane can show, and what the sim changed or set going this frame (a touch, a hit, a fall, a drop, people
	# on their way, the evacuation's zone), is visited whole, every frame: runs and falls start when their visit comes,
	# and would start late. Only changed ground and the slice can wait (_visit_budgeted).
	var n0: int = S.buildings.size()
	if _view_at.size() != n0:
		_view_at.resize(n0)
		_view_at.fill(-1)
	for bi in c:
		if bi >= 0 and bi < n0:
			_view_at[bi] = _frame
	if dchg:
		_dirty_feet(dirty, c)
	var n: int = S.buildings.size()
	var k: int = mini(RenderLook.SWEEP_SLICE, n)
	for j in range(k):
		c.append((_slice_at + j) % n)
	_slice_at = (_slice_at + k) % n if n > 0 else 0
	var out := PackedInt32Array()
	for bi in c:
		if bi >= 0 and bi < n and _visit_at[bi] != _frame:
			_visit_at[bi] = _frame
			out.append(bi)
	out.sort()
	return out


## The buildings that may stand on ground that changed this frame: along each run of dirty columns, as far as the
## widest building's half and two columns (the exact test is _foot_dirty's, in the visit).
func _dirty_feet(dirty: PackedByteArray, out: PackedInt32Array) -> void:
	var nc: int = dirty.size()
	var col: float = SimConst.COL
	for c0 in range(0, nc, 64):
		var c1: int = mini(c0 + 64, nc)
		var part: PackedByteArray = dirty.slice(c0, c1)
		var first: int = part.find(1)
		if first < 0:
			continue
		var last: int = part.rfind(1)
		var x0: float = float(c0 + first) * col
		var x1: float = float(c0 + last + 1) * col
		_along(0.5 * (x0 + x1), 0.5 * (x1 - x0) + 0.5 * _wmax + 2.0 * col, out)


## The buildings whose x, as the sim has it now, lies within r of x, round the planet. On most worlds that is the sweep's
## index (_along). On a field world a building's x is the swing's pose (S.bX), which the index does not follow: there the
## poses are sorted again when they have changed (a copy, sorted natively), and each one in range is found by its own x.
func _near_x(S: SimState, x: float, r: float, out: PackedInt32Array) -> void:
	var px: PackedFloat64Array = S.bX
	if px.size() != _xs.size():
		_along(x, r, out)
		return
	if px != _bx_seen:
		_bx_seen = px.duplicate()
		_bx_sorted = px.duplicate()
		_bx_sorted.sort()
	var W: float = SimConst.W
	if 2.0 * r >= W:
		out.append_array(PackedInt32Array(range(px.size())))
		return
	var a: float = SimWrap.wrap(x - r)
	_poses_in(px, a, minf(a + 2.0 * r, W), out)
	if a + 2.0 * r > W:
		_poses_in(px, 0.0, a + 2.0 * r - W, out)


func _poses_in(px: PackedFloat64Array, a: float, b: float, out: PackedInt32Array) -> void:
	var i: int = _bx_sorted.bsearch(a)
	var last: float = NAN
	while i < _bx_sorted.size() and _bx_sorted[i] <= b:
		var v: float = _bx_sorted[i]
		i += 1
		if v == last:
			continue   # two buildings at one x: both were found the first time
		last = v
		var at: int = px.find(v)
		while at >= 0:
			out.append(at)
			at = px.find(v, at + 1)


## The buildings whose x lies within r of x, round the planet (the sweep's index).
func _along(x: float, r: float, out: PackedInt32Array) -> void:
	_along_x(x - r, 2.0 * r, out)


## The buildings that can draw within [x0, x0 + len] of the planet: those whose x is within _reach of it.
func _along_span(x0: float, len: float, out: PackedInt32Array) -> void:
	_along_x(x0 - _reach, len + 2.0 * _reach, out)


## The buildings whose x lies in [x0, x0 + len], round the planet.
func _along_x(x0: float, len: float, out: PackedInt32Array) -> void:
	if _xs.is_empty():
		return
	var W: float = SimConst.W
	if len >= W:
		out.append_array(_xs_i)
		return
	var a: float = SimWrap.wrap(x0)
	_index_range(a, minf(a + len, W), out)
	if a + len > W:
		_index_range(0.0, a + len - W, out)


func _index_range(a: float, b: float, out: PackedInt32Array) -> void:
	var i: int = _xs.bsearch(a)
	while i < _xs.size() and _xs[i] <= b:
		out.append(_xs_i[i])
		i += 1


## The tile ground's table for the sweep: where each building is drawn (a swing moves b.x, not this), by level 1 tile.
func _bin_index(S: SimState) -> void:
	_bins = []
	_bin_r = 0.0
	_bin_field = tile_field
	var n: int = S.buildings.size()
	_dirs.resize(n)
	var by: Dictionary = {}
	for bi in range(n):
		var b: SimState.Building = S.buildings[bi]
		var d: Vector3 = tile_field.dir_at(b.g.x, b.g.z, S.frame0)
		_dirs[bi] = d
		var key: int = RenderTileField.key_at(d, 1)
		if not by.has(key):
			by[key] = PackedInt32Array()
		var ids: PackedInt32Array = by[key]
		ids.append(bi)
		by[key] = ids
	for key in by:
		var ids: PackedInt32Array = by[key]
		var c := Vector3.ZERO
		for bi in ids:
			c += _dirs[bi]
		c = c.normalized()
		var least: float = 1.0
		for bi in ids:
			least = minf(least, c.dot(_dirs[bi]))
		_bin_r = maxf(_bin_r, acos(clampf(least, -1.0, 1.0)))
		_bins.append([c, ids])


## Whether the sweep can go by the tile ground's view: the table, made here the first time for this ground and these buildings.
func cap_ready(S: SimState) -> bool:
	if tile_field == null or S.buildings.is_empty():
		return false
	if _bin_field != tile_field or _dirs.size() != S.buildings.size():
		_bin_index(S)
	return true


## The buildings a tile ground view can show: a tile's own test (RenderTileGround._walk), a building's reach for the
## tile's. Past it a building cannot draw a pixel; the slice and this frame's events still come to it.
func _in_cap(v: Array, out: PackedInt32Array) -> void:
	var pv: Vector3 = v[0]
	var hd: Vector3 = v[1]
	var sd: Vector3 = v[2]
	var cam_d: float = v[3]
	var tn: float = v[5]
	var r: float = tile_field.R
	var pad: float = _reach + RenderLook.SWEEP_TILE_PAD
	var far: float = float(v[4]) + pad
	var cut: float = cos(minf(far / r, PI))
	var bin_pad: float = pad + _bin_r * r
	var bin_cut: float = cos(minf(far / r + _bin_r, PI))
	for bin in _bins:
		var bc: Vector3 = bin[0]
		var ca: float = bc.dot(pv)
		if ca < bin_cut:
			continue
		var a: float = acos(clampf(ca, -1.0, 1.0))
		var k: float = a / maxf(sin(a), 1.0e-5) * r
		var depth: float = cam_d - bc.dot(sd) * k
		if depth < -bin_pad or absf(bc.dot(hd) * k) - bin_pad > (maxf(depth, 0.0) + bin_pad) * tn:
			continue
		for bi in bin[1]:
			var d: Vector3 = _dirs[bi]
			ca = d.dot(pv)
			if ca < cut:
				continue
			a = acos(clampf(ca, -1.0, 1.0))
			k = a / maxf(sin(a), 1.0e-5) * r
			depth = cam_d - d.dot(sd) * k
			if depth < -pad or absf(d.dot(hd) * k) - pad > (maxf(depth, 0.0) + pad) * tn:
				continue
			out.append(bi)


## A pane's view for the sweep on the tile ground, before its source's refresh this frame: RenderTileGround.view_cap's.
func see_cap(cap: Array) -> void:
	_cap = cap
	see(PackedFloat64Array([0.0, -1.0]))


## A pane's view for the sweep, before its source's refresh this frame (PaneWorld.render): view_span's answer.
func see(span: PackedFloat64Array) -> void:
	views = [span]
	if span.is_empty():
		_see_all = true
	else:
		_span = span


## A second pane's view (PaneWorld.render, after the first pane's refresh this frame): the buildings it can show that
## the refresh did not visit are visited now, before anything is drawn. [] (a view that cannot be placed) visits all.
func see_more(S: SimState, span: PackedFloat64Array, cap: Array = []) -> void:
	views.append(span)
	var n: int = S.buildings.size()
	if not pane_sweep or _all_at == _frame or _visit_at.size() != n:
		return   # this frame's refresh visited every building
	var c := PackedInt32Array()
	if not cap.is_empty():
		_in_cap(cap, c)
	elif span.is_empty():
		c = _xs_i
	elif span[1] >= 0.0:
		_along_span(span[0], span[1], c)
	var list := PackedInt32Array()
	for bi in c:
		if _visit_at[bi] != _frame:
			_visit_at[bi] = _frame
			list.append(bi)
	if list.is_empty():
		return
	list.sort()
	swept += list.size()
	_grow.clear()
	var runs: int = flight.started
	for bi in list:
		if RenderLook.VIEW_MOVED_N > 0 and _moved_only(S, bi, ground.dirty, false):
			if _moved_left <= 0:
				_visit_at[bi] = -1   # its ground alone changed and the frame's share is spent: it waits with the others (_moved_owed keeps why)
				_later[bi] = true
				continue
			_moved_left -= 1
		_visit(S, bi, ground.dirty, false, false)   # the refresh visited every building on ground that changed (or put it off: _moved_owed)
	_grow_pass(S)
	_upload_cuts()
	if flight.started != runs:
		flight.step(S, _crowd)   # runners that started here are placed with the others this frame


## The state changed without its events reaching consume (a restore and a re-run whose events were not drained here):
## the next refresh visits every building.
func unseen() -> void:
	_unseen = true


## Where a pane's camera can show the props: its frustum cut to the props' depths (_zspan), at any height, so a
## building or a figure that reaches no further than _reach from its x outside it cannot draw a pixel. [its start x on
## the planet (wrapped), its length]; a length under 0 when the frustum misses the props' depths; [] when it cannot be
## placed or reaches round the planet (everything is visited). node: the pane's own planet, whose copies stand at
## k * W - cam_x (so a point at x in its space is on the planet at cam_x + x).
func view_span(cam: Camera3D, cam_x: float, node: Node3D) -> PackedFloat64Array:
	if _xs.is_empty() or not cam.is_inside_tree() or not node.is_inside_tree():
		return PackedFloat64Array()
	var vs: Vector2 = cam.get_viewport().get_visible_rect().size
	var inv: Transform3D = node.global_transform.affine_inverse()
	var pts: Array = []   # the frustum's corners in the planet's space: the near face, then the far
	for d in [cam.near, cam.far]:
		for s in [Vector2.ZERO, Vector2(vs.x, 0.0), Vector2(vs.x, vs.y), Vector2(0.0, vs.y)]:
			pts.append(inv * cam.project_position(s, d))
	var lo: float = INF
	var hi: float = -INF
	for e in FRUSTUM_EDGES:
		var a: Vector3 = pts[e[0]]
		var b: Vector3 = pts[e[1]]
		# The part of the edge between the props' depths.
		var t0: float = 0.0
		var t1: float = 1.0
		var dz: float = b.z - a.z
		if absf(dz) < 1.0e-9:
			if a.z < _zspan.x or a.z > _zspan.y:
				continue
		else:
			var u0: float = (_zspan.x - a.z) / dz
			var u1: float = (_zspan.y - a.z) / dz
			t0 = maxf(t0, minf(u0, u1))
			t1 = minf(t1, maxf(u0, u1))
			if t0 > t1:
				continue
		for t in [t0, t1]:
			var x: float = lerpf(a.x, b.x, t)
			lo = minf(lo, x)
			hi = maxf(hi, x)
	if lo > hi:
		return PackedFloat64Array([SimWrap.wrap(cam_x), -1.0])
	if hi - lo + 2.0 * _reach >= SimConst.W:
		return PackedFloat64Array()
	return PackedFloat64Array([SimWrap.wrap(cam_x + lo), hi - lo])


static func _col(x: float) -> int:
	return int(floor(SimWrap.wrap(x) / SimConst.COL))


## In a swing: whether x is past the sim's pose reach of every body (it poses only the buildings near one).
static func _past_reach(S: SimState, x: float, reach: float) -> bool:
	for f in S.fighters:   # in the swing's tick that is every body (SimStage.swingTick)
		if absf(SimWrap.sdx(f.x, x)) <= reach:
			return false
	return true


## Whether the ground changed anywhere under a building's footprint (the columns WorldStructures.baseY reads).
static func _foot_dirty(dirty: PackedByteArray, b) -> bool:
	var nc: int = SimConst.NC
	var c0: int = int(floor((b.x - b.w * 0.5) / SimConst.COL))
	var c1: int = int(floor((b.x + b.w * 0.5) / SimConst.COL)) + 1
	for c in range(c0, c1 + 1):
		if dirty[posmod(c, nc)] == 1:
			return true
	return false


## Two footprints that overlap with their front walls on one line fight for the same depth: which of the two is drawn turns as the camera creeps, and the whole
## shared wall strobes (the town plan stands a building it found no room for on top of another: VFX, 2026-11-28, 14 flashes a second in the signature scene).
## The smaller one (by frontage, width times height) is drawn COPLANAR_BACK units behind the bigger one's front. A draw rule only: the sim's box stays where it is.
const COPLANAR_NEAR: float = 4.0      # fronts nearer than this fight (every wall of a row is on one line, so such a pair is usually exactly 0 apart)
const COPLANAR_BACK: float = 8.0      # ... and this is enough to tell apart at the farthest row and the widest zoom


func _find_back(S: SimState) -> void:
	_back = back_of(S, RenderTileGround.on)


## _find_back's rule as a function of the buildings alone (render/tools/back_check.gd holds the old sweep and checks this against it on
## real matches). The neighbours a building's walls can fight are found through bands of front depth: it is compared only with the
## buildings of its own band and the two beside it (a pair's fronts must be within COPLANAR_BACK * 3), from it along the line as far as
## the old sweep went (to its first building past the widest one's width, found by a binary search), in the sweep's order. The old
## sweep compared every building within the widest one's width, whatever its depth: on a Big planet's 6,954 buildings, one of them
## 6,932 units wide, 1.3 million comparisons, 0.9 s of the match's build (docs/rendering/big-planet-load-stall-2026-12-21.md). The
## same pairs, appended in the same order, so the result is the old one. Where the bands' reckoning can't hold (a building off the
## wrapped line, or a line under twice the widest building) it sweeps as it did.
static func back_of(S: SimState, tiles_on: bool) -> PackedFloat32Array:
	var n: int = S.buildings.size()
	var back := PackedFloat32Array()
	back.resize(n)
	var x := PackedFloat64Array()
	var front := PackedFloat64Array()
	x.resize(n)
	front.resize(n)
	var wmax: float = 0.0
	var on_line: bool = true
	for bi in range(n):
		var b = S.buildings[bi]
		var zd: Vector2 = _depth(b)
		x[bi] = float(b.g.x) if tiles_on else b.x   # where _set_building draws it
		front[bi] = (float(b.g.z) if tiles_on else zd.x) + 0.5 * zd.y
		wmax = maxf(wmax, b.w)
		on_line = on_line and x[bi] >= 0.0 and x[bi] < SimConst.W
	var by_x: Array = range(n)
	by_x.sort_custom(func(i, j): return x[i] < x[j] or (x[i] == x[j] and i < j))
	# Each building's neighbours whose walls overlap its own along the line by more than a unit.
	var near: Dictionary = {}
	if on_line and 2.0 * wmax < SimConst.W:
		_near_banded(S, x, front, wmax, by_x, near)
	else:
		for ii in range(n):
			_near_sweep(S, x, front, wmax, by_x, ii, near)
	# The biggest first; each one after it steps back from any bigger neighbour already placed on its line.
	var order: Array = near.keys()
	order.sort_custom(func(i, j):
		var a: float = S.buildings[i].w * S.buildings[i].h
		var c: float = S.buildings[j].w * S.buildings[j].h
		return a > c or (a == c and i < j))
	var placed: Dictionary = {}
	for i in order:
		var f: float = front[i]
		for _try in range(4):
			var moved: bool = false
			for j in near[i]:
				if placed.has(j) and absf(f - float(placed[j])) < COPLANAR_NEAR:
					f = float(placed[j]) - COPLANAR_BACK
					moved = true
			if not moved:
				break
		placed[i] = f
		back[i] = front[i] - f
	return back


## One pair's test, and its note in both buildings' lists.
static func _near_pair(S: SimState, x: PackedFloat64Array, front: PackedFloat64Array, i: int, j: int, near: Dictionary) -> void:
	var dx: float = absf(SimWrap.sdx(x[i], x[j]))
	if dx < 0.5 * (S.buildings[i].w + S.buildings[j].w) - 1.0 and absf(front[i] - front[j]) < COPLANAR_BACK * 3.0:
		if not near.has(i):
			near[i] = []
		if not near.has(j):
			near[j] = []
		near[i].append(j)
		near[j].append(i)


## The old sweep from the building at place ii of the line's order: along the line until one is past the widest building's width.
static func _near_sweep(S: SimState, x: PackedFloat64Array, front: PackedFloat64Array, wmax: float, by_x: Array, ii: int, near: Dictionary) -> void:
	var n: int = by_x.size()
	var i: int = by_x[ii]
	for k in range(1, n):
		var j: int = by_x[(ii + k) % n]
		if absf(SimWrap.sdx(x[i], x[j])) > wmax:
			break
		_near_pair(S, x, front, i, j, near)


## The sweep through bands of depth (back_of). On the wrapped line in its order the distance ahead only grows, so the old sweep from
## place ii ran over the `a` buildings within wmax ahead and stopped at the next, unless that one is within wmax behind (it then went
## all the way round, and so does this, by the old sweep).
static func _near_banded(S: SimState, x: PackedFloat64Array, front: PackedFloat64Array, wmax: float, by_x: Array, near: Dictionary) -> void:
	var n: int = by_x.size()
	var w: float = SimConst.W
	var bw: float = COPLANAR_BACK * 3.0
	var xs := PackedFloat64Array()
	xs.resize(n)
	var bands: Dictionary = {}   # a band of front depth: the places in the line's order of its buildings, ascending
	for r in range(n):
		var i: int = by_x[r]
		xs[r] = x[i]
		var bk: int = int(floor(front[i] / bw))
		if not bands.has(bk):
			bands[bk] = []
		bands[bk].append(r)
	for ii in range(n):
		var i: int = by_x[ii]
		var xi: float = xs[ii]
		var e1: int = xs.bsearch(xi + wmax, false)
		var a: int = maxi(0, e1 - ii - 1)
		if e1 >= n:
			a += mini(ii, xs.bsearch(xi + wmax - w, false))
		var kstop: int = n
		if a + 1 <= n - 1:
			var rs: int = (ii + a + 1) % n
			if xs[rs] - xi + (w if rs < ii else 0.0) < w - wmax:
				kstop = a + 1
		if kstop == n:
			_near_sweep(S, x, front, wmax, by_x, ii, near)
			continue
		var cand: Array = []
		var b0: int = int(floor(front[i] / bw))
		for bk in [b0 - 1, b0, b0 + 1]:
			if not bands.has(bk):
				continue
			var ranks: Array = bands[bk]
			var m: int = ranks.size()
			var s0: int = ranks.bsearch(ii + 1)
			for t in range(m):
				var k: int = (int(ranks[(s0 + t) % m]) - ii + n) % n
				if k == 0 or k >= kstop:
					break
				cand.append(k)
		cand.sort()
		for k in cand:
			_near_pair(S, x, front, i, by_x[(ii + k) % n], near)


## A building's depth: [centre z, footprint depth] from the sim (B1), or the old render-side place if it has none.
static func _depth(b) -> Vector2:
	if b.d > 0.0:
		return Vector2(b.z, b.d)
	var d: float = b.w * (0.8 if b.kind == "tower" else 0.9)
	return Vector2(RenderLook.Z_BUILDING_FRONT - d * 0.5, d)


## The tile ground's footings: every building once, then those near the camera again as finer tiles come, a few a frame. A footing that moved sets its building again.
func _tile_foot_slice(S: SimState, cam: Vector3) -> void:
	if source != null:
		return   # a second pane: the first stands the buildings for both (its _foot and _falls are shared; _bld_seen isn't, so it read past the end)
	var n: int = S.buildings.size()
	if n == 0:
		return
	if not _tf_first and _tf_i == 0 and tile_field.version == _tf_ver:
		return   # no tile has changed since the last pass
	var left: int = RenderLook.TILE_FOOT_READS if tile_field.frame_room else 2
	var seen: int = RenderLook.TILE_FOOT_SCAN
	while left > 0 and seen > 0:
		seen -= 1
		if _tf_i >= n:
			_tf_i = 0
			_tf_first = false
			_tf_ver = tile_field.version
		var bi: int = _tf_i
		_tf_i += 1
		var b = S.buildings[bi]
		if not b.alive or _falls.has(bi) or _drops.has(bi):
			continue
		if not _tf_first and tile_field.dir_at(b.g.x, b.g.z, S.frame0).dot(cam) < RenderLook.TILE_FOOT_NEAR:
			continue
		left -= 1
		var f: Vector2 = _footing(S, b, bi)
		if absf(f.x - _foot[bi].x) > 1.0:
			_foot[bi] = f
			_bld_seen[bi][4] = _set_building(S, bi, b, WorldStructures.curH(b))
		else:
			_foot[bi] = f


## The plain footing: the houses on ground that has just come in another size of tile have theirs read in that very frame. (The walk below had not got round to one 260 frames later: till then a wall ended as much
## as 17 units over the finer ground, or went that much too deep.) Those nearest the camera first.
## Asked right after the fill (RenderTileGround): asked before it, a tile stood under its houses for a frame first.
func feet_now(S: SimState, cam: Vector3) -> void:
	if source != null or S.buildings.is_empty() or not RenderCollapse.footing or not tile_field.field_world or feet_walk:
		return
	var v: int = tile_field.version
	if v != _feet_ver:
		if v < _feet_ver:
			_feet_ver = -1   # (another field)
		for e in tile_field._stored:
			if int(e[0]) <= _feet_ver or (e as Array).size() > 3:   # (more than three: a part of it a mark changed, and a house over a mark keeps its footing)
				continue
			for k in ([e[1]] if int(e[1]) == int(e[2]) else [e[1], e[2]]):   # (the tile its place held before is gone: a wider one is drawn there now)
				if int(k) >= 0 and ((int(k) >> 3) & 7) > 0:   # (the widest are all there from the load)
					_feet_under(S, int(k))
		_feet_ver = v
	var n: int = 0
	var due: Array = _feet_due.keys()
	if due.size() > RenderLook.TILE_FOOT_NOW:
		var at: float = tile_field.line_place(cam).x
		var far := PackedVector2Array()
		for bi in due:
			far.append(Vector2(absf(SimWrap.sdx(at, float(S.buildings[bi].g.x))), float(bi)))
		far.sort()
		for i in range(due.size()):
			due[i] = int(far[i].y)
	for bi in due:
		if n >= RenderLook.TILE_FOOT_NOW:
			break
		_feet_due.erase(bi)
		var b = S.buildings[bi]
		if not b.alive or _over[bi] == 1 or _falls.has(bi) or _drops.has(bi) or _ft_ver[bi] == v:
			continue
		n += 1
		var f: Vector2 = _footing(S, b, bi)
		var moved: bool = absf(f.x - _foot[bi].x) > 1.0
		_foot[bi] = f
		if moved:
			_bld_seen[bi][4] = _set_building(S, bi, b, WorldStructures.curH(b))


## The houses whose lots tile k reaches are due.
func _feet_under(S: SimState, k: int) -> void:
	var tn: int = RenderTileField.level_n((k >> 3) & 7)
	var p: Vector2 = tile_field.line_place(RenderTileField.node_dir(k & 7, tn, (k >> 6) & 511, (k >> 15) & 511, RenderTileField.CELLS / 2, RenderTileField.CELLS / 2))
	var reach: float = 0.75 * RenderTileField.edge() / float(tn)   # (its corners)
	var half: float = reach + 0.5 * _wmax
	var x0: float = SimWrap.wrap(p.x - half)
	for run in ([[0.0, SimConst.W]] if 2.0 * half >= SimConst.W else [[x0, x0 + 2.0 * half], [0.0, x0 + 2.0 * half - SimConst.W]]):
		var i: int = _plan_x.bsearch(float(run[0]))
		while i < _plan_x.size() and _plan_x[i] <= float(run[1]):
			var bi: int = _plan_i[i]
			i += 1
			var b = S.buildings[bi]
			if b.alive and _over[bi] == 0 and absf(p.y - float(b.g.z)) <= reach + 0.5 * _depth(b).y:
				_feet_due[bi] = true


## The tile reads kept (footings, figures) are of one field: another one starts them again.
func _tiles_seen() -> void:
	if _ft_field != tile_field:
		_ft_field = tile_field
		_ft_ver.fill(-1)
		_cv_ver.fill(-1)
		_ft_dirs.fill(PackedVector3Array())


## Whether building bi's figures stand where they were placed, as the tile ground has it: no tile stored since.
func _crowd_still(bi: int) -> bool:
	if tile_field == null or bi >= _cv_ver.size():
		return false
	_tiles_seen()
	return _cv_ver[bi] == tile_field.version


## Once a frame, before _base_y: the kept bases go when a record was laid or taken back or the strip was marked. That is all World's baseY reads besides the building's own place.
func _bases_seen(S: SimState) -> void:
	var nb: int = S.buildings.size()
	var of := PackedInt64Array([S.get_instance_id(), S.storeHash, S.storeN, nb])
	var same: bool = of == _base_of and _base_kept.size() == nb and _base_rows.size() == S.deformZ.size() + 1 and _base_rows[0] == S.deform
	if same:
		for k in range(S.deformZ.size()):
			if _base_rows[k + 1] != S.deformZ[k]:
				same = false
				break
	if same or (base_stuck and _base_kept.size() == nb):
		return
	_base_of = of
	_base_rows = [S.deform.duplicate()]
	for r in S.deformZ:
		_base_rows.append(r.duplicate())
	_base_kept.clear()
	_base_kept.resize(nb)


## World's base of building bi, kept (_bases_seen): it walks the strip's columns under the whole footprint, for every house in front of the fight on every frame.
func _base_y(S: SimState, b, bi: int) -> float:
	if not base_keep:
		return WorldStructures.baseY(S, b)
	var g = _base_kept[bi]
	if g != null and g[1] == b.x and g[2] == b.z and g[3] == b.fax and g[4] == b.faz and g[5] == b.fbx and g[6] == b.fbz:   # (a turn of the line moves and turns its footprint)
		return g[0]
	var y: float = WorldStructures.baseY(S, b)
	_base_kept[bi] = [y, b.x, b.z, b.fax, b.faz, b.fbx, b.fbz]
	return y


## The lowest and highest ground under a building's footprint (its corners, edges and centre, as drawn). keep: on the
## tile ground, the building's last tile reads stand even if a tile has been stored since (RenderLook.TILE_FOOT_KEEP).
func _footing(S: SimState, b, bi: int = -1, keep: bool = false) -> Vector2:
	if _plain_foot(bi):
		return _footing_plain(S, b, bi, keep)
	var zd: Vector2 = _depth(b)
	var lo: float = INF
	var hi: float = -INF
	if tile_field != null:
		# The tile ground: at its plan's place, as the view draws it, and a plinth no deeper than TILE_FOOT_CAP under its base.
		# The tiles' heights change only when a tile is stored (version), so building bi's reads are kept until one is.
		_tiles_seen()
		var kept: bool = bi >= 0 and bi < _ft_ver.size()
		if kept and (_ft_ver[bi] == tile_field.version or (keep and _ft_ver[bi] >= 0)):
			lo = _ft_lo[bi]
			hi = _ft_hi[bi]
		else:
			# Its nine points on the planet are its own (its plan's place: a swing does not move them), kept once made.
			for d in _places(S, b, bi if kept else -1, zd.y):
				var g: float = tile_field.height_at(d)
				lo = minf(lo, g)
				hi = maxf(hi, g)
			if kept:
				_ft_lo[bi] = lo
				_ft_hi[bi] = hi
				_ft_ver[bi] = tile_field.version
		return Vector2(maxf(lo, WorldStructures.baseY(S, b) - RenderLook.TILE_FOOT_CAP), hi)
	for x in [b.x - b.w * 0.5, b.x, b.x + b.w * 0.5]:
		for z in [zd.x + zd.y * 0.5, zd.x, zd.x - zd.y * 0.5]:
			var g: float = ground.ground_at(S, x, z)
			lo = minf(lo, g)
			hi = maxf(hi, g)
	return Vector2(lo, hi)


## The nine points on the planet building bi's ground is read at, kept once made (bi -1: not kept). dp: its depth.
func _places(S: SimState, b, bi: int, dp: float) -> PackedVector3Array:
	if bi >= 0 and (_ft_dirs[bi] as PackedVector3Array).size() == 9:
		return _ft_dirs[bi]
	var pts := PackedVector3Array()
	for x in [b.g.x - b.w * 0.5, b.g.x, b.g.x + b.w * 0.5]:
		for z in [b.g.z + dp * 0.5, b.g.z, b.g.z - dp * 0.5]:
			pts.append(tile_field.dir_at(x, z, S.frame0))
	if bi >= 0:
		_ft_dirs[bi] = pts
	return pts


## Place building bi at standing height h and hand the shader its look: every part of its shape (RenderShapes), each
## an instance of the one box. Returns World's damage stage it is drawn at (0 to 3: a building that is falling keeps
## the stage it last stood at).
func _set_building(S: SimState, bi: int, b, h: float) -> int:
	var stage: int = mini(WorldStructures.stage(b), 3) if b.alive else int(_bld_seen[bi][4])
	var zd: Vector2 = _depth(b)
	# The tile ground turns a building with the planet from its plan's place (globe_m), x and depth both; b.z is the sim's pose, which has already swung.
	var zc: float = float(b.g.z) if RenderTileGround.on else zd.x
	if bi < _back.size():
		zc -= _back[bi]   # a wall on another's line stands back (_find_back)
	var d: float = zd.y
	var foot: Vector2 = _foot[bi]
	# The sim's footing (World's T4): the highest ground under the footprint on the fighter plane. The fighter's brunt
	# geometry uses it, so the drawn top is base + height; a part on the ground runs down to the lowest ground as drawn
	# under it. The walls stay inside the sim's box; a house's roof stands over it (_ridge).
	var base: float = WorldStructures.baseY(S, b)
	var line: float = minf(foot.x, base)   # its footing's foot
	var plain: bool = _plain_foot(bi)
	if plain:
		if b.alive:
			_floor_at[bi] = base
		elif not is_nan(_floor_at[bi]):
			base = _floor_at[bi]   # it comes down from the floor it stood on, wherever a hole has left the ground
		if _ft_ver[bi] >= 0:
			line = base - _deep[bi]
	var standing: bool = b.alive
	var sink: float = 0.0
	var collapsing: bool = false
	if _falls.has(bi) and (_falls[bi] as Array).size() > 2:
		# A roof send brought it down (_roof_resolve): its top falls as he does, from where he went in, and the gap over him closes in
		# ROOF_CLOSE_S, so he passes over what is left of it. Gone when its top is down to the lowest ground under it (on a hillside its
		# footing reaches below its base), so nothing of it is left standing to go in one frame.
		var f: Array = _falls[bi]
		var t: float = S.T - float(f[0])
		var hs: float = float(f[1])
		var top0: float = _drawn_top(bi, b, hs, stage) if hs >= 0.0 else 0.0   # its roof's top as drawn, over the sim's height
		var gap: float = maxf(0.0, top0 - (float(f[3]) - base)) * minf(1.0, t / RenderLook.ROOF_CLOSE_S)
		var top_h: float = top0 - (float(f[2]) * t + 0.5 * RenderLook.ROOF_FALL_G * t * t) - gap
		var low: float = minf(0.0, line - base)
		if hs < 0.0 or top_h <= low or t >= RenderLook.ROOF_FALL_MAX_S:
			_falls.erase(bi)
		else:
			standing = true
			h = hs
			sink = clampf(top0 - top_h, 0.0, top0 - low)
	elif _falls.has(bi) and _coll.has(bi):
		# The collapse (RenderCollapse; docs/rendering/pending/collapse): the part under the tiers that have broken stands whole, cut off at the top of the
		# highest one still standing (not scaled: cut_top below); the tiers in the air are drawn from the pool (_coll_tiers). Its heights are the plan's
		# times the height it stood at over the plan's, so it comes down from what was drawn. A rollback that stood it up again ends it.
		var f: Array = _falls[bi]
		var cp: Array = _coll[bi]
		var k: float = float(f[1]) / maxf(float(cp[0].get("h", 0.0)), 1.0)
		if _struck.has(bi) and cp.size() > 2 and is_equal_approx(float(_struck[bi][1]), float(cp[2])):   # a body went through on the tick it fell: break there first
			# The hit's height is on the drawn building, the plan's tiers are at its full height: k is one over the other (a house already damaged stands lower).
			cp[0] = VfxCollapse.struck(cp[0], (float(_struck[bi][0].y) - base) / maxf(k, 0.05), VfxCollapse.way_of(_struck[bi][0], float(cp[3])))
			_struck.erase(bi)
		var po: Dictionary = RenderCollapse.pose(cp[0], S.T - float(f[0]), k, float(cp[4]) if cp.size() > 4 else 0.0)
		if float(f[1]) < 0.0 or b.alive or bool(po["done"]):
			_coll_end(bi)
			_falls.erase(bi)
		else:
			_coll_tiers(S, bi, b, cp, po, base)
			if float(po["stand"]) > 0.0:
				standing = true
				h = float(po["stand"])
				collapsing = true
	elif _falls.has(bi):
		var f: Array = _falls[bi]
		var u: float = (S.T - float(f[0])) / RenderLook.IMPLODE_S
		if u >= 1.0 or float(f[1]) < 0.0 or b.alive:   # (b.alive: a rollback stood it up again, online: it stands at once, not after the sink)
			_falls.erase(bi)
		else:
			standing = true
			h = float(f[1])
			var e: float = clampf(u, 0.0, 1.0)
			sink = h * e * e
	var front: bool = _row0[bi] >= 0
	var mm: MultiMesh = _bld0 if front else _bld
	var ct: Array = _cut0 if front else _cut
	var was: Array = _drawn[bi] if bi < _drawn.size() else []
	# A standing building that an event of this frame brought lower comes down to its new height at a set speed (a
	# later hit while it comes down changes where it stops, not its pace).
	if RenderLook.SPREAD_ON and b.alive and not _falls.has(bi) and was.size() == 3 and bool(was[2]):
		if not _drops.has(bi) and _hit_at.has(bi) and float(was[0]) > h + RenderLook.DROP_MIN:
			_drops[bi] = [float(was[0]), float(S.tick)]
		if _drops.has(bi):
			var dr: Array = _drops[bi]
			var at_h: float = float(dr[0]) - dropped(float(S.tick) - float(dr[1]), _calm)
			if at_h > h:
				h = at_h
			else:
				_drops.erase(bi)
	else:
		_drops.erase(bi)
	_drawn[bi] = [h, stage, standing]
	if not b.alive or _falls.has(bi):
		_spread.erase(bi)
		_busy.erase(bi)
		_blowing.erase(bi)
	elif RenderLook.SPREAD_ON and _hit_at.has(bi) and was.size() == 3 and bool(was[2]) and stage > int(was[1]):
		# Its stage went up, and an event of this frame says where it was hit: the new stage spreads from there. A
		# spread still going keeps its wave (what that has not reached stays at the stage before it) and the new stage
		# spreads inside it as a second wave; a third change takes the second wave's place.
		var at: Vector2 = _hit_place(S, bi, b)
		var wave: Array = [at.x, at.y, float(S.tick), float(int(was[1])), _share_n]
		_spread[bi] = ((_spread[bi] as Array).slice(0, 5) + wave) if _spread.has(bi) else wave
		_busy[bi] = float(S.tick) + _spread_ticks()
	# The plain footing: under the footing's foot there is nothing of a building. Where something has dug, its boxes go on down as earth (building.gdshader), until it falls.
	var down_to: float = line
	if plain:
		if _over[bi] == 1 and (b.alive or (_falls.has(bi) and S.T < float(_falls[bi][0]))):
			down_to = line + WorldCraters.globeFloor() - RenderLook.EARTH_SPARE
		elif _over[bi] == 1:
			line = maxf(line, base - RenderLook.FOOT_SHORT)
			down_to = line
		_low[bi] = down_to
		if _over[bi] == 0 and b.alive:
			down_to = line - RenderLook.FOOT_UNDER   # (in the ground, so nothing asks how low it is)
	_top[bi] = base + h - sink if standing else -INF
	_ridge[bi] = _top[bi]
	var ps: Array = _parts[bi]
	var ix: PackedInt32Array = _inst[bi]
	# A tower whose top floors are gone is cut off at its height and loses its caps; any other building is scaled.
	var cut_top: bool = collapsing or (int(b.floors) >= WorldBrunt.FLOORS_MIN and b.fmask != (1 << int(b.floors)) - 1)   # (a collapse's standing part is cut too)
	var spans: Array = []
	_stands[bi] = [sink, spans]
	for j in range(ps.size()):
		var p: Array = ps[j]
		var k: int = ix[j]
		var sp: Array = RenderShapes.span(p, j == 0, h, b.h, stage, cut_top) if standing else []
		spans.append(sp)
		# The floors cleared under this part's top (a tunnel): only a part that stands on the ground and has floors.
		var cut: Color = Color(0, 0, 0, 0)
		if b.alive and not sp.is_empty() and float(p[RenderShapes.Y0]) <= 0.0 and (int(p[RenderShapes.FLAGS]) & (RenderShapes.PLAIN | RenderShapes.ROOF)) == 0:
			cut = floor_cut(b) if j == 0 else floor_cut_to(b, int(round(float(sp[1]) / WorldBrunt.floorH(b))) - 1)
		if (ct[0] as Image).get_pixelv(inst_xy(k, 0, 1)) != cut:
			(ct[0] as Image).set_pixelv(inst_xy(k, 0, 1), cut)
			ct[2] = true
		if sp.is_empty():
			mm.set_instance_transform(k, _hidden(b.x))
			if record_writes:
				_record(front, k, _hidden(b.x), null)
			continue
		var top: float = base + float(sp[1]) - sink
		_ridge[bi] = maxf(_ridge[bi], top)
		var bottom: float = (line if float(sp[0]) <= 0.0 else base + float(sp[0])) - sink
		if plain:
			if float(sp[0]) > 0.0:
				bottom = maxf(bottom, line)   # a part that sinks is cut off at the footing's foot: a hole there doesn't lay it bare
			else:
				bottom = down_to if float(p[RenderShapes.TX]) == 1.0 and float(p[RenderShapes.TZ]) == 1.0 and float(p[RenderShapes.LEAN]) == 0.0 else line   # (a chimney narrows from its foot up: a longer box would change its slope, so it gets no earth)
			if top <= bottom + 0.5:
				mm.set_instance_transform(k, _hidden(b.x))
				if record_writes:
					_record(front, k, _hidden(b.x), null)
				continue
		var t := Transform3D(Basis.from_scale(Vector3(float(p[RenderShapes.W]), top - bottom, float(p[RenderShapes.D]))), Vector3((b.g.x if RenderTileGround.on else b.x) + float(p[RenderShapes.X]), (top + bottom) * 0.5, zc + float(p[RenderShapes.Z])))
		var col := Color(p[RenderShapes.COL] as Color, 0.0 if (int(p[RenderShapes.FLAGS]) & RenderShapes.ROOF) != 0 else 1.0)   # alpha 0: a roof (building.gdshader)
		mm.set_instance_transform(k, t)
		mm.set_instance_color(k, col)
		if record_writes:
			_record(front, k, t, col)
	_write_windows(S, bi, b, sink, spans, base)
	return stage


## The collapse's tiers in the air (RenderCollapse.pose's `fall`): each a box of the building's body from its bottom to its top as they stood, dropped and
## tipped toward the plan's lean_dir about its bottom edge on that side, from the pool (one instance a tier, taken as it breaks and given back as it lands).
## Its windows are the body's as they were drawn (its texels copied once, a plain box, all its floors), and the shader draws them as the tier stood
## (INSTANCE_CUSTOM w 2: x its bottom and y its height where it stood; building.gdshader), so they tip with it. Past the pool's last (eight towers at
## once), a tier is not drawn: the standing part still comes down.
func _coll_tiers(S: SimState, bi: int, b, cp: Array, po: Dictionary, base: float) -> void:
	var front: bool = _row0[bi] >= 0
	var mm: MultiMesh = _bld0 if front else _bld
	var free: Array = _pool_free0 if front else _pool_free
	var held: Dictionary = cp[1]
	var p: Array = _parts[bi][0]
	var zc: float = float(b.g.z) if RenderTileGround.on else _depth(b).x
	if bi < _back.size():
		zc -= _back[bi]
	var x: float = (b.g.x if RenderTileGround.on else b.x) + float(p[RenderShapes.X])
	var z: float = zc + float(p[RenderShapes.Z])
	var wd: float = float(p[RenderShapes.W])
	var dp: float = float(p[RenderShapes.D])
	var dir: float = float(cp[0].get("lean_dir", 1.0))
	var now: Dictionary = {}
	_air.erase(bi)
	for e in po["fall"]:
		var ti: int = int(e[0])
		var kk: int = int(held.get(ti, -1))
		if kk < 0:
			if free.is_empty():
				continue
			kk = int(free.pop_back())
			held[ti] = kk
			_tier_texels(front, _inst[bi][0], kk, int(b.floors))
			mm.set_instance_color(kk, Color(p[RenderShapes.COL] as Color, 1.0))
		now[ti] = true
		var y0: float = base + float(e[1])
		var y1: float = base + float(e[2])
		var drop: float = float(e[3])
		var shove: float = float(e[5]) if (e as Array).size() > 5 else 0.0
		mm.set_instance_custom_data(kk, Color(y0, y1 - y0, 0.0, 2.0))
		var rot := Basis(Vector3(0.0, 0.0, 1.0), -dir * float(e[4]))
		var piv := Vector3(x + shove + dir * 0.5 * wd, y0 - drop, z)
		var mid := Vector3(x + shove, 0.5 * (y0 + y1) - drop, z)
		var t := Transform3D(rot * Basis.from_scale(Vector3(wd, maxf(y1 - y0, 1.0), dp)), piv + rot * (mid - piv))
		mm.set_instance_transform(kk, t)
		var bx: AABB = t * AABB(Vector3(-0.5, -0.5, -0.5), Vector3.ONE)
		_air[bi] = (_air[bi] as AABB).merge(bx) if _air.has(bi) else bx
		if record_writes:
			_record(front, kk, t, null)
	for ti in held.keys():
		if not now.has(ti):
			var kg: int = int(held[ti])
			mm.set_instance_transform(kg, _hidden(b.x))
			if record_writes:
				_record(front, kg, _hidden(b.x), null)
			free.append(kg)
			held.erase(ti)


## A pool instance takes the body's (k0) texels: its windows, damage and look as drawn; a plain box (no taper or lean); all of its floors standing; no
## floor cut.
func _tier_texels(front: bool, k0: int, kk: int, floors: int) -> void:
	var wt: Array = _win0 if front else _win
	var ct: Array = _cut0 if front else _cut
	var img: Image = wt[0]
	for r in range(13):
		var c: Color = img.get_pixelv(inst_xy(k0, r, 13))
		if r == 1:
			c.g = float(maxi(floors, 1))
		elif r == 2:
			c = Color(1.0, 1.0, 0.0, c.a)
		img.set_pixelv(inst_xy(kk, r, 13), c)
	wt[2] = true
	(ct[0] as Image).set_pixelv(inst_xy(kk, 0, 1), Color(0, 0, 0, 0))
	ct[2] = true


## A collapse is over (or taken back): its tiers' instances go back to the pool, hidden.
func _coll_end(bi: int) -> void:
	if not _coll.has(bi):
		return
	var front: bool = bi < _row0.size() and _row0[bi] >= 0
	var mm: MultiMesh = _bld0 if front else _bld
	var free: Array = _pool_free0 if front else _pool_free
	for ti in (_coll[bi][1] as Dictionary).keys():
		var kg: int = int(_coll[bi][1][ti])
		if mm != null:
			mm.set_instance_transform(kg, _hidden(0.0))
		free.append(kg)
	_coll.erase(bi)
	_air.erase(bi)


## Tools only (record_writes): an instance's last transform and colour as written (null: left as it was). A headless
## run keeps no MultiMesh data to read back.
func _record(front: bool, k: int, t, c) -> void:
	var key := Vector2i(1 if front else 0, k)
	var w: Array = writes.get(key, [null, null])
	if t != null:
		w[0] = t
	if c != null:
		w[1] = c
	writes[key] = w


## The plain footing: a new match's buildings, none read or dug under yet.
func _footings_new(S: SimState) -> void:
	var nb: int = S.buildings.size()
	for a in [_deep, _built]:
		a.resize(nb)
		a.fill(0.0)
	_floor_at.resize(nb)
	_floor_at.fill(NAN)
	_earth_id.resize(nb)
	_earth_id.fill(0)
	_over.resize(nb)
	_over.fill(0)
	_over_due.clear()
	_feet_due.clear()
	_feet_ver = -1
	_low.resize(nb)
	_low.fill(NAN)
	_dug_n = 0
	_dug_hash = 0
	_dug_last = []
	_plan_x.resize(0)
	_plan_i.resize(0)
	if not RenderCollapse.footing:
		return
	var order: Array = []
	for bi in range(nb):
		order.append([SimWrap.wrap(float(S.buildings[bi].g.x)), bi])
	order.sort_custom(func(p, q): return p[0] < q[0] or (p[0] == q[0] and p[1] < q[1]))
	for e in order:
		_plan_x.append(float(e[0]))
		_plan_i.append(int(e[1]))


## Does building bi have the plain footing now? (The tile ground's; the old strip ground keeps its own.)
func _plain_foot(bi: int) -> bool:
	return RenderCollapse.footing and tile_field != null and bi >= 0 and bi < _deep.size() and bi < _ft_ver.size()


## The plain footing of building bi, as _footing gives one: it goes under the floor as deep as the lot sloped before anything dug it (TILE_FOOT_CAP at most). Once something has dug there it is not read again,
## so no crater makes it longer and no later tile does either; a floor that goes down with its ground takes it along.
func _footing_plain(S: SimState, b, bi: int, keep: bool) -> Vector2:
	_tiles_seen()
	if _ft_ver[bi] < 0 or (not keep and _ft_ver[bi] != tile_field.version and _over[bi] == 0):
		var lo: float = INF
		var hi: float = -INF
		var k: int = 0
		for d in _places(S, b, bi, _depth(b).y):
			var g: float = tile_field.bare_at(d)
			lo = minf(lo, g)
			hi = maxf(hi, g)
			if k == 4:
				_earth_id[bi] = tile_field.bare_pal   # (its middle's)
			k += 1
		_built[bi] = WorldStructures.baseY(S, b)
		if S.frame != null and b._h != null and S.bDir.size() == S.buildings.size() * 3:
			_built[bi] = SimField.buildingGround(S, bi) - WorldStore.heightDelta(S, S.bDir[bi * 3], S.bDir[bi * 3 + 1], S.bDir[bi * 3 + 2])
		_ft_lo[bi] = lo
		_ft_hi[bi] = hi
		_ft_ver[bi] = tile_field.version
		_deep[bi] = clampf(_built[bi] - lo, 0.0, RenderLook.TILE_FOOT_CAP)
	return Vector2(WorldStructures.baseY(S, b) - _deep[bi], _ft_hi[bi])


## What building.gdshader needs to know under building bi's floor line (floor_y), packed over the rows of windows a floor in win_tex's second texel: the footing's depth in fours, the ground's palette column, and
## how far the floor has come down since it was built, in eights (the earth's layers follow the old surface). 24 bits: a float holds them exactly.
func _under_code(bi: int, floor_y: float) -> float:
	if not _plain_foot(bi):
		return 0.0
	return float(16 * clampi(ceili(_deep[bi] / 4.0), 0, 127) + 2048 * clampi(_earth_id[bi], 0, 31) + 65536 * clampi(int((_built[bi] - floor_y) / 8.0), 0, 255))


## The plain footing: the buildings whose lot a new mark in the ground reaches (World's store: a crater, a burn, a groove, a trench). On the frame the mark is there, each has earth drawn under it, by its own
## walls' boxes, deeper than World can dig (_set_building): the ground hides it where there is no hole, so a reach taken too wide shows nothing, and no frame has a house hanging or its wall grown. It stays once it
## is there (a rollback may take the mark away: then the ground is over it again).
func _dug_under(S: SimState) -> void:
	var n: int = int(S.storeN)
	if n == _dug_n and int(S.storeHash) == _dug_hash:
		return
	var st: PackedFloat64Array = S.store
	var from: int = _dug_n
	if n < from or (from > 0 and _dug_last != Array(st.slice((from - 1) * WorldStore.STRIDE, from * WorldStore.STRIDE))):
		from = maxi(0, mini(n, from) - RenderLook.DUG_BACK)
	_dug_n = n
	_dug_hash = int(S.storeHash)
	_dug_last = Array(st.slice((n - 1) * WorldStore.STRIDE, n * WorldStore.STRIDE)) if n > 0 else []
	for r in range(from, n):
		var o: int = r * WorldStore.STRIDE
		var kd: int = int(st[o])
		var at := Vector3(st[o + 1], st[o + 2], st[o + 3])
		var reach: float = 0.0
		if kd == WorldStore.KIND_CRATER or kd == WorldStore.KIND_MERGE:
			reach = st[o + 4] * WorldStore.REACH_R
		elif kd == WorldStore.KIND_SCORCH:
			reach = st[o + 4]
		elif kd == WorldStore.KIND_TRENCH or kd == WorldStore.KIND_SCAR:
			var to := Vector3(st[o + 4], st[o + 5], st[o + 6])
			reach = st[o + 8] + 0.5 * at.distance_to(to) * tile_field.R
			at = (at + to).normalized()
		if reach <= 0.0:
			continue
		var p: Vector2 = tile_field.line_place(at)
		var half: float = reach + 0.5 * _wmax
		var x0: float = SimWrap.wrap(p.x - half)
		for run in ([[0.0, SimConst.W]] if 2.0 * half >= SimConst.W else [[x0, x0 + 2.0 * half], [0.0, x0 + 2.0 * half - SimConst.W]]):
			var i: int = _plan_x.bsearch(float(run[0]))
			while i < _plan_x.size() and _plan_x[i] <= float(run[1]):
				var bi: int = _plan_i[i]
				i += 1
				if _over[bi] == 1:
					continue
				var b = S.buildings[bi]
				if b.alive and absf(SimWrap.sdx(p.x, float(b.g.x))) <= reach + 0.5 * b.w and absf(p.y - float(b.g.z)) <= reach + 0.5 * _depth(b).y:
					_over[bi] = 1
					_over_due[bi] = true
					_touched[bi] = true


## Building bi's crowd: `alive` of its figures stand at home, on the ground as drawn.
func _set_crowd(S: SimState, bi: int, b, alive: int) -> void:
	var first: int = _crowd_first[bi]
	var n: int = _crowd_first[bi + 1] - first
	# Figures that just vanished: the fled share runs (the flight), the rest were casualties and go now.
	var gone_now := {}
	if _shown[bi] > alive:
		var slots: Array = range(first + alive, first + _shown[bi])
		for ci in flight.vanish(S, bi, b.x, slots, _crowd_x, _crowd_z, ground):
			gone_now[ci] = true
	_shown[bi] = alive
	if alive > 0:
		_homes[bi] = true
	else:
		_homes.erase(bi)
	if tile_field != null and bi < _cv_ver.size():
		_tiles_seen()
		_cv_ver[bi] = tile_field.version
	for j in range(n):
		var ci: int = first + j
		var x: float = _crowd_x[ci]
		if j < alive:
			_crowd.set_instance_transform(ci, Transform3D(Basis.from_scale(Vector3.ONE * RenderLook.CROWD_SCALE), Vector3(x, tile_field.height_at(tile_field.dir_at(x, _crowd_z[ci], S.frame0)) if tile_field != null else ground.ground_at(S, x, _crowd_z[ci]), _crowd_z[ci])))
		elif gone_now.has(ci) or not flight.running(ci):
			_crowd.set_instance_transform(ci, _hidden(x))


## A building's windows, damage stage and shape for building.gdshader (five texels of win_tex an instance, so one
## for each of its parts; the fourth is the footprint of the building's shell at the street as seen from this part, its
## middle across and in depth and half its width and depth, for a lobby's ceiling and the core; the fifth is the height
## from which this part is the building's outermost wall (RenderShapes.outer_from) and the core's state, whole, cracked
## or broken by the building's hit points (RenderLook.CORE_HP)): a bit per floor whose windows are out (24, 24 and 14 bits, as the floor cut packs them) and
## the height of a floor (0: no windows on this part, or it does not stand); then the wall's base, how many floors
## stand under the part's top, the stage it is drawn at (_drawn) and the rows of windows a floor; then the part's
## shape (its top's width and depth shares, its lean) and its district's look. The shader draws the look's windows from
## these, and the stage's look over them. spans: each part's [bottom, top] as placed (empty: hidden); left out (a
## blow-out, between placements) the last placement's. floor_y: the floor line it is drawn on (left out: World's).
func _write_windows(S: SimState, bi: int, b, sink: float = 0.0, spans = null, floor_y: float = NAN) -> void:
	var wt: Array = _win0 if _row0[bi] >= 0 else _win
	var dr: Array = _drawn[bi]
	var floors: int = maxi(int(b.floors), 1)
	var fh: float = b.h / float(floors)
	var m: int = int(_blown[bi])
	var going: int = int(_blowing[bi][0]) if _blowing.has(bi) else 0   # floors a blow-out is still putting out: not in the first row's mask yet
	m &= ~going
	var floor_w: float = WorldStructures.baseY(S, b) if is_nan(floor_y) else floor_y
	var base: float = floor_w - sink
	var rows: float = float(RenderShapes.rows(fh))
	if _plain_foot(bi):
		rows = minf(rows, 15.0) + _under_code(bi, floor_w)
	var ps: Array = _parts[bi]
	var ix: PackedInt32Array = _inst[bi]
	var img: Image = wt[0]
	var sh: Array = ps[RenderShapes.shell(ps)]
	var left: float = b.hp / maxf(b.maxhp, 1.0)
	var core: float = 2.0 if left < RenderLook.CORE_HP.y else (1.0 if left < RenderLook.CORE_HP.x else 0.0)
	# What a held hit left on it, and a stage spreading over it (rows 5 to 9, the same on each of its parts).
	var runs: Array = _marks_of(S, bi, b)
	if runs.is_empty():
		_marks.erase(bi)
	else:
		_marks[bi] = runs
	var more: Array = [Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0)]
	var flags: float = 0.0
	if not runs.is_empty():
		flags += 1.0
		for i in range(mini(runs.size(), 4)):
			var run: Array = runs[i]
			more[1 + i] = Color(float(int(run[0]) + 64 * int(run[1]) + 4096 * clampi(int(run[6]), 1, 15)), float(run[2]), float(run[3]) * (1.0 + float(run[4])), float(run[5]))
	if going != 0:
		var bw: Array = _blowing[bi]
		flags += 8.0
		more[6] = Color(float(going & 0xFFFFFF), float((going >> 24) & 0xFFFFFF), float((going >> 48) & 0x3FFF), 0.0)
		more[7] = Color(float(bw[1]), float(bw[2]), float(bw[3]), float(bw[4]))
	var hole: Array = _roof_hole(S, bi, b, float(dr[0]), int(dr[1]))
	if not hole.is_empty():
		flags += 16.0
		more[1] = Color(float(hole[0]), float(hole[1]), float(hole[2]), float(hole[3]))   # a house has no marks (_marks_of): row 6 is free
	if _spread.has(bi):
		var sp: Array = _spread[bi]
		flags += 2.0
		more[0] = Color(float(sp[0]), float(sp[1]), float(sp[2]), float(sp[3]) + 4.0 * float(clampi(int(sp[4]), 1, 15)))
		if sp.size() > 5:
			flags += 4.0
			more[5] = Color(float(sp[5]), float(sp[6]), float(sp[7]), float(sp[8]) + 4.0 * float(clampi(int(sp[9]), 1, 15)))
	for j in range(ps.size()):
		var p: Array = ps[j]
		var k: int = ix[j]
		var plain: bool = (int(p[RenderShapes.FLAGS]) & (RenderShapes.PLAIN | RenderShapes.ROOF)) != 0
		var a := Color(float(m & 0xFFFFFF), float((m >> 24) & 0xFFFFFF), float((m >> 48) & 0x3FFF), fh if dr[2] and not plain else 0.0)
		# The body's floors standing are the building's (the stage check reads them); another part's, those under its top.
		var up: float = float(dr[0])
		if j > 0:
			if spans is Array:
				up = float(spans[j][1]) if not (spans[j] as Array).is_empty() else 0.0
			else:
				up = img.get_pixelv(inst_xy(k, 1, 13)).g * fh
		var c := Color(base, ceilf(up / maxf(fh, 1.0)), float(dr[1]), rows)
		var s := Color(float(p[RenderShapes.TX]), float(p[RenderShapes.TZ]), float(p[RenderShapes.LEAN]), float(int(p[RenderShapes.LOOKX]) if int(p[RenderShapes.LOOKX]) >= 0 else _look[bi]))
		var f := Color(float(sh[RenderShapes.X]) - float(p[RenderShapes.X]), float(sh[RenderShapes.Z]) - float(p[RenderShapes.Z]), 0.5 * float(sh[RenderShapes.W]), 0.5 * float(sh[RenderShapes.D]))
		var fr := Color(RenderShapes.outer_from(ps, j), core, flags, _city[bi])
		if img.get_pixelv(inst_xy(k, 0, 13)) != a or img.get_pixelv(inst_xy(k, 1, 13)) != c or img.get_pixelv(inst_xy(k, 2, 13)) != s or img.get_pixelv(inst_xy(k, 3, 13)) != f or img.get_pixelv(inst_xy(k, 4, 13)) != fr:
			img.set_pixelv(inst_xy(k, 0, 13), a)
			img.set_pixelv(inst_xy(k, 1, 13), c)
			img.set_pixelv(inst_xy(k, 2, 13), s)
			img.set_pixelv(inst_xy(k, 3, 13), f)
			img.set_pixelv(inst_xy(k, 4, 13), fr)
			wt[2] = true
		for i in range(8):
			if img.get_pixelv(inst_xy(k, 5 + i, 13)) != more[i]:
				img.set_pixelv(inst_xy(k, 5 + i, 13), more[i])
				wt[2] = true


## Per frame, the first pane's planet: windows going out. VFX throws the glass (render/vfx/react.gd) and lists each
## blow-out as {b: the building, at: the sim time its windows go, strength: 0 to 1, lo, hi: the floor range}, pruned
## six seconds on. From `at` the facade's own windows on the same rows of floors are out, and they stay out for the
## match. The rows are VFX's: round(floors x strength x 0.6) of them, at most its floors_max, spread up the building.
func blow_windows(S: SimState, list: Array) -> void:
	if list.is_empty():
		return
	for w in list:
		var at: float = float(w["at"])
		var bi: int = int(w["b"])
		var key := Vector2(float(bi), at)
		if at > S.T or _blow_seen.has(key) or bi < 0 or bi >= S.buildings.size():
			continue
		_blow_seen[key] = true
		var b = S.buildings[bi]
		var floors: int = maxi(int(b.floors), 1)
		var rows: int = clampi(int(round(float(floors) * float(w["strength"]) * 0.6)), 1, int(VfxReact.p("windows", "floors_max")))
		var m: int = int(_blown[bi])
		for r in range(rows):
			m |= 1 << mini(int(floor((float(r) + 0.5) / float(rows) * float(floors))), mini(floors - 1, 61))
		var fresh: int = m & ~int(_blown[bi])
		_blown[bi] = m
		if RenderLook.SPREAD_ON and fresh != 0 and b.alive and not _falls.has(bi):
			# The floors this blow-out puts out go as a wave from where the building was last hit (the middle of those
			# floors when nothing says where). A wave still going is over at once: its floors are out.
			var src: Array = _hit_last.get(bi, [])
			if src.is_empty() or float(S.tick) - float(src[2]) > 120.0:
				var lo: int = 0
				while ((fresh >> lo) & 1) == 0:
					lo += 1
				var hi: int = 61
				while ((fresh >> hi) & 1) == 0:
					hi -= 1
				src = [0.0, 0.5 * float(lo + hi + 1) * b.h / float(floors), 0.0]
			_blowing[bi] = [fresh, float(src[0]), float(src[1]), float(S.tick), 1]
			_busy[bi] = maxf(float(_busy.get(bi, 0.0)), float(S.tick) + _spread_ticks())
		_write_windows(S, bi, b)
	if _blow_seen.size() > 256:
		for key in _blow_seen.keys():
			if S.T - (key as Vector2).y > 12.0 or (key as Vector2).y > S.T + 12.0:
				_blow_seen.erase(key)


## A skyscraper's cleared floors for building.gdshader (a texel of cut_tex): r and g the floors 0 to 47 (24 bits each),
## b the floors 48 to 61 plus 16,384 times the top standing floor, a the height of a floor. All zero when there is no
## tunnel: no floors (World's FLOORS_MIN), or every floor under the top one stands.
static func floor_cut(b) -> Color:
	if int(b.floors) < WorldBrunt.FLOORS_MIN:
		return Color(0, 0, 0, 0)
	var top: int = WorldBrunt.topFloor(b)
	var m: int = int(b.fmask)
	if top < 1 or (m & ((1 << (top + 1)) - 1)) == (1 << (top + 1)) - 1:
		return Color(0, 0, 0, 0)
	return Color(float(m & 0xFFFFFF), float((m >> 24) & 0xFFFFFF), float((m >> 48) & 0x3FFF) + 16384.0 * float(top), WorldBrunt.floorH(b))


## The same for a part of the tower that ends lower than the tower does (a stepped tower's skirt): the cleared floors
## under floor `top`, the floor whose ceiling is the part's top. All zero when every floor under it stands.
static func floor_cut_to(b, top: int) -> Color:
	if int(b.floors) < WorldBrunt.FLOORS_MIN:
		return Color(0, 0, 0, 0)
	top = mini(top, WorldBrunt.topFloor(b))
	var m: int = int(b.fmask)
	if top < 1 or (m & ((1 << (top + 1)) - 1)) == (1 << (top + 1)) - 1:
		return Color(0, 0, 0, 0)
	return Color(float(m & 0xFFFFFF), float((m >> 24) & 0xFFFFFF), float((m >> 48) & 0x3FFF) + 16384.0 * float(top), WorldBrunt.floorH(b))


static func _hidden(x: float) -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(x, 0.0, 0.0))


func _mesh_child(parent: Node3D, n: String, mesh: Mesh, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.name = n
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


func _mm_child(parent: Node3D, n: String, mm: MultiMesh, mat: Material = null) -> void:
	var mi := MultiMeshInstance3D.new()
	mi.name = n
	mi.multimesh = mm
	mi.material_override = mat if mat != null else mats.flat(Color.WHITE)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


var _calm: bool = false              # the grooves are drawn calm (set_calm)
var _run_fall: float = 0.0          # ... and how far it only comes down
var _run_sent := Vector2.ZERO        # the throw's calm as last sent (set_run)
var _pace_sent := Vector2.ZERO        # calm_pace as last sent (set_pace)
static var house_calm: float = 1.0    # ... and what a house keeps of its colour with it, the same in every pane; the pieces that come off it too (VfxHub.wall_tones)
var _run_view: float = 0.0          # ... and how far by the view's rule
var _town_tone: float = 0.2     # the ground's tone the buildings and plants were last sent (set_town_run)
var _town_run := Vector2.ZERO   # what the buildings' calm_town was last sent (set_town_run)
var _apart: float = 0.0              # how much of the ground's step cap the open split has on (set_apart)
var _drift_sent: float = 0.0         # the slow drift's tan last sent to the ground's materials (set_drift)
var _far_sent: int = -1              # the far land's version last sent to the ground's materials (set_far)
var _towns_on: bool = false          # the distant towns are drawn (set_far)
var _crater_now: float = -1.0        # the match time last sent to the ground's materials (a new crater's age)


func _make_materials() -> void:
	_terrain_mat = ShaderMaterial.new()
	_terrain_mat.shader = TERRAIN_SHADER
	_drift_sent = 0.0
	_far_sent = -1
	_water_mat = ShaderMaterial.new()
	_water_mat.shader = WATER_SHADER
	_water_mat.render_priority = RenderMats.WATER_PRIORITY
	_town_mat = ShaderMaterial.new()
	_town_mat.shader = FAR_TOWN_SHADER
	_cover_mat = ShaderMaterial.new()
	_cover_mat.shader = COVER_SHADER if not RenderTileGround.on else load("res://render/shaders/cover_tile.gdshader")
	_cover_mat.set_shader_parameter("biome_pal", RenderBiomeLook.texture())
	_cover_mat.set_shader_parameter("cover_row", RenderBiomeLook.COVER_ROW)
	_cover_mat.set_shader_parameter("fixed_row", RenderBiomeLook.FIXED_ROW)
	_cover_mat.set_shader_parameter("tone_light", RenderCoverMeshes.TONE_LIGHT)
	_cover_mat.set_shader_parameter("tone_dark", RenderCoverMeshes.TONE_DARK)
	_cover_mat.set_shader_parameter("prop_sink", RenderProps.FOOT_SINK)
	_tree_mat = ShaderMaterial.new()   # the fellable trees: the cover's shader (tree_view.gd)
	_tree_mat.shader = COVER_SHADER if not RenderTileGround.on else load("res://render/shaders/cover_tile.gdshader")
	_tree_mat.set_shader_parameter("biome_pal", RenderBiomeLook.texture())
	_tree_mat.set_shader_parameter("cover_row", RenderBiomeLook.COVER_ROW)
	_tree_mat.set_shader_parameter("tone_light", RenderCoverMeshes.TONE_LIGHT)
	_tree_mat.set_shader_parameter("tone_dark", RenderCoverMeshes.TONE_DARK)
	_tree_mat.set_shader_parameter("char_col", RenderCoverMeshes.CHAR_COLOUR)
	_tree_mat.set_shader_parameter("calm_wood", RenderLook.RUN_CALM_WOOD)
	_town_mat.set_shader_parameter("town_cols", RenderLook.FAR_TOWN_COLS.map(func(h): return RenderLook.col(h)))
	_town_mat.set_shader_parameter("town_row0", -RenderLook.Z_TERRAIN_BACK)   # the ground's mesh past the crater rows (ground_rows)
	_town_mat.set_shader_parameter("town_row_k", 1.0 + RenderLook.ROW_GROWTH)
	_town_mat.set_shader_parameter("town_stride", float(RenderLook.STRIDES[-1][1]))
	_town_mat.set_shader_parameter("town_slope", RenderLook.FAR_TOWN_SLOPE)
	for m in [_terrain_mat, _water_mat, _town_mat, _cover_mat, _tree_mat]:
		m.set_shader_parameter("heights", ground.tex)
		m.set_shader_parameter("hot", ground.htex)
		m.set_shader_parameter("craters", ground.ctex)
		m.set_shader_parameter("nc", SimConst.NC)
		m.set_shader_parameter("tw", ground.tw)
		m.set_shader_parameter("rpl", ground.rpl)
		m.set_shader_parameter("far_scale", RenderLook.WS)
		m.set_shader_parameter("sea_base", WorldWater.RESERVOIR_BASE)
		m.set_shader_parameter("wet_min", WorldWater.MIN_DEPTH)
		m.set_shader_parameter("dent_min", 6.0 * RenderLook.WS)
		m.set_shader_parameter("col_w", SimConst.COL)
		m.set_shader_parameter("world_w", SimConst.W)
		m.set_shader_parameter("rim_in", WorldCrater.RIM_IN)
		m.set_shader_parameter("rim_out", WorldCrater.RIM_OUT)
		m.set_shader_parameter("groove_w0", WorldCrater.SCORCH_HW0)
		m.set_shader_parameter("groove_wp", WorldCrater.SCORCH_HW_P)
		m.set_shader_parameter("groove_i0", WorldCrater.SCORCH_INT0)
		m.set_shader_parameter("groove_ip", WorldCrater.SCORCH_INT_P)
		m.set_shader_parameter("groove_pmin", GroundField.P_MIN)
		m.set_shader_parameter("groove_pmax", GroundField.P_MAX)
		m.set_shader_parameter("spread_w", RenderLook.GROUND_SPREAD)
		m.set_shader_parameter("furrow_wr", RenderLook.FURROW_W_R)
		m.set_shader_parameter("furrow_wmin", RenderLook.FURROW_W_MIN)
		m.set_shader_parameter("z_band_back", RenderLook.Z_TERRAIN_BACK)
		m.set_shader_parameter("far_blend", RenderLook.FAR_BLEND)
		m.set_shader_parameter("meander_amp", RenderLook.MEANDER)
		m.set_shader_parameter("biome_colors", GroundField.BIOME_ORDER.map(func(b): return RenderLook.col(RenderLook.BIOME[b])))
		m.set_shader_parameter("fog_far", RenderLook.FOG_FAR)
		m.set_shader_parameter("fore_drop", RenderLook.FORE_DROP)
		m.set_shader_parameter("fore_span", float(RenderLook.FORE_SPAN))
		m.set_shader_parameter("fore_far", RenderLook.FORE_FAR)
		m.set_shader_parameter("fore_strides", Vector3(RenderLook.STRIDES[0][0], RenderLook.STRIDES[1][0], RenderLook.STRIDES[2][0]))
		m.set_shader_parameter("rubble_fall", RenderLook.RUBBLE_FALL)
		m.set_shader_parameter("shore_flood", RenderLook.SHORE_FLOOD)
		mats.track(m)
	_terrain_mat.set_shader_parameter("sea_floor", RenderLook.col(RenderLook.SEA_FLOOR))
	_terrain_mat.set_shader_parameter("crater", RenderLook.col(RenderLook.CRATER))
	_terrain_mat.set_shader_parameter("crater_desert", RenderLook.col(RenderLook.CRATER_DESERT))
	_terrain_mat.set_shader_parameter("biome_pal", RenderBiomeLook.texture())   # Art's biome palettes (biome rendering window 1)
	_terrain_mat.set_shader_parameter("biome_zone", RenderLook.BIOME_ZONE)
	_terrain_mat.set_shader_parameter("facet_slope", RenderLook.FACET_SLOPE)
	_terrain_mat.set_shader_parameter("sun_dir", RenderLook.FACET_SUN.normalized())
	_terrain_mat.set_shader_parameter("rock_slope", RenderLook.ROCK_SLOPE)
	_terrain_mat.set_shader_parameter("rock_high", RenderLook.ROCK_HIGH)
	_terrain_mat.set_shader_parameter("depth_step", RenderLook.DEPTH_STEP)
	_terrain_mat.set_shader_parameter("strata_h", RenderLook.STRATA_H)
	_terrain_mat.set_shader_parameter("scar_band", RenderLook.SCAR_BAND)
	_terrain_mat.set_shader_parameter("tone_k", RenderLook.TONE_K)
	_terrain_mat.set_shader_parameter("ladder_on", ladder_on)   # the far land's ridges (biome rendering window 3)
	_terrain_mat.set_shader_parameter("ladder_row", RenderBiomeLook.LADDER_ROW)
	_terrain_mat.set_shader_parameter("ladder_from", RenderLook.FAR_LADDER_FROM)
	_terrain_mat.set_shader_parameter("ladder_z", RenderLook.FAR_LADDER_Z)
	_terrain_mat.set_shader_parameter("ladder_haze", RenderLook.FAR_LADDER_HAZE)
	_terrain_mat.set_shader_parameter("ladder_tone", RenderLook.FAR_LADDER_TONE)
	_terrain_mat.set_shader_parameter("ladder_n", GroundField.BIOME_ORDER.map(func(b): return RenderBiomeLook.ladder(RenderBiomeLook.id_of(b))[0]))
	_terrain_mat.set_shader_parameter("ladder_f", GroundField.BIOME_ORDER.map(func(b): return RenderBiomeLook.ladder(RenderBiomeLook.id_of(b))[2]))
	_terrain_mat.set_shader_parameter("ejecta", RenderLook.col(RenderLook.EJECTA))
	_terrain_mat.set_shader_parameter("char_col", RenderLook.col(RenderLook.CHAR))
	_terrain_mat.set_shader_parameter("heat_lo", RenderLook.col(RenderLook.HEAT_LO))
	_terrain_mat.set_shader_parameter("heat_hi", RenderLook.col(RenderLook.HEAT_HI))
	_terrain_mat.set_shader_parameter("char_fresh", RenderLook.CHAR_FRESH)
	_terrain_mat.set_shader_parameter("crater_calm_s", RenderLook.CRATER_CALM_S)
	for m in [_terrain_mat, _water_mat]:
		m.set_shader_parameter("crater_open_s", RenderLook.CRATER_OPEN_S)
	_terrain_mat.set_shader_parameter("z_front", RenderLook.Z_TERRAIN_FRONT)
	_terrain_mat.set_shader_parameter("snow", RenderLook.col(RenderLook.SNOW))
	_terrain_mat.set_shader_parameter("snow_from", RenderLook.SNOW_FROM)
	_terrain_mat.set_shader_parameter("snow_full", RenderLook.SNOW_FULL)
	_terrain_mat.set_shader_parameter("cracked", RenderLook.col(RenderLook.CRACKED))
	_terrain_mat.set_shader_parameter("rubble", RenderLook.col(RenderLook.RUBBLE))
	_terrain_mat.set_shader_parameter("rubble_tint_h", RenderLook.RUBBLE_TINT_H)
	_water_mat.set_shader_parameter("water", RenderLook.WATER)
	_water_mat.set_shader_parameter("surface", RenderLook.WATER_SURFACE)
	_water_mat.set_shader_parameter("fall_body", RenderLook.WATER_FALL_BODY)
	_water_mat.set_shader_parameter("foam", RenderLook.WATER_FOAM)
	_water_mat.set_shader_parameter("water_line", RenderLook.WATER_LINE)
	_water_mat.set_shader_parameter("shore_line", _shore())
	_water_mat.set_shader_parameter("water_shallow", RenderLook.WATER_SHALLOW)
	_water_mat.set_shader_parameter("fill_t", Vector4(RenderLook.WATER_FILL_T.x, RenderLook.WATER_FILL_T.y, RenderLook.WATER_FILL_T.z, RenderLook.WATER_PILE))
	_water_mat.set_shader_parameter("foam_band", RenderLook.WATER_FOAM_BAND)
	_water_mat.set_shader_parameter("lake_bands", RenderLook.LAKE_BANDS)
	_water_mat.set_shader_parameter("lake_tone", RenderLook.LAKE_TONE)
	_water_mat.set_shader_parameter("lake_on", 0.0)
	_lake_sent = 0.0
	_wf_sent = -1   # a new material takes the live fills
	_calm_ground()   # a new material takes the calm as it stands (set_calm sets it only when it changes)


## The lane table's streets for the ground shader (render/core/lanes.gd: World's S.lanes once L1 lands, a stand-in
## from the plan's numbers until then), per match: the strips of each street and the districts' x intervals.
func _set_lanes(S: SimState) -> void:
	var t: PackedFloat32Array = RenderLanes.table(S)
	var strips: Array = RenderLanes.strips(t, STREET_STRIPS)
	var spans: Array = RenderLanes.districts(t, STREET_SPANS)
	_terrain_mat.set_shader_parameter("street_n", strips.size() if streets else 0)
	_terrain_mat.set_shader_parameter("span_n", spans.size())
	while strips.size() < STREET_STRIPS:
		strips.append(Vector4.ZERO)
	while spans.size() < STREET_SPANS:
		spans.append(Vector4.ZERO)
	_terrain_mat.set_shader_parameter("street_strips", strips)
	_terrain_mat.set_shader_parameter("street_spans", spans)
	_terrain_mat.set_shader_parameter("span_edge", RenderLook.STREET_EDGE)
	# The avenues that cross the blocks, and the blocks' own ground: paved in the looks that are (RenderShapes).
	var av: Array = RenderLanes.avenues(t, STREET_AVENUES)
	_terrain_mat.set_shader_parameter("avenue_n", av.size() if streets else 0)
	while av.size() < STREET_AVENUES:
		av.append(Vector4.ZERO)
	_terrain_mat.set_shader_parameter("avenues", av)
	var bl: Array = RenderLanes.blocks(t)
	_terrain_mat.set_shader_parameter("lot_z", Vector4(bl[0].x if bl.size() > 0 else 0.0, bl[0].y if bl.size() > 0 else 0.0, bl[1].x if bl.size() > 1 else 0.0, bl[1].y if bl.size() > 1 else 0.0))
	_terrain_mat.set_shader_parameter("lot_col", RenderShapes.lot_colours())
	_terrain_mat.set_shader_parameter("avenue_walk", RenderLook.AVENUE_WALK)
	_terrain_mat.set_shader_parameter("street_dash", RenderLook.STREET_DASH)
	_terrain_mat.set_shader_parameter("street_bay", RenderLook.STREET_BAY)
	for k in [["street_walk", RenderLook.STREET_WALK], ["street_road", RenderLook.STREET_ROAD], ["street_kerb", RenderLook.STREET_KERB], ["street_line", RenderLook.STREET_LINE]]:
		_terrain_mat.set_shader_parameter(k[0], RenderLook.col(k[1]))
	for m in [_terrain_mat, _water_mat]:
		m.set_shader_parameter("lane_cue_w", RenderLook.LANE_CUE_W)
		m.set_shader_parameter("pair_mark_v", Vector4(RenderLook.PAIR_MARK_CORE, RenderLook.PAIR_MARK_GRAD, RenderLook.PAIR_MARK_RIM, RenderLook.PAIR_MARK_PALE))


## Per frame, per pane: the lane cues on the ground and the water (ground.gdshaderinc). cues: per fighter [his world
## x, his depth, the strength (0: none), his colour].
func set_lane_cues(cues: Array) -> void:
	var v: Array = []
	var c := PackedColorArray()
	var any: bool = false
	for i in range(2):
		if i < cues.size() and float(cues[i][2]) > 0.0:
			v.append(Vector4(float(cues[i][0]), float(cues[i][1]), RenderLook.LANE_CUE_LEN, float(cues[i][2])))
			c.append(cues[i][3])
			any = true
		else:
			v.append(Vector4.ZERO)
			c.append(Color.BLACK)
	if not any and not _cues_on:
		return
	_cues_on = any
	for m in [_terrain_mat, _water_mat]:
		m.set_shader_parameter("lane_cue", v)
		m.set_shader_parameter("lane_cue_col", c)


## Per frame, per pane: the pair's mark on the ground and the water (ground.gdshaderinc). ends: one fighter's world x
## and depth, then the other's; strength 0 to 1 (0: none); half_px: its half width in pixels at its middle. Nothing is
## set while there is none and there was none.
func set_pair_mark(ends: Vector4, strength: float, half_px: float = 2.5) -> void:
	if strength <= 0.0 and not _pair_on:
		return
	_pair_on = strength > 0.0
	for m in [_terrain_mat, _water_mat]:
		m.set_shader_parameter("pair_mark", ends)
		m.set_shader_parameter("pair_mark_k", maxf(strength, 0.0))
		m.set_shader_parameter("pair_mark_w", Vector2(half_px, RenderLook.PAIR_MARK_TAPER))


## This pane's open lobbies as faces, for VFX's clear query: each [the building's x from the camera, its width, its
## front face's depth, the lobby's floor and its top as world y]. One counts from when half of it is through.
func open_faces(S: SimState, cam_x: float) -> Array:
	var out: Array = []
	for bi in _open:
		var o: Array = _open[bi]
		if float(o[0]) < 0.5:
			continue
		var b = S.buildings[bi]
		var zd: Vector2 = _depth(b)
		out.append([SimWrap.sdx(cam_x, b.x), b.w, zd.x + zd.y * 0.5, float(o[5]), float(o[6])])
	return out


## The camera's world position this frame, for the foreground rule in the ground and water shaders.
## The grooves' calm form, under reduced flashing or reduced motion (PaneWorld.flash_calm): a fainter glow and char.
## The slow drift's turn (World's window 2): tan of the angle the far land has turned about the fight, on the ground's
## materials (ground.gdshaderinc far_x). Sent only when it changes.
func set_drift(t: float) -> void:
	if _terrain_mat == null or t == _drift_sent:
		return
	_drift_sent = t
	_terrain_mat.set_shader_parameter("drift_tan", t)
	_water_mat.set_shader_parameter("drift_tan", t)
	_town_mat.set_shader_parameter("drift_tan", t)


## The planet's own far land (render/core/far_land.gd): its map and the ring on the ground's materials, when they change.
func set_far(f: FarLand) -> void:
	if _terrain_mat == null or f.version == _far_sent:
		return
	_far_sent = f.version
	# The far map's variants only while it is on: the default shaders leave its code out, a third of the terrain's compile
	# on D3D (the start freeze). A shader set again keeps the material's values.
	var tw: Shader = TERRAIN_FAR_SHADER if f.on else TERRAIN_SHADER
	if _terrain_mat.shader != tw:
		_terrain_mat.shader = tw
		_water_mat.shader = WATER_FAR_SHADER if f.on else WATER_SHADER
	f.apply(_terrain_mat)
	f.apply(_water_mat)
	f.apply(_town_mat)
	_towns_on = f.on and f.towns != null
	for n in _town_nodes:
		n.multimesh = f.towns if _towns_on else null
		n.visible = _towns_on


func set_calm(on: bool) -> void:
	if _terrain_mat == null or on == _calm:
		return
	_calm = on
	_calm_ground()
	if _bld_mat != null:
		for m in [_bld_mat, _front_mat]:
			m.set_shader_parameter("spread_area", RenderLook.SPREAD_AREA_TICK * (RenderLook.SPREAD_CALM if on else 1.0))   # a stage spreads at half the pace
			m.set_shader_parameter("roof_open", RenderLook.ROOF_HOLE_TICKS / (RenderLook.SPREAD_CALM if on else 1.0))   # ... and a roof's hole opens at half the pace


## How far the town is calmed because this pane's view moves fast past it, 0 to 1 behind the fighters' line and in front of it (PaneWorld._town_run, RenderLook.CALM_FAST). Sent only when
## it changes; without Reduce flashing or the key there is none.
func set_town_run(part: Vector2, mid: float = 0.2, night: float = 0.0) -> void:
	var v: Vector2 = part if _calm and RenderSeeThrough.calm else Vector2.ZERO
	if (v == _town_run and (mid == _town_tone or v == Vector2.ZERO)) or _bld_mat == null:
		return
	_town_run = v
	_town_tone = mid
	for m in [_bld_mat, _front_mat]:
		if m != null:
			m.set_shader_parameter("calm_town", v)
			m.set_shader_parameter("calm_tone", Vector2(RenderLook.CALM_TONE * mid, lerpf(RenderLook.CALM_PANE.x, RenderLook.CALM_PANE.y, night)))
	_calm_cover(mid)


## ... and the trees, the bushes and the grass (cover.gdshaderinc), near the tone midway from the ground they stand on to the sky (RenderLook.CALM_COVER).
func _calm_cover(mid: float) -> void:
	for m in [_cover_mat, _tree_mat]:
		if m != null:
			m.set_shader_parameter("calm_town", Vector3(_town_run.x, _town_run.y, RenderLook.CALM_EARTH * mid))
			m.set_shader_parameter("calm_cover", RenderLook.CALM_COVER)
			m.set_shader_parameter("calm_tall", RenderLook.CALM_TALL)


## The ground's calm uniforms as the calm stands (set_calm, and a material made again mid-session, which would otherwise keep the
## shader's defaults until the calm next changes): a groove's glow and char, a new crater's colours spreading in, and the contrast
## knobs (RenderLook.CALM_*, each 0 (off) or its cap). The tile ground copies the ground's.
func _calm_ground() -> void:
	if _terrain_mat == null:
		return
	_terrain_mat.set_shader_parameter("heat_gain", RenderLook.HEAT_CALM if _calm else 1.0)
	_terrain_mat.set_shader_parameter("char_gain", RenderLook.CHAR_CALM if _calm else 1.0)
	_terrain_mat.set_shader_parameter("calm_ease", 1.0 if _calm else 0.0)   # a new crater's colours spread in (RenderLook.CRATER_CALM_S)
	_calm_steps()
	_terrain_mat.set_shader_parameter("calm_run", _run_sent)
	_terrain_mat.set_shader_parameter("calm_pace", _pace_sent)
	_terrain_mat.set_shader_parameter("calm_fall", _run_fall)
	_terrain_mat.set_shader_parameter("calm_own", _run_own())
	_terrain_mat.set_shader_parameter("calm_snow", RenderLook.CALM_SNOW if _calm and calm_snow_on else 0.0)
	_terrain_mat.set_shader_parameter("calm_crater", RenderLook.CALM_CRATER if _calm and calm_crater_on else 0.0)
	if _tree_mat != null:
		_tree_mat.set_shader_parameter("calm_pace", _pace_sent)
	if _cover_mat != null:
		_cover_mat.set_shader_parameter("calm_pace", _pace_sent)
		_cover_mat.set_shader_parameter("calm_snow", RenderLook.CALM_SNOW if _calm and calm_snow_on else 0.0)


## Knob A as it stands: all of it by its own switch, or as much as the split is open (set_apart).
func _calm_steps() -> void:
	_terrain_mat.set_shader_parameter("calm_step", RenderLook.CALM_STEP if _calm and (calm_step_on or _apart > 0.0) else 0.0)
	_terrain_mat.set_shader_parameter("calm_part", 1.0 if calm_step_on else _apart)


## How far the split screen is open in this half, 0 to 1 (PaneWorld.apart): knob A's share there (RenderLook.CALM_SPLIT_ON). Sent only when it changes.
func set_apart(part: float) -> void:
	var v: float = part if calm_split_on else 0.0
	if _terrain_mat == null or v == _apart:
		return
	_apart = v
	_calm_steps()


## How much of the throw's calm the ground wears (PaneWorld._throw_calm, RenderLook.CALM_THROW), and the luminance it goes toward; fall: how far it only brings down what is brighter
## (a view that moves fast, RenderLook.CALM_FAST); view: how far each kind of ground goes toward its own tone as well (CALM_EARTH_OWN). Sent only when it changes.
func set_run(part: float, mid: float, fall: float = 0.0, view: float = 0.0) -> void:
	if _terrain_mat != null and (fall != _run_fall or view != _run_view):
		_run_fall = fall
		_run_view = view
		_terrain_mat.set_shader_parameter("calm_fall", fall)
		_terrain_mat.set_shader_parameter("calm_own", _run_own())
	var v := Vector2(part * (RenderLook.CALM_THROW if _calm else RenderLook.CALM_THROW_FULL), mid if part > 0.0 else 0.0)
	if _terrain_mat == null or v == _run_sent:
		return
	_run_sent = v
	_terrain_mat.set_shader_parameter("calm_run", v)


## run_calm: the ground, the grass and the boulders on it go RenderLook.RUN_CALM (in a Pile-On RUN_CALM_PILE) of the way to their ground's middle tone, all the time or not at all. The trees are sent it too: their shader takes it for the wood of RenderCoverMeshes.CALM_WOODS alone. And the waterline is a softer one. Sent only when it changes.
func set_pace(on: bool, pile: bool) -> void:
	var v: Vector2 = (RenderLook.RUN_CALM_PILE if pile else RenderLook.RUN_CALM) if on else Vector2.ZERO
	if _terrain_mat == null or v == _pace_sent:
		return
	_pace_sent = v
	_terrain_mat.set_shader_parameter("calm_pace", v)
	for m in [_cover_mat, _tree_mat]:
		if m != null:
			m.set_shader_parameter("calm_pace", v)
	if _water_mat != null:
		_water_mat.set_shader_parameter("shore_line", _shore())
	house_calm = RenderLook.RUN_CALM_HOUSE if on and pile else 1.0
	for m in [_bld_mat, _front_mat]:
		if m != null:
			m.set_shader_parameter("calm_house", house_calm)


## The waterline's colour as it stands.
func _shore() -> Color:
	return RenderLook.RUN_CALM_SHORE if _pace_sent.x > 0.0 else RenderLook.WATER_FOAM


## calm_own as the ground's shader takes it: it multiplies y by calm_fall.
func _run_own() -> Vector2:
	return Vector2(RenderLook.CALM_EARTH, RenderLook.CALM_EARTH_OWN * minf(_run_view / maxf(_run_fall, 0.001), 1.0))


## The depth of this pane's focus plane (Camera's dolly; 0: the fighter plane): the rows' haze is measured from it.
## Sent only when it changes, so nothing is set while it stays 0.
func set_focus(z: float) -> void:
	if z == _focus_z or _bld_mat == null:
		return
	_focus_z = z
	for m in [_bld_mat, _front_mat]:
		m.set_shader_parameter("haze_focus", z)


## The world's light on this pane's layers (SkyDrive.world_at: RenderLook.WORLD_LAYERS order, each [mul, add] in linear
## light) and the share of windows lit (SkyDrive.win_at). Kept, so a material made later takes it too.
func set_world_light(world: Array, win: float) -> void:
	_wl = world
	_wl_win = win
	_apply_wl()


func _apply_wl() -> void:
	if _wl.is_empty() or _terrain_mat == null:
		return
	var by: Dictionary = {"ground": [_terrain_mat], "water": [_water_mat], "buildings": [_bld_mat, _front_mat, _town_mat], "trees": [_tree_mat, _cover_mat], "civilians": [_crowd_mat] + _crowd_mats}
	for li in range(RenderLook.WORLD_LAYERS.size()):
		for m in by.get(RenderLook.WORLD_LAYERS[li], []):
			if m != null:
				m.set_shader_parameter("wl_mul", _wl[li][0])
				m.set_shader_parameter("wl_add", _wl[li][1])
	for m in [_bld_mat, _front_mat]:
		if m != null:
			m.set_shader_parameter("wl_lit", _wl_win / RenderLook.WINDOW_LIT_SHARE)


func set_camera(p: Vector3) -> void:
	if _terrain_mat == null:
		return
	_terrain_mat.set_shader_parameter("fore_cam", p)
	_water_mat.set_shader_parameter("fore_cam", p)


## The foreground rule's reading near the lens (RenderLook.FORE_FAR): the fighter plane's lowest ground and top in
## this pane's view, and how far its camera travels along x a tick, both eased by the pane (PaneWorld._fore_low).
func set_fore_low(ground: float, top: float, sweep: float) -> void:
	if _terrain_mat == null:
		return
	for m in [_terrain_mat, _water_mat]:
		m.set_shader_parameter("fore_low", Vector2(ground, top))
		m.set_shader_parameter("fore_sweep", sweep)


static func _planet_aabb(y0: float, y1: float, z0: float, z1: float) -> AABB:
	return AABB(Vector3(-64.0, y0, z0), Vector3(SimConst.W + 128.0, y1 - y0, z1 - z0))


## Row depths from Z_FORE in front to the horizon behind, front to back: spacing ROW_STEP0 at the fighter plane,
## growing by ROW_GROWTH of the distance, with 0 and every stride boundary (either side) included.
static func ground_rows() -> Array:
	var stops: Array = []
	for t in RenderLook.STRIDES:
		if t[0] < RenderLook.FOG_FAR:
			stops.append(t[0])
	var rows: Array = [0.0]
	for side in [1.0, -1.0]:
		var end: float = RenderLook.Z_FORE if side > 0.0 else RenderLook.FOG_FAR
		var d: float = 0.0
		while d < end:
			var nd: float = minf(d + maxf(RenderLook.ROW_STEP0, d * RenderLook.ROW_GROWTH), end)
			for st in stops:
				if st > d and st < nd:
					nd = st
			d = nd
			if side > 0.0:
				rows.push_front(d)
			else:
				rows.append(-d)
	return rows


static func stride_at(z: float) -> int:
	for t in RenderLook.STRIDES:
		if absf(z) <= t[0] + 0.001:
			return int(t[1])
	return int(RenderLook.STRIDES[-1][1])


## The ground and water meshes. The rows split into runs of one column stride (finer near the fighter plane, coarser
## away from it on both sides); a boundary row belongs to both runs and, on the finer side, snaps to the coarser
## stride (UV2.y = that stride) so they meet exactly. The finest run and the middle runs are cut into chunks of
## CHUNK_COLS columns, culled by the frustum; the coarsest runs (far in front and far behind) are one light mesh.
func _make_ground_meshes() -> void:
	for job in _ground_mesh_jobs():
		_ground_mesh_job(job)


## The ground's meshes as jobs, in the order they are made: [rows, stride, sf, sl, far, c0, c1] for each run's chunks.
func _ground_mesh_jobs() -> Array:
	var rows: Array = ground_rows()
	var runs: Array = []      # [rows, stride]; neighbouring runs share their boundary row (the row at the limit)
	var start: int = 0
	for i in range(1, rows.size()):
		var a: int = stride_at(rows[i - 1])
		var b: int = stride_at(rows[i])
		if a == b:
			continue
		var bnd: int = i if b < a else i - 1
		runs.append([rows.slice(start, bnd + 1), a])
		start = bnd
	runs.append([rows.slice(start), stride_at(rows[-1])])
	var smallest: int = int(RenderLook.STRIDES[0][1])
	var largest: int = int(RenderLook.STRIDES[-1][1])
	# One mesh per run (one stride on one side of the fighter plane; the finest spans both) and per chunk, so the
	# frustum culls each band on its own: a chunk whose far rows reach the wide horizon does not draw its fine rows
	# too, and the rows in front of the camera are not drawn from behind it (Performance's frame pacing, 2026-10-22:
	# the drawn triangles followed how much of the ring the camera saw). The finest run's chunks come first
	# (near_chunks()); the coarsest runs are cut into chunks of FAR_CHUNK_COLS, their water always shown (the far rows
	# read other columns' land: far_x).
	var order: Array = []
	for k in range(runs.size()):
		if runs[k][1] == smallest:
			order.push_front(k)
		else:
			order.append(k)
	var jobs: Array = []
	for k in order:
		var st: int = runs[k][1]
		var far: bool = st == largest
		var cc: int = RenderLook.FAR_CHUNK_COLS if far else RenderLook.CHUNK_COLS
		var sf: int = runs[k - 1][1] if not far and k > 0 and runs[k - 1][1] > st else 0
		var sl: int = runs[k + 1][1] if not far and k + 1 < runs.size() and runs[k + 1][1] > st else 0
		for c0 in range(0, SimConst.NC, cc):
			jobs.append([runs[k][0], st, sf, sl, far, c0, mini(c0 + cc, SimConst.NC)])   # a partial last chunk on an arena that is not a multiple of the chunk
	return jobs


## One chunk's ground and water meshes (a job of _ground_mesh_jobs).
func _ground_mesh_job(j: Array) -> void:
	var c0: int = j[5]
	var c1: int = j[6]
	var tv: Array = [[], []]
	_grid(tv[0], c0, c1, j[0], j[1], j[2], j[3], false)
	_grid(tv[1], c0, c1, j[0], j[1], 0, 0, true)
	if tv[0].is_empty():
		return
	_terrain_meshes.append(_finish(tv[0], c0 * SimConst.COL, c1 * SimConst.COL, false))
	_water_meshes.append(_finish(tv[1], c0 * SimConst.COL, c1 * SimConst.COL, true))
	_water_cols.append_array([-1, -1] if j[4] else [c0, c1])


## A top grid (ground) or surface grid (water) over columns c0..c1 at the given stride and rows, appended to the
## vertex lists in tv = [verts, uv, uv2, colours, indices]. snap_first, snap_last: the stride the first or last row
## snaps to (0: none).
static func _grid(tv: Array, c0: int, c1: int, rows: Array, stride: int, snap_first: int, snap_last: int, water: bool) -> void:
	if tv.is_empty():
		tv.append_array([PackedVector3Array(), PackedVector2Array(), PackedVector2Array(), PackedColorArray(), PackedInt32Array()])
	var base: int = tv[0].size()
	var nr: int = rows.size()
	var ncols: int = 0
	for c in range(c0, c1 + 1, stride):
		for r in range(nr):
			var z: float = rows[r]
			var flag: float = 0.0
			if z == 0.0:
				flag = 1.0
			elif not water and r == nr - 1 and snap_last > 1:
				flag = float(snap_last)
			elif not water and r == 0 and snap_first > 1:
				flag = float(snap_first)
			tv[0].append(Vector3(float(c) * SimConst.COL, 0.0, z))
			tv[1].append(Vector2(float(c), 0.0 if water else 1.0))
			tv[2].append(Vector2(1.0, flag))
		ncols += 1
	for ci in range(ncols - 1):
		var a: int = base + ci * nr
		var b: int = a + nr
		for r in range(nr - 1):
			tv[4].append_array([a + r, a + r + 1, b + r, b + r, a + r + 1, b + r + 1])


static func _finish(tv: Array, x0: float, x1: float, water: bool) -> ArrayMesh:
	var m := _mesh(tv[0], tv[1], tv[2], tv[3], tv[4])   # tv[3], the colours, stays empty: the terrain shader reads the biome
	var z0: float = INF
	var z1: float = -INF
	for v in tv[0]:
		z0 = minf(z0, v.z)
		z1 = maxf(z1, v.z)
	var y0: float = -4000.0 * RenderLook.WS
	m.custom_aabb = AABB(Vector3(x0 - 64.0, y0, z0 - 1.0), Vector3(x1 - x0 + 128.0, 14000.0 - y0, z1 - z0 + 2.0))
	return m


static func _mesh(v: PackedVector3Array, uv: PackedVector2Array, uv2: PackedVector2Array, cols: PackedColorArray, idx: PackedInt32Array) -> ArrayMesh:
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	var nrm := PackedVector3Array()
	nrm.resize(v.size())
	nrm.fill(Vector3(0.0, 0.0, 1.0))
	arr[Mesh.ARRAY_NORMAL] = nrm
	if uv.size():
		arr[Mesh.ARRAY_TEX_UV] = uv
	if uv2.size():
		arr[Mesh.ARRAY_TEX_UV2] = uv2
	if cols.size():
		arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## custom: per-instance custom data, with instance colours too only if colors (else colours alone).
## z0, z1: the depth the instances span (default: the trees' and old props' band).
static func _multimesh(mesh: Mesh, count: int, y1: float, custom: bool = false, colors: bool = false, z0: float = RenderLook.Z_TREE_MIN * 1.5, z1: float = 100.0) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = colors or not custom
	mm.use_custom_data = custom
	mm.mesh = mesh
	mm.instance_count = count
	mm.custom_aabb = _planet_aabb(-1000.0 * RenderLook.WS, y1 * RenderLook.WS, z0, z1)
	return mm


## The standing buildings that could stand in front of anything between camera-relative x xa and xb at depth z_min
## or nearer: the candidates for this frame's occluders() calls (one bucket query for the frame). m: the widest
## clearance those calls will ask for.
func occluder_candidates(S: SimState, cam_x: float, xa: float, xb: float, z_min: float, m: float) -> Array:
	var out: Array = []
	# In a swing a building past the sim's pose reach of both fighters has a stale pose: no see-through from it until rest (the EP's ruling).
	var swinging: bool = S.frame != null and S.swing != null and S.swing.active
	var reach: float = float(SimSwing.data().poseReach) - RenderLook.TILE_POSE_MARGIN if swinging else 0.0
	for bi in WorldStructures.near(S, SimWrap.wrap(cam_x + (xa + xb) * 0.5), absf(xb - xa) * 0.5 + m):
		if _top[bi] == -INF:
			continue
		if swinging and _past_reach(S, S.buildings[bi].x, reach):
			continue
		var zd: Vector2 = _depth(S.buildings[bi])
		if zd.x + zd.y * 0.5 > z_min + 1.0:
			out.append(bi)
	return out


## The buildings among cand that stand between a camera and a point, both in this pane's space (the camera sits at
## x = 0; cam_x is its wrapped world x): every one whose box the sight line passes within m of, nearer the camera than
## the point. Their indices are added to out. skip: a building to leave out (the one a launched fighter is aimed at
## stays whole).
func occluders(S: SimState, cand: Array, eye: Vector3, cam_x: float, p: Vector3, m: float, skip: int, out: Dictionary) -> bool:
	var span: float = eye.z - p.z
	if span < 1.0:
		return false
	var any: bool = false
	for bi in cand:
		if bi == skip:
			continue
		var b = S.buildings[bi]
		var zd: Vector2 = _depth(b)
		var zf: float = zd.x + zd.y * 0.5
		var zb: float = zd.x - zd.y * 0.5
		if zf <= p.z + 1.0 or zb >= eye.z:
			continue
		# The stretch of the sight line inside the building's depth.
		var t0: float = (maxf(zb, p.z) - p.z) / span
		var t1: float = (minf(zf, eye.z) - p.z) / span
		var x0: float = p.x + (eye.x - p.x) * t0
		var x1: float = p.x + (eye.x - p.x) * t1
		var bx: float = SimWrap.sdx(cam_x, b.x)
		if maxf(x0, x1) < bx - b.w * 0.5 - m or minf(x0, x1) > bx + b.w * 0.5 + m:
			continue
		if minf(p.y + (eye.y - p.y) * t0, p.y + (eye.y - p.y) * t1) > _top[bi] + m:
			continue
		out[bi] = true
		any = true
	return any


## see-through (RenderSeeThrough): the buildings between the lens and any of pts as the tile ground draws them, bent and turned (tg.bent_place,
## the shader's globe_dir: a swing's turn moves a building's place on the screen from where its plan has it). The same box test as occluders,
## on the building's place in the view, its footprint turned with it. Added to out. skip: buildings to leave out (an aimed one stays whole).
## One the fighters' line runs through (a wall, ADR 0015) is in the way only of a body it covers (GHOST_ON_LINE), and with gaps (pts stand between two
## fighters, not on one) never: it hides neither, and it is the wall they stand against. Its half behind the line stays solid (GHOST_CUT).
## among: only these are looked at (in_way), and one the line runs through counts only when its box as drawn covers the body (covers): its shadow on the axes is wider when it stands at an angle.
func occluders_bent(S: SimState, tg, eye: Vector3, cam_x: float, pts: Array, m: float, skip: Array, out: Dictionary, gaps: bool = false, among = null) -> void:
	if pts.is_empty():
		return
	var exact: bool = among != null
	for bi in (among if exact else (_laid_near(S, cam_x, 4000.0) if RenderTileGround.on else WorldStructures.near(S, cam_x, 4000.0))):
		if _reach_top(bi) == -INF or skip.has(bi) or out.has(bi):
			continue
		var b = S.buildings[bi]
		var zd: Vector2 = _depth(b)
		var gp: Vector2 = Vector2(b.g.x, b.g.z) if RenderTileGround.on else Vector2(b.x, zd.x)   # where it is drawn from: its laid place on the tile ground
		var bx: float = SimWrap.sdx(cam_x, gp.x)
		var pl: Vector2 = tg.bent_place(bx, gp.y)
		var ax: Vector2 = (tg.bent_place(bx + 50.0, gp.y) - pl).normalized()   # its own x in the view: the footprint turned with it
		var hx: float = 0.5 * (absf(ax.x) * b.w + absf(ax.y) * zd.y)
		var hz: float = 0.5 * (absf(ax.y) * b.w + absf(ax.x) * zd.y)
		var zf: float = pl.y + hz
		var zb: float = pl.y - hz
		var down: float = maxf((fore_down.get(bi, Vector2.ZERO) as Vector2).x, 0.0)   # (one that is gone counts at its full height: it comes back as see-through as it would have been)
		for p in pts:
			var q: Vector3 = p
			var span: float = eye.z - q.z
			if span < 1.0 or zf <= q.z + 1.0 or zb >= eye.z:
				continue
			var on_line: bool = zb < q.z
			if on_line and gaps:
				continue
			if on_line and exact:
				if covers(S, tg, eye, cam_x, bi, [p], RenderLook.OWN_NEAR):
					out[bi] = true
					break
				continue
			var mm: float = minf(m, RenderLook.GHOST_ON_LINE) if on_line else m
			var t0: float = (maxf(zb, q.z) - q.z) / span
			var t1: float = (minf(zf, eye.z) - q.z) / span
			var x0: float = q.x + (eye.x - q.x) * t0
			var x1: float = q.x + (eye.x - q.x) * t1
			if maxf(x0, x1) < pl.x - hx - mm or minf(x0, x1) > pl.x + hx + mm:
				continue
			if minf(q.y + (eye.y - q.y) * t0, q.y + (eye.y - q.y) * t1) > _reach_top(bi) - down + mm:
				continue
			out[bi] = true
			break


## How far a building reaches from its place on the plan, any way it's turned: its parts and how far back it's drawn.
func _half_of(b, bi: int) -> float:
	var s: Vector4 = _sides[bi] if bi < _sides.size() else Vector4(-0.5 * b.w, 0.5 * b.w, -0.5 * _depth(b).y, 0.5 * _depth(b).y)
	return maxf(-s.x, s.y) + maxf(-s.z, s.w) + (_back[bi] if bi < _back.size() else 0.0)


## The buildings that can be in the way of any of pts: those whose middle, as the tile ground draws them, is no further from the stretch between the lens and the points than half their size and
## STUB_MARGIN. One walk over the part of the town that is drawn there, a frame, for all the questions after it: the stretch is turned back onto the plan the buildings are kept by. (Looked for round the
## camera's own place on the plan, a house was missed once the line had turned and the fight had gone on along it.)
func in_way(S: SimState, tg, eye: Vector3, cam_x: float, pts: Array) -> Array:
	var out: Array = []
	if pts.is_empty():
		return out
	var lo := Vector2(eye.x, INF)
	var hi := Vector2(eye.x, eye.z)
	for p in pts:
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.z))
		hi = Vector2(maxf(hi.x, p.x), hi.y)
	_laid_near(S, cam_x, 0.0)   # (the index is made, and the widest building known)
	var r: float = tg._reff if tg._reff > 0.0 else tg.field.R
	var far: float = 0.5 * (hi - lo).length() + RenderLook.STUB_MARGIN + _gx_half
	var mid: Vector2 = tg.plan_place(0.5 * (lo.x + hi.x), 0.5 * (lo.y + hi.y))
	var wide: float = minf(far / maxf(cos((absf(mid.y) + far) / r), 0.05), 0.5 * SimConst.W - 1.0)   # (a length along the line spans more of it the further off it lies)
	for bi in (_laid_near(S, cam_x + mid.x, wide) if RenderTileGround.on else WorldStructures.near(S, cam_x, 4000.0)):
		if _reach_top(bi) == -INF:
			continue
		var b = S.buildings[bi]
		var zd: Vector2 = _depth(b)
		var gp: Vector2 = Vector2(b.g.x, b.g.z) if RenderTileGround.on else Vector2(b.x, zd.x)
		var bx: float = SimWrap.sdx(cam_x, gp.x)
		var half: float = _half_of(b, bi)
		if RenderTileGround.on and absf(gp.y - mid.y) > far:
			continue
		var pl: Vector2 = tg.bent_place(bx, gp.y)
		if pl.y + half < lo.y or pl.y - half > hi.y or pl.x + half + RenderLook.STUB_MARGIN < lo.x or pl.x - half - RenderLook.STUB_MARGIN > hi.x:
			continue
		out.append(bi)
	return out


## Does building bi, as the tile ground draws it (bent, turned and standing at its own angle), stand between the lens and any of pts? The sight line to one of them passes through one of its
## parts, or within m of the part's sides or its top. A point in front of it, or beside it with nothing of it in the way, is not covered. The box round all its parts (_sides), where it is drawn (_back), is
## asked first: with the sim's plain one a wing or an eave hid a player and nothing opened, and with that box alone its eaves counted as walls down to the street. wide: more room at its sides alone.
func covers(S: SimState, tg, eye: Vector3, cam_x: float, bi: int, pts: Array, m: float, wide: float = 0.0) -> bool:
	var b = S.buildings[bi]
	if _reach_top(bi) == -INF:
		return false
	var zd: Vector2 = _depth(b)
	var gp: Vector2 = Vector2(b.g.x, b.g.z) if RenderTileGround.on else Vector2(b.x, zd.x)
	if RenderTileGround.on and bi < _back.size():
		gp.y -= _back[bi]
	var bx: float = SimWrap.sdx(cam_x, gp.x)
	var down: float = maxf((fore_down.get(bi, Vector2.ZERO) as Vector2).x, 0.0)
	var foot: float = WorldStructures.baseY(S, b) - down
	var tall: float = _reach_top(bi) - down - foot
	var o: Vector3 = tg.bent_at(bx, foot, gp.y)
	var up: Vector3 = (tg.bent_at(bx, foot + 100.0, gp.y) - o).normalized()
	var ax: Vector3 = tg.bent_at(bx + 50.0, foot, gp.y) - o
	ax = (ax - up * ax.dot(up)).normalized()
	var az: Vector3 = ax.cross(up)
	var side: Vector4 = _sides[bi] if bi < _sides.size() else Vector4(-0.5 * b.w, 0.5 * b.w, -0.5 * zd.y, 0.5 * zd.y)
	var lo := Vector3(side.x - m - wide, minf((_foot[bi].x if not RenderCollapse.footing or is_nan(float(_low[bi])) else float(_low[bi])) - down - foot, 0.0) - m, side.z)   # (its walls go down to the lowest ground under it, or the earth under it does)
	var hi := Vector3(side.y + m + wide, tall + m, side.w)
	if _air.has(bi):   # (its tiers lean out over the street)
		var at: float = (_air[bi] as AABB).position.x - gp.x
		lo.x = minf(lo.x, at - m)
		hi.x = maxf(hi.x, at + (_air[bi] as AABB).size.x + m)
	var e := Vector3((eye - o).dot(ax), (eye - o).dot(up), (eye - o).dot(az))
	var ps: Array = _parts[bi] if not _air.has(bi) else []   # (its tiers are one box: he is behind the space they span)
	for p in pts:
		var v: Vector3 = (p as Vector3) - o
		var a := Vector3(v.dot(ax), v.dot(up), v.dot(az))
		if not _through(a, e, lo, hi):
			continue
		if ps.is_empty():
			return true
		for j in range(ps.size()):   # its eaves are wider than its walls, and between a house and its wing there is nothing
			var sp: Array = _stands[bi][1][j]
			if sp.is_empty():
				continue
			var mid := Vector2(float(ps[j][RenderShapes.X]), float(ps[j][RenderShapes.Z]))
			var half := Vector2(0.5 * float(ps[j][RenderShapes.W]), 0.5 * float(ps[j][RenderShapes.D]))
			var y0: float = lo.y if float(sp[0]) <= 0.0 else float(sp[0]) - float(_stands[bi][0]) - m
			if _through(a, e, Vector3(mid.x - half.x - m - wide, y0, mid.y - half.y), Vector3(mid.x + half.x + m + wide, float(sp[1]) - float(_stands[bi][0]) + m, mid.y + half.y)):
				return true
	return false


## Does the straight line from a to e pass through the box from lo to hi?
static func _through(a: Vector3, e: Vector3, lo: Vector3, hi: Vector3) -> bool:
	var t0: float = 0.0
	var t1: float = 1.0
	for k in range(3):
		var run: float = e[k] - a[k]
		if absf(run) < 1.0e-6:
			if a[k] < lo[k] or a[k] > hi[k]:
				return false
			continue
		var u: float = (lo[k] - a[k]) / run
		var w: float = (hi[k] - a[k]) / run
		t0 = maxf(t0, minf(u, w))
		t1 = minf(t1, maxf(u, w))
	return t0 < t1


## The highest a building reaches as drawn: its roof, or the top of its tiers still in the air (RenderCollapse) when that is higher or nothing of it stands. -INF: nothing of it is there.
func _reach_top(bi: int) -> float:
	if not RenderSeeThrough.own:
		return _top[bi]
	return maxf(_ridge[bi], (_air[bi] as AABB).end.y) if _air.has(bi) else _ridge[bi]


## The instances building bi is drawn by: its parts, and its tiers in the air.
func _drawn_by(bi: int) -> PackedInt32Array:
	return _inst[bi] + PackedInt32Array((_coll[bi][1] as Dictionary).values()) if _coll.has(bi) else _inst[bi]


## A falling tier opens for a body as the house it's of: it has the house's texel in this pane's stub_tex from the frame it breaks off, and is whole again once it's given back to the pool. (With the pool's own it was solid in front of whoever stood behind it.) Before set_stubs.
func _tiers_share(changed: Array) -> void:
	if _tier_is.is_empty() and _coll.is_empty():
		return
	for key in _tier_is.keys():
		var c = _coll.get(_tier_is[key])
		if c == null or not (c[1] as Dictionary).values().has(key.y) or (1 if _row0[_tier_is[key]] >= 0 else 0) != key.x:
			var img: Image = (_stub_tex0 if key.x == 1 else _stub_tex)[0]
			img.set_pixelv(inst_xy(key.y, 0, 1), Color(STUB_WHOLE, 0.0, OPEN_OFF, 0.0))
			changed[key.x] = true
			_tier_is.erase(key)
	if not RenderSeeThrough.own:
		return
	for bi in _coll:
		var row: int = 1 if _row0[bi] >= 0 else 0
		var im: Image = (_stub_tex0 if row == 1 else _stub_tex)[0]
		for kk in (_coll[bi][1] as Dictionary).values():
			var key := Vector2i(row, kk)
			if not _tier_is.has(key):
				_tier_is[key] = bi
				im.set_pixelv(inst_xy(kk, 0, 1), im.get_pixelv(inst_xy(_inst[bi][0], 0, 1)))
				changed[row] = true


## Each player's own hole (RenderSeeThrough.own): how far each building in front of them is open for them, for the shader (stub_tex's a: the first hole's share in 255ths, the second's times 256).
## pts: for each of the pane's holes the points of its body that must be seen, or none. A building asked for opens over OWN_IN_S and closes OWN_OUT_S after OWN_HOLD_S without an ask. After set_stubs.
func set_own(S: SimState, tg, eye: Vector3, cam_x: float, pts: Array, among: Array) -> void:
	var now: float = tick_time(S)
	var snap: bool = _own_t < 0.0
	var dt: float = clampf(now - _own_t, 0.0, 0.1) if not snap else 1.0e3
	_own_t = now
	if _own_sent != 1.0:
		_own_sent = 1.0
		for m in [_bld_mat, _front_mat]:
			m.set_shader_parameter("hole_own", 1.0)
	for bi in among:
		var had: Array = _own.get(bi, [])
		for k in range(pts.size()):
			if pts[k].is_empty():
				continue
			var way: bool = covers(S, tg, eye, cam_x, bi, pts[k], RenderLook.OWN_NEAR)
			if way or (not had.is_empty() and float(had[2 + k]) >= 0.0 and now - float(had[4 + k]) < RenderLook.OWN_KEEP_S and covers(S, tg, eye, cam_x, bi, pts[k], RenderLook.OWN_KEEP)):
				if had.is_empty():
					had = [0.0, 0.0, -1.0, -1.0, -1.0, -1.0]
					_own[bi] = had
				had[2 + k] = now + RenderLook.OWN_HOLD_S
				if way:
					had[4 + k] = now
	var changed: Array = [false, false]
	for bi in _own.keys():
		var e: Array = _own[bi]
		for k in range(2):
			if now < float(e[2 + k]):
				e[k] = minf(float(e[k]) + dt / RenderLook.OWN_IN_S, 1.0)
			else:
				e[k] = maxf(float(e[k]) - dt / RenderLook.OWN_OUT_S, 0.0)
				if e[k] <= 0.0:
					e[2 + k] = -1.0
		var a: float = roundf(255.0 * float(e[0])) + 256.0 * roundf(255.0 * float(e[1]))
		if e[0] <= 0.0 and e[1] <= 0.0:
			_own.erase(bi)
		_own_write(bi, a, changed)
	_own_up(changed)


## ... and none: see-through is off, or nothing is to be opened.
func no_own() -> void:
	if _own_sent == 0.0:
		return
	_own_sent = 0.0
	_own_t = -1.0
	var changed: Array = [false, false]
	for bi in _own:
		_own_write(bi, 0.0, changed)
	_own.clear()
	_own_up(changed)
	for m in [_bld_mat, _front_mat]:
		m.set_shader_parameter("hole_own", 0.0)


func _own_write(bi: int, a: float, changed: Array) -> void:
	var row0: bool = _row0[bi] >= 0
	var img: Image = (_stub_tex0 if row0 else _stub_tex)[0]
	for k in (_drawn_by(bi) if RenderSeeThrough.own else _inst[bi]):
		var px: Color = img.get_pixelv(inst_xy(k, 0, 1))
		if px.a != a:
			img.set_pixelv(inst_xy(k, 0, 1), Color(px.r, px.g, px.b, a))
			changed[1 if row0 else 0] = true


func _own_up(changed: Array) -> void:
	if changed[0]:
		(_stub_tex[1] as ImageTexture).update(_stub_tex[0])
	if changed[1]:
		(_stub_tex0[1] as ImageTexture).update(_stub_tex0[0])


## see-through: whether a building stands in this pane's picture, by its box as the tile ground draws it (occluders_bent's): half is the view's half
## width on the fighters' line. One nearer the lens than RenderSeeThrough.lens_clear is not drawn.
func in_picture(S: SimState, tg, bi: int, eye: Vector3, cam_x: float, half: float) -> bool:
	var b = S.buildings[bi]
	var zd: Vector2 = _depth(b)
	var gp: Vector2 = Vector2(b.g.x, b.g.z) if RenderTileGround.on else Vector2(b.x, zd.x)
	var bx: float = SimWrap.sdx(cam_x, gp.x)
	var pl: Vector2 = tg.bent_place(bx, gp.y)
	var ax: Vector2 = (tg.bent_place(bx + 50.0, gp.y) - pl).normalized()
	var hz: float = 0.5 * (absf(ax.y) * b.w + absf(ax.x) * zd.y)
	if eye.z - pl.y - hz < RenderSeeThrough.lens_clear():
		return false
	var wide: float = half * (eye.z - pl.y + hz) / maxf(eye.z, 1.0)   # the view's half width at its far side
	return absf(pl.x - eye.x) < wide + 0.5 * (absf(ax.x) * b.w + absf(ax.y) * zd.y)


## see-through: the buildings on the ground the near rule holds down between the lens and the fight (RenderTileGround.house_fore). Every building stands with see-through on, and one on a hill
## the rule had taken out of the picture hung in the sky with nothing under it (a tier 4 throw on planet 7, 2026-12-23). One whose ground is held down a little comes down with it; one whose
## hill goes, goes with it, at once, with a margin each way and a second between, so it can't blink (RenderLook.HOUSE_LEFT, HOUSE_STAY): one not in the picture yet is settled by the middle. Never one
## a fighter can touch: it must be wholly in front of the line (HOUSE_LINE), and away from every body, one off the line too (HOUSE_BODY). bodies: [place in the view, its speed along x].
## Once a frame, before set_stubs, which writes each one's place in the list beside its see-through share.
func fore_houses(S: SimState, tg, eye: Vector3, cam_x: float, half: float, bodies: Array) -> void:
	if tg == null and _fore_at.is_empty():
		return   # see-through is off: nothing to do
	var skip: bool = _stub_t < 0.0 or absi(S.tick - _fore_tick) > 2 or absf(SimWrap.sdx(_fore_seen, cam_x)) > 600.0   # a cut, or a pane that was away: nothing carries over
	_fore_tick = S.tick
	_fore_seen = cam_x
	var was: Dictionary = {} if skip else _fore_was
	var had: Dictionary = fore_down
	_fore_was = {}
	fore_down = {}
	var by := {}   # ... and how far each one's foot goes down in the picture
	var hold: Array = tg.house_hold() if tg != null else []
	if not hold.is_empty():
		_fore_look(S, tg, eye, cam_x, half, skip)
		_bases_seen(S)
		var wide: bool = eye.z > RenderLook.HOUSE_WIDE
		var every: int = ceili(float(_fore_list.size()) / 300.0) if wide and not skip else 1
		for at in range(_fore_list.size()):
			var bi: int = _fore_list[at]
			if _top[bi] == -INF:
				if _coll.has(bi) and int(was.get(bi, 0)) > 0:   # brought down while it was gone: its tiers in the air stay gone with it, or floors of a house that wasn't there come into the picture
					_fore_was[bi] = was[bi]
					fore_down[bi] = Vector2(-1.0, 0.0)
				continue
			if every > 1 and (at + S.tick) % every != 0 and was.has(bi):
				_fore_was[bi] = was[bi]
				if had.has(bi):
					fore_down[bi] = had[bi]
					by[bi] = _fore_by.get(bi, 0.0)
				continue
			var hd: float = _fore_hd[bi]
			var pl: Vector2 = tg.chart(_fore_dirs[bi])
			var off: float = eye.z - pl.y + hd   # its far side from the lens
			var out: float = absf(pl.x - eye.x) - half * off / maxf(eye.z, 1.0) - hd   # how far out of the picture
			if pl.y + hd <= 0.0 or off <= 0.0 or out > 300.0:
				continue   # behind the line, behind the lens, or well out of it
			var b = S.buildings[bi]
			var dp: float = _depth(b).y
			var bx: float = SimWrap.sdx(cam_x, b.g.x)
			var base: float = _base_y(S, b, bi)
			var hf: Vector3 = tg.house_fore(hold, pl, bx, b.g.z, b.w, dp, base, wide, _places(S, b, bi, dp) if base_keep and bi < _ft_dirs.size() else PackedVector3Array())
			var old: int = int(was.get(bi, -1)) if fore_margin and out <= 0.0 else -1   # -1: one the picture doesn't show yet
			var k: float = 0.5 if old < 0 else (1.0 if old == 0 else 0.0)
			var st: int = 0
			if hf.z >= lerpf(RenderLook.HOUSE_LINE.x, RenderLook.HOUSE_LINE.y, k):
				var most: Vector2 = RenderLook.HOUSE_LEFT.max(RenderLook.HOUSE_LEFT_H * (_top[bi] - base))
				st = 1 if hf.x >= lerpf(most.x, most.y, k) else 0
				if old >= 0 and st != mini(old, 1) and (absi(S.tick - int(_fore_turned.get(bi, -1000))) < RenderLook.HOUSE_STAY or (old == 1 and absi(S.tick - _fore_full) < RenderLook.HOUSE_STAY)):
					st = mini(old, 1)
				if st == 1 and _body_near(tg, b, dp, bx, pl, bodies, lerpf(RenderLook.HOUSE_BODY.x, RenderLook.HOUSE_BODY.y, k)):
					st = 0
			var room: float = eye.z - pl.y - 0.5 * dp - RenderSeeThrough.lens_clear()   # too near the lens it isn't drawn (globe_tower): with a margin too
			if room < 0.0:
				st = 2
			elif st == 0 and old > 0 and room < RenderLook.HOUSE_LENS and hf.z >= RenderLook.HOUSE_LINE.x and not _body_near(tg, b, dp, bx, pl, bodies, RenderLook.HOUSE_BODY.x):
				st = 2   # (one back on its hill waits for the lens as well)
			if old >= 0 and mini(old, 1) != mini(st, 1):
				_fore_turned[bi] = S.tick
			_fore_was[bi] = st
			if st > 0:
				fore_down[bi] = Vector2(-1.0, 0.0)
			elif (base - hf.y) * 700.0 > (2.0 if wide else 1.0) * off:   # (under a pixel it stands as it is, in a wide view two)
				fore_down[bi] = Vector2(hf.x, hf.y - (hd if wide else 0.0))   # (in a wide view it isn't looked at every frame: its foot goes on under the ground)
				by[bi] = (base - hf.y) / off + (10.0 if hf.z < RenderLook.HOUSE_LINE.x else 0.0) + (5.0 if int(_fore_at.get(bi, FORE_PLACES + 1)) <= FORE_PLACES else 0.0)   # (one on the line first, it never goes; then those with a place)
	# Their places in the shader's list: one past its end for all that are gone; the rest keep theirs while they are held, and when there are more than it has room for, those on the line, those that have one, and then those whose foot goes down the most in the picture.
	var ask: Array = fore_down.keys().filter(func(q): return fore_down[q].x >= 0.0)
	if ask.size() > FORE_PLACES:
		_fore_full = S.tick
		ask.sort_custom(func(p, q): return by[p] > by[q])
		for bi in ask.slice(FORE_PLACES):   # (only the widest views have so many) the rest go with their ground, those near nobody
			var b = S.buildings[bi]
			if by[bi] < 10.0 and not _body_near(tg, b, _depth(b).y, SimWrap.sdx(cam_x, b.g.x), tg.chart(_fore_dirs[bi]), bodies, RenderLook.HOUSE_BODY.y):
				fore_down[bi] = Vector2(-1.0, 0.0)
				_fore_was[bi] = 1
				_fore_turned[bi] = S.tick
			else:
				fore_down.erase(bi)
	_fore_by = by
	var free: Array = range(FORE_PLACES, 0, -1)
	for bi in _fore_at.keys():
		if not fore_down.has(bi) or (fore_down[bi].x < 0.0) != (_fore_at[bi] > FORE_PLACES):
			_fore_at.erase(bi)
			_stub_live[bi] = true   # (set_stubs writes its new place, or that it has none)
		else:
			free.erase(_fore_at[bi])
	var vals := PackedVector2Array()
	vals.resize(FORE_PLACES)
	for bi in fore_down:
		var gone: bool = fore_down[bi].x < 0.0
		if not _fore_at.has(bi):
			_fore_at[bi] = FORE_PLACES + 1 if gone else free.pop_back()
			_stub_live[bi] = true
		if not gone:
			vals[_fore_at[bi] - 1] = fore_down[bi]
	if vals != _fore_sent:
		_fore_sent = vals
		for m in [_bld_mat, _front_mat]:
			m.set_shader_parameter("house_fore", vals)


## The buildings fore_houses looks at: those in front of the fight, found again every 12 ticks or as the view moves on.
func _fore_look(S: SimState, tg, eye: Vector3, cam_x: float, half: float, fresh: bool) -> void:
	var turn: Vector3 = tg._m_sent.z
	if not (fresh or absi(S.tick - _fore_scan) > 12 or absf(SimWrap.sdx(_fore_x, cam_x)) > 200.0 or eye.z > _fore_z * 1.1 or turn.distance_squared_to(_fore_turn) > 4.0e-4):
		return
	_fore_scan = S.tick
	_fore_x = cam_x
	_fore_z = eye.z
	_fore_turn = turn
	if _fore_dirs.size() != S.buildings.size():
		_fore_dirs.resize(S.buildings.size())
		_fore_hd.resize(S.buildings.size())
		for bi in range(S.buildings.size()):
			_fore_hd[bi] = 0.5 * (S.buildings[bi].w + _depth(S.buildings[bi]).y)
			_fore_dirs[bi] = tg.field.dir_at(S.buildings[bi].g.x, S.buildings[bi].g.z, S.frame0)
	_fore_list.clear()
	var r: float = tg._reff if tg._reff > 0.0 else tg.field.R
	var sd: Vector3 = tg._sd
	var pv: Vector3 = tg._pv
	var lo: float = -900.0 / r   # (a building's own half depth and the way the view goes before the next look)
	var hi: float = sin(minf((1.1 * eye.z + 900.0) / r, 0.5 * PI))
	var near: float = cos(minf((Vector2(half, eye.z).length() + 1200.0) / r, PI))
	for bi in range(_fore_dirs.size()):
		var y: float = _fore_dirs[bi].dot(sd)
		if y > lo and y <= hi and _fore_dirs[bi].dot(pv) > near:
			_fore_list.append(bi)


## Whether any body is near a building, or will be in HOUSE_AHEAD_S as it flies: within room of its box as drawn (pl its middle, turned with the view).
func _body_near(tg, b, dp: float, bx: float, pl: Vector2, bodies: Array, room: float) -> bool:
	var ax: Vector2 = (tg.bent_place(bx + 50.0, b.g.z) - pl).normalized()
	var hx: float = 0.5 * (absf(ax.x) * b.w + absf(ax.y) * dp) + room
	var hz: float = 0.5 * (absf(ax.y) * b.w + absf(ax.x) * dp) + room
	for q in bodies:
		var x1: float = q[0].x + float(q[1]) * RenderLook.HOUSE_AHEAD_S
		if absf(q[0].z - pl.y) < hz and maxf(q[0].x, x1) > pl.x - hx and minf(q[0].x, x1) < pl.x + hx:
			return true
	return false


## see-through: the buildings whose laid place (b.g, where the tile ground draws them from) lies within r of x along the laid line, by an
## index made once a match (the sim's own index is by its pose, which a swing leaves stale past its reach).
func _laid_near(S: SimState, x: float, r: float) -> Array:
	var n: int = S.buildings.size()
	if _gx_of != S or _gx_i.size() != n:
		_gx_of = S
		var pairs: Array = []
		for bi in range(n):
			pairs.append([SimWrap.wrap(float(S.buildings[bi].g.x)), bi])
		pairs.sort_custom(func(a, b): return a[0] < b[0])
		_gx_v = PackedFloat64Array()
		_gx_i = PackedInt32Array()
		_gx_half = 0.0
		for bi in range(n):
			_gx_half = maxf(_gx_half, _half_of(S.buildings[bi], bi))
		for p in pairs:
			_gx_v.append(p[0])
			_gx_i.append(p[1])
	var out: Array = []
	if n == 0:
		return out
	var lo: float = SimWrap.wrap(x - r)
	var hi: float = SimWrap.wrap(x + r)
	var spans: Array = [[lo, hi]] if lo <= hi else [[lo, SimConst.W], [0.0, hi]]
	for sp in spans:
		var k: int = _gx_v.bsearch(float(sp[0]))
		while k < n and _gx_v[k] <= float(sp[1]):
			out.append(_gx_i[k])
			k += 1
	return out


## The clock the occlusion and the lane cue ease on: the sim's ticks, frozen ones included. It runs through a hit-stop
## and a pausing set piece (Q10: the camera moves then, so a building newly in the way must still open), and stands
## still while the player has the game paused.
static func tick_time(S: SimState) -> float:
	return float(S.tick) * SimConst.DT


## Per frame, per pane: cut the buildings in `want` down to low stubs and let the others stand again, eased on tick
## time (RenderLook.STUB_*). building.gdshader lowers every vertex of a cut building to the height in stub_tex, so the
## box sinks to a solid stub with its own top.
## soft: the buildings the foreground row's patch lowers and how far (0 to 1; PaneWorld._row0_patch). They sink over
## PATCH_SINK_S and stand again over PATCH_RISE_S, and none stands again until PATCH_HOLD_S after the last of them
## sank (Camera's rule: a sink and a stand within a second are a flash).
## gone: the buildings too near the lens to draw at all (Camera's near-clip rule; they are in `soft` at 1 as well):
## each sinks on from its stub to under its footing, at the same pace.
func set_stubs(S: SimState, want: Dictionary, soft: Dictionary = {}, gone: Dictionary = {}) -> void:
	var now: float = tick_time(S)
	var snap: bool = _stub_t < 0.0
	var dt: float = clampf(now - _stub_t, 0.0, 0.1) if not snap else 1.0e3
	_stub_t = now
	for bi in want:
		_stub_live[bi] = true
	for bi in soft:
		if float(soft[bi]) > 0.0:
			_stub_live[bi] = true
	for bi in gone:
		_stub_live[bi] = true
	var changed: Array = [false, false]
	_tiers_share(changed)
	var done: Array = []
	for bi in _stub_live:
		var cut: bool = want.has(bi)
		var v: float = _stub[bi]
		if cut or not (soft.has(bi) or _stub_hold.has(bi)):
			v = move_toward(v, 1.0 if cut else 0.0, dt / (RenderLook.STUB_IN_S if cut else RenderLook.STUB_OUT_S))
		else:
			var target: float = float(soft.get(bi, 0.0))
			if target > v:
				v = move_toward(v, target, dt / RenderLook.PATCH_SINK_S)
				_stub_hold[bi] = now + RenderLook.PATCH_HOLD_S
				_sink_last = now
			elif target < v and (snap or (now >= float(_stub_hold.get(bi, -1.0)) and (RenderSeeThrough.own or now >= _sink_last + RenderLook.PATCH_HOLD_S))):   # (own: each closes on its own hold. While any other opened they all stood open, a whole street in a moving fight)
				v = move_toward(v, target, dt / RenderLook.PATCH_RISE_S)
			if v <= 0.0:
				_stub_hold.erase(bi)
		_stub[bi] = v
		var y: float = STUB_WHOLE
		if v <= 0.0:
			done.append(bi)
			_gone.erase(bi)
		elif not cut and not gone.has(bi) and not _gone.has(bi) and _reach_top(bi) > -INF:
			# see-through (docs/rendering/pending/see-through): what the patch or the near-clip's stub takes out of the way is not sunk (it read as
			# the building collapsing, Orb's playtest 6): it stands, its footing solid and the rest drawn see-through (building.gdshader). Nearer
			# the lens than NEAR_CLIP.x (gone) it still goes under its footing, below, so the lens never stands inside its walls.
			y = GHOST_BASE + 1000.0 * (v * v * (3.0 - 2.0 * v))
		elif _top[bi] > -INF:
			var top: float = _top[bi]
			var low: float = minf(top, top - WorldStructures.curH(S.buildings[bi]) + RenderLook.STUB_H)
			if gone.has(bi) or _gone.has(bi):
				# Past its stub: on down, under its footing (and back up when it is no longer too near).
				var g: float = move_toward(float(_gone.get(bi, 0.0)), 1.0 if gone.has(bi) and v >= 1.0 else 0.0, (dt if not snap else 1.0e3) / RenderLook.PATCH_SINK_S)
				if g > 0.0:
					_gone[bi] = g
					low = lerpf(low, top - WorldStructures.curH(S.buildings[bi]) - RenderLook.NEAR_SINK, g * g * (3.0 - 2.0 * g))
				else:
					_gone.erase(bi)
			y = lerpf(top, low, v * v * (3.0 - 2.0 * v))
		if y >= GHOST_BASE and _fore_at.has(bi):   # on ground held down for the view: its place in the list, with its see-through share (fore_houses)
			y = GHOST_BASE + 2000.0 * float(_fore_at[bi]) + (0.0 if y == STUB_WHOLE else y - GHOST_BASE)
		var row0: bool = _row0[bi] >= 0
		var st: Array = _stub_tex0 if row0 else _stub_tex
		for k in (_drawn_by(bi) if RenderSeeThrough.own else _inst[bi]):   # every part of the building is cut down with it, and its tiers in the air
			var px: Color = (st[0] as Image).get_pixelv(inst_xy(k, 0, 1))
			if absf(px.r - y) > 0.01:
				(st[0] as Image).set_pixelv(inst_xy(k, 0, 1), Color(y, px.g, px.b, px.a))
				changed[1 if row0 else 0] = true
	for bi in done:
		_stub_live.erase(bi)
	if changed[0]:
		(_stub_tex[1] as ImageTexture).update(_stub_tex[0])
	if changed[1]:
		(_stub_tex0[1] as ImageTexture).update(_stub_tex0[0])


## The next set_stubs jumps to its targets instead of easing (for tools that pose a frame).
func snap_stubs() -> void:
	_stub_t = -1.0
	_own_t = -1.0


## Whether building b has a lobby to open in this match (RenderLook.OPEN_*): only with depth on, a tower by its shape
## and by its floors as built, so a building is of one kind for the whole match.
static func opens(S: SimState, b) -> bool:
	return S.depthOn and int(b.floors) >= RenderLook.OPEN_FLOORS_MIN and RenderShapes.has_lobby(str(b.shape))


## The same for a building of this pane's world, by its index.
func opens_floors(bi: int) -> bool:
	return bi >= 0 and bi < _open_kind.size() and _open_kind[bi] == 1


## Whether building bi is a tall building in a match with depth on (a tower with a lobby, or a tall building without
## one: a stack, a lighthouse, a hall, a chapel). No tall building is sunk to a stub there.
func stands_tall(bi: int) -> bool:
	return bi >= 0 and bi < _open_kind.size() and _open_kind[bi] != 0


## How many floors tall building b's lobby is: one double-height storey, and on a tower of OPEN_TALL floors or more as
## many floors as reach OPEN_LOBBY_H.
static func lobby_floors(b) -> int:
	var floors: int = maxi(int(b.floors), 1)
	var n: int = RenderLook.OPEN_LOBBY_FLOORS
	if floors >= RenderLook.OPEN_TALL:
		n = clampi(int(ceil(RenderLook.OPEN_LOBBY_H / maxf(b.h / float(floors), 1.0))), RenderLook.OPEN_LOBBY_FLOORS, RenderLook.OPEN_LOBBY_MAX)
	return maxi(1, mini(n, floors - 1))


## Building bi's lobby as it stands in this pane's world: its floor and its top (world y), or ZERO when the building is
## not drawn. Its ceiling is OPEN_BEAM under the top.
func lobby_span(S: SimState, bi: int) -> Vector2:
	if _top[bi] == -INF:
		return Vector2.ZERO
	var b = S.buildings[bi]
	var foot: float = _top[bi] - WorldStructures.curH(b)
	return Vector2(foot, foot + float(lobby_floors(b)) * b.h / float(maxi(int(b.floors), 1)))


## Whether building b may have its lobby open now. Always: standing, with none of the lobby's own floors cleared by a
## brunt (a tunnel there is the tower's damage, and shows as one). With RenderLook.OPEN_DAMAGED off (as committed in
## 60f82149; Orb has the question) also undamaged and whole. With it on a damaged tower's lobby opens and shows its
## stage (building.gdshader). Otherwise the patch shows the fight through the tower.
static func lobby_ok(b) -> bool:
	var need: int = (1 << lobby_floors(b)) - 1
	if not b.alive or (int(b.fmask) & need) != need:
		return false
	return RenderLook.OPEN_DAMAGED or (WorldStructures.stage(b) == 0 and b.fmask == (1 << int(b.floors)) - 1)


## The share of building bi's lobby that is open in this pane (0 to 1).
func lobby_share(bi: int) -> float:
	return float(_open[bi][0]) if _open.has(bi) else 0.0


## Tower bi's share of the patch in this pane (0 to 1): the see-through window on it, when the fight is above its
## lobby's ceiling or it is not whole.
func patch_share(bi: int) -> float:
	return float(_open[bi][1]) if _open.has(bi) else 0.0


## Whether the patch cuts building bi in this pane: any building without a lobby, and a tower by its share.
func takes_patch(bi: int) -> bool:
	return not opens_floors(bi) or patch_share(bi) > 0.5


## This pane's lobby in building bi as drawn: its floor and its top (world y), or (0, 0) while less than half of it is
## through.
func open_now(bi: int) -> Vector2:
	return Vector2(float(_open[bi][5]), float(_open[bi][6])) if _open.has(bi) and float(_open[bi][0]) >= 0.5 else Vector2.ZERO


## At build: every building's kind in this pane's stub textures. With depth off none has a lobby and nothing is written.
func _mark_open(S: SimState) -> void:
	_open.clear()
	_open_t = -1.0
	open_turned = 0.0
	_open_kind.resize(S.buildings.size())
	_open_kind.fill(0)
	if not S.depthOn:
		return
	for bi in range(S.buildings.size()):
		var b = S.buildings[bi]
		if opens(S, b):
			_open_kind[bi] = 1
			_put_open(bi, 0.0, OPEN_SHUT, 0.0)
		elif int(b.floors) >= RenderLook.OPEN_FLOORS_MIN:
			_open_kind[bi] = 2
	(_stub_tex[1] as ImageTexture).update(_stub_tex[0])
	(_stub_tex0[1] as ImageTexture).update(_stub_tex0[0])


## Write building bi's lobby to its parts' texels: the share open (negative on every part but the shell, which alone
## carries the colonnade), the lobby's top, the tower's share of the patch. Returns which texture changed (0 the
## rows', 1 the foreground row's, -1 none).
func _put_open(bi: int, k: float, top: float, p: float) -> int:
	var row0: bool = _row0[bi] >= 0
	var st: Array = _stub_tex0 if row0 else _stub_tex
	var ix: PackedInt32Array = _inst[bi]
	var shell: int = RenderShapes.shell(_parts[bi])
	var hit: int = -1
	for j in range(ix.size()):
		var g: float = k if j == shell else -k
		var px: Color = (st[0] as Image).get_pixelv(inst_xy(ix[j], 0, 1))
		if absf(px.g - g) > 0.0001 or absf(px.b - top) > 0.01 or absf(px.a - p) > 0.0001:
			(st[0] as Image).set_pixelv(inst_xy(ix[j], 0, 1), Color(px.r, g, top, p))
			hit = 1 if row0 else 0
	return hit


## The area on this pane's screen that a share p of the patch covers (its capsule with the radius scaled by p), in pixels.
## patch: the capsule's length and radius in pixels.
static func _patch_area(patch: Vector2, p: float) -> float:
	return 2.0 * patch.x * patch.y * p + PI * patch.y * patch.y * p * p


## Per frame, per pane: the towers' lobbies and their shares of the patch (building.gdshader's v_open; RenderLook.OPEN_*).
## want: building -> Vector3(1 if the action is seen under its lobby's ceiling, 1 if it is seen over it, the pixels of
## this pane's screen a unit of its height covers across its face). Only a tower with a lobby (opens) is taken.
## patch: the patch on this pane's screen, its length and its radius in pixels.
## - A lobby opens when the action is seen under its ceiling and the tower may open it (lobby_ok). It shuts OPEN_HOLD_S
##   after nothing has asked for it, and with no hold on a tower that may no longer open it.
## - A tower takes its share of the patch when the action is seen over the ceiling, or when it stands in front of the
##   action and may not open its lobby. It gives the share up PATCH_HOLD_S after.
## - Both fade. All of them together turn at most a tick's share of RenderLook.PATCH_AREA_TICK pixels (at 1024 by 768),
##   less what the patch itself turned this frame (`left`: what it left of the budget, under 0 for all of it), a
##   closing at OPEN_CLOSE of that; and none goes faster than over OPEN_FADE_S.
func set_open(S: SimState, want: Dictionary, vp: Vector2, left: float = -1.0, patch: Vector2 = Vector2.ZERO) -> void:
	var now: float = tick_time(S)
	var snap: bool = _open_t < 0.0 or now < _open_t
	var ticks: float = clampf(now - _open_t, 0.0, 0.1) / SimConst.DT if not snap else 0.0
	_open_t = now
	open_turned = 0.0
	for bi in want:
		if not _open.has(bi) and opens_floors(bi) and _top[bi] > -INF:
			# [share open, share of the patch, when the lobby was last asked for, when the patch was, pixels a unit of
			#  height, the lobby's floor, its top, the shares wanted now]
			_open[bi] = [0.0, 0.0, -1.0e9, -1.0e9, 1.0, 0.0, 0.0, 0.0, 0.0]
	if _open.is_empty():
		return
	var budget: float = RenderLook.PATCH_AREA_TICK * (vp.x * vp.y) / (1024.0 * 768.0) * ticks
	if left >= 0.0:
		budget = minf(budget, left)
	# What each wants now, and the area it would turn.
	var need: float = 0.0
	for bi in _open:
		var o: Array = _open[bi]
		var b = S.buildings[bi]
		var span: Vector2 = lobby_span(S, bi)
		var whole: bool = span != Vector2.ZERO and lobby_ok(b)
		var asked: bool = want.has(bi)
		var w: Vector3 = want[bi] if asked else Vector3.ZERO
		if asked:
			o[4] = w.z
		if span != Vector2.ZERO:
			o[5] = span.x
			o[6] = span.y
		if asked and whole and w.x > 0.5:
			o[2] = now
		if asked and (w.y > 0.5 or not whole):
			o[3] = now
		o[7] = 1.0 if whole and now - float(o[2]) < RenderLook.OPEN_HOLD_S else 0.0
		o[8] = 1.0 if span != Vector2.ZERO and now - float(o[3]) < RenderLook.PATCH_HOLD_S else 0.0
		var dk: float = float(o[7]) - float(o[0])
		var da: float = _patch_area(patch, float(o[8])) - _patch_area(patch, float(o[1]))
		var lobby_px: float = float(o[4]) * (float(o[6]) - float(o[5]))
		need += lobby_px * (dk if dk > 0.0 else -dk / RenderLook.OPEN_CLOSE) + (da if da > 0.0 else -da / RenderLook.OPEN_CLOSE)
	var s: float = 1.0 if snap else minf(1.0, budget / maxf(need, 0.001))
	var step: float = 1.0 if snap else ticks * SimConst.DT / RenderLook.OPEN_FADE_S   # no fade is shorter than OPEN_FADE_S
	var changed: Array = [false, false]
	var done: Array = []
	for bi in _open:
		var o: Array = _open[bi]
		var k0: float = float(o[0])
		var p0: float = float(o[1])
		var k1: float = k0 + clampf((float(o[7]) - k0) * s, -step, step)
		var p1: float = float(o[8])
		if patch.y > 0.0 and not snap:
			# By area: the share whose capsule covers what the budget allows of the change.
			var a0: float = _patch_area(patch, p0)
			var a1: float = a0 + (_patch_area(patch, float(o[8])) - a0) * s
			var lr: float = patch.x * patch.y
			var rr: float = PI * patch.y * patch.y
			p1 = (sqrt(maxf(lr * lr + rr * a1, 0.0)) - lr) / rr
			p1 = p0 + clampf(p1 - p0, -step, step)
		if absf(k1 - float(o[7])) < 0.0001:
			k1 = float(o[7])
		if absf(p1 - float(o[8])) < 0.0001:
			p1 = float(o[8])
		open_turned += float(o[4]) * (float(o[6]) - float(o[5])) * absf(k1 - k0) + absf(_patch_area(patch, p1) - _patch_area(patch, p0))
		o[0] = k1
		o[1] = p1
		var gone: bool = k1 <= 0.0 and p1 <= 0.0 and float(o[7]) <= 0.0 and float(o[8]) <= 0.0 and not want.has(bi)
		var hit: int = _put_open(bi, 0.0, OPEN_SHUT, 0.0) if gone else _put_open(bi, k1, float(o[6]), p1)
		if hit >= 0:
			changed[hit] = true
		if gone:
			done.append(bi)
	for bi in done:
		_open.erase(bi)
	if changed[0]:
		(_stub_tex[1] as ImageTexture).update(_stub_tex[0])
	if changed[1]:
		(_stub_tex0[1] as ImageTexture).update(_stub_tex0[0])


## The next set_open jumps to its targets instead of fading (a cut; tools that pose a frame).
func snap_open() -> void:
	_open_t = -1.0


## Per frame, per pane: the cut-away holes around the fighters (building.gdshader). holes: per fighter [his chest as
## drawn (camera-relative world space), the radius in pixels (0: none), the view distance up to which buildings are cut
## there, then the hole's other end (his chest again for a round hole; toward the other fighter for one that covers
## both), the radius and the view distance to cut up to at that end].
## front: the foreground row's own hole, its patch (one entry of the same shape, or empty: row 0 then takes the
## fighters' holes like the rows behind).
## deep (a match with depth on): the holes of the rows behind are the patch too, and take its soft edge.
func set_holes(holes: Array, front: Array = [], deep: bool = false) -> void:
	if deep != _bld_soft:
		_bld_soft = deep
		_bld_mat.set_shader_parameter("hole_edge", RenderLook.PATCH_EDGE if deep else Vector2(0.8, 0.25))
	var sets: Array = [_hole_set(holes), _hole_set([front] if not front.is_empty() else holes)]
	var any: bool = bool(sets[0][3]) or bool(sets[1][3])
	if not any and not _holes_on:
		return
	_holes_on = any
	var k: int = 0
	for m in [_bld_mat, _front_mat]:
		m.set_shader_parameter("hole", sets[k][0])
		m.set_shader_parameter("hole_to", sets[k][1])
		m.set_shader_parameter("hole_near", sets[k][2])
		k += 1
	_front_mat.set_shader_parameter("hole_edge", RenderLook.PATCH_EDGE if not front.is_empty() else Vector2(0.8, 0.25))


## Up to two holes as the shader's three arrays, and whether any is open.
static func _hole_set(holes: Array) -> Array:
	var hv: Array = []
	var ht: Array = []
	var hn := PackedVector2Array()
	var any: bool = false
	for i in range(2):
		if i < holes.size() and float(holes[i][1]) > 0.0:
			var p: Vector3 = holes[i][0]
			var q: Vector3 = holes[i][3]
			hv.append(Vector4(p.x, p.y, p.z, float(holes[i][1])))
			ht.append(Vector4(q.x, q.y, q.z, float(holes[i][4])))
			hn.append(Vector2(float(holes[i][2]), float(holes[i][5])))
			any = true
		else:
			hv.append(Vector4.ZERO)
			ht.append(Vector4.ZERO)
			hn.append(Vector2.ZERO)
	return [hv, ht, hn, any]


## Whether this world has a foreground row.
func has_row0() -> bool:
	return not _row0_b.is_empty()


## The standing buildings of the foreground row within `reach` of the camera's x, for the patch: each [the building,
## its x from the camera, its width, its footing, its top as it stands whole, its front face's depth].
## deep (a match with depth on): every row's buildings, each with its back face's depth as a seventh number, since the
## patch then works through every row in front of the action. A tall building (stands_tall) is never among them: none
## is sunk in a match with depth on.
func row0_faces(S: SimState, cam_x: float, reach: float, deep: bool = false) -> Array:
	var out: Array = []
	for bi in (range(S.buildings.size()) if deep else _row0_b):
		if _top[bi] == -INF or stands_tall(bi):
			continue
		var b = S.buildings[bi]
		var bx: float = SimWrap.sdx(cam_x, b.x)
		if absf(bx) > reach + b.w:
			continue
		var zd: Vector2 = _depth(b)
		var fc: Array = [bi, bx, b.w, _top[bi] - WorldStructures.curH(b), _top[bi], zd.x + zd.y * 0.5]
		if deep and _row0[bi] < 0:
			fc.append(zd.x - zd.y * 0.5)
		out.append(fc)
	return out


func _building_mat() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = BUILDING_SHADER
	m.set_shader_parameter("calm_house", house_calm)
	m.set_shader_parameter("calm_town", _town_run)
	m.set_shader_parameter("calm_town_by", Vector4(RenderLook.CALM_WALL.x, RenderLook.CALM_WALL.y, RenderLook.CALM_WALL_NEAR, RenderLook.CALM_HUE))
	m.set_shader_parameter("roof_open", RenderLook.ROOF_HOLE_TICKS / (RenderLook.SPREAD_CALM if _calm else 1.0))
	m.set_shader_parameter("roof_hole", Vector4(RenderLook.ROOF_HOLE_JAG, RenderLook.ROOF_HOLE_RIM, RenderLook.ROOF_HOLE_RIM_K, RenderLook.ROOF_HOLE_DEEP))
	m.set_shader_parameter("roof_hole_col", RenderLook.col(RenderLook.ROOF_HOLE_RIM_COL))
	if RenderCollapse.footing:   # the plain footing: under the floor line a wall has no windows, posts or rooms, and under its footing it is earth, in the crater walls' own layers
		m.set_shader_parameter("own_ground", 1)
		var cb: Dictionary = RenderCraterBands.uniforms()
		for key in cb:
			m.set_shader_parameter(key, cb[key])
	m.set_shader_parameter("inside", RenderLook.col(RenderLook.BUILDING_INSIDE))
	m.set_shader_parameter("inside_tile", RenderLook.col(RenderLook.BUILDING_INSIDE_TILE))
	m.set_shader_parameter("room_lit", RenderLook.col(RenderLook.ROOM_LIT))
	m.set_shader_parameter("room_shade", RenderLook.col(RenderLook.ROOM_SHADE))
	m.set_shader_parameter("room_bands", RenderLook.ROOM_BANDS)
	m.set_shader_parameter("win_pitch", RenderLook.WINDOW_PITCH)
	m.set_shader_parameter("win_lit_share", RenderLook.WINDOW_LIT_SHARE)
	m.set_shader_parameter("win_lit", RenderLook.col(RenderLook.WINDOW_LIT))
	m.set_shader_parameter("ghost_foot", RenderLook.GHOST_FOOT)
	m.set_shader_parameter("ghost_look", Vector4(RenderLook.STUB_H, RenderLook.GHOST_FILL, RenderLook.GHOST_LINE_PX, RenderLook.GHOST_EDGE_K))
	m.set_shader_parameter("ghost_cut", RenderLook.GHOST_CUT)
	m.set_shader_parameter("win_glass", RenderLook.col(RenderLook.WINDOW_GLASS))
	m.set_shader_parameter("dmg_bite", RenderLook.DMG_BITE)
	m.set_shader_parameter("dmg_crack", RenderLook.DMG_CRACK)
	m.set_shader_parameter("dmg_soot", RenderLook.DMG_SOOT)
	m.set_shader_parameter("dmg_rag", RenderLook.DMG_RAG)
	m.set_shader_parameter("dmg_panels", RenderLook.DMG_PANELS)
	m.set_shader_parameter("dmg_frame", RenderLook.col(RenderLook.DMG_FRAME))
	m.set_shader_parameter("roof_over", RenderLook.ROOF_OVER)
	m.set_shader_parameter("pan_mix", RenderLook.PAN_HAZE_MIX)
	m.set_shader_parameter("pan_whip_mix", RenderLook.PAN_WHIP_MIX)
	m.set_shader_parameter("dmg_holes", RenderLook.DMG_HOLES)
	m.set_shader_parameter("pattern_budget", RenderLook.PATTERN_BUDGET)
	m.set_shader_parameter("burnt_budget", RenderLook.BURNT_BUDGET)
	m.set_shader_parameter("open_col", RenderLook.OPEN_COL)
	m.set_shader_parameter("open_beam", RenderLook.OPEN_BEAM)
	m.set_shader_parameter("open_frame_col", RenderLook.col(RenderLook.OPEN_FRAME_COL))
	m.set_shader_parameter("open_far", RenderLook.OPEN_FAR)
	m.set_shader_parameter("open_ceil", RenderLook.col(RenderLook.OPEN_CEIL))
	m.set_shader_parameter("open_lamp", RenderLook.col(RenderLook.OPEN_LAMP))
	m.set_shader_parameter("open_grid", RenderLook.OPEN_GRID)
	m.set_shader_parameter("open_ghost", RenderLook.OPEN_GHOST)
	m.set_shader_parameter("open_near", RenderLook.NEAR_CLIP)
	m.set_shader_parameter("open_core", RenderLook.OPEN_CORE)
	m.set_shader_parameter("open_core_vary", RenderLook.OPEN_CORE_VARY)
	m.set_shader_parameter("open_core_tone", RenderLook.OPEN_CORE_TONE)
	m.set_shader_parameter("open_door", RenderLook.OPEN_DOOR)
	m.set_shader_parameter("open_core_ghost", RenderLook.OPEN_CORE_GHOST)
	m.set_shader_parameter("cut_plate", RenderLook.CUT_PLATE)
	m.set_shader_parameter("mark_reach", RenderLook.MARK_REACH)
	m.set_shader_parameter("mark_tall", RenderLook.MARK_TALL)
	m.set_shader_parameter("mark_crack", RenderLook.MARK_CRACK)
	m.set_shader_parameter("spread_area", RenderLook.SPREAD_AREA_TICK * (RenderLook.SPREAD_CALM if _calm else 1.0))
	m.set_shader_parameter("spread_lag", RenderLook.SPREAD_LAG)
	m.set_shader_parameter("spread_block", RenderLook.SPREAD_BLOCK)
	m.set_shader_parameter("spread_cell", RenderLook.SPREAD_CELL_PX)
	var lu: Dictionary = RenderShapes.look_uniforms()
	for key in lu:
		m.set_shader_parameter(key, lu[key])
	var cu: Dictionary = RenderShapes.city_uniforms()
	for key in cu:
		m.set_shader_parameter(key, cu[key])
	m.set_shader_parameter("glass_sky", RenderLook.GLASS_SKY if RenderLook.CITY_TINTS else Vector2(0.0, RenderLook.GLASS_SKY.y))
	m.set_shader_parameter("row_haze", RenderLook.ROW_HAZE if row_haze else Vector3(0.0, RenderLook.ROW_HAZE.y, RenderLook.ROW_HAZE.z))
	mats.track(m)
	return m


## An eleven-row float texture of window, shape and damage data, a column an instance: [image, texture, dirty]. A
## column not written yet is a plain box with no shell. Rows 0 to 4: _write_windows. Row 5: a stage spreading over the
## building (x from its shell's middle, y over its base, the tick it started, the stage before plus four times the
## buildings sharing the area). Rows 6 to 9: its marks (first floor plus 64 times the floors plus 4,096 times the
## sharing; the share of the floor's strength taken; the side, -1 or 1, times one plus the share before; the tick it
## grows from). Row 10: a second wave inside the first, as row 5 (its stage before is the stage inside the first
## wave). Rows 11 and 12: floors a blow-out is putting out (a bit a floor, packed as the first row's; then x, y, the
## tick and the sharing of their wave). The fifth row's blue says which are there: 1 marks, 2 a spread, 4 its second
## wave, 8 a blow-out's wave.
static func _win_texture(n: int) -> Array:
	var sz: Vector2i = inst_size(n, 13)
	var img := Image.create_empty(sz.x, sz.y, false, Image.FORMAT_RGBAF)
	img.fill(Color(0, 0, 0, 0))
	for band in range(sz.y / 13):
		img.fill_rect(Rect2i(0, band * 13 + 2, sz.x, 1), Color(1.0, 1.0, 0.0, 0.0))
	return [img, ImageTexture.create_from_image(img), false]


## The per-instance float textures (win_tex, cut_tex, stub_tex) wrap at INST_W texels: instance k's texel of row r (of `rows` an
## instance) is at inst_xy(k, r, rows). One texel an instance in a single row was 9,266 wide on planet 7, past the 8,192 a texture may
## be under SwiftShader (the nightly runner's software GL) or on a GPU with that cap: the texture failed and every building drew nothing.
const INST_W: int = 4096


static func inst_xy(k: int, row: int, rows: int) -> Vector2i:
	return Vector2i(k % INST_W, (k / INST_W) * rows + row)


## The size of a per-instance texture of n instances, `rows` rows each.
static func inst_size(n: int, rows: int) -> Vector2i:
	var m: int = maxi(1, n)
	return Vector2i(mini(m, INST_W), ((m + INST_W - 1) / INST_W) * rows)


## Instance k's texel of row r in a per-instance image (the checks read them this way).
static func inst_get(img: Image, k: int, row: int, rows: int) -> Color:
	return img.get_pixelv(inst_xy(k, row, rows))


## A float texture of floor cuts, one texel an instance (inst_xy, one row): [image, texture, dirty].
static func _cut_texture(n: int) -> Array:
	var sz: Vector2i = inst_size(n, 1)
	var img := Image.create_empty(sz.x, sz.y, false, Image.FORMAT_RGBAF)
	img.fill(Color(0, 0, 0, 0))
	return [img, ImageTexture.create_from_image(img), false]


## A float texture of a material's per-pane cuts, one texel an instance (inst_xy, one row): r its stub height (whole), g and b
## its open floors (none, and a building that never opens any): [image, texture].
static func _stub_texture(m: ShaderMaterial, n: int) -> Array:
	var sz: Vector2i = inst_size(n, 1)
	var img := Image.create_empty(sz.x, sz.y, false, Image.FORMAT_RGBAF)
	img.fill(Color(STUB_WHOLE, 0.0, OPEN_OFF, 0.0))
	var tex := ImageTexture.create_from_image(img)
	m.set_shader_parameter("stub_tex", tex)
	return [img, tex]


## Buildings, roofs, trees and the crowd. Placement that the sim doesn't define (tree depth, where each civilian
## stands, their colours) comes from render-side streams seeded from the fixed world seed, never from S.rng.
func _make_props(S: SimState) -> void:
	var nb: int = S.buildings.size()
	var box := BoxMesh.new()
	var z0: float = 0.0
	var z1: float = 0.0
	_row0.resize(nb)
	_row0.fill(-1)
	_row0_b.clear()
	for bi in range(nb):
		var b = S.buildings[bi]
		var zd: Vector2 = _depth(b)
		z0 = minf(z0, zd.x - zd.y)
		z1 = maxf(z1, zd.x + zd.y)
		if int(b.row) == 0 and b.d > 0.0:
			_row0[bi] = _row0_b.size()
			_row0_b.append(bi)
	z0 -= RenderLook.CROWD_GAP + RenderLook.CROWD_DEEP + 200.0
	z1 += RenderLook.CROWD_GAP + RenderLook.CROWD_DEEP + 200.0
	# Each building's parts (its shape, in its district's look) and their instances: the bodies keep the building's own
	# index (its row-0 index in row 0), the other parts follow them.
	var lanes: PackedFloat32Array = RenderLanes.table(S)
	_parts.clear()
	_sides.clear()
	_inst.clear()
	_look.resize(nb)
	_city.resize(nb)
	_n_inst = maxi(1, nb)
	_n_inst0 = maxi(1, _row0_b.size())
	for bi in range(nb):
		var b = S.buildings[bi]
		_look[bi] = RenderShapes.look_of(lanes, b)
		var lk: Dictionary = RenderShapes.city_look(b, _look[bi])   # a tower takes Art's tint and facade (city variety)
		_city[bi] = RenderShapes.city_code(lk, int(b.floors))
		var ps: Array = RenderShapes.parts(b, lk, _depth(b).y)
		var ix := PackedInt32Array()
		var front: bool = _row0[bi] >= 0
		ix.append(_row0[bi] if front else bi)
		for j in range(1, ps.size()):
			if front:
				ix.append(_n_inst0)
				_n_inst0 += 1
			else:
				ix.append(_n_inst)
				_n_inst += 1
		_parts.append(ps)
		var side := Vector4(INF, -INF, INF, -INF)
		for p in ps:
			var hx: float = 0.5 * float(p[RenderShapes.W])
			var hz: float = 0.5 * float(p[RenderShapes.D])
			side = Vector4(minf(side.x, float(p[RenderShapes.X]) - hx), maxf(side.y, float(p[RenderShapes.X]) + hx), minf(side.z, float(p[RenderShapes.Z]) - hz), maxf(side.w, float(p[RenderShapes.Z]) + hz))
		_sides.append(side)
		_inst.append(ix)
	# The collapse's pool (RenderCollapse, on): instances at the end of each, hidden, for the tiers in the air (_coll_tiers).
	_pool_free.clear()
	_pool_free0.clear()
	_coll.clear()
	_struck.clear()
	_air.clear()
	if RenderCollapse.on:
		for q in range(RenderCollapse.pool(false)):
			_pool_free.append(_n_inst + q)
		for q in range(RenderCollapse.pool(true)):
			_pool_free0.append(_n_inst0 + q)
		_n_inst += RenderCollapse.pool(false)
		_n_inst0 += RenderCollapse.pool(true)
	_bld = _multimesh(box, _n_inst, BUILDING_TOP, true, true, z0, z1)
	_bld0 = _multimesh(box, _n_inst0, BUILDING_TOP, true, true, z0, z1)
	for k in range(_n_inst):
		_bld.set_instance_transform(k, _hidden(0.0))
	for k in range(_n_inst0):
		_bld0.set_instance_transform(k, _hidden(0.0))
	# Each part carries its building's centre less its own (x, z) and the building's half depth, w 1 (INSTANCE_CUSTOM): the tile ground's
	# near-line rule judges the building once, so it is removed, lowered or kept as one and a crown goes with its body (building.gdshader,
	# globe_tower). Fixed by the shape, so set once here; _back moves a whole building and leaves the offsets as they are.
	for bi in range(nb):
		var mb: MultiMesh = _bld0 if _row0[bi] >= 0 else _bld
		var hd: float = 0.5 * _depth(S.buildings[bi]).y
		var pa: Array = _parts[bi]
		for j in range(pa.size()):
			mb.set_instance_custom_data(_inst[bi][j], Color(-float(pa[j][RenderShapes.X]), -float(pa[j][RenderShapes.Z]), hd, 1.0))
	_cut = _cut_texture(_n_inst)
	_cut0 = _cut_texture(_n_inst0)
	_win = _win_texture(_n_inst)
	_win0 = _win_texture(_n_inst0)
	_blown.resize(nb)
	_blown.fill(0)
	_blow_seen.clear()
	_bld_seen.clear()
	_drawn.clear()
	_foot.resize(nb)
	_foot.fill(Vector2.ZERO)
	for a in [_ft_ver, _cv_ver]:
		a.resize(nb)
		a.fill(-1)
	_footings_new(S)
	_ft_lo.resize(nb)
	_ft_hi.resize(nb)
	_ft_dirs.resize(nb)
	_ft_dirs.fill(PackedVector3Array())
	_base_of.clear()
	_top.resize(nb)
	_top.fill(-INF)
	_ridge.resize(nb)
	_ridge.fill(-INF)
	_stands.resize(nb)
	_stands.fill([])
	_falls.clear()
	_spread.clear()
	_marks.clear()
	_busy.clear()
	_drops.clear()
	_blowing.clear()
	_hit_last.clear()
	_blasts.clear()
	_hit_at.clear()
	_hit_side.clear()
	_roof_ev.clear()
	_roof_at.clear()
	roof_in.clear()
	_last_tick = -1
	_fold = []
	for bi in range(nb):
		_bld_seen.append([-1.0, false, -1, -1.0, 0])
		_drawn.append([0.0, 0, false])
	var tr := SimRng.new(SimRng.deriveSeed(4242, "render.trees"))
	_tree_z.resize(S.trees.size())
	for ti in range(S.trees.size()):
		_tree_z[ti] = tr.range_(RenderLook.Z_TREE_MIN, RenderLook.Z_TREE_MAX)
		tr.next()   # (the cone's colour once: the depths stay as they were)
	trees.build(S, ground, _tree_z)
	props.build(S, ground)
	var cr := SimRng.new(SimRng.deriveSeed(4242, "render.crowd"))
	_crowd_first.resize(nb + 1)
	_crowd_x.clear()
	_crowd_z.clear()
	var looks: Array = []
	for bi in range(nb):
		_crowd_first[bi] = _crowd_x.size()
		var b = S.buildings[bi]
		# On the building's street side: in front of its face for rows 1 to 3, between row 0 and the fighter plane.
		var zd: Vector2 = _depth(b)
		var front: bool = b.d > 0.0 and int(b.row) == 0
		var face: float = zd.x - zd.y * 0.5 if front else zd.x + zd.y * 0.5
		var nf: int = mini(mini(int(b.pop), RenderLook.CROWD_MAX), int(b.w / RenderLook.CROWD_FACE))
		for j in range(nf):
			# Each in its own even slot along the face, jittered within it; the rest of the people are inside.
			_crowd_x.append(SimWrap.wrap(b.x + ((float(j) + cr.next()) / float(nf) - 0.5) * b.w))
			var out: float = RenderLook.CROWD_GAP + cr.next() * RenderLook.CROWD_DEEP
			_crowd_z.append(face - out if front else face + out)
			var shirt: Color = RenderLook.col(RenderLook.CROWD[int(cr.next() * RenderLook.CROWD.size())]).lerp(RenderLook.col(RenderShapes.look(_look[bi])["wall"][1]), RenderLook.CROWD_DISTRICT).srgb_to_linear()
			looks.append(Color(shirt.r, shirt.g, shirt.b, cr.next()))
	_crowd_first[nb] = _crowd_x.size()
	# In chunks the camera culls (Performance's audit; crowd_chunks.gd): only the stretches in view are drawn.
	_crowd = RenderCrowdChunks.build(CrowdMesh.build(), _crowd_x, RenderLook.CROWD_CHUNK, RenderLook.CROWD_CHUNK_PAD, _planet_aabb(-1000.0 * RenderLook.WS, 80.0 * RenderLook.WS, z0, z1))
	for ci in range(looks.size()):
		_crowd.set_instance_custom_data(ci, looks[ci])
		_crowd.set_instance_color(ci, Color.WHITE)
	_shown.resize(nb)
	_shown.fill(-1)
	_homes.clear()
	flight.reset(nb)
	_blows.clear()
	_startled.clear()
	_calm_at = INF
