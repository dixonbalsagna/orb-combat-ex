extends Node
## The mode smoke's probe (qa/smoke/modes.mjs; EP brief 2026-12-01, X-05). Scratch only: it is NEVER in the game or in a package that leaves this PC. The harness copies it beside the unpacked package
## and names it in an override.cfg there, so the shipped program and its pck are exactly the ones a player gets; only this autoload is added, from outside (the way qa/soak/soak_probe.gd is).
## What it does, for every mode the menu's own list calls ready (ui/data/modes.json through UiModes): the way a person with a controller would, with pad events and nothing else on the menus:
##   1. open the list of modes (the pause list's Main menu: a headless run never raises the first screen by itself, UiHud.notice_auto_allowed),
##   2. light the mode on the list and press A, check the setup page opened, set the computer to Easy and the intros off, light "I understand, start" and press A,
##   3. check the match began (the right number of people, a fight with ticks moving), play it with the keys of that mode's layout until it has a result (a KO, or a no contest, or the time given),
##   4. at the result, light Play again in the match-over list and press A: a new match must begin; play it for a few seconds,
##   5. pause, light Main menu, press A: the list of modes must be back (this is "left").
## Then every mode the list calls Coming gets one press of A on its row, which must leave the list where it was. Last, Quit: light it, press A, light "Close the game", press A: the program must end by itself.
## It reads the game and presses its buttons; it never writes the sim. Lines printed: "SMOKE step <mode> <step> ok|FAIL <detail>", "SMOKE mode <id> ..." and one "SMOKE_JSON {...}" at the end.
## Options after "--": --smoke-speed=6 (the game's clock factor while a match plays: 1 is real time, the host takes at most 6 ticks a frame at 60 frames a second), --smoke-play-wall=900 (seconds a match may take
## before that mode fails), --smoke-modes=solo,versus (only these; default every ready mode), --smoke-step-wall=60 (seconds any one menu step may take).

const BTN_A := JOY_BUTTON_A
const BTN_START := JOY_BUTTON_START
const FRAMES_DOWN := 3         # frames a pad button is held
const FRAMES_AFTER := 8        # frames the probe waits after a press before it looks again (the menu's own layers rebuild)

var speed: float = 6.0
var play_wall: float = 900.0
var step_wall: float = 60.0
var only: Array = []

## The guard (Legal RL-341): the probe presses buttons, "I understand, start" among them, so it does nothing at all unless the engine's own display server is headless (nothing is drawn, no
## person's eyes are passed by). `display_override` is for the guard's self-test only and can only make the probe refuse: a real display never passes because of it.
var display_override: String = ""
var refused: bool = false
var presses: int = 0                    # every pad press this probe has sent

var _main: Node = null
var _ui = null
var _hub = null
var _t0: int = 0
var _state: String = "boot"
var _state_t: int = 0                  # msec the state was entered
var _frame: int = 0
var _wait_until: int = 0               # frame before which nothing is done
var _releases: Array = []              # [frame, button] pad releases still to send
var _modes: Array = []                 # ready modes to run: [{id, label}]
var _coming: Array = []
var _mi: int = 0
var _results: Array = []               # one dict a mode
var _cur: Dictionary = {}
var _match_seed: int = -1
var _held: Dictionary = {}             # kb code -> true, what the probe holds down in the match
var _stuck: int = 0                    # d-pad presses spent looking for a row
var _apress: int = 0                   # presses of A spent on one thing
var _t_press: float = 0.0              # the clock of the match the press of Start was made in
var _quit_asked: bool = false
var _done: bool = false
var _coming_i: int = 0
var _s0 = null                         # the sim object of the match under way, to tell a new one
var _play_t0: int = 0
var _rematch: bool = false
var _last_log: int = 0


func display_ok() -> bool:
	return DisplayServer.get_name() == "headless" and (display_override == "" or display_override == "headless")


func _refuse() -> void:
	refused = true
	_done = true   # _process does nothing more: no menu is read, no button is pressed
	var seen: String = display_override if display_override != "" else DisplayServer.get_name()
	print("SMOKE refused: the display server is '%s', not headless (Legal RL-341); nothing was pressed" % seen)
	print("SMOKE end code=2 why=refused: not a headless display")
	if is_inside_tree():
		get_tree().quit(2)


