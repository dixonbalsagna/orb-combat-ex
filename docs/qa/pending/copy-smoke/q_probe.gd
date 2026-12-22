extends Node
## QA smoke of Orb's copy a6e1b168 (2026-12-18/19; the probe of the 454c53c0 smoke and walk, with the new items read from the pack and the speed dial's steps). QA walk of the built desktop program (2026-12-18, the 454c53c0 copy: cold start to the first tick of a Pile-On, with every press counted and the screen before and after, and the stop path). Base: the smoke probe (EP, 2026-12-17, the 454c53c0 copy; probe of the 4d8ddb22 smoke with the height tilt, calm sweep, lead-room, scatter pace, rear third, hold clock and stick chances added). Scratch only: an autoload named by an override.cfg beside an unzipped COPY of the build. The exe and its pack are untouched.
## It presses simulated pad buttons (InputEventJoypadButton / Motion, devices 0 and 1) and reads the game; it writes the sim only where a case says so (the throw rows stage the bodies, mound brings houses down, pilecharge tops up player one's health). Headless only, and only in a scratch data folder.
## After "--": --q-case=solo|two|join|dials|ai|again|quick --q-token=<part the user data dir must hold> --q-keys=<keys.json>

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
var _flee: Dictionary = {}      # seat -> [until frame, direction]: a bot flies off flat out, no blows
var _obs: Dictionary = {}       # the pack observer
var _modes: Array = []          # the camera rig's mode changes [T, name]
var _mode_last: String = ""
var _pk: Dictionary = {}        # pack blows per seat, from the host's own drained events
var _htmax: float = 0.0
var _ht_play: int = 0
var _hold_bot: bool = false
var _lines: Dictionary = {}
# the copy smoke (22 December): building hits by kind, building smashes planned and arrived, player one's health lost
var _bk: Dictionary = {}          # "kind/player|pack" -> count
var _bother: Dictionary = {}      # floor_hit, lodge
var _smash: Dictionary = {}       # body -> building index of a planned BUILDING SMASH still in the air
var _sm: Dictionary = {"planned": 0, "arrived": 0, "other_building": 0, "missed": 0}
var _first_hit: float = -1.0
var _aim: bool = false           # the house-sending player (cases "smash" and "smashrs")
var _aim_rs: bool = false        # it holds the right stick, not B
var _staged: bool = false        # the staged player: body between it and the house, held to the last flash (cases "staged1", "staged2")
var _tier: float = 1.0           # the form tier the staged player is set to
## The mixed staged run: four ways to aim in one match, the one with the fewest releases next. still: B, left stick at rest; late: B, at rest until the
## last flash, then toward the house for 6 ticks; rs: the right stick held toward the house; held: B with the left stick toward it all along.
const MODES: Array = ["held", "still", "late", "rs"]
var _elig: bool = false          # --q-elig=1: a staged hold counts only a house the game could take (in the fight's band of depth, a house, roof not below the enemy)
var _ty: float = 0.0             # the enemy's height, for that
var _mref = null                  # the pilot and its enemy, for the angle of the house count
var _tref = null
var _cap_s: float = 420.0        # --q-cap=N: a staged run's time limit in seconds
var _mix: bool = false
var _qseed: int = -1            # --q-seed=N: the match seed, so a before and an after start on the same planet
var _old: bool = false           # --q-old=1: the pilot as it was until 22 December, to compare with older numbers: its dice start at 7 whatever the
                                 # seed, and a named seed starts on the fixed first planet. Now each seed has its own dice and its own planet and
                                 # landing place (as a player's later matches do); with no seed the planet stays the first match's.
var _mode: String = "held"
var _thrown: Dictionary = {"still": 0, "late": 0, "rs": 0, "held": 0}
var _am: Dictionary = {"holds": 0, "released": 0, "by_level": {}, "sends": {}, "smash_sends": 0}
var _last_release: int = -999
var _face: Dictionary = {}        # "body:building:side" -> the tick of its last meeting
var _twice: int = 0              # meetings of one body with one face on ticks next to each other (one contact is one meeting)
var _hp_last: float = -1.0
var _hp_lost: float = 0.0
var _hp_tick: int = -1
var _pace_want: String = ""
## Orb's page (22 December): the map on screen, fallen buildings' mounds, the loading screen
var _map_play: int = 0
var _map_off: int = 0
var _map_run: int = 0
var _map_why: String = ""
var _g0: Dictionary = {}           # building index -> ground at its place when the match began
var _g0_S = null
var _down: Dictionary = {}         # building index -> true once fallen
var _jw: Dictionary = {}        # frame times in the 10 s after player two presses in


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--q-case="):
			_case = a.substr(9)
		elif a.begins_with("--q-token="):
			_token = a.substr(10)
		elif a.begins_with("--q-elig="):
			_elig = a.substr(9) == "1"
		elif a.begins_with("--q-cap="):
			_cap_s = float(a.substr(8))
		elif a.begins_with("--q-old="):
			_old = a.substr(8) == "1"
		elif a.begins_with("--q-seed="):
			_qseed = int(a.substr(9))
		elif a.begins_with("--q-sub="):
			_tsub = a.substr(8)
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
	if not _jw.is_empty() and _last_usec > 0 and Time.get_ticks_msec() < int(_jw.until):
		var jms: float = (us - _last_usec) / 1000.0
		_jw.frames += 1
		if jms > float(_jw.worst):
			_jw.worst = jms
			_jw.at = _where()
		if jms > 33.4:
			_jw.over33 += 1
		if jms > 100.0:
			_jw.over100 += 1
	if _last_usec > 0:
		var ms: float = (us - _last_usec) / 1000.0
		var c: String = _last_cat
		if cat == "loading" or _last_cat == "loading":
			c = "loading"
		elif _last_cat == "boot":
			c = "boot"
		if ms > 1500.0 and c != "loading" and c != "boot":
			print("Q stall %.0fms cat=%s last=%s wall_s=%.0f %s" % [ms, cat, _last_cat, (Time.get_ticks_msec() - _t0) / 1000.0, _where()])
		if not _worst.has(c) or ms > float(_worst[c][0]):
			_worst[c] = [ms, _where()]
		if c == "play":
			_play_frames += 1
			if ms > 33.4:
				_over33 += 1
				if _over33 <= 150:
					print("Q s33 %.0f ms %s mode=%s" % [ms, _where(), str(_main.split_rig._mode_name()) if _main != null and _main.split_rig != null else "-"])
			if ms > 100.0:
				_over100 += 1
				print("Q slow %.0fms %s" % [ms, _where()])
	_last_usec = us
	_last_cat = cat
	if _main != null and cat == "play":
		for s in _bots:
			_bot(int(s))
	_watch_hud()
	_map_step(cat)
	_mound_base()
	_hp_step()
	_obs_step()
	_mode_step()
	if _main != null and _main.split_rig != null and cat == "play":
		var htv: float = float(_main.split_rig.ht)
		_htmax = maxf(_htmax, htv)
		if htv > 0.05:
			_ht_play += 1


func _where() -> String:
	if _main == null or _main.host == null or _main.host.S == null:
		return "-"
	var S = _main.host.S
	var w: String = ""
	if S.hordeOn and S.horde != null:
		w = " wave=%d" % int(S.horde.wave)
	return "T=%.1f tick=%d%s" % [float(S.T), int(_main.host.ticks), w]


## Pack blows: the host hands each tick's events to `drained`; a "horde_pack" cue with text "hit" is one landed blow (Encounter's count).
func _on_drained(events: Array, lines: Array) -> void:
	_count_buildings(events)
	if _case == "throwpad":
		for e in events:
			_tev.append([str(e.type), int(e.actor), str(e.kind) if (str(e.type) == "cue" or str(e.type) == "journey_end") else "", str(e.text) if (str(e.type) == "cue" or str(e.type) == "launch_plan") else "", str(e.source) if str(e.type) == "cue" else "", int(e.target) if str(e.type) == "launch_plan" else -1, str(e.chosen) if str(e.type) == "launch_plan" else ""] if str(e.type) != "damage" else ["damage", 0, "", "", "", -1, "", int(e.attacker), int(e.victim)])
	if _case == "beam":
		for e in events:
			if str(e.type) == "exchange_end" and int(e.actor) == 0:
				_beam_ends += 1
			if int(e.actor) == 0:
				var k: String = str(e.type) if str(e.type) != "cue" else "cue:" + str(e.kind)
				_beam_after[k] = int(_beam_after.get(k, 0)) + 1
				if str(e.type) == "beam_outcome" or k == "cue:beam_fire":
					_beam_fired = true
	for l in lines:
		var ts: String = str(l)
		for key in ["LETS GO FULL", "SLIPPED", "HOLD", "GRAB", "SNAP"]:
			if ts.contains(key):
				_lines[key] = int(_lines.get(key, 0)) + 1
	if _pk.is_empty() or _main.host.S == null or not _main.host.S.hordeOn:
		return
	for e in events:
		if String(e.type) != "cue":
			continue
		if String(e.kind) == "horde_pack":
			var a: int = int(e.actor)
			var seat: int = a if a < SimHorde.seats else (0 if String(e.source) == "p1" else 1)
			if seat < 0 or seat > 1:
				continue
			var tx: String = String(e.text)
			_pk.out[seat][tx] = int(_pk.out[seat].get(tx, 0)) + 1
			if tx == "hit" and bool(_pk.fleeing):
				_pk.flee_hit[seat] += 1
		elif String(e.kind) == "horde_wind":
			var m: int = int(_main.host.S.horde.mark[int(e.actor)])
			if m >= 0 and m < 2:
				_pk.wind[m] += 1


func _count_buildings(events: Array) -> void:
	var S = _main.host.S
	if S == null:
		return
	_count_slides(S, events)
	for e in events:
		var ty: String = String(e.type)
		if _aim and ty == "cue" and str(e.kind) == "horde_charge" and str(e.text) == "release" and int(e.actor) == 0:
			_am.released += 1
			_thrown[_mode] = int(_thrown[_mode]) + 1
			_am.by_level[str(e.source)] = int(_am.by_level.get(str(e.source), 0)) + 1
			_last_release = int(_main.host.ticks)
			print("Q cue tick=%d stick=%d release level=%s" % [int(_main.host.ticks), int(S.tick), str(e.source)])
		if _aim and ty == "cue" and str(e.kind) == "horde_pack" and int(e.actor) == 0:
			print("Q blow tick=%d stick=%d %s" % [int(_main.host.ticks), int(S.tick), str(e.text)])
		if _aim and ty == "launch_plan" and int(e.actor) == 0 and int(_main.host.ticks) - _last_release <= 90:
			_am.sends[str(e.chosen)] = int(_am.sends.get(str(e.chosen), 0)) + 1
			if str(e.chosen) == "BUILDING SMASH":
				_am.smash_sends += 1
				var at: int = str(e.text).find("BUILDING SMASH#")
				if at >= 0:
					var h = S.buildings[int(str(e.text).substr(at + 15).split(" ")[0])]
					var zf: float = float(h.z) - float(S.fighters[int(e.target)].z)
					print("Q smashhouse seed=%s tick=%d b=%d z_from_body=%.0f camera_side=%s" % [str(_main.host.seed), int(_main.host.ticks), int(h.idx), zf, str(zf > 0.0)])
			print("Q send tick=%d stick=%d body=%d chosen=%s all=%s" % [int(_main.host.ticks), int(S.tick), int(e.target), str(e.chosen), str(e.text)])
			_last_release = -999
		if ty == "cue" and str(e.kind) == "juggle_send":   # a catch in a juggle sends the body again with no launch_plan: its next contact is a new meeting
			print("Q juggle_send tick=%d body=%d send=%s" % [int(_main.host.ticks), int(e.actor), str(e.text)])
			for k in _face.keys():
				if str(k).begins_with("%d:" % int(e.actor)):
					_face.erase(k)
		if ty == "launch_plan":
			var tg: int = int(e.target)
			for k in _face.keys():
				if str(k).begins_with("%d:" % tg):
					_face.erase(k)
			if _smash.has(tg):
				_sm.missed += 1
				_smash.erase(tg)
			if String(e.chosen) == "BUILDING SMASH":
				var n: int = -1
				for c in String(e.text).split("|"):
					if c.begins_with("BUILDING SMASH#"):
						n = int(c.get_slice("#", 1).get_slice(" ", 0))
						break
				_smash[tg] = n
				_sm.planned += 1
		elif ty == "building_hit":
			var a: int = int(e.actor)
			var k: String = str(e.text) if str(e.text) != "" else str(e.outcome)
			var who: String = "pack" if S.hordeOn and a >= SimHorde.seats else "player"
			_bk[k + "/" + who] = int(_bk.get(k + "/" + who, 0)) + 1
			var fk: String = "%d:%d:%s" % [a, int(e.b), str(e.side)]
			if _face.has(fk) and int(_main.host.ticks) - int(_face[fk]) <= 1:
				_twice += 1
			_face[fk] = int(_main.host.ticks)
			print("Q hit seed=%s tick=%d match_s=%.1f kind=%s who=%s body=%d building=%d side=%s spd=%.0f out=%.0f" % [str(_main.host.seed), int(_main.host.ticks), float(S.horde.t) / 60.0 if S.hordeOn else float(S.T), k, who, a, int(e.b), str(e.side), float(e.spd), float(e.spdOut)])
			if _first_hit < 0.0:
				_first_hit = float(S.horde.t) / 60.0 if S.hordeOn else float(S.T)
			if _smash.has(a):
				if int(_smash[a]) < 0 or int(e.b) == int(_smash[a]):
					_sm.arrived += 1
					_smash.erase(a)
				else:
					_sm.other_building += 1
		elif ty == "floor_hit" or ty == "lodge":
			_bother[ty] = int(_bother.get(ty, 0)) + 1
		elif ty == "journey_end":
			var j: int = int(e.actor)
			if _smash.has(j):
				_sm.missed += 1
				_smash.erase(j)


## Player one's health lost, read once a frame: every fall of hp added up (a heal between waves does not take it back).
func _hp_step() -> void:
	if _main == null or _main.host.S == null or not _main.host.S.hordeOn or _main.host.S.fighters.size() < 1:
		return
	var hp: float = float(_main.host.S.fighters[0].hp)
	var tk: int = int(_main.host.ticks)
	if _hp_last >= 0.0 and tk >= _hp_tick and hp < _hp_last:
		_hp_lost += _hp_last - hp
	_hp_last = hp
	_hp_tick = tk


func _set_pace(want: String) -> bool:
	var at: int = _menu_rows().find("pace")
	if at < 0:
		print("Q FAIL the setup page has no Enemy attacks row")
		return false
	for j in range(30):
		if int(_ui._menu_focus) == at:
			break
		await _tap(JOY_BUTTON_DPAD_DOWN)
	for j in range(3):
		if str(_ui._menu_cfg.get("pace", "")) == want:
			break
		await _tap(JOY_BUTTON_DPAD_RIGHT)
	print("Q setup pace now '%s'" % str(_ui._menu_cfg.get("pace", "")))
	return str(_ui._menu_cfg.get("pace", "")) == want


## The words on the Pile-On page, and the host changing the Waves row and putting it back.
func _page_rows() -> void:
	var rows: Array = _menu_rows()
	print("Q page words waves='%s' pace='%s' normal='%s' slower='%s' waves_row=%d pace_row=%d" % [UiData.t("prompt.menu_waves"), UiData.t("prompt.menu_pace"), UiData.t("prompt.menu_pace_normal"), UiData.t("prompt.menu_pace_slower"), rows.find("waves"), rows.find("pace")])
	var at: int = rows.find("waves")
	if at < 0:
		return
	for j in range(30):
		if int(_ui._menu_focus) == at:
			break
		await _tap(JOY_BUTTON_DPAD_DOWN)
	var before: int = int(_ui._menu_cfg.get("waves", -1))
	await _tap(JOY_BUTTON_DPAD_RIGHT)
	var more: int = int(_ui._menu_cfg.get("waves", -1))
	await _tap(JOY_BUTTON_DPAD_LEFT)
	print("Q page waves default=%d after_right=%d back=%d" % [before, more, int(_ui._menu_cfg.get("waves", -1))])


## The loading screen from Start: the bar never goes back, there is one of it, and B pressed once when it is 90% full does not lose the match.
func _watch_loading() -> void:
	var t: int = Time.get_ticks_msec()
	var screens: int = 0
	var was: bool = false
	var last: float = 0.0
	var fell: int = 0
	var pressed: float = -1.0
	var back_on: String = "-"
	var seen: Array = []
	while Time.get_ticks_msec() - t < 90000:
		await get_tree().process_frame
		var st: Dictionary = _ui._load_state
		if st.is_empty():
			if was:
				if _ready_match():
					break
				was = false
			if _ready_match() and Time.get_ticks_msec() - t > 4000 and screens == 0:
				break
			continue
		if not was:
			screens += 1
			was = true
		var at: float = float(st.get("progress", 0.0))
		if at < last - 0.001:
			fell += 1
		last = at
		if seen.is_empty() or at - float(seen[-1]) >= 0.1:
			seen.append(snappedf(at, 0.01))
		if pressed < 0.0 and at >= 0.9:
			pressed = at
			back_on = str(st.get("back_on"))
			await _tap(JOY_BUTTON_B)
	print("Q page loading screens=%d went_back=%d steps=%s b_pressed_at=%.2f back_offered=%s menu_open_after=%s" % [screens, fell, str(seen), pressed, back_on, str(_ui.is_start_menu_open())])


## Frames of play with the planet map off the screen (intros and letterboxes hide it by design and are not counted).
func _map_step(cat: String) -> void:
	if cat != "play" or _ui == null or _main.host.S == null or _ui.intro_skip_text() != "" or float(_ui._lb) >= 0.5 or str(_ui._map_size()) == "":
		return
	_map_play += 1
	if not _ui._globe_land.visible:
		_map_off += 1
		_map_run += 1
		if _map_run == 1:   # why, at the first frame of each stretch (the conditions UiHud._update_globe reads)
			_map_why = "match_s=%.1f T=%.1f feature=%s feed_empty=%s map_h=%.0f lb=%.2f no_models=%s" % [(float(_main.host.S.horde.t) / 60.0) if _main.host.S.horde != null else 0.0, float(_main.host.S.T), str(UiData.feature("planet_map")), str(_ui._pm_sim.is_empty() and not _ui.planet_map_fn.is_valid()), float(_ui.layout.map.size.y), float(_ui._lb), str(_ui.hub.models.is_empty())]
	elif _map_run > 0:
		print("Q map off frames=%d %s" % [_map_run, _map_why])
		_map_run = 0


## The ground at every building as each match begins.
func _mound_base() -> void:
	if _main == null or _main.host.S == null or not _ready_match() or _main.host.S == _g0_S:
		return
	_g0_S = _main.host.S
	_g0.clear()
	_down.clear()
	for b in _g0_S.buildings:
		if b.alive:
			_g0[int(b.idx)] = WorldTerrain.groundY(_g0_S, b.x)


## Fallen buildings and how far the ground at each stands over where it was (75 units a body height).
func _mounds(tag: String) -> void:
	var S = _main.host.S
	if S == null or S != _g0_S:
		return
	var fallen: int = 0
	var front: int = 0
	var mound: int = 0
	var lines: Array = []
	for b in S.buildings:
		if b.alive or not _g0.has(int(b.idx)):
			continue
		fallen += 1
		var rise: float = (WorldTerrain.groundY(S, b.x) - float(_g0[int(b.idx)])) / 75.0
		if float(b.row) <= 1.0:
			front += 1
			if rise >= 0.2:
				mound += 1
		lines.append("%d row=%.0f rise=%.2f" % [int(b.idx), float(b.row), rise])
	print("Q page mounds %s fallen=%d front_rows=%d with_mound=%d [%s]" % [tag, fallen, front, mound, "; ".join(lines.slice(0, 12))])


## Building hits on players' own bodies (the seats), of every kind.
func _player_hits() -> int:
	var n: int = 0
	for k in _bk:
		if String(k).ends_with("/player"):
			n += int(_bk[k])
	return n


## Pile-On, Medium, past four minutes of the match's own clock. want: "slower" or "" (Normal). two: a second player joins in wave 1.
func _crash(want: String, tag: String, two: bool = false) -> void:
	_check_switches()
	_pace_want = want
	if not await _start_mode("horde", false):
		return _finish(1)
	var S = _main.host.S
	print("Q crash %s sim_pace='%s' want='%s' ai_level=%s" % [tag, str(S.pace), want, str(_ui._menu_cfg.get("ai_level"))])
	if str(S.pace) != want:
		print("Q FAIL the match did not take the pace")
		return _finish(1)
	if _tier > 1.0:   # staged: the tier set the game's own way (the ladder's two lines), not earned
		var p = _main.host.S.fighters[0]
		while p.tier < _tier:
			p.tier += 1.0
			SimFighter.tierUp(_main.host.S, p)
		print("Q staged tier=%.0f" % float(p.tier))
	_bots = [0]
	if two:
		await _until(func(): return _ready_match() and int(_main.host.S.horde.wave) >= 1, 60.0)
		await _frames(90)
		await _tap(JOY_BUTTON_A, 1)
		var joined: bool = await _until(func(): return _ready_match() and not _main.host.S.fighters[1].out and _main.host.S.fighters[1].ai == null, 10.0)
		print("Q join joined=%s %s" % [str(joined), _seats()])
		if not joined:
			print("Q FAIL player two did not join")
			return _finish(1)
		_bots = [0, 1]
	_pk_start()
	var t0: int = Time.get_ticks_msec()
	var how: String = ""
	while true:
		how = await _play_to_end(10.0 if _staged else 30.0, 0)
		if _staged and int(_am.holds) == 0 and (Time.get_ticks_msec() - t0) / 1000.0 > 45.0:
			print("Q FAIL staged: no hold recorded in the first minute; stopping")
			return _finish(1)
		var ht: float = float(_main.host.S.horde.t) / 60.0
		print("Q crash %s at match_s=%.0f hp=%.0f lost=%.0f hits=%s smash=%s" % [tag, ht, float(_main.host.S.fighters[0].hp), _hp_lost, JSON.stringify(_bk), JSON.stringify(_sm)])
		if how == "ended":
			break
		var over: bool = ht >= (900.0 if two else 265.0) or (Time.get_ticks_msec() - t0) / 1000.0 > (750.0 if two else 600.0)
		if _aim:
			over = int(_am.holds) >= AIM_HOLDS or (Time.get_ticks_msec() - t0) / 1000.0 > 1200.0
			if _staged:
				over = int(_am.released) >= 24 or (Time.get_ticks_msec() - t0) / 1000.0 > _cap_s
				if _mix:
					over = int(_thrown.values().min()) >= 22 or (Time.get_ticks_msec() - t0) / 1000.0 > 540.0
					print("Q thrown %s at %.0f s" % [JSON.stringify(_thrown), (Time.get_ticks_msec() - t0) / 1000.0])
		if over:
			how = "cap"
			break
	var S2 = _main.host.S
	var secs: float = float(S2.horde.t) / 60.0
	var total: int = 0
	for k in _bk:
		total += int(_bk[k])
	_mounds(tag)
	_result(tag, how)
	if not _aim:
		print("Q page run %s pace='%s' windups_a_minute=%.1f waves_set=%d end_s=%.0f how=%s map_play=%d map_off=%d" % [tag, str(S2.pace), (int(_pk.wind[0]) + int(_pk.wind[1])) / maxf(secs / 60.0, 0.01), int(S2.horde.count), secs, how, _map_play, _map_off])
	if _aim:
		print("Q SMOKE aim %s smash=%s" % [JSON.stringify(_am), JSON.stringify(_sm)])
	print("Q SMOKE %s match_s=%.0f how=%s wave=%d building_hits=%d player_hits=%d same_face_twice=%d by_kind=%s other=%s first_hit_s=%.0f smash=%s health_lost=%.0f hp_left=%.0f a_minute=%.0f downs=%d" % [tag, secs, how, int(S2.horde.wave), total, _player_hits(), _twice, JSON.stringify(_bk), JSON.stringify(_bother), _first_hit, JSON.stringify(_sm), _hp_lost, float(S2.fighters[0].hp), _hp_lost / maxf(secs / 60.0, 0.01), int(S2.fighters[0].hd.downs)])
	print("Q saved '%s'" % str(_ui.save_match()))   # the match as played, for a replay of its building hits (the file is in this run's data folder)
	if two and how == "ended":   # quit from the pause menu after the match
		_bots_off()
		if await _until(func(): return _ui.is_pause_menu_open() and bool(_ui._pm_over), 40.0):
			await _frames(60)
			print("Q page quit_after_match over_list=%s" % str(_pause_ids()))
			_report()
			if _pause_ids().has("quit"):
				if await _choose_pause("quit") and await _choose_pause("quit_yes"):
					await _frames(600)
					print("Q FAIL did not close within 10 s of Close the game")
			elif await _choose_pause("menu"):
				await _frames(30)
				await _quit_from_list()
				return
		else:
			print("Q FAIL no match-over list 40 s after the end")
	await _frames(60)
	_finish(0)


