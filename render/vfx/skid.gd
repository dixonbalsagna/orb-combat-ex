class_name VfxSkid
extends RefCounted
## What a sliding body leaves standing beside its trench (docs/vfx/ground-breaks.md, "A skid that tears a trench"): torn slabs, sods or thin
## plates, from VfxSkidSteps. Big still pieces only: the flying debris and dust are the game's own. It follows the body (the touch point
## fighter.slideX0, the distance fighter.slideD), not the dug ground, so nothing waits for World's cut. Held by the hub, drawn by skid_view.gd.
## Presentation only: reads the sim and never writes it. Its own seeded draws.

const CAP := 192
const TRENCH := "res://sim/world/trench.gd"      # World's trench by force (parked); read when it is there, never a second list here
## A torn block (Art, 12-22), in body heights and degrees: just past the touch LONG long, SHORT near the stop, a quarter as thick as long
## and never thicker than the trench is deep there; tipped TILT, far end up the way the body went, neighbours at least TILT_APART apart.
const LONG_MIN := 2.5
const LONG_MAX := 3.0
const SHORT_BH := 1.2
const THICK := 0.25
const TILT_MIN := 20.0
const TILT_MAX := 35.0
const TILT_APART := 6.0
const TOP_SHOW := 0.6                             # of a block's thickness: how much of its top is turned to the camera
const HEAP_ZONE_BH := 5.0                         # this near the stop nothing stands above the heap
## What stands there (Game Design, ground-that-breaks.md 1.9). No two neighbours the same height: each differs from the one before by at least
## DIFFER of it. One slab in three lies nearly flat, by chance, and never more than three stand in a row.
const DIFFER := 0.25
const FLAT_CHANCE := 0.28
const FLAT_MAX_DEG := 9.0
const ROW_MAX := 3
const HIGH_FAST_BH := 1.8                         # a standing slab's height just past the touch, and near the stop
const HIGH_SLOW_BH := 0.8
const PAVE_LONG_BH := 2.2                         # a street's slabs are cut to one size: they differ by tilt and by how far they slid
const PAVE_THICK_BH := 0.3
const SOD_HIGH_BH: Array = [0.2, 0.3, 0.4, 0.5]   # a sod's highest point by tier: it never stands
const SOD_THICK_BH := 0.08                        # its soil, seen from the side
const SOD_SHOW_BH := 0.1                          # its turf, seen from over it
const SOD_BLADE_BH := 0.09                        # its blades of grass, inside the sod's height
const SOD_LONG_BH := 3.6                          # a torn strip just past the touch
const SOD_SHORT_BH := 2.4                         # and near the stop
const SOD_NEAR_BH := 0.2                          # laid on the camera's side (ground falling away behind), its highest point
const SOD_FALL_BH := 0.25                         # the ground behind that far below the trench's near lip: the strip would not be seen
const SIDE_OF_TOP := 0.72       # a slab's faces keep at least this much of its top's brightness: rock's lower layers are near black,
const LOW_OF_TOP := 0.58        # and a tipped block read as a black box with a thin rim
const WEDGE_OF_TOP := 0.40      # the wedge stays the darkest face
const CUT_BH := 0.12                              # ground that far down under a resting piece: it would hang over the cut
const CLEAR_STEP_BH := 0.25                       # how far a piece steps out at a time to come to rest clear of it
const CLEAR_STEPS := 40                           # ... and how many times before it gives up and breaks
const RECHECK := 2                                # lying pieces looked at again each tick, in turn: a later crater or a wider cut breaks them up
const PLATE_HIGH_BH := 0.6                        # ice: thin plates, 30 degrees at most
const PLATE_TILT_MAX := 30.0
const PLATE_THICK_BH := 0.14

