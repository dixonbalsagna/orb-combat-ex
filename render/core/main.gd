extends Node3D
## Greybox main scene: runs the GDScript sim as a 60 Hz fixed-step loop (SimHost) and draws it every frame,
## interpolated between the last two ticks, in a 2.5D side-on view of the wrapped planet. It starts as an AI-vs-AI
## demo; any key or click hands P1 to a human (as the prototype did).
##
## It hosts UI's HUD (ui/hud/ui_hud.tscn, docs/ui/hud-spec.md section 14) and Audio's voices (audio/, "Hooking it
## up"). Both read the sim and the events SimHost drains; neither writes it. F2 swaps in the greybox HUD
## (render/core/hud.gd) until UI's playtest, F3 shows the performance readout, F4 the director feed.
##
## Rendering never writes sim state: the views read S, the fx consumer and the reference camera, and only SimHost
## steps the sim. render/tools/determinism.gd checks that the gameplay hashes are unchanged by rendering.
##
## The world is drawn by panes (render/core/pane_world.gd). The game runs Camera's dynamic split screen by default
## (docs/camera/split-screen.md): main owns and steps its SplitRig (render/camera/split_rig.gd), and Camera's
## compositor (SplitView) attaches through make_pane, move_pane0 and `compositor`, so the panes follow the rig's
## cameras and UI's HUD gets the rig's record (split_fn). F9 toggles it, --nosplit starts with one view from the
## reference camera, and the tools (manual) get one view unless they attach a compositor themselves. The contract is
## in docs/rendering/README.md, "Panes and the split screen". SplitView follows UI's options each frame: split_solo,
## reduced_motion, and Camera's zoom, shake and launch-follow settings (F10 and F11 flip the first two).
## Alt+F9 steps the camera's pitch (RenderLook.PITCH_STEPS: straight on, Camera's raised side view, its three-quarter
## view; docs/camera/camera-v2.md section 8), and Ctrl+F9 swaps the occlusion method (a hole around the fighter, or the
## buildings in front cut down to stubs; docs/rendering/README.md, "Occlusion"). Neither takes P1 over (Alt and Ctrl
## are not game keys; Shift is). --pitch=DEG and --occl=hole|stub set them at start. --nostreets leaves the lane table's
## streets unpainted, --nodamage the fighters unmarked, --noclouds the sky bare, --skyreact the clouds parting at tier 3 and 4 (off by default) and --nowindows the buildings' walls blank (for A/B). Camera's inset pane comes from make_inset and the compositor's inset_view (below).
## Local two-player (docs/controls/local-two-player.md): SimHost takes the input hub's joins and leaves each tick. A
## join turns the split screen on if it was off; T makes P2 human or hands the slot back; the pause menu's entry hands
## it back at once. UI's HUD is told each player's device and layout every frame (_sync_players).
##
## The intro phase (docs/architecture/dynamic-intros.md): a match starts with an intro composed from its seed
## (_match_setup). --nointro starts from the intro's end state, and on the web /play/?nointro=1 does. SimHost passes
## intents on pre-clock ticks; any press skips it.
##
## Command-line options (after "--"): --seed=N, --human (take P1 at start), --legacy-hud, --keyhelp (the greybox
## prompt, key help and seed line; on the web ?keyhelp=1), --frames=N (quit after N frames),
## --shot=path.png (save the last frame), --bench (vsync off; print frame-time stats at quit, also split by whether two
## full panes were drawn; VFX at a fixed quality), --novsync, --nosplit, --novfx (VFX off, for A/B runs),
## UI's How to play card opens at the first run and with F1 (the HUD handles the key) or from the pause menu (P, then
## How to play), and its feedback panel from the pause menu (Send feedback) or its match-end pill; the sim is frozen
## while either is open. --vfx-quality=0|1|2 (VFX's low, medium or high, fixed). F6 toggles VFX's ground cracks (on by default), Shift+F6 its
## destruction (shards, collapse dust, holes; off by default until B2), and while that is on the particles skip a
## building fall's dust and debris (SimHost._without_fall_debris), which VFX draws instead. Ctrl+F6 toggles VFX's scorch
## embers (on by default), which replace ImpactFx's scorch sparks while on.
## Head flashes (render/core/flash_view.gd): F7 on and off (on by default, in place of the placeholder aura), F8 the
## legacy shapes, Alt plus 1 to 9, 0, -, =, [ and ] fires each flash in the data's order on P1 (Shift: P2), Alt+F
## cycles a fighter's shape family (Shift: P2). The Alt keys never take P1 over. --flash-soak (for the bench) keeps
## flashes cycling on both fighters, one after another in the data's order.
## Benchmark: godot --path . --fixed-fps 60 --resolution 1280x720 -- --seed=4 --frames=4800 --bench
## (--fixed-fps 60 gives exactly one sim tick per frame; with vsync off each frame runs as fast as it can, so the
## wall-clock frame time is the true cost of one tick plus one rendered frame.)

@onready var hud: HudView = $HUD/Overlay

var pane: PaneWorld                 # the first pane: the world, drawn in this scene's own world until a compositor moves it
var panes: Array = []               # [PaneWorld]: pane i follows fighter slot i in a split (SplitFrame)
var split_rig := SplitRig.new()     # Camera's split-screen rig, stepped after every tick while a compositor is attached
var split_frame: SplitFrame = null  # this frame's, while a compositor is attached
## Camera's compositor (SplitView), or null for one view from the reference camera. main calls its present(frame)
## once per displayed frame after drawing the panes, and its pane_jitter(i) (if it has one) for a pane's shake.
## Attaching one resets the rig to the current state; without one the rig costs nothing (about 0.05 ms a tick).
var split_view: SplitView = null   # Camera's compositor in the game (null in the tools)
var film_cam: Callable               # the capture hook's film camera (a film scene's `bdshot` word): rewrites the rig's frame each draw; invalid in play
var film_shake: bool = false         # ... and whether the picture still shakes under it, as play's does
var flashcap: FlashCapture = null     # Tools' capture hook (--flashcap, on the web ?flashcap=1): the game is stepped from the page; null in normal play
static var render_scale: float = 1.0      # the 3D render scale (_render_scale): lower on a phone
var _build_queue: Array = []             # the boot's pane build still to run (_step_build): _match_built's steps
const GroundSecond := preload("res://render/core/ground_second.gd")
var _second: GroundSecond = null        # the second at the start: this match's
var _build_phase: String = ""            # the loading screen's phase while they run (the sim's last)
var _build_boot: bool = false             # ... the queue is the boot's first match (it compiles the panes' programs when done)
var _build_total: int = 0                 # ... the steps queued, for build_share
var boot: RenderBoot = null             # the boot's compile, spread over frames (render/core/boot.gd); null once it is done
var _crumb_at: String = ""             # the last stage said to the page's freeze breadcrumbs (_crumb)
var cam_pitch: float = 0.0          # the cameras' pitch in degrees (Alt+F9), unless the rig's frame carries its own
var occlusion: int = PaneWorld.OCCL_HOLE   # every pane's occlusion method (Ctrl+F9)
var inset: PaneWorld = null         # Camera's inset pane (make_inset), or null
var camera_roll := RenderCameraRoll.new()   # the climaxes' dutch tilt for the main panes (off unless roll_on)
var roll_on: bool = false
var drift_on: bool = false                # the slow drift of the far land and sky (World's window 2): off unless SLOW_DRIFT_ON or --drift
var _drift_t0: float = 0.0                # the match time the drift last started from 0 (a match's start, World's turn)
var far_on: bool = false                  # the planet's own far land (World's map): off unless FAR_MAP_ON or --farmap
var far_land := FarLand.new()
var _far_now: bool = false                # --farnow: a planet's far map is built whole at the match's start (stills, probes)
var compositor: Object = null:
	set(v):
		compositor = v
		if v != null and host != null:
			var vp: Vector2 = get_viewport().get_visible_rect().size
			split_rig.reset(host.S, vp.x, vp.y)
# Pane 0's parts, for the tools and the HUD hooks.
var cam_rig: CameraRig
var planet: PlanetView
var fighters_root: Node3D
var beams: BeamView
var particles: ParticleView

var host: SimHost
var started: bool = false
var manual: bool = false          # tools call frame() or render_view() themselves
var strip_ground: bool = false    # a tool's: the old strip ground, as --notiles (set before the main scene enters the tree)
var _attach_pending: bool = false   # the split view waits for the boot's match, started in pieces (_match_built attaches it)
var _match_ever: bool = false     # a match has been built in this session (a load that is cancelled before the first one starts a plain one under the menu)
var _planet_next: Dictionary = {} # the planet part of the next menu-started match's setup (planet_part), merged by _match_setup
var _menu_seed: int = -1          # the seed the next menu-started match plays, drawn when the menu first asks (A-WORLD-14): a quick match's planet is drawn from it (WorldDefault.part), so the planet made ahead while the player decides is the one the match plays
var fighter_views: Array = []
var _insets_vp := Vector2.ZERO       # the view's size when the safe-area insets were last read
var view_cam_x: float = 0.0       # the interpolated camera's wrapped world x this frame
var args: Dictionary = {}
var frames: int = 0
var _ring: Array = [PackedFloat64Array(), PackedFloat64Array(), PackedFloat64Array(), PackedFloat64Array()]   # frame, tick, fx, view ms
var _hud_key: Array = []          # what the greybox HUD last drew from (hud.gd redraw_key)
var _bench: Array = [PackedFloat64Array(), PackedFloat64Array(), PackedFloat64Array(), PackedFloat64Array()]
var _render_cpu := PackedFloat64Array()
var _render_gpu := PackedFloat64Array()
var _draws := PackedInt32Array()
var _quitting: bool = false
var _last_usec: int = 0
var _bench_two := PackedFloat64Array()     # wall-clock frame ms while two full panes are drawn
var _bench_other := PackedFloat64Array()   # ... and otherwise
var ui_hud: UiHud                 # UI's HUD
## Play over a network (docs/ui/lan-cards.md section 8a): Netcode's link (net/lan_link.gd), loaded by its path only in a build that packs the
## network and switches it on (ui/data/features.json lan_play: the home network and Online; online_play: Online alone), never on the web. Nothing here names a net class: a build without net/ (every
## public one, Legal RL-204) runs as before, and the menu's row says Coming.
const LAN_LINK := "res://net/lan_link.gd"
var lan_link = null
var _solo_dir: String = ""        # where this computer's own matches are kept: "" the player's user://reports; in an exported build with the network, the "saved" folder beside the game
var barks: NarrativeBarks = null   # Narrative's live barks: null while data/narrative/live_barks.json has "enabled": false
var _overlay_resume: bool = false  # the pause state the How to play card, the feedback panel or the Settings screen found when it opened
var _touch_last: bool = false     # touch was the last input device (UI's touch_ui option)
var audio: AudioVoices            # Audio's voice pool
var legacy_hud: bool = false      # F2: the greybox HUD instead of UI's
var flashes_on: bool = true       # F7: head flashes instead of the placeholder aura
var cues_on: bool = true          # Combat's cue events as placeholder poses on the fighters (tools switch it off for A/B)
var flash_legacy: bool = false    # F8: the flashes' shapes before Legal's conditions
## The developer keys (N, T, Y, F2 to F4, F6 to F11, the Alt flash keys): live only in a dev run and in a build whose dev_keys is on (dev_keys_on);
## off in the testers' package and on the site (Accessibility's G20 checklist, rows C15 and M3). --nodevkeys turns them off anywhere.
var dev_keys: bool = false
var dials := DevDials.new()   # Orb's three dials (F5, F12, Ctrl+F12; render/core/dev_dials.gd): the developer keys only; nothing is read or changed until one is pressed
## The developer keys that change what flashes or cut the picture: never while Reduce flashing is on or locked, the developer keys on or not (G20 C15).
const FLASH_DEV_KEYS: Array = ["F2", "F6", "F7", "F8", "F9", "F10"]
var flash_family: Array = RenderLook.FLASH_FAMILY.duplicate()   # each fighter's shape family (Alt+F cycles)
## The flash debug keys, in the data's order (FlashSet.ids()).
const FLASH_KEYS: Array = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0, KEY_MINUS, KEY_EQUAL, KEY_BRACKETLEFT, KEY_BRACKETRIGHT]