## A held stick beam and an exchange ending under it: in a fight, the player opens an exchange, holds RB and the right stick through it and lets
## go after it has ended. A trial counts when the hold registered as a beam and an exchange ended under it; it passes when a beam then fires.
var _beam_fired: bool = false
var _beam_after: Dictionary = {}
var _beam_ends: int = 0

func _case_beam() -> void:
	if not await _start_mode("solo", false):
		return _finish(1)
	var t0: int = Time.get_ticks_msec()
	var st: String = "idle"
	var f: int = 0
	var good: int = 0
	var fired: int = 0
	var tried: int = 0
	var cur: Dictionary = {}
	var mx: float = 0.0
	while Time.get_ticks_msec() - t0 < 240000 and good < 8:
		await get_tree().process_frame
		if _ended() or not _ready_match():
			break
		var S = _main.host.S
		var me = S.fighters[0]
		var dx: float = SimWrap.sdx(me.x, S.fighters[1].x)
		var way: float = 1.0 if dx > 0.0 else -1.0
		var ex = S.dirS.ex
		f += 1
		if st == "idle":
			var want: float = way if absf(dx) > 140.0 else 0.0
			if want != mx:
				mx = want
				_axis(0, JOY_AXIS_LEFT_X, mx)
			var open: int = JOY_BUTTON_Y if tried % 2 == 0 else JOY_BUTTON_X
			if ex == null and f % 30 == 0:
				_press(0, open, true)
			if f % 30 == 4:
				_press(0, open, false)
			if ex != null and ex.A == me and f > 20:
				_press(0, open, false)
				_beam_ends = 0
				_beam_fired = false
				_beam_after = {}
				mx = 0.0
				_axis(0, JOY_AXIS_LEFT_X, 0.0)
				_press(0, JOY_BUTTON_RIGHT_SHOULDER, true)
				_axis(0, JOY_AXIS_RIGHT_X, way)
				cur = {"frames": 0, "reg": false, "end": -1}
				st = "hold"
		elif st == "hold":
			cur.frames += 1
			var on: bool = DirStick._g(me, DirStick.ST_ON) == 3
			if on:
				cur.reg = true
			if _beam_ends > 0 and int(cur.end) < 0:
				cur.end = cur.frames
			if (int(cur.end) >= 0 and int(cur.frames) - int(cur.end) >= 40) or int(cur.frames) >= 360:
				cur.on_at_release = on
				cur.charge = me.beamCharge != null
				cur.early = _beam_fired
				cur.during = _beam_after.duplicate()
				_beam_fired = false
				_beam_after = {}
				_axis(0, JOY_AXIS_RIGHT_X, 0.0)
				cur.frames = 0
				st = "after"
		else:
			cur.frames += 1
			if int(cur.frames) == 5:
				_press(0, JOY_BUTTON_RIGHT_SHOULDER, false)
			if int(cur.frames) >= 180:
				tried += 1
				var counts: bool = cur.reg and int(cur.end) >= 0 and bool(cur.on_at_release)
				if counts:
					good += 1
					fired += 1 if _beam_fired else 0
				print("Q beam trial %d opened=%s beam_hold=%s exchange_ended=%s still_held_after=%s charge_at_release=%s beam_fired=%s after=%s" % [tried, "Y" if tried % 2 == 1 else "X", str(cur.reg), str(int(cur.end) >= 0), str(cur.get("on_at_release")), str(cur.get("charge")), str(_beam_fired), JSON.stringify(_beam_after)])
				if not bool(cur.get("on_at_release")):
					print("Q beam trial %d hold was gone before release: fired_during_hold=%s during=%s" % [tried, str(cur.get("early")), JSON.stringify(cur.get("during"))])
				st = "idle"
				f = 0
	print("Q page beam trials=%d counted=%d fired=%d" % [tried, good, fired])
	_mounds("beam")
	_finish(0)


## The same two-player opening for one minute, with the Planet map row set to Medium as the Settings screen sets it: is the map ever off screen?
func _case_mapmed() -> void:
	_ui.set_option("planet_map", "medium")
	if not await _start_mode("horde", false):
		return _finish(1)
	_bots = [0]
	await _until(func(): return _ready_match() and int(_main.host.S.horde.wave) >= 1, 60.0)
	await _frames(90)
	await _tap(JOY_BUTTON_A, 1)
	var joined: bool = await _until(func(): return _ready_match() and not _main.host.S.fighters[1].out and _main.host.S.fighters[1].ai == null, 10.0)
	print("Q join joined=%s %s" % [str(joined), _seats()])
	if not joined:
		return _finish(1)
	_bots = [0, 1]
	while float(_main.host.S.horde.t) / 60.0 < 70.0 and not _ended():
		await _play_to_end(5.0, 0)
	if _map_run > 0:
		print("Q map off frames=%d %s" % [_map_run, _map_why])
	print("Q page mapmed setting=%s match_s=%.0f map_play=%d map_off=%d" % [str(_ui.opts.get("planet_map")), float(_main.host.S.horde.t) / 60.0, _map_play, _map_off])
	_bots_off()
	_finish(0)


func _case_crash2() -> void:
	await _crash("", "two", true)


func _case_crash() -> void:
	await _crash("slower", "slower")


## The house-sending run: one player, Normal, holding B to the flash toward the nearest house. Counts what arrives.
func _case_smash() -> void:
	_aim = true
	await _crash("", "smash")


func _case_smashrs() -> void:
	_aim = true
	_aim_rs = true
	await _crash("", "smash")


func _case_staged1() -> void:
	_aim = true
	_staged = true
	await _crash("", "smash")


func _case_staged2() -> void:
	_aim = true
	_staged = true
	_tier = 2.0
	await _crash("", "smash")


func _case_mix1() -> void:
	_aim = true
	_staged = true
	_mix = true
	await _crash("", "smash")


func _case_mix2() -> void:
	_aim = true
	_staged = true
	_mix = true
	_tier = 2.0
	await _crash("", "smash")


func _case_crashn() -> void:
	await _crash("", "normal")


## GB-033: a Pile-On end card, for script errors (run on the editor tree: the released program swallows them).
func _case_endcard() -> void:
	if not await _start_mode("horde", false):
		return _finish(1)
	await _frames(240)
	var S = _main.host.S
	S.horde.t = DirHorde.capTicksOf(S) - 300   # the time limit brought near instead of waited out
	var ok: bool = await _until(func(): return _ui.is_pause_menu_open() and bool(_ui._pm_over), 90.0)
	await _frames(600)
	print("Q SMOKE endcard card=%s over=%d frames_on_card=600" % [str(ok), int(S.horde.over)])
	_finish(0 if ok else 1)


func _pk_start() -> void:
	var S = _main.host.S
	_pk = {"t0": int(S.horde.t), "out": [{}, {}], "wind": [0, 0], "fleeing": false, "flee_hit": [0, 0], "flee_ticks": 0, "hp0": [float(S.fighters[0].hp), float(S.fighters[1].hp)]}


func _pk_report(tag: String, seats: int) -> void:
	if _pk.is_empty():
		return
	var S = _main.host.S
	var ticks: int = int(S.horde.t) - int(_pk.t0)
	var mins: float = ticks / 3600.0
	if mins <= 0.0:
		return
	for k in range(seats):
		var hit: int = int(_pk.out[k].get("hit", 0))
		var calm_min: float = (ticks - int(_pk.flee_ticks)) / 3600.0
		print("Q pack %s seat=%d minutes=%.2f blows_landed=%d a_minute=%.1f a_minute_without_the_apart_flight=%.1f windups_a_minute=%.1f outcomes=%s health_left=%.0f of %.0f downs=%s" % [tag, k + 1, mins, hit, hit / mins, (hit - int(_pk.flee_hit[k])) / calm_min, int(_pk.wind[k]) / mins, JSON.stringify(_pk.out[k]), float(S.fighters[k].hp), float(_pk.hp0[k]), str(S.fighters[k].hd.downs)])


# ------------------------------------------------------------------ input

func _press(dev: int, button: int, down: bool) -> void:
	if _main != null and _main._build_queue.size() > 0 and _case == "diag3":
		print("Q diag3 press dev=%d button=%d down=%s queue=%d" % [dev, button, str(down), _main._build_queue.size()])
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
	if _flee.has(s):
		var fl: Array = _flee[s]
		if _frame < int(fl[0]):
			if float(st.mx) != float(fl[1]):
				st.mx = float(fl[1])
				_axis(s, JOY_AXIS_LEFT_X, float(fl[1]))
			if float(st.my) != 0.0:
				st.my = 0.0
				_axis(s, JOY_AXIS_LEFT_Y, 0.0)
			if bool(st.guard):
				st.guard = false
				_press(s, JOY_BUTTON_LEFT_SHOULDER, false)
			return
		_flee.erase(s)
		st.mx = 99.0
		st.my = 99.0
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
	if _aim and S.hordeOn:
		_bot_aim(s, st, me, T)
		return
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
		var hold_len: int = 3
		if _hold_bot and not S.hordeOn and b == JOY_BUTTON_B:
			hold_len = 50
		_press(s, b, true)
		st.held.append([b, _frame + hold_len])
		if _hold_bot and not S.hordeOn and u > 0.9:
			_axis(s, JOY_AXIS_RIGHT_X, 1.0 if _rng.randf() < 0.5 else -1.0)
			st.rs_until = _frame + 45
	if _hold_bot and st.has("rs_until") and _frame >= int(st.rs_until):
		st.erase("rs_until")
		_axis(s, JOY_AXIS_RIGHT_X, 0.0)


## The house-sending player (EP, 22 December). It gets behind its target (the body between it and the house), holds for _aim_hold ticks and lets
## go: the case "smash" holds B with the left stick toward the house; "smashrs" holds the right stick toward it. It pushes toward the nearest
## standing house whose near wall is within 15 bh of it, else toward the nearest one past the target. It never guards.
const AIM_HOLDS: int = 184
const AIM_WALL: float = 15.0 * 75.0

## The house ahead of x going `way`: {"b": index, "wall": units to its near wall}, the nearest within 15 bh; {} when there is none.
func _house_ahead(x: float, way: float) -> Dictionary:
	var S = _main.host.S
	var best: Dictionary = {}
	for b in S.buildings:
		if not b.alive:
			continue
		var d: float = SimWrap.sdx(x, b.x) * way
		var wall: float = d - float(b.w) * 0.5
		if d > 0.0 and wall <= AIM_WALL and (best.is_empty() or wall < float(best.wall)):
			best = {"b": int(b.idx), "wall": wall}
	return best


func _bot_aim(s: int, st: Dictionary, me, T) -> void:
	var S = _main.host.S
	var now: int = int(_main.host.ticks)
	var mx: float = 0.0
	var my: float = 0.0
	if T != null:
		var dx: float = SimWrap.sdx(me.x, T.x)
		var dy: float = T.y - me.y
		if _staged and not st.has("until"):
			st.way = 1.0 if dx > 0.0 else -1.0
		if not _staged and not st.has("until"):
			var way: float = 0.0
			var near: float = INF
			for b in S.buildings:
				if not b.alive:
					continue
				var dm: float = SimWrap.sdx(me.x, b.x)
				var wm: float = absf(dm) - float(b.w) * 0.5
				if wm >= 75.0 and wm <= AIM_WALL and wm < near:
					near = wm
					way = 1.0 if dm > 0.0 else -1.0
			if way == 0.0:
				for b in S.buildings:
					if not b.alive:
						continue
					var dt: float = SimWrap.sdx(T.x, b.x)
					var wt: float = absf(dt) - float(b.w) * 0.5
					if wt >= 75.0 and wt < near:
						near = wt
						way = 1.0 if dt > 0.0 else -1.0
			st.way = way
		if T != null:
			_ty = T.y
			_tref = T
			_mref = me
		var way2: float = float(st.get("way", 1.0))
		var behind: bool = dx * way2 > 0.0
		if st.has("until"):
			_stop_watch(st, me, way2)
			mx = way2 if not _aim_rs else 0.0
			var go: bool = now >= int(st.until)
			if _staged:
				go = DirBeamMove.fullNow(me) or now - int(st.from) >= 150
			if _mix:
				if _mode == "late":
					if go and not st.has("push_at"):
						st.push_at = now
					mx = way2 if st.has("push_at") else 0.0
					go = st.has("push_at") and now - int(st.push_at) >= 6
				elif _mode != "held":
					mx = 0.0
			if go:
				st.erase("push_at")
				var ha: Dictionary = _house_ahead(me.x, way2)
				print(_release_line(st, now, me, way2, ha, behind, dx))
				_aim_off(s, st)
				st.next = _frame + 45
		else:
			var px: float = SimWrap.sdx(me.x, T.x - way2 * 100.0)
			if _staged:
				var close: bool = absf(dx) < 220.0 and absf(dy) < 120.0
				if close and _houses(me.x, way2, dx).is_empty():   # no house that way: cross to the other side of the body
					if _frame >= int(st.get("cross_until", 0)):
						st.cross_until = _frame + 60
						st.cross_to = way2
				if _frame < int(st.get("cross_until", 0)):
					px = SimWrap.sdx(me.x, T.x + float(st.cross_to) * 160.0)
			if absf(px) > 60.0:
				mx = 1.0 if px > 0.0 else -1.0
			if absf(dy) > 80.0:
				my = -1.0 if dy > 0.0 else 1.0
			if _elig and _staged:   # stay low, so the enemies that come are under the roofs
				var up: float = me.y - WorldTerrain.groundY(S, me.x, me.z)
				if up > 110.0:
					my = 1.0
				elif up > 40.0 and my < 0.0:
					my = 0.0
			var late: bool = not _staged and _frame >= int(st.next) + 180   # it can't get behind: hold from where it is
			if int(_am.holds) < AIM_HOLDS and _frame >= int(st.next) and absf(dx) < 220.0 and absf(dy) < 120.0 and (behind or late) and (not _staged or not _houses(me.x, way2, dx).is_empty()):
				st.from = now
				st.until = now + 70
				_am.holds += 1
				if _staged:
					st.houses = _houses(me.x, way2, dx)
					print("Q hold n=%d tick=%d houses=%s" % [int(_am.holds), now, ",".join(st.houses.map(func(v): return str(v)))])
					st.tgt = S.fighters.find(T)
					var mk: int = int(S.horde.mark[0])
					st.mk = mk == int(st.tgt)
					st.a0 = rad_to_deg(atan2(absf(T.y - me.y), dx * way2))
					st.dyc = 99.0
					st.off = "-"
				if _mix:
					var low: String = MODES[0]
					for m in MODES:
						if int(_thrown[m]) < int(_thrown[low]):
							low = m
					_mode = low
					_aim_rs = _mode == "rs"
				if _aim_rs:
					_axis(s, JOY_AXIS_RIGHT_X, way2)
				else:
					_press(s, JOY_BUTTON_B, true)
				mx = way2 if not _aim_rs else 0.0
				if _mix and _mode != "held":
					mx = 0.0
				my = 0.0
	elif st.has("until"):
		_aim_off(s, st)
	if mx != float(st.mx):
		st.mx = mx
		_axis(s, JOY_AXIS_LEFT_X, mx)
	if my != float(st.my):
		st.my = my
		_axis(s, JOY_AXIS_LEFT_Y, my)


## During a staged hold: whether the stop of Game Design §10 point 4 ought to apply. dyc: the height difference (bh) when the body first came level
## within 1.2 bh, before passing (99: it never did). off: why the stop does not apply (sent flying, or the mark moved).
func _stop_watch(st: Dictionary, me, way: float) -> void:
	var S = _main.host.S
	var tg: int = int(st.get("tgt", -1))
	if tg < 0 or not st.has("a0"):
		return
	var M = S.fighters[tg]
	var dx: float = SimWrap.sdx(me.x, M.x) * way
	if dx < 0.0:
		return
	if bool(st.mk) and int(S.horde.mark[0]) != tg:
		st.off = "remarked"
	elif String(M.state) in ["launched", "juggled", "dropped", "down"] or DirHorde.broken(M):
		st.off = "sent-flying"
	if float(st.dyc) > 98.0 and dx <= 90.0:
		st.dyc = (M.y - me.y) / 75.0


## A house within 15 bh the way it pushes, with its near wall farther off than the body.
func _beyond(x: float, way: float, dx: float) -> bool:
	var ha: Dictionary = _house_ahead(x, way)
	return not ha.is_empty() and float(ha.wall) > dx * way


func _release_line(st: Dictionary, now: int, me, way: float, ha: Dictionary, behind: bool, dx: float) -> String:
	var S = _main.host.S
	var beyond: bool = not ha.is_empty() and float(ha.wall) > dx * way
	var hs: Array = st.get("houses", [])
	var tg: int = int(st.get("tgt", -1))
	var gap: float = SimWrap.sdx(me.x, S.fighters[tg].x) if tg >= 0 else 0.0
	var k: int = int(S.horde.mark[0]) if S.hordeOn else -1
	var up: float = 0.0
	var tst: String = "-"
	if tg >= 0:
		var o = S.fighters[tg]
		up = (o.y - WorldTerrain.groundY(S, o.x, o.z)) / 75.0
		tst = String(o.state)
	var ah: Array = _houses(me.x, way, dx)
	var cls: String = _house_classes(me.x, way, dx)
	return ("Q cls n=%d %s\n" % [int(_am.holds), cls]) + ("Q stop n=%d mk=%s a0=%.0f dyc=%.2f off=%s\n" % [int(_am.holds), str(st.get("mk", false)), float(st.get("a0", -1.0)), float(st.get("dyc", 99.0)), str(st.get("off", "-"))]) + "Q release ahead=%s marked=%s tgt_up=%.1f tgt_state=%s gap_bh=%.1f passed=%s houses=%s mode=%s n=%d tick=%d stick=%d held=%d way=%.0f house=%d wall_bh=%.1f behind=%s beyond=%s body_bh=%.1f tier=%.0f stage=%d full=%s" % [",".join(ah.map(func(v): return str(v))) if not ah.is_empty() else "-", str(k >= 0 and k == tg), up, tst, absf(gap) / 75.0, str(gap * way < 0.0), ",".join(hs.map(func(v): return str(v))) if not hs.is_empty() else "-", _mode, int(_am.holds), now, int(S.tick), now - int(st.from), way, int(ha.get("b", -1)), float(ha.get("wall", -75.0)) / 75.0, str(behind), str(beyond), dx * way / 75.0, float(me.tier), DirBeamMove.stage(me), str(DirBeamMove.fullNow(me))]


## Every standing building within 15 bh ahead and past the enemy, at any depth, by what would rule it out of an aimed smash (positive z is toward the
## camera). This is what a player could point at, not what the game takes.
func _house_classes(x: float, way: float, dx: float) -> String:
	var S = _main.host.S
	var near: Dictionary = {}
	for bi in WorldStructures.near(S, x, AIM_WALL):
		near[bi] = true
	var n: Dictionary = {}
	var over: PackedStringArray = PackedStringArray()
	for b in S.buildings:
		if not b.alive:
			continue
		var d: float = SimWrap.sdx(x, b.x) * way
		var wall: float = d - float(b.w) * 0.5
		if not (d > 0.0 and wall <= AIM_WALL and wall > dx * way):
			continue
		var k: String = "eligible"
		if not near.has(int(b.idx)) or b.z > WorldBrunt.BR_Z_FRONT or -b.z > WorldBrunt.BR_Z_BACK:
			k = "in-front-of-the-street" if b.z > 0.0 else "behind-the-street"
		elif WorldSettle.noTarget(b.landmark) or not WorldBrunt.isHouse(b):
			k = "not-a-house"
		elif _ty > WorldStructures.baseY(S, b) + WorldStructures.curH(b) + 40.0:
			k = "enemy-above-its-roof"
			over.append("%.1f" % [(_ty - WorldStructures.baseY(S, b) - WorldStructures.curH(b)) / 75.0])
		elif _tref != null:
			var at: PackedFloat64Array = DirLaunch._coneAt(S, _tref, int(b.idx), way, DirLaunch._lineSlope(_mref, _tref), DirSwing.actualFrame(S))
			if at[0] <= 0.0:
				k = "behind-the-enemy"
			elif not DirLaunch._inConeDeg(45.0, at):
				k = "past-the-angle"
		n[k] = int(n.get(k, 0)) + 1
	return (",".join(n.keys().map(func(key): return "%s:%d" % [key, int(n[key])])) if not n.is_empty() else "-") + " over=" + (";".join(over) if not over.is_empty() else "-")


