class_name RenderGroundDepth
extends RefCounted
## Ground B, G2a (docs/rendering/ground-b-plan.md): depth on healthy ground, Art's cues 1 and 2 (docs/art/ground-depth.md), from Rendering's
## data (data/render/ground-depth.json). The tile ground's pixels draw it (ground_depth.gdshaderinc) only with RenderLook.GROUND_DEPTH or the
## page word gdepth. This builds what they read: a row per palette column (RenderBiomeLook, COUNT of them), four texels, 32-bit floats:
##   0: the cell's depth in units, its width over its depth, 1 (the column has a pattern; 0: none), 1 when its patches go by row
##   1 to 3: a patch's colour over the base (linear light, per channel), and the share of cells up to and including it (cumulative)
##   4: the base itself (linear light): a patch is never drawn brighter than its own colour or the ground's lit tone there
##   5: each patch's L* over the base at patchMix (patches 1 to 3), for the neighbour rule
## and the numbers the shader takes as uniforms (uniforms()).

const PATH: String = "res://data/render/ground-depth.json"
const W: int = 7   # texels a row; the seventh: G2b's strata flag for the palette column

static var on: bool = RenderLook.GROUND_DEPTH   # --gdepth, ?gdepth=1 on a local page
static var on_b: bool = false   # G2b, Art's cues 3 and 5 (data g2b.enabled; --gdepthb, ?gdepthb=1); only while G2a draws
static var dbg: int = 0   # a developer's look (--gdepthdbg=1: each corner's jitter as grey); never in Orb's builds
static var _data: Dictionary = {}
static var _tex: ImageTexture = null


## The data, read once (an empty Dictionary when the file is missing or broken: the switch then draws nothing).
static func data() -> Dictionary:
	if _data.is_empty():
		var t: String = FileAccess.get_file_as_string(PATH)
		var d = JSON.parse_string(t) if t != "" else null
		_data = d if d is Dictionary else {}
	return _data


## L* (CIE) of a linear colour.
static func lstar(c: Color) -> float:
	var y: float = 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
	return 116.0 * pow(y, 1.0 / 3.0) - 16.0 if y > 0.008856 else 903.3 * y


## A colour's linear light.
static func lin(hex: String) -> Color:
	return Color(hex).srgb_to_linear()


## The table, made once.
static func texture() -> ImageTexture:
	if _tex != null:
		return _tex
	var d: Dictionary = data()
	var rows := PackedFloat32Array()
	rows.resize(W * 4 * RenderBiomeLook.COUNT)
	rows.fill(0.0)
	var by: Dictionary = d.get("byPalette", {})
	var bio: Dictionary = d.get("biomes", {})
	for k in range(RenderBiomeLook.COUNT):
		var nm: String = RenderBiomeLook.name_of(k)
		var b = bio.get(str(by.get(nm, "")), null)
		if not (b is Dictionary):
			continue
		var o: int = k * W * 4
		rows[o] = float(b.get("cellUnits", 0.0))
		rows[o + 1] = float(b.get("xFactor", 1.0))
		rows[o + 2] = 1.0
		rows[o + 3] = 1.0 if bool(b.get("byRow", false)) else 0.0
		var base: Color = lin(str(b.get("base", "#808080")))
		rows[o + 16] = base.r
		rows[o + 17] = base.g
		rows[o + 18] = base.b
		var share: float = 0.0
		var ps: Array = b.get("patches", [])
		var mixk: float = float(d.get("patchMix", 1.0))
		var lb: float = lstar(base)
		var dl: Array = [0.0, 0.0, 0.0]
		for p in range(3):
			if p < ps.size():
				dl[p] = lstar(base.lerp(lin(str(ps[p][0])), mixk)) - lb
		var fit: float = 1.0
		if bool(b.get("byRow", false)):   # by row: the base, then each patch, row after row; neighbouring rows keep within neighbourMaxL
			var worst: float = maxf(absf(dl[0]), maxf(absf(dl[1]), absf(float(dl[0]) - float(dl[1]))))
			if worst > float(d.get("neighbourMaxL", 1.0e9)):
				fit = float(d.get("neighbourMaxL", 1.0e9)) / worst
		for p in range(3):
			var q: int = o + (p + 1) * 4
			if p < ps.size():
				var pc: Color = lin(str(ps[p][0]))
				share += float(ps[p][1])
				rows[q] = pc.r / maxf(base.r, 1.0e-4)
				rows[q + 1] = pc.g / maxf(base.g, 1.0e-4)
				rows[q + 2] = pc.b / maxf(base.b, 1.0e-4)
			else:
				rows[q] = 1.0
				rows[q + 1] = 1.0
				rows[q + 2] = 1.0
			rows[q + 3] = share
			rows[o + 20 + p] = float(dl[p]) * fit
		rows[o + 23] = fit
		rows[o + 24] = 1.0 if str(by.get(nm, "")) in d.get("g2b", {}).get("strata", {}).get("families", []) else 0.0
	var img := Image.create_from_data(W, RenderBiomeLook.COUNT, false, Image.FORMAT_RGBAF, rows.to_byte_array())
	_tex = ImageTexture.create_from_image(img)
	return _tex


## The shader's uniforms, by name.
static func uniforms() -> Dictionary:
	var d: Dictionary = data()
	var sl: Dictionary = d.get("slope", {})
	var lv: Array = sl.get("light", [-0.5, 0.8, 0.3])
	var b: Dictionary = d.get("g2b", {})
	var at: Array = b.get("hazeAt", [1.0e9, 1.0e9, 1.0e9, 1.0e9])
	var hm: Array = b.get("hazeMix", [0.0, 0.0, 0.0, 0.0, 0.0])
	var st: Dictionary = b.get("strata", {})
	return {
		"gb_on": 1 if on and on_b and not d.is_empty() else 0,
		"gb_at": Vector4(float(at[0]), float(at[1]), float(at[2]), float(at[3])),
		"gb_mix": Vector4(float(hm[1]), float(hm[2]), float(hm[3]), float(hm[4])),
		"gb_mix0": float(hm[0]),
		"gb_tw": Vector2(float(b.get("hazeValue", 1.0)), float(b.get("hazeSat", 1.0))),
		"gb_strata": Vector4(float(st.get("step", 20.0)), float(st.get("from", 40.0)), float(st.get("minPx", 6.0)), float(st.get("tone", 1.0))),
		"gd_on": 1 if on and not d.is_empty() else 0,
		"gd_tex": texture(),
		"gd_k": Vector4(float(d.get("octaveStart", 600.0)), float(d.get("jitter", 0.0)), float(d.get("seamMinPx", 7.0)), float(d.get("seamShade", 1.0))),
		"gd_oct": Vector2(1.0 if str(d.get("octaveBy", "distance")) == "pixels" else 0.0, float(d.get("cellMinPx", 34.0))),
		"gd_row": float(d.get("rowShift", 0.0)),
		"gd_mix": Vector3(float(d.get("patchMix", 1.0)), float(d.get("patchMixSlope", 1.0)), float(d.get("neighbourMaxL", 1.0e9))),
		"gd_dbg": dbg,
		"gd_light": Vector3(float(lv[0]), float(lv[1]), float(lv[2])).normalized(),
		"gd_slope": Vector2(float(sl.get("litAbove", 2.0)), float(sl.get("shadeBelow", -2.0))),
	}
