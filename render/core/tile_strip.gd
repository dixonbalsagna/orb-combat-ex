class_name RenderTileStrip
extends RefCounted
## The fight's own ground, made ahead (docs/rendering/ground-strip.md): the tiles of every size along each ring a fight runs on, made before a body gets there and kept while the ring is the
## fight's. A body on it is never over ground that's plainer because its tile was late, or over a wider tile's copy because the trench came first.
## A ring is cut into blocks about a finest tile long. RenderTileField.fill asks for the next tile (next): the finest first, round where the bodies are and ahead of them before behind, the place
## a flight comes down before all; then the wider ones of the same blocks. It only names tiles: the field makes them as it makes any other, and never gives a kept one's place away (kept).
## Behind the data's switch (data/render/ground-strip.json), off. Nothing here reads a clock or asks whether the camera moves.

const PATH: String = "res://data/render/ground-strip.json"
const BLOCK: float = 800.0     # a finest tile's width, about
const ASKS: int = 8            # the places along a block, on both edges of the strip, that are asked for their tile: 100 units apart. A tile the ring's own line crosses, by its corner only, still has over 100 units of one edge
const BEHIND: float = 2.0      # ground behind a body counts as this many times as far
const FLIES: float = 400.0     # a body faster than this along the line is heading somewhere
const SAME: float = 8.0        # units: two rings nearer than this all the way round are one
const FINE: int = 1            # a block's finest tiles are made,
const WHOLE: int = 2           # ... all its tiles are
const TAKES: int = 4           # the blocks looked up in one call: about 0.1 ms each, and a ring that has just turned has none of its 192 (medium) yet
const RETRY: int = 30          # frames till a block whose tile couldn't be made (a view looks at its copy) is looked at again

static var on: bool = false    # the data's enabled; the page words groundstrip and nogroundstrip (main.gd)
static var _data: Dictionary = {}

var lines: Array = []          # one Line a ring
var kept: Dictionary = {}      # tile key -> how many blocks it's in: RenderTileField never gives its place away
var _t: int = 0
var _none: bool = false        # nothing anywhere to make, or none that can be now: not looked for again for RETRY frames, or till a ring comes or goes


## One ring: the frame its line is read through, and its blocks.
class Line:
	var fr: Dictionary = {}
	var n: int = 0
	var long: float = 0.0             # a block's length
	var keys: Array = []              # per block: its tiles, the finest first; empty until it's asked for
	var fine := PackedInt32Array()    # ... how many of them are of the finest size
	var got := PackedByteArray()      # ... 0, FINE or WHOLE
	var waits: Dictionary = {}        # blocks with a tile that can't be made now
	var asks := PackedVector3Array()  # where ground is needed: strip x, the way it's heading (0 either), and for a landing how far round it (0: no landing)


static func data() -> Dictionary:
	if _data.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string(PATH)) if FileAccess.file_exists(PATH) else null
		_data = d if d is Dictionary else {"enabled": false}
	return _data


static func num(k: String, dflt: float) -> float:
	return float(data().get(k, dflt))


## A sim frame's numbers, or a copy of these: S.frame turns in place.
static func numbers(fr) -> Dictionary:
	return {"px": float(fr.px), "py": float(fr.py), "pz": float(fr.pz), "tx": float(fr.tx), "ty": float(fr.ty), "tz": float(fr.tz), "x0": float(fr.x0)}


## A frame turned about strip x by `left` degrees (SimSwing._applyTurn's turn): where a ring that's still swinging comes to rest.
static func turned(field: RenderTileField, fr, x: float, left: float) -> Dictionary:
	var f: Array = field.frame_at(x, fr)
	var a: float = deg_to_rad(left)
	var t: Vector3 = (f[1] as Vector3) * cos(a) + (f[2] as Vector3) * sin(a)
	return {"px": f[0].x, "py": f[0].y, "pz": f[0].z, "tx": t.x, "ty": t.y, "tz": t.z, "x0": x}


## The rings as they are now: [[frame, places]], places as Line.asks. A ring there already keeps what it has; one that's gone lets its tiles go, as any other the views have left.
func aim(field: RenderTileField, rings: Array) -> void:
	_t += 1
	var now: Array = []
	for r in rings:
		var ln: Line = null
		for o in now:
			if _same(field, o.fr, r[0]):
				ln = o   # two fights on one ring
				ln.asks.append_array(r[1])
				break
		if ln != null:
			continue
		for o in lines:
			if not now.has(o) and _same(field, o.fr, r[0]):
				ln = o
				break
		if ln == null:
			ln = Line.new()
			ln.fr = numbers(r[0])
			ln.n = maxi(1, int(round(SimConst.W / BLOCK)))
			ln.long = SimConst.W / float(ln.n)
			ln.keys.resize(ln.n)
			ln.keys.fill(PackedInt32Array())
			ln.fine.resize(ln.n)
			ln.got.resize(ln.n)
		ln.asks = (r[1] as PackedVector3Array).duplicate()
		now.append(ln)
	for o in lines:
		if not now.has(o):
			for b in range(o.n):
				_let(o, b)
	if lines != now:
		_none = false
	lines = now
	if _t % RETRY == 0:
		_none = false
		for ln in lines:
			ln.waits.clear()