func _ready() -> void:
	if not display_ok():
		_refuse()   # before anything else: no press, no window sized, no setting touched
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	Engine.set_meta("report_logs_headless", true)   # the game's run marker and report logs (ui/core/ui_report_logs.gd): as the soak's probe asks
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--smoke-speed="):
			speed = clampf(float(a.substr(14)), 1.0, 6.0)
		elif a.begins_with("--smoke-play-wall="):
			play_wall = float(a.substr(18))
		elif a.begins_with("--smoke-step-wall="):
			step_wall = float(a.substr(18))
		elif a.begins_with("--smoke-modes="):
			only = a.substr(14).split(",", false)
	# A headless window is 64 by 64 by itself and --resolution does not change it, so the list of modes (the Rail, 1000 by 600 or more) would never be drawn: the probe sizes the window.
	if is_inside_tree():
		get_window().size = Vector2i(1920, 1080)
	_t0 = Time.get_ticks_msec()
	print("SMOKE start speed=%d play_wall=%d step_wall=%d" % [int(speed), int(play_wall), int(step_wall)])


func _log(step: String, ok: bool, detail: String = "") -> void:
	var mode: String = str(_cur.get("id", "-"))
	print("SMOKE step %s %s %s %s" % [mode, step, "ok" if ok else "FAIL", detail])
	if _cur.has("steps"):
		_cur["steps"].append({"step": step, "ok": ok, "detail": detail})
	if not ok and _cur.has("fail"):
		if str(_cur["fail"]) == "":
			_cur["fail"] = step + ": " + detail


func _enter(s: String) -> void:
	_state = s
	_state_t = Time.get_ticks_msec()
	_stuck = 0
	_apress = 0


func _wall_in_state() -> float:
	return (Time.get_ticks_msec() - _state_t) / 1000.0


# ----------------------------------------------------------------------------- input

## One press of a pad button: down now, up FRAMES_DOWN frames later. The game sees what a pad sends (main._input, then UI's own).
func _tap(button: int) -> void:
	if refused or not display_ok():
		return   # the guard again at the press itself
	presses += 1
	var e := InputEventJoypadButton.new()
	e.device = 0
	e.button_index = button
	e.pressed = true
	Input.parse_input_event(e)
	_releases.append([_frame + FRAMES_DOWN, button])
	_wait_until = _frame + FRAMES_DOWN + FRAMES_AFTER


func _flush_releases() -> void:
	var keep: Array = []
	for r in _releases:
		if _frame >= int(r[0]):
			var j := InputEventJoypadButton.new()
			j.device = 0
			j.button_index = int(r[1])
			j.pressed = false
			Input.parse_input_event(j)
		else:
			keep.append(r)
	_releases = keep


func _key(code: String, down: bool) -> void:
	if refused or not display_ok():
		return
	if down == _held.has(code):
		return
	if down:
		_held[code] = true
	else:
		_held.erase(code)
	_hub.key(code, down)


func _release_keys() -> void:
	for c in _held.keys():
		_hub.key(str(c), false)
	_held.clear()


# ----------------------------------------------------------------------------- reading the game

func _find_main() -> bool:
	var cs = get_tree().current_scene
	if cs != null and "host" in cs and cs.host != null and "ui_hud" in cs and cs.ui_hud != null:
		_main = cs
		_ui = cs.ui_hud
		_hub = cs.host.hub
		return true
	return false


func _sim():
	return _main.host.S if (_main != null and _main.host != null) else null


func _ready_to_read() -> bool:
	var h = _main.host
	if h == null or h.S == null or h.match_job != null or h.load_job != null:
		return false
	return h.S.fighters.size() >= 2


func _menu_rows() -> Array:
	return _ui._menu_rows()


func _pause_ids() -> Array:
	return UiPause.ids(bool(_ui._pm_confirm), _ui._humans() >= 2, bool(_ui._pm_over), bool(_ui._pm_quit))


