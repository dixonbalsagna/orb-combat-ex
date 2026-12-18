extends Control
## The HUD demo: the real HUD (ui/hud/ui_hud.tscn) driven by the mock event feed over a greybox backdrop, so the crown,
## cards, silhouette, meters, barks, feed and layouts can be reviewed without the sim. Nothing here is part of the game.
##
## Run:  godot --path . res://ui/demo/hud_demo.tscn
## Options after "--": --scenario=hero_vs_proud|empress_vs_cyborg|placeholders|stress|controls   --shot=file.png (save a frame)
##   --at=SECONDS (fast-forward the feed to that time before the shot)   --frames=N   --portrait (start portrait-shaped)   --sil --crown --clear --nofeed --nolegend --reduced --split --flip --prompts --dp=2.6 --touch[=press|ready] --left --device=xbox --preset=arena|simple-pad|kb-solo|kb-shared-p2 --ready --brink --alert[=window|charge] --alertn=TICKS --alertset=SET (the beam alert) --rh (the right-hand attacks) --pm[=small|medium|large] (the planet map, on a made-up flight with no land) --mirror --strike=toggle --stance=N --target=github|mailto|form --p2[=kbd] --joinnote=joined|left --pause[=N] [--pconfirm] --remap[=LAYOUT] [--rcapture=ACTION] [--rtry=kb:KeyK] [--rfocus=ACTION] --settings[=FOCUS_STEPS] [--pad] [--sscroll=PX] --howto[=PAGE] [--firstrun] [--notice] --ack=KIND[:CELL] --refuse=CODE --push=face|stick --pulse (with --struggle) --warn[=left|right] (a beam from the other fight; --alertset=SET) --stage=K:N[:capped] (the stick charge stage; with --rh --stance=2) --call[=X] (a partner on his brink at ring x; with --pm) --three --charge=CELL[:FRACTION] --launcher --launchready --rf --ko --feedback[=copied|review]
## Keys: Tab scenario | Space pause | R restart | S silhouette | F4 feed | C captions | M reduced motion | K crown always on | B brink ring | T arc thickness
##       Z clear zones | L region label | V viewport size | +/- fighter size | H hide this legend

const SEGS: Array = [[0.0, 1200.0, "ocean"], [1200.0, 1800.0, "village"], [1800.0, 2350.0, "plains"], [2350.0, 3850.0, "city"], [3850.0, 4500.0, "village"], [4500.0, 5500.0, "forest"], [5500.0, 6500.0, "desert"], [6500.0, 7600.0, "mountains"], [7600.0, 8000.0, "village"], [8000.0, 8300.0, "plains"], [8300.0, 9600.0, "ocean"]]
const SIZES: Array = [Vector2i(1920, 1080), Vector2i(1366, 768), Vector2i(1280, 720), Vector2i(390, 844), Vector2i(1080, 1920)]

var hud: UiHud
var feed: UiMockFeed
var scenario_i := 0
var paused := false
var fight_mul := 1.0
var t := 0.0
var size_i := 0
var legend := true
var args: Dictionary = {}
var frames := 0
var thick_i := 0
var split_on := false          # D: a simulated split screen (the divider, the ring map, the pointers, per-pane anchors)
var split_sep := 0.0
var split_sigma := 1           # X flips it (slot 0 on the left, or on the right)
var ring_always := true        # the ring map shows even with one camera


