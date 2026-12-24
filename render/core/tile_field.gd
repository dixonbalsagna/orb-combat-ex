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
var ids: Texture2DArray
var off_tex: ImageTexture         # per column (mod OFF_N): drawn ground less the sim's, and the sim's: RenderTileGround.lift
const WET_STEP: float = 4.0          # a lake's or a river's depth in the ids' second channel, in these units
const RUB_STEP: float = 3.0          # rubble's height in the ids' fourth channel, in these units, down from 255 to 128 (255: none; docs/rendering/pending/rubble-colour)
const STAND_LEFT: float = -6.0 * RenderLook.WS   # dug deeper than this, the ground takes what stood on it
const DUG_STEP: float = 4.0          # ... or how far the marks dug it, in these units, down from 128 to 0 (docs/rendering/pending/crater-bands): one or the other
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
var _cuts: Array = []                # grooves that have come and aren't cut into the tiles yet, oldest first: the store's places (_cut_slice)
var _drafts: Dictionary = {}         # tiles standing as a draft: a wider tile's ground copied to finer points, and the grooves cut into it (_draft). Key -> that copied ground, without them
var _draft_of: Dictionary = {}       # ... key -> the level its ground was copied from
var _unburnt: Dictionary = {}        # ... key -> the beam burns it doesn't show, {record: true}: older ones, on ground no finer tile had been made for, so they weren't on screen before it either
var _near_memo: Array = [-1, 0, 0, PackedInt32Array()]   # _groove_here's records: the tile, the store's count and hash they were read at, and they
var _again: Array = []               # drafts to copy again: the wider tile they're a copy of has changed
var _whole_next: Array = []          # tiles a groove reached that couldn't be a draft (water): made whole soon
var _dug: Dictionary = {}            # tiles a groove reached that no view looked at then: a draft as soon as one does (want)
var _dug_seen: Array = []            # ... and those one does now
var grooves: int = 0                 # grooves cut so far (none: nothing asks how deep they are)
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
var _cut_all: bool = false           # grooves were taken back this frame: those that came in their stead are cut in it too, whatever the time left
var _crater_seen: int = 0
var _crater_k: int = 0
var _reseat_due: bool = false        # a tile was baked again with the crater flatten on: what stands is looked at again once the rebakes are done
var _near_list: Array = []
var _near_made: bool = false
var _boot_f: int = 0
var _boot_i: int = 0
var _foots: Array = []               # [multimesh, next instance] still to be set on the ground
var _off := PackedFloat32Array()
var _off_col := PackedInt32Array()
var _off_img: Image
var _off_dirty: bool = false
var _off_axis := Vector3.ZERO
var reads: int = 0
var fill_us: int = 0


## Ready for the match in S: its planet, its ring (a Whole ring, the one great circle a strip can lie on), its places.
func begin(S: SimState) -> void:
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
	var ic0 := Image.create_from_data(TEX, TEX, false, Image.FORMAT_RGBA8, ec)
	for k in range(POOL):
		ih.append(ih0)
		ic.append(ic0)
	hts = Texture2DArray.new()
	hts.create_from_images(ih)
	ids = Texture2DArray.new()
	ids.create_from_images(ic)
	_keys.resize(POOL)
	_keys.fill(-1)
	_stamp.resize(POOL)
	_stamp.fill(0)
	_hs.resize(POOL)
	_gs.resize(POOL)
	for q in range(POOL):
		_gs[q] = PackedFloat32Array()
	_wets.resize(POOL)
	_cs.resize(POOL)
	_wet_tile.resize(POOL)
	_off.resize(OFF_N * 2)
	_off_col.resize(OFF_N)
	_off_col.fill(-1)
	_off_img = Image.create_from_data(OFF_N, 1, false, Image.FORMAT_RGF, _off.to_byte_array())
	off_tex = ImageTexture.create_from_image(_off_img)
	_foots.clear()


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
			var pn: String = WorldBiomes.biomeAt(px)
			if pn != "city" and pn != "village":
				pn = "city"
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
	return int(_layer.get(k, -1))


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


## The layer a new tile can take: a free one, else the least recently wanted that no pane is using. -1 when there is none.
func _free_slot() -> int:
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
func want(k: int, dist: float) -> void:
	_live_now[k] = true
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
	for k in _wanted:
		if float(_wanted[k]) < RenderLook.TILE_URGENT_NEAR:
			_urgent_until = _frame + 30
			break
	if _frame < _urgent_until:
		if frame_room:
			budget_us = maxi(budget_us, RenderLook.TILE_FILL_US * RenderLook.TILE_URGENT_X)
	elif _frame < _ask_until and not _ask_list.is_empty():
		budget_us = maxi(budget_us, RenderLook.TILE_ASK_US)
	var full: bool = false
	if field_world:
		_marks_ask()
		_cut_slice(t0, budget_us)
		if not _rebake.is_empty():
			_rebake_waits()
	while clock_us() - t0 < budget_us:
		if not _rebake.is_empty() and (_job_key < 0 or (not _job_due and _held.is_empty())):
			var rk: int = _rebake_pick()
			var due: bool = rk >= 0 and _due_of(rk) <= _frame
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
					if (part == 1 or (((int(k) >> 3) & 7) < RenderLook.TILE_GROOVE_LEVEL) == (part == 0)) and not _layer.has(k) and _free_slot() >= 0 and not _on_draft(k):
						best = k
						break
				if best >= 0:
					break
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
					if not _layer.has(ak) and not _on_draft(ak):
						best = ak
			for k in (_drafts if best < 0 else {}):   # last, the drafts no view looks at: whole. One in view stands as it is, or the ground beside a trench would change shape while he looks at it
				if not _looked_at(k):
					best = k
					break
			if best < 0:
				break
			_wanted.erase(best)
			_whole_next.erase(best)
			if _layer.has(best) and not _drafts.has(best):
				continue
			if not _layer.has(best) and _free_slot() < 0:
				full = true
				break   # every layer is in use: keep what's drawn, and what's missing is asked for again when the view moves
			_start(best)
			_job_from = _frame
		if not _fill_job(t0, budget_us):
			break
	_foot_slice(t0, budget_us)
	_crater_slice()
	fill_us = clock_us() - t0
	_owed = (_owed or not _wanted.is_empty()) and not full
	_wanted.clear()
	if (_kept and _frame - _walk_at >= RenderLook.TILE_WALK_FRAMES) or (_owed and _job_key < 0 and _held.is_empty() and _rebake.is_empty()):
		walks += 1
		_walk_at = _frame
		_owed = false
		_kept = false


