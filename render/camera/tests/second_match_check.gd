extends SceneTree
## Does a match draw the same when another was played before it? Orb plays match after match without closing the game, and the game keeps one SplitRig for all of them; what
## SplitRig.reset doesn't clear is carried on (29 December: a shot cut off in the middle left its tilt).
## The real game, headless. A match is played until a shot, a slide or a throw is running and stopped there; the next is started the way a player does. Beside the game's camera, from
## that moment on, a NEW one with the same settings gets the same ticks and events: both must draw the same, to the last digit.
##   bash tools/godot-run.sh --headless --fixed-fps 60 --path . --script res://render/camera/tests/second_match_check.gd [-- --cases=first,pile-restart,...] [--ticks=900]
## Ends with `second_match_check: N rows, M FAILED`; exit 1 when one failed.

const DT: float = 1.0 / 60.0
const VW: float = 1280.0
const VH: float = 720.0
const TILT: float = 3.0       # degrees: a shot's tilt counts as running from here on (the landscape shot's and the short transformation's are 4)
const LOOK_FOR: int = 3600    # ticks at most of each match before, until it shows what it's to be stopped in
const EASED: int = 30         # ticks: by then a zoom carried on has eased away (from start-up: under 1 px from tick 16 on)
## What the zoom's own ease (_ozs, _ozv) carries into a next match's first pictures, and the fields that only repeat it.
## _pw_cam is pile-wider's note of the frame's cameras before it widened them, so their zoom is that zoom; _above (many-above) says who is over the picture's top, asked anew each tick of the
## picture as drawn, so of that zoom too. With --zoom (SplitRig.clean_zoom on) nothing is excused: every case asks every field and the last digit, as the control does.
const ZOOM: Array = ["_pw_cam", "_above", "_ozs", "_ozv", "_oz", "_cur", "_prev", "_shown", "_outs", "_cl_rect", "_cl_pc", "_cl_sigma", "_od", "_od_before", "_tgt_prev", "_pc_prev", "_pc_tgt"]
const SEEDS: Array = [1471, 1473, 1475, 1477, 1479]   # ... tried in this order
const PAD := "res://render/camera/tests/slide_hold_check.gd"

## [name, the first match, stopped in, the way to the next one, the next one]. "-": no match before.
## boot: the process's first match as the game starts it. The game's camera has had a reset already by then, on the sim it was attached with, so it isn't new (seen 29 December: its zoom was carried on).
## first: the control. The game's own camera is made as new just before (_wipe), so its reset is its first: here both must agree, or the check itself is wrong.
const CASES: Array = [
	["boot", "-", "-", "start", "pile"],
	["first", "-", "-", "start", "pile"],
	["pile-restart", "duel of two computers", "tilt", "start", "pile"],
	["pile-new-match", "duel of two computers", "tilt", "new match", "pile"],
	["pile-menu", "duel of two computers", "tilt", "menu", "pile"],
	["duel-rematch", "duel of two computers", "tilt", "rematch", "duel"],   # (a rematch is the match before again, so a duel)
	["pile-slide", "pile", "slide", "start", "pile"],
	["duel-no-entrance", "duel of two computers", "tilt", "start", "duel"],
	["duel-skipped", "duel of two computers", "tilt", "start", "duel with its entrance, skipped at once"],
	["any-shot", "-", "-", "start", "pile"],   # (stands for every shot, throw and transformation no seed has met: _spoil)
]

