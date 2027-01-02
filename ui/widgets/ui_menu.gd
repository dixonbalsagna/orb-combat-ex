class_name UiMenu
extends RefCounted
## The start menu (docs/ui/start-menu.md): the first thing a visitor sees, over a still dark background with no match playing: the flashing-effects notice at the top, radio
## buttons for how many play and on what, checkboxes for the settings that matter most, and one Start button. It is also the way back after a match. `plan` is pure geometry (so
## hud_check proves every control is a 48 dp target inside the card at every size), `hit` says what a point is on, `draw` paints from a plan. Every word is in terms.json
## (prompt.menu_*). Nothing here touches the sim: the HUD hands the choices to the host when Start is pressed.

const ROW_IDS: Array = ["players", "net_mode", "p1", "p2", "ai", "intros", "reduce_flashing", "shake", "edge_captions", "captions", "guide", "start", "not_now", "back", "quit"]
const CHECKS: Array = ["intros", "reduce_flashing", "shake", "edge_captions", "captions", "guide"]
## The computer's level: the choices are the levels of data/director/ai.json (Encounter's), the default is the level that file runs a match at. Saved with the menu choices as `ai_level`;
## the host passes it to the sim in the match setup (`aiLevel`) and the sim applies it. The row is shown only when the computer plays a side (one player).
const DEFAULT_LEVEL := "medium"
const AI_PATH := "res://data/director/ai.json"
static var _levels: Array = []
static var _default_level: String = ""


static func levels() -> Array:
	if _levels.is_empty():
		var j = JSON.parse_string(FileAccess.get_file_as_string(AI_PATH))
		if j is Dictionary and (j as Dictionary).get("levels") is Dictionary:
			for k in (j["levels"] as Dictionary).keys():
				if not str(k).begins_with("_"):
					_levels.append(str(k))
			_default_level = str(j.get("level", DEFAULT_LEVEL))
		if _levels.is_empty():
			_levels = ["easy", "medium", "hard"]
		if not _levels.has(_default_level):
			_default_level = DEFAULT_LEVEL if _levels.has(DEFAULT_LEVEL) else str(_levels[0])
	return _levels


## A saved or pressed value as a level the data has, else the default.
static func level_of(v) -> String:
	var lv: Array = levels()
	return str(v) if lv.has(str(v)) else _default_level


## The level after a step of d along the levels: held at the ends, or wrapping (Enter on the row).
static func level_step(cur: String, d: int, wrap: bool) -> String:
	var lv: Array = levels()
	var i: int = maxi(lv.find(level_of(cur)), 0) + d
	return str(lv[posmod(i, lv.size()) if wrap else clampi(i, 0, lv.size() - 1)])


static func word(key: String) -> String:
	return UiData.t("prompt.menu_" + key)


## Whether a network match of these choices is a Pile-On: the host's "Match" row, where Pile-On is switched on. Nothing said is Pile-On.
static func net_pile(cfg: Dictionary) -> bool:
	return UiData.horde_on() and str(cfg.get("net_mode", "pile_on")) != "duel"


## A network match's name, as the "Match" row and the cards say it.
static func match_name(match_is: String) -> String:
	return word("duel") if match_is == "duel" else UiData.t("prompt.horde_label")


## The boxes the menu shows: all of them, less Reduce flashing while it is locked on (Legal's addendum 10: the box is not offered) and less Sound tags (`captions`) while the live barks are off (it would
## change nothing). Captions (`edge_captions`) is always offered: a player who cannot hear needs it before the first match.
static func checks() -> Array:
	var out: Array = []
	for c in CHECKS:
		if c == "reduce_flashing" and UiData.rf_locked():
			continue
		if c == "captions" and not UiData.barks_on():
			continue
		out.append(c)
	return out


## The notice: Legal's words (RL-136), exactly, from data (prompt.menu_notice). It does not change with the boxes; the small line under the button says what Reduce flashing does.
static func notice(_cfg: Dictionary = {}) -> String:
	return word("notice")


## The small line under the button: Reduce flashing's state, in Legal's words. Locked on, it is the RL-136 line alone (there is nothing to turn off); with the box shown, "on"
## carries Legal's sentence from addendum 10 and "off" says plainly that full effects are on.
static func rf_line(cfg: Dictionary) -> String:
	if UiData.rf_locked():
		# A build locked for everything says "in this version"; one held only for network play says "in a network match" (Legal RL-364).
		return word("rf_locked" if UiData.feature("lock_reduce_flashing") else "rf_net")
	return word("rf_on" if bool(cfg.get("reduce_flashing", true)) else "rf_off")


## The focusable rows, in order, for a state: player two's row only with two players, Back only mid-match, Quit wherever the pause list has it (a build that can close) and Not now is not offered: Not now is the browser's way out and Quit the installed game's, never both.
static func rows(cfg: Dictionary, mid_match: bool, not_now: bool = false) -> Array:
	var out: Array = ["players", "p1"]
	if int(cfg.get("players", 1)) == 2:
		out.append("p2")
		if str(cfg.get("mode", "")) == "horde":
			out.append("ai")   # Pile-On: the level shapes the pack for two as for one
	else:
		out.append("ai")   # the computer plays player two: its level is a choice
	out.append_array(checks())
	out.append("start")
	if not_now:
		out.append("not_now")
	if mid_match:
		out.append("back")
	if UiPause.quit_listed() and not not_now:
		out.append("quit")
	return out


## How much bigger a Pile-On's line that is not as usual is drawn on the setup's card (features.json start_level_mark).
const MARK_SCALE := 1.35


## The A1 start menu's pages (docs/ui/menus-a1.md; features.json menu_modes): the list of modes, the match's setup, and Quit's question. Without a page the menu is the single card it always was.
const PAGE_MODES := "modes"
const PAGE_SETUP := "setup"
const PAGE_QUIT := "quit"


## The focusable rows of a page, in order. Modes: every mode in the list (ids from data), then Back to the match (mid-match), Not now (the web) and Quit (anywhere that can close). Setup: Player 1's device and
## fighter, then the computer's level or player two's device, then that player's fighter, the comfort boxes, Start and Back (to the list). Quit: the two answers.
static func rows_page(page: String, cfg: Dictionary, mid_match: bool, not_now: bool) -> Array:
	var out: Array = []
	match page:
		PAGE_MODES:
			for m in UiModes.modes():
				out.append(str((m as Dictionary)["id"]))
			if mid_match:
				out.append("back")
			if not_now:
				out.append("not_now")
			if UiPause.quit_listed():
				out.append("quit")
		PAGE_QUIT:
			out = ["quit_yes", "quit_no"]
		_:
			if str(cfg.get("mode", "")) == "lan_join":
				# The joining PC's warning page (Legal: before ready): the host's picks are read only, this player's own boxes, I understand, start.
				out = checks()
				out.erase("intros")   # a network match plays none
				out.append_array(["start", "back"])
				return out
			if str(cfg.get("mode", "")) == "lan":
				# Host a match: the host's picks, no computer and no second player on this PC.
				out = ["p1", "f1", "f2"]
				if UiData.horde_on():
					out.push_front("net_mode")   # "Match": Pile-On, or the two against each other
				if UiData.feature("start_level_mark") and net_pile(cfg):
					out.append("ai")   # the pack's level: the host's pick, as on the Pile-On page of one PC
				if UiModes.size_row():
					out.append("psize")
				if UiData.host_waves() and net_pile(cfg):
					out.append("waves")
				if UiData.host_pace() and net_pile(cfg):
					out.append("pace")
				out.append_array(checks())
				out.erase("intros")
				out.append_array(["start", "back"])
				return out
			out = ["p1", "f1"]
			if str(cfg.get("mode", "")) == "horde":
				out.push_front("players")   # Pile-On is one player or two; every other mode on the list names its own number
			if str(cfg.get("mode", "")) == "horde":
				# Pile-On: both players' rows together, then the level (it shapes the pack for two as for one). Player two's fighter is listed with one player too: a second player who joins mid-run plays it.
				if int(cfg.get("players", 1)) == 2:
					out.append("p2")
				out.append_array(["f2", "ai"])
			else:
				out.append("p2" if int(cfg.get("players", 1)) == 2 else "ai")
				out.append("f2")
			if UiModes.size_row() or cfg.has("ground"):
				out.append("psize")   # the planet's size (World's sizes.json), when there is a choice of two or more; with a pick of ground, its row
			if str(cfg.get("mode", "")) == "horde" and UiData.host_waves():
				out.append("waves")
			if str(cfg.get("mode", "")) == "horde" and UiData.host_pace():
				out.append("pace")   # the pack's attack speed, beside the count of waves
			out.append_array(checks())
			if UiData.feature("testers_package") and out.has("ai"):
				out.erase("ai")
				out.append("ai")   # the testers' package: the level sits next to Start, which is where the focus opens (QA's count of presses to choose Easy was 19 with the focus on Start and the level six rows up)
			if out.has("p2") and out.has("waves") and out.has("pace") and str(cfg.get("mode", "")) == "horde":
				out.erase("edge_captions")   # Pile-On for two has a row more than 720p holds: this box is off to start with and stays in Settings
			out.append_array(["start", "back"])
	return out


## The one-screen menu's third row is the computer's level with one player and player two's device with two. Where there is room (and no touch) BOTH are drawn, the one that does not apply dimmed and not a
## control, so pressing Left or Right on Players changes nothing underneath it (Orb, 2026-11-09). The rows the keys and the pad walk (`rows`) are as they were.
static func ghost_of(cfg: Dictionary) -> String:
	if int(cfg.get("players", 1)) == 1:
		return "p2"
	return "" if str(cfg.get("mode", "")) == "horde" else "ai"


