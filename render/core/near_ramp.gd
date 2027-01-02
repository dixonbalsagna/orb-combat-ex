class_name RenderNearRamp
extends RefCounted
## The near ground held down by place (docs/rendering/near-ramp.md; STILL GROUND). Between the fight's line and the lens, land may not stand over a ramp: it starts at the line's own ground, before any hit dug it, and climbs
## toward the lens's side at one fixed slope. The sight line it replaces (RenderTileGround._profile, tile_fore) ran from this frame's lens, so the ground in front changed shape whenever the camera moved. Nothing about the
## lens is in the ramp. The camera's side of it: the lens looks down on the line steeper than the ramp climbs, wherever land stands to it (Camera's near-ground).
##   the ramp at u along the line and z in front of it  =  the lowest the line's ground lies within side * z either way  +  slope * z, but no more than top (+ beyond * z past reach)  -  the dig's share
##   the dig's share: D is how far the lowest dug ground within side * z lies under the lowest undug there. It opens the ground in front by D at the line, and on at the slope dig, so the view goes down to the floor;
##   from D / dig out it closes again at digBack. (D isn't the deepest dig within side * z: a crater's floor is level, so on a slope it's cut far deeper uphill, and that depth taken off the lowest ground downhill
##   opened land the floor never reaches: 213 units too low, 554 and more in front of a crater 50 deep.)
##   A hit can lift the line as well: a crater's level floor fills the low side of a slope, and a heap stands up. The ramp goes up by that at the line and by a unit less for every unit out, so it's as before beyond the
##   hit. (Taken whole, it let land up by 170 units, 600 in front.)
## A turn of the planet: the line it left stays held, so what it pressed keeps its shape, but for the land that comes to lie on or behind the line, or within its own height of it (letGo), which is let go.
## The points are the planet's, STEP apart along the line, read once from the match's own ground (RenderTileField.line_ground) and kept: they don't wait for a tile, and no zoom moves them.
## One for each pane; two panes on one line hold the same ramp. Reads the match, writes nothing in it.

const N: int = 512            # the texture's points along the line, by their number modulo N; a power of two
const STEP: float = 32.0      # units between them
const KEEP: int = 184         # points kept either side of the camera; the rest of N stands empty, more than the widest window, so the two ends never meet in one
const ROWS: int = 8           # each point's own ground, and the lowest within 1, 2, 4, .. 64 points either side; as many rows again for the same ground as it's dug
const NONE: float = 1.0e6     # nothing is held there
const AXIS_TOL: float = 1.0e-5   # the line is the same one while its axis is within this of the kept one's (a quarter of a unit on the ground at medium)
const FADE: Vector2 = Vector2(4800.0, 5300.0)   # nothing is held further from the camera than y along the line; from x on the ramp climbs away
const READS: int = 6          # points read a frame as the camera goes along the line: 11,000 units a second
const BATCH: int = 16         # ... and that many wait for one reckoning of the rows, far out of every fight's picture
const SAME: float = 0.3       # units: under half a pixel at the nearest the line is ever drawn
const HELD: int = 2           # lines a turn left that are still held
const AHEAD := Vector2i(2, 5) # points of the turn's end line read a frame from the match's ground: at least, and at most in a short turn
const LOOK: int = 24          # ... and points looked over for them, from the place it turns about outward
const SWEEP: float = 16.0     # units: in a turn a point is read from the tiles again once it has moved this far, and lies on the straight between the two readings meanwhile
const BOW: float = 12.0       # ... or less near the place the line turns about, where its way is bent: the straight lies within a unit and a half of it (this times the distance is the step squared)
const ASIDE: float = 3.0      # units: off that straight by more (the place the line turns about has moved), it's read again where it is
const NOWHERE: int = -2147483648
const MARGIN: float = 256.0   # units round the picture the ramp reaches: a triangle can have one corner outside, and part 3's tiles count as much as seen
const AT: float = 0.25        # units: a point read this near to where it now is stands as read
const NEAR := Vector2(16.0, 80.0)   # ... up to x it puts the tiles right in full, and nothing from y on

static var on: bool = false
static var settles: bool = false       # a dig on the line takes the land in front of it down as far as somebody lying on its floor needs (data settles; share), set where a match starts
static var at_once: bool = false       # tests only: ... in the tick of the dig, before the dig itself is drawn, as at first (near_ramp_check --settlesatonce must fail its row "with the cut")
static var third_reach: bool = false   # tests only: the stretch the third cut read in a turn, whatever the picture needs of it (near_ramp_check --third-reach must fail its row "reach")
static var read_once: bool = false     # tests only: in a turn a point keeps what the tiles had where it was first read (near_ramp_check --read-once must fail its row "same")
static var no_ahead: bool = false   # tests only: a turn reads its points from the tiles alone, as at first (near_ramp_check --no-ahead must fail its turn)
static var open_anyway: bool = false # tests only: a dig on the line opens the ground in front of it in full whatever the data says (near_ramp_check --opens must fail its row "dug")
static var _data: Dictionary = {}
static var _told: bool = false

var line: Line = null
var held: Array = []          # [Line], the newest first
var tex: ImageTexture = null  # the rows of the line, then of the held ones: the material's plane_tex while the ramp is on, so it takes no texture unit of its own
var dug: bool:                # a hit has changed the line somewhere here
	get:
		return line != null and line.dug
var reads: int = 0            # points read from the match's ground, times the rows were reckoned, and lines let go while they could still be seen (the checks)
var reckons: int = 0
var forced: int = 0
var usec: int = 0             # what the last update took
var parts := PackedInt64Array([0, 0, 0, 0, 0])   # ... of it, in a turn: reading ahead from the match, the points from the tiles, their heights now, the rows, handing it to the card (line_cost_probe)
var tiles_read: int = 0       # points read from the tiles, since the start
var whole: bool = false       # tests only: every point read from the tiles again in every frame, over all the third cut's stretch and more: what the savings are held against (near_ramp_check, row 6)
var _S: SimState = null
var _turning: bool = false
var _rest: int = 0
var _n: int = 0
var _hash: int = 0
var _store := PackedFloat64Array()
var _late: Dictionary = {}    # settles: hits not drawn yet: {its place in the store: the line's points it reaches (first, last)}. Those points stay as they were until it is
var _going: Dictionary = {}   # settles: points going down with their blow's bowl: {point: [what's read there, how deep it was opened when that began, the blow's place in the store, how far its bowl was open then, the furthest since]}
var _opening: Array = []      # ... the blows whose bowls began to open in this picture: [place in the store, first point, last point]
static var late_step: bool = false     # tests only: the land waits until the bowl is whole and drops in one picture, as before (near_ramp_check --settleslate must fail its row "dug, together")
var _drawn_yet: Callable      # ... and who says so (RenderTileGround._mark_open: a place in the store -> how far it's open, under 0: not drawn)
var _soft: Dictionary = {}    # points a turn left as the tiles have them, still to be read from the match: {point: its ground there, NAN not yet read}
var _ahead: Dictionary = {}   # points of a turn's end line, read from the match before the line gets there: {point: [where it was read, its ground]}
var _out_n: int = -1          # the point looked over last, counted outward from the place the line turns about; how many in a row had nothing to read, and how far off its place the worst of them was
var _out_ok: int = 0
var _out_off: float = 0.0
var _end: Array = []          # the end line they were last looked over for
var _kn := PackedInt32Array() # in a turn, by a point's number modulo N: which point it is, what's known of it (0 nothing, 1 the place it was read at, 2 the next one too), the two places, and what the tiles had there
var _kt := PackedInt32Array()
var _ka := PackedVector3Array()
var _kb := PackedVector3Array()
var _va := PackedVector2Array()
var _vb := PackedVector2Array()
var _tiles_at: int = -1       # the tiles' count when those were read
var _was: float = 0.0         # where on the line the match turned it last, and at which tick: how fast the fight carries the turn along
var _was_tick: int = -1
var _speed: float = 0.0
var _sent: Dictionary = {}
var _spare: Array = []
var _img: Image = null
var _stale: bool = true
var _pend := Vector2i.ZERO    # points read at the line's two ends whose rows are still to be reckoned


