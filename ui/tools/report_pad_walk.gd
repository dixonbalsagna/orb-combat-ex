extends SceneTree
## A pad-only walk of the report panel in the real game (X-21; UI & UX, 2026-11-28; docs/ui/report-pad.md): the real main scene, real controller events through the engine's input path
## (Input.parse_input_event). From the pause menu: Send feedback, a tag, SAVE REPORT, CLOSE, back to the match; the saved file is read back. Run through the launcher:
##   bash tools/godot-run.sh --path . --script res://ui/tools/report_pad_walk.gd
## The one step not by pad: opening the pause menu is the keyboard's P, because a headless run has no controller connected for the host to claim (the same as Tools' mode smoke).
## Exits 0 when every step passed; 2 when it refuses to run (the data folder is not a run's own).

var fails := 0
var checks := 0
var main: Node
var hud: Node


func _initialize() -> void:
	var dir: String = OS.get_user_data_dir().replace("\\", "/")
	if OS.get_environment("ORB_RUN_DATA") == "" and not dir.contains("orb-run-data"):
		print("report_pad_walk: refusing to run on ", dir, " (start it through tools/godot-run.sh)")
		quit(2)
		return
	root.size = Vector2i(1280, 800)
	main = load("res://render/main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
	print("%s  %s" % ["ok  " if cond else "FAIL", what])


func _frames(n: int) -> void:
	for _i in range(n):
		await process_frame


func _pad(button: int) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.device = 0
		e.button_index = button
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(2)


func _key(code: int) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(2)


func _lit() -> String:
	var list: Array = UiPause.ids(hud._pm_confirm, hud._humans() >= 2, hud._pm_over, hud._pm_quit)
	return str(list[clampi(hud._pm_focus, 0, list.size() - 1)])


## D-pad right until the panel's lit choice is `id` (at most one full turn).
func _to(id: String) -> bool:
	for i in range(14):
		if hud.feedback_focus_id() == id:
			return true
		await _pad(JOY_BUTTON_DPAD_RIGHT)
	return hud.feedback_focus_id() == id


func _run() -> void:
	await process_frame
	root.size = Vector2i(1280, 800)   # again once the tree is up: a headless window is otherwise 64 by 64
	for i in range(900):
		await process_frame
		hud = main.get("ui_hud")
		if hud != null and not main.host.loading() and i > 30:
			break
	if hud.layout.vp.x < 1000.0:
		_ok(false, "the game's screen is %s: run with" % str(hud.layout.vp))
	if hud.is_howto_open():
		await _pad(JOY_BUTTON_B)
	if hud.is_start_menu_open():
		hud.hide_photo_notice(false)
	await _frames(10)
	await _key(KEY_P)
	_ok(hud.is_pause_menu_open(), "the pause menu is open")
	for i in range(12):
		if _lit() == "feedback":
			break
		await _pad(JOY_BUTTON_DPAD_DOWN)
		if _lit() != "feedback":
			await _pad(JOY_BUTTON_DPAD_RIGHT)
	_ok(_lit() == "feedback", "the d-pad reaches Send feedback (lit %s)" % _lit())
	await _pad(JOY_BUTTON_A)
	await _frames(4)
	_ok(hud.is_feedback_open() and hud._fb_focus_rect().size.x > 0.0 and not hud._fb_text.has_focus(), "A opens the report panel; a choice is lit and the text box does not hold the d-pad")
	var first: String = hud.feedback_focus_id()
	await _pad(JOY_BUTTON_A)
	_ok(first.begins_with("tag:") and hud.feedback_selected_tags().size() == 1, "A picks the lit tag (%s: %s)" % [first, str(hud.feedback_selected_tags())])
	await _pad(JOY_BUTTON_DPAD_DOWN)
	_ok(not hud.feedback_focus_id().begins_with("tag:") and hud.feedback_focus_id() != "", "Down leaves the tags for the buttons (%s)" % hud.feedback_focus_id())
	var reports := "user://reports"
	var before: int = DirAccess.get_files_at(reports).size() if DirAccess.dir_exists_absolute(reports) else 0
	_ok(await _to("save"), "the d-pad reaches SAVE REPORT")
	await _pad(JOY_BUTTON_A)
	await _frames(20)
	var files: PackedStringArray = DirAccess.get_files_at(reports) if DirAccess.dir_exists_absolute(reports) else PackedStringArray()
	var text := ""
	for f in files:
		if f.ends_with(".json"):
			text += FileAccess.get_file_as_string(reports.path_join(f))
	_ok(files.size() > before and hud._fb_state == UiFeedback.STATE_COPIED, "A saves a report: %d file(s) in the reports folder, and the panel says so" % files.size())
	_ok(text.contains(str(hud.feedback_selected_tags()[0]) if not hud.feedback_selected_tags().is_empty() else "bug"), "the saved file carries the tag picked")
	_ok(hud.feedback_focus_id() == "done", "the ring rests on CLOSE")
	await _pad(JOY_BUTTON_A)
	_ok(not hud.is_feedback_open() and hud.is_pause_menu_open(), "A closes the panel, back at the pause menu")
	await _pad(JOY_BUTTON_B)
	await _frames(4)
	_ok(not hud.is_pause_menu_open() and not main.host.paused, "B goes back to the match, and it runs")
	print("report_pad_walk: %d steps, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
