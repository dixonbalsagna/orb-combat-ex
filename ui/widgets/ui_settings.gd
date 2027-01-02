class_name UiSettings
extends RefCounted
## The Settings screen (docs/ui/hud-spec.md section 26): a card of sections and rows, opened from the pause menu. Every row is built
## from ui/data/options.json (a toggle for a boolean, a slider for a number with a range, a choice for a list) and laid out by
## ui/data/settings.json (sections, order, the words for each choice, the rows that wait for a feature flag).
##
## `plan` is pure geometry, like the other cards, so hud_check can prove that at every size every control is a real 48 dp target inside
## the card and the rows scroll when they do not fit. `draw` paints from a plan. `hit` says what a point is on. The HUD keeps the
## state (focus, scroll, drag) and applies the changes through set_option, which emits option_changed.
##
## It works three ways: keys and the pad move a focus ring (up and down choose, left and right change, accept switches, back closes);
## the mouse and a finger tap a control or drag the track of a slider, and drag anywhere else to scroll.

const HEADING := "heading"
const TOGGLE := "toggle"
const SLIDER := "slider"
const CHOICE := "choice"
const BUTTON := "button"
const BIND := "bind"        # the Remap screen's row: an action's name and the controls it has now (row["specs"] are glyph specs)


## True while two people play: the HUD sets it before it asks for the rows. Then the controller layout and Remap rows for player two are listed.
static var two_humans: bool = false
## Whether this picture has a partner whose moments a strip can show (a network match with two seats, one of them yours): the HUD sets it as Settings opens.
static var partner_here: bool = false
## Whether the Performance row's Light was chosen for the player by the offer (the saved `performance_chosen`): the row then reads "Light (your choice)". The HUD keeps it current.
static var perf_chosen: bool = false
## True while the match being played has one opponent: there is nothing to pick, so the Auto-target rows are greyed and say why. The HUD sets it with two_humans.
static var lone_foe: bool = false


static func data() -> Dictionary:
	return UiData.settings()


# --- The rows -------------------------------------------------------------------------------------------------------------------

## The screen's rows in order: {kind, key, label, help, enabled, ...}. A section is a heading row then its items. `needs` is a feature
## flag; without it the row is listed but disabled. An id with no option in options.json is skipped.
## Options whose rows are listed only once their feature flag is on (features.json): the three-strength charge settings, and Reduce flashing until Legal approves its words.
## Options with no row in the browser (it has its own full screen): the window row. `web_forced` is a test's stand-in for the web feature tag; the game never sets it.
const WEB_HIDDEN := ["window_mode"]
static var web_forced: bool = false
const HIDE_UNTIL := {"reduce_flashing": "reduce_flashing", "planet_map": "planet_map", "world_turning": "swing", "camera_split_line": "split_line_choice", "brace_style": "brace_live", "brace_style_p2": "brace_live", "unlock_all": "cosmetics", "show_recipe": "recipe_live", "info_flashes": "hiding", "transform_style": "forms_live", "transform_style_p2": "forms_live", "keep_hints": "tutorial_live", "target_tap": "target_tap_live", "target_tap_p2": "target_tap_live", "auto_target": "target_clicks", "auto_target_p2": "target_clicks"}
## Rows for what a feature stops the HUD drawing: minimal_hud draws no damage ring, no beat ring and no planet strip, so their settings are not listed while it is on, and are back when it is off.
const HIDE_WHILE := {"crown_always": "minimal_hud", "thickness": "minimal_hud", "brink_cue": "minimal_hud", "beat_ring": "minimal_hud", "region_label": "minimal_hud"}
## The touch controls' rows: listed only while the player is on touch (a phone, or a PC's touch screen once it has been touched). The HUD sets `touch_in_use` as Settings opens, so a change of
## device while the screen is open does not move the rows under the focus. `touch_forced` is a test's stand-in; the game never sets it.
const TOUCH_ONLY := ["touch_preset", "left_handed"]
static var touch_in_use: bool = false
static var keys_for: Array = ["", ""]   # per player, the keyboard layout their rows' words name; "" on a pad or touch (the HUD sets it as Settings opens)
static var touch_forced: bool = false
## The right-hand attacks' settings (Controls' hand_layout, D-pad mirror, strike style, brace style, the pad's second stick and the beam struggle push): listed only while Controls' switch is on (the feature "right_hand"). Each has a player-two row.
const RIGHT_HAND := ["hand_layout", "dpad_mirror", "strike_style", "brace_style", "pad_right_stick", "struggle_push"]
## Player two's hold-or-toggle rows (Controls' hold_style: guard, manoeuvre, charging, transform): listed only while two people play, like energy_style_p2.
const HOLD_STYLE_P2 := ["guard_style_p2", "manoeuvre_style_p2", "charge_style_p2", "transform_style_p2"]


## The beam alert's rows (docs/ui/beam-answer-alert.md): listed only while the feature answer_alert is on, and the families another director supplies (the glint and air: VFX; the sound: Audio; the
## rumble: Controls) only once their own flag says it is live, so a row never does nothing. Each has a player-two row.
const ALERT_LIVE := {"alert_glint": "alert_vfx", "alert_air": "alert_vfx", "alert_sound": "alert_audio", "alert_sound_volume": "alert_audio", "alert_rumble": "alert_rumble", "alert_rumble_strength": "alert_rumble"}


static func _alert_hidden(key: String) -> bool:
	var base: String = key.trim_suffix("_p2")
	if not UiAnswerAlert.FAMILIES.has(base):
		return false
	if not UiData.feature("answer_alert"):
		return true
	if ALERT_LIVE.has(base) and not UiData.feature(str(ALERT_LIVE[base])):
		return true
	return key.ends_with("_p2") and not two_humans


static func _right_hand_key(key: String) -> bool:
	return RIGHT_HAND.has(key) or (key.ends_with("_p2") and RIGHT_HAND.has(key.trim_suffix("_p2")))