## One line: a great circle with its points.
class Line extends RefCounted:
	var p := Vector3.UP       # a place on it, the heading there and its side toward the lens, and how far along the line that place is
	var h := Vector3.RIGHT
	var s := Vector3.BACK
	var u: float = 0.0
	var lo: int = 0           # the points it holds: from lo up to hi
	var hi: int = 0
	var dug: bool = false     # a hit has changed it: until then the second half of the rows stands empty but for the first of them, and isn't read
	var rows := PackedFloat32Array()   # ROWS of the ground, then ROWS of the dig, N points each
	var raw := PackedByteArray()       # ... as the texture takes them
	var cone := PackedInt32Array()     # while it turns: how many points either side of mid each row holds; empty: all of them
	var mid: int = 0

	static var _bare := PackedFloat32Array()

	func _init() -> void:
		empty()

	func empty() -> void:
		if _bare.is_empty():
			_bare.resize(N * ROWS * 2)
			_bare.fill(NONE)
		rows = _bare.duplicate()
		cone = PackedInt32Array()
		dug = false
		lo = 0
		hi = 0

	## The rows as the texture takes them: a line no hit has changed has its ground twice.
	func bytes() -> PackedByteArray:
		if dug:
			return rows.to_byte_array()
		var b: PackedByteArray = rows.slice(0, N * ROWS).to_byte_array()
		b.append_array(b.duplicate())
		return b

	## How far along the line direction d lies.
	func place(d: Vector3, r: float) -> float:
		return u + atan2(h.dot(d), p.dot(d)) * r

	func at(x: float, r: float) -> Vector3:
		var a: float = (x - u) / r
		return p * cos(a) + h * sin(a)


static var lift_old: bool = "--rampliftold" in OS.get_cmdline_user_args()   # tests: a hit's lift fades a unit for every unit out, as before liftOut
static var tell: bool = "--ramptell" in OS.get_cmdline_user_args()          # tests: why says where the line's ground at a place comes from
var _field: RenderTileField


## data/render/sight-line.json's ramp: its numbers.
static func numbers() -> Dictionary:
	if _data.is_empty():
		var d = RenderTileGround.sight_data().get("ramp")
		_data = d if d is Dictionary else {"on": false, "slope": 0.10, "top": 67.5, "reach": 3000.0, "beyond": 1.0, "side": 0.43, "dig": 0.14, "digBack": 0.5, "letGo": 1.0, "opens": 0.0, "settles": false, "liftOut": 8.0, "liftMost": 200.0}
	return _data


## How much of a dig on the line opens the ground in front of it: 1 all of it, down to the floor; 0 nothing, so only what the hit itself moved changes and the lens rule has to show who's in the hole. In between the ramp
## starts that share of the way down, and is closed again the sooner. 0 for now (docs/design/ground-that-breaks.md 3.4, 28 December). The share is taken where a point is read, so the table and the shader know nothing of it.
static func opens() -> float:
	return 1.0 if open_anyway or settles else clampf(float(numbers().get("opens", 0.0)), 0.0, 1.0)


## Does a dig take the land in front of it down with it (settles; page word nearrampopens)? Only with the ramp on.
static func settling(args: Dictionary) -> bool:
	return on and not args.has("nonearrampopens") and (numbers().get("settles", false) == true or args.has("nearrampopens"))


## Is the ramp on, by the data and the page's words? Only together with the camera's lens rule (data/camera/swing.json pieces.lensFloor): the ramp takes no notice of where the lens stands, so alone it can leave the
## lens inside the land it draws, and land under the ramp in front of a fighter. Refused, it says so once. The word nearrampalone is for measuring the ground alone, never for play.
static func wanted(args: Dictionary) -> bool:
	if args.has("nonearramp") or not (numbers().get("on", false) == true or args.has("nearramp") or args.has("nearrampalone")):
		return false
	if CamPlaces.piece("lensFloor") or args.has("nearrampalone"):
		return true
	if not _told:
		_told = true
		print("near ramp: stays off, because the camera's lens rule is off (data/camera/swing.json pieces.lensFloor); they go on together")
	return false


## This frame's line: the camera's place on it (pv), its heading and its side toward the lens; half: half the picture's width at the line, units; turn: the match is turning the planet.
## lens: how far the picture reaches (spread); empty: as far as the third cut read.
func update(S: SimState, field: RenderTileField, pv: Vector3, hd: Vector3, sd: Vector3, half: float, turn: bool, lens: Vector3 = Vector3.ZERO, drawn_yet: Callable = Callable()) -> void:
	var t0: int = Time.get_ticks_usec()
	_drawn_yet = drawn_yet
	var r: float = field.R
	_field = field
	if line == null or _S != S:
		_S = S
		line = Line.new()
		held.clear()
		_soft.clear()
		_ahead.clear()
		_late.clear()
		_going.clear()
		_turning = false
		_n = 0
		_hash = 0
		_store = PackedFloat64Array()
		_lay(pv, hd, sd, 0.0)
	var off: float = (sd - line.s).length()
	if off > 0.35 or line.p.dot(pv) < 0.5:   # another line altogether (a cut), or one the camera has left
		held.clear()
		_ahead.clear()
		_soft.clear()
		_turning = false
		line.empty()
		_late.clear()
		_going.clear()
		_lay(pv, hd, sd, 0.0)
	elif off > AXIS_TOL:
		if not _turning:
			_hold()
			_going.clear()
			_turning = true
			_ahead.clear()
			_out_n = -1
			_out_ok = 0
			_out_off = 0.0
			_end = []
			_kn.fill(NOWHERE)
			_was_tick = -1
			_speed = 0.0
		_swing(pv, hd, sd, r)
		_rest = 0
	elif _turning and not turn:   # (held still in the middle of a turn, by a pause, it's the same turn)
		_rest += 1
		if _rest > 1:
			_turning = false
	var x: float = line.place(pv, r)
	if absf(x - line.u) > 0.25 * r:   # the anchor goes with the camera, so a flight round the planet has no seam
		var a: float = (x - line.u) / r
		var h: Vector3 = (line.h * cos(a) - line.p * sin(a)).normalized()
		line.p = pv
		line.h = (h - pv * h.dot(pv)).normalized()
		line.u = x
	var c: int = roundi(x / STEP)
	if _turning:
		_read_turn(S, field, c, _reach_of(half, lens))
	else:
		_read_still(S, field, c, half)
	for i in range(held.size() - 1, -1, -1):   # out of every picture
		var l: Line = held[i]
		if acos(clampf(l.at(0.5 * float(l.lo + l.hi) * STEP, r).dot(pv), -1.0, 1.0)) * r > FADE.y + 4.0 * maxf(half, 900.0):
			_spare.append(l)
			held.remove_at(i)
			_stale = true
	var t1: int = Time.get_ticks_usec()
	if _stale:
		_send()
	parts[4] = Time.get_ticks_usec() - t1
	usec = Time.get_ticks_usec() - t0