class Piece:
	var shape: String = "slab"   # "slab", "sod" or "plate" (the step list's `stands`)
	var flat: bool = false       # a slab or plate lying nearly flat
	var close: bool = false      # a slab raised short of the stop, sized by the thrower's tier
	var tuft: float = 0.0        # a sod's blades of grass, over its turf
	var x: float = 0.0       # a block: its low end (the touch side), where its top is flush with the ground
	var z: float = 0.0
	var line: float = 0.0    # the fighters' line where it was torn, and the trench's half width there
	var half: float = 0.0
	var near: int = -1       # a sod: 0 behind the line, 1 laid on the camera's side; -1 until the view has read the ground
	var born: int = 0
	var dir: float = 1.0
	var w: float = 90.0      # along the line (a block: its length)
	var t: float = 16.0      # a block's, a plate's or a lump's thickness
	var d: float = 70.0      # depth
	var col := Color.WHITE    # a block's upper layer; a plate's or a lump's own colour
	var cover := Color.WHITE  # the surface on a block's top
	var low := Color.WHITE    # a block's lower layer
	var deep := Color.WHITE   # the cut's darkest tone, under the raised end
	var ang: float = 0.0      # a block's tilt, radians
	var back: bool = false    # the rear half of a block broken in two: lies flatter
	var road: bool = false    # torn from paving: it has the road's line
	var top: PackedVector2Array = PackedVector2Array()   # its torn top edge: (along, down from the surface), low end first
	var bits: Array = []      # chips lying at the mouth of its wedge: [along the line from the low end, size]
	var yaw: float = 0.0      # how far the line has turned under it since it was torn: its shape is turned by this about (x, z)

var pieces: Array = []           # Piece, oldest first
var tracks: Array = [null, null, null, null]   # per fighter slot: VfxSkidSteps for the journey it is on
var dirs: Array = [1.0, 1.0, 1.0, 1.0]
var lasts: Array = [0.0, 0.0, 0.0, 0.0]        # the distance slid at the last look
var first_v: Array = [1.0, 1.0, 1.0, 1.0]      # the normalised speed it touched with (fighter.slide)
var tilts: Array = [0.0, 0.0, 0.0, 0.0]        # the last standing block's tilt in that slot, degrees
var highs: Array = [0.0, 0.0, 0.0, 0.0]        # the last piece's height, units
var rows: Array = [0, 0, 0, 0]                 # how many have stood in a row
var closed: Array = [false, false, false, false]   # the last one stood by the tier, short of the stop
var _own: Array = []                            # the body being stepped has a trench size of its own (own_size), else []
var _own_k: float = 1.0                         # ... and its slabs are this much larger for it
static var sized_over: Callable = Callable()    # the tests: (S, f) -> [half width, depth, force] in World's place
static var _sized = null                        # World's contact rules, when they have a size of a slide's own to give
static var _sized_looked: bool = false
var look_over: String = ""                     # the tests: this ground class for every step
var field = null                               # the drawing pane's tile ground (RenderTileField), read only, for its colours
var tick: int = 0
var seed_: int = 1
var made: int = 0                # steps taken so far (the tests)
var crumbled: int = 0            # pieces that found nowhere whole to lie, or were undercut later
var _look: int = 0               # the lying piece looked at last
var pin := VfxPin.new()          # what stands keeps its place on the planet when the line turns
const PLACE_BUCKET := 4000.0     # past the band's reach and any building's half width
var _places: Dictionary = {}     # the buildings by bucket along the line (ground_name)
var _places_of: int = -1
static var _trench = null
static var _pals: Dictionary = {}
static var _looked: bool = false


func reset(seed: int) -> void:
	seed_ = seed
	pieces = []
	tracks = [null, null, null, null]
	dirs = [1.0, 1.0, 1.0, 1.0]
	lasts = [0.0, 0.0, 0.0, 0.0]
	first_v = [1.0, 1.0, 1.0, 1.0]
	tilts = [0.0, 0.0, 0.0, 0.0]
	highs = [0.0, 0.0, 0.0, 0.0]
	rows = [0, 0, 0, 0]
	closed = [false, false, false, false]
	_own = []
	_own_k = 1.0
	made = 0
	pin = VfxPin.new()
	tick = 0
	_places = {}
	_places_of = -1
	crumbled = 0
	_look = 0


static var hang_ok: bool = false      # tests only: as before, a piece may rest over the cut


## How far the planet's marks lower the ground at strip x, depth z (below 0: cut). Read only; the sim's own direction for a place (SimField.placeIn), in its own numbers.
static func cut_at(S: SimState, x: float, z: float) -> float:
	var fr = S.frame
	if fr == null or int(S.storeN) <= 0:
		return 0.0
	var a: float = SimWrap.sdx(fr.x0, x) / SimField.R
	var d := Vector3(fr.px, fr.py, fr.pz)
	var qx: float = fr.px * cos(a) + fr.tx * sin(a)
	var qy: float = fr.py * cos(a) + fr.ty * sin(a)
	var qz: float = fr.pz * cos(a) + fr.tz * sin(a)
	var b: float = z / SimField.R
	if b != 0.0:
		var nx: float = fr.ty * fr.pz - fr.tz * fr.py
		var ny: float = fr.tz * fr.px - fr.tx * fr.pz
		var nz: float = fr.tx * fr.py - fr.ty * fr.px
		qx = qx * cos(b) + nx * sin(b)
		qy = qy * cos(b) + ny * sin(b)
		qz = qz * cos(b) + nz * sin(b)
	return WorldStore.heightDelta(S, qx, qy, qz)