func _over() -> bool:
	var S = _sim()
	return S != null and (S.game.ko != null or bool(_ui.hub.no_contest))


## The row the lit bar is on, in whichever list is open ("" when none).
func _lit() -> String:
	if _ui.is_start_menu_open():
		var rows: Array = _menu_rows()
		if rows.is_empty():
			return ""
		return str(rows[clampi(int(_ui._menu_focus), 0, rows.size() - 1)])
	if _ui.is_pause_menu_open():
		var ids: Array = _pause_ids()
		return str(ids[clampi(int(_ui.pause_menu_focus()), 0, ids.size() - 1)])
	return ""


## The pause list and the match-over list are laid out in columns (UiPause.moved decides where the d-pad goes): find the shortest run of presses to `want` by asking that same function, then press the first of it.
func _walk_pause(want: String, ids: Array) -> bool:
	var goal: int = ids.find(want)
	if goal < 0:
		_stuck = 999
		return false
	var from: int = clampi(int(_ui.pause_menu_focus()), 0, ids.size() - 1)
	if from == goal:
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
	_stuck += 1
	if first.has(goal):
		_tap(int(first[goal]))
	else:
		_stuck = 999   # no d-pad route to that row: a real fault of the list
	return false


## Press the d-pad toward `want`; true when it is lit. Gives up (false, with _stuck over the limit) after 30 presses.
func _walk_to(want: String, rows: Array, focus: int) -> bool:
	var at: int = rows.find(want)
	if at < 0:
		_stuck = 999
		return false
	if at == focus:
		return true
	_stuck += 1
	# the shorter way round (the lists wrap)
	var n: int = rows.size()
	var fwd: int = (at - focus + n) % n
	_tap(JOY_BUTTON_DPAD_DOWN if fwd <= n - fwd else JOY_BUTTON_DPAD_UP)
	return false


# ----------------------------------------------------------------------------- the match

func _drive_match(S) -> void:
	# the keys of the layout the menu gave: one person on the solo keyboard layout (WASD, J light, K heavy), two on the shared halves (P1 WASD, F light; P2 stays still)
	var me = S.fighters[0]
	var foe = S.fighters[1]
	var dx: float = SimWrap.sdx(me.x, foe.x)
	var two: bool = str(_cur.get("players", 1)) == "2"
	var kl := "KeyF" if two else "KeyJ"
	var kh := "KeyG" if two else "KeyK"
	_key("KeyD", dx > 120.0)
	_key("KeyA", dx < -120.0)
	_key("KeyW", foe.y - me.y > 60.0)
	_key("KeyS", foe.y - me.y < -60.0)
	var t: int = int(_main.host.ticks)
	_key(kl, (t % 18) < 3)
	_key(kh, (t % 150) >= 20 and (t % 150) < 60)


# ----------------------------------------------------------------------------- the machine

func _process(_delta: float) -> void:
	_frame += 1
	if _done:
		return
	_flush_releases()
	if _main == null:
		if not _find_main():
			if Time.get_ticks_msec() - _t0 > 120000:
				_finish(3, "no main scene in 120 s")
			return
		print("SMOKE main found after %d ms" % [Time.get_ticks_msec() - _t0])
		_plan()
		_enter("wait_boot")
		return
	if _frame < _wait_until:
		return
	if _state == "wait_boot":
		if _ready_to_read() and float(_sim().T) > 1.0:
			_enter("open_list")
		elif _wall_in_state() > 120.0:
			_finish(3, "no boot match in 120 s")
		return
	if _wall_in_state() > (play_wall if _state in ["play", "play2"] else step_wall):
		_fail_mode(_state, "no progress in %d s; lit=%s page=%s over=%s" % [int(_wall_in_state()), _lit(), str(_ui._menu_page), str(_over())])
		return
	call("_s_" + _state)


func _plan() -> void:
	for m in UiModes.modes():
		var id: String = str(m["id"])
		if UiModes.ready(id):
			if only.is_empty() or only.has(id):
				_modes.append({"id": id, "label": str(m.get("label", id))})
		else:
			_coming.append({"id": id, "label": str(m.get("label", id))})
	print("SMOKE plan ready=%s coming=%s" % [str(_modes.map(func(m): return m["id"])), str(_coming.map(func(m): return m["id"]))])


