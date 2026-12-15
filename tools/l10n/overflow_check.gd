extends SceneTree
## The pseudo-locale against the real layout and the real font (Accessibility and Localization). It lays out each
## screen with ui/data and then with localization/pseudo/ui/data (tools/l10n/pseudo.mjs --write), lists what does not
## fit, and checks which scripts the game's one font can draw.
##
## The rule: each screen is asked with the widget's own plan(), with the features as ui/data/features.json ships them.
## The start menu, the pause menu, the match-over card and How to play are asked through a real HUD (menu_plan,
## pause_menu_plan, howto_plan), so they get the same inputs the game gives them. Where the Rail is usable and a Rail
## page does not fit, that is a failure of its own ("..., rail"), whatever the game falls back to. A widget with no
## plan to ask is listed as not checked: this file keeps no copy of a layout.
##
## It is a ratchet. Every overflow there is today is recorded in tools/l10n/overflow_known.json, one line each:
## "what | screen size | longer" (fits in English, not in the longer text) or "... | english" (does not fit even in
## English). It FAILS when a layout overflows that is not on the list, and when a listed one is fixed and still on it,
## so the list only gets shorter unless someone adds a line on purpose.
##
##     godot --headless --path . --script res://tools/l10n/overflow_check.gd              check
##     godot --headless --path . --script res://tools/l10n/overflow_check.gd -- --write   rewrite the list
##
## Changes nothing but the list, and only with --write (and its own preferences file): it swaps the tables inside UiData for this process. It ends on
## "OVERFLOW: N failed" (N = new + fixed). Exit 0 when N is 0; 1 otherwise, or when the pseudo files or the list are
## missing. The screens it cannot reach (the plates, the legend, the prompt row) are listed as not checked.

const SRC_DIR := "res://ui/data/"
const PSEUDO_DIR := "res://localization/pseudo/ui/data/"
const NAMES := ["terms", "options", "settings", "howto", "hints", "stances", "reads", "feedback", "send", "glyphs"]
const KNOWN := "res://tools/l10n/overflow_known.json"
const WORLD_CARDS := ["fold_flicker", "fold_start", "unfold"]   # the cards drawn as one line at the screen's centre (ui_event_hub.gd _world)

# Viewports from hud_check's lists: desktop, the Steam Deck, a small window, phones both ways, and two small browser windows.
const CASES := [[Vector2(1920, 1080), 1.0], [Vector2(1280, 720), 1.0], [Vector2(1280, 800), 1.0], [Vector2(1024, 576), 1.0], [Vector2(2400, 1080), 2.6],
	[Vector2(2532, 1170), 3.0], [Vector2(1170, 2532), 3.0], [Vector2(1080, 2340), 2.75], [Vector2(390, 844), 1.0], [Vector2(360, 640), 1.0]]

# One word or phrase per script, to see what the font can draw (the l10n plan's font table).
const SCRIPTS := {
	"Latin (French, Spanish, Portuguese)": "Paramètres Configuración Configurações ÀÉÎÕÜÇÑ",
	"Latin (German, Polish, Czech, Turkish)": "Einstellungen ß Ustawienia ąęłńśźż Nastavení řůě Ayarlar ğış",
	"Latin (Vietnamese)": "Cài đặt Tiếng Việt ằẳẵặ",
	"Greek": "Ρυθμίσεις",
	"Cyrillic": "Настройки Налаштування",
	"Arabic": "الإعدادات",
	"Hebrew": "הגדרות",
	"Devanagari (Hindi)": "सेटिंग्स",
	"Thai": "การตั้งค่า",
	"Chinese (Simplified)": "设置游戏",
	"Japanese": "設定 せってい セッテイ",
	"Korean": "설정",
}

var src: Dictionary = {}
var pseudo: Dictionary = {}
var lines: PackedStringArray = []
var newly_bad := 0
var cut_desktop: PackedStringArray = []   # the Settings rows whose English help is cut at 1920x1080
var found: Dictionary = {}                 # this run's overflows, as the lines of the list
var laid_out := 0                          # layouts planned: none would mean the check saw nothing
var hud: UiHud                             # one real HUD, resized for each case
var broken: PackedStringArray = []         # reasons the check itself could not do its work
var not_checked: PackedStringArray = []    # widgets with no plan to ask


