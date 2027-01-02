extends "res://ui/tools/two_pads_card_check.gd"
## View + RB on a pad saves a report, in every order and in a fight, as F9 does (Orb, 1 January 2027: on the new-planets copy
## View + RB saved nothing and F9 did). Every press is a real pad or key event through main and the HUD; the host's save hook is
## replaced by a counter. Every row wants exactly one report and exactly one notice. A pause or match-over card also keeps the
## match by itself (reason "pause" or "over"): that file is counted apart, and is not a report. A Pile-On from the menu, entrance on.
##   bash tools/godot-run.sh --path . --script res://sim/input/test/pad_report_check.gd

var saves: Array = []    # the reports: View + RB, F9
var keeps: Array = []    # what the cards keep by themselves
var notes: Dictionary = {}   # when each notice was born -> [says saved, its words]


func _go() -> void:
	printerr("pad_report_check: starting")
	UiPrefs.path = "user://ui_prefs_pad_report.json"
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	for i in range(3):
		await process_frame
	root.size = Vector2i(1280, 800)
	var p: PC = await _boot("pile_on", null)
	pcs = [p]
	var m = p.main
	p.hud._pads_test = 1
	if p.hud.is_howto_open():
		await _press(p, PAD_A, JOY_BUTTON_B)
	if not p.hud.is_start_menu_open():
		p.hud.show_start_menu(false)
	await _frames(5)
	var went: bool = await _menuChoose(p, PAD_A, "horde")
	if not went:
		went = await _menuChoose(p, PAD_A, "solo")
	went = await _menuChoose(p, PAD_A, "start") and went
	await _frames(3000, func() -> bool: return not p.hud.is_start_menu_open() and int(m.host.S.tick) > 30)
	ok(went and not p.hud.is_start_menu_open(), "the match starts from the menu (horde %s, report_this %s, pad_help %s)" % [str(m.host.S.hordeOn), str(UiData.feature("report_this")), str(UiData.feature("pad_help"))])
	p.hud.lan_report_fn = func(_tags: String, _note: String, reason: String = "report") -> String:
		if reason != "report":
			keeps.append(reason)
			return "kept-%d.json" % keeps.size()
		saves.append(int(m.host.S.tick))
		return "report-%d.json" % saves.size()
	process_frame.connect(func() -> void:
		if p.hud._rn_text != "":
			notes[p.hud._rn_born] = [p.hud._rn_ok, p.hud._rn_text])
	await _frames(600)

	# As the runner deals it (no pad listed at Start, so player one has the keyboard): the pad has pressed nothing in this match.
	await _case(p, PAD_A, "first pad press of the match is View + RB, pad not listed at Start", ["+back", "+rb", "-rb", "-back"])
	# As Orb's PC deals it: the listed pad is player one's from Start.
	m.host.hub.slot_device[0] = "pad"
	m.host.hub.slot_pad[0] = PAD_A
	m.host.hub.claimed[0] = true
	await _case(p, PAD_A, "View then RB", ["+back", "+rb", "-rb", "-back"])
	await _case(p, PAD_A, "RB then View", ["+rb", "+back", "-back", "-rb"])
	await _case(p, PAD_A, "RB then View, RB let go first", ["+rb", "+back", "-rb", "-back"])
	await _case(p, PAD_A, "View then RB, View let go first", ["+back", "+rb", "-back", "-rb"])
	await _case(p, PAD_A, "both on one frame", ["!both", "-rb", "-back"])
	await _case(p, PAD_A, "RB held 2 s in the fight, then View", ["+rb", "wait", "+back", "-back", "-rb"])
	await _case(p, PAD_A, "RT and the stick held, then View + RB", ["+rt", "+stick", "+back", "+rb", "-rb", "-back", "-stick", "-rt"])
	await _case(p, PAD_A, "View alone first (its page), then View + RB", ["+back", "-back", "wait", "+back", "+rb", "-rb", "-back"])
	if p.hud._pm_open:
		await _press(p, PAD_A, JOY_BUTTON_B)
		await _frames(30)
	await _case(p, PAD_A, "paused with Start, then View + RB", ["+start", "-start", "wait", "+back", "+rb", "-rb", "-back"])
	if p.hud._pm_open:
		await _press(p, PAD_A, JOY_BUTTON_START)
		await _frames(30)
	await _case(p, PAD_B, "a second pad that has pressed nothing", ["+back", "+rb", "-rb", "-back"])
	SimDamage.ko(m.host.S, m.host.S.fighters[0], m.host.S.fighters[1])
	await _frames(600)
	await _case(p, PAD_A, "after player one is knocked out (the end of it, card or not)", ["+back", "+rb", "-rb", "-back"])
	var before: int = saves.size()
	await _frames(90)
	var last_note: float = p.hud._rn_born
	notes.clear()
	for down in [true, false]:
		var k := InputEventKey.new()
		k.keycode = KEY_F9
		k.physical_keycode = KEY_F9
		k.pressed = down
		Input.parse_input_event(k)
		await _frames(3)
	_one("F9 (the control: the hook and the counters work)", before, last_note, "")
	print("pad_report_check: %d checks, %d failed" % [checks, fails])
	quit(0 if fails == 0 else 1)