func _ready() -> void:
	args = parse_args()
	if not manual:
		SimPlanetLoad.strict = true   # the game never makes a cold gen 2 planet inside a match's start: the host loads it first, with UI's loading screen (a tool leaves this off)
	if args.has("flashcap") and not manual and UiHud.bypass_allowed():   # a locked build (every build players get) answers no: the word cannot skip the flashing notice there (Legal RL-469 (b))
		UiHud.notice_auto = false   # a capture run starts on the scene, as a bench does: no notice, no card (below)
	# A debug route to Animation's study scenes: never taken unless the argument is there (_study_scene), and only by
	# the game's own main scene. A tool's main is not the game (a study scene drives a main of its own, and would be
	# sent round again).
	var study: String = _study_scene()
	if study != "" and not manual and get_parent() == get_tree().root:
		for off in [set_process, set_physics_process, set_process_input, set_process_unhandled_input]:
			off.call(false)
		get_tree().change_scene_to_file.call_deferred(study)
		return
	pane = PaneWorld.new()
	add_child(pane)
	move_child(pane, 0)
	panes = [pane]
	# Every effect's shader drawn once, off-screen and behind the notice, so the driver's compile is not a fight's
	# first beam or crack (render/core/warmup.gd; Performance's audit 3.6). Not in a tool's main; `nowarmup` skips it.
	cam_rig = pane.cam_rig
	planet = pane.planet
	fighters_root = pane.fighters_root
	beams = pane.beams
	particles = pane.particles
	fighter_views = pane.fighter_views
	SimInputData.load_and_apply()   # the input data and SimAct's three numbers, before the host builds its hub
	cam_pitch = float(args.get("pitch", 0.0))
	render_scale = _render_scale()
	get_viewport().scaling_3d_scale = render_scale   # the game's own viewport; each pane's in _pane_viewport
	occlusion = PaneWorld.OCCL_STUB if String(args.get("occl", "hole")) == "stub" else PaneWorld.OCCL_HOLE
	PlanetView.streets = not args.has("nostreets")
	FighterView.damage_on = not args.has("nodamage")
	PlanetView.windows = not args.has("nowindows")
	host = SimHost.new()
	host.vfx.cracks_enabled = true     # Orb asked for cracked ground; VFX's destruction stays off until B2's events (F6)
	host.vfx.embers_enabled = true     # VFX's scorch embers, in place of ImpactFx's scorch sparks (Ctrl+F6)
	RenderAnim.is_enabled()            # reads --press-styles / --no-press-styles
	host.vfx.press_enabled = RenderAnim.press_styles   # one switch for the press styles: the body motion (Animation) and the looks (VFX) start off together, Shift+F7 flips both
	if args.has("novfx"):
		host.vfx.enabled = false
	if args.has("vfx-quality"):
		host.vfx.quality = clampi(int(args["vfx-quality"]), 0, 2)
		host.vfx.auto_quality = false
	if args.has("bench"):
		host.vfx.auto_quality = false
	hud.main = self
	ui_hud = preload("res://ui/hud/ui_hud.tscn").instantiate()
	$HUD.add_child(ui_hud)
	$HUD.move_child(ui_hud, 0)    # under the greybox overlay, which keeps the take-over prompt and the perf readout
	ui_hud.anchor_fn = _hud_anchor
	ui_hud.strip_fn = _hud_strip
	ui_hud.split_fn = _split_record
	ui_hud.flash_fn = _hud_flash
	ui_hud.howto_opened.connect(_on_howto_opened)
	ui_hud.howto_closed.connect(_on_howto_closed)
	ui_hud.pc_last = _pc_last_used   # How to play goes by what was last used on this PC
	ui_hud.feedback_opened.connect(func(_context): _hold_for_overlay())
	ui_hud.feedback_closed.connect(_release_overlay)
	ui_hud.feedback_fn = _feedback_context
	ui_hud.settings_opened.connect(_hold_for_overlay)
	ui_hud.settings_closed.connect(_release_overlay)
	# The panel cut-in's border takes each fighter's lane colour from UI (it fires at the HUD's first advance).
	ui_hud.lane_colors_changed.connect(_on_lane_colors)
	if not OS.has_feature("web"):
		ui_hud.lan_report_fn = _record_report   # A-UI-02: a solo or couch match is kept as a file in user://reports/ (MatchRecorder); the web page has its own download
		UiReportLogs.start(MatchRecorder.DIR)   # X-28: the report folder also gets the game's logs; a start after a run that did not close properly puts the dead run's log there at once (ui/core/ui_report_logs.gd)
	if not manual and (UiData.feature("lan_play") or UiData.feature("online_play")) and not OS.has_feature("web") and ResourceLoader.exists(LAN_LINK):
		lan_link = load(LAN_LINK).new(self)
		lan_link.lanOn = UiData.feature("lan_play")   # before the HUD has the link: its menu reads what the link offers then
		lan_link.onState = ui_hud.net_state   # the link's states, to the cards
		ui_hud.lan_link = lan_link
		ui_hud.report_lan = true   # the report zip takes the saved folder beside the game, where a network match is kept
		# The card names that folder, so a solo or couch match goes there too (Orb's playtest, 24 December). Where it can't be written (a protected folder, a macOS app), or from
		# the editor, where the executable is Godot's own, the player's folder stays and the card names that one.
		if not OS.has_feature("editor"):
			var beside: String = lan_link.saved_dir()   # beside the game; on a Mac the game's own data folder (Netcode's NetLan.savedDir)
			DirAccess.make_dir_recursive_absolute(beside)
			var probe := FileAccess.open(beside.path_join("write-test.tmp"), FileAccess.WRITE)
			if probe != null:
				probe.close()
				DirAccess.remove_absolute(beside.path_join("write-test.tmp"))
				_solo_dir = beside
		ui_hud.report_solo_elsewhere = _solo_dir == ""
		var own_report: Callable = ui_hud.lan_report_fn
		ui_hud.lan_report_fn = func(tags: String, note: String, reason: String = "report") -> String:
			if lan_link.in_match():
				return lan_link.report(tags, note)   # a network match is kept by its link, with both PCs' presses
			return own_report.call(tags, note, reason) if own_report.is_valid() else ""
	# The pause menu's "hand player two back to the AI" entry.
	ui_hud.player_two_leave_requested.connect(_on_player_two_leave)
	ui_hud.form_prompt_shown.connect(_on_form_prompt)
	ui_hud.haptic_requested.connect(_on_haptic)
	ui_hud.pause_menu_opened.connect(_on_pause_menu_opened)
	ui_hud.pause_menu_closed.connect(_on_pause_menu_closed)
	ui_hud.new_match_requested.connect(_on_new_match)
	ui_hud.menu_changed.connect(_on_menu_changed)
	ui_hud.loading_back_requested.connect(_on_loading_back)
	ui_hud.build_share_fn = build_share   # the loading bar moves on while the panes are built (UiLoading.overall)
	UiModes.skid_ready = UiData.feature("skid_practice") and SimInputData.skid_signals_on() and not _skid_practice_setup(0).is_empty()   # the practice row, only where it starts and LT works on a thrown body
	ui_hud.menu_started.connect(_on_menu_started)   # the start menu's Start, and the match-over card's Play again (docs/ui/start-menu.md)
	ui_hud.planet_fn = _planet_played   # which planet the menu's choices make, for "Where the fight starts" (docs/ui/pick-your-ground.md)
	ui_hud.quit_requested.connect(func(): get_tree().quit())   # "Close the game" answered yes on the start menu, the pause menu or the match-over card (docs/ui/menus-a1.md)
	ui_hud.option_changed.connect(_on_option_changed)
	# The hub's defaults go into the HUD first (its legend and prompts show the layouts in use) ...
	ui_hud.set_option("pad_preset", host.hub.pad_preset)
	ui_hud.set_option("pad_preset_p2", host.hub.pad_preset)
	ui_hud.set_option("touch_preset", host.hub.touch_preset)
	ui_hud.remap_slot_changed.connect(_on_remap_changed)
	# Which player a pad drives, so UI's Remap screen opens on the player whose pad pressed.
	ui_hud.pad_slot_fn = func(device: int) -> int:
		for s in range(2):
			if int(host.hub.slot_pad[s]) == device and bool(host.hub.claimed[s]):
				return s
		return -1
	if not manual and not args.has("bench") and not args.has("frames") and not args.has("shot"):
		# ... then what the player saved on the Settings screen, so the saved choice wins (the order matters). The
		# tools, the bench and scripted runs keep the defaults, so a saved option never changes a check or a measurement.
		ui_hud.load_saved_options()
	# Each player's own controller layout, whatever was saved (an option that loads at its default fires no change).
	_on_option_changed("pad_preset", ui_hud.opts["pad_preset"])
	_on_option_changed("pad_preset_p2", ui_hud.opts["pad_preset_p2"])
	_on_option_changed("energy_style", ui_hud.opts.get("energy_style", "hold"))
	_on_option_changed("energy_style_p2", ui_hud.opts.get("energy_style_p2", "hold"))
	for key in HOLD_STYLE_OPTIONS:
		_on_option_changed(key, ui_hud.opts.get(key, "hold"))
		_on_option_changed(key + "_p2", ui_hud.opts.get(key + "_p2", "hold"))
	for key in CHARGE_OPTIONS:
		_on_option_changed(key, ui_hud.opts.get(key, false))
	_touch_last = bool(ui_hud.opts["touch_ui"])
	ui_hud.touch_state_fn = host.touch.display_state
	host.drained.connect(_on_drained)
	host.flashes_due.connect(_on_flashes_due)
	host.input_note.connect(_on_input_note)
	Input.joy_connection_changed.connect(_on_joy_connection)
	audio = AudioVoices.new(host.audio_cues.bank)
	add_child(audio)
	host.audio_cues.bank.warm()   # render every sound now, so none renders in the middle of a fight (headless too: a tool times first plays as the game has them)
	RenderBoot.leave = str(args.get("noact", "")).split(",", false)
	if not manual and not args.has("nowarmup") and _boot_staged():
		# The game's own start on a screen (render/core/boot.gd; the EP's boot brief): the boot's line now and pane 0
		# hidden; the match's pieces, then the panes' (a load phase of their own, _step_build), then the programs'
		# compile a few a frame. The sim waits for it all (frame()).
		boot = RenderBoot.new()
		add_child(boot)
		boot.begin([pane], RenderLook.BOOT_WORDS)
	SimHost.draw_others = args.has("others")   # 2v2: the other fight drawn; off; --others, ?others=1 on a local page
	RenderTileGround.on = not args.has("notiles") and not strip_ground   # the globe ground: on (Orb's decision 3, 2026-11-13; A-RENDER-01);
	# --notiles, ?notiles=1 on a local page, or a tool's strip_ground: the old strip ground for a test. The camera's block below follows it.
	# The camera Orb played on 9 November, from Camera's data (data/camera/swing.json "pieces", A-CAMERA-01), at a plain start. The swing and the
	# peak launch also need the globe ground drawn: the peak shot's widest view needs the globe (docs/camera/swing-view.md), so on the flat ground
	# they stay off.
	split_rig.swing_view = CamPlaces.piece("swingView") and RenderTileGround.on
	split_rig.peak_launch = CamPlaces.piece("peakLaunch") and RenderTileGround.on
	split_rig.curve = split_rig.curve and RenderTileGround.on   # (the strip ground is flat: docs/camera/curve.md)
	split_rig.launch_director = CamPlaces.piece("launchDirector")
	split_rig.close_brawl = CamPlaces.piece("closeBrawl")
	split_rig.readable = CamPlaces.piece("readable")
	split_rig.split_share = float(CamPlaces.data().get("splitShare", 0.0))
	split_rig.follow_through = CamPlaces.piece("followThrough")
	split_rig.flight_reveal = CamPlaces.piece("flightReveal")
	split_rig.flat_mode = String(args.get("flat", CamPlaces.flat_mode()))   # flat=wide or flat=hold still chooses it, for a comparison (launch-director.md)
	RenderTileGround.rate = float(args.get("tilerate", 0.0))
	RenderTileGround.quick = args.has("tilequick")
	RenderTileGround.near_mode = int(args.get("nearmode", RenderLook.TILE_NEAR_DEFAULT))
	RenderTileGround.share = float(args.get("tileshare", 100.0)) / 100.0
	RenderTileGround.gen = int(args.get("tilegen", 3))
	RenderTileGround.fore_tone = not args.has("nofore")
	dev_keys = dev_keys_on() and not args.has("nodevkeys")   # the developer keys (G20 C15, M3): a dev run or a dev_keys build; --nodevkeys, ?nodevkeys=1 off
	ui_hud.join_dev_keys = dev_keys   # the join words name T only where T works (GB-028)
	RenderTileGround.near_floor = RenderLook.NEAR_FLOOR and not args.has("nonearfloor")   # the near ground's darkest step lifted; --nonearfloor, ?nonearfloor=1 as before
	BeamView.runs_out = (BeamView.runs_out_data() or args.has("beamrunsout")) and not args.has("nobeamrunsout")   # the beam that goes on through a struggle's loser runs out, it doesn't fade first (data/render/beam-end.json)
	BeamView.clash_carry = RenderLook.BEAM_CLASH_CARRY and not args.has("nobeamcarry")   # the beam born of a clash takes over its strength; --nobeamcarry, ?nobeamcarry=1 as before
	RenderTileGround.fore_relief = RenderLook.FORE_RELIEF and not args.has("noforerelief")   # the near ground keeps its relief; --noforerelief, ?noforerelief=1 the old rule
	RenderTileGround.water_edge = RenderLook.TILE_WATER_EDGE and not args.has("nowateredge")   # the water's tiles without a skirt; --nowateredge, ?nowateredge=1 as before
	RenderTileGround.street_dry = RenderLook.TILE_STREET_DRY and not args.has("nostreetdry")   # no street paint under the sea; --nostreetdry, ?nostreetdry=1 as before
	RenderTileField.wet_deep = RenderLook.WET_DEEP and not args.has("nowetdeep")   # deep water at its own level; --nowetdeep, ?nowetdeep=1 as before
	RenderTileGround.steady_lens = (RenderLook.STEADY_LENS or args.has("steadylens")) and not args.has("nosteadylens")   # F1 (docs/rendering/crater-quiver.md)
	if args.has("steadyfill"):   # a bench only: the ground's tile fill does the same work every frame, whatever the frame time (docs/perf/speed-rows-1-2.md)
		RenderTileField.steady_fill = true
	RenderTileGround.planet_line = (RenderLook.PLANET_LINE or args.has("planetline")) and not args.has("noplanetline")   # F2
	RenderTileGround.crack_planet = (RenderLook.CRACK_PLANET or args.has("crackplanet")) and not args.has("nocrackplanet")   # F5
	RenderTileGround.street_laid = (RenderLanes.data().get("laid", false) == true or args.has("streetlaid")) and not args.has("nostreetlaid")   # streets-laid (data/render/streets.json)
	RenderTileField.mask2d = (RenderTileField.places_data().get("mask2d", false) == true or args.has("placemask")) and not args.has("noplacemask")   # the place mask on two axes (data/render/places.json)
	RenderGroundScars.on = (RenderGroundScars.data().get("enabled", false) == true or args.has("gscars")) and not args.has("nogscars")   # ground scars, ground B step 3 (data/render/ground-scars.json)
	RenderTileGround.rims = (RenderTileGround.still_data().get("rims", false) == true or args.has("groundrims") or args.has("groundread")) and not args.has("nogroundrims")   # closed edges between the ground's tiles (data/render/still-ground.json)
	RenderTileStore.on = RenderTileGround.rims and (RenderTileGround.still_data().get("kept", false) == true or args.has("groundkept")) and not args.has("nogroundkept")   # the planet's own points kept, with closed edges only (RenderTileStore)
	RenderTileField.burn_now = (RenderTileGround.still_data().get("burns", false) == true or args.has("burnsnow")) and not args.has("burnwaits")   # a beam's burn in the ground in its own frame (data/render/still-ground.json)
	GroundSecond.on = (RenderTileGround.still_data().get("startSecond", false) == true or args.has("startsecond")) and not args.has("nostartsecond")   # up to a second more of the load for the ground of the opening's picture (render/core/ground_second.gd)
	RenderTileField.queue_on = (RenderTileGround.still_data().get("queue", false) == true or args.has("groundqueue")) and not args.has("nogroundqueue") and not RenderTileGround.rims   # what's missing of the ground is made by how much it shows, and before it's in the picture (data/render/still-ground.json queue)
	RenderTileField.door_on = (RenderTileGround.still_data().get("door", false) == true or args.has("grounddoor")) and not args.has("nogrounddoor") and not RenderTileGround.rims   # a finished tile waits while a picture has it (door)
	RenderTileField.floor_adds = (RenderTileGround.still_data().get("floorAdds", false) == true or args.has("flooradds")) and not args.has("noflooradds") and not RenderTileGround.rims   # a new crater's level floor adds to a trench under it, as in the match (data/render/still-ground.json floorAdds)
	RenderTileField.floor_at_points = (RenderTileGround.still_data().get("floorPoints", false) == true or args.has("floorpoints")) and not args.has("nofloorpoints")   # a new crater's level floor as the tiles will have it, from its first picture on
	RenderTileField.heaps_quick = (RenderTileGround.still_data().get("heapsQuick", false) == true or args.has("heapsquick")) and not args.has("noheapsquick")   # a heap's points are made again from the bare ground their tile keeps (data/render/still-ground.json heapsQuick)
	RenderTileField.one_pass = (RenderTileGround.still_data().get("onePass", false) == true or args.has("onepass")) and not args.has("noonepass")   # a new ground tile is made in one pass (data/render/still-ground.json)
	RenderTileField.copies_wet = (RenderTileGround.still_data().get("wetCopies", false) == true or args.has("wetcopies")) and not args.has("nowetcopies")   # a ground tile with water in it is copied for a trench as a dry one is (data/render/still-ground.json wetCopies)
	RenderTileField.wet_step = RenderTileField.WET_STEP_FINE if RenderTileField.copies_wet and RenderTileField.wet_deep else RenderTileField.WET_STEP
	RenderTileField.town_paint = (RenderTileGround.still_data().get("townPaint", false) == true or args.has("townpaint")) and not args.has("notownpaint")   # a village's ground keeps its colour once the match runs (data/render/still-ground.json townPaint)
	RenderTileField.copies_keep = (RenderTileGround.still_data().get("copiesKeep", false) == true or args.has("copieskeep")) and not args.has("nocopieskeep")   # a copied tile takes a new crater's floor at its own points (data/render/still-ground.json copiesKeep)
	RenderTileField.grooves_keep = (RenderTileGround.still_data().get("groovesKeep", false) == true or args.has("grooveskeep")) and not args.has("nogrooveskeep")   # a heap leaves a copied tile's grooves as they are (data/render/still-ground.json groovesKeep)
	RenderTileGround.stands = (RenderTileGround.still_data().get("bodiesStand", false) == true or args.has("bodiesstand")) and not args.has("nobodiesstand")   # a body lands on the ground that is drawn, on the line or beside it (data/render/still-ground.json bodiesStand)
	RenderTileGround.soft_line = (RenderTileGround.sight_data().get("softLine", false) == true or args.has("softline")) and not args.has("nosoftline")   # the hold comes in over the first steps in front of the line (data/render/sight-line.json softLine)
	RenderTileGround.swing_line = (RenderTileGround.sight_data().get("swingLine", false) == true or args.has("swingline")) and not args.has("noswingline")   # swing-line (data/render/sight-line.json)
	RenderNearRamp.on = RenderNearRamp.wanted(args)   # near ground held down by place, not by this frame's lens (data/render/sight-line.json ramp); off unless the camera's lens rule is on
	RenderNearRamp.settles = RenderNearRamp.settling(args)   # ... and a dig takes the land in front of it down with it (ramp settles)
	RenderTileGround.line_water = (RenderTileGround.sight_data().get("endsOnWater", false) == true or args.has("linewater")) and not args.has("nolinewater")   # the sight line ends on a lake's water, not its bed (data/render/sight-line.json)
	var air: Dictionary = RenderTileGround.sight_data().get("air", {})
	RenderTileGround.air_above = (air.get("on", false) == true or args.has("airabove")) and not args.has("noairabove")   # the band of air from high up (data/render/sight-line.json air)
	RenderTileGround.air_span = Vector2(float(air.get("from", 60.0)), float(air.get("to", 120.0))) * 75.0
	var stars: Dictionary = RenderTileGround.sight_data().get("stars", {})
	SkyDrive.high_on = (stars.get("on", false) == true or args.has("starshigh")) and not args.has("nostarshigh")   # stars high up at any hour (data/render/sight-line.json stars)
	SkyDrive.high_share = float(stars.get("share", 0.5))
	RenderTileGround.turn_snap = RenderLook.LINE_TURN_SNAP and not args.has("noturnsnap")   # ... its turning line on a grid along the strip (RenderLook.LINE_TURN_SNAP)
	RenderGroundCracks.on = (RenderLook.GROUND_CRACKS or RenderGroundCracks.data().get("enabled", false) == true or args.has("gcracks")) and not args.has("nogcracks")   # ground B, G1 (it reads G0's table; data/render/ground-cracks.json enabled: the ground_cracks trial row)
	if host != null:
		host.vfx.ground_cracks = RenderGroundCracks.on   # VFX's ground-crack-gate: its crack strips are off while the ground draws its own
	RenderTileGround.ground_marks = (RenderLook.GROUND_MARKS or RenderGroundCracks.on or args.has("gmarks") or args.has("gmarkview")) and not args.has("nogmarks")   # ground B, G0
	RenderTileGround.gm_view = clampi(int(args.get("gmarkview", 0)), 0, 2)   # G0's developer look: 1 the place chart's cells, 2 the marks' reach
	RenderGroundDepth.on = (RenderLook.GROUND_DEPTH or RenderGroundDepth.data().get("enabled", false) == true or args.has("gdepth") or args.has("gdepthdbg")) and not args.has("nogdepth")   # ground B, G2 (data/render/ground-depth.json enabled: the ground_depth trial row)
	RenderGroundDepth.on_b = (RenderGroundDepth.data().get("g2b", {}).get("enabled", false) == true or args.has("gdepthb")) and not args.has("nogdepthb")   # G2b, Art's cues 3 and 5 (data/render/ground-depth.json g2b)
	RenderGroundBorders.choose(args)   # where two kinds of ground meet: no sea floor on a beach, and borders as wide on every tile (data/render/ground-borders.json; --shore=<units>, --kindedge=<0, 1 or 2>, ?shore= and ?kindedge= on a local page)
	RenderCraterBands.on = (RenderCraterBands.data().get("enabled", false) == true or args.has("cbands")) and not args.has("nocbands")   # crater bands (data/render/crater-bands.json enabled: the crater_bands trial row; Art's crater-wall-bands.md)
	var cw: String = VfxCollapse.word()
	RenderSlideHeap.on = (RenderSlideHeap.data().get("enabled", false) == true or args.has("slideheap")) and not args.has("noslideheap")   # the heap a stopped body lies against (data/render/slide-heap.json enabled: the slide_heap trial row)
	RenderPlough.on = (RenderPlough.data().get("enabled", false) == true or args.has("plough")) and not args.has("noplough")   # the body ploughs (data/render/plough.json enabled: the plough trial row)
	RenderPlough.cut_first = (RenderPlough.data().get("cutFirst", false) == true or args.has("slidefirst")) and not args.has("slidewaits")   # the trench along a slide goes into the ground before any other groove that waits (data/render/plough.json cutFirst)
	RenderPlough.down_again = (RenderPlough.data().get("downAgain", false) == true or args.has("downagain")) and not args.has("nodownagain")   # after a hop a body opens the ground from where he came down (data/render/plough.json downAgain)
	RenderPlough.ground_ahead = (RenderPlough.data().get("groundAhead", false) == true or args.has("groundahead")) and not args.has("nogroundahead")   # the trench ahead by the ground he'll be on (data/render/plough.json groundAhead)
	RenderCollapse.on = (RenderCollapse.data().get("enabled", false) == true or cw == "1") and cw != "0"   # the collapse (data/render/collapse.json enabled: the building_collapse trial row; VFX's word ?collapse=1 / --collapse=1, =0 off)
	RenderCollapse.footing = (RenderCollapse.data().get("footing", false) == true or args.has("footing")) and not args.has("nofooting")   # the plain footing (data/render/collapse.json footing: the house_footing trial row)
	if host != null:
		host.vfx.collapse_on = RenderCollapse.on   # VFX's chunks and dust on the same schedule (render/vfx/collapse.gd)
	RenderSeeThrough.near = RenderSeeThrough.data().get("nearHouses", false) == true   # ... its near_houses trial row
	RenderSeeThrough.calm = RenderSeeThrough.data().get("calmTown", false) == true   # ... and calm_town
	RenderSeeThrough.run = RenderSeeThrough.data().get("runCalm", false) == true   # ... and run_calm
	RenderSeeThrough.own = RenderSeeThrough.data().get("ownOpening", false) == true   # ... and own_opening
	RenderSeeThrough.trees = RenderSeeThrough.data().get("treesWhole", false) == true   # ... and trees_whole
	RenderSeeThrough.slide = RenderSeeThrough.data().get("slideBody", false) == true   # ... and slide_house
	RenderSeeThrough.on = (RenderSeeThrough.data().get("enabled", false) == true or args.has("seethrough")) and not args.has("noseethrough")   # see-through (data/render/see-through.json enabled: the see_through trial row)
	RenderGroundDepth.dbg = clampi(int(args.get("gdepthdbg", 0)), 0, 2)   # G2's developer look: 1 each corner's jitter, 2 each jittered cell
	RenderTileGround.crater_look = not args.has("nocraterlook")   # Art's crater and scar look on the tile ground: on (Orb's decision 3, 2026-11-13;
	# A-RENDER-04: the black fill gone); --nocraterlook, ?nocraterlook=1 on a local page, the old full-width scar to compare
	host.stepped_start = not manual and not args.has("syncstart") and not args.has("flashcap")   # the match starts in pieces, the loading screen between them (docs/architecture/match-start.md); a tool's main starts it whole
	if args.has("thrower"):   # the computer thrower's set-up (sim/director/thrower.gd), to try or to film: --thrower=6 on planet 6, --thrower=6,tap with X after each throw, --thrower=6,chase and it comes after a take-off too. Player one has only LT, and with chase the stick to take off
		var who: PackedStringArray = str(args["thrower"]).split(",")
		start_match(int(args["seed"]) if args.has("seed") else fresh_seed(), {"p1": false, "p2": false}, DirThrower.setupFor(int(who[0]) if int(who[0]) > 0 else int(DirThrower.data().planets[0]), who.has("tap"), who.has("chase")))
	else:
		start_match(int(args["seed"]) if args.has("seed") else fresh_seed())
	if args.has("human"):
		take_over()
	if args.has("legacy-hud"):
		set_legacy_hud(true)
	roll_on = RenderLook.CAMERA_ROLL_ON or args.has("roll")   # the camera roll on climaxes: off by default (2026-10-22)
	drift_on = RenderLook.SLOW_DRIFT_ON or args.has("drift")   # the slow drift of the far land and sky: off by default (2026-10-22)
	PlanetView.cull_on = RenderLook.SPLIT_CULL_ON and not args.has("nocull")   # the split's culling: on; --nocull for the A/B (2026-10-23)
	PlanetView.view_fast = not args.has("noviewfast")   # the view update's short cuts (the same look): on; --noviewfast for the A/B (2026-10-27)
	PlanetView.pane_sweep = RenderLook.PANE_SWEEP_ON and not args.has("nopanesweep")   # the building sweep by view (the same look): on; --nopanesweep for the A/B (2026-10-29)
	SimHost.clash_sparks_at_knot = RenderLook.CLASH_SPARKS_AT_KNOT and not args.has("noclashsparks")   # the clash's sparks where the knot is drawn; --noclashsparks as before
	PlanetView.cover_on = RenderLook.COVER_ON and not args.has("nocover")   # the biomes' cover: on; --nocover for the A/B (2026-10-23)
	PlanetView.calm_step_on = RenderLook.CALM_STEP_ON or args.has("calmstep")   # the contrast knobs under Reduce flashing (off; G4, 2026-12-09): A, the ground's steps
	PlanetView.calm_split_on = (RenderLook.CALM_SPLIT_ON or args.has("calmsplit")) and not args.has("nocalmsplit")   # ... A while the split screen is open
	PlanetView.calm_snow_on = RenderLook.CALM_SNOW_ON or args.has("calmsnow")   # ... B, the snow
	PlanetView.calm_crater_on = RenderLook.CALM_CRATER_ON or args.has("calmcrater")   # ... C, the craters
	PlanetView.fill_on = RenderLook.WATER_FILL_ON and not args.has("nofill")   # the water fill's drama: on; --nofill for the A/B
	PlanetView.ladder_on = RenderLook.FAR_LADDER_ON and not args.has("noladder")   # the far land's ridges: on; --noladder for the A/B
	GroundField.fine_on = not args.has("nofine")   # gen 2's fine palettes in the band: on; --nofine for the A/B
	far_on = RenderLook.FAR_MAP_ON or args.has("farmap")   # the planet's own far land: off by default (2026-10-22)
	_far_now = args.has("farnow")
	hud.key_help = args.has("keyhelp")   # the greybox prompt and key help: off by Orb's minimal rule (2026-10-19)
	if not manual:
		split_view = SplitView.new()
		add_child(split_view)
		_sync_split_options()
		if not args.has("nosplit"):
			if host.loading():
				_attach_pending = true   # the boot's match is starting in pieces: the split attaches when it is built (_match_built), after it, as after a whole start
			else:
				split_view.attach(self)
	if not manual and not args.has("nowarmup"):
		if boot != null:
			if not host.loading() and _build_queue.is_empty():
				boot.compile(all_panes(), pane.get_world_3d())   # a start that was whole (--syncstart): the panes are built already
		else:
			var warm := RenderWarmup.new()
			add_child(warm)
			if args.has("bench"):
				warm.views = func() -> Array: return [] if host.loading() or not _build_queue.is_empty() else all_panes()
			warm.start(pane.get_world_3d())   # after the split view: pane 0's own world, with its environment
	# Tools' capture hook (--flashcap, on the web /play/?flashcap=1): the game is stepped a tick at a time from the
	# page, for the frame analyser. Never in normal play, and never under a tool's own main.
	# Legal's RL-196: a BUILD-TIME feature, never a URL word or a console flag: an unlocked tree (dev, scratch, check-clip) attaches it as always; the locked export (the public demo) only when it was
	# built as the measurement export (ui/data/features.json capture_hook, set by tools/site-pin.mjs --hook for the nightly), never the deployed one.
	if args.has("flashcap") and not manual and OS.has_feature("web") and get_parent() == get_tree().root and (UiData.feature("capture_hook") or not UiData.rf_locked()):
		flashcap = FlashCapture.new(self)
	if not manual and not args.has("bench") and not args.has("frames") and not args.has("shot") and flashcap == null and not ui_hud.howto_seen():
		ui_hud.show_howto(true)     # the first run's How to play card (docs/ui/hud-spec.md section 17)
	_sky_args()
	if args.has("bench") or args.has("novsync"):
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_apply_display(true)   # a saved Window choice (A-PERF-08)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)


