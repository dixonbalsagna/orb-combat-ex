class_name UiLan
extends RefCounted
## The network cards on the Rail (docs/ui/lan-cards.md): the buttons down the left like the other menu pages, the words on a card at the right, the join code large on it, and the four slots of a typed code.
## Pure plan and draw from UiLanFlow.view(); words and the code are drawn text only, never a text field, and there is no copy button (Legal RL-338).


## The moving mark of a wait that has no percent ("Getting your code"): a short arc going round a faint ring, one turn in this many seconds. Its brightness never changes, so nothing blinks;
## under Reduce motion there is none, and the words alone say it (docs/ui/online-cards.md).
const MARK_TURN_S := 2.4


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
	var title_lines: PackedStringArray = UiText.wrap(str(v.get("title", UiLanFlow.word("title"))), fs_title, rw - x0 * 2.0)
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
	var tiles: Array = v.get("tiles", [])
	var preview := Rect2()
	var notes: Array = []
	var mark := {}
	if not tiles.is_empty():
		# The aura card: a sketch of the fighter, the patterns as tiles, the colours as swatches, all pressed once.
		var swatches: Array = v.get("swatches", [])
		var fs_note: int = UiText.px(17.0, cs)
		var cols_t: int = _cols(tiles, inner, tm * 1.4, gap, fs_note)
		var cols_s: int = _cols(swatches, inner, tm, gap, fs_note)
		var rows_t: int = int(ceil(float(tiles.size()) / float(cols_t)))
		var rows_s: int = int(ceil(float(swatches.size()) / float(cols_s)))
		var kept: Array = v.get("kept", [])
		var cols_k: int = kept.size() if inner >= float(kept.size()) * tm + float(kept.size() - 1) * gap else 4
		var rows_k: int = int(ceil(float(kept.size()) / float(maxi(cols_k, 1))))
		var lh_note: float = UiText.height(fs_note) * 1.3
		var th: float = tm * 1.55
		var sw_h: float = tm * 1.1
		var cap: PackedStringArray = UiText.wrap(UiData.t("prompt.aura_preview_note" if bool(st.get("real_preview", false)) else "prompt.aura_sketch"), fs_note, inner)
		var fixed: float = cp * 2.0 + lh_n * float(before.size()) + lh_note * float(3 + cap.size()) + float(rows_t) * (th + gap) + float(rows_s) * (sw_h + gap) + float(rows_k) * (tm + gap) + gap * 2.0
		var room: float = vp.y - top - maxf(vp.y * 0.02, 8.0) - fixed
		var heads := true
		var pv: float = minf(room, 230.0 * maxf(cs, 1.0))
		if pv < tm * 1.4:
			# A short screen: the tiles shrink to one touch target so the sketch keeps a place.
			room += float(rows_t) * (th - tm) + float(rows_s) * (sw_h - tm)
			th = tm
			sw_h = tm
			pv = minf(room, 230.0 * maxf(cs, 1.0))
			if pv < tm:
				heads = false   # shorter still: the three headings go, since every tile and swatch says its own name or number
				room += lh_note * 3.0
				pv = minf(room, 230.0 * maxf(cs, 1.0))
			fits = fits and pv >= tm
		pv = maxf(pv, tm)
		var cy: float = top + cp + lh_n * float(before.size()) + gap
		preview = Rect2(cx + cp + (inner - pv * 1.5) * 0.5, cy, pv * 1.5, pv) if inner >= pv * 1.5 else Rect2(cx + cp, cy, inner, pv)
		cy = preview.end.y
		for ln in cap:
			notes.append({"t": str(ln), "pos": Vector2(cx + cp, cy + UiText.ascent(fs_note) + lh_note * 0.1), "dim": true, "fs": fs_note})
			cy += lh_note
		for block in [["prompt.aura_pattern", tiles, cols_t, th, "tile"], ["prompt.aura_colour", swatches, cols_s, sw_h, "swatch"], ["prompt.aura_kept", kept, cols_k, tm, "kept"]]:
			if heads:
				notes.append({"t": UiData.t(str(block[0])), "pos": Vector2(cx + cp, cy + UiText.ascent(fs_note) + lh_note * 0.15), "dim": false, "fs": fs_note})
				cy += lh_note
			var list: Array = block[1]
			var cols: int = int(block[2])
			var bh: float = float(block[3])
			var bw: float = (inner - float(cols - 1) * gap) / float(cols)
			for i in range(list.size()):
				var br := Rect2(cx + cp + float(i % cols) * (bw + gap), cy + float(i / cols) * (bh + gap), bw, bh)
				var fs_b: int = fs_note
				while fs_b > mini(lo, fs_note - 4) and UiText.width(str(list[i]["label"]), fs_b) > bw - 6.0:
					fs_b -= 1
				items.append({"row": str(list[i]["id"]), "kind": str(block[4]), "value": "", "label": str(list[i]["label"]), "enabled": true, "rect": br, "rail": false, "lit": bool(list[i]["lit"]), "fs": fs_b, "look": list[i].get("look", {})})
				if br.size.x < tm - 0.01 or br.size.y < tm - 0.01 or UiText.width(str(list[i]["label"]), fs_b) > bw - 2.0 or br.end.y > vp.y:
					fits = false
			cy += float(int(ceil(float(list.size()) / float(cols)))) * (bh + gap)
		card = Rect2(cx, top, cw, cy - top + cp)
		fits = fits and cx >= rw + gap and UiRail.holds(Rect2(Vector2.ZERO, vp), card)
	elif v.has("aura") and rows.size() > 0:
		# Host or Join: a small sketch of the aura that will be worn, with its name.
		var fs_note: int = UiText.px(19.0, cs)
		var lh_note: float = UiText.height(fs_note) * 1.3
		var pv: float = minf(minf(220.0 * maxf(cs, 1.0), vp.y * 0.4), minf(cw, vp.x - rw - margin * 2.0) - cp * 2.0)
		if pv >= tm:
			var w2: float = maxf(pv, UiText.width(UiAura.label(v["aura"]), fs_note)) + cp * 2.0
			var x2: float = vp.x - margin - w2
			preview = Rect2(x2 + (w2 - pv) * 0.5, top + cp, pv, pv)
			notes.append({"t": UiAura.label(v["aura"]), "pos": Vector2(x2 + (w2 - UiText.width(UiAura.label(v["aura"]), fs_note)) * 0.5, preview.end.y + UiText.ascent(fs_note) + lh_note * 0.1), "dim": false, "fs": fs_note})
			card = Rect2(x2, top, w2, preview.size.y + lh_note + cp * 2.0)
			fits = fits and x2 >= rw + gap and UiRail.holds(Rect2(Vector2.ZERO, vp), card)
	elif not before.is_empty():
		var cy: float = top + cp + lh_n * float(before.size())
		if v.has("wait") and not bool(st.get("reduced", false)):
			var mr: float = maxf(11.0 * cs, 8.0)
			mark = {"pos": Vector2(cx + cp + mr, cy + gap + mr), "r": mr, "turn": fposmod(float(v["wait"]) / MARK_TURN_S, 1.0)}
			cy += gap * 2.0 + mr * 2.0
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
		"card_rect": card, "mark": mark, "pad": cp, "before": before, "preview": preview, "real": bool(st.get("real_preview", false)), "notes": notes, "aura": v.get("aura", {}), "own": st.get("own", Color(0.56, 0.84, 1.0)), "after": after, "after_pos": after_pos, "lh": lh_n, "code": code, "code_fs": code_fs, "code_pos": code_pos, "code_step": code_step,
		"focus_id": focus_id, "bar_y": bar_y, "bar_vis": bar_vis, "hints": entries, "hint_lines": hint_lines, "hint_gh": hint_gh, "hint_fs": fs_small, "hint_top": hint_top, "hint_lh": hint_lh, "version": version,
		"version_pos": ver["pos"], "vp_y": vp.y, "slide": UiRail.slide(float(st.get("since", 99.0)), bool(st.get("reduced", false)))}


