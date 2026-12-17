class_name HudView
extends Control
## The greybox 2D overlay (prototype drawHUD and the text parts of drawFighter and drawParts): fighter panels (HP,
## ki, power, tier, stance, menace or anguish), world counters, the chain counter, the banner, fighter labels, damage
## numbers, the director's feed and the planet strip, shown only when `legacy` is on (F2) now that UI's HUD is hosted;
## the take-over prompt, its key help and the seed and tick only with `key_help` (--keyhelp; off by Orb's minimal rule,
## 2026-10-19); and the F3 performance readout. (The pause menu is UI's now.)
## Reads the sim and the fx consumer only; world positions go to the screen through the 3D camera.

const FEED_LINES := 8
const HELP_STEP: float = 15.0   # the help lines' spacing
## The demo's help: the system and debug keys. The fighters' controls are UI's (its legend, hints and How to play).
const SYSTEM_KEYS: Array = [
	"N new match", "T/Y toggle computer", "P pause", "F1 how to play", "F2 old HUD", "F3 perf", "F4 feed",
	"F6 cracks (Shift: destruction, Ctrl: embers)", "F7 flashes", "F8 legacy shapes",
	"F9 split (Alt: camera angle, Ctrl: hole or stubs)", "F10 split vs computer", "F11 reduced motion", "Shift+F7 press styles",
]
## The dials' keys, listed with the rest while the developer keys are on (render/core/dev_dials.gd).
const DEV_DIAL_KEYS: Array = ["F5 enemy arrival speed", "F12 picture top speed", "Ctrl+F12 lunge camera (Shift: step back)", "Ctrl+F5 height tilt: ground kept", "Ctrl+F4 height tilt: most it tips"]

var main: Node       # the Main node (render/core/main.gd)
var show_perf: bool = false
var legacy: bool = false   # the full greybox HUD (F2), instead of UI's
var key_help: bool = false   # the demo's prompt, its key help and the seed and tick line (main's --keyhelp)
var font: Font


func _ready() -> void:
	font = ThemeDB.fallback_font
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Everything _draw reads, so main.gd asks for a redraw only when it changes: the full greybox HUD (legacy) and the perf
## readout change every frame; UI's view draws only _prompt's lines.
func redraw_key() -> Array:
	if main == null or main.host == null:
		return []
	if legacy or show_perf or (main.dev_keys and main.dials.note_left > 0.0):
		return [Engine.get_process_frames()]
	if not key_help:
		return [false]   # nothing to draw
	var host: SimHost = main.host
	var card: bool = main.ui_hud != null and main.ui_hud.is_overlay_open()
	var touch: bool = main.ui_hud != null and bool(main.ui_hud.opts.get("touch_ui", false))
	return [size, _dp(), main.started, host.intro_running(), card, touch, main.touch_layout() if touch else null, host.seed, host.ticks, host.paused]