func _exit_tree() -> void:
	UiReportLogs.stop()   # a clean close: the run marker goes (a start that finds it knows the last run did not close properly)
	if host == null:
		return   # the game never started here (the study route left at once)
	SimCore.dispose(host.S)
	for p in all_panes():
		p.mats.clear()


## Every pane: the split's, then Camera's inset if there is one.
func all_panes() -> Array:
	return panes + [inset] if inset != null else panes


## The players' auras (VFX's aura-choice, docs/vfx/aura-choice.md): at a match's start this PC's player wears the card's choice
## (ui_hud.aura_of) and, in a network match, the friend wears the one their hello carried (host.peer_aura; Netcode's). A choice is
## {"pattern", "colour"} or {} for the fighter's own glow; VFX cleans it. Drawn only: never the sim's. Guarded: nothing until those land.
func _wear_auras() -> void:
	var lp: Script = VfxLookProfile
	if not lp.has_method("wear") or not ui_hud.has_method("aura_of") or not UiData.feature("aura_pick"):
		return   # (with the card off, a fighter nobody dresses keeps the trial's look, as VFX's contract has it)
	var mine_slot: int = int(host.call("local_slot")) if host.has_method("local_slot") else 0
	var mine: Dictionary = ui_hud.call("aura_of", 0)
	lp.call("wear", mine_slot, str(mine.get("pattern", "")), str(mine.get("colour", "")))
	var theirs = host.call("peer_aura") if host.has_method("peer_aura") else null
	if theirs is Dictionary:   # the friend's hello carried a choice ({} their own glow)
		lp.call("wear", 1 - mine_slot, str(theirs.get("pattern", "")), str(theirs.get("colour", "")))


## ... and all taken off as a match is left for the next one.
func _take_off_auras() -> void:
	var lp: Script = VfxLookProfile
	if lp.has_method("take_off_all"):
		lp.call("take_off_all")


## Controls' D-pad Up presses since the last frame (InputHub.take_view_events, w13-target-clicks): a tap opens the partner strip (UI's
## SplitView.partner_tap; a hold is the camera's, when the ring work lands). Both ends guarded: nothing until their parks land.
func _view_events() -> void:
	if not host.hub.has_method("take_view_events"):
		return
	for e in host.hub.take_view_events():
		if str((e as Dictionary).get("kind", "")) == "tap" and split_view != null and split_view.has_method("partner_tap"):
			split_view.partner_tap()


## A new match. setup: additions to the match setup; left out, the game's own (_match_setup), and the host files the
## opening it composes in the session's intro memory.
func start_match(seed: int, ai: Dictionary = {}, setup = null) -> void:
	_take_off_auras()
	_build_queue.clear()   # a match started while the boot builds the panes (the notice's Start): those steps were the old match's
	host.hub.set_net_seat(-1)   # Controls' one seat of a network match ends with it; lan_start opens it again below
	var own: bool = not (setup is Dictionary)
	var su: Dictionary = _match_setup(seed) if own else setup
	if strip_ground and not su.has("planet") and not su.has("world"):
		su = su.duplicate()
		su["world"] = "arena"   # a tool pinned to the old strip ground plays the hand-made arena, whatever world the data names by default (WorldDefault, GW1b)
	host.new_match(seed, ai, RenderTileGround.setup_of(su) if RenderTileGround.on else su, own)
	if host.loading():
		ui_hud.show_loading(host.load_phase(), host.load_progress())   # frame() steps the load; the match is built when it is made (_match_built)
		return
	if not manual and flashcap == null:
		# The stepped build: a planet made ahead (the menu makes it while the player chooses) has its match built a few steps a frame too
		# (_step_build; frame() holds the sim until the last), and the boot compiles when it's done, as it did after the whole build.
		_build_queue = _match_built_steps()
		_build_total = _build_queue.size()
		_build_boot = boot != null
		_build_phase = "match"
		ui_hud.show_loading(_build_phase, 1.0)
		_step_build()
		return
	_match_built()
	if boot != null:
		boot.compile(all_panes(), pane.get_world_3d())   # a match built whole while the boot waited for its panes (once: boot.compile)


## What follows the sim's new match: the camera, the far land, the HUD's fighters, the panes and the first picture.
func _match_built() -> void:
	for st in _match_built_steps():
		while not st.call():
			pass


## _match_built as steps (each a Callable that returns true when done; the boot runs them a few a frame, _step_build):
## the camera, the far land and the HUD's fighters; each pane's build (PaneWorld.build_steps); the flashes and the
## split; the first picture; the tile ground's buildings stood on it; the split's attach that waited for the boot's
## match.
func _match_built_steps() -> Array:
	var steps: Array = [_mb_begin]
	for p in all_panes():
		steps.append(_mb_pane_hub.bind(p))
		steps.append_array(p.build_steps(host.S))
		steps.append(_mb_pane_flashes.bind(p))
	steps.append_array([_mb_end, _mb_picture, _mb_second, _mb_opening, _mb_attach])
	return steps


func _mb_begin() -> bool:
	_match_ever = true
	_second = GroundSecond.new()
	if not manual and (args.has("nointro") or args.has("bench") or args.has("flashcap")):
		print("match started (nointro, bench or flashcap run): %s" % ("a Pile-On" if host.S.hordeOn else "not a Pile-On"))
	camera_roll.reset()
	_drift_t0 = host.S.T
	if far_on:
		far_land.begin(host.S, _far_now)   # a match's start is a cut: the planet's far land shows from here if its map is whole
	var fl: Array = UiSimBridge.fighters(host.S)
	ui_hud.setup(fl[0], fl[1])
	barks = NarrativeBarks.make(host.S, host.setup_used)
	if host.hub.has_method("set_target_clicks_live"):
		host.hub.set_target_clicks_live(host.S.hordeOn or host.other_count() > 0)   # Controls' clicks (w13-target-clicks): more than one enemy to pick
	_wear_auras()
	return true


func _mb_pane_hub(p: PaneWorld) -> bool:
	p.vfx_layer.hub = host.vfx
	return true


func _mb_pane_flashes(p: PaneWorld) -> bool:
	for v in p.fighter_views:
		v.flashes_on = flashes_on
	return true


func _mb_end() -> bool:
	for i in range(fighter_views.size()):
		_setup_flash(fighter_views[i], i)
	var vp: Vector2 = get_viewport().get_visible_rect().size
	split_rig.reset(host.S, vp.x, vp.y)
	return true


func _mb_picture() -> bool:
	render_view(host.alpha())
	return true


## The tiles that first picture asks for, for up to a second (off: none), before the buildings are stood on them.
func _mb_second() -> bool:
	return _second.step(all_panes(), host)


## The tile ground's buildings stood on it before the match's first frame (PlanetView.stand_opening), a share at a time,
## so that frame finds them standing and does not stand every one in view at once. The boot's load, in steps behind the
## loading screen, stands every building; a match built whole stands the first picture's alone (the rest as the sweep
## comes to them), so its one long frame is not longer by the whole planet's.
func _mb_opening() -> bool:
	var every: bool = not _build_queue.is_empty()
	var done: bool = true
	for p in all_panes():
		if p.planet != null and not p.planet.stand_opening(host.S, every):
			done = false
	return done


func _mb_attach() -> bool:
	if _attach_pending:
		_attach_pending = false
		split_view.attach(self)
	return true


## What the game adds to a match's setup: a composed intro (docs/architecture/dynamic-intros.md, the record form).
## The sim draws the scenario, who arrives first and the gap from the match seed and the record. The record carries
## what the host remembers of the pair this session (SimHost.intro_record): `take`, so a rematch on the same seed
## opens another way, and `avoid`, the pair's last five scenarios. No facts are sent: the sim uses its default ones.
## With --nointro nothing is added and the sim's own default stands: the
## match starts from the intro's end state (both entrance craters dug, no pre-clock tick). --bench does the same, so
## its frames are a fight's from the first, as they always were. A tool that drives the scene itself never adds
## anything, so its matches are the ones its own reference sim plays. (--intro once asked for the intro; it is
## accepted and does nothing.) In those runs a mode the menu has picked still holds, with its waves and attack speed; with
## nothing picked the setup names none of the three, and the build's own switch decides, as it did.
func _match_setup(seed: int = 0) -> Dictionary:
	if manual or args.has("nointro") or args.has("bench") or args.has("flashcap"):
		var plain := _planet_setup()
		plain.merge(_slots_part())
		plain.merge(_ai_part())
		if _mode_picked:
			if host != null:   # a check that asks main for its setup without the scene has no host, so no saved setting (match_setup_check.gd)
				plain.merge(host.hub.push_part(_dev_next))
			plain.merge(_horde_part())
			plain.merge(_waves_part())
			plain.merge(_pace_part())
		return plain
	var su: Dictionary = {"intro": host.intro_record(seed)}
	su.merge(_planet_setup())
	su.merge(_ai_part())
	su.merge(_slots_part())
	su.merge(_horde_part())
	su.merge(_waves_part())
	su.merge(_pace_part())
	su.merge(host.hub.push_part(_dev_next))
	if not strip_ground:   # (a tool pinned to the old strip ground plays no planet)
		su.merge(_start_part(WorldDefault.apply(su, seed, true)))   # a New match names no planet: asked of the planet it will play
	return su


## The planet's baked start (World's data/biomes/starts-baked.json, read at once): {"arena"} for this setup's planet, {} when the starts are off, the setup already names an arena or the file
## has none for it (docs/world/pick-a-kind.md). The one place the game reads it, so the planet made ahead, Start, New match and a network host agree.
func _start_part(setup: Dictionary) -> Dictionary:
	var st: Dictionary = WorldStarts.baked(setup)
	return {"arena": st.arena} if not st.is_empty() else {}


## The computer's level, from the start menu's choice (UI: the menu config's ai_level). It is part of every match's setup after the menu has run ("aiLevel", read by SimCore), so New match
## and Play again keep it; "" until then, when the setup carries none and the match runs at the data's own level.
var _ai_level: String = ""
var _horde: bool = false   # the start menu's mode is Horde (UI: cfg.mode "horde"): every match of the run carries "horde" in its setup (docs/ui/horde-ui.md); Simulation's switch decides whether the sim plays it
var _size_picked: String = ""   # the menu's size row at the last Start (World's sizes.json): New match keeps it (_planet_setup); "" before any Start

## What each player is about to play on, while the menu's Start builds its setup: the slots are claimed after the match is started. [] the slots' own.
var _dev_next: Array = []


## The same dealing as the claim at the end of _on_menu_started: the pads in order to whoever asked for one, else the keyboard.
func _devices_of(cfg: Dictionary) -> Array:
	var out: Array = []
	var pads: int = Input.get_connected_joypads().size()
	for k in ["p1", "p2"]:
		var pad: bool = str(cfg.get(k, "kb")) == "pad" and pads > 0
		pads -= 1 if pad else 0
		out.append("pad" if pad else "kb")
	return out


var _mode_picked: bool = false   # a menu Start has named the mode: it holds in a bench, nointro or flashcap run too (_match_setup)


## The menu's mode, waves and attack speed, as Start takes them.
func _take_mode(cfg: Dictionary) -> void:
	_horde = str(cfg.get("mode", "")) == "horde"
	_waves = int(cfg.get("waves", 0)) if cfg.has("waves") else 0
	_pace = str(cfg.get("pace", ""))
	_mode_picked = true


func _ai_part() -> Dictionary:
	return {"aiLevel": _ai_level} if _ai_level != "" else {}


## The host's Waves row (UI's waves-row; Game Design's rulings-2026-12-20 section 4): how many waves a Pile-On run has, 1 to 12, from the
## menu's choice ("waves" in its config), part of every Pile-On's setup after the menu has run (Encounter reads it under play.hostWaves). 0 until
## a menu with the row has run: the setup then names none, as before.
var _waves: int = 0


func _waves_part() -> Dictionary:
	return {"waves": clampi(_waves, 1, 12)} if _waves > 0 and _horde else {}


## The host's attack-speed row (UI; docs/combat/game-speed.md): a set of horde.json pace.sets, part of every Pile-On's setup while one is picked.
## "" is today's speed: the setup then names none.
var _pace: String = ""


func _pace_part() -> Dictionary:
	return {"pace": _pace} if _pace != "" and _horde else {}


func _horde_part() -> Dictionary:
	return {"horde": _horde}   # always named: with Simulation's switch on, a setup that names no "horde" plays one (SimCore.newMatch), so Versus says false (Netcode's horde-lan-pick)


## The two fighters the start menu's pick names (UI: the menu config's p1_fighter and p2_fighter, roster ids). Part of every match's setup after the menu has run ("slots", read and checked by SimCore:
## a pick the roster does not have plays the default pair), so New match and Play again keep it; empty until then.
var _slots: Array = []


func _slots_part() -> Dictionary:
	return {"slots": _slots.duplicate()} if _slots.size() == 2 else {}


## The state probe (A-CODE-03, 2026-11-14; it was a scratch patch of the private page): `?preview=1` on the web publishes window.__preview twice a second for the smoke check and the page tools: the tick, the planet's
## generation, what the world's switches read as in the running game, and the fighters' hit points. Read only: it writes nothing to the sim and changes nothing the player sees. Off without the option.
func _publish_probe() -> void:
	if frames % 20 != 0 or not OS.has_feature("web") or host == null or host.S == null:
		return
	var st = host.S
	var hp: Array = []
	for f in st.fighters:
		hp.append(snappedf(f.hp, 0.1))
	var probe: Dictionary = {"tick": host.ticks, "planetGen": WorldClimate.genNow(), "fine": st.fineCols.size(), "planet": not st.planetRing.is_empty(), "dataGen": int(WorldClimate.data().get("gen", 1)),
		"biome": DirLaunch.biomeOn(), "water": WorldFill.on(), "surface": WorldFill.surfaceOn(), "floor": WorldFill.floorOn(), "interrupts": DirWater.on(st), "turn": (WorldEpoch.enabled({}) and bool(DirCalm.cfg().get("enabled", false))), "turns": (st.epoch.n if st.epoch != null else -1),
		"errors": WorldFill.dataErrors(), "hp": hp}
	JavaScriptBridge.eval("window.__preview = Object.assign(window.__preview || {}, %s);" % JSON.stringify(probe), true)


## The planet part of the next match's setup (A-CODE-03, 2026-11-14; it was a scratch patch of the private page, tools/preview/switches.mjs): the menu's own (planet_part, held in _planet_next) when it names one,
## else the option `planet=N` of the page address or the command line (a generated planet; `touch` is 3, the golden planet matches' value, unless given). {} when neither names a planet, as before.
## The one place the three starts below read, so the early start, Start and the hook's start always agree.
func _planet_setup() -> Dictionary:
	if not _planet_next.is_empty():
		return _planet_next.duplicate()
	var out: Dictionary = {}
	if args.has("planet"):
		out = {"planet": int(args["planet"]), "touch": int(args.get("touch", 3))}
	if _size_picked != "" and (not out.is_empty() or WorldDefault.planetDefault()):
		out["planetSize"] = _size_picked   # New match keeps the size picked at Start, as it keeps the computer's level (Play again sends the Start's choices again); only where the match is a planet (planet_part's own rule)
	return out


