class_name RenderNearRamp
extends RefCounted
## The near ground held down by place (docs/rendering/near-ramp.md; STILL GROUND). Between the fight's line and the lens, land may not stand over a ramp: it starts at the line's own ground, before any hit dug it, and climbs
## toward the lens's side at one fixed slope. The sight line it replaces (RenderTileGround._profile, tile_fore) ran from this frame's lens, so the ground in front changed shape whenever the camera moved. Nothing about the
## lens is in the ramp. The camera's side of it: the lens looks down on the line steeper than the ramp climbs, wherever land stands to it (Camera's near-ground).
##   the ramp at u along the line and z in front of it  =  the lowest the line's ground lies within side * z either way  +  slope * z (+ beyond * z past reach)  -  the dig's share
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
const AHEAD: int = 10         # points of the turn's end line read a frame from the match's ground, and places looked over for them in each of the two rounds
const LOOK: int = 24
const AT: float = 0.25        # units: a point read this near to where it now is stands as read
const NEAR := Vector2(16.0, 80.0)   # ... up to x it puts the tiles right in full, and nothing from y on

static var on: bool = false
static var no_ahead: bool = false   # tests only: a turn reads its points from the tiles alone, as at first (near_ramp_check --no-ahead must fail its turn)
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
var _S: SimState = null
var _turning: bool = false
var _rest: int = 0
var _n: int = 0
var _hash: int = 0
var _store := PackedFloat64Array()
var _soft: Dictionary = {}    # points a turn left as the tiles have them, still to be read from the match: {point: its ground there, NAN not yet read}
var _ahead: Dictionary = {}   # points of a turn's end line, read from the match before the line gets there: {point: [where it was read, its ground]}
var _seen_k := PackedInt32Array([0, 0])   # the point looked over last: of those the picture will show, of all the ramp reaches to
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

	static var _bare := PackedFloat32Array()

	func _init() -> void:
		empty()

	func empty() -> void:
		if _bare.is_empty():
			_bare.resize(N * ROWS * 2)
			_bare.fill(NONE)
		rows = _bare.duplicate()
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


## data/render/sight-line.json's ramp: its numbers.
static func numbers() -> Dictionary:
	if _data.is_empty():
		var d = RenderTileGround.sight_data().get("ramp")
		_data = d if d is Dictionary else {"on": false, "slope": 0.22, "reach": 3000.0, "beyond": 1.0, "side": 0.43, "dig": 0.13, "digBack": 0.5, "letGo": 1.0}
	return _data


## Is the ramp on, by the data and the page's words? Only together with the camera's near ground (data/camera/swing.json pieces.nearGround): the ramp takes no notice of where the lens stands, so alone it can leave the
## lens inside the land it draws. Refused, it says so once. The word nearrampalone is for measuring the ground alone, never for play.
static func wanted(args: Dictionary) -> bool:
	if args.has("nonearramp") or not (numbers().get("on", false) == true or args.has("nearramp") or args.has("nearrampalone")):
		return false
	if CamPlaces.piece("nearGround") or args.has("nearrampalone"):
		return true
	if not _told:
		_told = true
		print("near ramp: stays off, because the camera's near ground is off (data/camera/swing.json pieces.nearGround); they go on together")
	return false


## This frame's line: the camera's place on it (pv), its heading and its side toward the lens; half: half the picture's width at the line, units; turn: the match is turning the planet.
func update(S: SimState, field: RenderTileField, pv: Vector3, hd: Vector3, sd: Vector3, half: float, turn: bool) -> void:
	var t0: int = Time.get_ticks_usec()
	var r: float = field.R
	if line == null or _S != S:
		_S = S
		line = Line.new()
		held.clear()
		_soft.clear()
		_ahead.clear()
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
		_lay(pv, hd, sd, 0.0)
	elif off > AXIS_TOL:
		if not _turning:
			_hold()
			_turning = true
			_ahead.clear()
			_seen_k = PackedInt32Array([0, 0])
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
		_read_turn(S, field, c, half)
	else:
		_read_still(S, field, c, half)
	for i in range(held.size() - 1, -1, -1):   # out of every picture
		var l: Line = held[i]
		if acos(clampf(l.at(0.5 * float(l.lo + l.hi) * STEP, r).dot(pv), -1.0, 1.0)) * r > FADE.y + 4.0 * maxf(half, 900.0):
			_spare.append(l)
			held.remove_at(i)
			_stale = true
	if _stale:
		_send()
	usec = Time.get_ticks_usec() - t0