## The fields a new match keeps on purpose: SETTINGS (main.gd, SplitView and the options set them; nothing in split_rig.gd does) and COUNTS (for the checks, never read by the picture).
## launch_hold, slam_off and launch_hold_eager are settings too, though step() writes them: from the flash options (flash_bundle), whenever those are set, so a match hands nothing on in them.
## Every other field must be as a new camera's after reset(). A new field is either cleared there or named here.
const SETTINGS: Array = [
	"net_launch_ease", "net_seat", "solo_split", "reduced_motion", "pitch_deg", "keep_opponent_in_view", "test_human_slot", "launch_follow", "zoom_pref", "pane_request_fn",
	"lens_floor", "lens_floor_low", "lf_dug", "lf_step", "crater_tip", "near_ground", "height_tilt", "ht_horizon", "ht_cap", "struggle_one_view", "eased_merge",
	"split_ignores_power", "split_line", "feather_mode", "flash_ask", "flash_cut", "flash_note", "pw_drawn", "pile_wider", "flash_reduced", "brawl_read", "panel_mode",
	"panel_flash_off", "reduced_layout_calm", "layout_calm_normal", "partner_inset", "inset_mode", "net_moments", "panel_floor", "launch_governor", "pacing", "turn_cut", "mass",
	"arrival_hold", "anticipation", "intent_feed", "nocut_hold", "angles", "rally_framing", "lean_step", "swing_view", "swing_poc_still", "swing_still", "playback",
	"world_turning", "peak_launch", "landscape", "keep_human", "keep_human_v", "merged_lead", "blow_push", "flat_mode", "flight_reveal", "follow_through", "lead_ahead",
	"split_share", "throw_open", "readable", "close_brawl", "launch_director", "depth_dolly", "dolly_near_cap", "slam_door_holds", "merge_zoom_limit", "flash_bundle",
	"flash_bundle_reduced_only", "many_framing", "split_lookahead", "lag_in_pane", "skip_cut", "opening_keep", "merged_out_ordinary", "merge_lookahead", "vkeep",
	"struggle_brink", "struggle_framing", "launch_pans", "travel_budget", "whole_body", "many_above", "finish_room", "throw_wide", "fr_out", "calm_brawl", "slide_hold",
	"sld_lets", "sld_foes", "sld_open", "sld_open_all", "sld_low", "sld_leads", "sld_soon", "sld_snap", "sld_drawn", "sld_paced", "launch_room", "launch_room_ticks",
	"launch_room_sides", "launch_room_wide", "calm_sweep", "pile_top_speed", "lunge_gentle", "pile_calm", "roof_look", "juggle_look", "jug_lead", "jug_lean_v", "wind_move",
	"reveal_high", "pitch_ease", "focus_ease", "two_lead", "calm_panes", "pane_open_hold", "pane_up", "curve", "curve_one", "calm_two", "target_frame", "reduced_pan_cap",
	"door_ease", "clean_zoom", "launch_hold", "slam_off", "launch_hold_eager",
	"more_horizon", "mh_near", "mh_wide", "mh_own", "strip_waits", "stw_tell", "sld_near_only", "sld_back", "launch_room_top", "lrt_ease", "lrt_tell", "throw_whole", "throw_soon", "join_own", "cut_aim", "door_whole", "slide_stays", "sld_two"
]
const COUNTS: Array = [
	"bounce_pushes", "lf_none", "rush_cuts", "lunge_holds", "lunge_recues", "cut_asked", "cut_refused", "cut_unasked", "scroll_gov_ticks", "scroll_caps", "dips",
	"double_panels", "brawl_focus_ticks", "last_stand_shots", "intro_cuts", "panels", "layout_calm_holds", "panels_dropped", "panel_log", "inset_cuts", "inset_log", "turn_cuts",
	"carries", "whips", "arrivals", "ant_starts", "angle_shots", "sells", "rally_links", "rally_turns", "peak_shots", "scape_shots", "keep_human_ticks", "keep_human_v_ticks",
	"nocut_holds", "blows", "cut_ins", "reveal_shots", "overshoots", "lag_whips", "lag_cuts", "dolly_near_caps", "stage_moves", "slam_door_held", "lag_pane_holds",
	"opening_keeps", "split_look_ticks", "brink_ticks", "launch_holds", "launch_hold_cuts", "tw_keeps", "pan_cap_ticks", "pan_cap_gave", "travel_limited", "travel_cuts",
	"anchor_eases",
	"stw_said", "lrt_jumps"   # (written only while a check has stw_tell or lrt_tell on)
]

var main: Node
var pad_script = null
var pad: Dictionary = {}
var ticks: int = 900
var strict: bool = false
var rows: int = 0
var fails: int = 0
var twin: SplitRig = null
var answers: Array = []       # what the flash register told the game's camera this tick: the new one is told the same (a second question would count as a second cut)
var strays: int = 0           # ... and how often the new one asked something else
var got: Dictionary = {}
var first_print := HashingContext.new()
var ask_: Array = [Callable(), Callable(), Callable()]


func _initialize() -> void:
	_go.call_deferred()


