class_name VfxAuraPreview
extends Control
## A player's aura shown in a menu (docs/vfx/aura-choice.md): a standing figure in outline with the chosen look round it, drawn by the same energy code and the same limits as the match. UI places it
## and calls show_choice(); it sizes itself to the rectangle it is given. Its clock is the wall's (a menu is not the sim). Drawing only.

const SHADER: String = "res://render/vfx/look/shaders/aura_preview.gdshader"
const VIEW := Vector2(120.0, 130.0)     # world units shown: a fighter is about 80 tall
const FEET: float = 16.0                # and the feet this far above the bottom edge
## The figure: ten capsules (a.x, a.y, b.x, b.y, radius), world units from between the feet, y up.
const FIGURE: Array = [
	[0.0, 71.0, 0.0, 73.0, 7.0], [0.0, 58.0, 0.0, 48.0, 9.0], [0.0, 45.0, 0.0, 39.0, 7.5],
	[-9.0, 58.0, -16.0, 45.0, 3.6], [-16.0, 45.0, -17.0, 33.0, 3.0], [9.0, 58.0, 16.0, 45.0, 3.6], [16.0, 45.0, 17.0, 33.0, 3.0],
	[-5.0, 38.0, -9.0, 4.0, 4.6], [5.0, 38.0, 9.0, 4.0, 4.6], [0.0, 62.0, 0.0, 66.0, 4.0]]

## Set from the player's "Reduced motion" option: the look holds still as it does in a match.
var reduced_motion: bool = false
## The glow round the figure when the choice is the fighter's own ({}): UI passes the fighter's aura colour.
var own_colour: Color = Color(0.56, 0.84, 1.0)

var _mat := ShaderMaterial.new()
var _glow := ColorRect.new()
var _figure := Control.new()
var _packed: Dictionary = {}
var _clock: float = 0.0


func _init() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat.shader = load(SHADER)
	_glow.material = _mat
	for c in [_glow, _figure]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
	_figure.draw.connect(_draw_figure)
	var seg := PackedVector4Array()
	var rad := PackedFloat32Array()
	for k in FIGURE:
		seg.append(Vector4(k[0], k[1], k[2], k[3]))
		rad.append(k[4])
	_mat.set_shader_parameter("seg", seg)
	_mat.set_shader_parameter("rad", rad)
	show_choice({})


## The choice to show ({} or {"pattern", "colour"}; anything else is read as VfxAuraChoice.clean reads it). `second`: as the second player wearing the same choice is drawn.
func show_choice(choice, second: bool = false) -> void:
	var look: Dictionary = VfxAuraChoice.profile_of(choice, second)
	_packed = VfxLookProfile.pack(VfxAuraChoice.catalogue(), look)      # {} packs as no layers: the own glow
	VfxEnergyView._apply_look(_mat, _packed)


## World units to pixels at this size, and where the point between the feet lands.
static func fit(area: Vector2) -> Dictionary:
	var k: float = minf(area.x / VIEW.x, area.y / VIEW.y)
	return {"scale": k, "feet": Vector2(area.x * 0.5, area.y - FEET * k - (area.y - VIEW.y * k) * 0.5)}


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_clock = fmod(_clock + delta, 3600.0)
	update_look()


## Sets the shader for this size and moment.
func update_look() -> void:
	_glow.size = size
	_figure.size = size
	var f: Dictionary = fit(size)
	var q: Dictionary = VfxLookProfile.detail(VfxLook.Q_HIGH)
	var own: bool = int(_packed.get("count", 0)) == 0
	_mat.set_shader_parameter("feet", f["feet"])
	_mat.set_shader_parameter("area", size)
	_mat.set_shader_parameter("ppu", f["scale"])
	_mat.set_shader_parameter("uTime", _clock)
	_mat.set_shader_parameter("uOctaves", int(q["octaves"]))
	_mat.set_shader_parameter("uEchoOct", int(q["echo_oct"]))
	_mat.set_shader_parameter("uFill", float(q["fill"]))
	_mat.set_shader_parameter("uJitter", 1.0 if bool(q["jitter"]) and not reduced_motion else 0.0)
	_mat.set_shader_parameter("uCalm", 1.0 if reduced_motion else 0.0)
	_mat.set_shader_parameter("uNoRed", 1.0)
	_mat.set_shader_parameter("layers_max", float(q["layers"]))
	_mat.set_shader_parameter("halo_col", Vector3(own_colour.r, own_colour.g, own_colour.b) if own else _packed.get("lead", Vector3.ZERO))
	_mat.set_shader_parameter("halo_k", 0.55 if own else float(q["halo"]))
	_mat.set_shader_parameter("halo_px", float(q["halo_px"]) * (2.5 if own else 1.0))
	_figure.queue_redraw()


func _draw_figure() -> void:
	var f: Dictionary = fit(size)
	var k: float = f["scale"]
	var feet: Vector2 = f["feet"]
	for pass_ in [[1.2, Color(0.55, 0.6, 0.72)], [0.0, Color(0.09, 0.1, 0.15)]]:      # a light rim, then the dark body over it
		for c in FIGURE:
			var a: Vector2 = feet + Vector2(c[0], -c[1]) * k
			var b: Vector2 = feet + Vector2(c[2], -c[3]) * k
			var r: float = (float(c[4]) + float(pass_[0])) * k
			_figure.draw_line(a, b, pass_[1], 2.0 * r, true)
			_figure.draw_circle(a, r, pass_[1])
			_figure.draw_circle(b, r, pass_[1])
