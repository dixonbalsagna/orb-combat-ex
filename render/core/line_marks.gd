class_name RenderLineMarks
extends RefCounted
## The planet's marks along the fight's line, kept by column, for the foreground rule's sight line (RenderTileGround._profile).
## The sight line is read again whenever the camera moves 8 units or zooms, which in a brawl is most frames, and each read asked World's store
## about 64 points, each of them every mark in a 1,024 unit box: on ground a brawl has cratered, several milliseconds a frame (docs/perf/runs/e3e708949/pile-on-feel).
## The marks stand still while the camera moves, so a column's are read once and kept, and a new mark forgets only the columns it can reach.
## Between two columns the marks are taken as straight. Read only: nothing here writes the sim, and the store's own read (WorldStore.bowlsAt) gives every number:
## the bowls, and nothing else. The tiles carry every other mark, the grooves too (RenderTileField._field_node); while this added the grooves again (marksLessCarried), the ground in front
## of a trench was held down by the trench's depth twice, and dropped under a sliding body.
## A line that is turning (a swing) is never kept: each read is the store's, as before.

const STEP: float = 2.0                  # a column's width, units: a groove a brawl cuts is some tens of units wide
const AXIS_TOL: float = 1.0e-5           # a line is the same one while its axis is within this of the kept one's (a tenth of a unit on the ground at medium)
const LOG: int = 64                      # new marks remembered for the panes (touched); a pane that last looked before them reads again

var reads: int = 0                       # columns read from the store (the checks)
var asks: int = 0                        # ... and points asked of it straight, past the room (the checks)
var room: int = 0                        # columns this reading may still fill
var seq: int = 0                         # counts the changes of the line's ground: a pane keeps the last it saw

var _m := PackedFloat64Array()           # the marks by column round the line, NAN where not read
var _nc: int = 0
var _r: float = 1.0
var _axis := Vector3.ZERO
var _next := Vector3.ZERO                # a new line's axis at its first read: kept from its second
var _a := PackedFloat64Array([1.0, 0.0, 0.0])   # the line's frame at column 0: the point, the heading, the axis
var _b := PackedFloat64Array([0.0, 1.0, 0.0])
var _c := PackedFloat64Array([0.0, 0.0, 1.0])
var _n: int = 0                          # the store as last seen: its records, its hash, the records' own numbers (a rollback puts others in their place)
var _hash: int = 0
var _store := PackedFloat64Array()
var _recs: int = -1
var _log: Array = []                     # [seq, middle, half width] of each change along the line, units


## Where on the kept line the direction pv lies (hd the heading there), units; NAN while the line isn't kept: ask the store.
func place(S, pv: Vector3, hd: Vector3) -> float:
	sync(S)
	var ax: Vector3 = pv.cross(hd)
	if _nc != int(round(float(SimConst.PLANET_NC) * SimConst.COL / STEP)) or (ax - _axis).length() > AXIS_TOL:
		if (ax - _next).length() > AXIS_TOL:
			_next = ax
			return NAN
		_lay(pv, ax)
	_next = Vector3.ZERO
	return atan2(_dot(_b, pv.x, pv.y, pv.z), _dot(_a, pv.x, pv.y, pv.z)) * _r


## The marks at `x` units along the kept line, d its direction: from the columns either side, or from the store itself once this reading has filled its share of columns (room).
func marks_at(S, x: float, d: Vector3) -> float:
	var u: float = x / STEP
	var k: int = int(floor(u))
	var q0: int = posmod(k, _nc)
	var q1: int = posmod(k + 1, _nc)
	if room <= 0 and (is_nan(_m[q0]) or is_nan(_m[q1])):
		asks += 1
		return WorldStore.bowlsAt(S, d.x, d.y, d.z)
	return lerpf(_col(S, q0), _col(S, q1), u - float(k))


## Did the line's ground change within `half` of `mid` since the change `since`?
func touched(since: int, mid: float, half: float) -> bool:
	if since == seq:
		return false
	if _log.is_empty() or int(_log[0][0]) > since + 1:
		return true
	for e in _log:
		if int(e[0]) > since and absf(_turn(float(e[1]) - mid)) <= half + float(e[2]):
			return true
	return false


## The store's new records: each forgets the columns it can reach. After a rollback (the network's two players), the records taken back do too, and those in
## their place. The planet's own records changed: every column.
func sync(S) -> void:
	var n: int = int(S.storeN)
	var recs: int = S.fieldRecs.size()
	if n == _n and int(S.storeHash) == _hash and recs == _recs:
		return
	if recs != _recs:
		_forget_all()
	else:
		var c: int = same(S.store, _store, mini(n, _n))
		for k in range(c, _n):
			_drop(_store, k)
		for k in range(c, n):
			_drop(S.store, k)
	_n = n
	_hash = int(S.storeHash)
	_recs = recs
	_store = S.store.slice(0, n * WorldStore.STRIDE)