## A job: tile k's nodes, all of them, or a rebake's rect of a stored tile (its other nodes stay as stored).
func _start(k: int, rect: PackedInt32Array = PackedInt32Array(), by = null) -> void:
	_job_key = k
	_job_at = 0
	_job_any_wet = false
	_job_due = false
	_job_dirty = PackedInt32Array()
	_job_dirty_by = []
	_job_reads = 0
	_job_skips = 0
	var lay: int = int(_layer.get(k, -1))
	_job_part = not rect.is_empty() and lay >= 0
	_job_draft = _job_part and _drafts.has(k)
	_job_g = (_gs[lay] as PackedFloat32Array).duplicate() if _job_part else PackedFloat32Array()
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
		_job_h = (_hs[lay] as PackedFloat32Array).duplicate()
		var ws: PackedFloat32Array = _wets[lay]
		if ws.is_empty():
			_job_t = PackedFloat32Array()
			_job_t.resize(TEX * TEX)
		else:
			_job_t = ws.duplicate()
		_job_c = (_cs[lay] as PackedByteArray).duplicate()
		_job_was_wet = _wet_tile[lay] != 0
		_job_read.resize(TEX * TEX)
	_job_n = (_job_rect[2] - _job_rect[0] + 1) * (_job_rect[3] - _job_rect[1] + 1)
	_job_marks = field_world and ((k >> 3) & 7) >= 1 and int(_S.storeN) > 0
	_job_heaps = _job_marks and _heaps_now()
	_job_earth = RenderSlideHeap.of(_S, R) if _job_heaps and RenderSlideHeap.active() else []
	if field_world:
		_job_recs = _records_reach(k)
		var nc: int = level_n((k >> 3) & 7) * CELLS
		var nw: int = WorldField.cells()
		_job_free = (nc <= nw and nw % nc != 0) or (nc > nw and (nw * 4) % nc != 0)   # (_field_node's own test)
		_job_wet = true   # level 0 too: in fast flight it lies under the fight for much of a crossing, and a lake without its water reads as a brown table
		var n: int = level_n((k >> 3) & 7)
		var c: Vector3 = node_dir(k & 7, n, (k >> 6) & 511, (k >> 15) & 511, CELLS / 2, CELLS / 2)
		_job_band = absf(c.dot(_s0)) * R < RenderLook.TILE_PLACE_DEPTH + RenderLook.TILE_PLACE_EASE + edge() / float(n)


## Does any place's or water's record reach this tile? Most don't, and then its nodes read none.
func _records_reach(k: int) -> bool:
	if _S.fieldRecs.is_empty():
		return false
	var n: int = level_n((k >> 3) & 7)
	var c: Vector3 = node_dir(k & 7, n, (k >> 6) & 511, (k >> 15) & 511, CELLS / 2, CELLS / 2)
	var reach: float = edge() / float(n)
	for rec in _S.fieldRecs:
		var rq: Vector3
		var rr: float
		if str(rec.k) == "platform":
			rq = Vector3(rec.px, rec.py, rec.pz)
			rr = float(rec.r) + float(rec.blend)
		else:
			var cc: Array = rec.c
			rq = Vector3(cc[0], cc[1], cc[2])
			rr = float(rec.r) + float(rec.get("blend", 0.0))
		if (rq - c).length() * R < rr + reach:
			return true
	return false


