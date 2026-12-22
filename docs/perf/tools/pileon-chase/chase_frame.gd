extends Node
## SINGLE PLAYER by default (2026-12-10: that is where the drops were seen); --lan for the network's setup.
## An autoload (named in an override.cfg beside the exported scratch program; hook-frame.mjs applied): starts a Pile-On match in the game's own main scene with the LAN's setup,
## hands the two seats chase_pad.gd's inputs, runs at 60 a second and writes one CSV row a frame with the time of each part (microseconds). Headless: the CPU's side only, nothing drawn.
##   <program> -- --out=<csv> [--seed=77] [--seconds=120] [--load=<us a tick>]

var _out: String = ""
var _seed: int = 77
var _size: String = ""   # --size=small|medium|big: the planet size (World sizes.json; offered sizes only)
var _planet: int = 7   # the first match's planet (data/biomes/world.json fixed)
var _lan: bool = false
var _ai: bool = false   # --ai: both seats played by the game's own computer player (with --lan)
var _frames: int = 7200
var _main: Node = null
var _stage: int = 0
var _wait: int = 0
var _n: int = 0
var _rows: Array = []
var _last: int = 0
var _fh: Dictionary = {}
var _lost: float = 0.0
var _screen: Vector2i = Vector2i(1280, 720)   # the headless display is 64 by 64 unless told: a chip is then wider than the screen and the HUD walks places no player ever does (2026-12-12). --screen=WxH only to compare
var _held: int = 0   # frames something had paused the host (printed at the end: more than a few means a card is up)
const KEYS: Array = ["g_copy", "ticks", "f_all", "f_pre", "f_advance", "t_sim", "t_cam", "t_consume", "t_drained", "d_rig", "d_planet", "d_anim", "d_hud", "d_rest", "t_vfx", "t_rest", "f_sync", "f_view", "v_pre", "v_sweep", "v_planet", "v_tiles", "g_params", "g_water", "g_foot", "g_scar", "g_bowls", "g_select", "g_profile", "g_cull", "g_ahead", "g_keepoff", "g_fill", "g_budget", "g_urgent", "v_fighters", "v_cues", "v_vfxlayer", "v_beams", "v_particles", "f_hud_audio", "n_tiles", "n_prof", "n_stored", "n_rebake", "n_marks", "n_shadow"]


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
		elif a.begins_with("--seed="):
			_seed = int(a.substr(7))
			Engine.set_meta("chase_seed", _seed)
		elif a.begins_with("--load="):
			Engine.set_meta("chase_load", int(a.substr(7)))   # microseconds of busy-wait a tick: a slower processor's stand-in
		elif a.begins_with("--size="):
			_size = a.substr(7)
		elif a.begins_with("--planet="):
			_planet = int(a.substr(9))
		elif a.begins_with("--mode="):
			Engine.set_meta("chase_mode", a.substr(7))   # fly (default) or brawl
		elif a.begins_with("--screen="):
			var wh: PackedStringArray = a.substr(9).split("x")
			_screen = Vector2i(int(wh[0]), int(wh[1]))
		elif a == "--lan":
			_lan = true
		elif a == "--ai":
			_ai = true
		elif a.begins_with("--seconds="):
			_frames = int(a.substr(10)) * 60
	Engine.max_fps = 60
	get_tree().root.size = _screen


func _built() -> bool:
	return not _main.host.loading() and _main._build_queue.is_empty() and not _main.ui_hud.is_loading() and _main.boot == null


