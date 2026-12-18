class_name RenderGroundMarks
extends RefCounted
## Ground B, G0 (docs/rendering/ground-b-plan.md): the store's marks near the camera as a float table the tile ground's pixels read
## (ground_marks.gdshaderinc, gm_tex). Read only: World's records are never written, so replays, rollback and two PCs agree. A row per mark,
## W texels (RGBA, 32-bit float):
##   0: a crater's planet direction and radius; a crack's first end and its half width
##   1: a crater's depth, rim and energy; a crack's second end; .w: its made clock (when the render first saw it, by the clock the bowls open
##      by: RenderTileGround._clock)
##   2: its kind (WorldStore.KIND_*), the ground's palette id at its centre (RenderTileField.palette_at, as the tiles draw it), its cause, and a
##      crater's special or a crack's intensity
##   3: its seed (24 bits of a hash of the record's own numbers, so a record made again after a rollback is the same mark), its repeat count,
##      its index in the store, 0
## Craters, merged marks (read as craters) and cracks; a record another supersedes is left out. The nearest `cap` to the camera's ground point
## are kept, a mark under a body before any by distance alone (as the bowls), chosen again when a record arrives and every
## RenderLook.TILE_BOWL_FRAMES frames. A store that shortens (a rollback) starts the list again; a mark keeps its made clock by its seed.

const W: int = 4

var cap: int = 64
var tex: ImageTexture
var n: int = 0                     # the rows in use
var rows := PackedFloat32Array()   # W x 4 floats a row, cap rows: what the table holds
var _img: Image
var _seen: int = 0                 # the store's records read
var _due: int = 0
var _fresh: bool = true            # the list is starting: what it reads now is open already (as the bowls)
var _list: Array = []              # [store index, seed, palette] of the marks read so far (not superseded when read)
var _made: Dictionary = {}         # seed -> made clock, kept through a rollback


func _init(n_cap: int) -> void:
	cap = maxi(n_cap, 1)
	rows.resize(W * 4 * cap)
	rows.fill(0.0)
	_img = Image.create_from_data(W, cap, false, Image.FORMAT_RGBAF, rows.to_byte_array())
	tex = ImageTexture.create_from_image(_img)


## The seed of record k: a hash of its kind and its first nine numbers, each to a millionth (24 bits, exact in a float). Only what the record
## holds goes in, never its index, so the same blow gives the same seed in any order a rollback re-makes it.
static func seed_of(store: PackedFloat64Array, k: int) -> int:
	var o: int = k * WorldStore.STRIDE
	var h: int = 0x6d65726d
	for f in range(10):
		var v: int = int(round(store[o + f] * 1.0e6))
		h = ((h ^ (v & 0xffffffff)) * 0x01000193) & 0xffffffff
		h = ((h ^ ((v >> 32) & 0xffffffff)) * 0x01000193) & 0xffffffff
	h ^= h >> 15
	return h & 0xffffff


## A mark's planet direction: a crater's centre, a crack's middle.
static func dir_of(store: PackedFloat64Array, k: int) -> Vector3:
	var o: int = k * WorldStore.STRIDE
	var a := Vector3(store[o + 1], store[o + 2], store[o + 3])
	if int(store[o]) == WorldStore.KIND_CRACK:
		return (a + Vector3(store[o + 4], store[o + 5], store[o + 6])).normalized()
	return a


## Whether record kind `kind` goes in the table.
static func wanted(kind: int) -> bool:
	return kind == WorldStore.KIND_CRATER or kind == WorldStore.KIND_MERGE or kind == WorldStore.KIND_CRACK


## One frame: read what is new in the store, choose again when due, and write the table. clock: the render's clock (the bowls'); pv: the
## camera's ground point; feet: where the bodies stand (planet directions); under: Callable(q, r) -> bool, a mark under a body opens at once
## (RenderTileGround._under_feet); field: for the palette at a mark's centre. True when the table changed.
func update(S: SimState, clock: float, pv: Vector3, feet: Array, under: Callable, field: RenderTileField) -> bool:
	var fresh: bool = false
	if int(S.storeN) < _seen:
		_list.clear()
		_seen = 0
		_fresh = true
	while _seen < int(S.storeN):
		var k: int = _seen
		var o: int = k * WorldStore.STRIDE
		var kind: int = int(S.store[o])
		if wanted(kind):
			var sd: int = seed_of(S.store, k)
			if not _made.has(sd):
				var r: float = float(S.store[o + 4]) if kind != WorldStore.KIND_CRACK else float(S.store[o + 8])
				var t: float = float(S.store[o + 8]) if kind != WorldStore.KIND_CRACK else float(S.store[o + 9])
				_made[sd] = clock - RenderLook.TILE_BOWL_OPEN - 1.0 if (_fresh or under.call(dir_of(S.store, k), r)) else clock - maxf(float(S.T) - t, 0.0)
			_list.append([k, sd, field.palette_at(dir_of(S.store, k)) if field != null else 0])
			fresh = true
		_seen += 1
	_fresh = false
	_due -= 1
	if not fresh and _due > 0:
		return false
	_due = RenderLook.TILE_BOWL_FRAMES
	var near: Array = []
	var R: float = field.R if field != null else 1.0
	for i in range(_list.size()):
		var k: int = int(_list[i][0])
		if WorldStore.superseded(S, k):
			continue
		var q: Vector3 = dir_of(S.store, k)
		var dd: float = pv.distance_squared_to(q)
		var o: int = k * WorldStore.STRIDE
		var reach: float = float(S.store[o + 4]) * 2.0 if int(S.store[o]) != WorldStore.KIND_CRACK else float(S.store[o + 8]) * 2.0
		for fd in feet:
			if (fd as Vector3).distance_to(q) * R < reach + RenderLook.BOWL_FEET_REACH:
				dd -= 16.0   # before every mark by distance alone (a squared chord is under 4)
				break
		near.append([dd, i])
	near.sort()
	n = mini(near.size(), cap)
	rows.fill(0.0)
	for j in range(n):
		var e: Array = _list[int(near[j][1])]
		_row(S.store, j, int(e[0]), int(e[1]), int(e[2]))
	_img.set_data(W, cap, false, Image.FORMAT_RGBAF, rows.to_byte_array())
	tex.update(_img)
	return true


func _row(store: PackedFloat64Array, j: int, k: int, sd: int, pal: int) -> void:
	var o: int = k * WorldStore.STRIDE
	var b: int = j * W * 4
	var kind: int = int(store[o])
	var made: float = float(_made.get(sd, 0.0))
	if kind == WorldStore.KIND_CRACK:
		_put(b, [store[o + 1], store[o + 2], store[o + 3], store[o + 8], store[o + 4], store[o + 5], store[o + 6], made, kind, pal, 0.0, store[o + 7], sd, 0.0, k, 0.0])
	else:
		_put(b, [store[o + 1], store[o + 2], store[o + 3], store[o + 4], store[o + 5], store[o + 6], store[o + 7], made, kind, pal, store[o + 10], store[o + 9], sd, store[o + WorldStore.O_REP], k, 0.0])


func _put(b: int, v: Array) -> void:
	for i in range(16):
		rows[b + i] = float(v[i])
