class_name RenderTileStore
extends RefCounted
## The planet's own points, kept (docs/rendering/kept-points.md; docs/rendering/still-ground-build.md, part 2). Off: data/render/still-ground.json, kept. It needs part 1's closed edges (rims).
##
## Tiles of every size used to share RenderTileField.POOL places, and ground wanted longest ago made room, to be made a second time when the fight came back. The second and third size (points 256 and 128
## apart) have a place of their own here, each of them, for the whole planet: what's made once stays for the match.
##
## On the graphics card their points lie together, a block for each of the widest tiles' places: 101 points a side, 128 apart, and two more each way for the light. Both sizes read the same points, so
## between them a place has one height. The tile isn't told where its points are: the vertex stage has it from the tile's place on the planet (tile_read.gdshaderinc, tile_kept_layer).
##
## Edges: the outermost points of two blocks that meet are the same places. put() gives them to every block that has them, over the cube's edges too, so two blocks never differ there, whichever size came last.

const FIRST: int = 1                 # the sizes kept, by level: tiles 6,400 units wide,
const LAST: int = 2                  # ... and 3,200
const SPAN: int = 100                # a block's steps to a side: RenderTileField.CELLS << LAST
const RIM: int = 2                   # points past its edge each way
const SIDE: int = SPAN + 1 + 2 * RIM
const NAMED: int = 32768             # a layer's number from here on names a block and a tile's place in it (named(), tile_place)

static var on: bool = false
static var no_share: bool = false    # tests only: a block's edge isn't given to the blocks beside it (tile_store_check --no-share must fail)
static var no_ends: bool = false     # tests only: ... or only as far as the tile itself reaches, as the first cut did (--no-ends must fail)

var heights: Texture2DArray          # a layer a block: the ground's height, as it is
var kinds: Texture2DArray            # ... and the four bytes the 800 places have beside it (RenderTileField.ids)
var puts: int = 0                    # tiles laid in, and blocks sent to the card (the checks)
var sent: int = 0
var _h: Array[Image] = []            # the same on the processor
var _c: Array[Image] = []
var _due: Dictionary = {}            # blocks the card doesn't have as they are
var _others: Dictionary = {}         # block << 2 | side -> for each point of that side, the other blocks' points at the same place
static var _every: Image             # every second point of a tile drawn twice as wide: the mask the second size is laid in by


func _init() -> void:
	var l0: int = RenderTileField.LEVEL0
	var eh := Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RF)
	var ec := Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RGBA8)
	for b in range(6 * l0 * l0):
		_h.append(eh.duplicate())
		_c.append(ec.duplicate())
	heights = Texture2DArray.new()
	heights.create_from_images(_h)
	kinds = Texture2DArray.new()
	kinds.create_from_images(_c)
	if _every == null:
		var t: int = RenderTileField.TEX * 2
		_every = Image.create_empty(t, t, false, Image.FORMAT_RGBA8)
		for y in range(0, t, 2):
			for x in range(0, t, 2):
				_every.set_pixel(x, y, Color.WHITE)


## How many tiles have a place here, and tile k's among them, or -1: RenderTileField has them after its POOL.
static func tiles() -> int:
	var l0: int = RenderTileField.LEVEL0
	return 6 * l0 * l0 * (4 + 16)


static func place_of(k: int) -> int:
	var L: int = (k >> 3) & 7
	if L < FIRST or L > LAST:
		return -1
	var n: int = RenderTileField.level_n(L)
	var first: int = 0 if L == FIRST else 24 * RenderTileField.LEVEL0 * RenderTileField.LEVEL0
	return first + ((k & 7) * n + ((k >> 15) & 511)) * n + ((k >> 6) & 511)


static func block_of(k: int) -> int:
	var L: int = (k >> 3) & 7
	var l0: int = RenderTileField.LEVEL0
	return ((k & 7) * l0 + (((k >> 15) & 511) >> L)) * l0 + (((k >> 6) & 511) >> L)


## Tile k's points in its block: [the point its layer's first one is, how many steps lie between two of them].
static func spot_of(k: int) -> Array:
	var L: int = (k >> 3) & 7
	var by: int = 1 << (LAST - L)
	var m: int = (1 << L) - 1
	return [Vector2i((((k >> 6) & 511) & m), (((k >> 15) & 511) & m)) * RenderTileField.CELLS * by + Vector2i(RIM - by, RIM - by), by]


## tile_kept_layer's twin: the number the vertex stage calls tile k's points by.
static func named(k: int) -> int:
	var L: int = (k >> 3) & 7
	var by: int = 1 << (LAST - L)
	var m: int = (1 << L) - 1
	return NAMED | ((by - 1) << 14) | (((((k >> 15) & 511) & m) * by) << 12) | (((((k >> 6) & 511) & m) * by) << 10) | block_of(k)