func _fill_job(t0: int, budget_us: int) -> bool:
	var f: int = _job_key & 7
	var L: int = (_job_key >> 3) & 7
	var i: int = (_job_key >> 6) & 511
	var j: int = (_job_key >> 15) & 511
	var n: int = level_n(L)
	var a0: int = _job_rect[0]
	var b0: int = _job_rect[1]
	var rw: int = _job_rect[2] - a0 + 1
	while _job_at < _job_n:
		var a: int = a0 + _job_at % rw
		var b: int = b0 + _job_at / rw
		var q: int = b * TEX + a
		if _job_by != null and not _reached(f, n, i, j, a, b):
			_job_at += 1
			_job_skips += 1
			spend(RenderLook.TILE_STEADY_SKIP_US)
			if _job_skips % 8 == 0 and clock_us() - t0 > budget_us:
				return false
			continue
		var r: Array
		if _job_draft:
			r = _draft_node(_point_dir(_job_key, a - 1, b - 1), q)
		else:
			r = node(node_dir(f, n, i, j, a - 1, b - 1)) if not field_world else _field_node(f, n, i, j, a - 1, b - 1)
		_job_h[q] = r[0]
		if r.size() > 5:
			_job_g[q] = r[5]
		# A lake's or a river's depth, and whether this tile has any water: the sheet draws only the tiles that do.
		var wet: float = float(r[2]) if r.size() > 2 else 0.0
		_job_t[q] = wet
		if wet > 0.0 or float(r[0]) < 0.0:
			_job_any_wet = true
		var o: int = q * 4
		if not _job_part:
			_job_c[o] = r[1]   # a mark doesn't change what country a node is in: a re-bake keeps it (a village's own name is only given before the first tick, so read again it came out a city's)
		var wq: int = clampi(int(wet / WET_STEP + 0.5), 0, 65535 if wet_deep else 255)
		_job_c[o + 1] = wq & 255
		_job_c[o + 2] = wq >> 8   # the depth's high byte (WET_DEEP): 0 under 1,020
		_job_c[o + 3] = _mark_byte(float(r[3]), float(r[4])) if r.size() > 4 else 255   # the rubble's height (RUB_STEP) or what the marks dug (DUG_STEP); 255 none
		if _job_part:
			_job_read[q] = 1
			rebake_nodes += 1
		_job_at += 1
		_job_reads += 1
		spend(RenderLook.TILE_STEADY_NODE_US)
		if _job_reads % 4 == 0 and clock_us() - t0 > budget_us:
			return false
	_store()
	return true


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


## The heaps' height at a planet direction (WorldStore.rubbleAt: the tallest there, less what a later crater dug); with RenderSlideHeap on, below 0 where a stopped body's gives it, drawn across his trench.
func _heap_here(x: float, y: float, z: float, earth: Array) -> float:
	var rub: float = WorldStore.rubbleAt(_S, x, y, z)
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
		h = SimField.heightOf(int(_S.frame.seed), int(_S.frame.gen), 1, dp[0], dp[1], dp[2])
		idx = WorldField.ensure(_F, f, mini((qi + 2) / 4, nN), mini((qj + 2) / 4, nN))
	else:
		# On the canonical nodes, every stride-th (medium, big and huge: levels 0 to 2 fall on them).
		var stride: int = nN / nC
		ni = clampi((i * CELLS + a) * stride, 0, nN)
		nj = clampi((j * CELLS + b) * stride, 0, nN)
		idx = WorldField.ensure(_F, f, ni, nj)
		h = _F.h[idx]
		dp = WorldField.dirOf(f, ni, nj, nN)
	reads += 1
	var wet: float = 0.0
	if _job_recs:
		h = WorldField.applyRecords(_S, dp[0], dp[1], dp[2], h)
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
	if _job_marks:
		# The store's marks less the bowls the vertex stage draws (A1 clipping; WorldStore.parts' fourth): grooves and lips, and with the crater
		# flatten on the level floor's lift, through World's one formula, float64 throughout. (Nothing else is in the sum and not the bowls yet.)
		var pp: PackedFloat64Array = WorldStore.partsX(_S, dp[0], dp[1], dp[2], _skip)
		var cut: bool = ((_job_key >> 3) & 7) >= RenderLook.TILE_GROOVE_LEVEL   # a coarser tile's points can't carry a groove: one of them in it is a pit, not a trench
		var mk: float = WorldStore.combine(pp[0], pp[1] if cut else 0.0, pp[2] if cut else 0.0, pp[4]) - pp[3]
		h += mk
		gro = pp[1] if cut else 0.0
		dug = maxf(0.0, -mk)   # crater bands: how far a trench or a groove dug it, for the layers (the bowls' own the vertex stage knows)
		# The rubble's colour (docs/rendering/pending/rubble-colour): with World's heap records on, a fallen house's heap is a record, not
		# the strip's S.rubble; its height here by World's own rule (WorldStore.rubbleAt: the tallest heap, less what a later crater dug), for
		# the vertex stage's rubble tint. 0 with the switch off.
		if _job_heaps:
			rub = _heap_here(dp[0], dp[1], dp[2], _job_earth)
			if rub < 0.0:   # (what the ridge adds to World's cone here)
				var add: float = -rub - WorldStore.rubbleAt(_S, dp[0], dp[1], dp[2])
				h += add
				dug = maxf(0.0, dug - add)
	if _job_recs and _job_wet and (place_w < 0.5 or _has_pads):   # with World's lots a place's ground is in the records and recordWater reads it: no band to keep the water out of (it hid every lake near a town)
		wet = WorldField.recordWater(_S, dp[0], dp[1], dp[2], h)
	if place_w > 0.5:
		var pn: String = WorldBiomes.biomeAt(px)
		if pn != "city" and pn != "village":
			pn = "city"
		if not _pal.has(pn):
			_pal[pn] = RenderBiomeLook.id_of(pn)
		return [h, _pal[pn], wet, rub, dug, gro]
	var key: int = int(_F.f[idx]) * 16 + int(_F.b[idx])
	if not _pal_field.has(key):
		var fi: int = int(_F.f[idx])
		_pal_field[key] = RenderBiomeLook.id_of(WorldClimate.fineName(fi) if fi > 0 else str(WorldPlanetWorld.BIOME_NAME[clampi(int(_F.b[idx]), 0, WorldPlanetWorld.BIOME_NAME.size() - 1)]))
	return [h, _pal_field[key], wet, rub, dug, gro]