## Is any of a piece's ground cut? Its length along the line, its depth beside it; a sod may be laid on either side, so both of its sides are looked at.
static func over_cut(S: SimState, p: Piece, half: float) -> bool:
	var low: float = -CUT_BH * VfxSkidSteps.BH
	var sides: Array = [-1.0, 1.0] if p.shape == "sod" else [-1.0]
	var long_: float = p.w
	for pt: Vector2 in p.top:
		long_ = maxf(long_, pt.x)
	for i in range(5):
		var x: float = SimWrap.wrap(p.x + p.dir * long_ * float(i) * 0.25)
		for side: float in sides:
			for j in range(3):
				if cut_at(S, x, p.line + side * (half + p.d * float(j) * 0.5)) < low:
					return true
	return false


## Step a piece out from the line until the ground under it is whole, as far as CLEAR_STEPS. False: nowhere within reach.
func clear_of_cut(S: SimState, p: Piece) -> bool:
	if hang_ok:
		return true
	for k in range(CLEAR_STEPS + 1):
		var half: float = p.half + float(k) * CLEAR_STEP_BH * VfxSkidSteps.BH
		if not over_cut(S, p, half):
			p.z -= half - p.half
			p.half = half
			return true
	return false


## Lay a torn piece where it lies on whole ground, or let it break up.
func _rest(S: SimState, p: Piece) -> void:
	if clear_of_cut(S, p):
		_add(p)
	else:
		crumbled += 1


## A later crater or a wider cut under what already lies: it breaks up and goes. RECHECK pieces a tick, in turn.
func _drop_undercut(S: SimState) -> void:
	if hang_ok or int(S.storeN) <= 0:
		return
	for n in range(mini(RECHECK, pieces.size())):
		if pieces.is_empty():
			return
		_look = (_look + 1) % pieces.size()
		if over_cut(S, pieces[_look], pieces[_look].half):
			pieces.remove_at(_look)
			crumbled += 1


## A pack body: one of the horde's weak fighters, not a player's.
static func is_pack(f) -> bool:
	return f.hd != null and f.hd.kind != 0


## World's size for a slide that carries its own (Pile-On's forward finisher: it slides slowly and digs by tier and charge): [half width, depth, force], or []
## for an ordinary slide, which keeps the size worked out from its speed. Read with the earth in every slot (data/vfx/plough.json every_slot); asked for by
## name, so this runs without World's change.
static func own_size(S: SimState, f) -> Array:
	if not VfxPlough.every_slot():
		return []
	var r = null
	if sized_over.is_valid():
		r = sized_over.call(S, f)
	else:
		if not _sized_looked:
			_sized_looked = true
			var sc = load("res://sim/world/contact.gd")
			if sc != null:
				for m in sc.get_script_method_list():
					if String(m.name) == "sizedTrench":
						_sized = sc
						break
		if _sized != null:
			r = _sized.call("sizedTrench", S, f, f.get("launchBy"), String(WorldContact.lookAt(S, f.x)))
	if (r is Array or r is PackedFloat64Array or r is PackedFloat32Array) and r.size() >= 2:
		return Array(r)
	return []


## Half the width of the trench a body is digging: its own when it has one, else the speed's.
static func width_of(S: SimState, f, cls: String) -> float:
	var own: Array = own_size(S, f)
	return float(own[0]) if not own.is_empty() else half_width(f, cls)


## Half the width of the trench under a skidding body now, units: the ground's own number, so the slabs stand on its edge and come in as
## it slows. World's trench by force when it is on, else the groove the game digs today.
static func half_width(f, cls: String) -> float:
	if not _looked:
		_looked = true
		if ResourceLoader.exists(TRENCH):
			_trench = load(TRENCH)
	var e: float = maxf(f.slideE, 0.0)
	if _trench != null and _trench.on():
		return _trench.halfWidth(e, f.slide / maxf(1.0, sqrt(e) * _trench.SPEED_REF), cls)
	return WorldSlide.HW0 + WorldSlide.HW_E * sqrt(e)


