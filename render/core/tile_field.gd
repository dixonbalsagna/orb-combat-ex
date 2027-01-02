class_name RenderTileField
extends RefCounted
## The planet's ground as tiles keyed to the planet (docs/world/ring-any-angle/rendering.md, research.md T6 stage 4), for
## RenderTileGround to draw. A cube sphere on World's lattice (WorldField): 75 cells a face at 512 units (the bake), so 3
## tiles of 25 cells a face edge at level 0, 6 at level 1 (256), 12 at level 2 (128). On a field world (gen 3) a node is
## World's own, with the places' records on it, so what's drawn is what the sim reads through its frame. On gen 2, kept to
## compare, a node is the planet's read (WorldPlanet.surfAt) with the strip's own height near the line and inside a place's
## band. Nothing here writes the sim: a node read is pure and fills only what sits outside the state.
##
## Level 0 is filled at the match's load (build_steps), free on a field world since the load baked it; finer tiles come on
## demand, a slice a frame, nearest first. One field serves every pane. Each layer of the two arrays holds a tile's 26 nodes a side and a ring outside them, so a
## vertex morphing to its parent's lattice and a slope at the tile's edge both find their node.

const CELLS: int = 25
const TEX: int = CELLS + 3        # nodes a side in a layer: the tile's, and one more each way
static var LEVEL0: int = 3        # tiles a face edge at level 0: by the planet's size (level0_for), 3 at medium
const BASE_LEVEL: int = 2         # the ground a mesh level can always read: finer data may still be on its way
const LEVELS: int = 5             # 512, 256, 128, 64, 32 units: the last two are World's sub-nodes, for the ground near the camera
const POOL: int = 800             # layers: the 54 of level 0 stay, the rest are reused, least recently wanted first; never one a pane is using. Two panes want about 190 each, more in a wide shot
const FACES: Array = [
	[Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)],
	[Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)],
	[Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)],
	[Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)],
	[Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)],
	[Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0)],
]

var R: float = 1.0
var hts: Texture2DArray
static var full_rims: bool = false   # tests only: a new crater's rim is drawn whole inside an older bowl until the tiles have it, as before (floor_adds_check --fullrims)
const RIM_OLD_MOST: int = 24         # the older bowls the new craters' rims lie in, all floors together (the size of fl_ro in tile_read.gdshaderinc),
const RIM_OLD_EACH: int = 8          # ... and for one of them, those it reaches furthest into first
static var floor_adds: bool = false  # a new crater's level floor adds to an old trench or burn under it in the picture, as it does in the match (data/render/still-ground.json floorAdds; --flooradds)
static var floors_all: bool = false    # tests only: a new crater's floor is worked out at every place, also where none reaches, as until 2026-12-31 (line_count_check)
static var floor_short: float = 1.0    # tests only: ... and looked for only this share of its reach away (line_count_check --tooshort must fail)
static var floor_corners: bool = true  # tests only, false: the new craters' floors are summed up at a triangle's corners at every asking, as until 2026-12-31 (line_count_check)
static var floor_stale: bool = false   # tests only: ... or what was kept is used whatever has changed since (line_count_check --stale must fail)
var floor_had: int = 0                 # for tools: how often a corner's sum was at hand
var _fk_of: Array = []                 # the floors the kept sums are for (floors itself, not a copy),
var _fk_was: Array = []                # ... and what they were made of: [the floor, its older rims, how many numbers those are]
var _fk_at: Dictionary = {}            # a tile's key and a point of it -> where its sum stands in
var _fk_in := PackedFloat64Array()     # ... this: the ground's height, how deep it was dug and grooved, and the sum for these
var floor_sums: int = 0                # for tools: how often the new craters' floors were summed up at a point (floor_lift),
var rim_sums: int = 0                  # ... and one's rim worked out for it (_rim_over)
static var floor_at_points: bool = false   # ... and is worked out at the ground's own points, straight between them, as the tiles will have it (_floor_at; data/render/still-ground.json floorPoints; --floorpoints)
var _two: bool = false               # ... so the heights' texture has the trench's depth beside each height (tile_groove in tile_read.gdshaderinc). Without it: the heights alone
const NOTE_ROOM: float = 0.6         # units: a depth's note (dug_of) can be this far off, so less than this beside a trench is nothing
var ids: Texture2DArray
var kept: RenderTileStore = null   # the second and third size of tile, all of the planet's, in places of their own (data/render/still-ground.json kept; null while it's off)
var off_tex: ImageTexture         # per column (mod OFF_N): drawn ground less the sim's, and the sim's: RenderTileGround.lift
const WET_STEP: float = 4.0          # a lake's or a river's depth in the ids' second channel, in these units
const WET_STEP_FINE: float = 0.5     # ... with copies_wet, up to 16,383: a copy's water top is told from the wider tile's, and a whole step of 4 between them shows
static var wet_step: float = WET_STEP   # the one in force: the shaders read it too (tile_read.gdshaderinc wet_step), so it's set before the first tile
const RUB_STEP: float = 3.0          # rubble's height in the ids' fourth channel, in these units, down from 255 to 128 (255: none; docs/rendering/pending/rubble-colour)
const STAND_LEFT: float = -6.0 * RenderLook.WS   # dug deeper than this, the ground takes what stood on it
const DUG_STEP: float = 4.0          # ... or how far the marks dug it, in these units, down from 128 to 0 (docs/rendering/pending/crater-bands): one or the other
const DUG_FINE: float = 0.5625       # ... and what those steps leave over, up to three of these either way, in the three bits the kind of ground beside it leaves free (_fine_note): 0.32 units off at most, not 2
const DUG_SMALL: float = 0.28125     # ... or, under half a DUG_STEP, where that byte has the rubble, all the marks dug, in these
const KIND_BITS: int = 31            # the kind of ground itself (RenderBiomeLook.FINE, a city, a village)
const OFF_N: int = 1024
const OFF_REACH: int = 384          # columns kept, either side together: the width of the widest view of a pair

var P: WorldPlanet.Planet
var field_world: bool = false       # on World's field, through Simulation's frame (gen 3)
var _F = null
var _pal_field: Dictionary = {}
var _p0 := Vector3.ZERO
var _t0 := Vector3.ZERO
var _s0 := Vector3.ZERO
var _S: SimState
var version: int = 0                 # counts the tiles stored: the walk looks again when it moves
var walks: int = 0                   # counts what makes a pane choose its tiles again: a tile stored, or a re-bake done that changed nothing (it stores none, but a camera
                                    # that moved less than a step since is looked through again at it, as it always was), and wanted tiles put off with nothing after to bring them back
var _owed: bool = false              # tiles a pane wanted were put off since it last chose
var _kept: bool = false              # a re-bake was done and changed nothing since the panes last chose,
var _walk_at: int = 0                # ... the frame they did
const STORED_LOG: int = 64
var _stored: Array = []              # [version, the tile stored, the tile its slot held before or -1], the last STORED_LOG (stored_under)
const SEAL_RECTS: int = 16          # a tile grooves changed in more places than this counts as changed all over
var _to_seal: Dictionary = {}       # the tiles stored since the edges were last made alike (RenderTileRims.seal): true, or the rects of it a groove changed
var line := RenderLineMarks.new()    # the marks along the fight's line, kept by column, every pane's (RenderTileGround._profile)
var _u := Vector3.ZERO
var _v := Vector3.ZERO
var _c := Vector3.ZERO
var _touch_x: float = 0.0
var _place := PackedFloat32Array()   # per column: how far inside a place's band (1 inside, 0 away from any building)
# The place mask on two axes (data/render/places.json mask2d; docs/rendering/pending/place-mask): along the laid line and across it, how far a
# point is from the nearest building's footprint. The column mask reads a building's x alone, so with World's places everywhere (3,372 buildings
# on the default planet, 2,215 of them 6,000 units or more off the line) it marked all 4,800 columns: the whole band near the line was a town's.
static var mask2d: bool = false
static var _places: Dictionary = {}


static func places_data() -> Dictionary:
	if _places.is_empty():
		var s: String = FileAccess.get_file_as_string("res://data/render/places.json")
		var d = JSON.parse_string(s) if s != "" else null
		_places = d if d is Dictionary else {"_none": true}
	return _places
const PLACE_CELL: float = 128.0      # the two-axis mask's cell, units, both ways
var _p2 := PackedFloat32Array()      # its weights: 1 on a footprint, easing to 0 over TILE_PLACE_EASE, a row of _p2_nx cells per depth step
var _p2_nx: int = 0
var _p2_nz: int = 0
var _p2_z0: float = 0.0              # the first row's depth (units, signed as a building's z: toward the frame's side)
var _pal: Dictionary = {}
var _layer: Dictionary = {}          # tile key -> layer
var _keys := PackedInt32Array()      # layer -> tile key, -1 while free
var _stamp := PackedInt32Array()     # layer -> the frame it was last wanted
var _hs: Array = []                  # layer -> its heights (PackedFloat32Array)
var _gs: Array = []                  # layer -> how deep the grooves alone cut each point (PackedFloat32Array, 0 and down; empty: none does)
var _job_g := PackedFloat32Array()   # ... the job's
var _wanted: Dictionary = {}         # tile key -> distance, this frame's
static var _vclock: int = 0             # a capture's clock (steady_fill): it runs by the work done, so a reel's fill is the same every run
static var wet_deep: bool = RenderLook.WET_DEEP   # the depth in two bytes (RenderLook.WET_DEEP); --nowetdeep for one
static var steady_fill: bool = false   # a capture's frames are slow by nature: its fill doesn't lean on the frame time, so a reel shows what play shows
const LIP_OUT: float = 1.6          # a groove's lip reaches this many half widths from its line (WorldStore._lip's outer edge)
const MARK_PAD: float = 1.0         # units past a mark's reach a re-bake still reads: the directions here are float32, the store's float64
static var rebake_whole: bool = false   # tests only: a re-bake reads every node of its box, as it did
static var reach_scale: float = 1.0     # tests only: a mark's reach taken this much of its own (rebake_reach_check's control)
static var steady_slice: int = RenderLook.TILE_FILL_STEADY_US   # its slice on the work clock; a tool sets play's least (TILE_FILL_US) to stand for a slow machine
static var steady_room: bool = true   # ... and whether it has the frame room for the urgent budget (a slow machine hasn't)
var frame_room: bool = true          # the frame is under its target: the fill may take its urgent budget
var _off_stale_at: int = -1000000
var _off_axis_was := Vector3.ZERO    # the line's axis a frame ago: once it rests, a table read while it turned is read again
var _off_open: bool = true           # a column in reach may wait to be read (keep_off)
var _off_c0: int = -1                # ... the first column in reach when none did
var _off_late: Array = []            # [frame, first, last] the columns each new mark reaches: for those no re-bake covers
var _live: Dictionary = {}           # pane -> the tile keys its current selection uses: these aren't evicted
var _live_now: Dictionary = {}
static var queue_on: bool = false    # what's missing is made by how much its lateness would show, and asked for before it's in the picture (data/render/still-ground.json queue; --groundqueue)
static var door_on: bool = false     # a finished tile waits while a picture has it, or it would move the ground there by half a pixel or more (door; --grounddoor)
static var pixels: float = 2239.0    # units off at which one unit is one pixel, in a picture 1200 high
const HALF_PIXEL: float = 0.5        # (Legal's, RL-571: fixed)
const DOOR_MOST: int = 96            # tiles that wait at most; the one that has waited longest goes, and is made again if it's wanted
var eyes: Dictionary = {}            # view -> a call: how near the nearest of tile k is to its camera, INF when it was out of its last picture and is out of this one
var _door: Dictionary = {}           # a finished tile that waits -> [its job as _hold keeps one, how many marks there were]
var touch: Dictionary = {}           # the tiles a fighter touches now or will in the next tenth of a second (RenderTileGround._touching): the only ones let in while they're seen
var _through: bool = false
var door_in: int = 0                 # let in after a wait; let in where it could be seen, for a fighter touches it; and dropped, for a hit reached it while it waited
var door_forced: int = 0
var door_lost: int = 0
var _show: Dictionary = {}           # a wanted tile -> how much its lateness shows (queue)
var _frame: int = 0
var _job_key: int = -1
var _job_h := PackedFloat32Array()
var _job_t := PackedFloat32Array()   # its nodes' lake or river depth
var _job_any_wet: bool = false
var _wet_tile := PackedByteArray()   # layer -> 1 if the water sheet draws it
var _wets: Array = []                # layer -> its nodes' lake or river depth, empty for a dry tile
var _job_c := PackedByteArray()
var _job_at: int = 0
var _job_recs: bool = false
var _job_wet: bool = false
var _job_lakes: bool = true         # ... and a lake's or a river's record reaches it: its nodes ask the records for water (_quick_rows asks the same way)
var _touched: Dictionary = {}       # a tile made whole by its own reads -> the part of it a mark has changed, or asked for, since (an empty rect: none). Tiles beside each other share three rows of points:
var beside_nodes: int = 0           # ... a new one takes them from those outside that part, and so many have been taken (_beside)
static var read_all: bool = false   # tests only: every point of a new tile is worked out, as until 2026-12-28 (tile_beside_check: the same bytes)
static var beside_any: bool = false # tests only: a tile's points are taken whatever has changed since (tile_beside_check: it must show)
static var all_water: bool = false  # tests only: every tile a record reaches asks for water, as until 2026-12-28 (tile_ground_check: the same bytes)
var _job_band: bool = false
var _job_marks: bool = false        # the job's nodes take the store's grooves (a field world, level 1 and finer, a store with marks)
var _job_earth: Array = []           # ... and those of them a stopped body left (RenderSlideHeap.of); none with its switch off
var _job_heaps: bool = false        # ... and World's rubble heaps (the store holds one: docs/rendering/pending/rubble-colour)
var _heap_key := Vector2i(-1, 0)    # the store (its count and hash) last looked at for a heap, and whether it held one
var _heap_any: bool = false
var _marks_n: int = 0               # the store's records read for rebakes,
var _marks_hash: int = 0            # ... its hash then,
var _marks_was := PackedFloat64Array()   # ... and their own numbers: a rollback takes records back and puts others in their place
var _rebake: Dictionary = {}        # tile key a new mark reaches -> the frame it was first asked, till it's begun: filled before any new tile, the one due first first (_rebake_pick)
var _rebake_rect: Dictionary = {}   # ... the nodes the marks reach on it, [a0, b0, a1, b1] (the job's indices, inclusive): only they're read again
var _rebake_by: Dictionary = {}     # ... the marks that asked, [the nodes of its box, its reach (_reach_of)] each: only the nodes one of them reaches are read, the rest can't have changed
var _rebake_mid: Dictionary = {}    # ... their middle (a planet direction) and half their reach across, in units: for the distance to the bodies
var _wait: Dictionary = {}          # ... the frames it may wait past its ask, this frame (_rebake_waits)
var _held: Dictionary = {}          # a job set aside for a rebake that's due: it goes on where it stopped, before any rebake not yet due
var _job_due: bool = false          # the job is a rebake begun when due: nothing sets it aside
var _job_rect := PackedInt32Array([0, 0, TEX - 1, TEX - 1])   # the job's nodes: the whole tile, or the part of one a rebake reads again
var _job_n: int = TEX * TEX
var _job_part: bool = false         # the job is a stored tile's re-bake (else a tile's first bake)
var _job_draft: bool = false        # ... of a draft (_draft_node)
var _job_by = null                  # ... the marks it's for (_rebake_by); null: every node is read
var _job_read := PackedByteArray()  # ... 1 for each node it has read
var _job_reads: int = 0             # nodes read, and nodes looked at and kept: the clock is looked at every few of either
var _job_skips: int = 0
var _job_free: bool = false         # the tile's cells don't fall on World's lattice: a node past the face's rim is read where it is, not at the rim (_field_node)
var _job_was_wet: bool = false      # a rebake's tile was stored with water
var _cs: Array = []                 # layer -> its ids (PackedByteArray): a rebake of a part keeps the rest as stored
var _job_dirty := PackedInt32Array()   # a new tile's nodes a mark reached while it was baking (it isn't stored, so it can't be asked yet): asked once it is
var _job_dirty_by: Array = []       # ... the marks that did (_rebake_by)
var _job_dirty_at: int = 0          # ... the frame the first of them was asked
var rebakes: int = 0                # for tools: the tiles baked again,
var rebake_nodes: int = 0           # ... the nodes they read again,
var rebake_boxes: int = 0           # ... of this many in the marks' boxes,
var rebake_kept: int = 0            # ... and how many of them changed nothing and weren't stored
var rebake_wait_most: int = 0       # ... the most frames one waited, asked to begun,
var rebake_late_most: int = 0       # ... and past its due
var new_from: int = -1               # the store's marks from here on came in the tick being drawn (SimHost.marks_before; the first pane sets it). -1: none is new
var still: bool = false             # the match is held (a pause, or the match-over card): no tick will let those marks in, so all but the one under him come now (_late_ask)
var _late: Array = []                # the new trenches not yet cut into the tiles (_marks_ask): their places in the store
var _skip: int = -1                  # ... and the one the tiles baked now leave out
var tile_frames: float = 6.0          # frames a new tile takes from its start to its place in the picture, as it has been going (_store): a tile under a fast body is worth making only if he is over it longer
var _job_from: int = 0
var first: Array = []                # the tiles under the bodies and just ahead of a fast one, in the order they're needed: made before any other (RenderTileGround._under_bodies; the first pane sets it)
static var old_cut: bool = false     # tests only: a groove is read with the rest of the marks, by re-bakes, and no draft is made (slide_feet_check --old-cut)
static var burn_now: bool = false    # a beam's burn is cut into the tiles in the frame it comes, as a trench is (data/render/still-ground.json burns; --burnsnow). Off: it waits for a set of tiles
var _cuts: Array = []                # grooves that have come and aren't cut into the tiles yet, oldest first: the store's places (_cut_slice)
var own_lines: Array = []            # the lines bodies have just ploughed along (RenderPlough.lines; data/render/plough.json cutFirst). Empty: grooves are cut in the order they came
var own_cut: int = 0                 # pieces of theirs cut in the last frame, and how many of those past the frame's time (the checks)
var own_over: int = 0
var _first_n: int = 0                # how many of _cuts, from the front, lie on such a line
var _drafts: Dictionary = {}         # tiles standing as a draft: a wider tile's ground copied to finer points, and the grooves cut into it (_draft). Key -> that copied ground, without them
var _draft_of: Dictionary = {}       # ... key -> the level its ground was copied from
var _draft_dug: Dictionary = {}      # ... key -> how deep new craters' level floors dug it at its own points since it was copied (copies_keep), or not there
static var copies_wet: bool = false  # a tile with water in it can be a copy too (still-ground.json wetCopies): it had to be made whole, and a body slid on over unbroken ground till it was
var _draft_tops: Dictionary = {}     # ... key -> the water's top at each of its points, on the wider tile's own triangles as they're drawn; NAN: no water there. Not there: a dry copy
var _tops_next: Dictionary = {}      # ... and in the set in hand
static var copies_keep: bool = false # a new crater: a draft keeps its ground and takes the crater's floor at its own points (_draft_keep; data/render/still-ground.json copiesKeep)
static var copies_loose: bool = false # tests only: its outermost points at their own ground too (copies_keep_check --looseedge must fail)
static var keep_as_before: bool = false   # tests only: a crater's set cuts every groove of a copy again, and a heap the wider tile has no note of is a disagreement (copies_set_check's control)
static var keep_floor: int = 0        # tests only: where a kept copy works out a new crater's floor. 0: where it reaches; 1: at every point, as before; 2: where it reaches, but for one point (copies_set_check's control)
var floor_points: int = 0             # for tools: how many points that was
var crater_cuts: int = 0              # for tools: grooves cut again in the copies of a crater's set
static var grooves_keep: bool = false # a set with only heaps in it: a draft's grooves stay as they are (data/render/still-ground.json groovesKeep)
var heap_cuts: int = 0               # ... how many grooves were cut again in drafts for such sets
var copies_kept: int = 0             # ... how often one did,
var copies_again: int = 0            # ... and how often it was copied again all the same: it didn't agree with the wider tile
var _unburnt: Dictionary = {}        # ... key -> the beam burns it doesn't show, {record: true}: older ones, on ground no finer tile had been made for, so they weren't on screen before it either
var _near_memo: Array = [-1, 0, 0, PackedInt32Array(), 0]   # _groove_here's records: the tile, the store's count and hash they were read at, and they
var _again: Array = []               # drafts to copy again: the wider tile they're a copy of has changed
var _whole_next: Array = []          # tiles a groove reached that couldn't be a draft (water): made whole soon
var _dug: Dictionary = {}            # tiles a groove reached that no view looked at then: a draft as soon as one does (want)
var _dug_seen: Array = []            # ... and those one does now
# A mark's tiles, all in one frame (docs/rendering/ground-together.md). A crater's level floor moves the ground by hundreds of units on a hill; put in the picture a tile at a time, the tiles that had it stood
# beside those that hadn't, and past a tile's skirt you saw through the ground between them. So a set of marks is worked out of sight, over as many frames as it takes, and every tile of it changes in the same frame.
static var together: bool = RenderLook.TILE_TOGETHER   # false: each tile is shown as soon as it's done, as it was (ground_gap_check --as-before)
static var spread: bool = true        # tests only: false, a set's marks ask all their tiles in the frame it begins (ground_gap_check --at-once)
static var quick: bool = true         # tests only: false, every point of a set is read whole (_field_node), none worked out from what the tile holds (_quick_rows)
var _pending: Dictionary = {}        # the store's records no tile has yet, but for the grooves cut at once: place -> true
var _gone: Array = []                # ... and those the tiles have and the store no longer does, or that another stands for now: [a record's own numbers]
var _next: Array = []                # ... and parts of tiles to be read again for another reason: [key, rect, marks]
var _set_open: bool = false          # a set is being worked out:
var _set: Array = []                 # its marks, [the nodes' test (_reached), its ring, the coarsest level it's in, what _quick_rows needs of it or null] each,
var _set_todo: Array = []            # ... those that have still to ask their tiles, a few tiles a turn (_set_asks),
var _set_look: Array = []            # ... the tiles the first of them has still to look at, from this one on,
var _set_look_at: int = 0
var _set_look_sure: bool = false     # ... whether it's known to reach them all,
var _set_recs: Dictionary = {}       # ... their places in the store,
var _set_at: int = 0                 # ... the frame it began,
var _set_last: bool = false          # ... whether the last tile worked on was one of its own,
var _set_leave: int = 0              # ... the frames it may wait (_rebake_waits: the least of its tiles'),
var _set_drafts: Array = []          # ... the drafts it reaches, copied again last, from the wider tiles as they'll be,
var _ready: Dictionary = {}          # ... its tiles done: key -> [heights, water, colours, grooves, bare ground, the part read again, whether anything shows]
var _unpacked: Dictionary = {}       # ... those of either not made ready for the frame they're shown in yet (_set_pack), or changed since,
var _packed: Dictionary = {}         # ... and what that made of the others: key -> [whether it has grooves, the line's columns it changes, the line they were read by, its two pictures for the graphics card or null]
var _ready_d: Dictionary = {}        # ... and drafts: key -> [the copied ground, its level, the burns it leaves out, heights, colours, grooves]
var _half: Array = []                # ... and the draft being cut, some grooves a frame (_draft_on): [its key, what _ready_d will have, its heaps, the grooves to cut, how many are in, what they cut, apart, if burns lie under them]
var _hide_job: Dictionary = {}       # the records a set's own reads leave out (those still to come),
var _hide_all: Dictionary = {}       # ... and those anything else leaves out: the set's too, till it's in the picture
var _hide: Dictionary = {}           # ... the job's
var _hide_n: int = 0                 # counts their changes (_groove_here's memo)
var _back: Dictionary = {}           # a record another stands for counts still while that one is left out: for the job's reads,
var _back_job: Dictionary = {}       # ... for a set's,
var _back_all: Dictionary = {}       # ... and for anything else's
var _ent_hide: Dictionary = {}       # WorldStore's index as the job's reads have it (_parts)
var _hide_heaps: Array = []          # the heaps they leave out: [middle, reach squared]
var _craters: PackedInt32Array = PackedInt32Array()   # the store's craters,
var _heaps_at: PackedInt32Array = PackedInt32Array()  # ... its heaps,
var _holds: PackedInt32Array = PackedInt32Array()     # ... and its holes with water of their own
var _lipped: bool = false            # it holds a groove with a raised lip, or a merged mark: points are read whole
var _recs_seen: int = -1             # the planet's records as _rec_at was made
var _rec_at: Array = []              # [middles, reaches, whether it's water]
var _recs_on: Dictionary = {}        # tile -> whether one reaches it, whether water does
var _bs: Array = []                  # layer -> its nodes' ground without the marks, for the marks to be laid on again without reading it (_quick_rows). Empty: no mark was there when it was made
var _job_b := PackedFloat32Array()   # ... the job's
var _job_quick: bool = false         # its nodes are worked out (_quick_rows), not read
var _job_left: bool = false          # ... but for those in a heap, or a stopped body's earth: read whole, after the others
var _job_regroove: bool = false      # ... and a mark it's for may bring back grooves a bowl took
var _job_sea: bool = false           # ... whether a lake, a river or a hole's water may reach it
var _job_heap_at: Array = []         # ... the heaps on it: [middle, reach squared]
var _moves: Array = []               # the older holes a newer one filled or drained, as last asked for: World's own list, [the newer record, the older one] each (WorldStore.waterMoves)
var _wet_asks: Dictionary = {}       # ... and the holes whose water the next set reads again: a hash of the record's place -> its mark (_water_mark)
var _set_wets: Dictionary = {}       # the set's own part of those, for one that's dropped (_set_drop)
static var moves_on: bool = true     # tests only: false reads the new mark's own reach alone (rebake_reach_check --own-reach)
var _set_gone: Array = []            # the set's own part of _gone and _next, for one that's dropped (_set_drop)
var _set_next: Array = []
var _cut_count: int = 0              # the grooves cut at once so far,
var _q_at: int = -1                  # ... as _quick_list last read them.
var _q_kind := PackedInt32Array()    # The marks round the job's nodes, oldest first: 0 a crater, 1 a burn, 2 a groove,
var _q_mid := PackedVector3Array()   # ... the middle,
var _q_per := PackedFloat32Array()   # ... 1 / its radius squared (a groove's: of a ball that holds it),
var _q_out := PackedFloat32Array()   # ... how far it reaches, in radii squared,
var _q_dep := PackedFloat32Array()   # ... how deep,
var _q_rim := PackedFloat32Array()   # ... a crater's rim,
var _q_lev := PackedFloat32Array()   # ... and the ground at its middle, which its level floor takes;
var _q_a0 := PackedVector3Array()    # ... a groove's end,
var _q_run := PackedVector3Array()   # ... run,
var _q_rper := PackedFloat32Array()  # ... 1 / the run squared,
var _q_wide := PackedFloat32Array()  # ... and 1 / its half width squared
var _q_ring: Array = []              # a crater's record, and once a point asks how far its level floor may cut, the hill round it (floor_most)
# A new crater's level floor, till the set that puts it in the tiles is shown: the vertex stage draws it from the crater's first frame, as it does the bowl (tile_read.gdshaderinc tile_floor), on every tile alike, so
# there's nothing to wait for however wide the crater is, and the set's own frame changes next to nothing. What's worked out here (height_at) has it too (floor_lift).
static var floor_now: bool = true    # tests only: false, the floor comes with the tiles (ground_gap_check --floor-late)
var floors: Array = []               # the widest TILE_FLOORS of them: [the record, its direction, R / its radius, the ground at its middle, how far it has opened]
var floor_mats: Array = []           # the ground's and the water's material of every pane (RenderTileGround): they all take the floors, and lose them, in the frame the tiles change (floors_send)
var _floors_sent: int = 0            # how many they were last given
var last_fill: bool = false          # a pause begins, and this is the last frame filled till it ends: a set whose craters are still opening waits (_set_opened; the first pane sets it)
var _card_late: Dictionary = {}      # layers whose new numbers aren't on the graphics card yet: no view looks at them (_changed, layer_of)
var sets: int = 0                    # for tools: the sets shown,
var set_frames: Array = []           # ... and for the last of them the frames each took, from its marks' coming to the picture
var quick_nodes: int = 0             # ... and the nodes worked out, not read
var grooves: int = 0                 # grooves cut so far (none: nothing asks how deep they are)
var rounds_at: int = -1             # `version` when the tiles that came were last noted for RenderTileRims._rounds_ahead,
var rounds_ask: Dictionary = {}     # ... and those it hasn't worked out yet
var cards_wait: Dictionary = {}     # closed edges: the layers a groove changed this frame. They go to the graphics card once, with their edges laid (cards_go), not before that and again after
var hold_cards: bool = false
var sealed_at: int = -1             # `version` when the edges between tiles of one size were last given one height each (RenderTileRims.seal)
var drafts_made: int = 0             # for tools
var _at_lay: int = -1                # where height_at read last: the tile's layer (-1: too coarse for a groove), its point and the place past it (dug_there)
var _at_q: int = 0
var _at_a: float = 0.0
var _at_b: float = 0.0
var bodies: Array = []               # every body as this frame draws it: [strip x, depth, the ground its drawn height stood on] (SimHost.bodies_drawn; the first pane sets it). Empty: where the match has them
var _body_cols: Dictionary = {}     # the columns holding a body's own lift (_body_at): read at their middle again once he's gone
var _has_pads: bool = false
var _urgent_until: int = 0
var _ask_list: Array = []            # tiles asked for ahead of the camera, level 1 first
var _asked: Dictionary = {}
var _ask_until: int = 0
var ground: GroundField = null
var _standing: Array = []            # [multimesh, instance (-1: gone), x, z, its direction] of what a crater can take
var _stand_by: Dictionary = {}       # tile (TILE_GROOVE_LEVEL) -> those of them on it: what a groove takes, the tick it's cut
var _stand_ask: PackedInt64Array = PackedInt64Array()   # ... and the tiles the groove in hand reached
var _stood: Array = []               # [record, the thing (_standing's), its instance, its transform before] of the last things grooves took or lowered: a groove taken back gives them back (_close)
var cut_all: bool = false           # grooves were taken back this frame: those that came in their stead are cut in it too, whatever the time left
var _crater_seen: int = 0
var _crater_k: int = 0
var _reseat_due: bool = false        # a tile was baked again with the crater flatten on: what stands is looked at again once the rebakes are done
var _near_list: Array = []
var _near_made: bool = false
var _boot_f: int = 0
var _boot_i: int = 0
var _foots: Array = []               # [multimesh, next instance] still to be set on the ground
var _feet_own: Dictionary = {}       # the multimeshes that are set on new ground by whoever placed them (the crowd: PlanetView)
var _feet_due: Dictionary = {}       # tiles (TILE_GROOVE_LEVEL) with new ground: what stands on them is set down again
static var feet_follow: bool = true  # off (tools only): it stays where the load put it, on the widest tiles' ground
const FEET_A_FRAME: int = 80         # so many things a frame (about 11 us each on GitHub's machine), but none waits for more than FEET_LATE frames
const FEET_LATE: int = 2
static var feet_soon: bool = true    # off (a check's control): one tile's things a frame at least, the rest as the fill's time allows
var feet_cost: Array = [0, 0, 0, 0]  # the frame that took longest over them: tiles, things read, things set, us by the clock on the wall
static var feet_record: bool = false # tools only: feet_set keeps what's set down again (a headless run keeps no MultiMesh data)
var feet_set: Dictionary = {}        # ... [multimesh, instance] -> height
var feet_wet: Dictionary = {}        # [multimesh, instance] -> its shape: what the ground drawn now has water under. It comes back if finer ground there is dry
var _off := PackedFloat32Array()
var _off_col := PackedInt32Array()
var _off_img: Image
var _off_dirty: bool = false
var _off_axis := Vector3.ZERO
var reads: int = 0
## What a place's ground is called at strip x: "city" or "village". The line's biome says which only before the match's first tick, and after it neither, so a village made then came out a city's; and with the
## kept sizes (RenderTileStore) two tiles share their points, made at different times under two names (kept-points' check, planet 4 at medium: 33 points). So with those on it's the kind World's own record
## has for the nearest place, the same whenever it's asked. Without them it is as it was.
static var names_by_place: bool = true   # tests only: false asks the line's biome with the kept sizes too (tile_store_check --names-by-tick)
var _town_of: Dictionary = {}            # by column
## townPaint (data/render/still-ground.json): the record's name on every tile, kept sizes or not. Without it a village's ground made in the load is a village's, and each tile made once the match runs is a city's: with the
## camera still, pieces of it turned grey as finer ground came in.
static var town_paint: bool = false
var _towns: Array = []                   # the places on World's records, [direction, radius, name], read once a match: there are thousands of other records, and a fine tile asks for some 28 columns
var _towns_read: bool = false

func _town_name(x: float) -> String:
	if (kept == null and not (town_paint and field_world)) or not names_by_place:
		var pn: String = WorldBiomes.biomeAt(x)
		return pn if pn == "city" or pn == "village" else "city"
	var c: int = int(x / SimConst.COL) % SimConst.NC
	if _town_of.has(c):
		return _town_of[c]
	var at: float = ((float(c) + 0.5) * SimConst.COL - float(_S.frame0.x0)) / R
	var d: Vector3 = _p0 * cos(at) + _t0 * sin(at)
	if not _towns_read:
		_towns_read = true
		for rec in _S.fieldRecs:
			if str(rec.k) == "platform":
				_towns.append([Vector3(rec.px, rec.py, rec.pz), float(rec.r), "city" if int(P.kind[int(rec.id)]) == WorldPlanet.KIND_CITY else "village"])
	var out: String = "city"
	var least: float = INF
	for t in _towns:
		var off: float = ((t[0] as Vector3) - d).length() * R - float(t[1])
		if off < least:
			least = off
			out = t[2]
	_town_of[c] = out
	return out


var fill_us: int = 0
var given_us: int = 0         # ... and what it was given,
var cut_us: int = 0           # ... and what the digs cut in the frame they came took of it (_cut_slice: a trench is never late, whatever the slice)


## Ready for the match in S: its planet, its ring (a Whole ring, the one great circle a strip can lie on), its places.
func begin(S: SimState) -> void:
	_town_of.clear()
	_towns.clear()
	_towns_read = false
	LEVEL0 = level0_for(SimConst.PLANET_NC)   # the planet's size (World's planet-sizes): the match's columns are set before the view begins
	_S = S
	field_world = S.frame != null
	if field_world:
		P = SimField._planet(int(S.frame.seed), int(S.frame.gen))
		_F = WorldField.of(P)
		R = float(SimField.R)
		_place_mask(S)
		for rec in S.fieldRecs:
			if str(rec.k) == "pad" or str(rec.k) == "lot":
				_has_pads = true   # World's lots: a place's ground is in the records, and the band's heights aren't needed
				break
		var f0: Array = frame_at(float(S.frame0.x0), S.frame0)
		_p0 = f0[0]
		_t0 = f0[1]
		_s0 = f0[2]
	else:
		P = WorldPlanet.make(int(S.planetRing.seed))
		R = float(P.R)
		var ring: Dictionary = WorldRingPick.ringFrom(S.planetRing.c, int(S.planetRing.cols), S.planetRing.t)
		_u = Vector3(ring.u[0], ring.u[1], ring.u[2])
		_v = Vector3(ring.v[0], ring.v[1], ring.v[2])
		_c = Vector3(ring.c[0], ring.c[1], ring.c[2])
		_touch_x = float(WorldPlanet.touchCol()) * SimConst.COL
		_place_mask(S)
	var ih: Array[Image] = []
	var ic: Array[Image] = []
	var eh := PackedFloat32Array()
	eh.resize(TEX * TEX)
	var ec := PackedByteArray()
	ec.resize(TEX * TEX * 4)
	var ih0 := Image.create_from_data(TEX, TEX, false, Image.FORMAT_RF, eh.to_byte_array())
	_two = floor_adds
	if _two:
		ih0.convert(Image.FORMAT_RGF)
	var ic0 := Image.create_from_data(TEX, TEX, false, Image.FORMAT_RGBA8, ec)
	for k in range(POOL):
		ih.append(ih0)
		ic.append(ic0)
	kept = RenderTileStore.new() if RenderTileStore.on and RenderTileGround.rims else null
	var places: int = POOL + (RenderTileStore.tiles() if kept != null else 0)
	hts = Texture2DArray.new()
	hts.create_from_images(ih)
	ids = Texture2DArray.new()
	ids.create_from_images(ic)
	_keys.resize(places)
	_keys.fill(-1)
	_stamp.resize(places)
	_stamp.fill(0)
	_hs.resize(places)
	_gs.resize(places)
	_bs.resize(places)
	for q in range(places):
		_gs[q] = PackedFloat32Array()
		_bs[q] = PackedFloat32Array()
	if together and field_world:   # the marks there already are in every tile from its first bake
		_marks_n = int(S.storeN)
		_marks_hash = int(S.storeHash)
		_marks_was = S.store.slice(0, _marks_n * WorldStore.STRIDE)
		for k in range(_marks_n):
			_note(k)
		_moves = WorldStore.waterMoves(S).duplicate() if WorldFill.floodOn() else []
	_wets.resize(places)
	_cs.resize(places)
	_wet_tile.resize(places)
	_off.resize(OFF_N * 2)
	_off_col.resize(OFF_N)
	_off_col.fill(-1)
	_off_img = Image.create_from_data(OFF_N, 1, false, Image.FORMAT_RGF, _off.to_byte_array())
	off_tex = ImageTexture.create_from_image(_off_img)
	_foots.clear()
	_feet_own.clear()
	_feet_due.clear()
	feet_wet.clear()


## Per column, how far inside a place's band: the buildings stand on the strip's ground, so its heights hold there.
func _place_mask(S: SimState) -> void:
	if mask2d:
		_place_mask2(S)
	var nc: int = SimConst.NC
	var dist := PackedFloat32Array()
	dist.resize(nc)
	dist.fill(1.0e9)
	for b in S.buildings:
		var half: float = float(b.w) * 0.5 + RenderLook.TILE_PLACE_MARGIN
		var bx: float = float(b.g.x)
		var c0: int = int(floor((bx - half) / SimConst.COL))
		var c1: int = int(floor((bx + half) / SimConst.COL))
		for c in range(c0, c1 + 1):
			dist[posmod(c, nc)] = 0.0
	for pass_i in range(2):
		for c in range(nc):
			dist[c] = minf(dist[c], dist[posmod(c - 1, nc)] + SimConst.COL)
		for c in range(nc - 1, -1, -1):
			dist[c] = minf(dist[c], dist[(c + 1) % nc] + SimConst.COL)
	_place.resize(nc)
	for c in range(nc):
		_place[c] = 1.0 - smoothstep(0.0, RenderLook.TILE_PLACE_EASE, dist[c])


## The frame at strip x on the line: the point, the heading there, and toward the camera. fr: the sim's frame on a field
## world (S.frame, or S.frame0, the plan the world's things were laid in); the ring's, on gen 2.
func frame_at(x: float, fr = null) -> Array:
	if fr != null:
		var a0: float = SimWrap.sdx(fr.x0, x) / R
		var c0: float = cos(a0)
		var s0: float = sin(a0)
		var p := Vector3(fr.px, fr.py, fr.pz)
		var t := Vector3(fr.tx, fr.ty, fr.tz)
		var p1: Vector3 = (p * c0 + t * s0).normalized()
		var t1: Vector3 = (t * c0 - p * s0).normalized()
		return [p1, t1, t1.cross(p1).normalized()]
	var a: float = (x - _touch_x) / R
	var co: float = cos(a)
	var si: float = sin(a)
	return [(_u * co + _v * si).normalized(), (_v * co - _u * si).normalized(), -_c]


## The planet's direction at strip x and depth z, as the shared placement (bend.gdshaderinc) has it.
func dir_at(x: float, z: float, fr = null) -> Vector3:
	var f: Array = frame_at(x, fr)
	var zr: float = z / R
	return ((f[0] as Vector3) * cos(zr) + (f[2] as Vector3) * sin(zr)).normalized()


## The tile's key, and the direction of its node a, b (0 to CELLS on the tile, a step outside either way).
static func key_of(f: int, L: int, i: int, j: int) -> int:
	return f | (L << 3) | (i << 6) | (j << 15)   # i and j up to 511: huge's finest level has 192 tiles to an edge


## A face edge of the planet's cube: a quarter of the way round (38,400 units at medium).
static func edge() -> float:
	return float(SimConst.PLANET_NC) * SimConst.COL / 4.0


## Level 0's tiles to a face edge for a planet of cols columns: about 12,800 units a tile, so the five levels' node spacing runs about 512 down to
## 32 at every size (tiny 1, small 2, medium 3, big 6, huge 12).
static func level0_for(cols: int) -> int:
	return maxi(1, int(round(float(cols) * SimConst.COL / 4.0 / 12800.0)))


static func level_n(L: int) -> int:
	return LEVEL0 << L


static func node_dir(f: int, n: int, i: int, j: int, a: int, b: int) -> Vector3:
	var size: float = 2.0 / float(n)
	var s: float = -1.0 + (float(i) + float(a) / float(CELLS)) * size
	var t: float = -1.0 + (float(j) + float(b) / float(CELLS)) * size
	var fc: Array = FACES[f]
	return ((fc[0] as Vector3) + (fc[1] as Vector3) * tan(s * PI / 4.0) + (fc[2] as Vector3) * tan(t * PI / 4.0)).normalized()


## Where _field_node reads point (a, b) of tile k: node_dir, but for a tile at the edge of a cube's face, whose outer row past the edge has the edge's own ground where World's lattice falls on its cells.
func _point_dir(k: int, a: int, b: int) -> Vector3:
	var n: int = level_n((k >> 3) & 7)
	var i: int = (k >> 6) & 511
	var j: int = (k >> 15) & 511
	if _edge_held(n):
		a = clampi(a, -i * CELLS, (n - i) * CELLS)
		b = clampi(b, -j * CELLS, (n - j) * CELLS)
	return node_dir(k & 7, n, i, j, a, b)


func _edge_held(n: int) -> bool:
	var nN: int = WorldField.cells()
	return field_world and (nN % (n * CELLS) == 0 if n * CELLS <= nN else (nN * 4) % (n * CELLS) == 0)


## The node's height and palette id: the planet's, the strip's own near the line and inside a place's band.
func node(d: Vector3) -> Array:
	reads += 1
	WorldPlanet.surfAt(P, d.x, d.y, d.z)
	var h: float = float(P.outH)
	var bi: int = int(P.outB)
	var fi: int = int(P.outF)
	var nm: String = WorldClimate.fineName(fi) if fi >= 0 else str(WorldPlanetWorld.BIOME_NAME[clampi(bi, 0, WorldPlanetWorld.BIOME_NAME.size() - 1)])
	var z: float = -d.dot(_c)
	z = asin(clampf(z, -1.0, 1.0)) * R
	var az: float = absf(z)
	if az < RenderLook.TILE_PLACE_DEPTH + RenderLook.TILE_PLACE_EASE:
		var x: float = fposmod(atan2(d.dot(_v), d.dot(_u)) * R + _touch_x, SimConst.W)
		var col: float = x / SimConst.COL
		var i0: int = int(col) % SimConst.NC
		var i1: int = (i0 + 1) % SimConst.NC
		var w: float = maxf(1.0 - smoothstep(RenderLook.TILE_LINE_NEAR, RenderLook.TILE_LINE_FAR, az), place_at(x, z) * (1.0 - smoothstep(RenderLook.TILE_PLACE_DEPTH, RenderLook.TILE_PLACE_DEPTH + RenderLook.TILE_PLACE_EASE, az)))
		if w > 0.0:
			h = lerpf(h, lerpf(float(_S.base[i0]), float(_S.base[i1]), col - floor(col)), w)
			if w > 0.5:
				nm = WorldBiomes.fineNameAt((float(i0) + 0.5) * SimConst.COL)
	if not _pal.has(nm):
		_pal[nm] = RenderBiomeLook.id_of(nm)
	return [h, int(_pal[nm])]


## The two-axis place mask: every building whose footprint reaches the band marks its cells (its footprint and TILE_PLACE_MARGIN round it), and
## each cell takes its distance from the nearest marked one (a chamfer pass both ways, wrapping along the line), eased out over TILE_PLACE_EASE.
func _place_mask2(S: SimState) -> void:
	var zmax: float = RenderLook.TILE_PLACE_DEPTH + RenderLook.TILE_PLACE_EASE
	_p2_nx = int(ceil(SimConst.W / PLACE_CELL))
	_p2_nz = int(ceil(2.0 * zmax / PLACE_CELL)) + 1
	_p2_z0 = -zmax
	var nx: int = _p2_nx
	var nz: int = _p2_nz
	var dist := PackedFloat32Array()
	dist.resize(nx * nz)
	dist.fill(1.0e9)
	var m: float = RenderLook.TILE_PLACE_MARGIN
	for b in S.buildings:
		var g = b.g
		var hz: float = float(g.d) * 0.5 + m
		if absf(float(g.z)) - hz > zmax:
			continue
		var hx: float = float(g.w) * 0.5 + m
		var j0: int = maxi(int(floor((float(g.z) - hz - _p2_z0) / PLACE_CELL)), 0)
		var j1: int = mini(int(floor((float(g.z) + hz - _p2_z0) / PLACE_CELL)), nz - 1)
		var i0: int = int(floor((float(g.x) - hx) / PLACE_CELL))
		var i1: int = int(floor((float(g.x) + hx) / PLACE_CELL))
		for j in range(j0, j1 + 1):
			for i in range(i0, i1 + 1):
				dist[j * nx + posmod(i, nx)] = 0.0
	var dg: float = PLACE_CELL * sqrt(2.0)
	for pass_i in range(2):
		for j in range(nz):
			for i in range(nx):
				var o: int = j * nx + i
				var v: float = dist[o]
				v = minf(v, dist[j * nx + posmod(i - 1, nx)] + PLACE_CELL)
				if j > 0:
					var u: int = (j - 1) * nx
					v = minf(v, dist[u + i] + PLACE_CELL)
					v = minf(v, minf(dist[u + posmod(i - 1, nx)], dist[u + (i + 1) % nx]) + dg)
				dist[o] = v
		for j in range(nz - 1, -1, -1):
			for i in range(nx - 1, -1, -1):
				var o: int = j * nx + i
				var v: float = dist[o]
				v = minf(v, dist[j * nx + (i + 1) % nx] + PLACE_CELL)
				if j < nz - 1:
					var u: int = (j + 1) * nx
					v = minf(v, dist[u + i] + PLACE_CELL)
					v = minf(v, minf(dist[u + posmod(i - 1, nx)], dist[u + (i + 1) % nx]) + dg)
				dist[o] = v
	_p2.resize(nx * nz)
	for o in range(nx * nz):
		_p2[o] = 1.0 - smoothstep(0.0, RenderLook.TILE_PLACE_EASE, dist[o])


## How far inside a place's band a point is: at strip x (along the laid line) and signed depth z, the two-axis mask's weight (bilinear), or with
## it off the column mask's at x, as before.
func place_at(x: float, z: float) -> float:
	if not mask2d or _p2.is_empty():
		return _place[int(fposmod(x, SimConst.W) / SimConst.COL) % SimConst.NC] if _place.size() == SimConst.NC else 0.0
	var fx: float = fposmod(x, SimConst.W) / PLACE_CELL - 0.5
	var fz: float = clampf((z - _p2_z0) / PLACE_CELL - 0.5, 0.0, float(_p2_nz - 1))
	var i0: int = int(floor(fx))
	var j0: int = int(floor(fz))
	var j1: int = mini(j0 + 1, _p2_nz - 1)
	var a: int = posmod(i0, _p2_nx)
	var b: int = posmod(i0 + 1, _p2_nx)
	var tx: float = fx - floor(fx)
	var tz: float = fz - float(j0)
	return lerpf(lerpf(_p2[j0 * _p2_nx + a], _p2[j0 * _p2_nx + b], tx), lerpf(_p2[j1 * _p2_nx + a], _p2[j1 * _p2_nx + b], tx), tz)


## The palette id the tiles draw at planet direction d (RenderBiomeLook.id_of): what the ground is there, for a mark's look (ground B, G0;
## the EP's answer of 2026-12-18: the render reads it at the mark's centre, nothing is added to the sim). As a node there reads it: inside a
## place's band its city or village, else the field's fine biome (the planet's off a field world). Read only, float64.
func palette_at(d: Vector3) -> int:
	if not field_world or _S == null:
		return int(node(d)[1])
	var zs: float = asin(clampf(d.dot(_s0), -1.0, 1.0)) * R
	var pz: float = absf(zs)
	if _place.size() == SimConst.NC and pz < RenderLook.TILE_PLACE_DEPTH + RenderLook.TILE_PLACE_EASE:
		var px: float = fposmod(float(_S.frame0.x0) + atan2(d.dot(_t0), d.dot(_p0)) * R, SimConst.W)
		if place_at(px, zs) * (1.0 - smoothstep(RenderLook.TILE_PLACE_DEPTH, RenderLook.TILE_PLACE_DEPTH + RenderLook.TILE_PLACE_EASE, pz)) > 0.5:
			var pn: String = _town_name(px)
			if not _pal.has(pn):
				_pal[pn] = RenderBiomeLook.id_of(pn)
			return int(_pal[pn])
	var fi: int = WorldField.fine(P, d.x, d.y, d.z)
	var nm: String = WorldClimate.fineName(fi) if fi > 0 else str(WorldPlanetWorld.BIOME_NAME[clampi(WorldField.biome(P, d.x, d.y, d.z), 0, WorldPlanetWorld.BIOME_NAME.size() - 1)])
	if not _pal.has(nm):
		_pal[nm] = RenderBiomeLook.id_of(nm)
	return int(_pal[nm])


## The load's last step: the finer ground round the fight's start, so the first look is at 128. True when it's there.
func boot_near(budget_us: int) -> bool:
	if _near_list.is_empty() and not _near_made:
		_near_made = true
		var f0: Variant = _S.frame
		var cx: float = middle_x(_S)
		for dx in [0.0, -1600.0, 1600.0, -3200.0, 3200.0]:
			for dz in [0.0, -1600.0, 1600.0]:
				var d: Vector3 = dir_at(cx + dx, dz, f0)
				for L in [2, 1]:
					var k: int = key_at(d, L)
					if not _layer.has(k) and not _near_list.has(k):
						_near_list.append(k)
	var t0: int = clock_us()
	while clock_us() - t0 < budget_us:
		if _job_key < 0:
			if _near_list.is_empty():
				return true
			var k: int = _near_list.pop_front()
			if _layer.has(k):
				continue
			_start(k)
		if not _fill_job(t0, budget_us):
			return false
	return false


## Where the fighters are along the line: their middle, by the shortest arc from the first (the near tiles are made
## around it, and the test turn's pivot is there).
static func middle_x(S: SimState) -> float:
	if S.hordeOn:
		return live_middle(S)
	var x0: float = float(S.fighters.front().x)
	var sum: float = 0.0
	for f in S.fighters:
		sum += SimWrap.sdx(x0, float(f.x))
	return SimWrap.wrap(x0 + sum / float(S.fighters.size()))


## The horde: the middle of the bodies in the fight, by the shortest arc from the first; an away body (parked straight up, its x where it left) is not
## one. Every body, should none be in the fight.
static func live_middle(S: SimState) -> float:
	var live: Array = S.fighters.filter(func(f): return not f.out)
	if live.is_empty():
		live = S.fighters
	var x0: float = float(live.front().x)
	var sum: float = 0.0
	for f in live:
		sum += SimWrap.sdx(x0, float(f.x))
	return SimWrap.wrap(x0 + sum / float(live.size()))


## The tile of level L a direction falls in.
static func key_at(d: Vector3, L: int) -> int:
	var ad := Vector3(absf(d.x), absf(d.y), absf(d.z))
	var f: int
	if ad.x >= ad.y and ad.x >= ad.z:
		f = 0 if d.x > 0.0 else 1
	elif ad.y >= ad.z:
		f = 2 if d.y > 0.0 else 3
	else:
		f = 4 if d.z > 0.0 else 5
	var fc: Array = FACES[f]
	var w: float = (fc[0] as Vector3).dot(d)
	var n: int = level_n(L)
	var i: int = clampi(int((atan((fc[1] as Vector3).dot(d) / w) / (PI / 4.0) + 1.0) * 0.5 * float(n)), 0, n - 1)
	var j: int = clampi(int((atan((fc[2] as Vector3).dot(d) / w) / (PI / 4.0) + 1.0) * 0.5 * float(n)), 0, n - 1)
	return key_of(f, L, i, j)


## The load's step: level 0's tiles, a slice a call. True when they are all there.
func boot(budget_us: int) -> bool:
	var t0: int = clock_us()
	var n: int = LEVEL0
	while _boot_f < 6:
		var k: int = key_of(_boot_f, 0, _boot_i % n, _boot_i / n)
		if not _layer.has(k):
			if _job_key != k:
				_start(k)
			if not _fill_job(t0, budget_us):
				return false
		_boot_i += 1
		if _boot_i >= n * n:
			_boot_i = 0
			_boot_f += 1
		if clock_us() - t0 > budget_us:
			return _boot_f >= 6
	return true


func has(k: int) -> bool:
	return _layer.has(k)


func layer_of(k: int) -> int:
	var lay: int = int(_layer.get(k, -1))
	if lay >= 0 and not _card_late.is_empty() and _card_late.has(lay):
		_to_card(lay)
	return lay


## The clock the fill's budgets read: the wall's in play; in a capture (steady_fill) the work clock, which only spend() moves.
static func clock_us() -> int:
	return _vclock if steady_fill else Time.get_ticks_usec()


## Work done, at its fixed cost in microseconds, on the capture's clock (nothing in play).
static func spend(us: int) -> void:
	_vclock += us


## Has any tile over one of these directions been stored, or let go, since version `since`?
func stored_under(since: int, dirs: PackedVector3Array) -> bool:
	if since == version:
		return false
	if _stored.is_empty() or int(_stored[0][0]) > since + 1:
		return true   # further back than the log goes
	for e in _stored:
		if int(e[0]) <= since:
			continue
		for k in [int(e[1]), int(e[2])]:
			if k < 0:
				continue
			for d in dirs:
				if key_at(d, (k >> 3) & 7) == k:
					return true
	return false


## A pane is choosing its tiles again: what it wants from here on is what it's using.
func begin_wants(pane_id: int) -> void:
	_live_now = {}
	_live[pane_id] = _live_now


## A pane no longer draws: its tiles can go.
func forget_wants(pane_id: int) -> void:
	_live.erase(pane_id)


## The layer tile k can take: its own place where its size is kept (RenderTileStore), else a free one, else the least recently wanted that no pane is using. -1 when there is none.
func _free_slot(k: int) -> int:
	if kept != null and RenderTileStore.place_of(k) >= 0:
		return POOL + RenderTileStore.place_of(k)
	var slot: int = -1
	var oldest: int = 2147483647
	for q in range(POOL):
		if _keys[q] < 0:
			return q
		if ((_keys[q] >> 3) & 7) > 0 and _stamp[q] < oldest:
			var used: bool = false
			for keys in _live.values():
				if keys.has(_keys[q]):
					used = true
					break
			if not used:
				oldest = _stamp[q]
				slot = q
	return slot


## A pane wants this tile drawn at this distance from its pivot. The tile's kept fresh; a missing one joins the queue.
func want(k: int, dist: float, show: float = 0.0) -> void:
	_live_now[k] = true
	if _door.has(k):
		return
	if show > 0.0:
		_show[k] = maxf(show, float(_show.get(k, 0.0)))
	if _layer.has(k):
		_stamp[int(_layer[k])] = _frame
	elif _dug.has(k):
		_dug.erase(k)
		_dug_seen.append(k)
	elif (not _wanted.has(k) or dist < float(_wanted[k])) and not _on_draft(k):
		_wanted[k] = dist


## Ask for the ground under a place the camera will reach: strip x on the line (fr: the frame to read it through), the line
## either side and three depths, level 1 first so something finer than the bake is there soonest. The meteor's send names its
## landing here; RenderTileGround looks ahead of anything flying fast. A tile already there, or already asked for, is left.
func ask_around(x: float, fr = null) -> void:
	for L in [1, 2]:
		var step: float = edge() / float(level_n(L))
		var dx: float = -RenderLook.TILE_ASK_REACH
		while dx <= RenderLook.TILE_ASK_REACH:
			for dz in [0.0, -RenderLook.TILE_ASK_DEPTH, RenderLook.TILE_ASK_DEPTH]:
				var k: int = key_at(dir_at(x + dx, dz, fr), L)
				if not _layer.has(k) and not _asked.has(k):
					_asked[k] = true
					_ask_list.append(k)
			dx += step
	_ask_until = _frame + RenderLook.TILE_ASK_FRAMES


## How many asked-for tiles are still to come.
func asked_left() -> int:
	return _ask_list.size()


## The frame's slice: the coarsest wanted level, nearest first, then what's been asked for ahead, while the budget lasts. More of it while the ground
## round the camera is still coarse (arriving at a new place is when it shows), and while asked-for tiles are coming.
func fill(budget_us: int) -> void:
	_frame += 1
	var t0: int = clock_us()
	if door_on and not _door.is_empty():
		_door_let()
	for k in _wanted:
		if float(_wanted[k]) < RenderLook.TILE_URGENT_NEAR:
			_urgent_until = _frame + 30
			break
	if _frame < _urgent_until:
		if frame_room:
			budget_us = maxi(budget_us, RenderLook.TILE_FILL_US * RenderLook.TILE_URGENT_X)
	elif _frame < _ask_until and not _ask_list.is_empty():
		budget_us = maxi(budget_us, RenderLook.TILE_ASK_US)
	given_us = budget_us
	var full: bool = false
	if field_world:
		_marks_ask()
		_cut_slice(t0, budget_us)
		cut_us = clock_us() - t0
		if not _rebake.is_empty():
			_rebake_waits()
		if not _set_todo.is_empty():
			_set_asks()   # (some every frame, though the cuts above took all its time)
	while clock_us() - t0 < budget_us:
		if not _set_todo.is_empty():
			_set_asks()
			continue
		if together and _rebake.is_empty() and (_set_open or not _ready.is_empty()) and not (_job_key >= 0 and _job_part) and (not _half.is_empty() or not _set_drafts.is_empty() or not _unpacked.is_empty() or _set_opened()):
			if not _half.is_empty():
				_draft_on(t0, budget_us)
			elif _set_drafts.is_empty() and not _unpacked.is_empty():
				for k in _unpacked:
					_set_pack(k)
					break
			elif _set_drafts.is_empty():
				_set_show()
				_set_begin()   # (what came meanwhile)
			else:
				var dk: int = _set_drafts.pop_front()
				if _drafts.has(dk) and not _draft(dk, true):
					_unpacked.erase(dk)
					_ready_d[dk] = []   # (the wider tile's ground will hold water there: no copy can. The wider one is drawn till it's made whole)
			continue
		if not _rebake.is_empty() and (_job_key < 0 or (not _job_due and _held.is_empty())):
			var rk: int = _rebake_pick()
			var due: bool = rk >= 0 and _due_of(rk) <= _frame
			if together and due and _frame > _set_at + _set_leave + RenderLook.TILE_SET_SHARE and (_job_key >= 0 or (_set_last and (not _held.is_empty() or not _wanted.is_empty()))):
				due = false   # a great crater's set, hundreds of tiles: turn about with the tiles a view hasn't got yet
				rk = -1
			if _job_key >= 0:
				if due:
					_hold()   # a rebake that's due first (the ground under a body at once): the job going is set aside, and goes on where it stopped
				else:
					rk = -1
			elif not due and not _held.is_empty():
				rk = -1   # the job set aside goes on before any rebake not yet due
			if rk >= 0:
				_begin_rebake(rk, due)
		if _job_key < 0 and not _held.is_empty():
			_resume()
		if _job_key < 0:
			var best: int = -1
			var bd: float = INF
			var bl: int = LEVELS
			for part in range(3):   # the wide tiles under the bodies, then those a groove waits for, then the bodies' fine ones
				for k in (first if part != 1 else _whole_next):
					if (part == 1 or (((int(k) >> 3) & 7) < RenderLook.TILE_GROOVE_LEVEL) == (part == 0)) and not _layer.has(k) and not _door.has(k) and _free_slot(int(k)) >= 0 and not _on_draft(k):
						best = k
						break
				if best >= 0:
					break
			if best < 0 and queue_on and not _show.is_empty():
				var most: float = -1.0
				for k in _wanted:
					var sh: float = float(_show.get(k, 0.0))
					if sh > most or (sh == most and int(k) < best):
						most = sh
						best = int(k)
			for k in (_wanted if best < 0 else {}):
				var kl: int = (int(k) >> 3) & 7
				if kl < bl or (kl == bl and float(_wanted[k]) < bd):
					bl = kl
					bd = float(_wanted[k])
					best = k
			if best < 0:
				while best < 0 and not _ask_list.is_empty():
					var ak: int = _ask_list.pop_front()
					_asked.erase(ak)
					if not _layer.has(ak) and not _door.has(ak) and not _on_draft(ak):
						best = ak
			for k in (_drafts if best < 0 else {}):   # last, the drafts no view looks at: whole. One in view stands as it is, or the ground beside a trench would change shape while he looks at it
				if not _looked_at(k):
					best = k
					break
			if best < 0:
				if _set_last and not _rebake.is_empty():
					_set_last = false
					continue
				break
			_set_last = false
			_wanted.erase(best)
			_whole_next.erase(best)
			if _layer.has(best) and not _drafts.has(best):
				continue
			if not _layer.has(best) and _free_slot(best) < 0:
				full = true
				break   # every layer is in use: keep what's drawn, and what's missing is asked for again when the view moves
			_start(best)
			_job_from = _frame
		if not _fill_job(t0, budget_us):
			break
	if not _card_late.is_empty():
		for lay in _card_late.keys().slice(0, RenderLook.TILE_CARD_LATE):
			_to_card(lay)
	_feet_slice(t0, budget_us)
	_foot_slice(t0, budget_us)
	_crater_slice()
	fill_us = clock_us() - t0
	_owed = (_owed or not _wanted.is_empty()) and not full
	_wanted.clear()
	_show.clear()
	if (_kept and _frame - _walk_at >= RenderLook.TILE_WALK_FRAMES) or (_owed and _job_key < 0 and _held.is_empty() and _rebake.is_empty()):
		walks += 1
		_walk_at = _frame
		_owed = false
		_kept = false


## A job: tile k's nodes, all of them, or a rebake's rect of a stored tile (its other nodes stay as stored).
func _start(k: int, rect: PackedInt32Array = PackedInt32Array(), by = null) -> void:
	_job_key = k
	_job_at = 0
	_op_key = -1
	_job_any_wet = false
	_job_due = false
	_job_dirty = PackedInt32Array()
	_job_dirty_by = []
	_job_reads = 0
	_job_skips = 0
	var lay: int = int(_layer.get(k, -1))
	_job_part = not rect.is_empty() and lay >= 0
	_job_draft = _job_part and _drafts.has(k)
	var at: Array = _ready.get(k, []) if _job_part else []   # (its set had it once already)
	if at.is_empty() and _job_part:
		at = _as_shown(lay)
	_hide_use(_hide_job if _job_part else _hide_all, _back_job if _job_part else _back_all)
	_job_quick = false
	_job_left = false
	_job_b = (at[4] as PackedFloat32Array).duplicate() if _job_part else PackedFloat32Array()
	if _job_b.is_empty():
		_job_b.resize(TEX * TEX)
		if _job_part and not _job_draft:   # no mark was there when it was made: its ground is bare, but for the grooves cut into it since
			_job_b = (at[0] as PackedFloat32Array).duplicate()
			for q in range((at[3] as PackedFloat32Array).size()):
				_job_b[q] -= at[3][q]
	_job_g = (at[3] as PackedFloat32Array).duplicate() if _job_part else PackedFloat32Array()
	if _job_g.is_empty():
		_job_g.resize(TEX * TEX)
	_job_by = by if _job_part else null
	_job_read = PackedByteArray()
	if not _job_part:
		_job_rect = PackedInt32Array([0, 0, TEX - 1, TEX - 1])
		_job_h.resize(TEX * TEX)
		_job_t.resize(TEX * TEX)
		_job_c.resize(TEX * TEX * 4)
		_job_was_wet = false
	else:
		_job_rect = rect
		_job_h = (at[0] as PackedFloat32Array).duplicate()
		var ws: PackedFloat32Array = at[1]
		if ws.is_empty():
			_job_t = PackedFloat32Array()
			_job_t.resize(TEX * TEX)
		else:
			_job_t = ws.duplicate()
		_job_c = (at[2] as PackedByteArray).duplicate()
		_job_was_wet = _wet_tile[lay] != 0 or not ws.is_empty()
		_job_read.resize(TEX * TEX)
	_job_n = (_job_rect[2] - _job_rect[0] + 1) * (_job_rect[3] - _job_rect[1] + 1)
	_job_marks = field_world and ((k >> 3) & 7) >= 1 and int(_S.storeN) > 0
	_job_heaps = _job_marks and _heaps_now()
	_job_earth = RenderSlideHeap.of(_S, R) if _job_heaps and RenderSlideHeap.active() else []
	if field_world:
		_job_recs = _records_reach(k)
		_job_lakes = _lakes_reach(k)
		var nc: int = level_n((k >> 3) & 7) * CELLS
		var nw: int = WorldField.cells()
		_job_free = (nc <= nw and nw % nc != 0) or (nc > nw and (nw * 4) % nc != 0)   # (_field_node's own test)
		_job_wet = true   # level 0 too: in fast flight it lies under the fight for much of a crossing, and a lake without its water reads as a brown table
		var n: int = level_n((k >> 3) & 7)
		var c: Vector3 = node_dir(k & 7, n, (k >> 6) & 511, (k >> 15) & 511, CELLS / 2, CELLS / 2)
		_job_band = absf(c.dot(_s0)) * R < RenderLook.TILE_PLACE_DEPTH + RenderLook.TILE_PLACE_EASE + edge() / float(n)
		if together and _job_part and not _job_draft and _job_by != null:
			_quick_start(k)
	if not _hide_heaps.is_empty() and not _job_earth.is_empty():
		_job_earth = _job_earth.filter(func(b) -> bool: return not _hide.has(b.k))


static var marks_once: bool = false   # tests only: as it was until 29 December (rebake_reach_check --marksonce)

## Whether the job's points take marks and which heaps lie there, as the match has them NOW: _start looked when the tile was begun. Without it a tile begun before the match's first mark, or while a stopped body's heap was still
## to be shown, left that heap out when it read its points again, and nothing asked them after (planet 7: 36.7 units short from tick 191 to tick 2398).
func _job_marks_again() -> void:
	_job_marks = field_world and ((_job_key >> 3) & 7) >= 1 and int(_S.storeN) > 0
	_job_heaps = _job_marks and _heaps_now()
	_job_earth = RenderSlideHeap.of(_S, R) if _job_heaps and RenderSlideHeap.active() else []
	if not _hide_heaps.is_empty() and not _job_earth.is_empty():
		_job_earth = _job_earth.filter(func(b) -> bool: return not _hide.has(b.k))


## Does any place's or water's record reach this tile? Most don't, and then its nodes read none. Looked at once a tile: the records are the planet's, and stay for the match.
func _records_reach(k: int) -> bool:
	return _recs_reach(k)[0]


## May its nodes have water from the records? With the holes' water apart (WorldFill.floodOn) only a lake or a river gives any; without, a hole's flood is read with them.
func _lakes_reach(k: int) -> bool:
	return all_water or not WorldFill.floodOn() or _recs_reach(k)[1]


## ... [any, any of water].
func _recs_reach(k: int) -> Array:
	if _S.fieldRecs.size() != _recs_seen:
		_recs_seen = _S.fieldRecs.size()
		_recs_on = {}
		var mid := PackedVector3Array()
		var far := PackedFloat32Array()
		var wet := PackedByteArray()
		for rec in _S.fieldRecs:
			var kd: String = str(rec.k)
			mid.append(Vector3(rec.px, rec.py, rec.pz) if kd == "platform" else Vector3(rec.c[0], rec.c[1], rec.c[2]))
			far.append(float(rec.r) + float(rec.blend) if kd == "platform" else float(rec.r) + float(rec.get("blend", 0.0)))
			wet.append(1 if kd == "lake" or kd == "river" else 0)
		_rec_at = [mid, far, wet]
	if _recs_on.has(k):
		return _recs_on[k]
	var n: int = level_n((k >> 3) & 7)
	var c: Vector3 = node_dir(k & 7, n, (k >> 6) & 511, (k >> 15) & 511, CELLS / 2, CELLS / 2)
	var reach: float = edge() / float(n)
	var out: Array = [false, false]
	var at: PackedVector3Array = _rec_at[0]
	var by: PackedFloat32Array = _rec_at[1]
	var sea: PackedByteArray = _rec_at[2]
	for q in range(at.size()):
		if (at[q] - c).length() * R < by[q] + reach:
			out[0] = true
			if sea[q] != 0:
				out[1] = true
				break
	_recs_on[k] = out
	return out


func _fill_job(t0: int, budget_us: int) -> bool:
	var f: int = _job_key & 7
	var L: int = (_job_key >> 3) & 7
	var i: int = (_job_key >> 6) & 511
	var j: int = (_job_key >> 15) & 511
	var n: int = level_n(L)
	var a0: int = _job_rect[0]
	var b0: int = _job_rect[1]
	var rw: int = _job_rect[2] - a0 + 1
	if _job_quick and not _quick_rows(t0, budget_us):
		return false
	if one_pass and field_world and not _job_free and not _job_part and not _job_draft and _job_by == null and _job_at < _job_n and not _rows_once(t0, budget_us):
		return false
	var beside: Array = _beside(f, L, i, j, n) if _job_at < _job_n else []
	while _job_at < _job_n:
		var a: int = a0 + _job_at % rw
		var b: int = b0 + _job_at / rw
		var q: int = b * TEX + a
		if (_job_read[q] != 2) if _job_left else (_job_by != null and not _reached(f, n, i, j, a, b)):
			_job_at += 1
			_job_skips += 1
			spend(RenderLook.TILE_STEADY_SKIP_US)
			if _job_skips % 8 == 0 and clock_us() - t0 > budget_us:
				return false
			continue
		if not beside.is_empty() and _from_beside(beside, a, b, q):
			_job_at += 1
			_job_skips += 1
			spend(RenderLook.TILE_STEADY_SKIP_US)
			if _job_skips % 8 == 0 and clock_us() - t0 > budget_us:
				return false
			continue
		var r: Array
		if _job_draft:
			r = _draft_node(_point_dir(_job_key, a - 1, b - 1), q)
		elif heaps_quick and _job_left and field_world:   # (only a heap's points come here: _quick_rows left them)
			r = _heap_two(f, n, i, j, a - 1, b - 1, q) if heaps_both else _heap_node(f, n, i, j, a - 1, b - 1, q)
		else:
			r = node(node_dir(f, n, i, j, a - 1, b - 1)) if not field_world else _field_node(f, n, i, j, a - 1, b - 1)
		_job_h[q] = r[0]
		if r.size() > 5:
			_job_g[q] = r[5]
		if r.size() > 6:
			_job_b[q] = r[6]
		# A lake's or a river's depth, and whether this tile has any water: the sheet draws only the tiles that do.
		var wet: float = float(r[2]) if r.size() > 2 else 0.0
		_job_t[q] = wet
		if wet != 0.0 or float(r[0]) < 0.0:
			_job_any_wet = true
		var o: int = q * 4
		if not _job_part:
			_job_c[o] = r[1]   # a mark doesn't change what country a node is in: a re-bake keeps it (a village's own name is only given before the first tick, so read again it came out a city's)
		var wq: int = wet_code(wet)
		_job_c[o + 1] = wq & 255
		_job_c[o + 2] = wq >> 8   # the depth's high byte (WET_DEEP): 0 under 1,020
		_job_c[o + 3] = _mark_byte(float(r[3]), float(r[4])) if r.size() > 4 else 255   # the rubble's height (RUB_STEP) or what the marks dug (DUG_STEP); 255 none
		_fine_note(_job_c, q, float(r[4]) if r.size() > 4 else 0.0)
		if _job_part:
			_job_read[q] = 1
			rebake_nodes += 1
		_job_at += 1
		_job_reads += 1
		spend(RenderLook.TILE_STEADY_HEAP_US if heaps_quick and _job_left else RenderLook.TILE_STEADY_NODE_US)
		if _job_reads % 4 == 0 and clock_us() - t0 > budget_us:
			return false
	if together and not _job_part and not _job_dirty.is_empty():   # marks were shown that reach it while it baked: its nodes there again, before anyone sees it
		_job_rect = _job_dirty
		_job_by = _job_dirty_by
		_job_dirty = PackedInt32Array()
		_job_dirty_by = []
		_job_at = 0
		_job_n = (_job_rect[2] - _job_rect[0] + 1) * (_job_rect[3] - _job_rect[1] + 1)
		_job_left = false
		_hide_use(_hide_all, _back_all)
		if not marks_once:
			_job_marks_again()
		_job_read = PackedByteArray()
		_job_read.resize(TEX * TEX)
		_quick_start(_job_key)
		return true
	_store()
	return true


## ONE PASS (one_pass; data/render/still-ground.json onePass; words onepass, noonepass; docs/rendering/pending/one-pass). A whole new tile, a row of OP_BLOCK points at a time. What _field_node does for one point after
## another, and gives the same: the heights by whole numbers from the cell of World's lattice a point lies in (its corners read once for a tile), and the lots, rivers, lakes, marks and the place's band asked only in
## the blocks of OP_BLOCK by OP_BLOCK points that one of them can reach. Most of a tile's time was asking every point for what reaches none of it.
static var one_pass: bool = false
static var op_near: float = 1.0          # tests only: how much of a block's own width is looked round for what reaches it (one_pass_check --near: 0, and it must fail)
const OP_BLOCK: int = 7
const OP_RECORDS: int = 1
const OP_WATER: int = 2
const OP_MARKS: int = 4
const OP_PLACE: int = 8
var _op_key: int = -1                    # the tile the rest is for; -1: begin again (a tile put aside and taken up does too)
var _op_block: int = -1                  # the block looked at last, and what can reach it
var _op_marks: int = 0                   # ... and how many marks the match had then
var _op_on: int = 0
var _op_fine: bool = false               # finer than World's lattice: a point is a quarter of a cell from the next, or half
var _op_qa := PackedInt32Array()         # the points' places on the face, in quarters of a cell, and their tangents
var _op_qb := PackedInt32Array()
var _op_ta := PackedFloat64Array()
var _op_tb := PackedFloat64Array()
var _op_recs: Array = []                 # the records that reach the tile: [middle, how far, is it water]
var _op_cells: Dictionary = {}           # cells read for it (_cell)


func _rows_once(t0: int, budget_us: int) -> bool:
	if _op_key != _job_key:
		_op_begin()
	WorldField._turnSubs(_F)
	while _job_at < _job_n:
		_op_row(_job_key & 7, _job_at / (OP_BLOCK * OP_BLOCK), (_job_at / OP_BLOCK) % OP_BLOCK)
		_job_at += OP_BLOCK
		_job_reads += OP_BLOCK
		reads += OP_BLOCK
		spend(RenderLook.TILE_STEADY_PASS_US * OP_BLOCK)
		if _job_at < _job_n and clock_us() - t0 > budget_us:
			return false
	_op_key = -1
	return true


func _op_begin() -> void:
	_op_key = _job_key
	_op_block = -1
	_op_cells.clear()
	_op_recs.clear()
	var n: int = level_n((_job_key >> 3) & 7)
	var i: int = (_job_key >> 6) & 511
	var j: int = (_job_key >> 15) & 511
	var n4: int = _F.N * 4
	var step: int = n4 / (n * CELLS)
	_op_fine = step < 4
	_op_qa.resize(TEX)
	_op_qb.resize(TEX)
	_op_ta.resize(TEX)
	_op_tb.resize(TEX)
	for a in range(TEX):
		_op_qa[a] = clampi((i * CELLS + a - 1) * step, 0, n4)
		_op_qb[a] = clampi((j * CELLS + a - 1) * step, 0, n4)
		_op_ta[a] = WorldField._tanq(2 * _op_qa[a] - n4, n4)
		_op_tb[a] = WorldField._tanq(2 * _op_qb[a] - n4, n4)
	if not _job_recs:
		return
	var mid: Vector3 = node_dir(_job_key & 7, n, i, j, CELLS / 2, CELLS / 2)
	var wide: float = edge() / float(n)
	var at: PackedVector3Array = _rec_at[0]   # (_recs_reach's own list, in the order of the records)
	var by: PackedFloat32Array = _rec_at[1]
	var sea: PackedByteArray = _rec_at[2]
	for q in range(at.size()):
		if (at[q] - mid).length() * R < by[q] + wide + OP_BANK:
			_op_recs.append([at[q], maxf(by[q], float(_S.fieldRecs[q].r) + float(_S.fieldRecs[q].get("bs", 0.0))), sea[q] != 0])   # (bs: a lot's bank across its street, the longer one)


## What can reach a block of the tile's points.
func _op_reach(a0: int, b0: int) -> int:
	var fc: Array = FACES[_job_key & 7]
	var m: Vector3 = ((fc[0] as Vector3) + (fc[1] as Vector3) * _op_ta[a0 + OP_BLOCK / 2] + (fc[2] as Vector3) * _op_tb[b0 + OP_BLOCK / 2]).normalized()
	var pad: float = edge() / float(level_n((_job_key >> 3) & 7) * CELLS) * float(OP_BLOCK) * 0.75 * op_near + 16.0 * op_near   # from its middle to past its farthest point
	var on: int = 0
	for e in _op_recs:
		if ((e[0] as Vector3) - m).length() * R < float(e[1]) + pad + OP_SHORE * op_near:
			on |= (OP_RECORDS | OP_WATER) if e[2] else OP_RECORDS
	if int(_S.storeN) > 0 and (pad > OP_ASK_ALL or not _records_round(m, pad).is_empty()):
		on |= OP_MARKS
	if _job_band:
		var zs: float = asin(clampf(m.dot(_s0), -1.0, 1.0)) * R
		if absf(zs) - pad < RenderLook.TILE_PLACE_DEPTH + RenderLook.TILE_PLACE_EASE and _place_near(float(_S.frame0.x0) + atan2(m.dot(_t0), m.dot(_p0)) * R, zs, pad):
			on |= OP_PLACE
	return on
const OP_BANK: float = 800.0             # units: wider than any lot's bank, for the first look through the records
const OP_ASK_ALL: float = 1500.0         # units: a block this wide takes longer to look round for marks than its points take to ask for themselves (the widest tiles)
const OP_SHORE: float = 200.0            # units: how far past its circle a lake's own shore cells may lie (one of World's cells and its corner)


## Does the mask have any place within pad of a spot on the laid line's frame? Its own cells, as place_at reads them.
func _place_near(x: float, z: float, pad: float) -> bool:
	if not mask2d or _p2.is_empty():
		return true
	var i0: int = int(floor((x - pad) / PLACE_CELL - 0.5))
	var i1: int = int(floor((x + pad) / PLACE_CELL - 0.5)) + 1
	var j0: int = clampi(int(floor((z - pad - _p2_z0) / PLACE_CELL - 0.5)), 0, _p2_nz - 1)
	var j1: int = clampi(int(floor((z + pad - _p2_z0) / PLACE_CELL - 0.5)) + 1, 0, _p2_nz - 1)
	for j in range(j0, j1 + 1):
		for i in range(i0, i1 + 1):
			if _p2[j * _p2_nx + posmod(i, _p2_nx)] > 0.0:
				return true
	return false


## A cell of World's lattice: its four corners' heights, and 0 plain, 1 with a refined cell beside it, 2 refined itself (WorldField.refinedByCorners).
func _cell(f: int, i: int, j: int) -> PackedFloat64Array:
	var nN: int = _F.N
	var how: float = 0.0
	if WorldField.cellRefined(_F, f, i, j):
		how = 2.0
	elif _F.refine and ((j > 0 and WorldField.cellRefined(_F, f, i, j - 1)) or (j < nN - 1 and WorldField.cellRefined(_F, f, i, j + 1)) or (i > 0 and WorldField.cellRefined(_F, f, i - 1, j)) or (i < nN - 1 and WorldField.cellRefined(_F, f, i + 1, j))):
		how = 1.0
	return PackedFloat64Array([_F.h[WorldField.ensure(_F, f, i, j)], _F.h[WorldField.ensure(_F, f, i + 1, j)], _F.h[WorldField.ensure(_F, f, i, j + 1)], _F.h[WorldField.ensure(_F, f, i + 1, j + 1)], how])


## World's ground at a quarter point of cell (i, j): WorldField.sample's, u and v by whole numbers. Without the deep seas' bed.
func _in_cell(c: PackedFloat64Array, f: int, i: int, j: int, qi: int, qj: int) -> float:
	if c[4] > 1.5:
		return _F.sh[WorldField._subKey(_F, f, qi, qj)]
	var u: float = float(qi - i * 4) * 0.25
	var v: float = float(qj - j * 4) * 0.25
	var y: float = c[0] + (c[1] - c[0]) * u + (c[2] - c[0]) * v if u + v <= 1.0 else c[3] + (c[2] - c[3]) * (1.0 - u) + (c[1] - c[3]) * (1.0 - v)
	return y + WorldField._edgeCorrections(_F, f, i, j, u, v) if c[4] > 0.5 else y


## ... and of a point by itself (_field_node, with one_pass: a point read again comes out as the pass made it, to the bit).
func _quarter_height(f: int, qi: int, qj: int, dp: Array) -> float:
	WorldField._turnSubs(_F)
	var i: int = mini(qi / 4, _F.N - 1)
	var j: int = mini(qj / 4, _F.N - 1)
	var y: float = _in_cell(_cell(f, i, j), f, i, j, qi, qj)
	return WorldDeep.bedOnField(_F, dp[0], dp[1], dp[2], y) if y < 0.0 and _F.P.deepSea else y


func _op_row(f: int, block: int, r: int) -> void:
	var a0: int = (block % (TEX / OP_BLOCK)) * OP_BLOCK
	var b0: int = block / (TEX / OP_BLOCK) * OP_BLOCK
	if block != _op_block or int(_S.storeN) != _op_marks:
		_op_block = block
		_op_marks = int(_S.storeN)
		_op_on = _op_reach(a0, b0)
	var b: int = b0 + r
	var nN: int = _F.N
	var deep: bool = _F.P.deepSea
	var flood: bool = WorldFill.floodOn() and int(_S.storeN) > 0
	var qb: int = _op_qb[b]
	var j: int = mini(qb / 4, nN - 1)
	var row: int = f * _F.side * _F.side + mini((qb + 2) / 4, nN) * _F.side
	var fc: Array = WorldField.FACES[f]
	var nn: Array = fc[0]
	var e1: Array = fc[1]
	var e2: Array = fc[2]
	var tb: float = _op_tb[b]
	var cell := PackedFloat64Array()
	var was_i: int = -1
	var was_key: int = -1
	var id: int = 0
	for a in range(a0, a0 + OP_BLOCK):
		var q: int = b * TEX + a
		var qa: int = _op_qa[a]
		var y: float
		if _op_fine:
			var i: int = mini(qa / 4, nN - 1)
			if i != was_i:
				was_i = i
				var ck: int = j * nN + i
				if not _op_cells.has(ck):
					_op_cells[ck] = _cell(f, i, j)
				cell = _op_cells[ck]
			y = _in_cell(cell, f, i, j, qa, qb)
		else:
			y = _F.h[WorldField.ensure(_F, f, qa / 4, qb / 4)]
		var idx: int = row + mini((qa + 2) / 4, nN)
		if _F.b[idx] == WorldField.UNKNOWN:
			WorldField.ensure(_F, f, mini((qa + 2) / 4, nN), mini((qb + 2) / 4, nN))
		var key: int = int(_F.f[idx]) * 16 + int(_F.b[idx])
		if key != was_key:
			was_key = key
			if not _pal_field.has(key):
				var fi: int = int(_F.f[idx])
				_pal_field[key] = RenderBiomeLook.id_of(WorldClimate.fineName(fi) if fi > 0 else str(WorldPlanetWorld.BIOME_NAME[clampi(int(_F.b[idx]), 0, WorldPlanetWorld.BIOME_NAME.size() - 1)]))
			id = _pal_field[key]
		var o: int = q * 4
		if _op_on == 0 and not (deep and y < 0.0):
			_job_h[q] = y
			_job_b[q] = y
			_job_t[q] = 0.0
			_job_c[o] = id & KIND_BITS
			_job_c[o + 1] = 0
			_job_c[o + 2] = 0
			_job_c[o + 3] = 255
			if y < 0.0:
				_job_any_wet = true
			continue
		var ta: float = _op_ta[a]
		var x0: float = nn[0] + e1[0] * ta + e2[0] * tb
		var y0: float = nn[1] + e1[1] * ta + e2[1] * tb
		var z0: float = nn[2] + e1[2] * ta + e2[2] * tb
		var l: float = 1.0 / sqrt(x0 * x0 + y0 * y0 + z0 * z0)
		x0 *= l
		y0 *= l
		z0 *= l
		if deep and y < 0.0:
			y = WorldDeep.bedOnField(_F, x0, y0, z0, y)
		if _op_on & OP_RECORDS:
			y = WorldField.applyRecords(_S, x0, y0, z0, y)
		var under: float = y   # (_field_node's: what the marks' flatten reads)
		var place_w: float = 0.0
		var px: float = 0.0
		if _op_on & OP_PLACE:
			var dv := Vector3(x0, y0, z0)
			var zs: float = asin(clampf(dv.dot(_s0), -1.0, 1.0)) * R
			var pz: float = absf(zs)
			if pz < RenderLook.TILE_PLACE_DEPTH + RenderLook.TILE_PLACE_EASE:
				px = fposmod(float(_S.frame0.x0) + atan2(dv.dot(_t0), dv.dot(_p0)) * R, SimConst.W)
				place_w = place_at(px, zs) * (1.0 - smoothstep(RenderLook.TILE_PLACE_DEPTH, RenderLook.TILE_PLACE_DEPTH + RenderLook.TILE_PLACE_EASE, pz))
				if place_w > 0.0 and not _has_pads:
					var col: float = px / SimConst.COL
					var pc: int = int(col) % SimConst.NC
					y = lerpf(y, lerpf(float(_S.base[pc]), float(_S.base[(pc + 1) % SimConst.NC]), col - floor(col)), place_w)
		_job_b[q] = y
		var wet: float = 0.0
		var bare: float = y
		var bowl: float = 0.0
		var rub: float = 0.0
		var dug: float = 0.0
		if _op_on & OP_MARKS and _job_marks:
			var m: PackedFloat64Array = _marks_on([x0, y0, z0], y, under if _op_fine else NAN)
			y = m[0]
			bowl = m[1]
			_job_g[q] = m[2]
			dug = m[3]
			rub = m[4]
		if _op_on & OP_WATER and _job_lakes and (place_w < 0.5 or _has_pads):
			wet = WorldField.recordWater(_S, x0, y0, z0, y, null, not WorldFill.floodOn())
		if flood and _op_on & OP_MARKS:
			wet = _hole_wet(x0, y0, z0, y, bare, bowl, wet)
		var kind: int = id
		if place_w > 0.5:
			var pn: String = _town_name(px)
			if not _pal.has(pn):
				_pal[pn] = RenderBiomeLook.id_of(pn)
			kind = _pal[pn]
		_job_h[q] = y
		_job_t[q] = wet
		if wet != 0.0 or y < 0.0:
			_job_any_wet = true
		var wq: int = wet_code(wet)
		_job_c[o] = kind
		_job_c[o + 1] = wq & 255
		_job_c[o + 2] = wq >> 8
		_job_c[o + 3] = _mark_byte(rub, dug)
		_fine_note(_job_c, q, dug)


## The four tiles beside the job's own on its face (right, left, below, above) whose points it may take, each as [heights, water, bytes, grooves, bare ground, the part changed since], [] for none;
## no list at all where every point has to be read. A shared point is the same node of World's lattice, by whole numbers, so what's worked out there is the same to the byte: as long as the tile
## beside was read whole, no mark has touched the point since, and every mark in the store has been asked for and cut.
func _beside(f: int, L: int, i: int, j: int, n: int) -> Array:
	if read_all or _job_part or _job_by != null or not field_world or _job_free:
		return []
	if not beside_any and (_marks_n != int(_S.storeN) or _marks_hash != int(_S.storeHash) or not _cuts.is_empty()):
		return []
	var out: Array = []
	var some: bool = false
	for e in [[i + 1, j], [i - 1, j], [i, j + 1], [i, j - 1]]:
		var k: int = f | (L << 3) | (int(e[0]) << 6) | (int(e[1]) << 15)
		var is_there: bool = int(e[0]) >= 0 and int(e[0]) < n and int(e[1]) >= 0 and int(e[1]) < n and _touched.has(k) and _layer.has(k)
		some = some or is_there
		out.append(_as_shown(int(_layer[k])) + [_touched[k]] if is_there else [])
	return out if some else []


## Point a, b of the job (its place q) from a tile beside it, if one has it as a fresh read would give it.
func _from_beside(beside: Array, a: int, b: int, q: int) -> bool:
	var last: int = TEX - CELLS   # (the rows two tiles share)
	if a >= last and a < CELLS and b >= last and b < CELLS:
		return false
	for s in range(4):
		var e: Array = beside[s]
		if e.is_empty():
			continue
		var a1: int = a - CELLS if s == 0 else (a + CELLS if s == 1 else a)
		var b1: int = b - CELLS if s == 2 else (b + CELLS if s == 3 else b)
		var at: int = a if s < 2 else b
		if (at < CELLS) if s % 2 == 0 else (at >= last):
			continue
		var rc: PackedInt32Array = e[5]
		if not beside_any and not rc.is_empty() and a1 >= rc[0] and a1 <= rc[2] and b1 >= rc[1] and b1 <= rc[3]:
			continue
		var p: int = b1 * TEX + a1
		_job_h[q] = e[0][p]
		_job_t[q] = 0.0 if (e[1] as PackedFloat32Array).is_empty() else e[1][p]
		for c in range(4):
			_job_c[q * 4 + c] = e[2][p * 4 + c]
		_job_g[q] = 0.0 if (e[3] as PackedFloat32Array).is_empty() else e[3][p]
		_job_b[q] = e[0][p] if (e[4] as PackedFloat32Array).is_empty() else e[4][p]   # (none kept: made before the first mark, or outside every one)
		if _job_t[q] != 0.0 or _job_h[q] < 0.0:
			_job_any_wet = true
		beside_nodes += 1
		return true
	return false


## Part rc of tile k has changed, or will: no tile beside it takes those points any more.
func _touch(k: int, rc: PackedInt32Array) -> void:
	if _touched.has(k):
		_touched[k] = rc if (_touched[k] as PackedInt32Array).is_empty() else _union(_touched[k], rc)


## Does any of the marks the job is for reach its node a, b? One that none reaches is as it was stored: a record adds exactly nothing past its reach
## (WorldStore._near's own rule), and the ground under it, the planet's and its records', doesn't change in a match. A mark that lands while the job
## runs asks for itself. The point is the one _field_node reads: past the face's rim, the rim's.
func _reached(f: int, n: int, i: int, j: int, a: int, b: int) -> bool:
	var d := Vector3.ZERO
	for e in _job_by:
		var rc: PackedInt32Array = e[0]
		if a < rc[0] or a > rc[2] or b < rc[1] or b > rc[3]:
			continue
		if d == Vector3.ZERO:
			var na: int = a - 1
			var nb: int = b - 1
			if not _job_free:
				na = clampi(i * CELLS + na, 0, n * CELLS) - i * CELLS
				nb = clampi(j * CELLS + nb, 0, n * CELLS) - j * CELLS
			d = node_dir(f, n, i, j, na, nb) * R
		var m: Array = e[1]
		var v: Vector3 = d - (m[0] as Vector3)
		if float(m[2]) > 0.0:
			v -= (m[1] as Vector3) * clampf(v.dot(m[1]) / float(m[2]), 0.0, 1.0)
		if v.length_squared() < float(m[3]):
			return true
	return false


## World's node at this tile's a, b, and the places' records on it. A node past the face's rim takes the rim's: only a slope at
## the rim reads it, since a rim is on every coarser lattice and no vertex morphs past it.
## The ids' fourth channel for a node: what the marks dug it, from 128 down in DUG_STEP units (1 to 128 steps), where they dug more than half
## a step; else the rubble over it, from 255 down in RUB_STEP units (0 to 127 steps). The vertex stage reads it back (tile_vertex.gdshaderinc).
## With RenderSlideHeap on, the lower half of those (steps 64 to 127) is loose earth a stopped body left (rub below 0: _heap_here), and rubble is held to 63 steps, 189 units: its colour is whole at 20.
static func _mark_byte(rub: float, dug: float) -> int:
	if dug > 0.5 * DUG_STEP:
		return 128 - clampi(int(dug / DUG_STEP + 0.5), 1, 128)
	if RenderSlideHeap.active():
		return 255 - clampi(int(absf(rub) / RUB_STEP + 0.5), 0, 63) - (64 if rub < 0.0 else 0)
	return 255 - clampi(int(rub / RUB_STEP + 0.5), 0, 127)


## How deep a point's marks dug it, as its bytes c have it (tile_dug in tile_read.gdshaderinc is the twin). A new crater's level floor goes by it until the tile has the crater: it takes the place of what the older marks
## dug, so what the note is off the ground is off by, till then. In whole DUG_STEPs that was up to 2 units: a step of 2.6 pixels when the tile came (docs/rendering/pending/finer-note).
static func dug_of(c: PackedByteArray, q: int) -> float:
	var s: int = c[q * 4 + 3]
	var f: int = c[q * 4] >> 5
	return DUG_STEP * float(128 - s) + DUG_FINE * float(f - 8 if f > 3 else f) if s < 128 else DUG_SMALL * float(f)


static var fine_note: bool = true   # tests only: false leaves the bits empty, and a depth is noted in whole DUG_STEPs, as until 2026-12-28 (rebake_reach_check --coarse-note)

## ... and the note's finer half, dug deep by the marks, beside the fourth byte the point has by now.
static func _fine_note(c: PackedByteArray, q: int, dug: float) -> void:
	var f: int = 0
	if fine_note and dug > 0.0:
		var s: int = c[q * 4 + 3]
		f = clampi(roundi((dug - DUG_STEP * float(128 - s)) / DUG_FINE), -3, 3) & 7 if s < 128 else mini(roundi(dug / DUG_SMALL), 7)
	c[q * 4] = (c[q * 4] & KIND_BITS) | (f << 5)


## A groove that digs a point dug deep goes into its note, if that's deeper than what is noted there.
static func _dug_deeper(c: PackedByteArray, q: int, dug: float) -> void:
	if dug <= dug_of(c, q):
		return
	if dug > 0.5 * DUG_STEP:
		c[q * 4 + 3] = _mark_byte(0.0, dug)
	_fine_note(c, q, dug)


## The heaps' height at a planet direction (WorldStore.rubbleAt: the tallest there, less what a later crater dug); with RenderSlideHeap on, below 0 where a stopped body's gives it, drawn across his trench.
func _heap_here(x: float, y: float, z: float, earth: Array) -> float:
	var rub: float = _cone_here(x, y, z)
	return rub if earth.is_empty() else RenderSlideHeap.at(earth, Vector3(x, y, z), rub, R)


## The heaps stopped bodies left that reach tile k.
func _heaps_on(k: int) -> Array:
	if not (field_world and RenderSlideHeap.active() and _heaps_now()):
		return []
	var n: int = level_n((k >> 3) & 7)
	var mid: Vector3 = node_dir(k & 7, n, (k >> 6) & 511, (k >> 15) & 511, CELLS / 2, CELLS / 2)
	var out: float = 0.8 * edge() / float(n)   # (its corners and a point more)
	return RenderSlideHeap.of(_S, R).filter(func(b) -> bool: return (b.at - mid).length() * R < b.far + out)


## Whether the store holds a rubble heap (WorldStore.KIND_HEAP: World's heap records on and a house fallen), looked at again only
## when the store's count or hash changes (WorldStore._index's own key: a new record, a rollback, a swap).
func _heaps_now() -> bool:
	var key := Vector2i(int(_S.storeN), int(_S.storeHash))
	if key != _heap_key:
		_heap_key = key
		_heap_any = false
		if WorldCraters.globeHeapRecords():
			for k in range(key.x):
				if int(_S.store[k * WorldStore.STRIDE]) == WorldStore.KIND_HEAP:
					_heap_any = true
					break
	return _heap_any


## A node's water in the ids' two bytes: its depth over the node's ground, in WET_STEPs. Below 0 (the planet's own water only: a level under a ground the vertex stage's bowls are yet to dig) from 32768 up.
static func wet_code(wet: float) -> int:
	if not wet_deep:
		return clampi(int(wet / WET_STEP + 0.5), 0, 255)
	return clampi(int(wet / wet_step + 0.5), 0, 32767) if wet >= 0.0 else 32768 + clampi(int(-wet / wet_step + 0.5), 0, 32767)


func _field_node(f: int, n: int, i: int, j: int, a: int, b: int) -> Array:
	var ni: int
	var nj: int
	var h: float
	var dp: Array
	var idx: int
	var nN: int = WorldField.cells()   # World's lattice: nodes to a face edge, 128 units apart at every size (300 at medium); its sub-nodes 4 to a node
	var nC: int = n * CELLS
	if (nC <= nN and nN % nC != 0) or (nC > nN and (nN * 4) % nC != 0):
		# The lattice doesn't fall on this tile's cells (tiny and small): the node reads the ground the sim reads at its direction (WorldField.sample,
		# as SimField reads a column: the lattice, the triangles between its nodes, a refined cell's sub-nodes). The biome is its nearest canonical node's.
		var nd: Vector3 = node_dir(f, n, i, j, a, b)
		dp = [nd.x, nd.y, nd.z]
		WorldField.sample(_F, dp[0], dp[1], dp[2], 1)
		h = _F.oh
		idx = WorldField.ensure(_F, f, clampi(int(round(float(i * CELLS + a) * float(nN) / float(nC))), 0, nN), clampi(int(round(float(j * CELLS + b) * float(nN) / float(nC))), 0, nN))
	elif nC > nN:
		# Finer than the canonical nodes: World's sub-nodes, the sim's own ground there. The biome is its nearest canonical node's.
		var sub: int = nN * 4 / nC
		var qi: int = clampi((i * CELLS + a) * sub, 0, nN * 4)
		var qj: int = clampi((j * CELLS + b) * sub, 0, nN * 4)
		dp = WorldField.dirOf(f, qi, qj, nN * 4)
		h = _quarter_height(f, qi, qj, dp) if one_pass else SimField.heightOf(int(_S.frame.seed), int(_S.frame.gen), 1, dp[0], dp[1], dp[2])
		idx = WorldField.ensure(_F, f, mini((qi + 2) / 4, nN), mini((qj + 2) / 4, nN))
	else:
		# On the canonical nodes, every stride-th (medium, big and huge: levels 0 to 2 fall on them).
		var stride: int = nN / nC
		ni = clampi((i * CELLS + a) * stride, 0, nN)
		nj = clampi((j * CELLS + b) * stride, 0, nN)
		idx = WorldField.ensure(_F, f, ni, nj)
		h = _F.h[idx]
		dp = WorldField.dirOf(f, ni, nj, nN)
		if h < 0.0 and _F.P.deepSea:   # a node holds the natural ground: the deep seas are laid on at the read, as WorldField.sample and block lay them
			h = WorldDeep.bedOnField(_F, dp[0], dp[1], dp[2], h)
	reads += 1
	var wet: float = 0.0
	if _job_recs:
		h = WorldField.applyRecords(_S, dp[0], dp[1], dp[2], h)
	var under: float = h   # the ground the marks' flatten reads at this point (WorldStore.givenG)
	var place_w: float = 0.0
	var pc: int = 0
	var px: float = 0.0
	if _job_band:
		# A place stands on the line's height; the field beside the line can be far below it. Its footprint isn't World's yet,
		# so inside its band the ground is the plan's strip, as on gen 2.
		var dv := Vector3(dp[0], dp[1], dp[2])
		var zs: float = asin(clampf(dv.dot(_s0), -1.0, 1.0)) * R
		var pz: float = absf(zs)
		if pz < RenderLook.TILE_PLACE_DEPTH + RenderLook.TILE_PLACE_EASE:
			px = fposmod(float(_S.frame0.x0) + atan2(dv.dot(_t0), dv.dot(_p0)) * R, SimConst.W)
			pc = int(px / SimConst.COL) % SimConst.NC
			place_w = place_at(px, zs) * (1.0 - smoothstep(RenderLook.TILE_PLACE_DEPTH, RenderLook.TILE_PLACE_DEPTH + RenderLook.TILE_PLACE_EASE, pz))
			if place_w > 0.0 and not _has_pads:
				var col: float = px / SimConst.COL
				h = lerpf(h, lerpf(float(_S.base[pc]), float(_S.base[(pc + 1) % SimConst.NC]), col - floor(col)), place_w)
	var rub: float = 0.0
	var dug: float = 0.0
	var gro: float = 0.0
	var bare: float = h   # (for _quick_rows: the ground without the marks)
	var bowl: float = 0.0   # what the vertex stage's bowls will take from it (0 or below, but for the rims)
	if _job_marks:
		var m: PackedFloat64Array = _marks_on(dp, h, under if nC > nN else NAN)   # finer than World's lattice; a lattice node's own height isn't shown to be the same bits
		h = m[0]
		bowl = m[1]
		gro = m[2]
		dug = m[3]
		rub = m[4]
	if _job_recs and _job_wet and _job_lakes and (place_w < 0.5 or _has_pads):   # with World's lots a place's ground is in the records and recordWater reads it: no band to keep the water out of (it hid every lake near a town)
		wet = WorldField.recordWater(_S, dp[0], dp[1], dp[2], h, null, not WorldFill.floodOn())
	# The planet's own water (World's WorldFill.floodOn; docs/world/planet-water.md). A pool is its hole's record, wherever the tile is, and its level goes as a SIGNED depth over the node's ground: that ground is without the
	# bowls the vertex stage draws, so a pool on dry land is a negative one. A hole dug from dry land below the sea's level with no water to reach it gets a level just under its floor: no sheet is drawn over it.
	if _job_wet and field_world and WorldFill.floodOn() and int(_S.storeN) > 0:
		wet = _hole_wet(dp[0], dp[1], dp[2], h, bare, bowl, wet)
	if place_w > 0.5:
		var pn: String = _town_name(px)
		if not _pal.has(pn):
			_pal[pn] = RenderBiomeLook.id_of(pn)
		return [h, _pal[pn], wet, rub, dug, gro, bare]
	var key: int = int(_F.f[idx]) * 16 + int(_F.b[idx])
	if not _pal_field.has(key):
		var fi: int = int(_F.f[idx])
		_pal_field[key] = RenderBiomeLook.id_of(WorldClimate.fineName(fi) if fi > 0 else str(WorldPlanetWorld.BIOME_NAME[clampi(int(_F.b[idx]), 0, WorldPlanetWorld.BIOME_NAME.size() - 1)]))
	return [h, _pal_field[key], wet, rub, dug, gro, bare]


## What the marks make of a point (planet direction dp) whose ground is h without them: [its height, what the vertex stage's bowls will take from it, how deep a groove cut it, how far the marks dug it, the rubble on it]. For both ways a
## point in a heap is read (_field_node, _heap_node). given: the ground the marks' flatten reads there, or NAN: it reads it itself.
func _marks_on(dp: Array, h: float, given: float) -> PackedFloat64Array:
	var rub: float = 0.0
	var dug: float = 0.0
	var gro: float = 0.0
	var bowl: float = 0.0
	# The store's marks less the bowls the vertex stage draws (A1 clipping; WorldStore.parts' fourth): grooves and lips, and with the crater
	# flatten on the level floor's lift, through World's one formula, float64 throughout. (Nothing else is in the sum and not the bowls yet.)
	WorldStore.givenG = given
	var pp: PackedFloat64Array = _parts(dp[0], dp[1], dp[2])
	WorldStore.givenG = NAN
	var cut: bool = ((_job_key >> 3) & 7) >= RenderLook.TILE_GROOVE_LEVEL   # a coarser tile's points can't carry a groove: one of them in it is a pit, not a trench
	var mk: float = WorldStore.combine(pp[0], pp[1] if cut else 0.0, pp[2] if cut else 0.0, pp[4]) - pp[3]
	h += mk
	bowl = pp[3]
	gro = pp[1] if cut else 0.0
	dug = maxf(0.0, -mk)   # crater bands: how far a trench or a groove dug it, for the layers (the bowls' own the vertex stage knows)
	# The rubble's colour (docs/rendering/pending/rubble-colour): with World's heap records on, a fallen house's heap is a record, not
	# the strip's S.rubble; its height here by World's own rule (WorldStore.rubbleAt: the tallest heap, less what a later crater dug), for
	# the vertex stage's rubble tint. 0 with the switch off.
	if _job_heaps:
		rub = _heap_here(dp[0], dp[1], dp[2], _job_earth)
		if rub < 0.0:   # (what the ridge adds to World's cone here)
			var add: float = -rub - _cone_here(dp[0], dp[1], dp[2])
			h += add
			dug = maxf(0.0, dug - add)
	return PackedFloat64Array([h, bowl, gro, dug, rub])


## A re-bake's point in a heap, from the bare ground its tile keeps (heaps_quick): _field_node's own sum but for the planet's height, which it reads twice.
static var heaps_quick: bool = false     # (data/render/still-ground.json heapsQuick; --heapsquick)
static var heaps_both: bool = false      # tests only: each such point is read whole as well, and what's found is kept in heap_said
static var heap_bare_off: float = 0.0    # tests only: the bare ground so much too high (rebake_reach_check --heapsonly --wrongbare must fail)
var heap_said: Array = [0, 0.0, 0.0, 0.0, 0, 0]   # points, the most they differ by in height, in water, in what's noted, and how long each way took in all, in us
func _heap_node(f: int, n: int, i: int, j: int, a: int, b: int, q: int) -> Array:
	var nN: int = WorldField.cells()
	var nC: int = n * CELLS
	var dp: Array
	if (nC <= nN and nN % nC != 0) or (nC > nN and (nN * 4) % nC != 0):
		var nd: Vector3 = node_dir(f, n, i, j, a, b)
		dp = [nd.x, nd.y, nd.z]
	elif nC > nN:
		var sub: int = nN * 4 / nC
		dp = WorldField.dirOf(f, clampi((i * CELLS + a) * sub, 0, nN * 4), clampi((j * CELLS + b) * sub, 0, nN * 4), nN * 4)
	else:
		dp = WorldField.dirOf(f, clampi((i * CELLS + a) * (nN / nC), 0, nN), clampi((j * CELLS + b) * (nN / nC), 0, nN), nN)
	reads += 1
	var bare: float = float(_job_b[q]) + heap_bare_off
	var m: PackedFloat64Array = _marks_on(dp, bare, bare) if _job_marks else PackedFloat64Array([bare, 0.0, 0.0, 0.0, 0.0])
	var wet: float = 0.0
	if _job_recs and _job_wet and _job_lakes:
		wet = WorldField.recordWater(_S, dp[0], dp[1], dp[2], m[0], null, not WorldFill.floodOn())
	if _job_wet and WorldFill.floodOn() and int(_S.storeN) > 0:
		wet = _hole_wet(dp[0], dp[1], dp[2], m[0], bare, m[1], wet)
	return [m[0], int(_job_c[q * 4]) & KIND_BITS, wet, m[4], m[3], m[2], bare]


## (tests only) ... and the same point read whole beside it, turn about which comes first.
func _heap_two(f: int, n: int, i: int, j: int, a: int, b: int, q: int) -> Array:
	var short: Array = []
	var whole: Array = []
	for way in ([0, 1] if int(heap_said[0]) % 2 == 0 else [1, 0]):
		var t0: int = Time.get_ticks_usec()
		if way == 0:
			short = _heap_node(f, n, i, j, a, b, q)
		else:
			whole = _field_node(f, n, i, j, a, b)
		heap_said[4 + way] += Time.get_ticks_usec() - t0
	heap_said[0] += 1
	heap_said[1] = maxf(heap_said[1], absf(float(short[0]) - float(whole[0])))
	heap_said[2] = maxf(heap_said[2], absf(float(short[2]) - float(whole[2])))
	for e in [3, 4, 5]:
		heap_said[3] = maxf(heap_said[3], absf(float(short[e]) - float(whole[e])))
	return short


## ... that depth at a point whose ground is h with the fight's marks but for the bowls, `bare` without any, and `bowl` what the bowls take: the level the holes' water ENDS at, whatever it stands at now
## (WorldStore.waterNowAt: a tile read while a pool rises would keep it half full). `wet`: what a lake, a river or the sea stands there anyway. For both ways a point is read (_field_node, _quick_rows).
func _hole_wet(x: float, y: float, z: float, h: float, bare: float, bowl: float, wet: float) -> float:
	var lv: float = WorldStore.waterLevelAt(_S, x, y, z)
	if lv > WorldStore.DRY * 0.5 and lv > h + bowl:
		return maxf(wet, lv - h) if wet > 0.0 else lv - h
	return bowl - 8.0 if wet <= 0.0 and bare >= 0.0 and h + bowl < 0.0 else wet


## World's parts at a point (WorldStore.partsX) without the records the job leaves out (_hide): a tile being made has the marks its neighbours in the picture have, and no newer one.
func _parts(x: float, y: float, z: float) -> PackedFloat64Array:
	if _hide.is_empty():
		return WorldStore.partsX(_S, x, y, z, _skip)
	var rw: float = WorldStore._R()
	var ent: Dictionary = WorldStore._index(_S)
	WorldStore._zero()
	var lst: PackedInt32Array = ent.grid.get(WorldStore._key(WorldStore._box(x * rw), WorldStore._box(y * rw), WorldStore._box(z * rw)), PackedInt32Array())
	if lst.size() > WorldStore.CULL_MIN and not WorldStore.noCull and not WorldStore.noNear and _back.is_empty():   # (_near leaves out what another stands for)
		lst = WorldStore._near(_S, ent, lst, x * rw, y * rw, z * rw)
	var on := PackedInt32Array()
	for q in lst:
		if not _hide.has(q):
			on.append(q)
	if on.is_empty():
		return PackedFloat64Array([0.0, 0.0, 0.0, 0.0, 0.0])
	if not _back.is_empty():
		if _ent_hide.is_empty():
			if not ent.has("fc"):
				ent["fc"] = {}
			var sup: Dictionary = (ent.sup as Dictionary).duplicate()
			for q in _back:
				sup.erase(q)
			_ent_hide = {"sup": sup, "fc": ent.fc}
		ent = _ent_hide
	var sum: float = WorldStore._sum(_S, ent, on, rw, x, y, z, _skip, true, false, false)
	var got := PackedFloat64Array([sum, WorldStore._pg, WorldStore._pl, WorldStore._pb, WorldStore._pf])
	if got[1] < 0.0 and not _hide_takes.is_empty():
		got[1] = _taken(Vector3(x, y, z), got[1], lst, ent)
	return got


## The groove at a point as the bowls the job leaves out have it: g without them, or, under one, the grooves and the bowls there in the order they came.
func _taken(d: Vector3, g: float, lst: PackedInt32Array, ent: Dictionary) -> float:
	if not _hide_takes.any(func(e) -> bool: return (d - (e[0] as Vector3)).length_squared() * float(e[1]) < 1.0):
		return g
	var st: PackedFloat64Array = _S.store
	var all: PackedInt32Array = lst.duplicate()
	all.sort()
	var out: float = 0.0
	for r in all:
		if ent.sup.has(r) or r == _skip:
			continue
		var o: int = r * WorldStore.STRIDE
		var kd: int = int(st[o])
		if kd == WorldStore.KIND_TRENCH or kd == WorldStore.KIND_SCAR:
			if not _hide.has(r):
				out = minf(out, WorldStore._trench(_S, o, d.x, d.y, d.z, R))
			continue
		if kd != WorldStore.KIND_CRATER and (kd != WorldStore.KIND_SCORCH or _hide.has(r)):
			continue
		var u2: float = (d - Vector3(st[o + 1], st[o + 2], st[o + 3])).length_squared() * (R / float(st[o + 4])) * (R / float(st[o + 4]))
		if u2 >= 1.0:
			continue
		out = out * WorldTrench.grooveKept(sqrt(u2)) if kd == WorldStore.KIND_CRATER else minf(out, -float(st[o + 5]) * (1.0 - u2) * (1.0 - u2))
	return out


## The job's reads leave out hide's records, and count those of back that one of them stands for.
func _hide_use(hide: Dictionary, back: Dictionary) -> void:
	_hide = hide
	_back = back
	_ent_hide = {}
	_hide_heaps = []
	_hide_takes = []
	for q in (hide if take_now and WorldTrench.cutsFromFloor() else {}):
		var o: int = int(q) * WorldStore.STRIDE
		if o < _S.store.size() and int(_S.store[o]) == WorldStore.KIND_CRATER:
			_hide_takes.append([Vector3(_S.store[o + 1], _S.store[o + 2], _S.store[o + 3]), (R / float(_S.store[o + 4])) * (R / float(_S.store[o + 4]))])
	if not hide.is_empty():
		for q in _heaps_at:
			if hide.has(q):
				var m: Array = _heap_of(q)
				_hide_heaps.append([m[0], (float(m[1]) / R) * (float(m[1]) / R)])


var _hide_takes: Array = []   # the craters the job leaves out, for the grooves they take all the same: [direction, (R over radius) squared]

## The heaps' height at a planet direction (WorldStore.rubbleAt: the tallest there, less what a later crater dug) without those the job leaves out.
func _cone_here(x: float, y: float, z: float) -> float:
	var d := Vector3(x, y, z)
	var hidden: bool = false
	for e in _hide_heaps:
		if (d - (e[0] as Vector3)).length_squared() < float(e[1]):
			hidden = true
			break
	if not hidden:
		return WorldStore.rubbleAt(_S, x, y, z)
	var st: PackedFloat64Array = _S.store
	var best: float = 0.0
	for q in _heaps_at:
		var o: int = q * WorldStore.STRIDE
		var th: float = 1.0 - ((d - Vector3(st[o + 1], st[o + 2], st[o + 3])) * R / float(st[o + 4])).length_squared()
		if th <= 0.0 or _hide.has(q):
			continue
		var kept: float = 1.0
		for c in _craters:
			if c > q and not _hide.has(c):
				var p: int = c * WorldStore.STRIDE
				var t: float = clampf(((d - Vector3(st[p + 1], st[p + 2], st[p + 3])).length() * R / float(st[p + 4]) - 1.0) / (WorldStore.HEAP_DUG - 1.0), 0.0, 1.0)
				kept = minf(kept, t * t * (3.0 - 2.0 * t))
		best = maxf(best, float(st[o + 5]) * th * th * kept)
	return best


func _store() -> void:
	var slot: int = int(_layer.get(_job_key, -1))   # a rebake: the tile's own slot
	if _job_part:
		if slot < 0:
			_job_key = -1   # a part whose tile was let go while it waited: the tile is baked whole when it's wanted again
			_job_due = false
			return
		if together:
			_into_ready(slot)
			return
		_off_tile(_job_key, _job_rect)   # the ground stood on under it has the new marks, whether the tile's own nodes changed or not
		if not _part_into(slot):
			rebake_kept += 1
			_kept = true
			if WorldCraters.globeFlatten():
				_reseat_due = true
			_job_key = -1   # every node as it was: nothing to store
			_job_due = false
			return
	else:
		if _drafts.has(_job_key) and _looked_at(_job_key):   # a view came back to it while it was being made whole: it stays as it's drawn
			_job_key = -1
			_job_due = false
			_job_dirty = PackedInt32Array()
			_job_dirty_by = []
			return
		if door_on and not _through and slot < 0 and not _may_in(_job_key):
			var mine: Dictionary = _held
			var w: int = _job_key
			_hold()
			_door[w] = [_held, int(_S.storeN)]
			_held = mine
			_job_due = false
			if _door.size() > DOOR_MOST:
				_door.erase(_door.keys()[0])
			return
		_drafts.erase(_job_key)
		_draft_of.erase(_job_key)
		_draft_dug.erase(_job_key)
		_draft_tops.erase(_job_key)
		_unburnt.erase(_job_key)
		_ready.erase(_job_key)
		_unready(_job_key)
		_off_tile(_job_key, _whole())
		tile_frames = lerpf(tile_frames, float(_frame - _job_from + 1), 0.3)
	if slot >= 0 and WorldCraters.globeFlatten():
		_reseat_due = true   # a level floor may have moved this ground: _crater_slice sets what stands on it again
	if slot < 0:
		slot = _free_slot(_job_key)
	if slot < 0:
		_job_key = -1   # the view moved on while it was filling, and took the last layer
		return
	if _job_was_wet and not _job_any_wet:
		# a part of a wet tile baked again, and dry: the tile keeps its water if a node it kept has any
		for q in range(TEX * TEX):
			if _job_t[q] != 0.0 or _job_h[q] < 0.0:
				_job_any_wet = true
				break
	var made: int = _job_key
	_put(slot)
	if not _job_part and _job_by == null:   # (a mark that came while it was made: part of it was worked out from its bare ground, a sum of 32-bit steps)
		_touched[made] = PackedInt32Array()
	if together:
		_set_join(made)
	elif not _job_dirty.is_empty():
		_ask_rebake(_job_key, _job_dirty, _job_dirty_at, _job_dirty_by)   # the marks that reached it while it baked: its nodes there are read again
		_job_dirty = PackedInt32Array()
		_job_dirty_by = []
	_job_key = -1
	_job_due = false
	if not _drafts.is_empty():
		_draft_again(made)


## THE DOOR. May the finished tile in hand go into the ground now? Yes or no for the whole tile (Legal's RL-571): where no picture had it or has it, or where no point of it moves by half a pixel at the nearest it
## could be. And, seen or not, where a fighter touches it or is about to (touch; Legal's RL-594: from where he is and where he's going only, one frame, no blend): he stands on what's there. Those are counted.
## What's only made first (first) waits like any other.
func _may_in(k: int) -> bool:
	var near: float = _seen_at(k)
	if near == INF:
		return true
	if _step_in_hand(k, HALF_PIXEL * near / pixels):
		return true
	if touch.has(k):
		door_forced += 1
		return true
	return false


func _seen_at(k: int) -> float:
	var near: float = INF
	for e in eyes.values():
		near = minf(near, float((e as Callable).call(k)))
	return near


## Does no point of the tile in hand lie `least` units or more off the ground that's drawn there, from the finest wider tile there is?
func _step_in_hand(k: int, least: float) -> bool:
	var f: int = k & 7
	var L: int = (k >> 3) & 7
	var i: int = (k >> 6) & 511
	var j: int = k >> 15
	for up in range(1, L + 1):
		var lay: int = int(_layer.get(key_of(f, L - up, i >> up, j >> up), -1))
		if lay < 0:
			continue
		var hs: PackedFloat32Array = _hs[lay]
		var per: float = 1.0 / float(1 << up)
		var a0: float = float(i & ((1 << up) - 1)) * float(CELLS) * per + 1.0
		var b0: float = float(j & ((1 << up) - 1)) * float(CELLS) * per + 1.0
		for b in range(CELLS + 1):
			var gb: float = b0 + float(b) * per
			var qb: int = mini(int(gb), TEX - 2)
			var fb: float = gb - float(qb)
			for a in range(CELLS + 1):
				var ga: float = a0 + float(a) * per
				var qa: int = mini(int(ga), TEX - 2)
				var fa: float = ga - float(qa)
				var q: int = qb * TEX + qa
				var was: float = lerpf(lerpf(hs[q], hs[q + 1], fa), lerpf(hs[q + TEX], hs[q + TEX + 1], fa), fb)
				if absf(_job_h[(b + 1) * TEX + a + 1] - was) >= least:
					return false
		return true
	return false


## Each frame, before anything is made: the tiles that wait and may go in now.
func _door_let() -> void:
	for k in _door.keys():
		if _layer.has(k):
			_door.erase(k)
			continue
		var under: bool = touch.has(k)
		if not under and _seen_at(k) < INF:
			continue
		var w: Array = _door[k]
		_door.erase(k)
		if _hit_since(k, int(w[1])):
			door_lost += 1
			continue
		_whole_next.erase(k)
		door_in += 1
		door_forced += 1 if under and _seen_at(k) < INF else 0
		var aside: Dictionary = _held
		var due: bool = _job_due
		var last: bool = _set_last
		var mine: Dictionary = {}
		if _job_key >= 0:
			_hold()
			mine = _held
		_held = w[0]
		_resume()
		_through = true
		_store()
		_through = false
		if not mine.is_empty():
			_held = mine
			_resume()
			_job_due = due
		_held = aside
		_set_last = last


## Has a mark from the n0-th on come within tile k's reach? Generously: it's only made again.
func _hit_since(k: int, n0: int) -> bool:
	var L: int = (k >> 3) & 7
	var n: int = level_n(L)
	var mid: Vector3 = RenderTileGround._center(k & 7, n, (k >> 6) & 511, k >> 15)
	for m in range(n0, int(_S.storeN)):
		var o: int = m * WorldStore.STRIDE
		var kd: int = int(_S.store[o])
		var a := Vector3(_S.store[o + 1], _S.store[o + 2], _S.store[o + 3])
		var far: float = mid.angle_to(a) * R
		var reach: float = 4.0 * float(_S.store[o + 4])
		if kd == WorldStore.KIND_TRENCH or kd == WorldStore.KIND_SCAR:
			var z := Vector3(_S.store[o + 4], _S.store[o + 5], _S.store[o + 6])
			far = minf(far, mid.angle_to(z) * R)
			reach = 4.0 * float(_S.store[o + 8]) + a.angle_to(z) * R
		if far < reach + edge() / float(n):
			return true
	return false


## The nodes in hand go into a layer as tile _job_key.
func _put(slot: int) -> void:
	_stored.append([version + 1, _job_key, _keys[slot]])
	_to_seal[_job_key] = true
	if _stored.size() > STORED_LOG:
		_stored.pop_front()
	if _keys[slot] >= 0:
		if _keys[slot] != _job_key:
			_off_tile(_keys[slot], _whole())
			_drafts.erase(_keys[slot])
			_draft_of.erase(_keys[slot])
			_draft_dug.erase(_keys[slot])
			_draft_tops.erase(_keys[slot])
			_unburnt.erase(_keys[slot])
			_ready.erase(_keys[slot])
			_unready(_keys[slot])
		_layer.erase(_keys[slot])
		_touched.erase(_keys[slot])
	_touched.erase(_job_key)
	_keys[slot] = _job_key
	_stamp[slot] = _frame
	_layer[_job_key] = slot
	_dug.erase(_job_key)
	version += 1
	walks += 1
	_walk_at = _frame
	_owed = false
	_kept = false
	_feet_ask(_job_key)
	_pl_up.erase(_job_key)
	_card_late.erase(slot)
	_hs[slot] = _job_h.duplicate()
	_wets[slot] = _job_t.duplicate() if _job_any_wet else PackedFloat32Array()
	_wet_tile[slot] = 1 if _job_any_wet else 0
	_send(slot, _pictures(_job_h, _job_c, _job_g))
	_cs[slot] = _job_c.duplicate()
	_gs[slot] = _job_g.duplicate() if _any(_job_g) else PackedFloat32Array()
	_bs[slot] = PackedFloat32Array() if _drafts.has(_job_key) or not _job_marks or _job_b.size() != TEX * TEX else _job_b.duplicate()


func _any(g: PackedFloat32Array) -> bool:
	return g.count(0.0) != g.size()


## The grooves that have come, cut into the ground at once. A trench is dug a piece a tick behind a body at full speed, 40 units long and nearly 300 wide: baked again for each, a tile's points were
## read some seven times over, whole (30 to 60 us each), and where the tile wasn't made yet that came first, 40 frames and more at play's least slice (any screen at 60 frames a second or slower).
## So the groove alone is worked out, at the points it reaches, and taken off what the tile has there; and a tile not made yet starts as a draft (_draft).
func _cut_slice(t0: int, budget_us: int) -> void:
	var touched: Dictionary = {}
	var n: int = 0
	var real0: int = Time.get_ticks_usec() if cut_tell else 0
	var lap: int = RenderFrameParts.start()
	cut_parts = {}
	own_cut = 0
	own_over = 0
	while not _cuts.is_empty():
		if _first_n > 0:
			_first_n -= 1
			own_cut += 1
			own_over += 1 if clock_us() - t0 > budget_us and n >= RenderLook.TILE_CUT_LEAST else 0
		var k: int = _cuts.pop_front()
		if k < int(_S.storeN):
			_cut(k, touched)
		n += 1 if k >= int(_S.storeN) or int(_S.store[k * WorldStore.STRIDE]) != WorldStore.KIND_SCORCH else RenderLook.TILE_CUT_LEAST   # (a burn has thousands of points: past the frame's time, one a frame)
		if clock_us() - t0 > budget_us and n >= RenderLook.TILE_CUT_LEAST and not cut_all and _first_n <= 0:   # (a body's own pieces all come in their frame: the furrow drawn over that ground is gone in the next)
			break
	cut_all = false
	while not _dug_seen.is_empty() and clock_us() - t0 <= budget_us:
		var k: int = _dug_seen.pop_front()
		var t1: int = clock_us()
		if not _layer.has(k) and not _whole_next.has(k) and not _draft(k):
			_whole_next.append(k)
		if cut_tell:
			_cut_told("tiles copied as the view comes to an older groove", t1)
	while not _again.is_empty() and clock_us() - t0 <= budget_us:
		var k: int = _again.pop_front()
		var t1: int = clock_us()
		if _drafts.has(k) and _draft(k):
			_draft_again(k)
		if cut_tell:
			_cut_told("copied tiles copied again", t1)
	lap = RenderFrameParts.lap("- grooves: worked out and cut", lap)
	for key in touched:
		if _layer.has(key):
			_cut_shown(key, touched[key])
	RenderFrameParts.lap("- grooves: to the graphics card", lap)
	if cut_tell:
		cut_real_us = Time.get_ticks_usec() - real0


## Record k's groove into every tile fine enough to hold it, and what stood there goes with the ground.
func _cut(k: int, touched: Dictionary) -> void:
	_stand_ask.clear()
	_cut_count += 1
	_cut_tiles(k, touched)
	_stand_cut(k * WorldStore.STRIDE)


## What stands where a groove was cut goes, as in a crater (_crater_slice, by the same depth); at its shallow edge it comes down with the ground. In its own tick: the pass after a crater is a few shapes a
## frame over the whole planet, and a trench with grass and rocks hanging over it is what a slide left on screen.
func _stand_cut(o: int) -> void:
	if _stand_ask.is_empty():
		return
	var st: PackedFloat64Array = _S.store
	var ends: Array = _groove_of(st, o)
	var a0: Vector3 = ends[0]
	var run := Vector3.ZERO if int(st[o]) == WorldStore.KIND_SCORCH else Vector3(st[o + 4] - st[o + 1], st[o + 5] - st[o + 2], st[o + 6] - st[o + 3])
	var per: float = 1.0 / run.length_squared() if run.length_squared() > 1.0e-24 else 0.0
	var wide: float = (R / float(ends[2])) * (R / float(ends[2]))
	for key in _stand_ask:
		var on: Array = _stand_by[key]
		spend(on.size())
		for e in on:
			if int(e[1]) < 0:
				continue
			var d: Vector3 = (e[4] as Vector3) - a0
			var u: float = 1.0 - (d - run * clampf(d.dot(run) * per, 0.0, 1.0)).length_squared() * wide   # (_cut_nodes' own sum)
			if u <= 0.0:
				continue
			var mm: MultiMesh = e[0]
			var t: Transform3D = mm.get_instance_transform(int(e[1])) if _pl_out.is_empty() else _plough_back(mm, int(e[1]))
			_stood.append([o / WorldStore.STRIDE, e, int(e[1]), t])
			if _stood.size() > RenderLook.TILE_STOOD_MOST:
				_stood.pop_front()
			if -float(ends[3]) * u * u < STAND_LEFT:
				t.basis = t.basis.scaled(Vector3.ZERO)
				mm.set_instance_transform(int(e[1]), t)
				e[1] = -1   # (_crater_slice drops it)
			else:
				t.origin.y = height_at(e[4])
				mm.set_instance_transform(int(e[1]), t)


func _cut_tiles(k: int, touched: Dictionary) -> void:
	var over: Array = []   # the bowls newer than it: they take their part of it (_bowl_takes)
	for q in range(_craters.size() - 1, -1, -1):
		if _craters[q] <= k or not take_now:
			break
		var o: int = _craters[q] * WorldStore.STRIDE
		over.append([Vector3(_S.store[o + 1], _S.store[o + 2], _S.store[o + 3]), (R / float(_S.store[o + 4])) * (R / float(_S.store[o + 4]))])
	var wet: bool = false   # it holds water: how deep is read once it's cut, in a tile that was dry too
	if WorldFill.floodOn():
		var ends: Array = _groove_of(_S.store, k * WorldStore.STRIDE)
		var m: Vector3 = ((ends[0] as Vector3) + (ends[1] as Vector3)).normalized()
		wet = WorldStore.waterLevelAt(_S, m.x, m.y, m.z) > WorldStore.DRY * 0.5
	for e in _groove_tiles(_S.store, k * WorldStore.STRIDE):
		_cut_tile(e[0], k * WorldStore.STRIDE, e[1], touched, over, wet)


## The groove at place o of a store: [from, to, half its width, how deep]. A beam's burn is a round one: it has one place, and other numbers where a trench has its second.
func _groove_of(st: PackedFloat64Array, o: int) -> Array:
	var a0 := Vector3(st[o + 1], st[o + 2], st[o + 3])
	if int(st[o]) == WorldStore.KIND_SCORCH:
		return [a0, a0, float(st[o + 4]), float(st[o + 5])]
	return [a0, Vector3(st[o + 4], st[o + 5], st[o + 6]), float(st[o + 8]), float(st[o + 7])]


## The tiles the groove at place o of a store reaches, those fine enough to hold one, each with the rect of its points: [[key, rect]].
func _groove_tiles(st: PackedFloat64Array, o: int) -> Array:
	var e: Array = _groove_of(st, o)
	var a0: Vector3 = (e[0] as Vector3).normalized()
	var b0: Vector3 = (e[1] as Vector3).normalized()
	_off_late.append([_frame] + _off_span([a0, b0], float(e[2])))
	return _tiles_round(a0, b0, float(e[2]))


## ... those within `reach` of the run from a0 to b0.
func _tiles_round(a0: Vector3, b0: Vector3, reach: float) -> Array:
	var out: Array = []
	var ring: Array = _reach_ring(a0, b0, reach)
	var f: int = key_at(a0, 0) & 7
	var box: Array = _ring_box(f, ring)
	for L in range(RenderLook.TILE_GROOVE_LEVEL, LEVELS):
		var n: int = level_n(L)
		var rim: float = 2.0 / float(CELLS)
		if not box.is_empty() and box[0] * n > rim and box[1] * n > rim and box[2] * n < float(n) - rim and box[3] * n < float(n) - rim:
			for j in range(int(box[1] * n - rim), int(box[3] * n + rim) + 1):
				for i in range(int(box[0] * n - rim), int(box[2] * n + rim) + 1):
					out.append([key_of(f, L, i, j), _box_rect(box, n, i, j)])
			continue
		# over a face's edge: points a quarter of a tile apart along it and across, as _mark_ask
		var tile: float = edge() / float(n)
		var step: float = 0.25 * tile
		var pick: float = reach + 1.5 * tile / float(CELLS)
		var na: int = int(ceil(acos(clampf(a0.dot(b0), -1.0, 1.0)) * R / step))
		var nr: int = int(ceil(pick / step))
		var got: Dictionary = {}
		for ia in range(na + 1):
			var c: Vector3 = a0.slerp(b0, float(ia) / float(na)) if na > 0 else a0
			var t1: Vector3 = c.cross(Vector3.UP if absf(c.y) < 0.9 else Vector3.RIGHT).normalized()
			var t2: Vector3 = c.cross(t1)
			for u in range(-nr, nr + 1):
				for v in range(-nr, nr + 1):
					got[key_at((c + (t1 * clampf(float(u) * step, -pick, pick) + t2 * clampf(float(v) * step, -pick, pick)) / R).normalized(), L)] = true
		for key in got:
			out.append([key, _reach_rect(key, ring)])
	return out


## Grooves a rollback took back (gone: their records in the store as it was; the network's two players: a throw that never was, or that went another way). The ground closes the frame it's known: a tile's
## points hold the ground and what the grooves cut of it apart, so each point they reached has its ground back, and the older grooves there (records under n0) are cut in again. Asked for as a re-bake alone
## it stood open for 17 to 39 frames on a slow machine. (The re-bake still comes, for the rubble and the colours.)
func _close(was: PackedFloat64Array, gone: Array, n0: int) -> void:
	var rects: Dictionary = {}
	var mid := Vector3.ZERO
	for k in gone:
		var o: int = int(k) * WorldStore.STRIDE
		var ends: Array = _groove_of(was, o)
		mid += (ends[0] as Vector3) + (ends[1] as Vector3)
		for e in _groove_tiles(was, o):
			rects[e[0]] = _union(rects[e[0]], e[1]) if rects.has(e[0]) else e[1]
	mid = mid.normalized()
	var wide: float = 0.0
	for k in gone:
		var o: int = int(k) * WorldStore.STRIDE
		var ends: Array = _groove_of(was, o)
		for q in range(2):
			wide = maxf(wide, ((ends[q] as Vector3) - mid).length() * R + float(ends[2]))
	if not short_close:
		for key in rects:   # every point of a tile's rect is cleared below, and a slanting groove's rect has corners well past the groove: an older mark that reaches a corner alone is cut in again too
			wide = maxf(wide, _rect_far(key, rects[key], mid))
	_near_hide = _hide_all
	_near_back = _back_all
	var near: PackedInt32Array = _grooves_near(mid, wide, n0)
	_near_hide = _hide_job
	_near_back = _back_job
	var near_set: PackedInt32Array = _grooves_near(mid, wide, n0) if not _ready.is_empty() or not _ready_d.is_empty() or (_job_key >= 0 and _job_part) else near   # (as the set in hand will have it)
	_near_hide = {}
	_near_back = {}
	for key in rects:
		var rc: PackedInt32Array = rects[key]
		var bare: Dictionary = _unburnt.get(key, {})   # (a draft's; made whole, or read as a part of a whole tile, it has every burn)
		if _layer.has(key) and _close_nodes(key, rc, near, _hs[int(_layer[key])], _gs[int(_layer[key])], _cs[int(_layer[key])], bare):
			_cut_shown(key, rc)
		if _job_key == key:
			_close_nodes(key, rc, near_set if _job_part else near, _job_h, _job_g, _job_c, bare if _job_draft else {})
		if _ready.has(key):
			var e: Array = _ready[key]
			if _close_nodes(key, rc, near_set, e[0], e[3], e[2], {}):
				e[6] = true
				_unpacked[key] = true
		if not (_ready_d.get(key, []) as Array).is_empty():
			_close_nodes(key, rc, near_set, _ready_d[key][3], _ready_d[key][5], _ready_d[key][4], _ready_d[key][2])
			_unpacked[key] = true
		if not _held.is_empty() and int(_held["k"]) == key:
			_close_nodes(key, rc, near, _held["h"], _held["g"], _held["c"], bare if bool(_held["part"]) else {})
	while not _stood.is_empty() and int(_stood[_stood.size() - 1][0]) >= n0:   # what stood there, the last taken first
		var w: Array = _stood.pop_back()
		var e: Array = w[1]
		if int(e[1]) == -3:
			continue   # a crater took it since
		if int(e[1]) == -2:
			_standing.append(e)
		e[1] = w[2]
		(e[0] as MultiMesh).set_instance_transform(int(w[2]), w[3])


static var short_give: bool = false    # tests only: the same for a bowl's, looked for as far as the bowl reaches (rebake_reach_check --short-give)
static var short_close: bool = false   # tests only: the older grooves are looked for as far as those taken back reach, not as far as the rects (rebake_reach_check --short-close)

## How far from planet direction mid tile k's points in the rect lie, in units, and MARK_PAD for rounding. (Its sides are parts of great circles, so the farthest of them is a corner.)
func _rect_far(k: int, rc: PackedInt32Array, mid: Vector3) -> float:
	var far: float = 0.0
	for a in [rc[0], rc[2]]:
		for b in [rc[1], rc[3]]:
			far = maxf(far, (_point_dir(k, a - 1, b - 1) - mid).length() * R)
	return far + MARK_PAD


## Tile k's points in the rect without the grooves there now, and with those of `near` cut in again: `near` has to hold every groove that reaches a point of the rect. False: there were none.
func _close_nodes(k: int, rc: PackedInt32Array, near: PackedInt32Array, h: PackedFloat32Array, g: PackedFloat32Array, c: PackedByteArray, bare: Dictionary) -> bool:
	if g.is_empty():
		return false
	var any: bool = false
	for b in range(rc[1], rc[3] + 1):
		for q in range(b * TEX + rc[0], b * TEX + rc[2] + 1):
			if g[q] != 0.0:
				h[q] -= g[q]
				g[q] = 0.0
				if c[q * 4 + 3] <= 128:
					c[q * 4 + 3] = 255
				_fine_note(c, q, 0.0)
				any = true
	if any:
		_grooves_into(k, rc, near, h, g, c, bare)
	return any


var _near_hide: Dictionary = {}      # the records _grooves_near leaves out,
var _near_back: Dictionary = {}      # ... and those it counts though another stands for them (that one's left out)

## The live grooves, beam burns and bowls among the first n records that reach within `wide` of planet direction mid, oldest first; not those his picture isn't past yet (_late), nor those _near_hide holds.
## From the boxes World lists its records by (WorldStore._index): it went through every record of the match, twice, for each draft made and each groove taken back.
func _grooves_near(mid: Vector3, wide: float, n: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	var st: PackedFloat64Array = _S.store
	var ent: Dictionary = WorldStore._index(_S)
	for r in _records_round(mid, wide):
		if r >= n or (ent.sup.has(r) and not _near_back.has(r)):
			continue
		var o: int = r * WorldStore.STRIDE
		var kd: int = int(st[o])
		if _near_hide.has(r) and (kd != WorldStore.KIND_CRATER or not take_now):   # (a bowl is in this list for the grooves it takes, and those are gone from the frame it comes)
			continue
		var a0 := Vector3(st[o + 1], st[o + 2], st[o + 3])
		if kd == WorldStore.KIND_TRENCH or kd == WorldStore.KIND_SCAR:
			var b0 := Vector3(st[o + 4], st[o + 5], st[o + 6])
			if not _late.has(r) and (0.5 * (a0 + b0) - mid).length() * R < wide + float(st[o + 8]) + 0.5 * (b0 - a0).length() * R:
				out.append(r)
		elif (kd == WorldStore.KIND_CRATER or kd == WorldStore.KIND_SCORCH) and (a0 - mid).length() * R < wide + float(st[o + 4]):
			out.append(r)
	out.sort()
	return out


## Those records' grooves into tile k's points in the rect, as WorldStore._scan has them, but the burns in `bare` (_unburnt), or every burn.
func _grooves_into(k: int, rc: PackedInt32Array, near: PackedInt32Array, h: PackedFloat32Array, g: PackedFloat32Array, c: PackedByteArray, bare: Dictionary, no_burns: bool = false) -> void:
	var st: PackedFloat64Array = _S.store
	for r in near:
		var o: int = r * WorldStore.STRIDE
		var a0 := Vector3(st[o + 1], st[o + 2], st[o + 3])
		if int(st[o]) == WorldStore.KIND_SCORCH:   # a beam's burn is a groove too, a round one
			if no_burns or bare.has(r):
				continue
			var on: PackedInt32Array = _reach_rect(k, _reach_ring(a0.normalized(), a0.normalized(), float(st[o + 4])))
			for b in range(maxi(on[1], rc[1]), mini(on[3], rc[3]) + 1):
				for q in range(b * TEX + maxi(on[0], rc[0]), b * TEX + mini(on[2], rc[2]) + 1):
					var ts: float = 1.0 - ((_point_dir(k, q % TEX - 1, b - 1) - a0) * R / float(st[o + 4])).length_squared()
					var v: float = -float(st[o + 5]) * ts * ts if ts > 0.0 else 0.0
					if v < g[q]:
						h[q] += v - g[q]
						g[q] = v
						_dug_deeper(c, q, -v)
			continue
		if int(st[o]) != WorldStore.KIND_CRATER:
			var at: PackedInt32Array = _reach_rect(k, _reach_ring(a0.normalized(), Vector3(st[o + 4], st[o + 5], st[o + 6]).normalized(), float(st[o + 8])))
			at = PackedInt32Array([maxi(at[0], rc[0]), maxi(at[1], rc[1]), mini(at[2], rc[2]), mini(at[3], rc[3])])
			if at[0] <= at[2] and at[1] <= at[3]:
				_cut_nodes(k, o, at, h, g, c)
			continue
		if not _any(g):
			continue
		for b in range(rc[1], rc[3] + 1):   # a newer bowl takes the grooves under it with it
			for q in range(b * TEX + rc[0], b * TEX + rc[2] + 1):
				if g[q] < 0.0:
					var u: float = (_point_dir(k, q % TEX - 1, b - 1) - a0).length() * R / float(st[o + 4])
					if u < 1.0:
						var kept: float = g[q] * WorldTrench.grooveKept(u)
						if not no_burns:   # (what the trenches cut is apart there, and the byte has the burns' too)
							_less_dug(c, q, kept - g[q])
						h[q] += kept - g[q]
						g[q] = kept


## What the burns among the records `near`, but those in `bare`, dig at tile k's points in the rect, newer bowls having taken their part. Empty: none does.
func _burn_under(k: int, near: PackedInt32Array, bare: Dictionary, rc: PackedInt32Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var st: PackedFloat64Array = _S.store
	var at := PackedVector3Array()
	var per := PackedFloat32Array()
	var deep := PackedFloat32Array()   # 0: a bowl
	for r in near:
		var o: int = r * WorldStore.STRIDE
		var burns: bool = int(st[o]) == WorldStore.KIND_SCORCH
		if (burns and not bare.has(r)) or (int(st[o]) == WorldStore.KIND_CRATER and not at.is_empty()):
			at.append(Vector3(st[o + 1], st[o + 2], st[o + 3]))
			per.append((R / float(st[o + 4])) * (R / float(st[o + 4])))
			deep.append(float(st[o + 5]) if burns else 0.0)
	if at.is_empty():
		return out
	out.resize(TEX * TEX)
	for b in range(maxi(rc[1], 0), mini(rc[3], TEX - 1) + 1):
		for a in range(maxi(rc[0], 0), mini(rc[2], TEX - 1) + 1):
			var d: Vector3 = _point_dir(k, a - 1, b - 1)
			var g: float = 0.0
			for e in range(at.size()):
				var u2: float = (d - at[e]).length_squared() * per[e]
				if u2 < 1.0:
					g = minf(g, -deep[e] * (1.0 - u2) * (1.0 - u2)) if deep[e] > 0.0 else g * WorldTrench.grooveKept(sqrt(u2))
			out[b * TEX + a] = g
	spend((rc[2] - rc[0] + 1) * (rc[3] - rc[1] + 1) * at.size() * RenderLook.TILE_STEADY_DRAFT_US)
	return out


## The deepest groove at a point of a draft that leaves some burns out, as _grooves_into has it.
func _groove_here(k: int, d: Vector3, bare: Dictionary) -> float:
	if int(_near_memo[0]) != k or int(_near_memo[1]) != int(_S.storeN) or int(_near_memo[2]) != int(_S.storeHash) or int(_near_memo[4]) != _hide_n:
		_near_hide = _hide_all
		_near_back = _back_all
		_near_memo = [k, int(_S.storeN), int(_S.storeHash), _tile_grooves(k), _hide_n]
		_near_hide = {}
		_near_back = {}
	var st: PackedFloat64Array = _S.store
	var g: float = 0.0
	for r in _near_memo[3]:
		var o: int = r * WorldStore.STRIDE
		var kd: int = int(st[o])
		if kd == WorldStore.KIND_TRENCH or kd == WorldStore.KIND_SCAR:
			g = minf(g, WorldStore._trench(_S, o, d.x, d.y, d.z, R))
			continue
		var u: float = (d - Vector3(st[o + 1], st[o + 2], st[o + 3])).length() * R / float(st[o + 4])
		if u >= 1.0:
			continue
		if kd == WorldStore.KIND_CRATER:
			g *= WorldTrench.grooveKept(u)
		elif not bare.has(r):
			g = minf(g, -float(st[o + 5]) * (1.0 - u * u) * (1.0 - u * u))
	return g


## The grooves, burns and bowls that reach tile k.
func _tile_grooves(k: int) -> PackedInt32Array:
	var n: int = level_n((k >> 3) & 7)
	return _grooves_near(node_dir(k & 7, n, (k >> 6) & 511, (k >> 15) & 511, CELLS / 2, CELLS / 2), 0.75 * edge() / float(n), int(_S.storeN))


## The ring's box on face f, 0 to 1 across it: [a, b, a1, b1]; none if a point of it is off the face's side.
func _ring_box(f: int, ring: Array) -> Array:
	var fc: Array = FACES[f]
	var la: float = INF
	var lb: float = INF
	var ha: float = -INF
	var hb: float = -INF
	for p in ring:
		var w: float = (fc[0] as Vector3).dot(p)
		if w < 0.25:
			return []
		var ga: float = (atan((fc[1] as Vector3).dot(p) / w) / (PI / 4.0) + 1.0) * 0.5
		var gb: float = (atan((fc[2] as Vector3).dot(p) / w) / (PI / 4.0) + 1.0) * 0.5
		la = minf(la, ga)
		ha = maxf(ha, ga)
		lb = minf(lb, gb)
		hb = maxf(hb, gb)
	return [la, lb, ha, hb]


## ... and its nodes on the face's tile i, j of n, as _reach_rect has them.
func _box_rect(box: Array, n: int, i: int, j: int) -> PackedInt32Array:
	return PackedInt32Array([clampi(int(floor((box[0] * n - i) * CELLS)), 0, TEX - 1), clampi(int(floor((box[1] * n - j) * CELLS)), 0, TEX - 1),
			clampi(int(ceil((box[2] * n - i) * CELLS)) + 2, 0, TEX - 1), clampi(int(ceil((box[3] * n - j) * CELLS)) + 2, 0, TEX - 1)])


## The groove at store place o into tile key, at the rect rc of its points.
func _cut_tile(key: int, o: int, rc: PackedInt32Array, touched: Dictionary, over: Array = [], wet: bool = false) -> void:
	_touch(key, rc)
	if _stand_by.has(key):
		_stand_ask.append(key)
	_cut_is = []
	if _layer.has(key):
		var slot: int = int(_layer[key])
		if (_gs[slot] as PackedFloat32Array).is_empty():
			var g := PackedFloat32Array()
			g.resize(TEX * TEX)
			_gs[slot] = g
		if _cut_copy(key, o, rc, _hs[slot], _gs[slot], _cs[slot], over, "the tiles there are"):
			touched[key] = _union(touched[key], rc) if touched.has(key) else rc
			if wet or not (_wets[slot] as PackedFloat32Array).is_empty():   # a tile with water: how deep it stands over the groove is read with the rest of the marks
				var st: PackedFloat64Array = _S.store
				var ends: Array = _groove_of(st, o)
				var p: Vector3 = (ends[0] as Vector3) * R
				var along: Vector3 = (ends[1] as Vector3) * R - p
				var by: Array = [[rc, [p, along, along.length_squared(), (float(ends[2]) * reach_scale + MARK_PAD) * (float(ends[2]) * reach_scale + MARK_PAD)]]]
				if together:
					_next.append([key, rc, by])
				else:
					_ask_rebake(key, rc, -1, by)
	elif int(_S.store[o]) != WorldStore.KIND_SCORCH and rc[0] < TEX - 2 and rc[2] > 1 and rc[1] < TEX - 2 and rc[3] > 1:   # (only where it reaches the tile's own ground, not the row past its edge alone)
		var t1: int = clock_us()
		if not _looked_at(key):
			_dug[key] = true
		elif not _draft(key) and not _whole_next.has(key):
			_whole_next.append(key)
		if cut_tell:
			_cut_told("tiles copied from a wider one for a new groove", t1)
	# the same tile in the oven: the points it has read already (one it hasn't yet is read with this groove in it)
	if _job_key == key:
		_cut_copy(key, o, rc, _job_h, _job_g, _job_c, over)
	if not _held.is_empty() and int(_held["k"]) == key:
		_cut_copy(key, o, rc, _held["h"], _held["g"], _held["c"], over)
	# ... and as the set in hand will have it
	if _ready.has(key):
		var e: Array = _ready[key]
		if _cut_copy(key, o, rc, e[0], e[3], e[2], over):
			e[6] = true
			_unpacked[key] = true
	if not (_ready_d.get(key, []) as Array).is_empty():
		_cut_copy(key, o, rc, _ready_d[key][3], _ready_d[key][5], _ready_d[key][4], over)
		_unpacked[key] = true
	if not over.is_empty() and not _half.is_empty() and int(_half[0]) == key:
		_set_drafts.push_front(key)   # (copied afresh: a newer bowl may be in it already)
		_half = []
	if not _half.is_empty() and int(_half[0]) == key:
		var more: PackedInt32Array = _half[3]
		if not more.has(o / WorldStore.STRIDE):
			more.append(o / WorldStore.STRIDE)   # the newest is cut last
			_half[3] = more


## The groove at store place o, at tile k's points in the rect: into the heights h where it's deeper than what the grooves had cut there (g), and into the colours' own byte. False: nothing changed.
## WorldStore._trench's own sum, written out: its call and its eight reads of the store a point were most of the time this takes (a body at full speed cuts one a tick).
func _cut_nodes(k: int, o: int, rc: PackedInt32Array, h: PackedFloat32Array, g: PackedFloat32Array, c: PackedByteArray, over: Array = [], keep: Array = []) -> bool:
	var fc: Array = FACES[k & 7]
	var size: float = 2.0 / float(level_n((k >> 3) & 7))
	var i: float = float((k >> 6) & 511)
	var j: float = float((k >> 15) & 511)
	var st: PackedFloat64Array = _S.store
	var burn: bool = int(st[o]) == WorldStore.KIND_SCORCH
	var a0 := Vector3(st[o + 1], st[o + 2], st[o + 3])
	var run: Vector3 = Vector3.ZERO if burn else Vector3(st[o + 4] - st[o + 1], st[o + 5] - st[o + 2], st[o + 6] - st[o + 3])
	var per: float = 1.0 / run.length_squared() if run.length_squared() > 1.0e-24 else 0.0
	var half: float = float(st[o + 4 if burn else o + 8])
	var wide: float = (R / half) * (R / half)
	var deep: float = -float(st[o + 5 if burn else o + 7])
	var any: bool = false
	var kept: bool = not keep.is_empty()
	var at := PackedInt32Array()
	var by := PackedFloat64Array()
	var su := PackedVector3Array()
	var n: int = level_n((k >> 3) & 7)
	var far: float = float(n) if _edge_held(n) else INF   # (_point_dir's own place for the row past a face's edge)
	var low: float = 0.0 if _edge_held(n) else -INF
	for a in range(rc[0], rc[2] + 1):   # (node_dir's own sum, its tangents once a column and once a row)
		su.append((fc[0] as Vector3) + (fc[1] as Vector3) * tan((-1.0 + clampf(i + float(a - 1) / float(CELLS), low, far) * size) * PI / 4.0))
	for b in range(rc[1], rc[3] + 1):
		var sv: Vector3 = (fc[2] as Vector3) * tan((-1.0 + clampf(j + float(b - 1) / float(CELLS), low, far) * size) * PI / 4.0)
		var q: int = b * TEX + rc[0] - 1
		for s in su:
			q += 1
			var d: Vector3 = (s + sv).normalized() - a0
			var u: float = 1.0 - (d - run * clampf(d.dot(run) * per, 0.0, 1.0)).length_squared() * wide
			if u <= 0.0:
				continue
			var v: float = deep * u * u
			for e in over:
				var u2: float = (d + a0 - (e[0] as Vector3)).length_squared() * float(e[1])
				if u2 < 1.0:
					v *= WorldTrench.grooveKept(sqrt(u2))
			if kept:
				at.append(q)
				by.append(v)
			if v < g[q]:
				h[q] += v - g[q]
				g[q] = v
				_dug_deeper(c, q, -v)
				any = true
	spend((rc[2] - rc[0] + 1) * (rc[3] - rc[1] + 1) * RenderLook.TILE_STEADY_CUT_US)
	if kept:
		keep.assign([at, by])
	return any


## A new groove goes into the tile on screen and into every copy of it in hand (the one being made, the one set aside, the set's own): the same points, the same depths, so it's worked out for the first of
## them (_cut_nodes, which keeps them) and laid into the others.
static var cut_once: bool = true   # tests only: false works it out again for each copy, as until 2026-12-28 (ground_gap_check --cut-each)
var _cut_is: Array = []            # what _cut_tile's groove digs of its tile: [the points it reaches, how deep], once the first copy has it

func _cut_copy(k: int, o: int, rc: PackedInt32Array, h: PackedFloat32Array, g: PackedFloat32Array, c: PackedByteArray, over: Array, what: String = "their copies in hand") -> bool:
	var t0: int = clock_us()
	var any: bool = false
	if _cut_is.size() == 2 and cut_once:
		any = _cut_lay(_cut_is, h, g, c)
	else:
		_cut_is = [null]
		any = _cut_nodes(k, o, rc, h, g, c, over, _cut_is if cut_once and _copies(k) else [])
	if cut_tell:
		_cut_told(what, t0)
	return any


## Is there a copy of tile k in hand?
func _copies(k: int) -> bool:
	return _job_key == k or _ready.has(k) or (not _held.is_empty() and int(_held["k"]) == k) or not (_ready_d.get(k, []) as Array).is_empty()


## A groove as _cut_nodes kept it, into one more copy of the tile's points: where it's deeper than what's dug there. False: nowhere.
func _cut_lay(cut: Array, h: PackedFloat32Array, g: PackedFloat32Array, c: PackedByteArray) -> bool:
	var at: PackedInt32Array = cut[0]
	var by: PackedFloat64Array = cut[1]   # (float64, as _cut_nodes has it, or a copy would differ from the tile in its last bit)
	var any: bool = false
	for e in range(at.size()):
		var v: float = by[e]
		var q: int = at[e]
		if v < g[q]:
			h[q] += v - g[q]
			g[q] = v
			_dug_deeper(c, q, -v)
			any = true
	spend(at.size() * RenderLook.TILE_STEADY_LAY_US)
	return any


## What one frame's new grooves cost, by where they went: [work, times]. For a tool alone (ground_gap_check's row 11).
static var cut_tell: bool = false
var cut_parts: Dictionary = {}
var cut_real_us: int = 0           # ... and all of _cut_slice by the machine's own clock

func _cut_told(what: String, t0: int) -> void:
	var e: Array = cut_parts.get(what, [0, 0])
	cut_parts[what] = [int(e[0]) + clock_us() - t0, int(e[1]) + 1]


## A tile whose points a groove changed, to the graphics card.
func _cut_shown(key: int, rc: PackedInt32Array) -> void:
	_touch(key, rc)
	var slot: int = int(_layer[key])
	version += 1
	_stored.append([version, key, key, rc])   # (rc: nothing else of it changed)
	if not _to_seal.has(key):
		_to_seal[key] = [rc]
	elif _to_seal[key] is Array:   # (true: all of it)
		if _to_seal[key].size() < SEAL_RECTS:
			_to_seal[key].append(rc)
		else:
			_to_seal[key] = true
	if _stored.size() > STORED_LOG:
		_stored.pop_front()
	_pl_up.erase(key)
	_to_card(slot)
	_off_tile(key, rc)


## done: its two pictures, if they're made already (_set_pack).
func _to_card(slot: int, done: Array = []) -> void:
	_card_late.erase(slot)
	if hold_cards and done.is_empty():
		cards_wait[slot] = true
		return
	if done.is_empty():
		done = _pictures(_hs[slot], _cs[slot], _gs[slot])
	_send(slot, done)


## A tile's two pictures into its layer, or, where its size is kept, into the store.
func _send(slot: int, done: Array) -> void:
	if slot >= POOL:
		if _keys[slot] >= 0:   # (dropped since: tools do that)
			kept.put(_keys[slot], done[0], done[1])
		return
	hts.update_layer(done[0], slot)
	ids.update_layer(done[1], slot)


func cards_go() -> void:
	hold_cards = false
	for slot in cards_wait:
		_to_card(slot)
	cards_wait.clear()


## g: how deep the grooves alone cut each point (_gs), for the second channel where there is one.
func _pictures(h: PackedFloat32Array, c: PackedByteArray, g: PackedFloat32Array = PackedFloat32Array()) -> Array:
	var ih := Image.create_from_data(TEX, TEX, false, Image.FORMAT_RF, h.to_byte_array())
	if _two:
		ih.convert(Image.FORMAT_RGF)
		if g.size() == TEX * TEX and _adds():
			var two: PackedFloat32Array = ih.get_data().to_float32_array()
			for q in range(TEX * TEX):
				if g[q] < 0.0:
					two[q * 2 + 1] = -g[q]
			ih = Image.create_from_data(TEX, TEX, false, Image.FORMAT_RGF, two.to_byte_array())
	return [ih, Image.create_from_data(TEX, TEX, false, Image.FORMAT_RGBA8, c)]


## The ground open up to the bodies that plough (RenderPlough), over the tiles as they are: their points are put back before the next frame's fill (plough_off), so whatever makes or cuts a tile works on
## the ground as it's stored, and a frame with no body sliding has nothing of it.
var _pl: Dictionary = {}       # the tiles it's in: key -> [slot, heights, grooves, colours], as they were
var _pl_up: Dictionary = {}    # what the graphics card has of it: key -> [slot, heights, colours]
var _pl_out: Dictionary = {}   # what stands there and is gone in the picture: MultiMesh -> {instance: [transform, the thing (_standing's)]}
var _pl_tick: int = -1
var _pl_idle: int = 0
var _pl_redraw: float = 0.0    # the data's redraw, and with it what the last frame's opening was: key -> [slot, the tile as it was, the tile with it], and for which slides
var _pl_kept: Dictionary = {}
var _pl_was: Array = []
var plough_us: int = 0         # a tool's reading: the last frame's cost


func plough_off() -> void:
	var keep: bool = _pl_redraw > 0.0
	_pl_kept.clear()
	for key in _pl:
		var w: Array = _pl[key]
		if keep:
			_pl_kept[key] = w + [_hs[w[0]], _gs[w[0]], _cs[w[0]]]
		if int(_layer.get(key, -1)) == int(w[0]):
			_hs[w[0]] = w[1]
			_gs[w[0]] = w[2]
			_cs[w[0]] = w[3]
	_pl.clear()


func plough_on(list: Array) -> void:
	if list.is_empty() and _pl_up.is_empty() and _pl_out.is_empty():
		return
	var t0: int = Time.get_ticks_usec()
	_pl_redraw = RenderPlough.shape().redraw
	if _pl_redraw <= 0.0 or not _plough_again(list):
		_pl_was.clear()
		for e in list:
			_plough(e)
			_pl_was.append([(e[0] as RenderPlough.Slide).evt, (e[0] as RenderPlough.Slide).start, float(e[1]), e.size()])
		_pl_tick = int(_S.tick)
	var new: bool = false
	for key in _pl:
		var slot: int = int(_pl[key][0])
		var up = _pl_up.get(key)
		if up != null and int(up[0]) == slot and up[1] == _hs[slot] and up[2] == _cs[slot]:
			continue
		_pl_up[key] = [slot, _hs[slot], _cs[slot]]
		new = true
		_plough_card(key, slot)
	for key in _pl_up.keys():
		if not _pl.has(key):
			var slot: int = int(_pl_up[key][0])
			_pl_up.erase(key)
			if int(_layer.get(key, -1)) == slot:   # the ground as it's stored again
				new = true
				_plough_card(key, slot)
				_off_tile(key, _whole())
	if new:
		version += 1
	_pl_idle = _pl_idle + 1 if list.is_empty() else 0
	if _pl_idle > RenderLook.PLOUGH_BACK and not _pl_out.is_empty():   # World's own trench is in the ground by now and has taken what it takes: the rest stands again
		for mm in _pl_out:
			for idx in _pl_out[mm]:
				var w: Array = _pl_out[mm][idx]
				if is_instance_valid(mm) and int(w[1][1]) >= 0:
					var t: Transform3D = w[0]
					t.origin.y = height_at(w[1][4])
					(mm as MultiMesh).set_instance_transform(idx, t)
		_pl_out.clear()
	plough_us = Time.get_ticks_usec() - t0


## The last frame's opening once more, if no body has gone further than the data's redraw since it was worked out and no tile under it has changed.
func _plough_again(list: Array) -> bool:
	if list.size() != _pl_was.size() or _pl_kept.is_empty():
		return false
	for k in range(list.size()):
		var c: RenderPlough.Slide = list[k][0]
		var w: Array = _pl_was[k]
		if (list[k] as Array).size() != 4 or w[3] != 4 or c.evt != w[0] or c.start != w[1] or absf(float(list[k][1]) - float(w[2])) >= _pl_redraw:
			return false
	for key in _pl_kept:
		var w: Array = _pl_kept[key]
		if int(_layer.get(key, -1)) != int(w[0]) or _hs[w[0]] != w[1] or _gs[w[0]] != w[2] or _cs[w[0]] != w[3]:
			return false
	for key in _pl_kept:
		var w: Array = _pl_kept[key]
		_pl[key] = [w[0], w[1], w[2], w[3]]
		_hs[w[0]] = w[4]
		_gs[w[0]] = w[5]
		_cs[w[0]] = w[6]
	return true


func _plough_card(key: int, slot: int) -> void:
	_stored.append([version + 1, key, key])
	_to_seal[key] = true
	if _stored.size() > STORED_LOG:
		_stored.pop_front()
	_to_card(slot)


## An instance's own transform, though it's out of the picture for a body that ploughs.
func _plough_back(mm: MultiMesh, idx: int) -> Transform3D:
	var o = _pl_out.get(mm)
	if o != null and (o as Dictionary).has(idx):
		var t: Transform3D = o[idx][0]
		o.erase(idx)
		return t
	return mm.get_instance_transform(idx)


## One body's (RenderPlough.shown): the tiles its open ground reaches, and those it will reach in the next ticks, so they're made by then.
func _plough(e: Array) -> void:
	var c: RenderPlough.Slide = e[0]
	var s: float = e[1]
	var n: RenderPlough.Shape = RenderPlough.shape()
	var hi: float = s + n.edge_at(c.end - s)
	if hi <= c.lo:
		return
	var p0: Vector3 = dir_at(e[2], e[3], _S.frame)
	var p1: Vector3 = dir_at(SimWrap.wrap(float(e[2]) + c.dir * 64.0), e[3], _S.frame)
	var along: Vector3 = (p1 - p0 * p1.dot(p0)).normalized()
	var side: Vector3 = p0.cross(along)
	var mid: float = minf(c.half, 0.5 * (hi - c.lo))
	var closing: bool = e.size() > 4
	var share: float = e[4] if closing else 1.0
	var to: RenderPlough.Slide = e[5] if closing else null
	var new: bool = c.tick != _pl_tick and not closing
	for q in range(2 if new else 1):
		var far: float = hi - minf(mid, 0.5 * c.half) + (0.0 if q == 0 else RenderLook.PLOUGH_AHEAD * c.step)   # (the front edge is as wide as the trench, not round)
		var a: Vector3 = dir_at(SimWrap.wrap(c.x0 + c.dir * (c.lo + mid)), e[3], _S.frame)
		var b: Vector3 = dir_at(SimWrap.wrap(c.x0 + c.dir * far), e[3], _S.frame)
		for t in _groove_tiles(PackedFloat64Array([0.0, a.x, a.y, a.z, b.x, b.y, b.z, 0.0, c.half]), 0):
			var key: int = t[0]
			var rc: PackedInt32Array = t[1]
			if (key >> 3) & 7 < n.level:
				continue
			if _layer.has(key):
				if q == 0:
					_plough_tile(key, rc, c, s, n, p0, along, side, share, to)
			elif rc[0] < TEX - 2 and rc[2] > 1 and rc[1] < TEX - 2 and rc[3] > 1:
				if not _looked_at(key):
					_dug[key] = true
				elif not _draft(key) and not _whole_next.has(key):
					_whole_next.append(key)
				elif q == 0 and _layer.has(key):
					_plough_tile(key, rc, c, s, n, p0, along, side, share, to)
		_off_late.pop_back()   # (its columns are read again when World's own piece comes)
	if new:
		_plough_things(c, maxf(c.s, s), n, p0, along, side, s)
	if not closing:
		_plough_take(c, s)


func _plough_tile(key: int, rc: PackedInt32Array, c: RenderPlough.Slide, s: float, n: RenderPlough.Shape, p0: Vector3, along: Vector3, side: Vector3, share: float, to: RenderPlough.Slide) -> void:
	_touch(key, rc)
	var slot: int = int(_layer[key])
	var h: PackedFloat32Array = (_hs[slot] as PackedFloat32Array).duplicate()
	var g: PackedFloat32Array = (_gs[slot] as PackedFloat32Array).duplicate()
	var cc: PackedByteArray = (_cs[slot] as PackedByteArray).duplicate()
	if g.is_empty():
		g.resize(TEX * TEX)
	var fc: Array = FACES[key & 7]
	var tn: int = level_n((key >> 3) & 7)
	var size: float = 2.0 / float(tn)
	var i: float = float((key >> 6) & 511)
	var j: float = float((key >> 15) & 511)
	var far: float = float(tn) if _edge_held(tn) else INF   # (_cut_nodes' own places)
	var low: float = 0.0 if _edge_held(tn) else -INF
	var su := PackedVector3Array()
	for a in range(rc[0], rc[2] + 1):
		su.append((fc[0] as Vector3) + (fc[1] as Vector3) * tan((-1.0 + clampf(i + float(a - 1) / float(CELLS), low, far) * size) * PI / 4.0))
	var any: bool = false
	var ks: PackedFloat32Array = c.segs
	var kn: int = ks.size()
	var ax: Vector3 = along * R
	var sx: Vector3 = side * R
	var s0: float = s - p0.dot(ax)
	var c0: float = p0.dot(sx)
	var top: float = s + n.edge_at(c.end - s)
	var rear: float = s - n.back   # his back edge
	var ragged: float = n.uneven + n.corner + n.lip
	var over: float = 1.0 / c.half
	var eased: bool = not c.low.is_empty() or c.up < RenderPlough.FAR
	var half: float = c.half
	var fall: float = n.fall_at(c.v)
	var start: float = c.start
	for b in range(rc[1], rc[3] + 1):
		var sv: Vector3 = (fc[2] as Vector3) * tan((-1.0 + clampf(j + float(b - 1) / float(CELLS), low, far) * size) * PI / 4.0)
		var q: int = b * TEX + rc[0] - 1
		for u in su:
			q += 1
			var d: Vector3 = (u + sv).normalized()
			var ws: float = d.dot(sx) - c0
			var w: float = absf(ws)
			if w >= half:
				continue
			var x: float = s0 + d.dot(ax)
			var back: float = top - x
			if back <= 0.0:
				continue
			if back < ragged:   # (how late a place breaks is its own, so none closes again)
				var out: float = w * over
				out *= out
				back -= n.uneven * (0.5 + 0.25 * (sin(0.071 * x + 0.043 * ws) + sin(0.097 * ws - 0.029 * x))) + n.corner * out * out
			if back <= 0.0:
				continue
			var deep: float = 0.0
			for k in range(0, kn, 4):
				var du: float = x - clampf(x, ks[k], ks[k + 1])
				var iv: float = 1.0 - (du * du + w * w) / (ks[k + 2] * ks[k + 2])
				if iv > 0.0:
					deep = maxf(deep, ks[k + 3] * iv * iv)
			if x < start:
				deep *= 1.0 + (x - start) / n.behind
			if deep <= 0.0:
				continue
			var y: float = minf(c.lie_at(x, n.lie) if eased else n.lie, deep)
			y = -(y * minf(back / n.lip, 1.0) + (deep - y) * clampf((rear - x) / fall, 0.0, 1.0))
			if share < 1.0:
				y = lerpf(-to.depth_at(x, w) if to != null else 0.0, y, share)
			if y < g[q]:
				h[q] += y - g[q]
				g[q] = y
				_dug_deeper(cc, q, -y)
				any = true
	spend((rc[2] - rc[0] + 1) * (rc[3] - rc[1] + 1) * RenderLook.TILE_STEADY_CUT_US)
	if any:
		if not _pl.has(key):
			_pl[key] = [slot, _hs[slot], _gs[slot], _cs[slot]]
		_hs[slot] = h
		_gs[slot] = g
		_cs[slot] = cc


## What stands where the ground is to open in this tick, each with how far along he has to be for the front edge to take it. Asked once a tick (it looks at all that stands on those tiles).
func _plough_things(c: RenderPlough.Slide, s: float, n: RenderPlough.Shape, p0: Vector3, along: Vector3, side: Vector3, at: float) -> void:
	c.things.clear()
	var keys: Dictionary = {}
	var lead: float = n.edge_at(c.end - s)
	for x in [c.lo - c.half, 0.5 * (c.lo + s), s + lead]:
		for w in [-c.half, 0.0, c.half]:
			keys[key_at((p0 + (along * (float(x) - at) + side * float(w)) / R).normalized(), RenderLook.TILE_GROOVE_LEVEL)] = true
	for key in keys:
		var on: Array = _stand_by.get(key, [])
		spend(on.size())
		for e in on:
			if int(e[1]) < 0:
				continue
			var d: Vector3 = (e[4] as Vector3) - p0
			var w: float = absf(d.dot(side)) * R
			if w >= c.half:
				continue
			var x: float = at + d.dot(along) * R
			if x > s + lead or x < c.lo - c.half or -c.depth_at(x, w) >= STAND_LEFT:
				continue
			c.things.append([x - lead, e])


## ... and in the frame the edge is at it, it goes from the picture, as World's own trench will take it for good (_stand_cut).
func _plough_take(c: RenderPlough.Slide, s: float) -> void:
	for v in c.things:
		var e: Array = v[1]
		if float(v[0]) > s or int(e[1]) < 0:
			continue
		var mm: MultiMesh = e[0]
		if not _pl_out.has(mm):
			_pl_out[mm] = {}
		var o: Dictionary = _pl_out[mm]
		if o.has(int(e[1])):
			continue
		var t: Transform3D = mm.get_instance_transform(int(e[1]))
		o[int(e[1])] = [t, e]
		t.basis = t.basis.scaled(Vector3.ZERO)
		mm.set_instance_transform(int(e[1]), t)


## Tile k as a draft: the finest wider tile's own ground at this one's points, so nothing changes on screen but the grooves then cut into it. It stands till no view looks at it (fill): the whole tile's
## finer relief would shift the ground beside the trench by up to 90 units in one frame. False where it can't be: water, or no wider tile.
## later: for the set in hand, from the wider tiles as they'll be in it, kept till it's shown (_ready_d).
func _draft(k: int, later: bool = false) -> bool:
	var f: int = k & 7
	var L: int = (k >> 3) & 7
	var i: int = (k >> 6) & 511
	var j: int = (k >> 15) & 511
	var lay: int = -1
	var up: int = 0
	while lay < 0 and up < L:
		up += 1
		lay = int(_layer.get(key_of(f, L - up, i >> up, j >> up), -1))
	var slot: int = int(_layer.get(k, -1))   # (it is one already: the wider tile it's a copy of is better now)
	if slot < 0 and lay >= 0:
		slot = _free_slot(k)
	if slot < 0 or lay < 0 or slot == lay:
		return false
	var wk: int = key_of(f, L - up, i >> up, j >> up)
	var as_: Array = _as_shown(lay)
	var wd: Array = _ready_d.get(wk, []) if later else []   # (the wider tile is a draft of this set too)
	if later and _ready_d.has(wk) and wd.is_empty():
		return false
	if later and _ready.has(wk):
		as_ = _ready[wk]
	elif not wd.is_empty():
		as_ = [wd[3], PackedFloat32Array(), wd[4], wd[5]]
	if not wd.is_empty() and _tops_next.has(wk):   # a copy of a copy with water
		_wet_codes(_tops_next[wk], wd[3], wd[4])
		as_ = [wd[3], _wets_in(wd[4]), wd[4], wd[5]]
	var shown: PackedFloat32Array = as_[0]   # (as it's drawn, its grooves in it: the water's top is told from that)
	var damp: bool = false
	var wide_bare: Dictionary = wd[2] if not wd.is_empty() else _unburnt.get(wk, {})
	_near_hide = _hide_job if later else _hide_all
	_near_back = _back_job if later else _back_all
	var hs: PackedFloat32Array = as_[0]
	var gs: PackedFloat32Array = as_[3]
	if not gs.is_empty():   # the wider tile's ground without its grooves: they're cut again here, at these points
		hs = hs.duplicate()
		for q in range(TEX * TEX):
			hs[q] -= gs[q]
	var cs: PackedByteArray = as_[2]
	var ws: PackedFloat32Array = as_[1]
	var near: PackedInt32Array = _tile_grooves(k)
	_near_hide = {}
	_near_back = {}
	var bare: Dictionary = {}   # the burns the wider tile doesn't have: too coarse to hold one, or a draft without it itself. Copied again from such a one, those it has shown since stay
	if L - up < RenderLook.TILE_GROOVE_LEVEL or not wide_bare.is_empty():
		for r in near:
			if int(_S.store[r * WorldStore.STRIDE]) == WorldStore.KIND_SCORCH:
				if wide_bare.has(r) if not wide_bare.is_empty() else (not _drafts.has(k) or (_unburnt.get(k, {}) as Dictionary).has(r)):
					bare[r] = true
	var part: float = 1.0 / float(1 << up)
	var a_at: float = float(i * CELLS) * part - float((i >> up) * CELLS) + 1.0   # this tile's first point, in the wider one's
	var b_at: float = float(j * CELLS) * part - float((j >> up) * CELLS) + 1.0
	var h := PackedFloat32Array()
	var c := PackedByteArray()
	h.resize(TEX * TEX)
	c.resize(TEX * TEX * 4)
	var burn: PackedFloat32Array = _burn_under(wk, near, bare, PackedInt32Array([int(a_at - part), int(b_at - part), int(a_at + float(CELLS + 1) * part) + 1, int(b_at + float(CELLS + 1) * part) + 1]))
	# a stopped body's heap (RenderSlideHeap) is laid on at this tile's own points, as the grooves are: the wider one's are too far apart to hold its shape, so what they have of it (its byte says) comes off first
	var laid: Array = _heaps_on(k)
	var hid: Array = [_hide, _back]   # (the job's, given back below)
	_hide_use(_hide_job if later else _hide_all, _back_job if later else _back_all)
	if not _hide_heaps.is_empty():
		laid = laid.filter(func(b) -> bool: return not _hide.has(b.k))
	var wide_on: PackedFloat32Array = hs if later and not laid.is_empty() and not keep_as_before else PackedFloat32Array()   # ... and as it's drawn, its heaps on it
	var heap := PackedFloat32Array()
	if not laid.is_empty() and not _drafts.has(wk):
		heap.resize(TEX * TEX)
		for q in range(TEX * TEX):
			var by_: int = cs[q * 4 + 3]
			heap[q] = float(191 - by_) * RUB_STEP if by_ >= 128 and by_ < 192 else 0.0
	elif not laid.is_empty():
		hs = _drafts[wk] if wd.is_empty() else wd[0]
	var top := PackedFloat32Array()
	if not laid.is_empty():
		top.resize(TEX * TEX)
	var g := PackedFloat32Array()   # what the burns dig here, by the same triangles: the ground on screen has it. Read at these points alone, ten burns of a beam took 3 ms
	g.resize(TEX * TEX)
	var col := PackedInt32Array()
	var colf := PackedFloat32Array()
	for a in range(TEX):
		var ga: float = a_at + float(a - 1) * part
		col.append(clampi(int(ga), 0, TEX - 2))
		colf.append(ga - float(col[a]))
	var p: int = 0
	for b in range(TEX):
		var gb: float = b_at + float(b - 1) * part
		var b0: int = clampi(int(gb), 0, TEX - 2)
		var fb: float = gb - float(b0)
		for a in range(TEX):
			var fa: float = colf[a]
			var q: int = b0 * TEX + col[a]
			var y: float   # the wider tile's own triangles, as height_at reads them
			if fa + fb <= 1.0:
				y = hs[q] + fa * (hs[q + 1] - hs[q]) + fb * (hs[q + TEX] - hs[q])
			else:
				y = hs[q + TEX + 1] + (1.0 - fa) * (hs[q + TEX] - hs[q + TEX + 1]) + (1.0 - fb) * (hs[q + 1] - hs[q + TEX + 1])
			if not burn.is_empty():
				if fa + fb <= 1.0:
					g[p] = burn[q] + fa * (burn[q + 1] - burn[q]) + fb * (burn[q + TEX] - burn[q])
				else:
					g[p] = burn[q + TEX + 1] + (1.0 - fa) * (burn[q + TEX] - burn[q + TEX + 1]) + (1.0 - fb) * (burn[q + 1] - burn[q + TEX + 1])
			var by: int = q + (1 if fa >= 0.5 else 0) + (TEX if fb >= 0.5 else 0)
			if y < 0.0 or (not ws.is_empty() and (ws[by] > 0.0 or ws[q] > 0.0)):
				if not (copies_wet and wet_deep):
					_hide_use(hid[0], hid[1])
					return false
				damp = true
			h[p] = y
			c.encode_u32(p * 4, (cs.decode_u32(by * 4) & 0xFFFFFF1F) | (0xFF000000 if cs[by * 4 + 3] <= 128 else 0))   # its country and its rubble, not its grooves' depth
			if g[p] < 0.0:
				_dug_deeper(c, p, -g[p])
			if not laid.is_empty():
				if not heap.is_empty():
					h[p] -= heap[q] + fa * (heap[q + 1] - heap[q]) + fb * (heap[q + TEX] - heap[q]) if fa + fb <= 1.0 else heap[q + TEX + 1] + (1.0 - fa) * (heap[q + TEX] - heap[q + TEX + 1]) + (1.0 - fb) * (heap[q + 1] - heap[q + TEX + 1])
				var here: Vector3 = _point_dir(k, a - 1, b - 1)
				var rub: float = _heap_here(here.x, here.y, here.z, laid) if RenderSlideHeap.over(laid, here, R) else 0.0
				top[p] = maxf(0.0, -rub)
				if rub < 0.0 or (c[p * 4 + 3] >= 128 and c[p * 4 + 3] < 192):
					c[p * 4 + 3] = _mark_byte(minf(rub, 0.0), -g[p])
					_fine_note(c, p, -g[p])
			p += 1
	spend(TEX * TEX * RenderLook.TILE_STEADY_DRAFT_US * (2 if damp else 1))
	_hide_use(hid[0], hid[1])
	if damp:
		(_tops_next if later else _draft_tops)[k] = _tops_on(shown, cs, a_at, b_at, part)
	else:
		(_tops_next if later else _draft_tops).erase(k)
	if later:
		var ground: PackedFloat32Array = h.duplicate()
		if not top.is_empty():
			for q in range(TEX * TEX):
				h[q] += top[q]
		var cut := PackedFloat32Array()
		if not burn.is_empty():
			cut.resize(TEX * TEX)
		var still: bool = false
		var heaps_only: bool = _only_heaps()
		if heaps_only or _set_takes():
			still = grooves_keep and _set_gone.is_empty() and int(_draft_of.get(k, -1)) == L - up and (heaps_only or not keep_as_before)
			heap_cuts += 0 if still or not heaps_only else near.size()
			crater_cuts += 0 if still or heaps_only else near.size()
		if still:   # a heap changes no groove, and what a crater takes of them is gone from the tile on show since the blow's own frame (_bowl_takes): they're taken as the draft has them, and none is cut again (a beam's line and three trenches took up to 17 frames)
			var had: PackedFloat32Array = _gs[slot]
			for q in range(TEX * TEX):
				g[q] = had[q] if had.size() == TEX * TEX else 0.0
				h[q] += g[q]
				if g[q] < 0.0:
					_dug_deeper(c, q, -g[q])
			near = PackedInt32Array()
			cut = PackedFloat32Array()
		var keep: Array = []
		if copies_keep and _set_gone.is_empty() and int(_draft_of.get(k, -1)) == L - up and WorldCraters.globeCutOnly():
			var room := PackedFloat32Array()   # at the points it shares with the wider tile, how far the two may be apart (0: no such point). A heap was taken off by its note, in whole steps
			room.resize(TEX * TEX)
			for b in range(TEX):
				var gb: float = b_at + float(b - 1) * part
				for a in range(TEX):
					var ga: float = a_at + float(a - 1) * part
					if ga == floorf(ga) and gb == floorf(gb):
						room[b * TEX + a] = NOTE_ROOM + (RUB_STEP if not heap.is_empty() and heap[int(gb) * TEX + int(ga)] > 0.0 else 0.0)
			var deep: PackedFloat32Array = (_draft_dug.get(k, PackedFloat32Array()) as PackedFloat32Array).duplicate()
			deep.resize(TEX * TEX)
			var outer := PackedFloat32Array()   # its outermost points where a heap lies: on the wider tile's lines as they're drawn, so less what the heap adds here
			if not wide_on.is_empty():
				outer = ground.duplicate()
				for b in range(1, CELLS + 2):
					for a in range(1, CELLS + 2):
						if a == 1 or a == CELLS + 1 or b == 1 or b == CELLS + 1:
							outer[b * TEX + a] = _on_lines(wide_on, a_at + float(a - 1) * part, b_at + float(b - 1) * part) - top[b * TEX + a]
			keep = [0, ground.duplicate(), deep, room, outer]
		_half = [k, [ground, L - up, bare, h, c, g, PackedFloat32Array()], top, near.duplicate(), 0, cut, keep, still]
		return true
	if _job_key == k:   # it was being made whole
		_job_key = -1
		_job_due = false
		_job_dirty = PackedInt32Array()
		_job_dirty_by = []
	if not _held.is_empty() and int(_held["k"]) == k:
		_held = {}
	if bare.is_empty():
		_unburnt.erase(k)
	else:
		_unburnt[k] = bare
	_drafts[k] = h
	_draft_of[k] = L - up
	_draft_dug.erase(k)
	drafts_made += 1
	var y: PackedFloat32Array = h.duplicate()
	_draft_cut(k, y, top, burn, near, g, c, bare)
	if damp:
		_wet_codes(_draft_tops[k], y, c)
	_draft_in(k, slot, y, c, g)
	_unready(k)
	if together:
		_set_join(k)
	return true


## The heaps and grooves on a draft's copied ground y (its burns are in g already).
func _draft_cut(k: int, y: PackedFloat32Array, top: PackedFloat32Array, burn: PackedFloat32Array, near: PackedInt32Array, g: PackedFloat32Array, c: PackedByteArray, bare: Dictionary) -> void:
	var h: PackedFloat32Array = y.duplicate()
	if not top.is_empty():
		for q in range(TEX * TEX):
			y[q] += top[q]
	if burn.is_empty():
		_grooves_into(k, _whole(), near, y, g, c, bare)   # every groove there is on it
	else:
		var cut := PackedFloat32Array()   # (apart: a newer bowl takes of a trench what it took of the burn already)
		cut.resize(TEX * TEX)
		_grooves_into(k, _whole(), near, y, cut, c, {}, true)
		for q in range(TEX * TEX):
			g[q] = minf(g[q], cut[q])
			y[q] = h[q] + g[q] + (top[q] if not top.is_empty() else 0.0)


## Are the set's marks craters and heaps alone, and have the tiles on show given up already what the craters take of the grooves (_bowl_takes)? (A trench or a burn in it is a groove itself.)
func _set_takes() -> bool:
	if old_cut or not take_now or not WorldTrench.cutsFromFloor():
		return false
	for r in _set_recs:
		if int(_S.store[int(r) * WorldStore.STRIDE]) not in [WorldStore.KIND_HEAP, WorldStore.KIND_CRATER]:
			return false
	return not _set_recs.is_empty()


## Is point a, b in one of these boxes?
static func _in_boxes(boxes: Array, a: int, b: int) -> bool:
	for box in boxes:
		if a >= box[0] and a <= box[2] and b >= box[1] and b <= box[3]:
			return true
	return false


## A height on a tile's own triangles, at a place in its points.
static func _on_lines(ys: PackedFloat32Array, ga: float, gb: float) -> float:
	var a0: int = clampi(int(ga), 0, TEX - 2)
	var b0: int = clampi(int(gb), 0, TEX - 2)
	var fa: float = ga - float(a0)
	var fb: float = gb - float(b0)
	var q: int = b0 * TEX + a0
	if fa + fb <= 1.0:
		return ys[q] + fa * (ys[q + 1] - ys[q]) + fb * (ys[q + TEX] - ys[q])
	return ys[q + TEX + 1] + (1.0 - fa) * (ys[q + TEX] - ys[q + TEX + 1]) + (1.0 - fb) * (ys[q + 1] - ys[q + TEX + 1])


## Is there nothing but heaps in the set in hand?
func _only_heaps() -> bool:
	for r in _set_recs:
		if int(_S.store[int(r) * WorldStore.STRIDE]) != WorldStore.KIND_HEAP:
			return false
	return not _set_recs.is_empty()


## The set's draft in hand, cut as _draft_cut does, a groove at a time while the frame's time lasts: sixteen of a beam's line took 2 ms at once.
func _draft_on(t0: int, budget_us: int) -> void:
	if not (_half[6] as Array).is_empty() and not _draft_keep(t0, budget_us):
		return
	var k: int = _half[0]
	var e: Array = _half[1]
	var top: PackedFloat32Array = _half[2]
	var near: PackedInt32Array = _half[3]
	var cut: PackedFloat32Array = _half[5]
	var burnt: bool = not cut.is_empty()
	var y: PackedFloat32Array = e[3]
	var g: PackedFloat32Array = e[5]
	while int(_half[4]) < near.size():
		var q: int = _half[4]
		_grooves_into(k, _whole(), near.slice(q, q + 1), y, cut if burnt else g, e[4], {} if burnt else e[2], burnt)
		_half[4] = q + 1
		if q + 1 < near.size() and clock_us() - t0 > budget_us:
			return
	_half = []
	if not _drafts.has(k):
		return   # (let go meanwhile)
	if burnt:
		var ground: PackedFloat32Array = e[0]
		for q in range(TEX * TEX):
			g[q] = minf(g[q], cut[q])
			y[q] = ground[q] + g[q] + (top[q] if not top.is_empty() else 0.0)
	e[3] = y
	e[5] = g
	_ready_d[k] = e
	_unpacked[k] = true


## (copies_keep) The set's draft in hand keeps the ground it has, and the set's new craters' level floors dig it at its own points, by the sum the card has drawn there since the blow (floor_lift): then nothing moves
## when the tiles take them over. Copied again from the wider tile, whose points lie twice as far apart, it ran straight where the floor bends, up to 33 units off (docs/rendering/pending/blow-rims/README.md).
## Some rows a frame. False: not done yet. Where the two share a point they must agree, or it's copied again as ever: a mark taken back, a crater without a place among the floors, whatever else changed there.
## Its outermost points stay on the wider tile's lines, as copied: the tile beside it may be that wide, and nothing may open between them.
func _draft_keep(t0: int, budget_us: int) -> bool:
	var k: int = _half[0]
	var e: Array = _half[1]
	var at: Array = _half[6]
	if not _drafts.has(k):   # (let go meanwhile)
		_half[6] = []
		return true
	var was: PackedFloat32Array = _drafts[k]
	var copied: PackedFloat32Array = e[0]
	var h: PackedFloat32Array = at[1]
	var deep: PackedFloat32Array = at[2]
	var room: PackedFloat32Array = at[3]
	var outer: PackedFloat32Array = at[4]
	var on: PackedFloat32Array = _half[2] if not keep_as_before else PackedFloat32Array()   # its heaps, at its own points
	var all: Array = floors
	floors = floors.filter(func(f: Array) -> bool: return _set_recs.has(f[0]))
	var boxes: Array = []   # the points each new floor can reach: beyond its fade it moves nothing (floor_lift)
	for e_ in floors:
		boxes.append(_reach_rect(k, _reach_ring(e_[1], e_[1], R / float(e_[2]) * WorldCraters.globeFlattenFade())) if keep_floor != 1 else _whole())
	var agree: bool = true
	var b: int = at[0]
	while agree and b < TEX:
		var worked: int = 0
		for a in range(TEX):
			var p: int = b * TEX + a
			var y: float = was[p]
			if _in_boxes(boxes, a, b):
				worked += 1
				if keep_floor != 2 or a != (boxes[0][0] + boxes[0][2]) / 2 or b != (boxes[0][1] + boxes[0][3]) / 2:
					y += floor_lift(_point_dir(k, a - 1, b - 1), y, deep[p], true)
			var up: float = copied[p] - y   # (higher by no more than the heap here: that's the heap. The wider tile's note of it is lost where a groove was cut or it's under 1.5 units, _mark_byte; and no other mark raises ground)
			if room[p] > 0.0 and absf(up) > room[p] and (up < 0.0 or on.is_empty() or up > on[p] + room[p]):
				agree = false
				break
			if (a == 1 or a == CELLS + 1 or b == 1 or b == CELLS + 1) and not copies_loose:
				y = copied[p] if outer.is_empty() else outer[p]
			deep[p] = maxf(0.0, deep[p] + was[p] - y)
			h[p] = y
		b += 1
		floor_points += worked
		spend(TEX * RenderLook.TILE_STEADY_DRAFT_US + worked * RenderLook.TILE_STEADY_QUICK_US)
		if clock_us() - t0 > budget_us:
			break
	floors = all
	if agree and b < TEX:
		_half[6] = [b, h, deep, room, outer]
		return false
	_half[6] = []
	if not agree:
		copies_again += 1
		return true
	copies_kept += 1
	var top: PackedFloat32Array = _half[2]
	var c: PackedByteArray = e[4]
	e[0] = h
	e[3] = h.duplicate()
	for p in range(TEX * TEX):
		if not top.is_empty():
			e[3][p] += top[p]
		if _half[7]:   # (its grooves as they were)
			e[3][p] += e[5][p]
		_dug_deeper(c, p, deep[p])
	e[4] = c
	e[6] = deep
	return true


## Tile k's draft was let go or made anew: what the set in hand had made of it isn't it.
func _unready(k: int) -> void:
	_ready_d.erase(k)
	if not _half.is_empty() and int(_half[0]) == k:
		_half = []


## A draft into its layer with the job's own hands, which a job may be holding.
func _draft_in(k: int, slot: int, y: PackedFloat32Array, c: PackedByteArray, g: PackedFloat32Array) -> void:
	var was: Array = [_job_key, _job_h, _job_t, _job_c, _job_g, _job_any_wet]
	_job_key = k
	_job_h = y
	_job_t = _wets_in(c) if _draft_tops.has(k) else PackedFloat32Array()
	_job_c = c
	_job_g = g
	_job_any_wet = _draft_tops.has(k)
	_put(slot)
	_off_tile(k, _whole())
	_job_key = was[0]
	_job_h = was[1]
	_job_t = was[2]
	_job_c = was[3]
	_job_g = was[4]
	_job_any_wet = was[5]


## The water's top at a copy's points: the wider tile's sheet as the card draws it (water.gdshaderinc: h + wet at a corner with water, sea level at one without), on the same triangles. NAN where no corner has any.
func _tops_on(hs: PackedFloat32Array, cs: PackedByteArray, a_at: float, b_at: float, part: float) -> PackedFloat32Array:
	var ts := PackedFloat32Array()
	var any := PackedFloat32Array()
	ts.resize(TEX * TEX)
	any.resize(TEX * TEX)
	for q in range(TEX * TEX):
		var w: float = _wet_in(cs, q)
		ts[q] = hs[q] + w if w != 0.0 else 0.0
		any[q] = 1.0 if w != 0.0 else 0.0
	var out := PackedFloat32Array()
	out.resize(TEX * TEX)
	for b in range(TEX):
		for a in range(TEX):
			var ga: float = a_at + float(a - 1) * part
			var gb: float = b_at + float(b - 1) * part
			out[b * TEX + a] = _on_lines(ts, ga, gb) if _on_lines(any, ga, gb) > 0.0 else NAN
	return out


## The water over (or, below 0, under) the ground y at a copy's point q. Never so little that it reads as none: the top would drop to the sea's.
static func _wet_under(tops: PackedFloat32Array, q: int, y: float) -> float:
	if is_nan(tops[q]):
		return 0.0
	var w: float = tops[q] - y
	return w if absf(w) >= 0.5 * wet_step else (0.5 * wet_step if w >= 0.0 else -0.5 * wet_step)


## ... into the points' two bytes, for the ground h as it is now.
static func _wet_codes(tops: PackedFloat32Array, h: PackedFloat32Array, c: PackedByteArray) -> void:
	for q in range(TEX * TEX):
		var v: int = wet_code(_wet_under(tops, q, h[q]))
		c[q * 4 + 1] = v & 255
		c[q * 4 + 2] = v >> 8


## ... and out of them (wet_code back).
static func _wet_in(c: PackedByteArray, q: int) -> float:
	var v: int = c[q * 4 + 1] | (c[q * 4 + 2] << 8)
	return float(v if v < 32768 else 32768 - v) * wet_step


static func _wets_in(c: PackedByteArray) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(TEX * TEX)
	for q in range(TEX * TEX):
		out[q] = _wet_in(c, q)
	return out


## A draft's point read again (a crater or a burn came, or a rollback took a mark back): the ground copied, and what the grooves alone do to it now. The rest of the marks are the wider tile's.
func _draft_node(d: Vector3, q: int) -> Array:
	var pp: PackedFloat64Array = _parts(d.x, d.y, d.z)
	if _unburnt.has(_job_key):
		pp[1] = _groove_here(_job_key, d, _unburnt[_job_key])
	var all: float = WorldStore.combine(pp[0], pp[1], pp[2], pp[4])
	var own: float = all - WorldStore.combine(pp[0], 0.0, 0.0, pp[4])
	reads += 1
	var rub: float = _heap_here(d.x, d.y, d.z, _job_earth) if _job_heaps else 0.0
	var y: float = float((_drafts[_job_key] as PackedFloat32Array)[q]) + own + maxf(0.0, -rub)
	return [y, _job_c[q * 4] & KIND_BITS, _wet_under(_draft_tops[_job_key], q, y) if _draft_tops.has(_job_key) else 0.0, rub, maxf(0.0, pp[3] - all), own]


## Tile k came, or its ground changed: the drafts copied from it, or from one wider, are copied again in the frames to come, as the ground there would have changed without them.
func _draft_again(k: int) -> void:
	var L0: int = (k >> 3) & 7
	for d in _drafts:
		var L: int = (int(d) >> 3) & 7
		var up: int = L - L0
		if up > 0 and int(_draft_of[d]) <= L0 and not _again.has(d) and key_of(int(d) & 7, L0, ((int(d) >> 6) & 511) >> up, ((int(d) >> 15) & 511) >> up) == k:
			_again.append(d)


## Does any view want this tile?
func _looked_at(k: int) -> bool:
	for keys in _live.values():
		if keys.has(k):
			return true
	return false


## Is this tile a part of a draft? It isn't made while the draft stands.
func _on_draft(k: int) -> bool:
	return not _drafts.is_empty() and ((k >> 3) & 7) > RenderLook.TILE_GROOVE_LEVEL and _drafts.has(key_of(k & 7, ((k >> 3) & 7) - 1, ((k >> 6) & 511) >> 1, ((k >> 15) & 511) >> 1))


## Does the tile have water for the sheet to draw?
func tile_wet(lay: int) -> bool:
	return _wet_tile[lay] != 0


## The water's top at a planet direction, or below every height if there's none: the sea, or a lake's or a river's level at the nearest node.
func water_top(d: Vector3) -> float:
	var h: float = height_at(d)
	if h < 0.0:
		return 0.0
	var ad := Vector3(absf(d.x), absf(d.y), absf(d.z))
	var f: int
	if ad.x >= ad.y and ad.x >= ad.z:
		f = 0 if d.x > 0.0 else 1
	elif ad.y >= ad.z:
		f = 2 if d.y > 0.0 else 3
	else:
		f = 4 if d.z > 0.0 else 5
	var fc: Array = FACES[f]
	var w: float = (fc[0] as Vector3).dot(d)
	var s: float = atan((fc[1] as Vector3).dot(d) / w) / (PI / 4.0)
	var t: float = atan((fc[2] as Vector3).dot(d) / w) / (PI / 4.0)
	for L in [4, 3, 2, 1]:
		var n: int = level_n(L)
		var ps: float = (s + 1.0) * 0.5 * float(n)
		var pt: float = (t + 1.0) * 0.5 * float(n)
		var i: int = clampi(int(ps), 0, n - 1)
		var j: int = clampi(int(pt), 0, n - 1)
		var lay: int = int(_layer.get(key_of(f, L, i, j), -1))
		if lay >= 0:
			var ws: PackedFloat32Array = _wets[lay]
			if ws.is_empty():
				return -1.0e9
			var q: int = clampi(int((pt - float(j)) * float(CELLS) + 1.5), 0, TEX - 1) * TEX + clampi(int((ps - float(i)) * float(CELLS) + 1.5), 0, TEX - 1)
			return float((_hs[lay] as PackedFloat32Array)[q]) + ws[q] if ws[q] != 0.0 else -1.0e9   # the node's own ground and depth, as the sheet draws them
	return -1.0e9


## Does the tile just stored lie on the fighters' line? Only then can the lift's table change.
func _job_on_line() -> bool:
	var n: int = level_n((_job_key >> 3) & 7)
	var c: Vector3 = node_dir(_job_key & 7, n, (_job_key >> 6) & 511, (_job_key >> 15) & 511, CELLS / 2, CELLS / 2)
	if not field_world:
		return true
	var d: float = absf(c.dot(_off_axis)) * R
	return d < edge() / float(n)


## The drawn ground at a planet direction: the same triangles as the mesh (the mesh's own diagonal), on the finest tile there (or the finest up to a level). A new
## crater's level floor (floors) is whole here from its first frame, as its bowl is in WorldStore.bowlsAt, which is added to this wherever both are wanted; only the mesh's own twin has them as open as they're drawn (layer_floor).
func height_at(d: Vector3, finest: int = LEVELS - 1) -> float:
	var ad := Vector3(absf(d.x), absf(d.y), absf(d.z))
	var f: int
	if ad.x >= ad.y and ad.x >= ad.z:
		f = 0 if d.x > 0.0 else 1
	elif ad.y >= ad.z:
		f = 2 if d.y > 0.0 else 3
	else:
		f = 4 if d.z > 0.0 else 5
	var fc: Array = FACES[f]
	var w: float = (fc[0] as Vector3).dot(d)
	var s: float = atan((fc[1] as Vector3).dot(d) / w) / (PI / 4.0)
	var t: float = atan((fc[2] as Vector3).dot(d) / w) / (PI / 4.0)
	for L in range(finest, -1, -1):
		var n: int = level_n(L)
		var ps: float = (s + 1.0) * 0.5 * float(n)
		var pt: float = (t + 1.0) * 0.5 * float(n)
		var i: int = clampi(int(ps), 0, n - 1)
		var j: int = clampi(int(pt), 0, n - 1)
		var lay: int = int(_layer.get(key_of(f, L, i, j), -1))
		if lay >= 0:
			var ga: float = (ps - float(i)) * float(CELLS) + 1.0
			var gb: float = (pt - float(j)) * float(CELLS) + 1.0
			var a0: int = clampi(int(ga), 0, TEX - 2)
			var b0: int = clampi(int(gb), 0, TEX - 2)
			var fa: float = ga - float(a0)
			var fb: float = gb - float(b0)
			var hs: PackedFloat32Array = _hs[lay]
			var q: int = b0 * TEX + a0
			_at_lay = lay if L >= RenderLook.TILE_GROOVE_LEVEL else -1
			_at_any = lay
			_at_q = q
			_at_a = fa
			_at_b = fb
			var y: float
			if fa + fb <= 1.0:
				y = hs[q] + fa * (hs[q + 1] - hs[q]) + fb * (hs[q + TEX] - hs[q])
			else:
				y = hs[q + TEX + 1] + (1.0 - fa) * (hs[q + TEX] - hs[q + TEX + 1]) + (1.0 - fb) * (hs[q + 1] - hs[q + TEX + 1])
			if L > 0 and not floors.is_empty():
				y += _floor_at(d, y, lay, q, fa, fb, true)
			return y
	return 0.0


var _at_any: int = -1   # the layer height_at read last, whatever its level
var bare_pal: int = 0   # the palette column at the place bare_at read last (RenderBiomeLook)


## The drawn ground at a planet direction as it was before anything dug it: height_at's own triangles, from the heights each tile keeps without its marks (_bs; a draft's, the wider tile's it was copied from;
## a tile no mark reached, its own). For a building's footing, which goes by the lot it was built on (RenderCollapse.footing).
func bare_at(d: Vector3) -> float:
	_at_any = -1
	height_at(d)
	if _at_any < 0:
		return 0.0
	var q: int = _at_q
	bare_pal = int((_cs[_at_any] as PackedByteArray)[q * 4])
	var hs: PackedFloat32Array = _bs[_at_any]
	if hs.is_empty():
		hs = _drafts.get(_keys[_at_any], _hs[_at_any])
	if _at_a + _at_b <= 1.0:
		return hs[q] + _at_a * (hs[q + 1] - hs[q]) + _at_b * (hs[q + TEX] - hs[q])
	return hs[q + TEX + 1] + (1.0 - _at_a) * (hs[q + TEX] - hs[q + TEX + 1]) + (1.0 - _at_b) * (hs[q + 1] - hs[q + TEX + 1])


## A planet direction's place on the match's first line, x along it and z in depth: dir_at the other way round.
func line_place(d: Vector3) -> Vector2:
	return Vector2(fposmod(float(_S.frame0.x0) + atan2(d.dot(_t0), d.dot(_p0)) * R, SimConst.W), asin(clampf(d.dot(_s0), -1.0, 1.0)) * R)


## How far the grooves dug the ground at the place height_at read last, 0 where its tile is too coarse to hold one: from the tile's own points, so it's the trench as it's drawn.
func dug_there() -> float:
	if _at_lay < 0 or (_gs[_at_lay] as PackedFloat32Array).is_empty():
		return 0.0
	var g: PackedFloat32Array = _gs[_at_lay]
	var q: int = _at_q
	if _at_a + _at_b <= 1.0:
		return -(g[q] + _at_a * (g[q + 1] - g[q]) + _at_b * (g[q + TEX] - g[q]))
	return -(g[q + TEX + 1] + (1.0 - _at_a) * (g[q + TEX] - g[q + TEX + 1]) + (1.0 - _at_b) * (g[q + 1] - g[q + TEX + 1]))


## The water's top at the place height_at read last: a lake's, a river's or a filled hole's level at the corners of its cell, the highest of them; -1.0e9 where none is wet. (The sea's is 0, which its
## reader has already.) All four corners, not the nearest one: at a shore the nearest may be dry while the ground there is under the level. A tile too coarse for height_at to remember is asked by water_top.
func top_there(d: Vector3) -> float:
	if _at_lay < 0:
		return water_top(d)
	var ws: PackedFloat32Array = _wets[_at_lay]
	if ws.is_empty():
		return -1.0e9
	var hs: PackedFloat32Array = _hs[_at_lay]
	var top: float = -1.0e9
	for q in [_at_q, _at_q + 1, _at_q + TEX, _at_q + TEX + 1]:
		if ws[q] > 0.0:
			top = maxf(top, hs[q] + ws[q])
	return top


## The body offset's table, for the columns round x: drawn ground less the sim's base. A function of place alone, so what
## stands there takes the same lift whoever stands there. A few columns a frame; it uploads only if one moved.
func keep_off(x: float, budget: int) -> void:
	if field_world:
		# Another line, other ground under the same columns. The line's axis: x0 following the pair doesn't change it.
		var fr = _S.frame
		var ax := Vector3(fr.py * fr.tz - fr.pz * fr.ty, fr.pz * fr.tx - fr.px * fr.tz, fr.px * fr.ty - fr.py * fr.tx)
		if ax.dot(_off_axis) < 0.9999999 and _frame - _off_stale_at >= RenderLook.TILE_OFF_STALE_FRAMES:
			_off_axis = ax
			_off_stale_at = _frame
			stale_off()
		elif ax == _off_axis_was and (ax - _off_axis).length() > 1.0e-6:
			_off_axis = ax   # the line has come to rest short of the last step above
			stale_off()
		_off_axis_was = ax
		# A new mark's own columns, for any that no tile's re-bake covers (a tile baked again has its columns read again as it's done, _off_tile).
		if not _off_late.is_empty() and ((_rebake.is_empty() and _held.is_empty() and _job_key < 0 and (not _set_open or _set_todo.is_empty())) or _frame - int(_off_late[0][0]) > RenderLook.TILE_OFF_LATE):
			for e in _off_late:
				_off_again(int(e[1]), int(e[2]))
			_off_late.clear()
	# The columns under every body first, whatever the budget: a fighter never stands on a column the table hasn't read
	# (the start, a finer tile, the line turning), or his feet are drawn on the table's last value (A1 clipping).
	_bodies_off()
	var c0: int = int(floor(x / SimConst.COL)) - OFF_N / 2
	var done: int = 0
	for q in range(OFF_REACH if _off_open or c0 != _off_c0 else 0):
		# Outward from the middle: the columns at the feet first.
		var k: int = OFF_N / 2 + (q + 1) / 2 * (1 if q % 2 == 0 else -1)
		if not _off_read(posmod(c0 + k, SimConst.NC)):
			continue
		done += 1
		if done >= budget:
			break
	_off_open = done >= budget
	_off_c0 = c0
	if _off_dirty:
		_off_dirty = false
		_off_img.set_data(OFF_N, 1, false, Image.FORMAT_RGF, _off.to_byte_array())
		off_tex.update(_off_img)


## A part baked again goes into its tile as the tile is stored now: what was stored since the part began (another rebake's nodes)
## stays, and only the nodes the part read are new. False if none of them came out other than it was.
func _part_into(slot: int) -> bool:
	if _job_by != null and _job_reads == 0:
		return false
	var hh: PackedFloat32Array = (_hs[slot] as PackedFloat32Array).duplicate()
	var ws: PackedFloat32Array = _wets[slot]
	var tt := PackedFloat32Array()
	if ws.is_empty():
		tt.resize(TEX * TEX)
	else:
		tt = ws.duplicate()
	var cc: PackedByteArray = (_cs[slot] as PackedByteArray).duplicate()
	var gg: PackedFloat32Array = (_gs[slot] as PackedFloat32Array).duplicate()
	if gg.is_empty():
		gg.resize(TEX * TEX)
	var new: bool = false
	for b in range(_job_rect[1], _job_rect[3] + 1):
		for a in range(_job_rect[0], _job_rect[2] + 1):
			var q: int = b * TEX + a
			if _job_read[q] == 0:
				continue
			gg[q] = _job_g[q]
			if hh[q] != _job_h[q] or tt[q] != _job_t[q]:
				hh[q] = _job_h[q]
				tt[q] = _job_t[q]
				new = true
			for e in range(4):
				if cc[q * 4 + e] != _job_c[q * 4 + e]:
					cc[q * 4 + e] = _job_c[q * 4 + e]
					new = true
	if not new:
		return false
	_job_h = hh
	_job_g = gg
	_job_t = tt
	_job_c = cc
	_job_was_wet = _wet_tile[slot] != 0
	return true


## The store's new records: a groove (scorch, trench) or a crater asks again for every tile it reaches at level 1 and finer,
## over its whole footprint (a half width either way of its point or segment; a crater: its reach). A crater too, since the
## tiles take the grooves less the craters' sum. After a rollback, the records taken back ask too, and those in their place.
func _marks_ask() -> void:
	var n: int = int(_S.storeN)
	var late: bool = _late_ask(n)
	if n == _marks_n and int(_S.storeHash) == _marks_hash:
		if together:
			if late:
				_hides()
			_set_begin()
		return
	var c: int = RenderLineMarks.same(_S.store, _marks_was, mini(n, _marks_n))
	if c < _marks_n:   # (a tile that waits with a mark in it that never was goes)
		for k in _door.keys():
			if int(_door[k][1]) > c:
				_door.erase(k)
	if c < _marks_n:   # (taken back by a rollback: what waits to be cut asks again below, by its new place)
		_first_n = _cuts.slice(0, _first_n).filter(func(q: int) -> bool: return q < c).size()
		_cuts = _cuts.filter(func(q: int) -> bool: return q < c)
	var gone: Array = []
	if together and c < _marks_n:
		if not _half.is_empty():
			_set_drafts.push_front(_half[0])   # (copied afresh: some of its grooves may be gone)
			_half = []
		_set_drop(c)
		_craters = _below(_craters, c)
		_heaps_at = _below(_heaps_at, c)
		_holds = _below(_holds, c)
	if together:
		_moves_ask(c)
	for k in range(c, _marks_n):
		_mark_came(_marks_was, k, true)   # taken back by a rollback (the network's two players): the ground it held comes back
		if _cuts_in(_marks_was, k * WorldStore.STRIDE):
			gone.append(k)
	if not gone.is_empty() and gone.size() <= RenderLook.TILE_CLOSE_MOST:
		for bare in _unburnt.values():
			for k in (bare as Dictionary).keys():
				if int(k) >= c:
					bare.erase(k)   # another record may take its place
		_close(_marks_was, gone, c)
		cut_all = true
	if not _took.is_empty() and c < _marks_n:
		_bowls_give(c)
	for k in range(c, n):
		if new_from >= 0 and k >= new_from and int(_S.store[k * WorldStore.STRIDE]) == WorldStore.KIND_TRENCH:
			_late.append(k)
			_skip = int(_late[0])
		else:
			_mark_came(_S.store, k)
	_marks_n = n
	_marks_hash = int(_S.storeHash)
	_marks_was = _S.store.slice(0, n * WorldStore.STRIDE)
	if together:
		_hides()
		_set_begin()


## A body skidding along is drawn up to a tick behind the match, and the match cuts his trench behind him: baked the frame it came, a piece of it opened under his feet before he was
## drawn past it, by up to 28 units, and only on the frames whose tiles were quick. So a trench is cut into the tiles from the tick after it came: whatever the fill, the picture has the trench he's
## drawn leaving. (A tile read again in that tick leaves out the first of the tick's pieces alone, the one under him: those that keep his trench deep behind him come after it, and so does a second body's.
## With the match held still on that tick (`still`) it alone waits: the slope a trench ends in is up to eight pieces in the tick he stops, and the match-over card would leave them out for as long as it's up.)
func _late_ask(n: int) -> bool:
	var left: Array = []
	var had: int = _pending.size()
	for k in _late:
		if k >= n:
			continue   # taken back by a rollback before it was drawn
		if new_from >= 0 and k >= new_from and (left.is_empty() or not still):
			left.append(k)
		else:
			_mark_came(_S.store, k)
	_late = left
	_skip = int(left[0]) if not left.is_empty() else -1
	return _pending.size() != had   # (a trench that's read with the rest of the marks)


## A new hole can fill or drain older ones it breaks into, and those they touch, far outside its own reach (WorldStore.waterMoves: which record did it to which, in the records' order, the same after a rollback).
## Each is read again with the next set, over its own width, so all the water a hit moves changes in the frame its own hole's does; so is each one a rollback gives its old water back (records from c on are gone).
func _moves_ask(c: int) -> void:
	if not WorldFill.floodOn() or not moves_on:
		return
	var now: Array = WorldStore.waterMoves(_S)
	var same: int = _moves.size()
	while same > 0 and int(_moves[same - 1][0]) >= c:
		same -= 1
		_water_ask(_marks_was, int(_moves[same][1]))
	for q in range(same, now.size()):
		_water_ask(_S.store, int(now[q][1]))
	_moves.resize(same)
	_moves.append_array(now.slice(same))


func _water_ask(store: PackedFloat64Array, k: int) -> void:
	var o: int = k * WorldStore.STRIDE
	var id: int = hash(store.slice(o, o + 9))
	if not _wet_asks.has(id):
		_wet_asks[id] = _water_mark(store, o)


## The water of the hole at place o of a store, as a mark of a set (_mark_of): as wide as the hole (WorldStore._inside), in every level that takes marks.
func _water_mark(st: PackedFloat64Array, o: int) -> Array:
	var run: bool = int(st[o]) == WorldStore.KIND_TRENCH or int(st[o]) == WorldStore.KIND_SCAR
	var a0: Vector3 = Vector3(st[o + 1], st[o + 2], st[o + 3]).normalized()
	var b0: Vector3 = Vector3(st[o + 4], st[o + 5], st[o + 6]).normalized() if run else a0
	var reach: float = float(st[o + 8]) if run else float(st[o + 4])
	var along: Vector3 = (b0 - a0) * R
	var far: float = reach * reach_scale + MARK_PAD
	return [[a0 * R, along, along.length_squared(), far * far], _reach_ring(a0, b0, reach), 1, reach, false]


## Record k came or went: its own ground, and that of the one it supersedes (not read with it, read again without it).
func _mark_came(store: PackedFloat64Array, k: int, gone: bool = false) -> void:
	var o: int = k * WorldStore.STRIDE
	var groove: bool = int(store[o]) == WorldStore.KIND_TRENCH or int(store[o]) == WorldStore.KIND_SCAR
	grooves += 1 if groove else 0
	if together and not gone:
		_note(k)
	if groove and together and WorldFill.floodOn() and float(store[o + WorldStore.O_WATER]) > WorldStore.DRY * 0.5:
		_water_ask(store, k)   # (its ground goes into the finest tiles alone, at once; its water is in the others too, and is read)
	if not gone and _cuts_in(store, o):
		if _on_own_line(store, o):
			_cuts.insert(_first_n, k)
			_first_n += 1
			return
		_cuts.append(k)   # a groove and nothing else, laid on what's there: cut at once (_cut_slice). One with a raised lip, or by the older rule, is read with the rest of the marks
		return
	var sk: int = int(store[k * WorldStore.STRIDE + WorldStore.O_SUP])
	if together:
		if int(store[o]) != WorldStore.KIND_CRACK:
			if not gone:
				_pending[k] = true
				if int(store[o]) == WorldStore.KIND_CRATER:
					_bowl_takes(k)
			elif not _pending.erase(k):
				_gone.append(store.slice(o, o + WorldStore.STRIDE))   # (one no tile had yet needs nothing: what its bowl took of the grooves is given back at once, _bowls_give)
		if sk >= 0 and sk < k:
			_gone.append(store.slice(sk * WorldStore.STRIDE, (sk + 1) * WorldStore.STRIDE))
		return
	_mark_ask(store, o)
	if sk >= 0 and sk < k:
		_mark_ask(store, sk * WorldStore.STRIDE)


## A newer bowl takes the grooves under it with it (WorldTrench.grooveKept), in the match from the tick it's dug. So do the tiles, in the frame it comes. The rest of what it does to them waits for its set, but left in
## for that long an older trench ran on through the new bowl, open to its full depth under a body thrown back along it. A tile holds what the grooves dug apart from its ground, so what's taken is put back; in the
## copies in hand too (the job, the one set aside, the set's own), or the next one shown would have it open again. What's read from here on leaves it out as well (_grooves_near, _quick_list, _parts).
static var take_now: bool = true   # tests only: false leaves the grooves till the crater's set is shown (ground_gap_check --trench-stays)
var take_us: int = 0               # what it has taken of the clock since the match began
var _took: Dictionary = {}         # the craters that took any: [middle, radius], for a rollback that takes one back (_bowls_give)

func _bowl_takes(k: int) -> void:
	if old_cut or not take_now or not WorldTrench.cutsFromFloor():
		return
	var o: int = k * WorldStore.STRIDE
	var at := Vector3(_S.store[o + 1], _S.store[o + 2], _S.store[o + 3])
	var rad: float = float(_S.store[o + 4])
	var none := PackedFloat32Array()
	var t0: int = clock_us()
	for t in _grooves_under(at.normalized(), rad, k):
		var key: int = t[0]
		var rc: PackedInt32Array = t[1]
		if _layer.has(key):
			var slot: int = int(_layer[key])
			if _take_nodes(key, at, rad, rc, _hs[slot], _gs[slot], _cs[slot], _wets[slot]):
				_took[k] = [at, rad]
				_cut_shown(key, rc)
		if _job_key == key:
			_take_nodes(key, at, rad, rc, _job_h, _job_g, _job_c, _job_t)
		if not _held.is_empty() and int(_held["k"]) == key:
			_take_nodes(key, at, rad, rc, _held["h"], _held["g"], _held["c"], none)
		if _ready.has(key):
			var e: Array = _ready[key]
			if _take_nodes(key, at, rad, rc, e[0], e[3], e[2], e[1]):
				e[6] = true
				_unpacked[key] = true
		if not (_ready_d.get(key, []) as Array).is_empty():
			if _take_nodes(key, at, rad, rc, _ready_d[key][3], _ready_d[key][5], _ready_d[key][4], none):
				_unpacked[key] = true
		if not _half.is_empty() and int(_half[0]) == key:
			var more: PackedInt32Array = _half[3]
			more.append(k)   # (_grooves_into: the newest, so the last)
			_half[3] = more
	take_us += clock_us() - t0


## The match's records in the boxes round a place (WorldStore's own index), as a set.
func _records_round(mid: Vector3, wide: float) -> Dictionary:
	var ent: Dictionary = WorldStore._index(_S)
	var at: Vector3 = mid * R
	var got: Dictionary = {}
	for ix in range(WorldStore._box(at.x - wide), WorldStore._box(at.x + wide) + 1):
		for iy in range(WorldStore._box(at.y - wide), WorldStore._box(at.y + wide) + 1):
			for iz in range(WorldStore._box(at.z - wide), WorldStore._box(at.z + wide) + 1):
				for q in ent.grid.get(WorldStore._key(ix, iy, iz), PackedInt32Array()):
					got[q] = true
	return got


const RUN_LONG: float = 400.0     # units: the longest run of pieces looked for as one
const RUN_BEND: float = 8.0       # ... and how far one of them may lie beside the line the first one goes on
const RUNS_BACK: int = 6          # (more bodies than one plough at once)
## Where the grooves older than record n run under a bowl: [a tile, the part of it they and the bowl both reach], each tile once. Nothing for a bowl on whole ground, as nearly every one is.
func _grooves_under(mid: Vector3, wide: float, n: int) -> Array:
	var st: PackedFloat64Array = _S.store
	var runs: Array = []   # [from, to, reach, the way it goes round (its own circle's axis)]: a body's pieces come one after the other, each from where the last ended, and a few of them are looked for as one
	var ids: Array = _records_round(mid, wide).keys()
	ids.sort()
	for r in ids:
		if r >= n:
			break
		var o: int = r * WorldStore.STRIDE
		var kd: int = int(st[o])
		var a0 := Vector3(st[o + 1], st[o + 2], st[o + 3])
		var b0: Vector3 = a0
		var w: float = float(st[o + 4])
		if kd == WorldStore.KIND_TRENCH or kd == WorldStore.KIND_SCAR:
			b0 = Vector3(st[o + 4], st[o + 5], st[o + 6])
			w = float(st[o + 8])
		elif kd != WorldStore.KIND_SCORCH:
			continue
		if (0.5 * (a0 + b0) - mid).length() * R >= wide + w + 0.5 * (b0 - a0).length() * R:
			continue
		var on: Array = []
		for q in range(runs.size() - 1, maxi(runs.size() - 1 - RUNS_BACK, -1), -1):
			var e: Array = runs[q]
			if e[3] != Vector3.ZERO and ((e[1] as Vector3) - a0).length() * R < 1.0 and ((e[0] as Vector3) - b0).length() * R < RUN_LONG and absf(b0.dot(e[3])) * R < RUN_BEND:
				on = e
				break
		if on.is_empty():
			runs.append([a0, b0, w, a0.cross(b0).normalized()])
		else:
			on[1] = b0
			on[2] = maxf(on[2], w)
	var part: Dictionary = {}
	for e in runs:
		for t in _tiles_round((e[0] as Vector3).normalized(), (e[1] as Vector3).normalized(), float(e[2]) * reach_scale + MARK_PAD + RUN_BEND):
			part[t[0]] = _union(part[t[0]], t[1]) if part.has(t[0]) else t[1]
	var out: Array = []
	var ring: Array = _reach_ring(mid, mid, wide)
	for key in part:
		var on: PackedInt32Array = _reach_rect(key, ring)
		var by: PackedInt32Array = part[key]
		on = PackedInt32Array([maxi(on[0], by[0]), maxi(on[1], by[1]), mini(on[2], by[2]), mini(on[3], by[3])])
		if on[0] <= on[2] and on[1] <= on[3]:
			out.append([key, on])
	return out


## Tile k's points in the rect under a new bowl: what it takes of the grooves there goes back on the ground, out of the colours' byte, and off the water that stood in them. False: there was nothing to take.
func _take_nodes(k: int, at: Vector3, rad: float, rc: PackedInt32Array, h: PackedFloat32Array, g: PackedFloat32Array, c: PackedByteArray, w: PackedFloat32Array) -> bool:
	if g.is_empty():
		return false
	var fc: Array = FACES[k & 7]
	var n: int = level_n((k >> 3) & 7)
	var size: float = 2.0 / float(n)
	var i: float = float((k >> 6) & 511)
	var j: float = float((k >> 15) & 511)
	var far: float = float(n) if _edge_held(n) else INF
	var low: float = 0.0 if _edge_held(n) else -INF
	var wide: float = (R / rad) * (R / rad)
	var any: bool = false
	var rows: int = 0
	var su := PackedVector3Array()   # (the points' places as _cut_nodes has them, the tangents once a column and once a row)
	for a in range(rc[0], rc[2] + 1):
		su.append((fc[0] as Vector3) + (fc[1] as Vector3) * tan((-1.0 + clampf(i + float(a - 1) / float(CELLS), low, far) * size) * PI / 4.0))
	var out: float = 0.0
	for b in [rc[1], rc[3]]:
		var sv: Vector3 = (fc[2] as Vector3) * tan((-1.0 + clampf(j + float(b - 1) / float(CELLS), low, far) * size) * PI / 4.0)
		out = maxf(out, maxf(((su[0] + sv).normalized() - at).length_squared(), ((su[su.size() - 1] + sv).normalized() - at).length_squared()) * wide)
	var all: bool = WorldTrench.grooveKept(minf(sqrt(out) * 1.001, 1.0)) == 0.0   # (its corners lie where the bowl leaves nothing, so all of it does: twice as fast)
	for b in range(rc[1], rc[3] + 1):
		var q: int = b * TEX + rc[0] - 1
		if g.slice(q + 1, q + 1 + su.size()).count(0.0) == su.size():
			continue   # (a row no groove reaches: most of them, where a trench crosses a corner)
		rows += 1
		var sv: Vector3 = (fc[2] as Vector3) * tan((-1.0 + clampf(j + float(b - 1) / float(CELLS), low, far) * size) * PI / 4.0)
		for s in su:
			q += 1
			var was: float = g[q]
			if was >= 0.0:
				continue
			var u2: float = 0.0 if all else ((s + sv).normalized() - at).length_squared() * wide
			if u2 >= 1.0:
				continue
			var kept: float = 0.0 if all else was * WorldTrench.grooveKept(sqrt(u2))
			var up: float = kept - was
			if up <= 0.0:
				continue
			h[q] += up
			g[q] = kept
			_less_dug(c, q, up)
			if not w.is_empty() and w[q] != 0.0:
				w[q] = maxf(0.0, w[q] - up) if w[q] > 0.0 else w[q] - up   # (below 0: a pool's level, under this ground)
				var wq: int = wet_code(w[q])
				c[q * 4 + 1] = wq & 255
				c[q * 4 + 2] = wq >> 8
			any = true
	spend((rc[2] - rc[0] + 1) * rows * RenderLook.TILE_STEADY_CUT_US)
	return any


## A rollback took records from place c on back: what their bowls had taken of the older grooves is there again the frame it's known, as a groove taken back closes (_close). Cutting every older record in again, in its
## order, over what was left gives each point just what it had.
func _bowls_give(c: int) -> void:
	for k in _took.keys():
		if int(k) < c:
			continue
		var at: Vector3 = _took[k][0]
		var rad: float = _took[k][1]
		_took.erase(k)
		var under: Array = _grooves_under(at.normalized(), rad, c)
		var wide: float = rad
		if not short_give:
			for t in under:   # a tile's rect has corners past the bowl: an older bowl that reaches one takes its share of the grooves there again, so every groove there has to be laid whole before it
				wide = maxf(wide, _rect_far(t[0], t[1], at.normalized()))
		_near_hide = _hide_all
		_near_back = _back_all
		var near: PackedInt32Array = _grooves_near(at.normalized(), wide, c)
		_near_hide = _hide_job
		_near_back = _back_job
		var near_set: PackedInt32Array = _grooves_near(at.normalized(), wide, c)   # (as the set in hand will have it)
		_near_hide = {}
		_near_back = {}
		for t in under:
			var key: int = t[0]
			var rc: PackedInt32Array = t[1]
			var bare: Dictionary = _unburnt.get(key, {})
			var dry: bool = false   # a point of it had no water left: how much there was is read again, with the next set
			if _layer.has(key):
				var slot: int = int(_layer[key])
				if (_gs[slot] as PackedFloat32Array).is_empty():
					var g := PackedFloat32Array()
					g.resize(TEX * TEX)
					_gs[slot] = g
				var g0: PackedFloat32Array = (_gs[slot] as PackedFloat32Array).duplicate()
				_grooves_into(key, rc, near, _hs[slot], _gs[slot], _cs[slot], bare)
				dry = _water_back(rc, g0, _gs[slot], _wets[slot], _cs[slot]) or dry
				_cut_shown(key, rc)
			if _job_key == key:
				var g1: PackedFloat32Array = _job_g.duplicate()
				_grooves_into(key, rc, near_set if _job_part else near, _job_h, _job_g, _job_c, bare if _job_draft else {})
				dry = _water_back(rc, g1, _job_g, _job_t, _job_c) or dry
			if not _held.is_empty() and int(_held["k"]) == key:
				_grooves_into(key, rc, near, _held["h"], _held["g"], _held["c"], bare if bool(_held["part"]) else {})
			if _ready.has(key):
				var e: Array = _ready[key]
				if (e[3] as PackedFloat32Array).size() == TEX * TEX:
					var g2: PackedFloat32Array = (e[3] as PackedFloat32Array).duplicate()
					_grooves_into(key, rc, near_set, e[0], e[3], e[2], {})
					dry = _water_back(rc, g2, e[3], e[1], e[2]) or dry
					e[6] = true
					_unpacked[key] = true
			if dry:
				_next.append([key, rc, [[rc, [at * R, Vector3.ZERO, 0.0, (rad * reach_scale + MARK_PAD) * (rad * reach_scale + MARK_PAD)]]]])
			if not (_ready_d.get(key, []) as Array).is_empty():
				_grooves_into(key, rc, near_set, _ready_d[key][3], _ready_d[key][5], _ready_d[key][4], _ready_d[key][2])
				_unpacked[key] = true


## The water over grooves that are back: as much deeper as they are (g0 the grooves before, g now). True when a point under one is dry, where it can't be told.
func _water_back(rc: PackedInt32Array, g0: PackedFloat32Array, g: PackedFloat32Array, w: PackedFloat32Array, c: PackedByteArray) -> bool:
	var dry: bool = false
	if w.is_empty() or g0.size() != g.size():
		return dry
	for b in range(rc[1], rc[3] + 1):
		for q in range(b * TEX + rc[0], b * TEX + rc[2] + 1):
			if g[q] >= g0[q]:
				continue
			if w[q] == 0.0:
				dry = true
				continue
			w[q] += g0[q] - g[q]
			var wq: int = wet_code(w[q])
			c[q * 4 + 1] = wq & 255
			c[q * 4 + 2] = wq >> 8
	return dry


## A point's own note (dug_of) with `up` less dug by its marks.
static func _less_dug(c: PackedByteArray, q: int, up: float) -> void:
	var dug: float = dug_of(c, q)
	if dug <= 0.0:
		return
	dug = maxf(0.0, dug - up)
	if c[q * 4 + 3] < 128:
		c[q * 4 + 3] = _mark_byte(0.0, dug)
	_fine_note(c, q, dug)


## Does the groove at place o lie along a line a body has just ploughed? By where it lies: the store doesn't say whose it is. A stranger's piece there is cut early, and that's all: grooves take the deeper
## of two, so the order they're cut in changes nothing in the end.
func _on_own_line(store: PackedFloat64Array, o: int) -> bool:
	if own_lines.is_empty() or not (int(store[o]) == WorldStore.KIND_TRENCH or int(store[o]) == WorldStore.KIND_SCAR):
		return false
	var d := Vector3(store[o + 1] + store[o + 4], store[o + 2] + store[o + 5], store[o + 3] + store[o + 6]).normalized()
	for l in own_lines:
		var p: Vector3 = l[0]
		var n: Vector3 = l[1]
		if absf(d.dot(n)) * R > maxf(WorldTrench.BH, 0.5 * float(store[o + 8])):
			continue
		var at: float = atan2(d.dot(n.cross(p)), d.dot(p)) * R
		if at >= 0.0 and at <= float(l[2]):
			return true
	return false


## Is the record at place o one that's cut straight into the tiles?
func _cuts_in(store: PackedFloat64Array, o: int) -> bool:
	if int(store[o]) == WorldStore.KIND_SCORCH:   # a beam's burn: in the tiles it's a round groove and nothing else. Left to a set of tiles, its ground came 7 to 34 frames after the match's
		return burn_now and together and not old_cut and WorldTrench.cutsFromFloor()
	return (int(store[o]) == WorldStore.KIND_TRENCH or int(store[o]) == WorldStore.KIND_SCAR) and not old_cut and WorldTrench.cutsFromFloor() and store[o + WorldStore.O_LIP] <= 0.0


## One record's tiles asked again: every tile its reach crosses at level 1 and finer, for the nodes it reaches there (WorldStore._scan's
## reach by kind: a bowl's REACH_R radii, a heap's radius, a burn's half width, a groove's half width or, with a lip, the lip's outer edge).
## A tile still baking for the first time keeps them for when it's stored (it can't be asked before).
func _mark_ask(store: PackedFloat64Array, o: int) -> void:
	var kd: int = int(store[o])
	var pts: Array = []
	var reach: float = 0.0
	if kd == WorldStore.KIND_SCORCH or kd == WorldStore.KIND_HEAP:
		pts = [Vector3(store[o + 1], store[o + 2], store[o + 3])]
		reach = float(store[o + 4])
		if kd == WorldStore.KIND_HEAP and RenderSlideHeap.active():
			reach = maxf(reach, RenderSlideHeap.shape(store, o / WorldStore.STRIDE, R, 0).far)
	elif kd == WorldStore.KIND_CRATER or kd == WorldStore.KIND_MERGE:
		pts = [Vector3(store[o + 1], store[o + 2], store[o + 3])]
		reach = WorldStore.REACH_R * float(store[o + 4])
	elif kd == WorldStore.KIND_TRENCH or kd == WorldStore.KIND_SCAR:
		var a := Vector3(store[o + 1], store[o + 2], store[o + 3])
		var b := Vector3(store[o + 4], store[o + 5], store[o + 6])
		pts = [a, (a + b).normalized(), b]
		reach = float(store[o + 8]) * (LIP_OUT if store[o + WorldStore.O_LIP] > 0.0 else 1.0)
	else:
		return
	# its whole footprint, at each level: points a quarter of that level's tile apart along it (a disc's centre, a trench from end
	# to end) and across it to its reach and a cell and a half more (a tile's rim nodes lie a cell past its edge), corners included,
	# so no tile it reaches is missed at any planet size
	var a0: Vector3 = (pts[0] as Vector3).normalized()
	var b0: Vector3 = (pts[pts.size() - 1] as Vector3).normalized()
	var run: float = acos(clampf(a0.dot(b0), -1.0, 1.0)) * R
	var ring: Array = _reach_ring(a0, b0, reach)
	var p: Vector3 = (pts[0] as Vector3) * R
	var along: Vector3 = (pts[pts.size() - 1] as Vector3) * R - p
	var m: Array = [p, along, along.length_squared() if pts.size() > 1 else 0.0, (reach * reach_scale + MARK_PAD) * (reach * reach_scale + MARK_PAD)]   # its reach, for _reached
	_off_late.append([_frame] + _off_span([a0, b0], reach))
	var held_k: int = -1 if _held.is_empty() else int(_held["k"])
	var got: Dictionary = {}
	for L in range(RenderLook.TILE_GROOVE_LEVEL if kd == WorldStore.KIND_TRENCH or kd == WorldStore.KIND_SCAR or kd == WorldStore.KIND_SCORCH else 1, LEVELS):
		var tile: float = edge() / float(level_n(L))
		var step: float = 0.25 * tile
		var pick: float = reach + 1.5 * tile / float(CELLS)
		var na: int = int(ceil(run / step))
		var nr: int = int(ceil(pick / step))
		for ia in range(na + 1):
			var c: Vector3 = a0.slerp(b0, float(ia) / float(na)) if na > 0 else a0
			var t1: Vector3 = c.cross(Vector3.UP if absf(c.y) < 0.9 else Vector3.RIGHT).normalized()
			var t2: Vector3 = c.cross(t1)
			for u in range(-nr, nr + 1):
				for v in range(-nr, nr + 1):
					var du: float = clampf(float(u) * step, -pick, pick)
					var dv: float = clampf(float(v) * step, -pick, pick)
					if du * du + dv * dv > (pick + step) * (pick + step):
						continue
					var k: int = key_at((c + (t1 * du + t2 * dv) / R).normalized(), L)
					if got.has(k):
						continue
					if _layer.has(k):
						got[k] = true
						var rc: PackedInt32Array = _reach_rect(k, ring)
						_ask_rebake(k, rc, -1, [[rc, m]])
					elif k == _job_key or k == held_k:
						got[k] = true
						_dirty(k, _reach_rect(k, ring), m)


## ===================================================================== a mark's tiles, all in one frame

## Record k has come: which lists it's in.
func _note(k: int) -> void:
	var o: int = k * WorldStore.STRIDE
	var kd: int = int(_S.store[o])
	if kd == WorldStore.KIND_CRATER:
		_craters.append(k)
	elif kd == WorldStore.KIND_HEAP:
		_heaps_at.append(k)
	elif kd == WorldStore.KIND_MERGE:
		_lipped = true
	elif (kd == WorldStore.KIND_TRENCH or kd == WorldStore.KIND_SCAR) and float(_S.store[o + WorldStore.O_LIP]) > 0.0:
		_lipped = true
	if kd != WorldStore.KIND_CRACK and float(_S.store[o + WorldStore.O_WATER]) > WorldStore.DRY * 0.5:
		_holds.append(k)


func _below(a: PackedInt32Array, c: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	for k in a:
		if k < c:
			out.append(k)
	return out


## The records a read leaves out, made again as marks come and sets are shown.
func _hides() -> void:
	_hide_job = _pending.duplicate()
	_hide_all = _pending.duplicate()
	_hide_all.merge(_set_recs)
	_back_job = _stood_for(_hide_job)
	_back_all = _stood_for(_hide_all)
	_floors_make()
	_hide_n += 1
	if _job_key >= 0:
		_hide_use(_hide_job if _job_part else _hide_all, _back_job if _job_part else _back_all)
		_q_at = -1   # (_quick_rows makes its list again)


## The craters no tile has yet (floors). One that was there keeps how far it has opened; a new one counts as open till the pane that draws it says otherwise (RenderTileGround._floors), so a tool with no pane sees it whole.
func _floors_make() -> void:
	var was: Dictionary = {}
	for e in floors:
		was[e[0]] = e
	floors = []
	if not (together and floor_now and field_world and WorldCraters.globeFlatten()) or WorldStore.flatClipped or WorldStore.flatArgmax:
		return
	var ent: Dictionary = WorldStore._index(_S)
	var st: PackedFloat64Array = _S.store
	var by: Array = []
	for k in _hide_all:
		if int(st[int(k) * WorldStore.STRIDE]) == WorldStore.KIND_CRATER and (was.has(k) or not ent.sup.has(k)):   # (one a larger blow stands for now stays while that one opens, or the ground would jump back up)
			by.append([-float(st[int(k) * WorldStore.STRIDE + 4]), k])
	by.sort()
	var new: bool = false
	for q in range(mini(by.size(), RenderLook.TILE_FLOORS)):
		var k: int = by[q][1]
		var o: int = k * WorldStore.STRIDE
		var d := Vector3(st[o + 1], st[o + 2], st[o + 3])
		var rad: float = float(st[o + 4])
		var e: Array = was.get(k, [])
		if e.is_empty() or e[1] != d or float(e[2]) != R / rad:   # (a rollback may have put another in its place)
			e = [k, d, R / rad, WorldStore._centreGround(_S, ent, k), 1.0, WorldStore._hillRing(_S, ent, k) if _floor_holds() else null]
			new = true
			var s: Array = _off_span([d], WorldCraters.globeFlattenFade() * rad)
			_off_again(s[0], s[1])   # what stands on the fighters' line there
			e.append(_older_rims(k, ent))
			if not (e[6][2] as PackedFloat64Array).is_empty():
				s = _off_span([d], (1.0 + WorldCrater.RIM_OUT) * rad)
				_off_again(s[0], s[1])
		elif Array(e[6][3]).any(func(j: int) -> bool: return ent.sup.has(j)):   # (a larger blow stands for one of them now)
			e[6] = _older_rims(k, ent)
		floors.append(e)
	var room: int = RIM_OLD_MOST   # (the widest first: the card has places for so many)
	for e in floors:
		var olds: int = (e[6][3] as PackedInt32Array).size()
		if olds > room:
			e[6][2] = (e[6][2] as PackedFloat64Array).slice(0, room * 4)
			e[6][3] = (e[6][3] as PackedInt32Array).slice(0, room)
		room -= mini(olds, room)
	_corners_for()
	if new:
		version += 1   # (the houses' footings and the people beside them are read again)


## The kept sums (_corner) go when a floor came, went or has other older rims; how far one has opened isn't in them.
func _corners_for() -> void:
	_fk_of = floors
	var now: Array = floors.map(func(e: Array) -> Array: return [e, e[6], (e[6][2] as PackedFloat64Array).size()])
	var same: bool = now.size() == _fk_was.size()
	for i in range(now.size() if same else 0):
		same = same and is_same(now[i][0], _fk_was[i][0]) and is_same(now[i][1], _fk_was[i][1]) and now[i][2] == _fk_was[i][2]
	_fk_was = now
	if not same and not floor_stale:
		_fk_at.clear()
		_fk_in.clear()


## floor_lift at point p of a layer, the floors whole: kept, for the same height, depth and groove to the bit. A line of 128 points asks for the same corners in every picture of a beam.
func _corner(lay: int, p: int, h: float, dug: float, groove: float) -> float:
	var key: int = _keys[lay] * TEX * TEX + p
	var at: int = _fk_at.get(key, -1)
	if at >= 0 and (floor_stale or (_fk_in[at] == h and _fk_in[at + 1] == dug and _fk_in[at + 2] == groove)):
		floor_had += 1
		return _fk_in[at + 3]
	var y: float = floor_lift(_point_dir(_keys[lay], p % TEX - 1, p / TEX - 1), h, dug, true, groove)
	if at < 0:
		at = _fk_in.size()
		_fk_at[key] = at
		_fk_in.resize(at + 4)
	_fk_in[at] = h
	_fk_in[at + 1] = dug
	_fk_in[at + 2] = groove
	_fk_in[at + 3] = y
	return y


## The older bowls new crater k's rim reaches into: [its depth, its rim, for each (its direction, R / its radius), their places in the store]. Where craters only cut, a rim isn't laid inside an older bowl
## (WorldStore._sum, inBowl), but the vertex stage draws every bowl whole: what it draws too much is taken off with the floors (_rim_over) until the tiles have the crater and carry it themselves.
func _older_rims(k: int, ent: Dictionary) -> Array:
	var st: PackedFloat64Array = _S.store
	var o: int = k * WorldStore.STRIDE
	var bowls_old := PackedFloat64Array()   # (filled here and put in the answer at the end: a packed array taken out of an Array with "as" is a copy, and what was added to it was lost)
	var recs_old := PackedInt32Array()
	if float(st[o + 6]) == 0.0 or full_rims or not WorldCraters.globeCutOnly():
		return [float(st[o + 5]), float(st[o + 6]), bowls_old, recs_old]
	var at := Vector3(st[o + 1], st[o + 2], st[o + 3])
	var by: Array = []
	for j in _craters:
		if j >= k or ent.sup.has(j):
			continue
		var p: int = j * WorldStore.STRIDE
		var gap: float = at.distance_to(Vector3(st[p + 1], st[p + 2], st[p + 3])) * R - (1.0 + WorldCrater.RIM_OUT) * float(st[o + 4]) - float(st[p + 4])
		if gap < 0.0:
			by.append([gap, j])
	by.sort()
	for q in range(mini(by.size(), RIM_OLD_EACH)):
		var p: int = int(by[q][1]) * WorldStore.STRIDE
		bowls_old.append(st[p + 1])
		bowls_old.append(st[p + 2])
		bowls_old.append(st[p + 3])
		bowls_old.append(R / float(st[p + 4]))
		recs_old.append(int(by[q][1]))
	return [float(st[o + 5]), float(st[o + 6]), bowls_old, recs_old]


## How much too high the vertex stage draws the ground at a planet direction, for the new craters' rims inside older bowls (tile_rim_over's twin, tile_read.gdshaderinc). With craters.json globe.rimEase the rim
## falls away inwards, by World's own rule. whole: floor_lift's.
func _rim_over(d: Vector3, whole: bool) -> float:
	var over: float = 0.0
	for e in floors:
		var r: Array = e[6]
		var old: PackedFloat64Array = r[2]
		if old.is_empty():
			continue
		var u: float = (d - (e[1] as Vector3)).length() * float(e[2])
		if u >= 1.0 + WorldCrater.RIM_OUT:
			continue
		rim_sums += 1
		var p: float = WorldCrater.profile(u, r[0], r[1])
		if p <= 0.0:
			continue
		var deep_in: float = -1.0
		var mid_in: float = 0.0
		for q in range(0, old.size(), 4):
			var v: float = (d - Vector3(old[q], old[q + 1], old[q + 2])).length() * old[q + 3]
			if v < 1.0:
				deep_in = maxf(deep_in, (1.0 - v) * R / old[q + 3])
				mid_in = maxf(mid_in, minf(1.0, 2.0 * (1.0 - v)))
		if deep_in < 0.0:
			continue
		var kept_p: float = maxf(0.0, minf(p - WorldCraters.globeRepose() * deep_in, p * (1.0 - mid_in))) if WorldCraters.G_RIM_EASE else 0.0
		over += (1.0 if whole else float(e[4])) * (p - kept_p)
	return over


## The floors to every pane's ground and water: after the fill, so a set that's shown takes its craters out of them in the same frame.
func floors_send() -> void:
	if floors.is_empty() and _floors_sent == 0:
		return
	var a := PackedVector4Array()
	var b := PackedVector4Array()
	var hill: Array = []   # each floor's hill round it: the two directions, then the slopes on the eight bearings
	for q in range(4):
		var by := PackedVector4Array()
		by.resize(RenderLook.TILE_FLOORS)
		hill.append(by)
	a.resize(RenderLook.TILE_FLOORS)
	b.resize(RenderLook.TILE_FLOORS)
	var rims_new := PackedVector4Array()   # each one's depth, rim, and which of the older bowls below are its own: the first, how many
	rims_new.resize(RenderLook.TILE_FLOORS)
	var rims_old := PackedVector4Array()
	for q in range(floors.size()):
		var e: Array = floors[q]
		var old: PackedFloat64Array = e[6][2]
		rims_new[q] = Vector4(e[6][0], e[6][1], rims_old.size(), old.size() / 4)
		for w in range(0, old.size(), 4):
			rims_old.append(Vector4(old[w], old[w + 1], old[w + 2], old[w + 3]))
		var d: Vector3 = e[1]
		a[q] = Vector4(d.x, d.y, d.z, float(e[2]))
		b[q] = Vector4(float(e[3]), float(e[4]), R / float(e[2]), 1.0 if e[5] != null else 0.0)
		if e[5] != null:
			var g: PackedFloat64Array = e[5]
			hill[0][q] = Vector4(g[0], g[1], g[2], 0.0)
			hill[1][q] = Vector4(g[3], g[4], g[5], 0.0)
			hill[2][q] = Vector4(g[6], g[7], g[8], g[9])
			hill[3][q] = Vector4(g[10], g[11], g[12], g[13])
	rims_old.resize(RIM_OLD_MOST)
	for m in floor_mats:
		m.set_shader_parameter("fl_rc", rims_new)
		m.set_shader_parameter("fl_ro", rims_old)
		m.set_shader_parameter("fl_rw", Vector3(WorldCrater.RIM_IN, WorldCrater.RIM_OUT, 1.0 if WorldCraters.G_RIM_EASE else 0.0))
		m.set_shader_parameter("fl_n", floors.size())
		m.set_shader_parameter("fl_a", a)
		m.set_shader_parameter("fl_b", b)
		m.set_shader_parameter("fl_ease", 1.0 / (WorldCraters.globeFlattenFade() - 1.0))
		m.set_shader_parameter("fl_pts", 1.0 if floor_at_points else 0.0)
		m.set_shader_parameter("fl_cut", 1.0 if WorldCraters.globeCutOnly() else 0.0)
		m.set_shader_parameter("fl_slope", Vector2(WorldCraters.globeRepose(), WorldCraters.globeFlattenSpare()))
		for q in range(4):
			m.set_shader_parameter(["fl_e1", "fl_e2", "fl_h0", "fl_h1"][q], hill[q])
	_floors_sent = floors.size()


## Has every crater of the set opened? Its tiles hold them whole: shown before, the ground would drop the rest of the way in one frame. (With the match held and the fill going on, a tool's, no clock runs: they're shown as they are.)
func _set_opened() -> bool:
	if still and not last_fill:
		return true
	for e in floors:
		if float(e[4]) < 1.0 and _set_recs.has(e[0]):
			return false
	return true


## World's craters.json globe.flattenHeld (WorldStore._floorLimit): letting go of a crater's level floor steepens the hill round it no further than the repose slope. It came in with the new planets, and until
## 2026-12-28 neither the points worked out here (_quick_rows) nor the new craters' floors (floor_lift, tile_read.gdshaderinc tile_floor) had it: beside a crater on a hill steeper than about two in five the ground
## in the picture lay up to a body height under the match's, and a tile baked whole later stood beside one that wasn't.
static var floor_held: bool = true   # tests only: false, as it was (rebake_reach_check --loose-floor)

static func _floor_holds() -> bool:
	return floor_held and WorldCraters.globeFlattenHeld()


## The most a crater's level floor may move the ground at v from its middle (planet directions), u of its radii out, rad its radius. ring: the hill round it.
static func floor_most(ring, v: Vector3, u: float, rad: float) -> float:
	var left: float = (WorldCraters.globeFlattenFade() - u) * rad
	if left <= 0.0:
		return 0.0
	var g: PackedFloat64Array = ring
	var a: float = v.x * g[0] + v.y * g[1] + v.z * g[2]
	var b: float = v.x * g[3] + v.y * g[4] + v.z * g[5]
	var bears: Array = WorldGlobe.bearings()
	var all: float = 0.0
	var sum: float = 0.0
	for i in range(8):
		var w: float = maxf(0.0, a * float(bears[i][0]) + b * float(bears[i][1]))
		w *= w
		w *= w
		all += w
		sum += w * g[6 + i]
	return maxf(WorldCraters.globeFlattenSpare(), WorldCraters.globeRepose() - (sum / all if all > 0.0 else 0.0)) * left


## tile_floor's twin (tile_read.gdshaderinc): what the new craters' level floors move the ground by at a planet direction, where the tile has the height h and its marks dug it dug deep.
## whole: as if they were open already (height_at). groove: how much of dug is a trench's or a burn's (_groove_at). The match lays those under the floor, so they add; what older floors dug doesn't, the lower one holds.
func floor_lift(d: Vector3, h: float, dug: float, whole: bool, groove: float = 0.0) -> float:
	floor_sums += 1
	var old: float = dug
	var deep: float = dug
	if groove > 0.0:
		old = dug - groove if dug - groove >= NOTE_ROOM else 0.0
		deep = old + groove
	var ease: float = 1.0 / (WorldCraters.globeFlattenFade() - 1.0)
	var cut: float = 0.0
	var most: float = 0.0
	var all: float = 0.0
	var lev: float = 0.0
	var held: float = 0.0
	for e in floors:
		var u: float = (d - (e[1] as Vector3)).length() * float(e[2])
		var w: float = 1.0 - clampf((u - 1.0) * ease, 0.0, 1.0)
		if w <= 0.0:
			continue
		var may: float = floor_most(e[5], d - (e[1] as Vector3), u, R / float(e[2])) if e[5] != null else INF
		held = maxf(held, may)
		w *= w * (3.0 - 2.0 * w)
		var open: float = 1.0 if whole else float(e[4])
		cut = minf(cut, open * maxf(w * minf(0.0, float(e[3]) - h - deep), -may))
		w *= open
		most = maxf(most, w)
		all += w
		lev += w * float(e[3])
	if WorldCraters.globeCutOnly():
		return minf(0.0, old + cut) - _rim_over(d, whole)
	return clampf(most * (lev / all - h), -held, held) if all > 0.0 else 0.0


## What the new craters' level floors move a layer's ground by at point q and the place past it (d there, h its height). With floor_at_points between the points: straight between what they move those by, on the
## mesh's own triangles. Worked out at the place itself, the ground bent there until the tiles had the crater and ran straight from then on: a step 15 frames after the blow (tile_node does the same).
func _floor_at(d: Vector3, h: float, lay: int, q: int, fa: float, fb: float, whole: bool) -> float:
	if not floors_all and not _floor_near(d, point_pad((_keys[lay] >> 3) & 7)):
		return 0.0   # (what the sum gives where no floor reaches)
	if not floor_at_points or (minf(fa, 1.0 - fa) < 0.001 and minf(fb, 1.0 - fb) < 0.001):
		return floor_lift(d, h, _marks_at(lay, q, fa, fb), whole, _groove_at(lay, q, fa, fb))
	var g: PackedFloat32Array = _gs[lay]
	var adds: bool = _adds() and g.size() == TEX * TEX
	var past: bool = fa + fb > 1.0
	var kept_sums: bool = floor_corners and whole and not floors_all and is_same(floors, _fk_of)
	var sum: float = 0.0
	for e in ([[TEX + 1, fa + fb - 1.0], [1, 1.0 - fb], [TEX, 1.0 - fa]] if past else [[0, 1.0 - fa - fb], [1, fa], [TEX, fb]]):
		if float(e[1]) <= 0.0:
			continue
		var p: int = q + int(e[0])
		if kept_sums:
			sum += float(e[1]) * _corner(lay, p, _hs[lay][p], dug_of(_cs[lay], p), maxf(-g[p], 0.0) if adds else 0.0)
			continue
		sum += float(e[1]) * floor_lift(_point_dir(_keys[lay], p % TEX - 1, p / TEX - 1), _hs[lay][p], dug_of(_cs[lay], p), whole, maxf(-g[p], 0.0) if adds else 0.0)
	return sum


## Can any new crater's floor or rim reach direction d, or a point of the ground within pad units of it? A line of 128 points asked for all of them, at three points of the ground each, wherever the crater was.
func _floor_near(d: Vector3, pad: float) -> bool:
	for e in floors:
		if floor_reaches(e, d, pad):
			return true
	return false


func floor_reaches(e: Array, d: Vector3, pad: float) -> bool:
	return (d - (e[1] as Vector3)).length() * float(e[2]) < maxf(WorldCraters.globeFlattenFade(), 1.0 + WorldCrater.RIM_OUT) * floor_short + pad * floor_short * float(e[2]) / R


## How far the corners of the ground's triangle at a place can lie from it, on tiles of level L, units: 1.8 times the points' distance at most, taken wide.
static func point_pad(L: int) -> float:
	return 2.5 * edge() / float(level_n(L) * CELLS)


## Do the floors add to the trenches in this picture? Only where they do in the match, and where a new bowl takes the trenches under it in its own frame.
func _adds() -> bool:
	return _two and take_now and WorldTrench.cutsFromFloor() and WorldCraters.globeCutOnly()


## How deep a trench or a burn cut a layer at point q and the place past it, by the mesh's own triangles (tile_groove); 0 without floorAdds.
func _groove_at(lay: int, q: int, fa: float, fb: float) -> float:
	if not _adds() or (_gs[lay] as PackedFloat32Array).size() != TEX * TEX:
		return 0.0
	var g: PackedFloat32Array = _gs[lay]
	var g10: float = maxf(-g[q + 1], 0.0)
	var g01: float = maxf(-g[q + TEX], 0.0)
	if fa + fb <= 1.0:
		var g00: float = maxf(-g[q], 0.0)
		return g00 + fa * (g10 - g00) + fb * (g01 - g00)
	var g11: float = maxf(-g[q + TEX + 1], 0.0)
	return g11 + (1.0 - fa) * (g01 - g11) + (1.0 - fb) * (g10 - g11)


## How deep a layer's marks dug it at point q and the place past it, by the mesh's own triangles (its ids' fourth channel, as the vertex stage reads it: tile_dug).
func _marks_at(lay: int, q: int, fa: float, fb: float) -> float:
	var c: PackedByteArray = _cs[lay]
	var g10: float = dug_of(c, q + 1)
	var g01: float = dug_of(c, q + TEX)
	if fa + fb <= 1.0:
		var g00: float = dug_of(c, q)
		return g00 + fa * (g10 - g00) + fb * (g01 - g00)
	var g11: float = dug_of(c, q + TEX + 1)
	return g11 + (1.0 - fa) * (g01 - g11) + (1.0 - fb) * (g10 - g11)


## The records that one of these stands for, and that aren't among them: with it left out, they count.
func _stood_for(hide: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k in hide:
		var sk: int = int(_S.store[int(k) * WorldStore.STRIDE + WorldStore.O_SUP])
		if sk >= 0 and not hide.has(sk):
			out[sk] = true
	return out


## Nothing in hand and nothing waiting (for tools).
func at_rest() -> bool:
	return _rebake.is_empty() and _job_key < 0 and _held.is_empty() and _ask_list.is_empty() and _wanted.is_empty() and not _set_open and _pending.is_empty() and _gone.is_empty() and _next.is_empty() and _wet_asks.is_empty() and _cuts.is_empty()


## A record's reach as the sets use it: [its nodes' test (_reached: point, run, run squared, reach squared), its ring, the coarsest level it's in, its reach]; none for one that moves no ground.
func _mark_of(st: PackedFloat64Array, o: int) -> Array:
	var kd: int = int(st[o])
	var a0 := Vector3(st[o + 1], st[o + 2], st[o + 3])
	var b0: Vector3 = a0
	var reach: float = 0.0
	var from: int = RenderLook.TILE_GROOVE_LEVEL
	match kd:
		WorldStore.KIND_SCORCH:
			reach = float(st[o + 4])
		WorldStore.KIND_HEAP:
			reach = float(st[o + 4])
			from = 1
			if RenderSlideHeap.active() and st == _S.store:
				reach = maxf(reach, RenderSlideHeap.shape(st, o / WorldStore.STRIDE, R, 0).far)
			elif RenderSlideHeap.active():
				reach *= 3.0   # (one that's gone: its shape was read from the grooves round it)
		WorldStore.KIND_CRATER, WorldStore.KIND_MERGE:
			reach = WorldStore.REACH_R * float(st[o + 4])
			if kd == WorldStore.KIND_CRATER and float(st[o + 6]) == 0.0:   # (no rim: past its level floor's ease it adds nothing)
				reach = maxf(WorldStore.HEAP_DUG, WorldCraters.globeFlattenFade() if WorldCraters.globeFlatten() else 1.0) * float(st[o + 4])
			from = 1
		WorldStore.KIND_TRENCH, WorldStore.KIND_SCAR:
			b0 = Vector3(st[o + 4], st[o + 5], st[o + 6])
			reach = float(st[o + 8]) * (LIP_OUT if float(st[o + WorldStore.O_LIP]) > 0.0 else 1.0)
		_:
			return []
	a0 = a0.normalized()
	b0 = b0.normalized()
	var p: Vector3 = a0 * R
	var along: Vector3 = b0 * R - p
	var far: float = reach * reach_scale + MARK_PAD
	_off_late.append([_frame] + _off_span([a0, b0], reach))
	return [[p, along, along.length_squared(), far * far], _reach_ring(a0, b0, reach), from, reach]


## Can the mark reach a node of tile k? Its middle's distance to the mark's run against its reach and the tile's half diagonal, with the row past its edge.
func _hits(k: int, m: Array) -> bool:
	var L: int = (k >> 3) & 7
	if L < int(m[2]):
		return false
	var n: int = level_n(L)
	var w: float = edge() / float(n)
	var t: Array = m[0]
	var v: Vector3 = node_dir(k & 7, n, (k >> 6) & 511, (k >> 15) & 511, CELLS / 2, CELLS / 2) * R - (t[0] as Vector3)
	if float(t[2]) > 0.0:
		v -= (t[1] as Vector3) * clampf(v.dot(t[1]) / float(t[2]), 0.0, 1.0)
	return v.length() < float(m[3]) + 0.85 * w


## The stored tiles a mark reaches: by points over its footprint a quarter of a tile apart (_mark_ask's). Or, where that's many (a great crater's, a long beam's), every tile there is, each still to be looked at (_hits): that can be done
## a few at a time. [the tiles, whether it reaches them all].
func _tiles_of(m: Array) -> Array:
	var t: Array = m[0]
	var reach: float = float(m[3])
	var run: float = sqrt(float(t[2]))
	var walk: int = 0
	for L in range(int(m[2]), LEVELS):
		var step: float = 0.25 * edge() / float(level_n(L))
		var nr: int = int(ceil((reach + 6.0 * step / float(CELLS)) / step))
		walk += (int(ceil(run / step)) + 1) * (2 * nr + 1) * (2 * nr + 1)
	if kept != null and walk * 3 >= mini(_layer.size(), POOL):   # (the sizes that are kept can be thousands of tiles, all over the planet: those are asked by points, which are few at their widths)
		var some: Dictionary = {}
		_by_points(m, maxi(int(m[2]), RenderTileStore.FIRST), RenderTileStore.LAST, some)
		var all: Array = some.keys()
		for q in range(POOL):
			if _keys[q] >= 0:
				all.append(_keys[q])
		return [all, false]
	if walk * 3 >= _layer.size():
		return [_layer.keys(), false]
	var got: Dictionary = {}
	_by_points(m, int(m[2]), LEVELS - 1, got)
	spend(walk * RenderLook.TILE_STEADY_ASK_US)
	return [got.keys(), true]


## The stored tiles of levels `from` to `to` under points a quarter of a tile apart over the mark's footprint, into `got`.
func _by_points(m: Array, from: int, to: int, got: Dictionary) -> void:
	var t: Array = m[0]
	var reach: float = float(m[3])
	var run: float = sqrt(float(t[2]))
	var a0: Vector3 = (t[0] as Vector3) / R
	var b0: Vector3 = ((t[0] as Vector3) + (t[1] as Vector3)) / R
	for L in range(from, to + 1):
		var step: float = 0.25 * edge() / float(level_n(L))
		var pick: float = reach + 6.0 * step / float(CELLS)
		var na: int = int(ceil(run / step))
		var nr: int = int(ceil(pick / step))
		for ia in range(na + 1):
			var c: Vector3 = a0.lerp(b0, float(ia) / float(na)).normalized() if na > 0 else a0
			var t1: Vector3 = c.cross(Vector3.UP if absf(c.y) < 0.9 else Vector3.RIGHT).normalized()
			var t2: Vector3 = c.cross(t1)
			for u in range(-nr, nr + 1):
				for v in range(-nr, nr + 1):
					var k: int = key_at((c + (t1 * clampf(float(u) * step, -pick, pick) + t2 * clampf(float(v) * step, -pick, pick)) / R).normalized(), L)
					if not got.has(k) and _layer.has(k):
						got[k] = true


## The first of the set's marks that hasn't asked its tiles asks some more of them.
func _set_asks() -> void:
	var m: Array = _set_todo[0]
	if _set_look_at >= _set_look.size():
		var t: Array = _tiles_of(m)
		_set_look = t[0]
		_set_look_sure = t[1]
		_set_look_at = 0
	var to: int = mini(_set_look_at + RenderLook.TILE_SET_LOOKS, _set_look.size())
	for q in range(_set_look_at, to):
		var k: int = _set_look[q]
		if _layer.has(k) and (_set_look_sure or _hits(k, m)):   # (one let go since, or that came: _set_join)
			_set_ask(k, m)
	spend((to - _set_look_at) * RenderLook.TILE_STEADY_ASK_US)
	_set_look_at = to
	if to >= _set_look.size():
		_set_look = []
		_set_look_at = 0
		_set_todo.pop_front()
		if _set_todo.is_empty():
			_set_asked()


## A new set, from every mark that has come since the last one began. Rubble waits for a set with no crater or burn in it: its points are read whole, and would hold the crater up.
func _set_begin() -> void:
	if not together or _set_open or not _ready.is_empty() or not _rebake.is_empty() or (_job_key >= 0 and _job_part):
		return
	if _pending.is_empty() and _gone.is_empty() and _next.is_empty() and _wet_asks.is_empty():
		return
	var recs: Array = _pending.keys().filter(func(k) -> bool: return int(_S.store[int(k) * WorldStore.STRIDE]) != WorldStore.KIND_HEAP)
	if recs.is_empty():
		recs = _pending.keys()
	recs.sort()
	_set_open = true
	_set_at = _frame
	_set = []
	_set_recs = {}
	for k in recs:
		_pending.erase(k)
		_set_recs[k] = true
		var m: Array = _mark_of(_S.store, int(k) * WorldStore.STRIDE)
		if m.is_empty():
			continue
		m.append(false)
		_set.append(m)
	for st in _gone:
		var m: Array = _mark_of(st, 0)
		if not m.is_empty():
			m.append(true)   # (grooves its bowl took may come back)
			_set.append(m)
	_set.append_array(_wet_asks.values())
	_set_wets = _wet_asks
	_wet_asks = {}
	_set_gone = _gone
	_gone = []
	_hides()
	_set_todo = _set.duplicate()
	_set_look = []
	_set_look_at = 0
	if _set_todo.is_empty():
		_set_asked()
	while not spread and not _set_todo.is_empty():
		_set_asks()


## All the set's marks have asked: the parts read again for another reason, and the drafts that are copies of what's read again.
func _set_asked() -> void:
	for e in _next:
		if _layer.has(e[0]) and not _drafts.has(e[0]):
			_ask_rebake(e[0], e[1], -1, e[2])
	_set_next = _next
	_next = []
	var more: bool = not _drafts.is_empty()
	while more:   # a copy of a tile whose points change is copied again, whether a mark reaches it or not
		more = false
		for d in _drafts:
			if not _set_drafts.has(d):
				var wk: int = _copy_of(d)
				if _rebake.has(wk) or _set_drafts.has(wk):
					_set_drafts.append(d)
					more = true
	_set_drafts.sort_custom(func(a, b) -> bool: return ((int(a) >> 3) & 7) < ((int(b) >> 3) & 7))   # the wider first: a draft can be a draft's copy


## The wider tile draft d is a copy of.
func _copy_of(d: int) -> int:
	var L: int = int(_draft_of[d])
	var up: int = ((d >> 3) & 7) - L
	return key_of(d & 7, L, ((d >> 6) & 511) >> up, ((d >> 15) & 511) >> up)


## A rollback took records from place c on back: a set with any of them in it is dropped, none of it having been shown, and what's left of it waits for the next.
func _set_drop(c: int) -> void:
	if not _set_open or not _set_recs.keys().any(func(k) -> bool: return int(k) >= c):
		return
	_pending.merge(_set_recs)   # (_mark_came takes out those that are gone)
	_gone.append_array(_set_gone)
	_next.append_array(_set_next)
	_wet_asks.merge(_set_wets)
	_rebake.clear()
	_rebake_rect.clear()
	_rebake_by.clear()
	_rebake_mid.clear()
	_wait.clear()
	if _job_key >= 0 and _job_part:
		_job_key = -1
		_job_due = false
	_set_over()


func _set_over() -> void:
	_ready = {}
	_ready_d = {}
	_half = []
	_unpacked = {}
	_packed = {}
	_set = []
	_set_todo = []
	_set_look = []
	_set_look_at = 0
	_set_recs = {}
	_set_gone = []
	_set_wets = {}
	_set_next = []
	_set_drafts = []
	_set_open = false


## The set's mark m asks for stored tile k: its nodes there, or, for a draft, the whole copy again at the set's end.
func _set_ask(k: int, m: Array) -> void:
	if _drafts.has(k):
		if not _set_drafts.has(k):
			_set_drafts.append(k)
		return
	var rc: PackedInt32Array = _reach_rect(k, m[1])
	_ask_rebake(k, rc, -1, [[rc, m[0], m[4]]])


## A tile that came while a set is in hand has none of its marks (_hide_all): it joins it.
func _set_join(k: int) -> void:
	if not _set_open:
		return
	for m in _set:
		if _hits(k, m):
			_set_ask(k, m)
	if _drafts.has(k) and not _set_drafts.has(k):
		var wk: int = _copy_of(k)
		if _rebake.has(wk) or _ready.has(wk) or _ready_d.has(wk) or _set_drafts.has(wk) or (_job_key == wk and _job_part) or (not _half.is_empty() and int(_half[0]) == wk):
			_set_drafts.append(k)


## A tile's numbers as the picture has them: heights, water, colours, grooves, and the bare ground.
func _as_shown(lay: int) -> Array:
	return [_hs[lay], _wets[lay], _cs[lay], _gs[lay], _bs[lay]]


## A tile of the set is done: kept till they all are.
func _into_ready(slot: int) -> void:
	var was: Array = _ready.get(_job_key, [])
	var at: Array = was if not was.is_empty() else _as_shown(slot)
	var new: bool = _job_h != at[0] or _job_c != at[2]
	var ws: PackedFloat32Array = at[1]
	if _job_was_wet and not _job_any_wet:   # a part of a wet tile read again, and dry: the tile keeps its water if a node it kept has any
		for q in range(TEX * TEX):
			if _job_t[q] != 0.0 or _job_h[q] < 0.0:
				_job_any_wet = true
				break
	new = new or (_job_any_wet and _job_t != ws) or _job_any_wet == ws.is_empty()
	if not new:
		rebake_kept += 1
	var rc: PackedInt32Array = _job_rect if was.is_empty() else _union(was[5], _job_rect)
	_ready[_job_key] = [_job_h, _job_t if _job_any_wet else PackedFloat32Array(), _job_c, _job_g, _job_b, rc, new or (not was.is_empty() and bool(was[6]))]
	_unpacked[_job_key] = true
	_job_h = PackedFloat32Array()   # (they're the tile's now)
	_job_t = PackedFloat32Array()
	_job_c = PackedByteArray()
	_job_g = PackedFloat32Array()
	_job_b = PackedFloat32Array()
	_job_key = -1
	_job_due = false


## A done tile of the set made ready: all that can be done before the frame it's shown in. (A great crater has hundreds of them.)
func _set_pack(k: int) -> void:
	_unpacked.erase(k)
	var draft: bool = _drafts.has(k)
	var e: Array = (_ready_d if draft else _ready).get(k, [])
	if e.is_empty():
		_packed.erase(k)
		return
	if draft and _tops_next.has(k):
		_wet_codes(_tops_next[k], e[3], e[4])
	var seen: bool = (draft or bool(e[6])) and _looked_at(k)
	_packed[k] = [_any(e[5] if draft else e[3]), _off_of(k, _whole() if draft else e[5]), _line_now(), _pictures(e[3], e[4], e[5]) if seen and draft else (_pictures(e[0], e[2], e[3]) if seen else [])]
	spend(RenderLook.TILE_STEADY_PACK_US)


## The line as _off_span reads it.
func _line_now() -> Array:
	return frame_at(0.0, _S.frame) if field_world else []


## The columns of the line tile k changes, as _set_pack read them, or read now if the line has turned since.
func _set_off(p: Array, k: int, rc: PackedInt32Array, line: Array) -> void:
	if not field_world:
		stale_off()
		return
	var s: Array = p[1] if p[2] == line else _off_of(k, rc)
	_off_again(s[0], s[1])


## The set into the picture, every tile of it in this frame.
func _set_show() -> void:
	var line: Array = _line_now()
	for k in _ready:
		var lay: int = int(_layer.get(k, -1))
		if lay < 0 or _drafts.has(k):
			continue
		if _unpacked.has(k) or not _packed.has(k):
			_set_pack(k)
		var e: Array = _ready[k]
		var p: Array = _packed[k]
		_bs[lay] = e[4]
		_gs[lay] = e[3] if p[0] else PackedFloat32Array()
		_set_off(p, k, e[5], line)   # the ground stood on under it has the new marks, whether the tile's own nodes changed or not
		if not e[6]:
			continue
		_hs[lay] = e[0]
		_wets[lay] = e[1]
		_cs[lay] = e[2]
		_wet_tile[lay] = 0 if (e[1] as PackedFloat32Array).is_empty() else 1
		_changed(k, lay, p[3])
	for k in _ready_d:
		var lay: int = int(_layer.get(k, -1))
		if lay < 0 or not _drafts.has(k):
			continue
		var e: Array = _ready_d[k]
		if e.is_empty():
			_let_go(k)
			continue
		if _unpacked.has(k) or not _packed.has(k):
			_set_pack(k)
		var p: Array = _packed[k]
		_drafts[k] = e[0]
		_draft_of[k] = e[1]
		if (e[6] as PackedFloat32Array).is_empty():
			_draft_dug.erase(k)
		else:
			_draft_dug[k] = e[6]
		if (e[2] as Dictionary).is_empty():
			_unburnt.erase(k)
		else:
			_unburnt[k] = e[2]
		_hs[lay] = e[3]
		_cs[lay] = e[4]
		_gs[lay] = e[5] if p[0] else PackedFloat32Array()
		if _tops_next.has(k):
			_draft_tops[k] = _tops_next[k]
			_wets[lay] = _wets_in(e[4])
		elif _draft_tops.has(k):
			_draft_tops.erase(k)
			_wets[lay] = PackedFloat32Array()
		_wet_tile[lay] = 1 if _draft_tops.has(k) else 0
		_set_off(p, k, _whole(), line)
		_changed(k, lay, p[3])
	# a tile being made: its nodes the set's marks reach are read again before it's shown (_fill_job)
	if _job_key >= 0 and not _job_part:
		for m in _set:
			if _hits(_job_key, m):
				var rc: PackedInt32Array = _reach_rect(_job_key, m[1])
				_job_dirty_by.append([rc, m[0], m[4]])
				_job_dirty = rc if _job_dirty.is_empty() else _union(_job_dirty, rc)
	if not _held.is_empty() and not bool(_held["part"]):
		for m in _set:
			if _hits(int(_held["k"]), m):
				var rc: PackedInt32Array = _reach_rect(int(_held["k"]), m[1])
				(_held["dby"] as Array).append([rc, m[0], m[4]])
				_held["dirty"] = rc if (_held["dirty"] as PackedInt32Array).is_empty() else _union(_held["dirty"], rc)
	if WorldCraters.globeFlatten():
		_reseat_due = true   # a level floor may have moved the ground: _crater_slice sets what stands on it again
	sets += 1
	set_frames.append(_frame - _set_at)
	if set_frames.size() > 256:
		set_frames.pop_front()
	_set_over()
	_kept = true
	_hides()


## A draft that can't be a copy any more: its layer is free, the wider tile is drawn there, and it's made whole next.
func _let_go(k: int) -> void:
	var lay: int = int(_layer[k])
	_off_tile(k, _whole())
	_layer.erase(k)
	_touched.erase(k)
	_keys[lay] = -1
	_drafts.erase(k)
	_draft_of.erase(k)
	_draft_dug.erase(k)
	_draft_tops.erase(k)
	_unburnt.erase(k)
	version += 1
	_stored.append([version, k, k])
	_to_seal[k] = true
	if _stored.size() > STORED_LOG:
		_stored.pop_front()
	walks += 1
	_walk_at = _frame
	if not _whole_next.has(k):
		_whole_next.append(k)


## A stored tile's new numbers, to the graphics card and the log.
func _changed(k: int, lay: int, done: Array = []) -> void:
	version += 1
	_stored.append([version, k, k])
	_to_seal[k] = true
	if _stored.size() > STORED_LOG:
		_stored.pop_front()
	_pl_up.erase(k)
	_stamp[lay] = _frame
	if _looked_at(k):
		_to_card(lay, done)
		spend(RenderLook.TILE_STEADY_SHOW_US)
	else:
		_card_late[lay] = true   # (hundreds in one frame after a great blow: those in the picture are enough for it)
	walks += 1
	_walk_at = _frame
	_owed = false


## Can the job's nodes be worked out from their bare ground, which the tile keeps (_quick_rows)? Not where a groove has a raised lip, nor where the ground's own height is the strip's.
func _quick_start(k: int) -> void:
	_job_quick = quick and reach_scale == 1.0 and not _lipped and not (_job_band and not _has_pads) and not WorldStore.flatClipped and not WorldStore.flatArgmax
	if not _job_quick:
		return
	_q_at = -1
	_job_regroove = false
	for e in _job_by:
		_job_regroove = _job_regroove or ((e as Array).size() > 2 and bool(e[2]))
	var n: int = level_n((k >> 3) & 7)
	var mid: Vector3 = node_dir(k & 7, n, (k >> 6) & 511, (k >> 15) & 511, CELLS / 2, CELLS / 2)
	var w: float = 0.85 * edge() / float(n)
	_job_heap_at = []
	for q in _heaps_at:
		if _hide.has(q):
			continue
		var m: Array = _heap_of(q)
		if ((m[0] as Vector3) - mid).length() * R < float(m[1]) + w:
			_job_heap_at.append([m[0], (float(m[1]) / R) * (float(m[1]) / R)])
	_job_sea = _job_was_wet or _recs_reach(k)[1]
	for q in (_holds if not _job_sea and not WorldFill.floodOn() else PackedInt32Array()):   # (with the planet's own water every point asks for its holes': _hole_wet)
		var o: int = q * WorldStore.STRIDE
		var kd: int = int(_S.store[o])
		var at := Vector3(_S.store[o + 1], _S.store[o + 2], _S.store[o + 3])
		var reach: float = WorldStore.REACH_R * float(_S.store[o + 4])
		if kd == WorldStore.KIND_TRENCH or kd == WorldStore.KIND_SCAR:
			var to := Vector3(_S.store[o + 4], _S.store[o + 5], _S.store[o + 6])
			reach = 2.0 * float(_S.store[o + 8]) + 0.5 * (to - at).length() * R
			at = 0.5 * (at + to)
		if (at - mid).length() * R < reach + w:
			_job_sea = true
			break


## Heap q's middle and how far it reaches (a stopped body's ridge further than its record: RenderSlideHeap).
func _heap_of(q: int) -> Array:
	var o: int = q * WorldStore.STRIDE
	var reach: float = float(_S.store[o + 4])
	if RenderSlideHeap.active():
		reach = maxf(reach, RenderSlideHeap.shape(_S.store, q, R, 0).far)
	return [Vector3(_S.store[o + 1], _S.store[o + 2], _S.store[o + 3]), reach + 2.0]


## The marks round the job's nodes, but those it leaves out, oldest first (the _q_ lists). Grooves only as far as they're cut: one still to come is cut into a job as into any tile (_cut_tile).
func _quick_list() -> void:
	_q_at = _cut_count
	for a in [_q_kind, _q_mid, _q_per, _q_out, _q_dep, _q_rim, _q_lev, _q_a0, _q_run, _q_rper, _q_wide, _q_ring]:
		a.clear()
	var k: int = _job_key
	var fine: bool = ((k >> 3) & 7) >= RenderLook.TILE_GROOVE_LEVEL
	var c0: Vector3 = _point_dir(k, _job_rect[0] - 1, _job_rect[1] - 1)
	var c1: Vector3 = _point_dir(k, _job_rect[2] - 1, _job_rect[3] - 1)
	var mid: Vector3 = (c0 + c1).normalized()
	var wide: float = 0.6 * maxf((c1 - c0).length(), (_point_dir(k, _job_rect[0] - 1, _job_rect[3] - 1) - _point_dir(k, _job_rect[2] - 1, _job_rect[1] - 1)).length()) * R + 1.0
	var ent: Dictionary = WorldStore._index(_S)
	var st: PackedFloat64Array = _S.store
	var at: Vector3 = mid * R
	var got: Dictionary = {}
	for ix in range(WorldStore._box(at.x - wide), WorldStore._box(at.x + wide) + 1):
		for iy in range(WorldStore._box(at.y - wide), WorldStore._box(at.y + wide) + 1):
			for iz in range(WorldStore._box(at.z - wide), WorldStore._box(at.z + wide) + 1):
				for q in ent.grid.get(WorldStore._key(ix, iy, iz), PackedInt32Array()):
					got[q] = true
	var list: Array = got.keys()
	list.sort()
	var fade: float = WorldCraters.globeFlattenFade()
	for r in list:
		if ent.sup.has(r) and not _back.has(r):
			continue
		var o: int = int(r) * WorldStore.STRIDE
		var kd: int = int(st[o])
		var a0 := Vector3(st[o + 1], st[o + 2], st[o + 3])
		if _hide.has(r):
			if kd == WorldStore.KIND_CRATER and fine and take_now and (a0 - mid).length() * R < wide + float(st[o + 4]):   # (one that waits: only the grooves it takes)
				_quick_add(3, a0, (R / float(st[o + 4])) * (R / float(st[o + 4])), 1.0, 0.0, 0.0, 0.0)
			continue
		if kd == WorldStore.KIND_CRATER:
			var rad: float = float(st[o + 4])
			var out: float = maxf(fade, 1.0 + WorldCrater.RIM_OUT if float(st[o + 6]) != 0.0 else 1.0)
			if (a0 - mid).length() * R < wide + out * rad:
				_quick_add(0, a0, (R / rad) * (R / rad), out * out, float(st[o + 5]), float(st[o + 6]), WorldStore._centreGround(_S, ent, r))
				_q_ring[_q_ring.size() - 1] = int(r)
		elif kd == WorldStore.KIND_SCORCH and fine:
			var rad: float = float(st[o + 4])
			if (a0 - mid).length() * R < wide + rad:
				_quick_add(1, a0, (R / rad) * (R / rad), 1.0, float(st[o + 5]), 0.0, 0.0)
		elif (kd == WorldStore.KIND_TRENCH or kd == WorldStore.KIND_SCAR) and fine and not _cuts.has(r) and not _late.has(r):
			var b0 := Vector3(st[o + 4], st[o + 5], st[o + 6])
			var half: float = float(st[o + 8])
			var ball: float = half + 0.5 * (b0 - a0).length() * R
			if (0.5 * (a0 + b0) - mid).length() * R < wide + ball:
				_quick_add(2, 0.5 * (a0 + b0), (R / ball) * (R / ball), 1.0001, float(st[o + 7]), 0.0, 0.0)
				var e: int = _q_kind.size() - 1
				var run: Vector3 = b0 - a0
				_q_a0[e] = a0
				_q_run[e] = run
				_q_rper[e] = 1.0 / run.length_squared() if run.length_squared() > 1.0e-24 else 0.0
				_q_wide[e] = (R / half) * (R / half)


## The hill round the list's crater e: 16 readings of the bare ground the first time anybody asks (the match has asked, where a body went near it).
func _q_hill(e: int) -> PackedFloat64Array:
	if _q_ring[e] is int:
		_q_ring[e] = WorldStore._hillRing(_S, WorldStore._index(_S), _q_ring[e])
	return _q_ring[e]


func _quick_add(kind: int, mid: Vector3, per: float, out: float, dep: float, rim: float, lev: float) -> void:
	_q_kind.append(kind)
	_q_mid.append(mid)
	_q_per.append(per)
	_q_out.append(out)
	_q_dep.append(dep)
	_q_rim.append(rim)
	_q_lev.append(lev)
	_q_a0.append(Vector3.ZERO)
	_q_run.append(Vector3.ZERO)
	_q_rper.append(0.0)
	_q_wide.append(0.0)
	_q_ring.append(null)


## The job's nodes that its marks reach, worked out: the bare ground the tile keeps and the marks round it by WorldStore._sum's and combine's own rules, written out. Read whole
## (_field_node) a node takes 30 to 60 millionths of a second, most of it the planet's own height, twice; a big crater's took seconds at the fill's least slice. False: the frame's time is up, and it goes on from this
## row. A node in a heap is left for the whole read, after the rows.
func _quick_rows(t0: int, budget_us: int) -> bool:
	if _q_at != _cut_count:
		_quick_list()
	var k: int = _job_key
	var fc: Array = FACES[k & 7]
	var n: int = level_n((k >> 3) & 7)
	var size: float = 2.0 / float(n)
	var i: float = float((k >> 6) & 511)
	var j: float = float((k >> 15) & 511)
	var held: bool = not _job_free or _edge_held(n)
	var far: float = float(n) if held else INF
	var low: float = 0.0 if held else -INF
	var a0: int = _job_rect[0]
	var rw: int = _job_rect[2] - a0 + 1
	var su := PackedVector3Array()
	for a in range(a0, a0 + rw):   # (node_dir's own sum, its tangents once a column and once a row)
		su.append((fc[0] as Vector3) + (fc[1] as Vector3) * tan((-1.0 + clampf(i + float(a - 1) / float(CELLS), low, far) * size) * PI / 4.0))
	var tests: Array = []
	for e in _job_by:
		tests.append(e[1])
	var kinds: PackedInt32Array = _q_kind
	var mids: PackedVector3Array = _q_mid
	var pers: PackedFloat32Array = _q_per
	var outs: PackedFloat32Array = _q_out
	var en: int = kinds.size()
	var flat: bool = WorldCraters.globeFlatten()
	var cut_only: bool = flat and WorldCraters.globeCutOnly()
	var rim_ease: bool = cut_only and WorldCraters.G_RIM_EASE
	var repose: float = WorldCraters.globeRepose()
	var floor_cut: bool = WorldTrench.cutsFromFloor()
	var every: bool = _job_regroove or not floor_cut or old_cut   # (else every groove there is has been cut into this tile already: where it holds none, there is none)
	var ease: float = 1.0 / (WorldCraters.globeFlattenFade() - 1.0)
	var holds: bool = _floor_holds()
	var spare: float = WorldCraters.globeFlattenSpare() * 0.999
	var fade_at: float = WorldCraters.globeFlattenFade()
	var lip_in: float = 1.0 - WorldCrater.RIM_IN
	var lo: float = WorldCraters.globeFloor()
	var hi: float = WorldCraters.globeCeil()
	var sea: bool = _job_sea and _job_recs and _job_wet
	var holes: bool = _job_wet and WorldFill.floodOn()
	while _job_at < _job_n:
		var b: int = _job_rect[1] + _job_at / rw
		var sv: Vector3 = (fc[2] as Vector3) * tan((-1.0 + clampf(j + float(b - 1) / float(CELLS), low, far) * size) * PI / 4.0)
		var q: int = b * TEX + a0 - 1
		var did: int = 0
		for s0 in su:
			q += 1
			var d: Vector3 = (s0 + sv).normalized()
			var hit: bool = false
			for m in tests:
				var v: Vector3 = d * R - (m[0] as Vector3)
				if float(m[2]) > 0.0:
					v -= (m[1] as Vector3) * clampf(v.dot(m[1]) / float(m[2]), 0.0, 1.0)
				if v.length_squared() < float(m[3]):
					hit = true
					break
			if not hit:
				continue
			for e in _job_heap_at:
				if (d - (e[0] as Vector3)).length_squared() < float(e[1]):
					hit = false
					break
			if not hit:
				_job_read[q] = 2
				_job_left = true
				continue
			did += 1
			var bare: float = _job_b[q]
			var sum: float = 0.0
			var over: float = 0.0   # what of the sum the vertex stage's bowls don't draw
			var lift: float = 0.0
			var g: float = 0.0
			var in_bowl: bool = false
			var deep_in: float = 0.0   # how far inside the rim of an older bowl the point lies (WorldStore._sum's deepIn, midIn)
			var mid_in: float = 0.0
			var cuts: bool = every or _job_g[q] != 0.0
			var w_most: float = 0.0
			var w_all: float = 0.0
			var w_lev: float = 0.0
			var held_most: float = 0.0
			for e in range(en):
				var u2: float = (d - mids[e]).length_squared() * pers[e]
				if u2 >= outs[e]:
					continue
				if kinds[e] == 3:
					if g < 0.0 and floor_cut:
						g *= WorldTrench.grooveKept(sqrt(u2))
					continue
				if kinds[e] == 0:
					var u: float = sqrt(u2)
					var p: float = 0.0
					var rim: float = _q_rim[e]
					if u2 < 1.0:
						p = -_q_dep[e] * (1.0 - u2) * (1.0 - u2)
						if u > lip_in and rim != 0.0:
							var a: float = (u - lip_in) / WorldCrater.RIM_IN
							p += rim * a * a * (3.0 - 2.0 * a)
						if g < 0.0 and floor_cut:   # a newer bowl takes the grooves under it with it
							g *= WorldTrench.grooveKept(u)
					elif rim != 0.0 and u < 1.0 + WorldCrater.RIM_OUT:
						var a: float = (u - 1.0) / WorldCrater.RIM_OUT
						p = rim * (1.0 - a * a * (3.0 - 2.0 * a))
					if in_bowl and p > 0.0:   # a newer rim isn't laid inside an older bowl; the bowls drawn have it
						var kept_p: float = maxf(0.0, minf(p - repose * deep_in, p * (1.0 - mid_in))) if rim_ease else 0.0   # (globe.rimEase: it falls away inwards)
						sum += kept_p
						over -= p - kept_p
					else:
						sum += p
					if cut_only and u2 < 1.0:
						in_bowl = true
						if rim_ease:
							deep_in = maxf(deep_in, (1.0 - u) * R / sqrt(pers[e]))
							mid_in = maxf(mid_in, minf(1.0, 2.0 * (1.0 - u)))
					var w: float = 1.0 - clampf((u - 1.0) * ease, 0.0, 1.0) if flat else 0.0
					if w > 0.0:
						w *= w * (3.0 - 2.0 * w)
						if cut_only:
							var one: float = w * minf(0.0, _q_lev[e] - bare)
							if holds and one < lift and -one > spare * (fade_at - u) / sqrt(pers[e]) * R:   # (floor_most is never less than that)
								one = maxf(one, -floor_most(_q_hill(e), d - mids[e], u, R / sqrt(pers[e])))
							lift = minf(lift, one)
						else:
							if holds:
								held_most = maxf(held_most, floor_most(_q_hill(e), d - mids[e], u, R / sqrt(pers[e])))
							w_most = maxf(w_most, w)
							w_all += w
							w_lev += w * _q_lev[e]
				elif kinds[e] == 1:
					g = minf(g, -_q_dep[e] * (1.0 - u2) * (1.0 - u2))
				elif cuts:
					var v: Vector3 = d - _q_a0[e]
					var run: Vector3 = _q_run[e]
					var t: float = 1.0 - (v - run * clampf(v.dot(run) * _q_rper[e], 0.0, 1.0)).length_squared() * _q_wide[e]
					if t > 0.0:
						g = minf(g, -_q_dep[e] * t * t)
			if w_all > 0.0:
				lift = w_most * (w_lev / w_all - bare)
				if holds:
					lift = clampf(lift, -held_most, held_most)
			var all: float = sum + lift
			if g < 0.0:
				all = minf(all, g) if all <= 0.0 and not floor_cut else all + g
			var mk: float = clampf(all, lo + minf(lift, 0.0), hi + maxf(lift, 0.0)) - (sum - over)
			var h: float = bare + mk
			_job_h[q] = h
			_job_g[q] = g
			var wet: float = WorldField.recordWater(_S, d.x, d.y, d.z, h, null, not holes) if sea else 0.0
			if holes:
				wet = _hole_wet(d.x, d.y, d.z, h, bare, sum - over, wet)
			_job_t[q] = wet
			if wet != 0.0 or h < 0.0:
				_job_any_wet = true
			var o: int = q * 4
			var wq: int = wet_code(wet)
			_job_c[o + 1] = wq & 255
			_job_c[o + 2] = wq >> 8
			_job_c[o + 3] = _mark_byte(0.0, maxf(0.0, -mk))
			_fine_note(_job_c, q, maxf(0.0, -mk))
			_job_read[q] = 1
		quick_nodes += did
		rebake_nodes += did
		reads += did
		_job_reads += did
		_job_at += rw
		spend(rw * RenderLook.TILE_STEADY_SKIP_US + did * RenderLook.TILE_STEADY_QUICK_US)
		if _job_at < _job_n and clock_us() - t0 > budget_us:
			return false
	_job_quick = false
	_job_at = 0 if _job_left else _job_n
	return true


## The mark's reach on the sphere, for its rect on a tile: eight points round each end of its arc (a disc's: round its middle) at its reach
## over the cosine of a sixteenth turn, so each octagon holds its disc, and the hull of the two the band along the arc.
func _reach_ring(a0: Vector3, b0: Vector3, reach: float) -> Array:
	var ring: Array = []
	var rr: float = reach / cos(PI / 8.0) / R
	for c in ([a0] if a0.is_equal_approx(b0) else [a0, b0]):
		var t1: Vector3 = (c as Vector3).cross(Vector3.UP if absf(c.y) < 0.9 else Vector3.RIGHT).normalized()
		var t2: Vector3 = (c as Vector3).cross(t1)
		for q in range(8):
			var ang: float = float(q) * PI / 4.0
			ring.append(((c as Vector3) + (t1 * cos(ang) + t2 * sin(ang)) * rr).normalized())
	return ring


## The nodes of tile k in the ring's hull, and one more each way: [a0, b0, a1, b1], the job's indices, inclusive. The tile face's mapping keeps
## a great circle straight and each axis in order, so the hull's box is its points' box. The whole tile if a point is off the face's side.
func _reach_rect(k: int, ring: Array) -> PackedInt32Array:
	var fc: Array = FACES[k & 7]
	var n: float = float(level_n((k >> 3) & 7))
	var i: float = float((k >> 6) & 511)
	var j: float = float((k >> 15) & 511)
	var la: float = INF
	var lb: float = INF
	var ha: float = -INF
	var hb: float = -INF
	for p in ring:
		var w: float = (fc[0] as Vector3).dot(p)
		if w < 0.25:
			return _whole()
		var ga: float = ((atan((fc[1] as Vector3).dot(p) / w) / (PI / 4.0) + 1.0) * 0.5 * n - i) * float(CELLS) + 1.0
		var gb: float = ((atan((fc[2] as Vector3).dot(p) / w) / (PI / 4.0) + 1.0) * 0.5 * n - j) * float(CELLS) + 1.0
		la = minf(la, ga)
		ha = maxf(ha, ga)
		lb = minf(lb, gb)
		hb = maxf(hb, gb)
	return PackedInt32Array([clampi(int(floor(la)) - 1, 0, TEX - 1), clampi(int(floor(lb)) - 1, 0, TEX - 1), clampi(int(ceil(ha)) + 1, 0, TEX - 1), clampi(int(ceil(hb)) + 1, 0, TEX - 1)])


func _whole() -> PackedInt32Array:
	return PackedInt32Array([0, 0, TEX - 1, TEX - 1])


## A tile a new mark reaches, asked to be baked again: its rect grows to hold the new one's, and it stays due from its first ask.
func _ask_rebake(k: int, rc: PackedInt32Array, at: int, by: Array) -> void:
	_touch(k, rc)
	if _rebake.has(k):
		rc = _union(_rebake_rect[k], rc)
		(_rebake_by[k] as Array).append_array(by)
		if at >= 0:
			_rebake[k] = mini(int(_rebake[k]), at)
	else:
		_rebake[k] = _frame if at < 0 else at
		_rebake_by[k] = by
	_rebake_rect[k] = rc
	var n: int = level_n((k >> 3) & 7)
	var d0: Vector3 = node_dir(k & 7, n, (k >> 6) & 511, (k >> 15) & 511, rc[0] - 1, rc[1] - 1)
	var d1: Vector3 = node_dir(k & 7, n, (k >> 6) & 511, (k >> 15) & 511, rc[2] - 1, rc[3] - 1)
	_rebake_mid[k] = [(d0 + d1).normalized(), 0.5 * (d1 - d0).length() * R]


## A mark's nodes on a tile still baking for the first time (the job going, or the one set aside): asked once it's stored.
func _dirty(k: int, rc: PackedInt32Array, m: Array) -> void:
	if k == _job_key:
		_job_dirty_by.append([rc, m])
		if _job_dirty.is_empty():
			_job_dirty_at = _frame
		_job_dirty = rc if _job_dirty.is_empty() else _union(_job_dirty, rc)
	else:
		(_held["dby"] as Array).append([rc, m])
		var hd: PackedInt32Array = _held["dirty"]
		if hd.is_empty():
			_held["dat"] = _frame
		_held["dirty"] = rc if hd.is_empty() else _union(hd, rc)


func _union(p: PackedInt32Array, q: PackedInt32Array) -> PackedInt32Array:
	return PackedInt32Array([mini(p[0], q[0]), mini(p[1], q[1]), maxi(p[2], q[2]), maxi(p[3], q[3])])


## Each waiting rebake's leave, this frame: none within TILE_REBAKE_NEAR of a body (his feet are drawn on the old ground till it's baked),
## up to TILE_REBAKE_WAIT frames at TILE_REBAKE_FAR and past. A rebake is due at its first ask plus its leave.
func _rebake_waits() -> void:
	var at: Array = []
	for f in (SimStage.bodies(_S) if _S.stage != null else _S.fighters):
		at.append(dir_at(float(f.x), float(f.z) if "z" in f else 0.0, _S.frame))
	_wait.clear()
	_set_leave = 0 if still else RenderLook.TILE_REBAKE_WAIT
	for k in _rebake:
		if together and _set_leave <= 0:
			return   # (one leave for them all, and there's none)
		var m: Array = _rebake_mid[k]
		var d: float = INF
		for b in at:
			d = minf(d, ((m[0] as Vector3) - (b as Vector3)).length())
		d = maxf(0.0, d * R - float(m[1]))
		_wait[k] = int(round(float(RenderLook.TILE_REBAKE_WAIT) * clampf((d - RenderLook.TILE_REBAKE_NEAR) / (RenderLook.TILE_REBAKE_FAR - RenderLook.TILE_REBAKE_NEAR), 0.0, 1.0)))
		_set_leave = mini(_set_leave, int(_wait[k]))


## The frame a waiting rebake is due: its first ask plus its leave.
func _due_of(k: int) -> int:
	if together:
		return _set_at + _set_leave   # (its set's: they're shown together)
	return int(_rebake[k]) + int(_wait.get(k, RenderLook.TILE_REBAKE_WAIT))


## The rebake due first: of two due together the finer (the one drawn under the feet), then the first asked. A rebake that's due sets aside
## a job that isn't (fill), and nothing asked after its due frame is due before it: so it's begun at most its leave after its ask, and
## then only after the rebakes due before it.
func _rebake_pick() -> int:
	var best: int = -1
	var bd: int = 0
	var bl: int = -1
	for k in _rebake:
		var kl: int = (int(k) >> 3) & 7
		if together:   # (all due together: the finest first)
			if kl > bl:
				best = k
				bl = kl
				if kl == LEVELS - 1:
					break
			continue
		var due: int = _due_of(k)
		if best < 0 or due < bd or (due == bd and kl > bl):
			best = k
			bd = due
			bl = kl
	return best


func _begin_rebake(k: int, due: bool) -> void:
	var rc: PackedInt32Array = _rebake_rect[k]
	var by = _rebake_by[k]
	if not _held.is_empty() and int(_held["k"]) == k:
		if _held["by"] == null:
			by = null
		else:
			(by as Array).append_array(_held["by"])
		rc = _union(rc, _held["rect"])   # the same tile's job set aside: its nodes may predate the marks that asked this, so this reads them all
		_held = {}
	var asked: int = int(_rebake[k])
	var late: int = _frame - _due_of(k)
	_rebake.erase(k)
	_rebake_rect.erase(k)
	_rebake_by.erase(k)
	_rebake_mid.erase(k)
	_wait.erase(k)
	if _layer.has(k):
		rebakes += 1
		rebake_wait_most = maxi(rebake_wait_most, _frame - asked)
		rebake_late_most = maxi(rebake_late_most, late)
		_start(k, rc, null if rebake_whole else by)
		rebake_boxes += _job_n
		_job_due = due or together   # (a set's tile is never set aside half done)
		_set_last = true


## The job going, set aside where it stopped (a rebake that's due comes first), and taken up again.
func _hold() -> void:
	_held = {"k": _job_key, "at": 0 if _job_left else _job_at, "rect": _job_rect, "n": _job_n, "h": _job_h, "t": _job_t, "c": _job_c, "wet": _job_any_wet, "was": _job_was_wet,
		"recs": _job_recs, "jw": _job_wet, "band": _job_band, "marks": _job_marks, "dirty": _job_dirty, "dat": _job_dirty_at,
		"dby": _job_dirty_by, "by": _job_by, "part": _job_part, "read": _job_read, "reads": _job_reads, "skips": _job_skips, "free": _job_free, "from": _job_from, "g": _job_g, "b": _job_b}
	_job_h = PackedFloat32Array()
	_job_g = PackedFloat32Array()
	_job_t = PackedFloat32Array()
	_job_c = PackedByteArray()
	_job_key = -1


func _resume() -> void:
	_set_last = false
	_job_key = int(_held["k"])
	_job_at = int(_held["at"])
	_job_rect = _held["rect"]
	_job_n = int(_held["n"])
	_job_h = _held["h"]
	_job_g = _held["g"]
	_job_t = _held["t"]
	_job_c = _held["c"]
	_job_any_wet = bool(_held["wet"])
	_job_was_wet = bool(_held["was"])
	_job_recs = bool(_held["recs"])
	_job_wet = bool(_held["jw"])
	_job_lakes = _lakes_reach(_job_key)
	_job_band = bool(_held["band"])
	_job_marks = bool(_held["marks"])
	_job_heaps = _job_marks and _heaps_now()
	_job_earth = RenderSlideHeap.of(_S, R) if _job_heaps and RenderSlideHeap.active() else []
	_job_dirty = _held["dirty"]
	_job_dirty_at = int(_held["dat"])
	_job_dirty_by = _held["dby"]
	_job_by = _held["by"]
	_job_part = bool(_held["part"])
	_job_draft = _job_part and _drafts.has(_job_key)
	_job_read = _held["read"]
	_job_reads = int(_held["reads"])
	_job_skips = int(_held["skips"])
	_job_free = bool(_held["free"])
	_job_from = int(_held["from"])
	_job_b = _held["b"]
	_job_quick = false
	_job_left = false
	_hide_use(_hide_job if _job_part else _hide_all, _back_job if _job_part else _back_all)
	if not _hide_heaps.is_empty() and not _job_earth.is_empty():
		_job_earth = _job_earth.filter(func(b) -> bool: return not _hide.has(b.k))
	_job_due = false
	_held = {}


## Where the bodies are for the lift: as this frame draws them (bodies), else where the match has them.
func _bodies_at() -> Array:
	if field_world and not bodies.is_empty():
		return bodies
	var out: Array = []
	for f in (SimStage.bodies(_S) if _S.stage != null else _S.fighters):
		out.append([float(f.x), float(f.z) if "z" in f else 0.0, sim_under(_S, float(f.x)) if field_world else 0.0])
	return out


## The columns under every body, read if they aren't yet (keep_off, once this frame's tiles are in).
func _bodies_off() -> void:
	var places: Array = _bodies_at()
	var now: Dictionary = {}
	# On a field world a body's own column and the neighbour he's nearest take his lift (_body_at) whatever their middles read, so those two are
	# only claimed for him (_off_claim), not read first; the third is read. On a turning line every column is read again, and this was a third of
	# the body offsets' reads a frame (the swing cost, docs/perf/rotation-drops-2026-12-19.md). The table comes out as it did.
	var at: Array = []
	var his: Dictionary = {}
	# The bowls under them asked of the store once (WorldStore.bowlsAtBatch: the bits bowlsAt gives, one lookup a box; docs/world/store-batch.md).
	var bs: Array = places if field_world else []
	var pl: Array = []
	var dirs := PackedFloat64Array()
	for f in bs:
		var p: Array = _body_place(f)
		pl.append(p)
		var d: Vector3 = p[2]
		dirs.append(d.x)
		dirs.append(d.y)
		dirs.append(d.z)
	var bw: PackedFloat64Array = WorldStore.bowlsAtBatch(_S, dirs) if not bs.is_empty() else PackedFloat64Array()
	for i in range(bs.size()):
		var e: Array = _body_lift(pl[i], bw[i])
		at.append(e)
		his[posmod(int(e[0]), SimConst.NC)] = true
		his[posmod(int(e[0]) + (1 if float(e[1]) >= 0.5 else -1), SimConst.NC)] = true
	for f in places:
		var fx: float = SimWrap.wrap(float(f[0]))
		var fc: int = int(floor(fx / SimConst.COL))
		for dc in [0, -1, 1]:
			var col: int = posmod(fc + dc, SimConst.NC)
			if his.has(col):
				_off_claim(col)
			else:
				_off_read(col)
	# The neighbours first, then the own columns: a column a body stands in carries his lift, never another's whose neighbour it is
	# (two bodies a column apart on a steep slope: at the 9b opening's tick 24 the one standing was drawn 30 units over the ground).
	for own in [false, true]:
		for e in at:
			for c in _body_at(e, own):
				now[c] = true
	for c in _body_cols:
		if not now.has(c):
			_off_read(int(c), true)   # he's gone: the column's middle again
	_body_cols = now


## A body's own column, and the neighbour he's nearest, take the lift read at his own place rather than at the column's middle:
## the lift is looked up by column (lift(), globe_place), and in a narrow trench the drawn ground changes by tens of units
## across one column. Every frame, for every body, on a field world (the strip's table reads its ground exactly). Whatever else
## stands in those columns takes his. own: his own column, else the neighbour (_bodies_off writes every neighbour before every own
## column). Returns the columns written.
func _body_at(e: Array, own: bool) -> Array:
	var fc: int = e[0]
	var t: float = e[1]
	var r: float = e[2]
	var g: float = e[3]
	var out: Array = []
	for c in [fc if own else fc + (1 if t >= 0.5 else -1)]:
		var col: int = posmod(c, SimConst.NC)
		var idx: int = col % OFF_N
		if _off_col[idx] != col:
			continue
		out.append(col)
		# the lift, and the ground the fade compares him with: on a trench's wall over a column whose middle is its floor, he read as flying
		if _off[idx * 2] != r or _off[idx * 2 + 1] != g:
			_off[idx * 2] = r
			_off[idx * 2 + 1] = g
			_off_dirty = true
	return out


## ... his column, his place across it, his direction (_body_lift's, the direction asked of the store for all of them at once) and the ground he stood on.
func _body_place(f: Array) -> Array:
	var fx: float = SimWrap.wrap(float(f[0]))
	var fc: int = int(floor(fx / SimConst.COL))
	return [fc, fx / SimConst.COL - float(fc), dir_at(fx, float(f[1]), _S.frame), float(f[2]) - strip_at(_S, fx)]   # (the strip's own marks aren't in the tiles: the vertex stage lays them on, and the match has them in his height)


## The ground the match has at strip x, store and all, as WorldTerrain.groundY reads it.
static func sim_under(S: SimState, x: float) -> float:
	var c: float = SimWrap.wrap(x) / SimConst.COL
	var fc: int = int(floor(c))
	return SimField.col(S, posmod(fc, SimConst.NC)) * (1.0 - (c - float(fc))) + SimField.col(S, posmod(fc + 1, SimConst.NC)) * (c - float(fc)) + strip_at(S, x)


## What the strip's own marks add there (S.deform): fallen buildings' rubble and craters where World keeps them off its store, nothing where the store has them all.
## Left out of sim_under until 2026-12-24: whoever stood on a heap was drawn as high over it again as the heap is.
static func strip_at(S: SimState, x: float) -> float:
	var c: float = SimWrap.wrap(x) / SimConst.COL
	var fc: int = int(floor(c))
	return lerpf(S.deform[posmod(fc, SimConst.NC)], S.deform[posmod(fc + 1, SimConst.NC)], c - float(fc))


## ... read once a frame for both: his column, his place across it, the lift there and the ground he stands on. bowls: WorldStore.bowlsAt at his direction.
## The lift is the ground drawn at his DRAWN place less the ground his drawn height stood on, so on the ground his feet are drawn on what's drawn.
func _body_lift(p: Array, bowls: float) -> Array:
	var fc: int = p[0]
	var t: float = p[1]
	var d: Vector3 = p[2]
	var g: float = p[3]
	var b: float = g - bowls   # less the bowls only (parts()[3] bit for bit, without measuring a level floor's lift): the tiles carry the rest of the store (_stand_ground)
	var r: float = maxf(height_at(d), 0.0) - (b if b >= WorldWater.SHORE_WET else maxf(b, 0.0))
	return [fc, t, r, g]


## A column of the table taken for a body's lift without reading its middle (_bodies_off: _body_at writes it at once), as _off_read takes it.
func _off_claim(col: int) -> void:
	var idx: int = col % OFF_N
	if _off_col[idx] != col:
		_off_open = true
		_off_col[idx] = col


## One column of the table, if it isn't read for that column yet: the drawn ground there less the ground he stands on. False
## when it was read already.
func _off_read(col: int, force: bool = false) -> bool:
	var idx: int = col % OFF_N
	if _off_col[idx] == col and not force:
		return false
	if _off_col[idx] != col:
		_off_open = true   # another column's place: that one waits if it's in reach
	_off_col[idx] = col
	var cx: float = (float(col) + 0.5) * SimConst.COL
	var d: Vector3 = dir_at(cx, 0.0, _S.frame)
	var b: float = float(_S.base[col]) if not field_world else _stand_ground(col, d)
	var r0: float = _off[idx * 2]
	var g0: float = _off[idx * 2 + 1]
	# Dry ground below sea level is drawn at the sea's level; past the shore he's on the water either way.
	_off[idx * 2] = maxf(height_at(d), 0.0) - (b if b >= WorldWater.SHORE_WET else maxf(b, 0.0))
	_off[idx * 2 + 1] = b if not field_world else 0.5 * (SimField.col(_S, col) + SimField.col(_S, (col + 1) % SimConst.NC))   # the ground he stands on, for the fade: a body over it by TILE_LIFT_FROM is flying
	if _off[idx * 2] != r0 or _off[idx * 2 + 1] != g0:
		_off_dirty = true
	return true


## The ground a fighter stands on at the middle of column col, less the planet store's marks (the tile ground draws those
## itself): the sim's own column read (SimField.col, as WorldTerrain.groundY has it, at the level a stand reads), less
## WorldStore.heightDelta there. The strip's deform is drawn by the rows, so it isn't in either.
func _stand_ground(col: int, d: Vector3) -> float:
	var g: float = 0.5 * (SimField.col(_S, col) + SimField.col(_S, (col + 1) % SimConst.NC))
	return g - WorldStore.bowlsAt(_S, d.x, d.y, d.z)   # less the bowls only (parts()[3] bit for bit, the lift not measured): the tiles carry the grooves and a level floor's lift (one not yet baked: he stands on the drawn, unbaked ground)


## The match's own ground at d less every hit, and the water's top over it (-1.0e9 where it's dry; the sea's is 0): what the near ramp starts from (RenderNearRamp). It asks no tile, so it's the same before one is made.
func line_ground(d: Vector3) -> Vector2:
	var h: float = _sim_ground(d)
	if h < 0.0:
		return Vector2(h, 0.0)
	var wet: float = WorldField.recordWater(_S, d.x, d.y, d.z, h)
	return Vector2(h, h + wet if wet > 0.0 else -1.0e9)


func _sim_ground(d: Vector3) -> float:
	return WorldField.applyRecords(_S, d.x, d.y, d.z, SimField.heightOf(int(_S.frame.seed), int(_S.frame.gen), 1, d.x, d.y, d.z))


## The table's columns are read again as the frames go on: all of them (the line turned),
func stale_off() -> void:
	_off_col.fill(-1)
	_off_open = true


## ... those from strip column a to b (unwrapped),
func _off_again(a: int, b: int) -> void:
	if b - a >= OFF_N:
		stale_off()
		return
	for c in range(a, b + 1):
		var col: int = posmod(c, SimConst.NC)
		if _off_col[col % OFF_N] == col:
			_off_col[col % OFF_N] = -1
			_off_open = true


## ... or those that stand on part rc of tile k, which was stored, baked again or let go: no other column's ground changed.
func _off_tile(k: int, rc: PackedInt32Array) -> void:
	var L: int = (k >> 3) & 7
	if L == 0:
		return   # every one is there from the load on
	if not field_world:
		stale_off()
		return
	var s: Array = _off_of(k, rc)
	_off_again(s[0], s[1])


## The columns that stand on part rc of tile k.
func _off_of(k: int, rc: PackedInt32Array) -> Array:
	var L: int = (k >> 3) & 7
	if L == 0 or not field_world:
		return [0, -1]
	var n: int = level_n(L)
	var at: Array = []
	for a in [clampi(rc[0] - 2, 0, CELLS), clampi(rc[2], 0, CELLS)]:   # a node is drawn a cell either way of it
		for b in [clampi(rc[1] - 2, 0, CELLS), clampi(rc[3], 0, CELLS)]:
			at.append(node_dir(k & 7, n, (k >> 6) & 511, (k >> 15) & 511, a, b))
	return _off_span(at, 0.0)


## The columns of the line, unwrapped, that a great circle's shape with these corners can hold, and `pad` units round it; none ([0, -1]) if it's wholly to one side.
func _off_span(at: Array, pad: float) -> Array:
	var fr: Array = frame_at(0.0, _S.frame)
	var x0: float = 0.0
	var lo: float = 0.0
	var hi: float = 0.0
	var za: float = INF
	var zb: float = -INF
	for i in range(at.size()):
		var d: Vector3 = at[i]
		var x: float = atan2(d.dot(fr[1]), d.dot(fr[0])) * R
		if i == 0:
			x0 = x
		var dx: float = wrapf(x - x0, -PI * R, PI * R)
		lo = minf(lo, dx)
		hi = maxf(hi, dx)
		var z: float = asin(clampf(d.dot(fr[2]), -1.0, 1.0)) * R
		za = minf(za, z)
		zb = maxf(zb, z)
	pad = pad * 1.05 + SimConst.COL   # (a chord is shorter than its arc)
	if za > pad or zb < -pad:
		return [0, -1]
	return [int(floor((x0 + lo - pad) / SimConst.COL)), int(ceil((x0 + hi + pad) / SimConst.COL))]


## A stored layer's own height at a place on it, in its nodes (the ring outside the tile is row 0): as tile_node reads it, on the lattice's flat triangles.
func layer_height(lay: int, gx: float, gy: float) -> float:
	var hs: PackedFloat32Array = _hs[lay]
	var i: int = clampi(int(floor(gx + 1.0e-4)), 0, TEX - 2)
	var j: int = clampi(int(floor(gy + 1.0e-4)), 0, TEX - 2)
	var fx: float = clampf(gx - float(i), 0.0, 1.0)
	var fy: float = clampf(gy - float(j), 0.0, 1.0)
	var k: int = j * TEX + i
	if fx + fy <= 1.0:
		return hs[k] + fx * (hs[k + 1] - hs[k]) + fy * (hs[k + TEX] - hs[k])
	return hs[k + TEX + 1] + (1.0 - fx) * (hs[k + TEX] - hs[k + TEX + 1]) + (1.0 - fy) * (hs[k + 1] - hs[k + TEX + 1])


## ... and what the new craters' level floors move it by there (tile_node's own; floors). d: the place's direction, h: layer_height's.
func layer_floor(lay: int, gx: float, gy: float, d: Vector3, h: float) -> float:
	if floors.is_empty() or ((_keys[lay] >> 3) & 7) == 0:
		return 0.0
	var i: int = clampi(int(floor(gx + 1.0e-4)), 0, TEX - 2)
	var j: int = clampi(int(floor(gy + 1.0e-4)), 0, TEX - 2)
	var fa: float = clampf(gx - float(i), 0.0, 1.0)
	var fb: float = clampf(gy - float(j), 0.0, 1.0)
	return _floor_at(d, h, lay, j * TEX + i, fa, fb, false)


## The lift the shared placement gives what stands at strip x, height y, depth z (bend.gdshaderinc globe_lift's twin).
func lift(x: float, y: float, z: float) -> float:
	var idx: int = posmod(int(floor(x / SimConst.COL)), SimConst.NC) % OFF_N
	var over: float = y - _off[idx * 2 + 1]
	return _off[idx * 2] * (1.0 - smoothstep(RenderLook.TILE_LIFT_FROM, RenderLook.TILE_LIFT_TO, over)) * (1.0 - smoothstep(RenderLook.TILE_LIFT_Z0, RenderLook.TILE_LIFT_Z1, absf(z)))


## The cover's, the trees' and the props' feet: on the planet's ground, a slice a frame. Nothing stands in the sea.
## own: whoever placed them sets them on new ground too.
func add_feet(mm: MultiMesh, own: bool = false) -> void:
	if mm != null and mm.instance_count > 0:
		_foots.append([mm, 0])
		if own:
			_feet_own[mm] = true


func feet_left() -> int:
	return _foots.size()


## A crater takes what stands in it (Art: the cover inside a crater is removed), a few shapes a frame. By the bowl's own cut: with the crater
## flatten on, what stays where a level floor moved the ground (the store's sum less its bowls, which the tiles carry) is set on the drawn
## ground again (a shape the move puts in the sea goes, as at its first setting), and the pass runs again once the tiles a new mark reached
## are baked again, so it reads them baked. With the flatten off nothing is moved and the pass is the same as ever.
func _crater_slice() -> void:
	if ground == null:
		return
	if ground.crater_gen != _crater_seen:
		_crater_seen = ground.crater_gen
		_crater_k = 0
	elif _reseat_due and _crater_k >= _standing.size() and _rebake.is_empty() and _job_key < 0 and _held.is_empty() and not _set_open:
		_reseat_due = false
		_crater_k = 0
	var flat: bool = WorldCraters.globeFlatten()
	var n: int = mini(_crater_k + RenderLook.TILE_CRATER_CHECKS, _standing.size())
	while _crater_k < n:
		var e: Array = _standing[_crater_k]
		_crater_k += 1
		if int(e[1]) < 0:   # a groove took it
			e[1] = -2   # (out of the list: _close puts it back in)
			_standing[_crater_k - 1] = _standing[_standing.size() - 1]
			_standing.pop_back()
			n = mini(n, _standing.size())
			_crater_k -= 1
			continue
		var xw: float = SimWrap.wrap(float(e[2]))
		var i: int = int(xw / SimConst.COL) % SimConst.NC
		var cd: Vector3 = dir_at(float(e[2]), float(e[3]), _S.frame0 if field_world else null)
		var pp: PackedFloat64Array = WorldStore.parts(_S, cd.x, cd.y, cd.z)
		var lift: float = pp[0] - pp[3]   # the level floor's (0 with the flatten off)
		var gone: bool = ground.offset_at(_S, i, xw, float(e[3])) + WorldStore.combine(pp[0], pp[1], pp[2], pp[4]) - lift < STAND_LEFT
		if not gone and flat and lift != 0.0:
			var fh: float = height_at(cd)
			gone = fh < WorldWater.SHORE_WET or (field_world and WorldField.recordWater(_S, cd.x, cd.y, cd.z, fh) > 0.0)
			if not gone:
				var mt: MultiMesh = e[0]
				var tt: Transform3D = mt.get_instance_transform(int(e[1]))
				if tt.origin.y != fh:
					tt.origin.y = fh
					mt.set_instance_transform(int(e[1]), tt)
		if gone:
			var mm: MultiMesh = e[0]
			var t: Transform3D = mm.get_instance_transform(int(e[1]))
			t.basis = t.basis.scaled(Vector3.ZERO)
			mm.set_instance_transform(int(e[1]), t)
			e[1] = -3
			_standing[_crater_k - 1] = _standing[_standing.size() - 1]
			_standing.pop_back()
			n = mini(n, _standing.size())
			_crater_k -= 1


## Tile k has new ground: what stands on it is set down again. The load sets every foot on the finest tile there is by then, and that's points 512 units apart but near the start: one tree in five stood
## 15 units and more over its ground, or in it, once the fine tiles had come (docs/rendering/feet-follow.md).
func _feet_ask(k: int) -> void:
	if not feet_follow or _stand_by.is_empty():
		return
	const G: int = RenderLook.TILE_GROOVE_LEVEL
	var f: int = k & 7
	var L: int = (k >> 3) & 7
	var i: int = (k >> 6) & 511
	var j: int = (k >> 15) & 511
	if L >= G:
		var on: int = key_of(f, G, i >> (L - G), j >> (L - G))
		if _stand_by.has(on) and not _feet_due.has(on):
			_feet_due[on] = _frame
		return
	var n: int = 1 << (G - L)
	for b in range(n):
		for a in range(n):
			var on: int = key_of(f, G, i * n + a, j * n + b)
			if not _stand_by.has(on):
				continue
			var finer: bool = false   # finer ground lies there already: what stands on it stays as it is
			for up in range(G - L):
				finer = finer or _layer.has(key_of(f, G - up, (i * n + a) >> up, (j * n + b) >> up))
			if not finer and not _feet_due.has(on):
				_feet_due[on] = _frame


## ... in the frame the ground is drawn, up to FEET_A_FRAME things; the rest FEET_LATE frames later at most, whatever it costs (until 29 December 2026 one tile's at least and the rest as the fill's time allowed: up to 5 frames late).
func _feet_slice(t0: int, budget_us: int) -> void:
	if _feet_due.is_empty() or not _foots.is_empty():   # (while the load still sets them, those set already wait for it)
		return
	var wall: int = Time.get_ticks_usec()
	var did: Array = [0, 0, 0]
	for on in _feet_due.keys():
		if feet_soon and int(did[1]) > 0 and int(did[1]) + _stand_by.get(on, []).size() > FEET_A_FRAME and _frame - int(_feet_due[on]) < FEET_LATE:
			continue
		_feet_due.erase(on)
		did[0] += 1
		for e in _stand_by.get(on, []):
			if int(e[1]) < 0 or _feet_own.has(e[0]):
				continue
			did[1] += 1
			var fh: float = height_at(e[4])
			var mm: MultiMesh = e[0]
			var t: Transform3D = mm.get_instance_transform(int(e[1]))
			if t.origin.y == fh:
				continue
			if feet_record:
				feet_set[[mm, int(e[1])]] = fh
			t.origin.y = fh
			var id: Array = [mm, int(e[1])]
			if fh < WorldWater.SHORE_WET or (field_world and WorldField.recordWater(_S, e[4].x, e[4].y, e[4].z, fh) > 0.0):   # this ground has water there; a finer tile's may not
				if not feet_wet.has(id):
					feet_wet[id] = t.basis
					t.basis = t.basis.scaled(Vector3.ZERO)
			elif feet_wet.has(id):
				t.basis = feet_wet[id]
				feet_wet.erase(id)
			mm.set_instance_transform(int(e[1]), t)
			did[2] += 1
			spend(RenderLook.TILE_STEADY_FOOT_US)
		if not feet_soon and clock_us() - t0 > budget_us:
			break
	wall = Time.get_ticks_usec() - wall
	if wall > int(feet_cost[3]):
		feet_cost = [did[0], did[1], did[2], wall]


func _foot_slice(t0: int, budget_us: int) -> void:
	while not _foots.is_empty() and clock_us() - t0 < budget_us:
		var e: Array = _foots[0]
		var mm: MultiMesh = e[0]
		var k: int = e[1]
		while k < mm.instance_count:
			var t: Transform3D = mm.get_instance_transform(k)
			var d: Vector3 = dir_at(t.origin.x, t.origin.z, _S.frame0 if field_world else null)
			var fh: float = height_at(d)
			t.origin.y = fh
			if fh < WorldWater.SHORE_WET or (field_world and WorldField.recordWater(_S, d.x, d.y, d.z, fh) > 0.0):
				t.basis = t.basis.scaled(Vector3.ZERO)
			else:
				var e2: Array = [mm, k, t.origin.x, t.origin.z, d]
				_standing.append(e2)
				var on: int = key_at(d, RenderLook.TILE_GROOVE_LEVEL)
				if _stand_by.has(on):
					_stand_by[on].append(e2)
				else:
					_stand_by[on] = [e2]
			mm.set_instance_transform(k, t)
			k += 1
			spend(RenderLook.TILE_STEADY_FOOT_US)
			if k % 8 == 0 and clock_us() - t0 > budget_us:
				break
		e[1] = k
		if k >= mm.instance_count:
			_foots.pop_front()