static func rows() -> Array:
	var d: Dictionary = data()
	var od: Dictionary = UiData.options()
	var out: Array = []
	var needs: Dictionary = d.get("needs", {})
	for sec in d.get("sections", []):
		var heading_at: int = out.size()
		out.append({"kind": HEADING, "key": "", "label": str(sec.get("title", "")), "help": "", "enabled": false, "section": str(sec.get("id", ""))})
		for it in sec.get("items", []):
			if it is Dictionary:
				if str(it.get("action", "")) == "remap_two" and not two_humans:
					continue
				var need: String = str(it.get("needs", ""))
				out.append({"kind": BUTTON, "key": "", "action": str(it.get("action", "")), "label": str(it.get("label", "")), "value": str(it.get("value", "")),
					"help": str(it.get("help", "")), "enabled": need == "" or UiData.feature(need)})
				continue
			var key: String = str(it)
			var o: Dictionary = od.get(key, {})
			if o.is_empty() or ((key == "pad_preset_p2" or key == "energy_style_p2" or key == "latch_charge_p2" or key == "charges_off_p2" or key == "target_tap_p2" or key == "auto_target_p2" or HOLD_STYLE_P2.has(key) or (key.ends_with("_p2") and _right_hand_key(key))) and not two_humans):
				continue
			if _right_hand_key(key) and not UiData.feature("right_hand"):
				continue   # the right-hand attacks are off: no row for them
			if _alert_hidden(key):
				continue
			if WEB_HIDDEN.has(key) and (web_forced or OS.has_feature("web")):
				continue   # the browser has its own full screen: no row for it there
			if key == "volume_music" and not UiData.music_on():
				continue   # the music is switched off: a volume for it would do nothing
			if key == "captions" and not UiData.barks_on():
				continue   # no spoken line is ever shown while the live barks are off: the switch would change nothing
			if key == "performance" and not UiData.feature("light_setup"):
				continue   # Rendering's Light levers are not live: no row that does nothing
			if key == "partner_inset" and not (UiData.feature("partner_inset") and partner_here):
				continue   # Camera's switch is off, or this picture has no partner: a row that would do nothing is not listed
			if HIDE_UNTIL.has(key) and not UiData.feature(str(HIDE_UNTIL[key])):
				continue   # a row for something that is not live yet is not listed
			if HIDE_WHILE.has(key) and UiData.feature(str(HIDE_WHILE[key])):
				continue
			if TOUCH_ONLY.has(key) and not (touch_in_use or touch_forced):
				continue
			if key == "reduce_flashing" and UiData.rf_locked():
				continue   # locked on (Legal's addendum 10): the toggle is not offered
			if key == "beam_detail" and not UiData.beam_trial():
				continue   # Simple changes only the trial's beams: without the trial the row would do nothing and read as broken
			var kind: String = TOGGLE if o["default"] is bool else (SLIDER if o.has("min") else CHOICE)
			var need2: String = str(needs.get(key, ""))
			var help: String = str(o.get("help", ""))
			var seat: int = 1 if key.ends_with("_p2") else 0
			if str(keys_for[seat]) != "":
				var keys_help: String = UiKeyWords.setting_help(key, str(keys_for[seat]), seat)   # a help that names controller buttons, in this player's keys
				if keys_help != "":
					help = keys_help
			if key == "planet_map" and UiData.feature("planet_map_over"):
				help += " " + UiData.t("prompt.over_map_off")   # said only where the match-over map ships too (Legal RL-394)
			out.append({"kind": kind, "key": key, "label": str(o.get("label", key)), "help": help, "enabled": need2 == "" or UiData.feature(need2), "o": o})
			if lone_foe and key.trim_suffix("_p2") == "auto_target":
				out[-1]["enabled"] = false
				out[-1]["off_word"] = UiData.t("prompt.settings_one_foe")   # not "Soon": the row is live, this match has nothing to pick
		if out.size() == heading_at + 1:
			out.pop_back()   # every row of the section is hidden for now: no heading over nothing
	return out


## The row indexes a focus can land on (not headings, not disabled).
static func focusable(rws: Array) -> Array:
	var out: Array = []
	for i in range(rws.size()):
		if rws[i]["kind"] != HEADING and bool(rws[i]["enabled"]):
			out.append(i)
	return out


## The option's current value: the HUD's opts, else the option's default.
static func value_of(row: Dictionary, opts: Dictionary):
	return opts.get(row["key"], (row["o"] as Dictionary)["default"])


static func _same(a, b) -> bool:
	if (a is float or a is int) and (b is float or b is int):
		return is_equal_approx(float(a), float(b))
	return a == b


## A choice row's word for a value: the row's own words (the Remap screen's layouts) or the labels in settings.json, else the value itself.
static func row_word(row: Dictionary, value) -> String:
	if str(row.get("key", "")) == "performance" and str(value) == "light" and perf_chosen:
		return UiData.t("card.light_chosen")
	if row.has("words"):
		return str((row["words"] as Dictionary).get(str(value), str(value)))
	return choice_word(str(row["key"]), value)


## A choice's word: the label from settings.json, else the value itself.
static func choice_word(key: String, value) -> String:
	var seat: int = 1 if key.ends_with("_p2") else 0
	if str(keys_for[seat]) != "":
		var in_keys: String = UiKeyWords.choice_word(key, str(value), str(keys_for[seat]), seat)
		if in_keys != "":
			return in_keys
	var lbl: Dictionary = (data().get("labels", {}) as Dictionary).get(key, {})
	return str(lbl.get(str(value), str(value)))


## The slider's number as text: a whole number for whole steps, a percentage for a 0..1 style range.
static func slider_word(o: Dictionary, v) -> String:
	if float(o.get("step", 1.0)) >= 1.0:
		return str(int(roundf(float(v))))
	return "%d%%" % int(roundf(float(v) * 100.0))


## What a row shows at the right: On or Off, the number, the choice's word, a button's word, or Soon while it waits for its feature.
static func value_word(row: Dictionary, opts: Dictionary) -> String:
	var d: Dictionary = data()
	if row["kind"] == HEADING:
		return ""
	if not bool(row["enabled"]):
		return str(row.get("off_word", d.get("soon", "Soon")))
	match row["kind"]:
		TOGGLE:
			return str(d.get("on", "On")) if bool(value_of(row, opts)) else str(d.get("off", "Off"))
		SLIDER:
			return slider_word(row["o"], value_of(row, opts))
		CHOICE:
			return row_word(row, value_of(row, opts))
		BUTTON:
			return str(row.get("value", ""))
		BIND:
			var parts := PackedStringArray()
			for sp in row.get("specs", []):
				parts.append(str(sp.get("label", "")))
			return " ".join(parts)
	return ""


## The value after one step in a direction (+1 or -1): a toggle flips, a slider moves by its step within its range, a choice cycles
## round its list. Anything else returns the current value.
static func stepped(row: Dictionary, opts: Dictionary, dir: int):
	var cur = value_of(row, opts)
	var o: Dictionary = row.get("o", {})
	match row["kind"]:
		TOGGLE:
			return not bool(cur)
		SLIDER:
			var st: float = float(o.get("step", 1.0))
			return clampf(float(cur) + float(dir) * st, float(o["min"]), float(o["max"]))
		CHOICE:
			var ch: Array = o["choices"]
			var i: int = 0
			for k in range(ch.size()):
				if _same(ch[k], cur):
					i = k
			return ch[posmod(i + dir, ch.size())]
	return cur


## A slider's value for a point's x on its track (snapped to the step and held to the range by set_option).
static func slider_at(row: Dictionary, track: Rect2, x: float):
	var o: Dictionary = row["o"]
	var f: float = clampf((x - track.position.x) / maxf(track.size.x, 1.0), 0.0, 1.0)
	var st: float = float(o.get("step", 1.0))
	var v: float = float(o["min"]) + f * (float(o["max"]) - float(o["min"]))
	return float(o["min"]) + roundf((v - float(o["min"])) / st) * st


# --- Geometry -------------------------------------------------------------------------------------------------------------------

