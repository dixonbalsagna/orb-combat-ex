class_name UiLan
extends RefCounted
## The network cards on the Rail (docs/ui/lan-cards.md): the buttons down the left like the other menu pages, the words on a card at the right, the join code large on it, and the four slots of a typed code.
## Pure plan and draw from UiLanFlow.view(); words and the code are drawn text only, never a text field, and there is no copy button (Legal RL-338).


static func plan(vp: Vector2, s: float, dp: float, st: Dictionary) -> Dictionary:
	var v: Dictionary = st.get("view", {})
	var m: Dictionary = UiRail.metrics(vp, s, dp)
	var cs: float = float(m["cs"])
	var tm: float = float(m["tm"])
	var x0: float = float(m["x0"])
	var gap: float = float(m["gap"])
	var rw: float = maxf(float(m["rw"]), clampf(vp.x * 0.34, 340.0, 520.0 * maxf(cs, 1.0)))
	var rail := Rect2(0.0, 0.0, rw, vp.y)
	var rx: float = x0 * 0.55
	var row_w: float = rw - rx * 2.0
	var fs_kicker: int = int(m["fs_kicker"])
	var fs_title: int = int(m["fs_title"])
	var fs_row: int = int(m["fs_row"])
	var fs_small: int = int(m["fs_small"])
	var top: float = maxf(vp.y * 0.04, 20.0 * cs)
	var title_lines: PackedStringArray = UiText.wrap(UiLanFlow.word("title"), fs_title, rw - x0 * 2.0)
	var lh_title: float = UiText.height(fs_title) * 1.1
	var y: float = top + UiText.height(fs_kicker) * 1.3
	var title_pos := Vector2(x0, y + UiText.ascent(fs_title))
	y += lh_title * float(title_lines.size()) + gap * 3.0
	var device: String = str(st.get("device", "kbd"))
	var pairs: Array = [["move", UiData.t("prompt.rail_hint_choose")], ["accept", UiData.t("prompt.rail_hint_select")], ["back", UiData.t("prompt.rail_hint_back")]]
	var on_box: String = str(st.get("focus_id", ""))
	if on_box.begins_with("slot"):
		# On a box of the code: up and down change its letter; accept goes to the next box, and on the last one joins.
		var last: bool = int(on_box.trim_prefix("slot")) >= UiLanFlow.CODE_LEN - 1
		pairs = [["letter", UiLanFlow.word("hint_letter")], ["accept", UiLanFlow.word("hint_join" if last else "hint_next")], pairs[2]]
	var entries: Array = UiRail.hint_entries(device, str(st.get("style", "neutral")), pairs, maxf(26.0 * cs, 22.0), fs_small)
	var hint_gh: float = maxf(26.0 * cs, 22.0)
	var hint_lines: Array = []
	var line_w: float = 0.0
	var from_i: int = 0
	for i in range(entries.size()):
		var w2: float = float(entries[i]["w"])
		if i > from_i and line_w + gap * 3.0 + w2 > rw - x0 * 2.0:
			hint_lines.append([from_i, i])
			from_i = i
			line_w = 0.0
		line_w += (gap * 3.0 if i > from_i else 0.0) + w2
	hint_lines.append([from_i, entries.size()])
	var hint_lh: float = hint_gh * 1.5
	var version: String = str(st.get("version", ""))
	var ver: Dictionary = UiRail.version_block(vp, x0, fs_small, version)
	var hint_top: float = vp.y - maxf(vp.y * 0.04, 12.0) - hint_lh * float(hint_lines.size()) - float(ver["h"])
	# The rail's buttons.
	var rows: Array = v.get("rows", [])
	var rh: float = maxf(tm, float(m["rh"]) * 0.92)
	var rg: float = gap * 0.5
	if y + float(rows.size()) * (rh + rg) > hint_top:
		rg = 0.0
		rh = maxf(tm, minf(rh, floorf((hint_top - y) / float(maxi(rows.size(), 1)))))
		y = ceilf(y)
	var fs_r: int = fs_row
	var lo: int = maxi(int(floor(float(fs_row) * 0.75)), maxi(int(UiLook.text_floor), 12))
	while fs_r > lo and rows.any(func(r): return UiText.width(str(r["label"]), fs_r) + maxf(rh * 0.8, 28.0) > row_w):
		fs_r -= 1
	var items: Array = []
	var fits: bool = title_lines.size() <= 2
	for i in range(rows.size()):
		var rr := Rect2(rx, y + float(i) * (rh + rg), row_w, rh)
		items.append({"row": str(rows[i]["id"]), "kind": "button", "value": "", "label": str(rows[i]["label"]), "enabled": bool(rows[i]["enabled"]), "rect": rr, "rail": true})
		if UiText.width(str(rows[i]["label"]), fs_r) + 12.0 > row_w or rr.end.y > hint_top or rr.size.y < tm - 0.01:
			fits = false
	# The card at the right: the words, then the code or its slots, then the quiet line that follows the code.
	var margin: float = maxf(vp.x * 0.04, 24.0)
	var cw: float = minf(vp.x - rw - margin * 2.0, 600.0 * maxf(cs, 1.0))
	var cx: float = vp.x - margin - cw
	var cp: float = maxf(24.0 * cs, 14.0)
	var inner: float = cw - cp * 2.0
	var fs_n: int = UiText.px(21.0, cs)
	var lh_n: float = UiText.height(fs_n) * 1.25
	var before: Array = []
	var after: Array = []
	for ln in v.get("lines", []):
		for wl in UiText.wrap(str(ln["t"]), fs_n, inner):
			(after if bool(ln.get("after", false)) else before).append({"t": str(wl), "dim": bool(ln["dim"])})
			if UiText.width(str(wl), fs_n) > inner + 0.5:
				fits = false
	var code: String = str(v.get("code", ""))
	var slots: Array = v.get("slots", [])
	var card := Rect2()
	var code_pos := Vector2()
	var code_fs: int = 0
	var code_step: float = 0.0
	var after_pos := Vector2()
	if not before.is_empty():
		var cy: float = top + cp + lh_n * float(before.size())
		if code != "":
			code_fs = int(round(float(fs_n) * 3.0))
			code_step = minf(float(code_fs) * 1.15, inner / float(code.length()))   # the letters set apart, so they can be read aloud
			code_pos = Vector2(cx + cp, cy + gap + UiText.ascent(code_fs))
			cy += gap * 2.0 + UiText.height(code_fs) * 1.1
		if not slots.is_empty():
			var side: float = clampf(inner / 5.0, tm, 110.0 * maxf(cs, 1.0))
			for i in range(slots.size()):
				var sr := Rect2(cx + cp + float(i) * (side + gap * 1.5), cy + gap, side, side)
				items.append({"row": "slot%d" % i, "kind": "button", "value": "", "label": str(slots[i]), "enabled": true, "rect": sr, "rail": false})
				if sr.end.x > cx + cw - cp + 0.5:
					fits = false
			cy += gap * 2.0 + side
		if not after.is_empty():
			after_pos = Vector2(cx + cp, cy + UiText.ascent(fs_n))
			cy += lh_n * float(after.size())
		card = Rect2(cx, top, cw, cy - top + cp)
		fits = fits and cx >= rw + gap and UiRail.holds(Rect2(Vector2.ZERO, vp), card)
	var focus_id: String = str(st.get("focus_id", ""))
	var bar_y := 0.0
	var bar_vis := false
	for it in items:
		if bool(it["rail"]) and str(it["row"]) == focus_id:
			bar_y = (it["rect"] as Rect2).position.y
			bar_vis = true
	return {"rail": true, "page": "lan", "card": Rect2(Vector2.ZERO, vp), "rail_rect": rail, "title_lines": title_lines, "title_pos": title_pos, "lh_title": lh_title, "fs_title": fs_title, "kicker": UiData.t("prompt.rail_kicker"),
		"kicker_pos": Vector2(x0, top + UiText.ascent(fs_kicker)), "fs_kicker": fs_kicker, "items": items, "fs": fs_r, "fs_s": fs_small, "fs_n": fs_n, "cs": cs, "tm": tm, "gap": gap, "x0": x0, "fits": fits,
		"card_rect": card, "pad": cp, "before": before, "after": after, "after_pos": after_pos, "lh": lh_n, "code": code, "code_fs": code_fs, "code_pos": code_pos, "code_step": code_step,
		"focus_id": focus_id, "bar_y": bar_y, "bar_vis": bar_vis, "hints": entries, "hint_lines": hint_lines, "hint_gh": hint_gh, "hint_fs": fs_small, "hint_top": hint_top, "hint_lh": hint_lh, "version": version,
		"version_pos": ver["pos"], "vp_y": vp.y, "slide": UiRail.slide(float(st.get("since", 99.0)), bool(st.get("reduced", false)))}