func _draw() -> void:
	if main == null or main.host == null:
		return
	var host: SimHost = main.host
	var S: SimState = host.S
	var vw: float = size.x
	var vh: float = size.y
	if main.dev_keys and main.dials.note_left > 0.0:
		_text(main.dials.note_text, Vector2(vw * 0.5, 54.0), 16, RenderLook.col("#ffd45a"), 0)   # a dial's step, for a few seconds (render/core/dev_dials.gd)
	if not legacy:
		if key_help:
			_prompt(host, vw, vh)
		elif show_perf:
			_perf(vw)
		return
	_labels(S, host)
	_floats(host)
	var bw: float = clampf(vw * 0.32, 150.0, 380.0)
	for idx in range(S.fighters.size()):
		_panel(S.fighters[idx], idx == 1, bw, vw)
	var w = S.world
	_text("STRUCTURES LOST %d   CRATERS %d" % [int(w.structuresLost), int(w.craters)], Vector2(vw * 0.5, 24), 11, Color(1, 1, 1, 0.7), 0)   # (RL-257: the people counter that was above this line is gone; the line moves up into its place)
	var ex = S.dirS.ex
	if ex != null and ex.combo > 1.0:
		_text("%d CHAIN" % int(ex.combo), Vector2(vw * 0.5, 70), 22, RenderLook.col("#ffd45a"), 0)
	var b = host.fxv.banner
	if b != null:
		var k: float = b.t / 0.12 if b.t < 0.12 else (maxf(0.0, (b.dur - b.t) / 0.3) if b.t > b.dur - 0.3 else 1.0)
		var fs: int = int(round(clampf(vw * 0.045, 22.0, 44.0)))
		var c: Color = RenderLook.col(b.col)
		var bt: String = UiData.display_text(str(b.text))   # a banner the sim wrote may name a fighter
		_text(bt, Vector2(vw * 0.5 + 2, vh * 0.28 + (1.0 - k) * 8.0 + 2), fs, Color(0, 0, 0, 0.6 * k), 0)
		_text(bt, Vector2(vw * 0.5, vh * 0.28 + (1.0 - k) * 8.0), fs, Color(c, k), 0)
	_feed(host, vh)
	_strip(S, host, vw, vh)
	_prompt(host, vw, vh)