func _begin_mode() -> void:
	_cur = {"id": _modes[_mi]["id"], "label": _modes[_mi]["label"], "steps": [], "fail": ""}
	_results.append(_cur)
	_release_keys()
	Engine.time_scale = 1.0


func _fail_mode(step: String, detail: String) -> void:
	_log(step, false, detail)
	_release_keys()
	Engine.time_scale = 1.0
	_finish(1, "mode %s failed at %s; the rest not run" % [str(_cur.get("id", "-")), step])


## 1. the list of modes
func _s_open_list() -> void:
	if _mi >= _modes.size():
		_enter("coming")
		return
	if _cur.is_empty() or _cur.has("done"):
		_begin_mode()
	if _ui.is_start_menu_open():
		if str(_ui._menu_page) == "modes":
			_log("list", true, "the list of modes is open, %d rows: %s" % [_menu_rows().size(), str(_menu_rows())])
			_enter("pick")
		else:
			_log("list", false, "the single card is drawn, not the list of modes: the screen is %s (the list needs 1000 by 600 or more)" % str(_ui.layout.vp))
			_finish(1, "no list of modes at this screen size")
		return
	if _ui.is_pause_menu_open():
		var ids: Array = _pause_ids()
		if _walk_pause("menu", ids):
			_tap(BTN_A)
		elif _stuck > 40:
			_fail_mode("list", "could not light Main menu among %s (lit %s)" % [str(ids), _lit()])
		return
	_tap(BTN_START)   # the pad's Start opens the pause list (a headless run does not raise the first screen)


## 2. light the mode, A, the setup
func _s_pick() -> void:
	var id: String = str(_cur["id"])
	if str(_ui._menu_page) == "setup":
		_log("pick", true, "the setup page opened for %s" % id)
		_cur["players"] = str(_ui._menu_cfg.get("players", 1))
		_enter("setup")
		return
	var rows: Array = _menu_rows()
	var focus: int = int(_ui._menu_focus)
	if _walk_to(id, rows, focus):
		_tap(BTN_A)
		_apress += 1
		if _apress > 6:
			_fail_mode("pick", "A on %s did not open the setup (page %s)" % [id, str(_ui._menu_page)])
	elif _stuck > 30:
		_fail_mode("pick", "could not light %s among %s" % [id, str(rows)])


func _s_setup() -> void:
	var rows: Array = _menu_rows()
	var focus: int = int(_ui._menu_focus)
	var cfg: Dictionary = _ui._menu_cfg
	# the computer to Easy (one person against it), the intros off: both are only to save time, and both are things a person does with the pad
	if rows.has("ai") and str(cfg.get("ai_level", "")) != "easy":
		if not _walk_to("ai", rows, focus):
			return
		_tap(JOY_BUTTON_DPAD_LEFT)
		_apress += 1
		if _apress > 8:
			_fail_mode("setup", "could not set the computer to Easy (it reads %s)" % str(cfg.get("ai_level", "")))
		return
	if rows.has("intros") and bool(cfg.get("intros", true)):
		if not _walk_to("intros", rows, focus):
			return
		_tap(BTN_A)
		_apress += 1
		if _apress > 8:
			_fail_mode("setup", "could not turn the intros off")
		return
	if _walk_to("start", rows, focus):
		_log("setup", true, "ai=%s intros=%s players=%s; start lit" % [str(cfg.get("ai_level", "")), str(cfg.get("intros", "")), str(cfg.get("players", ""))])
		_s0 = _sim()
		_t_press = float(_s0.T) if _s0 != null else 0.0
		_tap(BTN_A)
		_enter("started")
	elif _stuck > 40:
		_fail_mode("setup", "could not light Start among %s" % str(rows))