func _store() -> void:
	var slot: int = int(_layer.get(_job_key, -1))   # a rebake: the tile's own slot
	if _job_part:
		if slot < 0:
			_job_key = -1   # a part whose tile was let go while it waited: the tile is baked whole when it's wanted again
			_job_due = false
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
		_drafts.erase(_job_key)
		_draft_of.erase(_job_key)
		_unburnt.erase(_job_key)
		_off_tile(_job_key, _whole())
		tile_frames = lerpf(tile_frames, float(_frame - _job_from + 1), 0.3)
	if slot >= 0 and WorldCraters.globeFlatten():
		_reseat_due = true   # a level floor may have moved this ground: _crater_slice sets what stands on it again
	if slot < 0:
		slot = _free_slot()
	if slot < 0:
		_job_key = -1   # the view moved on while it was filling, and took the last layer
		return
	if _job_was_wet and not _job_any_wet:
		# a part of a wet tile baked again, and dry: the tile keeps its water if a node it kept has any
		for q in range(TEX * TEX):
			if _job_t[q] > 0.0 or _job_h[q] < 0.0:
				_job_any_wet = true
				break
	var made: int = _job_key
	_put(slot)
	if not _job_dirty.is_empty():
		_ask_rebake(_job_key, _job_dirty, _job_dirty_at, _job_dirty_by)   # the marks that reached it while it baked: its nodes there are read again
		_job_dirty = PackedInt32Array()
		_job_dirty_by = []
	_job_key = -1
	_job_due = false
	if not _drafts.is_empty():
		_draft_again(made)


## The nodes in hand go into a layer as tile _job_key.
func _put(slot: int) -> void:
	_stored.append([version + 1, _job_key, _keys[slot]])
	if _stored.size() > STORED_LOG:
		_stored.pop_front()
	if _keys[slot] >= 0:
		if _keys[slot] != _job_key:
			_off_tile(_keys[slot], _whole())
			_drafts.erase(_keys[slot])
			_draft_of.erase(_keys[slot])
			_unburnt.erase(_keys[slot])
		_layer.erase(_keys[slot])
	_keys[slot] = _job_key
	_stamp[slot] = _frame
	_layer[_job_key] = slot
	_dug.erase(_job_key)
	version += 1
	walks += 1
	_walk_at = _frame
	_owed = false
	_kept = false
	_pl_up.erase(_job_key)
	_hs[slot] = _job_h.duplicate()
	hts.update_layer(Image.create_from_data(TEX, TEX, false, Image.FORMAT_RF, _job_h.to_byte_array()), slot)
	_wets[slot] = _job_t.duplicate() if _job_any_wet else PackedFloat32Array()
	_wet_tile[slot] = 1 if _job_any_wet else 0
	ids.update_layer(Image.create_from_data(TEX, TEX, false, Image.FORMAT_RGBA8, _job_c), slot)
	_cs[slot] = _job_c.duplicate()
	_gs[slot] = _job_g.duplicate() if _any(_job_g) else PackedFloat32Array()


func _any(g: PackedFloat32Array) -> bool:
	for v in g:
		if v != 0.0:
			return true
	return false


## The grooves that have come, cut into the ground at once. A trench is dug a piece a tick behind a body at full speed, 40 units long and nearly 300 wide: baked again for each, a tile's points were
## read some seven times over, whole (30 to 60 us each), and where the tile wasn't made yet that came first, 40 frames and more at play's least slice (any screen at 60 frames a second or slower).
## So the groove alone is worked out, at the points it reaches, and taken off what the tile has there; and a tile not made yet starts as a draft (_draft).
func _cut_slice(t0: int, budget_us: int) -> void:
	var touched: Dictionary = {}
	var n: int = 0
	while not _cuts.is_empty():
		var k: int = _cuts.pop_front()
		if k < int(_S.storeN):
			_cut(k, touched)
		n += 1
		if clock_us() - t0 > budget_us and n >= RenderLook.TILE_CUT_LEAST and not _cut_all:
			break
	_cut_all = false
	while not _dug_seen.is_empty() and clock_us() - t0 <= budget_us:
		var k: int = _dug_seen.pop_front()
		if not _layer.has(k) and not _whole_next.has(k) and not _draft(k):
			_whole_next.append(k)
	while not _again.is_empty() and clock_us() - t0 <= budget_us:
		var k: int = _again.pop_front()
		if _drafts.has(k) and _draft(k):
			_draft_again(k)
	for key in touched:
		if _layer.has(key):
			_cut_shown(key, touched[key])


## Record k's groove into every tile fine enough to hold it, and what stood there goes with the ground.
func _cut(k: int, touched: Dictionary) -> void:
	_stand_ask.clear()
	_cut_tiles(k, touched)
	_stand_cut(k * WorldStore.STRIDE)


## What stands where a groove was cut goes, as in a crater (_crater_slice, by the same depth); at its shallow edge it comes down with the ground. In its own tick: the pass after a crater is a few shapes a
## frame over the whole planet, and a trench with grass and rocks hanging over it is what a slide left on screen.
func _stand_cut(o: int) -> void:
	if _stand_ask.is_empty():
		return
	var st: PackedFloat64Array = _S.store
	var a0 := Vector3(st[o + 1], st[o + 2], st[o + 3])
	var run := Vector3(st[o + 4] - st[o + 1], st[o + 5] - st[o + 2], st[o + 6] - st[o + 3])
	var per: float = 1.0 / run.length_squared() if run.length_squared() > 1.0e-24 else 0.0
	var wide: float = (R / float(st[o + 8])) * (R / float(st[o + 8]))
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
			if -float(st[o + 7]) * u * u < STAND_LEFT:
				t.basis = t.basis.scaled(Vector3.ZERO)
				mm.set_instance_transform(int(e[1]), t)
				e[1] = -1   # (_crater_slice drops it)
			else:
				t.origin.y = height_at(e[4])
				mm.set_instance_transform(int(e[1]), t)


