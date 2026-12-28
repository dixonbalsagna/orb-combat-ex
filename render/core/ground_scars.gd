class_name RenderGroundScars
extends RefCounted
## The ground's scars where they lie on the planet (ground B step 3; docs/rendering/pending/ground-scars). On a field world World's store keeps a
## beam's scorch (KIND_SCORCH: a record per ground sample, 36 x WS apart along the beam), a slide's paving crack (KIND_CRACK: a segment) and a
## crater (KIND_CRATER) at planet points. The tile ground drew the scorch, its scar, the glow and the cracks from the strip's columns along the
## fight's line (S.scorch, S.crack, ImpactFx's heat), which a turn of the line carried over new ground and the sim laid again from the store every
## 5 to 10 ticks near the fighters (data/fight/swing.json layNear*): the marks slid with the line, then snapped back. Here they come from the
## records themselves: a beam's samples joined into runs, each run an arc of the great circle the line lay on when it fired (a beam can't fire
## while the line turns: SimSwing.ask), sent with the slide cracks and the beam craters still glowing, nearest the camera, in a small table
## (tex: a row per item, four RGBAF texels). The shader (ground_scars.gdshaderinc) reads each pixel's planet direction against them.
## Reads the sim only; never writes it.

const ARCS_MAX: int = 16
const CRACKS_MAX: int = 16
const HOT_MAX: int = 8
const ROWS: int = ARCS_MAX + CRACKS_MAX + HOT_MAX

static var on: bool = false
static var whole: bool = false   # tests only: every record read again for every view at each new one, as it was (beam_frames_check)
static var _data: Dictionary = {}
static var _last: WeakRef = null  # the store's runs as the last view asked for them (Runs): the other view of the same match takes the same

var tex: ImageTexture
var counts := Vector3i.ZERO     # the runs, cracks and hot craters in the table now
var buf := PackedFloat32Array()  # the table as sent (the checks' twin reads it)
var arcs: Array = []             # every run: [p, t, n, s_last, inten, hw, t0, t1, h0, mid]
var cracks: Array = []           # every slide crack: [a, b, inten, hw, mid]
var beam_craters: Array = []     # every beam crater: [c, r, h0, t]
var _runs: Runs = null
var _img: Image
var _s: SimState = null
var _hash: int = 0
var _n: int = -1
var _pick_dir := Vector3.ZERO
var _hot_ids: Array = []


static func data() -> Dictionary:
	if _data.is_empty():
		var s: String = FileAccess.get_file_as_string("res://data/render/ground-scars.json")
		var d = JSON.parse_string(s) if s != "" else null
		_data = d if d is Dictionary else {"_none": true}
	return _data


func _init() -> void:
	buf.resize(ROWS * 4 * 4)
	_img = Image.create_from_data(4, ROWS, false, Image.FORMAT_RGBAF, buf.to_byte_array())
	tex = ImageTexture.create_from_image(_img)


## Each frame: the runs again when the store changed (a new match, a record, a rollback), the nearest picked again when the camera has moved
## pickStep or a beam crater's glow ends or begins. Returns whether the table changed.
func update(S: SimState, cam: Vector3, now: float) -> bool:
	var changed: bool = false
	if not is_same(S, _s) or int(S.storeN) != _n or int(S.storeHash) != _hash:
		_s = S
		_n = int(S.storeN)
		_hash = int(S.storeHash)
		if _runs == null or whole or not is_same(_runs.of, S):
			var got = _last.get_ref() if _last != null and not whole else null
			_runs = got if got != null and is_same(got.of, S) else Runs.new()
			_runs.of = S
			_last = weakref(_runs)
		_runs.sync(S)
		arcs = _runs.arcs
		cracks = _runs.cracks
		beam_craters = _runs.beam_craters
		changed = true
	var hot: Array = _hot(now)
	var step: float = float(data().get("pickStep", 1000.0)) / SimField.R
	if changed or hot != _hot_ids or cam.dot(_pick_dir) < cos(step):
		_hot_ids = hot
		_pick_dir = cam
		_pack(cam, hot)
		changed = true
	return changed


## The beam craters still glowing (younger than five of ImpactFx's HEAT_TAU), as indices into beam_craters.
func _hot(now: float) -> Array:
	var out: Array = []
	for k in range(beam_craters.size()):
		if now - float(beam_craters[k][3]) < 5.0 * ImpactFx.HEAT_TAU:
			out.append(k)
	return out