## The seed of the next quick match: a fresh one, and with the random planet on one that does not draw the planet just played (World's WorldDefault.unlike).
func _match_seed() -> int:
	return WorldDefault.unlike(fresh_seed, int(WorldDefault.describe(host.S).planet))


## New match on the pause card. With the random planet on it draws one, as the menu's Start does (a setup that named none played the fixed planet); else as before.
func _on_new_match() -> void:
	var sd: int = _match_seed()
	if WorldDefault.randomOn() and not strip_ground and not args.has("planet"):
		_menu_seed = sd
		_planet_next = planet_part({"planet_size": _size_picked} if _size_picked != "" else {})
	start_match(sd)
	_planet_next = {}
	_menu_seed = -1


## The planet a menu's choices name, as the match's setup keys (planet, planetGen, touch, arena); {} while they name none (the menu has no such choice yet: the campaign's and the planet picker's
## choices will carry `planet`). The one place that reads it, for the early start (_on_menu_changed) and for Start (_on_menu_started), so the two always agree.
func planet_part(cfg: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	if cfg.has("planet"):
		for k in ["planet", "planetGen", "touch", "arena"]:
			if cfg.has(k):
				out[k] = cfg[k]
	elif WorldDefault.planetDefault():   # A-WORLD-01: a menu that names no planet plays the round planet, the data's (data/biomes/world.json): the fixed one for a first match, else a quick match's draw
		if _menu_seed < 0:
			_menu_seed = _match_seed()
		out = WorldDefault.part(_menu_seed, not ui_hud.first_match_played())   # the first match ever (kept across sessions by the HUD, in the settings store) plays the fixed planet, the later ones draw
	if not out.is_empty() and cfg.has("planet_size"):
		out["planetSize"] = str(cfg["planet_size"])   # the setup's size row (World's sizes.json; GW1c): medium is today's planet
	out.merge(_start_part(out))
	return out


## A kind of ground the player picked by hand (not "Surprise me") goes into the match's setup as "startPicked", with its arena: Pile-On then leaves the
## seats on it and doesn't move them to a town (sim/core/horde.gd). Start's choices and a network host's alike; the flag goes to the other PC and into
## the replay with the rest of the setup.
func _mark_pick(cfg: Dictionary) -> void:
	if str(cfg.get("start_kind", "")) != "" and str(cfg.get("ground", "surprise")) != "surprise" and _planet_next.has("arena"):
		_planet_next["startPicked"] = true


## The planet as a match of these choices plays it (the tile ground sets its own generator), so what World reads is what is played. {} where a pick would not reach the match: the menu offers none.
func _planet_played(cfg: Dictionary) -> Dictionary:
	var out: Dictionary = planet_part(cfg)
	if out.is_empty() or not RenderTileGround.on:
		return {}   # off the tile ground no pick is offered either
	return RenderTileGround.setup_of(out)


## The choices changed (or the menu opened): the planet they name is made ahead, from now, while the player decides.
func _on_menu_changed(cfg: Dictionary) -> void:
	host.prefetch(planet_part(cfg))


## Back on the loading screen: nothing is kept. The load and the planet made ahead are dropped and the start menu opens again; it is built from the saved choices, which do not include a planet pick, so
## nothing starts the load again by itself.
func _on_loading_back() -> void:
	host.cancel_load()
	ui_hud.hide_loading()
	_size_picked = str(host.setup_used.get("planetSize", "")) if _match_ever else ""   # Back drops the Start's size: a New match plays the size of the match still under the menu, and the demo match below plays the planet as the boot does
	if not _match_ever:
		start_match(fresh_seed())   # the load was the session's first match: the menu opens over the demo match the game starts with, as at boot
	ui_hud.show_start_menu(false)


## For Camera's compositor: a new pane, a follower of the first, in a SubViewport of its own (its own World3D),
## built into the current match. It is panes[1], the second fighter's pane in a split.
func make_pane(size: Vector2i) -> SubViewport:
	if panes.size() > 1:
		return panes[1].get_parent() as SubViewport   # made once: a compositor attaching again gets the same pane
	var sv := _pane_viewport(size)
	panes.append(_follower(sv))
	return sv


## For Camera's compositor: the inset pane (docs/camera/camera-v2.md section 3), a small follower of the first in a
## SubViewport of the size given. It is not one of the split's panes. Each frame main asks the compositor's
## inset_view(a) for its camera: {cam_x (wrapped world x), cam_y, cam_z (pixels per world unit in the inset's own
## viewport), and optionally jitter, pitch and cutaway}, or {} when the inset is not shown, and draws it from that.
## The compositor places the viewport's texture and switches its updates on and off.
func make_inset(size: Vector2i) -> SubViewport:
	var sv := _pane_viewport(size)
	inset = _follower(sv, false)
	inset.name = "Inset"
	return sv


## The climaxes' dutch tilt this frame, in degrees (RenderCameraRoll), for the main panes; 0 with it off.
func _roll(a: float) -> float:
	return camera_roll.update(host.S.T + a * SimConst.DT) if roll_on else 0.0


## The slow drift's angle at interpolation a (radians): DRIFT_DEG_PER_MIN of match time since it last started, up to
## DRIFT_MAX_DEG; 0 when off. A seek back restarts it.
func _drift(a: float) -> float:
	if not drift_on:
		return 0.0
	var t: float = host.S.T + a * SimConst.DT
	if t < _drift_t0:
		_drift_t0 = t
	return deg_to_rad(minf(RenderLook.DRIFT_MAX_DEG, RenderLook.DRIFT_DEG_PER_MIN * (t - _drift_t0) / 60.0))


## A new pane that draws the first pane's world, in sv, built into the current match. markers false leaves out the
## fighters' head markers (the stance badge), which would poke into the inset's close-up strip.
func _follower(sv: SubViewport, markers: bool = true) -> PaneWorld:
	var p := PaneWorld.new()
	p.source = pane
	p.markers = markers
	p.vfx_layer.hub = host.vfx
	sv.add_child(p)
	p.build(host.S)
	for v in p.fighter_views:
		v.flashes_on = flashes_on
	return p


## For Camera's compositor: the first pane moved out of this scene's world into a SubViewport of its own, so it can
## be composited like the second. It keeps its nodes and state.
func move_pane0(size: Vector2i) -> SubViewport:
	if pane.get_parent() is SubViewport:
		return pane.get_parent() as SubViewport       # already moved
	var sv := _pane_viewport(size)
	remove_child(pane)
	sv.add_child(pane)
	return sv


static func _pane_viewport(size: Vector2i) -> SubViewport:
	var sv := SubViewport.new()
	sv.size = size
	sv.scaling_3d_scale = render_scale   # the phone's lower 3D scale, as the game's own viewport (_render_scale)
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	return sv


## The tick's events that start one of Rendering's flashes, after VFX has consumed the tick (SimHost.flashes_due), so
## each asks the shared flash register after VFX's own: head flashes first (they carry what a fighter senses), then
## a perfect block's guard flash, then a cue's flare. The white body of a hit asks last (SimHost._ask_hits).
func _on_flashes_due(events: Array) -> void:
	_flash_events(events)
	_guard_events(events)
	_cue_events(events)


## How many of a head flash's pulses the shared flash register grants (FlashView.pulses_fn): each swell is a flash.
## slot: whose head it is, for the depth it is drawn at (-1: on the plane).
func _flash_pulses(wanted: int, col: Color, slot: int = -1) -> int:
	var n: int = 0
	var z: float = host.S.fighters[slot].z if slot >= 0 and slot < host.S.fighters.size() else 0.0
	for k in range(wanted):
		if host.ask_flash("head_flash", col, host.flash_px(PI * RenderLook.FLASH_HEAD_R * RenderLook.FLASH_HEAD_R, z), RenderLook.FLASH_STEP.head_flash):
			n += 1
	return n


## A fighter's head flashes: its family, the switches, and the hooks to UI (the crown, the info setting, the dimming
## of an always-on crown) and to Audio (the cue when a flash starts).
func _setup_flash(v: FighterView, i: int) -> void:
	v.flashes_on = flashes_on
	var fl: FlashView = v.flash_view
	fl.actor = i
	fl.family = String(flash_family[i % flash_family.size()])
	fl.legacy = flash_legacy
	fl.reduced_motion = bool(ui_hud.opts.get("reduced_motion", false))
	fl.crown_fn = ui_hud.crown_up
	fl.info_fn = ui_hud.info_flashes
	fl.up_fn = ui_hud.set_flash_up
	fl.started_fn = _flash_started
	fl.pulses_fn = _flash_pulses.bind(i)


func _flash_started(actor: int, id: String) -> void:
	var c = host.audio_cues.flash(host.S, actor, id)
	if c != null:
		host.pending_cues.append(c)


## Ask for a head flash on a fighter. Danger sense points at the opponent (its bearing in the fighter's facing frame).
func fire_flash(actor: int, id: String) -> void:
	if not flashes_on or actor < 0 or actor >= fighter_views.size():
		return
	var S: SimState = host.S
	var f = S.fighters[actor]
	var o = S.fighters[1 - actor]
	var b: float = rad_to_deg(atan2(o.y - f.y, SimWrap.sdx(f.x, o.x) * f.face))
	if b < -90.0:
		b += 360.0
	fighter_views[actor].flash_view.fire(id, S.T, f.hidden, b)


## Combat's cue events (the `cue` op; data/combat/finishers.json `cues`) as placeholder poses, on the fighter the cue
## names (or both) in every pane. A cue with a ring_other ring also rings the other fighter (circle). Cues with no
## pose in RenderLook.CUE_POSES (the camera, banner and HUD ones) are left to their owners.
func _cue_events(events: Array) -> void:
	if not cues_on:
		return
	var T: float = host.S.T
	for e in events:
		if e.type != "cue":
			continue
		var kind: String = String(e.kind)
		var who: int = int(e.actor)
		var pose: Dictionary = RenderLook.CUE_POSES.get(kind, {})
		# A cue's flare is a full flash: each fighter it plays on asks the register once, for every pane.
		var flare_ok: Array = [true, true]
		if float(pose.get("flare", 0.0)) > 0.0:
			for i in range(mini(2, fighter_views.size())):
				if who < 0 or i == who:
					var fr: float = RenderLook.FLASH_CUE_R * RenderLook.FLASH_GLOW_R
					flare_ok[i] = host.ask_flash("cue_flare", fighter_views[i]._aura_col, host.flash_px(PI * fr * fr, host.S.fighters[i].z), minf(1.0, float(pose.flare)) * float(RenderLook.FLASH_STEP.cue_flare))
		for pw in all_panes():
			var views: Array = pw.fighter_views
			for i in range(views.size()):
				if who < 0 or i == who:
					views[i].cue(kind, T, flare_ok[i] if i < 2 else true)
			if pose.has("ring_other") and who >= 0 and who < 2 and views.size() == 2:
				views[1 - who].ring(T, float(pose.ring_other))


## A perfect block (the sim's parry event) flashes the blocker's guard arc, in every pane.
func _guard_events(events: Array) -> void:
	for e in events:
		if e.type == "parry":
			var who: int = int(e.actor)
			# The arc's flash asks the register once, for every pane; refused, its lines flash and its fill does not.
			var full: bool = who >= 0 and who < fighter_views.size() and host.ask_flash("guard_flash", fighter_views[who]._aura_col, host.flash_px(RenderLook.GUARD_SIZE.x * RenderLook.GUARD_SIZE.y * RenderLook.FLASH_GUARD_FILL, host.S.fighters[who].z if who < host.S.fighters.size() else 0.0), RenderLook.FLASH_STEP.guard_flash)
			for pw in all_panes():
				if who >= 0 and who < pw.fighter_views.size():
					pw.fighter_views[who].guard_flash(host.S.T, full)


## The flashes today's events can drive (spec section 6); the rest wait for Encounter's events and have debug keys.
func _flash_events(events: Array) -> void:
	for e in events:
		match e.type:
			"found":
				fire_flash(int(e.actor), "found")
			"damage":
				if (e.kind == "heavy" or e.mode == "brawl_heavy") and e.victim >= 0.0:   # a heavy blow, or a hit of another kind with a heavy's weight; a medium does not
					fire_flash(int(e.victim), "hurt")
			"region_broken":
				fire_flash(int(e.actor), "hurt")
			"ko":
				fire_flash(int(e.winner), "triumph")
			"tier_up":
				fire_flash(int(e.actor), "surge")          # a stand-in until cinematic_start and cinematic_end
			"brink_exit":
				fire_flash(int(e.actor), "resolve")        # a stand-in until rally
			"banner":
				if "CLASH" in String(e.text):              # a stand-in for the prototype only
					fire_flash(0, "rage")
					fire_flash(1, "rage")


func _process(delta: float) -> void:
	if flashcap != null:
		flashcap.poll()   # the capture hook steps the game itself, a tick at a time (render/tools/flash_capture.gd)
	elif not manual:
		frame(delta)


## A frame while a planet loads: a slice of the load, and the screen reads its phase and progress. The match is built the frame its planet is made.
func _step_load() -> void:
	if not _build_queue.is_empty():
		_step_build()
		return
	var phase: String = host.load_phase()
	if host.load_step():
		if boot != null and not boot.compiling():
			# The boot: the panes' pieces a few a frame too, a load phase of their own after the sim's, the loading screen
			# still up with its bar full (it never goes back); then the compile (_step_build). A match that loads while the
			# boot compiles is built whole below: its programs are the ones being compiled.
			_build_queue = _match_built_steps()
			_build_total = _build_queue.size()
			_build_boot = true
			_build_phase = phase
			ui_hud.show_loading(_build_phase, 1.0)
			_step_build()
		elif not manual and flashcap == null:
			# The stepped build (docs/rendering/pending/stepped-build): any match that loads is built the same way, a few steps a frame, the
			# loading screen up with its bar full and the sim held until the last step (frame()). Built whole in one frame, a big planet's
			# match held the old PC still for seconds, and a network join outlasted the link's timeout (Orb's LAN test). A tool that drives
			# frames itself (manual) still has it built at once.
			_build_queue = _match_built_steps()
			_build_total = _build_queue.size()
			_build_boot = false
			_build_phase = phase
			ui_hud.show_loading(_build_phase, 1.0)
			_step_build()
		else:
			ui_hud.hide_loading()
			_match_built()
	else:
		ui_hud.show_loading(phase, host.load_progress())


## The boot's own load phase, after the sim's: _match_built's steps until RenderLook.BOOT_STEP_MS has gone this frame
## (a step that is not done goes again). When the last is done the loading screen goes and the boot compiles the built
## panes' programs (render/core/boot.gd).
func _step_build() -> void:
	var t0: int = Time.get_ticks_usec()
	while not _build_queue.is_empty() and Time.get_ticks_usec() - t0 < int(RenderLook.BOOT_STEP_MS * 1000.0):
		if (_build_queue[0] as Callable).call():
			_build_queue.pop_front()
	if not _build_queue.is_empty():
		return
	ui_hud.hide_loading()
	if boot != null and _build_boot:
		boot.compile(all_panes(), pane.get_world_3d())


## How far the match's build has got while its steps run, 0 to 1 (the steps done over those queued), or -1 with none running: for
## Netcode's lan_build_progress, so a joiner's bar keeps moving through the build.
func build_share() -> float:
	if _build_queue.is_empty():
		return -1.0
	return 1.0 - float(_build_queue.size()) / float(maxi(_build_total, 1))


## The 3D render scale: RenderLook.TOUCH_3D_SCALE on the web with a coarse pointer (a phone or a tablet; a laptop's
## touchscreen with a mouse keeps its pixels), else 1. A phone draws at 2 to 3 times the pixels of its screen's points,
## and the 3D's cost goes with the pixels (Performance: the Radeon's AI match 5.0 ms at 0.4 megapixels, 10.8 ms at a
## pixel ratio of 2.6); UI's layers are drawn at the full ratio, so the words stay sharp. The page's ?touchscale=1
## forces it on a desktop.
func _render_scale() -> float:
	if manual or not OS.has_feature("web"):
		return 1.0
	if args.has("touchscale"):
		return RenderLook.TOUCH_3D_SCALE
	return RenderLook.TOUCH_3D_SCALE if bool(JavaScriptBridge.eval("!!(window.matchMedia && matchMedia('(pointer: coarse)').matches)", true)) else 1.0


## The boot spreads the first compile over frames (render/core/boot.gd) on the game's own start on a screen. A tool, the
## capture hook, a bench, a scripted run and a headless run keep the warm-up's single frame, as before.
func _boot_staged() -> bool:
	if DisplayServer.get_name() == "headless" or get_parent() != get_tree().root:
		return false
	for a in ["flashcap", "bench", "frames", "shot", "nobootstage"]:
		if args.has(a):
			return false
	return true


## A boot frame: the sim waits, UI's notice and cards stay live, and the audio warm-up takes its quiet budget.
func _step_boot(delta: float) -> void:
	if _match_ever:
		ui_hud.advance(delta)   # once the match's first step has set the HUD's fighters up
	host.audio_cues.bank.warm_quiet = 1
	_crumb()


## Performance's freeze breadcrumbs (docs/perf/web-shell/ocx-crumbs.js): the stage the game is in, said to the page
## once when it changes: first_frame (the first frame is up), loading (the match's pieces or the panes' run), compiling
## (the boot compiles the programs), card (the notice or the How to play card), intro, playing. The boot's own stages
## come before the card, so a stall while a card is up is named for what is running. Nothing on a desktop build or
## headless; nothing here reads the sim while the match loads.
func _crumb() -> void:
	if not OS.has_feature("web"):
		return
	var st: String = "playing"
	if _crumb_at == "" and not Engine.has_meta("ocx_first_frame"):
		st = "first_frame"   # (the bootstrap entry says it, when the game starts through it: render/core/boot_entry.gd)
	elif host.loading() or not _build_queue.is_empty():
		st = "loading"
	elif boot != null:
		st = "compiling"
	elif ui_hud.is_notice_open() or ui_hud.is_howto_open():
		st = "card"
	elif host.intro_running():
		st = "intro"
	if st != _crumb_at:
		_crumb_at = st
		JavaScriptBridge.eval("window.__ocx && window.__ocx.crumbs && window.__ocx.crumbs.stage && window.__ocx.crumbs.stage('%s')" % st, true)


## One displayed frame: run the ticks this frame time allows, then draw at the interpolation point.
func frame(delta: float) -> void:
	if lan_link != null:
		lan_link.poll()   # the network link's frame, a planet loading too: the match to start, the call and the states for the cards
	if host.loading() or not _build_queue.is_empty():
		_step_load()   # the match's pieces, then (the boot) the panes'
		host.audio_cues.bank.warm_quiet = 1   # nothing is played while the match starts: the audio warm-up's quiet budget
		_crumb()
		return
	if boot != null:
		if boot.running():
			_step_boot(delta)
			return
		boot = null
	_crumb()
	host.prefetch_step()   # a planet the menu's choices name is made a slice a frame while the player decides
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var t0: int = Time.get_ticks_usec()
	_sync_split_options()
	_sync_insets(vp)
	if dev_keys:
		dials.frame(self, delta)   # the dials hold across a new match and a network match; the report's Settings line names those off their start step
		UiFeedback.extra_settings = dials.settings_parts()
	host.vfx.note_frame(delta)
	host.vfx.reduced_motion = bool(ui_hud.opts.get("reduced_motion", false))
	host.vfx.reduced_flashing = bool(ui_hud.opts.get("reduce_flashing", false))   # UI's Reduce flashing: the register's reduced mode
	if not manual:
		RenderAnim.reduced_motion = host.vfx.reduced_motion   # Animation's ragdoll honours it (a tool sets its own)
		if RenderAnim.stick_pre:
			RenderAnim.strike_pre = {0: host.hub.strike_pre(0), 1: host.hub.strike_pre(1)}   # Controls' pre-read of the strike stick for the pose (render only, never in the intent; {} with the quick read off)
	# The reduced versions (docs/design/rule-of-cool.md rule 6) follow VFX's quality: at its lowest, battle damage is a
	# flat tint, the guard arc is its line alone and there are no afterimages. The clouds stay (they cost nothing
	# measurable); with reduced motion they stand still and do not part.
	var low: bool = host.vfx.enabled and host.vfx.quality == VfxLook.Q_LOW
	var anim_level: String = RenderAnim.quality_for(low)   # the player's own level when Settings sets one (RenderAnim.quality_pref), else VFX's
	if not manual and not args.has("anim-quality") and RenderAnim.quality != anim_level:
		RenderAnim.set_quality(anim_level)   # Animation's layers follow it (a tool, or --anim-quality, sets its own)
	FighterView.damage_reduced = low
	FighterView.guard_reduced = low
	ParticleView.after_on = not low
	PaneWorld.clouds_on = not args.has("noclouds")
	PaneWorld.pan_haze_on = (RenderLook.PAN_HAZE_DEFAULT or args.has("panhaze")) and not args.has("nopanhaze")   # the buildings' haze while the camera travels fast
	PaneWorld.sky_react_on = args.has("skyreact")   # the clouds parting at tier 3 and 4: off unless asked for (QA's GB-002)
	PaneWorld.sky_calm = host.vfx.reduced_motion
	# The dynamic sky's shared drivers, once a frame before the panes. With reduced motion the drift and the mood hold
	# and only the place blend stays (Art). A tool's posed frames show their place's sky at once.
	host.sky.calm = host.vfx.reduced_motion
	host.sky.snap_still = manual
	host.sky.advance(host.S, (float(host.ticks) + host.acc / SimConst.DT) * SimConst.DT)
	PaneWorld.flash_calm = host.vfx.reduced_motion or host.vfx.reduced_flashing   # the register's reduced mode: the grooves glow and char faintly
	var lap: int = RenderFrameParts.start()
	var n: int = host.advance(delta, vp.x, vp.y)
	lap = RenderFrameParts.lap("THE MATCH'S PART", lap)
	if args.has("preview"):
		_publish_probe()
	if args.has("flash-soak") and frames % 40 == 0 and not FlashSet.ids().is_empty():
		var ids: Array = FlashSet.ids()
		fire_flash(0, ids[(frames / 40) % ids.size()])
		fire_flash(1, ids[(frames / 40 + 7) % ids.size()])
	var t1: int = Time.get_ticks_usec()
	_sync_players()
	ui_hud.refusals(host.hub.take_refusals())   # the presses the game let go of this frame (Controls' refusals), for UI's word at the edge (docs/ui/hud-spec.md section 85)
	_view_events()
	render_view(host.alpha())
	lap = RenderFrameParts.start()
	ui_hud.advance(0.0 if host.paused else delta)
	RenderFrameParts.lap("the HUD's own frame", lap)
	# Audio's warm-up takes its quiet budget while nothing is being played: the sim held, or a notice, a card, the start
	# menu or the loading screen up (an AI match plays behind the first-start card, so the pause alone does not say it).
	host.audio_cues.bank.warm_quiet = 1 if host.paused or ui_hud.is_notice_open() or ui_hud.is_howto_open() or ui_hud.is_start_menu_open() or ui_hud.is_loading() else 0
	ui_hud.sound_captions(host.pending_cues, host.S)   # the Captions setting names the frame's sounds (docs/ui/sound-captions.md); read only
	for c in host.pending_cues:
		audio.play(c, view_cam_x, cam_rig.zoom)
	host.pending_cues.clear()
	var t2: int = Time.get_ticks_usec()
	# Wall-clock time since the last frame started (with --fixed-fps, delta is fixed and says nothing about cost).
	var wall: float = (t0 - _last_usec) / 1000.0 if _last_usec > 0 else delta * 1000.0
	_last_usec = t0
	_record(wall, n, (t1 - t0) / 1000.0, (t2 - t1) / 1000.0)
	frames += 1
	if args.has("frames") and frames >= int(args["frames"]) and not _quitting:
		_quitting = true
		_finish()


## Draw the frame at interpolation a: one pane from the reference camera, or, with a compositor attached, each pane
## from the split rig's camera for it (the first always, since it applies the world's changes), then the composite.
func render_view(a: float) -> void:
	var S: SimState = host.S
	var dr: float = _drift(a)
	if far_on:
		far_land.step(RenderLook.FAR_MAP_STEP)
	for p in all_panes():
		p.drift = dr
		p.far = far_land if far_on else null
	if compositor != null:
		if "pitch_deg" in split_rig:
			split_rig.pitch_deg = cam_pitch
		split_frame = split_rig.frame(a)
		if film_cam.is_valid():
			film_cam.call(split_frame, host.S, a)
		RenderTileGround.shown = split_frame.place   # the heading to draw: the sim's, a correction's ease, or the motion setting's cut or still
		var zmax: float = 0.0
		var zfocus: float = 0.0   # the closer pane's focus depth, for the flash register's sizes
		# Camera's frame may carry the pitch and each pane's cut-away request; until it does, the debug pitch, and in a
		# split each pane opens the buildings in front of its own fighter only.
		var fp = split_frame.get("pitch")
		var pitch: float = float(fp) if fp != null else cam_pitch
		var cw = split_frame.get("cutaway")
		var fzs = split_frame.get("focus_z")   # Camera's dolly: each pane's focus depth, once the frame carries it
		var cl = split_frame.get("clear")      # Camera's clear a pane: its cut flag is handed on; the rest is not read yet
		var two: bool = panes.size() > 1 and split_frame.shows(0) and split_frame.shows(1)
		for i in range(panes.size()):
			if i == 0 or split_frame.shows(i):
				var j: Vector2 = compositor.pane_jitter(i) if compositor.has_method("pane_jitter") else (host.jitter if i == 0 else Vector2.ZERO)
				if film_cam.is_valid() and not film_shake:
					j = Vector2.ZERO   # a film shot has no shake
				panes[i].occlusion = occlusion
				panes[i].cutaway = PaneWorld.request(cw[i] if cw is Array and i < cw.size() else ({"only": i} if two else {}), cl[i] if cl is Array and i < cl.size() else null)
				panes[i].apart = smoothstep(0.0, 1.0, float(split_frame.sep)) if two else 0.0
				panes[i].own = i if two else -1
				panes[i].follows = RenderSeeThrough.followed(split_rig, host.S) if RenderSeeThrough.slide and RenderSeeThrough.own and i == 0 and not two else -1
				panes[i].focus_z = float(fzs[i]) if fzs != null and i < fzs.size() else 0.0
				panes[i].vis_plane = split_frame.visible_half_plane(i) if split_frame.has_method("visible_half_plane") else {}   # Camera's: the split's culling
				panes[i].near_lobbies = bool(split_rig.get("depth_dolly")) if split_rig != null else false   # Camera's depth follow: its rule for a near tower goes with it
				if i > 0:   # the sky goes with the camera: this pane's leaves the first pane's as the panes open and is the first pane's again when they join
					var sq: float = clampf(float(split_frame.sep), 0.0, 1.0)
					panes[i].sky_lead = panes[0]
					panes[i].sky_own = sq * sq * sq * (sq * (sq * 6.0 - 15.0) + 10.0)   # smootherstep, the panes' own blend (SplitFrame.sep)
				if "slide_at" in panes[i]:   # Camera's: how far the slide camera has this pane's camera over, for the calm of a fast view to leave out
					panes[i].slide_at = split_frame.slide_at(i) if split_frame.has_method("slide_at") else Vector3.ZERO
				panes[i].render(host, a, split_frame.cam_x[i], Vector3(0.0, split_frame.cam_y[i], split_frame.cam_z[i]), j, split_frame.pitch_of(i) if fp != null else pitch, _roll(a))
				if float(split_frame.cam_z[i]) > zmax:
					zmax = float(split_frame.cam_z[i])
					zfocus = panes[i].focus_z
		if inset != null and compositor.has_method("inset_view"):
			var iv: Dictionary = compositor.inset_view(a)
			if not iv.is_empty():
				inset.occlusion = occlusion
				inset.cutaway = iv.get("cutaway", {})
				inset.render(host, a, float(iv["cam_x"]), Vector3(0.0, float(iv["cam_y"]), float(iv["cam_z"])), iv.get("jitter", Vector2.ZERO), float(iv.get("pitch", pitch)))
		compositor.present(split_frame)
		_flash_scale(zmax, zfocus)
	else:
		split_frame = null
		var vh: float = maxf(get_viewport().get_visible_rect().size.y, 1.0)
		pane.occlusion = occlusion
		pane.cutaway = {}
		pane.apart = 0.0
		pane.own = -1
		pane.focus_z = 0.0
		pane.near_lobbies = false
		pane.render(host, a, host.camera_x(a), host.camera(a), PaneShake.capped(host.jitter, vh, _shake()), cam_pitch, _roll(a))
		_flash_scale(host.camera(a).z)
	view_cam_x = pane.view_cam_x
	host.impact.heat_changed = false
	var lap: int = RenderFrameParts.start()
	UiSimBridge.patch(ui_hud, S, host.hub)   # the hub is read for the armed stance's badge (UI's bridge writes nothing to it)
	# UiHud draws nothing itself: its layers redraw when their own content changes (UI, docs/ui/pending/hud-cache/
	# main-redraw.patch), so it is not asked to every frame. The greybox HUD redraws when what it draws changes
	# (Performance's audit, hot spot 1): every tick in a match, as its corner line shows the tick, and not while a
	# pause, a frozen tick or the demo's prompt holds it still.
	RenderFrameParts.lap("the HUD's numbers", lap)
	var hk: Array = hud.redraw_key()
	if hk != _hud_key:
		_hud_key = hk
		hud.queue_redraw()


## Each tick's events and feed lines, as SimHost drains them: the planet's flight, and UI's HUD.
func _on_drained(events: Array, lines: Array) -> void:
	if compositor != null:
		var vp: Vector2 = get_viewport().get_visible_rect().size
		split_rig.step(host.S, vp.x, vp.y, events)
	for e in events:
		if String(e.type) == "arena_turn":
			_arena_turn(e)
	planet.consume(events, host.S.T, host.S)
	if roll_on:
		camera_roll.consume(host.S, events, split_rig if compositor != null else null)   # the rig's story, once it has read the tick
	RenderAnim.consume(host.S, events)
	if SimHost.draw_others and host.S.stage != null:
		# 2v2: the other fights' bodies take their own fight's ticks and cues, through Animation's read-only view of it
		for k in range(host.S.stage.fights.size()):
			if k != host.S.stage.cur:
				RenderAnim.consume(RenderAnim.fight_view(host.S, k), host.S.stage.fights[k].out.fx)
	ui_hud.consume_all(events)
	if barks != null:
		ui_hud.consume_all(barks.step(host.S, events))
	_haptics_from_events(events)
	for k in 2:   # the dig's rumble (Controls' SimHaptics.skid_frame; timing.json switches.hapticSkid, off)
		var skid_plan: Dictionary = SimHaptics.skid_frame(k, host.S.tick, host.hub.rumble_target(k), bool(ui_hud.opts.get("haptics", true)), Time.get_ticks_msec(), int(_haptic_last_ms[k]), 1.0, host.S.fighters[k])
		if not skid_plan.is_empty():
			_play_haptic_step(skid_plan, skid_plan["steps"][0])
	for r in host.hub.take_haptics():   # Controls: the strike charge's ladder rungs (timing.json switches.hapticLadder; empty while it is off)
		_on_haptic(int(r["slot"]), String(r["kind"]), float(r["scale"]))
	UiSimBridge.feed(ui_hud, lines)


## World's turn (window 3, docs/world/calm-turn-world.md): on a calm tick the ring turned about the pair. Every pane
## makes its ground, far rows and buildings (with the crowd) again from the new world in this frame, and the sky its
## towns: a hard cut, never a dissolve, fade or wipe (ADR 0010). Camera decides the cut's moment and shot.
func _arena_turn(e) -> void:
	for p in all_panes():
		p.planet.build(host.S)
	host.impact.turn(float(e.x))
	_drift_t0 = host.S.T   # the slow drift starts again from the new ring, under the turn's cut
	if far_on:
		far_land.turn(host.S)   # the planet's far land beside the new ring, and from here if its map is whole by now
	host.sky.towns_again(host.S)


## A player joined or left (Controls' input hub, through the host; docs/controls/local-two-player.md): the match is
## no longer the demo, and with two people playing the split screen is on, each pane on its own player (Camera's rig
## reads who is human and splits a launch between them).
func _on_input_note(note: Dictionary) -> void:
	var kind: String = String(note.get("kind", ""))
	if int(note.get("slot", -1)) == 1:
		ui_hud.show_join_note(kind)   # UI's brief "joined" or "left" line
	if kind != "joined":
		return
	started = true
	if host.S.fighters[0].ai == null and host.S.fighters[1].ai == null and split_view != null and not split_view.is_attached():
		split_view.attach(self)


## UI's form-ready prompt came up for a human fighter (once, at the rising edge; docs/ui/hud-spec.md section 31): a
## 15 ms haptic on that player's own device, a pad's rumble or a phone's vibration, and nothing on a keyboard. Never
## the only cue: the chip says the same. A "haptics" option set to false switches it off (UI has no such option yet).
func _on_form_prompt(slot: int, _device: String) -> void:
	_on_haptic(slot, "form_prompt")   # the ready form's two taps: SimHaptics knows the device, the option and the gap


## A pulse UI asks for on a human's own device (`haptic_requested`: "launch_open", the lit B). What to play, and whether, is Controls' pure
## SimHaptics.plan (docs/controls/haptics.md): a pad's rumble on its own joypad id, a phone's vibration, nothing on a keyboard or an
## empty slot, nothing with the haptics option off, and not twice inside 80 ms. A plan is a few steps (a thump, then a ring 90 ms later):
## the first now, the rest on host timers. Host time only; nothing here reads or writes the sim.
var _haptic_last_ms: Array = [-100000, -100000]
var _haptic_last_kind: Array = [{}, {}]   # per slot, the host time each kind last played: a kind's own gap (a mashed button never buzzes the pad)
var _beam_window_id: Array = [0, 0]       # per receiver, bumped by every beam_window cue: a timer from an older window drops its pulse
var _haptic_firer: int = -1               # the slot that fired the beam struggle's first beam (the beam_struggle cue's actor)


func _on_haptic(slot: int, kind: String, scale: float = 1.0) -> void:
	if slot < 0 or slot > 1:
		return
	var now: int = Time.get_ticks_msec()
	var plan: Dictionary = SimHaptics.plan(kind, host.hub.rumble_target(slot), bool(ui_hud.opts.get("haptics", true)), int(_haptic_last_ms[slot]), now, scale, int(_haptic_last_kind[slot].get(kind, -1000000)))
	if plan.is_empty():
		return
	_haptic_last_ms[slot] = now
	_haptic_last_kind[slot][kind] = now
	for s in plan["steps"]:
		var at: int = int(s["at"])
		if at <= 0:
			_play_haptic_step(plan, s)
		else:
			get_tree().create_timer(float(at) / 1000.0).timeout.connect(_play_haptic_step.bind(plan, s))


## The rumble for what the sim says happened (Controls' SimHaptics.requests; docs/controls/haptics.md): the charge is full, the clinch's pulse, the
## beam struggle's pushes and the loser's end, and the brake becoming available (Simulation's `air_brake` event, text "ready"). With nothing on or
## between the fighters, these are how a player feels the moment. launcher_open and transform_ready stay UI's (`haptic_requested`, `form_prompt_shown`,
## which know the player's marks setting), so they are skipped here. Reads events only; host time only; nothing here touches the sim.
func _haptics_from_events(events: Array) -> void:
	for e in events:
		var name: String = String(e.kind) if String(e.type) == "cue" else String(e.type)
		if name == "launcher_open" or name == "transform_ready":
			continue
		if name == "beam_struggle":
			_haptic_firer = int(e.actor)
			continue
		if name == "beam_window":
			_beam_window_rumble(e)
			continue
		if name == "stick_start" or name == "stick_refused" or name == "press_refused" or ((name == "horde_charge" or name == "horde_blow") and SimHaptics.horde_answers(name, String(e.text), String(e.source))):
			host.hub.note_press_answered(int(e.actor))   # Controls: the press was answered (started, or refused with a reason), so no second "no answer" knock (timing.json switches.hapticRefused)
		for r in SimHaptics.requests(name, int(e.actor), int(e.target), String(e.text), float(e.amount), _haptic_firer, String(e.source)):   # the reason of a refusal is the cue's source
			_on_haptic(int(r["slot"]), String(r["kind"]), float(r["scale"]))
		for r in SimHaptics.event_requests(e):   # Controls: the blows, closes, launches, landings and building breaks (timing.json switches.hapticImpact; empty while it is off)
			_on_haptic(int(r["slot"]), String(r["kind"]), float(r["scale"]))


## Row 40's crescendo (timing.json switches.hapticIncomingBeam; Controls' SimHaptics.beam_window): the receiver's pad gets rising `incoming_beam` pulses through the answer
## window, on host timers; a later beam_window cue for that receiver (its "start" or "end") makes the pulses still waiting drop. View only.
func _beam_window_rumble(e) -> void:
	var w: Dictionary = SimHaptics.beam_window(int(e.actor), int(e.target), String(e.text), float(e.n))
	if w.is_empty():
		return
	var slot: int = int(w["slot"])
	_beam_window_id[slot] += 1
	if not bool(w["open"]):
		return
	var id: int = int(_beam_window_id[slot])
	for p in w["pulses"]:
		var scale: float = float(p["scale"])
		get_tree().create_timer(float(p["at"]) / 1000.0).timeout.connect(func() -> void:
			if int(_beam_window_id[slot]) == id:
				_on_haptic(slot, "incoming_beam", scale))


func _play_haptic_step(plan: Dictionary, s: Dictionary) -> void:
	if str(plan["via"]) == "handheld":
		Input.vibrate_handheld(int(s["ms"]))
	elif OS.has_feature("web") and bool(SimInputData.t(["switches", "webRumble"], false)):   # Controls: the page asks the pad itself (timing.json switches.webRumble, off)
		_web_rumble(int(plan["id"]), float(s["weak"]), float(s["strong"]), float(s["seconds"]))
	else:
		Input.start_joy_vibration(int(plan["id"]), float(s["weak"]), float(s["strong"]), float(s["seconds"]))


## The browser build has no pad rumble in Godot's own runtime (the 4.7.2 web template exports only navigator.vibrate, for phones), so Input.start_joy_vibration does nothing on a page.
## The pad's own vibrationActuator is asked through the page instead: Chromium browsers (Chrome, Edge, Opera GX) offer "dual-rumble" on Xbox-type and DualSense pads; Firefox and Safari do
## not, and nothing happens there. The pad's index in navigator.getGamepads() is Godot's joypad id. Never the only cue; the Vibration option still switches it off.
func _web_rumble(id: int, weak: float, strong: float, seconds: float) -> void:
	JavaScriptBridge.eval("(function(i,w,s,d){try{var g=navigator.getGamepads&&navigator.getGamepads()[i];var a=g&&g.vibrationActuator;if(a&&a.playEffect){a.playEffect('dual-rumble',{startDelay:0,duration:Math.round(d*1000),weakMagnitude:w,strongMagnitude:s});}}catch(e){}})(%d,%f,%f,%f)" % [id, weak, strong, seconds], true)


## The pause menu handed player two back to the AI: the hub frees their device (it can join again), and the slot
## changes hands now, with the sim still frozen, so the menu shows it.
func _on_player_two_leave() -> void:
	host.hub.leave(1)
	host.take_players()


## What UI's HUD is told about the players each frame (docs/ui/hud-spec.md section 30): whether a second person can
## join now (Controls' hub.joinable) and whether the keyboard is the only device (the prompt then says to press T);
## and each player's device and layout, for the legend, prompts and glyphs. The hub knows which device drives a slot
## and the layout it plays with (a pad's own preset; the solo keyboard or its shared halves). A touch player's layout
## stays UI's to choose (its touch mode).
func _sync_players() -> void:
	ui_hud.set_join_available(host.hub.joinable(), Input.get_connected_joypads().is_empty())
	for s in range(2):
		var human: bool = host.S.fighters[s].ai == null
		var dev: String = host.hub.device_of(s)
		if human:
			ui_hud.set_device(s, pad_family(int(host.hub.slot_pad[s])) if dev == "pad" else ("touch" if dev == "touch" else "kbd"))
		ui_hud.set_slot_layout(s, host.hub.layout_of(s) if human and dev != "touch" else "")


## What was last used on this PC, as UI's glyphs name it: "kbd", a pad's family, or "" for nothing yet.
func _pc_last_used() -> String:
	var u: Dictionary = host.hub.last_used()
	return "" if u.is_empty() else ("kbd" if str(u["kind"]) == "kb" else pad_family(int(u["dev"])))


## A pad's family for UI's glyphs (xbox, ps, switch, deck or generic), from the name the system gives it.
static func pad_family(device: int) -> String:
	var n: String = Input.get_joy_name(device).to_lower()
	if n.contains("xbox") or n.contains("xinput"):
		return "xbox"
	if n.contains("playstation") or n.contains("dualsense") or n.contains("dualshock") or n.contains("sony") or n.contains("ps4") or n.contains("ps5"):
		return "ps"
	if n.contains("switch") or n.contains("nintendo") or n.contains("joy-con"):
		return "switch"
	if n.contains("steam deck"):
		return "deck"
	return "generic"


## UI's HUD anchor: a fighter's torso on screen and its height in pixels (in a split, in its own pane: the rig's).
func _hud_anchor(slot: int) -> Dictionary:
	if slot < 0 or slot >= fighter_views.size():
		return {"pos": Vector2.ZERO, "h": 0.0, "visible": false}
	if split_frame != null:
		var a: float = host.alpha()
		if slot >= 2:   # an enemy has no pane of its own: it is read in each half that is drawn
			var halves: Array = []
			for i in 2:
				halves.append(split_frame.hud_anchor(i if split_frame.two_up() else 0, host.fighter_x(slot, a), host.fighter_pose(slot, a).y, host.fighter_z(slot, a)))
			var first: Dictionary = (halves[0] as Dictionary).duplicate()
			first["halves"] = halves
			return first
		var rec: Dictionary = split_frame.hud_anchor(slot, host.fighter_x(slot, a), host.fighter_pose(slot, a).y, host.fighter_z(slot, a))
		# In a split each half draws the other fighter too: where they are in this one, for what must keep clear of both (UI's control list).
		if slot < 2 and fighter_views.size() >= 2 and split_frame.two_up():
			var o: int = 1 - slot
			rec["other"] = split_frame.hud_anchor(slot, host.fighter_x(o, a), host.fighter_pose(o, a).y, host.fighter_z(o, a))
		return rec
	var torso: Vector3 = fighter_views[slot].global_position + Vector3(0.0, FighterView.PIVOT_Y, 0.0)
	if cam_rig.is_position_behind(torso):
		return {"pos": Vector2.ZERO, "h": 0.0, "visible": false}
	var p: Vector2 = cam_rig.unproject_position(torso)
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var vis: bool = Rect2(Vector2(-200.0, -200.0), vp + Vector2(400.0, 400.0)).has_point(p)
	# The drawn height: smaller than the plane's when a launch has carried him into the building rows (B3).
	var feet: Vector3 = fighter_views[slot].global_position
	var h: float = absf(cam_rig.unproject_position(feet + Vector3(0.0, FighterView.HEIGHT, 0.0)).y - cam_rig.unproject_position(feet).y)
	return {"pos": p, "h": h, "visible": vis}


## UI's options for the split screen, applied each frame (UI has no change signal): solo against the AI, reduced
## motion (the rig's swing, the shake), Camera's zoom and shake settings (0 to 10; UI's options camera_zoom and
## camera_shake), who the camera follows on a launch (camera_launch_follow), the panel cut-ins (camera_panels:
## full, still or off) and where UI's layout lets the strip's top band start.
func _sync_split_options() -> void:
	var o: Dictionary = ui_hud.opts
	split_rig.solo_split = bool(o.get("split_solo", true))
	split_rig.reduced_motion = bool(o.get("reduced_motion", false))
	split_rig.world_turning = String(o.get("world_turning", "auto"))
	if split_view != null:
		split_view.reduced_motion = split_rig.reduced_motion
		split_view.set_zoom_pref(float(o.get("camera_zoom", CamParams.ZOOM_PREF_DEFAULT)))
		split_view.set_shake_pref(float(o.get("camera_shake", CamParams.SHAKE_PREF_DEFAULT)))
		split_view.set_launch_follow(String(o.get("camera_launch_follow", "auto")))
		split_view.set_split_line(String(o.get("camera_split_line", "standard")))
		# The panel cut-ins: at VFX's lowest quality a live strip becomes a still one. Measured, a strip held up costs
		# about 0.45 ms on desktop and about 3 ms on the web at a 4x CPU slowdown; a still strip costs nothing.
		var panels: String = String(o.get("camera_panels", "full"))
		if panels == "full" and host.vfx.enabled and host.vfx.quality == VfxLook.Q_LOW:
			panels = "still"
		split_view.set_panel_mode(panels)
		split_view.set_panel_floor(ui_hud.panel_floor_y())   # the strip's top band starts below UI's plates


## UI's options the host owns: the pad and touch layouts go to Controls' input hub (a pad's takes effect on its next
## input). Each slot has its own pad layout: pad_preset is slot 0's, pad_preset_p2 slot 1's. They are set a slot at a
## time and never through the hub's default for both: changing between the two when a second player joins would drop
## the first player's pad layout, and what they hold with it. The two charge settings of the three strengths go to the
## hub the same way, for the player who set them.
func _on_option_changed(key: String, value) -> void:
	if key == "vfx_quality" and not args.has("vfx-quality"):
		# The Settings screen's Effects quality (UI's row; X-20): "auto" leaves VFX to step the level by frame rate; the others fix it. A tool's --vfx-quality wins.
		host.vfx.auto_quality = str(value) == "auto"
		if str(value) != "auto":
			host.vfx.quality = {"low": VfxLook.Q_LOW, "medium": VfxLook.Q_MED, "high": VfxLook.Q_HIGH}.get(str(value), VfxLook.Q_HIGH)
	elif key == "beam_detail":
		# UI's Settings row Beam detail (docs/ui/beam-detail.md): "full" (today's look) or "light" (the wide beam without the faint rings). VFX's switch takes the word; where VFX has none yet this does nothing.
		if host.vfx != null and host.vfx.has_method("set_beam_detail"):
			host.vfx.set_beam_detail(str(value))
	elif key == "pad_preset":
		host.hub.set_pad_preset(str(value), 0)
	elif key == "pad_preset_p2":
		host.hub.set_pad_preset(str(value), 1)
	elif key == "touch_preset":
		host.hub.set_touch_preset(str(value))
	elif key == "energy_style":   # "Energy: hold or toggle" (docs/controls/agency-input.md), per player
		host.hub.set_mode_style(str(value), 0)
	elif key == "energy_style_p2":
		host.hub.set_mode_style(str(value), 1)
	elif HOLD_STYLE_OPTIONS.has(key.trim_suffix("_p2")):   # hold or toggle for Guard, the manoeuvre and charging stances and Transform, per player
		host.hub.set_hold_style(str(HOLD_STYLE_OPTIONS[key.trim_suffix("_p2")]), str(value), 1 if key.ends_with("_p2") else 0)
	elif RIGHT_HAND_OPTIONS.has(key.trim_suffix("_p2")):   # the right-hand attacks' hand layout, D-pad mirror, strike style and brace style, per player
		var rh_fn: String = str(RIGHT_HAND_OPTIONS[key.trim_suffix("_p2")])
		if host.hub.has_method(rh_fn):
			host.hub.call(rh_fn, str(value), 1 if key.ends_with("_p2") else 0)
	elif key == "auto_target" or key == "auto_target_p2":   # UI's Auto-target rows (Controls' set_auto_target; both stick clicks flip the same setting)
		if host.hub.has_method("set_auto_target"):
			host.hub.set_auto_target(bool(value), 1 if key.ends_with("_p2") else 0)
	elif key == "pad_right_stick" or key == "pad_right_stick_p2":   # "Controller has a second stick": the pad that player holds (Controls' set_pad_has_right_stick; the mirror's auto reads it)
		if host.hub.has_method("note_stick_option"):   # kept with no pad in hand too: a network match's one player takes player one's word
			host.hub.note_stick_option(1 if key.ends_with("_p2") else 0, bool(value))
		var rh_dev: int = int(host.hub.slot_pad[1 if key.ends_with("_p2") else 0])
		if rh_dev >= 0 and host.hub.has_method("set_pad_has_right_stick"):
			host.hub.set_pad_has_right_stick(rh_dev, bool(value))
	elif CHARGE_OPTIONS.has(key):   # three strengths: Latched charge and Charges off, per player (docs/controls/windup-read.md)
		var fn: String = "set_latch_charge" if key.begins_with("latch_charge") else "set_charges_off"
		if host.hub.has_method(fn):   # Controls' two functions are not in the hub yet; the guard goes when they land
			host.hub.call(fn, bool(value), 1 if key.ends_with("_p2") else 0)
	elif key == "window_mode":   # the Display row's Window (A-PERF-08)
		_apply_display(false)


## The window, from the Display row's Window (A-PERF-08; UI's row, "fullscreen" or "windowed"). The project file starts a
## desktop build full screen at the screen's own size (display/window/size/mode), so a 1280 by 800 screen is filled. A saved
## "windowed" makes it a window at the start, and a change on the Settings screen does so at once. The web page owns its
## canvas. A headless run, a tool, the capture hook, a bench and a scripted run keep the window they were given, and so does
## a start whose command line names one of Godot's own window flags (WINDOW_FLAGS). Vertical sync is a fixed choice: on
## (Godot's default), off only for --bench and --novsync. There's no frame cap: the sync caps the frame rate.
func _apply_display(at_start: bool) -> void:
	if DisplayServer.get_name() == "headless" or OS.has_feature("web") or get_parent() != get_tree().root:
		return
	if manual or flashcap != null or args.has("bench") or args.has("frames") or args.has("shot"):
		return
	var windowed: bool = str(ui_hud.opts.get("window_mode", "fullscreen")) == "windowed"
	if at_start:
		if not windowed:
			return
		for a in OS.get_cmdline_args():
			if WINDOW_FLAGS.has(a):
				return
	var mode: int = DisplayServer.window_get_mode()
	var full: bool = mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	if not windowed:
		if not full:
			# Exclusive on Windows: the other kind makes the window 2 px taller than the screen there, and the top two rows are never painted.
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN if OS.has_feature("windows") else DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	if not full:
		return   # already a window, maximised or not: the player's size stays
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var area: Rect2i = DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
	var wsize := Vector2i(mini(WINDOWED_SIZE.x, int(area.size.x * 0.9)), mini(WINDOWED_SIZE.y, int(area.size.y * 0.9)))
	DisplayServer.window_set_size(wsize)
	DisplayServer.window_set_position(area.position + (area.size - wsize) / 2)


## The Remap screen changed a player's layout (UI's remap_slot_changed: the layout, its rows and whose it is). UI has
## already applied and saved the overrides through Controls' SimInputData; the hub rebuilds its layouts, so the new
## keys play at once, mid-match.
func _on_remap_changed(_preset_id: String, _overrides: Array, _slot: int) -> void:
	host.hub.reload_layouts()


## The player's shake for one view: the shake setting, quartered in reduced motion (as SplitView's).
func _shake() -> float:
	var o: Dictionary = ui_hud.opts
	var pref: float = clampf(float(o.get("camera_shake", CamParams.SHAKE_PREF_DEFAULT)), 0.0, 10.0)
	return pref / 10.0 * CamParams.SHAKE_PREF_TOP * (0.25 if bool(o.get("reduced_motion", false)) else 1.0)


## The dynamic sky's switches, for stills and comparisons: --staticsky (the sunset everywhere, as before), --sky=KEY
## or --sky=0.58 (every pane holds that key or place of the lap) and --skymood=F,R,G (frenzy, ruin and every town's
## glow held at those values, 0 to 1). On the web the page's URL may name them.
func _sky_args() -> void:
	SkyDrive.ensure()
	host.sky.still = args.has("staticsky")
	if args.has("sky"):
		var v: String = str(args.sky)
		host.sky.hold_phase = v.to_float() if v.is_valid_float() else NAN
		for k in SkyDrive.keys:
			if str(k.id) == v:
				host.sky.hold_phase = float(k.phase)
	if args.has("skymood"):
		var parts: PackedStringArray = str(args.skymood).split(",")
		if parts.size() == 3:
			host.sky.hold_mood = [clampf(parts[0].to_float(), 0.0, 1.0), clampf(parts[1].to_float(), 0.0, 1.0), clampf(parts[2].to_float(), 0.0, 1.0)]


## UI's lane colours changed (at a match's first frame, and when the colour-blind preset changes). Camera's panel
## strip takes them for its borders. With a preset on they differ from the sim's aura colours: RenderLook then gives
## the preset's colour wherever a fighter's aura colour is asked for, and each fighter's views take it in place
## (FighterView.set_lane: the body through Animation's AnimBody.set_palette). Nothing is rebuilt.
func _on_lane_colors(a: Color, b: Color) -> void:
	if split_view != null:
		split_view.set_panel_colors(a, b)
	var S: SimState = host.S
	if S.fighters.size() < 2 or not RenderLook.set_lanes([S.fighters[0].aura, S.fighters[1].aura], [a, b]):
		return
	for p in all_panes():
		for i in range(mini(p.fighter_views.size(), S.fighters.size())):
			p.fighter_views[i].set_lane(RenderLook.col(S.fighters[i].aura))


## The safe area's insets for UI's layout (UiHud.insets: left, top, right, bottom, in the viewport's pixels): what a
## phone's notch, rounded corners and home bar take from the screen's edges. Read when the view's size changes and
## about once a second (turning the phone changes them). On the web it is what CSS says (env(safe-area-inset-*),
## which is zero unless the page is laid out edge to edge with viewport-fit=cover); in a phone build, the display's
## safe area. A desktop has none.
func _sync_insets(vp: Vector2) -> void:
	if vp == _insets_vp and frames % 60 != 0:
		return
	_insets_vp = vp
	var v := Vector4.ZERO
	if OS.has_feature("web"):
		v = insets_css(str(JavaScriptBridge.eval(INSETS_JS, true)), vp.x)
	elif OS.has_feature("mobile"):
		v = insets_rect(Rect2(DisplayServer.get_display_safe_area()), Rect2(Vector2(DisplayServer.window_get_position()), Vector2(DisplayServer.window_get_size())), vp.x)
	if v != ui_hud.insets:
		ui_hud.insets = v


## The four safe-area insets as the page's CSS has them, with the page's width: "left,top,right,bottom,width" in CSS
## pixels.
const INSETS_JS: String = "(() => { const d = document.createElement('div'); d.style.cssText = 'position:fixed;left:0;top:0;width:0;height:0;visibility:hidden;padding:env(safe-area-inset-top,0px) env(safe-area-inset-right,0px) env(safe-area-inset-bottom,0px) env(safe-area-inset-left,0px)'; document.body.appendChild(d); const s = getComputedStyle(d); const r = [s.paddingLeft, s.paddingTop, s.paddingRight, s.paddingBottom].map((v) => parseFloat(v) || 0); d.remove(); r.push(window.innerWidth || 0); return r.join(','); })()"


## CSS's insets ("left,top,right,bottom,width" in CSS pixels) in the viewport's pixels, for a viewport vp_w wide.
static func insets_css(text: String, vp_w: float) -> Vector4:
	var p: PackedStringArray = text.split(",")
	if p.size() != 5 or p[4].to_float() <= 0.0:
		return Vector4.ZERO
	var k: float = vp_w / p[4].to_float()
	return Vector4(maxf(p[0].to_float(), 0.0), maxf(p[1].to_float(), 0.0), maxf(p[2].to_float(), 0.0), maxf(p[3].to_float(), 0.0)) * k


## A display's safe rectangle against the window's (both in screen pixels) as insets in the viewport's pixels.
static func insets_rect(safe: Rect2, win: Rect2, vp_w: float) -> Vector4:
	if win.size.x <= 0.0 or safe.size.x <= 0.0:
		return Vector4.ZERO
	var k: float = vp_w / win.size.x
	return Vector4(maxf(safe.position.x - win.position.x, 0.0), maxf(safe.position.y - win.position.y, 0.0), maxf(win.end.x - safe.end.x, 0.0), maxf(win.end.y - safe.end.y, 0.0)) * k


## The camera's scale for the flash register's weights (VfxHub.px_per_unit): pixels per world unit on the fighters'
## plane as they would be at 1024 by 768, which is 768 over the visible world height there. zoom is a pane's own
## pixels per world unit; in a split it is the closer pane's, where a flash covers the most.
## In a match with depth on it also gives the camera's distance to the plane that scale is for (VfxHub.cam_dist), so
## a flash off the plane is weighed by the pixels it covers there, and VFX's clear query (PaneWorld.clear_query: what
## the patch and the opened floors leave to be seen of what a building throws). With depth off both stay unset: a
## brunt launch's events carry a depth too, and their weights and their glass are as they always were.
## focus: the depth of the focus plane that scale is for (Camera's dolly; 0: the fighter plane).
func _flash_scale(zoom: float, focus: float = 0.0) -> void:
	host.flash_focus_z = focus
	var vh: float = maxf(get_viewport().get_visible_rect().size.y, 1.0)
	host.vfx.px_per_unit = 768.0 * zoom / vh
	var deep: bool = host.S.depthOn
	host.vfx.cam_dist = CameraRig.distance_for(maxf(zoom, 1.0e-6), vh) if deep else 0.0
	if host.vfx.clear_query.is_valid() != deep:
		host.vfx.clear_query = (func(p: Vector3) -> float: return PaneWorld.clear_query(p)) if deep else Callable()


## The share of a HUD flash the shared flash register allows (UiHud.flash_fn): all of it or none. UI draws the split
## divider's slam flash and asks once as a slam begins, kind `divider_slam`; it is asked from the frame, so after
## every flash of the tick's own (docs/rendering/flash-sources.md). The strength and the area are UI's to pass and are
## not used: the register counts flashes, it does not measure them.
func _hud_flash(kind: String, _strength: float, _area: float) -> float:
	return 1.0 if host.ask_flash(kind, UiLook.col(UiLook.INK)) else 0.0


## UI's split record (UiHud.split_fn): the rig's, while a compositor draws the panes; empty for one view.
func _split_record() -> Dictionary:
	return split_frame.split_record() if compositor != null and split_frame != null else {}


## UI's planet strip: the bridge's data for the camera's centre and view width.
func _hud_strip() -> Dictionary:
	return UiSimBridge.strip_data(host.S, view_cam_x, 2.0 * cam_rig.half_width(get_viewport().get_visible_rect().size.x))


## The greybox HUD instead of UI's (F2, or --legacy-hud at start). UI's HUD keeps reading events while hidden.
func set_legacy_hud(on: bool) -> void:
	legacy_hud = on
	hud.legacy = on
	ui_hud.visible = not on


## The How to play card, the feedback panel and the Settings screen hold the fight: the sim freezes while one is open (the HUD takes every
## key and click), and held and pending keys are let go so no one flies on when it closes. Closing restores the pause
## it found, so one opened from the pause menu goes back to the menu.
func _on_howto_opened(_first_run: bool) -> void:
	_hold_for_overlay()


func _on_howto_closed(_first_run: bool) -> void:
	_release_overlay()


func _hold_for_overlay() -> void:
	_overlay_resume = host.paused
	host.paused = true
	host.release_all()


func _release_overlay() -> void:
	host.paused = _overlay_resume


## The feedback report's match facts (UI's feedback_fn, docs/ui/hud-spec.md section 20): the seed, the match time from
## sim ticks, whether it has ended, and the setup: the fighters as the HUD names them (who plays, on what device) and
## what only the host knows, the view and the effects this build runs.
func _feedback_context() -> Dictionary:
	var fx: PackedStringArray = []
	for k in ["cracks", "destruction", "embers"]:
		if bool(host.vfx.get(k + "_enabled")):
			fx.append(k)
	var view: String = "split screen" if split_view != null and split_view.is_attached() and ui_hud.split_open() else "one view"   # open now: the panes are attached in every match
	var setup: String = ui_hud.report_setup() + "; %s; effects: %s" % [view, ", ".join(fx) if not fx.is_empty() else "none"]
	return {"seed": host.seed, "time": host.ticks * SimConst.DT, "ended": SimCore.ended(host.S), "setup": setup, "world": WorldDefault.describe(host.S)}   # a 2v2 with cross on ends when a team has nobody standing, not at a first KO


## UI's pause menu (docs/ui/hud-spec.md section 28; P, a pad's Start and the touch pause button toggle it through
## ui_hud.toggle_pause_menu): open, the sim is frozen and held keys are let go; closed, it runs again ("new" is followed
## by new_match_requested). How to play, Settings and Send feedback open over the menu inside the HUD; they find the
## sim paused and leave it paused (_hold_for_overlay), so the menu comes back as it was.
func _on_pause_menu_opened() -> void:
	host.paused = true
	host.release_all()


func _on_pause_menu_closed(_reason: String) -> void:
	host.paused = false


## The start menu's Start (UI, docs/ui/start-menu.md): the choices become the match. `players` 1 is one human against the computer and 2 is two humans. Each human's device is
## claimed before the first press (a controller is the first connected pad, a second one the second; the keyboard otherwise), and two on the keyboard share it (Controls' shared
## layouts). Intros off starts from the intro's end state, as --nointro does. Nothing of the match exists until this runs.
## UI's "Practice: getting out of a slide" (the list's row, shown while UiModes.skid_ready): Combat's thrower on one of its planets, player one on the device the menu gives, player two the thrower's.
func _start_skid_practice(cfg: Dictionary) -> void:
	var sd: int = _match_seed()
	var su: Dictionary = _skid_practice_setup(sd)
	if su.is_empty():
		return
	start_match(sd, {"p1": false, "p2": false}, su)
	var pads: Array = Input.get_connected_joypads()
	var pad: bool = str(cfg.get("p1", "kb")) == "pad" and not pads.is_empty()
	if not (bool(cfg.get("keep_devices", false)) and bool(host.hub.claimed[0])):
		host.hub.slot_device[0] = "pad" if pad else "kb"
		host.hub.slot_pad[0] = int(pads[0]) if pad else -1
	host.hub.slot_device[1] = "kb"
	host.hub.slot_pad[1] = -1
	host.hub.claimed[0] = true
	host.hub.claimed[1] = false
	started = true


## The thrower's setup on one of its planets (the seed picks which is tried first), {} where none can be played: no throw along the ground, or no start to begin from (World's starts off or stale).
static func _skid_practice_setup(sd: int) -> Dictionary:
	var planets: Array = DirThrower.data().get("planets", [])
	for i in range(planets.size()):
		var su: Dictionary = DirThrower.setupFor(int(planets[posmod(sd + i, planets.size())]))
		if not su.is_empty():
			return su
	return {}


func _on_menu_started(cfg: Dictionary) -> void:
	if str(cfg.get("mode", "")) == "skid_practice":
		_start_skid_practice(cfg)
		return
	var two: bool = int(cfg.get("players", 1)) == 2
	var ai := {"p1": false, "p2": not two}
	var again: bool = bool(cfg.get("same_start", false)) and not host.setup_used.is_empty()   # the match-over card's rematch on fresh ground
	var sd: int = host.seed if again else (_menu_seed if (_menu_seed >= 0 and WorldDefault.planetDefault() and not cfg.has("planet")) else _match_seed())   # the seed the planet was drawn from, when the menu has drawn one
	_menu_seed = sd
	_planet_next = {} if again else planet_part(cfg)
	if not again:
		_mark_pick(cfg)
	_ai_level = str(cfg.get("ai_level", ""))
	_take_mode(cfg)
	_size_picked = str(cfg.get("planet_size", ""))
	_slots = [str(cfg["p1_fighter"]), str(cfg["p2_fighter"])] if (cfg.has("p1_fighter") and cfg.has("p2_fighter")) else []
	_dev_next = [] if bool(cfg.get("keep_devices", false)) and bool(host.hub.claimed[0]) else _devices_of(cfg)
	if again:
		# The last start again: its seed and its whole setup (docs/design/the-rematch.md section 0: the same place made whole), with the fighters the card picked. The controls' own keys are read as they stand now.
		var last: Dictionary = host.setup_used.duplicate(true)
		for k in ["v2", "assists", "pushMode"]:
			last.erase(k)
		last.merge(host.hub.push_part(_dev_next))
		last.merge(_slots_part(), true)
		last["intro"] = host.intro_record(sd) if bool(cfg.get("intros", true)) else false
		start_match(sd, ai, last)
	elif bool(cfg.get("intros", true)):
		start_match(sd, ai)
	else:
		var su := _planet_setup()
		su.merge(_ai_part())
		su.merge(_slots_part())
		su.merge(_waves_part())
		su.merge(_pace_part())
		su.merge(_horde_part())
		su.merge(host.hub.push_part(_dev_next))
		start_match(sd, ai, su)
	_planet_next = {}
	_menu_seed = -1
	_dev_next = []
	var pads: Array = Input.get_connected_joypads()
	var next_pad := 0
	# Play again (GB-026): each player stays on the controller or keyboard they hold, rather than being dealt the pads again in plug order.
	var kept: bool = bool(cfg.get("keep_devices", false)) and bool(host.hub.claimed[0]) and (not two or bool(host.hub.claimed[1]))
	for s in range(0 if kept else (2 if two else 1)):
		var want: String = str(cfg.get("p1" if s == 0 else "p2", "kb"))
		if want == "pad" and next_pad < pads.size():
			host.hub.slot_device[s] = "pad"
			host.hub.slot_pad[s] = int(pads[next_pad])
			next_pad += 1
		else:
			host.hub.slot_device[s] = "kb"
			host.hub.slot_pad[s] = -1
		host.hub.claimed[s] = true
	started = true


## Play over a network: what Netcode's link asks of the game (net/lan_link.gd). The match the menu's choices make, as {seed, setup}:
## Start's planet and fighters, no intro (a network match plays none) and the computer's level named, so both PCs play it at one.
func lan_match(cfg: Dictionary) -> Dictionary:
	var sd: int = _menu_seed if (_menu_seed >= 0 and WorldDefault.planetDefault() and not cfg.has("planet")) else _match_seed()
	_menu_seed = sd
	_planet_next = planet_part(cfg)
	_mark_pick(cfg)
	_size_picked = str(cfg.get("planet_size", ""))
	_slots = [str(cfg["p1_fighter"]), str(cfg["p2_fighter"])] if (cfg.has("p1_fighter") and cfg.has("p2_fighter")) else []
	if cfg.has("waves"):
		_waves = int(cfg["waves"])
	_pace = str(cfg.get("pace", ""))
	if UiData.feature("start_level_mark"):
		_ai_level = str(cfg.get("ai_level", _ai_level))   # the host's setup page has the Difficulty row under this switch (UI): its pick, not the last solo Start's
	var su: Dictionary = _match_setup(sd)   # the planet and fighters through the starts' own entry, so a page that routes them routes this one too (the joining PC builds the host's setup whole)
	su["intro"] = false
	su["aiLevel"] = _ai_level
	su.erase("pushMode")   # a network match has one player to a PC: the host's is player one's; the joiner's isn't sent to the host yet (hub.push_mode_of(0, ...) on their PC), so the second fighter keeps the stick
	if host.hub.push_mode_of(0, "pad" if not pad_list.call().is_empty() else "kb") == "face":
		su["pushMode"] = ["face", "stick"]
	if str(cfg.get("start_kind", "")) != "" and su.has("arena"):
		su["startKind"] = str(cfg["start_kind"])   # what the host picked, for the joining PC's card: a word only, the match reads setup.arena (net/offer.gd checks both)
	su["horde"] = UiData.horde_on()   # no network card picks a mode yet: a build with Simulation's switch on plays the horde over the network (two seats), any other build a plain match (Netcode's horde-lan-pick)
	if su["horde"]:   # ... with the host's waves and attack speed, whatever mode the menu's last solo match was (_horde is a solo Start's)
		if _waves > 0:
			su["waves"] = clampi(_waves, 1, 12)
		if _pace != "":
			su["pace"] = _pace
	_planet_next = {}
	_menu_seed = -1
	return {"seed": sd, "setup": su}


## The pads a network start picks from. Godot gives a script no way to plug one in, so a check hands its own list here.
var pad_list: Callable = Callable(Input, "get_connected_joypads")


## A network match from a setup (the host's, or the one this PC adopts from the host): this PC's player on the hub's `slot` (a joining
## PC plays the second fighter), the other slot left to the link. Its planet may load over frames (lan_building).
func lan_start(seed: int, ai: Dictionary, setup: Dictionary, slot: int) -> void:
	start_match(seed, ai, setup)
	var pads: Array = pad_list.call()
	for s in range(2):
		var mine: bool = s == slot
		host.hub.slot_device[s] = "pad" if mine and not pads.is_empty() else "kb"
		host.hub.slot_pad[s] = int(pads[0]) if mine and not pads.is_empty() else -1
		host.hub.claimed[s] = mine
	host.hub.set_net_seat(slot, pads)   # Controls' one seat (switches.netSeat; off, this does nothing): the device last used drives this PC's fighter
	split_rig.test_human_slot = slot   # this PC's player is the human for the camera; the other fighter is a person too, on the other PC
	split_rig.net_seat = slot   # ... and the picture is that player's alone, never a split (Camera's net-seat; Orb's LAN notes, 2026-12-20)
	started = true


func lan_building() -> bool:
	return host.loading() or not _build_queue.is_empty()


## ... and how far it has got, 0 to 1, for the network cards (Netcode: the joiner says it to the host once a second): the loading screen's own figure, which only rises across
## the planet's load, the match's own start and the panes (UiLoading.overall; each job counts from 0 for itself). -1 when nothing is being built.
func lan_build_progress() -> float:
	if not host.loading() and _build_queue.is_empty():
		return -1.0
	return ui_hud.loading_share()


## Legal RL-362: a network match plays with Reduce flashing on and locked (UI holds it from Host or Join); the link starts none otherwise.
func lan_reduced() -> bool:
	return UiData.rf_locked() and bool(ui_hud.opts.get("reduce_flashing", false))


## The network match is over for this PC (left, or cancelled): the camera reads the sim again.
func lan_end() -> void:
	split_rig.test_human_slot = -2
	split_rig.net_seat = -1


## P, a pad's Start and the touch pause button: UI's pause menu. With the greybox HUD (F2) UI's HUD is hidden, its menu
## with it, so the pause is a plain one there.
func _toggle_pause() -> void:
	if legacy_hud:
		host.paused = not host.paused
	else:
		ui_hud.toggle_pause_menu()


## A click (or a tap, which Godot turns into one) on UI's pause button in touch mode: host glue until Controls' touch
## scheme hit-tests the HUD's targets (the stance ring is theirs).
func _pause_tap(pos: Vector2) -> bool:
	if ui_hud.is_overlay_open():
		return false
	if bool(ui_hud.opts["touch_ui"]) and String(ui_hud.touch_target_at(pos).get("name", "")) == "pause":
		_toggle_pause()
		return true
	return false


## The last input device sets UI's touch mode: a touch turns it on, a key or a pad turns it off (a mouse leaves it as
## it is). Read before anything consumes the event. Keys typed into the feedback panel don't count: a phone's on-screen
## keyboard sends key events, and the panel must not switch layout under the player's thumbs.
func _input(e: InputEvent) -> void:
	if ui_hud == null:
		return
	var touch: bool = _touch_last
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		touch = true
	elif (e is InputEventKey and not ui_hud.is_feedback_open()) or e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.5):
		touch = false
	if touch != _touch_last:
		_touch_last = touch
		ui_hud.set_option("touch_ui", touch)
	if not (e is InputEventKey and ui_hud.is_feedback_open()):
		host.hub.note_input(e)   # Controls: what was last used, menus and loading screens included (it moves no seat)
	if host.loading():
		return   # a planet is loading: no match to press into
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		_touch_event(e)
	elif e is InputEventJoypadButton or e is InputEventJoypadMotion:
		_pad_event(e)


