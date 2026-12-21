extends Control
## The partner's picture (Game Design, rulings-2026-12-19.md section 9.7; Orb's D-pad Up): a small live inset of your partner's view on your half of the split, and of yours on theirs, on the edge that faces
## the other half. A tap of Up opens both for TAP_SECS. It keeps the close-up strip's own rules: with Reduce flashing on it is a still and it opens or closes at most once a second; it is never shown
## while the two halves are merged (or while a strip-worthy close-up is up); and it is never drawn over a fighter. It costs no extra view: it shows the other half's own picture, already drawn (a crop of
## that pane's viewport round the partner). Switch: data/camera/swing.json pieces.partnerView (the trial row partner_camera). (Section 9.6's lock that held an inset open is gone with 9.7: the ring lock is
## on from the match start, so nothing may hang an inset on it.)

const W := 0.20          # of the screen's width
const H := 0.20          # of its height
const TOP_Y := 0.16      # the top band's top, of the height (under the plates)
const BOTTOM_Y := 0.62   # the bottom band's top
const MARGIN := 12.0
const ZOOM_OUT := 1.35   # the inset takes this much of the partner's pane across its own size, centred on the partner
const TAP_SECS := 3.0
const MIN_GAP := 1.0     # under Reduce flashing an inset opens or closes at most once in this long
const OPEN_S := 0.15     # the wipe, as the close-up strip's (CamParams.PANEL_OPEN)

const SHADER := """shader_type canvas_item;
render_mode unshaded;
uniform sampler2D tex : filter_linear;
uniform vec4 region;   // the partner's pane: x, y, width, height in that texture's own 0..1
uniform vec2 box;
uniform float open = 1.0;
uniform float wipe_dir = 1.0;
uniform vec4 edge_col : source_color;
void fragment() {
	float u = wipe_dir > 0.0 ? UV.x : 1.0 - UV.x;
	if (u > open) discard;
	vec2 px = UV * box;
	float d = min(min(px.x, box.x - px.x), min(px.y, box.y - px.y));
	COLOR = d < 3.0 ? edge_col : vec4(texture(tex, region.xy + UV * region.zw).rgb, 1.0);
}
"""

var view                               # the SplitView
var until: Array = [-1.0e9, -1.0e9]    # rig seconds a tap keeps half i's inset open
var changed: Array = [-1.0e9, -1.0e9]  # rig seconds half i's inset last opened or closed
var up: Array = [false, false]
var band: Array = [-1, -1]
var box: Array = [Rect2(), Rect2()]    # where each half's inset is (empty: none)
var src: Array = [Rect2(), Rect2()]    # the partner's pane region it shows, in pixels of that pane
var _stills: Array = [null, null]
var _rects: Array = []
var _mats: Array = []
var _tapped: bool = false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	var sh := Shader.new()
	sh.code = SHADER
	for i in range(2):
		var r := ColorRect.new()
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new()
		m.shader = sh
		r.material = m
		r.visible = false
		add_child(r)
		_rects.append(r)
		_mats.append(m)


## Up, tapped: both halves show the other's picture for TAP_SECS.
func tap() -> void:
	_tapped = true


func reset() -> void:
	until = [-1.0e9, -1.0e9]
	changed = [-1.0e9, -1.0e9]
	up = [false, false]
	band = [-1, -1]
	box = [Rect2(), Rect2()]
	_stills = [null, null]
	_tapped = false
	for r in _rects:
		r.visible = false


## Once a displayed frame, after the panes are drawn and the strip is placed. `now`: the rig's sim seconds. `on`: the switch. `calm`: Reduce flashing or reduced motion (a still, at most one change a second).
func update(fr, now: float, on: bool, calm: bool) -> void:
	var main = view.main if view != null else null
	var split: bool = on and main != null and main.host != null and main.host.S != null and fr.shows(0) and fr.shows(1) and view.viewports[1] != null
	if _tapped:
		_tapped = false
		if split:   # a tap with the switch off or while the two are merged is dropped, not kept for later
			until = [now + TAP_SECS, now + TAP_SECS]
	var places: Array = [{}, {}]
	var wants: Array = [false, false]
	for i in range(2):
		var want: bool = split and fr.panel.is_empty() and now < float(until[i])
		if split and calm and want != bool(up[i]) and now - float(changed[i]) < MIN_GAP:
			want = bool(up[i])   # the strip's own rule under Reduce flashing: one change a second
		if want:
			places[i] = _place(fr, main.host.S, i, int(band[i]) if bool(up[i]) else -1)
			if (places[i] as Dictionary).is_empty():
				want = false   # no room off the fighters: it is not drawn (that rule comes before the one-change-a-second one)
		wants[i] = want
	# The insets that open this frame ask the flash register once, with their area together (two asks at one instant read to it as two flashes, and it refuses the second).
	var area := 0.0
	for i in range(2):
		if bool(wants[i]) and not bool(up[i]):
			var r0: Rect2 = places[i]["rect"]
			area += r0.size.x * r0.size.y
	var granted: bool = area <= 0.0 or view.ask_register("cut_in_panel", clampf(area / maxf(size.x * size.y, 1.0), 0.0, 1.0))
	for i in range(2):
		var want: bool = bool(wants[i]) and (bool(up[i]) or granted)
		if want != bool(up[i]):
			if want:
				band[i] = int(places[i]["band"])
				_stills[i] = _still(1 - i) if calm else null
			up[i] = want
			changed[i] = now
		_show(fr, main, i, places[i], now, calm)