## The layout for a viewport: {card, inner, close, title_pos, body, footer, rows[], content_h, max_scroll, scroll, fits, tm, ...}.
## `st` is {focus: row index, scroll: pixels}; `opts` the HUD's options. The Remap screen uses the same card with its own rows and words: `st` may
## also carry rows (instead of rows()), title, hint_text, status (shown in the foot instead of the focused row's help), confirm (labels of
## buttons under the foot), and capture (a row waiting for a control) with capture_word. A row is {idx, kind, key, label_lines, label_x, label_y, rect,
## ctl: {part: Rect2}, word, frac, enabled, visible, y (in the content), h}.
static func plan(vp: Vector2, s: float, dp: float, touch: bool, st: Dictionary, opts: Dictionary) -> Dictionary:
	if not st.has("rows") and not st.has("_rail") and UiRail.usable(vp, touch):
		var rp: Dictionary = rail_plan(vp, s, dp, st, opts)
		if bool(rp["fits"]):
			return rp   # the Rail (docs/ui/menus-rail.md); where it does not fit, the card below is laid out as before
	var d: Dictionary = data()
	var rws: Array = st["rows"] if st.has("rows") else rows()
	var tm: float = maxf(48.0 * dp, 44.0)
	var margin: float = maxf(vp.x * 0.03, 12.0)
	var my: float = maxf(vp.y * 0.04, 10.0)
	var cw: float = minf(vp.x - 2.0 * margin, maxf(1100.0 * s, 560.0))
	var ch: float = vp.y - 2.0 * my
	var card := Rect2((vp.x - cw) * 0.5, my, cw, ch)
	var cs: float = maxf(s, 0.3)
	var pad: float = maxf(20.0 * cs, 10.0)
	var fs_title: int = UiText.px(34.0, cs)
	var fs_body: int = UiText.px(22.0, cs)
	var fs_small: int = UiText.px(18.0, cs)
	var lh: float = UiText.height(fs_body) * 1.15
	var lh_small: float = UiText.height(fs_small) * 1.15
	var inner := Rect2(card.position + Vector2(pad, pad), card.size - Vector2(pad, pad) * 2.0)
	var close_sz: float = maxf(tm, 40.0 * cs)
	var close := Rect2(card.end.x - pad - close_sz, card.position.y + pad * 0.6, close_sz, close_sz)
	var title: String = str(st.get("title", d.get("title", "SETTINGS")))
	var header_h: float = maxf(UiText.height(fs_title), close_sz)
	var fits: bool = inner.position.x + UiText.width(title, fs_title) <= close.position.x - pad * 0.5
	var gap: float = maxf(pad * 0.4, 5.0)
	var hint_key: String = "hint_pad" if (not touch and str(st.get("device", "kbd")) != "kbd") else "hint_keys"
	var hint_text: String = "" if touch else str(d.get(hint_key, ""))
	if hint_key == "hint_pad" and not UiRail.pad_lettered():
		hint_text = "" if touch else UiData.t("prompt.settings_hint_pad_other")   # RL-555: a pad whose letters we do not know is told by where its buttons are
	if st.has("hint_text"):
		hint_text = "" if touch else str(st["hint_text"])
	var status: String = str(st.get("status", ""))
	var confirm: Array = st.get("confirm", [])
	var conf_h: float = (tm + gap) if not confirm.is_empty() else 0.0
	# The small print at the foot: the focused row's help. The foot keeps the height it always had (as many lines as the longest help needs,
	# up to two, and never more than a fifth of the card: a short phone screen gives its height to the rows). Only while the focused help
	# is longer than that does the foot grow, by the lines it lacks, and only while the body keeps HELP_BODY_ROWS rows; past that the help
	# scrolls by whole lines (help_scroll). It is never cut with "...". The caller re-anchors the focused row when the foot changes.
	var base_lines: int = 1
	for r in rws:
		base_lines = maxi(base_lines, mini(2, UiText.wrap(str(r["help"]), fs_small, inner.size.x).size()))
	base_lines = clampi(mini(base_lines, int(floor(card.size.y * 0.2 / lh_small))), 1, 2)
	var focus_i: int = int(st.get("focus", -1))
	var help_need: int = 1
	if status != "":
		help_need = UiText.wrap(status, fs_small, inner.size.x).size()
	elif focus_i >= 0 and focus_i < rws.size():
		help_need = UiText.wrap(str(rws[focus_i]["help"]), fs_small, inner.size.x).size()
	var hint_lines: PackedStringArray = PackedStringArray()   # the keys line: one line as written (its double spaces kept) while it fits, wrapped like the help when it does not (a larger text size, a narrow card)
	if hint_text != "":
		hint_lines = PackedStringArray([hint_text]) if UiText.width(hint_text, fs_small) <= inner.size.x else UiText.wrap(hint_text, fs_small, inner.size.x)
	var hint_n: int = hint_lines.size()
	var room: float = inner.size.y - header_h - gap * 2.0 - tm * HELP_BODY_ROWS - conf_h - 2.0
	var help_cap: int = maxi(base_lines, int(floor(room / lh_small)) - hint_n)
	var help_lines: int = clampi(help_need, base_lines, help_cap)
	var foot_lines: int = help_lines + hint_n
	var footer := Rect2(inner.position.x, inner.end.y - float(foot_lines) * lh_small - 2.0 - conf_h, inner.size.x, float(foot_lines) * lh_small + 2.0 + conf_h)
	var conf_rects: Array = []
	var cx: float = footer.position.x
	for k in range(confirm.size()):
		var bw0: float = maxf(tm * 2.2, UiText.width(str(confirm[k]), fs_body) + tm * 0.8)
		conf_rects.append(Rect2(cx, footer.end.y - tm, bw0, tm))
		cx += bw0 + gap
	var body_top: float = inner.position.y + header_h + gap
	var body := Rect2(inner.position.x, body_top, inner.size.x, footer.position.y - gap - body_top)
	var rl: Dictionary = st.get("_rail", {})   # the Rail's own rectangles (rail_plan): the rows go in its panel and the help in its card, the rest of this function is the same
	if not rl.is_empty():
		card = rl["panel"]
		inner = rl["body"]
		body = rl["body"]
		close = rl["close"]
		footer = rl["footer"]
		help_lines = int(rl["help_lines"])
		foot_lines = help_lines
		hint_lines = PackedStringArray()
		hint_text = ""
		conf_rects = []
		fits = true
	var sbw: float = maxf(6.0 * cs, 4.0)
	var row_w: float = body.size.x - sbw - 4.0
	# Narrow cards put the control on its own line under the label; so do cards whose control column cannot hold a slider.
	var slider_need: float = tm * 3.5 + UiText.width("100%", fs_body) + gap * 2.0
	var stack: bool = row_w < float(fs_body) * 26.0 or row_w * 0.56 < slider_need
	var label_w: float = row_w * 0.44 if not stack else row_w
	var ctl_w: float = row_w - label_w
	var rg: float = maxf(4.0 * cs, 3.0)
	var y: float = 0.0
	var placed: Array = []
	var bad := 0
	var scroll: float = float(st.get("scroll", 0.0))
	for i in range(rws.size()):
		var r: Dictionary = rws[i]
		var rec: Dictionary = {"idx": i, "kind": r["kind"], "key": r["key"], "enabled": r["enabled"], "help": r["help"], "ctl": {}, "label_lines": PackedStringArray(), "frac": 0.0, "word": value_word(r, opts)}
		if r["kind"] == HEADING:
			var hh: float = lh * 1.35
			y += rg * 2.0 if i > 0 else 0.0
			rec["y"] = y
			rec["h"] = hh
			rec["label_lines"] = PackedStringArray([str(r["label"])])
			y += hh + rg
			placed.append(rec)
			continue
		var lines: PackedStringArray = UiText.wrap(str(r["label"]), fs_body, label_w - gap)
		var lbl_h: float = float(lines.size()) * lh
		var h: float = maxf(tm + rg, lbl_h + rg) if not stack else lbl_h + tm + rg * 1.5
		rec["y"] = y
		rec["h"] = h
		rec["label_lines"] = lines
		rec["lbl_h"] = lbl_h
		y += h + rg
		placed.append(rec)
	var content_h: float = maxf(y - rg, 0.0)
	var max_scroll: float = maxf(0.0, content_h - body.size.y)
	scroll = clampf(scroll, 0.0, max_scroll)
	for rec in placed:
		var i2: int = rec["idx"]
		var r2: Dictionary = rws[i2]
		var ry: float = body.position.y + float(rec["y"]) - scroll
		var rect := Rect2(body.position.x, ry, row_w, float(rec["h"]))
		rec["rect"] = rect
		rec["visible"] = UiRail.meets(rect, body)
		if rec["kind"] == HEADING:
			rec["label_x"] = rect.position.x
			rec["label_y"] = rect.position.y + rect.size.y - lh * 0.3
			continue
		rec["label_x"] = rect.position.x + gap * 0.5
		var band: float = minf(rect.size.y, tm + rg)
		rec["label_y"] = rect.position.y + UiText.ascent(fs_body) + (0.0 if stack else (band - float(rec["lbl_h"])) * 0.5)
		var area := Rect2(rect.end.x - ctl_w, rect.position.y, ctl_w, rect.size.y) if not stack else Rect2(rect.position.x, rect.end.y - tm - rg * 0.5, row_w, tm)
		var cy: float = area.position.y + area.size.y * 0.5 if stack else rect.position.y + band * 0.5
		var ctl: Dictionary = {}
		match r2["kind"]:
			TOGGLE:
				var sw := Vector2(tm * 1.3, tm * 0.62)
				ctl["switch"] = Rect2(area.end.x - sw.x, cy - sw.y * 0.5, sw.x, sw.y)
				ctl["tap"] = Rect2(area.end.x - tm * 1.6, cy - tm * 0.5, tm * 1.6, tm)
			CHOICE:
				var o: Dictionary = r2["o"]
				var vw: float = tm * 1.6
				for c in o["choices"]:
					vw = maxf(vw, UiText.width(row_word(r2, c), fs_body) + gap * 2.0)
				vw = minf(vw, maxf(area.size.x - tm * 2.0, tm))
				var rb := Rect2(area.end.x - tm, cy - tm * 0.5, tm, tm)
				var lb := Rect2(rb.position.x - vw - tm, cy - tm * 0.5, tm, tm)
				ctl["left"] = lb
				ctl["right"] = rb
				ctl["value"] = Rect2(lb.end.x, cy - tm * 0.5, vw, tm)
			SLIDER:
				var o2: Dictionary = r2["o"]
				var vtw: float = maxf(UiText.width(slider_word(o2, o2["max"]), fs_body), UiText.width(slider_word(o2, o2["min"]), fs_body)) + gap
				var pb := Rect2(area.end.x - vtw - tm, cy - tm * 0.5, tm, tm)
				var mb := Rect2(area.position.x, cy - tm * 0.5, tm, tm)
				ctl["minus"] = mb
				ctl["plus"] = pb
				ctl["track"] = Rect2(mb.end.x + 2.0, cy - tm * 0.5, maxf(pb.position.x - mb.end.x - 4.0, 1.0), tm)
				ctl["value"] = Rect2(pb.end.x, cy - tm * 0.5, vtw, tm)
				var o3: Dictionary = o2
				rec["frac"] = clampf((float(value_of(r2, opts)) - float(o3["min"])) / (float(o3["max"]) - float(o3["min"])), 0.0, 1.0)
			BUTTON:
				var bw: float = maxf(tm * 2.2, UiText.width(str(rec["word"]), fs_body) + tm * 0.8)
				ctl["button"] = Rect2(area.end.x - bw, cy - tm * 0.5, bw, tm)
			BIND:
				ctl["tap"] = Rect2(area.position.x, cy - tm * 0.5, area.size.x, tm)
				var gh0: float = tm * 0.6
				var tw: float = 0.0
				for sp in r2.get("specs", []):
					tw += UiGlyphs.width_spec(sp, gh0) + gh0 * 0.08
				if tw > area.size.x:
					bad += 1
				rec["specs"] = r2.get("specs", [])
				rec["gh"] = gh0
				rec["capturing"] = i2 == int(st.get("capture", -1))
				if rec["capturing"]:
					rec["word"] = str(st.get("capture_word", "..."))
		rec["ctl"] = ctl
		# Checks: every control is at least a 48 dp square (the track and the tap area at least that tall), inside its row and the card.
		for k in ctl:
			var cr: Rect2 = ctl[k]
			if k == "switch" or k == "value":
				continue
			if cr.size.y < tm - 0.01 or cr.size.x < tm - 0.01 or cr.position.x < card.position.x or cr.end.x > card.end.x:
				bad += 1
		if r2["kind"] == SLIDER and (ctl["track"] as Rect2).size.x < tm * 1.5:
			bad += 1
	var out := {"card": card, "inner": inner, "close": close, "cs": cs, "pad": pad, "tm": tm, "title": title, "title_pos": Vector2(inner.position.x, inner.position.y + UiText.ascent(fs_title)),
		"fs_title": fs_title, "fs_body": fs_body, "fs_small": fs_small, "lh": lh, "lh_small": lh_small, "body": body, "footer": footer, "rows": placed, "content_h": content_h,
		"max_scroll": max_scroll, "scroll": scroll, "stack": stack, "hint": hint_text, "hint_lines": hint_lines, "help_lines": help_lines, "help_base": base_lines, "help_need": help_need, "help_scroll": int(st.get("help_scroll", 0)), "sbw": sbw, "bad": bad, "gap": gap, "focus": int(st.get("focus", -1)),
		"status": status, "confirm": conf_rects, "confirm_labels": confirm}
	for cr2 in conf_rects:
		if not UiRail.holds(card, cr2):
			bad += 1
	out["bad"] = bad
	out["fits"] = fits and bad == 0 and body.size.y >= tm
	return out