## The touch controls' geometry for the current screen (sim/input/touch.gd): UI draws the buttons from the same
## call, with the same inputs, so what is drawn is what is hit. The last input is UI's top limit: Full touch's buttons
## sit under the plates' lower edge (-1 when the layout is not Full touch, which limits nothing).
func touch_layout() -> Dictionary:
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var safe: Rect2 = ui_hud.layout.safe
	var margin: float = maxf(maxf(vp.x - safe.end.x, vp.y - safe.end.y), 8.0 * ui_hud.dp)
	return SimTouch.layout(vp.x, vp.y, ui_hud.dp, ui_hud.layout.portrait, bool(ui_hud.opts.get("left_handed", false)), margin, host.hub.touch.full_mode, ui_hud.touch_top_limit())


## A finger on the screen: UI's own targets (pause, feedback) and any open overlay come first; the rest is the
## touch controls' (docs/controls/touch-bridge.md). A touch also takes the match over from the demo, like a key.
func _touch_event(e: InputEvent) -> void:
	var p: Vector2 = e.position
	if e is InputEventScreenDrag:
		host.hub.touch_move(e.index, p.x, p.y)
		return
	if not e.pressed:
		host.hub.touch_up(e.index)
		return
	if ui_hud.is_overlay_open() or host.paused:
		return
	take_over()
	# UI's own targets are asked first: pause and feedback are the HUD's. Transform shares the context slot, so its
	# touch is SimTouch's "context" (the bridge has no transform action yet; the button only shows state).
	var hud_target: String = String(ui_hud.touch_target_at(p).get("name", ""))
	if hud_target == "pause" or hud_target == "feedback":
		return
	host.touch.dp = ui_hud.dp
	host.hub.touch_down(e.index, p.x, p.y, host.touch.widget_at(p.x, p.y, touch_layout()))


