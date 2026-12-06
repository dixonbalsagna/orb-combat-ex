extends Node
## The press-to-picture probe for the exported desktop program (Performance and Platform, A-CONTROLS-08). It is loaded as an autoload by an override.cfg beside a COPY of the program (run-latency.mjs), the way
## the Deck bench is; nothing in the game changes. Without --ocx-latency on the command line this node removes itself and the game is the game.
## What it does: starts a match with player one human and player two idle, claims player one's slot with a pad press, then for each action presses it N times at random phases of the frame and records, per press,
## where the time goes. The presses are pad events (InputEventJoypadButton / InputEventJoypadMotion, device 0) handed to Input.parse_input_event: the game's own _input path, the same one a real pad's events take
## after the operating system and the driver. Every time is Time.get_ticks_usec() on this machine.
##   to_input   the press to the game's _input handling it (the wait for the next frame's input flush)
##   to_tick    the press to the sim tick whose state first differs (ticks and ms)
##   to_predraw the press to frame_pre_draw of the frame that ran that tick: the frame the renderer is handed
##   to_postdraw (a window only) the same to frame_post_draw: the frame drawn and submitted. Neither this nor to_predraw reaches the display: the operating system, the display's own refresh and the panel are not seen.
## Headless (nothing is drawn) the frame loop still runs at the paced rate, so the sim and the view update are timed; the draw is not. Pace: Engine.max_fps (60 default) stands in for the display's refresh.
## User arguments: --ocx-latency --ocx-out=<file> [--ocx-trials=24] [--ocx-pace=60] [--ocx-actions=guard,dash,strike,face] [--ocx-selftest (few trials)]
## The result file has no names, accounts or paths.

const SEED: int = 12345
const SETTLE_FRAMES: int = 70
const WATCH_S: float = 0.6
const HOLD_S: float = 0.09

var on: bool = false
var out_path: String = ""
var trials: int = 24
var pace: int = 60
var actions: PackedStringArray = ["guard", "dash", "strike"]
var main: Node = null
var _lines: Array = []
var _frame: int = 0
var _pre_us: Array = []        # per frame: [frame, t_us, ticks after the frame's process]
var _post_us: Dictionary = {}  # frame -> t_us
var _ticks: Array = []         # per sim tick: [tick, t_us, frame, snapshot]
var _inputs: Array = []        # per event the game handled: [t_us, frame, kind]
var _acks: Array = []          # per press_ack cue: [tick, t_us, text]
var _cues: Array = []          # per cue that answers a press before any state moves (press_ack, a lunge's crouch): [tick, t_us, kind]
var _running: bool = false
var _drawn: bool = false
var _why: String = ""