func _initialize() -> void:
	for n in NAMES:
		src[n] = _load(SRC_DIR + n + ".json")
		var p: String = PSEUDO_DIR + n + ".json"
		pseudo[n] = _load(p) if FileAccess.file_exists(p) else src[n]
	if not FileAccess.file_exists(PSEUDO_DIR + "terms.json"):
		print("overflow_check: no pseudo-locale at %s (run node tools/l10n/pseudo.mjs --write)" % PSEUDO_DIR)
		quit(1)
		return
	_run.call_deferred()


func _run() -> void:
	UiData.ensure()
	# Opening the menu reads and writes the player's remembered choices: the check keeps its own file, so it neither
	# depends on this machine's saved setup nor touches it.
	UiPrefs.path = "user://overflow_check_prefs.json"
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(UiPrefs.path)
	UiFeedback.info_override = {"version": "0.1.10", "commit": "0123456789abcdef", "date": "2026-12-31"}   # a shipped build prints its version line
	await _make_hud()
	_fonts()
	await _screens()
	_cards_and_banner()
	await _guides()
	lines.append("")
	lines.append("Not checked here (no plan() to call without a live fighter model): the nameplates and their chips (UiPlate cuts a long name with an ellipsis), the prompt row and the How to play stances table's cells.")
	for nc in not_checked:
		lines.append("Not checked (no plan to ask): %s" % nc)
	lines.append("overflow_check: %d screen layouts fit in English but not in the pseudo-locale" % newly_bad)
	var failed: int = _ratchet()
	print("\n".join(lines))
	quit(0 if failed == 0 else 1)


## Hold this run against the recorded list (or write it, with --write). Returns how many things are wrong.
func _ratchet() -> int:
	var now: Array = found.keys()
	now.sort()
	lines.append("")
	for why in broken:
		lines.append("overflow_check: %s" % why)
	if not broken.is_empty():
		lines.append("OVERFLOW: %d failed" % broken.size())
		return broken.size()
	if laid_out == 0:
		lines.append("overflow_check: no layout was planned, so nothing was checked")
		lines.append("OVERFLOW: 1 failed")
		return 1
	if "--write" in OS.get_cmdline_user_args():
		var out := {"schema": 1, "note": "The layouts that overflow today (tools/l10n/overflow_check.gd). Only take lines out: add one only when an overflow is accepted on purpose.", "overflows": now}
		var f := FileAccess.open(KNOWN, FileAccess.WRITE)
		if f == null:
			lines.append("overflow_check: could not write %s" % KNOWN)
			lines.append("OVERFLOW: 1 failed")
			return 1
		f.store_string(JSON.stringify(out, "  ") + "\n")
		f.close()
		lines.append_array(_split(now))
		lines.append("overflow_check: wrote %d lines to %s" % [now.size(), KNOWN])
		lines.append("OVERFLOW: 0 failed")
		return 0
	var known = _load(KNOWN).get("overflows") if FileAccess.file_exists(KNOWN) else null
	if not (known is Array):
		lines.append("overflow_check: no recorded list at %s (run with -- --write)" % KNOWN)
		lines.append("OVERFLOW: 1 failed")
		return 1
	lines.append_array(_split(now))
	var new_ones: PackedStringArray = []
	var fixed: PackedStringArray = []
	for k in now:
		if not (known as Array).has(k):
			new_ones.append(str(k))
	for k in known:
		if not found.has(k):
			fixed.append(str(k))
	for k in new_ones:
		lines.append("  NEW overflow, not on the list: %s" % k)
	for k in fixed:
		lines.append("  FIXED, take it off the list: %s" % k)
	if not new_ones.is_empty() or not fixed.is_empty():
		lines.append("  (after a text or layout change: fix what is new; then -- --write records the list as it now is)")
	lines.append("overflow_check: %d overflows recorded, %d found, %d new, %d fixed and still listed" % [(known as Array).size(), now.size(), new_ones.size(), fixed.size()])
	lines.append("OVERFLOW: %d failed" % (new_ones.size() + fixed.size()))
	return new_ones.size() + fixed.size()


## Note one overflow. `longer` false: it does not fit even in English.
func _found(what: String, vt: String, english: bool) -> void:
	found["%s | %s | %s" % [what, vt, "english" if english else "longer"]] = true


func _load(path: String) -> Dictionary:
	var v = JSON.parse_string(FileAccess.get_file_as_string(path))
	return v if v is Dictionary else {}