## The rows the body keeps when the foot grows for a long help (the foot scrolls past that).
const HELP_BODY_ROWS := 2.6


## The focused help's lines in a plan's foot width, and how far it can scroll: {lines, max} (max 0 when it fits).
static func help_wrap(p: Dictionary) -> Dictionary:
	var help := ""
	var focus: int = int(p["focus"])
	var rws_p: Array = p["rows"]
	if focus >= 0 and focus < rws_p.size():
		help = str(rws_p[focus]["help"])
	if str(p["status"]) != "":
		help = str(p["status"])
	var hl: PackedStringArray = UiText.wrap(help, int(p["fs_small"]), (p["footer"] as Rect2).size.x)
	return {"lines": hl, "max": maxi(0, hl.size() - int(p["help_lines"]))}


## The scroll that brings row `idx` (and its section heading, if it is the first of its section) into the body, from the current scroll.
static func scroll_to(p: Dictionary, idx: int, scroll: float) -> float:
	var rws: Array = p["rows"]
	if idx < 0 or idx >= rws.size():
		return scroll
	var body: Rect2 = p["body"]
	var rec: Dictionary = rws[idx]
	var top: float = float(rec["y"])
	if idx > 0 and rws[idx - 1]["kind"] == HEADING:
		top = float(rws[idx - 1]["y"])
	var bottom: float = float(rec["y"]) + float(rec["h"])
	var s: float = scroll
	if top < s:
		s = top
	elif bottom > s + body.size.y:
		s = bottom - body.size.y
	return clampf(s, 0.0, float(p["max_scroll"]))