func _ready() -> void:
	var args: Dictionary = {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv: PackedStringArray = a.substr(2).split("=", true, 1)
			args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	on = args.has("ocx-latency") and args.has("ocx-out")
	if not on:
		set_process(false)
		queue_free()
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	out_path = String(args["ocx-out"])
	trials = int(args.get("ocx-trials", "24"))
	pace = int(args.get("ocx-pace", "60"))
	if args.has("ocx-selftest"):
		trials = 4
	if args.has("ocx-actions"):
		actions = String(args["ocx-actions"]).split(",")
	Engine.max_fps = pace
	_drawn = DisplayServer.get_name() != "headless"
	process_priority = 100000   # after the game's own _process in a frame: with no window the draw signals do not fire, so the end of the frame's processing stands in for "handed to the renderer"
	if _drawn:
		RenderingServer.frame_pre_draw.connect(_on_pre_draw)
		RenderingServer.frame_post_draw.connect(_on_post_draw)


func _on_pre_draw() -> void:
	_frame += 1
	_pre_us.append([_frame, Time.get_ticks_usec(), main.host.ticks if main != null and main.get("host") != null else -1])
	if _pre_us.size() > 4000:
		_pre_us = _pre_us.slice(2000)


func _on_post_draw() -> void:
	_post_us[_frame] = Time.get_ticks_usec()
	if _post_us.size() > 4000:
		_post_us.clear()


func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton or e is InputEventJoypadMotion:
		_inputs.append([Time.get_ticks_usec(), _frame, e.get_class()])
		if _inputs.size() > 2000:
			_inputs = _inputs.slice(1000)


func _process(_d: float) -> void:
	if not _drawn:
		_on_pre_draw()
	if _running:
		return
	if main == null:
		for s in get_tree().root.get_children():
			if s.get_script() != null and s.get_script().resource_path == "res://render/core/main.gd" and s.get("host") != null and s.get("ui_hud") != null:
				main = s
		return
	if main.host.loading() or not main._build_queue.is_empty() or main.ui_hud.is_loading() or main.boot != null:
		return
	if main.ui_hud.is_howto_open():
		main.ui_hud.hide_howto()
	_running = true
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in range(n):
		await get_tree().process_frame


func _snap() -> Array:
	var f = main.host.S.fighters[0]
	return [str(f.state), f.rush != null, f.act.queue.size(), f.act.guardSince, f.act.dodgeTick, snappedf(f.vx, 1.0)]


func _on_drained(events: Array, _lines2: Array) -> void:
	var host = main.host
	_ticks.append([host.ticks, Time.get_ticks_usec(), _frame, _snap()])
	for e in events:
		if str(e.type) == "cue" and str(e.kind) == "press_ack":
			_acks.append([host.ticks, Time.get_ticks_usec(), str(e.text)])
		if str(e.type) == "cue" and (str(e.kind) == "press_ack" or str(e.kind).begins_with("lunge")):
			_cues.append([host.ticks, Time.get_ticks_usec(), str(e.kind)])
	if _ticks.size() > 4000:
		_ticks = _ticks.slice(2000)


func _btn(index: int, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device = 0
	e.button_index = index
	e.pressed = down
	Input.parse_input_event(e)


func _axis(axis: int, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = 0
	e.axis = axis
	e.axis_value = v
	Input.parse_input_event(e)


## The press of one action and its release HOLD_S later (the strike: a flick right and back).
func _press(action: String) -> void:
	match action:
		"guard":
			_btn(JOY_BUTTON_LEFT_SHOULDER, true)
		"dash":
			_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
		"strike":
			_axis(JOY_AXIS_RIGHT_X, 1.0)
		"face":
			_btn(JOY_BUTTON_X, true)   # the light attack (west); south is "context"


func _release(action: String) -> void:
	match action:
		"guard":
			_btn(JOY_BUTTON_LEFT_SHOULDER, false)
		"dash":
			_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
		"strike":
			_axis(JOY_AXIS_RIGHT_X, 0.0)
		"face":
			_btn(JOY_BUTTON_X, false)


func _run() -> void:
	main.start_match(SEED, {"p1": false, "p2": false})
	await _frames(30)
	while main.host.loading() or not main._build_queue.is_empty():
		await _frames(5)
	if main.ui_hud.is_howto_open():
		main.ui_hud.hide_howto()
	main.host.drained.connect(_on_drained)
	await _frames(20)
	_btn(JOY_BUTTON_A, true)   # a throwaway press claims player one's slot (south: "context", no attack)
	await _frames(6)
	_btn(JOY_BUTTON_A, false)
	await _frames(SETTLE_FRAMES)
	_header()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	for action in actions:
		var rows: Array = []
		var bad: int = 0
		for n in range(trials):
			await _frames(SETTLE_FRAMES)
			var wait_us: int = int(rng.randf() * 1000000.0 / float(maxi(pace, 1)))   # a random phase of the frame
			var until: int = Time.get_ticks_usec() + wait_us
			while Time.get_ticks_usec() < until:
				await get_tree().process_frame
			var base: Array = _snap()
			var tick0: int = main.host.ticks
			var t0: int = Time.get_ticks_usec()
			var n_in: int = _inputs.size()
			var n_ack: int = _acks.size()
			var n_cue: int = _cues.size()
			_press(action)
			var t_rel: int = t0 + int(HOLD_S * 1000000.0)
			var released: bool = false
			var end_us: int = t0 + int(WATCH_S * 1000000.0)
			while Time.get_ticks_usec() < end_us:
				await get_tree().process_frame
				if not released and Time.get_ticks_usec() >= t_rel:
					_release(action)
					released = true
			if not released:
				_release(action)
			var row: Dictionary = _read(t0, tick0, base, n_in, n_ack, n_cue)
			if row.is_empty():
				bad += 1
			else:
				rows.append(row)
			await _frames(4)
		_report(action, rows, bad)
	_finish()


## One press's stages, or {} when no state change followed it.
func _read(t0: int, tick0: int, base: Array, n_in: int, n_ack: int, n_cue: int) -> Dictionary:
	var r: Dictionary = {}
	var t_in: int = -1
	var f_in: int = -1
	if _inputs.size() > n_in:
		t_in = int(_inputs[n_in][0])
		f_in = int(_inputs[n_in][1])
	var change = null
	for t in _ticks:
		if int(t[1]) >= t0 and str(t[3]) != str(base):
			change = t
			break
	if change == null or t_in < 0:
		var after: Array = _ticks.filter(func(t): return int(t[1]) >= t0)
		_why = "t_in %d, ticks after the press %d, first %s last %s, base %s" % [t_in, after.size(), str(after[0][3]) if after.size() > 0 else "-", str(after[after.size() - 1][3]) if after.size() > 0 else "-", str(base)]
		return r
	r["to_input_ms"] = float(t_in - t0) / 1000.0
	r["ticks"] = int(change[0]) - tick0
	r["to_tick_ms"] = float(int(change[1]) - t0) / 1000.0
	var pre_t: int = -1
	var fr: int = -1
	for p in _pre_us:
		if int(p[1]) >= int(change[1]):
			pre_t = int(p[1])
			fr = int(p[0])
			break
	if pre_t < 0:
		return {}
	r["to_predraw_ms"] = float(pre_t - t0) / 1000.0
	if _post_us.has(fr):
		r["to_postdraw_ms"] = float(int(_post_us[fr]) - t0) / 1000.0
	r["ack_ms"] = float(int(_acks[n_ack][1]) - t0) / 1000.0 if _acks.size() > n_ack else -1.0
	# the first answer: the first changed state, or the game's own cue for the press if that came sooner (a lunge crouches before anything in the state moves; Controls, docs/controls/strike-latency.md)
	var a_tick: int = int(change[0])
	var a_us: int = int(change[1])
	var a_by: String = "state"
	if _cues.size() > n_cue and int(_cues[n_cue][0]) <= a_tick:
		a_by = str(_cues[n_cue][2]) if int(_cues[n_cue][0]) < a_tick else "state and " + str(_cues[n_cue][2])
		a_tick = int(_cues[n_cue][0])
		a_us = mini(a_us, int(_cues[n_cue][1]))
	r["a_ticks"] = a_tick - tick0
	r["a_by"] = a_by
	r["to_answer_ms"] = float(a_us - t0) / 1000.0
	for p in _pre_us:
		if int(p[1]) >= a_us:
			r["to_answer_frame_ms"] = float(int(p[1]) - t0) / 1000.0
			break
	return r


func _pct(a: Array, p: float) -> float:
	var s: Array = a.duplicate()
	s.sort()
	return float(s[mini(s.size() - 1, maxi(0, int(ceil(p * s.size())) - 1))])


func _dist(a: Array) -> String:
	if a.is_empty():
		return "-"
	var sum: float = 0.0
	for x in a:
		sum += float(x)
	return "%.1f / %.1f / %.1f / %.1f" % [sum / a.size(), _pct(a, 0.5), _pct(a, 0.95), float(a.max())]


func _report(action: String, rows: Array, bad: int) -> void:
	var key := func(k: String) -> Array: return rows.filter(func(r): return r.has(k) and float(r[k]) >= 0.0).map(func(r): return r[k])
	var frame_ms: float = 1000.0 / float(maxi(pace, 1))
	# The presses are given at a frame boundary, so each waits one whole frame for the input flush. A real press lands at a random moment and waits 0 to one frame: from the game's input handling on, every stage
	# is the same; the wait is replaced by a random one (the same generator every run).
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	var from_in := func(k: String) -> Array: return rows.filter(func(r): return r.has(k) and float(r[k]) >= 0.0).map(func(r): return float(r[k]) - float(r["to_input_ms"]))
	var real := func(k: String) -> Array: return from_in.call(k).map(func(x): return x + rng.randf() * frame_ms)
	_lines.append("")
	_lines.append("== %s: %d presses with a change, %d with none ==" % [action, rows.size(), bad])
	if not rows.is_empty():
		var by: Dictionary = {}
		for r in rows:
			by[r.a_by] = int(by.get(r.a_by, 0)) + 1
		_lines.append("FIRST ANSWER (the state changes, or the game's own cue for the press): ticks %d / %d / %d (min / median / max); by %s" % [int(rows.map(func(r): return r.a_ticks).min()), int(_pct(rows.map(func(r): return r.a_ticks), 0.5)), int(rows.map(func(r): return r.a_ticks).max()), str(by)])
		_lines.append("  the game's input handling to the first answer's frame, handed on (mean / median / 95th / worst ms): %s" % _dist(from_in.call("to_answer_frame_ms")))
		_lines.append("  a real press at a random moment to the first answer's frame, handed on: %s" % _dist(real.call("to_answer_frame_ms")))
	_lines.append("sim ticks from the game's input handling to the first changed state: %s (min / median / max)" % ("-" if rows.is_empty() else "%d / %d / %d" % [int(rows.map(func(r): return r.ticks).min()), int(_pct(rows.map(func(r): return r.ticks), 0.5)), int(rows.map(func(r): return r.ticks).max())]))
	_lines.append("ms, mean / median / 95th / worst:")
	_lines.append("  the game's input handling to the first changed tick: %s" % _dist(from_in.call("to_tick_ms")))
	_lines.append("  the game's input handling to that tick's frame, handed on: %s" % _dist(from_in.call("to_predraw_ms")))
	if _drawn:
		_lines.append("  the game's input handling to that frame drawn and submitted: %s" % _dist(from_in.call("to_postdraw_ms")))
	_lines.append("  the game's input handling to its own press mark (press_ack cue): %s" % _dist(from_in.call("ack_ms")))
	_lines.append("  a real press at a random moment (adds the wait for the next input flush, 0 to %.1f ms):" % frame_ms)
	_lines.append("    press to the first changed tick: %s" % _dist(real.call("to_tick_ms")))
	_lines.append("    press to that tick's frame, handed on: %s" % _dist(real.call("to_predraw_ms")))
	if _drawn:
		_lines.append("    press to that frame drawn and submitted: %s" % _dist(real.call("to_postdraw_ms")))
	if rows.is_empty() or OS.get_cmdline_user_args().has("--ocx-debug"):
		var hub = main.host.hub
		_lines.append("  (debug, last miss: %s)" % _why)
		_lines.append("  (debug: events seen %d, ticks seen %d, state %s, started %s, paused %s, intro %s, slots %s claimed %s humans %s)" % [_inputs.size(), _ticks.size(), str(_snap()), str(main.started), str(main.host.paused), str(main.host.intro_running()), str(hub.slot_pad), str(hub.claimed), str(hub.humans)])


func _header() -> void:
	var info: Dictionary = {}
	if FileAccess.file_exists("res://build_info.json"):
		var v = JSON.parse_string(FileAccess.get_file_as_string("res://build_info.json"))
		if v is Dictionary:
			info = v
	_lines.append("Orb Combat EX press-to-picture probe (A-CONTROLS-08)")
	_lines.append("build: %s %s %s" % [str(info.get("version", "")), str(info.get("commit", "unknown")).substr(0, 10), str(info.get("date", ""))])
	_lines.append("day: %s" % Time.get_date_string_from_system())
	_lines.append("system: %s %s" % [OS.get_name(), OS.get_version()])
	_lines.append("display: %s%s" % [DisplayServer.get_name(), "" if _drawn else " (nothing is drawn: the draw and the display are not timed)"])
	_lines.append("processor: %s, %d threads" % [OS.get_processor_name(), OS.get_processor_count()])
	_lines.append("graphics: %s, %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_method()])
	_lines.append("frame pace: %d a second (Engine.max_fps; stands in for the display's refresh)" % pace)
	_lines.append("how: pad events (device 0) given to Input.parse_input_event, player one human, player two idle, seed %d, %d presses per action at random frame phases, %.2f s held" % [SEED, trials, HOLD_S])


func _finish() -> void:
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(PackedStringArray(_lines)) + "\n")
		f.close()
	print("OCXLATENCY done")
	get_tree().quit()