func _pack() -> void:
	line.raw = line.bytes()
	_stale = true


## many: how many held lines the table has room for (the probe times it with other numbers of them).
func _send(many: int = HELD) -> void:
	_stale = false
	var b: PackedByteArray = line.raw.duplicate()
	for i in range(mini(held.size(), many)):
		b.append_array(held[i].raw)
	b.resize(N * ROWS * 2 * 4 * (1 + many))
	if _img == null or _img.get_height() != ROWS * 2 * (1 + many):
		_img = Image.create_from_data(N, ROWS * 2 * (1 + many), false, Image.FORMAT_RF, b)
		tex = ImageTexture.create_from_image(_img)
	else:
		_img.set_data(N, ROWS * 2 * (1 + many), false, Image.FORMAT_RF, b)
		tex.update(_img)


func _lay(pv: Vector3, hd: Vector3, sd: Vector3, u: float) -> void:
	line.p = pv
	line.h = (hd - pv * hd.dot(pv)).normalized()
	line.s = sd
	line.u = u


## The turn begins: the line as it stood is held, and the turning one starts from its points.
func _hold() -> void:
	if line.raw.is_empty():
		line.raw = line.bytes()
	held.push_front(line)
	_stale = true
	var was: Line = line
	line = _spare.pop_back() if not _spare.is_empty() else Line.new()
	line.p = was.p
	line.h = was.h
	line.s = was.s
	line.u = was.u
	while held.size() > HELD:
		_spare.append(held.pop_back())
		forced += 1


## The line turned a little further about the place where the two cross: that place keeps its number.
func _swing(pv: Vector3, hd: Vector3, sd: Vector3, r: float) -> void:
	var q: Vector3 = line.s.cross(sd)
	q = q.normalized() if q.length_squared() > 1.0e-14 else pv
	if q.dot(pv) < 0.0:
		q = -q
	if q.dot(pv) < 0.9:
		q = pv
	var u: float = line.place(q, r)
	line.p = (q - sd * q.dot(sd)).normalized()
	line.h = (hd - line.p * hd.dot(line.p) - sd * hd.dot(sd)).normalized()
	line.s = sd
	line.u = u


## How wide the picture is z in front of the line, for each unit from there to the lens; how far the lens stands from the line, and how far to a side of the picture's middle.
static func spread(cam: Transform3D, tan_y: float, aspect: float) -> Vector3:
	var out: float = 0.0
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var way: Vector3 = cam.basis.x * (sx * tan_y * aspect) + cam.basis.y * (sy * tan_y) - cam.basis.z
			if way.z < -0.05:
				out = maxf(out, absf(way.x / way.z))
	return Vector3(out, cam.origin.z, absf(cam.origin.x))


## How many points either side of the camera each row of the table is needed for on the card, while the line turns. A place z in front reads the rows whose windows are nearest to side * z, and the picture is the narrower
## the nearer to the lens. Each row is reckoned from the one before it, so that one reaches further by its step. The points themselves reach as far as the third cut's or further: who asks for land outside the picture
## (Camera's lens does, where the line will soon be) has it reckoned from them (_row).
func _reach_of(half: float, lens: Vector3) -> PackedInt32Array:
	var nd: Dictionary = numbers()
	var out := PackedInt32Array()
	out.resize(ROWS)
	var third: int = mini(KEEP, ceili((half + float(nd.side) * float(nd.reach)) / STEP / 2.0) * 2)
	if lens == Vector3.ZERO or whole or third_reach:
		out.fill(third if third_reach or not whole else KEEP)
		return out
	var most: int = ceili(FADE.y / STEP) + 1
	for r in range(ROWS):
		var z0: float = 0.0 if r < 2 else STEP * float(1 << (r - 2)) / float(nd.side)
		if z0 < lens.y + 300.0:
			out[r] = mini(ceili((lens.x * maxf(lens.y - z0, 0.0) + lens.z + MARGIN) / STEP) + 1, most)
	for r in range(ROWS - 1, 0, -1):
		if out[r] > 0:
			out[r - 1] = maxi(out[r - 1], out[r] + maxi((1 << (r - 1)) >> 1, 1))
	out[0] = mini(maxi(out[0] + (out[0] & 1), third), KEEP)
	for r in range(1, ROWS):
		out[r] = mini(out[r], KEEP)
	return out