## Point UiData at one set of tables for this process.
func _use(t: Dictionary) -> void:
	UiData.ensure()
	UiData._terms = t["terms"]
	UiData._options = (t["options"] as Dictionary).get("options", {})
	UiData._settings = t["settings"]
	UiData._howto = t["howto"]
	UiData._hints = t["hints"]
	UiData._stances = t["stances"]
	UiData._reads = t["reads"]
	UiData._feedback = t["feedback"]
	UiData._send = t["send"]
	UiData._glyphs = t["glyphs"]


func _fonts() -> void:
	var f: Font = UiText.f()
	lines.append("Font: %s (the engine's built-in fallback; no font is bundled)" % f.get_font_name())
	var miss := ""
	for ch in "áçďéĝĥíĵķĺñöŕšţüŵýžÅÇĎÉĜĤÎĴĶĹÑÖŔŠŢÜŴÝŽ":
		if not f.has_char(ch.unicode_at(0)):
			miss += ch
	lines.append("  pseudo-locale accents: %s" % ("all drawn" if miss == "" else "MISSING " + miss))
	for name in SCRIPTS:
		var s: String = SCRIPTS[name]
		var n := 0
		var have := 0
		for ch in s:
			if ch == " ":
				continue
			n += 1
			if f.has_char(ch.unicode_at(0)):
				have += 1
		lines.append("  %-40s %3d%% of its letters (%d of %d)" % [name, int(round(100.0 * have / maxf(1.0, n))), have, n])
	lines.append("")


## A real HUD to ask. It is never drawn: its plan functions are.
func _make_hud() -> void:
	hud = UiHud.new()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], [UiData.display_name("protagonist"), UiData.display_name("anti_hero")])
	await process_frame


## Give the HUD the case's screen. False (and the check fails) if it did not take it: a wrong size would pass quietly.
func _size_hud(sz: Vector2, dpv: float, touch: bool) -> bool:
	root.size = Vector2i(sz)   # a headless window is 64 by 64: anything that asks the viewport gets the case's own size
	hud.size = sz
	hud.set_option("touch_ui", touch)
	hud.set_density(dpv)
	await process_frame
	if hud.layout.vp != sz or hud.layout.touch_ui != touch:
		var why := "the HUD is %s touch %s, the case %s touch %s" % [str(hud.layout.vp), str(hud.layout.touch_ui), str(sz), str(touch)]
		if not broken.has(why):
			broken.append(why)
		return false
	return true


## Open the start menu as the game does. show_start_menu does nothing while a menu is already up, so it is closed
## first; and the check fails if the HUD did not take what was asked, or every case would quietly be the last one.
func _open_menu(mid: bool) -> void:
	hud._notice_open = false
	hud._menu_kind = false
	hud.show_start_menu(mid)
	if not hud.is_start_menu_open() or hud._menu_mid != mid:
		var why := "the HUD did not open the start menu (%s a match)" % ("from" if mid else "outside")
		if not broken.has(why):
			broken.append(why)


## The start menu as the player's screen shows it: the mode list, the setup page and the Quit question; where the Rail
## cannot hold a page (or is not usable at all), the single screen the HUD falls back to as well.
func _menus(results: Dictionary, vt: String, which: int, touch: bool) -> void:
	var usable: bool = UiData.feature("menu_modes") and UiRail.usable(hud.layout.vp, touch)
	for dev in ["kbd", "pad"]:
		hud._set_device = dev
		for players in [1, 2]:
			for mid in [false, true]:
				_open_menu(mid)   # as the game opens it, at boot or from a match
				hud._set_device = dev
				hud._menu_cfg["players"] = players
				hud._menu_focus = 0
				var rail_ok := true
				if usable:
					hud._menu_page = UiMenu.PAGE_SETUP
					var sp: Dictionary = hud.menu_plan()
					_put(results, "start menu, setup page, %d player%s, rail" % [players, "s" if players > 1 else ""], vt, which, sp, "")
					hud._menu_page = UiMenu.PAGE_MODES
					hud._menu_tip = true   # a first visit with no controller says one feels best: the longest the list gets
					var ml: Dictionary = hud.menu_plan()
					_put(results, "start menu, mode list, rail", vt, which, ml, "")
					rail_ok = bool(sp["fits"]) and bool(ml["fits"])
				if not usable or not rail_ok:
					hud._menu_page = ""
					_put(results, "start menu, single screen, %d player%s" % [players, "s" if players > 1 else ""], vt, which, hud.menu_plan(), "")
		_open_menu(false)
		hud._set_device = dev
		hud._menu_page = UiMenu.PAGE_QUIT
		hud._menu_focus = 1
		_put(results, "start menu, quit question%s" % (", rail" if usable else ""), vt, which, hud.menu_plan(), "")
	hud._notice_open = false
	hud._menu_kind = false
	hud._menu_page = ""