## Staged: every standing house whose near wall is within 15 bh ahead the way the body is, and farther off than the body.
func _houses(x: float, way: float, dx: float) -> Array:
	var S = _main.host.S
	var out: Array = []
	if _elig:
		for bi in WorldStructures.near(S, x, AIM_WALL):
			var h = S.buildings[bi]
			if not h.alive or WorldSettle.noTarget(h.landmark) or not WorldBrunt.isHouse(h):
				continue
			if h.z > WorldBrunt.BR_Z_FRONT or -h.z > WorldBrunt.BR_Z_BACK or _ty > WorldStructures.baseY(S, h) + WorldStructures.curH(h) + 40.0:
				continue
			var wl: float = SimWrap.sdx(x, WorldBrunt.nearEdge(h, way, WorldBrunt.faceZ(h))) * way
			if wl > 0.0 and wl <= AIM_WALL and wl > dx * way:
				out.append("%d@%.1f" % [int(h.idx), wl / 75.0])
		return out
	for b in S.buildings:
		if not b.alive:
			continue
		var d: float = SimWrap.sdx(x, b.x) * way
		var wall: float = d - float(b.w) * 0.5
		if d > 0.0 and wall <= AIM_WALL and wall > dx * way:
			out.append("%d@%.1f" % [int(b.idx), wall / 75.0])
	return out


func _aim_off(s: int, st: Dictionary) -> void:
	st.erase("push_at")
	if _aim_rs:
		_axis(s, JOY_AXIS_RIGHT_X, 0.0)
	else:
		_press(s, JOY_BUTTON_B, false)
	st.erase("until")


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
	return h != null and h.S != null and h.match_job == null and h.load_job == null and h.S.fighters.size() >= 2 and _main._build_queue.is_empty() and (_main.boot == null or not _main.boot.running())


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
	if not _old and _qseed >= 0:
		# the game's own data plays one planet in every match (data/biomes/world.json, random off), so a named seed draws its planet and landing
		# place from the pool here, as the data would with random on (5 planets by 3 landing places)
		WorldDefault.setForTest("planet", true)
		_ui.mark_match_played()
		_main.set("_menu_seed", _qseed)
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
	if not _p1kb:
		await _tap(JOY_BUTTON_DPAD_RIGHT)
	print("Q setup p1 now %s" % str(_ui._menu_cfg.get("p1")))
	if mode == "horde":
		await _page_rows()
	if mode == "horde" and _case.begins_with("crash"):
		if not await _set_pace(_pace_want):
			return false
	var old: Array = _mark()
	if _qseed >= 0:
		_main.set("_menu_seed", _qseed)
	var t_press: int = Time.get_ticks_msec()
	if not await _choose("start"):
		return false
	if _case == "crashn":
		_give_pad_one()   # as the game does with a controller plugged in; without it a press while loading would join player two
		await _watch_loading()
	var ok: bool = await _until(func(): return not _ui.is_start_menu_open() and _ready_match() and _is_new(old), 90.0)
	if not ok:
		print("Q FAIL %s: no new match 90 s after Start" % mode)
		return false
	if not _p1kb:
		_give_pad_one()
	var S = _main.host.S
	if not _old:
		_rng.seed = hash([int(_main.host.seed), "pilot"])
	var drawn: Array = WorldDefault.draw(int(_main.host.seed)) if (not _old and _qseed >= 0) else [WorldDefault.K_FIXED.planet, WorldDefault.K_FIXED.touch]
	var near: int = S.buildings.filter(func(b): return absf(SimWrap.sdx(S.fighters[0].x, b.x)) < 3000.0).size()
	print("Q pilot dice=%d planet=%d landing=%d buildings=%d buildings_near=%d old=%s" % [_rng.seed, drawn[0], drawn[1], S.buildings.size(), near, str(_old)])
	print("Q switch aimedSmash=%s meetOn=%s" % [str(DirLaunch.data().get("aimedSmash", {}).get("enabled", "absent")), str(S.meetOn)])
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
		_logs_now("after_save")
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
	print("Q tilt max_deg=%.2f frames_over_0.05=%d feed_lines=%s" % [_htmax, _ht_play, JSON.stringify(_lines)])


func _finish(code: int) -> void:
	_done = true
	_report()
	if _case != "pilecharge" and _case != "duel":
		_slide_report(_case)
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


func _json(path: String):
	return JSON.parse_string(FileAccess.get_file_as_string("res://" + path))


## The new items read from the program's own pack and code (not the picture, not the feel).
func _check_new() -> void:
	var rig = _main.split_rig
	print("Q new height_tilt=%s ht_horizon=%s ht_cap=%s HT_HORIZON=%s HT_CAP=%s calm_sweep=%s" % [str(rig.height_tilt), str(rig.ht_horizon), str(rig.ht_cap), str(CamParams.HT_HORIZON), str(CamParams.HT_CAP), str(rig.calm_sweep)])
	print("Q new POC_TWO_PACE=%s POC_TWO_LEAD=%s POC_TWO_LEAD_MAX=%s POC_TWO_LEAD_PART=%s POC_TWO_LEAD_PICK=%s POC_TWO_LEAD_IN=%s" % [str(CamParams.POC_TWO_PACE), str(CamParams.POC_TWO_LEAD), str(CamParams.POC_TWO_LEAD_MAX), str(CamParams.POC_TWO_LEAD_PART), str(CamParams.POC_TWO_LEAD_PICK), str(CamParams.POC_TWO_LEAD_IN)])
	var hd = SimHorde.data()
	print("Q new horde enabled=%s play.rear=%s" % [str(hd.enabled), JSON.stringify(hd.play.get("rear"))])
	var ai = _json("data/director/ai.json")
	var it = _json("data/director/interrupts.json")
	var gc = ai.get("grabCharge", {})
	print("Q new grabCharge_enabled=%s set_medium=%s holdOther=%s sees=%s holdCount=%s" % [str(it.get("grabCharge", {}).get("enabled")), JSON.stringify(gc.get("set", {}).get("levels.medium.brawl.holdAnswer")), JSON.stringify(gc.get("holdOther")), JSON.stringify(gc.get("sees")), JSON.stringify(gc.get("holdCount")).substr(0, 90)])
	print("Q new dials_file horizon=%s cap=%s" % [JSON.stringify(_json("data/dev/dials.json").dials.horizon.steps.map(func(x): return x.value)), JSON.stringify(_json("data/dev/dials.json").dials.cap.steps.map(func(x): return x.degrees))])


func _check_new2() -> void:
	print("Q new2 plain_fight_on=%s down.lastGrace=%s pile_on_teaching=%s horde_plate_stage=%s" % [str(DirPlainFight.on()), str(SimHorde.data().down.get("lastGrace")), str(UiData.feature("pile_on_teaching")), str(UiData.feature("horde_plate_stage"))])
	var cam = _json("data/camera/swing.json")
	print("Q new2 camera pieces: swingLine=%s layoutCalmNormal=%s pileOnTips=%s restLens=%s" % [str(cam.pieces.get("swingLine")), str(cam.pieces.get("layoutCalmNormal")), str(cam.pieces.get("pileOnTips")), str(cam.pieces.get("restLens"))])
	print("Q new2 animation: rush_brace=%s follow_through=%s follow_through_pieces=%d" % [str(RenderAnim.rush_brace), str(RenderAnim.follow_through), int(AnimData.follow_through.get("pieces", {}).size())])
	var dials = _json("data/dev/dials.json").dials
	print("Q new2 dials in the pack: %s speed key=%s steps=%s" % [str(dials.keys()), str(dials.speed.get("key")), JSON.stringify(dials.speed.steps.map(func(x): return [x.get("label"), x.get("level")]))])
	print("Q new2 speed level at start: dash=%s" % str(_main.host.vfx.dash.level()))


# ------------------------------------------------------------------ the cases

func _run() -> void:
	if not await _until(func(): return get_tree().current_scene != null and "host" in get_tree().current_scene and get_tree().current_scene.ui_hud != null, 120.0):
		print("Q FAIL no main scene in 120 s")
		_finish(3)
		return
	_main = get_tree().current_scene
	_ui = _main.ui_hud
	_main.host.drained.connect(_on_drained)
	print("Q main after %d ms" % (Time.get_ticks_msec() - _t0))
	if _case.begins_with("walk"):
		_check_switches()
		await call("_case_" + _case)
		return
	if not await _until(func(): return _ready_match(), 120.0):
		print("Q FAIL no boot match in 120 s")
		_finish(3)
		return
	await _frames(180)
	print("Q boot_state T=%.2f ticks=%d paused=%s howto=%s start_menu=%s pause=%s notice=%s" % [float(_main.host.S.T), int(_main.host.ticks), str(_main.host.paused), str(_ui._howto_open), str(_ui.is_start_menu_open()), str(_ui.is_pause_menu_open()), str(_ui._notice_open)])
	await _close_howto()
	print("Q booted after %d ms, window=%s hud_screen=%s" % [Time.get_ticks_msec() - _t0, str(get_window().size), str(_ui.layout.vp)])
	_check_switches()
	_check_new()
	_check_new2()
	await call("_case_" + _case)


## Pile-On, one player, a few minutes with the new speed: the observer reads refill, entrance, circling and far bodies; one flight away from the pack; then the three dials and the report.
func _case_solo() -> void:
	if not await _start_mode("horde", false):
		return _finish(1)
	_watch_start("solo")
	_bots = [0]
	_obs_start()
	_pk_start()
	var d = SimHorde.data()
	print("Q horde_data respawn=%s farFlatOut=%s farBh=%s entryEaseTicks=%s enabled=%s" % [JSON.stringify(d.respawn), str(d.play.get("farFlatOut")), str(d.play.get("farBh")), str(d.play.get("entryEaseTicks")), str(d.enabled)])
	var t0: int = Time.get_ticks_msec()
	var how: String = ""
	var fled: int = 0
	while true:
		how = await _play_to_end(25.0, 0)
		if how == "ended":
			break
		var el: float = (Time.get_ticks_msec() - t0) / 1000.0
		if el > 90.0 and fled == 0 and _ready_match() and int(_main.host.S.horde.wave) >= 1:
			fled = 1
			print("Q flee seat0 right 6 s at %.0f s %s" % [el, _where()])
			_flee[0] = [_frame + 360, 1.0]
		if el > 150.0 and fled == 1 and _ready_match():
			fled = 2
			print("Q flee seat0 left 6 s at %.0f s %s" % [el, _where()])
			_flee[0] = [_frame + 360, -1.0]
		if el > 270.0:
			how = "cap"
			break
	_result("solo", how)
	_pk_report("solo", 1)
	_watch_end()
	_obs_report()
	await _dials_and_report()
	await _quit_mid_match()


## The pack observer: each sim tick, for the three places (slots 2 to 4).
func _obs_start() -> void:
	_obs = {"tick": -1, "prev": {}, "fall": {}, "delay": {}, "gap": [], "arr": {}, "arr_len": [], "arr_tail": [], "arr_max": [], "near": [], "far": [], "far_d": 0.0, "hold": 0, "ticks": 0, "dmax": 0.0, "pmax": 0.0, "mid": [], "far_ph": {}, "bins": {}, "pprev": null}


func _obs_step() -> void:
	if _obs.is_empty() or _main == null or not _ready_match() or _cat() != "play":
		return
	var S = _main.host.S
	if not S.hordeOn or S.horde == null:
		return
	var tick: int = int(S.tick)
	if tick == int(_obs.tick):
		return
	if tick < int(_obs.tick):
		_obs.prev = {}
	_obs.tick = tick
	_obs.ticks += 1
	var p0 = S.fighters[0]
	if _obs.pprev != null and not p0.out:
		_obs.pmax = maxf(float(_obs.pmax), sqrt(pow(SimWrap.sdx(_obs.pprev[0], p0.x), 2.0) + pow(float(p0.y) - float(_obs.pprev[1]), 2.0)) / float(DirBands.BH))
	_obs.pprev = [float(p0.x), float(p0.y)]
	var bh: float = float(DirBands.BH)
	for k in range(SimHorde.seats, mini(SimHorde.placeEnd(), S.fighters.size())):
		var f = S.fighters[k]
		var pv = _obs.prev.get(k)
		if pv != null:
			if f.out and not pv.out:
				_obs.fall[k] = tick
				var dl: int = int(f.hd.t) - tick
				_obs.delay[dl] = int(_obs.delay.get(dl, 0)) + 1
			elif pv.out and not f.out:
				if _obs.fall.has(k):
					_obs.gap.append(tick - int(_obs.fall[k]))
				_obs.arr[k] = []
			if not f.out and not pv.out:
				var step: float = sqrt(pow(SimWrap.sdx(pv.x, f.x), 2.0) + pow(float(f.y) - float(pv.y), 2.0))
				if int(f.hd.phase) == 1 and _obs.arr.has(k):
					_obs.arr[k].append(step / bh)
				else:
					if _obs.arr.has(k):
						var a: Array = _obs.arr[k]
						if a.size() > 8:
							_obs.arr_len.append(a.size())
							_obs.arr_max.append(snappedf(a.max(), 0.01))
							_obs.arr_tail.append(a.slice(a.size() - 8).map(func(x): return snappedf(x, 0.01)))
						_obs.arr.erase(k)
					if int(f.hd.phase) == 2 and f.rush == null and int(f.hd.kind) != 0 and String(f.state) != "launched":
						var m: int = int(S.horde.mark[k])
						if m >= 0 and m < SimHorde.seats and not S.fighters[m].out:
							var dd: float = DirBands.dist(f, S.fighters[m]) / bh
							var full: float = SimFighter.flightSpeed(S, f, true) * SimConst.DT
							if full > 0.0:
								var r: float = step / full
								if dd > 19.0:
									_obs.far.append(snappedf(r, 0.01))
									_obs.far_d = maxf(float(_obs.far_d), dd)
								elif dd > 5.0:
									_obs.near.append(snappedf(r, 0.01))
								var bin: String = "0-5" if dd <= 5.0 else ("5-12" if dd <= 12.0 else ("12-19" if dd <= 19.0 else ">19"))
								if not _obs.bins.has(bin):
									_obs.bins[bin] = []
								_obs.bins[bin].append(snappedf(r, 0.01))
		if not f.out and int(f.hd.kind) != 0 and String(f.state) != "launched":
			var m2: int = int(S.horde.mark[k])
			if m2 >= 0 and m2 < SimHorde.seats and not S.fighters[m2].out:
				var d2: float = DirBands.dist(f, S.fighters[m2]) / bh
				_obs.dmax = maxf(float(_obs.dmax), d2)
				if d2 > 19.0:
					var ph: String = str(int(f.hd.phase))
					_obs.far_ph[ph] = int(_obs.far_ph.get(ph, 0)) + 1
		_obs.prev[k] = {"x": float(f.x), "y": float(f.y), "out": bool(f.out)}


func _pct(a: Array, p: float) -> float:
	if a.is_empty():
		return -1.0
	var b: Array = a.duplicate()
	b.sort()
	return float(b[mini(b.size() - 1, int(floor(p * b.size())))])


func _obs_report() -> void:
	var o: Dictionary = _obs
	print("Q obs ticks=%d falls_seen=%s refill_delay_set(ticks:count)=%s" % [int(o.ticks), str(o.fall.size()), JSON.stringify(o.delay)])
	var g: Array = o.gap
	print("Q obs fall_to_next_arrival n=%d min=%s p50=%s p90=%s max=%s ticks (30 = half a second)" % [g.size(), str(_pct(g, 0.0)), str(_pct(g, 0.5)), str(_pct(g, 0.9)), str(_pct(g, 1.0))])
	print("Q obs entrances n=%d length_ticks p50=%s max=%s; peak_step_bh_per_tick p50=%s" % [o.arr_len.size(), str(_pct(o.arr_len, 0.5)), str(_pct(o.arr_len, 1.0)), str(_pct(o.arr_max, 0.5))])
	for i in range(mini(4, o.arr_tail.size())):
		print("Q obs entrance_last8_steps_bh %s" % str(o.arr_tail[i]))
	var falling: int = 0
	for t in o.arr_tail:
		var ok: bool = true
		for i in range(1, 8):
			if float(t[i]) > float(t[i - 1]) + 0.011:
				ok = false
		if ok:
			falling += 1
	print("Q obs entrances_last8_steps_nonincreasing=%d of %d" % [falling, o.arr_tail.size()])
	for bn in o.bins:
		print("Q obs circling_ratio_by_distance_bh %s n=%d p50=%s p90=%s max=%s" % [bn, o.bins[bn].size(), str(_pct(o.bins[bn], 0.5)), str(_pct(o.bins[bn], 0.9)), str(_pct(o.bins[bn], 1.0))])
	print("Q obs circling_speed_vs_flat_out near(5..19bh) n=%d p50=%s p90=%s | far(>19bh) n=%d p50=%s p90=%s max_dist_bh=%s any_phase_max_dist_bh=%s player_peak_bh_per_tick=%s far_samples_by_phase=%s" % [o.near.size(), str(_pct(o.near, 0.5)), str(_pct(o.near, 0.9)), o.far.size(), str(_pct(o.far, 0.5)), str(_pct(o.far, 0.9)), str(snappedf(float(o.far_d), 0.1)), str(snappedf(float(o.dmax), 0.1)), str(snappedf(float(o.pmax), 0.01)), JSON.stringify(o.far_ph)])


func _key(code: int, shift: bool = false, ctrl: bool = false) -> void:
	for down in [true, false]:
		var k := InputEventKey.new()
		k.keycode = code
		k.physical_keycode = code
		k.shift_pressed = shift
		k.ctrl_pressed = ctrl
		k.pressed = down
		Input.parse_input_event(k)
		await _frames(6)


func _dials_state(tag: String) -> void:
	var D = _main.dials
	var r = SimHorde.data().respawn
	var rig = _main.split_rig
	print("Q dials %s step=%s respawn=%s rig pile_top_speed=%s lunge_gentle=%s ht_horizon=%s ht_cap=%s extra_settings=%s dev_keys=%s" % [tag, JSON.stringify(D.step), JSON.stringify(r), str(rig.pile_top_speed), str(rig.lunge_gentle), str(rig.ht_horizon), str(rig.ht_cap), str(UiFeedback.extra_settings), str(_main.dev_keys)])
	print("Q dials %s line='%s'" % [tag, D.line()])


func _report_settings_line(tag: String) -> void:
	var text: String = _ui.feedback_report()
	var found: Array = []
	for ln in text.split("\n"):
		if ln.to_lower().contains("settings") or ln.contains("dial_"):
			found.append(ln)
	print("Q report %s settings_lines=%s" % [tag, JSON.stringify(found)])


func _dials_and_report() -> void:
	if not _ready_match():
		return
	_bots_off()
	_dials_state("start")
	_report_settings_line("start")
	await _key(KEY_F5)
	_dials_state("after_F5")
	await _key(KEY_F12)
	_dials_state("after_F12")
	await _key(KEY_F12, false, true)
	_dials_state("after_CtrlF12")
	await _key(KEY_F5, false, true)
	_dials_state("after_CtrlF5")
	await _key(KEY_F5, false, true)
	_dials_state("after_CtrlF5_twice")
	await _key(KEY_F4, false, true)
	_dials_state("after_CtrlF4")
	await _key(KEY_F4, false, true)
	_dials_state("after_CtrlF4_twice")
	await _key(KEY_F3, false, true)
	print("Q dials speed press1: step=%s dash_level=%s note='%s'" % [str(_main.dials.step.get("speed")), str(_main.host.vfx.dash.level()), str(_main.dials.note_text)])
	await _key(KEY_F3, false, true)
	print("Q dials speed press2: step=%s dash_level=%s note='%s'" % [str(_main.dials.step.get("speed")), str(_main.host.vfx.dash.level()), str(_main.dials.note_text)])
	await _key(KEY_F3, false, true)
	print("Q dials speed press3: step=%s dash_level=%s note='%s'" % [str(_main.dials.step.get("speed")), str(_main.host.vfx.dash.level()), str(_main.dials.note_text)])
	print("Q dials note_shown=%s '%s'" % [str(_main.dials.note_left > 0.0), str(_main.dials.note_text)])
	_report_settings_line("after_three")
	await _key(KEY_F9)
	await _frames(30)
	_logs_now("after_F9_with_dials")
	_dump_dial_lines()
	await _key(KEY_F5, true)
	await _key(KEY_F12, true)
	await _key(KEY_F12, true, true)
	await _key(KEY_F5, true, true)
	await _key(KEY_F5, true, true)
	await _key(KEY_F4, true, true)
	await _key(KEY_F4, true, true)
	_dials_state("after_back_one_each")
	print("Q dials replay_armed=%s" % str(_main.host.recorder.armed))


func _mode_step() -> void:
	if _main == null or _main.split_rig == null or not _ready_match():
		return
	var m: String = str(_main.split_rig._mode_name())
	if m != _mode_last:
		_mode_last = m
		if _modes.size() < 400:
			_modes.append([snappedf(float(_main.host.S.T), 0.1), m])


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
	_jw = {"until": Time.get_ticks_msec() + 10000, "frames": 0, "worst": 0.0, "at": "-", "over33": 0, "over100": 0}
	await _tap(JOY_BUTTON_A, 1)
	var joined: bool = await _until(func(): return _ready_match() and not _main.host.S.fighters[1].out and _main.host.S.fighters[1].ai == null, 10.0)
	print("Q join pressed_at_T=%.2f joined=%s now_T=%.2f" % [t_join, str(joined), float(_main.host.S.T)])
	if not joined:
		print("Q FAIL player two did not join")
		return _finish(1)
	print("Q seats after_join %s" % _seats())
	_bots = [0, 1]
	_obs_start()
	_pk_start()
	await _frames(600)
	await _until(func(): return Time.get_ticks_msec() >= int(_jw.until), 12.0)
	_jw_report()
	_watch_end()
	_watch_start("first_run")
	print("Q rig_mode_before_apart=%s" % str(_main.split_rig._mode_name()))
	_flee[0] = [_frame + 420, -1.0]
	_flee[1] = [_frame + 420, 1.0]
	_pk.fleeing = true
	var ft: int = int(_main.host.S.horde.t)
	await _frames(480)
	_pk.fleeing = false
	_pk.flee_ticks = int(_main.host.S.horde.t) - ft
	print("Q rig_mode_after_apart=%s modes=%s" % [str(_main.split_rig._mode_name()), JSON.stringify(_modes)])
	print("Q rig reasons=%s" % JSON.stringify(_main.split_rig.mode_change_reasons().slice(-8)))
	var how: String = await _play_to_end(480.0)
	print("Q rig modes_all=%s" % JSON.stringify(_modes))
	_obs_report()
	_result("two", how)
	_pk_report("two", 2)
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
		S = _main.host.S
		print("Q again at_start_untouched hordeOn=%s %s pads=%s" % [str(S.hordeOn), _seats(), str([_main.host.hub.slot_pad[0], _main.host.hub.slot_pad[1]])])
		if str(_main.host.hub.slot_device[0]) != "pad":
			print("Q again p1 lost its pad")
			_give_pad_one()
		_watch_start("play_again")
		_bots = [0, 1] if not S.fighters[1].out and S.fighters[1].ai == null else [0]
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
		_logs_now("after_F9")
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
	var out: Array = []
	var user: String = OS.get_environment("USERNAME")
	for n in DirAccess.get_files_at("user://reports"):
		var t: String = FileAccess.get_file_as_string("user://reports/" + n)
		var extra: String = ""
		if n.begins_with("log-"):
			extra = " has_this_runs_first_line=%s account_name_in_it=%d user_path_in_it=%s" % [str(t.contains("Q start case=" + _case)), t.countn(user), str(t.contains(":/Users/") or t.contains(":\\Users\\"))]
		out.append("%s %d%s" % [n, t.length(), extra])
	print("Q logs %s reports=%s" % [tag, str(out)])


