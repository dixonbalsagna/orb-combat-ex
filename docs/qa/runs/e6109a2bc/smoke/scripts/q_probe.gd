extends Node
## QA smoke of the built desktop program (EP, 2026-12-13). Scratch only: an autoload named by an override.cfg beside an unzipped COPY of the build. The exe and its pack are untouched.
## It presses simulated pad buttons (InputEventJoypadButton / Motion, devices 0 and 1) and reads the game; it never writes the sim. Headless only, and only in a scratch data folder.
## After "--": --q-case=solo|two|ai|again --q-token=<part the user data dir must hold> --q-keys=<keys.json>

var _case: String = ""
var _token: String = ""
var _keys_file: String = ""
var _main: Node = null
var _ui = null
var _t0: int = 0
var _last_usec: int = 0
var _last_cat: String = "boot"
var _worst: Dictionary = {}      # category -> [ms, note]
var _over33: int = 0
var _over100: int = 0
var _play_frames: int = 0
var _bots: Array = []            # seats driven now
var _bot_state: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var _frame: int = 0
var _watch: Dictionary = {}      # plate / hint watch of the running match
var _done: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--q-case="):
			_case = a.substr(9)
		elif a.begins_with("--q-token="):
			_token = a.substr(10)
		elif a.begins_with("--q-keys="):
			_keys_file = a.substr(9)
	var udir: String = OS.get_user_data_dir()
	if DisplayServer.get_name() != "headless" or _token == "" or not udir.contains(_token):
		print("Q refused display=%s scratch=%s" % [DisplayServer.get_name(), str(_token != "" and udir.contains(_token))])
		_done = true
		get_tree().quit(2)
		return
	print("Q start case=%s data_in_scratch=true" % _case)
	Engine.set_meta("report_logs_headless", true)   # a headless run keeps no run marker or report logs unless a probe asks; a player's run does
	_rng.seed = 7
	get_window().size = Vector2i(1280, 720)
	_t0 = Time.get_ticks_msec()
	_run.call_deferred()


# ------------------------------------------------------------------ frame clock

func _cat() -> String:
	if _main == null:
		return "boot"
	var h = _main.host
	if h == null or h.S == null or h.match_job != null or h.load_job != null:
		return "loading"
	if _ui.is_start_menu_open() or _ui.is_pause_menu_open() or bool(h.paused):
		return "menu"
	return "play"


func _process(_d: float) -> void:
	_frame += 1
	if _done:
		return
	var us: int = Time.get_ticks_usec()
	var cat: String = _cat()
	if _last_usec > 0:
		var ms: float = (us - _last_usec) / 1000.0
		var c: String = _last_cat
		if cat == "loading" or _last_cat == "loading":
			c = "loading"
		elif _last_cat == "boot":
			c = "boot"
		if not _worst.has(c) or ms > float(_worst[c][0]):
			_worst[c] = [ms, _where()]
		if c == "play":
			_play_frames += 1
			if ms > 33.4:
				_over33 += 1
			if ms > 100.0:
				_over100 += 1
				print("Q slow %.0fms %s" % [ms, _where()])
	_last_usec = us
	_last_cat = cat
	if _main != null and cat == "play":
		for s in _bots:
			_bot(int(s))
	_watch_hud()


func _where() -> String:
	if _main == null or _main.host == null or _main.host.S == null:
		return "-"
	var S = _main.host.S
	var w: String = ""
	if S.hordeOn and S.horde != null:
		w = " wave=%d" % int(S.horde.wave)
	return "T=%.1f tick=%d%s" % [float(S.T), int(_main.host.ticks), w]


# ------------------------------------------------------------------ input