func _cut_tiles(k: int, touched: Dictionary) -> void:
	for e in _groove_tiles(_S.store, k * WorldStore.STRIDE):
		_cut_tile(e[0], k * WorldStore.STRIDE, e[1], touched)


## The tiles the groove at place o of a store reaches, those fine enough to hold one, each with the rect of its points: [[key, rect]].
func _groove_tiles(st: PackedFloat64Array, o: int) -> Array:
	var out: Array = []
	var a0 := Vector3(st[o + 1], st[o + 2], st[o + 3]).normalized()
	var b0 := Vector3(st[o + 4], st[o + 5], st[o + 6]).normalized()
	var reach: float = float(st[o + 8])
	var ring: Array = _reach_ring(a0, b0, reach)
	_off_late.append([_frame] + _off_span([a0, b0], reach))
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
		mid += Vector3(was[o + 1] + was[o + 4], was[o + 2] + was[o + 5], was[o + 3] + was[o + 6])
		for e in _groove_tiles(was, o):
			rects[e[0]] = _union(rects[e[0]], e[1]) if rects.has(e[0]) else e[1]
	mid = mid.normalized()
	var wide: float = 0.0
	for k in gone:
		var o: int = int(k) * WorldStore.STRIDE
		for q in [1, 4]:
			wide = maxf(wide, (Vector3(was[o + q], was[o + q + 1], was[o + q + 2]) - mid).length() * R + float(was[o + 8]))
	var near: PackedInt32Array = _grooves_near(mid, wide, n0)
	for key in rects:
		var rc: PackedInt32Array = rects[key]
		var bare: Dictionary = _unburnt.get(key, {})   # (a draft's; made whole, or read as a part of a whole tile, it has every burn)
		if _layer.has(key) and _close_nodes(key, rc, near, _hs[int(_layer[key])], _gs[int(_layer[key])], _cs[int(_layer[key])], bare):
			_cut_shown(key, rc)
		if _job_key == key:
			_close_nodes(key, rc, near, _job_h, _job_g, _job_c, bare if _job_draft else {})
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


## Tile k's points in the rect without the grooves there now, and with those of `near` cut in again. False: there were none.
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
				any = true
	if any:
		_grooves_into(k, rc, near, h, g, c, bare)
	return any


