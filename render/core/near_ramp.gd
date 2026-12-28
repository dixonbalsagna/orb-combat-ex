class_name RenderNearRamp
extends RefCounted
## The near ground held down by place (docs/rendering/near-ramp.md; STILL GROUND). Between the fight's line and the lens, land may not stand over a ramp: it starts at the line's own ground, before any hit dug it, and climbs
## toward the lens's side at one fixed slope. The sight line it replaces (RenderTileGround._profile, tile_fore) ran from this frame's lens, so the ground in front changed shape whenever the camera moved. Nothing about the
## lens is in the ramp. The camera's side of it: the lens looks down on the line steeper than the ramp climbs, wherever land stands to it (Camera's near-ground).
##   the ramp at u along the line and z in front of it  =  the lowest the line's ground lies within side * z either way  +  slope * z (+ beyond * z past reach)  -  the dig's share
##   the dig's share: D is how far the lowest dug ground within side * z lies under the lowest undug there. It opens the ground in front by D at the line, and on at the slope dig, so the view goes down to the floor;
##   from D / dig out it closes again at digBack. (D isn't the deepest dig within side * z: a crater's floor is level, so on a slope it's cut far deeper uphill, and that depth taken off the lowest ground downhill
##   opened land the floor never reaches: 213 units too low, 554 and more in front of a crater 50 deep.)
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

static var on: bool = false
static var _data: Dictionary = {}

var line: Line = null
var held: Array = []          # [Line], the newest first
var tex: ImageTexture = null  # the rows of the line, then of the held ones: the material's plane_tex while the ramp is on, so it takes no texture unit of its own
var dug: bool = false         # a hit has dug the line somewhere here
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
var _soft: Dictionary = {}    # points a turn read from the tiles, still to be read from the match: {point: its ground there, NAN not yet read}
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
		lo = 0
		hi = 0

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


## This frame's line: the camera's place on it (pv), its heading and its side toward the lens; half: half the picture's width at the line, units; turn: the match is turning the planet.
func update(S: SimState, field: RenderTileField, pv: Vector3, hd: Vector3, sd: Vector3, half: float, turn: bool) -> void:
	var t0: int = Time.get_ticks_usec()
	var r: float = field.R
	if line == null or _S != S:
		_S = S
		line = Line.new()
		held.clear()
		_soft.clear()
		_turning = false
		_n = 0
		_hash = 0
		_store = PackedFloat64Array()
		_lay(pv, hd, sd, 0.0)
	var off: float = (sd - line.s).length()
	if off > 0.35 or line.p.dot(pv) < 0.5:   # another line altogether (a cut), or one the camera has left
		held.clear()
		_soft.clear()
		_turning = false
		line.empty()
		_lay(pv, hd, sd, 0.0)
	elif off > AXIS_TOL:
		if not _turning:
			_hold()
			_turning = true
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
	line.raw = line.rows.to_byte_array()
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
		line.raw = line.rows.to_byte_array()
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


## While the planet turns every point lies over new ground each frame: every other one is read from the tiles, as the sight line's were, out to where the picture and the widest window end. What the tiles don't have finest
## yet is a little off; it's put right once the turn has ended (_read_still).
func _read_turn(S: SimState, field: RenderTileField, c: int, half: float) -> void:
	var nd: Dictionary = numbers()
	var m: int = mini(KEEP, ceili((half + float(nd.side) * float(nd.reach)) / STEP / 2.0) * 2)
	c = c & ~1
	line.empty()
	_pend = Vector2i.ZERO
	line.lo = c - m
	line.hi = c + m + 1
	_soft.clear()
	var n: int = m + 1
	var at := PackedFloat64Array()
	var hs := PackedFloat32Array()
	var ds := PackedFloat32Array()
	var tops := PackedFloat32Array()
	at.resize(n * 3)
	hs.resize(n)
	ds.resize(n)
	tops.resize(n)
	var digs: bool = field.grooves > 0
	for i in range(n):
		var d: Vector3 = line.at(float(line.lo + 2 * i) * STEP, field.R)
		at[i * 3] = d.x
		at[i * 3 + 1] = d.y
		at[i * 3 + 2] = d.z
		hs[i] = field.height_at(d)
		ds[i] = field.dug_there() if digs else 0.0
		tops[i] = field.top_there(d) if hs[i] >= 0.0 else 0.0
	var bw: PackedFloat64Array = WorldStore.bowlsAtBatch(S, at)
	dug = false
	for i in range(n):
		var q: Vector2 = _parts(hs[i] + ds[i], tops[i], float(bw[i]) - ds[i])
		_put(line.lo + 2 * i, q)
		if i > 0:
			_put(line.lo + 2 * i - 1, Vector2(0.5 * (line.rows[(line.lo + 2 * i - 2) & (N - 1)] + q.x), 0.5 * (line.rows[(line.lo + 2 * i - 2) & (N - 1)] - line.rows[N * ROWS + ((line.lo + 2 * i - 2) & (N - 1))] + q.y)))
	for k in range(line.lo, line.hi):
		_soft[k] = NAN
	_seen(S)
	_reckon(line.lo, line.hi - 1)
	_pack()