## While the planet turns every point lies over new ground each frame, too many to read from the match. Every other one is read from the tiles, as the sight line's were, as far out as the picture needs. A height belongs
## to its place, so it isn't kept for the point but with the place: a point is read where it is and where it will be SWEEP further on, and has the straight between the two on its way there. The further from the
## place the line turns about the oftener; the points beside the fight are read once or twice in a turn.
## Beside the fight the tiles are still coarse, by 120 units on a hillside. So the points of the line it will end on are read from the match meanwhile (_look_ahead), and as the turning line comes near such a point, it takes
## the match's ground there and the tiles' only for the step between the two places. Which of the two a point has goes by its distance from the place read, never by time. The last stretch to such a place ends on it.
func _read_turn(S: SimState, field: RenderTileField, c: int, need: PackedInt32Array) -> void:
	var t0: int = Time.get_ticks_usec()
	const M: int = N - 1
	var r: float = field.R
	c = c & ~1
	var m: int = need[0]
	line.lo = c - m
	line.hi = c + m + 1
	_pend = Vector2i.ZERO
	_soft.clear()
	if _kn.is_empty():
		_kn.resize(N)
		_kt.resize(N)
		_ka.resize(N)
		_kb.resize(N)
		_va.resize(N)
		_vb.resize(N)
		_kn.fill(NOWHERE)
	_forget_hits(S, r)
	_forget_tiles(field)
	if not no_ahead and S.frame != null:
		_look_ahead(S, field, m, c)
	var t1: int = Time.get_ticks_usec()
	var n: int = m + 1
	var at := PackedVector3Array()
	var offs := PackedFloat32Array()   # how far each point is from its place on the end line
	at.resize(n)
	offs.resize(n)
	var ask := PackedVector3Array()
	var who := PackedInt32Array()   # which of them, and what for: 0 where it is, 1 where it will be, 2 its place on the end line
	var about: Vector3 = Vector3(S.frame.px, S.frame.py, S.frame.pz).normalized() if S.frame != null else line.p
	for i in range(n):
		var k: int = line.lo + 2 * i
		var d: Vector3 = line.at(float(k) * STEP, r)
		at[i] = d
		var g = _ahead.get(k)
		var off: float = 1.0e9 if g == null else (d - (g[0] as Vector3)).length() * r
		offs[i] = off
		if off < AT:
			continue
		if off < NEAR.y and g[2] == null:
			ask.append(g[0])
			who.append(i * 3 + 2)
		var q: int = k & M
		var st: int = _kt[q] if _kn[q] == k and not whole else 0
		if st == 2:
			var way: Vector3 = _kb[q] - _ka[q]
			var t: float = (d - _ka[q]).dot(way) / way.length_squared()
			if t < -0.05 or t > 2.0 or (d - _ka[q] - way * t).length() * r > ASIDE:
				st = 0
			elif t >= 1.0:
				_ka[q] = _kb[q]
				_va[q] = _vb[q]
				st = 1
		if st == 1 and not read_once:
			var from: Vector3 = _ka[q]
			var gone: float = (d - from).length() * r
			var wide: float = from.cross(about).length() * r   # how far it is from the place the line turns about
			var on_: float = minf(SWEEP, sqrt(BOW * maxf(wide, 1.0)))
			if gone > on_:
				st = 0
			elif gone >= AT:
				var rest: float = 1.0e9
				if g != null and (d - from).dot((g[0] as Vector3) - d) > 0.0:   # (its place on the end line is ahead of it: the last stretch ends there, the one before halfway)
					rest = ((g[0] as Vector3) - from).length() * r
				if rest <= on_:
					_kb[q] = g[0]
				else:
					if rest < 2.0 * on_:
						on_ = maxf(0.5 * rest, gone)
					var a: float = on_ / maxf(wide, 1.0) * (1.0 if from.cross(d).dot(about) > 0.0 else -1.0)
					_kb[q] = (from * cos(a) + about.cross(from) * sin(a) + about * (about.dot(from) * (1.0 - cos(a)))).normalized()
				ask.append(_kb[q])
				who.append(i * 3 + 1)
				st = 2
		if st == 0:
			_kn[q] = k
			_ka[q] = d
			ask.append(d)
			who.append(i * 3)
			st = 1
		_kt[q] = st
	if not ask.is_empty():
		tiles_read += ask.size()
		var got: PackedVector2Array = _tiles(S, field, ask)
		for a in range(ask.size()):
			var k: int = line.lo + 2 * (who[a] / 3)
			match who[a] % 3:
				0: _va[k & M] = got[a]
				1: _vb[k & M] = got[a]
				2: _ahead[k][2] = got[a]
	var t2: int = Time.get_ticks_usec()
	var vs := PackedVector2Array()   # every point's ground and dig, the ones between taken as halfway
	vs.resize(2 * m + 1)
	for i in range(n):
		var k: int = line.lo + 2 * i
		var off: float = offs[i]
		if off < AT:
			vs[2 * i] = _ahead[k][1]
		else:
			var q: int = k & M
			var v: Vector2 = _va[q]
			if _kt[q] == 2:
				var way: Vector3 = _kb[q] - _ka[q]
				v += (_vb[q] - v) * clampf((at[i] - _ka[q]).dot(way) / way.length_squared(), 0.0, 1.0)
			if off < NEAR.y:
				v += clampf((NEAR.y - off) / (NEAR.y - NEAR.x), 0.0, 1.0) * ((_ahead[k][1] as Vector2) - (_ahead[k][2] as Vector2))
			vs[2 * i] = v
			_soft[k] = NAN
		if i == 0:
			continue
		k -= 1
		var half_: Vector2 = 0.5 * (vs[2 * i - 2] + vs[2 * i])
		var g = _ahead.get(k) if minf(off, offs[i - 1]) < NEAR.y + STEP else null
		off = 1.0e9 if g == null else (line.at(float(k) * STEP, r) - (g[0] as Vector3)).length() * r
		if off < AT:
			half_ = g[1]
		else:
			_soft[k] = NAN
			if off < NEAR.y and _ahead.has(k - 1) and _ahead.has(k + 1):
				half_ += clampf((NEAR.y - off) / (NEAR.y - NEAR.x), 0.0, 1.0) * ((g[1] as Vector2) - 0.5 * ((_ahead[k - 1][1] as Vector2) + (_ahead[k + 1][1] as Vector2)))
		vs[2 * i - 1] = half_
	_seen(S)
	var t3: int = Time.get_ticks_usec()
	_rows_of(vs, c, need)
	_pack()
	var t4: int = Time.get_ticks_usec()
	parts[0] = t1 - t0
	parts[1] = t2 - t1
	parts[2] = t3 - t2
	parts[3] = t4 - t3


## The turning line's table from its points: each row as far out as it's needed, the rest empty. The dug ground's rows are the ground's own but for the windows a dig lies in.
func _rows_of(vs: PackedVector2Array, c: int, need: PackedInt32Array) -> void:
	const M: int = N - 1
	var lo: int = c - need[0]
	line.empty()
	line.lo = lo
	line.hi = lo + vs.size()
	line.cone = need
	line.mid = c
	var w: PackedFloat32Array = line.rows
	line.rows = PackedFloat32Array()   # (one owner while it's written, or every write copies it)
	var d0: int = 1 << 40   # the first and last dug point
	var d1: int = -(1 << 40)
	for i in range(vs.size()):
		var k: int = lo + i
		w[k & M] = vs[i].x
		if vs[i].y != 0.0:
			d0 = mini(d0, k)
			d1 = k
	for r in range(1, ROWS):
		if need[r] <= 0:
			break
		_row_of(w, r * N, c - need[r], c + need[r], r)
	line.dug = d1 >= d0
	if line.dug:
		var half: PackedFloat32Array = w.slice(0, N * ROWS)
		w = half.duplicate()
		w.append_array(half)
		for k in range(d0, d1 + 1):
			w[N * ROWS + (k & M)] = vs[k - lo].x - vs[k - lo].y
		for r in range(1, ROWS):
			if need[r] <= 0:
				break
			var reach: int = 1 << (r - 1)
			_row_of(w, (ROWS + r) * N, maxi(c - need[r], d0 - reach), mini(c + need[r], d1 + reach), r)
	else:
		for i in range(vs.size()):
			w[N * ROWS + ((lo + i) & M)] = vs[i].x
	line.rows = w


## Row r of the ground or of the dig, whose numbers start at o, for points a to b: the lower of two places in the row before (_reckon's).
static func _row_of(w: PackedFloat32Array, o: int, a: int, b: int, r: int) -> void:
	const M: int = N - 1
	var h: int = maxi((1 << (r - 1)) >> 1, 1)
	var p: int = o - N
	if r > 1:
		for k in range(a, b + 1):
			w[o + (k & M)] = minf(w[p + ((k - h) & M)], w[p + ((k + h) & M)])
	else:
		for k in range(a, b + 1):
			w[o + (k & M)] = minf(minf(w[p + ((k - 1) & M)], w[p + ((k + 1) & M)]), w[p + (k & M)])


## A tile came or changed since the points were read: those that lie on it are read again.
func _forget_tiles(field: RenderTileField) -> void:
	if field.version == _tiles_at:
		return
	var from: int = _tiles_at
	_tiles_at = field.version
	if from < 0 or from > field.version or field._stored.is_empty() or int(field._stored[0][0]) > from + 1:   # more has come than the log holds
		_kn.fill(NOWHERE)
		for k in _ahead:
			_ahead[k][2] = null
		return
	for x in range(field._stored.size() - 1, -1, -1):
		var e: Array = field._stored[x]
		if int(e[0]) <= from:
			break
		var tile: int = int(e[1])
		var L: int = (tile >> 3) & 7
		var n: int = RenderTileField.level_n(L)
		var mid: Vector3 = RenderTileGround._centre_of(tile & 7, L, n, (tile >> 6) & 511, (tile >> 15) & 511)
		var far: float = (0.75 * RenderTileField.edge() / float(n) + SWEEP) / field.R   # (a circle round the tile, a little wide)
		far *= far
		for k in range(line.lo, line.hi, 2):
			var q: int = k & (N - 1)
			if _kn[q] == k and _ka[q].distance_squared_to(mid) < far:
				_kn[q] = NOWHERE
		for k in _ahead:
			if (_ahead[k][0] as Vector3).distance_squared_to(mid) < far:
				_ahead[k][2] = null