## The live grooves, beam burns and bowls among the first n records that reach within `wide` of planet direction mid, oldest first; not those his picture isn't past yet (_late).
func _grooves_near(mid: Vector3, wide: float, n: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	var st: PackedFloat64Array = _S.store
	var gone := {}
	for r in range(n):
		if int(st[r * WorldStore.STRIDE + WorldStore.O_SUP]) >= 0:
			gone[int(st[r * WorldStore.STRIDE + WorldStore.O_SUP])] = true
	for r in range(n):
		var o: int = r * WorldStore.STRIDE
		var kd: int = int(st[o])
		if gone.has(r):
			continue
		var a0 := Vector3(st[o + 1], st[o + 2], st[o + 3])
		if kd == WorldStore.KIND_TRENCH or kd == WorldStore.KIND_SCAR:
			var b0 := Vector3(st[o + 4], st[o + 5], st[o + 6])
			if not _late.has(r) and (0.5 * (a0 + b0) - mid).length() * R < wide + float(st[o + 8]) + 0.5 * (b0 - a0).length() * R:
				out.append(r)
		elif (kd == WorldStore.KIND_CRATER or kd == WorldStore.KIND_SCORCH) and (a0 - mid).length() * R < wide + float(st[o + 4]):
			out.append(r)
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
						if v < -0.5 * DUG_STEP:
							c[q * 4 + 3] = mini(c[q * 4 + 3], _mark_byte(0.0, -v))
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
	if int(_near_memo[0]) != k or int(_near_memo[1]) != int(_S.storeN) or int(_near_memo[2]) != int(_S.storeHash):
		_near_memo = [k, int(_S.storeN), int(_S.storeHash), _tile_grooves(k)]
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
func _cut_tile(key: int, o: int, rc: PackedInt32Array, touched: Dictionary) -> void:
	if _stand_by.has(key):
		_stand_ask.append(key)
	if _layer.has(key):
		var slot: int = int(_layer[key])
		if (_gs[slot] as PackedFloat32Array).is_empty():
			var g := PackedFloat32Array()
			g.resize(TEX * TEX)
			_gs[slot] = g
		if _cut_nodes(key, o, rc, _hs[slot], _gs[slot], _cs[slot]):
			touched[key] = _union(touched[key], rc) if touched.has(key) else rc
			if not (_wets[slot] as PackedFloat32Array).is_empty():   # a tile with water: how deep it stands over the groove is read with the rest of the marks
				var st: PackedFloat64Array = _S.store
				var p: Vector3 = Vector3(st[o + 1], st[o + 2], st[o + 3]) * R
				var along: Vector3 = Vector3(st[o + 4], st[o + 5], st[o + 6]) * R - p
				_ask_rebake(key, rc, -1, [[rc, [p, along, along.length_squared(), (float(st[o + 8]) * reach_scale + MARK_PAD) * (float(st[o + 8]) * reach_scale + MARK_PAD)]]])
	elif rc[0] < TEX - 2 and rc[2] > 1 and rc[1] < TEX - 2 and rc[3] > 1:   # (only where it reaches the tile's own ground, not the row past its edge alone)
		if not _looked_at(key):
			_dug[key] = true
		elif not _draft(key) and not _whole_next.has(key):
			_whole_next.append(key)
	# the same tile in the oven: the points it has read already (one it hasn't yet is read with this groove in it)
	if _job_key == key:
		_cut_nodes(key, o, rc, _job_h, _job_g, _job_c)
	if not _held.is_empty() and int(_held["k"]) == key:
		_cut_nodes(key, o, rc, _held["h"], _held["g"], _held["c"])


## The groove at store place o, at tile k's points in the rect: into the heights h where it's deeper than what the grooves had cut there (g), and into the colours' own byte. False: nothing changed.
## WorldStore._trench's own sum, written out: its call and its eight reads of the store a point were most of the time this takes (a body at full speed cuts one a tick).
func _cut_nodes(k: int, o: int, rc: PackedInt32Array, h: PackedFloat32Array, g: PackedFloat32Array, c: PackedByteArray) -> bool:
	var fc: Array = FACES[k & 7]
	var size: float = 2.0 / float(level_n((k >> 3) & 7))
	var i: float = float((k >> 6) & 511)
	var j: float = float((k >> 15) & 511)
	var st: PackedFloat64Array = _S.store
	var a0 := Vector3(st[o + 1], st[o + 2], st[o + 3])
	var run := Vector3(st[o + 4] - st[o + 1], st[o + 5] - st[o + 2], st[o + 6] - st[o + 3])
	var per: float = 1.0 / run.length_squared() if run.length_squared() > 1.0e-24 else 0.0
	var wide: float = (R / float(st[o + 8])) * (R / float(st[o + 8]))
	var deep: float = -float(st[o + 7])
	var any: bool = false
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
			if v < g[q]:
				h[q] += v - g[q]
				g[q] = v
				if v < -0.5 * DUG_STEP:
					c[q * 4 + 3] = mini(c[q * 4 + 3], _mark_byte(0.0, -v))
				any = true
	spend((rc[2] - rc[0] + 1) * (rc[3] - rc[1] + 1) * RenderLook.TILE_STEADY_CUT_US)
	return any


## A tile whose points a groove changed, to the graphics card.
func _cut_shown(key: int, rc: PackedInt32Array) -> void:
	var slot: int = int(_layer[key])
	version += 1
	_stored.append([version, key, key])
	if _stored.size() > STORED_LOG:
		_stored.pop_front()
	_pl_up.erase(key)
	_to_card(slot)
	_off_tile(key, rc)


func _to_card(slot: int) -> void:
	hts.update_layer(Image.create_from_data(TEX, TEX, false, Image.FORMAT_RF, (_hs[slot] as PackedFloat32Array).to_byte_array()), slot)
	ids.update_layer(Image.create_from_data(TEX, TEX, false, Image.FORMAT_RGBA8, _cs[slot]), slot)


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
				if y < -0.5 * DUG_STEP:
					cc[q * 4 + 3] = mini(cc[q * 4 + 3], _mark_byte(0.0, -y))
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
func _draft(k: int) -> bool:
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
		slot = _free_slot()
	if slot < 0 or lay < 0 or slot == lay:
		return false
	var hs: PackedFloat32Array = _hs[lay]
	var gs: PackedFloat32Array = _gs[lay]
	if not gs.is_empty():   # the wider tile's ground without its grooves: they're cut again here, at these points
		hs = hs.duplicate()
		for q in range(TEX * TEX):
			hs[q] -= gs[q]
	var cs: PackedByteArray = _cs[lay]
	var ws: PackedFloat32Array = _wets[lay]
	var near: PackedInt32Array = _tile_grooves(k)
	var wk: int = key_of(f, L - up, i >> up, j >> up)
	var bare: Dictionary = {}   # the burns the wider tile doesn't have: too coarse to hold one, or a draft without it itself. Copied again from such a one, those it has shown since stay
	if L - up < RenderLook.TILE_GROOVE_LEVEL or _unburnt.has(wk):
		for r in near:
			if int(_S.store[r * WorldStore.STRIDE]) == WorldStore.KIND_SCORCH:
				if (_unburnt[wk] as Dictionary).has(r) if _unburnt.has(wk) else (not _drafts.has(k) or (_unburnt.get(k, {}) as Dictionary).has(r)):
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
	var heap := PackedFloat32Array()
	if not laid.is_empty() and not _drafts.has(wk):
		heap.resize(TEX * TEX)
		for q in range(TEX * TEX):
			var by_: int = cs[q * 4 + 3]
			heap[q] = float(191 - by_) * RUB_STEP if by_ >= 128 and by_ < 192 else 0.0
	elif not laid.is_empty():
		hs = _drafts[wk]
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
				return false
			h[p] = y
			c.encode_u32(p * 4, cs.decode_u32(by * 4) | (0xFF000000 if cs[by * 4 + 3] <= 128 else 0))   # its country and its rubble, not its grooves' depth
			if g[p] < -0.5 * DUG_STEP:
				c[p * 4 + 3] = _mark_byte(0.0, -g[p])
			if not laid.is_empty():
				if not heap.is_empty():
					h[p] -= heap[q] + fa * (heap[q + 1] - heap[q]) + fb * (heap[q + TEX] - heap[q]) if fa + fb <= 1.0 else heap[q + TEX + 1] + (1.0 - fa) * (heap[q + TEX] - heap[q + TEX + 1]) + (1.0 - fb) * (heap[q + 1] - heap[q + TEX + 1])
				var here: Vector3 = _point_dir(k, a - 1, b - 1)
				var rub: float = _heap_here(here.x, here.y, here.z, laid) if RenderSlideHeap.over(laid, here, R) else 0.0
				top[p] = maxf(0.0, -rub)
				if rub < 0.0 or (c[p * 4 + 3] >= 128 and c[p * 4 + 3] < 192):
					c[p * 4 + 3] = _mark_byte(minf(rub, 0.0), -g[p])
			p += 1
	spend(TEX * TEX * RenderLook.TILE_STEADY_DRAFT_US)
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
	drafts_made += 1
	var y: PackedFloat32Array = h.duplicate()
	if not laid.is_empty():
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
	# into its layer with the job's own hands, which a job may be holding
	var was: Array = [_job_key, _job_h, _job_t, _job_c, _job_g, _job_any_wet]
	_job_key = k
	_job_h = y
	_job_t = PackedFloat32Array()
	_job_c = c
	_job_g = g
	_job_any_wet = false
	_put(slot)
	_off_tile(k, _whole())
	_job_key = was[0]
	_job_h = was[1]
	_job_t = was[2]
	_job_c = was[3]
	_job_g = was[4]
	_job_any_wet = was[5]
	return true


## A draft's point read again (a crater or a burn came, or a rollback took a mark back): the ground copied, and what the grooves alone do to it now. The rest of the marks are the wider tile's.
func _draft_node(d: Vector3, q: int) -> Array:
	var pp: PackedFloat64Array = WorldStore.partsX(_S, d.x, d.y, d.z, _skip)
	if _unburnt.has(_job_key):
		pp[1] = _groove_here(_job_key, d, _unburnt[_job_key])
	var all: float = WorldStore.combine(pp[0], pp[1], pp[2], pp[4])
	var own: float = all - WorldStore.combine(pp[0], 0.0, 0.0, pp[4])
	reads += 1
	var rub: float = _heap_here(d.x, d.y, d.z, _job_earth) if _job_heaps else 0.0
	return [float((_drafts[_job_key] as PackedFloat32Array)[q]) + own + maxf(0.0, -rub), _job_c[q * 4], 0.0, rub, maxf(0.0, pp[3] - all), own]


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
			return float((_hs[lay] as PackedFloat32Array)[q]) + ws[q] if ws[q] > 0.0 else -1.0e9   # the node's own ground and depth, as the sheet draws them
	return -1.0e9


## Does the tile just stored lie on the fighters' line? Only then can the lift's table change.
func _job_on_line() -> bool:
	var n: int = level_n((_job_key >> 3) & 7)
	var c: Vector3 = node_dir(_job_key & 7, n, (_job_key >> 6) & 511, (_job_key >> 15) & 511, CELLS / 2, CELLS / 2)
	if not field_world:
		return true
	var d: float = absf(c.dot(_off_axis)) * R
	return d < edge() / float(n)


## The drawn ground at a planet direction: the same triangles as the mesh (the mesh's own diagonal), on the finest tile there (or the finest up to a level).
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
			_at_q = q
			_at_a = fa
			_at_b = fb
			if fa + fb <= 1.0:
				return hs[q] + fa * (hs[q + 1] - hs[q]) + fb * (hs[q + TEX] - hs[q])
			return hs[q + TEX + 1] + (1.0 - fa) * (hs[q + TEX] - hs[q + TEX + 1]) + (1.0 - fb) * (hs[q + 1] - hs[q + TEX + 1])
	return 0.0


## How far the grooves dug the ground at the place height_at read last, 0 where its tile is too coarse to hold one: from the tile's own points, so it's the trench as it's drawn.
func dug_there() -> float:
	if _at_lay < 0 or (_gs[_at_lay] as PackedFloat32Array).is_empty():
		return 0.0
	var g: PackedFloat32Array = _gs[_at_lay]
	var q: int = _at_q
	if _at_a + _at_b <= 1.0:
		return -(g[q] + _at_a * (g[q + 1] - g[q]) + _at_b * (g[q + TEX] - g[q]))
	return -(g[q + TEX + 1] + (1.0 - _at_a) * (g[q + TEX] - g[q + TEX + 1]) + (1.0 - _at_b) * (g[q + 1] - g[q + TEX + 1]))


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
		if not _off_late.is_empty() and ((_rebake.is_empty() and _held.is_empty() and _job_key < 0) or _frame - int(_off_late[0][0]) > RenderLook.TILE_OFF_LATE):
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
	_late_ask(n)
	if n == _marks_n and int(_S.storeHash) == _marks_hash:
		return
	var c: int = RenderLineMarks.same(_S.store, _marks_was, mini(n, _marks_n))
	if c < _marks_n:   # (taken back by a rollback: what waits to be cut asks again below, by its new place)
		_cuts = _cuts.filter(func(q: int) -> bool: return q < c)
	var gone: Array = []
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
		_cut_all = true
	for k in range(c, n):
		if new_from >= 0 and k >= new_from and int(_S.store[k * WorldStore.STRIDE]) == WorldStore.KIND_TRENCH:
			_late.append(k)
			_skip = int(_late[0])
		else:
			_mark_came(_S.store, k)
	_marks_n = n
	_marks_hash = int(_S.storeHash)
	_marks_was = _S.store.slice(0, n * WorldStore.STRIDE)


## A body skidding along is drawn up to a tick behind the match, and the match cuts his trench behind him: baked the frame it came, a piece of it opened under his feet before he was
## drawn past it, by up to 28 units, and only on the frames whose tiles were quick. So a trench is cut into the tiles from the tick after it came: whatever the fill, the picture has the trench he's
## drawn leaving. (A tile read again in that tick leaves out the first of the tick's pieces alone, the one under him: those that keep his trench deep behind him come after it, and so does a second body's.
## With the match held still on that tick (`still`) it alone waits: the slope a trench ends in is up to eight pieces in the tick he stops, and the match-over card would leave them out for as long as it's up.)
func _late_ask(n: int) -> void:
	var left: Array = []
	for k in _late:
		if k >= n:
			continue   # taken back by a rollback before it was drawn
		if new_from >= 0 and k >= new_from and (left.is_empty() or not still):
			left.append(k)
		else:
			_mark_came(_S.store, k)
	_late = left
	_skip = int(left[0]) if not left.is_empty() else -1


## Record k came or went: its own ground, and that of the one it supersedes (not read with it, read again without it).
func _mark_came(store: PackedFloat64Array, k: int, gone: bool = false) -> void:
	var o: int = k * WorldStore.STRIDE
	var groove: bool = int(store[o]) == WorldStore.KIND_TRENCH or int(store[o]) == WorldStore.KIND_SCAR
	grooves += 1 if groove else 0
	if not gone and _cuts_in(store, o):
		_cuts.append(k)   # a groove and nothing else, laid on what's there: cut at once (_cut_slice). One with a raised lip, or by the older rule, is read with the rest of the marks
		return
	_mark_ask(store, o)
	var sk: int = int(store[k * WorldStore.STRIDE + WorldStore.O_SUP])
	if sk >= 0 and sk < k:
		_mark_ask(store, sk * WorldStore.STRIDE)


## Is the record at place o one that's cut straight into the tiles?
func _cuts_in(store: PackedFloat64Array, o: int) -> bool:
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
	for k in _rebake:
		var m: Array = _rebake_mid[k]
		var d: float = INF
		for b in at:
			d = minf(d, ((m[0] as Vector3) - (b as Vector3)).length())
		d = maxf(0.0, d * R - float(m[1]))
		_wait[k] = int(round(float(RenderLook.TILE_REBAKE_WAIT) * clampf((d - RenderLook.TILE_REBAKE_NEAR) / (RenderLook.TILE_REBAKE_FAR - RenderLook.TILE_REBAKE_NEAR), 0.0, 1.0)))


## The frame a waiting rebake is due: its first ask plus its leave.
func _due_of(k: int) -> int:
	return int(_rebake[k]) + int(_wait.get(k, RenderLook.TILE_REBAKE_WAIT))


## The rebake due first: of two due together the finer (the one drawn under the feet), then the first asked. A rebake that's due sets aside
## a job that isn't (fill), and nothing asked after its due frame is due before it: so it's begun at most its leave after its ask, and
## then only after the rebakes due before it.
func _rebake_pick() -> int:
	var best: int = -1
	var bd: int = 0
	var bl: int = -1
	for k in _rebake:
		var due: int = _due_of(k)
		var kl: int = (int(k) >> 3) & 7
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
		_job_due = due


## The job going, set aside where it stopped (a rebake that's due comes first), and taken up again.
func _hold() -> void:
	_held = {"k": _job_key, "at": _job_at, "rect": _job_rect, "n": _job_n, "h": _job_h, "t": _job_t, "c": _job_c, "wet": _job_any_wet, "was": _job_was_wet,
		"recs": _job_recs, "jw": _job_wet, "band": _job_band, "marks": _job_marks, "dirty": _job_dirty, "dat": _job_dirty_at,
		"dby": _job_dirty_by, "by": _job_by, "part": _job_part, "read": _job_read, "reads": _job_reads, "skips": _job_skips, "free": _job_free, "from": _job_from, "g": _job_g}
	_job_h = PackedFloat32Array()
	_job_g = PackedFloat32Array()
	_job_t = PackedFloat32Array()
	_job_c = PackedByteArray()
	_job_key = -1


func _resume() -> void:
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
	var n: int = level_n(L)
	var at: Array = []
	for a in [clampi(rc[0] - 2, 0, CELLS), clampi(rc[2], 0, CELLS)]:   # a node is drawn a cell either way of it
		for b in [clampi(rc[1] - 2, 0, CELLS), clampi(rc[3], 0, CELLS)]:
			at.append(node_dir(k & 7, n, (k >> 6) & 511, (k >> 15) & 511, a, b))
	var s: Array = _off_span(at, 0.0)
	_off_again(s[0], s[1])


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


## The lift the shared placement gives what stands at strip x, height y, depth z (bend.gdshaderinc globe_lift's twin).
func lift(x: float, y: float, z: float) -> float:
	var idx: int = posmod(int(floor(x / SimConst.COL)), SimConst.NC) % OFF_N
	var over: float = y - _off[idx * 2 + 1]
	return _off[idx * 2] * (1.0 - smoothstep(RenderLook.TILE_LIFT_FROM, RenderLook.TILE_LIFT_TO, over)) * (1.0 - smoothstep(RenderLook.TILE_LIFT_Z0, RenderLook.TILE_LIFT_Z1, absf(z)))


## The cover's, the trees' and the props' feet: on the planet's ground, a slice a frame. Nothing stands in the sea.
func add_feet(mm: MultiMesh) -> void:
	if mm != null and mm.instance_count > 0:
		_foots.append([mm, 0])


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
	elif _reseat_due and _crater_k >= _standing.size() and _rebake.is_empty() and _job_key < 0 and _held.is_empty():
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