## tile_place's twin: point a of what `name` calls (0 to 27 each way), in its block.
static func place(a: Vector2i, name: int) -> Vector2i:
	return Vector2i((name >> 10) & 3, (name >> 12) & 3) * RenderTileField.CELLS + Vector2i(RIM, RIM) + (a - Vector2i.ONE) * (1 + ((name >> 14) & 1))


## Tile k's two pictures (RenderTileField._pictures) into its block.
func put(k: int, hi: Image, ci: Image) -> void:
	puts += 1
	var b: int = block_of(k)
	var sp: Array = spot_of(k)
	var at: Vector2i = sp[0]
	var T: int = RenderTileField.TEX
	if int(sp[1]) == 1:
		_h[b].blit_rect(hi, Rect2i(0, 0, T, T), at)
		_c[b].blit_rect(ci, Rect2i(0, 0, T, T), at)
	else:
		var h2: Image = hi.duplicate()
		var c2: Image = ci.duplicate()
		h2.resize(T * 2, T * 2, Image.INTERPOLATE_NEAREST)
		c2.resize(T * 2, T * 2, Image.INTERPOLATE_NEAREST)
		_h[b].blit_rect_mask(h2, _every, Rect2i(0, 0, T * 2 - 1, T * 2 - 1), at)
		_c[b].blit_rect_mask(c2, _every, Rect2i(0, 0, T * 2 - 1, T * 2 - 1), at)
	_due[b] = true
	if no_share:
		return
	var by: int = sp[1]
	var from: Vector2i = at - Vector2i(RIM - by, RIM - by)   # its own first point, in steps from the block's
	var to: Vector2i = from + Vector2i.ONE * RenderTileField.CELLS * by
	for s in range(4):
		if [from.x > 0, from.y > 0, to.x < SPAN, to.y < SPAN][s]:
			continue
		var beside: Array = _side(b, s)
		# (and the step past its two ends: its rim lies on the block's edge there, over what a tile beside it may have been given from another block)
		var more: int = 0 if no_ends else by
		for t in range(maxi((from.y if s & 1 == 0 else from.x) - more, 0), mini((to.y if s & 1 == 0 else to.x) + more, SPAN) + 1, by):
			var p := Vector2i([0, t, SPAN, t][s] + RIM, [t, 0, t, SPAN][s] + RIM)
			for o in beside[t]:
				_h[o.z].blit_rect(_h[b], Rect2i(p, Vector2i.ONE), Vector2i(o.x, o.y))
				_c[o.z].blit_rect(_c[b], Rect2i(p, Vector2i.ONE), Vector2i(o.x, o.y))
				_due[o.z] = true


## Side s of block b (0 low a, 1 low b, 2 high a, 3 high b), point by point: the other blocks' own points there, each [x, y, block].
func _side(b: int, s: int) -> Array:
	var id: int = b << 2 | s
	if _others.has(id):
		return _others[id]
	var l0: int = RenderTileField.LEVEL0
	var full: int = l0 * SPAN
	var bi: int = b % l0
	var bj: int = b / l0 % l0
	var out: Array = []
	for t in range(SPAN + 1):
		var here: Array[Vector3i] = []
		for nm in RenderTileRims.names(b / (l0 * l0), full, bi * SPAN + int([0, t, SPAN, t][s]), bj * SPAN + int([t, 0, t, SPAN][s])):
			var pa: int = nm[1]
			var pb: int = nm[2]
			for i in ([pa / SPAN, pa / SPAN - 1] if pa % SPAN == 0 else [pa / SPAN]):
				for j in ([pb / SPAN, pb / SPAN - 1] if pb % SPAN == 0 else [pb / SPAN]):
					if i < 0 or j < 0 or i >= l0 or j >= l0:
						continue
					var o: int = (int(nm[0]) * l0 + j) * l0 + i
					if o != b:
						here.append(Vector3i(pa - i * SPAN + RIM, pb - j * SPAN + RIM, o))
		out.append(here)
	_others[id] = out
	return out


## What changed since, to the graphics card: once a picture, before anything's drawn from it (RenderTileGround).
func send() -> void:
	for b in _due:
		heights.update_layer(_h[b], b)
		kinds.update_layer(_c[b], b)
		sent += 1
	_due.clear()


## The height the vertex stage reads at point (x, y) of tile k's layer, and the four bytes beside it.
func height(k: int, x: int, y: int) -> float:
	var p: Vector2i = place(Vector2i(x, y), named(k))
	return _h[block_of(k)].get_pixelv(p).r


func bytes(k: int, x: int, y: int) -> int:
	var p: Vector2i = place(Vector2i(x, y), named(k))
	var c: Color = _c[block_of(k)].get_pixelv(p)
	return c.r8 | (c.g8 << 8) | (c.b8 << 16) | (c.a8 << 24)
