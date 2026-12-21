extends Node
## The checks of ui/tools/restart_check.gd, as a Node: the SceneTree script adds it; tools/restart/restart-program-check.mjs adds it to a scratch export of the game (a program ignores --script) and runs the real program twice.
## Do the player's settings survive a real restart (X-20; UI & UX, 2026-11-28; docs/ui/restart-check.md)? Two runs of the real game on one data folder. The first changes settings through the
## game's own screens (Settings, Remap, the start menu), starts a match, and closes the game with the pause menu's Quit; the second is a new process that reads them back, and checks that the
## engine and the match setup got them too. Run both through the launcher (never on a player's folder), with the same ORB_RUN_DATA:
##   ORB_RUN_DATA=<folder> bash tools/godot-run.sh --path . --script res://ui/tools/restart_check.gd -- --phase=save
##   ORB_RUN_DATA=<folder> bash tools/godot-run.sh --path . --script res://ui/tools/restart_check.gd -- --phase=check
## Exits 0 when every line passed; 2 when it refuses to run (the data folder is not a run's own). Each run ends on a verdict line ("RESTART SAVE: 0 failed"), which tools/gate.mjs --verdict
## reads in CI. It waits for the game by the clock, not by frames: a headless frame is very short, and a slower runner needs longer to build the planet.

const EXPECT := "user://restart_check_expect.json"
const WAIT_MS := 180000   # the longest it waits for the game to be ready
## Each setting and which way the first run steps it from its default.
const STEPS := [["camera_zoom", "left"], ["camera_shake", "right"], ["camera_launch_follow", "right"], ["camera_panels", "right"], ["split_solo", "accept"], ["vfx_quality", "left"], ["beam_detail", "right"],
	["join_prompt", "accept"], ["volume_master", "left"], ["volume_effects", "left"], ["volume_voice", "left"], ["mono_audio", "accept"], ["colour_vision", "right"], ["text_size", "right"],
	["window_mode", "right"], ["reduced_motion", "accept"], ["edge_captions", "accept"], ["control_hints", "right"], ["pad_preset", "right"], ["haptics", "accept"]]

var phase := "check"
var fails := 0
var checks := 0
var main: Node
var hud: Node
var root: Window
## Set by a program's probe before it is added: take the game's own scene (the program started it), not a second copy.
var use_current_scene := false


func _ready() -> void:
	root = get_tree().root
	UiData.beam_trial_override = true   # the check changes every setting the screen can offer, and Beam detail is listed only with the beam trial on
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--phase="):
			phase = a.substr(8)
	var dir: String = OS.get_user_data_dir().replace("\\", "/")
	if OS.get_environment("ORB_RUN_DATA") == "" and not dir.contains("orb-run-data"):
		print("restart_check: refusing to run on ", dir, " (start it through tools/godot-run.sh)")
		get_tree().quit(2)
		return
	root.size = Vector2i(1280, 800)
	if not use_current_scene:
		main = load("res://render/main.tscn").instantiate()
		root.add_child.call_deferred(main)   # (this node is still entering the tree)
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	checks += 1
	if cond:
		print("ok    ", what)
	else:
		fails += 1
		print("FAIL  ", what)


func _frames(n: int) -> void:
	for _i in range(n):
		await get_tree().process_frame


func _ready_game() -> bool:
	await get_tree().process_frame
	root.size = Vector2i(1280, 800)   # again once the tree is up: a headless window is otherwise 64 by 64
	var t0: int = Time.get_ticks_msec()
	var i := 0
	while Time.get_ticks_msec() - t0 < WAIT_MS:
		await get_tree().process_frame
		i += 1
		if use_current_scene and (main == null or main.get("ui_hud") == null):
			main = get_tree().current_scene   # the program's start scene hands over to main on its own
			if main == null or main.get("ui_hud") == null:
				continue
		hud = main.get("ui_hud")
		if hud != null and main.get("host") != null and not main.host.loading() and not hud.is_loading() and i > 30:   # the HUD's loading screen answers every press, and the stepped build keeps it up after the host's load is done
			return true
	return false


func _kb_light() -> Array:
	for b in SimInputData.preset("kb-solo", 0).get("bindings", []):
		if str(b.get("action", "")) == "light" and str(b.get("layer", "")) == "" and str(b.get("gesture", "")) == "" and not b.has("axis") and (b.get("controls", []) as Array).size() == 1:
			return b["controls"]
	return []


func _engine_state() -> Dictionary:
	var bus: int = AudioServer.get_bus_index("Master")
	return {"vfx": main.host.vfx.quality, "vfx_auto": main.host.vfx.auto_quality, "pad_preset": main.host.hub.pad_preset_of(0), "master_db": snappedf(AudioServer.get_bus_volume_db(bus), 0.1) if bus >= 0 else 0.0,
		"text_mult": snappedf(UiText.size_mult, 0.01)}


func _run() -> void:
	if not await _ready_game():
		_ok(false, "the game came up")
		_end()
		return
	if phase == "save":
		await _save()
	else:
		await _check()


