extends Node
## The one-press bench's game half (Performance and Platform, A2; X-24, X-26). run-bench.sh puts a COPY of the installed game beside an override.cfg that loads this file as an autoload; nothing in the
## game or in the player's folder is changed. Without --ocx-bench on the command line this node removes itself and the game is the game.
## It never presses anything on the flashing-effects warning: the person reads it and presses Start themself. It reads the game through the nodes the game already has and writes ONE text file with no
## personal data (no names, no paths): the build, the device (OS, processor, graphics, screen), loading times and frame times.
## User arguments: --ocx-bench --ocx-out=<file> --ocx-done=<file> --ocx-launched=<unix ms> --ocx-pass=full|load --ocx-cache-empty=yes|no [--ocx-selftest]
## --ocx-done is written only when the first run finishes whole: run-bench.sh starts the game a second time only if it is there (RL-319 (4): choosing Quit never reopens it).
## --ocx-selftest only works headless (nothing is drawn, so there is no warning to show and no frame to judge): short matches, no menu.

const SEED: int = 12345
const PLAY_TICKS: int = 18000      # as played: 5 minutes of match (or to its end)
const PLAY_WALL_S: float = 420.0
const FREE_TICKS: int = 7200       # uncapped: the same match's first 2 minutes
const FREE_WALL_S: float = 200.0
const PRESS_WAIT_S: float = 600.0
const LOAD_WAIT_S: float = 180.0
const WHOLE_S: float = 1800.0         # the whole of one start of the game, whatever happens
const WHOLE_SELFTEST_S: float = 300.0
const OVER_30: float = 34.0        # a frame longer than this missed 30 a second (33.3 ms and the screen's jitter)
const OVER_40: float = 25.5

var on: bool = false
var selftest: bool = false
var only_load: bool = false
var cache_empty: String = ""      # yes or no from the launcher: was the bench's own cache folder empty as this start began (RL-336)
var out_path: String = ""
var done_path: String = ""
var _finished: bool = false        # both passes of the first run are in the file
var launched_ms: float = 0.0
var stage: String = "boot"
var main: Node = null
var lines: Array = []              # the finished result lines
var _t_stage: float = 0.0
var _t_press: float = 0.0
var _t_call: float = 0.0
var _card_s: float = 0.0           # time a how-to card held the player's match (the person reading it)
var _loaded_s: float = -1.0
var _menu_shown_s: float = -1.0
var _last_us: int = 0
var _dts := PackedFloat64Array()
var _at := PackedFloat64Array()    # the match tick of each frame in _dts
var _draws := PackedFloat64Array()
var _gpu := PackedFloat64Array()
var _cpu := PackedFloat64Array()
var _q_vfx: Dictionary = {}
var _q_anim: Dictionary = {}
var _pauses: int = 0
var _was_paused: bool = false
var _wall0: float = 0.0
var _tick0: int = 0
var _end_tick: int = -1
var _label: Label = null


