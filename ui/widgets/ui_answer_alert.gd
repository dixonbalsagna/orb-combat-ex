class_name UiAnswerAlert
extends RefCounted
## The beam answer alert (docs/ui/beam-answer-alert.md; Game Design's ruling, docs/design/rule-of-cool-map.md section 5, rows 40 and 41). When a beam leaves a hand there is a window to answer, fire back or
## dodge, until the front arrives; the gathering before it is a warning. UI draws two of the alert families, both for the target only and both view only (the hash never sees them):
##   the SCREEN EDGE LINE: a thin steady line of the shooter's colour at the screen's edge on his side, with a small mark pointing inward (a shape as well as a colour);
##   the CAPTION: BEAM INCOMING (or BEAM CHARGING), the answers that are open as the player's own buttons and words, and a bar that runs down to arrival with a notch where the dodge opens.
## The shooter's glint, the air and light, the sound and the rumble are VFX's, Audio's and Controls'; this file also says what the player chose for them (`effective`).
## Nothing here fades, pulses or moves: a mark is drawn or it is not, and nothing is drawn over a fighter (a mark that would meet a body is not drawn).

const FAMILIES := ["alert_preset", "alert_edge", "alert_edge_width", "alert_caption", "alert_caption_size", "alert_caption_pos", "alert_early", "alert_which", "alert_glint", "alert_air", "alert_sound", "alert_sound_volume", "alert_rumble", "alert_rumble_strength"]

## The three sets. A row the player changes afterwards turns the set to Custom.
const PRESETS := {
	"calm": {"alert_edge": "off", "alert_edge_width": "medium", "alert_caption": true, "alert_caption_size": "medium", "alert_caption_pos": "bottom", "alert_early": true, "alert_which": "all", "alert_glint": "normal", "alert_air": "off", "alert_sound": true, "alert_sound_volume": "low", "alert_rumble": true, "alert_rumble_strength": "low"},
	"standard": {"alert_edge": "offscreen", "alert_edge_width": "medium", "alert_caption": false, "alert_caption_size": "medium", "alert_caption_pos": "side", "alert_early": false, "alert_which": "all", "alert_glint": "normal", "alert_air": "subtle", "alert_sound": true, "alert_sound_volume": "normal", "alert_rumble": true, "alert_rumble_strength": "medium"},
	"full": {"alert_edge": "always", "alert_edge_width": "thick", "alert_caption": true, "alert_caption_size": "medium", "alert_caption_pos": "side", "alert_early": true, "alert_which": "all", "alert_glint": "bright", "alert_air": "strong", "alert_sound": true, "alert_sound_volume": "loud", "alert_rumble": true, "alert_rumble_strength": "high"},
}
const WIDTH_PX := {"thin": 3.0, "medium": 6.0, "thick": 10.0}
const CAPTION_SCALE := {"small": 0.9, "medium": 1.15, "large": 1.7}   # Large is clearly larger (Accessibility): the words still follow Text size, and never go under the text floor
const MIN_LEVEL := {"all": 0, "charged": 1, "signature": 4}


static func suffix(slot: int) -> String:
	return "_p2" if SimInputData.pref_slot(slot) == 1 else ""


## What a player chose, one value per family, with Reduce flashing's limit applied: the strong air, the bright glint, the thick line and the loudest, hardest answers come down a step.
## The host (VFX, Audio, Controls) reads this through UiHud.alert_for(slot); UI reads it for the line and the caption.
static func effective(opts: Dictionary, slot: int) -> Dictionary:
	var sfx: String = suffix(slot)
	var out := {}
	for k in FAMILIES:
		out[k.trim_prefix("alert_")] = opts.get(k + sfx, null)
	if bool(opts.get("reduce_flashing", true)):
		if out["air"] == "strong":
			out["air"] = "subtle"
		if out["glint"] == "bright":
			out["glint"] = "normal"
		if out["edge_width"] == "thick":
			out["edge_width"] = "medium"
	return out


## Whether this window or gathering is one the player asked to be told of: its level against Which beams warn, and a gathering only with Early warning.
static func wanted(alert: Dictionary, eff: Dictionary) -> bool:
	if alert.is_empty():
		return false
	if str(alert["phase"]) == "warn":
		return str(eff.get("edge", "off")) != "off" or bool(eff.get("caption", false))   # a beam from the other fight: its level is not known, so Which beams does not filter it
	if str(alert["phase"]) == "charge" and not bool(eff.get("early", false)):
		return false
	return int(alert.get("level", 1)) >= int(MIN_LEVEL.get(str(eff.get("which", "all")), 0))


