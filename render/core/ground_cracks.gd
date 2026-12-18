class_name RenderGroundCracks
extends RefCounted
## Ground B, G1 (docs/rendering/ground-b-plan.md): cracks drawn in the ground's own pixels (ground_cracks.gdshaderinc), from Rendering's data
## (data/render/ground-cracks.json) and G0's table of the store's marks. Drawn only with RenderLook.GROUND_CRACKS or the page word gcracks.
## This builds the shader's table (W x 9 texels, 32-bit floats):
##   row 0: the style of each palette column (RenderBiomeLook): column k's in texel k % W, channel k / W; 0 for none
##   rows 1 to 8: a style's numbers, one row each in STYLES' order:
##     0 spokes base, perRootE, len0, len1    1 from, wobble, seg, lipShare       2 branch chance by strength (3), deg0
##     3 deg1, branch len0, len1, at0         4 at1, rings at (3)                  5 ring chance, plates from, to, tilt0
##     6 tilt1, tilt2, opens from (radii), the opened joint's share of the width
##     7 a field's edge (bareTo or smoothTo, radii), its lobes' reach (radii), the join (radii), a thrown ray's half width (radii)
##     8 rays base, perRootE, len0, len1      9 rays from, lobes by strength (3)   10 shatter within (3), opens only from this energy
##     11 shatter lines (3), 0
## and the shader's uniforms (uniforms()).

const PATH: String = "res://data/render/ground-cracks.json"
const W: int = 12
const STYLES: Array = ["star", "star_glowing", "radial_rings", "slabs_tilted", "polygons", "roots", "turned_earth", "smoothed_ripples"]

static var on: bool = RenderLook.GROUND_CRACKS   # --gcracks, ?gcracks=1 on a local page
static var _data: Dictionary = {}
static var _tex: ImageTexture = null
static var rows := PackedFloat32Array()   # the table's numbers as made (what ground_cracks_check reads: a headless texture keeps none)


## The data, read once (empty when missing or broken: nothing is drawn then).
static func data() -> Dictionary:
	if _data.is_empty():
		var t: String = FileAccess.get_file_as_string(PATH)
		var d = JSON.parse_string(t) if t != "" else null
		_data = d if d is Dictionary else {}
	return _data


static func _v3(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)


static func _a(v, i: int, dflt: float = 0.0) -> float:
	return float(v[i]) if v is Array and i < v.size() else dflt


## The table, made once.
static func texture() -> ImageTexture:
	if _tex != null:
		return _tex
	var d: Dictionary = data()
	rows = PackedFloat32Array()
	rows.resize(W * 4 * (STYLES.size() + 1))
	rows.fill(0.0)
	var by: Dictionary = d.get("byPalette", {})
	for k in range(RenderBiomeLook.COUNT):
		var st: int = STYLES.find(str(by.get(RenderBiomeLook.name_of(k), "none"))) + 1
		rows[(k % W) * 4 + k / W] = float(st)
	var sts: Dictionary = d.get("styles", {})
	for i in range(STYLES.size()):
		var s = sts.get(STYLES[i], {})
		if not (s is Dictionary):
			continue
		var o: int = (i + 1) * W * 4
		var sp: Dictionary = s.get("spokes", {})
		var br: Dictionary = s.get("branch", {})
		var rg: Dictionary = s.get("rings", {})
		var pl: Dictionary = s.get("plates", {})
		var tilt = s.get("tilt", pl.get("tilt", []))
		var v: Array = [
			float(sp.get("base", 0.0)), float(sp.get("perRootE", 0.0)), _a(sp.get("len"), 0), _a(sp.get("len"), 1),
			float(sp.get("from", 0.0)), float(sp.get("wobble", 0.0)), float(sp.get("seg", 1.0)), float(s.get("lipShare", 0.35)),
			_a(br.get("chance"), 0), _a(br.get("chance"), 1), _a(br.get("chance"), 2), _a(br.get("deg"), 0),
			_a(br.get("deg"), 1), _a(br.get("len"), 0), _a(br.get("len"), 1), _a(br.get("at"), 0),
			_a(br.get("at"), 1), _a(rg.get("at"), 0), _a(rg.get("at"), 1), _a(rg.get("at"), 2),
			float(rg.get("chance", 0.0)), float(pl.get("from", 0.0)), float(pl.get("to", 0.0)), _a(tilt, 0),
			_a(tilt, 1), _a(tilt, 2), float(s.get("openFrom", float(s.get("slabsFrom", 0.9)) - 0.25 if s.has("slabsFrom") else 0.92)), float(s.get("openWidth", 1.0)),
		]
		for j in range(v.size()):
			rows[o + j] = float(v[j])
		var ry: Dictionary = s.get("rays", {})
		var t7: int = o + 7 * 4
		rows[t7] = float(s.get("bareTo", s.get("smoothTo", 0.0)))
		rows[t7 + 1] = float(s.get("lobe", 0.0))
		rows[t7 + 2] = float(s.get("join", 0.6))
		rows[t7 + 3] = float(ry.get("half", 0.0))
		rows[t7 + 4] = float(ry.get("base", 0.0))
		rows[t7 + 5] = float(ry.get("perRootE", 0.0))
		rows[t7 + 6] = _a(ry.get("len"), 0)
		rows[t7 + 7] = _a(ry.get("len"), 1)
		rows[t7 + 8] = float(ry.get("from", 1.0))
		rows[t7 + 9] = _a(s.get("lobes"), 0, 10.0)
		rows[t7 + 10] = _a(s.get("lobes"), 1, 12.0)
		rows[t7 + 11] = _a(s.get("lobes"), 2, 14.0)
		var t10: int = o + 10 * 4
		rows[t10] = _a(s.get("shatterWithin"), 0)
		rows[t10 + 1] = _a(s.get("shatterWithin"), 1)
		rows[t10 + 2] = _a(s.get("shatterWithin"), 2)
		rows[t10 + 3] = float(s.get("openFromE", 0.0))
		var t11: int = o + 11 * 4
		rows[t11] = _a(s.get("shatterLines"), 0)
		rows[t11 + 1] = _a(s.get("shatterLines"), 1)
		rows[t11 + 2] = _a(s.get("shatterLines"), 2)
	var img := Image.create_from_data(W, STYLES.size() + 1, false, Image.FORMAT_RGBAF, rows.to_byte_array())
	_tex = ImageTexture.create_from_image(img)
	return _tex