## 3. the match began
func _s_started() -> void:
	if _ui.is_start_menu_open():
		if _wall_in_state() > 20.0:
			_fail_mode("start", "A on Start did not close the menu")
		return
	if not _ready_to_read():
		return
	var S = _sim()
	if S == _s0 and float(S.T) >= _t_press - 0.5:
		return   # still the old match (the object is the same and its clock has not gone back); wait for the new one
	var humans: int = 0
	for f in S.fighters:
		if f.ai == null:
			humans += 1
	var want: int = int(str(_cur.get("players", "1")))
	if humans != want:
		_fail_mode("start", "the match has %d people, the mode says %d" % [humans, want])
		return
	_match_seed = int(_main.host.seed)
	_cur["seed"] = _match_seed
	_log("start", true, "match begun, seed %d, %d people, %s against %s" % [_match_seed, humans, str(S.fighters[0].name), str(S.fighters[1].name)])
	_play_t0 = Time.get_ticks_msec()
	_rematch = false
	_enter("play")


## play: the keys of the layout, the clock faster, until a result
func _s_play() -> void:
	var S = _sim()
	if S == null:
		return
	if _ui.is_start_menu_open() or (_ui.is_pause_menu_open() and not _over()):
		return
	Engine.time_scale = speed
	if _over():
		_release_keys()
		Engine.time_scale = 1.0
		var how: String = "KO" if S.game.ko != null else "no contest"
		_cur["result"] = how
		_cur["result_T"] = snappedf(float(S.T), 0.1)
		_cur["result_wall"] = snappedf((Time.get_ticks_msec() - _play_t0) / 1000.0, 1.0)
		_log("result", true, "%s at %.0f s of play (%.0f s of wall clock)" % [how, float(S.T), float(_cur["result_wall"])])
		_enter("over_list")
		return
	_drive_match(S)


## 4. the match-over list and Play again
func _s_over_list() -> void:
	if not _ui.is_pause_menu_open():
		if _wall_in_state() > 12.0 and _frame >= _wait_until:
			_tap(BTN_START)   # the list normally opens by itself after the last KO; if it has not, ask for it
		return
	var ids: Array = _pause_ids()
	if not bool(_ui._pm_over):
		if _wall_in_state() > 30.0:
			_fail_mode("over_list", "the pause list is open but is not the match-over list: %s" % str(ids))
		return
	if not ids.has("again"):
		_fail_mode("over_list", "the match-over list has no Play again: %s" % str(ids))
		return
	_log("over_list", true, "the match-over list is open: %s" % str(ids))
	_s0 = _sim()
	_t_press = float(_s0.T) if _s0 != null else 0.0
	_enter("again")


func _s_again() -> void:
	var ids: Array = _pause_ids()
	if _ui.is_pause_menu_open():
		if _walk_pause("again", ids):
			_tap(BTN_A)
			_apress += 1
			if _apress > 6:
				_fail_mode("again", "A on Play again did not close the list")
		elif _stuck > 40:
			_fail_mode("again", "could not light Play again among %s (lit %s)" % [str(ids), _lit()])
		return
	# closed: the rematch loads
	if not _ready_to_read():
		return
	var S = _sim()
	if S == _s0 and S.game.ko != null:
		return   # the old match is still the one
	_log("rematch", true, "a new match began (seed %d)" % int(_main.host.seed))
	_cur["rematch_seed"] = int(_main.host.seed)
	_rematch = true
	_play_t0 = Time.get_ticks_msec()
	_enter("play2")


## play the rematch for a few seconds of its own clock
func _s_play2() -> void:
	var S = _sim()
	if S == null or _over():
		return
	Engine.time_scale = speed
	_drive_match(S)
	if float(S.T) >= 10.0:
		_release_keys()
		Engine.time_scale = 1.0
		_log("rematch_play", true, "the rematch ran 10 s of play")
		_enter("leave")


## 5. leave to the list
func _s_leave() -> void:
	if _ui.is_start_menu_open():
		if str(_ui._menu_page) == "modes" or str(_ui._menu_page) == "":
			_log("left", true, "back on the %s" % ("list of modes" if str(_ui._menu_page) == "modes" else "single card"))
			_cur["done"] = true
			_mi += 1
			_enter("open_list")
		return
	if not _ui.is_pause_menu_open():
		_tap(BTN_START)
		return
	var ids: Array = _pause_ids()
	if _walk_pause("menu", ids):
		_tap(BTN_A)
	elif _stuck > 40:
		_fail_mode("left", "could not light Main menu among %s (lit %s)" % [str(ids), _lit()])