## RL-227: the edge line is never white, gold or red. A shooter whose colour is one of those gets a blue-violet line instead (the line says where he is by its place and its arrow; the colour is only a help).
static func safe_colour(c: Color) -> Color:
	var h: float = c.h
	var red: bool = (h < 0.045 or h > 0.945) and c.s > 0.45
	var gold: bool = h >= 0.08 and h <= 0.18 and c.s > 0.45
	var white: bool = c.s < 0.18 and c.v > 0.75
	if red or gold or white:
		return Color.from_hsv(0.66, 0.55, 0.95)
	return c


## The edge line's strength, 0 to 1: it ramps in over 6 ticks when the alert starts and out over the same when it ends (RL-227: never blinks, never faster than 6 ticks). Steady between.
static func line_alpha(alert: Dictionary) -> float:
	var ramp: float = 6.0 / 60.0
	var a_in: float = clampf(float(alert.get("age", 0.0)) / ramp, 0.0, 1.0)
	var a_out: float = 1.0
	if alert.has("end_t"):
		a_out = 1.0 - clampf(float(alert["end_t"]) / ramp, 0.0, 1.0)
	return minf(a_in, a_out)


## The line's colour for a beam from the other fight, whose shooter has no colour here: the blue-violet RL-227 falls back to (never white, gold or red).
static func outside_col() -> Color:
	return Color.from_hsv(0.66, 0.55, 0.95)


## Where a beam from the other fight comes from: "left" or "right" when the sim says it (dir -1 or +1), else 0 for both edges. The shooter is in the other fight, so he is taken to be off this screen.
static func side_hint(hint: String, an_t: Dictionary, vp: Vector2) -> Dictionary:
	var t_pos: Vector2 = an_t.get("pos", Vector2.ZERO)
	return {"dir": -1 if hint == "left" else (1 if hint == "right" else 0), "off": true, "y": t_pos.y if t_pos != Vector2.ZERO else vp.y * 0.5}


## Where the shooter is on this player's screen: +1 for the right edge, -1 for the left, and whether he is off screen. `an_t` and `an_s` are the target's and the shooter's anchors.
static func side(an_t: Dictionary, an_s: Dictionary, vp: Vector2, shooter_left: bool) -> Dictionary:
	var s_pos: Vector2 = an_s.get("pos", Vector2.ZERO)
	var t_pos: Vector2 = an_t.get("pos", Vector2.ZERO)
	var known: bool = s_pos != Vector2.ZERO and t_pos != Vector2.ZERO
	var off: bool = not known or not bool(an_s.get("visible", true)) or not Rect2(Vector2.ZERO, vp).has_point(s_pos)
	var dir: int = (1 if s_pos.x >= t_pos.x else -1) if known else (-1 if shooter_left else 1)
	return {"dir": dir, "off": off, "y": (t_pos.y if t_pos != Vector2.ZERO else vp.y * 0.5)}


## The line's rectangle at the screen's edge, level with the target and held inside the middle of the screen's height.
static func line_rect(lay: UiLayout, dir: int, y: float, eff: Dictionary) -> Rect2:
	var w: float = float(WIDTH_PX.get(str(eff.get("edge_width", "medium")), 6.0)) * maxf(lay.s, 0.75)
	var h: float = lay.vp.y * 0.34
	var cy: float = clampf(y, lay.vp.y * 0.28, lay.vp.y * 0.72)
	return Rect2(0.0 if dir < 0 else lay.vp.x - w, cy - h * 0.5, w, h)