func _ready() -> void:
	args = _parse_args()
	UiHud.notice_auto = args.has("notice")
	if args.has("three"):
		UiData.set_feature("three_strengths", true)   # the three-strength HUD (--three)
	if args.has("modes"):
		UiData.set_feature("menu_modes", true)   # --modes: the A1 start menu (docs/ui/menus-a1.md): the list of modes, then the setup; --mpick=solo|versus opens the setup, --mquit asks Quit's question, --mtesters is the testers' package
	if args.has("quitrow"):
		UiPause.quit_row_shown = true   # --quitrow: the Quit row listed in the browser's demo too (it has no window to close; the game never sets this)
	if args.has("mtesters"):
		UiData.set_feature("testers_package", true)
	if args.has("rail"):
		UiData.set_feature("menus_rail", true)   # --rail: the Rail menus (docs/ui/menus-rail.md); --rdevice=pad draws the pad's buttons in the hints, --rdown=N moves the lit row down N rows, --rreduced cuts the motion
	if args.has("rh"):
		SimInputData.ensure()
		var sw: Dictionary = SimInputData.timing.get("switches", {})   # --rh: Controls' right-hand attacks on (timing.json switches.rightStick), for the legend, How to play, Settings and Remap
		sw["rightStick"] = true
		SimInputData.timing["switches"] = sw
		SimInputData.clear_overrides()
		SimInputData.invalidate()
	if args.has("pm"):
		UiData.set_feature("planet_map", true)   # --pm: the planet map, on a made-up flight
	if args.has("rf"):
		UiData.set_feature("reduce_flashing", true)   # the demo shows the photosensitivity notice only when asked (--notice)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud = preload("res://ui/hud/ui_hud.tscn").instantiate()
	add_child(hud)
	if args.has("scenario"):
		scenario_i = maxi(0, UiMockFeed.SCENARIOS.find(args["scenario"]))
	if args.has("portrait"):
		size_i = 3
	_start_scenario()
	hud.anchor_fn = _anchor
	hud.strip_fn = _strip
	hud.split_fn = _split_fn
	if args.has("pm"):
		hud.planet_map_fn = _globe_feed
		if UiPlanetMap.SIZES.has(str(args["pm"])):
			hud.set_option("planet_map", str(args["pm"]))
	hud.set_option("show_feed", true)
	if args.has("at"):
		var target: float = float(args["at"])
		while feed.t < target:
			_step(1.0 / 60.0)
	if args.has("nolegend"):
		legend = false
	if args.has("split"):
		split_on = true
		split_sep = 1.0
	if args.has("flip"):
		split_sigma = -1
	if args.has("clear"):
		hud.set_option("show_clear_zone", true)
	if args.has("sil"):
		hud.set_option("silhouette", true)
	if args.has("crown"):
		hud.set_option("crown_always", true)
	if args.has("nosil"):
		hud.set_option("silhouette", false)
	if args.has("reduced"):
		hud.set_option("reduced_motion", true)
	if args.has("nofeed"):
		hud.set_option("show_feed", false)
	if args.has("prompts"):
		hud.set_option("show_prompts", true)
	if args.has("dp"):
		hud.set_density(float(args["dp"]))
	if args.has("blow"):
		hud.consume({"type": "cue", "actor": 0, "kind": "blow", "text": str(args["blow"]), "k": 0, "target": 1})   # the plate's weight chip names it (with --three)
	if args.has("miss"):
		hud.consume({"type": "cue", "actor": 1, "kind": "miss", "text": "reach", "n": 600, "target": 0})   # OPEN on the rival's plate, my medium lit (long, so a still catches it)
	if args.has("land"):
		hud.consume({"type": "cue", "actor": 0, "kind": "energy_land", "text": "bolt", "source": str(args["land"])})
	if args.has("run"):
		hud.consume({"type": "cue", "actor": 0, "kind": "blow", "text": "light", "k": 1, "target": 1, "run": int(args["run"]) if str(args["run"]) != "1" else 3, "run_to": 4})
	if args.has("dots"):
		for i in range(int(args["dots"]) if str(args["dots"]) != "1" else 6):
			hud.consume({"type": "cue", "actor": 0, "kind": "blow", "text": "light", "k": 1})
	if args.has("cvd"):
		hud.set_option("colour_vision", str(args["cvd"]))   # protan, deutan or tritan
	if args.has("textsize"):
		hud.set_option("text_size", float(args["textsize"]) if str(args["textsize"]) != "1" else 1.25)   # 1.0 Normal, 1.25 Large, 1.5 Larger
	if args.has("youmark"):
		hud.set_option("you_marker", str(args["youmark"]))   # always, intro or off
	if args.has("sides"):
		hud.set_option("hud_sides", str(args["sides"]))   # fixed or follow
	if args.has("left"):
		hud.set_option("left_handed", true)
	if args.has("touch"):
		hud.set_option("touch_ui", true)
	if args.has("full"):
		hud.set_option("touch_preset", "touch-full")
	if args.has("touch"):
		# A mock of the host's touch state, for the screenshots: --touch=press shows the buttons held and a stick drag, --touch=ready the idle layout.
		var tstate := {"attack": {"down": false, "hold": 0.0}, "guard": {"down": false}, "power": {"down": false}, "stick": {"active": false}}
		if str(args["touch"]) == "press":
			tstate = {"attack": {"down": true, "hold": 0.6, "hold_ticks": 20, "tier": 1, "medium_at": 12, "heavy_at": 28, "swipe": false}, "guard": {"down": false}, "power": {"down": true}, "stick": {"active": true, "base": Vector2(size.x * 0.2, size.y * 0.72), "thumb": Vector2(size.x * 0.2 + 90.0, size.y * 0.72 - 40.0), "sprint": false}}
		if args.has("full"):
			tstate["full"] = {"light": {"down": str(args["touch"]) == "press"}, "guard": {"down": str(args["touch"]) == "press"}}
			if args.has("armed"):
				# An armed stance on Full touch (--armed=SHARE of the 90 ticks left, 1 for 0.6): guard armed, energy latched.
				var share: float = float(args["armed"]) if str(args["armed"]) != "1" else 0.6
				tstate["full"] = {"guard": {"armed": share}, "dodge": {"armed": minf(share, 0.3)}, "mode": {"latched": true}}
		hud.touch_state_fn = func(): return tstate
		hud.consume({"type": "availability", "actor": 0, "action": "transform", "available": str(args["touch"]) == "press"})
	if args.has("device"):
		hud.set_device(0, str(args["device"]))
	if args.has("preset"):
		# A control layout: a pad preset (arena, simple-pad) or any layout id (kb-solo, kb-shared-p2) forced onto the legend and the card.
		if ["arena", "simple-pad"].has(str(args["preset"])):
			hud.set_option("pad_preset", str(args["preset"]))
		else:
			hud.set_option("control_scheme", str(args["preset"]))
	if args.has("alert"):
		# --alert[=window|charge] [--alertn=TICKS] [--alertset=minimal|standard|full]: the beam answer alert on, a beam at the first fighter from the rival (docs/ui/beam-answer-alert.md)
		UiData.set_feature("answer_alert", true)
		hud.set_option("alert_preset", str(args.get("alertset", "full")))
		hud.hub.consume({"type": "cue", "kind": "beam_charge" if str(args["alert"]) == "charge" else "beam_window", "text": "start", "actor": 1, "target": 0, "n": int(args.get("alertn", "300")), "k": 1})
	if args.has("brink"):
		hud.hub.consume({"type": "brink_enter", "actor": 0})   # --brink: the first fighter is on the brink (the plate's steady mark and words)
	if args.has("noquiet"):
		UiData.set_feature("legend_quiet", false)   # --noquiet: the legend as it was (before the quiet legend)
	if args.has("push"):
		hud.set_option("struggle_push", str(args["push"]))
		hud.hub.model(0).push_mode = str(args["push"])   # --push=face|stick: the first fighter's beam-struggle push mode (before --struggle; the default is the stick)
	if args.has("struggle"):
		hud.hub.consume({"type": "cue", "kind": "beam_struggle", "text": "start", "actor": 0, "target": 1, "n": 600})   # --struggle: a beam struggle is on
		hud.hub.set_clash_mid(0.5)
	if args.has("pulse"):
		hud.hub.consume({"type": "cue", "kind": "beam_pulse", "actor": 1, "target": 0, "k": 1})   # --pulse: a beat has just landed (the glyphs of the clash rows are ringed)
	if args.has("refuse"):
		hud.hub.consume({"type": "cue", "kind": "stick_refused", "actor": 0, "text": "right", "source": str(args["refuse"])})   # --refuse=CODE: that refusal's word (ki, hit, soon, cooling, late, chase)
	if args.has("warn"):
		# --warn[=left|right] [--alertset=SET]: a beam from the other fight of a 2v2 is on the first fighter's line (the alert's thin edge line and its caption; docs/ui/pending/coop-marks/README.md)
		UiData.set_feature("answer_alert", true)
		hud.set_option("alert_preset", str(args.get("alertset", "full")))
		var wside: String = str(args["warn"]) if ["left", "right"].has(str(args["warn"])) else ""
		hud.hub.consume({"type": "cue", "kind": "beam_warn", "actor": 0, "text": "p3", "source": wside})
	if args.has("stage"):
		# --stage=K:N[:capped]: the stick charge is at stage K of N (the digit on the strike stick's glyph); hold Energy with --stance=2
		var stp: PackedStringArray = str(args["stage"]).split(":")
		hud.hub.consume({"type": "cue", "kind": "stick_stage", "actor": 0, "k": int(stp[0]), "n": int(stp[1]) if stp.size() > 1 else 4, "source": "capped" if stp.size() > 2 else ""})
	if args.has("mirror"):
		hud.set_option("dpad_mirror", "on")   # --mirror: the D-pad strikes
	if args.has("strike"):
		hud.set_option("strike_style", str(args["strike"]))   # --strike=toggle
	if args.has("ready"):
		hud.consume({"type": "availability", "actor": 0, "action": "transform", "available": true})
	if args.has("mask") or args.has("rmask"):
		# The held stance buttons, faked (the intent's stanceMask: LB 1, RB 2, RT 4, LT 8): --mask=N for the first fighter, --rmask=N for the rival.
		hud.hub.patch(0, {"stance_mask": int(args.get("mask", "0"))})
		hud.hub.patch(1, {"stance_mask": int(args.get("rmask", "0"))})
	if args.has("charge"):
		# A wind-up in view for a still: --charge=CELL[:FRACTION] (y or b; the ring is held at that fraction of its length).
		var cp: PackedStringArray = str(args["charge"]).split(":")
		hud.consume({"type": "cue", "actor": 0, "kind": "windup", "text": "start", "source": cp[0], "dur": 28.0 if cp[0] == "b" else 12.0})
	if args.has("launchready"):
		hud.hub.patch(0, {"launcher_ready": true, "launcher_rest_left": 0.0})   # --launchready: the first fighter's launcher is ready, the rival's resting
		hud.hub.patch(1, {"launcher_ready": false, "launcher_rest_left": 22.0})
	if args.has("launcher"):
		hud.consume({"type": "cue", "actor": 0, "kind": "launcher_open", "target": 1, "n": 999})
	if args.has("ack"):
		# A press that did nothing, held in view for a still: --ack=KIND[:CELL] (refused, energy, held, lapsed or empty; the cell x, y, a or b) on the first fighter.
		var ap: PackedStringArray = str(args["ack"]).split(":")
		hud.consume({"type": "press_ack", "actor": 0, "kind": ap[0], "cell": ap[1] if ap.size() > 1 else ""})
	if args.has("armed"):
		# The plate's badge for an armed stance: NEXT BLOW with the ring (the first fighter's defensive stance armed).
		hud.hub.patch(0, {"stance_mask": 1, "stance_armed": float(args["armed"]) if str(args["armed"]) != "1" else 0.6})
	if args.has("beats"):
		# The beat ring (--beats=SECONDS to contact of a blow on the rival, and one a little later on the first fighter): turns the option on.
		hud.set_option("beat_ring", true)
		var bt: float = float(args["beats"]) if str(args["beats"]) != "1" else 0.25
		hud.hub.patch(1, {"beats": [bt]})
		hud.hub.patch(0, {"beats": [bt + 0.12]})
	if args.has("energy"):
		# The energy mode on (the mode control held): the plate's blast variants and mark (--energy=SLOT, with --heavy for the big blast).
		hud.hub.patch(int(args["energy"]) if str(args["energy"]) != "" else 0, {"energy": true})
	if args.has("laststand"):
		# The last stand's free signature on a fighter (--laststand=SLOT): the card and the plate's chip.
		hud.consume({"type": "last_stand_ready", "actor": int(args["laststand"]), "dur": 20.0})
	if args.has("intro"):
		# The intro phase: the HUD hidden with the skip hint over it (--intro; --introdone shows the fade-in).
		hud.consume({"type": "intro_start", "dur": 5.0, "delay": 0.0})
	if args.has("stance"):
		hud.consume({"type": "stance_set", "actor": 0, "stance": int(args["stance"])})
	if args.has("target"):
		# A send target for the feedback screenshots (the shipped data has none yet): github, mailto or form, with a sample address.
		var tg: Dictionary = UiData.send()["_targets"]
		tg["mailto"]["to"] = "team@example.test"
		tg["form"]["url"] = "https://forms.example.test/f?t={title}&b={body}"
		UiFeedback.target_override = str(args["target"])
	if args.has("lan"):
		hud.report_lan = true
		hud.lan_report_fn = func(_tags, _note) -> String: return "saved/report-2026-11-08-1432.json"   # --lan: a LAN host's report hook (Save report in the feedback panel, the pause screen's line, F9)
	if args.has("ko"):
		hud.consume({"type": "ko", "winner": 0, "loser": 1})
		for i in range(240):
			hud.advance(1.0 / 60.0)
	if args.has("feedback"):
		hud.show_feedback("pause")
		hud.toggle_feedback_tag("bug")
		hud.toggle_feedback_tag("confusing")
		hud._fb_text.text = "The beam froze after the second pulse."
		if str(args["feedback"]) == "review":
			hud.feedback_fn = func(): return {"commit": "02c8fd3", "date": "2026-09-30", "seed": 123456, "time": 222.0}
			hud.send_feedback()
		if str(args["feedback"]) == "saved":
			hud.save_report()   # (with --lan) the panel after SAVE REPORT
		if str(args["feedback"]) == "copied":
			hud.feedback_fn = func(): return {"commit": "02c8fd3", "date": "2026-09-30", "seed": 123456, "time": 222.0}
			hud.copy_feedback()
	if args.has("horde"):
		_horde_wait = 20   # after the feed's first frames: its start resets the hub (and with it a banner)
	if args.has("hordemode"):
		UiData.horde_override = true
	if args.has("netcard"):
		_net_card(str(args["netcard"]))
	if args.has("settings"):
		hud.show_settings()
		var want: int = int(args["settings"]) if str(args["settings"]).is_valid_int() else 0
		for _i in range(want):
			hud.settings_action("down")
		if args.has("pad"):
			hud._set_device = "pad"
		if args.has("sscroll"):
			hud._set_scroll = float(args["sscroll"])
	if args.has("p2"):
		# Two people: player two is a human on a pad (--p2=kbd puts them on the keyboard's other half).
		hud.hub.model(1).ai = false
		hud.set_device(1, "kbd" if str(args["p2"]) == "kbd" else "xbox")
		hud.set_option("pad_preset_p2", "simple-pad")
	if args.has("joinnote"):
		hud.show_join_note(str(args["joinnote"]))
	if args.has("pause"):
		hud.show_pause_menu()
		for _i in range(int(args["pause"]) if str(args["pause"]).is_valid_int() else 0):
			hud.pause_menu_action("down")
		if args.has("pconfirm"):
			hud.pause_menu_choose("new")
		if args.has("pquit"):
			hud.pause_menu_choose("quit")
	if args.has("unplug"):
		var un: String = str(args["unplug"])   # --unplug (a bare flag reads "1") = the one person's controller, the plain line; --unplug=2 = player two's (with --p2, so the line names them); --unplug=both = both (with --p2)
		hud.pad_dropped([0, 1] if un == "both" else ([1] if un == "2" else [0]))
		if args.has("unplugback"):
			hud.pad_returned()   # --unplugback: the controller is back and the card waits for its first press
	if args.has("report"):
		hud.report_now(0)   # --report (with --lan): F9 pressed: the legend row says what was saved
	if args.has("over"):
		hud.show_pause_menu(true)   # --over (with --ko): the match-over card
		if args.has("saved"):
			hud.save_match()   # --saved: the card after "Save this match" (with --lan, the host's answer; else what the build can do)
	if args.has("remap"):
		UiData.set_feature("remap", true)
		hud.show_remap("" if str(args["remap"]) == "1" else str(args["remap"]))
		if args.has("rcapture"):
			hud._rm_focus = hud._rm_row_index(str(args["rcapture"]))
			hud.remap_action("accept")
		if args.has("rtry"):
			hud._rm_try(str(args["rtry"]))
		if args.has("rfocus"):
			hud._rm_focus = hud._rm_row_index(str(args["rfocus"]))
	if args.has("howto"):
		hud.show_howto(args.has("firstrun"), int(args["howto"]) if str(args["howto"]).is_valid_int() else 0)
	if args.has("menu"):
		hud.show_start_menu(args.has("mmid"))   # the start menu (--menu=2 with two players; --mmid as opened from a match)
		if str(args["menu"]) == "2":
			hud._menu_cfg["players"] = 2
			hud._menu_invalidate()
	if args.has("mpick") and hud.is_start_menu_open():
		hud._menu_activate(str(args["mpick"]))
	if args.has("mquit") and hud.is_start_menu_open():
		hud._menu_activate("quit")
	if args.has("rdevice"):
		hud._set_device = str(args["rdevice"])
	if args.has("rreduced"):
		hud.set_option("reduced_motion", true)
	if args.has("rdown"):
		for _i in range(int(args["rdown"])):
			if hud.is_start_menu_open():
				hud.menu_action("down")
			elif hud.is_pause_menu_open():
				hud.pause_menu_action("down")