## The pause menu with its match facts and join line, its two questions, and the match-over card.
func _pauses(results: Dictionary, vt: String, which: int, touch: bool) -> void:
	var usable: bool = UiRail.usable(hud.layout.vp, touch)
	var names: Array = ["protagonist", "anti_hero", "empress", "cyborg"].map(func(id): return UiData.display_name(id))
	var longest := 0
	for i in range(names.size()):
		if str(names[i]).length() > str(names[longest]).length():
			longest = i
	for m in hud.hub.models:
		m.name = str(names[longest])
	hud.hub.damage = {"structures": 999, "craters": 999}
	# [name, confirm, quit question, over, player two is the computer, nobody won]
	var states: Array = [["pause menu", false, false, false, false, false], ["pause menu, with the join line", false, false, false, true, false],
		["pause menu, new match question", true, false, false, false, false], ["pause menu, quit question", false, true, false, false, false],
		["match-over card, one player", false, false, true, true, false], ["match-over card, two players", false, false, true, false, false],
		["match-over card, nobody won", false, false, true, true, true]]
	for stt in states:
		for dev in ["kbd", "pad"]:
			(hud.hub.models[0] as UiFighterModel).ai = false
			(hud.hub.models[1] as UiFighterModel).ai = bool(stt[4])
			hud.set_join_available(true, dev == "kbd")
			hud._set_device = dev
			hud._pm_open = true
			hud._pm_confirm = bool(stt[1])
			hud._pm_quit = bool(stt[2])
			hud._pm_over = bool(stt[3])
			hud.hub.no_contest = bool(stt[5])
			hud.hub.winner = 0 if (bool(stt[3]) and not bool(stt[5])) else -1
			hud._pm_focus = 0
			var p: Dictionary = hud.pause_menu_plan()
			_put(results, str(stt[0]), vt, which, p, "")
			if usable:
				_put(results, "%s, rail" % stt[0], vt, which, {"fits": p.has("rail") and bool(p["fits"])}, "")
	hud._pm_open = false
	hud._pm_over = false
	hud._pm_confirm = false
	hud._pm_quit = false
	hud.hub.winner = -1
	hud.hub.no_contest = false


## How to play as each player sees it: keyboard (one, or two sharing it), pad, touch; all the pages, and the first run's.
func _howtos(results: Dictionary, vt: String, which: int, touch: bool) -> void:
	var variants: Array = [["touch", "touch", 1]] if touch else [["keyboard", "kbd", 1], ["keyboard, two players", "kbd", 2], ["pad", "xbox", 1]]
	for v in variants:
		for first in [false, true]:
			for i in range(2):
				var m: UiFighterModel = hud.hub.models[i]
				m.ai = i >= int(v[2])
				m.device = str(v[1])
			hud._howto_first = first
			hud._howto_page = 0
			hud._howto_tab = -1
			hud._howto_scroll = 0
			var p: Dictionary = hud.howto_plan()
			_put(results, "how to play, %s%s" % [v[0], ", first run" if first else ""], vt, which, p, "cs")
	for m in hud.hub.models:
		m.device = "kbd"