static func plan(vp: Vector2, s: float, dp: float, touch: bool, st: Dictionary) -> Dictionary:
	if str(st.get("page", "")) == "" and not touch and not st.has("ghost"):
		var without: Dictionary = plan(vp, s, dp, touch, st.merged({"ghost": false}))
		var both: Dictionary = plan(vp, s, dp, touch, st.merged({"ghost": true}))
		return both if (bool(both["fits"]) and both.has("rail") == without.has("rail")) else without   # never a different form of the menu for it
	var pg: String = str(st.get("page", ""))
	if UiRail.usable(vp, touch) if pg == "" else UiRail.start_usable(vp, touch):
		if pg == PAGE_MODES or pg == PAGE_QUIT:
			return rail_list_plan(vp, s, dp, st)   # these pages have no card to fall back to: the HUD only shows them where the Rail is usable
		var rp: Dictionary = rail_plan(vp, s, dp, st)
		if bool(rp["fits"]) or pg == PAGE_SETUP:
			return rp   # the Rail (docs/ui/menus-rail.md); where it does not fit, the card below is laid out as before
	if str(st.get("page", "")) == PAGE_QUIT:
		return quit_card_plan(vp, s, dp, touch, st)
	var cfg: Dictionary = st.get("cfg", {})
	var mid: bool = bool(st.get("mid_match", false))
	var not_now: bool = bool(st.get("not_now", false))
	var list: Array = rows(cfg, mid, not_now)
	var ghost: String = ghost_of(cfg) if bool(st.get("ghost", false)) else ""
	var quit: bool = list.has("quit")
	var cks: Array = checks()
	var cs: float = maxf(s, 0.3)
	var tm: float = maxf(48.0 * dp, 44.0)
	var margin: float = maxf(vp.x * 0.025, 8.0)
	var my: float = maxf(vp.y * 0.03, 6.0)
	var pad: float = maxf(minf(18.0 * cs, vp.y * 0.03), 8.0)
	var gap: float = maxf(minf(10.0 * cs, vp.y * 0.02), 5.0)
	var floor_px: int = int(UiLook.text_floor)
	var area := Rect2(Vector2(margin, my), Vector2(vp.x - 2.0 * margin, vp.y - 2.0 * my))
	var sf = st.get("safe", Rect2())
	if sf is Rect2 and (sf as Rect2).size.x > 1.0 and (sf as Rect2).size.y > 1.0:
		area = (sf as Rect2).intersection(area)
	var cw: float = minf(area.size.x, maxf(900.0 * cs, 760.0 * maxf(dp, 1.0)))   # wide enough that a radio row is its label and its two options on one line
	var card_x: float = area.position.x + (area.size.x - cw) * 0.5
	var inner_w: float = cw - 2.0 * pad
	var pad0: float = pad
	var gap0: float = gap
	var best: Dictionary = {}
	var fs0: int = UiText.px(22.0, cs)
	# A short screen with a long notice: if the floor font still does not fit, the padding and gaps are halved and the search runs again.
	for squeeze in [1.0, 0.5]:
		pad = maxf(pad0 * squeeze, 6.0)
		gap = maxf(gap0 * squeeze, 3.0)
		inner_w = cw - 2.0 * pad
		for fs in range(fs0, floor_px - 1, -1):
			var fs_s: int = maxi(int(round(float(fs) * 0.82)), floor_px)
			var back_w: float = UiText.width(word("back"), fs) + tm * 0.9   # Back (mid-match) sits at the top right, on the notice's line
			# Mid-match the notice is not repeated (the visitor read it before the first fight): the Back button has the top line to itself.
			var nn_w0: float = minf(UiText.width(word("not_now"), fs) + tm * 1.2, inner_w * 0.34) if not_now else 0.0   # Not now sits at the top right, as Back does mid-match
			var q_w0: float = minf(UiText.width(word("quit"), fs) + tm * 1.2, inner_w * 0.3) if quit else 0.0   # Quit has that top line too: Not now's corner on the first screen, left of Back mid-match
			var corner_w: float = nn_w0 if not_now else q_w0   # (the two are never both listed)
			var lines: PackedStringArray = PackedStringArray() if mid else UiText.wrap(notice(cfg), fs, inner_w - (corner_w + gap if corner_w > 0.0 else 0.0))
			var lh: float = UiText.height(fs) * 1.2
			var notice_h: float = maxf(float(lines.size()) * lh, tm if (mid or not_now or quit) else 0.0)
			var colw: float = (inner_w - gap * 2.0) * 0.5
			# A narrow card (a phone upright): if a radio row's two options cannot sit side by side in half the card, the boxes go under the radios and the radios have the full width.
			var need_w: float = 0.0
			for id0 in ["players", "net_mode", "p1", "ai", "p2"]:
				if not (list.has(id0) or id0 == ghost):
					continue
				var ow: float = 0.0
				for o0 in _options(id0):
					ow += 30.0 * maxf(dp, 1.0) * 0.8 + UiText.width(str(o0[1]), fs) + gap
				need_w = maxf(need_w, ow)
			var stack: bool = need_w > colw
			if stack:
				colw = inner_w
			# Left column: the radio rows, one line each: the label, then its options side by side; a row that does not fit inline puts its options under the label.
			var left_h: float = 0.0
			var radio_rows: Array = []
			for id in ["players", "net_mode", "p1", "ai", "p2"]:
				if not (list.has(id) or id == ghost):
					continue
				var opts: Array = _options(id)
				var lab: String = word("players") if id == "players" else _label(id, cfg)
				var label_w: float = UiText.width(lab, fs) + gap
				var opt_ws: Array = []
				var total: float = label_w
				for o in opts:
					var w: float = 30.0 * maxf(dp, 1.0) * 0.8 + UiText.width(str(o[1]), fs) + gap
					opt_ws.append(w)
					total += w
				var inline: bool = total <= colw
				radio_rows.append({"id": id, "label": lab, "inline": inline, "opt_ws": opt_ws, "h": tm if inline else (tm * 2.0 + gap * 0.5)})
				left_h += float(radio_rows[radio_rows.size() - 1]["h"]) + gap
			var note_h: float = 0.0
			var note_text: String = ""
			if int(cfg.get("players", 1)) == 1:
				note_text = word("one_note")
			elif str(cfg.get("p1", "kb")) == "kb" and str(cfg.get("p2", "kb")) == "kb":
				note_text = word("both_kb")
			elif bool(st.get("pad_missing", false)):
				note_text = word("no_pad")
			if note_text != "":
				var note_lines: PackedStringArray = UiText.wrap(note_text, fs_s, colw)
				note_h = float(note_lines.size()) * UiText.height(fs_s) * 1.2 + gap * 0.5
			if ghost != "":
				for key in ["one_note", "both_kb", "no_pad"]:   # room for the tallest of the help lines, so the card does not shift as the choices change
					note_h = maxf(note_h, float(UiText.wrap(word(key), fs_s, colw).size()) * UiText.height(fs_s) * 1.2 + gap * 0.5)
			var left_h_note: float = left_h + note_h
			left_h = left_h_note
			# Right column: the checkboxes, in one or two sub-columns by what fits.
			var cws: float = 0.0
			for c in cks:
				cws = maxf(cws, UiText.width(word(c), fs) + tm * 0.55 + gap)
			var subcols: int = 1 if cws * 2.0 + gap > colw else 2
			var check_rows: int = int(ceil(float(cks.size()) / float(subcols)))
			var right_h: float = float(check_rows) * (tm + gap * 0.5)
			var btn_h: float = tm
			var sub_lines: PackedStringArray = UiText.wrap(rf_line(cfg), fs_s, inner_w)
			var sub_h: float = float(sub_lines.size()) * UiText.height(fs_s) * 1.2 + gap * 0.5   # the small line under the button
			var total_h: float = pad * 2.0 + notice_h + gap * 1.5 + ((left_h + gap + right_h) if stack else maxf(left_h, right_h)) + gap + btn_h + sub_h
			if total_h > area.size.y and note_h > 0.0:
				# Too tall with its one line of help: the line goes (it is a courtesy), and the layout is tried again without it.
				left_h -= note_h
				note_h = 0.0
				note_text = ""
				total_h = pad * 2.0 + notice_h + gap * 1.5 + ((left_h + gap + right_h) if stack else maxf(left_h, right_h)) + gap + btn_h + sub_h
			# A short screen: Start takes the empty cell of the boxes (the five boxes in two columns leave one) and Back sits under the left column.
			# Start can take the empty cell of the boxes (five in two columns leave one); with the grid full (four boxes, Reduce flashing locked) it takes a row under them, which is free when the left column is the taller.
			var grid_full: bool = subcols == 2 and cks.size() == subcols * check_rows and not stack
			var corner: bool = subcols == 2 and (cks.size() < subcols * check_rows or (grid_full and left_h >= right_h + tm + gap * 0.5))
			var right_a: float = right_h + (tm + gap * 0.5 if grid_full else 0.0)
			var total_a: float = pad * 2.0 + notice_h + gap * 1.5 + ((left_h + gap + right_h) if stack else maxf(left_h, right_a)) + sub_h
			var use_corner: bool = corner and total_h > area.size.y
			if use_corner:
				total_h = total_a
			best = {"fs": fs, "fs_s": fs_s, "lines": lines, "lh": lh, "notice_h": notice_h, "colw": colw, "radio_rows": radio_rows, "left_h": left_h, "note_text": note_text, "note_h": note_h,
				"subcols": subcols, "check_rows": check_rows, "right_h": right_h, "cws": cws, "total_h": total_h, "corner": use_corner, "back_w": back_w, "q_w": q_w0, "sub_h": sub_h, "sub_lines": sub_lines, "stack": stack}
			if total_h <= area.size.y:
				break
		if float(best["total_h"]) <= area.size.y + 0.5:
			break
	var ch: float = minf(float(best["total_h"]), area.size.y)
	var card := Rect2(card_x, area.position.y + (area.size.y - ch) * 0.5, cw, ch)
	var items: Array = []   # every control that takes a press: {row, kind, value, rect}
	var y: float = card.position.y + pad
	var x0: float = card.position.x + pad
	var notice_pos := Vector2(x0, y)
	y += float(best["notice_h"]) + gap * 1.5
	var colw2: float = float(best["colw"])
	var yl: float = y
	var row_boxes: Dictionary = {}
	for rr in best["radio_rows"]:
		var id: String = str(rr["id"])
		var h: float = float(rr["h"])
		var box := Rect2(x0, yl, colw2, h)
		row_boxes[id] = box
		var opts: Array = _options(id)
		var lab_w: float = UiText.width(str(rr["label"]), int(best["fs"])) + gap
		var ox: float = x0 + lab_w if bool(rr["inline"]) else x0
		var oy: float = yl if bool(rr["inline"]) else yl + tm * 0.5 + gap * 0.5
		var opt_ws: Array = rr["opt_ws"]
		for i in range(opts.size()):
			var w: float = float(opt_ws[i])
			var r := Rect2(ox, oy, minf(w - 2.0, x0 + colw2 - ox), tm if bool(rr["inline"]) else tm * 1.5)
			items.append({"row": id, "kind": "ghost" if id == ghost else "radio", "value": str(opts[i][0]), "label": str(opts[i][1]), "rect": r})
			ox += w
		yl += h + gap
	var note_pos := Vector2(x0, yl)
	var note_extra: float = float(best["note_h"])
	var stacked: bool = bool(best["stack"])
	var xr: float = x0 if stacked else x0 + colw2 + gap * 2.0
	var cy: float = (yl + note_extra + gap) if stacked else y   # stacked: the boxes sit under the radios and their line
	var cwid: float = (colw2 - gap * float(int(best["subcols"]) - 1)) / float(best["subcols"])
	for i in range(cks.size()):
		var col: int = i / int(best["check_rows"])
		var rowi: int = i % int(best["check_rows"])
		var r := Rect2(xr + float(col) * (cwid + gap), cy + float(rowi) * (tm + gap * 0.5), cwid, tm)
		items.append({"row": cks[i], "kind": "check", "value": "", "label": word(cks[i]), "rect": r})
		row_boxes[cks[i]] = r
	var by: float = card.end.y - pad - float(best["sub_h"]) - tm
	var nn_w: float = minf(UiText.width(word("not_now"), int(best["fs"])) + tm * 1.2, inner_w * 0.34) if not_now else 0.0
	var start := Rect2(x0, by, inner_w, tm)
	var not_now_r := Rect2(card.end.x - pad - nn_w, card.position.y + pad, nn_w, tm)
	var back := Rect2(card.end.x - pad - float(best["back_w"]), card.position.y + pad, float(best["back_w"]), tm)
	if bool(best["corner"]):
		if cks.size() == int(best["subcols"]) * int(best["check_rows"]):
			start = Rect2(xr, cy + float(best["check_rows"]) * (tm + gap * 0.5), colw2, tm)   # the grid is full: Start takes a row under the boxes, the column's width
		else:
			var crow: int = int(best["check_rows"]) - 1
			start = Rect2(xr + (cwid + gap) * float(int(best["subcols"]) - 1), cy + float(crow) * (tm + gap * 0.5), cwid, tm)
	items.append({"row": "start", "kind": "button", "value": "", "label": word("start"), "rect": start})
	row_boxes["start"] = start
	if not_now:
		items.append({"row": "not_now", "kind": "button", "value": "", "label": word("not_now"), "rect": not_now_r})
		row_boxes["not_now"] = not_now_r
	if mid:
		items.append({"row": "back", "kind": "button", "value": "", "label": word("back"), "rect": back})
		row_boxes["back"] = back
	if quit:
		var q_end: float = card.end.x - pad - ((float(best["back_w"]) + gap) if mid else 0.0)
		var quit_r := Rect2(q_end - float(best["q_w"]), card.position.y + pad, float(best["q_w"]), tm)
		items.append({"row": "quit", "kind": "button", "value": "", "label": word("quit"), "rect": quit_r})
		row_boxes["quit"] = quit_r
	var fits: bool = UiRail.holds(Rect2(Vector2.ZERO, vp), card)
	for it in items:
		var r: Rect2 = it["rect"]
		if not UiRail.holds(card, r) or r.size.y < tm - 0.01:
			fits = false
	# No two controls overlap.
	for i in range(items.size()):
		for j in range(i + 1, items.size()):
			if UiRail.meets(items[i]["rect"], items[j]["rect"]):
				fits = false
	if float(best["total_h"]) > area.size.y + 0.5:
		fits = false
	return {"sub_lines": best["sub_lines"], "sub_pos": Vector2(x0, card.end.y - pad - float(best["sub_h"]) + gap * 0.25), "card": card, "notice_lines": best["lines"], "notice_pos": notice_pos, "lh": best["lh"], "fs": best["fs"], "fs_s": best["fs_s"], "items": items, "rows": list, "row_boxes": row_boxes,
		"stack": best["stack"], "total_h": best["total_h"], "area_h": area.size.y, "radio_rows": best["radio_rows"], "note_text": best["note_text"], "note_pos": note_pos, "note_w": colw2, "tm": tm, "pad": pad, "gap": gap, "cs": cs, "fits": fits,
		"focus": clampi(int(st.get("focus", 0)), 0, list.size() - 1), "touch": touch, "cfg": cfg}


## A rail row's choices: under the label Players the numbers are enough, where "1 player" and "2 players" would not fit beside it at a larger Text size.
static func _rail_options(id: String) -> Array:
	return [["1", "1"], ["2", "2"]] if id == "players" else _options(id)


static func _options(id: String) -> Array:
	match id:
		"players":
			return [["1", word("one")], ["2", word("two")]]
		"net_mode":
			return [["pile_on", UiData.t("prompt.horde_label")], ["duel", word("duel")]]
		"ai":
			var out: Array = []
			for lv in levels():
				out.append([str(lv), word("ai_" + str(lv))])
			return out
		_:
			return [["kb", word("kb")], ["pad", word("pad")]]


## Quit's question as a card, for the screens the Rail does not lay out: "Close the game?" with Close the game and Stay, side by side where they fit and one above the other where they do not.
static func quit_card_plan(vp: Vector2, s: float, dp: float, touch: bool, st: Dictionary) -> Dictionary:
	var cs: float = maxf(s, 0.3)
	var tm: float = maxf(48.0 * dp, 44.0)
	var margin: float = maxf(vp.x * 0.025, 8.0)
	var my: float = maxf(vp.y * 0.03, 6.0)
	var pad: float = maxf(minf(18.0 * cs, vp.y * 0.03), 8.0)
	var gap: float = maxf(minf(10.0 * cs, vp.y * 0.02), 5.0)
	var area := Rect2(Vector2(margin, my), Vector2(vp.x - 2.0 * margin, vp.y - 2.0 * my))
	var sf = st.get("safe", Rect2())
	if sf is Rect2 and (sf as Rect2).size.x > 1.0 and (sf as Rect2).size.y > 1.0:
		area = (sf as Rect2).intersection(area)
	var cw: float = minf(area.size.x, maxf(560.0 * cs, 420.0 * maxf(dp, 1.0)))
	var inner: float = cw - 2.0 * pad
	var list: Array = rows_page(PAGE_QUIT, {}, false, false)
	var labels: Array = [UiData.t("prompt.pause_quit_yes"), UiData.t("prompt.pause_quit_no")]
	var fs: int = UiText.px(24.0, cs)
	var floor_px: int = int(UiLook.text_floor)
	while fs > floor_px and maxf(UiText.width(str(labels[0]), fs), UiText.width(str(labels[1]), fs)) + tm * 0.9 > inner:
		fs -= 1
	var title_lines: PackedStringArray = UiText.wrap(UiData.t("prompt.pause_quit_ask"), fs, inner)
	var lh: float = UiText.height(fs) * 1.2
	var bw: float = maxf(UiText.width(str(labels[0]), fs), UiText.width(str(labels[1]), fs)) + tm * 0.9
	var side: bool = bw * 2.0 + gap <= inner
	var total_h: float = pad * 2.0 + lh * float(title_lines.size()) + gap * 2.0 + (tm if side else tm * 2.0 + gap)
	var card := Rect2(area.position.x + (area.size.x - cw) * 0.5, area.position.y + (area.size.y - minf(total_h, area.size.y)) * 0.5, cw, minf(total_h, area.size.y))
	var by: float = card.position.y + pad + lh * float(title_lines.size()) + gap * 2.0
	var items: Array = []
	var row_boxes: Dictionary = {}
	for i in range(list.size()):
		var w: float = (inner - gap) * 0.5 if side else inner
		var r := Rect2(card.position.x + pad + (float(i) * (w + gap) if side else 0.0), by + (0.0 if side else float(i) * (tm + gap)), w, tm)
		items.append({"row": str(list[i]), "kind": "button", "value": "", "label": str(labels[i]), "rect": r})
		row_boxes[str(list[i])] = r
	var fits: bool = UiRail.holds(Rect2(Vector2.ZERO, vp), card) and total_h <= area.size.y + 0.5 and bw <= inner + 0.5
	for it in items:
		if not UiRail.holds(card, it["rect"]):
			fits = false
	return {"ask": true, "page": PAGE_QUIT, "card": card, "title_lines": title_lines, "title_pos": Vector2(card.get_center().x, card.position.y + pad), "lh": lh, "fs": fs, "fs_s": fs, "items": items, "rows": list, "row_boxes": row_boxes,
		"fits": fits, "tm": tm, "pad": pad, "gap": gap, "cs": cs, "focus": clampi(int(st.get("focus", 1)), 0, list.size() - 1), "touch": touch, "cfg": st.get("cfg", {}), "note_text": ""}


