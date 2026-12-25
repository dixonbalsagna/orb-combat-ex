extends SceneTree
## Accessibility's G20 checklist rows C15 and M3: render/core/main.gd's developer keys. Each key is sent through the game's own main._unhandled_input as
## the window sends it, in three states: (1) dev_keys off: every developer key changes nothing; (2) dev_keys on, Reduce flashing off: every key does what
## it did before (its own switch flips; N starts a new match; T and Y hand a fighter to or from the computer); (3) dev_keys on, Reduce flashing on: the
## keys that change what flashes or cut the picture (F2, F6 to F10 and their forms, the Alt flash keys) change nothing, and F3, F4, F11, T, Y and N work.
## Orb's five dials (F5, F12, Ctrl+F12, and Camera's height tilt Ctrl+F5 and Ctrl+F4; render/core/dev_dials.gd) have their own rows at the end: off, they change nothing; on, each steps through its three and back, writes what its step says, names itself in the report's Settings line when off its start, and the arrival dial puts itself back in a network match.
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
		if field == "cracks" and main.host.vfx.ground_cracks:
			should = false   # the ground draws its own cracks (Rendering's ground_cracks): VfxHub keeps its own off, F6 included (vfx_hub.gd cracks_enabled)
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
	main.start_match(11, {"p1": false, "p2": true}, _duel(11))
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
	_dials_rows()
	print("%d rows, %d failed" % [rows, fails])
	quit(0 if fails == 0 and rows > 0 else 1)