## What a point is on: {row: index or -1, part: "close", a control's name ("minus", "plus", "left", "right", "track", "switch", "tap", "button"),
## "row" (the row itself) or "body" (empty space in the body)}; {} if it is on none of them.
static func hit(p: Dictionary, pos: Vector2) -> Dictionary:
	if (p["close"] as Rect2).has_point(pos):
		return {"row": -1, "part": "close"}
	for tb in p.get("tabs", []):
		if (tb["rect"] as Rect2).has_point(pos):
			return {"row": int(tb["idx"]), "part": "tab"}   # the Rail's tabs: the row is the section's heading
	var cb: Array = p.get("confirm", [])
	for k in range(cb.size()):
		if (cb[k] as Rect2).has_point(pos):
			return {"row": k, "part": "confirm"}
	var body: Rect2 = p["body"]
	if not body.has_point(pos):
		return {}
	for rec in p["rows"]:
		if rec["kind"] == HEADING or not (rec["rect"] as Rect2).has_point(pos):
			continue
		if not bool(rec["enabled"]):
			return {"row": int(rec["idx"]), "part": "off"}
		var ctl: Dictionary = rec["ctl"]
		for k in ["minus", "plus", "left", "right", "track", "button", "tap"]:
			if ctl.has(k) and (ctl[k] as Rect2).has_point(pos):
				return {"row": int(rec["idx"]), "part": k}
		return {"row": int(rec["idx"]), "part": "row"}
	return {"row": -1, "part": "body"}


## The redraw key: the size, the focus, the scroll, and every shown value.
static func sig(p: Dictionary, opts: Dictionary, touch: bool) -> Array:
	var vals: Array = []
	for rec in p["rows"]:
		vals.append(rec["word"])
	if p.has("rail"):
		return ["rail", int((p["card"] as Rect2).size.x), int((p["card"] as Rect2).size.y), int(float(p["cs"]) * 100.0), int(p["focus"]), int(p["scroll"]), vals, p["status"], int(p["tab_active"]), p["device"], p["style"], int(p["help_scroll"]), int(p["help_lines"]), int(float(p["slide"]) * 40.0)]
	return [int((p["card"] as Rect2).size.x), int((p["card"] as Rect2).size.y), int(p["cs"] * 100.0), touch, int(p["focus"]), int(p["scroll"]), vals, p["status"], p["confirm_labels"], str(p["title"]), str(p["hint"]), int(p["help_scroll"]), int(p["help_lines"])]


# --- Drawing --------------------------------------------------------------------------------------------------------------------

static func _inside(body: Rect2, r: Rect2) -> bool:
	return r.position.y >= body.position.y - 0.5 and r.end.y <= body.end.y + 0.5


static func draw(ci: CanvasItem, p: Dictionary, opts: Dictionary) -> void:
	if p.has("rail"):
		draw_rail(ci, p, opts)
		return
	var vp: Vector2 = ci.size if ci is Control else Vector2(1920, 1080)
	var ink := Color(UiLook.col(UiLook.INK))
	var dim := Color(UiLook.col(UiLook.INK_DIM))
	var edge := Color(UiLook.col(UiLook.EDGE), 0.55)
	var scrim := Color(UiLook.col(UiLook.SCRIM))
	var card: Rect2 = p["card"]
	var cs: float = p["cs"]
	var fs_body: int = p["fs_body"]
	var fs_small: int = p["fs_small"]
	UiText.no_outline = true
	ci.draw_rect(Rect2(Vector2.ZERO, vp), Color(0.02, 0.03, 0.06, 0.78))
	UiIcons.rrect(ci, card, 18.0 * cs, Color(scrim, 0.97), edge, 2.0)
	# The header: the title and the close cross.
	UiText.draw(ci, str(p["title"]), p["title_pos"], int(p["fs_title"]), ink, -1)
	_draw_close(ci, p["close"], ink, scrim, edge)
	_draw_rows(ci, p, opts, Vector2.ZERO)
	# The foot: the focused row's help (scrolled by whole lines when it is longer than the foot, with a thin bar at the right), then the keys.
	var foot: Rect2 = p["footer"]
	var fy: float = foot.position.y + UiText.ascent(fs_small)
	var hw: Dictionary = help_wrap(p)
	var hl: PackedStringArray = hw["lines"]
	var nl: int = int(p["help_lines"])
	var h0: int = clampi(int(p["help_scroll"]), 0, int(hw["max"]))
	for k in range(nl):
		if h0 + k < hl.size():
			UiText.draw(ci, hl[h0 + k], Vector2(foot.position.x, fy), fs_small, ink, -1)
		fy += float(p["lh_small"])
	if int(hw["max"]) > 0:
		var hb := Rect2(foot.end.x - float(p["sbw"]), foot.position.y, float(p["sbw"]), float(nl) * float(p["lh_small"]))
		ci.draw_rect(hb, Color(edge, 0.18))
		var hth: float = hb.size.y * float(nl) / float(hl.size())
		ci.draw_rect(Rect2(hb.position.x, hb.position.y + (hb.size.y - hth) * float(h0) / float(hw["max"]), hb.size.x, hth), Color(ink, 0.6))
	for hln in p["hint_lines"]:
		UiText.draw(ci, str(hln), Vector2(foot.position.x, fy), fs_small, dim, -1)
		fy += float(p["lh_small"])
	var cl: Array = p["confirm_labels"]
	for k in range(cl.size()):
		var cr3: Rect2 = p["confirm"][k]
		UiIcons.rrect(ci, cr3, cr3.size.y * 0.3, Color(ink, 0.92) if k == 0 else Color(scrim, 0.8), Color(UiLook.col(UiLook.EDGE), 0.7), 1.8)
		UiText.draw(ci, str(cl[k]), Vector2(cr3.get_center().x, cr3.get_center().y + float(fs_body) * 0.35), fs_body, Color(UiLook.col(UiLook.INK_DARK)) if k == 0 else ink, 0)
	UiText.no_outline = false