func _ready() -> void:
	var args: Dictionary = {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv: PackedStringArray = a.substr(2).split("=", true, 1)
			args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	on = args.has("ocx-bench") and args.has("ocx-out")
	if not on:
		set_process(false)
		queue_free()
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	out_path = String(args["ocx-out"])
	done_path = String(args.get("ocx-done", ""))
	launched_ms = float(args.get("ocx-launched", "0"))
	only_load = String(args.get("ocx-pass", "full")) == "load"
	cache_empty = String(args.get("ocx-cache-empty", ""))
	selftest = args.has("ocx-selftest") and DisplayServer.get_name() == "headless"
	_header()


func _since_launch() -> float:
	if launched_ms <= 0.0:
		return Time.get_ticks_msec() / 1000.0
	return Time.get_unix_time_from_system() - launched_ms / 1000.0


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _header() -> void:
	if only_load:
		lines.append("")
		lines.append("== second start (the same data folder: a later start) ==")
		_cache_line()
		return
	var info: Dictionary = {}
	if FileAccess.file_exists("res://build_info.json"):
		var v = JSON.parse_string(FileAccess.get_file_as_string("res://build_info.json"))
		if v is Dictionary:
			info = v
	lines.append("Orb Combat EX bench result (A2)")
	lines.append("build: %s %s %s" % [str(info.get("version", "")), str(info.get("commit", "unknown")).substr(0, 10), str(info.get("date", ""))])
	lines.append("day: %s" % Time.get_date_string_from_system())
	lines.append("system: %s %s %s" % [OS.get_name(), OS.get_distribution_name(), OS.get_version()])
	lines.append("steam deck: %s" % ("yes" if OS.get_environment("SteamDeck") == "1" else "not reported"))
	lines.append("processor: %s, %d threads" % [OS.get_processor_name(), OS.get_processor_count()])
	lines.append("graphics: %s, %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_method()])
	lines.append("fixed processor job: %.0f ms (smaller is faster)" % _job())
	lines.append("")
	lines.append("== first start (an empty data folder: a first start) ==")
	_cache_line()


## Only what the launcher saw in the bench's own folder, yes or no (RL-336). It is not proof of a cold start and is never published as one.
func _cache_line() -> void:
	if cache_empty == "yes" or cache_empty == "no":
		lines.append("bench shader cache folder empty at the start: %s" % cache_empty)


## The old-PC kit's fixed float64 job (docs/perf/oldpc/kit/oldpc_sim.gd), the same on every PC.
func _job() -> float:
	var a: int = Time.get_ticks_usec()
	var x: float = 0.5
	var y: float = 0.25
	for i in range(600000 if selftest else 6000000):
		x = x * 1.0000001 + y * 0.9999999 - 0.0000001
		y = y * 0.9999999 + x * 0.0000001
	var ms: float = float(Time.get_ticks_usec() - a) / 1000.0
	return ms + (0.0 if x > -1e30 else 1.0)


func _write(note: String = "") -> void:
	var text: Array = []
	if only_load and FileAccess.file_exists(out_path):
		text.append(FileAccess.get_file_as_string(out_path).strip_edges(false, true))
	text.append_array(lines)
	if note != "":
		text.append(note)
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	if f == null:
		printerr("OCXBENCH could not write the result file")
		return
	f.store_string("\n".join(PackedStringArray(text)) + "\n")
	f.close()


# the second start appends to the first's file: it writes once, at its end
func _keep(note: String = "") -> void:
	if not only_load:
		_write(note)


func _say(words: String) -> void:
	if selftest:
		print("OCXBENCH ", words)   # the label is made too, so the self-test runs the same lines
	if _label == null:
		var layer := CanvasLayer.new()
		layer.layer = 120
		add_child(layer)
		_label = Label.new()
		_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_label.position = Vector2(16, 8)
		_label.add_theme_font_size_override("font_size", 22)
		_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		_label.add_theme_constant_override("outline_size", 6)
		layer.add_child(_label)
	_label.text = words
	_label.visible = words != ""


func _go(next: String) -> void:
	stage = next
	_t_stage = _now()


func _quit(code: int, note: String = "") -> void:
	if note != "":
		lines.append(note)
	_write()
	if _finished and done_path != "":
		var m := FileAccess.open(done_path, FileAccess.WRITE)
		if m != null:
			m.store_string("finished\n")
			m.close()
	stage = "done"
	print("OCXBENCH done")
	get_tree().quit(code)


func _loaded() -> bool:
	return not main.host.loading() and main._build_queue.is_empty() and not main.ui_hud.is_loading() and main.boot == null


func _process(_delta: float) -> void:
	if not on or stage == "done":
		return
	var us: int = Time.get_ticks_usec()
	var dt: float = (us - _last_us) / 1000.0 if _last_us > 0 else 0.0
	_last_us = us
	# it always ends by itself, whatever holds the game
	if _now() > (WHOLE_SELFTEST_S if selftest else WHOLE_S):
		_quit(1, "STOPPED: the bench ran past its time limit at the step '%s' (a card or the pause menu left open holds the match)" % stage)
		return
	# headless self-test only: nobody is there to close the first run's How to play card
	if selftest and main != null and main.ui_hud.is_howto_open():
		main.ui_hud.hide_howto()
	if main == null:
		var s: Node = get_tree().current_scene
		if s != null and s.get_script() != null and s.get_script().resource_path == "res://render/core/main.gd" and s.get("host") != null and s.get("ui_hud") != null:
			main = s
			_go("menu")
		elif _now() > LOAD_WAIT_S:
			_quit(1, "STOPPED: the game did not start within %d s" % LOAD_WAIT_S)
		return
	match stage:
		"menu":
			_stage_menu()
		"press":
			# nothing is ever pressed for a person: these lines run only headless (selftest), where there is no screen and no warning to read
			if selftest and _now() - _t_stage > 0.5:
				if OS.get_environment("ORB_BENCH_SELFTEST_QUIT") == "warning":
					main.ui_hud._menu_activate("quit")       # the game's own Quit, then Close the game
					main.ui_hud._menu_activate("quit_yes")
					stage = "quitting"
				else:
					main.ui_hud._menu_start()
			elif _now() - _t_stage > PRESS_WAIT_S:
				_quit(1, "STOPPED: Start was not pressed within %d minutes" % int(PRESS_WAIT_S / 60.0))
		"own_load", "own_control":
			_stage_own(dt)
		"bench_load":
			if _loaded():
				var s: float = _now() - _t_call
				if _end_tick == -1:
					lines.append("loading, a new match (seed %d) to loaded: %.1f s" % [SEED, s])
				_start_record("play" if _end_tick == -1 else "free")
			elif _now() - _t_stage > LOAD_WAIT_S:
				_quit(1, "STOPPED: the match did not load within %d s" % LOAD_WAIT_S)
		"play", "free":
			# headless self-test only: the person's other way out, the pause menu's Quit then Close the game, part-way through the match
			if selftest and OS.get_environment("ORB_BENCH_SELFTEST_QUIT") == "pause" and _dts.size() > 60:
				main.ui_hud.toggle_pause_menu()
				main.ui_hud.pause_menu_choose("quit")
				main.ui_hud.pause_menu_choose("quit_yes")
				stage = "quitting"
				return
			_stage_record(dt)
		"bye":
			if _now() - _t_stage > (0.1 if selftest or only_load else 12.0):
				_quit(0)


func _stage_menu() -> void:
	var ui = main.ui_hud
	# headless self-test only: the game raises no menu where nothing is drawn, so it is opened here to walk the same path
	if selftest and not ui.is_start_menu_open() and _loaded():
		ui.show_start_menu(false)
	if ui.is_start_menu_open() and _menu_shown_s < 0.0:
		_menu_shown_s = _since_launch()
	if ui.is_start_menu_open() and _loaded():
		lines.append("loading, launch to the menu on screen: %.1f s" % _menu_shown_s)
		lines.append("loading, launch to the menu ready (all pieces built): %.1f s" % _since_launch())
		if only_load:
			_go("bye")
			return
		_keep("(unfinished: waiting for Start)")
		ui.menu_started.connect(_on_started)
		_say("BENCH: choose Against the computer, read the warning, then choose I understand, start.\nThen leave the PC alone unless you want to stop: it runs about 8 minutes and closes by itself. Close any how-to card first.")
		_go("press")
	elif _now() - _t_stage > LOAD_WAIT_S:
		_quit(1, "STOPPED: the start menu did not appear within %d s" % LOAD_WAIT_S)


func _on_started(_cfg: Dictionary) -> void:
	if stage != "press":
		return
	_t_press = _now()
	_card_s = 0.0
	_say("BENCH: running. Press nothing unless you want to stop.")
	_go("own_load")


# the person's own match, as they started it: press to loaded, and to control (the opening over)
func _stage_own(dt: float) -> void:
	if main.ui_hud.is_howto_open():
		_card_s += dt / 1000.0
		return
	if stage == "own_load":
		if _loaded() and _now() - _t_press > 0.05:
			_loaded_s = _now() - _t_press - _card_s
			_go("own_control")
		elif _now() - _t_stage > LOAD_WAIT_S:
			_quit(1, "STOPPED: the match did not load within %d s" % LOAD_WAIT_S)
		return
	if main.host.ticks > 0 and not main.host.intro_running():
		lines.append("loading, Start to match loaded: %.1f s" % _loaded_s)
		lines.append("loading, Start to control (the opening scene included): %.1f s" % (_now() - _t_press - _card_s))
		_keep("(unfinished: measuring frames)")
		_begin_bench()
	elif _now() - _t_stage > LOAD_WAIT_S:
		_quit(1, "STOPPED: control never came within %d s" % LOAD_WAIT_S)


func _begin_bench() -> void:
	_t_call = _now()
	main.start_match(SEED, {"p1": true, "p2": true})
	_go("bench_load")


func _start_record(kind: String) -> void:
	_dts.clear()
	_at.clear()
	_draws.clear()
	_gpu.clear()
	_cpu.clear()
	_q_vfx.clear()
	_q_anim.clear()
	_pauses = 0
	_was_paused = false
	_wall0 = 0.0
	if kind == "free":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
	_go(kind)


func _stage_record(dt: float) -> void:
	var host = main.host
	if host.ticks <= 0 or _now() - _t_stage < (0.2 if selftest else 2.0):
		return   # the first two seconds are the load's tail, not the match
	if _wall0 <= 0.0:
		_wall0 = _now()
		_tick0 = host.ticks
		return
	var paused: bool = host.paused or main.ui_hud.is_howto_open()
	if paused:
		if not _was_paused:
			_pauses += 1
		_was_paused = true
		return
	if _was_paused:
		_was_paused = false
		return   # the frame that spans the pause is not a frame of the match
	_dts.append(dt)
	_at.append(float(host.ticks))
	var rid: RID = get_viewport().get_viewport_rid()
	_cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu())
	_gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
	_draws.append(float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
	if _dts.size() % 30 == 1:
		_q_vfx[int(host.vfx.quality)] = true
		_q_anim[str(load("res://render/anim/render_anim.gd").quality)] = true
	var play: bool = stage == "play"
	var cap_ticks: int = (600 if play else 300) if selftest else (PLAY_TICKS if play else FREE_TICKS)
	var over: bool = load("res://sim/core/sim.gd").ended(host.S)
	if over and _end_tick < 0:
		_end_tick = host.ticks + 600
	var done: bool = host.ticks - _tick0 >= cap_ticks or _now() - _wall0 >= (120.0 if selftest else (PLAY_WALL_S if play else FREE_WALL_S)) or (_end_tick > 0 and host.ticks >= _end_tick) or (over and _now() - _wall0 > 30.0)
	if not done:
		return
	_report(play)
	if play:
		_end_tick = 0   # (marks the second pass)
		_keep("(unfinished: the uncapped pass)")
		_t_call = _now()
		main.start_match(SEED, {"p1": true, "p2": true})
		_go("bench_load")
	else:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
		_say("BENCH: done. Closing in a few seconds.\nSend the file orb-bench-result.txt from the bench folder.")
		_finished = true
		_go("bye")


static func _pct(s: Array, q: float) -> float:
	return 0.0 if s.is_empty() else float(s[mini(s.size() - 1, int(s.size() * q))])


static func _spread(v: PackedFloat64Array) -> String:
	var s: Array = Array(v)
	s.sort()
	var sum: float = 0.0
	for x in s:
		sum += x
	return "mean %.1f, median %.1f, 95th %.1f, 99th %.1f, worst %.1f" % [sum / maxf(1.0, s.size()), _pct(s, 0.5), _pct(s, 0.95), _pct(s, 0.99), _pct(s, 1.0)]


func _report(play: bool) -> void:
	var n: int = _dts.size()
	var s: Array = Array(_dts)
	s.sort()
	var total: float = 0.0
	var over30: int = 0
	var over40: int = 0
	var over50: int = 0
	for x in _dts:
		total += x
		over30 += 1 if x > OVER_30 else 0
		over40 += 1 if x > OVER_40 else 0
		over50 += 1 if x > 50.0 else 0
	# the fewest frames in any whole second
	var worst_s: float = 1e9
	var worst_a: int = 0   # the first frame of that second
	var a: int = 0
	var span: float = 0.0
	for b in range(n):
		span += _dts[b]
		while span > 1000.0 and a < b:
			if float(b - a) < worst_s:
				worst_s = float(b - a)
				worst_a = a
			span -= _dts[a]
			a += 1
	if worst_s > 1e8:
		worst_s = float(n)
	var wall: float = maxf(0.001, _now() - _wall0)
	var speed: float = (main.host.ticks - _tick0) / 60.0 / wall
	var size: Vector2i = DisplayServer.window_get_size()
	var hz: float = DisplayServer.screen_get_refresh_rate()
	lines.append("")
	lines.append("-- %s --" % ("as played (screen sync on, as the game starts)" if play else "uncapped (screen sync asked off: what a frame costs)"))
	lines.append("window %dx%d, screen %s Hz" % [size.x, size.y, ("%.0f" % hz) if hz > 0 else "unknown"])
	lines.append("frames %d over %.0f s of match; average %.1f frames a second" % [n, total / 1000.0, n * 1000.0 / maxf(1.0, total)])
	lines.append("frame ms: %s" % _spread(_dts))
	lines.append("frames missing 30 a second (over %.0f ms): %.2f%%; missing 40 (over %.1f ms): %.2f%%; over 50 ms: %d" % [OVER_30, 100.0 * over30 / maxf(1, n), OVER_40, 100.0 * over40 / maxf(1, n), over50])
	lines.append("slowest whole second: %.0f frames; game speed %.2f of real time; pauses %d" % [worst_s, speed, _pauses])
	if n > 0:   # match time only, never a clock time or a date (RL-336)
		var at_s: int = int(_at[worst_a] / 60.0)
		lines.append("slowest second began at match time %d:%02d" % [at_s / 60, at_s % 60])
	var render_gpu: bool = Array(_gpu).max() != null and float(Array(_gpu).max()) > 0.0
	lines.append("render processor ms: %s" % _spread(_cpu))
	lines.append("render graphics ms: %s" % (_spread(_gpu) if render_gpu else "not reported by this driver"))
	lines.append("draw calls: %s" % _spread(_draws))
	lines.append("effect quality levels in force (0 low to 2 high): %s; animation: %s" % [str(_q_vfx.keys()), ", ".join(PackedStringArray(_q_anim.keys()))])
	if play:
		var held: bool = n > 0 and 100.0 * over30 / n <= 1.0 and worst_s >= 29.0 and speed >= 0.97
		lines.append("READ 30 held: %s  (rule: at most 1 frame in 100 over %.0f ms, no second under 29 frames, game speed 0.97 or more)" % ["YES" if held else "NO", OVER_30])
	else:
		var p99: float = _pct(s, 0.99)
		# if the screen sync stayed on, nearly every frame sits on a multiple of the refresh and a cost between two multiples cannot be seen
		var step: float = 1000.0 / (hz if hz > 0 else 60.0)
		var locked: int = 0
		for x in _dts:
			locked += 1 if absf(x - step * maxf(1.0, round(x / step))) < 0.6 else 0
		var capped: bool = n > 0 and float(locked) / n > 0.9
		var word: String = "YES" if p99 <= OVER_40 else ("CAN'T TELL (the screen sync stayed on)" if capped else "NO")
		lines.append("sync really off: %s" % ("no, frames still follow the screen" if capped else "yes"))
		lines.append("READ 40 within reach: %s  (rule: 99 frames in 100 cost %.1f ms or less)" % [word, OVER_40])
	if selftest:
		lines.append("(self-test: headless, short; these frame numbers judge nothing)")