## the Coming rows: A leaves the list where it was
func _s_coming() -> void:
	_cur = {}   # these lines are the list's, not a mode's
	if _coming_i >= _coming.size():
		_enter("quit")
		return
	if not _ui.is_start_menu_open() or str(_ui._menu_page) != "modes":
		if _modes.is_empty() and not _ui.is_start_menu_open():
			_enter("open_list_only")
			return
		_fail_mode("coming", "the list of modes is not open")
		return
	var id: String = str(_coming[_coming_i]["id"])
	var rows: Array = _menu_rows()
	if not rows.has(id):
		_log("coming", true, "%s is not listed in this package (the testers' package hides some)" % id)
		_coming_i += 1
		return
	var focus: int = int(_ui._menu_focus)
	if _walk_to(id, rows, focus):
		_tap(BTN_A)
		_stuck = 0
		_wait_until = _frame + 20
		_enter("coming_check")
	elif _stuck > 30:
		_fail_mode("coming", "could not light %s" % id)


func _s_coming_check() -> void:
	var id: String = str(_coming[_coming_i]["id"])
	var ok: bool = str(_ui._menu_page) == "modes" and _ui.is_start_menu_open()
	_log("coming", ok, "A on %s (not built yet) %s" % [id, "left the list as it was" if ok else "changed the page to %s" % str(_ui._menu_page)])
	if not ok:
		_finish(1, "a Coming row did something")
		return
	_coming_i += 1
	_enter("coming")


func _s_open_list_only() -> void:
	if _ui.is_start_menu_open():
		_enter("coming")
	elif _ui.is_pause_menu_open():
		if _walk_pause("menu", _pause_ids()):
			_tap(BTN_A)
	else:
		_tap(BTN_START)


## the last: Quit, then Close the game
func _s_quit() -> void:
	_cur = {}
	if not _ui.is_start_menu_open():
		_enter("open_list_only")
		return
	var rows: Array = _menu_rows()
	if str(_ui._menu_page) == "quit":
		var qr: Array = _menu_rows()
		if not _quit_asked:
			_quit_asked = true
			_log("quit_ask", true, "the question is open: %s" % str(qr))
		if _lit() == "quit_yes":
			_log("quit", true, "Close the game lit; pressing A")
			_summary(0, "every ready mode ran, the Coming rows did nothing, Close the game pressed")
			_tap(BTN_A)
			_enter("closing")
		else:
			_walk_to("quit_yes", qr, int(_ui._menu_focus))
		return
	if not rows.has("quit"):
		_log("quit", false, "the list has no Quit row: %s" % str(rows))
		_finish(1, "no Quit row")
		return
	if _walk_to("quit", rows, int(_ui._menu_focus)):
		_tap(BTN_A)
		_apress += 1
		if _apress > 6:
			_finish(1, "A on Quit did not ask")


## the program should end by itself; if it has not in a few seconds, the harness counts it
func _s_closing() -> void:
	if _wall_in_state() > 20.0:
		_log("close", false, "the game did not close within 20 s of Close the game")
		_finish(1, "did not close")


## The result lines, printed once: before the press that closes the game (the program then ends by itself), or when a mode fails.
func _summary(code: int, why: String) -> void:
	var out := {"why": why, "code": code, "wall": snappedf((Time.get_ticks_msec() - _t0) / 1000.0, 1.0), "speed": speed, "modes": _results, "coming": _coming, "quit_pressed": _quit_asked}
	print("SMOKE_JSON " + JSON.stringify(out))
	print("SMOKE end code=%d why=%s" % [code, why])


func _finish(code: int, why: String) -> void:
	if _done:
		return
	_done = true
	_release_keys()
	Engine.time_scale = 1.0
	_summary(code, why)
	get_tree().quit(code)
