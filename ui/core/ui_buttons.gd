class_name UiButtons
extends RefCounted
## The pages of every button (features.json pad_page; docs/ui/pad-page.md), printed from Combat's button table (data/combat/buttons.json;
## docs/combat/button-table.md), read the way tools/lib/buttons.js reads it. No sentence is UI's: the table says what each press does,
## and the player's own layout says which button to draw. The first page is the table's `glance` lines, one a button; the pages after it
## are its groups, only what is on in this build. Nothing here writes anything.

const PATH := "res://data/combat/buttons.json"
## The pages after the first: each is its columns, each column the table's groups in it. One column alone is split in two by length. The menus,
## two players and the practice room are not presses of a fight, so they have none. At large text fewer groups share, at the largest fewer still.
const PRESS_PAGES := [[["fly"], ["guard"]], [["blows"]], [["strikes"], ["grab"]], [["energy"], ["power", "targets", "system"]], [["moments"]]]
const PRESS_PAGES_LARGE := [[["fly"]], [["guard"]], [["blows"]], [["strikes"], ["grab"]], [["energy"]], [["power", "targets", "system"]], [["moments"]]]
const PRESS_PAGES_LARGEST := [[["fly"]], [["guard"]], [["blows"]], [["strikes"]], [["grab"]], [["energy"]], [["power", "targets", "system"]], [["moments"]]]

static var _table: Dictionary = {}
static var _files: Dictionary = {}
static var table_override = null   # for a check: a table of its own
static var window_h: float = 720.0   # the window's height in dp: a short one shares fewer groups a page, as large text does


static func table() -> Dictionary:
	if table_override != null:
		return table_override
	if _table.is_empty():
		_table = UiData._read(PATH)
	return _table


## Whether the table carries the first page's lines. Without them How to play stays as it is.
static func ready() -> bool:
	return not (table().get("glance", []) as Array).is_empty()


static func fight() -> String:
	return "horde" if UiData.name_mode == "horde" else "duel"


## Whether one of the table's switches is on in this build. A check turns one on through UiData under the key "pad_<id>".
static func on(id: String) -> bool:
	var forced = UiData.pad_override(id)
	if forced != null:
		return bool(forced)
	var sw: Dictionary = (table().get("switches", {}) as Dictionary).get(id, {})
	if sw.is_empty() or (sw.has("built") and not bool(sw["built"])):
		return false
	var file: String = str(sw.get("file", ""))
	var path: Array = sw.get("path", [])
	if file == "ui/data/features.json" and path.size() == 2:
		return UiData.feature(str(path[1]))
	if not _files.has(file):
		_files[file] = UiData._read("res://" + file)
	var at = _files[file]
	for k in path:
		at = (at as Dictionary).get(str(k)) if at is Dictionary else null
	return at == sw.get("is", true)


static func kind(line: Dictionary) -> String:
	for k in ["text", "same", "plain", "no", "never", "unused", "silent"]:
		if line.has(k):
			return k
	return ""


## The first line of a row whose switches are all on, in this fight, with `same` followed; {} when there is none.
static func pick(row: Dictionary, in_fight: String) -> Dictionary:
	var lines: Array = (row.get("in", {}) as Dictionary).get(in_fight, [])
	for l in lines:
		if (l.get("if", []) as Array).all(func(s): return on(str(s))):
			if l.has("same") and str(l["same"]) != in_fight:
				return pick(row, str(l["same"]))
			return l
	return {}


## This player's value of a setting (player two has his own).
static func value(o: Dictionary, id: String, slot: int):
	if SimInputData.pref_slot(slot) == 1 and o.has(id + "_p2"):
		return o[id + "_p2"]
	if o.has(id):
		return o[id]
	return UiData.option_defaults().get(id)


static func _list(v) -> Array:
	return (v as Array) if v is Array else ([] if v == null else [v])


static func _toggled(a: String, o: Dictionary, slot: int) -> bool:
	var t: Dictionary = (table().get("toggles", {}) as Dictionary).get(a, {})
	return not t.is_empty() and value(o, str(t.get("option", "")), slot) == t.get("is")