## The caption's rectangle: on the shooter's edge, just inside the line, as wide as its words need; height one row of words and one of bar.
static func caption_rect(lay: UiLayout, dir: int, y: float, eff: Dictionary, label_w: float, glyph_row_w: float) -> Rect2:
	var sc: float = float(CAPTION_SCALE.get(str(eff.get("caption_size", "medium")), 1.0))
	var fs: int = UiText.px(18.0 * sc, lay.s)
	var w: float = maxf(label_w, glyph_row_w) + 24.0 * lay.s * sc
	var h: float = float(fs) * 2.0 + 44.0 * lay.s * sc
	if str(eff.get("caption_pos", "side")) == "bottom":
		# One fixed place, under the fight: centred, above the planet map's slot (or the strip, or the foot of the safe area).
		var floor_y: float = lay.ring.position.y if lay.ring.size.y > 0.0 else (lay.strip.position.y if lay.strip.size.y > 0.0 else lay.safe.end.y)
		return Rect2(lay.vp.x * 0.5 - w * 0.5, minf(floor_y, lay.safe.end.y) - 8.0 * lay.s - h, w, h)
	var line_w: float = float(WIDTH_PX.get(str(eff.get("edge_width", "medium")), 6.0)) * maxf(lay.s, 0.75)
	var cy: float = clampf(y, lay.safe.position.y + h * 0.5, lay.safe.end.y - h * 0.5)
	var x: float = lay.safe.position.x + line_w + 6.0 * lay.s if dir < 0 else lay.safe.end.x - line_w - 6.0 * lay.s - w
	return Rect2(x, cy - h * 0.5, w, h)


## How far the window has run, 0 to 1 of the way to arrival (the bar is 1 - this). A quarter at a time under reduced motion.
static func run_frac(alert: Dictionary, reduced: bool) -> float:
	var f: float = clampf(float(alert["age"]) / maxf(float(alert["dur"]), 0.001), 0.0, 1.0)
	if str(alert["phase"]) != "window":
		return 0.0
	return floorf(f * 4.0) / 4.0 if reduced else f


## Whether the dodge is open now: the last `dodge_from` ticks before arrival.
static func dodge_open(alert: Dictionary) -> bool:
	if str(alert["phase"]) != "window":
		return false
	var left_ticks: float = (float(alert["dur"]) - float(alert["age"])) * 60.0
	return left_ticks <= float(alert["dodge_from"])


## The caption's pieces: the title, and the answers that are open as [{word, action, open}]. A gathering has no answers yet.
static func pieces(alert: Dictionary) -> Dictionary:
	if str(alert["phase"]) == "warn":
		return {"title": UiData.t("prompt.alert_outside"), "answers": [{"word": UiData.t("prompt.alert_dodge"), "action": "dodge", "open": true}]}
	var charging: bool = str(alert["phase"]) == "charge"
	var answers: Array = []
	if not charging:
		answers.append({"word": UiData.t("prompt.alert_fire_back"), "action": "mode", "aim": "strike", "open": true})   # a beam is the energy button and the stick toward him: both from the player's own layout
		answers.append({"word": UiData.t("prompt.alert_dodge"), "action": "dodge", "open": dodge_open(alert)})
	return {"title": UiData.t("prompt.alert_charging" if charging else "prompt.alert_incoming"), "answers": answers}


## The redraw key: the side, the bar in 5% steps, the dodge zone, the phase and what is shown.
static func sig(alert: Dictionary, eff: Dictionary, d: Dictionary, reduced: bool) -> Array:
	return [str(alert["phase"]), int(d["dir"]), int(run_frac(alert, reduced) * 20.0), dodge_open(alert), bool(d["off"]), str(eff.get("edge")), str(eff.get("edge_width")), bool(eff.get("caption")), str(eff.get("caption_size")), str(eff.get("caption_pos")), int(float(d["y"]) / 4.0), reduced, int(line_alpha(alert) * 6.0), alert.has("end_t")]


## --- Split screen: a mark stays inside its own player's half (Accessibility: one mark per half; docs/accessibility/beam-alert-review.md) ---
## `sp` is Camera's split record (UiSplit). The half of slot 0 is the -n side of the divider, slot 1's the +n side. With no split record (one camera) none of this runs.

## The direction into this player's half, and how far from the divider's line a mark must stay.
static func _into(sp: Dictionary, slot: int) -> Vector2:
	var n: Vector2 = (sp["n"] as Vector2).normalized()
	return n if slot == 1 else -n


static func _clear_of_divider(sp: Dictionary, s: float) -> float:
	return float(sp.get("gap", 0.0)) * 0.5 + 4.0 * s


## The whole rectangle is in this player's half (and clear of the divider).
static func in_half(r: Rect2, sp: Dictionary, slot: int, s: float) -> bool:
	var into: Vector2 = _into(sp, slot)
	var c: Vector2 = sp["c"]
	var m: float = _clear_of_divider(sp, s) - 0.5
	for p in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
		if (p - c).dot(into) < m:
			return false
	return true


