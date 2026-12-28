class_name UiStartsSheet
extends RefCounted
## The sheet "Where the fight starts" (docs/ui/pick-your-ground.md section 2): the planet's size, then the tiles three across (Surprise me and every kind, each in
## a place of its own: empty until it is found), the lit one's line under them, and Back and Pick. An opaque screen of its own; it appears and goes in one cut.

const IMG := "res://ui/data/img/rock/%s.png"
const PIC := {"lava field": "lava", "rift": "rift", "folded range": "folded", "worn range": "worn", "old high ground": "old", "old sea bed": "bed", "beds": "river"}
## Art's base tone for each kind (art/concepts/broken-ground/rock-kinds.json): the Surprise tile's bands, and a tile whose picture will not load.
const TONE := {"lava field": "#38312e", "rift": "#5e3552", "folded range": "#546199", "worn range": "#a8834c", "old high ground": "#d0a39d", "old sea bed": "#e9e4bd", "beds": "#ab4122"}
const COLS := 3
static var _tex: Dictionary = {}


static func picture(kind: String) -> Texture2D:
	if not PIC.has(kind):
		return null
	if not _tex.has(kind):
		var path: String = IMG % PIC[kind]
		_tex[kind] = load(path) if ResourceLoader.exists(path) else null
	return _tex[kind]


## st: {tiles, states (each tile "found", "pending" or "absent"), choice, kinds (the planet's, once all are known), focus (0 the size row, then 1.. the tiles), line, note, size (its label, "" with one size), device, style, safe}.
static func plan(vp: Vector2, s: float, dp: float, st: Dictionary) -> Dictionary:
	var cs: float = maxf(s, 0.3)
	var tm: float = maxf(44.0 * maxf(dp, 1.0), 62.0 * cs)
	var area := Rect2(Vector2(vp.x * 0.075, vp.y * 0.04), Vector2(vp.x * 0.85, vp.y * 0.92))
	var sf = st.get("safe", Rect2())
	if sf is Rect2 and (sf as Rect2).size.x > 1.0 and (sf as Rect2).size.y > 1.0:
		area = (sf as Rect2).intersection(area)
	var fs_t: int = UiText.px(44.0, cs)
	var fs: int = UiText.px(27.0, cs)
	var lh: float = UiText.height(fs) * 1.3
	var gap: float = maxf(minf(vp.y * 0.02, area.size.x * 0.025), 4.0)
	var items: Array = []
	var y: float = area.position.y
	var title := Vector2(area.position.x, y)
	y += UiText.height(fs_t) * 1.25 + gap
	var tiles: Array = st.get("tiles", [])
	var focus: int = int(st.get("focus", 1))
	var size_text: String = str(st.get("size", ""))
	var size_row := Rect2()
	if size_text != "":
		size_row = Rect2(area.position.x, y, area.size.x, maxf(tm * 0.8, lh * 1.5))
		var third: float = size_row.size.x / 3.0
		items.append({"id": "size", "part": "row", "value": 1, "rect": Rect2(size_row.position, Vector2(third * 2.0, size_row.size.y))})
		items.append({"id": "size", "part": "left", "value": -1, "rect": Rect2(size_row.position.x + third * 2.0, size_row.position.y, third * 0.5, size_row.size.y)})
		items.append({"id": "size", "part": "right", "value": 1, "rect": Rect2(size_row.position.x + third * 2.5, size_row.position.y, third * 0.5, size_row.size.y)})
		y = size_row.end.y + gap
	# The foot: the lit tile's line and the planet's note at the left, the two buttons at the right.
	var bw: float = minf(maxf(UiText.width(UiData.t("prompt.start_pick"), fs), UiText.width(UiData.t("prompt.start_back"), fs)) + tm * 1.9, area.size.x * 0.2)
	var pick := Rect2(area.end.x - bw, area.end.y - tm, bw, tm)
	var back := Rect2(pick.position.x - gap - bw, pick.position.y, bw, tm)
	var text_w: float = back.position.x - gap - area.position.x
	var lines: Array = []   # [text, is the planet's note]
	for part in [[str(st.get("line", "")), false], [str(st.get("note", "")), true]]:
		if str(part[0]) != "":
			for ln in UiText.wrap(str(part[0]), fs, text_w):
				lines.append([str(ln), bool(part[1])])
	var foot_h: float = maxf(tm, lh * maxi(lines.size(), 2))
	var foot_y: float = area.end.y - foot_h
	# Three rows, every place fixed, so nothing moves as the kinds are found.
	var states: Dictionary = st.get("states", {})
	var tw: float = (area.size.x - gap * (COLS - 1)) / COLS
	var th: float = (foot_y - gap - y - gap * 2.0) / 3.0
	var name_h: float = minf(lh * 1.15, th * 0.5)
	var cards: Array = []
	for i in range(tiles.size()):
		var r := Rect2(area.position.x + (i % COLS) * (tw + gap), y + (i / COLS) * (th + gap), tw, th)
		var id: String = str(tiles[i])
		var state: String = str(states.get(id, "found"))
		cards.append({"id": id, "name": UiStarts.label(id), "fs": fit(UiStarts.label(id), fs, tw - 52.0 * cs), "fs_absent": fit(UiData.t("prompt.start_absent"), fs, tw - 16.0 * cs), "state": state, "rect": r, "pic": Rect2(r.position, Vector2(tw, th - name_h)), "picked": id == str(st.get("choice", "")) and state == "found"})
		if state == "found":
			items.append({"id": "tile", "part": id, "value": i + 1, "rect": r})
	# The lit one's line sits right under the last row of tiles, not at the foot of the page.
	var rows_used: int = int(ceil(float(tiles.size()) / float(COLS)))
	var lines_y: float = y + float(rows_used) * (th + gap)
	items.append({"id": "back", "part": "", "value": 0, "rect": back})
	items.append({"id": "pick", "part": "", "value": 0, "rect": pick})
	return {"vp": vp, "cs": cs, "area": area, "title": title, "fs_t": fs_t, "fs": fs, "lh": lh, "size_row": size_row, "size": size_text, "cards": cards, "lines": lines, "foot_y": foot_y, "lines_y": lines_y, "back": back, "pick": pick,
		"items": items, "focus": focus, "kinds": st.get("kinds", []), "device": str(st.get("device", "pad")), "style": str(st.get("style", "neutral"))}