## One screen at every case, English then pseudo: {tag: [fits_en, fits_pseudo, note]}.
func _screens() -> void:
	lines.append("Screens: fits in English / fits in the pseudo-locale (cs is the type scale a card shrank to)")
	var vo := {"camera_zoom": 7.0, "pad_preset": "arena", "left_handed": false, "thickness": 1.0, "hitstop_scale": 0.5}
	var results: Dictionary = {}
	for which in [0, 1]:
		_use(src if which == 0 else pseudo)
		for cs in CASES:
			var sz: Vector2 = cs[0]
			var dpv: float = cs[1]
			for touch in [false, true]:
				if not await _size_hud(sz, dpv, touch):
					continue
				var lay: UiLayout = hud.layout
				var vt := "%dx%d dp %.1f%s" % [int(sz.x), int(sz.y), dpv, " touch" if touch else ""]
				_put(results, "notice (gate)", vt, which, UiNotice.plan(sz, lay.s, dpv, touch, {"focus": -1, "gate": true, "safe": lay.safe}), "can_scroll")
				_menus(results, vt, which, touch)
				_pauses(results, vt, which, touch)
				var sp: Dictionary = UiSettings.plan(sz, lay.s, dpv, touch, {"focus": 1, "scroll": 0.0}, vo)
				# The foot shows the focused row's help in help_lines lines and ends a longer one in "..." (UiSettings.draw).
				var cut := 0
				for rec in sp["rows"]:
					if UiText.wrap(str(rec.get("help", "")), int(sp["fs_small"]), (sp["footer"] as Rect2).size.x).size() > int(sp["help_lines"]):
						cut += 1
						if which == 0 and sz == Vector2(1920, 1080) and not touch:
							cut_desktop.append(str(rec.get("key", rec.get("label", "?"))))
				sp["cut"] = cut
				_put(results, "settings", vt, which, sp, "cut")
				_howtos(results, vt, which, touch)
				for st in [UiFeedback.STATE_WRITE, UiFeedback.STATE_COPIED, UiFeedback.STATE_REVIEW]:
					_put(results, "feedback, %s" % st, vt, which, UiFeedback.plan(sz, lay.s, dpv, touch, st), "")
				if not touch:
					for ph in UiLoading.PHASES:
						_put(results, "loading, %s" % ph, vt, which, UiLoading.plan(sz, lay.s, dpv, lay.safe, {"phase": ph, "progress": 0.5}), "")
				if sz.y > sz.x:
					_put(results, "turn your phone", vt, which, UiTurn.plan(sz, lay.s, dpv), "")
				var rect: Rect2 = lay.prompts[1]
				if rect.size.y > 0.0:
					for kind in ["prompt", "joined", "left"]:
						for way in [["any", ""], ["key", " (keyboard)"], ["pad", " (controller)"], ["board", " (named key)"]]:   # what a second player can do (UiHud._join_way)
							var p: Dictionary = UiJoin.plan(rect, lay.s, kind, way[0], "J")
							var ok: bool = bool(p.get("fits", false)) and UiText.width(str(p.get("text", "")), int(p.get("fs", 14))) <= rect.size.x
							_put(results, "join line, %s%s" % [kind, way[1]], vt, which, {"fits": ok}, "")
	var screens: Array = results.keys()
	screens.sort()
	for scr in screens:
		var per: Dictionary = results[scr]
		var bad_en: PackedStringArray = []
		var bad_ps: PackedStringArray = []
		var notes: PackedStringArray = []
		for vt in per:
			var r: Array = per[vt]
			if not r[0]:
				bad_en.append(vt)
				_found(str(scr), str(vt), true)
			if not r[1]:
				bad_ps.append(vt)
				if r[0]:
					newly_bad += 1
					_found(str(scr), str(vt), false)
			if str(r[2]) != "" or str(r[3]) != "":
				notes.append("%s: English %s, pseudo %s" % [vt, str(r[2]) if str(r[2]) != "" else "-", str(r[3]) if str(r[3]) != "" else "-"])
		var verdict: String = "fits everywhere" if bad_ps.is_empty() else "OVERFLOWS at %s" % ", ".join(bad_ps)
		if not bad_en.is_empty():
			verdict += "  (English already fails at %s)" % ", ".join(bad_en)
		lines.append("  %-34s %s" % [scr, verdict])
		for nt in notes:
			lines.append("      %s" % nt)
	lines.append("  Settings rows whose English help ends in ... at 1920x1080: %s" % ", ".join(cut_desktop))
	lines.append("")