## The partner's picture as it is now, kept still (Reduce flashing). Null where nothing has been drawn (a headless test).
func _still(j: int) -> Texture2D:
	var img: Image = view.viewports[j].get_texture().get_image()
	if img == null or img.is_empty():
		return null
	return ImageTexture.create_from_image(img)


func _show(fr, main, i: int, place: Dictionary, now: float, calm: bool) -> void:
	var r: ColorRect = _rects[i]
	if not bool(up[i]) or place.is_empty():
		r.visible = false
		box[i] = Rect2()
		src[i] = Rect2()
		return
	var j: int = 1 - i
	var rc: Rect2 = place["rect"]
	if calm and box[i].size.x > 0.0:
		rc = box[i]   # a still stays where it opened: moving it would be a change too
	var vp: Vector2 = size
	var f = main.host.S.fighters[j]
	var at: Vector2 = fr.screen_pos(j, f.x, f.y + CamParams.BODY_H * 0.6, float(f.z))
	var want: Vector2 = rc.size * ZOOM_OUT
	var pos: Vector2 = (at - want * 0.5).clamp(Vector2.ZERO, (vp - want).max(Vector2.ZERO))
	if not calm or src[i].size == Vector2.ZERO:
		src[i] = Rect2(pos, want)   # a still takes its place once, as it opens (the same region the still picture was read from)
	box[i] = rc
	r.position = rc.position
	r.size = rc.size
	r.visible = true
	var m: ShaderMaterial = _mats[i]
	var tex: Texture2D = _stills[i] if _stills[i] != null else view.viewports[j].get_texture()
	m.set_shader_parameter("tex", tex)
	var sr: Rect2 = src[i]
	m.set_shader_parameter("region", Vector4(sr.position.x / vp.x, sr.position.y / vp.y, sr.size.x / vp.x, sr.size.y / vp.y))
	m.set_shader_parameter("box", rc.size)
	m.set_shader_parameter("open", 1.0 if calm else smoothstep(0.0, OPEN_S, now - float(changed[i])))
	m.set_shader_parameter("wipe_dir", 1.0 if i == 0 else -1.0)
	m.set_shader_parameter("edge_col", view.panel_colors[j])


## Where half i's inset goes: beside the divider on the half's own side, in the top or bottom band, off every fighter's picture in that half. {rect, band} or {} when there is no room.
func _place(fr, S, i: int, keep: int) -> Dictionary:
	var vp: Vector2 = size
	var n: Vector2 = fr.n.normalized()
	if n == Vector2.ZERO:
		return {}
	var fi = S.fighters[i]
	var mine: Vector2 = fr.screen_pos(i, fi.x, fi.y + CamParams.BODY_H * 0.5, float(fi.z))
	var side: float = signf((mine - fr.c).dot(n))
	if side == 0.0:
		side = -1.0 if i == 0 else 1.0
	var sz := Vector2(vp.x * W, vp.y * H)
	var ext: float = absf(n.x) * sz.x + absf(n.y) * sz.y
	var bodies: Array = []
	for f in S.fighters:
		var feet: Vector2 = fr.screen_pos(i, f.x, f.y, float(f.z))
		var head: Vector2 = fr.screen_pos(i, f.x, f.y + CamParams.BODY_H, float(f.z))
		var fh: float = absf(feet.y - head.y)
		bodies.append(Rect2(feet.x - fh * 0.4, minf(head.y, feet.y), fh * 0.8, fh).grow(8.0))
	for b in ([keep] if keep >= 0 else [0, 1]):
		var y: float = (maxf(vp.y * TOP_Y, float(view.main.split_rig.panel_floor)) if b == 0 else vp.y * BOTTOM_Y) + sz.y * 0.5
		var p0 := Vector2(vp.x * 0.5, y)
		var on_line: Vector2 = p0 - n * (p0 - fr.c).dot(n)
		var centre: Vector2 = on_line + n * side * (ext * 0.5 + MARGIN)
		var rc := Rect2(centre - sz * 0.5, sz)
		rc.position = rc.position.clamp(Vector2(MARGIN, MARGIN), (vp - sz - Vector2(MARGIN, MARGIN)).max(Vector2.ZERO))
		if (rc.get_center() - fr.c).dot(n) * side < ext * 0.3:
			continue   # the screen's edge pushed it back over the divider
		var clear := true
		for bb in bodies:
			if rc.intersects(bb):
				clear = false
				break
		if clear:
			return {"rect": rc, "band": b}
	return {}