## Move a rectangle into this player's half: across when the halves are left and right, up or down when they are one above the other. Rect2() when it cannot fit there on the screen.
static func into_half(r: Rect2, sp: Dictionary, slot: int, lay: UiLayout) -> Rect2:
	var into: Vector2 = _into(sp, slot)
	var c: Vector2 = sp["c"]
	var m: float = _clear_of_divider(sp, lay.s)
	var out: Rect2 = r
	if absf(into.x) >= absf(into.y):
		# the nearest x the divider allows at both the rectangle's top and bottom
		var x_top: float = c.x + (m - (r.position.y - c.y) * into.y) / into.x
		var x_bot: float = c.x + (m - (r.end.y - c.y) * into.y) / into.x
		if into.x > 0.0:
			out.position.x = maxf(r.position.x, maxf(x_top, x_bot))
		else:
			out.position.x = minf(r.position.x, minf(x_top, x_bot) - r.size.x)
	else:
		var y_l: float = c.y + (m - (r.position.x - c.x) * into.x) / into.y
		var y_r: float = c.y + (m - (r.end.x - c.x) * into.x) / into.y
		if into.y > 0.0:
			out.position.y = maxf(r.position.y, maxf(y_l, y_r))
		else:
			out.position.y = minf(r.position.y, minf(y_l, y_r) - r.size.y)
	if out.position.x < -0.5 or out.position.y < -0.5 or out.end.x > lay.vp.x + 0.5 or out.end.y > lay.vp.y + 0.5 or not in_half(out, sp, slot, lay.s):
		return Rect2()
	return out


## The edge line in split screen: at the edge of this player's own half on the shooter's side. Against the divider it follows the divider's lean; where the shooter's side is the screen's edge, or the halves are one above the
## other, it stands upright at that edge, shorter when a half is low. Four corners (top left, top right, bottom right, bottom left), or none when it cannot fit.
static func split_line_shape(lay: UiLayout, dir: int, y: float, eff: Dictionary, sp: Dictionary, slot: int) -> PackedVector2Array:
	var base: Rect2 = line_rect(lay, dir, y, eff)
	var into: Vector2 = _into(sp, slot)
	var c: Vector2 = sp["c"]
	var m: float = _clear_of_divider(sp, lay.s)
	var w: float = base.size.x
	var upright: bool = absf(into.x) >= absf(into.y)
	for k in [1.0, 0.7, 0.45, 0.25]:
		var r := Rect2(base.position.x, base.get_center().y - base.size.y * k * 0.5, w, base.size.y * k)
		if upright and int(signf(-into.x)) == dir:
			var xs: Array = []
			for yy in [r.position.y, r.end.y]:
				var xd: float = c.x + (m - (yy - c.y) * into.y) / into.x
				xs.append(xd - w if into.x < 0.0 else xd)
			if minf(float(xs[0]), float(xs[1])) >= -0.5 and maxf(float(xs[0]), float(xs[1])) + w <= lay.vp.x + 0.5:
				return PackedVector2Array([Vector2(xs[0], r.position.y), Vector2(float(xs[0]) + w, r.position.y), Vector2(float(xs[1]) + w, r.end.y), Vector2(xs[1], r.end.y)])
		var placed: Rect2 = into_half(r, sp, slot, lay)
		if placed.size.x > 0.0:
			return PackedVector2Array([placed.position, Vector2(placed.end.x, placed.position.y), placed.end, Vector2(placed.position.x, placed.end.y)])
	return PackedVector2Array()


## The strip's x on one of its long sides at a height (side 0 the left, 1 the right).
static func _strip_x(q: PackedVector2Array, side: int, y: float) -> float:
	var top: Vector2 = q[0] if side == 0 else q[1]
	var bot: Vector2 = q[3] if side == 0 else q[2]
	return lerpf(top.x, bot.x, (y - top.y) / maxf(bot.y - top.y, 0.001))


