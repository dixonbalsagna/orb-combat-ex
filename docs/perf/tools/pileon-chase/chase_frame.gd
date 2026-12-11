extends Node
## SINGLE PLAYER by default (2026-12-10: that is where the drops were seen); --lan for the network's setup.
## An autoload (named in an override.cfg beside the exported scratch program; hook-frame.mjs applied): starts a Pile-On match in the game's own main scene with the LAN's setup,
## hands the two seats chase_pad.gd's inputs, runs at 60 a second and writes one CSV row a frame with the time of each part (microseconds). Headless: the CPU's side only, nothing drawn.
##   <program> -- --out=<csv> [--seed=77] [--seconds=120] [--load=<us a tick>]

var _out: String = ""
var _seed: int = 77
var _planet: int = 7   # the first match's planet (data/biomes/world.json fixed)
var _lan: bool = false
var _frames: int = 7200
var _main: Node = null
var _stage: int = 0
var _wait: int = 0
var _n: int = 0
var _rows: Array = []
var _last: int = 0
var _held: int = 0   # frames something had paused the host (printed at the end: more than a few means a card is up)
const KEYS: Array = ["ticks", "f_all", "f_pre", "f_advance", "t_sim", "t_cam", "t_consume", "t_drained", "d_rig", "d_planet", "d_anim", "d_hud", "d_rest", "t_vfx", "t_rest", "f_sync", "f_view", "v_pre", "v_sweep", "v_planet", "v_tiles", "g_params", "g_water", "g_foot", "g_scar", "g_bowls", "g_select", "g_profile", "g_cull", "g_ahead", "g_keepoff", "g_fill", "g_budget", "g_urgent", "v_fighters", "v_cues", "v_vfxlayer", "v_beams", "v_particles", "f_hud_audio"]


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
		elif a.begins_with("--seed="):
			_seed = int(a.substr(7))
		elif a.begins_with("--load="):
			Engine.set_meta("chase_load", int(a.substr(7)))   # microseconds of busy-wait a tick: a slower processor's stand-in
		elif a.begins_with("--planet="):
			_planet = int(a.substr(9))
		elif a == "--lan":
			_lan = true
		elif a.begins_with("--seconds="):
			_frames = int(a.substr(10)) * 60
	Engine.max_fps = 60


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
			_main.start_match(_seed, {"p1": false, "p2": false}, su)
		else:   # a local match, as the menu starts one: Pile-On picked, one player, the game's own setup on the planet asked for
			_main._horde = true
			_main._planet_next = {"planet": _planet, "touch": 3, "planetGen": 3}
			_main.start_match(_seed, {"p1": false, "p2": true})
		_stage = 2
		return
	if _stage == 2:
		if not _built():
			return
		_wait += 1
		if _wait < 120:   # two seconds for the first frames' one-off work
			return
		Engine.set_meta("chase_pad", load("res://chase_pad.gd").new())
		ChaseT.s = {}
		_last = Time.get_ticks_usec()
		_stage = 3
		return
	if _stage == 3:
		var now: int = Time.get_ticks_usec()
		var S = _main.host.S
		var row: Array = [_n, S.tick, int(Performance.get_monitor(Performance.TIME_PROCESS) * 1000000.0), now - _last, int(S.swing != null and S.swing.active), int(S.fighters[0].x), S.horde.wave]
		for k in KEYS:
			row.append(int(ChaseT.s.get(k, 0)))
		_last = now
		ChaseT.s = {}
		if _n > 0:
			_rows.append(",".join(row.map(func(v): return str(v))))
		_n += 1
		if _n >= _frames or SimCore.ended(S):
			var f := FileAccess.open(_out, FileAccess.WRITE)
			f.store_string("frame,tick,process_us,wall_us,swing,x,wave," + ",".join(KEYS) + "\n" + "\n".join(_rows) + "\n")
			f.close()
			print("chase_frame: %d frames, match tick %d, wave %d, swings %d, unpaused %d times" % [_rows.size(), S.tick, S.horde.wave, S.swing.n if S.swing != null else 0, _held])
			get_tree().quit()