## How deep the trench is under a skidding body now, units: a torn block is never thicker than that.
static func depth_at(f, cls: String) -> float:
	half_width(f, cls)
	if _trench != null and _trench.on():
		return _trench.depth(maxf(f.slideE, 0.0), f.slide / maxf(1.0, sqrt(maxf(f.slideE, 0.0)) * _trench.SPEED_REF), cls)
	return minf(WorldSlide.D_MAX, WorldSlide.D0 + WorldSlide.D_V * f.slide)


## How high the heap it stops against will stand, units (World's trench, else today's end berm).
static func heap_height(f, cls: String, v0: float) -> float:
	half_width(f, cls)
	if _trench != null and _trench.on():
		return float(_trench.heap(maxf(f.slideE, 0.0), cls)[1])
	return minf(WorldSlide.D_MAX, WorldSlide.D0 + WorldSlide.D_V * v0 * 0.25) * WorldSlide.BERM


## The highest point of a piece above the ground it stands in, units.
static func top_of(p: Piece) -> float:
	var high: float = 0.0
	if p.shape == "sod":
		for pt: Vector2 in p.top:
			high = maxf(high, pt.y)
		return high + SOD_SHOW_BH * VfxSkidSteps.BH + p.tuft
	for pt: Vector2 in p.top:
		high = maxf(high, pt.x * sin(p.ang) + (pt.y + p.t * TOP_SHOW) * cos(p.ang))
	return high


## A sod's line: a flap of turf that leaves the ground at its near end, humps, and droops back to it at the far one. Ragged: no two points
## even. (along, up)
static func bent(rng: SimRng, len_: float, high: float) -> PackedVector2Array:
	var out := PackedVector2Array([Vector2.ZERO])
	var hump: Array = [0.75, 0.4, 1.0, 0.45, 0.6]      # torn: high and low by turns, never one smooth back
	for i in range(5):
		var up: float = high if i == 2 else high * float(hump[i]) * rng.range_(0.75, 1.1)
		out.append(Vector2(len_ * (float(i + 1) / 6.0 + rng.range_(-0.05, 0.05)), up))
	out.append(Vector2(len_, high * rng.range_(0.02, 0.1)))
	return out


## A block's torn top edge: one or two uneven steps down, and no square corner at the raised end. No two alike.
static func torn(rng: SimRng, len_: float, thick: float) -> PackedVector2Array:
	var bh: float = VfxSkidSteps.BH
	var knock: float = minf(rng.range_(0.3, 0.6) * bh, len_ * 0.3)
	var pts := PackedVector2Array([Vector2.ZERO])
	var v: float = 0.0
	var steps: int = 1 if rng.range_(0.0, 1.0) < 0.5 else 2
	for i in range(steps):
		var u: float = len_ * (rng.range_(0.22, 0.45) if i == 0 else rng.range_(0.52, 0.64))
		pts.append(Vector2(u, v))
		v -= thick * rng.range_(0.1, 0.2)
		pts.append(Vector2(u + len_ * rng.range_(0.01, 0.05), v))
	pts.append(Vector2(len_ - knock, v))
	pts.append(Vector2(len_, maxf(v - thick * rng.range_(0.3, 0.5), -thick * 0.8)))
	return pts


## One unfrozen tick: follow each skidding body and add what it has passed. A journey keeps its count through a hop off a bump.
## The line has turned: put every piece back where it lies on the planet.
func keep(S: SimState) -> void:
	if not pin.due(S):
		return
	for p: Piece in pieces:
		var a: PackedFloat64Array = pin.move(p.x, p.z)
		p.line += a[1] - p.z
		p.x = a[0]
		p.z = a[1]
		p.yaw += a[2]