## Places' ground and digs from the tiles.
static func _tiles(S: SimState, field: RenderTileField, ds: PackedVector3Array) -> PackedVector2Array:
	var n: int = ds.size()
	var at := PackedFloat64Array()
	var hs := PackedFloat32Array()
	var gs := PackedFloat32Array()
	var tops := PackedFloat32Array()
	at.resize(n * 3)
	hs.resize(n)
	gs.resize(n)
	tops.resize(n)
	var digs: bool = field.grooves > 0
	for i in range(n):
		var d: Vector3 = ds[i]
		at[i * 3] = d.x
		at[i * 3 + 1] = d.y
		at[i * 3 + 2] = d.z
		hs[i] = field.height_at(d)
		gs[i] = field.dug_there() if digs else 0.0
		tops[i] = field.top_there(d) if hs[i] >= 0.0 else 0.0
	var bw: PackedFloat64Array = WorldStore.bowlsAtBatch(S, at)
	var out := PackedVector2Array()
	out.resize(n)
	for i in range(n):
		out[i] = _parts(hs[i] + gs[i], tops[i], float(bw[i]) - gs[i])
	return out


## The line this turn will end on, as [a place on it, the heading there, the place's number]. The match knows the rest of a turn from its first tick (S.swing: left, above 0 toward the lens, and its plan). It turns about a
## place between the fighters, which their flight carries along, and that moves the line it ends on, by hundreds of units in a throw: so the flight is taken on to the turn's end at the speed it has now.
func _foresee(S: SimState, r: float) -> Array:
	var fr = S.frame
	var q := Vector3(fr.px, fr.py, fr.pz).normalized()
	var h := Vector3(fr.tx, fr.ty, fr.tz)
	h = (h - q * h.dot(q)).normalized()
	var u: float = line.place(q, r)
	var now: int = int(S.tick)
	if now != _was_tick:
		var by: float = (u - _was) / float(now - _was_tick)
		_speed = by if _was_tick >= 0 and now > _was_tick and absf(by) < 200.0 else 0.0
		_was = u
		_was_tick = now
	var sw = S.swing
	if sw == null or not sw.active:
		return [q, h, u]
	var left: float = float(sw.left)
	var n: int = clampi(ceili(float(sw.ticks) - float(sw.tau)), 0, 120) if absf(_speed) > 0.5 else 0
	var k: int = 0
	while k < n:   # three ticks at a time: along the line, then the turn
		k += 3
		var on_: float = _speed * 3.0 / r
		var p: Vector3 = q
		q = (p * cos(on_) + h * sin(on_)).normalized()
		h = (h * cos(on_) - p * sin(on_)).normalized()
		u += _speed * 3.0
		var rest: float = float(sw.way) * (float(sw.deg) - SimSwing.at(sw, minf(float(sw.tau) + float(k), float(sw.ticks))))
		h = _turned(q, h, left - rest)
		left = rest
	return [q, _turned(q, h, left), u]


static func _turned(q: Vector3, h: Vector3, deg: float) -> Vector3:
	var a: float = deg_to_rad(deg)
	return (h * cos(a) + h.cross(q) * sin(a)).normalized()


## The end line's points, read from the match a few a frame, from the place it turns about outward: there the line is at its end first. A point is read if it hasn't been, or if the end has moved from where it was read:
## the further off the more there is still to turn. Once all are read and the end stands, there's nothing to look over.
func _look_ahead(S: SimState, field: RenderTileField, m: int, c: int) -> void:
	var e: Array = _foresee(S, field.R)
	var q: Vector3 = e[0]
	var h: Vector3 = e[1]
	var stray: float = clampf(2.0 * rad_to_deg((h.cross(q) - line.s).length()), AT, 8.0)
	var mid: int = roundi(float(e[2]) / STEP)
	var span: int = m + absi(mid - c)
	if _end.is_empty() or _end[2] != c or _end[3] != m or (q - (_end[0] as Vector3)).length() * field.R > 0.02 or (h - (_end[1] as Vector3)).length() * float(m) * STEP > 0.02 or _out_off > stray:
		_out_ok = 0
		_out_off = 0.0
		_end = [q, h, c, m]
	elif _out_ok > 2 * span + 1:
		return
	var sw = S.swing
	var rest: float = maxf(float(sw.ticks) - float(sw.tau), 1.0) if sw != null and sw.active else 1.0
	var left: int = clampi(ceili(float(2 * m + 1 - _ahead.size()) / (0.6 * rest)), AHEAD.x, AHEAD.y)
	for n in range(LOOK):
		if left <= 0 or _out_ok > 2 * span + 1:
			break
		_out_n = _out_n + 1 if _out_n < 2 * span else 0
		_out_ok += 1
		var k: int = mid + ((_out_n + 1) >> 1) * (1 if _out_n & 1 else -1)
		if k < c - m or k > c + m:
			continue
		var a: float = (float(k) * STEP - float(e[2])) / field.R
		var d: Vector3 = q * cos(a) + h * sin(a)
		var g = _ahead.get(k)
		var off: float = 1.0e9 if g == null else (d - (g[0] as Vector3)).length() * field.R
		if off <= stray:
			_out_off = maxf(_out_off, off)
			continue
		_ahead[k] = [d, _read_at(S, field, d), null]   # (the last: what the tiles have there, once it's needed)
		_out_ok = 0
		left -= 1


## A hit during a turn: what was read ahead within its reach is read again.
func _forget_hits(S: SimState, r: float) -> void:
	var n: int = int(S.storeN)
	if n == _n and int(S.storeHash) == _hash:
		return
	_out_ok = 0
	const W: int = WorldStore.STRIDE
	var c: int = RenderLineMarks.same(S.store, _store, mini(n, _n)) if _n > 0 else 0
	var hit: Array = []
	for k in range(c, _n):
		hit.append(_span(_store, k))
	for k in range(c, n):
		hit.append(_span(S.store, k))
		var sk: int = int(S.store[k * W + WorldStore.O_SUP])
		if sk >= 0 and sk < k:
			hit.append(_span(S.store, sk))
	for s in hit:
		if s.is_empty():
			continue
		var mid: Vector3 = 0.5 * ((s[0] as Vector3) + (s[1] as Vector3))
		var far: float = float(s[2]) + 0.5 * ((s[0] as Vector3) - (s[1] as Vector3)).length() * r
		for k in _ahead.keys():
			if ((_ahead[k][0] as Vector3) - mid).length() * r < far:
				_ahead.erase(k)
		for q in range(N):
			if _kn[q] >= line.lo and _kn[q] < line.hi and ((_ka[q] - mid).length() * r < far + SWEEP):
				_kn[q] = NOWHERE