## --netcard=n0|host|waiting|looking|code|warning|failed|line|over : the network cards, lines and match-over states (docs/ui/lan-cards.md), with a stand-in link that does nothing.
class DemoLink extends RefCounted:
	func host(_c: Dictionary) -> void: pass
	func find() -> void: pass
	func join(_c: String) -> bool: return true
	func accept_warning() -> void: pass
	func cancel() -> void: pass
	func play_again() -> void: pass
	func leave() -> void: pass
	func save_report() -> String: return ""
	func local_slot() -> int: return 0


func _net_card(v: String) -> void:
	UiData.set_feature("menu_modes", true)
	hud.lan_link = DemoLink.new()
	if v == "line" or v == "over":
		hud.hub.model(1).ai = false
		hud.lan.card = "getting"
		hud.net_state({"state": "starting"})
		if v == "line":
			hud.net_state({"state": "silent"})
		else:
			hud.show_pause_menu(true)
			hud.pause_menu_choose("again")
		return
	hud.show_start_menu(false)
	hud._lan_open()
	match v:
		"host":
			hud._lan_activate("host")
		"waiting":
			hud.lan.card = "waiting"
			hud.net_state({"state": "host_waiting", "code": "KFQM"})
		"looking":
			hud.lan.card = "looking"
			hud.net_state({"state": "join_looking", "games": [{"code": "KFQM", "state": "waiting"}, {"code": "ACDE", "state": "quiet"}]})
		"code":
			hud.lan.typed = [14, 5, 0, 0]
			hud.lan.slot = 2
			hud.lan.card = "code"
			hud._menu_go("lan", 2)
		"warning":
			hud.lan.card = "getting"
			hud.net_state({"state": "join_warning", "match": {"planet_size": "medium", "you": "RIVAL", "friend": "PROTAGONIST"}})
		"failed":
			hud.lan.card = "calling"
			hud.net_state({"state": "failed", "reason": "world"})


