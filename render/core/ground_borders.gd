class_name RenderGroundBorders
extends RefCounted
## Where two kinds of ground meet on the tile ground (docs/rendering/sand-triangles.md; docs/rendering/pending/shore-sand): two numbers from Rendering's data (data/render/ground-borders.json),
## handed to every material that draws the tiles (RenderTileGround._make_tiles). The rule itself is the shader's (render/shaders/ground_borders.gdshaderinc and the lines of terrain.gdshaderinc that use it).
##   shore: how far under the sea's level the sand carries on, units; 0: off, and the sea floor's colour runs up the beach as far as a tile's points are apart
##   edge: 0 a border's band is counted in the tile's points; 1 it's as wide on every tile as on the finest; 2 that, and it runs across between the points

const PATH: String = "res://data/render/ground-borders.json"
const SHORE_MOST: float = 240.0   # from there down the ground takes the open sea's one colour whatever kind it is (terrain.gdshaderinc sea_base, WorldWater.RESERVOIR_BASE)
const EDGE_MOST: int = 2

static var shore: float = 0.0
static var edge: int = 0
static var _data: Dictionary = {}


## The data, read once (an empty Dictionary when the file is missing or broken: both are then off).
static func data() -> Dictionary:
	if _data.is_empty():
		var t: String = FileAccess.get_file_as_string(PATH) if FileAccess.file_exists(PATH) else ""
		var d = JSON.parse_string(t) if t != "" else null
		_data = d if d is Dictionary else {}
	return _data


## The data's numbers, or for one run the command's: --shore=75, --kindedge=2 (0 turns either off, whatever the data says).
static func choose(args: Dictionary) -> void:
	shore = clampf(float(args.get("shore", data().get("shore", 0.0))), 0.0, SHORE_MOST)
	edge = clampi(int(args.get("kindedge", data().get("edge", 0))), 0, EDGE_MOST)


## The shader's uniforms, by name.
static func uniforms() -> Dictionary:
	return {"shore": shore, "kind_edge": edge}