## A gamepad, by position (docs/controls/input-scheme.md): buttons, the left stick and the analog triggers go to the
## input hub, which maps them through the pad preset. Start pauses, as P does. Overlays take the pad as they take keys.
var _pad_stick: Dictionary = {}   # device -> the left stick, x right and y up
var _pad_stick_right: Dictionary = {}   # device -> the right stick (the strike stick; timing.json switches.rightStick), x right and y up


func _pad_event(e: InputEvent) -> void:
	# Back alone: UI's button page, over a menu or not (Controls' hub.page_press; harmless until UI's call is here). Deferred, so the hub has the release first.
	if e is InputEventJoypadButton and host.hub.page_press(e.device, SimInputNames.PAD_BUTTONS.get(e.button_index, ""), e.pressed) and ui_hud.has_method("buttons_page_toggle"):
		ui_hud.call_deferred("buttons_page_toggle")
	if ui_hud.is_overlay_open():
		# A dropped controller is back and UI's pause card waits for its first press (ui_hud.pad_returned, job 14): that press goes to the hub, which gives the controller its slot, and then the card closes
		# (pad_claimed), so nobody plays a moment against the computer. A pad that already holds a slot is the HUD's, as for any pause.
		if e is InputEventJoypadButton and e.pressed and ui_hud.unplug_waiting() and not _pad_holds_slot(e.device):
			var wb: String = SimInputNames.PAD_BUTTONS.get(e.button_index, "")
			if wb != "":
				host.hub.pad_button(e.device, wb, true)
				host.take_players()   # a returning player two joins now, while paused (a leave left over from the drop is taken at the same time, in the right order)
				for s in range(2):
					if host.hub.claimed[s] and host.hub.slot_pad[s] == e.device:
						host.hub._claim_release(s)   # player one's pad gets its slot back with no join, so the press stays a pending edge (a tap of A is a taunt): let it go, as take_players does for a join
				ui_hud.pad_claimed()
				get_viewport().set_input_as_handled()
		return
	if e is InputEventJoypadButton:
		var btn: String = SimInputNames.PAD_BUTTONS.get(e.button_index, "")
		if btn == "":
			return
		if e.pressed:
			take_over()
			# Start pauses, except on a pad that is not playing while a second player could join: there it is the new
			# player's first button, and joins like any other (docs/controls/local-two-player.md).
			if btn == "start" and not host.hub.start_joins(e.device):
				_toggle_pause()
				get_viewport().set_input_as_handled()   # or the HUD, hearing the same press with its menu now open, closes it
				return
		host.hub.pad_button(e.device, btn, e.pressed)
	else:
		match e.axis:
			JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y:
				var st: Vector2 = _pad_stick.get(e.device, Vector2.ZERO)
				if e.axis == JOY_AXIS_LEFT_X:
					st.x = e.axis_value
				else:
					st.y = -e.axis_value
				_pad_stick[e.device] = st
				if absf(e.axis_value) > 0.5:
					take_over(false)
				host.hub.pad_stick(e.device, st.x, st.y)
			JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y:
				if SimInputData.right_stick_on():   # off: the right stick is nothing, as it was
					var rs: Vector2 = _pad_stick_right.get(e.device, Vector2.ZERO)
					if e.axis == JOY_AXIS_RIGHT_X:
						rs.x = e.axis_value
					else:
						rs.y = -e.axis_value
					_pad_stick_right[e.device] = rs
					if absf(e.axis_value) > 0.5:
						take_over(false)
					host.hub.pad_stick_right(e.device, rs.x, rs.y)
			JOY_AXIS_TRIGGER_LEFT:
				if e.axis_value > 0.5:
					take_over(false)
				host.hub.pad_trigger(e.device, "lt", e.axis_value)
			JOY_AXIS_TRIGGER_RIGHT:
				if e.axis_value > 0.5:
					take_over(false)
				host.hub.pad_trigger(e.device, "rt", e.axis_value)