func _pack() -> void:
	line.raw = line.bytes()
	_stale = true


func _send() -> void:
	_stale = false
	var b: PackedByteArray = line.raw.duplicate()
	for i in range(mini(held.size(), HELD)):
		b.append_array(held[i].raw)
	b.resize(N * ROWS * 2 * 4 * (1 + HELD))
	if _img == null:
		_img = Image.create_from_data(N, ROWS * 2 * (1 + HELD), false, Image.FORMAT_RF, b)
		tex = ImageTexture.create_from_image(_img)
	else:
		_img.set_data(N, ROWS * 2 * (1 + HELD), false, Image.FORMAT_RF, b)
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


## While the planet turns every point lies over new ground each frame, too many to read from the match: every other one is read from the tiles, as the sight line's were, out to where the picture and the widest window end.
## Beside the fight those are still coarse, by 120 units on a hillside. So the points of the line it will end on are read from the match meanwhile (_look_ahead), and as the turning line comes near such a point, it takes
## the match's ground there and the tiles' only for the step between the two places. Which of the two a point has goes by its distance from the place read, never by time.
func _read_turn(S: SimState, field: RenderTileField, c: int, half: float) -> void:
	var nd: Dictionary = numbers()
	var r: float = field.R
	var m: int = mini(KEEP, ceili((half + float(nd.side) * float(nd.reach)) / STEP / 2.0) * 2)
	c = c & ~1
	line.empty()
	_pend = Vector2i.ZERO
	line.lo = c - m
	line.hi = c + m + 1
	_soft.clear()
	_forget_hits(S, r)
	if not no_ahead and S.frame != null:
		_look_ahead(S, field, half, m)
	var n: int = m + 1
	var vs := PackedVector2Array()
	vs.resize(n)
	var ask := PackedVector3Array()
	var who := PackedInt32Array()
	var share_ := PackedFloat32Array()   # 0: the point where it is; more: the place read for it, and how much that puts right
	for i in range(n):
		var k: int = line.lo + 2 * i
		var d: Vector3 = line.at(float(k) * STEP, r)
		var g = _ahead.get(k)
		var off: float = 1.0e9 if g == null else (d - (g[0] as Vector3)).length() * r
		if off < AT:
			vs[i] = g[1]
			continue
		_soft[k] = NAN
		ask.append(d)
		who.append(i)
		share_.append(0.0)
		if off < NEAR.y:
			ask.append(g[0])
			who.append(i)
			share_.append(clampf((NEAR.y - off) / (NEAR.y - NEAR.x), 0.0, 1.0))
	var got: PackedVector2Array = _tiles(S, field, ask)
	for a in range(ask.size()):
		var i: int = who[a]
		vs[i] = got[a] if share_[a] == 0.0 else vs[i] + share_[a] * ((_ahead[line.lo + 2 * i][1] as Vector2) - got[a])
	for i in range(n):
		_put(line.lo + 2 * i, vs[i])
		if i == 0:
			continue
		var k: int = line.lo + 2 * i - 1
		var v: Vector2 = 0.5 * (vs[i - 1] + vs[i])
		var g = _ahead.get(k)
		var off: float = 1.0e9 if g == null else (line.at(float(k) * STEP, r) - (g[0] as Vector3)).length() * r
		if off < AT:
			v = g[1]
		else:
			_soft[k] = NAN
			if off < NEAR.y and _ahead.has(k - 1) and _ahead.has(k + 1):
				v += clampf((NEAR.y - off) / (NEAR.y - NEAR.x), 0.0, 1.0) * ((g[1] as Vector2) - 0.5 * ((_ahead[k - 1][1] as Vector2) + (_ahead[k + 1][1] as Vector2)))
		_put(k, v)
	_seen(S)
	_reckon(line.lo, line.hi - 1)
	_pack()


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


## The end line's points, read from the match a few a frame in two rounds: those the picture will show, then all the ramp reaches to. A point is read if it hasn't been, or if the end has moved from where it was read:
## the further off the more there is still to turn.
func _look_ahead(S: SimState, field: RenderTileField, half: float, m: int) -> void:
	var e: Array = _foresee(S, field.R)
	var q: Vector3 = e[0]
	var h: Vector3 = e[1]
	var mid: int = roundi(float(e[2]) / STEP)
	var stray: float = clampf(2.0 * rad_to_deg((h.cross(q) - line.s).length()), AT, 8.0)
	var near: int = ceili(half / STEP) + 2
	var left: int = _round_of(S, field, 0, mid - near, mid + near, AHEAD - 2, e, stray) + 2
	_round_of(S, field, 1, mid - m, mid + m, left, e, stray)


