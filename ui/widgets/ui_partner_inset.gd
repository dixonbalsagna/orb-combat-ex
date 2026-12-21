class_name UiPartnerInset
extends RefCounted
## The partner inset's frame (Game Design rulings 2026-12-20 section 8; Camera's strip kind `partner`, docs/camera/partner-inset-plan.md): your partner's name in a plate, and your own binding for Up
## on the strip's edge. The strip, its wipe and its border (the partner's lane colour, from UiHud.lane_colors) are Camera's and Rendering's; this is what UI adds on top.
## It reads the strip's frame (SplitRig._panel_frame: kind, open, rect, slant and, for this kind, partner_slot, moment, up_hold and `end`, the end of the strip nearer the partner, -1 left, 1 right) and
## writes nothing. It never fades or slides: it is there when the strip is fully open and gone when it is not.

const MIN_FS := 14                # a plate-style label of at least 14 px, which follows Text size (Accessibility's read M8)
const OPEN_AT := 0.95             # the strip's wipe is nearly done: the plate comes with a cut, never a fade


## Whether this frame is a partner inset that is open enough to carry the plate.
static func shown(frame: Dictionary) -> bool:
	return not frame.is_empty() and str(frame.get("kind", "")) == "partner" and float(frame.get("open", 0.0)) >= OPEN_AT and frame.has("rect") and int(frame.get("partner_slot", -1)) >= 0


## Where the pieces go, in screen pixels. `name` is the partner's name, `up_w` the width of the Up glyph at the chip's height (0 for no chip: hints are off, or Up is not bound),
## `word` the chip's word. The plate sits in the top corner at the strip's end nearer the partner, the chip in the bottom corner of the same end, both inside the slanted ends and clear
## of the middle where the partner is filmed. {plate, chip, fs, fits}; chip is an empty Rect2 when there is none.
static func plan(frame: Dictionary, name: String, s: float, up_w: float, word: String) -> Dictionary:
	var rect: Rect2 = frame["rect"]
	var slant: float = absf(float(frame.get("slant", 0.0)))
	var end: int = -1 if int(frame.get("end", 1)) < 0 else 1
	var fs: int = maxi(MIN_FS, UiText.px(15.0, s))
	var pad: float = 8.0 * s
	var margin: float = 6.0 * s
	var ph: float = UiText.height(fs) + 6.0 * s
	var pw: float = UiText.width(name, fs) + 2.0 * pad
	var plate := Rect2(0.0, rect.position.y + margin, pw, ph)
	var chip := Rect2()
	if up_w > 0.0:
		var cw: float = pad + up_w + 6.0 * s + UiText.width(word, fs) + pad
		chip = Rect2(0.0, rect.end.y - margin - ph, cw, ph)
	var x_left: float = rect.position.x + slant + margin
	var x_right: float = rect.end.x - slant - margin
	plate.position.x = x_left if end < 0 else x_right - plate.size.x
	if chip.size.x > 0.0:
		chip.position.x = x_left if end < 0 else x_right - chip.size.x
	var inner := Rect2(rect.position.x + slant, rect.position.y, maxf(rect.size.x - 2.0 * slant, 0.0), rect.size.y)
	var mid_free: float = rect.size.x * 0.30   # the middle 40 per cent is where the shot holds the partner
	var fits: bool = inner.encloses(plate) and (chip.size.x <= 0.0 or (inner.encloses(chip) and not plate.intersects(chip)))
	fits = fits and plate.size.x <= mid_free + slant and (chip.size.x <= 0.0 or chip.size.x <= mid_free + slant)
	return {"plate": plate, "chip": chip, "fs": fs, "fits": fits}


## Draw the plate and the chip. `lane` is the partner's lane colour (the plate's border: colour is never the only cue, the name is the other), `specs` the glyph specs of the Up binding
## (UiGlyphs.group_specs), `held` that a tap of Up is keeping the strip open (the chip's border thickens).
static func draw(ci: CanvasItem, frame: Dictionary, name: String, lane: Color, specs: Array, word: String, s: float, held: bool) -> void:
	var up_h: float = float(maxi(MIN_FS, UiText.px(15.0, s)))
	var up_w: float = 0.0
	for i in range(specs.size()):
		up_w += UiGlyphs.width_spec(specs[i], up_h) + (up_h * 0.08 if i < specs.size() - 1 else 0.0)
	var p: Dictionary = plan(frame, name, s, up_w, word)
	var fs: int = int(p["fs"])
	var ink := Color(UiLook.col(UiLook.INK))
	var edge: float = maxf(2.0, 2.5 * s)
	UiText.no_outline = true
	var plate: Rect2 = p["plate"]
	UiIcons.rrect(ci, plate, plate.size.y * 0.3, Color(UiLook.col(UiLook.SCRIM), 0.92), lane, edge)
	UiText.draw(ci, name, Vector2(plate.get_center().x, plate.position.y + (plate.size.y - UiText.height(fs)) * 0.5 + UiText.ascent(fs)), fs, ink, 0)
	var chip: Rect2 = p["chip"]
	if chip.size.x > 0.0:
		UiIcons.rrect(ci, chip, chip.size.y * 0.3, Color(UiLook.col(UiLook.SCRIM), 0.92), Color(UiLook.col(UiLook.EDGE), 0.9), edge * (1.8 if held else 1.0))
		var x: float = chip.position.x + 8.0 * s
		var cy: float = chip.get_center().y
		for i in range(specs.size()):
			x += UiGlyphs.draw_spec(ci, specs[i], Vector2(x, cy), up_h, 1.0, true) + (up_h * 0.08 if i < specs.size() - 1 else 0.0)
		UiText.draw(ci, word, Vector2(x + 6.0 * s + UiText.width(word, fs) * 0.5, chip.position.y + (chip.size.y - UiText.height(fs)) * 0.5 + UiText.ascent(fs)), fs, ink, 0)
	UiText.no_outline = false


## The whole thing as one small value, for a layer's signature: it changes only when something drawn does.
static func sig(frame: Dictionary, name: String, slot: int, held: bool, hints_on: bool, text_mult: float) -> Variant:
	if not shown(frame):
		return null
	var r: Rect2 = frame["rect"]
	return [int(r.position.x), int(r.position.y), int(r.size.x), int(r.size.y), int(float(frame.get("slant", 0.0))), int(frame.get("end", 1)), name, slot, held, hints_on, int(text_mult * 100.0)]