## Far bodies: one player, flights away from the pack from the first wave, to read what the pack does beyond 19 body heights.
func _case_far() -> void:
	if not await _start_mode("horde", false):
		return _finish(1)
	_bots = [0]
	_obs_start()
	await _frames(600)
	for i in range(6):
		_flee[0] = [_frame + 420, 1.0 if i % 2 == 0 else -1.0]
		await _frames(420)
		await _frames(300)
	_obs_report()
	await _quit_mid_match()


# ------------------------------------------------------------------ the walk (a friend's first minutes, counted)

var _wn: int = 0                     # presses so far
var _pressing_last: bool = false
var _wdead: Array = []               # presses that changed nothing on the screen
var _wmax_note: String = ""


func _snap() -> String:
	var scr: String = ""
	if _main == null or _main.host == null:
		return "no main"
	var h = _main.host
	if bool(_ui._howto_open):
		scr = "HOW TO PLAY card page %d" % int(_ui._howto_page)
	elif _ui.is_start_menu_open():
		var rows: Array = _menu_rows()
		var lit: String = "" if rows.is_empty() else str(rows[clampi(int(_ui._menu_focus), 0, rows.size() - 1)])
		scr = "start menu page=%s lit=%s" % [str(_ui._menu_page), lit]
		if str(_ui._menu_page) == "setup":
			var c: Dictionary = _ui._menu_cfg
			scr += " [mode=%s players=%s p1=%s level=%s planet=%s]" % [str(c.get("mode")), str(c.get("players")), str(c.get("p1")), str(c.get("ai_level")), str(c.get("planet_size"))]
	elif _ui.is_pause_menu_open():
		var ids: Array = _pause_ids()
		scr = "pause list lit=%s%s%s" % [str(ids[clampi(int(_ui.pause_menu_focus()), 0, ids.size() - 1)]), " (quit question)" if bool(_ui._pm_quit) else "", " (new-match question)" if bool(_ui._pm_confirm) else ""]
	elif h.S == null or h.match_job != null or h.load_job != null:
		scr = "loading"
	else:
		scr = "match T=%.1f paused=%s hordeOn=%s" % [float(h.S.T), str(h.paused), str(h.S.hordeOn)]
	return scr


func _notice_on_screen() -> String:
	# the setup page's plan carries the notice's wrapped lines and its card: the whole notice, inside the screen, and does the page fit?
	if not _ui.is_start_menu_open() or str(_ui._menu_page) != "setup":
		return "-"
	var pl: Dictionary = _ui.menu_plan()
	var lines: Array = pl.get("notice_lines", [])
	var got: String = " ".join(PackedStringArray(lines.map(func(x): return str(x))))
	var want: String = UiMenu.notice(_ui._menu_cfg)
	var card: Rect2 = pl.get("notice_card", Rect2())
	var vp := Rect2(Vector2.ZERO, _ui.layout.vp)
	return "notice: whole=%s lines=%d card=%s screen=%s inside=%s fits=%s rail=%s mid=%s tight=%s page=%s" % [str(got.replace("  ", " ").strip_edges() == want.replace("  ", " ").strip_edges()), lines.size(), str(card), str(vp), str(vp.encloses(card) and card.size.y > 0.0), str(pl.get("fits")), str(pl.get("rail")), str(pl.get("mid")), str(pl.get("tight")), str(pl.get("page"))]


## One counted press: a pad button (dev 0). Prints what the screen was and became; a press that changed nothing is listed as dead.
func _wp(button: int, name: String, why: String) -> void:
	_wn += 1
	var before: String = _snap()
	var nb: String = _notice_on_screen()
	if button == JOY_BUTTON_A and before.contains("quit_yes"):
		print("Q walk press %d  A  on Close the game at ms=%d since launch: the program should close now" % [_wn, Time.get_ticks_msec()])
	await _tap(button, 0)
	await _frames(20)
	var after: String = _snap()
	var dead: bool = before == after
	if dead:
		_wdead.append(_wn)
	print("Q walk press %d  %s  (%s)  | %s  ->  %s%s | %s -> %s" % [_wn, name, why, before, after, "   ** NOTHING CHANGED **" if dead else "", nb, _notice_on_screen()])


## One counted press on the keyboard.
func _wk(code: int, name: String, why: String) -> void:
	_wn += 1
	var before: String = _snap()
	var nb: String = _notice_on_screen()
	if code == KEY_ENTER and before.contains("quit_yes"):
		print("Q walk press %d  Enter  on Close the game at ms=%d since launch: the program should close now" % [_wn, Time.get_ticks_msec()])
	for down in [true, false]:
		var k := InputEventKey.new()
		k.keycode = code
		k.physical_keycode = code
		k.pressed = down
		Input.parse_input_event(k)
		await _frames(4)
	await _frames(20)
	var after: String = _snap()
	var dead: bool = before == after
	if dead:
		_wdead.append(_wn)
	print("Q walk press %d  %s  (%s)  | %s  ->  %s%s | %s -> %s" % [_wn, name, why, before, after, "   ** NOTHING CHANGED **" if dead else "", nb, _notice_on_screen()])


func _pad_name(b: int) -> String:
	match b:
		JOY_BUTTON_A: return "A"
		JOY_BUTTON_B: return "B"
		JOY_BUTTON_START: return "Start (the menu button)"
		JOY_BUTTON_DPAD_DOWN: return "d-pad down"
		JOY_BUTTON_DPAD_UP: return "d-pad up"
		JOY_BUTTON_DPAD_LEFT: return "d-pad left"
		JOY_BUTTON_DPAD_RIGHT: return "d-pad right"
	return str(b)


func _key_name(c: int) -> String:
	match c:
		KEY_ENTER: return "Enter"
		KEY_ESCAPE: return "Esc"
		KEY_P: return "P"
		KEY_DOWN: return "Down"
		KEY_UP: return "Up"
		KEY_LEFT: return "Left"
		KEY_RIGHT: return "Right"
		KEY_SPACE: return "Space"
	return str(c)


## The start menu's rows: light `want` with the shortest run of d-pad (or arrow) presses, then accept. Returns false when it cannot.
func _wchoose(want: String, kb: bool) -> bool:
	for i in range(40):
		var rows: Array = _menu_rows()
		var at: int = rows.find(want)
		if at < 0:
			print("Q walk DEAD END: no row %s in %s" % [want, str(rows)])
			return false
		if at == int(_ui._menu_focus):
			if kb:
				await _wk(KEY_ENTER, "Enter", "choose %s" % want)
			else:
				await _wp(JOY_BUTTON_A, "A", "choose %s" % want)
			return true
		var fwd: int = (at - int(_ui._menu_focus) + rows.size()) % rows.size()
		var down: bool = fwd <= rows.size() - fwd
		if kb:
			await _wk(KEY_DOWN if down else KEY_UP, "Down" if down else "Up", "towards %s" % want)
		else:
			await _wp(JOY_BUTTON_DPAD_DOWN if down else JOY_BUTTON_DPAD_UP, "d-pad down" if down else "d-pad up", "towards %s" % want)
	print("Q walk DEAD END: could not light %s" % want)
	return false


## The same in the pause list (the d-pad's grid: ask UiPause where each press goes).
func _wchoose_pause(want: String, kb: bool) -> bool:
	for i in range(40):
		if not _ui.is_pause_menu_open():
			print("Q walk DEAD END: pause list closed while looking for %s" % want)
			return false
		var ids: Array = _pause_ids()
		var goal: int = ids.find(want)
		if goal < 0:
			print("Q walk DEAD END: no entry %s in %s" % [want, str(ids)])
			return false
		var from: int = clampi(int(_ui.pause_menu_focus()), 0, ids.size() - 1)
		if from == goal:
			if kb:
				await _wk(KEY_ENTER, "Enter", "choose %s" % want)
			else:
				await _wp(JOY_BUTTON_A, "A", "choose %s" % want)
			return true
		var p: Dictionary = _ui.pause_menu_plan()
		var dirs: Array = [[0, 1, JOY_BUTTON_DPAD_DOWN, KEY_DOWN], [0, -1, JOY_BUTTON_DPAD_UP, KEY_UP], [1, 0, JOY_BUTTON_DPAD_RIGHT, KEY_RIGHT], [-1, 0, JOY_BUTTON_DPAD_LEFT, KEY_LEFT]]
		var first: Dictionary = {from: [-1, -1]}
		var todo: Array = [from]
		while not todo.is_empty():
			var at: int = todo.pop_front()
			for d in dirs:
				var to: int = UiPause.moved(p, at, d[0], d[1])
				if to == at or first.has(to):
					continue
				first[to] = [d[2], d[3]] if at == from else first[at]
				todo.append(to)
		if not first.has(goal):
			print("Q walk DEAD END: no d-pad route to %s" % want)
			return false
		var step: Array = first[goal]
		if kb:
			await _wk(int(step[1]), _key_name(int(step[1])), "towards %s" % want)
		else:
			await _wp(int(step[0]), _pad_name(int(step[0])), "towards %s" % want)
	return false


func _first_tick_wait(t_press: int) -> bool:
	var ok: bool = await _until(func(): return _ready_match() and not bool(_main.host.paused) and int(_main.host.S.tick) > 0 and not _ui.is_start_menu_open(), 120.0)
	if ok:
		print("Q walk FIRST TICK of the run %d ms after the Start press (headless, indicative): %s" % [Time.get_ticks_msec() - t_press, _snap()])
		var S = _main.host.S
		print("Q walk the run: hordeOn=%s seats=%d wave=%s p1_device=%s p1_ai=%s" % [str(S.hordeOn), int(SimHorde.seats), str(S.horde.wave) if S.hordeOn else "-", str(_main.host.hub.slot_device[0]) if "hub" in _main.host else "?", str(S.fighters[0].ai != null)])
	else:
		print("Q walk DEAD END: no first tick within 120 s of Start")
	return ok


## A windowed run opens the start menu at boot (ui_hud.setup: notice_auto_allowed is false only for a headless display) and holds the first-run How to play card behind it
## (main.gd show_howto(true) lands in _notice_pending while the menu is open). This probe runs headless, so it does what the windowed boot does, by the same calls, before any press.
func _emulate_windowed_boot() -> void:
	await _until(func(): return _ready_match(), 120.0)
	await _frames(60)
	print("Q walk headless boot as it is: %s" % _snap())
	if bool(_ui._howto_open):
		_ui.hide_howto()
	_ui.show_start_menu(false)
	_ui.show_howto(true)
	await _frames(30)
	print("Q walk windowed boot emulated (the calls ui_hud.setup and main.gd make): %s; card pending behind the menu=%s; rows=%s" % [_snap(), str(not (_ui._notice_pending as Array).is_empty()), str(_menu_rows())])


## A cold start to the first tick of a Pile-On, pad only, no choice changed on the setup page. `kb` does it on the keyboard.
func _walk_to_pile_on(kb: bool, easy: bool = false) -> bool:
	await _emulate_windowed_boot()
	print("Q walk COLD: %s" % _snap())
	var t_cold: int = Time.get_ticks_msec()
	await _frames(240)
	print("Q walk COLD after 4 s, nothing pressed: %s (ticks=%d)" % [_snap(), int(_main.host.ticks)])
	# the first card
	if bool(_ui._howto_open):
		if kb:
			await _wk(KEY_ESCAPE, "Esc", "close the How to play card")
		else:
			await _wp(JOY_BUTTON_B, "B", "close the How to play card")
	print("Q walk after the card: %s" % _snap())
	# from the demo to the list of modes
	var guard: int = 0
	while not _ui.is_start_menu_open() and guard < 6:
		guard += 1
		if _ui.is_pause_menu_open():
			if not await _wchoose_pause("menu", kb):
				return false
			await _frames(20)
		else:
			if kb:
				await _wk(KEY_P, "P", "open the pause screen")
			else:
				await _wp(JOY_BUTTON_START, "Start (the menu button)", "open the pause screen")
	if not _ui.is_start_menu_open():
		print("Q walk DEAD END: never reached the list of modes")
		return false
	print("Q walk the list of modes: rows=%s lit=%s" % [str(_menu_rows()), _snap()])
	if not await _wchoose("horde", kb):
		return false
	await _frames(20)
	print("Q walk the setup page: %s rows=%s %s" % [_snap(), str(_menu_rows()), _notice_on_screen()])
	# the start row, and only the start row
	var rows: Array = _menu_rows()
	print("Q walk setup focus at arrival: row %d of %d (%s)" % [int(_ui._menu_focus), rows.size(), str(rows[int(_ui._menu_focus)])])
	if easy:
		for i in range(14):
			if _menu_rows().find("ai") == int(_ui._menu_focus):
				break
			if kb:
				await _wk(KEY_DOWN, "Down", "towards the Difficulty row")
			else:
				await _wp(JOY_BUTTON_DPAD_DOWN, "d-pad down", "towards the Difficulty row")
		for i in range(4):
			if str(_ui._menu_cfg.get("ai_level")) == "easy":
				break
			if kb:
				await _wk(KEY_LEFT, "Left", "Difficulty one step lower")
			else:
				await _wp(JOY_BUTTON_DPAD_LEFT, "d-pad left", "Difficulty one step lower")
		print("Q walk Difficulty now %s" % str(_ui._menu_cfg.get("ai_level")))
	var t_press: int = 0
	var want: String = "start"
	for i in range(40):
		rows = _menu_rows()
		var at: int = rows.find(want)
		if at == int(_ui._menu_focus):
			print("Q walk the start row is lit: %s" % _notice_on_screen())
			t_press = Time.get_ticks_msec()
			if kb:
				await _wk(KEY_ENTER, "Enter", "I understand, start")
			else:
				await _wp(JOY_BUTTON_A, "A", "I understand, start")
			break
		var fwd: int = (at - int(_ui._menu_focus) + rows.size()) % rows.size()
		var down: bool = fwd <= rows.size() - fwd
		if kb:
			await _wk(KEY_DOWN if down else KEY_UP, "Down" if down else "Up", "towards the start row")
		else:
			await _wp(JOY_BUTTON_DPAD_DOWN if down else JOY_BUTTON_DPAD_UP, "d-pad down" if down else "d-pad up", "towards the start row")
	await _until(func(): return bool(_ui._howto_open) or (_ready_match() and not bool(_main.host.paused) and int(_main.host.S.tick) > 0), 120.0)
	if bool(_ui._howto_open):
		print("Q walk the first-run card opened after Start: %s (sim paused=%s ticks=%d) wall since Start %d ms" % [_snap(), str(_main.host.paused), int(_main.host.ticks), Time.get_ticks_msec() - t_press])
		if kb:
			await _wk(KEY_ESCAPE, "Esc", "close the How to play card")
		else:
			await _wp(JOY_BUTTON_B, "B", "close the How to play card")
	var ok: bool = await _first_tick_wait(t_press)
	if ok and not kb:
		_give_pad_one()   # a real controller is the player's seat from Start (ui_hud._menu_start); simulated presses are not a connected pad, so the seat is given here
	print("Q walk TOTAL presses to the first tick: %d; dead presses (nothing changed): %s" % [_wn, str(_wdead)])
	return ok


func _case_walk() -> void:
	if not await _walk_to_pile_on(false):
		return _finish(1)
	_finish(0)


func _case_walk_easy() -> void:
	if not await _walk_to_pile_on(false, true):
		return _finish(1)
	_finish(0)


func _case_walk_easy_kb() -> void:
	if not await _walk_to_pile_on(true, true):
		return _finish(1)
	_finish(0)


func _case_walk_kb() -> void:
	if not await _walk_to_pile_on(true):
		return _finish(1)
	_finish(0)


## Press A over and over on the setup page right after arriving (a friend who presses A and expects it to start): what each press does.
func _case_walk_a() -> void:
	await _emulate_windowed_boot()
	print("Q walk COLD: %s" % _snap())
	await _frames(60)
	if bool(_ui._howto_open):
		await _wp(JOY_BUTTON_B, "B", "close the How to play card")
	var guard: int = 0
	while not _ui.is_start_menu_open() and guard < 6:
		guard += 1
		if _ui.is_pause_menu_open():
			if not await _wchoose_pause("menu", false):
				return _finish(1)
			await _frames(20)
		else:
			await _wp(JOY_BUTTON_START, "Start (the menu button)", "open the pause screen")
	if not await _wchoose("horde", false):
		return _finish(1)
	await _frames(20)
	print("Q walk setup page reached after %d presses: %s" % [_wn, _snap()])
	for i in range(8):
		await _wp(JOY_BUTTON_A, "A", "A pressed again on the setup page (%d)" % (i + 1))
		if not _ui.is_start_menu_open():
			break
	await _until(func(): return bool(_ui._howto_open) or (_ready_match() and not bool(_main.host.paused) and int(_main.host.S.tick) > 0), 120.0)
	if bool(_ui._howto_open):
		await _wp(JOY_BUTTON_B, "B", "close the How to play card")
	await _first_tick_wait(Time.get_ticks_msec())
	print("Q walk A-only run: total presses %d; dead presses %s" % [_wn, str(_wdead)])
	_finish(0)


## Dead ends a friend can hit on the first screens: B and the menu button on the list of modes, A on the lit first row, Back on a setup page, left and right on the list.
func _case_walk_dead() -> void:
	await _emulate_windowed_boot()
	await _wp(JOY_BUTTON_B, "B", "on the list of modes at once")
	await _wp(JOY_BUTTON_START, "Start (the menu button)", "on the list of modes at once")
	await _wp(JOY_BUTTON_DPAD_LEFT, "d-pad left", "on the list of modes")
	await _wp(JOY_BUTTON_DPAD_RIGHT, "d-pad right", "on the list of modes")
	await _wp(JOY_BUTTON_A, "A", "on the first row (the one lit at the start)")
	print("Q walk setup of the first row: %s rows=%s" % [_snap(), str(_menu_rows())])
	await _wp(JOY_BUTTON_B, "B", "Back from that setup page")
	await _wp(JOY_BUTTON_DPAD_DOWN, "d-pad down", "to the second row")
	await _wp(JOY_BUTTON_A, "A", "on Two players, one PC")
	print("Q walk setup of the second row: %s rows=%s" % [_snap(), str(_menu_rows())])
	await _wp(JOY_BUTTON_B, "B", "Back")
	await _wp(JOY_BUTTON_DPAD_DOWN, "d-pad down", "to Two against two (marked Coming)")
	await _wp(JOY_BUTTON_A, "A", "on a row marked Coming")
	print("Q walk after A on a Coming row: %s" % _snap())
	_finish(0)


## From a cold start to a running Pile-On (counted, but only the stop path is the question here), 15 s of play, then the guide's stop path. `kb` on the keyboard.
func _stop_path(kb: bool) -> void:
	if not await _walk_to_pile_on(kb):
		return _finish(1)
	if not kb:
		_bots = [0]
	await _frames(900)
	_bots_off()
	var n0: int = _wn
	print("Q walk pause list rows before any press: humans in the run: %s" % _people())
	print("Q walk STOP PATH begins at press %d: %s" % [n0 + 1, _snap()])
	if kb:
		await _wk(KEY_P, "P", "stop path: pause")
	else:
		await _wp(JOY_BUTTON_START, "Start (the menu button)", "stop path: pause")
	print("Q walk pause list now: %s rows=%s labels=%s" % [_snap(), str(_pause_ids()), str(_pause_ids().map(func(x): return UiPause.label(str(x))))])
	if not await _wchoose_pause("quit", kb):
		return _finish(1)
	await _frames(20)
	print("Q walk quit question: %s ids=%s title=%s yes=%s no=%s" % [_snap(), str(_pause_ids()), UiData.t("prompt.pause_quit_ask"), UiData.t("prompt.pause_quit_yes"), UiData.t("prompt.pause_quit_no")])
	_pressing_last = true
	if not await _wchoose_pause("quit_yes", kb):
		return _finish(1)
	print("Q walk STOP PATH done: %d presses from the running game (pause, then Quit, then Close the game); waiting for the program to close" % (_wn - n0))
	var t0: int = Time.get_ticks_msec()
	await _frames(600)
	print("Q walk FAIL the program did not close within 10 s of Close the game")
	_finish(1)


## Esc over a running match: the keyboard's way to the same question.
func _case_walk_stop_esc() -> void:
	if not await _walk_to_pile_on(true):
		return _finish(1)
	await _frames(600)
	var n0: int = _wn
	await _wk(KEY_ESCAPE, "Esc", "stop path: Esc over the running match")
	print("Q walk after Esc: %s ids=%s" % [_snap(), str(_pause_ids())])
	if not await _wchoose_pause("quit_yes", true):
		return _finish(1)
	print("Q walk Esc STOP PATH done: %d presses" % (_wn - n0))
	await _frames(600)
	print("Q walk FAIL the program did not close within 10 s")
	_finish(1)


func _case_walk_stop() -> void:
	await _stop_path(false)


func _case_walk_stop_kb() -> void:
	await _stop_path(true)


## The same stop, in the list of modes ("choose Quit on the first screen"), and Esc over a running match.
func _case_walk_stop_menu() -> void:
	await _emulate_windowed_boot()
	print("Q walk COLD: %s" % _snap())
	await _frames(60)
	if bool(_ui._howto_open):
		await _wp(JOY_BUTTON_B, "B", "close the How to play card")
	var guard: int = 0
	while not _ui.is_start_menu_open() and guard < 6:
		guard += 1
		if _ui.is_pause_menu_open():
			if not await _wchoose_pause("menu", false):
				return _finish(1)
			await _frames(20)
		else:
			await _wp(JOY_BUTTON_START, "Start (the menu button)", "open the pause screen")
	var n0: int = _wn
	print("Q walk first screen: %s rows=%s" % [_snap(), str(_menu_rows())])
	if not await _wchoose("quit", false):
		return _finish(1)
	await _frames(20)
	print("Q walk quit page: %s rows=%s" % [_snap(), str(_menu_rows())])
	# which row is lit, and what are the words
	if not await _wchoose("quit_yes", false):
		return _finish(1)
	print("Q walk first-screen STOP done: %d presses from the list of modes" % (_wn - n0))
	await _frames(600)
	print("Q walk FAIL the program did not close within 10 s")
	_finish(1)


## The words each page draws (the plan's own labels), for the guide's word check.
func _case_walk_labels() -> void:
	await _emulate_windowed_boot()
	var pl: Dictionary = _ui.menu_plan()
	print("Q walk labels modes page: %s hints=%s" % [JSON.stringify((pl.get("items", []) as Array).map(func(x): return [str(x.get("row")), str(x.get("label"))])), JSON.stringify(pl.get("hints", [])).substr(0, 400)])
	await _wchoose("horde", false)
	await _frames(20)
	pl = _ui.menu_plan()
	print("Q walk labels setup page: %s hints=%s" % [JSON.stringify((pl.get("items", []) as Array).map(func(x): return [str(x.get("row")), str(x.get("label")), str(x.get("value", ""))])), JSON.stringify(pl.get("hints", [])).substr(0, 500)])
	print("Q walk labels notice: %s" % JSON.stringify(pl.get("notice_lines", [])))
	print("Q walk labels sub: %s ai_lines=%s" % [JSON.stringify(pl.get("sub_lines", [])), JSON.stringify(pl.get("ai_lines", []))])
	_finish(0)