## A line that stands: the points that come into reach as the camera goes along it, those a new hit dug, and a turn's points read again from the match's own ground.
func _read_still(S: SimState, field: RenderTileField, c: int, half: float) -> void:
	var lo: int = c - KEEP
	var hi: int = c + KEEP + 1
	var sent: bool = false
	if not line.cone.is_empty():   # the turn's rows reached only as far as its pictures: the rest of them now, as the camera may go along the line
		line.cone = PackedInt32Array()
		if line.hi > line.lo:
			_reckon(line.lo, line.hi - 1)
			sent = true
	if line.hi <= line.lo or line.lo >= hi or line.hi <= lo:
		line.empty()
		line.lo = c
		line.hi = c
		_pend = Vector2i.ZERO
		_soft.clear()
		_seen(S)
	while line.lo < lo:
		_drop(line.lo)
		line.lo += 1
	while line.hi > hi:
		line.hi -= 1
		_drop(line.hi)
	# a new hit
	var touched: Vector2i = _join(_hits(S, field.R), _come())
	if touched.y >= touched.x:
		for k in range(maxi(touched.x, line.lo), mini(touched.y, line.hi - 1) + 1):
			if _waits(k):
				continue
			_begin(k, _read(S, field, k))
			_soft.erase(k)
		_reckon(maxi(touched.x, line.lo), mini(touched.y, line.hi - 1))
		sent = true
	if _go_on():
		sent = true
	var first: bool = line.hi - line.lo < 2 * ceili(half / STEP)   # nothing to see yet: all of it at once
	var room: int = 4 * KEEP if first else READS
	while room > 0 and (line.lo > lo or line.hi < hi):
		room -= 1
		if line.hi >= hi or (line.lo > lo and c - line.lo < line.hi - c):
			line.lo -= 1
			_put(line.lo, _read(S, field, line.lo))
			_pend.x += 1
		else:
			_put(line.hi, _read(S, field, line.hi))
			line.hi += 1
			_pend.y += 1
	if _pend.x >= BATCH or (_pend.x > 0 and (first or line.lo == lo)):
		_reckon(line.lo, line.lo + _pend.x - 1)
		_pend.x = 0
		sent = true
	if _pend.y >= BATCH or (_pend.y > 0 and (first or line.hi == hi)):
		_reckon(line.hi - _pend.y, line.hi - 1)
		_pend.y = 0
		sent = true
	# a turn's points: the match's own ground where it's the same to less than half a pixel, else once the point is out of the picture
	if not _soft.is_empty():
		var far: float = half + float(numbers().side) * float(numbers().reach) + STEP
		var left: int = READS
		var from: int = 1 << 40
		var to: int = -(1 << 40)
		for k in _soft.keys():
			if k < line.lo or k >= line.hi:
				_soft.erase(k)
				continue
			if _waits(k):
				continue
			var v = _soft[k]
			if not v is Vector2:
				if left <= 0:
					continue
				left -= 1
				v = _read(S, field, k)
				_soft[k] = v
			var q: int = k & (N - 1)
			if (absf(v.x - line.rows[q]) < SAME and absf(v.x - v.y - line.rows[N * ROWS + q]) < SAME) or absf(float(k - c)) * STEP > far:
				_put(k, v)
				_soft.erase(k)
				from = mini(from, k)
				to = maxi(to, k)
		if to >= from:
			_reckon(from, to)
			sent = true
	if sent:
		_pack()


## A point's ground before any hit, with a lake's or the sea's top over it, and how deep it's dug: from the match's own ground and marks.
func _read(S: SimState, field: RenderTileField, k: int) -> Vector2:
	return _read_at(S, field, line.at(float(k) * STEP, field.R))


func _read_at(S: SimState, field: RenderTileField, d: Vector3) -> Vector2:
	reads += 1
	var g: Vector2 = field.line_ground(d)
	return _parts(g.x, g.y, WorldStore.heightDelta(S, d.x, d.y, d.z) if int(S.storeN) > 0 else 0.0)


## (the ground before any hit, how deep it's dug: under 0 where a hit lifted it): h the ground, top the water's over it (far down where it's dry), mark what the hits added. A dig under water opens nothing, and of any other only its share counts (opens).
static func _parts(h: float, top: float, mark: float) -> Vector2:
	if h < 0.0:
		top = maxf(top, 0.0)
	var was: float = maxf(h, top)
	var now: float = maxf(h + mark, top)
	return Vector2(was, was - now if now > was else (was - now) * opens())


func _put(k: int, v: Vector2) -> void:
	var q: int = k & (N - 1)
	if v.y != 0.0 and not line.dug:   # the first hit: until now the dug ground's rows were the ground's, and only the first of them was kept
		line.dug = true
		for r in range(1, ROWS):
			for i in range(N):
				line.rows[(ROWS + r) * N + i] = line.rows[r * N + i]
	line.rows[q] = v.x
	line.rows[N * ROWS + q] = v.x - v.y


func _drop(k: int) -> void:
	var q: int = k & (N - 1)
	for r in range(ROWS):
		line.rows[r * N + q] = NONE
		line.rows[(ROWS + r) * N + q] = NONE


## The rows over points a to b, which have changed: each is the lower of two places in the row before, which between them cover it.
func _reckon(a: int, b: int) -> void:
	if b < a:
		return
	reckons += 1
	const M: int = N - 1
	var w: PackedFloat32Array = line.rows
	line.rows = PackedFloat32Array()   # (one owner while it's written, or every write copies it)
	for r in range(1, ROWS):
		var reach: int = 1 << (r - 1)
		var h: int = maxi(reach >> 1, 1)
		var o: int = r * N
		var p: int = o - N
		for k in range(a - reach, b + reach + 1):
			var v: float = minf(w[p + ((k - h) & M)], w[p + ((k + h) & M)])
			w[o + (k & M)] = v if r > 1 else minf(v, w[k & M])
	if line.dug:
		for r in range(ROWS + 1, 2 * ROWS):
			var reach: int = 1 << (r - ROWS - 1)
			var h: int = maxi(reach >> 1, 1)
			var o: int = r * N
			var p: int = o - N
			for k in range(a - reach, b + reach + 1):
				var v: float = minf(w[p + ((k - h) & M)], w[p + ((k + h) & M)])
				w[o + (k & M)] = v if r > ROWS + 1 else minf(v, w[ROWS * N + (k & M)])
	line.rows = w


## The points the hits since the last look can have changed: (first, last), last < first for none. A rollback's records, taken back or put in others' places, count too.
func _hits(S: SimState, r: float) -> Vector2i:
	var n: int = int(S.storeN)
	if n == _n and int(S.storeHash) == _hash:
		return Vector2i(0, -1)
	const W: int = WorldStore.STRIDE
	var c: int = RenderLineMarks.same(S.store, _store, mini(n, _n)) if _n > 0 else 0
	var out := Vector2i(0, -1)
	for k in _late.keys():
		if int(k) >= c:   # (taken back by a rollback)
			out = _join(out, _late[k])
			_late.erase(k)
	for k in range(c, _n):
		out = _join(out, _reach(_store, k, r))
	for k in range(c, n):
		var to: Vector2i = _reach(S.store, k, r)
		var sk: int = int(S.store[k * W + WorldStore.O_SUP])
		if sk >= 0 and sk < k:
			to = _join(to, _reach(S.store, sk, r))
		if _drawn_yet.is_valid() and not at_once and to.y >= to.x and _open_of(k) < 1.0:
			_late[k] = to
		else:
			out = _join(out, to)
	_seen(S)
	return out


## The points of the hits that are drawn from this picture on (settles): the land in front opens with them, never before. Until then it stood on ground nobody saw cut: the hill beside a house dropped up to eight
## pictures before the blow's own hole and its earth were there (planet 4's first fight, 30 December). Yes or no for a hit, by what is drawn.
func _come() -> Vector2i:
	var out := Vector2i(0, -1)
	_opening.clear()
	for k in _late.keys():
		var o: float = _open_of(int(k))
		if o >= 0.0:
			if o < 1.0:
				_opening.append([int(k), _late[k].x, _late[k].y])
			out = _join(out, _late[k])
			_late.erase(k)
	return out