static func draw_quit_card(ci: CanvasItem, p: Dictionary) -> void:
	var ink := Color(UiLook.col(UiLook.INK))
	var edge := Color(UiLook.col(UiLook.EDGE))
	var scrim := Color(UiLook.col(UiLook.SCRIM))
	var cs: float = float(p["cs"])
	var fs: int = int(p["fs"])
	UiText.no_outline = true
	draw_backdrop(ci)
	UiIcons.rrect(ci, p["card"], 16.0 * cs, Color(scrim, 0.98), Color(edge, 0.55), 2.0)
	var at: Vector2 = p["title_pos"]
	for ln in p["title_lines"]:
		UiText.draw(ci, str(ln), Vector2(at.x, at.y + UiText.ascent(fs)), fs, ink, 0)
		at.y += float(p["lh"])
	var focus_id: String = str((p["rows"] as Array)[int(p["focus"])])
	for it in p["items"]:
		var r: Rect2 = it["rect"]
		UiIcons.rrect(ci, r, r.size.y * 0.3, Color(scrim, 0.85), Color(edge, 0.9), 2.0)
		UiText.draw(ci, str(it["label"]), Vector2(r.get_center().x, r.get_center().y - UiText.height(fs) * 0.5 + UiText.ascent(fs)), fs, ink, 0)
		if focus_id == str(it["row"]):
			UiIcons.rrect(ci, r.grow(3.0), r.size.y * 0.34, Color(0, 0, 0, 0), ink, 3.0)
	UiText.no_outline = false


## What a point is on: {row, kind, value} of the control, or {}.
static func hit(p: Dictionary, pos: Vector2) -> Dictionary:
	if bool(p.get("scroll", false)):
		for up in [true, false]:
			var mr: Rect2 = p.get("more_up" if up else "more_down", Rect2())
			if mr.size.y > 0.0 and mr.has_point(pos):
				return {"row": "", "kind": "more", "value": str(int(p["from"]) - 1 if up else int(p["to"]))}   # the row just past that edge
	for it in p["items"]:
		if str(it["kind"]) != "ghost" and (it["rect"] as Rect2).has_point(pos):
			return {"row": it["row"], "kind": it["kind"], "value": it["value"]}
	return {}


## The focus after a move along the rows (up and down), staying put at the ends.
static func moved(focus: int, d: int, count: int, wrap: bool = false) -> int:
	if wrap and count > 0:
		return posmod(focus + d, count)   # the start menu wraps at both ends (A-UI-06): Up from the top is the last row and Down from the last is the first
	return clampi(focus + d, 0, count - 1)


static func sig(p: Dictionary) -> Array:
	if p.has("ask"):
		var ac: Rect2 = p["card"]
		return ["ask", int(ac.size.x), int(ac.size.y), int(ac.position.x), int(ac.position.y), int(p["focus"]), int(p["fs"])]
	if p.has("rail"):
		var rc: Dictionary = p["cfg"]
		return ["rail", str(p.get("page", "")), str(rc.get("ground", "")), str(rc.get("join_start", "")), str(rc.get("net_mode", "")), str(rc.get("join_mode", "")), str(rc.get("planet_size", "")), str(rc.get("p1_fighter", "")), str(rc.get("p2_fighter", "")), str(p.get("version", "")), int((p["rail_rect"] as Rect2).size.x), int(p["vp_y"]), int(float(p["cs"]) * 100.0), int(p["focus"]), int(p["fs"]), int(rc.get("players", 1)), str(rc.get("p1", "")), str(rc.get("p2", "")), str(rc.get("ai_level", "")),
			bool(rc.get("intros", true)), bool(rc.get("reduce_flashing", true)), bool(rc.get("shake", true)), bool(rc.get("edge_captions", false)), bool(rc.get("captions", true)), bool(rc.get("guide", true)), str(p["note_text"]), str(p.get("ai_lines", [])), str(p.get("tip_lines", PackedStringArray())), p["device"], p["style"],
			int(float(p["slide"]) * 40.0), int(float(p["bar_t"]) * 40.0), int(float(p["bar_y"])), bool(p["bar_vis"]), int(p.get("from", 0))]
	var c: Rect2 = p["card"]
	var cfg: Dictionary = p["cfg"]
	return [int(c.size.x), int(c.size.y), int(c.position.x), int(c.position.y), int(p["focus"]), int(p["fs"]), int(cfg.get("players", 1)), str(cfg.get("net_mode", "")), str(cfg.get("p1", "")), str(cfg.get("p2", "")), str(cfg.get("ai_level", "")),
		bool(cfg.get("intros", true)), bool(cfg.get("reduce_flashing", true)), bool(cfg.get("shake", true)), bool(cfg.get("edge_captions", false)), bool(cfg.get("captions", true)), bool(cfg.get("guide", true)), str(p["note_text"]), bool(p["touch"])]


static func draw_backdrop(ci: CanvasItem) -> void:
	var vp: Vector2 = ci.size if ci is Control else Vector2(1920, 1080)
	ci.draw_rect(Rect2(Vector2.ZERO, vp), Color(0.02, 0.03, 0.06, 1.0))
	# A still, calm ground line low on the screen, so it reads as a place and not an error.
	ci.draw_rect(Rect2(0.0, vp.y * 0.82, vp.x, vp.y * 0.18), Color(0.04, 0.06, 0.1, 1.0))
	ci.draw_line(Vector2(0.0, vp.y * 0.82), Vector2(vp.x, vp.y * 0.82), Color(0.12, 0.16, 0.24, 1.0), 2.0)


static func draw(ci: CanvasItem, p: Dictionary) -> void:
	if p.has("rail"):
		draw_rail(ci, p)
		return
	if p.has("ask"):
		draw_quit_card(ci, p)
		return
	var ink := Color(UiLook.col(UiLook.INK))
	var dim := Color(UiLook.col(UiLook.INK_DIM))
	var dark := Color(UiLook.col(UiLook.INK_DARK))
	var edge := Color(UiLook.col(UiLook.EDGE))
	var scrim := Color(UiLook.col(UiLook.SCRIM))
	var cfg: Dictionary = p["cfg"]
	var fs: int = p["fs"]
	var fs_s: int = p["fs_s"]
	var tm: float = p["tm"]
	var cs: float = p["cs"]
	UiText.no_outline = true
	draw_backdrop(ci)
	var card: Rect2 = p["card"]
	UiIcons.rrect(ci, card, 16.0 * cs, Color(scrim, 0.98), Color(edge, 0.55), 2.0)
	# The notice, at the top.
	var y: float = (p["notice_pos"] as Vector2).y
	for ln in p["notice_lines"]:
		UiText.draw(ci, str(ln), Vector2((p["notice_pos"] as Vector2).x, y + UiText.ascent(fs)), fs, ink, -1)
		y += float(p["lh"])
	var rows: Array = p["rows"]
	var focus_id: String = str(rows[int(p["focus"])])
	# Radio rows: the label, then each option as a ring with a dot when it is the one.
	var boxes: Dictionary = p["row_boxes"]
	for rr in p["radio_rows"]:
		var id: String = str(rr["id"])
		var box: Rect2 = boxes[id]
		var lab_y: float = box.position.y + tm * 0.5 - UiText.height(fs) * 0.5 + UiText.ascent(fs) if bool(rr["inline"]) else box.position.y + (tm * 0.5) - UiText.height(fs) * 0.5 + UiText.ascent(fs)
		UiText.draw(ci, str(rr["label"]), Vector2(box.position.x, lab_y), fs, dim, -1)
		if focus_id == id:
			UiIcons.rrect(ci, box.grow(2.0), 10.0 * cs, Color(0, 0, 0, 0), Color(ink, 0.9), 2.5)
	var chosen := {"players": str(int(cfg.get("players", 1))), "net_mode": str(cfg.get("net_mode", "pile_on")), "p1": str(cfg.get("p1", "kb")), "p2": str(cfg.get("p2", "kb")), "ai": level_of(cfg.get("ai_level", DEFAULT_LEVEL))}
	for it in p["items"]:
		var r: Rect2 = it["rect"]
		var kind: String = it["kind"]
		var row: String = it["row"]
		var cy: float = r.get_center().y
		if kind == "ghost":
			var gr: float = minf(tm * 0.2, 12.0 * cs + 4.0)
			var gc := Vector2(r.position.x + gr + 4.0, cy)
			ci.draw_arc(gc, gr, 0.0, TAU, 24, Color(ink, 0.3), 2.0, true)
			UiText.draw(ci, str(it["label"]), Vector2(gc.x + gr + 8.0 * cs, cy - UiText.height(fs) * 0.5 + UiText.ascent(fs)), fs, Color(dim, 0.45), -1)
		elif kind == "radio":
			var on: bool = str(chosen.get(row, "")) == str(it["value"])
			var rad: float = minf(tm * 0.2, 12.0 * cs + 4.0)
			var c := Vector2(r.position.x + rad + 4.0, cy)
			ci.draw_arc(c, rad, 0.0, TAU, 24, Color(ink, 0.95), 2.5, true)
			if on:
				ci.draw_circle(c, rad * 0.52, ink)
			UiText.draw(ci, str(it["label"]), Vector2(c.x + rad + 8.0 * cs, cy - UiText.height(fs) * 0.5 + UiText.ascent(fs)), fs, ink if on else dim, -1)
		elif kind == "check":
			var on2: bool = bool(cfg.get(row, true))
			var side: float = minf(tm * 0.46, 26.0 * cs + 8.0)
			var br := Rect2(r.position.x + 2.0, cy - side * 0.5, side, side)
			UiIcons.rrect(ci, br, 4.0 * cs, Color(ink, 0.92) if on2 else Color(0, 0, 0, 0), Color(ink, 0.95), 2.5)
			if on2:
				ci.draw_polyline(PackedVector2Array([Vector2(br.position.x + side * 0.2, cy), Vector2(br.position.x + side * 0.43, cy + side * 0.24), Vector2(br.position.x + side * 0.8, cy - side * 0.26)]), dark, maxf(2.5, side * 0.14), true)
			UiText.draw(ci, str(it["label"]), Vector2(br.end.x + 8.0 * cs, cy - UiText.height(fs) * 0.5 + UiText.ascent(fs)), fs, ink, -1)
			if focus_id == row:
				UiIcons.rrect(ci, r.grow(1.0), 10.0 * cs, Color(0, 0, 0, 0), Color(ink, 0.9), 2.5)
		else:
			var primary: bool = row == "start"
			var quiet: bool = row == "not_now" or row == "quit"   # a quieter control: no fill, a thin edge, the dim ink
			UiIcons.rrect(ci, r, r.size.y * 0.3, Color(ink, 0.95) if primary else (Color(0, 0, 0, 0) if quiet else Color(scrim, 0.85)), Color(edge, 0.45 if quiet else 0.9), 1.5 if quiet else 2.0)
			UiText.draw(ci, str(it["label"]), Vector2(r.get_center().x, cy - UiText.height(fs) * 0.5 + UiText.ascent(fs)), fs, dark if primary else (dim if quiet else ink), 0)
			if focus_id == row:
				UiIcons.rrect(ci, r.grow(3.0), r.size.y * 0.34, Color(0, 0, 0, 0), Color(ink if not primary else Color(1.0, 0.85, 0.35), 1.0), 3.0)
	var sy: float = (p["sub_pos"] as Vector2).y
	for sl in p["sub_lines"]:
		UiText.draw(ci, str(sl), Vector2((p["sub_pos"] as Vector2).x, sy + UiText.ascent(fs_s)), fs_s, dim, -1)
		sy += UiText.height(fs_s) * 1.2
	if str(p["note_text"]) != "":
		var nl: PackedStringArray = UiText.wrap(str(p["note_text"]), fs_s, float(p["note_w"]))
		var ny: float = (p["note_pos"] as Vector2).y
		for ln2 in nl:
			UiText.draw(ci, str(ln2), Vector2((p["note_pos"] as Vector2).x, ny + UiText.ascent(fs_s)), fs_s, dim, -1)
			ny += UiText.height(fs_s) * 1.2
	UiText.no_outline = false


# --- The Rail layout (docs/ui/menus-rail.md) -----------------------------------------------------------------------------------

