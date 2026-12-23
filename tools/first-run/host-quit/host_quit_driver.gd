extends Node
## Quitting after hosting a co-op match: an autoload named by an override.cfg beside the exported program (host-quit.mjs writes it). It hosts from the start menu, waits,
## backs out to the list of modes and closes the game as a player does, so the runner can read the exit code. GITHUB'S RUNNERS ONLY: hosting opens real network
## sockets, and on a PC at home that raises a firewall box. It presses the menus through UI's hook (docs/ui/menu-hook.md).
##   <godot> --path <project> -- --quit-log=<file> [--control]
## --control leaves an object with a script in Engine meta, which faults at quit: the run that shows a fault would be seen.

var _log: String = ""
var _control: bool = false
var _main: Node = null
var _t: float = 0.0
var _step: int = 0
var _backs: int = 0


func _say(s: String) -> void:
	print("host-quit: " + s)
	var f := FileAccess.open(_log, FileAccess.READ_WRITE) if FileAccess.file_exists(_log) else FileAccess.open(_log, FileAccess.WRITE)
	if f == null:
		return
	f.seek_end()
	f.store_line("%7.2f %s" % [Time.get_ticks_msec() / 1000.0, s])
	f.close()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.get_environment("GITHUB_ACTIONS") != "true":
		printerr("host_quit_driver: not on a GitHub runner; closing without doing anything")
		set_process(false)
		get_tree().quit(3)
		return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--quit-log="):
			_log = a.substr(11)
		elif a == "--control":
			_control = true
	_say("driver up%s" % (" (control: an object left in Engine meta)" if _control else ""))


func _tap(code: int) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		Input.parse_input_event(e)


func _go(to: int) -> void:
	_step = to
	_t = 0.0


func _state() -> String:
	var w: Dictionary = _main.ui_hud.menu_where()
	return "page '%s', card '%s', rows %s, on '%s'" % [w.page, w.card, str(w.rows), w.focus]


func _give_up(why: String) -> void:
	_say("FAILED: %s (%s)" % [why, _state() if _main != null else "no game"])
	get_tree().quit(4)


func _process(delta: float) -> void:
	_t += delta
	if _main == null:
		var s: Node = get_tree().current_scene
		if s != null and "host" in s and s.host != null:
			_main = s
		elif _t > 180.0:
			_give_up("the game never came up")
		return
	var h = _main.ui_hud
	if _step == 0:
		var built: bool = not _main.host.loading() and _main._build_queue.is_empty() and not h.is_loading() and _main.boot == null
		if not built or _t < 4.0:
			if _t > 240.0:
				_give_up("the game never finished loading")
			return
		if h.is_howto_open():
			h.hide_howto()
		if not h.is_start_menu_open():
			h.show_start_menu(false)
		var link = _main.lan_link
		if link == null:
			_give_up("this build has no network play (lan_play off, or net/ not packed)")
			return
		if String(link.homeAddress()) == "":   # no home-range address on this runner: this machine only
			link.me = "127.0.0.1"
			link.discoveryFn = func(me: String):
				var u := NetDiscoveryUdp.new(NetDiscovery.PORT, me)
				u.broadcastTo = me
				return u
			_say("no home-range address: hosting on 127.0.0.1")
		else:
			_say("hosting on the runner's own address, as a player would")
		_go(1)
	elif _step == 1 and _t > 2.0:
		if not h.menu_pick("lan"):
			_give_up("no Play over a network item on the start menu")
			return
		_say("pressed Play over a network: %s" % _state())
		_go(2)
	elif _step == 2 and _t > 1.0:
		if not h.menu_pick("host"):
			_give_up("no Host item")
			return
		_say("pressed Host: %s" % _state())
		_go(3)
	elif _step == 3 and _t > 1.0:
		if not h.menu_pick("start"):
			_give_up("no Start item")
			return
		_say("pressed Start: %s" % _state())
		_go(4)
	elif _step == 4:
		var card: String = h.menu_where().card
		if card == "waiting":
			_say("hosting: waiting for the other PC")
			_go(5)
		elif card == "failed" or _t > 240.0:
			_give_up("hosting did not reach the waiting card")
	elif _step == 5 and _t > 8.0:
		var link = _main.lan_link
		_say("after 8 s of waiting: link open %s" % (link.lan != null and link.lan.net != null))
		_go(6)
	elif _step == 6 and _t > 1.0:
		if String(h.menu_where().page) == UiMenu.PAGE_MODES:
			_say("back at the list of modes after %d presses of Back" % _backs)
			_go(7)
		elif _backs >= 6:
			_give_up("Back did not reach the list of modes")
		else:
			h.menu_back()
			_backs += 1
			_say("pressed Back: %s" % _state())
			_t = 0.0
	elif _step == 7 and _t > 3.0:
		if _control:
			Engine.set_meta("host_quit_control", load(get_script().resource_path.get_base_dir() + "/control_object.gd").new())
		if not h.menu_pick("quit"):
			_give_up("no Close the game item")
			return
		_go(8)
	elif _step == 8 and _t > 1.0:
		_say("asked to close: %s" % _state())
		_tap(KEY_UP)
		_go(9)
	elif _step == 9 and _t > 0.5:
		_tap(KEY_ENTER)
		_say("pressed Close the game")
		_go(10)
	elif _step == 10 and _t > 15.0:
		_give_up("STILL RUNNING: the keys did not close it")