func _state(p: PC, dev: int) -> String:
	var h = p.main.host.hub
	var slot: int = int(p.hud.pad_slot_fn.call(dev))
	var model = p.hud.hub.model(slot) if slot >= 0 else null
	return "pad_slot %d, model %s, paused card %s, slots %s pads %s claimed %s" % [slot, "none" if model == null else ("computer" if model.ai else "person"), str(p.hud._pm_open), str(h.slot_device), str(h.slot_pad), str(h.claimed)]


func _case(p: PC, dev: int, what: String, steps: Array) -> void:
	await _frames(90)   # past the HUD's one-a-second gap
	var before: int = saves.size()
	var kept: int = keeps.size()
	var last_note: float = p.hud._rn_born
	notes.clear()
	var at_start: String = _state(p, dev)
	var stick_dev: int = dev
	for s in steps:
		var step: String = s
		if step == "wait":
			await _frames(120)
			continue
		if step == "!both":
			_button(p, dev, JOY_BUTTON_BACK, true)
			_button(p, dev, JOY_BUTTON_RIGHT_SHOULDER, true)
		elif step.ends_with("rt"):
			var e := InputEventJoypadMotion.new()
			e.device = dev
			e.axis = JOY_AXIS_TRIGGER_RIGHT
			e.axis_value = 1.0 if step.begins_with("+") else 0.0
			_send(p, e)
		elif step.ends_with("stick"):
			_stick(p, stick_dev, 1.0 if step.begins_with("+") else 0.0)
		else:
			var b: int = {"back": JOY_BUTTON_BACK, "rb": JOY_BUTTON_RIGHT_SHOULDER, "start": JOY_BUTTON_START}[step.substr(1)]
			_button(p, dev, b, step.begins_with("+"))
		await _frames(4)
	await _frames(10)
	_one(what, before, last_note, "cards kept %d, before: %s, after: %s" % [keeps.size() - kept, at_start, _state(p, dev)])


## Exactly one report and exactly one notice since `before` and `last_note`, and the notice names that report.
func _one(what: String, before: int, last_note: float, extra: String) -> void:
	var fresh: Array = notes.keys().filter(func(k) -> bool: return k != last_note)
	var good: bool = saves.size() == before + 1 and fresh.size() == 1
	if good:
		good = bool(notes[fresh[0]][0]) and String(notes[fresh[0]][1]).contains("report-%d.json" % saves.size())
	var words: Array = fresh.map(func(k) -> String: return String(notes[k][1]))
	ok(good, "%s: reports %d, notices %d %s (%s)" % [what, saves.size() - before, fresh.size(), str(words), extra])