## The Rail's geometry for the start menu: the rail down the left edge with the choices (a row each; the ways to play side by side on the row, the comfort switches as toggles), and on the right Legal's notice in its own card (not mid-match),
## a card saying what the choices make, Reduce flashing's one line, and the buttons (Start in gold, Not now or Back quiet). `st` is as for `plan`, plus {device, style, since, prev, bar_since, reduced} as for UiPause.rail_plan.
## Same keys as `plan` (items, rows, row_boxes, focus, fits ...) with "rail": true; `card` is the whole screen here, because the buttons sit outside the rail. `fits` is false when it cannot hold everything; `plan` then lays the old card out.
static func rail_plan(vp: Vector2, s: float, dp: float, st: Dictionary) -> Dictionary:
	var first: Dictionary = _rail_layout(vp, s, dp, st, 0)
	if bool(first["fits"]):
		return first
	# The Captions box takes a row. A short page that fitted without it tightens to take it: first the rows close up (no gap between them, less under the title), then the small kicker line above the title goes too.
	# A page that did not fit without it is left as it was, so no screen changes which form of the menu it gets. Rows never go under the 48 dp target.
	var without: Dictionary = st.duplicate()
	without["without"] = "edge_captions"
	var held: bool = bool(_rail_layout(vp, s, dp, without, 0)["fits"])
	if not held and str(st.get("page", "")) == PAGE_SETUP and str((st.get("cfg", {}) as Dictionary).get("mode", "")) == "horde" and not st.has("without_players"):
		var before: Dictionary = st.duplicate()
		before["without_players"] = true
		held = bool(rail_plan(vp, s, dp, before)["fits"])   # Pile-On's players row came later too: the page as it was before it
	if not held and str(st.get("page", "")) == PAGE_SETUP and UiData.host_pace() and not st.has("without_pace"):
		var no_pace: Dictionary = st.duplicate()
		no_pace["without_pace"] = true
		held = bool(rail_plan(vp, s, dp, no_pace)["fits"])   # the Enemy attacks row came latest
	if not held and str(st.get("page", "")) == PAGE_SETUP and UiData.host_waves() and not st.has("without_waves"):
		var no_waves: Dictionary = st.duplicate()
		no_waves["without_waves"] = true
		held = bool(rail_plan(vp, s, dp, no_waves)["fits"])   # the Waves row came later still
	var setup: bool = str(st.get("page", "")) == PAGE_SETUP   # it has no card to fall back to: left as it was, its rows ran into the key hints (1000 x 600)
	if not held and not setup:
		return first
	for tight in ([1, 2, 3, 4, 5] if (setup or UiData.host_waves() or UiData.host_pace()) else [1, 2, 3]):
		var p: Dictionary = _rail_layout(vp, s, dp, st, tight)
		if bool(p["fits"]):
			return p
	if setup:
		return _rail_layout(vp, s, dp, st, 2, true)   # no tightening is enough: the rows scroll, and the page keeps its name
	return first


