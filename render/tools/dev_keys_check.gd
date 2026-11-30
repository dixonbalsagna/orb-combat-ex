extends SceneTree
## Accessibility's G20 checklist rows C15 and M3: render/core/main.gd's developer keys. Each key is sent through the game's own main._unhandled_input as
## the window sends it, in three states: (1) dev_keys off: every developer key changes nothing; (2) dev_keys on, Reduce flashing off: every key does what
## it did before (its own switch flips; N starts a new match; T and Y hand a fighter to or from the computer); (3) dev_keys on, Reduce flashing on: the
## keys that change what flashes or cut the picture (F2, F6 to F10 and their forms, the Alt flash keys) change nothing, and F3, F4, F11, T, Y and N work.
## Headless; reads and presses only. Exit 0 when every row holds, 1 otherwise.
## Usage: godot --headless --path . --script res://render/tools/dev_keys_check.gd

var main: Node
var fails: int = 0
var rows: int = 0
var flash_key: int = KEY_NONE   # the first Alt flash key whose flash isn't an info flash


func _initialize() -> void:
	var vpn := SubViewport.new()
	vpn.size = Vector2i(960, 540)
	root.add_child(vpn)
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	vpn.add_child(main)
	_run.call_deferred()


func _settle() -> void:
	var k: int = 0
	while (main.host.loading() or not main._build_queue.is_empty()) and k < 20000:
		main.frame(1.0 / 60.0)
		k += 1
	k = 0
	while main.host.intro_running() and k < 4000:
		main.frame(1.0 / 60.0)
		k += 1


func _press(key: int, shift: bool = false, ctrl: bool = false, alt: bool = false) -> void:
	var e := InputEventKey.new()
	e.keycode = key
	e.physical_keycode = key
	e.shift_pressed = shift
	e.ctrl_pressed = ctrl
	e.alt_pressed = alt
	e.pressed = true
	main._unhandled_input(e)
	var u: InputEventKey = e.duplicate()
	u.pressed = false
	main._unhandled_input(u)
	main.frame(1.0 / 60.0)


func _state() -> Dictionary:
	var h = main.host
	return {
		"show_perf": main.hud.show_perf,
		"legacy_hud": main.legacy_hud,
		"show_feed": bool(main.ui_hud.opts.get("show_feed", false)),
		"cracks": h.vfx.cracks_enabled,
		"destruction": h.vfx.destruction_enabled,
		"embers": h.vfx.embers_enabled,
		"split": main.split_view.is_attached() if main.split_view != null else false,
		"occlusion": main.occlusion,
		"pitch": main.cam_pitch,
		"split_solo": bool(main.ui_hud.opts.get("split_solo", true)),
		"reduced_motion": bool(main.ui_hud.opts.get("reduced_motion", false)),
		"press_styles": RenderAnim.press_styles,
		"flashes_on": main.flashes_on,
		"flash_legacy": main.flash_legacy,
		"family": str(main.flash_family),
		"flash": String(main.fighter_views[0].flash_view.cur) if main.fighter_views.size() > 0 else "",
		"ai0": h.S.fighters[0].ai != null,
		"ai1": h.S.fighters[1].ai != null,
		"match": h.seed,   # the match's seed: N starts one with a fresh seed
	}


## The developer keys: [label, key, shift, ctrl, alt, the state it flips, whether it changes what flashes].
func _keys() -> Array:
	var ks: Array = [
		["F2", KEY_F2, false, false, false, "legacy_hud", true],
		["F3", KEY_F3, false, false, false, "show_perf", false],
		["F4", KEY_F4, false, false, false, "show_feed", false],
		["F6", KEY_F6, false, false, false, "cracks", true],
		["Shift+F6", KEY_F6, true, false, false, "destruction", true],
		["Ctrl+F6", KEY_F6, false, true, false, "embers", true],
		["Ctrl+F9", KEY_F9, false, true, false, "occlusion", true],
		["Alt+F9", KEY_F9, false, false, true, "pitch", true],
		["F10", KEY_F10, false, false, false, "split_solo", true],
		["F11", KEY_F11, false, false, false, "reduced_motion", false],
		["Shift+F7", KEY_F7, true, false, false, "press_styles", true],
		["F8", KEY_F8, false, false, false, "flash_legacy", true],
		["Alt+F", KEY_F, false, false, true, "family", true],
		["T", KEY_T, false, false, false, "ai1", false],
		["Y", KEY_Y, false, false, false, "ai0", false],
		["F7", KEY_F7, false, false, false, "flashes_on", true],
	]
	if main.split_view != null:
		ks.insert(6, ["F9", KEY_F9, false, false, false, "split", true])
	if flash_key != KEY_NONE:
		ks.insert(0, ["Alt+flash", flash_key, false, false, true, "flash", true])
	return ks


func _row(phase: String, label: String, ok: bool, what: String) -> void:
	rows += 1
	if not ok:
		fails += 1
	print("%-28s %-10s %-44s %s" % [phase, label, what, "ok" if ok else "FAIL"])


## One phase: every key, the state before and after. `want_change` decides per key whether its own state must flip (and nothing else) or nothing at all.
func _phase(phase: String, dev: bool, reduced: bool) -> void:
	main.dev_keys = dev
	main.ui_hud.opts["reduce_flashing"] = reduced
	for k in _keys():
		var label: String = k[0]
		var field: String = k[5]
		var should: bool = dev and not (reduced and bool(k[6]))
		main.fighter_views[0].flash_view.cur = ""
		var before: Dictionary = _state()
		_press(k[1], k[2], k[3], k[4])
		var after: Dictionary = _state()
		var moved: Array = []
		for f in before:
			if before[f] != after[f]:
				moved.append(f)
		if should:
			_row(phase, label, moved.has(field) and moved.size() == 1, "flips %s (changed: %s)" % [field, ", ".join(PackedStringArray(moved))])
			if field != "flash" and field != "family":
				_press(k[1], k[2], k[3], k[4])   # back as it was, for the next row
				if field == "pitch" or field == "occlusion":
					while main.cam_pitch != before["pitch"] or main.occlusion != before["occlusion"]:
						_press(k[1], k[2], k[3], k[4])
		else:
			_row(phase, label, moved.is_empty(), "nothing changes (changed: %s)" % ", ".join(PackedStringArray(moved)))
	# N: a new match when it should start one, nothing otherwise
	var should_n: bool = dev
	var m0: int = main.host.seed
	_press(KEY_N)
	_settle()
	var started_new: bool = main.host.seed != m0
	_row(phase, "N", started_new == should_n, "a new match" if should_n else "no new match")
	if started_new:
		main.take_over()
		_settle()


func _run() -> void:
	await process_frame
	main.started = true
	main.start_match(11, {"p1": false, "p2": true})
	_settle()
	main.take_over()   # the first key hands P1 to the player: done here, so no row reads it
	_settle()
	var ids: Array = FlashSet.ids()
	for i in range(mini(ids.size(), main.FLASH_KEYS.size())):
		if String(FlashSet.flash(ids[i]).get("class", "")) != "info":
			flash_key = main.FLASH_KEYS[i]
			break
	print("developer keys check (G20 C15, M3); split view %s; Alt flash key %s" % ["yes" if main.split_view != null else "none", OS.get_keycode_string(flash_key)])
	_phase("off", false, false)
	_phase("on, Reduce flashing off", true, false)
	_phase("on, Reduce flashing on", true, true)
	print("%d rows, %d failed" % [rows, fails])
	quit(0 if fails == 0 and rows > 0 else 1)