func _ok(c: bool, what: String) -> void:
	rows += 1
	fails += int(not c)
	print("%s %s" % ["ok  " if c else "FAIL", what])


func _go() -> void:
	var only: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cases="):
			only = Array(a.substr(8).split(",", false))
		elif a == "--zoom":
			strict = true
		elif a.begins_with("--ticks="):
			ticks = int(a.substr(8))
	pad_script = load(PAD)
	UiHud.notice_auto = false
	var vpn := SubViewport.new()
	vpn.size = Vector2i(int(VW), int(VH))
	vpn.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vpn)
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	vpn.add_child(main)
	await process_frame
	var sv := SplitView.new()
	main.split_view = sv
	main.add_child(sv)
	main._sync_split_options()
	sv.attach(main)
	main.started = true
	if strict:
		main.split_rig.set("clean_zoom", true)
		print("clean_zoom: %s" % str(main.split_rig.get("clean_zoom")))
	main.split_rig.slide_hold = true   # (so that a match can be stopped in a slide)
	_listen()
	main.host.drained.connect(_tick)   # (after main's own: the game's camera has read the tick)
	for c in CASES:
		if c[0] in ["boot", "first"] or only.is_empty() or only.has(c[0]):   # (these two always: the process's own first match, and the control)
			_case(c)
	print("second_match_check: %d rows, %d FAILED" % [rows, fails])
	quit(1 if fails > 0 or rows == 0 else 0)


## What the game's camera asks the flash register, written down with the answer.
func _listen() -> void:
	var r: SplitRig = main.split_rig
	ask_ = [r.flash_ask, r.flash_cut, r.flash_note]
	r.flash_ask = func(source, area, step = -1.0):
		var v = ask_[0].call(source, area, step)
		answers.append(["ask", source, v])
		return v
	r.flash_cut = func(why, area, step = -1.0):
		var v = ask_[1].call(why, area, step)
		answers.append(["cut", why, v])
		return v


func _told(kind: String, what: String):
	if not answers.is_empty() and answers[0][0] == kind and answers[0][1] == what:
		return answers.pop_front()[2]
	strays += 1
	return true if kind == "ask" else {"form": "cut", "wait": 0}


func _setup(kind: String) -> Dictionary:
	DirInterrupt.data().target.enabled = true
	DirFinish.force = 1
	DirFinish.cfg().line.slide.enabled = true
	DirFinish.cfg().line.slide.set = "near"
	var pile: bool = kind == "pile"
	var su: Dictionary = {"horde": pile, "intro": main.host.intro_record(1470) if kind.contains("entrance") else false, "planet": 7, "touch": 3, "planetGen": 3, "planetSize": "big"}
	if pile:
		su.merge({"aiLevel": "medium", "v2": [true, true], "assists": [[], []]})
	WorldStarts.data()["enabled"] = true
	var st: Dictionary = WorldStarts.baked(su)
	if pile and not st.is_empty():
		su["arena"] = st.arena
	return su


func _ai(kind: String) -> Dictionary:
	return {"p1": kind.contains("computers"), "p2": true}


## Player one's press: slide_hold_check's scripted player in a Pile-On, who never falls; in a duel a tap at the start (that skips the entrance) and then nothing.
func _press(S: SimState, t: int, kind: String):
	if kind.contains("computers"):
		return null
	if kind != "pile":
		var i := SimIntent.new()
		i.light = t < 60 and t % 4 < 2
		return i
	var inp: SimIntent = pad_script._pad(S, 0, pad, t)
	S.fighters[0].hp = S.fighters[0].maxhp
	S.fighters[0].ki = maxf(S.fighters[0].ki, 60.0)
	return inp


func _new_pad() -> void:
	pad = {"n": 0, "want": 0, "hold": 0, "stick": Vector2.ZERO, "habit": "toward", "last": 0}


func _load() -> void:
	var g: int = 0
	while (main.host.loading() or not main._build_queue.is_empty()) and g < 100000:
		main.frame(DT)
		g += 1


## One tick of the real game.
func _play(kind: String) -> bool:
	var was: int = main.host.ticks
	main.host.film_in = [_press(main.host.S, was, kind), null]
	for g in range(4000):
		main.frame(DT)
		if main.host.ticks != was:
			return true
	return false