## The press as this player has it, or {} where they don't have it: a row for a setting is only for a player who has it, and a button
## whose hold is taken away leaves the rows that hold it; where a setting turns only some of the buttons into two presses, those show.
static func press_for(row: Dictionary, o: Dictionary, slot: int, line: Dictionary = {}) -> Dictionary:
	if row.has("option") and str(value(o, str(row["option"]["id"]), slot)) != str(row["option"]["is"]):
		return {}
	var press: Dictionary = row.get("press", {})
	if press.is_empty():
		return press
	if not ["hold", "release"].has(str(press.get("how", ""))):
		if not line.has("not_toggled"):
			return press
		var rest: Array = _list(press.get("action")).filter(func(a): return not ((line["not_toggled"] as Array).has(str(a)) and _toggled(str(a), o, slot)))
		if rest.is_empty():
			return {}
		var kept: Dictionary = press.duplicate()
		kept["action"] = rest if rest.size() > 1 else rest[0]
		return kept
	var no_hold: Dictionary = table().get("no_hold", {})
	var left: Array = _list(press.get("action")).filter(func(a): return not (no_hold.has(str(a)) and bool(value(o, str(no_hold[str(a)]), slot))))
	var two: Array = left.filter(func(a): return _toggled(str(a), o, slot))
	var use: Array = two if not two.is_empty() else left
	if use.is_empty():
		return {}
	var out: Dictionary = press.duplicate()
	out["action"] = use if use.size() > 1 else use[0]
	return out


static func text_for(press: Dictionary, line: Dictionary, o: Dictionary, slot: int) -> String:
	if line.has("text_toggle") and not press.is_empty() and _list(press.get("action")).all(func(a): return _toggled(str(a), o, slot)):
		return str(line["text_toggle"])
	return str(line["text"]) if line.has("text") else str(line.get("no", ""))


## The actions of a press that this layout can make, or [] to leave the row out. A layout's other name for an action (the strike on one
## key) stands in for it on the group pages; the first page has a row of its own for it, with its own words.
static func _bound(press: Dictionary, preset: String, slot: int, mirror: bool, aliases: bool) -> Array:
	for w in _list(press.get("with")):
		if not UiGlyphs.bound(preset, str(w), slot):
			return []
	var names: Dictionary = table().get("aliases", {})
	var out: Array = []
	for a0 in _list(press.get("action")):
		var a: String = str(a0)
		if a == "strike" and mirror and UiGlyphs.bound(preset, "strike_mirror", slot):
			out.append("strike_mirror")   # this player strikes with the D-pad
		elif UiGlyphs.bound(preset, a, slot):
			out.append(a)
		elif aliases:
			for k in names:
				if str(names[k]) == a and str(k) != "strike_mirror" and UiGlyphs.bound(preset, str(k), slot):
					out.append(str(k))
					break
	return out


## One row as a line of How to play, or {} to leave it out. `col` is the column it goes in.
static func _item(row: Dictionary, col: int, device: String, preset: String, slot: int, o: Dictionary, mirror: bool, style: String, aliases: bool, when: bool) -> Dictionary:
	var line: Dictionary = pick(row, fight())
	var k: String = kind(line)
	if k != "text" and k != "no":
		return {}
	if row.has("unless") and UiGlyphs.bound(preset, str(row["unless"]), slot):
		return {}
	var out := {"col": col, "table": true}
	var press: Dictionary = {}
	if row.has("controls"):
		if device == "kbd" or device == "touch":
			return {}
		if str(row["controls"][0]) == "pad:dpad" and mirror:
			return {}   # their D-pad strikes: it is not free
		var specs: Array = []
		for c in row["controls"]:
			specs.append(UiGlyphs.spec_control(str(c), device, style))
		out["actions"] = []
		out["specs"] = specs
	else:
		press = press_for(row, o, slot, line)
		if press.is_empty():
			return {}
		var acts: Array = _bound(press, preset, slot, mirror, aliases)
		if acts.is_empty():
			return {}
		out["actions"] = acts
		if press.has("with"):
			out["with"] = _list(press["with"])
	var text: String = text_for(press, line, o, slot)
	if when:
		text = _named(row, line, text)
	out["text"] = text
	return out