func step(S: SimState) -> void:
	keep(S)
	tick += 1
	_drop_undercut(S)
	if _places_of != S.buildings.size():
		_bucket_places(S)      # the houses by where they stand, made before any slab asks: a few ms, not to be spent in the frame a trench starts
	_grow(VfxPlough.slots(S))
	for i in range(mini(tracks.size(), S.fighters.size())):
		var f = S.fighters[i]
		# on the ground and skidding: not in the air, not on its feet (two lines, never a trench), not yet rolling (a thin furrow)
		if f.slide <= 0.0 or f.slideFeet or f.tumbleT >= 0:
			continue
		var cls: String = look_over if look_over != "" else String(WorldContact.lookAt(S, f.x))
		var tr: VfxSkidSteps = tracks[i]
		if tr == null or absf(SimWrap.sdx(tr.x0, f.slideX0)) > 1.0 or f.slideD < lasts[i] - 1.0:
			tr = VfxSkidSteps.new()
			tr.begin(f.slideX0, cls, int(floor(f.launchTier + 0.001)))     # the sliding body's own launch tier, as Audio reads it
			tracks[i] = tr
			first_v[i] = f.slide
			tilts[i] = 0.0
			highs[i] = 0.0
			rows[i] = 0
			closed[i] = false
			var way: float = SimWrap.sdx(f.slideX0, f.x)
			dirs[i] = signf(f.vx) if absf(f.vx) > 1.0 else (signf(way) if absf(way) > 1.0 else 1.0)
		lasts[i] = f.slideD
		for st: VfxSkidSteps.Step in tr.advance(f.slideD, dirs[i], absf(f.vx), tick, cls):
			_own = own_size(S, f)
			_own_k = 1.0
			# biggest near the touch, dying away to the speed he starts to roll at (World's own number)
			var left: float = (f.slide - WorldContact.K_SK2TU) / maxf(1.0, first_v[i] - WorldContact.K_SK2TU)
			if not _own.is_empty():      # a sized send has no roll: it slides to its stop, and its slabs are as large as its trench is wide
				left = f.slide / maxf(1.0, first_v[i])
				_own_k = clampf(float(_own[0]) / maxf(half_width(f, cls), 1.0), 1.0, float(VfxSkidSteps.cfg()["own_max"]))
			_raise(S, st, f, dirs[i], cls, i, clampf(left, 0.0, 1.0))
	if VfxPlough.every_slot():
		pieces = VfxPlough.nearest(pieces, CAP, S, &"x")


## What one step brings up. share: how much of the skid's speed is left above a roll, 1 at the touch.
func _raise(S: SimState, st: VfxSkidSteps.Step, f, dir: float, cls: String, slot: int, share: float) -> void:
	var rng := SimRng.new(SimRng.deriveSeed(seed_ + st.k * 977 + slot * 131071 + int(st.x), "vfx.skid"))
	var bh: float = VfxSkidSteps.BH
	var half: float = maxf(float(_own[0]) if not _own.is_empty() else half_width(f, cls), bh)          # never on the fighters' own line
	# It comes up just behind the body, on the tick of its thud. The list allows one step in 6 ticks, so at speed a step's own point falls 3 to 5
	# body heights behind, which the following camera does not show.
	var here: float = SimWrap.wrap(f.x - dir * bh * 0.5)
	var biome: String = ground_name(S, here, f.z)      # the name Rendering's ground takes its colours by
	var c: Dictionary = pal(biome)
	# on World's field the drawn ground takes its colour at its own point on the planet: ask it (the name above is the strip's)
	if field != null and field.field_world:
		c = pal_of(int(field.palette_at(field.dir_at(here, f.z - half, S.frame))))
	# high ground is bare rock (Rendering's own heights): no turf to tear off there
	var bare: bool = WorldTerrain.groundY(S, here) > float(RenderBiomeLook.ROCK_ABOVE.get(biome, 1.0e9))
	if field != null and field.field_world:
		bare = false      # the drawing's own colour, with no second rule over it
	if st.stands != "none":
		_stand(S, st, here, f, dir, cls, slot, share, rng, c, bare, half)
	made += 1


