class_name RenderTownPaint
extends RefCounted
## The streets, kerbs and pavement of every town the match's first line doesn't run through: what render/shaders/town_paint.gdshaderinc reads, made once a match from World's table
## (WorldTownStreets.table; docs/world/pending/town-streets/CONTRACT.md) and sent whole. Which towns reach a tile goes by the tile's place and the town's own circle alone, so nothing of it ever
## changes in a match: no paint comes or goes with the camera, the course or the damage. On with World's switch (data/biomes/town-streets.json, the town_streets trial row) and the streets laid on
## the planet (streets_laid). Colours and road widths are Art's (data/art/city-ground.json), the kerb's line and the narrowest road Rendering's (data/render/streets.json). Reads the sim, writes nothing.

const WIDE: int = 256        # the texture's width in texels (tp_texel)
const FINEST: int = 8        # tiles this many to one of the widest have the finest lists (TP_FINEST): a town's circle is far wider than they are
const LOOKS: Array = ["pale", "brick", "garden"]   # World's style 0, 1, 2
const ROUND: float = 0.88    # a tile's farthest point from its middle, in its widths: a corner (0.71 on a flat square, 0.82 where the face is most bent) and the point its edge may slide out by
const UNDER: float = 1.45    # ... and the farthest any tile within it may reach

var n: int = 0                       # towns in the table; 0: nothing is painted
var at := Vector4i.ZERO              # texels: the first town, band entry, list, tile's number
var floats := PackedFloat32Array()   # what the texture holds
var tex: ImageTexture = null
var lists: int = 0                   # different lists (for the check)
var made_us: int = 0
var _held := PackedFloat32Array()    # as it's made: the lists, one after another,
var _known: Dictionary = {}          # ... a list's towns -> its number (its first texel and 1),
var _tiles := PackedFloat32Array()   # ... and each tile's number


## tab: World's table. l0: the widest tiles to a face's edge (RenderTileField.LEVEL0). r: the planet's radius, units.
static func make(tab: PackedFloat32Array, l0: int, r: float) -> RenderTownPaint:
	var out := RenderTownPaint.new()
	if tab.size() < WorldTownStreets.HEADER or int(tab[0]) != 1 or int(tab[1]) == 0:
		return out
	var t0: int = Time.get_ticks_usec()
	out.n = int(tab[1])
	out.floats = tab.duplicate()
	while out.floats.size() % 4 != 0:
		out.floats.append(0.0)
	out.at = Vector4i(int(tab[5]) / 4, int(tab[6]) / 4, out.floats.size() / 4, 0)
	var mids := PackedVector3Array()
	var reach := PackedFloat32Array()
	for t in range(out.n):
		var o: int = int(tab[5]) + t * WorldTownStreets.TOWN
		mids.append(Vector3(tab[o], tab[o + 1], tab[o + 2]))
		reach.append(tab[o + 3])
	out._tiles.resize(2 * l0 * l0 * (4 * FINEST * FINEST - 1))
	var every := PackedInt32Array(range(out.n))
	for f in range(6):
		for j in range(l0):
			for i in range(l0):
				out._tile(f, 1, i, j, every, l0, r, mids, reach)
	out.lists = out._known.size()
	out.floats.append_array(out._held)
	out.at.w = out.floats.size() / 4
	out.floats.append_array(out._tiles)
	while out.floats.size() % (4 * WIDE) != 0:
		out.floats.append(0.0)
	out.tex = ImageTexture.create_from_image(Image.create_from_data(WIDE, out.floats.size() / (4 * WIDE), false, Image.FORMAT_RGBAF, out.floats.to_byte_array()))
	out.made_us = Time.get_ticks_usec() - t0
	return out


## A tile's number in tiles: the wider sizes' tiles come first (tp_list_of).
static func tile_at(l0: int, f: int, q: int, i: int, j: int) -> int:
	return 2 * l0 * l0 * (q * q - 1) + (f * l0 * q + j) * l0 * q + i