## The window's own close request (what Alt+F4 sends on Windows): the root window's close_requested, which the scene tree answers with a quit while auto_accept_quit is on (the default; nothing in the game turns it off). Headless has no window to press Alt+F4 on, so this emits the signal the window would.
func _case_walk_close() -> void:
	await _emulate_windowed_boot()
	print("Q walk close: auto_accept_quit=%s, on the first screen: %s" % [str(get_tree().auto_accept_quit), _snap()])
	print("Q walk close request sent at ms=%d" % Time.get_ticks_msec())
	get_tree().root.close_requested.emit()
	await _frames(300)
	print("Q walk FAIL still running 5 s after the close request")
	_finish(1)


func _case_walk_close_match() -> void:
	if not await _walk_to_pile_on(false):
		return _finish(1)
	await _frames(300)
	print("Q walk close: auto_accept_quit=%s, in a running Pile-On: %s" % [str(get_tree().auto_accept_quit), _snap()])
	print("Q walk close request sent at ms=%d" % Time.get_ticks_msec())
	get_tree().root.close_requested.emit()
	await _frames(300)
	print("Q walk FAIL still running 5 s after the close request")
	_finish(1)


## The keyboard's way back from the setup page: the page's own Back hint, then that key (and Esc, Backspace) and where each lands.
func _case_walk_kb_back() -> void:
	await _emulate_windowed_boot()
	for i in range(3):
		await _wk(KEY_DOWN, "Down", "towards Pile-On")
	await _wk(KEY_ENTER, "Enter", "choose Pile-On")
	var pl: Dictionary = _ui.menu_plan()
	print("Q walk kb setup page hints (device %s): %s" % [str(_ui._set_device), JSON.stringify(pl.get("hints", []))])
	await _wk(KEY_ESCAPE, "Esc", "Back from the setup page")
	print("Q walk kb after Esc on the setup page: %s" % _snap())
	if str(_ui._menu_page) == "setup":
		await _wk(KEY_BACKSPACE, "Backspace", "Back from the setup page")
		print("Q walk kb after Backspace: %s" % _snap())
	_finish(0)


## RL-413's promise "If your friend is down at the end, you both still win.": two players in Pile-On, both bots playing; five seconds into wave 8 player two is put down by the sim's own call (the one a landed pack blow makes: DirHorde._down) and stays down, since a downed partner gets up only at a wave's end and the last wave ends the run; then play on to the end of the run and read the end state and the result card's words.
func _case_partner() -> void:
	if not await _start_mode("horde", false):
		return _finish(1)
	_bots = [0]
	await _until(func(): return _ready_match() and int(_main.host.S.horde.wave) >= 1, 60.0)
	await _frames(90)
	var S = _main.host.S
	await _tap(JOY_BUTTON_A, 1)
	var joined: bool = await _until(func(): return _ready_match() and not _main.host.S.fighters[1].out and _main.host.S.fighters[1].ai == null, 10.0)
	print("Q partner joined=%s humans=%d" % [str(joined), int(_ui._humans())])
	if not joined:
		return _finish(1)
	_bots = [0, 1]
	var t0: int = Time.get_ticks_msec()
	var wave_tick: int = -1
	var downed: bool = false
	var up_cues: int = 0
	var over_tick: int = -1
	while Time.get_ticks_msec() - t0 < 600000:
		await get_tree().process_frame
		if not _ready_match():
			continue
		S = _main.host.S
		if int(S.horde.over) != 0 and over_tick < 0:
			over_tick = int(S.tick)
			print("Q partner RUN OVER at tick %d: over=%d (1 cleared, 2 down, 3 time) wave=%d felled=%d" % [over_tick, int(S.horde.over), int(S.horde.wave), int(S.horde.felled)])
			for k in range(2):
				print("Q partner seat %d at the end: phase=%d (7 is down) downs=%d hp=%.0f out=%s" % [k, int(S.fighters[k].hd.phase), int(S.fighters[k].hd.downs), float(S.fighters[k].hp), str(S.fighters[k].out)])
			break
		if int(S.horde.wave) >= 8:
			if wave_tick < 0:
				wave_tick = int(S.tick)
				print("Q partner wave 8 begins at tick %d: seats phase=%s" % [wave_tick, str([S.fighters[0].hd.phase, S.fighters[1].hd.phase])])
			if not downed and int(S.tick) - wave_tick >= 300 and S.fighters[0].hd.phase != 7:
				downed = true
				DirHorde._down(S, S.fighters[1])
				print("Q partner player two put down at tick %d: phase=%d downs=%d; seat 0 phase=%d hp=%.0f" % [int(S.tick), int(S.fighters[1].hd.phase), int(S.fighters[1].hd.downs), int(S.fighters[0].hd.phase), float(S.fighters[0].hp)])
	await _frames(120)
	var how: String = "ended" if _ended() else "not ended"
	_result("partner", how)
	print("Q partner result card: head='%s' line='%s' ended=%s" % [str(_ui.hub.horde_head()), str(_ui.hub.horde_line()), str(_ended())])
	print("Q partner partner phase after the run: %d (still 7: not got up)" % int(_main.host.S.fighters[1].hd.phase))
	_finish(0)


## A duel against the computer (Medium) with held B and held right-stick pushes, so the hold answers (hold-clock, stick chances) run; to the end or a cap.
func _case_duel() -> void:
	if not await _start_mode("solo", false):
		return _finish(1)
	_watch_start("duel")
	_hold_bot = true
	_bots = [0]
	var how: String = await _play_to_end(420.0)
	_result("duel", how)
	_watch_end()
	_bots_off()
	_slide_report("duel")
	await _quit_mid_match()


## The height tilt for real: one player in Pile-On flies straight up, then down, then the Ctrl+F4 cap steps (15, 22.5, 12) and the same climb each time.
func _case_tilt() -> void:
	if not await _start_mode("horde", false):
		return _finish(1)
	var rig = _main.split_rig
	await _frames(300)
	for pass_i in range(4):
		if pass_i > 0:
			await _key(KEY_F4, false, true)
		var S = _main.host.S
		_axis(0, JOY_AXIS_LEFT_Y, -1.0)
		var peak: float = 0.0
		var hmax: float = 0.0
		for i in range(18):
			await _frames(60)
			var f = S.fighters[0]
			var gy: float = float(WorldTerrain.groundY(S, float(f.x)))
			hmax = maxf(hmax, float(f.y) - gy)
			peak = maxf(peak, float(rig.ht))
			if i % 6 == 5:
				print("Q tilt pass=%d climb t=%ds height=%.0f tilt=%.2f" % [pass_i, i + 1, float(f.y) - gy, float(rig.ht)])
		print("Q tilt pass=%d cap=%s horizon=%s climb_18s: height_max=%.0f units, tilt_peak=%.2f deg, mode=%s" % [pass_i, str(rig.ht_cap), str(rig.ht_horizon), hmax, peak, str(rig._mode_name())])
		_axis(0, JOY_AXIS_LEFT_Y, 1.0)
		for i in range(40):
			await _frames(60)
			var f2 = S.fighters[0]
			var hh: float = float(f2.y) - float(WorldTerrain.groundY(S, float(f2.x)))
			if i % 5 == 4 or hh < 150.0:
				print("Q tilt pass=%d dive t=%ds height=%.0f tilt=%.2f" % [pass_i, i + 1, hh, float(rig.ht)])
			if hh < 150.0:
				break
		_axis(0, JOY_AXIS_LEFT_Y, 0.0)
		await _frames(60 * 4)
		print("Q tilt pass=%d landed_4s_rest: tilt=%.2f deg" % [pass_i, float(rig.ht)])
	await _quit_mid_match()


## F9 with the dials: report files before and after each dial, and what the file's settings line says.
func _case_dials() -> void:
	if not await _start_mode("horde", false):
		return _finish(1)
	_bots = [0]
	await _frames(900)
	await _key(KEY_F9)
	await _frames(30)
	_logs_now("F9_no_dials")
	await _key(KEY_F12)
	await _key(KEY_F12, false, true)
	await _frames(60)
	await _key(KEY_F9)
	await _frames(30)
	_logs_now("F9_after_two_camera_dials")
	_dump_dial_lines()
	await _key(KEY_F5)
	await _frames(60)
	await _key(KEY_F9)
	await _frames(30)
	_logs_now("F9_after_arrival_dial")
	_dump_dial_lines()
	print("Q dials replay_armed=%s settings_now='%s'" % [str(_main.host.recorder.armed), UiFeedback.settings_line(_ui.opts)])
	await _quit_mid_match()


func _dump_dial_lines() -> void:
	if not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path("user://reports")):
		print("Q report_dir none")
		return
	for n in DirAccess.get_files_at("user://reports"):
		if not n.ends_with(".json"):
			continue
		var d = JSON.parse_string(FileAccess.get_file_as_string("user://reports/" + n))
		if not (d is Dictionary):
			print("Q report_file %s not readable" % n)
			continue
		print("Q report_file %s reason=%s tick=%s settings=%s replayExact=%s replay_present=%s" % [n, str(d.get("reason")), str(d.get("tick")), str(d.get("settings", "(no field)")), str(d.get("replayExact", "(no field)")), str(not (d.get("replay", {}) as Dictionary).is_empty())])


## The hitch after player two joins: fresh data, one player into wave 1, pad two presses in, 30 s with both fighting.
func _case_join() -> void:
	if not await _start_mode("horde", false):
		return _finish(1)
	_bots = [0]
	await _until(func(): return _ready_match() and int(_main.host.S.horde.wave) >= 1, 60.0)
	await _frames(90)
	_jw = {"until": Time.get_ticks_msec() + 10000, "frames": 0, "worst": 0.0, "at": "-", "over33": 0, "over100": 0}
	await _tap(JOY_BUTTON_A, 1)
	var joined: bool = await _until(func(): return _ready_match() and not _main.host.S.fighters[1].out and _main.host.S.fighters[1].ai == null, 10.0)
	print("Q join joined=%s now_T=%.2f" % [str(joined), float(_main.host.S.T)])
	if not joined:
		return _finish(1)
	_bots = [0, 1]
	_pk_start()
	await _frames(1800)
	_jw_report()
	_pk_report("join_30s", 2)
	await _quit_mid_match()


func _jw_report() -> void:
	print("Q join_window_10s frames=%d worst_ms=%.0f over33=%d over100=%d worst_at=%s" % [int(_jw.frames), float(_jw.worst), int(_jw.over33), int(_jw.over100), str(_jw.at)])


## Preferences now live in memory and are written on a worker thread: set the computer to Easy, start, and close the game at once. The next start must read Easy back.
func _case_quick() -> void:
	if not await _start_mode("solo", true):
		return _finish(1)
	await _quit_mid_match()


## 790c2477: the big planet's stepped build. Pile-On's setup, planet size stepped to big, Start; the frames while the match job runs, the worst frame, the time to a ready match, then 20 s of play.
func _case_big() -> void:
	if not await _open_modes_list():
		return _finish(1)
	if not await _choose("horde"):
		return _finish(1)
	var rows: Array = _menu_rows()
	var at: int = rows.find("psize")
	if at < 0:
		print("Q FAIL no psize row in %s" % str(rows))
		return _finish(1)
	for j in range(30):
		if int(_ui._menu_focus) == at:
			break
		await _tap(JOY_BUTTON_DPAD_DOWN)
	for j in range(6):
		if str(_ui._menu_cfg.get("planet_size")) == "big":
			break
		await _tap(JOY_BUTTON_DPAD_RIGHT)
	print("Q big setup planet_size=%s sizes=%s" % [str(_ui._menu_cfg.get("planet_size")), str(UiModes.sizes())])
	if str(_ui._menu_cfg.get("planet_size")) != "big":
		return _finish(1)
	_watch_start("big")
	var old: Array = _mark()
	var t0: int = Time.get_ticks_msec()
	if not await _choose("start"):
		return _finish(1)
	var last: int = Time.get_ticks_msec()
	var worst: float = 0.0
	var job_frames: int = 0
	var frames: int = 0
	var ok: bool = false
	var worst_at: String = "-"
	var phases: Dictionary = {}
	while Time.get_ticks_msec() - t0 < 300000:
		var pre: String = ("load:" + str(_main.host.load_phase())) if _main.host.loading() else ("build:%d_left_of_%d" % [_main._build_queue.size(), int(_main._build_total)])
		await get_tree().process_frame
		var now: int = Time.get_ticks_msec()
		if float(now - last) > 500.0:
			phases[pre] = int(now - last)
		if float(now - last) > worst:
			worst_at = pre
		worst = maxf(worst, float(now - last))
		last = now
		frames += 1
		var h = _main.host
		if h != null and (h.match_job != null or h.load_job != null):
			job_frames += 1
		if not _ui.is_start_menu_open() and _ready_match() and _is_new(old):
			ok = true
			break
	print("Q big build ok=%s ms=%d frames=%d job_frames=%d worst_frame_ms=%.0f" % [str(ok), Time.get_ticks_msec() - t0, frames, job_frames, worst])
	print("Q big frames_over_500ms (state before the frame: ms)=%s worst_state=%s" % [JSON.stringify(phases), worst_at])
	if not ok:
		print("Q FAIL big planet did not build in 300 s (hung)")
		return _finish(1)
	_give_pad_one()
	var S = _main.host.S
	print("Q big match bodies=%d hordeOn=%s seed=%s" % [S.fighters.size(), str(S.hordeOn), str(_main.host.seed)])
	_bots = [0]
	await _frames(1200)
	print("Q big played T=%.2f tick=%d wave=%d" % [float(_main.host.S.T), int(_main.host.ticks), int(_main.host.S.horde.wave)])
	await _quit_mid_match()


## 790c2477: the network's first card (no Host, no Join pressed on the network: the setup page is read and left by Back). Rows beside Host and Join, the aura card, the host's setup page rows.
func _case_lan() -> void:
	if not await _open_modes_list():
		return _finish(1)
	if not await _choose("lan"):
		return _finish(1)
	await _frames(20)
	print("Q lan page=%s card=%s link=%s" % [str(_ui._menu_page), str(_ui.lan.card), str(_ui.lan_link != null)])
	var v: Dictionary = _ui.lan.view()
	print("Q lan n0 rows=%s" % str((v.rows as Array).map(func(r): return "%s:%s" % [str(r.id), str(r.label)])))
	print("Q lan n0 lines=%s" % str(v.lines))
	if not (_ui.lan.row_ids() as Array).has("aura"):
		print("Q FAIL no aura row beside Host and Join")
		return _finish(1)
	var before: String = UiAura.label(UiAura.mine())
	if not await _choose("aura"):
		return _finish(1)
	await _frames(20)
	print("Q lan aura card=%s rows=%s worn_before=%s" % [str(_ui.lan.card), str(_ui.lan.row_ids()), before])
	for i in range(3):
		if not await _choose("aura_random"):
			return _finish(1)
		await _frames(10)
		print("Q lan aura random %d -> %s" % [i + 1, UiAura.label(UiAura.mine())])
	if not await _choose("aura_keep"):
		print("Q lan aura keep not offered")
	await _frames(10)
	print("Q lan aura saved=%s slots=%d" % [UiAura.label(UiAura.mine()), UiAura.slots().size()])
	if not await _choose("back"):
		return _finish(1)
	await _frames(20)
	print("Q lan back at card=%s rows=%s" % [str(_ui.lan.card), str(_ui.lan.row_ids())])
	if not await _choose("host"):
		return _finish(1)
	await _frames(20)
	var rows: Array = _menu_rows()
	var cfg: Dictionary = _ui._menu_cfg
	print("Q lan host setup page=%s mode=%s rows=%s waves=%s psize=%s" % [str(_ui._menu_page), str(cfg.get("mode")), str(rows), str(cfg.get("waves")), str(cfg.get("planet_size"))])
	if not rows.has("waves"):
		print("Q FAIL no waves row on the host's setup page")
		return _finish(1)
	var at: int = rows.find("waves")
	for j in range(30):
		if int(_ui._menu_focus) == at:
			break
		await _tap(JOY_BUTTON_DPAD_DOWN)
	var w0: int = int(cfg.get("waves", 0))
	await _tap(JOY_BUTTON_DPAD_RIGHT)
	print("Q lan waves %d -> %s" % [w0, str(_ui._menu_cfg.get("waves"))])
	if not await _choose("back"):
		return _finish(1)
	await _frames(20)
	print("Q lan after host-back page=%s card=%s" % [str(_ui._menu_page), str(_ui.lan.card)])
	_finish(0)


func _case_diag() -> void:
	if not await _start_mode("horde", false):
		return _finish(1)
	for i in range(14):
		await _frames(120)
		var h = _main.host
		print("Q diag i=%d queue=%d total=%d boot=%s boot_running=%s loading=%s ticks=%d paused=%s overlay=%s howto=%s notice=%s menu=%s pause_menu=%s T=%.2f" % [i, _main._build_queue.size(), int(_main._build_total), str(_main.boot != null), str(_main.boot != null and _main.boot.running()), str(h.loading()), int(h.ticks), str(h.paused), str(_ui.is_overlay_open()), str(_ui.is_howto_open()), str(_ui.is_notice_open()), str(_ui.is_start_menu_open()), str(_ui.is_pause_menu_open()), float(h.S.T)])
	_finish(0)


func _case_diag2() -> void:
	if not await _start_mode("horde", false):
		return _finish(1)
	_bots = [0]
	for i in range(8):
		await _frames(120)
		var h = _main.host
		print("Q diag2 i=%d queue=%d loading=%s ticks=%d paused=%s overlay=%s howto=%s notice=%s menu=%s pause_menu=%s T=%.2f cat=%s" % [i, _main._build_queue.size(), str(h.loading()), int(h.ticks), str(h.paused), str(_ui.is_overlay_open()), str(_ui.is_howto_open()), str(_ui.is_notice_open()), str(_ui.is_start_menu_open()), str(_ui.is_pause_menu_open()), float(h.S.T), _cat()])
	_finish(0)


func _case_diag3() -> void:
	if not await _open_modes_list():
		return _finish(1)
	if not await _choose("horde"):
		return _finish(1)
	var old: Array = _mark()
	if not await _choose("start"):
		return _finish(1)
	_bots = [0]
	for i in range(240):
		await get_tree().process_frame
		var h = _main.host
		if i % 6 == 0 or i < 30:
			print("Q diag3 f=%d queue=%d loading=%s job=%s/%s ready=%s new=%s menu=%s page=%s notice=%s paused=%s ticks=%d" % [i, _main._build_queue.size(), str(h.loading()), str(h.match_job != null), str(h.load_job != null), str(_ready_match()), str(_is_new(old)), str(_ui.is_start_menu_open()), str(_ui._menu_page), str(_ui.is_notice_open()), str(h.paused), int(h.ticks)])
	_finish(0)


## Houses that fall leave mounds (QA, 2026-12-21): in a match, bring the nearest buildings down with the sim's own collapse call and read what the ground and the records do. This case WRITES THE SIM (scratch run only), unlike the others.
func _case_mound() -> void:
	if not await _start_mode("solo", false):
		return _finish(1)
	var S = _main.host.S
	print("Q mound heapRecords=%s globeLive=%s depthOn=%s buildings=%d alive=%d" % [str(WorldCraters.globeHeapRecords()), str(WorldCrater._globeLive(S)), str(S.depthOn), S.buildings.size(), S.buildings.filter(func(b): return b.alive).size()])
	var me = S.fighters[0]
	var order: Array = []
	for b in S.buildings:
		if b.alive:
			order.append([absf(SimWrap.sdx(me.x, b.x)), b])
	order.sort_custom(func(a, c): return a[0] < c[0])
	var sum0: float = 0.0
	for v in S.rubble:
		sum0 += v
	var n_fell: int = 0
	var q: PackedFloat64Array = S.bDir
	var base: Array = []   # the ground at each place before it falls: the strip, and the records (with heapRecords on a heap is a record)
	for i in range(mini(8, order.size())):
		var b = order[i][1]
		var bi: int = int(b.idx)
		base.append([b, WorldTerrain.groundY(S, b.x), WorldStore.heightDelta(S, q[3 * bi], q[3 * bi + 1], q[3 * bi + 2]) if 3 * bi + 2 < q.size() else 0.0])
		WorldStructures.collapse(S, b, "qa", "burst", b.x, 0.0)
		n_fell += 1
		print("Q mound collapsed #%d dist=%.0f w=%.0f h=%.0f alive_after=%s" % [i, float(order[i][0]), float(b.w), float(b.h), str(b.alive)])
	await _frames(600)
	var heaps: int = 0
	for e in base:
		var b = e[0]
		var bi: int = int(b.idx)
		var d1: float = WorldStore.heightDelta(S, q[3 * bi], q[3 * bi + 1], q[3 * bi + 2]) if 3 * bi + 2 < q.size() else 0.0
		var strip: float = (WorldTerrain.groundY(S, b.x) - float(e[1])) / 75.0
		var rec: float = (d1 - float(e[2])) / 75.0
		if maxf(strip, rec) >= 0.2:
			heaps += 1
		print("Q mound b=%d row=%.0f record_rise=%.2f strip_rise=%.2f" % [bi, float(b.row), rec, strip])
	print("Q page heaps fallen=%d with_mound=%d" % [base.size(), heaps])
	var sum1: float = 0.0
	var cols: int = 0
	for v in S.rubble:
		sum1 += v
		if v > 0.01:
			cols += 1
	print("Q mound result fell=%d alive_now=%d rubble_sum_before=%.1f after=%.1f columns_with_rubble=%d T=%.1f ticks=%d" % [n_fell, S.buildings.filter(func(b): return b.alive).size(), sum0, sum1, cols, float(S.T), int(_main.host.ticks)])
	await _quit_mid_match()


# ------------------------------------------------------------------ second copy rows (walls cut open, lit beams, the map on Auto, the guide beside it)

## Two people in a Versus: player two's row on the setup page is turned to the pad before Start.
func _versus2() -> bool:
	if not await _start_mode("versus", false):
		return false
	_main.host.hub.slot_device[1] = "pad"   # (the headless tree has no second controller: player two is given pad two, as _give_pad_one does for one)
	_main.host.hub.slot_pad[1] = 1
	_main.host.hub.claimed[1] = true
	var S = _main.host.S
	print("Q versus seats %s p1_ai=%s p2_ai=%s" % [_seats(), str(S.fighters[0].ai != null), str(S.fighters[1].ai != null)])
	if S.fighters[0].ai != null or S.fighters[1].ai != null:
		await _tap(JOY_BUTTON_A, 1)
		await _frames(120)
		S = _main.host.S
		print("Q versus after A on pad two: p1_ai=%s p2_ai=%s" % [str(S.fighters[0].ai != null), str(S.fighters[1].ai != null)])
	return S.fighters[0].ai == null and S.fighters[1].ai == null