## --horde=wave|last|cleared|cleared2|partner|down|down2|time : a horde run's banner or result card (docs/ui/horde-ui.md), from the cues the sim sends.
func _horde_demo(v: String) -> void:
	UiData.horde_waves_override = 8   # no horde.json on main yet: the run's eight waves, as Simulation's data will say
	var cue := func(kind: String, text: String = "", actor: int = -1) -> void:
		hud.hub.consume({"type": "cue", "kind": kind, "text": text, "source": "", "actor": actor})
	if v == "wave" or v == "last":
		cue.call("horde_wave", "3" if v == "wave" else "8")
		hud.hub.banner["dur"] = 600.0   # held on for the still (in play it is 2.4 s)
		if args.has("hintwait"):   # a hint line waiting behind the banner (the launch hint's words), held on for the still
			hud.hub.hint = {"id": "waiting", "key": "waiting", "text": UiData.t("prompt.launch_hint"), "kind": "hint", "age": 0.0, "plain": true}
		return
	hud.hub.model(1).ai = false
	var two: bool = ["cleared2", "partner", "down2"].has(v)
	if two:
		hud.hub.set_horde_in([true, true])
	cue.call("horde_wave", "8" if v.begins_with("cleared") or v == "partner" else "6")
	if v == "partner":
		cue.call("horde_down", "", 1)
	if v.begins_with("down"):
		cue.call("horde_down", "", 0)
		if two:
			cue.call("horde_down", "", 1)
	cue.call("horde_over", "cleared" if (v.begins_with("cleared") or v == "partner") else ("time" if v == "time" else "down"))
	hud.hub.winner = -1


