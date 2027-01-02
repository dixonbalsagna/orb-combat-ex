class_name UiKeyWords
## The keyboard versions of the lines that name controller buttons (Game Design, docs/design/keyboard-wording.md, with its "UI's five gaps"; the shared keyboard's rules are Controls'): templates with action
## tokens ({mode}, {strike}, ...) filled from the player's own layout as it is played, so a remap, the swapped layout and the shared keyboard print the right keys. The words are in
## ui/data/terms.json (prompt.*). Pad and touch wording is untouched. Reads only.

const ACTIONS: Array = ["mode", "guard", "dodge", "power", "signature", "light", "heavy", "context", "brace_key", "strike_key", "target_auto"]
const SPECIALS: Array = ["special1", "special2", "special3"]   # the power layer


## Whether a fighter's words are the keyboard's: no pad and no touch has sent input for it (the rule the beam teaching line is picked by).
static func is_keys(device: String) -> bool:
	return device == "" or device == "kbd"


## `layout` if it is a keyboard layout, else the one-player keyboard (a preview's scheme, a pad preset left from before the player took the keyboard).
static func keyboard_layout(layout: String, slot: int = 0) -> String:
	return layout if str(UiRemapModel.preset(layout, slot).get("device", "")) == "kb" else "kb-solo"


static func is_shared(layout: String) -> bool:
	return layout.begins_with("kb-shared")


## A template (a terms.json path) filled with a layout's keys.
static func fill(path: String, layout: String, slot: int = 0) -> String:
	var tk: Dictionary = tokens(layout, slot)
	if is_shared(keyboard_layout(layout, slot)):
		if path == "prompt.teach_fire_back_keys":
			tk["strike"] = UiData.fmt("prompt.keys_toward", {"key": str(tk["strike_key"])})   # "E + B toward them: fire back", the short form
		elif path == "prompt.keys_howto_beam":
			path = "prompt.keys_howto_beam_shared"   # one strike key: held toward them, and let go of it to fire
		elif path == "prompt.howto_pile_beam_keys":
			path = "prompt.howto_pile_beam_keys_shared"   # one strike key: the same short form as the Controls page's, with the partner
		elif path == "prompt.teach_beam_keys":
			path = "prompt.teach_beam_keys_shared"   # names the key to let go of: letting go of the movement key moves the aim instead
	return UiData.fmt(path, tk)


## The words for each token on a layout, for a player slot.
static func tokens(layout: String, slot: int = 0) -> Dictionary:
	var p: Dictionary = UiRemapModel.preset(keyboard_layout(layout, slot), SimInputData.pref_slot(slot))
	var out := {}
	for a in ACTIONS:
		out[a] = _joined(_codes(p, a, ""), " + ")
	for a in SPECIALS:
		out[a] = _joined(_codes(p, a, "power"), " + ")
	var move: Array = _codes(p, "move", "")
	out["move"] = UiData.t("prompt.keys_arrows") if _arrows(move) else _joined(move, " ")
	var strike: Array = _codes(p, "strike", "")
	if strike.size() == 4:   # four direction keys strike
		out["strike"] = UiData.t("prompt.keys_an_arrow") if _arrows(strike) else UiData.fmt("prompt.keys_one_of", {"keys": _joined(strike, " ")})
		out["strike_keys"] = UiData.t("prompt.keys_arrow_keys") if _arrows(strike) else _joined(strike, " ")
	else:   # one strike key: it fires where the held movement key points, so the line names the two that can point at them
		var side: Array = [move[1], move[3]] if move.size() == 4 else ["", ""]   # the move binding lists up, left, down, right
		out["strike"] = UiData.fmt("prompt.keys_with_direction", {"key": str(out["strike_key"]), "left": _joined([side[0]], ""), "right": _joined([side[1]], "")})
		out["strike_keys"] = UiData.t("prompt.keys_strike_key")
	var release: Array = _codes(p, "context", "")   # on "Attack keys" the action key lets go of a struggle push
	out["release"] = _joined(release, " + ")
	if release.size() == 1 and (str(release[0]) == "Comma" or str(release[0]) == "Period"):
		out["release"] = UiData.fmt("prompt.keys_the", {"key": str(out["release"])})   # "the comma lets go"
	return out


## The key codes of an action's binding on a layer ("" the base layer): a single key before a chord, as the glyphs are picked.
static func _codes(p: Dictionary, action: String, layer: String) -> Array:
	var best: Array = []
	for b in p.get("bindings", []):
		if str(b.get("action", "")) != action or str(b.get("layer", "")) != layer or str(b.get("gesture", "")) != "":
			continue
		var cs: Array = []
		for c in b.get("controls", []):
			cs.append(str(c).get_slice(":", 1))
		if cs.size() == 1:
			return cs
		if best.is_empty():
			best = cs
	return best


static func _arrows(codes: Array) -> bool:
	return codes.size() == 4 and codes.all(func(c): return str(c).begins_with("Arrow"))


## The keys' names, joined. A full stop and a comma are written as words: the mark alone reads as punctuation in a sentence.
static func _joined(codes: Array, sep: String) -> String:
	var out := PackedStringArray()
	for c in codes:
		var label: String = UiGlyphs.key_label(str(c))
		if label == ".":
			label = UiData.t("prompt.keys_full_stop")
		elif label == ",":
			label = UiData.t("prompt.keys_comma")
		out.append(label)
	return sep.join(out)


## The Settings help of a row that names buttons, in keys; "" for a row that has no keyboard version. Player two's rows (`_p2`) name player two's own keys.
static func setting_help(key: String, layout: String, slot: int) -> String:
	var two: String = "_p2" if key.ends_with("_p2") else ""
	match key.trim_suffix("_p2"):
		"struggle_push":
			return fill(("prompt.keys_help_struggle_shared" if is_shared(layout) else "prompt.keys_help_struggle") + two, layout, slot)
		"brace_style":
			return fill("prompt.keys_help_brace" + two, layout, slot)
		"auto_target":
			return fill("prompt.keys_help_auto_target" + two, layout, slot)
	return ""


## A Settings choice's name on a keyboard, where the controller's names a stick, a button or a flick; "" for any other choice.
static func choice_word(key: String, value: String, layout: String, slot: int) -> String:
	match key.trim_suffix("_p2"):
		"struggle_push":
			if value == "stick":
				return str(tokens(layout, slot)["strike_keys"])   # there is no right stick: the keys that strike
			if value == "face":
				return UiData.t("prompt.keys_attack_keys")
		"brace_style":
			if value == "flick":
				return UiData.t("prompt.keys_choice_tap")
			if value == "press":
				return UiData.t("prompt.keys_choice_key_only")
	return ""


## The Remap screen's help for a stance button or Power on a keyboard layout; "" when the line names no button.
## `from_stance`: the screen is showing the stance's own help (ui/data/stances.json), not the action's (settings.json).
static func remap_help(action: String, toggle: bool, from_stance: bool, layout: String, slot: int) -> String:
	var stem: String = ""
	match action:
		"guard":
			stem = "defensive" if from_stance else ""
		"dodge":
			stem = "manoeuvre" if from_stance else ""
		"power":
			stem = "charging" if from_stance else "power"
	if stem == "":
		return ""
	return fill("prompt.keys_remap_%s%s" % [stem, "_toggle" if toggle else ""], layout, slot)