## Whether the strip meets a body (looked at in slices, so a leaning line does not claim the whole box around it).
static func _strip_meets(q: PackedVector2Array, bodies: Array) -> bool:
	for i in range(6):
		var ya: float = lerpf(q[0].y, q[3].y, i / 6.0)
		var yb: float = lerpf(q[0].y, q[3].y, (i + 1) / 6.0)
		var x0: float = minf(_strip_x(q, 0, ya), _strip_x(q, 0, yb))
		var x1: float = maxf(_strip_x(q, 1, ya), _strip_x(q, 1, yb))
		if _meets(Rect2(x0, ya, x1 - x0, yb - ya), bodies):
			return true
	return false


## How far the arrow reaches in from the line.
static func _arrow_len(line_w: float, s: float) -> float:
	return line_w * 2.2 + 8.0 * s


## The caption in split screen: beside the line (or centred in this half for the bottom place), wholly in this half. Rect2() when it cannot fit.
static func split_caption_rect(lay: UiLayout, dir: int, y: float, eff: Dictionary, label_w: float, glyph_row_w: float, sp: Dictionary, slot: int) -> Rect2:
	var r: Rect2 = caption_rect(lay, dir, y, eff, label_w, glyph_row_w)
	if str(eff.get("caption_pos", "side")) == "bottom":
		var into: Vector2 = _into(sp, slot)
		var c: Vector2 = sp["c"]
		if absf(into.x) >= absf(into.y):
			var edge: float = c.x - (r.get_center().y - c.y) * into.y / into.x   # the divider's x at the caption's row
			r.position.x = ((edge + lay.vp.x) * 0.5 if into.x > 0.0 else edge * 0.5) - r.size.x * 0.5
	else:
		var q: PackedVector2Array = split_line_shape(lay, dir, y, eff, sp, slot)
		if not q.is_empty() and dir != 0:
			var gap: float = _arrow_len(q[1].x - q[0].x, lay.s) + 6.0 * lay.s   # clear of the arrow
			var my: float = r.get_center().y
			r.position.x = _strip_x(q, 1, my) + gap if dir < 0 else _strip_x(q, 0, my) - gap - r.size.x
	r.position.x = clampf(r.position.x, lay.safe.position.x, maxf(lay.safe.position.x, lay.safe.end.x - r.size.x))
	var out: Rect2 = into_half(r, sp, slot, lay)
	if str(eff.get("caption_pos", "side")) != "bottom" and dir != 0:
		# A half too narrow for the box beside the line puts it at the half's bottom place, never over the arrow.
		var q2: PackedVector2Array = split_line_shape(lay, dir, y, eff, sp, slot)
		if not q2.is_empty() and out.size.x > 0.0:
			var my2: float = (q2[0].y + q2[3].y) * 0.5
			var alen: float = _arrow_len(q2[1].x - q2[0].x, lay.s)
			var bx: float = _strip_x(q2, 1 if dir < 0 else 0, my2)
			if out.intersects(Rect2(bx if dir < 0 else bx - alen, my2 - alen * 0.6, alen, alen * 1.2)):
				var low: Dictionary = eff.duplicate()
				low["caption_pos"] = "bottom"
				return split_caption_rect(lay, dir, y, low, label_w, glyph_row_w, sp, slot)
	return out


## The caption as draw() lays it: its words, its answers' glyphs and how wide its two lines are.
static func caption_parts(lay: UiLayout, alert: Dictionary, eff: Dictionary, preset: String, slot: int, device: String) -> Dictionary:
	var p: Dictionary = pieces(alert)
	var sc: float = float(CAPTION_SCALE.get(str(eff.get("caption_size", "medium")), 1.0))
	var fs: int = UiText.px(18.0 * sc, lay.s)
	var gh: float = maxf(20.0 * lay.s * sc, 16.0)
	var title: String = str(p["title"])
	var title_w: float = UiText.width(title, fs)
	var row_w: float = 0.0
	var rows: Array = []
	for a in p["answers"]:
		var fam: String = device if device != "" else "kbd"
		var specs: Array = UiGlyphs.specs_for(str(a["action"]), fam, slot, "neutral", preset)
		if a.has("aim") and UiData.feature("right_hand") and UiGlyphs.bound(preset, str(a["aim"]), slot):
			specs = specs + [{"kind": "plus", "label": "+"}] + UiGlyphs.specs_for(str(a["aim"]), fam, slot, "neutral", preset)
		var sw := 0.0
		for sp in specs:
			sw += UiGlyphs.width_spec(sp, gh) + gh * 0.08
		rows.append({"a": a, "specs": specs, "sw": sw})
		row_w += sw + UiText.width(str(a["word"]), fs) + 14.0 * lay.s * sc
	return {"sc": sc, "fs": fs, "gh": gh, "title": title, "title_w": title_w, "rows": rows, "row_w": row_w}