static func sig(p: Dictionary) -> Array:
	var labels: Array = []
	for it in p["items"]:
		labels.append([str(it["label"]), bool(it["enabled"])])
	return ["lan", str(p["focus_id"]), labels, str(p["code"]), str(p["before"]), str(p["after"]), int((p["card"] as Rect2).size.x), int(p["vp_y"]), int(float(p["cs"]) * 100.0), int(float(p["slide"]) * 40.0), str(p["version"])]


static func draw(ci: CanvasItem, p: Dictionary) -> void:
	var vp: Vector2 = ci.size if ci is Control else Vector2(1920, 1080)
	var cs: float = float(p["cs"])
	var rail: Rect2 = p["rail_rect"]
	var off: float = -(1.0 - float(p["slide"])) * rail.size.x
	var coff: float = (1.0 - float(p["slide"])) * (vp.x - rail.size.x)
	var shift := Vector2(off, 0.0)
	var cshift := Vector2(coff, 0.0)
	var ink := Color(UiLook.col(UiLook.INK))
	var dim := Color(UiLook.col(UiLook.INK_DIM))
	var dark := Color(UiLook.col(UiLook.INK_DARK))
	UiText.no_outline = true
	ci.draw_rect(Rect2(Vector2.ZERO, vp), Color(0.02, 0.03, 0.06, 1.0))
	UiRail.draw_panel(ci, rail, off)
	UiText.draw(ci, str(p["kicker"]).to_upper(), (p["kicker_pos"] as Vector2) + shift, int(p["fs_kicker"]), Color(dim, 0.9), -1)
	var tp: Vector2 = (p["title_pos"] as Vector2) + shift
	for tl in p["title_lines"]:
		UiText.draw(ci, str(tl), tp, int(p["fs_title"]), ink, -1)
		tp.y += float(p["lh_title"])
	if bool(p["bar_vis"]):
		for it0 in p["items"]:
			if bool(it0["rail"]) and str(it0["row"]) == str(p["focus_id"]):
				var br: Rect2 = it0["rect"]
				UiRail.draw_bar(ci, Rect2(br.position + shift, br.size), cs)
	var card: Rect2 = p["card_rect"]
	if card.size.x > 0.0:
		UiRail.draw_card(ci, Rect2(card.position + cshift, card.size), "", [], int(p["fs_kicker"]), int(p["fs_n"]), cs)
		var y: float = card.position.y + float(p["pad"])
		for ln in p["before"]:
			UiText.draw(ci, str(ln["t"]), Vector2(card.position.x + float(p["pad"]) + coff, y + UiText.ascent(int(p["fs_n"]))), int(p["fs_n"]), dim if bool(ln["dim"]) else ink, -1)
			y += float(p["lh"])
		var code: String = str(p["code"])
		for i in range(code.length()):
			UiText.draw(ci, code[i], (p["code_pos"] as Vector2) + Vector2(coff + float(p["code_step"]) * (float(i) + 0.5), 0.0), int(p["code_fs"]), ink, 0)
		var ay: Vector2 = (p["after_pos"] as Vector2) + cshift
		for ln2 in p["after"]:
			UiText.draw(ci, str(ln2["t"]), ay, int(p["fs_n"]), dim if bool(ln2["dim"]) else ink, -1)
			ay.y += float(p["lh"])
	for it in p["items"]:
		var r: Rect2 = it["rect"]
		var lit: bool = str(it["row"]) == str(p["focus_id"])
		if bool(it["rail"]):
			UiRail.draw_row_text(ci, Rect2(r.position + shift, r.size), str(it["label"]), "", lit, int(p["fs"]), int(p["fs"]), bool(it["enabled"]))
			continue
		# A slot of the typed code: a box, the lit one solid with an arrow above and below (up and down step its letter).
		var rs := Rect2(r.position + cshift, r.size)
		UiIcons.rrect(ci, rs, 10.0 * cs, Color(ink, 0.95) if lit else Color(UiLook.col(UiLook.SCRIM), 0.95), Color(ink, 0.8), 2.0)
		var fs: int = int(round(r.size.y * 0.55))
		UiText.draw(ci, str(it["label"]), Vector2(rs.get_center().x, rs.get_center().y + float(fs) * 0.35), fs, dark if lit else ink, 0)
		if lit:
			var a: float = r.size.x * 0.16
			var up := Vector2(rs.get_center().x, rs.position.y - a * 0.5)
			var dn := Vector2(rs.get_center().x, rs.end.y + a * 0.5)
			ci.draw_colored_polygon(PackedVector2Array([up + Vector2(-a, 0), up + Vector2(0, -a * 0.7), up + Vector2(a, 0)]), ink)
			ci.draw_colored_polygon(PackedVector2Array([dn + Vector2(-a, 0), dn + Vector2(a, 0), dn + Vector2(0, a * 0.7)]), ink)
	if str(p["version"]) != "":
		UiText.draw(ci, str(p["version"]), (p["version_pos"] as Vector2) + shift, int(p["fs_s"]), Color(dim, 0.8), -1)
	var entries: Array = p["hints"]
	var hy: float = float(p["hint_top"]) + float(p["hint_lh"]) * 0.5
	for ln3 in p["hint_lines"]:
		UiRail.draw_hints(ci, entries.slice(int(ln3[0]), int(ln3[1])), float(p["x0"]) + off, hy, float(p["hint_gh"]), int(p["hint_fs"]), float(p["gap"]) * 3.0, 1.0)
		hy += float(p["hint_lh"])
	UiText.no_outline = false
