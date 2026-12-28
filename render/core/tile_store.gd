class_name RenderTileStore
extends RefCounted
## The ground tiles' pictures on the graphics card: every tile's heights (hts) and its looks (ids), 28 by 28 points each. A card only has to take 256 layers, and 800 tiles, a layer each, are over
## that: one that takes no more would show no ground, and the engine never says so. With `eight` on, eight tiles lie side by side on a layer, four across and two down, so 2,048 tiles fit in 256
## layers, and 800 in 100 (docs/rendering/pending/ground-store/README.md). The shaders read single points and never blend between them, so the picture is the same.
##
## A tile's PLACE is its number, 0 up (RenderTileField._layer). Only two sums say where a place lies: here (layer_at, corner_at), and in tile_read.gdshaderinc (tile_at), and
## ground_store_check holds them together. Nothing else may read or write the two pictures:
##   the seven reads:  tile_read.gdshaderinc tile_h, tile_dug and tile_node (the water's depth); tile_vertex.gdshaderinc the biome and the rubble; terrain.gdshaderinc the biome twice, at a border
##   the two writes:   RenderTileField._put (a tile that's made) and _to_card (one that changed)
##
## The engine sends whole layers, so what changes in a frame is laid on a copy kept here and each changed layer is sent once, at the frame's end (send): never spread over frames, or a crater
## would open in pieces.

const PATH: String = "res://data/render/ground-store.json"
const TEX: int = 28      # RenderTileField.TEX (the check compares them)
const EACH: int = 8
const ACROSS: int = 4
const DOWN: int = 2
const MARK_A := Color(1.0, 0.0, 0.0, 1.0)   # two corners of the last layer, before any tile lies there: read back once (_proof)
const MARK_B := Color(0.0, 1.0, 1.0, 1.0)

static var eight: bool = false    # the data's enabled; the page words groundstore and nogroundstore (main.gd)
static var told: String = ""      # what the card gave back, once a program run: "right", "wrong", or "" where nothing is drawn
static var slip: int = 0          # tests only: tiles are laid this many places off (ground_store_check --slip)
static var twins: bool = false    # tests only: every store made keeps a second one beside it, a tile a layer as the game was, and both keep what they last gave the engine (sent, laid)
static var _data: Dictionary = {}

var hts: Texture2DArray
var ids: Texture2DArray
var each: int = 1                 # tiles to a layer: the shaders' tile_each
var layers: int = 0
var sends: int = 0                # layers sent, both pictures (tools)
var puts: int = 0                 # tiles laid (tools)
var twin: RenderTileStore = null
var sent: Dictionary = {}         # ... tests only: layer -> the two pictures the engine was last given for it
var laid := PackedInt32Array()    # ... and the places laid since the test last emptied it
var _hi: Array[Image] = []        # the copy kept here, a picture a layer; none with a tile a layer
var _ci: Array[Image] = []
var _due: Dictionary = {}         # layers changed since they were sent


static func data() -> Dictionary:
	if _data.is_empty():
		var t: String = FileAccess.get_file_as_string(PATH)
		var d = JSON.parse_string(t) if t != "" else null
		_data = d if d is Dictionary else {"_none": true}
	return _data


## The layer place `place` lies on, and its first point there: tile_at's twin.
static func layer_at(place: int) -> int:
	return place >> 3


static func corner_at(place: int) -> Vector2i:
	return Vector2i((place & 3) * TEX, ((place >> 2) & 1) * TEX)