## Where draw() puts the caption, for what must keep off it: Rect2() when this alert has none. (draw() also leaves it out where a fighter is.)
static func caption_box(lay: UiLayout, alert: Dictionary, eff: Dictionary, d: Dictionary, preset: String, slot: int, device: String, split: Dictionary = {}) -> Rect2:
	if not bool(eff.get("caption", false)) or alert.has("end_t"):
		return Rect2()
	var cp: Dictionary = caption_parts(lay, alert, eff, preset, slot, device)
	var dir: int = int(d["dir"])
	var cr: Rect2 = caption_rect(lay, dir, float(d["y"]), eff, float(cp["title_w"]), float(cp["row_w"])) if split.is_empty() else split_caption_rect(lay, dir, float(d["y"]), eff, float(cp["title_w"]), float(cp["row_w"]), split, slot)
	if cr.size.x <= 0.0 and str(eff.get("caption_size", "medium")) != "small":
		var small: Dictionary = eff.duplicate()
		small["caption_size"] = "small"
		return caption_box(lay, alert, small, d, preset, slot, device, split)
	return cr


## Draw the line and the caption for a target. `bodies` are the fighters' torso boxes (UiHints.body_box): a mark that would meet one is not drawn.
static func draw(ci: CanvasItem, lay: UiLayout, alert: Dictionary, eff: Dictionary, d: Dictionary, shooter_col: Color, bodies: Array, reduced: bool, preset: String, slot: int, device: String, split: Dictionary = {}) -> void:
	var dir: int = int(d["dir"])
	var edge_mode: String = str(eff.get("edge", "offscreen"))
	var show_line: bool = edge_mode == "always" or (edge_mode == "offscreen" and bool(d["off"]))
	var la: float = line_alpha(alert)
	if show_line and la > 0.0:
		shooter_col = Color(safe_colour(shooter_col), la)
		for dd in ([-1, 1] if dir == 0 else [dir]):   # dir 0 (a beam from the other fight with no side said): the line on both edges, and no arrow
			if not split.is_empty():
				_draw_split_line(ci, lay, split_line_shape(lay, dd, float(d["y"]), eff, split, slot), dd, dir != 0, shooter_col, la, bodies)
				continue
			var lr: Rect2 = line_rect(lay, dd, float(d["y"]), eff)
			if _meets(lr, bodies):
				continue
			var back := Color(0.04, 0.05, 0.08, 0.9 * la)
			var wpx: float = lr.size.x
			ci.draw_rect(Rect2(lr.position - Vector2(2.0, 2.0), lr.size + Vector2(4.0, 4.0)), back)
			ci.draw_rect(lr, shooter_col)
			if dir == 0:
				continue
			# A small mark pointing inward, level with the middle of the line: the direction is a shape as well as a place.
			var tip: float = wpx * 2.2 + 8.0 * lay.s
			var mid: Vector2 = lr.get_center()
			var base_x: float = lr.end.x if dd < 0 else lr.position.x
			var sgn: float = 1.0 if dd < 0 else -1.0
			var tri := PackedVector2Array([Vector2(base_x, mid.y - tip * 0.6), Vector2(base_x + sgn * tip, mid.y), Vector2(base_x, mid.y + tip * 0.6)])
			ci.draw_colored_polygon(tri, shooter_col)
			ci.draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2]]), back, 2.0, true)
	if not bool(eff.get("caption", false)) or alert.has("end_t"):
		return   # the caption goes the moment the window ends; only the line ramps out
	var cp: Dictionary = caption_parts(lay, alert, eff, preset, slot, device)
	var sc: float = cp["sc"]
	var fs: int = cp["fs"]
	var gh: float = cp["gh"]
	var title: String = cp["title"]
	var title_w: float = cp["title_w"]
	var row_w: float = cp["row_w"]
	var rows: Array = cp["rows"]
	var cr: Rect2 = caption_rect(lay, dir, float(d["y"]), eff, title_w, row_w) if split.is_empty() else split_caption_rect(lay, dir, float(d["y"]), eff, title_w, row_w, split, slot)
	if cr.size.x <= 0.0 and str(eff.get("caption_size", "medium")) != "small":
		# A half too narrow for the chosen size takes the small caption rather than none.
		var small: Dictionary = eff.duplicate()
		small["caption_size"] = "small"
		small["edge"] = "off"   # the line is drawn already
		draw(ci, lay, alert, small, d, shooter_col, bodies, reduced, preset, slot, device, split)
		return
	if cr.size.x <= 0.0 or _meets(cr, bodies):
		return
	var pad: float = 10.0 * lay.s * sc
	UiIcons.rrect(ci, cr, 8.0 * lay.s, Color(UiLook.col(UiLook.SCRIM), 0.92), Color(UiLook.col(UiLook.EDGE), 0.9), 2.0)   # a solid backing plate, so it reads on any sky
	UiText.draw(ci, title, Vector2(cr.position.x + pad, cr.position.y + pad + UiText.ascent(fs)), fs, Color(UiLook.col(UiLook.INK)), -1)
	var x: float = cr.position.x + pad
	var y: float = cr.position.y + pad + float(fs) * 1.3 + gh * 0.5
	for r in rows:
		var open: bool = bool(r["a"]["open"])
		var al: float = 1.0 if open else 0.45   # the dodge reads as not yet until its zone (a steady change, not a flash)
		var gx: float = x
		for sp in r["specs"]:
			gx += UiGlyphs.draw_spec(ci, sp, Vector2(gx, y), gh, al, true) + gh * 0.08
		UiText.draw(ci, str(r["a"]["word"]), Vector2(gx + 4.0 * lay.s, y - UiText.height(fs) * 0.5 + UiText.ascent(fs)), fs, Color(UiLook.col(UiLook.INK), al), -1)
		x += float(r["sw"]) + UiText.width(str(r["a"]["word"]), fs) + 14.0 * lay.s * sc
	# The bar: what is left of the window, with a notch where the dodge opens.
	if str(alert["phase"]) == "window":
		var bar := Rect2(cr.position.x + pad, cr.end.y - pad - 7.0 * lay.s * sc, cr.size.x - pad * 2.0, 7.0 * lay.s * sc)
		ci.draw_rect(bar, Color(1, 1, 1, 0.18))
		var left: float = 1.0 - run_frac(alert, reduced)
		ci.draw_rect(Rect2(bar.position, Vector2(bar.size.x * left, bar.size.y)), Color(UiLook.col(UiLook.INK)))
		var zone: float = clampf(float(alert["dodge_from"]) / 60.0 / maxf(float(alert["dur"]), 0.001), 0.0, 1.0)
		var nx: float = bar.position.x + bar.size.x * zone
		ci.draw_line(Vector2(nx, bar.position.y - 4.0 * lay.s), Vector2(nx, bar.end.y + 4.0 * lay.s), Color(UiLook.col(UiLook.EDGE)), 2.0)