static func _same(field: RenderTileField, a, b) -> bool:
	var p: Array = field.frame_at(0.0, a)
	var q: Array = field.frame_at(0.0, b)
	return ((p[0] as Vector3).distance_to(q[0]) + (p[1] as Vector3).distance_to(q[1])) * field.R < SAME


var _left: int = 0             # blocks this call may still look up

## The next tile to make, among the blocks within `within` units of where ground is needed. -1: none is missing there, or none can be made now, or TAKES blocks were looked up and the rest wait
## for the next call. all_takes: every block it needs (the load).
func next(field: RenderTileField, within: float, all_takes: bool = false) -> int:
	if _none:
		return -1
	_left = 1000000 if all_takes else TAKES
	var k: int = _find(field, within)
	_none = k < 0 and within == INF and _left > 0
	return k


func _find(field: RenderTileField, within: float) -> int:
	for want in [FINE, WHOLE]:
		while true:
			var at: Array = _nearest(want, within)
			if at.is_empty():
				break
			var ln: Line = at[0]
			var b: int = at[1]
			if (ln.keys[b] as PackedInt32Array).is_empty():
				if _left <= 0:
					return -1
				if not _take(field, ln, b, float(at[2])):
					return -1   # no room for more, and nothing farther off to give up for it
				_left -= 1
			var all_there: bool = true
			var ks: PackedInt32Array = ln.keys[b]
			for q in range(ln.fine[b] if want == FINE else ks.size()):
				if field.whole(ks[q]):
					continue
				if field.can_make(ks[q]):
					return ks[q]
				all_there = false
			if all_there:
				ln.got[b] = want
			else:
				ln.waits[b] = true
	return -1


## The nearest block that hasn't got to `want`: [line, block, how far], or none within.
func _nearest(want: int, within: float) -> Array:
	var out: Array = []
	var best: float = within
	for ln: Line in lines:
		for p in ln.asks:
			var x: float = SimWrap.wrap(p.x)
			var b0: int = mini(int(x / ln.long), ln.n - 1)
			var into: float = x - float(b0) * ln.long
			for way in [1, -1]:
				var by: float = BEHIND if p.y != 0.0 and float(way) != p.y else 1.0
				for s in range(ln.n / 2 + 1):
					var d: float = 0.0 if s == 0 else ((ln.long - into) if way > 0 else into) + float(s - 1) * ln.long
					if p.z > 0.0:
						if d > p.z:
							break
						d *= 0.001   # a landing: before every other place
					else:
						d *= by
					if d >= best:
						break
					var b: int = posmod(b0 + way * s, ln.n)
					if ln.got[b] < want and not ln.waits.has(b):
						best = d
						out = [ln, b, d]
						break
	return out


## Block b's tiles are the strip's from here on. False when there's no room, and no block farther off to give up.
func _take(field: RenderTileField, ln: Line, b: int, far: float) -> bool:
	var room: int = field.pool - 6 * RenderTileField.LEVEL0 * RenderTileField.LEVEL0 - int(num("leave", 420.0))
	while kept.size() + 8 > room:
		if not _give_up(far + ln.long):
			return false
	var out := PackedInt32Array()
	var half: float = 0.5 * num("width", 200.0)
	for q in range(ASKS):
		for z in [-half, half]:
			var k: int = RenderTileField.key_at(field.dir_at((float(b) + (float(q) + 0.5) / float(ASKS)) * ln.long, z, ln.fr), RenderTileField.LEVELS - 1)
			if not out.has(k):
				out.append(k)
	ln.fine[b] = out.size()
	for q in range(ln.fine[b]):
		for up in range(1, RenderTileField.LEVELS - 1):   # the wider ones it's a part of. The widest of all are made by the load, and stay
			var p: int = RenderTileField.key_of(out[q] & 7, RenderTileField.LEVELS - 1 - up, ((out[q] >> 6) & 511) >> up, ((out[q] >> 15) & 511) >> up)
			if not out.has(p):
				out.append(p)
	for k in out:
		kept[k] = int(kept.get(k, 0)) + 1
	ln.keys[b] = out
	return true


## Block b's tiles are any view's again.
func _let(ln: Line, b: int) -> void:
	for k in ln.keys[b]:
		var m: int = int(kept.get(k, 0)) - 1
		if m > 0:
			kept[k] = m
		else:
			kept.erase(k)
	ln.keys[b] = PackedInt32Array()
	ln.got[b] = 0
	ln.waits.erase(b)


## The block farthest from every body is given up, if it's farther off than `far`.
func _give_up(far: float) -> bool:
	var most: float = far
	var at: Array = []
	for ln: Line in lines:
		for b in range(ln.n):
			if (ln.keys[b] as PackedInt32Array).is_empty():
				continue
			var d: float = INF
			for p in ln.asks:
				d = minf(d, absf(SimWrap.sdx(p.x, (float(b) + 0.5) * ln.long)))
			if d > most:
				most = d
				at = [ln, b]
	if at.is_empty():
		return false
	_let(at[0], at[1])
	return true


## How many of its tiles are made, and how many it's keeping a place for (for tools).
func count(field: RenderTileField) -> Array:
	var n: int = 0
	for k in kept:
		n += int(field.whole(k))
	return [n, kept.size()]