func _runs(what: String) -> bool:
	var r: SplitRig = main.split_rig
	match what:
		"landscape":
			return r._scape_t >= 0.0 and r._shot_pitch <= -TILT
		"tilt":   # (whatever shot it is: an angle, a landscape, a transformation, a finish)
			return absf(r._shot_pitch) >= TILT
		"slide":
			return r._sld_by.length() > 75.0
	return false


func _case(c: Array) -> void:
	var name_: String = c[0]
	var kind: String = c[4]
	twin = null
	if c[1] != "-":
		var at: int = -1
		var before: int = 0
		for sd in SEEDS:   # (each from a camera as new, so a case doesn't hang on the ones before it)
			before = sd
			_new_pad()
			_wipe()
			main.start_match(sd, _ai(c[1]), _setup(c[1]))
			_load()
			for t in range(LOOK_FOR):
				if not _play(c[1]):
					break
				if _runs(c[2]):
					at = main.host.ticks
					break
			if at > 0:
				break
		_ok(at > 0, "%s: the match before (%s, seed %d) was stopped in a %s: tick %d, the shot's tilt %.2f degrees, the slide's way %.1f bh, throw %d" % [name_, c[1], before, c[2], at, main.split_rig._shot_pitch, main.split_rig._sld_by.length() / 75.0, main.split_rig._to_n])
		if at < 0:
			return
		var q: SplitRig = main.split_rig
		print("  %s: the shot it was stopped in: %s" % [name_, "transformation " + q._tf_phase if q._tf_phase != "" else "angle" if q._ang_t >= 0.0 else "landscape" if q._scape_t >= 0.0 else "own picture, " + q.solo_kind if q.solo_kind != "" else "none of these"])
	_new_pad()
	if name_ == "first":
		_wipe()
	var plain: bool = c[3] == "start"
	match c[3]:
		"start":
			main.start_match(1470, _ai(kind), _setup(kind))
		"new match":   # (the pause card's)
			main._horde = true
			main._mode_picked = true
			main._size_picked = "big"
			main._on_new_match()
		"menu":
			main._menu_seed = 1470
			main._on_menu_started({"players": 1, "mode": "horde", "p1": "kb", "planet_size": "big", "intros": true})
		"rematch":
			main._on_menu_started({"players": 1, "mode": "horde", "p1": "kb", "planet_size": "big", "intros": true, "same_start": true})
	_load()
	var S: SimState = main.host.S
	var horde: bool = S.hordeOn
	print("  %s: next match by %s: seed %d, planet %s, %.0f units round, Pile-On %s; the camera begins with a shot's tilt of %.2f degrees" % [name_, c[3], main.host.seed, str(main.host.setup_used.get("planet", "?")), SimConst.W, str(horde), main.split_rig._shot_pitch])
	_ok(main.host.ticks == 0, "%s: the next match has only begun (tick %d)" % [name_, main.host.ticks])
	if name_ == "any-shot":
		_spoil()
	_make_twin()
	var left: Array = _left()
	var zoom: Array = left.filter(func(l): return ZOOM.has(l[0]))
	if name_ != "first" and not strict:   # (the zoom's ease is carried on into the first pictures, known since 29 December and its own patch; the control has none)
		left = left.filter(func(l): return not ZOOM.has(l[0]))
		if not zoom.is_empty():
			print("  %s: the zoom's ease is carried on: %.4f a tick at a zoom of %.4f, in a new camera %.4f" % [name_, main.split_rig._ozv[0], main.split_rig._ozs[0], twin._ozs[0]])
	for l in left:
		print("  LEFT %s: %s: %s, in a new camera %s" % [name_, l[0], l[1], l[2]])
	_ok(left.is_empty(), "%s: after the reset every field not on the list is as a new camera's: %d of %d aren't" % [name_, left.size(), _fields().size()])
	got = {"n": 0, "off": 0, "from": -1, "px": 0.0, "deg": 0.0, "digit": 0, "cuts": 0, "intro": 0, "at": {}, "seen": -1, "late": 0.0}
	strays = 0
	var hashing: bool = name_ == "boot"
	if hashing:
		first_print.start(HashingContext.HASH_MD5)
	for t in range(ticks):
		if not _play(kind):
			break
		got.intro += int(main.split_rig.intro_active)
		if hashing:
			var f: SplitFrame = main.split_rig.current()
			first_print.update(var_to_bytes([f.cam_x, f.cam_y, f.cam_z, f.pitch, f.tip, f.sep, f.theta, f.share, f.mode]))
	if hashing:
		print("FIRST MATCH of this process, %d ticks, the picture's print: %s" % [got.n, first_print.finish().hex_encode()])
	if name_ == "first" or strict:
		_ok(got.n == ticks and got.off == 0, name_ + ": the next match draws as from a new camera on every tick, to the last digit: other on %d of %d; at most %.3f px at the corners, %.3f degrees of tilt" % [got.off, got.n, got.px, got.deg])
	else:
		_ok(got.n == ticks and got.deg <= 0.001 and got.late <= 0.1, "%s: the next match draws as from a new camera: at most %.3f degrees of tilt apart on every tick (at most 0.001), and from tick %d on at most %.3f px at the corners (at most 0.1; before it, while the zoom eases in, %.1f)" % [name_, got.deg, EASED, got.late, got.px])
	print("  %s: px apart at the corners by tick: %s; the last tick over 1 px: %d" % [name_, str(got.at), got.seen])
	if strays > 0:
		print("  %s: the new camera asked the flash register %d times what the game's didn't" % [name_, strays])
	if kind.contains("entrance"):
		_ok(got.intro > 0 and got.intro < 60, "%s: the entrance was there and was skipped: %d ticks of it" % [name_, got.intro])
	if plain:
		_ok(_same_match(kind), "%s: the match itself is the one played without the game: state %s" % [name_, str(SimHash.stateHash(S).gameplay)])
	twin = null