## Tile (i, j) of a face at q to one of the widest, and those within it. may: the towns that can reach any of them.
func _tile(f: int, q: int, i: int, j: int, may: PackedInt32Array, l0: int, r: float, mids: PackedVector3Array, reach: PackedFloat32Array) -> void:
	var c: Vector3 = RenderTileGround._center(f, l0 * q, i, j)
	var w: float = 0.5 * PI * r / float(l0 * q)
	var on: Array = []
	var under := PackedInt32Array()
	for t in may:
		var d: float = c.angle_to(mids[t]) * r - reach[t]
		if d < w * UNDER:
			under.append(t)
			if d < w * ROUND:
				on.append(t)
	if not on.is_empty():
		var k: int = tile_at(l0, f, q, i, j)
		if not _known.has(on):
			_known[on] = _held.size() / 4 + 1
			_held.append(float(on.size()))
			for t in on:
				_held.append(float(t))
			while _held.size() % 4 != 0:
				_held.append(0.0)
		_tiles[k] = float(_known[on])
	if q < FINEST and not under.is_empty():
		for b in range(2):
			for a in range(2):
				_tile(f, q * 2, i * 2 + a, j * 2 + b, under, l0, r, mids, reach)


## The looks, by World's style: Art's tones and half a road's width, Rendering's kerb line. {} without Art's table.
static func looks() -> Dictionary:
	var j = JSON.parse_string(FileAccess.get_file_as_string("res://data/art/city-ground.json"))
	if not j is Dictionary:
		return {}
	var d: Dictionary = RenderLanes.data()
	var out: Dictionary = {"look": [], "walk": [], "joint": [], "road": [], "kerb": [], "line": []}
	for nm in LOOKS:
		var lk: Dictionary = j.looks[nm]
		out.look.append(Vector4(0.5 * float(lk.road_width), float(d.get("kerbLine", 22.0)), 0.0, 0.0))
		out.walk.append(Color(str(lk.paving)))
		for c in ["joint", "road", "kerb", "line"]:
			out[c].append(Color(str(lk[c])))
	return out


## A street's edges in a band for a town ex units wider, and its road, as the shader has them: [top, bottom, middle, half the road, the kerb line's width]. st: tp_street's row, look: tp_look's.
static func street(st: Vector4, k: int, ex: float, look: Vector4, least: float) -> PackedFloat32Array:
	var free: float = st.w + 0.5 * ex
	var half: float = maxf(minf(look.x, free - look.y), least)
	return PackedFloat32Array([st.x + (0.5 - k) * ex, st.y - (0.5 + k) * ex, st.z - k * ex, half, clampf(free - half, 0.0, look.y)])


## Sent once, with the match's table. tab's header: the three streets' edges; no wall stands nearer a street's middle than its half less WorldTownStreets.ROADSIDE.
func send(mat: ShaderMaterial, tab: PackedFloat32Array, r: float) -> void:
	var lk: Dictionary = looks() if n > 0 else {}
	if lk.is_empty():
		mat.set_shader_parameter("tp_n", 0)
		return
	var sts: Array = []
	for k in range(3):
		var top: float = tab[8 + 2 * k]
		var bottom: float = tab[9 + 2 * k]
		sts.append(Vector4(top, bottom, 0.5 * (top + bottom), 0.5 * (top - bottom) - WorldTownStreets.ROADSIDE))
	mat.set_shader_parameter("tp_tex", tex)
	mat.set_shader_parameter("tp_at", at)
	mat.set_shader_parameter("tp_r", r)
	mat.set_shader_parameter("tp_street", sts)
	mat.set_shader_parameter("tp_first", Vector2(tab[8], tab[13]))
	mat.set_shader_parameter("tp_least", 0.5 * float(RenderLanes.data().get("roadLeast", 95.0)))
	for c in lk:
		mat.set_shader_parameter("tp_" + c, lk[c])
	mat.set_shader_parameter("tp_n", n)