static func _rail_layout(vp: Vector2, s: float, dp: float, st: Dictionary, tight: int, scroll: bool = false) -> Dictionary:
	var cfg: Dictionary = st.get("cfg", {})
	var mid: bool = bool(st.get("mid_match", false))
	var not_now: bool = bool(st.get("not_now", false))
	var page: String = str(st.get("page", ""))
	var list: Array = rows_page(page, cfg, mid, not_now) if page == PAGE_SETUP else rows(cfg, mid, not_now)
	list.erase(str(st.get("without", "")))   # (only to ask whether the page fitted before a row was added)
	if bool(st.get("without_waves", false)):
		list.erase("waves")
	if bool(st.get("without_pace", false)):
		list.erase("pace")
	if bool(st.get("without_players", false)):
		list.erase("players")
		if int(cfg.get("players", 1)) == 2:
			list.erase("p2")   # (the page before either row was added)
	var m: Dictionary = UiRail.metrics(vp, s, dp)
	var cs: float = float(m["cs"])
	var tm: float = float(m["tm"])
	var x0: float = float(m["x0"])
	var gap: float = float(m["gap"])
	var rw: float = maxf(float(m["rw"]), clampf(vp.x * 0.34, 340.0, 520.0 * maxf(cs, 1.0)))
	var rail := Rect2(0.0, 0.0, rw, vp.y)
	var rx: float = x0 * 0.55
	var row_w: float = rw - rx * 2.0
	var device: String = str(st.get("device", "kbd"))
	var style: String = str(st.get("style", "neutral"))
	var reduced: bool = bool(st.get("reduced", false))
	var fs_kicker: int = int(m["fs_kicker"])
	var fs_row: int = int(m["fs_row"])
	var fs_title: int = int(m["fs_title"]) if tight < 3 else fs_row   # the last step: the page's title at the rows' size (Pile-On for two has a row more than any other page)
	var fs_val: int = int(m["fs_val"])
	var fs_small: int = int(m["fs_small"])
	var floor_px: int = int(UiLook.text_floor)
	var top: float = maxf(vp.y * 0.07, 28.0 * cs) if page != PAGE_SETUP else maxf(vp.y * 0.04, 20.0 * cs)   # the setup has the most rows: its header sits higher
	var title: String = UiData.t("prompt.setup_title") if page == PAGE_SETUP else UiData.t("prompt.rail_start_title")
	var title_lines: PackedStringArray = UiText.wrap(title, fs_title, rw - x0 * 2.0) if tight < 4 else PackedStringArray()   # the very last step has no page title either
	var lh_title: float = UiText.height(fs_title) * 1.1
	var y: float = top + (UiText.height(fs_kicker) * 1.3 if tight < 2 else 0.0)
	var title_pos := Vector2(x0, y + UiText.ascent(fs_title))
	y += lh_title * float(title_lines.size()) + gap * (3.0 if tight == 0 else (1.0 if tight < 4 else 0.0))
	var row_gap: float = gap if tight == 0 else 0.0
	if tight > 0:
		y = ceilf(y)   # closed-up rows sit on whole pixels: rows that touch must not overlap by a rounding hair
	# The rail's rows: every focusable row before the buttons.
	var rail_ids: Array = []
	for id0 in list:
		if str(id0) in ["start", "not_now", "back"]:
			break
		rail_ids.append(str(id0))
	var ghost: String = ghost_of(cfg) if (page == "" and bool(st.get("ghost", false))) else ""
	var rail_drawn: Array = rail_ids.duplicate()   # the rows drawn: the controls (`rail_ids`) and the dimmed one among them
	if ghost == "p2" and rail_drawn.has("ai"):
		rail_drawn.insert(rail_drawn.find("ai") + 1, ghost)
	elif ghost == "ai" and rail_drawn.has("p2"):
		rail_drawn.insert(rail_drawn.find("p2"), ghost)
	var rh: float = float(m["rh"])
	var rh_sub: float = maxf(44.0 * cs, tm)
	var opt_pad: float = maxf(10.0 * cs, 8.0)
	var tog_w: float = maxf(46.0 * cs, 38.0)
	var tog_h: float = maxf(26.0 * cs, 22.0)
	var fs_r: int = fs_row
	var lo: int = maxi(int(floor(float(fs_row) * 0.8)), maxi(floor_px, 12))
	if scroll:   # a small window has room to the right: the rail takes it before the rows' words give up their size
		var full: float = _rows_width(rail_drawn, cfg, fs_row, fs_val, rh, opt_pad, gap, cs, tog_w)
		rw = clampf(ceilf(full + rx * 2.0), rw, maxf(rw, vp.x * 0.46))
		rail = Rect2(0.0, 0.0, rw, vp.y)
		row_w = rw - rx * 2.0
	var rows_fit: bool = false
	while fs_r >= lo:
		rows_fit = _rows_width(rail_drawn, cfg, fs_r, maxi(int(round(float(fs_val) * float(fs_r) / float(fs_row))), 11), rh, opt_pad, gap, cs, tog_w) <= row_w
		if rows_fit:
			break
		fs_r -= 1
	fs_r = maxi(fs_r, lo)
	if scroll and not rows_fit:   # longer words still (another language): a little wider yet before it gives up, or every mode would go with the page
		var need: float = _rows_width(rail_drawn, cfg, fs_r, maxi(int(round(float(fs_val) * float(fs_r) / float(fs_row))), 11), rh, opt_pad, gap, cs, tog_w)
		rw = minf(ceilf(need + rx * 2.0), maxf(rw, vp.x * 0.55))
		rail = Rect2(0.0, 0.0, rw, vp.y)
		row_w = rw - rx * 2.0
		rows_fit = need <= row_w
	# The hint strip at the foot of the rail.
	var hint_gh: float = maxf(26.0 * cs, 22.0)
	var back_word: String = UiData.t("prompt.rail_hint_back") if page == PAGE_SETUP else (UiData.t("prompt.rail_hint_not_now") if not_now else (word("back") if mid else ""))
	var pairs: Array = [["move", UiData.t("prompt.rail_hint_choose")], ["accept", UiData.t("prompt.rail_hint_select")]]
	if back_word != "":
		pairs.append(["back", back_word])
	var entries: Array = UiRail.hint_entries(device, style, pairs, hint_gh, fs_small)
	# On the last steps (a small window) the strip may use the rail's margin and sit a little closer, so it stays one line and the rows keep their height.
	var compact: bool = tight >= 4 or scroll
	var hint_sep: float = gap * (2.0 if compact else 3.0)
	var hint_room: float = rw - x0 - gap if compact else rw - x0 * 2.0
	var hint_lines: Array = []
	var line_w: float = 0.0
	var from_i: int = 0
	for i in range(entries.size()):
		var w2: float = float(entries[i]["w"])
		if i > from_i and line_w + hint_sep + w2 > hint_room:
			hint_lines.append([from_i, i])
			from_i = i
			line_w = 0.0
		line_w += (hint_sep if i > from_i else 0.0) + w2
	hint_lines.append([from_i, entries.size()])
	var hint_lh: float = hint_gh * 1.5
	var version: String = str(st.get("version", ""))
	var ver: Dictionary = UiRail.version_block(vp, x0, fs_small, version)
	var hint_top: float = vp.y - maxf(vp.y * 0.04, 12.0) - hint_lh * float(hint_lines.size()) - float(ver["h"])
	var fs_o2: int = maxi(int(round(float(fs_val) * float(fs_r) / float(fs_row))), 11)
	var items: Array = []
	var row_boxes: Dictionary = {}
	var row_ys: Array = []
	var radio_rows: Array = []
	var hs: Array = []
	var rows_need: float = y
	for id1 in rail_drawn:
		var h1: float = rh if (tight < 4 and (_is_radio(id1) or _is_cycle(id1))) else rh_sub   # the last step, for the row too many: the pickers at the tick rows' height, still a full touch target
		if id1 == "psize" and cfg.has("ground"):
			h1 = maxf(h1, ceilf(float(fs_r + fs_o2) + 2.0))   # two lines of type, at large text too
		rows_need = rows_need + h1 + row_gap if tight == 0 else ceilf(rows_need + h1)
		hs.append(h1 if tight == 0 else ceilf(h1))
	rows_need -= row_gap
	# A window too short for them all: the run of rows that keeps the lit one in view, with a mark above and below where they go on. With a button lit (Start, Back), the rows stay where they were.
	var from_row: int = 0
	var to_row: int = rail_drawn.size()
	var rows_top: float = y
	var scrolled: bool = scroll and rows_need + gap > hint_top
	var mark_h: float = ceilf(maxf(16.0 * cs, 12.0))
	var lit_now: int = int(st.get("focus", 0))
	var lit_at: int = rail_drawn.find(str(list[lit_now])) if (lit_now >= 0 and lit_now < rail_ids.size()) else -1
	if scrolled:
		var w: Dictionary = UiRail.window(hs, row_gap, lit_at, hint_top - gap - y - mark_h * 2.0, int(st.get("from", 0)))
		from_row = int(w["from"])
		to_row = int(w["to"])
		rows_top = y + mark_h
	var shown: Array = []
	var rows_end: float = rows_top
	var yy: float = rows_top
	for i0 in range(from_row):
		yy -= float(hs[i0]) + row_gap
	for i2 in range(rail_drawn.size()):
		var id2: String = str(rail_drawn[i2])
		var h: float = float(hs[i2])
		var r := Rect2(rx, yy, row_w, h)
		if id2 != ghost:
			row_ys.append(yy)   # the lit bar's places: one for each row in `rows`, in order, shown or not
		if i2 < from_row or i2 >= to_row:
			yy += h + row_gap
			continue
		row_boxes[id2] = r
		shown.append(id2)
		rows_end = r.end.y
		if _is_radio(id2):
			var opts: Array = _rail_options(id2)
			var ex: float = r.end.x - maxf(h * 0.25, 10.0)
			var rects: Array = []
			for i in range(opts.size() - 1, -1, -1):
				var w: float = UiText.width(str(opts[i][1]), fs_o2) + opt_pad * 2.0
				rects.push_front(Rect2(ex - w, r.position.y, w, h))
				ex -= w + gap
			for i in range(opts.size()):
				items.append({"row": id2, "kind": "ghost" if id2 == ghost else "radio", "value": str(opts[i][0]), "label": str(opts[i][1]), "rect": rects[i]})
			radio_rows.append({"id": id2, "label": word(id2), "inline": true, "opt_ws": [], "h": h})
		elif _is_cycle(id2):
			var chev: float = maxf(h * 0.5, 24.0)
			var ex2: float = r.end.x - maxf(h * 0.25, 10.0)
			var vw: float = _widest_cycle(id2, fs_o2)
			var right_r := Rect2(ex2 - chev, r.position.y, chev, h)
			var value_r := Rect2(right_r.position.x - vw, r.position.y, vw, h)
			var left_r := Rect2(value_r.position.x - chev, r.position.y, chev, h)
			items.append({"row": id2, "kind": "cycle", "part": "left", "value": "-1", "label": "", "rect": left_r})
			items.append({"row": id2, "kind": "cycle", "part": "value", "value": "1", "label": "", "rect": value_r})
			items.append({"row": id2, "kind": "cycle", "part": "right", "value": "1", "label": "", "rect": right_r})
			if id2 == "psize" and cfg.has("ground"):
				# Left of the arrows the row is a door: pressing it opens "Where the fight starts". The arrows step the size and nothing else.
				var door := Rect2(r.position, Vector2(left_r.position.x - r.position.x, h))
				var name_fs: int = UiStartsSheet.fit(UiStarts.label(str(cfg.get("ground", ""))), fs_o2, door.size.x - maxf(h * 0.4, 14.0) - h * 0.33, 0.5)   # a long name steps down by itself; the page's type is what it is without the pick
				items.append({"row": id2, "kind": "open", "value": "", "label": "", "rect": door, "fs": name_fs})
		else:
			items.append({"row": id2, "kind": "check", "value": "", "label": word(id2), "rect": r})
		yy += h + row_gap
	var more_up := Rect2(rx, y, row_w, mark_h) if (scrolled and from_row > 0) else Rect2()
	var more_down := Rect2(rx, rows_end, row_w, mark_h) if (scrolled and to_row < rail_drawn.size()) else Rect2()
	# The right side: the notice card, the "this match" card, Reduce flashing's line, the buttons.
	var margin: float = maxf(vp.x * 0.04, 24.0)
	var cw: float = minf(vp.x - rw - margin * 2.0, 780.0 * maxf(cs, 1.0))
	var cx: float = vp.x - margin - cw
	var cp: float = maxf(24.0 * cs, 14.0)
	var inner: float = cw - cp * 2.0
	var bh: float = maxf(tm, 60.0 * cs)
	var by: float = vp.y - maxf(vp.y * 0.06, 24.0) - bh
	var fs_n: int = UiText.px(21.0, cs)
	var kv: Array = []
	var you_val: String = word("pad" if str(cfg.get("p1", "kb")) == "pad" else "kb") + ", " + word("p1")
	var against_val: String = ""
	var net: bool = str(cfg.get("mode", "")).begins_with("lan")
	var mark_on: bool = page == PAGE_SETUP and UiData.feature("start_level_mark")
	var changed: Array = []   # the card's lines (by their left word) that are not as usual: the level, the enemy attacks
	if net:
		against_val = UiData.t("prompt.lan_friend")
	elif int(cfg.get("players", 1)) == 2 and str(cfg.get("mode", "")) != "horde":
		against_val = word("pad" if str(cfg.get("p2", "kb")) == "pad" else "kb") + ", " + word("p2")
	else:
		against_val = UiData.t("prompt.rail_the_computer") + ", " + word("ai_" + level_of(cfg.get("ai_level", DEFAULT_LEVEL)))
	if page == PAGE_SETUP:
		you_val = UiData.display_name(str(cfg.get("p1_fighter", ""))) + ", " + you_val
		if str(cfg.get("mode", "")) != "horde":
			against_val = UiData.display_name(str(cfg.get("p2_fighter", ""))) + ", " + against_val   # (a horde run is against the pack: no fighter to name)
		if cfg.has("ground"):
			kv.append([UiData.t("prompt.start_row"), planet_value(cfg)])
		elif UiModes.size_row() or (str(cfg.get("mode", "")) == "lan_join" and str(cfg.get("planet_size", "")) != ""):
			kv.append([word("psize"), UiModes.size_label(str(cfg.get("planet_size", "")))])
		if str(cfg.get("mode", "")).begins_with("lan") and UiData.horde_on():
			var match_is: String = str(cfg.get("join_mode" if str(cfg.get("mode", "")) == "lan_join" else "net_mode", "pile_on"))
			kv.append([word("net_mode"), match_name(match_is)])   # the joining player reads which match before readying up
		if str(cfg.get("mode", "")) == "lan_join" and str(cfg.get("join_start", "")) != "":
			kv.append([UiData.t("prompt.start_starts_on"), UiStarts.label(str(cfg.get("join_start", "")))])   # the host's pick, read before readying up
		var waves_set: int = 0
		if str(cfg.get("mode", "")) == "lan_join":
			waves_set = int(cfg.get("join_waves", 0))   # the host's count, as it was sent; 0 when it sent none
		elif UiData.host_waves() and (str(cfg.get("mode", "")) == "horde" or (str(cfg.get("mode", "")) == "lan" and net_pile(cfg))):
			waves_set = UiData.waves_of(cfg.get("waves"))
		if waves_set > 0:
			kv.append([word("waves"), str(waves_set)])
		if str(cfg.get("mode", "")) == "lan_join":
			if str(cfg.get("join_pace", "")) != "":
				kv.append([word("pace"), pace_label(str(cfg.get("join_pace", "")))])   # the host's, when it is not the usual speed
				if mark_on:
					changed.append(word("pace"))
		elif UiData.host_pace() and (str(cfg.get("mode", "")) == "horde" or (str(cfg.get("mode", "")) == "lan" and net_pile(cfg))):
			kv.append([word("pace"), pace_label(UiData.pace_of(cfg.get("pace", "")))])
			if mark_on and UiData.pace_of(cfg.get("pace", "")) != "":
				changed.append(word("pace"))
	kv.append([UiData.t("prompt.rail_you"), you_val])
	if page == PAGE_SETUP and str(cfg.get("mode", "")) == "horde" and int(cfg.get("players", 1)) == 2:
		kv.append([word("p2"), UiData.display_name(str(cfg.get("p2_fighter", ""))) + ", " + word("pad" if str(cfg.get("p2", "kb")) == "pad" else "kb")])   # a second player in Pile-On is with you, not against
	var pack_level: String = ""   # the level the "Against" line names for the pack; "" where it names no pack
	if page == PAGE_SETUP and str(cfg.get("mode", "")) == "horde":
		pack_level = level_of(cfg.get("ai_level", DEFAULT_LEVEL))
	elif mark_on and str(cfg.get("mode", "")) == "lan" and net_pile(cfg):
		pack_level = level_of(cfg.get("ai_level", DEFAULT_LEVEL))   # a network Pile-On: the friend is with you, and the pack is what you are against
	elif mark_on and str(cfg.get("mode", "")) == "lan_join" and cfg.has("join_level") and str(cfg.get("join_mode", "pile_on")) != "duel":
		pack_level = level_of(cfg.get("join_level", ""))   # the host's, as it was sent
	if pack_level != "":
		against_val = UiData.t("prompt.menu_against_pack") + ", " + word("ai_" + pack_level)
		if mark_on and pack_level != level_of(""):
			changed.append(UiData.t("prompt.rail_against"))
		if net:
			kv.append([UiData.t("prompt.lan_friend_fighter"), UiData.display_name(str(cfg.get("p2_fighter", "")))])   # the friend plays beside you: their fighter keeps its line
	kv.append([UiData.t("prompt.rail_against"), against_val])
	var pile_on: bool = page == PAGE_SETUP and str(cfg.get("mode", "")) == "horde"
	var note_text: String = ""
	if net:
		pass
	elif pile_on and int(cfg.get("players", 1)) == 1:
		note_text = str(st.get("join_line", ""))   # 1. nobody is "against the computer" here, and player two's fighter is listed for whoever joins: the card says how
	elif int(cfg.get("players", 1)) == 1:
		note_text = word("one_note")
	elif str(cfg.get("p1", "kb")) == "kb" and str(cfg.get("p2", "kb")) == "kb":
		note_text = word("both_kb")
	elif bool(st.get("pad_missing", false)):
		note_text = word("no_pad")
	if page == PAGE_SETUP and not UiModes.mirror_ok() and str(cfg.get("mode", "")) != "lan_join" and not (pile_on and int(cfg.get("players", 1)) == 1):
		note_text = (note_text + " " if note_text != "" else "") + UiData.t("prompt.no_mirror")
	var sub_lines: PackedStringArray = UiText.wrap(rf_line(cfg), fs_small, cw)
	var lh_s: float = UiText.height(fs_small) * 1.2
	# Legal's AI line, where this card is the first screen (a window too short for the list of modes): under Reduce flashing's line, in the type floor's size. It steps the cards' type down like the rest.
	var ai_text: String = str(st.get("ai_line", "")) if (page == "" and not mid) else ""
	var ai_fs: int = floor_px
	var ai_lines: PackedStringArray = UiText.wrap(ai_text, ai_fs, cw) if ai_text != "" else PackedStringArray()
	var ai_h: float = (UiText.height(ai_fs) * 1.2 * float(ai_lines.size()) + gap) if not ai_lines.is_empty() else 0.0
	var fs_n_used: int = fs_n
	var cards_fit: bool = false
	var side_kv: Array = []   # the joining PC's "Match" line, where its card has no room for it
	var side_r := Rect2()
	var notice_lines := PackedStringArray()
	var note_lines := PackedStringArray()
	var notice_h: float = 0.0
	var sum_h: float = 0.0
	var lh_n: float = 0.0
	var kv_lh: float = 0.0
	for fs_try in range(fs_n, floor_px - 1, -1):
		fs_n_used = fs_try
		lh_n = UiText.height(fs_try) * 1.25
		kv_lh = UiText.height(fs_try) * 1.7
		notice_lines = PackedStringArray() if mid else UiText.wrap(notice(cfg), fs_try, inner)
		notice_h = 0.0 if mid else (cp * 2.0 + UiText.height(fs_kicker) * 1.5 + lh_n * float(notice_lines.size()))
		note_lines = UiText.wrap(note_text, fs_small, inner) if note_text != "" else PackedStringArray()
		sum_h = cp * 2.0 + UiText.height(fs_kicker) * 1.5 + kv_lh * float(kv.size()) + (lh_s * float(note_lines.size()) + gap if note_text != "" else 0.0)
		var total: float = top + (0.0 if mid else notice_h + gap * 2.0) + sum_h + gap * 1.5 + lh_s * float(sub_lines.size()) + ai_h
		if total <= by - gap:
			cards_fit = true
			break
	# A window too short for both cards: the summary goes (it repeats the rows) and the notice stays whole.
	if not cards_fit and scroll and page == PAGE_SETUP:
		for fs_try2 in range(fs_n, floor_px - 1, -1):
			fs_n_used = fs_try2
			lh_n = UiText.height(fs_try2) * 1.25
			notice_lines = PackedStringArray() if mid else UiText.wrap(notice(cfg), fs_try2, inner)
			notice_h = 0.0 if mid else (cp * 2.0 + UiText.height(fs_kicker) * 1.5 + lh_n * float(notice_lines.size()))
			if top + (0.0 if mid else notice_h + gap * 2.0) + lh_s * float(sub_lines.size()) + ai_h <= by - gap:
				cards_fit = true
				break
		note_text = ""
		note_lines = PackedStringArray()
		sum_h = 0.0
		# On the joining PC the list repeats no rows, and which match it is must be read before it is accepted. The line stays on the card only where the warning,
		# at the size it just got, still has room over it: the warning is never made smaller for it. Otherwise it goes under the switches, in the left column.
		var named: Array = kv.filter(func(e): return str(e[0]) == word("net_mode")) if str(cfg.get("mode", "")) == "lan_join" else []
		kv = []
		if not named.is_empty():
			var one_h: float = cp * 2.0 + UiText.height(fs_kicker) * 1.5 + UiText.height(fs_n_used) * 1.7
			if top + (0.0 if mid else notice_h + gap * 2.0) + one_h + gap * 1.5 + lh_s * float(sub_lines.size()) + ai_h <= by - gap:
				kv = named
				kv_lh = UiText.height(fs_n_used) * 1.7
				sum_h = one_h
			else:
				var line := Rect2(rx, rows_end + gap, row_w, UiText.height(fs_r) * 1.7)
				var wide: float = UiText.width(str(named[0][0]), fs_r) + UiText.width(str(named[0][1]), fs_r) + maxf(line.size.y * 0.4, 14.0) + maxf(line.size.y * 0.3, 12.0) + gap * 2.0
				if line.end.y <= hint_top and wide <= line.size.x:
					side_kv = named[0]
					side_r = line
	var notice_card := Rect2() if mid else Rect2(cx, top, cw, notice_h)
	var sum_top: float = top + (0.0 if mid else notice_h + gap * 2.0)
	var sum_card := Rect2(cx, sum_top, cw, sum_h) if sum_h > 0.0 else Rect2()
	# The marked lines, each inside its own line's height, so nothing else on the page moves: bigger, as big as the card's width takes, in a box with a bar.
	var kv_marks: Array = []
	if sum_h > 0.0:
		var ky0: float = sum_top + cp + UiText.height(fs_kicker) * 1.5
		for i in range(kv.size()):
			if not changed.has(str(kv[i][0])):
				continue
			var fs_m: int = maxi(int(round(float(fs_n_used) * MARK_SCALE)), fs_n_used)
			while fs_m > fs_n_used and UiText.width(str(kv[i][0]), fs_m) + UiText.width(str(kv[i][1]), fs_m) + gap * 3.0 > inner:
				fs_m -= 1
			kv_marks.append({"i": i, "fs": fs_m, "rect": Rect2(cx + cp * 0.4, ky0 + kv_lh * float(i) + 1.0, cw - cp * 0.8, kv_lh - 2.0), "bar": clampf(cp * 0.3, 4.0, 10.0)})
	var sub_pos := Vector2(cx, sum_top + sum_h + gap * 1.5 + UiText.ascent(fs_small))
	var ai_rect := Rect2()
	var ai_pos := Vector2()
	if not ai_lines.is_empty():
		ai_rect = Rect2(cx, sum_top + sum_h + gap * 1.5 + lh_s * float(sub_lines.size()) + gap, cw, ai_h - gap)
		ai_pos = Vector2(cx, ai_rect.position.y + UiText.ascent(ai_fs))
	# The buttons: Start in gold at the right end, the quiet ones to its left.
	var fs_b: int = maxi(fs_r, floor_px)
	var bpad: float = maxf(28.0 * cs, 16.0)
	var start_w: float = UiText.width(word("start"), fs_b) + bpad * 2.0
	var start_r := Rect2(vp.x - margin - start_w, by, start_w, bh)
	var bx: float = start_r.position.x - gap * 2.0
	var buttons: Array = [{"row": "start", "kind": "button", "value": "", "label": word("start"), "rect": start_r}]
	for bid in ["not_now", "back", "quit"]:
		if list.has(bid):
			var blabel: String = UiData.t("prompt.rail_hint_back") if (bid == "back" and page == PAGE_SETUP) else word(bid)
			var bw2: float = UiText.width(blabel, fs_b) + bpad * 1.6
			buttons.append({"row": bid, "kind": "button", "value": "", "label": blabel, "rect": Rect2(bx - bw2, by, bw2, bh)})
			bx -= bw2 + gap * 2.0
	for b in buttons:
		items.append(b)
		row_boxes[str(b["row"])] = b["rect"]
	# Fit.
	var fits: bool = rows_fit and cards_fit and rows_end + (more_down.size.y if more_down.size.y > 0.0 else gap) <= hint_top and title_lines.size() <= 2
	for tl in title_lines:
		if UiText.width(str(tl), fs_title) > rw - x0 * 1.5:
			fits = false
	fits = fits and cw >= 300.0 * minf(cs, 1.0) and bx + gap * 2.0 >= rw + gap
	for kvp in kv:
		if UiText.width(str(kvp[0]), fs_n_used) + UiText.width(str(kvp[1]), fs_n_used) + gap * 3.0 > inner:
			fits = false
	fits = fits and UiPause.hints_fit(entries, hint_lines, hint_sep, hint_room)
	var screen := Rect2(Vector2.ZERO, vp)
	for it in items:
		var rr: Rect2 = it["rect"]
		if not UiRail.holds(screen, rr) or rr.size.y < tm - 0.01:
			fits = false
	for i in range(items.size()):
		for j in range(i + 1, items.size()):
			if UiRail.meets(items[i]["rect"], items[j]["rect"]):
				fits = false
	var focus: int = clampi(int(st.get("focus", 0)), 0, list.size() - 1)
	var bar_since: float = float(st.get("bar_since", 99.0))
	var prev: int = int(st.get("prev", -1))
	var bar_vis: bool = focus < rail_ids.size()
	if scrolled and (prev < from_row or prev >= to_row):
		prev = -1
	return {"rail": true, "page": page, "card": screen, "rail_rect": rail, "title": title, "title_lines": title_lines, "title_pos": title_pos, "kicker": UiData.t("prompt.rail_kicker") if tight < 2 else "", "kicker_pos": Vector2(x0, top + UiText.ascent(fs_kicker)), "lh_title": lh_title, "tight": tight,
		"items": items, "rows": list, "row_boxes": row_boxes, "row_ys": row_ys, "rail_ids": rail_ids, "rail_drawn": shown, "scroll": scrolled, "from": from_row, "to": to_row, "more_up": more_up, "more_down": more_down, "radio_rows": radio_rows, "fs": fs_r, "fs_o": fs_o2, "fs_s": fs_small, "fs_kicker": fs_kicker, "fs_title": fs_title, "fs_val": fs_val, "fs_n": fs_n_used, "fs_b": fs_b,
		"fits": fits, "tm": tm, "pad": cp, "gap": gap, "cs": cs, "focus": focus, "touch": false, "cfg": cfg, "stack": false, "total_h": vp.y, "area_h": vp.y, "x0": x0, "tog": Vector2(tog_w, tog_h),
		"notice_card": notice_card, "side_kv": side_kv, "side_r": side_r, "ai_lines": ai_lines, "ai_pos": ai_pos, "ai_fs": ai_fs, "ai_rect": ai_rect, "notice_lines": notice_lines, "notice_pos": notice_card.position, "lh": lh_n, "mid": mid, "sum_card": sum_card, "kv": kv, "kv_marks": kv_marks, "kv_lh": kv_lh, "note_text": note_text, "note_lines": note_lines, "note_pos": Vector2(), "note_w": inner, "lh_s": lh_s,
		"sub_lines": sub_lines, "sub_pos": sub_pos, "version": version, "version_pos": ver["pos"], "hints": entries, "hint_lines": hint_lines, "hint_gh": hint_gh, "hint_fs": fs_small, "hint_top": hint_top, "hint_sep": hint_sep, "hint_lh": hint_lh, "device": device, "style": style, "vp_y": vp.y,
		"slide": UiRail.slide(float(st.get("since", 99.0)), reduced), "bar_t": 1.0 if (reduced or prev < 0) else clampf(bar_since / UiRail.BAR_SECS, 0.0, 1.0),
		"bar_y": UiRail.bar_y(row_ys, focus, prev, bar_since, reduced) if bar_vis else 0.0, "bar_vis": bar_vis}