## The piece that stands behind the line at a step: a torn slab, a bent sod or a thin plate (st.stands).
func _stand(S: SimState, st: VfxSkidSteps.Step, here: float, f, dir: float, cls: String, slot: int, share: float, rng: SimRng, c: Dictionary, bare: bool, half: float) -> void:
	var bh: float = VfxSkidSteps.BH
	var fast: float = minf(share / 0.85, 1.0)      # full size just past the touch
	var z: float = f.z - half
	var deep: float = bh * rng.range_(0.5, 0.8) * (1.4 if st.stands == "sod" else 1.0)
	var last_high: float = highs[slot]
	var paving: bool = cls == "paving"
	var tier: int = tracks[slot].tier if tracks[slot] != null else 1
	var sod: bool = st.stands == "sod"
	var plate: bool = st.stands == "plate"
	# Short of the stop, from near_from_bh in to the heap zone, slabs stand by the thrower's tier (near_high_bh), so a harder throw leaves more
	# where the body ends up. left: what is still to slide.
	var left: float = still_to_slide(S, f, dir)
	var cfg: Dictionary = VfxSkidSteps.cfg()
	var close: bool = st.stands == "slab" and not (paving and tier < 2) and left >= HEAP_ZONE_BH * bh and left < float(cfg["near_from_bh"]) * bh
	# lying flat: paving at tier 1 always; else one slab in three by chance, and after three standing the next one
	var flat: bool = false
	if not sod:
		flat = (paving and tier < 2) or int(rows[slot]) >= ROW_MAX or (rng.range_(0.0, 1.0) < FLAT_CHANCE and not close)
	var deg: float = rng.range_(3.0, FLAT_MAX_DEG) if flat else rng.range_(TILT_MIN, PLATE_TILT_MAX if plate else TILT_MAX)
	var last: float = tilts[slot]
	if not flat and not sod:
		var lo: float = TILT_MIN
		var hi: float = PLATE_TILT_MAX if plate else TILT_MAX
		if paving:      # one size of slab: the tilt alone makes the neighbours differ, so it goes high and low in turn
			deg = rng.range_(lo, lo + 2.0) if last > (lo + hi) * 0.5 else rng.range_(hi - 4.0, hi)
		elif absf(deg - last) < TILT_APART:
			deg = last + TILT_APART + 1.0 if last < (lo + hi) * 0.5 else last - TILT_APART - 1.0
		tilts[slot] = deg
	rows[slot] = 0 if flat or sod else int(rows[slot]) + 1
	var a: float = deg_to_rad(deg)
	var rise_of: float = sin(a) + THICK * TOP_SHOW * cos(a)      # a slab's height for each unit of its length
	var high: float = bh * lerpf(HIGH_SLOW_BH, HIGH_FAST_BH, fast) * (1.0 if last_high <= 0.0 else rng.range_(0.75, 1.0))
	var long_: float = bh * lerpf(SHORT_BH, LONG_MAX, fast)
	var thickest: float = float(_own[1]) if not _own.is_empty() else depth_at(f, cls)
	if close:
		high = bh * float((cfg["near_high_bh"] as Array)[tier - 1]) * rng.range_(0.92, 1.0)
	if sod:
		high = bh * float(SOD_HIGH_BH[tier - 1]) * rng.range_(0.9, 1.0)      # as high as the tier allows
		long_ = bh * lerpf(SOD_SHORT_BH, SOD_LONG_BH, fast) * rng.range_(0.9, 1.1)
	elif plate:
		high = minf(high, bh * PLATE_HIGH_BH * rng.range_(0.75, 1.0))
		long_ = minf(high / (sin(a) + PLATE_THICK_BH / 2.0), bh * 2.2)
	elif close and not flat:      # as long as that height asks, with the thickness the trench allows
		var th: float = minf(bh * PAVE_THICK_BH if paving else high / rise_of * THICK, thickest)
		long_ = minf((high - th * TOP_SHOW * cos(a)) / sin(a), bh * LONG_MAX)
	elif paving:
		long_ = bh * PAVE_LONG_BH
		high = long_ * sin(a) + bh * PAVE_THICK_BH * TOP_SHOW * cos(a)
	elif not flat:
		long_ = minf(high / rise_of, bh * LONG_MAX)
	# near the stop nothing stands above the heap
	var cap: float = INF
	if left < HEAP_ZONE_BH * bh:
		cap = heap_height(f, cls, first_v[slot])
	# no two neighbours the same height
	var thick: float = bh * SOD_THICK_BH if sod else (bh * PLATE_THICK_BH if plate else (bh * PAVE_THICK_BH if paving else long_ * THICK))
	thick = minf(thick, thickest)
	var made_high: float = high if sod else long_ * sin(a) + thick * TOP_SHOW * cos(a)
	var want: float = minf(made_high, cap)
	# (the first one short of the stop takes its tier's height whatever stood before it)
	var first: bool = close and not flat and not bool(closed[slot])
	closed[slot] = close and not flat
	if not sod and not first and last_high > 0.0 and absf(want - last_high) < last_high * DIFFER:
		var up: float = last_high * (1.0 + DIFFER + 0.07)
		var limit: float = minf(cap, bh * float(SOD_HIGH_BH[tier - 1]) if sod else (bh * PLATE_HIGH_BH if plate else (high * 1.15 if close else (made_high if paving else bh * HIGH_FAST_BH * 1.15))))
		want = up if want >= last_high and up <= limit else last_high * (1.0 - DIFFER - 0.05)
	# the first short of the stop takes its tier's height, but never so near the one before that they read as a pair
	if first and last_high > 0.0 and absf(want - last_high) < last_high * DIFFER:
		want = last_high * (1.0 + (DIFFER + 0.01) * (1.0 if want >= last_high else -1.0))
	var k: float = want / maxf(made_high, 1.0)
	if sod:
		high = want
	else:
		long_ *= k
		thick *= k
	highs[slot] = want
	var p := Piece.new()
	p.shape = st.stands
	p.line = f.z
	p.half = half
	p.flat = flat
	p.close = close
	p.w = long_
	p.t = thick
	p.d = deep
	p.ang = 0.0 if sod else a
	p.x = SimWrap.wrap(here - dir * long_)      # its far end just behind the body
	p.z = z - deep * 0.5
	p.born = tick
	p.dir = dir
	p.cover = (c["lit"] as Color) if bare else (c["top"] as Color)
	p.col = c["deep"] if sod else held(c["under"], p.cover, SIDE_OF_TOP)     # a sod's side is earth; a slab's, the layer under the skin
	p.low = (c["deep"] as Color).darkened(0.2) if sod else held((c["under"] as Color).darkened(0.25), p.cover, LOW_OF_TOP)
	p.deep = (c["deep"] as Color).darkened(0.35) if sod else held((c["deep"] as Color).darkened(0.35), p.cover, WEDGE_OF_TOP)
	p.road = paving
	if sod:
		p.tuft = minf(bh * SOD_BLADE_BH, high * 0.3)
		p.top = bent(rng, long_, maxf(high - bh * SOD_SHOW_BH - p.tuft, bh * 0.04))
		_rest(S, p)
		return
	# one slab in five broken in two, the rear half lying flatter
	if st.stands == "slab" and not paving and not flat and not close and st.k % 5 == 3:
		var rear := Piece.new()
		rear.shape = p.shape
		rear.line = p.line
		rear.half = p.half
		rear.back = true
		rear.w = long_ * 0.4
		rear.t = thick * 0.6
		rear.d = deep
		rear.ang = a * 0.4
		rear.x = p.x
		rear.z = p.z
		rear.born = tick
		rear.dir = dir
		rear.cover = p.cover
		rear.col = p.col
		rear.low = p.low
		rear.deep = p.deep
		rear.top = torn(rng, rear.w, rear.t)
		for j in range(2):
			rear.bits.append([rear.w * cos(rear.ang) + bh * rng.range_(-0.3, 0.2), bh * rng.range_(0.08, 0.14)])
		_rest(S, rear)
		p.x = SimWrap.wrap(p.x + dir * long_ * 0.46)
		p.w = long_ * 0.62
	p.top = torn(rng, p.w, p.t)
	# the ragged outline moves a block's height by its own amount: bring the whole of it to the height chosen, so neighbours differ by what
	# was chosen. Where the trench caps the thickness, the length makes up the rest.
	var broken: bool = p.w < long_
	var grow: float = clampf(want / maxf(top_of(p), 1.0), 0.7, 1.6)
	p.w *= grow
	p.t = minf(p.t * grow, maxf(thickest, p.t))
	for j in range(p.top.size()):
		p.top[j] *= grow
	var far: float = 0.0
	for pt: Vector2 in p.top:
		far = maxf(far, pt.x)
	var more: float = clampf(1.0 + (want - top_of(p)) / maxf(far * sin(p.ang), 1.0), 0.7, 1.4)
	p.w *= more
	for j in range(p.top.size()):
		p.top[j].x *= more
	if not broken:
		p.x = SimWrap.wrap(here - dir * p.w)
	for j in range(2 + (1 if rng.range_(0.0, 1.0) < 0.5 else 0)):
		p.bits.append([p.w * cos(a) + bh * rng.range_(-0.35, 0.3), bh * rng.range_(0.1, 0.2)])
	_rest(S, p)