func _parse_args() -> Dictionary:
	var out: Dictionary = {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv: PackedStringArray = a.substr(2).split("=", true, 1)
			out[kv[0]] = kv[1] if kv.size() > 1 else "1"
	if OS.has_feature("web"):
		# On the web the same arguments come from the page's query string (?split&incoming=aimed&at=0.4), for stills from the web build.
		var qs = JavaScriptBridge.eval("window.location.search", true)
		for a in str(qs).trim_prefix("?").split("&", false):
			var kv2: PackedStringArray = a.split("=", true, 1)
			out[kv2[0]] = kv2[1] if kv2.size() > 1 else "1"
	return out


func _start_scenario() -> void:
	var scn: String = UiMockFeed.SCENARIOS[scenario_i]
	feed = UiMockFeed.new(scn, 11)
	var f: Array = UiMockFeed.fighters(scn)
	hud.setup(f[0], f[1])


func _step(dt: float) -> void:
	for e in feed.step(dt):
		hud.consume(e)
	t += dt
	hud.advance(dt)


func _split_fn() -> Dictionary:
	return _split_record() if (split_sep > 0.001 or ring_always) else {}


func _process(delta: float) -> void:
	if _horde_wait > 0:
		_horde_wait -= 1
		if _horde_wait == 0:
			_horde_demo(str(args["horde"]))
	if args.has("warn") and hud.hub.alert.has("until"):
		hud.hub.alert["until"] = float(hud.hub.alert["age"]) + 1.0   # --warn holds the warning on for the still (in play it is held for 1.5 s)
	if args.has("worn"):
		hud.hub.model(0).horde_stage = int(args["worn"])   # --worn=2|3: the first plate as a Pile-On seat a quarter worn (WEARING DOWN) or on its last legs (NEARLY BEATEN), for a still
	if args.has("stage"):
		hud.hub.model(0).cstage_t = 0.0
	if args.has("refuse"):
		hud.hub.model(0).teach_left = maxf(hud.hub.model(0).teach_left, 1.0)   # --refuse holds the word up for the still (in play it is up for 1.5 s)
	if args.has("pulse"):
		hud.hub.model(0).beat_hold = 1.0   # --pulse holds the beat's ring on for the still (in play it follows the beats)
	if args.has("charge"):
		var m0: UiFighterModel = hud.hub.model(0)
		var cpp: PackedStringArray = str(args["charge"]).split(":")
		m0.charge_on = true
		m0.charge_t = m0.charge_dur * (float(cpp[1]) if cpp.size() > 1 else 0.6)   # hold the ring where it is
	if args.has("ack"):
		hud.hub.model(0).press_ack_t = 0.08   # the mark lasts half a second: hold it in view
	if args.has("damage"):
		# A still of the damage chip with something on it: damage=structures:craters (e.g. damage=9:14), held there every frame.
		var tp: PackedStringArray = str(args["damage"]).split(":")
		if tp.size() >= 2:
			hud.hub.damage["structures"] = int(tp[0])
			hud.hub.damage["craters"] = int(tp[1])
	if args.has("public"):
		# A picture meant for a public page never shows damage above zero (Legal, 2026-10-12): the chip is pinned at its start.
		for k in ["structures", "craters"]:
			hud.hub.damage[k] = 0
	# The brawl's small marks last a second or two: hold them in view for a still (docs/ui/brawl-teaching.md).
	if args.has("blow"):
		hud.hub.model(0).blow_t = 0.1
	if args.has("miss"):
		hud.hub.model(1).open_left = 0.5
		hud.hub.model(0).punish_left = 0.5
	if args.has("land"):
		hud.hub.model(0).land_t = 0.1
	if args.has("run"):
		hud.hub.model(1).run_t = 0.1
	if args.has("dots"):
		hud.hub.model(0).flurry_t = 0.1
	split_sep = move_toward(split_sep, 1.0 if split_on else 0.0, delta / 0.45)
	if not paused:
		_step(minf(delta, 0.1))
	queue_redraw()
	frames += 1
	if args.has("frames") and frames >= int(args["frames"]):
		if args.has("shot"):
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(str(args["shot"]))
			print("saved ", args["shot"])
		get_tree().quit()


## The fighters' size on screen: a fraction of the viewport (so a phone gets small fighters), times the +/- multiplier.
func _fh() -> float:
	var vp: Vector2 = size
	return minf(vp.y * 0.16, vp.x * 0.14) * fight_mul


## Fighters are placed inside the layout's clear zone, as the camera should frame them.
func _fighter_pos(slot: int) -> Vector2:
	var merged: Vector2 = _merged_pos(slot)
	if split_sep <= 0.001:
		return merged
	return merged.lerp(_split_pos(slot), split_sep)


var _bodyup_on := false
var _horde_wait := 0


## --bodyup=now|late : my fighter stands where the wave banner's words are (now), or goes there once the words have been up for 1.2 s and stays (late): the roof dip's overlap (docs/ui/horde-ui.md).
func _bodyup() -> bool:
	var mode: String = str(args.get("bodyup", ""))
	if mode == "now":
		return true
	if mode == "late":
		if not hud.hub.banner.is_empty() and float(hud.hub.banner.get("age", 0.0)) >= 1.2:
			_bodyup_on = true
		return _bodyup_on
	return false


func _merged_pos(slot: int) -> Vector2:
	if slot == 0 and _bodyup():
		return hud.layout.banner_c + Vector2(0.0, _fh() * 0.2)
	var cz: Rect2 = hud.layout.clear_zone
	var sep: float = (0.24 if not hud.layout.portrait else 0.22) + 0.04 * sin(t * 0.35)
	var cx: float = cz.get_center().x + (-1.0 if slot == 0 else 1.0) * cz.size.x * sep
	var bob: float = sin(t * 1.3 + float(slot) * 2.0) * 10.0
	return Vector2(cx, cz.get_center().y + bob)


## The divider's tilt in the demo: swings between about -25 and +25 degrees.
func _phi() -> float:
	return deg_to_rad(25.0) * sin(t * 0.4)


func _split_n() -> Vector2:
	var phi: float = _phi()
	return Vector2(float(split_sigma) * cos(phi), -sin(phi))


## Camera's anchors (split-screen.md section 3): each chest on its outer side of the divider.
func _split_pos(slot: int) -> Vector2:
	var vp: Vector2 = size
	var n: Vector2 = _split_n()
	var sgn: float = -1.0 if slot == 0 else 1.0
	return vp * 0.5 + Vector2(0.0, 0.12 * vp.y) + Vector2(n.x * 0.28 * vp.x * sgn, n.y * 0.24 * vp.y * sgn)


## The record Camera would send (see UiSplit): the divider, sigma, the ring map's angles.
func _split_record() -> Dictionary:
	var vp: Vector2 = size
	var W := 9600.0
	var xs: Array = [2150.0 + 250.0 * sin(t * 0.2), 2900.0 + 300.0 * sin(t * 0.17 + 1.0)]
	var ring := {"angle_A": xs[0] / W * TAU, "angle_B": xs[1] / W * TAU, "sigma": split_sigma, "arc_A": 0.5, "arc_B": 0.5, "swing": 0.0, "sep": split_sep, "W": 153600.0}
	var rec := {"sep": split_sep, "c": vp * 0.5, "n": _split_n(), "gap": maxf(3.0, 0.005 * vp.x), "fade": clampf(split_sep * 5.0, 0.0, 1.0), "slam": 0.0, "sigma": split_sigma, "dist_bh": 48.0 + 30.0 * sin(t * 0.3), "pointer": "split", "ring": ring}
	if args.has("incoming"):
		# Camera's incoming read (docs/camera/split-screen.md 21d): --incoming shows both looks (pane A aimed from the divider side, pane B an estimate from the far side),
		# --incoming=aimed or --incoming=closing shows one look in both panes. The countdown runs 3 s down and starts again.
		var eta: float = 3.0 - fposmod(t, 3.0)
		var mode: String = str(args["incoming"])
		var a_aimed: bool = mode != "closing"
		var b_aimed: bool = mode == "aimed"
		var dirs: Array = [Vector2(float(split_sigma), 0.0), Vector2(float(split_sigma), -0.45).normalized()]
		rec["incoming"] = [
			{"active": true, "aimed": a_aimed, "eta": eta, "dist_u": 9000.0, "dist_bh": 120.0, "closing": 6000.0, "side": split_sigma, "shown": false, "screen_dir": dirs[0]},
			{"active": true, "aimed": b_aimed, "eta": eta + 0.7, "dist_u": 7000.0, "dist_bh": 94.0, "closing": 3600.0, "side": split_sigma, "shown": false, "screen_dir": dirs[1]},
		]
	return rec


func _anchor(slot: int) -> Dictionary:
	var pos: Vector2 = _fighter_pos(slot)
	if args.has("edge") and slot == 0:
		pos = Vector2(-pos.x - 400.0, pos.y)   # my fighter is off the left edge: the edge arrow
	return {"pos": pos, "h": _fh(), "visible": true}


func _strip() -> Dictionary:
	var W := 9600.0
	var fs: Array = []
	var xs: Array = [2150.0 + 250.0 * sin(t * 0.2), 2900.0 + 300.0 * sin(t * 0.17 + 1.0)]
	var m0: UiFighterModel = hud.hub.model(0)
	var m1: UiFighterModel = hud.hub.model(1)
	var models: Array = [m0, m1]
	for i in range(2):
		fs.append({"x": xs[i], "slot": i, "hidden": models[i] != null and models[i].hidden, "aura": models[i].aura if models[i] != null else Color.WHITE, "seen_x": xs[i] - 120.0})
	var calls: Array = []
	if args.has("call"):
		calls = [float(str(args["call"])) if str(args["call"]).is_valid_float() else 6200.0]   # --call[=X]: his partner on his brink in the other fight, at ring x
	return {"W": W, "segs": SEGS, "cam_x": (xs[0] + xs[1]) * 0.5, "cam_w": 2200.0, "dead": [3100.0, 3160.0, 3300.0, 1400.0], "fighters": fs, "calls": calls}


## A made-up flight round a planet for the demo: two bodies on a tilted, wandering circle, the first one's path drawn.
func _globe_at(secs: float) -> Vector3:
	var a: float = secs * 0.35
	return Vector3(sin(a), 0.45 * sin(a * 0.6) + 0.15 * sin(secs * 1.3), cos(a)).normalized()


func _globe_feed() -> Dictionary:
	var me: Vector3 = _globe_at(t)
	var calls: Array = [_globe_at(t + 5.0)] if args.has("call") else []
	var ahead: Vector3 = _globe_at(t + 0.1) - me
	return {"tick": int(t * 60.0), "seed": 1, "marks": [{"slot": 0, "dir": me}, {"slot": 1, "dir": _globe_at(t + 0.9)}], "paths": [{"slot": 0, "dir": me, "out": false}], "calls": calls,
		"ring": [me, (ahead - me * ahead.dot(me)).normalized()], "places": [{"dir": _globe_at(t + 1.7), "city": true}, {"dir": _globe_at(t - 2.1), "city": false}]}


func _unhandled_key_input(e: InputEvent) -> void:
	if not (e is InputEventKey) or not e.pressed or e.echo:
		return
	match e.keycode:
		KEY_TAB:
			scenario_i = (scenario_i + 1) % UiMockFeed.SCENARIOS.size()
			_start_scenario()
		KEY_SPACE:
			paused = not paused
		KEY_R:
			feed.restart()
			hud.consume({"type": "match_start"})
		KEY_S:
			hud.set_option("silhouette", not bool(hud.opts["silhouette"]))
		KEY_F4:
			hud.set_option("show_feed", not bool(hud.opts["show_feed"]))
		KEY_C:
			hud.set_option("captions", not bool(hud.opts["captions"]))
		KEY_K:
			hud.set_option("crown_always", not bool(hud.opts["crown_always"]))
		KEY_B:
			hud.set_option("brink_cue", not bool(hud.opts["brink_cue"]))
		KEY_M:
			hud.set_option("reduced_motion", not bool(hud.opts["reduced_motion"]))
		KEY_T:
			thick_i = (thick_i + 1) % 3
			hud.set_option("thickness", [1.0, 1.5, 0.75][thick_i])
		KEY_Z:
			hud.set_option("show_clear_zone", not bool(hud.opts["show_clear_zone"]))
		KEY_L:
			hud.set_option("region_label", not bool(hud.opts["region_label"]))
		KEY_D:
			split_on = not split_on
		KEY_X:
			split_sigma = -split_sigma
		KEY_H:
			legend = not legend
		KEY_V:
			size_i = (size_i + 1) % SIZES.size()
			get_window().size = SIZES[size_i]
		KEY_EQUAL, KEY_KP_ADD:
			fight_mul = minf(fight_mul * 1.15, 3.0)
		KEY_MINUS, KEY_KP_SUBTRACT:
			fight_mul = maxf(fight_mul / 1.15, 0.2)


func _draw() -> void:
	# A greybox backdrop: sky, a far ridge, the ground, and two placeholder fighters. Nothing here is real art.
	var vp: Vector2 = size
	var fh: float = _fh()
	var ground_y: float = hud.layout.clear_zone.get_center().y + fh * 0.5 + 4.0
	draw_rect(Rect2(Vector2.ZERO, vp), Color("#2d3a63"))
	draw_rect(Rect2(0, ground_y - vp.y * 0.32, vp.x, vp.y * 0.32), Color("#5a4d85"))
	draw_rect(Rect2(0, ground_y - vp.y * 0.1, vp.x, vp.y * 0.1), Color("#d9776b"))
	draw_rect(Rect2(0, ground_y, vp.x, vp.y - ground_y), Color("#5f9140"))
	for i in range(2):
		var m: UiFighterModel = hud.hub.model(i)
		if m == null:
			continue
		var p: Vector2 = _fighter_pos(i)
		var a: float = 0.3 if m.hidden else 1.0
		var col: Color = Color(m.aura.r * 0.6, m.aura.g * 0.6, m.aura.b * 0.6, a)
		draw_rect(Rect2(p.x - fh * 0.16, p.y - fh * 0.3, fh * 0.32, fh * 0.6), col)
		draw_circle(p + Vector2(0, -fh * 0.42), fh * 0.11, Color(0.93, 0.78, 0.63, a))
	if legend:
		var fs: int = UiText.px(16.0, hud.layout.s, 12.0)
		var text: String = "DEMO  scenario %s   %dx%d   Tab scenario  Space pause  R restart  S silhouette  F4 feed  C captions  M motion  K crown always  B brink ring  D split  X flip  T thickness  Z zones  L label  V size  +/- fighter  H legend" % [UiMockFeed.SCENARIOS[scenario_i], int(vp.x), int(vp.y), ]
		var lines: PackedStringArray = UiText.wrap(text, fs, vp.x - 20.0)
		var y: float = vp.y - float(fs) * float(lines.size()) - 2.0
		if hud.layout.portrait:
			y = 4.0
		for l in lines:
			UiText.draw(self, l, Vector2(10.0, y + float(fs)), fs, Color(1, 1, 1, 0.75), -1, 1.5)
			y += float(fs) + 1.0