## The size a tile's words are drawn at: the page's, or for a longer language's long word the largest under it that fits (never under `least` of it).
static func fit(text: String, fs: int, room: float, least: float = 0.66) -> int:
	var out: int = fs
	while out > int(ceil(float(fs) * least)) and UiText.width(text, out) > room:
		out -= 1
	return out


static func hit(p: Dictionary, pos: Vector2) -> Dictionary:
	for it in p["items"]:
		if (it["rect"] as Rect2).has_point(pos):
			return it
	return {}


static func sig(p: Dictionary) -> Array:
	var names: Array = (p["cards"] as Array).map(func(c): return [c["id"], c["picked"], c["state"]])
	return ["starts", int((p["vp"] as Vector2).x), int((p["vp"] as Vector2).y), int(p["focus"]), int(p["fs"]), str(p["size"]), int(p["lines_y"]), names, p["lines"], str(p["device"]), str(p["style"])]


static func draw(ci: CanvasItem, p: Dictionary) -> void:
	var ink := Color(UiLook.col(UiLook.INK))
	var dim := Color(UiLook.col(UiLook.INK_DIM))
	var dark := Color(UiLook.col(UiLook.INK_DARK))
	var edge := Color(UiLook.col(UiLook.EDGE))
	var vp: Vector2 = p["vp"]
	var cs: float = p["cs"]
	var fs: int = p["fs"]
	var fs_t: int = p["fs_t"]
	var focus: int = p["focus"]
	ci.draw_rect(Rect2(Vector2.ZERO, vp), Color(0.02, 0.03, 0.06, 1.0))
	UiText.no_outline = true
	var tp: Vector2 = p["title"]
	UiText.draw(ci, UiData.t("prompt.start_title"), Vector2(tp.x, tp.y + UiText.ascent(fs_t)), fs_t, ink, -1)
	var sr: Rect2 = p["size_row"]
	if sr.size.y > 0.0:
		UiIcons.rrect(ci, sr, 8.0 * cs, Color(0, 0, 0, 0), ink if focus == 0 else Color(edge, 0.55), 3.0 if focus == 0 else 2.0)
		var by: float = sr.get_center().y - UiText.height(fs) * 0.5 + UiText.ascent(fs)
		UiText.draw(ci, UiData.t("prompt.start_size"), Vector2(sr.position.x + 20.0 * cs, by), fs, ink, -1)
		for it in p["items"]:
			if str(it["id"]) != "size" or str(it["part"]) == "row":
				continue
			var rc: Rect2 = it["rect"]
			var at := Vector2(rc.position.x + rc.size.x * (0.25 if str(it["part"]) == "left" else 0.75), rc.get_center().y)
			UiIcons.chevron(ci, at, rc.size.y * 0.18, float(it["value"]), maxf(2.0, cs * 2.5), dim)
		UiText.draw(ci, str(p["size"]), Vector2(sr.position.x + sr.size.x * (5.0 / 6.0), by), fs, ink, 0)
	var i: int = 0
	for c in p["cards"]:
		i += 1
		var r: Rect2 = c["rect"]
		var pr: Rect2 = c["pic"]
		var lit: bool = focus == i
		var nr := Rect2(r.position.x, pr.end.y, r.size.x, r.end.y - pr.end.y)
		if str(c["state"]) != "found":
			# An empty frame holds the place: the name, quiet; and once the look has ended, that the planet has none.
			ci.draw_rect(r, Color(edge, 0.35), false, 1.5)
			var efs: int = int(c["fs"])
			UiText.draw(ci, str(c["name"]), Vector2(nr.position.x + 14.0 * cs, nr.get_center().y - UiText.height(efs) * 0.5 + UiText.ascent(efs)), efs, dim, -1)
			if str(c["state"]) == "absent":
				var afs: int = int(c["fs_absent"])
				UiText.draw(ci, UiData.t("prompt.start_absent"), Vector2(pr.get_center().x, pr.get_center().y - UiText.height(afs) * 0.5 + UiText.ascent(afs)), afs, dim, 0)
			continue
		_art(ci, str(c["id"]), pr, p)
		ci.draw_rect(nr, ink if lit else Color(0.055, 0.07, 0.11, 1.0))
		var nfs: int = int(c["fs"])
		UiText.draw(ci, str(c["name"]), Vector2(nr.position.x + 14.0 * cs, nr.get_center().y - UiText.height(nfs) * 0.5 + UiText.ascent(nfs)), nfs, dark if lit else ink, -1)
		ci.draw_rect(r, Color(edge, 0.55), false, 1.5)
		if lit:
			ci.draw_rect(r.grow(2.0), UiRail.GOLD, false, maxf(3.0, 4.0 * cs))
		if bool(c["picked"]):
			# The picked tile wears a tick as well as its place: a shape, not only a colour.
			var k := Vector2(nr.end.x - 22.0 * cs, nr.get_center().y)
			var h: float = nr.size.y * 0.18
			ci.draw_polyline(PackedVector2Array([k + Vector2(-h, 0.0), k + Vector2(-h * 0.25, h * 0.7), k + Vector2(h, -h * 0.75)]), dark if lit else ink, maxf(2.0, 3.0 * cs))
	var y: float = float(p["lines_y"])
	for ln in p["lines"]:
		UiText.draw(ci, str(ln[0]), Vector2((p["area"] as Rect2).position.x, y + UiText.ascent(fs)), fs, dim if bool(ln[1]) else ink, -1)
		y += float(p["lh"])
	_button(ci, p["back"], UiData.t("prompt.start_back"), "pad:east", "Esc", p, false)
	_button(ci, p["pick"], UiData.t("prompt.start_pick"), "pad:south", "Enter", p, true)
	UiText.no_outline = false