## How far the bowl of the store's record k is open in the picture (0 to 1); under 0: it isn't in it yet.
func _open_of(k: int) -> float:
	var o: float = float(_drawn_yet.call(k)) if _drawn_yet.is_valid() else 1.0
	return -1.0 if late_step and o < 1.0 else o


## Point k, whose ground a hit has changed to v: with a bowl that's opening it goes there as the bowl does (RL-595), from where it stands now, so a second blow in the middle never lifts it; else at once.
func _begin(k: int, v: Vector2) -> void:
	_going.erase(k)
	for e in _opening:
		if k >= e[1] and k <= e[2]:   # (of two that begin together, the one less far open)
			var o: float = _open_of(e[0])
			if not _going.has(k) or o < _going[k][3]:
				var q: int = k & (N - 1)
				_going[k] = [v, line.rows[q] - line.rows[N * ROWS + q], e[0], o, o]
	if not _going.has(k):
		_put(k, v)


## The points on their way, one picture further. Set off by the blow's record alone: neither the camera nor the fighters are asked.
func _go_on() -> bool:
	var a: int = 1 << 40
	var b: int = -(1 << 40)
	for k in _going.keys():
		var g: Array = _going[k]
		if k < line.lo or k >= line.hi or int(g[2]) >= _n:
			_going.erase(k)
			continue
		g[4] = maxf(g[4], _open_of(g[2]))
		_put(k, Vector2(g[0].x, lerpf(g[1], g[0].y, clampf((g[4] - g[3]) / maxf(1.0 - g[3], 0.001), 0.0, 1.0))))
		if g[4] >= 1.0:
			_going.erase(k)
		a = mini(a, k)
		b = maxi(b, k)
	if b < a:
		return false
	_reckon(a, b)
	return true


## Does point k lie in the reach of a hit that isn't drawn yet?
func _waits(k: int) -> bool:
	for e in _late.values():
		if k >= e.x and k <= e.y:
			return true
	return false


func _seen(S: SimState) -> void:
	if int(S.storeN) == _n and int(S.storeHash) == _hash:
		return
	_n = int(S.storeN)
	_hash = int(S.storeHash)
	_store = S.store.slice(0, _n * WorldStore.STRIDE)


static func _join(a: Vector2i, b: Vector2i) -> Vector2i:
	if b.y < b.x:
		return a
	return b if a.y < a.x else Vector2i(mini(a.x, b.x), maxi(a.y, b.y))


## Record k's points on the line: its reach as WorldStore reads it (RenderLineMarks._forget's), round its middle, or along a groove's length.
func _reach(st: PackedFloat64Array, k: int, r: float) -> Vector2i:
	var s: Array = _span(st, k)
	if s.is_empty():
		return Vector2i(0, -1)
	var a: Vector3 = s[0]
	var b: Vector3 = s[1]
	var reach: float = s[2]
	var za: float = asin(clampf(line.s.dot(a), -1.0, 1.0)) * r
	var zb: float = asin(clampf(line.s.dot(b), -1.0, 1.0)) * r
	if za * zb > 0.0 and minf(absf(za), absf(zb)) > reach:
		return Vector2i(0, -1)
	var ua: float = line.place(a, r)
	var ub: float = line.place(b, r)
	return Vector2i(floori((minf(ua, ub) - reach) / STEP), ceili((maxf(ua, ub) + reach) / STEP))


## Record k's two ends and its reach round them; empty for a crack, which adds no height.
static func _span(st: PackedFloat64Array, k: int) -> Array:
	var o: int = k * WorldStore.STRIDE
	var kd: int = int(st[o])
	var a := Vector3(st[o + 1], st[o + 2], st[o + 3])
	if kd == WorldStore.KIND_CRATER or kd == WorldStore.KIND_MERGE:
		return [a, a, WorldStore.REACH_R * float(st[o + 4]) * 1.05 + STEP]
	if kd == WorldStore.KIND_SCORCH or kd == WorldStore.KIND_HEAP:
		return [a, a, float(st[o + 4]) * 1.05 + STEP]
	if kd == WorldStore.KIND_TRENCH or kd == WorldStore.KIND_SCAR:
		return [a, Vector3(st[o + 4], st[o + 5], st[o + 6]), RenderTileField.LIP_OUT * float(st[o + 8]) * 1.05 + STEP]
	return []


## What the shader reads (tile_read.gdshaderinc tile_ramp): the camera's frame is the line's own; a held line brings its own.
func uniforms(mats: Array, pv: Vector3, r: float) -> void:
	var nd: Dictionary = numbers()
	var u: Dictionary = {"ramp_settle": 1.0 if settles else 0.0, "ramp_n": 1 + held.size(), "ramp_r": r, "ramp_u": _fold(line.place(pv, r)), "plane_tex": tex,
		"ramp_k": Vector4(float(nd.slope), float(nd.reach), float(nd.beyond), float(nd.side)), "ramp_dig": Vector4(_dig(), float(nd.digBack), float(nd.letGo), float(nd.top) if float(nd.top) > 0.0 else NONE),
		"ramp_lift": Vector2(1.0, 0.0) if lift_old else Vector2(float(nd.liftOut), float(nd.liftMost))}
	for i in range(held.size()):
		var l: Line = held[i]
		var x: float = 0.5 * float(l.lo + l.hi) * STEP
		var p: Vector3 = l.at(x, r)
		u["ramp_p%d" % (i + 1)] = p
		u["ramp_h%d" % (i + 1)] = (l.h - p * l.h.dot(p)).normalized()
		u["ramp_s%d" % (i + 1)] = l.s
		u["ramp_u%d" % (i + 1)] = _fold(x)
	for k in u:
		if _sent.get(k) != u[k]:
			_sent[k] = u[k]
			for m in mats:
				m.set_shader_parameter(k, u[k])


## The texture repeats every N points, and a place far round the planet is too long a number for the shader.
static func _fold(x: float) -> float:
	return fposmod(x, float(N) * STEP)


## tile_ramp's twin (tile_read.gdshaderinc): the height y at direction d as it's held; pv, hd, sd this frame's line at the camera. opened 0 leaves the digs on the line out of it.
func hold(y: float, d: Vector3, pv: Vector3, hd: Vector3, sd: Vector3, r: float, opened: float = 1.0) -> float:
	if line == null:
		return y
	var z: float = asin(clampf(d.dot(sd), -1.0, 1.0)) * r
	if z <= 0.0:
		return y
	var du: float = atan2(d.dot(hd), d.dot(pv)) * r
	var x: float = line.place(pv, r) + du
	var lim: float = _limit(line, x, du, z, opened)
	for l in held:
		var za: float = asin(clampf(d.dot(l.s), -1.0, 1.0)) * r
		if za <= 0.0:
			continue
		var mid: float = 0.5 * float(l.lo + l.hi) * STEP
		var xa: float = l.place(d, r)
		var la: float = _limit(l, xa, xa - mid, za, opened)
		if la < lim:
			lim = minf(lim, maxf(la, lerpf(_row(line, 0, x), _row(line, ROWS, x), opened) - float(numbers().letGo) * z))
	return minf(y, lim)


static func _row(l: Line, r: int, x: float) -> float:
	var q: float = x / STEP
	var a: int = floori(q)
	if not l.cone.is_empty() and r % ROWS > 0 and maxi(absi(a - l.mid), absi(a + 1 - l.mid)) > l.cone[r % ROWS]:   # outside the turn's pictures: from the points themselves
		return lerpf(_low(l, r, a), _low(l, r, a + 1), q - float(a))
	return lerpf(l.rows[r * N + (a & (N - 1))], l.rows[r * N + ((a + 1) & (N - 1))], q - float(a))