## How many across: all of them, else three, else two, so that each is at least `least` wide and holds its widest name.
static func _cols(list: Array, inner: float, least: float, gap: float, fs: int) -> int:
	var need: float = least
	for e in list:
		need = maxf(need, UiText.width(str(e["label"]), fs) + 10.0)
	for n in [list.size(), 3]:
		if float(n) * need + float(n - 1) * gap <= inner:
			return n
	return 2


static func sig(p: Dictionary) -> Array:
	var labels: Array = []
	for it in p["items"]:
		labels.append([str(it["label"]), bool(it["enabled"]), bool(it.get("lit", false))])
	return ["lan", str(p["focus_id"]), labels, str(p.get("aura", {})), str(p["code"]), str(p["before"]), str(p["after"]), int((p["card"] as Rect2).size.x), int(p["vp_y"]), int(float(p["cs"]) * 100.0), int(float(p["slide"]) * 40.0), str(p["version"]), int(float((p.get("mark", {}) as Dictionary).get("turn", -1.0)) * 72.0)]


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
		var mark: Dictionary = p.get("mark", {})
		if not mark.is_empty():
			var mc: Vector2 = (mark["pos"] as Vector2) + Vector2(coff, 0.0)
			var mw: float = maxf(3.0 * cs, 2.0)
			var a0: float = float(mark["turn"]) * TAU
			ci.draw_arc(mc, float(mark["r"]), 0.0, TAU, 32, Color(ink, 0.12), mw, true)
			ci.draw_arc(mc, float(mark["r"]), a0, a0 + PI * 0.5, 12, Color(ink, 0.4), mw, true)
		var code: String = str(p["code"])
		for i in range(code.length()):
			UiText.draw(ci, code[i], (p["code_pos"] as Vector2) + Vector2(coff + float(p["code_step"]) * (float(i) + 0.5), 0.0), int(p["code_fs"]), ink, 0)
		if (p.get("preview", Rect2()) as Rect2).size.x > 0.0 and not bool(p.get("real", false)):
			var pr := Rect2((p["preview"] as Rect2).position + cshift, (p["preview"] as Rect2).size)
			UiAura.sketch(ci, pr, p["aura"], p["own"])
		for nt in p.get("notes", []):
			UiText.draw(ci, str(nt["t"]), (nt["pos"] as Vector2) + cshift, int(nt["fs"]), dim if bool(nt["dim"]) else ink, -1)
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
		var rs := Rect2(r.position + cshift, r.size)
		if str(it["kind"]) == "tile" or str(it["kind"]) == "swatch" or str(it["kind"]) == "kept":
			_draw_choice(ci, p, it, rs, lit, cs)
			continue
		# A slot of the typed code: a box, the lit one solid with an arrow above and below (up and down step its letter).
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


