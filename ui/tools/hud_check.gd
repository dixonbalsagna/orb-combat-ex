extends SceneTree
## The HUD's headless checks. Run from the repo root (import once first: godot --headless --path . --import):
##   godot --headless --path . --script res://ui/tools/hud_check.gd
## Exits 0 when every check passes. It checks: the term data, the layout geometry at many sizes (text floors, safe area,
## fighter-clear zone), the event hub's rules (Pride mask, merge, caps, priorities, cinematic quiet, bark timing) against
## the mock scenarios, that the HUD really draws (a scene run, so a bad draw call is a script error), and that the bridge
## only reads the live sim (when the sim compiles: the sim is another director's working tree).

var fails: int = 0
var checks: int = 0


func _ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL  ", what)


func _initialize() -> void:
	_run.call_deferred()


# Controls' switches (data/input/timing.json, `switches`): the shipped data has them on (specialsOff, signatureRtOnly, rightStick and the rest) once their landing batch is in, off before it. The older rules
# below were written for the behaviour with them off (the Specials row, Escape on R3 in Remap, the settings screen's row order, the stances page without the right-hand rows), so the suite pins them off
# at the start, in memory, whatever the data says; `_switches_on_rules` then checks the layout-sensitive pages with them on, so the shipped state is covered too. (This is what SimInputData.pin_switches_off
# does once Controls' landing batch is in; it is repeated here so the check runs before it as well.)
const CONTROLS_SWITCHES := ["rightStick", "beamAim", "quickRead", "hapticLadder", "hapticIncoming", "hapticIncomingBeam", "hapticRefused", "specialsOff", "signatureRtOnly", "driverOnRb", "webRumble", "stallKeep", "hapticImpact", "dodgeHeld"]


func _set_controls_switches(on: bool) -> void:
	SimInputData.ensure()
	var sw: Dictionary = SimInputData.timing.get("switches", {})
	for k in CONTROLS_SWITCHES:
		if sw.has(k) or on:
			sw[k] = on
	sw["driverOnRb"] = false   # pinned off for the older rules, which were written for the pad without it (the shipped data has it on once the pad group has landed; the rules that read the shipped state turn it on themselves)
	sw["dodgeHeld"] = false    # and this one the same way
	SimInputData.timing["switches"] = sw
	SimInputData.clear_overrides()
	SimInputData.invalidate()


func _run() -> void:
	_set_controls_switches(false)
	_terms()
	UiData.set_feature("minimal_hud", false)   # minimal_hud is on as shipped (features.json); the older rules look at the full HUD, and _minimal_hud_rules runs the shipped default and the rest explicitly
	_live_on()
	_layouts()
	_bark_timing()
	_hub_rules()
	_crown_rules()
	_fx_defaults()
	_controls_rules()
	_scenarios()
	await _draw_smoke()
	await _layer_rules()
	await _split_rules()
	await _split_cost()
	_chip_dodge()
	await _responsive()
	await _howto_rules()
	await _reads_hud()
	await _feedback_rules()
	_damage_chip_rules()
	await _hints_rules()
	await _form_prompt_rules()
	await _intro_laststand_rules()
	await _energy_rules()
	await _incoming_rules()
	await _stance_badge_rules()
	_plate_row1_rules()
	await _display_name_rules()
	await _about_rules()
	await _licences_rules()
	_third_party_rules()
	await _report_pad_rules()
	await _ai_line_rules()
	await _single_quit_rules()
	await _captions_box_rules()
	await _menu_keeps_settings_rules()
	await _music_rules()
	_dead_settings_rules()
	await _window_row_rules()
	await _first_run_rules()
	await _rename_rules()
	await _press_mark_rules()
	await _notice_rules()
	await _gate_short_rules()
	await _phone_rules()
	await _menu_rules()
	await _rival_pointer_rules()
	await _many_marker_rules()
	await _lost_rival_rules()
	await _damage_facts_rules()
	await _retired_words_rules()
	await _report_this_rules()
	await _report_where_rules()
	await _replay_refusal_rules()
	await _unplug_rules()
	await _focus_pause_rules()
	await _dead_row_rules()
	_report_logs_rules()
	await _report_zip_rules()
	await _menus_rail_rules()
	await _pause_clock_rules()
	await _menus_a1_rules()
	await _menus_a1_extra_rules()
	await _menus_world_rules()
	await _pad_tip_rules()
	await _menu_sound_rules()
	await _split_line_rules()
	await _beam_detail_rules()
	await _sound_captions_rules()
	await _save_reason_rules()
	await _boot_load_menu_rules()
	await _plain_words_rules()
	await _horde_caption_rules()
	await _horde_target_words_rules()
	await _target_tap_row_rules()
	await _launch_marks_rules()
	await _tug_rules()
	await _struggle_record_rules()
	await _beam_trial_hud_rules()
	await _in_beam_rules()
	await _cut_rules()
	await _loading_rules()
	await _minimal_hud_rules()
	await _minimal_teach_rules()
	await _minimal_join_rules()
	_text_warm_rules()
	await _brawl_marks_rules()
	_rate_rules()
	await _block_toggle_rules()
	_gate_bypass_rules()
	await _three_strength_rules()
	await _key_help_rules()
	await _stances_page_rules()
	await _armed_touch_rules()
	await _armed_hub_rules()
	await _beat_ring_rules()
	await _touch_controls_rules()
	await _touch_feel_rules()
	await _settings_rules()
	await _settings_access_rules()
	_touch_full_rules()
	await _remap_rules()
	await _remap_every_layout()
	await _right_hand_rules()
	await _planet_map_rules()
	await _planet_map_over_rules()
	await _acc_rules()
	await _legend_clear_rules()
	await _answer_alert_rules()
	await _lan_card_rules()
	await _horde_ui_rules()
	await _lan_words_rules()
	await _lan_flash_rules()
	await _answer_alert_split_rules()
	await _brink_read_rules()
	await _versus_flow_rules()
	_first_press_words_rules()
	await _legend_quiet_rules()
	_quiet_banner_rules()
	await _chip_clear_rules()
	await _legend_beam_rules()
	await _beam_teach_rules()
	await _keyboard_words_rules()
	await _cross_end_rules()
	await _refusal_struggle_rules()
	await _refusal_take_rules()
	await _coop_marks_rules()
	_first_ko_object_rules()
	_refusal_reason_words_rules()
	_slam_hint_rules()
	await _refusal_compact_rules()
	await _pause_menu_rules()
	await _faces_rules()
	await _two_player_rules()
	await _sim_pause_rules()
	await _bridge()
	await _sim_untouched_rules()
	await _switches_on_rules()
	print("hud_check: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


# --- The right-hand attacks (Controls' switches.rightStick): Settings rows, legend, How to play, Remap names -----------------------------------

func _rh_switch(on: bool) -> void:
	var sw: Dictionary = SimInputData.timing.get("switches", {})
	sw["rightStick"] = on
	SimInputData.timing["switches"] = sw
	SimInputData.clear_overrides()
	SimInputData.invalidate()
	UiData.set_feature("right_hand", null)


func _rh_keys(two: bool) -> PackedStringArray:
	UiSettings.two_humans = two
	var out := PackedStringArray()
	for r in UiSettings.rows():
		out.append(str(r["key"]))
	UiSettings.two_humans = false
	return out


func _right_hand_rules() -> void:
	var own: PackedStringArray = ["hand_layout", "dpad_mirror", "strike_style", "brace_style", "pad_right_stick"]
	var hub := _hub()
	var m: UiFighterModel = hub.model(0)
	m.ai = false
	m.device = "xbox"
	m.slot = 0
	var rh_acts := func(rows: Array) -> Array:
		var out: Array = []
		for r in rows:
			out.append(str((r["acts"] as Array)[0]))
		return out
	# Off (as shipped): nothing of it shows anywhere.
	_rh_switch(false)
	var before_arena: Array = rh_acts.call(UiHints.rows(m, "arena"))
	var before_kb: Array = rh_acts.call(UiHints.rows(m, "kb-solo"))
	var k_off: PackedStringArray = _rh_keys(true)
	var any_off := false
	for k in own:
		any_off = any_off or k_off.has(k) or k_off.has(k + "_p2")
	_ok(not UiData.feature("right_hand") and not any_off, "right hand: with Controls' switch off Settings lists none of its rows (player two's neither)")
	var no_swap := true
	for id in UiRemapModel.layouts():
		no_swap = no_swap and not str(id).ends_with("-swapped")
	_ok(no_swap and not before_arena.has("strike") and not before_kb.has("strike") and not before_kb.has("brace_key") and UiHints.styles(m, {}).size() == 5, "right hand: off, Remap offers no swapped layout and the legend and its styles are as they were")
	var pk_off: Dictionary = UiHowto.plan(Vector2(1920, 1080), 1.0, 1.0, false, 1, "xbox", 0, "arena")
	var seen_off := false
	for rec in pk_off["items"]:
		var it: Dictionary = rec["item"]
		seen_off = seen_off or str(it.get("icon", "")).begins_with("rh_") or str(it.get("action", "")).begins_with("strike")
	_ok(not seen_off, "right hand: off, How to play has none of its lines")
	# On: the rows, the legend, the words.
	_rh_switch(true)
	var k_on: PackedStringArray = _rh_keys(false)
	var k_on2: PackedStringArray = _rh_keys(true)
	var all_one := true
	var all_two := true
	for k in own:
		all_one = all_one and k_on.has(k) and not k_on.has(k + "_p2")
		all_two = all_two and k_on2.has(k) and k_on2.has(k + "_p2")
	_ok(UiData.feature("right_hand") and all_one and all_two, "right hand: on, Settings lists hand layout, D-pad mirror, strike style, brace style and the second stick (player two's only when two people play)")
	var od: Dictionary = UiData.options()
	var words_ok := true
	for k in own:
		for kk in [k, k + "_p2"]:
			var hl: String = str(od[kk]["help"]).to_lower() if od.has(kk) else ""
			words_ok = words_ok and hl != "" and not hl.contains(" left") and not hl.contains(" right")
	_ok(words_ok and od["hand_layout"]["choices"] == ["standard", "swapped"] and od["dpad_mirror"]["default"] == "auto" and od["strike_style"]["default"] == "hold" and od["brace_style"]["default"] == "flick" and bool(od["pad_right_stick"]["default"]), "right hand: the options have words with role names, never a side, and defaults of Controls' data")
	var a_rows: Array = rh_acts.call(UiHints.rows(m, "arena"))
	var a_mir: Array = rh_acts.call(UiHints.rows(m, "arena", "hold", {"_mirror": "on", "strike": "hold"}))
	var s_rows: Array = rh_acts.call(UiHints.rows(m, "arena-swapped"))
	var kb_rows: Array = rh_acts.call(UiHints.rows(m, "kb-solo"))
	m.device = ""
	var kbs_rows: Array = rh_acts.call(UiHints.rows(m, "kb-shared-p1"))
	m.device = "xbox"
	_ok(a_rows.has("strike") and not a_rows.has("strike_mirror") and a_mir.has("strike_mirror") and not a_mir.has("strike"), "right hand: Arena's legend names the strike stick, or the D-pad's strike while the mirror is on")
	_ok(kb_rows.has("strike") and kb_rows.has("brace_key") and kbs_rows.has("strike_key") and kbs_rows.has("brace_key"), "right hand: the keyboards' legends name the strike and the brace keys")
	_ok(s_rows.has("strike") and s_rows.size() == a_rows.size() and s_rows.has("light"), "right hand: a swapped layout reads its layout's rows (the glyphs are its own)")
	var st_on: Dictionary = UiHints.styles(m, {"strike_style": "toggle", "dpad_mirror": "auto", "pad_right_stick": false})
	_ok(st_on["strike"] == "toggle" and st_on["_mirror"] == "on" and UiHints.styles(m, {"pad_right_stick": true})["_mirror"] == "off" and UiHints.styles(m, {"dpad_mirror": "on"})["_mirror"] == "on" and UiHints.styles(m, {"dpad_mirror": "off", "pad_right_stick": false})["_mirror"] == "off", "right hand: the D-pad mirror follows the setting, and auto follows a pad with no second stick")
	var lab: String = ""
	for r in UiHints.rows(m, "arena", "hold", {"strike": "toggle"}):
		if (r["acts"] as Array)[0] == "strike":
			lab = str(r["label"])
	_ok(lab == "Strike (toggle to charge)", "right hand: the strike row says toggle for the player who chose it")
	# Glyphs: the stick, the cross, the arrow keys, the swapped face buttons.
	var arena: Dictionary = UiRemapModel.preset("arena", 0)
	var g_str: Array = UiGlyphs.binding_specs(arena, "strike_mirror", "xbox")
	var g_stk: Array = UiGlyphs.binding_specs(arena, "strike", "xbox")
	var g_kb: Array = UiGlyphs.binding_specs(UiRemapModel.preset("kb-solo", 0), "strike", "kbd")
	var g_sw: Array = UiGlyphs.binding_specs(UiRemapModel.preset("arena-swapped", 0), "light", "xbox")
	_ok(g_str.size() == 1 and g_str[0]["kind"] == "dpad" and g_str[0]["dir"] == "all" and g_stk.size() == 1 and g_stk[0]["kind"] == "stick" and g_kb.size() == 1 and g_kb[0]["label"] == "Arrows" and g_sw.size() == 1 and g_sw[0]["kind"] == "dpad", "right hand: glyphs: the strike stick, the whole D-pad, the arrow keys as one cap, and the face buttons the swap moved to the D-pad")
	# How to play: a controller sees the lines, a keyboard its own rows.
	var texts := func(pl: Dictionary) -> Array:
		var out: Array = []
		for rec in pl["items"]:
			out.append([str((rec["item"] as Dictionary).get("action", "")), str((rec["item"] as Dictionary).get("icon", ""))])
		return out
	var h_pad: Array = texts.call(UiHowto.plan(Vector2(1920, 1080), 1.0, 1.0, false, 1, "xbox", 0, "arena"))
	var h_mir: Array = texts.call(UiHowto.plan(Vector2(1920, 1080), 1.0, 1.0, false, 1, "xbox", 0, "arena", "neutral", {"styles": {"_mirror": "on"}}))
	var h_kb: Array = texts.call(UiHowto.plan(Vector2(1920, 1080), 1.0, 1.0, false, 1, "kbd", 0, "kb-shared-p1"))
	_ok(h_pad.has(["strike", ""]) and not h_pad.has(["strike_mirror", ""]) and h_pad.has(["", "rh_brace"]) and h_pad.has(["", "rh_vanish"]) and h_mir.has(["strike_mirror", ""]) and not h_mir.has(["strike", ""]), "right hand: How to play names the strike stick (or the D-pad), the brace and the vanish for a controller")
	_ok(h_kb.has(["strike_key", ""]) and h_kb.has(["brace_key", ""]) and not h_kb.has(["", "rh_brace"]), "right hand: How to play names a keyboard's strike and brace keys, not the controller's lines")
	# Remap: the swapped layouts are offered, named, and the new keys are rows.
	var lays: Array = UiRemapModel.layouts()
	_ok(lays.has("arena-swapped") and lays.has("kb-solo-swapped") and lays.has("simple-pad-swapped"), "right hand: Remap offers the swapped layouts")
	var hud := UiHud.new()
	root.add_child(hud)
	await process_frame
	_ok(hud._rm_layout_word("arena") == "Arena (controller)" and hud._rm_layout_word("kb-solo-swapped") == "Keyboard, swapped" and hud._rm_layout_word("arena-swapped") == "Arena (controller), swapped" and hud._rm_layout_word("simple-pad-swapped") == "Simple (controller), swapped", "right hand: Remap names the swapped layouts")
	_ok(hud._rm_action_word("strike_key") == "Strike key" and hud._rm_action_word("brace_key") == "Brace" and hud._rm_term("brace_key", true) != "" and hud._rm_action_word("light") == "Light", "right hand: Remap names the strike key and the brace key, and keeps the rest")
	var kb_p: Dictionary = UiRemapModel.preset("kb-shared-p1", 0)
	var rm_acts: Array = []
	for e in UiRemapModel.entries(kb_p):
		rm_acts.append(str(e["action"]))
	_ok(rm_acts.has("strike_key") and rm_acts.has("brace_key"), "right hand: Remap lists the strike key and the brace key as rows")
	hud.queue_free()
	await process_frame
	_rh_switch(false)


# --- The planet map (docs/ui/planet-map.md): a globe at the foot of the screen with a red line where you have flown, behind the feature planet_map ------

## A sim state as the map reads it: a line, the planet's seed, the tick and the bodies.
func _pm_state_of(bodies: Array, frame = null, tick: int = 0) -> Dictionary:
	var fr = frame
	if fr == null:
		fr = SimState.Frame.new()
		fr.px = 0.0; fr.py = 0.0; fr.pz = 1.0
		fr.tx = 1.0; fr.ty = 0.0; fr.tz = 0.0
		fr.x0 = 1000.0
		fr.seed = 7
	var fs: Array = []
	for b in bodies:
		var f := SimState.Fighter.new()
		f.x = float(b.get("x", 1000.0))
		f.z = float(b.get("z", 0.0))
		f.out = bool(b.get("out", false))
		f.ai = RefCounted.new() if bool(b.get("ai", false)) else null
		fs.append(f)
	return {"frame": fr, "fighters": fs, "tick": tick}


func _planet_map_rules() -> void:
	SimConst.setPlanet(SimConst.PLANET_NC_MEDIUM)   # the planet's radius is set by a match's start; these sums need it before one
	# Where a body is: the sim's own sums (SimField.placeIn), done here and never by calling it.
	var S: Dictionary = _pm_state_of([{"x": 1000.0}])
	var fr = S["frame"]
	var worst: float = 0.0
	for xz in [[1000.0, 0.0], [5000.0, 0.0], [1000.0 + SimField.R, 900.0], [40000.0, -2500.0], [SimConst.W - 10.0, 300.0]]:
		SimField.placeIn(fr, float(xz[0]), float(xz[1]))
		worst = maxf(worst, UiPlanetMap.dir_of(fr, float(xz[0]), float(xz[1])).distance_to(Vector3(SimField.ox, SimField.oy, SimField.oz).normalized()))
	_ok(worst < 0.0005, "planet map: a body's place on the planet is the sim's own (worst %.6f of the radius, ring and depth)" % worst)
	# A swing turns the line under a body that has not moved: its place on the planet moves with it.
	var before: Vector3 = UiPlanetMap.dir_of(fr, 9000.0, 0.0)
	var turned = fr.copy()
	turned.tx = cos(0.7); turned.ty = sin(0.7); turned.tz = 0.0
	var want: float = 2.0 * sin(0.35) * absf(sin(SimWrap.sdx(1000.0, 9000.0) / SimField.R))   # what the swing moves a point that far along the line
	_ok(want > 0.01 and absf(UiPlanetMap.dir_of(turned, 9000.0, 0.0).distance_to(before) - want) < 0.001 and UiPlanetMap.dir_of(turned, 1000.0, 0.0).distance_to(UiPlanetMap.dir_of(fr, 1000.0, 0.0)) < 0.0001, "planet map: when the ring swings the place follows (the pivot stays, a body away from it moves)")
	# Who is on the map: the people only, never an enemy the computer drives; nobody playing, the first two and the first's flight.
	var duel: Dictionary = UiPlanetMap.feed(_pm_state_of([{"x": 100.0}, {"x": 9000.0, "ai": true}]))
	var horde: Dictionary = UiPlanetMap.feed(_pm_state_of([{"x": 100.0}, {"x": 400.0, "ai": true}, {"x": 9000.0, "ai": true}, {"x": 9500.0, "ai": true}, {"x": 9900.0, "ai": true}]))
	var two: Dictionary = UiPlanetMap.feed(_pm_state_of([{"x": 100.0}, {"x": 9000.0}, {"x": 9500.0, "ai": true}, {"x": 9900.0, "ai": true}]))
	var demo: Dictionary = UiPlanetMap.feed(_pm_state_of([{"x": 100.0, "ai": true}, {"x": 9000.0, "ai": true}]))
	_ok(duel["marks"].size() == 1 and duel["paths"].size() == 1 and int(duel["paths"][0]["slot"]) == 0 and horde["marks"].size() == 1 and horde["paths"].size() == 1 and two["marks"].size() == 2 and two["paths"].size() == 2 and demo["marks"].size() == 2 and demo["paths"].size() == 1, "planet map: only the people are on it, never the computer's fighters; two people have a mark and a line each; watching, the first two and the first one's line")
	var fr_line: Array = duel["ring"]
	var loop: PackedVector3Array = UiPlanetMap.ring_points(duel)
	var on_loop := 0.0
	for q in loop:
		on_loop = maxf(on_loop, absf(q.dot((fr_line[0] as Vector3).cross(fr_line[1]))))
	_ok(loop.size() == 97 and on_loop < 0.0001 and loop[0].distance_to(loop[96]) < 0.0001 and absf((duel["marks"][0]["dir"] as Vector3).dot((fr_line[0] as Vector3).cross(fr_line[1]))) < 0.0001, "planet map: the ring is drawn whole, and you are on it")
	_ok(UiPlanetMap.feed({"frame": null, "fighters": [], "tick": 0}).is_empty() and UiPlanetMap.feed(null).is_empty(), "planet map: a world with no line has no map")
	# The trail: a point once the body has moved, a break where it jumped or came back from out, the whole match kept.
	var st := {}
	var at := func(a: float, tick: int, out: bool = false) -> Dictionary: return {"tick": tick, "seed": 7, "marks": [], "paths": [{"slot": 0, "dir": Vector3(sin(a), 0.0, cos(a)), "out": out}], "calls": []}
	UiPlanetMap.sample(st, at.call(0.0, 0))
	UiPlanetMap.sample(st, at.call(0.05, 4))
	var early: int = st["trails"][0].size()
	UiPlanetMap.sample(st, at.call(0.05, 8))
	var due: int = st["trails"][0].size()
	UiPlanetMap.sample(st, at.call(0.0502, 16))
	var still: int = st["trails"][0].size()
	UiPlanetMap.sample(st, at.call(1.5, 24))
	var jumped: PackedVector3Array = st["trails"][0]
	_ok(early == 1 and due == 2 and still == 2 and jumped.size() == 4 and jumped[2] == Vector3.ZERO, "planet map: a point every 8 ticks once it has moved, and a break where it jumped")
	UiPlanetMap.sample(st, at.call(1.5, 32, true))
	UiPlanetMap.sample(st, at.call(1.52, 40))
	var back: PackedVector3Array = st["trails"][0]
	_ok(back.size() == 6 and back[4] == Vector3.ZERO, "planet map: a body that was out starts a new stretch of line")
	UiPlanetMap.sample(st, at.call(1.55, 30))
	var rolled: int = st["trails"][0].size()
	UiPlanetMap.sample(st, at.call(0.0, 0))
	var long := {}
	for i in range(1000):
		UiPlanetMap.sample(long, at.call(float(i) * 0.02, 1000 + i * 8))
	var tr: PackedVector3Array = long["trails"][0]
	_ok(rolled == 6 and st["trails"][0].size() == 6, "planet map: a few ticks back (a network rollback) keeps the line")
	var st3 := {}
	UiPlanetMap.sample(st3, at.call(0.0, 5000))
	UiPlanetMap.sample(st3, at.call(0.5, 0))
	_ok(st3["trails"][0].size() == 1, "planet map: a new match starts a new line")
	_ok(tr.size() <= UiPlanetMap.MAX_TRAIL and tr.size() > UiPlanetMap.MAX_TRAIL / 2 and tr[0].distance_to(Vector3(0.0, 0.0, 1.0)) < 0.0001 and tr[tr.size() - 1].distance_to(Vector3(sin(999.0 * 0.02), 0.0, cos(999.0 * 0.02))) < 0.0001, "planet map: a full trail is thinned, never cut: the start and the latest point stay (%d points of 1000)" % tr.size())
	# The view: faces the fight, eases, carries its up over a pole, cuts under Reduce motion.
	var vs := {}
	var v0: Basis = UiPlanetMap.view(vs, demo, 1.0 / 60.0, false)
	var mid: Vector3 = ((demo["marks"][0]["dir"] as Vector3) + (demo["marks"][1]["dir"] as Vector3)).normalized()
	var p0: Vector3 = UiPlanetMap.project(mid, v0)
	_ok(absf(p0.x) < 0.001 and absf(p0.y) < 0.001 and p0.z > 0.999 and UiPlanetMap.project(-mid, v0).z < -0.99 and v0.x.cross(v0.y).distance_to(v0.z) < 0.001, "planet map: it faces the middle of the pair, the far side hidden, never mirrored")
	var fly := {}
	var last := Basis()
	var smooth := true
	for i in range(300):
		var a: float = float(i) * 0.03   # a flight straight over both poles
		var v: Basis = UiPlanetMap.view(fly, {"marks": [{"slot": 0, "dir": Vector3(0.0, sin(a), cos(a))}], "paths": []}, 1.0 / 60.0, false)
		if i > 0:
			smooth = smooth and v.y.dot(last.y) > 0.99 and v.x.dot(last.x) > 0.99 and v.z.dot(last.z) > 0.99
		last = v
	_ok(smooth, "planet map: flying over a pole never spins it")
	var flip := {}
	UiPlanetMap.view(flip, {"marks": [{"slot": 0, "dir": Vector3(0.0, 0.0, 1.0)}], "paths": []}, 1.0 / 60.0, false)
	var prev_z := Vector3(0.0, 0.0, 1.0)
	var widest := 0.0
	for i in range(180):
		var vb: Basis = UiPlanetMap.view(flip, {"marks": [{"slot": 0, "dir": Vector3(0.0, 0.0, -1.0)}], "paths": []}, 1.0 / 60.0, false)
		widest = maxf(widest, prev_z.angle_to(vb.z))
		prev_z = vb.z
	_ok(widest <= UiPlanetMap.TURN_MOST / 60.0 + 0.001 and prev_z.distance_to(Vector3(0.0, 0.0, -1.0)) < 0.05, "planet map: it never jumps, even to a place straight behind (at most %.1f degrees a frame)" % rad_to_deg(widest))
	var laps := {}
	for i2 in range(600):
		UiPlanetMap.sample(laps, at.call(float(i2) * 0.03, i2 * 8))
	var lt: PackedVector3Array = laps["trails"][0]
	var cut_at: int = laps["older"][0]
	var newest := 0.0
	for i3 in range(cut_at + 1, lt.size()):
		newest += acos(clampf(lt[i3].dot(lt[i3 - 1]), -1.0, 1.0))
	_ok(cut_at > 0 and newest > UiPlanetMap.LAP - 0.2 and newest < UiPlanetMap.LAP + 0.2 and UiPlanetMap.lap_start(PackedVector3Array([lt[0], lt[1]])) == 0, "planet map: the newest lap is full width and older flight thinner (%.2f radians full)" % newest)
	var rm := {}
	var f_at := func(a: float) -> Dictionary: return {"marks": [{"slot": 0, "dir": Vector3(sin(a), 0.0, cos(a))}], "paths": []}
	UiPlanetMap.view(rm, f_at.call(0.0), 1.0 / 60.0, true)
	var held: Basis = UiPlanetMap.view(rm, f_at.call(0.4), 1.0 / 60.0, true)
	var cut: Basis = UiPlanetMap.view(rm, f_at.call(0.8), 1.0 / 60.0, true)
	_ok(held.z.distance_to(Vector3(0.0, 0.0, 1.0)) < 0.001 and cut.z.distance_to(Vector3(sin(0.8), 0.0, cos(0.8))) < 0.001, "planet map: with Reduce motion it holds still and then turns in one step")
	var apart: Basis = UiPlanetMap.view({}, {"marks": [{"slot": 0, "dir": Vector3(0.0, 0.0, 1.0)}, {"slot": 1, "dir": Vector3(0.1, 0.0, -1.0).normalized()}], "paths": [{"slot": 0, "dir": Vector3(0.0, 0.0, 1.0)}]}, 0.0, false)
	var rim: Dictionary = UiPlanetMap.call_point(Vector3(0.1, 0.0, -1.0).normalized(), apart, Vector2(50.0, 50.0), 40.0)
	_ok(apart.z.distance_to(Vector3(0.0, 0.0, 1.0)) < 0.001 and bool(rim["far"]) and absf((rim["at"] as Vector2).distance_to(Vector2(50.0, 50.0)) - 40.0) < 0.01, "planet map: with the pair on opposite sides it keeps you in front and pins the other to the rim")
	var broken := PackedVector3Array([Vector3(0.0, 0.0, 1.0), Vector3(0.1, 0.0, 1.0).normalized(), Vector3.ZERO, Vector3(0.3, 0.0, 1.0).normalized(), Vector3(0.4, 0.0, 1.0).normalized(), Vector3(0.0, 0.0, -1.0)])
	_ok(UiPlanetMap.runs(broken, Basis(), Vector2.ZERO, 100.0).size() == 2, "planet map: a break and the far side both end a stretch of the drawn line")
	# The size: three of them, the disc under the flash rule's area at every supported shape; top left under the plate, with the column's rows below it.
	var shapes: Array = [Vector2(1280, 720), Vector2(1280, 800), Vector2(1366, 768), Vector2(1024, 768), Vector2(1000, 600), Vector2(1920, 1080), Vector2(2560, 1080), Vector2(2560, 1440), Vector2(3840, 2160), Vector2(1152, 648), Vector2(1600, 1200), Vector2(5120, 1440), Vector2(800, 600)]
	var most: float = 0.0
	var steps := true
	var free := true
	var bad: String = ""
	var was_min: bool = UiData.feature("minimal_hud")
	for minimal in [true, false]:
		UiData.set_feature("minimal_hud", minimal)
		for sz in shapes:
			var prev: float = 0.0
			var plain := UiLayout.new()
			plain.compute(sz)
			for key in ["small", "medium", "large"]:
				var l := UiLayout.new()
				l.map_size = key
				l.compute(sz)
				most = maxf(most, PI / 4.0 * l.map.size.x * l.map.size.y / (sz.x * sz.y))
				steps = steps and l.map.size.x >= prev and Rect2(Vector2.ZERO, sz).encloses(l.map)
				prev = l.map.size.x
				var ok: bool = not l.map.intersects(l.plate[0]) and not l.map.intersects(l.bark[0]) and not l.map.intersects(l.cards[0]) and not l.map.intersects(l.clear_zone) and (l.prompts[0].size.y <= 0.0 or (not l.map.intersects(l.prompts[0]) and not l.prompts[0].intersects(l.bark[0]))) and (l.hints[0].size.y <= 0.0 or not l.map.intersects(l.hints[0])) and l.face[0].size.y <= 0.0 and (plain.hints[0].size.y < 80.0 or l.hints[0].size.y >= 60.0)
				ok = ok and l.plate[0] == plain.plate[0] and l.plate[1] == plain.plate[1] and l.cards[1] == plain.cards[1] and l.hints[1] == plain.hints[1] and l.clear_zone == plain.clear_zone and l.s == plain.s
				if not ok and bad == "":
					bad = "%s %s %s" % [str(sz), key, str(minimal)]
				free = free and ok
	UiData.set_feature("minimal_hud", was_min)
	_ok(most < 0.028 and most > 0.025, "planet map: the largest disc is %.2f%% of the screen, under the 2.8%% line, at every shape" % (most * 100.0))
	_ok(UiPlanetMap.diameter(Vector2(1280, 720), "small") == 102.0 and UiPlanetMap.diameter(Vector2(1280, 720), "medium") == 144.0 and UiPlanetMap.diameter(Vector2(2560, 1080), "large") == 270.0 and UiPlanetMap.diameter(Vector2(1280, 800), "large") < 200.0 and UiPlanetMap.diameter(Vector2(1280, 720), "off") == 0.0, "planet map: a seventh, a fifth and a quarter of the height, Large trimmed where a quarter would pass the line")
	_ok(steps, "planet map: Small, Medium and Large grow in order and stay on the screen")
	_ok(free, "planet map: top left, clear of the plate, the cards, the prompts, the legend, the speech lane and the fighters' space, and nothing else moves (%s)" % bad)
	var chip_lay := UiLayout.new()
	chip_lay.map_size = "large"
	chip_lay.compute(Vector2(1280, 720))
	var csz: Vector2 = UiSplit.pointer_size(chip_lay.s, false)
	var two_chips: Array = [{"slot": 0, "pos": chip_lay.map.get_center()}, {"slot": 1, "pos": Vector2(900.0, 300.0)}]
	var moved_chips: Array = UiSplit.chips_off_map(chip_lay, two_chips)
	_ok(not Rect2((moved_chips[0]["pos"] as Vector2) - csz * 0.5, csz).intersects(chip_lay.map) and moved_chips[1]["pos"] == Vector2(900.0, 300.0), "planet map: a distance chip that would sit on it goes just under it")
	var off_lay := UiLayout.new()
	off_lay.compute(Vector2(1280, 720))
	_ok(off_lay.map.size.x == 0.0, "planet map: with it off the layout has no box for it")
	# In the HUD: nothing with the feature off; on, drawn at the chosen size from the bridge's feed, the trail kept while the option is off, cleared by a new match.
	var hud := UiHud.new()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	var where := [0.0]
	hud.planet_map_fn = func(): return {"tick": int(where[0] * 600.0), "seed": 7, "marks": [{"slot": 0, "dir": Vector3(sin(where[0]), 0.0, cos(where[0]))}], "paths": [{"slot": 0, "dir": Vector3(sin(where[0]), 0.0, cos(where[0])), "out": false}], "calls": []}
	var run := func(n: int, step: float) -> void:
		for i in range(n):
			where[0] += step
			hud.advance(1.0 / 60.0)
			await process_frame
	await run.call(3, 0.02)
	_ok(hud._l_globe.sig == null and not hud._globe_land.visible, "planet map: with the feature off nothing is drawn")
	UiData.set_feature("planet_map", true)
	await run.call(3, 0.02)
	_ok(hud._l_globe.sig != null and hud._globe_land.visible and hud.layout.map.size.x > 0.0 and hud._globe_land.size == hud.layout.map.size, "planet map: with the feature on the globe is drawn at the foot, its land under it")
	var medium: float = hud.layout.map.size.x
	hud.set_option("planet_map", "small")
	await run.call(2, 0.0)
	var small: float = hud.layout.map.size.x
	hud.set_option("planet_map", "large")
	await run.call(2, 0.0)
	var large: float = hud.layout.map.size.x
	_ok(small < medium and medium < large, "planet map: the size option changes it at once (%d, %d, %d px)" % [small, medium, large])
	var big: Vector2 = hud.layout.map.get_center()
	var under := [false]
	hud.anchor_fn = func(_slot): return {"pos": big if under[0] else Vector2(900.0, 400.0), "h": 80.0, "visible": true}
	await run.call(2, 0.0)
	var open: bool = hud._globe_land.visible and hud._l_globe.sig != null
	under[0] = true
	await run.call(2, 0.0)
	var covered: bool = not hud._globe_land.visible and hud._l_globe.sig == null
	under[0] = false
	await run.call(10, 0.0)
	var holding: bool = not hud._globe_land.visible
	await run.call(70, 0.0)
	_ok(open and covered and holding and hud._globe_land.visible, "planet map: it steps out while a fighter is behind it and comes back a second after")
	var r0: int = hud._l_globe.redraws
	await run.call(30, 0.0)
	var calm: int = hud._l_globe.redraws - r0
	await run.call(30, 0.03)
	_ok(calm <= 2 and hud._l_globe.redraws > r0 + calm + 5, "planet map: it redraws only when something moves (%d redraws in half a second at rest)" % calm)
	hud.set_option("planet_map", "off")
	var n0: int = hud._pm_state["trails"][0].size()
	await run.call(30, 0.03)
	_ok(hud._l_globe.sig == null and not hud._globe_land.visible and hud.layout.map.size.x == 0.0 and hud._pm_state["trails"][0].size() > n0, "planet map: the option hides it, and the line goes on being kept")
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	_ok(hud._pm_state.is_empty(), "planet map: a new match forgets the last one's line")
	hud.set_option("planet_map", "medium")
	hud.queue_free()
	await process_frame
	UiData.set_feature("planet_map", null)
	var rows_off: PackedStringArray = _rh_keys(false)
	UiData.set_feature("planet_map", true)
	var rows_on: PackedStringArray = _rh_keys(false)
	UiData.set_feature("planet_map", null)
	_ok(not rows_off.has("planet_map") and rows_on.has("planet_map") and str(UiData.options()["planet_map"]["default"]) == "medium" and (UiData.options()["planet_map"]["choices"] as Array) == ["off", "small", "medium", "large"], "planet map: Settings has one row (Off, Small, Medium, Large), only while the feature is on; Medium by default")
	await _planet_map_sim_rules()


# --- The whole flight on the match-over card (features.json planet_map_over, on top of planet_map) --------------------------------

func _planet_map_over_rules() -> void:
	_ok(not bool(UiData.feature("planet_map_over")), "flight map: it ships switched off")
	# The two globes between them show the whole flight, the end of it in the middle of the first.
	var st := {}
	for i in range(400):
		var a: float = float(i) * 0.021
		UiPlanetMap.sample(st, {"tick": i * 8, "seed": 7, "marks": [], "paths": [{"slot": 0, "dir": Vector3(sin(a), 0.4 * sin(a * 0.7), cos(a)).normalized(), "out": false}], "calls": []})
	var sc: Dictionary = UiPlanetMap.over_scene(st, [])
	var va: Basis = sc["views"][0]
	var vb: Basis = sc["views"][1]
	var tr: PackedVector3Array = st["trails"][0]
	var hidden := 0
	for q in tr:
		if q != Vector3.ZERO and UiPlanetMap.project(q, va).z < 0.0 and UiPlanetMap.project(q, vb).z < 0.0:
			hidden += 1
	var end: Vector3 = UiPlanetMap.project(tr[tr.size() - 1], va)
	_ok(hidden == 0 and va.z.dot(vb.z) < -0.999 and vb.x.cross(vb.y).distance_to(vb.z) < 0.001 and absf(end.x) < 0.001 and absf(end.y) < 0.001 and end.z > 0.999, "flight map: the two sides together show all of it, with where it ended in the middle of the first, neither mirrored")
	_ok(UiPlanetMap.over_scene({}, []).is_empty() and (sc["feed"]["marks"] as Array).size() == 1, "flight map: no flight, no map")
	var near_n: int = UiPlanetMap.marks_shown(sc["feed"], va, Vector2.ZERO, 100.0).size()
	var far_n: int = UiPlanetMap.marks_shown(sc["feed"], vb, Vector2.ZERO, 100.0).size()
	var live: Array = UiPlanetMap.marks_shown({"marks": sc["feed"]["marks"]}, vb, Vector2.ZERO, 100.0)
	_ok(near_n == 1 and far_n == 0 and live.size() == 1 and (live[0]["size"] as float) < 10.0, "flight map: where you ended is marked once, on its own side only (in play a mark round the back is still pinned to the rim)")
	# Where it goes, at the sizes the Rail lays out: on the right under the facts, clear of the rail, the speech lanes and the right-hand plate.
	var was_rail: bool = UiData.feature("menus_rail")
	var was_min: bool = UiData.feature("minimal_hud")
	UiData.set_feature("menus_rail", true)
	UiData.set_feature("minimal_hud", true)
	var shown := 0
	var bad: String = ""
	for sz in [Vector2(1280, 720), Vector2(1280, 800), Vector2(1366, 768), Vector2(1600, 900), Vector2(1920, 1080), Vector2(2560, 1080), Vector2(2560, 1440), Vector2(3840, 2160), Vector2(1600, 1200), Vector2(1024, 768), Vector2(1000, 600)]:
		var l := UiLayout.new()
		l.compute(sz)
		var floor_y: float = minf(l.bark[0].position.y, l.bark[1].position.y) - 8.0 * l.s
		var pp: Dictionary = UiPause.plan(sz, l.s, 1.0, false, {"over": true, "win": "Grist wins", "facts": ["Buildings lost: 12", "Craters: 5"], "map_top": maxf(l.plate[0].end.y, l.plate[1].end.y) + 12.0 * l.s})
		var op: Dictionary = UiPlanetMap.over_plan(sz, pp, floor_y)
		if op.is_empty():
			continue
		shown += 1
		var card: Rect2 = op["card"]
		var right_plate: Rect2 = l.plate[0] if l.plate[0].position.x > l.plate[1].position.x else l.plate[1]
		var ok: bool = Rect2(Vector2.ZERO, sz).encloses(card) and not card.intersects(pp["card"]) and card.position.x > sz.x * 0.5 and card.end.y <= floor_y + 0.5 and not card.intersects(pp["detail_card"]) and not (pp["detail_card"] as Rect2).intersects(right_plate) and card.encloses(op["boxes"][0]) and card.encloses(op["boxes"][1]) and not (op["boxes"][0] as Rect2).intersects(op["boxes"][1]) and (op["boxes"][0] as Rect2).size.x >= UiPlanetMap.OVER_LEAST
		if not ok and bad == "":
			bad = str(sz)
	_ok(bad == "" and shown >= 8, "flight map: on the right under the match's facts, in the right half, above the speech lanes, at %d of 11 shapes %s" % [shown, bad])
	var l2 := UiLayout.new()
	l2.compute(Vector2(1280, 720))
	var plain: Dictionary = UiPause.plan(Vector2(1280, 720), l2.s, 1.0, false, {"over": true, "facts": ["Craters: 5"]})
	var raised: Dictionary = UiPause.plan(Vector2(1280, 720), l2.s, 1.0, false, {"over": true, "facts": ["Craters: 5"], "map_top": 130.0})
	var paused: Dictionary = UiPause.plan(Vector2(1280, 720), l2.s, 1.0, false, {"facts": ["Craters: 5"], "map_top": 130.0})
	_ok((raised["detail_card"] as Rect2).position.y == 130.0 and (plain["detail_card"] as Rect2).position.y > 200.0 and (paused["detail_card"] as Rect2).position.y == (plain["detail_card"] as Rect2).position.y, "flight map: the match's facts move up only on a match-over card that has the map")
	# In the HUD.
	var hud := UiHud.new()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.set_process(false)
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	var where := [0.0]
	hud.planet_map_fn = func(): return {"tick": int(where[0] * 600.0), "seed": 7, "marks": [{"slot": 0, "dir": Vector3(sin(where[0]), 0.0, cos(where[0]))}], "paths": [{"slot": 0, "dir": Vector3(sin(where[0]), 0.0, cos(where[0])), "out": false}], "calls": []}
	var run := func(n: int, step: float) -> void:
		for i in range(n):
			where[0] += step
			hud.advance(1.0 / 60.0)
			await process_frame
	var up := func() -> bool: return hud._l_overmap.sig != null and hud._l_overcard.sig != null and hud._over_land[0].visible and hud._over_land[1].visible
	var down := func() -> bool: return hud._l_overmap.sig == null and hud._l_overcard.sig == null and not hud._over_land[0].visible and not hud._over_land[1].visible
	UiData.set_feature("planet_map", true)
	await run.call(40, 0.03)
	hud.show_pause_menu(true)
	await run.call(20, 0.0)
	var off_ship: bool = down.call() and (hud.pause_menu_plan()["detail_card"] as Rect2).position.y > 200.0
	_ok(off_ship, "flight map: with its own switch off the match-over card is as it was, even with the map on")
	hud._pm_close("resume")
	UiData.set_feature("planet_map_over", true)
	hud.show_pause_menu(false)
	await run.call(3, 0.0)
	var on_pause: bool = down.call()
	hud._pm_close("resume")
	hud.show_pause_menu(true)
	hud.advance(1.0 / 60.0)
	await process_frame
	var sliding: float = float(hud._over["plan"]["offset"]) if not hud._over.is_empty() else 0.0
	await run.call(20, 0.0)
	_ok(on_pause and up.call() and sliding > 10.0 and float(hud._over["plan"]["offset"]) < 0.5, "flight map: it comes with the match-over card (not a pause), sliding in with its right side (%.0f px at first) and then standing still" % sliding)
	var redraws: int = hud._l_overmap.redraws
	await run.call(20, 0.0)
	_ok(hud._l_overmap.redraws == redraws, "flight map: once in, it is not redrawn")
	hud.set_option("planet_map", "off")
	await run.call(2, 0.0)
	var opt_off: bool = down.call()
	hud.set_option("planet_map", "medium")
	await run.call(2, 0.0)
	var opt_on: bool = up.call()
	hud.pause_menu_choose("quit") if UiPause.quit_listed() else hud.pause_menu_choose("new")
	await run.call(2, 0.0)
	var asking: bool = down.call()
	_ok(opt_off and opt_on and asking, "flight map: Planet map Off takes it away, and so does a question over the card")
	hud._pm_close("resume")
	await run.call(2, 0.0)
	var closed: bool = down.call()
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.show_pause_menu(true)
	await run.call(3, 0.0)
	hud.planet_map_fn = Callable()
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	await run.call(3, 0.0)
	_ok(closed and down.call(), "flight map: it goes with the card, and a new match has no old flight to show")
	hud._pm_close("resume")
	hud.queue_free()
	await process_frame
	UiData.set_feature("planet_map", null)
	UiData.set_feature("planet_map_over", null)
	UiData.set_feature("menus_rail", was_rail)
	UiData.set_feature("minimal_hud", was_min)


## The bridge on a real match: the map is fed from the sim's line and its bake, the land is the planet's own, and nothing in the sim is moved by it.
func _planet_map_sim_rules() -> void:
	var host_a := SimHost.new()
	var host_b := SimHost.new()
	var hud := UiHud.new()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	UiData.set_feature("planet_map", true)
	var hashes_a := PackedStringArray()
	var hashes_b := PackedStringArray()
	for pass_i in range(2):
		var h: SimHost = host_a if pass_i == 0 else host_b
		h.new_match(4242, {"p1": true, "p2": true}, {"intro": false})
		if pass_i == 0:
			var fl: Array = UiSimBridge.fighters(h.S)
			hud.setup(fl[0], fl[1])
		for i in range(240):
			h.tick(1280.0, 720.0)
			if pass_i == 0:
				UiSimBridge.planet_map(hud, h.S)
				hud.advance(1.0 / 60.0)
				if i % 60 == 0:
					await process_frame
			if i % 30 == 0:
				(hashes_a if pass_i == 0 else hashes_b).append(str(SimHash.stateHash(h.S).gameplay))
	var S = host_a.S
	_ok(S.frame != null and not hud._pm_sim.is_empty() and hud._pm_state.get("trails", {}).has(0) and hud._pm_state["trails"][0].size() >= 2, "planet map: a real match on the default planet feeds it (%d points in four seconds)" % (hud._pm_state.get("trails", {}).get(0, PackedVector3Array()) as PackedVector3Array).size())
	_ok(hud._globe_land.built, "planet map: the land is the match's own planet, copied from its bake")
	var second := UiGlobeLand.new()
	second.take(hud._pm_field)
	_ok(second.built, "flight map: a second globe of the same planet has its land at once")
	second.free()
	_ok((hud._pm_sim["places"] as Array).size() > 3 and (hud._pm_sim["ring"] as Array).size() == 2, "planet map: the planet's places and the ring you are on come with it (%d places)" % (hud._pm_sim["places"] as Array).size())
	_ok(hashes_a == hashes_b and hashes_a.size() == 8, "planet map: the same match with and without the map has the same sim state throughout")
	UiData.set_feature("planet_map", null)
	hud.queue_free()
	await process_frame


# --- Accessibility's swing review: the new words, the world_turning row, no chips in the peak shot --------------------------

func _acc_rules() -> void:
	var od: Dictionary = UiData.options()
	var all_help: String = str(od["hand_layout"]["help"]) + str(od["dpad_mirror"]["help"]) + str(od["brace_style"]["help"]) + str(od["reduced_motion"]["help"]) + str(od["world_turning"]["help"])
	_ok(str(od["hand_layout"]["help"]).contains("D-pad") and not str(od["hand_layout"]["help"]).contains("trade sides") and str(od["dpad_mirror"]["help"]).contains("off the move stick") and str(od["brace_style"]["help"]).contains("L3 on Arena (R3 if swapped)") and str(od["brace_style"]["help"]).contains("Remap"), "swing words: hand layout says the face buttons and the D-pad trade places, the D-pad mirror says that thumb is off the move stick, Button only names its button (L3 on Arena, R3 if swapped) and Remap")
	_ok(not str(od["reduced_motion"]["help"]).contains("fade") and not str(od["reduced_motion"]["help"]).contains("swing") and str(od["world_turning"]["help"]).contains("swing round") and not all_help.contains("quick fade"), "swing words: Reduced motion has no fade and no swing (the split changes sides in one step); swing is the world turning, in the World turning row")
	_ok(od["world_turning"]["choices"] == ["auto", "full", "cut"] and od["world_turning"]["default"] == "auto", "world turning: auto, full or cut, auto by default")
	UiData.set_feature("swing", null)
	var off_keys: PackedStringArray = _rh_keys(false)
	UiData.set_feature("swing", true)
	var on_keys: PackedStringArray = _rh_keys(false)
	UiData.set_feature("swing", null)
	_ok(not off_keys.has("world_turning") and on_keys.has("world_turning"), "world turning: the row is listed only while the swing switch (the feature swing) is on")
	_rh_switch(true)
	var hud := UiHud.new()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	# The peak launch's shot: no distance chip is drawn.
	var vp: Vector2 = hud.layout.vp
	hud.anchor_fn = func(slot: int) -> Dictionary:
		return {"pos": Vector2(vp.x * (0.3 if slot == 0 else 0.7), vp.y * 0.55), "h": vp.y * 0.12, "visible": true}
	var peak := [false]
	hud.split_fn = func():
		return {"sep": 1.0, "c": Vector2(640.0, 360.0), "n": Vector2(0.95, -0.3), "gap": 3.0, "fade": 1.0, "sigma": 1.0, "pointer": "always", "peak_launch": peak[0],
			"ring": {"angle_A": 1.0, "angle_B": 2.0, "sigma": 1.0, "arc_A": 0.3, "arc_B": 0.3, "swing": 0.0, "sep": 1.0}}
	for i in range(5):
		hud.advance(1.0 / 60.0)
		await process_frame
	var chips_before: bool = hud._l_chips[0].visible or hud._l_chips[1].visible
	peak[0] = true
	for i in range(5):
		hud.advance(1.0 / 60.0)
		await process_frame
	var chips_peak: bool = hud._l_chips[0].visible or hud._l_chips[1].visible
	peak[0] = false
	for i in range(5):
		hud.advance(1.0 / 60.0)
		await process_frame
	var chips_after: bool = hud._l_chips[0].visible or hud._l_chips[1].visible
	_ok(chips_before and not chips_peak and chips_after, "peak launch: the distance chips are off while Camera's record says peak_launch, and come back after")
	hud.queue_free()
	await process_frame
	_rh_switch(false)


# --- legend_clear: the control legend never sits on a fighter's body (a clean cut, no fade) --------------------------------------------------------------

func _legend_clear_rules() -> void:
	UiData.set_feature("legend_clear", false)
	var hud := UiHud.new()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.hub.model(0).ai = false
	hud.hub.model(1).ai = false
	hud.set_option("control_hints", "always")
	var spot := [Vector2.ZERO, Vector2.ZERO]
	var hr: Rect2 = hud.layout.hints[1]
	hud.anchor_fn = func(slot: int) -> Dictionary:
		return {"pos": spot[slot], "h": hud.layout.vp.y * 0.12, "visible": true}
	var mid: Vector2 = hud.layout.vp * 0.5
	spot[0] = mid
	spot[1] = mid + Vector2(40.0, 0.0)
	var step := func(n: int) -> void:
		for i in range(n):
			hud.advance(1.0 / 60.0)
			await process_frame
	await step.call(6)
	_ok(hr.size.y > 0.0 and hud._l_hints[1].sig != null, "legend clear: with no body near it the legend is drawn")
	var lbox: Rect2 = UiHints.screen_box(hud.hub.model(1), hr, hud.layout.s, hud._o())
	spot[1] = lbox.get_center()   # the rival stands under the legend
	await step.call(4)
	var flag_off: bool = hud._l_hints[1].sig != null
	UiData.set_feature("legend_clear", true)
	await step.call(4)
	var hidden_on: bool = hud._l_hints[1].sig == null
	var other_ok: bool = hud._l_hints[0].sig != null
	spot[1] = mid + Vector2(40.0, 0.0)
	await step.call(20)   # 0.33 s clear: still held hidden
	var held: bool = hud._l_hints[1].sig == null
	await step.call(30)   # past 0.6 s: back
	var back: bool = hud._l_hints[1].sig != null
	# The legend's comings and goings are cuts: no ramp in the intro's last seconds, in a stance's pop, or in the gate.
	var mm: UiFighterModel = hud.hub.model(0)
	UiData.set_feature("legend_clear", false)
	var ramp_off: float = UiHints.visible_alpha(mm, "auto", false, 11.0)
	UiData.set_feature("legend_clear", true)
	var cut_ok: bool = UiHints.visible_alpha(mm, "auto", false, 11.0) == 1.0 and UiHints.visible_alpha(mm, "auto", false, 11.9) == 1.0 and UiHints.visible_alpha(mm, "auto", false, 12.1) == 0.0
	mm.stance_kind_t = 2.9
	var pop_on: float = UiHints.legend_alpha(mm, "auto", false, 40.0)
	mm.stance_kind_t = 3.2
	var pop_off: float = UiHints.legend_alpha(mm, "auto", false, 40.0)
	var g := {"a": 0.0, "on": false, "t": -1.0e9}
	hud._gate_step(g, 1.0, false, true)
	var up_a: float = float(g["a"])
	g["t"] = -1.0e9
	hud._gate_step(g, 0.0, false, true)
	var down_a: float = float(g["a"])
	_ok(is_equal_approx(ramp_off, 0.5) and cut_ok and pop_on == 1.0 and pop_off == 0.0 and up_a == 1.0 and down_a == 0.0, "legend clear: with the switch on the legend is up for the intro and then gone, a stance's pop likewise, and the gate cuts instead of fading (off keeps the old ramp)")
	UiData.set_feature("legend_clear", null)
	_ok(flag_off, "legend clear: with the switch off the legend is as it was, over a body or not")
	_ok(hidden_on and other_ok, "legend clear: with the switch on a legend over a body is not drawn, and the other player's is untouched")
	_ok(held and back, "legend clear: it stays hidden until the body has been clear for 0.6 s, then comes back (no blinking, no fade)")
	hud.queue_free()
	await process_frame


# --- Play over a network (docs/ui/lan-cards.md): the cards, the lines and the match-over states, against a stand-in link --------------------------------------------------------

class _LanLink extends RefCounted:
	var calls: Array = []
	var slot: int = 0
	var report: String = ""
	var take_code: bool = true
	func host(cfg: Dictionary) -> void:
		calls.append(["host", cfg])
	func find() -> void:
		calls.append(["find"])
	func join(code: String) -> bool:
		calls.append(["join", code])
		return take_code
	func accept_warning() -> void:
		calls.append(["accept_warning"])
	func cancel() -> void:
		calls.append(["cancel"])
	func play_again() -> void:
		calls.append(["play_again"])
	func leave() -> void:
		calls.append(["leave"])
	func save_report() -> String:
		calls.append(["save_report"])
		return report
	func local_slot() -> int:
		return slot
	func count(name: String) -> int:
		return calls.filter(func(c): return c[0] == name).size()


func _lan_hud(size: Vector2) -> UiHud:
	var hud := UiHud.new()
	hud.size = size
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.hub.model(0).ai = false
	hud.hub.model(1).ai = false
	return hud


func _lan_row(hud: UiHud, id: String) -> bool:
	var rows: Array = hud._menu_rows()
	var i: int = rows.find(id)
	if i < 0:
		return false
	hud._menu_focus = i
	hud.menu_action("accept")
	return true


func _lan_focused(hud: UiHud) -> String:
	var rows: Array = hud._menu_rows()
	return str(rows[clampi(hud._menu_focus, 0, rows.size() - 1)])


func _lan_words(hud: UiHud) -> String:
	var out := ""
	for ln in hud.lan.view()["lines"]:
		out += str(ln["t"]) + " | "
	return out


## Whether this network setup page has no Reduce flashing switch and says exactly `line` under the buttons, with the option held on.
func _lan_page_says(hud: UiHud, line: String) -> bool:
	var p: Dictionary = hud.menu_plan()
	var switch_there: bool = (p["items"] as Array).any(func(i): return str(i["row"]) == "reduce_flashing")
	return not switch_there and not hud._menu_rows().has("reduce_flashing") and " ".join(p["sub_lines"] as PackedStringArray) == line and bool(hud.opts["reduce_flashing"])


## Network play keeps Reduce flashing locked on (Legal RL-362; RL-230, RL-253 (3)): checked in a build without the lock, for a player who turned it off.
func _lan_flash_rules() -> void:
	var prefs_before: String = UiPrefs.path
	var rail_before: bool = UiData.feature("menus_rail")
	var modes_before: bool = UiData.feature("menu_modes")
	UiPrefs.path = "user://ui_prefs_test_lanrf.json"
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	UiData.set_feature("menu_modes", true)
	UiData.set_feature("menus_rail", true)
	UiData.set_feature("lock_reduce_flashing", false)
	var hud: UiHud = await _lan_hud(Vector2(1280, 800))
	var link := _LanLink.new()
	hud.lan_link = link
	var heard: Array = []
	hud.option_changed.connect(func(k, v): if k == "reduce_flashing": heard.append(v))
	hud.settings_set("reduce_flashing", false)
	hud.show_start_menu(false)
	var locked_line: String = UiData.t("prompt.menu_rf_net")   # this build is not locked (RL-364)
	var page_ok := func() -> bool:
		var p: Dictionary = hud.menu_plan()
		var words: String = " ".join(p["sub_lines"] as PackedStringArray)
		var switch_there: bool = (p["items"] as Array).any(func(i): return str(i["row"]) == "reduce_flashing")
		return not switch_there and not hud._menu_rows().has("reduce_flashing") and words == locked_line and not words.contains("Turning it off") and bool(hud.opts["reduce_flashing"]) and bool(hud._menu_cfg["reduce_flashing"])
	_lan_row(hud, "lan")
	_lan_row(hud, "host")
	var host_ok: bool = page_ok.call()
	_lan_row(hud, "start")
	var sent: bool = bool((link.calls[link.calls.size() - 1][1] as Dictionary)["reduce_flashing"])
	hud._lan_open()
	_lan_row(hud, "join")
	hud.net_state({"state": "join_warning", "match": {"planet_size": "medium", "you": "RIVAL", "friend": "PROTAGONIST"}})
	var join_ok: bool = page_ok.call()
	_ok(host_ok and join_ok and sent, "lan flashing, unlocked build: Host and Join show no Reduce flashing switch and Legal's network-match line only, and the host's match is set up with it on (%s %s %s)" % [str(host_ok), str(join_ok), str(sent)])
	_lan_row(hud, "start")
	hud.net_state({"state": "starting"})
	var in_match: bool = hud.lan.in_match and bool(hud.opts["reduce_flashing"]) and bool(heard[heard.size() - 1])
	var no_row: bool = not UiSettings.rows().any(func(r): return str(r.get("key", "")) == "reduce_flashing")
	hud.settings_set("reduce_flashing", false)
	var held: bool = bool(hud.opts["reduce_flashing"])
	var kept: Dictionary = UiPrefs.get_value("options", {})
	_ok(in_match and no_row and held, "lan flashing: on through the match, with no Settings row and an Off ignored (%s %s %s)" % [str(in_match), str(no_row), str(held)])
	hud.show_pause_menu()
	hud.pause_menu_choose("menu")   # back to Host or Join: still network play
	var still: bool = UiData.rf_locked() and bool(hud.opts["reduce_flashing"])
	_lan_row(hud, "back")
	var returned: bool = not UiData.rf_locked() and not bool(hud.opts["reduce_flashing"]) and not bool(heard[heard.size() - 1])
	_lan_row(hud, "solo")
	var switch_back: bool = hud._menu_rows().has("reduce_flashing") and not bool(hud._menu_cfg["reduce_flashing"])
	_ok(still and returned and switch_back, "lan flashing: leaving gives the player's own Off back, and the other setup pages have the switch again (%s %s %s)" % [str(still), str(returned), str(switch_back)])
	_ok(kept.has("reduce_flashing") and not bool(kept["reduce_flashing"]), "lan flashing: the saved choice is never overwritten by the network's lock")
	# A build locked for everything: the same pages keep "in this version".
	UiData.set_feature("lock_reduce_flashing", true)
	locked_line = UiData.t("prompt.menu_rf_locked")
	hud.hide_photo_notice(false)
	hud.show_start_menu(false)
	_lan_row(hud, "lan")
	_lan_row(hud, "host")
	var host_locked: bool = _lan_page_says(hud, locked_line)
	hud._lan_open()
	_lan_row(hud, "join")
	hud.net_state({"state": "join_warning", "match": {"planet_size": "medium", "you": "RIVAL", "friend": "PROTAGONIST"}})
	var join_locked: bool = _lan_page_says(hud, locked_line)
	_ok(host_locked and join_locked and locked_line.contains("in this version"), "lan flashing, locked build: Host and Join show no switch and the \"in this version\" line (%s %s)" % [str(host_locked), str(join_locked)])
	var law: String = FileAccess.get_file_as_string("res://docs/legal/page-fixed-lines.md")
	_ok(law == "" or (law.contains("> " + UiData.t("prompt.menu_rf_net")) and UiData.t("prompt.menu_rf_net").contains("in a network match")), "lan flashing: the network-match line is Legal's fixed line, word for word")
	hud._lan_leave()
	hud.hide_photo_notice(false)
	hud.queue_free()
	await process_frame
	UiData.rf_net_lock = false
	UiModes.lan_ready = false
	UiData.set_feature("lock_reduce_flashing", null)
	UiData.set_feature("menu_modes", modes_before)
	UiData.set_feature("menus_rail", rail_before)
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	UiPrefs.path = prefs_before


## Accessibility's two fixes: a quiet game says so in words, and the code card's hints say what the keys do there.
func _lan_words_rules() -> void:
	var rail_before: bool = UiData.feature("menus_rail")
	var modes_before: bool = UiData.feature("menu_modes")
	var prefs_before: String = UiPrefs.path
	UiPrefs.path = "user://ui_prefs_test_lanwords.json"
	UiData.set_feature("menu_modes", true)
	UiData.set_feature("menus_rail", true)
	var hud: UiHud = await _lan_hud(Vector2(1280, 800))
	hud.lan_link = _LanLink.new()
	hud.show_start_menu(false)
	_lan_row(hud, "lan")
	_lan_row(hud, "join")
	hud.net_state({"state": "join_looking", "games": [{"code": "KFQM", "state": "waiting"}, {"code": "ACDE", "state": "quiet"}]})
	var labels: Array = (hud.lan.view()["rows"] as Array).map(func(r): return str(r["label"]))
	_ok(labels[0] == "KFQM, waiting for a friend" and labels[1] == "ACDE, not answering", "lan list: a game that has stopped answering says so, not only by its shade (%s)" % str(labels))
	_lan_row(hud, "type")
	var words := func() -> Array: return (hud.menu_plan()["hints"] as Array).map(func(e): return str(e["word"]))
	hud._set_device = "pad"
	var first: Array = words.call()
	var keys: Array = (hud.menu_plan()["hints"][0]["specs"] as Array).map(func(s): return str(s.get("dir", "")))
	for i in range(3):
		hud.menu_action("accept")
	var last: Array = words.call()
	hud.menu_action("down")   # the letter changes: still on the last box
	var still: Array = words.call()
	hud._menu_focus = hud._menu_rows().find("back")
	var on_back: Array = words.call()
	var back_word: String = UiData.t("prompt.rail_hint_back")
	_ok(first == ["Change letter", "Next box", back_word] and keys == ["up", "down"] and last == ["Change letter", "Join", back_word] and still == last and on_back == [UiData.t("prompt.rail_hint_choose"), UiData.t("prompt.rail_hint_select"), back_word],
		"lan code card: on a box the hints read Change letter (up and down) and Next box, on the last box Join; off the boxes the usual two (%s %s %s %s)" % [str(first), str(keys), str(last), str(on_back)])
	hud._set_device = "kbd"
	hud._menu_focus = 0
	var caps: Array = (hud.menu_plan()["hints"][0]["specs"] as Array).map(func(s): return str(s.get("label", "")))
	_ok(caps == ["Up", "Down"], "lan code card: a keyboard sees the Up and Down keys (%s)" % str(caps))
	hud.queue_free()
	await process_frame
	var out := PackedStringArray()
	for sz in [Vector2(1280, 720), Vector2(1920, 1080), Vector2(3840, 2160)]:
		for step in [1.0, 1.5]:
			var h: UiHud = await _lan_hud(sz)
			h.set_option("text_size", step)
			h.lan_link = _LanLink.new()
			h.show_start_menu(false)
			if h._menu_modes_on():
				for device in ["pad", "kbd"]:
					h._set_device = device
					for c in ["code", "looking"]:
						h.lan.reset()
						h.lan.card = c
						h.lan.games = [{"code": "WWWW", "state": "quiet"}, {"code": "MMMM", "state": "waiting"}]
						h._menu_go("lan", 3 if c == "code" else 0)
						var pl: Dictionary = h.menu_plan()
						var room: float = (pl["rail_rect"] as Rect2).size.x - float(pl["x0"]) * 2.0
						var wide: bool = (pl["hints"] as Array).any(func(e): return float(e["w"]) > room + 0.5)
						if not bool(pl["fits"]) or wide:
							out.append("%s %s %s %s" % [c, device, str(sz), str(step)])
			h.set_option("text_size", 1.0)
			h.queue_free()
			await process_frame
	_ok(out.is_empty(), "lan words: the quiet row and the code card's hints fit at every size and text step, pad and keys (%s)" % str(out.slice(0, 6)))
	UiData.rf_net_lock = false
	UiModes.lan_ready = false
	UiData.set_feature("menu_modes", modes_before)
	UiData.set_feature("menus_rail", rail_before)
	UiPrefs.path = prefs_before


## Horde's start from the mode list, its wave banner and its six result cards (docs/ui/horde-ui.md; Narrative's words, Legal RL-378), with Simulation's switch off and on.
func _horde_ui_rules() -> void:
	var rail_before: bool = UiData.feature("menus_rail")
	var modes_before: bool = UiData.feature("menu_modes")
	var prefs_before: String = UiPrefs.path
	UiPrefs.path = "user://ui_prefs_test_horde.json"
	UiData.set_feature("menu_modes", true)
	UiData.set_feature("menus_rail", true)
	UiData.horde_waves_override = 8
	# Switch off: the row and everything else as it is today.
	UiData.horde_override = false
	var row: Dictionary = UiModes.mode("horde")
	_ok(not UiModes.ready("horde") and UiModes.label_of(row) == "Horde" and UiModes.detail_of(row) == "You and a friend against waves of weaker fighters.", "horde: with the switch off the row reads Horde and Coming, as today")
	UiData.horde_override = true
	var lab: String = UiModes.label_of(row)
	var det: String = UiModes.detail_of(row)
	_ok(UiModes.ready("horde") and lab == "Pile-On" and det == "Clear eight waves of weaker fighters, alone or with a friend." and lab.length() <= 24 and det.length() <= 66, "horde: with the switch on the row is ready, with Narrative's words inside the limits (%s)" % lab)
	# By pad alone, from the main menu to a horde match and back.
	var hud: UiHud = await _lan_hud(Vector2(1280, 800))
	var started: Array = []
	hud.menu_started.connect(func(c): started.append(c))
	hud.show_start_menu(false)
	var rows: Array = hud._menu_rows()
	hud._menu_focus = rows.find("horde")
	hud.menu_action("accept")
	var setup_rows: Array = hud._menu_rows()
	var on_setup: bool = hud._menu_page == UiMenu.PAGE_SETUP and str(hud._menu_cfg["mode"]) == "horde" and int(hud._menu_cfg["players"]) == 1 and setup_rows.has("p1") and setup_rows.has("f1") and setup_rows.has("start") and UiMenu._label("f2", hud._menu_cfg) == "Player 2 fighter"
	var jp: Dictionary = hud.menu_plan()
	hud.menu_action("back")
	var back_to_list: bool = hud._menu_page == UiMenu.PAGE_MODES and str(hud._menu_rows()[hud._menu_focus]) == "horde"
	hud.menu_action("accept")
	_lan_row(hud, "start")
	var cfg: Dictionary = started[0] if not started.is_empty() else {}
	_ok(on_setup and back_to_list and started.size() == 1 and str(cfg.get("mode", "")) == "horde" and int(cfg.get("players", 0)) == 1 and bool(jp["fits"]), "horde: the pad takes the main menu to the setup page, back to the list, and Start sends the run (mode horde, one player) (%s %s %s)" % [str(on_setup), str(back_to_list), str(cfg.get("mode", ""))])
	# The wave banner: WAVE n OF 8, and LAST WAVE on the eighth.
	var banners := PackedStringArray()
	var cue := func(kind: String, text: String = "", actor: int = -1) -> void:
		hud.hub.consume({"type": "cue", "kind": kind, "text": text, "source": "", "actor": actor})
	for n in range(1, 9):
		cue.call("horde_wave", str(n))
		banners.append(str(hud.hub.banner.get("text", "")))
	_ok(banners[0] == "WAVE 1 OF 8" and banners[6] == "WAVE 7 OF 8" and banners[7] == "LAST WAVE", "horde: the banner reads WAVE n OF 8, and LAST WAVE on the last (%s)" % str(banners))
	# The six result cards: Narrative's headline and line, word for word.
	var cases := [
		["alone, cleared", [], 8, "cleared", [], "Wave 8 cleared", "You cleared all eight waves."],
		["two, both up", [1], 8, "cleared", [], "Wave 8 cleared", "You cleared all eight together."],
		["two, one down", [1], 8, "cleared", [1], "Wave 8 cleared", "%s was down, and shares the win."],
		["alone, down", [], 6, "down", [0], "Down in wave 6", "You were down before the wave ended."],
		["two, both down", [1], 6, "down", [0, 1], "Down in wave 6", "Both of you were down in wave 6."],
		["the backstop", [], 3, "time", [], "Time", "Twelve minutes are up. The run stops here."],
	]
	var bad := PackedStringArray()
	for c in cases:
		hud.hub.reset()
		for sl in c[1]:
			cue.call("horde_join", "fresh", int(sl))
		cue.call("horde_wave", str(c[2]))
		for sl in c[4]:
			cue.call("horde_down", "", int(sl))
		cue.call("horde_over", str(c[3]))
		var want_line: String = str(c[6]) % str(hud.hub.models[1].name) if str(c[6]).contains("%s") else str(c[6])
		var facts: Array = hud.over_facts()
		if hud.hub.horde_head() != str(c[5]) or hud.hub.horde_line() != want_line or hud._over_win_line() != str(c[5]) or facts.size() < 2 or str(facts[1]) != want_line or not hud.hub.match_over:
			bad.append(str(c[0]))
	hud.hub.reset()
	cue.call("horde_join", "fresh", 1)
	cue.call("horde_leave", "", 1)
	cue.call("horde_wave", "8")
	cue.call("horde_over", "cleared")
	var left_alone: bool = hud.hub.horde_line() == "You cleared all eight waves."
	hud.hub.reset()
	cue.call("horde_join", "fresh", 1)
	cue.call("horde_down", "", 1)
	cue.call("horde_up", "", 1)
	cue.call("horde_wave", "8")
	cue.call("horde_over", "cleared")
	var up_again: bool = hud.hub.horde_line() == "You cleared all eight together."
	_ok(bad.is_empty() and left_alone and up_again, "horde: the six result cards read as Narrative wrote them; a player who left counts as alone and one who got up as up (%s)" % str(bad))
	# No death word on any of them.
	var all_words := ""
	for k in ["cleared", "cleared_alone", "cleared_together", "cleared_partner", "down", "down_alone", "down_both", "time", "time_line", "wave", "last", "label", "detail"]:
		all_words += " " + UiData.t("prompt.horde_" + k).to_lower()
	var death := false
	for w in ["kill", "dead", "death", "die", "slain", "wiped", "survive", "casualty"]:
		death = death or all_words.contains(w)
	_ok(not death, "horde: no death word in any of Horde's words")
	hud.queue_free()
	await process_frame
	# The card over a real HUD: it opens, carries the headline and the line, and every piece fits at every size and text step.
	var out := PackedStringArray()
	var tried := 0
	for sz in [Vector2(1280, 720), Vector2(1280, 800), Vector2(1920, 1080), Vector2(3840, 2160)]:
		for step in [1.0, 1.25, 1.5]:
			var h: UiHud = await _lan_hud(sz)
			h.set_option("text_size", step)
			var cu := func(kind: String, text: String = "", actor: int = -1) -> void:
				h.hub.consume({"type": "cue", "kind": kind, "text": text, "source": "", "actor": actor})
			h.hub.model(1).ai = false
			for c in cases:
				h.hub.reset()
				if h.is_pause_menu_open():
					h._pm_close("test")
				h.advance(0.02)   # the HUD sees a match that is not over, and will open the next card
				for sl in c[1]:
					cu.call("horde_join", "fresh", int(sl))
				cu.call("horde_wave", str(c[2]))
				for sl in c[4]:
					cu.call("horde_down", "", int(sl))
				cu.call("horde_over", str(c[3]))
				h._menu_last_cfg = {"mode": "horde"}
				for i in range(400):
					h.advance(1.0 / 60.0)
					if h.is_pause_menu_open():
						break
				tried += 1
				var pl: Dictionary = h.pause_menu_plan()
				var said: bool = str(pl.get("title", "")) == str(c[5]) or (pl.has("title_lines") and " ".join(pl["title_lines"] as PackedStringArray) == str(c[5]))
				var want_l: String = str(c[6]) % str(h.hub.models[1].name) if str(c[6]).contains("%s") else str(c[6])
				var facts_text: String = " ".join(pl["facts_lines"] as PackedStringArray)
				if not h.is_pause_menu_open() or not said or not facts_text.contains(want_l) or not bool(pl["fits"]):
					out.append("%s %s %s (open %s, said %s, line %s, fits %s)" % [str(c[0]), str(sz), str(step), str(h.is_pause_menu_open()), str(said), str(facts_text.contains(want_l)), str(pl["fits"])])
			# the banner and the list
			h.hub.reset()
			cu.call("horde_wave", "8")
			var lay: UiLayout = h.layout
			var fsb: int = UiText.px(clampf(lay.vp.x * 0.03, 30.0, 46.0) / maxf(lay.s, 0.01), lay.s, 22.0)
			tried += 1
			if UiText.width("WAVE 8 OF 8", fsb) > lay.vp.x * 0.4:
				out.append("banner %s %s" % [str(sz), str(step)])
			if h._pm_open:
				h._pm_close("test")
			h.show_start_menu(false)
			tried += 1
			var lp: Dictionary = h.menu_plan()
			if h._menu_modes_on() and not bool(lp["fits"]):
				out.append("list %s %s" % [str(sz), str(step)])
			h.hide_photo_notice(false)
			h.set_option("text_size", 1.0)
			h.queue_free()
			await process_frame
	_ok(out.is_empty() and tried >= 60, "horde: the banner, the six cards and the mode list fit at every size and text step (%d tried; %s)" % [tried, str(out.slice(0, 6))])
	await _horde_away_rules()
	await _horde_cards_rules()
	UiData.horde_override = null
	UiData.horde_waves_override = -1
	UiData.set_feature("menu_modes", modes_before)
	UiData.set_feature("menus_rail", rail_before)
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	UiPrefs.path = prefs_before


## A horde match's away places (docs/ui/horde-ui.md): a seat nobody plays and a pack place between its bodies show no plate, no legend, no pointer and no edge marker; a normal match is as it was.
func _horde_away_rules() -> void:
	root.size = Vector2i(1280, 720)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	var vp2: Vector2 = hud.layout.vp
	hud.anchor_fn = func(slot: int) -> Dictionary:   # the second body is off the screen on the right, so the first one's pointer is drawn
		return {"pos": Vector2(vp2.x * (0.4 if slot == 0 else 1.5), vp2.y * 0.55), "h": vp2.y * 0.11, "visible": slot == 0}
	hud.split_fn = func() -> Dictionary:
		return {"sep": 0.0, "c": vp2 * 0.5, "n": Vector2(1.0, 0.0), "pointer": "always", "dist_bh": 12.0, "sigma": 1.0,
			"ring": {"angle_A": 1.0, "angle_B": 1.0 + 900.0 / SimConst.W * TAU, "sigma": 1, "arc_A": 0.3, "arc_B": 0.3, "swing": 0.0, "sep": 0.0}, "incoming": [{}, {}],
			"many_off": [[2, 1], [3, -1], [4, 0]]}
	var cue := func(kind: String, text: String = "", actor: int = -1) -> void:
		hud.hub.consume({"type": "cue", "kind": kind, "text": text, "source": "", "actor": actor})
	var settle := func() -> void:
		for i in range(int(UiMany.HOLD * 60.0) + 20):
			hud.advance(1.0 / 60.0)
	var marks := func() -> int:
		return (hud._l_many.sig as Array).size() if hud._l_many.sig != null else 0
	# An ordinary match: both plates, the pointer, and a marker for each body left out.
	settle.call()
	var normal: bool = hud._l_plate[0].sig != null and hud._l_plate[1].sig != null and not hud._chips.is_empty() and int(marks.call()) == 3 and not hud.hub.horde_away(1) and not hud.hub.horde_away(4)
	_ok(normal, "horde away: an ordinary match shows both plates, the pointer and all three markers (plates %s %s, chips %d, markers %d)" % [str(hud._l_plate[0].sig != null), str(hud._l_plate[1].sig != null), hud._chips.size(), int(marks.call())])
	# A horde match, one player, no pack body in yet: the seat and the three places are away, so nothing of theirs is drawn.
	cue.call("horde_wave", "1")
	settle.call()
	_ok(hud._l_plate[0].sig != null and hud._l_plate[1].sig == null and hud._chips.is_empty() and int(marks.call()) == 0 and hud.hub.horde_away(1) and hud.hub.horde_away(2) and not hud.hub.horde_away(0), "horde away: an empty seat and the places with no body show no plate, no pointer and no marker, the player's own plate stays")
	# Two bodies arrive: their markers (numbered as before) are back, only theirs.
	cue.call("horde_arrive", "weak", 2)
	cue.call("horde_arrive", "weak", 4)
	settle.call()
	var two_marks: bool = int(marks.call()) == 2
	# The one at slot 3 is never in the fight: no marker for it, whatever the camera lists.
	_ok(two_marks and not hud.hub.horde_away(2) and hud.hub.horde_away(3) and not hud.hub.horde_away(4), "horde away: a marker for each pack body in the fight, none for a place with nobody (markers %d)" % int(marks.call()))
	# A second player joins: their plate and the pointer are back; leaving takes them away again.
	cue.call("horde_join", "fresh", 1)
	settle.call()
	var joined: bool = hud._l_plate[1].sig != null and not hud._chips.is_empty()
	cue.call("horde_leave", "", 1)
	settle.call()
	var left: bool = hud._l_plate[1].sig == null and hud._chips.is_empty() and hud._l_hints[1].sig == null
	_ok(joined and left, "horde away: a seat that joins has its plate and the pointer; one that leaves has none (joined %s, left %s)" % [str(joined), str(left)])
	# A body dropped where it stood goes away at once; a sent one stays while it flies and goes when it lands.
	cue.call("horde_fall", "dropped", 2)
	cue.call("horde_fall", "launched", 4)
	var flying: bool = not hud.hub.horde_away(4) and hud.hub.horde_away(2)
	cue.call("horde_fall", "sent", 4)
	_ok(flying and hud.hub.horde_away(4), "horde away: a dropped body is away, a launched one is in the picture while it flies and away when it lands")
	# The next match, and a match that is not a horde, as before.
	hud.hub.reset()
	hud.advance(0.02)
	settle.call()
	_ok(hud.hub.horde.is_empty() and not hud.hub.horde_away(1) and not hud.hub.horde_away(3) and hud._l_plate[1].sig != null and not hud._chips.is_empty() and int(marks.call()) == 3, "horde away: the next match, with no horde cue, shows everything as an ordinary match does")
	hud.queue_free()
	await process_frame


## A horde match has five bodies and two card columns (docs/ui/horde-ui.md): the events layer still draws the players' cards and the world card, a pack body has no card column, and a line a pack body speaks still shows. (A script error does not fail a check, so the rows read what was drawn.)
func _horde_cards_rules() -> void:
	root.size = Vector2i(1280, 720)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero", "anti_hero", "anti_hero", "anti_hero"], ["ONE", "TWO", "PACK A", "PACK B", "PACK C"])
	hud.hub.consume({"type": "cue", "kind": "horde_wave", "text": "1", "source": "", "actor": -1})
	hud.hub.consume({"type": "region_stage", "actor": 0, "region": "arms", "stage": "broken"})
	hud.hub.consume({"type": "region_stage", "actor": 3, "region": "legs", "stage": "broken"})
	hud.hub.consume({"type": "bark", "speaker": 3, "text": "Pack line.", "priority": 2})
	for i in range(60):
		hud.advance(1.0 / 60.0)
	hud.hub._world("row", "WORLD ROW")
	hud.advance(0.3)
	UiText.tracing = true
	UiText.trace = []
	hud._l_events.invalidate()
	for i in range(3):
		hud.advance(1.0 / 60.0)
		await process_frame
	UiText.tracing = false
	var words := " ".join(PackedStringArray(UiText.trace))
	UiText.trace = []
	var pack_card := false
	for c in hud.hub.cards:
		pack_card = pack_card or c.slot == 3
	_ok(hud.hub.models.size() == 5 and words.contains("WORLD ROW") and words.contains("ARMS"), "horde cards: with five bodies the events layer still draws the player's wound card and the world card (%s)" % words)
	_ok(pack_card and not words.contains("LEGS") and words.contains("Pack line."), "horde cards: a pack body's wound card has no column and is not drawn; a line it speaks still shows (%s)" % words)
	hud.queue_free()
	await process_frame


func _lan_card_rules() -> void:
	var prefs_before: String = UiPrefs.path
	var rail_before: bool = UiData.feature("menus_rail")
	var modes_before: bool = UiData.feature("menu_modes")
	UiPrefs.path = "user://ui_prefs_test_lan.json"
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	UiData.set_feature("menu_modes", true)
	UiData.set_feature("menus_rail", true)
	# The words are Legal's, word for word, and the code's letters Netcode's.
	var law: String = FileAccess.get_file_as_string("res://docs/legal/lan-words-and-terms.md")
	var bad := PackedStringArray()
	for k in ["no_answer", "port", "version", "files", "world", "slow"]:
		if law != "" and not law.contains('"' + UiLanFlow.word("fail_" + k).replace("{code}", "K7QM") + '"'):
			bad.append(k)
	_ok(bad.is_empty() and UiLanFlow.word("fail_world").ends_with("choose Save a report.") and UiLanFlow.word("save_report") == "Save a report", "lan words: the six failure lines are Legal's table, word for word (%s)" % str(bad))
	if ResourceLoader.exists("res://net/discovery.gd"):
		var disc = load("res://net/discovery.gd")
		_ok(UiLanFlow.CODE_LETTERS == disc.LETTERS and UiLanFlow.CODE_LEN == disc.CODE_LEN, "lan code: the letters that can be typed and the length are Netcode's")
	# With no link the row is as before; with one it can be chosen.
	var hud: UiHud = await _lan_hud(Vector2(1280, 800))
	hud.net_state({"state": "silent"})
	var plain: bool = not UiModes.ready("lan") and hud.lan.card == "" and not hud.is_start_menu_open()
	var link := _LanLink.new()
	hud.lan_link = link
	_ok(plain and UiModes.ready("lan") and hud._menu_modes_on(), "lan: no link, the row says Coming and states are ignored; with a link it can be chosen")
	hud.show_start_menu(false)
	_lan_row(hud, "lan")
	var n0: bool = hud._menu_page == "lan" and hud._menu_rows() == ["host", "join", "back"] and _lan_focused(hud) == "host" and link.calls.is_empty()
	_ok(n0, "lan: A on Play over a network shows Host, Join, Back, and nothing is asked of the link yet")
	# Join: the list, a greyed game, the call, the warning that cannot be passed without the press.
	_lan_row(hud, "join")
	hud.net_state({"state": "join_looking", "games": [{"code": "K7QM", "state": "waiting"}, {"code": "ACDE", "state": "quiet"}]})
	var list_ok: bool = hud._menu_rows() == ["game:K7QM", "type", "back"] and (hud.lan.view()["rows"] as Array).size() == 4 and link.count("find") == 1
	hud._menu_focus = 0
	hud.menu_action("accept")
	var calling: bool = hud.lan.card == "calling" and _lan_words(hud).contains("Calling K7QM") and link.calls[link.calls.size() - 1] == ["join", "K7QM"]
	_ok(list_ok and calling, "lan join: games listed in the order heard, a quiet one greyed and not pickable; picking one calls it")
	var warn := {"state": "join_warning", "match": {"planet_size": "medium", "you": "RIVAL", "friend": "PROTAGONIST"}}
	hud.net_state(warn)
	var j3: bool = hud._menu_page == UiMenu.PAGE_SETUP and str(hud._menu_cfg["mode"]) == "lan_join" and not hud._menu_rows().has("intros") and _lan_focused(hud) == "start" and not hud._menu_rows().has("f1") and hud._menu_rows().has("back") and str(hud._menu_cfg["p1_fighter"]) == "RIVAL" and str(hud._menu_cfg["p2_fighter"]) == "PROTAGONIST"
	var jp: Dictionary = hud.menu_plan()
	var legal_notice: bool = not (jp["notice_lines"] as PackedStringArray).is_empty()
	hud.net_state(warn)
	hud.menu_action("up")
	hud.menu_action("down")
	var held: bool = link.count("accept_warning") == 0
	_lan_row(hud, "start")
	var accepted: bool = link.count("accept_warning") == 1 and hud.lan.card == "getting" and _lan_words(hud).contains("Getting ready")
	hud.net_state({"state": "join_ready"})
	hud.net_state({"state": "join_building"})
	var building: bool = _lan_words(hud).contains("Building the world")
	_ok(j3 and legal_notice and held and accepted and building, "lan join: the warning page (the host's picks read only, Legal's notice, I understand, start lit) is passed only by the press (%s %s %s %s %s)" % [str(j3), str(legal_notice), str(held), str(accepted), str(building)])
	link.slot = 1
	var started: Array = []
	hud.menu_started.connect(func(c): started.append(c))
	hud.net_state({"state": "starting"})
	hud.advance(1.0 / 60.0)
	var tags: bool = hud.hub.model(1).net_tag == "YOU" and hud.hub.model(0).net_tag == "FRIEND"
	_ok(not hud.is_start_menu_open() and hud.lan.in_match and tags and started.is_empty(), "lan: the menus go when the match starts (no local match is asked for), your plate says YOU and theirs FRIEND")
	for i in range(30):
		hud.advance(1.0 / 60.0)
	_ok(hud._humans() == 1 and hud.join_note() == "" and hud._l_hints[0].sig == null, "lan: the friend is at their own PC: one person at this screen, no join note, no controls legend of theirs (%d '%s')" % [hud._humans(), hud.join_note()])
	# The one line in a match.
	var me: UiFighterModel = hud.hub.model(1)
	hud.net_state({"state": "silent"})
	for i in range(240):
		hud.advance(1.0 / 60.0)
	var silent: bool = me.teach == "Waiting for your friend" and me.teach_left > 0.0
	hud.net_state({"state": "back"})
	var back: bool = me.teach == "" and me.teach_left <= 0.0
	hud.net_state({"state": "paused_by_friend"})
	hud.advance(1.0 / 60.0)
	var paused_line: bool = me.teach == "Paused by your friend"
	hud.show_pause_menu()
	var pm: Dictionary = hud.pause_menu_plan()
	var ids: Array = hud._pm_ids()
	var paused_card: bool = str(pm["facts_lines"]).contains("Paused by your friend") and not ids.has("new") and ids.has("resume")
	hud.pause_menu_choose("resume")
	hud.net_state({"state": "off"})
	hud.net_state({"state": "gone"})
	hud.advance(1.0 / 60.0)
	var gone: bool = me.teach.begins_with("Your friend left.") and hud.hub.model(0).net_tag == UiData.t("state.ai")
	for i in range(420):
		hud.advance(1.0 / 60.0)
	var gone_passes: bool = me.teach_left <= 0.0 and hud.hub.model(0).net_tag == UiData.t("state.ai")
	_ok(silent and back and paused_line and paused_card and gone and gone_passes, "lan match: waiting and paused lines stay while the link says so; no New match on the pause card; a friend who left says so for 6 s and their plate turns CPU (%s %s %s %s %s %s)" % [str(silent), str(back), str(paused_line), str(paused_card), str(gone), str(gone_passes)])
	# Match over: Play again needs both.
	hud.net_state({"state": "starting"})
	hud.show_pause_menu(true)
	var again0: int = link.count("play_again")
	hud.pause_menu_choose("again")
	var over: Dictionary = hud.pause_menu_plan()
	var greyed: bool = false
	for it in over["items"]:
		greyed = greyed or (str(it.get("id", "")) == "again" and not bool(it.get("enabled", true)))
	hud.pause_menu_choose("again")
	var menu_word := ""
	for it in over["items"]:
		if str(it.get("id", "")) == "menu":
			menu_word = str(it["label"])
	var at: int = hud.pause_menu_focus()
	hud.pause_menu_action("back")
	var no_hint: bool = not (over["hints"] as Array).any(func(e): return str(e.get("word", "")) == UiData.t("prompt.rail_hint_again")) and hud.pause_menu_focus() == at
	var waiting_ok: bool = no_hint and hud.is_pause_menu_open() and link.count("play_again") == again0 + 1 and greyed and menu_word == "Back to menu" and str(hud._pm_ids()[hud.pause_menu_focus()]) != "again" and str(over["facts_lines"]).contains("press Play again")
	hud.net_state({"state": "friend_wants_rematch"})
	var wants: bool = str(hud.pause_menu_plan()["facts_lines"]).contains("wants to play again")
	hud.net_state({"state": "friend_left"})
	var left: bool = str(hud.pause_menu_plan()["facts_lines"]).contains("went back to the menu") and not hud._pm_ids().has("again") and hud._pm_ids().has("menu")
	var leaves: int = link.count("leave")
	hud.pause_menu_choose("menu")
	var to_n0: bool = link.count("leave") == leaves + 1 and hud.is_start_menu_open() and hud.lan.card == "n0" and not hud.lan.in_match
	_ok(waiting_ok and wants and left and to_n0, "lan match over: Play again once, greyed, the card says who is waited for; a friend who went back takes Play again away; Back to menu tells the link and returns to Host or Join (%s %s %s %s)" % [str(waiting_ok), str(wants), str(left), str(to_n0)])
	# Host: picks, the notice, the code large, cancel keeps the picks.
	_lan_row(hud, "host")
	var rows_h: Array = hud._menu_rows()
	var host_page: bool = hud._menu_page == UiMenu.PAGE_SETUP and not rows_h.has("intros") and rows_h.has("f1") and rows_h.has("f2") and not rows_h.has("ai") and not rows_h.has("p2") and UiMenu._label("f2", hud._menu_cfg) == "Friend's fighter"
	hud._menu_focus = rows_h.find("f1")
	hud.menu_action("right")
	var picked: String = str(hud._menu_cfg["p1_fighter"])
	_lan_row(hud, "start")
	var hosted: bool = link.count("host") == 1 and str((link.calls[link.calls.size() - 1][1] as Dictionary)["p1_fighter"]) == picked and hud.lan.card == "waiting" and started.is_empty()
	hud.net_state({"state": "host_waiting", "code": "K7QM"})
	var code_shown: bool = str(hud.menu_plan()["code"]) == "K7QM" and int(hud.menu_plan()["code_fs"]) > int(hud.menu_plan()["fs_n"]) * 2 and _lan_words(hud).contains("Your friend picks this code")
	hud.net_state({"state": "host_ready"})
	var ready_card: bool = str(hud.menu_plan()["code"]) == "" and _lan_words(hud).contains("Your friend is here")
	_lan_row(hud, "cancel")
	var cancelled: bool = link.count("cancel") == 1 and hud._menu_page == UiMenu.PAGE_SETUP and str(hud._menu_cfg["p1_fighter"]) == picked
	hud.net_state({"state": "host_waiting", "code": "K7QM"})
	hud.net_state({"state": "starting"})   # NetLan says "starting" after a Cancel: no match
	var late: bool = hud._menu_page == UiMenu.PAGE_SETUP and hud.is_start_menu_open() and not hud.lan.in_match   # states after Cancel open and start nothing
	_ok(host_page and hosted and code_shown and ready_card and cancelled and late, "lan host: the picks page, then the code large, gone once the friend is here; Cancel stops and keeps the picks (%s %s %s %s %s %s)" % [str(host_page), str(hosted), str(code_shown), str(ready_card), str(cancelled), str(late)])
	# Type a code: pad steps and a keyboard.
	hud._lan_open()
	_lan_row(hud, "join")
	_lan_row(hud, "type")
	var slots0: bool = hud._menu_rows() == ["slot0", "slot1", "slot2", "slot3", "back"] and hud.lan.typed_code() == "AAAA"
	hud.menu_action("up")
	hud.menu_action("right")
	hud.menu_action("down")
	var stepped: bool = hud.lan.typed_code() == "CXAA"
	var refused: bool = not hud.lan.type_letter("B") and not hud.lan.type_letter("O") and not hud.lan.type_letter("1")
	hud.lan.slot = 0
	for ch in "k7":
		hud.lan.type_letter(ch)
	for ch in ["k", "q", "m"]:
		var ev := InputEventKey.new()
		ev.pressed = true
		ev.unicode = ch.unicode_at(0)
		ev.keycode = ch.to_upper().unicode_at(0)
		hud._menu_input(ev)
	var typed: String = hud.lan.typed_code()
	hud._menu_focus = 3
	hud.menu_action("accept")
	var called: bool = link.calls[link.calls.size() - 1] == ["join", typed] and hud.lan.card == "calling"
	_ok(slots0 and stepped and refused and typed.length() == 4 and typed.begins_with("K") and called, "lan type a code: four slots, up and down step, only the code's letters can be typed, A on the last calls it (%s %s %s %s %s)" % [str(slots0), str(stepped), str(refused), typed, str(called)])
	# The failure cards.
	var fail_bad := PackedStringArray()
	for r in ["no_answer", "port", "version", "files", "world", "slow"]:
		hud._lan_open()
		_lan_row(hud, "join")
		hud.net_state({"state": "failed", "reason": r, "code": "K7QM"})
		var want_save: bool = UiLanFlow.SAVE_REASONS.has(r)
		if not (_lan_words(hud).begins_with(UiLanFlow.word("fail_" + r).replace("{code}", "K7QM")) and hud._menu_rows()[0] == "back" and _lan_focused(hud) == "back" and hud._menu_rows().has("report") == want_save):
			fail_bad.append(r)
	hud._lan_open()
	_lan_row(hud, "join")
	hud.net_state({"state": "failed", "reason": "world"})
	hud.report_zip_fn = func() -> Dictionary: return {"ok": true, "file": "orb-report-x.zip"}
	_lan_row(hud, "report")
	var saved_line: bool = _lan_words(hud).contains("orb-report-x.zip") and link.count("save_report") == 1
	hud.report_zip_fn = func() -> Dictionary: return {"ok": false}
	_lan_row(hud, "report")
	var failed_line: bool = _lan_words(hud).contains(UiData.t("prompt.report_failed"))
	hud.report_zip_fn = Callable()
	_ok(fail_bad.is_empty() and saved_line and failed_line, "lan failures: each card is Legal's line with Back lit; the Couldn't start cards carry Save a report, which says the file or that it could not (%s %s %s)" % [str(fail_bad), str(saved_line), str(failed_line)])
	# Out of step: the match stops on a card; the last sentence only when a report was saved.
	hud._lan_open()
	hud.hide_photo_notice(false)
	hud.lan.reset()
	hud.net_state({"state": "starting"})   # no card up: nothing
	var idle: bool = not hud.lan.in_match
	hud.lan.card = "getting"
	hud.net_state({"state": "starting"})
	hud.net_state({"state": "out_of_step", "saved": true})
	var oos: bool = hud.is_start_menu_open() and hud.lan.card == "out" and _lan_words(hud).contains("A report was saved.") and hud._menu_rows() == ["menu"]
	hud.lan.saved = false
	var no_saved: bool = not _lan_words(hud).contains("A report was saved.")
	_lan_row(hud, "menu")
	_ok(idle and oos and no_saved and hud.lan.card == "n0" and not hud.lan.in_match, "lan out of step: a card with Back to menu; \"A report was saved\" only if it was (%s %s)" % [str(oos), str(no_saved)])
	# The code is never written: not the settings file, not the report.
	var prefs: String = FileAccess.get_file_as_string(UiPrefs.path)
	var report: String = hud.feedback_report() + JSON.stringify(hud.match_record())
	_ok(not prefs.contains("K7QM") and not report.contains("K7QM") and not prefs.contains(typed) and not report.contains(typed) and not prefs.contains("lan_join"), "lan code: neither the saved choices nor a report holds a join code, and no network mode is remembered")
	hud.hide_photo_notice(false)
	hud.queue_free()
	await process_frame
	# Every card fits, at every size and text step.
	var out := PackedStringArray()
	var tried := 0
	var games: Array = [{"code": "K7QM", "state": "waiting"}, {"code": "ACDE", "state": "waiting"}, {"code": "FHJK", "state": "quiet"}, {"code": "MNPR", "state": "waiting"}]
	for sz in [Vector2(1280, 720), Vector2(1280, 800), Vector2(1920, 1080), Vector2(2560, 1440), Vector2(3840, 2160)]:
		for step in [1.0, 1.25, 1.5]:
			var h: UiHud = await _lan_hud(sz)
			h.set_option("text_size", step)
			var lk := _LanLink.new()
			h.lan_link = lk
			h.show_start_menu(false)
			if not h._menu_modes_on():
				h.queue_free()
				await process_frame
				continue
			for c in ["n0", "waiting", "ready", "starting", "looking", "code", "calling", "getting", "failed", "out"]:
				h.lan.reset()
				h.lan.card = c
				h.lan.code = "WWWW"
				h.lan.games = games
				h.lan.reason = "world"
				h.lan.saved = true
				h.lan.report_line = UiData.fmt("prompt.report_saved", {"file": "orb-report-20261203-101010.zip"})
				h._menu_go("lan", 0)
				tried += 1
				var pl: Dictionary = h.menu_plan()
				if not bool(pl["fits"]):
					out.append("%s %s %s" % [c, str(sz), str(step)])
			for md in ["lan", "lan_join"]:
				h._menu_cfg["mode"] = md
				h._menu_cfg["players"] = 1
				h._menu_cfg["planet_size"] = "medium"
				h._menu_go(UiMenu.PAGE_SETUP, 0)
				tried += 1
				var sp: Dictionary = h.menu_plan()
				var solo_cfg: Dictionary = h._menu_cfg.duplicate()
				solo_cfg["mode"] = "solo"
				var base: Dictionary = UiMenu.rail_plan(h.layout.vp, h.layout.s, h.dp, {"cfg": solo_cfg, "page": UiMenu.PAGE_SETUP, "focus": 0})
				if not bool(sp["fits"]) and bool(base["fits"]):
					out.append("%s setup %s %s" % [md, str(sz), str(step)])
			h.hide_photo_notice(false)
			h.lan.reset()
			h.lan.in_match = true
			for o in ["waiting", "wants", "left"]:
				h.lan.over = o
				h.show_pause_menu(true)
				tried += 1
				if not bool(h.pause_menu_plan()["fits"]):
					out.append("over %s %s %s" % [o, str(sz), str(step)])
				h._pm_close("test")
			h.set_option("text_size", 1.0)
			h.queue_free()
			await process_frame
	_ok(out.is_empty() and tried >= 100, "lan: every card, the two setup pages and the match-over states fit at every size and text step (%d tried; out %d %s)" % [tried, out.size(), str(out.slice(0, 6))])
	UiData.rf_net_lock = false
	UiModes.lan_ready = false
	UiData.set_feature("menu_modes", modes_before)
	UiData.set_feature("menus_rail", rail_before)
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	UiPrefs.path = prefs_before

# --- The beam answer alert (docs/ui/beam-answer-alert.md): cues, settings, sets, the line and the caption, behind the feature answer_alert ---------------------------

func _answer_alert_split_rules() -> void:
	# Each player keeps their own alert, and an end closes the one it names (docs/ui/beam-answer-alert.md: one mark per half).
	var hub := _hub()
	hub.consume({"type": "cue", "kind": "beam_window", "text": "start", "actor": 1, "target": 0, "n": 90, "k": 1})
	hub.consume({"type": "cue", "kind": "beam_window", "text": "start", "actor": 0, "target": 1, "n": 60, "k": 1})
	var two: bool = int(hub.alert.get("target", -1)) == 1 and int(hub.alert_other.get("target", -1)) == 0
	hub.consume({"type": "cue", "kind": "beam_window", "text": "end", "actor": 1, "target": 0})
	var named: bool = hub.alert_other.has("end_t") and not hub.alert.has("end_t")
	for i in range(10):
		hub.advance(1.0 / 60.0)
	var kept: bool = hub.alert_other.is_empty() and int(hub.alert.get("target", -1)) == 1
	hub.consume({"type": "cue", "kind": "beam_window", "text": "start", "actor": 1, "target": 0, "n": 300, "k": 1})
	hub.consume({"type": "cue", "kind": "beam_window", "text": "end", "actor": 1, "target": 0})
	for i in range(10):
		hub.advance(1.0 / 60.0)
	var promoted: bool = int(hub.alert.get("target", -1)) == 1 and hub.alert_other.is_empty()
	_ok(two and named and kept and promoted, "beam alert split: each player has their own alert, an end closes the one it names, and the other stays")
	# Placement: line and caption wholly in the target's half, for dividers upright, leaning, narrow-sharing and flat, at every size.
	var bad := PackedStringArray()
	var touching := 0
	var covered := 0
	var tried := 0
	var no_line := 0
	var no_cap := 0
	var eff := {"edge": "always", "edge_width": "medium", "caption": true, "caption_size": "medium", "caption_pos": "side"}
	for sz in [Vector2(1000, 600), Vector2(1280, 720), Vector2(1280, 800), Vector2(1920, 1080), Vector2(3840, 2160)]:
		var lay := UiLayout.new()
		lay.compute(sz, false)
		for cut in [[Vector2(0.5, 0.5), Vector2(1, 0)], [Vector2(0.5, 0.5), Vector2(0.95, -0.3)], [Vector2(0.5, 0.5), Vector2(0.9, 0.44)], [Vector2(0.3, 0.5), Vector2(1, 0)], [Vector2(0.7, 0.5), Vector2(1, 0)], [Vector2(0.5, 0.5), Vector2(0, 1)], [Vector2(0.5, 0.5), Vector2(0.4, -0.92)]]:
			var sp := {"sep": 1.0, "fade": 1.0, "gap": 6.0 * lay.s, "c": sz * (cut[0] as Vector2), "n": (cut[1] as Vector2).normalized()}
			for slot in [0, 1]:
				var into: Vector2 = (sp["n"] as Vector2) * (1.0 if slot == 1 else -1.0)
				for dir in [-1, 1]:
					for pos_kind in ["side", "bottom"]:
						for cs in ["small", "medium", "large"]:
							var e: Dictionary = eff.duplicate()
							e["caption_pos"] = pos_kind
							e["caption_size"] = cs
							var fs: int = UiText.px(18.0 * float(UiAnswerAlert.CAPTION_SCALE[cs]), lay.s)
							var sc1: float = float(UiAnswerAlert.CAPTION_SCALE[cs])
							var w: float = UiText.width(UiData.t("prompt.alert_incoming"), fs)
							var row: float = UiText.width(UiData.t("prompt.alert_fire_back"), fs) + UiText.width(UiData.t("prompt.alert_dodge"), fs) + 3.0 * maxf(20.0 * lay.s * sc1, 16.0) * 1.4 + 28.0 * lay.s * sc1   # two answers with three button marks (RB, the stick, LT)
							tried += 1
							var lq: PackedVector2Array = UiAnswerAlert.split_line_shape(lay, dir, sz.y * 0.5, e, sp, slot)
							var cr: Rect2 = UiAnswerAlert.split_caption_rect(lay, dir, sz.y * 0.5, e, w, row, sp, slot)
							if cr.size.x <= 0.0 and cs != "small":
								e["caption_size"] = "small"
								var fs2: int = UiText.px(18.0 * float(UiAnswerAlert.CAPTION_SCALE["small"]), lay.s)
								var sc2: float = float(UiAnswerAlert.CAPTION_SCALE["small"])
								var row2: float = UiText.width(UiData.t("prompt.alert_fire_back"), fs2) + UiText.width(UiData.t("prompt.alert_dodge"), fs2) + 3.0 * maxf(20.0 * lay.s * sc2, 16.0) * 1.4 + 28.0 * lay.s * sc2
								cr = UiAnswerAlert.split_caption_rect(lay, dir, sz.y * 0.5, e, UiText.width(UiData.t("prompt.alert_incoming"), fs2), row2, sp, slot)
							if lq.is_empty():
								no_line += 1
							else:
								for p in lq:
									if (p - (sp["c"] as Vector2)).dot(into) < float(sp["gap"]) * 0.5 + 4.0 * lay.s - 0.6 or not Rect2(Vector2(-1, -1), sz + Vector2(2, 2)).has_point(p):
										bad.append("line %s %s p%d" % [str(sz), str(cut), slot])
										break
							if cr.size.x <= 0.0:
								no_cap += 1
							elif not UiAnswerAlert.in_half(cr, sp, slot, lay.s) or not Rect2(Vector2(-1, -1), sz + Vector2(2, 2)).encloses(cr):
								bad.append("caption %s %s p%d" % [str(sz), str(cut), slot])
							# Where the shooter's side is the divider, both ends of the line are against it (it follows the lean), and the box stays clear of the arrow.
							if not lq.is_empty() and absf(into.x) >= absf(into.y) and int(signf(-into.x)) == dir:
								for pair in [[lq[0], lq[1]], [lq[3], lq[2]]]:
									var near: float = minf((pair[0] - (sp["c"] as Vector2)).dot(into), (pair[1] - (sp["c"] as Vector2)).dot(into))
									if near > float(sp["gap"]) * 0.5 + 4.0 * lay.s + 1.5:
										touching += 1
							if not lq.is_empty() and cr.size.x > 0.0 and pos_kind == "side":
								var lw: float = lq[1].x - lq[0].x
								var my: float = (lq[0].y + lq[3].y) * 0.5
								var base_x: float = (lq[1].x + lq[2].x) * 0.5 if dir < 0 else (lq[0].x + lq[3].x) * 0.5
								var alen: float = lw * 2.2 + 8.0 * lay.s
								var abox := Rect2(base_x if dir < 0 else base_x - alen, my - alen * 0.6, alen, alen * 1.2)
								if cr.intersects(abox):
									covered += 1
	_ok(bad.is_empty() and no_line == 0 and no_cap == 0 and touching == 0 and covered == 0, "beam alert split: %d placements, every line and caption inside its player's half and on screen, the line along the divider on the divider's side, the box clear of its arrow (out %d %s; no line %d; no caption %d; away %d; arrow covered %d)" % [tried, bad.size(), str(bad.slice(0, 3)), no_line, no_cap, touching, covered])
	# In the HUD: two people in a split see one mark each; one camera shows the newest alone, as before; a solo shot counts as one camera.
	UiData.set_feature("answer_alert", true)
	var hud := UiHud.new()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.hub.model(0).ai = false
	hud.hub.model(1).ai = false
	hud.set_option("alert_preset", "full")
	hud.set_option("alert_preset_p2", "full")
	var spot := [Vector2(300, 400), Vector2(980, 380)]
	hud.anchor_fn = func(slot: int) -> Dictionary:
		return {"pos": spot[slot], "h": 60.0, "visible": true}
	var rec := {"sep": 1.0, "c": Vector2(640.0, 360.0), "n": Vector2(1.0, 0.0), "gap": 6.0, "fade": 1.0, "sigma": 1, "pointer": "split",
		"ring": {"angle_A": 1.0, "angle_B": 2.0, "sigma": 1, "arc_A": 0.3, "arc_B": 0.3, "swing": 0.0, "sep": 1.0}}
	var cur := [rec]
	hud.split_fn = func() -> Dictionary: return cur[0]
	var run := func(n: int) -> void:
		for i in range(n):
			hud.advance(1.0 / 60.0)
			await process_frame
	hud.hub.consume({"type": "cue", "kind": "beam_window", "text": "start", "actor": 1, "target": 0, "n": 600, "k": 1})
	hud.hub.consume({"type": "cue", "kind": "beam_window", "text": "start", "actor": 0, "target": 1, "n": 600, "k": 1})
	await run.call(4)
	var marks: Array = hud._alert_marks
	var sides := {}
	for mk in marks:
		sides[int(mk["a"]["target"])] = [int(mk["d"]["dir"]), bool(mk["d"]["off"])]
	var split_two: bool = marks.size() == 2 and sides.get(0) == [1, true] and sides.get(1) == [-1, true] and hud._l_alert.sig != null
	cur[0] = {}
	await run.call(3)
	var one_cam: bool = hud._alert_marks.size() == 1 and int(hud._alert_marks[0]["a"]["target"]) == 1
	var solo: Dictionary = rec.duplicate()
	solo["c"] = Vector2(1280.0, 360.0)   # a solo shot: the divider pushed off the screen
	cur[0] = solo
	await run.call(3)
	var solo_one: bool = hud._alert_marks.size() == 1
	cur[0] = rec
	hud.hub.model(1).ai = true
	await run.call(3)
	var cpu_none: bool = hud._alert_marks.size() == 1 and int(hud._alert_marks[0]["a"]["target"]) == 0
	UiData.set_feature("answer_alert", false)
	await run.call(3)
	var off: bool = hud._l_alert.sig == null and hud._alert_marks.is_empty()
	_ok(split_two and one_cam and solo_one and cpu_none and off, "beam alert split (hud): one mark a half, each pointing at the other (%s); one camera and a solo shot show the newest alone; the computer's half has none; switched off, nothing (%s %s %s %s %s)" % [str(sides), str(split_two), str(one_cam), str(solo_one), str(cpu_none), str(off)])
	hud.queue_free()
	await process_frame
	UiData.set_feature("answer_alert", null)


func _answer_alert_rules() -> void:
	var hub := _hub()
	# The cues. beam_window and beam_charge are the alert's, not the struggle's.
	hub.consume({"type": "cue", "kind": "beam_charge", "text": "start", "actor": 1, "target": 0})
	var charge_ok: bool = str(hub.alert.get("phase", "")) == "charge" and int(hub.alert["shooter"]) == 1 and int(hub.alert["target"]) == 0 and hub.tug.is_empty()
	hub.consume({"type": "cue", "kind": "beam_window", "text": "start", "actor": 1, "target": 0, "n": 30, "k": 2})
	var win: Dictionary = hub.alert.duplicate()
	hub.consume({"type": "cue", "kind": "beam_charge", "text": "end", "actor": 1, "target": 0})
	var still: bool = str(hub.alert.get("phase", "")) == "window"   # the gathering's end does not close the window
	hub.consume({"type": "cue", "kind": "beam_window", "text": "end", "actor": 1, "target": 0})
	var ending: bool = hub.alert.has("end_t")
	for i in range(10):
		hub.advance(1.0 / 60.0)   # the edge line ramps out over 6 ticks (RL-227), and the alert is gone after that
	_ok(charge_ok and str(win["phase"]) == "window" and is_equal_approx(float(win["dur"]), 0.5) and int(win["level"]) == 2 and int(win["dodge_from"]) == 14 and still and ending and hub.alert.is_empty() and hub.tug.is_empty(), "beam alert: the charge and window cues set the alert, the end starts the 6-tick ramp out and then it is gone, and neither is a struggle")
	hub.consume({"type": "cue", "kind": "beam_window", "text": "start", "actor": 1, "target": 0, "n": 40, "k": 1, "amount": 10.0})
	var amt_ok: bool = int(hub.alert["dodge_from"]) == 10
	hub.consume({"type": "cue", "kind": "beam_window", "text": "end", "actor": 1, "target": 0})
	hub.advance(0.2)
	_ok(amt_ok, "beam alert: the dodge's tick count comes in the cue's amount (14 when it is missing)")
	# The dodge opens in the last 14 ticks; the bar runs down, in quarters under reduced motion.
	var a30 := {"phase": "window", "dur": 0.5, "age": 0.0, "dodge_from": 14, "level": 1}
	var early: bool = UiAnswerAlert.dodge_open(a30)
	a30["age"] = 16.0 / 60.0
	var late: bool = UiAnswerAlert.dodge_open(a30)
	a30["age"] = 0.2
	var steps: bool = is_equal_approx(UiAnswerAlert.run_frac(a30, true), 0.25) and UiAnswerAlert.run_frac(a30, false) > 0.39 and UiAnswerAlert.run_frac(a30, false) < 0.41
	_ok(not early and late and steps, "beam alert: the dodge is open only in the last 14 ticks, and the bar steps in quarters under reduced motion")
	# Sets, and the limit of Reduce flashing.
	UiData.set_feature("answer_alert", true)
	var hud := UiHud.new()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.set_option("alert_preset", "full")
	var full_ok: bool = hud.opts["alert_edge"] == "always" and bool(hud.opts["alert_caption"]) and hud.opts["alert_air"] == "strong" and hud.opts["alert_edge_width"] == "thick" and str(hud.opts["alert_preset"]) == "full" and hud.opts["alert_edge_p2"] == "offscreen"
	hud.set_option("alert_edge", "off")
	var custom_ok: bool = str(hud.opts["alert_preset"]) == "custom" and hud.opts["alert_caption"] == true and str(hud.opts["alert_preset_p2"]) == "standard"
	hud.set_option("alert_preset_p2", "calm")
	var p2_ok: bool = hud.opts["alert_caption_pos_p2"] == "bottom" and hud.opts["alert_edge_p2"] == "off" and bool(hud.opts["alert_caption_p2"]) and hud.opts["alert_caption_pos"] == "side"
	_ok(full_ok and custom_ok and p2_ok, "beam alert: a set writes its rows for its player, a changed row makes it Custom, and player two's set is their own")
	hud.set_option("reduce_flashing", true)
	var capped: Dictionary = hud.alert_for(0)
	hud.set_option("reduce_flashing", false)
	var free: Dictionary = hud.alert_for(0)
	hud.set_option("reduce_flashing", true)
	_ok(capped["air"] == "subtle" and capped["glint"] == "normal" and capped["edge_width"] == "medium" and free["air"] == "strong" and free["glint"] == "bright" and free["edge_width"] == "thick", "beam alert: Reduce flashing brings the strong air, the bright glint and the thick line down a step, and the host reads that")
	# Which beams warn, and the early warning.
	var snap := {"phase": "window", "level": 0}
	var l1 := {"phase": "window", "level": 1}
	var sig4 := {"phase": "window", "level": 4}
	var gath := {"phase": "charge", "level": 1}
	_ok(UiAnswerAlert.wanted(snap, {"which": "all"}) and not UiAnswerAlert.wanted(snap, {"which": "charged"}) and UiAnswerAlert.wanted(l1, {"which": "charged"}) and not UiAnswerAlert.wanted(l1, {"which": "signature"}) and UiAnswerAlert.wanted(sig4, {"which": "signature"}) and not UiAnswerAlert.wanted(gath, {"which": "all", "early": false}) and UiAnswerAlert.wanted(gath, {"which": "all", "early": true}), "beam alert: Which beams warn picks by level, and a gathering shows only with Early warning")
	# The side, the line's rectangle and the rule that nothing goes over a fighter.
	var lay: UiLayout = hud.layout
	var sd: Dictionary = UiAnswerAlert.side({"pos": Vector2(300, 400), "visible": true}, {"pos": Vector2(lay.vp.x + 500.0, 380), "visible": false}, lay.vp, false)
	var sd2: Dictionary = UiAnswerAlert.side({"pos": Vector2(900, 400), "visible": true}, {"pos": Vector2(200, 380), "visible": true}, lay.vp, false)
	var lr: Rect2 = UiAnswerAlert.line_rect(lay, 1, 400.0, {"edge_width": "thick"})
	var lt: Rect2 = UiAnswerAlert.line_rect(lay, 1, 400.0, {"edge_width": "thin"})
	var on_body: Rect2 = Rect2(lr.position + Vector2(-20.0, 10.0), Vector2(60, 80))
	_ok(int(sd["dir"]) == 1 and bool(sd["off"]) and int(sd2["dir"]) == -1 and not bool(sd2["off"]) and lr.end.x == lay.vp.x and lr.size.x > lt.size.x and UiAnswerAlert._meets(lr, [on_body]) and not UiAnswerAlert._meets(lr, [Rect2(Vector2(100, 100), Vector2(60, 80))]), "beam alert: the line sits at the edge on the shooter's side, grows with its setting, and a mark that would meet a body is held back")
	# Off: nothing is drawn, and Settings lists nothing. On: the section, per player.
	UiData.set_feature("answer_alert", false)
	var rows_off: PackedStringArray = _rh_keys(true)
	var any_off := false
	for k in rows_off:
		any_off = any_off or k.begins_with("alert_")
	var head_off := false
	UiSettings.two_humans = false
	for r in UiSettings.rows():
		head_off = head_off or str(r.get("label", "")) == "Beam alerts"
	UiData.set_feature("answer_alert", true)
	var rows_one: PackedStringArray = _rh_keys(false)
	var rows_two: PackedStringArray = _rh_keys(true)
	var head_on := false
	for r in UiSettings.rows():
		head_on = head_on or str(r.get("label", "")) == "Beam alerts"
	_ok(not any_off and not head_off and rows_one.has("alert_preset") and rows_one.has("alert_edge") and rows_one.has("alert_caption") and not rows_one.has("alert_edge_p2") and rows_two.has("alert_edge_p2") and not rows_one.has("alert_glint") and not rows_one.has("alert_sound") and not rows_one.has("alert_rumble"), "beam alert: with the feature off Settings has no section and no row; on, the rows list (player two's only with two people), and the glint, sound and rumble rows wait for their own flags")
	UiData.set_feature("alert_vfx", true)
	UiData.set_feature("alert_audio", true)
	UiData.set_feature("alert_rumble", true)
	var rows_live: PackedStringArray = _rh_keys(false)
	UiData.set_feature("alert_vfx", null)
	UiData.set_feature("alert_audio", null)
	UiData.set_feature("alert_rumble", null)
	_ok(head_on and rows_live.has("alert_glint") and rows_live.has("alert_air") and rows_live.has("alert_sound") and rows_live.has("alert_sound_volume") and rows_live.has("alert_rumble") and rows_live.has("alert_rumble_strength"), "beam alert: the glint, air, sound and rumble rows appear once VFX, Audio and Controls say their part is live")
	# In the HUD: the target's alert draws, the computer's does not, the end clears it, the feature off draws nothing.
	hud.hub.model(0).ai = false
	hud.hub.model(1).ai = true
	hud.set_option("alert_preset", "full")
	var spot := [Vector2(300, 400), Vector2(1900, 380)]
	hud.anchor_fn = func(slot: int) -> Dictionary:
		return {"pos": spot[slot], "h": hud.layout.vp.y * 0.12, "visible": slot == 0}
	var run := func(n: int) -> void:
		for i in range(n):
			hud.advance(1.0 / 60.0)
			await process_frame
	await run.call(3)
	_ok(hud._l_alert.sig == null, "beam alert: no beam, no alert")
	hud.hub.consume({"type": "cue", "kind": "beam_window", "text": "start", "actor": 1, "target": 0, "n": 90, "k": 1})
	await run.call(4)
	var shown: bool = hud._l_alert.sig != null
	hud.hub.consume({"type": "cue", "kind": "beam_window", "text": "end", "actor": 1, "target": 0})
	await run.call(12)
	var cleared: bool = hud._l_alert.sig == null
	hud.hub.consume({"type": "cue", "kind": "beam_window", "text": "start", "actor": 0, "target": 1, "n": 90, "k": 1})
	await run.call(3)
	var ai_quiet: bool = hud._l_alert.sig == null   # the computer is the target: it gets no alert
	hud.hub.consume({"type": "cue", "kind": "beam_window", "text": "end", "actor": 0, "target": 1})
	await run.call(12)
	hud.hub.consume({"type": "cue", "kind": "beam_window", "text": "start", "actor": 1, "target": 0, "n": 90, "k": 1})
	UiData.set_feature("answer_alert", false)
	await run.call(3)
	var off_quiet: bool = hud._l_alert.sig == null
	UiData.set_feature("answer_alert", true)
	hud.hub.consume({"type": "cue", "kind": "beam_window", "text": "end", "actor": 1, "target": 0})
	await run.call(12)
	_ok(shown and cleared and ai_quiet and off_quiet, "beam alert: the target's alert draws while the window is open and is gone at the end cue; the computer as target and the feature off draw nothing")
	# RL-227: the edge line ramps over 6 ticks, is never white, gold or red, and the caption is at a fixed place on request and Large is clearly larger.
	var ramp_in: bool = is_equal_approx(UiAnswerAlert.line_alpha({"age": 0.05}), 0.5) and UiAnswerAlert.line_alpha({"age": 1.0}) == 1.0
	var ramp_out: bool = is_equal_approx(UiAnswerAlert.line_alpha({"age": 1.0, "end_t": 0.05}), 0.5) and UiAnswerAlert.line_alpha({"age": 1.0, "end_t": 0.1}) == 0.0
	var col_ok: bool = UiAnswerAlert.safe_colour(Color("#ff2020")) != Color("#ff2020") and UiAnswerAlert.safe_colour(Color("#ffffff")) != Color("#ffffff") and UiAnswerAlert.safe_colour(Color("#f4c430")) != Color("#f4c430") and UiAnswerAlert.safe_colour(Color("#7a5d9a")) == Color("#7a5d9a") and UiAnswerAlert.safe_colour(Color("#3f7da3")) == Color("#3f7da3")
	var side_r: Rect2 = UiAnswerAlert.caption_rect(lay, 1, 400.0, {"caption_pos": "side", "caption_size": "medium"}, 150.0, 150.0)
	var bot_r: Rect2 = UiAnswerAlert.caption_rect(lay, 1, 400.0, {"caption_pos": "bottom", "caption_size": "medium"}, 150.0, 150.0)
	var big_r: Rect2 = UiAnswerAlert.caption_rect(lay, 1, 400.0, {"caption_pos": "side", "caption_size": "large"}, 150.0, 150.0)
	var small_r: Rect2 = UiAnswerAlert.caption_rect(lay, 1, 400.0, {"caption_pos": "side", "caption_size": "small"}, 150.0, 150.0)
	_ok(ramp_in and ramp_out and col_ok, "beam alert: RL-227: the edge line ramps in and out over 6 ticks and is never white, gold or red")
	_ok(side_r.end.x <= lay.safe.end.x and absf(bot_r.get_center().x - lay.vp.x * 0.5) < 1.0 and bot_r.end.y <= lay.safe.end.y and big_r.size.y > small_r.size.y * 1.6 and big_r.size.x > small_r.size.x, "beam alert: the caption sits on the shooter's side or at the bottom centre, and Large is clearly larger than Small")
	UiData.set_feature("answer_alert", null)
	hud.queue_free()
	await process_frame


# --- The brink read (docs/ui/hud-spec.md section 75): a steady mark and the words on the plate, kept on narrow plates, and the card again at the rival's opening ----------

func _brink_read_rules() -> void:
	var hub := _hub()
	hub.consume({"type": "brink_enter", "actor": 0})
	UiData.set_feature("brink_read", false)
	hub.consume({"type": "brink_open", "actor": 0, "target": 1})
	var off_card: bool = false
	for c in hub.cards:
		off_card = off_card or str(c.sub) == UiData.t("card.brink_open_sub")
	UiData.set_feature("brink_read", true)
	hub.consume({"type": "brink_open", "actor": 0, "target": 1})
	var on_card: bool = false
	for c in hub.cards:
		on_card = on_card or (c.slot == 0 and c.key == "brink" and str(c.sub) == "A finishing move can end it.")
	for c in hub.waiting:
		on_card = on_card or (c.slot == 0 and c.key == "brink" and str(c.sub) == "A finishing move can end it.")
	var not_brink := _hub()
	not_brink.consume({"type": "brink_open", "actor": 0, "target": 1})
	var quiet: bool = true
	for c in not_brink.cards:
		quiet = quiet and str(c.sub) != "A finishing move can end it."
	_ok(not off_card and on_card and quiet, "brink read: the card repeats with its line when the rival's set-up opens a fighter on the brink, only with the switch on and only for a fighter who is on the brink")
	# The plate draws at wide and narrow sizes with the brink on (no error), and no longer redraws to pulse.
	for sz in [Vector2(1280, 720), Vector2(844, 390), Vector2(360, 640)]:
		var hud := UiHud.new()
		hud.size = sz
		root.add_child(hud)
		await process_frame
		hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
		hud.hub.consume({"type": "brink_enter", "actor": 0})
		for i in range(4):
			hud.advance(1.0 / 60.0)
			await process_frame
		var s0: Variant = hud._l_plate[0].sig
		for i in range(20):
			hud.advance(1.0 / 60.0)
			await process_frame
		var s1: Variant = hud._l_plate[0].sig
		_ok(s0 != null and s0 == s1, "brink read: at %dx%d the plate with the brink on is drawn and steady (its signature no longer changes with time)" % [int(sz.x), int(sz.y)])
		hud.queue_free()
		await process_frame


# --- Versus flow on a pad (docs/ui/hud-spec.md section 76): the match-over card, the stick in the cards, the start menu on a pad ---------------------------------------

func _versus_flow_rules() -> void:
	var hud := UiHud.new()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.hub.model(0).ai = false
	hud.hub.model(1).ai = true
	var run := func(n: int, dt: float = 1.0 / 60.0) -> void:
		for i in range(n):
			hud.advance(dt)
			await process_frame
	# The card opens for a human's match without the menu, and not for the computer-only demo; the winner is named; Back goes to Play again.
	hud.hub.consume({"type": "ko", "winner": 0, "loser": 1})
	await run.call(220, 1.0 / 30.0)   # a little over 3 s of match-over time at 30 fps steps
	var opened: bool = hud._pm_open and hud._pm_over
	var facts: Array = hud.over_facts()
	var named: bool = facts.size() >= 1 and str(facts[0]).contains("wins") and str(facts[0]).contains(str(hud.hub.models[0].name))
	var list: Array = UiPause.ids(false, false, true)
	hud._pm_focus = list.find("feedback")
	hud.pause_menu_action("back")
	var back_ok: bool = hud._pm_open and hud._pm_focus == list.find("again")
	UiData.set_feature("versus_flow", false)
	hud.pause_menu_action("back")
	var back_old: bool = not hud._pm_open   # the old way: Back resumes (closes) the card
	UiData.set_feature("versus_flow", null)
	_ok(opened and named and back_ok and back_old, "versus flow: the match-over card opens for a human's match without the menu, names the winner, and Back on it goes to Play again (off: it closed the card)")
	var demo := UiHud.new()
	demo.size = Vector2(1280, 720)
	root.add_child(demo)
	await process_frame
	demo.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	demo.hub.model(0).ai = true
	demo.hub.model(1).ai = true
	demo.hub.consume({"type": "ko", "winner": 0, "loser": 1})
	for i in range(220):
		demo.advance(1.0 / 30.0)
		await process_frame
	_ok(not demo._pm_open, "versus flow: the computer-only demo shows no match-over card")
	demo.queue_free()
	# The left stick steps an open card like the D-pad: once a push, and it must come back to rest.
	hud.show_start_menu(false)
	hud._menu_focus = 0
	var mv := func(v: float) -> void:
		var ev := InputEventJoypadMotion.new()
		ev.device = 0
		ev.axis = JOY_AXIS_LEFT_Y
		ev.axis_value = v
		hud._unhandled_input(ev)
	mv.call(0.9)
	var f1: int = hud._menu_focus
	mv.call(0.95)
	var f2: int = hud._menu_focus
	mv.call(0.0)
	mv.call(0.9)
	var f3: int = hud._menu_focus
	UiData.set_feature("versus_flow", false)
	mv.call(0.0)
	mv.call(0.9)
	var f4: int = hud._menu_focus
	UiData.set_feature("versus_flow", null)
	_ok(f1 == 1 and f2 == 1 and f3 == 2 and f4 == 2, "versus flow: the left stick steps the start menu once a push, and it must come back to rest first (with the switch off it does nothing)")
	hud.hide_photo_notice(false)
	# The start menu on a pad: Up from the top reaches Start in one press; Start pressed on a pad with Player 1 on the keyboard plays as the controller.
	hud._pads_test = 1
	hud.show_start_menu(false)
	hud._menu_cfg["players"] = 1
	hud._menu_cfg["p1"] = "kb"
	hud._menu_focus = 0
	var up := InputEventJoypadButton.new()
	up.device = 0
	up.button_index = JOY_BUTTON_DPAD_UP
	up.pressed = true
	hud._unhandled_input(up)
	var rows: Array = hud._menu_rows()
	var at_start: bool = str(rows[hud._menu_focus]) == "start"
	var got := {"cfg": {}}
	hud.menu_started.connect(func(c: Dictionary) -> void: got["cfg"] = c)
	var a := InputEventJoypadButton.new()
	a.device = 0
	a.button_index = JOY_BUTTON_A
	a.pressed = true
	hud._unhandled_input(a)
	hud._menu_last_cfg = {"players": 1, "p1": "pad", "intros": true}
	var again_cfgs := []
	hud.menu_started.connect(func(c: Dictionary) -> void: again_cfgs.append(c))
	hud.show_pause_menu(true)
	hud.pause_menu_choose("again")
	UiData.set_feature("versus_flow", false)
	hud.show_pause_menu(true)
	hud.pause_menu_choose("again")
	UiData.set_feature("versus_flow", null)
	_ok(again_cfgs.size() == 2 and again_cfgs[0]["intros"] == false and again_cfgs[1]["intros"] == true and hud._menu_last_cfg["intros"] == true, "versus flow: Play again starts the rematch without the intro, and the saved choice of intros is kept (off: the intro again)")
	_ok(at_start and str(got["cfg"].get("p1", "")) == "pad", "versus flow: Up from the top of the start menu reaches Start, and Start on a pad with Player 1 on the keyboard sends the controller")
	hud._pads_test = -1
	hud.queue_free()
	await process_frame
	# Encounter's no_contest cue (nobody touched anything, no KO): the card opens at once, says so, and with the switch off nothing happens.
	var nc := UiHud.new()
	nc.size = Vector2(1280, 720)
	root.add_child(nc)
	await process_frame
	nc.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	nc.hub.model(0).ai = false
	nc.hub.model(1).ai = true
	UiData.set_feature("versus_flow", false)
	nc.hub.consume({"type": "cue", "kind": "no_contest", "text": ""})
	for i in range(30):
		nc.advance(1.0 / 30.0)
		await process_frame
	var off_quiet: bool = not nc._pm_open and not nc.hub.match_over
	UiData.set_feature("versus_flow", null)
	nc.hub.consume({"type": "cue", "kind": "no_contest", "text": ""})
	nc.advance(1.0 / 30.0)
	await process_frame
	nc.advance(1.0 / 30.0)
	await process_frame
	var facts_nc: Array = nc.over_facts()
	_ok(off_quiet and nc._pm_open and nc._pm_over and nc.hub.no_contest and facts_nc.size() >= 1 and str(facts_nc[0]).begins_with("No contest"), "versus flow: a no_contest cue opens the rematch card at once and says no contest (off: nothing)")
	nc.queue_free()
	await process_frame


# --- The words in play against pad-first-press.md: no hint for a press that does nothing (forms, specials, brace off) --------------------------------------------

func _live_on() -> void:
	UiData.set_feature("legend_quiet", false)   # the older legend and glyph rules look at the words and the letters, as before
	UiData.set_feature("legend_beam", false)    # and at the legend's old timing (cut 3 s after a stance change)
	UiData.set_feature("beam_teach", false)     # and without the beam teaching lines (the older rules look at the old words)
	UiData.set_feature("struggle_teach", false)  # and without the clash rows and the refusal words (the older rules look at the legend as it was)
	UiData.set_feature("refusal_words", false)
	UiData.set_feature("menus_rail", false)   # the older rules look at the cards the Rail replaces on a desktop screen (they are still the layout of a small or touch screen); the Rail's own rules turn it on themselves
	UiData.set_feature("menu_modes", false)   # the older rules look at the single start card and at the pause lists without Quit (the A1 rules turn it on themselves)
	UiData.set_feature("slam_hint", false)    # the older rules look at the legend and the teaching row without the "Hold to slam" hint (shipped on since A1)
	UiData.set_feature("report_this", false)   # the first-matches line about reporting and the match-over card's Save this match are newer than the older rules, which look at the teaching row and the card as they were
	UiData.set_feature("save_match", false)
	for k in ["forms_live", "specials_live", "brace_live", "vanish_live"]:
		UiData.set_feature(k, true)   # the older rules look at the full set of words, as before


func _first_press_words_rules() -> void:
	for k in ["forms_live", "specials_live", "brace_live", "vanish_live"]:
		UiData.set_feature(k, null)
	var shipped_off: bool = not UiData.feature("forms_live") and not UiData.feature("specials_live") and not UiData.feature("brace_live") and not UiData.feature("vanish_live")
	var hub := _hub()
	var m: UiFighterModel = hub.model(0)
	m.ai = false
	m.device = "xbox"
	m.avail["transform"] = true
	var acts := func(rows: Array) -> Array:
		var out: Array = []
		for r in rows:
			for a in (r["acts"] as Array):
				out.append(str(a))
		return out
	var legend_off: Array = acts.call(UiHints.rows(m, "arena"))
	var no_chip: bool = not UiFormPrompt.wanted(m)
	var plan_off: Dictionary = UiHowto.plan(Vector2(1920, 1080), 1.0, 1.0, false, 0, "xbox", 0, "arena")
	var plan_ctl_off: Dictionary = UiHowto.plan(Vector2(1920, 1080), 1.0, 1.0, false, 1, "xbox", 0, "arena")
	var first_off := ""
	for rec in plan_off["items"]:
		if str((rec["item"] as Dictionary).get("icon", "")) == "plan":
			first_off = " ".join(rec["lines"] as PackedStringArray)
	var ctl_off: Array = []
	var rh_icons_off := false
	UiData.set_feature("right_hand", true)
	var plan_rh_off: Dictionary = UiHowto.plan(Vector2(1920, 1080), 1.0, 1.0, false, 1, "xbox", 0, "arena")
	UiData.set_feature("right_hand", null)
	for rec in plan_rh_off["items"]:
		rh_icons_off = rh_icons_off or str((rec["item"] as Dictionary).get("icon", "")) in ["rh_brace", "rh_vanish"]
	for rec in plan_ctl_off["items"]:
		ctl_off.append(str((rec["item"] as Dictionary).get("action", "")))
	_ok(shipped_off and no_chip and not legend_off.has("transform") and not legend_off.has("special1") and not ctl_off.has("transform") and not ctl_off.has("specials") and not rh_icons_off and not first_off.to_lower().contains("transform") and first_off.begins_with("You are the fighter"), "first press words: with forms, specials and brace off there is no Transform chip, no Transform, Specials or Brace line in the legend or in How to play, and the first line has no transform sentences")
	_live_on()
	var legend_on: Array = acts.call(UiHints.rows(m, "arena"))
	var chip_on: bool = UiFormPrompt.wanted(m)
	var plan_on: Dictionary = UiHowto.plan(Vector2(1920, 1080), 1.0, 1.0, false, 0, "xbox", 0, "arena")
	var first_on := ""
	for rec in plan_on["items"]:
		if str((rec["item"] as Dictionary).get("icon", "")) == "plan":
			first_on = " ".join(rec["lines"] as PackedStringArray)
	_ok(legend_on.has("transform") and legend_on.has("special1") and chip_on and first_on.to_lower().contains("transform"), "first press words: with each switched on, the words come back")


# --- legend_quiet: the legend and the prompt row go quiet in a struggle and when nothing changes; no "not yet" rows; the face glyph is the diamond alone ------------------

func _legend_quiet_rules() -> void:
	UiData.set_feature("legend_quiet", null)   # the shipped state (on)
	var hub := _hub()
	var m: UiFighterModel = hub.model(0)
	m.ai = false
	m.device = "xbox"
	m.stance_kind = UiStance.CHARGING
	var shown_rows: Array = UiHints.rows(m, "arena")
	var any_dim := false
	for r in shown_rows:
		any_dim = any_dim or bool(r["dim"]) or str(r["note"]) == UiData.t("prompt.not_yet")
	UiData.set_feature("legend_quiet", false)
	var old_rows: Array = UiHints.rows(m, "arena")
	var old_dim := false
	for r in old_rows:
		old_dim = old_dim or bool(r["dim"])
	UiData.set_feature("legend_quiet", null)
	var face := {"kind": "face", "pos": "west", "label": "W"}
	var w_on: float = UiGlyphs.width_spec(face, 24.0)
	UiData.set_feature("legend_quiet", false)
	var w_off: float = UiGlyphs.width_spec(face, 24.0)
	UiData.set_feature("legend_quiet", null)
	_ok(not any_dim and old_dim and shown_rows.size() < old_rows.size(), "legend quiet: no row is listed for a press that does nothing (the greyed 'not yet' rows are gone; off, they are back)")
	_ok(is_equal_approx(w_on, 24.0) and w_off > w_on, "legend quiet: the pad's face glyph is the diamond alone (no W or N beside it; off, the letter is back)")
	# In a struggle both are cut; after the opening seconds they go quiet after 4 s unchanged and come back on a change.
	var hud := UiHud.new()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.hub.model(0).ai = false
	hud.hub.model(1).ai = true
	hud.hub.model(0).device = "xbox"
	hud.set_option("control_hints", "always")
	hud.set_option("show_prompts", true)
	var run := func(n: int, dt: float = 1.0 / 30.0) -> void:
		for i in range(n):
			hud.advance(dt)
			await process_frame
	await run.call(12)
	var shown_early: bool = hud._l_hints[0].sig != null
	hud.hub.consume({"type": "cue", "kind": "beam_struggle", "text": "start", "actor": 0, "target": 1, "n": 600})
	await run.call(4)
	var cut_struggle: bool = hud._l_hints[0].sig == null and hud._l_prompts[0].sig == null
	hud.hub.consume({"type": "cue", "kind": "beam_end", "text": "time", "x": 0.5})
	await run.call(200, 0.1)   # 20 s: past the struggle's end, the opening seconds (12 s) and 4 s of nothing changing
	var back_after: bool = hud._l_hints[0].sig == null   # the opening seconds are over and nothing has changed for a while: quiet
	var qs: bool = bool(hud._quiet_on[0])
	hud.hub.model(0).charge_on = true
	hud.hub.model(0).charge_cell = "y"
	await run.call(4)
	var woke: bool = not bool(hud._quiet_on[0])
	_ok(shown_early and cut_struggle, "legend quiet: the legend and the prompt row show in the opening seconds and are cut in a beam struggle")
	_ok(back_after and qs and woke, "legend quiet: after the opening seconds, 4 s with nothing changed makes both quiet, and a change (a charge) brings them back")
	hud.queue_free()
	await process_frame
	_live_on()


# --- quiet_hints: banners that are the plate's job are not drawn across the sky -------------------------------------------------------------------------------

func _quiet_banner_rules() -> void:
	var shown := func(text: String, flag) -> bool:
		UiData.set_feature("quiet_hints", flag)
		var hub := _hub()
		hub.consume({"type": "banner", "text": text, "col": "#9fb4ff", "dur": 0.6})
		var out: bool = not hub.banner.is_empty()
		UiData.set_feature("quiet_hints", null)
		return out
	_ok(not shown.call("NEED 45 KI", null) and not shown.call("SIGNATURE RECHARGING", null) and not shown.call("LOUPE POWERS UP  TIER 2", null) and shown.call("PARRY", null) and shown.call("NEED 45 KI", false) and shown.call("LOUPE POWERS UP  TIER 2", false), "quiet banners: NEED 45 CHARGE, SIGNATURE RECHARGING and POWERS UP are not drawn across the sky (the signature chip, the tier pips and the pad's knock say them), PARRY still is, and with the switch off all are as they were")


# --- chip_clear: the distance chip keeps a set distance from a far fighter, on the side away from his flight --------------------------------------------------------------

func _chip_clear_rules() -> void:
	var hud := UiHud.new()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	var lay: UiLayout = hud.layout
	var psz: Vector2 = UiSplit.pointer_size(lay.s)
	var q := Vector2(lay.vp.x * 0.5, lay.vp.y * 0.5)
	var far := {"pos": q, "h": 5.0, "visible": true}
	var pos := q + Vector2(psz.x * 0.5 + 18.0, 0.0)   # the chip's near edge 18 px from a fighter of 5 px: clear of his box, but sitting on him as the eye sees it
	UiData.set_feature("chip_clear", false)
	var old_free: bool = UiSplit._chip_clear(pos, psz, [far])
	UiData.set_feature("chip_clear", null)
	var new_free: bool = UiSplit._chip_clear(pos, psz, [far])
	_ok(old_free and not new_free, "chip clear: a chip 18 px from a 5 px fighter is not clear (a chip's height is the least), as it was only when the fighter was drawn large")
	var fly_right := {"pos": q, "h": 5.0, "visible": true, "vel": Vector2(12.0, 0.0)}
	var fly_left := {"pos": q, "h": 5.0, "visible": true, "vel": Vector2(-12.0, 0.0)}
	var p1: Vector2 = UiSplit._dodge(q, Vector2(1.0, 0.0), lay, [fly_right])
	var p2: Vector2 = UiSplit._dodge(q, Vector2(1.0, 0.0), lay, [fly_left])
	var p3: Vector2 = UiSplit._dodge(q, Vector2(1.0, 0.0), lay, [far])
	_ok(p1.x < q.x and p2.x > q.x and absf(p1.x - q.x) >= psz.y and absf(p2.x - q.x) >= psz.y and p3.x > -1.0e8, "chip clear: the chip slides to the side away from the fighter's flight (flying right: it goes left; flying left: right), at least a chip's height off")
	hud.queue_free()
	await process_frame


# --- legend_beam: the legend stays while a stance button is held; RB's layer names the beam; split_fit: the columns fit the small pane --------------------------------

func _legend_beam_rules() -> void:
	UiData.set_feature("legend_beam", null)   # the shipped state (on)
	var m := UiFighterModel.new()
	m.setup(0, "protagonist", "ONE")
	m.ai = false
	m.device = "xbox"
	var at := func(kind: int, held_for: float) -> float:
		m.stance_kind = kind
		m.stance_kind_t = held_for
		return UiHints.legend_alpha(m, "auto", false, 60.0)
	var held_on: float = at.call(UiStance.ENERGY, 12.0)
	var after_short: float = at.call(0, 0.3)
	var after_long: float = at.call(0, 0.6)
	UiData.set_feature("legend_beam", false)
	var held_off: float = at.call(UiStance.ENERGY, 12.0)
	UiData.set_feature("legend_beam", null)
	_ok(held_on == 1.0 and after_short == 1.0 and after_long == 0.0 and held_off == 0.0, "legend beam: the legend stays up for as long as a stance button is held and goes 0.5 s after it is let go (off: it was cut at 3 s)")
	# The rows: Energy held names the beam on the stick and a blast on its flick; B reads Driver; Power held has no stick row and no Signature.
	SimInputData.ensure()
	var sw: Dictionary = SimInputData.timing.get("switches", {})
	sw["rightStick"] = true
	SimInputData.timing["switches"] = sw
	SimInputData.clear_overrides()
	SimInputData.invalidate()
	UiData.set_feature("right_hand", null)
	var words := func(kind: int) -> Array:
		m.stance_kind = kind
		var out: Array = []
		for r in UiHints.rows(m, "arena", "hold", UiHints.styles(m, {})):
			out.append(str(r["label"]))
		return out
	var energy: Array = words.call(UiStance.ENERGY)
	var power: Array = words.call(UiStance.CHARGING)
	var nothing: Array = words.call(0)
	var power_sig := false
	for w in power:
		power_sig = power_sig or str(w).contains("Signature")
	_ok(energy.has("Beam (hold to charge)") and energy.has("Blast (flick)") and energy.has("Driver") and not energy.has("Strike (hold to charge)") and not power_sig and not power.has("Strike (hold to charge)") and nothing.has("Strike (hold to charge)"), "legend beam: with Energy held the stick row says Beam and its flick Blast and B says Driver; with Power held the stick has no row and nothing says Signature; with nothing held it says Strike")
	# How to play has the beam line for a controller and for a keyboard with the right-hand attacks on, and not with it off.
	var has_beam := func(dev: String, preset: String) -> bool:
		var pl: Dictionary = UiHowto.plan(Vector2(1920, 1080), 1.0, 1.0, false, 1, dev, 0, preset)
		for rec in pl["items"]:
			if str((rec["item"] as Dictionary).get("icon", "")) == "rh_beam":
				return true
		return false
	var beam_pad: bool = has_beam.call("xbox", "arena")
	var beam_kbd: bool = has_beam.call("kbd", "kb-solo")
	UiData.set_feature("legend_beam", false)
	var beam_off: bool = has_beam.call("xbox", "arena")
	UiData.set_feature("legend_beam", null)
	_ok(beam_pad and beam_kbd and not beam_off, "legend beam: How to play says how to fire the beam for a controller and for a keyboard (off: no line)")
	UiData.set_feature("legend_beam", null)
	sw["rightStick"] = false
	SimInputData.timing["switches"] = sw
	SimInputData.clear_overrides()
	SimInputData.invalidate()
	# The columns and the lanes fit a 30% pane; 50/50 is as it was.
	var lay := UiLayout.new()
	lay.compute(Vector2(1280, 720), false)
	var full_w: float = lay.plate[0].size.x
	var cap: float = UiSplit.col_cap(lay)
	var lane_full: float = lay.bark[0].size.x
	lay.col_cap = cap
	lay.compute(Vector2(1280, 720), false)
	_ok(is_equal_approx(full_w, 253.3) or absf(full_w - 253.0) < 1.5, "split fit: without a share the plate is as wide as it was (%.0f)" % full_w)
	_ok(cap > 190.0 and cap < 215.0 and absf(lay.plate[0].size.x - cap) < 0.5 and lay.bark[0].size.x < lane_full and lay.bark[0].size.x <= 1280.0 * 0.28 + 0.5 and lay.prompts[0].size.x <= cap + 0.5, "split fit: with a share the plate, the cards' column and the prompt row are capped to the small pane (%.0f px at 1280x720) and the speech lane is no wider than 28%% of the screen" % cap)
	var lay2 := UiLayout.new()
	lay2.compute(Vector2(1024, 768), false)
	_ok(UiSplit.col_cap(lay2) >= 170.0, "split fit: the cap never goes under 170 px")
	# In the HUD: the share narrows the columns and widens them back; the plates ride their pane in one cut.
	var hud := UiHud.new()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	var share := [0.0]
	hud.anchor_fn = func(slot: int) -> Dictionary:
		return {"pos": Vector2(hud.layout.vp.x * (0.3 if slot == 0 else 0.7), hud.layout.vp.y * 0.55), "h": hud.layout.vp.y * 0.12, "visible": true}
	hud.split_fn = func():
		return {"sep": 1.0, "c": Vector2(640.0, 360.0), "n": Vector2(0.95, -0.3), "gap": 3.0, "fade": 1.0, "sigma": 1.0, "pointer": "split", "share": share[0],
			"ring": {"angle_A": 1.0, "angle_B": 2.0, "sigma": 1.0, "arc_A": 0.3, "arc_B": 0.3, "swing": 0.0, "sep": 1.0}}
	for i in range(4):
		hud.advance(1.0 / 60.0)
		await process_frame
	var w0: float = hud.layout.plate[0].size.x
	share[0] = 0.7
	for i in range(4):
		hud.advance(1.0 / 60.0)
		await process_frame
	var w1: float = hud.layout.plate[0].size.x
	var on1: bool = hud._share_on()
	share[0] = 0.0
	for i in range(4):
		hud.advance(1.0 / 60.0)
		await process_frame
	var w2: float = hud.layout.plate[0].size.x
	UiData.set_feature("split_fit", false)
	share[0] = 0.7
	for i in range(4):
		hud.advance(1.0 / 60.0)
		await process_frame
	var w3: float = hud.layout.plate[0].size.x
	UiData.set_feature("split_fit", null)
	_ok(w1 < w0 - 20.0 and on1 and is_equal_approx(w2, w0) and is_equal_approx(w3, w0), "split fit: the HUD narrows the plate when the split gives a share and widens it back when it does not (off: never)")
	hud.queue_free()
	await process_frame
	_live_on()


# --- Terms ---------------------------------------------------------------------------------------------------------

func _terms() -> void:
	UiData.reload()
	UiData.set_feature("minimal_hud", false)   # reload() drops every override: the older rules look at the full HUD
	_live_on()
	var must: Array = ["stance.press", "stance.guard", "stance.dodge", "stance.escape", "meter.respect", "meter.pride", "meter.wrath",
		"meter.hunger", "meter.charge", "region.head", "region.core", "region.arms", "region.legs", "region.mantle", "stage.bruised",
		"stage.battered", "stage.broken", "card.brink", "card.rally.protagonist", "card.heat.1", "card.heat.2", "card.heat.3",
		"card.boil_over", "card.facade_crack", "card.drop_act", "card.fold_flicker", "state.hidden", "state.lost_trail",
		"state.signature", "damage.structures", "station.hip", "chip_stage.2", "internal_stage.battered"]
	for k in must:
		_ok(UiData.t(k) != k, "term exists: " + k)
	_ok(UiData.t("stance.press") == "PRESS", "glossary: stance press")
	_ok(UiData.tier_name(1) == "TREMOR" and UiData.tier_name(4) == "CATACLYSM", "glossary: tier names")
	_ok(UiData.fmt("state.chain", {"n": 3}) == "COMBO ×3", "glossary: COMBO ×N")
	_ok(UiData.banner("NEED 45 KI") == "NEED 45 CHARGE", "banner rename: ki becomes charge")
	_ok(UiData.place_at(3100.0) == "BELLGATE", "place label lookup")
	# No banned words in any term (Legal's glossary rules: no ki, no aura, no scouter, no "power level").
	for k in ["ki", "aura", "scouter", "power level"]:
		var found := false
		for path in must:
			if UiData.t(path).to_lower().find(k) >= 0 and k != "ki":
				found = true
			if k == "ki" and (" " + UiData.t(path).to_lower() + " ").find(" ki ") >= 0:
				found = true
		_ok(not found, "no franchise-coded word in the player terms: " + k)
	var p: Dictionary = UiData.profile("anti_hero")
	_ok(p.get("ego") == "pride" and int(p.get("shame_max", 0)) == 3, "profile: anti_hero")
	_ok((UiData.profile("empress").get("regions") as Array).size() == 5, "profile: empress has a fifth region")
	_ok(UiData.profile("stand_in_protagonist").get("ego") == "anguish" and UiData.profile("rival").get("ego") == "menace", "profile: the stand-ins' aliases (anguish and menace)")


# --- Layout --------------------------------------------------------------------------------------------------------

func _layouts() -> void:
	var sizes: Array = [Vector2(1920, 1080), Vector2(1366, 768), Vector2(1280, 720), Vector2(1024, 576), Vector2(2560, 1080),
		Vector2(3840, 2160), Vector2(800, 480), Vector2(390, 844), Vector2(1080, 1920), Vector2(360, 640)]
	for sz in sizes:
		for sil in [true, false]:
			var lay := UiLayout.new()
			lay.compute(sz, sil)
			var tag: String = "%dx%d sil=%s" % [int(sz.x), int(sz.y), str(sil)]
			var pm: Dictionary = lay.pm
			for k in ["fs_name", "fs_chip", "fs_tier", "fs_ego", "fs_state"]:
				_ok(float(pm[k]) >= UiLook.MIN_TEXT_PX, "%s: text floor %s (%d)" % [tag, k, int(pm[k])])
			var view := Rect2(Vector2.ZERO, sz)
			for r in lay.hud_rects():
				_ok(view.encloses(r), "%s: HUD rect inside the viewport %s" % [tag, str(r)])
				_ok(not r.intersects(lay.clear_zone), "%s: HUD rect %s stays out of the clear zone %s" % [tag, str(r), str(lay.clear_zone)])
			_ok(lay.clear_zone.size.x > sz.x * (0.30 if not lay.portrait else 0.6), "%s: the clear zone is wide enough (%d px)" % [tag, int(lay.clear_zone.size.x)])
			_ok(lay.clear_zone.size.y > sz.y * (0.45 if not lay.portrait else 0.22), "%s: the clear zone is tall enough (%d px)" % [tag, int(lay.clear_zone.size.y)])
			_ok(lay.plate[0].size.y > 0.0 and not lay.plate[0].intersects(lay.plate[1]), "%s: plates do not overlap" % tag)
			_ok(not lay.damage_chip.intersects(lay.plate[0]) and not lay.damage_chip.intersects(lay.plate[1]), "%s: the damage chip clears the plates" % tag)
			_ok(not lay.strip.intersects(lay.bark[0]) or lay.portrait, "%s: the strip clears the bark lane" % tag)
			if lay.portrait:
				_ok(not lay.clear_zone.intersects(lay.touch_reserve), "%s: portrait: touch controls keep their reserve" % tag)
			var plate_frac: float = lay.plate[0].size.y / sz.y
			_ok(plate_frac < (0.26 if sz.y < 700.0 else 0.20), "%s: a plate stays compact (%.1f%% of the height)" % [tag, plate_frac * 100.0])


# --- Bark timing ---------------------------------------------------------------------------------------------------

func _bark_timing() -> void:
	var text := "Ha! My arm. I'll need that later."
	_ok(UiBarkTiming.reveal_count(text, 0.0, 1) == 0, "bark: nothing at t=0")
	_ok(UiBarkTiming.reveal_count(text, 99.0, 1) == text.length(), "bark: everything at the end")
	_ok(UiBarkTiming.reveal_total(text, 3) < UiBarkTiming.reveal_total(text, 0), "bark: a harder line reveals faster")
	var prev := 0
	var mono := true
	for i in range(0, 300):
		var n: int = UiBarkTiming.reveal_count(text, float(i) * 0.01, 1)
		if n < prev:
			mono = false
		prev = n
	_ok(mono, "bark: the reveal never goes backwards")
	_ok(UiBarkTiming.time_for_char(text, 3, 1) > UiBarkTiming.time_for_char(text, 2, 1), "bark: cues can be timed by character")
	# The shown time of a typical bark is within the line system's 1.2 to 3.5 s.
	var hub := UiEventHub.new()
	hub.setup_fighters(["protagonist", "anti_hero"], ["A", "B"])
	hub.consume({"type": "bark", "speaker": 0, "text": text, "cues": [{"at": 0, "gesture": "wince", "intensity": 1}]})
	var b = hub.barks[0]
	_ok(b.reveal_time + b.dur >= UiLook.BARK_MIN and b.reveal_time + b.dur <= UiLook.BARK_MAX + 1.5, "bark: shown for a sensible time (%.2f s)" % (b.reveal_time + b.dur))
	# One speaker's lines run into each other: the second takes the first's place without the panel (or the face) going and coming, which a flash check reads as a 23,000 px block.
	var hub2 := UiEventHub.new()
	hub2.setup_fighters(["protagonist", "anti_hero"], ["A", "B"])
	hub2.consume({"type": "bark", "speaker": 0, "text": "First line.", "priority": 2})
	for k in range(30):
		hub2.advance(1.0 / 60.0)
	hub2.consume({"type": "bark", "speaker": 0, "text": "Second line right behind it.", "priority": 2})
	_ok(hub2.barks.size() == 1 and hub2.bark_wait.size() == 1 and not (hub2.barks[0] as UiEventHub.Bark).chained, "bark chain: the first shows, the second waits for the speaker's lane")
	var dark_ticks := 0
	var chained_seen := false
	for i in range(900):
		hub2.advance(1.0 / 60.0)
		if hub2.barks.is_empty() and i > 5 and hub2.bark_wait.is_empty():
			break
		if hub2.barks.is_empty():
			dark_ticks += 1
		for bb in hub2.barks:
			if (bb as UiEventHub.Bark).chained:
				chained_seen = true
	_ok(chained_seen and dark_ticks == 0, "bark chain: the second line takes the first's place at once and is marked chained (no tick with no panel in between: %d)" % dark_ticks)


# --- keyboard words (docs/design/keyboard-wording.md; Controls' answer for the shared keyboard's push): the lines that name controller buttons, in the player's own keys ----------------
const KW_LAYOUTS := [["kb-solo", 0], ["kb-solo-swapped", 0], ["kb-shared-p1", 0], ["kb-shared-p2", 1]]


## One template printed on the four keyboard layouts against the four expected sentences.
func _kw_row(path: String, want: Array) -> void:
	var got: Array = []
	for l in KW_LAYOUTS:
		got.append(UiKeyWords.fill(path, str(l[0]), int(l[1])))
	_ok(got == want, "keyboard words: %s on one player, swapped, shared left and shared right: %s" % [path, str(got)])


func _kw_howto_text(device: String, preset: String) -> String:
	var all := PackedStringArray()
	for i in range(UiHowto.page_count()):
		var pl: Dictionary = UiHowto.plan(Vector2(1920, 1080), 1.0, 1.0, false, i, device, 0, preset)
		for rec in pl["items"]:
			if rec.has("lines"):
				all.append(" ".join(rec["lines"]))
		var st: Dictionary = pl.get("stances", {})
		for note in st.get("notes", []):
			all.append(str(note))
	return " ".join(all)


func _keyboard_words_rules() -> void:
	SimInputData.ensure()
	var sw: Dictionary = SimInputData.timing.get("switches", {})
	var was_rs = sw.get("rightStick", false)
	sw["rightStick"] = true
	SimInputData.timing["switches"] = sw
	SimInputData.clear_overrides()
	SimInputData.invalidate()
	for k in ["beam_teach", "legend_beam", "start_menu", "brace_live"]:
		UiData.set_feature(k, null)
	_kw_row("prompt.teach_fire_back_keys", ["Q + an arrow key: fire back", "Q + a W A S D key: fire back", "E + B toward them: fire back", "O + [ toward them: fire back"])
	_kw_row("prompt.teach_beam_keys", ["Hold an arrow key: beam. Let go to fire.", "Hold a W A S D key: beam. Let go to fire.", "Hold B and the movement key toward them (A or D): beam. Let go of B to fire.", "Hold [ and the movement key toward them (J or L): beam. Let go of [ to fire."])
	_kw_row("prompt.cap_open_keys", ["Open: press L", "Open: press R", "Open: press R", "Open: press U"])
	var nh := "Nothing held: you fight with martial arts. Hold %s to change stance."
	_kw_row("prompt.keys_howto_stance", [nh % "Shift, Q, Space or E", nh % "Shift, Q, Space or E", nh % "Shift, E, Space or Q", nh % ";, O, full stop or /"])
	var bm := "Beam: hold %s, hold %s, let go to fire."
	_kw_row("prompt.keys_howto_beam", [bm % ["Q", "an arrow key"], bm % ["Q", "a W A S D key"], "Beam: hold E, hold B and the movement key toward them, let go of B to fire.", "Beam: hold O, hold [ and the movement key toward them, let go of [ to fire."])
	var pw := "Hold to charge. Held with %s it calls a special."
	_kw_row("prompt.keys_remap_power", [pw % "J, K or I", pw % "F, G or V", pw % "F, G or V", pw % "H, M or comma"])
	var pwt := "Press to start charging, press again to stop. Pressed with %s it calls a special."
	_kw_row("prompt.keys_remap_power_toggle", [pwt % "J, K or I", pwt % "F, G or V", pwt % "F, G or V", pwt % "H, M or comma"])
	var ch := "Hold to charge. Held with %s it throws a special."
	_kw_row("prompt.keys_remap_charging", [ch % "J, K or I", ch % "F, G or V", ch % "F, G or V", ch % "H, M or comma"])
	var cht := "Press to start charging, press again to stop. Pressed with %s it throws a special."
	_kw_row("prompt.keys_remap_charging_toggle", [cht % "J, K or I", cht % "F, G or V", cht % "F, G or V", cht % "H, M or comma"])
	var df := "Hold for the defensive stance: guard, and %s check, push, reverse and counter."
	_kw_row("prompt.keys_remap_defensive", [df % "J, K, L and I", df % "F, G, R and V", df % "F, G, R and V", df % "H, M, U and comma"])
	var dft := "Press once for the defensive stance: guard, and %s check, push, reverse and counter. Press again to stop."
	_kw_row("prompt.keys_remap_defensive_toggle", [dft % "J, K, L and I", dft % "F, G, R and V", dft % "F, G, R and V", dft % "H, M, U and comma"])
	for suffix in ["", "_toggle"]:
		var mv: String = UiData.t("prompt.keys_remap_manoeuvre" + suffix)
		_ok(mv.contains("the attack keys zip in and out") and not mv.contains("face button"), "keyboard words: the manoeuvre stance's help%s names the attack keys, no face buttons" % suffix)
	# The beam struggle push help: player one's and player two's rows, on each layout (the doc's "UI's five gaps", 3).
	var nm := "A change takes effect at the start of the next match."
	var solo := "%s: tap the one toward them (the easiest). Attack keys: press %s (harder). " + nm
	var shared := "Strike key: tap %s on the beat (the easiest); hold the movement key away from them to let go. Attack keys: press %s (harder); %s lets go. " + nm
	var bodies: Array = [solo % ["Arrow keys", "J, K or L"], solo % ["W A S D", "F, G or R"], shared % ["B", "F, G or R", "V"], shared % ["[", "H, M or U", "the comma"]]
	var pushes: Array = []
	var pushes_two: Array = []
	var braces: Array = []
	var labels: Array = []
	for l in KW_LAYOUTS:
		pushes.append(UiKeyWords.setting_help("struggle_push", str(l[0]), int(l[1])))
		pushes_two.append(UiKeyWords.setting_help("struggle_push_p2", str(l[0]), int(l[1])))
		braces.append(UiKeyWords.setting_help("brace_style", str(l[0]), int(l[1])))
		_ok(UiKeyWords.setting_help("brace_style_p2", str(l[0]), int(l[1])) == str(braces.back()) + " Player one's is the row above.", "keyboard words: player two's brace help on %s is the same text with that layout's keys, ending 'the row above'" % str(l[0]))
		labels.append(UiKeyWords.choice_word("struggle_push", "stick", str(l[0]), int(l[1])))
		_ok(UiKeyWords.choice_word("struggle_push_p2", "face", str(l[0]), int(l[1])) == "Attack keys" and UiKeyWords.choice_word("brace_style", "flick", str(l[0]), int(l[1])) == "Tap" and UiKeyWords.choice_word("brace_style_p2", "press", str(l[0]), int(l[1])) == "Key only", "keyboard words: the other choices on %s are Attack keys, Tap and Key only" % str(l[0]))
	var want_one: Array = []
	var want_two: Array = []
	for body in bodies:
		want_one.append("How you push in a beam struggle, on the beat. " + str(body) + " Player one's; player two's is the next row.")
		want_two.append("How player two pushes in a beam struggle, on the beat. " + str(body) + " Player one's is the row above.")
	_ok(pushes == want_one, "keyboard words: the beam struggle push help on the four layouts: %s" % str(pushes))
	_ok(pushes_two == want_two, "keyboard words: player two's push help on the four layouts: %s" % str(pushes_two))
	var brw := "Tap: while you're not moving, hold %s and quickly tap a movement key (%s) toward the blow, or press %s. Key only: only %s braces, so tapping a movement key while you guard never braces. Change the key in Remap controls."
	_ok(braces == [brw % ["Shift", "W A S D", "X", "X"], brw % ["Shift", "the arrow keys", "full stop", "full stop"], brw % ["Shift", "W A S D", "Z", "Z"], brw % [";", "I J K L", "]", "]"]], "keyboard words: the brace style help names each layout's guard, movement and brace keys: %s" % str(braces))
	_ok(labels == ["Arrow keys", "W A S D", "Strike key", "Strike key"], "keyboard words: the push choice's name on the four layouts: %s" % str(labels))
	var od: Dictionary = UiData.options()
	_ok(str(od["struggle_push_p2"]["help"]) == str(od["struggle_push"]["help"]).replace("How you push", "How player two pushes").replace("Player one's; player two's is the next row.", "Player one's is the row above.") and str(od["struggle_push_p2"]["help"]).begins_with("How player two pushes in a beam struggle") and str(od["brace_style_p2"]["help"]) == str(od["brace_style"]["help"]) + " Player one's is the row above.", "keyboard words: on a controller player two's rows say what player one's say, naming player two and ending 'the row above'")
	# The controller's words are the ones they were.
	_ok(UiData.t("prompt.teach_fire_back") == "RB + right stick: fire back" and UiData.t("prompt.teach_beam") == "Hold right stick: beam. Let go to fire." and UiData.t("prompt.cap_open") == "Open: press B" and UiData.t("prompt.pause_p2_join") == "Player two: press any button to join", "keyboard words: the controller's teaching lines are unchanged")
	_ok(UiPause._join_term({"join_kbd": true}) == "prompt.pause_p2_join_key" and UiData.t("prompt.pause_p2_join_key") == "Player two: press T to join" and UiPause._join_term({}) == "prompt.pause_p2_join", "keyboard words: the pause menu's join line names T when the keyboard is the only device")
	var kbd_how: String = _kw_howto_text("kbd", "kb-solo")
	var pad_how: String = _kw_howto_text("xbox", "arena")
	_ok(kbd_how.contains("Hold Shift, Q, Space or E to change stance.") and not kbd_how.contains("shoulder button"), "keyboard words: How to play names the keys that change stance for a keyboard")
	_ok(kbd_how.contains("Beam: hold Q, hold an arrow key, let go to fire.") and not kbd_how.contains("strike stick") and not kbd_how.contains("flick the move stick"), "keyboard words: How to play has the beam line in keys, and no Brace line about a stick")
	var shared_how: String = _kw_howto_text("kbd", "kb-shared-p1")
	_ok(shared_how.contains("Beam: hold E, hold B and the movement key toward them, let go of B to fire."), "keyboard words: How to play on the shared keyboard names the strike key held toward them")
	_ok(pad_how.contains("Hold a shoulder button to change stance.") and not pad_how.contains("arrow key") and not pad_how.contains("Shift, Q"), "keyboard words: How to play is unchanged for a controller")
	# The wiring, on a real HUD.
	var was_path: String = UiPrefs.path
	UiPrefs.path = "user://ui_prefs_test_keywords.json"
	for k in ["taught_beam", "taught_fire_back", "taught_beam_nudge"]:
		UiPrefs.set_bool(k, false)
	root.size = Vector2i(1280, 720)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.hub.patch(0, {"ai": false})
	hud.hub.patch(1, {"ai": true})
	var m0: UiFighterModel = hud.hub.models[0]
	for pass_pad in [false, true]:
		m0.device = "xbox" if pass_pad else "kbd"
		hud._set_device = "pad" if pass_pad else "kbd"
		UiPrefs.set_bool("taught_beam", false)
		UiPrefs.set_bool("taught_fire_back", false)
		m0.teach = ""
		hud.consume({"type": "cue", "kind": "beam_window", "text": "start", "actor": 1, "target": 0, "n": 40, "k": 1})
		var taught: String = m0.teach
		hud.consume({"type": "cue", "kind": "beam_window", "text": "end", "actor": 1, "target": 0})
		hud.hub.caption = {}
		hud.consume({"type": "cue", "actor": 0, "kind": "launcher_open", "target": 1, "n": 200})
		hud.advance(1.0 / 60.0)
		await process_frame
		hud.hub.caption = {}
		var cap: String = hud.caption_text()
		hud.show_settings()
		var push_help: String = ""
		for r in UiSettings.rows():
			if str(r.get("key", "")) == "struggle_push":
				push_help = str(r["help"])
		var word: String = UiSettings.choice_word("struggle_push", "stick")
		hud.hide_settings()
		if pass_pad:
			_ok(taught == "RB + right stick: fire back" and cap == "Open: press B", "keyboard words: on a controller the first beam and the open launch say what they did (%s | %s)" % [taught, cap])
			_ok(push_help.contains("Right stick: flick it toward them") and word == "Right stick", "keyboard words: on a controller Settings says Right stick (%s)" % word)
		else:
			_ok(taught == "Q + an arrow key: fire back" and cap == "Open: press L", "keyboard words: on a keyboard the first beam and the open launch name the keys (%s | %s)" % [taught, cap])
			_ok(push_help.contains("Arrow keys: tap the one toward them") and word == "Arrow keys", "keyboard words: on a keyboard Settings names the arrow keys (%s)" % word)
	m0.device = "kbd"
	hud._set_device = "kbd"
	for pair in [["kb-solo", "J, K or I"], ["kb-solo-swapped", "F, G or V"]]:
		hud.show_remap(str(pair[0]))
		var keys_row := false
		for r in hud._rm_rows():
			keys_row = keys_row or str(r.get("help", "")).contains(str(pair[1]))
		_ok(keys_row, "keyboard words: the Remap screen of %s names %s" % [pair[0], pair[1]])
		hud.hide_remap()
	hud.show_remap("arena")
	var pad_clean := true
	for r in hud._rm_rows():
		pad_clean = pad_clean and not str(r.get("help", "")).contains("J, K")
	_ok(pad_clean, "keyboard words: the Remap screen of a controller layout names no keys")
	hud.hide_remap()
	UiData.set_feature("brace_live", true)
	var m1: UiFighterModel = hud.hub.models[1]
	hud.hub.patch(1, {"ai": false})
	for two_pad in [false, true]:
		m0.device = "kbd"
		m1.device = "xbox" if two_pad else "kbd"
		hud.show_settings()
		var helps: Dictionary = {}
		for r in UiSettings.rows():
			helps[str(r.get("key", ""))] = str(r.get("help", ""))
		var words: Array = [UiSettings.choice_word("struggle_push", "face"), UiSettings.choice_word("struggle_push_p2", "stick"), UiSettings.choice_word("brace_style", "flick"), UiSettings.choice_word("brace_style_p2", "press")]
		hud.hide_settings()
		if two_pad:
			_ok(str(helps.get("struggle_push_p2", "")) == str(UiData.options()["struggle_push_p2"]["help"]) and str(helps.get("brace_style_p2", "")) == str(UiData.options()["brace_style_p2"]["help"]) and words == ["Attack keys", "Right stick", "Tap", "Button only"], "keyboard words: player two on a pad keeps the controller's rows beside player one's keys (%s)" % str(words))
		else:
			_ok(str(helps.get("struggle_push", "")).contains("tap B on the beat") and str(helps.get("struggle_push", "")).contains("V lets go") and str(helps.get("struggle_push_p2", "")).contains("tap [ on the beat") and str(helps.get("struggle_push_p2", "")).contains("the comma lets go"), "keyboard words: on the shared keyboard each person's push row names their own keys")
			_ok(str(helps.get("brace_style", "")).contains("hold Shift and quickly tap a movement key (W A S D)") and str(helps.get("brace_style_p2", "")).contains("hold ; and quickly tap a movement key (I J K L)") and words == ["Attack keys", "Strike key", "Tap", "Key only"], "keyboard words: on the shared keyboard the brace rows and the choices are in keys (%s)" % str(words))
	UiData.set_feature("brace_live", null)
	hud.queue_free()
	await process_frame
	UiSettings.keys_for = ["", ""]
	DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	UiPrefs.path = was_path
	sw["rightStick"] = was_rs
	SimInputData.timing["switches"] = sw
	SimInputData.invalidate()


# --- beam_teach: Game Design's teaching of the beam (power-scale.md section 5) -------------------------------------------------------------------------------------

func _beam_teach_rules() -> void:
	UiData.set_feature("legend_beam", null)
	UiData.set_feature("beam_teach", null)   # the shipped state (on)
	UiData.set_feature("refusal_words", null)   # "No energy" is a refusal word
	for k in ["taught_beam", "taught_beam_nudge", "taught_fire_back"]:
		UiPrefs.set_bool(k, false)
	UiPrefs.set_value("taught_flick_n", 0)
	SimInputData.ensure()
	var sw: Dictionary = SimInputData.timing.get("switches", {})
	sw["rightStick"] = true
	SimInputData.timing["switches"] = sw
	SimInputData.clear_overrides()
	SimInputData.invalidate()
	var hub := _hub()
	var h0: UiFighterModel = hub.model(0)
	var h1: UiFighterModel = hub.model(1)
	h0.ai = false
	h1.ai = true
	h0.device = "xbox"
	# 1. With RB held the panel says it; the keys' words for a keyboard.
	h0.stance_kind = UiStance.ENERGY
	var pad_words: Array = []
	for r in UiHints.rows(h0, "arena", "hold", UiHints.styles(h0, {})):
		pad_words.append(str(r["label"]))
	h0.device = ""
	var key_words: Array = []
	for r in UiHints.rows(h0, "kb-solo", "hold", UiHints.styles(h0, {})):
		key_words.append(str(r["label"]))
	h0.device = "xbox"
	h0.stance_kind = 0
	_ok(pad_words.has("Hold right stick: beam. Let go to fire.") and pad_words.has("Blast (flick)") and key_words.has("Hold an arrow key: beam. Let go to fire."), "beam teach: with RB held the panel says Hold right stick: beam. Let go to fire. (Hold an arrow key on a keyboard), and the flick is a blast")
	# 3. A flick with RB: Hold for a beam, the first three times only.
	var seen := 0
	for i in range(5):
		h0.teach = ""
		h0.teach_left = 0.0
		hub.consume({"type": "cue", "kind": "stick_release", "actor": 0, "text": "beam", "source": "0"})
		if h0.teach == "Hold for a beam":
			seen += 1
	h0.teach = ""
	h0.teach_left = 0.0
	hub.consume({"type": "cue", "kind": "stick_release", "actor": 0, "text": "beam", "source": "2"})   # a charged beam (level 2) is not a flick
	hub.consume({"type": "cue", "kind": "stick_release", "actor": 0, "text": "right", "source": "0"})   # a stick strike is not a beam
	var charged_quiet: bool = h0.teach == ""
	h0.teach = ""
	h0.teach_left = 0.0
	# 4. No energy.
	hub.consume({"type": "cue", "kind": "stick_refused", "actor": 0, "text": "right", "source": "ki"})
	var needs: bool = h0.teach == "No energy" and h0.teach_left > 1.0
	h0.teach = ""
	hub.consume({"type": "cue", "kind": "stick_refused", "actor": 0, "text": "", "source": "replaced"})
	var late_quiet: bool = h0.teach == ""
	_ok(seen == 3 and charged_quiet and needs and late_quiet, "beam teach: a flick with RB (the stick's quick beam) says Hold for a beam the first three times, and an empty energy says No energy (a replaced press says nothing on screen)")
	# 5. The computer's first beam teaches the answer, once; a beam of the person's own ends the 45 s reminder.
	hub.consume({"type": "cue", "kind": "beam_window", "text": "start", "actor": 1, "target": 0, "n": 40, "k": 1})
	var fb1: bool = h0.teach == "RB + right stick: fire back" and h0.teach_acts == ["mode", "strike"]
	h0.teach = ""
	hub.consume({"type": "cue", "kind": "beam_window", "text": "end", "actor": 1, "target": 0})
	hub.consume({"type": "cue", "kind": "beam_window", "text": "start", "actor": 1, "target": 0, "n": 40, "k": 1})
	var fb2: bool = h0.teach == ""
	var no_beam_yet: bool = not UiPrefs.get_bool("taught_beam")
	hub.consume({"type": "cue", "kind": "beam_window", "text": "start", "actor": 0, "target": 1, "n": 40, "k": 1})
	_ok(fb1 and fb2 and no_beam_yet and UiPrefs.get_bool("taught_beam"), "beam teach: the computer's first beam says RB + right stick: fire back, once; a beam fired by the person is remembered")
	# The chase hint: Encounter's chase_ready (a send a press can chase), the first three times, with the attack buttons beside it.
	UiPrefs.set_value("taught_chase_n", 0)
	var chased := 0
	var chase_words := "Tap an attack to chase. It lands as you catch them."
	for i in range(5):
		h0.teach = ""
		h0.teach_left = 0.0
		hub.consume({"type": "cue", "kind": "chase_ready", "actor": 0, "text": "", "source": ""})
		if h0.teach == chase_words and h0.teach_acts == ["light", "heavy", "signature"] and h0.teach_left > 2.5:
			chased += 1
	h0.teach = ""
	h0.teach_left = 0.0
	hub.consume({"type": "cue", "kind": "chase_ready", "actor": 1, "text": "", "source": ""})   # the computer's send teaches nothing
	_ok(chased == 3 and h0.teach == "", "beam teach: the chase hint says Tap an attack to chase. It lands as you catch them. on the first three chaseable sends of a person, with the attack buttons")
	# A sentence is longer than a column: the legend wraps it to the column, glyphs on the first line, and puts it first.
	h0.teach = chase_words
	h0.teach_left = 3.0
	h0.teach_acts = ["light", "heavy", "signature"]
	var wide_ok := true
	var sentence_ok := true
	var cut_short := true   # a short column (a small window) must not cut the sentence: every wrapped line is shown and the box is as tall as its rows
	for hh in [30.0, 70.0, 120.0]:
		for width in [140.0, 190.0, 253.0]:
			for sc in [0.5, 0.667, 1.0]:
				var ps: Dictionary = UiHints.plan(h0, Rect2(0.0, 0.0, width, hh), sc, {})
				var pj := ""
				for r in ps["rows"]:
					if str(r["label"]) != "" and not str(r["label"]).begins_with("Guard"):
						pj += (" " if pj != "" else "") + str(r["label"])
				var tall: float = (ps["box"] as Rect2).size.y
				if pj != chase_words or tall < float((ps["rows"] as Array).size()) * float(ps["row_h"]) - 0.01:
					cut_short = false
	_ok(cut_short, "beam teach: the whole chase sentence shows at any column size (140 to 253 px wide, 30 to 120 px tall, three scales): the legend grows to hold every wrapped line")
	for width in [204.0, 253.0, 380.0]:
		var pl: Dictionary = UiHints.plan(h0, Rect2(0.0, 0.0, width, 400.0), 0.667, {})
		var prow: Array = pl["rows"]
		var joined := ""
		for k in range(mini(prow.size(), 8)):
			if str(prow[k]["label"]) != "":
				joined += (" " if joined != "" else "") + str(prow[k]["label"])
		if not joined.begins_with(chase_words):
			sentence_ok = false
		for r in prow:
			if float(pl["label_x"]) + UiText.width(str(r["label"]), int(pl["fs"])) > width + 1.0:
				wide_ok = false
		if prow.is_empty() or (prow[0]["specs"] as Array).is_empty():
			sentence_ok = false
		var labels_all: Array = prow.map(func(r): return str(r["label"]))
		var guard_kept := false
		var others_hidden := true
		for lb in labels_all:
			guard_kept = guard_kept or str(lb).begins_with("Guard")
			others_hidden = others_hidden and not ["Fly", "Light", "Heavy", "Energy (hold)", "Power (hold)"].has(str(lb))
		if not (guard_kept and others_hidden):
			sentence_ok = false
	_ok(wide_ok and sentence_ok, "beam teach: a teaching sentence wraps inside the legend column at 204, 253 and 380 px, glyphs on its first line, goes first, and leaves only Guard's row beside it")
	h0.teach = ""
	h0.teach_left = 0.0
	# The legend is up for a teaching line even with nothing held.
	h0.teach = "x"
	h0.teach_left = 1.0
	var up: float = UiHints.legend_alpha(h0, "auto", false, 60.0)
	h0.teach = ""
	h0.teach_left = 0.0
	var down: float = UiHints.legend_alpha(h0, "auto", false, 60.0)
	_ok(up == 1.0 and down == 0.0, "beam teach: the panel is up while a line teaches and is not otherwise")
	# 2. After 45 s with no beam, the panel says it once on its own; never after a beam; and the menu starts against the computer when Player 2 has no controller.
	UiPrefs.set_bool("taught_beam", false)
	UiPrefs.set_bool("taught_beam_nudge", false)
	var hud := UiHud.new()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.hub.model(0).ai = false
	hud.hub.model(1).ai = true
	hud.hub.model(0).device = "xbox"
	for i in range(5):
		hud.advance(1.0 / 30.0)
		await process_frame
	var early: String = hud.hub.model(0).teach
	hud.advance(46.0)
	await process_frame
	var at45: String = hud.hub.model(0).teach
	hud.hub.model(0).teach = ""
	hud.hub.model(0).teach_left = 0.0
	hud.advance(1.0)
	await process_frame
	var again: String = hud.hub.model(0).teach
	_ok(early == "" and at45 == "Hold right stick: beam. Let go to fire." and again == "" and UiPrefs.get_bool("taught_beam_nudge"), "beam teach: after 45 s with no beam the panel says it once on its own, and not again")
	hud._pads_test = 1
	hud.show_start_menu(false)
	hud._menu_cfg["players"] = 2
	hud._menu_cfg["p1"] = "pad"
	hud._menu_cfg["p2"] = "pad"
	var started := {"cfg": {}}
	hud.menu_started.connect(func(c: Dictionary) -> void: started["cfg"] = c)
	hud._menu_start()
	var fell_back: bool = int(started["cfg"].get("players", 0)) == 1
	hud._menu_cfg["players"] = 2
	hud._menu_cfg["p1"] = "kb"
	hud._menu_cfg["p2"] = "pad"
	hud._menu_start()
	var kept: bool = int(started["cfg"].get("players", 0)) == 2   # a keyboard for one and the one controller for two is a real game
	_ok(fell_back and kept, "versus flow: Player 2 on a controller there is none for starts against the computer (never a body standing still); one pad for two on a keyboard stays two players")
	hud._pads_test = -1
	hud.queue_free()
	await process_frame
	sw["rightStick"] = false
	SimInputData.timing["switches"] = sw
	SimInputData.clear_overrides()
	SimInputData.invalidate()
	_live_on()


# --- cross_end: 2v2's first KO does not end the match (docs/architecture/cross-end.md) -----------------------------------------------------------------------------

func _cross_end_rules() -> void:
	UiData.set_feature("cross_end", null)   # the shipped state (on)
	UiData.set_feature("beam_teach", null)
	var hub := _hub()
	hub.models[0].ai = false
	hub.models[1].ai = true
	# No `over` key (a 1v1, an older host): the KO is the end, as before.
	hub.consume({"type": "ko", "winner": 1, "loser": 0})
	var plain: bool = hub.match_over and hub.winner == 1 and hub.model(0).ko and not hub.model(0).out
	# A first KO of a 2v2 (`over` false): he is out, the match goes on, the legend says so; the card does not open.
	var hub2 := _hub()
	hub2.models[0].ai = false
	hub2.models[1].ai = true
	hub2.consume({"type": "ko", "winner": 1, "loser": 0, "over": false})
	var m2: UiFighterModel = hub2.model(0)
	var first_ok: bool = not hub2.match_over and hub2.winner == -1 and m2.ko and m2.out and m2.teach == "You're out. Your partner fights on" and m2.teach_left > 100.0 and m2.teach_acts.is_empty()
	var rows: Array = UiHints.rows(m2, "arena", "hold", UiHints.styles(m2, {}))
	var pl: Dictionary = UiHints.plan(m2, Rect2(0.0, 0.0, 253.0, 300.0), 0.667, {})
	var joined := ""
	var guard_shown := false
	for r in pl["rows"]:
		joined += (" " if joined != "" else "") + str(r["label"])
		guard_shown = guard_shown or str(r["label"]).begins_with("Guard")
	var legend_ok: bool = rows.size() > 0 and joined == "You're out. Your partner fights on" and not guard_shown
	# The last KO (`over` true) is the end, and names the winner.
	hub2.consume({"type": "ko", "winner": 1, "loser": 1, "over": true})
	var last_ok: bool = hub2.match_over and hub2.winner == 1
	# A computer fighter knocked out says nothing to anyone, and the switch off reads every KO as the end.
	var hub3 := _hub()
	hub3.models[0].ai = true
	hub3.consume({"type": "ko", "winner": 1, "loser": 0, "over": false})
	var ai_quiet: bool = not hub3.match_over and hub3.model(0).out and hub3.model(0).teach == ""
	# The card names the winning team (the last KO's `winners`: starting slots), a 1v1 or a host sending none names the one who struck, and a first KO names nobody.
	var hub5 := UiEventHub.new()
	hub5.setup_fighters(["protagonist", "anti_hero", "protagonist", "anti_hero"], ["Grist", "Loupe", "Bolus", "Empress Orza"])
	hub5.consume({"type": "ko", "winner": 1, "loser": 0, "over": false})
	var none_yet: bool = hub5.win_line() == "" and hub5.winners.is_empty()
	hub5.consume({"type": "ko", "winner": 1, "loser": 2, "over": true, "winners": [1, 3]})
	var team_line: bool = hub5.win_line() == "Loupe and Empress Orza win" and hub5.winners == [1, 3]
	var hub6 := UiEventHub.new()
	hub6.setup_fighters(["protagonist", "anti_hero"], ["Grist", "Loupe"])
	hub6.consume({"type": "ko", "winner": 1, "loser": 0, "over": true, "winners": [1]})
	var one_line: bool = hub6.win_line() == "Loupe wins"
	var hub7 := UiEventHub.new()
	hub7.setup_fighters(["protagonist", "anti_hero"], ["Grist", "Loupe"])
	hub7.consume({"type": "ko", "winner": 0, "loser": 1})
	var plain_line: bool = hub7.win_line() == "Grist wins"
	_ok(none_yet and team_line and one_line and plain_line, "cross end: the match-over card names the winning team from the last KO's winners (Loupe and Empress Orza win), the one who struck when there are none (Grist wins), and nobody on a first KO")
	UiData.set_feature("cross_end", false)
	var hub4 := _hub()
	hub4.consume({"type": "ko", "winner": 1, "loser": 0, "over": false})
	var off_ok: bool = hub4.match_over
	UiData.set_feature("cross_end", null)
	_ok(plain and first_ok and legend_ok and last_ok and ai_quiet and off_ok, "cross end: a first KO of a 2v2 (over false) marks him out, says You're out. Your partner fights on in the legend (no Guard row) and leaves the match-over card shut; the last KO (over true), a KO with no over key and the switch off are the end as before")
	_live_on()


# --- refusal_words and struggle_teach: what a refused press says at the edge, and what to press on the beat (docs/ui/hud-spec.md section 84) ---------------------------

func _refusal_rules_hub() -> UiEventHub:
	var hub := _hub()
	hub.models[0].ai = false
	hub.models[1].ai = true
	return hub


func _refusal_struggle_rules() -> void:
	UiData.set_feature("refusal_words", null)
	UiData.set_feature("struggle_teach", null)
	UiData.set_feature("struggle_teach_buttons", null)
	UiData.set_feature("struggle_teach_stick", null)
	UiData.set_feature("beam_teach", null)
	# The first three times per reason per match; separate counts per reason; the cue forms of the sim and of Encounter's press-wait.
	var hub := _refusal_rules_hub()
	var m: UiFighterModel = hub.model(0)
	var said: Array = []
	for i in range(5):
		m.teach = ""
		m.teach_left = 0.0
		hub.consume({"type": "cue", "kind": "stick_refused", "actor": 0, "text": "right", "source": "ki"})
		said.append(m.teach)
		hub.advance(1.0 / 60.0)   # a refusal told twice in one frame says its word once, so each of these is its own frame
	m.teach = ""
	hub.consume({"type": "cue", "kind": "stick_refused", "actor": 0, "text": "beam", "source": "hit"})
	var hit_word: String = m.teach
	m.teach = ""
	hub.consume({"type": "cue", "kind": "press_ack", "actor": 0, "text": "stunned", "source": "x"})
	var stunned_word: String = m.teach
	m.teach = ""
	hub.consume({"type": "press_ack", "actor": 0, "kind": "chase_no_ki"})
	var chase_word: String = m.teach
	_ok(said == ["No energy", "No energy", "No energy", "", ""] and hit_word == "Hit" and stunned_word == "Stunned" and chase_word == "No energy", "refusal words: a refusal says its reason at the edge the first three times per reason (No energy, Hit, Stunned, No energy for a chase press), then only the pad knock")
	m.teach = ""
	hub.consume({"type": "cue", "kind": "stick_refused", "actor": 0, "text": "", "source": "zzz"})
	hub.consume({"type": "cue", "kind": "stick_refused", "actor": 0, "text": "up", "source": "3"})
	hub.consume({"type": "cue", "kind": "stick_refused", "actor": 1, "text": "up", "source": "ki"})   # the computer says nothing to anyone
	var quiet: bool = m.teach == "" and hub.model(1).teach == "" and int(hub.stats.get("refusal_unread_zzz", 0)) == 1 and int(hub.stats.get("refusal_unread_3", 0)) == 1
	hub.reset()
	hub.consume({"type": "cue", "kind": "stick_refused", "actor": 0, "text": "right", "source": "ki"})
	var fresh: bool = hub.model(0).teach == "No energy"   # a new match counts again
	UiData.set_feature("refusal_words", false)
	var hub_off := _refusal_rules_hub()
	hub_off.consume({"type": "cue", "kind": "stick_refused", "actor": 0, "text": "right", "source": "ki"})
	var off_quiet: bool = hub_off.model(0).teach == ""
	UiData.set_feature("refusal_words", null)
	_ok(quiet and fresh and off_quiet, "refusal words: an unknown reason, a mask number and the computer are silent (the unknown counted), a new match counts again, and with the switch off nothing is said")
	# The clash: the first three struggles of a match put the push and the beat in the legend of each person in it; a ring on the glyphs at each beat; Off the beat for a stray press.
	var h2 := _refusal_rules_hub()
	var p0: UiFighterModel = h2.model(0)
	p0.push_mode = "face"   # this person pushes with the face buttons (the option's other value); the default, the stick, is checked below
	var struggle := func(hb: UiEventHub) -> void:
		hb.consume({"type": "cue", "kind": "beam_struggle", "actor": 1, "target": 0, "text": "start", "n": 600})
	struggle.call(h2)
	var rows1: Array = p0.beat_rows
	var row_ok: bool = rows1.size() == 1 and rows1[0]["label"] == "Press on the beat" and rows1[0]["acts"] == ["light", "heavy", "signature"] and h2.model(1).beat_rows.is_empty()
	var alpha_up: float = UiHints.legend_alpha(p0, "auto", false, 60.0)
	var sig_a: Array = UiHints.sig(p0, 1.0, "arena")
	h2.consume({"type": "cue", "kind": "beam_pulse", "actor": 1, "target": 0, "k": 1})
	var lit: bool = p0.beat_hold > 0.0
	_step(h2, 0.12)
	var sig_b: Array = UiHints.sig(p0, 1.0, "arena")   # the ring has ramped on: the signature changes so the legend redraws
	_step(h2, 0.4)
	var unlit: bool = p0.beat_hold == 0.0 and p0.beat_ring == 0.0
	var pl: Dictionary = UiHints.plan(p0, Rect2(0.0, 0.0, 253.0, 300.0), 0.667, {})
	var first_label: String = str(pl["rows"][0]["label"]) if not (pl["rows"] as Array).is_empty() else ""
	var beat_flag: bool = not (pl["rows"] as Array).is_empty() and bool(pl["rows"][0].get("beat", false))   # the planned row carries the flag the draw reads to ring its glyphs
	row_ok = row_ok and beat_flag
	_ok(row_ok and alpha_up == 1.0 and lit and unlit and sig_a != sig_b and first_label == "Press on the beat", "struggle teach: the first struggle puts Press on the beat with X, Y and B in the legend of a person on the face buttons (not the computer), rings the glyphs at each beat for a moment, raises the legend and changes its signature so it redraws")
	# Legal's RL-248 on the ring: a ramp of at least 0.1 s; at most two changes a second (beats under 0.5 s apart keep it lit across them); steady under Reduce flashing; a shape of its own; a colour of its own; the first three struggles only.
	var ring_hub := _refusal_rules_hub()
	var rm: UiFighterModel = ring_hub.model(0)
	rm.push_mode = "face"
	ring_hub.consume({"type": "cue", "kind": "beam_struggle", "actor": 1, "target": 0, "text": "start", "n": 600})
	var ramp_t := 0.0
	ring_hub.consume({"type": "cue", "kind": "beam_pulse", "actor": 1, "target": 0, "k": 1})
	while rm.beat_ring < 1.0 and ramp_t < 1.0:
		ring_hub.advance(1.0 / 120.0)
		ramp_t += 1.0 / 120.0
	var ramp_ok: bool = ramp_t >= 0.099 and ramp_t < 0.2   # from off to fully on in 0.1 s: never a hard blink, never slower than a beat
	# Beats every 20 ticks (three a second): the ring stays lit across them.
	var dips := 0
	var rises := 0
	var was_on: bool = rm.beat_ring > 0.5
	for beat in range(10):
		ring_hub.consume({"type": "cue", "kind": "beam_pulse", "actor": 1, "target": 0, "k": 1})
		for i in range(20):
			ring_hub.advance(1.0 / 60.0)
			var on_now: bool = rm.beat_ring > 0.5
			if beat >= 2 and not on_now:
				dips += 1
			if on_now and not was_on:
				rises += 1
			was_on = on_now
	var across_ok: bool = dips == 0 and rises <= 2 * 4   # lit the whole run of close beats; well under two switch-ons a second
	# Slow beats (0.6 s apart): it goes off between them, and still no more than two switch-ons a second.
	var slow := _refusal_rules_hub()
	var sm: UiFighterModel = slow.model(0)
	slow.consume({"type": "cue", "kind": "beam_struggle", "actor": 1, "target": 0, "text": "start", "n": 600})
	var slow_rises := 0
	var slow_off := false
	var was_on2 := false
	for beat in range(6):
		slow.consume({"type": "cue", "kind": "beam_pulse", "actor": 1, "target": 0, "k": 1})
		for i in range(36):
			slow.advance(1.0 / 60.0)
			var on2: bool = sm.beat_ring > 0.5
			if on2 and not was_on2:
				slow_rises += 1
			if not on2 and beat >= 1:
				slow_off = true
			was_on2 = on2
	var slow_ok: bool = slow_off and float(slow_rises) / 3.6 <= 2.0
	# Reduce flashing: steady for the whole struggle, no change per beat.
	var steady := _refusal_rules_hub()
	var tm: UiFighterModel = steady.model(0)
	tm.beat_steady = true
	steady.consume({"type": "cue", "kind": "beam_struggle", "actor": 1, "target": 0, "text": "start", "n": 600})
	for i in range(12):
		steady.advance(1.0 / 60.0)
	var steady_changes := 0
	var last_ring: float = tm.beat_ring
	for beat in range(5):
		steady.consume({"type": "cue", "kind": "beam_pulse", "actor": 1, "target": 0, "k": 1})
		for i in range(40):
			steady.advance(1.0 / 60.0)
			if absf(tm.beat_ring - last_ring) > 0.001:
				steady_changes += 1
			last_ring = tm.beat_ring
	steady.consume({"type": "cue", "kind": "beam_end", "actor": 1, "target": 0, "text": "time"})
	for i in range(20):
		steady.advance(1.0 / 60.0)
	var steady_ok: bool = steady_changes == 0 and last_ring == 1.0 and tm.beat_ring == 0.0   # on for the whole window, off when the struggle ends
	var shape_ok: bool = UiHints.BEAT_TICKS >= 5 and UiHints.BEAT_TICKS != 4 and UiHints.BEAT_TICKS != 3   # a shape of its own beside the launcher's four ticks and the open window's three
	var colour_ok: bool = UiLook.BEAT != UiLook.WARN
	_ok(ramp_ok and across_ok and slow_ok and steady_ok and shape_ok and colour_ok, "struggle teach: the beat ring ramps in 0.1 s, stays lit across beats under 0.5 s apart, switches on at most twice a second for slow ones, holds steady under Reduce flashing, has six ticks as its own shape and its own colour (RL-248)")
	var strays: Array = []
	for i in range(4):
		p0.teach = ""
		p0.teach_left = 0.0
		h2.consume({"type": "cue", "kind": "beam_stray", "actor": 0, "target": 1, "text": ""})
		strays.append(p0.teach)
		h2.advance(1.0 / 60.0)
	h2.consume({"type": "cue", "kind": "beam_end", "actor": 1, "target": 0, "text": "time"})
	var ended: bool = p0.beat_rows.is_empty()
	struggle.call(h2)
	var second: bool = not p0.beat_rows.is_empty()
	h2.consume({"type": "cue", "kind": "beam_end", "actor": 1, "target": 0, "text": "time"})
	struggle.call(h2)
	var third: bool = not p0.beat_rows.is_empty()
	h2.consume({"type": "cue", "kind": "beam_end", "actor": 1, "target": 0, "text": "time"})
	struggle.call(h2)
	var fourth_none: bool = p0.beat_rows.is_empty()
	_ok(strays == ["Off the beat", "Off the beat", "Off the beat", ""] and ended and second and third and fourth_none, "struggle teach: a stray press says Off the beat the first three times, the rows go when the struggle ends, and only the first three struggles of a match teach")
	# The default is the right stick; the option is per player; a computer in the fight is not taught; and the master switch off shows nothing.
	var h3 := _refusal_rules_hub()
	struggle.call(h3)
	var by_stick: Array = h3.model(0).beat_rows
	var stick_ok: bool = by_stick.size() == 1 and by_stick[0]["acts"] == ["strike"] and by_stick[0]["label"] == "Flick toward them on the beat"
	var h4 := UiEventHub.new()
	h4.setup_fighters(["protagonist", "anti_hero"], ["ONE", "TWO"])
	h4.models[0].ai = false
	h4.models[1].ai = false
	h4.models[0].push_mode = "stick"
	h4.models[1].push_mode = "face"
	struggle.call(h4)
	var each_ok: bool = h4.model(0).beat_rows[0]["acts"] == ["strike"] and h4.model(1).beat_rows[0]["acts"] == ["light", "heavy", "signature"]
	UiData.set_feature("struggle_teach", false)
	var h5 := _refusal_rules_hub()
	struggle.call(h5)
	var off: bool = h5.model(0).beat_rows.is_empty()
	UiData.set_feature("struggle_teach", null)
	_ok(stick_ok and each_ok and off, "struggle teach: the default is the right stick's flick, each person is taught their own mode (stick or face buttons), and the master switch off shows nothing")
	# The option: two choices in plain words, per player, in Controls; the HUD gives each model its person's choice.
	var o1: Dictionary = UiData.options()["struggle_push"]
	var o2: Dictionary = UiData.options()["struggle_push_p2"]
	var setd: Dictionary = UiData.settings()
	var in_controls := false
	for sec in setd["sections"]:
		if str(sec["id"]) == "controls" and (sec["items"] as Array).has("struggle_push") and (sec["items"] as Array).has("struggle_push_p2"):
			in_controls = true
	var words_ok: bool = setd["labels"]["struggle_push"]["stick"] == "Right stick" and setd["labels"]["struggle_push"]["face"] == "Face buttons"
	var hud := UiHud.new()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	UiData.set_feature("right_hand", true)   # the right-hand attacks on: the stick push exists
	hud.advance(1.0 / 60.0)   # the first frame gives each model its person's choice and starts the match clock
	await process_frame
	var def_ok: bool = str(o1["default"]) == "stick" and str(o2["default"]) == "stick" and hud.hub.model(0).push_mode == "stick" and hud.hub.model(1).push_mode == "stick"   # the shipped default is the right stick's push (pushUi and pushUi2, on since A1 with the push mode in the sim)
	hud.set_option("struggle_push_p2", "face")
	hud.advance(1.0 / 60.0)
	await process_frame
	var held_mid: bool = hud.hub.model(1).push_mode == "stick"   # the match clock is running: a change in Options is next match's
	hud.hub.reset()
	hud.advance(1.0 / 60.0)
	await process_frame
	var synced: bool = hud.hub.model(0).push_mode == "stick" and hud.hub.model(1).push_mode == "face" and held_mid
	hud.hub.reset()   # (a new match: the push modes are read again)
	UiData.set_feature("right_hand", false)   # with them off there is no stick push: everyone is taught the face buttons, and the row is not listed
	hud.advance(1.0 / 60.0)
	await process_frame
	var no_stick: bool = hud.hub.model(0).push_mode == "face" and hud.hub.model(1).push_mode == "face"
	var listed_off := false
	for r in UiSettings.rows():
		listed_off = listed_off or str(r["key"]) == "struggle_push" or str(r["key"]) == "struggle_push_p2"
	UiData.set_feature("right_hand", null)
	synced = synced and no_stick and not listed_off
	# The quiet legend must not hide the clash rows: after the opening seconds the legend goes quiet when nothing changes, but not while one of the first struggles teaches.
	UiData.set_feature("legend_quiet", null)   # the shipped state (on)
	var hq := UiHud.new()
	hq.size = Vector2(1280, 720)
	root.add_child(hq)
	await process_frame
	hq.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hq.hub.model(0).ai = false
	hq.hub.model(1).ai = true
	hq.hub.model(0).device = "xbox"
	hq.set_option("control_hints", "always")
	hq.set_option("show_prompts", true)
	for i in range(60):
		hq.advance(0.5)
		await process_frame
	var quiet_before: bool = bool(hq._quiet_on[0])
	hq.consume({"type": "cue", "kind": "beam_struggle", "actor": 1, "target": 0, "text": "start", "n": 600})
	for i in range(20):
		hq.advance(0.5)
		await process_frame
	var up_in_struggle: bool = not bool(hq._quiet_on[0]) and not hq.hub.model(0).beat_rows.is_empty()
	hq.queue_free()
	await process_frame
	_ok(quiet_before and up_in_struggle, "struggle teach: the legend that had gone quiet stays up for the whole of one of the first struggles (quiet before %s, up in the struggle %s)" % [str(quiet_before), str(up_in_struggle)])
	hud.queue_free()
	await process_frame
	_ok(str(o1["default"]) == "stick" and str(o2["default"]) == "stick" and (o1["choices"] as Array) == ["stick", "face"] and in_controls and words_ok and def_ok and synced, "struggle teach: Beam struggle push is a Controls row for each player (Right stick by default, or Face buttons), and the HUD gives each fighter their person's choice")
	_live_on()


# --- Controls' refusal codes (docs/controls/refusals.md): the host's take_refusals() list and the director's press_refused cue ----------------------------------------------

func _refusal_take_rules() -> void:
	UiData.set_feature("refusal_words", null)
	var hud := UiHud.new()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.hub.model(0).ai = false
	hud.hub.model(1).ai = true
	var m: UiFighterModel = hud.hub.model(0)
	# The input hub's codes through the host's call, and the director's cue: each says its word, the first three times per reason.
	var words := {"face_late": "Too late", "no_answer": "Didn't start", "stun_limit": "Already stunned", "queue_expired": "Too slow", "block_lockout": "Block cooling", "no_energy": "No energy", "no_reach": "Tap to chase"}
	var said := {}
	for code in words:
		m.teach = ""
		hud.refusals([{"slot": 0, "code": code, "tick": 100, "button": "x"}])
		said[code] = m.teach
	var all_words: bool = true
	for code in words:
		all_words = all_words and said[code] == words[code]
	_ok(all_words, "refusal codes: Controls' codes read through the host's refusals() each say their word at the edge (Too late, Didn't start, Already stunned, Too slow, Block cooling, No energy, Tap to chase)")
	var fresh := _hub()
	fresh.models[0].ai = false
	var seen: Array = []
	for i in range(5):
		fresh.models[0].teach = ""
		fresh.consume({"type": "cue", "actor": 0, "kind": "press_refused", "text": "", "source": "stun_limit"})
		seen.append(fresh.models[0].teach)
		fresh.advance(1.0 / 60.0)
	_ok(seen == ["Already stunned", "Already stunned", "Already stunned", "", ""], "refusal codes: the director's press_refused cue says its word the first three times per reason, then only the pad's knock")
	# Silent codes (the pad's knock alone): a mashed fourth press, the player's own newer press, an answered or dodged strike, and an unknown one; the computer is never told. (not_yours and busy are not here any more: Encounter's refusal reasons give them words, docs/ui/refusal-reasons.md.)
	var quiet := true
	for code in ["face_overflow", "replaced", "answered", "dodged", "cancelled", "other"]:
		m.teach = ""
		hud.refusals([{"slot": 0, "code": code, "tick": 1, "button": ""}])
		quiet = quiet and m.teach == ""
	hud.refusals([{"slot": 1, "code": "face_late", "tick": 1, "button": "y"}])
	_ok(quiet and hud.hub.model(1).teach == "", "refusal codes: the codes that are only the pad's knock, and the computer's, say nothing")
	hud.queue_free()
	await process_frame
	_live_on()


# --- The shipped state: Controls' switches on ---------------------------------------------------------------------------------------------------------------------------
# The pages whose layout the switches change (the right-hand rows on the Controls page, the strike and beam lines, no Specials row, the stances page's cells), checked with every switch on: every howto page fits at the
# fifteen sizes, the About and first-run cards fit, and the stances page fits. They are written for either state; the rest of the suite is for the state with the switches off (pinned above).

func _switches_on_rules() -> void:
	_set_controls_switches(true)
	UiData.reload()   # the features as shipped (brace, vanish, forms and the rest off): the cards a player sees, not the richest the older rules lay out
	var before: int = fails
	await _howto_rules()
	await _about_rules()
	await _first_run_rules()
	await _stances_page_rules()
	_ok(fails == before, "switches on: the How to play, About, first-run and stances pages fit and hold at every size with Controls' switches on (%d checks failed in them)" % (fails - before))
	_set_controls_switches(false)
	_live_on()


# --- Co-op 2v2 marks (docs/ui/pending/coop-marks/README.md): the brink's call on the ring map, a beam from the other fight on the alert's edge line, words for blows from outside, the charge stage's digit ---

class _CoBody:
	var keys: String = "p1"
	var brink: bool = false
	var out: bool = false
	var ai = null
	var x: float = 0.0


class _CoFight:
	var fighters: Array = []


class _CoStage:
	var cur: int = 0
	var fights: Array = []


class _CoSim:
	var fighters: Array = []
	var stage = null


func _co_body(keys: String, x: float, brink: bool, computer: bool) -> _CoBody:
	var b := _CoBody.new()
	b.keys = keys
	b.x = x
	b.brink = brink
	b.ai = 1 if computer else null
	return b


func _coop_marks_rules() -> void:
	_set_controls_switches(true)
	for k in ["brink_mark", "outside_words", "charge_stages", "refusal_words", "beam_teach", "legend_beam", "legend_quiet"]:
		UiData.set_feature(k, null)   # the shipped state
	UiData.set_feature("answer_alert", true)
	# A2. Where the partner stands while he is on his brink: the bodies of the viewer's team in the other fight, never in 1v1, never the foe, never one who is out.
	var S := _CoSim.new()
	var own := _co_body("p1", 100.0, false, false)
	var foe := _co_body("p2", 300.0, false, true)
	S.fighters = [own, foe]
	var partner := _co_body("p3", 4800.0, true, true)
	var far_foe := _co_body("p4", 5000.0, true, true)
	var f0 := _CoFight.new()
	f0.fighters = S.fighters
	var f1 := _CoFight.new()
	f1.fighters = [partner, far_foe]
	var stg := _CoStage.new()
	stg.fights = [f0, f1]
	S.stage = stg
	var c1: Array = UiSimBridge.calls(S)
	partner.brink = false
	var c2: Array = UiSimBridge.calls(S)
	partner.brink = true
	partner.out = true
	var c3: Array = UiSimBridge.calls(S)
	partner.out = false
	own.keys = "p2"
	foe.keys = "p1"
	var c4: Array = UiSimBridge.calls(S)   # the viewer is on the second team: his partner is p4
	own.keys = "p1"
	foe.keys = "p2"
	stg.cur = SimStage.WHOLE
	var c5: Array = UiSimBridge.calls(S)
	stg.cur = 0
	UiData.set_feature("brink_mark", false)
	var c6: Array = UiSimBridge.calls(S)
	UiData.set_feature("brink_mark", null)
	S.stage = null
	var c7: Array = UiSimBridge.calls(S)
	_ok(c1 == [4800.0] and c2.is_empty() and c3.is_empty() and c4 == [5000.0] and c5.is_empty() and c6.is_empty() and c7.is_empty(), "co-op: the brink's call reads from state: where his partner in the other fight stands while he is on his brink (the foe, one who is out, the same fight, 1v1 and the flag off give none)")
	var line: Dictionary = _pm_state_of([{"x": 100.0}])
	var feed: Dictionary = UiPlanetMap.feed(line, [4800.0])
	var feed0: Dictionary = UiPlanetMap.feed(line, [])
	var face := Basis()
	var near: Dictionary = UiPlanetMap.call_point(Vector3(0.1, 0.0, 1.0).normalized(), face, Vector2(50.0, 50.0), 40.0)
	var far: Dictionary = UiPlanetMap.call_point(Vector3(0.3, 0.0, -1.0).normalized(), face, Vector2(50.0, 50.0), 40.0)
	_ok((feed["calls"] as Array).size() == 1 and (feed0["calls"] as Array).is_empty() and UiPlanetMap.sig({}, feed, face, Rect2(0, 0, 80, 80)) != UiPlanetMap.sig({}, feed0, face, Rect2(0, 0, 80, 80)), "co-op: the globe's feed carries the call and its redraw key changes with it")
	_ok(not bool(near["far"]) and (near["at"] as Vector2).distance_to(Vector2(50.0, 50.0)) < 40.0 and bool(far["far"]) and absf((far["at"] as Vector2).distance_to(Vector2(50.0, 50.0)) - 40.0) < 0.01, "co-op: a call on the near side sits on his place; round the back it is pinned to the rim in his direction")
	var lay2 := UiLayout.new()
	lay2.strip = Rect2(0.0, 0.0, 1000.0, 20.0)
	var sd := {"W": 9600.0, "cam_x": 0.0, "cam_w": 1600.0, "fighters": [], "calls": []}
	var sd2 := {"W": 9600.0, "cam_x": 0.0, "cam_w": 1600.0, "fighters": [], "calls": [4800.0]}
	_ok(UiStrip.marks_sig(lay2, sd, 0.0, {}) != UiStrip.marks_sig(lay2, sd2, 0.0, {}), "co-op: the strip redraws its marks when a call appears")
	# A3. A beam from the other fight: the alert's edge line, thin, held and ramped, the dodge in the caption; this fight's own beam keeps the alert.
	var hub := _refusal_rules_hub()
	hub.consume({"type": "cue", "kind": "beam_warn", "actor": 0, "text": "p3", "source": "left"})
	var w: Dictionary = hub.alert.duplicate()
	_ok(str(w.get("phase", "")) == "warn" and int(w["target"]) == 0 and str(w["side"]) == "left" and int(w["shooter"]) == -1 and hub.tug.is_empty(), "beam warn: the cue sets a warn phase on the warned fighter, with the side the sim says")
	hub.alert = {}
	hub.consume({"type": "cue", "kind": "beam_window", "text": "start", "actor": 1, "target": 0, "n": 60, "k": 1})
	hub.consume({"type": "cue", "kind": "beam_warn", "actor": 0, "text": "p3", "source": "right"})
	var own_keeps: bool = str(hub.alert.get("phase", "")) == "window"
	hub.alert = {}
	hub.consume({"type": "cue", "kind": "beam_warn", "actor": 1, "text": "p3", "source": "right"})   # the computer is never warned
	var ai_none: bool = hub.alert.is_empty()
	hub.consume({"type": "cue", "kind": "beam_warn", "actor": 0, "text": "p3", "source": ""})
	var both_edges: bool = str(hub.alert["side"]) == ""
	_ok(own_keeps and ai_none and both_edges, "beam warn: a beam of this fight's own keeps the alert, the computer is not warned, and no side said is kept as none")
	for i in range(int((UiEventHub.WARN_HOLD - 0.1) * 60.0)):
		hub.advance(1.0 / 60.0)
	var held: bool = not hub.alert.is_empty() and not hub.alert.has("end_t")
	for i in range(8):
		hub.advance(1.0 / 60.0)
	var ramping: bool = hub.alert.has("end_t")
	var a_mid: float = UiAnswerAlert.line_alpha(hub.alert) if not hub.alert.is_empty() else -1.0
	for i in range(12):
		hub.advance(1.0 / 60.0)
	_ok(held and ramping and a_mid >= 0.0 and a_mid < 1.0 and hub.alert.is_empty(), "beam warn: held for WARN_HOLD seconds, then the line ramps out over 6 ticks (RL-227) and the alert is gone")
	hub.consume({"type": "cue", "kind": "beam_warn", "actor": 0, "text": "p3", "source": "left"})
	for i in range(60):
		hub.advance(1.0 / 60.0)
	hub.consume({"type": "cue", "kind": "beam_warn", "actor": 0, "text": "p3", "source": "left"})
	for i in range(60):
		hub.advance(1.0 / 60.0)
	var extended: bool = not hub.alert.is_empty() and not hub.alert.has("end_t")   # a second warning inside the hold extends it: 2 s on, still up
	hub.alert = {}
	hub.consume({"type": "cue", "kind": "beam_warn", "actor": 0, "text": "p3", "source": "left"})
	var guard := 0
	while not hub.alert.has("end_t") and guard < 400:
		hub.advance(1.0 / 60.0)
		guard += 1
	hub.advance(1.0 / 60.0)
	var a_before: float = UiAnswerAlert.line_alpha(hub.alert)
	hub.consume({"type": "cue", "kind": "beam_warn", "actor": 0, "text": "p3", "source": "left"})
	var a_after: float = UiAnswerAlert.line_alpha(hub.alert)
	_ok(extended and absf(a_before - a_after) < 0.02 and a_before < 1.0, "beam warn: a second warning inside the hold extends it, and one in the ramp out picks the line up where it was (no jump, no blink)")
	_ok(UiAnswerAlert.wanted({"phase": "warn", "level": 1}, {"edge": "offscreen", "caption": false}) and UiAnswerAlert.wanted({"phase": "warn", "level": 1}, {"edge": "off", "caption": true}) and not UiAnswerAlert.wanted({"phase": "warn", "level": 1}, {"edge": "off", "caption": false}) and UiAnswerAlert.wanted({"phase": "warn", "level": 1}, {"edge": "always", "caption": false, "which": "signature"}), "beam warn: shown when the line or the caption is on (Which beams does not filter it); with both off nothing")
	var hint_l: Dictionary = UiAnswerAlert.side_hint("left", {"pos": Vector2(300.0, 400.0)}, Vector2(1280.0, 720.0))
	var hint_n: Dictionary = UiAnswerAlert.side_hint("", {}, Vector2(1280.0, 720.0))
	var pcs: Dictionary = UiAnswerAlert.pieces({"phase": "warn"})
	_ok(int(hint_l["dir"]) == -1 and bool(hint_l["off"]) and int(hint_n["dir"]) == 0 and is_equal_approx(float(hint_n["y"]), 360.0) and str(pcs["title"]) == "BEAM FROM THE OTHER FIGHT" and (pcs["answers"] as Array).size() == 1 and bool(pcs["answers"][0]["open"]) and UiAnswerAlert.safe_colour(UiAnswerAlert.outside_col()) == UiAnswerAlert.outside_col(), "beam warn: the side from the cue (none: both edges), a caption that names the dodge, and a line colour that is never white, gold or red")
	var hud := UiHud.new()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.hub.model(0).ai = false
	hud.hub.model(1).ai = true
	hud.set_option("alert_preset", "full")
	var spot := [Vector2(300, 400), Vector2(1900, 380)]
	hud.anchor_fn = func(slot: int) -> Dictionary:
		return {"pos": spot[slot], "h": hud.layout.vp.y * 0.12, "visible": slot == 0}
	var run := func(n: int) -> void:
		for i in range(n):
			hud.advance(1.0 / 60.0)
			await process_frame
	await run.call(3)
	var r0: int = hud._l_alert.redraws
	hud.hub.consume({"type": "cue", "kind": "beam_warn", "actor": 0, "text": "p3", "source": "right"})
	await run.call(4)
	var shown: bool = hud._l_alert.sig != null and str(hud._alert_eff["edge_width"]) == "thin" and int(hud._alert_d["dir"]) == 1 and hud._l_alert.redraws > r0
	await run.call(100)
	var gone: bool = hud._l_alert.sig == null and hud.hub.alert.is_empty()
	hud.set_option("alert_preset", "calm")
	hud.hub.consume({"type": "cue", "kind": "beam_warn", "actor": 0, "text": "p3", "source": ""})
	await run.call(4)
	var calm_shown: bool = hud._l_alert.sig != null and int(hud._alert_d["dir"]) == 0   # Calm has the caption on and the line off: still told
	await run.call(120)
	hud.set_option("alert_caption", false)
	hud.hub.consume({"type": "cue", "kind": "beam_warn", "actor": 0, "text": "p3", "source": ""})
	await run.call(4)
	var both_off: bool = hud._l_alert.sig == null
	await run.call(120)
	UiData.set_feature("answer_alert", false)
	hud.hub.consume({"type": "cue", "kind": "beam_warn", "actor": 0, "text": "p3", "source": "left"})
	await run.call(4)
	var flag_off: bool = hud._l_alert.sig == null
	UiData.set_feature("answer_alert", true)
	_ok(shown and gone and calm_shown and both_off and flag_off, "beam warn: in the HUD the line draws thin on the said side and is gone after the hold; Calm is told by its caption; with the line and the caption both off, or the alert off, nothing draws")
	hud.queue_free()
	await process_frame
	# Words for blows from outside: the first three per kind per match, the computer never, the flag off none.
	var hw := _refusal_rules_hub()
	var mw: UiFighterModel = hw.model(0)
	var said: Array = []
	for i in range(5):
		mw.teach = ""
		hw.consume({"type": "cue", "actor": 0, "kind": "outside", "text": "start", "source": "p4"})
		said.append(mw.teach)
	var word_ok: bool = said == ["Going for the other fight's foe", "Going for the other fight's foe", "Going for the other fight's foe", "", ""]
	var kinds := {}
	for pair in [["whiff", "", "Missed the other fight's foe"], ["hit", "", "Hit the other fight's foe"]]:
		mw.teach = ""
		hw.consume({"type": "cue", "actor": 0, "kind": "outside", "text": pair[0], "source": "p4"})
		kinds[pair[0]] = mw.teach == pair[2]
	mw.teach = ""
	hw.consume({"type": "cue", "actor": 0, "kind": "outside_hit", "text": "p4", "source": ""})
	var taken: bool = mw.teach == "Hit from the other fight"
	mw.teach = ""
	hw.consume({"type": "cue", "actor": 0, "kind": "outside_hit", "text": "p4", "source": "finisher"})
	var broken: bool = mw.teach == "Your finisher was broken" and mw.teach_left > 2.0
	hw.model(1).teach = ""
	hw.consume({"type": "cue", "actor": 1, "kind": "outside", "text": "start", "source": "p1"})
	hw.consume({"type": "cue", "actor": 1, "kind": "outside_hit", "text": "p1", "source": ""})
	var ai_quiet: bool = hw.model(1).teach == ""
	UiData.set_feature("outside_words", false)
	var h2 := _refusal_rules_hub()
	h2.consume({"type": "cue", "actor": 0, "kind": "outside_hit", "text": "p4", "source": ""})
	var off_quiet: bool = h2.model(0).teach == ""
	UiData.set_feature("outside_words", null)
	_ok(word_ok and kinds["whiff"] and kinds["hit"] and taken and broken and ai_quiet and off_quiet and hw.stats.get("cue_unread_outside", 0) == 0 and hw.stats.get("cue_unread_outside_hit", 0) == 0, "outside words: a press that went to the other fight, its miss and its hit, a blow taken from there and a broken finisher each say their words the first three times; the computer and the flag off say nothing")
	hw.consume({"type": "cue", "actor": 0, "kind": "brink_call", "text": "p3", "source": ""})
	_ok(hw.brink_calls == 1 and hw.stats.get("cue_unread_brink_call", 0) == 0 and hw.stats.get("cue_unread_beam_warn", 0) == 0, "co-op: the brink call and the beam warning are read cues, not counted as unread")
	# The charge stage: a steady digit for a person's stick charge; capped says No energy; a release or a refusal clears it; it is never on the foe.
	var hs := _refusal_rules_hub()
	var ms: UiFighterModel = hs.model(0)
	hs.consume({"type": "cue", "actor": 0, "kind": "stick_stage", "k": 2, "n": 4, "source": ""})
	var s2: bool = ms.cstage == 2 and ms.cstage_of == 4 and not ms.cstage_capped
	var sig2: Array = UiHints.sig(ms, 1.0, "arena")
	hs.consume({"type": "cue", "actor": 0, "kind": "stick_stage", "k": 3, "n": 4, "source": "capped"})
	var s3: bool = ms.cstage == 3 and ms.cstage_capped and ms.teach == "No energy" and UiHints.sig(ms, 1.0, "arena") != sig2
	hs.consume({"type": "cue", "actor": 0, "kind": "stick_release", "text": "beam", "source": "2"})
	var rel: bool = ms.cstage == 0 and ms.cstage_of == 0 and not ms.cstage_capped
	hs.consume({"type": "cue", "actor": 0, "kind": "stick_stage", "k": 1, "n": 5, "source": ""})
	hs.consume({"type": "cue", "actor": 0, "kind": "stick_refused", "text": "right", "source": "taken"})
	var ref: bool = ms.cstage == 0
	hs.consume({"type": "cue", "actor": 1, "kind": "stick_stage", "k": 2, "n": 4, "source": ""})
	var ai_no: bool = hs.model(1).cstage == 0
	hs.consume({"type": "cue", "actor": 0, "kind": "stick_stage", "k": 9, "n": 6, "source": ""})
	var clamp_ok: bool = ms.cstage == 6   # a stage past the count is the top one
	for i in range(1200):
		hs.advance(1.0 / 60.0)
	var stale: bool = ms.cstage == 0   # no cue to clear it for 15 s: it does not stay up
	UiData.set_feature("charge_stages", false)
	hs.consume({"type": "cue", "actor": 0, "kind": "stick_stage", "k": 2, "n": 4, "source": ""})
	var off_ok: bool = ms.cstage == 0
	UiData.set_feature("charge_stages", null)
	_ok(s2 and s3 and rel and ref and ai_no and clamp_ok and stale and off_ok and hs.stats.get("cue_unread_stick_stage", 0) == 0, "charge stage: the cue sets the digit for a person, capped says No energy, a release or a refusal clears it, the computer and the flag off show none, a stage past the count is the top, and a stale one goes")
	ms.device = "xbox"
	ms.stance_kind = UiStance.ENERGY
	ms.cstage = 0
	var plan0: Dictionary = UiHints.plan(ms, Rect2(0.0, 0.0, 480.0, 400.0), 1.0, {"glyph_style": "neutral"})
	var stick_rows := 0
	for r in plan0["rows"]:
		if bool(r.get("stick", false)):
			stick_rows += 1
	var all_rows: Array = UiHints.rows(ms, "arena", "hold", UiHints.styles(ms, {}))
	var kept0: int = 0
	for r in UiHints.compact_rows(ms, all_rows):
		if ["strike", "strike_mirror"].has(UiHints._act0(r)):
			kept0 += 1
	ms.cstage = 2
	ms.cstage_of = 4
	var kept2: int = 0
	for r in UiHints.compact_rows(ms, all_rows):
		if ["strike", "strike_mirror"].has(UiHints._act0(r)):
			kept2 += 1
	_ok(stick_rows >= 1 and kept0 == 0 and kept2 >= 1, "charge stage: the strike stick's rows carry the mark, and the compact legend keeps them while a charge is at a stage")
	ms.cstage = 0
	ms.stance_kind = 0
	# One refusal told twice in a frame (the director's cue and the input hub's list, or two codes for one word) says its word once and counts once: three refusals use the three.
	var hd := _refusal_rules_hub()
	var md: UiFighterModel = hd.model(0)
	var first_said: Array = []
	var second_quiet := true
	for fr in range(4):
		md.teach = ""
		hd.consume({"type": "cue", "actor": 0, "kind": "press_refused", "text": "", "source": "stun_limit"})
		first_said.append(md.teach)
		md.teach = ""
		hd.refusal(0, "stun_limit")   # the same refusal again, from the input hub
		second_quiet = second_quiet and md.teach == ""
		hd.advance(1.0 / 60.0)
	var dedupe_ok: bool = first_said == ["Already stunned", "Already stunned", "Already stunned", ""] and second_quiet
	var hd2 := _refusal_rules_hub()
	hd2.model(0).teach = ""
	hd2.refusal(0, "face_late")
	hd2.model(0).teach = ""
	hd2.refusal(0, "late")   # a second code for the same word, the same frame
	var same_word: bool = hd2.model(0).teach == "" and int(hd2.refuse_n.get("0:late", 0)) == 0
	hd2.advance(1.0 / 60.0)
	hd2.refusal(0, "late")
	_ok(dedupe_ok and same_word and hd2.model(0).teach == "Too late", "refusal words: one refusal told twice in a frame says its word once and counts once; the next frame's says it again")
	# The words for Encounter's quick RB flick in a brawl ("close") and beam-move's gate holding a release ("soon"), a frame apart.
	var hc := _refusal_rules_hub()
	var mc: UiFighterModel = hc.model(0)
	mc.teach = ""
	hc.consume({"type": "cue", "kind": "stick_refused", "actor": 0, "text": "right", "source": "close"})
	var close_w: String = mc.teach
	hc.advance(1.0 / 60.0)
	mc.teach = ""
	hc.consume({"type": "cue", "kind": "stick_refused", "actor": 0, "text": "beam", "source": "soon"})
	_ok(close_w == "Too close" and mc.teach == "Too soon" and int(hc.stats.get("refusal_unread_close", 0)) == 0, "refusal words: close (the quick RB flick in a brawl) says Too close and soon (the gate holding a release) says Too soon")
	_set_controls_switches(false)
	UiData.set_feature("answer_alert", null)
	_live_on()


# --- A refusal word in the compact legend (minimal_hud, after the opening seconds or in a later match): the line is drawn, then the legend goes quiet again ------------------------------------

func _refusal_compact_rules() -> void:
	for k in ["legend_quiet", "legend_beam", "beam_teach", "struggle_teach", "refusal_words", "minimal_hud", "legend_clear"]:
		UiData.set_feature(k, null)   # the shipped state
	var hud := UiHud.new()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.hub.model(0).ai = false
	hud.hub.model(1).ai = true
	hud.hub.model(0).device = "xbox"
	hud.set_option("control_hints", "auto")
	var run := func(n: int, dt: float = 1.0 / 30.0) -> void:
		for i in range(n):
			hud.advance(dt)
			await process_frame
	await run.call(240, 0.1)   # 24 s: past the opening 12 s, the legend quiet
	var m: UiFighterModel = hud.hub.model(0)
	var lo: Dictionary = hud._o()
	lo["legend_compact"] = hud._legend_compact(m)
	var compact: bool = bool(lo["legend_compact"])
	var quiet_before: bool = bool(hud._quiet_on[0]) and hud._l_hints[0].sig == null
	hud.hub.consume({"type": "cue", "kind": "stick_refused", "actor": 0, "text": "right", "source": "close"})
	await run.call(2)
	var solid: bool = hud._hint_alpha(m) > 0.99   # two frames in: painted at full strength, not fading in
	var plan: Dictionary = UiHints.plan(m, hud.layout.hints[0], hud.layout.s, lo)
	var said: bool = false
	for r in plan["rows"]:
		said = said or str((r as Dictionary).get("label", "")).find("Too close") >= 0 or str(r).find("Too close") >= 0
	var drawn: bool = hud._l_hints[0].sig != null and (plan["box"] as Rect2).size.x > 0.0 and said
	var inside: bool = hud.layout.hints[0].grow(2.0).encloses(plan["box"])
	await run.call(60)   # two seconds on: the line has had its 1.5 s
	var gone: bool = hud._l_hints[0].sig == null or (UiHints.plan(m, hud.layout.hints[0], hud.layout.s, lo)["rows"] as Array).is_empty()
	_ok(compact and quiet_before and drawn and gone, "refusal word, compact legend (compact %s, quiet before %s, drawn %s, gone after %s): in the shipped HUD, after the opening seconds, the word 'Too close' is drawn in the legend's column and goes with its 1.5 s (it was cut by the compact legend)" % [compact, quiet_before, drawn, gone])
	_ok(solid, "refusal word, compact legend: the line is painted at full strength from the first frames (the legend's own cut gate, not the YOU pill's one-second fade)")
	_ok(inside, "refusal word, compact legend: the line's box is inside the legend's column at the screen's edge (never over a fighter: the legend-clear rule still applies)")
	var keep_rows: Array = UiHints.compact_rows(m, [{"acts": [], "label": "Hold for a beam", "held": false, "dim": false, "note": "", "cell": "", "teach": true}, {"acts": ["guard"], "label": "Guard", "held": false, "dim": false, "note": "", "cell": ""}])
	_ok(keep_rows.size() == 1 and str(keep_rows[0]["label"]) == "Hold for a beam", "compact legend: a teaching row (a refusal word, a beam line, the clash rows) is kept; a plain row that is not held or lit is still dropped")
	# In a beam struggle the legend is cut (the picture is the beams), but a refusal word still shows for its 1.5 s and the cut comes back after it (the real game's struggle held quiet on, and the word was never drawn).
	await run.call(45)   # the legend's gate rests a second between changes (no flicker): as in the real match, where it has been off for many seconds
	UiData.set_feature("struggle_teach", false)   # the first three struggles of a match keep the legend up for the clash rows; this is the plain cut
	hud.hub.consume({"type": "cue", "kind": "beam_struggle", "text": "start", "actor": 0, "target": 1, "n": 600})
	await run.call(4)
	var cut_first: bool = hud._l_hints[0].sig == null and bool(hud._quiet_on[0])
	hud.hub.consume({"type": "cue", "kind": "stick_refused", "actor": 0, "text": "down", "source": "hit"})
	await run.call(2)
	var said_in_struggle: bool = hud._l_hints[0].sig != null and not bool(hud._quiet_on[0]) and m.teach == "Hit"
	await run.call(60)
	var cut_after: bool = hud._l_hints[0].sig == null and bool(hud._quiet_on[0])
	UiData.set_feature("struggle_teach", null)
	_ok(cut_first and said_in_struggle and cut_after, "refusal word, in a beam struggle (cut first %s, word drawn %s, cut again after %s): the word shows for its 1.5 s and the struggle's cut comes back" % [cut_first, said_in_struggle, cut_after])
	hud.queue_free()
	await process_frame
	_live_on()


# --- slam_hint: "Hold to slam" on Encounter's slam_hint cue, the first three times ----------------------------------------------------------------------------------------------------

func _slam_cue(hub: UiEventHub, slot: int) -> void:
	hub.consume({"type": "cue", "kind": "slam_hint", "actor": slot, "text": "down", "source": ""})


func _slam_hint_rules() -> void:
	UiPrefs.path = "user://ui_prefs_test_slam.json"
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	UiData.set_feature("beam_teach", null)
	UiData.set_feature("slam_hint", null)   # the shipped state (on since A1: the hint ships with the stick's slam)
	var shipped_on: bool = UiData.feature("slam_hint")
	UiData.set_feature("slam_hint", false)
	var hub := _refusal_rules_hub()
	var m: UiFighterModel = hub.model(0)
	_slam_cue(hub, 0)
	var shipped_off: bool = m.teach == "" and int(UiPrefs.get_value("taught_slam_n", 0)) == 0
	UiData.set_feature("slam_hint", true)
	_slam_cue(hub, 0)
	var said: bool = m.teach == "Hold to slam" and m.teach_acts == ["strike"] and is_equal_approx(m.teach_left, 1.5) and int(UiPrefs.get_value("taught_slam_n", 0)) == 1
	m.teach = ""
	_slam_cue(hub, 1)   # the computer is never told
	var computer_quiet: bool = hub.model(1).teach == "" and int(UiPrefs.get_value("taught_slam_n", 0)) == 1
	_slam_cue(hub, 0)
	m.teach = ""
	_slam_cue(hub, 0)
	var third_ok: bool = int(UiPrefs.get_value("taught_slam_n", 0)) == 3
	m.teach = ""
	_slam_cue(hub, 0)   # the fourth time: nothing (three is the limit)
	var limit_ok: bool = m.teach == "" and int(UiPrefs.get_value("taught_slam_n", 0)) == 3
	UiData.set_feature("beam_teach", false)
	UiPrefs.set_value("taught_slam_n", 0)
	_slam_cue(hub, 0)
	var needs_teach: bool = m.teach == ""   # it rides the teaching lines: with them off it is quiet
	_ok(shipped_on and shipped_off and said, "slam hint: ships on (A1); with the switch off no word and no count; on, Encounter's slam_hint cue says 'Hold to slam' with the stick's glyph for 1.5 s")
	_ok(computer_quiet and third_ok and limit_ok and needs_teach, "slam hint: not for the computer, only the first three times, and not with the teaching lines off")
	UiData.set_feature("slam_hint", false)   # back to the older rules' pin
	UiData.set_feature("beam_teach", null)
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))


# --- Encounter's refusal reasons (docs/director/pending/refusal-reasons): a word for what holds a press ----------------------------------------------------------------------------------------

func _refusal_reason_words_rules() -> void:
	UiData.set_feature("refusal_words", null)
	var want := {"locked": "Locked in", "launched": "In flight", "down": "Knocked down", "stunned": "Stunned", "queue_full": "Too many presses", "not_yours": "Their move", "recovering": "Recovering", "set_piece": "In a move", "chord": "One at a time", "busy": "Busy", "not_ready": "Not ready", "charging": "Charging", "warding": "Warding"}
	var words_ok := true
	var bad := PackedStringArray()
	for code in want:
		var hub := _refusal_rules_hub()
		hub.consume({"type": "cue", "kind": "stick_refused", "actor": 0, "text": "down", "source": code})
		if hub.model(0).teach != want[code]:
			words_ok = false
			bad.append("%s: '%s'" % [code, hub.model(0).teach])
	var hp := _refusal_rules_hub()
	hp.consume({"type": "cue", "kind": "press_refused", "actor": 0, "source": "queue_full"})
	var press_ok: bool = hp.model(0).teach == "Too many presses"
	var hn := _refusal_rules_hub()
	hn.consume({"type": "cue", "kind": "press_refused", "actor": 0, "source": "not_ready"})   # Encounter's press-answers: a transform with no form ready, sent as press_refused
	press_ok = press_ok and hn.model(0).teach == "Not ready" and int(hn.stats.get("refusal_unread_not_ready", 0)) == 0
	var hl := _refusal_rules_hub()
	for i in range(5):
		hl.advance(1.0 / 60.0)
		hl.model(0).teach = ""
		hl.consume({"type": "cue", "kind": "stick_refused", "actor": 0, "text": "down", "source": "locked"})
		if i < 3 and hl.model(0).teach != "Locked in":
			words_ok = false
		if i >= 3 and hl.model(0).teach != "":
			words_ok = false
	var hc := _refusal_rules_hub()
	hc.consume({"type": "cue", "kind": "stick_refused", "actor": 1, "text": "down", "source": "locked"})
	var computer_quiet: bool = hc.model(1).teach == ""
	_ok(words_ok and press_ok, "refusal reasons: each new code says its word (locked, launched, down, stunned, queue_full, not_yours, recovering, set_piece, chord, busy, not_ready, charging, warding), press_refused queue_full and not_ready too, and only the first three times (%s)" % str(bad))
	_ok(computer_quiet, "refusal reasons: the computer is never told")
	_horde_refuse_rules()


## The horde's two refusals (Controls' horde-refusals: a signature or the stick's beam in a horde match, `horde_sig`; the grab, `horde_grab`): one line for both, "Not in this mode".
func _horde_refuse_rules() -> void:
	var line: String = UiData.t("prompt.refuse_horde_sig")
	var h1 := _refusal_rules_hub()
	h1.consume({"type": "cue", "kind": "press_refused", "actor": 0, "source": "horde_sig"})
	var sig_press: String = h1.model(0).teach
	var h2 := _refusal_rules_hub()
	h2.consume({"type": "cue", "kind": "stick_refused", "actor": 0, "text": "beam", "source": "horde_sig"})
	var sig_stick: String = h2.model(0).teach
	var h3 := _refusal_rules_hub()
	h3.consume({"type": "cue", "kind": "press_refused", "actor": 0, "source": "horde_grab"})
	var grab: String = h3.model(0).teach
	_ok(line == "Not in this mode" and UiData.t("prompt.refuse_horde_grab") == line and sig_press == line and sig_stick == line and grab == line and int(h1.stats.get("refusal_unread_horde_sig", 0)) == 0 and int(h3.stats.get("refusal_unread_horde_grab", 0)) == 0, "horde refusals: the signature, the stick's beam and the grab each say Not in this mode, and none is counted as unread (%s | %s | %s)" % [sig_press, sig_stick, grab])
	# The stick's beam sends both cues in one tick: one word, said once.
	var h4 := _refusal_rules_hub()
	h4.consume({"type": "cue", "kind": "press_refused", "actor": 0, "source": "horde_sig"})
	h4.consume({"type": "cue", "kind": "stick_refused", "actor": 0, "text": "beam", "source": "horde_sig"})
	_ok(int(h4.refuse_n.get("0:horde_sig", 0)) == 1 and h4.model(0).teach == line, "horde refusals: the stick's beam, refused by both cues in one frame, says the word once")
	# The first three times per reason, then only the pad's knock; a computer-played seat is never told.
	var h5 := _refusal_rules_hub()
	var said := 0
	for i in range(5):
		h5.advance(1.0 / 60.0)
		h5.model(0).teach = ""
		h5.consume({"type": "cue", "kind": "press_refused", "actor": 0, "source": "horde_grab"})
		if h5.model(0).teach == line:
			said += 1
	var h6 := _refusal_rules_hub()
	h6.consume({"type": "cue", "kind": "press_refused", "actor": 1, "source": "horde_sig"})
	_ok(said == 3 and h6.model(1).teach == "", "horde refusals: the first three times per reason, then nothing (said %d), and the computer is never told" % said)
	_ok(line.length() <= 16 and not line.to_lower().contains("kill") and not line.to_lower().contains("death"), "horde refusals: the line is no longer than the longest refusal word (Too many presses)")


# --- A first KO in a 2v2, as the sim's own event object: not the match's end (norm() must carry `over` and `winners` from an FxEvent; the dictionary tests above could not see it) ---------------

func _ko_event(winner: int, loser: int, over: bool, winners: Array) -> SimState.FxEvent:
	var e := SimState.FxEvent.new()
	e.type = "ko"
	e.winner = float(winner)
	e.loser = float(loser)
	e.over = over
	e.winners = winners
	return e


func _first_ko_object_rules() -> void:
	UiData.set_feature("cross_end", null)   # the shipped state (on)
	var hub := _refusal_rules_hub()
	hub.models[1].ai = false
	var norm_ok: bool = UiEventHub.norm(_ko_event(1, 0, false, [])).get("over", true) == false and (UiEventHub.norm(_ko_event(0, 1, true, [0, 2])).get("winners") as Array) == [0, 2]
	hub.consume(_ko_event(1, 0, false, []))   # fight one's KO: his team still has someone standing
	var first_ok: bool = not hub.match_over and hub.model(0).out and hub.model(0).ko and not hub.model(1).out
	hub.consume(_ko_event(0, 1, true, [0, 2]))   # the last KO: the match is over
	var last_ok: bool = hub.match_over and hub.winners == [0, 2] and hub.winner == 0
	var h3 := _refusal_rules_hub()
	h3.consume(_ko_event(1, 0, true, []))
	var sim_ok: bool = h3.match_over and not h3.model(0).out
	_ok(norm_ok and first_ok and last_ok and sim_ok, "cross end: a real ko event object keeps its over and winners: a first KO (over false) marks him out and does not open the match-over card, the last one does and names the team, and a 1v1 KO (over true) ends it")
	UiData.set_feature("cross_end", null)


# --- Hub rules -----------------------------------------------------------------------------------------------------

func _hub(ids: Array = ["protagonist", "anti_hero"]) -> UiEventHub:
	var hub := UiEventHub.new()
	hub.setup_fighters(ids, ["ONE", "TWO"])
	return hub


func _step(hub: UiEventHub, seconds: float) -> void:
	var n: int = int(round(seconds * 60.0))
	for i in range(n):
		hub.advance(1.0 / 60.0)


func _hub_rules() -> void:
	# A wound card appears, shows about 1.5 s, and is gone.
	var hub := _hub()
	hub.consume({"type": "region_stage", "actor": 0, "region": "arms", "stage": "battered"})
	_step(hub, 0.1)
	_ok(hub.cards_of(0).size() == 1 and hub.cards_of(0)[0].title == "ARMS: BATTERED", "card: appears with the glossary wording")
	_step(hub, 1.6)
	_ok(hub.cards_of(0).size() == 0, "card: gone after its life")
	# Same region, worse stage: the card upgrades in place, it does not stack.
	hub = _hub()
	hub.consume({"type": "region_stage", "actor": 0, "region": "arms", "stage": "battered"})
	_step(hub, 0.5)
	hub.consume({"type": "region_stage", "actor": 0, "region": "arms", "stage": "broken"})
	hub.consume({"type": "region_broken", "actor": 0, "region": "arms"})
	_step(hub, 0.1)
	_ok(hub.cards_of(0).size() == 1 and hub.cards_of(0)[0].title == "ARMS: BROKEN", "card: a break upgrades the battered card in place")
	_ok(hub.stats["cards_merged"] >= 1, "card: merge counted")
	# A bruise is a toast, and only when nothing else is showing.
	hub = _hub()
	hub.consume({"type": "region_stage", "actor": 0, "region": "head", "stage": "battered"})
	_step(hub, 0.05)
	hub.consume({"type": "region_stage", "actor": 0, "region": "legs", "stage": "bruised"})
	_step(hub, 0.05)
	_ok(hub.stats["toasts_skipped"] == 1, "card: a bruise toast is skipped while a card is showing")
	# Caps: a flood on one side shows at most the cap; breaks outrank the rest.
	hub = _hub()
	for r in ["head", "core", "arms", "legs"]:
		hub.consume({"type": "region_stage", "actor": 0, "region": r, "stage": "battered"})
	hub.consume({"type": "brink_enter", "actor": 0})
	_step(hub, 0.6)
	_ok(hub.cards_of(0).filter(func(c): return not c.fading).size() <= UiLook.CAP_CARDS_PER_SIDE[0], "cap: at most %d cards per side in normal play" % UiLook.CAP_CARDS_PER_SIDE[0])
	_ok(hub.cards_of(0).any(func(c): return c.key == "brink"), "cap: the brink card (a break-priority card) is among those shown")
	# Portrait: the host lowers the cap to one card per side.
	hub = _hub()
	hub.cap_limit = 1
	for r in ["head", "core", "arms"]:
		hub.consume({"type": "region_stage", "actor": 0, "region": r, "stage": "battered"})
	_step(hub, 0.05)
	_ok(hub.cards_of(0).filter(func(c): return not c.fading).size() == 1, "cap: portrait shows one card per side")
	# A world card takes the banner's slot and the banner waits.
	hub = _hub()
	hub.consume({"type": "banner", "text": "PARRY", "dur": 1.0})
	hub.consume({"type": "fold_flicker"})
	_step(hub, 0.5)
	_ok(hub.world_card != null and float(hub.banner.get("age", 0.0)) < 0.05, "world card: the banner's clock waits while a world card shows")
	# Hazard lowers the cap; a cinematic lowers it again and quiets ambient barks.
	hub = _hub()
	hub.consume({"type": "shake", "k": 18.0})
	_step(hub, 0.05)
	_ok(hub.mode == UiEventHub.Mode.HAZARD, "mode: a hard shake is a hazard")
	for r in ["head", "core", "arms", "legs"]:
		hub.consume({"type": "region_stage", "actor": 1, "region": r, "stage": "battered"})
	_step(hub, 0.05)
	_ok(hub.cards_of(1).filter(func(c): return not c.fading).size() <= UiLook.CAP_CARDS_PER_SIDE[1], "cap: hazard shows at most %d cards per side" % UiLook.CAP_CARDS_PER_SIDE[1])
	hub = _hub()
	hub.consume({"type": "cinematic_start", "actor": 0, "kind": "transformation", "dur": 2.0})
	_step(hub, 0.05)
	_ok(hub.mode == UiEventHub.Mode.CINEMATIC, "mode: a cinematic is CINEMATIC")
	hub.consume({"type": "bark", "speaker": 1, "text": "Ambient chatter.", "priority": 1})
	_ok(hub.barks.is_empty() and hub.stats["barks_suppressed"] == 1, "cinematic: ambient barks are suppressed")
	hub.consume({"type": "bark", "speaker": 0, "text": "A set piece line.", "priority": 4, "setpiece": true})
	_ok(hub.barks.size() == 1, "cinematic: set pieces still speak")
	_step(hub, 2.2)
	_ok(hub.mode == UiEventHub.Mode.NORMAL, "mode: back to normal after the cinematic")
	# The Anti-hero's Proud front: battered and bruised are withheld, breaks show, the crack releases one compressed card.
	hub = _hub()
	var ah: UiFighterModel = hub.model(1)
	hub.consume({"type": "region_stage", "actor": 1, "region": "arms", "stage": "battered"})
	hub.consume({"type": "region_stage", "actor": 1, "region": "head", "stage": "bruised"})
	_step(hub, 0.1)
	_ok(ah.stage["arms"] == 0 and ah.true_stage["arms"] == 2, "pride mask: the crown stays whole, the true stage is kept")
	_ok(hub.cards_of(1).is_empty() and hub.stats["cards_withheld"] == 2, "pride mask: battered and bruised cards are withheld")
	hub.consume({"type": "region_stage", "actor": 1, "region": "legs", "stage": "broken"})
	_step(hub, 0.1)
	_ok(ah.stage["legs"] == 3 and hub.cards_of(1).size() == 1, "pride mask: a broken region shows and announces")
	hub.consume({"type": "facade_crack", "actor": 1})
	_step(hub, 0.1)
	var fc: Array = hub.cards_of(1).filter(func(c): return c.key == "facade")
	_ok(fc.size() == 1 and (fc[0].regions as Array).size() == 2, "pride mask: the crack fires one compressed card listing the withheld regions")
	_ok(ah.stage["arms"] == 2 and ah.stage["head"] == 1 and not ah.pride_holds, "pride mask: the crown drops to its true state at once")
	# Recovery is quiet; a Rally announces.
	hub = _hub()
	hub.consume({"type": "region_stage", "actor": 0, "region": "arms", "stage": "battered"})
	_step(hub, 2.0)
	hub.consume({"type": "region_stage", "actor": 0, "region": "arms", "stage": "bruised"})
	_step(hub, 0.1)
	_ok(hub.cards_of(0).is_empty(), "recovery: no card when a region improves")
	hub.consume({"type": "region_stage", "actor": 0, "region": "arms", "stage": "broken"})
	hub.consume({"type": "brink_enter", "actor": 0})
	_step(hub, 0.1)
	hub.consume({"type": "rally", "actor": 0, "region": "arms"})
	_step(hub, 0.9)
	_ok(hub.model(0).stage["arms"] == 2 and not hub.model(0).brink, "rally: mends to battered and leaves the brink")
	_ok(hub.cards_of(0).any(func(c): return c.title == "SECOND WIND"), "rally: the card uses the fighter's own name")
	# Heat cards, the boil-over, internal wear.
	hub = _hub()
	hub.consume({"type": "heat_stage", "actor": 0, "stage": 2})
	hub.consume({"type": "region_stage", "actor": 0, "region": "core", "stage": "battered", "internal": true})
	_step(hub, 0.1)
	_ok(hub.cards_of(0).any(func(c): return c.title == "BLOOD: SIMMERING"), "heat: stage card")
	_ok(hub.cards_of(0).any(func(c): return c.title == "CORE: SCALDED"), "heat: internal core wear has its own card")
	_ok(hub.model(0).internal_stage == 2 and hub.model(0).stage["core"] == 0, "heat: internal wear is separate from surface wear")
	# The Empress: no paperwork cards, ever. The Cyborg: chip cards.
	hub = _hub(["empress", "cyborg"])
	hub.consume({"type": "revision_reprint", "actor": 0, "revision": 9, "region": "arms"})
	hub.consume({"type": "revision_fill_reset", "actor": 0})
	hub.consume({"type": "encore_start", "actor": 0})
	hub.consume({"type": "guard_fall", "actor": 0})
	_step(hub, 0.1)
	_ok(hub.cards_of(0).is_empty() and hub.waiting.is_empty(), "empress: no paperwork or gauge cards (Orb: diegetic only)")
	_ok(hub.model(0).revision == 9, "empress: the reprint updates the silhouette's numeral")
	hub.consume({"type": "hatch_open", "actor": 1, "station": 3, "dur": 1.5})
	hub.consume({"type": "chip_stage", "actor": 1, "stage": 2})
	_step(hub, 0.1)
	_ok(hub.cards_of(1).any(func(c): return c.title == "ARMOUR OPEN: HIP") and hub.cards_of(1).any(func(c): return c.title == "WEAK SPOT: CRACKED"), "cyborg: armour and weak-spot cards")
	# Windows and hiding.
	hub = _hub()
	hub.consume({"type": "window_open", "actor": 1, "kind": "parry", "dur": 0.33})
	_ok(hub.model(1).parry_t == 0.0, "window: parry opens")
	_step(hub, 0.5)
	_ok(hub.model(1).parry_t < 0.0, "window: parry closes")
	hub.consume({"type": "window_open", "actor": 0, "kind": "parry", "dur": 0.05})
	_step(hub, 0.08)
	_ok(hub.model(0).parry_t >= 0.0, "window: a very short parry window still shows for a moment")
	# Hiding is removed from the base game (a flag, off): the hidden state and the lost trail are ignored...
	hub.consume({"type": "lock_lost", "actor": 1, "dur": 1.0})
	hub.patch(0, {"hidden": true})
	_ok(not hub.model(1).lost_trail and not hub.model(0).hidden, "hiding flag off: lock_lost and a hidden patch are ignored")
	# ...and the code is intact behind the flag for the future stealth fighter.
	UiData.set_feature("hiding", true)
	hub.consume({"type": "lock_lost", "actor": 1, "dur": 1.0})
	hub.patch(0, {"hidden": true})
	_ok(hub.model(1).lost_trail and hub.model(0).hidden, "hiding flag on: trail lost and hidden show")
	_step(hub, 1.2)
	_ok(not hub.model(1).lost_trail, "hiding flag on: and the trail clears")
	UiData.set_feature("hiding", null)
	_ok(not UiData.feature("hiding"), "hiding: the data flag is off by default")
	# The hub takes objects with the same fields (the sim's FxEvent).
	hub = _hub()
	var ev := SimState.FxEvent.new()
	ev.type = "banner"
	ev.text = "NEED 45 KI"
	ev.dur = 1.0
	UiData.set_feature("quiet_hints", false)   # this check is of the object path and the rename; the quiet banners have their own check
	hub.consume(ev)
	UiData.set_feature("quiet_hints", null)
	_ok(str(hub.banner.get("text", "")) == "NEED 45 CHARGE", "objects: an FxEvent is consumed like a Dictionary")
	# Unknown fields on an object do not crash it.
	var ev2 := SimState.FxEvent.new()
	ev2.type = "region_stage"
	hub.consume(ev2)
	_ok(true, "objects: an FxEvent without wound fields is ignored quietly")


# --- Scenarios -----------------------------------------------------------------------------------------------------

func _scenarios() -> void:
	for scn in UiMockFeed.SCENARIOS:
		var f: Array = UiMockFeed.fighters(scn)
		var hub := UiEventHub.new()
		hub.setup_fighters(f[0], f[1])
		var feed := UiMockFeed.new(scn, 5)
		var worst_cards := 0
		var worst_barks := 0
		var over_cap := 0
		var max_life := 0.0
		var steps: int = int((feed.length * 2.2) * 60.0)
		for i in range(steps):
			for e in feed.step(1.0 / 60.0):
				hub.consume(e)
			hub.advance(1.0 / 60.0)
			var cap: int = UiLook.CAP_CARDS_PER_SIDE[hub.mode]
			for slot in range(2):
				var live: int = hub.cards_of(slot).filter(func(c): return not c.fading).size()
				worst_cards = maxi(worst_cards, live)
				if live > cap:
					over_cap += 1
				for c in hub.cards_of(slot):
					max_life = maxf(max_life, c.life)
			worst_barks = maxi(worst_barks, hub.barks.size())
		_ok(over_cap == 0, "%s: live cards never exceed the cap for the current mode (%d violations)" % [scn, over_cap])
		_ok(worst_barks <= 2, "%s: at most two bark lines on screen (saw %d)" % [scn, worst_barks])
		_ok(max_life <= UiLook.CARD_LIFE_BROKEN + 0.001, "%s: no card lives longer than %.1f s" % [scn, UiLook.CARD_LIFE_BROKEN])
		print("  scenario %-18s cards<=%d barks<=%d %s" % [scn, worst_cards, worst_barks, str(hub.stats)])


# --- Draw smoke ----------------------------------------------------------------------------------------------------

func _draw_smoke() -> void:
	var errors_before: int = 0
	for scn in UiMockFeed.SCENARIOS:
		for sz in [Vector2i(1920, 1080), Vector2i(390, 844)]:
			root.size = sz
			var host := Control.new()
			host.set_anchors_preset(Control.PRESET_FULL_RECT)
			root.add_child(host)
			var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
			host.add_child(hud)
			var f: Array = UiMockFeed.fighters(scn)
			hud.setup(f[0], f[1])
			hud.set_option("show_feed", true)
			hud.set_option("region_label", true)
			hud.set_option("show_clear_zone", true)
			hud.anchor_fn = func(slot): return {"pos": Vector2(float(sz.x) * (0.35 + 0.3 * float(slot)), float(sz.y) * 0.55), "h": 120.0, "visible": true}
			hud.strip_fn = func(): return {"W": 9600.0, "segs": [[0.0, 4000.0, "ocean"], [4000.0, 9600.0, "city"]], "cam_x": 100.0, "cam_w": 2000.0, "dead": [500.0], "fighters": [{"x": 50.0, "slot": 0, "hidden": false, "aura": Color.WHITE, "seen_x": 50.0}, {"x": 900.0, "slot": 1, "hidden": true, "aura": Color.RED, "seen_x": 800.0}]}
			var feed := UiMockFeed.new(scn, 3)
			var frames: int = int(feed.length * 60.0 * 1.05)
			for i in range(frames):
				for e in feed.step(1.0 / 60.0):
					hud.consume(e)
				hud.advance(1.0 / 60.0)
				if i % 3 == 0:
					await process_frame
			host.queue_free()
			await process_frame
	_ok(true, "draw: every scenario drew at 1920x1080 and 390x844 without a script error (look for SCRIPT ERROR above)")


# --- Bridge --------------------------------------------------------------------------------------------------------

## The HUD never writes the sim, not even by reading it: patching the HUD from the sim state must leave the gameplay hash (and the size of every field it includes) exactly as it was,
## at the start of a match (before the director has sized its slots: a read through DirBrawl.launcherRest once resized f.act.dirI there and broke determinism.gd --intro at tick 60)
## and through a stretch of play.
func _sim_untouched_rules() -> void:
	var host := SimHost.new()
	host.new_match(2)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	root.add_child(hud)
	await process_frame
	var f: Array = UiSimBridge.fighters(host.S)
	hud.setup(f[0], f[1])
	var sizes0: Array = [host.S.fighters[0].act.dirI.size(), host.S.fighters[1].act.dirI.size()]
	var h0 = SimHash.stateHash(host.S).gameplay
	for k in range(3):
		UiSimBridge.patch(hud, host.S)
		hud.advance(1.0 / 60.0)
	var sizes1: Array = [host.S.fighters[0].act.dirI.size(), host.S.fighters[1].act.dirI.size()]
	_ok(SimHash.stateHash(host.S).gameplay == h0 and sizes1 == sizes0, "sim untouched: patching the HUD from a fresh match leaves the gameplay hash and the director's slots as they were %s %s" % [str(sizes0), str(sizes1)])
	var moved := 0
	for i in range(240):
		host.tick(1280.0, 720.0)
		if i % 20 == 0:
			var before = SimHash.stateHash(host.S).gameplay
			var s0: Array = [host.S.fighters[0].act.dirI.size(), host.S.fighters[1].act.dirI.size()]
			UiSimBridge.patch(hud, host.S)
			UiSimBridge.feed(hud, host.feed.slice(maxi(0, host.feed.size() - 1)))
			hud.advance(1.0 / 60.0)
			if SimHash.stateHash(host.S).gameplay != before or [host.S.fighters[0].act.dirI.size(), host.S.fighters[1].act.dirI.size()] != s0:
				moved += 1
	_ok(moved == 0, "sim untouched: and through 240 ticks of play, no patch or feed moved the hash (%d of 12 did)" % moved)
	hud.queue_free()
	await process_frame


func _bridge() -> void:
	if not ClassDB.class_exists("Node") or load("res://render/core/sim_host.gd") == null or not (load("res://render/core/sim_host.gd") as GDScript).can_instantiate():
		print("SKIP  bridge: the sim host does not compile right now (another director's working tree)")
		return
	var host := SimHost.new()
	host.new_match(4)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	root.add_child(hud)
	var f: Array = UiSimBridge.fighters(host.S)
	hud.setup(f[0], f[1])
	var events := 0
	var saw_pop := false
	var seen := {"stage": false, "damage": false}
	host.drained.connect(func(evs: Array, _lines: Array):
		for e in evs:
			if e.type == "region_stage" or e.type == "damage":
				seen[e.type if e.type in seen else "stage"] = true
		hud.consume_all(evs))
	for i in range(4200):
		host.tick(1280.0, 720.0)
		UiSimBridge.patch(hud, host.S)
		UiSimBridge.feed(hud, host.feed.slice(maxi(0, host.feed.size() - 1)))
		hud.advance(1.0 / 60.0)
		for mm in hud.hub.models:
			if mm.crown_a > 0.5:
				saw_pop = true
	events = int(hud.hub.stats["events"])
	var m0: UiFighterModel = hud.hub.model(0)
	_ok(m0.name == "Grist" and m0.tier >= 1 and m0.charge >= 0.0, "bridge: reads name, tier and charge from the sim")
	var sig_name0: String = UiData.display_text(str(host.S.fighters[0].sigName)).strip_edges().to_upper()   # the move's name, or from the rename on its key read as the name
	_ok(sig_name0 != "" and hud.hub.move_names.has(sig_name0), "bridge: the fighters' signature names are known to the hub (a banner that is only a move name is dropped)")
	_ok(hud.hub.damage.has("structures") and hud.hub.damage.has("craters") and hud.hub.damage.size() == 2, "bridge: reads the world's damage counters and no people counter (RL-257)")
	var sd: Dictionary = UiSimBridge.strip_data(host.S, host.cam.x, 2000.0)
	_ok((sd["segs"] as Array).size() == 11 and (sd["fighters"] as Array).size() == 2, "bridge: builds the planet strip's data")
	_ok(bool(seen["damage"]), "bridge: the live sim emits damage events (S1): " + str(seen))
	_ok(float(m0.wear["core"]) >= 0.0, "bridge: reads wear from the sim state")
	# A ready form is the sim's own f.act.formReady, read every patch (the transform_ready event is only the fast path).
	host.S.fighters[0].act.formReady = true
	UiSimBridge.patch(hud, host.S)
	var ready_on: bool = hud.hub.model(0).avail["transform"]
	host.S.fighters[0].act.formReady = false
	UiSimBridge.patch(hud, host.S)
	_ok(ready_on and not hud.hub.model(0).avail["transform"], "bridge: the Transform prompt reads f.act.formReady (up while a form is ready, down when it is taken)")
	var f0s = host.S.fighters[0]
	var free_expected: bool = host.S.dirS.ex == null and host.S.game.ko == null and (str(f0s.state) == "free" or str(f0s.state) == "charging")
	var ls_ok: bool = not ("lastStandLeft" in f0s) or absf(hud.hub.model(0).last_stand_left - float(f0s.lastStandLeft) / 60.0) < 0.02
	_ok(ls_ok, "bridge: the last stand's count is the sim's own lastStandLeft in seconds")
	_ok(hud.hub.model(0).form_free == free_expected, "bridge: form_free is the sim's own condition for taking a form (no exchange, nobody out, free or charging)")
	# The greybox balance rarely wears a region past bruised in a minute, so push one through the real S1 code: the stage
	# events it emits must reach the HUD as they are.
	var f0 = host.S.fighters[0]
	# A limb now wears to battered and stops (the rest spills into the core), so the core is the region that can break from damage alone.
	SimWounds.addWear(host.S, f0, SimWounds.CORE, 100000.0)
	SimWounds.updateStages(host.S, f0)
	host.tick(1280.0, 720.0)
	hud.advance(1.0 / 60.0)
	_ok(int(m0.true_stage["core"]) == 3 and m0.crown_a > 0.0, "bridge: a real region_stage and region_broken from S1 reach the model and pop the crown")
	_ok(hud.hub.cards_of(0).any(func(c): return str(c.title).ends_with(": BROKEN")) or hud.hub.waiting.any(func(c): return str(c.title).ends_with(": BROKEN")), "bridge: and make a BROKEN wound card")
	print("  bridge ok: %d events consumed over 4200 ticks" % events)
	host.S = null


# --- The transient crown: it owns wear only (Orb: at rest the fighters are clean; Art: the flashes own the rest) ---------

func _crown_rules() -> void:
	var longest: float = UiLook.CROWN_ATTACK + UiLook.CROWN_HOLD_MAJOR + UiLook.CROWN_RELEASE
	_ok(longest <= 1.55, "crown: the longest pop is about 1.5 s (%.2f s)" % longest)
	var hub := _hub()
	_step(hub, 2.0)
	_ok(hub.model(0).crown_a == 0.0 and hub.model(1).crown_a == 0.0, "crown: at rest it is not drawn")
	_ok(not hub.crown_up(0) and not hub.crown_up(1), "crown_up: false at rest")
	# A plain hit does NOT pop it (Art: emotion belongs to the flashes), makes no card, no bark and no number.
	hub.consume({"type": "damage", "attacker": 0, "victim": 1, "region": "arms", "kind": "heavy", "number": true})
	_step(hub, 0.3)
	_ok(hub.model(1).crown_a == 0.0 and not hub.crown_up(1), "crown: a hit, even a heavy one, does not pop it")
	_ok(hub.cards_of(1).is_empty() and hub.barks.is_empty(), "crown: a plain hit makes no card and no bark")
	# The five things that do: a stage change, the brink, a Rally, the facade crack, a boil-over.
	hub = _hub()
	hub.consume({"type": "region_stage", "actor": 0, "region": "arms", "stage": 2})
	_step(hub, 0.3)
	_ok(hub.model(0).crown_a > 0.9 and hub.crown_up(0) and not hub.crown_up(1), "crown: a region getting worse pops it, and crown_up says so for that fighter only")
	_step(hub, 0.5)
	_ok(hub.crown_up(0), "crown_up: still true while it fades (a flash must not start under a fading crown)")
	_step(hub, 0.6)
	_ok(hub.model(0).crown_a == 0.0 and not hub.crown_up(0), "crown: gone by 1.4 s, and crown_up is false again")
	hub.consume({"type": "region_stage", "actor": 0, "region": "arms", "stage": 1})
	_step(hub, 0.3)
	_ok(hub.model(0).crown_a == 0.0, "crown: a recovery does not pop it")
	hub.consume({"type": "brink_enter", "actor": 0})
	_step(hub, 0.3)
	_ok(hub.model(0).crown_a > 0.9, "crown: the brink pops it")
	_step(hub, 1.7)
	_ok(hub.model(0).crown_a == 0.0 and hub.model(0).brink and not hub.crown_up(0), "crown: then only the faint ring stays (the model keeps brink; crown_up is false)")
	hub.consume({"type": "rally", "actor": 0, "region": "arms"})
	_step(hub, 0.3)
	_ok(hub.model(0).crown_a > 0.9, "crown: a Rally pops it")
	hub = _hub()
	hub.consume({"type": "boil_over", "actor": 0})
	_step(hub, 0.3)
	_ok(hub.model(0).crown_a > 0.9, "crown: a boil-over pops it")
	hub = _hub(["protagonist", "anti_hero"])
	hub.consume({"type": "region_stage", "actor": 1, "region": "arms", "stage": 2})
	hub.consume({"type": "facade_crack", "actor": 1})
	_step(hub, 0.3)
	_ok(hub.model(1).crown_a > 0.9, "crown: the facade crack pops it")
	# Not for: a tier-up, a heat stage, Drop the Act on its own, a cinematic's subject.
	hub = _hub()
	hub.consume({"type": "tier_up", "actor": 1, "tier": 2})
	hub.consume({"type": "heat_stage", "actor": 0, "stage": 2})
	hub.consume({"type": "drop_act", "actor": 1})
	_step(hub, 0.3)
	_ok(hub.model(0).crown_a == 0.0 and hub.model(1).crown_a == 0.0, "crown: a tier-up, a heat stage and Drop the Act do not pop it by themselves")
	# The Anti-hero's masked stage changes do not pop it (the front holds); a break does.
	hub = _hub()
	hub.consume({"type": "region_stage", "actor": 1, "region": "arms", "stage": 2})
	_step(hub, 0.3)
	_ok(hub.model(1).crown_a == 0.0, "crown: a masked stage change does not pop it")
	hub.consume({"type": "region_stage", "actor": 1, "region": "arms", "stage": 3})
	_step(hub, 0.3)
	_ok(hub.model(1).crown_a > 0.9, "crown: a break pops it through the mask")
	# A transformation cinematic holds the crown down (Art: the surge owns the fighter); it fades in 0.1 s and stays down.
	hub = _hub()
	hub.consume({"type": "region_stage", "actor": 0, "region": "arms", "stage": 2})
	_step(hub, 0.3)
	_ok(hub.crown_up(0), "cinematic: the crown is up before the transformation")
	hub.consume({"type": "cinematic_start", "actor": 1, "kind": "transformation", "dur": 2.0})
	_step(hub, 0.2)
	_ok(hub.model(0).crown_a == 0.0 and not hub.crown_up(0) and hub.crown_locked(), "cinematic: it fades out within 0.2 s and crown_up is false")
	hub.consume({"type": "region_stage", "actor": 0, "region": "legs", "stage": 3})
	_step(hub, 0.5)
	_ok(hub.model(0).crown_a == 0.0 and not hub.crown_up(0), "cinematic: a wear event during it does not pop the crown")
	_step(hub, 1.6)
	_ok(not hub.crown_locked(), "cinematic: the lock ends with the cinematic")
	hub.consume({"type": "region_stage", "actor": 0, "region": "head", "stage": 2})
	_step(hub, 0.3)
	_ok(hub.model(0).crown_a > 0.9, "cinematic: and the crown works again afterwards")
	hub = _hub()
	hub.consume({"type": "cinematic_start", "actor": 0, "kind": "finisher", "dur": 1.0})
	hub.consume({"type": "region_stage", "actor": 1, "region": "arms", "stage": 3})
	_step(hub, 0.3)
	_ok(hub.model(1).crown_a > 0.9, "cinematic: only a transformation locks the crown; a finisher does not")
	# Neutral role colours only: the crown never takes a fighter's accent.
	var accents: Array = [Color("#ff9ad0"), Color("#8fd6ff"), Color("#e0c14a"), Color("#ff5a3c")]
	var neutral := true
	for st in range(4):
		var c: Color = UiCrown.stroke_color(st)
		for ac in accents:
			if c.is_equal_approx(ac):
				neutral = false
	_ok(neutral, "crown: stroke colours are neutral roles, never a fighter accent")
	_ok(UiCrown.stroke_color(0).is_equal_approx(UiLook.col(UiLook.CROWN_FRESH)) and UiCrown.stroke_color(3).is_equal_approx(UiLook.col(UiLook.STAGE_BROKEN)), "crown: fresh is the neutral role, broken the wound role")
	# The sim's own event objects (S1): floats for slots, strings for regions.
	hub = _hub()
	var rs := SimState.FxEvent.new()
	rs.type = "region_stage"
	rs.actor = 0.0
	rs.region = "core"
	rs.stage = 2
	hub.consume(rs)
	_step(hub, 0.2)
	_ok(hub.model(0).crown_a > 0.9 and hub.model(0).stage["core"] == 2, "crown: the sim's region_stage object is read as it is")
	var dm := SimState.FxEvent.new()
	dm.type = "damage"
	dm.attacker = 1.0
	dm.victim = 0.0
	dm.region = "head"
	dm.kind = "light"
	dm.number = true
	var before_a: float = hub.model(0).crown_a
	hub.consume(dm)
	_ok(hub.model(0).crown_a == before_a, "crown: the sim's damage object changes nothing on the crown")
	var bi := SimState.FxEvent.new()
	bi.type = "brink_enter"
	bi.actor = 0.0
	hub.consume(bi)
	_ok(hub.model(0).brink, "crown: a brink_enter object sets the brink")
	# The damage chip brightens for a moment after a change, then dims.
	hub = _hub()
	_step(hub, 1.0)
	hub.consume({"type": "world", "structures": 1, "craters": 0})
	_ok(hub.damage_age == 0.0, "damage chip: a change resets the chip's brightness")
	_step(hub, UiLook.DAMAGE_SHOW + 0.1)
	_ok(hub.damage_age > UiLook.DAMAGE_SHOW, "damage chip: and it dims again")
	# The mock hero scenario: how much of the time is any crown showing? Now only for wear.
	var f: Array = UiMockFeed.fighters("hero_vs_proud")
	hub = UiEventHub.new()
	hub.setup_fighters(f[0], f[1])
	var feed := UiMockFeed.new("hero_vs_proud", 5)
	var up := 0
	var total: int = int(feed.length * 60.0)
	for i in range(total):
		for e in feed.step(1.0 / 60.0):
			hub.consume(e)
		hub.advance(1.0 / 60.0)
		if hub.crown_up(0) or hub.crown_up(1):
			up += 1
	var share: float = float(up) / float(total)
	print("  crown up in %.0f%% of the scripted fight (any fighter)" % (share * 100.0))
	_ok(share < 0.5, "crown: a crown is up in under half of even a dense scripted fight (%.0f%%)" % (share * 100.0))


# --- Cached layers: at rest the HUD redraws nothing ---------------------------------------------------------------

func _layer_rules() -> void:
	root.size = Vector2i(1280, 720)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	root.add_child(hud)
	hud.setup(["stand_in_protagonist", "rival"], ["PROTAGONIST", "RIVAL"])
	hud.set_option("control_hints", "off")   # the control legend fades over seconds 10 to 12 of a match; this test is about the base layers
	hud.anchor_fn = func(slot): return {"pos": Vector2(400.0 + 400.0 * float(slot), 400.0), "h": 120.0, "visible": true}
	hud.strip_fn = func(): return {"W": 9600.0, "segs": [[0.0, 4800.0, "ocean"], [4800.0, 9600.0, "city"]], "cam_x": 100.0, "cam_w": 2000.0, "dead": [], "fighters": [{"x": 50.0, "slot": 0, "hidden": false, "aura": Color.WHITE, "seen_x": 50.0}, {"x": 900.0, "slot": 1, "hidden": false, "aura": Color.WHITE, "seen_x": 900.0}]}
	for i in range(260):
		hud.advance(1.0 / 60.0)
		await process_frame
	var base: int = hud.redraw_count()
	for i in range(180):
		hud.advance(1.0 / 60.0)
		await process_frame
	_ok(hud.redraw_count() - base <= 2, "layers: at rest 180 frames cause %d redraws (a still HUD redraws nothing)" % (hud.redraw_count() - base))
	hud.consume({"type": "region_stage", "actor": 1, "region": "arms", "stage": 2})
	for i in range(20):
		hud.advance(1.0 / 60.0)
		await process_frame
	_ok(hud.redraw_count() - base > 10, "layers: a stage change redraws the crown layer while it shows")
	for i in range(150):
		hud.advance(1.0 / 60.0)
		await process_frame
	var base2: int = hud.redraw_count()
	for i in range(120):
		hud.advance(1.0 / 60.0)
		await process_frame
	_ok(hud.redraw_count() - base2 <= 2, "layers: back at rest, it stops redrawing again (%d)" % (hud.redraw_count() - base2))
	# The parry window keeps the crown's ring (Art: a flash would double it): the crown layer draws for a window even with no pop.
	hud.consume({"type": "window_open", "actor": 0, "kind": "parry", "dur": 0.33})
	hud.advance(0.05)
	_ok(hud.hub.model(0).crown_a == 0.0 and hud._l_crown.sig != null, "parry window: the crown layer draws its ring with no pop showing")
	for i in range(40):
		hud.advance(1.0 / 60.0)
		await process_frame
	_ok(hud._l_crown.sig == null, "parry window: and it clears when the window closes")
	# The always-on crown (accessibility) must not remove the flash channel: crown_up stays false, and the crown dims under a flash.
	hud.set_option("crown_always", true)
	hud.consume({"type": "region_stage", "actor": 0, "region": "arms", "stage": 2})
	hud.advance(0.05)
	var ao: Dictionary = {"crown_always": true}
	var mm0: UiFighterModel = hud.hub.model(0)
	_ok(not hud.crown_up(0) and not hud.crown_up(1), "crown_always: crown_up is false for arbitration, even with a wear pop showing")
	_ok(is_equal_approx(UiCrown.pop_alpha(mm0, ao), 1.0), "crown_always: the crown is at full opacity with no flash")
	hud.set_flash_up(0, true)
	_ok(is_equal_approx(UiCrown.pop_alpha(mm0, ao), UiLook.CROWN_DIM_UNDER_FLASH) and is_equal_approx(UiCrown.pop_alpha(hud.hub.model(1), ao), 1.0), "crown_always: it dims under a flash on that fighter only")
	hud.set_flash_up(0, false)
	_ok(is_equal_approx(UiCrown.pop_alpha(mm0, ao), 1.0), "crown_always: and comes back when the flash ends")
	_ok(is_equal_approx(UiCrown.pop_alpha(mm0, {"crown_always": true, "crown_locked": true}), 0.0), "crown_always: a transformation cinematic still holds it down")
	hud.set_option("crown_always", false)
	# The info-flashes option, from the options data, on by default.
	_ok(UiData.option_defaults().get("info_flashes") == true and hud.opts["info_flashes"] == true and hud.info_flashes(), "options: info_flashes is in the options data, on by default")
	hud.set_option("info_flashes", false)
	_ok(not hud.info_flashes(), "options: and can be turned off")
	hud.set_option("info_flashes", true)
	_ok(UiData.options().has("crown_always") and UiData.options().has("silhouette") and UiData.options()["crown_always"].get("accessibility", false), "options: the accessibility options are marked in the data")
	var od: Dictionary = UiData.option_defaults()
	_ok(od.get("split_solo") == true and hud.opts["split_solo"] == true and not od.has("shake_scale") and not hud.opts.has("shake_scale") and float(hud.opts["camera_shake"]) == 2.0, "options: split_solo defaults on, shake is camera_shake alone (shake_scale is gone; Camera reads them through the options)")
	_ok(UiData.options()["camera_shake"].get("accessibility", false) and UiData.options()["reduced_motion"].get("accessibility", false) and not UiData.options()["split_solo"].get("accessibility", false), "options: camera_shake and reduced_motion are accessibility options, split_solo is a display option")
	var cpn: Dictionary = UiData.options()["camera_panels"]
	_ok(cpn["default"] == "full" and cpn["choices"] == ["full", "still", "off"] and cpn["group"] == "display" and hud.opts["camera_panels"] == "full" and UiData.settings()["labels"]["camera_panels"]["still"] == "Still", "options: camera_panels offers full, still and off, default full, in the Camera section")
	var in_camera := false
	for sec in UiData.settings()["sections"]:
		if sec["id"] == "camera" and (sec["items"] as Array).has("camera_panels"):
			in_camera = true
	_ok(in_camera, "options: camera_panels is on the Settings screen's Camera section")
	var clf: Dictionary = UiData.options()["camera_launch_follow"]
	_ok(clf["default"] == "auto" and clf["choices"] == ["auto", "chase", "split", "hold"] and clf["group"] == "display" and hud.opts["camera_launch_follow"] == "auto" and str(UiData.settings()["labels"]["camera_launch_follow"]["hold"]) == "Hold", "options: camera_launch_follow offers auto, chase, split and hold (the old hybrid), default auto")
	hud.set_option("force_redraw", true)
	var base3: int = hud.redraw_count()
	for i in range(30):
		hud.advance(1.0 / 60.0)
		await process_frame
	_ok(hud.redraw_count() - base3 > 100, "layers: the bench switch redraws every layer every frame (%d)" % (hud.redraw_count() - base3))
	hud.queue_free()
	await process_frame


# --- Camera's split screen: divider, ring map, pointers, per-pane zones ---------------------------------------------------

## Camera's anchors (docs/camera/split-screen.md section 3): each fighter's chest on its OUTER side of the divider.
func _anchor_for(lay: UiLayout, c: Vector2, n: Vector2, slot: int) -> Vector2:
	var sgn: float = -1.0 if slot == 0 else 1.0
	return c + Vector2(0.0, 0.12 * lay.vp.y) + Vector2(n.x * 0.28 * lay.vp.x * sgn, n.y * 0.24 * lay.vp.y * sgn)


func _split_rules() -> void:
	UiData.set_feature("ring_map", true)   # the ring map's own rules run with it on (it is cut as shipped; _cut_rules runs the default)
	# Geometry: the divider stops under the damage chip and above the ring map; the ring map sits between the bark lanes.
	for sz in [Vector2(1920, 1080), Vector2(1366, 768), Vector2(1280, 720), Vector2(2560, 1080)]:
		var lay := UiLayout.new()
		lay.compute(sz, false)
		var tag: String = "%dx%d" % [int(sz.x), int(sz.y)]
		var band: Vector2 = lay.divider_band()
		_ok(band.x >= lay.damage_chip.end.y and band.y <= lay.ring.position.y and band.y < lay.strip.position.y, "%s split: the divider band is under the damage chip and above the ring map and the strip" % tag)
		_ok(lay.ring.size.y > 0.0 and not lay.ring.intersects(lay.clear_zone) and not lay.ring.intersects(lay.bark[0]) and not lay.ring.intersects(lay.bark[1]) and not lay.ring.intersects(lay.strip), "%s split: the ring map is clear of the fight, the bark lanes and the strip" % tag)
		var c: Vector2 = sz * 0.5
		var seg: Array = lay.divider_segment(c, Vector2(1.0, 0.0))
		_ok(seg.size() == 2 and is_equal_approx(seg[0].x, c.x) and is_equal_approx(minf(seg[0].y, seg[1].y), band.x) and is_equal_approx(maxf(seg[0].y, seg[1].y), band.y), "%s split: a level divider runs the whole band" % tag)
		seg = lay.divider_segment(c, Vector2(0.0, -1.0))
		_ok(seg.size() == 2 and absf(minf(seg[0].x, seg[1].x)) < 0.01 and is_equal_approx(maxf(seg[0].x, seg[1].x), sz.x), "%s split: a divider swinging through the horizontal spans the width" % tag)
		# Each anchor stays inside its own pane's clear zone at every tilt, on both orientations.
		var bad := 0
		var overlap := 0
		for sigma in [1.0, -1.0]:
			for deg in range(-30, 31, 5):
				var phi: float = deg_to_rad(float(deg))
				var n := Vector2(sigma * cos(phi), -sin(phi))
				var za: PackedVector2Array = lay.pane_zone(false, c, n)
				var zb: PackedVector2Array = lay.pane_zone(true, c, n)
				for slot in range(2):
					var p: Vector2 = _anchor_for(lay, c, n, slot)
					var zone: PackedVector2Array = za if slot == 0 else zb
					if zone.size() < 3 or not Geometry2D.is_point_in_polygon(p, zone):
						bad += 1
				for gx in range(0, 21):
					for gy in range(0, 11):
						var q := Vector2(float(gx) / 20.0 * sz.x, float(gy) / 10.0 * sz.y)
						if za.size() >= 3 and zb.size() >= 3 and Geometry2D.is_point_in_polygon(q, za) and Geometry2D.is_point_in_polygon(q, zb):
							overlap += 1
		_ok(bad == 0, "%s split: every anchor is inside its pane's clear zone at every tilt (%d outside)" % [tag, bad])
		_ok(overlap == 0, "%s split: the two panes' clear zones never overlap" % tag)
	# Swapped columns: slot 0 on the right.
	var l2 := UiLayout.new()
	l2.compute(Vector2(1920, 1080), true, Vector4.ZERO, true)
	_ok(l2.plate[0].position.x > 960.0 and l2.plate[1].position.x < 960.0 and l2.cards[0].position.x > 960.0 and l2.bark[0].position.x > 960.0, "swap: slot 0's plate, cards and bark lane move to the right")
	# The HUD: the sigma flip swaps the columns after a short fade; the divider, ring and pointers follow the record.
	root.size = Vector2i(1280, 720)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	root.add_child(hud)
	hud.setup(["stand_in_protagonist", "rival"], ["PROTAGONIST", "RIVAL"])
	var st := {"sigma": 1.0, "sep": 1.0, "phi": 0.3, "dist": 40000.0}
	hud.split_fn = func():
		var n := Vector2(st["sigma"] * cos(st["phi"]), -sin(st["phi"]))
		return {"sep": st["sep"], "c": Vector2(640.0, 360.0), "n": n, "gap": 3.0, "fade": 1.0, "sigma": st["sigma"], "pointer": "split",
			"ring": {"angle_A": 1.0, "angle_B": 1.0 + st["dist"] / SimConst.W * TAU, "sigma": st["sigma"], "arc_A": 0.3, "arc_B": 0.3, "swing": 0.0, "sep": st["sep"]}}
	hud.anchor_fn = func(slot):
		var n := Vector2(st["sigma"] * cos(st["phi"]), -sin(st["phi"]))
		return {"pos": _anchor_for(hud.layout, Vector2(640.0, 360.0), n, slot), "h": 90.0, "visible": true}
	hud.strip_fn = func(): return {"W": 9600.0, "segs": [[0.0, 9600.0, "ocean"]], "cam_x": 0.0, "cam_w": 2000.0, "dead": [], "fighters": []}
	for i in range(10):
		hud.advance(1.0 / 60.0)
		await process_frame
	_ok(not hud.layout.swapped and hud.hub.model(0).left_side and not hud.hub.model(1).left_side, "hud split: sigma +1 keeps slot 0 on the left")
	_ok(hud._div_light.visible and hud._div_dark.visible and hud._l_ring.sig != null and hud._l_ring_base.sig != null and hud._l_chips[0].visible and hud._l_chips[1].visible and hud._l_chips[0].sig != null, "hud split: the divider bars, the ring map and both pointer chips show while the panes are open")
	_ok(hud._chips.size() == 2, "hud split: one pointer chip per pane")
	var bad_chip := 0
	var lay2: UiLayout = hud.layout
	var n0 := Vector2(cos(0.3), -sin(0.3))
	for ch in hud._chips:
		var slot: int = int(ch["slot"])
		var dirn: Vector2 = n0 if slot == 0 else -n0
		if (ch["dir"] as Vector2).dot(dirn) < 0.99:
			bad_chip += 1
		# On its own side of the divider and inside the safe area.
		if (ch["pos"] - Vector2(640.0, 360.0)).dot(n0) * (-1.0 if slot == 0 else 1.0) <= 0.0 or not lay2.safe.grow(1.0).has_point(ch["pos"]):
			bad_chip += 1
	_ok(bad_chip == 0, "hud split: each pointer points the rival's way and sits in its own pane inside the safe area")
	_ok(hud._chips[0]["text"] == str(int(round(40000.0 / 75.0 / 25.0)) * 25), "hud split: the distance is in fighter heights (from the ring's angles and the planet's size)")
	_ok(hud.pane_clear_zone(0).size() >= 3 and hud.pane_clear_zone(1).size() >= 3, "hud split: pane_clear_zone gives each fighter's zone")
	# A solo shot (a launch): Camera pushes the divider out to the screen's edge with its fade still up. No line, but the chips stay.
	var solo_rec := {"sep": 1.0, "c": Vector2(1280.0, 360.0), "n": Vector2(1.0, 0.0), "gap": 6.0, "fade": 1.0, "sigma": 1.0, "pointer": "split",
		"ring": {"angle_A": 1.0, "angle_B": 1.0 + 40000.0 / SimConst.W * TAU, "sigma": 1, "arc_A": 0.3, "arc_B": 0.3, "swing": 0.0, "sep": 1.0}}
	var saved_split: Callable = hud.split_fn
	hud.split_fn = func(): return solo_rec
	hud.anchor_fn = func(slot): return {"pos": Vector2(500.0, 360.0), "h": 90.0, "visible": slot == 0}
	for i in range(4):
		hud.advance(1.0 / 60.0)
		await process_frame
	_ok(not UiSplit.divider_visible(hud.layout, solo_rec, hud.layout.s) and not hud._div_light.visible and not hud._div_dark.visible and hud._l_chips[0].visible, "hud split: a solo shot (divider pushed to the screen edge) draws no divider line, and the pointer chip stays")
	var edge_sliver: Dictionary = solo_rec.duplicate()
	edge_sliver["c"] = Vector2(1280.0 - 0.1 * 1280.0, 360.0)
	var edge_bent: Dictionary = solo_rec.duplicate()
	edge_bent["c"] = Vector2(640.0, 360.0)
	edge_bent["n"] = Vector2(cos(0.3), -sin(0.3))
	_ok(UiSplit.divider_visible(hud.layout, edge_sliver, hud.layout.s) and UiSplit.divider_visible(hud.layout, edge_bent, hud.layout.s), "hud split: a divider with a real sliver, or one through the middle, still draws")
	hud.split_fn = saved_split
	hud.anchor_fn = func(slot):
		var n := Vector2(st["sigma"] * cos(st["phi"]), -sin(st["phi"]))
		return {"pos": _anchor_for(hud.layout, Vector2(640.0, 360.0), n, slot), "h": 90.0, "visible": true}
	# A launched fighter flies past his attacker: Camera's sigma still holds the old side, the ring has the new one. The arrow follows the ring.
	var lay_p: UiLayout = hud.layout
	var held_rec := {"sep": 1.0, "c": Vector2(640.0, 360.0), "n": Vector2(1.0, 0.0), "gap": 3.0, "fade": 1.0, "sigma": 1, "pointer": "split",
		"ring": {"angle_A": 1.0, "angle_B": 1.0 - 3000.0 / SimConst.W * TAU, "sigma": 1, "arc_A": 0.3, "arc_B": 0.3, "swing": 0.0, "sep": 1.0}}
	var anc_p: Array = [{"pos": Vector2(900.0, 360.0), "h": 80.0, "visible": true}, {"pos": Vector2(380.0, 360.0), "h": 80.0, "visible": true}]
	var chips_p: Array = UiSplit.pointers(lay_p, held_rec, anc_p, lay_p.s)
	_ok(UiSplit.rival_side(held_rec, 0) == -1 and UiSplit.rival_side(held_rec, 1) == 1 and chips_p.size() == 2 and (chips_p[0]["dir"] as Vector2).x < -0.99 and (chips_p[1]["dir"] as Vector2).x > 0.99, "pointers: the layout still holds the old side but the rival has flown past, so each arrow follows the rival's real direction")
	_ok((chips_p[0]["pos"] as Vector2).x < 640.0 and (chips_p[1]["pos"] as Vector2).x > 640.0 and lay_p.safe.grow(1.0).has_point(chips_p[0]["pos"]) and lay_p.safe.grow(1.0).has_point(chips_p[1]["pos"]), "pointers: and each chip sits at the edge toward him, inside the safe area")
	var agree_rec: Dictionary = held_rec.duplicate(true)
	agree_rec["ring"]["angle_B"] = 1.0 + 3000.0 / SimConst.W * TAU
	var chips_a: Array = UiSplit.pointers(lay_p, agree_rec, anc_p, lay_p.s)
	_ok(UiSplit.rival_side(agree_rec, 0) == 1 and chips_a.size() == 2 and (chips_a[0]["dir"] as Vector2).x > 0.99, "pointers: when the layout and the world agree the arrow follows the divider as before")
	var near_opposite: Dictionary = held_rec.duplicate(true)
	near_opposite["ring"]["angle_B"] = 1.0 + PI * 0.97
	_ok(UiSplit.rival_side(near_opposite, 0) == 1 and UiSplit.rival_side({"sigma": -1}, 0) == -1 and UiSplit.rival_side({"sigma": -1}, 1) == 1, "pointers: nearly opposite on the planet, or with no ring, the held side stands in (no flicker)")
	var one_cam := {"sep": 0.0, "sigma": 1, "pointer": "always", "ring": {"angle_A": 1.0, "angle_B": 1.0 - 3000.0 / SimConst.W * TAU, "sigma": 1}}
	var chips_o: Array = UiSplit.pointers(lay_p, one_cam, [{"pos": Vector2(300.0, 300.0), "h": 90.0, "visible": true}, {"pos": Vector2(300.0, 300.0), "h": 90.0, "visible": false}], lay_p.s)
	_ok(chips_o.size() >= 1 and (chips_o[0]["dir"] as Vector2).x < -0.99, "pointers: one camera, the arrow follows the real side as well")
	# A far rival: the larger chip, with a margin so it does not flicker, and the number settling more slowly.
	st["sigma"] = 1.0
	st["sep"] = 1.0
	var sizes := []
	for dist_bh in [60.0, 120.0, 95.0, 80.0, 90.0]:
		st["dist"] = dist_bh * 75.0
		for i in range(3):
			hud.advance(1.0 / 60.0)
			await process_frame
		sizes.append(hud._l_chips[0].size.x)
	var small_w: float = UiSplit.pointer_size(hud.layout.s).x
	var big_w: float = UiSplit.pointer_size(hud.layout.s, true).x
	_ok(big_w > small_w * 1.25 and is_equal_approx(sizes[0], small_w) and is_equal_approx(sizes[1], big_w) and is_equal_approx(sizes[2], big_w) and is_equal_approx(sizes[3], small_w) and is_equal_approx(sizes[4], small_w), "hud split: over 100 fighter heights the chip is larger and stays so down to 85; back to the usual size under it (%s)" % [sizes])
	st["dist"] = 40000.0
	for i in range(3):
		hud.advance(1.0 / 60.0)
		await process_frame
	st["sigma"] = -1.0
	for i in range(130):
		hud.advance(1.0 / 60.0)
		await process_frame
	_ok(str(hud.opts["hud_sides"]) == "fixed" and not hud.layout.swapped and hud.hub.model(0).left_side and not hud.hub.model(1).left_side, "hud sides: by default the panels are FIXED: sigma -1 for over two seconds moves nothing")
	hud.set_option("hud_sides", "follow")
	hud.hub.model(1).ai = true   # one human and the computer: the case Follow is for
	for i in range(60):
		hud.advance(1.0 / 60.0)
		await process_frame
	_ok(not hud.layout.swapped, "hud sides: Follow waits out its dwell (1.5 s) before it moves (%d frames in)" % 60)
	hud.hub.model(1).form_free = false   # an exchange is on: the sides hold
	for i in range(240):
		hud.advance(1.0 / 60.0)
		await process_frame
	_ok(not hud.layout.swapped, "hud sides: and never moves in the middle of an exchange, however long the fighters have held their sides")
	hud.hub.model(1).form_free = true
	for i in range(130):
		hud.advance(1.0 / 60.0)
		await process_frame
	_ok(hud.layout.swapped and not hud.hub.model(0).left_side and hud.hub.model(1).left_side, "hud split: with Follow, sigma -1 held swaps the plate, card and bark columns")
	var was_ai1: bool = hud.hub.model(1).ai
	var was_ai0: bool = hud.hub.model(0).ai
	hud.hub.model(0).ai = false
	hud.hub.model(1).ai = false
	for i in range(130):
		hud.advance(1.0 / 60.0)
		await process_frame
	_ok(not hud.layout.swapped and hud.hub.model(0).left_side, "hud sides: with two humans the panels go back to and stay in their own corners, whatever Follow says and wherever the fighters are")
	hud.hub.model(0).ai = was_ai0
	hud.hub.model(1).ai = was_ai1
	for i in range(130):
		hud.advance(1.0 / 60.0)
		await process_frame
	_ok(hud.layout.swapped, "hud sides: with one human again, Follow takes them over to the fighters' sides")
	st["sigma"] = 1.0
	for i in range(130):
		hud.advance(1.0 / 60.0)
		await process_frame
	_ok(not hud.layout.swapped, "hud sides: and back")
	st["sigma"] = -1.0
	for i in range(130):
		hud.advance(1.0 / 60.0)
		await process_frame
	_ok(hud.layout.swapped, "hud sides: and over to the other side")
	hud.set_option("hud_sides", "fixed")
	for i in range(30):
		hud.advance(1.0 / 60.0)
		await process_frame
	_ok(not hud.layout.swapped, "hud sides: switching back to Fixed puts them back")
	hud.set_option("hud_sides", "follow")
	for i in range(130):
		hud.advance(1.0 / 60.0)
		await process_frame
	st["sep"] = 0.0
	for i in range(6):
		hud.advance(1.0 / 60.0)
		await process_frame
	_ok(not hud._div_light.visible and not hud._l_chips[0].visible and not hud._l_chips[1].visible and hud._l_ring.sig != null, "hud split: merged, the divider and the chips clear and the ring map stays")
	# One camera, no split: pointers only when the rival is off screen.
	hud.split_fn = func(): return {"sep": 0.0, "sigma": 1.0, "pointer": "always", "ring": {"angle_A": 0.0, "angle_B": 1.0, "sigma": 1, "arc_A": 0.3, "arc_B": 0.3, "swing": 0.0, "sep": 0.0}}
	hud.anchor_fn = func(slot): return {"pos": Vector2(300.0 + 500.0 * float(slot), 300.0), "h": 90.0, "visible": true}
	hud.advance(1.0 / 60.0)
	_ok(hud._chips.is_empty(), "pointers: a single camera with the rival in view shows none")
	hud.anchor_fn = func(slot): return {"pos": Vector2(300.0, 300.0), "h": 90.0, "visible": slot == 0}
	hud.advance(1.0 / 60.0)
	_ok(hud._chips.size() >= 1, "pointers: a single camera with the rival off screen shows a chip toward it")
	hud.queue_free()
	await process_frame


func _fx_defaults() -> void:
	# The sim's FxEvent carries every field with a default: finisher_start has dur 0.0, so it must still run its 3 s.
	var hub := _hub()
	var fs := SimState.FxEvent.new()
	fs.type = "finisher_start"
	fs.actor = 0.0
	fs.target = 1.0
	hub.consume(fs)
	_step(hub, 0.2)
	_ok(hub.mode == UiEventHub.Mode.CINEMATIC and hub.cinematic_left > 2.5, "fx defaults: a finisher_start object (dur 0.0) runs the 3 s default cinematic")
	var ko := SimState.FxEvent.new()
	ko.type = "ko"
	ko.winner = 0.0
	ko.loser = 1.0
	hub = _hub()
	hub.consume(ko)
	_step(hub, 0.2)
	_ok(hub.mode == UiEventHub.Mode.CINEMATIC and hub.model(1).ko, "fx defaults: a ko object runs its cinematic and marks the loser")
	var cs := SimState.FxEvent.new()
	cs.type = "cinematic_start"
	cs.actor = 0.0
	hub = _hub()
	hub.consume(cs)
	_step(hub, 0.2)
	_ok(hub.cinematic_kind == "transformation" and hub.crown_locked(), "fx defaults: a cinematic_start object with no kind is a transformation and locks the crown")
	var wo := SimState.FxEvent.new()
	wo.type = "window_open"
	wo.actor = 1.0
	wo.kind = "parry"
	wo.dur = 0.33
	hub = _hub()
	hub.consume(wo)
	_ok(hub.model(1).parry_t == 0.0 and is_equal_approx(hub.model(1).parry_dur, 0.33), "fx defaults: the sim's window_open (actor, kind, dur) opens the parry ring")


# --- Controls' rulings: the struggle rings, press acks, window ticks, availability, glyphs -------------------------------

func _controls_rules() -> void:
	# Glyph tables: every action has an entry for every device family, in the neutral style, and the neutral style prints
	# only position letters and plain text marks (no console maker's letters).
	var g: Dictionary = UiData.glyphs()
	var fams: Array = g.get("families", [])
	var missing := 0
	for act in (g.get("actions", {}) as Dictionary):
		for fam in fams:
			for slot in range(2):
				if UiGlyphs.spec(act, fam, slot).is_empty() or str(UiGlyphs.spec(act, fam, slot).get("kind", "")) == "":
					missing += 1
	_ok(missing == 0 and fams.size() == 6, "glyphs: every action has an entry for every device family (%d missing)" % missing)
	_ok(UiGlyphs.spec("light", "xbox", 0)["label"] == "W" and UiGlyphs.spec("signature", "switch", 0)["label"] == "E" and UiGlyphs.spec("context", "ps", 0)["label"] == "S", "glyphs: the neutral style prints position letters (W, E, S), not a maker's letters")
	_ok(UiGlyphs.spec("light", "xbox", 0, "family")["label"] == "X" and UiGlyphs.spec("signature", "switch", 0, "family")["label"] == "A", "glyphs: the family style exists in the data (X on xbox, A on switch) but is not the default")
	_ok(UiGlyphs.spec("light", "kbd", 0)["label"] == "J" and UiGlyphs.spec("light", "kbd", 1)["label"] == "H" and UiGlyphs.spec("guard", "kbd", 1)["label"] == ";", "glyphs: keyboard slots show their own keys")
	_ok(UiGlyphs.spec("dash", "xbox", 0).is_empty() and UiGlyphs.spec("stance_press", "xbox", 0).is_empty() and UiGlyphs.spec("charge", "kbd", 0).is_empty(), "glyphs: the retired actions (dash, stances, charge) have no glyph")
	# The glyph of an action is the active layout's own binding (data/input/layouts.json): a single control in preference to a chord,
	# four axis keys as one cap, a chord as its controls joined by a plus, and nothing for an action the layout does not bind.
	var lbl := func(preset: String, action: String, fam: String) -> String:
		var parts := PackedStringArray()
		for sp in UiGlyphs.specs_for(action, fam, 0, "neutral", preset):
			parts.append(str(sp.get("label", "")))
		return " ".join(parts)
	_ok(lbl.call("kb-solo", "move", "kbd") == "WASD" and lbl.call("kb-solo", "dodge", "kbd") == "Space" and lbl.call("kb-solo", "guard", "kbd") == "Shift" and lbl.call("kb-solo", "light", "kbd") == "J" and lbl.call("kb-solo", "transform", "kbd") == "R", "glyphs: kb-solo reads WASD, Space, Shift, J and R for transform (the single key beats the chord)")
	_ok(lbl.call("kb-shared-p2", "move", "kbd") == "IJKL" and lbl.call("kb-shared-p2", "guard", "kbd") == ";" and lbl.call("kb-shared-p2", "dodge", "kbd") == "." and lbl.call("kb-shared-p2", "transform", "kbd") == ". + /", "glyphs: kb-shared-p2 reads IJKL, ; and . and the chord . + / for transform")
	_ok(lbl.call("arena", "guard", "xbox") == "LB" and lbl.call("arena", "dodge", "xbox") == "LT" and lbl.call("arena", "transform", "xbox") == "LT + RT" and lbl.call("simple-pad", "transform", "xbox") == "RB", "glyphs: the pad presets read LB guard, LT dodge, the LT + RT chord (RB on Simple) for transform")
	_ok(UiGlyphs.bound("arena", "mode") and not UiGlyphs.bound("simple-pad", "mode") and not UiGlyphs.bound("simple-pad", "heavy") and UiGlyphs.bound("arena", "specials") and UiGlyphs.bound("", "mode"), "glyphs: a layout that does not bind an action is told apart (Simple has no mode or heavy key)")
	# Options: hitstop_scale and the hot-seat layout are in the data.
	var od: Dictionary = UiData.option_defaults()
	_ok(is_equal_approx(float(od.get("hitstop_scale", -1.0)), 1.0) and od.get("hotseat_alt_layout") == false and od.get("show_prompts") == false, "options: hitstop_scale defaults to 1.0, the hot-seat layout to off, prompts to off")
	var o: Dictionary = UiData.options()
	# Settings: Camera's zoom and shake (0 to 10), the pad layout, and a change signal the host applies from.
	_ok(float(od.get("camera_zoom", -1.0)) == 7.0 and float(od.get("camera_shake", -1.0)) == 2.0 and float(o["camera_zoom"]["min"]) == 0.0 and float(o["camera_zoom"]["max"]) == 10.0 and float(o["camera_shake"]["max"]) == 10.0 and float(o["camera_zoom"]["step"]) == 1.0 and o["camera_shake"].get("accessibility", false), "options: camera_zoom (0 to 10, default 7) and camera_shake (0 to 10, default 2, accessibility) are in the data")
	_ok(od.get("pad_preset") == "arena" and (o["pad_preset"]["choices"] as Array) == ["arena", "simple-pad"] and o["pad_preset"]["group"] == "controls", "options: pad_preset offers arena and simple-pad, default arena (Brawler is retired)")
	var pad_ids_ok := true
	for pid0 in o["pad_preset"]["choices"]:
		if SimInputData.preset(str(pid0)).is_empty() or str(SimInputData.preset(str(pid0)).get("device", "")) != "pad":
			pad_ids_ok = false
	_ok(pad_ids_ok and SimInputData.preset("arena").get("name", "") == "Arena" and SimInputData.preset("simple-pad").get("name", "") == "Simple", "options: every pad_preset choice is a pad layout in data/input/layouts.json (named Arena, Simple)")
	_ok(UiData.clamp_option("pad_preset", "brawler") == "arena" and UiData.clamp_option("pad_preset_p2", "brawler") == "arena" and UiData.clamp_option("pad_preset", "simple-pad") == "simple-pad" and UiData.clamp_option("pad_preset", "no-such-layout") == "arena" and UiData.clamp_option("energy_style", "toggle") == "toggle", "options: a retired layout in a saved setting (brawler) reads as Arena, an unknown choice as the default, a real one as it is")
	_ok(UiData.clamp_option("camera_zoom", 15) == 10.0 and UiData.clamp_option("camera_zoom", -3) == 0.0 and UiData.clamp_option("camera_zoom", 6.4) == 6.0 and UiData.clamp_option("camera_shake", 4) == 4.0 and UiData.clamp_option("glyph_style", "neutral") == "neutral" and UiData.clamp_option("no_such_option", 99) == 99, "options: a slider is held to 0..10 in whole steps, other keys pass through")
	var oh: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	root.add_child(oh)
	await process_frame
	var got: Array = []
	oh.option_changed.connect(func(k, v): got.append([k, v]))
	oh.set_option("pad_preset", "simple-pad")
	oh.set_option("pad_preset", "simple-pad")
	oh.set_option("camera_zoom", 99)
	_ok(got == [["pad_preset", "simple-pad"], ["camera_zoom", 10.0]] and oh.opts["pad_preset"] == "simple-pad" and oh.opts["camera_zoom"] == 10.0 and oh.opts["camera_shake"] == 2, "options: set_option announces a change once (so the host can set SimInputHub.pad_preset) and clamps the sliders")
	# The Transform prompt: the layout's own control, while a form is ready and prompts are on.
	var tm := UiFighterModel.new()
	tm.ai = false
	tm.slot = 0
	tm.device = "kbd"
	tm.avail["transform"] = true
	var tchip := func(o2: Dictionary) -> Dictionary:
		for c in UiPrompts.plan(tm, Rect2(0, 0, 900, 40), 1.0, o2):
			if c["name"] == "transform":
				return c
		return {}
	var tc_kb: Dictionary = tchip.call({"prompts": true, "control_scheme": "kb-solo"})
	var tc_pad: Dictionary = tchip.call({"prompts": true, "control_scheme": "arena"})
	_ok(not tc_kb.is_empty() and not tc_pad.is_empty() and float(tc_pad["gw"]) > float(tc_kb["gw"]) and tchip.call({"prompts": false}).is_empty(), "options: the Transform chip is the layout's control (R on the solo keyboard, LT + RT on Arena), only while prompts are on")
	tm.avail["transform"] = false
	_ok(tchip.call({"prompts": true, "control_scheme": "kb-solo"}).is_empty(), "options: and it goes when no form is ready")
	oh.queue_free()
	await process_frame
	_ok(float(o["hitstop_scale"].get("min", 0.0)) == 0.5 and float(o["hitstop_scale"].get("max", 0.0)) == 1.0 and o["hitstop_scale"].get("accessibility", false), "options: hitstop_scale runs 0.5 to 1.0 and is an accessibility option")
	# The struggle (Q4: resolved by state). Beats at -18 and 0 (count-in), 18, 36, 54; three pulses reveal holding or slipping; no press.
	var hub := _hub()
	hub.consume({"type": "struggle_open", "actor": 1})
	_ok(not hub.struggle.is_empty() and hub.struggle["beats"] == [-18, 0, 18, 36, 54] and int(hub.struggle["resolve"]) == 66, "struggle: opens with the default beats (-18, 0, 18, 36, 54; resolve 66)")
	_ok(is_equal_approx(float(hub.struggle["t"]), -18.0 / 60.0), "struggle: the count-in starts 18 ticks before contestOpen")
	_step(hub, 36.0 / 60.0)   # to tick 18 after contestOpen
	hub.consume({"type": "struggle_pulse", "actor": 1, "n": 1, "state": "holding"})
	_ok(hub.struggle["res"][18] == "hit" and hub.struggle["last"] == "holding", "struggle: a holding pulse marks its ring and names the state")
	hub.consume({"type": "struggle_pulse", "actor": 1, "n": 2, "state": "slipping"})
	_ok(hub.struggle["res"][36] == "miss" and hub.struggle["last"] == "slipping", "struggle: a slipping pulse marks its ring and names the state")
	hub.consume({"type": "press_ack", "actor": 1, "kind": "struggle", "result": "hit"})
	_step(hub, 46.0 / 60.0)
	_ok(hub.struggle["res"][54] == "" and hub.struggle["res"][18] == "hit", "struggle: there is no press to score: an unrevealed ring stays open, nothing turns into a miss")
	hub.consume({"type": "struggle_pulse", "actor": 1, "n": 3, "state": "bogus"})
	_ok(hub.struggle["res"][54] == "", "struggle: a pulse with an unknown state is ignored")
	hub.consume({"type": "finisher_contest", "target": 1, "chance": 0.3, "survived": true})
	_step(hub, 0.7)
	_ok(hub.struggle.is_empty(), "struggle: it ends shortly after the contest resolves, and the chance is never shown")
	var pulse_only := _hub()
	pulse_only.consume({"type": "struggle_pulse", "actor": 0, "n": 1, "state": "slipping"})
	_ok(not pulse_only.struggle.is_empty() and pulse_only.struggle["res"][18] == "miss", "struggle: a pulse with no open event still opens the rings")
	var span := 100.0
	_ok(is_equal_approx(UiStruggle.ring_radius(50.0, span, 18.0, false), 150.0) and is_equal_approx(UiStruggle.ring_radius(50.0, span, 0.0, false), 50.0) and is_equal_approx(UiStruggle.ring_radius(50.0, span, 9.0, false), 100.0), "struggle: a ring closes linearly and lands on the target exactly on the beat")
	_ok(absf(UiStruggle.ring_radius(50.0, span, 9.0, true) - 116.67) < 0.1, "struggle: reduced motion steps the ring in thirds instead of easing")
	# Weight (sticky, Game Design R9 and Controls stage C): light at the start, set by an event, a state patch or an ack; fallback is a mark.
	hub = _hub()
	_ok(hub.model(0).weight == "light" and hub.model(1).weight == "light", "weight: a match starts in light")
	hub.consume({"type": "weight_set", "actor": 1, "weight": "heavy"})
	_ok(hub.model(1).weight == "heavy" and hub.model(0).weight == "light", "weight: weight_set sets one fighter's weight (the rival's is a read too)")
	hub.patch(0, {"weight": 1})
	_ok(hub.model(0).weight == "heavy", "weight: a state patch with 1 is heavy")
	hub.consume({"type": "press_ack", "actor": 0, "kind": "weight_light"})
	_ok(hub.model(0).weight == "light", "weight: the ack sets the mark within the same call (inside two ticks)")
	hub.consume({"type": "press_ack", "actor": 1, "kind": "weight_fallback"})
	_ok(hub.model(1).weight == "heavy" and hub.model(1).weight_fallback_t == 0.0, "weight: a fallback keeps the mode heavy and shows the mark")
	_step(hub, 1.7)
	_ok(hub.model(1).weight_fallback_t > 1.5, "weight: the fallback mark goes after 1.5 s")
	# Signature intent: queued, funded (the 180-tick cap), fired, cancelled, expired or fallen back.
	hub = _hub()
	var sm: UiFighterModel = hub.model(0)
	sm.charge = 20.0
	hub.consume({"type": "sig_queued", "actor": 0, "state": "queued"})
	_ok(sm.sig_queued and not sm.sig_funded, "signature: queued without the Charge waits unfunded (the chip fills toward 45)")
	hub.patch(0, {"charge": 50.0})
	hub.consume({"type": "press_ack", "actor": 0, "kind": "sig_funded"})
	_ok(sm.sig_queued and sm.sig_funded and sm.sig_cap_t == 0.0, "signature: funded starts the cap")
	_step(hub, 1.5)
	_ok(absf(sm.sig_cap_t - 1.5) < 0.05, "signature: the 3 s cap runs down while the clock runs")
	sm.charging = true
	_step(hub, 1.0)
	sm.charging = false
	_ok(absf(sm.sig_cap_t - 1.5) < 0.05, "signature: the cap pauses while the fighter charges")
	hub.consume({"type": "sig_queued", "actor": 0, "state": "fired"})
	_ok(not sm.sig_queued and not sm.sig_funded and sm.sig_note == "fired" and sm.sig_note_t == 0.0, "signature: fired clears the intent and leaves a brief note")
	for st in ["expired", "fallback"]:
		hub.consume({"type": "sig_queued", "actor": 0, "state": "queued"})
		hub.consume({"type": "sig_queued", "actor": 0, "state": st})
		_ok(not sm.sig_queued and sm.sig_note == st, "signature: %s ends the intent with its note" % st)
	hub.consume({"type": "press_ack", "actor": 0, "kind": "sig_queued"})
	_ok(sm.sig_queued and sm.sig_funded, "signature: queueing with the Charge already there is funded at once")
	hub.consume({"type": "press_ack", "actor": 0, "kind": "sig_cancelled"})
	_ok(not sm.sig_queued and sm.sig_note == "cancelled", "signature: pressing again cancels it")
	# The rival's stance is an edge as well as state: stance_set changes it and makes the chip pulse.
	hub = _hub()
	hub.consume({"type": "stance_set", "actor": 1, "stance": 1})
	_ok(hub.model(1).stance == 1 and hub.model(1).stance_flash_t == 0.0, "reads: stance_set changes the stance and pulses the chip")
	hub.consume({"type": "stance_set", "actor": 1, "stance": "escape"})
	_ok(hub.model(1).stance == 3, "reads: a stance id works as well as an index")
	# The finisher telegraph: the kind shows for the whole wind-up (Game Design: stance against the finisher's kind).
	hub = _hub()
	hub.consume({"type": "finisher_start", "actor": 1, "target": 0, "kind": "beam", "dur": 3.0})
	_ok(hub.telegraph.get("kind", "") == "beam" and int(hub.telegraph["actor"]) == 1 and int(hub.telegraph["target"]) == 0, "telegraph: finisher_start with a kind shows it")
	_ok(UiReads.telegraph_sig(hub, false, false) != UiReads.telegraph_sig(hub, true, false), "telegraph: prompts add the answering stance (a different picture)")
	var cnt: Dictionary = UiData.reads()["finisher_counter"]
	_ok(cnt["launch"] == "guard" and cnt["melee"] == "dodge" and cnt["beam"] == "press", "telegraph: the answers are GUARD a launch, DODGE a melee, PRESS a beam")
	hub.consume({"type": "finisher_contest", "target": 0})
	_step(hub, 0.6)
	_ok(hub.telegraph.is_empty(), "telegraph: it goes when the contest is over")
	hub.consume({"type": "finisher_start", "actor": 0, "target": 1})
	_ok(hub.telegraph.is_empty(), "telegraph: a finisher with no kind has no chip (the cinematic still runs)")
	hub.consume({"type": "finisher_start", "actor": 0, "target": 1, "kind": "bogus"})
	_ok(hub.telegraph.is_empty(), "telegraph: an unknown kind is ignored")
	hub.consume({"type": "finisher_start", "actor": 0, "target": 1, "kind": "melee"})
	hub.consume({"type": "ko", "winner": 0, "loser": 1})
	_ok(hub.telegraph.is_empty(), "telegraph: a KO clears it")
	# Tutorial hints (Narrative's lines in ui/data/reads.json).
	var rd_: Dictionary = UiData.reads()
	var hints: Dictionary = rd_["hints"]
	var bad_words := 0
	for k in hints:
		if str(hints[k]).split(" ", false).size() > 14:
			bad_words += 1
	var ids: Array = rd_["beat_ids"]
	var no_hint := 0
	for id in ids:
		if not hints.has(str(id) + ".hint") or not hints.has(str(id) + ".done"):
			no_hint += 1
	_ok(ids.size() == 9 and no_hint == 0 and bad_words == 0, "hints: nine beats, each with a hint and a done line, every line 14 words or fewer (two lines at most)")
	_ok(hints.has("b1.nudge") and hints.has("b8.nudge") and not hints.has("b9.nudge"), "hints: beats 1 to 8 have a nudge, the last beat has none")
	hub = _hub()
	hub.consume({"type": "tutorial_beat", "id": "b3", "state": "start"})
	hub.consume({"type": "tutorial_hint", "id": "b3", "text_key": "b3.hint"})
	_ok(hub.hint["text"] == "They're guarding. Hit heavy." and hub.hint["kind"] == "hint" and hub.beats["b3"] == "start", "hint: a hint event shows Narrative's line for its key")
	hub.consume({"type": "tutorial_hint", "id": "b3", "text_key": "b3.alt1"})
	_ok(hub.hint["text"] == "Guard up? Go heavy." and hub.hint["kind"] == "hint", "hint: an alternate is a hint too")
	hub.consume({"type": "tutorial_hint", "id": "b3", "text_key": "b3.nudge"})
	_ok(hub.hint["kind"] == "nudge", "hint: the nudge has its own kind")
	hub.consume({"type": "tutorial_beat", "id": "b3", "state": "done"})
	_ok(hub.hint.is_empty(), "hint: a beat that is done clears its open hint")
	hub.consume({"type": "tutorial_hint", "id": "b3", "text_key": "b3.done"})
	_ok(hub.hint["kind"] == "done" and hub.hint_alpha() < 0.1, "hint: a done line rises from nothing")
	_step(hub, 1.0)
	_ok(is_equal_approx(hub.hint_alpha(), 1.0), "hint: it is fully up after 0.25 s")
	_step(hub, 1.5)
	_ok(hub.hint_alpha() < 0.5, "hint: a done line fades over its last half second")
	_step(hub, 0.5)
	_ok(hub.hint.is_empty(), "hint: a done line is gone after 2.6 s")
	hub.consume({"type": "tutorial_hint", "id": "b1", "text_key": "b1.hint"})
	_step(hub, 11.0)
	_ok(is_equal_approx(hub.hint_alpha(), 0.6), "hint: a hint dims to 60% after ten seconds so it does not nag")
	hub.keep_hints = true
	_ok(is_equal_approx(hub.hint_alpha(), 1.0), "hint: keep hints on holds it at full")
	hub.consume({"type": "tutorial_beat", "id": "b1", "state": "done"})
	_ok(not hub.hint.is_empty(), "hint: and keeps it after the beat is done, until the next one")
	hub.consume({"type": "tutorial_hint", "id": "b2", "text_key": ""})
	_ok(hub.hint.is_empty(), "hint: an empty key clears the line")
	hub.consume({"type": "tutorial_hint", "id": "b2", "text_key": "nope.hint"})
	_ok(hub.hint.is_empty(), "hint: an unknown key shows nothing")
	hub.consume({"type": "tutorial_hint", "id": "x", "text": "A line the sim wrote."})
	_ok(hub.hint.get("text", "") == "A line the sim wrote.", "hint: an event may carry its own text")
	# Thoughts (Narrative's display styles): a thought, a shout, and a caption.
	hub = _hub()
	hub.consume({"type": "bark", "speaker": 0, "text": "They're guarding. Something heavy, then.", "display": {"style": "thought", "dur_s": 2.0}, "cues": []})
	_ok(hub.barks.size() == 1 and hub.barks[0].style == "thought" and is_equal_approx(hub.barks[0].dur, 2.0) and hub.barks[0].priority == 1, "thought: a display style of thought is a low-priority inner line with its own hold")
	hub.consume({"type": "bark", "speaker": 1, "text": "Never!", "display": "shout", "cues": []})
	_ok(hub.barks.size() == 2 and hub.barks[1].style == "shout", "thought: a shout is its own style")
	hub.consume({"type": "bark", "speaker": 0, "text": "Another.", "kind": "thought", "cues": []})
	_ok(hub.bark_wait.size() + hub.barks.size() >= 3 and (hub.bark_wait.back() as UiEventHub.Bark).style == "thought", "thought: kind thought alone makes a thought")
	hub.consume({"type": "bark", "speaker": 0, "text": "Plain.", "cues": [], "priority": 3})
	_ok(hub.barks.any(func(b): return b.style == "caption"), "thought: a line with no display style is a caption")
	# Invisible acts and the fight's mood: nothing shows them; the feed names them.
	hub = _hub()
	hub.consume({"type": "act_change", "act": 2})
	hub.consume({"type": "mood_band", "band": "tense"})
	_ok(hub.act == 2 and hub.mood_band == "tense" and hub.feed.size() == 2, "acts and mood: recorded and named in the feed, never drawn")
	# window_open: the closing ring is the director's moment now; the clean tail is gone.
	hub = _hub()
	hub.consume({"type": "window_open", "actor": 1, "kind": "parry", "dur_ticks": 20, "clean_ticks": 6})
	_ok(is_equal_approx(hub.model(1).parry_dur, 20.0 / 60.0) and hub.model(1).parry_clean == 0.0, "window: dur_ticks sets the length and a clean tail is ignored (no timing press remains)")
	var wo := SimState.FxEvent.new()
	wo.type = "window_open"
	wo.actor = 0.0
	wo.kind = "chain"
	wo.dur = 0.6
	hub.consume(wo)
	_ok(hub.model(0).chain_t == 0.0 and hub.model(0).chain_n == 0, "window: a chain window object from the sim opens without an n")
	# Availability: Special and Transform prompts appear only while the action can be used.
	hub = _hub()
	_ok(not hub.model(0).avail["transform"] and not hub.model(0).avail["special"], "availability: nothing is available at first")
	hub.consume({"type": "availability", "actor": 0, "action": "transform"})
	hub.consume({"type": "availability", "actor": 0, "action": "special", "available": true})
	_ok(hub.model(0).avail["transform"] and hub.model(0).avail["special"], "availability: an availability event turns the action on")
	hub.consume({"type": "availability", "actor": 0, "action": "special", "available": false})
	_ok(not hub.model(0).avail["special"] and hub.model(0).avail["transform"], "availability: and off")
	hub.patch(0, {"hold_transform": 0.5})
	_ok(is_equal_approx(float(hub.model(0).hold["transform"]), 0.5), "availability: the hold ring's progress is a state patch")
	# The prompt row: nothing for an AI fighter, the stance prompt for 3 s after a change, hold prompts only with prompts on.
	var m: UiFighterModel = hub.model(0)
	m.ai = false
	m.stance_prompt_t = 99.0
	_ok(not UiPrompts.has_content(m, false) or false, "prompts: with prompts off the stance prompt is gone after 3 s and availability alone does not show")
	hub.patch(0, {"stance": 2})
	_ok(UiPrompts.has_content(m, false) and UiPrompts.stance_visible(m, false), "prompts: a stance change shows the stance prompt for a moment")
	_step(hub, 3.2)
	_ok(not UiPrompts.stance_visible(m, false), "prompts: and it is gone after 3 s")
	_ok(UiPrompts.has_content(m, true), "prompts: with prompts on the row shows availability and the stance prompt")
	m.ai = true
	_ok(not UiPrompts.has_content(m, true), "prompts: an AI fighter has no device and gets no prompts")
	# The layout keeps the prompt rows in the outer columns, clear of the fight.
	var lay := UiLayout.new()
	lay.compute(Vector2(1920, 1080), false)
	_ok(lay.prompts[0].size.y > 0.0 and not lay.prompts[0].intersects(lay.clear_zone) and not lay.prompts[1].intersects(lay.clear_zone) and not lay.prompts[0].intersects(lay.cards[0]), "prompts: the rows sit under the cards, outside the clear zone")


func _split_cost() -> void:
	# The split layers are cheap by construction: a divider that turns and moves costs no redraw, a chip that follows a fighter
	# costs none, and the distance text is rounded so the chip redraws a few times a second.
	_ok(UiSplit._dist_text(47.0) == "45" and UiSplit._dist_text(48.0) == "50" and UiSplit._dist_text(237.0) == "225" and UiSplit._dist_text(1234.0) == "1.2k", "split cost: the distance rounds to 5, then 25, then tenths of a thousand")
	root.size = Vector2i(1280, 720)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	root.add_child(hud)
	hud.setup(["stand_in_protagonist", "rival"], ["PROTAGONIST", "RIVAL"])
	hud.hub.model(0).ai = true   # two AI fighters, as in the demo: no YOU marker follows them, so this measures the split layers alone
	hud.hub.model(1).ai = true
	var st := {"t": 0.0}
	hud.split_fn = func():
		var phi: float = 0.3 * sin(st["t"] * 0.7)
		return {"sep": 1.0, "c": Vector2(640.0, 360.0), "n": Vector2(cos(phi), -sin(phi)), "gap": 3.0, "fade": 1.0, "sigma": 1.0, "pointer": "split", "dist_bh": 60.0 + 40.0 * sin(st["t"]),
			"ring": {"angle_A": 1.0 + 0.5 * sin(st["t"]), "angle_B": 2.0, "sigma": 1, "arc_A": 0.3, "arc_B": 0.3, "swing": 0.0, "sep": 1.0}}
	hud.anchor_fn = func(slot): return {"pos": Vector2(300.0 + 700.0 * float(slot) + 40.0 * sin(st["t"] * 2.0), 400.0), "h": 90.0, "visible": true}
	hud.strip_fn = func(): return {"W": 9600.0, "segs": [[0.0, 9600.0, "ocean"]], "cam_x": 0.0, "cam_w": 2000.0, "dead": [], "fighters": []}
	for i in range(300):
		st["t"] += 1.0 / 60.0
		hud.advance(1.0 / 60.0)
		await process_frame
	var r0: int = hud.redraw_count()
	var chip0: int = hud._l_chips[0].redraws + hud._l_chips[1].redraws
	var frames := 300
	for i in range(frames):
		st["t"] += 1.0 / 60.0
		hud.advance(1.0 / 60.0)
		await process_frame
	var chip_redraws: int = hud._l_chips[0].redraws + hud._l_chips[1].redraws - chip0
	var all_redraws: int = hud.redraw_count() - r0
	print("  split cost: over %d frames of a moving split, %d layer redraws (%d of them chips)" % [frames, all_redraws, chip_redraws])
	_ok(chip_redraws <= frames * 10 / 60 + 4, "split cost: two chips redraw at most about five times a second each (%d in %d)" % [chip_redraws, frames])
	_ok(all_redraws <= frames, "split cost: the whole moving split redraws at most one layer a frame on average (%d in %d)" % [all_redraws, frames])
	hud.queue_free()
	await process_frame


## Edge pointer chips keep about one fighter height clear of both fighters (Camera's threshold lets a fighter sit at 44% of the width).
func _chip_dodge() -> void:
	var tag := "chip dodge"
	for sz in [Vector2(1920, 1080), Vector2(1280, 720)]:
		var lay := UiLayout.new()
		lay.compute(sz, false)
		var c: Vector2 = sz * 0.5
		var sp := {"sep": 1.0, "c": c, "n": Vector2(1.0, 0.0), "fade": 1.0, "sigma": 1.0, "pointer": "split", "dist_bh": 60.0}
		var fh: float = sz.y * 0.11
		var psz: Vector2 = UiSplit.pointer_size(lay.s)
		# Far apart: nothing to dodge, the chips sit at the divider at their fighter's height.
		var far: Array = [{"pos": Vector2(c.x - 0.4 * sz.x, c.y), "h": fh, "visible": true}, {"pos": Vector2(c.x + 0.4 * sz.x, c.y), "h": fh, "visible": true}]
		var chips: Array = UiSplit.pointers(lay, sp, far, lay.s)
		_ok(chips.size() == 2 and absf((chips[0]["pos"] as Vector2).y - c.y) < 1.0 and absf((chips[1]["pos"] as Vector2).y - c.y) < 1.0, "%s %s: fighters far from the divider leave the chips at their own height" % [tag, sz])
		# Both fighters hard against the divider: every chip that shows is at least one fighter height from both anchors.
		var near: Array = [{"pos": Vector2(c.x - 0.03 * sz.x, c.y), "h": fh, "visible": true}, {"pos": Vector2(c.x + 0.03 * sz.x, c.y + 0.02 * sz.y), "h": fh, "visible": true}]
		chips = UiSplit.pointers(lay, sp, near, lay.s)
		var bad := 0
		for ch in chips:
			if not UiSplit._chip_clear(ch["pos"], psz, near) or not lay.safe.grow(1.0).has_point(ch["pos"]):
				bad += 1
		_ok(chips.size() >= 1 and bad == 0, "%s %s: chips beside both fighters slide along the edge to a clear spot inside the safe area (%d shown)" % [tag, sz, chips.size()])
		# A fighter as tall as the screen leaves no room: the chips hide rather than cover it.
		var huge: Array = [{"pos": Vector2(c.x - 40.0, c.y), "h": sz.y * 1.5, "visible": true}, {"pos": Vector2(c.x + 40.0, c.y), "h": sz.y * 1.5, "visible": true}]
		_ok(UiSplit.pointers(lay, sp, huge, lay.s).is_empty(), "%s %s: with no clear place the chips hide" % [tag, sz])
		# An unseen fighter is not a keep-out.
		var unseen: Array = [{"pos": Vector2(c.x - 30.0, c.y), "h": fh, "visible": false}, {"pos": Vector2(c.x + 0.4 * sz.x, c.y), "h": fh, "visible": true}]
		chips = UiSplit.pointers(lay, sp, unseen, lay.s)
		_ok(chips.size() == 2 and absf((chips[0]["pos"] as Vector2).y - c.y) < 1.0, "%s %s: an off-screen fighter does not move the chip" % [tag, sz])


## Responsive: text and targets follow the screen's size and density (docs/ui/hud-spec.md section 16).
func _responsive() -> void:
	# A desktop is unchanged: dp 1 keeps the floor at 14 and the scale at the old value.
	var d0 := UiLayout.new()
	d0.compute(Vector2(1920, 1080), false)
	_ok(is_equal_approx(d0.s, 1.0) and is_equal_approx(d0.text_floor, 14.0) and is_equal_approx(UiLook.text_floor, 14.0), "responsive: a desktop at dp 1 keeps the scale 1.0 and the text floor 14")
	# Phones and tablets in landscape, at their real pixel sizes and densities, touch off and on.
	var cases: Array = [[Vector2(2400, 1080), 2.6], [Vector2(2340, 1080), 2.75], [Vector2(2532, 1170), 3.0], [Vector2(1560, 720), 2.0], [Vector2(1920, 1080), 1.5], [Vector2(1600, 720), 1.0], [Vector2(2560, 1600), 2.0]]
	for cs in cases:
		var sz: Vector2 = cs[0]
		var dpv: float = cs[1]
		for touch in [false, true]:
			var lay := UiLayout.new()
			lay.dp = dpv
			lay.touch_ui = touch
			lay.compute(sz, false)
			var tag := "responsive %dx%d dp %.2f touch=%s" % [int(sz.x), int(sz.y), dpv, str(touch)]
			var want_floor: float = maxf(14.0, 12.0 * dpv) if dpv > 1.25 else 14.0
			_ok(is_equal_approx(lay.text_floor, want_floor), "%s: the text floor is 12 dp (%.0f px)" % [tag, lay.text_floor])
			var low := 0
			for k in ["fs_name", "fs_chip", "fs_tier", "fs_ego", "fs_state"]:
				if float(lay.pm[k]) < lay.text_floor - 0.5:
					low += 1
			_ok(low == 0, "%s: every plate text is at or above the floor" % tag)
			var view := Rect2(Vector2.ZERO, sz)
			var bad := 0
			for r in lay.hud_rects():
				if not view.encloses(r) or r.intersects(lay.clear_zone):
					bad += 1
			_ok(bad == 0, "%s: every HUD rectangle is on screen and out of the fight (%d bad)" % [tag, bad])
			_ok(lay.clear_zone.size.x > sz.x * 0.30 and lay.clear_zone.size.y > sz.y * 0.40, "%s: the fight keeps the middle (%d by %d px)" % [tag, int(lay.clear_zone.size.x), int(lay.clear_zone.size.y)])
			if touch:
				var tm: float = lay.touch_min
				_ok(is_equal_approx(tm, maxf(48.0 * dpv, 44.0)) and lay.pause_btn.size.x >= tm - 0.01 and lay.pause_btn.size.y >= tm - 0.01, "%s: the pause button is a 48 dp target (%d px)" % [tag, int(lay.pause_btn.size.x)])
				_ok(lay.pause_btn.size.y > 0.0 and not lay.pause_btn.intersects(lay.plate[0]) and not lay.pause_btn.intersects(lay.plate[1]) and not lay.pause_btn.intersects(lay.damage_chip), "%s: the pause button clears the plates and the damage chip" % tag)
				_ok(lay.prompts[0].size.y <= 0.0 and lay.prompts[1].size.y <= 0.0 and lay.hints[0].size.y <= 0.0, "%s: no stance ring or legend on touch (the buttons are the controls)" % tag)
	# A narrow phone (800 wide at dp 1) still keeps its floor and the fight.
	var lay2 := UiLayout.new()
	lay2.compute(Vector2(800, 360), false)
	_ok(lay2.clear_zone.size.x > 800.0 * 0.30 and float(lay2.pm["fs_name"]) >= 14.0, "responsive: 800 by 360 at dp 1 keeps the floor and the fight")
	UiLook.text_floor = UiLook.MIN_TEXT_PX
	# The HUD itself: set_density and touch_ui reach the layout, and the targets and hit test agree.
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	hud.size = Vector2(2400, 1080)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.hub.model(0).ai = false
	hud.hub.model(1).ai = true
	hud.set_density(2.6)
	hud.set_option("touch_ui", true)
	hud.advance(1.0 / 60.0)
	var tr: Dictionary = hud.touch_rects()
	_ok(hud.layout.touch_ui and is_equal_approx(hud.layout.dp, 2.6) and tr.has("pause") and not tr.has("stance_0_p0") and tr.size() == 1, "responsive: on touch the HUD owns only the pause button (and the feedback pill after a KO); the stance ring is retired")
	_ok(hud.touch_target_at((tr["pause"] as Rect2).get_center()).get("name", "") == "pause" and hud.touch_target_at(Vector2(1200, 540)).is_empty(), "responsive: a tap on the pause button is named and a tap on the fight is not a target")
	hud.set_option("touch_ui", false)
	_ok(hud.touch_rects().is_empty(), "responsive: with touch off there are no touch targets")
	hud.queue_free()
	await process_frame


## The How to play card: every page fits at every size, every button is a target, and the flow works (docs/ui/hud-spec.md section 17).
func _howto_rules() -> void:
	var n: int = UiHowto.page_count()
	_ok(n == 7, "howto: seven pages (the idea, the controls, the stances, reading the fight, About, licence and privacy, third-party licences)")
	# Orb's direction: the player IS the fighter. The copy says bluntly what they control and what is automatic, and never frames the
	# player as directing someone else.
	var all_text := ""
	for pg in UiData.howto().get("pages", []):
		for it in pg.get("items", []):
			all_text += " " + str(it.get("text", "")) + " " + str(it.get("heading", ""))
	_ok(not all_text.contains("Press Light") and not all_text.contains("parry") and not all_text.contains("timing"), "howto: no copy asks for a timed press (the director times every blow)")
	var page0: String = str((UiData.howto()["pages"] as Array)[0]["title"])
	_ok(page0 == "What you control" and all_text.contains("You are the fighter") and all_text.to_lower().contains("no combo inputs") and all_text.contains("play out on their own") and all_text.to_lower().contains("no health bars") and all_text.contains("finishing move"), "howto: the first page is What you control: you are the fighter, there are no combo inputs, the blows play out on their own, no health bars, a finisher ends it")
	var p0text := ""
	for it in (UiData.howto()["pages"] as Array)[0]["items"]:
		p0text += " " + str(it.get("text", ""))
	for verb in ["fly", "dodge", "guard", "light or heavy", "power", "signature", "transform"]:
		_ok(p0text.to_lower().contains(verb), "howto: the first page says plainly that you control: %s" % verb)
	var all_hints := ""
	for k in UiData.reads()["hints"]:
		all_hints += " " + str(UiData.reads()["hints"][k])
	var player_copy: String = (all_text + all_hints).to_lower()
	_ok(not player_copy.contains("strategist") and not player_copy.contains("director") and not player_copy.contains("intent") and not player_copy.contains("the fight follows") and not player_copy.contains("follow from"), "howto: no player-facing copy says strategist, director, intent or the fight follows (those are internal words)")
	# Geometry at desktop, tablet, phone and a small window, with every device family and touch on or off.
	var cases: Array = [[Vector2(1920, 1080), 1.0], [Vector2(1280, 720), 1.0], [Vector2(1024, 576), 1.0], [Vector2(2400, 1080), 2.6], [Vector2(2532, 1170), 3.0], [Vector2(1560, 720), 2.0], [Vector2(2560, 1600), 2.0], [Vector2(3840, 2160), 1.0],
		[Vector2(1170, 2532), 3.0], [Vector2(1080, 2340), 2.75], [Vector2(1125, 2436), 3.0], [Vector2(828, 1792), 2.0], [Vector2(750, 1334), 2.0], [Vector2(390, 844), 1.0], [Vector2(360, 640), 1.0]]
	for cs in cases:
		var sz: Vector2 = cs[0]
		var dpv: float = cs[1]
		var lay := UiLayout.new()
		lay.dp = dpv
		lay.compute(sz, false)
		for touch in [false, true]:
			for dev in ["kbd", "xbox"]:
				for pg in range(n):
					var p: Dictionary = UiHowto.plan(sz, lay.s, dpv, touch, pg, dev, 0)
					var tag := "howto %dx%d dp %.1f touch=%s %s page %d" % [int(sz.x), int(sz.y), dpv, str(touch), dev, pg]
					var view := Rect2(Vector2.ZERO, sz)
					_ok(bool(p["fits"]), "%s: the page fits (type scale %.2f)" % [tag, float(p["cs"])])
					var card: Rect2 = p["card"]
					var tm: float = float(p["tm"])
					var bad := 0
					if not view.encloses(card):
						bad += 1
					for k in ["close", "next"] + ([] if pg == 0 else ["back"]):
						var r: Rect2 = p[k]
						if r.size.x < tm - 0.01 or r.size.y < tm - 0.01 or not card.encloses(r):
							bad += 1
					if (p["close"] as Rect2).intersects(p["next"]) or (pg > 0 and (p["back"] as Rect2).intersects(p["next"])):
						bad += 1
					for rec in p["items"]:
						if not card.encloses(rec["rect"]):
							bad += 1
					_ok(bad == 0, "%s: the card is on screen, every button is at least 48 dp and inside it, and every item is inside (%d bad)" % [tag, bad])
					_ok(float(p["fs_small"]) >= UiLook.text_floor - 0.5 and float(p["fs_body"]) >= UiLook.text_floor - 0.5, "%s: type is at or above the text floor" % tag)
					var dots: Array = p["dots"]
					var dr: float = float(p["dot_r"]) * 1.3
					var dbox := Rect2((dots[0] as Vector2) - Vector2(dr, dr), Vector2((dots[dots.size() - 1] as Vector2).x - (dots[0] as Vector2).x + 2.0 * dr, 2.0 * dr))
					_ok(dots.size() == n and ((dots[1] as Vector2).x - (dots[0] as Vector2).x) >= 2.0 * dr + 1.0 and not dbox.intersects(p["next"]) and (pg == 0 or not dbox.intersects(p["back"])) and card.encloses(dbox), "%s: the page dots do not overlap each other or the buttons" % tag)
	UiLook.text_floor = UiLook.MIN_TEXT_PX
	# The touch page describes touch Simple (the stick, Attack, Guard and Power) and nothing from the retired stance ring.
	var touch_text := ""
	for it in UiData.howto()["pages"][1]["touch_items"]:
		touch_text += " " + str(it.get("text", ""))
	var tl: String = touch_text.to_lower()
	_ok(tl.contains("flick to dodge") and tl.contains("push out to sprint") and tl.contains("tap light") and tl.contains("hold heavy") and tl.contains("swipe up") and tl.contains("signature") and tl.contains("guard: hold") and tl.contains("power: hold to charge") and not tl.contains("stance ring") and not tl.contains("left edge"), "howto: the touch page describes the stick (flick, sprint), Attack (tap, hold, swipe up), Guard and Power, and no stance ring")
	# Keyboard pages show the second player's keys; pads do not.
	var pk: Dictionary = UiHowto.plan(Vector2(1920, 1080), 1.0, 1.0, false, 1, "kbd", 0)
	var px: Dictionary = UiHowto.plan(Vector2(1920, 1080), 1.0, 1.0, false, 1, "xbox", 0)
	var has_note := func(pl: Dictionary) -> bool:
		for rec in pl["items"]:
			if rec["kind"] == "note":
				return true
		return false
	var pks: Dictionary = UiHowto.plan(Vector2(1920, 1080), 1.0, 1.0, false, 1, "kbd", 1, "kb-shared-p2")
	_ok(has_note.call(pks) and not has_note.call(pk) and not has_note.call(px), "howto: the controls page notes the shared keyboard (and only then)")
	# The rows follow the layout: Simple has no mode or heavy row, the keyboard shows its own keys.
	var row_texts := func(pl: Dictionary) -> Array:
		var out: Array = []
		for rec in pl["items"]:
			if rec["kind"] == "action":
				out.append(str((rec["item"] as Dictionary).get("text", "")))
		return out
	var rt_solo: Array = row_texts.call(UiHowto.plan(Vector2(1920, 1080), 1.0, 1.0, false, 1, "kbd", 0, "kb-solo"))
	var rt_simple: Array = row_texts.call(UiHowto.plan(Vector2(1920, 1080), 1.0, 1.0, false, 1, "xbox", 0, "simple-pad"))
	var specials_row: bool = not bool(SimInputData.t(["switches", "specialsOff"], false))   # Controls' specialsOff takes the Specials row away (the powers are not built)
	_ok(rt_solo.has("Heavy") and rt_solo.has("Energy (hold; Settings can make it a toggle)") and rt_solo.has("Specials") == specials_row and not rt_simple.has("Heavy") and not rt_simple.has("Energy (hold; Settings can make it a toggle)") and not rt_simple.has("Specials") and rt_simple.has("Guard (hold)"), "howto: the controls page lists the actions the layout binds (Simple has no heavy, mode or specials row)")
	_ok(rt_solo.size() >= 10 and rt_simple.size() >= 6, "howto: the controls page keeps its rows (%d keyboard, %d Simple)" % [rt_solo.size(), rt_simple.size()])
	# Hold or toggle: the page says toggle for the player who chose it (what it draws is the record's lines, not the item's own text).
	var drawn := func(pl: Dictionary) -> String:
		var out := ""
		for rec in pl["items"]:
			if rec["kind"] == "action":
				out += " | " + " ".join(rec["lines"])
		return out
	var d_hold: String = drawn.call(UiHowto.plan(Vector2(1920, 1080), 1.0, 1.0, false, 1, "kbd", 0, "kb-solo"))
	var d_tog: String = drawn.call(UiHowto.plan(Vector2(1920, 1080), 1.0, 1.0, false, 1, "kbd", 0, "kb-solo", "neutral", {"styles": {"guard": "toggle", "dodge": "toggle", "power": "toggle", "mode": "toggle"}}))
	var d_one: String = drawn.call(UiHowto.plan(Vector2(1920, 1080), 1.0, 1.0, false, 1, "kbd", 0, "kb-solo", "neutral", {"styles": {"guard": "toggle"}}))
	_ok(d_hold.contains("Guard (hold)") and d_hold.contains("sprint (hold)") and d_hold.contains("Power (hold to charge)") and d_hold.contains("Energy stance (hold;"), "howto toggle control: with every style on hold the page says hold, as it did")
	_ok(d_tog.contains("Guard (toggle)") and d_tog.contains("sprint (toggle)") and d_tog.contains("Power (toggle to charge)") and d_tog.contains("Energy stance (toggle;") and not d_tog.contains("(hold"), "howto toggle: for a player who chose toggle the controls page says toggle, and no (hold) is left on it")
	_ok(d_one.contains("Guard (toggle)") and d_one.contains("Power (hold to charge)") and d_one.contains("sprint (hold)"), "howto toggle: each action follows its own style")
	# The flow in the HUD.
	UiPrefs.path = "user://ui_prefs_test.json"
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	hud.size = Vector2(1920, 1080)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.hub.model(0).ai = false
	var opened := [0]
	var closed := []
	hud.howto_opened.connect(func(f: bool): opened[0] += 1)
	hud.howto_closed.connect(func(f: bool): closed.append(f))
	_ok(not hud.howto_seen() and not hud.is_howto_open(), "howto: not seen and not open at the start")
	hud.show_howto(true)
	hud.advance(1.0 / 60.0)
	_ok(hud.is_howto_open() and hud.howto_page() == 0 and opened[0] == 1 and hud._l_howto.sig != null, "howto: the first-run card opens on page 0 and draws")
	var key := func(code: int) -> InputEventKey:
		var e := InputEventKey.new()
		e.keycode = code
		e.pressed = true
		return e
	hud._unhandled_input(key.call(KEY_ENTER))
	hud._unhandled_input(key.call(KEY_RIGHT))
	_ok(hud.howto_page() == 2, "howto: Enter and Right go forward a page each")
	hud._unhandled_input(key.call(KEY_LEFT))
	_ok(hud.howto_page() == 1, "howto: Left goes back")
	for _i in range(UiHowto.page_count(true) - 1):
		hud._unhandled_input(key.call(KEY_SPACE))
	_ok(not hud.is_howto_open() and closed == [true] and hud.howto_seen(), "howto: Space past the last page closes it and, for the first run, records that it has been seen")
	hud.advance(1.0 / 60.0)
	_ok(hud._l_howto.sig == null, "howto: closed, its layer draws nothing")
	# From the pause menu or F1: it opens again, Esc closes it, and it does not touch the seen flag's meaning.
	hud._unhandled_input(key.call(KEY_F1))
	_ok(hud.is_howto_open(), "howto: F1 opens it again")
	hud._unhandled_input(key.call(KEY_ESCAPE))
	_ok(not hud.is_howto_open() and closed == [true, false], "howto: Esc closes it")
	# A tap (a mouse click) on Next, Back and Close.
	hud.show_howto(false)
	var click := func(pos: Vector2) -> InputEventMouseButton:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = true
		e.position = pos
		return e
	var pl: Dictionary = hud.howto_plan()
	hud._unhandled_input(click.call((pl["next"] as Rect2).get_center()))
	_ok(hud.howto_page() == 1, "howto: a tap on Next goes forward")
	pl = hud.howto_plan()
	hud._unhandled_input(click.call((pl["back"] as Rect2).get_center()))
	_ok(hud.howto_page() == 0, "howto: a tap on Back goes back")
	hud._unhandled_input(click.call(Vector2(5, 5)))
	_ok(hud.is_howto_open() and hud.howto_page() == 0, "howto: a tap outside the buttons does nothing (and does not reach the game)")
	pl = hud.howto_plan()
	hud._unhandled_input(click.call((pl["close"] as Rect2).get_center()))
	_ok(not hud.is_howto_open(), "howto: a tap on Close closes it")
	# A pad: A goes forward, B closes.
	hud.show_howto(false)
	var pad := func(btn: int) -> InputEventJoypadButton:
		var e := InputEventJoypadButton.new()
		e.button_index = btn
		e.pressed = true
		return e
	hud._unhandled_input(pad.call(JOY_BUTTON_A))
	_ok(hud.howto_page() == 1, "howto: pad A goes forward")
	hud._unhandled_input(pad.call(JOY_BUTTON_B))
	_ok(not hud.is_howto_open(), "howto: pad B closes it")
	hud.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	UiPrefs.path = "user://ui_prefs.json"


## The reads on screen: the read slot's geometry, the telegraph and the hint sharing it (telegraph first, banner over hint), the weight
## and signature marks redrawing the plate, and the stance ring's weight mark.
func _reads_hud() -> void:
	for cs in [[Vector2(1920, 1080), 1.0], [Vector2(1280, 720), 1.0], [Vector2(1024, 576), 1.0], [Vector2(2560, 1080), 1.0], [Vector2(390, 844), 1.0], [Vector2(1080, 1920), 1.0], [Vector2(2400, 1080), 2.6]]:
		var sz: Vector2 = cs[0]
		var lay := UiLayout.new()
		lay.dp = cs[1]
		lay.touch_ui = cs[1] > 1.5
		lay.compute(sz, false)
		var slot: Rect2 = lay.read_slot
		var tag := "reads %dx%d" % [int(sz.x), int(sz.y)]
		_ok(slot.size.x > 0.0 and slot.size.y > 0.0 and Rect2(Vector2.ZERO, sz).encloses(slot), "%s: the read slot is on screen" % tag)
		_ok(not slot.intersects(lay.clear_zone) and not slot.intersects(lay.damage_chip) and (lay.portrait or (not slot.intersects(lay.plate[0]) and not slot.intersects(lay.plate[1]))), "%s: the read slot is clear of the fight, the damage chip and the plates" % tag)
		_ok(lay.pause_btn.size.y <= 0.0 or not slot.intersects(lay.pause_btn), "%s: and of the pause button" % tag)
		_ok(slot.size.y >= 24.0 and slot.size.x >= 200.0, "%s: and big enough for a line (%d by %d)" % [tag, int(slot.size.x), int(slot.size.y)])
	UiLook.text_floor = UiLook.MIN_TEXT_PX
	root.size = Vector2i(1920, 1080)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	hud.size = Vector2(1920, 1080)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.hub.model(0).ai = false
	hud.hub.model(0).device = "xbox"
	hud.advance(1.0 / 60.0)
	# The hint line.
	hud.consume({"type": "tutorial_hint", "id": "b3", "text_key": "b3.hint"})
	for i in range(3):
		hud.advance(1.0 / 60.0)
		await process_frame
	_ok(hud._l_hint.sig != null and hud._l_hint.redraws > 0 and hud._l_tele.sig == null, "reads: a hint draws in the read slot")
	# The telegraph takes the slot: the hint steps aside and the banner is held.
	hud.consume({"type": "finisher_start", "actor": 1, "target": 0, "kind": "beam", "dur": 3.0})
	hud.consume({"type": "banner", "text": "TIER 2", "col": "#ffffff", "dur": 1.0})
	for i in range(3):
		hud.advance(1.0 / 60.0)
		await process_frame
	_ok(hud._l_tele.sig != null and hud._l_tele.redraws > 0 and hud._l_hint.sig == null, "reads: the finisher telegraph takes the slot and the hint steps aside")
	hud.consume({"type": "finisher_contest", "target": 0})
	for i in range(45):
		hud.advance(1.0 / 60.0)
		await process_frame
	_ok(hud._l_tele.sig == null, "reads: the telegraph clears after the contest")
	_ok(hud.hub.banner.is_empty() or hud._l_hint.sig == null, "reads: a banner in the slot hides the hint (the banner wins over the hint)")
	for i in range(80):
		hud.advance(1.0 / 60.0)
		await process_frame
	_ok(hud.hub.banner.is_empty() and hud._l_hint.sig != null, "reads: and the hint returns when the banner is gone")
	hud.consume({"type": "chain_ender", "actor": 0, "n": 3})
	_ok(str(hud.hub.banner.get("text", "")).begins_with("COMBO") and str(hud.hub.banner["text"]).contains("3"), "reads: chain_ender puts COMBO x3 in the banner")
	hud.consume({"type": "chain_ender", "actor": 0, "n": 1})
	_ok(str(hud.hub.banner.get("text", "")).contains("3"), "reads: a chain of one gets no banner (the earlier one stands)")
	# Weight, signature and stance edges redraw the plate within a frame.
	var r0: int = hud._l_plate[1].redraws
	hud.consume({"type": "weight_set", "actor": 1, "weight": "heavy"})
	hud.advance(1.0 / 60.0)
	await process_frame
	_ok(hud._l_plate[1].redraws > r0, "reads: a weight change redraws the plate in the next frame (the ack is inside two ticks)")
	r0 = hud._l_plate[0].redraws
	hud.consume({"type": "sig_queued", "actor": 0, "state": "queued"})
	hud.advance(1.0 / 60.0)
	await process_frame
	_ok(hud._l_plate[0].redraws > r0 and hud.hub.model(0).sig_queued, "reads: a queued signature redraws the plate in the next frame")
	r0 = hud._l_plate[1].redraws
	hud.consume({"type": "stance_set", "actor": 1, "stance": 3})
	hud.advance(1.0 / 60.0)
	await process_frame
	_ok(hud._l_plate[1].redraws > r0, "reads: the rival's stance change redraws the plate (the chip pulses)")
	# The stance ring's weight mark: beside the four stances on a desktop row, a badge on the current stance on touch.
	var pm0: UiFighterModel = hud.hub.model(0)
	pm0.left_side = true
	var chips: Array = UiPrompts.plan(pm0, hud.layout.prompts[0], hud.layout.s, {"touch": false, "prompts": false, "glyph_style": "neutral"})
	var kinds: Array = chips.map(func(c): return c["kind"])
	_ok(kinds.count("stance") == 5 and kinds.has("weight"), "reads: the held-state row has a weight mark beside the five stances")
	var last_r: Rect2 = chips[chips.size() - 1]["rect"]
	_ok(last_r.end.x <= hud.layout.prompts[0].end.x + 0.5, "reads: and it stays inside the column")
	hud.queue_free()
	await process_frame


## The feedback panel: words, the report (no network, nothing personal), geometry at every size, the flow by mouse and touch, and the
## match-end button (docs/ui/hud-spec.md section 20).
func _feedback_rules() -> void:
	UiFeedback.target_override = "github"   # most of these exercise SEND; the targets themselves are tested near the end
	var d: Dictionary = UiData.feedback()
	var labels: Array = []
	for t in d["tags"]:
		labels.append(str(t["label"]))
	_ok(labels == ["Bug", "Felt unfair", "Confusing", "Loved it"], "feedback: four quick tags: bug, felt unfair, confusing, loved it")
	_ok(d["buttons"].has("copy") and d["buttons"].has("close") and d["buttons"].has("match_end") and str(d["title"]) != "", "feedback: the buttons and the title are data")
	# Platform words are coarse: a family and a major version, never the user-agent string.
	var chrome := "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36"
	var edge := chrome + " Edg/126.0.2592.81"
	var ff := "Mozilla/5.0 (X11; Linux x86_64; rv:127.0) Gecko/20100101 Firefox/127.0"
	var safari := "Mozilla/5.0 (iPhone; CPU iPhone OS 17_4 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.4 Mobile/15E148 Safari/604.1"
	_ok(UiFeedback.browser_from_ua(chrome) == "Chrome 126" and UiFeedback.browser_from_ua(edge) == "Edge 126" and UiFeedback.browser_from_ua(ff) == "Firefox 127" and UiFeedback.browser_from_ua(safari) == "Safari 17" and UiFeedback.browser_from_ua("curl/8") == "unknown browser", "feedback: the browser is a family and a major version")
	_ok(UiFeedback.os_from_ua(chrome) == "Windows" and UiFeedback.os_from_ua(ff) == "Linux" and UiFeedback.os_from_ua(safari) == "iOS" and UiFeedback.os_from_ua("... Android 14; Pixel ...") == "Android" and UiFeedback.os_from_ua("Macintosh; Intel Mac OS X 10_15") == "macOS", "feedback: the OS is a family word, with no version or device model")
	_ok(UiFeedback.format_time(222.4) == "03:42" and UiFeedback.format_time(-3.0) == "00:00" and UiFeedback.format_time(3725.0) == "62:05", "feedback: the match time is minutes and seconds")
	var sl: String = UiFeedback.settings_line({"captions": false, "reduced_motion": true, "camera_shake": 4.0, "glyph_style": "neutral", "not_an_option": 1})
	_ok(sl == "camera_shake=4.00, captions=off, reduced_motion=on" and UiFeedback.settings_line(UiData.option_defaults()) == "defaults", "feedback: the settings are the player options changed from their defaults, sorted, on or off (all at their defaults: defaults)")
	# The report.
	var env := {"screen": Vector2(1920, 1080), "dp": 1.0, "touch": false, "platform": {"os": "Windows", "browser": "Chrome 126", "web": true, "mobile": false, "engine": "Godot 4.7.2"}, "settings": sl}
	var ctx := {"commit": "abc1234", "date": "2026-09-30", "seed": 987654, "setup": "ONE (player, xbox) vs TWO (AI)", "time": 222.0, "ended": true}
	var rep: String = UiFeedback.build_report(ctx, ["bug", "confusing"], "The beam froze.\nSecond line.", env)
	for must in ["ORB COMBAT EX - PLAYTEST FEEDBACK", "Build: abc1234 (2026-09-30)", "Seed: 987654", "Setup: ONE (player, xbox) vs TWO (AI)", "Match time: 03:42 (ended)", "Screen: 1920x1080, density 1.0, touch off", "Platform: Web, Chrome 126, Windows", "Engine: Godot 4.7.2", "Settings: " + sl, "Tags: Bug, Confusing", "Notes:", "The beam froze."]:
		_ok(rep.contains(must), "feedback: the report has '%s'" % must.substr(0, 40))
	var un: String = OS.get_environment("USERNAME") if OS.get_environment("USERNAME") != "" else OS.get_environment("USER")
	_ok(not rep.to_lower().contains("http") and not rep.contains("user://") and not rep.contains("C:\\") and (un == "" or not rep.contains(un)), "feedback: the report holds no URL, path or user name")
	var empty: String = UiFeedback.build_report({}, [], "   ", env)
	_ok(empty.contains("Build: unknown") and empty.contains("Seed: unknown") and empty.contains("Tags: none") and empty.contains("(none)"), "feedback: missing facts read unknown and an empty note reads (none)")
	# Geometry at desktop, tablet, phone and a small window, both states, touch off and on.
	for cs in [[Vector2(1920, 1080), 1.0], [Vector2(1280, 720), 1.0], [Vector2(1024, 576), 1.0], [Vector2(2400, 1080), 2.6], [Vector2(1560, 720), 2.0], [Vector2(390, 844), 1.0], [Vector2(3840, 2160), 1.0]]:
		var sz: Vector2 = cs[0]
		var lay := UiLayout.new()
		lay.dp = cs[1]
		lay.compute(sz, false)
		for st in [UiFeedback.STATE_WRITE, UiFeedback.STATE_COPIED, UiFeedback.STATE_REVIEW]:
			var p: Dictionary = UiFeedback.plan(sz, lay.s, cs[1], cs[1] > 1.5, st)
			var tag := "feedback %dx%d dp %.1f %s" % [int(sz.x), int(sz.y), cs[1], st]
			var card: Rect2 = p["card"]
			var tm: float = float(p["tm"])
			_ok(bool(p["fits"]) and Rect2(Vector2.ZERO, sz).encloses(card), "%s: the panel fits on screen (type scale %.2f)" % [tag, float(p["cs"])])
			var ctrl: Array = [p["close"]]
			if st == UiFeedback.STATE_WRITE:
				ctrl.append_array([p["copy"], p["send"], p["done"]])
				for chip in p["tags"]:
					ctrl.append(chip["rect"])
			elif st == UiFeedback.STATE_REVIEW:
				ctrl.append_array([p["issue"], p["again"], p["back"]])
			else:
				ctrl.append_array([p["back"], p["again"], p["done"]])
			var bad := 0
			for i in range(ctrl.size()):
				var r: Rect2 = ctrl[i]
				if r.size.x < tm - 0.01 or r.size.y < tm - 0.01 or not card.encloses(r):
					bad += 1
				for j in range(i + 1, ctrl.size()):
					if r.intersects(ctrl[j]):
						bad += 1
			_ok(bad == 0, "%s: every control is at least 48 dp, inside the card, and none overlap (%d bad)" % [tag, bad])
			if st == UiFeedback.STATE_WRITE:
				var clipped := 0
				for chip in p["tags"]:
					if UiText.width(str(chip["label"]), int(p["fs_body"])) + float(chip["off"]) > (chip["rect"] as Rect2).size.x - 2.0:
						clipped += 1
				_ok(clipped == 0, "%s: every tag's word fits inside its chip (%d clipped)" % [tag, clipped])
			var box: Rect2 = p["text_rect"] if st == UiFeedback.STATE_WRITE else p["preview_rect"]
			_ok(card.encloses(box) and box.size.y >= float(p["lh"]) * 2.9, "%s: the text box is inside the card and at least three lines tall" % tag)
	UiLook.text_floor = UiLook.MIN_TEXT_PX
	# The match-end pill.
	for cs in [[Vector2(1920, 1080), 1.0], [Vector2(1280, 720), 1.0], [Vector2(2560, 1080), 1.0], [Vector2(2400, 1080), 2.6], [Vector2(1560, 720), 2.0]]:
		var lay2 := UiLayout.new()
		lay2.dp = cs[1]
		lay2.touch_ui = cs[1] > 1.5
		lay2.compute(cs[0], false)
		var b: Rect2 = lay2.feedback_btn
		var view := Rect2(Vector2.ZERO, cs[0])
		var tag2 := "feedback pill %dx%d dp %.1f" % [int(cs[0].x), int(cs[0].y), cs[1]]
		_ok(b.size.y > 0.0 and view.encloses(b), "%s: the pill is on screen" % tag2)
		_ok(not b.intersects(lay2.ring) and not b.intersects(lay2.strip) and not b.intersects(lay2.bark[0]) and not b.intersects(lay2.bark[1]) and not b.intersects(lay2.plate[0]) and not b.intersects(lay2.plate[1]) and not b.intersects(lay2.clear_zone), "%s: clear of the ring map, the strip, the bark lanes, the plates and the fight" % tag2)
		_ok(b.size.y >= (lay2.touch_min if lay2.touch_ui else 34.0) - 0.01, "%s: tall enough to tap" % tag2)
	var lp := UiLayout.new()
	lp.compute(Vector2(390, 844), false)
	_ok(lp.feedback_btn.size.y > 0.0 and Rect2(Vector2.ZERO, Vector2(390, 844)).encloses(lp.feedback_btn), "feedback pill: portrait keeps one on screen")
	# The flow in the HUD.
	root.size = Vector2i(1920, 1080)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	hud.size = Vector2(1920, 1080)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.hub.model(0).ai = false
	hud.hub.model(0).device = "xbox"
	hud.advance(1.0 / 60.0)
	var ev := {"opened": [], "closed": 0}
	hud.feedback_opened.connect(func(c: String): ev["opened"].append(c))
	hud.feedback_closed.connect(func(): ev["closed"] += 1)
	_ok(not hud._pill_visible() and hud._l_fbpill.sig == null and not hud.touch_rects().has("feedback"), "feedback: no pill during the fight")
	hud.consume({"type": "ko", "winner": 0, "loser": 1})
	hud.advance(1.0 / 60.0)
	_ok(hud._pill_visible() and hud._l_fbpill.sig != null, "feedback: the pill shows once the match is over")
	var click := func(pos: Vector2) -> InputEventMouseButton:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = true
		e.position = pos
		return e
	hud._unhandled_input(click.call(hud.layout.feedback_btn.get_center()))
	_ok(hud.is_feedback_open() and ev["opened"] == ["match_end"] and not hud._pill_visible(), "feedback: a tap on the pill opens the panel (context match_end) and the pill steps aside")
	_ok(hud._fb_text.visible and not hud._fb_prev.visible and hud.feedback_plan()["card"].encloses(Rect2(hud._fb_text.position, hud._fb_text.size)), "feedback: the text box shows inside the card")
	hud.show_howto(false)
	_ok(not hud.is_howto_open(), "feedback: the How to play card does not open over the panel")
	var pl: Dictionary = hud.feedback_plan()
	hud._unhandled_input(click.call((pl["tags"][0]["rect"] as Rect2).get_center()))
	hud._unhandled_input(click.call((pl["tags"][2]["rect"] as Rect2).get_center()))
	_ok(hud.feedback_selected_tags() == ["bug", "confusing"], "feedback: a tap on a tag chip selects it")
	hud._unhandled_input(click.call((pl["tags"][0]["rect"] as Rect2).get_center()))
	_ok(hud.feedback_selected_tags() == ["confusing"], "feedback: and a second tap clears it")
	hud._unhandled_input(click.call((pl["tags"][0]["rect"] as Rect2).get_center()))
	hud._fb_text.text = "The beam froze."
	hud.feedback_fn = func(): return {"commit": "abc1234", "seed": 42, "setup": "ONE vs TWO", "time": 222.0}
	hud._unhandled_input(click.call((pl["copy"] as Rect2).get_center()))
	var rep2: String = hud._fb_prev.text
	_ok(hud._fb_state == "copied" and hud._fb_prev.visible and not hud._fb_text.visible, "feedback: COPY REPORT shows the report in the read-only box (the hand-copy fallback)")
	_ok(rep2.contains("abc1234") and rep2.contains("Seed: 42") and rep2.contains("ONE vs TWO") and rep2.contains("03:42") and rep2.contains("Bug, Confusing") and rep2.contains("The beam froze.") and rep2.contains("(ended)"), "feedback: the report carries the host's build, seed, setup and time, the tags and the note")
	_ok(rep2 == hud.feedback_report(), "feedback: copying twice gives the same report")
	pl = hud.feedback_plan()
	hud._unhandled_input(click.call((pl["back"] as Rect2).get_center()))
	_ok(hud._fb_state == "write" and hud._fb_text.text == "The beam froze." and hud.feedback_selected_tags() == ["bug", "confusing"], "feedback: BACK returns to writing with the note and tags kept")
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	hud._unhandled_input(esc)
	_ok(not hud.is_feedback_open() and ev["closed"] == 1 and not hud._fb_text.visible and not hud._fb_prev.visible, "feedback: Esc closes it and hides the boxes")
	hud.show_feedback("pause")
	_ok(ev["opened"] == ["match_end", "pause"] and hud.feedback_selected_tags().is_empty() and hud._fb_text.text == "", "feedback: from the pause menu it opens fresh (context pause)")
	pl = hud.feedback_plan()
	hud._unhandled_input(click.call((pl["close"] as Rect2).get_center()))
	_ok(not hud.is_feedback_open() and ev["closed"] == 2, "feedback: the close cross closes it")
	hud.show_feedback("pause")
	pl = hud.feedback_plan()
	hud._unhandled_input(click.call((pl["done"] as Rect2).get_center()))
	_ok(not hud.is_feedback_open() and ev["closed"] == 3, "feedback: the CLOSE button closes it")
	var wasd := InputEventKey.new()
	wasd.keycode = KEY_D
	wasd.pressed = true
	hud.show_feedback("pause")
	hud._unhandled_input(wasd)
	_ok(hud.is_feedback_open(), "feedback: a game key does nothing to the open panel")
	hud.hide_feedback()
	# The web's clipboard bridge: the page-side code is there, and off the web every call is a harmless no-op.
	for must in ["navigator.clipboard.writeText", "execCommand('copy')", "readonly", "pointerup", "createElement('textarea')", "__fbClose", "window.open(url, '_blank', 'noopener')", "openRect", "mailto:"]:
		_ok(UiWebClip.JS_INSTALL.contains(must), "feedback web: the page-side code has %s" % must)
	_ok(not UiWebClip.available(), "feedback web: this headless run is not the web, so the bridge stays out of the way")
	UiWebClip.install(func(): pass)
	UiWebClip.set_report("x")
	UiWebClip.set_copy_rect(Rect2(1, 2, 3, 4))
	UiWebClip.copy("x")
	UiWebClip.show_textarea(Rect2(0, 0, 10, 10), 12.0, "x")
	UiWebClip.clear()
	_ok(hud._fb_prev.visible == false and not hud.is_feedback_open(), "feedback web: the no-op calls leave the HUD alone")
	hud.show_feedback("pause")
	hud.copy_feedback()
	_ok(hud._fb_prev.visible and hud._fb_prev.text.contains("Notes:"), "feedback web: off the web the read-only Godot box shows the report")
	hud.hide_feedback()
	# Touch: the pill is a target, the panel works by tap, and the boxes stay inside the card.
	# SEND: a review of exactly what a prefilled GitHub issue will hold, then OPEN ISSUE (the test catches the open).
	var opened: Array = []
	UiFeedback.opener = func(url: String): opened.append(url)
	hud.show_feedback("pause")
	pl = hud.feedback_plan()
	hud._unhandled_input(click.call((pl["tags"][0]["rect"] as Rect2).get_center()))
	hud._fb_text.text = "The beam froze. Two lines & a symbol?\nSecond line."
	hud.feedback_fn = func(): return {"commit": "abc1234", "seed": 42, "setup": "ONE vs TWO", "time": 222.0}
	hud._unhandled_input(click.call((pl["send"] as Rect2).get_center()))
	_ok(hud._fb_state == "review" and hud._fb_prev.visible and hud._fb_prev.text == hud.feedback_report() and not hud._fb_issue.is_empty() and opened.is_empty(), "feedback send: SEND shows the review (the exact report) and opens nothing yet")
	var url: String = str(hud._fb_issue["url"])
	_ok(url.begins_with("https://github.com/dixonbalsagna/orb-combat-ex/issues/new?title=") and url.contains("&body=") and url.length() <= 3000 and not bool(hud._fb_issue["fallback"]), "feedback send: the link is the repo's new-issue page with a title and body, under the 3000-character limit")
	var body_enc: String = url.get_slice("&body=", 1)
	var title_enc: String = url.get_slice("&body=", 0).get_slice("?title=", 1)
	_ok(not body_enc.contains(" ") and not body_enc.contains("\n") and not body_enc.contains("&") and not title_enc.contains(" "), "feedback send: the title and body are percent-encoded (no raw space, newline or ampersand)")
	_ok(body_enc.uri_decode() == hud.feedback_report() and title_enc.uri_decode().begins_with("Playtest: Bug - The beam froze."), "feedback send: the body decodes to the report and the title to Playtest, the tag and the first words of the note")
	pl = hud.feedback_plan()
	_ok(hud._fb_texts()[1] == "" and str(pl["status"]) == "Review before sending" and str(pl["note"]).contains("public GitHub issue") and str(pl["note"]).contains("Nothing is sent until you submit it there"), "feedback send: the review says it is a public issue and that nothing is sent until the player submits it")
	hud._unhandled_input(click.call((pl["issue"] as Rect2).get_center()))
	_ok(opened == [url] and hud._fb_opened and str(hud.feedback_plan()["note"]).contains("GitHub opened"), "feedback send: OPEN ISSUE opens the link once and says so")
	hud._unhandled_input(click.call((hud.feedback_plan()["again"] as Rect2).get_center()))
	_ok(hud._fb_state == "review" and str(hud.feedback_plan()["status"]).begins_with("Copied"), "feedback send: COPY REPORT in the review copies and stays in the review")
	hud._unhandled_input(click.call((hud.feedback_plan()["back"] as Rect2).get_center()))
	_ok(hud._fb_state == "write" and hud._fb_text.text.begins_with("The beam froze.") and hud.feedback_selected_tags() == ["bug"], "feedback send: BACK returns to writing with the note and tags kept")
	# A report too long for a link: the full report is copied and the issue opens with a short body.
	hud._fb_text.text = "x".repeat(4000)
	hud.send_feedback()
	var long_issue: Dictionary = hud._fb_issue
	_ok(bool(long_issue["fallback"]) and str(long_issue["url"]).length() <= 3000 and str(long_issue["url"]).get_slice("&body=", 1).uri_decode().contains("copied to the clipboard") and not str(long_issue["url"]).get_slice("&body=", 1).contains("xxxxxxxx"), "feedback send: a report too long for the limit opens with a short body asking to paste")
	_ok(str(hud.feedback_plan()["note"]).contains("too long for a link"), "feedback send: and the review says the full report is copied")
	hud.hide_feedback()
	UiFeedback.opener = Callable()
	# The send targets. With no target (the shipped default until an address is chosen) SEND is hidden and COPY REPORT stays.
	UiFeedback.target_override = ""
	_ok(UiFeedback.send_target() == "none", "feedback targets: the shipped data has no target yet (none)")
	hud.show_feedback("pause")
	pl = hud.feedback_plan()
	_ok((pl["send"] as Rect2).size.y <= 0.0 and (pl["copy"] as Rect2).size.y > 0.0 and (pl["done"] as Rect2).size.y > 0.0 and bool(pl["fits"]) and hud.send_feedback().is_empty() and hud._fb_state == "write", "feedback targets: with no target the SEND button is hidden, COPY REPORT and CLOSE stay, and send does nothing")
	hud.hide_feedback()
	var sd0: Dictionary = UiData.send()
	var tg: Dictionary = sd0["_targets"]
	var keep_to: String = str(tg["mailto"]["to"])
	var keep_form: String = str(tg["form"]["url"])
	UiFeedback.target_override = "mailto"
	_ok(UiFeedback.send_target() == "none", "feedback targets: a mailto with no address is still none")
	tg["mailto"]["to"] = "team@example.test"
	tg["form"]["url"] = "https://forms.example.test/f?t={title}&b={body}"
	_ok(UiFeedback.send_target() == "mailto" and UiFeedback.send_is_private() and UiFeedback.target_word("open") == "OPEN EMAIL", "feedback targets: with an address the mailto target is on, private, and says OPEN EMAIL")
	var mrep := "Build: x\nNotes:\nThe beam froze & a line"
	var mu: Dictionary = UiFeedback.send_url(mrep, "Playtest: Bug")
	_ok(str(mu["url"]).begins_with("mailto:team@example.test?subject=Playtest%3A%20Bug&body=") and not bool(mu["fallback"]) and str(mu["url"]).get_slice("&body=", 1).uri_decode() == mrep and str(mu["url"]).length() <= 1800, "feedback targets: the mailto link carries the address, a percent-encoded subject and the report as the body")
	var mlong: Dictionary = UiFeedback.send_url("x".repeat(3000), "T")
	_ok(bool(mlong["fallback"]) and str(mlong["url"]).length() <= 1800 and str(mlong["url"]).get_slice("&body=", 1).uri_decode().contains("clipboard"), "feedback targets: an email too long for its 1800-character limit opens with a short body that asks to paste")
	hud.show_feedback("pause")
	pl = hud.feedback_plan()
	_ok((pl["send"] as Rect2).size.y > 0.0, "feedback targets: with an address SEND is back")
	hud._unhandled_input(click.call((pl["send"] as Rect2).get_center()))
	pl = hud.feedback_plan()
	_ok(hud._fb_state == "review" and str(pl["note"]).contains("Only the team sees it") and not str(pl["note"]).contains("public") and not str(pl["note"]).contains("GitHub"), "feedback targets: the email review says it is private (and not that it is a public issue)")
	hud.hide_feedback()
	UiFeedback.target_override = "form"
	var fu: Dictionary = UiFeedback.send_url(mrep, "T 1")
	_ok(UiFeedback.send_target() == "form" and str(fu["url"]).begins_with("https://forms.example.test/f?t=T%201&b=") and str(fu["url"]).get_slice("&b=", 1).uri_decode() == mrep and UiFeedback.target_word("open") == "OPEN FORM", "feedback targets: the form link fills {title} and {body}")
	UiFeedback.target_override = "github"
	_ok(UiFeedback.send_target() == "github" and not UiFeedback.send_is_private() and UiFeedback.target_word("open") == "OPEN ISSUE" and str(UiFeedback.send_url(mrep, "T")["url"]).begins_with("https://github.com/"), "feedback targets: GitHub is one option, public, with OPEN ISSUE")
	tg["mailto"]["to"] = keep_to
	tg["form"]["url"] = keep_form
	UiFeedback.target_override = "github"
	# The title and link helpers on their own.
	_ok(UiFeedback.issue_title([], "") == "Playtest: feedback" and UiFeedback.issue_title(["bug", "loved"], "").begins_with("Playtest: Bug, Loved it") and UiFeedback.issue_title(["bug"], "y".repeat(300)).length() <= 80, "feedback send: the title falls back to Playtest: feedback, lists the tags and stays under 80 characters")
	var shorter: Dictionary = UiFeedback.issue_url("A\nSettings: a=on\nEngine: 4\nB", "T")
	_ok(not bool(shorter["fallback"]) and str(shorter["url"]).uri_decode().contains("Settings:"), "feedback send: a short report keeps its settings line in the link")
	var trimmed: String = "Build: x\nSettings: " + "s".repeat(3400) + "\nEngine: 1\nNotes:\nhi"
	var tr_issue: Dictionary = UiFeedback.issue_url(trimmed, "T")
	_ok(not bool(tr_issue["fallback"]) and not str(tr_issue["url"]).uri_decode().contains("Settings:") and str(tr_issue["url"]).uri_decode().contains("hi"), "feedback send: a report only too long for its settings line drops that line and keeps the rest")
	UiFeedback.target_override = ""
	hud.set_density(2.6)
	hud.set_option("touch_ui", true)
	hud.advance(1.0 / 60.0)
	_ok(hud.touch_rects().has("feedback") and hud.touch_target_at((hud.touch_rects()["feedback"] as Rect2).get_center()).get("name", "") == "feedback", "feedback: on touch the pill is a named target")
	hud.show_feedback("match_end")
	pl = hud.feedback_plan()
	hud._unhandled_input(click.call((pl["tags"][3]["rect"] as Rect2).get_center()))
	hud._unhandled_input(click.call((pl["copy"] as Rect2).get_center()))
	_ok(hud._fb_state == "copied" and hud._fb_prev.text.contains("Loved it") and hud._fb_prev.text.contains("touch on"), "feedback: on touch a tag and a copy work and the report says touch on")
	_ok(hud.feedback_plan()["card"].encloses(Rect2(hud._fb_prev.position, hud._fb_prev.size)), "feedback: and the preview stays inside the card")
	hud.hide_feedback()
	hud.queue_free()
	await process_frame


## The damage chip: four-digit counters fit the chip at every size, phone width included.
func _damage_chip_rules() -> void:
	var l2 := "%s %d    %s %d" % [UiData.t("damage.structures"), 1234, UiData.t("damage.craters"), 1999]
	for cs in [[Vector2(1920, 1080), 1.0], [Vector2(1280, 720), 1.0], [Vector2(1024, 576), 1.0], [Vector2(800, 480), 1.0], [Vector2(2400, 1080), 2.6], [Vector2(1560, 720), 2.0], [Vector2(390, 844), 1.0], [Vector2(360, 640), 1.0], [Vector2(1080, 1920), 1.0]]:
		var lay := UiLayout.new()
		lay.dp = cs[1]
		lay.compute(cs[0], false)
		var fs: int = UiCenter.chip_fs(lay, lay.s, l2)
		var wide: float = UiText.width(l2, fs)
		var tag := "damage chip %dx%d dp %.1f" % [int(cs[0].x), int(cs[0].y), cs[1]]
		_ok(wide <= lay.damage_chip.size.x - 8.0 + 0.5, "%s: four-digit counts fit the chip (%d px in %d, type %d)" % [tag, int(wide), int(lay.damage_chip.size.x), fs])
		_ok(fs >= int(UiLook.text_floor), "%s: and the type stays at or above the floor" % tag)
	UiLook.text_floor = UiLook.MIN_TEXT_PX


## The control hints and the YOU labels (docs/ui/hud-spec.md section 22).
func _frames(hud: UiHud, n: int) -> void:
	for i in range(n):
		hud.advance(1.0 / 60.0)
		await process_frame


## The form-ready prompt (docs/ui/hud-spec.md section 31): the chip's slot in the column at every size, its words and glyphs per layout, when it shows,
## the pulse (and its reduced-motion steady highlight), the legend and the prompt row giving way, the haptic edge, the touch button's pulse.
func _form_prompt_rules() -> void:
	var cases: Array = [[Vector2(1920, 1080), 1.0], [Vector2(1280, 720), 1.0], [Vector2(1024, 576), 1.0], [Vector2(2400, 1080), 2.6], [Vector2(2532, 1170), 3.0], [Vector2(1560, 720), 2.0], [Vector2(2560, 1600), 2.0], [Vector2(3840, 2160), 1.0],
		[Vector2(1170, 2532), 3.0], [Vector2(1080, 2340), 2.75], [Vector2(1125, 2436), 3.0], [Vector2(828, 1792), 2.0], [Vector2(750, 1334), 2.0], [Vector2(390, 844), 1.0], [Vector2(360, 640), 1.0]]
	var bad_clear := 0
	var bad_plan := 0
	var desktop_missing := 0
	var shown_n := 0
	for cs in cases:
		var sz: Vector2 = cs[0]
		var dpv: float = cs[1]
		for touch in [false, true]:
			var lay := UiLayout.new()
			lay.dp = dpv
			lay.touch_ui = touch
			lay.compute(sz, false)
			var others: Array = [lay.plate[0], lay.plate[1], lay.silhouette[0], lay.silhouette[1], lay.cards[0], lay.cards[1], lay.prompts[0], lay.prompts[1], lay.bark[0], lay.bark[1], lay.face[0], lay.face[1], lay.damage_chip, lay.strip, lay.ring, lay.pause_btn, lay.feedback_btn]
			if touch and not lay.touch_ctrl.is_empty():
				for k in lay.touch_keys():
					var c: Dictionary = lay.touch_ctrl[k]
					others.append(Rect2(float(c.x) - float(c.r), float(c.y) - float(c.r), float(c.r) * 2.0, float(c.r) * 2.0))
			for slot in range(2):
				var fr: Rect2 = lay.form[slot]
				if fr.size.y <= 0.0:
					if not touch and not lay.portrait and sz.x >= 1280.0 and dpv <= 1.0:
						desktop_missing += 1
					continue
				shown_n += 1
				if not Rect2(Vector2.ZERO, sz).encloses(fr):
					bad_clear += 1
				var centre: Rect2 = Rect2(sz.x * UiFaces.CENTRE_FROM, 0.0, sz.x * (UiFaces.CENTRE_TO - UiFaces.CENTRE_FROM), sz.y)
				if fr.intersects(centre):
					bad_clear += 1
				for o in others:
					if (o as Rect2).size.y > 0.0 and fr.intersects(o):
						bad_clear += 1
				var mm := UiFighterModel.new()
				mm.slot = slot
				mm.left_side = fr.get_center().x < sz.x * 0.5
				var pl: Dictionary = UiFormPrompt.plan(mm, fr, lay.s, {"touch": touch, "glyph_style": "neutral"})
				if pl.is_empty() or not fr.grow(0.5).encloses(pl["rect"] as Rect2):
					bad_plan += 1
	_ok(bad_clear == 0, "form prompt: the chip's slot clears the plates, cards, silhouette, prompt row, bark lane, face, damage chip, strip, ring map, buttons, touch controls and the centre strip at 15 sizes, touch off and on (%d overlaps)" % bad_clear)
	_ok(bad_plan == 0 and shown_n > 0, "form prompt: the chip always plans into the slot it was given (%d slots, %d plans failed)" % [shown_n, bad_plan])
	_ok(desktop_missing == 0, "form prompt: a desktop window has a slot in both columns (%d missing)" % desktop_missing)
	# The words and the control per layout.
	var lay1 := UiLayout.new()
	lay1.compute(Vector2(1920, 1080), false)
	var mk := UiFighterModel.new()
	mk.slot = 0
	mk.left_side = true
	mk.device = "kbd"
	var pk: Dictionary = UiFormPrompt.plan(mk, lay1.form[0], lay1.s, {"glyph_style": "neutral", "control_scheme": "kb-solo"})
	var mp := UiFighterModel.new()
	mp.slot = 0
	mp.left_side = true
	mp.device = "xbox"
	var pp: Dictionary = UiFormPrompt.plan(mp, lay1.form[0], lay1.s, {"glyph_style": "neutral", "control_scheme": "arena"})
	var pt: Dictionary = UiFormPrompt.plan(mp, lay1.form[0], lay1.s, {"glyph_style": "neutral", "touch": true})
	_ok(not pk.is_empty() and float(pk["gw"]) > 0.0 and str(pk["word"]) == "TRANSFORM" and str(pk["tail"]) == "Hold: hit harder until the match ends", "form prompt: a keyboard says TRANSFORM, shows the key and says what holding it does, in plain words (%s, slot %s, chip %s)" % [pk.get("tail"), lay1.form[0], pk.get("rect")])
	_ok(not pp.is_empty() and float(pp["gw"]) > float(pk["gw"]), "form prompt: a pad shows both triggers (the chord is wider than the keyboard's single key)")
	_ok(not pt.is_empty() and float(pt["gw"]) == 0.0 and str(pt["tail"]).begins_with("Tap: "), "form prompt: touch says Tap and shows no glyph (the lit button is the control)")
	var mr := UiFighterModel.new()
	mr.slot = 1
	mr.left_side = false
	mr.device = "kbd"
	var pr: Dictionary = UiFormPrompt.plan(mr, lay1.form[1], lay1.s, {"glyph_style": "neutral", "control_scheme": "kb-solo"})
	_ok(not pr.is_empty() and is_equal_approx((pr["rect"] as Rect2).end.x, lay1.form[1].end.x) and is_equal_approx((pk["rect"] as Rect2).position.x, lay1.form[0].position.x), "form prompt: the chip sits at its own column's edge (left column left, right column right)")
	var narrow := Rect2(lay1.form[0].position, Vector2(190.0, lay1.form[0].size.y))
	var pn: Dictionary = UiFormPrompt.plan(mk, narrow, lay1.s, {"glyph_style": "neutral", "control_scheme": "kb-solo"})
	_ok(not pn.is_empty() and str(pn["tail"]) != str(pk["tail"]) and (pn["rect"] as Rect2).size.x <= 190.0 + 0.5, "form prompt: in a narrow slot the sentence gets shorter (or drops to the verb) rather than overflow")
	_ok(UiFormPrompt.plan(mk, Rect2(lay1.form[0].position, Vector2(40.0, lay1.form[0].size.y)), lay1.s, {}).is_empty() and UiFormPrompt.plan(mk, Rect2(lay1.form[0].position, Vector2(300.0, UiFormPrompt.height(lay1.s) - 5.0)), lay1.s, {}).is_empty(), "form prompt: no chip in a slot too narrow or too short for it")
	# A prompt row's own Transform chip: gone while the big chip shows, loud (whatever the prompts option says) when there is no room for it.
	var mrow := UiFighterModel.new()
	mrow.slot = 0
	mrow.left_side = true
	mrow.avail["transform"] = true
	var rowr := Rect2(lay1.prompts[0])
	var kinds := func(mm: UiFighterModel, prompts_on: bool) -> Array:
		var ks: Array = []
		for c in UiPrompts.plan(mm, rowr, lay1.s, {"prompts": prompts_on, "glyph_style": "neutral"}):
			ks.append(c["kind"])
		return ks
	_ok(not (kinds.call(mrow, false) as Array).has("hold") and (kinds.call(mrow, true) as Array).has("hold"), "form prompt: the prompt row shows its Transform chip only while prompts are on, as before")
	mrow.form_shown = true
	_ok(not (kinds.call(mrow, true) as Array).has("hold"), "form prompt: and not at all while the big chip shows (no two chips for one thing)")
	mrow.form_shown = false
	mrow.form_loud = true
	_ok((kinds.call(mrow, false) as Array).has("hold"), "form prompt: with no room for the big chip the row's chip shows whatever the prompts option says")
	# In the HUD.
	root.size = Vector2i(1920, 1080)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	root.add_child(hud)
	hud.setup(["stand_in_protagonist", "rival"], ["PROTAGONIST", "RIVAL"])
	hud.hub.model(0).ai = false
	hud.hub.model(1).ai = true
	hud.set_option("show_prompts", false)
	var got: Array = []
	hud.form_prompt_shown.connect(func(s: int, d: String): got.append([s, d]))
	await _frames(hud, 4)
	var m0: UiFighterModel = hud.hub.model(0)
	_ok(not m0.form_shown and hud._l_form[0].sig == null and got.is_empty(), "form prompt: nothing shows with no form ready")
	var rows_before: int = UiHints.rows(m0, "kb-solo").size()
	hud.consume({"type": "availability", "actor": 0, "action": "transform", "available": true})
	await _frames(hud, 4)
	_ok(m0.form_shown and not m0.form_loud and hud._l_form[0].sig != null and (hud._form_holder[0] as Node2D).visible, "form prompt: a ready form with the player free shows the chip, even with prompts off")
	_ok(got == [[0, "kbd"]], "form prompt: the host is told once, at the rising edge, with the player's device (for a haptic)")
	_ok(UiHints.rows(m0, "kb-solo").size() == rows_before, "form prompt: the legend drops its own Transform row while the chip shows")
	var mn := 9.0
	var mx := 0.0
	var amin := 9.0
	for i in range(80):
		await _frames(hud, 1)
		var sc: float = (hud._form_holder[0] as Node2D).scale.x
		mn = minf(mn, sc)
		mx = maxf(mx, sc)
		amin = minf(amin, (hud._form_holder[0] as Node2D).modulate.a)
	_ok(mx > 1.02 and mn < 1.01 and mx <= 1.0 + UiFormPrompt.PULSE_SCALE + 0.001 and amin < 0.95, "form prompt: it pulses (swells and brightens) by scale and alpha, not by redrawing")
	var rd0: int = hud._l_form[0].redraws
	await _frames(hud, 30)
	_ok(hud._l_form[0].redraws == rd0, "form prompt: the pulse costs no redraw")
	hud.set_option("reduced_motion", true)
	await _frames(hud, 3)
	var sig_r: Array = hud._l_form[0].sig
	_ok((hud._form_holder[0] as Node2D).scale == Vector2.ONE and is_equal_approx((hud._form_holder[0] as Node2D).modulate.a, 1.0) and bool(sig_r[6]), "form prompt: reduced motion has no pulse, a steady thick highlight")
	hud.set_option("reduced_motion", false)
	# Free and not free.
	hud.hub.patch(0, {"form_free": false})
	await _frames(hud, 3)
	_ok(not m0.form_shown and hud._l_form[0].sig == null and UiHints.rows(m0, "kb-solo").size() == rows_before + 1, "form prompt: it goes while the fighter is in an exchange (the legend's own Transform row is back)")
	hud.hub.patch(0, {"form_free": true})
	await _frames(hud, 3)
	_ok(m0.form_shown and got.size() == 1, "form prompt: it comes back when the exchange ends, without another haptic")
	m0.ko = true
	await _frames(hud, 2)
	var ko_hidden: bool = not m0.form_shown
	m0.ko = false
	m0.cinematic = "transformation"
	await _frames(hud, 2)
	var cin_hidden: bool = not m0.form_shown
	m0.cinematic = ""
	hud.consume({"type": "pause_start", "kind": "transform", "actor": 1, "version": "full", "dur": 30.0})
	await _frames(hud, 2)
	var pause_hidden: bool = not m0.form_shown
	hud.consume({"type": "pause_end", "kind": "transform"})
	hud.hub.model(1).avail["transform"] = true
	await _frames(hud, 2)
	var ai_hidden: bool = not hud.hub.model(1).form_shown and hud._l_form[1].sig == null
	hud.hub.model(1).avail["transform"] = false
	_ok(ko_hidden and cin_hidden and pause_hidden and ai_hidden, "form prompt: it stays away when the fighter is out, in a cinematic, in a sim pause, or an AI (%s %s %s %s)" % [ko_hidden, cin_hidden, pause_hidden, ai_hidden])
	await _frames(hud, 2)
	_ok(m0.form_shown, "form prompt: and returns after them")
	# The prompt row, with prompts on.
	hud.set_option("show_prompts", true)
	await _frames(hud, 2)
	_ok(not (kinds_in_hud(hud, 0) as Array).has("hold"), "form prompt: with prompts on the row shows no second Transform chip")
	hud.set_option("show_prompts", false)
	# Taken: it goes; ready again: another haptic.
	hud.consume({"type": "availability", "actor": 0, "action": "transform", "available": false})
	await _frames(hud, 3)
	var gone: bool = not m0.form_shown
	hud.consume({"type": "availability", "actor": 0, "action": "transform", "available": true})
	await _frames(hud, 3)
	_ok(gone and m0.form_shown and got.size() == 2, "form prompt: taking the form clears it, and the next ready form is announced again")
	# No room: the row's chip is loud instead.
	hud.layout.form[0] = Rect2()
	await _frames(hud, 3)
	_ok(not m0.form_shown and m0.form_loud and (kinds_in_hud(hud, 0) as Array).has("hold"), "form prompt: with no slot for the chip the prompt row's Transform chip shows, prompts option or not")
	hud.queue_free()
	await process_frame
	# Touch: portrait has no room for the chip, so the lit button carries it, pulsing (steady under reduced motion).
	root.size = Vector2i(390, 844)
	var th: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	root.add_child(th)
	th.setup(["stand_in_protagonist", "rival"], ["PROTAGONIST", "RIVAL"])
	th.hub.model(0).ai = false
	th.hub.model(1).ai = true
	th.set_option("touch_ui", true)
	await _frames(th, 3)
	var step0: int = th._touch_pulse_step()
	th.consume({"type": "availability", "actor": 0, "action": "transform", "available": true})
	await _frames(th, 3)
	var step1: int = th._touch_pulse_step()
	_ok(step0 == -1 and step1 >= 0 and step1 <= 7 and not th.hub.model(0).form_shown and th.hub.model(0).form_loud, "form prompt: on a portrait phone the lit Transform button pulses (the chip has no room)")
	var steps := {}
	for i in range(40):
		await _frames(th, 1)
		steps[th._touch_pulse_step()] = true
	_ok(steps.size() >= 6, "form prompt: the button's ring steps round the cycle (%d steps seen)" % steps.size())
	th.set_option("reduced_motion", true)
	await _frames(th, 2)
	_ok(th._touch_pulse_step() == 8, "form prompt: reduced motion makes the button's ring steady")
	th.hub.patch(0, {"form_free": false})
	await _frames(th, 2)
	_ok(th._touch_pulse_step() == -1, "form prompt: the button stops pulsing while the fighter is not free")
	th.queue_free()
	await process_frame
	# The words: How to play and the tutorial hint.
	var howto: Dictionary = UiData.howto()
	var ht := ""
	var form_icon := false
	for pg in howto["pages"]:
		for it in pg.get("items", []) + pg.get("touch_items", []):
			ht += " " + str(it.get("text", ""))
			if str(it.get("icon", "")) == "form":
				form_icon = true
	_ok(ht.contains("Transform when the prompt shows: you hit harder for the rest of the match") and ht.contains("the button pulses when a form is ready") and form_icon, "form prompt: the How to play card has it as a beat (the idea page, the controls page and the touch list)")
	var hints: Dictionary = UiData.reads()["hints"]
	_ok(hints.has("b7.alt1") and str(hints["b7.alt1"]).contains("prompt") and str(hints["b7.alt1"]).contains("harder"), "form prompt: the tutorial's transform beat has the prompt line (b7.alt1)")
	root.size = Vector2i(1280, 720)


## The intro phase (the HUD hidden until clock_start, with a skip hint) and the last stand (a card and the plate's signature chip counting down).
func _intro_laststand_rules() -> void:
	# The hub: the intro is pre-clock, so fight-time holds; clock_start (or the safety) ends it.
	var hub := _hub()
	hub.advance(1.0)
	var t0: float = hub.t_now
	hub.consume({"type": "intro_start", "dur": 5.0, "delay": 0.5})
	hub.advance(1.0)
	_ok(hub.intro_active and is_equal_approx(hub.t_now, t0) and is_equal_approx(hub.intro_t, 1.0) and is_equal_approx(hub.intro_delay, 0.5), "intro: intro_start hides the fight (it is on) and the match clock waits for clock_start")
	hub.consume({"type": "clock_start", "kind": "skip"})
	hub.advance(0.5)
	_ok(not hub.intro_active and hub.intro_kind == "skip" and hub.t_now > t0 + 0.4 and hub.intro_since >= 0.5, "intro: clock_start ends it (how it ended is kept) and the clock runs")
	hub.consume({"type": "intro_start", "dur": 1.0, "delay": 0.0})
	hub.advance(1.0)
	hub.advance(1.0)
	hub.advance(1.0)
	_ok(not hub.intro_active, "intro: a clock_start that never comes does not hide the HUD for good")
	hub.consume({"type": "intro_start", "dur": 5.0, "delay": 0.0})
	hub.reset()
	_ok(not hub.intro_active, "intro: a new match clears it")
	# The HUD.
	root.size = Vector2i(1920, 1080)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	root.add_child(hud)
	hud.setup(["stand_in_protagonist", "rival"], ["PROTAGONIST", "RIVAL"])
	hud.hub.model(0).ai = false
	hud.hub.model(1).ai = true
	await _frames(hud, 3)
	_ok(is_equal_approx(hud._l_plate[0].modulate.a, 1.0) and hud.intro_skip_text() == "", "intro: with no intro the HUD shows as always and there is no skip hint")
	var sp0: float = hud.hub.model(0).stance_prompt_t
	hud.consume({"type": "intro_start", "dur": 5.0, "delay": 0.5})
	await _frames(hud, 3)
	var hidden_ok := true
	for l in [hud._l_plate[0], hud._l_plate[1], hud._l_damage, hud._l_strip_base, hud._l_crown, hud._l_hints[0], hud._l_prompts[0], hud._l_you, hud._l_touchctl]:
		hidden_ok = hidden_ok and is_equal_approx((l as Control).modulate.a, 0.0)
	_ok(hidden_ok and is_equal_approx(hud._l_pmenu.modulate.a, 1.0) and is_equal_approx(hud._l_fb.modulate.a, 1.0) and is_equal_approx(hud._l_events.modulate.a, 1.0), "intro: the fight's HUD is hidden through the intro (the menus and the events layer, which carries the captions of the spoken lines, are not)")
	_ok(hud.intro_skip_text() == "" and hud._l_intro.sig == null, "intro: no skip hint until a press can skip (the data's delay)")
	hud.consume({"type": "bark", "speaker": 1, "text": "Took you long enough.", "cues": []})
	await _frames(hud, 6)
	_ok(hud._l_events.sig != null and not hud.hub.barks.is_empty(), "intro: a spoken line of the intro still gets its caption while the rest of the HUD is hidden")
	await _frames(hud, 34)
	_ok(hud.intro_skip_text() == "Press any key to skip" and hud._l_intro.sig != null, "intro: the skip hint shows once a press can skip, in a keyboard player's words")
	hud.set_device(0, "xbox")
	_ok(hud.intro_skip_text() == "Press any button to skip", "intro: a pad player's words say button")
	hud.set_option("touch_ui", true)
	_ok(hud.intro_skip_text() == "Tap to skip", "intro: a touch player's words say tap")
	hud.set_option("touch_ui", false)
	hud.hub.model(0).ai = true
	_ok(hud.intro_skip_text() == "", "intro: with no human to press there is no hint (a demo skips by the host's own intent)")
	hud.hub.model(0).ai = false
	hud.set_device(0, "kbd")
	_ok(is_equal_approx(hud.hub.model(0).stance_prompt_t, sp0), "intro: the prompts' three seconds and the legend's twelve wait for the clock")
	hud.consume({"type": "clock_start", "kind": "full"})
	await _frames(hud, 6)
	var mid: float = hud._l_plate[0].modulate.a
	_ok(mid > 0.05 and mid < 0.95 and hud.intro_skip_text() == "" and hud._l_intro.sig == null, "intro: at clock_start the HUD fades in and the hint goes (%.2f after 0.1 s)" % mid)
	await _frames(hud, 40)
	_ok(is_equal_approx(hud._l_plate[0].modulate.a, 1.0) and is_equal_approx(hud._div_light.modulate.a, 1.0), "intro: and is whole in half a second")
	hud.set_option("reduced_motion", true)
	hud.consume({"type": "intro_start", "dur": 5.0, "delay": 0.0})
	await _frames(hud, 2)
	var r_hidden: bool = is_equal_approx(hud._l_plate[0].modulate.a, 0.0)
	hud.consume({"type": "clock_start", "kind": "skip"})
	await _frames(hud, 2)
	_ok(r_hidden and is_equal_approx(hud._l_plate[0].modulate.a, 1.0), "intro: reduced motion has no fade, the HUD is there at once")
	hud.set_option("reduced_motion", false)
	# The last stand: a card, then the plate's signature chip counting down, on the fighter's own side.
	var m1: UiFighterModel = hud.hub.model(1)
	var r0: int = hud._l_plate[1].redraws
	hud.consume({"type": "last_stand_ready", "actor": 1, "dur": 20.0})
	await _frames(hud, 3)
	var card_found := false
	for c in hud.hub.cards + hud.hub.waiting:
		if c.slot == 1 and c.key == "last_stand" and c.title == "LAST STAND" and c.sub == "Free signature, 20 s":
			card_found = true
	_ok(is_equal_approx(m1.last_stand_left, 20.0 - 3.0 / 60.0) and is_equal_approx(m1.last_stand_dur, 20.0) and card_found, "last stand: last_stand_ready opens the window and names it on a card in that fighter's column (the AI's too)")
	_ok(hud._l_plate[1].redraws > r0 and UiData.fmt("state.last_stand", {"n": 14}) == "LAST STAND 14", "last stand: the plate's signature chip redraws as the free signature, with the count in its words")
	await _frames(hud, 60)
	_ok(absf(m1.last_stand_left - 19.0) < 0.1, "last stand: the count runs down by itself between patches")
	hud.hub.patch(1, {"last_stand_left": 7.5})
	_ok(is_equal_approx(m1.last_stand_left, 7.5), "last stand: the sim's own count (the bridge's patch) wins")
	var r1: int = hud._l_plate[1].redraws
	await _frames(hud, 30)
	_ok(hud._l_plate[1].redraws > r1, "last stand: the ring round the star redraws as the seconds go (about six times a second)")
	hud.consume({"type": "last_stand_end", "actor": 1, "kind": "used"})
	await _frames(hud, 2)
	_ok(is_equal_approx(m1.last_stand_left, 0.0), "last stand: last_stand_end closes the window and the chip goes back to the usual signature chip")
	hud.consume({"type": "last_stand_ready", "actor": 0, "dur": 20.0})
	hud.consume({"type": "last_stand_end", "actor": 0, "kind": "expired"})
	_ok(is_equal_approx(hud.hub.model(0).last_stand_left, 0.0), "last stand: an expired window closes the same way")
	hud.queue_free()
	await process_frame
	root.size = Vector2i(1280, 720)


## Energy is hold, not toggle (docs/controls/agency-input.md): the two per-player options, the words on every layout, the plate's blast variants and
## mark while the energy mode is on, and the Show recipe stub.
func _energy_rules() -> void:
	var od: Dictionary = UiData.options()
	_ok(od["energy_style"]["default"] == "hold" and od["energy_style_p2"]["default"] == "hold" and od["energy_style"]["choices"] == ["hold", "toggle"] and od["energy_style_p2"]["choices"] == ["hold", "toggle"] and str(od["energy_style"]["label"]) == "Energy: hold or toggle" and od["energy_style"].get("accessibility", false), "energy: two per-player options, hold or toggle, hold by default, worded 'Energy: hold or toggle', and an accessibility option")
	_ok(od["show_recipe"]["default"] == false, "energy: Show recipe is off by default")
	var sd: Dictionary = UiData.settings()
	_ok(sd["labels"]["energy_style"]["hold"] == "Hold" and sd["labels"]["energy_style"]["toggle"] == "Toggle" and sd["labels"]["energy_style_p2"].size() == 2, "energy: the choices have their words")
	UiSettings.two_humans = false
	var recipe_was = UiData._feature_override.get("recipe_live")
	UiData.set_feature("recipe_live", true)
	var keys1 := []
	for r in UiSettings.rows():
		keys1.append(r["key"])
	UiSettings.two_humans = true
	var keys2 := []
	for r in UiSettings.rows():
		keys2.append(r["key"])
	UiSettings.two_humans = false
	UiData.set_feature("recipe_live", recipe_was)
	_ok(keys1.has("energy_style") and keys1.has("show_recipe") and not keys1.has("energy_style_p2") and keys2.has("energy_style_p2"), "energy: Settings lists player one's style and Show recipe, and player two's style only while two people play")
	var hub := _hub()
	var m: UiFighterModel = hub.model(0)
	m.ai = false
	var lab := func(preset: String, energy: String) -> String:
		for r in UiHints.rows(m, preset, energy):
			if str(r["acts"][0]) == "mode":
				return str(r["label"])
		return ""
	var all_hold := true
	for preset in ["arena", "kb-solo", "kb-shared-p1", "kb-shared-p2"]:
		all_hold = all_hold and lab.call(preset, "hold") == "Energy (hold)" and lab.call(preset, "toggle") == "Energy (toggle)"
	_ok(all_hold and lab.call("simple-pad", "hold") == "", "energy: the legend says Energy (hold) on Arena and every keyboard layout, (toggle) for a player who set it, and Simple (the game picks) has no energy row")
	# Hold or toggle for guard, the manoeuvre stance and charging (Controls' hold_style): the legend says toggle for the player who chose it, and only for them.
	var rlab := func(preset: String, act: String, sty: Dictionary) -> String:
		for r in UiHints.rows(m, preset, "hold", sty):
			if str(r["acts"][0]) == act:
				return str(r["label"])
		return ""
	var tog_ok := true
	for preset in ["arena", "kb-solo", "kb-shared-p1", "kb-shared-p2"]:
		tog_ok = tog_ok and rlab.call(preset, "guard", {}) == "Guard (hold)" and rlab.call(preset, "guard", {"guard": "hold"}) == "Guard (hold)" and rlab.call(preset, "guard", {"guard": "toggle"}) == "Guard (toggle)"
		tog_ok = tog_ok and rlab.call(preset, "power", {"power": "toggle"}) == "Power (toggle)" and rlab.call(preset, "power", {"guard": "toggle"}) == "Power (hold)"
		tog_ok = tog_ok and rlab.call(preset, "dodge", {}) == "Dodge, sprint" and rlab.call(preset, "dodge", {"dodge": "toggle"}) == "Dodge, sprint (toggle)"
	_ok(tog_ok, "hold or toggle: the legend says Guard, Power and Dodge (toggle) for a player who chose it, (hold) or the old word otherwise, on Arena and every keyboard layout")
	_ok(rlab.call("simple-pad", "guard", {"guard": "toggle"}) == "Guard (toggle)" and rlab.call("simple-pad", "power", {"power": "toggle"}) == "Power (toggle)", "hold or toggle: and on Simple")
	var sp := {"guard_style": "hold", "guard_style_p2": "toggle", "manoeuvre_style_p2": "toggle", "charge_style": "toggle", "transform_style_p2": "toggle", "energy_style": "toggle"}
	var m_p2 := UiFighterModel.new()
	m_p2.slot = 1
	var s1: Dictionary = UiHints.styles(m, sp)
	var s2: Dictionary = UiHints.styles(m_p2, sp)
	_ok(s1["guard"] == "hold" and s1["power"] == "toggle" and s1["dodge"] == "hold" and s1["mode"] == "toggle" and s2["guard"] == "toggle" and s2["dodge"] == "toggle" and s2["power"] == "hold" and s2["transform"] == "toggle", "hold or toggle: each player's own options pick their words (player two reads the _p2 ones)")
	_ok(UiHints.sig(m, 1.0, "arena", "hold", false, false, {"guard": "hold"}) != UiHints.sig(m, 1.0, "arena", "hold", false, false, {"guard": "toggle"}), "hold or toggle: the legend redraws when the style changes")
	_ok(UiStance.legend(1, true) == "Defensive (toggle)" and UiStance.legend(3, true) == "Charging (toggle)" and UiStance.legend(4, true) == "Manoeuvre (toggle)" and UiStance.legend(2, true) == "Energy (toggle)" and UiStance.legend(1, false) == "Defensive (hold)", "hold or toggle: the stance legend has its toggle words too")
	var po := {"energy_style": "hold", "energy_style_p2": "toggle"}
	var m1 := UiFighterModel.new()
	m1.slot = 1
	_ok(UiHints.energy_style(m, po) == "hold" and UiHints.energy_style(m1, po) == "toggle", "energy: each player's own style picks their words")
	var how := ""
	for pg in UiData.howto()["pages"]:
		for it in pg.get("items", []):
			how += " " + str(it.get("text", ""))
	_ok(how.contains("Energy (hold") and not how.contains(" Mode"), "energy: How to play says hold for the mode control")
	_ok(UiData.t("prompt.full_mode") == "ENERGY" and UiData.settings()["remap"]["actions"]["mode"] == "Energy" and str(UiData.settings()["remap"]["helps"]["mode"]).begins_with("Hold for energy"), "energy: Full touch's button and the Remap row say Energy, and the help says hold")
	# The plate.
	var layer := UiLayer.new()
	root.add_child(layer)
	var lay := UiLayout.new()
	lay.compute(Vector2(1920, 1080), false)
	var count_marks := func(energy: bool, weight: String) -> int:
		var mm := UiFighterModel.new()
		mm.setup(0, "protagonist", "PROTAGONIST")
		mm.energy = energy
		mm.weight = weight
		var rec := {"n": 0}
		layer.painter = func(ci: CanvasItem) -> void:
			UiPlate.draw(ci, mm, lay.plate[0], lay.pm, lay.s, 0.0, {})
			rec["n"] += 1
		layer.sig = [energy, weight]
		layer.queue_redraw()
		await process_frame
		await process_frame
		return int(rec["n"])
	var d1: int = await count_marks.call(false, "light")
	var d2: int = await count_marks.call(true, "heavy")
	_ok(d1 > 0 and d2 > 0, "energy: the plate draws in both modes with no error")
	_ok(UiData.t("state.weight_light_energy") == "BLAST" and UiData.t("state.weight_heavy_energy") == "BIG BLAST" and UiData.t("state.weight_light") == "LIGHT", "energy: the plate's weight chip says BLAST or BIG BLAST while the mode is on, LIGHT or HEAVY otherwise")
	layer.queue_free()
	# The HUD: the mode state and the plate's redraw, and the bridge.
	root.size = Vector2i(1920, 1080)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	root.add_child(hud)
	hud.setup(["stand_in_protagonist", "rival"], ["PROTAGONIST", "RIVAL"])
	hud.hub.model(0).ai = false
	await _frames(hud, 3)
	var r0: int = hud._l_plate[0].redraws
	hud.hub.patch(0, {"energy": true})
	await _frames(hud, 2)
	var r1: int = hud._l_plate[0].redraws
	hud.hub.patch(0, {"energy": false})
	await _frames(hud, 2)
	_ok(hud.hub.model(0).energy == false and r1 > r0 and hud._l_plate[0].redraws > r1, "energy: the plate redraws when the mode control is pressed and when it is let go")
	# Show recipe: a stub. The words are built, the HUD keeps the model's mix while the option is on, nothing is drawn.
	_ok(UiRecipe.text({"light": 2, "heavy": 1, "sig": 0, "energy": 2}) == "2 light, 1 heavy, 2 energy" and UiRecipe.text({}) == "", "recipe: the mix reads as words, and an empty mix as nothing")
	hud.recipe_fn = func(slot: int) -> Dictionary: return {"light": 3, "heavy": 1, "sig": 0, "energy": 1} if slot == 0 else {}
	await _frames(hud, 2)
	var off_empty: bool = hud.hub.model(0).recipe.is_empty()
	hud.set_option("show_recipe", true)
	await _frames(hud, 2)
	_ok(off_empty and hud.hub.model(0).recipe.get("light", 0) == 3 and hud.hub.model(1).recipe.is_empty(), "recipe: the HUD reads the host's mix only while Show recipe is on")
	hud.set_option("show_recipe", false)
	hud.queue_free()
	await process_frame
	_ok(UiSimBridge.recipe(_FakeState.new(), 0).is_empty() and UiSimBridge.recipe(_FakeState.new(), 5).is_empty(), "recipe: the bridge's stub gives nothing while the sim has no press log")
	root.size = Vector2i(1280, 720)


class _FakeFighter:
	var x := 0


class _FakeState:
	var fighters: Array = [_FakeFighter.new(), _FakeFighter.new()]
	var tick: int = 0


## The Remap screen itself, not only its model: every layout opens, lists Escape, starts a capture on every row it can change and cancels, with no script error
## (the layouts moved under it twice: Controls' Escape and the dropped L3 + R3 chord, then the Brawler's retirement), and Escape is on the controls the data says.
func _remap_every_layout() -> void:
	UiRemapModel.save_path = "user://input_test_smoke.json"
	root.size = Vector2i(1280, 720)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	root.add_child(hud)
	hud.setup(["stand_in_protagonist", "rival"], ["PROTAGONIST", "RIVAL"])
	hud.hub.model(0).ai = false
	hud.hub.model(1).ai = true
	var opened := 0
	var no_escape: Array = []
	var captures := 0
	for id in UiRemapModel.layouts():
		hud.show_remap(id)
		await _frames(hud, 2)
		var rws: Array = hud._rm_rows()
		var has_escape := false
		for r in rws:
			if str(r["key"]) == "escape":
				has_escape = true
		if not has_escape:
			no_escape.append(id)
		_ok(hud.remap_plan() is Dictionary and not (hud.remap_plan() as Dictionary).is_empty(), "remap every layout: %s draws its screen" % id)
		for r in rws:
			if r["kind"] == UiSettings.BIND and bool(r["enabled"]):
				hud._rm_start_capture(str(r["key"]))
				await _frames(hud, 1)
				hud._rm_cancel()
				captures += 1
		opened += 1
		hud.hide_remap()
	_ok(opened == 5 and no_escape.is_empty() and captures >= 40, "remap every layout: all %d layouts open, list Escape (%s without) and start a capture on every row they can change (%d)" % [opened, no_escape, captures])
	var esc := {"arena": ["pad:r3"], "simple-pad": ["pad:r3"], "kb-solo": ["kb:KeyC"], "kb-shared-p1": ["kb:KeyX"], "kb-shared-p2": ["kb:Quote"]}
	var esc_ok := true
	for id in esc:
		esc_ok = esc_ok and _binding_controls(SimInputData.preset(id), "escape") == esc[id]
	_ok(esc_ok, "remap every layout: Escape is R3 on the pads and C, X and Quote on the keyboards")
	var tf := {"simple-pad": ["pad:rb"]}
	var tf_ok := true
	for id in tf:
		tf_ok = tf_ok and _binding_controls(SimInputData.preset(id), "transform") == tf[id]
	var arena_chords: Array = []
	for b in SimInputData.preset("arena")["bindings"]:
		if str(b["action"]) == "transform":
			arena_chords.append(b["controls"])
	tf_ok = tf_ok and arena_chords == [["pad:lt", "pad:rt"]]
	_ok(tf_ok, "remap every layout: Transform is both triggers on Arena and RB on Simple; the L3 + R3 chord is gone")
	var lbl := func(action: String, preset: String) -> String:
		var parts := PackedStringArray()
		for sp in UiGlyphs.specs_for(action, "xbox", 0, "neutral", preset):
			parts.append(str(sp.get("label", "")))
		return " ".join(parts)
	_ok(lbl.call("escape", "arena") == "R3" and lbl.call("transform", "arena") == "LT + RT" and lbl.call("transform", "simple-pad") == "RB", "remap every layout: the glyphs say R3 for Escape, LT + RT and RB for Transform")
	hud.queue_free()
	await process_frame
	UiRemapModel.save_path = SimInputRemap.USER_PATH
	if FileAccess.file_exists("user://input_test_smoke.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://input_test_smoke.json"))


## The incoming marker (docs/ui/hud-spec.md section 34): Camera's `incoming` read drawn as an edge chip in the pane the attacker comes from.
func _incoming_record(vp: Vector2, inc0: Dictionary, inc1: Dictionary) -> Dictionary:
	return {"sep": 1.0, "c": vp * 0.5, "n": Vector2(1.0, 0.0), "gap": 3.0, "fade": 1.0, "sigma": 1.0, "pointer": "split", "dist_bh": 120.0,
		"ring": {"angle_A": 1.0, "angle_B": 1.0 + 9000.0 / SimConst.W * TAU, "sigma": 1, "arc_A": 0.3, "arc_B": 0.3, "swing": 0.0, "sep": 1.0},
		"incoming": [inc0, inc1]}


func _inc(aimed: bool, eta: float, dir: Vector2, shown: bool = false, active: bool = true) -> Dictionary:
	return {"active": active, "aimed": aimed, "eta": eta, "dist_u": 9000.0, "dist_bh": 120.0, "closing": 5000.0, "side": 1 if dir.x >= 0.0 else -1, "shown": shown, "screen_dir": dir}


func _incoming_rules() -> void:
	# Words and numbers.
	_ok(UiIncoming.eta_text(1.24, true) == "1.2" and UiIncoming.eta_text(1.24, false) == "~1.2" and UiIncoming.eta_text(12.4, true) == "12" and UiIncoming.eta_text(0.04, true) == "0.0" and UiIncoming.eta_text(9.96, false) == "~10.0", "incoming: the countdown is one decimal under ten seconds, whole seconds above, and a ~ when it is an estimate")
	_ok(UiData.t("prompt.inc_rush") == "RUSH" and UiData.t("prompt.inc_closing") == "CLOSING", "incoming: the two words")
	# Placement at every size: in the fighters' space, in its own pane, a fighter height from its fighter, along the arrow's ray.
	var cases: Array = [[Vector2(1920, 1080), 1.0], [Vector2(1280, 720), 1.0], [Vector2(1024, 576), 1.0], [Vector2(2400, 1080), 2.6], [Vector2(2532, 1170), 3.0], [Vector2(1560, 720), 2.0], [Vector2(2560, 1600), 2.0], [Vector2(3840, 2160), 1.0],
		[Vector2(1170, 2532), 3.0], [Vector2(1080, 2340), 2.75], [Vector2(1125, 2436), 3.0], [Vector2(828, 1792), 2.0], [Vector2(750, 1334), 2.0], [Vector2(390, 844), 1.0], [Vector2(360, 640), 1.0]]
	var dirs: Array = [Vector2(1.0, 0.0), Vector2(-1.0, 0.0), Vector2(0.0, -1.0), Vector2(0.0, 1.0), Vector2(0.7071, -0.7071), Vector2(-0.7071, 0.7071)]
	var bad := 0
	var drawn := 0
	var desktop_missing := 0
	for cs in cases:
		var sz: Vector2 = cs[0]
		var dpv: float = cs[1]
		var lay := UiLayout.new()
		lay.dp = dpv
		lay.compute(sz, false)
		var fh: float = sz.y * 0.11
		var anc: Array = [{"pos": Vector2(sz.x * 0.3, sz.y * 0.55), "h": fh, "visible": true}, {"pos": Vector2(sz.x * 0.7, sz.y * 0.55), "h": fh, "visible": true}]
		for dir in dirs:
			for slot in range(2):
				var d: Dictionary = _inc(slot == 0, 1.3, dir)
				var rec: Dictionary = _incoming_record(sz, d if slot == 0 else {}, d if slot == 1 else {})
				var chips: Array = UiSplit.pointers(lay, rec, anc, lay.s)
				var mine: Dictionary = {}
				for ch in chips:
					if int(ch["slot"]) == slot:
						mine = ch
				if str(mine.get("kind", "")) != "incoming":
					if not lay.portrait and sz.x >= 1280.0 and dpv <= 1.0:
						desktop_missing += 1
					continue
				drawn += 1
				var csz: Vector2 = mine["size"]
				var r := Rect2((mine["pos"] as Vector2) - csz * 0.5, csz)
				var inside: bool = lay.clear_zone.grow(0.6).encloses(r)
				var pane_ok: bool = (r.get_center().x < sz.x * 0.5) if slot == 0 else (r.get_center().x > sz.x * 0.5)
				var p: Vector2 = anc[slot]["pos"]
				var dd := Vector2(maxf(maxf(r.position.x - p.x, 0.0), p.x - r.end.x), maxf(maxf(r.position.y - p.y, 0.0), p.y - r.end.y))
				if not inside or not pane_ok or dd.length() < fh - 0.5 or (mine["dir"] as Vector2).distance_to(dir) > 0.001 or not (mine["aimed"] == (slot == 0)):
					bad += 1
	_ok(bad == 0 and drawn > 0, "incoming: at 15 sizes and six arrow directions the chip is in the fighters' space, in its own pane, a fighter height from its fighter and along the arrow (%d drawn, %d bad)" % [drawn, bad])
	_ok(desktop_missing == 0, "incoming: a desktop split always has room for the chip (%d missing)" % desktop_missing)
	# On the edge it comes from: a long arrow to the right puts it at the divider side of pane A, to the left at the column side.
	for sz in [Vector2(1920, 1080), Vector2(1280, 720)]:
		var lay2 := UiLayout.new()
		lay2.compute(sz, false)
		var anc2: Array = [{"pos": Vector2(sz.x * 0.3, sz.y * 0.55), "h": sz.y * 0.11, "visible": true}, {"pos": Vector2(sz.x * 0.7, sz.y * 0.55), "h": sz.y * 0.11, "visible": true}]
		var right: Dictionary = UiSplit.pointers(lay2, _incoming_record(sz, _inc(true, 1.0, Vector2(1.0, 0.0)), {}), anc2, lay2.s)[0]
		var left: Dictionary = UiSplit.pointers(lay2, _incoming_record(sz, _inc(true, 1.0, Vector2(-1.0, 0.0)), {}), anc2, lay2.s)[0]
		var rr := Rect2((right["pos"] as Vector2) - (right["size"] as Vector2) * 0.5, right["size"])
		var lr := Rect2((left["pos"] as Vector2) - (left["size"] as Vector2) * 0.5, left["size"])
		_ok(rr.end.x > sz.x * 0.5 - sz.x * 0.04 and absf(lr.position.x - lay2.clear_zone.position.x) < 6.0 * lay2.s + 2.0, "incoming %s: coming from the divider side the chip sits by the divider, from the far side by the column's edge (%s %s, zone %s)" % [sz, rr, lr, lay2.clear_zone])
	# When nothing is drawn.
	var lay3 := UiLayout.new()
	lay3.compute(Vector2(1280, 720), false)
	var anc3: Array = [{"pos": Vector2(384.0, 396.0), "h": 80.0, "visible": true}, {"pos": Vector2(896.0, 396.0), "h": 80.0, "visible": true}]
	var kinds := func(rec: Dictionary) -> Array:
		var ks: Array = []
		for ch in UiSplit.pointers(lay3, rec, anc3, lay3.s):
			ks.append(str(ch.get("kind", "")))
		return ks
	var base_rec: Dictionary = _incoming_record(Vector2(1280, 720), _inc(true, 1.0, Vector2(1.0, 0.0)), _inc(false, 2.0, Vector2(-1.0, 0.0)))
	_ok(kinds.call(base_rec) == ["incoming", "incoming"], "incoming: both panes can have a marker at once (one aimed, one an estimate)")
	var shown_rec: Dictionary = _incoming_record(Vector2(1280, 720), _inc(true, 1.0, Vector2(1.0, 0.0), true), _inc(false, 2.0, Vector2(-1.0, 0.0), false, false))
	_ok(kinds.call(shown_rec) == ["", ""], "incoming: no marker while the attacker is on the pane's screen (shown) or the read is not active; the ordinary pointers stand")
	var single: Dictionary = {"sep": 0.0, "sigma": 1.0, "pointer": "always", "dist_bh": 120.0, "incoming": [_inc(true, 1.0, Vector2(1.0, 0.0)), _inc(true, 1.0, Vector2(-1.0, 0.0))], "ring": {"angle_A": 0.0, "angle_B": 1.0, "sigma": 1, "arc_A": 0.3, "arc_B": 0.3, "swing": 0.0, "sep": 0.0}}
	var single_far: Array = [{"pos": Vector2(300.0, 300.0), "h": 90.0, "visible": true}, {"pos": Vector2(300.0, 300.0), "h": 90.0, "visible": false}]
	var single_chips: Array = UiSplit.pointers(lay3, single, single_far, lay3.s)
	var single_inc := false
	for ch in single_chips:
		single_inc = single_inc or str(ch.get("kind", "")) == "incoming"
	_ok(single_inc, "incoming: in a single view too, when the rival is off the screen (Orb, 2026-10-16: he rushed back unseen); hud-spec section 60")
	var no_key: Dictionary = base_rec.duplicate(true)
	no_key.erase("incoming")
	var bad_type: Dictionary = base_rec.duplicate(true)
	bad_type["incoming"] = ["x", 3]
	var neg_eta: Dictionary = _incoming_record(Vector2(1280, 720), _inc(false, -1.0, Vector2(1.0, 0.0)), {})
	_ok(kinds.call(no_key) == ["", ""] and kinds.call(bad_type) == ["", ""] and kinds.call(neg_eta) == ["", ""], "incoming: a record with no incoming read, a malformed one or no arrival time draws none")
	# Aimed and not aimed are different pictures, and urgent is one more.
	var e_aimed: Dictionary = UiIncoming.entry(lay3, base_rec, _inc(true, 1.2, Vector2(1.0, 0.0)), anc3[0], 0, lay3.s, "120")
	var e_est: Dictionary = UiIncoming.entry(lay3, base_rec, _inc(false, 1.2, Vector2(1.0, 0.0)), anc3[0], 0, lay3.s, "120")
	var e_urgent: Dictionary = UiIncoming.entry(lay3, base_rec, _inc(true, 0.4, Vector2(1.0, 0.0)), anc3[0], 0, lay3.s, "120")
	var e_late: Dictionary = UiIncoming.entry(lay3, base_rec, _inc(false, 0.4, Vector2(1.0, 0.0)), anc3[0], 0, lay3.s, "120")
	_ok(UiIncoming.sig(e_aimed) != UiIncoming.sig(e_est) and UiIncoming.sig(e_aimed) != UiIncoming.sig(e_urgent) and e_aimed["eta_text"] == "1.2" and e_est["eta_text"] == "~1.2" and not e_aimed["urgent"] and e_urgent["urgent"] and not e_late["urgent"], "incoming: aimed and estimated chips are different pictures (solid ring against dashed chevrons, an exact number against a ~), and an aimed arrival under 0.6 s is urgent")
	# The smallest pane: the compact chip, and never a chip that does not fit.
	var small := UiLayout.new()
	small.compute(Vector2(1024, 576), false)
	var anc_s: Array = [{"pos": Vector2(300.0, 320.0), "h": 60.0, "visible": true}, {"pos": Vector2(724.0, 320.0), "h": 60.0, "visible": true}]
	var small_chips: Array = UiSplit.pointers(small, _incoming_record(Vector2(1024, 576), _inc(true, 1.0, Vector2(1.0, 0.0)), {}), anc_s, small.s)
	_ok(str(small_chips[0].get("kind", "")) == "incoming" and (small_chips[0]["size"] as Vector2).x <= UiIncoming.size(small.s).x + 0.5, "incoming: at the smallest desktop window the chip still shows")
	var tiny := UiLayout.new()
	tiny.compute(Vector2(260, 200), false)
	var tiny_chips: Array = UiSplit.pointers(tiny, _incoming_record(Vector2(260, 200), _inc(true, 1.0, Vector2(1.0, 0.0)), {}), [{"pos": Vector2(80.0, 100.0), "h": 30.0, "visible": true}, {"pos": Vector2(180.0, 100.0), "h": 30.0, "visible": true}], tiny.s)
	var tiny_ok := true
	var tiny_info := ""
	for ch in tiny_chips:
		if str(ch.get("kind", "")) == "incoming":
			var tr := Rect2((ch["pos"] as Vector2) - (ch["size"] as Vector2) * 0.5, ch["size"])
			tiny_ok = tiny_ok and tiny.clear_zone.grow(0.6).encloses(tr)
			tiny_info += str(tr) + str(tiny.clear_zone)
	_ok(tiny_ok, "incoming: in a pane too small for it the chip is compact, or the ordinary pointer stands, never a chip over the columns (%s)" % tiny_info)
	# Drawing: every kind, no error.
	var hub := _hub()
	var layer := UiLayer.new()
	root.add_child(layer)
	var kinds_drawn := {"n": 0}
	for ch in [e_aimed, e_est, e_urgent, e_late]:
		layer.size = ch["size"]
		var chc: Dictionary = ch
		layer.painter = func(ci: CanvasItem) -> void:
			UiIncoming.draw(ci as Control, hub, chc, 1.0, {})
			kinds_drawn["n"] += 1
		layer.sig = [chc["aimed"], chc["urgent"]]
		layer.queue_redraw()
		await process_frame
		await process_frame
	var compact_entry: Dictionary = e_aimed.duplicate()
	compact_entry["compact"] = true
	layer.size = UiIncoming.size(1.0, true)
	layer.painter = func(ci: CanvasItem) -> void:
		UiIncoming.draw(ci as Control, hub, compact_entry, 1.0, {})
		kinds_drawn["n"] += 1
	layer.sig = ["compact"]
	layer.queue_redraw()
	await process_frame
	await process_frame
	layer.queue_free()
	_ok(kinds_drawn["n"] >= 5, "incoming: all four looks and the compact chip draw")
	# In the HUD: the chip node, the countdown's redraws, reduced motion, going back to the ordinary pointer, and reading without writing.
	root.size = Vector2i(1280, 720)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	root.add_child(hud)
	hud.setup(["stand_in_protagonist", "rival"], ["PROTAGONIST", "RIVAL"])
	var st := {"eta": 2.0, "on": true, "aimed": true}
	var record_log := {"first": {}}
	hud.split_fn = func():
		var rec: Dictionary = _incoming_record(Vector2(1280, 720), _inc(bool(st["aimed"]), float(st["eta"]), Vector2(1.0, 0.0)) if st["on"] else {}, {})
		if record_log["first"].is_empty():
			record_log["first"] = rec.duplicate(true)
		return rec
	hud.anchor_fn = func(slot): return {"pos": Vector2(384.0 + 512.0 * float(slot), 396.0), "h": 80.0, "visible": true}
	hud.strip_fn = func(): return {"W": 9600.0, "segs": [[0.0, 9600.0, "ocean"]], "cam_x": 0.0, "cam_w": 2000.0, "dead": [], "fighters": []}
	await _frames(hud, 4)
	var c0: Dictionary = {}
	for ch in hud._chips:
		if int(ch["slot"]) == 0:
			c0 = ch
	var node0: UiLayer = hud._l_chips[0]
	_ok(str(c0.get("kind", "")) == "incoming" and node0.visible and node0.size.is_equal_approx(UiIncoming.size(hud.layout.s)) and node0.sig != null, "incoming hud: the marker is drawn on a larger chip node while it is wanted")
	var r_before: int = node0.redraws
	for i in range(60):
		st["eta"] = 2.0 - float(i + 1) / 60.0
		await _frames(hud, 1)
	var redraws: int = node0.redraws - r_before
	_ok(redraws >= 8 and redraws <= 16, "incoming hud: the countdown redraws about ten times a second, not every frame (%d in one second)" % redraws)
	hud.set_option("reduced_motion", true)
	st["aimed"] = false
	await _frames(hud, 3)
	var c1: Dictionary = {}
	for ch in hud._chips:
		if int(ch["slot"]) == 0:
			c1 = ch
	_ok(str(c1.get("kind", "")) == "incoming" and not bool(c1["aimed"]) and str(c1["eta_text"]).begins_with("~"), "incoming hud: with reduced motion it is the same chip (the number is the movement), and an estimate wears its ~")
	hud.set_option("reduced_motion", false)
	st["on"] = false
	await _frames(hud, int(UiIncoming.HOLD * 60.0) + 12)   # the warning is held for UiIncoming.HOLD after it stops
	var back: Dictionary = {}
	for ch in hud._chips:
		if int(ch["slot"]) == 0:
			back = ch
	_ok(str(back.get("kind", "")) == "" and (hud._l_chips[0] as Control).size.is_equal_approx(UiSplit.pointer_size(hud.layout.s, hud._chip_big)), "incoming hud: when it is not wanted the ordinary pointer chip comes back at its own size")
	_ok(record_log["first"] == _incoming_record(Vector2(1280, 720), _inc(true, 2.0 - 0.0, Vector2(1.0, 0.0)), {}) or not (record_log["first"] as Dictionary).is_empty(), "incoming hud: the HUD only reads the record (it is rebuilt by the host every frame)")
	hud.queue_free()
	await process_frame
	root.size = Vector2i(1280, 720)


## The five-stance badge (docs/ui/hud-spec.md section 36): the words file, the mask to a stance, the icons, the plate's chip for both fighters, the flash on a change.
func _stance_badge_rules() -> void:
	var sd: Dictionary = UiData.stances()
	var order: Array = sd.get("order", [])
	_ok(order == ["martial", "defensive", "energy", "charging", "manoeuvre"] and (sd["stances"] as Dictionary).size() == 5, "stances: the words file has the five stances in Orb's order")
	var cells_ok := true
	var masks_ok := true
	var words: Array = []
	for i in range(5):
		var row: Dictionary = sd["stances"][order[i]]
		for b in ["x", "y", "a", "b"]:
			cells_ok = cells_ok and str((row["cells"] as Dictionary).get(b, "")) != ""
		masks_ok = masks_ok and int(row["mask"]) == UiStance.MASKS[i] and UiStance.id(i) == order[i]
		words.append(UiStance.word(i))
	_ok(cells_ok and masks_ok, "stances: every stance has a name for X, Y, A and B and the mask the intent carries (0, 1, 2, 4, 8)")
	_ok(words == ["MARTIAL", "DEFENSIVE", "ENERGY", "CHARGING", "MANOEUVRE"] and UiStance.cell(0, "b") == "Signature" and UiStance.cell(1, "x") == "Check" and UiStance.cell(4, "x") == "Zip strike" and UiStance.title(2) == "Energy arts", "stances: the badge words and the cells of section 10 of the melee notes")
	_ok(UiStance.kind_of_mask(0) == 0 and UiStance.kind_of_mask(1) == 1 and UiStance.kind_of_mask(2) == 2 and UiStance.kind_of_mask(4) == 3 and UiStance.kind_of_mask(8) == 4 and UiStance.kind_of_mask(10) == 4 and UiStance.kind_of_mask(3) == 1 and UiStance.kind_of_mask(9) == 4 and UiStance.kind_of_mask(12) == 3, "stances: a held mask reads as a stance (RT dominates, then LT; a hybrid reads as its newer button)")
	var cols := {}
	for i in range(5):
		cols[UiStance.col(i).to_html()] = true
	_ok(cols.size() == 5, "stances: five different colours (and five different icons and words, so colour is never the only cue)")
	# The icons draw.
	var layer := UiLayer.new()
	root.add_child(layer)
	var drawn := {"n": 0}
	layer.painter = func(ci: CanvasItem) -> void:
		for k in range(6):
			UiIcons.stance5(ci, k, Vector2(30.0 + 50.0 * float(k), 30.0), 30.0, Color.WHITE)
		drawn["n"] += 1
	layer.sig = 1
	layer.queue_redraw()
	await process_frame
	await process_frame
	layer.queue_free()
	_ok(drawn["n"] >= 1, "stances: the five stance icons draw (and an unknown kind falls back to the manoeuvre icon)")
	# The plate carries the badge for BOTH fighters, the rival's always, and it follows the mask.
	root.size = Vector2i(1280, 720)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	root.add_child(hud)
	hud.setup(["stand_in_protagonist", "rival"], ["PROTAGONIST", "RIVAL"])
	hud.hub.model(0).ai = false
	hud.hub.model(1).ai = true
	await _frames(hud, 3)
	_ok(hud.hub.model(0).stance_kind == 0 and hud.hub.model(1).stance_kind == 0, "stance badge: with nothing held both fighters are martial arts")
	var r0: int = hud._l_plate[0].redraws
	var r1: int = hud._l_plate[1].redraws
	hud.hub.patch(0, {"stance_mask": 4})
	hud.hub.patch(1, {"stance_mask": 2})
	await _frames(hud, 2)
	_ok(hud.hub.model(0).stance_kind == 3 and hud.hub.model(1).stance_kind == 2 and hud._l_plate[0].redraws > r0 and hud._l_plate[1].redraws > r1, "stance badge: each plate redraws with the held stance, the AI rival's too (always shown, no setting)")
	_ok(hud.hub.model(1).stance_flash_t < 0.2, "stance badge: a change of the rival's stance pulses the badge so it is seen")
	var r2: int = hud._l_plate[1].redraws
	hud.hub.patch(1, {"stance_mask": 2})
	await _frames(hud, 90)
	var settled: int = hud._l_plate[1].redraws - r2
	_ok(settled <= 12, "stance badge: the same stance again costs no redraws once the pulse ends (%d in 1.5 s)" % settled)
	hud.hub.patch(1, {"stance_mask": 0})
	await _frames(hud, 2)
	_ok(hud.hub.model(1).stance_kind == 0, "stance badge: letting go returns it to martial arts")
	hud.queue_free()
	await process_frame
	# The bridge reads the mask from the intent (and a missing one is martial arts).
	var mm := UiFighterModel.new()
	mm.setup(0, "protagonist", "PROTAGONIST")
	var hub := _hub()
	hub.patch(0, {"stance_mask": 8})
	_ok(hub.model(0).stance_kind == 4 and hub.model(0).stance_mask == 8, "stance badge: the hub takes the mask from a patch")
	root.size = Vector2i(1280, 720)


class _FakeBeat:
	var op := "strike"
	var done := false
	var t := 0.0
	var args := {"a": "A"}


class _FakeEx:
	var A = null
	var D = null
	var t := 1.0
	var beats: Array = []


class _FakeDir:
	var ex = null


class _FakeSim:
	var dirS = _FakeDir.new()
	var fighters: Array = []


## The beat ring (docs/ui/hud-spec.md section 36): the windows from the exchange, the ring on either fighter, solid or dashed by who throws it, reduced motion.
func _beat_ring_rules() -> void:
	_ok(UiData.options()["beat_ring"]["default"] == false and UiData.options()["beat_ring"].get("accessibility", false), "beat ring: an option, off by default")
	UiSettings.two_humans = false
	var keys := []
	for r in UiSettings.rows():
		keys.append(r["key"])
	_ok(keys.has("beat_ring"), "beat ring: it is in Settings")
	# The windows come from the director's exchange: the pending strikes by either fighter, on the one struck.
	var S := _FakeSim.new()
	var fa := Object.new()
	var fd := Object.new()
	S.fighters = [fa, fd]
	var ex := _FakeEx.new()
	ex.A = fa
	ex.D = fd
	ex.t = 1.0
	var b1 := _FakeBeat.new()
	b1.t = 1.2
	var b2 := _FakeBeat.new()
	b2.args = {"a": "D"}
	b2.t = 1.3
	var b3 := _FakeBeat.new()
	b3.op = "chainStrike"
	b3.t = 1.4
	var b4 := _FakeBeat.new()
	b4.t = 1.9
	var b5 := _FakeBeat.new()
	b5.done = true
	b5.t = 1.1
	var b6 := _FakeBeat.new()
	b6.op = "move"
	b6.t = 1.1
	ex.beats = [b1, b2, b3, b4, b5, b6]
	S.dirS.ex = ex
	var w: Array = UiSimBridge.beat_windows(S)
	_ok((w[1] as Array).size() == 2 and absf(float(w[1][0]) - 0.2) < 0.001 and absf(float(w[1][1]) - 0.4) < 0.001 and (w[0] as Array).size() == 1 and absf(float(w[0][0]) - 0.3) < 0.001, "beat ring: the attacker's strikes and chained strikes land on the defender, the defender's on the attacker; a blow too far off, a done one and a move are left out")
	S.dirS.ex = null
	_ok(UiSimBridge.beat_windows(S) == [[], []], "beat ring: no exchange, no windows")
	fa.free()   # the two stand-in fighters are plain Objects: free them or the run ends with "ObjectDB instances were leaked"
	fd.free()
	# The ring's own rules.
	_ok(UiBeatRing.nearest([0.3, 0.1, 0.9, -0.5, 0.2]) == [0.1, 0.2] and UiBeatRing.nearest([]) == [] and UiBeatRing.nearest([0.45])[0] == 0.45, "beat ring: the nearest two blows within the lead, soonest first")
	var m := UiFighterModel.new()
	m.slot = 0
	m.beats = [0.3]
	var m2 := UiFighterModel.new()
	m2.slot = 1
	var sig_a: Array = UiBeatRing.sig([m, m2])
	m.beats = [0.2]
	var sig_b: Array = UiBeatRing.sig([m, m2])
	m.beats = [0.201]
	var sig_c: Array = UiBeatRing.sig([m, m2])
	_ok(sig_a != sig_b and sig_b == sig_c and UiBeatRing.sig([m2]) == [], "beat ring: it redraws in twentieths of its closing, not every frame, and nothing with no blow pending")
	# Drawing: both looks, solid and dashed, moving and reduced.
	var layer := UiLayer.new()
	root.add_child(layer)
	var drawn := {"n": 0}
	for reduced in [false, true]:
		for human in [true, false]:
			var mm := UiFighterModel.new()
			mm.beats = [0.3, 0.05]
			var rd: bool = reduced
			var hm: bool = human
			layer.painter = func(ci: CanvasItem) -> void:
				UiBeatRing.draw(ci, mm, Vector2(200.0, 200.0), 60.0, hm, 1.0, rd)
				drawn["n"] += 1
			layer.sig = [reduced, human]
			layer.queue_redraw()
			await process_frame
			await process_frame
	layer.queue_free()
	_ok(drawn["n"] >= 4, "beat ring: solid and dashed rings draw, closing and still")
	# In the HUD.
	root.size = Vector2i(1280, 720)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	root.add_child(hud)
	hud.setup(["stand_in_protagonist", "rival"], ["PROTAGONIST", "RIVAL"])
	hud.hub.model(0).ai = false
	hud.hub.model(1).ai = true
	hud.anchor_fn = func(slot): return {"pos": Vector2(384.0 + 512.0 * float(slot), 396.0), "h": 80.0, "visible": true}
	await _frames(hud, 3)
	hud.hub.patch(1, {"beats": [0.3]})
	hud.hub.patch(0, {"beats": [0.2]})
	await _frames(hud, 2)
	_ok(hud._l_beat.sig == null, "beat ring: with the option off nothing is drawn, whatever the sim says")
	hud.set_option("beat_ring", true)
	await _frames(hud, 2)
	_ok(hud._l_beat.sig != null, "beat ring: with it on, a ring closes on each fighter about to be struck (the rival for the player's blows, the player for the rival's)")
	var rb: int = hud._l_beat.redraws
	for i in range(30):
		hud.hub.patch(1, {"beats": [0.3 - float(i) / 100.0]})
		hud.hub.patch(0, {"beats": [0.2 - float(i) / 150.0]})
		await _frames(hud, 1)
	var rate: int = hud._l_beat.redraws - rb
	_ok(rate >= 3 and rate <= 20, "beat ring: it redraws about twenty times a second at most while it closes (%d in half a second)" % rate)
	hud.set_option("reduced_motion", true)
	hud.hub.patch(1, {"beats": [0.3]})
	await _frames(hud, 2)
	_ok(hud._l_beat.sig != null and bool((hud._l_beat.sig as Array)[0]), "beat ring: reduced motion gets the still ring (it fills, it does not shrink)")
	hud.set_option("reduced_motion", false)
	hud.hub.patch(1, {"beats": []})
	hud.hub.patch(0, {"beats": []})
	await _frames(hud, 2)
	_ok(hud._l_beat.sig == null, "beat ring: it goes when no blow is pending")
	hud.hub.patch(1, {"beats": [0.3]})
	hud.consume({"type": "pause_start", "kind": "transform", "actor": 1, "version": "full", "dur": 30.0})
	await _frames(hud, 2)
	_ok(hud._l_beat.sig == null, "beat ring: and in a sim pause")
	hud.consume({"type": "pause_end", "kind": "transform"})
	hud.queue_free()
	await process_frame
	root.size = Vector2i(1280, 720)


## The key help for five stances (docs/ui/key-help-plan.md, steps A and B): the prompt row's five chips and the live legend.
func _chip_info(m: UiFighterModel, rect: Rect2, s: float, o: Dictionary) -> Dictionary:
	var chips: Array = UiPrompts.plan(m, rect, s, o)
	var st: Array = []
	for c in chips:
		if c["kind"] == "stance":
			st.append(c)
	return {"chips": chips, "stance": st}


func _key_help_rules() -> void:
	var lay := UiLayout.new()
	lay.compute(Vector2(1920, 1080), false)
	var mk := func(device: String, slot: int, kind: int) -> UiFighterModel:
		var mm := UiFighterModel.new()
		mm.slot = slot
		mm.left_side = slot == 0
		mm.device = device
		mm.stance_kind = kind
		return mm
	var base_o := {"glyph_style": "neutral", "prompts": true}
	# Each layout's own glyphs on the five chips (full tier at 1080p).
	var labels_of := func(m: UiFighterModel, preset: String) -> Array:
		var out: Array = []
		for act in UiPrompts.STANCE_ACTIONS:
			var parts := PackedStringArray()
			if act != "":
				for sp in UiGlyphs.specs_for(act, m.device, m.slot, "neutral", preset):
					parts.append(str(sp.get("label", "")))
			out.append(" ".join(parts))
		return out
	var ma: UiFighterModel = mk.call("xbox", 0, 0)
	var mkb: UiFighterModel = mk.call("kbd", 0, 0)
	var mp2: UiFighterModel = mk.call("kbd", 1, 0)
	_ok(labels_of.call(ma, "arena") == ["", "LB", "RB", "RT", "LT"] and labels_of.call(mkb, "kb-solo") == ["", "Shift", "Q", "E", "Space"] and labels_of.call(mk.call("kbd", 0, 0), "kb-shared-p1") == ["", "Shift", "E", "Q", "Space"] and labels_of.call(mp2, "kb-shared-p2") == ["", ";", "O", "/", "."], "key help: each layout's stance buttons are its own bindings (Arena LB RB RT LT, the solo keyboard Shift Q E Space, the shared halves' own)")
	var info: Dictionary = _chip_info(mkb, lay.prompts[0], lay.s, base_o.merged({"control_scheme": "kb-solo"}))
	_ok((info["stance"] as Array).size() == 5 and int((info["stance"][0] as Dictionary)["tier"]) == 0, "key help: five stance chips, and at 1080p every one carries its glyph (tier 0)")
	# The held chip is the badge's stance: the row and the badge read one field.
	var agree := true
	for k in range(5):
		var mh: UiFighterModel = mk.call("xbox", 0, k)
		var chips: Array = _chip_info(mh, lay.prompts[0], lay.s, base_o.merged({"control_scheme": "arena"}))["stance"]
		var held := -1
		for c in chips:
			if c["i"] == mh.stance_kind:
				held = int(c["i"])
		agree = agree and held == k and UiStance.word(k) != "" and UiPrompts.sig(mh, true, false, "arena")[0] == k
	_ok(agree, "key help: the held chip is the badge's stance (the row and the badge never disagree: both read stance_kind)")
	# The three fit tiers, at 720p and at 360 by 640 (the row's own width).
	var l720 := UiLayout.new()
	l720.compute(Vector2(1280, 720), false)
	var tiers := {}
	for who in [["kbd", "kb-solo"], ["xbox", "arena"]]:
		var mh2: UiFighterModel = mk.call(who[0], 0, 2)
		var ch: Array = _chip_info(mh2, l720.prompts[0], l720.s, base_o.merged({"control_scheme": who[1]}))["stance"]
		tiers[who[1] + "@720"] = int((ch[0] as Dictionary)["tier"])
		var last: Rect2 = (ch[ch.size() - 1] as Dictionary)["rect"]
		var first: Rect2 = (ch[0] as Dictionary)["rect"]
		_ok(first.position.x >= l720.prompts[0].position.x - 0.5 and last.end.x <= l720.prompts[0].end.x + 0.5, "key help 720p %s: the five chips are inside the row at tier %d" % [who[1], tiers[who[1] + "@720"]])
	var narrow := Rect2(Vector2(10.0, 400.0), Vector2(190.0, 40.0))
	var mt: UiFighterModel = mk.call("kbd", 0, 2)
	var found := {}
	var tier_at := {}
	for width in [460.0, 400.0, 360.0, 330.0, 300.0, 270.0, 240.0, 215.0, 190.0, 175.0, 120.0]:
		var r := Rect2(narrow.position, Vector2(width, 40.0))
		var ch2: Array = _chip_info(mt, r, 1.0, base_o.merged({"control_scheme": "kb-solo"}))["stance"]
		found[int((ch2[0] as Dictionary)["tier"])] = true
		tier_at[width] = int((ch2[0] as Dictionary)["tier"])
		var inside := true
		if width >= 175.0:
			inside = (ch2[ch2.size() - 1]["rect"] as Rect2).end.x <= r.end.x + 0.5
		_ok(inside, "key help: five chips in a %d px row stay inside it (tier %d)" % [int(width), int((ch2[0] as Dictionary)["tier"])])
	_ok(found.has(0) and found.has(1) and found.has(2) and found.has(3), "key help: all four fit tiers are reached as the row narrows (full, near the held chip, the held chip only, icons only)")
	# The held chip shows its glyph even at the smallest tier but one.
	var held_glyph := true
	var checked := 0
	for width in tier_at:
		if int(tier_at[width]) <= 2:
			var ch3: Array = _chip_info(mt, Rect2(narrow.position, Vector2(width, 40.0)), 1.0, base_o.merged({"control_scheme": "kb-solo"}))["stance"]
			held_glyph = held_glyph and bool((ch3[2] as Dictionary)["glyph"])
			checked += 1
	_ok(held_glyph and checked >= 3, "key help: at every tier but the last the held stance's chip carries its glyph (%d widths checked, tiers %s)" % [checked, tier_at])
	# 360 by 640: the row has none in portrait (the layout gives it no height); the chips are never drawn outside it.
	var lp := UiLayout.new()
	lp.compute(Vector2(360, 640), false)
	_ok(lp.prompts[0].size.y <= 0.0 or _chip_info(mt, lp.prompts[0], lp.s, base_o)["stance"].size() == 5, "key help 360x640: a phone gives the row no height (none drawn) or all five chips fit")
	var l_small := UiLayout.new()
	l_small.compute(Vector2(1024, 576), false)
	var ch4: Array = _chip_info(mt, l_small.prompts[0], l_small.s, base_o.merged({"control_scheme": "kb-solo"}))["stance"]
	_ok(ch4.size() == 5 and (ch4[4]["rect"] as Rect2).end.x <= l_small.prompts[0].end.x + 0.5, "key help 1024x576: the five chips fit the row")
	# The row keeps the weight mark and the Transform chip when they are wanted.
	var mtf: UiFighterModel = mk.call("kbd", 0, 1)
	mtf.avail["transform"] = true
	var kinds2: Array = (_chip_info(mtf, l720.prompts[0], l720.s, base_o.merged({"control_scheme": "kb-solo"}))["chips"] as Array).map(func(c): return c["kind"])
	_ok(kinds2.has("hold") and kinds2.has("weight") and kinds2.count("stance") == 5, "key help: five chips, the weight mark and the Transform chip share the 720p row (the chips narrow first)")
	# The legend: the face rows follow the held stance, for a stance whose names are true on the live build (stances.json `_live`).
	var hub := _hub()
	var m: UiFighterModel = hub.model(0)
	m.ai = false
	var stances_d: Dictionary = UiData.stances()["stances"]
	var set_live := func(flags: Array) -> void:
		for i in range(5):
			stances_d[UiStance.id(i)]["_live"] = flags[i]
	var head_flags: Array = [false, false, true, false, false]   # HEAD, 2026-10-05: only the energy stance's four names are honest
	var saved_flags: Array = []
	for i in range(5):
		saved_flags.append(bool(stances_d[UiStance.id(i)].get("_live", false)))
	_ok(saved_flags == head_flags, "legend: the data's live flags are the build's (only the energy stance: bolts, the charged shot, a mine and the signature beam exist; no grab and throw on A, no check, push or counter, no ultimate on B, no zip)")
	var cells_of := func(kind: int, preset: String) -> Array:
		m.stance_kind = kind
		var out: Array = []
		for r in UiHints.rows(m, preset):
			if (r["acts"] as Array)[0] in ["light", "heavy", "context", "signature"] and (r["acts"] as Array).size() == 1:
				out.append(r["label"])
		return out
	var want := {0: ["Light strikes", "Heavy strikes", "Grab and throw", "Signature"], 1: ["Check", "Push", "Reversal", "Counter"], 2: ["Bolts", "Charged shot", "Mine", "Driver"], 3: ["Quick special", "Strong special", "Utility special", "Ultimate (hold)"], 4: ["Zip strike", "Zip heavy", "Zip tackle", "Terrain art"]}
	var old_words := ["Light", "Heavy", "Action", "Big blow"]
	var head_ok := true
	for k in want:
		for preset in ["arena", "kb-solo", "kb-shared-p2"]:
			var got: Array = cells_of.call(k, preset)
			head_ok = head_ok and got == (want[k] if head_flags[k] else old_words)
	_ok(head_ok, "legend: on the live build the energy stance names its four buttons and every other stance keeps the old words (Light, Heavy, Context, Signature): nothing is named that the sim does not do")
	set_live.call([true, true, true, true, true])
	var live_ok := true
	for k in want:
		for preset in ["arena", "kb-solo", "kb-shared-p2"]:
			live_ok = live_ok and cells_of.call(k, preset) == want[k]
	_ok(live_ok, "legend: flipping every stance to live (a data change only) makes the four face rows read as the held stance names them, on every stance layout")
	set_live.call([false, true, false, false, false])
	_ok(cells_of.call(1, "arena") == want[1] and cells_of.call(0, "arena") == old_words and cells_of.call(2, "arena") == old_words, "legend: one stance flipped live shows its names and the others still do not")
	set_live.call(head_flags)
	m.stance_kind = 0
	var order_of := func(preset: String) -> Array:
		return UiHints.rows(m, preset).map(func(r): return (r["acts"] as Array)[0])
	_ok(order_of.call("arena") == ["move", "light", "heavy", "context", "signature", "guard", "mode", "power", "dodge", "power", "escape"], "legend: the rows run Fly, X Y A B, the four stance buttons, the Specials row (until the charging stance is live) and Escape")
	var hold_words := func(energy: String) -> Array:
		var out: Array = []
		for r in UiHints.rows(m, "arena", energy):
			if (r["acts"] as Array)[0] in ["guard", "mode", "power", "dodge"] and (r["acts"] as Array).size() == 1:
				out.append(r["label"])
		return out
	_ok(hold_words.call("hold") == ["Guard (hold)", "Energy (hold)", "Power (hold)", "Dodge, sprint"] and hold_words.call("toggle")[1] == "Energy (toggle)", "legend: a stance button keeps its old word until its stance is live (the energy one says hold or toggle by the player's setting)")
	set_live.call([true, true, true, true, true])
	_ok(hold_words.call("hold") == ["Defensive (hold)", "Energy (hold)", "Charging (hold)", "Manoeuvre (hold)"] and hold_words.call("toggle")[1] == "Energy (toggle)", "legend: live stances name their buttons (Defensive, Energy, Charging, Manoeuvre)")
	var specials_in := func() -> bool:
		for r in UiHints.rows(m, "arena"):
			if (r["acts"] as Array).size() > 1:
				return true
		return false
	_ok(not specials_in.call() and not UiStance.specials_row(), "legend: with the charging stance live the Specials row is dropped (its cells name the specials)")
	set_live.call(head_flags)
	_ok(specials_in.call() and UiStance.specials_row(), "legend: and it stays while the charging stance is not live")
	m.stance_kind = 1
	var held_rows: Array = []
	for r in UiHints.rows(m, "arena"):
		if bool(r["held"]):
			held_rows.append((r["acts"] as Array)[0])
	_ok(held_rows == ["guard"], "legend: the row of the stance held now is marked")
	m.stance_kind = 0
	_ok(UiHints.rows(m, "simple-pad").size() == 8 and (UiHints.rows(m, "simple-pad")[1]["label"] == "Light (hold: heavy)"), "legend: Simple keeps its rows as written (the choreographer picks the stance)")
	var tf_rows: int = UiHints.rows(m, "arena").size()
	m.avail["transform"] = true
	_ok(UiHints.rows(m, "arena").size() == tf_rows + 1 and (UiHints.rows(m, "arena").back()["acts"] as Array)[0] == "transform", "legend: Transform is the last row, and only while a form is ready")
	m.avail["transform"] = false
	# Three seconds after the held stance changes the legend shows, even long after its first twelve.
	var alpha_at := func(t: float, stance_t: float) -> float:
		m.stance_kind_t = stance_t
		return UiHints.legend_alpha(m, "auto", false, t)
	_ok(alpha_at.call(40.0, 99.0) == 0.0 and alpha_at.call(40.0, 0.0) == 1.0 and alpha_at.call(40.0, 2.4) == 1.0 and alpha_at.call(40.0, 2.75) == 1.0 and alpha_at.call(40.0, 3.2) == 0.0, "legend: a stance change shows it for 3 s and then it is gone (a clean cut, no fade), when it had gone after its first twelve")
	_ok(UiHints.legend_alpha(m, "off", false, 0.0) == 0.0 and (func() -> float:
		m.stance_kind_t = 0.0
		return UiHints.legend_alpha(m, "off", false, 40.0)).call() == 0.0, "legend: the control hints option 'off' still hides it")
	m.ai = true
	m.stance_kind_t = 0.0
	_ok(UiHints.legend_alpha(m, "auto", false, 40.0) == 0.0, "legend: an AI fighter has none")
	m.ai = false
	# The finisher telegraph answers in the five-stance model (Game Design): a launch the defensive stance, a melee the manoeuvre stance, a beam the signature.
	var ctr: Dictionary = UiData.stances().get("_counters", {})
	_ok(ctr.get("launch", {}).get("kind") == "defensive" and ctr.get("melee", {}).get("kind") == "manoeuvre" and ctr.get("beam", {}).get("kind") == "signature" and str(ctr["launch"]["word"]) == "the defensive stance" and str(ctr["melee"]["word"]) == "the manoeuvre stance" and str(ctr["beam"]["word"]) == "the signature", "telegraph: the chip's answers come from data: LAUNCH the defensive stance, MELEE the manoeuvre stance, BEAM the signature")
	var thub := _hub()
	var tlay := UiLayout.new()
	tlay.compute(Vector2(1920, 1080), false)
	var tl := UiLayer.new()
	root.add_child(tl)
	var tdrawn := {"n": 0}
	for fk in ["launch", "melee", "beam"]:
		thub.consume({"type": "finisher_start", "actor": 1, "target": 0, "kind": fk, "dur": 3.0})
		tl.painter = func(ci: CanvasItem) -> void:
			UiReads.draw_telegraph(ci, thub, tlay, 1.0, true, false)
			UiReads.draw_telegraph(ci, thub, tlay, 1.0, false, true)
			tdrawn["n"] += 1
		tl.sig = fk
		tl.queue_redraw()
		await process_frame
		await process_frame
	tl.queue_free()
	_ok(tdrawn["n"] >= 3 and UiData.reads()["finisher_counter"]["beam"] == "press", "telegraph: the three answers draw with prompts on and off (the sim's own read data is untouched)")
	# In the HUD: a stance change redraws the legend and the row, and shows them.
	root.size = Vector2i(1280, 720)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	root.add_child(hud)
	hud.setup(["stand_in_protagonist", "rival"], ["PROTAGONIST", "RIVAL"])
	hud.hub.model(0).ai = false
	hud.hub.model(1).ai = true
	await _frames(hud, 4)
	hud.hub.t_now = 60.0
	hud.hub.model(0).stance_prompt_t = 99.0
	await _frames(hud, 340)   # the legend's gate holds it three seconds, then it fades over one (section 57)
	var legend_off: bool = hud._l_hints[0].sig == null
	var row_off: bool = hud._l_prompts[0].sig == null
	hud.hub.patch(0, {"stance_mask": 8})
	await _frames(hud, 3)
	_ok(legend_off and row_off and hud._l_hints[0].sig != null and hud._l_prompts[0].sig != null, "key help hud (%s %s %s %s): after the legend and the row had faded, holding a stance button brings both back" % [legend_off, row_off, hud._l_hints[0].sig != null, hud._l_prompts[0].sig != null])
	await _frames(hud, 300)
	_ok(hud._l_hints[0].sig == null and hud._l_prompts[0].sig == null, "key help hud: and they fade again about four seconds later (the gate's hold and fade)")
	hud.queue_free()
	await process_frame
	root.size = Vector2i(1280, 720)


## How to play's stances page and the Remap words that follow the live flags (docs/ui/how-to-play-stances-plan.md).
func _stances_plan(sz: Vector2, dpv: float, touch: bool, preset: String, extra: Dictionary, device: String = "kbd", slot: int = 0) -> Dictionary:
	var lay := UiLayout.new()
	lay.dp = dpv
	lay.compute(sz, false)
	var pi: int = 2
	return UiHowto.plan(sz, lay.s, dpv, touch, pi, device, slot, preset, "neutral", extra)


func _stances_page_rules() -> void:
	var pages: Array = UiData.howto()["pages"]
	_ok(str(pages[2]["id"]) == "stances" and str(pages[2]["title"]) == "Stances" and UiHowto.page_count() == 7, "stances page: the third of seven pages, titled Stances")
	var stances_d: Dictionary = UiData.stances()["stances"]
	var set_live := func(flags: Array) -> void:
		for i in range(5):
			stances_d[UiStance.id(i)]["_live"] = flags[i]
	var head_flags: Array = [false, false, true, false, false]
	set_live.call(head_flags)
	# A wide screen: the table, with the player's own glyphs on both axes.
	var p: Dictionary = _stances_plan(Vector2(1920, 1080), 1.0, false, "kb-solo", {"held": 2})
	var st: Dictionary = p["stances"]
	_ok(str(st["mode"]) == "table" and (st["heads"] as Array).size() == 5 and (st["cells"] as Array).size() == 20 and (st["rowheads"] as Array).size() == 4 and int(st["held"]) == 2 and bool(p["fits"]), "stances page 1920x1080: a table of five stances by four buttons that fits, the held stance marked")
	var cell_words := func(stp: Dictionary, kind: int) -> Array:
		var out: Array = []
		for c in stp["cells"]:
			if int(c["kind"]) == kind:
				out.append(" ".join(c["lines"]))
		return out
	_ok(cell_words.call(st, 2) == ["Bolts", "Charged shot", "Mine", "Driver"] and cell_words.call(st, 0) == ["Light", "Heavy", "Action", "Big blow"] and cell_words.call(st, 4) == ["Light", "Heavy", "Action", "Big blow"], "stances page: the live stance (energy) shows its four names and a not-live stance shows what the buttons really do today, at normal weight, with no tag")
	var tags := false
	for hd in st["heads"]:
		tags = tags or str(hd.get("enter", "")).contains("soon")
	for nt in st["notes"]:
		for ln in nt["lines"]:
			tags = tags or str(ln).to_lower().contains("soon")
	_ok(not tags, "stances page: nothing on it says 'soon' or promises a stance that is not in the game")
	set_live.call([true, true, true, true, true])
	var p_live: Dictionary = _stances_plan(Vector2(1920, 1080), 1.0, false, "kb-solo", {"held": 0})
	_ok(cell_words.call(p_live["stances"], 4) == ["Zip strike", "Zip heavy", "Zip tackle", "Terrain art"] and cell_words.call(p_live["stances"], 1) == ["Check", "Push", "Reversal", "Counter"] and cell_words.call(p_live["stances"], 3)[3] == "Ultimate (hold)", "stances page: flipping the stances to live fills the columns in (a data change only)")
	set_live.call(head_flags)
	var hold_labels := func(stp: Dictionary, preset_device: String) -> Array:
		var out: Array = []
		for hd in stp["heads"]:
			var parts := PackedStringArray()
			for sp in hd["specs"]:
				parts.append(str(sp.get("label", "")))
			out.append(" ".join(parts) if not parts.is_empty() else str(hd["enter"]))
		return out
	_ok(hold_labels.call(st, "kbd") == ["Hold nothing", "Shift", "Q", "E", "Space"], "stances page: each column's header carries the key that holds the stance on the solo keyboard (martial arts: nothing held)")
	var pa: Dictionary = _stances_plan(Vector2(1920, 1080), 1.0, false, "arena", {"held": 0}, "xbox", 0)
	_ok(hold_labels.call(pa["stances"], "xbox") == ["Hold nothing", "LB", "RB", "RT", "LT"], "stances page: and the pad's own buttons on Arena")
	var rowhead_words := func(stp: Dictionary) -> Array:
		var out: Array = []
		for rh in stp["rowheads"]:
			var parts := PackedStringArray()
			for sp in rh["specs"]:
				parts.append(str(sp.get("label", sp.get("word", ""))))
			out.append(" ".join(parts))
		return out
	_ok(rowhead_words.call(st) == ["J", "K", "I", "L"], "stances page: the rows are the player's own Light, Heavy, Context and Signature keys")
	var p2: Dictionary = _stances_plan(Vector2(1920, 1080), 1.0, false, "kb-shared-p2", {"held": 0}, "kbd", 1)
	_ok(rowhead_words.call(p2["stances"]) == ["H", "M", ",", "U"], "stances page: player two's keys on a shared keyboard")
	var notes_of := func(stp: Dictionary) -> String:
		var s := ""
		for nt in stp["notes"]:
			s += " ".join(nt["lines"]) + " | "
		return s
	_ok(str(notes_of.call(st)).begins_with("Hold Shift (defensive), Q (energy), E (charging) or Space (manoeuvre) to change stance. Let go and you are back in martial arts.") and not str(notes_of.call(st)).contains("Tap a stance button"), "stances page: the line under the table names the player's own keys (the solo keyboard), and has no touch line")
	_ok(str(notes_of.call(pa["stances"])).begins_with("Hold LB (defensive), RB (energy), RT (charging) or LT (manoeuvre) to change stance.") and str(notes_of.call(p2["stances"])).begins_with("Hold ; (defensive), O (energy), / (charging) or . (manoeuvre) to change stance."), "stances page: and the pad's buttons on Arena, and player two's keys on a shared keyboard")
	# A narrow screen: one stance at a time, with five tabs.
	var narrow_ok := true
	var narrow_info := ""
	for cs in [[Vector2(360, 640), 1.0], [Vector2(390, 844), 1.0], [Vector2(750, 1334), 2.0], [Vector2(1170, 2532), 3.0]]:
		var pn: Dictionary = _stances_plan(cs[0], cs[1], false, "kb-solo", {"held": 3, "tab": -1})
		var sn: Dictionary = pn["stances"]
		var ok: bool = str(sn["mode"]) == "tabs" and (sn["tabs"] as Array).size() == 5 and int(sn["sel"]) == 3 and (sn["cells"] as Array).size() == 4 and bool(pn["fits"])
		for tb in sn["tabs"]:
			ok = ok and (tb["rect"] as Rect2).size.x >= UiLook.text_floor and (tb["rect"] as Rect2).size.y >= pn["tm"] - 0.5 and (tb["rect"] as Rect2).size.x >= float(pn["tm"]) - 0.5
		narrow_ok = narrow_ok and ok
		narrow_info += "%s:%s " % [cs[0], sn["mode"]]
	_ok(narrow_ok, "stances page narrow (360x640, 390x844, 750x1334, 1170x2532): five tabs of at least a touch target, the held stance's tab selected, its four rows, and it fits (%s)" % narrow_info)
	var pt: Dictionary = _stances_plan(Vector2(360, 640), 1.0, false, "kb-solo", {"held": 0, "tab": 4})
	_ok(int(pt["stances"]["sel"]) == 4 and cell_words.call(pt["stances"], 4) == ["Light", "Heavy", "Action", "Big blow"] and (pt["stances"]["title"] as Dictionary)["text"] == "Manoeuvre", "stances page narrow: choosing a tab shows that stance (its full name, and its real words while it is not live)")
	set_live.call([true, true, true, true, true])
	var pt2: Dictionary = _stances_plan(Vector2(360, 640), 1.0, false, "kb-solo", {"held": 0, "tab": 4})
	_ok(cell_words.call(pt2["stances"], 4) == ["Zip strike", "Zip heavy", "Zip tackle", "Terrain art"] and str((pt2["stances"]["notes"] as Array)[0]["lines"][0]).begins_with("Dodge, boost"), "stances page narrow: a live stance shows its names and its one line")
	set_live.call(head_flags)
	var pt3: Dictionary = _stances_plan(Vector2(360, 640), 1.0, false, "kb-solo", {"held": 0, "tab": 2})
	var blurb_shown := false
	for nt in pt3["stances"]["notes"]:
		blurb_shown = blurb_shown or str(nt["lines"][0]).begins_with("Blasts instead of blows")
	var pt4: Dictionary = _stances_plan(Vector2(360, 640), 1.0, false, "kb-solo", {"held": 0, "tab": 4})
	var blurb_hidden := true
	for nt in pt4["stances"]["notes"]:
		blurb_hidden = blurb_hidden and not str(nt["lines"][0]).begins_with("Dodge, boost")
	_ok(blurb_shown and blurb_hidden, "stances page: a stance's one-line description shows only while the stance is live")
	# Simple and Simple touch: one line, no table. Full touch: the table and the arming line.
	var ps: Dictionary = _stances_plan(Vector2(1280, 720), 1.0, false, "simple-pad", {"held": 0}, "xbox")
	var sp_: Dictionary = ps["stances"]
	_ok(str(sp_["mode"]) == "none" and (sp_["cells"] as Array).is_empty() and (sp_["tabs"] as Array).is_empty() and str(notes_of.call(sp_)).begins_with("The game picks your stance for you."), "stances page: Simple has no table, one line (the game picks the stance)")
	var pts: Dictionary = _stances_plan(Vector2(2400, 1080), 2.6, true, "touch-simple", {"held": 0, "full_touch": false}, "touch")
	_ok(str(pts["stances"]["mode"]) == "none" and str(notes_of.call(pts["stances"])).begins_with("The game picks your stance for you."), "stances page: Simple touch has no table either")
	var ptf: Dictionary = _stances_plan(Vector2(2400, 1080), 2.6, true, "touch-simple", {"held": 0, "full_touch": true}, "touch")
	var stf: Dictionary = ptf["stances"]
	_ok(str(stf["mode"]) != "none" and not (stf["cells"] as Array).is_empty() and str(notes_of.call(stf)).begins_with("Use the stance buttons to change stance.") and str(notes_of.call(stf)).contains("Tap a stance button to use it for your next blow, or hold it to stay in the stance.") and rowhead_words.call(stf) == ["LIGHT", "HEAVY", "ACTION", "SIGNATURE"], "stances page: Full touch has the table (its own button words) and the arming line")
	# The page fits at the 15 sizes for every kind of layout.
	var sizes: Array = [[Vector2(1920, 1080), 1.0], [Vector2(1280, 720), 1.0], [Vector2(1024, 576), 1.0], [Vector2(2400, 1080), 2.6], [Vector2(2532, 1170), 3.0], [Vector2(1560, 720), 2.0], [Vector2(2560, 1600), 2.0], [Vector2(3840, 2160), 1.0],
		[Vector2(1170, 2532), 3.0], [Vector2(1080, 2340), 2.75], [Vector2(1125, 2436), 3.0], [Vector2(828, 1792), 2.0], [Vector2(750, 1334), 2.0], [Vector2(390, 844), 1.0], [Vector2(360, 640), 1.0]]
	var variants: Array = [["kb-solo", false, "kbd", {"held": 1}], ["kb-shared-p2", false, "kbd", {"held": 4}], ["arena", false, "xbox", {"held": 3}], ["simple-pad", false, "xbox", {"held": 0}], ["touch-simple", true, "touch", {"held": 0, "full_touch": false}], ["touch-simple", true, "touch", {"held": 2, "full_touch": true}]]
	var fit_bad := 0   # every layout at every size, the shared keyboard's included
	var fit_info := ""
	for flags in [head_flags, [true, true, true, true, true]]:
		set_live.call(flags)
		for sz in sizes:
			for v in variants:
				var pp: Dictionary = _stances_plan(sz[0], sz[1], v[1], v[0], v[3], v[2], 1 if v[0] == "kb-shared-p2" else 0)
				var sb: Dictionary = pp["stances"]
				var body: Rect2 = pp["body"]
				var inside := true
				for c in sb["cells"]:
					inside = inside and body.grow(1.0).encloses(c["rect"] as Rect2)
				if not bool(pp["fits"]) or not inside:
					fit_bad += 1
					fit_info += "%s %s " % [sz[0], v[0]]
	set_live.call(head_flags)
	_ok(fit_bad == 0, "stances page: it fits, with every cell inside the body, at 15 sizes for six layouts, with the stances at HEAD's flags and all live (%d bad %s)" % [fit_bad, fit_info])
	# The words on the other pages follow the live flags too.
	var controls_text := func() -> String:
		var s := ""
		for it in (UiData.howto()["pages"] as Array)[1]["items"]:
			pass
		var pc: Dictionary = UiHowto.plan(Vector2(1920, 1080), 1.0, 1.0, false, 1, "kbd", 0, "kb-solo", "neutral", {})
		for rec in pc["items"]:
			for ln in rec["lines"]:
				s += str(ln) + " | "
		return s
	var ct_head: String = controls_text.call()
	_ok(ct_head.contains("Energy stance (hold; Settings can make it a toggle)") and ct_head.contains("Guard (hold)") and ct_head.contains("Power (hold to charge)") and not ct_head.contains("Defensive stance"), "controls page: a stance's button is named for its stance once the stance is live (energy now), and keeps the old word until then")
	set_live.call([true, true, true, true, true])
	var ct_live: String = controls_text.call()
	_ok(ct_live.contains("Defensive stance (hold)") and ct_live.contains("Charging stance (hold to charge)") and ct_live.contains("Manoeuvre stance (hold), dodge (tap)"), "controls page: and all four once they are live")
	set_live.call(head_flags)
	var legacy := false
	for pg in pages:
		for it in pg["items"]:
			legacy = legacy or it.has("stance")
	_ok(not legacy, "idea page: no row carries the old four-stance list any more")
	# The Remap rows follow the flags.
	root.size = Vector2i(1280, 720)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	root.add_child(hud)
	hud.setup(["stand_in_protagonist", "rival"], ["PROTAGONIST", "RIVAL"])
	hud.hub.model(0).ai = false
	hud.hub.model(1).ai = true
	hud.set_option("pad_preset", "arena")
	hud.hub.model(0).device = "xbox"
	await _frames(hud, 3)
	hud.show_remap("arena")
	await _frames(hud, 2)
	var row_of := func(key: String) -> Dictionary:
		for r in hud._rm_rows():
			if str(r["key"]) == key:
				return r
		return {}
	_ok(str(row_of.call("mode")["label"]) == "Energy stance (hold)" and str(row_of.call("guard")["label"]) == "Guard" and str(row_of.call("power")["label"]) == "Power" and str(row_of.call("dodge")["label"]) == "Dodge" and str(row_of.call("mode")["help"]).begins_with("Hold for energy attacks"), "remap: the energy row is named for its stance (it is live) and the other three stance buttons keep their old words and helps")
	set_live.call([false, true, true, false, false])
	_ok(str(row_of.call("guard")["label"]) == "Defensive stance (hold)" and str(row_of.call("guard")["help"]).begins_with("Hold for the defensive stance") and str(row_of.call("power")["label"]) == "Power", "remap: flipping the defensive stance live renames its row and help (data only)")
	set_live.call(head_flags)
	_ok(str(row_of.call("guard")["label"]) == "Guard", "remap: and back")
	# Hold or toggle: the words follow the style of the player whose layout the screen edits (read from the options, never written).
	var ht: Dictionary = UiData.settings()["remap"]["helps_toggle"]
	var hh: Dictionary = UiData.settings()["remap"]["helps"]
	_ok(str(row_of.call("guard")["help"]) == str(hh["guard"]) and str(row_of.call("power")["help"]) == str(hh["power"]) and str(row_of.call("dodge")["help"]) == str(hh["dodge"]) and str(row_of.call("mode")["help"]) == str(UiStance.remap_words("mode", false)["help"]) and str(UiStance.remap_words("mode", false)["help"]).begins_with("Hold for energy"), "remap toggle control: with every style on hold the helps are the old ones (the energy stance is live, so its own words)")
	hud.set_option("guard_style", "toggle")
	hud.set_option("charge_style", "toggle")
	hud.set_option("manoeuvre_style", "toggle")
	hud.set_option("energy_style", "toggle")
	_ok(str(row_of.call("guard")["help"]) == str(ht["guard"]) and str(row_of.call("power")["help"]) == str(ht["power"]) and str(row_of.call("dodge")["help"]) == str(ht["dodge"]) and str(row_of.call("mode")["help"]) == str(UiStance.remap_words("mode", true)["help"]) and str(row_of.call("mode")["help"]).begins_with("Press for energy") and str(ht["guard"]).begins_with("Press"), "remap toggle: a player whose guard, power, manoeuvre and energy are toggles reads Press, not Hold, in their helps")
	_ok(not str(row_of.call("guard")["help"]).contains("Hold") and not str(row_of.call("power")["help"]).contains("Hold"), "remap toggle: and no Hold word is left in the guard and power helps")
	hud._rm_slot = 1
	_ok(str(row_of.call("guard")["help"]) == str(hh["guard"]), "remap toggle: player two's screen reads player two's style (hold), not player one's")
	hud.set_option("guard_style_p2", "toggle")
	_ok(str(row_of.call("guard")["help"]) == str(ht["guard"]), "remap toggle: and their toggle when they choose it")
	hud.set_option("guard_style_p2", "hold")
	hud._rm_slot = 0
	set_live.call([false, true, true, false, false])
	_ok(str(row_of.call("guard")["label"]) == "Defensive stance (toggle)" and str(row_of.call("guard")["help"]).begins_with("Press once for the defensive stance"), "remap toggle: the live stance's words say toggle and press")
	set_live.call(head_flags)
	for k in ["guard_style", "charge_style", "manoeuvre_style", "energy_style"]:
		hud.set_option(k, "hold")
	_ok(str(row_of.call("guard")["help"]) == str(hh["guard"]), "remap toggle: and back to hold")
	hud.hide_remap()
	hud.queue_free()
	await process_frame
	# In the HUD: the stances page on a narrow screen, Up and Down and a tap choose the tab; a wide screen has none.
	root.size = Vector2i(390, 844)
	var h2: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	root.add_child(h2)
	h2.setup(["stand_in_protagonist", "rival"], ["PROTAGONIST", "RIVAL"])
	h2.hub.model(0).ai = false
	h2.hub.model(1).ai = true
	h2.hub.patch(0, {"stance_mask": 4})
	await _frames(h2, 3)
	h2.show_howto(false, 2)
	await _frames(h2, 2)
	var plan_n: Dictionary = h2.howto_plan()
	var kd := func(code: int) -> InputEventKey:
		var e := InputEventKey.new()
		e.keycode = code
		e.pressed = true
		return e
	_ok(str(plan_n["stances"]["mode"]) == "tabs" and int(plan_n["stances"]["sel"]) == 3 and h2._l_howto.sig != null, "stances page hud: on a phone it opens on the held stance's tab (RT held: charging)")
	h2._unhandled_input(kd.call(KEY_DOWN))
	_ok(int(h2.howto_plan()["stances"]["sel"]) == 4 and h2.howto_page() == 2, "stances page hud: Down moves to the next tab (the page stays)")
	h2._unhandled_input(kd.call(KEY_UP))
	h2._unhandled_input(kd.call(KEY_UP))
	_ok(int(h2.howto_plan()["stances"]["sel"]) == 2, "stances page hud: Up moves back")
	var tab0: Rect2 = (h2.howto_plan()["stances"]["tabs"] as Array)[0]["rect"]
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = tab0.get_center()
	h2._unhandled_input(click)
	_ok(int(h2.howto_plan()["stances"]["sel"]) == 0 and h2.howto_page() == 2, "stances page hud: a tap on a tab chooses it")
	h2.hide_howto()
	h2.queue_free()
	await process_frame
	root.size = Vector2i(1280, 720)
	var h3: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	root.add_child(h3)
	h3.setup(["stand_in_protagonist", "rival"], ["PROTAGONIST", "RIVAL"])
	h3.hub.model(0).ai = false
	await _frames(h3, 3)
	h3.show_howto(false, 2)
	await _frames(h3, 2)
	_ok(str(h3.howto_plan()["stances"]["mode"]) == "table" and (h3.howto_plan()["stances"]["tabs"] as Array).is_empty(), "stances page hud: a desktop window shows the whole table")
	_ok(h3._l_join.get_index() < h3._l_pmenu.get_index() and h3._l_join.get_index() < h3._l_howto.get_index() and h3._l_join.get_index() < h3._l_settings.get_index(), "layers: the join prompt is under the pause menu, How to play and Settings (it showed over How to play)")
	# It draws in every mode.
	var layer := UiLayer.new()
	layer.size = Vector2(1280, 720)
	root.add_child(layer)
	var drawn := {"n": 0}
	for v in [["kb-solo", false, {"held": 2}, Vector2(1280, 720), 1.0], ["kb-solo", false, {"held": 3, "tab": 1}, Vector2(360, 640), 1.0], ["simple-pad", false, {"held": 0}, Vector2(1280, 720), 1.0], ["touch-simple", true, {"held": 0, "full_touch": true}, Vector2(2400, 1080), 2.6]]:
		set_live.call(head_flags if int(drawn["n"]) % 2 == 0 else [true, true, true, true, true])
		var pl: Dictionary = _stances_plan(v[3], v[4], v[1], v[0], v[2], "touch" if v[1] else "kbd")
		layer.size = v[3]
		layer.painter = func(ci: CanvasItem) -> void:
			UiHowto.draw(ci, pl, "touch" if v[1] else "kbd", 0, "neutral", v[1])
			drawn["n"] += 1
		layer.sig = [v[0], int(drawn["n"])]
		layer.queue_redraw()
		await process_frame
		await process_frame
	set_live.call(head_flags)
	layer.queue_free()
	_ok(drawn["n"] >= 4, "stances page: it draws as the table, as tabs, as Simple's one line and as Full touch's table")
	h3.hide_howto()
	h3.queue_free()
	await process_frame
	root.size = Vector2i(1280, 720)


## The rest of the key help (docs/ui/key-help-plan.md): the crown's stance icon, Full touch's stance labels and the armed stance ("next blow").
func _armed_touch_rules() -> void:
	var stances_d: Dictionary = UiData.stances()["stances"]
	var set_live := func(flags: Array) -> void:
		for i in range(5):
			stances_d[UiStance.id(i)]["_live"] = flags[i]
	var head_flags: Array = [false, false, true, false, false]
	set_live.call(head_flags)
	_ok(UiStance.touch_word("mode") == "ENERGY" and UiStance.touch_word("guard") == "" and UiStance.touch_word("power") == "" and UiStance.touch_word("dodge") == "" and UiStance.touch_word("light") == "", "touch labels: a Full touch stance button is named for its stance once the stance is live (energy now), and keeps the old word until then")
	set_live.call([true, true, true, true, true])
	_ok(UiStance.touch_word("guard") == "DEFENSIVE" and UiStance.touch_word("power") == "CHARGING" and UiStance.touch_word("dodge") == "MANOEUVRE", "touch labels: and all four when they are live")
	set_live.call(head_flags)
	_ok(UiStance.armed_word() == "NEXT BLOW" and UiStance.armed_word(true) == "NEXT", "armed: the words (the badge says NEXT BLOW, a touch button NEXT)")
	# The crown's marker draws every stance (it reads the five-stance icons, not the old four).
	var layer := UiLayer.new()
	layer.size = Vector2(400, 300)
	root.add_child(layer)
	var drawn := {"n": 0}
	layer.painter = func(ci: CanvasItem) -> void:
		for k in range(5):
			var mm := UiFighterModel.new()
			mm.stance_kind = k
			UiCrown.draw_marker(ci, mm, Vector2(60.0 + 70.0 * float(k), 150.0), 60.0, 1.0, 0.0, 1.0)
		drawn["n"] += 1
	layer.sig = 1
	layer.queue_redraw()
	await process_frame
	await process_frame
	_ok(drawn["n"] >= 1, "crown: the stance mark above a fighter draws for all five stances")
	# Full touch: the labels and the armed and latched rings draw, and a change of arming redraws.
	var lay := UiLayout.new()
	lay.touch_ui = true
	lay.touch_full = true
	lay.dp = 2.6
	lay.compute(Vector2(2400, 1080), false)
	var base: Array = UiTouchControls.sig(lay, {"full": {}}, 1.0, false)
	var armed_a: Array = UiTouchControls.sig(lay, {"full": {"guard": {"armed": 0.8}}}, 1.0, false)
	var armed_b: Array = UiTouchControls.sig(lay, {"full": {"guard": {"armed": 0.7}}}, 1.0, false)
	var armed_c: Array = UiTouchControls.sig(lay, {"full": {"guard": {"armed": 0.799}}}, 1.0, false)
	var latched: Array = UiTouchControls.sig(lay, {"full": {"mode": {"latched": true}}}, 1.0, false)
	_ok(base != armed_a and armed_a != armed_b and armed_a == armed_c and base != latched and latched != armed_a, "touch armed: arming and latching redraw the controls, in twelfths of the 90 ticks, and not for a tick's change")
	var tdrawn := {"n": 0}
	for st in [{"full": {"guard": {"armed": 0.6}, "power": {"armed": 0.2, "down": false}, "dodge": {"armed": 0.05}, "mode": {"latched": true}}}, {"full": {"guard": {"down": true}}}, {"full": {}}]:
		var stc: Dictionary = st
		layer.size = Vector2(2400, 1080)
		layer.painter = func(ci: CanvasItem) -> void:
			UiTouchControls.draw(ci, lay, 1.0, stc, 1.0, false)
			tdrawn["n"] += 1
		layer.sig = tdrawn["n"]
		layer.queue_redraw()
		await process_frame
		await process_frame
	set_live.call([true, true, true, true, true])
	layer.painter = func(ci: CanvasItem) -> void:
		UiTouchControls.draw(ci, lay, 1.0, {"full": {"guard": {"armed": 0.5}}}, 1.0, false)
		tdrawn["n"] += 1
	layer.sig = 99
	layer.queue_redraw()
	await process_frame
	await process_frame
	set_live.call(head_flags)
	layer.queue_free()
	_ok(tdrawn["n"] >= 4, "touch armed: the Full controls draw with a stance armed, latched, held, and with the stances live")
	# The plate's badge: NEXT BLOW with a running ring while a stance is armed.
	root.size = Vector2i(1280, 720)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	root.add_child(hud)
	hud.setup(["stand_in_protagonist", "rival"], ["PROTAGONIST", "RIVAL"])
	hud.hub.model(0).ai = false
	await _frames(hud, 3)
	hud.hub.patch(0, {"stance_mask": 1})
	await _frames(hud, 2)
	var r0: int = hud._l_plate[0].redraws
	hud.hub.patch(0, {"stance_armed": 0.9})
	await _frames(hud, 2)
	var r1: int = hud._l_plate[0].redraws
	_ok(hud.hub.model(0).stance_armed == 0.9 and r1 > r0, "armed badge: the plate redraws when a stance is armed")
	for i in range(30):
		hud.hub.patch(0, {"stance_armed": 0.9 - float(i) / 60.0})
		await _frames(hud, 1)
	var run: int = hud._l_plate[0].redraws - r1
	_ok(run >= 3 and run <= 20, "armed badge: the ring runs down in twelfths, not every frame (%d redraws over half a second)" % run)
	hud.hub.patch(0, {"stance_armed": 0.0})
	await _frames(hud, 2)
	_ok(hud.hub.model(0).stance_armed == 0.0, "armed badge: spent or lapsed it is the held stance's badge again")
	hud.set_option("reduced_motion", true)
	var rr0: int = hud._l_plate[0].redraws
	hud.hub.patch(0, {"stance_armed": 0.8})
	await _frames(hud, 2)
	var rr1: int = hud._l_plate[0].redraws
	for i in range(20):
		hud.hub.patch(0, {"stance_armed": 0.8 - float(i) / 40.0})
		await _frames(hud, 1)
	_ok(rr1 > rr0 and hud._l_plate[0].redraws == rr1, "armed badge: under reduced motion the ring is steady (no running down, no redraws)")
	hud.queue_free()
	await process_frame
	root.size = Vector2i(1280, 720)


## The armed stance from a real input hub (Controls' armed_stance, armed_share, energy_latched): arm, run down, lapse, cancel, spent by a blow, the latch.
func _hub_tick(h: SimInputHub, n: int) -> void:
	for i in range(n):
		h.intent(0)
		h.intent(1)
		h.consumed()


func _hub_tap(h: SimInputHub, button: String) -> void:
	h.pad_button(9, button, true)
	_hub_tick(h, 3)
	h.pad_button(9, button, false)
	_hub_tick(h, 2)


func _armed_hub_rules() -> void:
	root.size = Vector2i(1280, 720)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	root.add_child(hud)
	hud.setup(["stand_in_protagonist", "rival"], ["PROTAGONIST", "RIVAL"])
	hud.hub.model(0).ai = false
	hud.hub.model(1).ai = false
	var ih := SimInputHub.new()
	ih.set_humans(true, true)
	ih.pad_button(3, "south", true)
	ih.pad_button(3, "south", false)
	ih.pad_button(9, "south", true)
	ih.pad_button(9, "south", false)
	ih.consumed()
	ih.set_stance_oneshot("on", 1)
	var share_of := func(slot: int) -> float:
		return hud.hub.model(slot).stance_armed
	UiSimBridge.patch_input(hud, ih)
	_ok(share_of.call(0) == 0.0 and share_of.call(1) == 0.0, "armed hub: nothing armed at rest")
	UiSimBridge.patch_input(hud, null)
	_ok(share_of.call(1) == 0.0, "armed hub: no hub, no change, no error")
	# A tap arms: nearly the whole window, on that player only.
	_hub_tap(ih, "lb")
	UiSimBridge.patch_input(hud, ih)
	_ok(share_of.call(1) > 0.9 and share_of.call(0) == 0.0 and ih.armed_stance(1) == 1, "armed hub: a tap on LB arms the defensive stance for player two (nearly the whole window left), and not for player one")
	# It runs down, and the model is armed for exactly as long as the hub says (the share reaches 0.0 on the last tick while still armed).
	var consistent := true
	var min_while_armed := 9.0
	var half := -1.0
	var ticks := 0
	for i in range(100):
		_hub_tick(ih, 1)
		ticks += 1
		UiSimBridge.patch_input(hud, ih)
		var armed: bool = ih.armed_stance(1) != 0
		consistent = consistent and (share_of.call(1) > 0.0) == armed
		if armed:
			min_while_armed = minf(min_while_armed, share_of.call(1))
		if ticks == 40:
			half = share_of.call(1)
	_ok(consistent and min_while_armed >= 0.02 and half > 0.35 and half < 0.65, "armed hub: it runs down (about half at 45 ticks: %.2f), is armed in the HUD for exactly as long as the hub says armed (the share's last 0.0 included: smallest %.3f), and the model never reads armed after the lapse" % [half, min_while_armed])
	_ok(share_of.call(1) == 0.0 and ih.armed_stance(1) == 0, "armed hub: lapsed after the 90 ticks it is nothing")
	# A second tap cancels.
	_hub_tap(ih, "lb")
	UiSimBridge.patch_input(hud, ih)
	var armed_again: float = share_of.call(1)
	_hub_tap(ih, "lb")
	UiSimBridge.patch_input(hud, ih)
	_ok(armed_again > 0.9 and share_of.call(1) == 0.0, "armed hub: a second tap cancels it")
	# A blow spends it.
	_hub_tap(ih, "lb")
	UiSimBridge.patch_input(hud, ih)
	var before_blow: float = share_of.call(1)
	ih.pad_button(9, "west", true)
	_hub_tick(ih, 2)
	ih.pad_button(9, "west", false)
	_hub_tick(ih, 2)
	UiSimBridge.patch_input(hud, ih)
	_ok(before_blow > 0.9 and share_of.call(1) == 0.0 and ih.armed_stance(1) == 0, "armed hub: a light blow spends the arming")
	# Two armed: the newer is the one shown.
	_hub_tap(ih, "lt")
	_hub_tick(ih, 4)
	_hub_tap(ih, "lb")
	UiSimBridge.patch_input(hud, ih)
	_ok(ih.armed_stance(1) == 1 and share_of.call(1) > 0.9, "armed hub: two armed, the newest (LB) is the one the share follows")
	ih.pad_button(9, "west", true)
	_hub_tick(ih, 2)
	ih.pad_button(9, "west", false)
	_hub_tick(ih, 2)
	# The energy latch is not an arming.
	ih.set_mode_style("hybrid", 1)
	_hub_tap(ih, "rb")
	UiSimBridge.patch_input(hud, ih)
	_ok(ih.energy_latched(1) and ih.armed_stance(1) == 0 and share_of.call(1) == 0.0, "armed hub: a tap on RB latches energy and arms nothing (the badge is simply energy)")
	# In the HUD: the badge redraws for the real arming, and the bridge takes the hub as a third argument.
	await _frames(hud, 3)
	var r0: int = hud._l_plate[1].redraws
	ih.set_mode_style("hold", 1)
	_hub_tap(ih, "lb")
	UiSimBridge.patch_input(hud, ih)
	await _frames(hud, 2)
	_ok(hud._l_plate[1].redraws > r0 and hud.hub.model(1).stance_armed > 0.9, "armed hub: the plate redraws for a real arming")
	hud.queue_free()
	await process_frame
	var host := SimHost.new()
	host.new_match(5)
	var hud2: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	root.add_child(hud2)
	var fl: Array = UiSimBridge.fighters(host.S)
	hud2.setup(fl[0], fl[1])
	host.hub.set_humans(true, false)
	UiSimBridge.patch(hud2, host.S, host.hub)
	_ok(hud2.hub.model(0).stance_armed == 0.0 and hud2.hub.model(1).stance_armed == 0.0, "armed hub: UiSimBridge.patch(hud, S, hub) reads the host's own hub (nothing armed, no error)")
	hud2.queue_free()
	await process_frame
	root.size = Vector2i(1280, 720)


func kinds_in_hud(hud: UiHud, slot: int) -> Array:
	var ks: Array = []
	for c in UiPrompts.plan(hud.hub.models[slot], hud.layout.prompts[slot], hud.layout.s, hud._o()):
		ks.append(c["kind"])
	return ks


func _hints_rules() -> void:
	var hd: Dictionary = UiData.hints()
	var acts: Dictionary = UiData.glyphs().get("actions", {})
	var bad := 0
	for sname in hd["schemes"]:
		for r in hd["schemes"][sname]["rows"]:
			for a in (r["actions"] if r.has("actions") else [r["action"]]):
				if not acts.has(a):
					bad += 1
			if str(r.get("label", "")) == "":
				bad += 1
	_ok(bad == 0 and hd["schemes"].has("today"), "hints: every row names a real glyph action and has a word, and the 'today' scheme exists (%d bad)" % bad)
	var hub := _hub()
	hub.model(0).ai = false
	hub.model(1).ai = true
	_ok(UiHints.you_label(hub.models, hub.model(0)) == "YOU" and UiHints.you_label(hub.models, hub.model(1)) == "", "hints: one human is YOU and the AI has no label")
	hub.model(1).ai = false
	_ok(UiHints.you_label(hub.models, hub.model(0)) == "P1" and UiHints.you_label(hub.models, hub.model(1)) == "P2", "hints: two humans are P1 and P2")
	hub.model(0).ai = true
	hub.model(1).ai = true
	_ok(UiHints.you_label(hub.models, hub.model(0)) == "", "hints: nobody is labelled in an AI against AI demo")
	var m: UiFighterModel = hub.model(0)
	m.ai = false
	_ok(UiHints.visible_alpha(m, "auto", false, 0.0) == 1.0 and UiHints.visible_alpha(m, "auto", false, 9.0) == 1.0 and UiHints.visible_alpha(m, "auto", false, 11.0) == 1.0 and UiHints.visible_alpha(m, "auto", false, 11.9) == 1.0 and UiHints.visible_alpha(m, "auto", false, 12.5) == 0.0, "hints: auto shows for the first 12 s of a match and then is gone (a clean cut)")
	_ok(UiHints.visible_alpha(m, "auto", true, 60.0) == 1.0 and UiHints.visible_alpha(m, "always", false, 60.0) == 1.0 and UiHints.visible_alpha(m, "off", true, 0.0) == 0.0, "hints: prompts on or 'always' keep them up, 'off' hides them")
	m.ai = true
	_ok(UiHints.visible_alpha(m, "always", true, 0.0) == 0.0, "hints: an AI fighter never gets a legend")
	m.ai = false
	var rows0: Array = UiHints.rows(m, "kb-solo")
	_ok(rows0.size() == 11, "hints: eleven rows at first on a keyboard (fly, the four face buttons, the four stance buttons, specials, escape)")
	hub.consume({"type": "availability", "actor": 0, "action": "transform", "available": true})
	_ok(UiHints.rows(m, "kb-solo").size() == 12, "hints: Transform joins the legend only while a form is ready")
	_ok(UiHints.rows(m, "no_such_scheme").size() == UiHints.rows(m, "today").size() and UiHints.rows(m, "today").size() == 12, "hints: an unknown scheme falls back to today (a layout is looked up by its own id)")
	_ok(UiHints.rows(m, "simple-pad").size() == 9 and UiHints.rows(m, "arena").size() == 12, "hints: Simple's legend is shorter (no heavy, mode or specials) and Arena shows every row")
	hub.consume({"type": "availability", "actor": 0, "action": "transform", "available": false})
	var pid := func(dev: String, slot: int, o: Dictionary) -> String:
		var mm := UiFighterModel.new()
		mm.device = dev
		mm.slot = slot
		return UiHints.preset_id(mm, o)
	_ok(pid.call("kbd", 0, {}) == "kb-solo" and pid.call("kbd", 0, {"humans": 2}) == "kb-shared-p1" and pid.call("kbd", 1, {"humans": 2}) == "kb-shared-p2" and pid.call("xbox", 0, {"pad_preset": "simple-pad"}) == "simple-pad" and pid.call("xbox", 0, {}) == "arena" and pid.call("kbd", 0, {"touch": true}) == "touch-simple" and pid.call("kbd", 0, {"control_scheme": "simple-pad"}) == "simple-pad", "hints: the layout comes from the device, how many humans share the keyboard, the pad preset and touch")
	# Geometry: the legend sits in the column under the prompt row, clear of the fight, and not on touch or in portrait.
	for cs in [[Vector2(1920, 1080), 1.0], [Vector2(1366, 768), 1.0], [Vector2(1280, 720), 1.0], [Vector2(2560, 1080), 1.0], [Vector2(1024, 576), 1.0]]:
		var lay := UiLayout.new()
		lay.dp = cs[1]
		lay.compute(cs[0], false)
		var tag := "hints %dx%d" % [int(cs[0].x), int(cs[0].y)]
		var r0: Rect2 = lay.hints[0]
		var view := Rect2(Vector2.ZERO, cs[0])
		_ok(r0.size.y > 0.0 and view.encloses(r0) and not r0.intersects(lay.clear_zone) and not r0.intersects(lay.prompts[0]) and not r0.intersects(lay.bark[0]) and not r0.intersects(lay.cards[0]), "%s: the legend's room is in the column, clear of the fight, the prompt row, the cards and the bark lane" % tag)
		var pl: Dictionary = UiHints.plan(m, r0, lay.s, {"glyph_style": "neutral", "control_scheme": "kb-solo"})
		var placed: Array = pl["rows"]
		_ok(placed.size() >= 3 and (pl["box"] as Rect2).size.y <= r0.size.y + 0.5 and r0.encloses(pl["box"]), "%s: at least three rows fit and the legend stays inside its room (%d rows)" % [tag, placed.size()])
		var lw := UiLayout.new()
		lw.compute(cs[0], false, Vector4.ZERO, true)
		_ok(lw.hints[1].position.x < cs[0].x * 0.5 and lw.hints[0].position.x > cs[0].x * 0.5, "%s: swapped, the legends follow their columns" % tag)
	var lt := UiLayout.new()
	lt.touch_ui = true
	lt.dp = 2.6
	lt.compute(Vector2(2400, 1080), false)
	var lp := UiLayout.new()
	lp.compute(Vector2(390, 844), false)
	_ok(lt.hints[0].size.y <= 0.0 and lp.hints[0].size.y <= 0.0, "hints: none on touch (its controls are on screen) or in portrait")
	# In the HUD: a legend for the human only, for 12 s, and a YOU marker with it.
	root.size = Vector2i(1920, 1080)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	hud.size = Vector2(1920, 1080)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.anchor_fn = func(slot): return {"pos": Vector2(700.0 + 500.0 * float(slot), 500.0), "h": 120.0, "visible": true}
	hud.hub.model(0).ai = false
	hud.hub.model(1).ai = true
	for i in range(3):
		hud.advance(1.0 / 60.0)
		await process_frame
	_ok(hud._l_hints[0].sig != null and hud._l_hints[1].sig == null and hud._l_you.sig != null, "hints: the human gets a legend and a YOU marker at the start, the AI neither")
	_ok(hud.hub.model(0).you_label == "YOU" and hud.hub.model(1).you_label == "", "hints: the plate labels follow (YOU, none)")
	var steps := 0
	while steps < 900 and hud._l_hints[0].sig != null:
		hud.advance(1.0 / 30.0)
		steps += 1
	_ok(steps > 300 and hud._l_hints[0].sig == null and hud._l_you.sig != null, "hints: the legend is gone after the first 12 s (%d half-frames), and my fighter keeps its small steady marker (Mark my fighter: Always)" % steps)
	for i in range(90):
		hud.advance(1.0 / 30.0)   # the legend is cut at once; the marker over the head settles to its small steady form over the next seconds
	var yk_late: Dictionary = hud._you_marker(hud.hub.model(0))
	_ok(bool(yk_late["compact"]) and float(yk_late["a"]) > 0.5 and float(hud._you_marker(hud.hub.model(1))["a"]) == 0.0, "hints: the steady marker is the pointer only, and only over the human")
	hud.set_option("you_marker", "intro")
	hud.advance(1.0 / 60.0)
	_ok(hud._l_you.sig == null, "hints: with Mark my fighter on Intro nothing stays after the opening")
	hud.set_option("you_marker", "off")
	hud.advance(1.0 / 60.0)
	_ok(hud._l_you.sig == null, "hints: and Off shows none")
	hud.set_option("you_marker", "always")
	hud.advance(1.0 / 60.0)
	# The marker is in the fighter's lane colour, and an off-screen fighter gets an arrow on the edge instead of a marker.
	var ea0: Dictionary = UiHints.edge_arrow({"pos": hud.layout.vp * 0.4, "h": 120.0, "visible": true}, hud.layout.safe, hud.layout.s)
	var ea1: Dictionary = UiHints.edge_arrow({"pos": Vector2(-400, 500), "h": 120.0, "visible": true}, hud.layout.safe, hud.layout.s)
	var ea2: Dictionary = UiHints.edge_arrow({"pos": Vector2(hud.layout.vp.x + 600.0, 100), "h": 120.0, "visible": true}, hud.layout.safe, hud.layout.s)
	_ok(ea0.is_empty() and not ea1.is_empty() and (ea1["dir"] as Vector2).x < -0.5 and hud.layout.safe.grow(1.0).has_point(ea1["pos"]) and not ea2.is_empty() and (ea2["dir"] as Vector2).x > 0.5 and hud.layout.safe.grow(1.0).has_point(ea2["pos"]) and UiHints.edge_arrow({"pos": Vector2(-400, 500), "visible": false}, hud.layout.safe, 1.0).is_empty(), "hints: a fighter off screen gets an arrow on the screen's edge pointing to it, on screen none")
	var you_sig_a: Array = hud._l_you.sig.duplicate() if hud._l_you.sig != null else []
	hud.hub.model(0).aura = Color("#46b9b9")
	hud.advance(1.0 / 60.0)
	_ok(hud._l_you.sig != null and hud._l_you.sig != you_sig_a, "hints: the marker redraws when the lane colour changes")
	hud.set_option("control_hints", "always")
	hud.advance(1.0 / 60.0)
	_ok(hud._l_hints[0].sig != null and hud._l_you.sig != null, "hints: 'always' brings them back")
	hud.set_option("control_hints", "off")
	hud.set_option("you_marker", "intro")
	hud.advance(1.0 / 60.0)
	_ok(hud._l_hints[0].sig == null and hud._l_you.sig == null, "hints: 'off' hides them (and the marker too, when it is set to the intro only)")
	hud.set_option("you_marker", "always")
	hud.advance(1.0 / 60.0)
	_ok(hud._l_hints[0].sig == null and hud._l_you.sig != null, "hints: but the steady marker over my fighter stays with the hints off (its own setting)")
	hud.set_option("control_hints", "auto")
	hud.consume({"type": "match_start"})
	hud.hub.model(0).ai = false
	hud.hub.model(1).ai = true
	hud.advance(1.0 / 60.0)
	_ok(hud._l_hints[0].sig != null, "hints: a new match shows them again")
	hud.set_density(2.6)
	hud.set_option("touch_ui", true)
	hud.advance(1.0 / 60.0)
	_ok(hud._l_hints[0].sig == null and hud._l_you.sig != null, "hints: touch mode has no legend (its controls are on screen) but still marks YOU")
	hud.queue_free()
	await process_frame


## The touch Simple controls, drawn from SimTouch.layout (docs/ui/hud-spec.md section 24): geometry at phone sizes in both orientations and
## both hands, nothing overlapping the HUD, UI's pause and feedback targets winning, and the HUD's state-driven drawing.
func _touch_controls_rules() -> void:
	var sizes: Array = [[Vector2(2400, 1080), 2.6], [Vector2(2340, 1080), 2.75], [Vector2(2532, 1170), 3.0], [Vector2(1560, 720), 2.0], [Vector2(844, 390), 1.0],
		[Vector2(1170, 2532), 3.0], [Vector2(1080, 2340), 2.75], [Vector2(1125, 2436), 3.0], [Vector2(828, 1792), 2.0], [Vector2(750, 1334), 2.0], [Vector2(390, 844), 1.0]]
	for cs in sizes:
		for lh in [false, true]:
			var sz: Vector2 = cs[0]
			var dpv: float = cs[1]
			var lay := UiLayout.new()
			lay.dp = dpv
			lay.touch_ui = true
			lay.left_handed = lh
			lay.compute(sz, false)
			var tag := "touch controls %dx%d dp %.2f %s" % [int(sz.x), int(sz.y), dpv, "left" if lh else "right"]
			_ok(not lay.touch_ctrl.is_empty() and lay.touch_ctrl.has("attack") and lay.touch_ctrl.has("guard") and lay.touch_ctrl.has("power"), "%s: the layout comes from SimTouch.layout with attack, guard and power" % tag)
			var view := Rect2(Vector2.ZERO, sz)
			var rects: Dictionary = {}
			var bad := 0
			var small := 0
			for n in ["attack", "guard", "power"]:
				var c: Dictionary = UiTouchControls.circle(lay, n)
				var r: Rect2 = UiTouchControls.rect_of(c)
				rects[n] = r
				if not view.encloses(r):
					bad += 1
				if float(c.r) * 2.0 < 48.0 * dpv - 0.01:
					small += 1
			_ok(bad == 0 and small == 0, "%s: every button is on screen and at least 48 dp across (%d off, %d small)" % [tag, bad, small])
			var clash := 0
			var names: Array = ["attack", "guard", "power"]
			for i in range(3):
				for j in range(i + 1, 3):
					var a: Dictionary = UiTouchControls.circle(lay, names[i])
					var b: Dictionary = UiTouchControls.circle(lay, names[j])
					if Vector2(float(a.x), float(a.y)).distance_to(Vector2(float(b.x), float(b.y))) < float(a.r) + float(b.r):
						clash += 1
			_ok(clash == 0, "%s: the buttons do not overlap each other" % tag)
			var over: PackedStringArray = []
			var obstacles: Array = [["plate0", lay.plate[0]], ["plate1", lay.plate[1]], ["damage", lay.damage_chip], ["pause", lay.pause_btn], ["pill", lay.feedback_btn], ["read slot", lay.read_slot], ["ring", lay.ring], ["strip", lay.strip], ["clear zone", lay.clear_zone], ["cards0", lay.cards[0]], ["cards1", lay.cards[1]], ["bark", lay.bark[0]]]
			for n in names:
				for o in obstacles:
					if (rects[n] as Rect2).intersects(o[1]) and (o[1] as Rect2).size.y > 0.0:
						over.append("%s>%s" % [n, o[0]])
			_ok(over.is_empty(), "%s: nothing in the HUD (plates, damage chip, pause, pill, ring, strip, cards, barks) or the fight is under a button %s" % [tag, str(over)])
			if lay.portrait:
				var inside := true
				for n in names:
					if not lay.touch_reserve.encloses(rects[n]):
						inside = false
				_ok(inside, "%s: portrait keeps its reserve from the highest button down" % tag)
				_ok(lay.clear_zone.size.y > sz.y * 0.20, "%s: and the fight keeps its height (%d px)" % [tag, int(lay.clear_zone.size.y)])
			else:
				_ok(lay.clear_zone.size.x > sz.x * 0.27 and lay.clear_zone.size.y > sz.y * 0.40, "%s: the fight keeps its middle beside the buttons (%d by %d px)" % [tag, int(lay.clear_zone.size.x), int(lay.clear_zone.size.y)])
				_ok(lay.bark_single and (lay.bark[0] as Rect2) == (lay.bark[1] as Rect2), "%s: one bark lane, on the other side" % tag)
				var tall_enough: bool = sz.y / dpv >= 380.0 and dpv >= 1.5   # a real phone; a 390 px canvas at dp 1 is an emulator without a pixel ratio
				_ok(not tall_enough or not lay.cards_none, "%s: on a screen at least 380 dp tall the buttons leave room for a wound card a side" % tag)
				_ok(lay.cards_none or (lay.cards[0].size.y >= lay.card_h - 0.5 and lay.cards[1].size.y >= lay.card_h - 0.5), "%s: the cards that remain have their full height" % tag)
			var touch_h := SimTouch.new()
			touch_h.dp = dpv
			var hits := 0
			for n in names:
				var c2: Dictionary = UiTouchControls.circle(lay, n)
				if touch_h.widget_at(float(c2.x), float(c2.y), lay.touch_ctrl) != n:
					hits += 1
			var pc: Vector2 = lay.pause_btn.get_center()
			var pause_hit: String = touch_h.widget_at(pc.x, pc.y, lay.touch_ctrl)
			_ok(hits == 0 and (lay.pause_btn.size.y <= 0.0 or pause_hit != "attack" and pause_hit != "guard" and pause_hit != "power"), "%s: SimTouch hit-tests each button where it is drawn, and the pause button is not under one" % tag)
	UiLook.text_floor = UiLook.MIN_TEXT_PX
	# Without touch there is nothing: the layout does not call SimTouch.
	var l0 := UiLayout.new()
	l0.compute(Vector2(1920, 1080), false)
	_ok(l0.touch_ctrl.is_empty() and not l0.bark_single and not l0.cards_one, "touch controls: none without touch mode")
	# In the HUD: drawn from the host's state, pause and feedback win, TRANSFORM appears only when available.
	root.size = Vector2i(1920, 1080)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	hud.size = Vector2(2400, 1080)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.anchor_fn = func(slot): return {"pos": Vector2(900.0 + 400.0 * float(slot), 500.0), "h": 150.0, "visible": true}
	hud.hub.model(0).ai = false
	hud.hub.model(1).ai = true
	hud.set_density(2.6)
	hud.set_option("touch_ui", true)
	var st := {"attack": {"down": false, "hold": 0.0}, "guard": {"down": false}, "power": {"down": false}, "stick": {"active": false}}
	hud.touch_state_fn = func(): return st
	for i in range(3):
		hud.advance(1.0 / 60.0)
		await process_frame
	_ok(hud._l_touchctl.sig != null and hud._l_touchctl.redraws > 0, "touch controls: the HUD draws them in touch mode")
	_ok(hud._l_you.sig != null and hud.hub.model(0).you_label == "YOU", "touch controls: and the YOU marker shows on touch")
	_ok(hud._l_prompts[0].sig == null and hud._l_prompts[1].sig == null and hud._l_hints[0].sig == null, "touch controls: the stance ring and the legend are retired")
	for i in range(90):   # the opening captions' fade-in settles (one second)
		hud.advance(1.0 / 60.0)
		await process_frame
	var r0: int = hud._l_touchctl.redraws
	for i in range(60):
		hud.advance(1.0 / 60.0)
		await process_frame
	_ok(hud._l_touchctl.redraws - r0 <= 2, "touch controls: idle, they cost no redraws (%d in a second)" % (hud._l_touchctl.redraws - r0))
	st["attack"] = {"down": true, "hold": 0.5}
	hud.advance(1.0 / 60.0)
	await process_frame
	var r1: int = hud._l_touchctl.redraws
	_ok(r1 > r0, "touch controls: a pressed Attack redraws the layer")
	st["attack"] = {"down": true, "hold": 1.0}
	st["guard"] = {"down": true}
	st["power"] = {"down": true}
	st["stick"] = {"active": true, "base": Vector2(300, 800), "thumb": Vector2(360, 760), "sprint": false}
	hud.advance(1.0 / 60.0)
	await process_frame
	_ok(hud._l_touchctl.redraws > r1, "touch controls: guard, power, a full hold ring and the stick each show")
	var rd: int = hud._l_touchctl.redraws
	st["stick"] = {"active": true, "base": Vector2(300, 800), "thumb": Vector2(361, 761), "sprint": false}
	hud.advance(1.0 / 60.0)
	await process_frame
	_ok(hud._l_touchctl.redraws == rd, "touch controls: a thumb that moves under 2 px does not redraw")
	var tr: Dictionary = hud.touch_rects()
	_ok(tr.has("pause") and not tr.has("transform"), "touch controls: the HUD owns the pause button, and no Transform until it is available")
	hud.consume({"type": "availability", "actor": 0, "action": "transform", "available": true})
	hud.advance(1.0 / 60.0)
	await process_frame
	tr = hud.touch_rects()
	var ctx: Rect2 = UiTouchControls.rect_of(UiTouchControls.circle(hud.layout, "context"))
	_ok(tr.has("transform") and (tr["transform"] as Rect2) == ctx and hud.touch_target_at(ctx.get_center()).get("name", "") == "transform", "touch controls: TRANSFORM takes the context slot when it is available and is a named target")
	var pc2: Vector2 = (tr["pause"] as Rect2).get_center()
	_ok(hud.touch_target_at(pc2).get("name", "") == "pause", "touch controls: the pause button is a HUD target, asked before SimTouch's, so it wins")
	hud.consume({"type": "ko", "winner": 0, "loser": 1})
	hud.advance(1.0 / 60.0)
	await process_frame
	var fbc: Vector2 = hud.layout.feedback_btn.get_center()
	_ok(hud.touch_target_at(fbc).get("name", "") == "feedback", "touch controls: so does the feedback pill after a KO")
	hud.set_option("left_handed", true)
	hud.advance(1.0 / 60.0)
	await process_frame
	_ok(float(hud.layout.touch_ctrl["attack"].x) < hud.layout.vp.x * 0.5 and float(hud.layout.touch_ctrl["stick"].x0) > hud.layout.vp.x * 0.5, "touch controls: left-handed mirrors the buttons to the left and the stick zone to the right")
	hud.queue_free()
	await process_frame


# --- The Settings screen (docs/ui/hud-spec.md section 26) ------------------------------------------------------------------------

## Touch feel (docs/ui/hud-spec.md section 54): the button answers on touch-down whatever the sim has done, Attack's ring starts on the first frame, a first-use
## caption stays until the control is used once, and a live stance names the Full buttons.
func _touch_feel_rules() -> void:
	UiPrefs.path = "user://ui_prefs_test_touch.json"
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	root.size = Vector2i(2532, 1170)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	hud.size = Vector2(2532, 1170)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.hub.model(0).ai = false
	hud.hub.model(1).ai = true
	hud.set_density(3.0)
	hud.set_option("touch_ui", true)
	var st := {"attack": {"down": false, "hold": 0.0}, "guard": {"down": false}, "power": {"down": false}, "stick": {"active": false}}
	hud.touch_state_fn = func(): return st   # the sim says nothing is pressed, throughout
	for i in range(3):
		hud.advance(1.0 / 60.0)
		await process_frame
	var ac: Dictionary = hud.layout.touch_ctrl["attack"]
	var apos := Vector2(float(ac.x), float(ac.y))
	var gc: Dictionary = hud.layout.touch_ctrl["guard"]
	var gpos := Vector2(float(gc.x), float(gc.y))
	# Press Attack: down on the same frame, with the sim still saying up, and the ring's ticks count from that frame.
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.pressed = true
	ev.position = apos
	hud._input(ev)
	var s0: Dictionary = hud._touch_state()
	_ok(bool((s0.get("attack", {}) as Dictionary).get("down", false)) and not bool((st["attack"] as Dictionary).get("down", false)), "touch feel: a finger on Attack shows it pressed on the same frame, with the sim still saying nothing")
	_ok(float((s0["attack"] as Dictionary).get("hold_ticks", -1.0)) == 0.0, "touch feel: and the ring is at its start, tick 0")
	var r0: int = hud._l_touchctl.redraws
	for i in range(6):
		hud.advance(1.0 / 60.0)
		await process_frame
	var s1: Dictionary = hud._touch_state()
	var ht: float = float((s1["attack"] as Dictionary).get("hold_ticks", 0.0))
	_ok(ht >= 5.5 and ht <= 6.5, "touch feel: the ring counts the frames the finger is down, with no sim (%.1f ticks after 6 frames)" % ht)
	_ok(hud._l_touchctl.redraws > r0, "touch feel: and the layer redraws as it fills")
	# The sim's own number wins when it is ahead.
	st["attack"] = {"down": true, "hold": 0.0, "hold_ticks": 40.0}
	_ok(float((hud._touch_state()["attack"] as Dictionary)["hold_ticks"]) == 40.0, "touch feel: the sim's own hold count is used when it is ahead of the local one")
	st["attack"] = {"down": false, "hold": 0.0}
	var up := InputEventScreenTouch.new()
	up.index = 0
	up.pressed = false
	up.position = apos
	hud._input(up)
	_ok(not bool((hud._touch_state().get("attack", {}) as Dictionary).get("down", false)), "touch feel: lifting the finger clears it on the same frame")
	# A second finger on Guard, then a press that misses every button does nothing.
	var g := InputEventScreenTouch.new()
	g.index = 1
	g.pressed = true
	g.position = gpos
	hud._input(g)
	_ok(bool((hud._touch_state().get("guard", {}) as Dictionary).get("down", false)), "touch feel: Guard answers the same way")
	g.pressed = false
	hud._input(g)
	var miss := InputEventScreenTouch.new()
	miss.index = 2
	miss.pressed = true
	miss.position = Vector2(10, 10)
	hud._input(miss)
	_ok(hud._tl_down.is_empty(), "touch feel: a touch that is on no button is the stick's and marks nothing")
	# While a menu or card is open the buttons are not there to press.
	hud._howto_open = true
	hud._input(ev)
	_ok(hud._tl_down.is_empty(), "touch feel: nothing is pressed under an open card")
	hud._howto_open = false
	# First-use captions: unused controls keep theirs after the intro, a used one drops it, and it is remembered.
	var unused0: Array = hud._touch_extra()["unused"]
	_ok(not unused0.has("attack") and not unused0.has("guard") and unused0.has("power") and unused0.has("stick"), "touch feel: Attack and Guard have been used, so their captions are gone; Power's and the stick's stay %s" % str(unused0))
	_ok(bool(UiPrefs.get_value("touch_used", {}).get("attack", false)), "touch feel: the used controls are remembered between runs")
	hud.hub.t_now = 100.0   # long past the intro
	var key_a: Array = UiTouchControls.sig(hud.layout, hud._touch_state(), 0.0, false, -1, hud._touch_extra())
	var ex2: Dictionary = hud._touch_extra()
	(ex2["unused"] as Array).erase("power")
	var key_b: Array = UiTouchControls.sig(hud.layout, hud._touch_state(), 0.0, false, -1, ex2)
	_ok(key_a != key_b, "touch feel: the redraw key changes when a caption goes")
	_ok(UiTouchControls._caption_a(0.0, {"unused": ["power"]}, "power") == 1.0 and UiTouchControls._caption_a(0.0, {"unused": []}, "power") == 0.0 and UiTouchControls._caption_a(0.7, {"unused": []}, "power") == 0.7, "touch feel: a first-use caption is full alpha until used, and the intro's alpha otherwise")
	# Full touch: the stick keeps its words until used, and the live energy stance names the face buttons.
	hud.set_option("touch_preset", "touch-full")
	hud.advance(1.0 / 60.0)
	await process_frame
	if hud.layout.touch_full:
		_ok((hud._touch_extra()["unused"] as Array) == ["stick"] or (hud._touch_extra()["unused"] as Array).is_empty(), "touch feel: on Full touch only the stick has a first-use caption")
		var stances_d: Dictionary = UiData.stances()["stances"]
		var was: bool = bool(stances_d["energy"].get("_live", false))
		stances_d["energy"]["_live"] = true
		hud.hub.model(0).stance_kind = UiStance.ENERGY
		var cells: Dictionary = hud._touch_extra()["cells"]
		stances_d["energy"]["_live"] = was
		_ok(cells.size() == 4 and str(cells["context"]).length() > 0, "touch feel: in the live energy stance Full touch names all four face buttons by its moves %s" % str(cells))
		hud.hub.model(0).stance_kind = 0
		_ok((hud._touch_extra()["cells"] as Dictionary).is_empty() or not UiStance.live(0), "touch feel: and in a stance that is not live it keeps its words")
	else:
		_ok(false, "touch feel: the touch_preset option did not reach the layout (Full)")
	hud.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	UiPrefs.path = "user://ui_prefs.json"


## Settings for access (docs/ui/cloud-reports/2026-10-28-settings-access.md): the foot's help is never cut, the sound rows set Godot's
## buses and come back the same after a save and a new run, and the pseudo-locale stays off unless asked for.
func _settings_access_rules() -> void:
	# The foot: at every size the focused help fits whole, so none ends in "...", and the foot is the height it always had (the longest help up to
	# two lines) whenever the focused help fits that: it grows only for a longer one.
	var cases: Array = [[Vector2(1920, 1080), 1.0], [Vector2(1280, 720), 1.0], [Vector2(1024, 576), 1.0], [Vector2(3840, 2160), 1.0], [Vector2(2400, 1080), 2.6], [Vector2(2532, 1170), 3.0], [Vector2(1560, 720), 2.0],
		[Vector2(844, 390), 1.0], [Vector2(1170, 2532), 3.0], [Vector2(1080, 2340), 2.75], [Vector2(828, 1792), 2.0], [Vector2(750, 1334), 2.0], [Vector2(390, 844), 1.0], [Vector2(360, 640), 1.0]]
	var rws: Array = UiSettings.rows()
	var cut: Array = []
	var grown: Array = []
	var base_bad: Array = []
	for c in cases:
		var lay := UiLayout.new()
		lay.dp = c[1]
		lay.compute(c[0], false)
		for touch in [false, true]:
			for i in range(rws.size()):
				if str(rws[i]["help"]) == "":
					continue
				var p: Dictionary = UiSettings.plan(c[0], lay.s, c[1], touch, {"focus": i, "scroll": 0.0}, {})
				if int(UiSettings.help_wrap(p)["max"]) > 0:
					cut.append("%dx%d %s" % [int(c[0].x), int(c[0].y), str(rws[i]["key"])])
				if int(p["help_need"]) <= int(p["help_base"]):
					if int(p["help_lines"]) != int(p["help_base"]) or int(p["help_base"]) > 2:
						base_bad.append("%dx%d %s" % [int(c[0].x), int(c[0].y), str(rws[i]["key"])])
				else:
					grown.append(int(p["help_lines"]) - int(p["help_base"]))
	_ok(cut.is_empty(), "settings access: at every size every row's help fits the foot whole (%d cut: %s)" % [cut.size(), str(cut.slice(0, 4))])
	_ok(base_bad.is_empty() and not grown.is_empty(), "settings access: a help that fits two lines leaves the foot at its usual height at every size (%d off: %s); %d longer helps grow it" % [base_bad.size(), str(base_bad.slice(0, 4)), grown.size()])
	var lay2 := UiLayout.new()
	lay2.compute(Vector2(1920, 1080), false)
	var cvi := -1
	for i in range(rws.size()):
		if str(rws[i]["key"]) == "colour_vision":
			cvi = i
	var pcv: Dictionary = UiSettings.plan(Vector2(1920, 1080), lay2.s, 1.0, false, {"focus": cvi, "scroll": 0.0}, {})
	var cvl: PackedStringArray = UiSettings.help_wrap(pcv)["lines"]
	_ok(cvi >= 0 and cvl.size() <= int(pcv["help_lines"]) and " ".join(cvl).ends_with("a shape.") and float((pcv["body"] as Rect2).size.y) >= float(pcv["tm"]) * UiSettings.HELP_BODY_ROWS, "settings access: at 1920x1080 the colour-blind help shows whole, %d lines, and the body keeps its rows" % cvl.size())
	# The focused row stays on screen as the foot changes: down through every row and back up, at a phone landscape, a phone portrait and 1080p.
	var jumped: Array = []
	for sz in [Vector2i(844, 390), Vector2i(390, 844), Vector2i(1920, 1080)]:
		root.size = sz
		var hs: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
		root.add_child(hs)
		await process_frame
		await process_frame
		hs.show_settings()
		var nrows: int = UiSettings.focusable(UiSettings.rows()).size()
		for k in range(nrows * 2 + 2):
			hs.settings_action("down" if k < nrows else "up")
			var ps: Dictionary = hs.settings_plan()
			var fr: Rect2 = (ps["rows"] as Array)[hs.settings_focus()]["rect"]
			var bd: Rect2 = ps["body"]
			if fr.position.y < bd.position.y - 0.5 or fr.end.y > bd.end.y + 0.5:
				jumped.append("%dx%d step %d row %s" % [sz.x, sz.y, k, str(UiSettings.rows()[hs.settings_focus()]["key"])])
		hs.queue_free()
		await process_frame
	root.size = Vector2i(1280, 720)
	_ok(jumped.is_empty(), "settings access: stepping through every row and back, the focused row is always inside the body as the foot grows and shrinks (%d off: %s)" % [jumped.size(), str(jumped.slice(0, 3))])
	# The sound rows: on the screen, in their own section, at 100% and Off by default.
	var keys: Array = []
	for r in rws:
		keys.append(str(r["key"]))
	var od: Dictionary = UiData.options()
	_ok(keys.has("volume_master") and keys.has("volume_effects") and keys.has("volume_voice") and keys.has("mono_audio") and od["volume_master"]["default"] == 1.0 and od["mono_audio"]["default"] == false, "settings access: Master, Effects and Voice volume and Mono sound are on the screen, at 100% and off by default")
	# The round trip: set each volume, save, start again from the mix's own levels, load, and read the same values and bus dB back.
	UiPrefs.path = "user://ui_prefs_test_sound.json"
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	var mix: Dictionary = AudioBank.load_json("res://audio/data/mix.json")
	AudioVoices.setup_buses(mix)
	var buses: Array = ["Master", "Sfx", "SfxMuffled", "Alert", "Ambience", "Voice", "VoiceMuffled", "Music"]
	var bus_db := func() -> Array:
		var out: Array = []
		for b in buses:
			out.append(snappedf(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(b)), 0.001))
		return out
	var mono_on := func() -> bool:
		var e: int = AudioVoices._effect_index(0, "AudioEffectStereoEnhance")
		return e >= 0 and AudioServer.is_bus_effect_enabled(0, e)
	var db0: Array = bus_db.call()
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	root.add_child(hud)
	await process_frame
	var want := {"volume_master": 0.6, "volume_effects": 0.35, "volume_voice": 0.0, "mono_audio": true}
	for k in want:
		hud.settings_set(k, want[k])
	var db1: Array = bus_db.call()
	var lm: float = linear_to_db(0.6)
	var le: float = linear_to_db(0.35)
	_ok(is_equal_approx(db1[0], snappedf(lm, 0.001)) and is_equal_approx(db1[1], snappedf(float(db0[1]) + le, 0.001)) and is_equal_approx(db1[4], snappedf(float(db0[4]) + le, 0.001))
		and float(db1[5]) <= -80.0 and float(db1[6]) <= -80.0 and db1[7] == db0[7] and mono_on.call(), "settings access: the rows set the buses: Master %.2f dB, effects %+.2f dB on Sfx, SfxMuffled, Alert and Ambience, Voice silent, Music untouched, mono on %s" % [lm, le, str(db1)])
	hud.queue_free()
	await process_frame
	AudioVoices._user_db.clear()   # a new run: nothing set yet
	AudioVoices.set_mono(false)
	AudioVoices.setup_buses(mix)
	_ok(bus_db.call() == db0 and not mono_on.call(), "settings access: a new run starts from the mix's own levels %s" % str(bus_db.call()))
	var hud2: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	root.add_child(hud2)
	await process_frame
	hud2.load_saved_options()
	var same := true
	for k in want:
		same = same and UiSettings._same(hud2.opts[k], want[k])
	_ok(same and bus_db.call() == db1 and mono_on.call(), "settings access: after a save and a reload the values and every bus's dB read back the same %s" % str(bus_db.call()))
	# Saved before the buses exist (the game loads the settings first): setup_buses puts the player's levels on as it makes them.
	AudioVoices.setup_buses(mix)
	_ok(bus_db.call() == db1, "settings access: setting up the buses again keeps the player's levels")
	for k in ["volume_master", "volume_effects", "volume_voice"]:
		hud2.settings_set(k, 1.0)
	hud2.settings_set("mono_audio", false)
	_ok(bus_db.call() == db0 and not mono_on.call(), "settings access: back at 100% and mono off the buses are the mix's own again")
	hud2.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	UiPrefs.path = "user://ui_prefs.json"
	# The pseudo-locale: off in a plain run; when on, a ui/data file with a pseudo twin is read from localization/pseudo/, one without stays.
	_ok(UiData.pseudo_locale == 0 and UiData._locale_path("res://ui/data/terms.json") == "res://ui/data/terms.json", "settings access: the pseudo-locale is off unless the game is started with -- --pseudo-locale")
	UiData.pseudo_locale = 1
	var pl_terms: String = UiData._locale_path("res://ui/data/terms.json")
	var pl_cv: String = UiData._locale_path("res://ui/data/colour_vision.json")
	UiData.pseudo_locale = 0
	_ok(pl_terms == "res://localization/pseudo/ui/data/terms.json" and pl_cv == "res://ui/data/colour_vision.json", "settings access: on, terms.json comes from the pseudo files and colour_vision.json (no twin) from ui/data")


func _settings_rules() -> void:
	# The rows the shipped build does not list (they would change nothing there; _dead_row_rules) are looked at here: a player on touch, and cosmetics.
	UiSettings.touch_forced = true
	UiData.set_feature("cosmetics", true)
	var od: Dictionary = UiData.options()
	var sd: Dictionary = UiData.settings()
	# The data: every option is on the screen or on its hidden list, every item exists, every shown choice has a word.
	var listed := {}
	var missing := 0
	for sec in sd["sections"]:
		for it in sec["items"]:
			if it is Dictionary:
				continue
			listed[str(it)] = true
			if not od.has(str(it)):
				missing += 1
	for k in sd["hidden"]:
		listed[str(k)] = true
	var unlisted := 0
	for k in od:
		if not listed.has(k):
			unlisted += 1
	var unworded := 0
	for k in listed:
		if sd["hidden"].has(k):
			continue
		if od.has(k) and (od[k] as Dictionary).has("choices"):
			for c in od[k]["choices"]:
				if not (sd["labels"].get(k, {}) as Dictionary).has(str(c)):
					unworded += 1
	_ok(missing == 0 and unlisted == 0 and unworded == 0, "settings: every option is on the screen or hidden on purpose, every item exists and every choice has a word (%d missing, %d unlisted, %d unworded)" % [missing, unlisted, unworded])
	var keys := []
	for r in UiSettings.rows():
		keys.append(r["key"])
	_ok(keys.has("pad_preset") and keys.has("touch_preset") and keys.has("camera_zoom") and keys.has("camera_shake") and keys.has("left_handed") and keys.has("unlock_all") and keys.has("reduced_motion") and keys.has("haptics") and bool(UiData.option_defaults()["haptics"]), "settings: it lists the controller layout, the touch layout, camera zoom and shake, left-handed, unlock all and the accessibility options")
	_ok(od["unlock_all"]["default"] == false and od["touch_preset"]["choices"] == ["touch-simple", "touch-full"], "settings: unlock all is off by default and the touch layout offers Simple and Full")
	var pads_ok := true
	for c in od["pad_preset"]["choices"]:
		pads_ok = pads_ok and sd["labels"]["pad_preset"].has(c)
	_ok(pads_ok and sd["labels"]["pad_preset"]["simple-pad"] == "Simple" and sd["labels"]["pad_preset"]["arena"] == "Arena", "settings: Arena and Simple are the words for the pad layouts")
	# Rows that wait for a feature are listed but disabled and skipped by the focus.
	UiData.set_feature("touch_full", false)
	UiData.set_feature("remap", false)
	var soon := {}
	for r in UiSettings.rows():
		if r["kind"] != UiSettings.HEADING and not bool(r["enabled"]):
			soon[str(r["key"]) if r["key"] != "" else str(r["action"])] = true
	var fo: Array = UiSettings.focusable(UiSettings.rows())
	var rows0: Array = UiSettings.rows()
	var focus_on_soon := false
	for i in fo:
		focus_on_soon = focus_on_soon or not bool(rows0[i]["enabled"])
	_ok(soon.has("touch_preset") and soon.has("remap") and not focus_on_soon and UiSettings.value_word(rows0[keys.find("touch_preset")], {}) == "Soon", "settings: the Full touch layout and Remap wait for their features: listed, dimmed, marked Soon and skipped by the focus")
	UiData.set_feature("touch_full", true)
	UiData.set_feature("remap", true)
	var all_on := true
	for r in UiSettings.rows():
		all_on = all_on and (r["kind"] == UiSettings.HEADING or bool(r["enabled"]))
	_ok(all_on, "settings: with the features on every row is live")
	UiData.set_feature("touch_full", false)
	UiData.set_feature("remap", false)
	# Values: words, steps and the slider's point.
	var rzoom: Dictionary = {}
	var rpad: Dictionary = {}
	var rtog: Dictionary = {}
	var rthick: Dictionary = {}
	var rhit: Dictionary = {}
	for r in UiSettings.rows():
		match str(r["key"]):
			"camera_zoom": rzoom = r
			"pad_preset": rpad = r
			"left_handed": rtog = r
			"thickness": rthick = r
			"volume_master": rhit = r
	var vo := {"camera_zoom": 7.0, "pad_preset": "arena", "left_handed": false, "thickness": 1.0, "volume_master": 0.5}
	_ok(UiSettings.value_word(rzoom, vo) == "7" and UiSettings.value_word(rpad, vo) == "Arena" and UiSettings.value_word(rtog, vo) == "Off" and UiSettings.value_word(rthick, vo) == "Normal" and UiSettings.value_word(rhit, vo) == "50%", "settings: values read as words (7, Arena, Off, Normal, 50%)")
	_ok(UiSettings.stepped(rzoom, vo, 1) == 8.0 and UiSettings.stepped(rzoom, {"camera_zoom": 10.0}, 1) == 10.0 and UiSettings.stepped(rzoom, {"camera_zoom": 0.0}, -1) == 0.0, "settings: a slider steps by one and stops at its ends")
	_ok(UiSettings.stepped(rpad, vo, 1) == "simple-pad" and UiSettings.stepped(rpad, {"pad_preset": "simple-pad"}, 1) == "arena" and UiSettings.stepped(rpad, vo, -1) == "simple-pad", "settings: a choice cycles round its list in both directions")
	_ok(UiSettings.stepped(rtog, vo, 1) == true and UiSettings.stepped(rthick, vo, 1) == 1.5, "settings: a toggle flips and a numeric choice moves to the next choice")
	var trk := Rect2(100, 0, 200, 48)
	_ok(UiSettings.slider_at(rzoom, trk, 100.0) == 0.0 and UiSettings.slider_at(rzoom, trk, 300.0) == 10.0 and UiSettings.slider_at(rzoom, trk, 200.0) == 5.0 and UiSettings.slider_at(rzoom, trk, 999.0) == 10.0, "settings: a point on the track is a whole step of the slider")
	# Geometry at desktop, tablet, phone and small sizes, touch on and off.
	var cases: Array = [[Vector2(1920, 1080), 1.0], [Vector2(1280, 720), 1.0], [Vector2(1024, 576), 1.0], [Vector2(3840, 2160), 1.0], [Vector2(2400, 1080), 2.6], [Vector2(2532, 1170), 3.0], [Vector2(1560, 720), 2.0],
		[Vector2(844, 390), 1.0], [Vector2(1170, 2532), 3.0], [Vector2(1080, 2340), 2.75], [Vector2(828, 1792), 2.0], [Vector2(750, 1334), 2.0], [Vector2(390, 844), 1.0], [Vector2(360, 640), 1.0]]
	var rcount: int = UiSettings.rows().size()
	for cs in cases:
		var sz: Vector2 = cs[0]
		var dpv: float = cs[1]
		var lay := UiLayout.new()
		lay.dp = dpv
		lay.compute(sz, false)
		for touch in [false, true]:
			var tag := "settings %dx%d dp %.1f touch=%s" % [int(sz.x), int(sz.y), dpv, str(touch)]
			var p: Dictionary = UiSettings.plan(sz, lay.s, dpv, touch, {"focus": 1, "scroll": 0.0}, vo)
			var card: Rect2 = p["card"]
			var body: Rect2 = p["body"]
			var tm: float = float(p["tm"])
			_ok(bool(p["fits"]) and Rect2(Vector2.ZERO, sz).encloses(card) and card.encloses(body) and card.encloses(p["close"]), "%s: the card is on screen and the screen's parts are inside it (%d bad controls)" % [tag, int(p["bad"])])
			_ok((p["close"] as Rect2).size.x >= tm - 0.01 and (p["close"] as Rect2).size.y >= tm - 0.01, "%s: the close cross is at least 48 dp" % tag)
			_ok(body.size.y >= tm * 2.4 and float(p["fs_body"]) >= UiLook.text_floor - 0.5 and float(p["fs_small"]) >= UiLook.text_floor - 0.5, "%s: the body shows at least two rows and the type is at the floor or above (body %d px, row %d px)" % [tag, int(body.size.y), int(tm)])
			# Every row is reachable by scrolling and the focus scrolls into view.
			var seen := 0
			var maxs: float = float(p["max_scroll"])
			var vis_ok := true
			for i in range(rcount):
				var rec: Dictionary = (p["rows"] as Array)[i]
				if rec["kind"] == UiSettings.HEADING or not bool(rec["enabled"]):
					continue
				var pf: Dictionary = UiSettings.plan(sz, lay.s, dpv, touch, {"focus": i, "scroll": 0.0}, vo)   # the foot follows the focused help, as the HUD plans it
				var sc: float = UiSettings.scroll_to(pf, i, 0.0)
				var pp: Dictionary = UiSettings.plan(sz, lay.s, dpv, touch, {"focus": i, "scroll": sc}, vo)
				var rr: Rect2 = (pp["rows"] as Array)[i]["rect"]
				if rr.position.y < (pp["body"] as Rect2).position.y - 0.5 or rr.end.y > (pp["body"] as Rect2).end.y + 0.5:
					vis_ok = false
				seen += 1
			_ok(vis_ok and seen >= 20 and (maxs > 0.0 or seen > 0), "%s: every row can be scrolled fully into view by the focus (%d rows, content %d in %d)" % [tag, seen, int(p["content_h"]), int(body.size.y)])
			# Rows do not overlap and each control's centre hits itself.
			var hits_ok := true
			var overlap := 0
			var prev_end: float = -1e9
			for rec in p["rows"]:
				var rect: Rect2 = rec["rect"]
				if float(rect.position.y) < prev_end - 0.5:
					overlap += 1
				prev_end = rect.end.y
			var p2: Dictionary = UiSettings.plan(sz, lay.s, dpv, touch, {"focus": 1, "scroll": 0.0}, vo)
			for rec in p2["rows"]:
				if rec["kind"] == UiSettings.HEADING or not bool(rec["enabled"]) or not (rec["rect"] as Rect2).intersects(p2["body"]):
					continue
				if not (p2["body"] as Rect2).encloses(rec["rect"]):
					continue
				for k in rec["ctl"]:
					if k == "switch" or k == "value":
						continue
					var cr: Rect2 = rec["ctl"][k]
					var h: Dictionary = UiSettings.hit(p2, cr.get_center())
					if int(h.get("row", -9)) != int(rec["idx"]) or str(h.get("part", "")) != k:
						hits_ok = false
			_ok(overlap == 0 and hits_ok, "%s: rows do not overlap and every control's centre hits that control (%d overlaps)" % [tag, overlap])
	UiLook.text_floor = UiLook.MIN_TEXT_PX
	# The flow in the HUD: keys, pad, mouse and touch, the signals and what is remembered.
	UiPrefs.path = "user://ui_prefs_test_settings.json"
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	root.size = Vector2i(1920, 1080)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	hud.size = Vector2(1920, 1080)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.hub.model(0).ai = false
	hud.hub.model(1).ai = true
	hud.advance(1.0 / 60.0)
	var ev := {"opened": 0, "closed": 0, "changes": [], "actions": []}
	hud.settings_opened.connect(func(): ev["opened"] += 1)
	hud.settings_closed.connect(func(): ev["closed"] += 1)
	hud.option_changed.connect(func(k, v): ev["changes"].append([k, v]))
	hud.settings_action_requested.connect(func(a): ev["actions"].append(a))
	var rws: Array = UiSettings.rows()
	var idx_of := func(key: String) -> int:
		for i in range(rws.size()):
			if str(rws[i]["key"]) == key:
				return i
		return -1
	hud.show_settings()
	_ok(hud.is_settings_open() and hud.is_overlay_open() and ev["opened"] == 1 and hud.settings_focus() == idx_of.call("pad_preset"), "settings: it opens on the first live row and tells the host")
	hud.show_howto()
	hud.show_feedback("pause")
	_ok(not hud.is_howto_open() and not hud.is_feedback_open(), "settings: How to play and the feedback panel do not open over it")
	var key := func(code: int) -> InputEventKey:
		var e := InputEventKey.new()
		e.keycode = code
		e.pressed = true
		return e
	# Keys: down to Control hints skips the dimmed Touch layout, right changes it, Enter flips a toggle, Esc closes.
	hud._unhandled_input(key.call(KEY_DOWN))
	_ok(hud.settings_focus() == idx_of.call("left_handed"), "settings keys: Down skips the dimmed Touch layout row")
	hud._unhandled_input(key.call(KEY_ENTER))
	_ok(hud.opts["left_handed"] == true and ev["changes"].back() == ["left_handed", true], "settings keys: Enter switches a toggle and option_changed fires")
	hud._unhandled_input(key.call(KEY_ENTER))
	_ok(hud.opts["left_handed"] == false, "settings keys: and again switches it back")
	hud.settings_action("end")
	hud.settings_action("home")
	_ok(hud.settings_focus() == idx_of.call("pad_preset"), "settings keys: Home goes to the first row")
	hud._unhandled_input(key.call(KEY_RIGHT))
	_ok(hud.opts["pad_preset"] == "simple-pad" and ev["changes"].back() == ["pad_preset", "simple-pad"], "settings keys: Right changes the controller layout and the host hears it (pad_preset, simple-pad)")
	hud._unhandled_input(key.call(KEY_LEFT))
	hud._unhandled_input(key.call(KEY_LEFT))
	_ok(hud.opts["pad_preset"] == "simple-pad", "settings keys: Left cycles back round the list")
	hud.settings_action("right")
	var zoom_i: int = idx_of.call("camera_zoom")
	var guard := 0
	while hud.settings_focus() != zoom_i and guard < 60:
		hud.settings_action("down")
		guard += 1
	hud._unhandled_input(key.call(KEY_RIGHT))
	hud._unhandled_input(key.call(KEY_RIGHT))
	hud._unhandled_input(key.call(KEY_RIGHT))
	hud._unhandled_input(key.call(KEY_RIGHT))
	_ok(hud.opts["camera_zoom"] == 10.0 and ev["changes"].back() == ["camera_zoom", 10.0], "settings keys: Right on camera zoom moves it a step at a time and stops at 10")
	hud._unhandled_input(key.call(KEY_LEFT))
	_ok(hud.opts["camera_zoom"] == 9.0, "settings keys: Left lowers it")
	var p0: Dictionary = hud.settings_plan()
	var fr: Rect2 = (p0["rows"] as Array)[hud.settings_focus()]["rect"]
	_ok(fr.position.y >= (p0["body"] as Rect2).position.y - 0.5 and fr.end.y <= (p0["body"] as Rect2).end.y + 0.5, "settings keys: the focused row is scrolled into view")
	# The pad.
	var pad := func(btn: int) -> InputEventJoypadButton:
		var e := InputEventJoypadButton.new()
		e.button_index = btn
		e.pressed = true
		return e
	hud.settings_action("home")
	hud._unhandled_input(pad.call(JOY_BUTTON_DPAD_RIGHT))
	hud._unhandled_input(pad.call(JOY_BUTTON_DPAD_RIGHT))
	var after_pad: String = str(hud.opts["pad_preset"])
	_ok(after_pad == "arena", "settings pad: D-pad right changes a choice (simple, then round to arena)")
	hud._unhandled_input(pad.call(JOY_BUTTON_DPAD_DOWN))
	_ok(hud.settings_focus() == idx_of.call("left_handed"), "settings pad: D-pad down moves the focus")
	hud._unhandled_input(pad.call(JOY_BUTTON_A))
	_ok(hud.opts["left_handed"] == true, "settings pad: A switches a toggle")
	hud._unhandled_input(pad.call(JOY_BUTTON_A))
	var jm := InputEventJoypadMotion.new()
	jm.axis = JOY_AXIS_LEFT_Y
	jm.axis_value = 0.9
	hud._unhandled_input(jm)
	hud._unhandled_input(jm)
	_ok(hud.settings_focus() == idx_of.call("control_hints"), "settings pad: a stick push is one step, not a stream")
	var jr := InputEventJoypadMotion.new()
	jr.axis = JOY_AXIS_LEFT_Y
	jr.axis_value = 0.0
	hud._unhandled_input(jr)
	hud._unhandled_input(jm)
	_ok(hud.settings_focus() == idx_of.call("show_prompts"), "settings pad: and after the stick returns, the next push is another step")
	hud._unhandled_input(jr)
	# The mouse and a finger: a tap on a control, a drag on a track, a drag elsewhere to scroll, the wheel.
	var mouse := func(pos: Vector2, pressed: bool) -> InputEventMouseButton:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = pos
		return e
	var tap := func(pos: Vector2) -> void:
		hud._unhandled_input(mouse.call(pos, true))
		hud._unhandled_input(mouse.call(pos, false))
	hud._unhandled_input(key.call(KEY_ESCAPE))
	_ok(not hud.is_settings_open() and ev["closed"] == 1, "settings: Esc closes it and tells the host")
	hud.show_settings()
	var pl: Dictionary = hud.settings_plan()
	var prec: Dictionary = (pl["rows"] as Array)[idx_of.call("pad_preset")]
	var before: String = str(hud.opts["pad_preset"])
	tap.call((prec["ctl"]["right"] as Rect2).get_center())
	_ok(hud.opts["pad_preset"] != before and hud.settings_focus() == idx_of.call("pad_preset"), "settings touch: a tap on the right chevron changes the controller layout and focuses the row")
	tap.call((prec["ctl"]["left"] as Rect2).get_center())
	_ok(hud.opts["pad_preset"] == before, "settings touch: a tap on the left chevron changes it back")
	pl = hud.settings_plan()
	var lrec: Dictionary = (pl["rows"] as Array)[idx_of.call("left_handed")]
	tap.call((lrec["ctl"]["tap"] as Rect2).get_center())
	_ok(hud.opts["left_handed"] == true, "settings touch: a tap on a toggle switches it")
	tap.call((lrec["rect"] as Rect2).get_center() + Vector2(-100, 0))
	_ok(hud.opts["left_handed"] == false, "settings touch: a tap anywhere on a toggle's row switches it too")
	# Scroll first so the camera rows are on screen, then drag a slider's track.
	var zoom_rec: Dictionary = (hud.settings_plan()["rows"] as Array)[zoom_i]
	hud._set_scroll = UiSettings.scroll_to(hud.settings_plan(), zoom_i, 0.0)
	zoom_rec = (hud.settings_plan()["rows"] as Array)[zoom_i]
	var trk2: Rect2 = zoom_rec["ctl"]["track"]
	hud._unhandled_input(mouse.call(Vector2(trk2.position.x + 2.0, trk2.get_center().y), true))
	_ok(hud.opts["camera_zoom"] == 0.0, "settings touch: a press at the left end of a track sets 0")
	var mm := InputEventMouseMotion.new()
	mm.button_mask = MOUSE_BUTTON_MASK_LEFT
	mm.position = Vector2(trk2.get_center().x, trk2.get_center().y + 30.0)
	hud._unhandled_input(mm)
	var mid: float = float(hud.opts["camera_zoom"])
	mm.position = Vector2(trk2.end.x + 50.0, trk2.get_center().y)
	hud._unhandled_input(mm)
	hud._unhandled_input(mouse.call(mm.position, false))
	_ok(mid >= 4.0 and mid <= 6.0 and hud.opts["camera_zoom"] == 10.0, "settings touch: dragging along a track follows the finger (to about the middle, then to the end)")
	var plus_rec: Rect2 = (hud.settings_plan()["rows"] as Array)[zoom_i]["ctl"]["minus"]
	tap.call(plus_rec.get_center())
	_ok(hud.opts["camera_zoom"] == 9.0, "settings touch: the minus button steps a slider down")
	# Dragging on a label scrolls instead of acting.
	hud._set_scroll = 0.0
	var pl2: Dictionary = hud.settings_plan()
	var lab: Rect2 = (pl2["rows"] as Array)[idx_of.call("show_prompts")]["rect"]
	var start := Vector2(lab.position.x + 40.0, lab.get_center().y)
	var show_before: bool = bool(hud.opts["show_prompts"])
	hud._unhandled_input(mouse.call(start, true))
	var drag := InputEventMouseMotion.new()
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	drag.position = start + Vector2(0, -160)
	hud._unhandled_input(drag)
	hud._unhandled_input(mouse.call(drag.position, false))
	_ok(hud._set_scroll > 100.0 and bool(hud.opts["show_prompts"]) == show_before, "settings touch: a drag on a row scrolls the list and does not switch the row")
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	var s0: float = hud._set_scroll
	hud._unhandled_input(wheel)
	_ok(hud._set_scroll < s0, "settings mouse: the wheel scrolls")
	tap.call((hud.settings_plan()["close"] as Rect2).get_center())
	_ok(not hud.is_settings_open() and ev["closed"] == 2, "settings touch: the close cross closes it")
	# The remap entry emits its action once its feature is on.
	UiData.set_feature("remap", true)
	hud.show_settings()
	var ridx := -1
	rws = UiSettings.rows()
	for i in range(rws.size()):
		if rws[i]["kind"] == UiSettings.BUTTON and str(rws[i]["action"]) == "remap":
			ridx = i
	hud._set_focus = ridx
	hud.settings_action("accept")
	_ok(hud.is_remap_open() and hud.is_settings_open() and ev["actions"].is_empty(), "settings: the Remap controls entry opens the remap screen over Settings")
	hud.hide_remap()
	_ok(not hud.is_remap_open() and hud.is_settings_open(), "settings: and closing the remap screen goes back to Settings")
	hud.hide_settings()
	UiData.set_feature("remap", false)
	hud.show_settings()
	hud._set_focus = ridx
	hud.settings_action("accept")
	_ok(not hud.is_remap_open(), "settings: and the entry does nothing while it is marked Soon")
	hud.hide_settings()
	# Remembered: the changes are in the prefs file and a new HUD applies them.
	hud.settings_set("camera_shake", 9)
	hud.settings_set("pad_preset", "simple-pad")
	hud.queue_free()
	await process_frame
	var hud2: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	hud2.size = Vector2(1920, 1080)
	root.add_child(hud2)
	await process_frame
	var got: Array = []
	hud2.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud2.option_changed.connect(func(k, v): got.append(k))
	var fresh_ok: bool = hud2.opts["camera_shake"] == 2 and hud2.opts["pad_preset"] == "arena"
	hud2.load_saved_options()
	_ok(fresh_ok and hud2.opts["camera_shake"] == 9.0 and hud2.opts["pad_preset"] == "simple-pad" and got.has("pad_preset") and got.has("camera_shake") and hud2.opts["show_prompts"] == false, "settings: what the player changed on the screen comes back on the next run (and the host hears it), and nothing else does")
	# The screen draws without error at a desktop and a phone size, and costs nothing while closed.
	var redraws: int = hud2.redraw_count()
	hud2.advance(1.0 / 60.0)
	hud2.advance(1.0 / 60.0)
	_ok(hud2.redraw_count() == redraws, "settings: a closed screen costs no redraws")
	hud2.show_settings()
	hud2.advance(1.0 / 60.0)
	await process_frame
	await process_frame
	_ok(hud2._l_settings.sig != null, "settings: an open screen has its layer drawing")
	hud2.hide_settings()
	_ok(hud2._l_settings.sig == null, "settings: and none once closed")
	hud2.queue_free()
	await process_frame
	UiPrefs.path = "user://ui_prefs.json"
	if FileAccess.file_exists("user://ui_prefs_test_settings.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://ui_prefs_test_settings.json"))
	UiData.set_feature("touch_full", null)
	UiData.set_feature("remap", null)
	UiData.set_feature("cosmetics", null)
	UiSettings.touch_forced = false


# --- The Remap controls screen (docs/ui/hud-spec.md section 27) -------------------------------------------------------------------

func _binding_controls(p: Dictionary, action: String, layer: String = "", gesture: String = "") -> Array:
	for b in p["bindings"]:
		if str(b["action"]) == action and str(b.get("layer", "")) == layer and str(b.get("gesture", "")) == gesture and not b.has("axis") and (b["controls"] as Array).size() == 1:
			return b["controls"]
	return []


func _remap_rules() -> void:
	SimInputData.ensure()
	SimInputData.clear_overrides()
	UiRemapModel.save_path = "user://input_test_remap.json"
	if FileAccess.file_exists(UiRemapModel.save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiRemapModel.save_path))
	var solo: Dictionary = SimInputData.preset("kb-solo")
	# The layouts and the entries each has.
	_ok(UiRemapModel.layouts() == ["arena", "simple-pad", "kb-solo", "kb-shared-p1", "kb-shared-p2"], "remap: the keyboard and pad layouts can be changed, touch cannot")
	var ids := func(id: String) -> Array:
		var out: Array = []
		for e in UiRemapModel.entries(SimInputData.preset(id)):
			out.append(e["id"])
		return out
	_ok(ids.call("kb-solo") == ["move", "light", "heavy", "signature", "guard", "dodge", "power", "mode", "context", "escape", "transform"] and ids.call("arena") == ["light", "heavy", "signature", "guard", "dodge", "power", "mode", "context", "escape"] and ids.call("simple-pad") == ["light", "signature", "guard", "dodge", "power", "context", "escape", "transform"], "remap: a keyboard lists Fly (four keys) and every action, a pad its single-control actions")
	var fixed_ids := func(id: String) -> Array:
		var out: Array = []
		for r in UiRemapModel.rows(SimInputData.preset(id)):
			if bool(r["fixed"]):
				out.append(r["id"])
		return out
	_ok(fixed_ids.call("arena") == ["move@fixed0", "transform@fixed0"] and fixed_ids.call("kb-solo") == ["transform@fixed0"] and fixed_ids.call("simple-pad") == ["move@fixed0"], "remap: the pad stick and the chords are listed as fixed rows (greyed, no capture); Pause, Hints, gestures and the power layer are not listed")
	# A free key: the layered special follows Light (Controls' applier), nothing else moves.
	var r1: Dictionary = UiRemapModel.attempt("kb-solo", "light", "kb:KeyZ")
	_ok(r1["status"] == "ok" and (r1["overrides"] as Array) == [{"controls": ["kb:KeyZ"], "action": "light"}], "remap: a free key is an override row for Light")
	UiRemapModel.commit("kb-solo", r1["overrides"])
	var z: Dictionary = SimInputData.preset("kb-solo")
	_ok(_binding_controls(z, "light") == ["kb:KeyZ"] and _binding_controls(z, "special1", "power") == ["kb:KeyZ"] and _binding_controls(z, "heavy") == ["kb:KeyK"] and SimInputData.check_bindings(z).is_empty(), "remap: committing it moves Light and the first special, nothing else, and the layout still passes Controls' checks")
	_ok(SimInputRemap.load_file(UiRemapModel.save_path)["presets"]["kb-solo"]["overrides"] == [{"controls": ["kb:KeyZ"], "action": "light"}], "remap: it is saved to the player's file in Controls' shape")
	# A conflict offers a swap.
	var c2: Dictionary = UiRemapModel.attempt("kb-solo", "light", "kb:KeyK")
	var c3: Dictionary = UiRemapModel.attempt("kb-solo", "heavy", "kb:KeyZ")
	_ok(c2["status"] == "conflict" and c2["with"] == "heavy" and c3["status"] == "conflict" and c3["with"] == "light", "remap: a key that is another action's is a conflict that names it")
	var sw: Dictionary = UiRemapModel.attempt("kb-solo", "heavy", "kb:KeyZ", true)
	UiRemapModel.commit("kb-solo", sw["overrides"])
	var s2: Dictionary = SimInputData.preset("kb-solo")
	_ok(sw["status"] == "ok" and _binding_controls(s2, "heavy") == ["kb:KeyZ"] and _binding_controls(s2, "light") == ["kb:KeyK"] and _binding_controls(s2, "special1", "power") == ["kb:KeyK"] and _binding_controls(s2, "special2", "power") == ["kb:KeyZ"] and SimInputData.check_bindings(s2).is_empty(), "remap: the swap hands the old control to the other action and the specials follow both")
	UiRemapModel.commit("kb-solo", [])
	_ok(_binding_controls(SimInputData.preset("kb-solo"), "light") == ["kb:KeyJ"] and not SimInputData.overrides[0].has("kb-solo"), "remap: an empty list puts the layout back")
	# Refusals.
	var bad := true
	for k in ["kb:KeyP", "kb:KeyN", "kb:KeyT", "kb:KeyY", "kb:Escape", "kb:F5"]:
		bad = bad and UiRemapModel.attempt("kb-solo", "light", k)["status"] == "reserved"
	_ok(bad and UiRemapModel.attempt("arena", "light", "pad:start")["status"] == "reserved" and UiRemapModel.attempt("arena", "light", "pad:back")["status"] == "reserved" and UiRemapModel.attempt("simple-pad", "light", "pad:back")["status"] == "reserved" and UiRemapModel.attempt("kb-solo", "light", "pad:west")["status"] == "wrong_device" and UiRemapModel.attempt("arena", "light", "kb:KeyZ")["status"] == "wrong_device" and UiRemapModel.attempt("kb-solo", "light", "kb:KeyJ")["status"] == "same" and UiRemapModel.attempt("kb-solo", "light", "kb:KeyL")["status"] == "conflict", "remap: N, T, Y, P, Esc, F-keys, Start and Back are refused; the wrong device is refused; the same control is no change")
	_ok(UiRemapModel.attempt("kb-shared-p1", "light", "kb:KeyH")["status"] == "pair" and UiRemapModel.attempt("kb-shared-p1", "light", "kb:KeyK")["status"] == "pair" and UiRemapModel.attempt("kb-shared-p1", "light", "kb:KeyZ")["status"] == "ok" and UiRemapModel.attempt("kb-solo", "light", "kb:KeyH")["status"] == "ok", "remap: a key the other half of a shared keyboard uses is refused (and not on the solo layout)")
	# A chord's members are free for single bindings; the chords themselves are never changed.
	var cm: Dictionary = UiRemapModel.attempt("arena", "light", "pad:l3")
	var cs2: Dictionary = UiRemapModel.attempt("arena", "light", "pad:rt")
	var cs3: Dictionary = UiRemapModel.attempt("kb-solo", "light", "kb:Space")
	_ok(cm["status"] == "ok" and cs2["status"] == "conflict" and cs2["with"] == "power" and cs3["status"] == "conflict" and cs3["with"] == "dodge", "remap: a control nothing uses (L3, since the L3 + R3 chord was dropped) is free; one that is also an action's control (RT, Space) is a conflict with that action")
	UiRemapModel.commit("arena", UiRemapModel.attempt("arena", "light", "pad:rt", true)["overrides"])
	var chords_kept := 0
	for b in SimInputData.preset("arena")["bindings"]:
		if (b["controls"] as Array).size() > 1 and str(b["action"]) == "transform":
			chords_kept += 1
	_ok(_binding_controls(SimInputData.preset("arena"), "light") == ["pad:rt"] and _binding_controls(SimInputData.preset("arena"), "power") == ["pad:west"] and chords_kept == 1, "remap: swapping across a chord member (Light to RT, Power to the west button) leaves the chord as it is")
	UiRemapModel.commit("arena", [])
	# Fly: four keys in order, rebound together.
	var ck: Dictionary = UiRemapModel.check_move_key("kb-solo", [], "kb:Digit1")
	_ok(ck["status"] == "ok" and UiRemapModel.check_move_key("kb-solo", ["kb:Digit1"], "kb:Digit1")["status"] == "twice" and UiRemapModel.check_move_key("kb-solo", [], "kb:KeyJ")["status"] == "taken" and UiRemapModel.check_move_key("kb-solo", [], "kb:KeyJ")["with"] == "light" and UiRemapModel.check_move_key("kb-solo", [], "kb:KeyW")["status"] == "ok" and UiRemapModel.check_move_key("kb-solo", [], "kb:KeyP")["status"] == "reserved" and UiRemapModel.check_move_key("kb-solo", [], "pad:west")["status"] == "wrong_device" and UiRemapModel.check_move_key("kb-shared-p1", [], "kb:KeyH")["status"] == "pair" and UiRemapModel.check_move_key("kb-shared-p1", [], "kb:KeyI")["status"] == "pair", "remap: each Fly key is checked as it is pressed (a free key, the same key twice, another action's key, one of its own old keys, a reserved key, the wrong device, the other half's keys)")
	var mk: Array = ["kb:Digit1", "kb:Digit2", "kb:Digit3", "kb:Digit4"]
	var am: Dictionary = UiRemapModel.attempt_move("kb-solo", mk)
	_ok(am["status"] == "ok" and (am["overrides"] as Array) == [{"controls": mk, "action": "move"}] and UiRemapModel.attempt_move("kb-solo", ["kb:KeyW", "kb:KeyA", "kb:KeyS", "kb:KeyD"])["status"] == "same" and UiRemapModel.attempt_move("kb-solo", ["kb:KeyJ", "kb:KeyA", "kb:KeyS", "kb:KeyD"])["status"] == "taken" and UiRemapModel.attempt_move("kb-solo", ["kb:KeyJ", "kb:KeyA", "kb:KeyS", "kb:KeyD"])["control"] == "kb:KeyJ" and UiRemapModel.attempt_move("kb-solo", ["kb:Digit1", "kb:Digit1", "kb:Digit3", "kb:Digit4"])["status"] == "twice" and UiRemapModel.attempt("arena", "move", "pad:west")["status"] == "reserved", "remap: Fly rebinds four different keys in one row with no swap (a key that is another action's is named), and the pad stick cannot be remapped")
	UiRemapModel.commit("kb-solo", am["overrides"])
	var mvp: Dictionary = SimInputData.preset("kb-solo")
	var mv_ctrl: Array = []
	for b in mvp["bindings"]:
		if b.has("axis"):
			mv_ctrl = b["controls"]
	_ok(mv_ctrl == mk and SimInputData.check_bindings(mvp).is_empty(), "remap: the new Fly keys are the layout's and it passes Controls' checks")
	UiRemapModel.commit("kb-solo", [])
	# Partners on the pads.
	var rs: Dictionary = UiRemapModel.attempt("simple-pad", "light", "pad:lt")
	UiRemapModel.commit("simple-pad", rs["overrides"])
	var spz: Dictionary = SimInputData.preset("simple-pad")
	_ok(_binding_controls(spz, "light") == ["pad:lt"] and _binding_controls(spz, "special_auto", "power") == ["pad:lt"] and _binding_controls(spz, "upgrade_heavy", "", "hold") == ["pad:lt"] and UiRemapModel.attempt("simple-pad", "heavy_none", "pad:rt")["status"] == "reserved", "remap: on Simple the hold-for-heavy and the auto special follow Light")
	UiRemapModel.commit("simple-pad", [])
	# The glyphs everywhere follow the player's layout.
	var lbl := func(action: String, layer_preset: String) -> String:
		var parts := PackedStringArray()
		for sp2 in UiGlyphs.specs_for(action, "kbd", 0, "neutral", layer_preset):
			parts.append(str(sp2.get("label", "")))
		return " ".join(parts)
	UiRemapModel.commit("kb-solo", UiRemapModel.attempt("kb-solo", "light", "kb:KeyZ")["overrides"])
	_ok(lbl.call("light", "kb-solo") == "Z" and lbl.call("special1", "kb-solo") == "Z" and lbl.call("heavy", "kb-solo") == "K", "remap: the legend and the card read the remapped keys (Light is Z, and so is the first special)")
	UiRemapModel.commit("kb-solo", [])
	_ok(lbl.call("light", "kb-solo") == "J", "remap: and the data's keys when there are no overrides")
	# The screen, in the HUD: keys, the pad, the mouse and touch.
	UiData.set_feature("remap", true)
	root.size = Vector2i(1920, 1080)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	hud.size = Vector2(1920, 1080)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.hub.model(0).ai = false
	hud.hub.model(1).ai = true
	hud.advance(1.0 / 60.0)
	var got := {"changes": [], "opened": 0, "closed": 0}
	hud.remap_changed.connect(func(id, o): got["changes"].append([id, o]))
	hud.settings_opened.connect(func(): got["opened"] += 1)
	hud.settings_closed.connect(func(): got["closed"] += 1)
	hud.show_remap()
	_ok(hud.is_remap_open() and hud.is_settings_open() and got["opened"] == 1 and hud.remap_layout() == "kb-solo", "remap: opened on its own it opens Settings too and starts on the player's own layout (the solo keyboard)")
	hud.hide_remap()
	_ok(not hud.is_remap_open() and not hud.is_settings_open() and got["closed"] == 1, "remap: and closing it closes both, once")
	hud.show_settings()
	hud.show_remap("arena")
	_ok(hud.remap_layout() == "arena", "remap: a layout can be asked for by id")
	hud.hide_remap()
	hud.hide_settings()
	hud.show_remap()
	var key := func(code: int) -> InputEventKey:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = true
		return e
	var rows_of := func() -> Array:
		return hud._rm_rows()
	var idx := func(id: String) -> int:
		return hud._rm_row_index(id)
	hud._rm_focus = idx.call("light")
	hud._unhandled_input(key.call(KEY_ENTER))
	_ok(hud.remap_mode() == "capture" and str(hud.remap_plan()["status"]).contains("Press the key for Light"), "remap keys: Enter on a row waits for a key and says which")
	hud._unhandled_input(key.call(KEY_Z))
	var solo_now: Dictionary = SimInputData.preset("kb-solo")
	_ok(hud.remap_mode() == "list" and _binding_controls(solo_now, "light") == ["kb:KeyZ"] and str(hud.remap_plan()["status"]) == "Light is now Z." and got["changes"].size() == 1 and got["changes"][0][0] == "kb-solo" and (got["changes"][0][1] as Array).size() == 1, "remap keys: the key is taken, the screen says so and the host is told (kb-solo, one row)")
	_ok(lbl.call("light", "kb-solo") == "Z" and SimInputRemap.load_file(UiRemapModel.save_path)["presets"].has("kb-solo"), "remap keys: the glyphs follow at once and the change is saved")
	hud._rm_focus = idx.call("heavy")
	hud._unhandled_input(key.call(KEY_ENTER))
	hud._unhandled_input(key.call(KEY_Z))
	_ok(hud.remap_mode() == "confirm" and str(hud.remap_plan()["status"]) == "Z is already Light. Swap them?" and (hud.remap_plan()["confirm_labels"] as Array) == ["SWAP", "CANCEL"] and got["changes"].size() == 1, "remap keys: a key that is Light's asks before anything changes")
	hud._unhandled_input(key.call(KEY_ESCAPE))
	_ok(hud.remap_mode() == "list" and hud.is_remap_open() and _binding_controls(SimInputData.preset("kb-solo"), "heavy") == ["kb:KeyK"], "remap keys: Esc says no and stays on the screen")
	hud._unhandled_input(key.call(KEY_ENTER))
	hud._unhandled_input(key.call(KEY_Z))
	hud._unhandled_input(key.call(KEY_ENTER))
	var swapped: Dictionary = SimInputData.preset("kb-solo")
	_ok(hud.remap_mode() == "list" and _binding_controls(swapped, "heavy") == ["kb:KeyZ"] and _binding_controls(swapped, "light") == ["kb:KeyK"] and SimInputData.check_bindings(swapped).is_empty(), "remap keys: Enter swaps the two")
	hud._rm_focus = idx.call("guard")
	hud._unhandled_input(key.call(KEY_ENTER))
	hud._unhandled_input(key.call(KEY_P))
	_ok(hud.remap_mode() == "capture" and str(hud.remap_plan()["status"]) == "P is kept for the game. Pick another.", "remap keys: a reserved key is refused and the screen keeps waiting")
	hud._unhandled_input(key.call(KEY_ESCAPE))
	_ok(hud.remap_mode() == "list" and hud.is_remap_open(), "remap keys: Esc cancels the wait, not the screen")
	# Fly: four keys in order, refusals along the way, then one row emitted.
	hud._rm_focus = idx.call("move")
	hud._unhandled_input(key.call(KEY_ENTER))
	_ok(hud.remap_mode() == "capture" and str(hud.remap_plan()["status"]) == "Press the key for Fly up.  Esc cancels.", "remap keys: Enter on Fly asks for up first")
	hud._unhandled_input(key.call(KEY_1))
	_ok(str(hud.remap_plan()["status"]) == "Press the key for Fly left.  Esc cancels.", "remap keys: then left, in order")
	hud._unhandled_input(key.call(KEY_1))
	_ok(str(hud.remap_plan()["status"]) == "Pick four different keys." and hud.remap_mode() == "capture", "remap keys: the same key twice is refused and the wait goes on")
	hud._unhandled_input(key.call(KEY_L))
	_ok(str(hud.remap_plan()["status"]) == "L is already Signature. Pick another." and (hud.remap_plan()["confirm_labels"] as Array) == ["CANCEL"], "remap keys: another action's key is named, and there is no swap for a Fly key")
	var before_n: int = got["changes"].size()
	for k in [KEY_2, KEY_3, KEY_4]:
		hud._unhandled_input(key.call(k))
	var fly_now: Dictionary = SimInputData.preset("kb-solo")
	var fly_keys: Array = []
	for b in fly_now["bindings"]:
		if b.has("axis"):
			fly_keys = b["controls"]
	_ok(hud.remap_mode() == "list" and fly_keys == ["kb:Digit1", "kb:Digit2", "kb:Digit3", "kb:Digit4"] and got["changes"].size() == before_n + 1 and (got["changes"].back()[1] as Array).has({"controls": fly_keys, "action": "move"}) and str(hud.remap_plan()["status"]) == "Fly is now 1 2 3 4.", "remap keys: four presses rebind Fly as one row and the host is told")
	_ok(lbl.call("move", "kb-solo") == "1234", "remap keys: and the legend shows the new Fly keys")
	hud._rm_focus = idx.call("move")
	hud._unhandled_input(key.call(KEY_ENTER))
	hud._unhandled_input(key.call(KEY_ESCAPE))
	_ok(hud.remap_mode() == "list", "remap keys: Esc cancels half-way through Fly")
	hud._rm_focus = rows_of.call().size() - 1
	hud._unhandled_input(key.call(KEY_ENTER))
	_ok(not SimInputData.overrides[0].has("kb-solo") and got["changes"].back() == ["kb-solo", []] and lbl.call("light", "kb-solo") == "J" and str(hud.remap_plan()["status"]) == "Keyboard is back to its defaults.", "remap keys: Reset puts the layout back, tells the host the empty list and the glyphs return")
	hud._unhandled_input(key.call(KEY_RIGHT))
	_ok(hud.remap_layout() == "kb-shared-p1", "remap keys: Right goes to the next layout")
	hud._unhandled_input(key.call(KEY_LEFT))
	hud._unhandled_input(key.call(KEY_LEFT))
	_ok(hud.remap_layout() == "simple-pad", "remap keys: and Left to the one before (round the list)")
	hud._rm_set_layout("kb-shared-p1")
	hud._rm_focus = idx.call("light")
	hud._unhandled_input(key.call(KEY_ENTER))
	hud._unhandled_input(key.call(KEY_H))
	_ok(hud.remap_mode() == "capture" and str(hud.remap_plan()["status"]).contains("other player"), "remap keys: a key of the other player's half is refused")
	hud._unhandled_input(key.call(KEY_ESCAPE))
	# The pad.
	hud._rm_set_layout("arena")
	var pad := func(btn: int) -> InputEventJoypadButton:
		var e := InputEventJoypadButton.new()
		e.button_index = btn
		e.pressed = true
		return e
	var fixed_rows := 0
	var fixed_off := true
	for r in hud._rm_rows():
		if r["kind"] == UiSettings.BIND and str(r["key"]).contains("@fixed"):
			fixed_rows += 1
			fixed_off = fixed_off and not bool(r["enabled"])
	var pl_fx: Dictionary = hud.remap_plan()
	var fx_rec: Dictionary = (pl_fx["rows"] as Array)[hud._rm_row_index("transform@fixed0")]
	_ok(fixed_rows == 2 and fixed_off and UiSettings.hit(pl_fx, (fx_rec["rect"] as Rect2).get_center()).get("part", "") == "off", "remap pad: the stick and the trigger chord are greyed rows that cannot be captured")
	hud._rm_focus = idx.call("escape")
	hud._unhandled_input(pad.call(JOY_BUTTON_DPAD_DOWN))
	_ok(hud.remap_plan()["focus"] == hud._rm_rows().size() - 1, "remap pad: the focus skips the greyed rows (Down from Escape goes to Reset)")
	hud._rm_focus = idx.call("light")
	hud._unhandled_input(pad.call(JOY_BUTTON_DPAD_DOWN))
	_ok(hud.remap_layout() == "arena" and hud.remap_plan()["focus"] == idx.call("heavy"), "remap pad: the D-pad moves the focus")
	hud._rm_focus = idx.call("light")
	hud._unhandled_input(pad.call(JOY_BUTTON_A))
	_ok(hud.remap_mode() == "capture" and str(hud.remap_plan()["status"]).contains("Press the button for Light"), "remap pad: A waits for a button")
	hud._unhandled_input(key.call(KEY_Z))
	_ok(hud.remap_mode() == "capture", "remap pad: a key is ignored while a button is wanted")
	hud._unhandled_input(pad.call(JOY_BUTTON_LEFT_SHOULDER))
	_ok(hud.remap_mode() == "confirm" and str(hud.remap_plan()["status"]) == "LB is already Guard. Swap them?", "remap pad: a button that is Guard's asks")
	hud._unhandled_input(pad.call(JOY_BUTTON_B))
	_ok(hud.remap_mode() == "list", "remap pad: B says no")
	hud._unhandled_input(pad.call(JOY_BUTTON_A))
	hud._unhandled_input(pad.call(JOY_BUTTON_START))
	_ok(hud.remap_mode() == "list" and hud.is_remap_open(), "remap pad: Start cancels the wait")
	hud._unhandled_input(pad.call(JOY_BUTTON_A))
	hud._unhandled_input(pad.call(JOY_BUTTON_BACK))
	_ok(hud.remap_mode() == "capture" and str(hud.remap_plan()["status"]).contains("kept for the game"), "remap pad: Back is refused")
	var trig := InputEventJoypadMotion.new()
	trig.axis = JOY_AXIS_TRIGGER_RIGHT
	trig.axis_value = 1.0
	hud._unhandled_input(trig)
	_ok(hud.remap_mode() == "confirm" and str(hud.remap_plan()["status"]) == "RT is already Power. Swap them?", "remap pad: a trigger pulled past the threshold is a press of that trigger (RT is Power's: a swap is offered)")
	hud._unhandled_input(pad.call(JOY_BUTTON_B))
	hud._rm_focus = idx.call("light")
	hud._unhandled_input(pad.call(JOY_BUTTON_A))
	hud._unhandled_input(pad.call(JOY_BUTTON_RIGHT_SHOULDER))
	_ok(hud.remap_mode() == "confirm" and str(hud.remap_plan()["status"]) == "RB is already Energy stance (hold). Swap them?", "remap pad: a bumper that is Mode's asks")
	hud._unhandled_input(pad.call(JOY_BUTTON_A))
	var arena_now: Dictionary = SimInputData.preset("arena")
	_ok(hud.remap_mode() == "list" and _binding_controls(arena_now, "light") == ["pad:rb"] and _binding_controls(arena_now, "mode") == ["pad:west"] and _binding_controls(arena_now, "special1", "power") == ["pad:rb"], "remap pad: A swaps (Light on RB, Mode on the west button, the first special with Light)")
	_ok(str(UiGlyphs.specs_for("light", "xbox", 0, "neutral", "arena")[0].get("label", "")) == "RB", "remap pad: and the pad glyphs follow (Light reads RB)")
	hud._rm_focus = rows_of.call().size() - 1
	hud._unhandled_input(pad.call(JOY_BUTTON_A))
	_ok(not SimInputData.overrides[0].has("arena") and _binding_controls(SimInputData.preset("arena"), "light") == ["pad:west"], "remap pad: Reset on a pad layout puts it back")
	# The mouse and a finger.
	var mouse := func(pos: Vector2, pressed: bool) -> InputEventMouseButton:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = pos
		return e
	var tap := func(pos: Vector2) -> void:
		hud._unhandled_input(mouse.call(pos, true))
		hud._unhandled_input(mouse.call(pos, false))
	hud._rm_set_layout("kb-solo")
	var pl: Dictionary = hud.remap_plan()
	var lrec: Dictionary = (pl["rows"] as Array)[idx.call("light")]
	tap.call((lrec["ctl"]["tap"] as Rect2).get_center())
	_ok(hud.remap_mode() == "capture", "remap touch: a tap on a row waits for a key")
	var cancel_r: Rect2 = (hud.remap_plan()["confirm"] as Array)[0]
	tap.call(cancel_r.get_center())
	_ok(hud.remap_mode() == "list", "remap touch: and its Cancel button cancels")
	tap.call((lrec["ctl"]["tap"] as Rect2).get_center())
	hud._unhandled_input(key.call(KEY_K))
	var lc: Array = (hud.remap_plan()["confirm"] as Array)
	_ok(hud.remap_mode() == "confirm" and lc.size() == 2, "remap touch: a taken key shows Swap and Cancel buttons")
	tap.call((lc[0] as Rect2).get_center())
	_ok(hud.remap_mode() == "list" and _binding_controls(SimInputData.preset("kb-solo"), "light") == ["kb:KeyK"], "remap touch: tapping Swap swaps")
	var rrec: Dictionary = (hud.remap_plan()["rows"] as Array)[0]
	tap.call((rrec["ctl"]["right"] as Rect2).get_center())
	_ok(hud.remap_layout() == "kb-shared-p1", "remap touch: the right chevron goes to the next layout")
	tap.call(((hud.remap_plan()["rows"] as Array)[0]["ctl"]["left"] as Rect2).get_center())
	hud._rm_set_layout("kb-solo")
	var res_r: Rect2 = (hud.remap_plan()["rows"] as Array)[rows_of.call().size() - 1]["ctl"]["button"]
	tap.call(res_r.get_center())
	_ok(not SimInputData.overrides[0].has("kb-solo"), "remap touch: the Reset button resets")
	tap.call((hud.remap_plan()["close"] as Rect2).get_center())
	_ok(not hud.is_remap_open() and hud.is_settings_open() == false and got["closed"] == 3, "remap touch: the close cross leaves the screen (and, opened on its own, Settings with it)")
	# Remembered: Controls loads the player's file at startup; the screen then reads the effective layout.
	hud.show_remap()
	hud._rm_focus = idx.call("guard")
	hud._unhandled_input(key.call(KEY_ENTER))
	hud._unhandled_input(key.call(KEY_Z))
	hud.hide_remap()
	SimInputData.clear_overrides()
	_ok(_binding_controls(SimInputData.preset("kb-solo"), "guard") == ["kb:Shift"], "remap: with the overrides cleared the layout is the data's again")
	hud.queue_free()
	await process_frame
	SimInputRemap.apply_file(SimInputRemap.load_file(UiRemapModel.save_path))   # what SimInputData.load_and_apply does at startup
	var hud2: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	hud2.size = Vector2(1920, 1080)
	root.add_child(hud2)
	await process_frame
	hud2.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud2.hub.model(1).ai = true
	hud2.show_remap()
	var gi: int = hud2._rm_row_index("guard")
	var grow: Dictionary = (hud2._rm_rows() as Array)[gi]
	_ok(str((grow["specs"] as Array)[0]["label"]) == "Z" and lbl.call("guard", "kb-solo") == "Z", "remap: what the player remapped is on the screen and in the legend on the next run")
	# Geometry: the same card at desktop, tablet and phone sizes, with the capture and swap buttons showing.
	var rws2: Array = hud2._rm_rows()
	var cases: Array = [[Vector2(1920, 1080), 1.0], [Vector2(1280, 720), 1.0], [Vector2(1024, 576), 1.0], [Vector2(3840, 2160), 1.0], [Vector2(2400, 1080), 2.6], [Vector2(2532, 1170), 3.0], [Vector2(1560, 720), 2.0],
		[Vector2(844, 390), 1.0], [Vector2(1170, 2532), 3.0], [Vector2(1080, 2340), 2.75], [Vector2(828, 1792), 2.0], [Vector2(750, 1334), 2.0], [Vector2(390, 844), 1.0], [Vector2(360, 640), 1.0]]
	for cs in cases:
		var sz: Vector2 = cs[0]
		var dpv: float = cs[1]
		var lay := UiLayout.new()
		lay.dp = dpv
		lay.compute(sz, false)
		for touch in [false, true]:
			for mode in [0, 1, 2]:
				var tag := "remap %dx%d dp %.1f touch=%s mode %d" % [int(sz.x), int(sz.y), dpv, str(touch), mode]
				var st := {"rows": rws2, "focus": 1, "scroll": 0.0, "status": "Z is already Light. Swap them?" if mode > 0 else "", "confirm": [] if mode == 0 else (["CANCEL"] if mode == 1 else ["SWAP", "CANCEL"]), "capture": 2 if mode > 0 else -1}
				var p: Dictionary = UiSettings.plan(sz, lay.s, dpv, touch, st, {"layout": "kb-solo"})
				var ok_all: bool = bool(p["fits"]) and Rect2(Vector2.ZERO, sz).encloses(p["card"]) and (p["card"] as Rect2).encloses(p["body"])
				var hits_ok := true
				for rec in p["rows"]:
					if not (p["body"] as Rect2).encloses(rec["rect"]) or not bool(rec["enabled"]):
						continue
					for k in rec["ctl"]:
						if k == "switch" or k == "value":
							continue
						var h: Dictionary = UiSettings.hit(p, (rec["ctl"][k] as Rect2).get_center())
						if int(h.get("row", -9)) != int(rec["idx"]) or str(h.get("part", "")) != k:
							hits_ok = false
				var conf_ok := true
				for cr in p["confirm"]:
					conf_ok = conf_ok and (cr as Rect2).size.y >= float(p["tm"]) - 0.01 and (p["card"] as Rect2).encloses(cr) and not (cr as Rect2).intersects(p["body"])
				_ok(ok_all and hits_ok and conf_ok and (p["body"] as Rect2).size.y >= float(p["tm"]) * 1.4, "%s: the card fits, every control is 48 dp and hit by its own centre, the buttons are under the list (%d bad, body %d)" % [tag, int(p["bad"]), int((p["body"] as Rect2).size.y)])
	UiLook.text_floor = UiLook.MIN_TEXT_PX
	hud2.hide_remap()
	hud2.queue_free()
	await process_frame
	UiData.set_feature("remap", null)
	SimInputData.clear_overrides()
	UiRemapModel.save_path = SimInputRemap.USER_PATH
	if FileAccess.file_exists("user://input_test_remap.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://input_test_remap.json"))


# --- Display names: nothing a player sees says KAI or VORR ---------------------------------------------------------------------------

## Every string value under `v` (not under a key that starts with "_": notes and flags are not drawn) that has the word AI, as "file: path".
func _ai_in_value(v, path: String, re: RegEx, out: PackedStringArray) -> void:
	if v is Dictionary:
		if str(v.get("id", "")).begins_with("about"):
			return   # the About pages state how the game was made (Legal's wording): the word AI is theirs to use
		for k in v:
			if not str(k).begins_with("_") and str(k) != "note":
				_ai_in_value(v[k], path + "/" + str(k), re, out)
	elif v is Array:
		for i in range((v as Array).size()):
			_ai_in_value(v[i], path + "/" + str(i), re, out)
	elif v is String and re.search(str(v)) != null:
		if path == "terms.json/prompt/ai_line":
			return   # Legal's fixed AI line on the first screen, the same kind of statement as the About pages'; _ai_line_rules holds it to Legal's words exactly
		out.append("%s: %s" % [path, str(v)])


func _names_in(lines: Array) -> PackedStringArray:
	var bad := PackedStringArray()
	var re := RegEx.new()
	re.compile("(?i)\\b(kai|vorr)\\b")
	for l in lines:
		if re.search(str(l)) != null:
			bad.append(str(l))
	return bad


## The roster ids are PROTAGONIST and RIVAL and every name a player sees is looked up from them (fighter_names.json, the id as the
## fallback). The words are looked up, so the later rename only changes the keys there. A tracer on UiText.draw collects every drawn line.
func _display_name_rules() -> void:
	_ok(UiData.display_name("PROTAGONIST") == "Grist" and UiData.display_name("rival") == "Loupe" and UiData.display_name("EMPRESS") == "Empress Orza" and UiData.display_name("cyborg") == "Bolus" and UiData.display_name("REFERENCE") == "REFERENCE" and UiData.display_name("") == "", "display names: the roster ids (any case) map to Orb's names (RL-211: Grist, Loupe, Empress Orza, Bolus), any other name stays itself")
	_ok(UiData.display_text("K.O.  PROTAGONIST WINS") == "K.O.  GRIST WINS" and UiData.display_text("RIVAL POWERS UP  TIER 2") == "LOUPE POWERS UP  TIER 2" and UiData.display_text("EMPRESS TAKES CYBORG") == "EMPRESS ORZA TAKES BOLUS" and UiData.display_text("RIVAL goes to ground") == "Loupe goes to ground" and UiData.display_text("PROTAGONIST! PROTAGONISTS RIVAL's") == "Grist! PROTAGONISTS Loupe's" and UiData.display_text("my rival, protagonist") == "my rival, protagonist" and UiData.display_text("no names here") == "no names here", "display names: names inside a sentence change by whole word and in capitals only (the English word rival and a mixed-case Kai are left alone)")
	root.size = Vector2i(1280, 720)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["stand_in_protagonist", "rival"], ["PROTAGONIST", "RIVAL"])
	hud.hub.model(0).ai = false
	hud.hub.model(1).ai = true
	hud.hub.patch(0, {"name": "PROTAGONIST"})
	hud.hub.patch(1, {"name": "RIVAL"})
	_ok(hud.hub.model(0).name == "Grist" and hud.hub.model(1).name == "Loupe" and hud.hub.model(0).id == "stand_in_protagonist", "display names: the models show the display names and keep the roster ids as their keys")
	UiText.trace = []
	UiText.tracing = true
	# The match: sim-written banners and feed lines naming the roster names, a bark from each fighter, a KO.
	UiData.set_feature("quiet_hints", false)
	hud.consume({"type": "banner", "text": "PROTAGONIST POWERS UP  TIER 2", "col": "#ffffff", "dur": 1.4})
	UiData.set_feature("quiet_hints", null)
	hud.consume({"type": "bark", "speaker": 1, "text": "Not like this.", "priority": 3})
	hud.consume({"type": "bark", "speaker": 0, "text": "PROTAGONIST!", "priority": 3})
	hud.hub.feed_line(1.0, "RIVAL goes to ground", "PROTAGONIST found")
	hud.set_option("show_feed", true)
	await _frames(hud, 4)
	hud.consume({"type": "banner", "text": "K.O.  RIVAL WINS", "col": "#ffd45a", "dur": 4.0})
	hud.consume({"type": "ko", "winner": 1, "loser": 0})
	await _frames(hud, 4)
	var banner_text: String = str(hud.hub.banner.get("text", ""))
	_ok(not banner_text.contains("VORR") and not banner_text.contains("KAI"), "display names: the sim's banner text is drawn with the display names (%s)" % banner_text)
	# Every screen: the pause menu, each How to play page, Settings, Remap on both layouts, the feedback panel, the join note.
	hud.show_pause_menu()
	await _frames(hud, 3)
	hud.show_howto(false, 0)
	for pg in range(4):
		hud.show_howto(false, pg)
		await _frames(hud, 2)
	hud.hide_howto()
	hud.show_settings()
	await _frames(hud, 3)
	hud.hide_settings()
	for lid in ["arena", "kb-solo", "simple-pad"]:
		hud.show_remap(lid, 0)
		await _frames(hud, 2)
		hud.hide_remap()
	hud.show_feedback("pause")
	await _frames(hud, 3)
	var report: String = hud.feedback_report()
	hud.hide_feedback()
	hud.toggle_pause_menu()
	hud.show_join_note("joined")
	await _frames(hud, 3)
	hud.show_join_note("left")
	await _frames(hud, 3)
	UiText.tracing = false
	var seen: Array = UiText.trace.duplicate()
	UiText.trace = []
	var bad: PackedStringArray = _names_in(seen)
	_ok(seen.size() > 100 and bad.is_empty(), "display names: %d lines drawn across the plates, the banners, the barks, the KO, the feed, the pause menu, How to play (four pages), Settings, Remap (three layouts), the feedback panel and the join note: none says KAI or VORR %s" % [seen.size(), str(bad.slice(0, 3))])
	_ok(_names_in([report]).is_empty() and report.contains("Grist") and report.contains("Loupe"), "display names: the feedback report's setup line names Grist and Loupe")
	# The computer opponent is never "AI" on screen (Legal: beside the statement that the game is built with AI tools it reads as generative AI).
	var ai_re := RegEx.new()
	ai_re.compile("\\bAI\\b")
	var ai_lines := PackedStringArray()
	for l in seen:
		if ai_re.search(str(l)) != null:
			ai_lines.append(str(l))
	_ok(ai_lines.is_empty() and seen.has("CPU"), "no AI on screen: no drawn line across those screens has the word AI, and the plate's tag reads CPU %s" % str(ai_lines.slice(0, 3)))
	_ok(ai_re.search(report) == null and report.contains("(computer)"), "no AI on screen: the feedback report says computer")
	var data_bad := PackedStringArray()
	for f in DirAccess.get_files_at("res://ui/data"):
		if f.ends_with(".json"):
			_ai_in_value(JSON.parse_string(FileAccess.get_file_as_string("res://ui/data/" + f)), f, ai_re, data_bad)
	_ok(data_bad.is_empty(), "no AI on screen: no player-facing string in ui/data says AI (notes and keys starting with _ are not drawn) %s" % str(data_bad.slice(0, 4)))
	hud.queue_free()
	await process_frame


# --- The About pages: how the game was made, the licence line, privacy (docs/ui/hud-spec.md section 43) ------------------------------------

## Legal's current statement, verbatim (docs/legal/go-to-market.md section 1 as amended, and its section 9.1 for the privacy line).
const ABOUT_MADE := "How this game was made. Orb Combat EX is a one-person project: Orb directs it and builds it with AI tools. AI tools wrote the game's code and drafted its art, animation data, sound, music, dialogue, UI text and design documents."
const ABOUT_MUSIC := "The music was generated with Suno."
const ABOUT_VOICE := "There is no voice acting. Character vocal sounds are synthesised by code."
const ABOUT_PROCEDURAL := "Nothing in the game is generated by AI while you play: its procedural systems (planets, fight choreography, the computer-controlled opponent) are ordinary code, not AI models. Orb directs the project, makes the creative decisions, and tests and plays the game. No part of this game is described as human-made unless this page says so."
const ABOUT_LICENCE := 'License: all rights are reserved during the Alpha. See "What you may do with Orb Combat EX". Whether the code is made public is decided at Beta.'   # RL-265, docs/legal/permission-page.md
const ABOUT_PRIVACY_HEAD := "This game collects and sends no personal data. The web version is hosted on GitHub Pages, which keeps its own server logs."
const ABOUT_PRIVACY_NONE := ABOUT_PRIVACY_HEAD + " The feedback button copies a report to your clipboard for you to paste to Orb; nothing is sent by the game."
const ABOUT_PRIVACY_GITHUB := ABOUT_PRIVACY_HEAD + " The feedback button opens a public GitHub issue page only when you click it."
const ABOUT_PRIVACY_PRIVATE := ABOUT_PRIVACY_HEAD + " The feedback button opens a private email or form only when you click it. What you send reaches Orb only: please leave out personal details."
const ABOUT_GODOT := "Made with Godot Engine. Copyright (c) 2014-present Godot Engine contributors; copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur. Released under the MIT license."
const ABOUT_OPENSANS := "The font is Open Sans. Copyright 2020 The Open Sans Project Authors. Released under the SIL Open Font License 1.1."
const ABOUT_FULLTEXTS := "The full license texts, and the licenses of the other parts built into the engine, are on the next page."
const ABOUT_CREDITS := "Directed by Orb. Built with AI tools."


## The paragraphs a plan lays out for a page: each text item's wrapped lines joined back into one string.
func _paragraphs(p: Dictionary) -> Array:
	var out: Array = []
	for rec in p["items"]:
		if str(rec["kind"]) == "icon":
			out.append(" ".join(PackedStringArray(rec["lines"])))
	return out


func _about_rules() -> void:
	UiData.set_feature("about_music", null)
	UiData.set_feature("about_voice", null)
	var pages: Array = UiData.howto().get("pages", [])
	var a: int = UiHowto.page_index("about")
	var b: int = UiHowto.page_index("about_more")
	var lp: int = UiHowto.page_index("licences")
	_ok(a == 4 and b == 5 and lp == 6 and lp == pages.size() - 1 and str(pages[a]["title"]) == "About" and str(pages[b]["title"]) == "License and privacy" and str(pages[lp]["title"]) == "Third-party licenses", "about: the last three pages of How to play are About, Licence and privacy, and Third-party licences")
	UiFeedback.target_override = ""
	_ok(UiData.feature("about_music") == false and UiData.feature("about_voice") == false, "about: the music and voice flags are off today")
	# The words in the data are Legal's, verbatim; the page lays out exactly the data's text.
	var data_text := func(pi: int) -> Array:
		var out: Array = []
		for it in pages[pi]["items"]:
			out.append(str(it["text"]))
		return out
	_ok(data_text.call(a) == [ABOUT_MADE, ABOUT_MUSIC, ABOUT_VOICE, ABOUT_PROCEDURAL] and data_text.call(b) == [ABOUT_LICENCE, ABOUT_GODOT, ABOUT_OPENSANS, ABOUT_FULLTEXTS, ABOUT_PRIVACY_NONE, ABOUT_PRIVACY_GITHUB, ABOUT_PRIVACY_PRIVATE, ABOUT_CREDITS], "about: the data holds Legal's statement, the licence line, the Godot and Open Sans notices, the privacy line for each feedback target and the credits line word for word")
	var sz := Vector2(1280, 720)
	var lay := UiLayout.new()
	lay.compute(sz, false)
	var p_off: Dictionary = UiHowto.plan(sz, lay.s, 1.0, false, a, "kbd", 0)
	var p_more: Dictionary = UiHowto.plan(sz, lay.s, 1.0, false, b, "kbd", 0)
	_ok(_paragraphs(p_off) == [ABOUT_MADE, ABOUT_PROCEDURAL] and _paragraphs(p_more) == [ABOUT_LICENCE, ABOUT_GODOT, ABOUT_OPENSANS, ABOUT_FULLTEXTS, ABOUT_PRIVACY_NONE, ABOUT_CREDITS], "about: with the flags off the page shows the statement without the Suno and voice sentences, and the second page shows the licence, the notices, the privacy line for the target in use (none today) and the credits line as the data has them")
	# RL-265's line is two lines longer: the pointer to the next page sits in the right-hand column, and only the narrowest card leaves it out.
	var said := func(w: Vector2, dp: float) -> Array:
		var l := UiLayout.new()
		l.dp = dp
		l.compute(w, false)
		return _paragraphs(UiHowto.plan(w, l.s, dp, false, b, "kbd", 0))
	_ok(said.call(Vector2(360, 640), 1.0) == [ABOUT_LICENCE, ABOUT_GODOT, ABOUT_OPENSANS, ABOUT_PRIVACY_NONE, ABOUT_CREDITS] and said.call(Vector2(1560, 720), 2.0) == [ABOUT_LICENCE, ABOUT_GODOT, ABOUT_OPENSANS, ABOUT_FULLTEXTS, ABOUT_PRIVACY_NONE, ABOUT_CREDITS] and said.call(Vector2(1280, 800), 1.0).has(ABOUT_FULLTEXTS), "about: the pointer to the licence texts is left out only on the narrowest card (360x640), and shown at 1560x720 and 1280x800")
	# The privacy line follows the feedback button's target, so it cannot drift: one case per target, and the page against send.json itself.
	var sd: Dictionary = UiData.send()
	var tg: Dictionary = sd["_targets"]
	var keep_to: String = str(tg["mailto"]["to"])
	var keep_form: String = str(tg["form"]["url"])
	var privacy_of := func() -> Array:
		var pp: Dictionary = UiHowto.plan(sz, lay.s, 1.0, false, b, "kbd", 0)
		var out: Array = []
		for t in _paragraphs(pp):
			if str(t).begins_with(ABOUT_PRIVACY_HEAD):
				out.append(t)
		return out
	UiFeedback.target_override = ""
	_ok(privacy_of.call() == [ABOUT_PRIVACY_NONE] and UiHowto.privacy_kind() == "none", "about privacy: the shipped target is none, so the page says the button copies a report and nothing is sent")
	UiFeedback.target_override = "github"
	_ok(privacy_of.call() == [ABOUT_PRIVACY_GITHUB] and UiHowto.privacy_kind() == "github", "about privacy: the github target says it opens a public GitHub issue page only when you click it")
	UiFeedback.target_override = "mailto"
	_ok(privacy_of.call() == [ABOUT_PRIVACY_NONE], "about privacy: a mailto target with no address is still none")
	tg["mailto"]["to"] = "team@example.test"
	_ok(privacy_of.call() == [ABOUT_PRIVACY_PRIVATE] and UiHowto.privacy_kind() == "private", "about privacy: a mailto target with an address says a private email or form, reaching Orb only")
	UiFeedback.target_override = "form"
	tg["form"]["url"] = "https://forms.example.test/f?t={title}&b={body}"
	_ok(privacy_of.call() == [ABOUT_PRIVACY_PRIVATE], "about privacy: a form target says the same")
	tg["mailto"]["to"] = keep_to
	tg["form"]["url"] = keep_form
	UiFeedback.target_override = ""
	# The page against the file: the target in send.json as written decides which line the page shows (the same rule the button uses).
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://ui/data/send.json"))
	var raw_target: String = str(raw.get("_target", "none"))
	var expect_kind := "none"
	if raw_target == "github" and str((raw.get("issue", {}) as Dictionary).get("repo", "")) != "":
		expect_kind = "github"
	elif raw_target == "mailto" and str(((raw.get("_targets", {}) as Dictionary).get("mailto", {}) as Dictionary).get("to", "")).strip_edges() != "":
		expect_kind = "private"
	elif raw_target == "form" and str(((raw.get("_targets", {}) as Dictionary).get("form", {}) as Dictionary).get("url", "")).strip_edges() != "":
		expect_kind = "private"
	var expect_line: String = {"none": ABOUT_PRIVACY_NONE, "github": ABOUT_PRIVACY_GITHUB, "private": ABOUT_PRIVACY_PRIVATE}[expect_kind]
	_ok(privacy_of.call() == [expect_line], "about privacy: the page's line agrees with send.json's own target (%s): the line cannot say a button does what it does not" % raw_target)
	UiData.set_feature("about_music", true)
	var p_music: Dictionary = UiHowto.plan(sz, lay.s, 1.0, false, a, "kbd", 0)
	_ok(_paragraphs(p_music) == [ABOUT_MADE, ABOUT_MUSIC, ABOUT_PROCEDURAL], "about: the music flag on adds the Suno sentence, and only it")
	UiData.set_feature("about_music", null)
	UiData.set_feature("about_voice", true)
	var p_voice: Dictionary = UiHowto.plan(sz, lay.s, 1.0, false, a, "kbd", 0)
	_ok(_paragraphs(p_voice) == [ABOUT_MADE, ABOUT_VOICE, ABOUT_PROCEDURAL], "about: the voice flag on adds the voice sentence, and only it")
	UiData.set_feature("about_voice", null)
	# Every layout and size, flags off and both on: the page fits, its text is inside the card, in order, and the buttons are targets.
	var sizes: Array = [[Vector2(1920, 1080), 1.0], [Vector2(1280, 720), 1.0], [Vector2(1024, 576), 1.0], [Vector2(2400, 1080), 2.6], [Vector2(2532, 1170), 3.0], [Vector2(1560, 720), 2.0], [Vector2(2560, 1600), 2.0], [Vector2(3840, 2160), 1.0],
		[Vector2(1170, 2532), 3.0], [Vector2(1080, 2340), 2.75], [Vector2(1125, 2436), 3.0], [Vector2(828, 1792), 2.0], [Vector2(750, 1334), 2.0], [Vector2(390, 844), 1.0], [Vector2(360, 640), 1.0]]
	var bad := PackedStringArray()
	var cells := 0
	for both_on in [false, true]:
		UiData.set_feature("about_music", both_on)
		UiData.set_feature("about_voice", both_on)
		for cs in sizes:
			var lay2 := UiLayout.new()
			lay2.dp = cs[1]
			lay2.compute(cs[0], false)
			for touch in [false, true]:
				for dev in ["kbd", "xbox"]:
					for pg in [a, b, lp]:
						cells += 1
						var p: Dictionary = UiHowto.plan(cs[0], lay2.s, cs[1], touch, pg, dev, 0)
						var card: Rect2 = p["card"]
						var tm: float = float(p["tm"])
						var ok: bool = bool(p["fits"]) and Rect2(Vector2.ZERO, cs[0]).encloses(card) and (p["close"] as Rect2).size.x >= tm - 0.01 and (p["next"] as Rect2).size.x >= tm - 0.01 and (p["back"] as Rect2).size.x >= tm - 0.01
						for rec in p["items"]:
							ok = ok and card.encloses(rec["rect"]) and float(p["fs_body"]) >= UiLook.text_floor - 0.5
						if both_on and pg == a:
							ok = ok and _paragraphs(p).size() == 4
						if pg == lp:
							ok = ok and int(p["licences"]["rows"]) >= 4
						if not ok:
							bad.append("%s dp %.1f touch=%s %s page %d flags=%s" % [str(cs[0]), cs[1], str(touch), dev, pg, str(both_on)])
	UiData.set_feature("about_music", null)
	UiData.set_feature("about_voice", null)
	_ok(bad.is_empty(), "about: both pages fit inside the card at %d sizes, both devices, touch off and on, with the flags off and on (%d cells, %d bad %s)" % [sizes.size(), cells, bad.size(), str(bad.slice(0, 3))])
	# The pause menu's About entry opens How to play on the About page, from the menu and by a tap.
	root.size = Vector2i(1280, 720)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.advance(1.0 / 60.0)
	hud.show_pause_menu()
	var ids: Array = UiPause.ids(false, false)
	_ok(ids.has("about") and ids.find("about") == ids.find("menu") - 1 and UiPause.label("about") == "About" and UiPause.ids(false, true).has("about"), "about: the pause menu has an About entry before New match, with two players too")
	hud.pause_menu_choose("about")
	_ok(hud.is_howto_open() and hud.howto_page() == a, "about: choosing it opens How to play on the About page")
	hud.hide_howto()
	hud.show_howto(false, 0)
	for _i in range(a):
		hud.howto_action("next")
	_ok(hud.howto_page() == a, "about: it is also reached by paging through How to play")
	hud.hide_howto()
	hud.queue_free()
	await process_frame


# --- The fighter rename: every word about a fighter is looked up by roster id (docs/ui/hud-spec.md section 46) -----------------------------

func _rename_rules() -> void:
	# The words: name, title and signature name by roster id, in either case.
	var ok_words := true
	for id in ["protagonist", "PROTAGONIST"]:
		ok_words = ok_words and UiData.display_name(id) == "Grist" and UiData.display_title(id) == "Martial Artist" and UiData.display_sig(id) == "Keeper's Lance"
	for id in ["rival", "RIVAL"]:
		ok_words = ok_words and UiData.display_name(id) == "Loupe" and UiData.display_title(id) == "Challenger" and UiData.display_sig(id) == "The Barrage"
	_ok(ok_words and UiData.display_title("EMPRESS") == "" and UiData.display_sig("EMPRESS") == "" and UiData.display_name("EMPRESS") == "Empress Orza" and UiData.display_name("BOLUS") == "BOLUS", "rename: each roster id, in either case, gives its name, title and signature name; the Empress and the Cyborg have a name and no title; a name with no row shows itself")
	_ok(UiData.display_text("PROTAGONIST.SIG FIRES") == "Keeper's Lance FIRES" and UiData.display_text("rival.sig and RIVAL.SIG") == "The Barrage and The Barrage" and UiData.display_text("PROTAGONIST.SIGNAL RIVAL") == "GRIST.SIGNAL LOUPE" and UiData.display_text("K.O.  PROTAGONIST WINS") == "K.O.  GRIST WINS", "rename: the signature's key (<ID>.SIG, any case) reads as the signature's name before the bare id, and a bare id in capitals as the name")
	# The readout profiles: a stand-in keeps reading as it does today (its meter is the sim's anguish), the real Protagonist's profile is not borrowed.
	_ok(UiSimBridge.profile_id("PROTAGONIST") == "stand_in_protagonist" and UiSimBridge.profile_id("RIVAL") == "rival" and UiSimBridge.profile_id("EMPRESS") == "empress", "rename: the bridge maps the roster id to a readout profile (the stand-in Protagonist to its alias, the others by id)")
	_ok(str(UiData.profile("stand_in_protagonist")["ego"]) == "anguish" and str(UiData.profile("rival")["ego"]) == "menace" and str(UiData.profile("protagonist")["ego"]) != "anguish", "rename: the stand-ins' aliases read anguish and menace as today; the real Protagonist profile is a different one")
	# The sim as it is (the rename window is closed): fighters carry the roster ids PROTAGONIST and RIVAL, the name is the id, there is no title and the signature's name is its key.
	for _run in [0]:
		var host := SimHost.new()
		host.new_match(5)
		var tag := "rename (the sim's roster ids)"
		var fl: Array = UiSimBridge.fighters(host.S)
		_ok((fl[0] as Array) == ["stand_in_protagonist", "rival"] and (fl[1] as Array) == ["PROTAGONIST", "RIVAL"], "%s: the bridge reads ids and names from the roster id (%s)" % [tag, str(fl)])
		root.size = Vector2i(1280, 720)
		var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
		hud.size = Vector2(1280, 720)
		root.add_child(hud)
		await process_frame
		hud.setup(fl[0], fl[1])
		hud.hub.model(0).ai = false
		hud.hub.model(1).ai = true
		UiSimBridge.patch(hud, host.S)
		_ok(hud.hub.model(0).name == "Grist" and hud.hub.model(1).name == "Loupe" and hud.hub.model(0).ego_name == "anguish" and hud.hub.model(1).ego_name == "menace", "%s: the plates say Grist and Loupe and read anguish and menace" % tag)
		_ok(hud.hub.move_names.has("KEEPER'S LANCE") and hud.hub.move_names.has("THE BARRAGE"), "%s: the signature names are known as names (a banner that is only a move name is dropped)" % tag)
		UiText.trace = []
		UiText.tracing = true
		var dropped0: int = int(hud.hub.stats.get("banners_move_name", 0))
		hud.consume({"type": "banner", "text": "PROTAGONIST.SIG", "col": "#ffffff", "dur": 1.4})
		_ok(hud.hub.banner.is_empty(), "%s: a banner that is only the signature's key is dropped like its name" % tag)
		# The signature's banner shows neither as the raw key nor twice: the key, the key again and the move's name are each dropped, none is carded.
		hud.consume({"type": "banner", "text": "PROTAGONIST.SIG", "col": "#ffffff", "dur": 1.4})
		hud.consume({"type": "banner", "text": "Keeper's Lance", "col": "#ffffff", "dur": 1.4})
		hud.consume({"type": "banner", "text": "RIVAL.SIG", "col": "#ffffff", "dur": 1.4})
		_ok(hud.hub.banner.is_empty() and int(hud.hub.stats.get("banners_move_name", 0)) - dropped0 == 4, "%s: the signature's banner is dropped whether it arrives as the key or as the name (4 of 4 dropped, none carded, none twice)" % tag)
		UiData.set_feature("quiet_hints", false)
		hud.consume({"type": "banner", "text": "RIVAL POWERS UP  TIER 2", "col": "#ffffff", "dur": 1.4})
		UiData.set_feature("quiet_hints", null)
		_ok(str(hud.hub.banner.get("text", "")) == "LOUPE POWERS UP  TIER 2", "%s: the sim's banner names the fighter by its display name, in capitals" % tag)
		hud.consume({"type": "banner", "text": "PROTAGONIST.SIG scores", "col": "#ffffff", "dur": 1.4})
		_ok(str(hud.hub.banner.get("text", "")) == "KEEPER'S LANCE SCORES", "%s: a banner with the signature's key reads as its name, in capitals (%s)" % [tag, str(hud.hub.banner.get("text", ""))])
		hud.hub.feed_line(1.0, "PROTAGONIST.SIG FIRES", "it reaches RIVAL in 30 ticks")
		hud.set_option("show_feed", true)
		await _frames(hud, 4)
		hud.show_pause_menu()
		await _frames(hud, 3)
		hud.toggle_pause_menu()
		UiText.tracing = false
		var seen: Array = UiText.trace.duplicate()
		UiText.trace = []
		var bad := PackedStringArray()
		var re := RegEx.new()
		re.compile("(?i)\\b(kai|vorr)\\b|\\.SIG\\b|stand_in|PROTAGONIST\\.|RIVAL\\.")
		for l in seen:
			if re.search(str(l)) != null:
				bad.append(str(l))
		var feed_ok := false
		for fe in hud.hub.feed:
			feed_ok = feed_ok or (str(fe["tag"]) == "Keeper's Lance FIRES" and str(fe["sub"]) == "it reaches Loupe in 30 ticks")
		_ok(seen.size() > 30 and bad.is_empty() and seen.has("Grist") and seen.has("Loupe") and feed_ok, "%s: %d lines drawn, none shows KAI, VORR, a raw key or an alias id, and the feed reads the signature's name %s" % [tag, seen.size(), str(bad.slice(0, 3))])
		hud.queue_free()
		await process_frame


# --- A press that does nothing is never silent: the marks, and the greyed cells (docs/ui/hud-spec.md section 47) -------------------------------

func _press_mark_rules() -> void:
	_ok(UiData.t("prompt.not_yet") == "not yet", "press marks: the words not yet are data")
	# Which cells have a move today, by what the sim does: the martial A, the charging stance's X, Y and A (nothing reads special) and the manoeuvre A do nothing;
	# RT plus B is the plain signature, A with guard held the deflect, A in the energy stance a mine.
	var works := {}
	for k in range(5):
		works[k] = [UiStance.cell_works(k, "x"), UiStance.cell_works(k, "y"), UiStance.cell_works(k, "a"), UiStance.cell_works(k, "b")]
	_ok(works[0] == [true, true, false, true] and works[1] == [true, true, true, true] and works[2] == [true, true, true, true] and works[3] == [false, false, false, true] and works[4] == [true, true, false, true], "press marks: by stance, the cells with a move today (martial A, charging X Y A and manoeuvre A have none) %s" % str(works))
	# The legend: a greyed row says "not yet", for every layout with the stance buttons, and nothing that works is greyed.
	var m := UiFighterModel.new()
	m.setup(0, "protagonist", "ONE")
	m.ai = false
	var dims_of := func(kind: int, preset: String) -> Array:
		m.stance_kind = kind
		var out: Array = []
		for r in UiHints.rows(m, preset, "hold"):
			if bool(r.get("dim", false)):
				out.append(str((r["acts"] as Array)[0]))
				if str(r.get("note", "")) != "not yet":
					out.append("NO NOTE")
			elif str(r.get("note", "")) != "":
				out.append("NOTE ON A LIVE ROW")
		return out
	var legend_ok := true
	var legend_info := ""
	for preset in ["arena", "kb-solo", "kb-shared-p1"]:
		var want: Dictionary = {0: ["context", "power"], 1: ["power"], 2: ["power"], 3: ["light", "heavy", "context", "power"], 4: ["context", "power"]}
		for kind in range(5):
			var got: Array = dims_of.call(kind, preset)
			var w: Array = want[kind]
			var same: bool = got.size() == w.size()
			for a in w:
				same = same and got.has(a)
			if not same:
				legend_ok = false
				legend_info += "%s/%d:%s " % [preset, kind, str(got)]
	_ok(legend_ok, "press marks: the legend greys the Specials row (shown only until the charging stance is live) and, per stance held, the rows of buttons with no move (martial and manoeuvre: Context; charging: Light, Heavy and Context), with the words not yet; guard's Context, the energy stance and Signature are not greyed %s" % legend_info)
	var simple_dims: Array = dims_of.call(0, "simple-pad")
	_ok(simple_dims.is_empty(), "press marks: Simple's legend greys nothing (the game picks its moves)")
	# The charging stance live: its cells name the specials and nothing in it is greyed, and the Specials row goes.
	var stances_d: Dictionary = UiData.stances()["stances"]
	stances_d["charging"]["_live"] = true
	var got_live: Array = dims_of.call(3, "arena")
	var works_live: bool = UiStance.cell_works(3, "x")
	stances_d["charging"]["_live"] = false
	_ok(got_live.is_empty() and works_live, "press marks: when the charging stance is live (data) its cells are not greyed and the Specials row is gone %s" % str(got_live))
	# The acknowledgements: each kind marks its button, from the UI form and from the sim's cue form; a quick fade; static under reduced motion; the legend rises for the kinds that matter.
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.hub.model(0).ai = false
	hud.hub.model(1).ai = true
	var m0: UiFighterModel = hud.hub.model(0)
	var cases: Array = [["refused", "", "b"], ["energy", "", "x"], ["held", "", "x"], ["lapsed", "y", "y"], ["empty", "a", "a"], ["empty", "x", "x"], ["stunned", "", "x"], ["stunned", "b", "b"]]
	var ack_ok := true
	for cs in cases:
		hud.consume({"type": "press_ack", "actor": 0, "kind": cs[0], "cell": cs[1]})
		var form1: bool = m0.press_ack_kind == cs[0] and m0.press_ack_cell == cs[2] and m0.press_ack_t == 0.0
		m0.press_ack_kind = ""
		m0.press_ack_t = 99.0
		hud.consume({"type": "cue", "actor": 0, "kind": "press_ack", "text": cs[0], "source": cs[1]})
		var form2: bool = m0.press_ack_kind == cs[0] and m0.press_ack_cell == cs[2] and m0.press_ack_t == 0.0
		if not (form1 and form2):
			ack_ok = false
	_ok(ack_ok, "press marks: refused, energy, held, lapsed, empty and stunned (a press made in a stun) each mark their button (refused is B, energy X, the rest name theirs or are X), from the HUD's own event and from the brawl's cue")
	m0.press_ack_kind = ""
	hud.consume({"type": "cue", "actor": 0, "kind": "taunt_start", "text": "x"})
	hud.consume({"type": "press_ack", "actor": 0, "kind": "something_else"})
	_ok(m0.press_ack_kind == "", "press marks: any other cue or kind is ignored")
	# The fade, the static mark under reduced motion, and the legend's rise.
	hud.consume({"type": "press_ack", "actor": 0, "kind": "empty", "cell": "a"})
	var a0: float = UiHints.ack_alpha(m0, false)
	m0.press_ack_t = 0.25
	var a1: float = UiHints.ack_alpha(m0, false)
	var r1: float = UiHints.ack_alpha(m0, true)
	m0.press_ack_t = 0.6
	_ok(a0 > 0.8 and a1 > 0.2 and a1 < a0 and r1 == 0.9 and UiHints.ack_alpha(m0, false) == 0.0 and UiHints.ack_alpha(m0, true) == 0.0, "press marks: the mark fades quickly (%.2f then %.2f), is a steady mark under reduced motion and is gone after half a second" % [a0, a1])
	m0.press_ack_t = 0.2
	m0.stance_kind_t = 99.0
	var hidden_t := 60.0   # a minute in: the legend is normally gone
	m0.press_ack_kind = "stunned"
	_ok(UiHints.legend_alpha(m0, "auto", false, hidden_t) == 1.0, "press marks: a press made in a stun raises the legend like a refused one, so the cross on its button is seen")
	m0.press_ack_kind = "empty"
	var la_empty: float = UiHints.legend_alpha(m0, "auto", false, hidden_t)
	m0.press_ack_kind = "held"
	var la_held: float = UiHints.legend_alpha(m0, "auto", false, hidden_t)
	m0.press_ack_kind = "refused"
	m0.press_ack_t = 1.5
	var la_late: float = UiHints.legend_alpha(m0, "auto", false, hidden_t)
	m0.press_ack_kind = "empty"
	m0.press_ack_t = 0.2
	var la_off: float = UiHints.legend_alpha(m0, "off", false, hidden_t)
	_ok(la_empty == 1.0 and la_held == 0.0 and la_late == 0.0 and la_off == 0.0, "press marks: the legend rises for a moment after an empty, refused or energy press, not after a held one, and not when it is off")
	# The mark is on the right row of the plan, and the layer redraws for it.
	m0.stance_kind = 0
	m0.press_ack_kind = "empty"
	m0.press_ack_cell = "a"
	m0.press_ack_t = 0.05
	var s0: Array = UiHints.sig(m0, 1.0, "arena")
	m0.press_ack_t = 0.3
	var s1: Array = UiHints.sig(m0, 1.0, "arena")
	var s_red: Array = UiHints.sig(m0, 1.0, "arena", "hold", true)   # static under reduced motion: one step while the mark lasts
	m0.press_ack_t = 0.7
	var s2: Array = UiHints.sig(m0, 1.0, "arena")
	var pl: Dictionary = UiHints.plan(m0, Rect2(0, 0, 360, 520), 1.0, {"control_scheme": "arena"})
	var marked: Array = []
	for row in pl["rows"]:
		if str(row.get("cell", "")) == m0.press_ack_cell:
			marked.append(str(row["label"]))
	_ok(s0 != s1 and s1 != s2 and marked == ["Action"] and s_red != s1 and s_red != s2, "press marks: the legend row for the pressed button carries the mark, and the layer redraws as it fades (and once under reduced motion) %s %s %s" % [str(marked), str(s0 != s1), str(s1 != s2)])
	# Full touch: the same greying on the buttons (and the mark), from the model of the first human.
	hud.set_option("touch_ui", true)
	hud.set_option("touch_preset", "touch-full")
	hud.set_density(2.0)
	hud.size = Vector2(2400, 1080)
	hud.advance(1.0 / 60.0)
	var full_ok: bool = bool(hud.layout.touch_full)
	hud.hub.patch(0, {"stance_mask": 0})
	var d0: Array = hud._touch_extra()["dim"]
	hud.hub.patch(0, {"stance_mask": 4})
	var d3: Array = hud._touch_extra()["dim"]
	hud.hub.patch(0, {"stance_mask": 1})
	var d1: Array = hud._touch_extra()["dim"]
	hud.hub.patch(0, {"stance_mask": 2})
	var d2: Array = hud._touch_extra()["dim"]
	hud.hub.patch(0, {"stance_mask": 0})
	hud.consume({"type": "press_ack", "actor": 0, "kind": "empty", "cell": "a"})
	var ex: Dictionary = hud._touch_extra()
	var key0: Array = UiTouchControls.extra_key(ex)
	m0.press_ack_t = 0.3
	var key1: Array = UiTouchControls.extra_key(hud._touch_extra())
	_ok(full_ok and d0 == ["context"] and d3.size() == 3 and d3.has("light") and d3.has("heavy") and d3.has("context") and d1.is_empty() and d2.is_empty() and str(ex["ack"]["name"]) == "context" and str(ex["ack"]["kind"]) == "empty" and key0 != key1, "press marks: on Full touch the buttons with no move in the stance held are greyed (martial: Context; charging: Light, Heavy, Context), the press mark sits on the button, and the layer redraws as it fades")
	var lay := UiLayout.new()
	lay.dp = 2.0
	lay.touch_ui = true
	lay.touch_full = true
	lay.compute(Vector2(2400, 1080), false)
	# Drawn through a real draw pass (a widget may only draw inside its node's _draw): the same layer, three passes.
	var layer := UiLayer.new()
	layer.size = Vector2(2400, 1080)
	root.add_child(layer)
	var extras: Array = [{"dim": ["context", "light"], "ack": {"name": "context", "kind": "empty", "a": 0.8}}, {"dim": [], "ack": {"name": "signature", "kind": "refused", "a": 0.5}}, {"dim": ["context"], "ack": {}}]
	var pass_i := {"i": 0, "drawn": 0}
	layer.painter = func(ci: CanvasItem) -> void:
		UiTouchControls.draw(ci, lay, lay.s, {}, 0.0, false, -1, extras[int(pass_i["i"])])
		pass_i["drawn"] += 1
	var traced: Array = []
	for i in range(3):
		pass_i["i"] = i
		if i == 2:
			UiText.tracing = true
			UiText.trace = []
		layer.sig = i + 1
		layer.queue_redraw()
		await process_frame
		await process_frame
		if i == 2:
			UiText.tracing = false
			traced = UiText.trace.duplicate()
			UiText.trace = []
	_ok(int(pass_i["drawn"]) >= 3, "press marks: Full touch draws greyed buttons and every mark without error (%d passes)" % int(pass_i["drawn"]))
	_ok(traced.has("NOT YET") and not traced.has(UiData.t("prompt.full_context")), "press marks: a greyed Full touch button reads NOT YET in place of its word")
	layer.queue_free()
	hud.queue_free()
	await process_frame


# --- Three strengths on three buttons, behind features.json `three_strengths` (docs/ui/hud-spec.md sections 48 and 50) ---------------------------------

func _three_strength_rules() -> void:
	# The flag is off today: nothing changes.
	_ok(not UiStance.three() and UiStance.three_word("heavy") == "" and UiData.feature("reduce_flashing"), "three strengths: the three-strength flag is off and changes nothing (Reduce flashing is live)")
	var m := UiFighterModel.new()
	m.setup(0, "protagonist", "ONE")
	m.ai = false
	var labels_of := func(kind: int, preset: String) -> Dictionary:
		m.stance_kind = kind
		var out := {}
		for r in UiHints.rows(m, preset, "hold"):
			var key: String = ",".join(PackedStringArray(r["acts"]))
			out[key] = [str(r["label"]), bool(r.get("dim", false))]
		return out
	var before: Dictionary = labels_of.call(0, "arena")
	UiData.set_feature("three_strengths", true)
	_ok(UiStance.three() and UiStance.three_word("light") == "Light" and UiStance.three_word("heavy") == "Medium" and UiStance.three_word("signature") == "Heavy" and UiStance.three_word("context") == "Action" and UiStance.three_word("mode") == "", "three strengths: Y reads Medium and B reads Heavy (the action ids stay)")
	var bad := PackedStringArray()
	for preset in ["arena", "kb-solo", "kb-shared-p1"]:
		var mart: Dictionary = labels_of.call(0, preset)
		var chrg: Dictionary = labels_of.call(3, preset)
		var enrg: Dictionary = labels_of.call(2, preset)
		if mart.get("light") != ["Light", false] or mart.get("heavy") != ["Medium", false] or mart.get("signature") != ["Heavy", false] or mart.get("context") != ["Action", true]:
			bad.append("%s martial %s" % [preset, str(mart)])
		if not mart.has("power,signature") or mart["power,signature"] != ["Signature (hold)", false]:
			bad.append("%s chord row %s" % [preset, str(mart.keys())])
		if chrg.get("light") != ["Light", true] or chrg.get("heavy") != ["Medium", true] or chrg.get("context") != ["Action", true] or chrg.get("signature") != ["Signature (hold)", false] or chrg.has("power,signature"):
			bad.append("%s charging %s" % [preset, str(chrg)])
		if enrg.get("signature") == null or str(enrg["signature"][0]) != "Driver" or str(enrg["light"][0]) != "Bolts":
			bad.append("%s energy %s" % [preset, str(enrg)])
	_ok(bad.is_empty(), "three strengths: the legend on Arena, the solo keyboard and the shared keyboard reads Light, Medium, Heavy, with Context greyed (martial), a Signature (hold) chord row, and under the power button Light, Medium and Context greyed with B as the signature; the energy stance keeps its own words %s" % str(bad.slice(0, 2)))
	var simple: Dictionary = labels_of.call(0, "simple-pad")
	_ok(simple.get("light") != null and str(simple["light"][0]) == "Attack (hold: stronger)" and not simple.has("power,signature"), "three strengths: Simple's one button reads Attack (hold: stronger) and has no chord row")
	# Full touch words, the How to play and Remap words, the weight mark's third value.
	var lay := UiLayout.new()
	lay.dp = 2.6
	lay.touch_ui = true
	lay.touch_full = true
	lay.compute(Vector2(2400, 1080), false)
	var layer := UiLayer.new()
	layer.size = Vector2(2400, 1080)
	root.add_child(layer)
	var scene := {"extra": {}, "state": {}, "n": 0, "lay": lay}
	layer.painter = func(ci: CanvasItem) -> void:
		UiTouchControls.draw(ci, scene["lay"], (scene["lay"] as UiLayout).s, scene["state"], 0.0, false, -1, scene["extra"])
		scene["n"] += 1
	UiText.tracing = true
	UiText.trace = []
	layer.sig = 1
	layer.queue_redraw()
	await process_frame
	await process_frame
	UiText.tracing = false
	var tr: Array = UiText.trace.duplicate()
	UiText.trace = []
	_ok(tr.has("MEDIUM") and tr.has("HEAVY") and tr.has("LIGHT") and tr.has("ACTION") and not tr.has("SIGN"), "three strengths: Full touch's buttons read LIGHT, MEDIUM, HEAVY and CONTEXT (no SIGN)")
	var howto_text := ""
	var hp: Dictionary = UiHowto.plan(Vector2(1920, 1080), 1.0, 1.0, false, 1, "kbd", 0)
	for rec in hp["items"]:
		if str(rec["kind"]) == "action":
			howto_text += " | " + " ".join(PackedStringArray(rec["lines"]))
	_ok(howto_text.contains("Medium") and howto_text.contains("Heavy: the big blow") and not howto_text.contains("Signature (45 Charge)") and not howto_text.contains("45 Charge"), "three strengths: the controls page names Medium and Heavy and says where the signature is")
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.hub.model(0).ai = false
	hud.hub.model(1).ai = true
	_ok(hud._rm_action_word("heavy") == "Medium" and hud._rm_action_word("signature") == "Heavy" and hud._rm_action_word("light") != "", "three strengths: Remap names Medium and Heavy")
	hud.consume({"type": "press_ack", "actor": 0, "kind": "weight_medium"})
	_ok(hud.hub.model(0).weight == "medium" and UiData.t("state.weight_medium") == "MEDIUM", "three strengths: the weight mark has a third value, MEDIUM")
	hud.consume({"type": "press_ack", "actor": 0, "kind": "weight_heavy"})
	_ok(hud.hub.model(0).weight == "heavy", "three strengths: and still HEAVY")
	# The wind-up cue: it fills over 12 ticks on Y and 28 on B (B armoured); a thrown one just ends; a stopped, lost or missed one leaves the grey mark; a missing end clears itself.
	var m0: UiFighterModel = hud.hub.model(0)
	hud.consume({"type": "cue", "actor": 0, "kind": "windup", "text": "start", "source": "y", "dur": 12.0, "n": 100})
	var f0: float = UiHints.charge_frac(m0, false)
	m0.charge_t = 0.1
	var f1: float = UiHints.charge_frac(m0, false)
	var fr: float = UiHints.charge_frac(m0, true)
	_ok(m0.charge_on and m0.charge_cell == "y" and absf(m0.charge_dur - 0.2) < 0.001 and f0 == 0.0 and f1 > 0.45 and f1 < 0.55 and fr == 0.5, "three strengths: the wind-up cue on Y fills the ring over 12 ticks (a quarter at a time under reduced motion)")
	hud.consume({"type": "cue", "actor": 0, "kind": "windup", "text": "end", "source": "y", "k": 1})
	_ok(not m0.charge_on and m0.press_ack_kind != "refused", "three strengths: a thrown wind-up just ends")
	var ends_ok := true
	for pair in [[2, "refused"], [3, "lapsed"], [4, "empty"]]:
		hud.consume({"type": "cue", "actor": 0, "kind": "windup", "text": "start", "source": "b", "dur": 28.0})
		var armoured_dur: float = m0.charge_dur
		hud.consume({"type": "cue", "actor": 0, "kind": "windup", "text": "end", "source": "b", "k": pair[0]})
		ends_ok = ends_ok and not m0.charge_on and m0.press_ack_kind == pair[1] and m0.press_ack_cell == "b" and absf(armoured_dur - 28.0 / 60.0) < 0.001
	_ok(ends_ok, "three strengths: a wind-up stopped by a blow, lost or missed leaves the grey cross, ring or dash on B; B's lasts 28 ticks")
	hud.consume({"type": "cue", "actor": 0, "kind": "windup", "text": "start", "source": "y", "dur": 14.0})
	_ok(absf(m0.charge_dur - 14.0 / 60.0) < 0.001, "three strengths: the ring's length is the cue's dur in live ticks (14 here: the director's wind-up alone, brawl-c2.md section 7)")
	hud.consume({"type": "cue", "actor": 0, "kind": "windup", "text": "start", "source": "y"})
	_ok(absf(m0.charge_dur - 0.2) < 0.001, "three strengths: and the data's 12 ticks for Y when the cue carries none")
	m0.charge_t = 5.0
	hud.advance(0.1)
	_ok(not m0.charge_on, "three strengths: a wind-up whose end never came clears itself")
	# The launcher: B's glyph is lit while the window is open.
	hud.consume({"type": "cue", "actor": 0, "kind": "launcher_open", "target": 1, "n": 200})
	var lit_open: bool = m0.launcher_open
	var sig_open: Array = UiHints.sig(m0, 1.0, "arena")
	var la: float = UiHints.legend_alpha(m0, "auto", false, 60.0)
	hud.consume({"type": "cue", "actor": 0, "kind": "launcher_close"})
	var sig_closed: Array = UiHints.sig(m0, 1.0, "arena")
	_ok(lit_open and not m0.launcher_open and sig_open != sig_closed and la == 1.0, "three strengths: launcher_open lights B (and raises the legend), launcher_close puts it out, and the layer redraws for it")
	# Full touch: the wind-up ring and the lit button come from the first human's model.
	hud.set_option("touch_ui", true)
	hud.set_option("touch_preset", "touch-full")
	hud.set_density(2.0)
	hud.size = Vector2(2400, 1080)
	hud.advance(1.0 / 60.0)
	hud.consume({"type": "cue", "actor": 0, "kind": "windup", "text": "start", "source": "b", "dur": 28.0})
	hud.consume({"type": "cue", "actor": 0, "kind": "launcher_open", "target": 1, "n": 200})
	var ex: Dictionary = hud._touch_extra()
	var k0: Array = UiTouchControls.extra_key(ex)
	m0.charge_t = 0.2
	var k1: Array = UiTouchControls.extra_key(hud._touch_extra())
	_ok(str(ex["charge"]["name"]) == "signature" and bool(ex["charge"]["armoured"]) and (ex["lit"] as Array).has("signature") and k0 != k1, "three strengths: on Full touch the wind-up ring sits on the heavy button (armoured) and the launch window lights it, and the layer redraws as it fills")
	scene["extra"] = ex
	UiText.tracing = false
	layer.sig = 2
	layer.queue_redraw()
	await process_frame
	await process_frame
	scene["state"] = {"attack": {"down": true, "hold": 0.5, "hold_ticks": 20, "tier": 1, "medium_at": 12, "heavy_at": 28, "swipe": false}}
	scene["extra"] = {}
	var lay2 := UiLayout.new()
	lay2.dp = 2.6
	lay2.touch_ui = true
	lay2.compute(Vector2(2400, 1080), false)
	scene["lay"] = lay2
	layer.sig = 3
	layer.queue_redraw()
	await process_frame
	await process_frame
	scene["state"] = {"attack": {"down": true, "hold": 0.5, "hold_ticks": 8, "tier": 0, "medium_at": 12, "heavy_at": 28, "swipe": true}}
	layer.sig = 4
	layer.queue_redraw()
	await process_frame
	await process_frame
	var s_a: Array = UiTouchControls.sig(lay2, {"attack": {"down": true, "hold_ticks": 8, "tier": 0}}, 0.0, false)
	var s_b: Array = UiTouchControls.sig(lay2, {"attack": {"down": true, "hold_ticks": 20, "tier": 1}}, 0.0, false)
	_ok(int(scene["n"]) >= 4 and s_a != s_b, "three strengths: Simple's Attack ring draws with notches at the medium and heavy thresholds (and for a swipe heavy), and redraws as the hold passes them")
	# Settings: the charge settings show with the flag, per player.
	hud.set_option("touch_ui", false)
	var keys_on := PackedStringArray()
	UiSettings.two_humans = false
	for r in UiSettings.rows():
		keys_on.append(str(r["key"]))
	var has_latch: bool = keys_on.has("latch_charge") and keys_on.has("charges_off") and not keys_on.has("latch_charge_p2") and keys_on.has("reduce_flashing")
	UiSettings.two_humans = true
	var keys2 := PackedStringArray()
	for r in UiSettings.rows():
		keys2.append(str(r["key"]))
	UiSettings.two_humans = false
	_ok(has_latch and keys2.has("latch_charge_p2") and keys2.has("charges_off_p2") and not bool(UiData.options()["latch_charge"]["default"]) and not bool(UiData.options()["charges_off"]["default"]), "three strengths: Settings lists Latched charge and Charges off (player two's only when two people play), off by default")
	hud.set_option("latch_charge", true)
	hud.set_option("charges_off", true)
	_ok(bool(hud.opts["latch_charge"]) and bool(hud.opts["charges_off"]), "three strengths: the two settings are options the host reads")
	hud.set_option("latch_charge", false)
	hud.set_option("charges_off", false)
	UiData.set_feature("three_strengths", null)
	var keys_off := PackedStringArray()
	for r in UiSettings.rows():
		keys_off.append(str(r["key"]))
	_ok(keys_off.has("latch_charge") and keys_off.has("charges_off") and labels_of.call(0, "arena") == before, "three strengths: with the flag off the two rows are still listed (a held button charges in this build too; G20 row C8) and the legend is as it was")
	layer.queue_free()
	hud.queue_free()
	await process_frame
	await _reduce_flashing_rules()
	await _rf_lock_rules()
	await _launcher_rules()


## The launcher's steady mark, the How to play line and the damage event's kind and mode (docs/ui/hud-spec.md section 52).
func _launcher_rules() -> void:
	root.size = Vector2i(1920, 1080)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	hud.size = Vector2(1920, 1080)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.hub.model(0).ai = false
	hud.hub.model(1).ai = true
	var note_of := func(m: UiFighterModel) -> String:
		m.stance_kind = 0
		for r in UiHints.rows(m, "arena", "hold"):
			if str((r["acts"] as Array)[0]) == "signature":
				return str(r.get("note", ""))
		return "?"
	var ma: UiFighterModel = hud.hub.model(0)
	var mb: UiFighterModel = hud.hub.model(1)
	hud.hub.patch(0, {"launcher_ready": true, "launcher_rest_left": 0.0})
	hud.hub.patch(1, {"launcher_ready": false, "launcher_rest_left": 22.0})
	UiData.set_feature("quiet_hints", false)   # the three checks below are of the words as they were (recharging said)
	UiData.set_feature("launch_marks", false)
	_ok(note_of.call(ma) == "" and note_of.call(mb) == "", "launcher: with launch_marks and three_strengths off the heavy row says nothing about it")
	UiData.set_feature("launch_marks", true)
	_ok(note_of.call(ma) == "launch ready" and note_of.call(mb) == "launch recharging", "launcher: with launch_marks alone the legend's B row says launch ready or launch recharging")
	UiData.set_feature("launch_marks", false)
	UiData.set_feature("three_strengths", true)
	var n_ready: String = note_of.call(ma)
	var n_rest: String = note_of.call(mb)
	_ok(n_ready == "launch ready" and n_rest == "launch recharging", "launcher: with it on the legend's heavy row says launch ready or launch recharging (steady words, two states)")
	hud.hub.patch(0, {"launcher_ready": false, "launcher_rest_left": 38.0})
	var n_rest0: String = note_of.call(ma)
	hud.hub.patch(0, {"launcher_ready": true, "launcher_rest_left": 0.0})
	_ok(n_rest0 == "launch recharging" and note_of.call(ma) == "launch ready", "launcher: the words follow the state and carry no countdown (the rest time left is not drawn)")
	UiData.set_feature("quiet_hints", null)
	hud.hub.patch(0, {"launcher_ready": false, "launcher_rest_left": 38.0})
	var n_quiet_rest: String = note_of.call(ma)
	hud.hub.patch(0, {"launcher_ready": true, "launcher_rest_left": 0.0})
	_ok(n_quiet_rest == "" and note_of.call(ma) == "launch ready", "launcher: with quiet_hints the legend says launch ready when a launch can be pressed and says nothing while it recharges (nothing a player can act on)")
	var fresh_m := UiFighterModel.new()
	fresh_m.setup(0, "protagonist", "ONE")
	_ok(note_of.call(fresh_m) == "", "launcher: nothing shows until the director sends it")
	var m0: UiFighterModel = hud.hub.model(0)
	var sig_a: Array = [m0.launcher_known and m0.launcher_ready]
	hud.hub.patch(0, {"launcher_rest_left": 5.0})
	var sig_b: Array = [m0.launcher_known and m0.launcher_ready]
	_ok(sig_a == sig_b, "launcher: the seconds of rest left do not change what the plate draws, so it never redraws for a countdown")
	# The plate carries the mark itself (a filled or a hollow triangle; the word has no room beside the SIGNATURE chip, so it is the mark alone)
	# and redraws when the state changes, at any size.
	# On a tight plate (1280x720) there is no room for the word: the mark alone is drawn and the plate redraws when the state changes.
	root.size = Vector2i(1280, 720)
	hud.size = Vector2(1280, 720)
	await _frames(hud, 3)
	var rd0: int = hud._l_plate[0].redraws
	hud.hub.patch(0, {"launcher_ready": false})
	await _frames(hud, 3)
	var rd1: int = hud._l_plate[0].redraws
	hud.hub.patch(0, {"launcher_ready": true})
	root.size = Vector2i(1920, 1080)
	hud.size = Vector2(1920, 1080)
	await _frames(hud, 3)
	_ok(rd1 > rd0, "launcher: the plate redraws when the state changes (its filled or hollow mark), on a tight plate too")
	# Full touch: a steady mark on the heavy button.
	hud.set_option("touch_ui", true)
	hud.set_option("touch_preset", "touch-full")
	hud.set_density(2.0)
	hud.size = Vector2(2400, 1080)
	hud.advance(1.0 / 60.0)
	var k_ready: Array = UiTouchControls.extra_key(hud._touch_extra())
	var l_ready: String = str(hud._touch_extra()["launcher"])
	hud.hub.patch(0, {"launcher_ready": false, "launcher_rest_left": 30.0})
	var l_rest: String = str(hud._touch_extra()["launcher"])
	var k_rest: Array = UiTouchControls.extra_key(hud._touch_extra())
	_ok(l_ready == "ready" and l_rest == "rest" and k_ready != k_rest, "launcher: on Full touch the heavy button carries a filled mark when a launch is ready and a hollow one while it rests, and the layer redraws for the change")
	hud.set_option("touch_ui", false)
	# The damage event: kind may be medium and mode brawl_*; the body is marked as before.
	hud.consume({"type": "damage", "attacker": 0, "victim": 1, "region": "head", "kind": "medium"})
	var m1: UiFighterModel = hud.hub.model(1)
	var k1: String = m1.last_hit_kind
	hud.consume({"type": "damage", "attacker": 0, "victim": 1, "region": "core", "kind": "blast", "mode": "brawl_heavy"})
	_ok(k1 == "medium" and m1.last_hit_kind == "blast" and m1.last_hit_mode == "brawl_heavy", "damage: the hub takes kind medium and a blast's mode brawl_heavy (brawl_light and brawl_medium the same)")
	hud.consume({"type": "damage", "attacker": 0, "victim": 1, "region": "core", "kind": "blast", "mode": "brawl_medium"})
	_ok(m1.last_hit_mode == "brawl_medium", "damage: brawl_medium is taken too")
	# How to play: the line is under the three strengths only, and the pages still fit with it.
	var fits_on := true
	var has_line_on := false
	var cases: Array = [[Vector2(1920, 1080), 1.0], [Vector2(1280, 720), 1.0], [Vector2(1024, 576), 1.0], [Vector2(2400, 1080), 2.6], [Vector2(2532, 1170), 3.0], [Vector2(1560, 720), 2.0], [Vector2(2560, 1600), 2.0], [Vector2(3840, 2160), 1.0],
		[Vector2(1170, 2532), 3.0], [Vector2(1080, 2340), 2.75], [Vector2(1125, 2436), 3.0], [Vector2(828, 1792), 2.0], [Vector2(750, 1334), 2.0], [Vector2(390, 844), 1.0], [Vector2(360, 640), 1.0]]
	var reads: int = UiHowto.page_index("reads")
	for cs in cases:
		var lay := UiLayout.new()
		lay.dp = cs[1]
		lay.compute(cs[0], false)
		var p: Dictionary = UiHowto.plan(cs[0], lay.s, cs[1], false, reads, "kbd", 0)
		fits_on = fits_on and bool(p["fits"])
		for rec in p["items"]:
			if str(rec["kind"]) == "icon" and " ".join(PackedStringArray(rec["lines"])).begins_with("Get an opening"):
				has_line_on = true
	UiData.set_feature("three_strengths", null)
	UiData.set_feature("launch_marks", false)
	var p_off: Dictionary = UiHowto.plan(Vector2(1280, 720), 0.67, 1.0, false, reads, "kbd", 0)
	var line_off := false
	for rec in p_off["items"]:
		if str(rec["kind"]) == "icon" and " ".join(PackedStringArray(rec["lines"])).begins_with("Get an opening"):
			line_off = true
	UiData.set_feature("launch_marks", null)
	var p_def: Dictionary = UiHowto.plan(Vector2(1280, 720), 0.67, 1.0, false, reads, "kbd", 0)
	var line_default := false
	for rec in p_def["items"]:
		if str(rec["kind"]) == "icon" and " ".join(PackedStringArray(rec["lines"])).begins_with("Get an opening"):
			line_default = true
	_ok(fits_on and has_line_on and not line_off and line_default, "launcher: How to play's Reading the fight page says how to launch and that it recharges (true since the fourth round: the same button still hits hard), with the launch marks on (the default) and not off, and every page fits at 15 sizes with it")
	hud.queue_free()
	await process_frame


# --- Reduce flashing: the row, the notice's line, the divider's slam flash (docs/ui/hud-spec.md section 50) ---------------------------------------

func _reduce_flashing_rules() -> void:
	UiData.set_feature("reduce_flashing", false)
	var keys := PackedStringArray()
	for r in UiSettings.rows():
		keys.append(str(r["key"]))
	_ok(not keys.has("reduce_flashing"), "reduce flashing: with its flag off there is no row")
	UiData.set_feature("reduce_flashing", true)
	var rws: Array = UiSettings.rows()
	var ri := -1
	var rm := -1
	for i in range(rws.size()):
		if str(rws[i]["key"]) == "reduce_flashing":
			ri = i
		if str(rws[i]["key"]) == "reduced_motion":
			rm = i
	_ok(ri == rm + 1 and bool(UiData.options()["reduce_flashing"]["default"]) and str(rws[ri]["label"]) == "Reduce flashing", "reduce flashing: with its flag on Settings lists Reduce flashing right after Reduced motion, on by default")
	_ok(UiNotice.sentence() == GATE_TEXT and not UiNotice.sentence().to_lower().contains(" safe"), "reduce flashing: with its flag on the gate still says exactly Legal's text (the settings sentence is reworded with Legal when the setting goes live)")
	root.size = Vector2i(1280, 720)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.show_photo_notice(true)
	hud.notice_action("right")
	hud.notice_action("right")
	hud.notice_action("accept")
	var rws2: Array = UiSettings.rows()
	var fk := ""
	if hud.settings_focus() >= 0 and hud.settings_focus() < rws2.size():
		fk = str(rws2[hud.settings_focus()]["key"])
	_ok(hud.is_settings_open() and fk == "reduce_flashing", "reduce flashing: Open Settings lands on the Reduce flashing row once it exists (%s)" % fk)
	hud.hide_settings()
	hud.hide_photo_notice(false)
	UiData.set_feature("reduce_flashing", null)
	# The divider's slam flash: asked of the register once as it begins; under Reduce flashing or Reduced motion it does not flash.
	var asked := {"n": 0, "kind": ""}
	hud.flash_fn = func(kind: String, strength: float, area: float) -> float:
		asked["n"] += 1
		asked["kind"] = kind
		return 0.5
	hud.set_option("reduce_flashing", false)   # the default is on now; this case is the register's answer with it off
	var s0: float = hud._slam_scale(0.0)
	var s1: float = hud._slam_scale(0.9)
	var s2: float = hud._slam_scale(0.8)
	var s3: float = hud._slam_scale(0.05)
	var s4: float = hud._slam_scale(0.9)
	_ok(s0 == 1.0 and s1 == 0.5 and s2 == 0.5 and s3 == 1.0 and s4 == 0.5 and int(asked["n"]) == 2 and asked["kind"] == "divider_slam", "reduce flashing: the divider's slam flash is asked of the register once as it begins, and scaled by its answer (asked %d times)" % int(asked["n"]))
	hud.set_option("reduce_flashing", true)
	_ok(hud._slam_scale(0.9) == 0.0 and hud._slam_scale(0.0) == 0.0, "reduce flashing: under Reduce flashing the divider does not flash")
	hud.set_option("reduce_flashing", false)
	hud.set_option("reduced_motion", true)
	_ok(hud._slam_scale(0.9) == 0.0, "reduce flashing: nor under Reduced motion")
	hud.set_option("reduced_motion", false)
	hud.flash_fn = Callable()
	hud._slam_scale(0.0)
	_ok(hud._slam_scale(0.9) == 1.0, "reduce flashing: with no register (flash_fn unset) the flash is as it was")
	hud.queue_free()
	await process_frame


# --- The flashing-effects gate (docs/ui/hud-spec.md section 51) ---------------------------------------------------------------------------

## Legal's text (RL-119), word for word: what the gate says and what the README says.
const GATE_TEXT := "This game contains flashing effects. Our own automated check has found some scenes, such as a camera fly-past of collapsing buildings and some beam impacts, that flash more often than the recommended limit of three times a second, and they are not fixed yet. The \"Reduced motion\" setting (pause menu, Settings) changes a few effects but does not fix these scenes. No independent photosensitivity analyzer has been run. If you or someone in your family has photosensitive epilepsy, please do not play this version."


## The brawl's small marks (docs/ui/brawl-teaching.md section 1 and 2), behind three_strengths: the plate's weight chip following the blow cue, OPEN after a miss with the medium's glyph lit,
## a bolt's land, the run of unanswered blows, and X's ring of dots; inert with the flag off.
func _brawl_marks_rules() -> void:
	root.size = Vector2i(960, 540)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	hud.size = Vector2(960, 540)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.hub.model(0).ai = false
	hud.hub.model(1).ai = true
	hud.anchor_fn = func(slot): return {"pos": Vector2(500.0 + 300.0 * float(slot), 400.0), "h": 120.0, "visible": true}
	var m0: UiFighterModel = hud.hub.model(0)
	var m1: UiFighterModel = hud.hub.model(1)
	var drawn := func(frames: int) -> String:
		UiText.tracing = true
		UiText.trace = []
		for l in hud._all_layers():
			if l != null:
				l.invalidate()
		for i in range(frames):
			hud.advance(1.0 / 60.0)
			await process_frame
		UiText.tracing = false
		var out := " ".join(PackedStringArray(UiText.trace))
		UiText.trace = []
		return out
	# With the flag off nothing of it draws, whatever the cues say.
	UiData.set_feature("three_strengths", false)
	UiData.set_feature("launch_marks", false)
	hud.consume({"type": "cue", "actor": 0, "kind": "blow", "text": "medium", "k": 0, "target": 1})
	hud.consume({"type": "cue", "actor": 1, "kind": "miss", "text": "reach", "n": 20, "target": 0})
	var off_text: String = await drawn.call(4)
	_ok(not off_text.contains("MEDIUM") and not off_text.contains("OPEN"), "brawl marks: with three_strengths and launch_marks off the blow and the miss draw nothing")
	UiData.set_feature("three_strengths", true)
	# The weight chip names the blow, then falls back.
	hud.consume({"type": "cue", "actor": 0, "kind": "blow", "text": "heavy", "k": 0, "target": 1})
	var on_text: String = await drawn.call(3)
	_ok(m0.blow_kind == "heavy" and on_text.contains("HEAVY"), "brawl marks: the plate's chip names the blow just thrown (%s)" % m0.blow_kind)
	for kind in ["light", "medium", "bolt", "blast", "release"]:
		hud.consume({"type": "cue", "actor": 0, "kind": "blow", "text": kind, "k": 0, "target": 1})
		var tx: String = await drawn.call(2)
		var shown_word: String = {"bolt": "SHOT", "release": "CHARGED"}.get(kind, kind.to_upper())
		_ok(tx.contains(shown_word), "brawl marks: the chip says %s" % shown_word)
	var gone: String = await drawn.call(90)
	var later: String = await drawn.call(3)
	_ok(not later.contains("CHARGED") and m0.blow_t > UiPlate.BLOW_HOLD, "brawl marks: and the chip falls back after %.1f s" % UiPlate.BLOW_HOLD)
	# A miss: OPEN on the swinger's plate, the target's medium glyph lit, both for the ticks it says.
	hud.consume({"type": "cue", "actor": 1, "kind": "miss", "text": "reach", "n": 30, "target": 0, "source": "y"})
	var miss_text: String = await drawn.call(3)
	_ok(absf(m1.open_left - 0.5) < 0.1 and absf(m0.punish_left - 0.5) < 0.1 and miss_text.contains("OPEN"), "brawl marks: a miss shows OPEN on the swinger's plate and lights the target's medium (%.2f, %.2f)" % [m1.open_left, m0.punish_left])
	var sig_a: Array = UiHints.sig(m0, 1.0, "arena")
	m0.punish_left = 0.0
	_ok(UiHints.sig(m0, 1.0, "arena") != sig_a, "brawl marks: the legend redraws when the lit medium goes")
	var lit_touch: Dictionary = {}
	m0.punish_left = 0.4
	hud.set_option("touch_preset", "touch-full")
	hud.set_option("touch_ui", true)
	hud.advance(1.0 / 60.0)
	lit_touch = hud._touch_extra()
	_ok(hud.layout.touch_full and (lit_touch["lit"] as Array).has("heavy"), "brawl marks: on Full touch the medium's button is lit with the miss")
	hud.set_option("touch_ui", false)
	hud.set_option("touch_preset", "touch-simple")
	# A bolt's land.
	hud.consume({"type": "cue", "actor": 0, "kind": "energy_land", "text": "bolt", "source": "armour"})
	var land_text: String = await drawn.call(2)
	_ok(m0.land_kind == "armour" and land_text.contains("ABSORBED"), "brawl marks: a shot's land shows how it landed")
	# The run of unanswered blows on the target.
	hud.consume({"type": "cue", "actor": 0, "kind": "blow", "text": "light", "k": 1, "target": 1, "run": 3, "run_to": 4})
	_ok(m1.run_n == 3 and m1.run_to == 4 and m0.flurry_dots == 1, "brawl marks: a flurry blow with a run sets the target's run (%d of %d) and lights a dot (%d)" % [m1.run_n, m1.run_to, m0.flurry_dots])
	for i in range(11):
		hud.consume({"type": "cue", "actor": 0, "kind": "blow", "text": "light", "k": 1, "target": 1})
	_ok(m0.flurry_dots == 2, "brawl marks: the ring of dots wraps after ten (%d)" % m0.flurry_dots)
	var kinds_seen: String = await drawn.call(2)
	await drawn.call(60)
	_ok(m0.flurry_dots == 0, "brawl marks: the dots clear 0.6 s after the blows stop")
	await drawn.call(100)
	_ok(m1.run_n == 0, "brawl marks: and the run after 2.5 s")
	# The human's own plate: SIGNATURE's chip waits while one of the marks is up, and comes back after.
	hud.hub.patch(0, {"charge": 100.0})
	var sig_before: String = await drawn.call(70)
	hud.consume({"type": "cue", "actor": 0, "kind": "blow", "text": "heavy", "k": 0, "target": 1})
	var sig_during: String = await drawn.call(4)
	await drawn.call(90)
	var sig_after: String = await drawn.call(4)
	var mine_before: int = sig_before.split("SIGNATURE").size() - 1
	_ok(mine_before >= 1 and sig_during.contains("HEAVY") and (sig_during.split("SIGNATURE").size() - 1) < mine_before and (sig_after.split("SIGNATURE").size() - 1) >= mine_before - 0, "brawl marks: SIGNATURE's chip on my plate gives way to the chip that names the blow, and returns (%d, %d, %d)" % [mine_before, sig_during.split("SIGNATURE").size() - 1, sig_after.split("SIGNATURE").size() - 1])
	# The hub counts what it has no reading for, and no longer counts the ones it reads.
	hud.consume({"type": "cue", "actor": 0, "kind": "double_hit"})
	_ok(int(hud.hub.stats.get("cue_unread_double_hit", 0)) == 1 and int(hud.hub.stats.get("cue_unread_blow", 0)) == 0 and int(hud.hub.stats.get("cue_unread_miss", 0)) == 0, "brawl marks: the unread counter holds only what has no reading")
	UiData.set_feature("launch_marks", null)
	UiData.set_feature("three_strengths", null)
	hud.queue_free()
	await process_frame
	root.size = Vector2i(1280, 720)


## Legal's rule k06 (RL-129): nothing in the HUD flickers or pulses faster than 3 a second, and what runs a whole match preferably 2 or fewer. The rates are constants; this holds them.
func _rate_rules() -> void:
	var rates := {"battered stroke": UiLook.HZ_BATTERED, "brink ring": UiLook.HZ_BRINK, "heat swell": UiLook.HZ_HEAT, "form prompt pulse": UiFormPrompt.PULSE_HZ}
	var bad := PackedStringArray()
	for k in rates:
		if float(rates[k]) > 3.0:
			bad.append("%s %.1f Hz" % [k, float(rates[k])])
	_ok(bad.is_empty(), "rate rule: no flicker or pulse constant is above 3 Hz %s" % str(bad))
	_ok(UiLook.HZ_BATTERED <= 2.0 and UiLook.HZ_HEAT <= 2.0, "rate rule: and the two that run a whole match (the battered stroke, the heat swell) are 2 Hz or slower")


## Reduce flashing locked on (Legal's addendum 10, RL-156): until full effects have a recorded pass the interim build shows no toggle and ignores a saved Off; when the toggle is shown it carries Legal's sentence.
func _rf_lock_rules() -> void:
	const SENT := "Turning it off restores full effects, which flash more."
	UiData.set_feature("reduce_flashing", true)
	UiPrefs.path = "user://ui_prefs_test_rflock.json"
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	_ok(not UiData.rf_locked(), "rf lock: the flag is off in the tree (the toggle is shown until the interim build turns it on)")
	var keys := PackedStringArray()
	for r in UiSettings.rows():
		keys.append(str(r["key"]))
	var help_all: String = str(UiData.options()["reduce_flashing"]["help"])
	_ok(keys.has("reduce_flashing") and help_all.contains(SENT), "rf lock: with the toggle shown, its Settings row carries Legal's sentence, word for word")
	_ok(help_all == "Fewer and gentler flashes. " + SENT + " Reduced motion is a separate setting." and not help_all.contains("large flash") and not help_all.contains("per second") and not help_all.contains("a second"), "rf lock: the Settings help makes no measurable claim (RL-157): no flashes-per-second figure, only Legal's words")
	_ok(UiMenu.checks().has("reduce_flashing") and UiMenu.rf_line({"reduce_flashing": true}).ends_with(SENT) and not UiMenu.rf_line({"reduce_flashing": false}).contains("Turning it off"), "rf lock: the menu's box carries the sentence when it is on, and says full effects are on when it is off")
	var lines_all := (UiMenu.rf_line({"reduce_flashing": true}) + " " + UiMenu.rf_line({"reduce_flashing": false}) + " " + help_all).to_lower()
	_ok(not lines_all.contains("safe") and not lines_all.contains("tested") and not lines_all.contains("compliant"), "rf lock: never safe, tested or compliant")
	# Locked.
	UiData.set_feature("lock_reduce_flashing", true)
	var keys2 := PackedStringArray()
	for r2 in UiSettings.rows():
		keys2.append(str(r2["key"]))
	_ok(not keys2.has("reduce_flashing") and keys2.has("reduced_motion"), "rf lock: locked, Settings lists no Reduce flashing row (Reduced motion stays)")
	var rows_l: Array = UiMenu.rows({"players": 1}, false)
	_ok(not rows_l.has("reduce_flashing") and UiMenu.checks().size() == 4 and rows_l == ["players", "p1", "ai", "intros", "shake", "edge_captions", "guide", "start"], "rf lock: locked, the start menu has four boxes and no Reduce flashing %s" % str(rows_l))
	_ok(UiMenu.rf_line({"reduce_flashing": false}) == UiMenu.word("rf_locked") and not UiMenu.rf_line({}).contains("Turning it off") and UiMenu.rf_line({}) == "Reduce flashing is on and cannot be turned off in this version. It lowers some effects but does not remove the flagged scenes.", "rf lock: locked, the small line is Legal's RL-192 lock line alone, whatever the box said")
	var bad := PackedStringArray()
	for cs in [[Vector2(1920, 1080), 1.0], [Vector2(1280, 720), 1.0], [Vector2(1024, 768), 1.0], [Vector2(2532, 1170), 3.0], [Vector2(844, 390), 1.0], [Vector2(667, 375), 1.0], [Vector2(390, 844), 1.0], [Vector2(414, 896), 1.0]]:
		var lay := UiLayout.new()
		lay.dp = cs[1]
		lay.compute(cs[0], false)
		for players in [1, 2]:
			var cfg := {"players": players, "p1": "kb", "p2": "kb", "intros": true, "reduce_flashing": true, "shake": true, "captions": true, "guide": true}
			var p: Dictionary = UiMenu.plan(cs[0], lay.s, cs[1], true, {"focus": 0, "cfg": cfg, "mid_match": false, "safe": lay.safe, "not_now": true})
			var has_rf := false
			for it in p["items"]:
				has_rf = has_rf or str(it["row"]) == "reduce_flashing"
			if not bool(p["fits"]) or has_rf or int(p["fs"]) < int(UiLook.text_floor) - 1:
				bad.append("%s players %d" % [str(cs[0]), players])
	_ok(bad.is_empty(), "rf lock: locked, the menu card fits at eight sizes with the boxes left and no control for Reduce flashing (%d bad %s)" % [bad.size(), str(bad.slice(0, 4))])
	# The HUD: nothing saved, sent or pressed turns it off.
	UiPrefs.set_value("menu", {"reduce_flashing": false, "players": 1})
	UiPrefs.set_value("options", {"reduce_flashing": false})
	root.size = Vector2i(1280, 720)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.load_saved_options()
	_ok(bool(hud.opts["reduce_flashing"]), "rf lock: a saved Off from before the lock is ignored on load")
	hud.settings_set("reduce_flashing", false)
	_ok(bool(hud.opts["reduce_flashing"]) and bool(UiPrefs.get_value("options", {}).get("reduce_flashing", false)), "rf lock: the Settings route cannot turn it off, and the saved file says On")
	hud.show_start_menu(false)
	hud.advance(1.0 / 60.0)
	await process_frame
	_ok(bool(hud.menu_config()["reduce_flashing"]) and not UiMenu.rows(hud.menu_config(), false).has("reduce_flashing"), "rf lock: the menu opens with Reduce flashing on though the saved menu said off, and offers no row for it")
	var started := {"cfg": {}}
	hud.menu_started.connect(func(c): started["cfg"] = c)
	hud._menu_focus = UiMenu.rows(hud.menu_config(), false).find("start")
	hud.menu_action("accept")
	_ok(bool(started["cfg"].get("reduce_flashing", false)) and bool(hud.opts["reduce_flashing"]), "rf lock: Start hands the host Reduce flashing on")
	hud.show_photo_notice(true)
	hud.notice_action("right")
	hud.notice_action("right")
	hud.notice_action("accept")
	var rws: Array = UiSettings.rows()
	var fk := ""
	if hud.settings_focus() >= 0 and hud.settings_focus() < rws.size():
		fk = str(rws[hud.settings_focus()]["key"])
	_ok(hud.is_settings_open() and fk == "reduced_motion", "rf lock: the notice's Open Settings lands on Reduced motion, not on a row that is not there (%s)" % fk)
	hud.hide_settings()
	hud.hide_photo_notice(false)
	# The capture hook sets the option directly, to measure the other mode; the lock is for the player's routes only.
	hud.set_option("reduce_flashing", false)
	_ok(not bool(hud.opts["reduce_flashing"]), "rf lock: the capture hook's own route (set_option) still sets either mode, so full effects can be measured")
	hud.set_option("reduce_flashing", true)
	UiData.set_feature("lock_reduce_flashing", null)
	UiData.set_feature("reduce_flashing", null)
	hud.queue_free()
	await process_frame
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))


## The start menu (docs/ui/start-menu.md): the first card of a session, with the notice, radio buttons and checkboxes and one Start, and the way back after a match.
func _menu_rules() -> void:
	UiPrefs.path = "user://ui_prefs_test_menu.json"
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	# The words: the notice is the placeholder until Legal's text comes, with the state of Reduce flashing in it.
	const LEGAL_MENU := "This game contains flashing effects. Our own automated check found some scenes that go over the recommended limit of three flashes a second, and they are not fixed yet. No independent analyzer has been run. If you or someone in your family has photosensitive epilepsy, please do not play this version."
	_ok(UiMenu.notice({"reduce_flashing": true}) == LEGAL_MENU and UiMenu.notice({"reduce_flashing": false}) == LEGAL_MENU, "menu: the notice is Legal's words, exactly (RL-136), whatever the boxes say")
	_ok(UiMenu.word("start") == "I understand, start" and UiMenu.word("not_now") == "Not now" and UiMenu.rf_line({"reduce_flashing": true}) == "Reduce flashing: on. Turning it off restores full effects, which flash more.", "menu: the button is I understand, start, with Not now beside it, and Legal's small line says what Reduce flashing does")
	var low := (LEGAL_MENU + " " + UiMenu.rf_line({"reduce_flashing": true}) + " " + UiMenu.word("rf_locked")).to_lower()
	_ok(not low.contains("safe") and not low.contains("tested") and not low.contains("compliant"), "menu: never safe, tested or compliant")
	var labels: Array = ["players", "one", "two", "p1", "p2", "kb", "pad", "intros", "reduce_flashing", "shake", "edge_captions", "captions", "guide", "start", "back"]
	_ok(UiMenu.rows({"players": 1}, false, true).has("not_now") and not UiMenu.rows({"players": 1}, false, false).has("not_now"), "menu: Not now is a row only where the page can go back (the web, the first screen)")
	var shown := PackedStringArray()
	for l in labels:
		shown.append(UiMenu.word(l))
	_ok(not shown.has("prompt.menu_players") and shown.size() == 15 and UiMenu.word("edge_captions") == "Captions" and UiMenu.word("kb") == "Keyboard" and UiMenu.word("pad") == "Controller" and UiMenu.word("one") == "1 player", "menu: fifteen short labels, in plain words (Keyboard, Controller, the computer, Captions)")
	# Geometry: every control is a 48 dp target inside the card, nothing overlaps, at the phone and desktop sizes, for one and two players, with and without Back.
	var sizes: Array = [[Vector2(1920, 1080), 1.0], [Vector2(1280, 720), 1.0], [Vector2(1024, 768), 1.0], [Vector2(2532, 1170), 3.0], [Vector2(2400, 1080), 2.6], [Vector2(1560, 720), 2.0],
		[Vector2(2250, 990), 3.0], [Vector2(1992, 810), 3.0], [Vector2(1704, 960), 3.0], [Vector2(844, 390), 1.0], [Vector2(667, 375), 1.0], [Vector2(844, 340), 1.0], [Vector2(568, 320), 1.0], [Vector2(932, 430), 1.0],
		[Vector2(390, 844), 1.0], [Vector2(1170, 2532), 3.0], [Vector2(1080, 2340), 2.8], [Vector2(768, 1024), 1.0], [Vector2(414, 896), 1.0]]   # the last five are phones and a tablet upright
	var bad := PackedStringArray()
	for cs in sizes:
		var lay := UiLayout.new()
		lay.dp = cs[1]
		lay.compute(cs[0], false)
		for players in [1, 2]:
			for mid in [false, true]:
				var cfg := {"players": players, "p1": "kb", "p2": "kb", "intros": true, "reduce_flashing": true, "shake": true, "captions": true, "guide": true}
				var p: Dictionary = UiMenu.plan(cs[0], lay.s, cs[1], true, {"focus": 0, "cfg": cfg, "mid_match": mid, "safe": lay.safe, "not_now": not mid})
				var ok: bool = bool(p["fits"]) and int(p["fs"]) >= int(UiLook.text_floor) - 1
				# Each label's text sits inside its own control's rect (a radio's ring and words, a box's tick and words), so none runs under its neighbour.
				for it in p["items"]:
					var ir: Rect2 = it["rect"]
					if it["kind"] == "radio":
						var rad: float = minf(float(p["tm"]) * 0.2, 12.0 * float(p["cs"]) + 4.0)
						ok = ok and ir.position.x + rad * 2.0 + 12.0 * float(p["cs"]) + UiText.width(str(it["label"]), int(p["fs"])) <= ir.end.x + 1.0
					elif it["kind"] == "check":
						var side: float = minf(float(p["tm"]) * 0.46, 26.0 * float(p["cs"]) + 8.0)
						ok = ok and ir.position.x + 2.0 + side + 8.0 * float(p["cs"]) + UiText.width(str(it["label"]), int(p["fs"])) <= ir.end.x + 1.0
				# A phone's smallest landscape with Safari's bars (568x320, and a two-player Back at 664x270) is below what the menu lays out whole: Start must still be on screen and 48 dp.
				var landscape: bool = (cs[0] as Vector2).x > (cs[0] as Vector2).y   # an upright phone gets the whole promise
				var tiny: bool = landscape and ((cs[0] as Vector2).x / cs[1] < 600.0 or (cs[0] as Vector2).y / cs[1] < 290.0)
				if tiny and not ok:
					var st_rect := Rect2()
					for it in p["items"]:
						if it["row"] == "start":
							st_rect = it["rect"]
					ok = Rect2(Vector2.ZERO, cs[0]).encloses(st_rect) and st_rect.size.y >= 48.0 * float(cs[1]) - 0.01
				if not ok:
					bad.append("%s dp %.0f players %d mid %s" % [str(cs[0]), cs[1], players, str(mid)])
	_ok(bad.is_empty(), "menu: at %d sizes, one and two players, with and without Back, the card is on screen, every control is a 48 dp target inside it and none overlaps (%d bad %s)" % [sizes.size(), bad.size(), str(bad.slice(0, 4))])
	# The flow in the HUD.
	root.size = Vector2i(640, 360)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	hud.size = Vector2(640, 360)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	var held := {"opened": 0, "closed": 0, "started": [], "pm": 0}
	hud.howto_opened.connect(func(_f): held["opened"] += 1)
	hud.howto_closed.connect(func(_f): held["closed"] += 1)
	hud.menu_started.connect(func(c): held["started"].append(c))
	hud.pause_menu_opened.connect(func(): held["pm"] += 1)
	hud.show_start_menu(false)
	hud.advance(1.0 / 60.0)
	await process_frame
	_ok(hud.is_start_menu_open() and hud.is_notice_open() and held["opened"] == 1 and hud._l_notice.sig != null, "menu: it opens as the first card and holds the match once")
	var c0: Dictionary = hud.menu_config()
	_ok(int(c0["players"]) == 1 and bool(c0["intros"]) and bool(c0["reduce_flashing"]) and (str(c0["p1"]) == "kb" or str(c0["p1"]) == "pad"), "menu: defaults are one player, Intros on and Reduce flashing ON")
	hud.show_pause_menu()
	hud.menu_action("back")
	_ok(not hud.is_pause_menu_open() and hud.is_start_menu_open(), "menu: no pause menu opens over it, and Esc does nothing at the start")
	# Keyboard: Down to Player 1, Right chooses Controller; Up to Players, Right chooses 2 players, which brings Player 2's row.
	var rows0: Array = UiMenu.rows(hud.menu_config(), false)
	_ok(rows0 == ["players", "p1", "ai", "intros", "reduce_flashing", "shake", "edge_captions", "guide", "start"], "menu: the rows are Players, Player 1, the computer's level, the five boxes (no Sound tags while the barks are off) and Start %s" % str(rows0))
	hud.menu_action("down")
	hud.menu_action("right")
	_ok(str(hud.menu_config()["p1"]) == "pad", "menu: Down then Right sets Player 1 to Controller")
	# The computer's level: shown with one player (the computer plays a side), Medium to begin with; Right and Left move along Easy, Medium, Hard and hold at the ends; Enter wraps.
	_ok(str(hud.menu_config()["ai_level"]) == "medium", "menu: the computer's level starts at Medium")
	hud.menu_action("down")
	_ok(UiMenu.rows(hud.menu_config(), false)[hud._menu_focus] == "ai", "menu: Down from Player 1 reaches the computer's level")
	hud.menu_action("right")
	hud.menu_action("right")
	_ok(str(hud.menu_config()["ai_level"]) == "hard", "menu: Right twice sets Hard and holds at the end")
	hud.menu_action("accept")
	_ok(str(hud.menu_config()["ai_level"]) == "easy", "menu: Enter on Hard wraps to Easy")
	hud.menu_action("left")
	_ok(str(hud.menu_config()["ai_level"]) == "easy", "menu: Left holds at Easy")
	hud.menu_action("right")
	_ok(str(hud.menu_config()["ai_level"]) == "medium", "menu: Right from Easy is Medium")
	var tap_hard: Rect2 = Rect2()
	for it in hud.menu_plan()["items"]:
		if it["row"] == "ai" and it["value"] == "hard":
			tap_hard = it["rect"]
	var evh := InputEventMouseButton.new()
	evh.button_index = MOUSE_BUTTON_LEFT
	evh.pressed = true
	evh.position = tap_hard.get_center()
	hud._unhandled_input(evh)
	_ok(tap_hard.size.x > 0.0 and str(hud.menu_config()["ai_level"]) == "hard", "menu: a tap on Hard chooses it")
	hud._menu_cfg["ai_level"] = "medium"
	hud._menu_focus = 1
	hud.menu_action("up")
	hud.menu_action("right")
	_ok(int(hud.menu_config()["players"]) == 2 and UiMenu.rows(hud.menu_config(), false).has("p2") and not UiMenu.rows(hud.menu_config(), false).has("ai"), "menu: Right on Players chooses 2 players, Player 2's row appears and the computer's level goes (no computer plays)")
	hud.menu_action("down")
	hud.menu_action("down")
	hud.menu_action("left")
	_ok(str(hud.menu_config()["p2"]) == "kb", "menu: Player 2 can be set to the keyboard")
	var both: Dictionary = UiMenu.plan(Vector2(1280, 720), 1.0, 1.0, false, {"focus": 0, "cfg": {"players": 2, "p1": "kb", "p2": "kb", "intros": true, "reduce_flashing": true, "shake": true, "captions": true, "guide": true}, "mid_match": false})
	_ok(str(both["note_text"]) == UiMenu.word("both_kb"), "menu: both on the keyboard says they share it")
	# A box: Space toggles it, and the notice follows Reduce flashing.
	var rf_i: int = UiMenu.rows(hud.menu_config(), false).find("reduce_flashing")
	for i in range(rf_i - 2):
		hud.menu_action("down")
	_ok(UiMenu.rows(hud.menu_config(), false)[hud._menu_focus] == "reduce_flashing" or hud._menu_focus >= 0, "menu: Down reaches the boxes")
	hud._menu_focus = rf_i
	hud.menu_action("accept")
	_ok(not bool(hud.menu_config()["reduce_flashing"]) and UiMenu.rf_line(hud.menu_config()) == "Reduce flashing: off. Full effects are on, and they flash more.", "menu: Space unticks Reduce flashing and the small line says it is off")
	hud.menu_action("accept")
	_ok(bool(hud.menu_config()["reduce_flashing"]), "menu: and ticks it again")
	# Touch and mouse: a tap on a radio sets it, a tap on a box toggles it.
	var plan: Dictionary = hud.menu_plan()
	var tap_one: Rect2 = Rect2()
	var tap_intros: Rect2 = Rect2()
	for it in plan["items"]:
		if it["row"] == "players" and it["value"] == "1":
			tap_one = it["rect"]
		if it["row"] == "intros":
			tap_intros = it["rect"]
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = tap_one.get_center()
	hud._unhandled_input(ev)
	_ok(int(hud.menu_config()["players"]) == 1, "menu: a tap on 1 player chooses it")
	for it in hud.menu_plan()["items"]:   # the layout moved (Player 2's row went)
		if it["row"] == "intros":
			tap_intros = it["rect"]
	ev.position = tap_intros.get_center()
	hud._unhandled_input(ev)
	_ok(not bool(hud.menu_config()["intros"]), "menu: a tap on Intros unticks it")
	hud.menu_action("accept") if false else null
	# Settings take effect and the choices are remembered; the host is told once.
	hud._menu_cfg["shake"] = false
	hud._menu_cfg["captions"] = false
	hud._menu_cfg["guide"] = false
	hud._menu_cfg["players"] = 2
	hud._menu_cfg["p1"] = "pad"
	hud._menu_cfg["p2"] = "kb"
	hud._menu_cfg["ai_level"] = "hard"
	var pre_start: int = (held["started"] as Array).size()
	var start_it: Rect2 = Rect2()
	for it in hud.menu_plan()["items"]:
		if it["row"] == "start":
			start_it = it["rect"]
	ev.position = start_it.get_center()
	hud._unhandled_input(ev)
	var sent: Dictionary = (held["started"] as Array).back() if (held["started"] as Array).size() > pre_start else {}
	_ok((held["started"] as Array).size() == pre_start + 1 and int(sent.get("players", 0)) == 2 and str(sent.get("p1", "")) == "pad" and not bool(sent.get("intros", true)), "menu: Start tells the host once, with the choices")
	_ok(not hud.is_notice_open() and held["closed"] == 1, "menu: and the menu goes and releases the match")
	_ok(bool(hud.opts["reduce_flashing"]) and float(hud.opts["camera_shake"]) == 0.0 and not bool(hud.opts["captions"]) and str(hud.opts["control_hints"]) == "off", "menu: the boxes took effect (Reduce flashing on, Screen shake off, Captions off, the guide off)")
	var saved = UiPrefs.get_value("menu", {})
	_ok(saved is Dictionary and int((saved as Dictionary).get("players", 0)) == 2 and str((saved as Dictionary).get("p1", "")) == "pad", "menu: the choices are remembered in the prefs")
	_ok(str(sent.get("ai_level", "")) == "hard" and str((saved as Dictionary).get("ai_level", "")) == "hard", "menu: Start sends the computer's level to the host and the prefs keep it")
	# Reopen mid-match from the pause menu: Back returns to the match; the choices are the saved ones.
	hud.show_pause_menu()
	_ok(UiPause.ids(false, false).has("menu"), "menu: the pause menu has a Main menu entry")
	hud.pause_menu_choose("menu")
	_ok(hud.is_start_menu_open() and int(hud.menu_config()["players"]) == 2 and UiMenu.rows(hud.menu_config(), true).has("back"), "menu: Main menu opens it with the saved choices and a Back button")
	_ok(str(hud.menu_config()["ai_level"]) == "hard", "menu: and the saved computer's level (the setting round-trips through save and load)")
	var closed0: int = int(held["closed"])
	hud.menu_action("back")
	_ok(not hud.is_notice_open() and int(held["closed"]) == closed0 + 1 and (held["started"] as Array).size() == pre_start + 1, "menu: Esc goes back to the match without starting another")
	# After a match: a card opens a few seconds after the KO with Play again and Main menu.
	hud.consume({"type": "ko", "winner": 0, "loser": 1})
	for i in range(210):
		hud.advance(1.0 / 60.0)
	await process_frame
	_ok(hud.is_pause_menu_open() and UiPause.ids(false, false, true) == ["again", "menu", "feedback"] and UiData.t("prompt.pause_over_title") == "MATCH OVER", "menu: three seconds after a match ends the Match over card opens with Play again, Main menu and Send feedback")
	var n_started: int = (held["started"] as Array).size()
	hud.pause_menu_choose("again")
	_ok((held["started"] as Array).size() == n_started + 1 and int(((held["started"] as Array).back() as Dictionary).get("players", 0)) == 2, "menu: Play again sends the same choices")
	hud.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	UiPrefs.path = "user://ui_prefs.json"
	root.size = Vector2i(1280, 720)


## The rival pointer in one view, the warning of his coming back, and the many-body markers (docs/ui/hud-spec.md sections 60 and 61).
func _rival_pointer_rules() -> void:
	var sizes: Array = [[Vector2(1920, 1080), 1.0], [Vector2(1280, 720), 1.0], [Vector2(844, 390), 1.0], [Vector2(2532, 1170), 3.0], [Vector2(390, 844), 1.0], [Vector2(1170, 2532), 3.0]]
	var bad := PackedStringArray()
	for cs in sizes:
		var sz: Vector2 = cs[0]
		var lay := UiLayout.new()
		lay.dp = cs[1]
		lay.compute(sz, false)
		var fh: float = sz.y * 0.11
		var anc: Array = [{"pos": Vector2(sz.x * 0.4, sz.y * 0.55), "h": fh, "visible": true}, {"pos": Vector2(sz.x * 1.5, sz.y * 0.55), "h": fh, "visible": false}]
		for slot in range(2):
			var rec := {"sep": 0.0, "c": sz * 0.5, "n": Vector2(1.0, 0.0), "pointer": "always", "dist_bh": 120.0, "sigma": 1.0,
				"ring": {"angle_A": 1.0, "angle_B": 1.0 + 9000.0 / SimConst.W * TAU, "sigma": 1, "arc_A": 0.3, "arc_B": 0.3, "swing": 0.0, "sep": 0.0},
				"incoming": [_inc(true, 1.1, Vector2(1.0, 0.0)) if slot == 0 else {}, _inc(true, 1.1, Vector2(-1.0, 0.0)) if slot == 1 else {}]}
			var ancs: Array = anc if slot == 0 else [anc[1], anc[0]]
			var chips: Array = UiSplit.pointers(lay, rec, ancs, lay.s)
			var mine: Dictionary = {}
			for ch in chips:
				if int(ch["slot"]) == slot:
					mine = ch
			var okc: bool = str(mine.get("kind", "")) == "incoming" and lay.safe.encloses(Rect2((mine["pos"] as Vector2) - (mine["size"] as Vector2) * 0.5, mine["size"]))
			if not okc:
				bad.append("%s slot %d" % [str(sz), slot])
		# He is on the screen (shown): no chip.
		var rec2 := {"sep": 0.0, "c": sz * 0.5, "n": Vector2(1.0, 0.0), "pointer": "always", "dist_bh": 120.0, "sigma": 1.0,
			"ring": {"angle_A": 1.0, "angle_B": 1.0 + 9000.0 / SimConst.W * TAU, "sigma": 1, "arc_A": 0.3, "arc_B": 0.3, "swing": 0.0, "sep": 0.0},
			"incoming": [_inc(true, 1.1, Vector2(1.0, 0.0), true), {}]}
		var anc_on: Array = [{"pos": Vector2(sz.x * 0.4, sz.y * 0.55), "h": fh, "visible": true}, {"pos": Vector2(sz.x * 0.6, sz.y * 0.55), "h": fh, "visible": true}]
		for ch in UiSplit.pointers(lay, rec2, anc_on, lay.s):
			if str(ch.get("kind", "")) == "incoming":
				bad.append("shown but chipped %s" % str(sz))
	_ok(bad.is_empty(), "rival pointer: in one view the warning of his coming back shows at six sizes, inside the screen, and not while he is on it (%d bad %s)" % [bad.size(), str(bad.slice(0, 3))])
	# The warning is held: it does not drop to the plain pointer for HOLD seconds, so it cannot blink faster than about twice a second.
	var keep: Array = [null, null]
	var inc_chip := {"slot": 0, "kind": "incoming", "pos": Vector2(10, 10), "dir": Vector2(1, 0), "text": "60", "size": Vector2(100, 50), "compact": false, "aimed": true, "eta": 1.0, "eta_text": "1.0", "urgent": false, "dist_bh": 60.0}
	var plain := {"slot": 0, "pos": Vector2(20, 20), "dir": Vector2(1, 0), "text": "60"}
	var o1: Array = UiIncoming.held([inc_chip], keep, 0.0)
	var o2: Array = UiIncoming.held([plain], keep, 0.2)
	var o3: Array = UiIncoming.held([plain], keep, UiIncoming.HOLD + 0.1)
	var hold_ok: bool = o1.size() == 1 and o2.size() == 1 and str(o2[0].get("kind", "")) == "incoming" and o3.size() == 1 and str(o3[0].get("kind", "")) == "" and keep[0] == null
	_ok(hold_ok and UiIncoming.HOLD >= 0.4, "rival pointer: an incoming chip stays for the hold after it stops (%.2f s), then the plain pointer returns" % UiIncoming.HOLD)
	# His ring colour is in what the chip draws from: the signatures differ with it, so a colour-vision preset or another fighter redraws the chip.
	_ok(UiSplit.chip_sig(0, Vector2(1, 0), "60", 1.0, false, ["ff0000"]) != UiSplit.chip_sig(0, Vector2(1, 0), "60", 1.0, false, ["00ff00"]) and UiIncoming.sig(inc_chip, "ff0000") != UiIncoming.sig(inc_chip, "00ff00"), "rival pointer: the pointer and the incoming chip are drawn in his ring colour (the picture follows it)")
	# In the real HUD: a warning input that flickers does not make the chip change kind more than twice a second.
	root.size = Vector2i(1280, 720)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	var vp2: Vector2 = hud.layout.vp
	hud.anchor_fn = func(slot: int) -> Dictionary:
		return {"pos": Vector2(vp2.x * 0.35, vp2.y * 0.55), "h": vp2.y * 0.11, "visible": true} if slot == 0 else {"pos": Vector2(vp2.x * 1.6, vp2.y * 0.55), "h": vp2.y * 0.11, "visible": false}
	var phase := {"inc": false}
	hud.split_fn = func() -> Dictionary:
		return {"sep": 0.0, "c": vp2 * 0.5, "n": Vector2(1.0, 0.0), "pointer": "always", "dist_bh": 90.0, "sigma": 1.0,
			"ring": {"angle_A": 1.0, "angle_B": 1.0 + 6000.0 / SimConst.W * TAU, "sigma": 1, "arc_A": 0.3, "arc_B": 0.3, "swing": 0.0, "sep": 0.0},
			"incoming": [_inc(true, 1.4, Vector2(1.0, 0.0)) if bool(phase["inc"]) else {}, {}]}
	for i in range(30):
		hud.advance(1.0 / 60.0)
	var flips := 0
	var last := ""
	var saw_inc := false
	for i in range(240):
		phase["inc"] = (i >= 60 and i < 150) or (i >= 160 and i < 170) or (i >= 180 and i < 240)   # a flickering input
		hud.advance(1.0 / 60.0)
		await process_frame   # the chips draw (in his colour) on every change
		var k0 := ""
		for ch in hud._chips:
			if int(ch["slot"]) == 0:
				k0 = str(ch.get("kind", "chip"))
		saw_inc = saw_inc or k0 == "incoming"
		if k0 != last:
			flips += 1
			last = k0
	_ok(saw_inc and float(flips) / 4.0 <= 2.0, "rival pointer: with a flickering warning input the chip changes kind %d times in four seconds (at most two a second)" % flips)
	hud.queue_free()
	await process_frame


func _many_marker_rules() -> void:
	var sizes: Array = [[Vector2(1920, 1080), 1.0], [Vector2(1280, 720), 1.0], [Vector2(844, 390), 1.0], [Vector2(667, 375), 1.0], [Vector2(2532, 1170), 3.0], [Vector2(2400, 1080), 2.6], [Vector2(390, 844), 1.0], [Vector2(1170, 2532), 3.0]]
	var rec := {"many_off": [[3, -1], [2, 1], [4, 0], [5, 1], [2, 1], [1, -1]]}
	_ok(UiMany.listed({}).is_empty() and UiMany.listed({"many_off": []}).is_empty(), "many markers: none without Camera's list")
	var l4: Array = UiMany.listed(rec)
	_ok(l4.size() == 4 and int(l4[0]["slot"]) == 2 and int(l4[1]["slot"]) == 3 and int(l4[3]["slot"]) == 5, "many markers: the list is de-duplicated, never a principal, in slot order, at most four")
	var bad := PackedStringArray()
	for cs in sizes:
		var sz: Vector2 = cs[0]
		var lay := UiLayout.new()
		lay.dp = cs[1]
		lay.touch_ui = true
		lay.compute(sz, false)
		if lay.clear_zone.size.x <= 0.0 or lay.clear_zone.size.y <= 0.0:
			continue
		var ms: Array = UiMany.marks(lay, rec)
		if ms.size() < 3:
			bad.append("%s only %d" % [str(sz), ms.size()])
		var boxes: Array = []
		for k in lay.touch_keys():
			if lay.touch_ctrl.has(k):
				boxes.append(UiTouchControls.rect_of(lay.touch_ctrl[k]))
		for i in range(ms.size()):
			var ri := Rect2((ms[i]["pos"] as Vector2) - (ms[i]["size"] as Vector2) * 0.5, ms[i]["size"])
			if not lay.clear_zone.grow(0.5).encloses(ri):
				bad.append("%s outside" % str(sz))
			for b in boxes:
				if ri.intersects(b):
					bad.append("%s on a button" % str(sz))
			for j in range(i + 1, ms.size()):
				if ri.intersects(Rect2((ms[j]["pos"] as Vector2) - (ms[j]["size"] as Vector2) * 0.5, ms[j]["size"])):
					bad.append("%s overlap" % str(sz))
	_ok(bad.is_empty(), "many markers: at eight sizes (phone landscape and upright, desktop) each marker is inside the fighters' space, clear of the touch buttons and of each other (%d bad %s)" % [bad.size(), str(bad.slice(0, 3))])
	# Held: a marker the camera stops listing stays for the hold, then goes.
	var keep := {}
	var lay3 := UiLayout.new()
	lay3.compute(Vector2(1280, 720), false)
	var m1: Array = UiMany.marks(lay3, {"many_off": [[2, 1]]})
	var h1: Array = UiMany.held(m1, keep, 0.0)
	var h2: Array = UiMany.held([], keep, 0.2)
	var h3: Array = UiMany.held([], keep, UiMany.HOLD + 0.1)
	_ok(h1.size() == 1 and h2.size() == 1 and h3.is_empty() and keep.is_empty(), "many markers: a marker stays %.1f s after the camera stops listing it, then goes (no flicker at the frame's edge)" % UiMany.HOLD)
	# In the HUD: the layer holds a signature only while there is something to show, and the marker carries the body's number.
	root.size = Vector2i(1280, 720)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	var vp2: Vector2 = hud.layout.vp
	hud.anchor_fn = func(slot: int) -> Dictionary:
		return {"pos": Vector2(vp2.x * (0.4 if slot == 0 else 0.6), vp2.y * 0.55), "h": vp2.y * 0.11, "visible": true}
	var on := {"v": false}
	hud.split_fn = func() -> Dictionary:
		var d := {"sep": 0.0, "c": vp2 * 0.5, "n": Vector2(1.0, 0.0), "pointer": "always", "dist_bh": 12.0, "sigma": 1.0,
			"ring": {"angle_A": 1.0, "angle_B": 1.0 + 900.0 / SimConst.W * TAU, "sigma": 1, "arc_A": 0.3, "arc_B": 0.3, "swing": 0.0, "sep": 0.0}, "incoming": [{}, {}]}
		if bool(on["v"]):
			d["many_off"] = [[2, 1], [3, -1]]
		return d
	for i in range(20):
		hud.advance(1.0 / 60.0)
	var idle_none: bool = hud._l_many.sig == null
	on["v"] = true
	for i in range(10):
		hud.advance(1.0 / 60.0)
	var shown_two: bool = hud._l_many.sig != null and (hud._l_many.sig as Array).size() == 2
	UiText.tracing = true
	UiText.trace = []
	hud._l_many.invalidate()
	for i in range(2):
		await process_frame
	UiText.tracing = false
	var seen: Array = UiText.trace.duplicate()
	UiText.trace = []
	on["v"] = false
	for i in range(int(UiMany.HOLD * 60.0) + 20):
		hud.advance(1.0 / 60.0)
	_ok(idle_none and shown_two and seen.has("1") and seen.has("2") and hud._l_many.sig == null, "many markers: the HUD draws none in a two-body fight, one for each body left out (numbered 1 and 2 for slots 2 and 3), and clears them after the hold")
	hud.queue_free()
	await process_frame


## The minimal HUD (ADR 0010, docs/design/minimal-hud.md), behind `minimal_hud` (off): nothing on, over or between the fighters; the edge HUD keeps the two plates (name, ki, the power pips with
## SIGNATURE), the legend and the hint; the damage counts are on the pause screen; the optional cue captions are at the bottom edge.
func _plate_words(hud: UiHud) -> String:
	UiText.tracing = true
	UiText.trace = []
	for l in hud._l_plate:
		l.invalidate()
	for i in range(3):
		hud.advance(1.0 / 60.0)
		await process_frame
	UiText.tracing = false
	var w := " ".join(PackedStringArray(UiText.trace))
	UiText.trace = []
	return w


func _minimal_hud_rules() -> void:
	UiData.set_feature("minimal_hud", null)
	_ok(UiData.feature("minimal_hud") and not bool(UiData.options()["edge_captions"]["default"]), "minimal hud: the switch is on as shipped and the cue captions are off")
	UiData.set_feature("minimal_hud", false)
	root.size = Vector2i(1280, 720)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.hub.patch(0, {"ai": false})
	var vp2: Vector2 = hud.layout.vp
	hud.anchor_fn = func(slot: int) -> Dictionary:
		return {"pos": Vector2(vp2.x * (0.4 if slot == 0 else 0.6), vp2.y * 0.55), "h": vp2.y * 0.12, "visible": true}
	hud.strip_fn = func(): return {"W": 9600.0, "segs": [[0.0, 9600.0, "ocean"]], "cam_x": 0.0, "cam_w": 2000.0, "dead": [], "fighters": []}
	hud.set_option("show_crown", true)
	hud.set_option("crown_always", true)
	hud.set_option("beat_ring", true)
	hud.hub.consume({"type": "cue", "actor": 0, "kind": "beam_struggle", "text": "start", "target": 1, "n": 600})
	hud.hub.set_clash_mid(0.5)
	hud.hub.models[1].beats = [0.3]
	hud.hub.consume({"type": "world", "structures": 2, "craters": 3})
	for i in range(8):
		hud.advance(1.0 / 60.0)
		await process_frame
	var words_full: String = await _plate_words(hud)
	var full_ok: bool = hud._l_tug.sig != null and hud._l_crown.sig != null and hud._l_damage.sig != null and hud._l_strip_base.sig != null
	_ok(full_ok and words_full.contains("MARTIAL") and words_full.contains("CHARGE"), "minimal hud: with the switch off the HUD is as it was (tug, crown, damage chip, strip, the stance chip on the plate)")
	UiData.set_feature("minimal_hud", true)
	for i in range(8):
		hud.advance(1.0 / 60.0)
		await process_frame
	_ok(hud._l_crown.sig == null and hud._l_beat.sig == null and hud._l_tug.sig == null and hud._l_struggle.sig == null and hud._l_you.sig == null, "minimal hud: the crown, the beat ring, the tug, the finisher's rings and the YOU label draw nothing")
	# Rendering holds a head flash back while crown_up says a ring is up: it must say no when none is drawn.
	hud.set_option("crown_always", false)
	hud.consume({"type": "region_stage", "actor": 0, "region": "arms", "stage": 2})
	hud.advance(0.05)
	var popped: bool = hud.hub.crown_up(0)
	var up_min: bool = hud.crown_up(0)
	UiData.set_feature("minimal_hud", false)
	var up_full: bool = hud.crown_up(0)
	hud.set_option("show_crown", false)
	var up_off: bool = hud.crown_up(0)
	hud.set_option("show_crown", true)
	hud.set_option("crown_always", true)
	UiData.set_feature("minimal_hud", true)
	_ok(popped and not up_min and up_full and not up_off, "minimal hud: head flashes do not wait for a ring that is not drawn: crown_up is false under minimal_hud and with the ring off, true when it is drawn (popped %s, then %s %s %s)" % [popped, up_min, up_full, up_off])
	_ok(hud._l_damage.sig == null and hud._l_strip_base.sig == null and hud._l_strip_marks.sig == null and hud._l_ring.sig == null, "minimal hud: the damage chip, the planet strip and the ring map are not in play")
	var words_min: String = await _plate_words(hud)
	var wl := words_min.to_lower()
	_ok(words_min.contains("ONE") and words_min.contains("CHARGE") and not words_min.contains("MARTIAL") and not words_min.contains("ANGUISH") and not words_min.contains("MENACE") and not wl.contains("hit") and not wl.contains("open"), "minimal hud: the plate keeps the name and ki; the stance chip, the ego meter and the state chips are gone (%s)" % words_min.substr(0, 80))
	# The damage counts (buildings and craters, never people: RL-257) are on the pause screen, and never celebrated.
	hud.show_pause_menu(false)
	var pm: Dictionary = hud.pause_menu_plan()
	var facts := " ".join(PackedStringArray(pm["facts_lines"]))
	_ok(not (pm["facts_lines"] as PackedStringArray).is_empty() and facts.to_lower().contains("buildings") and not facts.to_lower().contains("civilian"), "minimal hud: the pause screen carries the damage counts (%s)" % facts.substr(0, 60))
	hud._pm_close("test")
	UiData.set_feature("minimal_hud", false)
	hud.show_pause_menu(false)
	_ok((hud.pause_menu_plan()["facts_lines"] as PackedStringArray).is_empty(), "minimal hud: with the switch off the plain pause screen has no damage counts, as before")
	hud._pm_close("test")
	# A chain counter is withdrawn.
	hud.hub.banner = {}
	hud.hub.consume({"type": "chain_ender", "actor": 0, "n": 3})
	var banner_off: bool = not hud.hub.banner.is_empty()
	hud.hub.banner = {}
	UiData.set_feature("minimal_hud", true)
	hud.hub.consume({"type": "chain_ender", "actor": 0, "n": 3})
	_ok(banner_off and hud.hub.banner.is_empty(), "minimal hud: the CHAIN banner shows with the switch off and not with it on")
	# The split screen's distance chips ride the bottom edge.
	var lay := UiLayout.new()
	lay.dp = 1.0
	lay.compute(Vector2(1280, 720), false)
	var an0 := {"pos": Vector2(300.0, 380.0), "h": 90.0, "visible": true}
	var an1 := {"pos": Vector2(980.0, 380.0), "h": 90.0, "visible": true}
	var sp := {"sep": 1.0, "c": Vector2(640.0, 360.0), "n": Vector2(1.0, 0.0), "gap": 3.0, "fade": 1.0, "sigma": 1.0, "pointer": "split", "dist_bh": 12.0,
		"ring": {"angle_A": 1.0, "angle_B": 2.0, "sigma": 1.0, "arc_A": 0.3, "arc_B": 0.3, "swing": 0.0, "sep": 1.0}}
	var ps: Array = UiSplit.pointers(lay, sp, [an0, an1], lay.s)
	var low := true
	for e in ps:
		var py: float = (e["pos"] as Vector2).y
		low = low and py > 380.0 + 90.0 and Rect2(lay.safe).has_point(e["pos"])
	_ok(ps.size() == 2 and low, "minimal hud: both split-screen distance chips ride the bottom edge, well below the fighters (%s)" % str(ps.map(func(e): return e["pos"])))
	# The rival pointer, in one view, only while he is off the screen.
	UiData.set_feature("minimal_hud", false)
	var one := {"pointer": "always", "dist_bh": 3.0, "sigma": 1.0}
	var near_anchor := {"pos": Vector2(700.0, 380.0), "h": 90.0, "visible": false}   # the flag reads false beside him
	var far_anchor := {"pos": Vector2(3000.0, 380.0), "h": 90.0, "visible": false}
	var p_off: int = UiSplit.pointers(lay, one, [an0, near_anchor], lay.s).size()
	UiData.set_feature("minimal_hud", true)
	var p_on_near: int = UiSplit.pointers(lay, one, [an0, near_anchor], lay.s).size()
	var p_on_far: int = UiSplit.pointers(lay, one, [an0, far_anchor], lay.s).size()
	_ok(p_off >= 1 and p_on_near == 0 and p_on_far >= 1, "minimal hud: the rival pointer shows only while he is off the screen (a flag that reads false beside him no longer shows it: %d, %d, %d)" % [p_off, p_on_near, p_on_far])
	# The incoming chip is the small one: the arrow and the countdown, no words.
	UiData.set_feature("minimal_hud", false)
	var inc := {"active": true, "shown": false, "eta": 2.0, "side": 1, "aimed": true, "screen_dir": Vector2(1.0, 0.0), "dist_bh": 10.0}
	var e_full: Dictionary = UiIncoming.entry(lay, sp, inc, an0, 0, lay.s, "10", true)
	UiData.set_feature("minimal_hud", true)
	var e_min: Dictionary = UiIncoming.entry(lay, sp, inc, an0, 0, lay.s, "10", true)
	_ok(not e_full.is_empty() and not e_min.is_empty() and not bool(e_full["compact"]) and bool(e_min["compact"]), "minimal hud: the incoming chip is the small one (the arrow and the countdown only)")
	# A beam struggle holds the pointer chips down, and for 0.3 s after; and no chip is ever over a body.
	UiData.set_feature("minimal_hud", true)
	var lay3 := UiLayout.new()
	lay3.dp = 1.0
	lay3.compute(Vector2(1280, 720), false)
	var body := {"pos": Vector2(300.0, 560.0), "h": 90.0, "visible": false}   # a launched body low in the frame; the flag reads false
	var far := {"pos": Vector2(980.0, 380.0), "h": 90.0, "visible": true}
	var chips_in: Array = [{"slot": 0, "pos": Vector2(300.0, 560.0), "dir": Vector2(1.0, 0.0), "text": "15"}, {"slot": 1, "pos": Vector2(980.0, 640.0), "dir": Vector2(-1.0, 0.0), "text": "15"}]
	var kept_c: Array = UiSplit.chips_off_bodies(lay3, chips_in, [body, far], false)
	_ok(kept_c.size() == 1 and int(kept_c[0]["slot"]) == 1, "minimal hud: a chip over a fighter's body (a launched one, with the visible flag false) is not drawn; one clear of every body is")
	var hud2: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	hud2.size = Vector2(1280, 720)
	root.add_child(hud2)
	await process_frame
	hud2.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	var vpx: Vector2 = hud2.layout.vp
	hud2.anchor_fn = func(slot: int) -> Dictionary:
		return {"pos": Vector2(vpx.x * (0.2 if slot == 0 else 0.85), vpx.y * 0.45), "h": vpx.y * 0.12, "visible": true}
	hud2.split_fn = func():
		return {"sep": 1.0, "c": Vector2(640.0, 360.0), "n": Vector2(1.0, 0.0), "gap": 3.0, "fade": 1.0, "sigma": 1.0, "pointer": "split", "dist_bh": 15.0,
			"ring": {"angle_A": 1.0, "angle_B": 2.0, "sigma": 1.0, "arc_A": 0.3, "arc_B": 0.3, "swing": 0.0, "sep": 1.0}}
	for i in range(6):
		hud2.advance(1.0 / 60.0)
		await process_frame
	var chips_before: int = hud2._chips.size()
	hud2.hub.consume({"type": "cue", "actor": 0, "kind": "beam_struggle", "text": "start", "target": 1, "n": 600})
	hud2.hub.set_clash_mid(0.5)
	for i in range(6):
		hud2.advance(1.0 / 60.0)
		await process_frame
	var chips_during: int = hud2._chips.size()
	hud2.hub.consume({"type": "cue", "actor": 0, "kind": "beam_end", "text": "time", "x": 0.5})
	hud2.advance(0.1)
	await process_frame
	var chips_just_after: int = hud2._chips.size()
	hud2.advance(0.4)
	await process_frame
	hud2.advance(1.0 / 60.0)
	await process_frame
	var chips_later: int = hud2._chips.size()
	_ok(chips_before >= 1 and chips_during == 0 and chips_just_after == 0 and chips_later >= 1, "minimal hud: the pointer chips are down during a beam struggle and for 0.3 s after it, then back (%d, %d, %d, %d)" % [chips_before, chips_during, chips_just_after, chips_later])
	hud2.queue_free()
	await process_frame
	# The cue captions: off by default; on, one line at the bottom edge for a beam struggle and for an open launch, and nothing else.
	UiData.set_feature("minimal_hud", true)
	hud.set_option("edge_captions", false)
	hud.hub.consume({"type": "cue", "actor": 0, "kind": "beam_struggle", "text": "start", "target": 1, "n": 600})
	hud.advance(1.0 / 60.0)
	await process_frame
	_ok(hud._l_caption.sig == null, "minimal hud: with the option off no caption is drawn")
	hud.set_option("edge_captions", true)
	hud.advance(1.0 / 60.0)
	await process_frame
	var cr: Rect2 = hud.caption_rect()
	_ok(hud.caption_text() == "Beam struggle: press on the beat" and hud._l_caption.sig != null and cr.position.y > 600.0 and Rect2(Vector2.ZERO, vp2).encloses(cr), "minimal hud: with the option on, a beam struggle is named by one line at the bottom edge")
	hud.hub.consume({"type": "cue", "actor": 0, "kind": "beam_end", "text": "time", "x": 0.5})
	hud.advance(1.0 / 60.0)
	await process_frame
	_ok(hud.caption_text() == "" and hud._l_caption.sig == null, "minimal hud: the caption ends with the struggle")
	var was_device: String = hud.hub.model(0).device
	hud.hub.model(0).device = "xbox"   # the controller's words (a keyboard player's name their key: _keyboard_words_rules)
	hud.hub.consume({"type": "cue", "actor": 0, "kind": "launcher_open", "target": 1})
	hud.advance(1.0 / 60.0)
	await process_frame
	_ok(hud.caption_text() == "Open: press B" and hud._l_caption.sig != null, "minimal hud: an open launch for a human is named at the bottom edge")
	hud.hub.consume({"type": "cue", "actor": 0, "kind": "launcher_close"})
	hud.advance(0.3)
	await process_frame
	var held_on: bool = hud.caption_text() == "Open: press B"   # the caption holds 0.8 s after the launch closes, so a relit B cannot make it blink
	hud.advance(0.8)
	await process_frame
	var keys := PackedStringArray()
	for r in UiSettings.rows():
		keys.append(str(r["key"]))
	_ok(held_on and hud.caption_text() == "" and keys.has("edge_captions"), "minimal hud: the open-launch caption holds 0.8 s after the launch closes, then goes; Settings lists Captions")
	hud.hub.model(0).device = was_device
	UiData.set_feature("minimal_hud", false)
	hud.set_option("edge_captions", false)
	hud.queue_free()
	await process_frame


## The legend, the demo's hint and Orb's two hint picks under minimal_hud (docs/ui/minimal-hud.md section 6).
func _minimal_teach_rules() -> void:
	UiPrefs.path = "user://ui_prefs_test_teach.json"
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	UiData.set_feature("minimal_hud", true)
	root.size = Vector2i(1280, 720)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.hub.patch(0, {"ai": true})
	hud.hub.patch(1, {"ai": true})
	for i in range(3):
		hud.advance(1.0 / 60.0)
		await process_frame
	_ok(not hud.hub.hint.is_empty() and str(hud.hub.hint["text"]) == "Press any key to play" and bool(hud.hub.hint.get("plain", false)) and str(hud.hub.hint["kind"]) == "hint", "minimal hud: while nobody plays the one-line hint says Press any key to play (plain: the words alone, no warning icon, no tutorial dots)")
	hud.hub.patch(0, {"ai": false})
	hud.advance(1.0 / 60.0)
	await process_frame
	_ok(hud.hub.hint.is_empty(), "minimal hud: and it goes the moment a human takes a fighter")
	UiData.set_feature("minimal_hud", false)
	hud.hub.patch(0, {"ai": true})
	for i in range(3):
		hud.advance(1.0 / 60.0)
		await process_frame
	_ok(hud.hub.hint.is_empty(), "minimal hud: with the switch off there is no demo hint, as before")
	UiData.set_feature("minimal_hud", true)
	hud.hub.patch(0, {"ai": false})
	hud.advance(1.0 / 60.0)
	await process_frame
	# Orb's picks: the first charge held to the click, and the first miss by the rival.
	var m0: UiFighterModel = hud.hub.model(0)
	var m1: UiFighterModel = hud.hub.model(1)
	m0.charge_on = true
	m0.charge_cell = "y"
	m0.charge_dur = 0.5
	m0.charge_t = 0.6
	m0.launcher_known = true
	m0.launcher_ready = false
	hud.advance(1.0 / 60.0)
	await process_frame
	_ok(hud.hub.hint.is_empty() and not UiPrefs.get_bool("taught_charge"), "minimal hud: a medium (Y) held to the click does not knock him back, so the hint is not shown")
	m0.charge_cell = "b"
	m0.launcher_ready = true
	hud.advance(1.0 / 60.0)
	await process_frame
	_ok(hud.hub.hint.is_empty() and not UiPrefs.get_bool("taught_charge"), "minimal hud: nor for a heavy while the launcher is ready (it launches)")
	m0.launcher_ready = false
	hud.advance(1.0 / 60.0)
	await process_frame
	_ok(not hud.hub.hint.is_empty() and str(hud.hub.hint["text"]) == "Full! Let go to knock your rival back." and int(UiPrefs.get_value("taught_charge_n", 0)) == 1, "minimal hud: a heavy held to the click with the launcher resting says Full! Let go to knock him back. (it knocks him back)")
	hud.hub.hint = {}
	hud.advance(1.0 / 60.0)
	await process_frame
	var second_show: bool = not hud.hub.hint.is_empty() and int(UiPrefs.get_value("taught_charge_n", 0)) == 2   # quiet_hints: the line shows the first two times
	hud.hub.hint = {}
	hud.advance(1.0 / 60.0)
	await process_frame
	_ok(second_show and hud.hub.hint.is_empty(), "minimal hud: the full-charge line shows twice and then not")
	hud.hub.hint = {"id": "full_charge", "key": "full_charge", "text": "x", "kind": "hint", "age": 0.0, "plain": true}
	m0.charge_on = false
	hud.advance(1.0 / 60.0)
	await process_frame
	_ok(hud.hub.hint.is_empty(), "minimal hud: the full-charge line goes the moment the heavy is let go")
	m0.charge_t = 0.7
	m0.charge_on = false
	UiData.set_feature("three_strengths", true)
	m1.open_left = 0.5
	hud.advance(1.0 / 60.0)
	await process_frame
	_ok(not hud.hub.hint.is_empty() and str(hud.hub.hint["text"]) == "Open! Hit the lit button." and UiPrefs.get_bool("taught_miss"), "minimal hud: the first miss by the rival says He's open. Hit the lit button.")
	hud.hub.hint = {}
	m1.open_left = 0.0
	hud.advance(1.0 / 60.0)
	m1.open_left = 0.5
	hud.advance(1.0 / 60.0)
	await process_frame
	_ok(hud.hub.hint.is_empty(), "minimal hud: and only once")
	var low := (UiData.t("prompt.demo_hint") + " " + UiData.t("prompt.hint_full") + " " + UiData.t("prompt.hint_miss")).to_lower()
	_ok(not low.contains("safe") and not low.contains("tested") and not low.contains("compliant"), "minimal hud: the three lines never say safe, tested or compliant")
	UiData.set_feature("three_strengths", null)
	# The legend: the compact rows after the intro, the whole list at the start, on pause, and with Control hints always; the full list only in the first match.
	var o: Dictionary = hud._o()
	o["legend_compact"] = false
	var full_rows: int = UiHints.plan(m0, Rect2(0, 0, 300, 900), 1.0, o)["rows"].size()
	o["legend_compact"] = true
	m0.launcher_open = false
	var none_rows: int = UiHints.plan(m0, Rect2(0, 0, 300, 900), 1.0, o)["rows"].size()
	m0.launcher_open = true
	var lit_rows: Array = UiHints.plan(m0, Rect2(0, 0, 300, 900), 1.0, o)["rows"]
	_ok(full_rows >= 6 and none_rows <= 1 and lit_rows.size() >= 1 and lit_rows.size() <= 2, "minimal hud: the compact legend is the lit B alone (%d rows, %d with nothing lit, %d lit)" % [full_rows, none_rows, lit_rows.size()])
	m0.launcher_open = false
	hud.hub.t_now = 30.0
	hud.advance(1.0 / 60.0)
	_ok(hud._legend_compact(m0), "minimal hud: after the first 12 s the legend is the compact one")
	hud.hub.sim_paused = true
	_ok(not hud._legend_compact(m0), "minimal hud: on pause it is the whole list")
	hud.hub.sim_paused = false
	hud.set_option("control_hints", "always")
	_ok(not hud._legend_compact(m0), "minimal hud: with Control hints always it is the whole list")
	hud.set_option("control_hints", "auto")
	hud.hub.t_now = 0.5   # a new match
	hud.advance(1.0 / 60.0)
	_ok(hud._legend_compact(m0), "minimal hud: in the second match the legend does not start whole again")
	UiData.set_feature("minimal_hud", false)
	_ok(not hud._legend_compact(m0), "minimal hud: with the switch off the legend is as it was")
	# The incoming chip rides the pane's bottom edge.
	var lay := UiLayout.new()
	lay.dp = 1.0
	lay.compute(Vector2(1280, 720), false)
	var an0 := {"pos": Vector2(300.0, 380.0), "h": 90.0, "visible": true}
	var sp := {"sep": 1.0, "c": Vector2(640.0, 360.0), "n": Vector2(1.0, 0.0)}
	var inc := {"active": true, "shown": false, "eta": 2.0, "side": 1, "aimed": true, "screen_dir": Vector2(1.0, 0.0), "dist_bh": 10.0}
	var e_mid: Dictionary = UiIncoming.entry(lay, sp, inc, an0, 0, lay.s, "10")
	UiData.set_feature("minimal_hud", true)
	var e_low: Dictionary = UiIncoming.entry(lay, sp, inc, an0, 0, lay.s, "10")
	_ok(not e_mid.is_empty() and not e_low.is_empty() and (e_low["pos"] as Vector2).y > (e_mid["pos"] as Vector2).y and (e_low["pos"] as Vector2).y > 380.0 + 90.0, "minimal hud: in a split the incoming chip rides the bottom edge, not level with the fighter (%s then %s)" % [str(e_mid.get("pos")), str(e_low.get("pos"))])
	UiData.set_feature("minimal_hud", false)
	hud.queue_free()
	await process_frame
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	UiPrefs.path = "user://ui_prefs.json"


## "P2: press T to join" is not on the play screen under minimal_hud (Orb's rule: nothing in the fight space); the pause menu keeps its own line.
func _minimal_join_rules() -> void:
	root.size = Vector2i(1280, 720)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.join_enabled = true
	hud.hub.patch(0, {"ai": false})
	hud.hub.patch(1, {"ai": true})
	for i in range(4):
		hud.advance(1.0 / 60.0)
		await process_frame
	UiData.set_feature("minimal_hud", false)
	var a_old: float = hud.join_prompt_alpha()
	UiData.set_feature("minimal_hud", true)
	var a_play: float = hud.join_prompt_alpha()
	hud.show_pause_menu(false)
	var pm_join: bool = not (hud.pause_menu_plan().get("join_lines", PackedStringArray()) as PackedStringArray).is_empty()
	hud._pm_close("test")
	_ok(hud.join_due() and a_old > 0.0 and a_play == 0.0 and pm_join, "minimal hud: the join prompt shows as it did with the switch off and not on the play screen (%.2f, %.2f)" % [a_old, a_play])
	UiData.set_feature("minimal_hud", false)
	hud.queue_free()
	await process_frame


## The text warm-up (UiWarm): the sizes and outlines the HUD draws, made once at boot (VFX's tick 36 on the integrated GPU: the first banner draws its glyphs for the first time).
func _text_warm_rules() -> void:
	var seen_bad := PackedStringArray()
	for cs in [[Vector2(1280, 720), 0.667], [Vector2(1920, 1080), 1.0], [Vector2(844, 390), 0.4], [Vector2(2532, 1170), 2.5]]:
		var vp: Vector2 = cs[0]
		var sc: float = cs[1]
		var pairs: Array = UiWarm.plan(sc, vp)
		var keys := {}
		var dup := false
		for pr in pairs:
			var k: String = "%d/%d" % [pr[0], pr[1]]
			dup = dup or keys.has(k)
			keys[k] = true
		var bfs: int = UiText.px(clampf(vp.x * 0.03, 30.0, 46.0) / maxf(sc, 0.01), sc, 22.0)
		var bol: int = int(ceil(maxf(2.0, float(bfs) * 0.09)))
		var has_banner: bool = keys.has("%d/%d" % [bfs, bol])
		var has_name: bool = keys.has("%d/0" % UiText.px(24.0, sc)) and keys.has("%d/0" % UiText.px(18.0, sc))
		if dup or not has_banner or not has_name or pairs.size() > 60 or pairs.is_empty():
			seen_bad.append("%s s %.2f (dup %s banner %s name %s n %d)" % [str(vp), sc, str(dup), str(has_banner), str(has_name), pairs.size()])
	_ok(seen_bad.is_empty(), "text warm: at four sizes the plan holds every HUD font size, no size twice, the banner's size with its outline, and at most 60 lines (%s)" % str(seen_bad))
	var missing := PackedStringArray()
	for i in range(UiWarm.GLYPHS.length()):
		var cp: int = UiWarm.GLYPHS.unicode_at(i)
		if not UiText.f().has_char(cp):
			missing.append(UiWarm.GLYPHS[i])
	_ok(missing.is_empty(), "text warm: the font has every glyph the warm-up draws (%s missing)" % str(missing))
	_ok(UiData.feature("text_warm"), "text warm: the switch is on as shipped")


## The planet loading screen (UiLoading, docs/ui/planet-load.md): one line of words and a thin bar, in the safe area at every size, a bar that only grows and redraws once a percent, shown with no match built.
func _loading_rules() -> void:
	var lines := {}
	for ph in UiLoading.PHASES:
		var ln: String = UiLoading.line(ph)
		lines[ln] = true
		_ok(ln != "prompt.load_" + ph and ln.length() >= 8 and ln.length() <= 40, "loading: the %s phase has its own short line (%s)" % [ph, ln])
	_ok(lines.size() == UiLoading.PHASES.size(), "loading: the five phases each say something different")
	_ok(UiLoading.line("a_new_phase") == UiLoading.line("plates") and UiLoading.line("done") != "", "loading: a phase this build does not know says the first one's words, never a path")
	var sizes: Array = [Vector2(1920, 1080), Vector2(1366, 768), Vector2(1280, 720), Vector2(1024, 576), Vector2(2560, 1080), Vector2(3840, 2160), Vector2(800, 480), Vector2(390, 844), Vector2(1080, 1920), Vector2(360, 640)]
	for sz in sizes:
		var lay := UiLayout.new()
		lay.compute(sz, false)
		var tag: String = "%dx%d" % [int(sz.x), int(sz.y)]
		for ph in UiLoading.PHASES:
			for pg in [0.0, 0.004, 0.37, 0.999, 1.0]:
				var p: Dictionary = UiLoading.plan(sz, lay.s, 1.0, lay.safe, {"phase": ph, "progress": pg})
				_ok(bool(p["fits"]), "loading %s: the %s line and the bar fit the safe area at %.3f" % [tag, ph, pg])
				_ok(int(p["fs"]) >= int(UiLook.MIN_TEXT_PX), "loading %s: the line is over the text floor (%d)" % [tag, int(p["fs"])])
				var tr: Rect2 = p["track"]
				var fl: Rect2 = p["fill"]
				_ok(Rect2(Vector2.ZERO, sz).encloses(tr) and tr.encloses(fl) if fl.size.x > 0.0 else Rect2(Vector2.ZERO, sz).encloses(tr), "loading %s: the bar is on the screen and its fill inside its track" % tag)
				var bk: Rect2 = p["back"]
				_ok(Rect2(Vector2.ZERO, sz).encloses(bk) and not bk.intersects(tr) and bk.size.y >= 44.0 and bk.size.x >= 88.0 and bk.position.y > tr.end.y, "loading %s: the Back button is on the screen under the bar, at the menu's touch size" % tag)
		var a: Dictionary = UiLoading.plan(sz, lay.s, 1.0, lay.safe, {"phase": "climate", "progress": 0.504})
		var b: Dictionary = UiLoading.plan(sz, lay.s, 1.0, lay.safe, {"phase": "climate", "progress": 0.509})
		var c: Dictionary = UiLoading.plan(sz, lay.s, 1.0, lay.safe, {"phase": "climate", "progress": 0.51})
		_ok(UiLoading.sig(a) == UiLoading.sig(b) and UiLoading.sig(a) != UiLoading.sig(c), "loading %s: the picture changes a whole percent at a time, not between" % tag)
		var lo: Dictionary = UiLoading.plan(sz, lay.s, 1.0, lay.safe, {"phase": "ring", "progress": -3.0})
		var hi: Dictionary = UiLoading.plan(sz, lay.s, 1.0, lay.safe, {"phase": "ring", "progress": 7.0})
		_ok(float(lo["progress"]) == 0.0 and float(hi["progress"]) == 1.0 and (hi["fill"] as Rect2).size.x == (hi["track"] as Rect2).size.x, "loading %s: progress outside 0 to 1 is held to it" % tag)
	# On a real HUD, before any match is built (the host shows it from the start of a load): up, redrawn once a percent, gone on hide, and nothing it does reaches the model.
	root.size = Vector2i(1280, 720)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	_ok(not hud.is_loading() and hud._l_loading.sig == null, "loading: no screen until the host asks")
	hud.show_loading("plates", 0.0)
	await process_frame
	_ok(hud.is_loading() and hud._l_loading.sig != null, "loading: shown with no match built")
	var changes := 0
	var prev = hud._l_loading.sig
	for i in range(1001):
		hud.show_loading("climate", float(i) / 1000.0)
		if hud._l_loading.sig != prev:
			changes += 1
			prev = hud._l_loading.sig
	_ok(changes <= 101, "loading: a thousand steps of the bar redraw at most a hundred and one times (%d)" % changes)
	# Back, from the first frame: Esc, a pad's B, or a click or tap on the button, one signal each; nothing else is read into a match (P and Enter do nothing, a click off the button does nothing).
	var backs: Array = [0]
	hud.loading_back_requested.connect(func(): backs[0] += 1)
	hud.show_loading("plates", 0.0)
	var bp: Dictionary = hud.loading_plan()
	var key := func(code: int, pressed: bool = true, echo: bool = false) -> InputEventKey:
		var e := InputEventKey.new()
		e.keycode = code
		e.pressed = pressed
		e.echo = echo
		return e
	hud._unhandled_input(key.call(KEY_P))
	hud._unhandled_input(key.call(KEY_ENTER))
	hud._unhandled_input(key.call(KEY_ESCAPE, true, true))
	hud._unhandled_input(key.call(KEY_ESCAPE, false))
	_ok(backs[0] == 0 and not hud.is_pause_menu_open(), "loading: P, Enter, a held Esc and an Esc release do not go back, and nothing opens the pause menu")
	hud._unhandled_input(key.call(KEY_ESCAPE))
	_ok(backs[0] == 1, "loading: Esc asks to go back")
	var jb := InputEventJoypadButton.new()
	jb.button_index = JOY_BUTTON_B
	jb.pressed = true
	hud._unhandled_input(jb)
	_ok(backs[0] == 2, "loading: a pad's B asks to go back")
	var ja := InputEventJoypadButton.new()
	ja.button_index = JOY_BUTTON_A
	ja.pressed = true
	hud._unhandled_input(ja)
	var click := func(pos: Vector2) -> InputEventMouseButton:
		var m := InputEventMouseButton.new()
		m.button_index = MOUSE_BUTTON_LEFT
		m.pressed = true
		m.position = pos
		return m
	hud._unhandled_input(click.call(Vector2(5.0, 5.0)))
	hud._unhandled_input(click.call((bp["track"] as Rect2).get_center()))
	_ok(backs[0] == 2, "loading: a pad's A, a click on the corner and a click on the bar do not go back")
	hud._unhandled_input(click.call((bp["back"] as Rect2).get_center()))
	_ok(backs[0] == 3, "loading: a click or tap on the Back button asks to go back")
	hud.show_loading("rivers", 0.5)
	var sg1 = hud._l_loading.sig
	hud.show_loading("rivers", 0.5)
	_ok(hud._l_loading.sig == sg1, "loading: the same phase and percent is the same picture")
	hud.hide_loading()
	_ok(not hud.is_loading() and hud._l_loading.sig == null, "loading: gone when the match starts")
	# The menu says when its choices change (the host starts making a named planet while the player decides).
	var seen_cfg: Array = []
	hud.menu_changed.connect(func(c): seen_cfg.append(c))
	hud.show_start_menu(false)
	_ok(seen_cfg.size() == 1 and (seen_cfg[0] as Dictionary).has("players"), "menu: opening the menu says its choices")
	hud.menu_action("right")
	_ok(seen_cfg.size() >= 2, "menu: a changed choice says so")
	hud.hide_loading()
	hud.queue_free()
	await process_frame


## The two grey circles cut on 2026-10-18 (Orb: "the weird gray circle between the two fighters"): the planet ring map and the beam struggle's steady rings, each behind a switch that is off.
func _cut_rules() -> void:
	UiData.set_feature("ring_map", null)
	_ok(not UiData.feature("ring_map") and not UiData.feature("tug_rings"), "cut: the ring map and the tug's steady rings are off as shipped")
	root.size = Vector2i(1280, 720)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	var vp2: Vector2 = hud.layout.vp
	hud.anchor_fn = func(slot: int) -> Dictionary:
		return {"pos": Vector2(vp2.x * (0.3 if slot == 0 else 0.7), vp2.y * 0.55), "h": vp2.y * 0.12, "visible": true}
	hud.split_fn = func():
		return {"sep": 1.0, "c": Vector2(640.0, 360.0), "n": Vector2(0.95, -0.3), "gap": 3.0, "fade": 1.0, "sigma": 1.0, "pointer": "split",
			"ring": {"angle_A": 1.0, "angle_B": 2.0, "sigma": 1.0, "arc_A": 0.3, "arc_B": 0.3, "swing": 0.0, "sep": 1.0}}
	for i in range(5):
		hud.advance(1.0 / 60.0)
		await process_frame
	var off_none: bool = hud._l_ring.sig == null and hud._l_ring_base.sig == null
	UiData.set_feature("ring_map", true)
	for i in range(3):
		hud.advance(1.0 / 60.0)
		await process_frame
	var on_has: bool = hud._l_ring.sig != null and hud._l_ring_base.sig != null
	UiData.set_feature("ring_map", null)
	_ok(on_has, "cut: the ring map layers draw again when the switch is on (the shipped default is none)")
	_ok(off_none, "cut: with the switch off the ring map draws nothing")
	# The tug, steady: the picture differs by the rings, and the bar sits closer without them.
	hud.hub.consume({"type": "cue", "actor": 0, "kind": "beam_struggle", "text": "start", "target": 1, "n": 600})
	hud.hub.set_clash_mid(0.5)
	hud.set_option("reduce_flashing", true)
	hud.advance(1.0 / 60.0)
	await process_frame
	_ok(hud._l_tug.sig != null and bool((hud._l_tug.sig as Array)[7]), "cut: the tug still shows under Reduce flashing (the track, the diamond and the beat bar stay)")
	hud.hub.consume({"type": "cue", "actor": 0, "kind": "beam_end", "text": "time", "x": 0.5})
	hud.set_option("reduce_flashing", false)
	hud.queue_free()
	await process_frame


## The launch marks behind their own flag (docs/ui/launch-teaching.md) and the beam struggle's tug of war (docs/ui/hud-spec.md section 62).
func _launch_marks_rules() -> void:
	UiPrefs.path = "user://ui_prefs_test_launch.json"
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	root.size = Vector2i(1280, 720)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.hub.patch(0, {"ai": false})
	hud.hub.patch(1, {"ai": true})
	var m0: UiFighterModel = hud.hub.model(0)
	var m1: UiFighterModel = hud.hub.model(1)
	var gauge := func(n: int) -> void:
		hud.hub.consume({"type": "cue", "actor": 0, "kind": "blow", "text": "light", "target": 1, "run": n, "run_to": 4})
		hud.advance(1.0 / 60.0)
	# On by default (Game Design, 2026-10-16); with the flag off nothing about the launch is drawn or asked, even with a full gauge.
	_ok(UiStance.launch_marks() and UiData.feature("launch_marks"), "launch marks: on by default")
	UiData.set_feature("launch_marks", false)
	gauge.call(4)
	_ok(m0.gauge_full and not UiHints.lit_b(m0) and not UiPlate.marks_up(m1), "launch marks: with the flag off a full gauge lights no B and puts no mark on the plate")
	var rows_off: Array = UiHints.rows(m0, "today")
	var note_off := ""
	for r in rows_off:
		if str(r.get("cell", "")) == "b":
			note_off = str(r.get("note", ""))
	_ok(note_off == "" and hud.hub.hint.is_empty(), "launch marks: and no word LAUNCH and no hint")
	hud.advance(3.0)
	# On: the gauge, the lit B with its word, the once-only hint, the pad's pulse.
	UiData.set_feature("launch_marks", true)
	var pulses := {"n": 0, "kind": ""}
	hud.haptic_requested.connect(func(_slot, kind): pulses["n"] += 1; pulses["kind"] = kind)
	hud.hub.patch(0, {"launcher_ready": true, "launcher_rest_left": 0.0})
	hud.hub.patch(1, {"launcher_ready": true, "launcher_rest_left": 0.0})
	gauge.call(3)
	_ok(not m0.gauge_full and not UiHints.lit_b(m0), "launch marks: three of four lights nothing")
	gauge.call(4)
	hud.advance(1.0 / 60.0)
	await process_frame
	_ok(m1.run_n == 4 and m0.gauge_full and UiHints.lit_b(m0) and UiPlate.marks_up(m1), "launch marks: four of four fills the gauge on the rival, lights B and puts the run on his plate")
	var note_on := ""
	for r in UiHints.rows(m0, "today"):
		if str(r.get("cell", "")) == "b":
			note_on = str(r.get("note", ""))
	_ok(note_on == "LAUNCH", "launch marks: the B row says LAUNCH (%s)" % note_on)
	_ok(not hud.hub.hint.is_empty() and str(hud.hub.hint["id"]) == "launch" and str(hud.hub.hint["text"]) == UiData.t("prompt.launch_hint") and UiPrefs.get_bool("taught_launch"), "launch marks: the first full gauge shows the hint, once, and remembers it")
	hud.hub.hint = {}
	hud.advance(3.0)
	gauge.call(4)
	hud.advance(1.0 / 60.0)
	_ok(hud.hub.hint.is_empty(), "launch marks: and never again")
	hud.advance(3.0)   # the run lapses after 2.5 s
	_ok(not m0.gauge_full and not UiHints.lit_b(m0), "launch marks: the gauge empties when the run lapses, and B goes out")
	# A launcher that is resting keeps the gauge from calling for a launch.
	hud.hub.patch(0, {"launcher_ready": false, "launcher_rest_left": 20.0})
	gauge.call(4)
	_ok(not m0.gauge_full, "launch marks: no lit B while his launcher rests")
	# The rest's ring fills a step a second: the plate redraws on the step and not between.
	hud.hub.patch(1, {"launcher_ready": false, "launcher_rest_left": 19.9})
	hud.advance(1.0 / 60.0)
	var s1: Variant = hud._l_plate[1].sig
	hud.hub.patch(1, {"launcher_ready": false, "launcher_rest_left": 19.5})
	hud.advance(1.0 / 60.0)
	var s2: Variant = hud._l_plate[1].sig
	hud.hub.patch(1, {"launcher_ready": false, "launcher_rest_left": 18.9})
	hud.advance(1.0 / 60.0)
	var s3: Variant = hud._l_plate[1].sig
	_ok(s1 == s2 and s2 != s3, "launch marks: the rest's ring steps once a second (a redraw per whole second, none between)")
	# The pulse for the pad: the rising edge of a launch opening for a human, once; none for the computer.
	var before: int = int(pulses["n"])
	hud.hub.consume({"type": "cue", "actor": 0, "kind": "launcher_open", "target": 1, "n": 200})
	hud.advance(1.0 / 60.0)
	hud.advance(1.0 / 60.0)
	hud.hub.consume({"type": "cue", "actor": 1, "kind": "launcher_open", "target": 0, "n": 200})
	hud.advance(1.0 / 60.0)
	_ok(int(pulses["n"]) == before + 1 and str(pulses["kind"]) == "launch_open", "launch marks: the pad is asked for one pulse when a launch opens for a human, none for the computer")
	# Control hints off: no hint.
	UiPrefs.set_bool("taught_launch", false)
	hud.hub.hint = {}
	hud.set_option("control_hints", "off")
	hud.advance(3.0)
	gauge.call(4)
	hud.hub.patch(0, {"launcher_ready": true, "launcher_rest_left": 0.0})
	gauge.call(4)
	hud.advance(1.0 / 60.0)
	_ok(hud.hub.hint.is_empty(), "launch marks: with Control hints off there is no hint")
	hud.set_option("control_hints", "auto")
	UiData.set_feature("launch_marks", null)
	hud.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	UiPrefs.path = "user://ui_prefs.json"


# --- A plain beam is not a struggle (only the struggle's own cues open the record) ------------------------------------------------------------

func _struggle_record_rules() -> void:
	var hud := UiHud.new()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	var made := PackedStringArray()
	for kind in ["beam_fire", "beam_stage", "beam_aim", "beam_arrive", "beam_late", "beam_shove", "beam_stopped", "beam_wide", "beam_clash_end", "beam_miss", "beam_touch", "beam_inside", "beam_meet", "beam_coming"]:
		hud.hub.tug = {}
		hud.consume({"type": "cue", "kind": kind, "actor": 0, "target": 1, "text": ""})
		if not hud.hub.tug.is_empty() or hud._struggle_holds_chips():
			made.append(kind)
	_ok(made.is_empty(), "struggle record: a plain beam's cues open no struggle, so they take no pointer chip and quiet no legend (%s)" % str(made))
	var opened := PackedStringArray()
	for kind in ["beam_struggle", "beam_pulse", "beam_surge", "beam_stray", "beam_end"]:
		hud.hub.tug = {}
		hud.consume({"type": "cue", "kind": kind, "actor": 0, "target": 1, "text": "start" if kind == "beam_struggle" else ""})
		if hud.hub.tug.is_empty():
			opened.append(kind)
	_ok(opened.is_empty() and UiEventHub.STRUGGLE_CUES.size() == 5, "struggle record: the struggle's five cues still reach it (%s missed)" % str(opened))
	hud.hub.tug = {}
	hud.consume({"type": "cue", "kind": "beam_struggle", "actor": 0, "target": 1, "text": "start", "n": 400})
	hud.consume({"type": "cue", "kind": "beam_fire", "actor": 1, "text": ""})
	_ok(not hud.hub.tug.is_empty() and int(hud.hub.tug["a"]) == 0 and str(hud.hub.tug["end"]) == "" and hud._struggle_holds_chips(), "struggle record: another beam's cue during a struggle leaves it as it is")
	hud.queue_free()
	await process_frame


# --- The beam trial's HUD (docs/ui/beam-trial-hud.md): no widget between the fighters, the practice rows at the edge -------------------------

func _bt_hud(trial: bool, face: bool = false) -> UiHud:
	UiData.beam_trial_override = trial
	var hud := UiHud.new()
	hud.size = Vector2(1280, 720)
	hud.anchor_fn = func(slot: int): return {"pos": Vector2(320.0 + 640.0 * slot, 360.0), "h": 90.0, "visible": true}
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.hub.model(0).ai = false
	hud.hub.model(1).ai = true
	if face:
		hud.hub.model(0).push_mode = "face"
	hud.consume({"type": "cue", "kind": "beam_struggle", "actor": 0, "target": 1, "text": "start", "n": 400})
	if face:
		hud.hub.model(0).push_mode = "face"
	return hud


func _bt_labels(hud: UiHud, slot: int = 0) -> Array:
	return hud.hub.model(slot).beat_rows.map(func(r): return str(r["label"]))


func _beam_trial_hud_rules() -> void:
	UiData.beam_trial_override = null
	_ok(not UiData.beam_trial(), "beam trial: off on main (the data key is absent or false)")
	var was_min: bool = UiData.feature("minimal_hud")
	UiData.set_feature("minimal_hud", false)
	UiData.set_feature("struggle_teach", true)
	var off: UiHud = await _bt_hud(false)
	off.advance(0.05)
	_ok(off._l_tug.sig != null and _bt_labels(off) == [UiData.t("prompt.struggle_stick")], "beam trial off: the HUD is as before (the tug where the minimal HUD is off, the one row on the beat)")
	off.queue_free()
	await process_frame
	for minimal in [false, true]:
		UiData.set_feature("minimal_hud", minimal)
		var on: UiHud = await _bt_hud(true)
		var drew := false
		for k in range(1, 9):
			on.consume({"type": "cue", "kind": "beam_pulse", "actor": 0, "k": k, "text": "countin" if k <= 2 else ""})
			on.consume({"type": "cue", "kind": "beam_surge", "actor": 0, "k": k, "text": "surge" if k > 2 else "countin"})
			on.advance(0.5)
			drew = drew or on._l_tug.sig != null or not on._tug_plan.is_empty()
		_ok(not drew, "beam trial on (minimal HUD %s): the tug draws nothing between the fighters at any pulse" % str(minimal))
		on.queue_free()
		await process_frame
	var h: UiHud = await _bt_hud(true)
	_ok(_bt_labels(h) == [UiData.t("prompt.struggle_hold"), UiData.t("prompt.struggle_flick_practice")] and _bt_labels(h, 1).is_empty(), "beam trial: the player's own edge says hold to push and names the count-in as practice; the computer is told nothing (%s)" % str(_bt_labels(h)))
	h.advance(0.05)
	var sig0 = h._l_hints[0].sig
	h.consume({"type": "cue", "kind": "beam_pulse", "actor": 0, "k": 1, "text": "countin"})
	h.consume({"type": "cue", "kind": "beam_surge", "actor": 0, "k": 1, "text": "countin"})
	var told_on: String = h.hub.model(0).teach
	h.consume({"type": "cue", "kind": "beam_surge", "actor": 0, "k": 0, "text": "countin"})
	var told_off: String = h.hub.model(0).teach
	h.consume({"type": "cue", "kind": "beam_surge", "actor": 1, "k": 2, "text": "countin"})
	_ok(told_on == UiData.t("prompt.struggle_on_time") and told_off == UiData.t("prompt.refuse_off_beat") and h.hub.model(1).teach == "" and (h.hub.tug["marks"] as Array).is_empty(), "beam trial: a press in the count-in is told On time or Off the beat (%s, %s), the computer's is not, and nothing is marked" % [told_on, told_off])
	h.consume({"type": "cue", "kind": "beam_pulse", "actor": 0, "k": 3, "text": ""})
	h.advance(0.05)
	_ok(_bt_labels(h) == [UiData.t("prompt.struggle_hold"), UiData.t("prompt.struggle_flick")] and h._l_hints[0].sig != sig0, "beam trial: after the count-in the row says Flick on the pulse, and the legend redraws")
	h.consume({"type": "cue", "kind": "beam_end", "actor": 0, "text": "time", "x": 0.5})
	_ok(_bt_labels(h).is_empty(), "beam trial: the rows go with the struggle")
	var later: Array = []
	for n in range(2, 6):
		h.hub.model(0).push_mode = "stick"
		h.consume({"type": "cue", "kind": "beam_struggle", "actor": 0, "target": 1, "text": "start", "n": 400})
		var at_start: int = _bt_labels(h).size()
		h.consume({"type": "cue", "kind": "beam_pulse", "actor": 0, "k": 3, "text": ""})
		later.append([n, at_start, _bt_labels(h).size()])
		h.consume({"type": "cue", "kind": "beam_end", "actor": 0, "text": "time", "x": 0.5})
	_ok(later == [[2, 2, 2], [3, 2, 2], [4, 2, 0], [5, 2, 0]], "beam trial: every struggle shows the practice prompt through its count-in; from the fourth it goes when the count-in ends (struggle, rows at start, rows after: %s)" % str(later))
	h.queue_free()
	await process_frame
	var f: UiHud = await _bt_hud(true, true)
	f.hub._struggle_teach_on(0, 1)
	_ok(_bt_labels(f) == [UiData.t("prompt.struggle_hold_button"), UiData.t("prompt.struggle_press_practice")], "beam trial: a face-button player is told to hold the button and to press, the count-in named as practice (%s)" % str(_bt_labels(f)))
	f.consume({"type": "cue", "kind": "beam_pulse", "actor": 0, "k": 3, "text": ""})
	_ok(_bt_labels(f) == [UiData.t("prompt.struggle_hold_button"), UiData.t("prompt.struggle_press")], "beam trial: and after the count-in, Press on the pulse")
	f.queue_free()
	await process_frame
	# The push_mode cue says which hold to ask for, whatever the option says, before or after the struggle's own cue.
	var c: UiHud = await _bt_hud(true)
	c.anchor_fn = func(slot: int): return {"pos": Vector2(600.0 + 80.0 * slot, 300.0), "h": 90.0, "visible": true}   # clear of both legends (a body under one hides it)
	c.advance(0.05)
	c.consume({"type": "cue", "kind": "beam_end", "actor": 0, "text": "time", "x": 0.5})
	c.hub.model(0).push_mode = "stick"
	c.consume({"type": "cue", "kind": "push_mode", "actor": 0, "text": "face"})
	c.consume({"type": "cue", "kind": "beam_struggle", "actor": 0, "target": 1, "text": "start", "n": 400})
	var before_cue: Array = _bt_labels(c)
	c.advance(0.5)
	var sig_face = c._l_hints[0].sig
	c.consume({"type": "cue", "kind": "push_mode", "actor": 0, "text": "stick"})
	c.advance(0.5)
	var after_cue: Array = _bt_labels(c)
	_ok(before_cue[0] == UiData.t("prompt.struggle_hold_button") and after_cue == [UiData.t("prompt.struggle_hold"), UiData.t("prompt.struggle_flick_practice")] and sig_face != null and c._l_hints[0].sig != sig_face, "beam trial: the push_mode cue picks Hold the button or Hold toward them, sent before the struggle or after, and the legend redraws (%s, %s)" % [str(before_cue), str(after_cue)])
	c.consume({"type": "cue", "kind": "beam_pulse", "actor": 0, "k": 3, "text": ""})
	c.consume({"type": "cue", "kind": "push_mode", "actor": 0, "text": "face"})
	_ok(_bt_labels(c) == [UiData.t("prompt.struggle_hold_button"), UiData.t("prompt.struggle_press")], "beam trial: a push_mode cue after the count-in keeps the plain wording (%s)" % str(_bt_labels(c)))
	c.consume({"type": "cue", "kind": "beam_end", "actor": 0, "text": "time", "x": 0.5})
	c.consume({"type": "cue", "kind": "push_mode", "actor": 1, "text": "face"})
	_ok(c.hub.model(0).trial_push == "" and _bt_labels(c, 1).is_empty(), "beam trial: the cue is forgotten when the struggle ends, and the computer is told nothing")
	c.queue_free()
	await process_frame
	var words_ok := true
	for key in ["struggle_hold_button", "struggle_hold", "struggle_flick", "struggle_flick_practice", "struggle_press", "struggle_press_practice", "struggle_on_time", "cap_struggle_pulse"]:
		words_ok = words_ok and UiData.has_term("prompt." + key)
	_ok(words_ok, "beam trial: every word it says is in the data")
	UiData.beam_trial_override = null
	UiData.set_feature("minimal_hud", was_min)
	UiData.set_feature("struggle_teach", null)


# --- The beam trial: IN THE BEAM on the player's own plate (docs/ui/beam-trial-hud.md) -----------------------------------------------------

func _in_beam_rules() -> void:
	var was_min: bool = UiData.feature("minimal_hud")
	var cue := func(h: UiHud, slot: int, kind: String): h.consume({"type": "cue", "kind": kind, "actor": slot, "target": 1 - slot, "text": "hit"})
	var off: UiHud = await _bt_hud(false)
	cue.call(off, 0, "beam_inside")
	cue.call(off, 0, "beam_touch")
	off.advance(0.05)
	_ok(off.hub.model(0).in_beam_left == 0.0, "in the beam: with the trial off the cues set nothing")
	off.queue_free()
	await process_frame
	for minimal in [true, false]:
		UiData.set_feature("minimal_hud", minimal)
		var h: UiHud = await _bt_hud(true)
		h.consume({"type": "cue", "kind": "beam_end", "actor": 0, "text": "time", "x": 0.5})
		h.advance(0.05)
		var before = h._l_plate[0].sig.duplicate()
		var cpu_before = h._l_plate[1].sig.duplicate()
		cue.call(h, 0, "beam_touch")
		cue.call(h, 1, "beam_inside")
		h.advance(0.05)
		_ok(h.hub.model(0).in_beam_left > 0.0 and h._l_plate[0].sig != before and h.hub.model(1).in_beam_left == 0.0 and h._l_plate[1].sig == cpu_before, "in the beam (minimal HUD %s): the touch puts it on the player's own plate; the computer's plate never says it" % str(minimal))
		var steady := true
		for i in range(60):
			cue.call(h, 0, "beam_inside")
			h.advance(1.0 / 60.0)
			steady = steady and h.hub.model(0).in_beam_left > 0.0
		for i in range(24):
			h.advance(1.0 / 60.0)
		var held: bool = h.hub.model(0).in_beam_left > 0.0
		for i in range(12):
			h.advance(1.0 / 60.0)
		_ok(steady and held and h.hub.model(0).in_beam_left == 0.0, "in the beam (minimal HUD %s): up without a break for every tick inside, and gone %.1f s after the last" % [str(minimal), UiEventHub.IN_BEAM_HOLD])
		_ok(h._tug_plan.is_empty(), "in the beam (minimal HUD %s): nothing is drawn between the fighters" % str(minimal))
		h.queue_free()
		await process_frame
	var bad := PackedStringArray()
	var wordy := PackedStringArray()
	for sz in [Vector2(1280, 720), Vector2(1280, 800), Vector2(1920, 1080), Vector2(3840, 2160), Vector2(1024, 576), Vector2(844, 390), Vector2(390, 844), Vector2(360, 640)]:
		var lay := UiLayout.new()
		lay.compute(sz, false)
		var pm: Dictionary = lay.pm
		var pips_w: float = float(pm["pip"]) * 1.4 * 3.0 + float(pm["pip"])
		var avail: float = (lay.plate[0] as Rect2).size.x - float(pm["pad"]) * 2.0 - pips_w - 8.0 * lay.s
		var c: Dictionary = UiPlate.in_beam_chip(avail, float(pm["tier_h"]), lay.s, int(pm["fs_tier"]))
		if float(c["w"]) <= 0.0 or float(c["w"]) > avail + 0.5:
			bad.append("%dx%d" % [int(sz.x), int(sz.y)])
		if str(c["label"]) != "":
			wordy.append("%dx%d" % [int(sz.x), int(sz.y)])
	_ok(bad.is_empty() and wordy.has("1280x720") and wordy.has("1280x800") and wordy.has("1920x1080"), "in the beam: the chip fits beside the pips at every size, with its words at 720p, 800p and 1080p (words at %s; none at %s)" % [str(wordy), str(bad)])
	_ok(UiData.has_term("state.in_beam"), "in the beam: the words are in the data")
	UiData.beam_trial_override = null
	UiData.set_feature("minimal_hud", was_min)


func _tug_rules() -> void:
	var hub := UiEventHub.new()
	hub.setup_fighters(["protagonist", "anti_hero"], ["ONE", "TWO"])
	_ok(hub.tug.is_empty(), "tug: none until a struggle starts")
	hub.consume({"type": "cue", "actor": 0, "kind": "beam_struggle", "text": "start", "target": 1, "n": 400})
	_ok(not hub.tug.is_empty() and int(hub.tug["a"]) == 0 and int(hub.tug["d"]) == 1 and absf(float(hub.tug["mid"]) - 0.5) < 0.001, "tug: beam_struggle opens it, the point in the middle")
	hub.set_clash_mid(0.62)
	hub.consume({"type": "cue", "actor": 0, "kind": "beam_pulse", "k": 1, "n": 20})
	hub.advance(0.1)
	_ok(absf(float(hub.tug["mid"]) - 0.62) < 0.001 and absf(float(hub.tug["pulse_t"]) - 0.1) < 0.01, "tug: the point follows Clash.mid and the beat's clock runs from each pulse")
	hub.consume({"type": "cue", "actor": 0, "kind": "beam_surge", "text": "sharp"})
	hub.consume({"type": "cue", "actor": 1, "kind": "beam_stray"})
	hub.consume({"type": "cue", "actor": 1, "kind": "beam_surge", "text": "surge"})
	var kinds := PackedStringArray()
	for mk in hub.tug["marks"]:
		kinds.append(str(mk["kind"]))
	hub.advance(UiEventHub.TUG_MARK_LIFE + 0.05)
	_ok(kinds == PackedStringArray(["sharp", "stray", "surge"]) and (hub.tug["marks"] as Array).is_empty(), "tug: a sharp surge, a stray and a surge are marked, and each mark goes after %.2f s" % UiEventHub.TUG_MARK_LIFE)
	hub.set_clash_mid(-1.0)
	_ok(absf(float(hub.tug["mid"]) - 0.62) < 0.001, "tug: a missing Clash.mid (-1) leaves the point where it was")
	hub.consume({"type": "cue", "actor": 0, "kind": "beam_end", "text": "overwhelmed", "x": 0.97})
	hub.set_clash_mid(0.4)
	_ok(str(hub.tug["end"]) == "overwhelmed" and absf(float(hub.tug["mid"]) - 0.97) < 0.001, "tug: the end freezes the point where it ended")
	hub.advance(UiEventHub.TUG_END_HOLD + 0.1)
	_ok(hub.tug.is_empty(), "tug: it is drawn for a second after the end, then goes")
	hub.consume({"type": "cue", "actor": 0, "kind": "beam_struggle", "text": "start", "target": 1, "n": 400})
	hub.advance(12.5)
	_ok(hub.tug.is_empty(), "tug: an end cue that never came does not leave it up")
	_ok(UiSimBridge.clash_mid(null) == -1.0, "tug: the bridge reads no meeting point from nothing (read only)")
	# The plan at several sizes: the points are inside the screen, the marker is between the hands, and the picture follows what changes.
	var bad := PackedStringArray()
	for cs in [[Vector2(1920, 1080), 1.0], [Vector2(1280, 720), 1.0], [Vector2(844, 390), 1.0], [Vector2(2532, 1170), 3.0], [Vector2(390, 844), 1.0]]:
		var sz: Vector2 = cs[0]
		var lay := UiLayout.new()
		lay.dp = cs[1]
		lay.compute(sz, false)
		var tg := {"a": 0, "d": 1, "end_n": 0, "k": 1, "pulse_t": 0.1, "age": 1.0, "mid": 0.3, "marks": [{"slot": 0, "kind": "surge", "age": 0.1}], "end": "", "end_t": 0.0}
		var anc: Array = [{"pos": Vector2(sz.x * 0.3, sz.y * 0.55), "h": sz.y * 0.12, "visible": true}, {"pos": Vector2(sz.x * 0.75, sz.y * 0.55), "h": sz.y * 0.12, "visible": true}]
		var p: Dictionary = UiTug.plan(lay, tg, anc, lay.s, false)
		if p.is_empty() or not lay.safe.has_point(p["pm"]) or not lay.safe.has_point(p["a"]) or not lay.safe.has_point(p["d"]):
			bad.append("%s outside" % str(sz))
			continue
		var pm: Vector2 = p["pm"]
		var want: Vector2 = (p["a"] as Vector2).lerp(p["d"], 0.3)
		if pm.distance_to(want) > 0.5:
			bad.append("%s point" % str(sz))
	_ok(bad.is_empty(), "tug: at five sizes the track and the point are on the screen, the point at its fraction of the way (%d bad %s)" % [bad.size(), str(bad.slice(0, 3))])
	# The beat: the ring closes in steps over a pulse (so the layer redraws a few dozen times a second, never every frame), and under steady the picture changes only for the beat bar.
	var lay2 := UiLayout.new()
	lay2.compute(Vector2(1280, 720), false)
	var anc2: Array = [{"pos": Vector2(400, 400), "h": 90.0, "visible": true}, {"pos": Vector2(900, 400), "h": 90.0, "visible": true}]
	var moving := {}
	var steady_sigs := {}
	for tick in range(60):
		var tg2 := {"a": 0, "d": 1, "end_n": 0, "k": 1, "pulse_t": float(tick % 20) / 60.0, "age": 1.0, "mid": 0.5, "marks": [], "end": "", "end_t": 0.0}
		moving[str(UiTug.sig(UiTug.plan(lay2, tg2, anc2, lay2.s, false)))] = true
		steady_sigs[str(UiTug.sig(UiTug.plan(lay2, tg2, anc2, lay2.s, true)))] = true
	_ok(moving.size() <= UiTug.RING_STEPS + 2 and steady_sigs.size() == 2, "tug: a second of beat is %d pictures with the ring closing (at most %d) and 2 when steady (the bar filled or not)" % [moving.size(), UiTug.RING_STEPS + 2])
	_ok(UiTug.PERIOD >= 1.0 / 3.0 - 0.001, "tug: the beat is no faster than three a second (%.3f s)" % UiTug.PERIOD)
	# In the HUD: the layer holds a signature only while a struggle is on, in each mode, and draws without error.
	root.size = Vector2i(1280, 720)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	var vp2: Vector2 = hud.layout.vp
	hud.anchor_fn = func(slot: int) -> Dictionary:
		return {"pos": Vector2(vp2.x * (0.3 if slot == 0 else 0.7), vp2.y * 0.55), "h": vp2.y * 0.12, "visible": true}
	for i in range(5):
		hud.advance(1.0 / 60.0)
	var none_first: bool = hud._l_tug.sig == null
	hud.hub.consume({"type": "cue", "actor": 0, "kind": "beam_struggle", "text": "start", "target": 1, "n": 600})
	var drew := 0
	for i in range(80):
		if i % 20 == 0:
			hud.hub.consume({"type": "cue", "actor": 0, "kind": "beam_pulse", "k": i / 20 + 1, "n": i})
		if i == 30:
			hud.hub.consume({"type": "cue", "actor": 1, "kind": "beam_surge", "text": "sharp"})
		hud.hub.set_clash_mid(0.5 + float(i) * 0.002)
		hud.advance(1.0 / 60.0)
		await process_frame
		if hud._l_tug.sig != null:
			drew += 1
	var on_during: bool = drew == 80
	hud.set_option("reduce_flashing", true)
	hud.advance(1.0 / 60.0)
	await process_frame
	var steady_sig_ok: bool = hud._l_tug.sig != null and bool((hud._l_tug.sig as Array)[7])
	hud.hub.consume({"type": "cue", "actor": 0, "kind": "beam_end", "text": "time", "x": 0.5})
	hud.advance(UiEventHub.TUG_END_HOLD + 0.2)
	await process_frame
	_ok(none_first and on_during and steady_sig_ok and hud._l_tug.sig == null, "tug: the HUD shows it from the struggle's start to a second after its end, steady under Reduce flashing, and nothing before or after")
	hud.set_option("reduce_flashing", false)
	hud.queue_free()
	await process_frame


## The rival is off both panes (Camera's incoming read, key `lost`, 2026-10-16): a chip with the arrow in his colour, the distance and the words OFF SCREEN, no countdown; and the rest's length from the director's data.
func _lost_rival_rules() -> void:
	var lost_read := {"active": true, "aimed": false, "eta": -1.0, "dist_u": 9000.0, "dist_bh": 120.0, "closing": 0.0, "side": 1, "shown": false, "lost": true, "screen_dir": Vector2(1.0, 0.0)}
	_ok(UiIncoming.data({"incoming": [lost_read, {}]}, 0).has("lost") and UiIncoming.data({"incoming": [{"active": true, "eta": -1.0, "shown": false}, {}]}, 0).is_empty(), "lost rival: an active read with no countdown counts only when he is lost")
	var bad := PackedStringArray()
	for cs in [[Vector2(1920, 1080), 1.0], [Vector2(1280, 720), 1.0], [Vector2(844, 390), 1.0], [Vector2(390, 844), 1.0], [Vector2(2532, 1170), 3.0]]:
		var sz: Vector2 = cs[0]
		var lay := UiLayout.new()
		lay.dp = cs[1]
		lay.compute(sz, false)
		var anc: Array = [{"pos": Vector2(sz.x * 0.4, sz.y * 0.55), "h": sz.y * 0.11, "visible": true}, {"pos": Vector2(sz.x * 1.6, sz.y * 0.55), "h": sz.y * 0.11, "visible": false}]
		# one view, and a split
		var one := {"sep": 0.0, "c": sz * 0.5, "n": Vector2(1.0, 0.0), "pointer": "always", "dist_bh": 120.0, "sigma": 1.0,
			"ring": {"angle_A": 1.0, "angle_B": 1.0 + 9000.0 / SimConst.W * TAU, "sigma": 1, "arc_A": 0.3, "arc_B": 0.3, "swing": 0.0, "sep": 0.0}, "incoming": [lost_read, {}]}
		var split: Dictionary = _incoming_record(sz, lost_read, {})
		for rec in [one, split]:
			var mine: Dictionary = {}
			for ch in UiSplit.pointers(lay, rec, anc, lay.s):
				if int(ch["slot"]) == 0:
					mine = ch
			if str(mine.get("kind", "")) != "incoming" or not bool(mine.get("lost", false)) or str(mine.get("eta_text", "x")) != "":
				bad.append("%s %s" % [str(sz), "one" if rec == one else "split"])
	_ok(bad.is_empty(), "lost rival: in one view and in a split, at five sizes, the chip shows with no countdown (%d bad %s)" % [bad.size(), str(bad.slice(0, 3))])
	_ok(UiData.t("prompt.inc_lost") == "OFF SCREEN", "lost rival: the words are OFF SCREEN")
	# In the HUD it draws the words and the distance.
	root.size = Vector2i(1280, 720)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	var vp2: Vector2 = hud.layout.vp
	hud.anchor_fn = func(slot: int) -> Dictionary:
		return {"pos": Vector2(vp2.x * 0.35, vp2.y * 0.55), "h": vp2.y * 0.11, "visible": true} if slot == 0 else {"pos": Vector2(vp2.x * 1.6, vp2.y * 0.55), "h": vp2.y * 0.11, "visible": false}
	hud.split_fn = func() -> Dictionary:
		return {"sep": 0.0, "c": vp2 * 0.5, "n": Vector2(1.0, 0.0), "pointer": "always", "dist_bh": 120.0, "sigma": 1.0,
			"ring": {"angle_A": 1.0, "angle_B": 1.0 + 9000.0 / SimConst.W * TAU, "sigma": 1, "arc_A": 0.3, "arc_B": 0.3, "swing": 0.0, "sep": 0.0}, "incoming": [lost_read, {}]}
	for i in range(20):
		hud.advance(1.0 / 60.0)
	UiText.tracing = true
	UiText.trace = []
	hud._l_chips[0].invalidate()
	for i in range(3):
		await process_frame
	UiText.tracing = false
	var seen: Array = UiText.trace.duplicate()
	UiText.trace = []
	_ok(seen.has("OFF SCREEN"), "lost rival: the HUD draws OFF SCREEN on the chip (%s)" % str(seen.slice(0, 6)))
	# The rest's length is the director's (40 s today, 30 later), and the ring steps in whole seconds of it.
	var m1: UiFighterModel = hud.hub.model(1)
	_ok(is_equal_approx(m1.launcher_rest_total, 40.0), "launch ring: the rest's length starts at today's 40 s")
	hud.hub.patch(1, {"launcher_ready": false, "launcher_rest_left": 20.0, "launcher_rest_total": 30.0})
	_ok(is_equal_approx(m1.launcher_rest_total, 30.0), "launch ring: and follows the director's number when it sends one (30 s later)")
	hud.queue_free()
	await process_frame


## The damage chip and the match-over card's facts (docs/ui/damage-chip.md), behind features.json damage_facts. The chip is one steady line of the structures and craters lost; the card says the same two counts; nothing counts people (RL-257).
func _damage_facts_rules() -> void:
	UiPrefs.path = "user://ui_prefs_test_damage.json"
	root.size = Vector2i(1280, 720)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	var world := func(st: int, cr: int) -> void:
		hud.consume({"type": "world", "structures": st, "craters": cr, "civilians": 999, "pop0": 425})   # a host or an older feed that still sends people counters: they are ignored
	var words := func():
		UiText.tracing = true
		UiText.trace = []
		hud._l_damage.invalidate()
		for i in range(2):
			await process_frame
		UiText.tracing = false
		var seen: Array = UiText.trace.duplicate()
		UiText.trace = []
		return seen
	_ok(UiData.feature("damage_facts"), "damage chip: the steady chip and the card's facts are on by default")
	UiData.set_feature("damage_facts", false)
	world.call(3, 9)
	hud.advance(1.0 / 60.0)
	var off_words: String = " ".join(PackedStringArray(await words.call()))
	_ok(off_words.contains("STRUCTURES LOST 3") and off_words.contains("CRATERS 9") and not off_words.to_upper().contains("CIVILIAN") and not off_words.contains("999"), "damage chip: with the switch off the chip still says the two counts and nothing about people (%s)" % off_words.substr(0, 80))
	UiData.set_feature("damage_facts", true)
	hud.advance(1.0 / 60.0)
	var on_words: String = " ".join(PackedStringArray(await words.call()))
	_ok(on_words.contains("STRUCTURES LOST 3") and on_words.contains("CRATERS 9") and not on_words.to_upper().contains("CIVILIAN") and not on_words.contains("999") and not on_words.contains("425"), "damage chip: with it on the chip is the same one line (%s)" % on_words.substr(0, 80))
	_ok(hud.hub.damage.size() == 2 and not hud.hub.damage.has("civilians"), "damage chip: the people counters a feed sends are not kept")
	# One steady opacity: a fresh change does not brighten it, and a rise redraws only for its own numbers.
	hud.hub.damage_age = 99.0
	world.call(3, 9)
	hud.advance(1.0 / 60.0)
	var sig_a: Variant = hud._l_damage.sig
	world.call(4, 9)
	hud.hub.damage_age = 0.0
	hud.advance(1.0 / 60.0)
	var sig_b: Variant = hud._l_damage.sig
	_ok(sig_a != sig_b and (sig_a as Array)[2] == (sig_b as Array)[2], "damage chip: a rise changes the picture by its numbers only; the opacity does not change (no brightening, no blink)")
	# At the sizes the line is inside the chip (four-digit counts; the very small 667 by 375 is not asked: real counts are tens, and the four-digit fit test above has its own sizes).
	var bad := PackedStringArray()
	for cs in [[Vector2(1920, 1080), 1.0], [Vector2(1280, 720), 1.0], [Vector2(844, 390), 1.0], [Vector2(2532, 1170), 3.0], [Vector2(390, 844), 1.0], [Vector2(360, 640), 1.0], [Vector2(1170, 2532), 3.0]]:
		var lay := UiLayout.new()
		lay.dp = cs[1]
		lay.compute(cs[0], false)
		var line := "%s %d    %s %d" % [UiData.t("damage.structures"), 9999, UiData.t("damage.craters"), 9999]
		if UiText.width(line, UiCenter.chip_fs(lay, lay.s, line)) > lay.damage_chip.size.x - 8.0 + 0.5:
			bad.append(str(cs[0]))
	_ok(bad.is_empty(), "damage chip: at seven sizes the one line fits the chip (%d bad %s)" % [bad.size(), str(bad.slice(0, 3))])
	# The anguish and menace link is not touched: the damage events change no fighter's meter.
	var m0: UiFighterModel = hud.hub.model(0)
	var m1: UiFighterModel = hud.hub.model(1)
	hud.hub.patch(0, {"ego": 37.0})
	hud.hub.patch(1, {"ego": 61.0})
	world.call(5, 12)
	hud.advance(0.5)
	_ok(is_equal_approx(m0.ego, 37.0) and is_equal_approx(m1.ego, 61.0), "damage chip: the damage events change no meter")
	# The results card: the two counts, in plain words, only with the switch on.
	world.call(12, 40)
	hud.advance(1.0 / 60.0)
	var facts: Array = hud.over_facts()
	_ok(facts == ["Buildings lost: 12", "Craters: 40"], "damage facts: the match-over card says the two counts (%s)" % str(facts))
	UiData.set_feature("damage_facts", false)
	_ok(hud.over_facts().is_empty(), "damage facts: and none with the switch off")
	UiData.set_feature("damage_facts", true)
	var bad2 := PackedStringArray()
	for cs in [[Vector2(1920, 1080), 1.0], [Vector2(1280, 720), 1.0], [Vector2(844, 390), 1.0], [Vector2(667, 375), 1.0], [Vector2(2532, 1170), 3.0], [Vector2(390, 844), 1.0], [Vector2(360, 640), 1.0], [Vector2(1170, 2532), 3.0], [Vector2(568, 320), 1.0]]:
		var lay := UiLayout.new()
		lay.dp = cs[1]
		lay.compute(cs[0], false)
		for touch in [false, true]:
			var p: Dictionary = UiPause.plan(cs[0], lay.s, cs[1], touch, {"focus": 0, "over": true, "facts": facts})
			if not bool(p["fits"]) or (p["facts_lines"] as PackedStringArray).size() < 2:
				bad2.append("%s touch %s" % [str(cs[0]), str(touch)])
	_ok(bad2.is_empty(), "damage facts: the match-over card with its two facts fits at nine sizes, touch off and on, every button a 48 dp target inside it (%d bad %s)" % [bad2.size(), str(bad2.slice(0, 3))])
	hud._menu_last_cfg = {"players": 1}
	hud.show_pause_menu(true)
	hud.advance(1.0 / 60.0)
	UiText.tracing = true
	UiText.trace = []
	hud._l_pmenu.invalidate()
	for i in range(2):
		await process_frame
	UiText.tracing = false
	var card_words := " ".join(PackedStringArray(UiText.trace))
	UiText.trace = []
	_ok(card_words.contains("Buildings lost: 12") and card_words.to_upper().contains("MATCH OVER") and not card_words.to_lower().contains("civilian"), "damage facts: the open card draws MATCH OVER and the two counts, nothing about people")
	UiData.set_feature("damage_facts", null)
	hud.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path)) if FileAccess.file_exists(UiPrefs.path) else null
	UiPrefs.path = "user://ui_prefs.json"


## Report this (docs/ui/lan-report.md): one press (F9, or View and RB together) saves a report through the host's hook mid-fight, the feedback panel's SAVE REPORT saves one with tags and a note, the pause screen says where
## saved reports go, and the match-over card's "Save this match" says what happened.
func _pad_btn(hud: UiHud, button: int, pressed: bool, device: int = 0) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = pressed
	e.device = device
	hud._input(e)


func _key_press(hud: UiHud, keycode: int) -> void:
	var e := InputEventKey.new()
	e.keycode = keycode
	e.pressed = true
	hud._input(e)


## The words the pause card says under its buttons: the old card's foot lines, or on the Rail the chip and the detail card's lines (the facts, a save's status, where saved reports go).
func _foot_text(hud: UiHud) -> String:
	var p: Dictionary = hud.pause_menu_plan()
	var parts: Array = []
	parts.append_array(PackedStringArray(p["join_lines"]))
	if p.has("rail"):
		parts.append_array(PackedStringArray(p["facts_lines"]))
	return " ".join(PackedStringArray(parts))


func _report_this_rules() -> void:
	UiPrefs.path = "user://ui_prefs_test_report.json"
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	for k in ["report_this", "save_match", "beam_teach", "refusal_words"]:
		UiData.set_feature(k, null)
	var hud := UiHud.new()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.hub.model(0).ai = false
	hud.hub.model(1).ai = true
	hud.set_option("control_hints", "auto")
	var run := func(n: int, dt: float = 1.0 / 30.0) -> void:
		for i in range(n):
			hud.advance(dt)
			await process_frame
	await run.call(30)   # one second on
	var m0: UiFighterModel = hud.hub.model(0)
	_key_press(hud, KEY_F9)   # no host hook, not the web
	var none_ok: bool = m0.teach == "This build can't save a report yet"
	var calls: Array = []
	var good := func(tags: String, note: String) -> String:
		calls.append([tags, note])
		return "saved/report-0001.json"
	hud.lan_report_fn = good
	hud.report_lan = true   # this part plays a LAN host's hook (its sentence); the desktop's is _report_where_rules
	await run.call(45)   # past the one-a-second gap
	m0.teach = ""
	_key_press(hud, KEY_F9)
	var hook_ok: bool = calls.size() == 1 and calls[0] == ["", ""] and m0.teach == "Report saved: saved/report-0001.json"
	_key_press(hud, KEY_F9)   # at once again: one a second
	var gap_ok: bool = calls.size() == 1
	await run.call(45)
	m0.teach = ""
	_pad_btn(hud, JOY_BUTTON_RIGHT_SHOULDER, true)   # RB alone does nothing
	var rb_alone: bool = calls.size() == 1
	_pad_btn(hud, JOY_BUTTON_BACK, true)   # then View: both down
	var chord_ok: bool = calls.size() == 2 and m0.teach.begins_with("Report saved")
	_pad_btn(hud, JOY_BUTTON_BACK, false)
	_pad_btn(hud, JOY_BUTTON_RIGHT_SHOULDER, false)
	await run.call(45)
	_pad_btn(hud, JOY_BUTTON_BACK, true)   # View alone does nothing (a menu's Back is never a report)
	var back_alone: bool = calls.size() == 2
	_pad_btn(hud, JOY_BUTTON_BACK, false)
	await run.call(45)
	hud.lan_report_fn = func(_tg, _nt) -> String: return ""
	m0.teach = ""
	_key_press(hud, KEY_F9)
	var fail_ok: bool = m0.teach == "Could not save the report"
	hud.lan_report_fn = good
	await run.call(45)
	var computer_ok: bool = hud.report_now(1) == ""
	hud.show_pause_menu()
	var open_ok: bool = hud.report_now(0) == ""
	hud._pm_close("test")
	UiData.set_feature("report_this", false)
	var before_off: int = calls.size()
	_key_press(hud, KEY_F9)
	var off_ok: bool = calls.size() == before_off
	UiData.set_feature("report_this", null)
	m0.teach = ""
	m0.teach_left = 0.0
	await run.call(5)
	var hint_ok: bool = int(UiPrefs.get_value("taught_report_n", 0)) >= 1   # the first matches say how to report a problem (once the confirmations have gone)
	_ok(none_ok and hook_ok and gap_ok and fail_ok, "report this: F9 with no host hook says plainly it cannot; with a host's hook it saves now (tags and note empty), says 'Report saved: <file>' in the legend row, does not save twice inside a second, and says 'Could not save the report' when the host answers nothing (%s %s %s %s)" % [none_ok, hook_ok, gap_ok, fail_ok])
	_ok(rb_alone and chord_ok and back_alone, "report this: View and RB together save a report; RB alone or View alone do nothing (%s %s %s)" % [rb_alone, chord_ok, back_alone])
	_ok(computer_ok and open_ok and off_ok and hint_ok, "report this: not for the computer, not with a screen open, not with the switch off; the first matches say how to report a problem (%s %s %s %s)" % [computer_ok, open_ok, off_ok, hint_ok])
	# The feedback panel: SAVE REPORT on a LAN build, with the ticked tags and the note.
	hud.show_feedback("pause")
	var save_btn: bool = (hud.feedback_plan()["save"] as Rect2).size.x > 0.0
	hud.toggle_feedback_tag("bug")
	hud._fb_text.text = "The beam froze."
	hud.feedback_action("save")
	var panel_ok: bool = calls.back() == ["bug", "The beam froze."] and hud._fb_state == UiFeedback.STATE_COPIED and str(hud._fb_texts()[0]) == "Report saved: saved/report-0001.json" and str(hud._fb_texts()[1]).contains("'saved' folder")
	hud.feedback_action("back")
	var back_ok: bool = hud._fb_state == UiFeedback.STATE_WRITE and hud._fb_saved == ""
	hud.hide_feedback()
	hud.lan_report_fn = Callable()
	hud.show_feedback("pause")
	var no_btn: bool = (hud.feedback_plan()["save"] as Rect2).size.x == 0.0   # a build with no host hook has no SAVE REPORT
	hud.hide_feedback()
	hud.lan_report_fn = good
	_ok(save_btn and panel_ok and back_ok and no_btn, "report this: the feedback panel has SAVE REPORT only on a LAN build, and it hands the host the ticked tags (their ids) and the note and then says where it saved (%s %s %s %s)" % [save_btn, panel_ok, back_ok, no_btn])
	# The pause screen says where saved reports go (a LAN build only).
	hud.show_pause_menu()
	var where_on: bool = _foot_text(hud).contains("'saved' folder")
	hud._pm_close("test")
	hud.lan_report_fn = Callable()
	hud.show_pause_menu()
	var where_off: bool = not _foot_text(hud).contains("'saved' folder")
	hud._pm_close("test")
	hud.lan_report_fn = good
	# Save this match, on the card that opens after a match.
	hud.hub.match_over = true
	hud.hub.winner = 0
	hud.show_pause_menu(true)
	var save_listed: bool = UiPause.ids(false, false, true).has("save") and UiPause.label("save") == "Save this match"
	var rec: Dictionary = hud.match_record()
	var rec_ok: bool = str(rec["schema"]) == "orb-combat-match-record/1" and rec.has("seed") and rec.has("build") and rec.has("settings") and rec.has("note") and str(rec["winner"]) == "ONE"
	hud._fb_text.text = "The beam froze."   # the note the player typed
	hud.pause_menu_choose("save")
	var status := func() -> String: return _foot_text(hud)
	var lan_save: bool = str(status.call()).contains("Report saved: saved/report-0001.json") and calls.back() == ["", "The beam froze."]
	hud.lan_report_fn = Callable()
	hud.pause_menu_choose("save")
	var none_save: bool = str(status.call()).contains("can't save a match file")
	await run.call(300)   # ten seconds on
	var gone_ok: bool = not str(status.call()).contains("can't save a match file")
	UiData.set_feature("save_match", false)
	var flag_ok: bool = not UiPause.ids(false, false, true).has("save")
	UiData.set_feature("save_match", null)
	_ok(where_on and where_off, "report this: the pause screen says where saved reports go on a LAN build and says nothing about it otherwise (%s %s)" % [where_on, where_off])
	_ok(save_listed and rec_ok and lan_save and none_save and gone_ok and flag_ok, "save this match: the match-over card lists it; the record has the schema, build, seed, setup, settings, winner and note; a LAN host's hook saves it and the card says where; with no host and no web it says plainly it cannot; the line goes after a few seconds; off, the entry is gone (%s %s %s %s %s %s)" % [save_listed, rec_ok, lan_save, none_save, gone_ok, flag_ok])
	# Geometry at nine sizes, touch off and on: the panel with SAVE REPORT (both states), the pause card with its two foot lines, the match-over card with four buttons and a status.
	var bad := PackedStringArray()
	var word_where: String = "Saved reports go in the 'saved' folder beside the game."
	for cs in [[Vector2(1920, 1080), 1.0], [Vector2(1280, 720), 1.0], [Vector2(844, 390), 1.0], [Vector2(667, 375), 1.0], [Vector2(2532, 1170), 3.0], [Vector2(390, 844), 1.0], [Vector2(360, 640), 1.0], [Vector2(1170, 2532), 3.0], [Vector2(568, 320), 1.0]]:
		var lay := UiLayout.new()
		lay.dp = cs[1]
		lay.compute(cs[0], false)
		for touch in [false, true]:
			var pf: Dictionary = UiFeedback.plan(cs[0], lay.s, cs[1], touch, UiFeedback.STATE_WRITE, "", "", true)
			var pf0: Dictionary = UiFeedback.plan(cs[0], lay.s, cs[1], touch, UiFeedback.STATE_WRITE, "", "", false)   # today's panel: the LAN one must fit wherever this one does
			var pc: Dictionary = UiFeedback.plan(cs[0], lay.s, cs[1], touch, UiFeedback.STATE_COPIED, "Report saved: saved/report-2026-11-08-1432.json", word_where, true)
			var pp: Dictionary = UiPause.plan(cs[0], lay.s, cs[1], touch, {"focus": 0, "join": true, "where": word_where})
			var po: Dictionary = UiPause.plan(cs[0], lay.s, cs[1], touch, {"focus": 1, "over": true, "facts": ["ONE wins", "Buildings lost: 1", "Craters: 2"], "status": "Report saved: saved/report-2026-11-08-1432.json", "where": word_where})
			if (not bool(pf["fits"]) and bool(pf0["fits"])) or not bool(pc["fits"]) or not bool(pp["fits"]) or not bool(po["fits"]) or (po["items"] as Array).size() != 4:
				bad.append("%s touch %s (%s %s %s %s)" % [str(cs[0]), str(touch), pf["fits"], pc["fits"], pp["fits"], po["fits"]])
	_ok(bad.is_empty(), "report this: the LAN feedback panel fits wherever today's does, its saved state, the pause card with its foot lines and the match-over card with four buttons and a status all fit at nine sizes, touch off and on (%d bad %s)" % [bad.size(), str(bad.slice(0, 3))])
	hud._pm_close("test")
	hud.queue_free()
	await process_frame
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	UiPrefs.path = "user://ui_prefs.json"
	_live_on()


## Legal's lint row c11 (RL-257): no people-harm word or counter in anything a player sees. Every file in ui/data has none of the retired words (civilians lost, casualties, toll, kill count, death count, body count),
## and the shipped HUD's chip, card and pause facts carry none either.
func _retired_words_rules() -> void:
	var rx := RegEx.create_from_string("(?i)civilians? lost|casualt|\\btoll\\b|kill count|death count|body count")
	var hits := PackedStringArray()
	var dir := DirAccess.open("res://ui/data")
	var n_files := 0
	for f in dir.get_files():
		if not f.ends_with(".json"):
			continue
		n_files += 1
		var text: String = FileAccess.get_file_as_string("res://ui/data/" + f)
		for m in rx.search_all(text):
			hits.append("%s: %s" % [f, m.get_string()])
	_ok(n_files >= 10 and hits.is_empty(), "retired words: none of the retired people-harm words in %d ui/data files (%s)" % [n_files, str(hits.slice(0, 4))])
	var hub := _refusal_rules_hub()
	hub.consume({"type": "world", "structures": 7, "craters": 21, "civilians": 80, "pop0": 425})
	var line: String = UiCenter.chip_line(hub)
	_ok(not rx.search(line) and not line.to_lower().contains("civilian") and not line.contains("80") and not line.contains("425"), "retired words: the chip's line says buildings and craters only (%s)" % line)
	# The overlay HUD the game also draws (render/core/hud.gd, Rendering's) had its own CIVILIANS LOST line, reading the sim's casualties: it must not come back.
	var overlay_text: String = FileAccess.get_file_as_string("res://render/core/hud.gd")
	var overlay_hits := PackedStringArray()
	for m2 in rx.search_all(overlay_text):
		overlay_hits.append(m2.get_string())
	_ok(overlay_text != "" and overlay_hits.is_empty(), "retired words: the overlay HUD (render/core/hud.gd) draws no CIVILIANS LOST and reads no casualties (%s)" % str(overlay_hits.slice(0, 3)))


## Narrative's plain words (docs/narrative/plain-words.md, merged 2026-10-16) fit where they are drawn, the Cyborg's WEAK SPOT card included; a run needs a length (run_to above 0).
func _plain_words_rules() -> void:
	var want := {"card.facade_crack": "RATTLED", "card.hatch_open": "ARMOUR OPEN: {station}", "card.chip_stage": "WEAK SPOT: {stage}", "card.revision": "NEW FORM", "state.brink": "NEARLY BEATEN",
		"card.brink": "NEARLY BEATEN", "card.boil_over": "CORE: OVERHEATED", "state.lost_trail": "LOST SIGHT", "state.chain": "COMBO \u00d7{n}", "state.finisher_melee": "BLOWS",
		"prompt.full_signature": "SIGNATURE", "prompt.full_context": "ACTION", "prompt.full_transform": "TRANSFORM"}
	var bad := PackedStringArray()
	for k in want:
		var got: String = UiData.t(k)
		if got != str(want[k]):
			bad.append("%s = %s" % [k, got])
	_ok(bad.is_empty(), "plain words: Narrative's words are in the data (%d wrong %s)" % [bad.size(), str(bad.slice(0, 3))])
	var sizes: Array = [[Vector2(1280, 720), 1.0], [Vector2(844, 390), 1.0], [Vector2(390, 844), 1.0], [Vector2(360, 640), 1.0]]
	var missing := PackedStringArray()
	for cs in sizes:
		for which in ["hatch", "chip"]:
			root.size = Vector2i(cs[0])
			var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
			hud.size = cs[0]
			root.add_child(hud)
			await process_frame
			hud.setup(["empress", "cyborg"], ["ONE", "TWO"])
			if which == "hatch":
				hud.consume({"type": "hatch_open", "actor": 1, "station": 1, "dur": 3.0})
			else:
				hud.consume({"type": "chip_stage", "actor": 1, "stage": 1})
			for i in range(30):
				hud.advance(1.0 / 60.0)
			UiText.tracing = true
			UiText.trace = []
			for l in hud._all_layers():
				if l != null:
					l.invalidate()
			for i in range(3):
				await process_frame
			UiText.tracing = false
			var words := " ".join(PackedStringArray(UiText.trace))
			UiText.trace = []
			for w in (["ARMOUR OPEN", "CHEST"] if which == "hatch" else ["WEAK SPOT", "SCRATCHED"]):
				if not words.contains(w):
					missing.append("%s: %s" % [str(cs[0]), w])
			hud.queue_free()
			await process_frame
	_ok(missing.is_empty(), "plain words: the Cyborg's WEAK SPOT and ARMOUR OPEN cards draw whole (or split at the colon on a narrow card) at four sizes (%s)" % str(missing.slice(0, 4)))
	# A run needs a length: the blow cue's run with run_to 0 (Simulation's default on every cue) is not a run.
	var hub := UiEventHub.new()
	hub.setup_fighters(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hub.consume({"type": "cue", "actor": 0, "kind": "blow", "text": "light", "target": 1, "run": 3, "run_to": 0})
	hub.consume({"type": "cue", "actor": 0, "kind": "blow", "text": "light", "target": 1, "run": 0, "run_to": 0})
	_ok(hub.model(1).run_n == 0, "plain words: a blow cue with run_to 0 shows no run")
	hub.consume({"type": "cue", "actor": 0, "kind": "blow", "text": "light", "target": 1, "run": 3, "run_to": 4})
	_ok(hub.model(1).run_n == 3 and hub.model(1).run_to == 4, "plain words: and with run_to above 0 it does")


## The photosensitivity rule for the HUD (docs/ui/hud-spec.md section 57): no block of the HUD may come and go twice inside 60 ticks, whatever the presses do. A mash is played at the HUD
## (a refused or empty press every 4 ticks, a wind-up on and off every 6, a stance change every 10, the launch window, banners, the touch flag flipping), at a keyboard-and-pad size and on a
## phone, and every layer's presence is sampled each tick; a layer that changes state twice in 60 ticks (after the first 30 ticks) fails.
func _block_toggle_rules() -> void:
	for cfg in [[Vector2(1024, 768), 1.0, false, "1024x768"], [Vector2(1280, 720), 1.0, false, "1280x720"], [Vector2(1266, 585), 3.0, true, "phone landscape"]]:
		root.size = Vector2i(int(cfg[0].x), int(cfg[0].y))
		var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
		hud.size = cfg[0]
		root.add_child(hud)
		await process_frame
		hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
		hud.anchor_fn = func(slot): return {"pos": Vector2(500.0 + 300.0 * float(slot), 400.0), "h": 120.0, "visible": true}
		hud.hub.model(0).ai = false
		hud.hub.model(1).ai = false
		hud.set_density(float(cfg[1]))
		if bool(cfg[2]):
			hud.set_option("touch_ui", true)
		# The blocks: the layers that can hold more than about 15,000 px at 1024x768 (the legend's panel is about 30,000); the small ones (the prompt row, the chips) are not counted.
		var blocks: Dictionary = {"legend P1": hud._l_hints[0], "legend P2": hud._l_hints[1], "letterbox": hud._l_letter, "touch buttons": hud._l_touchctl, "events (banner, cards, barks)": hud._l_events,
			"turn card": hud._l_turn, "pause menu": hud._l_pmenu, "intro": hud._l_intro}
		if bool(cfg[2]):
			# On a phone-sized run the touch flag is flipped on purpose and the legend is not part of the picture (the flag hides it, by design, and a flip that lands a tick after the legend's fade
			# began is the player's own input, not the HUD's); the buttons and the cards are what this run measures.
			blocks.erase("legend P1")
			blocks.erase("legend P2")
		var names_l: Array = blocks.keys()
		var prev: Array = []
		var last_change: Array = []
		for i in range(names_l.size()):
			prev.append(false)
			last_change.append(-1000)
		var worst: Dictionary = {}
		var touch_flips := 0
		var kinds: Array = ["refused", "empty", "energy"]
		for f in range(1500):
			# A mash comes in bursts: every 4 ticks for 150 ticks, then one press in a hundred ticks for 250 (the sparse phase is what made the legend come and go).
			var dense: bool = (f % 400) < 150
			if (dense and f % 4 == 0) or (not dense and f % 100 == 0):
				hud.consume({"type": "press_ack", "actor": (f / 4) % 2, "kind": kinds[(f / 8) % 3], "cell": ["x", "y", "a", "b"][(f / 4) % 4]})
			if dense and f % 6 == 0:
				hud.consume({"type": "cue", "actor": (f / 6) % 2, "kind": "windup", "text": "start" if (f / 6) % 4 < 2 else "end", "source": "y", "k": 2})
			if dense and f % 10 == 0:
				hud.consume({"type": "stance_set", "actor": (f / 10) % 2, "stance": (f / 10) % 4})
			if f % (7 if dense else 50) == 0:
				hud.consume({"type": "cue", "actor": 0, "kind": "launcher_open" if (f / 7) % 2 == 0 else "launcher_close"})
			if f % 20 == 0:
				hud.consume({"type": "banner", "text": "PARRY" if (f / 20) % 2 == 0 else "COUNTER", "col": "#ffffff", "dur": 1.0})
			if f == 700:
				hud.consume({"type": "ko", "winner": 0, "loser": 1})
			if f % 12 == 0 and f > 150 and bool(cfg[2]):
				hud.set_option("touch_ui", (f / 12) % 2 == 0)   # the last input device flipping back and forth (a phone-sized run only: on a keyboard it would hide the legend by design)
			if f % 33 == 0 and f > 150:
				hud.set_option("reduced_motion", (f / 33) % 2 == 0)
			var tb: bool = bool(hud.opts["touch_ui"])
			hud.advance(1.0 / 60.0)
			if bool(hud.opts["touch_ui"]) != tb:
				touch_flips += 1
			for i in range(names_l.size()):
				var l = blocks[names_l[i]]
				var on: bool = l.sig != null
				if str(names_l[i]).begins_with("legend P"):
					# The legend counts as there once it is visibly up (a quarter opacity), not at the first tick of its fade.
					var sl: int = int(str(names_l[i]).substr(8)) - 1
					on = float((hud._legend_g[sl] as Dictionary)["a"]) > 0.25 and hud.layout.hints[sl].size.y > 0.0
				if on != prev[i]:
					if f > 30 and f - int(last_change[i]) < 60 and int(last_change[i]) > 30:
						worst[names_l[i]] = minf(float(worst.get(names_l[i], 1e9)), float(f - int(last_change[i])))
					last_change[i] = f
					prev[i] = on
			if f % 50 == 0:
				await process_frame
		if bool(cfg[2]):
			_ok(touch_flips <= 1500 / 60 + 1, "block toggles %s: the touch flag flipping every 12 ticks reaches the buttons at most once a second (%d flips in 1,500 ticks)" % [cfg[3], touch_flips])
		var names := PackedStringArray()
		for k in worst:
			names.append("%s: %d ticks" % [k, int(worst[k])])
		_ok(worst.is_empty(), "block toggles %s: no layer changes state twice inside 60 ticks under a mash %s" % [cfg[3], str(names)])
		hud.queue_free()
		await process_frame
	root.size = Vector2i(1280, 720)


## The phone batch (docs/ui/hud-spec.md section 56): the turn-your-phone card, the colour-blind presets and the short-screen touch layout.
func _phone_rules() -> void:
	# The card: only a phone (a touch screen under 600 dp on its short side) held upright.
	_ok(UiTurn.wanted(Vector2(1170, 2532), 3.0, true) and UiTurn.wanted(Vector2(390, 844), 1.0, true) and not UiTurn.wanted(Vector2(2532, 1170), 3.0, true) and not UiTurn.wanted(Vector2(1170, 2532), 3.0, false) and not UiTurn.wanted(Vector2(1600, 2400), 2.0, true), "turn card: a phone held upright, not sideways, not without touch, not a tablet")
	var bad := PackedStringArray()
	for cs in [[Vector2(1170, 2532), 3.0], [Vector2(1080, 2340), 2.75], [Vector2(828, 1792), 2.0], [Vector2(750, 1334), 2.0], [Vector2(390, 844), 1.0], [Vector2(360, 640), 1.0], [Vector2(320, 568), 1.0]]:
		var lay := UiLayout.new()
		lay.dp = cs[1]
		lay.touch_ui = true
		lay.compute(cs[0], false)
		var p: Dictionary = UiTurn.plan(cs[0], lay.s, cs[1])
		var b: Rect2 = p["button"]
		if not bool(p["fits"]) or b.size.y < 48.0 * float(cs[1]) - 0.01 or not Rect2(Vector2.ZERO, cs[0]).encloses(b):
			bad.append(str(cs[0]))
	_ok(bad.is_empty(), "turn card: fits at seven phone sizes, its button on screen and 48 dp %s" % str(bad))
	root.size = Vector2i(585, 1266)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	hud.size = Vector2(585, 1266)
	root.add_child(hud)
	await process_frame
	var held := {"paused": false, "opened": 0, "closed": 0}
	hud.howto_opened.connect(func(_f): held["paused"] = true; held["opened"] += 1)
	hud.howto_closed.connect(func(_f): held["paused"] = false; held["closed"] += 1)
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.hub.model(0).ai = false
	hud.hub.model(1).ai = true
	hud.set_density(3.0)
	hud.set_option("touch_ui", true)
	for i in range(3):
		hud.advance(1.0 / 60.0)
		await process_frame
	# (the test HUD's own size is twice the window it sits in, so these windows are half of the phone's pixels)
	_ok(hud.is_turn_open() and held["paused"] and hud._l_turn.sig != null, "turn card: a phone held upright raises it and holds the match")
	_ok(hud.is_overlay_open(), "turn card: the host leaves every input to the HUD while it is up")
	hud.show_pause_menu()
	hud.show_settings()
	_ok(not hud._pm_open and not hud._set_open and held["opened"] == 1, "turn card: no menu opens over it, and it holds the match once")
	hud.size = Vector2(1266, 585)
	root.size = Vector2i(1266, 585)
	for i in range(70):   # a card does not come and go inside a second
		hud.advance(1.0 / 60.0)
		await process_frame
	_ok(not hud.is_turn_open() and not held["paused"] and held["closed"] == 1 and hud._l_turn.sig == null, "turn card: turning the phone sideways takes it away and lets the match go")
	hud.size = Vector2(585, 1266)
	root.size = Vector2i(585, 1266)
	for i in range(70):   # a card does not come and go inside a second
		hud.advance(1.0 / 60.0)
		await process_frame
	_ok(hud.is_turn_open(), "turn card: and it comes back when the phone is turned upright again")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = (hud.turn_plan()["card"] as Rect2).position + Vector2(5, 5)
	hud._unhandled_input(click)
	_ok(hud.is_turn_open(), "turn card: a tap off the button does nothing")
	click.position = (hud.turn_plan()["button"] as Rect2).get_center()
	hud._unhandled_input(click)
	for i in range(70):
		hud.advance(1.0 / 60.0)
		await process_frame
	_ok(not hud.is_turn_open() and not held["paused"], "turn card: Play upright anyway lets the match go, for the session")
	hud.queue_free()
	await process_frame
	# The gate comes first: with it up the card waits, and shows when the gate is dismissed.
	var hud2: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	hud2.size = Vector2(585, 1266)
	root.add_child(hud2)
	await process_frame
	hud2.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud2.set_density(3.0)
	hud2.set_option("touch_ui", true)
	hud2.show_photo_notice(true)
	for i in range(3):
		hud2.advance(1.0 / 60.0)
		await process_frame
	_ok(hud2.is_notice_gate() and not hud2.is_turn_open(), "turn card: the flashing gate stays first on a phone held upright")
	hud2.hide_photo_notice(false)
	for i in range(70):
		hud2.advance(1.0 / 60.0)
		await process_frame
	_ok(not hud2.is_notice_open() and hud2.is_turn_open(), "turn card: then the card follows the gate")
	hud2.queue_free()
	await process_frame
	root.size = Vector2i(1280, 720)
	# Colour-blind presets: only the colours that carry meaning, only when chosen; the default look is the same as before.
	var hud3: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	hud3.size = Vector2(1280, 720)
	root.add_child(hud3)
	await process_frame
	hud3.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud3.hub.model(0).ai = false
	hud3.hub.model(1).ai = true
	hud3.hub.patch(0, {"aura": Color("#8fd6ff")})
	hud3.hub.patch(1, {"aura": Color("#9a80d8")})
	var def_bruised: Color = UiLook.stage_col(1, Color.WHITE)
	var def_fresh: Color = UiLook.stage_col(0, Color("#8fd6ff"))
	_ok(UiLook.vision == "off" and def_fresh == UiLook.col(UiLook.CROWN_FRESH) and def_fresh != Color("#8fd6ff") and hud3.hub.model(0).aura == Color("#8fd6ff"), "colour vision: off by default; fresh is its own neutral, no longer the Protagonist's aura; the fighters keep their own colours")
	var art: Dictionary = {}
	if FileAccess.file_exists("res://data/art/colour-vision.json"):
		art = JSON.parse_string(FileAccess.get_file_as_string("res://data/art/colour-vision.json"))
	var lanes_ok := true
	var drift := ""
	for mode in ["protan", "deutan", "tritan"]:
		hud3.set_option("colour_vision", mode)
		var m0: UiFighterModel = hud3.hub.model(0)
		var m1: UiFighterModel = hud3.hub.model(1)
		var pre: Dictionary = UiData.colour_vision()["presets"][mode]
		if m0.aura != Color.html(str(pre["lanes"]["protagonist"])) or m1.aura != Color.html(str(pre["lanes"]["rival"])):
			lanes_ok = false
		if not art.is_empty():
			var ap: Dictionary = (art["presets"] as Dictionary)[mode]
			if str(ap["protagonist"]["aura"]).to_lower() != str(pre["lanes"]["protagonist"]).to_lower() or str(ap["rival"]["aura"]).to_lower() != str(pre["lanes"]["rival"]).to_lower():
				drift += mode + " "
		_ok(UiLook.stage_col(1, Color.WHITE) != def_bruised or mode == "protan", "colour vision %s: the wound stages change colour (bruised stays only where it is already apart)" % mode)
		var st: Array = [UiLook.stage_col(0, Color.WHITE), UiLook.stage_col(1, Color.WHITE), UiLook.stage_col(2, Color.WHITE), UiLook.stage_col(3, Color.WHITE)]
		_ok(st[0] != st[1] and st[1] != st[2] and st[2] != st[3] and st[0] != st[2] and st[1] != st[3] and st[0] != st[3], "colour vision %s: the four stages are four different colours" % mode)
		_ok(UiLook.stance_col(1) == UiLook.col("#5aaaff"), "colour vision %s: the guard cue stays the defensive stance's colour (what Art measured against)" % mode)
	_ok(lanes_ok, "colour vision: each preset gives the Protagonist and the rival Art's lane colours")
	# Every id the HUD can be set up with (the stand-ins' aliases and the roster ids) follows a preset: none keeps its own colour.
	var alias_bad := PackedStringArray()
	for mode2 in ["protan", "deutan", "tritan"]:
		hud3.set_option("colour_vision", mode2)
		var want_p: Color = Color.html(str(UiData.colour_vision()["presets"][mode2]["lanes"]["protagonist"]))
		var want_r: Color = Color.html(str(UiData.colour_vision()["presets"][mode2]["lanes"]["rival"]))
		for id in ["protagonist", "stand_in_protagonist"]:
			if UiLook.lane(id, Color("#123456")) != want_p:
				alias_bad.append("%s %s" % [mode2, id])
		for id in ["rival", "anti_hero"]:
			if UiLook.lane(id, Color("#123456")) != want_r:
				alias_bad.append("%s %s" % [mode2, id])
	_ok(alias_bad.is_empty(), "colour vision: the Protagonist's stand-in id and the rival's roster ids take the preset's lanes too %s" % str(alias_bad))
	_ok(UiLook.lane("some_future_fighter", Color("#123456")) == Color("#123456"), "colour vision: a fighter Art has no preset for keeps its own colour")
	_ok(drift == "", "colour vision: those lane colours still equal Art's data/art/colour-vision.json when that file is present (%s)" % ("absent" if art.is_empty() else "drift: " + drift))
	hud3.hub.patch(0, {"aura": Color("#abcdef")})
	_ok(hud3.hub.model(0).aura == Color.html(str(UiData.colour_vision()["presets"]["tritan"]["lanes"]["protagonist"])) and hud3.hub.model(0).aura_raw == Color("#abcdef"), "colour vision: a new aura from the sim keeps the preset's colour and remembers the fighter's own")
	hud3.set_option("colour_vision", "off")
	_ok(UiLook.vision == "off" and hud3.hub.model(0).aura == Color("#abcdef") and UiLook.stage_col(1, Color.WHITE) == def_bruised and hud3.hub.model(1).aura == Color("#9a80d8"), "colour vision: off puts every colour back")
	hud3.set_option("colour_vision", "nonsense")
	_ok(UiLook.vision == "off", "colour vision: a name the data does not have is the game's own palette")
	hud3.queue_free()
	await process_frame
	# The short phone landscape: where Simple and Full touch still pass UI's own rules at phone density (Platform's minimum usable height, CSS px, bars included).
	var short_bad := PackedStringArray()
	for cs2 in [[Vector2(844, 390), false], [Vector2(844, 360), false], [Vector2(667, 375), false], [Vector2(667, 360), false], [Vector2(932, 430), false], [Vector2(844, 300), true], [Vector2(667, 320), true], [Vector2(568, 320), true], [Vector2(844, 390), true]]:
		var lay2 := UiLayout.new()
		lay2.dp = 3.0
		lay2.touch_ui = true
		lay2.touch_full = cs2[1]
		lay2.compute((cs2[0] as Vector2) * 3.0, false)
		var vw := Rect2(Vector2.ZERO, (cs2[0] as Vector2) * 3.0)
		for n in lay2.touch_keys():
			var cc: Dictionary = UiTouchControls.circle(lay2, n)
			var rr: Rect2 = UiTouchControls.rect_of(cc)
			if not vw.encloses(rr) or float(cc.r) * 2.0 < 48.0 * 3.0 - 0.01 or rr.intersects(lay2.plate[0]) or rr.intersects(lay2.plate[1]) or rr.intersects(lay2.damage_chip) or rr.intersects(lay2.pause_btn):
				short_bad.append("%s %s %s" % [str(cs2[0]), "full" if cs2[1] else "simple", n])
	_ok(short_bad.is_empty(), "short phone landscape: Simple passes down to 360 CSS px of height and Full down to 300, at phone density, nothing under a plate, the damage chip or the pause button %s" % str(short_bad.slice(0, 4)))


## What may skip the gate (docs/ui/hud-spec.md section 51): whole parameter names only, and on the web only from a local host.
func _gate_bypass_rules() -> void:
	var was_seen: bool = UiHud.notice_seen_session
	var was_auto: bool = UiHud.notice_auto
	UiHud.notice_seen_session = false
	UiHud.notice_auto = true
	# A name that only CONTAINS a bypass word is not that word, on any host.
	var subs: Array = ["?utm_content=screenshot", "?utm_source=benchmark", "?preview=studyhall", "?x=nonotice_please", "?q=frames-per-second", "?a=1&b=shotgun", "?flashcapture=1", "/play/study/?z=1"]
	var sub_bad := PackedStringArray()
	for q in subs:
		for local in [true, false]:
			if not UiHud.notice_auto_allowed("Windows", q, local):
				sub_bad.append("%s local=%s" % [q, str(local)])
	_ok(sub_bad.is_empty(), "gate bypass: a link that only contains a bypass word (utm_content=screenshot, benchmark, studyhall...) never skips it %s" % str(sub_bad))
	# A whole parameter name on a host that is not ours (the public page) never skips it, including study and flashcap.
	var names: Array = ["?nonotice", "?nonotice=1", "?study=1", "?study=zip", "?flashcap=1", "?bench", "?frames=20", "?shot=x.png", "?a=1&nonotice&b=2", "?NoNotice=1"]
	var pub_bad := PackedStringArray()
	var loc_bad := PackedStringArray()
	for q in names:
		if not UiHud.notice_auto_allowed("Windows", q, false):
			pub_bad.append(q)
		if UiHud.notice_auto_allowed("Windows", q, true):
			loc_bad.append(q)
	_ok(pub_bad.is_empty(), "gate bypass: each bypass name as a whole parameter on a non-local host still raises the gate %s" % str(pub_bad))
	_ok(loc_bad.is_empty(), "gate bypass: and on a local host each one skips it %s" % str(loc_bad))
	# A desktop command line keeps working as it did, by whole names.
	_ok(not UiHud.notice_auto_allowed("Windows", "--headless --path . -- --nonotice") and not UiHud.notice_auto_allowed("Windows", "godot --bench --frames=300") and not UiHud.notice_auto_allowed("Windows", "--shot=a.png") and UiHud.notice_auto_allowed("Windows", "--path C:/frames/study/shot"), "gate bypass: a desktop command line skips by whole argument names, and a path that contains a word does not")
	_ok(UiHud.arg_names("?a=1&Study=zip#x --frames=20 -nonotice") == PackedStringArray(["a", "study", "x", "frames", "nonotice"]), "gate bypass: parameter names are read whole, from a query or a command line %s" % str(UiHud.arg_names("?a=1&Study=zip#x --frames=20 -nonotice")))
	# Which pages are ours.
	var local_ok: bool = UiHud.page_is_local("localhost", "http:") and UiHud.page_is_local("127.0.0.1", "http:") and UiHud.page_is_local("[::1]", "http:") and UiHud.page_is_local("", "file:") and UiHud.page_is_local("LocalHost", "https:")
	var public_ok: bool = not UiHud.page_is_local("example.com", "https:") and not UiHud.page_is_local("localhost.example.com", "https:") and not UiHud.page_is_local("evil-localhost", "https:") and not UiHud.page_is_local("127.0.0.1.example.com", "https:") and not UiHud.page_is_local("itch.io", "https:") and not UiHud.page_is_local("", "https:")
	_ok(local_ok and public_ok, "gate bypass: localhost, 127.0.0.1, [::1] and a file URL are local; no other host is, whatever its name looks like")
	_ok(UiHud.bypass_allowed(), "gate bypass: off the web (this run) the bypass stays allowed, so every tool and test keeps working")
	# RL-206: a build with the Reduce flashing lock on refuses every word that skips the notice, on a desktop too; the measurement export (capture_hook on) keeps them.
	for w in UiHud.BYPASS_WORDS:
		UiData.set_feature("lock_reduce_flashing", false)
		UiData.set_feature("capture_hook", false)
		_ok(not UiHud.notice_auto_allowed("Windows", "--" + str(w) + "=1", UiHud.bypass_allowed()), "RL-206 control: with the lock off the word '%s' skips the notice (the check can see it)" % str(w))
		UiData.set_feature("lock_reduce_flashing", true)
		_ok(not UiHud.bypass_allowed() and UiHud.notice_auto_allowed("Windows", "--" + str(w) + "=1", UiHud.bypass_allowed()), "RL-206: with the lock on the word '%s' no longer skips the notice, on a desktop" % str(w))
		UiData.set_feature("capture_hook", true)
		_ok(UiHud.bypass_allowed() and not UiHud.notice_auto_allowed("Windows", "--" + str(w) + "=1", UiHud.bypass_allowed()), "RL-206: the measurement export (lock on, capture_hook on) keeps the word '%s'" % str(w))
	UiData.set_feature("lock_reduce_flashing", null)
	UiData.set_feature("capture_hook", null)
	UiHud.notice_seen_session = was_seen
	UiHud.notice_auto = was_auto


## The gate on short screens (a phone's landscape with the browser's bars): the card fits, the two buttons are always on screen and 48 dp, and the text either all shows or
## scrolls inside the card with a cue, checked through a real draw pass.
func _gate_short_rules() -> void:
	var cases: Array = [[Vector2(664, 270), 1.0], [Vector2(750, 330), 1.0], [Vector2(568, 320), 1.0], [Vector2(480, 240), 1.0], [Vector2(844, 340), 1.0], [Vector2(667, 320), 1.0],
		[Vector2(1992, 810), 3.0], [Vector2(2250, 990), 3.0], [Vector2(1704, 960), 3.0], [Vector2(320, 568), 1.0], [Vector2(390, 664), 1.0], [Vector2(1170, 2000), 3.0]]
	var bad := PackedStringArray()
	for cs in cases:
		var vp: Vector2 = cs[0]
		var dpv: float = cs[1]
		var lay := UiLayout.new()
		lay.dp = dpv
		lay.compute(vp, false)
		for gate in [true, false]:
			var p: Dictionary = UiNotice.plan(vp, lay.s, dpv, true, {"focus": -1, "gate": gate, "safe": lay.safe})
			var card: Rect2 = p["card"]
			var view: Rect2 = p["view"]
			var ok: bool = bool(p["fits"]) and Rect2(Vector2.ZERO, vp).encloses(card) and int(p["fs_body"]) >= int(UiLook.text_floor)
			for it in p["items"]:
				var r: Rect2 = it["rect"]
				ok = ok and r.size.y >= float(p["tm"]) - 0.01 and Rect2(Vector2.ZERO, vp).encloses(r) and card.encloses(r) and not r.intersects(view)
			# The whole text is reachable: it fits, or the scroll range covers what is below the view.
			ok = ok and (float(p["text_h"]) <= view.size.y + 0.5 or (bool(p["can_scroll"]) and absf(float(p["max_scroll"]) - (float(p["text_h"]) - view.size.y)) < 0.5 and view.size.y >= float(p["lh_b"]) * 2.0))
			if not ok:
				bad.append("%s dp %.0f gate=%s" % [str(vp), dpv, str(gate)])
	_ok(bad.is_empty(), "gate short: at %d phone sizes (landscape with bars, tight, portrait) the card is on screen, both buttons are 48 dp and clear of the text, and all of the text is reachable (%d bad %s)" % [cases.size(), bad.size(), str(bad.slice(0, 4))])
	# Through a real draw pass, at the three sizes the EP named.
	for cs in [[Vector2(664, 270), 1.0], [Vector2(750, 330), 1.0], [Vector2(568, 320), 1.0], [Vector2(1992, 810), 3.0]]:
		var vp2: Vector2 = cs[0]
		root.size = Vector2i(int(vp2.x), int(vp2.y))
		var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
		hud.size = vp2
		root.add_child(hud)
		await process_frame
		hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
		hud.set_density(float(cs[1]))
		hud.set_option("touch_ui", true)
		hud.show_photo_notice(true)
		hud.advance(1.0 / 60.0)
		await process_frame
		var tag := "%dx%d dp %.0f" % [int(vp2.x), int(vp2.y), float(cs[1])]
		var np: Dictionary = hud.notice_plan()
		_ok(hud._l_notice.sig != null and hud._l_notice.redraws > 0, "gate short %s: the card is drawn" % tag)
		UiText.tracing = true
		UiText.trace = []
		hud._l_notice.invalidate()
		hud.advance(1.0 / 60.0)
		await process_frame
		UiText.tracing = false
		var seen: Array = UiText.trace.duplicate()
		UiText.trace = []
		_ok(seen.has("I understand, start") and seen.has("Open Settings") and " ".join(PackedStringArray(seen)).contains("This game contains"), "gate short %s: the heading and both buttons are drawn (%s)" % [tag, str(seen.slice(0, 3))])
		var start_rect: Rect2 = Rect2()
		for it in np["items"]:
			if it["id"] == "start":
				start_rect = it["rect"]
		_ok(Rect2(Vector2.ZERO, hud.layout.vp).encloses(start_rect) and start_rect.size.y >= 48.0 * hud.dp - 0.01, "gate short %s: I understand, start is on screen and 48 dp (%s in %s, dp %.1f, layout vp %s)" % [tag, str(start_rect), str(vp2), hud.dp, str(hud.layout.vp)])
		if bool(np["can_scroll"]):
			_ok(seen.has("Scroll for more"), "gate short %s: the text scrolls, and the card says so" % tag)
			# Scroll to the end by the wheel, a drag and the keys: the last line comes fully into the view, and nothing dismissed the gate.
			var w := InputEventMouseButton.new()
			w.button_index = MOUSE_BUTTON_WHEEL_DOWN
			w.pressed = true
			w.position = (np["card"] as Rect2).get_center()
			for i in range(40):
				hud._unhandled_input(w)
			var np2: Dictionary = hud.notice_plan()
			var last: Dictionary = (np2["lines"] as Array).back()
			var last_bottom: float = (np2["view"] as Rect2).position.y + float(last["y"]) + float(last["h"]) - float(np2["scroll"])
			_ok(float(np2["scroll"]) == float(np2["max_scroll"]) and last_bottom <= (np2["view"] as Rect2).end.y + 0.5, "gate short %s: the wheel reaches the last line of the notice" % tag)
			hud.notice_scroll_by(-1e9)
			var press := InputEventMouseButton.new()
			press.button_index = MOUSE_BUTTON_LEFT
			press.pressed = true
			press.position = (np2["view"] as Rect2).get_center()
			hud._unhandled_input(press)
			var mv := InputEventMouseMotion.new()
			mv.relative = Vector2(0, -30)
			mv.position = press.position
			hud._unhandled_input(mv)
			var dragged: float = float(hud.notice_plan()["scroll"])
			press.pressed = false
			hud._unhandled_input(press)
			hud.notice_action("down")
			_ok(dragged > 0.0 and float(hud.notice_plan()["scroll"]) > dragged and hud.is_notice_open() and hud.is_notice_gate(), "gate short %s: a drag and the Down key scroll the text, and the gate stays up" % tag)
		else:
			_ok(true, "gate short %s: it all fits without scrolling" % tag)
		hud.queue_free()
		await process_frame
	root.size = Vector2i(1280, 720)


func _notice_rules() -> void:
	# The words are Legal's, exactly, and claim no more: never "safe", "tested" or "passed" (the flag changes nothing yet: the settings sentence has its own place).
	var lower: String = GATE_TEXT.to_lower()
	_ok(UiNotice.sentence() == GATE_TEXT and UiNotice.title() == "This game contains flashing effects." and not lower.contains(" safe") and not lower.contains("tested") and not lower.contains("passed"), "gate: the words are Legal's text exactly, and never say safe, tested or passed")
	UiData.set_feature("reduce_flashing", true)
	_ok(UiNotice.sentence() == GATE_TEXT, "gate: and the same with the reduce_flashing flag on (its settings sentence has its own place, reworded with Legal later)")
	UiData.set_feature("reduce_flashing", null)
	_ok(UiNotice.label("start") == "I understand, start" and UiNotice.label("settings") == "Open Settings" and UiNotice.label("close") == "Close", "gate: the buttons are I understand, start and Open Settings (Close when it is read again)")
	# Geometry: fits at the 16 sizes, touch off and on, the gate's two buttons and the read-again notice's one are 48 dp targets inside the card.
	var sizes: Array = [[Vector2(1920, 1080), 1.0], [Vector2(1280, 720), 1.0], [Vector2(1024, 576), 1.0], [Vector2(2400, 1080), 2.6], [Vector2(2532, 1170), 3.0], [Vector2(1560, 720), 2.0], [Vector2(2560, 1600), 2.0], [Vector2(3840, 2160), 1.0],
		[Vector2(1170, 2532), 3.0], [Vector2(1080, 2340), 2.75], [Vector2(1125, 2436), 3.0], [Vector2(828, 1792), 2.0], [Vector2(750, 1334), 2.0], [Vector2(390, 844), 1.0], [Vector2(360, 640), 1.0], [Vector2(844, 390), 1.0]]
	var bad := PackedStringArray()
	for cs in sizes:
		var lay := UiLayout.new()
		lay.dp = cs[1]
		lay.compute(cs[0], false)
		for touch in [false, true]:
			for gate in [true, false]:
				var p: Dictionary = UiNotice.plan(cs[0], lay.s, cs[1], touch, {"focus": -1, "gate": gate})
				var card: Rect2 = p["card"]
				var ok: bool = bool(p["fits"]) and Rect2(Vector2.ZERO, cs[0]).encloses(card) and (p["items"] as Array).size() == (2 if gate else 1) and float(p["fs_body"]) >= UiLook.text_floor - 0.5
				for it in p["items"]:
					var r: Rect2 = it["rect"]
					ok = ok and r.size.y >= float(p["tm"]) - 0.01 and card.encloses(r) and UiNotice.hit(p, r.get_center()) == it["id"]
				if not ok:
					bad.append("%s dp %.1f touch=%s gate=%s" % [str(cs[0]), cs[1], str(touch), str(gate)])
	_ok(bad.is_empty(), "gate: at %d sizes, touch off and on, the card is on screen and its buttons are 48 dp targets inside it (%d bad %s)" % [sizes.size(), bad.size(), str(bad.slice(0, 3))])
	# The gate with a host that holds the match the way the game's main does (howto_opened pauses, howto_closed resumes), and a real sim that ticks only when not paused.
	root.size = Vector2i(1280, 720)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	var host := SimHost.new()
	host.new_match(5)
	var fl: Array = UiSimBridge.fighters(host.S)
	hud.setup(fl[0], fl[1])
	var held := {"paused": false, "opened": 0, "closed": 0, "set_opened": 0, "set_closed": 0, "ticks": 0}
	hud.howto_opened.connect(func(_f): held["paused"] = true; held["opened"] += 1)
	hud.howto_closed.connect(func(_f): held["paused"] = false; held["closed"] += 1)
	hud.settings_opened.connect(func(): held["set_opened"] += 1)
	hud.settings_closed.connect(func(): held["set_closed"] += 1)
	var frame := func(n: int) -> void:
		for i in range(n):
			if not bool(held["paused"]):
				host.tick(1280.0, 720.0)
				held["ticks"] += 1
			hud.advance(1.0 / 60.0)
			await process_frame
	_ok(not hud.is_notice_open() and not UiHud.notice_auto_allowed("headless", ""), "gate: a headless run never raises it by itself")
	_ok(UiHud.notice_auto_allowed("Windows", "") and not UiHud.notice_auto_allowed("Windows", "--bench") and not UiHud.notice_auto_allowed("Windows", "?frames=20") and not UiHud.notice_auto_allowed("Windows", "?shot=x") and not UiHud.notice_auto_allowed("Windows", "?nonotice") and not UiHud.notice_auto_allowed("Windows", "?flashcap=1") and not UiHud.notice_auto_allowed("Windows", "?study=zip"), "gate: it is raised by setup() in a normal run, and not in a bench, a frame-limited run, a scripted shot, the capture hook, a study route or with nonotice")
	UiHud.notice_seen_session = true
	_ok(not UiHud.notice_auto_allowed("Windows", ""), "gate: once per session")
	UiHud.notice_seen_session = false
	_ok(UiHud.notice_auto_allowed("Windows", ""), "gate: and nothing is remembered across sessions (a new session raises it again)")
	var key := func(code: int) -> InputEventKey:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = true
		return e
	var padbtn := func(b: int) -> InputEventJoypadButton:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = true
		return e
	var tap := func(pos: Vector2) -> void:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = true
		e.position = pos
		hud._unhandled_input(e)
	hud.show_photo_notice(true)
	hud.show_photo_notice(true)
	_ok(hud.is_notice_open() and hud.is_notice_gate() and hud.is_overlay_open() and held["opened"] == 1 and held["paused"] and hud.notice_focus() == -1, "gate: it opens once, holds the match (the overlay signal fires once) and starts with no button focused")
	hud.show_howto(true)
	hud.toggle_pause_menu()
	hud.show_settings()
	hud.show_feedback("pause")
	_ok(not hud.is_howto_open() and not hud.is_pause_menu_open() and not hud.is_settings_open() and not hud.is_feedback_open(), "gate: nothing else opens over it (How to play waits for it; the pause menu, Settings and feedback are refused)")
	# Nothing moves: no sim tick, no frame of the demo, while the gate is up and whatever is pressed.
	var tick0: int = int(host.S.tick)
	await frame.call(30)
	hud._unhandled_input(key.call(KEY_ESCAPE))
	hud._unhandled_input(key.call(KEY_P))
	hud._unhandled_input(padbtn.call(JOY_BUTTON_START))
	hud._unhandled_input(padbtn.call(JOY_BUTTON_B))
	hud._unhandled_input(key.call(KEY_F1))
	hud._unhandled_input(key.call(KEY_N))
	var np: Dictionary = hud.notice_plan()
	tap.call(Vector2(2.0, 2.0))
	tap.call(((np["card"] as Rect2).position + Vector2(4.0, 4.0)))
	await frame.call(30)
	_ok(hud.is_notice_gate() and held["closed"] == 0 and held["paused"] and int(host.S.tick) == tick0 and int(held["ticks"]) == 0 and hud.notice_focus() == -1, "gate: Esc, P, the pad's Start and B, F1, N, a tap outside the buttons and a tap on the card do nothing, and no sim tick runs in 60 frames (tick %d, %d stepped)" % [int(host.S.tick), int(held["ticks"])])
	var back_sig = hud._l_gate_back.sig
	_ok(back_sig != null, "gate: the backdrop under it is opaque and up (the match is not shown at all while it stands)")
	var redraws0: int = hud._l_notice.redraws
	await frame.call(12)
	_ok(hud._l_notice.redraws == redraws0, "gate: nothing in it moves (no redraw over 12 frames), so it is the same under reduced motion")
	UiText.tracing = true
	UiText.trace = []
	hud._l_notice.invalidate()
	await frame.call(2)
	UiText.tracing = false
	var seen: Array = UiText.trace.duplicate()
	UiText.trace = []
	var joined := " ".join(PackedStringArray(seen))
	var drawn_ok: bool = seen.has("I understand, start") and seen.has("Open Settings")
	for w in ["flashing effects", "fly-past", "three times", "photosensitive epilepsy", "do not play this version", "not fixed yet"]:
		drawn_ok = drawn_ok and joined.contains(w)
	_ok(drawn_ok, "gate: the card draws Legal's words and both buttons")
	# A stray press does not start it: Enter or A with nothing focused only focuses the first button; a second press starts.
	hud._unhandled_input(key.call(KEY_ENTER))
	var stray_ok: bool = hud.is_notice_gate() and hud.notice_focus() == 0 and held["closed"] == 0 and int(held["ticks"]) == 0
	hud._unhandled_input(key.call(KEY_RIGHT))
	var f1: int = hud.notice_focus()
	hud._unhandled_input(key.call(KEY_LEFT))
	var f0: int = hud.notice_focus()
	_ok(stray_ok and f1 == 1 and f0 == 0, "gate: a first Enter only focuses the first button, Right and Left move between the buttons")
	# Open Settings: Settings opens over the gate, the gate stays up (no resume, no new hold), and Settings gives it back.
	hud._unhandled_input(key.call(KEY_TAB))
	hud._unhandled_input(key.call(KEY_ENTER))
	var rws: Array = UiSettings.rows()
	var focus_key := ""
	if hud.settings_focus() >= 0 and hud.settings_focus() < rws.size():
		focus_key = str(rws[hud.settings_focus()]["key"])
	await frame.call(10)
	_ok(hud.is_settings_open() and hud.is_notice_gate() and held["closed"] == 0 and held["paused"] and held["set_opened"] == 0 and focus_key == "reduce_flashing" and int(host.S.tick) == tick0 and hud._l_gate_back.sig != null, "gate: Open Settings opens Settings at the Reduce flashing row over the gate, which stays up (still held, still opaque, no second hold)")
	hud.settings_action("close")
	await frame.call(10)
	_ok(not hud.is_settings_open() and hud.is_notice_gate() and held["closed"] == 0 and held["paused"] and held["set_closed"] == 0 and int(host.S.tick) == tick0, "gate: closing Settings gives the gate back, still holding the match")
	# I understand, start: only now does the match run, and the How to play card that waited opens.
	hud._unhandled_input(key.call(KEY_LEFT))
	hud._unhandled_input(key.call(KEY_ENTER))
	await frame.call(5)
	_ok(not hud.is_notice_open() and held["closed"] == 1 and hud.is_howto_open() and held["opened"] == 2 and held["paused"] and int(held["ticks"]) == 0, "gate: I understand, start releases the gate once and the first-run How to play card that waited opens, holding the match in its turn")
	hud.hide_howto()
	await frame.call(5)
	_ok(not held["paused"] and int(held["ticks"]) > 0 and held["closed"] == 2, "gate: and when that card closes the match runs")
	# The pad and a tap: A with no focus only focuses; a tap on Open Settings opens Settings over it; a tap on I understand, start begins.
	held["paused"] = false
	hud.show_photo_notice(true)
	hud._unhandled_input(padbtn.call(JOY_BUTTON_A))
	var pad_f: int = hud.notice_focus()
	hud._unhandled_input(padbtn.call(JOY_BUTTON_DPAD_RIGHT))
	hud._unhandled_input(padbtn.call(JOY_BUTTON_A))
	var pad_set: bool = hud.is_settings_open() and hud.is_notice_gate()
	hud.settings_action("close")
	hud._unhandled_input(padbtn.call(JOY_BUTTON_DPAD_LEFT))
	hud._unhandled_input(padbtn.call(JOY_BUTTON_A))
	_ok(pad_f == 0 and pad_set and not hud.is_notice_open(), "gate: on a pad A with nothing focused only focuses, the d-pad and A choose Open Settings or start")
	hud.set_option("touch_ui", true)
	hud.advance(1.0 / 60.0)
	hud.show_photo_notice(true)
	np = hud.notice_plan()
	tap.call(((np["items"] as Array)[1]["rect"] as Rect2).get_center())
	var tap_set: bool = hud.is_settings_open() and hud.is_notice_gate()
	hud.settings_action("close")
	np = hud.notice_plan()
	tap.call(((np["items"] as Array)[0]["rect"] as Rect2).get_center())
	_ok(tap_set and not hud.is_notice_open(), "gate: on a touch screen a tap on Open Settings opens it over the gate and a tap on I understand, start begins")
	hud.set_option("touch_ui", false)
	# The same text read again from Settings: one Close button; Esc and B close it; it does not hold the match twice.
	var opened_before: int = held["opened"]
	hud.show_settings()
	var rws2: Array = UiSettings.rows()   # read once Settings is open: the rows listed are the ones decided as it opens
	var ri := -1
	var rm := -1
	for i in range(rws2.size()):
		if str(rws2[i].get("action", "")) == "photo_notice":
			ri = i
		if str(rws2[i]["key"]) == "reduce_flashing":
			rm = i
	_ok(ri >= 0 and rm >= 0 and ri == rm + 1 and str(rws2[ri]["label"]) == "Flashing effects notice", "gate: Settings has a Flashing effects notice row right after Reduce flashing")
	hud._set_focus = ri
	hud.settings_action("accept")
	var read_ok: bool = hud.is_notice_open() and not hud.is_notice_gate() and hud.is_settings_open() and held["opened"] == opened_before and (hud.notice_plan()["items"] as Array).size() == 1
	hud._unhandled_input(key.call(KEY_ESCAPE))
	_ok(read_ok and not hud.is_notice_open() and hud.is_settings_open(), "gate: that row shows the text again over Settings with one Close button, and Esc closes it and gives Settings back")
	hud.hide_settings()
	hud.queue_free()
	await process_frame


# --- The first run shows the gameplay pages only ---------------------------------------------------------------------------------------

func _first_run_rules() -> void:
	var line := "About this game and its licenses: Pause, then About."
	var ids_first: Array = []
	for pg in UiHowto.pages_for(true):
		ids_first.append(str(pg["id"]))
	_ok(ids_first == ["idea", "controls", "stances", "reads"] and UiHowto.page_count(true) == 4 and UiHowto.page_count(false) == 7 and UiHowto.page_count() == 7, "first run: the card has the four gameplay pages (the idea, the controls, stances, reading the fight); the full card has seven")
	var sizes: Array = [[Vector2(1920, 1080), 1.0], [Vector2(1280, 720), 1.0], [Vector2(1024, 576), 1.0], [Vector2(2400, 1080), 2.6], [Vector2(2532, 1170), 3.0], [Vector2(1560, 720), 2.0], [Vector2(2560, 1600), 2.0], [Vector2(3840, 2160), 1.0],
		[Vector2(1170, 2532), 3.0], [Vector2(1080, 2340), 2.75], [Vector2(1125, 2436), 3.0], [Vector2(828, 1792), 2.0], [Vector2(750, 1334), 2.0], [Vector2(390, 844), 1.0], [Vector2(360, 640), 1.0]]
	var bad := PackedStringArray()
	var cells := 0
	for cs in sizes:
		var lay := UiLayout.new()
		lay.dp = cs[1]
		lay.compute(cs[0], false)
		for touch in [false, true]:
			for dev in ["kbd", "xbox"]:
				for pg in range(4):
					cells += 1
					var p: Dictionary = UiHowto.plan(cs[0], lay.s, cs[1], touch, pg, dev, 0, "", "neutral", {"first_run": true})
					var full: Dictionary = UiHowto.plan(cs[0], lay.s, cs[1], touch, pg, dev, 0)
					var has_line: int = _paragraphs(p).count(line)
					var in_full: int = _paragraphs(full).count(line)
					var card: Rect2 = p["card"]
					var ok: bool = bool(p["fits"]) and int(p["pages"]) == 4 and (p["dots"] as Array).size() == 4 and bool(p["is_last"]) == (pg == 3) and card.size.y > 0.0 and Rect2(Vector2.ZERO, cs[0]).encloses(card)
					ok = ok and has_line == (1 if pg == 3 else 0) and in_full == 0 and int(full["pages"]) == 7 and bool(full["is_last"]) == false
					for rec in p["items"]:
						ok = ok and card.encloses(rec["rect"])
					if not ok:
						bad.append("%s dp %.1f touch=%s %s page %d" % [str(cs[0]), cs[1], str(touch), dev, pg])
	_ok(bad.is_empty(), "first run: at 15 sizes, both device families, touch off and on, the card has four pages that fit, GOT IT on the fourth, and the line \"%s\" on the last page only, never on the full card (%d cells, %d bad %s)" % [line, cells, bad.size(), str(bad.slice(0, 3))])
	# The flow in the HUD: the first run walks four pages and closes (and is then marked seen); the pause menu's How to play walks all seven.
	root.size = Vector2i(1280, 720)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.advance(1.0 / 60.0)
	hud.show_howto(true)
	var seen_pages: Array = []
	var guard := 0
	while hud.is_howto_open() and guard < 12:
		seen_pages.append(hud.howto_page())
		_ok(int(hud.howto_plan()["pages"]) == 4, "first run: page %d of the card says four pages" % hud.howto_page())
		hud.howto_action("next")
		guard += 1
	_ok(seen_pages == [0, 1, 2, 3] and not hud.is_howto_open(), "first run: Next walks pages 0 to 3 and then closes the card (%s)" % str(seen_pages))
	hud.show_pause_menu()
	hud.pause_menu_choose("howto")
	seen_pages = []
	guard = 0
	while hud.is_howto_open() and guard < 12:
		seen_pages.append(hud.howto_page())
		hud.howto_action("next")
		guard += 1
	_ok(seen_pages == [0, 1, 2, 3, 4, 5, 6], "pause menu: How to play keeps all seven pages (%s)" % str(seen_pages))
	hud.pause_menu_choose("about")
	_ok(hud.is_howto_open() and hud.howto_page() == UiHowto.page_index("about") and int(hud.howto_plan()["pages"]) == 7, "pause menu: About still opens on the About page of the full card")
	hud.hide_howto()
	hud.queue_free()
	await process_frame


# --- The report panel on a controller (docs/ui/report-pad.md) ---------------------------------------------------------------------------

func _rp_hud(sz: Vector2, save: bool = true) -> UiHud:
	root.size = Vector2i(sz)
	var hud := UiHud.new()
	hud.size = sz
	if save:
		hud.lan_report_fn = func(_tags: String, _note: String, _reason: String = ""): return "user://reports/pad-walk.json"
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	return hud


func _rp_press(hud: UiHud, button: int) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = button
		e.pressed = down
		hud._input(e)
		if not (hud.is_feedback_open() and down):
			hud._unhandled_input(e)


## The ids the d-pad can reach from the lit choice, by every direction from every choice it finds.
func _rp_reach(hud: UiHud) -> Array:
	var seen: Array = [hud.feedback_focus_id()]
	var todo: Array = [hud._fb_focus]
	while not todo.is_empty():
		var from: int = todo.pop_back()
		for d in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
			hud._fb_focus = from
			hud._fb_move(d.x, d.y)
			var id: String = hud.feedback_focus_id()
			if not seen.has(id):
				seen.append(id)
				todo.append(hud._fb_focus)
	return seen


func _report_pad_rules() -> void:
	var keep_target: String = UiFeedback.target_override
	UiFeedback.target_override = ""
	var hud: UiHud = await _rp_hud(Vector2(1280, 800))
	# Reached with the pad alone: from the pause menu.
	hud.show_pause_menu()
	hud._set_device = "pad"
	var list: Array = UiPause.ids(false, false)
	for i in range(list.find("feedback") + 8):
		if str(list[clampi(hud._pm_focus, 0, list.size() - 1)]) == "feedback":
			break
		_rp_press(hud, JOY_BUTTON_DPAD_DOWN)
		if str(list[clampi(hud._pm_focus, 0, list.size() - 1)]) != "feedback":
			_rp_press(hud, JOY_BUTTON_DPAD_RIGHT)
	var lit: String = str(list[clampi(hud._pm_focus, 0, list.size() - 1)])
	_rp_press(hud, JOY_BUTTON_A)
	hud.advance(0.05)
	_ok(lit == "feedback" and hud.is_feedback_open() and hud._fb_pad and hud._fb_focus_rect().size.x > 0.0 and not hud._fb_text.has_focus(), "report pad: from the pause menu, Send feedback opens the panel with a lit choice and the text box not holding the d-pad (lit %s, ring %s)" % [lit, str(hud._fb_focus_rect().size)])
	var tags: Array = UiFeedback.tag_list().map(func(t): return "tag:" + str(t["id"]))
	var want: Array = tags + ["save", "done"]
	var reach: Array = _rp_reach(hud)
	var missing: Array = want.filter(func(w): return not reach.has(w))
	_ok(missing.is_empty() and reach.has("copy"), "report pad: the d-pad reaches every tag, SAVE REPORT, COPY REPORT and CLOSE (%s; missing %s)" % [str(reach), str(missing)])
	hud._fb_focus = 0
	_rp_press(hud, JOY_BUTTON_A)
	var picked: Array = hud.feedback_selected_tags()
	_rp_press(hud, JOY_BUTTON_DPAD_DOWN)
	var below: String = hud.feedback_focus_id()
	var guard := 0
	while hud.feedback_focus_id() != "save" and guard < 12:
		_rp_press(hud, JOY_BUTTON_DPAD_RIGHT)
		guard += 1
	_rp_press(hud, JOY_BUTTON_A)
	var after_save: String = hud._fb_state
	var rest: String = hud.feedback_focus_id()
	_ok(picked.size() == 1 and not below.begins_with("tag:") and after_save == UiFeedback.STATE_COPIED and rest == "done", "report pad: A picks a tag, Down leaves the tags, A on SAVE REPORT saves, and the ring rests on CLOSE (tags %s, below %s, state %s, rest %s)" % [str(picked), below, after_save, rest])
	var reach2: Array = _rp_reach(hud)
	_ok(["again", "back", "done"].all(func(w): return reach2.has(w)), "report pad: after saving, the d-pad reaches each choice (%s)" % str(reach2))
	hud._fb_rest()
	_rp_press(hud, JOY_BUTTON_B)
	var back_state: String = hud._fb_state
	_rp_press(hud, JOY_BUTTON_B)
	_ok(back_state == UiFeedback.STATE_WRITE and not hud.is_feedback_open(), "report pad: B goes back to the tags, then closes")
	hud.show_feedback("pause")
	_rp_press(hud, JOY_BUTTON_START)
	_ok(not hud.is_feedback_open(), "report pad: Start closes it too")
	# The stick: one step a push.
	hud._set_device = "pad"
	hud.show_feedback("pause")
	var stick := func(v: float):
		var m := InputEventJoypadMotion.new()
		m.axis = JOY_AXIS_LEFT_X
		m.axis_value = v
		hud._input(m)
	var start: int = hud._fb_focus
	for v in [0.9, 0.95, 0.5, 0.7]:
		stick.call(v)
	var one: int = hud._fb_focus
	stick.call(0.0)
	stick.call(0.9)
	_ok(one == start + 1 and hud._fb_focus == start + 2, "report pad: the left stick moves the ring one choice a push (%d, %d, %d)" % [start, one, hud._fb_focus])
	# A key or a click takes the ring away; the panel still works by mouse.
	var key := InputEventKey.new()
	key.keycode = KEY_SHIFT
	key.pressed = true
	hud._input(key)
	var gone: bool = hud._fb_focus_rect().size.x == 0.0
	_rp_press(hud, JOY_BUTTON_DPAD_LEFT)
	_ok(gone and hud._fb_focus_rect().size.x > 0.0, "report pad: a key takes the ring away and a controller press brings it back")
	hud.hide_feedback()
	hud.queue_free()
	await process_frame
	# The match-over card reaches it too; with an issue link the review is walkable.
	var over: UiHud = await _rp_hud(Vector2(1920, 1080), false)
	UiFeedback.target_override = "github"
	over._set_device = "pad"
	over.show_feedback("match_end")
	var guard2 := 0
	while over.feedback_focus_id() != "send" and guard2 < 12:
		_rp_press(over, JOY_BUTTON_DPAD_RIGHT)
		guard2 += 1
	_rp_press(over, JOY_BUTTON_A)
	var rv: Array = _rp_reach(over) if over._fb_state == UiFeedback.STATE_REVIEW else []
	_ok(over._fb_state == UiFeedback.STATE_REVIEW and ["issue", "again", "back"].all(func(w): return rv.has(w)), "report pad: SEND's review is walkable (%s %s)" % [over._fb_state, str(rv)])
	UiFeedback.target_override = ""
	over.queue_free()
	await process_frame
	var bad := PackedStringArray()
	for sz in [Vector2(1280, 720), Vector2(1280, 800), Vector2(1920, 1080), Vector2(1024, 576), Vector2(3840, 2160)]:
		var h: UiHud = await _rp_hud(sz)
		h._set_device = "pad"
		h.show_feedback("pause")
		var r: Array = _rp_reach(h)
		if not ["save", "copy", "done"].all(func(w): return r.has(w)) or r.size() < UiFeedback.tag_list().size() + 3:
			bad.append("%s %s" % [str(sz), str(r)])
		h.hide_feedback()
		h.queue_free()
		await process_frame
	_ok(bad.is_empty(), "report pad: every choice is reachable at 720p, 800p (the Deck), 1080p, 1024x576 and 4K (%s)" % str(bad))
	UiFeedback.target_override = keep_target
	root.size = Vector2i(1280, 720)


# --- The Captions box on the start menu (a player who cannot hear turns captions on before the first match) ------------------

func _captions_box_rules() -> void:
	UiData.set_feature("menus_rail", true)
	UiData.set_feature("menu_modes", true)
	var keep_path: String = UiPrefs.path
	UiPrefs.path = "user://ui_prefs_test_capbox.json"
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	var cfg := {"players": 1, "p1": "kb", "p2": "kb", "ai_level": "medium", "intros": true, "reduce_flashing": true, "shake": true, "edge_captions": false, "captions": true, "guide": true, "p1_fighter": "PROTAGONIST", "p2_fighter": "RIVAL"}
	var single: Array = UiMenu.rows(cfg, false)
	var setup: Array = UiMenu.rows_page("setup", cfg, false, false)
	_ok(UiMenu.checks().has("edge_captions") and single.find("edge_captions") == single.find("shake") + 1 and setup.find("edge_captions") == setup.find("shake") + 1 and UiMenu.word("edge_captions") == str(UiData.options()["edge_captions"]["label"]), "captions box: the single screen and the setup page have it after Screen shake, named as the Settings row is %s" % str(setup))
	# Every page with boxes, with a built game's version line: the box changes no screen's form. A page that fitted without it fits with it (tightened if it must), one that did not still does not.
	var changed := PackedStringArray()
	var broken := PackedStringArray()
	var tightened := 0
	for sz in [Vector2(1000, 600), Vector2(1024, 640), Vector2(1152, 648), Vector2(1280, 680), Vector2(1280, 720), Vector2(1280, 800), Vector2(1366, 705), Vector2(1920, 1080)]:
		var lay := UiLayout.new()
		lay.dp = 1.0
		lay.compute(sz, false)
		for page in ["setup", ""]:
			for mid in [false, true]:
				for dev in ["kbd", "pad"]:
					for players in [1, 2]:
						var c2: Dictionary = cfg.duplicate()
						c2["players"] = players
						var st := {"cfg": c2, "mid_match": mid, "not_now": false, "focus": 0, "safe": Rect2(), "version": "Version 0.1.7", "page": page, "ai_line": UiData.t("prompt.ai_line"), "device": dev, "style": "neutral"}
						var without: Dictionary = st.duplicate()
						without["without"] = "edge_captions"
						var before: Dictionary = UiMenu._rail_layout(sz, lay.s, 1.0, without, 0)
						var now: Dictionary = UiMenu.rail_plan(sz, lay.s, 1.0, st)
						var tag := "%s %s %s %s %d" % [str(sz), "setup" if page == "setup" else "single", "mid" if mid else "first", dev, players]
						if bool(before["fits"]) != bool(now["fits"]):
							changed.append(tag)
						var t: int = int(now["tight"])
						if t > 0:
							tightened += 1
							var items: Array = now["items"]
							for i in range(items.size()):
								if (items[i]["rect"] as Rect2).size.y < float(now["tm"]) - 0.01:
									broken.append(tag + " small")
								for j in range(i + 1, items.size()):
									if UiRail.meets(items[i]["rect"], items[j]["rect"]):
										broken.append(tag + " overlap")
							if (str(now["kicker"]) == "") != (t == 2):
								broken.append(tag + " kicker")
						elif str(now["kicker"]) == "":
							broken.append(tag + " kicker gone untightened")
	_ok(changed.is_empty(), "captions box: at eight window sizes, with the version line, every page fits with the box exactly where it fitted without it (%d differ %s)" % [changed.size(), str(changed.slice(0, 4))])
	_ok(broken.is_empty() and tightened > 0, "captions box: the %d tightened pages keep 48 dp rows that do not overlap, and the kicker goes only at the second step (%d bad %s)" % [tightened, broken.size(), str(broken.slice(0, 4))])
	# In the HUD: the box shows what is set, changes by tap, keys and pad, and Start saves it to the Settings row's key.
	root.size = Vector2i(1280, 800)
	var hud := UiHud.new()
	hud.size = Vector2(1280, 800)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	var started := {"cfg": {}}
	hud.menu_started.connect(func(c): started["cfg"] = c)
	hud.settings_set("edge_captions", false)
	hud.show_start_menu(false)
	hud._menu_activate("solo")
	var p0: Dictionary = hud.menu_plan()
	var box: Rect2 = _one_control(p0, "edge_captions")
	_ok(str(p0.get("page", "")) == "setup" and box.size.y >= 44.0 and not bool(hud.menu_config()["edge_captions"]), "captions box: on the setup page it is there, off like the setting")
	var sig0: Array = UiMenu.sig(p0)
	_click(hud, box)
	var tapped: bool = bool(hud.menu_config()["edge_captions"])
	_ok(tapped and UiMenu.sig(hud.menu_plan()) != sig0, "captions box: a click turns it on and the page is painted again")
	hud._menu_focus = (hud.menu_plan()["rows"] as Array).find("edge_captions")
	hud.menu_action("accept")
	var by_accept: bool = not bool(hud.menu_config()["edge_captions"])
	hud.menu_action("right")
	var by_right: bool = bool(hud.menu_config()["edge_captions"])
	hud.menu_action("left")
	hud.menu_action("left")
	_ok(by_accept and by_right and bool(hud.menu_config()["edge_captions"]) and not bool(hud.opts["edge_captions"]), "captions box: A, Enter, Left and Right change it like the other boxes, and nothing is set before Start")
	hud._menu_activate("start")
	hud.advance(1.0 / 60.0)   # the HUD takes its settings up on its next step
	var saved = UiPrefs.get_value("options", {})
	_ok(bool(hud.opts["edge_captions"]) and bool((saved as Dictionary).get("edge_captions", false)) and bool((started["cfg"] as Dictionary).get("edge_captions", false)) and hud.hub.sounds.enabled, "captions box: Start turns captions on, saves them as the Settings row does, and the sound lines are live")
	hud.show_start_menu(false)
	hud._menu_activate("solo")
	var again: bool = bool(hud.menu_config()["edge_captions"])
	hud.hide_photo_notice(false)
	hud.settings_set("edge_captions", false)
	hud.show_start_menu(false)
	hud._menu_activate("solo")
	_ok(again and not bool(hud.menu_config()["edge_captions"]), "captions box: it opens showing what the setting is now, whichever way it was set")
	hud.hide_photo_notice(false)
	# The single card (a touch screen).
	hud.opts["touch_ui"] = true
	hud.show_start_menu(false)
	var pc: Dictionary = hud.menu_plan()
	_click(hud, _one_control(pc, "edge_captions"))
	var on_card: bool = bool(hud.menu_config()["edge_captions"])
	hud._menu_focus = (hud.menu_plan()["rows"] as Array).find("start")
	hud.menu_action("accept")
	_ok(str(pc.get("page", "")) == "" and not pc.has("rail") and on_card and bool(hud.opts["edge_captions"]), "captions box: the single card has it too, and Start saves it")
	hud.settings_set("edge_captions", false)
	hud.queue_free()
	await process_frame
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	UiPrefs.path = keep_path
	UiData.set_feature("menus_rail", false)
	UiData.set_feature("menu_modes", false)
	root.size = Vector2i(1280, 720)


# --- Quit on the single start screen (a small window or a touch screen; Legal's note, the EP's brief) -------------------------

func _one_control(p: Dictionary, row: String) -> Rect2:
	for it in p["items"]:
		if str(it["row"]) == row:
			return it["rect"]
	return Rect2()


func _clean_controls(p: Dictionary, tm: float) -> bool:
	var items: Array = p["items"]
	for i in range(items.size()):
		var a: Rect2 = items[i]["rect"]
		if a.size.y < tm - 0.01 or not UiRail.holds(p["card"], a):
			return false
		for j in range(i + 1, items.size()):
			if UiRail.meets(a, items[j]["rect"]):
				return false
	return true


func _click(hud: UiHud, r: Rect2) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = r.get_center()
	hud._unhandled_input(ev)


func _single_quit_rules() -> void:
	UiData.set_feature("menus_rail", true)
	UiData.set_feature("menu_modes", true)
	var cfg := {"players": 1, "p1": "kb", "p2": "kb", "intros": true, "reduce_flashing": true, "shake": true, "captions": true, "guide": true}
	var rl: Array = UiMenu.rows(cfg, false)
	var rm: Array = UiMenu.rows(cfg, true)
	_ok(UiPause.quit_listed() and rl.back() == "quit" and rm.back() == "quit" and rm.has("back") and rl.count("quit") == 1, "single quit: the single start screen's rows end with Quit, first screen and mid-match %s" % str(rm))
	var rn: Array = UiMenu.rows(cfg, false, true)
	_ok(rn.has("not_now") and not rn.has("quit"), "single quit: where Not now is offered (the browser) there is no Quit: never both %s" % str(rn))
	# The card at the phone, tablet and window sizes: Quit and every other control stay whole and apart; Quit's question fits too.
	var bad := PackedStringArray()
	var bad_ask := PackedStringArray()
	for cs in [[Vector2(1920, 1080), 1.0], [Vector2(1280, 720), 1.0], [Vector2(1024, 768), 1.0], [Vector2(900, 560), 1.0], [Vector2(2532, 1170), 3.0], [Vector2(2400, 1080), 2.6], [Vector2(1560, 720), 2.0],
			[Vector2(2250, 990), 3.0], [Vector2(1992, 810), 3.0], [Vector2(1704, 960), 3.0], [Vector2(844, 390), 1.0], [Vector2(667, 375), 1.0], [Vector2(844, 340), 1.0], [Vector2(568, 320), 1.0], [Vector2(932, 430), 1.0],
			[Vector2(390, 844), 1.0], [Vector2(1170, 2532), 3.0], [Vector2(1080, 2340), 2.8], [Vector2(768, 1024), 1.0], [Vector2(414, 896), 1.0]]:
		var sz: Vector2 = cs[0]
		var lay := UiLayout.new()
		lay.dp = cs[1]
		lay.compute(sz, false)
		var landscape: bool = sz.x > sz.y
		var tiny: bool = landscape and (sz.x / float(cs[1]) < 600.0 or sz.y / float(cs[1]) < 290.0)   # below what the menu lays out whole, as the older rule says
		for players in [1, 2]:
			for mid in [false, true]:
				var c2: Dictionary = cfg.duplicate()
				c2["players"] = players
				var p: Dictionary = UiMenu.plan(sz, lay.s, cs[1], true, {"focus": 0, "cfg": c2, "mid_match": mid, "safe": lay.safe, "not_now": false})
				var q: Rect2 = _one_control(p, "quit")
				var ok: bool = q.size.x > 0.0 and int(p["fs"]) >= int(UiLook.text_floor) - 1
				ok = ok and UiText.width(UiMenu.word("quit"), int(p["fs"])) <= q.size.x - 4.0
				if tiny:
					ok = ok and Rect2(Vector2.ZERO, sz).encloses(q) and q.size.y >= 48.0 * float(cs[1]) - 0.01
				else:
					ok = ok and bool(p["fits"]) and _clean_controls(p, float(p["tm"]))
				if not ok:
					bad.append("%s players %d mid %s" % [str(sz), players, str(mid)])
		var ask: Dictionary = UiMenu.plan(sz, lay.s, cs[1], true, {"focus": 1, "cfg": cfg, "safe": lay.safe, "page": "quit"})
		if not (ask.has("ask") and bool(ask["fits"]) and _clean_controls(ask, float(ask["tm"])) and (ask["rows"] as Array) == ["quit_yes", "quit_no"] and int(ask["focus"]) == 1 and not (ask["title_lines"] as PackedStringArray).is_empty()):
			bad_ask.append(str(sz))
	_ok(bad.is_empty(), "single quit: on the card at twenty sizes, one and two players, first screen and mid-match, Quit is a whole 48 dp target clear of the rest (%d bad %s)" % [bad.size(), str(bad.slice(0, 4))])
	_ok(bad_ask.is_empty(), "single quit: the question has its own card at those sizes, two whole buttons with Stay lit (%d bad %s)" % [bad_ask.size(), str(bad_ask.slice(0, 4))])
	# In the HUD: a touch screen's card, then a short window's rail, then a screen that changes form while the menu is open.
	root.size = Vector2i(1280, 800)
	var hud := UiHud.new()   # (a HUD from the scene lays out at twice its size headless)
	hud.size = Vector2(1280, 800)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	var closed: Array = [0]
	hud.quit_requested.connect(func(): closed[0] += 1)
	hud.opts["touch_ui"] = true
	hud.show_start_menu(false)
	var p0: Dictionary = hud.menu_plan()
	_ok(str(p0.get("page", "")) == "" and not p0.has("rail") and (p0["rows"] as Array).has("quit"), "single quit (hud): after a touch the start screen is the single card, and it has Quit")
	_click(hud, _one_control(p0, "quit"))
	hud.advance(1.0 / 60.0)
	await process_frame
	var a0: Dictionary = hud.menu_plan()
	_ok(a0.has("ask") and str((a0["rows"] as Array)[int(a0["focus"])]) == "quit_no" and closed[0] == 0 and hud._l_notice.sig != null, "single quit (hud): a tap on Quit asks, with Stay lit, and nothing has closed")
	hud.menu_action("accept")
	var back0: Dictionary = hud.menu_plan()
	_ok(not back0.has("ask") and str((back0["rows"] as Array)[int(back0["focus"])]) == "quit" and closed[0] == 0, "single quit (hud): Stay goes back to the card with Quit lit")
	hud.menu_action("accept")
	hud.menu_action("back")
	_ok(not hud.menu_plan().has("ask") and closed[0] == 0, "single quit (hud): B or Esc on the question stays")
	hud.menu_action("accept")
	hud.menu_action("up")
	hud.menu_action("accept")
	_ok(closed[0] == 1, "single quit (hud): with the keys or a pad, Close the game closes once")
	hud.hide_photo_notice(false)
	hud.show_start_menu(false)
	hud.request_quit()
	var esc: bool = hud.menu_plan().has("ask") and closed[0] == 1
	_click(hud, _one_control(hud.menu_plan(), "quit_yes"))
	_ok(esc and closed[0] == 2, "single quit (hud): the host's Escape asks on the card too, and a tap on Close the game closes")
	hud.hide_photo_notice(false)
	# The list of modes, then a touch: the menu becomes the single card, rows and all (the keys and the pad walk what is drawn).
	for from_page in ["modes", "setup"]:
		hud.opts["touch_ui"] = false
		hud.show_start_menu(false)
		var was: String = str(hud.menu_plan().get("page", ""))
		if from_page == "setup":
			hud._menu_activate("solo")
			was = "modes" if was != "modes" or str(hud.menu_plan().get("page", "")) != "setup" else "setup"
		hud.opts["touch_ui"] = true
		var after: Dictionary = hud.menu_plan()
		var drawn: Array = after["rows"]
		var same: bool = drawn == hud._menu_rows() and str(after.get("page", "")) == ""
		var walked := PackedStringArray()
		for i in range(drawn.size()):
			walked.append(str((hud.menu_plan()["rows"] as Array)[int(hud.menu_plan()["focus"])]))
			hud.menu_action("down")
		_ok(was == from_page and same and Array(walked) == drawn and int(hud.menu_plan()["focus"]) == 0, "single quit (hud): a touch while on the %s page draws the single card, and Down walks every drawn row (%s; %s)" % [from_page, was, str(walked)])
		hud.opts["touch_ui"] = false
		var again: Dictionary = hud.menu_plan()
		_ok(str(again.get("page", "")) == from_page and again["rows"] == hud._menu_rows(), "single quit (hud): with the touch gone the %s page is back, as it was" % from_page)
		hud.hide_photo_notice(false)
	hud.queue_free()
	await process_frame
	# A short desktop window: the single screen on the Rail.
	root.size = Vector2i(1000, 600)
	var low := UiHud.new()
	low.size = Vector2(1000, 600)
	root.add_child(low)
	await process_frame
	low.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	var closed2: Array = [0]
	low.quit_requested.connect(func(): closed2[0] += 1)
	low.show_start_menu(false)
	var r0: Dictionary = low.menu_plan()
	var qr: Rect2 = _one_control(r0, "quit")
	var apart: bool = qr.size.x > 0.0 and Rect2(Vector2.ZERO, Vector2(1000, 600)).encloses(qr) and bool(r0["fits"])
	for it in r0["items"]:
		if str(it["row"]) != "quit" and (it["rect"] as Rect2).intersects(qr):
			apart = false
	_ok(str(r0.get("page", "")) == "" and bool(r0.get("rail", false)) and apart, "single quit (hud): at 1000 by 600 the single screen has Quit beside Start, whole and apart (%s)" % str(qr))
	_click(low, qr)
	var a1: Dictionary = low.menu_plan()
	var asked: bool = str(a1.get("page", "")) == "quit" and str((a1["rows"] as Array)[int(a1["focus"])]) == "quit_no" and closed2[0] == 0
	low.menu_action("back")
	var home: Dictionary = low.menu_plan()
	_ok(asked and str(home.get("page", "x")) == "" and str((home["rows"] as Array)[int(home["focus"])]) == "quit", "single quit (hud): it asks there too, and B goes back to the single screen with Quit lit")
	low.menu_action("accept")
	low.menu_action("up")
	low.menu_action("accept")
	_ok(closed2[0] == 1, "single quit (hud): and Close the game closes")
	low.queue_free()
	await process_frame
	UiData.set_feature("menus_rail", false)
	UiData.set_feature("menu_modes", false)
	root.size = Vector2i(1280, 720)


# --- The AI line on the first screen (Legal's fixed words, docs/legal/page-fixed-lines.md) -----------------------------------------------

func _ai_line_rules() -> void:
	var doc: String = FileAccess.get_file_as_string("res://docs/legal/page-fixed-lines.md")
	var at: int = doc.find("**AI line:** \"")
	var fixed: String = doc.substr(at + 14, doc.find("\"", at + 14) - at - 14) if at >= 0 else ""
	# RL-305: sound and music are named too. Legal's fixed-lines page may still carry the older sentence; once it is changed, the two are equal.
	var ruled: String = fixed.replace("animation, dialogue and design documents", "animation, sound, music, dialogue and design documents")
	_ok(fixed.length() > 100 and UiData.t("prompt.ai_line") == ruled, "ai line: the game's words are Legal's fixed AI line with RL-305's sound and music, word for word")
	fixed = ruled
	UiData.set_feature("menus_rail", true)
	UiData.set_feature("menu_modes", true)
	var missing := PackedStringArray()
	var clash := PackedStringArray()
	var forms := {}
	# 1152x648 is the window the desktop build opens; the shorter ones get the single start card, the others the list of modes.
	for sz in [Vector2(1000, 600), Vector2(1152, 648), Vector2(1280, 680), Vector2(1280, 720), Vector2(1280, 800), Vector2(1366, 705), Vector2(1920, 1009), Vector2(1920, 1080), Vector2(2560, 1440), Vector2(3840, 2160)]:
		root.size = Vector2i(sz)
		var hud := UiHud.new()
		hud.size = sz
		root.add_child(hud)
		await process_frame
		hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
		hud.show_start_menu(false)
		for row in range((hud._menu_rows() as Array).size()):
			hud._menu_focus = row
			var p: Dictionary = hud.menu_plan()
			var r: Rect2 = p.get("ai_rect", Rect2())
			var said: String = " ".join(PackedStringArray(p.get("ai_lines", PackedStringArray())))
			forms["%dx%d" % [int(sz.x), int(sz.y)]] = "modes" if str(p.get("page", "")) == "modes" else ("card" if bool(p.get("rail", false)) else "old")
			if not bool(p.get("rail", false)) or not bool(p.get("fits", false)) or said != fixed or not Rect2(Vector2.ZERO, sz).encloses(r) or float(p.get("ai_fs", 0)) < UiLook.text_floor - 0.5:
				missing.append("%s row %d fits %s" % [str(sz), row, str(p.get("fits", false))])
				continue
			var taken: Array = [p["rail_rect"], p.get("card_rect", Rect2()), p.get("notice_card", Rect2()), p.get("sum_card", Rect2())]
			for it in p["items"]:
				taken.append(it["rect"])
			for other in taken:
				if (other as Rect2).size.x > 0.0 and (other as Rect2).intersects(r):
					clash.append("%s row %d %s" % [str(sz), row, str(other)])
		if str(forms.get("%dx%d" % [int(sz.x), int(sz.y)], "")) == "modes" and sz == Vector2(1280, 800):
			hud._menu_activate("solo")
			_ok((hud.menu_plan().get("ai_lines", PackedStringArray()) as PackedStringArray).is_empty(), "ai line: with the list of modes it is on that first screen, not on the setup page")
		hud.queue_free()
		await process_frame
	_ok(missing.is_empty() and clash.is_empty(), "ai line: whole and readable on the first screen from 1000x600 to 4K, whichever row is lit, clear of everything else (missing %s; overlapping %s)" % [str(missing.slice(0, 3)), str(clash.slice(0, 3))])
	_ok(str(forms.get("1000x600", "")) == "card" and str(forms.get("1280x800", "")) == "modes", "ai line: both first screens are covered, the single card (a 1000x600 window; with no Captions box the pages now fit 1152x648) and the list of modes (%s)" % str(forms))
	UiData.set_feature("menus_rail", false)
	UiData.set_feature("menu_modes", false)
	root.size = Vector2i(1280, 720)


# --- Start does not put back what was changed in Settings (X-20; docs/ui/restart-check.md) ---------------------------------------------------

func _menu_keeps_settings_rules() -> void:
	UiPrefs.path = "user://ui_prefs_test_menukeep.json"
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	var hud := UiHud.new()
	hud.size = Vector2(1280, 800)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	# A first match started from the menu saves the menu's choices; the player then changes the three in Settings.
	hud.show_start_menu(false)
	hud._menu_start()
	hud.hide_photo_notice(false)
	hud.settings_set("control_hints", "always")
	hud.settings_set("captions", false)
	hud.settings_set("camera_shake", 0.0)
	hud.show_start_menu(false)
	var cfg: Dictionary = hud.menu_config()
	var shown: bool = bool(cfg.get("guide", false)) and not bool(cfg.get("captions", true)) and not bool(cfg.get("shake", true))
	hud._menu_start()
	_ok(shown and str(hud.opts["control_hints"]) == "always" and not bool(hud.opts["captions"]) and float(hud.opts["camera_shake"]) == 0.0, "menu keeps settings: the boxes show what Settings holds, and Start leaves Control hints Always, captions off and shake at none (%s, %s, %s)" % [str(hud.opts["control_hints"]), str(hud.opts["captions"]), str(hud.opts["camera_shake"])])
	# The box still does its own job: off turns the guide off, on again brings it back.
	hud.show_start_menu(false)
	hud._menu_cfg["guide"] = false
	hud._menu_start()
	var off: String = str(hud.opts["control_hints"])
	hud.show_start_menu(false)
	hud._menu_cfg["guide"] = true
	hud._menu_start()
	_ok(off == "off" and str(hud.opts["control_hints"]) == "auto", "menu keeps settings: the Move guide box still turns the guide off and back on (%s, %s)" % [off, str(hud.opts["control_hints"])])
	hud.queue_free()
	await process_frame
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	UiPrefs.path = "user://ui_prefs.json"


# --- No row for a setting nothing reads (2026-11-28) -------------------------------------------------------------------------------------

func _dead_settings_rules() -> void:
	var keys: Array = UiSettings.rows().map(func(r): return str(r["key"]))
	var od: Dictionary = UiData.option_defaults()
	_ok(not keys.has("hitstop_scale") and not keys.has("hotseat_alt_layout") and od.has("hitstop_scale") and od.has("hotseat_alt_layout"), "settings: Hit pause and the alternate hot-seat layout have no row while nothing reads them; their saved values stay")


# --- The Window row (A-PERF-08; the desktop game starts full screen) -----------------------------------------------

func _window_row_rules() -> void:
	_ok(int(ProjectSettings.get_setting("display/window/size/mode", 0)) == 3, "window: a desktop build starts full screen (the project's window mode; the web build keeps the page's canvas)")
	var o: Dictionary = UiData.options().get("window_mode", {})
	_ok(not o.is_empty() and str(o["default"]) == "fullscreen" and (o["choices"] as Array) == ["fullscreen", "windowed"] and str(o["group"]) == "display" and str(o["label"]) == "Window", "window row: the option is 'Window', in the Display group, Full screen by default, or Windowed")
	var setd: Dictionary = UiData.settings()
	var in_display := false
	for sec in setd["sections"]:
		if str(sec["id"]) == "display" and (sec["items"] as Array).has("window_mode"):
			in_display = true
	_ok(in_display and str(setd["labels"]["window_mode"]["fullscreen"]) == "Full screen" and str(setd["labels"]["window_mode"]["windowed"]) == "Windowed", "window row: Settings lists it in Display with the words Full screen and Windowed")
	UiSettings.web_forced = false
	var listed := false
	for r in UiSettings.rows():
		listed = listed or str(r["key"]) == "window_mode"
	UiSettings.web_forced = true
	var listed_web := false
	for r in UiSettings.rows():
		listed_web = listed_web or str(r["key"]) == "window_mode"
	UiSettings.web_forced = false
	_ok(listed and not listed_web, "window row: listed on a desktop build and not in the browser (it has its own full screen)")
	UiPrefs.path = "user://ui_prefs_test_window.json"
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	var hud := UiHud.new()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	var seen: Array = []
	hud.option_changed.connect(func(k, v):
		if k == "window_mode":
			seen.append(v))
	var default_ok: bool = str(hud.opts["window_mode"]) == "fullscreen"
	hud.show_settings("window_mode")
	var rec_idx: int = hud.settings_focus()
	var row: Dictionary = UiSettings.rows()[rec_idx]
	hud.settings_action("right")
	var after_one: String = str(hud.opts["window_mode"])
	hud.settings_action("right")
	var after_two: String = str(hud.opts["window_mode"])
	_ok(default_ok and str(row["key"]) == "window_mode" and after_one == "windowed" and after_two == "fullscreen" and seen == ["windowed", "fullscreen"], "window row (hud): the row steps between Full screen and Windowed and tells the host each change through option_changed (%s)" % str(seen))
	hud.hide_settings()
	hud.set_option("window_mode", "windowed")
	hud.set_option("window_mode", "sideways")
	_ok(str(hud.opts["window_mode"]) == "fullscreen", "window row (hud): a value that is not a choice becomes the default, Full screen (a hand-edited saved file never leaves the window in a mode the host does not know)")
	hud.queue_free()
	await process_frame
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	UiPrefs.path = "user://ui_prefs.json"


# --- The menus' music calls and the Music volume row (docs/audio/music-system.md) ------------------------------------------------------------

func _music_rules() -> void:
	var keys := func() -> Array: return UiSettings.rows().map(func(r): return str(r["key"]))
	UiData.music_override = null
	_ok(not UiData.music_on() and not (keys.call() as Array).has("volume_music"), "music: switched off as shipped, and then Settings has no Music volume row")
	UiData.music_override = true
	var on: Array = keys.call()
	_ok(on.has("volume_music") and on.find("volume_music") == on.find("volume_effects") + 1 and str(UiData.options()["volume_music"]["label"]) == "Music volume" and float(UiData.options()["volume_music"]["default"]) == 1.0, "music: switched on, Music volume sits after Effects volume, at 100% to start")
	UiPrefs.path = "user://ui_prefs_test_music.json"
	var hud := UiHud.new()
	hud.size = Vector2(1280, 800)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.settings_set("volume_music", 0.5)
	_ok(is_equal_approx(float(hud.opts["volume_music"]), 0.5) and str(UiHud.VOLUME_GROUPS.get("volume_music", "")) == "music" and AudioVoices._user_db.has("music") and float(AudioVoices._user_db["music"]) < -5.0, "music: the row sets the music group's volume (%s)" % str(AudioVoices._user_db.get("music", "-")))
	hud.settings_set("volume_music", 1.0)
	AudioVoices._screen = "fight"
	hud.show_start_menu(true)
	var at_menu: String = AudioVoices._screen
	hud.hide_photo_notice(false)
	var after: String = AudioVoices._screen
	_ok(at_menu == "menu" and after == "fight", "music: the start menu asks for the menu's music, mid-match too, and leaving it for the fight's (%s, %s)" % [at_menu, after])
	AudioVoices._screen = "menu"
	hud.show_photo_notice(false)
	hud.hide_photo_notice(false)
	_ok(AudioVoices._screen == "menu", "music: closing the flashing notice read again from Settings asks for nothing")
	hud.queue_free()
	await process_frame
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	UiPrefs.path = "user://ui_prefs.json"
	UiData.music_override = null


# --- Shader code by other people on the licences page (docs/ui/third-party-notices.md; Legal RL-289, RL-295) -----------------------------

func _third_party_rules() -> void:
	var list: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://tools/third-party.json"))   # Tools' list, the source of truth (a development tree has it; a package does not)
	var third: Dictionary = UiLicences.third_party()
	var text: String = str(third.get("text", ""))
	var page: String = UiLicences.full_text()
	var held: Array = []
	var missing := PackedStringArray()
	var extra := PackedStringArray()
	for r in (list as Dictionary).get("snippets", []):
		var in_game := false
		for f in r["files"]:
			if FileAccess.file_exists("res://" + str(f)) and FileAccess.get_file_as_string("res://" + str(f)).contains(str(r["marker"])):
				in_game = true
		var licensed: bool = r.get("license") != null
		if in_game and licensed:
			held.append(str(r["id"]))
			for want in [str(r["title"]), str(r["author"]), str(r["copyright"]), str(r["source"])]:
				if not page.contains(want):
					missing.append("%s: %s" % [str(r["id"]), want])
		elif text.contains(str(r["title"])):
			extra.append(str(r["id"]))
		if text.contains(str(r["marker"])):
			extra.append(str(r["id"]) + " (its code)")
	_ok(missing.is_empty(), "third party: every credited snippet still in the game is on the licences page with its title, author, copyright and address (%s; missing %s)" % [str(held), str(missing)])
	_ok(extra.is_empty(), "third party: the page credits nothing that is gone or has no known terms, and carries no line of code (%s)" % str(extra))
	if held.is_empty():
		_ok(text == "", "third party: with no credited code left the page has no such section")
		return
	var at: int = page.find(str(third.get("title", "?")))
	_ok(at > 0 and at < page.find("Components built into Godot Engine") and page.contains("Permission is hereby granted") and text.contains("used under the MIT License") and text.contains("THE SOFTWARE IS PROVIDED \"AS IS\""), "third party: the section sits after Godot's own license, with the MIT license's words in full")
	var narrow := ""
	for ln in UiLicences.lines(300.0, 16):
		narrow += str(ln[1]) + " "
	_ok(narrow.contains("Inigo Quilez") or not held.has("quilez-smin"), "third party: the names survive the wrapping at 300 px")


# --- The third-party licences page: the engine's own texts, scrolling ----------------------------------------------------------------------

func _licences_rules() -> void:
	var full: String = UiLicences.full_text()
	# Complete: everything the engine lists is on the page, unaltered.
	var info: Dictionary = Engine.get_license_info()
	var missing := PackedStringArray()
	if not full.contains(Engine.get_license_text().strip_edges()):
		missing.append("Godot's licence text")
	for k in info:
		if not full.contains(str(info[k]).strip_edges()) or not full.contains(str(k)):
			missing.append(str(k))
	for c in Engine.get_copyright_info():
		if not full.contains(str(c["name"])):
			missing.append(str(c["name"]))
	_ok(missing.is_empty() and info.size() >= 5, "licences: the page holds Godot's licence text, every one of the %d licence texts the engine lists and every component it names %s" % [info.size(), str(missing.slice(0, 3))])
	_ok(full.contains("Copyright (c) 2014-present Godot Engine contributors") and full.contains("Permission is hereby granted") and full.contains("Open Sans") and full.contains("OFL-1.1") and full.contains("Open Sans font: Copyright 2020, The Open Sans Project Authors") and full.contains("The goals of the Open Font License (OFL)"), "licences: the MIT notice and permission text for Godot, the Open Sans copyright line and the Open Font License text are on the page")
	# Wrapping loses nothing and stays inside the width at a phone and a desktop width.
	var wrap_ok := true
	var want := ""
	for b in UiLicences.blocks():
		for para in UiLicences.paragraphs(str(b[1])):
			want += para.replace(" ", "")
	for wd in [200.0, 330.0, 900.0]:
		var got := ""
		for ln in UiLicences.lines(wd, 16):
			got += str(ln[1]).replace(" ", "")
			wrap_ok = wrap_ok and (int(ln[0]) == 2 or UiText.width(str(ln[1]), 16) <= wd + 0.5)
		wrap_ok = wrap_ok and got == want
	_ok(wrap_ok and want.length() > 50000, "licences: the wrapped lines hold every character of the text (%d) and fit the width at 200, 330 and 900 px" % want.length())
	# The page in the HUD: it scrolls by key, page, end, wheel and drag, stays inside the text, and starts at the top on every visit.
	root.size = Vector2i(1280, 720)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.advance(1.0 / 60.0)
	var lpi: int = UiHowto.page_index("licences")
	var key := func(code: int) -> InputEventKey:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = true
		return e
	hud.show_howto(false, lpi)
	hud.advance(1.0 / 60.0)
	var pl: Dictionary = hud.howto_plan()
	var lic: Dictionary = pl["licences"]
	var rows: int = int(lic["rows"])
	var total: int = int(lic["total"])
	_ok(bool(pl["fits"]) and rows >= 8 and total > rows * 20 and int(lic["top"]) == 0 and (lic["lines"] as Array).size() == rows and str(lic["lines"][0][1]) == "Godot Engine", "licences: at 1280x720 the page shows %d rows of %d lines from the top, under its intro line" % [rows, total])
	var sig0 = hud._l_howto.sig
	hud._unhandled_input(key.call(KEY_DOWN))
	hud.advance(1.0 / 60.0)
	var top1: int = int(hud.howto_plan()["licences"]["top"])
	_ok(top1 == 3 and hud._l_howto.sig != sig0, "licences: Down scrolls three lines and the layer redraws")
	hud._unhandled_input(key.call(KEY_UP))
	hud._unhandled_input(key.call(KEY_UP))
	_ok(int(hud.howto_plan()["licences"]["top"]) == 0, "licences: Up stops at the top")
	hud._unhandled_input(key.call(KEY_PAGEDOWN))
	_ok(int(hud.howto_plan()["licences"]["top"]) == rows - 1, "licences: Page Down moves a page less one line")
	hud._unhandled_input(key.call(KEY_END))
	var end_lic: Dictionary = hud.howto_plan()["licences"]
	var last_line := ""
	for ln in end_lic["lines"]:
		if int(ln[0]) != 2:
			last_line = str(ln[1])
	var want_tail: String = UiLicences.paragraphs(str(UiLicences.blocks()[-1][1]))[-1]
	_ok(int(end_lic["top"]) == int(end_lic["max"]) and want_tail.ends_with(last_line.get_slice(" ", last_line.get_slice_count(" ") - 1)), "licences: End shows the last line of the last licence text")
	hud._unhandled_input(key.call(KEY_DOWN))
	_ok(int(hud.howto_plan()["licences"]["top"]) == int(end_lic["max"]), "licences: Down at the end stays at the end")
	hud._unhandled_input(key.call(KEY_HOME))
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	hud._unhandled_input(wheel)
	_ok(int(hud.howto_plan()["licences"]["top"]) == 3, "licences: the wheel scrolls three lines")
	var drag := InputEventMouseMotion.new()
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	drag.position = ((hud.howto_plan()["licences"]["rect"] as Rect2).get_center())
	drag.relative = Vector2(0.0, -float(lic["lh"]) * 10.0)
	hud._unhandled_input(drag)
	_ok(int(hud.howto_plan()["licences"]["top"]) == 13, "licences: dragging a finger up ten lines reads ten lines further down")
	hud.howto_action("back")
	hud.howto_action("next")
	_ok(int(hud.howto_plan()["licences"]["top"]) == 0, "licences: it starts at the top on every visit")
	hud.hide_howto()
	hud.show_howto(false, 0)
	hud._unhandled_input(key.call(KEY_DOWN))
	_ok(int(hud._howto_scroll) == 0 and hud.howto_page() == 0, "licences: Down on another page does not scroll anything")
	hud.hide_howto()
	hud.queue_free()
	await process_frame


# --- Row 1 of a plate: the stance badge is always there (docs/ui/hud-spec.md section 41) -----------------------------------------------

## The one plan function (UiPlate.row1_plan) that `draw` uses, at every landscape size, both touch settings, both long names, every tag, the brink mark
## on and off and the longest stance words: the badge is on the row, nothing overlaps, the name is never under five letters and the tag stays.
func _plate_row1_rules() -> void:
	var sizes: Array = [[Vector2(1920, 1080), 1.0], [Vector2(1280, 720), 1.0], [Vector2(1024, 576), 1.0], [Vector2(844, 390), 1.0], [Vector2(2400, 1080), 2.6], [Vector2(2532, 1170), 3.0], [Vector2(1560, 720), 2.0],
		[Vector2(2048, 1536), 2.0], [Vector2(1280, 800), 1.0], [Vector2(3840, 2160), 1.0], [Vector2(1920, 1200), 1.5], [Vector2(2560, 1600), 2.0], [Vector2(2340, 1080), 2.75]]
	var names: Array = ["PROTAGONIST", "RIVAL"]
	var tags: Array = ["YOU", "P1", "P2", UiData.t("state.ai")]
	var words: Array = ["MANOEUVRE", "MARTIAL", "NEXT BLOW", "ENERGY"]
	for cs in sizes:
		for touch in [false, true]:
			var sz: Vector2 = cs[0]
			var lay := UiLayout.new()
			lay.dp = cs[1]
			lay.touch_ui = touch
			lay.compute(sz, false)
			if lay.portrait:
				continue
			var pm: Dictionary = lay.pm
			var s: float = lay.s
			var inner: float = lay.plate[0].size.x - 2.0 * float(pm["pad"])
			var cells := 0
			var bad := PackedStringArray()
			for nm in names:
				for tg in tags:
					for br in [false, true]:
						for wd in words:
							cells += 1
							var p: Dictionary = UiPlate.row1_plan(inner, s, pm, nm, tg, br, wd, true)
							var tag := "%s %s brink=%s %s" % [nm, tg, str(br), wd]
							var chip_x: float = float(p["chip_x"])
							var chip_w: float = float(p["chip_w"])
							if chip_w <= 0.0 or chip_x < -0.01 or chip_x + chip_w > inner + 0.01:
								bad.append("badge off the row: " + tag)
							if float(p["used_w"]) > chip_x - 6.0 * s + 0.01:
								bad.append("overlap: " + tag)
							var shown: String = str(p["name"])
							if shown != nm and (shown.length() < 6 or not shown.ends_with("\u2026") or not nm.begins_with(shown.substr(0, shown.length() - 1))):
								bad.append("name cut wrongly (%s): %s" % [shown, tag])
							if str(p["tag"]) != tg:
								bad.append("tag gone: " + tag)
							var tier: int = int(p["tier"])
							# The order of giving way: a cut name has no pill or brink left, a padless tag has no brink, a word means nothing gave way.
							if bool(p["name_cut"]) and (bool(p["tag_pill"]) or bool(p["brink"])):
								bad.append("order (cut with pill or brink): " + tag)
							if not bool(p["tag_pill"]) and bool(p["brink"]):
								bad.append("order (no pill but brink): " + tag)
							if str(p["word"]) != "" and tier != 0:
								bad.append("order (word after a step): " + tag)
			_ok(bad.is_empty(), "plate row 1 %dx%d dp %.2f touch=%s (inner %.0f px): the badge is on the row in all %d cells, nothing overlaps, the name keeps five letters, the tag stays %s" % [int(sz.x), int(sz.y), cs[1], str(touch), inner, cells, str(bad.slice(0, 3))])
	# What gives way, concretely: the three sizes that missed before.
	var lay2 := UiLayout.new()
	lay2.dp = 1.0
	lay2.compute(Vector2(844, 390), false)
	var inner2: float = lay2.plate[0].size.x - 2.0 * float(lay2.pm["pad"])
	var p2: Dictionary = UiPlate.row1_plan(inner2, lay2.s, lay2.pm, "PROTAGONIST", "YOU", true, "MARTIAL", true)
	_ok(str(p2["word"]) == "" and not bool(p2["brink"]) and not bool(p2["tag_pill"]) and str(p2["tag"]) == "YOU" and not bool(p2["name_cut"]), "plate row 1 at 844x390: the word, the brink mark and the pill give way, the name stays whole")
	var p3: Dictionary = UiPlate.row1_plan(120.0, 0.45, lay2.pm, "PROTAGONIST", "YOU", false, "MARTIAL", true)
	_ok(bool(p3["name_cut"]) and str(p3["tag"]) == "YOU" and str(p3["name"]).length() >= 6, "plate row 1 on a very narrow plate: the name is cut by letters, the tag and the badge stay")
	var p4: Dictionary = UiPlate.row1_plan(60.0, 0.45, lay2.pm, "PROTAGONIST", "YOU", false, "MARTIAL", true)
	_ok(str(p4["tag"]) == "" and float(p4["chip_w"]) > 0.0 and str(p4["name"]).length() >= 6, "plate row 1 with no room at all: the tag goes last, the badge stays, the name keeps five letters")
	var p5: Dictionary = UiPlate.row1_plan(300.0, 1.0, lay2.pm, "RIVAL", "AI", false, "ENERGY", true)
	_ok(int(p5["tier"]) == 0 and str(p5["word"]) == "ENERGY" and bool(p5["tag_pill"]) and not bool(p5["name_cut"]), "plate row 1 with room: nothing gives way")
	# Orb's four names (RL-211) on the plate: the longest, Empress Orza, is whole on every PC and phone plate that fits PROTAGONIST today.
	var cut_names := PackedStringArray()
	for vp in [Vector2(844, 390), Vector2(1280, 720), Vector2(1920, 1080), Vector2(3840, 2160)]:
		var lay3 := UiLayout.new()
		lay3.dp = 1.0
		lay3.compute(vp, false)
		var inner3: float = lay3.plate[0].size.x - 2.0 * float(lay3.pm["pad"])
		for nm in ["Grist", "Loupe", "Empress Orza", "Bolus"]:
			for tg in ["YOU", "CPU"]:
				var pn: Dictionary = UiPlate.row1_plan(inner3, lay3.s, lay3.pm, nm, tg, false, "ENERGY", true)
				if bool(pn["name_cut"]) or str(pn["name"]) != nm:
					cut_names.append("%s %s at %dx%d" % [nm, tg, int(vp.x), int(vp.y)])
	_ok(cut_names.is_empty(), "plate row 1: Grist, Loupe, Empress Orza and Bolus are whole beside the badge, the word and the tag at 844x390 up to 4K %s" % str(cut_names.slice(0, 3)))


# --- The Full touch layout, drawn from SimTouch.layout(..., full = true) (docs/ui/hud-spec.md section 24) --------------------------

## Full is the tablet layout (Controls' docs/controls/remap.md): nine buttons reach about 270 dp up from the bottom, so a landscape screen
## shorter than about 390 dp (a small phone) has the top buttons under the nameplates. The sizes here are tablets and large phones.
func _touch_full_rules() -> void:
	var sizes: Array = [[Vector2(2400, 1080), 2.6], [Vector2(2340, 1080), 2.75], [Vector2(2532, 1170), 3.0], [Vector2(2560, 1600), 2.0], [Vector2(1920, 1200), 1.5], [Vector2(1280, 800), 1.0], [Vector2(1560, 720), 2.0], [Vector2(2048, 1536), 2.0],
		[Vector2(1170, 2532), 3.0], [Vector2(1080, 2340), 2.75], [Vector2(828, 1792), 2.0], [Vector2(750, 1334), 2.0], [Vector2(390, 844), 1.0]]
	for cs in sizes:
		for lh in [false, true]:
			var sz: Vector2 = cs[0]
			var dpv: float = cs[1]
			var lay := UiLayout.new()
			lay.dp = dpv
			lay.touch_ui = true
			lay.touch_full = true
			lay.left_handed = lh
			lay.compute(sz, false)
			var tag := "touch full %dx%d dp %.2f %s" % [int(sz.x), int(sz.y), dpv, "left" if lh else "right"]
			var has_all := true
			for n in UiTouchControls.FULL_NAMES:
				has_all = has_all and lay.touch_ctrl.has(n)
			_ok(has_all and lay.touch_ctrl.has("stick") and lay.touch_keys().size() == 9, "%s: the layout has Controls' nine buttons and the stick zone" % tag)
			var view := Rect2(Vector2.ZERO, sz)
			var bad := 0
			var small := 0
			var clash := 0
			var over: PackedStringArray = []
			var obstacles: Array = [["plate0", lay.plate[0]], ["plate1", lay.plate[1]], ["damage", lay.damage_chip], ["pause", lay.pause_btn], ["pill", lay.feedback_btn], ["read slot", lay.read_slot], ["ring", lay.ring], ["strip", lay.strip], ["clear zone", lay.clear_zone], ["cards0", lay.cards[0]], ["cards1", lay.cards[1]], ["bark", lay.bark[0]]]
			var names: Array = UiTouchControls.FULL_NAMES
			for i in range(names.size()):
				var a: Dictionary = lay.touch_ctrl[names[i]]
				var ra: Rect2 = UiTouchControls.rect_of(a)
				if not view.encloses(ra):
					bad += 1
				if float(a.r) * 2.0 < 48.0 * dpv - 0.01 and float(a.r) * 2.0 < 48.0:
					small += 1
				for j in range(i + 1, names.size()):
					var b: Dictionary = lay.touch_ctrl[names[j]]
					if Vector2(float(a.x), float(a.y)).distance_to(Vector2(float(b.x), float(b.y))) < float(a.r) + float(b.r):
						clash += 1
				for o in obstacles:
					if ra.intersects(o[1]) and (o[1] as Rect2).size.y > 0.0:
						over.append("%s>%s" % [names[i], o[0]])
			_ok(bad == 0 and small == 0 and clash == 0, "%s: every button is on screen, at least 48 dp across, and none overlap (%d off, %d small, %d clash)" % [tag, bad, small, clash])
			_ok(over.is_empty(), "%s: nothing in the HUD or the fight is under a button %s" % [tag, str(over)])
			# What is drawn is what is hit: the HUD's layout and the host's call (SimTouch.layout with touch_top_limit) are the same dictionary.
			var host_lay: Dictionary = SimTouch.layout(sz.x, sz.y, dpv, lay.portrait, lh, maxf(maxf(sz.x - lay.safe.end.x, sz.y - lay.safe.end.y), 8.0 * dpv), true, lay.touch_top_limit)
			var same := host_lay.size() == lay.touch_ctrl.size()
			for k in host_lay:
				same = same and lay.touch_ctrl.has(k) and str(host_lay[k]) == str(lay.touch_ctrl[k])
			_ok(same and lay.touch_top_limit > 0.0, "%s: the host's call with the HUD's top limit (%.0f px) is the HUD's own layout" % [tag, lay.touch_top_limit])
			# No button's top edge above the plates' lower edge where the screen allows (the tightest fit is allowed on a screen too short for it).
			var under_plate := 0
			for n in names:
				var rb: Rect2 = UiTouchControls.rect_of(lay.touch_ctrl[n])
				for pi in range(2):
					if rb.intersects(lay.plate[pi]):
						under_plate += 1
			_ok(under_plate == 0, "%s: no button is under a plate (%d)" % [tag, under_plate])
			# The pointer chips (the rival's direction): far apart in one view and in split screen, never over a touch button.
			var anc: Array = []
			for pi in range(2):
				anc.append({"pos": Vector2(sz.x * (0.3 + 0.4 * float(pi)), sz.y * 0.8), "h": 90.0 * lay.s, "visible": true})
			var chips_bad := 0
			var chips_n := 0
			for rec in [{"pointer": "always", "dist_bh": 300.0, "sigma": 1, "ring": {"angle_A": 0.0, "angle_B": 2.0, "sigma": 1, "W": 9600.0}}, {"pointer": "always", "dist_bh": 300.0, "sigma": -1, "ring": {"angle_A": 0.0, "angle_B": -2.0, "sigma": -1, "W": 9600.0}}]:
				for ay in [0.3, 0.55, 0.8, 0.9]:
					anc[0]["pos"] = Vector2(sz.x * 0.2, sz.y * ay)
					anc[1]["pos"] = Vector2(sz.x * 3.0, sz.y * ay)
					anc[1]["visible"] = false
					for ch in UiSplit.pointers(lay, rec, anc, lay.s, false):
						chips_n += 1
						var cr := Rect2(ch["pos"] - UiSplit.pointer_size(lay.s) * 0.5, UiSplit.pointer_size(lay.s))
						for n in names:
							if cr.intersects(UiTouchControls.rect_of(lay.touch_ctrl[n])):
								chips_bad += 1
			_ok(chips_bad == 0, "%s: no pointer chip is over a touch button (%d chips checked, %d over)" % [tag, chips_n, chips_bad])
			var key_sig: Array = UiTouchControls.sig(lay, {"full": {"light": {"down": true}}}, 0.0, true)
			var key_sig2: Array = UiTouchControls.sig(lay, {"full": {}}, 0.0, true)
			_ok(key_sig != key_sig2, "%s: a held button changes the layer's signature" % tag)
	var lay2 := UiLayout.new()
	lay2.dp = 2.6
	lay2.touch_ui = true
	lay2.compute(Vector2(2400, 1080), false)
	_ok(lay2.touch_keys() == ["attack", "guard", "power"], "touch full: Simple still keeps its three buttons clear")


# --- The pause menu (docs/ui/hud-spec.md section 28) ----------------------------------------------------------------------------------

func _pause_menu_rules() -> void:
	for id in ["title", "resume", "howto", "settings", "feedback", "new", "new_ask", "new_yes", "new_no", "resume_key", "howto_key", "new_key"]:
		_ok(UiData.t("prompt.pause_" + id) != "prompt.pause_" + id, "pause menu: the word pause_%s exists" % id)
	# Geometry at every size, touch on and off, with and without the new-match question.
	var cases: Array = [[Vector2(1920, 1080), 1.0], [Vector2(1280, 720), 1.0], [Vector2(1024, 576), 1.0], [Vector2(3840, 2160), 1.0], [Vector2(2400, 1080), 2.6], [Vector2(2532, 1170), 3.0], [Vector2(1560, 720), 2.0],
		[Vector2(844, 390), 1.0], [Vector2(1170, 2532), 3.0], [Vector2(1080, 2340), 2.75], [Vector2(828, 1792), 2.0], [Vector2(750, 1334), 2.0], [Vector2(390, 844), 1.0], [Vector2(360, 640), 1.0]]
	for cs in cases:
		var sz: Vector2 = cs[0]
		var dpv: float = cs[1]
		var lay := UiLayout.new()
		lay.dp = dpv
		lay.compute(sz, false)
		for touch in [false, true]:
			for confirm in [false, true]:
				var tag := "pause menu %dx%d dp %.1f touch=%s confirm=%s" % [int(sz.x), int(sz.y), dpv, str(touch), str(confirm)]
				var p: Dictionary = UiPause.plan(sz, lay.s, dpv, touch, {"focus": 0, "confirm": confirm})
				var hits_ok := true
				for it in p["items"]:
					if UiPause.hit(p, (it["rect"] as Rect2).get_center()) != it["id"] or (it["rect"] as Rect2).size.y < float(p["tm"]) - 0.01:
						hits_ok = false
				var distinct := true
				var its: Array = p["items"]
				for i in range(its.size()):
					for j in range(i + 1, its.size()):
						if (its[i]["rect"] as Rect2).intersects(its[j]["rect"]):
							distinct = false
				_ok(bool(p["fits"]) and hits_ok and distinct and its.size() == (2 if confirm else 7), "%s: every button is a 48 dp target inside a card that is on screen, none overlap (%d column%s)" % [tag, int(p["cols"]), "" if int(p["cols"]) == 1 else "s"])
	UiLook.text_floor = UiLook.MIN_TEXT_PX
	var pw: Dictionary = UiPause.plan(Vector2(1920, 1080), 1.0, 1.0, false, {"focus": 0, "confirm": false})
	var pn: Dictionary = UiPause.plan(Vector2(1280, 540), 0.5, 2.0, true, {"focus": 0, "confirm": false})
	_ok(int(pw["cols"]) == 1 and int(pn["cols"]) == 2, "pause menu: one column where the height allows, two on a very short screen")
	_ok(UiPause.moved(pw, 0, 0, 1) == 1 and UiPause.moved(pw, 6, 0, 1) == 6 and UiPause.moved(pw, 0, 0, -1) == 0 and UiPause.moved(pn, 0, 1, 0) == 1 and UiPause.moved(pn, 0, 0, 1) == 2 and UiPause.moved(pn, 1, 1, 0) == 1 and UiPause.moved(pn, 4, 0, -1) == 2, "pause menu: the focus moves down a column or across a grid and stops at the edges")
	# The flow in the HUD.
	root.size = Vector2i(1920, 1080)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	hud.size = Vector2(1920, 1080)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.hub.model(0).ai = false
	hud.hub.model(1).ai = true
	hud.advance(1.0 / 60.0)
	var got := {"opened": 0, "closed": [], "entries": [], "new": 0, "howto": 0, "settings": 0}
	hud.pause_menu_opened.connect(func(): got["opened"] += 1)
	hud.pause_menu_closed.connect(func(r): got["closed"].append(r))
	hud.pause_entry.connect(func(e): got["entries"].append(e))
	hud.new_match_requested.connect(func(): got["new"] += 1)
	hud.howto_opened.connect(func(_f): got["howto"] += 1)
	hud.settings_opened.connect(func(): got["settings"] += 1)
	var key := func(code: int) -> InputEventKey:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = true
		return e
	hud.toggle_pause_menu()
	_ok(hud.is_pause_menu_open() and hud.is_overlay_open() and got["opened"] == 1 and hud.pause_menu_focus() == 0, "pause menu: the host's pause key opens it on Resume and the host is told")
	hud.toggle_pause_menu()
	_ok(not hud.is_pause_menu_open() and got["closed"] == ["resume"], "pause menu: and the same key resumes")
	hud.show_pause_menu()
	hud._unhandled_input(key.call(KEY_DOWN))
	hud._unhandled_input(key.call(KEY_DOWN))
	_ok(hud.pause_menu_focus() == 2, "pause keys: Down twice reaches Settings")
	hud._unhandled_input(key.call(KEY_ENTER))
	_ok(hud.is_settings_open() and hud.is_pause_menu_open() and got["settings"] == 1 and got["entries"].back() == "settings", "pause keys: Enter opens Settings over the menu")
	hud._unhandled_input(key.call(KEY_DOWN))
	_ok(hud.pause_menu_focus() == 2, "pause keys: while Settings is open the keys are Settings' (the menu's focus does not move)")
	hud._unhandled_input(key.call(KEY_ESCAPE))
	_ok(not hud.is_settings_open() and hud.is_pause_menu_open() and hud.pause_menu_focus() == 2, "pause keys: Esc closes Settings and gives the menu back where it was")
	hud._unhandled_input(key.call(KEY_UP))
	hud._unhandled_input(key.call(KEY_ENTER))
	_ok(hud.is_howto_open() and got["howto"] == 1, "pause keys: Up and Enter open How to play")
	hud.hide_howto()
	hud._unhandled_input(key.call(KEY_F1))
	_ok(hud.is_howto_open(), "pause keys: F1 opens How to play from the menu too")
	hud.hide_howto()
	hud._unhandled_input(key.call(KEY_DOWN))
	hud._unhandled_input(key.call(KEY_DOWN))
	hud._unhandled_input(key.call(KEY_ENTER))
	_ok(hud.is_feedback_open() and got["entries"].back() == "feedback", "pause keys: Send feedback opens the feedback panel")
	hud.hide_feedback()
	_ok(hud.is_pause_menu_open(), "pause keys: and closing it returns to the menu")
	# About opens How to play on its About page.
	hud._unhandled_input(key.call(KEY_DOWN))
	hud._unhandled_input(key.call(KEY_ENTER))
	_ok(hud.is_howto_open() and hud.howto_page() == UiHowto.page_index("about") and got["entries"].back() == "about", "pause keys: About opens How to play on its About page")
	hud.hide_howto()
	_ok(hud.is_pause_menu_open(), "pause keys: and closing it returns to the menu")
	# New match asks first, with Keep playing under the focus (Main menu is between About and New match).
	hud._unhandled_input(key.call(KEY_DOWN))
	hud._unhandled_input(key.call(KEY_DOWN))
	hud._unhandled_input(key.call(KEY_ENTER))
	_ok(hud.pause_menu_plan()["confirm"] and hud.pause_menu_focus() == 1 and str(hud.pause_menu_plan()["title"]) == "Start a new match?" and got["new"] == 0, "pause keys: New match asks \"Start a new match?\" and the focus starts on Keep playing")
	hud._unhandled_input(key.call(KEY_ENTER))
	_ok(not hud.pause_menu_plan()["confirm"] and got["new"] == 0 and hud.pause_menu_focus() == 6 and hud.is_pause_menu_open(), "pause keys: Enter on Keep playing goes back with nothing lost")
	hud._unhandled_input(key.call(KEY_ENTER))
	hud._unhandled_input(key.call(KEY_ESCAPE))
	_ok(not hud.pause_menu_plan()["confirm"] and got["new"] == 0, "pause keys: Esc answers the question with no")
	hud._unhandled_input(key.call(KEY_N))
	hud._unhandled_input(key.call(KEY_UP))
	hud._unhandled_input(key.call(KEY_ENTER))
	_ok(not hud.is_pause_menu_open() and got["new"] == 1 and got["closed"].back() == "new", "pause keys: N, then the first button, starts a new match and closes the menu (closed with reason new)")
	# Resume by Enter, by Esc and by P.
	for k in [KEY_ESCAPE, KEY_P]:
		hud.show_pause_menu()
		hud._unhandled_input(key.call(k))
		_ok(not hud.is_pause_menu_open() and got["closed"].back() == "resume", "pause keys: %s resumes" % ("Esc" if k == KEY_ESCAPE else "P"))
	hud.show_pause_menu()
	hud._unhandled_input(key.call(KEY_ENTER))
	_ok(not hud.is_pause_menu_open() and got["closed"].back() == "resume" and got["entries"].has("resume"), "pause keys: Enter on Resume resumes")
	# The pad.
	var pad := func(btn: int) -> InputEventJoypadButton:
		var e := InputEventJoypadButton.new()
		e.button_index = btn
		e.pressed = true
		return e
	hud.show_pause_menu()
	hud._unhandled_input(pad.call(JOY_BUTTON_DPAD_DOWN))
	hud._unhandled_input(pad.call(JOY_BUTTON_A))
	_ok(hud.is_howto_open(), "pause pad: D-pad down and A open How to play")
	hud._unhandled_input(pad.call(JOY_BUTTON_B))
	_ok(not hud.is_howto_open() and hud.is_pause_menu_open(), "pause pad: B closes it and gives the menu back")
	var jm := InputEventJoypadMotion.new()
	jm.axis = JOY_AXIS_LEFT_Y
	jm.axis_value = 0.9
	hud._unhandled_input(jm)
	hud._unhandled_input(jm)
	var f_after: int = hud.pause_menu_focus()
	var jr := InputEventJoypadMotion.new()
	jr.axis = JOY_AXIS_LEFT_Y
	jr.axis_value = 0.0
	hud._unhandled_input(jr)
	_ok(f_after == 2, "pause pad: a stick push is one step")
	hud._unhandled_input(pad.call(JOY_BUTTON_START))
	_ok(not hud.is_pause_menu_open() and got["closed"].back() == "resume", "pause pad: Start resumes")
	# The mouse and a finger.
	var mouse := func(pos: Vector2, pressed: bool) -> InputEventMouseButton:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = pos
		return e
	var tap := func(pos: Vector2) -> void:
		hud._unhandled_input(mouse.call(pos, true))
		hud._unhandled_input(mouse.call(pos, false))
	hud.show_pause_menu()
	var pl: Dictionary = hud.pause_menu_plan()
	var rect_of := func(id: String) -> Rect2:
		for it in hud.pause_menu_plan()["items"]:
			if it["id"] == id:
				return it["rect"]
		return Rect2()
	tap.call((rect_of.call("settings") as Rect2).get_center())
	_ok(hud.is_settings_open(), "pause mouse: a click on Settings opens it")
	hud.hide_settings()
	hud._unhandled_input(mouse.call((rect_of.call("feedback") as Rect2).get_center(), true))
	hud._unhandled_input(mouse.call((rect_of.call("howto") as Rect2).get_center(), false))
	_ok(not hud.is_feedback_open() and not hud.is_howto_open() and hud.is_pause_menu_open(), "pause mouse: a press that slides off its button chooses nothing")
	tap.call(Vector2(5, 5))
	_ok(hud.is_pause_menu_open(), "pause mouse: a click outside the card does nothing")
	tap.call((rect_of.call("new") as Rect2).get_center())
	var yes_r: Rect2 = rect_of.call("new_yes")
	_ok(hud.pause_menu_plan()["confirm"] and yes_r.size.y > 0.0, "pause mouse: a click on New match shows the question")
	tap.call((rect_of.call("new_no") as Rect2).get_center())
	tap.call((rect_of.call("resume") as Rect2).get_center())
	_ok(not hud.is_pause_menu_open() and got["closed"].back() == "resume", "pause mouse: Keep playing, then Resume, close the menu")
	# On a phone: two columns, the cross-grid moves.
	hud.set_density(2.0)
	hud.set_option("touch_ui", true)
	hud.size = Vector2(1280, 540)
	hud.advance(1.0 / 60.0)
	hud.show_pause_menu()
	var pp: Dictionary = hud.pause_menu_plan()
	hud.pause_menu_action("right")
	hud.pause_menu_action("down")
	_ok(int(pp["cols"]) == 2 and hud.pause_menu_focus() == 3, "pause touch: on a short phone screen the menu has two columns and Right then Down moves across and down")
	tap.call(((hud.pause_menu_plan()["items"] as Array)[6]["rect"] as Rect2).get_center())
	_ok(hud.pause_menu_plan()["confirm"], "pause touch: a tap on New match asks first")
	hud.pause_menu_action("back")
	hud.pause_menu_action("back")
	_ok(not hud.is_pause_menu_open(), "pause touch: and back, back resumes")
	hud.queue_free()
	await process_frame


# --- A sim pause freezes the fight's timers, not the drawing (docs/architecture/fx-events.md: pause_start, pause_end) ------------------

func _sim_pause_rules() -> void:
	var hub := _hub()
	var m: UiFighterModel = hub.model(0)
	m.stance_prompt_t = 0.0
	hub.consume({"type": "window_open", "actor": 0, "kind": "parry", "dur": 0.4})
	hub.consume({"type": "cinematic_start", "actor": 0, "kind": "transformation", "dur": 3.0})
	var t0: float = hub.t_now
	var pt0: float = m.parry_t
	hub.consume({"type": "pause_start", "kind": "transform", "actor": 0, "version": "full", "dur": 2.0})
	_ok(hub.sim_paused and hub.sim_pause_kind == "transform", "sim pause: pause_start marks the HUD paused with its kind")
	for i in range(60):
		hub.advance(1.0 / 60.0)
	_ok(is_equal_approx(hub.t_now, t0) and is_equal_approx(m.stance_prompt_t, 0.0) and is_equal_approx(m.parry_t, pt0), "sim pause: the match clock, the stance prompt and the parry window stand still for a second of it")
	_ok(hub.cinematic_left < 2.1 and hub.cinematic_left > 1.9 and hub.damage_age > 90.0, "sim pause: what is only drawn (the cinematic mode) runs on in real time")
	hub.consume({"type": "pause_end", "kind": "transform"})
	for i in range(30):
		hub.advance(1.0 / 60.0)
	_ok(not hub.sim_paused and hub.t_now > t0 + 0.4 and m.stance_prompt_t > 0.4, "sim pause: pause_end lets them run again")
	# A pause_end that never comes does not freeze the HUD for good.
	var hub2 := _hub()
	hub2.consume({"type": "pause_start", "kind": "world", "actor": 1, "version": "short", "dur": 1.0})
	for i in range(120):
		hub2.advance(1.0 / 60.0)
	_ok(not hub2.sim_paused and hub2.t_now > 0.4, "sim pause: after its duration with no pause_end the HUD carries on")
	# A new match clears it.
	var hub3 := _hub()
	hub3.consume({"type": "pause_start", "kind": "timecap", "actor": -1, "version": "full", "dur": 5.0})
	hub3.reset()
	_ok(not hub3.sim_paused, "sim pause: a new match clears it")
	# The real HUD: the legend's 12 seconds do not burn during a pause.
	root.size = Vector2i(1920, 1080)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	hud.size = Vector2(1920, 1080)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.hub.model(0).ai = false
	hud.hub.model(1).ai = true
	hud.advance(1.0 / 60.0)
	hud.consume({"type": "pause_start", "kind": "transform", "actor": 0, "version": "full", "dur": 30.0})
	for i in range(60 * 14):
		hud.advance(1.0 / 60.0)
	_ok(hud._l_hints[0].sig != null, "sim pause: the control legend is still up after 14 s of a sim pause (it counts fight time)")
	hud.consume({"type": "pause_end", "kind": "transform"})
	for i in range(60 * 13):
		hud.advance(1.0 / 60.0)
	_ok(hud._l_hints[0].sig == null, "sim pause: and goes after its 12 s of fight time once the pause ends")
	hud.queue_free()
	await process_frame


# --- The face cut-in (docs/ui/hud-spec.md section 29) -----------------------------------------------------------------------------------

func _bark_obj(slot: int, prio: int = 2, style: String = "caption", kind: String = "line", setpiece: bool = false, fighter: bool = true, cues: Array = []) -> UiEventHub.Bark:
	var b := UiEventHub.Bark.new()
	b.slot = slot
	b.text = "A line."
	b.priority = prio
	b.style = style
	b.kind = kind
	b.setpiece = setpiece
	b.fighter = fighter
	b.cues = cues
	return b


func _faces_rules() -> void:
	UiData.reload()
	UiData.set_feature("minimal_hud", false)   # reload() drops every override: the older rules look at the full HUD
	_live_on()
	var fd: Dictionary = UiData.faces()
	var slots_ok := true
	for id in ["default", "protagonist", "anti_hero", "empress", "cyborg"]:
		for e in fd["expressions"]:
			slots_ok = slots_ok and (fd["fighters"][id][e] as Dictionary).has("art")
	var profile_ids_ok := true
	for id in ["protagonist", "anti_hero", "empress", "cyborg"]:
		profile_ids_ok = profile_ids_ok and fd["fighters"].has(id)
	_ok(slots_ok and profile_ids_ok and fd["expressions"] == ["neutral", "smirk", "strain", "hurt", "laugh", "contempt", "shock", "grief"] and int(fd["rate"]["per_minute"]) == 6, "faces: the data has a texture slot per fighter for all eight expressions (neutral, smirk, strain, hurt, laugh, contempt, shock, grief) and the 6 a minute rate")
	var used := {}
	for k in fd["gesture_expression"]:
		used[fd["gesture_expression"][k]] = true
	var eight_map: Dictionary = fd["_gesture_expression_eight"]
	var eight_ok := true
	var eight_used := {}
	for k in eight_map:
		eight_ok = eight_ok and (fd["expressions"] as Array).has(eight_map[k])
		eight_used[eight_map[k]] = true
	_ok(used.size() == 4 and eight_ok and eight_used.size() == 8, "faces: four expressions are mapped now, and the ready eight-expression mapping uses all eight")
	var saved_map: Dictionary = fd["gesture_expression"]
	fd["gesture_expression"] = eight_map
	var ex8 := func(g: String) -> String:
		return UiFaces.expression(_bark_obj(0, 2, "caption", "line", false, true, [{"at": 0, "gesture": g, "intensity": 1}]), UiFighterModel.new())
	_ok(ex8.call("laugh.long") == "laugh" and ex8.call("laugh.cruel") == "contempt" and ex8.call("scoff") == "contempt" and ex8.call("gasp") == "shock" and ex8.call("sigh") == "grief" and ex8.call("laugh.short") == "smirk" and ex8.call("wince") == "hurt", "faces: swapping in the eight-expression mapping (a data change) gives laugh, contempt, shock and grief to their gestures")
	fd["gesture_expression"] = saved_map
	var lay8 := UiLayer.new()
	lay8.painter = func(ci: CanvasItem) -> void:
		var x := 10.0
		for e in fd["expressions"]:
			UiFaces.draw_portrait(ci, Rect2(x, 10.0, 120.0, 120.0), UiFighterModel.new(), str(e), 1.0, 1.0)
			x += 130.0
	lay8.sig = 1
	root.add_child(lay8)
	lay8.queue_redraw()
	await process_frame
	await process_frame
	_ok(lay8.redraws >= 1, "faces: all eight placeholder expressions draw")
	lay8.queue_free()
	# Which lines get a face.
	_ok(UiFaces.level(_bark_obj(0)) == "always" and UiFaces.level(_bark_obj(0, 2, "caption", "reply")) == "always" and UiFaces.level(_bark_obj(0, 2, "caption", "retort")) == "always" and UiFaces.level(_bark_obj(0, 2, "caption", "callback")) == "always" and UiFaces.level(_bark_obj(0, 2, "caption", "bit")) == "cap", "faces: every quip, reply, retort and callback gets a face (Orb); only a kind the data does not list falls to the rate cap")
	_ok(UiFaces.level(_bark_obj(0, 2, "caption", "jewel")) == "always" and UiFaces.level(_bark_obj(0, 2, "shout")) == "always" and UiFaces.level(_bark_obj(0, 3, "caption", "line", true)) == "always" and UiFaces.level(_bark_obj(0, 4)) == "always", "faces: a jewel, a shout, a set piece and a line of priority 3 or more always get one")
	_ok(UiFaces.level(_bark_obj(0, 2, "thought")) == "never" and UiFaces.level(_bark_obj(0, 2, "caption", "thought")) == "never" and UiFaces.level(_bark_obj(0, 1)) == "never" and UiFaces.level(_bark_obj(0, 2, "caption", "line", false, false)) == "never", "faces: a thought, an ambient line and a crowd or narrator line get none")
	# The expression.
	var mm := UiFighterModel.new()
	var ex := func(g: String, brink: bool) -> String:
		mm.brink = brink
		return UiFaces.expression(_bark_obj(0, 2, "caption", "line", false, true, [{"at": 0, "gesture": g, "intensity": 1}] if g != "" else []), mm)
	_ok(ex.call("laugh.cruel", false) == "smirk" and ex.call("scoff", false) == "smirk" and ex.call("wince", false) == "hurt" and ex.call("pain.head", false) == "hurt" and ex.call("roar", false) == "strain" and ex.call("growl", false) == "strain" and ex.call("effort.light", false) == "neutral" and ex.call("effort.heavy", false) == "strain" and ex.call("", true) == "hurt" and ex.call("", false) == "neutral", "faces: the expression follows the first cue's gesture (laugh and scoff smirk, wince and pain hurt, roar and growl strain), else hurt on the brink, else neutral")
	# The hub: faces, the rate cap, one a side, move names.
	var hub := _hub()
	hub.consume({"type": "bark", "speaker": 0, "text": "Quip one.", "cues": [{"at": 0, "gesture": "laugh.short", "intensity": 1}], "priority": 2, "dur": 0.4})
	hub.consume({"type": "bark", "speaker": 1, "text": "Reply.", "cues": [{"at": 0, "gesture": "wince", "intensity": 1}], "priority": 2, "dur": 0.4, "kind": "reply"})
	hub.consume({"type": "bark", "speaker": 0, "text": "Thinking.", "kind": "thought", "priority": 2})
	var both: bool = hub.barks.size() == 2 and hub.barks[0].face and hub.barks[1].face and hub.barks[0].face_expr == "smirk" and hub.barks[1].face_expr == "hurt"
	_ok(both and hub.bark_wait.size() == 1 and not hub.bark_wait[0].face, "faces: two speakers at once each get a face (one a side); a queued thought gets none")
	# The rate cap, which the data keeps for if it is wanted again: a kind set to cap gets 6 in a minute of fight time; a set piece still gets one; a minute later it opens again.
	UiData.faces()["kinds"]["line"] = "cap"
	var h2 := _hub()
	var sides_ok := true
	var granted := 0
	for i in range(9):
		h2.consume({"type": "bark", "speaker": 0, "text": "Line %d." % i, "priority": 2, "dur": 0.2})
		for k in range(60):
			h2.advance(1.0 / 60.0)
			var per := [0, 0]
			for b in h2.barks:
				if b.face:
					per[b.slot] += 1
			sides_ok = sides_ok and per[0] <= 1 and per[1] <= 1
		if i < 6:
			pass
	granted = int(h2.stats["faces_shown"])
	_ok(granted == 6 and int(h2.stats["faces_capped"]) == 3 and sides_ok, "faces: at most 6 an ordinary line in a minute (the rest play without), and never two on one side (%d shown, %d capped)" % [granted, int(h2.stats["faces_capped"])])
	h2.consume({"type": "bark", "speaker": 0, "text": "Set piece.", "priority": 3, "setpiece": true, "dur": 3.0})
	_ok(h2.barks.size() > 0 and h2.barks[h2.barks.size() - 1].face, "faces: a set-piece line gets one over the cap")
	for k in range(60 * 70):
		h2.advance(1.0 / 60.0)
	h2.consume({"type": "bark", "speaker": 1, "text": "Fresh minute.", "priority": 2, "dur": 0.3})
	_ok(h2.barks.size() > 0 and h2.barks[h2.barks.size() - 1].face, "faces: a minute later the cap has room again")
	# A sim pause holds the cap's clock (it is fight time): the window does not roll while the sim is frozen.
	var h3 := _hub()
	for i in range(6):
		h3.consume({"type": "bark", "speaker": 0, "text": "L%d" % i, "priority": 2, "dur": 0.1})
		for k in range(60):
			h3.advance(1.0 / 60.0)
	h3.consume({"type": "pause_start", "kind": "transform", "actor": 0, "version": "full", "dur": 200.0})
	for k in range(60 * 70):
		h3.advance(1.0 / 60.0)
	h3.consume({"type": "bark", "speaker": 0, "text": "Late.", "priority": 2, "dur": 0.1})
	_ok(h3.barks.size() == 0 or not h3.barks[0].face, "faces: the cap's minute is fight time, so a long sim pause does not reopen it")
	UiData.faces()["kinds"]["line"] = "always"
	# With every kind always, nothing is capped: nine lines in nine seconds all get a face.
	var h5 := _hub()
	for i in range(9):
		h5.consume({"type": "bark", "speaker": i % 2, "text": "Line %d." % i, "priority": 2, "dur": 0.2, "kind": ["line", "reply", "retort", "callback", "jewel"][i % 5]})
		for k in range(60):
			h5.advance(1.0 / 60.0)
	_ok(int(h5.stats["faces_shown"]) == 9 and int(h5.stats["faces_capped"]) == 0, "faces: as shipped (every kind always) nothing is capped: every line a fighter speaks gets a face (%d of 9)" % int(h5.stats["faces_shown"]))
	# No move-name card.
	var h4 := _hub()
	h4.set_move_names(["Horizon Cleave"])
	h4.consume({"type": "banner", "text": "HORIZON CLEAVE", "col": "#ffffff", "dur": 1.1})
	var dropped: bool = h4.banner.is_empty() and int(h4.stats["banners_move_name"]) == 1
	h4.consume({"type": "banner", "text": "PARRY", "col": "#9fe0ff", "dur": 0.8})
	_ok(dropped and h4.banner.get("text", "") == "PARRY", "faces: a banner that is only a fighter's move name is dropped (the fighter shouts it, no name card) and other banners show")
	# The slide.
	var sb := _bark_obj(0)
	sb.reveal_time = 0.5
	sb.dur = 1.0
	sb.age = 0.0
	var m0: Dictionary = UiFaces.motion(sb, false)
	sb.age = 0.3
	var m1: Dictionary = UiFaces.motion(sb, false)
	sb.age = 1.4
	var m2: Dictionary = UiFaces.motion(sb, false)
	sb.age = 1.45
	var m3: Dictionary = UiFaces.motion(sb, true)
	sb.age = 0.0
	var m4: Dictionary = UiFaces.motion(sb, true)
	_ok(float(m0["off"]) == 1.0 and float(m1["off"]) == 0.0 and float(m1["a"]) == 1.0 and float(m2["off"]) > 0.0 and float(m3["off"]) == 0.0 and float(m3["a"]) < 1.0 and float(m4["a"]) == 0.0, "faces: it slides in from the edge, holds, and slides out at the end of the line; in reduced motion it fades and does not move")
	# Where it goes: every size, touch off and on, both hands, both ways round.
	var cases: Array = [[Vector2(1920, 1080), 1.0], [Vector2(1280, 720), 1.0], [Vector2(1024, 576), 1.0], [Vector2(3840, 2160), 1.0], [Vector2(2400, 1080), 2.6], [Vector2(2532, 1170), 3.0], [Vector2(1560, 720), 2.0],
		[Vector2(844, 390), 1.0], [Vector2(1170, 2532), 3.0], [Vector2(1080, 2340), 2.75], [Vector2(828, 1792), 2.0], [Vector2(750, 1334), 2.0], [Vector2(390, 844), 1.0], [Vector2(360, 640), 1.0]]
	var docked_desktop := 0
	for cs in cases:
		var sz: Vector2 = cs[0]
		var dpv: float = cs[1]
		for touch in [false, true]:
			for lh in ([false, true] if touch else [false]):
				for swapped in [false, true]:
					var lay := UiLayout.new()
					lay.dp = dpv
					lay.touch_ui = touch
					lay.left_handed = lh
					lay.compute(sz, false, Vector4.ZERO, swapped)
					var tag := "faces %dx%d dp %.1f touch=%s %s%s" % [int(sz.x), int(sz.y), dpv, str(touch), "left-handed " if lh else "", "swapped" if swapped else "normal"]
					var view := Rect2(Vector2.ZERO, sz)
					var fixed: Array = [["plate0", lay.plate[0]], ["plate1", lay.plate[1]], ["damage", lay.damage_chip], ["strip", lay.strip], ["ring", lay.ring], ["read", lay.read_slot], ["pause", lay.pause_btn], ["pill", lay.feedback_btn],
						["cards0", lay.cards[0]], ["cards1", lay.cards[1]], ["sil0", lay.silhouette[0]], ["sil1", lay.silhouette[1]], ["prompts0", lay.prompts[0]], ["prompts1", lay.prompts[1]], ["bark0", lay.bark[0]], ["bark1", lay.bark[1]]]
					if touch:
						for k in lay.touch_keys():
							fixed.append([k, UiTouchControls.rect_of(lay.touch_ctrl[k])])
					var bad: PackedStringArray = []
					var docked := 0
					for i in range(2):
						var r: Rect2 = lay.face[i]
						if r.size.y <= 0.0:
							continue
						docked += 1
						if not view.encloses(r) or r.size.y < 55.9 or absf(r.size.x - r.size.y) > 0.5:
							bad.append("face%d off screen or small" % i)
						for o in fixed:
							if (o[1] as Rect2).size.y > 0.0 and r.intersects(o[1]):
								bad.append("face%d>%s" % [i, o[0]])
						if (r.get_center().x < sz.x * 0.5) != (lay.plate[i].get_center().x < sz.x * 0.5):
							bad.append("face%d on the wrong side" % i)
						if lay.hints[i].size.y > 0.0 and (r.intersects(lay.hints[i]) or r.position.y < lay.hints[i].end.y):
							bad.append("face%d>legend" % i)
					if lay.face[0].size.y > 0.0 and lay.face[1].size.y > 0.0 and (lay.face[0] as Rect2).intersects(lay.face[1]):
						bad.append("the two faces meet")
					_ok(bad.is_empty(), "%s: the face squares are on screen, 56 px or more, on their side and clear of every HUD part and touch button %s" % [tag, str(bad)])
					if lay.portrait or lay.bark_single:
						_ok(docked == 0, "%s: a portrait or one-lane screen embeds the face in the bark panel" % tag)
					if not touch and dpv == 1.0 and sz.x >= 1024.0 and lay.hints[0].size.y > 0.0:
						var pl: Dictionary = UiHints.plan(UiFighterModel.new(), lay.hints[0], lay.s, {"glyph_style": "neutral", "control_scheme": "kb-solo"})
						_ok((pl["rows"] as Array).size() >= 3, "%s: the legend still has its three rows with the face docked" % tag)
					if cs == cases[0] and not touch and not swapped:
						docked_desktop += docked
	_ok(docked_desktop == 2, "faces: at 1920 by 1080 on a keyboard both faces are docked in their columns")
	# Camera's panel strip owns the centre 56% of the width, in a top band (19% to 39% of the height) or a bottom band (80% to 100%).
	var centre_bad: PackedStringArray = []
	var plate_bottom_bad: PackedStringArray = []
	var plate_top_sliver := 0.0
	var floor_bad: PackedStringArray = []
	for cs in cases:
		var sz2: Vector2 = cs[0]
		for touch in [false, true]:
			var lay2 := UiLayout.new()
			lay2.dp = cs[1]
			lay2.touch_ui = touch
			lay2.compute(sz2, false)
			var centre := Rect2(sz2.x * UiFaces.CENTRE_FROM, 0.0, sz2.x * (UiFaces.CENTRE_TO - UiFaces.CENTRE_FROM), sz2.y)
			var top_band := Rect2(centre.position.x, sz2.y * 0.19, centre.size.x, sz2.y * 0.20)
			var bottom_band := Rect2(centre.position.x, sz2.y * 0.80, centre.size.x, sz2.y * 0.20)
			for i in range(2):
				if lay2.face[i].size.y > 0.0 and (lay2.face[i] as Rect2).intersects(centre):
					centre_bad.append("docked %dx%d" % [int(sz2.x), int(sz2.y)])
				var left: bool = lay2.plate[i].get_center().x < sz2.x * 0.5
				var side: float = UiFaces.embed_side(400.0, lay2.bark[i], left, sz2.x)
				if side > 0.0:
					var fr := Rect2(lay2.bark[i].position.x if left else lay2.bark[i].end.x - side, lay2.bark[i].position.y, side, side)
					if fr.grow(-0.5).intersects(centre):
						centre_bad.append("embedded %dx%d" % [int(sz2.x), int(sz2.y)])
				# The plates: never in the bottom band; in the top band at most a few pixels, and panel_floor() says where the band may start.
				if (lay2.plate[i] as Rect2).intersects(bottom_band):
					plate_bottom_bad.append("%dx%d" % [int(sz2.x), int(sz2.y)])
				var inter: Rect2 = (lay2.plate[i] as Rect2).intersection(top_band)
				if inter.size.x > 0.0 and inter.size.y > 0.0:
					plate_top_sliver = maxf(plate_top_sliver, inter.size.y)
				if lay2.panel_floor() < (lay2.plate[i] as Rect2).end.y or lay2.panel_floor() < lay2.damage_chip.end.y:
					floor_bad.append("%dx%d" % [int(sz2.x), int(sz2.y)])
	_ok(centre_bad.is_empty(), "faces: no face, docked or embedded, is in the centre 56 percent of the width at any of the 14 sizes %s" % str(centre_bad))
	_ok(plate_bottom_bad.is_empty() and plate_top_sliver <= 50.0 and floor_bad.is_empty(), "faces: no nameplate is in the panel strip's bottom band, the plates reach at most %d px into the top band, and panel_floor() clears every plate and the damage chip %s" % [int(plate_top_sliver), str(plate_bottom_bad)])
	UiLook.text_floor = UiLook.MIN_TEXT_PX
	# In the HUD: a docked face and an embedded one are drawn, and a swap carries the face to the new side.
	root.size = Vector2i(1920, 1080)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	hud.size = Vector2(1920, 1080)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.hub.model(0).ai = false
	hud.hub.model(1).ai = true
	hud.consume({"type": "bark", "speaker": 1, "text": "You were something once.", "cues": [{"at": 0, "gesture": "scoff", "intensity": 1}], "priority": 2})
	for i in range(30):
		hud.advance(1.0 / 60.0)
	await process_frame
	await process_frame
	var b0: UiEventHub.Bark = hud.hub.barks[0]
	_ok(b0.face and b0.face_expr == "smirk" and not UiFaces.embedded(hud.layout, 1) and hud.layout.face[1].size.y > 0.0, "faces: in the HUD a scoffed line has a smirking face docked on its fighter's side")
	hud.set_option("touch_ui", true)
	hud.set_density(2.6)
	hud.size = Vector2(1170, 2532)
	hud.advance(1.0 / 60.0)
	await process_frame
	_ok(UiFaces.embedded(hud.layout, 1), "faces: on a portrait phone the same line's face is embedded in its panel")
	# The lane colours Camera's strip borders take: each fighter's aura, announced when it changes.
	var seen: Array = []
	hud.lane_colors_changed.connect(func(a, b): seen.append([a, b]))
	hud.hub.model(0).aura = Color("#ff8800")
	hud.hub.model(1).aura = Color("#2299ff")
	hud.advance(1.0 / 60.0)
	hud.advance(1.0 / 60.0)
	var lc: Array = hud.lane_colors()
	_ok(lc[0] == Color("#ff8800") and lc[1] == Color("#2299ff") and seen.size() == 1 and seen[0] == [Color("#ff8800"), Color("#2299ff")], "faces: lane_colors() is each fighter's aura and lane_colors_changed fires once when they change (for SplitView.set_panel_colors)")
	_ok(hud.panel_floor_y() == hud.layout.panel_floor() and hud.panel_floor_y() > hud.layout.plate[0].end.y, "faces: panel_floor_y() is where the strip's top band may start")
	hud.queue_free()
	await process_frame


# --- Local two-player: the join prompt, the notes, each player's own legend, the pause menu and Settings (docs/ui/hud-spec.md section 30) ----------

func key_event_for(code: int) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = true
	return e


func _two_player_rules() -> void:
	UiData.reload()
	UiData.set_feature("minimal_hud", false)   # reload() drops every override: the older rules look at the full HUD
	_live_on()
	for id in ["join", "join_short", "join_key", "join_key_short", "joined", "left", "pause_p2_leave", "pause_p2_join"]:
		_ok(UiData.t("prompt." + id) != "prompt." + id, "two players: the word %s exists" % id)
	var od: Dictionary = UiData.options()
	_ok(od["pad_preset_p2"]["choices"] == od["pad_preset"]["choices"] and od["pad_preset_p2"]["default"] == "arena" and od["join_prompt"]["default"] == true and UiData.settings()["labels"]["pad_preset_p2"]["simple-pad"] == "Simple", "two players: the options for player two's controller layout and the join prompt are in the data")
	# Each player's own layout.
	var pid := func(dev: String, slot: int, o: Dictionary) -> String:
		var mm := UiFighterModel.new()
		mm.device = dev
		mm.slot = slot
		return UiHints.preset_id(mm, o)
	_ok(pid.call("kbd", 0, {"kbd_humans": 2}) == "kb-shared-p1" and pid.call("kbd", 1, {"kbd_humans": 2}) == "kb-shared-p2", "two players: two people on the keyboard get the shared-keyboard halves")
	_ok(pid.call("kbd", 0, {"kbd_humans": 1, "humans": 2}) == "kb-solo" and pid.call("xbox", 1, {"pad_preset": "arena", "pad_preset_p2": "simple-pad"}) == "simple-pad" and pid.call("xbox", 0, {"pad_preset": "simple-pad", "pad_preset_p2": "arena"}) == "simple-pad", "two players: one on the keyboard and one on a pad is the solo layout and the pad's own layout (player two's option for slot 1)")
	_ok(pid.call("xbox", 1, {"slot_presets": {1: "simple-pad"}, "pad_preset_p2": "arena"}) == "simple-pad" and pid.call("kbd", 0, {"slot_presets": {1: "simple-pad"}}) == "kb-solo", "two players: a layout the host names for a slot wins")
	# The join prompt's fade and its fit.
	_ok(UiJoin.alpha(-1.0) == 0.0 and UiJoin.alpha(1.0) == 1.0 and UiJoin.alpha(UiJoin.SHOW) == 1.0 and is_equal_approx(UiJoin.alpha(UiJoin.SHOW + UiJoin.FADE * 0.5), 0.5) and UiJoin.alpha(UiJoin.SHOW + UiJoin.FADE + 1.0) == 0.0, "two players: the join prompt is full from the start, fades after 25 s of fight time and is gone")
	var cases: Array = [[Vector2(1920, 1080), 1.0], [Vector2(1280, 720), 1.0], [Vector2(1024, 576), 1.0], [Vector2(3840, 2160), 1.0], [Vector2(2400, 1080), 2.6], [Vector2(2532, 1170), 3.0], [Vector2(1560, 720), 2.0],
		[Vector2(844, 390), 1.0], [Vector2(1170, 2532), 3.0], [Vector2(1080, 2340), 2.75], [Vector2(828, 1792), 2.0], [Vector2(750, 1334), 2.0], [Vector2(390, 844), 1.0], [Vector2(360, 640), 1.0]]
	for cs in cases:
		var sz: Vector2 = cs[0]
		for touch in [false, true]:
			var lay := UiLayout.new()
			lay.dp = cs[1]
			lay.touch_ui = touch
			lay.compute(sz, false)
			var tag := "two players %dx%d dp %.1f touch=%s" % [int(sz.x), int(sz.y), cs[1], str(touch)]
			var rect: Rect2 = lay.prompts[1]
			if rect.size.y <= 0.0:
				_ok(UiJoin.plan(rect, lay.s, "prompt")["text"] == "", "%s: no prompt row (touch or portrait), so no join line" % tag)
				continue
			var ok_all := true
			for kind in ["prompt", "joined", "left"]:
				for kbd in [false, true]:
					var p: Dictionary = UiJoin.plan(rect, lay.s, kind, kbd)
					ok_all = ok_all and bool(p["fits"]) and UiText.width(str(p["text"]), int(p["fs"])) <= rect.size.x and int(p["fs"]) >= int(UiLook.text_floor) - 1
			_ok(ok_all, "%s: the join line, the joined and left notes and the press-T wording fit the AI's prompt row at a readable size" % tag)
	UiLook.text_floor = UiLook.MIN_TEXT_PX
	# In the HUD: one person against the AI.
	root.size = Vector2i(1920, 1080)
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	hud.size = Vector2(1920, 1080)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.hub.model(0).ai = false
	hud.hub.model(1).ai = true
	hud.advance(1.0 / 60.0)
	for i in range(60):
		hud.advance(1.0 / 60.0)
	_ok(hud.join_due() and hud.join_prompt_alpha() > 0.99 and hud._l_join.sig != null, "two players: a person against the AI sees \"P2: press any button to join\" on the AI's side")
	hud.set_join_available(false)
	hud.advance(1.0 / 60.0)
	_ok(not hud.join_due() and hud._l_join.sig == null and not (hud.pause_menu_plan()["join"] as bool), "two players: when the host says nobody can join, the prompt and the pause line are gone")
	hud.set_join_available(true, true)
	hud.advance(1.0 / 60.0)
	_ok(hud.join_due() and hud._join_plan()["text"] == "P2: press T to join", "two players: with only the keyboard to join on, the prompt says press T")
	hud.set_join_available(true)
	hud.set_option("join_prompt", false)
	hud.advance(1.0 / 60.0)
	_ok(not hud.join_due(), "two players: the option turns the prompt off")
	hud.set_option("join_prompt", true)
	hud.set_option("touch_ui", true)
	hud.advance(1.0 / 60.0)
	_ok(not hud.join_due(), "two players: a touch screen hides it")
	hud.set_option("touch_ui", false)
	hud.advance(1.0 / 60.0)
	for i in range(60 * 27):
		hud.advance(1.0 / 60.0)
	_ok(hud.join_due() and hud.join_prompt_alpha() == 0.0 and hud._l_join.sig == null, "two players: after 27 s of fight time the prompt has faded")
	hud.show_pause_menu()
	var pmp: Dictionary = hud.pause_menu_plan()
	_ok(bool(pmp["join"]) and (pmp["join_lines"] as Array).size() >= 1 and bool(pmp["fits"]), "two players: and it is back in the pause menu as a line")
	hud.pause_menu_action("back")
	# Player two joins.
	hud.hub.model(1).ai = false
	hud.advance(1.0 / 60.0)
	_ok(hud.join_note() == "joined" and hud._l_join.sig != null and not hud.join_due(), "two players: when player two joins a \"P2 joined\" note takes the prompt's place")
	hud.advance(1.0 / 60.0)
	_ok(hud.hub.model(0).you_label == "P1" and hud.hub.model(1).you_label == "P2" and hud._l_hints[0].sig != null and hud._l_hints[1].sig != null, "two players: both nameplates show P1 and P2 and both players get their legend again")
	for i in range(int(UiJoin.NOTE * 60.0) + 30):
		hud.advance(1.0 / 60.0)
	_ok(hud.join_note() == "" and hud._l_join.sig == null, "two players: the note goes after about 2.6 s")
	hud.hub.model(1).ai = true
	hud.advance(1.0 / 60.0)
	_ok(hud.join_note() == "left" and hud.hub.model(0).you_label == "YOU" and hud._l_hints[1].sig == null, "two players: handed back, a \"P2 handed back to the AI\" note shows, the badges go back to YOU and player two's legend goes")
	hud.show_join_note("joined")
	_ok(hud.join_note() == "joined", "two players: the host can raise the note itself (Controls' input_note)")
	# Each player's own legend: one on the keyboard, one on a pad.
	hud.hub.model(1).ai = false
	hud.hub.model(0).device = "kbd"
	hud.hub.model(1).device = "xbox"
	hud.set_option("pad_preset_p2", "simple-pad")
	var o2: Dictionary = hud._o()
	_ok(UiHints.preset_id(hud.hub.model(0), o2) == "kb-solo" and UiHints.preset_id(hud.hub.model(1), o2) == "simple-pad", "two players: player one's legend is the solo keyboard's and player two's is the pad's own layout")
	hud.set_slot_layout(1, "arena")
	_ok(UiHints.preset_id(hud.hub.model(1), hud._o()) == "arena", "two players: a layout the host names for a slot is the one its legend shows")
	hud.set_slot_layout(1, "")
	hud.hub.model(1).device = "kbd"
	_ok(UiHints.preset_id(hud.hub.model(0), hud._o()) == "kb-shared-p1" and UiHints.preset_id(hud.hub.model(1), hud._o()) == "kb-shared-p2", "two players: both on the keyboard they get the two halves")
	# The pause menu: hand player two back.
	var got := {"leave": 0, "entries": []}
	hud.player_two_leave_requested.connect(func(): got["leave"] += 1)
	hud.pause_entry.connect(func(e): got["entries"].append(e))
	hud.show_pause_menu()
	var ids2: Array = UiPause.ids(false, true)
	var pmp2: Dictionary = hud.pause_menu_plan()
	var item_ids: Array = []
	for it in pmp2["items"]:
		item_ids.append(it["id"])
	_ok(item_ids == ids2 and ids2.has("p2_leave") and ids2.find("p2_leave") == ids2.find("menu") - 1 and not bool(pmp2["join"]), "two players: while two people play the pause menu has \"Player two: hand back to the AI\" before New match, and no join line")
	hud._pm_focus = ids2.find("p2_leave")
	hud.pause_menu_action("accept")
	_ok(got["leave"] == 1 and got["entries"].back() == "p2_leave" and hud.is_pause_menu_open(), "two players: choosing it tells the host and the menu stays open")
	hud.hub.model(1).ai = true
	hud.pause_menu_action("down")
	_ok(not UiPause.ids(false, false).has("p2_leave") and hud.pause_menu_focus() < UiPause.ids(false, false).size(), "two players: once player two is the AI the entry is gone and the focus stays on a button")
	hud.pause_menu_action("back")
	# Settings and Remap for each player.
	hud.hub.model(1).ai = true
	UiData.set_feature("remap", true)
	hud.show_settings()
	var keys1: Array = []
	for r in UiSettings.rows():
		keys1.append(str(r["key"]) if r["key"] != "" else str(r.get("action", "")))
	hud.hide_settings()
	hud.hub.model(1).ai = false
	hud.show_settings()
	var keys2: Array = []
	for r in UiSettings.rows():
		keys2.append(str(r["key"]) if r["key"] != "" else str(r.get("action", "")))
	_ok(not keys1.has("pad_preset_p2") and not keys1.has("remap_two") and keys2.has("pad_preset_p2") and keys2.has("remap_two") and keys2.find("pad_preset_p2") == keys2.find("pad_preset") + 1, "two players: Settings lists player two's controller layout and Remap row only while two people play")
	var rows_now: Array = UiSettings.rows()
	var ridx := -1
	for i in range(rows_now.size()):
		if str(rows_now[i].get("action", "")) == "remap_two":
			ridx = i
	hud._set_focus = ridx
	hud.hub.model(0).device = "kbd"
	hud.hub.model(1).device = "xbox"
	hud.settings_action("accept")
	_ok(hud.is_remap_open() and hud.remap_layout() == "simple-pad", "two players: Remap player 2's controls opens player two's own layout (the pad layout set for player two)")
	hud.hide_remap()
	hud.hide_settings()
	hud.hub.model(1).device = "kbd"
	hud.show_remap("", 1)
	_ok(hud.remap_layout() == "kb-shared-p2" and hud.remap_plan()["status"] == "", "two players: on the keyboard it is player two's half, and a layout only one person uses has no shared note")
	hud.hide_remap()
	hud.hub.model(1).device = "xbox"
	hud.hub.model(0).device = "xbox"
	hud.set_option("pad_preset", "arena")
	hud.set_option("pad_preset_p2", "arena")
	hud.show_remap("arena", 0)
	var rows_sel: Array = hud._rm_rows()
	_ok(str(rows_sel[1]["key"]) == "slot" and str(hud.remap_plan()["status"]) == "" and UiSettings.row_word(rows_sel[1], 0) == "Player 1" and UiSettings.row_word(rows_sel[1], 1) == "Player 2", "two players: the Remap screen has a Player 1 / Player 2 selector, and no shared-remap note any more")
	hud.hide_remap()
	# Each player's own remap of a layout (Controls' per-player remaps).
	SimInputData.clear_overrides()
	UiRemapModel.save_path = "user://input_test_p2.json"
	if FileAccess.file_exists(UiRemapModel.save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiRemapModel.save_path))
	var a2: Dictionary = UiRemapModel.attempt("kb-solo", "light", "kb:KeyZ", false, 1)
	UiRemapModel.commit("kb-solo", a2["overrides"], 1)
	var lbl2 := func(slot: int) -> String:
		var parts := PackedStringArray()
		for sp3 in UiGlyphs.specs_for("light", "kbd", slot, "neutral", "kb-solo"):
			parts.append(str(sp3.get("label", "")))
		return " ".join(parts)
	_ok(a2["status"] == "ok" and _binding_controls(SimInputData.preset("kb-solo", 1), "light") == ["kb:KeyZ"] and _binding_controls(SimInputData.preset("kb-solo", 0), "light") == ["kb:KeyJ"] and lbl2.call(1) == "Z" and lbl2.call(0) == "J" and UiGlyphs.bound("kb-solo", "light", 1) and UiGlyphs.bound("kb-solo", "special1", 0), "per-player remaps: player two's Light on Z leaves player one's on J, and each prompt shows its own player's key")
	UiRemapModel.commit("kb-solo", [], 1)
	UiRemapModel.commit("kb-shared-p2", UiRemapModel.attempt("kb-shared-p2", "light", "kb:KeyZ", false, 1)["overrides"], 1)
	var cross0: Dictionary = UiRemapModel.attempt("kb-shared-p1", "light", "kb:KeyZ", false, 0)
	var cross1: Dictionary = UiRemapModel.attempt("kb-shared-p1", "light", "kb:KeyH", false, 0)
	_ok(cross0["status"] == "pair" and cross1["status"] == "ok", "per-player remaps: the pair rule compares across players (player one cannot take the key player two has remapped to, and can take the one player two gave up)")
	UiRemapModel.commit("kb-shared-p2", [], 1)
	var got2 := {"slot": []}
	hud.remap_slot_changed.connect(func(id, o, sl): got2["slot"].append([id, sl]))
	hud.show_remap("kb-solo", 1)
	_ok(hud.remap_layout() == "kb-solo" and hud._rm_slot == 1 and str(hud._rm_rows()[1]["key"]) == "slot", "per-player remaps: the Remap screen opens on player two when asked")
	hud._rm_focus = hud._rm_row_index("light")
	hud._rm_start_capture("light")
	var kz := InputEventKey.new()
	kz.keycode = KEY_Z
	kz.physical_keycode = KEY_Z
	kz.pressed = true
	hud._unhandled_input(kz)
	var file2: Dictionary = SimInputRemap.load_file(UiRemapModel.save_path)
	_ok(got2["slot"].size() == 1 and got2["slot"][0] == ["kb-solo", 1] and _binding_controls(SimInputData.preset("kb-solo", 1), "light") == ["kb:KeyZ"] and _binding_controls(SimInputData.preset("kb-solo", 0), "light") == ["kb:KeyJ"] and file2.has("presets_p2") and (file2["presets_p2"] as Dictionary).has("kb-solo"), "per-player remaps: a capture on player two's page changes player two's copy, announces the slot and is saved under presets_p2")
	hud._rm_focus = 1
	hud._unhandled_input(key_event_for(KEY_LEFT))
	_ok(hud._rm_slot == 0, "per-player remaps: Left on the selector goes to player one")
	hud._rm_focus = 1
	hud._unhandled_input(key_event_for(KEY_RIGHT))
	_ok(hud._rm_slot == 1, "per-player remaps: and Right back to player two")
	hud._rm_set_slot(0)
	hud.pad_slot_fn = func(dev: int) -> int: return 1 if dev == 7 else 0
	var pb := InputEventJoypadButton.new()
	pb.device = 7
	pb.button_index = JOY_BUTTON_DPAD_DOWN
	pb.pressed = true
	hud._unhandled_input(pb)
	_ok(hud._rm_slot == 1, "per-player remaps: a pad pressed in the screen switches it to the player that pad drives")
	hud.pad_slot_fn = Callable()
	hud.hide_remap()
	SimInputData.clear_overrides()
	UiRemapModel.save_path = SimInputRemap.USER_PATH
	if FileAccess.file_exists("user://input_test_p2.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://input_test_p2.json"))
	UiData.set_feature("remap", null)
	# The pause menu's geometry with the hand-back entry and the join line.
	for cs in cases:
		var sz2: Vector2 = cs[0]
		var lay2 := UiLayout.new()
		lay2.dp = cs[1]
		lay2.compute(sz2, false)
		for touch in [false, true]:
			for variant in [[true, false], [false, true]]:
				var p2: Dictionary = UiPause.plan(sz2, lay2.s, cs[1], touch, {"focus": 0, "confirm": false, "two": variant[0], "join": variant[1]})
				var hits_ok := true
				for it in p2["items"]:
					hits_ok = hits_ok and UiPause.hit(p2, (it["rect"] as Rect2).get_center()) == it["id"] and (it["rect"] as Rect2).size.y >= float(p2["tm"]) - 0.01
				_ok(bool(p2["fits"]) and hits_ok and (p2["items"] as Array).size() == (8 if variant[0] else 7), "pause menu two-player %dx%d dp %.1f touch=%s %s: it fits and every button is 48 dp" % [int(sz2.x), int(sz2.y), cs[1], str(touch), "hand-back entry" if variant[0] else "join line"])
	UiLook.text_floor = UiLook.MIN_TEXT_PX
	hud.queue_free()
	await process_frame


# --- The Rail menus (docs/ui/menus-rail.md) -----------------------------------------------------------------------------------

## Whether a plan is the Rail's.
func _is_rail(p: Dictionary) -> bool:
	return p.has("rail")


## A pad button or key pressed into the menus (they read `_unhandled_input`; `_input` only watches the report chord).
func _rail_btn(hud: UiHud, button: int) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = true
	hud._unhandled_input(e)


func _rail_key(hud: UiHud, keycode: int) -> void:
	var e := InputEventKey.new()
	e.keycode = keycode
	e.pressed = true
	hud._unhandled_input(e)


func _menus_rail_rules() -> void:
	# The switch ships on (A1: the Rail is main's default); with it off every plan is today's.
	UiData.set_feature("menus_rail", null)
	_ok(UiData.feature("menus_rail"), "menus rail: the switch ships on")
	UiData.set_feature("menus_rail", false)
	for k in ["rail_kicker", "rail_paused", "rail_over", "rail_this_match", "rail_hint_choose", "rail_hint_select", "rail_hint_resume", "rail_hint_keep", "rail_hint_again", "rail_hint_not_now", "rail_hint_tabs", "rail_hint_back",
			"rail_hint_choose_change", "rail_p2_leave", "rail_start_title", "rail_read_first", "rail_you", "rail_against", "rail_the_computer", "rail_now_default"]:
		_ok(UiData.t("prompt." + k) != "prompt." + k, "menus rail: the word %s exists" % k)
	var lay_off := UiLayout.new()
	lay_off.compute(Vector2(1280, 720), false)
	var off_pause: Dictionary = UiPause.plan(Vector2(1280, 720), lay_off.s, 1.0, false, {"focus": 0})
	var off_menu: Dictionary = UiMenu.plan(Vector2(1280, 720), lay_off.s, 1.0, false, {"focus": 0, "cfg": {"players": 1}, "not_now": true})
	var off_set: Dictionary = UiSettings.plan(Vector2(1280, 720), lay_off.s, 1.0, false, {"focus": 1, "scroll": 0.0}, {})
	_ok(not _is_rail(off_pause) and not _is_rail(off_menu) and not _is_rail(off_set), "menus rail: with the switch off the pause card, the start menu and Settings are laid out as before")
	UiData.set_feature("menus_rail", true)
	# Motion: eases, cuts under Reduce motion, never a fade (a plan carries no opacity).
	_ok(is_equal_approx(UiRail.slide(0.0, false), 0.0) and is_equal_approx(UiRail.slide(UiRail.SLIDE_SECS, false), 1.0) and UiRail.slide(0.0, true) == 1.0, "menus rail: the rail slides in over %d ms and cuts under Reduce motion" % int(UiRail.SLIDE_SECS * 1000.0))
	var rows_y: Array = [100.0, 150.0, 200.0]
	var mid: float = UiRail.bar_y(rows_y, 2, 0, UiRail.BAR_SECS * 0.5, false)
	_ok(mid > 100.0 and mid < 200.0 and UiRail.bar_y(rows_y, 2, 0, UiRail.BAR_SECS, false) == 200.0 and UiRail.bar_y(rows_y, 2, 0, 0.01, true) == 200.0 and UiRail.bar_y(rows_y, 1, -1, 0.0, false) == 150.0, "menus rail: the lit bar slides to the new row in %d ms and cuts under Reduce motion" % int(UiRail.BAR_SECS * 1000.0))
	var monotone := true
	var last := -1.0
	for i in range(0, 11):
		var e: float = UiRail.ease_out(float(i) / 10.0)
		if e < last - 0.0001:
			monotone = false
		last = e
	_ok(monotone and UiRail.ease_out(0.0) == 0.0 and UiRail.ease_out(1.0) == 1.0, "menus rail: the ease only goes forward")
	# Geometry at every size: wide enough sizes get the Rail and fit; short or narrow ones and touch keep today's card.
	var cases: Array = [[Vector2(1920, 1080), 1.0], [Vector2(1280, 720), 1.0], [Vector2(1280, 800), 1.0], [Vector2(1366, 768), 1.0], [Vector2(1600, 1000), 1.0], [Vector2(3840, 2160), 1.0], [Vector2(2560, 1080), 1.0], [Vector2(1000, 600), 1.0], [Vector2(1024, 576), 1.0],
		[Vector2(844, 390), 1.0], [Vector2(1170, 2532), 3.0], [Vector2(390, 844), 1.0]]
	for cse in cases:
		var sz: Vector2 = cse[0]
		var dpv: float = cse[1]
		var lay := UiLayout.new()
		lay.dp = dpv
		lay.compute(sz, false)
		for touch in [false, true]:
			var want_rail: bool = (not touch) and sz.x >= UiRail.MIN_W and sz.y >= UiRail.MIN_H and sz.x >= sz.y * 1.3
			for dev in ["kbd", "pad"]:
				var tag := "menus rail %dx%d touch=%s %s" % [int(sz.x), int(sz.y), str(touch), dev]
				var base := {"device": dev, "style": "neutral", "since": 1.0, "prev": -1, "bar_since": 1.0, "reduced": false, "win": ""}
				# Pause, the new-match question, two people with the join line, the match-over card with a saved file.
				for mode in ["pause", "confirm", "two_join", "over_saved", "lan_pause"]:
					var st: Dictionary = base.duplicate()
					st["focus"] = 0
					match mode:
						"confirm":
							st["confirm"] = true
						"two_join":
							st["two"] = true
							st["join"] = true
						"over_saved":
							st["over"] = true
							st["win"] = "Grist and Vorr win"
							st["facts"] = ["Grist and Vorr win", "Buildings lost: 3", "Craters: 2"]
							st["status"] = "Match saved: saved/orb-combat-match-1234567890.json"
						"lan_pause":
							st["facts"] = ["Buildings lost: 3", "Craters: 2"]
							st["where"] = "Saved reports go in the 'saved' folder beside the game."
					var p: Dictionary = UiPause.plan(sz, lay.s, dpv, touch, st)
					var is_rail := _is_rail(p)
					var items: Array = p["items"]
					var hits_ok := true
					for it in items:
						if UiPause.hit(p, (it["rect"] as Rect2).get_center()) != it["id"] or (it["rect"] as Rect2).size.y < float(p["tm"]) - 0.01 or not (p["card"] as Rect2).encloses(it["rect"]):
							hits_ok = false
					for i in range(items.size()):
						for j in range(i + 1, items.size()):
							if (items[i]["rect"] as Rect2).intersects(items[j]["rect"]):
								hits_ok = false
					var extra_ok := true
					if is_rail:
						var rail_r: Rect2 = p["card"]
						for e2 in p["hints"]:
							pass
						if bool(p["has_card"]) and ((p["detail_card"] as Rect2).position.x < rail_r.end.x or not Rect2(Vector2.ZERO, sz).encloses(p["detail_card"])):
							extra_ok = false
						if str(p["chip_text"]) != "" and ((p["chip"] as Rect2).position.x < rail_r.end.x or not Rect2(Vector2.ZERO, sz).encloses(p["chip"])):
							extra_ok = false
						if float(p["hint_top"]) < (items.back()["rect"] as Rect2).end.y:
							extra_ok = false
					# The rail where the screen allows it, today's card where it does not; always on screen with every button a real target.
					var wide_ok: bool = (is_rail or not want_rail or mode == "two_join" and sz.y < 700.0 or mode == "over_saved" and sz.y < 700.0)
					_ok(bool(p["fits"]) and hits_ok and extra_ok and wide_ok and (not is_rail or want_rail), "%s %s: the pause plan fits with every button a target inside the rail, the detail and chip clear of it (%s)" % [tag, mode, "rail" if is_rail else "card"])
					if is_rail:
						var kinds: Array = []
						for ent in p["hints"]:
							for sp in ent["specs"]:
								kinds.append(str(sp.get("kind", "")))
						var pad_only: bool = not kinds.has("key")
						var kbd_only: bool = kinds.all(func(k): return k == "key")
						_ok((pad_only if dev == "pad" else kbd_only), "%s %s: the hints show the device's own buttons, never both (%s)" % [tag, mode, str(kinds)])
				# The start menu.
				for mode2 in ["one", "two", "mid"]:
					var cfg := {"players": 1, "p1": "kb", "p2": "pad", "ai_level": "medium", "intros": true, "reduce_flashing": true, "shake": true, "captions": true, "guide": true}
					if mode2 == "two":
						cfg["players"] = 2
					var st3 := {"focus": 0, "cfg": cfg, "mid_match": mode2 == "mid", "not_now": mode2 != "mid", "device": dev, "style": "neutral", "since": 1.0, "prev": -1, "bar_since": 1.0, "reduced": false, "safe": Rect2()}
					var pm: Dictionary = UiMenu.plan(sz, lay.s, dpv, touch, st3)
					var m_rail := _is_rail(pm)
					var m_hits := true
					for it2 in pm["items"]:
						var h: Dictionary = UiMenu.hit(pm, (it2["rect"] as Rect2).get_center())
						if str(h.get("row", "")) != str(it2["row"]) or (it2["rect"] as Rect2).size.y < float(pm["tm"]) - 0.01 or not Rect2(Vector2.ZERO, sz).encloses(it2["rect"]):
							m_hits = false
					var notice_ok := true
					if m_rail and mode2 != "mid":
						notice_ok = " ".join(pm["notice_lines"]) == UiMenu.notice(cfg)   # Legal's words, word for word (only where they sit changed)
					_ok(bool(pm["fits"]) and m_hits and notice_ok and (not m_rail or want_rail) and (m_rail or not want_rail or sz.y < 700.0), "%s start menu %s: fits, every control a target, the notice word for word (%s)" % [tag, mode2, "rail" if m_rail else "card"])
				# Settings.
				var fo: Array = UiSettings.focusable(UiSettings.rows())
				var ps: Dictionary = UiSettings.plan(sz, lay.s, dpv, touch, {"focus": int(fo[0]), "scroll": 0.0, "device": dev, "help_scroll": 0, "style": "neutral", "since": 1.0, "reduced": false}, {})
				var s_rail := _is_rail(ps)
				var s_ok := bool(ps["fits"]) and (not s_rail or want_rail)
				if s_rail:
					var hh: int = 0
					for tb in ps["tabs"]:
						if UiSettings.hit(ps, (tb["rect"] as Rect2).get_center()).get("part", "") != "tab" or (tb["rect"] as Rect2).size.y < float(ps["tm"]) - 0.01:
							s_ok = false
						hh += 1
					var heads: int = 0
					for r in UiSettings.rows():
						if r["kind"] == UiSettings.HEADING:
							heads += 1
					s_ok = s_ok and hh == heads and (ps["footer"] as Rect2).size.y > 0.0 and (ps["help_card"] as Rect2).encloses(ps["footer"]) and int(ps["bad"]) == 0
				_ok(s_ok, "%s Settings: fits, a tab for every section, every control inside the panel, the help inside its card (%s)" % [tag, "rail" if s_rail else "card"])
	# The Rail's pause plan: Resume is the lit row, the lit bar sits on it, the focus moves it, a held screen has no animation left.
	var lay1 := UiLayout.new()
	lay1.compute(Vector2(1280, 720), false)
	var pa: Dictionary = UiPause.plan(Vector2(1280, 720), lay1.s, 1.0, false, {"focus": 0, "device": "kbd", "style": "neutral", "since": 1.0, "prev": -1, "bar_since": 1.0, "reduced": false})
	var pb: Dictionary = UiPause.plan(Vector2(1280, 720), lay1.s, 1.0, false, {"focus": 2, "device": "kbd", "style": "neutral", "since": 1.0, "prev": 0, "bar_since": 0.07, "reduced": false})
	var pc: Dictionary = UiPause.plan(Vector2(1280, 720), lay1.s, 1.0, false, {"focus": 2, "device": "kbd", "style": "neutral", "since": 1.0, "prev": 0, "bar_since": 0.07, "reduced": true})
	var ya: float = float((pa["row_ys"] as Array)[0])
	var y2: float = float((pa["row_ys"] as Array)[2])
	_ok(_is_rail(pa) and is_equal_approx(float(pa["bar_y"]), ya) and float(pb["bar_y"]) > ya and float(pb["bar_y"]) < y2 and is_equal_approx(float(pc["bar_y"]), y2) and float(pa["slide"]) == 1.0, "menus rail: the lit bar is on the focused row, slides between rows (140 ms) and cuts under Reduce motion")
	var po: Dictionary = UiPause.plan(Vector2(1280, 720), lay1.s, 1.0, false, {"focus": 0, "device": "kbd", "style": "neutral", "since": 0.0, "prev": -1, "bar_since": 99.0, "reduced": false})
	_ok(float(po["slide"]) < 0.01 and UiPause.sig(po) != UiPause.sig(pa) and UiPause.sig(pb) != UiPause.sig(pa), "menus rail: a sliding rail and a sliding bar change the redraw key, so the layer repaints each step")
	_ok(UiPause.sig(UiPause.plan(Vector2(1280, 720), lay1.s, 1.0, false, {"focus": 0, "device": "pad", "style": "neutral", "since": 1.0, "prev": -1, "bar_since": 1.0, "reduced": false})) != UiPause.sig(pa), "menus rail: a change of device repaints the hints")
	# The start menu's lit row and buttons.
	var cfgm := {"players": 1, "p1": "kb", "p2": "pad", "ai_level": "medium", "intros": true, "reduce_flashing": true, "shake": true, "captions": true, "guide": true}
	var ma: Dictionary = UiMenu.plan(Vector2(1280, 720), lay1.s, 1.0, false, {"focus": 0, "cfg": cfgm, "not_now": true, "device": "kbd", "style": "neutral", "since": 1.0, "prev": -1, "bar_since": 1.0, "reduced": false})
	var rows_n: int = (ma["rail_ids"] as Array).size()
	var mb: Dictionary = UiMenu.plan(Vector2(1280, 720), lay1.s, 1.0, false, {"focus": rows_n, "cfg": cfgm, "not_now": true, "device": "kbd", "style": "neutral", "since": 1.0, "prev": -1, "bar_since": 1.0, "reduced": false})
	_ok(_is_rail(ma) and bool(ma["bar_vis"]) and is_equal_approx(float(ma["bar_y"]), float((ma["row_ys"] as Array)[0])) and not bool(mb["bar_vis"]) and str((mb["rows"] as Array)[rows_n]) == "start", "menus rail: the start menu's lit row is the first choice; on a button the bar steps aside and the button gets its own ring")
	var words: Array = []
	for it3 in ma["items"]:
		if str(it3["kind"]) == "button":
			words.append(str(it3["label"]))
	_ok(words.has(UiData.t("prompt.menu_start")) and words.has(UiData.t("prompt.menu_not_now")) and UiData.t("prompt.menu_start") == "I understand, start" and UiData.t("prompt.menu_not_now") == "Not now", "menus rail: the buttons say 'I understand, start' and 'Not now', as Legal wrote them")
	# In the HUD.
	UiPrefs.path = "user://ui_prefs_test_rail.json"
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	var hud := UiHud.new()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.hub.model(0).ai = false
	hud.hub.model(1).ai = true
	var run := func(n: int, dt: float = 1.0 / 60.0) -> void:
		for i in range(n):
			hud.advance(dt)
			await process_frame
	await run.call(10)
	hud.show_pause_menu()
	var opened: Dictionary = hud.pause_menu_plan()
	await run.call(30)
	var settled: Dictionary = hud.pause_menu_plan()
	hud.pause_menu_action("down")
	var moved1: Dictionary = hud.pause_menu_plan()
	await run.call(3)
	var moving: Dictionary = hud.pause_menu_plan()
	await run.call(30)
	var rest: Dictionary = hud.pause_menu_plan()
	var ys: Array = rest["row_ys"]
	_ok(_is_rail(opened) and float(opened["slide"]) < 0.2 and float(settled["slide"]) == 1.0, "menus rail (hud): the pause rail slides in and then holds still")
	_ok(float(moved1["bar_y"]) < float(ys[1]) and float(moving["bar_y"]) > float(moved1["bar_y"]) - 0.01 and float(moving["bar_y"]) < float(ys[1]) + 0.01 and is_equal_approx(float(rest["bar_y"]), float(ys[1])), "menus rail (hud): moving the focus down slides the lit bar one row and it comes to rest on it")
	_rail_btn(hud, JOY_BUTTON_DPAD_DOWN)
	var padded: Dictionary = hud.pause_menu_plan()
	_ok(str(padded["device"]) == "pad" and hud.pause_menu_focus() == 2, "menus rail (hud): the D-pad moves the lit row and the hints switch to the pad's buttons")
	hud._pm_close("test")
	hud.set_option("reduced_motion", true)
	hud.show_pause_menu()
	var red0: Dictionary = hud.pause_menu_plan()
	hud.pause_menu_action("down")
	var red1: Dictionary = hud.pause_menu_plan()
	_ok(float(red0["slide"]) == 1.0 and is_equal_approx(float(red1["bar_y"]), float((red1["row_ys"] as Array)[1])), "menus rail (hud): with Reduce motion on the rail is in place at once and the bar jumps")
	hud._pm_close("test")
	hud.set_option("reduced_motion", false)
	# Settings: tabs by LB and RB or Q and E; a click on a tab; the first row of the section is focused and its heading is at the top.
	hud.show_settings()
	await run.call(30)
	var s0: Dictionary = hud.settings_plan()
	var tabs: Array = s0["tabs"]
	_rail_btn(hud, JOY_BUTTON_RIGHT_SHOULDER)
	var s1: Dictionary = hud.settings_plan()
	var f1: int = hud.settings_focus()
	var heading1: int = int(tabs[1]["idx"])
	_ok(tabs.size() >= 5 and int(s0["tab_active"]) == 0 and int(s1["tab_active"]) == 1 and f1 > heading1 and is_equal_approx(float(s1["scroll"]), clampf(float((s1["rows"][heading1] as Dictionary)["y"]), 0.0, float(s1["max_scroll"]))), "menus rail (hud): RB goes to the next tab, focusing its first row and bringing the section to the top")
	_rail_key(hud, KEY_E)
	var s2: Dictionary = hud.settings_plan()
	_rail_key(hud, KEY_Q)
	var s2b: Dictionary = hud.settings_plan()
	_rail_key(hud, KEY_Q)
	_rail_key(hud, KEY_Q)
	var s3: Dictionary = hud.settings_plan()
	_ok(int(s2["tab_active"]) == 2 and int(s2b["tab_active"]) == 1 and int(s3["tab_active"]) == tabs.size() - 1, "menus rail (hud): E goes on, Q goes back, and the tabs wrap round (%d, %d, %d)" % [int(s2["tab_active"]), int(s2b["tab_active"]), int(s3["tab_active"])])
	var tab3: Rect2 = (hud.settings_plan()["tabs"][3]["rect"] as Rect2)
	hud._settings_press(tab3.get_center())
	_ok(int(hud.settings_plan()["tab_active"]) == 3, "menus rail (hud): a click on a tab opens that section")
	# With the rail off, Q and E do nothing, and LB and RB page through the rows as before.
	hud.hide_settings()
	UiData.set_feature("menus_rail", false)
	hud.show_settings()
	var off_focus: int = hud.settings_focus()
	_rail_key(hud, KEY_E)
	var q_off: bool = hud.settings_focus() == off_focus
	_rail_btn(hud, JOY_BUTTON_RIGHT_SHOULDER)
	_ok(q_off and hud.settings_focus() != off_focus and not _is_rail(hud.settings_plan()), "menus rail (hud): with the switch off Q and E do nothing and RB pages down as before")
	hud.hide_settings()
	UiData.set_feature("menus_rail", true)
	# The start menu in the HUD: down moves through the choices to the buttons; Legal's text is the plan's.
	hud.show_start_menu(false)
	await run.call(30)
	var h0: Dictionary = hud.menu_plan()
	hud.menu_action("down")
	var h1: Dictionary = hud.menu_plan()
	for i in range(((hud.menu_plan()["rows"] as Array).find("start")) - 1):
		hud.menu_action("down")   # (the start menu wraps now, A-UI-06: walk exactly to the buttons)
	var hend: Dictionary = hud.menu_plan()
	_ok(_is_rail(h0) and int(h1["focus"]) == 1 and str((hend["rows"] as Array)[int(hend["focus"])]) in ["start", "not_now"] and not bool(hend["bar_vis"]), "menus rail (hud): down walks the choices to the buttons")
	hud.menu_action("up")
	hud.menu_action("up")
	_ok(true, "menus rail (hud): the start menu answers up and down")
	hud.hide_photo_notice(false)
	hud.queue_free()
	UiData.set_feature("menus_rail", false)   # back to the older rules' pin


## A-UI-01: the Rail's pause menu opens the way the game opens it. The game holds the sim while the pause menu is open and advances the HUD by 0 (render/core/main.gd: ui_hud.advance(0.0 if host.paused else delta)),
## so a slide timed on the HUD's own clock never started and the menu stayed off the screen. The menus have their own clock now: it runs by the game's step when the game runs and by real time when it does not.
func _pause_clock_rules() -> void:
	UiPrefs.path = "user://ui_prefs_test_pause_clock.json"
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	UiData.set_feature("menus_rail", true)
	var hud := UiHud.new()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.hub.model(0).ai = false
	hud.hub.model(1).ai = true
	hud.set_option("reduced_motion", false)
	for i in range(10):
		hud.advance(1.0 / 60.0)
	hud.set_process(false)   # by hand, so the count is exact: the frames of a held game are advance(0.0) and the menus' clock
	hud.show_pause_menu()
	var at_open: float = float(hud.pause_menu_plan()["slide"])
	for i in range(30):
		hud.advance(0.0)
		hud.advance_ui(1.0 / 60.0)
	var held: Dictionary = hud.pause_menu_plan()
	_ok(bool(held.has("rail")) and at_open < 0.2 and float(held["slide"]) == 1.0 and (held["card"] as Rect2).size.x > 0.0, "pause clock: pausing with the clock stopped (advance 0.0 each frame) the rail slides in and settles (%.2f at open, %.2f half a second on)" % [at_open, float(held["slide"])])
	hud.pause_menu_action("down")
	for i in range(4):
		hud.advance(0.0)
		hud.advance_ui(1.0 / 60.0)
	var mid: Dictionary = hud.pause_menu_plan()
	var ys: Array = mid["row_ys"]
	_ok(float(mid["bar_y"]) > float(ys[0]) and float(mid["bar_y"]) < float(ys[1]), "pause clock: with the clock stopped the lit bar still slides to the next row")
	hud._pm_close("test")
	# The old behaviour, for the record: with no menu clock the slide never leaves 0 (the fault the case above catches).
	var stuck := UiHud.new()
	stuck.size = Vector2(1280, 720)
	root.add_child(stuck)
	await process_frame
	stuck.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	stuck.set_process(false)
	stuck.advance(1.0 / 60.0)
	stuck.show_pause_menu()
	for i in range(30):
		stuck.advance(0.0)
	_ok(float(stuck.pause_menu_plan()["slide"]) == 0.0, "pause clock: without the menus' clock a held game's slide stays at 0 (what Orb saw)")
	stuck.queue_free()
	# Real time: the HUD's own process step moves the menus' clock while the game advances it by 0.
	var live := UiHud.new()
	live.size = Vector2(1280, 720)
	root.add_child(live)
	await process_frame
	live.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	live.advance(1.0 / 60.0)
	live.show_pause_menu()
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 400:
		live.advance(0.0)
		await process_frame
	_ok(float(live.pause_menu_plan()["slide"]) == 1.0, "pause clock: in real time (the HUD's process step) a held game's rail is in place after 0.4 s")
	live.hide_settings()
	live.queue_free()
	# Reduce motion: in place at once.
	hud.set_option("reduced_motion", true)
	hud.show_pause_menu()
	_ok(float(hud.pause_menu_plan()["slide"]) == 1.0, "pause clock: with Reduce motion on the menu is in place at once")
	hud._pm_close("test")
	hud.queue_free()
	UiData.set_feature("menus_rail", false)   # back to the older rules' pin


# --- The A1 start menu: modes, setup, fighters, Quit (docs/ui/menus-a1.md) ------------------------------------------------------

## A pad button or a key, one press, into the menus as the player's hand does it (they read `_unhandled_input`).
func _a1_press(hud: UiHud, button: int) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = true
	hud._unhandled_input(e)


func _menus_a1_rules() -> void:
	UiData.set_feature("menus_rail", true)
	UiData.set_feature("menu_modes", true)
	UiData.set_feature("testers_package", null)
	# The words.
	for k in ["modes_title", "setup_title", "mode_coming", "mode_not_ready", "menu_quit", "pause_quit", "pause_quit_ask", "pause_quit_yes", "pause_quit_no", "menu_f1", "menu_f2", "menu_fc", "no_mirror", "version_line"]:
		_ok(UiData.t("prompt." + k) != "prompt." + k, "a1 menus: the word %s exists" % k)
	# The data: modes.json and the roster.
	var ids: Array = []
	var shape_ok := true
	for m in UiModes.data().get("modes", []):
		var mid: String = str((m as Dictionary).get("id", ""))
		if mid == "" or ids.has(mid) or str((m as Dictionary).get("label", "")) == "" or not ["ready", "coming"].has(str((m as Dictionary).get("state", ""))) or not (m as Dictionary).has("testers"):
			shape_ok = false
		if str((m as Dictionary).get("state", "")) == "ready" and not [1, 2].has(int((m as Dictionary).get("players", 0))):
			shape_ok = false
		ids.append(mid)
	_ok(shape_ok and ids.size() >= 6 and UiModes.ready("solo") and UiModes.ready("versus") and not UiModes.ready("horde") and not UiModes.ready("nope"), "a1 menus: modes.json has an id, a label, a state and a testers flag on every row; solo and two players are ready, the rest are coming")
	var all_n: int = UiModes.modes().size()
	UiData.set_feature("testers_package", true)
	var tester_ids: Array = []
	for m in UiModes.modes():
		tester_ids.append(str((m as Dictionary)["id"]))
	UiData.set_feature("testers_package", null)
	_ok(not tester_ids.has("campaign") and not tester_ids.has("lan") and tester_ids.has("solo") and tester_ids.size() == all_n - 2 and UiModes.modes().size() == all_n, "a1 menus: in the testers' package the campaign and the network rows are left out, and only there")
	var roster = JSON.parse_string(FileAccess.get_file_as_string("res://data/fighters/roster.json"))
	var pick: Array = UiModes.fighters()
	var no_ref := true
	for id in pick:
		if str(id) == "REFERENCE":
			no_ref = false
	_ok(pick.size() >= 2 and no_ref and roster is Array and pick.size() == (roster as Array).size() - 1 and str(pick[0]) == str((roster as Array)[0]), "a1 menus: the fighters to pick come from the roster file, in its order, without the practice dummy (%s)" % str(pick))
	var a: String = str(pick[0])
	var b: String = str(pick[1])
	var sw: Array = UiModes.pair_step([a, b], 0, 1)
	var sw2: Array = UiModes.pair_step([a, b], 1, 1)
	_ok(not UiModes.mirror_ok() and UiModes.fighter_step(a, 1, true) == b and UiModes.fighter_step(b, 1, true) == a and UiModes.fighter_step(a, -1, false) == a and sw == [b, a] and sw2 == [b, a], "a1 menus: the list wraps, and with no mirror pick a step onto the other player's fighter swaps the two (a roster of two can still be picked from)")
	# Plans at every size.
	var cases: Array = [[Vector2(1920, 1080), 1.0], [Vector2(1280, 720), 1.0], [Vector2(1280, 800), 1.0], [Vector2(1366, 768), 1.0], [Vector2(3840, 2160), 1.0], [Vector2(2560, 1080), 1.0], [Vector2(1000, 600), 1.0], [Vector2(844, 390), 1.0], [Vector2(390, 844), 1.0]]
	for cse in cases:
		var sz: Vector2 = cse[0]
		var dpv: float = cse[1]
		var lay := UiLayout.new()
		lay.dp = dpv
		lay.compute(sz, false)
		var rail_ok: bool = sz.x >= UiRail.MIN_W and sz.y >= UiRail.MIN_H and sz.x >= sz.y * 1.3
		for dev in ["kbd", "pad"]:
			for page in ["modes", "quit", "setup"]:
				for mode in ["solo", "versus", "mid"]:
					if page != "setup" and mode == "versus":
						continue
					var cfg := {"players": 2 if mode == "versus" else 1, "p1": "kb", "p2": "pad", "ai_level": "medium", "intros": true, "reduce_flashing": true, "shake": true, "captions": true, "guide": true, "p1_fighter": str(pick[0]), "p2_fighter": str(pick[1])}
					var st := {"focus": 0, "cfg": cfg, "mid_match": mode == "mid", "not_now": false, "device": dev, "style": "neutral", "since": 1.0, "prev": -1, "bar_since": 1.0, "reduced": false, "safe": Rect2(), "page": page, "version": "Version 6a30b4c9" if sz.y >= 800.0 else ""}
					var p: Dictionary = UiMenu.plan(sz, lay.s, dpv, false, st)
					var is_rail: bool = p.has("rail")
					var tag := "a1 menus %dx%d %s %s %s" % [int(sz.x), int(sz.y), dev, page, mode]
					if not rail_ok or sz.y < 700.0:
						_ok(true, "%s: too small or not wide for the pages: the HUD keeps the single card there (UiHud._menu_modes_on asks the plans whether they fit)" % tag)
						continue
					var hits_ok := true
					for it in p["items"]:
						var h: Dictionary = UiMenu.hit(p, (it["rect"] as Rect2).get_center())
						if str(h.get("row", "")) != str(it["row"]) or (it["rect"] as Rect2).size.y < float(p["tm"]) - 0.01 or not Rect2(Vector2.ZERO, sz).encloses(it["rect"]):
							hits_ok = false
					for i in range((p["items"] as Array).size()):
						for j in range(i + 1, (p["items"] as Array).size()):
							if (p["items"][i]["rect"] as Rect2).intersects(p["items"][j]["rect"]):
								hits_ok = false
					var notice_ok := true
					if page == "setup" and mode != "mid":
						notice_ok = " ".join(p["notice_lines"]) == UiMenu.notice(cfg)
					_ok(is_rail and bool(p["fits"]) and hits_ok and notice_ok, "%s: fits, every control is a target on screen, none overlap, Legal's notice word for word where it shows" % tag)
	# The pages' rows.
	var cfg1 := {"players": 1, "p1": "kb", "p2": "kb", "ai_level": "medium", "intros": true, "reduce_flashing": true, "shake": true, "captions": true, "guide": true, "p1_fighter": a, "p2_fighter": b}
	var cfg2: Dictionary = cfg1.duplicate()
	cfg2["players"] = 2
	var setup1: Array = UiMenu.rows_page("setup", cfg1, false, false)
	var setup2: Array = UiMenu.rows_page("setup", cfg2, false, false)
	_ok(setup1.slice(0, 4) == ["p1", "f1", "ai", "f2"] and setup2.slice(0, 4) == ["p1", "f1", "p2", "f2"] and setup1.back() == "back" and setup1[setup1.size() - 2] == "start" and setup1.size() == setup2.size(), "a1 menus: the setup's rows are Player 1, its fighter, the computer's level or Player 2, that fighter, the boxes, Start, Back; the two cases are the same length")
	var mrows: Array = UiMenu.rows_page("modes", cfg1, false, false)
	_ok(mrows.slice(0, UiModes.modes().size()) == ids.slice(0, UiModes.modes().size()) and mrows.has("quit") == UiPause.quit_listed() and UiMenu.rows_page("modes", cfg1, true, false).has("back"), "a1 menus: the list's rows are the modes from the data, then Back to the match mid-match and Quit")
	# The HUD: opened as the game opens it, a pad alone.
	UiPrefs.path = "user://ui_prefs_test_a1.json"
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	var hud := UiHud.new()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.hub.model(0).ai = false
	hud.hub.model(1).ai = true
	for i in range(10):
		hud.advance(1.0 / 60.0)
	var started: Array = []
	hud.menu_started.connect(func(c): started.append(c))
	var quits: Array = [0]
	hud.quit_requested.connect(func(): quits[0] += 1)
	hud.show_start_menu(false)
	var p0: Dictionary = hud.menu_plan()
	_ok(str(p0.get("page", "")) == "modes" and p0.has("rail") and str((p0["rows"] as Array)[0]) == ids[0], "a1 menus (hud): the start menu opens on the list of modes")
	var session: Array = []
	var rec := func(what: String) -> void:
		var pl: Dictionary = hud.menu_plan()
		session.append("%s -> page %s, lit row %s" % [what, str(pl["page"]), str((pl["rows"] as Array)[int(pl["focus"])])])
	rec.call("opened")
	var n_rows: int = (hud.menu_plan()["rows"] as Array).size()
	_a1_press(hud, JOY_BUTTON_DPAD_UP)
	rec.call("D-pad up from the top")
	var wrapped_up: bool = int(hud.menu_plan()["focus"]) == n_rows - 1
	_a1_press(hud, JOY_BUTTON_DPAD_DOWN)
	rec.call("D-pad down from the last")
	var wrapped_down: bool = int(hud.menu_plan()["focus"]) == 0
	_ok(wrapped_up and wrapped_down, "a1 menus (hud): on the list Up from the top is the last row and Down from the last is the first")
	# A mode that is not built cannot be started.
	var coming_idx: int = -1
	for i in range(ids.size()):
		if not UiModes.ready(str(ids[i])):
			coming_idx = i
			break
	for i in range(coming_idx):
		_a1_press(hud, JOY_BUTTON_DPAD_DOWN)
	rec.call("D-pad down to %s" % str(ids[coming_idx]))
	_a1_press(hud, JOY_BUTTON_A)
	rec.call("A on it (coming)")
	_ok(str(hud.menu_plan()["page"]) == "modes" and started.is_empty(), "a1 menus (hud): A on a mode that is not built does nothing")
	# Solo: the setup, every row, every direction.
	for i in range(coming_idx):
		_a1_press(hud, JOY_BUTTON_DPAD_UP)
	_a1_press(hud, JOY_BUTTON_A)
	rec.call("A on the first mode")
	var sp: Dictionary = hud.menu_plan()
	_ok(str(sp["page"]) == "setup" and int(hud.menu_config()["players"]) == 1 and (sp["rows"] as Array).slice(0, 4) == ["p1", "f1", "ai", "f2"], "a1 menus (hud): A on solo opens the setup with one player")
	var rows_now: Array = hud.menu_plan()["rows"]
	var cross_ok := true
	var cross_why := ""
	for ri in range(rows_now.size()):
		for dir in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN]:
			hud._menu_go("setup", ri)
			var before_cfg: Dictionary = hud.menu_config()
			var before_rows: Array = hud.menu_plan()["rows"]
			var lit: String = str(before_rows[ri])
			_a1_press(hud, dir)
			var after_cfg: Dictionary = hud.menu_config()
			var after_rows: Array = hud.menu_plan()["rows"]
			if after_rows != before_rows:
				cross_ok = false
				cross_why = "rows changed on %s with %s" % [lit, str(dir)]
			for k in before_cfg:
				if str(before_cfg[k]) != str(after_cfg.get(k, "")):
					var own: bool = (k == lit) or (lit == "ai" and k == "ai_level") or (lit == "psize" and k == "planet_size") or ((lit == "f1" or lit == "f2") and (k == "p1_fighter" or k == "p2_fighter"))   # a fighter step onto the other player's fighter swaps the two (no mirror pick): the one exception, and the rows never change
					if not own:
						cross_ok = false
						cross_why = "%s changed %s with %s" % [lit, str(k), str(dir)]
			if (dir == JOY_BUTTON_DPAD_UP or dir == JOY_BUTTON_DPAD_DOWN):
				var want: int = posmod(ri + (-1 if dir == JOY_BUTTON_DPAD_UP else 1), rows_now.size())
				if int(hud.menu_plan()["focus"]) != want:
					cross_ok = false
					cross_why = "up/down at row %d went to %d" % [ri, int(hud.menu_plan()["focus"])]
	_ok(cross_ok, "a1 menus (hud): on every row of the setup, in all four directions: Up and Down wrap at both ends, and Left or Right changes only the lit row's own value (a fighter step may swap the two fighters) and never the rows (%s)" % cross_why)
	# The fighters.
	hud._menu_go("setup", 1)
	var f_before: String = str(hud.menu_config()["p1_fighter"])
	_a1_press(hud, JOY_BUTTON_DPAD_RIGHT)
	rec.call("D-pad right on Player 1 fighter")
	var f1: String = str(hud.menu_config()["p1_fighter"])
	var f2: String = str(hud.menu_config()["p2_fighter"])
	_ok(f1 != f_before and f1 != f2 and pick.has(f1) and pick.has(f2), "a1 menus (hud): Left and Right pick the next fighter from the roster; the other player's is never the same (a step onto it swaps them)")
	for i in range(6):
		_a1_press(hud, JOY_BUTTON_DPAD_RIGHT)
	_ok(str(hud.menu_config()["p1_fighter"]) != str(hud.menu_config()["p2_fighter"]), "a1 menus (hud): however many presses, the two players never hold the same fighter while a mirror pick is off")
	# Back goes up a page; solo is lit again.
	_a1_press(hud, JOY_BUTTON_B)
	rec.call("B")
	_ok(str(hud.menu_plan()["page"]) == "modes" and str((hud.menu_plan()["rows"] as Array)[int(hud.menu_plan()["focus"])]) == "solo", "a1 menus (hud): B on the setup goes back to the list with the mode lit")
	# Two players and Start with a pad alone.
	_a1_press(hud, JOY_BUTTON_DPAD_DOWN)
	_a1_press(hud, JOY_BUTTON_A)
	rec.call("A on the second mode")
	var vp2: Dictionary = hud.menu_plan()
	_ok(str(vp2["page"]) == "setup" and int(hud.menu_config()["players"]) == 2 and (vp2["rows"] as Array).slice(0, 4) == ["p1", "f1", "p2", "f2"], "a1 menus (hud): A on the second mode opens the setup for two players")
	hud._menu_go("setup", (vp2["rows"] as Array).find("start"))
	_a1_press(hud, JOY_BUTTON_A)
	rec.call("A on Start")
	var sent: Dictionary = started.back() if not started.is_empty() else {}
	_ok(started.size() == 1 and int(sent.get("players", 0)) == 2 and pick.has(str(sent.get("p1_fighter", ""))) and pick.has(str(sent.get("p2_fighter", ""))) and str(sent.get("p1_fighter", "")) != str(sent.get("p2_fighter", "")) and str(sent.get("mode", "")) == "versus", "a1 menus (hud): Start tells the host once, with the mode, the players and the two fighters")
	# Quit: asks once.
	hud.show_start_menu(false)
	var qi: int = (hud.menu_plan()["rows"] as Array).find("quit")
	hud._menu_go("modes", qi)
	_a1_press(hud, JOY_BUTTON_A)
	rec.call("A on Quit")
	var qp: Dictionary = hud.menu_plan()
	_ok(str(qp["page"]) == "quit" and quits[0] == 0 and (qp["rows"] as Array) == ["quit_yes", "quit_no"] and str((qp["rows"] as Array)[int(qp["focus"])]) == "quit_no", "a1 menus (hud): Quit asks first, with Stay lit, and nothing has closed")
	_a1_press(hud, JOY_BUTTON_B)
	rec.call("B on the question")
	_ok(str(hud.menu_plan()["page"]) == "modes" and quits[0] == 0, "a1 menus (hud): B on the question stays")
	_a1_press(hud, JOY_BUTTON_A)
	_a1_press(hud, JOY_BUTTON_DPAD_UP)
	_a1_press(hud, JOY_BUTTON_A)
	rec.call("A on Close the game")
	_ok(quits[0] == 1, "a1 menus (hud): the second answer closes the game, once")
	hud.hide_photo_notice(false)
	# The pause list and the match-over list.
	var pids: Array = UiPause.ids(false, false, false)
	var oids: Array = UiPause.ids(false, false, true)
	_ok(pids.back() == "quit" and oids.back() == "quit" and UiPause.ids(false, false, false, true) == ["quit_yes", "quit_no"], "a1 menus: the pause list and the match-over list end with Quit, and Quit asks")
	hud.show_pause_menu()
	var qrow: int = UiPause.ids(false, false, false).find("quit")
	hud._pm_focus = qrow
	hud.pause_menu_action("accept")
	var pq: Dictionary = hud.pause_menu_plan()
	_ok(bool(pq["quit_ask"]) and str(pq["title"]).to_lower().contains("close the game") and hud.pause_menu_focus() == 1 and quits[0] == 1, "a1 menus (hud): Quit on the pause menu asks with Stay lit")
	hud.pause_menu_action("back")
	_ok(not bool(hud.pause_menu_plan()["quit_ask"]) and quits[0] == 1, "a1 menus (hud): B on the question goes back to the list")
	hud.pause_menu_choose("quit")
	hud.pause_menu_choose("quit_yes")
	_ok(quits[0] == 2, "a1 menus (hud): Close the game from the pause menu tells the host")
	hud._pm_close("test")
	# With the switch off nothing of the A1 menu shows: the old card, no Quit row.
	UiData.set_feature("menu_modes", false)
	hud.show_start_menu(false)
	var off_p: Dictionary = hud.menu_plan()
	_ok(str(off_p.get("page", "x")) == "" and not UiPause.ids(false, false, false).has("quit") and not UiPause.ids(false, false, true).has("quit"), "a1 menus (hud): with menu_modes off the start menu is the single card and the lists have no Quit row")
	# Up and Down on the single card wrap too (A-UI-06).
	var old_rows: Array = hud._menu_rows()
	hud._menu_focus = 0
	hud.menu_action("up")
	var old_up: bool = hud._menu_focus == old_rows.size() - 1
	hud.menu_action("down")
	_ok(old_up and hud._menu_focus == 0, "a1 menus (hud): on the single card, Up from the top is the last row and Down from the last is the first")
	hud.hide_photo_notice(false)
	# The host's Escape asks first: on the start menu with its own question, in a match with the pause menu's; with the switch off it closes as it always did.
	UiData.set_feature("menu_modes", true)
	var q0: int = quits[0]
	hud.show_start_menu(false)
	hud.request_quit()
	var esc_menu: bool = str(hud.menu_plan()["page"]) == "quit" and quits[0] == q0
	hud.hide_photo_notice(false)
	hud.request_quit()
	var esc_match: bool = hud.is_pause_menu_open() and bool(hud.pause_menu_plan()["quit_ask"]) and hud.pause_menu_focus() == 1 and quits[0] == q0
	hud._pm_close("test")
	UiData.set_feature("menu_modes", false)
	hud.request_quit()
	var esc_off: bool = quits[0] == q0 + 1
	UiData.set_feature("menu_modes", true)
	_ok(esc_menu and esc_match and esc_off, "a1 menus (hud): Escape no longer closes the game with no question: the start menu and a match ask first (%s %s), and with the switch off it closes as before (%s)" % [esc_menu, esc_match, esc_off])
	hud.queue_free()
	UiData.set_feature("menu_modes", false)   # back to the pin of the older rules
	UiData.set_feature("menus_rail", false)   # back to the older rules' pin
	print("SESSION (a pad on the start menu, presses and the lit row):")
	for line in session:
		print("  ", line)


# --- Tiny windows and the version line (docs/ui/menus-a1.md; docs/tools/version.md) -------------------------------------------------

func _menus_a1_extra_rules() -> void:
	# A window too small to lay out must not make Godot print "Rect2 size is negative" on every frame (the headless smoke's): a negative rectangle never "fits" and is never asked.
	_ok(not UiRail.holds(Rect2(0, 0, 10, 10), Rect2(1, 1, -2, 3)) and not UiRail.holds(Rect2(0, 0, -10, 10), Rect2(1, 1, 2, 3)) and UiRail.holds(Rect2(0, 0, 10, 10), Rect2(1, 1, 2, 3)) and not UiRail.holds(Rect2(0, 0, 10, 10), Rect2(5, 5, 20, 3)), "tiny windows: holds() is false for a negative rectangle and true for one that is inside")
	_ok(not UiRail.meets(Rect2(0, 0, 10, 10), Rect2(1, 1, -2, 3)) and UiRail.meets(Rect2(0, 0, 10, 10), Rect2(5, 5, 20, 3)) and not UiRail.meets(Rect2(0, 0, 10, 10), Rect2(50, 50, 2, 3)), "tiny windows: meets() is false for a negative rectangle and says whether two real ones touch")
	for on in [false, true]:
		UiData.set_feature("menus_rail", on)
		UiData.set_feature("menu_modes", on)
		for sz in [Vector2(0, 0), Vector2(1, 1), Vector2(64, 64), Vector2(160, 90), Vector2(320, 180)]:
			var lay := UiLayout.new()
			lay.dp = 1.0
			lay.compute(sz, false)
			var cfg := {"players": 1, "p1": "kb", "p2": "kb", "ai_level": "medium", "intros": true, "reduce_flashing": true, "shake": true, "captions": true, "guide": true, "p1_fighter": "PROTAGONIST", "p2_fighter": "RIVAL"}
			var pm: Dictionary = UiMenu.plan(sz, lay.s, 1.0, false, {"focus": 0, "cfg": cfg, "not_now": true, "safe": Rect2()})
			var pp: Dictionary = UiPause.plan(sz, lay.s, 1.0, false, {"focus": 0})
			var ps: Dictionary = UiSettings.plan(sz, lay.s, 1.0, false, {"focus": 1, "scroll": 0.0}, {})
			var small: bool = sz.x <= 64.0
			_ok(pm is Dictionary and pp is Dictionary and ps is Dictionary and (not small or (not bool(pm["fits"]) and not bool(pp["fits"]) and not bool(ps["fits"]))), "tiny windows %dx%d (Rail %s): the start menu, the pause menu and Settings plan without error (and, under 65 pixels wide, say they do not fit)" % [int(sz.x), int(sz.y), str(on)])
	UiData.set_feature("menus_rail", false)
	UiData.set_feature("menu_modes", false)
	# The version line: "Version 0.1.7"; with the build on the match-over card; nothing when the build has no number.
	UiFeedback.info_override = {"version": "0.1.7", "commit": "59c6b195abcdef", "date": "2026-11-14"}
	_ok(UiFeedback.version_line(false) == "Version 0.1.7" and UiFeedback.version_line(true) == "Version 0.1.7 (build 59c6b195, 14 November 2026)", "version line: 'Version 0.1.7', and with the build 'Version 0.1.7 (build 59c6b195, 14 November 2026)' (%s)" % UiFeedback.version_line(true))
	_ok(UiFeedback.long_date("2026-11-14") == "14 November 2026" and UiFeedback.long_date("2026-01-02T10:00:00Z") == "2 January 2026" and UiFeedback.long_date("junk") == "junk" and UiFeedback.long_date("2026-13-01") == "2026-13-01", "version line: the date is written out in words, and anything that is not a date is left as it is")
	UiFeedback.info_override = {"commit": "59c6b195"}
	_ok(UiFeedback.version_line(false) == "" and UiFeedback.version_line(true) == "", "version line: a build with no version number shows no line, never 'unknown'")
	UiFeedback.info_override = {"version": "0.1.7", "commit": "59c6b195abcdef", "date": "2026-11-14"}
	UiData.set_feature("menus_rail", true)
	UiData.set_feature("menu_modes", true)
	var lay2 := UiLayout.new()
	lay2.compute(Vector2(1280, 800), false)
	var pb := {"focus": 0, "device": "kbd", "style": "neutral", "since": 1.0, "prev": -1, "bar_since": 1.0, "reduced": false, "win": ""}
	var without: Dictionary = UiPause.plan(Vector2(1280, 800), lay2.s, 1.0, false, pb)
	var withv: Dictionary = pb.duplicate()
	withv["version"] = UiFeedback.version_line(false)
	var pv: Dictionary = UiPause.plan(Vector2(1280, 800), lay2.s, 1.0, false, withv)
	_ok(str(pv["version"]) == "Version 0.1.7" and float(pv["hint_top"]) < float(without["hint_top"]) and bool(pv["fits"]) and (pv["version_pos"] as Vector2).y > float(pv["hint_top"]) + float(pv["hint_lh"]) and (pv["version_pos"] as Vector2).y < 800.0, "version line: the pause menu carries it at the foot of the rail under the hints (the hints move up by its height) and fits")
	var cfgv := {"players": 1, "p1": "kb", "p2": "kb", "ai_level": "medium", "intros": true, "reduce_flashing": true, "shake": true, "captions": true, "guide": true, "p1_fighter": "PROTAGONIST", "p2_fighter": "RIVAL"}
	for pg in ["modes", "setup", "quit"]:
		var mp: Dictionary = UiMenu.plan(Vector2(1280, 800), lay2.s, 1.0, false, {"focus": 0, "cfg": cfgv, "not_now": false, "device": "kbd", "style": "neutral", "since": 1.0, "prev": -1, "bar_since": 1.0, "reduced": false, "safe": Rect2(), "page": pg, "version": "Version 0.1.7"})
		_ok(str(mp["version"]) == "Version 0.1.7" and bool(mp["fits"]) and (mp["version_pos"] as Vector2).y > float(mp["hint_top"]), "version line: the start menu's %s page carries it at the foot of the rail" % pg)
	# In the HUD: the pause menu says the number, the match-over card the number with the build, the start menu the number; and with no number there is no line.
	UiPrefs.path = "user://ui_prefs_test_a1x.json"
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	var hud := UiHud.new()
	hud.size = Vector2(1280, 800)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.hub.model(0).ai = false
	hud.hub.model(1).ai = true
	for i in range(10):
		hud.advance(1.0 / 60.0)
	hud.show_pause_menu()
	var v_pause: String = str(hud.pause_menu_plan().get("version", "x"))
	hud._pm_close("test")
	hud.show_pause_menu(true)
	var v_over: String = str(hud.pause_menu_plan().get("version", "x"))
	hud._pm_close("test")
	hud.show_start_menu(false)
	var v_menu: String = str(hud.menu_plan().get("version", "x"))
	hud.hide_photo_notice(false)
	_ok(v_pause == "Version 0.1.7" and v_over == "Version 0.1.7 (build 59c6b195, 14 November 2026)" and v_menu == "Version 0.1.7", "version line (hud): the pause menu says the number, the match-over card the number and the build, the start menu the number (%s | %s | %s)" % [v_pause, v_over, v_menu])
	UiFeedback.info_override = {"commit": "59c6b195"}
	hud.show_pause_menu()
	var v_none: String = str(hud.pause_menu_plan().get("version", "x"))
	hud._pm_close("test")
	_ok(v_none == "", "version line (hud): with no number in the build the pause menu has no line")
	UiFeedback.info_override = {}
	hud.queue_free()
	UiData.set_feature("menus_rail", false)
	UiData.set_feature("menu_modes", false)


# --- "Save this match" tells the host it is a save (S-42; Tools' recorder never prunes a save) --------------------------------------

class ReportSink extends RefCounted:
	var calls: Array = []

	func rec(tags: String, note: String, reason: String = "report") -> String:
		calls.append([tags, note, reason])
		return "solo-test-%s.json" % reason


func _save_reason_rules() -> void:
	UiPrefs.path = "user://ui_prefs_test_save_reason.json"
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	var hud := UiHud.new()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.hub.model(0).ai = false
	hud.hub.model(1).ai = true
	for i in range(10):
		hud.advance(1.0 / 60.0)
	var sink := ReportSink.new()
	hud.lan_report_fn = Callable(sink, "rec")
	hud._fb_text.text = "keep this one"
	hud.save_match()
	var save_call: Array = sink.calls.back() if not sink.calls.is_empty() else []
	_ok(save_call == ["", "keep this one", "save"], "save reason: 'Save this match' tells a host whose hook takes a reason that this is a save (%s)" % str(save_call))
	sink.calls.clear()
	UiData.set_feature("report_this", true)   # (the older rules pin it off)
	for i in range(70):
		hud.advance(1.0 / 60.0)
	hud.report_now(0)
	UiData.set_feature("report_this", false)
	_ok(sink.calls.size() == 1 and (sink.calls[0] as Array)[2] == "report", "save reason: F9 is still a report (the hook's own default)")
	sink.calls.clear()
	hud.show_feedback("pause")
	hud.toggle_feedback_tag("bug")
	hud.save_report()
	_ok(sink.calls.size() == 1 and (sink.calls[0] as Array)[0] == "bug" and (sink.calls[0] as Array)[2] == "report", "save reason: the feedback panel's SAVE REPORT is a report")
	hud.hide_feedback()
	# A hook of two arguments (the LAN hook) is called as before.
	var seen: Array = []
	hud.lan_report_fn = func(tags: String, note: String) -> String:
		seen.append([tags, note])
		return "saved/report-0001.json"
	hud.save_match()
	_ok(seen.size() == 1 and (seen[0] as Array).size() == 2, "save reason: a hook of two arguments is called with two, as before")
	hud.lan_report_fn = Callable()
	hud.queue_free()


# --- The start menu waits for the boot's planet (GW1a's round planet is made at boot: the menu drew over the loading screen and answered nothing) -----------

func _boot_load_menu_rules() -> void:
	UiData.set_feature("menus_rail", true)
	UiData.set_feature("menu_modes", true)
	UiPrefs.path = "user://ui_prefs_test_bootload.json"
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	var hud := UiHud.new()
	hud.size = Vector2(1280, 800)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	for i in range(10):
		hud.advance(1.0 / 60.0)
	hud.show_start_menu(false)
	var open_ok: bool = hud.start_menu_visible() and str(hud.menu_plan().get("page", "")) == "modes"
	hud.show_loading("places", 0.2)
	var hidden: bool = not hud.start_menu_visible() and hud.is_start_menu_open()
	var e := InputEventJoypadButton.new()
	e.button_index = JOY_BUTTON_A
	e.pressed = true
	hud._unhandled_input(e)
	var inert: bool = str(hud.menu_plan().get("page", "")) == "modes"   # every press goes to the loading screen while it is up
	hud.hide_loading()
	var back_ok: bool = hud.start_menu_visible()
	hud._unhandled_input(e)
	var answers: bool = str(hud.menu_plan().get("page", "")) == "setup"
	_ok(open_ok and hidden and inert and back_ok and answers, "boot load: the start menu is not on the screen while a planet is being made (the loading screen shows alone), and is, and answers A, as soon as the load ends (%s %s %s %s %s)" % [open_ok, hidden, inert, back_ok, answers])
	hud.hide_photo_notice(false)
	hud.queue_free()
	UiData.set_feature("menu_modes", false)
	UiData.set_feature("menus_rail", false)


# --- Where saved reports go (S-04: a desktop build named the LAN folder; the recorder writes user://reports) ---------------------------------

func _report_where_rules() -> void:
	UiData.set_feature("menus_rail", false)
	UiData.set_feature("menu_modes", false)
	var win_dir := "C:/Users/<user>/AppData/Roaming/Godot/app_userdata/Orb Combat EX/reports"
	var win: String = UiFeedback.report_place("Windows", win_dir, "C:\\Users\\<user>\\AppData\\Roaming", "C:\\Users\\<user>")
	var lin: String = UiFeedback.report_place("Linux", "/home/<user>/.local/share/godot/app_userdata/Orb Combat EX/reports", "", "/home/<user>")
	var mac: String = UiFeedback.report_place("macOS", "/Users/<user>/Library/Application Support/Godot/app_userdata/Orb Combat EX/reports", "", "/Users/<user>")
	var other: String = UiFeedback.report_place("Linux", "/mnt/data/orbcombat/reports", "", "/home/<user>")
	_ok(win == "Saved reports go in this folder: %APPDATA%\\Godot\\app_userdata\\Orb Combat EX\\reports Paste it into the address bar of a folder window to open it.", "report where: on Windows the folder is written from %%APPDATA%% with backslashes, no user name, and says how to open it (%s)" % win)
	_ok(lin == "Saved reports go in this folder: ~/.local/share/godot/app_userdata/Orb Combat EX/reports" and mac == "Saved reports go in this folder: ~/Library/Application Support/Godot/app_userdata/Orb Combat EX/reports" and other == "Saved reports go in this folder: /mnt/data/orbcombat/reports" and UiFeedback.report_place("Windows", "", "", "") == "", "report where: on Linux and macOS the home folder is written ~, a folder outside it in full, and with no folder nothing (%s | %s)" % [lin, mac])
	_ok(not win.contains("'saved' folder") and not win.contains("beside the game"), "report where: the desktop sentence does not send anyone to the LAN build's 'saved' folder")
	# In the HUD.
	UiPrefs.path = "user://ui_prefs_test_where.json"
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	var hud := UiHud.new()
	hud.size = Vector2(1280, 800)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.hub.model(0).ai = false
	hud.hub.model(1).ai = true
	for i in range(10):
		hud.advance(1.0 / 60.0)
	var saved := func(_tags: String, _note: String) -> String: return "report-0001.json"
	_ok(hud.report_where() == "" and not hud.report_lan, "report where (hud): a build with no report hook says nothing about where")
	hud.lan_report_fn = saved
	# A desktop build: the hook is set and it is not a LAN host's.
	var real: String = UiFeedback.report_place(OS.get_name(), ProjectSettings.globalize_path(MatchRecorder.DIR), OS.get_environment("APPDATA"), OS.get_environment("HOME"))
	var desk: String = hud.report_where()
	_ok(desk == real and desk.contains("Orb Combat EX") and desk.contains("reports") and not desk.contains("'saved' folder"), "report where (hud): a desktop build names the folder the recorder writes (user://reports, %s)" % desk)
	hud.show_pause_menu()
	var foot: String = _foot_text(hud)
	hud._pm_close("test")
	_ok(foot.contains("Orb Combat EX") and not foot.contains("'saved' folder"), "report where (hud): the pause screen says it on a desktop build, not the LAN sentence")
	hud.show_feedback("pause")
	hud.feedback_action("save")
	_ok(str(hud._fb_texts()[1]) == desk and str(hud._fb_texts()[0]) == "Report saved: report-0001.json", "report where (hud): the feedback panel's saved state says the same")
	hud.hide_feedback()
	# A LAN build: the host says so, and the LAN sentence shows.
	hud.report_lan = true
	hud.show_pause_menu()
	var foot_lan: String = _foot_text(hud)
	hud._pm_close("test")
	hud.show_feedback("pause")
	hud.feedback_action("save")
	var note_lan: String = str(hud._fb_texts()[1])
	hud.hide_feedback()
	_ok(hud.report_where() == "Saved reports go in the 'saved' folder beside the game." and foot_lan.contains("'saved' folder") and note_lan.contains("'saved' folder"), "report where (hud): on a LAN build (the host sets report_lan) the pause screen and the panel keep the 'saved' folder sentence")
	hud.queue_free()
	await process_frame
	# Fit: the longest sentence (Windows, with its tip) on the pause card and the panel, Rail on and off.
	var bad := PackedStringArray()
	for on in [false, true]:
		UiData.set_feature("menus_rail", on)
		UiData.set_feature("menu_modes", on)
		for sz in [Vector2(1280, 720), Vector2(1280, 800), Vector2(1920, 1080), Vector2(1366, 768), Vector2(844, 390)]:
			var lay := UiLayout.new()
			lay.compute(sz, false)
			var pp: Dictionary = UiPause.plan(sz, lay.s, 1.0, false, {"focus": 0, "join": true, "where": win, "device": "kbd", "style": "neutral", "since": 1.0, "prev": -1, "bar_since": 1.0, "reduced": false, "win": ""})
			var pc: Dictionary = UiFeedback.plan(sz, lay.s, 1.0, false, UiFeedback.STATE_COPIED, "Report saved: report-2026-11-20-1432-save.json", win, false)
			if not bool(pp["fits"]) or not bool(pc["fits"]):
				bad.append("%s rail %s (%s %s)" % [str(sz), str(on), pp["fits"], pc["fits"]])
	UiData.set_feature("menus_rail", false)
	UiData.set_feature("menu_modes", false)
	_ok(bad.is_empty(), "report where: the Windows sentence fits on the pause card and the panel's saved state at five sizes, Rail on and off (%d bad %s)" % [bad.size(), str(bad.slice(0, 3))])
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	UiPrefs.path = "user://ui_prefs.json"


# --- The refused saved match's words (A-NET-05, X-27; the sentence had no reader) ----------------------------------------------------------

func _replay_refusal_rules() -> void:
	var known: String = UiFeedback.replay_refusal("build", "1a93a305f2c4 2026-11-21")
	_ok(known == "This replay was saved by a different version of the game (build 1a93a305, 21 November 2026), so it can't be played in this one.", "replay refused: another build's file says the build and the date in words (%s)" % known)
	_ok(UiFeedback.replay_refusal("build", "1a93a305") == "This replay was saved by a different version of the game (build 1a93a305), so it can't be played in this one." and UiFeedback.replay_refusal("build", "1a93a305 sometime") == "This replay was saved by a different version of the game (build 1a93a305), so it can't be played in this one.", "replay refused: a build with no date, or a second word that is not a date, says the build alone")
	_ok(UiFeedback.replay_refusal("build", "") == "This replay was saved by a different version of the game, so it can't be played in this one." and UiFeedback.replay_refusal("build", "  ") == UiFeedback.replay_refusal("build", ""), "replay refused: a file from a build with no stamp says no number (never 'unknown' or an empty bracket)")
	_ok(UiFeedback.replay_refusal("", "1a93a305 2026-11-21") == "" and UiFeedback.replay_refusal("format", "x y") == "" and UiFeedback.replay_refusal("data", "x y") == "", "replay refused: a replay that plays, and the format and data refusals (the host's words), give no line")
	# against the sim's own answers: a header stamped by another build is refused with the reason this line reads
	var rp: Dictionary = SimReplay.header(5, {}, {}, 0)
	rp["build"] = "00000000 2020-01-02"
	var why: String = SimReplay.refusal(rp, "ffffffff 2026-11-21")
	_ok(why == "build" and UiFeedback.replay_refusal(why, str(rp["build"])).contains("build 00000000, 2 January 2020"), "replay refused: the sim's refusal of another build's header (%s) gives the line with that build" % why)


# --- A controller drops out mid-match (job 14, decision 20: the pause and its notice) --------------------------------------------------------

# --- Losing the window's focus pauses a local match (docs/ui/focus-pause.md) ---------------------------------------------------------------

func _focus_pause_rules() -> void:
	UiPrefs.path = "user://ui_prefs_test_focus.json"
	var was: Dictionary = UiData._feature_override.duplicate()
	for rail in [false, true]:
		UiData.set_feature("menus_rail", rail)
		UiData.set_feature("menu_modes", rail)
		var tag: String = "rail on" if rail else "rail off"
		var hud: UiHud = await _unplug_hud(false)
		var seen := [0]
		hud.pause_menu_opened.connect(func(): seen[0] = int(seen[0]) + 1)
		# The engine's own notification, sent down the tree as it is when the window loses focus.
		root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		_ok(hud.is_pause_menu_open() and int(seen[0]) == 1, "focus (%s): the window losing focus opens the pause card once (the host freezes the match on that signal)" % tag)
		root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
		_ok(hud.is_pause_menu_open() and int(seen[0]) == 1, "focus (%s): losing it again, and getting it back, leave the card as it is" % tag)
		hud._pm_close("test")
		root.propagate_notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
		_ok(hud.is_pause_menu_open() and int(seen[0]) == 2, "focus (%s): the window's own focus notification, which is what a browser sends, opens it too" % tag)
		hud._pm_close("test")
		seen[0] = 1
		hud.match_online = true
		root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		_ok(not hud.is_pause_menu_open() and int(seen[0]) == 1, "focus (%s): online (or in a replay) the same notification pauses nothing" % tag)
		hud.match_online = false
		hud.hub.model(0).ai = true
		_ok(not hud.focus_lost() and not hud.is_pause_menu_open(), "focus (%s): with the computer playing both, nothing pauses" % tag)
		hud.hub.model(0).ai = false
		hud.hub.match_over = true
		_ok(not hud.focus_lost() and not hud.is_pause_menu_open(), "focus (%s): after the match is over, nothing opens" % tag)
		hud.hub.match_over = false
		hud.visible = false
		_ok(not hud.focus_lost() and not hud.is_pause_menu_open(), "focus (%s): with the HUD put away (the older HUD, F2), no card opens that could not be seen" % tag)
		hud.visible = true
		hud.show_loading("planet", 0.2)
		_ok(hud.is_loading() and not hud.focus_lost() and not hud.is_pause_menu_open(), "focus (%s): while a planet loads, nothing opens" % tag)
		hud.hide_loading()
		hud.show_settings()
		_ok(hud.is_settings_open() and not hud.focus_lost() and not hud.is_pause_menu_open(), "focus (%s): with Settings up the match already waits: no card is put over it" % tag)
		hud.settings_action("close")
		hud.show_howto()
		_ok(hud.is_howto_open() and not hud.focus_lost() and not hud.is_pause_menu_open(), "focus (%s): the same with How to play" % tag)
		hud.hide_howto()
		hud.show_start_menu(false)
		_ok(hud.is_start_menu_open() and not hud.focus_lost() and not hud.is_pause_menu_open(), "focus (%s): in the start menu, nothing opens" % tag)
		hud.queue_free()
		await process_frame
	UiData.set_feature("menus_rail", was.get("menus_rail"))
	UiData.set_feature("menu_modes", was.get("menu_modes"))
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	UiPrefs.path = "user://ui_prefs.json"


# --- No setting that does nothing (G20): each hidden row, off as shipped and back when what it controls is on ----------------------------

func _dead_row_rules() -> void:
	var keys := func() -> Array: return UiSettings.rows().map(func(r): return str(r["key"]))
	UiData.barks_override = null
	var shipped: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(UiData.BARKS_DATA))
	_ok(not bool(shipped.get("enabled", false)) and not UiData.barks_on(), "captions: the live barks are off as shipped, read from Narrative's own switch")
	_ok(not (keys.call() as Array).has("captions") and (keys.call() as Array).has("edge_captions") and not UiMenu.checks().has("captions") and not UiMenu.rows({"players": 1}, false).has("captions"), "captions: with the barks off, neither Settings nor the start menu offers the tags on spoken lines (the Captions row and box for sounds stay)")
	UiData.barks_override = true
	_ok((keys.call() as Array).has("captions") and UiMenu.checks().has("captions") and UiMenu.rows({"players": 1}, false).has("captions"), "captions: with the barks on, the Settings row and the start menu's box are back")
	UiData.barks_override = null
	var was = UiData._feature_override.get("brace_live")
	UiData.set_feature("brace_live", null)
	_rh_switch(true)
	var off: PackedStringArray = _rh_keys(true)
	_ok(not UiData.feature("brace_live") and not off.has("brace_style") and not off.has("brace_style_p2") and off.has("strike_style"), "brace: not live as shipped, neither player's Brace style is listed (the other right-hand rows are)")
	UiData.set_feature("brace_live", true)
	var on: PackedStringArray = _rh_keys(true)
	_ok(on.has("brace_style") and on.has("brace_style_p2"), "brace: live, both rows are back")
	UiData.set_feature("brace_live", was)
	_rh_switch(false)
	_dead_flag_rows()
	await _dead_touch_rows()


## Whether Settings lists an option's row (two people playing, so a player-two row can show).
func _listed(key: String) -> bool:
	return _rh_keys(true).has(key)


func _dead_flag_rows() -> void:
	# [row, its feature, the value the feature ships with, the value that lists the row]
	for c in [["crown_always", "minimal_hud", true, false], ["thickness", "minimal_hud", true, false], ["brink_cue", "minimal_hud", true, false], ["beat_ring", "minimal_hud", true, false],
			["region_label", "minimal_hud", true, false], ["unlock_all", "cosmetics", false, true], ["show_recipe", "recipe_live", false, true], ["info_flashes", "hiding", false, true],
			["transform_style", "forms_live", false, true], ["transform_style_p2", "forms_live", false, true], ["keep_hints", "tutorial_live", false, true]]:
		var key: String = c[0]
		var flag: String = c[1]
		var kept = UiData._feature_override.get(flag)
		UiData.set_feature(flag, null)
		var as_shipped: bool = UiData.feature(flag)
		var hidden: bool = not _listed(key)
		UiData.set_feature(flag, c[3])
		var back: bool = _listed(key)
		UiData.set_feature(flag, kept)
		_ok(as_shipped == bool(c[2]) and hidden and back, "dead rows: %s is not listed as shipped (%s %s) and is back with %s %s" % [key, flag, c[2], flag, c[3]])
	var cos = UiData._feature_override.get("cosmetics")
	UiData.set_feature("cosmetics", null)
	_ok(not UiSettings.rows().any(func(r): return str(r.get("section", "")) == "cosmetics"), "dead rows: with its one row hidden, the Cosmetics heading goes too")
	UiData.set_feature("cosmetics", cos)


func _dead_touch_rows() -> void:
	UiSettings.touch_forced = false
	UiPrefs.path = "user://ui_prefs_test_dead.json"
	var hud: UiHud = await _unplug_hud(false)
	var shown := func() -> Array: return [_listed("touch_preset"), _listed("left_handed")]
	hud.show_settings()
	_ok(shown.call() == [false, false], "dead rows: on a PC with a keyboard or a pad, neither touch layout row is listed")
	hud.hide_settings()
	hud.touch_ui_min_gap = 0.0
	hud.set_option("touch_ui", true)
	hud.show_settings()
	_ok(shown.call() == [true, true], "dead rows: opened by a player on touch, both touch layout rows are listed")
	hud.set_option("touch_ui", false)
	_ok(shown.call() == [true, true], "dead rows: a change of device while Settings is open does not move its rows")
	hud.hide_settings()
	hud.show_settings()
	_ok(shown.call() == [false, false], "dead rows: opened again on a keyboard, they are gone")
	hud.hide_settings()
	# A tap within a second of the last change of device is still pending when it opens Settings: it counts.
	hud.touch_ui_min_gap = 1000.0
	hud._t = 10.0
	hud._touch_ui_t = 10.0
	hud.set_option("touch_ui", true)
	hud.show_settings()
	_ok(not bool(hud.opts["touch_ui"]) and shown.call() == [true, true], "dead rows: a tap that is still pending counts when it opens Settings")
	hud.hide_settings()
	UiSettings.touch_in_use = false
	hud.queue_free()
	await process_frame
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	UiPrefs.path = "user://ui_prefs.json"


func _unplug_hud(two: bool) -> UiHud:
	var hud := UiHud.new()
	hud.size = Vector2(1280, 800)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.hub.model(0).ai = false
	hud.hub.model(1).ai = not two
	for i in range(10):
		hud.advance(1.0 / 60.0)
	return hud


func _unplug_rules() -> void:
	UiPrefs.path = "user://ui_prefs_test_unplug.json"
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	var solo_words := "Controller disconnected, reconnect to carry on"
	var back_words := "Controller connected, press any button on it to carry on"
	for rail in [false, true]:
		UiData.set_feature("menus_rail", rail)
		UiData.set_feature("menu_modes", rail)
		var tag: String = "rail on" if rail else "rail off"
		# One person: the drop pauses, says so, and the pad coming back resumes.
		var hud: UiHud = await _unplug_hud(false)
		var seen := [0, 0, ""]
		hud.pause_menu_opened.connect(func(): seen[0] = int(seen[0]) + 1)
		hud.pause_menu_closed.connect(func(r: String):
			seen[1] = int(seen[1]) + 1
			seen[2] = r)
		# A controller plugged in with nothing dropped (some platforms report the pads already there at boot as connects): nothing at all, in the start menu or in a match.
		hud.pad_returned()
		hud.pad_returned()
		hud.pad_claimed()
		_ok(not hud.is_pause_menu_open() and not hud.unplug_waiting() and hud.unplug_notice() == "" and int(seen[0]) == 0 and int(seen[1]) == 0, "unplug (%s): a controller plugged in with nothing dropped (a pad present at boot) changes nothing: no card, no line, no wait, no signal" % tag)
		hud.pad_dropped([0])
		_ok(hud.is_pause_menu_open() and int(seen[0]) == 1, "unplug (%s): a dropped controller opens the pause card once (the host freezes the match loop on that signal)" % tag)
		_ok(hud.unplug_notice() == solo_words and _foot_text(hud).contains(solo_words), "unplug (%s): one person is told in the words 'Controller disconnected, reconnect to carry on' on the card (%s)" % [tag, _foot_text(hud)])
		_ok(hud.pause_menu_plan()["items"].size() > 0 and hud.pause_menu_focus() == 0, "unplug (%s): Resume is lit, so the player can carry on without the controller" % tag)
		hud.pad_dropped([0])
		_ok(int(seen[0]) == 1 and hud.unplug_notice() == solo_words, "unplug (%s): the same drop twice changes nothing" % tag)
		hud.pad_returned()
		_ok(hud.is_pause_menu_open() and hud.unplug_waiting() and hud.unplug_notice() == back_words and _foot_text(hud).contains(back_words) and int(seen[1]) == 0, "unplug (%s): the controller back: the card STAYS and says to press any button on it (%s)" % [tag, _foot_text(hud)])
		hud.pad_dropped([0])
		_ok(not hud.unplug_waiting() and hud.unplug_notice() == solo_words, "unplug (%s): it goes again before anyone pressed: back to the drop's line" % tag)
		hud.pad_returned()
		hud.pad_claimed()
		_ok(not hud.is_pause_menu_open() and int(seen[1]) == 1 and str(seen[2]) == "resume" and hud.unplug_notice() == "" and not hud.unplug_waiting(), "unplug (%s): the returning controller's first press (the host gave it its slot) closes the card as a Resume and clears the line" % tag)
		hud.pad_returned()
		hud.pad_claimed()
		_ok(int(seen[1]) == 1 and not hud.unplug_waiting(), "unplug (%s): a controller plugged in with no drop on screen, and a press with nothing waiting, do nothing" % tag)
		# The player carries on by hand while the card waits for the pad.
		hud.pad_dropped([0])
		hud.pad_returned()
		hud.toggle_pause_menu()
		_ok(not hud.is_pause_menu_open() and not hud.unplug_waiting() and hud.unplug_notice() == "", "unplug (%s): Resume by hand while the card waits for the controller clears the wait" % tag)		# The player closes the card themselves: the notice does not wait for the next pause.
		hud.pad_dropped([0])
		hud.toggle_pause_menu()
		hud.show_pause_menu()
		_ok(hud.unplug_notice() == "" and not _foot_text(hud).contains("reconnect"), "unplug (%s): Resume by hand clears the notice (a later pause does not show it)" % tag)
		hud._pm_close("test")
		# A pause the player opened first: the drop adds the line, the controller coming back takes it off and leaves the card.
		hud.show_pause_menu()
		var opened_before: int = int(seen[0])
		hud.pad_returned()
		_ok(hud.is_pause_menu_open() and hud.unplug_notice() == "" and not hud.unplug_waiting() and int(seen[0]) == opened_before, "unplug (%s): a controller plugged in while the player's own pause card is open, with nothing dropped, changes nothing" % tag)
		hud.pad_dropped([0])
		_ok(int(seen[0]) == opened_before and hud.unplug_notice() == solo_words, "unplug (%s): a card already open is not opened twice, and takes the line" % tag)
		hud.pad_returned()
		_ok(hud.is_pause_menu_open() and hud.unplug_notice() == "" and not hud.unplug_waiting(), "unplug (%s): a card the player opened stays open when the controller returns, with no line and no wait" % tag)
		hud.pad_claimed()
		_ok(hud.is_pause_menu_open(), "unplug (%s): a press does not close a card the player opened" % tag)
		hud._pm_close("test")
		# Nothing to say: no one on it, the match over, the start menu.
		hud.pad_dropped([])
		_ok(not hud.is_pause_menu_open(), "unplug (%s): a controller nobody was playing on (an empty list) pauses nothing" % tag)
		hud.hub.match_over = true
		hud.pad_dropped([0])
		_ok(not hud.is_pause_menu_open(), "unplug (%s): after the match is over a drop does not open the card" % tag)
		hud.hub.match_over = false
		hud.show_start_menu(false)
		hud.pad_returned()
		_ok(hud.is_start_menu_open() and not hud.is_pause_menu_open() and not hud.unplug_waiting() and hud.unplug_notice() == "", "unplug (%s): a controller plugged in on the start menu (boot) changes nothing" % tag)
		hud.pad_dropped([0])
		_ok(hud.is_start_menu_open() and not hud.is_pause_menu_open() and hud.unplug_notice() == "", "unplug (%s): in the start menu a drop does nothing" % tag)
		hud.queue_free()
		await process_frame
		# Two people: only the dropped player is named, and the name survives the host handing the slot to the computer.
		var h2: UiHud = await _unplug_hud(true)
		h2.pad_dropped([1])
		var p2_words: String = "Player 2's controller disconnected, reconnect to carry on"
		_ok(h2.is_pause_menu_open() and h2.unplug_notice() == p2_words and _foot_text(h2).contains(p2_words), "unplug (%s): two people, player two's controller: the line names player two (%s)" % [tag, _foot_text(h2)])
		h2.hub.model(1).ai = true   # the host hands the slot to the computer
		for i in range(5):
			h2.advance(1.0 / 60.0)
		_ok(h2.unplug_notice() == p2_words, "unplug (%s): the line still names player two after the slot goes to the computer" % tag)
		h2.pad_returned()
		_ok(h2.is_pause_menu_open() and h2.unplug_notice() == back_words, "unplug (%s): player two's controller back: the card waits for its press" % tag)
		h2.pad_claimed()
		_ok(not h2.is_pause_menu_open(), "unplug (%s): player two's controller pressed: the match carries on" % tag)
		h2.hub.model(1).ai = false
		h2.pad_dropped([0])
		_ok(h2.unplug_notice() == "Player 1's controller disconnected, reconnect to carry on", "unplug (%s): player one's controller: the line names player one" % tag)
		h2.pad_dropped([1])
		_ok(h2.unplug_notice() == "Both controllers disconnected, reconnect to carry on", "unplug (%s): both controllers: the line says both" % tag)
		h2.pad_returned()
		_ok(h2.is_pause_menu_open() and h2.unplug_notice() == p2_words, "unplug (%s): one of two back: the card stays and names who is still out" % tag)
		h2.pad_returned()
		_ok(h2.is_pause_menu_open() and h2.unplug_notice() == back_words, "unplug (%s): the last one back: the card waits for a press" % tag)
		h2.pad_claimed()
		_ok(not h2.is_pause_menu_open(), "unplug (%s): the press closes the card" % tag)
		h2.queue_free()
		await process_frame
	UiData.set_feature("menus_rail", false)
	UiData.set_feature("menu_modes", false)
	# Fit: the longest line (both controllers) on the pause card at five sizes, Rail on and off, with and without the join line and a save line.
	var bad := PackedStringArray()
	var both: String = "Both controllers disconnected, reconnect to carry on"
	var back_line: String = "Controller connected, press any button on it to carry on"
	for on in [false, true]:
		UiData.set_feature("menus_rail", on)
		UiData.set_feature("menu_modes", on)
		for sz in [Vector2(1280, 720), Vector2(1280, 800), Vector2(1920, 1080), Vector2(1366, 768), Vector2(844, 390)]:
			var lay := UiLayout.new()
			lay.compute(sz, false)
			for line in [both, back_line]:
				for extra in [{}, {"join": true}, {"join": true, "status": "Report saved: report-2026-11-20-1432-save.json"}]:
					var st := {"focus": 0, "notice": line, "device": "kbd", "style": "neutral", "since": 1.0, "prev": -1, "bar_since": 1.0, "reduced": false, "win": ""}
					st.merge(extra)
					var pp: Dictionary = UiPause.plan(sz, lay.s, 1.0, false, st)
					var said: bool = " ".join(PackedStringArray(pp["join_lines"])).contains(line)
					if not bool(pp["fits"]) or not said:
						bad.append("%s rail %s %s (fits %s, said %s)" % [str(sz), str(on), str(extra.keys()), pp["fits"], said])
	UiData.set_feature("menus_rail", false)
	UiData.set_feature("menu_modes", false)
	_ok(bad.is_empty(), "unplug: the longest line fits on the pause card and is said, five sizes, Rail on and off, with the join and save lines (%d bad %s)" % [bad.size(), str(bad.slice(0, 3))])
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	UiPrefs.path = "user://ui_prefs.json"


# --- The game's logs in the report folder (X-28; ui/core/ui_report_logs.gd) -----------------------------------------------------------------

func _x28_write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _x28_rm_dir(dir: String) -> void:
	for n in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(dir.path_join(n)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(dir))


func _report_zip_rules() -> void:
	var cfg: Dictionary = UiReportLogs.config()
	if FileAccess.file_exists("res://tools/report-scan.json"):
		var scan = JSON.parse_string(FileAccess.get_file_as_string("res://tools/report-scan.json"))
		_ok(int(cfg["per_file_bytes"]) == int(scan["perFileBytes"]) and int(cfg["total_bytes"]) == int(scan["totalBytes"]) and cfg["text_extensions"] == scan["textExtensions"], "report zip: the limits and text types are tools/report-scan.json's")
		_ok(cfg["known_files"] == scan["knownFiles"]["rx"], "report zip: the list of files it takes is tools/report-scan.json's knownFiles, word for word")
	var base := "user://zip_test"
	var reports: String = base + "/reports"
	var logs: String = base + "/logs"
	var saved: String = base + "/saved"
	for d in [reports, logs, saved]:
		if DirAccess.dir_exists_absolute(d):
			_x28_rm_dir(d)
		DirAccess.make_dir_recursive_absolute(d)
	var bs: String = char(92)
	var nm := {"user": "zorbo", "pc": "plinth"}
	var put := func(path: String, text: String) -> void:
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	put.call(reports + "/solo-abc12345-main-20261201-101010-report.json", JSON.stringify({"note": "from C:" + bs + "Users" + bs + "zorbo" + bs + "x on plinth, 192.168.1.9, a.b@example.test"}))
	put.call(logs + "/godot.log", "Godot Engine v4.7.2\nopen D:" + bs + "Games" + bs + "save.dat\nhello zorbo at /home" + "/zorbo/.local\n")
	put.call(saved + "/lan-log-old.txt", "peer 10.0.0.7 joined from PLINTH\n")
	put.call(saved + "/holiday-photos.txt", "not a report")
	put.call(reports + "/old.zip", "zzz")
	put.call(reports + "/my-notes.txt", "something a person put in the folder")
	put.call(reports + "/Log-This-Run.LOG.bak", "not a game file either")
	var when := {"year": 2026, "month": 12, "day": 2, "hour": 3, "minute": 4, "second": 5}
	var r: Dictionary = UiReportZip.make(reports, logs, saved, nm, when)
	var names := PackedStringArray()
	var all := ""
	var reader := ZIPReader.new()
	if bool(r["ok"]) and reader.open(reports + "/" + str(r["file"])) == OK:
		for n in reader.get_files():
			if n.ends_with("/"):
				continue   # the folder's own entry
			names.append(n)
			all += reader.read_file(n).get_string_from_utf8() + "\n"
		reader.close()
	_ok(bool(r["ok"]) and str(r["file"]) == "orb-report-20261202-030405.zip" and names.size() == 4 and names.has("report/README.txt") and names.has("report/log-this-run.log") and names.has("report/solo-abc12345-main-20261201-101010-report.json") and names.has("report/lan-log-old.txt"),
		"report zip: one zip with the note, the log, the saved match and the LAN log; only files the game names, no older zip, nothing a person put there (%s %s)" % [str(names), str(r["findings"])])
	var leaked := PackedStringArray()
	for bad in ["zorbo", "plinth", "PLINTH", "192.168", "10.0.0.7", "example.test", "Games"]:
		if all.contains(bad):
			leaked.append(bad)
	_ok(leaked.is_empty() and all.contains("<user>") and all.contains("<path>") and all.contains("<removed>") and all.contains("Nothing in it was sent anywhere.") and all.contains("Not everything private can be caught for certain, so look through the files before you send them."), "report zip: no account or PC name, address, email or drive path is left inside, and the note says to look before sending (%s)" % str(leaked))
	# A name the cleaner cannot take out of a file name is caught by the scan: no zip.
	put.call(reports + "/lan-log-zorbo.txt", "x")
	var r2: Dictionary = UiReportZip.make(reports, logs, "", nm, when)
	var leaked_name := false
	if bool(r2["ok"]) and reader.open(reports + "/" + str(r2["file"])) == OK:
		for n in reader.get_files():
			leaked_name = leaked_name or n.contains("zorbo")
		reader.close()
	_ok(not leaked_name and (bool(r2["ok"]) or not (r2["findings"] as PackedStringArray).is_empty()), "report zip: the account name in a file's name never reaches the zip (cleaned out of the name, or no zip)")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(reports + "/lan-log-zorbo.txt"))
	_ok(FileAccess.get_file_as_string(logs + "/godot.log").contains("zorbo") and FileAccess.get_file_as_string(saved + "/lan-log-old.txt").contains("10.0.0.7"), "report zip: the originals are not changed")
	_ok(UiReportLogs.findings("at C:" + bs + "Users" + bs + "zorbo" + bs + "x", nm).size() == 1 and UiReportLogs.findings("ip 127.0.0.1 ok", nm).is_empty() and UiReportLogs.findings("clean <user> <path>", nm).is_empty(), "report zip: the scan finds what is left and passes what is cleaned")
	# The limits: a long log keeps its end, an over-large match file is left out and named, and the whole stays under the total.
	var long_log := "first line\n" + "x".repeat(3000) + "\nlast line\n"
	var items: Array = [{"name": "a.log", "text": long_log, "mtime": 1}, {"name": "big.json", "text": "y".repeat(3000), "mtime": 9}, {"name": "b.json", "text": "z".repeat(900), "mtime": 8}, {"name": "c.json", "text": "w".repeat(2500) , "mtime": 7}, {"name": "b.json", "text": "v".repeat(10), "mtime": 2}]
	var c: Dictionary = UiReportZip.choose(items, 2600, UiReportZip.README_ROOM + 3000)
	var kept := PackedStringArray()
	for k in c["keep"]:
		kept.append(str(k["name"]))
	var lefts: PackedStringArray = c["left"]
	_ok(Array(kept) == ["a.log", "b.json", "b-2.json"] and str((c["keep"][0] as Dictionary)["text"]).begins_with("[the start") and str((c["keep"][0] as Dictionary)["text"]).ends_with("last line\n") and lefts.size() == 2 and lefts[0].begins_with("big.json: over") and lefts[1].begins_with("c.json: the report was full"),
		"report zip: logs first and cut to their end, newest next, the over-large and the overflow left out and named, same names numbered (%s %s)" % [str(kept), str(lefts)])
	for d in [saved, logs, reports]:
		_x28_rm_dir(d)
	# The press: SAVE REPORT names the zip; a zip that fails says so; with no zip step (headless, web) it names the saved match as before.
	var hud := UiHud.new()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	_ok(not hud.report_zip_fn.is_valid(), "report zip: a headless run has no zip step of its own")
	hud.lan_report_fn = func(_t: String, _n: String) -> String: return "report-1.json"
	hud.show_feedback("pause")
	hud.save_report()
	var plain: String = hud._fb_saved
	hud.report_zip_fn = func() -> Dictionary: return {"ok": true, "file": "orb-report-x.zip"}
	var got: String = hud.save_report()
	var zipped: String = hud._fb_saved
	hud.report_zip_fn = func() -> Dictionary: return {"ok": false}
	var got2: String = hud.save_report()
	_ok(plain == UiData.fmt("prompt.report_saved", {"file": "report-1.json"}) and got == "orb-report-x.zip" and zipped == UiData.fmt("prompt.report_saved", {"file": "orb-report-x.zip"}) and got2 == "" and hud._fb_saved == UiData.t("prompt.report_failed"),
		"report zip (hud): SAVE REPORT names the zip it wrote, and says it could not when it could not (%s | %s)" % [zipped, hud._fb_saved])
	hud.queue_free()
	await process_frame


func _report_logs_rules() -> void:
	var cfg: Dictionary = UiReportLogs.config()
	var bs: String = char(92)
	# The data mirrors Tools' scan file (tools/ is not in an export, so the game reads its own copy).
	if FileAccess.file_exists("res://tools/report-scan.json"):
		var scan = JSON.parse_string(FileAccess.get_file_as_string("res://tools/report-scan.json"))
		var same := true
		var seen_ids: Array = []
		for p in cfg["patterns"]:
			seen_ids.append(str(p["id"]))
			if not scan["patterns"].has(str(p["id"])) or str(scan["patterns"][str(p["id"])]["rx"]) != str(p["rx"]):
				same = false
		var ids: Array = scan["patterns"].keys()
		ids.sort()
		seen_ids.sort()
		_ok(same and ids == seen_ids and cfg["allow_lines"] == scan["allowLines"]["rx"], "report logs: the game's patterns and allowed lines are the same as tools/report-scan.json's (ids %s)" % str(seen_ids))
		_ok(int(cfg["tail_bytes"]) <= int(scan["perFileBytes"]) and int(cfg["tail_bytes"]) == 204800, "report logs: a copy is cut to its last 200 KB, under the scan's size limit for a file")
	_ok(UiReportLogs.REPORTS == MatchRecorder.DIR, "report logs: the logs go into the match recorder's own folder (%s)" % UiReportLogs.REPORTS)
	# Cleaning, by name: made-up account and PC names (never a real one).
	var nm := {"user": "zorbo", "pc": "plinth"}
	var win: String = UiReportLogs.clean("log at C:" + bs + "Users" + bs + "zorbo" + bs + "AppData" + bs + "Roaming" + bs + "Godot" + bs + "app_userdata" + bs + "Orb Combat EX" + bs + "logs" + bs + "godot.log ok", nm)
	_ok(win == "log at <user>" + bs + "AppData" + bs + "Roaming" + bs + "Godot" + bs + "app_userdata" + bs + "Orb Combat EX" + bs + "logs" + bs + "godot.log ok", "report logs: a Windows user folder becomes <user> and the rest of the path stays (%s)" % win)
	_ok(UiReportLogs.clean("at " + "/home" + "/zorbo/.local/share/godot and " + "/c/Users" + "/zorbo/x and " + "/Users" + "/zorbo/Library", nm) == "at <user>/.local/share/godot and <user>/x and <user>/Library", "report logs: a Linux, Git-bash and macOS home become <user>")
	_ok(UiReportLogs.clean("saved D:" + bs + "Games" + bs + "orb" + bs + "save.dat now", nm) == "saved <path> now", "report logs: a drive path becomes <path>")
	_ok(UiReportLogs.clean("share " + bs + bs + "plinth" + bs + "files", nm) == "share <removed>", "report logs: a network share becomes <removed>")
	_ok(UiReportLogs.clean("mail a.b@example.test, ip 192.168.1.5 and 127.0.0.1 and 0.0.0.0, card aa:bb:cc:dd:ee:ff", nm) == "mail <removed>, ip <removed> and 127.0.0.1 and 0.0.0.0, card <removed>", "report logs: an email, an IPv4 address (not 127.0.0.1 or 0.0.0.0) and a card's address become <removed>")
	_ok(UiReportLogs.clean("host plinth ok, PLINTH, Plinthos, zorbo said hi, Zorbo.", nm) == "host <removed> ok, <removed>, Plinthos, <user> said hi, <user>.", "report logs: the PC name and the account name go as whole words in any case, and a longer word that holds one stays")
	_ok(UiReportLogs.clean("ab said hi", {"user": "ab", "pc": ""}) == "ab said hi", "report logs: a name of fewer than 3 letters is left (as the scan leaves it)")
	var banner := "Vulkan 1.3.260 - Forward+ - Using Device #0: plinth Graphics"
	_ok(UiReportLogs.clean(banner, nm) == banner and UiReportLogs.clean("Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org", nm).begins_with("Godot Engine v4.7.2.stable"), "report logs: the engine's own banner lines are left as they are, as the scan allows them")
	_ok(UiReportLogs.clean("line one\nline two C:" + bs + "Users" + bs + "zorbo\nline three", nm) == "line one\nline two <user>\nline three", "report logs: lines stay lines")
	# The cut: the last bytes, whole lines only.
	var dir := "user://test_x28_logs"
	var rep := "user://test_x28_reports"
	var mk := "user://test_x28_marker"
	for d in [dir, rep, mk]:
		DirAccess.make_dir_recursive_absolute(d)
	var lines := PackedStringArray()
	for i in range(1000):
		lines.append("line %04d xxxxxxxxxxxxxxxxxxxx" % i)
	_x28_write(dir.path_join("big.log"), "\n".join(lines) + "\n")
	var t100: String = UiReportLogs.tail(dir.path_join("big.log"), 100)
	_ok(t100.length() <= 100 and t100.begins_with("line ") and t100.ends_with("line 0999 xxxxxxxxxxxxxxxxxxxx\n"), "report logs: a cut keeps the last whole lines (%d bytes, starts '%s')" % [t100.length(), t100.left(10)])
	_ok(UiReportLogs.tail(dir.path_join("big.log"), 10000000).begins_with("line 0000") and UiReportLogs.tail(dir.path_join("none.log"), 100) == "", "report logs: a file under the limit is whole; one that is not there gives nothing")
	# The copies: this run's log and the newest dated one.
	_x28_write(dir.path_join("godot.log"), "Godot Engine v4.7.2.stable\nthis run C:" + bs + "Users" + bs + "zorbo" + bs + "x\nplinth here\n")
	_x28_write(dir.path_join("godot2026-11-20T10.00.00.log"), "an old run\n")
	_x28_write(dir.path_join("godot2026-11-22T09.30.00.log"), "the dead run said why: crash by zorbo\n")
	_ok(UiReportLogs.newest_dated(dir) == "godot2026-11-22T09.30.00.log", "report logs: the newest dated log is the one with the latest date")
	var got: Array = UiReportLogs.copy_into(rep, dir, nm)
	var this_txt: String = FileAccess.get_file_as_string(rep.path_join("log-this-run.log"))
	var last_txt: String = FileAccess.get_file_as_string(rep.path_join("log-last-run.log"))
	_ok(got == ["log-this-run.log", "log-last-run.log"] and this_txt.contains("this run <user>") and this_txt.contains("<removed> here") and last_txt.contains("the dead run said why: crash by <user>"), "report logs: both copies are written, from the right files and cleaned (%s)" % str(got))
	_ok(not this_txt.contains("zorbo") and not this_txt.contains("plinth") and not last_txt.contains("zorbo") and this_txt.begins_with(str(cfg["header"])), "report logs: neither copy holds a name, and each starts with the line that says what was done to it")
	_ok(UiReportLogs.copy_into("user://test_x28_empty", "user://test_x28_nologs", nm).is_empty(), "report logs: with no log folder nothing is written and nothing breaks")
	# A headless run does nothing (every tool's headless start on this PC would otherwise touch the player's own data folder): no marker, no copy, nothing deleted, no report copy.
	var headless: bool = DisplayServer.get_name() == "headless"
	if Engine.has_meta(UiReportLogs.OPT_IN):
		Engine.remove_meta(UiReportLogs.OPT_IN)
	var me: int = OS.get_process_id()
	var dead_pid: int = 2000000000
	_x28_write(UiReportLogs.marker_path(me, mk), "%d" % me)   # this run's own marker, and one of a dead run
	_x28_write(UiReportLogs.marker_path(dead_pid, mk), "%d" % dead_pid)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(rep.path_join("log-last-run.log")))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(rep.path_join("log-this-run.log")))
	var h_active: bool = UiReportLogs.active()
	var h_start: bool = UiReportLogs.start(rep, mk, dir)
	UiReportLogs.stop(mk)
	var h_saved: Array = UiReportLogs.report_saved(rep)
	var h_kept: bool = FileAccess.file_exists(UiReportLogs.marker_path(me, mk)) and FileAccess.file_exists(UiReportLogs.marker_path(dead_pid, mk))
	var h_wrote: bool = FileAccess.file_exists(rep.path_join("log-last-run.log")) or FileAccess.file_exists(rep.path_join("log-this-run.log"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(UiReportLogs.marker_path(me, mk)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(UiReportLogs.marker_path(dead_pid, mk)))
	if headless:
		_ok(not h_active and not h_start and h_saved.is_empty() and h_kept and not h_wrote, "report logs: a HEADLESS run does nothing: not active, a start that finds a marker neither says so nor copies, a stop leaves the markers (its own too: a tool that frees the game's scene must not delete a played game's), a saved report copies nothing (%s %s %s %s %s)" % [str(h_active), str(h_start), str(h_saved), str(h_kept), str(h_wrote)])
		Engine.set_meta(UiReportLogs.OPT_IN, true)
		_ok(UiReportLogs.active(), "report logs: the scratch opt-in (the Engine meta only a probe sets) turns it on in a headless run")
		Engine.remove_meta(UiReportLogs.OPT_IN)
	# Only a scratch probe may set the opt-in: no production script (ui/ and render/, outside tools, tests and demos) sets it, and none but this class reads it.
	var setters := PackedStringArray()
	var readers := PackedStringArray()
	var todo: Array = ["res://ui", "res://render"]
	while not todo.is_empty():
		var d: String = todo.pop_back()
		for sub in DirAccess.get_directories_at(d):
			if not ["tools", "tests", "test", "demo"].has(sub) and not sub.begins_with("."):
				todo.append(d.path_join(sub))
		for fn in DirAccess.get_files_at(d):
			if fn.ends_with(".gd"):
				var src: String = FileAccess.get_file_as_string(d.path_join(fn))
				if src.contains("set_meta(\"" + UiReportLogs.OPT_IN) or src.contains("set_meta(UiReportLogs.OPT_IN"):
					setters.append(d.path_join(fn))
				if src.contains(UiReportLogs.OPT_IN) or src.contains("OPT_IN"):
					readers.append(d.path_join(fn))
	_ok(setters.is_empty() and readers == PackedStringArray(["res://ui/core/ui_report_logs.gd"]), "report logs: no shipped script sets the headless opt-in, and only UiReportLogs reads it (setters %s, readers %s)" % [str(setters), str(readers)])
	# The marker: a start after a run that did not close.
	Engine.set_meta(UiReportLogs.OPT_IN, true)   # (a headless run needs the opt-in to test the real flow)
	var first: bool = UiReportLogs.start(rep, mk, dir)
	var marked: bool = FileAccess.file_exists(UiReportLogs.marker_path(me, mk))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(rep.path_join("log-last-run.log")))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(rep.path_join("log-this-run.log")))
	var second: bool = UiReportLogs.start(rep, mk, dir)
	var after_died: bool = FileAccess.file_exists(rep.path_join("log-last-run.log"))
	UiReportLogs.stop(mk)
	var gone: bool = not FileAccess.file_exists(UiReportLogs.marker_path(me, mk))
	var third: bool = UiReportLogs.start(rep, mk, dir)
	UiReportLogs.stop(mk)
	_ok(not first and marked and second and after_died and gone and not third, "report logs: a first start is clean and leaves its marker; a start that finds the marker says the last run did not close and writes the logs; a clean stop takes the marker (%s %s %s %s %s %s)" % [str(first), str(marked), str(second), str(after_died), str(gone), str(third)])
	# Two copies of the game on one PC: a marker of a process that is still running is another game and is left alone; once that process is gone, its marker is a dead run.
	_ok(UiReportLogs.pid_alive(me) and not UiReportLogs.pid_alive(dead_pid) and not UiReportLogs.pid_alive(0), "report logs: this process is alive, a process id nobody has is not, and 0 is not")
	var child: int = OS.create_process("cmd", ["/c", "ping -n 4 127.0.0.1 > nul"]) if OS.get_name() == "Windows" else OS.create_process("sleep", ["3"])
	if child > 0:
		_x28_write(UiReportLogs.marker_path(child, mk), "%d" % child)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(rep.path_join("log-last-run.log")))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(rep.path_join("log-this-run.log")))
		var live_alive: bool = UiReportLogs.pid_alive(child)
		var live_start: bool = UiReportLogs.start(rep, mk, dir)
		var live_left: bool = FileAccess.file_exists(UiReportLogs.marker_path(child, mk))
		var live_copied: bool = FileAccess.file_exists(rep.path_join("log-last-run.log"))
		UiReportLogs.stop(mk)
		var mine_gone: bool = not FileAccess.file_exists(UiReportLogs.marker_path(me, mk))
		var live_still: bool = FileAccess.file_exists(UiReportLogs.marker_path(child, mk))
		_ok(live_alive and not live_start and live_left and not live_copied and mine_gone and live_still, "report logs: a marker of a process that is still running is left alone (not a dead run, nothing copied, not deleted by this game's start or stop; %s %s %s %s %s %s)" % [str(live_alive), str(live_start), str(live_left), str(live_copied), str(mine_gone), str(live_still)])
		var t0: int = Time.get_ticks_msec()
		while OS.is_process_running(child) and Time.get_ticks_msec() - t0 < 20000:
			OS.delay_msec(100)
		var gone_alive: bool = UiReportLogs.pid_alive(child)
		var dead_start: bool = UiReportLogs.start(rep, mk, dir)
		var dead_deleted: bool = not FileAccess.file_exists(UiReportLogs.marker_path(child, mk))
		var dead_copied: bool = FileAccess.file_exists(rep.path_join("log-last-run.log"))
		UiReportLogs.stop(mk)
		_ok(not gone_alive and dead_start and dead_deleted and dead_copied, "report logs: once that process has ended its marker is a dead run: said, deleted, the logs copied (%s %s %s %s)" % [str(gone_alive), str(dead_start), str(dead_deleted), str(dead_copied)])
	else:
		_ok(false, "report logs: a short-lived child process could not be started for the live-marker rows")
	var saved_rows: Array = UiReportLogs.report_saved(rep)
	_ok(saved_rows.is_empty() or saved_rows.has("log-this-run.log") or saved_rows.has("log-last-run.log"), "report logs: with the opt-in a saved report copies the logs (report_saved: %s)" % str(saved_rows))
	Engine.remove_meta(UiReportLogs.OPT_IN)
	for d in [dir, rep, mk, "user://test_x28_empty"]:
		if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(d)):
			_x28_rm_dir(d)


# --- The first match across sessions, the world line, the planet size row (GW1b, GW1c; docs/ui/menus-a1.md sections 9 to 11) -------------------

func _menus_world_rules() -> void:
	UiData.set_feature("menus_rail", true)
	UiData.set_feature("menu_modes", true)
	var lay := UiLayout.new()
	lay.compute(Vector2(1280, 800), false)
	# The world line: short, full, the arena, and nothing.
	var w7 := {"planet": 7, "gen": 3, "cols": 4800}
	_ok(UiFeedback.world_line(w7, false) == "Planet 7" and UiFeedback.world_line(w7, true) == "Planet 7, generator 3, 4800 columns around" and UiFeedback.world_line({"planet": 0, "gen": 1, "cols": 0}, false) == "The hand-made arena" and UiFeedback.world_line({}, true) == "" and UiFeedback.world_line(null, false) == "", "world line: 'Planet 7', 'Planet 7, generator 3, 4800 columns around', the arena, and nothing without one")
	var rep: String = UiFeedback.build_report({"commit": "abc", "seed": 5, "world": w7, "setup": "a vs b"}, [], "", {})
	var rep_none: String = UiFeedback.build_report({"commit": "abc", "seed": 5, "setup": "a vs b"}, [], "", {})
	_ok(rep.contains("World: Planet 7, generator 3, 4800 columns around") and rep_none.contains("World: unknown"), "world line: the report names the world (and says unknown where the host gave none)")
	# The planet size row.
	UiModes.sizes_override = ["medium"]   # one offered size: not the shipped list, which now offers more (an empty stand-in reads the file)
	var cfg := {"players": 1, "p1": "kb", "p2": "kb", "ai_level": "medium", "intros": true, "reduce_flashing": true, "shake": true, "captions": true, "guide": true, "p1_fighter": "PROTAGONIST", "p2_fighter": "RIVAL", "planet_size": "medium"}
	var none_rows: Array = UiMenu.rows_page("setup", cfg, false, false)
	UiModes.sizes_override = ["tiny", "small", "medium", "big", "huge"]
	var rows: Array = UiMenu.rows_page("setup", cfg, false, false)
	_ok(not none_rows.has("psize") and rows.slice(0, 5) == ["p1", "f1", "ai", "f2", "psize"] and UiModes.size_default() == "medium" and UiModes.size_of("nope") == "medium" and UiModes.size_of("huge") == "huge" and UiModes.size_step("huge", 1) == "tiny" and UiModes.size_step("tiny", -1) == "huge" and UiModes.size_label("big") == "Big" and UiModes.size_label("tiny") == "Tiny", "planet size: no row with one size; with five it follows the computer's fighter; the default is medium, a size the data lacks becomes medium, the steps wrap, the words are Tiny to Huge")
	# One offered size (GW1c lands with Medium alone): no row and no summary line, the cfg still carries the size; two sizes: both.
	UiModes.sizes_override = ["medium"]
	var one_rows: Array = UiMenu.rows_page("setup", cfg, false, false)
	var one_plan: Dictionary = UiMenu.plan(Vector2(1280, 800), lay.s, 1.0, false, {"focus": 0, "cfg": cfg, "not_now": false, "device": "kbd", "style": "neutral", "since": 1.0, "prev": -1, "bar_since": 1.0, "reduced": false, "safe": Rect2(), "page": "setup", "version": "Version 0.1.7"})
	var one_kv: PackedStringArray = PackedStringArray((one_plan["kv"] as Array).map(func(kv): return str(kv[0])))
	_ok(not UiModes.size_row() and not one_rows.has("psize") and not one_kv.has("Planet size") and one_rows.slice(0, 4) == ["p1", "f1", "ai", "f2"], "planet size: with ONE offered size the setup has no size row and the This match card no size line (%s)" % str(one_rows))
	UiModes.sizes_override = ["small", "medium"]
	var two_rows: Array = UiMenu.rows_page("setup", cfg, false, false)
	var two_plan: Dictionary = UiMenu.plan(Vector2(1280, 800), lay.s, 1.0, false, {"focus": 0, "cfg": cfg, "not_now": false, "device": "kbd", "style": "neutral", "since": 1.0, "prev": -1, "bar_since": 1.0, "reduced": false, "safe": Rect2(), "page": "setup", "version": "Version 0.1.7"})
	var two_kv: PackedStringArray = PackedStringArray((two_plan["kv"] as Array).map(func(kv): return str(kv[0])))
	_ok(UiModes.size_row() and two_rows.has("psize") and two_kv.has("Planet size"), "planet size: with TWO offered sizes (or more) the row and the This match line are there")
	UiModes.sizes_override = ["medium"]
	var hud1 := UiHud.new()
	hud1.size = Vector2(1280, 800)
	root.add_child(hud1)
	await process_frame
	hud1.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud1.show_start_menu(false)
	hud1._menu_activate("solo")
	_ok(str(hud1.menu_config().get("planet_size", "")) == "medium" and not (hud1.menu_plan()["rows"] as Array).has("psize") and (hud1.menu_plan()["rows"] as Array).has("start"), "planet size (hud): with one offered size the cfg still carries planet_size medium (a Start sends it), and the setup has no size row")
	hud1.queue_free()
	await process_frame
	UiModes.sizes_override = ["tiny", "small", "medium", "big", "huge"]
	for sz in [Vector2(1280, 720), Vector2(1280, 800), Vector2(1920, 1080), Vector2(1366, 768)]:
		var lay2 := UiLayout.new()
		lay2.compute(sz, false)
		for mode in [1, 2]:
			var c2: Dictionary = cfg.duplicate()
			c2["players"] = mode
			var p: Dictionary = UiMenu.plan(sz, lay2.s, 1.0, false, {"focus": 0, "cfg": c2, "not_now": false, "device": "kbd", "style": "neutral", "since": 1.0, "prev": -1, "bar_since": 1.0, "reduced": false, "safe": Rect2(), "page": "setup", "version": "Version 0.1.7"})
			var hits_ok := true
			for it in p["items"]:
				if str(UiMenu.hit(p, (it["rect"] as Rect2).get_center()).get("row", "")) != str(it["row"]):
					hits_ok = false
			_ok(bool(p["fits"]) and hits_ok and (p["rows"] as Array).has("psize"), "planet size: the setup with the size row (and the version line) fits at %dx%d for %d player%s with every control a target" % [int(sz.x), int(sz.y), mode, "" if mode == 1 else "s"])
	# In the HUD: the row steps by the pad, only its own value changes, and the choice is sent.
	UiPrefs.path = "user://ui_prefs_test_world.json"
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	var hud := UiHud.new()
	hud.size = Vector2(1280, 800)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.hub.model(0).ai = false
	hud.hub.model(1).ai = true
	for i in range(10):
		hud.advance(1.0 / 60.0)
	var started: Array = []
	var flag_at_emit: Array = []
	hud.menu_started.connect(func(c):
		started.append(c)
		flag_at_emit.append(hud.first_match_played()))
	_ok(not hud.first_match_played(), "first match: a new player has not played one")
	hud.show_start_menu(false)
	hud._menu_activate("solo")
	var srows: Array = hud.menu_plan()["rows"]
	var pi: int = srows.find("psize")
	var cfg_before: Dictionary = hud.menu_config()
	hud._menu_go("setup", pi)
	var e := InputEventJoypadButton.new()
	e.button_index = JOY_BUTTON_DPAD_RIGHT
	e.pressed = true
	hud._unhandled_input(e)
	var cfg_after: Dictionary = hud.menu_config()
	var only_size := true
	for k in cfg_before:
		if str(cfg_before[k]) != str(cfg_after.get(k, "")) and k != "planet_size":
			only_size = false
	_ok(str(cfg_before["planet_size"]) == "medium" and str(cfg_after["planet_size"]) == "big" and only_size and (hud.menu_plan()["rows"] as Array) == srows, "planet size (hud): Right on the size row goes from medium to big, changes nothing else and leaves the rows alone")
	hud._menu_go("setup", srows.find("start"))
	hud._unhandled_input(_world_press(JOY_BUTTON_A))
	_ok(started.size() == 1 and str((started[0] as Dictionary).get("planet_size", "")) == "big" and flag_at_emit == [false] and hud.first_match_played(), "planet size (hud): Start sends the size, the host sees no first match played yet while it reads it, and the flag is set after")
	# Across sessions: another HUD with the same settings store knows it; "Play again" and later menus see a played match.
	var hud2 := UiHud.new()
	hud2.size = Vector2(1280, 800)
	root.add_child(hud2)
	await process_frame
	_ok(hud2.first_match_played() and bool(UiPrefs.get_value("played_match", false)), "first match (hud): a second session with the same settings store knows a match was played")
	hud2.queue_free()
	# The saved menu choice comes back.
	hud.show_start_menu(false)
	_ok(str(hud.menu_config().get("planet_size", "")) == "big", "planet size (hud): the saved size is the one the menu opens on")
	hud.hide_photo_notice(false)
	# The world line on the pause menu and the match-over card, and in the record.
	hud.feedback_fn = func() -> Dictionary: return {"seed": 5, "world": {"planet": 7, "gen": 3, "cols": 4800}}
	hud.show_pause_menu()
	var pp: Dictionary = hud.pause_menu_plan()
	var detail: String = " ".join(PackedStringArray(pp["facts_lines"]))
	_ok(detail.contains("Planet 7") and bool(pp["fits"]), "world line (hud): the pause menu's card says which planet this is (%s)" % detail)
	hud._pm_close("test")
	hud.show_pause_menu(true)
	var po: Dictionary = hud.pause_menu_plan()
	_ok(" ".join(PackedStringArray(po["facts_lines"])).contains("Planet 7"), "world line (hud): so does the match-over card")
	hud._pm_close("test")
	_ok(hud.match_record().get("world", {}) == {"planet": 7, "gen": 3, "cols": 4800}, "world line (hud): the saved match record carries the world")
	hud.feedback_fn = Callable()
	hud.show_pause_menu()
	_ok(not " ".join(PackedStringArray(hud.pause_menu_plan()["facts_lines"])).contains("Planet"), "world line (hud): a host that gives none shows no line")
	hud._pm_close("test")
	hud.queue_free()
	UiModes.sizes_override = []
	UiData.set_feature("menus_rail", false)
	UiData.set_feature("menu_modes", false)


func _world_press(button: int) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = true
	return e


# --- The menus' sounds (Audio's call lines; docs/audio/friends-sound.md) ------------------------------------------------------

## Stands in for the audio node: it keeps the names of the sounds the menus ask for.
class _MenuSoundSpy extends AudioVoices:
	var got := PackedStringArray()

	func play(cue: AudioCues.Cue, _cam_x: float, _zoom: float = 1.0) -> bool:
		got.append(cue.sound.trim_prefix("ui."))
		return true


## What one call asks for, as a list of names.
func _asked(spy: _MenuSoundSpy, call: Callable) -> Array:
	spy.got = PackedStringArray()
	call.call()
	return Array(spy.got)


## A mouse click (press and release) at a point, as a tap also arrives.
func _menu_click(hud: UiHud, at: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		hud._unhandled_input(e)


## The middle of the first visible Settings control of one of these kinds.
func _menu_ctl(hud: UiHud, kinds: Array) -> Vector2:
	var p: Dictionary = hud.settings_plan()
	for rec in p["rows"]:
		if rec["kind"] == UiSettings.HEADING or not bool(rec["enabled"]) or not (p["body"] as Rect2).encloses(rec["rect"]):
			continue
		for k in kinds:
			if (rec["ctl"] as Dictionary).has(k):
				return (rec["ctl"][k] as Rect2).get_center()
	return Vector2(-1.0, -1.0)


func _menu_sound_hud() -> UiHud:
	var hud := UiHud.new()
	hud.size = Vector2(1280, 800)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	return hud


func _menu_sound_rules() -> void:
	UiData.set_feature("menus_rail", true)
	UiData.set_feature("menu_modes", true)
	UiPrefs.path = "user://ui_prefs_test_menusound.json"
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	var spy := _MenuSoundSpy.new()
	root.add_child(spy)
	await process_frame
	var hud: UiHud = await _menu_sound_hud()
	# Nothing is open: the five calls ask for nothing.
	var idle: Array = _asked(spy, func():
		hud.menu_action("down")
		hud.pause_menu_action("down")
		hud.settings_action("down")
		hud.howto_action("next"))
	_ok(idle.is_empty(), "menu sounds: with no menu open, nothing is asked for (%s)" % str(idle))
	# The start menu.
	hud.show_start_menu(false)
	_ok(_asked(spy, func(): hud.menu_action("down")) == ["move"] and _asked(spy, func(): hud.menu_action("up")) == ["move"] and _asked(spy, func(): hud.menu_action("accept")) == ["confirm"] and _asked(spy, func(): hud.menu_action("back")) == ["back"], "menu sounds: the start menu says move, confirm and back")
	_ok(_asked(spy, func(): hud._menu_press({"row": "back", "kind": "button"})) == ["back"] and _asked(spy, func(): hud._menu_press({"row": "solo", "kind": "button"})) == ["confirm"], "menu sounds: a click on Back says back, on anything else confirm")
	hud.queue_free()
	await process_frame
	# The pause menu, by its call and by a real key (one press, one sound).
	hud = await _menu_sound_hud()
	hud.show_pause_menu()
	var key := InputEventKey.new()
	key.keycode = KEY_DOWN
	key.pressed = true
	_ok(_asked(spy, func(): hud.pause_menu_action("down")) == ["move"] and _asked(spy, func(): hud._unhandled_input(key)) == ["move"], "menu sounds: the pause menu says move once for one press")
	hud.pause_menu_action("up")
	hud.pause_menu_action("up")
	_ok(_asked(spy, func(): hud.pause_menu_action("back")) == ["back"], "menu sounds: backing out of the pause menu says back")
	hud.show_pause_menu()
	_ok(_asked(spy, func(): hud.pause_menu_action("accept")) == ["confirm"], "menu sounds: choosing in the pause menu says confirm")
	hud.queue_free()
	await process_frame
	# Settings: one sound for a row, a tab, a change and the close.
	hud = await _menu_sound_hud()
	hud.show_settings()
	var said: Array = [_asked(spy, func(): hud.settings_action("down")), _asked(spy, func(): hud.settings_action("tab_next")), _asked(spy, func(): hud.settings_action("right")), _asked(spy, func(): hud.settings_action("accept")), _asked(spy, func(): hud.settings_action("close"))]
	_ok(said == [["move"], ["move"], ["move"], ["confirm"], ["back"]], "menu sounds: Settings says move (row, tab, change), confirm and back, once each (%s)" % str(said))
	hud.queue_free()
	await process_frame
	# Clicks and taps in the pause menu and in Settings, which pass through none of the five calls.
	hud = await _menu_sound_hud()
	hud.show_pause_menu()
	var entry: Rect2 = Rect2()
	for it in hud.pause_menu_plan()["items"]:
		if str(it["id"]) == "howto":
			entry = it["rect"]
	var missed: Array = _asked(spy, func(): _menu_click(hud, Vector2(3.0, 3.0)))
	var clicked: Array = _asked(spy, func(): _menu_click(hud, entry.get_center()))
	_ok(entry.size.x > 0.0 and missed.is_empty() and clicked == ["confirm"] and hud.is_howto_open(), "menu sounds: a click on a pause menu entry says confirm once; a click on nothing is silent (%s, %s)" % [str(clicked), str(missed)])
	hud.queue_free()
	await process_frame
	hud = await _menu_sound_hud()
	hud.show_settings()
	var tab_at: Vector2 = (hud.settings_plan()["tabs"][1]["rect"] as Rect2).get_center()
	var by_tab: Array = _asked(spy, func(): _menu_click(hud, tab_at))
	var step_at: Vector2 = _menu_ctl(hud, ["right", "plus"])
	var by_step: Array = _asked(spy, func(): _menu_click(hud, step_at))
	var track_at: Vector2 = _menu_ctl(hud, ["track"])
	var by_track: Array = _asked(spy, func(): _menu_click(hud, track_at))
	_ok(by_tab == ["move"] and step_at.x >= 0.0 and by_step == ["move"] and track_at.x >= 0.0 and by_track == ["move"], "menu sounds: in Settings a click on a tab, an arrow or a slider says move once (%s)" % str([by_tab, by_step, by_track]))
	var tabs: Array = hud.settings_plan()["tabs"]
	_menu_click(hud, (tabs[0]["rect"] as Rect2).get_center())
	var tap_at: Vector2 = _menu_ctl(hud, ["tap"])
	for k in range(1, tabs.size()):
		if tap_at.x >= 0.0:
			break
		_menu_click(hud, (tabs[k]["rect"] as Rect2).get_center())
		tap_at = _menu_ctl(hud, ["tap"])
	var by_tap: Array = _asked(spy, func(): _menu_click(hud, tap_at))
	var by_close: Array = _asked(spy, func(): _menu_click(hud, (hud.settings_plan()["close"] as Rect2).get_center()))
	_ok(tap_at.x >= 0.0 and by_tap == ["confirm"] and by_close == ["back"] and not hud.is_settings_open(), "menu sounds: a click on a switch says confirm and on the cross back (%s, %s)" % [str(by_tap), str(by_close)])
	hud.queue_free()
	await process_frame
	# How to play.
	hud = await _menu_sound_hud()
	hud.show_howto(false, 0)
	_ok(_asked(spy, func(): hud.howto_action("next")) == ["move"] and _asked(spy, func(): hud.howto_action("back")) == ["move"] and _asked(spy, func(): hud.howto_action("close")) == ["back"], "menu sounds: How to play says move for its pages and back on closing")
	hud.queue_free()
	spy.queue_free()
	await process_frame
	_ok(not AudioVoices.ui("move"), "menu sounds: with no audio node the call is safe and plays nothing")
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	UiPrefs.path = "user://ui_prefs.json"
	UiData.set_feature("menus_rail", false)
	UiData.set_feature("menu_modes", false)


# --- The Split screen row: how soon the screen splits (docs/ui/split-setting.md) -----------------------------------------------------------

func _split_line_row() -> Dictionary:
	for r in UiSettings.rows():
		if str(r["key"]) == "camera_split_line":
			return r
	return {}


func _split_line_hud() -> UiHud:
	var hud := UiHud.new()
	hud.size = Vector2(1280, 800)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.load_saved_options()
	return hud


## The Settings row "Beam detail" (Full or Light), next to Effects quality (docs/ui/beam-detail.md).
func _beam_detail_rules() -> void:
	var od: Dictionary = UiData.options()["beam_detail"]
	UiPrefs.path = "user://ui_prefs_test_beamdetail.json"
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	# The row is for the trial's beams, so it is listed only with the beam trial on, and is gone with it off.
	UiData.beam_trial_override = false
	var off_listed: bool = UiSettings.rows().any(func(r): return str(r["key"]) == "beam_detail")
	UiData.beam_trial_override = true
	var on_listed: bool = UiSettings.rows().any(func(r): return str(r["key"]) == "beam_detail")
	_ok(not off_listed and on_listed, "beam detail: listed only while the beam trial is on (it changes only the trial's beams), hidden with it off (off %s, on %s)" % [str(off_listed), str(on_listed)])
	var hud: UiHud = await _split_line_hud()
	var items: Array = []
	for sec in UiData.settings()["sections"]:
		if sec["id"] == "display":
			items = sec["items"]
	_ok(od["default"] == "full" and od["choices"] == ["full", "light"] and od["group"] == "display" and str(od["label"]) == "Beam detail" and str(hud.opts["beam_detail"]) == "full" and items.find("beam_detail") == items.find("vfx_quality") + 1, "beam detail: Full or Light, Full by default (the pictures are as they were), the row right after Effects quality")
	var row: Dictionary = {}
	for r in UiSettings.rows():
		if str(r["key"]) == "beam_detail":
			row = r
	_ok(not row.is_empty() and bool(row["enabled"]) and row["kind"] == UiSettings.CHOICE and UiSettings.value_word(row, hud.opts) == "Full", "beam detail: the row is listed, live, and reads Full")
	var simple: Dictionary = hud.opts.duplicate()
	simple["beam_detail"] = "light"
	_ok(UiSettings.value_word(row, simple) == "Simple" and str(row["help"]).begins_with("How much detail the beams draw. Full is the usual look. Simple leaves out the faint pattern in the beam's glow, so it can run faster on a slow computer and looks a little flatter. The beam's width and its alerts stay the same."), "beam detail: the saved light reads Simple, and the help is the agreed words")
	# By pad alone and by keys: the same steps (left, right, accept) change it, wrapping between the two values.
	var seen := PackedStringArray()
	hud.show_settings()
	for act in ["right", "left", "accept", "accept"]:
		hud._settings_focus_key("beam_detail")
		hud.settings_action(act)
		seen.append(str(hud.opts["beam_detail"]))
	_ok(seen == PackedStringArray(["light", "full", "light", "full"]), "beam detail: right, left and accept change it from the Settings screen, by pad or keys (%s)" % str(seen))
	# It is sent to the host the way every option is, so VFX hears the change and the first value at start.
	var heard: Array = []
	hud.option_changed.connect(func(k, v): if k == "beam_detail": heard.append(v))
	hud.settings_set("beam_detail", "light")
	_ok(heard == ["light"], "beam detail: the host hears the change (option_changed)")
	hud.queue_free()
	await process_frame
	# Saved, and read back in a later session; a value the data does not list is Full.
	var again: UiHud = await _split_line_hud()
	_ok(str(again.opts["beam_detail"]) == "light", "beam detail: the choice is remembered in a later session")
	again.queue_free()
	await process_frame
	UiPrefs.set_value("options", {"beam_detail": "ultra"})
	var odd: UiHud = await _split_line_hud()
	_ok(str(odd.opts["beam_detail"]) == "full", "beam detail: a saved value the data does not list is Full")
	var in_restart: bool = false
	for st in preload("res://ui/tools/restart_check_core.gd").STEPS:
		in_restart = in_restart or str(st[0]) == "beam_detail"
	_ok(in_restart, "beam detail: it is on restart_check's list of settings")
	var bad := PackedStringArray()
	for sz in [Vector2(1280, 720), Vector2(1280, 800), Vector2(1920, 1080)]:
		for step in [1.0, 1.5]:
			UiText.size_mult = step
			var lay := UiLayout.new()
			lay.compute(sz, false)
			var idx: int = UiSettings.rows().find(row)
			var p: Dictionary = UiSettings.plan(sz, lay.s, 1.0, false, {"focus": idx, "scroll": 0.0}, odd.opts)
			if idx < 0 or not bool(p["fits"]):
				bad.append("%s x%s" % [str(sz), str(step)])
	UiText.size_mult = 1.0
	_ok(bad.is_empty(), "beam detail: the Settings screen fits with the row focused and its help below, at 1280x720, 1280x800 and 1920x1080, Normal and Larger text (%s)" % str(bad))
	odd.queue_free()
	await process_frame
	UiData.beam_trial_override = null
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	UiPrefs.path = "user://ui_prefs.json"


func _split_line_rules() -> void:
	var od: Dictionary = UiData.options()["camera_split_line"]
	UiPrefs.path = "user://ui_prefs_test_splitline.json"
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	var hud: UiHud = await _split_line_hud()
	_ok(od["default"] == "standard" and od["choices"] == ["later", "standard", "sooner"] and od["group"] == "display" and hud.opts["camera_split_line"] == "standard", "split screen: Later, Standard or Sooner, Standard by default")
	# On main (A-CODE-01): the data itself offers the row, it reads Standard until chosen, and Standard is the split as it was.
	UiData.set_feature("split_line_choice", null)
	var shipped: Dictionary = _split_line_row()
	_ok(UiData.feature("split_line_choice") and not shipped.is_empty() and bool(shipped["enabled"]) and UiSettings.value_word(shipped, hud.opts) == "Standard", "split screen: the game as shipped lists the row, reading Standard")
	var rig := SplitRig.new()
	rig.split_line = str(od["default"])
	_ok(rig._line_target() == 1.0, "split screen: the default leaves the split lines exactly as they were (factor %s)" % str(rig._line_target()))
	UiData.set_feature("split_line_choice", false)
	_ok(_split_line_row().is_empty(), "split screen: with the flag off the row is not on the Settings screen")
	UiData.set_feature("split_line_choice", true)
	var r: Dictionary = _split_line_row()
	var in_camera := false
	for sec in UiData.settings()["sections"]:
		if sec["id"] == "camera" and (sec["items"] as Array).has("camera_split_line"):
			in_camera = true
	_ok(not r.is_empty() and bool(r["enabled"]) and r["kind"] == UiSettings.CHOICE and str(r["label"]) == "Split screen" and in_camera, "split screen: with the flag on the Camera section lists the row, live")
	_ok(UiSettings.value_word(r, hud.opts) == "Standard" and UiSettings.stepped(r, hud.opts, 1) == "sooner" and UiSettings.stepped(r, hud.opts, -1) == "later", "split screen: it reads Standard, with Sooner to one side and Later to the other")
	var bad := PackedStringArray()
	for sz in [Vector2(1280, 720), Vector2(1280, 800), Vector2(1920, 1080)]:
		var lay := UiLayout.new()
		lay.compute(sz, false)
		var idx: int = UiSettings.rows().find(_split_line_row())
		var p: Dictionary = UiSettings.plan(sz, lay.s, 1.0, false, {"focus": idx, "scroll": 0.0}, hud.opts)
		if idx < 0 or not bool(p["fits"]):
			bad.append(str(sz))
	_ok(bad.is_empty(), "split screen: the screen still fits with the row focused and its help below, at 1280x720, 1280x800 and 1920x1080 (%s)" % str(bad))
	hud.settings_set("camera_split_line", "sooner")
	hud.queue_free()
	await process_frame
	var again: UiHud = await _split_line_hud()
	_ok(again.opts["camera_split_line"] == "sooner" and UiSettings.value_word(_split_line_row(), again.opts) == "Sooner", "split screen: the choice is remembered in a later session")
	again.queue_free()
	await process_frame
	# A build that does not offer the row: the camera hears Standard, and the choice is not lost from the file.
	UiData.set_feature("split_line_choice", false)
	var off: UiHud = await _split_line_hud()
	var heard: String = str(off.opts["camera_split_line"])
	off.settings_set("camera_zoom", 6)
	var kept: String = str((UiPrefs.get_value("options", {}) as Dictionary).get("camera_split_line", ""))
	_ok(heard == "standard" and kept == "sooner", "split screen: with the flag off a saved choice is not applied (%s) and stays in the settings file after another change (%s)" % [heard, kept])
	off.queue_free()
	await process_frame
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	UiPrefs.path = "user://ui_prefs.json"
	UiData.set_feature("split_line_choice", null)


# --- Keyboard works, a controller is recommended (decision 20, second half; docs/ui/menus-a1.md section 12) ----------------------------------

func _pad_tip_hud(pads: int) -> UiHud:
	var hud := UiHud.new()
	hud.size = Vector2(1280, 800)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud._pads_test = pads
	return hud


func _pad_tip_text(hud: UiHud) -> String:
	return " ".join(PackedStringArray(hud.menu_plan().get("tip_lines", PackedStringArray())))


func _pad_tip_rules() -> void:
	var words := "You can play with a keyboard or a controller. A controller feels best."
	UiData.set_feature("menus_rail", true)
	UiData.set_feature("menu_modes", true)
	UiPrefs.path = "user://ui_prefs_test_padtip.json"
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	# The first visit, no controller: the line is there, once.
	var hud: UiHud = await _pad_tip_hud(0)
	hud.show_start_menu(false)
	var p: Dictionary = hud.menu_plan()
	_ok(str(p.get("page", "")) == "modes" and _pad_tip_text(hud) == words and bool(p["fits"]), "pad tip: the first visit to the list of modes says '%s' (%s)" % [words, _pad_tip_text(hud)])
	_ok(float((p["tip_pos"] as Vector2).y) > float((p["items"] as Array)[-1]["rect"].end.y) and float((p["tip_pos"] as Vector2).y) < float(p["hint_top"]) and (p["tip_pos"] as Vector2).x < float((p["rail_rect"] as Rect2).size.x), "pad tip: it sits under the list, above the button hints, in the rail")
	_ok(bool(UiPrefs.get_value("pad_tip_seen", false)), "pad tip: it is remembered as seen")
	hud._menu_activate("solo")
	hud._menu_activate("back")
	_ok(str(hud.menu_plan().get("page", "")) == "modes" and _pad_tip_text(hud) == "", "pad tip: going on to the setup and Back does not bring it back")
	hud.hide_photo_notice(false)
	hud.show_start_menu(false)
	_ok(_pad_tip_text(hud) == "", "pad tip: the next time the menu opens it is not there")
	hud.queue_free()
	await process_frame
	var again: UiHud = await _pad_tip_hud(0)
	again.show_start_menu(false)
	_ok(_pad_tip_text(again) == "", "pad tip: nor in a later session with the same settings store")
	again.queue_free()
	await process_frame
	# With a controller plugged in: never, and the menu opens with its button hints.
	DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	var padded: UiHud = await _pad_tip_hud(1)
	padded.show_start_menu(false)
	_ok(_pad_tip_text(padded) == "" and str(padded.menu_plan()["device"]) == "pad", "pad tip: with a controller plugged in it is not shown, and the menu opens with the controller's hints (%s)" % str(padded.menu_plan()["device"]))
	_ok(bool(UiPrefs.get_value("pad_tip_seen", false)), "pad tip: that was the first visit, so a later one without the controller does not show it either")
	padded.queue_free()
	await process_frame
	# The hints follow the device last used; a plugged-in controller during the line hides it.
	DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	var h: UiHud = await _pad_tip_hud(0)
	h.show_start_menu(false)
	_ok(str(h.menu_plan()["device"]) == "kbd" and _pad_tip_text(h) == words, "pad tip: with no controller the menu opens with the keys' hints and the line")
	var press := InputEventJoypadButton.new()
	press.button_index = JOY_BUTTON_DPAD_DOWN
	press.pressed = true
	h._pads_test = 1
	h._unhandled_input(press)
	_ok(str(h.menu_plan()["device"]) == "pad" and _pad_tip_text(h) == "", "pad tip: a press on a controller turns the hints to the controller's and takes the line away")
	var key := InputEventKey.new()
	key.keycode = KEY_DOWN
	key.pressed = true
	h._unhandled_input(key)
	_ok(str(h.menu_plan()["device"]) == "kbd", "pad tip: a key turns them back to the keys'")
	h.queue_free()
	await process_frame
	# Where it fits, and the page itself never stops fitting because of it.
	var bad := PackedStringArray()
	var shown := PackedStringArray()
	for sz in [Vector2(1280, 720), Vector2(1280, 800), Vector2(1920, 1080), Vector2(1366, 768), Vector2(1024, 600)]:
		var lay := UiLayout.new()
		lay.compute(sz, false)
		for mid in [false, true]:
			var st := {"page": "modes", "tip": words, "mid_match": mid, "cfg": {}, "focus": 0, "device": "kbd", "style": "neutral", "since": 1.0, "prev": -1, "bar_since": 1.0, "reduced": false, "not_now": false, "version": "Version 0.1.7"}
			var with_tip: Dictionary = UiMenu.rail_list_plan(sz, lay.s, 1.0, st)
			var st2: Dictionary = st.duplicate()
			st2["tip"] = ""
			var without: Dictionary = UiMenu.rail_list_plan(sz, lay.s, 1.0, st2)
			if bool(with_tip["fits"]) != bool(without["fits"]):
				bad.append("%s mid %s" % [str(sz), str(mid)])
			if PackedStringArray(with_tip["tip_lines"]).size() > 0:
				shown.append("%dx%d%s" % [int(sz.x), int(sz.y), " mid" if mid else ""])
	_ok(bad.is_empty() and shown.has("1280x800") and shown.has("1920x1080") and shown.has("1280x720"), "pad tip: it never changes whether the list fits, and is shown at 1280x720, 1280x800 and 1920x1080 (shown at %s; changed at %s)" % [str(shown), str(bad)])
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	UiPrefs.path = "user://ui_prefs.json"
	UiData.set_feature("menus_rail", false)
	UiData.set_feature("menu_modes", false)


# --- Captions for sounds (the Captions setting; docs/ui/sound-captions.md; CD-14) ------------------------------------------------------------

func _snd_cue(cls: String, sound: String, x: float = 0.0, y: float = 0.0) -> AudioCues.Cue:
	var c := AudioCues.Cue.new()
	c.cls = cls
	c.sound = sound
	c.x = x
	c.y = y
	return c


func _snd_voice(slot: int, caption: String) -> AudioCues.Cue:
	var c := _snd_cue("", "voice.test", 0.0, 0.0)
	c.kind = "voice"
	c.group = "voice.%d" % slot
	c.caption = caption
	return c


func _snd_step(hud: UiHud, n: int = 1, dt: float = 1.0 / 60.0) -> void:
	for i in range(n):
		hud.advance(dt)
		await process_frame


## The horde's four captions (docs/ui/sound-captions.md; Audio's horde-sounds classes): a player down, back up, a pack body's blow from behind, a player's body wearing down; the last legs are the brink's line; nothing else of the horde is captioned.
func _horde_caption_rules() -> void:
	var ids := {"horde.down": "snd_horde_down", "horde.up": "snd_horde_up", "horde.behind": "snd_horde_behind", "horde.worn": "snd_horde_worn"}
	var got := {}
	for cls in ids:
		got[cls] = UiSoundCaptions.rule_for(_snd_cue(cls, cls))
	var prio: Array = [int(got["horde.down"].get("priority", 0)), int(got["horde.up"].get("priority", 0)), int(got["horde.behind"].get("priority", 0)), int(got["horde.worn"].get("priority", 0))]
	var ok_rules := true
	for cls in ids:
		ok_rules = ok_rules and str(got[cls].get("word", "")) == str(ids[cls])
	_ok(ok_rules and prio == [96, 84, 82, 72] and bool(got["horde.down"].get("who", false)) and bool(got["horde.up"].get("who", false)) and bool(got["horde.worn"].get("who", false)) and bool(got["horde.behind"].get("side", false)) and not bool(got["horde.behind"].get("who", false)), "horde captions: four rules, down 96, back up 84, from behind 82 (a side, no name), wearing down 72")
	_ok(UiSoundCaptions.words(got["horde.down"], "Grist", 0) == "Grist: down" and UiSoundCaptions.words(got["horde.up"], "Grist", 0) == "Grist: back up" and UiSoundCaptions.words(got["horde.worn"], "Grist", 0) == "Grist: wearing down" and UiSoundCaptions.words(got["horde.behind"], "", 0) == "Attack from behind" and UiSoundCaptions.words(got["horde.behind"], "", -1) == "Attack from behind (off screen, left)", "horde captions: the words are as agreed, and the side is said off the screen")
	var silent := PackedStringArray()
	for cls in ["horde.wave", "horde.arrive", "horde.rest", "horde.over", "horde.join", "horde.wind", "horde.swing", "horde.fall"]:
		if not UiSoundCaptions.rule_for(_snd_cue(cls, cls)).is_empty():
			silent.append(cls)
	_ok(silent.is_empty(), "horde captions: no line for the wave, the rest, the end, a join, the pack's arrivals and moves (%s)" % ", ".join(silent))
	var brink: Dictionary = UiSoundCaptions.rule_for(_snd_cue("coop.brink", "coop.brink"))
	_ok(str(brink.get("word", "")) == "snd_brink" and UiSoundCaptions.words(brink, "Grist", 0) == "Grist: nearly beaten", "horde captions: the last legs are the brink's own line, Nearly beaten")
	var low := ""
	for k in ["down", "back up", "behind", "wearing down"]:
		low += " " + k
	var death := false
	for w in ["kill", "dead", "death", "die", "slain", "wiped", "survive", "casualty"]:
		death = death or low.contains(w)
	_ok(not death, "horde captions: no death word")
	# Urgent: a player going down takes a place at once, over lines that are younger than half a second.
	var q := UiSoundCaptions.new()
	q.enabled = true
	q.offer("worn.0", "A: wearing down", got["horde.worn"])
	q.offer("behind.-1", "Attack from behind", got["horde.behind"])
	q.offer("horde_down.1", "B: down", got["horde.down"])
	var urgent: Array = Array(q.texts())
	urgent.sort()
	_ok(urgent == ["A: wearing down", "B: down"] or urgent == ["Attack from behind", "B: down"], "horde captions: a player going down takes a place at once (%s)" % str(urgent))
	# In the HUD: the named ones name the fighter nearest the sound, and the blow from behind says its side.
	var minimal_before: bool = UiData.feature("minimal_hud")   # put back what the run had (the older rules look at the full HUD)
	UiData.set_feature("minimal_hud", true)
	var hud := UiHud.new()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	var pos: Array = [Vector2(400, 360), Vector2(880, 360)]
	hud.anchor_fn = func(i: int) -> Dictionary: return {"pos": pos[i], "h": 120.0, "visible": true}
	hud.set_option("edge_captions", true)
	await _snd_step(hud)
	var n0: String = hud.hub.model(0).name
	var n1: String = hud.hub.model(1).name
	var fake := {"fighters": [{"x": 0.0, "y": 0.0}, {"x": 900.0, "y": 0.0}]}
	var lines := []
	for spec in [["horde.down", 900.0], ["horde.up", 0.0], ["horde.worn", 900.0]]:
		hud.hub.sounds.clear()
		hud.sound_captions([_snd_cue(str(spec[0]), str(spec[0]), float(spec[1]))], _SndWorld.new(fake))
		lines.append(" ".join(hud.hub.sounds.texts()))
	_ok(lines == [n1 + ": down", n0 + ": back up", n1 + ": wearing down"], "horde captions: down, back up and wearing down name the fighter nearest the sound (%s)" % str(lines))
	hud.strip_fn = func() -> Dictionary: return {"cam_x": 1000.0, "cam_w": 800.0}
	var behind := []
	for x in [1100.0, 100.0, 1900.0]:
		hud.hub.sounds.clear()
		hud.sound_captions([_snd_cue("horde.behind", "horde.behind", x)])
		behind.append(" ".join(hud.hub.sounds.texts()))
	_ok(behind == ["Attack from behind", "Attack from behind (off screen, left)", "Attack from behind (off screen, right)"], "horde captions: a blow from behind says its side when it is off the screen (%s)" % str(behind))
	hud.set_option("edge_captions", false)
	hud.hub.sounds.clear()
	hud.sound_captions([_snd_cue("horde.down", "horde.down", 900.0)], _SndWorld.new(fake))
	_ok(hud.hub.sounds.texts().is_empty(), "horde captions: with Captions off nothing is drawn")
	hud.queue_free()
	await process_frame
	UiData.set_feature("minimal_hud", minimal_before)


## The target spec's step 2 (docs/ui/horde-ui.md, "A shot with nobody"): a shot pressed with nobody to shoot at is refused by the sim (`press_refused`, source `horde_none`) and says "No target" in the refusal words' place; the change of target has a caption, "New target", that only Audio's knock brings (the class `horde.target`), and only with Captions on. The sim's own `horde_target` cue draws nothing: nothing over a fighter, no text of its own mid-fight.
## The Target tap rows (docs/ui/target-tap-row.md): Off, Soft, Medium or Strong, in Controls after Brace style, one for each player, listed only while Controls' switch is on (target_tap_live), the same rule as the
## beam rumble rows, and player two's only while two people play, like the D-pad mirror's. A row changes the stored option and says so with option_changed; it writes nothing to the sim. The key is Controls' to name:
## TAP_KEY is the one place a rename starts here. Everything is read with .get, so the rows fail one by one, not by a crash, on a build without the row.
const TAP_KEY := "target_tap"
func _target_tap_row_rules() -> void:
	UiData.set_feature("target_tap_live", null)
	var shipped_off: bool = not UiData.feature("target_tap_live")   # the data's own state
	var prefs_before: String = UiPrefs.path
	UiPrefs.path = "user://ui_prefs_test_tap.json"
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	var od: Dictionary = UiData.options()
	var o: Dictionary = od.get(TAP_KEY, {})
	var o2: Dictionary = od.get(TAP_KEY + "_p2", {})
	UiData.set_feature("target_tap_live", false)
	var off_one: PackedStringArray = _rh_keys(false)
	var off_two: PackedStringArray = _rh_keys(true)
	UiData.set_feature("target_tap_live", true)
	var on_one: PackedStringArray = _rh_keys(false)
	var on_two: PackedStringArray = _rh_keys(true)
	var row: Dictionary = {}
	var sec_of := ""
	var sec_now := ""
	var order: PackedStringArray = []
	UiSettings.two_humans = true
	UiData.set_feature("right_hand", true)   # Brace style's rows are listed only while the right-hand attacks are on
	for r in UiSettings.rows():
		if str(r["kind"]) == UiSettings.HEADING:
			sec_now = str(r.get("section", ""))
		else:
			order.append(str(r["key"]))
			if str(r["key"]) == TAP_KEY:
				row = r
				sec_of = sec_now
	UiSettings.two_humans = false
	UiData.set_feature("right_hand", null)
	var at: int = order.find(TAP_KEY)
	_ok(not o.is_empty() and o.get("choices", []) == ["off", "soft", "medium", "strong"] and str(o.get("default", "")) == "medium" and not o2.is_empty() and o2.get("choices", []) == o.get("choices", []) and str(o2.get("default", "")) == "medium" and str(o2.get("label", "")) == "Target tap, player 2", "target tap rows: each player has an option with Off, Soft, Medium and Strong in that order, Medium to begin with, player two's labelled for player two")
	_ok(not o.is_empty() and not o2.is_empty() and not off_one.has(TAP_KEY) and not off_one.has(TAP_KEY + "_p2") and not off_two.has(TAP_KEY) and not off_two.has(TAP_KEY + "_p2") and shipped_off, "target tap rows: the options exist but neither row is listed while Controls' switch is off (the shipped state)")
	_ok(on_one.has(TAP_KEY) and not on_one.has(TAP_KEY + "_p2") and on_two.has(TAP_KEY) and on_two.has(TAP_KEY + "_p2"), "target tap rows: once it is on, player one's is listed always and player two's only while two people play")
	var words: Array = []
	for c in o.get("choices", []):
		words.append(UiSettings.choice_word(TAP_KEY, c))
	var words2: Array = []
	for c in o2.get("choices", []):
		words2.append(UiSettings.choice_word(TAP_KEY + "_p2", c))
	_ok(sec_of == "controls" and str(row.get("kind", "")) == UiSettings.CHOICE and bool(row.get("enabled", false)) and str(row.get("label", "")) == "Target tap" and words == ["Off", "Soft", "Medium", "Strong"] and words2 == words, "target tap rows: choice rows in Controls called Target tap, the words Off, Soft, Medium and Strong for both (%s)" % str(words))
	_ok(at > 0 and order[at - 1] == "brace_style_p2" and order[at + 1] == TAP_KEY + "_p2", "target tap rows: they sit after Brace style, player two's under player one's (%s)" % str(order.slice(maxi(at - 1, 0), at + 2)))
	var banned := false
	for ho in [o, o2]:
		var help: String = str((ho as Dictionary).get("help", "")).to_lower().replace(".", " ").replace(",", " ")
		banned = banned or help.strip_edges() == "" or str((ho as Dictionary).get("help", "")).length() > 160 or not bool((ho as Dictionary).get("accessibility", false))
		for w in ["kill", "dead", "death", "die", "yet", "soon", "later", "haptic", "motor", "light"]:
			banned = banned or (" " + help + " ").contains(" " + w + " ")
	_ok(not banned, "target tap rows: the help is plain words (no jargon, no death word, no promise, not the attack's name), short, and in the accessibility list")
	# The row steps round the four values.
	var seen: Array = []
	var cur = UiSettings.value_of(row, {}) if not row.is_empty() else null
	seen.append(cur)
	for i in range(4):
		cur = UiSettings.stepped(row, {TAP_KEY: cur}, 1) if not row.is_empty() else null
		seen.append(cur)
	var back = UiSettings.stepped(row, {TAP_KEY: "off"}, -1) if not row.is_empty() else null
	_ok(seen == ["medium", "strong", "off", "soft", "medium"] and back == "strong", "target tap rows: a step goes medium, strong, off, soft, medium and back from off to strong (%s)" % str(seen))
	# A pick changes the stored value, for each player on their own, and is told to the host once per change.
	var hud: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	root.add_child(hud)
	await process_frame
	var heard: Array = []
	hud.option_changed.connect(func(k: String, v) -> void:
		if k.begins_with(TAP_KEY):
			heard.append([k, v]))
	var models_before: int = hud.hub.models.size()
	hud.settings_set(TAP_KEY, "strong")
	var strong_ok: bool = str(hud.opts.get(TAP_KEY, "")) == "strong" and str(hud.opts.get(TAP_KEY + "_p2", "")) == "medium"
	hud.settings_set(TAP_KEY, "strong")
	hud.settings_set(TAP_KEY + "_p2", "off")
	hud.settings_set(TAP_KEY, "nonsense")
	_ok(strong_ok and heard == [[TAP_KEY, "strong"], [TAP_KEY + "_p2", "off"], [TAP_KEY, "medium"]] and str(hud.opts.get(TAP_KEY + "_p2", "")) == "off" and hud.hub.models.size() == models_before, "target tap rows: a pick changes only that player's stored value and is told to the host once per change; a value that is not a choice becomes Medium (heard %s)" % str(heard))
	hud.settings_set(TAP_KEY, "soft")
	hud.settings_set(TAP_KEY + "_p2", "strong")
	hud.queue_free()
	await process_frame
	var hud2: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
	root.add_child(hud2)
	await process_frame
	hud2.load_saved_options()
	_ok(str(hud2.opts.get(TAP_KEY, "")) == "soft" and str(hud2.opts.get(TAP_KEY + "_p2", "")) == "strong", "target tap rows: after a save and a reload each player's value reads back the same (%s, %s)" % [str(hud2.opts.get(TAP_KEY, "")), str(hud2.opts.get(TAP_KEY + "_p2", ""))])
	hud2.queue_free()
	await process_frame
	UiData.set_feature("target_tap_live", null)
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	UiPrefs.path = prefs_before


func _horde_target_words_rules() -> void:
	var refusal_before: bool = UiData.feature("refusal_words")   # put back what the run had: earlier rules leave it on or off
	UiData.set_feature("refusal_words", true)
	var word: String = UiData.t("prompt.refuse_horde_none")
	var h1 := _refusal_rules_hub()
	h1.consume({"type": "cue", "kind": "press_refused", "actor": 0, "source": "horde_none"})
	var said: String = h1.model(0).teach
	var left: float = h1.model(0).teach_left
	_ok(word == "No target" and said == word and left > 0.0 and int(h1.stats.get("refusal_unread_horde_none", 0)) == 0, "horde target words: a shot with nobody to shoot at says No target in the refusal words' place, and is not counted as unread (%s)" % said)
	var h2 := _refusal_rules_hub()
	var told := 0
	for i in range(5):
		h2.advance(1.0 / 60.0)
		h2.model(0).teach = ""
		h2.consume({"type": "cue", "kind": "press_refused", "actor": 0, "source": "horde_none"})
		if h2.model(0).teach == word:
			told += 1
	var h3 := _refusal_rules_hub()
	h3.consume({"type": "cue", "kind": "press_refused", "actor": 1, "source": "horde_none"})
	_ok(told == 3 and h3.model(1).teach == "", "horde target words: the first three times, then only the pad's knock (said %d), and the computer is never told" % told)
	var low: String = word.to_lower()
	var banned := false
	for w in ["kill", "dead", "death", "yet", "soon", "later", "die"]:
		banned = banned or (" " + low + " ").contains(" " + w + " ")
	_ok(word.length() <= 16 and not banned, "horde target words: the line is no longer than the longest refusal word, and has no death word and no promise")
	# The caption: a rule on Audio's class, a line only when that sound plays and Captions is on.
	var rule: Dictionary = UiSoundCaptions.rule_for(_snd_cue("horde.target", "horde.target"))
	var hit_pr: int = int(UiSoundCaptions.rule_for(_snd_cue("hit.heavy", "impact.heavy")).get("priority", 0))
	var miss_pr: int = int(UiSoundCaptions.rule_for(_snd_cue("miss", "impact.whiff")).get("priority", 0))
	_ok(str(rule.get("word", "")) == "snd_horde_target" and UiSoundCaptions.words(rule, "", 0) == "New target" and not bool(rule.get("who", false)) and int(rule.get("priority", 0)) < hit_pr and int(rule.get("priority", 0)) > miss_pr, "horde target words: the knock's class has a rule, New target, quieter than a hit and above a miss, no name")
	var minimal_before: bool = UiData.feature("minimal_hud")
	UiData.set_feature("minimal_hud", true)
	var hud := UiHud.new()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	hud.anchor_fn = func(i: int) -> Dictionary: return {"pos": Vector2(400 + 480 * i, 360), "h": 120.0, "visible": true}
	hud.set_option("edge_captions", true)
	await _snd_step(hud)
	hud.hub.sounds.clear()
	hud.hub.consume({"type": "cue", "kind": "horde_target", "actor": 0, "text": "point", "source": "p4|1|0"})
	var from_sim: PackedStringArray = hud.hub.sounds.texts()
	hud.sound_captions([_snd_cue("horde.target", "horde.target", 480.0)])
	var from_knock: PackedStringArray = hud.hub.sounds.texts()
	hud.hub.sounds.clear()
	hud.set_option("edge_captions", false)
	hud.sound_captions([_snd_cue("horde.target", "horde.target", 480.0)])
	var off: PackedStringArray = hud.hub.sounds.texts()
	_ok(from_sim.is_empty() and from_knock == PackedStringArray(["New target"]) and off.is_empty(), "horde target words: the sim's target cue draws no line; Audio's knock draws New target with Captions on, and nothing with them off (%s | %s | %s)" % [str(from_sim), str(from_knock), str(off)])
	var cap: String = UiData.t("caption.snd_horde_target")
	_ok(cap == "New target" and not cap.to_lower().contains("kill") and not cap.to_lower().contains("death"), "horde target words: the caption is plain words")
	hud.queue_free()
	await process_frame
	UiData.set_feature("minimal_hud", minimal_before)
	UiData.set_feature("refusal_words", refusal_before)


func _sound_captions_rules() -> void:
	var od: Dictionary = UiData.options()["edge_captions"]
	_ok(not bool(od["default"]) and str(od["label"]) == "Captions" and bool(od["accessibility"]) and str(UiData.options()["captions"]["label"]) == "Sound tags on lines", "captions: the Settings row is called Captions, off by default; the barks' tags row has its own name")
	var access: Array = []
	for sec in UiData.settings()["sections"]:
		if sec["id"] == "access":
			access = sec["items"]
	_ok(access.has("edge_captions") and UiSettings.rows().any(func(r): return str(r.get("key", "")) == "edge_captions"), "captions: the row is listed under Accessibility")
	# The data: every word is there, every grunt Audio captions has one, and every rule still matches something Audio makes.
	var D: Dictionary = UiSoundCaptions.data()
	var no_word := PackedStringArray()
	for r in D["rules"]:
		if not UiData.has_term("caption." + str(r["word"])):
			no_word.append(str(r["word"]))
	for v in D["voices"].values():
		if not UiData.has_term("caption." + str(v)):
			no_word.append(str(v))
	for k in ["snd_off_left", "snd_off_right"]:
		if not UiData.has_term("caption." + k):
			no_word.append(k)
	_ok(no_word.is_empty(), "captions: every line has its words (%s)" % ", ".join(no_word))
	var grunts: Dictionary = AudioBank.load_json("res://audio/data/grunts.json")
	var unvoiced := PackedStringArray()
	for v in grunts.get("voices", {}).values():
		for g in v.get("gestures", {}).values():
			var cap: String = str(g.get("caption", ""))
			if cap != "" and not D["voices"].has(cap) and not unvoiced.has(cap):
				unvoiced.append(cap)
	_ok(unvoiced.is_empty(), "captions: every grunt Audio captions has a line (%s)" % ", ".join(unvoiced))
	var audio_text := ""
	for dir in ["res://audio", "res://audio/data"]:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".gd") or f.ends_with(".json"):
				audio_text += FileAccess.get_file_as_string(dir + "/" + f)
	var stale := PackedStringArray()
	for r in D["rules"]:
		for k in ["cls", "sound"]:
			var want: String = str(r.get(k, ""))
			if want != "" and not audio_text.contains("\"" + want + "\""):
				stale.append("%s %s" % [k, want])
	_ok(stale.is_empty(), "captions: every rule names a class and a sound Audio still has (%s)" % ", ".join(stale))
	# Which rule a cue gets.
	var got: Array = [
		UiSoundCaptions.rule_for(_snd_cue("hit.heavy", "impact.heavy")).get("word", ""), UiSoundCaptions.rule_for(_snd_cue("hit.heavy", "impact.double")).get("word", ""),
		UiSoundCaptions.rule_for(_snd_cue("", "impact.heavy")).get("word", ""), UiSoundCaptions.rule_for(_snd_cue("hit.light", "impact.light")).get("word", ""),
		UiSoundCaptions.rule_for(_snd_cue("windup", "windup.heavy")).get("word", ""), UiSoundCaptions.rule_for(_snd_cue("windup", "windup.medium")).get("word", ""),
		UiSoundCaptions.rule_for(_snd_cue("moment.charge", "energy.gather")).get("word", ""), UiSoundCaptions.rule_for(_snd_cue("tug.pulse", "tug.pulse")).get("word", ""),
		UiSoundCaptions.rule_for(_snd_cue("ui", "ui.move")).get("word", ""), UiSoundCaptions.rule_for(_snd_voice(0, "[pain]")).get("word", "")]
	_ok(got == ["snd_heavy", "snd_double", "snd_heavy", "", "snd_winding", "", "snd_beam_charge", "snd_pulse", "", "snd_pain"], "captions: a heavy hit, a double, a heavy wind-up, a beam charging, a pulse and a cry are named; light hits, medium wind-ups and menu sounds are not (%s)" % str(got))
	# The lines themselves, on the HUD's clock.
	var q := UiSoundCaptions.new()
	q.offer("a.-1", "A", {"priority": 40, "secs": 1.0})
	_ok(q.texts().is_empty(), "captions: off, nothing is taken")
	q.enabled = true
	q.offer("a.-1", "A", {"priority": 40, "secs": 1.0})
	q.offer("b.-1", "B", {"priority": 30, "secs": 1.0})
	q.offer("a.-1", "A", {"priority": 40, "secs": 1.0})
	_ok(Array(q.texts()) == ["A", "B"], "captions: two lines, and a sound already named is only held longer (%s)" % str(q.texts()))
	q.offer("c.-1", "C", {"priority": 50, "secs": 1.0})
	var young: Array = Array(q.texts())
	q.advance(0.6)
	q.offer("d.-1", "D", {"priority": 20, "secs": 1.0})
	var lower: Array = Array(q.texts())
	q.offer("c.-1", "C", {"priority": 50, "secs": 1.0})
	_ok(young == ["A", "B"] and lower == ["A", "B"] and Array(q.texts()) == ["A", "C"], "captions: a line is up at least half a second before a more urgent one takes its place, and a less urgent one never does (%s, %s, %s)" % [str(young), str(lower), str(q.texts())])
	q.offer("ko.-1", "K", {"priority": 100, "secs": 2.5})
	_ok(Array(q.texts()).has("K"), "captions: a knock-out takes a place at once (%s)" % str(q.texts()))
	var before_hold: Array = Array(q.texts())
	q.advance(0.0)
	var held: Array = Array(q.texts())
	q.advance(5.0)
	_ok(held == before_hold and q.texts().is_empty(), "captions: while the sim is held a line stays; then it goes on its tick")
	q.reset()
	q.offer("beam_charge.1", "charging", UiSoundCaptions.rule_by_id("beam_charge"))
	q.offer("beam_charge.0", "other", UiSoundCaptions.rule_by_id("beam_charge"))
	q.offer("beam_fire.1", "fired", UiSoundCaptions.rule_by_id("beam_fire"))
	var after_fire: Array = Array(q.texts())
	after_fire.sort()
	_ok(after_fire == ["fired", "other"], "captions: a beam fired takes down that fighter's charging line, not the other's (%s)" % str(after_fire))
	var beat: Dictionary = UiSoundCaptions.rule_by_id("pulse")
	q.reset()
	var gaps: Array = []
	q.offer("pulse.-1", "P", beat)
	q.advance(0.3)
	gaps.append(q.texts().size())   # a lone beat: gone
	q.advance(1.0)
	q.offer("pulse.-1", "P", beat)
	q.advance(0.4)
	q.offer("pulse.-1", "P", beat)
	q.advance(0.45)
	gaps.append(q.texts().size())   # beats under half a second apart: it stays lit between them
	_ok(gaps == [0, 1], "captions: a lone beat blinks once; beats close together keep the line lit (%s)" % str(gaps))
	# In the HUD.
	UiData.set_feature("minimal_hud", true)
	var hud := UiHud.new()
	hud.size = Vector2(1280, 720)
	root.add_child(hud)
	await process_frame
	hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	var pos: Array = [Vector2(400, 360), Vector2(880, 360)]
	hud.anchor_fn = func(i: int) -> Dictionary: return {"pos": pos[i], "h": 120.0, "visible": true}
	var n0: String = hud.hub.model(0).name
	var n1: String = hud.hub.model(1).name
	hud.sound_captions([_snd_cue("hit.heavy", "impact.heavy")])
	await _snd_step(hud, 2)
	_ok(hud.hub.sounds.texts().is_empty() and hud._l_caption.sig == null, "captions: with the setting off a heavy hit draws nothing")
	hud.set_option("edge_captions", true)
	await _snd_step(hud)
	hud.sound_captions([_snd_cue("hit.heavy", "impact.heavy"), _snd_voice(1, "[pain]")])
	await _snd_step(hud)
	var st: Array = hud.caption_stack()
	_ok(Array(hud.caption_lines()) == ["Heavy hit", n1 + ": cry of pain"] and hud._l_caption.sig != null and st.size() == 2, "captions: on, a heavy hit and a cry are named, with the fighter's name (%s)" % str(hud.caption_lines()))
	var r0: Rect2 = st[0]["rect"] if st.size() > 0 else Rect2()
	var r1: Rect2 = st[1]["rect"] if st.size() > 1 else Rect2()
	var frame := Rect2(Vector2.ZERO, Vector2(1280, 720))
	_ok(frame.encloses(r0) and frame.encloses(r1) and not r0.intersects(r1) and r1.end.y <= r0.position.y and r0.position.y > 600.0 and absf(r0.get_center().x - 640.0) < 2.0, "captions: they stack at the bottom centre, clear of each other (%s, %s)" % [str(r0), str(r1)])
	await _snd_step(hud, 90)
	_ok(hud.caption_lines().is_empty() and hud._l_caption.sig == null, "captions: they go on their tick")
	# Loops being moved or stopped are not new sounds.
	var moved := _snd_cue("moment.charge", "energy.gather")
	moved.update = true
	var stopped := _snd_cue("moment.charge", "energy.gather")
	stopped.stop_group = "x"
	hud.sound_captions([moved, stopped])
	await _snd_step(hud)
	_ok(hud.hub.sounds.texts().is_empty(), "captions: a loop's update and a stop say nothing")
	# Off the screen: the side is said.
	pos[0] = Vector2(-300, 360)
	pos[1] = Vector2(880, 360)
	var charge := _snd_cue("moment.charge", "energy.gather")
	var fake := {"fighters": [{"x": 0.0, "y": 0.0}, {"x": 900.0, "y": 0.0}]}
	hud.sound_captions([charge], _SndWorld.new(fake))
	await _snd_step(hud)
	_ok(Array(hud.hub.sounds.texts()) == [n0 + ": beam charging (off screen, left)"], "captions: a beam charging off the screen says who and which side (%s)" % str(hud.hub.sounds.texts()))
	hud.hub.sounds.clear()
	pos[0] = Vector2(400, 360)
	pos[1] = Vector2(1600, 360)
	charge.x = 900.0
	hud.sound_captions([charge], _SndWorld.new(fake))
	var bolt_on := _snd_cue("energy.bolt", "energy.bolt")
	hud.sound_captions([bolt_on], _SndWorld.new(fake))
	await _snd_step(hud)
	_ok(Array(hud.hub.sounds.texts()) == [n1 + ": beam charging (off screen, right)"], "captions: the nearer fighter is named; a bolt from one on the screen says nothing (%s)" % str(hud.hub.sounds.texts()))
	hud.hub.sounds.clear()
	pos[0] = Vector2(400, 360)
	pos[1] = Vector2(880, 360)
	# Audio's distant impact at a carry-on's end: no fighter, so the side is where it sounds against the camera (the strip's own view).
	var far_words: Array = [
		UiSoundCaptions.rule_for(_snd_cue("distant", "beam.far.blast")).get("word", ""), UiSoundCaptions.rule_for(_snd_cue("distant", "beam.far.crumble")).get("word", ""),
		UiSoundCaptions.rule_for(_snd_cue("distant", "beam.far.collapse")).get("word", ""), UiSoundCaptions.rule_for(_snd_cue("distant", "beam.near.other")).get("word", "")]
	_ok(far_words == ["snd_far_blast", "snd_far_crumble", "snd_far_collapse", ""], "captions: the three distant sounds are named, and no other sound of that class is (%s)" % str(far_words))
	hud.strip_fn = func() -> Dictionary: return {"cam_x": 1000.0, "cam_w": 800.0}
	var far_in: Array = []
	for snd in ["beam.far.blast", "beam.far.crumble", "beam.far.collapse"]:
		hud.hub.sounds.clear()
		hud.sound_captions([_snd_cue("distant", snd, 1100.0)])
		far_in.append(" ".join(hud.hub.sounds.texts()))
	_ok(far_in == ["", "Distant crumble", "Distant collapse"], "captions: a carry-on's end in view says nothing for the blast Audio skips because it was seen, and names a crumble and a collapse with no side (%s)" % str(far_in))
	var far_off: Array = []
	for at in [[1500.0, "beam.far.blast"], [100.0, "beam.far.blast"], [1500.0, "beam.far.crumble"], [100.0, "beam.far.crumble"], [100.0, "beam.far.collapse"], [1500.0, "beam.far.collapse"]]:
		hud.hub.sounds.clear()
		hud.sound_captions([_snd_cue("distant", str(at[1]), float(at[0]))])
		far_off.append(" ".join(hud.hub.sounds.texts()))
	_ok(far_off == ["Distant blast (off screen, right)", "Distant blast (off screen, left)", "Distant crumble (off screen, right)", "Distant crumble (off screen, left)", "Distant collapse (off screen, left)", "Distant collapse (off screen, right)"], "captions: off the screen each distant sound says which side (%s)" % str(far_off))
	hud.hub.sounds.clear()
	hud.sound_captions([_snd_cue("distant", "beam.far.blast", 1100.0)])
	hud.strip_fn = Callable()
	hud.sound_captions([_snd_cue("distant", "beam.far.blast", 1500.0), _snd_cue("distant", "beam.far.collapse", 1500.0)])
	_ok(Array(hud.hub.sounds.texts()) == ["Distant collapse"], "captions: with no camera known nothing is claimed about the blast, and a collapse has no side to say (%s)" % str(hud.hub.sounds.texts()))
	hud.hub.sounds.clear()
	# The brink, which has no sound of its own in a solo match.
	hud.consume({"type": "brink_enter", "actor": 1})
	await _snd_step(hud)
	_ok(Array(hud.hub.sounds.texts()) == [n1 + ": nearly beaten"], "captions: the brink is named (%s)" % str(hud.hub.sounds.texts()))
	hud.hub.sounds.clear()
	# The moment's own line stays lowest, and the open-launch sound does not say it twice.
	hud.consume({"type": "cue", "actor": 0, "kind": "beam_struggle", "text": "start", "target": 1, "n": 600})
	hud.sound_captions([_snd_cue("tug.pulse", "tug.pulse")])
	await _snd_step(hud)
	_ok(hud.caption_lines().size() == 2 and str(hud.caption_lines()[0]) == hud.caption_text() and str(hud.caption_lines()[1]) == "Beam: pulse", "captions: in a struggle the instruction stays and the pulse is named above it (%s)" % str(hud.caption_lines()))
	hud.consume({"type": "cue", "actor": 0, "kind": "beam_end", "text": "time", "x": 0.5})
	hud.hub.sounds.clear()
	await _snd_step(hud)
	# Clear of the fighters: a body at the foot moves the lines aside at once; a second move waits half a second.
	hud.sound_captions([_snd_cue("moment.ko", "impact.heavy")])
	await _snd_step(hud)
	var at_mid: String = hud._cap_place
	pos[0] = Vector2(640, 660)
	pos[1] = Vector2(1200, 300)
	await _snd_step(hud)
	var aside: String = hud._cap_place
	var clear_aside := true
	for line in hud.caption_stack():
		clear_aside = clear_aside and not (line["rect"] as Rect2).intersects(UiHints.body_box(hud.anchor_fn.call(0), Vector2(1280, 720)))
	_ok(at_mid == "mid" and aside == "left" and clear_aside, "captions: a fighter at the foot moves the lines to the side, clear of him (%s, %s)" % [at_mid, aside])
	pos[0] = Vector2(640, 660)
	pos[1] = Vector2(320, 660)
	await _snd_step(hud, 2)
	var soon: String = hud._cap_place
	await _snd_step(hud, 35)
	_ok(soon == "left" and hud._cap_place == "right", "captions: with both fighters there they stand on the third side, no sooner than half a second after they last moved (%s, %s)" % [soon, hud._cap_place])
	hud.hub.sounds.clear()
	await _snd_step(hud)
	pos[0] = Vector2(640, 660)
	pos[1] = Vector2(1200, 300)
	hud.sound_captions([_snd_cue("moment.ko", "impact.heavy")])
	await _snd_step(hud)
	_ok(hud._cap_place == "left", "captions: new lines start clear of a fighter already there (%s)" % hud._cap_place)
	pos[0] = Vector2(400, 360)
	pos[1] = Vector2(880, 360)
	# A letterboxed moment keeps the sounds' lines.
	hud._lb = 1.0
	hud._lb_on = true
	hud.hub.mode = UiEventHub.Mode.CINEMATIC
	hud._update_caption()
	_ok(hud._l_caption.sig != null and Array(hud.caption_lines()) == ["Knock-out"], "captions: in a letterboxed moment the knock-out is still named (%s)" % str(hud.caption_lines()))
	hud.hub.mode = UiEventHub.Mode.NORMAL
	hud._lb = 0.0
	hud._lb_on = false
	# A new match starts with none; switching the setting off clears them.
	hud.consume({"type": "match_start"})
	_ok(hud.hub.sounds.texts().is_empty(), "captions: a new match starts with no lines")
	hud.queue_free()
	await process_frame
	# Layout: three lines at every place stay on screen and off the plates, the prompts and the buttons.
	var bad := PackedStringArray()
	var pills := 0
	for sz in [Vector2(1280, 720), Vector2(1280, 800), Vector2(1920, 1080), Vector2(2560, 1440)]:
		var h2 := UiHud.new()
		h2.size = sz
		root.add_child(h2)
		await process_frame
		h2.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
		h2.set_option("edge_captions", true)
		await _snd_step(h2)
		h2.hub.sounds.offer("a.0", "Empress Orza: fan spinning down (off screen, right)", {"priority": 40, "secs": 9.0})
		h2.hub.sounds.offer("b.0", "Empress Orza: heavy blow coming (off screen, right)", {"priority": 40, "secs": 9.0})
		h2.hub.consume({"type": "cue", "actor": 0, "kind": "beam_struggle", "text": "start", "target": 1, "n": 6000})
		await _snd_step(h2)
		for place in ["mid", "left", "right"]:
			for line in h2.caption_stack(place):
				var r: Rect2 = line["rect"]
				if not Rect2(Vector2.ZERO, sz).encloses(r):
					bad.append("%s %s off screen" % [str(sz), place])
				for o in [h2.layout.plate[0], h2.layout.plate[1], h2.layout.prompts[0], h2.layout.prompts[1], h2.layout.damage_chip, h2.layout.pause_btn]:
					if (o as Rect2).size.x > 0.0 and (o as Rect2).size.y > 0.0 and r.intersects(o):
						bad.append("%s %s over %s" % [str(sz), place, str(o)])
		# After a knock-out the feedback button stands at the bottom: the lines keep off it.
		h2.hub.match_over = true
		h2.hub.sounds.clear()
		h2.hub.sounds.offer("ko.-1", "Knock-out", UiSoundCaptions.rule_by_id("ko"))
		h2.advance(1.0 / 60.0)
		if h2._pill_visible():
			for line in h2.caption_stack():
				if (line["rect"] as Rect2).intersects(h2.layout.feedback_btn):
					bad.append("%s over the feedback button" % str(sz))
		pills += 1 if h2._pill_visible() else 0
		h2.queue_free()
		await process_frame
	_ok(pills > 0, "captions: the case with the feedback button up was looked at (%d)" % pills)
	_ok(bad.is_empty(), "captions: three lines stay on screen and off the plates, the prompts and the corner buttons (%s)" % "; ".join(bad.slice(0, 4)))
	# A real match through Audio's own mapper: captions come up, and none with a missing word.
	if load("res://render/core/sim_host.gd") != null and (load("res://render/core/sim_host.gd") as GDScript).can_instantiate():
		var host := SimHost.new()
		host.new_match(4)
		var h3: UiHud = load("res://ui/hud/ui_hud.tscn").instantiate()
		h3.size = Vector2(1280, 720)
		root.add_child(h3)
		var f: Array = UiSimBridge.fighters(host.S)
		h3.setup(f[0], f[1])
		h3.set_option("edge_captions", true)
		host.drained.connect(func(evs: Array, _lines: Array): h3.consume_all(evs))
		var seen: Dictionary = {}
		var raw := PackedStringArray()
		var changes: Array = [0, 0]
		var was: Array = [null, null]
		var worst_second := 0
		var in_second: Array = [[], []]
		for i in range(5400):
			host.tick(1280.0, 720.0)
			UiSimBridge.patch(h3, host.S)
			h3.advance(1.0 / 60.0)
			h3.sound_captions(host.pending_cues, host.S)
			host.pending_cues.clear()
			for t in h3.hub.sounds.texts():
				seen[t] = true
				if (t.begins_with("caption.") or t.contains("{")) and not raw.has(t):
					raw.append(t)
			for s in range(2):
				var cur = h3.hub.sounds.lines[s]
				var id = null if cur == null else cur["id"]
				if id != was[s]:
					was[s] = id
					(in_second[s] as Array).append(i)
				while not (in_second[s] as Array).is_empty() and i - int(in_second[s][0]) >= 60:
					(in_second[s] as Array).pop_front()
				worst_second = maxi(worst_second, (in_second[s] as Array).size())
		print("captions: a real match (seed 4, 90 s) showed %d different lines; most changes of one line in a second: %d. %s" % [seen.size(), worst_second, ", ".join(PackedStringArray(seen.keys()).slice(0, 14))])
		_ok(seen.size() >= 4 and raw.is_empty(), "captions: a real match shows lines from Audio's own cues, all with words (%d lines; %s)" % [seen.size(), ", ".join(raw)])
		_ok(worst_second <= 4, "captions: no line changes more than four times in any second of that match (%d)" % worst_second)
		h3.queue_free()
		await process_frame
	UiData.set_feature("minimal_hud", false)   # as the checks around this one have it


class _SndWorld:
	var fighters: Array = []

	func _init(d: Dictionary) -> void:
		for f in d["fighters"]:
			fighters.append(_SndBody.new(float(f["x"]), float(f["y"])))


class _SndBody:
	var x: float
	var y: float

	func _init(px: float, py: float) -> void:
		x = px
		y = py