func _process(_delta: float) -> void:
	if _main != null and _main.ui_hud.is_howto_open():
		_main.ui_hud.hide_howto()
	if _stage == 3 and _main.host.paused:
		_held += 1
		_main.host.paused = false
	if _stage == 0:
		var s: Node = get_tree().current_scene
		if s != null and "host" in s and s.host != null:
			_main = s
			if _built():
				_stage = 1
		return
	if _stage == 1:
		if _lan:   # the network's setup: two human seats (net/lan.gd SETUP)
			var su: Dictionary = load("res://net/lan.gd").SETUP.duplicate(true)
			su["horde"] = true
			if _size != "":
				su["planetSize"] = _size
			_main.start_match(_seed, {"p1": _ai, "p2": _ai}, su)
		else:   # a local match, as the menu starts one: Pile-On picked, one player, the game's own setup on the planet asked for
			_main._horde = true
			_main._planet_next = {"planet": _planet, "touch": 3, "planetGen": 3}
			if _size != "":
				_main._planet_next["planetSize"] = _size
			_main.start_match(_seed, {"p1": false, "p2": true})
		_stage = 2
		return
	if _stage == 2:
		if not _built():
			return
		_wait += 1
		if _wait < 120:   # two seconds for the first frames' one-off work
			return
		var seen: Vector2 = get_viewport().get_visible_rect().size
		print("chase_frame: screen %dx%d (asked %dx%d)" % [int(seen.x), int(seen.y), _screen.x, _screen.y])
		if Vector2i(seen) != _screen:
			get_tree().root.size = _screen
			print("chase_frame: screen was changed, set back")
		Engine.set_meta("chase_pad", load(get_script().resource_path.get_base_dir() + "/chase_pad.gd").new())   # read from beside this file (the scratch tree), not the packed copy
		ChaseT.s = {}
		RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)   # a windowed run's processor and card time (0 headless)
		_last = Time.get_ticks_usec()
		_stage = 3
		return
	if _stage == 3:
		var now: int = Time.get_ticks_usec()
		var S = _main.host.S
		# Events cannot be read here (the host empties S.out.fx at the end of its tick): the state is. A roof contact is a body sent with the roof mark whose flight's hits went up; a house
		# down is a rise in the world's structures lost; "hits" is every rise in any body's flight hits (a building struck).
		var hits: int = 0
		var roofs: int = 0
		var alive: int = 0
		for fi in range(S.fighters.size()):
			var fb = S.fighters[fi]
			if fb.hd != null and not fb.out:
				alive += 1
			var fh: int = int(fb.flightHits)
			if fh > int(_fh.get(fi, 0)):
				hits += fh - int(_fh.get(fi, 0))
				if fb.splashed.has(-3):
					roofs += 1
			_fh[fi] = fh
		var lost: float = float(S.world.structuresLost)
		var falls: int = int(lost - _lost)
		_lost = lost
		var row: Array = [_n, S.tick, int(Performance.get_monitor(Performance.TIME_PROCESS) * 1000000.0), now - _last, int(S.swing != null and S.swing.active), int(S.fighters[0].x), S.horde.wave, hits, roofs, falls, alive]
		for k in KEYS:
			row.append(int(ChaseT.s.get(k, 0)))
		var vp: RID = get_viewport().get_viewport_rid()
		row.append(int(RenderingServer.viewport_get_measured_render_time_cpu(vp) * 1000.0))
		row.append(int(RenderingServer.viewport_get_measured_render_time_gpu(vp) * 1000.0))
		_last = now
		ChaseT.s = {}
		if _n > 0:
			_rows.append(",".join(row.map(func(v): return str(v))))
		if String(Engine.get_meta("chase_mode", "fly")) == "tilt" and _n % 300 == 0:   # the ring's gates, every 5 s (tilt mode only: a probe, not a timing)
			var f0 = S.fighters[0]
			var fl: bool = DirSwing._flat(S, f0)
			var rv = DirBrawl.rivalOf(S, f0)
			var nl: int = DirSwing.nudgeList(S, float(f0.x), 1 if float(f0.vx) >= 0.0 else -1).size() if DirSwing.on(S) else -1
			var nl0: Array = DirSwing.nudgeList(S, float(f0.x), 1 if float(f0.vx) >= 0.0 else -1)
			print("tilt rule: rest [%s] nudge since %d on %d win %d first %s swing active %s lm %s" % [DirSwing.restRule(S), DirSwing._g(S, DirSwing.N_SINCE), DirSwing._g(S, DirSwing.N_ON), DirSwing._g(S, DirSwing.N_WIN), str(nl0[0]) if not nl0.is_empty() else "-", S.swing.active, DirSwing.lmOn()])
			print("tilt gate: n %d on %s frame %s flat %s state %s dash %s mx %.1f vx %.0f flat-speed %.0f rival gap %.0f (beyond %.0f) nudge places %d swing.n %d" % [_n, DirSwing.on(S), S.frame != null, fl, f0.state, f0.input.dash, f0.input.mx, float(f0.vx), SimFighter.flightSpeed(S, f0, true), absf(SimWrap.sdx(f0.x, rv.x)), float(DirSwing.cfg().nudge.rivalBeyond), nl, S.swing.n if S.swing != null else -1])
		_n += 1
		if _n >= _frames or SimCore.ended(S):
			var f := FileAccess.open(_out, FileAccess.WRITE)
			f.store_string("frame,tick,process_us,wall_us,swing,x,wave,hits,roofs,falls,alive," + ",".join(KEYS) + ",rcpu_us,gpu_us\n" + "\n".join(_rows) + "\n")
			f.close()
			var last_seen: Vector2 = get_viewport().get_visible_rect().size
			print("chase_frame: screen at end %dx%d" % [int(last_seen.x), int(last_seen.y)])
			var entries: int = 0
			for bucket in S.bIdx:
				entries += bucket.size()
			print("chase_frame: building index entries %d, meet on %s" % [entries, str(S.get("meetOn"))])
			var down: int = 0
			for b in S.buildings:
				if not b.alive:
					down += 1
			print("chase_frame: %d frames, match tick %d, wave %d, felled %d, houses down %d, bodies %d, swings %d, unpaused %d times" % [_rows.size(), S.tick, S.horde.wave, S.horde.felled, down, S.fighters.size(), S.swing.n if S.swing != null else 0, _held])
			Engine.remove_meta("chase_pad")   # an object with a script left in Engine meta is freed after the scripts are gone: a segmentation fault at quit (2026-12-22)
			get_tree().quit()