## The split screen's line: the same plate, colour and inward arrow as the one at the screen's edge, on the strip's four corners.
static func _draw_split_line(ci: CanvasItem, lay: UiLayout, q: PackedVector2Array, dd: int, arrow: bool, col: Color, la: float, bodies: Array) -> void:
	if q.is_empty() or _strip_meets(q, bodies):
		return
	var back := Color(0.04, 0.05, 0.08, 0.9 * la)
	ci.draw_colored_polygon(PackedVector2Array([q[0] + Vector2(-2, -2), q[1] + Vector2(2, -2), q[2] + Vector2(2, 2), q[3] + Vector2(-2, 2)]), back)
	ci.draw_colored_polygon(q, col)
	if not arrow:
		return
	var side: int = 1 if dd < 0 else 0   # the strip's inner side
	var my: float = (q[0].y + q[3].y) * 0.5
	var base_x: float = _strip_x(q, side, my)
	var tip: float = _arrow_len(q[1].x - q[0].x, lay.s)
	var sgn: float = 1.0 if dd < 0 else -1.0
	var tri := PackedVector2Array([Vector2(base_x, my - tip * 0.6), Vector2(base_x + sgn * tip, my), Vector2(base_x, my + tip * 0.6)])
	ci.draw_colored_polygon(tri, col)
	ci.draw_polyline(tri, back, 2.0, true)


static func _meets(r: Rect2, bodies: Array) -> bool:
	for b in bodies:
		if r.intersects(b):
			return true
	return false