## The name Rendering's ground takes its colours by at strip x, depth z: near buildings its city or village paving (the rule of the tile
## ground's place band, RenderTileField.palette_at), else the planet's fine biome there.
func ground_name(S: SimState, x: float, z: float) -> String:
	var b: String = WorldBiomes.biomeAt(x)
	var town: bool = b == "city" or b == "village"
	if in_place(S, x, z):
		return b if town else "city"
	if not town and SimField.cur != null:
		var fine: int = SimField.fineAt(SimField.cur, SimWrap.wrap(x))
		if fine > 0:
			return WorldClimate.fineName(fine)
	return WorldBiomes.fineNameAt(x)


## Whether a point lies inside a place's band, by the mask the ground is drawn with: within half the band's ease of a building, along the
## line only as shipped (RenderTileField.mask2d off), or along and across it.
func in_place(S: SimState, x: float, z: float) -> bool:
	if absf(z) >= RenderLook.TILE_PLACE_DEPTH:
		return false
	if _places_of != S.buildings.size():
		_bucket_places(S)
	var two: bool = RenderTileField.mask2d
	var m: float = RenderLook.TILE_PLACE_MARGIN
	var reach: float = RenderLook.TILE_PLACE_EASE * 0.5
	var k: int = int(SimWrap.wrap(x) / PLACE_BUCKET)
	var n: int = ceili(SimConst.W / PLACE_BUCKET)
	for o in [-1, 0, 1]:
		for bd in _places.get(posmod(k + o, n), []):
			var g = bd.g
			if not two:
				if absf(SimWrap.sdx(float(g.x), x)) - float(bd.w) * 0.5 - m < reach:
					return true
				continue
			var dx: float = maxf(absf(SimWrap.sdx(float(g.x), x)) - float(g.w) * 0.5 - m, 0.0)
			var dz: float = maxf(absf(z - float(g.z)) - float(g.d) * 0.5 - m, 0.0)
			if dx * dx + dz * dz < reach * reach:
				return true
	return false