## The control guide of each player, at each landscape window: the words of every row end inside its box, and the box is on the screen. Two players, against each other (one column each) and in Pile-On
## (player two's lies in two columns under the plate). 960 by 540 is added to the sizes: it is where the two columns ran off the screen.
func _guides() -> void:
	var results: Dictionary = {}
	for which in [0, 1]:
		_use(src if which == 0 else pseudo)
		var sizes: Array = CASES.duplicate()
		sizes.append([Vector2(960, 540), 1.0])
		for cs in sizes:
			var sz: Vector2 = cs[0]
			if sz.y > sz.x or not await _size_hud(sz, cs[1], false):
				continue
			var vt := "%dx%d dp %.1f" % [int(sz.x), int(sz.y), cs[1]]
			for pile_on in [false, true]:
				hud.set_option("control_hints", "always")
				for slot in 2:
					hud.hub.model(slot).ai = false
				hud.hub.set_horde_in([pile_on, pile_on])
				for i in range(3):
					hud.advance(1.0 / 60.0)
				for slot in 2:
					var ok := true
					var m: UiFighterModel = hud.hub.model(slot)
					for dev in ["kbd", "pad0"]:
						m.device = dev
						var o: Dictionary = hud._o()
						o["legend_columns"] = hud._legend_columns(slot)
						var rect: Rect2 = hud.layout.hints[slot]
						var p: Dictionary = UiHints.plan(m, rect, hud.layout.s, o)
						if (p["rows"] as Array).is_empty():
							continue
						laid_out += 1
						var box: Rect2 = p["box"]
						var shown: Rect2 = UiHints.screen_box(m, rect, hud.layout.s, o)
						ok = ok and Rect2(Vector2.ZERO, sz).encloses(shown)
						for r in p["rows"]:
							var words: String = str(r["label"]) + (("  " + str(r["note"])) if str(r.get("note", "")) != "" else "")
							ok = ok and float(r["lx"]) + UiText.width(words, int(p["fs"])) <= box.end.x + 0.5
					_put(results, "control guide, %s, player %d" % ["Pile-On" if pile_on else "versus", slot + 1], vt, which, {"fits": ok}, "")
	hud.hub.set_horde_in([false, false])
	lines.append("Control guides: fits in English / fits in the pseudo-locale")
	var names: Array = results.keys()
	names.sort()
	for scr in names:
		var bad_en: PackedStringArray = []
		var bad_ps: PackedStringArray = []
		for vt in results[scr]:
			var r: Array = results[scr][vt]
			if not r[0]:
				bad_en.append(vt)
				_found(str(scr), str(vt), true)
			if not r[1]:
				bad_ps.append(vt)
				if r[0]:
					newly_bad += 1
					_found(str(scr), str(vt), false)
		var verdict: String = "fits everywhere" if bad_ps.is_empty() else "OVERFLOWS at %s" % ", ".join(bad_ps)
		if not bad_en.is_empty():
			verdict += "  (English already fails at %s)" % ", ".join(bad_en)
		lines.append("  %-34s %s" % [scr, verdict])
	lines.append("")


func _put(results: Dictionary, screen: String, vt: String, which: int, p: Dictionary, extra: String) -> void:
	if not results.has(screen):
		results[screen] = {}
	laid_out += 1
	var per: Dictionary = results[screen]
	if not per.has(vt):
		per[vt] = [true, true, "", ""]
	per[vt][which] = bool(per[vt][which]) and bool(p.get("fits", true))
	# What the screen gave up to fit, worth knowing even when it fits: a scroll, a smaller type, help cut short.
	if extra != "" and p.has(extra):
		var v = p[extra]
		var note := ""
		if extra == "can_scroll" and bool(v):
			note = "scrolls"
		elif extra == "cut" and int(v) > 0:
			note = "%d helps cut with ..." % int(v)
		elif extra == "cs" and float(v) < 0.999:
			note = "type x%.2f" % float(v)
		per[vt][2 + which] = note


