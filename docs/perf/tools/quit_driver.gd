extends Node
## Crash-at-quit check: an autoload named by an override.cfg beside a COPY of a built program (scratch only). Nothing in the program is changed.
##   <program> -- --bench --quit-mode=menu|pause|close-menu|close-match|straight|idle --quit-log=<file>
## It waits for the game, then quits the way the mode says: keys as a player presses them, or a real WM_CLOSE posted to the program's own window.

var _mode: String = ""
var _log: String = ""
var _main: Node = null
var _t: float = 0.0
var _step: int = 0
var _n: int = 0


func _say(s: String) -> void:
	var f := FileAccess.open(_log, FileAccess.READ_WRITE) if FileAccess.file_exists(_log) else FileAccess.open(_log, FileAccess.WRITE)
	if f == null:
		return
	f.seek_end()
	f.store_line("%7.2f %s" % [Time.get_ticks_msec() / 1000.0, s])
	f.close()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--quit-mode="):
			_mode = a.substr(12)
		elif a.begins_with("--quit-log="):
			_log = a.substr(11)
	_say("driver up, mode %s, audio driver %s" % [_mode, AudioServer.get_driver_name()])


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_say("WM_CLOSE_REQUEST received")


func _exit_tree() -> void:
	_say("exit_tree (the tree is closing)")


func _key(code: int, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)


func _tap(code: int) -> void:
	_key(code, true)
	_key(code, false)


func _ui() -> String:
	var h = _main.ui_hud
	return "start menu %s, page '%s', notice %s, pause card %s asking %s" % [h.is_start_menu_open(), str(h.get("_menu_page")), h.is_notice_open(), h.get("_pm_open"), h.get("_pm_quit")]


func _close_window() -> void:
	var hwnd: int = DisplayServer.window_get_native_handle(DisplayServer.WINDOW_HANDLE)
	var code: String = "Add-Type -Namespace W -Name U -MemberDefinition '[DllImport(\\\"user32.dll\\\")] public static extern bool PostMessageW(System.IntPtr h, uint m, System.IntPtr w, System.IntPtr l);'; [W.U]::PostMessageW([System.IntPtr]%d, 16, [System.IntPtr]::Zero, [System.IntPtr]::Zero)" % hwnd
	var pid: int = OS.create_process("powershell.exe", ["-NoProfile", "-Command", code])
	_say("asked Windows to close the window (WM_CLOSE from a child process %d)" % pid)


func _go(to: int) -> void:
	_step = to
	_t = 0.0


func _process(delta: float) -> void:
	_t += delta
	_n += 1
	if _main == null:
		var s: Node = get_tree().current_scene
		if s != null and "host" in s and s.host != null:
			_main = s
		return
	var built: bool = not _main.host.loading() and _main._build_queue.is_empty() and not _main.ui_hud.is_loading() and _main.boot == null
	var in_match: bool = _mode in ["pause", "close-match", "straight"]
	if _step == 0:
		if built and _t > 4.0:
			if in_match:
				var h = _main.ui_hud   # as the menu's Start button does it: the setup's choices, then _menu_start()
				h.show_start_menu(false)
				h._menu_cfg["mode"] = "horde"
				h._menu_cfg["players"] = 1
				h._menu_start()
				_say("Start pressed for a Pile-On: %s" % _ui())
				_go(10)
			else:
				_main.ui_hud.show_start_menu(false)
				_say("start menu opened")
				_go(1)
		return
	if _step == 10:   # in the match: fly and fight for 25 seconds
		if not built or _main.host.S.tick < 1:
			_t = 0.0
			if _n % 600 == 0:
				_say("waiting for the match: built %s, tick %d, %s" % [built, _main.host.S.tick, _ui()])
				if _n >= 3600:
					_say("the match never ran; quitting from code")
					get_tree().quit()
			return
		if _main.ui_hud.is_howto_open():
			_main.ui_hud.hide_howto()
		if _n % 90 == 0:
			_key(KEY_D, true)
		if _n % 25 == 0:
			_tap(KEY_F if _n % 100 != 0 else KEY_G)
		if _t > 25.0:
			_key(KEY_D, false)
			_say("after 25 s of play: tick %d, %s" % [_main.host.S.tick, _ui()])
			_go(1)
		return
	if _step == 1 and _t > 3.0:
		_say("quitting now (%s): %s" % [_mode, _ui()])
		if _mode == "straight":
			get_tree().quit()
		elif _mode.begins_with("close"):
			_close_window()
		elif _mode == "menu":
			_main.ui_hud._menu_activate("quit")   # the start menu's own "Close the game" row
		elif _mode != "idle":
			_tap(KEY_ESCAPE)
		_go(2)
		return
	if _step == 2 and _t > 1.0 and _mode in ["menu", "pause"]:
		_say("after Escape: %s" % _ui())
		_tap(KEY_UP if _mode == "menu" else KEY_LEFT)
		_go(3)
		return
	if _step == 3 and _t > 0.5:
		_say("after Left: %s" % _ui())
		_tap(KEY_ENTER)
		_go(4)
		return
	if (_step == 4 and _t > 8.0) or (_step == 2 and _t > 20.0 and _mode.begins_with("close")):
		_say("STILL RUNNING: the player's way did not close it (%s); quitting from code" % _ui())
		get_tree().quit()