## The hub's word on who is human, as the host gives it every tick (sim_host.gd): paused, no tick runs, so a slot the drop just handed to the computer is still "human" to the hub until this is called, and a returning pad
## would be given that slot without a join being queued (the next tick would free it again).
func _sync_humans() -> void:
	var human: Array = []
	for f in host.S.fighters:   # the roster, not two named bodies (the two-fighter ratchet); the hub takes the first two slots, as sim_host.gd gives them
		human.append(f.ai == null)
	host.hub.set_humans(bool(human[0]), bool(human[1]))


## Whether a person is playing on this pad (a slot holds it).
func _pad_holds_slot(device: int) -> bool:
	for s in range(2):
		if host.hub.claimed[s] and host.hub.slot_pad[s] == device:
			return true
	return false


## A pad plugged in or out: one that goes takes its held stick and buttons with it, so the fighter does not fly on. A pad a person was playing on also pauses the match with UI's notice (ui_hud.pad_dropped,
## job 14): the HUD is told BEFORE the hub lets the slot go (it needs to know whose pad it was), and a pad plugged in tells it a controller is back. The pause is the host's own (paused), never the sim's.
func _on_joy_connection(device: int, connected: bool) -> void:
	if not connected:
		_pad_stick.erase(device)
		_pad_stick_right.erase(device)
		var dropped: Array = []
		for s in range(2):
			if host.hub.claimed[s] and host.hub.slot_pad[s] == device:
				dropped.append(s)
		if not dropped.is_empty() and not legacy_hud:
			ui_hud.pad_dropped(dropped)
		host.hub.pad_disconnected(device)
		if not dropped.is_empty():
			host.take_players()   # player two's slot goes to the computer now, as the pause menu's "Hand player two back" does; paused, the next tick would be too late to take it before a returning pad joins
			_sync_humans()
	elif not legacy_hud:
		ui_hud.pad_returned()