static func _art(ci: CanvasItem, id: String, r: Rect2, p: Dictionary) -> void:
	if id == UiStarts.SURPRISE:
		# A band of each kind this planet has; all seven while it is still being looked at.
		var list: Array = p["kinds"] if not (p["kinds"] as Array).is_empty() else UiStarts.KINDS
		var w: float = r.size.x / list.size()
		for n in range(list.size()):
			ci.draw_rect(Rect2(r.position.x + n * w, r.position.y, w + 0.5, r.size.y), Color.html(str(TONE[list[n]])))
		return
	var t: Texture2D = picture(id)
	if t == null:
		ci.draw_rect(r, Color.html(str(TONE.get(id, "#404040"))))
		return
	# The picture fills the tile and keeps its shape: what does not fit is cut off evenly.
	var ts: Vector2 = t.get_size()
	var k: float = maxf(r.size.x / ts.x, r.size.y / ts.y)
	var src: Vector2 = r.size / k
	ci.draw_texture_rect_region(t, r, Rect2((ts - src) * 0.5, src))


static func _button(ci: CanvasItem, r: Rect2, text: String, pad: String, key: String, p: Dictionary, main: bool) -> void:
	var ink := Color(UiLook.col(UiLook.INK))
	var dark := Color(UiLook.col(UiLook.INK_DARK))
	var cs: float = p["cs"]
	var fs: int = p["fs"]
	UiIcons.rrect(ci, r, 10.0 * cs, UiRail.GOLD if main else Color(0, 0, 0, 0), Color(0, 0, 0, 0) if main else ink, 0.0 if main else 2.0)
	var sp: Dictionary = UiGlyphs.spec_control(pad, UiRail.pad_family, str(p["style"])) if str(p["device"]) == "pad" else {"kind": "key", "label": key}
	var gh: float = minf(r.size.y * 0.55, UiText.height(fs) * 1.25)
	var gw: float = UiGlyphs.width_spec(sp, gh)
	var tw: float = UiText.width(text, fs)
	var x: float = r.get_center().x - (gw + gh * 0.45 + tw) * 0.5
	UiGlyphs.draw_spec(ci, sp, Vector2(x, r.get_center().y), gh, 1.0, true)
	UiText.draw(ci, text, Vector2(x + gw + gh * 0.45, r.get_center().y - UiText.height(fs) * 0.5 + UiText.ascent(fs)), fs, dark if main else ink, -1)