## A line that stands: the points that come into reach as the camera goes along it, those a new hit dug, and a turn's points read again from the match's own ground.
func _read_still(S: SimState, field: RenderTileField, c: int, half: float) -> void:
	var lo: int = c - KEEP
	var hi: int = c + KEEP + 1
	var sent: bool = false
	if line.hi <= line.lo or line.lo >= hi or line.hi <= lo:
		line.empty()
		dug = false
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
	reads += 1
	var d: Vector3 = line.at(float(k) * STEP, field.R)
	var g: Vector2 = field.line_ground(d)
	return _parts(g.x, g.y, WorldStore.heightDelta(S, d.x, d.y, d.z) if int(S.storeN) > 0 else 0.0)


## (the ramp's foot, the dig's depth): h the ground before any hit, top the water's over it (far down where it's dry), mark what the hits added. A heap or a lip lifts the foot; a dig under water opens nothing.
static func _parts(h: float, top: float, mark: float) -> Vector2:
	if h < 0.0:
		top = maxf(top, 0.0)
	var was: float = maxf(h, top)
	var now: float = maxf(h + mark, top)
	return Vector2(maxf(was, now), maxf(was - now, 0.0))


func _put(k: int, v: Vector2) -> void:
	var q: int = k & (N - 1)
	if v.y > 0.0 and not dug:   # the first dig: until now the dug ground's rows were the ground's, and only the first of them was kept
		dug = true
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
	if dug:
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
	var o: int = k * WorldStore.STRIDE
	var kd: int = int(st[o])
	var reach: float
	var a := Vector3(st[o + 1], st[o + 2], st[o + 3])
	var b: Vector3 = a
	if kd == WorldStore.KIND_CRATER or kd == WorldStore.KIND_MERGE:
		reach = WorldStore.REACH_R * float(st[o + 4])
	elif kd == WorldStore.KIND_SCORCH or kd == WorldStore.KIND_HEAP:
		reach = float(st[o + 4])
	elif kd == WorldStore.KIND_TRENCH or kd == WorldStore.KIND_SCAR:
		reach = RenderTileField.LIP_OUT * float(st[o + 8])
		b = Vector3(st[o + 4], st[o + 5], st[o + 6])
	else:
		return Vector2i(0, -1)   # a crack adds no height
	reach = reach * 1.05 + STEP
	var za: float = asin(clampf(line.s.dot(a), -1.0, 1.0)) * r
	var zb: float = asin(clampf(line.s.dot(b), -1.0, 1.0)) * r
	if za * zb > 0.0 and minf(absf(za), absf(zb)) > reach:
		return Vector2i(0, -1)
	var ua: float = line.place(a, r)
	var ub: float = line.place(b, r)
	return Vector2i(floori((minf(ua, ub) - reach) / STEP), ceili((maxf(ua, ub) + reach) / STEP))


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
	var dg: float = maxf(e - lerpf(_row(l, ROWS + r0, x), _row(l, ROWS + r1, x), lv - float(r0)), 0.0) * opened
	return e + float(nd.slope) * minf(z, float(nd.reach)) + float(nd.beyond) * (maxf(z - float(nd.reach), 0.0) + maxf(absf(du) - FADE.x, 0.0)) - share(dg, z)


## How far a dig D deep on the line opens the ramp z in front of it.
static func share(dg: float, z: float) -> float:
	var nd: Dictionary = numbers()
	var rise: float = float(nd.slope) - float(nd.dig)
	var far: float = dg / float(nd.dig)
	return maxf(dg + rise * minf(z, far) - float(nd.digBack) * maxf(z - far, 0.0), 0.0) if dg > 0.0 else 0.0