## The wound card titles (UiCards: shrink to the floor, then split in two) and the banner (UiCenter: one line, no fit).
func _cards_and_banner() -> void:
	lines.append("In-match text (the widths of the real font at the size each widget uses):")
	var en_titles: PackedStringArray = []    # the list names a title or a banner by its English words, so a re-made pseudo-locale does not rename it
	var en_banners: PackedStringArray = []
	var en_subs: Array = []
	var en_bad: Dictionary = {}              # the lines that already fail in English
	var en_world: Dictionary = {}
	_use(src)
	for wk in WORLD_CARDS:
		en_world[wk] = UiData.t("card." + wk)
	var region_sets: Array = _region_sets()
	lines.append("  RATTLED's second line is measured for %d region lists: %s" % [region_sets.size(), ", ".join(PackedStringArray(region_sets.map(func(x): return "+".join(PackedStringArray(x)))))])
	for which in [0, 1]:
		_use(src if which == 0 else pseudo)
		var titles: PackedStringArray = []
		var T: Dictionary = UiData._terms
		for rk in T.get("region", {}):
			for sk in T.get("stage", {}):
				titles.append(UiData.fmt("card.region_stage", {"region": T["region"][rk], "stage": T["stage"][sk]}))
			for sk in T.get("internal_stage", {}):
				titles.append(UiData.fmt("card.internal", {"region": T["region"][rk], "stage": T["internal_stage"][sk]}))
		var pairs: Array = []   # [title, second line]: a card's "_sub" words are drawn under its title, not as a title (UiCards.plan)
		for ck in T.get("card", {}):
			if ck in ["region_stage", "internal"] or ck in WORLD_CARDS:
				continue
			if str(ck).ends_with("_sub"):
				var head: String = str(ck).trim_suffix("_sub")
				if not T["card"].has(head):
					head = head.trim_suffix("_open")
				pairs.append([UiData.t("card." + head), UiData.fmt("card." + ck, {"n": 9})])
				continue
			titles.append(UiData.fmt("card." + ck, {"n": 9, "station": str(T.get("station", {}).get("chest", "")), "stage": str(T.get("chip_stage", {}).get("2", ""))}))
		# RATTLED's second line is the list of the fighter's regions: the longest it can be is all of them (ui_event_hub.gd).
		for regions in region_sets:
			pairs.append([UiData.t("card.facade_crack"), " · ".join((regions as Array).map(func(x): return UiData.t("region." + str(x))))])
		var banners: PackedStringArray = []
		for v in (T.get("banner_rename", {}) as Dictionary).values():
			banners.append(str(v).to_upper())   # a move's banner is drawn in capitals (ui_event_hub.gd)
		banners.append(UiData.fmt("state.chain", {"n": 5}))
		if which == 0:
			en_subs = pairs.map(func(pr): return str(pr[1]) if str(pr[0]) != UiData.t("card.facade_crack") else "RATTLED: " + str(pr[1]))
			en_titles = titles.duplicate()
			en_banners = banners.duplicate()
		var label: String = "English" if which == 0 else "pseudo"
		var card_bad: Dictionary = {}
		var banner_bad: Dictionary = {}
		for cs in CASES:
			var sz: Vector2 = cs[0]
			var lay := UiLayout.new()
			lay.dp = cs[1]
			lay.compute(sz, false)
			var vt := "%dx%d dp %.1f" % [int(sz.x), int(sz.y), cs[1]]
			var s: float = lay.s
			root.size = Vector2i(sz)
			var r := Rect2(lay.cards[0].position, Vector2(lay.cards[0].size.x, lay.card_h))
			if r.size.x > 0.0 and not lay.cards_none:
				for ti in range(titles.size()):
					var t: String = titles[ti]
					laid_out += 1
					var tp: Dictionary = UiCards.plan(t, "", r.size, s)
					var tl: PackedStringArray = tp["lines"]
					var ok: bool = float(tl.size()) * (float(tp["fs"]) + 2.0) <= r.size.y
					for l in tl:
						ok = ok and UiText.width(l, int(tp["fs"])) <= float(tp["max_w"])
					if not ok:
						if not card_bad.has(t):
							card_bad[t] = []
						card_bad[t].append(vt)
						var ck: String = "wound card: %s" % (en_titles[ti] if ti < en_titles.size() else t)
						if which == 0:
							en_bad[ck + vt] = true
							_found(ck, vt, true)
						elif not en_bad.has(ck + vt):
							_found(ck, vt, false)
			# A card's second line, laid out by the card's own plan: every line inside the room, and the card no taller than its column (in portrait, than the space above the fighters').
			if r.size.x > 0.0 and not lay.cards_none:
				var room_h: float = lay.clear_zone.position.y - r.position.y if lay.portrait else lay.cards[0].size.y
				for pi in range(pairs.size()):
					laid_out += 1
					var pl: Dictionary = UiCards.plan(str(pairs[pi][0]), str(pairs[pi][1]), r.size, s)
					var fits: bool = not (pl["sub_lines"] as PackedStringArray).is_empty() and float(pl["h"]) <= room_h
					for l in (pl["sub_lines"] as PackedStringArray):
						fits = fits and UiText.width(l, int(pl["sub_fs"])) <= float(pl["max_w"])
					for l in (pl["lines"] as PackedStringArray):
						fits = fits and UiText.width(l, int(pl["fs"])) <= float(pl["max_w"])
					if not fits:
						var t2: String = str(pairs[pi][1])
						if not card_bad.has(t2):
							card_bad[t2] = []
						card_bad[t2].append(vt)
						var sk: String = "wound card: %s" % str(en_subs[pi])
						if which == 0:
							en_bad[sk + vt] = true
							_found(sk, vt, true)
						elif not en_bad.has(sk + vt):
							_found(sk, vt, false)
			# World cards: centre lines. Only a plan of the widget's own can say where one stands.
			var cards_script: GDScript = load("res://ui/widgets/ui_cards.gd")
			if cards_script.get_script_method_list().any(func(mm): return str(mm["name"]) == "world_plan"):
				for wk in WORLD_CARDS:
					laid_out += 1
					var wt: String = UiData.t("card." + wk)
					var wr: Rect2 = (cards_script.call("world_plan", wt, lay.world_card, s) as Dictionary)["rect"]
					if wr.position.x < 0.0 or wr.end.x > sz.x or wr.intersects(lay.plate[0]) or wr.intersects(lay.plate[1]):
						var wkey: String = "world card: %s" % str(en_world[wk])
						if which == 0:
							en_bad[wkey + vt] = true
							_found(wkey, vt, true)
						elif not en_bad.has(wkey + vt):
							_found(wkey, vt, false)
			elif which == 0 and not_checked.is_empty():
				not_checked.append("world cards (%s): UiCards has no world_plan" % ", ".join(PackedStringArray(WORLD_CARDS.map(func(k): return str(en_world[k])))))
			# Banners: the widget's own box, which must stay on the screen and clear of the two plates.
			for bi in range(banners.size()):
				var bt: String = banners[bi]
				laid_out += 1
				var box: Rect2 = UiCenter.banner_box(lay, s, bt)
				if box.position.x < 0.0 or box.end.x > sz.x or box.intersects(lay.plate[0]) or box.intersects(lay.plate[1]):
					if not banner_bad.has(bt):
						banner_bad[bt] = []
					banner_bad[bt].append(vt)
					var bk: String = "banner: %s" % (en_banners[bi] if bi < en_banners.size() else bt)
					if which == 0:
						en_bad[bk + vt] = true
						_found(bk, vt, true)
					elif not en_bad.has(bk + vt):
						_found(bk, vt, false)
		lines.append("  %s: %d of %d wound card titles do not fit their card at the text floor somewhere" % [label, card_bad.size(), titles.size()])
		for t in card_bad:
			lines.append("      %s  at %s" % [t, ", ".join(PackedStringArray(card_bad[t]))])
		lines.append("  %s: %d of %d banners leave the screen or cover a plate somewhere" % [label, banner_bad.size(), banners.size()])
		for t in banner_bad:
			lines.append("      %s  at %s" % [t, ", ".join(PackedStringArray(banner_bad[t]))])
	_use(src)


