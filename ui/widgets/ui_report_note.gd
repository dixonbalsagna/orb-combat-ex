extends RefCounted
## The report notice (features.json report_notice; docs/ui/lan-report.md): "Report saved", or that it was not, on a small plate of its own at the foot or the top of the
## screen. It is never put over a fighter or a HUD box: the HUD says what is drawn, and this picks a place among them. It comes and goes as a clean cut, with no fade and
## no pulse, and a tick or a cross and the words carry it, never the colour alone.
## No class_name: the HUD and the check preload it.

const SHOW_S := 6.0        # seconds on the screen for "saved": 4 was missed in play (Orb, 1 January 2027)
const SHOW_BAD_S := 6.0    # ... and for a report that was not saved
const CUE_SAVED := "saved"          # the menu sounds that come with the notice (Audio's, audio/data/scene_cues.json `menu`);
const CUE_NOT_SAVED := "not_saved"  # ... a name not there plays nothing
const WAIT_S := 20.0       # with no clear place for this long in all, it is given up
const SLACK := 24.0        # px (scaled) a new place keeps beyond what it stands clear of, so a body that trembles there does not move it again
const FS := 36.0
const HALF_LEAST := 20.0   # in a split it keeps to one half only where that half is at least this many smallest-text sizes wide


## The plate's size and lines for `text` at scale s, no wider than max_w: the text steps down to the floor before a long file name loses its middle.
static func plan(text: String, s: float, max_w: float) -> Dictionary:
	var pad: float = maxf(10.0 * s, 7.0)
	var fs: int = UiText.px(FS, s)
	var least: int = UiText.px(1.0, s)
	var lines := PackedStringArray()
	var icon := 0.0
	var room := 0.0
	var widest := 0.0
	while true:
		icon = float(fs) * 1.3
		room = max_w - 3.0 * pad - icon
		lines = _lines(text, fs, room)
		widest = 0.0
		for line in lines:
			widest = maxf(widest, UiText.width(line, fs))
		if widest <= room or fs <= least:
			break
		fs -= 1
	if widest > room:
		widest = 0.0
		for i in range(lines.size()):
			lines[i] = _elide(lines[i], fs, room)
			widest = maxf(widest, UiText.width(lines[i], fs))
	var lh: float = float(fs) * 1.3
	return {"size": Vector2(ceilf(widest + icon + 3.0 * pad), ceilf(2.0 * pad + lh * float(lines.size()))), "lines": lines, "fs": fs, "lh": lh, "pad": pad, "icon": icon}


## One line where it fits; else "Report saved: <file>" breaks at the colon, and each part wraps on its spaces.
static func _lines(text: String, fs: int, room: float) -> PackedStringArray:
	if UiText.width(text, fs) <= room:
		return PackedStringArray([text])
	var cut: int = text.find(": ")
	var parts: Array = [text] if cut < 0 else [text.substr(0, cut), text.substr(cut + 2)]
	var out := PackedStringArray()
	for part in parts:
		for line in UiText.wrap(str(part), fs, room):
			out.append_array(_break_name(line, fs, room))
	return out


## A file name is one word and wider than a small screen's plate: it goes on to the next line after a hyphen, whole, before any size is given up.
static func _break_name(line: String, fs: int, room: float) -> PackedStringArray:
	if UiText.width(line, fs) <= room:
		return PackedStringArray([line])
	var out := PackedStringArray()
	var held := ""
	var bits: PackedStringArray = line.split("-")
	for i in range(bits.size()):
		var bit: String = bits[i] + ("-" if i < bits.size() - 1 else "")
		if held != "" and UiText.width(held + bit, fs) > room:
			out.append(held)
			held = ""
		held += bit
	if held != "":
		out.append(held)
	return out


static func _elide(line: String, fs: int, room: float) -> String:
	if UiText.width(line, fs) <= room:
		return line
	var keep: int = line.length() - 1
	while keep > 2:
		var cut: String = line.left((keep + 1) >> 1) + "..." + line.right(keep >> 1)
		if UiText.width(cut, fs) <= room:
			return cut
		keep -= 1
	return "..."


## The room across: between the two plates' columns (the whole safe width on a phone held upright).
static func span(lay: UiLayout) -> Vector2:
	if lay.portrait:
		return Vector2(lay.safe.position.x, lay.safe.end.x)
	var gap: float = 12.0 * lay.s
	var a: Rect2 = lay.plate[0]
	var b: Rect2 = lay.plate[1]
	return Vector2(minf(a.end.x, b.end.x) + gap, maxf(a.position.x, b.position.x) - gap)