## The widest of the setup rows at these type sizes: the label, and what the row shows at its right.
static func _rows_width(ids: Array, cfg: Dictionary, fs: int, fs_o: int, rh: float, opt_pad: float, gap: float, cs: float, tog_w: float) -> float:
	var most: float = 0.0
	for id in ids:
		var need: float = UiText.width(_label(id, cfg), fs) + maxf(rh * 0.7, 24.0)
		if _is_radio(id):
			for o in _rail_options(id):
				need += UiText.width(str(o[1]), fs_o) + opt_pad * 2.0 + gap
			need += 16.0 * cs
		elif _is_cycle(id):
			need += _widest_cycle(id, fs_o) + maxf(rh * 1.0, 48.0) + 16.0 * cs
		else:
			need += tog_w + 16.0 * cs
		most = maxf(most, need)
	return most


static func _is_radio(id: String) -> bool:
	return id in ["players", "net_mode", "p1", "p2", "ai"]


## A row that steps through a list (the fighters): its label, then the chosen one between two arrows.
static func _is_cycle(id: String) -> bool:
	return id in ["f1", "f2", "psize", "waves", "pace"]


## The words for an attack speed.
static func pace_label(pace: String) -> String:
	return word("pace_slower" if pace == "slower" else "pace_normal")


## The planet row's value: its size, and where the fight starts when that can be picked.
static func planet_value(cfg: Dictionary) -> String:
	var size: String = UiModes.size_label(str(cfg.get("planet_size", "")))
	if not cfg.has("ground"):
		return size
	var where: String = UiStarts.label(str(cfg.get("ground", "")))
	return UiData.t("prompt.start_value").replace("{size}", size).replace("{start}", where) if size != "" else where


## The widest name the "Starts on" row can show.
static func _widest_start(fs: int) -> float:
	var w: float = 0.0
	for c in [UiStarts.SURPRISE] + UiStarts.KINDS:
		w = maxf(w, UiText.width(UiStarts.label(str(c)), fs))
	return w


## A rail row's label: the fighter rows say whose they are ("Computer's fighter" when the computer plays).
static func _label(id: String, cfg: Dictionary) -> String:
	if id == "ai" and (str(cfg.get("mode", "")) == "horde" or (str(cfg.get("mode", "")) == "lan" and UiData.feature("start_level_mark"))):
		return word("level")   # in Pile-On the computer is the pack: the row says what it sets
	if id == "f2" and str(cfg.get("mode", "")) == "horde":
		return word("f2")   # a second player may join a horde run: this is their fighter, not a computer's
	if id == "f2" and str(cfg.get("mode", "")) == "lan":
		return UiData.t("prompt.lan_friend_fighter")
	if id == "f2":
		return word("f2" if int(cfg.get("players", 1)) == 2 else "fc")
	if id == "psize":
		return UiData.t("prompt.start_row") if cfg.has("ground") else word("psize")
	return word(id)   # "waves" among them


## The widest fighter name at a size (the arrows' value space).
static func _widest_fighter(fs: int) -> float:
	var w: float = 0.0
	for id in UiModes.fighters():
		w = maxf(w, UiText.width(UiData.display_name(str(id)), fs))
	return w + 12.0


## The widest value of a cycle row: a fighter's name, or a size's word.
static func _widest_cycle(id: String, fs: int) -> float:
	if id == "waves":
		return UiText.width(str(UiData.WAVES_MAX), fs) + 24.0
	if id == "pace":
		return maxf(UiText.width(pace_label(""), fs), UiText.width(pace_label("slower"), fs)) + 12.0
	if id != "psize":
		return _widest_fighter(fs)
	var w: float = 0.0
	for s in UiModes.sizes():
		w = maxf(w, UiText.width(UiModes.size_label(str(s)), fs))
	return w + 12.0


static func draw_rail(ci: CanvasItem, p: Dictionary) -> void:
	if str(p.get("page", "")) == PAGE_MODES or str(p.get("page", "")) == PAGE_QUIT:
		draw_list_rail(ci, p)
		return
	var vp: Vector2 = ci.size if ci is Control else Vector2(1920, 1080)
	var cs: float = float(p["cs"])
	var cfg: Dictionary = p["cfg"]
	var rail: Rect2 = p["rail_rect"]
	var sl: float = float(p["slide"])
	var off: float = -(1.0 - sl) * rail.size.x   # the rail slides in from its own edge, the right side from the right edge
	var coff: float = (1.0 - sl) * (vp.x - rail.size.x)
	var shift := Vector2(off, 0.0)
	var cshift := Vector2(coff, 0.0)
	var ink := Color(UiLook.col(UiLook.INK))
	var dim := Color(UiLook.col(UiLook.INK_DIM))
	var dark := Color(UiLook.col(UiLook.INK_DARK))
	var focus_id: String = str((p["rows"] as Array)[int(p["focus"])])
	UiText.no_outline = true
	ci.draw_rect(Rect2(Vector2.ZERO, vp), Color(0.02, 0.03, 0.06, 1.0))   # a plain dark ground: the Rail is the frame, so no ground line behind it
	UiRail.draw_panel(ci, rail, off)
	UiText.draw(ci, str(p["kicker"]).to_upper(), (p["kicker_pos"] as Vector2) + shift, int(p["fs_kicker"]), Color(dim, 0.9), -1)
	var tp: Vector2 = (p["title_pos"] as Vector2) + shift
	for tl in p["title_lines"]:
		UiText.draw(ci, str(tl), tp, int(p["fs_title"]), ink, -1)
		tp.y += float(p["lh_title"])
	var boxes: Dictionary = p["row_boxes"]
	var by: float = float(p["bar_y"])
	var fs: int = int(p["fs"])
	var fs_o: int = int(p["fs_o"])
	var rail_ids: Array = p["rail_ids"]
	var drawn: Array = p.get("rail_drawn", rail_ids)
	if bool(p["bar_vis"]) and not drawn.is_empty():
		var r0: Rect2 = boxes[drawn[0]]
		UiRail.draw_bar(ci, Rect2(Vector2(r0.position.x + off, by), r0.size), cs)
	_draw_more(ci, p, shift)
	for id in drawn:
		var r: Rect2 = boxes[id]
		var rs := Rect2(r.position + shift, r.size)
		var ghost_row: bool = (p["items"] as Array).any(func(g): return str(g["row"]) == id and str(g["kind"]) == "ghost")
		var lit: bool = not ghost_row and bool(p["bar_vis"]) and absf(r.position.y - by) < r.size.y * 0.5
		if id == "psize" and cfg.has("ground"):
			# Two lines: what the row is, and under it where the fight starts, with the sign that it leads to a screen.
			var under: String = UiStarts.label(str(cfg.get("ground", "")))
			var ux: float = rs.position.x + maxf(rs.size.y * 0.4, 14.0)   # both lines, and the rows round them, start at one place
			UiText.draw(ci, _label(id, cfg), Vector2(ux, rs.position.y + rs.size.y * 0.29 + float(fs) * 0.35), fs, Color(dark) if lit else Color(UiLook.col(UiLook.INK)), -1)
			var uc := Color(dark, 0.85) if lit else Color(dim, 0.95)
			var uy: float = rs.position.y + rs.size.y * 0.76
			var ufs: int = fs_o
			for it0 in p["items"]:
				if str(it0["row"]) == id and str(it0["kind"]) == "open":
					ufs = int(it0.get("fs", fs_o))
			UiText.draw(ci, under, Vector2(ux, uy + float(ufs) * 0.35), ufs, uc, -1)
			UiIcons.chevron(ci, Vector2(ux + UiText.width(under, ufs) + rs.size.y * 0.22, uy), rs.size.y * 0.11, 1.0, maxf(2.0, cs * 2.5), uc)
		else:
			UiRail.draw_row_text(ci, rs, _label(id, cfg), "", lit, fs, int(p["fs_val"]), not ghost_row)
		if _is_cycle(id):
			var fkey: String = str(cfg.get("p1_fighter" if id == "f1" else "p2_fighter", ""))
			var cycle_text: String = UiModes.size_label(str(cfg.get("planet_size", ""))) if id == "psize" else (str(UiData.waves_of(cfg.get("waves"))) if id == "waves" else (pace_label(UiData.pace_of(cfg.get("pace", ""))) if id == "pace" else UiData.display_name(fkey)))
			var dimc: Color = Color(dark, 0.8) if lit else Color(dim, 0.95)
			var inkc: Color = dark if lit else ink
			for itc in p["items"]:
				if str(itc["row"]) != id or str(itc["kind"]) != "cycle":
					continue
				var rc: Rect2 = itc["rect"]
				var rcs := Rect2(rc.position + shift, rc.size)
				match str(itc["part"]):
					"left":
						UiIcons.chevron(ci, rcs.get_center(), rcs.size.y * 0.18, -1.0, maxf(2.0, cs * 2.5), dimc)
					"right":
						UiIcons.chevron(ci, rcs.get_center(), rcs.size.y * 0.18, 1.0, maxf(2.0, cs * 2.5), dimc)
					"value":
						UiText.draw(ci, cycle_text, Vector2(rcs.get_center().x, rcs.get_center().y + float(fs_o) * 0.35), fs_o, inkc, 0)
		elif _is_radio(id):
			var chosen: String = str(int(cfg.get("players", 1))) if id == "players" else (level_of(cfg.get("ai_level", DEFAULT_LEVEL)) if id == "ai" else str(cfg.get(id, "pile_on" if id == "net_mode" else "kb")))
			for it in p["items"]:
				if str(it["row"]) != id or not (str(it["kind"]) in ["radio", "ghost"]):
					continue
				var orc: Rect2 = it["rect"]
				var o_r := Rect2(orc.position + shift, orc.size)
				if ghost_row:
					UiText.draw(ci, str(it["label"]), Vector2(o_r.get_center().x, o_r.get_center().y + float(fs_o) * 0.35), fs_o, Color(dim, 0.4), 0)
					continue
				var on: bool = str(it["value"]) == chosen
				if on:
					var inset: float = maxf(o_r.size.y * 0.16, 4.0)
					UiIcons.rrect(ci, o_r.grow_individual(0.0, -inset, 0.0, -inset), o_r.size.y * 0.3, UiRail.GOLD if lit else Color(ink, 0.16), Color(0, 0, 0, 0) if lit else Color(ink, 0.7), 1.5)
				var tcol: Color = (dark if on else Color(dark, 0.65)) if lit else (ink if on else Color(dim, 0.9))
				UiText.draw(ci, str(it["label"]), Vector2(o_r.get_center().x, o_r.get_center().y + float(fs_o) * 0.35), fs_o, tcol, 0)
		else:
			var tg: Vector2 = p["tog"]
			var on2: bool = bool(cfg.get(id, true))
			var tr := Rect2(rs.end.x - maxf(rs.size.y * 0.3, 12.0) - tg.x, rs.get_center().y - tg.y * 0.5, tg.x, tg.y)
			var track: Color = (dark if on2 else Color(dark, 0.3)) if lit else (Color(ink, 0.92) if on2 else Color(ink, 0.18))
			UiIcons.rrect(ci, tr, tg.y * 0.5, track, Color(dark, 0.7) if lit else Color(ink, 0.6), 1.5)
			var kx: float = tr.end.x - tg.y * 0.5 if on2 else tr.position.x + tg.y * 0.5
			var knob: Color = (ink if on2 else Color(dark, 0.8)) if lit else (dark if on2 else Color(dim, 0.95))
			ci.draw_circle(Vector2(kx, tr.get_center().y), tg.y * 0.34, knob)
	if str(p["version"]) != "":
		UiText.draw(ci, str(p["version"]), (p["version_pos"] as Vector2) + shift, int(p["fs_s"]), Color(dim, 0.8), -1)
	# The hint strip.
	var entries: Array = p["hints"]
	var hy: float = float(p["hint_top"]) + float(p["hint_lh"]) * 0.5
	for ln in p["hint_lines"]:
		UiRail.draw_hints(ci, entries.slice(int(ln[0]), int(ln[1])), float(p["x0"]) + off, hy, float(p["hint_gh"]), int(p["hint_fs"]), float(p.get("hint_sep", float(p["gap"]) * 3.0)), 1.0)
		hy += float(p["hint_lh"])
	var side: Rect2 = p.get("side_r", Rect2())
	if side.size.y > 0.0:   # the joining PC's "Match", under the switches: a line to read, not a row to press
		var ss := Rect2(side.position + shift, side.size)
		var side_base: float = ss.get_center().y + float(fs) * 0.35
		UiText.draw(ci, str(p["side_kv"][0]), Vector2(ss.position.x + maxf(ss.size.y * 0.4, 14.0), side_base), fs, Color(dim, 0.95), -1)
		UiText.draw(ci, str(p["side_kv"][1]), Vector2(ss.end.x - maxf(ss.size.y * 0.3, 12.0), side_base), fs, ink, 1)
	# The right side: the notice, what the choices make, Reduce flashing's line, the buttons.
	var fs_n: int = int(p["fs_n"])
	if not bool(p["mid"]):
		var nc: Rect2 = p["notice_card"]
		var lines: Array = []
		for nl0 in p["notice_lines"]:
			lines.append({"t": str(nl0), "dim": false})
		UiRail.draw_card(ci, Rect2(nc.position + cshift, nc.size), UiData.t("prompt.rail_read_first"), lines, int(p["fs_kicker"]), fs_n, cs)
	var sc: Rect2 = p["sum_card"]
	var src := Rect2(sc.position + cshift, sc.size)
	if sc.size.x > 0.0:   # (a window too short for both cards has none: ui_menu _rail_layout)
		UiRail.draw_card(ci, src, UiData.t("prompt.rail_this_match"), [], int(p["fs_kicker"]), fs_n, cs)
	var cp: float = float(p["pad"])
	var ky: float = src.position.y + cp + UiText.height(int(p["fs_kicker"])) * 1.5
	var marks: Array = p.get("kv_marks", [])
	var line_i: int = 0
	for kvp in p["kv"]:
		var fs_l: int = fs_n
		var lab_c := Color(dim, 0.95)
		var val_c: Color = ink
		for m in marks:
			if int(m["i"]) != line_i:
				continue
			# Not by colour alone: the words are bigger, the line has a box round it and a solid bar at its left.
			var mr: Rect2 = m["rect"]
			var mrs := Rect2(mr.position + cshift, mr.size)
			UiIcons.rrect(ci, mrs, mrs.size.y * 0.18, Color(UiRail.GOLD, 0.16), Color(UiRail.GOLD, 1.0), maxf(2.0, cs * 2.5))
			ci.draw_rect(Rect2(mrs.position, Vector2(float(m["bar"]), mrs.size.y)), UiRail.GOLD)
			fs_l = int(m["fs"])
			lab_c = ink
			val_c = UiRail.GOLD
		var base: float = ky + float(p["kv_lh"]) * 0.5 + float(fs_l) * 0.35
		UiText.draw(ci, str(kvp[0]), Vector2(src.position.x + cp, base), fs_l, lab_c, -1)
		UiText.draw(ci, str(kvp[1]), Vector2(src.end.x - cp, base), fs_l, val_c, 1)
		ky += float(p["kv_lh"])
		line_i += 1
	if str(p["note_text"]) != "":
		var ny: float = ky + 2.0
		for nl in p["note_lines"]:
			UiText.draw(ci, str(nl), Vector2(src.position.x + cp, ny + UiText.ascent(int(p["fs_s"]))), int(p["fs_s"]), Color(dim, 0.95), -1)
			ny += float(p["lh_s"])
	var sy: float = (p["sub_pos"] as Vector2).y
	for sln in p["sub_lines"]:
		UiText.draw(ci, str(sln), Vector2((p["sub_pos"] as Vector2).x + coff, sy), int(p["fs_s"]), Color(dim, 0.95), -1)
		sy += float(p["lh_s"])
	var aiy: Vector2 = (p.get("ai_pos", Vector2()) as Vector2) + Vector2(coff, 0.0)
	for aln in p.get("ai_lines", PackedStringArray()):
		UiText.draw(ci, str(aln), aiy, int(p["ai_fs"]), Color(dim, 0.95), -1)
		aiy.y += UiText.height(int(p["ai_fs"])) * 1.2
	for it2 in p["items"]:
		if str(it2["kind"]) != "button":
			continue
		var br: Rect2 = it2["rect"]
		var brs := Rect2(br.position + cshift, br.size)
		var primary: bool = str(it2["row"]) == "start"
		UiIcons.rrect(ci, brs, brs.size.y * 0.25, UiRail.GOLD if primary else Color(0, 0, 0, 0), Color(0, 0, 0, 0) if primary else Color(ink, 0.9), 1.8)
		UiText.draw(ci, str(it2["label"]), Vector2(brs.get_center().x, brs.get_center().y + float(p["fs_b"]) * 0.35), int(p["fs_b"]), Color(0.09, 0.07, 0.04) if primary else ink, 0)
		if focus_id == str(it2["row"]):
			UiIcons.rrect(ci, brs.grow(4.0 * cs), brs.size.y * 0.3, Color(0, 0, 0, 0), ink, 3.0)
	UiText.no_outline = false