## The buildings by where they stand along the line, once a match: a look then reads only the ones near.
func _bucket_places(S: SimState) -> void:
	_places = {}
	_places_of = S.buildings.size()
	for bd in S.buildings:
		var k: int = int(SimWrap.wrap(float(bd.g.x)) / PLACE_BUCKET)
		if not _places.has(k):
			_places[k] = []
		(_places[k] as Array).append(bd)


## The tones Rendering gives a biome's ground (RenderBiomeLook, Art's data and the render's own city and village), so a plate is the
## ground it was torn from: its top, its bare rock, and what lies under. Snow's top is drawn dimmer than the data's white, so the
## fighter stays the brightest thing (Art).
static func pal(biome: String) -> Dictionary:
	return pal_of(RenderBiomeLook.id_of(biome))


static func pal_of(id: int) -> Dictionary:
	if not _pals.has(id):
		var t: Array = RenderBiomeLook.tones(RenderBiomeLook.data(), id)
		var top: Color = t[0]
		if top.get_luminance() > 0.72:
			top = top.lerp(Color(0.54, 0.59, 0.67), 0.4)
		_pals[id] = {"top": top, "lit": t[3], "under": t[7], "deep": t[8]}
	return _pals[id]


## A sized send's piece, made larger by its share: the near edge and the end just behind the body stay where they were, and it is never thicker than its
## own trench is deep.
func _enlarge(p: Piece) -> void:
	var k: float = _own_k
	p.x = SimWrap.wrap(p.x - p.dir * p.w * (k - 1.0))
	p.z -= p.d * (k - 1.0) * 0.5
	p.w *= k
	p.d *= k
	p.t = minf(p.t * k, maxf(p.t, float(_own[1])))
	p.tuft *= k
	for j in range(p.top.size()):
		p.top[j] *= k
	for bit: Array in p.bits:
		bit[0] *= k
		bit[1] *= k


func _add(p: Piece) -> void:
	if _own_k > 1.0:
		_enlarge(p)
	pieces.append(p)
	while not VfxPlough.every_slot() and pieces.size() > CAP:      # with every slot served the step trims, by nearness
		pieces.pop_front()


## The per-slot lists, long enough for n fighters.
func _grow(n: int) -> void:
	while tracks.size() < n:
		tracks.append(null)
		dirs.append(1.0)
		lasts.append(0.0)
		first_v.append(1.0)
		tilts.append(0.0)
		highs.append(0.0)
		rows.append(0)
		closed.append(false)


## How far a skidding body still has to go, units: World's braking law, on the average slope of the ground ahead (on flat ground alone it
## ran a third short on a downhill throw).
static func still_to_slide(S: SimState, f, dir: float) -> float:
	var travel: float = maxf(f.launchT, 0.01)
	var run: float = maxf(WorldSlide.slideDistance(f.slide, 0.0, travel), VfxSkidSteps.BH)
	var rise: float = WorldTerrain.groundY(S, SimWrap.wrap(f.x + dir * run)) - WorldTerrain.groundY(S, f.x)
	return WorldSlide.slideDistance(f.slide, rise / run, travel)


## A layer's colour for a slab's face: the ground's own, unless it is much darker than the top, when it is lifted to that far below the
## top. It keeps its own hue: rock under a green field stays rock.
static func held(c: Color, top: Color, keep: float) -> Color:
	var have: float = c.get_luminance()
	var want: float = top.get_luminance() * keep
	return c if have >= want else c.lerp(Color.WHITE, (want - have) / maxf(1.0 - have, 0.001))