static func _draw_close(ci: CanvasItem, close: Rect2, ink: Color, scrim: Color, edge: Color) -> void:
	UiIcons.rrect(ci, close, close.size.y * 0.25, Color(scrim, 0.8), edge, 1.6)
	var cc: Vector2 = close.get_center()
	var cr: float = close.size.x * 0.22
	UiIcons.line(ci, cc + Vector2(-cr, -cr), cc + Vector2(cr, cr), maxf(2.0, close.size.x * 0.06), ink)
	UiIcons.line(ci, cc + Vector2(-cr, cr), cc + Vector2(cr, -cr), maxf(2.0, close.size.x * 0.06), ink)


## The rows and the scrollbar, `shift` pixels from their place (the Rail slides its panel in).
static func _draw_rows(ci: CanvasItem, p: Dictionary, opts: Dictionary, shift: Vector2) -> void:
	var ink := Color(UiLook.col(UiLook.INK))
	var dim := Color(UiLook.col(UiLook.INK_DIM))
	var dark := Color(UiLook.col(UiLook.INK_DARK))
	var edge := Color(UiLook.col(UiLook.EDGE), 0.55)
	var scrim := Color(UiLook.col(UiLook.SCRIM))
	var body: Rect2 = p["body"]
	var tm: float = p["tm"]
	var cs: float = p["cs"]
	var fs_body: int = p["fs_body"]
	var lh: float = p["lh"]
	var w: float = maxf(2.0, tm * 0.04)
	ci.draw_set_transform(shift, 0.0, Vector2.ONE)
	# The rows: an element is drawn when it is inside the body, so nothing spills over the header or the foot.
	var focus: int = int(p["focus"])
	for rec in p["rows"]:
		var r: Rect2 = rec["rect"]
		if not rec["visible"]:
			continue
		if rec["kind"] == HEADING:
			if _inside(body, r):
				UiText.draw(ci, str(rec["label_lines"][0]), Vector2(float(rec["label_x"]), float(rec["label_y"])), fs_body, dim, -1)
				ci.draw_line(Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.end.y), Color(edge, 0.5), 1.0)
			continue
		var on: bool = bool(rec["enabled"])
		var a: float = 1.0 if on else 0.42
		var is_focus: bool = int(rec["idx"]) == focus
		var rr: Rect2 = r.intersection(body)
		if rr.size.y > 1.0:
			if bool(rec.get("capturing", false)):
				UiIcons.rrect(ci, rr, tm * 0.2, Color(Color(UiLook.col(UiLook.WARN)), 0.12), Color(UiLook.col(UiLook.WARN)), 2.4)
			elif is_focus:
				UiIcons.rrect(ci, rr, tm * 0.2, Color(ink, 0.10), Color(ink, 0.75), 1.8)
			else:
				ci.draw_line(Vector2(r.position.x, rr.end.y), Vector2(r.end.x, rr.end.y), Color(edge, 0.12), 1.0)
		if not _inside(body, r):
			continue
		var ly: float = float(rec["label_y"])
		for ln in rec["label_lines"]:
			UiText.draw(ci, ln, Vector2(float(rec["label_x"]), ly), fs_body, Color(ink, a), -1)
			ly += lh
		var ctl: Dictionary = rec["ctl"]
		_draw_ctl(ci, rec, ctl, a, ink, dim, dark, edge, scrim, tm, fs_body, w, cs)
	# The scrollbar: a thin thumb at the body's right edge when the rows overflow.
	if float(p["max_scroll"]) > 0.0:
		var sb := Rect2(body.end.x - float(p["sbw"]), body.position.y, float(p["sbw"]), body.size.y)
		ci.draw_rect(sb, Color(edge, 0.18))
		var frac: float = body.size.y / float(p["content_h"])
		var th: float = maxf(sb.size.y * frac, tm * 0.5)
		var ty: float = sb.position.y + (sb.size.y - th) * (float(p["scroll"]) / float(p["max_scroll"]))
		ci.draw_rect(Rect2(sb.position.x, ty, sb.size.x, th), Color(ink, 0.6))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


static func _btn(ci: CanvasItem, r: Rect2, a: float, ink: Color, edge: Color, scrim: Color, glyph: String, w: float) -> void:
	var rr := Rect2(r.position + r.size * 0.12, r.size * 0.76)
	UiIcons.rrect(ci, rr, rr.size.y * 0.3, Color(scrim, 0.8 * a), Color(edge, a), 1.6)
	var c: Vector2 = rr.get_center()
	var k: float = rr.size.y * 0.22
	match glyph:
		"minus":
			ci.draw_line(c + Vector2(-k, 0), c + Vector2(k, 0), Color(ink, a), w, true)
		"plus":
			ci.draw_line(c + Vector2(-k, 0), c + Vector2(k, 0), Color(ink, a), w, true)
			ci.draw_line(c + Vector2(0, -k), c + Vector2(0, k), Color(ink, a), w, true)
		"left":
			UiIcons.chevron(ci, c, k * 1.6, -1.0, w, Color(ink, a))
		"right":
			UiIcons.chevron(ci, c, k * 1.6, 1.0, w, Color(ink, a))