## A line of the later pages: the press's name first (the word the game and our pages use for it), then when it applies, unless the sentence says so.
static func _named(row: Dictionary, line: Dictionary, text: String) -> String:
	var w: String = str(row.get("when", ""))
	if w != "" and w != "reach" and not bool(row.get("says_when", false)):
		var said: String = str((table().get("when", {}) as Dictionary).get(w, ""))
		if said != "" and not text.to_lower().contains(said.to_lower()):
			text = "%s: %s" % [said, _small(text)]
	var name: String = str(line.get("short", ""))
	var low: String = text.to_lower()
	var n: String = name.to_lower()
	if name != "" and not (low.begins_with(n) or low.begins_with("a " + n) or low.begins_with("the " + n)):
		text = "%s. %s" % [name, text]
	return text


static func _small(s: String) -> String:
	return s.substr(0, 1).to_lower() + s.substr(1) if s.length() > 1 and (s.substr(1, 1) == " " or s.substr(1, 1) == s.substr(1, 1).to_lower()) else s


## The first page: the table's glance list in its own order, one line a button. Blows on the left; from the move line on, the right. Lines that say
## the same thing share a row ("Nothing yet." for every free button). While a second player can still join, the table's join line ends it.
static func _glance(page: Dictionary, device: String, preset: String, slot: int, o: Dictionary, mirror: bool, style: String, can_join: bool) -> Array:
	var cols: Array = [[], []]
	var col: int = 0
	for e in table().get("glance", []):
		if _list(e.get("action")).has("move"):
			col = 1
		var line: Dictionary = pick(e, fight())
		var k: String = kind(line)
		if k != "text" and k != "no":
			continue
		var press: Dictionary = {"action": e.get("action")}
		var acts: Array = _bound(press, preset, slot, mirror, true)
		var specs: Array = []
		for act in acts:
			specs.append_array(UiGlyphs.specs_for(str(act), device, slot, style, preset))
		if acts.is_empty():
			# A button whose action is switched off is not in the player's table, but it is still on their controller: "nothing yet" has to show it.
			specs = [] if device == "kbd" else _resting(preset, _list(e.get("action")), device, style)   # a keyboard has keys to spare: only a controller's free buttons are worth naming
			if specs.is_empty():
				continue
		if mirror and not specs.is_empty() and specs.all(func(sp): return str(sp.get("kind", "")) == "dpad"):
			continue   # their D-pad strikes: it is not free
		var text: String = text_for(press, line, o, slot)
		var same: Array = (cols[col] as Array).filter(func(it): return str(it["text"]) == text)
		if same.is_empty():
			(cols[col] as Array).append({"col": col, "table": true, "actions": acts, "specs": specs, "text": text})
		else:
			(same[0]["actions"] as Array).append_array(acts)
			(same[0]["specs"] as Array).append_array(specs)
	(cols[0] as Array).append_array(_chords(preset, slot, o, mirror))
	if can_join:
		for row in table().get("rows", []):
			if str(row.get("id", "")) == "join":
				for l in (row.get("in", {}) as Dictionary).get("menu", []):
					(cols[1] as Array).append({"col": 1, "table": true, "actions": [], "specs": [], "text": str(l.get("text", ""))})
					break
	var out: Array = []
	var heads: Array = page.get("heads", [])
	for c in range(2):
		if c < heads.size():
			out.append({"heading": str(heads[c]), "col": c, "table": true})
		for it in cols[c]:
			if it.has("specs"):   # a held-together line draws from its actions
				it["specs"] = _one_each(it["specs"], device, style)
			out.append(it)
	return out


## The marks of the controls a layout keeps for actions that are off just now (its own groups: tauntBindings, viewBindings and the rest).
static func _resting(preset: String, acts: Array, device: String, style: String) -> Array:
	if _files.get("layouts") == null:
		_files["layouts"] = UiData._read("res://data/input/layouts.json")
	var out: Array = []
	for p in _files["layouts"].get("presets", []):
		if str(p.get("id", "")) != preset:
			continue
		var found: Dictionary = {}
		for k in p:
			if not str(k).to_lower().ends_with("bindings") or not (p[k] is Array):
				continue
			for b in p[k]:
				var a: String = str(b.get("action", ""))
				var cs: Array = b.get("controls", [b.get("control", "")])
				if acts.has(a) and not found.has(a) and cs.size() == 1 and str(b.get("layer", "")) == "":
					found[a] = UiGlyphs.spec_control(str(cs[0]), device, style)
		for a in acts:
			if found.has(str(a)):
				out.append(found[str(a)])
	return out