# --- The A1 pages: the list of modes and Quit's question (docs/ui/menus-a1.md) ---------------------------------------------------

## A rail of plain rows and a card for the lit one: the modes (a row each; the ones not built yet say "Coming" and cannot be started), Back to the match, Not now, Quit; or Quit's two answers. `st` is as for `plan`
## with page "modes" or "quit", plus {device, style, since, prev, bar_since, reduced, version}. Same keys as `rail_plan`, so the HUD's input and the sig work on every page.
static func rail_list_plan(vp: Vector2, s: float, dp: float, st: Dictionary) -> Dictionary:
	var first: Dictionary = _list_layout(vp, s, dp, st, 0, false)
	if bool(first["fits"]):
		return first
	# A small window: the rows close up first (no gap, the smallest touch height, no kicker line), then the title takes the rows' size, and a list that is still too long scrolls (`from` in st: the first row shown last time).
	for tight in [1, 2]:
		var p: Dictionary = _list_layout(vp, s, dp, st, tight, false)
		if bool(p["fits"]):
			return p
	return _list_layout(vp, s, dp, st, 2, true)


static func _list_layout(vp: Vector2, s: float, dp: float, st: Dictionary, tight: int, scroll: bool) -> Dictionary:
	var cfg: Dictionary = st.get("cfg", {})
	var page: String = str(st.get("page", PAGE_MODES))
	var mid: bool = bool(st.get("mid_match", false))
	var not_now: bool = bool(st.get("not_now", false))
	var list: Array = rows_page(page, cfg, mid, not_now)
	var m: Dictionary = UiRail.metrics(vp, s, dp)
	var cs: float = float(m["cs"])
	var tm: float = float(m["tm"])
	var x0: float = float(m["x0"])
	var gap: float = float(m["gap"])
	var rw: float = maxf(float(m["rw"]), clampf(vp.x * 0.34, 340.0, 520.0 * maxf(cs, 1.0)))
	var rail := Rect2(0.0, 0.0, rw, vp.y)
	var rx: float = x0 * 0.55
	var row_w: float = rw - rx * 2.0
	var device: String = str(st.get("device", "kbd"))
	var style: String = str(st.get("style", "neutral"))
	var reduced: bool = bool(st.get("reduced", false))
	var fs_kicker: int = int(m["fs_kicker"])
	var fs_title: int = int(m["fs_title"]) if tight < 2 else int(m["fs_row"])
	var fs_row: int = int(m["fs_row"])
	var fs_val: int = int(m["fs_val"])
	var fs_small: int = int(m["fs_small"])
	var top: float = maxf(vp.y * 0.04, 20.0 * cs) if tight == 0 else maxf(vp.y * 0.025, 10.0 * cs)   # a list can be long: its header sits higher than the other screens'
	var title: String = UiData.t("prompt.pause_quit_ask") if page == PAGE_QUIT else UiData.t("prompt.modes_title")
	var title_lines: PackedStringArray = UiText.wrap(title, fs_title, rw - x0 * 2.0)
	var lh_title: float = UiText.height(fs_title) * 1.1
	var y: float = top + (UiText.height(fs_kicker) * 1.3 if tight == 0 else 0.0)
	var title_pos := Vector2(x0, y + UiText.ascent(fs_title))
	y += lh_title * float(title_lines.size()) + gap * (3.0 if tight == 0 else 1.0)
	if tight > 0:
		y = ceilf(y)   # closed-up rows sit on whole pixels
	# The rows: label at the left, "Coming" (or nothing) at the right.
	var labels: Array = []
	var values: Array = []
	var details: Array = []
	var enabled: Array = []
	for id in list:
		var sid: String = str(id)
		var md: Dictionary = UiModes.mode(sid)
		if not md.is_empty():
			labels.append(UiModes.label_of(md))
			var ready: bool = UiModes.ready(sid)
			values.append("" if ready else UiData.t("prompt.mode_coming"))
			details.append(UiModes.detail_of(md))
			enabled.append(ready)
		else:
			var lab: String = sid
			match sid:
				"back":
					lab = word("back")
				"not_now":
					lab = word("not_now")
				"quit":
					lab = UiData.t("prompt.menu_quit")
				"quit_yes":
					lab = UiData.t("prompt.pause_quit_yes")
				"quit_no":
					lab = UiData.t("prompt.pause_quit_no")
			labels.append(lab)
			values.append("")
			details.append("")
			enabled.append(true)
	var rh: float = maxf(tm, float(m["rh"]) * 0.92) if tight == 0 else ceilf(tm)
	var row_gap: float = gap * 0.5 if tight == 0 else 0.0
	var fs_r: int = fs_row
	var lo: int = maxi(int(floor(float(fs_row) * 0.8)), maxi(int(UiLook.text_floor), 12))
	var rows_fit: bool = false
	var row_pad: float = maxf(rh * 1.2, 40.0) if tight == 0 else maxf(rh * 0.7, 24.0) + 10.0   # the small steps keep only what the words' margins and the space between them need
	if tight > 0:   # a small window has room to the right: the rail takes it before the names give up their size (large text stays large)
		var full: float = 0.0
		for i in range(list.size()):
			full = maxf(full, UiText.width(str(labels[i]), fs_row) + UiText.width(str(values[i]), mini(fs_val, fs_row)) + row_pad)
		rw = clampf(ceilf(full + rx * 2.0), rw, maxf(rw, vp.x * 0.46))
		rail = Rect2(0.0, 0.0, rw, vp.y)
		row_w = rw - rx * 2.0
	var fs_v: int = fs_val
	while fs_r >= lo:
		rows_fit = true
		fs_v = fs_val if tight == 0 else mini(fs_val, fs_r)   # "Coming" is never larger than the name beside it
		for i in range(list.size()):
			if UiText.width(str(labels[i]), fs_r) + UiText.width(str(values[i]), fs_v) + row_pad > row_w:
				rows_fit = false
		if rows_fit:
			break
		fs_r -= 1
	fs_r = maxi(fs_r, lo)
	if scroll and not rows_fit:   # longer words still (another language): the last step goes a little wider yet before it gives up, or the entries would go with the list
		var need: float = 0.0
		for i in range(list.size()):
			need = maxf(need, UiText.width(str(labels[i]), fs_r) + UiText.width(str(values[i]), fs_v) + row_pad)
		rw = minf(ceilf(need + rx * 2.0), maxf(rw, vp.x * 0.55))
		rail = Rect2(0.0, 0.0, rw, vp.y)
		row_w = rw - rx * 2.0
		rows_fit = need <= row_w
	# The hint strip.
	var hint_gh: float = maxf(26.0 * cs, 22.0)
	var back_word: String = UiData.t("prompt.pause_quit_no") if page == PAGE_QUIT else (word("back") if mid else (UiData.t("prompt.rail_hint_not_now") if not_now else ""))
	var pairs: Array = [["move", UiData.t("prompt.rail_hint_choose")], ["accept", UiData.t("prompt.rail_hint_select")]]
	if back_word != "":
		pairs.append(["back", back_word])
	var entries: Array = UiRail.hint_entries(device, style, pairs, hint_gh, fs_small)
	var hint_sep: float = gap * (3.0 if tight == 0 else 2.0)
	var hint_room: float = rw - x0 * 2.0 if tight == 0 else rw - x0 - gap
	var hint_lines: Array = []
	var line_w: float = 0.0
	var from_i: int = 0
	for i in range(entries.size()):
		var w2: float = float(entries[i]["w"])
		if i > from_i and line_w + hint_sep + w2 > hint_room:
			hint_lines.append([from_i, i])
			from_i = i
			line_w = 0.0
		line_w += (hint_sep if i > from_i else 0.0) + w2
	hint_lines.append([from_i, entries.size()])
	var hint_lh: float = hint_gh * 1.5
	var version: String = str(st.get("version", ""))
	var ver: Dictionary = UiRail.version_block(vp, x0, fs_small, version)
	var hint_top: float = vp.y - maxf(vp.y * 0.04, 12.0) - hint_lh * float(hint_lines.size()) - float(ver["h"])
	var version_pos: Vector2 = ver["pos"]
	# A long list (Back, or Not now, above Quit) on a short screen: where the version line under the hints would push the rows out, it stands at the right end of the last hint line instead, if both fit
	# there, and the rows have its height. Without that the list did not fit at 1280 by 720 from a match, and the game fell back to the one-screen menu.
	var rows_need: float = y + float(list.size()) * rh + float(maxi(list.size() - 1, 0)) * row_gap
	if version != "" and rows_need + gap > hint_top:
		var last: Array = hint_lines[hint_lines.size() - 1]
		var last_w: float = 0.0
		for i in range(int(last[0]), int(last[1])):
			last_w += (hint_sep if i > int(last[0]) else 0.0) + float(entries[i]["w"])
		var vw: float = UiText.width(version, fs_small)
		if last_w + gap * 3.0 + vw <= rw - x0 * 2.0:
			hint_top += float(ver["h"])
			var line_mid: float = hint_top + hint_lh * (float(hint_lines.size()) - 0.5)
			version_pos = Vector2(rw - x0 - vw, line_mid + UiText.ascent(fs_small) - UiText.height(fs_small) * 0.5)
	# The rows: all of them, or on a window too short for them the run that keeps the lit one in view, with a mark above and below where the list goes on.
	var n: int = list.size()
	var lit_at: int = clampi(int(st.get("focus", 0)), 0, maxi(n - 1, 0))
	var hs: Array = []
	for i in range(n):
		hs.append(rh)
	var from_row: int = 0
	var to_row: int = n
	var rows_top: float = y
	var scrolled: bool = scroll and rows_need + gap > hint_top
	var mark_h: float = ceilf(maxf(16.0 * cs, 12.0))
	if scrolled:
		var w: Dictionary = UiRail.window(hs, row_gap, lit_at, hint_top - gap - y - mark_h * 2.0, int(st.get("from", 0)))
		from_row = int(w["from"])
		to_row = int(w["to"])
		rows_top = y + mark_h
	var items: Array = []
	var row_boxes: Dictionary = {}
	var row_ys: Array = []
	var yy: float = rows_top - float(from_row) * (rh + row_gap)
	var rows_end: float = rows_top
	for i in range(n):
		var r := Rect2(rx, yy, row_w, rh)
		var sid2: String = str(list[i])
		row_ys.append(yy)   # every row's place, shown or not: the lit bar slides between them
		if i >= from_row and i < to_row:
			row_boxes[sid2] = r
			items.append({"row": sid2, "idx": i, "kind": "mode" if not UiModes.mode(sid2).is_empty() else "button", "value": "ready" if bool(enabled[i]) else "coming", "label": str(labels[i]), "rect": r})
			rows_end = r.end.y
		yy += rh + row_gap
	var more_up := Rect2(rx, y, row_w, mark_h) if (scrolled and from_row > 0) else Rect2()
	var more_down := Rect2(rx, rows_end, row_w, mark_h) if (scrolled and to_row < n) else Rect2()
	# One quiet line under the list of modes (the first visit: a controller feels best), in the help text's ink; where there is no room for it, it is left out (it never makes the page not fit).
	var tip_lines := PackedStringArray()
	var tip_pos := Vector2()
	var tip_lh: float = UiText.height(fs_small) * 1.25
	var tip: String = str(st.get("tip", ""))
	if page == PAGE_MODES and tip != "" and not scrolled:
		var wrapped := PackedStringArray()   # a sentence starts its own line
		var parts: PackedStringArray = tip.split(". ")
		for si in range(parts.size()):
			wrapped.append_array(UiText.wrap(parts[si] + ("." if si < parts.size() - 1 else ""), fs_small, rw - x0 * 2.0))
		var th: float = tip_lh * float(wrapped.size())
		if rows_end + gap * 2.0 + th + gap <= hint_top:
			tip_lines = wrapped
			tip_pos = Vector2(x0, rows_end + gap * 2.0 + UiText.ascent(fs_small))
	# The card for the lit row, on the right.
	var margin: float = maxf(vp.x * 0.04, 24.0)
	var cw: float = minf(vp.x - rw - margin * 2.0, 560.0 * maxf(cs, 1.0))
	var cx: float = vp.x - margin - cw
	var cp: float = maxf(24.0 * cs, 14.0)
	var inner: float = cw - cp * 2.0
	var fs_n: int = UiText.px(21.0, cs)
	var focus: int = clampi(int(st.get("focus", 0)), 0, maxi(list.size() - 1, 0))
	var card_lines: Array = []
	var card_kicker: String = ""
	var card := Rect2()
	if page == PAGE_MODES and focus < list.size() and str(details[focus]) != "":
		card_kicker = str(labels[focus])
		for wl in UiText.wrap(str(details[focus]), fs_n, inner):
			card_lines.append({"t": str(wl), "dim": false})
		if not bool(enabled[focus]):
			for wl2 in UiText.wrap(UiData.t("prompt.mode_not_ready"), fs_n, inner):
				card_lines.append({"t": str(wl2), "dim": true})
		var lh_n: float = UiText.height(fs_n) * 1.25
		card = Rect2(cx, top, cw, cp * 2.0 + UiText.height(fs_kicker) * 1.5 + lh_n * float(card_lines.size()))
	# Legal's AI line, on the first screen: bottom right, under the card, in the help text's ink. The type steps down toward the floor before it would meet the card.
	var ai: String = str(st.get("ai_line", ""))
	var ai_lines := PackedStringArray()
	var ai_pos := Vector2()
	var ai_fs: int = fs_small
	var ai_rect := Rect2()
	if page == PAGE_MODES and ai != "" and cw >= 200.0:
		var bottom: float = vp.y - maxf(vp.y * 0.05, 16.0)
		var over: float = (card.end.y if card.size.x > 0.0 else top) + gap * 2.0
		for fs_try in range(fs_small, floori(UiLook.text_floor) - 1, -1):
			ai_fs = fs_try
			ai_lines = UiText.wrap(ai, fs_try, cw)
			if bottom - UiText.height(fs_try) * 1.25 * float(ai_lines.size()) >= over:
				break
		var ai_h: float = UiText.height(ai_fs) * 1.25 * float(ai_lines.size())
		ai_rect = Rect2(cx, bottom - ai_h, cw, ai_h)
		ai_pos = Vector2(cx, ai_rect.position.y + UiText.ascent(ai_fs))
	var fits: bool = rows_fit and rows_end + (more_down.size.y if more_down.size.y > 0.0 else gap) <= hint_top and title_lines.size() <= 2
	for tl in title_lines:
		if UiText.width(str(tl), fs_title) > rw - x0 * 1.5:
			fits = false
	if card.size.x > 0.0:
		fits = fits and card.position.x >= rw + gap and UiRail.holds(Rect2(Vector2.ZERO, vp), card)
	fits = fits and UiPause.hints_fit(entries, hint_lines, hint_sep, hint_room)
	for it in items:
		if (it["rect"] as Rect2).size.y < tm - 0.01 or not UiRail.holds(rail, it["rect"]):
			fits = false
	var bar_since: float = float(st.get("bar_since", 99.0))
	var prev: int = int(st.get("prev", -1))
	return {"rail": true, "page": page, "card": Rect2(Vector2.ZERO, vp), "rail_rect": rail, "title": title, "title_lines": title_lines, "title_pos": title_pos, "kicker": UiData.t("prompt.rail_kicker") if tight == 0 else "", "kicker_pos": Vector2(x0, top + UiText.ascent(fs_kicker)), "lh_title": lh_title,
		"items": items, "rows": list, "row_boxes": row_boxes, "row_ys": row_ys, "rail_ids": list, "radio_rows": [], "fs": fs_r, "fs_o": fs_v, "fs_s": fs_small, "fs_kicker": fs_kicker, "fs_title": fs_title, "fs_val": fs_v, "fs_n": fs_n, "fs_b": fs_r,
		"fits": fits, "tm": tm, "pad": cp, "gap": gap, "cs": cs, "focus": focus, "touch": false, "cfg": cfg, "stack": false, "total_h": vp.y, "area_h": vp.y, "x0": x0, "tog": Vector2.ZERO,
		"labels": labels, "values": values, "enabled": enabled, "card_rect": card, "card_kicker": card_kicker, "card_lines": card_lines, "mid": mid, "note_text": "", "version": version, "version_pos": version_pos, "ai_lines": ai_lines, "ai_pos": ai_pos, "ai_fs": ai_fs, "ai_rect": ai_rect, "tip_lines": tip_lines, "tip_pos": tip_pos, "tip_lh": tip_lh,
		"hints": entries, "hint_lines": hint_lines, "hint_gh": hint_gh, "hint_fs": fs_small, "hint_top": hint_top, "hint_lh": hint_lh, "device": device, "style": style, "vp_y": vp.y,
		"hint_sep": hint_sep, "tight": tight, "scroll": scrolled, "from": from_row, "to": to_row, "more_up": more_up, "more_down": more_down,
		"slide": UiRail.slide(float(st.get("since", 99.0)), reduced), "bar_t": 1.0 if (reduced or prev < 0) else clampf(bar_since / UiRail.BAR_SECS, 0.0, 1.0),
		"bar_y": UiRail.bar_y(row_ys, focus, prev if (not scrolled or (prev >= from_row and prev < to_row)) else -1, bar_since, reduced), "bar_vis": true}