func _init(places: int, as_twin: bool = false) -> void:
	each = EACH if (eight or places > RenderTileField.POOL) and not as_twin else 1   # (more places than the game had never go a layer each, whatever the switch says)
	layers = ceili(float(places) / float(each))
	var w: int = TEX * (ACROSS if each > 1 else 1)
	var h: int = TEX * (DOWN if each > 1 else 1)
	var none := PackedByteArray()
	none.resize(w * h * 4)
	var h0 := Image.create_from_data(w, h, false, Image.FORMAT_RF, none)
	var c0 := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, none)
	var h1 := Image.create_from_data(w, h, false, Image.FORMAT_RF, none)
	var c1 := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, none)
	h1.set_pixel(w - 1, h - 1, Color(1.0, 0.0, 0.0))
	c1.set_pixel(0, 0, MARK_A)
	c1.set_pixel(w - 1, h - 1, MARK_B)
	var ih: Array[Image] = []
	var ic: Array[Image] = []
	for k in range(layers):
		ih.append(h1 if k == layers - 1 else h0)
		ic.append(c1 if k == layers - 1 else c0)
		if twins:
			sent[k] = [ih[k], ic[k]]
		if each > 1:
			_hi.append(Image.create_from_data(w, h, false, Image.FORMAT_RF, ih[k].get_data()))
			_ci.append(Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, ic[k].get_data()))
	hts = Texture2DArray.new()
	hts.create_from_images(ih)
	ids = Texture2DArray.new()
	ids.create_from_images(ic)
	if as_twin:
		return
	if twins:
		twin = RenderTileStore.new(places, true)
	if told == "" and DisplayServer.get_name() != "headless":
		told = "right" if _proof(w, h) else "wrong"
	RenderingServer.frame_pre_draw.connect(send)   # (a tool that draws a pane by itself: main.render_view sends in the game)


## Does the card hold the last layer? Its marked corners are read back. A match is loading: read once a program run, never in a match.
func _proof(w: int, h: int) -> bool:
	var c: Image = ids.get_layer_data(layers - 1)
	var g: Image = hts.get_layer_data(layers - 1)   # (the engine hands heights back in 256 steps from 0 to 1: enough for a 1 and a 0)
	if c == null or g == null or c.is_empty() or g.is_empty() or c.get_width() != w or c.get_height() != h or g.get_width() != w or g.get_height() != h:
		return false
	return _near(c.get_pixel(0, 0), MARK_A) and _near(c.get_pixel(w - 1, h - 1), MARK_B) and g.get_pixel(w - 1, h - 1).r > 0.99 and g.get_pixel(0, 0).r < 0.01


static func _near(a: Color, b: Color) -> bool:
	return maxf(maxf(absf(a.r - b.r), absf(a.g - b.g)), maxf(absf(a.b - b.b), absf(a.a - b.a))) < 0.006


## A tile's two pictures, at its place. One of the two writes calls this, and nothing else does.
func put(place: int, heights: Image, looks: Image) -> void:
	puts += 1
	if twin != null:
		twin.put(place, heights, looks)
		laid.append(place)
	if each == 1:
		if twins:
			sent[place] = [heights, looks]
		hts.update_layer(heights, place)
		ids.update_layer(looks, place)
		sends += 1
		return
	var q: int = (place + slip) % (layers * each)
	var l: int = layer_at(q)
	var at: Vector2i = corner_at(q)
	var all := Rect2i(0, 0, TEX, TEX)
	_hi[l].blit_rect(heights, all, at)
	_ci[l].blit_rect(looks, all, at)
	_due[l] = true


## Every layer that changed, once. main.render_view calls it when all the panes are done, so all that a blow changed goes in the frame it's shown in.
func send() -> void:
	if _due.is_empty():
		return
	for l in _due:   # (a picture of its own for the engine: the one kept here may be laid on again before the engine has read it)
		var h := Image.create_from_data(_hi[l].get_width(), _hi[l].get_height(), false, Image.FORMAT_RF, _hi[l].get_data())
		var c := Image.create_from_data(_ci[l].get_width(), _ci[l].get_height(), false, Image.FORMAT_RGBA8, _ci[l].get_data())
		hts.update_layer(h, l)
		ids.update_layer(c, l)
		if twins:
			sent[l] = [h, c]
	sends += _due.size()
	_due.clear()


func waiting() -> int:
	return _due.size()