## The first page's held-together presses, one line each, in the table's own names: a blow or a strike with the energy button, a blow on the move.
static func _chords(preset: String, slot: int, o: Dictionary, mirror: bool) -> Array:
	var blows: Array = ["light", "heavy", "signature", "context"]
	var by_blow: Dictionary = {}
	var beams: Array = []
	var flying: String = ""
	var how_words: Dictionary = (table().get("say", {}) as Dictionary).get("how", {})
	for row in table().get("rows", []):
		var press: Dictionary = row.get("press", {})
		if press.is_empty() or str(row.get("page", "")) == "off":
			continue
		var held: Array = _list(press.get("with"))
		if held != ["mode"] and held != ["dodge"]:
			continue
		var line: Dictionary = pick(row, fight())
		if kind(line) != "text":
			continue
		var acts: Array = _list(press.get("action"))
		var name: String = str(line.get("short", ""))
		if held == ["dodge"]:
			if str(row.get("group", "")) == "blows" and acts.has("light"):
				flying = name
		elif str(row.get("group", "")) == "energy" and str(row.get("when", "")) == "":
			if acts.size() == 1 and blows.has(str(acts[0])):
				by_blow[str(acts[0])] = name
			elif acts == ["strike"]:
				var how: String = str(how_words.get(str(press.get("how", "")), "")).replace("{stick}", "")
				beams.append("%s: %s" % [how.substr(0, 1).to_upper() + how.substr(1), name.to_lower()])
	var out: Array = []
	var acts_on: Array = []
	var names: Array = []
	for act in blows:
		if by_blow.has(act) and not _bound({"action": act, "with": ["mode"]}, preset, slot, mirror, true).is_empty():
			acts_on.append(act)
			names.append(str(by_blow[act]) if names.is_empty() else str(by_blow[act]).to_lower())
	if not acts_on.is_empty():
		out.append({"col": 0, "table": true, "actions": acts_on, "with": ["mode"], "text": ", ".join(names) + "."})
	var strike: Array = _bound({"action": "strike", "with": ["mode"]}, preset, slot, mirror, true)
	if not beams.is_empty() and not strike.is_empty():
		out.append({"col": 0, "table": true, "actions": strike, "with": ["mode"], "text": ". ".join(beams) + "."})
	var on_move: Array = _bound({"action": ["light", "heavy", "signature"], "with": ["dodge"]}, preset, slot, mirror, false)
	if flying != "" and not on_move.is_empty():
		out.append({"col": 0, "table": true, "actions": on_move, "with": ["dodge"], "text": flying + "."})
	return out


## A shared row's marks: each once, and the D-pad as one cross when more than one of its ways is named.
static func _one_each(specs: Array, device: String, style: String) -> Array:
	var ways: Dictionary = {}
	for sp in specs:
		if str(sp.get("kind", "")) == "dpad":
			ways[str(sp.get("dir", ""))] = true
	var out: Array = []
	var seen: Dictionary = {}
	for sp in specs:
		var one: Dictionary = sp
		if str(one.get("kind", "")) == "dpad" and ways.size() > 1:
			one = UiGlyphs.spec_control("pad:dpad", device, style)
		if not seen.has(str(one)):
			seen[str(one)] = true
			out.append(one)
	return out