func _save() -> void:
	print("restart_check (save): data folder ", OS.get_user_data_dir())
	if hud.is_howto_open():
		hud.hide_howto()
	if hud.is_start_menu_open():
		hud.hide_photo_notice(false)
	await _frames(2)
	var before: Dictionary = _engine_state()
	var changed := {}
	hud.show_settings()
	await _frames(2)
	for st in STEPS:
		var key: String = st[0]
		var was = hud.opts.get(key)
		hud._settings_focus_key(key)
		hud.settings_action(st[1])
		await _frames(1)
		if hud.opts.get(key) == was:
			_ok(false, "settings: %s changes from %s on the screen" % [key, str(was)])
		else:
			changed[key] = hud.opts.get(key)
	hud.settings_action("close")
	await _frames(2)
	_ok(changed.size() == STEPS.size(), "settings: %d of %d changed through the Settings screen" % [changed.size(), STEPS.size()])
	# One rebound key, through the Remap screen.
	var light0: Array = _kb_light()
	hud.show_remap("kb-solo")
	await _frames(2)
	hud._rm_focus = hud._rm_row_index("light")
	hud._rm_start_capture("light")
	await _frames(1)
	var press := InputEventKey.new()
	press.keycode = KEY_Z
	press.physical_keycode = KEY_Z
	press.pressed = true
	hud._unhandled_input(press)
	await _frames(2)
	hud.hide_remap()
	var light1: Array = _kb_light()
	_ok(light1 != light0, "remap: Light on the keyboard is rebound (%s to %s)" % [str(light0), str(light1)])
	# The start menu's choices, kept when a match is started.
	hud.show_start_menu(false)
	await _frames(2)
	if str(hud.menu_plan().get("page", "")) == "modes":
		hud._menu_activate("solo")
	hud._menu_cfg["ai_level"] = "hard"
	hud._menu_cfg["intros"] = false
	hud._menu_activate("start")
	await _frames(5)
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < WAIT_MS:
		if not main.host.loading() and not hud.is_start_menu_open():
			break
		await get_tree().process_frame
	var cfg: Dictionary = hud.menu_config()
	_ok(str(cfg.get("ai_level", "")) == "hard" and not bool(cfg.get("intros", true)), "start menu: the computer's level and intros are chosen and a match starts")
	var engine: Dictionary = _engine_state()
	_ok(engine != before, "the engine took the changes in this run (%s)" % str(engine))
	var f := FileAccess.open(EXPECT, FileAccess.WRITE)
	f.store_string(JSON.stringify({"options": changed, "light": light1, "ai_level": "hard", "intros": false, "engine": engine, "process": OS.get_process_id()}))
	f.close()
	print("restart_check (save): %d checks, %d failed; closing the game with the pause menu's Quit" % [checks, fails])
	_verdict()
	if fails > 0:
		get_tree().quit(1)
		return
	hud.show_pause_menu()
	await _frames(2)
	hud.pause_menu_choose("quit")
	await _frames(2)
	hud.pause_menu_choose("quit_yes")
	await _frames(180)
	print("FAIL  the game did not close when asked")
	get_tree().quit(1)


func _check() -> void:
	print("restart_check (check): data folder ", OS.get_user_data_dir())
	var want = JSON.parse_string(FileAccess.get_file_as_string(EXPECT)) if FileAccess.file_exists(EXPECT) else null
	if not (want is Dictionary):
		_ok(false, "the first run's record is there (run --phase=save first, on the same folder)")
		_end()
		return
	_ok(int(want["process"]) != OS.get_process_id(), "this is a new process (the first run was %d, this is %d)" % [int(want["process"]), OS.get_process_id()])
	_ok(not hud.is_howto_open(), "the first run's How to play card does not come back")
	var lost := PackedStringArray()
	for key in want["options"]:
		var a = want["options"][key]
		var b = hud.opts.get(key)
		var same: bool = is_equal_approx(float(a), float(b)) if (a is float and (b is float or b is int)) else str(a) == str(b)
		if not same:
			lost.append("%s was %s, is %s" % [key, str(a), str(b)])
	_ok(lost.is_empty(), "settings: all %d are as they were left, the effects quality among them (%s)" % [(want["options"] as Dictionary).size(), str(lost)])
	var light: Array = _kb_light()
	_ok(str(light) == str(want["light"]), "remap: Light is still on the rebound key (%s)" % str(light))
	if hud.is_start_menu_open():
		hud.hide_photo_notice(false)
	hud.show_start_menu(false)
	await _frames(2)
	var cfg: Dictionary = hud.menu_config()
	_ok(str(cfg.get("ai_level", "")) == str(want["ai_level"]) and bool(cfg.get("intros", true)) == bool(want["intros"]), "start menu: the computer's level and intros are remembered (%s, %s)" % [str(cfg.get("ai_level", "")), str(cfg.get("intros", ""))])
	var now: Dictionary = _engine_state()
	var e: Dictionary = want["engine"]
	var level: int = {"low": VfxLook.Q_LOW, "medium": VfxLook.Q_MED, "high": VfxLook.Q_HIGH}.get(str(hud.opts.get("vfx_quality", "auto")), -1)
	_ok(level >= 0 and int(now["vfx"]) == level and not bool(now["vfx_auto"]), "effects quality is in force: the game draws at the level Settings names and no longer steps it by itself (%s: level %d, auto %s)" % [str(hud.opts.get("vfx_quality", "")), int(now["vfx"]), str(now["vfx_auto"])])
	_ok(str(now["pad_preset"]) == str(e["pad_preset"]) and is_equal_approx(float(now["master_db"]), float(e["master_db"])) and is_equal_approx(float(now["text_mult"]), float(e["text_mult"])),
		"applied, not only remembered: controller layout, master volume and text size are in force (%s)" % str(now))
	_end()


func _end() -> void:
	print("restart_check (%s): %d checks, %d failed" % [phase, checks, fails])
	_verdict()
	get_tree().quit(1 if fails > 0 else 0)


## The line tools/gate.mjs --verdict reads.
func _verdict() -> void:
	print("RESTART %s: %d failed" % [phase.to_upper(), fails])
