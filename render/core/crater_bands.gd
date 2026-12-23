class_name RenderCraterBands
extends RefCounted
## Crater bands (docs/rendering/pending/crater-bands; Art's docs/art/crater-wall-bands.md, from Orb's playtest of 19 Dec, items 11 and 14):
## dug ground drawn as the ground's layers. Any ground more than dugMin units below its old surface (a crater's bowl, a trench, a groove) is
## its layers and nothing else: topsoil (or paving), subsoil, both following the old surface, then rock, level by height, its two tones
## alternating every rockStep units; heaped more than dugMin over it, flat loose earth. No pattern, paving, lane dashes, cracks or rock lines
## on it, so nothing is stretched down a wall and road markings stop at its edge. Rendering's data (data/render/crater-bands.json), drawn by
## the tile ground's shader (crater_bands.gdshaderinc) only with the data's switch or the page word cbands. This builds what it reads: a row
## per palette column (RenderBiomeLook, COUNT of them), five texels, 32-bit floats, the palette's own numbers (as biome_tone reads them):
##   0 to 3: topsoil, subsoil, rock A, rock B
##   4: the two bands' depths (Art's thin soil for mountains), 0, 0

const PATH: String = "res://data/render/crater-bands.json"
const W: int = 5

static var on: bool = false   # the data's enabled; --cbands, ?cbands=1 on a local page; --nocbands
static var _data: Dictionary = {}
static var _tex: ImageTexture = null


## The data, read once (an empty Dictionary when the file is missing or broken: the switch then draws nothing).
static func data() -> Dictionary:
	if _data.is_empty():
		var t: String = FileAccess.get_file_as_string(PATH)
		var d = JSON.parse_string(t) if t != "" else null
		_data = d if d is Dictionary else {}
	return _data


## A palette column's four tones (linear light) by Art's table: a city's or a village's ground is paved; a biome not in the table takes its
## stored alias's, else plains'.
static func tones_of(id: int) -> Array:
	var tb: Dictionary = data().get("tones", {})
	var name: String = RenderBiomeLook.name_of(id)
	var key: String = "paved" if name == "city" or name == "village" else name
	if not tb.has(key):
		key = str(RenderBiomeLook.ALIAS.get(name, ""))
	if not tb.has(key):
		key = "plains"
	var out: Array = []
	for hx in tb.get(key, ["#4e7c36", "#6b5338", "#7e7a6e", "#5a574e"]):
		out.append(Color(String(hx)))
	return out


## A palette column's two band depths: Art's thin soil for the biomes listed under thin, else the bands.
static func bands_of(id: int) -> Vector2:
	var d: Dictionary = data()
	var b: Array = d.get("bands", [24.0, 90.0])
	var th: Dictionary = d.get("thin", {})
	if (th.get("biomes", []) as Array).has(RenderBiomeLook.name_of(id)):
		b = th.get("bands", b)
	return Vector2(float(b[0]), float(b[1]))


## The table the shader reads (made once).
static func texture() -> ImageTexture:
	if _tex == null:
		var rows := PackedFloat32Array()
		rows.resize(W * RenderBiomeLook.COUNT * 4)
		for k in range(RenderBiomeLook.COUNT):
			var t: Array = tones_of(k)
			for j in range(4):
				var c: Color = t[j]
				var o: int = (k * W + j) * 4
				rows[o] = c.r
				rows[o + 1] = c.g
				rows[o + 2] = c.b
				rows[o + 3] = 1.0
			var b: Vector2 = bands_of(k)
			rows[(k * W + 4) * 4] = b.x
			rows[(k * W + 4) * 4 + 1] = b.y
		var img := Image.create_from_data(W, RenderBiomeLook.COUNT, false, Image.FORMAT_RGBAF, rows.to_byte_array())
		_tex = ImageTexture.create_from_image(img)
	return _tex


## Which layer a point is: 0 topsoil, 1 subsoil, 2 rock A, 3 rock B; -1 not dug (the ground as it is). dug: units below the old surface;
## h: height over the sea; edge: the jitter of the point's planet cell, units (the shader's cb_jit). The shader's rule, for the checks.
static func band_at(id: int, dug: float, h: float, edge: float = 0.0) -> int:
	var d: Dictionary = data()
	if dug <= float(d.get("dugMin", 8.0)):
		return -1
	var b: Vector2 = bands_of(id)
	if dug < b.x + edge:
		return 0
	if dug < b.y + edge:
		return 1
	return 2 + (int(floor((h + edge) / float(d.get("rockStep", 60.0)))) & 1)


## The shader's uniforms, by name.
static func uniforms() -> Dictionary:
	var d: Dictionary = data()
	var lt: Dictionary = d.get("light", {})
	var jt: Dictionary = d.get("jitter", {})
	var lit: Color = Color(String(lt.get("lit", "#fff4dc")))
	var shade: Color = Color(String(lt.get("shade", "#0d0f18")))
	var ml: float = float(d.get("minL", 20.0))
	return {
		"cb_on": (2 if RenderSlideHeap.on else 1) if on and not d.is_empty() else 0,
		"cb_tex": texture(),
		"cb_k": Vector4(float(d.get("dugMin", 8.0)), float(d.get("rockStep", 60.0)), float(jt.get("cell", 72.0)), float(jt.get("step", 6.0))),
		"cb_lit": Vector4(lit.r, lit.g, lit.b, float(lt.get("litMix", 0.15))),
		"cb_shade": Vector4(shade.r, shade.g, shade.b, float(lt.get("shadeMix", 0.3))),
		"cb_floor": Vector2(float(d.get("floorMix", 0.2)), pow((ml + 16.0) / 116.0, 3.0)),
	}