## The places it may stand, best first: the foot of the screen (over the ring, then over the speech lanes), the top under the damage chip, under the banner, the two edges; in the
## middle first, then at either side. With all of those taken, any height between the foot and the damage chip, from the foot up: a large plate is wide, and one fighter in the middle
## column blocks all three places across.
## `split` is Camera's record while the divider is up ({} in one picture): then the places wholly in the asker's pane come first, then the other's, and none across the line.
static func places(lay: UiLayout, sz: Vector2, split: Dictionary, slot: int) -> Array:
	var gap: float = 12.0 * lay.s
	var band: Vector2 = span(lay)
	var low: float = lay.bark[0].position.y if lay.portrait else (lay.ring.position.y if lay.ring.size.y > 0.0 else lay.strip.position.y)
	var ys: Array = [low - gap - sz.y]
	if not lay.portrait and lay.bark[0].size.y > 0.0:
		ys.append(lay.bark[0].position.y - maxf(gap, SLACK * lay.s) - 1.0 - sz.y)   # a wide plate meets the speech lanes on the lowest row
	ys.append_array([lay.damage_chip.end.y + gap, lay.read_slot.end.y + gap, maxf(4.0 * lay.s, lay.safe.position.y - sz.y - gap), lay.vp.y - sz.y - 4.0 * lay.s])
	var rise: float = maxf(sz.y * 0.5, 4.0)
	var up: float = low - gap - sz.y - rise
	while up > lay.damage_chip.end.y + gap:
		ys.append(up)
		up -= rise
	var xs: Array = [lay.vp.x * 0.5 - sz.x * 0.5, band.x, band.y - sz.x]
	var halves: bool = split.get("c") is Vector2 and split.get("n") is Vector2
	if halves and not lay.portrait:
		var left: float = (band.x + lay.vp.x * 0.5) * 0.5 - sz.x * 0.5
		var right: float = (lay.vp.x * 0.5 + band.y) * 0.5 - sz.x * 0.5
		xs = [left, right, xs[0]]
	var all: Array = []
	for x in xs:
		for y in ys:
			var r := Rect2(Vector2(float(x), float(y)).floor(), sz)
			if Rect2(Vector2.ZERO, lay.vp).encloses(r):
				all.append(r)
	if not halves:
		return all
	var mine: Array = []
	var theirs: Array = []
	for r in all:
		var pane: int = _pane(r, split["c"], split["n"])
		if pane == slot:
			mine.append(r)
		elif pane >= 0:
			theirs.append(r)
	var out: Array = mine + theirs
	return all if out.is_empty() else out


## Which pane a rect stands wholly in (0 or 1), or -1 when the divider crosses it.
static func _pane(r: Rect2, c: Vector2, n: Vector2) -> int:
	var b := 0
	for p in [r.position, Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), r.end]:
		b += 1 if UiLayout.pane_of(p, c, n) else 0
	return 0 if b == 0 else (1 if b == 4 else -1)


static func clear_of(r: Rect2, boxes: Array, grow: float = 0.0) -> bool:
	for b in boxes:
		var q: Rect2 = b
		if q.size.x > 0.0 and q.size.y > 0.0 and r.intersects(q.grow(grow)):
			return false
	return true


## The place to stand: where it is while that is still one of the places and clear; else the first clear by the slack; else the first clear at all; else none (Rect2()).
static func pick(list: Array, boxes: Array, at: Rect2, slack: float) -> Rect2:
	if at.size.x > 0.0 and list.has(at) and clear_of(at, boxes):
		return at
	for g in [slack, 0.0]:
		for r in list:
			if clear_of(r, boxes, float(g)):
				return r
	return Rect2()


static func draw(ci: CanvasItem, p: Dictionary, at: Rect2, ok: bool, s: float) -> void:
	var mark := Color(UiLook.col(UiLook.INK if ok else UiLook.WARN))
	UiIcons.rrect(ci, at, 10.0 * s, Color(UiLook.col(UiLook.SCRIM), 0.95), mark, maxf(3.0, 4.0 * s))
	var pad: float = p["pad"]
	var icon: float = p["icon"]
	var fs: int = p["fs"]
	var lh: float = p["lh"]
	var c := Vector2(at.position.x + pad + icon * 0.5, at.get_center().y)
	var r: float = icon * 0.4
	var w: float = maxf(2.5, r * 0.32)
	if ok:
		ci.draw_polyline(PackedVector2Array([c + Vector2(-r, 0.0), c + Vector2(-r * 0.25, r * 0.7), c + Vector2(r, -r * 0.75)]), mark, w, true)
	else:
		ci.draw_line(c + Vector2(-r, -r) * 0.8, c + Vector2(r, r) * 0.8, mark, w, true)
		ci.draw_line(c + Vector2(-r, r) * 0.8, c + Vector2(r, -r) * 0.8, mark, w, true)
	UiText.no_outline = true
	var y: float = at.position.y + pad + lh * 0.5 + float(fs) * 0.35
	for line in p["lines"]:
		UiText.draw(ci, str(line), Vector2(at.position.x + pad * 2.0 + icon, y), fs, Color(UiLook.col(UiLook.INK)), -1)
		y += lh
	UiText.no_outline = false