## Row r at point k, by going through its points.
static func _low(l: Line, r: int, k: int) -> float:
	var reach: int = 1 << (r % ROWS - 1)
	var o: int = (r / ROWS) * ROWS * N if l.dug or r < ROWS else 0
	var out: float = NONE
	for i in range(k - reach, k + reach + 1):
		out = minf(out, l.rows[o + (i & (N - 1))])
	return out


## What holds the land at direction d, for a check's log: [how far it lies in front of the line, how high the turning line lets it stand, the held lines' two (NONE: they don't), the line's ground at its foot, the lowest
## of it within the place's window]. (d as hold takes it.)
func why(d: Vector3, pv: Vector3, hd: Vector3, sd: Vector3, r: float) -> PackedFloat64Array:
	var z: float = asin(clampf(d.dot(sd), -1.0, 1.0)) * r
	var out := PackedFloat64Array([z, NONE, NONE, NONE, NONE, NONE])
	if line == null:
		return out
	var du: float = atan2(d.dot(hd), d.dot(pv)) * r
	var x: float = line.place(pv, r) + du
	out[4] = _row(line, ROWS, x)
	if z <= 0.0:
		return out
	out[1] = _limit(line, x, du, z, 1.0)
	for i in range(mini(held.size(), 2)):
		var l: Line = held[i]
		var za: float = asin(clampf(d.dot(l.s), -1.0, 1.0)) * r
		if za > 0.0:
			var xa: float = l.place(d, r)
			out[2 + i] = maxf(_limit(l, xa, xa - 0.5 * float(l.lo + l.hi) * STEP, za, 1.0), out[4] - float(numbers().letGo) * z)
	var lv: float = clampf(log(maxf(float(numbers().side) * z / STEP, 0.5)) / log(2.0) + 1.0, 0.0, float(ROWS - 1))
	if tell:
		_tell(d, x, z)
	out[5] = lerpf(_row(line, int(lv), x), _row(line, mini(int(lv) + 1, ROWS - 1), x), lv - float(int(lv)))
	return out


static func _limit(l: Line, x: float, du: float, z: float, opened: float) -> float:
	if absf(du) >= FADE.y:
		return NONE
	var nd: Dictionary = numbers()
	var lv: float = clampf(log(maxf(float(nd.side) * z / STEP, 0.5)) / log(2.0) + 1.0, 0.0, float(ROWS - 1))
	var r0: int = int(lv)
	var r1: int = mini(r0 + 1, ROWS - 1)
	var e: float = lerpf(_row(l, r0, x), _row(l, r1, x), lv - float(r0))
	var dg: float = 0.0 if not l.dug else (e - lerpf(_row(l, ROWS + r0, x), _row(l, ROWS + r1, x), lv - float(r0))) * opened
	return e + _climb(z) + float(nd.beyond) * (maxf(z - float(nd.reach), 0.0) + maxf(absf(du) - FADE.x, 0.0)) - share(dg, z) + _raised(-dg, z)


## How much of a hit's lift up on the line (a crater's rim, a trench's lip, a heap) the land z in front of it may stand up as well. The land there was raised by the same hit: a lift fades out over liftOut times its own
## height, liftMost units at most, and never sooner than a unit for a unit. (A unit for every unit out, whatever its height, pressed a rim 11 high flat 11 units in front of the line, and that edge went along with a turn.)
static func _raised(up: float, z: float) -> float:
	return maxf(up - z * up / _lift_reach(up), 0.0) if up > 0.0 else 0.0


static func _lift_reach(up: float) -> float:
	var nd: Dictionary = numbers()
	return up if lift_old else maxf(up, minf(float(nd.liftOut) * up, float(nd.liftMost)))


## How far over the line's lowest ground land may stand z in front of it: up the slope as far as the top (0: there's none).
static func _climb(z: float) -> float:
	var nd: Dictionary = numbers()
	var up: float = float(nd.slope) * minf(z, float(nd.reach))
	return minf(up, float(nd.top)) if float(nd.top) > 0.0 else up


## How steeply the opened ground climbs out of a dug place, toward the lens. It may be steeper than the ramp itself: the lens looks down into a hole more steeply than along the ground, and the steeper it climbs the less
## untouched land the opening takes down (docs/rendering/pending/near-ramp/README.md, "The opening").
static func _dig() -> float:
	return float(numbers().dig)


## How far a dig D deep on the line opens the ramp z in front of it.
## settles: the opened ground is one slope (dig) from the floor of the dug place until it meets the ramp, wherever that is. Closed again at digBack from dg / dig out, a hillside stood in the way there: a body lying in a
## trench half a body deep was three quarters hidden. It's never more than dg, and it depends on the digs and the line alone: while a trench grows, land goes down only by what the new piece asks over what's down already.
static func share(dg: float, z: float) -> float:
	var nd: Dictionary = numbers()
	if settles:
		return maxf(dg + _climb(z) - _dig() * z, 0.0) if dg > 0.0 else 0.0
	var rise: float = float(nd.slope) - _dig()
	var far: float = dg / _dig()
	return maxf(dg + rise * minf(z, far) - float(nd.digBack) * maxf(z - far, 0.0), 0.0) if dg > 0.0 else 0.0


## For a log: the line's two points beside place x, how each was read and what the match has there; and the match's marks that raise or dig the place d itself.
func _tell(d: Vector3, x: float, z: float) -> void:
	var s: String = ""
	var k0: int = floori(x / STEP)
	for k in [k0, k0 + 1]:
		var at: Vector3 = line.at(float(k) * STEP, _field.R)
		var q: int = k & (N - 1)
		var mine: Vector2 = _field.line_ground(at)
		var lvl: int = RenderTileField.LEVELS - 1   # the finest tile there
		while lvl >= 0 and not _field._layer.has(RenderTileField.key_at(at, lvl)):
			lvl -= 1
		var g = _ahead.get(k)
		var how: String = "standing line, from the match" if not _turning else ("the end line's own point, from the match" if g != null and (at - (g[0] as Vector3)).length() * _field.R < AT else ("between two others" if _kn[q] != k else "from a tile"))
		s += " | point %d (%s; tile level %d): before a hit %.1f, with them %.1f; the match: %.1f, its water %.1f, its marks %+.1f, of those bowls and rims %+.1f" % [k, how, lvl, line.rows[q], line.rows[N * ROWS + q], mine.x, maxf(mine.y, -9999.0), WorldStore.heightDelta(_S, at.x, at.y, at.z), WorldStore.bowlsAt(_S, at.x, at.y, at.z)]
	var all: float = WorldStore.heightDelta(_S, d.x, d.y, d.z)
	s += " | the place: untouched %.1f, its marks %+.1f" % [_field.line_ground(d).x, all]
	for i in range(int(_S.storeN)):
		var less: float = all - WorldStore.heightDeltaX(_S, d.x, d.y, d.z, i)
		if absf(less) > 0.5:
			var rec: Array = []
			for j in range(WorldStore.STRIDE):
				rec.append(snappedf(float(_S.store[i * WorldStore.STRIDE + j]), 0.001))
			s += " | mark %d of %d gives %+.1f: kind %d %s" % [i, int(_S.storeN), less, int(rec[0]), rec]
	print("RAMP TELL %.1f in front%s" % [z, s])