## The shader's uniforms, by name.
static func uniforms() -> Dictionary:
	var d: Dictionary = data()
	var g: Dictionary = d.get("grow", {})
	var w: Dictionary = d.get("width", {})
	var r: Dictionary = d.get("reach", {})
	var l: Dictionary = d.get("lines", {})
	var t: Dictionary = d.get("tones", {})
	var lv: Array = d.get("light", [-0.5, 0.8, 0.3])
	return {
		"gc_on": 1 if on and not d.is_empty() else 0,
		"gc_tex": texture(),
		"gc_grow": Vector4(float(g.get("head", 0.5)), float(g.get("tipSpeed", 1.9)), float(g.get("speedSpread", 0.3)), float(g.get("delayMax", 0.14))),
		"gc_w": Vector4(float(w.get("base", 3.0)), float(w.get("perRootE", 2.6)), float(w.get("tipShare", 0.35)), float(w.get("branchShare", 0.6))),
		"gc_w2": Vector4(float(w.get("lip", 0.4)), float(g.get("taper", 0.28)), float(d.get("eMin", 0.5)), float(l.get("bandNoLip", 150.0))),
		"gc_reach": Vector4(_a(r.get("e"), 0, 1.0), _a(r.get("e"), 1, 4.3), _a(r.get("e"), 2, 9.0), 0.0),
		"gc_reach_r": Vector4(_a(r.get("radii"), 0, 1.25), _a(r.get("radii"), 1, 1.5), _a(r.get("radii"), 2, 1.8), 0.0),
		"gc_lines": Vector4(float(l.get("throatMinPx", 2.0)), float(l.get("minPx", 1.0)), float(l.get("dropCrack", 0.05)), float(l.get("dropLip", 0.6))),
		"gc_lip": Vector4(float(l.get("lipFacing", 0.15)), 1.0 if bool(l.get("lipBySun", true)) else 0.0, 1.0 if bool(l.get("aaCoverage", true)) else 0.0, 0.0),
		"gc_tone": Vector4(float(t.get("throatMix", 0.55)), float(t.get("seamMix", 0.5)), float(t.get("throatMinL", 14.0)), 0.0),
		"gc_ink": _v3(Color(str(t.get("throatInk", "#0d0f18"))).srgb_to_linear()),
		"gc_lipl": _v3(Color(str(t.get("lipLight", "#fff4dc"))).srgb_to_linear()),
		"gc_light": Vector3(float(lv[0]), float(lv[1]), float(lv[2])).normalized(),
	}