static func _draw_ctl(ci: CanvasItem, rec: Dictionary, ctl: Dictionary, a: float, ink: Color, dim: Color, dark: Color, edge: Color, scrim: Color, tm: float, fs: int, w: float, cs: float) -> void:
	match rec["kind"]:
		TOGGLE:
			var sw: Rect2 = ctl["switch"]
			var is_on: bool = str(rec["word"]) == str(data().get("on", "On")) and bool(rec["enabled"])
			UiIcons.rrect(ci, sw, sw.size.y * 0.5, Color(ink, 0.92 * a) if is_on else Color(scrim, 0.8 * a), Color(edge, a), 1.8)
			var kr: float = sw.size.y * 0.34
			var kx: float = sw.end.x - sw.size.y * 0.5 if is_on else sw.position.x + sw.size.y * 0.5
			ci.draw_circle(Vector2(kx, sw.get_center().y), kr, Color(dark, a) if is_on else Color(ink, a))
			UiText.draw(ci, str(rec["word"]), Vector2(sw.position.x - tm * 0.2, sw.get_center().y + float(fs) * 0.35), fs, Color(dim, a), 1)
		CHOICE:
			_btn(ci, ctl["left"], a, ink, edge, scrim, "left", w)
			_btn(ci, ctl["right"], a, ink, edge, scrim, "right", w)
			var vr: Rect2 = ctl["value"]
			UiText.draw(ci, str(rec["word"]), Vector2(vr.get_center().x, vr.get_center().y + float(fs) * 0.35), fs, Color(ink, a), 0)
		SLIDER:
			_btn(ci, ctl["minus"], a, ink, edge, scrim, "minus", w)
			_btn(ci, ctl["plus"], a, ink, edge, scrim, "plus", w)
			var tr: Rect2 = ctl["track"]
			var ty: float = tr.get_center().y
			var th: float = maxf(4.0, tm * 0.1)
			var x0: float = tr.position.x + tm * 0.2
			var x1: float = tr.end.x - tm * 0.2
			ci.draw_line(Vector2(x0, ty), Vector2(x1, ty), Color(edge, 0.5 * a), th, true)
			var kx2: float = x0 + (x1 - x0) * float(rec["frac"])
			ci.draw_line(Vector2(x0, ty), Vector2(kx2, ty), Color(ink, a), th, true)
			ci.draw_circle(Vector2(kx2, ty), tm * 0.2, Color(ink, a))
			var vr2: Rect2 = ctl["value"]
			UiText.draw(ci, str(rec["word"]), Vector2(vr2.end.x, vr2.get_center().y + float(fs) * 0.35), fs, Color(ink, a), 1)
		BUTTON:
			var br: Rect2 = ctl["button"]
			UiIcons.rrect(ci, br, br.size.y * 0.3, Color(scrim, 0.8 * a), Color(edge, 0.9 * a), 1.8)
			UiText.draw(ci, str(rec["word"]), Vector2(br.get_center().x, br.get_center().y + float(fs) * 0.35), fs, Color(ink, a), 0)
		BIND:
			var tp: Rect2 = ctl["tap"]
			if bool(rec.get("capturing", false)):
				UiText.draw(ci, str(rec["word"]), Vector2(tp.end.x - tm * 0.2, tp.get_center().y + float(fs) * 0.35), fs, Color(UiLook.col(UiLook.WARN)), 1)
			else:
				var gh: float = float(rec["gh"])
				var tw: float = 0.0
				for sp in rec["specs"]:
					tw += UiGlyphs.width_spec(sp, gh) + gh * 0.08
				var gx: float = tp.end.x - tw
				for sp in rec["specs"]:
					gx += UiGlyphs.draw_spec(ci, sp, Vector2(gx, tp.get_center().y), gh, a, true) + gh * 0.08


# --- The Rail skin (docs/ui/menus-rail.md) ------------------------------------------------------------------------------------

## What a row's default shows as ("" for a heading, a button or a row with no option).
static func default_word(row: Dictionary) -> String:
	var o: Dictionary = row.get("o", {})
	if o.is_empty() or not o.has("default"):
		return ""
	var d: Dictionary = data()
	match row["kind"]:
		TOGGLE:
			return str(d.get("on", "On")) if bool(o["default"]) else str(d.get("off", "Off"))
		SLIDER:
			return slider_word(o, o["default"])
		CHOICE:
			return row_word(row, o["default"])
	return ""


## The Rail's Settings: tabs across the top (one per section; LB and RB, or Q and E, step between them), the rows in a dark panel on the left, the focused row's name, help, current value and default in a card on the right, and the
## buttons for the player's own device along the bottom. The rows, the focus, the scroll and every control are the same as the old card's (one continuous list; a tab is a jump to its section), so input is unchanged. `st` is as for `plan`
## plus {style, since, reduced}. The result has every key `plan` returns, "rail": true, and tabs [{label, idx (the section's heading row), rect}], tab_active, bar, help_card and the hint strip. `fits` is false when the tabs, the panel
## or the card do not fit; `plan` then lays the old card out.
static func rail_plan(vp: Vector2, s: float, dp: float, st: Dictionary, opts: Dictionary) -> Dictionary:
	var rws: Array = rows()
	var m: Dictionary = UiRail.metrics(vp, s, dp)
	var cs: float = float(m["cs"])
	var tm: float = float(m["tm"])
	var gap: float = float(m["gap"])
	var device: String = str(st.get("device", "kbd"))
	var style: String = str(st.get("style", "neutral"))
	var reduced: bool = bool(st.get("reduced", false))
	var margin: float = maxf(vp.x * 0.035, 20.0)
	var top: float = maxf(vp.y * 0.04, 16.0)
	var fs_tab: int = UiText.px(20.0, cs)
	var fs_kicker: int = int(m["fs_kicker"])
	var fs_s: int = UiText.px(18.0, cs)   # the same size `plan` wraps the help at
	var lh_small: float = UiText.height(fs_s) * 1.15
	var tab_h: float = maxf(44.0 * cs, tm)
	var bpad: float = maxf(6.0 * cs, 4.0)
	var tpad: float = maxf(18.0 * cs, 12.0)
	var gh: float = maxf(24.0 * cs, 20.0)
	var specs: Array = UiRail.hint_specs(device, "tabs", style)
	var lw: float = UiGlyphs.width_spec(specs[0], gh)
	var rwid: float = UiGlyphs.width_spec(specs[1], gh)
	var bar_h: float = tab_h + bpad * 2.0
	var x: float = margin + bpad * 2.0 + lw + gap * 2.0
	var tabs: Array = []
	for i in range(rws.size()):
		if rws[i]["kind"] != HEADING:
			continue
		var tw: float = UiText.width(str(rws[i]["label"]), fs_tab) + tpad * 2.0
		tabs.append({"label": str(rws[i]["label"]), "idx": i, "rect": Rect2(x, top + bpad, tw, tab_h)})
		x += tw + gap
	var bar := Rect2(margin, top, (x - gap + gap * 2.0 + rwid + bpad * 2.0) - margin, bar_h)
	var close_sz: float = maxf(tm, 40.0 * cs)
	var close := Rect2(vp.x - margin - close_sz, top + (bar_h - close_sz) * 0.5, close_sz, close_sz)
	var fits: bool = not tabs.is_empty() and bar.end.x <= close.position.x - gap * 2.0
	# The rows' panel and the help card.
	var top2: float = top + bar_h + gap * 2.5
	var hint_h: float = maxf(56.0 * cs, 44.0)
	var bottom: float = vp.y - hint_h - gap
	var pw: float = minf(vp.x * 0.58, 800.0 * maxf(cs, 1.0))
	var panel := Rect2(margin, top2, pw, bottom - top2)
	var ppad: float = maxf(12.0 * cs, 8.0)
	var body := Rect2(panel.position + Vector2(ppad, ppad), panel.size - Vector2(ppad, ppad) * 2.0)
	var hx: float = panel.end.x + gap * 3.0
	var hw: float = vp.x - margin - hx
	var card_h: float = minf(panel.size.y, 440.0 * maxf(cs, 1.0))
	var cpad: float = maxf(24.0 * cs, 14.0)
	var kick_h: float = UiText.height(fs_kicker) * 1.5
	var nd_h: float = lh_small * 2.0 + gap
	# A help longer than the card (Larger text) makes the card taller, down to the panel's foot, so none of it is left below the card.
	var long_at: int = int(st.get("focus", -1))
	if long_at >= 0 and long_at < rws.size():
		var need: int = UiText.wrap(str(rws[long_at].get("help", "")), fs_s, hw - cpad * 2.0).size()
		card_h = clampf(cpad * 2.0 + kick_h + nd_h + float(need) * lh_small + 1.0, card_h, panel.size.y)
	var cap: int = int(floor((card_h - cpad * 2.0 - kick_h - nd_h) / lh_small))
	var help_card := Rect2(hx, top2, hw, card_h)
	var footer := Rect2(hx + cpad, top2 + cpad + kick_h, hw - cpad * 2.0, float(maxi(cap, 1)) * lh_small)
	fits = fits and cap >= 3 and hw >= 200.0 * minf(cs, 1.0) and panel.size.y >= tm * 4.0 and body.size.x >= 360.0 * minf(cs, 1.0)
	var st2: Dictionary = st.duplicate()
	st2["_rail"] = {"panel": panel, "body": body, "close": close, "footer": footer, "help_lines": maxi(cap, 1)}
	var p: Dictionary = plan(vp, s, dp, false, st2, opts)
	# The hint strip along the bottom edge.
	var hint_gh: float = maxf(26.0 * cs, 22.0)
	var pairs: Array = [["move", UiData.t("prompt.rail_hint_choose_change")], ["tabs", UiData.t("prompt.rail_hint_tabs")], ["back", UiData.t("prompt.rail_hint_back")]]
	var entries: Array = UiRail.hint_entries(device, style, pairs, hint_gh, int(m["fs_small"]))
	fits = fits and UiRail.hints_width(entries, gap * 3.0) <= vp.x - margin * 2.0
	var focus: int = int(st.get("focus", -1))
	var active: int = 0   # the last section that starts at or above the focused row
	for k in range(tabs.size()):
		if focus >= 0 and int(tabs[k]["idx"]) <= focus:
			active = k
	p["rail"] = true
	p["tabs"] = tabs
	p["tab_active"] = active
	p["bar"] = bar
	p["bar_specs"] = specs
	p["bar_gh"] = gh
	p["bar_lw"] = lw
	p["fs_tab"] = fs_tab
	p["help_card"] = help_card
	p["help_cpad"] = cpad
	p["fs_kicker"] = fs_kicker
	p["hints"] = entries
	p["hint_gh"] = hint_gh
	p["hint_fs"] = int(m["fs_small"])
	p["hint_y"] = vp.y - hint_h * 0.5
	p["hint_x"] = margin
	p["margin"] = margin
	p["device"] = device
	p["style"] = style
	p["slide"] = UiRail.slide(float(st.get("since", 99.0)), reduced)
	p["vp_y"] = vp.y
	p["fits"] = bool(p["fits"]) and fits
	return p