func _prompt(host: SimHost, vw: float, vh: float) -> void:
	# The opening plays clean, as UI hides its HUD until the clock: no key help and no seed line while the intro runs.
	# The demo's one-line prompt stays, since UI shows its skip hint to a human player only and a key here takes
	# player one over (which skips the intro).
	var intro: bool = host.intro_running()
	var card: bool = main.ui_hud != null and main.ui_hud.is_overlay_open()
	var dp: float = _dp()
	var touch: bool = main.ui_hud != null and bool(main.ui_hud.opts.get("touch_ui", false))
	if not main.started and not card and touch:
		# A touch screen has no keys to list: one line, at least 12 dp like UI's text floor. It sits in the gap between
		# the touch buttons, on two lines when it is too long for the gap.
		var fs: int = int(round(16.0 * dp))
		var gap: Vector2 = _touch_gap(vw, dp)
		var msg: Array = ["Computer vs computer demo. Tap to take control of P1."]
		if font.get_string_size(msg[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > gap.y - gap.x:
			msg = ["Computer vs computer demo.", "Tap to take control of P1."]
		for k in range(msg.size()):
			_text(msg[k], Vector2((gap.x + gap.y) * 0.5, vh - 96.0 * dp - float(msg.size() - 1 - k) * 1.3 * float(fs)), fs, Color(1, 1, 1, 0.9), 0)
	elif not main.started and not card and intro:
		_text("Computer vs computer demo. Press any key to take control of P1.", Vector2(vw * 0.5, vh - 62.0), 16, Color(1, 1, 1, 0.9), 0)
	elif not main.started and not card:
		# The system and debug keys only (UI's legend and hints own the fighters' controls), wrapped to the screen's width.
		# On a short or narrow screen the block would climb over the fighters, so it keeps to the screen's lowest fifth:
		# lines go from the end (the debug keys first), the prompt never.
		var lines: Array = _wrap(SYSTEM_KEYS + (DEV_DIAL_KEYS if main.dev_keys else []), ",  ", 11, vw - 24.0)
		var n_sys: int = lines.size()
		lines.append_array(_wrap(_flash_items(), "   ", 11, vw - 24.0))
		var room: int = help_room(vh)
		if not legacy and lines.size() > room:
			lines.resize(room)
			n_sys = mini(n_sys, room)
			if room > 0:
				lines[room - 1] = str(lines[room - 1]) + "  ..."
		var y0: float = vh - 62.0 - HELP_STEP * float(lines.size() - 1) if not legacy else 124.0
		_text("Computer vs computer demo. Press any key to take control of P1.", Vector2(vw * 0.5, y0 - 18.0), 16, Color(1, 1, 1, 0.9), 0)
		for k in range(lines.size()):
			_text(lines[k], Vector2(vw * 0.5, y0 + HELP_STEP * float(k)), 11, Color(1, 1, 1, 0.7 if k < n_sys else 0.6), 0)
	if not intro:
		_text("seed %d   tick %d%s" % [host.seed, host.ticks, "   PAUSED" if host.paused else ""], Vector2(vw - 10, vh - 30), 10, Color(1, 1, 1, 0.5), 1)
	if show_perf:
		_perf(vw)


## The stretch of the screen's width between the touch buttons on its left and on its right (x0, x1), a little inside
## them: where a line of text is clear of every button. The whole width, less a margin, with no buttons on a side.
func _touch_gap(vw: float, dp: float) -> Vector2:
	var x0: float = 0.0
	var x1: float = vw
	var lay: Dictionary = main.touch_layout()
	for k in lay:
		var c = lay[k]
		if c is Dictionary and c.has("r"):
			if float(c.x) < vw * 0.5:
				x0 = maxf(x0, float(c.x) + float(c.r))
			else:
				x1 = minf(x1, float(c.x) - float(c.r))
	return Vector2(x0 + 8.0 * dp, x1 - 8.0 * dp)


## How many lines of key help the demo's prompt may carry on a screen this tall and stay in its lowest fifth (the
## prompt's own line is above them and is always shown).
static func help_room(vh: float) -> int:
	return maxi(0, 1 + int(floor((0.22 * vh - 96.0) / HELP_STEP)))


func _dp() -> float:
	return maxf(float(main.ui_hud.dp), 1.0) if main != null and main.ui_hud != null else 1.0


## The head flashes' debug keys, in the data's order (main.gd FLASH_KEYS).
## The head flashes' debug keys, an item each (for _wrap).
static func _flash_items() -> Array:
	var ids: Array = FlashSet.ids()
	var parts: Array = ["Head flashes, Alt+:"]
	for i in range(mini(ids.size(), main_keys().size())):
		parts.append("%s %s" % [main_keys()[i], ids[i]])
	parts.append("(Shift: P2)")
	parts.append("Alt+F family")
	return parts


## Lines of at most max_w pixels from items joined by sep; an item is never split.
func _wrap(items: Array, sep: String, fs: int, max_w: float) -> Array:
	var lines: Array = []
	var cur: String = ""
	for it in items:
		var next: String = str(it) if cur == "" else cur + sep + str(it)
		if cur != "" and font.get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > max_w:
			lines.append(cur)
			cur = str(it)
		else:
			cur = next
	if cur != "":
		lines.append(cur)
	return lines


static func main_keys() -> Array:
	return ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", "=", "[", "]"]


## A fighter's name as a player sees it: UI's display name for his roster id (ui/data/fighter_names.json). The sim,
## the data and the replays keep the roster's ids; only what is drawn here changes. Text the sim wrote (the banner,
## the feed, the floating words) goes through UiData.display_text for the same reason.
static func _name(f) -> String:
	return UiData.display_name(str(f.id))


## A fighter's title as a player sees it: UI's display title for his roster id (the sim keeps no title). "" when UI
## has none for him, and the panel then leaves it out.
static func _title(f) -> String:
	return UiData.display_title(str(f.id))


## The two lines at the head of a fighter's panel in the old HUD: his name (and CPU for the computer), then his title
## with his stance. No draw call, so a check can ask for them (tools/hud_words_check.gd: no other headless gate
## draws this HUD, and a read of a field the sim has dropped is a run-time error).
static func panel_words(f) -> Array:
	var title: String = _title(f)
	var st: String = RenderLook.STANCE_LONG[int(f.stance)]
	return [_name(f) + ("  (CPU)" if f.ai != null else ""), (title + "  ·  " if title != "" else "") + st + ("  ·  HIDDEN" if f.hidden else "")]


## The label over a fighter's head in the old HUD.
static func label_words(f) -> String:
	return "HIDDEN" if f.hidden else "%s %s T%d" % [_name(f), RenderLook.STANCE_SHORT[int(f.stance)], int(f.tier)]


func _panel(f, right: bool, bw: float, vw: float) -> void:
	var x: float = vw - bw - 14.0 if right else 14.0
	var y: float = 12.0
	var al: int = 1 if right else -1
	var ax: float = x + bw if right else x
	var words: Array = panel_words(f)
	_text(words[0], Vector2(ax, y + 12), 15, Color.WHITE, al)
	_text(words[1], Vector2(ax, y + 27), 11, Color(1, 1, 1, 0.75), al)
	var fr: float = f.hp / f.maxhp
	var hpc: Color = RenderLook.col("#5ed17a" if fr > 0.5 else ("#f1c232" if fr > 0.25 else "#e5484d"))
	_bar(x, y + 33, bw, 12, fr, hpc, right)
	_bar(x, y + 49, bw, 7, f.ki / 100.0, RenderLook.col("#4aa8ff"), right)
	_bar(x, y + 60, bw, 7, f.power / 100.0, RenderLook.col("#ffcf4a"), right)
	_text("TIER %d" % int(f.tier), Vector2(ax, y + 80), 10, Color(1, 1, 1, 0.9), al)
	var sc: Color = RenderLook.col(RenderLook.STANCE_COL[int(f.stance)])
	draw_rect(Rect2(x + bw - 64.0 if not right else x, y + 70.0, 64.0, 13.0), Color(sc, 0.85))
	_text(RenderLook.STANCE_SHORT[int(f.stance)], Vector2((x + bw - 32.0) if not right else x + 32.0, y + 81), 10, Color.BLACK, 0)
	if f.role == "villain":
		_bar(x, y + 84, bw, 7, f.menace / 100.0, RenderLook.col("#b05cff"), right)
		_text("MENACE", Vector2(ax, y + 103), 10, Color(1, 1, 1, 0.9), al)
	else:
		_bar(x, y + 84, bw, 7, f.anguish / 100.0, RenderLook.col("#3fd6c5"), right)
		_text("ANGUISH", Vector2(ax, y + 103), 10, Color(1, 1, 1, 0.9), al)


func _labels(S: SimState, host: SimHost) -> void:
	var cam: Camera3D = main.cam_rig
	for i in range(S.fighters.size()):
		var f = S.fighters[i]
		var fv: FighterView = main.fighter_views[i]
		var top: Vector3 = fv.global_position + Vector3(0, 84.0 + f.tier * 3.0 + 22.0, 0)
		if cam.is_position_behind(top):
			continue
		var p: Vector2 = cam.unproject_position(top)
		if f.hidden:
			_text(label_words(f), p, 12, Color(190.0 / 255.0, 220.0 / 255.0, 1.0, 0.95), 0)
		else:
			_text(label_words(f), p, 11, Color(1, 1, 1, 0.9), 0)


func _floats(host: SimHost) -> void:
	var cam: Camera3D = main.cam_rig
	var cx: float = main.view_cam_x
	for fl in host.fxv.floats:
		var p: Vector2 = cam.unproject_position(Vector3(SimWrap.sdx(cx, fl.x), fl.y, fl.z if host.S.depthOn else 0.0))   # at the hit's depth, in a match with depth on
		var fs: int = int(round(14.0 + minf(10.0, fl.txt.length() * 2.0)))
		var c: Color = RenderLook.col(fl.col)
		_text(UiData.display_text(str(fl.txt)), p, fs, Color(c, 1.0 - fl.t / 0.9), 0)


func _feed(host: SimHost, vh: float) -> void:
	var n: int = mini(FEED_LINES, host.feed.size())
	var y: float = vh - 44.0 - n * 14.0
	for i in range(host.feed.size() - n, host.feed.size()):
		var l = host.feed[i]
		var age: float = host.S.T - l.t
		var a: float = clampf(1.0 - age / 12.0, 0.35, 0.95)
		var tag: String = UiData.display_text(str(l.tag))   # the director's lines name the fighters
		_text("%6.1f  %s" % [l.t, tag], Vector2(14, y), 11, Color(1.0, 0.85, 0.45, a), -1)
		_text(UiData.display_text(str(l.sub)), Vector2(66 + font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 16, y), 11, Color(1, 1, 1, a * 0.85), -1)
		y += 14.0


func _strip(S: SimState, host: SimHost, vw: float, vh: float) -> void:
	var sy: float = vh - 20.0
	var sw: float = vw - 28.0
	var sx0: float = 14.0
	var W: float = SimConst.W
	for s in WorldBiomes.SEG:
		draw_rect(Rect2(sx0 + s[0] / W * sw, sy, (s[1] - s[0]) / W * sw + 1.0, 10), RenderLook.col(RenderLook.BIOME[s[2]]))
	draw_rect(Rect2(sx0, sy + 10, sw, 2), Color(0, 0, 0, 0.35))
	var half: float = main.cam_rig.half_width(vw)
	var cwid: float = minf(2.0 * half / W * sw, sw)
	var cx0: float = sx0 + SimWrap.wrap(main.view_cam_x - half) / W * sw
	draw_rect(Rect2(cx0, sy - 2, cwid, 14), Color(1, 1, 1, 0.85), false, 1.5)
	if cx0 + cwid > sx0 + sw:
		draw_rect(Rect2(cx0 - sw, sy - 2, cwid, 14), Color(1, 1, 1, 0.85), false, 1.5)
	for b in S.buildings:
		if not b.alive:
			draw_rect(Rect2(sx0 + SimWrap.wrap(b.x) / W * sw, sy + 2, 1, 6), Color(0, 0, 0, 0.6))
	for f in S.fighters:
		var px: float = sx0 + SimWrap.wrap(f.x) / W * sw
		draw_circle(Vector2(px, sy + 5), 5.0, RenderLook.col(f.aura))
		draw_arc(Vector2(px, sy + 5), 5.0, 0.0, TAU, 16, Color.BLACK, 1.0)
		if f.hidden:
			_text("?", Vector2(px, sy - 4), 10, Color.WHITE, 0)


func _perf(vw: float) -> void:
	var p: Dictionary = main.perf_summary()
	var lines: Array = [
		"FPS %d   frame %.2f ms (p95 %.2f)" % [Engine.get_frames_per_second(), p.frame_ms, p.frame_p95],
		"sim tick %.3f ms   fx+cam %.3f ms   view update %.3f ms" % [p.tick_ms, p.fx_ms, p.view_ms],
		"draw calls %d   objects %d   particles %d" % [p.draws, p.objects, p.particles],
		"renderer %s   %s" % [p.renderer, p.adapter],
	]
	if main.dev_keys:
		lines.append(main.dials.line())
	var y: float = 132.0
	for l in lines:
		_text(l, Vector2(14, y), 11, RenderLook.col("#9fe8ff"), -1)
		y += 14.0


func _bar(x: float, y: float, w: float, h: float, frac: float, c: Color, right: bool) -> void:
	draw_rect(Rect2(x, y, w, h), Color(0, 0, 0, 0.55))
	var fw: float = w * clampf(frac, 0.0, 1.0)
	draw_rect(Rect2(x + w - fw if right else x, y, fw, h), c)
	draw_rect(Rect2(x + 0.5, y + 0.5, w - 1.0, h - 1.0), Color(1, 1, 1, 0.35), false, 1.0)


## align: -1 left, 0 centre, 1 right of pos.x; pos.y is the baseline.
func _text(s: String, pos: Vector2, fs: int, c: Color, align: int) -> void:
	var w: float = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var x: float = pos.x
	if align == 0:
		x -= w * 0.5
	elif align == 1:
		x -= w
	draw_string(font, Vector2(x, pos.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)