## Stands both players at x (staged: written into the match, each frame) for n frames.
func _pin(x: float, gap: float, n: int) -> void:
	for i in range(n):
		var S = _main.host.S
		for k in range(2):
			var f = S.fighters[k]
			f.x = SimWrap.wrap(x + (gap if k == 1 else 0.0))
			f.y = WorldTerrain.groundY(S, f.x)
			f.vx = 0.0
			f.vy = 0.0
		await get_tree().process_frame


func _ghost(bi: int) -> float:
	return float(_main.pane.planet._stub[bi])


## A house stays solid until it hides a body. For houses in front of the fighters' line, on it and behind it: both players stood well aside,
## then behind the middle of the house, then aside again; the game's own see-through amount for that house is read at the end of each.
func _case_walls() -> void:
	if not await _versus2():
		return _finish(1)
	await _frames(120)
	var S = _main.host.S
	var x0: float = S.fighters[0].x
	var picks: Dictionary = {"front": [], "line": [], "behind": []}
	var by_near: Array = S.buildings.filter(func(b): return b.alive and WorldBrunt.isHouse(b))
	by_near.sort_custom(func(a, b): return absf(SimWrap.sdx(x0, a.x)) < absf(SimWrap.sdx(x0, b.x)))
	for b in by_near:
		var zf: float = b.z + b.d * 0.5
		var zb: float = b.z - b.d * 0.5
		var k: String = "front" if zb > 40.0 and b.z < 750.0 else ("line" if zb <= 0.0 and zf >= 0.0 else ("behind" if zf < -60.0 else ""))
		if k != "" and picks[k].size() < 6:
			picks[k].append(int(b.idx))
	var tally: Dictionary = {}
	for k in picks:
		tally[k] = {"n": 0, "aside_solid": 0, "behind_open": 0, "behind_solid": 0, "after_solid": 0}
		for bi in picks[k]:
			var b = S.buildings[bi]
			var aside: float = b.x + b.w * 0.5 + 900.0
			await _pin(aside, 60.0, 150)
			var a: float = _ghost(bi)
			await _pin(b.x - 20.0, 40.0, 150)
			var m: float = _ghost(bi)
			var roof: float = (WorldStructures.baseY(S, b) + WorldStructures.curH(b) - S.fighters[0].y) / 70.0
			await _pin(aside, 60.0, 150)
			var z: float = _ghost(bi)
			var alive: bool = S.buildings[bi].alive
			print("Q walls %s b=%d z=%.0f depth=%.0f roof_over_feet_units=%.0f standing=%s see_through aside=%.2f behind=%.2f aside_again=%.2f" % [k, bi, b.z, b.d, roof * 70.0, str(alive), a, m, z])
			if not alive:
				continue
			tally[k].n += 1
			tally[k].aside_solid += 1 if a < 0.05 else 0
			tally[k].behind_open += 1 if m > 0.9 else 0
			tally[k].behind_solid += 1 if m < 0.05 else 0
			tally[k].after_solid += 1 if z < 0.05 else 0
	print("Q page walls %s" % JSON.stringify(tally))
	_finish(0)


## Two beams that meet stay lit: two players fire at each other. The strength each beam is drawn at is read off the beam view each frame.
func _case_meet() -> void:
	if not await _versus2():
		return _finish(1)
	await _frames(120)
	var trials: int = 0
	var met: int = 0
	var lit_before: int = 0
	var dips: int = 0
	var least: float = 9.0
	var t0: int = Time.get_ticks_msec()
	while trials < 14 and met < 6 and Time.get_ticks_msec() - t0 < 240000:
		if _ended() or not _ready_match():
			break
		trials += 1
		var S = _main.host.S
		for f in S.fighters:
			f.ki = f.maxKi if "maxKi" in f else 100.0
			f.hp = maxf(f.hp, 100.0)
		var x: float = S.fighters[0].x
		await _pin(x, 4500.0 if trials % 2 == 1 else 2500.0, 40)
		var way: float = 1.0 if SimWrap.sdx(S.fighters[0].x, S.fighters[1].x) > 0.0 else -1.0
		for d in [0, 1]:
			_press(d, JOY_BUTTON_RIGHT_SHOULDER, true)
			_axis(d, JOY_AXIS_RIGHT_X, way if d == 0 else -way)
		var last: Array = [0.0, 0.0]
		var seen: bool = false
		var lows: Array = []
		var before: Array = [0.0, 0.0]
		var frames: int = 0
		var held: Array = [0, 0]
		var pool: Array = [0.0, 0.0]
		var since: int = 0
		var at_meet: String = ""
		var fired: int = 0
		var charging: Array = [0, 0]
		# Both held level in the air until the beams are out (staged: beams fired from different heights never cross).
		var xa: float = S.fighters[0].x
		var xb: float = S.fighters[1].x
		var ya: float = maxf(WorldTerrain.groundY(S, xa), WorldTerrain.groundY(S, xb)) + 400.0
		for i in range(420):
			if i < 190 and S.game.clash == null:
				for k in range(2):
					var g = S.fighters[k]
					g.x = xa if k == 0 else xb
					g.y = ya
					g.vx = 0.0
					g.vy = 0.0
			await get_tree().process_frame
			S = _main.host.S
			var lit: Dictionary = _main.pane.beams._lit
			var c = S.game.clash
			if S.beams.size() > fired and trials <= 4:
				for bm in S.beams:
					print("Q meet beam trial=%d seat=%d sv=%s ux=%.2f uy=%.2f oy=%.0f ox=%.0f p=%.2f len=%.0f t=%.2f life=%.2f seg=%s hit=%s" % [trials, S.fighters.find(bm.A) + 1, str(bm.sv), bm.ux, bm.uy, bm.oy, bm.ox, bm.p, bm.len, bm.t, bm.life, str(bm.segOn), str(bm.hitAny)])
			fired = maxi(fired, S.beams.size())
			for d2 in [0, 1]:
				held[d2] += 1 if DirStick._g(S.fighters[d2], DirStick.ST_ON) == 3 else 0
				charging[d2] += 1 if S.fighters[d2].beamCharge != null else 0
			if c != null:
				var now: Array = _struggle_lit()   # the two beams of the struggle as drawn: the first two of the view's pool
				if not seen:
					seen = true
					before = [float(last[S.fighters.find(c.A)]), float(last[S.fighters.find(c.D)])]
				if frames == 0:
					at_meet = "drawn_before=%.2f,%.2f pool_before=%s ticks_after_fire=%d" % [before[0], before[1], str(pool), since]
				frames += 1
				lows.append(minf(now[0], now[1]))
			else:
				last = [float(lit.get(S.fighters[0], 0.0)), float(lit.get(S.fighters[1], 0.0))]
				pool = _struggle_lit()
				if S.beams.size() > 0:
					since += 1
				if seen:
					break
			if i == 150:
				for d in [0, 1]:
					_axis(d, JOY_AXIS_RIGHT_X, 0.0)
					_press(d, JOY_BUTTON_RIGHT_SHOULDER, false)
		for d in [0, 1]:
			_axis(d, JOY_AXIS_RIGHT_X, 0.0)
			_press(d, JOY_BUTTON_RIGHT_SHOULDER, false)
		if seen:
			met += 1
			var first: float = 9.0
			for v in lows.slice(0, 20):
				first = minf(first, v)
			var had: float = minf(pool[0], pool[1])   # (what was on the screen: the view's own noted strength reads higher than what it draws)
			if had > 0.0:
				lit_before += 1
				least = minf(least, first / had)
				dips += 1 if first < had * 0.99 else 0
			print("Q meet trial=%d gap=%s frames=%d %s least_in_first_20=%.2f first=%s" % [trials, "far" if trials % 2 == 1 else "near", frames, at_meet, first, str(lows.slice(0, 12))])
		else:
			print("Q meet trial=%d no meet: held_ticks=%s charging_ticks=%s most_beams=%d ki=%.0f,%.0f gap_now=%.0f" % [trials, str(held), str(charging), fired, S.fighters[0].ki, S.fighters[1].ki, SimWrap.sdx(S.fighters[0].x, S.fighters[1].x)])
		await _frames(150)
	print("Q page meet trials=%d met=%d both_lit_before=%d went_darker=%d least_share=%.2f" % [trials, met, lit_before, dips, least if least < 9.0 else -1.0])
	_finish(0)


## The strength the view's first two beams are drawn at (0: not drawn).
func _struggle_lit() -> Array:
	var out: Array = []
	for i in range(2):
		var bv = _main.pane.beams
		if i >= bv._pool.size() or not bv._pool[i][1].visible:
			out.append(0.0)
		else:
			out.append(snappedf(float(bv._pool[i][1].material_override.get_shader_parameter("strength")), 0.01))
	return out


## The two-player opening on the default settings (Planet map Auto): frames with the map off the screen, in the first 15 s of play and in 30.
func _case_mapauto() -> void:
	if not await _start_mode("horde", false):
		return _finish(1)
	_bots = [0]
	await _until(func(): return _ready_match() and int(_main.host.S.horde.wave) >= 1, 60.0)
	await _frames(90)
	await _tap(JOY_BUTTON_A, 1)
	var joined: bool = await _until(func(): return _ready_match() and not _main.host.S.fighters[1].out and _main.host.S.fighters[1].ai == null, 10.0)
	print("Q join joined=%s %s" % [str(joined), _seats()])
	if not joined:
		return _finish(1)
	_bots = [0, 1]
	var at15: Array = [-1, -1]
	while float(_main.host.S.horde.t) / 60.0 < 35.0 and not _ended():
		await get_tree().process_frame
		if at15[0] < 0 and float(_main.host.S.horde.t) / 60.0 >= 15.0:
			at15 = [_map_play, _map_off]
	if _map_run > 0:
		print("Q map off frames=%d %s" % [_map_run, _map_why])
	print("Q page mapauto setting=%s hints=%s first15_play=%d first15_off=%d all_play=%d all_off=%d size=%s" % [str(_ui.opts.get("planet_map")), str(_ui.opts.get("control_hints")), at15[0], at15[1], _map_play, _map_off, str(_ui.layout.map.size)])
	_bots_off()
	_finish(0)


## Control hints on Always, a pad, 1280x720: the lines each seat's legend plans to draw, against all the lines it has.
var _guide: Dictionary = {}

func _guide_step() -> void:
	for slot in _bots:
		var s: int = int(slot)
		if s >= _ui.hub.models.size():
			continue
		var m = _ui.hub.models[s]
		var hr: Rect2 = _ui.layout.hints[s]
		var lo: Dictionary = _ui._legend_o(m, s)
		if m.form_shown and _ui.layout.form[s].size.y > 0.0 and s != _ui.layout.lift_slot:
			var top: float = _ui.layout.form[s].end.y + 12.0 * _ui.layout.s
			hr = Rect2(hr.position.x, top, hr.size.x, maxf(hr.end.y - top, 0.0))
		hr = Rect2(hr.position + Vector2(float(_ui._lc_dx[s]), 0.0), hr.size)
		if lo.has("beside"):
			lo["beside"] = Rect2((lo["beside"] as Rect2).position + Vector2(float(_ui._lc_dx[s]), 0.0), (lo["beside"] as Rect2).size)
		var p: Dictionary = UiHints.plan(m, hr, _ui.layout.s, lo)
		var all: Array = UiHints.rows(m, UiHints.preset_id(m, lo), UiHints.energy_style(m, lo), UiHints.styles(m, lo))
		if bool(lo.get("legend_compact", false)):
			all = UiHints.compact_rows(m, all)
		var shown: PackedStringArray = PackedStringArray()
		for r in p.rows:
			if str(r.get("label", "")) != "":
				shown.append(str(r.label))
		var missing: PackedStringArray = PackedStringArray()
		for r in all:
			var lab: String = str(r.get("label", ""))
			if lab != "" and not shown.has(lab) and not bool(r.get("teach", false)):
				missing.append(lab)
		var up: bool = float((_ui._legend_g[s] as Dictionary).get("a", 0.0)) > 0.0
		var bb: Rect2 = p.get("beside_box", Rect2())
		var out_of: bool = (p.box as Rect2).end.y > _ui.layout.vp.y or (bb.size.y > 0.0 and bb.end.y > _ui.layout.vp.y)
		var over_map: bool = bb.size.y > 0.0 and bb.intersects(_ui.layout.map)
		var key: String = "seat%d compact=%s missing=[%s] off_screen=%s over_map=%s" % [s + 1, str(bool(lo.get("legend_compact", false))), ", ".join(missing), str(out_of), str(over_map)]
		if not _guide.has(key):
			_guide[key] = [0, 0, ", ".join(shown)]
			print("Q guide first %s shown=%d beside_h=%.0f map=%s lines: %s" % [key, shown.size(), bb.size.y, str(_ui.layout.map), ", ".join(shown)])
		_guide[key][0] += 1
		_guide[key][1] += 1 if up else 0


func _guide_case(two: bool) -> void:
	_ui.set_option("control_hints", "always")
	if not await _start_mode("horde", false):
		return _finish(1)
	_bots = [0]
	await _until(func(): return _ready_match() and int(_main.host.S.horde.wave) >= 1, 60.0)
	await _frames(90)
	if two:
		await _tap(JOY_BUTTON_A, 1)
		var joined: bool = await _until(func(): return _ready_match() and not _main.host.S.fighters[1].out and _main.host.S.fighters[1].ai == null, 10.0)
		print("Q join joined=%s %s" % [str(joined), _seats()])
		if not joined:
			return _finish(1)
		_bots = [0, 1]
	var t0: float = float(_main.host.S.horde.t) / 60.0
	var n: int = 0
	while float(_main.host.S.horde.t) / 60.0 < t0 + 45.0 and not _ended():
		await get_tree().process_frame
		n += 1
		if n % 6 == 0 and _cat() == "play":
			_guide_step()
	for k in _guide:
		print("Q page guide%d %s samples=%d legend_up=%d" % [2 if two else 1, k, _guide[k][0], _guide[k][1]])
	print("Q page guide%d hints=%s map=%s viewport=%s map_play=%d map_off=%d" % [2 if two else 1, str(_ui.opts.get("control_hints")), str(_ui.opts.get("planet_map")), str(_ui.layout.vp), _map_play, _map_off])
	_bots_off()
	_finish(0)


func _case_guide1() -> void:
	await _guide_case(false)


func _case_guide2() -> void:
	await _guide_case(true)


# ------------------------------------------------------------------ the throw, pressed on a pad (docs/qa/throw-acceptance.md)

## Two people in a Versus, the right stick held through the pad. The bodies' places and states are staged (written each frame until the blow
## sends, as Combat's ground_throw_check does); the press itself is the pad's. After "--": --q-sub=along|edges|town|loop.
var _tsub: String = "along"
var _tev: Array = []
var _tsnap: NetSnapshot = null   # the match as it stood before the first throw: put back before every throw, so none slides into an earlier one's furrow
                                 # or stands on a line an earlier across send has turned
const TBH: float = 75.0


func _tp_open(S: SimState, x: float, d: float) -> bool:
	if not WorldStructures.along(S, SimWrap.wrap(minf(x - d * 300.0, x + d * 3500.0)), SimWrap.wrap(maxf(x - d * 300.0, x + d * 3500.0)), 10.0).is_empty():
		return false
	var steep: float = tan(deg_to_rad(16.0)) * 256.0
	for k in range(-4, 108):
		var xk: float = SimWrap.wrap(x + d * 32.0 * float(k))
		var g: float = WorldTerrain.groundY(S, xk)
		if WorldTerrain.seaAt(S, xk) or WorldWater.surfaceAt(S, xk) > g + 1.0 or absf(g - WorldTerrain.groundY(S, SimWrap.wrap(xk - d * 256.0))) > steep:
			return false
	return true


func _tp_spots(S: SimState) -> Array:
	var out: Array = []
	for i in range(int(SimConst.W / 80.0)):
		if out.size() >= 10:
			break
		var x: float = SimWrap.wrap(float(i) * 80.0)
		var d: float = 1.0 if out.size() % 2 == 0 else -1.0
		if not out.is_empty() and absf(SimWrap.sdx(float(out[-1][0]), x)) <= 1500.0:
			continue
		if _tp_open(S, x, d):
			out.append([x, d])
	return out


## Places with a building's near wall `wall` body heights ahead of the thrower and the rival `gap` units ahead (the check's own rule).
func _tp_places(S: SimState, wall: float, gap: float) -> Array:
	var at: Array = []
	var A = S.fighters[0]
	var keep: float = A.x
	var fr = DirSwing.actualFrame(S)
	for bi in range(S.buildings.size()):
		var b = S.buildings[bi]
		if not b.alive or absf(b.z) > 600.0:
			continue
		for way in [1.0, -1.0]:
			A.x = SimWrap.wrap(b.x - way * 1500.0)
			A.x = SimWrap.wrap(A.x + way * (DirLaunch._coneAt(S, A, bi, way, 0.0, fr)[0] - wall * TBH))
			var w: PackedFloat64Array = DirLaunch._coneAt(S, A, bi, way, 0.0, fr)
			var from: float = A.x
			var x: float = SimWrap.wrap(from + way * gap)
			if absf(w[2] / TBH - wall) > 0.7 or not DirLaunch._inConeDeg(20.0, w) or WorldTerrain.seaAt(S, x) or WorldWater.surfaceAt(S, x) > WorldTerrain.groundY(S, x) + 1.0:
				continue
			var alone: bool = true
			for qi in range(S.buildings.size()):
				var q = S.buildings[qi]
				if qi == bi or not q.alive or absf(q.z) > 1200.0 or absf(SimWrap.sdx(from, q.x)) > (wall + 8.0) * TBH:
					continue
				var u: PackedFloat64Array = DirLaunch._coneAt(S, A, qi, way, 0.0, fr)
				if u[0] > -q.w and DirLaunch._inConeDeg(20.0, u) and u[2] < (wall + 0.3) * TBH:
					alone = false
					break
			A.x = x
			if alone and DirLaunch._inConeDeg(20.0, DirLaunch._coneAt(S, A, bi, way, 0.0, fr)):
				at.append([x, way, bi])
			A.x = from
	A.x = keep
	return at


## One throw: sp [the rival's x, the way, (building)], tier, seat (the thrower), opts: up (bh), what ("" | down | buried | popped | thrown | stagger),
## back (the rival presses an attack right after the release).
func _tp_try(sp: Array, tier: int, seat: int, opts: Dictionary) -> Dictionary:
	var way: float = float(sp[1])
	var x0: float = SimWrap.wrap(float(sp[0]) + way * float(opts.get("shift", 0.0)))
	var up: float = float(opts.get("up", 0.0))
	var what: String = str(opts.get("what", ""))
	var r: Dictionary = {"fam": "", "plan": "", "why": "", "top": false, "up_let": -9.0, "up_send": -9.0, "left": 0, "lands": 0, "bounces": 0, "len": 0.0, "end": "", "hit_back": 0, "rival_let": "", "rival_did": {}}
	var S = _main.host.S
	var A = S.fighters[seat]
	var D = S.fighters[1 - seat]
	for d in [0, 1]:
		_axis(d, JOY_AXIS_RIGHT_X, 0.0)
	# settle: whatever the last throw left, let it finish, then stand them
	for i in range(420):
		if D.state != "launched" and A.state != "launched" and i > 20:
			break
		await get_tree().process_frame
		S = _main.host.S
	if _tsnap == null:
		# the match's opening takes no blow: wait it out before the picture that every later try is put back to
		while float(_main.host.S.T) < 15.0 or _main.host.S.fighters[0].state != "free" or _main.host.S.fighters[1].state != "free":
			await get_tree().process_frame
		print("Q throw picture taken at T=%.1f" % float(_main.host.S.T))
		_tsnap = NetSnapshot.take(_main.host.S)
	else:
		NetSnapshot.restore(_main.host.S, _tsnap)
	for d in [0, 1]:
		_axis(d, JOY_AXIS_LEFT_X, 0.0)
		_axis(d, JOY_AXIS_RIGHT_X, 0.0)
	for i in range(75):
		S = _main.host.S
		var g: float = WorldTerrain.groundY(S, x0)
		A = S.fighters[seat]
		D = S.fighters[1 - seat]
		for f in [A, D]:
			f.hp = 100000.0
			f.ki = 100.0
			f.tier = float(tier)
			f.vx = 0.0
			f.vy = 0.0
			if i < 40:
				f.stunTicks = 0
				f.embedT = 0
				if f.state == "down" or f.state == "launched" or f.state == "dropped":
					f.state = "free"
		D.x = x0
		D.y = g
		A.x = SimWrap.wrap(x0 - way * 95.0)
		A.y = WorldTerrain.groundY(S, A.x)
		if i < 2:
			_tp_thrown(D, 0)
		await get_tree().process_frame
	_tev.clear()
	var frame: int = 0
	var topAt: int = -1
	var letGo: int = -1
	var sentAt: int = -1
	var startX: float = 0.0
	var idle: int = 0
	var touched: bool = false
	_axis(seat, JOY_AXIS_RIGHT_X, way)
	while frame < 700:
		S = _main.host.S
		A = S.fighters[seat]
		D = S.fighters[1 - seat]
		var g2: float = WorldTerrain.groundY(S, x0)
		if sentAt < 0 and D.state != "launched" and not (bool(opts.get("back", false)) and letGo >= 0):   # (from the release a rival who fights back is left alone: nothing staged over what they do)
			D.x = x0
			D.y = g2 + up * TBH
			D.vx = 0.0
			D.vy = 0.0
			A.vx = 0.0
			A.vy = 0.0
			A.ki = 100.0
			if what == "down" or what == "buried":
				if D.state != "locked":
					D.state = "down"
					D.stateT = 0.0
					if what == "buried":
						D.embedT = 60
			elif what == "popped":
				DirBrawl._ls(D, DirBrawl.LA_POP_UNTIL, S.tick + 30)
			elif what == "stagger":
				D.stunTicks = maxi(D.stunTicks, 2)
			elif what == "thrown":
				D.stunTicks = maxi(D.stunTicks, 2)
				_tp_thrown(D, S.tick + 1)
		var n: int = DirBeamMove._g(A, DirBeamMove.M_COUNT)
		if letGo < 0 and n > 0 and DirBeamMove.stage(A) >= n:
			if topAt < 0:
				topAt = frame
				r.top = true
		if letGo < 0 and ((topAt >= 0 and frame >= topAt + 3) or frame >= 200):
			letGo = frame
			r.up_let = (D.y - WorldTerrain.groundY(S, D.x)) / TBH
			r.rival_let = str(D.state)
			_axis(seat, JOY_AXIS_RIGHT_X, 0.0)
		if bool(opts.get("back", false)) and letGo >= 0 and frame == letGo + 1:
			_press(1 - seat, JOY_BUTTON_X, true)
		if bool(opts.get("back", false)) and letGo >= 0 and frame == letGo + 4:
			_press(1 - seat, JOY_BUTTON_X, false)
		var before_up: float = (D.y - WorldTerrain.groundY(S, D.x)) / TBH
		var before_x: float = D.x
		await get_tree().process_frame
		S = _main.host.S
		D = S.fighters[1 - seat]
		# what the rival did between the release and the blow: their events, and a wind-up of their own
		if bool(opts.get("back", false)) and letGo >= 0 and sentAt < 0:
			if not DirBrawl.winding(S, D).is_empty():
				r.rival_did["winding up"] = 1
			for e in _tev:
				if e[0] != "damage" and e[1] == 1 - seat:
					r.rival_did[e[0] if e[0] != "cue" else "cue:" + e[2]] = 1
		for e in _tev:
			if e[0] == "damage" and letGo >= 0 and e[7] == 1 - seat and e[8] == seat:
				r.hit_back += 1
			if e[0] == "cue" and e[2] == "stick_full_send" and e[1] == seat and e[3] == "toward":
				r.fam = e[4]
				sentAt = frame
				startX = before_x
				r.up_send = before_up
			elif e[0] == "cue" and e[2] == "stick_refused" and e[1] == seat:
				r.why = e[4]
			elif e[0] == "launch_plan" and e[5] == 1 - seat and sentAt >= 0 and r.plan == "":
				r.plan = e[6]
			elif sentAt >= 0 and e[1] == 1 - seat and e[0] == "left_ground":
				r.left += 1 if touched else 0
			elif sentAt >= 0 and e[1] == 1 - seat and e[0] == "bounce":
				r.bounces += 1
			elif sentAt >= 0 and e[1] == 1 - seat and e[0] == "land":
				r.lands += 1
				touched = true
			elif sentAt >= 0 and e[1] == 1 - seat and e[0] == "building_hit":
				r.end = "building"
		_tev.clear()
		frame += 1
		if sentAt >= 0:
			if D.state != "launched" and frame > sentAt + 10:
				idle += 1
				if idle >= 20:
					break
			else:
				idle = 0
		elif letGo >= 0 and frame > letGo + 150:
			break
	S = _main.host.S
	D = S.fighters[1 - seat]
	if sentAt >= 0:
		r.len = absf(SimWrap.sdx(startX, D.x)) / TBH
	return r