## A key, a button, a click or a touch from a player (press), or a stick or a trigger pushed (press false). The first
## one takes player one over from the demo. While the intro runs, any press skips it (docs/architecture/intro-phase.md):
## the sim reads only the fight's own buttons, so the host asks for the skip itself. The take-over skips whatever
## made it and keeps asking until the sim's skipFrom tick lets it through; a press from someone already playing is
## ignored before that tick, as the sim ignores a button still held from the menu.
func take_over(press: bool = true) -> void:
	if not started:
		started = true
		if host.S.fighters[0].ai != null:
			host.toggle_ai(0)
		host.skip_intro(true)
	elif press:
		host.skip_intro()


## Alt plus a flash key fires that flash (Shift: on P2); Alt+F cycles the fighter's shape family.
func _flash_key(e: InputEventKey) -> void:
	var k: int = e.physical_keycode if e.physical_keycode != KEY_NONE else e.keycode
	var who: int = 1 if e.shift_pressed else 0
	var i: int = FLASH_KEYS.find(k)
	var ids: Array = FlashSet.ids()
	if i >= 0 and i < ids.size():
		fire_flash(who, ids[i])
	elif k == KEY_F:
		var fams: Array = ["P", "A", "E", "C"]
		flash_family[who] = fams[(fams.find(flash_family[who]) + 1) % fams.size()]
		if who < fighter_views.size():
			fighter_views[who].flash_view.family = String(flash_family[who])


func _unhandled_input(e: InputEvent) -> void:
	if host.loading() or not _build_queue.is_empty() or (boot != null and boot.running()):
		return   # the match starting, or the boot: no new match or take-over meanwhile
	if e is InputEventKey:
		var code: String = RenderKeys.code(e)
		get_viewport().set_input_as_handled()
		if not e.pressed:
			host.key_up(code)
			return
		var fkey: bool = code.length() <= 3 and code.begins_with("F") and code.substr(1).is_valid_int()
		if not e.echo:
			if fkey or e.alt_pressed or code == "Alt":
				if not dev_keys:
					return   # the developer keys are off in this build (dev_keys_on): an F key or Alt does nothing
				if (FLASH_DEV_KEYS.has(code) or e.alt_pressed or code == "Alt") and not _flash_keys_ok():
					return   # under Reduce flashing nothing that changes what flashes or cuts the picture runs (G20 C15)
			if dev_keys and not e.alt_pressed and dials.press(code, e.shift_pressed, e.ctrl_pressed, self):
				return   # a dial's key
			if code == "F3":
				hud.show_perf = not hud.show_perf
				return
			if code == "F2":
				set_legacy_hud(not legacy_hud)
				return
			if code == "F4":
				ui_hud.set_option("show_feed", not bool(ui_hud.opts["show_feed"]))
				return
			if code == "F6":
				if e.ctrl_pressed:
					host.vfx.embers_enabled = not host.vfx.embers_enabled
				elif e.shift_pressed:
					host.vfx.destruction_enabled = not host.vfx.destruction_enabled
				else:
					host.vfx.cracks_enabled = not host.vfx.cracks_enabled
				return
			if code == "F9":
				if e.alt_pressed:
					var steps: Array = RenderLook.PITCH_STEPS
					cam_pitch = float(steps[(steps.find(cam_pitch) + 1) % steps.size()])
				elif e.ctrl_pressed:
					occlusion = PaneWorld.OCCL_STUB if occlusion == PaneWorld.OCCL_HOLE else PaneWorld.OCCL_HOLE
				elif split_view != null:
					if split_view.is_attached():
						split_view.detach()
					else:
						split_view.attach(self)
				return
			if code == "F10":
				ui_hud.set_option("split_solo", not bool(ui_hud.opts.get("split_solo", true)))
				return
			if code == "F11":
				ui_hud.set_option("reduced_motion", not bool(ui_hud.opts.get("reduced_motion", false)))
				return
			if code == "F7" and e.shift_pressed:
				RenderAnim.press_styles = not RenderAnim.press_styles
				host.vfx.press_enabled = RenderAnim.press_styles
				return
			if code == "F7":
				flashes_on = not flashes_on
				for pw in all_panes():
					for v in pw.fighter_views:
						v.flashes_on = flashes_on
				return
			if code == "F8" and not UiData.rf_locked():   # the flashes' shapes before Legal's conditions: refused while Reduce flashing is locked on (RL-196)
				flash_legacy = not flash_legacy
				for v in fighter_views:
					v.flash_view.legacy = flash_legacy
				return
			if e.alt_pressed or code == "Alt":
				_flash_key(e)
				return
			if code == "Escape" and not OS.has_feature("web"):
				ui_hud.request_quit()   # asks "Close the game?" first (the A1 menus); with them off it closes at once, as before
				return
			if fkey:
				return
			if not e.ctrl_pressed and not e.meta_pressed:
				take_over()
			match code:
				"KeyN":
					if dev_keys:
						start_match(fresh_seed())
						return
				"KeyT":
					# A person playing P2 leaves through the input hub (it frees their device to join again); else T
					# makes P2 human, and the next unused device to press a button plays it.
					if dev_keys:
						if host.S.fighters[1].ai != null or not host.hub.leave(1):
							host.toggle_ai(1)
						return
				"KeyY":
					if dev_keys:
						host.toggle_ai(0)
						return
				"KeyP":
					_toggle_pause()
					return
			host.key_down(code)
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_LEFT and _pause_tap(e.position):
			get_viewport().set_input_as_handled()
			return
		take_over()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and host != null:
		host.release_all()


## Godot's own command-line window flags: a start that names one keeps that window (_apply_display).
const WINDOW_FLAGS: Array = ["-f", "--fullscreen", "-w", "--windowed", "-m", "--maximized", "--resolution"]
## The window the Display row's "windowed" opens, centred, within nine tenths of the screen's usable area.
const WINDOWED_SIZE := Vector2i(1280, 720)
## UI's options for Controls' two charge settings: slot 0's, and with _p2 slot 1's.
const CHARGE_OPTIONS: Array = ["latch_charge", "latch_charge_p2", "charges_off", "charges_off_p2"]
## UI's options for Controls' right-hand attacks (SimInputHub): each is slot 0's, and with _p2 slot 1's. They are listed in Settings only while timing.json switches.rightStick is on.
const RIGHT_HAND_OPTIONS := {"hand_layout": "set_hand_layout", "dpad_mirror": "set_mirror", "strike_style": "set_strike_style", "brace_style": "set_brace_style", "target_tap": "set_tap_level", "struggle_push": "set_push_mode"}
## The hold-or-toggle options and the action each is for (Controls' SimInputHub.set_hold_style; docs/controls/hold-toggles.md); each has a _p2.
const HOLD_STYLE_OPTIONS := {"guard_style": "guard", "manoeuvre_style": "dodge", "charge_style": "power", "transform_style": "transform"}
## The options a web page's URL may set (parse_args): off unless the URL names them. Those in LOCAL_ONLY_ARGS start
## without UI's notice, change how a match starts or hold a debug value, and are dropped unless the page is on a local
## host (gate_args). What a public page's link may still set are four reviewed look switches: skyreact, panhaze, nopanhaze, keyhelp (tools/site-url-words.json; a change to them runs the flash clips
## like any look change, and tools/site-routes.mjs fails on any other word that is not here). The debug and A/B words added since (the camera roll, the slow drift, the far map, the culling and
## cover switches, the touch scale, the fill, ladder and fine switches) are local-only too (Legal RL-196).
const LOCAL_ONLY_ARGS: Array = ["calmstep", "calmsplit", "nocalmsplit", "calmsnow", "calmcrater", "planet", "touch", "preview", "craterlook", "nocraterlook", "steadylens", "nosteadylens", "planetline", "noplanetline", "crackplanet", "nocrackplanet", "swingline", "noswingline", "groundrims", "nogroundrims", "groundkept", "nogroundkept", "noturnsnap", "gmarks", "nogmarks", "gmarkview", "gdepth", "nogdepth", "gdepthdbg", "gdepthb", "nogdepthb", "seethrough", "noseethrough", "cbands", "nocbands", "gcracks", "nogcracks", "streetlaid", "nostreetlaid", "placemask", "noplacemask", "shore", "kindedge", "gscars", "nogscars", "nobeamcarry", "nodevkeys", "nowetdeep", "nostreetdry", "nowateredge", "others", "tiles", "notiles", "flat", "tilerate", "tilequick", "nearmode", "tileshare", "tilegen", "nofore", "noforerelief", "nonearfloor", "study", "flashcap", "nointro", "staticsky", "sky", "skymood", "roll", "drift", "farmap", "farnow", "nocull", "nocover", "touchscale", "nofill", "noladder", "nofine"]
const URL_ARGS: Array = ["calmstep", "calmsplit", "nocalmsplit", "calmsnow", "calmcrater", "planet", "touch", "preview", "craterlook", "nocraterlook", "steadylens", "nosteadylens", "planetline", "noplanetline", "crackplanet", "nocrackplanet", "swingline", "noswingline", "groundrims", "nogroundrims", "groundkept", "nogroundkept", "noturnsnap", "gmarks", "nogmarks", "gmarkview", "gdepth", "nogdepth", "gdepthdbg", "gdepthb", "nogdepthb", "seethrough", "noseethrough", "cbands", "nocbands", "gcracks", "nogcracks", "streetlaid", "nostreetlaid", "placemask", "noplacemask", "shore", "kindedge", "gscars", "nogscars", "nobeamcarry", "nodevkeys", "nowetdeep", "nostreetdry", "nowateredge", "others", "tiles", "notiles", "flat", "tilerate", "tilequick", "nearmode", "tileshare", "tilegen", "nofore", "noforerelief", "nonearfloor", "nointro", "skyreact", "study", "flashcap", "panhaze", "nopanhaze", "staticsky", "sky", "skymood", "keyhelp", "roll", "drift", "farmap", "farnow", "nocull", "nocover", "touchscale", "nofill", "noladder", "nofine"]


## The scene a debug route asks for, or "" (the game, as always). --study opens Animation's flurry study in place of
## the game, --study=zip another by its name (res://render/anim/tools/<name>_study.tscn); on the web /play/?study=1
## or ?study=zip. A name that is not a plain word, or has no such scene, is ignored.
func _study_scene() -> String:
	if not args.has("study"):
		return ""
	var which: String = str(args["study"])
	if which == "1" or which == "" or which == "true":
		which = "flurry"
	if not which.is_valid_identifier():
		return ""
	var path: String = "res://render/anim/tools/%s_study.tscn" % which
	return path if ResourceLoader.exists(path) else ""


## Whether this build has the developer keys: a dev run (the editor, a debug export) or a build whose ui/data/features.json dev_keys is on (Orb's trial
## build, tools/trial-switches.json); never a release export of main (the testers' package, the site).
static func dev_keys_on() -> bool:
	return OS.is_debug_build() or UiData.feature("dev_keys")


## Whether a developer key that changes what flashes may run: not while Reduce flashing is on or locked.
func _flash_keys_ok() -> bool:
	return not UiData.rf_locked() and not bool(ui_hud.opts.get("reduce_flashing", true))


static func fresh_seed() -> int:
	return ((Time.get_ticks_usec() ^ int(Time.get_unix_time_from_system() * 1000.0)) & 0xFFFFFF) | 1


static func parse_args() -> Dictionary:
	var out: Dictionary = {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv: PackedStringArray = a.substr(2).split("=", true, 1)
			out[kv[0]] = kv[1] if kv.size() > 1 else "1"
	# On the web the page's own URL can set the options named in URL_ARGS (the page passes the game no arguments):
	# /play/?nointro=1 starts without the intro, /play/?skyreact=1 lets the clouds part at tier 3 and 4, /play/?study=1
	# opens Animation's study scene in place of the game (_study_scene), /play/?flashcap=1 offers Tools' capture hook
	# (FlashCapture). A value of 0, or none of these keys, changes nothing.
	if OS.has_feature("web"):
		for pair in str(JavaScriptBridge.eval("location.search", true)).trim_prefix("?").split("&", false):
			var kv: PackedStringArray = pair.split("=", true, 1)
			if URL_ARGS.has(kv[0]) and not (kv.size() > 1 and (kv[1] == "0" or kv[1] == "false")):
				out[kv[0]] = kv[1] if kv.size() > 1 and kv[1] != "" else "1"
	return gate_args(out, UiHud.bypass_allowed())


## The arguments that start the game with no flashing-effects notice (the capture hook, the study route) are honoured
## only where UI honours its own bypass words (UiHud.bypass_allowed: off the web, or on the web a local host). On a
## public page they are dropped, however they arrived, so a link can never skip the gate. The look switches stay.
static func gate_args(a: Dictionary, allowed: bool) -> Dictionary:
	if not allowed:
		for k in LOCAL_ONLY_ARGS:
			a.erase(k)
	return a


func _record(frame_ms: float, n: int, tick_ms: float, view_ms: float) -> void:
	var row: Array = [frame_ms, host.tick_usec / 1000.0 if n > 0 else 0.0, host.fx_usec / 1000.0 if n > 0 else 0.0, view_ms]
	for i in range(4):
		_ring[i].append(row[i])
		if _ring[i].size() > 240:
			_ring[i].remove_at(0)
		if args.has("bench") and frames >= 60:
			_bench[i].append(row[i])
	if args.has("bench") and frames >= 60:
		if split_frame != null and split_frame.sep > 0.99 and split_frame.e < 0.01:
			_bench_two.append(frame_ms)
		else:
			_bench_other.append(frame_ms)
		var rid: RID = get_viewport().get_viewport_rid()
		_render_cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu())
		_render_gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		_draws.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))


func perf_summary() -> Dictionary:
	return {
		"frame_ms": _mean(_ring[0]), "frame_p95": _pct(_ring[0], 0.95), "tick_ms": _mean(_ring[1]), "fx_ms": _mean(_ring[2]),
		"view_ms": _mean(_ring[3]), "particles": particles.count,
		"draws": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		"objects": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
		"renderer": RenderingServer.get_current_rendering_method(), "adapter": RenderingServer.get_video_adapter_name(),
	}


func _finish() -> void:
	var gh: String = SimHash.stateHash(host.S).gameplay
	if args.has("bench"):
		var vp: Vector2 = get_viewport().get_visible_rect().size
		var d := PackedFloat64Array()
		for x in _draws:
			d.append(float(x))
		var rows: Array = [
			["frame ms (vsync off)", _bench[0]], ["frame ms, two full panes", _bench_two], ["frame ms, other", _bench_other],
			["view update ms / frame", _bench[3]],
			["sim tick ms (per tick)", Array(_bench[1]).filter(func(v): return v > 0.0)],
			["fx+camera ms (per tick)", Array(_bench[2]).filter(func(v): return v > 0.0)],
			["render cpu ms", _render_cpu], ["render gpu ms", _render_gpu], ["draw calls", d],
		]
		var head: String = "%s | %s | %s | %dx%d | %d frames after 60 warm-up | sim ticks %d, final T %.1f s" % [RenderingServer.get_current_rendering_method(), RenderingServer.get_video_adapter_name(), OS.get_name(), int(vp.x), int(vp.y), _bench[0].size(), host.ticks, host.S.T]
		print("BENCH " + head)
		var res: Dictionary = {"head": head, "hash": gh, "ticks": host.ticks, "audio": "%d played, %d dropped" % [audio.played, audio.dropped]}
		res["split"] = "%s; two full panes in %.0f%% of frames" % ["on" if compositor != null else "off", 100.0 * _bench_two.size() / maxf(1.0, float(_bench_two.size() + _bench_other.size()))]
		print("BENCH split %s" % res["split"])
		print("BENCH audio %s" % res["audio"])
		for r in rows:
			print("BENCH %-24s %s" % [r[0], _dist(r[1])])
			res[r[0]] = _dist(r[1])
		if OS.has_feature("web"):
			# For browser drivers (research/engine-spike/tools/bench-browser.mjs polls window.__benchResult).
			JavaScriptBridge.eval("window.__benchResult = %s;" % JSON.stringify(res), true)
	if args.has("groundread"):
		await RenderGroundRead.run(self, args["groundread"])
	if args.has("shot"):
		await RenderingServer.frame_post_draw
		var img: Image = get_viewport().get_texture().get_image()
		img.save_png(args["shot"])
		print("saved " + args["shot"])
	print("gameplay hash at tick %d: %s" % [host.ticks, gh])
	if not OS.has_feature("web"):
		get_tree().quit()


static func _mean(v) -> float:
	if v.size() == 0:
		return 0.0
	var s: float = 0.0
	for x in v:
		s += x
	return s / v.size()


static func _pct(v, q: float) -> float:
	if v.size() == 0:
		return 0.0
	var s = v.duplicate()
	s.sort()
	return s[mini(s.size() - 1, int(s.size() * q))]


static func _dist(v) -> String:
	if v.size() == 0:
		return "n/a"
	return "mean %.3f  p50 %.3f  p95 %.3f  p99 %.3f  max %.3f" % [_mean(v), _pct(v, 0.5), _pct(v, 0.95), _pct(v, 0.99), _pct(v, 1.0)]


## The HUD's report and "Save this match" on a plain desktop build (A-UI-02, 2026-11-14): the match so far as a file in user://reports/ (SimHost.record_file, MatchRecorder). Nothing leaves the PC. The file's name, "" when
## there is nothing to save or the file could not be written (the HUD then says so).
func _record_report(tags: String, note: String, reason: String = "report") -> String:
	host.recorder.settings = "" if _solo_dir != "" else UiFeedback.settings_line(ui_hud.opts)   # in the player's folder the file says where the settings (and dials) were; beside the game it holds what a network save holds
	var saved: String = host.record_file(reason, tags, note, _solo_dir)   # reason "save" is the HUD's "Save this match" (a file the player chose to keep: the recorder never prunes it); "pause" and "over" are the cards'; F9 and the feedback panel stay "report"
	if saved != "":
		UiReportLogs.report_saved(MatchRecorder.DIR)   # X-28: the game's log goes beside the match file, cut to its last 200 KB and cleaned of folder paths and names
	return saved