static func _draw_more(ci: CanvasItem, p: Dictionary, shift: Vector2) -> void:
	for up in [true, false]:
		var r: Rect2 = p.get("more_up" if up else "more_down", Rect2())
		if r.size.y > 0.0:
			UiRail.draw_more(ci, Rect2(r.position + shift, r.size), up, Color(UiLook.col(UiLook.INK_DIM)), float(p["cs"]))


static func draw_list_rail(ci: CanvasItem, p: Dictionary) -> void:
	var vp: Vector2 = ci.size if ci is Control else Vector2(1920, 1080)
	var cs: float = float(p["cs"])
	var rail: Rect2 = p["rail_rect"]
	var sl: float = float(p["slide"])
	var off: float = -(1.0 - sl) * rail.size.x
	var coff: float = (1.0 - sl) * (vp.x - rail.size.x)
	var shift := Vector2(off, 0.0)
	var ink := Color(UiLook.col(UiLook.INK))
	var dim := Color(UiLook.col(UiLook.INK_DIM))
	UiText.no_outline = true
	ci.draw_rect(Rect2(Vector2.ZERO, vp), Color(0.02, 0.03, 0.06, 1.0))
	UiRail.draw_panel(ci, rail, off)
	UiText.draw(ci, str(p["kicker"]).to_upper(), (p["kicker_pos"] as Vector2) + shift, int(p["fs_kicker"]), Color(dim, 0.9), -1)
	var tp: Vector2 = (p["title_pos"] as Vector2) + shift
	for tl in p["title_lines"]:
		UiText.draw(ci, str(tl), tp, int(p["fs_title"]), ink, -1)
		tp.y += float(p["lh_title"])
	var items: Array = p["items"]
	var by: float = float(p["bar_y"])
	if not items.is_empty():
		var r0: Rect2 = (items[0] as Dictionary)["rect"]
		UiRail.draw_bar(ci, Rect2(Vector2(r0.position.x + off, by), r0.size), cs)
	for i in range(items.size()):
		var r: Rect2 = (items[i] as Dictionary)["rect"]
		var at: int = int((items[i] as Dictionary).get("idx", i))
		var lit: bool = absf(r.position.y - by) < r.size.y * 0.5
		UiRail.draw_row_text(ci, Rect2(r.position + shift, r.size), str((p["labels"] as Array)[at]), str((p["values"] as Array)[at]), lit, int(p["fs"]), int(p["fs_val"]), bool((p["enabled"] as Array)[at]))
	_draw_more(ci, p, shift)
	var entries: Array = p["hints"]
	var hy: float = float(p["hint_top"]) + float(p["hint_lh"]) * 0.5
	for ln in p["hint_lines"]:
		UiRail.draw_hints(ci, entries.slice(int(ln[0]), int(ln[1])), float(p["x0"]) + off, hy, float(p["hint_gh"]), int(p["hint_fs"]), float(p.get("hint_sep", float(p["gap"]) * 3.0)), 1.0)
		hy += float(p["hint_lh"])
	var tp2: Vector2 = (p.get("tip_pos", Vector2()) as Vector2) + shift
	for line in p.get("tip_lines", PackedStringArray()):
		UiText.draw(ci, str(line), tp2, int(p["fs_s"]), dim, -1)
		tp2.y += float(p["tip_lh"])
	var ai_at: Vector2 = (p.get("ai_pos", Vector2()) as Vector2) + Vector2(coff, 0.0)
	for line in p.get("ai_lines", PackedStringArray()):
		UiText.draw(ci, str(line), ai_at, int(p.get("ai_fs", p["fs_s"])), dim, -1)
		ai_at.y += UiText.height(int(p.get("ai_fs", p["fs_s"]))) * 1.25
	var cr: Rect2 = p["card_rect"]
	if cr.size.x > 0.0:
		UiRail.draw_card(ci, Rect2(cr.position + Vector2(coff, 0.0), cr.size), str(p["card_kicker"]), p["card_lines"], int(p["fs_kicker"]), int(p["fs_n"]), cs)
	if str(p["version"]) != "":
		UiText.draw(ci, str(p["version"]), (p["version_pos"] as Vector2) + shift, int(p["fs_s"]), Color(dim, 0.8), -1)
	UiText.no_outline = false