func _tp_line(row: String, tier: int, seat: int, sp: Array, r: Dictionary) -> void:
	print("Q throw %s tier=%d seat=%d way=%+.0f x=%.0f top=%s up_let=%.2f up_send=%.2f went=%s plan='%s' length_bh=%.1f lands=%d left_after=%d bounces=%d %s%s" % [row, tier, seat + 1, float(sp[1]), float(sp[0]), str(r.top), r.up_let, r.up_send, r.fam if r.fam != "" else "nothing", r.plan, r.len, r.lands, r.left, r.bounces, r.end, ("" if r.why == "" else " refused=" + r.why) + " rival_at_let_go=" + r.rival_let + (" rival_hit_the_thrower=%d" % r.hit_back) + ("" if r.rival_did.is_empty() else " rival_did=" + ",".join(PackedStringArray(r.rival_did.keys())))])


## Flies player one with the left stick to a place beside the rival: rx units along from them, ry units above.
func _tp_fly(rx: float, ry: float) -> void:
	for k in range(600):
		var S = _main.host.S
		var A = S.fighters[_tp_me]
		var D = S.fighters[1 - _tp_me]
		var dx: float = SimWrap.sdx(A.x, SimWrap.wrap(D.x + rx))
		var dy: float = D.y + ry - A.y
		var mx: float = 0.0 if absf(dx) <= 40.0 else (1.0 if dx > 0.0 else -1.0)
		var my: float = 0.0 if absf(dy) <= 45.0 else (-1.0 if dy > 0.0 else 1.0)
		_axis(0, JOY_AXIS_LEFT_X, mx)
		_axis(0, JOY_AXIS_LEFT_Y, my)
		if (mx == 0.0 and my == 0.0) or (k > 300 and absf(dx) <= 90.0 and absf(dy) <= 150.0):
			break
		await get_tree().process_frame
	_axis(0, JOY_AXIS_LEFT_X, 0.0)
	_axis(0, JOY_AXIS_LEFT_Y, 0.0)


## The first go of the throw, from the menu (Executive Producer, 22 December): on each planet the entrance is played once and skipped once, and from
## each start one throw goes right and one left, the match put back between them. The match is left as the game made it (tier, ki and health);
## the planet is the one thing set, as the data would name it. --q-sub=matrix (planets 1 to 12) or matrix:7,12.
func _tp_matrix() -> void:
	var planets: Array = range(1, 13)
	if ":" in _tsub:
		planets = Array(_tsub.get_slice(":", 1).split(",")).map(func(x): return int(x))
	var rows: Array = []
	for p in planets:
		for entrance in ["played", "skipped"]:
			if _main.host.S != null and not _ui.is_start_menu_open():
				if not await _open_modes_list():
					return _finish(1)
			WorldDefault.data()
			WorldDefault.setForTest("planet", false)
			WorldDefault.K_FIXED["planet"] = int(p)
			if not await _versus2():
				print("Q FAIL matrix planet=%d %s: no two-player match" % [p, entrance])
				return _finish(1)
			var S = _main.host.S
			var had: bool = S.intro != null and S.intro.left > 0
			var waited: int = 0
			while S.intro != null and S.intro.left > 0 and waited < 3600:
				if entrance == "skipped" and waited == 45:
					_press(0, JOY_BUTTON_A, true)
				if entrance == "skipped" and waited == 48:
					_press(0, JOY_BUTTON_A, false)
				await get_tree().process_frame
				S = _main.host.S
				waited += 1
			await _frames(10)
			S = _main.host.S
			var A = S.fighters[0]
			var D = S.fighters[1]
			print("Q matrix start planet=%d entrance=%s had_entrance=%s frames=%d buildings=%d rival_x=%.0f gap_bh=%.1f tier=%d ki=%.0f rival_ground=%.0f ground_3bh_each_side=%.0f,%.0f" % [p, entrance, str(had), waited, S.buildings.size(), D.x, absf(SimWrap.sdx(A.x, D.x)) / TBH, int(A.tier), A.ki, WorldTerrain.groundY(S, D.x, D.z), WorldTerrain.groundY(S, SimWrap.wrap(D.x - 3.0 * TBH), D.z), WorldTerrain.groundY(S, SimWrap.wrap(D.x + 3.0 * TBH), D.z)])
			print("Q stand planet=%d entrance=%s rival_up_bh=%.1f thrower_up_bh=%.1f rival_state=%s sea_at_rival=%s" % [p, entrance, (D.y - WorldTerrain.groundY(S, D.x, D.z)) / TBH, (A.y - WorldTerrain.groundY(S, A.x, A.z)) / TBH, D.state, str(WorldTerrain.seaAt(S, D.x))])
			for way in [1.0, -1.0]:
				var prof: PackedStringArray = []
				for k in range(0, 21, 2):
					prof.append("%d:%+.1f" % [k, (WorldTerrain.groundY(S, SimWrap.wrap(D.x + way * k * TBH), D.z) - D.y) / TBH])
				print("Q ground planet=%d way=%+.0f from_rival_bh=%s" % [p, way, ",".join(prof)])
			var snap: NetSnapshot = NetSnapshot.take(S)
			for way in [1.0, -1.0]:
				NetSnapshot.restore(_main.host.S, snap)
				for d in [0, 1]:
					_axis(d, JOY_AXIS_LEFT_X, 0.0)
					_axis(d, JOY_AXIS_RIGHT_X, 0.0)
				var r: Dictionary = await _tp_first_one("way", 0, way)
				r["planet"] = p
				r["entrance"] = entrance
				rows.append(r)
				if r.has("peak"):
					print("Q peak planet=%d way=%+.0f along_bh=%.1f body_above_start_bh=%+.1f ground_there_vs_start_bh=%+.1f depth=%.0f" % [p, way, r.peak[0], r.peak[1], r.peak[2], r.peak[3]])
				print("Q why planet=%d entrance=%s way=%+.0f %s" % [p, entrance, way, _tp_why(r)])
				print("Q throw matrix planet=%d entrance=%s way=%+.0f top=%s up_let=%.2f went=%s plan='%s' high_bh=%.1f len_bh=%.1f trench_bh=%.1f stop_speed=%.0f end=%s as_it_should=%s%s" % [p, entrance, way, str(r.top), r.up_let, r.fam if r.fam != "" else "nothing", r.plan, r.high, r.len, r.trench, r.v, r.end, str(r.good), "" if r.why == "" else " refused=" + r.why])
	for entrance in ["played", "skipped"]:
		var got: Array = rows.filter(func(r): return r.entrance == entrance)
		print("Q page matrix %s throws=%d as_it_should=%d no_full_hold=%d thrown_along=%d over_5bh=%d no_trench=%d stops_over_900=%d" % [entrance, got.size(), got.filter(func(r): return r.good).size(), got.filter(func(r): return not r.top).size(), got.filter(func(r): return r.fam == "throw").size(), got.filter(func(r): return r.fam != "" and r.high > 5.0).size(), got.filter(func(r): return r.fam != "" and r.trench <= 0.0).size(), got.filter(func(r): return r.v > 900.0).size()])
	_finish(0)


var _tp_me: int = 0                # the seat that throws


## The far player of a pretend link: holds nothing.
class _StillBot:
	var word: int = 0
	func next() -> int:
		return SimIntent.pack(SimIntent.new())


## The throw's first go in a network start: the game's own Host path (lan_match, then lan_start) onto a pretend link (no socket: both ends are in this
## program), so planet, mode and no entrance are what a network match gets. This player is the host in one start and the friend who joined in the next,
## and throws right in one and left in another. The far player stands still. Nothing in the match is written. --q-sub=net. net:duel is a stand-in the
## menu cannot reach: the same link with the Pile-On left off.
func _tp_net() -> void:
	var rows: Array = []
	for seat in [0, 1]:
		for way in [1.0, -1.0]:
			if not _ui.is_start_menu_open():
				if _main.host.lan != null:
					_main.host.lan.leave()
					_main.host.lan = null
				if not await _open_modes_list():
					return _finish(1)
			if not await _versus2():
				print("Q FAIL net: no match to host from")
				return _finish(1)
			var args: Dictionary = {"lan-loop": "lan", "lan-as": str(seat)}
			var lan := NetLan.new(_main.host, args)
			lan.sayTitle = false
			var m: Dictionary = _main.lan_match({})
			var su: Dictionary = (m.setup as Dictionary).duplicate(true)
			if _tsub == "net:duel":
				su["horde"] = false
			lan.seed = int(m.seed)
			var old: Array = _mark()
			_main.lan_start(lan.seed, NetLan.AI.duplicate(), su, lan.hubSlot)
			if not await _until(func(): return not bool(_main.lan_building()) and _ready_match() and _is_new(old), 120.0):
				print("Q FAIL net: the network match was not built")
				return _finish(1)
			_main.host.lan = lan
			_main.host.hub.slot_device[lan.hubSlot] = "pad"   # (no controller is connected to a headless run: the pad is given as lan_start gives a connected one)
			_main.host.hub.slot_pad[lan.hubSlot] = 0
			_main.host.hub.claimed[lan.hubSlot] = true
			if not await _until(func(): return lan.net != null and lan.peer != null, 30.0):
				print("Q FAIL net: the pretend link did not open: " + str(lan.failed))
				return _finish(1)
			lan.peer.bot = _StillBot.new()
			await _frames(180)
			var S = _main.host.S
			_tp_me = seat
			var A = S.fighters[_tp_me]
			var D = S.fighters[1 - _tp_me]
			print("Q matrix net_mode horde=%s planet=%d bodies=%d throw_along_ground_on=%s" % [str(S.hordeOn), int(su.get("planet", -1)), S.fighters.size(), str(DirStick.throwOn(S))])
			if S.hordeOn:
				rows.append({"good": false, "top": false, "fam": "", "high": 0.0, "trench": 0.0, "v": 0.0})
				break
			print("Q matrix start net hub_slot=%d seat=%d planet=7 had_entrance=%s tick=%d far_tick=%d tier=%d ki=%.0f gap_bh=%.1f failed=%s" % [lan.hubSlot, seat + 1, str(S.intro != null and S.intro.left > 0), int(S.tick), int(lan.peerS.tick), int(A.tier), A.ki, absf(SimWrap.sdx(A.x, D.x)) / TBH, str(lan.failed)])
			var r: Dictionary = await _tp_first_one("way", 0, way)
			await _frames(240)
			S = _main.host.S
			var P = lan.peerS
			var apart: float = 0.0
			for k in range(2):
				apart = maxf(apart, absf(SimWrap.sdx(S.fighters[k].x, P.fighters[k].x)) + absf(S.fighters[k].y - P.fighters[k].y))
			r["entrance"] = "net"
			rows.append(r)
			print("Q why net seat=%d way=%+.0f %s" % [seat + 1, way, _tp_why(r)])
			print("Q throw matrix net seat=%d way=%+.0f top=%s up_let=%.2f went=%s plan='%s' high_bh=%.1f len_bh=%.1f trench_bh=%.1f stop_speed=%.0f end=%s as_it_should=%s%s two_ends_apart=%.0f far_ground_trenches=%d ground_trenches=%d failed=%s" % [seat + 1, way, str(r.top), r.up_let, r.fam if r.fam != "" else "nothing", r.plan, r.high, r.len, r.trench, r.v, r.end, str(r.good), "" if r.why == "" else " refused=" + r.why, apart, _tp_trenches(P), _tp_trenches(S), str(lan.failed)])
			_tp_me = 0
	print("Q page matrix net throws=%d as_it_should=%d no_full_hold=%d thrown_along=%d over_5bh=%d no_trench=%d stops_over_900=%d" % [rows.size(), rows.filter(func(r): return r.good).size(), rows.filter(func(r): return not r.top).size(), rows.filter(func(r): return r.fam == "throw").size(), rows.filter(func(r): return r.fam != "" and r.high > 5.0).size(), rows.filter(func(r): return r.fam != "" and r.trench <= 0.0).size(), rows.filter(func(r): return r.v > 900.0).size()])
	_finish(0)


## Why a throw isn't as it should be, in words; "good" when it is.
func _tp_why(r: Dictionary) -> String:
	if r.good:
		return "good"
	var w: PackedStringArray = []
	if not r.top:
		w.append("no full hold")
	if r.why != "":
		w.append("refused " + str(r.why))
	if r.fam == "":
		w.append("nothing sent")
	elif r.fam != "throw":
		w.append("sent %s, not along" % str(r.fam))
	if r.up_let > 1.0:
		w.append("rival was %.1f bh up at the let-go" % r.up_let)
	if r.high > 5.0:
		w.append("rose %.1f bh" % r.high)
	if r.has("off"):
		w.append("left the ground %.1f bh along" % r.off)
	if r.fam != "" and r.trench <= 0.0:
		w.append("no trench")
	elif r.fam != "" and r.trench < r.len / 3.0:
		w.append("trench %.1f bh of %.1f" % [r.trench, r.len])
	if r.v > 900.0:
		w.append("stopped from %.0f" % r.v)
	if r.fam != "" and r.len <= 0.0:
		w.append("never slid")
	return "; ".join(w)


func _tp_trenches(S) -> int:
	var n: int = 0
	for k in range(S.storeN):
		if int(S.store[k * WorldStore.STRIDE]) == WorldStore.KIND_TRENCH:
			n += 1
	return n


func _case_throwpad() -> void:
	if _tsub.begins_with("net"):
		await _tp_net()
		return
	if _tsub.begins_with("matrix"):
		await _tp_matrix()
		return
	if not await _versus2():
		return _finish(1)
	if _tsub.begins_with("first"):
		await _tp_first(_tsub == "first-skip")
		return
	await _frames(120)
	var S = _main.host.S
	print("Q throw switch=%s upBh=%s buildingBh=%s" % [str(DirStick.cfg().fullSend.get("groundThrow", {}).get("enabled", "absent")), str(DirStick.cfg().fullSend.get("groundThrow", {}).get("upBh", "-")), str(DirStick.cfg().fullSend.get("groundThrow", {}).get("buildingBh", "-"))])
	var spots: Array = _tp_spots(S)
	print("Q throw open_places=%d" % spots.size())
	if spots.is_empty():
		return _finish(1)
	if _tsub == "along":
		for tier in [1, 2, 3, 4]:
			var got: Array = []
			for k in range(10):
				var sp: Array = spots[(k + tier) % spots.size()]
				var r: Dictionary = await _tp_try(sp, tier, k % 2, {"shift": 96.0 * (k / spots.size())})   # (the same place again is taken three columns on: the match is put back, so the same throw would repeat to the bit)
				_tp_line("along", tier, k % 2, sp, r)
				got.append(r)
			var thrown: Array = got.filter(func(r): return r.fam == "throw")
			var lens: Array = thrown.map(func(r): return r.len)
			lens.sort()
			print("Q page throw along tier=%d thrown=%d/10 full_holds=%d no_bounce=%d left_ground_after_touch=%d length_bh least=%.0f middle=%.0f most=%.0f" % [tier, thrown.size(), got.filter(func(r): return r.top).size(), thrown.filter(func(r): return r.bounces == 0).size(), thrown.filter(func(r): return r.left > 0).size(), lens[0] if not lens.is_empty() else -1.0, lens[lens.size() / 2] if not lens.is_empty() else -1.0, lens[-1] if not lens.is_empty() else -1.0])
	elif _tsub == "edges":
		var rows: Array = [["up0.9", {"up": 0.9}, "throw"], ["up1.1", {"up": 1.1}, "across"], ["lying", {"what": "down"}, "throw"], ["lying-fights-back", {"what": "down", "back": true}, "throw"],
			["standing-fights-back", {"back": true}, ""], ["staggered", {"what": "stagger"}, "throw"], ["popped", {"what": "popped"}, "across"], ["just-thrown", {"what": "thrown"}, "across"], ["buried", {"what": "buried"}, "not-throw"]]
		for row in rows:
			var got: Array = []
			for k in range(8):
				var sp: Array = spots[(k * 3 + 1) % spots.size()]
				var tier: int = 1 + (k % 4)
				var o: Dictionary = row[1].duplicate()
				o["shift"] = 96.0 * ((k * 3 + 1) / spots.size())
				var r: Dictionary = await _tp_try(sp, tier, k % 2, o)
				_tp_line(row[0], tier, k % 2, sp, r)
				got.append(r)
			var tally: Dictionary = {}
			for r in got:
				var key: String = r.fam if r.fam != "" else ("nothing:" + (r.why if r.why != "" else "no word"))
				tally[key] = int(tally.get(key, 0)) + 1
			print("Q page throw %s want=%s full_holds=%d/8 thrower_hit_in=%d/8 went=%s" % [row[0], row[2] if row[2] != "" else "(reading)", got.filter(func(r): return r.top).size(), got.filter(func(r): return r.hit_back > 0).size(), JSON.stringify(tally)])
	elif _tsub == "town":
		for wall in [9.0, 11.0]:
			var places: Array = _tp_places(S, wall, 95.0)
			print("Q throw places at %.0f bh: %d" % [wall, places.size()])
			var got: Array = []
			var used: Array = []
			var k: int = 0
			while got.size() < 10 and k < places.size():
				var sp: Array = places[k]
				k += maxi(1, places.size() / 14)
				if not _main.host.S.buildings[int(sp[2])].alive:
					continue
				var tier: int = 1 + (got.size() % 4)
				var r: Dictionary = await _tp_try(sp, tier, got.size() % 2, {})
				_tp_line("wall%.0f b=%d" % [wall, int(sp[2])], tier, got.size() % 2, sp, r)
				got.append(r)
			var into: int = got.filter(func(r): return r.plan.contains("BUILDING")).size()
			print("Q page throw wall=%.0fbh n=%d thrown_word=%d into_a_building=%d reached=%d along=%d" % [wall, got.size(), got.filter(func(r): return r.fam == "throw").size(), into, got.filter(func(r): return r.end == "building").size(), got.filter(func(r): return r.plan == "DRIVE DOWN").size()])
	elif _tsub == "loop":
		var sp: Array = spots[0]
		await _tp_try(sp, 3, 0, {})
		var t0: int = Time.get_ticks_msec()
		var throws: int = 0
		var bad: int = 0
		var free_since: bool = true
		var holding: int = 0
		_tev.clear()
		while Time.get_ticks_msec() - t0 < 90000:
			S = _main.host.S
			var A = S.fighters[0]
			var D = S.fighters[1]
			A.ki = 100.0
			A.hp = 100000.0
			D.hp = 100000.0
			var dx: float = SimWrap.sdx(A.x, D.x)
			var way: float = 1.0 if dx >= 0.0 else -1.0
			if holding == 0:
				_axis(0, JOY_AXIS_LEFT_X, way if absf(dx) > 120.0 else 0.0)
				if absf(dx) <= 260.0 and D.state != "launched" and A.state != "launched":
					_axis(0, JOY_AXIS_LEFT_X, 0.0)
					_axis(0, JOY_AXIS_RIGHT_X, way)
					holding = 1
			else:
				holding += 1
				var n: int = DirBeamMove._g(A, DirBeamMove.M_COUNT)
				if (n > 0 and DirBeamMove.stage(A) >= n and holding > 40) or holding > 200:
					_axis(0, JOY_AXIS_RIGHT_X, 0.0)
					holding = -40
			await get_tree().process_frame
			S = _main.host.S
			D = S.fighters[1]
			if D.stunTicks == 0 and (D.state == "free" or D.state == "charging" or D.state == "locked"):
				free_since = true
			for e in _tev:
				if e[0] == "cue" and e[2] == "stick_full_send" and e[1] == 0 and e[4] == "throw":
					throws += 1
					if not free_since:
						bad += 1
					free_since = false
			_tev.clear()
		print("Q page throw loop seconds=90 throws=%d thrown_again_without_control=%d" % [throws, bad])
	_finish(0)


## The pilot's own check: start a Pile-On, say its dice, planet and where player one stands, and end.
func _case_dice() -> void:
	if not await _start_mode("horde", false):
		return _finish(1)
	var S = _main.host.S
	print("Q page dice seed=%s dice=%d buildings=%d player_x=%.0f first_rolls=%d,%d,%d" % [str(_main.host.seed), _rng.seed, S.buildings.size(), S.fighters[0].x, _rng.randi_range(0, 9), _rng.randi_range(0, 9), _rng.randi_range(0, 9)])
	_finish(0)