## One tile (a pattern) or swatch (a colour) of the aura card. The one worn has a thick border and a tick, so colour is never the only sign; the one under the focus is filled.
static func _draw_choice(ci: CanvasItem, p: Dictionary, it: Dictionary, r: Rect2, focused: bool, cs: float) -> void:
	var ink := Color(UiLook.col(UiLook.INK))
	var worn: bool = bool(it.get("lit", false))
	var fs: int = int(it.get("fs", 16))
	UiIcons.rrect(ci, r, 8.0 * cs, Color(ink, 0.16) if focused else Color(UiLook.col(UiLook.SCRIM), 0.95), Color(ink, 1.0 if worn or focused else 0.3), 3.0 if worn else (2.0 if focused else 1.0))
	var art := Rect2(r.position + Vector2(4.0, 3.0), Vector2(r.size.x - 8.0, r.size.y - UiText.height(fs) - 8.0))
	var row: String = str(it["row"])
	var aura: Dictionary = p["aura"]
	if str(it["kind"]) == "kept":
		var look: Dictionary = it.get("look", {})
		art = Rect2(r.position + Vector2(3.0, 3.0), r.size - Vector2(6.0, 6.0))
		if not look.is_empty():
			UiAura.sketch(ci, art, look, p["own"], false)
		UiText.draw(ci, str(it["label"]), Vector2(r.position.x + 9.0, r.position.y + 3.0 + UiText.ascent(fs)), fs, Color(ink, 0.95 if not look.is_empty() else 0.5), 0)
		if worn:
			var c0 := Vector2(r.end.x - 11.0, r.position.y + 10.0)
			ci.draw_polyline(PackedVector2Array([c0 + Vector2(-5, 0), c0 + Vector2(-1, 4), c0 + Vector2(6, -4)]), ink, 2.5, true)
		return
	if art.size.y > 8.0:
		if str(it["kind"]) == "tile":
			var pat: String = row.substr(4)
			UiAura.sketch(ci, art, {} if pat == "" else {"pattern": pat, "colour": str(aura.get("colour", ""))}, p["own"], false)
		else:
			var sh: Array = UiAura.shades_of({"pattern": str(aura.get("pattern", UiAura.patterns()[0])), "colour": row.substr(4)}, p["own"])
			var w: float = art.size.x * 0.7 / float(sh.size())
			for i in range(sh.size()):
				ci.draw_rect(Rect2(art.position.x + art.size.x * 0.15 + w * float(i), art.position.y + 2.0, w, art.size.y - 4.0), sh[i])
	UiText.draw(ci, str(it["label"]), Vector2(r.get_center().x, r.end.y - 5.0 - (UiText.height(fs) - UiText.ascent(fs))), fs, ink, 0)
	if worn:
		var c := Vector2(r.end.x - 11.0, r.position.y + 10.0)
		ci.draw_polyline(PackedVector2Array([c + Vector2(-5, 0), c + Vector2(-1, 4), c + Vector2(6, -4)]), ink, 2.5, true)