func _press(dev: int, button: int, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device = dev
	e.button_index = button
	e.pressed = down
	Input.parse_input_event(e)


func _axis(dev: int, axis: int, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = dev
	e.axis = axis
	e.axis_value = v
	Input.parse_input_event(e)


func _frames(n: int) -> void:
	for i in range(n):
		await get_tree().process_frame


func _tap(button: int, dev: int = 0) -> void:
	_press(dev, button, true)
	await _frames(3)
	_press(dev, button, false)
	await _frames(9)


## The bot: flies at its target, presses light 60%, heavy 20%, special 20% about four times a second, guards half the wind-ups aimed at it.
func _bot(s: int) -> void:
	var h = _main.host
	var S = h.S
	if S.fighters.size() < 2:
		return
	var st: Dictionary = _bot_state.get(s, {"next": 0, "held": [], "guard": false, "seen": {}, "mx": 0.0, "my": 0.0})
	_bot_state[s] = st
	for i in range(st.held.size() - 1, -1, -1):
		if _frame >= int(st.held[i][1]):
			_press(s, int(st.held[i][0]), false)
			st.held.remove_at(i)
	var me = S.fighters[s]
	if me.out:
		return
	var T = null
	var guard: bool = false
	if S.hordeOn:
		var k: int = int(S.horde.mark[s])
		if k >= SimHorde.seats and k < SimHorde.placeEnd() and k < S.fighters.size() and not S.fighters[k].out and S.fighters[k].hd.phase != 6:
			T = S.fighters[k]
		var bd: float = INF
		for j in range(SimHorde.seats, mini(SimHorde.placeEnd(), S.fighters.size())):
			var f = S.fighters[j]
			if f.out or f.hd.phase == 6:
				continue
			if T == null or k < SimHorde.seats:
				var d: float = DirBands.dist(me, f)
				if d < bd:
					bd = d
					T = f
			if f.hd.phase == 3 and int(S.horde.mark[j]) == s:
				var key: int = j * 1000003 + int(f.hd.at)
				if not st.seen.has(key):
					st.seen[key] = _rng.randf() < 0.5
				var due: int = int(f.hd.at) - int(S.tick)
				if st.seen[key] and due <= 10 and due >= -2:
					guard = true
	else:
		T = S.fighters[1 - s]
	var mx: float = 0.0
	var my: float = 0.0
	if T != null:
		var dx: float = SimWrap.sdx(me.x, T.x)
		var dy: float = T.y - me.y
		if absf(dx) > 140.0:
			mx = 1.0 if dx > 0.0 else -1.0
		if absf(dy) > 80.0:
			my = -1.0 if dy > 0.0 else 1.0   # the pad's up is negative
	if mx != float(st.mx):
		st.mx = mx
		_axis(s, JOY_AXIS_LEFT_X, mx)
	if my != float(st.my):
		st.my = my
		_axis(s, JOY_AXIS_LEFT_Y, my)
	if guard != bool(st.guard):
		st.guard = guard
		_press(s, JOY_BUTTON_LEFT_SHOULDER, guard)
	if not guard and _frame >= int(st.next):
		st.next = _frame + 15 + _rng.randi_range(0, 3)
		var u: float = _rng.randf()
		var b: int = JOY_BUTTON_X if u < 0.6 else (JOY_BUTTON_Y if u < 0.8 else JOY_BUTTON_B)
		_press(s, b, true)
		st.held.append([b, _frame + 3])


func _bots_off() -> void:
	for s in _bots:
		var st: Dictionary = _bot_state.get(int(s), {})
		if st.is_empty():
			continue
		for hd in st.held:
			_press(int(s), int(hd[0]), false)
		_press(int(s), JOY_BUTTON_LEFT_SHOULDER, false)
		_axis(int(s), JOY_AXIS_LEFT_X, 0.0)
		_axis(int(s), JOY_AXIS_LEFT_Y, 0.0)
	_bot_state.clear()
	_bots = []


# ------------------------------------------------------------------ HUD watch

func _watch_start(tag: String) -> void:
	_watch = {"tag": tag, "frames": 0, "plate": [0, 0], "hints": [0, 0], "first_plate": [-1.0, -1.0], "first_hint": [-1.0, -1.0], "in_at": [-1.0, -1.0], "note": {}, "lastT": 0.0}


func _watch_hud() -> void:
	if _watch.is_empty() or _main == null or _cat() != "play":
		return
	var S = _main.host.S
	if S.fighters.size() < 2 or float(S.T) > 3600.0:
		return
	_watch.frames += 1
	var t: float = float(S.T)
	for k in range(2):
		if not S.fighters[k].out and float(_watch.in_at[k]) < 0.0:
			_watch.in_at[k] = snappedf(t, 0.01)
		if _ui._l_plate[k].sig != null:
			_watch.plate[k] += 1
			if float(_watch.first_plate[k]) < 0.0:
				_watch.first_plate[k] = snappedf(t, 0.01)
		if _ui._l_hints[k].sig != null:
			_watch.hints[k] += 1
			if float(_watch.first_hint[k]) < 0.0:
				_watch.first_hint[k] = snappedf(t, 0.01)
	var n: String = str(_ui.join_note())
	if n != "":
		_watch.note[n] = int(_watch.note.get(n, 0)) + 1


func _watch_end() -> void:
	if not _watch.is_empty():
		print("Q watch " + JSON.stringify(_watch))
	_watch = {}


# ------------------------------------------------------------------ menus

func _menu_rows() -> Array:
	return _ui._menu_rows()


func _pause_ids() -> Array:
	return UiPause.ids(bool(_ui._pm_confirm), _ui._humans() >= 2, bool(_ui._pm_over), bool(_ui._pm_quit))


## Who the HUD counts as a person, and what the pause card draws (the HUD's own list).
func _people() -> String:
	var ai: Array = []
	for m in _ui.hub.models:
		ai.append(bool(m.ai))
	return "humans=%d model_ai=%s drawn=%s" % [int(_ui._humans()), str(ai), str(_ui._pm_ids())]


func _lit() -> String:
	if _ui.is_start_menu_open():
		var rows: Array = _menu_rows()
		return "" if rows.is_empty() else str(rows[clampi(int(_ui._menu_focus), 0, rows.size() - 1)])
	if _ui.is_pause_menu_open():
		var ids: Array = _pause_ids()
		return str(ids[clampi(int(_ui.pause_menu_focus()), 0, ids.size() - 1)])
	return ""


## Light `want` in the open start-menu page with the d-pad and press A.
func _choose(want: String) -> bool:
	for i in range(40):
		var rows: Array = _menu_rows()
		var at: int = rows.find(want)
		if at < 0:
			print("Q FAIL no row %s in %s" % [want, str(rows)])
			return false
		if at == int(_ui._menu_focus):
			await _tap(JOY_BUTTON_A)
			return true
		var fwd: int = (at - int(_ui._menu_focus) + rows.size()) % rows.size()
		await _tap(JOY_BUTTON_DPAD_DOWN if fwd <= rows.size() - fwd else JOY_BUTTON_DPAD_UP)
	print("Q FAIL could not light %s" % want)
	return false


## The same in the pause or match-over list (columns: ask UiPause where each d-pad press goes).
func _choose_pause(want: String) -> bool:
	for i in range(40):
		if not _ui.is_pause_menu_open():
			print("Q FAIL pause list closed while looking for %s" % want)
			return false
		var ids: Array = _pause_ids()
		var goal: int = ids.find(want)
		if goal < 0:
			print("Q FAIL no entry %s in %s" % [want, str(ids)])
			return false
		var from: int = clampi(int(_ui.pause_menu_focus()), 0, ids.size() - 1)
		if from == goal:
			await _tap(JOY_BUTTON_A)
			return true
		var p: Dictionary = _ui.pause_menu_plan()
		var dirs: Array = [[0, 1, JOY_BUTTON_DPAD_DOWN], [0, -1, JOY_BUTTON_DPAD_UP], [1, 0, JOY_BUTTON_DPAD_RIGHT], [-1, 0, JOY_BUTTON_DPAD_LEFT]]
		var first: Dictionary = {from: -1}
		var todo: Array = [from]
		while not todo.is_empty():
			var at: int = todo.pop_front()
			for d in dirs:
				var to: int = UiPause.moved(p, at, d[0], d[1])
				if to == at or first.has(to):
					continue
				first[to] = d[2] if at == from else first[at]
				todo.append(to)
		if not first.has(goal):
			print("Q FAIL no d-pad route to %s" % want)
			return false
		await _tap(int(first[goal]))
	print("Q FAIL could not light %s" % want)
	return false


func _until(cond: Callable, secs: float) -> bool:
	var t: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < secs * 1000.0:
		if cond.call():
			return true
		await get_tree().process_frame
	return false


func _ready_match() -> bool:
	var h = _main.host
	return h != null and h.S != null and h.match_job == null and h.load_job == null and h.S.fighters.size() >= 2


func _close_howto() -> void:
	if bool(_ui._howto_open):
		print("Q howto card shown; closing with B")
		await _tap(JOY_BUTTON_B)


func _open_modes_list() -> bool:
	for i in range(12):
		await _close_howto()
		if _ui.is_start_menu_open():
			return str(_ui._menu_page) == "modes"
		if _ui.is_pause_menu_open():
			if not await _choose_pause("menu"):
				return false
			await _frames(20)
		else:
			await _tap(JOY_BUTTON_START)
			await _frames(10)
	print("Q FAIL never reached the list of modes")
	return false


## Mode row -> setup page -> Start -> a new match ready. Nothing on the setup page is changed unless `easy`.
func _start_mode(mode: String, easy: bool) -> bool:
	if not await _open_modes_list():
		return false
	print("Q modes_list rows=%s" % str(_menu_rows()))
	if not await _choose(mode):
		return false
	if str(_ui._menu_page) != "setup":
		print("Q FAIL %s did not open a setup page (page %s)" % [mode, str(_ui._menu_page)])
		return false
	var cfg: Dictionary = _ui._menu_cfg
	print("Q setup_page mode=%s rows=%s players=%s p1=%s ai_level=%s intros=%s" % [mode, str(_menu_rows()), str(cfg.get("players")), str(cfg.get("p1")), str(cfg.get("ai_level")), str(cfg.get("intros"))])
	if easy:
		for i in range(4):
			if str(_ui._menu_cfg.get("ai_level")) == "easy":
				break
			var rows: Array = _menu_rows()
			var at: int = rows.find("ai")
			for j in range(30):
				if int(_ui._menu_focus) == at:
					break
				await _tap(JOY_BUTTON_DPAD_DOWN)
			await _tap(JOY_BUTTON_DPAD_LEFT)
		print("Q setup ai_level now %s" % str(_ui._menu_cfg.get("ai_level")))
	var at_p1: int = _menu_rows().find("p1")
	for j in range(30):
		if int(_ui._menu_focus) == at_p1:
			break
		await _tap(JOY_BUTTON_DPAD_DOWN)
	await _tap(JOY_BUTTON_DPAD_RIGHT)
	print("Q setup p1 now %s" % str(_ui._menu_cfg.get("p1")))
	var old: Array = _mark()
	var t_press: int = Time.get_ticks_msec()
	if not await _choose("start"):
		return false
	var ok: bool = await _until(func(): return not _ui.is_start_menu_open() and _ready_match() and _is_new(old), 90.0)
	if not ok:
		print("Q FAIL %s: no new match 90 s after Start" % mode)
		return false
	_give_pad_one()
	var S = _main.host.S
	print("Q match mode=%s load_ms=%d seed=%s hordeOn=%s bodies=%d p1_ai=%s p2_ai=%s p2_out=%s" % [mode, Time.get_ticks_msec() - t_press, str(_main.host.seed), str(S.hordeOn), S.fighters.size(), str(S.fighters[0].ai != null), str(S.fighters[1].ai != null), str(S.fighters[1].out)])
	return true


## The match now on screen: the sim object, its host tick count and its seed. A new match restarts the count (the host may keep the same object).
func _mark() -> Array:
	return [_main.host.S, int(_main.host.ticks), _main.host.seed]


func _is_new(m: Array) -> bool:
	return _main.host.S != m[0] or int(_main.host.ticks) < int(m[1]) or _main.host.seed != m[2]


## No controller is connected to a headless run, so the game leaves player one on the keyboard and a first pad press would JOIN AS PLAYER TWO. With a controller plugged in the game itself
## gives it to player one (main.gd _on_menu_started: slot_device "pad", slot_pad, claimed). The probe sets those three input-layer fields the same way; it writes nothing to the match.
func _give_pad_one() -> void:
	_main.host.hub.slot_device[0] = "pad"
	_main.host.hub.slot_pad[0] = 0
	_main.host.hub.claimed[0] = true


func _seats() -> String:
	var S = _main.host.S
	var h = _main.host.hub
	return "p1_ai=%s p2_ai=%s p1_out=%s p2_out=%s devices=%s claimed=%s" % [str(S.fighters[0].ai != null), str(S.fighters[1].ai != null), str(S.fighters[0].out), str(S.fighters[1].out), str([h.slot_device[0], h.slot_device[1]]), str([h.claimed[0], h.claimed[1]])]


func _ended() -> bool:
	return _ready_match() and SimCore.ended(_main.host.S)


## Play to the end of the match or `cap` seconds of clock; prints each new wave.
func _play_to_end(cap: float, stop_wave: int = 0) -> String:
	var t: int = Time.get_ticks_msec()
	var wave: int = 0
	var paused_since: int = 0
	while true:
		await get_tree().process_frame
		var el: float = (Time.get_ticks_msec() - t) / 1000.0
		if _ended():
			return "ended"
		if el > cap:
			return "cap"
		if _ready_match():
			var S = _main.host.S
			if S.hordeOn and int(S.horde.wave) != wave:
				wave = int(S.horde.wave)
				print("Q wave %d at %.0f s felled=%d hp=%s downs=%s p2_out=%s" % [wave, el, int(S.horde.felled), str([snappedf(S.fighters[0].hp, 1), snappedf(S.fighters[1].hp, 1)]), str([S.fighters[0].hd.downs, S.fighters[1].hd.downs]), str(S.fighters[1].out)])
				if stop_wave > 0 and wave >= stop_wave:
					return "wave"
		await _close_howto()
		# the game must not pause itself under a player who is pressing buttons
		if _ui.is_pause_menu_open() and not bool(_ui._pm_over) and not _ended():
			if paused_since == 0:
				paused_since = Time.get_ticks_msec()
				print("Q unasked pause list at %.0f s: %s" % [el, str(_pause_ids())])
			elif Time.get_ticks_msec() - paused_since > 3000:
				await _choose_pause("resume")
				paused_since = 0
	return ""


func _result(tag: String, how: String) -> void:
	var S = _main.host.S
	var line: String = "Q result %s how=%s T=%.1f ticks=%d" % [tag, how, float(S.T), int(_main.host.ticks)]
	if S.hordeOn:
		line += " wave=%d felled=%d horde_t=%.1f over=%s hp=%s downs=%s head='%s' line='%s'" % [int(S.horde.wave), int(S.horde.felled), float(S.horde.t) / 60.0, str(S.horde.over), str([snappedf(S.fighters[0].hp, 1), snappedf(S.fighters[1].hp, 1)]), str([S.fighters[0].hd.downs, S.fighters[1].hd.downs]), str(_ui.hub.horde_head()), str(_ui.hub.horde_line())]
	else:
		line += " ko=%s no_contest=%s winner=%d" % [str(S.game.ko != null), str(_ui.hub.no_contest), int(_ui.hub.winner)]
	print(line)


## Wait for the match-over list, then "Save this match".
func _over_and_save() -> bool:
	if not await _until(func(): return _ui.is_pause_menu_open() and bool(_ui._pm_over), 40.0):
		print("Q FAIL no match-over list 40 s after the end")
		return false
	await _frames(60)
	var ids: Array = _pause_ids()
	print("Q over_list %s" % str(ids))
	if ids.has("save"):
		if not await _choose_pause("save"):
			return false
		await _frames(60)
		print("Q save_status '%s'" % str(_ui._save_status))
	else:
		print("Q no 'save' entry on the match-over list")
	return true


func _quit_from_list() -> void:
	if not await _choose("quit"):
		_finish(1)
		return
	print("Q quit_question rows=%s lit=%s" % [str(_menu_rows()), _lit()])
	_report()
	if not await _choose("quit_yes"):
		_finish(1)
		return
	await _frames(600)
	print("Q FAIL did not close within 10 s of Close the game")
	_finish(1)


func _quit_mid_match() -> void:
	_bots_off()
	await _frames(5)
	await _tap(JOY_BUTTON_START)
	if not await _until(func(): return _ui.is_pause_menu_open(), 5.0):
		print("Q FAIL Start did not open the pause list mid-match")
		_finish(1)
		return
	print("Q pause_list mid-match %s %s" % [str(_pause_ids()), _people()])
	if not await _choose_pause("quit"):
		_finish(1)
		return
	print("Q quit_question %s lit=%s" % [str(_pause_ids()), _lit()])
	_report()
	if not await _choose_pause("quit_yes"):
		_finish(1)
		return
	await _frames(600)
	print("Q FAIL did not close within 10 s of Close the game")
	_finish(1)


func _report() -> void:
	var w: Dictionary = {}
	for k in _worst:
		w[k] = [snappedf(float(_worst[k][0]), 0.1), _worst[k][1]]
	print("Q frames worst=%s play_frames=%d over33=%d over100=%d" % [JSON.stringify(w), _play_frames, _over33, _over100])


func _finish(code: int) -> void:
	_done = true
	_report()
	print("Q end code=%d" % code)
	get_tree().quit(code)


func _check_switches() -> void:
	if _keys_file == "":
		return
	var list = JSON.parse_string(FileAccess.get_file_as_string(_keys_file))
	var wrong: int = 0
	for k in list.keys:
		var v = JSON.parse_string(FileAccess.get_file_as_string("res://" + str(k.file)))
		for p in k.path:
			v = v.get(p) if v is Dictionary else (v[int(p)] if v is Array else null)
		if JSON.stringify(v) != JSON.stringify(k.to):
			wrong += 1
			print("Q switch WRONG %s %s %s is %s want %s" % [k.id, k.file, str(k.path), JSON.stringify(v), JSON.stringify(k.to)])
	print("Q switches rows=%d keys=%d wrong=%d (read from the program's own pack)" % [int(list.rows), list.keys.size(), wrong])


# ------------------------------------------------------------------ the cases

func _run() -> void:
	if not await _until(func(): return get_tree().current_scene != null and "host" in get_tree().current_scene and get_tree().current_scene.ui_hud != null, 120.0):
		print("Q FAIL no main scene in 120 s")
		_finish(3)
		return
	_main = get_tree().current_scene
	_ui = _main.ui_hud
	print("Q main after %d ms" % (Time.get_ticks_msec() - _t0))
	if not await _until(func(): return _ready_match(), 120.0):
		print("Q FAIL no boot match in 120 s")
		_finish(3)
		return
	await _frames(180)
	print("Q boot_state T=%.2f ticks=%d paused=%s howto=%s start_menu=%s pause=%s notice=%s" % [float(_main.host.S.T), int(_main.host.ticks), str(_main.host.paused), str(_ui._howto_open), str(_ui.is_start_menu_open()), str(_ui.is_pause_menu_open()), str(_ui._notice_open)])
	await _close_howto()
	print("Q booted after %d ms, window=%s hud_screen=%s" % [Time.get_ticks_msec() - _t0, str(get_window().size), str(_ui.layout.vp)])
	_check_switches()
	await call("_case_" + _case)


## Pile-On, one player, to the end of the run; Save this match; Main menu; Quit from the menu.
func _case_solo() -> void:
	if not await _start_mode("horde", false):
		return _finish(1)
	_watch_start("solo")
	_bots = [0]
	await _play_to_end(300.0, 2)
	_bots_off()
	await _tap(JOY_BUTTON_START)
	await _until(func(): return _ui.is_pause_menu_open(), 5.0)
	await _frames(30)
	print("Q pause_list one-player pile-on %s" % _people())
	await _choose_pause("resume")
	_bots = [0]
	var how: String = await _play_to_end(900.0)
	_result("solo", how)
	_watch_end()
	_bots_off()
	if how == "ended" and await _over_and_save():
		if not await _choose_pause("menu"):
			return _finish(1)
		await _frames(30)
	elif not await _open_modes_list():
		return _finish(1)
	await _quit_from_list()


## Pile-On, two on one PC: start as one, player two presses in on a second pad; to the end; Play again (both in from the first tick); quit mid-match.
func _case_two() -> void:
	if not await _start_mode("horde", false):
		return _finish(1)
	_bots = [0]
	await _until(func(): return _ready_match() and int(_main.host.S.horde.wave) >= 1, 60.0)
	await _frames(90)
	var S = _main.host.S
	print("Q seats before_join %s" % _seats())
	print("Q before_join joinable=%s p2_out=%s join_due=%s plate2=%s hint2=%s" % [str(_main.host.hub.joinable()), str(S.fighters[1].out), str(_ui.join_due()), str(_ui._l_plate[1].sig != null), str(_ui._l_hints[1].sig != null)])
	_watch_start("join")
	var t_join: float = float(S.T)
	await _tap(JOY_BUTTON_A, 1)
	var joined: bool = await _until(func(): return _ready_match() and not _main.host.S.fighters[1].out and _main.host.S.fighters[1].ai == null, 10.0)
	print("Q join pressed_at_T=%.2f joined=%s now_T=%.2f" % [t_join, str(joined), float(_main.host.S.T)])
	if not joined:
		print("Q FAIL player two did not join")
		return _finish(1)
	print("Q seats after_join %s" % _seats())
	_bots = [0, 1]
	await _frames(600)
	_watch_end()
	_watch_start("first_run")
	var how: String = await _play_to_end(900.0)
	_result("two", how)
	_watch_end()
	_bots_off()
	if how == "ended":
		if not await _over_and_save():
			return _finish(1)
		var old: Array = _mark()
		if not await _choose_pause("again"):
			return _finish(1)
		if not await _until(func(): return not _ui.is_pause_menu_open() and _ready_match() and _is_new(old), 90.0):
			print("Q FAIL Play again began no new match")
			return _finish(1)
		_give_pad_one()
		S = _main.host.S
		print("Q again at_start hordeOn=%s %s" % [str(S.hordeOn), _seats()])
		_watch_start("play_again")
		_bots = [0]
		await _frames(600)
		print("Q again after_10s_player_two_not_pressing %s plate2=%s hint2=%s join_due=%s" % [_seats(), str(_ui._l_plate[1].sig != null), str(_ui._l_hints[1].sig != null), str(_ui.join_due())])
		_watch_end()
		S = _main.host.S
		if S.fighters[1].out or S.fighters[1].ai != null:
			_watch_start("rejoin")
			await _tap(JOY_BUTTON_A, 1)
			await _until(func(): return not _main.host.S.fighters[1].out and _main.host.S.fighters[1].ai == null, 10.0)
			print("Q again rejoin %s" % _seats())
			await _frames(300)
			_watch_end()
		_bots = [0, 1]
		await _play_to_end(150.0, 2)
		var k := InputEventKey.new()
		k.keycode = KEY_F9
		k.physical_keycode = KEY_F9
		k.pressed = true
		Input.parse_input_event(k)
		await _frames(30)
		var u := InputEventKey.new()
		u.keycode = KEY_F9
		u.physical_keycode = KEY_F9
		Input.parse_input_event(u)
		print("Q report_key F9 pressed mid-match")
	await _quit_mid_match()


## One match against the computer at its default level, to its end; Save this match; Main menu; Quit from the menu.
func _case_ai() -> void:
	if not await _start_mode("solo", false):
		return _finish(1)
	_watch_start("ai")
	_bots = [0]
	var how: String = await _play_to_end(900.0)
	_result("ai", how)
	_watch_end()
	_bots_off()
	if how == "ended" and await _over_and_save():
		if not await _choose_pause("menu"):
			return _finish(1)
		await _frames(30)
	elif not await _open_modes_list():
		return _finish(1)
	await _quit_from_list()


## A second start on the same data folder: set the computer to Easy (a change to remember), 20 s of play, quit mid-match. Run twice: the second reads it back.
func _case_again() -> void:
	if not await _start_mode("solo", true):
		return _finish(1)
	_bots = [0]
	await _frames(1200)
	await _quit_mid_match()


## Is the game's log copied beside a saved report? Start a match, press F9 (the report key), and read what the game itself sees.
func _case_logs() -> void:
	if not await _start_mode("solo", false):
		return _finish(1)
	_bots = [0]
	await _frames(900)
	for down in [true, false]:
		var k := InputEventKey.new()
		k.keycode = KEY_F9
		k.physical_keycode = KEY_F9
		k.pressed = down
		Input.parse_input_event(k)
		await _frames(30)
	_logs_now("after_F9")
	printerr("Q one line on the error stream, which the engine flushes to its log")
	await _frames(10)
	print("Q log_len_after_an_error_line=%d" % FileAccess.get_file_as_string("user://logs/godot.log").length())
	print("Q copy_into again wrote %s" % str(UiReportLogs.copy_into()))
	_logs_now("after_second_copy")
	await _quit_mid_match()


func _logs_now(tag: String) -> void:
	var sizes: Array = []
	for n in DirAccess.get_files_at("user://reports"):
		sizes.append([n, FileAccess.get_file_as_string("user://reports/" + n).length()])
	print("Q logs %s active=%s log_len=%d reports=%s" % [tag, str(UiReportLogs.active()), FileAccess.get_file_as_string("user://logs/godot.log").length(), str(sizes)])