## The distinct region lists among the four fighters, from the HUD's own models.
func _region_sets() -> Array:
	var out: Array = []
	for pair in [["protagonist", "anti_hero"], ["empress", "cyborg"]]:
		hud.setup(pair, [UiData.display_name(pair[0]), UiData.display_name(pair[1])])
		for m in hud.hub.models:
			if not out.has(m.regions):
				out.append((m.regions as Array).duplicate())
	return out


## The list in four groups: a computer's screen first (a desktop size, no touch), English failures first.
func _split(keys: Array) -> PackedStringArray:
	var groups := {"COMPUTER, english": [], "COMPUTER, longer": [], "PHONE, english": [], "PHONE, longer": []}
	for k in keys:
		var part: PackedStringArray = str(k).split(" | ")
		var vt: String = part[part.size() - 2]
		var size: PackedStringArray = vt.split(" ")[0].split("x")
		var computer: bool = vt.ends_with("dp 1.0") and int(size[0]) >= 1024 and int(size[0]) > int(size[1])
		(groups["%s, %s" % ["COMPUTER" if computer else "PHONE", part[part.size() - 1]]] as Array).append(str(k))
	var out: PackedStringArray = []
	for g in groups:
		out.append("LIST %s (%d):" % [g, (groups[g] as Array).size()])
		for k in groups[g]:
			out.append("  " + str(k))
	return out