static func draw_rail(ci: CanvasItem, p: Dictionary, opts: Dictionary) -> void:
	var vp: Vector2 = ci.size if ci is Control else Vector2(1920, 1080)
	var cs: float = float(p["cs"])
	var sl: float = float(p["slide"])
	var ink := Color(UiLook.col(UiLook.INK))
	var dim := Color(UiLook.col(UiLook.INK_DIM))
	var dark := Color(UiLook.col(UiLook.INK_DARK))
	var edge := Color(UiLook.col(UiLook.EDGE), 0.55)
	var scrim := Color(UiLook.col(UiLook.SCRIM))
	var bar: Rect2 = p["bar"]
	var panel: Rect2 = p["card"]
	var hc: Rect2 = p["help_card"]
	var up := Vector2(0.0, -(1.0 - sl) * (bar.end.y + float(p["margin"])))   # the tabs slide in from the top edge, the rows from the left edge, the help from the right edge
	var left := Vector2(-(1.0 - sl) * panel.end.x, 0.0)
	var right := Vector2((1.0 - sl) * (vp.x - hc.position.x), 0.0)
	UiText.no_outline = true
	ci.draw_rect(Rect2(Vector2.ZERO, vp), Color(0.02, 0.03, 0.06, 0.55))
	# The tabs.
	var br := Rect2(bar.position + up, bar.size)
	UiIcons.rrect(ci, br, br.size.y * 0.5, Color(scrim, 0.96), edge, 1.5)
	var specs: Array = p["bar_specs"]
	var gh: float = float(p["bar_gh"])
	UiGlyphs.draw_spec(ci, specs[0], Vector2(br.position.x + float(p["gap"]) * 2.0, br.get_center().y), gh, 1.0, true)
	UiGlyphs.draw_spec(ci, specs[1], Vector2(br.end.x - float(p["gap"]) * 2.0 - UiGlyphs.width_spec(specs[1], gh), br.get_center().y), gh, 1.0, true)
	var tabs: Array = p["tabs"]
	var fs_tab: int = int(p["fs_tab"])
	for k in range(tabs.size()):
		var tr: Rect2 = tabs[k]["rect"]
		var trs := Rect2(tr.position + up, tr.size)
		var on: bool = k == int(p["tab_active"])
		if on:
			UiIcons.rrect(ci, trs, trs.size.y * 0.5, Color(ink, 0.95))
		UiText.draw(ci, str(tabs[k]["label"]), Vector2(trs.get_center().x, trs.get_center().y + float(fs_tab) * 0.35), fs_tab, dark if on else Color(dim, 0.95), 0)
	_draw_close(ci, Rect2((p["close"] as Rect2).position + up, (p["close"] as Rect2).size), ink, scrim, edge)
	# The rows.
	UiIcons.rrect(ci, Rect2(panel.position + left, panel.size), 18.0 * cs, Color(scrim, 0.96), edge, 1.5)
	_draw_rows(ci, p, opts, left)
	# The help card: the focused row's name and words, then what it is now and what it is by default.
	var rws: Array = p["rows"]
	var focus: int = int(p["focus"])
	var kicker: String = ""
	var row: Dictionary = {}
	if focus >= 0 and focus < rws.size():
		var raw: Array = rows()
		if focus < raw.size():
			row = raw[focus]
			kicker = str(row["label"])
	var hw: Dictionary = help_wrap(p)
	var hl: PackedStringArray = hw["lines"]
	var h0: int = clampi(int(p["help_scroll"]), 0, int(hw["max"]))
	var lines: Array = []
	for k in range(int(p["help_lines"])):
		if h0 + k < hl.size():
			lines.append({"t": hl[h0 + k], "dim": false})
	var fs_s: int = int(p["fs_small"])
	UiRail.draw_card(ci, Rect2(hc.position + right, hc.size), kicker, lines, int(p["fs_kicker"]), fs_s, cs)
	if not row.is_empty() and bool(row.get("enabled", false)) and default_word(row) != "":
		var nd: String = UiData.fmt("prompt.rail_now_default", {"now": value_word(row, opts), "default": default_word(row)})
		var foot: Rect2 = p["footer"]
		var ny: float = foot.end.y + float(p["gap"])
		for ln in UiText.wrap(nd, fs_s, foot.size.x):
			UiText.draw(ci, str(ln), Vector2(foot.position.x + right.x, ny + UiText.ascent(fs_s)), fs_s, Color(dim, 0.95), -1)
			ny += float(p["lh_small"])
	# The hint strip.
	UiRail.draw_hints(ci, p["hints"], float(p["hint_x"]), float(p["hint_y"]), float(p["hint_gh"]), int(p["hint_fs"]), float(p["gap"]) * 3.0, 1.0)
	UiText.no_outline = false