## The lines of a page of How to play that the table prints: the first page's glance lines, or the page's groups.
static func items(page: Dictionary, device: String, preset: String, slot: int, o: Dictionary, mirror: bool, style: String, can_join: bool = false) -> Array:
	var out: Array = []
	if str(page.get("table", "")) == "glance":
		return _glance(page, device, preset, slot, o, mirror, style, can_join)
	var columns: Array = page.get("columns", [])
	for c in range(columns.size()):
		var list: Array = []
		for group in columns[c]:
			var found: Array = []
			for row in table().get("rows", []):
				if str(row.get("group", "")) != str(group) or str(row.get("page", "")) == "off" or not row.has("press"):
					continue
				var it: Dictionary = _item(row, c, device, preset, slot, o, mirror, style, true, true)
				if not it.is_empty():
					found.append(it)
			if not found.is_empty():
				list.append({"heading": group_title(str(group)), "col": c, "table": true})
				list.append_array(found)
		if columns.size() == 1:
			# One column alone takes both, split where half its words are.
			var total: int = 0
			for it in list:
				total += 24 + str(it.get("text", "")).length()
			var seen: int = 0
			var second: int = -1
			for i in range(list.size()):
				list[i]["col"] = 0 if seen * 2 < total else 1
				if list[i]["col"] == 1 and second < 0:
					second = i
				seen += 24 + str(list[i].get("text", "")).length()
			if second >= 0 and not list[second].has("heading"):
				list.insert(second, {"heading": " ", "col": 1, "table": true})
		var part: int = int(page.get("part", 0))
		if part > 0:   # a group cut into two pages: one half of its words each, under the group's own heading
			list = list.filter(func(it): return int((it as Dictionary).get("col", 0)) == part - 1)
			for it in list:
				it["col"] = 0
			if part == 2 and not list.is_empty():
				if not (list[0] as Dictionary).has("heading"):
					list.push_front({"col": 0, "table": true})
				list[0]["heading"] = group_title(str(columns[0][0]))
		out.append_array(list)
	return out


static func group_title(id: String) -> String:
	for g in table().get("groups", []):
		if str(g.get("id", "")) == id:
			return str(g.get("title", id))
	return id


## Whether a page's groups print anything in this fight and these switches.
static func _any(groups: Array) -> bool:
	for row in table().get("rows", []):
		if groups.has(str(row.get("group", ""))) and str(row.get("page", "")) != "off" and row.has("press"):
			var k: String = kind(pick(row, fight()))
			if k == "text" or k == "no":
				return true
	return false


## The first page of every button, made from How to play's Controls page. It keeps that page's id and its own lines for touch.
static func first_page(controls: Dictionary) -> Dictionary:
	var first: Dictionary = controls.duplicate()
	first["table"] = "glance"
	first["title"] = "%s, %s" % [UiData.t("prompt.pad_page_glance"), _fight_named()]
	first["heads"] = [UiData.t("prompt.pad_page_blows"), UiData.t("prompt.pad_page_moving")]
	return first


static func _fight_named() -> String:
	return UiData.t("prompt.pad_page_horde" if fight() == "horde" else "prompt.pad_page_duel")


## How to play's pages, with the Controls page turned into that list.
static func pages(base: Array) -> Array:
	return base.map(func(pg): return first_page(pg) if str((pg as Dictionary).get("id", "")) == "controls" else pg)


## The pages the pause menu's Buttons entry (and Back) opens: the list, then every press by group, only what is on in this build.
static func own_pages(base: Array) -> Array:
	var out: Array = []
	for pg in base:
		if str((pg as Dictionary).get("id", "")) != "controls":
			continue
		out.append(first_page(pg))
		var n: int = 0
		var crowd: float = UiText.size_mult * maxf(1.0, 720.0 / maxf(window_h, 1.0))
		for columns in (PRESS_PAGES_LARGEST if crowd >= 1.4 else (PRESS_PAGES_LARGE if crowd >= 1.2 else PRESS_PAGES)):
			n += 1
			var groups: Array = []
			for c in columns:
				groups.append_array(c)
			if _any(groups):
				var made: Dictionary = {"id": "press%d" % n, "table": "groups", "columns": columns, "groups": groups, "title": "%s, %s" % [UiData.t("prompt.pad_page_every"), _fight_named()], "device_label": (pg as Dictionary).get("device_label", {}), "items": []}
				if crowd >= 1.4 and groups == ["blows"]:   # the longest group is taller than a 720p screen at the largest text: two pages, each one column the whole width
					made.merge({"part": 1, "cols": 1}, true)
					out.append(made)
					n += 1
					made = made.duplicate()
					made.merge({"id": "press%d" % n, "part": 2}, true)
				out.append(made)
	return out