## How many of the first m records are still the ones last seen (`was`): all of them, but after a rollback. (RenderTileField's re-bakes ask it too.)
static func same(store: PackedFloat64Array, was: PackedFloat64Array, m: int) -> int:
	const W: int = WorldStore.STRIDE
	if store.slice(0, m * W) == was.slice(0, m * W):
		return m
	var lo: int = 0
	var hi: int = m - 1
	while lo < hi:
		var mid: int = (lo + hi + 1) / 2
		if store.slice(lo * W, mid * W) == was.slice(lo * W, mid * W):
			lo = mid
		else:
			hi = mid - 1
	return lo


## Record k came or went: the columns it can reach, and those of the one it supersedes (read again without it, not read with it).
func _drop(store: PackedFloat64Array, k: int) -> void:
	_forget(store, k * WorldStore.STRIDE)
	var sk: int = int(store[k * WorldStore.STRIDE + WorldStore.O_SUP])
	if sk >= 0 and sk < k:
		_forget(store, sk * WorldStore.STRIDE)


func _lay(pv: Vector3, ax: Vector3) -> void:
	_axis = ax
	_nc = int(round(float(SimConst.PLANET_NC) * SimConst.COL / STEP))
	_r = float(_nc) * STEP / TAU
	_m.resize(_nc)
	_c = _unit(ax.x, ax.y, ax.z)
	var d: float = _dot(_c, pv.x, pv.y, pv.z)
	_a = _unit(pv.x - _c[0] * d, pv.y - _c[1] * d, pv.z - _c[2] * d)
	_b = PackedFloat64Array([_c[1] * _a[2] - _c[2] * _a[1], _c[2] * _a[0] - _c[0] * _a[2], _c[0] * _a[1] - _c[1] * _a[0]])
	_forget_all()


func _forget_all() -> void:
	_m.fill(NAN)
	seq += 1
	_log = [[seq, 0.0, INF]]


func _col(S, q: int) -> float:
	var v: float = _m[q]
	if is_nan(v):
		var an: float = float(q) * STEP / _r
		var co: float = cos(an)
		var si: float = sin(an)
		v = WorldStore.bowlsAt(S, _a[0] * co + _b[0] * si, _a[1] * co + _b[1] * si, _a[2] * co + _b[2] * si)
		_m[q] = v
		reads += 1
		room -= 1
	return v


## Forget the columns the record at o can change: its reach as WorldStore._scan tests it, along the line from its point (a groove: its segment), if it comes near the line at all.
func _forget(store: PackedFloat64Array, o: int) -> void:
	if _nc == 0:
		return
	var kd: int = int(store[o])
	var reach: float = 0.0
	var seg: bool = false
	if kd == WorldStore.KIND_CRATER or kd == WorldStore.KIND_MERGE:
		reach = WorldStore.REACH_R * float(store[o + 4])
	elif kd == WorldStore.KIND_SCORCH or kd == WorldStore.KIND_HEAP:
		reach = float(store[o + 4])
	elif kd == WorldStore.KIND_TRENCH or kd == WorldStore.KIND_SCAR:
		reach = RenderTileField.LIP_OUT * float(store[o + 8])
		seg = true
	else:
		return   # a crack adds no height
	var px: float = store[o + 1]
	var py: float = store[o + 2]
	var pz: float = store[o + 3]
	var x0: float = atan2(_dot(_b, px, py, pz), _dot(_a, px, py, pz)) * _r
	var z0: float = asin(clampf(_dot(_c, px, py, pz), -1.0, 1.0)) * _r
	var run: float = 0.0
	if seg:
		px = store[o + 4]
		py = store[o + 5]
		pz = store[o + 6]
		run = _turn(atan2(_dot(_b, px, py, pz), _dot(_a, px, py, pz)) * _r - x0)
		var z1: float = asin(clampf(_dot(_c, px, py, pz), -1.0, 1.0)) * _r
		z0 = 0.0 if z0 * z1 <= 0.0 else minf(absf(z0), absf(z1))
	if reach + absf(run) > _r * 0.25:
		_forget_all()   # too long to read as straight along the line
		return
	var pad: float = reach * 1.05 + STEP   # a chord is shorter than its arc (under 1.05 times, this far round)
	if absf(z0) > pad:
		return
	var mid: float = x0 + run * 0.5
	var half: float = absf(run) * 0.5 + pad
	for k in range(int(floor((mid - half) / STEP)), int(ceil((mid + half) / STEP)) + 1):
		_m[posmod(k, _nc)] = NAN
	seq += 1
	_log.append([seq, mid, half])
	if _log.size() > LOG:
		_log.pop_front()


## An along-line difference the short way round.
func _turn(d: float) -> float:
	var w: float = float(_nc) * STEP
	return d - round(d / w) * w


static func _dot(v: PackedFloat64Array, x: float, y: float, z: float) -> float:
	return v[0] * x + v[1] * y + v[2] * z


static func _unit(x: float, y: float, z: float) -> PackedFloat64Array:
	var q: float = sqrt(x * x + y * y + z * z)
	return PackedFloat64Array([x / q, y / q, z / q])