## The same match by itself, no game around it.
func _same_match(kind: String) -> bool:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 1470, _ai(kind), main.host.setup_used.duplicate(true))
	_new_pad()
	for t in range(main.host.ticks):
		SimCore.step(S, [_press(S, t, kind), null, null, null, null, null])
		S.out.fx.clear()
		S.out.feed.clear()
	return str(SimHash.stateHash(S).gameplay) == str(SimHash.stateHash(main.host.S).gameplay)


## Makes the game's own camera as new, all but its settings: every field as a camera has it that never had a reset. (In place: the game's other parts hold this one.)
func _wipe() -> void:
	twin = null
	var r: SplitRig = main.split_rig
	var clean := SplitRig.new()
	for p in r.get_property_list():
		if int(p.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE and not SETTINGS.has(p.name):
			r.set(p.name, clean.get(p.name))


## Whatever a match may leave behind, at once: every field the reset has to see to is given another value, and the camera is reset as main does it for the next match. What a reset
## doesn't clear stays spoiled and is named by the LEFT lines, whichever shot would have left it.
func _spoil() -> void:
	var r: SplitRig = main.split_rig
	var w: float = r.vw
	var h: float = r.vh
	var kept: Array = []
	var n: int = 0
	for k in _fields():
		if k in ["_ozs", "_ozv"] and not strict:
			continue
		var was = r.get(k)
		r.set(k, _other(was))
		if _same(was, r.get(k), 0):
			kept.append(k)
		else:
			n += 1
	print("  any-shot: %d fields were given another value; these couldn't be: %s" % [n, str(kept)])
	_ok(n >= 500, "any-shot: at least 500 fields were given another value: %d" % n)
	r.reset(main.host.S, w, h)


func _other(v):
	match typeof(v):
		TYPE_BOOL:
			return not v
		TYPE_INT:
			return 1 if v == 0 else 0   # (0 or 1: many are a half's or a player's number, and an index out of its array would stop the tick instead of showing in it)
		TYPE_FLOAT:
			return v + 7.25 if is_finite(v) and absf(v) < 1.0e6 else 7.25
		TYPE_STRING:
			return v + "spoiled"
		TYPE_VECTOR2:
			return v + Vector2(7.25, 7.25)
		TYPE_VECTOR3:
			return v + Vector3(7.25, 7.25, 7.25)
		TYPE_DICTIONARY:
			var d: Dictionary = v.duplicate()
			d["spoiled"] = 1
			return d
		TYPE_ARRAY, TYPE_PACKED_FLOAT64_ARRAY, TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_INT64_ARRAY, TYPE_PACKED_VECTOR2_ARRAY:
			var l = v.duplicate()
			if l.is_empty() and typeof(v) == TYPE_ARRAY and not v.is_typed():
				l.append(7.25)
			for i in range(l.size()):
				l[i] = _other(l[i])
			return l
	return v


func _make_twin() -> void:
	var r: SplitRig = main.split_rig
	twin = SplitRig.new()
	_hand_settings(r, twin)
	twin.reset(main.host.S, r.vw, r.vh)
	answers.clear()


func _hand_settings(r: SplitRig, to: SplitRig) -> void:
	for k in SETTINGS:
		if k not in ["flash_ask", "flash_cut", "flash_note"]:
			to.set(k, r.get(k))
	to.flash_ask = func(source, _area, _step = -1.0): return _told("ask", source)
	to.flash_cut = func(why, _area, _step = -1.0): return _told("cut", why)
	to.flash_note = Callable()


func _tick(events: Array, _lines: Array) -> void:
	if twin == null:
		answers.clear()
		return
	var r: SplitRig = main.split_rig
	_hand_settings(r, twin)
	twin.step(main.host.S, r.vw, r.vh, events)
	answers.clear()
	var a: SplitFrame = r.current()
	var b: SplitFrame = twin.current()
	got.n += 1
	if _same(a, b, 0):
		return
	got.off += 1
	if got.from < 0:
		got.from = main.host.ticks
	var now: float = 0.0
	for i in range(2):
		if a.shows(i) != b.shows(i):
			now = VW   # (one has a half the other hasn't)
		elif a.shows(i):
			got.deg = maxf(got.deg, absf(a.pitch_of(i) - b.pitch_of(i)))
			for x in [-0.5, 0.5]:
				for y in [-0.7, 0.3]:
					var at := Vector2(x * VW, y * VH) / float(a.cam_z[i])
					var to: Vector2 = (at + Vector2(SimWrap.sdx(b.cam_x[i], a.cam_x[i]), float(b.cam_y[i]) - float(a.cam_y[i]))) * float(b.cam_z[i])
					now = maxf(now, to.distance_to(Vector2(x * VW, y * VH)))
	got.px = maxf(got.px, now)
	if got.n in [1, 10, 20, 30, 45, 60, 90, 120, 300]:
		got.at[got.n] = snappedf(now, 0.1)
	if got.n >= EASED:
		got.late = maxf(got.late, now)
	if now > 1.0:
		got.seen = got.n


func _fields() -> Array:
	var out: Array = []
	for p in main.split_rig.get_property_list():
		if int(p.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE and not SETTINGS.has(p.name) and not COUNTS.has(p.name):
			out.append(p.name)
	return out


## The fields that aren't as a new camera's: [name, the game's, the new one's].
func _left() -> Array:
	var out: Array = []
	for k in _fields():
		var a = main.split_rig.get(k)
		var b = twin.get(k)
		if not _same(a, b, 0):
			out.append([k, str(a).left(60), str(b).left(60)])
	return out


## The same value, all the way down; two NANs are the same, two objects when they're one or their fields are.
func _same(a, b, deep: int) -> bool:
	if typeof(a) != typeof(b):
		return false
	match typeof(a):
		TYPE_FLOAT:
			return a == b or is_nan(a) and is_nan(b)
		TYPE_CALLABLE:
			return true
		TYPE_ARRAY, TYPE_PACKED_FLOAT64_ARRAY, TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_INT64_ARRAY, TYPE_PACKED_VECTOR2_ARRAY:
			if a.size() != b.size():
				return false
			for i in range(a.size()):
				if not _same(a[i], b[i], deep + 1):
					return false
			return true
		TYPE_DICTIONARY:
			if a.size() != b.size():
				return false
			for k in a:
				if not b.has(k) or not _same(a[k], b[k], deep + 1):
					return false
			return true
		TYPE_OBJECT:
			if a == null or b == null or a == b:
				return a == b
			if a.get_script() != b.get_script() or deep > 4:
				return a.get_script() == b.get_script()
			for p in a.get_property_list():
				if int(p.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE and not _same(a.get(p.name), b.get(p.name), deep + 1):
					return false
			return true
	return a == b
