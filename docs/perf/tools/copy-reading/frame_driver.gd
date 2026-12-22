extends Node
## Frame times of a BUILT copy, nothing in it changed: an autoload named by an override.cfg beside a scratch copy of the program. It starts a two-player Pile-On with the
## network's setup (planet 7, near a town), presses both seats with chase_pad.gd's brawl (put beside this file) through the host's own film_in seam, runs at 60 a second
## with the sound muted (it is still mixed), and writes one CSV row a frame. Through the window guard:
##   <program> -- --bench --out=<csv> [--seed=77] [--seconds=120] [--posed=1]
## Each row also counts the houses drawn open (see-through) and says whether two beams were meeting. --posed=1 adds, after the match, the same still picture
## without and then with two beams meeting (the sim held, the first fighter and the second set 900 apart; nothing is read from the match after that).
## It prints the two load times: engine start to the menu ready to take a press, and the match asked for to its first built frame.

var _out: String = ""
var _seed: int = 77
var _ticks: int = 7200
var _main: Node = null
var _pad: GDScript = null
var _stage: int = 0
var _wait: int = 0
var _last: int = 0
var _tick: int = -1
var _held: int = 0
var _rows: PackedStringArray = PackedStringArray()
var _lost: float = 0.0
var _posed: int = 0
var _arm: int = 0
var _asked: int = 0
var _down_line: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -1000   # the seats are pressed before the game's own frame
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
		elif a.begins_with("--seed="):
			_seed = int(a.substr(7))
		elif a.begins_with("--seconds="):
			_ticks = int(a.substr(10)) * 60
		elif a.begins_with("--posed="):
			_posed = int(a.substr(8))
	Engine.set_meta("chase_seed", _seed)   # plain values only: an object left in Engine meta faults at quit
	Engine.set_meta("chase_mode", "brawl")
	AudioServer.set_bus_mute(0, true)
	Engine.max_fps = 60
	get_tree().root.size = Vector2i(1280, 720)


func _built() -> bool:
	return not _main.host.loading() and _main._build_queue.is_empty() and not _main.ui_hud.is_loading() and _main.boot == null


func _press() -> void:
	var S = _main.host.S
	if S.tick == _tick:
		return
	_tick = S.tick
	for k in range(2):
		_main.host.film_in[k] = _pad.intent(S, k, S.tick)


func _near_houses() -> int:
	var S = _main.host.S
	var n: int = 0
	for b in S.buildings:
		if b.alive and absf(SimWrap.sdx(S.fighters[0].x, b.x)) < 2000.0:
			n += 1
	return n


func _process(_delta: float) -> void:
	if _main == null:
		var s: Node = get_tree().current_scene
		if s != null and "host" in s and s.host != null:
			_main = s
		return
	if _main.ui_hud.is_howto_open():
		_main.ui_hud.hide_howto()
	if _stage == 0:
		if _built():
			print("frame_driver: menu ready %d ms after engine start" % Time.get_ticks_msec())
			_asked = Time.get_ticks_msec()
			_pad = load(get_script().resource_path.get_base_dir() + "/chase_pad.gd")
			var su: Dictionary = load("res://net/lan.gd").SETUP.duplicate(true)
			su["horde"] = true
			_main.start_match(_seed, {"p1": false, "p2": false}, su)
			_stage = 1
		return
	if _stage == 1:
		if not _built():
			return
		if _wait == 0:
			print("frame_driver: match built %d ms after it was asked for" % (Time.get_ticks_msec() - _asked))
		_press()
		_wait += 1
		if _wait < 120:   # two seconds for the first frames' one-off work
			return
		RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
		var seen: Vector2 = get_viewport().get_visible_rect().size
		print("frame_driver: screen %dx%d, hordeOn %s, fighters %d, houses within 2000 of seat 0: %d" % [int(seen.x), int(seen.y), _main.host.S.hordeOn, _main.host.S.fighters.size(), _near_houses()])
		_lost = float(_main.host.S.world.structuresLost)
		_last = Time.get_ticks_usec()
		_stage = 2
		return
	if _stage == 3:
		_still()
		return
	if _stage != 2:
		return
	if _main.host.paused:
		_held += 1
		_main.host.paused = false
	_press()
	var S = _main.host.S
	_row(0)
	if S.tick >= _ticks or SimCore.ended(S):
		var down: int = 0
		for b in S.buildings:
			if not b.alive:
				down += 1
		_down_line = "frame_driver: %d frames, match tick %d, wave %d, felled %d, houses down %d, houses near seat 0 %d, unpaused %d times" % [_rows.size(), S.tick, S.horde.wave, S.horde.felled, down, _near_houses(), _held]
		print(_down_line)
		_main.host.film_in = [null, null]
		if _posed == 0:
			_done()
			return
		_stage = 3
		_wait = 0
		_main.host.paused = true
		S.beams.clear()
		S.game.clash = null
		S.fighters[1].x = SimWrap.wrap(S.fighters[0].x + 900.0)
		S.fighters[1].y = S.fighters[0].y


## One row for the frame just past. arm: 0 the match, 1 the still picture, 2 the still picture with two beams meeting.
func _row(arm: int) -> void:
	var now: int = Time.get_ticks_usec()
	var S = _main.host.S
	var fast: float = 0.0
	for f in S.fighters:
		if not f.out:
			fast = maxf(fast, Vector2(f.vx, f.vy).length())
	var lost: float = float(S.world.structuresLost)
	var view: float = 0.0
	if not _main._ring[3].is_empty():
		view = _main._ring[3][_main._ring[3].size() - 1]
	var vp: RID = get_viewport().get_viewport_rid()
	_rows.append("%d,%d,%d,%d,%d,%.3f,%d,%d,%d,%d,%d,%d,%d,%d" % [S.tick, now - _last, _main.host.tick_usec, _main.host.fx_usec,
		int(RenderingServer.viewport_get_measured_render_time_cpu(vp) * 1000.0), view, int(RenderingServer.viewport_get_measured_render_time_gpu(vp) * 1000.0), int(fast), int(lost - _lost), S.horde.wave, int(S.fighters[0].x),
		_main.pane.planet._stub_live.size(), 1 if S.game.clash != null else 0, arm])
	_lost = lost
	_last = now


## The still picture: 60 frames to settle and 180 counted, first with no beams, then with two meeting.
func _still() -> void:
	var S = _main.host.S
	_main.host.paused = true
	_wait += 1
	if _wait == 241:
		# the class through the state's own script: named outright it makes this autoload compile the sim too early, and the copy does not start
		var c = S.get_script().get_script_constant_map()["Clash"].new()
		c.A = S.fighters[0]
		c.D = S.fighters[1]
		c.t0 = S.T - 0.8
		c.dur = 1.6
		S.game.clash = c
		_arm = 1
	var in_part: int = (_wait - 1) % 240
	if in_part < 60:
		_last = Time.get_ticks_usec()
	else:
		_row(1 + _arm)
	if _wait >= 480:
		S.game.clash = null
		_done()


func _done() -> void:
	_stage = 4
	var fl := FileAccess.open(_out, FileAccess.WRITE)
	fl.store_string("tick,wall_us,sim_us,fx_us,rcpu_us,view_ms,gpu_us,max_speed,falls,wave,x,open,clash,arm\n" + "\n".join(_rows) + "\n")
	fl.close()
	_pad.bots.clear()
	get_tree().quit()
