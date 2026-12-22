class_name UiGlobeLand
extends ColorRect
## The planet map's land: one quad whose shader shows the match's own planet as a globe (docs/ui/planet-map.md). The land is the field's bake (the sim reads it whole before a match; sim/world/field.gd):
## a lattice of nodes on a cube's six faces, each with its height and biome. It is copied once into a small picture, a face a frame, and read here only. Turning the globe changes three numbers in the shader.
## With no land yet the disc is plain.

## Where a player's fighter is, the globe is cut away, so the fighter passes in front of it (Orb: nothing over a fighter): an oval each, hard-edged but for one smooth pixel. The land here and the layer of
## lines and marks over it (cut_material) take the same two holes.
const CUT := """
uniform vec4 hole0 = vec4(0.0);   // centre x, y and radii x, y in this node's own pixels; no hole with no radius
uniform vec4 hole1 = vec4(0.0);
varying vec2 at_px;
float open_at(vec4 h, vec2 p) { return h.z <= 0.0 ? 1.0 : clamp((length((p - h.xy) / h.zw) - 1.0) * min(h.z, h.w) + 0.5, 0.0, 1.0); }
void vertex() { at_px = VERTEX; }
"""

const SHADER := """
shader_type canvas_item;
uniform sampler2D land : filter_linear, repeat_disable;
uniform vec3 v_right;
uniform vec3 v_up;
uniform vec3 v_fwd;
uniform vec3 face_n[6];
uniform vec3 face_a[6];
uniform vec3 face_b[6];
uniform float cells = 75.0;
uniform bool has_land = false;
uniform vec4 plain = vec4(0.10, 0.22, 0.34, 1.0);
//CUT
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r2 = dot(p, p);
	if (r2 > 1.0) { discard; }
	float depth = sqrt(1.0 - r2);
	vec3 col = plain.rgb;
	if (has_land) {
		vec3 d = v_right * p.x - v_up * p.y + v_fwd * depth;
		vec3 a = abs(d);
		int f = (a.x >= a.y && a.x >= a.z) ? (d.x > 0.0 ? 0 : 1) : ((a.y >= a.z) ? (d.y > 0.0 ? 2 : 3) : (d.z > 0.0 ? 4 : 5));
		float k = dot(d, face_n[f]);
		vec2 st = atan(vec2(dot(d, face_a[f]), dot(d, face_b[f])) / k) * (4.0 / 3.14159265);
		vec2 ij = (st * 0.5 + 0.5) * cells;
		vec2 at = vec2((float(f) * (cells + 1.0) + ij.x + 0.5) / (6.0 * (cells + 1.0)), (ij.y + 0.5) / (cells + 1.0));
		col = texture(land, at).rgb;
	}
	COLOR = vec4(col * (0.62 + 0.38 * depth), 0.94 * open_at(hole0, at_px) * open_at(hole1, at_px));
}
"""

## By the field's stored biome (WorldPlanet.BIO_*, then the settlements' village and city), muted so the red trail reads over them.
const COLOURS: Array = ["#1d4a6e", "#4d7a35", "#27572c", "#ab8c4c", "#6b645a", "#c3ced6", "#8fa4b4", "#7d8087", "#8b8e96"]
const SEA := 0

static var _made_of = null          # the field whose picture was made last, and that picture: a second globe of the same planet has it at once
static var _made: Texture2D = null
static var _made_cells := 75.0

var _mat: ShaderMaterial
var _field = null
var _side := 0
var _face := 0                # faces copied so far
var _bytes := PackedByteArray()
var built := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func _material() -> ShaderMaterial:
	if _mat == null:
		var sh := Shader.new()
		sh.code = SHADER.replace("//CUT", CUT)
		_mat = ShaderMaterial.new()
		_mat.shader = sh
		var n: Array = []
		var a: Array = []
		var b: Array = []
		for f in WorldField.FACES:
			n.append(Vector3(f[0][0], f[0][1], f[0][2]))
			a.append(Vector3(f[1][0], f[1][1], f[1][2]))
			b.append(Vector3(f[2][0], f[2][1], f[2][2]))
		_mat.set_shader_parameter("face_n", n)
		_mat.set_shader_parameter("face_a", a)
		_mat.set_shader_parameter("face_b", b)
		material = _mat
	return _mat


## Copy the next face of `field`'s bake (the whole picture after six calls). A new field starts again; null or an unread one leaves the disc plain.
func take(field) -> void:
	if field == null or not field.bakeDone:
		if _field != null:
			_field = null
			built = false
			_material().set_shader_parameter("has_land", false)
		return
	if not is_same(field, _field) and is_same(field, _made_of) and _made != null:
		_field = field
		_material().set_shader_parameter("cells", _made_cells)
		_material().set_shader_parameter("land", _made)
		_material().set_shader_parameter("has_land", true)
		built = true
		return
	if not is_same(field, _field):
		_field = field
		_side = int(field.N) / int(field.stride) + 1
		_face = 0
		built = false
		_bytes = PackedByteArray()
		_bytes.resize(6 * _side * _side * 3)
		_material().set_shader_parameter("has_land", false)
	if built:
		return
	_copy_face(_face)
	_face += 1
	if _face >= 6:
		var img := Image.create_from_data(6 * _side, _side, false, Image.FORMAT_RGB8, _bytes)
		_material().set_shader_parameter("cells", float(_side - 1))
		_made = ImageTexture.create_from_image(img)
		_made_of = _field
		_made_cells = float(_side - 1)
		_material().set_shader_parameter("land", _made)
		_material().set_shader_parameter("has_land", true)
		built = true
		_bytes = PackedByteArray()


func _copy_face(face: int) -> void:
	var cols: Array = []
	for hex in COLOURS:
		cols.append(Color.html(hex))
	var h: PackedFloat32Array = _field.h
	var b: PackedByteArray = _field.b
	var side: int = _field.side
	var stride: int = _field.stride
	var base: int = face * side * side
	for j in range(_side):
		var row: int = base + j * stride * side
		var o: int = (j * 6 * _side + face * _side) * 3
		for i in range(_side):
			var ix: int = row + i * stride
			var col: Color = cols[SEA] if (h[ix] < 0.0 and int(b[ix]) < 5) else cols[mini(int(b[ix]), cols.size() - 1)]
			_bytes[o] = col.r8
			_bytes[o + 1] = col.g8
			_bytes[o + 2] = col.b8
			o += 3


## The material for a layer drawn over the globe, so it is cut where the land is.
static func cut_material() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;\n" + CUT + "void fragment() { COLOR.a *= open_at(hole0, at_px) * open_at(hole1, at_px); }\n"
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


## Cut the holes: two of (centre x, y, radii x, y) in the parent's pixels, ZERO for none. `over` is the layer above, which starts at the parent's corner.
func cut(holes: Array, over: ShaderMaterial) -> void:
	var m: ShaderMaterial = _material()
	for i in range(2):
		var h: Vector4 = holes[i]
		over.set_shader_parameter("hole%d" % i, h)
		m.set_shader_parameter("hole%d" % i, Vector4(h.x - position.x, h.y - position.y, h.z, h.w) if h.z > 0.0 else Vector4.ZERO)


## Show the globe in `rect`, facing `view` (right, up, toward the player).
func show_at(rect: Rect2, view: Basis, field) -> void:
	take(field)
	var m: ShaderMaterial = _material()
	m.set_shader_parameter("v_right", view.x)
	m.set_shader_parameter("v_up", view.y)
	m.set_shader_parameter("v_fwd", view.z)
	position = rect.position
	size = rect.size
	visible = true