## The dials (Tools, 2026-12-14): nothing with the developer keys off; with them on, under Reduce flashing off and on, the steps, the numbers each writes, the report's Settings line, the network match.
func _dials_rows() -> void:
	var D = main.dials
	var r: Dictionary = SimHorde.data().respawn
	var file_ticks = r.ticks
	var file_mul = r.speedMul
	var rig = main.split_rig
	main.host.lan = null
	main.ui_hud.opts["reduce_flashing"] = false
	# off: three keys, nothing read, nothing written
	main.dev_keys = false
	_press(KEY_F5)
	_press(KEY_F12)
	_press(KEY_F12, false, true)
	_press(KEY_F5, false, true)
	_press(KEY_F4, false, true)
	_press(KEY_F3, false, true)
	_row("dials, keys off", "F5 F12 Ctrl+F12 Ctrl+F5 Ctrl+F4 Ctrl+F3", D.step.is_empty() and r.ticks == file_ticks and r.speedMul == file_mul and UiFeedback.extra_settings.is_empty(), "nothing read, nothing written")
	main.dev_keys = true
	for reduced in [false, true]:
		var ph: String = "dials, keys on, Reduce flashing " + ("on" if reduced else "off")
		main.ui_hud.opts["reduce_flashing"] = reduced
		D.reset(main)
		# F5: arrival, three steps from the start step 2: Shift, none, up, up
		var start: int = D.start_of("arrival")
		_press(KEY_F5, true)
		var s1: int = int(D.step.arrival)
		var w1 := [r.ticks, r.speedMul]
		_press(KEY_F5, true)
		var s2: int = int(D.step.arrival)
		var w2 := [r.ticks, r.speedMul]
		_press(KEY_F5, false)
		_press(KEY_F5, false)
		var s3: int = int(D.step.arrival)
		var w3 := [r.ticks, r.speedMul]
		_row(ph, "F5", s1 == 1 and s2 == 3 and s3 == start and w1[0] == 2 and w1[1] == 3.2 and w2[0] == 45 and w2[1] == 1.0 and w3[0] == file_ticks and w3[1] == file_mul, "Shift: step 1 then 3 (as 13 December, slower), up twice: back to the file's own (%s, %s)" % [str(w1), str(w2)])
		D.reset(main)
		# The camera dials (F12, Ctrl+F12, Ctrl+F5, Ctrl+F4): the step walks from its own start and the rig's variable, when the rig has one, follows
		for k in [["F12", KEY_F12, false, "top_speed", "pile_top_speed", [0.0, 1.5, 1.0]], ["Ctrl+F12", KEY_F12, true, "lunge", "lunge_gentle", [0, 1, 2]], ["Ctrl+F5", KEY_F5, true, "horizon", "ht_horizon", [0.80, 0.75, 0.85]], ["Ctrl+F4", KEY_F4, true, "cap", "ht_cap", [22.5, 30.0, 15.0]]]:
			var seen: Array = []
			var s0: int = D.start_of(k[3])
			var want: Array = [s0 % 3 + 1, (s0 + 1) % 3 + 1, s0]
			for i in range(3):
				_press(k[1], false, k[2])
				seen.append(int(D.step[k[3]]))
			var back: bool = int(D.step[k[3]]) == s0 and seen == want
			var has_var: bool = String(k[4]) in rig
			var val_ok: bool = true
			if has_var:
				_press(k[1], false, k[2])   # the next step after the start
				val_ok = rig.get(k[4]) == k[5][int(want[0]) - 1]
				_press(k[1], false, k[2])
				_press(k[1], false, k[2])
			_row(ph, k[0], back and val_ok, "steps %s and back to the start; the rig %s (%s)" % [str(seen), "follows" if has_var else "has no such variable yet: the note says so", k[4]])
		_row(ph, "note", D.note_left > 0.0 and D.note_text != "", "a note for the screen: " + D.note_text)
		# Ctrl+F3, the speed effects (VFX): from step 2 (the copies and tracers) up to the full pick, round to off, and back; the hub follows and the replay stays exact
		D.reset(main)
		var hub = main.host.vfx
		var sp_exact: bool = main.host.recorder.exact      # whatever the earlier rows left it: the speed dial must not change it
		var sp_seen: Array = []
		var sp_lv: Array = []
		for i in range(3):
			_press(KEY_F3, false, true)
			main.frame(1.0 / 60.0)
			sp_seen.append(int(D.step.speed))
			sp_lv.append(hub.dash.level())
		_row(ph, "Ctrl+F3", sp_seen == [3, 1, 2] and sp_lv == [2, 0, 1] and main.host.recorder.exact == sp_exact and not D.moved("speed"), "steps %s, the hub's level %s, the replay's exactness untouched, back at the start" % [str(sp_seen), str(sp_lv)])
		# the report's Settings line
		D.reset(main)
		main.frame(1.0 / 60.0)
		var plain: String = UiFeedback.settings_line(UiData.option_defaults())
		_press(KEY_F5, true)
		var moved_line: String = UiFeedback.settings_line(UiData.option_defaults())
		D.reset(main)
		main.frame(1.0 / 60.0)
		_row(ph, "Settings", plain == "defaults" and moved_line == "dial_arrival=1" and UiFeedback.settings_line(UiData.option_defaults()) == "defaults", "'%s' at the start, '%s' with the arrival moved, and back" % [plain, moved_line])
	# the replay: off its start step, the report is still written, its replay flagged not exact (F9 must give the player a file)
	main.dev_keys = true
	D.reset(main)
	main.host.recorder.armed = true
	_press(KEY_F5, true)
	_row("dials", "replay", main.host.recorder.armed and not main.host.recorder.exact, "the arrival moved: the match is still recorded and its replay is flagged not exact")
	# F9's file: written, with the Settings line and the replay flagged (the player must get a file, and it must say where the dials were)
	MatchRecorder.test_dir = "user://dev_keys_check_reports"
	for _i in range(90):
		main.frame(1.0 / 60.0)
	var rf: String = main._record_report("", "", "report")
	MatchRecorder.flush()   # the file is written by a worker thread
	var rdoc: Dictionary = {}
	if rf != "":
		var rj = JSON.parse_string(FileAccess.get_file_as_string(MatchRecorder.test_dir + "/" + rf))
		rdoc = rj if rj is Dictionary else {}
		DirAccess.remove_absolute(MatchRecorder.test_dir + "/" + rf)
	MatchRecorder.test_dir = ""
	_row("dials", "report file", rf != "" and str(rdoc.get("settings", "")).contains("dial_arrival=1") and rdoc.get("replayExact", true) == false, "F9 with the arrival moved writes a file ('%s'), its Settings line says '%s', replayExact false" % [rf, str(rdoc.get("settings", ""))])
	main.host.recorder.arm(1, {}, {})
	_row("dials", "replay new", main.host.recorder.exact, "a new match starts exact again")
	# a network match: the key does nothing and the numbers go back at once
	var stub := GDScript.new()   # the little a frame asks of a network match
	stub.source_code = "extends RefCounted\nvar hubSlot = 0\nfunc view():\n\tpass\nfunc idle():\n\tpass\nfunc tick(_i):\n\treturn true\n"
	stub.reload()
	main.host.lan = stub.new()
	main.frame(1.0 / 60.0)
	var back_ok: bool = int(D.step.arrival) == D.start_of("arrival") and r.ticks == file_ticks and r.speedMul == file_mul
	_press(KEY_F5)
	_row("dials", "network", back_ok and int(D.step.arrival) == D.start_of("arrival") and r.ticks == file_ticks, "in a network match the arrival is the file's own, and F5 does nothing")
	main.host.lan = null
	D.reset(main)
	main.frame(1.0 / 60.0)
	_row("dials", "reset", r.ticks == file_ticks and r.speedMul == file_mul and UiFeedback.extra_settings.is_empty(), "every dial back to its start, the file's numbers as they were")
	main.dev_keys = false
	UiFeedback.extra_settings = PackedStringArray()


## A one-on-one: the game's own setup, naming no Pile-On (in Orb's state a match that names no mode plays one; Animation, 2026-12-20).
func _duel(seed: int) -> Dictionary:
	var su: Dictionary = main._match_setup(seed)
	su["horde"] = false
	return su