## The nearest of each to the camera's ground into the table.
func _pack(cam: Vector3, hot: Array) -> void:
	buf.fill(0.0)
	var d: Dictionary = data()
	var na: Array = _nearest(arcs, 9, cam, mini(int(d.get("arcs", 12)), ARCS_MAX), 3)
	for k in range(na.size()):
		var e: Array = arcs[na[k]]
		_row(k, [e[2].x, e[2].y, e[2].z, e[5], e[0].x, e[0].y, e[0].z, e[3], e[1].x, e[1].y, e[1].z, e[4], e[6], e[7], e[8], 0.0])
	var nc: Array = _nearest(cracks, 4, cam, mini(int(d.get("cracks", 8)), CRACKS_MAX), -1)
	for k in range(nc.size()):
		var e: Array = cracks[nc[k]]
		_row(ARCS_MAX + k, [e[0].x, e[0].y, e[0].z, e[2], e[1].x, e[1].y, e[1].z, e[3], 0, 0, 0, 0, 0, 0, 0, 0])
	var hl: Array = []
	for k in hot:
		hl.append(beam_craters[k])
	var nh: Array = _nearest(hl, 0, cam, mini(int(d.get("hot", 6)), HOT_MAX), -1)
	for k in range(nh.size()):
		var e: Array = hl[nh[k]]
		_row(ARCS_MAX + CRACKS_MAX + k, [e[0].x, e[0].y, e[0].z, e[1], e[2], e[3], 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
	counts = Vector3i(na.size(), nc.size(), nh.size())
	_img.set_data(4, ROWS, false, Image.FORMAT_RGBAF, buf.to_byte_array())
	tex.update(_img)


## The indices of the `cap` items whose point (index `at`) is nearest `cam`, less half their length (index `len`, units; -1 none).
func _nearest(items: Array, at: int, cam: Vector3, cap: int, len_at: int) -> Array:
	var cand: Array = []
	for k in range(items.size()):
		var g: float = acos(clampf(cam.dot(items[k][at]), -1.0, 1.0)) * SimField.R - (0.5 * float(items[k][len_at]) if len_at >= 0 else 0.0)
		cand.append([g, k])
	cand.sort()   # by distance, then by index (an array compares its items in turn)
	var out: Array = []
	for c in cand.slice(0, cap):
		out.append(c[1])
	return out


func _row(r: int, v: Array) -> void:
	for k in range(16):
		buf[r * 16 + k] = float(v[k])


## A run as an arc of the great circle through its first and last samples: its first sample p, the heading t toward its last, the side n, the
## last's place along (units), the strongest burn and widest half width of its samples, the first and last sample's times and its glow's start
## (ImpactFx: min(1.6, 0.35 + 0.28 P), P from the burn: WorldCrater's clamp(0.35 + 0.15 P)).
static func _arc(run: Array, R: float) -> Array:
	var pts: Array = run[0]
	var p: Vector3 = pts[0]
	var last: Vector3 = pts[-1]
	var t: Vector3 = last - p * last.dot(p)
	if t.length() < 1.0e-9:
		t = p.cross(Vector3.UP if absf(p.y) < 0.9 else Vector3.RIGHT)
	t = t.normalized()
	var n: Vector3 = p.cross(t).normalized()
	var sl: float = 0.0
	for q in pts:
		sl = maxf(sl, R * atan2((q as Vector3).dot(t), (q as Vector3).dot(p)))
	var inten: float = float(run[2])
	var power: float = (inten - WorldCrater.SCORCH_INT0) / WorldCrater.SCORCH_INT_P
	var a: float = 0.5 * sl / R
	return [p, t, n, sl, inten, float(run[3]), float(run[1][0]), float(run[1][-1]), minf(1.6, 0.35 + 0.28 * power), (p * cos(a) + t * sin(a)).normalized()]


## The store's scorch, cracks and beam craters, read once for every view of a match and only the records that are new: all of it again for each view at
## each mark was most of the ground's share of a beam shot's frame late in a match (docs/rendering/beam-frames.md). After a rollback, all of it again.
class Runs:
	var of: SimState = null
	var arcs: Array = []             # every run: the finished ones in the order they ended, then the ones still open
	var cracks: Array = []
	var beam_craters: Array = []
	var read: int = 0                # records read (beam_frames_check)
	var _n: int = 0
	var _hash: int = 0
	var _was := PackedFloat64Array() # the records read, as they were
	var _open: Dictionary = {}       # owner -> the run being joined: [points, times, inten, hw, its arc or null]
	var _done: Array = []            # the finished runs' arcs


	func sync(S: SimState) -> void:
		var n: int = int(S.storeN)
		if _n > 0 and n == _n and int(S.storeHash) == _hash:
			return   # (the other view has just read it)
		_hash = int(S.storeHash)
		if n < _n or S.store.slice(0, _n * WorldStore.STRIDE) != _was:
			_n = 0
			_open = {}
			_done = []
			cracks = []
			beam_craters = []
		_read(S, _n, n)
		read += n - _n
		_n = n
		_was = S.store.slice(0, n * WorldStore.STRIDE)


	func _read(S: SimState, from: int, to: int) -> void:
		var R: float = SimField.R
		var gap: float = float(RenderGroundScars.data().get("linkGap", 1.6)) * 36.0 * SimConst.WS / R
		var secs: float = float(RenderGroundScars.data().get("linkSeconds", 1.0))
		for i in range(from, to):
			var o: int = i * WorldStore.STRIDE
			var kind: int = int(S.store[o])
			var q := Vector3(S.store[o + 1], S.store[o + 2], S.store[o + 3])
			if kind == WorldStore.KIND_SCORCH:
				var ow: int = int(S.store[o + 8])
				var t: float = float(S.store[o + 7])
				var run = _open.get(ow, null)
				if run != null and ((run[0][-1] as Vector3).distance_to(q) > gap or t - float(run[1][-1]) > secs):
					_done.append(run[4] if run[4] != null else RenderGroundScars._arc(run, R))
					run = null
				if run == null:
					run = [[], [], 0.0, 0.0, null]
					_open[ow] = run
				run[0].append(q)
				run[1].append(t)
				run[2] = maxf(run[2], float(S.store[o + 6]))
				run[3] = maxf(run[3], float(S.store[o + 4]))
				run[4] = null
			elif kind == WorldStore.KIND_CRACK:
				var b := Vector3(S.store[o + 4], S.store[o + 5], S.store[o + 6])
				cracks.append([q, b, float(S.store[o + 7]), float(S.store[o + 8]), (q + b).normalized()])
			elif kind == WorldStore.KIND_CRATER and int(S.store[o + 10]) == 1:   # a beam's (WorldCrater.dig's cause 1): ImpactFx glowed them
				beam_craters.append([q, float(S.store[o + 4]), minf(1.6, 0.6 + 0.08 * float(S.store[o + 7])), float(S.store[o + 8])])
		arcs = _done.duplicate()
		for ow in _open:
			var run: Array = _open[ow]
			if run[4] == null:
				run[4] = RenderGroundScars._arc(run, R)
			arcs.append(run[4])