# The first throw of a match, the way the game starts: menu, Versus, the entrance (played, or skipped with a press), from where it leaves the two
# fighters (rulings: the Executive Producer, 22 December 2026). The rival presses nothing. "flown": player one flies to them with the left stick and
# throws. "on" / "back": player one is stood beside them, on the side they came from or across, as Combat's first_throw.gd does.
# "As it should": sent along the ground, never over 5 bh up, no stop over 900 u/s, and a trench at least a third as long as the slide.
func _tp_first(skip: bool) -> void:
	var S = _main.host.S
	var waited: int = 0
	while S.intro != null and S.intro.left > 0 and waited < 3600:
		if skip and waited == 45:
			_press(0, JOY_BUTTON_A, true)
		if skip and waited == 48:
			_press(0, JOY_BUTTON_A, false)
		await get_tree().process_frame
		S = _main.host.S
		waited += 1
	for i in range(10):
		await get_tree().process_frame
	S = _main.host.S
	var A = S.fighters[0]
	var D = S.fighters[1]
	var cfg: Dictionary = DirStick.cfg().fullSend.get("groundThrow", {})
	print("Q first entrance=%s ticks=%d T=%.1f throw=%s trench=%s planet_first_match=true gap_bh=%.1f ground_rival=%.0f ground_3bh_each_side=%.0f,%.0f" % ["skipped" if skip else "played", waited, float(S.T), str(cfg.get("enabled", "absent")), str(FileAccess.get_file_as_string("res://data/biomes/trench.json").contains("\"enabled\": true")), absf(SimWrap.sdx(A.x, D.x)) / TBH, WorldTerrain.groundY(S, D.x, D.z), WorldTerrain.groundY(S, SimWrap.wrap(D.x - 3.0 * TBH), D.z), WorldTerrain.groundY(S, SimWrap.wrap(D.x + 3.0 * TBH), D.z)])
	var snap: NetSnapshot = NetSnapshot.take(S)
	var rows: Array = []
	for how in ["flown", "on", "back"]:
		for tier in [1, 2, 3, 4]:
			NetSnapshot.restore(_main.host.S, snap)
			for d in [0, 1]:
				_axis(d, JOY_AXIS_LEFT_X, 0.0)
				_axis(d, JOY_AXIS_RIGHT_X, 0.0)
			var r: Dictionary = await _tp_first_one(how, tier)
			rows.append(r)
			print("Q throw first %s tier=%d way=%+.0f top=%s up_let=%.2f went=%s plan='%s' high_bh=%.1f len_bh=%.1f trench_bh=%.1f stop_speed=%.0f end=%s as_it_should=%s%s" % [how, tier, r.way, str(r.top), r.up_let, r.fam if r.fam != "" else "nothing", r.plan, r.high, r.len, r.trench, r.v, r.end, str(r.good), "" if r.why == "" else " refused=" + r.why])
	for how in ["flown", "on", "back"]:
		var got: Array = rows.filter(func(r): return r.how == how)
		print("Q page first %s as_it_should=%d/%d thrown_word=%d over_5bh=%d no_trench=%d stops_over_900=%d" % [how, got.filter(func(r): return r.good).size(), got.size(), got.filter(func(r): return r.fam == "throw").size(), got.filter(func(r): return r.high > 5.0).size(), got.filter(func(r): return r.trench <= 0.0).size(), got.filter(func(r): return r.v > 900.0).size()])
	print("Q page first all as_it_should=%d/%d" % [rows.filter(func(r): return r.good).size(), rows.size()])
	_finish(0)


## tier 0: the match is left as it is. want: the way the throw should go (flown round to the other side when the rival is in the way).
func _tp_first_one(how: String, tier: int, want: float = 0.0) -> Dictionary:
	var r: Dictionary = {"how": how, "way": 0.0, "top": false, "up_let": -9.0, "fam": "", "plan": "", "why": "", "high": 0.0, "len": 0.0, "trench": 0.0, "v": 0.0, "end": "", "good": false}
	var S = _main.host.S
	var A = S.fighters[_tp_me]
	var D = S.fighters[1 - _tp_me]
	for f in ([A, D] if tier > 0 else []):
		f.tier = float(tier)
		f.power = 50.0
		f.ki = 100.0
		f.hp = 100000.0
	var came: float = 1.0 if SimWrap.sdx(A.x, D.x) >= 0.0 else -1.0
	var way: float = came if how != "back" else -came
	if want != 0.0:   # to the side the throw needs, with the left stick: over the top when the rival is in the way
		way = want
		if came != want:
			await _tp_fly(SimWrap.sdx(D.x, A.x), 3.0 * TBH)
			await _tp_fly(-want * 95.0, 3.0 * TBH)
		await _tp_fly(-want * 95.0, 0.0)
		for i in range(20):
			await get_tree().process_frame
	elif how != "flown":
		A.x = SimWrap.wrap(D.x - way * 95.0)
		A.y = WorldTerrain.groundY(S, A.x, A.z)
		for i in range(20):
			await get_tree().process_frame
	else:
		var f2: int = 0
		var lx: float = 0.0
		while f2 < 600:
			S = _main.host.S
			A = S.fighters[_tp_me]
			D = S.fighters[1 - _tp_me]
			var dx: float = SimWrap.sdx(A.x, D.x)
			var dy: float = D.y - A.y
			var mx: float = 0.0 if absf(dx) <= 150.0 else (1.0 if dx > 0.0 else -1.0)
			var my: float = 0.0 if absf(dy) <= 60.0 else (-1.0 if dy > 0.0 else 1.0)
			_axis(0, JOY_AXIS_LEFT_X, mx)
			_axis(0, JOY_AXIS_LEFT_Y, my)
			if mx == 0.0 and my == 0.0:
				break
			await get_tree().process_frame
			f2 += 1
		_axis(0, JOY_AXIS_LEFT_X, 0.0)
		_axis(0, JOY_AXIS_LEFT_Y, 0.0)
		for i in range(20):
			await get_tree().process_frame
		S = _main.host.S
		A = S.fighters[_tp_me]
		D = S.fighters[1 - _tp_me]
		way = 1.0 if SimWrap.sdx(A.x, D.x) >= 0.0 else -1.0
	r.way = way
	S = _main.host.S
	D = S.fighters[1 - _tp_me]
	_tev.clear()
	var frame: int = 0
	var topAt: int = -1
	var letGo: int = -1
	var sentAt: int = -1
	var n0: int = 0
	var tx: float = NAN
	var v0: float = 0.0
	_axis(0, JOY_AXIS_RIGHT_X, way)
	while frame < 1100:
		S = _main.host.S
		A = S.fighters[_tp_me]
		D = S.fighters[1 - _tp_me]
		if letGo < 0 and tier > 0:
			A.ki = 100.0
		var n: int = DirBeamMove._g(A, DirBeamMove.M_COUNT)
		if letGo < 0 and topAt < 0 and n > 0 and DirBeamMove.stage(A) >= n:
			topAt = frame
			r.top = true
		if letGo < 0 and ((topAt >= 0 and frame >= topAt + 3) or frame >= 240):
			letGo = frame
			r.up_let = (D.y - WorldTerrain.groundY(S, D.x, D.z)) / TBH
			n0 = S.storeN
			_axis(0, JOY_AXIS_RIGHT_X, 0.0)
		var before_v: float = D.slide
		await get_tree().process_frame
		S = _main.host.S
		D = S.fighters[1 - _tp_me]
		for e in _tev:
			if e[0] == "cue" and e[2] == "stick_full_send" and e[1] == _tp_me and e[3] == "toward":
				r.fam = e[4]
				sentAt = frame
			elif e[0] == "cue" and e[2] == "stick_refused" and e[1] == _tp_me:
				r.why = e[4]
			elif e[0] == "launch_plan" and e[5] == 1 - _tp_me and sentAt >= 0 and r.plan == "":
				r.plan = e[6]
			elif sentAt >= 0 and e[0] == "journey_end" and e[1] == 1 - _tp_me:
				r.end = e[2]
				v0 = before_v
		_tev.clear()
		frame += 1
		if sentAt >= 0:
			if not r.has("x0"):
				r["x0"] = D.x
				r["y0"] = D.y
			var hi: float = (D.y - WorldTerrain.groundY(S, D.x, D.z)) / TBH
			if hi > r.high:
				r["peak"] = [absf(SimWrap.sdx(r.x0, D.x)) / TBH, (D.y - r.y0) / TBH, (WorldTerrain.groundY(S, D.x, D.z) - r.y0) / TBH, D.z]
			r.high = maxf(r.high, hi)
			if D.slide > 0.0:
				r["slid"] = true
			elif r.has("slid") and not r.has("off") and D.state == "launched" and hi > 0.5:
				r["off"] = absf(SimWrap.sdx(r.x0, D.x)) / TBH
			if D.slide > 0.0:
				if is_nan(tx):
					tx = D.x
				v0 = D.slide
			if D.state != "launched" and frame > sentAt + 5:
				break
		elif letGo >= 0 and frame > letGo + 150:
			break
	if sentAt >= 0:
		S = _main.host.S
		D = S.fighters[1 - _tp_me]
		r.v = v0
		if r.end == "":
			r.end = str(D.state)
		r.len = 0.0 if is_nan(tx) else absf(SimWrap.sdx(tx, D.x)) / TBH
		var long: float = 0.0
		for k in range(n0, S.storeN):
			var o: int = k * WorldStore.STRIDE
			if int(S.store[o]) != WorldStore.KIND_TRENCH or S.store[o + 8] <= SimConst.COL + 0.5:
				continue
			var ex: float = S.store[o + 1] - S.store[o + 4]
			var ey: float = S.store[o + 2] - S.store[o + 5]
			var ez: float = S.store[o + 3] - S.store[o + 6]
			long += 2.0 * asin(minf(1.0, sqrt(ex * ex + ey * ey + ez * ez) * 0.5)) * SimField.R / TBH
		r.trench = long
		r.good = r.fam == "throw" and r.high <= 5.0 and r.v <= 900.0 and r.len > 0.0 and long >= r.len / 3.0
	_axis(0, JOY_AXIS_RIGHT_X, 0.0)
	return r


# ------------------------------------------------------------------ the third copy's new rows (22 December)

var _p1kb: bool = false            # leave player one on the keyboard at the setup page
var _pc: Array = []                # Pile-On charge events: [tick, what, text, source, actor]
var _slid_was: Array = [0.0, 0.0]  # each fighter's slide speed on the tick before
var _slides: Dictionary = {"journeys": 0, "slid": 0, "dead": 0, "ends": {}, "rubble": 0, "fast": []}


## Every launched body's journey: how it ended, whether it had been sliding, and whether a fast slide stopped in one tick. Also the big pieces
## the picture lands (each is told to the rubble sound).
func _count_slides(S, events: Array) -> void:
	if _case == "pilecharge":
		for e in events:
			if str(e.type) == "cue" and str(e.kind).begins_with("horde_") or (str(e.type) == "cue" and str(e.kind) == "stick_stage" and int(e.actor) == 0):
				var src: String = str(e.source)
				if str(e.kind) == "horde_pack":
					src = _pc_kind(S, src)   # the kind as the blow lands: a place is reused by another kind later in the run
				_pc.append([int(S.tick), str(e.kind), str(e.text), src, int(e.actor), bool(S.fighters[0].brink), int(S.fighters[0].hd.phase), float(S.fighters[0].hp)])
	for e in events:
		if str(e.type) == "journey_end" and int(e.actor) < 2:
			var i: int = int(e.actor)
			_slides.journeys += 1
			var was: float = float(_slid_was[i])
			var how: String = str(e.kind)
			_slides.ends[how] = int(_slides.ends.get(how, 0)) + 1
			if was > 0.0:
				_slides.slid += 1
			if was > 900.0 and how != "wall":
				_slides.dead += 1
				_slides.fast.append(int(was))
	for i in range(mini(2, S.fighters.size())):
		_slid_was[i] = float(S.fighters[i].slide)
	var vfx = _main.host.get("vfx")
	if vfx != null and vfx.meet != null and not vfx.meet.landed.is_empty():
		var at: int = int(vfx.meet.landed[0].tick)   # the picture steps after this signal, so the list here is the tick before's
		if at > int(_slides.get("seen", -1)):
			_slides["seen"] = at
			_slides.rubble += vfx.meet.landed.size()


func _slide_report(tag: String) -> void:
	print("Q page slides %s journeys=%d ended_from_a_slide=%d stopped_in_one_tick_over_900=%d speeds=%s ends=%s big_pieces_landed=%d" % [tag, _slides.journeys, _slides.slid, _slides.dead, str(_slides.fast), JSON.stringify(_slides.ends), _slides.rubble])


## The menu at three window sizes: every row of the list of modes is reached by pad and by keys, and the network card opens and backs out by both.
func _case_menufit() -> void:
	await _until(func(): return _ui.is_start_menu_open(), 30.0)
	await _frames(40)
	for size in [Vector2i(960, 540), Vector2i(1280, 650), Vector2i(1280, 1024), Vector2i(1280, 720)]:
		get_window().size = size
		await _frames(30)
		var tag: String = "%dx%d" % [size.x, size.y]
		var w: Dictionary = _ui.menu_where()
		if str(w.page) != "modes":
			await _open_modes_list()
			w = _ui.menu_where()
		var rows: Array = w.rows
		print("Q page menufit %s screen=%s page='%s' rows=%s" % [tag, str(_ui.layout.vp), str(w.page), str(rows)])
		var plan: Dictionary = _ui.menu_plan()
		var out: Array = []
		var said: Array = []
		for it in plan.get("items", []):
			if it.has("rect"):
				var r: Rect2 = it.rect
				if not Rect2(Vector2.ZERO, _ui.layout.vp).grow(1.0).encloses(r):
					out.append(str(it.get("row", "?")))
		var seen_pad: Dictionary = {}
		for i in range(rows.size() + 2):
			seen_pad[str(_ui.menu_where().focus)] = true
			await _tap(JOY_BUTTON_DPAD_DOWN)
		var seen_key: Dictionary = {}
		for i in range(rows.size() + 2):
			seen_key[str(_ui.menu_where().focus)] = true
			await _key(KEY_DOWN)
		print("Q page menufit %s fits=%s drawn_outside=%s by_pad=%d/%d by_keys=%d/%d" % [tag, str(plan.get("fits", "?")), str(out), rows.filter(func(r): return seen_pad.has(r)).size(), rows.size(), rows.filter(func(r): return seen_key.has(r)).size(), rows.size()])
		for how in ["pad", "keys"]:
			for want in ["lan", "practice"]:
				if not rows.has(want):
					print("Q page menufit %s %s by_%s NOT LISTED" % [tag, want, how])
					continue
				for i in range(rows.size() + 2):
					if str(_ui.menu_where().focus) == want:
						break
					if how == "pad":
						await _tap(JOY_BUTTON_DPAD_DOWN)
					else:
						await _key(KEY_DOWN)
				if how == "pad":
					await _tap(JOY_BUTTON_A)
				else:
					await _key(KEY_ENTER)
				await _frames(10)
				var at: Dictionary = _ui.menu_where()
				var words: Array = []
				for it in _ui.menu_plan().get("items", []):
					for k in ["text", "label", "title"]:
						if it.has(k) and str(it[k]) != "":
							words.append(str(it[k]))
				var p2: Dictionary = _ui.menu_plan()
				var title: String = str(p2.get("title", ""))
				print("Q page menufit %s %s by_%s opens page='%s' card='%s' title='%s' rows=%s online_word=%s" % [tag, want, how, str(at.page), str(at.card), title, str(at.rows), str(JSON.stringify(p2).contains("Play online"))])
				if how == "pad":
					await _tap(JOY_BUTTON_B)
				else:
					await _key(KEY_ESCAPE)
				await _frames(10)
				if str(_ui.menu_where().page) != "modes":
					print("Q FAIL menufit %s: Back from %s by %s left page '%s'" % [tag, want, how, str(_ui.menu_where().page)])
					await _open_modes_list()
		print("Q page menufit %s list_says_play_online=%s" % [tag, str(JSON.stringify(_ui.menu_plan()).contains("Play online"))])
	_finish(0)


## Pile-On, alone on a pad: walk up to the nearest of the crowd, hold B for 30 ticks, let go, and see what becomes of the charge. Player one's
## health is topped up between holds, so the run lasts.
func _case_pilecharge() -> void:
	if not await _start_mode("horde", false):
		return _finish(1)
	_bots = []
	await _until(func(): return _ready_match() and int(_main.host.S.horde.wave) >= 1, 60.0)
	await _frames(60)
	var holds: Array = []
	var guard: int = 0
	while holds.size() < 120 and guard < 2000 and not _ended():
		guard += 1
		var S = _main.host.S
		if float(S.horde.t) / 60.0 > 330.0:
			break
		var me = S.fighters[0]
		me.hp = me.maxhp
		var T = null
		var bd: float = INF
		for j in range(SimHorde.seats, mini(SimHorde.placeEnd(), S.fighters.size())):
			var f = S.fighters[j]
			if f.out or f.hd == null or f.hd.phase == 6:
				continue
			var d: float = DirBands.dist(me, f)
			if d < bd:
				bd = d
				T = f
		if T == null:
			await _frames(10)
			continue
		var dx: float = SimWrap.sdx(me.x, T.x)
		var dy: float = T.y - me.y
		if absf(dx) > 180.0 or absf(dy) > 100.0:
			_axis(0, JOY_AXIS_LEFT_X, 0.0 if absf(dx) <= 120.0 else (1.0 if dx > 0.0 else -1.0))
			_axis(0, JOY_AXIS_LEFT_Y, 0.0 if absf(dy) <= 60.0 else (-1.0 if dy > 0.0 else 1.0))
			await _frames(4)
			continue
		_axis(0, JOY_AXIS_LEFT_X, 0.0)
		_axis(0, JOY_AXIS_LEFT_Y, 0.0)
		if me.state != "free" or me.stunTicks > 0:
			await _frames(6)
			continue
		var from: int = _pc.size()
		_press(0, JOY_BUTTON_B, true)
		await _frames(30)
		_press(0, JOY_BUTTON_B, false)
		await _frames(70)
		holds.append(_pc.slice(from))
	_pc_report(holds)
	_slide_report("pilecharge")
	_finish(0)


func _pc_kind(S, keys: String) -> String:
	for f in S.fighters:
		if f.hd != null and f.hd.kind != 0 and str(f.keys) == keys:
			return str(SimHorde.KINDS[f.hd.kind])
	return keys


func _pc_report(holds: Array) -> void:
	var S = _main.host.S
	var n: Dictionary = {"holds": holds.size(), "started": 0, "released": 0, "landed": 0, "spoiled": 0, "shrugged": 0, "shrug_released": 0, "shrug_landed": 0, "shrug_then_spoiled": 0}
	var why: Dictionary = {}
	var odd: Array = []
	var after: Array = []
	for h in holds:
		var started: int = -1
		var flash: int = -1
		var rel: int = -1
		var sp: int = -1
		var shrug: int = 0
		var shrugAt: Array = []
		var hits: Array = []   # [tick, kind]; a spoiling hit's cue comes after "spoiled", on the same tick
		var landed: bool = false
		for e in h:
			if e[1] == "horde_charge" and e[4] == 0:
				if e[2] == "start" and started < 0:
					started = e[0]
				elif e[2] == "release" and rel < 0:
					rel = e[0]
				elif e[2] == "spoiled" and sp < 0:
					sp = e[0]
				elif e[2] == "shrug":
					shrug += 1
					shrugAt.append(e[0])
			elif e[1] == "stick_stage" and flash < 0:
				flash = e[0]
			elif e[1] == "horde_pack" and e[2] == "hit" and e[4] == 0 and started >= 0:
				hits.append([e[0], str(e[3])])
			elif e[1] in ["horde_knock", "horde_break", "horde_fall", "horde_guard", "horde_bounce"] and rel >= 0 and e[4] >= SimHorde.seats and e[0] <= rel + 45:
				landed = true
		if started < 0:
			continue
		n.started += 1
		if rel >= 0:
			n.released += 1
			if landed:
				n.landed += 1
				after.append(0)
		if shrug > 0:
			n.shrugged += 1
			if rel >= 0:
				n.shrug_released += 1
				if landed:
					n.shrug_landed += 1
			if sp >= 0:
				n.shrug_then_spoiled += 1
		if sp >= 0:
			n.spoiled += 1
			var at: Array = hits.filter(func(x): return x[0] == sp)
			var k: String = "no hit: stunned, taken or down"
			if not at.is_empty():
				var who: String = str(at[0][1])
				var flashed: bool = flash >= 0 and flash <= sp
				var earlier: bool = shrugAt.any(func(x): return x < sp)
				k = ("%s before the first flash" % who) if not flashed else (("%s, a second hit" % who) if earlier else ("%s, first hit after the flash" % who))
				if flashed and not earlier and (who.contains("fodder") or who.contains("speedster")):
					odd.append(sp)
					var seen: Array = h.filter(func(e): return e[0] >= sp - 1 and e[0] <= sp + 1 and e[4] == 0).map(func(e): return "%s:%s@%d brink=%s phase=%d hp=%.0f" % [e[1], e[2], e[0], str(e[5]), e[6], e[7]])
					print("Q charge odd started=%d flash=%d spoiled=%d released=%d hits=%s shrugs=%s cues=%s" % [started, flash, sp, rel, str(hits), str(shrugAt), str(seen)])
			why[k] = int(why.get(k, 0)) + 1
	print("Q page charge %s" % JSON.stringify(n))
	print("Q page charge spoiled_by=%s light_first_hit_that_spoiled=%d" % [JSON.stringify(why), odd.size()])


## The guide and hints with player one on the keyboard: a short Pile-On driven with keys.
func _case_guidekb() -> void:
	_p1kb = true
	_ui.set_option("control_hints", "always")
	if not await _start_mode("horde", false):
		return _finish(1)
	_bots = []
	await _until(func(): return _ready_match() and int(_main.host.S.horde.wave) >= 1, 60.0)
	await _frames(90)
	var keys: Array = [KEY_D, KEY_F, KEY_W, KEY_G, KEY_A, KEY_F, KEY_S, KEY_G]
	var i: int = 0
	var t0: float = float(_main.host.S.horde.t) / 60.0
	_bots = [0]
	while float(_main.host.S.horde.t) / 60.0 < t0 + 30.0 and not _ended() and i < 600:
		_bots = []
		await _key(keys[i % keys.size()])
		i += 1
		if i % 3 == 0 and _cat() == "play":
			_bots = [0]
			_guide_step()
			_bots = []
	for k in _guide:
		print("Q page guidekb %s samples=%d legend_up=%d" % [k, _guide[k][0], _guide[k][1]])
	var m = _ui.hub.models[0]
	var lo: Dictionary = _ui._legend_o(m, 0)
	var rows: Array = UiHints.rows(m, UiHints.preset_id(m, lo), UiHints.energy_style(m, lo), UiHints.styles(m, lo))
	print("Q page guidekb device=%s hints=%s rows=%s" % [str(_main.host.hub.slot_device[0]), str(_ui.opts.get("control_hints")), JSON.stringify(rows).left(900)])
	_finish(0)


## The throw park's own mark of a body just thrown (DirHorde.T_TW), read by name: a tree without the park has none, and this file must still load there.
func _tp_thrown(f, v: int) -> void:
	var at: int = int((load("res://sim/director/horde.gd") as Script).get_script_constant_map().get("T_TW", -1))
	if at >= 0:
		DirHorde._ts(f, at, v)