## ... one round's share, from the point after the last it looked over: how many of its reads are left.
func _round_of(S: SimState, field: RenderTileField, i: int, lo: int, hi: int, left: int, e: Array, stray: float) -> int:
	for n in range(LOOK):
		if left <= 0:
			break
		var k: int = _seen_k[i] + 1
		if k < lo or k > hi:
			k = lo
		_seen_k[i] = k
		var a: float = (float(k) * STEP - float(e[2])) / field.R
		var d: Vector3 = (e[0] as Vector3) * cos(a) + (e[1] as Vector3) * sin(a)
		var g = _ahead.get(k)
		if g != null and (d - (g[0] as Vector3)).length() * field.R <= stray:
			continue
		_ahead[k] = [d, _read_at(S, field, d)]
		left -= 1
	return left


## A hit during a turn: what was read ahead within its reach is read again.
func _forget_hits(S: SimState, r: float) -> void:
	var n: int = int(S.storeN)
	if _ahead.is_empty() or (n == _n and int(S.storeHash) == _hash):
		return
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


## A line that stands: the points that come into reach as the camera goes along it, those a new hit dug, and a turn's points read again from the match's own ground.
func _read_still(S: SimState, field: RenderTileField, c: int, half: float) -> void:
	var lo: int = c - KEEP
	var hi: int = c + KEEP + 1
	var sent: bool = false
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
	var touched: Vector2i = _hits(S, field.R)
	if touched.y >= touched.x:
		for k in range(maxi(touched.x, line.lo), mini(touched.y, line.hi - 1) + 1):
			_put(k, _read(S, field, k))
			_soft.erase(k)
		_reckon(maxi(touched.x, line.lo), mini(touched.y, line.hi - 1))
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


## (the ground before any hit, how deep it's dug: under 0 where a hit lifted it): h the ground, top the water's over it (far down where it's dry), mark what the hits added. A dig under water opens nothing.
static func _parts(h: float, top: float, mark: float) -> Vector2:
	if h < 0.0:
		top = maxf(top, 0.0)
	var was: float = maxf(h, top)
	var now: float = maxf(h + mark, top)
	return Vector2(was, was - now)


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
	for k in range(c, _n):
		out = _join(out, _reach(_store, k, r))
	for k in range(c, n):
		out = _join(out, _reach(S.store, k, r))
		var sk: int = int(S.store[k * W + WorldStore.O_SUP])
		if sk >= 0 and sk < k:
			out = _join(out, _reach(S.store, sk, r))
	_seen(S)
	return out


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
	var u: Dictionary = {"ramp_n": 1 + held.size(), "ramp_r": r, "ramp_u": _fold(line.place(pv, r)), "plane_tex": tex,
		"ramp_k": Vector4(float(nd.slope), float(nd.reach), float(nd.beyond), float(nd.side)), "ramp_dig": Vector3(float(nd.dig), float(nd.digBack), float(nd.letGo))}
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
	return lerpf(l.rows[r * N + (a & (N - 1))], l.rows[r * N + ((a + 1) & (N - 1))], q - float(a))


static func _limit(l: Line, x: float, du: float, z: float, opened: float) -> float:
	if absf(du) >= FADE.y:
		return NONE
	var nd: Dictionary = numbers()
	var lv: float = clampf(log(maxf(float(nd.side) * z / STEP, 0.5)) / log(2.0) + 1.0, 0.0, float(ROWS - 1))
	var r0: int = int(lv)
	var r1: int = mini(r0 + 1, ROWS - 1)
	var e: float = lerpf(_row(l, r0, x), _row(l, r1, x), lv - float(r0))
	var dg: float = 0.0 if not l.dug else (e - lerpf(_row(l, ROWS + r0, x), _row(l, ROWS + r1, x), lv - float(r0))) * opened
	return e + float(nd.slope) * minf(z, float(nd.reach)) + float(nd.beyond) * (maxf(z - float(nd.reach), 0.0) + maxf(absf(du) - FADE.x, 0.0)) - share(dg, z) + maxf(-dg - z, 0.0)


## How far a dig D deep on the line opens the ramp z in front of it.
static func share(dg: float, z: float) -> float:
	var nd: Dictionary = numbers()
	var rise: float = float(nd.slope) - float(nd.dig)
	var far: float = dg / float(nd.dig)
	return maxf(dg + rise * minf(z, far) - float(nd.digBack) * maxf(z - far, 0.0), 0.0) if dg > 0.0 else 0.0
