class_name UiHud
extends Control
## The HUD root: a full-rect Control that Rendering's main scene hosts under its CanvasLayer (replacing render/core/hud.gd).
## It reads events and state through its UiEventHub and never writes the sim, never draws from a random stream, and
## animates by wall time only, so it cannot change a match or a replay.
##
## It is a stack of cached layers (UiLayer): each keeps its drawing until a small signature changes, so at rest the HUD
## costs almost no GDScript and the crown layer, the cards and the barks draw nothing at all.
##
## How a host uses it:
##   var hud := preload("res://ui/hud/ui_hud.tscn").instantiate()
##   $HUD.add_child(hud)
##   hud.setup(["stand_in_protagonist", "rival"], ["PROTAGONIST", "RIVAL"])   # readout profile ids and the roster names (the HUD shows their display names)
##   hud.anchor_fn = func(slot): return {"pos": <fighter torso on screen>, "h": <fighter height in px>, "visible": true}
##   hud.strip_fn = func(): return {...}                  # planet strip data (see UiStrip)
##   every tick:   hud.consume_all(events); UiSimBridge.patch(hud, S)
##   every frame:  hud.advance(delta)                     # pass 0 while the game is paused
## The demo (ui/demo/hud_demo.tscn) shows all of it driven by the mock feed.

signal layout_changed
signal haptic_requested(slot: int, kind: String)   # a pulse for a human's pad (the host plays it; never the only cue): "launch_open" when a launch opens for him (launch marks on)
signal form_prompt_shown(slot: int, device: String)   # a human fighter's form became ready (the rising edge): the host gives a 15 ms haptic on that player's pad (Input.start_joy_vibration) or a phone (Input.vibrate_handheld(15)); never the only cue
signal howto_opened(first_run: bool)   # the How to play card opened: the host pauses the sim and releases held keys
signal feedback_opened(context: String)   # the feedback panel opened ("pause" or "match_end"): the host pauses the sim and releases held keys
signal feedback_closed()                  # it closed: the host restores the pause it found
signal aura_changed(look: Dictionary)   # this player's aura was picked on the network screen (UiAura; VFX draws it, Netcode sends it)
signal option_changed(key: String, value)   # set_option changed an option's value: the host applies the ones it owns (pad_preset to SimInputHub.pad_preset)
signal settings_opened                     # the Settings screen opened: the host pauses the sim and releases held keys (as for How to play)
signal settings_closed                     # it closed: the host restores the pause it found
signal menu_started(config: Dictionary)      # the start menu's Start (or Play again): {players 1 or 2, p1 and p2 "kb" or "pad", intros bool, and the checkboxes}; the host starts the match from it (docs/ui/start-menu.md)
signal menu_changed(config: Dictionary)      # a choice on the start menu changed (and when it opens): the host may start making the planet the choices name while the player decides (docs/ui/planet-load.md)
signal loading_back_requested                # Back on the planet loading screen (Esc, a pad's B, a click or tap): the host drops the load and opens the start menu
signal menu_not_now(url: String)             # "Not now" on the start menu: back to the holding page (the HUD navigates on the web itself; a host may too)
signal notice_closed(opened_settings: bool)     # the photosensitivity notice was dismissed (true: its OPEN SETTINGS button, which has then opened Settings at the Reduced motion row)
signal settings_action_requested(action: String)   # a button on the screen was pressed ("remap"): the host opens what it names
signal remap_slot_changed(layout_id: String, overrides: Array, slot: int)   # the same, with whose layout it is (0 player one, 1 player two): UI has applied and saved it; the host calls reload_layouts
signal remap_changed(layout_id: String, overrides: Array)   # the player changed a layout's controls: the host applies the rows (Controls' applier) and saves
signal pause_menu_opened                   # the pause menu opened: the host freezes the sim and lets go of held keys
signal perf_offer_shown                    # the Light setup's offer is on screen: the host marks it asked (it is asked once)
signal perf_offer_declined                 # Not now: the host keeps Standard and does not ask again
signal pause_menu_closed(reason: String)   # it closed: "resume" (the host unfreezes) or "new" (the host unfreezes and starts a match)
signal pause_entry(entry: String)          # an entry was chosen: resume, howto, settings, feedback, about, new (then new_yes or new_no)
signal new_match_requested                 # New match was confirmed
signal quit_requested                      # Quit was confirmed ("Close the game?" answered yes, from the start menu, the pause menu or the match-over card): the host closes the game; on the web there is no Quit row
signal lane_colors_changed(a: Color, b: Color)   # a fighter's lane colour (its aura, used for its plate, bark and face borders) changed: the host passes them to SplitView.set_panel_colors
signal player_two_leave_requested          # the pause menu's "Player two: hand back to the AI" was chosen: the host gives slot 1 back to the AI
signal howto_closed(first_run: bool)   # it closed (from a first run it has then been marked seen)

var hub := UiEventHub.new()
var layout := UiLayout.new()
var anchor_fn: Callable = Callable()   # (slot: int) -> {pos: Vector2, h: float, visible: bool}
var strip_fn: Callable = Callable()    # () -> Dictionary for UiStrip
var planet_map_fn: Callable = Callable()   # () -> UiPlanetMap's feed, for a demo or a test; in the game the bridge hands the live one (planet_map_live). docs/ui/planet-map.md
var split_fn: Callable = Callable()    # () -> Dictionary: Camera's split record (see UiSplit); empty or invalid = one camera
var opts: Dictionary = {
	"silhouette": false,       # the body figure beside each plate: off by default; the host turns it on in training and as the accessibility default
	"reduce_flashing": true,  # fewer and gentler flashes (VFX's register; the divider's slam flash); a row in Settings once the feature flag is on
	"latch_charge": false,     # three strengths: a tap starts a charge and the next press lets it go (per player; the host passes them to Controls' hub)
	"latch_charge_p2": false,
	"charges_off": false,      # three strengths: every press is a tap
	"charges_off_p2": false,
	"reduced_motion": false,   # no flicker, shimmer, shrinking rings or slide-ins; every cue still has a shape
	"captions": true,          # bracketed gesture tags on barks
	"edge_captions": false,    # Captions: short lines at the bottom edge name sounds and moments as they happen (accessibility, off by default)
	"thickness": 1.0,          # crown arc thickness multiplier (an accessibility option)
	"text_size": 1.0,          # the text-size multiplier (Normal 1.0, Large 1.25, Larger 1.5): UiText.size_mult, set in set_option
	"region_label": false,     # the place name under the planet strip's camera box
	"show_feed": false,        # the director feed (debug toggle)
	"show_clear_zone": false,  # draw the fighter-clear zone (debug)
	"show_crown": true,
	"crown_always": false,     # accessibility: keep the crown up instead of popping it (low vision)
	"brink_cue": true,         # the faint persistent ring on the brink; the one thing left over a fighter at rest
	"info_flashes": true,      # Art's danger-sense, found and searching head flashes; Rendering's FlashView reads this (see ui/data/options.json)
	"show_prompts": false,     # control prompts (glyphs on the parry ring, the struggle rings and the prompt row); the host turns it on in training and the first matches
	"glyph_style": "neutral",  # the neutral position-diamond set; "family" (each device family's own letters) stays off until Legal answers
	"hitstop_scale": 1.0,      # Controls' accessibility option, 0.5 to 1.0; the HUD only carries it (see ui/data/options.json)
	"hotseat_alt_layout": false,  # Controls' alternate hot-seat keyboard layout; the HUD only carries it
	"control_hints": "auto",   # the legend of the player's controls: auto (match start and first matches), always, off
	"control_scheme": "",      # "" = the scheme of the player's own layout (ui/data/hints.json); a layout id forces one (a preview or a test)
	"performance": "auto",     # the Light setup (docs/ui/light-setup.md): auto, standard or light; Rendering applies it on option_changed
	"performance_chosen": false,   # the offer's Yes set Light: the row reads Light (your choice); any pick of the row clears it
	"partner_inset": "all",    # the partner inset (rulings 2026-12-20 section 8): all, big, stakes or off; the host passes it to the strip as it does camera_panels
	"camera_panels": "full",   # Camera's panel cut-ins (rule-of-cool row 11): full, still or off; the host calls SplitView.set_panel_mode on option_changed
	"camera_split_line": "standard",   # how soon the screen splits: later, standard or sooner (Camera reads it; the Settings row shows only with the feature split_line_choice)
	"camera_zoom": 7,          # Camera's framing, 0 to 10 (render/camera reads it from these opts); the HUD only carries it
	"camera_shake": 2,         # Camera's shake, 0 to 10 (an accessibility option); the HUD only carries it
	"pad_preset": "arena",     # the pad layout in use (arena or simple-pad); the host keeps it equal to SimInputHub.pad_preset
	"match_end_feedback": true, # the SEND FEEDBACK pill after a KO; the host turns it off if its own results screen has the button
	"keep_hints": false,       # accessibility: a tutorial hint stays up after its beat is done, until the next hint
	"touch_preset": "touch-simple",  # touch-simple (attack, guard, power) or touch-full (nine buttons); the host sets SimInputHub.set_touch_preset from option_changed
	"left_handed": false,      # touch: the buttons on the left, the stick on the right (SimTouch mirrors its layout)
	"touch_ui": false,         # touch is the last input device (the host sets it; on by default on a phone): a stance ring, a pause button, 48 dp targets
	"window_mode": "fullscreen",   # the desktop game's window: "fullscreen" (the default) or "windowed"; the host applies it (render/core/main.gd _apply_display); no row on the web
	"vfx_quality": "auto",     # auto, high, medium or low; VFX reads it (docs/vfx/plan.md), the HUD only carries it
	"beam_detail": "full",     # full (today's look) or light (the wide beam without the faint rings); the host passes it to VFX (docs/ui/beam-detail.md)
	"force_redraw": false,     # bench only: redraw every layer every frame, to measure what the caching saves
}
var insets := Vector4.ZERO     # left, top, right, bottom safe-area insets from the host (phone notches)

var lan_report_fn: Callable = Callable()   # (tags: String, note: String[, reason: String]) -> String: the host saves a report now (LAN: host.lan.report, Netcode) and answers the file name, "" on failure; unset, the web page downloads one and anything else says it cannot yet (docs/ui/lan-report.md)
var report_lan: bool = false           # the host's report hook is a LAN host's (the saved folder beside the game); a desktop build leaves it off and the HUD names the folder the recorder writes (user://reports)
var report_solo_elsewhere: bool = false   # on a LAN host's build, this computer's own matches are not in that folder (it can't be written, or the game runs from the editor): outside a network match the card names the real one
var _save_status: String = ""
var _keep_due: String = ""   # a card's own match file, waiting for the card to be on the screen ("pause", "over")
var _keep_wait: int = 0
var _save_until: float = 0.0
var _unplug: Array = []                # the players (0, 1) whose controller dropped mid-match: the pause card's notice, until a controller is back or the card closes
var _unplug_two: bool = false          # two people were playing when the first controller dropped (the notice names the player; the hud's own count changes once the host hands the slot over)
var _unplug_wait: bool = false         # the last dropped controller is back and the card waits for its first button press
var _unplug_opened: bool = false      # the drop opened the pause card (a controller coming back closes it again; a card the player opened stays until they close it)
var _report_t: float = -100.0          # the HUD clock at the last report (one a second: a held chord or a second press must not save twice)
var _pad_down: Dictionary = {}         # pad device -> {back, rb}: the View + RB chord
var report_zip_fn: Callable = Callable()   # () -> Dictionary (UiReportZip.make): SAVE REPORT writes the one-press zip too. Set in _ready for a program on a screen; never headless (a tool's run) nor on the web
var _fb_saved: String = ""             # the feedback panel's second state after SAVE REPORT: what happened
var _report_hint_done: bool = false
const REPORT_GAP := 1.0
var _t := 0.0
var _lb := 0.0                 # letterbox progress, 0..1
const LETTERBOX_HOLD := 1.5
const LETTERBOX_REST := 1.0
var _lb_on := false            # the letterbox's gate (a cinematic is asked for; the bars follow it with a hold)
var _lb_t := -1.0e9
var touch_ui_min_gap := 1.0    # seconds between two touch-ui changes after the first two (a hybrid device alternating its inputs does not toggle the buttons every press)
var _touch_ui_t := -1.0e9
var _touch_pending = null
var _last_size := Vector2.ZERO
var _last_sil := false
var _last_insets := Vector4.ZERO
var _frame: int = 0
var _strip_data: Dictionary = {}
var _split: Dictionary = {}
var _swapped := false          # slot 0 is on the right (sigma < 0); applied after a 0.1 s fade
var _last_swapped := false
var _swap_fade := 1.0          # the plates' opacity while the columns swap sides
var _anchors: Array = [{}, {}]
var _anchor_prev: Array = [Vector2.ZERO, Vector2.ZERO]   # chip_clear: where each fighter was last frame on the screen, and his smoothed flight
var _anchor_vel: Array = [Vector2.ZERO, Vector2.ZERO]
var _chips: Array = []
var _chip_text: Array = ["", ""]
var _chip_text_t: Array = [-1.0, -1.0]
var _open_prev: Array = [false, false]    # launcher_open last frame, per fighter (the pad's pulse is the rising edge)
var _gauge_prev: Array = [false, false]   # gauge_full last frame (the once-only hint is the rising edge)
var _inc_keep: Array = [null, null]   # the last incoming chip of each pane and when it was last wanted (UiIncoming.held)
var _many_keep: Dictionary = {}       # the many-body markers that have just gone, held for UiMany.HOLD
var _many_marks: Array = []
var _chip_big := false           # the larger, slower chip (rival over 100 fighter heights away)
var _chip_at: Array = [Vector2.ZERO, Vector2.ZERO]   # where each chip node sits: it eases toward its target so a dodge slides, not pops
var _chip_seen: Array = [false, false]
var _dt := 1.0 / 60.0
var dp := 1.0                  # device pixels per dp (a CSS pixel on the web): set by the host with set_density, else detected
var _last_dp := 1.0
var _last_touch := false
var _last_lh := false
var _l_pause: UiLayer
var _l_howto: UiLayer
var _l_settings: UiLayer
var _l_join: UiLayer
var join_enabled := true              # the host turns the player-two join prompt off where joining is not allowed (the tutorial, training for one)
var _join_t := -1.0                   # fight-time seconds since the join prompt became due (-1: it is not due)
var _join_note: Dictionary = {}       # {kind: "joined" | "left", age: seconds}: the brief note that replaces the prompt
var _join_kbd := false                # no controller is plugged in (the host's word, Controls' joinable rule)
var join_dev_keys: bool = OS.is_debug_build() or UiData.feature("dev_keys")   # whether T works here (the host's own rule, main.dev_keys_on; it sets this)
var _join_ready := false              # the first advance has run (so a human slot at the start of a match is not a "join")
var _join_prev_t := 0.0
var _slot_presets: Dictionary = {}    # slot -> layout id, named by the host for each player's own layout (Controls' per-slot preset)
var _lane_sent: Array = [Color(0, 0, 0, 0), Color(0, 0, 0, 0)]
var _l_pmenu: UiLayer
var _pm_open := false
var _pm_confirm := false              # New match is asking "Start a new match?"
var _pm_world := ""                  # which planet this match plays on (the host's report context), read when the pause card opens
var _pm_light := false                # the pause card is asking the Light setup's question
var _pm_light_own := false            # ... and the offer opened the card itself (so the answer closes it)
var _pm_quit := false                 # the pause card is asking "Close the game?"
var _pm_focus := 0                    # index into UiPause.ids(_pm_confirm)
## Play over a network (docs/ui/lan-cards.md): the host's link object (see UiLanFlow), or null in a build with no network. With one, the mode row can be chosen.
var lan_link: Object = null:
	set(v):
		lan_link = v
		UiModes.lan_ready = v != null and (not v.has_method("lan_available") or bool(v.call("lan_available")))   # a link that offers Online alone has no network row
		UiModes.online_ready = v != null and v.has_method("online_available") and bool(v.call("online_available"))
var lan := UiLanFlow.new()
var _lan_rf_before: bool = true   # the player's own Reduce flashing while network play holds it on
var _pm_down := ""                    # the button a press started on (a release over the same one chooses it)
var _l_remap: UiLayer
var _rm_open := false
var _rm_direct := false               # opened without the Settings screen under it (closing it then closes Settings too)
var _rm_layout := ""                  # the layout being changed (a preset id)
var _rm_focus := 0
var _rm_scroll := 0.0
var _rm_mode := "list"                # "list", "capture" (waiting for a key or button) or "confirm" (a swap is offered)
var _rm_slot := 0                     # whose layout the screen edits: 0 player one, 1 player two (Controls' per-player remaps)
var pad_slot_fn: Callable = Callable()   # (device id) -> slot: the host says which player a pad drives, so the Remap screen opens on the player who pressed
var _rm_entry := ""                   # the entry being captured (an action id)
var _rm_keys: Array = []              # Fly's keys taken so far, in order up, left, down, right
var _rm_pending: Dictionary = {}      # a conflict waiting for an answer: {control, with}
var _rm_status := ""
var _rm_drag: Dictionary = {}
var _set_open := false
var _set_focus := -1                  # the focused row of UiSettings.rows()
var _set_scroll := 0.0
var _set_help_scroll := 0            # the foot's help, scrolled by whole lines when it is longer than the foot (a tiny screen); back to 0 on a new focus
var _set_help_focus := -1
var _set_foot := -1                  # the foot's line count last planned: when it changes the focused row is brought back into the body
var _rm_foot := -1
var _set_drag: Dictionary = {}        # a press in progress: {mode: "slider" | "tap" | "scroll", row, part, y0, scroll0, moved}
var _set_axis: Dictionary = {}        # pad stick axis -> -1, 0 or 1 (a push is one step, like a key press)
var _set_device := "kbd"              # the last device that drove the screen ("kbd" or "pad"): which key hint it shows
var _saved_opts: Dictionary = {}      # the options the player changed on the Settings screen (kept in UiPrefs, applied by load_saved_options)
var _l_fb: UiLayer
const ReportNote := preload("res://ui/widgets/ui_report_note.gd")   # report_notice: the report notice's plate
var _l_rnote: UiLayer
var _rn_text: String = ""          # what it says; "" when there is none
var _rn_ok: bool = false           # saved (a tick) or not (a cross)
var _rn_slot: int = 0              # whose press: in a split it stands in that pane first
var _rn_rect := Rect2()            # where it stands now; empty while no place is clear
var _rn_plan: Dictionary = {}
var rn_cues: int = 0              # how often the notice has rung (for the checks)
var _rn_rang: float = -100.0      # _ut when it last rang, and with which words
var _rn_rang_text: String = ""
var _rn_born: float = 0.0          # the menus' clock (_ut): it runs while the game is held
var _rn_ut: float = 0.0
var _rn_shown: float = 0.0         # seconds it has been on the screen
var _rn_waited: float = 0.0        # seconds it has had no clear place
var _l_hints: Array = []
var _l_you: UiLayer
# The control legend is a block of about 30,000 px that the photosensitivity check reads as a flash each time it appears or goes. It is driven by presses (a refused press, a wind-up, a
# stance change), which can come every few ticks, so it is GATED: once shown it holds for LEGEND_HOLD seconds, once gone it stays gone for LEGEND_REST, and it fades over LEGEND_FADE
# (docs/ui/hud-spec.md section 57). The Control hints setting Always and Off bypass it (they never toggle).
const LEGEND_HOLD := 3.0
const LEGEND_REST := 2.0
const LEGEND_FADE := 1.0
const LEGEND_CLEAR_HOLD := 1.0   # legend_clear: a legend that was cut for a body, or that has a better place to go, waits until that place has been clear this long, so it cannot blink
const BOX_STAY := 1.5       # no box blinks: a list, the box beside the map and the stance row, once on, stay this long unless a body is really behind them
const BOX_EASE := 0.3       # the stance row and the numbered arrows ease in and out over this long
const LEGEND_AWAY := 1.5         # legend_clear and lists_apart: a list that has gone stays gone at least this long, however soon the way is clear: under steady traffic it must not come and go by itself
var _lc_since: Array = [1.0e9, 1.0e9]  # seconds since this player's list was last taken off the screen for a body
const LEGEND_SLACK := 16.0       # legend_clear: px (scaled) kept beyond a body when a new place is taken, so a body that trembles there does not cover it again
var _lc_t: Array = [0.0, 0.0]         # legend_clear: seconds the place it would come back to, or go home to, has been clear without a break
var _lc_want: Array = [INF, INF]       # legend_clear: that place (as _lc_dx), INF when there is none
var _lc_dx: Array = [0.0, 0.0]        # legend_clear: how far this player's legend has moved toward the middle to get off a body (0: at home)
var _lc_hide: Array = [false, false]  # legend_clear: cut for a body, so it is not drawn
var _lc_col: Array = [0, 1]           # which column each player's list stands in: their own, or in a split the one on their half
var _lc_low: Array = [true, true]      # the one-row list of a thrown player: at the foot of that column, under the ground they slide on (false: a body is there, so it took the top)
var _lc_frame: Array = [-9, -9]       # legend_clear: the HUD frame it was last asked about; after a gap nothing of it was on the screen, so it takes its place at once
var _lc_yield: Array = [false, false]   # lists_apart: this player's list is kept back while it would lie on the other's
var _lc_yield_t: Array = [0.0, 0.0]     # lists_apart: seconds the two have been clear of each other
var _legend_g: Array = [{"a": 0.0, "on": false, "t": -1.0e9}, {"a": 0.0, "on": false, "t": -1.0e9}]   # the legend's own gate (asked for only on a keyboard or a pad, upright)
var _you_g: Array = [{"a": 0.0, "on": false, "t": -1.0e9}, {"a": 0.0, "on": false, "t": -1.0e9}]      # and the YOU pill's and the touch captions' (asked for on every screen)
var _cap_open_left: float = 0.0        # seconds the "He is open" caption stays after the launch closes (so it cannot blink)
var _cap_open_m: UiFighterModel = null  # the human whose launch the caption is about: it names that player's button
var _match_no: int = 1                 # which match of the session this is (the full legend shows only at the start of the first, under minimal_hud)
var _full_seen: Array = [false, false]   # whether each seat's player has had the full legend for its whole opening this session
var _hint_t0: Array = [0.0, 0.0]       # when each fighter became a human (the legend shows for 12 s from then)
var _prev_ai: Array = [true, true]
var _prev_clock := 0.0
var _l_fbpill: UiLayer
var _fb_open := false
var _fb_state := "write"
var _fb_context := "pause"
var _fb_tags: Dictionary = {}
var _fb_focus := 0                      # the panel on a controller: which of its choices is lit (_fb_targets)
var _fb_pad := false                    # the last press in the panel came from a controller: the ring shows
var _fb_axis: Dictionary = {}           # the left stick's last step per axis, for the panel
var _fb_status_ok := false
var _fb_issue: Dictionary = {}          # the prefilled GitHub link the review state offers: {url, fallback, body}
var _fb_opened := false                 # OPEN ISSUE was pressed in this review
var _fb_text: TextEdit
var _fb_prev: TextEdit
var touch_state_fn: Callable = Callable()   # the host's touch state for drawing: {attack: {down, hold}, guard: {down}, power: {down}, stick: {active, base, thumb, sprint}, transform: {down}}
var _l_touchctl: UiLayer
var feedback_fn: Callable = Callable()   # the host's report context: {commit, date, seed, setup, time, ended}; any key may be missing
var _l_tele: UiLayer
var inset_fn: Callable = Callable()   # () -> Dictionary: the strip's frame (SplitRig._panel_frame, as `f.panel`), for the partner inset's name plate and Up chip; empty when no strip is open
var partner_fn: Callable = Callable()   # () -> int: the partner's slot, or -1; left unset, a network match in a Pile-On has its other seat as the partner
var _l_inset: UiLayer
var _l_caption: UiLayer              # the Captions setting's lines at the bottom edge (accessibility, off by default)
var _cap_place: String = "mid"      # where the lines stand: mid, left or right of the foot, whichever no fighter or pointer chip is on
var _cap_place_t: float = -1.0       # when they last moved (-1: nothing up, so the next lines may stand anywhere at once)
var _l_hint: UiLayer
var _howto_open := false
var _howto_first := false
## The photosensitivity notice (docs/ui/hud-spec.md section 49): shown from setup() once per session (never in headless runs, a bench, a scripted shot or the demo unless asked),
## and from Settings on request. While it is open the fight is held through the same signals as the How to play card.
static var notice_auto := true
static var notice_seen_session := false
var _notice_open := false
var _notice_held := false
var _notice_focus := -1
var _notice_gate := false             # the session's gate (opaque, only its own buttons dismiss it), not the notice read again from Settings
var _notice_allow_settings := false   # the gate opens Settings over itself
var _turn_open := false               # the "turn your phone" card is up (a phone held upright; the match waits)
var _turn_held := false               # ... and it is the one holding the match
var _turn_t := -1.0e9
var _turn_anyway := false             # "Play upright anyway" was pressed this session
var _l_turn: UiLayer
var _menu_kind := false               # the notice slot is showing the start menu (UiMenu), not the gate's text
var _menu_focus := 0
var _menu_from := 0               # the first row shown of a start page that scrolls (a small window); 0 on a new page
var _menu_page := ""                 # the A1 start menu's page (UiMenu.PAGE_MODES, PAGE_SETUP, PAGE_QUIT); "" is the single card of before (features.json menu_modes, and only where the Rail is usable)
var _menu_version := ""              # the version line on the list of modes (from the host's report context), read when the menu opens
var _ut := 0.0                       # the menus' own clock (the Rail's slides): it runs while the game is held, unlike _t (A-UI-01: the game advances the HUD by 0 while the sim is paused)
var _set_t0 := -99.0                  # the HUD clock when Settings opened (the Rail slides in from it)
var _menu_t0 := -99.0                 # the HUD clock when the start menu opened (the Rail slides in from it)
var _menu_seen := 0                   # the focus the Rail last saw, to notice a move
var _menu_prev := -1                  # the row the lit bar is coming from
var _menu_bar_t0 := -99.0             # the HUD clock when the focus last moved
var _menu_page_t0 := -99.0            # the HUD clock when the page last changed (the testers' package takes no Start press for START_GUARD seconds after it)
const START_GUARD := 1.0               # seconds the setup page must have been up before a Start press counts (the testers' package; Legal RL-410: the press that chose the mode, a held button or a repeat must not start a match)
var _menu_cfg: Dictionary = {}
var _menu_mid := false                # the menu was opened mid-match (from the pause menu): Back returns to the match
var _pm_pick := false                  # the match-over card shows the fighter pick (features.json rematch_card)
var _card_pair: Array = []             # the next match's two fighters as the card stands: [player one's, player two's] (on two PCs: [the host's, the friend's])
var _card_note := ""                   # a line on the card: two players' fighters swapped
var _card_swap_at: float = -1.0        # a network match began by a swap: the HUD clock to say so at (-1: nothing to say)
var _menu_last_cfg: Dictionary = {}   # what Start last sent (Play again sends it again)
## Pick your ground (docs/ui/pick-your-ground.md): on only with World's switch, and only when the host says which planet the menu's choices make.
var planet_fn: Callable = Callable()   # (the menu's choices) -> the planet they make, as setup keys {planet, planetGen, touch, planetSize}: the host's planet_part
var starts := UiStarts.new()
var _starts_pick := ""               # what was picked while the game is open (a kind is not remembered across games; Surprise me and Anywhere are)
var _starts_open := false             # the sheet "Where the fight starts" is up, over the start menu
var _starts_focus := 1                # 0 the size row, then the tiles from 1
var _starts_then := Callable()        # Start was pressed before the planet had been read: what to do when it has
var _over_landed_t := 0.0              # seconds the body of an own ending has been down
var _over_t := 0.0                    # seconds since the match ended (the match-over card opens after the KO has been read)
var _over_shown := false
var _pm_ended_seen := false             # the result card now open was opened on a match the HUD had as over
var _pm_over := false                 # the pause card is the match-over card
var _pm_t0 := -99.0                   # the HUD clock when the pause card opened (the Rail slides in from it)
var _pm_seen := 0                     # the focus the Rail last saw, to notice a move
var _pm_prev := -1                    # the row the lit bar is coming from
var _pm_bar_t0 := -99.0               # the HUD clock when the focus last moved
var _notice_scroll := 0.0              # the card's text scrolled up by this many pixels, on a screen too short to show it all
var _notice_drag := false              # a finger or the mouse is dragging the text
var _l_gate_back: UiLayer
var _notice_pending: Array = []        # a How to play card asked for while the notice was up: [first_run, page], opened when it closes
var _l_notice: UiLayer
var _l_loading: UiLayer
var _load_state: Dictionary = {}       # the planet loading screen while one is up: {phase, progress, back_on} (docs/ui/planet-load.md); empty when none. progress is the whole load's
var _load_planet := false              # this load has made a planet (UiLoading.overall)
var build_share_fn: Callable = Callable()   # () -> float: how far the panes are built, 0 to 1, or -1 (the host's build_share): the bar moves on through them
## The register's answer for the split divider's slam flash (UI draws it; Camera supplies the `slam` amount): the host sets `flash_fn(kind, strength, area) -> 0..1`, the share of the
## flash it allows (VFX's flash register); UI asks once as a slam begins. Under Reduce flashing or Reduced motion the divider does not flash at all.
var flash_fn: Callable
var _slam_prev := 0.0
var _slam_scale_v := 1.0
var _tl_down: Dictionary = {}          # touch index -> {name, t}: the fingers on the touch buttons right now (local, independent of the sim)
var _touch_used: Dictionary = {}       # the touch controls the player has used once (saved)
var _touch_used_loaded := false
var _howto_page := 0
var _howto_swap := false              # pad_help: the card shows the other kind of controls (Y, or Tab), until it is closed
var _howto_shown := "kbd"            # the family the card was last laid out for: what a swap turns over
var _last_press := ""                # pad_help: "pad" or "kbd", the last thing pressed on this PC ("" until something is)
var _last_pad := ""                  # ... and the family of the last pad pressed
var _howto_hand := ""                # ... and the kind in use when the card was last asked: the other device being used ends a swap
var pc_last: Callable = Callable()   # the host's: what was last used on this PC as the input hub has it ("kbd", a pad family, or "" for nothing yet)
var pad_names: Dictionary = {}       # the check's stand-in for the system's pad names, by device id
var pad_list = null                  # ... and for the list of connected pads
var _howto_ids := PackedStringArray()   # the card's pages as last laid out: at the largest text a tall page is more than one (UiHowto._paged)
var _howto_scroll := 0                # the third-party licences page: the first visible line
var _howto_scroll_f := 0.0            # ... and the fractional part while a finger or the wheel drags
var _howto_tab := -1                 # the stances page on a narrow screen: the stance tab shown (-1 follows the stance held)
# The cached layers, back to front (see UiLayer): each redraws only when its signature changes.
var _l_letter: UiLayer
var _l_strip_base: UiLayer
var _l_crown: UiLayer
var _l_beat: UiLayer                 # the beat ring (UiBeatRing): an option, off by default
var _l_plate: Array = []
var _l_sil: Array = []
var _l_damage: UiLayer
var _l_strip_marks: UiLayer
var _div_dark: ColorRect       # the divider's two bars: transforms only, no draw commands
var _div_light: ColorRect
var _div_key: Array = []
var _l_ring_base: UiLayer
var _l_chips: Array = []       # one small node per pane: an edge pointer chip, moved by position
var _l_ring: UiLayer
var _l_globe: UiLayer
var _l_alert: UiLayer              # the beam answer alert's edge line and caption (UiAnswerAlert)
var _alert_d: Dictionary = {}
var _alert_eff: Dictionary = {}
var _alert_marks: Array = []   # the alerts drawn this frame: one, or in split screen one a half
var _alert_applying := false       # a preset is being applied: its rows must not turn it to Custom
var _pm_state: Dictionary = {}     # the planet map's trails and which way it faces (UiPlanetMap)
var _pm_feed: Dictionary = {}
var _pm_sim: Dictionary = {}       # the bridge's feed this frame, and the field its land is read from
var _pm_field = null
var _pm_view := Basis()
var _pm_rect := Rect2()
var _pm_holes: Array = [Vector4.ZERO, Vector4.ZERO]   # where the globe is cut for the players' fighters just now (centre, radii)
var banner_cover_any := false      # measuring only: true counts every body in the fight, not just the players' own
var _ban_clear := 99.0             # seconds since a body last stood in the banner's words
const BANNER_CLEAR_HOLD := 0.3     # the banner's words stay away this long after the body has left, so they do not blink
var _globe_land: UiGlobeLand
var _l_overcard: UiLayer          # the match-over card's flight map (features.json planet_map_over): its card, its two lands, then the lines over them
var _over_land: Array = []
var _l_overmap: UiLayer
var _over: Dictionary = {}        # its plan and what the two globes show, {} while it is not up
var _over_spot := -2              # which of its places it stands at (-1: none is clear, -2: not yet chosen), and when it last changed (the menus' clock)
var _over_moved := -99.0
const OVER_HOLD := 1.0            # it moves, goes or comes back at most once a second
var _l_tug: UiLayer           # the beam struggle's track, meeting point and beat (UiTug), only while one is on
var _tug_plan: Dictionary = {}
var _l_many: UiLayer          # the many-body markers (UiMany): one layer for all of them
var _l_struggle: UiLayer
var recipe_fn: Callable = Callable()   # (slot) -> Dictionary: the mix of the last presses {light, heavy, sig, energy} (SimPressRead.classify's mix_long) when the host has the press reader; read only while the Show recipe option is on
var _l_intro: UiLayer                # the skip hint, shown over the hidden HUD while the intro runs and a press can skip it
var _intro_a := 1.0                  # how much of the HUD shows: 0 through the intro, 0 to 1 over half a second from clock_start (instant under reduced motion)
var _intro_a_applied := -1.0
var _l_form: Array = []              # one layer per column: the form-ready chip (UiFormPrompt), inside a Node2D holder whose scale and alpha pulse it (Control scale redraws; Node2D's does not)
var _form_holder: Array = []
var _form_plan: Array = [{}, {}]
var _form_t: Array = [0.0, 0.0]      # seconds the chip has been up
var _form_ready_prev: Array = [false, false]
var _l_prompts: Array = []
var _l_events: UiLayer
var _l_feed: UiLayer
var _l_debug: UiLayer


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(func(): _relayout())
	UiData.ensure()
	# The one-press report zip (docs/ui/report-zip.md): a program on a screen only. A headless run is a tool's, never a player's, and writes nothing (the report logs' rule); the web has its own download.
	if not OS.has_feature("web") and DisplayServer.get_name() != "headless" and not report_zip_fn.is_valid():
		report_zip_fn = func() -> Dictionary: return UiReportZip.make(UiReportLogs.REPORTS, UiReportLogs.LOGS, str(lan_link.saved_dir()) if report_lan and lan_link != null and lan_link.has_method("saved_dir") else (OS.get_executable_path().get_base_dir().path_join("saved") if report_lan else ""))
	opts.merge(UiData.option_defaults(), true)   # the options' defaults live in ui/data/options.json
	UiLook.set_vision(str(opts["colour_vision"]))   # the preset is a per-process setting: a new HUD starts from its own option
	UiText.size_mult = float(opts["text_size"])   # so is the text size
	_l_letter = _layer(_paint_letterbox)
	_l_strip_base = _layer(_paint_strip_base)
	_div_dark = _bar()
	_div_light = _bar()
	_l_crown = _layer(_paint_crown)
	_l_beat = _layer(_paint_beat)
	for i in range(2):
		_l_chips.append(_chip_layer(i))
	_l_struggle = _layer(_paint_struggle)
	for i in range(2):
		_l_prompts.append(_layer(_paint_prompts.bind(i)))
	for i in range(2):
		_l_hints.append(_layer(_paint_hints.bind(i)))
	for i in range(2):
		var holder := Node2D.new()
		add_child(holder)
		holder.visible = false
		var fl := UiLayer.new()
		fl.painter = _paint_form.bind(i)
		holder.add_child(fl)
		fl.set_anchors_preset(Control.PRESET_TOP_LEFT)
		_form_holder.append(holder)
		_l_form.append(fl)
	_l_you = _layer(_paint_you)
	_l_intro = _layer(_paint_intro)
	_l_touchctl = _layer(_paint_touchctl)
	for i in range(2):
		_l_plate.append(_layer(_paint_plate.bind(i)))
	for i in range(2):
		_l_sil.append(_layer(_paint_sil.bind(i)))
	_l_damage = _layer(_paint_damage)
	_l_strip_marks = _layer(_paint_strip_marks)
	_l_ring_base = _layer(_paint_ring_base)
	_l_ring = _layer(_paint_ring)
	_globe_land = UiGlobeLand.new()   # the planet map's land, under its trail and marks
	add_child(_globe_land)
	_l_globe = _layer(_paint_globe)
	_l_globe.material = UiGlobeLand.cut_material()
	_l_alert = _layer(_paint_alert)
	_l_many = _layer(_paint_many)
	_l_tug = _layer(_paint_tug)
	_l_events = _layer(_paint_events)
	_l_feed = _layer(_paint_feed)
	_l_debug = _layer(_paint_debug)
	_l_pause = _layer(_paint_pause)
	_l_tele = _layer(_paint_tele)     # the finisher telegraph and the tutorial hint share the banner slot (telegraph first)
	_l_hint = _layer(_paint_hint)
	_l_caption = _layer(_paint_caption)
	_l_inset = _layer(_paint_inset)
	_l_fbpill = _layer(_paint_fbpill)
	_l_join = _layer(_paint_join)     # under the menus: the pause menu and How to play cover the join prompt, not the other way round
	_l_pmenu = _layer(_paint_pmenu)
	_l_overcard = _layer(_paint_overcard)
	for i0 in range(2):
		var land := UiGlobeLand.new()
		add_child(land)
		_over_land.append(land)
	_l_overmap = _layer(_paint_overmap)
	_l_howto = _layer(_paint_howto)
	_l_gate_back = _layer(_paint_gate_back)   # the gate's opaque backdrop, under Settings (opened from the gate) and over the match
	_l_settings = _layer(_paint_settings)
	_l_remap = _layer(_paint_remap)
	_l_fb = _layer(_paint_fb)
	_l_turn = _layer(_paint_turn)
	_l_loading = _layer(_paint_loading)   # the planet's loading screen: over every menu and the match, under the notice (a gate that is still up shows first)
	_l_notice = _layer(_paint_notice)   # last: over everything
	_l_rnote = _layer(_paint_report_note)   # but for this one small plate: it may have to say why a press under a screen saved nothing
	_fb_text = TextEdit.new()        # the free-text box and the report preview are real text controls, placed by the panel's plan
	_fb_text.visible = false
	_fb_text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_fb_text.placeholder_text = str(UiData.feedback().get("placeholder", ""))
	_fb_text.text_changed.connect(_fb_sync)
	add_child(_fb_text)
	_fb_prev = TextEdit.new()
	_fb_prev.visible = false
	_fb_prev.editable = false
	_fb_prev.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	add_child(_fb_prev)
	dp = _detect_density()
	if OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios"):
		opts["touch_ui"] = true    # a phone or tablet starts in touch mode; the host flips it with the last input device
	_relayout()


## Device pixels per dp. The host may set it (set_density); otherwise: the browser's devicePixelRatio on the web (a CSS pixel is a
## dp there), the screen's dpi over 160 on a phone, and 1 on a desktop.
func _detect_density() -> float:
	if OS.has_feature("web"):
		var v = JavaScriptBridge.eval("window.devicePixelRatio || 1", true)
		if typeof(v) == TYPE_FLOAT or typeof(v) == TYPE_INT:
			return clampf(float(v), 1.0, 4.0)
		return 1.0
	if OS.has_feature("mobile"):
		return clampf(float(DisplayServer.screen_get_dpi()) / 160.0, 1.0, 4.0)
	return 1.0


func set_density(d: float) -> void:
	dp = clampf(d, 1.0, 4.0)
	_relayout()


func _layer(painter: Callable) -> UiLayer:
	var l := UiLayer.new()
	l.painter = painter
	add_child(l)
	return l


func _bar() -> ColorRect:
	var b := ColorRect.new()
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.visible = false
	add_child(b)
	return b


## An edge pointer chip: a small layer (not full-rect) that the HUD moves with `position`. Moving it redraws nothing.
func _chip_layer(slot: int) -> UiLayer:
	var l: UiLayer = _layer(_paint_chip.bind(slot))
	l.set_anchors_preset(Control.PRESET_TOP_LEFT)
	l.size = UiSplit.pointer_size(1.0)
	l.visible = false
	return l


func _all_layers() -> Array:
	return [_l_caption, _l_inset, _l_letter, _l_strip_base, _l_crown, _l_beat, _l_struggle, _l_damage, _l_strip_marks, _l_ring_base, _l_ring, _l_globe, _l_alert, _l_many, _l_tug, _l_events, _l_feed, _l_debug] + _l_plate + _l_sil + _l_prompts + _l_hints + _l_form + [_l_you, _l_intro, _l_touchctl] + _l_chips + [_l_pause, _l_tele, _l_hint, _l_fbpill, _l_join, _l_pmenu, _l_overcard, _l_overmap, _l_howto, _l_settings, _l_remap, _l_fb, _l_turn, _l_loading, _l_notice, _l_gate_back, _l_rnote]


## Total redraws of every layer so far, for the perf counters.
func redraw_count() -> int:
	var n := 0
	for l in _all_layers():
		if l != null:
			n += l.redraws
	return n


## Fighters: readout profile ids ("protagonist", "anti_hero", "empress", "cyborg", or a stand-in's alias such as "stand_in_protagonist") and names.
func setup(ids: Array, names: Array) -> void:
	_pm_state = {}   # a new match: the planet map starts its trail again
	_pm_sim = {}
	_pm_field = null
	hub.line_for = _line_for
	_rail_pad(_pad_memory())
	hub.setup_fighters(ids, names)
	_apply_vision()
	_last_size = Vector2.ZERO
	_relayout()
	_warm_text()
	if notice_auto_allowed(DisplayServer.get_name(), notice_args_text(), bypass_allowed()):
		notice_seen_session = true
		if UiData.feature("start_menu"):
			show_start_menu(false)   # the menu carries the notice and is the way in: nothing plays until Start
		else:
			show_photo_notice(true)


## The text warm-up (UiWarm): every font size and outline the HUD draws is made once at boot, behind the notice, so no banner, bark or card draws its glyphs for the first time in a fight.
func _warm_text() -> void:
	if not UiData.feature("text_warm") or DisplayServer.get_name() == "headless":
		return
	var w := UiWarm.new()
	w.name = "TextWarm"
	add_child(w)
	w.start(layout.s, layout.vp)


func consume(e) -> void:
	hub.consume(e)


## The input hub's refusals for the frame, as SimInputHub.take_refusals() returns them ([{slot, code, tick, button}]); the host calls this once a frame. Each says its word at the edge the first three times per reason
## per match (docs/ui/hud-spec.md section 85); the pad's knock is Controls'.
func refusals(list: Array) -> void:
	for r in list:
		hub.refusal(int(r.get("slot", 0)), str(r.get("code", "")))


func consume_all(events: Array) -> void:
	hub.consume_all(events)
	_body_captions(events)


## Captions for a body meeting a building (SimMeet's `building_hit`, the only one that carries its outcome in `text`; a launch's, a blow's and a shot's carry none). Read from the events, not from a sound: with
## data/fight/meet.json off there are none. "Wall smash" is an embed only; any other outcome is "Building hit" (Legal RL-462). Says which side when the place is off the screen.
func _body_captions(events: Array) -> void:
	hub.sounds.enabled = bool(opts["edge_captions"])
	if not hub.sounds.enabled or hub.sim_paused or hub.intro_active:
		return
	for e in events:
		if not (e is Dictionary or e is Object) or str(e.get("type")) != "building_hit":
			continue
		var outcome: String = str(e.get("text"))
		if outcome == "" or outcome == "<null>":
			continue
		var rule: Dictionary = UiSoundCaptions.event_rule("body_embed" if outcome == "embed" else "body_hit")
		if rule.is_empty():
			continue
		var at = e.get("x")
		var side: int = _off_side_at(float(at)) if bool(rule.get("side", false)) and at != null else 0
		hub.sounds.offer(str(rule["id"]) + ".-1", UiSoundCaptions.words(rule, "", side), rule)


## The frame's sound cues from the host (Audio's AudioCues), for the Captions setting: the host hands them over before it clears them. `S` is only read, to say who made a sound.
func sound_captions(list: Array, S = null) -> void:
	hub.sounds.enabled = bool(opts["edge_captions"])
	if not hub.sounds.enabled or hub.sim_paused or hub.intro_active:
		return
	for c in list:
		if c.stop_group != "" or c.update or c.feed:
			continue   # a loop being moved, kept or stopped is not a new sound
		var rule: Dictionary = UiSoundCaptions.rule_for(c)
		if rule.is_empty() or (bool(rule.get("unless_open_line", false)) and _cap_open_left > 0.0):
			continue
		var slot: int = -1
		if bool(rule.get("who", false)):
			slot = _sound_slot(c, S)
			if slot < 0 or slot >= hub.models.size():
				continue
		var side: int = 0
		if bool(rule.get("side", false)) or bool(rule.get("off_only", false)):
			side = _off_side(slot) if slot >= 0 else _off_side_at(float(c.x))   # a sound with no fighter (the distant impact): where it sounds, against the camera
		if bool(rule.get("off_only", false)) and side == 0:
			continue
		var who: String = hub.models[slot].name if slot >= 0 else ""
		hub.sounds.offer("%s.%d" % [str(rule.get("id", rule.get("word", ""))), slot], UiSoundCaptions.words(rule, who, side), rule)


## Who made a sound: a voice carries its fighter; anything else is the fighter nearest to it (along the planet's shorter way).
func _sound_slot(c, S) -> int:
	if str(c.group).begins_with("voice.") or str(c.group).begins_with("inset."):
		return int(str(c.group).get_slice(".", 1))   # a voice carries its fighter; so does an inset cue, which names the partner (the cue is heard at the listener, not at them)
	var best: int = -1
	var bd: float = INF
	if S != null:
		for i in range(mini(hub.models.size(), S.fighters.size())):
			var f = S.fighters[i]
			var dist: float = absf(SimWrap.sdx(f.x, c.x)) + 0.25 * absf(f.y - c.y)
			if dist < bd:
				bd = dist
				best = i
	return best


## -1 or 1 when a place on the planet is off the left or right of the view, 0 when it is in view or when the camera is not known. The view is the strip's own (cam_x, cam_w), the same
## width Audio tests a far sound against, so a sound Audio skips because it was seen is not captioned. Asked only for the rare sound that has no fighter.
func _off_side_at(x: float) -> int:
	if not strip_fn.is_valid():
		return 0
	var d: Dictionary = strip_fn.call()
	var half: float = float(d.get("cam_w", 0.0)) * 0.5
	if half <= 0.0:
		return 0
	var dx: float = SimWrap.sdx(float(d.get("cam_x", 0.0)), x)
	if absf(dx) <= half:
		return 0
	return -1 if dx < 0.0 else 1


## -1 or 1 when that fighter is off the left or right of the screen, 0 when on it or when it cannot be told.
func _off_side(slot: int) -> int:
	if slot < 0 or not anchor_fn.is_valid():
		return 0
	var a: Dictionary = anchor_fn.call(slot)
	var p: Vector2 = a.get("pos", Vector2.ZERO)
	if p == Vector2.ZERO:
		return 0
	return -1 if p.x < 0.0 else (1 if p.x > layout.vp.x else 0)


## The fighter's screen anchor from the host. The host's answer is a camera projection, and one advance asks for it up to six times a slot (the panels' side, the pointers, the beam
## struggle, the YOU marker): within advance() the first answer is kept for the rest (nothing moves the camera in between). The painters ask the host themselves, as before.
var _anchor_memo: Array = [null, null]
var _anchor_memo_on: bool = false


func _anchor(slot: int) -> Dictionary:
	if not (UiFast.on and _anchor_memo_on and slot >= 0 and slot < 2):
		return anchor_fn.call(slot)
	var a = _anchor_memo[slot]
	if a == null:
		a = anchor_fn.call(slot)
		_anchor_memo[slot] = a
	return a


## Whether this player has started a match before, kept across sessions in the settings store (UiPrefs): the host plays the fixed planet for the first match ever and a draw after it (A-WORLD-01, decision 2).
func first_match_played() -> bool:
	return bool(UiPrefs.get_value("played_match", false))


func mark_match_played() -> void:
	if not first_match_played():
		UiPrefs.set_value("played_match", true)


## The menus' clock moves with the game's when the game runs, and by real time when it does not (the pause menu, the start menu: the host advances the HUD by 0), so a menu always slides in.
func _process(delta: float) -> void:
	_keep_step()
	_loading_step(delta)
	_starts_tick()
	if _dt <= 0.0:
		_ut += delta


## The menus' clock by hand (a test that plays the game's paused frames: set_process(false), advance(0.0), advance_ui(dt)).
func advance_ui(dt: float) -> void:
	_ut += dt


func advance(dt: float) -> void:
	if dt > 0.0:
		_ut += dt
	_anchor_memo = [null, null]
	_anchor_memo_on = true
	_advance(dt)
	_anchor_memo_on = false
	_anchor_memo = [null, null]


func _advance(dt: float) -> void:
	if is_start_menu_open():
		UiData.set_name_mode(str(_menu_cfg.get("mode", "")))   # the menu's own mode, for its This match card; a match sets its own at its start (UiSimBridge.fighters), so no frame reads the last match's
	elif not hub.horde.is_empty():
		UiData.set_name_mode("horde")
	_sync_lane_colors()
	hub.keep_hints = bool(opts["keep_hints"])
	for pm in hub.models:
		pm.beat_steady = bool(opts["reduce_flashing"])   # Reduce flashing: the beat ring holds steady for the whole struggle (RL-248)
		if hub.t_now <= 0.0:   # the sim reads each person's push mode from the setup at the start of a match, so the teaching does too: it follows the option until the match clock starts, then holds (an Options change mid-match is next match's)
			pm.push_mode = str(opts["struggle_push_p2" if SimInputData.pref_slot(pm.slot) == 1 else "struggle_push"]) if UiData.feature("right_hand") else "face"   # struggle_teach: each person's own push mode (with the right-hand attacks off there is no stick push: the face buttons)
	_t += dt
	_dt = dt
	_report_step(dt)
	for idx in _tl_down:
		_tl_down[idx]["t"] = float(_tl_down[idx]["t"]) + dt
	_frame += 1
	hub.captions_on = bool(opts["captions"])
	hub.sounds.enabled = bool(opts["edge_captions"])
	if not hub.sounds.enabled:
		hub.sounds.clear()
	hub.reduced_motion = bool(opts["reduced_motion"])
	_split = split_fn.call() if split_fn.is_valid() else {}
	_lan_step()
	_step_swap(dt)
	hub.banner_covered = _banner_covered()
	hub.advance(dt)
	if hub.match_over and (not _menu_last_cfg.is_empty() or (UiData.feature("versus_flow") and _humans() >= 1)):   # a session that came through the menu, or (versus_flow) any match a human played: the computer-only demo stays quiet
		_over_t += dt
		_over_landed_t = 0.0 if hub.own_flying else _over_landed_t + dt
		if _over_due() and not _over_shown and not (_notice_open or _pm_open or _howto_open or _set_open or _fb_open or _turn_open):
			_over_shown = true
			show_pause_menu(true)
	elif not hub.match_over:
		_over_t = 0.0
		_over_landed_t = 0.0
		_over_shown = false
		# A result card for an end the state has taken back (a network rollback, UiEventHub.set_result) closes by itself and the fight runs on: the card held both PCs, and it has no way back of its own.
		# Anything opened from the card is finished first, so the game is not let go from under it.
		if _pm_open and _pm_over and _pm_ended_seen and not (_set_open or _fb_open or _howto_open or _rm_open):
			_pm_close("resume")
	if _card_swap_at >= 0.0 and _ut >= _card_swap_at and not (is_loading() or _pm_open or hub.match_over):
		_card_swap_at = -1.0
		var me: UiFighterModel = hub.model(_lan_slot())
		if me != null:
			hub.say(me, UiData.t("prompt.card_swapped"), 5.0)
	var want_lb: bool = hub.mode == UiEventHub.Mode.CINEMATIC
	# The letterbox bars and the HUD they take away are blocks of tens of thousands of px: once in, they hold LETTERBOX_HOLD seconds; once out, LETTERBOX_REST before the next.
	if want_lb != _lb_on:
		if _t - _lb_t >= (LETTERBOX_HOLD if _lb_on else LETTERBOX_REST):
			_lb_on = want_lb
			_lb_t = _t
	var target: float = 1.0 if _lb_on else 0.0
	_lb = move_toward(_lb, target, dt * (100.0 if bool(opts["reduced_motion"]) else 4.0))
	# A touch-or-not change from the host (the last input device) applies at most once a second: the touch buttons are a block too.
	if _touch_pending != null and _touch_pending != opts["touch_ui"] and _t - _touch_ui_t >= touch_ui_min_gap:
		var tp = _touch_pending
		_touch_pending = null
		set_option("touch_ui", tp)
	_update_layers()
	_report_note_step()


## Which fighter is on the left of the screen. By default the panels are FIXED (Orb, 2026-10-06): slot 0's plate, wound cards and bark lane stay in the left column and slot 1's in the right,
## wherever the fighters are. With the Fighter panels setting on Follow they move over to the side their fighter is on (Camera's sigma in a split screen, else the fighters' screen positions
## from the host's anchors), but only after the fighters have held their sides for FOLLOW_DWELL seconds, never while an exchange, a hazard moment, a cinematic or a pause is on, and not at
## all with two humans (each keeps their own corner). A swap fades the plates out and in over 0.2 s (instant under reduced motion).
## Whether the match-over card is due. Every ending keeps MATCH_OVER_DELAY, save a person's own ending, whose long flight Camera follows (docs/design/finisher-choice.md, "How the K.O. plays"): the card opens `own_land_s` after
## the body is down (the camera holds on the spot, then goes to the winner), or `own_cap_s` after the K.O. at the latest (ui/data/hints.json over_card). Seconds on screen, timed from the match's state so both PCs agree; the
## winner's skipping press is for later, and never on two PCs. A no-contest opens at once.
func _over_due() -> bool:
	if hub.no_contest:
		return true
	if hub.own_ko:
		var c: Dictionary = UiHints.data().get("over_card", {})
		return _over_t >= float(c.get("own_cap_s", 11.0)) or (not hub.own_flying and _over_landed_t >= float(c.get("own_land_s", 2.0)))
	return _over_t >= MATCH_OVER_DELAY


const MATCH_OVER_DELAY := 3.0          # seconds after the KO before the match-over card opens (the KO is read first)
const FOLLOW_DWELL := 1.5
const FOLLOW_DEADBAND := 0.06          # of the screen's width: fighters closer than this in x do not count as having crossed
var _side_goal := false                # the side the columns are heading to (true: slot 0 on the right)
var _side_hold := 0.0                  # seconds the fighters have held the other side, while nothing is going on


func _want_swapped() -> bool:
	return _side_goal and str(opts["hud_sides"]) == "follow"


## 1 when slot 0 is on the right of the screen, 0 when on the left, -1 when it cannot be told.
func _fighters_side() -> int:
	if not _split.is_empty():
		var sg = _split.get("sigma")
		if sg == null and _split.get("ring") is Dictionary:
			sg = (_split["ring"] as Dictionary).get("sigma")
		return -1 if sg == null else (1 if float(sg) < 0.0 else 0)
	if anchor_fn.is_valid() and hub.models.size() >= 2:
		var a0: Dictionary = _anchor(0)
		var a1: Dictionary = _anchor(1)
		if a0.is_empty() or a1.is_empty() or not bool(a0.get("visible", true)) or not bool(a1.get("visible", true)):
			return -1
		var dx: float = (a0["pos"] as Vector2).x - (a1["pos"] as Vector2).x
		if absf(dx) < FOLLOW_DEADBAND * layout.vp.x:
			return -1
		return 1 if dx > 0.0 else 0
	return -1


## An exchange, a hazard moment, a cinematic or a pause: the panels stay where they are.
func _sides_busy() -> bool:
	if hub.mode != UiEventHub.Mode.NORMAL or hub.sim_paused or hub.intro_active:
		return true
	for m in hub.models:
		if not m.form_free:
			return true   # the sim's own "in an exchange or out" condition
	return false


## split_fit: a 70/30 split is on (Camera's record carries `share`, 0.7 against the computer).
func _share_on() -> bool:
	return UiData.feature("split_fit") and float(_split.get("share", 0.0)) > 0.0


const PLATES_SETTLE := 0.3           # plates_own_half: the split must have said the same this long
const PLATES_APART := 1.0            # ... and the last change be at least this old
var _plates_rode := false            # the columns are placed by the split (so they go back to the seats when that ends)
var _plates_held := 0.0
var _plates_since := PLATES_APART
var _plates_t := 0.0                 # the match clock last seen: it goes back when a new match starts


## plates_own_half (needs legend_own_half): for two people against each other, each player's column (the plate with its cards and speech lines) stands on their half of a split.
func _plates_ride() -> bool:
	return UiData.feature("plates_own_half") and UiData.feature("legend_own_half") and hub.models.size() == 2 and hub.horde.is_empty() and _humans() >= 2 and not layout.touch_ui and not layout.portrait


## 1 when the columns should stand swapped, 0 when by seat, -1 when the picture does not say: one picture, a split on its way, or halves so nearly one above the other that no trade puts both plates right.
func _plates_goal() -> int:
	if float(_split.get("sep", 0.0)) < 0.99 or not _split.get("n") is Vector2 or not _split.get("c") is Vector2:
		return -1
	var n: Vector2 = _split["n"]
	var c: Vector2 = _split["c"]
	var at_left: float = ((layout.plate[1 if _swapped else 0] as Rect2).get_center() - c).dot(n)   # below zero: player one's half
	var at_right: float = ((layout.plate[0 if _swapped else 1] as Rect2).get_center() - c).dot(n)
	if at_left < 0.0 and at_right > 0.0:
		return 0
	return 1 if at_left > 0.0 and at_right < 0.0 else -1


## One cut: the columns change owners and nothing moves but what belongs to a player. The lists and marks already stand on their halves, so their column's number changes with it.
func _plates_set(swapped: bool) -> void:
	if swapped == _swapped:
		return
	_swapped = swapped
	_swap_fade = 1.0
	for s in 2:
		_lc_col[s] = 1 - int(_lc_col[s])
		_row_col[s] = 1 - int(_row_col[s])
	_relayout()


func _step_plates(dt: float) -> void:
	_plates_rode = true
	if dt <= 0.0:
		return
	_plates_since += dt
	var goal: int = _plates_goal()
	if goal < 0 or (goal == 1) == _swapped:
		_plates_held = 0.0   # in one picture they stay where the last split left them
		return
	_plates_held += dt
	if _plates_held < PLATES_SETTLE - 0.0001 or _plates_since < PLATES_APART - 0.0001 or hub.sim_paused or hub.intro_active or (hub.models[0] as UiFighterModel).frozen:
		return
	_plates_set(goal == 1)
	_plates_held = 0.0
	_plates_since = 0.0


func _step_swap(dt: float) -> void:
	var ride: bool = _plates_ride()
	if _plates_rode and (not ride or hub.t_now < _plates_t):   # switched off, or a new match: by seat again, in one cut
		_plates_set(false)
		_plates_rode = false
		_plates_held = 0.0
		_plates_since = PLATES_APART
	_plates_t = hub.t_now
	if ride:
		_step_plates(dt)
		return
	if (str(opts["hud_sides"]) == "follow" or _share_on()) and _humans() < 2:   # split_fit: the plates ride their pane
		var side: int = _fighters_side()
		if side < 0 or (side == 1) == _side_goal:
			_side_hold = 0.0
		elif _sides_busy():
			_side_hold = 0.0
		else:
			_side_hold += dt
			if _side_hold >= FOLLOW_DWELL:
				_side_goal = side == 1
				_side_hold = 0.0
	else:
		_side_goal = false
		_side_hold = 0.0
	var rate: float = 1000.0 if (bool(opts["reduced_motion"]) or _share_on()) else 10.0   # split_fit: the plates change sides in one cut
	if _want_swapped() != _swapped:
		_swap_fade = maxf(0.0, _swap_fade - dt * rate)
		if _swap_fade <= 0.0:
			_swapped = not _swapped
			_relayout()
	else:
		_swap_fade = minf(1.0, _swap_fade + dt * rate)


## The Settings screen's sound rows -> the bus groups of AudioVoices.set_user_volume.
const VOLUME_GROUPS := {"volume_master": "master", "volume_effects": "effects", "volume_voice": "voice", "volume_music": "music"}


func set_option(key: String, value) -> void:
	value = UiData.clamp_option(key, value)
	if key == "touch_ui":
		if _t > 2.0 and touch_ui_min_gap > 0.0 and opts.has(key):
			_touch_pending = value   # asked for; it applies in advance(), at most once per touch_ui_min_gap
			if value == opts[key] or _t - _touch_ui_t < touch_ui_min_gap:
				return
		_touch_pending = null
		if not opts.has(key) or opts[key] != value:
			_touch_ui_t = _t
	var changed: bool = not opts.has(key) or opts[key] != value
	opts[key] = value
	if changed:
		_boxes_reset()   # the player's own change takes effect at once: no box waits out its time for it
	if key == "performance_chosen":
		UiSettings.perf_chosen = bool(value)
	elif key == "performance" and bool(opts.get("performance_chosen", false)) and changed:
		set_option("performance_chosen", false)   # the row was picked by hand: it is the player's own again
	if changed:
		option_changed.emit(key, value)
		if key.begins_with("alert_") and not _alert_applying:
			_alert_changed(key, value)
	if key == "force_redraw":
		for l in _all_layers():
			if l != null:
				l.force = bool(value)
	if key == "colour_vision":
		_apply_vision()
	if key == "text_size":
		UiText.size_mult = float(value)   # every size goes through UiText.px: the layouts are planned again below, and every layer redraws
		_last_size = Vector2.ZERO
	if VOLUME_GROUPS.has(key):
		AudioVoices.set_user_volume(str(VOLUME_GROUPS[key]), float(value))   # Godot's buses (audio/audio_voices.gd); nothing in the sim
	elif key == "mono_audio":
		AudioVoices.set_mono(bool(value))
	if key == "silhouette" or key == "touch_ui" or key == "left_handed" or key == "touch_preset":
		_last_size = Vector2.ZERO
	_relayout()
	for l in _all_layers():
		if l != null:
			l.invalidate()


## Put the colour-blind preset in force: the palette's remap, and each fighter's lane colour (the preset's, or its own when off). The layers all redraw in set_option.
func _apply_vision() -> void:
	UiLook.set_vision(str(opts["colour_vision"]))
	for m in hub.models:
		m.aura = UiLook.lane(m.id, m.aura_raw)


## The planet map's choice (auto or a size), "" while its feature is off or the option says Off.
func _map_size() -> String:
	var size_key: String = str(opts.get("planet_map", "off"))
	return size_key if (UiData.feature("planet_map") and (size_key == UiLayout.MAP_AUTO or UiPlanetMap.SIZES.has(size_key))) else ""


## Whose control legend sits under its nameplate (UiLayout.lift_slot): the second player's, while both seats of a Pile-On are played from this screen and the legend can show. Where it otherwise goes, under the
## cards, is where that player's own body appears beside the first, and a legend is never drawn over a body (legend_clear). -1: nobody's.
func _lift_want() -> int:
	if hub.horde.is_empty() or hub.horde_away(0) or hub.horde_away(1) or _remote(1) or not _list_on() or bool(opts["touch_ui"]):
		return -1
	return 1


## Whether this seat's full control guide is up and wants its whole column: a person's own (not the computer's, a friend's far PC or a body out of the match), with Control hints on Always or in the seat's opening
## (the first seconds of the match, or of the seat's play; after it the guide shrinks to what matters now and the speaker's portrait may dock in the column's spare room again).
func _guide_full_want(slot: int) -> bool:
	if not UiData.feature("guide_column") or not _list_on() or bool(opts["touch_ui"]) or slot >= hub.models.size() or hub.models[slot].ai or _remote(slot) or hub.horde_away(slot):
		return false
	if str(opts["control_hints"]) == "always":
		return true
	return float(_hint_t0[slot]) >= 0.0 and _legend_since(slot) < float(UiHints.data().get("intro_seconds", 12))


## How many rows a slot's full guide has (its lines, a wrapped long row's too), or 0 before the column has a width.
func _guide_rows_total(slot: int) -> int:
	if slot < 0 or slot >= hub.models.size() or layout.hints[slot].size.x <= 0.0:
		return 0
	var m: UiFighterModel = hub.models[slot]
	var o: Dictionary = _o()
	o["legend_compact"] = false
	o["legend_columns"] = _legend_columns(slot)
	var r: Rect2 = layout.hints[slot]
	return (UiHints.plan(m, Rect2(r.position, Vector2(r.size.x, 4000.0)), layout.s, o)["rows"] as Array).size()


## The control list can show: the planet map on Auto then never costs it a row.
func _list_on() -> bool:
	return str(opts.get("control_hints", "auto")) != "off"


func _relayout() -> void:
	var sz: Vector2 = size if size.x > 1.0 else get_viewport_rect().size
	var sil: bool = bool(opts["silhouette"])
	var touch: bool = bool(opts["touch_ui"])
	if sz == _last_size and sil == _last_sil and insets == _last_insets and _swapped == _last_swapped and dp == _last_dp and touch == _last_touch and bool(opts["left_handed"]) == _last_lh and (str(opts["touch_preset"]) == "touch-full") == layout.touch_full and _map_size() == layout.map_size and _list_on() == layout.map_keeps_rows:
		return
	_last_dp = dp
	_last_touch = touch
	_last_lh = bool(opts["left_handed"])
	layout.dp = dp
	layout.left_handed = bool(opts["left_handed"])
	layout.touch_full = str(opts["touch_preset"]) == "touch-full"
	layout.touch_ui = touch
	layout.map_size = _map_size()
	layout.map_keeps_rows = _list_on()
	_last_size = sz
	_last_sil = sil
	_last_insets = insets
	_last_swapped = _swapped
	layout.compute(sz, sil, insets, _swapped)
	_div_key = [-1]
	# Each model knows which side its column is on (the plate, the cards and the bark lane mirror by it).
	for m in hub.models:
		if m.slot < 2:
			m.left_side = layout.plate[m.slot].position.x < sz.x * 0.5
	hub.cap_limit = 0 if layout.cards_none else (1 if (layout.portrait or layout.cards_one) else 99)
	for l in _all_layers():
		if l != null:
			l.invalidate()
	if _fb_open:
		_fb_place()
	layout_changed.emit()


func _plate_alpha(m: UiFighterModel) -> float:
	# In a respected cinematic the plates recede, so the set piece owns the screen (docs/ui/hud-spec.md section 8).
	var a: float = 0.45 if (hub.mode == UiEventHub.Mode.CINEMATIC and m.cinematic == "") else 1.0
	return a * _swap_fade


func _o(plate_alpha: float = 1.0) -> Dictionary:
	return {
		"reduced_motion": bool(opts["reduced_motion"]),
		"thickness": float(opts["thickness"]),
		"region_label": bool(opts["region_label"]),
		"plate_alpha": plate_alpha,
		"swap_fade": _swap_fade,
		"crown_always": bool(opts["crown_always"]),
		"brink_cue": bool(opts["brink_cue"]),
		"crown_locked": hub.crown_locked(),
		"prompts": bool(opts["show_prompts"]),
		"glyph_style": str(opts["glyph_style"]),
		"touch": bool(opts["touch_ui"]),
		"touch_grid": layout.touch_grid,
		"control_scheme": str(opts["control_scheme"]),
		"pad_preset": str(opts["pad_preset"]),
		"humans": _humans(),
		"kbd_humans": _kbd_humans(),
		"slot_presets": _slot_presets,
		"pad_preset_p2": str(opts["pad_preset_p2"]),
		"energy_style": str(opts["energy_style"]),
		"energy_style_p2": str(opts["energy_style_p2"]),
		"guard_style": str(opts["guard_style"]),
		"guard_style_p2": str(opts["guard_style_p2"]),
		"manoeuvre_style": str(opts["manoeuvre_style"]),
		"manoeuvre_style_p2": str(opts["manoeuvre_style_p2"]),
		"charge_style": str(opts["charge_style"]),
		"charge_style_p2": str(opts["charge_style_p2"]),
		"transform_style": str(opts["transform_style"]),
		"transform_style_p2": str(opts["transform_style_p2"]),
		"strike_style": str(opts["strike_style"]),
		"strike_style_p2": str(opts["strike_style_p2"]),
		"dpad_mirror": str(opts["dpad_mirror"]),
		"dpad_mirror_p2": str(opts["dpad_mirror_p2"]),
		"pad_right_stick": bool(opts["pad_right_stick"]),
		"pad_right_stick_p2": bool(opts["pad_right_stick_p2"]),
	}


# --- Signatures: what decides whether a layer redraws -----------------------------------------------------------------

func _update_layers() -> void:
	if hub.models.is_empty() or _l_letter == null:
		return
	var want_cap: float = UiSplit.col_cap(layout) if (_share_on() and not layout.portrait) else 0.0
	if not is_equal_approx(want_cap, layout.col_cap):
		layout.col_cap = want_cap   # split_fit: the columns narrow to the small pane while the share is on, widen back when it is off
		_last_size = Vector2.ZERO
		_relayout()
		for l in _all_layers():
			if l != null:
				l.invalidate()
	var want_lift: int = _lift_want()
	if want_lift != layout.lift_slot:
		layout.lift_slot = want_lift
		_last_size = Vector2.ZERO
	var want_full: Array = [_guide_full_want(0), _guide_full_want(1)]
	if want_full != layout.guide_full:
		layout.guide_full = want_full
		_last_size = Vector2.ZERO
	var left_slot: int = 1 if _swapped else 0
	var want_rows: int = _guide_rows_total(left_slot) if bool(want_full[left_slot]) else 0
	if want_rows != layout.guide_rows:
		layout.guide_rows = want_rows
		_last_size = Vector2.ZERO
	_relayout()
	var reduced: bool = bool(opts["reduced_motion"])
	var cin: bool = hub.mode == UiEventHub.Mode.CINEMATIC
	_update_intro(reduced)
	if bool(opts["show_recipe"]) and recipe_fn.is_valid():
		for rm in hub.models:
			var mix = recipe_fn.call(rm.slot)
			rm.recipe = mix if mix is Dictionary else {}
	_l_letter.update_sig(int(_lb * 40.0) if _lb > 0.01 else null)

	# The crown layer draws only while something is up: a pop, the brink ring, a window, or the accessibility option.
	var crown_on: bool = false
	if not UiData.feature("minimal_hud") and bool(opts["show_crown"]) and anchor_fn.is_valid():   # minimal_hud: nothing on the fighters (ADR 0010, docs/design/minimal-hud.md)
		for m in hub.models:
			var pop_on: bool = (m.crown_a > 0.01 or bool(opts["crown_always"])) and not hub.crown_locked()
			if pop_on or m.parry_t >= 0.0 or m.chain_t >= 0.0 or (m.brink and bool(opts["brink_cue"])):
				crown_on = true
	_l_crown.update_sig(_frame if crown_on else null)
	# The beat ring: only with the option on, with anchors, outside a sim pause and the intro; redrawn in twentieths of its closing.
	var beat_sig: Array = UiBeatRing.sig(hub.models) if (not UiData.feature("minimal_hud") and bool(opts["beat_ring"]) and anchor_fn.is_valid() and not hub.sim_paused and not hub.intro_active) else []
	_l_beat.update_sig([reduced, beat_sig] if not beat_sig.is_empty() else null)

	var under_settings: bool = _set_open and not _rm_open and settings_plan().has("rail")   # Settings' tabs and close cross stand where the two name plates are
	for m in hub.models:
		if m.slot >= _l_plate.size():
			continue
		var full: bool = m.charge >= m.sig_cost
		var pulse: int = int(_t * 8.0) if (not reduced and m.brink and not UiData.feature("brink_read")) else 0   # brink_read: the mark is steady, so the plate does not redraw to pulse it
		_l_plate[m.slot].update_sig(null if (under_settings or hub.horde_away(m.slot)) else [m.name, m.ai, m.stance, m.tier, int(m.momentum), int(m.charge), int(m.ego), m.hidden, m.lost_trail,
			m.charging, m.chain_n if m.chain_t >= 0.0 else 0, m.brink, m.horde_stage, m.shame, full, _plate_alpha(m), pulse, m.you_label, m.in_beam_left > 0.0,
			m.weight, (m.blow_kind if (UiStance.three() and m.blow_t < UiPlate.BLOW_HOLD) else ""), m.open_left > 0.0, (m.land_kind if m.land_t < UiPlate.LAND_HOLD else ""),
			(m.run_n if m.run_t < UiPlate.RUN_HOLD else 0), m.launcher_known and m.launcher_ready, m.launcher_known and UiStance.launch_marks(), m.weight_fallback_t < 1.5, m.run_n >= m.run_to, (int(m.launcher_rest_left) if (m.launcher_known and not m.launcher_ready and UiStance.launch_marks()) else -1), m.sig_queued, m.sig_funded, int(m.sig_cap_t * 6.0) if m.sig_funded else 0, m.sig_note if m.sig_note_t < 1.4 else "",
			0 if reduced else int(clampf(1.0 - m.stance_flash_t / 0.8, 0.0, 1.0) * 5.0), int(m.last_stand_left * 6.0), int(m.last_stand_dur), m.energy, m.stance_kind, int(clampf(m.stance_armed, 0.0, 1.0) * 12.0) if (m.stance_armed > 0.0 and not reduced) else (1 if m.stance_armed > 0.0 else 0)])
		_l_sil[m.slot].update_sig(_sil_sig(m, reduced) if (layout.silhouette_on and not hub.horde_away(m.slot)) else null)

	var a_damage: float = lerpf(UiLook.DAMAGE_REST_ALPHA, 1.0, clampf(1.0 - hub.damage_age / UiLook.DAMAGE_SHOW, 0.0, 1.0)) * (0.45 if cin else 1.0)
	if UiData.feature("minimal_hud"):
		_l_damage.update_sig(null)   # minimal_hud: the damage counts are on the pause screen and the results, not in play
	elif UiData.feature("damage_facts"):
		# One steady opacity (no brightening when the damage grows): the layer redraws only when the structures or the craters change.
		_l_damage.update_sig([hub.damage["structures"], hub.damage["craters"], int(UiCenter.STEADY_ALPHA * (0.45 if cin else 1.0) * 20.0), true])
	else:
		_l_damage.update_sig([hub.damage["structures"], hub.damage["craters"], int(a_damage * 20.0)])

	if strip_fn.is_valid() and _lb < 0.5 and not UiData.feature("minimal_hud"):   # minimal_hud: no planet strip in play
		_strip_data = strip_fn.call()
		var segs: Array = _strip_data.get("segs", [])
		var dead: Array = _strip_data.get("dead", [])
		_l_strip_base.update_sig([segs.size(), dead.size()])
		_l_strip_marks.update_sig(UiStrip.marks_sig(layout, _strip_data, _t, _o()))
	else:
		_l_strip_base.update_sig(null)
		_l_strip_marks.update_sig(null)

	# Camera's split screen: the divider (only while the panes are open), the ring map (with the strip) and the edge pointers.
	# Cheap by construction: the divider is two bars moved by transform, each chip is a small node moved by position (its
	# picture redraws only when its arrow or number changes), and the ring's disc and track are drawn once.
	_update_divider()
	var ring_on: bool = UiData.feature("ring_map") and UiSplit.ring_active(_split) and layout.ring.size.y > 0.0 and _lb < 0.5   # ring_map is off: the planet strip says the same, and the grey circle sat between the fighters (Orb, 2026-10-18)
	_l_ring_base.update_sig(1 if ring_on else null)
	_l_ring.update_sig(UiSplit.ring_sig(_split) if ring_on else null)
	_update_globe()
	_update_over_map()
	_update_alert()
	var chips: Array = []
	if not _split.is_empty() and anchor_fn.is_valid() and _lb < 0.5:
		for i in range(mini(2, hub.models.size())):
			_anchors[i] = _anchor(i)
			if UiData.feature("chip_clear") and not (_anchors[i] as Dictionary).is_empty():
				var ap: Vector2 = (_anchors[i] as Dictionary).get("pos", Vector2.ZERO)
				if _anchor_prev[i] != Vector2.ZERO and ap != Vector2.ZERO:
					_anchor_vel[i] = (_anchor_vel[i] as Vector2).lerp(ap - (_anchor_prev[i] as Vector2), 0.25)   # the fighter's flight on the screen, smoothed over a few frames
				_anchor_prev[i] = ap
				var with_vel: Dictionary = (_anchors[i] as Dictionary).duplicate()
				with_vel["vel"] = _anchor_vel[i]
				_anchors[i] = with_vel
		var bh: float = UiSplit.distance_bh(_split)
		_chip_big = bh >= UiSplit.BIG_FROM or (_chip_big and bh >= UiSplit.BIG_UNTIL)   # a far rival gets the larger chip, with a margin so it does not flicker
		if hub.horde_away(0) or hub.horde_away(1):
			chips = []   # a horde match with a seat away: nobody to point at, and no pointer for a body that is not in the fight (so no place is searched for one)
			_inc_keep = [null, null]
		else:
			chips = UiSplit.pointers(layout, _split, _anchors, layout.s, _chip_big)
			chips = UiIncoming.held(chips, _inc_keep, _t)   # the warning of his coming back does not blink as the closing speed crosses its threshold
			chips = UiSplit.chips_off_map(layout, chips, _chip_big)   # none over the planet map
			if _struggle_holds_chips():
				chips = []   # a beam struggle holds both fighters in frame: no pointer says otherwise, nor for 0.3 s after
			if bool(_split.get("peak_launch", false)):
				chips = []   # the peak launch's shot (Camera's record key peak_launch): the fighters' distance is the picture, so no distance chip is drawn over it
				_inc_keep = [null, null]
			elif UiData.feature("minimal_hud"):
				chips = UiSplit.chips_off_bodies(layout, chips, _anchors, _chip_big)   # nothing over a body, a launched one included
		# The bodies the camera left out of the frame (more than two in the fight): one steady marker each (not a horde match's away places).
		_many_marks = UiMany.eased(UiSplit.chips_off_map(layout, UiMany.held(UiMany.marks(layout, _split, _many_skip(), _many_avoid(chips)), _many_keep, _t)), _many_fade, _dt, hub.swing_behind)
	else:
		_chip_big = false
		_inc_keep = [null, null]
		_many_marks = UiMany.eased(UiMany.held([], _many_keep, _t) if not _many_keep.is_empty() else [], _many_fade, _dt, hub.swing_behind)
	_l_many.update_sig(UiMany.sig(_many_marks, hub) if (not _many_marks.is_empty() and _lb < 0.5) else null)
	# The beam struggle's tug of war: between the two fighters' hands while one is on (UiTug); nothing otherwise.
	if not UiData.feature("minimal_hud") and not UiData.beam_trial() and not hub.tug.is_empty() and anchor_fn.is_valid() and _lb < 0.5:   # the beam trial: nothing of UI's between the fighters; the knot on the beams is the reading (VFX)
		_tug_plan = UiTug.plan(layout, hub.tug, [_anchor(int(hub.tug["a"])), _anchor(int(hub.tug["d"]))], layout.s, bool(opts["reduced_motion"]) or bool(opts["reduce_flashing"]))
	else:
		_tug_plan = {}
	_l_tug.update_sig(UiTug.sig(_tug_plan))
	_chips = chips
	var psz: Vector2 = UiSplit.pointer_size(layout.s, _chip_big)
	for i in range(2):
		var chip: UiLayer = _l_chips[i]
		var found: Dictionary = {}
		for ch in chips:
			if int(ch["slot"]) == i:
				found = ch
		if found.is_empty():
			chip.visible = false
			chip.update_sig(null)
			_chip_seen[i] = false
			continue
		chip.visible = true
		var csz: Vector2 = found["size"] if found.has("size") else psz   # an incoming marker is a larger chip
		var target: Vector2 = found["pos"]
		if not _chip_seen[i] or bool(opts["reduced_motion"]):
			_chip_at[i] = target
		else:
			_chip_at[i] = (_chip_at[i] as Vector2).lerp(target, 1.0 - exp(-_dt * 20.0))
		_chip_seen[i] = true
		chip.size = csz
		chip.position = (_chip_at[i] as Vector2) - csz * 0.5
		if str(found.get("kind", "")) == "incoming":
			# The countdown changes every tenth of a second and is not held back; the picture redraws only when a number, the arrow or the kind changes.
			chip.update_sig(UiIncoming.sig(found, _aura_of(1 - i)))
			continue
		# The number holds for at least a quarter second, so a fast-changing distance redraws the chip at most four times a second.
		if str(found["text"]) != _chip_text[i] and (_t - float(_chip_text_t[i]) >= (0.6 if _chip_big else 0.25) or _chip_text[i] == ""):
			_chip_text[i] = str(found["text"])
			_chip_text_t[i] = _t
		chip.update_sig(UiSplit.chip_sig(i, found["dir"], _chip_text[i], 1.0, _chip_big, [_aura_of(1 - i)]))

	# The finisher struggle (beat rings on the brink fighter) and each column's prompt row.
	_l_struggle.update_sig(UiStruggle.sig(hub, _frame) if (not UiData.feature("minimal_hud") and anchor_fn.is_valid() and not layout.portrait) else null)
	var prompts_on: bool = bool(opts["show_prompts"])
	var touch_on: bool = bool(opts["touch_ui"])
	# Who is the player (YOU), and the control legend: it shows for 12 s from the match start, or from the moment a fighter became human.
	if hub.t_now < _prev_clock:
		_match_no += 1
		_boxes_reset()
		_hint_t0 = [_full_from(0, 0.0), _full_from(1, 0.0)]
		for g in _legend_g + _you_g:
			g["on"] = false
			g["t"] = -1.0e9
		_join_t = -1.0
		_join_note = {}
		_join_prev_t = 0.0
	_prev_clock = hub.t_now
	var you_sig: Array = []
	var list_sig: Array = [null, null]
	for m in hub.models:
		if m.slot < 2:
			m.you_label = UiHints.you_label(hub.models, m)
			if _prev_ai[m.slot] and not m.ai:
				_hint_t0[m.slot] = _full_from(m.slot, hub.t_now)
			if _join_ready and m.slot == 1 and _prev_ai[1] != m.ai and hub.models.size() >= 2 and not lan.in_match:
				# Player two joined, or was handed back to the AI: a brief note, and (on a join) both players' legends and badges show again.
				_join_note = {"kind": "left" if m.ai else "joined", "age": 0.0}
				if not m.ai:
					for h in hub.models:
						if not h.ai:
							_hint_t0[h.slot] = hub.t_now
			_prev_ai[m.slot] = m.ai
			if not m.ai and not _remote(m.slot) and float(_hint_t0[m.slot]) >= 0.0 and _legend_since(m.slot) >= float(UiHints.data().get("intro_seconds", 12)):
				_full_seen[m.slot] = true
			_legend_step(m, prompts_on)
			var ha: float = float((_legend_g[clampi(m.slot, 0, 1)] as Dictionary)["a"])   # the legend is for a keyboard or a pad; the YOU marker is for every screen
			var yk: Dictionary = _you_marker(m)
			if float(yk["a"]) > 0.01 and anchor_fn.is_valid() and not _remote(m.slot) and not hub.horde_away(m.slot):
				var an: Dictionary = _anchor(m.slot)
				var ap: Vector2 = an.get("pos", Vector2.ZERO)
				var ea: Dictionary = UiHints.edge_arrow(an, layout.safe, layout.s)
				if not (ea.is_empty() and UiData.feature("minimal_hud")):   # the label over the head is cut under minimal_hud; the arrow at the screen's edge (the fighter is off screen) is not
					you_sig.append([m.slot, m.you_label, int(ap.x * 0.5), int(ap.y * 0.5), int(float(an.get("h", 0.0)) * 0.5), int(float(yk["a"]) * 10.0), bool(an.get("visible", true)), bool(yk["compact"]), m.aura.to_html(false), int((ea.get("pos", Vector2.ZERO) as Vector2).x * 0.5), int((ea.get("pos", Vector2.ZERO) as Vector2).y * 0.5)])
			_quiet_step(m)
			if not m.ai:
				_legend_place(m)   # whether or not the list is up: the marks over it stand in the same column
			var covered: bool = (UiData.feature("legend_clear") and ha > 0.01 and _legend_covers(m)) or _quiet_takes(m, _box_list[clampi(m.slot, 0, 1)])   # a body is under the legend: it is not drawn (a clean cut, never a dissolve)
			var lsig = null if covered or _remote(m.slot) or hub.horde_away(m.slot) else UiHints.sig(m, ha, UiHints.preset_id(m, _o()), UiHints.energy_style(m, _o()), bool(opts["reduced_motion"]), _legend_compact(m), UiHints.styles(m, _o())) + [int(_lc_dx[clampi(m.slot, 0, 1)]), int(_lc_col[clampi(m.slot, 0, 1)]), _legend_rect(m).position.round()] if (ha > 0.01 and layout.hints[m.slot].size.y > 0.0) else null
			if m.slot < 2:
				list_sig[m.slot] = lsig
			else:
				_l_hints[m.slot].update_sig(lsig)
	_lists_apart(list_sig)
	for s in mini(2, hub.models.size()):
		_l_hints[s].update_sig(_list_gate(hub.models[s], list_sig[s]))
	_l_you.update_sig(you_sig if not you_sig.is_empty() else null)
	_update_inset()
	_join_step(hub.t_now - _join_prev_t, _dt)
	_join_prev_t = hub.t_now
	_join_ready = true
	_l_join.update_sig(_join_sig())
	# The touch buttons: drawn from SimTouch.layout (UiLayout.touch_ctrl) with the host's state; redrawn only when something about them changes.
	if touch_on and not layout.touch_ctrl.is_empty():
		var tstate: Dictionary = _touch_state()
		_l_touchctl.update_sig(UiTouchControls.sig(layout, tstate, _touch_intro_alpha(), _transform_avail(), _touch_pulse_step(), _touch_extra()))
	else:
		_l_touchctl.update_sig(null)
	for m in hub.models:
		if m.slot < _l_prompts.size():
			_prompt_give_way(m, touch_on)
			var list_col: int = int(_lc_col[m.slot]) if m.slot < 2 else m.slot
			var row_col: int = _marks_col(m.slot)
			var under_list: bool = (_l_hints[m.slot] as UiLayer).sig != null and layout.hints[list_col].intersects(layout.prompts[row_col])   # the lifted list takes the row's spot and names the same buttons
			var row_cut: bool = under_list or _row_out[m.slot] or _remote(m.slot) or hub.horde_away(m.slot) or layout.prompts[row_col].size.y <= 0.0 or (m.slot == 1 and not _join_note.is_empty()) or m.ai
			var row_want: bool = not row_cut and UiPrompts.has_content(m, prompts_on, touch_on) and not bool(_quiet_on[clampi(m.slot, 0, 1)])
			if bool(_quiet_on[clampi(m.slot, 0, 1)]) and not hub.tug.is_empty() and str(hub.tug.get("end", "")) == "":
				row_cut = true   # a beam struggle: at once
			_row_gate(m, UiPrompts.sig(m, prompts_on, touch_on, UiHints.preset_id(m, _o())) + [row_col] if row_want else null, row_cut)
		_l_pause.update_sig([layout.pause_btn, layout.touch_ui] if layout.pause_btn.size.y > 0.0 else null)
	_update_form(reduced)
	_update_launch()
	_update_teach()
	_l_fbpill.update_sig([layout.feedback_btn, layout.touch_ui] if _pill_visible() else null)
	_l_fb.update_sig(UiFeedback.sig(layout.vp, _fb_state, _fb_tags, _fb_status_ok, dp, layout.s, bool(opts["touch_ui"]), "%s|%s|%d" % [_fb_opened, bool(_fb_issue.get("fallback", false)), _fb_focus if _fb_pad else -1]) if _fb_open else null)
	_l_tele.update_sig(UiReads.telegraph_sig(hub, bool(opts["show_prompts"]), reduced))
	_l_hint.update_sig(UiReads.hint_sig(hub))
	_update_caption()
	_l_howto.update_sig(UiHowto.sig(layout.vp, _howto_page, _card_device(), _howto_slot(), bool(opts["touch_ui"]), dp, layout.s, _howto_preset() + str(opts["glyph_style"]) + (_pc_device() if _howto_open and UiData.feature("pad_help") else "") + "|%d|%d|%d|%d|%s" % [_howto_tab, _howto_held(), UiStance.live_bits(), _howto_scroll, _howto_first]) if _howto_open else null)

	_l_pmenu.update_sig(UiPause.sig(pause_menu_plan()) if _pm_open else null)
	_turn_step()
	_l_turn.update_sig(UiTurn.sig(turn_plan()) if _turn_open else null)
	if _menu_kind and _notice_open:
		_l_notice.update_sig((UiLan.sig(menu_plan()) if _menu_page == "lan" else (UiStartsSheet.sig(starts_plan()) if _starts_open else UiMenu.sig(menu_plan()))) if (not _set_open and not is_loading()) else null)   # not while a planet is being made: the loading screen shows alone (its input is the loading screen's)
	else:
		_l_notice.update_sig(UiNotice.sig(notice_plan()) if (_notice_open and (_notice_gate and not _set_open or not _notice_gate)) else null)
	_aura_preview_step()
	_l_gate_back.update_sig([_set_open] if (_notice_open and _notice_gate) else null)
	_l_settings.update_sig(_settings_sig() if (_set_open and not _rm_open) else null)
	_l_remap.update_sig(_remap_sig() if _rm_open else null)

	var events_on: bool = not hub.cards.is_empty() or not hub.barks.is_empty() or not hub.banner.is_empty() or hub.world_card != null
	_l_events.update_sig(_frame if events_on else null)
	_l_feed.update_sig([int(_t * 4.0), hub.feed.size(), hub.mode, hub.cards.size(), hub.barks.size()] if bool(opts["show_feed"]) else null)
	_l_debug.update_sig(1 if bool(opts["show_clear_zone"]) else null)


func _sil_sig(m: UiFighterModel, reduced: bool) -> Array:
	var out: Array = []
	for r in m.regions:
		out.append(m.stage[r])
	out.append_array([m.internal_stage, m.heat_stage, m.brink, m.hidden, m.pride_holds, m.shame, m.chip_station, m.chip_stage,
		m.hatch_open, m.revision, m.patch_region, m.unrestrained])
	var age_anim: bool = m.facade_age < 0.7
	for r in m.regions:
		if float(m.region_age[r]) < UiLook.MEND_SWEEP + 0.05 and int(m.region_dir[r]) != 0:
			age_anim = true
	var pulse_anim: bool = not reduced and (m.brink or m.heat_stage > 0 or m.hatch_open or m.boil_flash > 0.0)
	out.append(int(_t * 15.0) if (age_anim or pulse_anim) else 0)
	return out


# --- Painters: each draws one layer ---------------------------------------------------------------------------------

func _paint_letterbox(ci: CanvasItem) -> void:
	UiBarks.draw_letterbox(ci, layout, _lb)


func _paint_crown(ci: CanvasItem) -> void:
	var o: Dictionary = _o()
	for m in hub.models:
		var a: Dictionary = anchor_fn.call(m.slot)
		if a.is_empty() or not bool(a.get("visible", true)):
			continue
		var R: float = UiCrown.radius(float(a.get("h", 90.0)), layout.s)
		UiCrown.draw(ci, m, a["pos"], R, _t, layout.s, o)


func _paint_beat(ci: CanvasItem) -> void:
	var reduced: bool = bool(opts["reduced_motion"])
	for m in hub.models:
		if UiBeatRing.nearest(m.beats).is_empty():
			continue
		var a: Dictionary = anchor_fn.call(m.slot)
		if a.is_empty() or not bool(a.get("visible", true)):
			continue
		var striker: UiFighterModel = hub.models[1 - m.slot] if hub.models.size() == 2 else null
		var human_strikes: bool = striker != null and not striker.ai
		UiBeatRing.draw(ci, m, a["pos"], UiCrown.radius(float(a.get("h", 90.0)), layout.s), human_strikes, layout.s, reduced)


func _paint_plate(ci: CanvasItem, slot: int) -> void:
	if slot >= hub.models.size():
		return
	var m: UiFighterModel = hub.models[slot]
	UiPlate.draw(ci, m, layout.plate[slot], layout.pm, layout.s, _t, _o(_plate_alpha(m)))


func _paint_sil(ci: CanvasItem, slot: int) -> void:
	if slot >= hub.models.size() or not layout.silhouette_on:
		return
	var m: UiFighterModel = hub.models[slot]
	UiSilhouette.draw(ci, m, layout.silhouette[slot], _t, layout.s, _o(_plate_alpha(m)))


func _paint_damage(ci: CanvasItem) -> void:
	UiCenter.draw_chip(ci, hub, layout, layout.s, _o(0.45 if hub.mode == UiEventHub.Mode.CINEMATIC else 1.0))


## The planet map (docs/ui/planet-map.md): behind the feature planet_map and the Planet map option, at the foot of the screen. The trail is kept whether the map is showing or not, so turning it on mid-match shows the whole flight.
func planet_map_live(feed: Dictionary, field) -> void:
	_pm_sim = feed
	_pm_field = field


func _update_globe() -> void:
	if not UiData.feature("planet_map"):
		_globe_off()
		return
	var feed: Dictionary = planet_map_fn.call() if planet_map_fn.is_valid() else _pm_sim
	UiPlanetMap.sample(_pm_state, feed)
	var on: bool = _map_size() != "" and not feed.is_empty() and layout.map.size.y > 0.0 and _lb < 0.5 and not hub.models.is_empty() and intro_skip_text() == ""
	if not on:
		_globe_off()
		return
	_pm_feed = feed
	_pm_rect = layout.map
	_pm_view = UiPlanetMap.view(_pm_state, feed, _dt, bool(opts["reduced_motion"]))
	_globe_land.show_at(_pm_rect, _pm_view, _pm_field)
	_pm_holes = _globe_holes()
	_globe_land.cut(_pm_holes, _l_globe.material as ShaderMaterial)
	_l_globe.update_sig(UiPlanetMap.sig(_pm_state, feed, _pm_view, _pm_rect))


func _globe_off() -> void:
	_globe_land.visible = false
	_l_globe.update_sig(null)


## The whole flight on the match-over card (features.json planet_map_over, on top of planet_map; the Planet map option's Off hides it too). It slides in with the card's right side and then stands still.
func _over_map_wanted() -> bool:
	return _pm_open and _pm_over and not _pm_confirm and not _pm_quit and not _pm_light and UiData.feature("planet_map_over") and _map_size() != "" and not bool(opts["touch_ui"]) and not (_pm_state.get("trails", {}) as Dictionary).is_empty()


func _update_over_map() -> void:
	_over = {}
	if _over_map_wanted():
		var floor_y: float = minf(layout.bark[0].position.y, layout.bark[1].position.y) - 8.0 * layout.s
		var spots: Array = UiPlanetMap.over_spots(layout.vp, pause_menu_plan(), floor_y)
		var scene: Dictionary = UiPlanetMap.over_scene(_pm_state, _pm_sim.get("places", []))
		if not spots.is_empty() and not scene.is_empty():
			var at: int = _over_place(spots)
			if at >= 0:
				_over = {"plan": spots[at], "scene": scene}
	else:
		_over_spot = -2
	if _over.is_empty():
		for land in _over_land:
			land.visible = false
		_l_overcard.update_sig(null)
		_l_overmap.update_sig(null)
		return
	var p: Dictionary = _over["plan"]
	var off := Vector2(float(p["offset"]), 0.0)
	for i in range(2):
		var box: Rect2 = p["boxes"][i]
		(_over_land[i] as UiGlobeLand).show_at(Rect2(box.position + off, box.size), _over["scene"]["views"][i], _pm_field)
	var key: Array = [Rect2i(p["card"]), int(off.x), str(p["title"]), int(p["fs"])]
	_l_overcard.update_sig(key)
	_l_overmap.update_sig(key + [Vector3i((_over["scene"]["views"][0] as Basis).z * 200.0), (_pm_state.get("trails", {}) as Dictionary).values().map(func(t): return t.size())])


func _paint_overcard(ci: CanvasItem) -> void:
	if _over.is_empty():
		return
	var p: Dictionary = _over["plan"]
	var card: Rect2 = p["card"]
	UiText.no_outline = true
	UiRail.draw_card(ci, Rect2(card.position + Vector2(float(p["offset"]), 0.0), card.size), str(p["title"]), [], int(p["fs"]), int(p["fs"]), float(p["cs"]))
	UiText.no_outline = false


func _paint_overmap(ci: CanvasItem) -> void:
	if _over.is_empty():
		return
	var p: Dictionary = _over["plan"]
	var off := Vector2(float(p["offset"]), 0.0)
	for i in range(2):
		var box: Rect2 = p["boxes"][i]
		UiPlanetMap.draw(ci, Rect2(box.position + off, box.size), _pm_state, _over["scene"]["feed"], _over["scene"]["views"][i], layout.s)


## Where the card stands: off every body, the way the legend keeps off them (legend_clear). A change is a clean cut, never a fade or a slide across the picture.
func _over_place(spots: Array) -> int:
	var bodies: Array = []
	if anchor_fn.is_valid():
		for i in range(mini(2, hub.models.size())):   # the players' own: the host takes the number for one of its two panes, so asking for a Pile-On's enemies read past Camera's arrays, an error every frame
			bodies.append(UiHints.body_box(anchor_fn.call(i), layout.vp))
	var best: int = UiPlanetMap.over_pick(spots, bodies, _over_spot)
	if _over_spot == -2:
		_over_spot = best
		_over_moved = _ut
	elif best != _over_spot and _ut - _over_moved >= OVER_HOLD:
		_over_spot = best
		_over_moved = _ut
	return _over_spot if _over_spot < spots.size() else -1


## The globe stays on the screen and is cut away where a player's fighter is, so they pass in front of it: the oval inside their body box, which holds them standing or flying flat. Enemies are not cut for.
## The anchor's "visible" is not asked: in one view it is false for player two, and for player one past the unshown divider (split_frame.hud_anchor), with both in plain sight. A fighter off the screen has no body box.
func _globe_holes() -> Array:
	var out: Array = [Vector4.ZERO, Vector4.ZERO]
	if anchor_fn.is_valid():
		for i in range(mini(2, hub.models.size())):
			var an: Dictionary = _anchor(i)
			var bb: Rect2 = UiHints.body_box(an, layout.vp)
			if bb.size.x > 0.0 and bb.intersects(layout.map):
				var c: Vector2 = bb.get_center()
				out[i] = Vector4(c.x, c.y, bb.size.x * 0.5, bb.size.y * 0.5)
	return out


## Whether a player's body stands where the wave banner's words would be (or did within BANNER_CLEAR_HOLD): the hub then holds the banner back, once (hub.banner_covered, banner_hidden), a clean cut, never a fade.
## The camera keeps the fighters under the banner (clear_zone); a rooftop smash's dip (Camera's roof look) takes the player up into it for about half a second. Only Pile-On's wave banner (it carries `cover`); only the players' own fighters
## (the two seats, while present) count, unless banner_cover_any is on (the measuring switch: every body in the fight). View only; the anchors are the host's.
func _banner_covered() -> bool:
	var words := ""
	if not hub.banner.is_empty() and bool(hub.banner.get("cover", false)):
		words = str(hub.banner.get("text", ""))
	elif not hub.banner_cut.is_empty():
		words = str(hub.banner_cut.get("text", ""))   # the words are gone, the slot is held while the body is in it
	if words == "" or not anchor_fn.is_valid():
		_ban_clear = 99.0
		return false
	var box: Rect2 = UiCenter.banner_box(layout, layout.s, words)
	var under := false
	for m in hub.models:
		if hub.horde_away(m.slot) or (m.slot >= 2 and not banner_cover_any):
			continue
		var a: Dictionary = anchor_fn.call(m.slot)
		if not bool(a.get("visible", true)):
			continue
		var bb: Rect2 = UiHints.body_box(a, layout.vp)
		if bb.size.x > 0.0 and bb.intersects(box):
			under = true
			break
	_ban_clear = 0.0 if under else _ban_clear + _dt
	return _ban_clear < BANNER_CLEAR_HOLD


## The beam answer alert (docs/ui/beam-answer-alert.md): the edge line and the caption for the target of a beam that is gathering or has left a hand, behind the feature answer_alert. View only.
func _update_alert() -> void:
	_alert_marks = []
	if not UiData.feature("answer_alert") or hub.alert.is_empty() or _lb >= 0.5 or not anchor_fn.is_valid():
		_l_alert.update_sig(null)
		return
	# In split screen each half shows its own player's alert (one each); with one camera, the newest alone, as before.
	var split: bool = _alert_split()
	var sigs: Array = []
	for a in ([hub.alert, hub.alert_other] if split else [hub.alert]):
		var mk: Dictionary = _alert_mark(a, split)
		if mk.is_empty():
			continue
		_alert_marks.append(mk)
		sigs.append(UiAnswerAlert.sig(a, mk["eff"], mk["d"], bool(opts["reduced_motion"])) + ([int((_split["c"] as Vector2).x / 4.0), int((_split["c"] as Vector2).y / 4.0), int((_split["n"] as Vector2).angle() * 50.0)] if split else []))
	if _alert_marks.is_empty():
		_l_alert.update_sig(null)
		return
	_alert_d = _alert_marks[0]["d"]
	_alert_eff = _alert_marks[0]["eff"]
	_l_alert.update_sig(sigs[0] if sigs.size() == 1 else sigs)


## The two halves are on screen (not a solo shot, where the divider is pushed off the edge).
func _alert_split() -> bool:
	return UiSplit.divider_visible(layout, _split, layout.s)


## One alert's mark: {a, d, eff}, or {} when this one draws nothing (the computer's, or a kind the player did not ask for).
func _alert_mark(a: Dictionary, split: bool) -> Dictionary:
	if a.is_empty():
		return {}
	var t: int = int(a["target"])
	var sh: int = int(a["shooter"])
	var warn: bool = str(a["phase"]) == "warn"   # a beam from the other fight of a 2v2: no shooter here, no timing
	if t < 0 or t >= hub.models.size() or (not warn and (sh < 0 or sh >= hub.models.size())) or hub.models[t].ai or _remote(t):
		return {}
	var eff: Dictionary = UiAnswerAlert.effective(opts, t)
	if not UiAnswerAlert.wanted(a, eff):
		return {}
	var d: Dictionary
	if warn:
		eff = eff.duplicate()
		eff["edge_width"] = "thin"   # RL-249: the warning line is thin whatever the player's width
		d = UiAnswerAlert.side_hint(str(a.get("side", "")), _anchor(t), layout.vp)
	else:
		d = UiAnswerAlert.side(_anchor(t), _anchor(sh), layout.vp, hub.models[sh].left_side)
		if split and t < 2:
			d["dir"] = UiSplit.rival_side(_split, t)   # the side the edge pointer says, as the fighters are on the planet
			d["off"] = true   # he is in the other half, not in this player's picture
	return {"a": a, "d": d, "eff": eff}


func _paint_alert(ci: CanvasItem) -> void:
	var split: bool = _alert_split()
	var bodies: Array = []
	for i in range(mini(2, hub.models.size())):
		var bb: Rect2 = UiHints.body_box(_anchor(i), layout.vp)
		if bb.size.x > 0.0:
			bodies.append(bb)
	for mk in _alert_marks:
		var a: Dictionary = mk["a"]
		var t: int = int(a["target"])
		var warn: bool = str(a["phase"]) == "warn"
		var m: UiFighterModel = hub.models[t]
		UiAnswerAlert.draw(ci, layout, a, mk["eff"], mk["d"], UiAnswerAlert.outside_col() if warn else hub.models[int(a["shooter"])].aura, bodies, bool(opts["reduced_motion"]), UiHints.preset_id(m, _o()), t, m.device,
			_split if split and t < 2 else {})


## What a player chose for the beam alert, with Reduce flashing's limit applied: the host (VFX for the glint and the air, Audio for the note, Controls for the rumble) reads it for its own family.
func alert_for(slot: int) -> Dictionary:
	return UiAnswerAlert.effective(opts, slot)


func _paint_globe(ci: CanvasItem) -> void:
	UiPlanetMap.draw(ci, _pm_rect, _pm_state, _pm_feed, _pm_view, layout.s)


func _paint_strip_base(ci: CanvasItem) -> void:
	UiStrip.draw_base(ci, layout, _strip_data, _o())


func _paint_strip_marks(ci: CanvasItem) -> void:
	UiStrip.draw_marks(ci, layout, hub, _strip_data, layout.s, _t, _o())


func _paint_events(ci: CanvasItem) -> void:
	var o: Dictionary = _o()
	UiCards.draw(ci, hub, layout, layout.s, _t, o)
	UiCenter.draw_banner(ci, hub, layout, layout.s, o)
	UiBarks.draw(ci, hub, layout, layout.s, _t, o)


func _paint_feed(ci: CanvasItem) -> void:
	UiFeed.draw(ci, hub, layout, layout.s, _o())


func _paint_debug(ci: CanvasItem) -> void:
	ci.draw_rect(layout.clear_zone, Color(0.2, 1.0, 0.4, 0.08))
	ci.draw_rect(layout.clear_zone, Color(0.2, 1.0, 0.4, 0.7), false, 2.0)
	ci.draw_rect(layout.frame_rect, Color(1.0, 0.8, 0.2, 0.6), false, 1.5)
	if layout.touch_reserve.size.y > 0.0:
		ci.draw_rect(layout.touch_reserve, Color(0.4, 0.6, 1.0, 0.12))


## For Rendering's head-flash arbitration (Art: a flash and the crown are never up together): is this fighter's crown up
## for arbitration, that is popped for wear or still fading? False at rest, false during a transformation cinematic, false
## while no ring is drawn at all (`minimal_hud`, or the ring switched off: a flash must not wait for a ring nobody sees), and
## ALWAYS false with the `crown_always` accessibility option: that option must never remove the flash channel. Instead the
## always-on crown dims under a flash: tell the HUD with set_flash_up.
func crown_up(actor: int) -> bool:
	if UiData.feature("minimal_hud") or not bool(opts["show_crown"]) or bool(opts["crown_always"]):
		return false
	return hub.crown_up(actor)


## Rendering reports whether a head flash is up on a fighter. It only matters with `crown_always` (the crown then dims to
## 30% under the flash); in normal play the arbitration keeps a flash and a pop apart.
func set_flash_up(actor: int, up: bool) -> void:
	var m: UiFighterModel = hub.model(actor)
	if m != null:
		m.flash_up = up


## Whether the player wants the info flashes (danger sense, found, searching). On by default; Rendering's FlashView reads it.
func info_flashes() -> bool:
	return bool(opts["info_flashes"])


func _paint_struggle(ci: CanvasItem) -> void:
	var slot: int = int(hub.struggle.get("actor", -1))
	if slot < 0 or not anchor_fn.is_valid():
		return
	UiStruggle.draw(ci, hub, layout, anchor_fn.call(slot), layout.s, _o())


# --- The How to play card (docs/ui/hud-spec.md section 17) -------------------------------------------------------------------

## Open the card. `first_run` marks it as the first-run overlay (closing it then records that the player has seen it). The host
## calls this at the first match if not howto_seen(), and from the pause menu's "How to play" entry; F1 also toggles it. While it
## is open the HUD takes every key and click (so the fighters do not move behind it): the host should freeze the sim on
## howto_opened and unfreeze on howto_closed.
const BUTTON_PAGES_MIN := Vector2(900, 470)   # in dp, the height divided by the text size: under this, How to play keeps the short Controls page

func show_howto(first_run: bool = false, page: int = 0, buttons: bool = false) -> void:
	if _notice_open or _turn_open:
		_notice_pending = [first_run, page]   # the notice comes first; the card opens when it is dismissed
		return
	if _howto_open or _fb_open or _set_open:
		return
	_howto_open = true
	_howto_first = first_run
	UiButtons.window_h = layout.vp.y / maxf(dp, 0.1)
	# A list of every button needs room: a small window, or a short one with large text, keeps the short Controls page.
	UiHowto.touch_pages = bool(opts["touch_ui"]) or layout.vp.x / maxf(dp, 0.1) < BUTTON_PAGES_MIN.x or UiButtons.window_h / UiText.size_mult < BUTTON_PAGES_MIN.y
	UiHowto.buttons_only = buttons
	_howto_page = 0
	_howto_scroll = 0
	_howto_scroll_f = 0.0
	_howto_tab = -1
	_howto_ids = PackedStringArray()
	_howto_swap = false
	_howto_hand = ""
	_howto_shown = ""
	var raw: Array = UiHowto.pages_for(first_run)   # the first run shows the gameplay pages only
	if not raw.is_empty() and not hub.models.is_empty():
		howto_plan()   # `page` counts the pages as written: open on the first part of that one
		_howto_page = maxi(_howto_ids.find(str((raw[clampi(page, 0, raw.size() - 1)] as Dictionary).get("id", ""))), 0)
	elif not raw.is_empty():
		_howto_page = clampi(page, 0, raw.size() - 1)
	_l_howto.invalidate()
	howto_opened.emit(first_run)


func hide_howto() -> void:
	if not _howto_open:
		return
	_howto_open = false
	UiHowto.buttons_only = false
	var was_first: bool = _howto_first
	_howto_first = false
	if was_first:
		mark_howto_seen()
	_l_howto.update_sig(null)
	howto_closed.emit(was_first)


func is_howto_open() -> bool:
	return _howto_open


func howto_page() -> int:
	return _howto_page


func howto_seen() -> bool:
	return UiPrefs.get_bool("howto_seen")


func mark_howto_seen() -> void:
	UiPrefs.set_bool("howto_seen", true)


## One of "next", "back", "close" (what a key or a tap does). "next" on the last page closes.
func howto_action(act: String) -> void:
	if not _howto_open:
		return
	AudioVoices.ui("back" if act == "close" else "move")
	match act:
		"next":
			if _howto_page >= (UiHowto.page_count(_howto_first) if hub.models.is_empty() else int(howto_plan()["pages"])) - 1:
				hide_howto()
			else:
				_howto_page += 1
				_howto_scroll = 0
				_howto_scroll_f = 0.0
				_l_howto.invalidate()
		"back":
			if _howto_page > 0:
				_howto_page -= 1
				_howto_scroll = 0
				_howto_scroll_f = 0.0
				_l_howto.invalidate()
		"close":
			hide_howto()
		"swap":
			_howto_swap_kind()
		"tab_next", "tab_prev":
			if _howto_on_licences():
				howto_scroll(3.0 if act == "tab_next" else -3.0)   # the licences page scrolls: Up and Down move three lines
				return
			# The stances page on a narrow screen shows one stance at a time: Up and Down (or a tap) change it.
			var cur: int = _howto_tab if _howto_tab >= 0 else _howto_held()
			_howto_tab = posmod(cur + (1 if act == "tab_next" else -1), 5)
			_l_howto.invalidate()


func _howto_on_licences() -> bool:
	if not _howto_open:
		return false
	if _howto_page < _howto_ids.size():
		return _howto_ids[_howto_page] == "licences"
	return _howto_page == UiHowto.page_index("licences")


## Scroll the third-party licences page by `lines` (positive is down); the offset stays inside the text. Does nothing on other pages.
func howto_scroll(lines: float) -> void:
	if not _howto_on_licences():
		return
	var mx: int = int(howto_plan()["licences"].get("max", 0))
	_howto_scroll_f = clampf(_howto_scroll_f + lines, 0.0, float(mx))
	var now: int = int(_howto_scroll_f)
	if now != _howto_scroll:
		_howto_scroll = now
		_l_howto.invalidate()


## The licences page's visible rows (a page is rows - 1 lines).
func _howto_rows() -> int:
	return int(howto_plan()["licences"].get("rows", 8))


## The stance the first human holds now (the stances page starts on it).
func _howto_held() -> int:
	for m in hub.models:
		if not m.ai:
			return m.stance_kind
	return 0


## What the stances page needs beyond the layout: the held stance, the tab chosen, and whether the touch controls are the Full ones.
func _howto_extra() -> Dictionary:
	return {"held": _howto_held(), "tab": _howto_tab, "full_touch": bool(opts["touch_ui"]) and str(opts["touch_preset"]) == "touch-full", "scroll": _howto_scroll, "first_run": _howto_first,
		"styles": UiHints.styles(hub.model(_howto_slot()), _o()), "options": _o(), "can_join": join_possible()}   # the page's player's hold-or-toggle words and settings


## Back opens the page of every button, in any mode, and closes it again (features.json pad_page). Controls connects the press to this.
## True when it did something: false leaves the press to whatever Back does without the page.
var _back_paused := false


func buttons_page_toggle() -> bool:
	if not UiData.feature("pad_page") or is_start_menu_open():
		return false
	if _howto_open:
		if not UiHowto.buttons_only:
			return false
		hide_howto()
		if _back_paused:
			_pm_close("resume")   # Back alone paused the match: Back alone gives it back
		return true
	if _notice_open or _turn_open or _fb_open or _set_open or _rm_open or (hub.match_over and not _pm_open):
		return false
	var was_paused: bool = _pm_open
	if not _pm_open:
		show_pause_menu()
	if not _pm_open:
		return false
	_back_paused = not was_paused
	show_howto(false, 0, true)
	return true


## The glyph family and slot the help speaks to: this PC's own seat in a network match (both seats hold a person there, and the friend's is never told a device),
## else the first a person holds ("kbd" and slot 0 if none is set).
func _howto_device() -> String:
	if lan.in_match:
		var own: UiFighterModel = hub.model(_lan_slot())
		return own.device if own != null and own.device != "" else "kbd"
	for m in hub.models:
		if not m.ai and m.device != "":
			return m.device
	return "kbd"


func _howto_slot() -> int:
	if lan.in_match:
		return _lan_slot()
	for m in hub.models:
		if not m.ai:
			return m.slot
	return 0


## pad_help: the family of a pad that was used on this PC, or else of one that is connected; "" for none. A seat only learns its device once a match runs, so
## the menu's card goes by this until something is pressed.
func _pad_memory() -> String:
	var kept: String = str(UiPrefs.get_value("pad_family", ""))
	if kept != "":
		return kept
	var there: Array = pad_list if pad_list != null else Input.get_connected_joypads()
	return "" if there.is_empty() else _family_of(int(there[0]))


## pad_help: the family a pad's name gives (as the host names the seats' pads: render/core/main.gd pad_family).
func _family_of(device: int) -> String:
	var n: String = str(pad_names[device] if pad_names.has(device) else Input.get_joy_name(device)).to_lower()
	if n.contains("xbox") or n.contains("xinput"):
		return "xbox"
	if n.contains("playstation") or n.contains("dualsense") or n.contains("dualshock") or n.contains("sony") or n.contains("ps4") or n.contains("ps5"):
		return "ps"
	if n.contains("switch") or n.contains("nintendo") or n.contains("joy-con"):
		return "switch"
	if n.contains("steam deck"):
		return "deck"
	return "generic"


## The pad the menus' footers name (RL-555). Only a change of family redraws.
func _rail_pad(family: String) -> void:
	var to: String = family if family != "" else "generic"
	if to == UiRail.pad_family:
		return
	UiRail.pad_family = to
	_menu_invalidate()
	for l in [_l_pmenu, _l_settings, _l_remap, _l_howto]:
		if l != null:
			l.invalidate()


## pad_help: what this HUD heard pressed. It stands in for the hub where no host hands it over, and keeps the pad this PC has had. A resting or drifting stick
## presses nothing.
func _hear(event: InputEvent) -> void:
	if (event is InputEventJoypadButton and event.pressed) or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		_last_press = "pad"
		_last_pad = _family_of(event.device)
		if str(UiPrefs.get_value("pad_family", "")) != _last_pad:
			UiPrefs.set_value("pad_family", _last_pad)
	elif (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed):
		_last_press = "kbd"


## pad_help: what this PC's one player is using ("kbd" or a pad family), asked in this one place. The word is the input hub's (the last thing used on this PC,
## menus included), as the host hands it over (`pc_last`); with no host to ask, the last press this HUD heard. With nothing used yet, the hub's own seat for
## this PC (set_device), then the pad this PC has or had.
func _pc_device() -> String:
	var said := ""
	if pc_last.is_valid():
		said = str(pc_last.call())
	elif _last_press != "":
		said = "kbd" if _last_press == "kbd" else _last_pad
	if said != "":
		return said
	var seat: String = _howto_device()
	if seat != "kbd":
		return seat
	var kept: String = _pad_memory()
	return kept if kept != "" else "kbd"


## The family How to play shows: what this PC's player is using, and Y (or Tab) turns it over to the other kind until the other device is used.
func _card_device() -> String:
	var own: String = _howto_device()
	if not _howto_open or not UiData.feature("pad_help") or own == "touch" or bool(opts["touch_ui"]):
		return own
	var held: String = _pc_device()
	var hand: String = "kbd" if held == "kbd" else "pad"
	if hand != _howto_hand:
		_howto_hand = hand
		_howto_swap = false
	if (hand == "pad") == _howto_swap:
		return "kbd"
	if hand == "pad":
		return held
	var kept: String = _pad_memory()
	return kept if kept != "" else UiRail.pad_family


## pad_help: swap the card between the controller's words and the keyboard's: the other kind from what was on screen when the press arrived.
func _howto_swap_kind() -> void:
	if not UiData.feature("pad_help") or bool(opts["touch_ui"]) or _howto_device() == "touch":
		return
	var want_pad: bool = _howto_shown == "kbd"
	_card_device()   # takes in the press itself first, so that it does not end the swap it asks for
	_howto_swap = (_howto_hand == "pad") != want_pad
	howto_plan()
	_howto_scroll = 0
	_howto_scroll_f = 0.0
	_l_howto.invalidate()


## A line that names buttons, in the player's own words: on a keyboard the template filled with their keys (docs/design/keyboard-wording.md), else the controller line as it was.
func _line_for(m: UiFighterModel, path: String) -> String:
	if m != null and UiKeyWords.is_keys(m.device) and not bool(opts["touch_ui"]):
		return UiKeyWords.fill(path + "_keys", UiHints.preset_id(m, _o()), m.slot)
	return UiData.t(path)


## The keyboard layout a player's Settings rows name, "" when that player is on a pad or touch. A seat nobody holds goes by the last device that drove the screen.
func _keys_layout(slot: int) -> String:
	if bool(opts["touch_ui"]):
		return ""
	if slot < hub.models.size() and not (hub.models[slot] as UiFighterModel).ai and not _remote(slot):
		var m: UiFighterModel = hub.models[slot]
		return UiKeyWords.keyboard_layout(UiHints.preset_id(m, _o()), slot) if UiKeyWords.is_keys(m.device) else ""
	if _set_device != "kbd":
		return ""
	return "kb-shared-p2" if slot == 1 else "kb-solo"


## The layout id the controls page describes: the card's seat's own (touch-simple on touch, kb-solo or a shared half, a pad preset). Where the card shows the
## other kind from what the seat is on (pad_help), that kind's usual layout.
func _howto_preset() -> String:
	var seat: int = _howto_slot()
	var held: bool = seat < hub.models.size() and not (hub.models[seat] as UiFighterModel).ai
	var m: UiFighterModel = hub.models[seat if held else 0]
	if not held and bool(opts["touch_ui"]):
		return "touch-simple"
	if UiData.feature("pad_help") and not bool(opts["touch_ui"]):
		var card: String = _card_device()
		if card != "touch" and (card == "kbd") != UiKeyWords.is_keys(m.device):
			return "kb-solo" if card == "kbd" else str(opts["pad_preset_p2" if m.slot == 1 and opts.has("pad_preset_p2") else "pad_preset"])   # each player's own pad settings
	return UiHints.preset_id(m, _o())


func howto_plan() -> Dictionary:
	var device: String = _card_device()
	var was_id: String = ""   # pad_help: the card changed kind, and its pages may be cut differently: stay on the page being read
	if UiData.feature("pad_help") and _howto_open and device != _howto_shown and _howto_page < _howto_ids.size():
		was_id = _howto_ids[_howto_page]
	var extra: Dictionary = _howto_extra()
	if UiData.feature("pad_help") and not bool(opts["touch_ui"]) and _howto_device() != "touch":
		var held: String = _pc_device()
		extra["hand"] = "pad" if held != "kbd" else "kbd"   # what is being held, for the card's buttons
		extra["hand_family"] = held
		extra["swap_word"] = UiData.t("prompt.menu_kb" if _card_device() != "kbd" else "prompt.menu_pad")   # the other kind, a press away
	var out: Dictionary = UiHowto.plan(layout.vp, layout.s, dp, bool(opts["touch_ui"]), _howto_page, device, _howto_slot(), _howto_preset(), str(opts["glyph_style"]), extra)
	_howto_ids = out["ids"]
	_howto_shown = device
	var at: int = _howto_ids.find(was_id) if was_id != "" else -1
	if at >= 0 and at != _howto_page:
		_howto_page = at
		return howto_plan()
	return out


func _paint_howto(ci: CanvasItem) -> void:
	if not _howto_open:
		return
	UiHowto.draw(ci, howto_plan(), _card_device(), _howto_slot(), str(opts["glyph_style"]), bool(opts["touch_ui"]))


## versus_flow: the left stick moves through the start menu and How to play the way the D-pad does (the pause, Settings and Remap cards already read it): one step a push (it must come back to rest before the next), as the D-pad has no repeat.
var _stick_nav: Dictionary = {}

## legend_quiet: the legend and the prompt row go quiet. Never during a beam struggle; and after the opening seconds, once nothing about the fighter's buttons has changed for QUIET_AFTER seconds
## (a stance held, a press answered, a charge, a lit button), until something does. A clean cut either way.
const QUIET_AFTER := 4.0
var _quiet_key: Array = [null, null]
var _quiet_t: Array = [0.0, 0.0]
var _quiet_on: Array = [false, false]


func _quiet_step(m: UiFighterModel) -> void:
	var s: int = clampi(m.slot, 0, 1)
	if not UiData.feature("legend_quiet"):
		_quiet_on[s] = false
		return
	if m.skid != "" or m.practice:
		_quiet_on[s] = false   # the one row that works now stays up
		_quiet_t[s] = 0.0
		return
	if UiFormPrompt.spend_on and not hub.tug.is_empty() and str(hub.tug.get("end", "")) != "":
		_quiet_on[s] = true   # the struggle is decided: its list goes before the blast, teaching line or not
		return
	if not m.beat_rows.is_empty():
		_quiet_on[s] = false   # one of the first beam struggles of a match: the clash rows (what to press on the beat) stay up for the whole struggle, before the rule below
		_quiet_t[s] = 0.0
		return
	if m.teach != "" and m.teach_left > 0.0:
		_quiet_on[s] = false   # a teaching line is being said (a refusal word, a beam line): the legend is up for it, in a struggle too (its one-line box at the edge; the clear rule still cuts it under a body), before the struggle's own cut below
		_quiet_t[s] = 0.0
		return
	if not hub.tug.is_empty() and str(hub.tug.get("end", "")) == "":
		_quiet_on[s] = true   # a beam struggle: the picture is the beams
		return
	if _legend_since(s) < float(UiHints.data().get("intro_seconds", 12)):
		_quiet_on[s] = false
		_quiet_t[s] = 0.0
		return
	if UiData.feature("legend_beam") and m.stance_kind != 0:
		_quiet_on[s] = false   # a stance button is held: the legend is for that moment, and stays
		_quiet_t[s] = 0.0
		return
	var key: Array = [m.teach, m.stance_kind, m.stance_armed > 0.0, m.press_ack_kind, m.charge_on, m.charge_cell, m.launcher_open, m.gauge_full, bool(m.avail["transform"]), m.punish_left > 0.0, m.flurry_dots, m.open_left > 0.0, m.sig_queued, m.cstage]
	if key != _quiet_key[s]:
		_quiet_key[s] = key
		_quiet_t[s] = 0.0
	else:
		_quiet_t[s] = float(_quiet_t[s]) + _dt
	_quiet_on[s] = float(_quiet_t[s]) > QUIET_AFTER


func _stick_to_dpad(event: InputEventJoypadMotion) -> void:
	if event.axis != JOY_AXIS_LEFT_X and event.axis != JOY_AXIS_LEFT_Y:
		return
	var dir: int = 0 if absf(event.axis_value) < 0.6 else (1 if event.axis_value > 0.0 else -1)
	var key: String = "%d:%d" % [event.device, event.axis]
	var was: int = int(_stick_nav.get(key, 0))
	_stick_nav[key] = dir
	if dir == 0 or dir == was:
		return
	var b := InputEventJoypadButton.new()
	b.device = event.device
	b.pressed = true
	if event.axis == JOY_AXIS_LEFT_X:
		b.button_index = JOY_BUTTON_DPAD_RIGHT if dir > 0 else JOY_BUTTON_DPAD_LEFT
	else:
		b.button_index = JOY_BUTTON_DPAD_DOWN if dir > 0 else JOY_BUTTON_DPAD_UP
	_unhandled_input(b)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventJoypadMotion and UiData.feature("versus_flow") and (_notice_open or _howto_open) and not (_pm_open or _set_open or _rm_open):   # the pause, Settings and Remap cards already read the stick
		_stick_to_dpad(event)
		return
	if is_loading():
		_loading_input(event)   # the planet is being made: nothing is pressed into a match that does not exist yet, but Back answers from the first frame
		return
	if _turn_open:
		_turn_input(event)
		return
	if _notice_open and (not _notice_gate or not (_set_open or _rm_open)):
		_notice_input(event)
		return
	if _pm_open and not (_rm_open or _set_open or _fb_open or _howto_open):
		_pause_input(event)
		return
	if _rm_open:
		_remap_input(event)
		return
	if _set_open:
		_settings_input(event)
		return
	if _fb_open:
		# The panel owns every key and click (the two text boxes take their own before this runs).
		if event is InputEventKey:
			if event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
				hide_feedback()
			get_viewport().set_input_as_handled()
		elif event is InputEventJoypadButton or event is InputEventJoypadMotion:
			if _fb_pad_input(event):
				pass   # reached here only when it was sent straight to _unhandled_input (a check, the demo); in the game _input takes it first
			get_viewport().set_input_as_handled()
		elif event is InputEventMouseButton:
			if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				_fb_click(event.position)
			get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and _pill_visible() and layout.feedback_btn.has_point(event.position):
		show_feedback("match_end")
		get_viewport().set_input_as_handled()
		return
	# F1 opens or closes the card from anywhere; while it is open the HUD owns every key and click.
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F1:
		if _howto_open:
			hide_howto()
		else:
			show_howto(false)
		get_viewport().set_input_as_handled()
		return
	if not _howto_open:
		return
	if event is InputEventKey:
		if event.pressed and not event.echo:
			match event.keycode:
				KEY_TAB:
					howto_action("swap")
				KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_RIGHT:
					howto_action("next")
				KEY_LEFT, KEY_BACKSPACE:
					howto_action("back")
				KEY_DOWN:
					howto_action("tab_next")
				KEY_UP:
					howto_action("tab_prev")
				KEY_PAGEDOWN:
					howto_scroll(float(_howto_rows() - 1))
				KEY_PAGEUP:
					howto_scroll(-float(_howto_rows() - 1))
				KEY_HOME:
					howto_scroll(-1e9)
				KEY_END:
					howto_scroll(1e9)
				KEY_ESCAPE:
					howto_action("close")
		get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton:
		if event.pressed:
			match event.button_index:
				JOY_BUTTON_Y:
					howto_action("swap")
				JOY_BUTTON_A, JOY_BUTTON_DPAD_RIGHT:
					howto_action("next")
				JOY_BUTTON_DPAD_LEFT:
					howto_action("back")
				JOY_BUTTON_DPAD_DOWN:
					howto_action("tab_next")
				JOY_BUTTON_DPAD_UP:
					howto_action("tab_prev")
				JOY_BUTTON_B, JOY_BUTTON_START:
					howto_action("close")
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		# A finger or the mouse dragging on the licences page scrolls it (a drag up reads further down).
		if _howto_on_licences() and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			var lic: Dictionary = howto_plan()["licences"]
			if not lic.is_empty() and (lic["rect"] as Rect2).has_point(event.position):
				howto_scroll(-event.relative.y / float(lic["lh"]))
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		if event.pressed and (event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN):
			howto_scroll(-3.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 3.0)
			get_viewport().set_input_as_handled()
			return
		# A tap arrives as a mouse click too (Godot emulates it), so only clicks are handled: one tap, one action.
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			var pl: Dictionary = howto_plan()
			var pos: Vector2 = event.position
			if (pl.get("swap", Rect2()) as Rect2).has_area() and (pl["swap"] as Rect2).grow(8.0).has_point(pos):
				howto_action("swap")
			elif (pl["close"] as Rect2).has_point(pos):
				howto_action("close")
			elif (pl["next"] as Rect2).has_point(pos):
				howto_action("next")
			elif not pl["is_first"] and (pl["back"] as Rect2).has_point(pos):
				howto_action("back")
			else:
				for tb in ((pl["stances"] as Dictionary).get("tabs", []) as Array):
					if (tb["rect"] as Rect2).has_point(pos):
						_howto_tab = int(tb["kind"])
						_l_howto.invalidate()
		get_viewport().set_input_as_handled()


# --- The photosensitivity notice (docs/ui/hud-spec.md section 49) ---------------------------------------------------------------------

## The command line and, on the web, the page's query, as one string.
static func notice_args_text() -> String:
	var hay: String = " ".join(OS.get_cmdline_args()) + " " + " ".join(OS.get_cmdline_user_args())
	if OS.has_feature("web"):
		var q = JavaScriptBridge.eval("window.location.search", true)
		hay += " " + str(q)
	return hay


## The words that start a run with no gate: a bench, a frame-limited run, a scripted shot, the frame analyser's capture hook (flashcap), Animation's study routes (study), and `nonotice`.
const BYPASS_WORDS: Array = ["bench", "frames", "shot", "nonotice", "flashcap", "study"]


## The parameter NAMES in a command line or a query string: "--frames=20 ?a=1&study" gives ["frames", "a", "study"]. Whole names only, so a name that merely contains a word
## (utm_content=screenshot, a path with "frames") is not that word.
static func arg_names(hay: String) -> PackedStringArray:
	var out := PackedStringArray()
	for tok in hay.replace("?", " ").replace("&", " ").replace("#", " ").split(" ", false):
		var name: String = tok.lstrip("-")
		var eq: int = name.find("=")
		if eq >= 0:
			name = name.substr(0, eq)
		if name != "":
			out.append(name.to_lower())
	return out


## Whether a page served from this host may skip the gate: only our own tools' hosts (localhost, 127.0.0.1, [::1] or a file URL). On any other host nothing in a link skips it.
static func page_is_local(hostname: String, protocol: String) -> bool:
	var h: String = hostname.to_lower()
	return protocol.to_lower() == "file:" or h == "localhost" or h == "127.0.0.1" or h == "[::1]" or h == "::1"


## Whether the bypass words are honoured in this run: always off the web (a desktop command line is ours), and on the web only on a local host. The capture hook and the study routes
## in render/core/main.gd ask this too, so that on a public page they never start without the gate.
## A build with the Reduce flashing lock on (features.json lock_reduce_flashing: every build players get) honours none of them, desktop or web, local host or not (RL-206, RL-196); only the
## measurement export (capture_hook on, never packed or dispatched) keeps the words.
static func bypass_allowed() -> bool:
	if UiData.rf_locked() and not UiData.feature("capture_hook"):
		return false
	if not OS.has_feature("web"):
		return true
	var hp = JavaScriptBridge.eval("location.hostname + '|' + location.protocol", true)
	var parts: PackedStringArray = str(hp).split("|")
	return parts.size() == 2 and page_is_local(parts[0], parts[1])


## Whether this run is one that must not stop for the gate: a bench, a frame-limited run, a scripted shot, the capture hook, a study route, or `nonotice`, named as whole parameters on
## the command line or in the page's query, and (`local`) only where the bypass is allowed: a public page's link never skips it.
static func notice_skipped_by_args(hay: String = "", local: bool = true) -> bool:
	if not local:
		return false
	for n in arg_names(hay):
		if BYPASS_WORDS.has(n):
			return true
	return false


## Whether setup() raises the gate now: once per session (nothing is remembered across sessions), never in a headless run (a test, a QA batch), never in a run that must not stop
## (see above), and not when the demo turned it off.
static func notice_auto_allowed(display_name: String, hay: String, local: bool = true) -> bool:
	return notice_auto and not notice_seen_session and display_name != "headless" and not notice_skipped_by_args(hay, local)


## Show the notice. `gate` true is the session's gate: opaque, no timeout, only its own two buttons dismiss it, the fight is held through the How to play card's signals; false is the
## same text read again from Settings (one Close button, Esc closes). A no-op while it is already up.
func show_photo_notice(gate: bool = false) -> void:
	if _notice_open:
		return
	_notice_open = true
	_notice_gate = gate
	_notice_focus = -1 if gate else 0   # the gate starts with no button focused: a stray Enter or A only focuses the first button, it never starts the game
	_notice_scroll = 0.0
	_notice_drag = false
	if not (_howto_open or _fb_open or _set_open or _pm_open):
		_notice_held = true
		howto_opened.emit(false)
	_l_notice.invalidate()
	_l_gate_back.invalidate()


## Dismiss it: `open_settings` (the gate's Open Settings button) opens Settings over it and the gate stays up (the match stays held, nothing is shown of it) until
## "I understand, start"; a read-again notice just closes.
func hide_photo_notice(open_settings: bool = false) -> void:
	if not _notice_open:
		return
	if open_settings:
		var fk: String = "reduce_flashing" if UiData.feature("reduce_flashing") and not UiData.rf_locked() else "reduced_motion"
		if _notice_gate:
			_notice_allow_settings = true
			show_settings(fk)
			_notice_allow_settings = false
		elif _set_open:
			_settings_focus_key(fk)
		return
	_notice_open = false
	if _menu_kind:
		AudioVoices.music_screen("fight")   # the start menu goes: the start sting and the fight's music
	_menu_kind = false
	_l_notice.update_sig(null)
	_l_gate_back.update_sig(null)
	_notice_gate = false
	if _notice_held:
		_notice_held = false
		howto_closed.emit(false)
	notice_closed.emit(false)
	var pending: Array = _notice_pending
	_notice_pending = []
	if not pending.is_empty():
		show_howto(bool(pending[0]), int(pending[1]))


# --- Pick your ground (docs/ui/pick-your-ground.md; World's call, docs/world/pick-a-kind.md) ------------------------------------------------

## The planet the menu's choices make, or {} where there is no ground to pick: the switch off, no planet, or a joining PC (the host picks).
func _starts_planet(cfg: Dictionary) -> Dictionary:
	if not UiStarts.on() or not planet_fn.is_valid() or str(cfg.get("mode", "")) == "lan_join":
		return {}
	var p = planet_fn.call(cfg.duplicate())
	if not (p is Dictionary and (p as Dictionary).has("planet")):
		return {}
	var out: Dictionary = (p as Dictionary).duplicate()
	out.erase("arena")   # the host's own ready start: the ground is asked about, not a spot on it
	return out


## Keep the choice on the menu's cfg (its row and card read it) and the job on the right planet.
func _starts_sync() -> void:
	var p: Dictionary = _starts_planet(_menu_cfg)
	if p.is_empty():
		_menu_cfg.erase("ground")
		return
	starts.want(p)
	_menu_cfg["ground"] = starts.choice


## One frame's share of the look at the planet, and the Start that was waiting for it. The look has single steps of up to a third of a second, so it runs only where
## no fight is running: with the sheet open, and, once a first match has been played, on the start menu and the match-over card (ready for the next match).
func _starts_tick() -> void:
	var on_menu: bool = is_start_menu_open() and _menu_cfg.has("ground")
	if not (_starts_open or (first_match_played() and (on_menu or not _over.is_empty()))):
		return
	if starts.step() and on_menu:
		_menu_cfg["ground"] = starts.choice
		_l_notice.invalidate()
		_menu_tell()
	if starts.done and _starts_then.is_valid():
		var then: Callable = _starts_then
		_starts_close()
		then.call()


## True when the Start has to wait (a kind picked by hand, the planet not yet read; never on Surprise me): the sheet says so, and the Start goes on by itself when the planet has been read (Back gives it up).
func _starts_must_wait(then: Callable) -> bool:
	if not _menu_cfg.has("ground"):
		return false
	_starts_sync()
	if not _menu_cfg.has("ground") or starts.done or starts.choice == UiStarts.SURPRISE:
		return false
	_starts_show()
	_starts_then = then
	return true


## What World's start is asked about a match of these choices.
func _starts_opts(cfg: Dictionary) -> Dictionary:
	var mode: String = str(cfg.get("mode", ""))
	var net: bool = mode == "lan"
	return {"first": not first_match_played(), "two": net or int(cfg.get("players", 1)) == 2, "mode": "pile-on" if (mode == "horde" or (net and UiMenu.net_pile(cfg))) else "duel"}


static func _starts_merge(cfg: Dictionary, planet: Dictionary, got: Dictionary) -> void:
	for k in ["planet", "planetGen", "touch"]:
		if planet.has(k):
			cfg[k] = planet[k]
	cfg["arena"] = got.get("arena", {})


## The match's ground on the choices Start sends: the planet, and World's arena for the choice. Nothing where there is no ground to pick.
func _starts_into(cfg: Dictionary) -> void:
	if not cfg.has("ground"):
		return
	var p: Dictionary = _starts_planet(cfg)
	if p.is_empty():
		return
	starts.want(p)
	var got: Dictionary = starts.start(_starts_opts(cfg), p)
	if got.is_empty():
		return
	_starts_merge(cfg, p, got)
	cfg["start_kind"] = str(got.get("kind", ""))
	if str(cfg["ground"]) == UiStarts.SURPRISE and _pile_town(cfg):
		cfg["start_kind"] = UiStarts.SURPRISE   # the players go to a town: the word the joining PC gets names no ground


## Whether a match of these choices is a Pile-On that starts by a town where no ground is picked (sim/core/horde.gd, SimHorde.start; World's switch):
## Surprise me there gives no ground to name.
func _pile_town(cfg: Dictionary) -> bool:
	return str(_starts_opts(cfg)["mode"]) == "pile-on" and WorldBrunt.roofOn()


## Tell the host the choices: with the planet read, with the arena Start would send too, so the planet it makes ahead is the one the match plays.
func _menu_tell() -> void:
	var cfg: Dictionary = _menu_cfg.duplicate()
	if cfg.has("ground"):
		var p: Dictionary = _starts_planet(cfg)
		var got: Dictionary = starts.next(p, _starts_opts(cfg)) if not p.is_empty() else {}
		if not got.is_empty():
			_starts_merge(cfg, p, got)
	menu_changed.emit(cfg)


## A Surprise me Start's choices moved to a new planet, with the random planet on (World's world.json): the host draws it, and the sheet deals its ground (a planet worked out ahead deals at once; else the host takes
## its own ready start there). A ground picked by hand is left as it is.
func _starts_fresh(cfg: Dictionary) -> void:
	if str(cfg.get("ground", "")) == UiStarts.SURPRISE and WorldDefault.randomOn():
		for k in ["planet", "planetGen", "touch", "arena", "start_kind"]:
			cfg.erase(k)
		_starts_into(cfg)


## New match from the pause card, when the last Start went through the ground sheet. A ground picked by hand keeps its planet and its spot: the same choices again. On Surprise me a new planet is drawn (the random
## planet on), else the planet's next start.
func _starts_again() -> bool:
	if not _menu_last_cfg.has("ground"):
		return false
	var cfg: Dictionary = _menu_last_cfg.duplicate()
	if str(cfg["ground"]) != UiStarts.SURPRISE:
		if not cfg.has("arena"):
			return false
	elif WorldDefault.randomOn():
		_starts_fresh(cfg)
	else:
		if not cfg.has("start_kind"):
			return false
		for k in ["planet", "planetGen", "touch", "arena", "start_kind"]:
			cfg.erase(k)
		starts.pick(UiStarts.SURPRISE)
		var p: Dictionary = _starts_planet(cfg)
		if p.is_empty():
			return false
		starts.want(p)
		_starts_into(cfg)
		if not cfg.has("arena"):
			return false
	_menu_last_cfg = cfg.duplicate()
	_keep_players(cfg)
	menu_started.emit(cfg)
	mark_match_played()
	return true


func is_starts_open() -> bool:
	return _starts_open


func _starts_show() -> void:
	_starts_open = true
	_starts_then = Callable()
	_starts_focus = starts.tiles().find(starts.choice) + 1 if starts.state(starts.choice) == "found" else 1
	_l_notice.invalidate()


func _starts_close() -> void:
	_starts_open = false
	_starts_then = Callable()
	_l_notice.invalidate()


func _starts_lit() -> String:
	var tiles: Array = starts.tiles()
	return str(tiles[_starts_focus - 1]) if _starts_open and _starts_focus >= 1 and _starts_focus <= tiles.size() else ""


## The places the cursor can stand on, 1 being Surprise me: an empty frame is passed over.
func _starts_can() -> Array:
	var tiles: Array = starts.tiles()
	var out: Array = []
	for i in range(tiles.size()):
		if starts.state(str(tiles[i])) == "found":
			out.append(i + 1)
	return out


func starts_plan() -> Dictionary:
	var tiles: Array = starts.tiles()
	var sized: bool = UiModes.size_row()
	var focus: int = clampi(_starts_focus, 0 if sized else 1, tiles.size())
	if focus > 0 and not _starts_can().has(focus):
		focus = 1
	var states: Dictionary = {}
	for t in tiles:
		states[t] = starts.state(str(t))
	var note: String = ""
	if not starts.done:
		note = UiData.t("prompt.start_looking")
	elif starts.gone != "":
		note = UiData.t("prompt.start_gone").replace("{a}", UiStarts.label(starts.gone).to_lower())
	var about: String = UiStarts.about(str(tiles[focus - 1])) if focus >= 1 else ""
	if focus >= 1 and str(tiles[focus - 1]) == UiStarts.SURPRISE and _pile_town(_menu_cfg):
		about = UiData.t("prompt.start_about_surprise_town")
	return UiStartsSheet.plan(layout.vp, layout.s, dp, {"tiles": tiles, "states": states, "choice": starts.choice, "kinds": starts.kinds if starts.done else [], "focus": focus, "line": about, "note": note,
		"size": UiModes.size_label(str(_menu_cfg.get("planet_size", ""))) if sized else "", "device": _set_device, "style": str(opts["glyph_style"]), "safe": layout.safe})


## The nearest place a row or more up (d -1) or down (d 1) that the cursor can stand on, -1 with none that way.
func _starts_near(can: Array, from: int, d: int) -> int:
	var cols: int = UiStartsSheet.COLS
	var col: int = (from - 1) % cols
	var row: int = (from - 1) / cols + d
	while row >= 0 and row <= (starts.tiles().size() - 1) / cols:
		var best := -1
		for t in can:
			if (int(t) - 1) / cols == row and (best < 0 or absi((int(t) - 1) % cols - col) < absi((best - 1) % cols - col)):
				best = int(t)
		if best >= 0:
			return best
		row += d
	return -1


func _starts_size(d: int) -> void:
	_menu_cfg["planet_size"] = UiModes.size_step(str(_menu_cfg.get("planet_size", "")), d)
	_menu_invalidate()   # another planet: it is looked at again


func _starts_take(c: String) -> void:
	starts.pick(c)
	_starts_pick = c
	_starts_close()
	_menu_invalidate()


## The sheet's d-pad, keys and Enter: three tiles across under the size row; Up and Down wrap; Back leaves the choice as it was.
func _starts_action(act: String) -> void:
	if _starts_then.is_valid() and act != "back":
		return   # Start is on its way: a second press does not turn into a pick that drops it
	var lo: int = 0 if UiModes.size_row() else 1
	var can: Array = _starts_can()
	var f: int = clampi(_starts_focus, lo, starts.tiles().size())
	if f > 0 and not can.has(f):
		f = 1
	match act:
		"left", "right":
			var d: int = -1 if act == "left" else 1
			if f == 0:
				_starts_size(d)
				return
			f = int(can[posmod(can.find(f) + d, can.size())])
		"up":
			if f == 0:
				f = int(can.back())
			else:
				var above: int = _starts_near(can, f, -1)
				f = above if above >= 0 else (0 if lo == 0 else int(can.back()))
		"down":
			if f == 0:
				var at: int = starts.tiles().find(starts.choice) + 1
				f = at if can.has(at) else 1
			else:
				var below: int = _starts_near(can, f, 1)
				f = below if below >= 0 else (0 if lo == 0 else 1)
		"accept":
			if f == 0:
				_starts_size(1)
			else:
				_starts_take(str(starts.tiles()[f - 1]))
			return
		"back":
			_starts_close()
			return
	_starts_focus = f
	_l_notice.invalidate()


func _starts_press(h: Dictionary) -> void:
	if h.is_empty() or (_starts_then.is_valid() and str(h["id"]) != "back"):
		return
	AudioVoices.ui("back" if str(h["id"]) == "back" else "confirm")
	match str(h["id"]):
		"size":
			_starts_focus = 0
			_starts_size(int(h["value"]))
		"tile":
			_starts_take(str(h["part"]))
		"back":
			_starts_close()
		"pick":
			var lit: String = _starts_lit()
			if lit != "":
				_starts_take(lit)


# --- The start menu (docs/ui/start-menu.md) ---------------------------------------------------------------------------------------------

var _pads_test: int = -1   # a check's own count of connected pads (-1: ask the engine)


func _pads_connected() -> int:
	return _pads_test if _pads_test >= 0 else Input.get_connected_joypads().size()


## The choices as the menu shows them: what was saved, else the defaults (one player, a controller if one is plugged in, Intros on, Reduce flashing ON, the rest as the options are).
func _menu_load() -> void:
	var saved = UiPrefs.get_value("menu", {})
	var s: Dictionary = saved if saved is Dictionary else {}
	var pads: int = _pads_connected()
	_menu_cfg = {
		"players": clampi(int(s.get("players", 1)), 1, 2),
		"net_mode": "duel" if str(UiPrefs.get_value("host_match", "")) == "duel" else "pile_on",   # the host's last "Match"
		"p1": str(s.get("p1", "pad" if pads > 0 else "kb")),
		"p2": str(s.get("p2", "pad" if pads > 1 else "kb")),
		"intros": bool(s.get("intros", true)),
		"reduce_flashing": true if UiData.rf_locked() else (bool(s["reduce_flashing"]) if s.has("reduce_flashing") else true),
		# These boxes are the Settings screen's own options, so they show what is set now (not what the menu last saved): else Start would put back what the player has since changed there.
		"shake": float(opts["camera_shake"]) > 0.0,
		"edge_captions": bool(opts["edge_captions"]),
		"captions": bool(opts["captions"]),
		"guide": str(opts["control_hints"]) != "off",
		"ai_level": UiMenu.level_of(s.get("ai_level", UiMenu.DEFAULT_LEVEL)),
	}
	for k in ["p1", "p2"]:
		if not ["kb", "pad"].has(str(_menu_cfg[k])):
			_menu_cfg[k] = "kb"
	if UiData.feature("menu_modes"):
		var pair: Array = UiModes.default_pair()
		_menu_cfg["p1_fighter"] = UiModes.fighter_of(s.get("p1_fighter", pair[0]), 0)
		_menu_cfg["p2_fighter"] = UiModes.fighter_of(s.get("p2_fighter", pair[1]), 1)
		_menu_cfg["mode"] = str(s.get("mode", ""))
		if not UiModes.sizes().is_empty():
			_menu_cfg["planet_size"] = UiModes.size_of(s.get("planet_size", UiModes.size_default()))
		_menu_fix_pair()
	_menu_cfg["waves"] = UiData.waves_of(s.get("waves", UiData.WAVES_DEFAULT))   # the host's count, or this player's own run's
	_menu_cfg["pace"] = UiData.pace_of(s.get("pace", ""))   # the pack's attack speed, remembered the same way
	var kept: String = str(s.get("ground", ""))
	starts.pick(_starts_pick if _starts_pick != "" else UiStarts.SURPRISE)   # a kind is this sitting's alone: another planet may not have it
	_starts_sync()


## The Enemy attacks row goes round its choices.
func _menu_pace_step(d: int) -> void:
	var list: Array = UiData.paces()
	_menu_cfg["pace"] = list[posmod(list.find(UiData.pace_of(_menu_cfg.get("pace", ""))) + d, list.size())]


## The Waves row goes round 1 to 12.
func _menu_waves_step(d: int) -> void:
	_menu_cfg["waves"] = posmod(UiData.waves_of(_menu_cfg.get("waves")) - 1 + d, UiData.WAVES_MAX) + 1


## Two players may not pick the same fighter until the two can be told apart on screen (modes.json mirror_pick): the second one moves on to the next.
func _menu_fix_pair() -> void:
	if UiModes.mirror_ok() or not _menu_cfg.has("p1_fighter"):
		return
	if str(_menu_cfg["p1_fighter"]) == str(_menu_cfg["p2_fighter"]):
		_menu_cfg["p2_fighter"] = UiModes.fighter_step(str(_menu_cfg["p2_fighter"]), 1, true)


## Open the start menu: at boot, and from the pause menu's Main menu or the match-over card. It holds the match like the gate (nothing of it is shown) and Start hands the
## choices to the host through `menu_started`. `mid_match` adds a Back button that returns to the match.
func show_start_menu(mid_match: bool = false) -> void:
	if _notice_open:
		return
	_menu_from = 0
	AudioVoices.music_screen("menu")   # the menu's loop, mid-match too (docs/audio/music-system.md); silent while the music is off
	if not lan.in_match:
		_lan_lock(false)
	_menu_load()
	if not lan.in_match:
		lan.card = ""
	_menu_kind = true
	_menu_mid = mid_match
	_starts_open = false
	_starts_then = Callable()
	_menu_focus = 0
	_menu_page = UiMenu.PAGE_MODES if _menu_modes_on() else ""
	# With a controller plugged in the menu opens with its button hints, else the keys'; the first visit to the list of modes (only) says a controller feels best, unless one is plugged in.
	_set_device = "pad" if _pads_connected() > 0 else "kbd"
	_menu_tip = false
	if _menu_page == UiMenu.PAGE_MODES and not bool(UiPrefs.get_value("pad_tip_seen", false)):
		_menu_tip = _pads_connected() == 0
		UiPrefs.set_value("pad_tip_seen", true)
	_menu_version = _version_line(false)
	_menu_t0 = _ut
	_menu_seen = 0
	_menu_prev = -1
	_menu_bar_t0 = -99.0
	show_photo_notice(true)
	_menu_tell()


func is_start_menu_open() -> bool:
	return _notice_open and _menu_kind


## --- The menus, for a tool (docs/ui/menu-hook.md): where the player is, a press of one item and a press of Back, so a check needs none of the private names. Reading changes nothing. A press does
## what the player's press on that item does, its sound included. Nothing here draws, saves or reaches the sim.

## {open, page, card, rows, focus}. page is the page up ("" for the single card), card the network card when page is "lan". Closed (no menu, or settings or a loading screen over it): all empty.
func menu_where() -> Dictionary:
	var up: bool = _menu_drivable()
	var page: String = _menu_form() if up else ""
	var rows: Array = _menu_rows().duplicate() if up else []
	return {"open": up, "page": page, "card": str(lan.card) if page == "lan" else "", "rows": rows,
		"focus": str(rows[clampi(_menu_focus, 0, rows.size() - 1)]) if not rows.is_empty() else ""}


## Press the item with this id (one of menu_where().rows). False, and nothing happens, if the menu is not up or has no such item.
func menu_pick(id: String) -> bool:
	if not _menu_drivable():
		return false
	var at: int = _menu_rows().find(id)
	if at < 0:
		return false
	_menu_focus = at
	menu_action("accept")
	return true


## Press Back: one page or card out, as the player's Back does from there. False if the menu is not up.
func menu_back() -> bool:
	if not _menu_drivable():
		return false
	menu_action("back")
	return true


func _menu_drivable() -> bool:
	return is_start_menu_open() and not _set_open and not is_loading()


func menu_config() -> Dictionary:
	return _menu_cfg.duplicate()


## "Not now" goes back to the holding page (Tools' URL, data prompt.menu_holding_url; the browser's back when it is empty). Only on the web, and only on the first screen.
func _menu_not_now_allowed() -> bool:
	return OS.has_feature("web") and not _menu_mid


func _menu_not_now() -> void:
	var url: String = UiData.t("prompt.menu_holding_url")
	if url == "prompt.menu_holding_url":
		url = ""
	menu_not_now.emit(url)
	if OS.has_feature("web"):
		if url != "":
			JavaScriptBridge.eval("window.location.href = " + JSON.stringify(url) + ";", true)
		else:
			JavaScriptBridge.eval("if (window.history.length > 1) { window.history.back(); } else { window.location.href = '/'; }", true)


func menu_plan() -> Dictionary:
	var missing: bool = _pads_connected() == 0 and (str(_menu_cfg.get("p1", "kb")) == "pad" or (int(_menu_cfg.get("players", 1)) == 2 and str(_menu_cfg.get("p2", "kb")) == "pad"))
	if _menu_focus != _menu_seen:   # the Rail's lit bar slides from the row it left (UI state only)
		_menu_prev = _menu_seen
		_menu_seen = _menu_focus
		_menu_bar_t0 = _ut
	if _menu_page == "lan":
		var ids: Array = lan.row_ids()
		return UiLan.plan(layout.vp, layout.s, dp, {"view": lan.view(), "focus_id": str(ids[clampi(_menu_focus, 0, ids.size() - 1)]) if not ids.is_empty() else "", "device": _set_device, "style": str(opts["glyph_style"]), "since": _ut - _menu_t0, "reduced": bool(opts["reduced_motion"]), "version": _menu_version, "own": hub.models[0].aura if not hub.models.is_empty() else Color(0.56, 0.84, 1.0), "real_preview": aura_preview_real()})
	var p: Dictionary = UiMenu.plan(layout.vp, layout.s, dp, bool(opts["touch_ui"]), {"from": _menu_from, "tip": UiData.t("prompt.pad_tip") if (_menu_tip and _menu_page == UiMenu.PAGE_MODES and _pads_connected() == 0) else "", "ai_line": UiData.t("prompt.ai_line"), "focus": _menu_focus, "cfg": _menu_cfg, "mid_match": _menu_mid, "safe": layout.safe, "pad_missing": missing, "not_now": _menu_not_now_allowed(), "device": _set_device, "style": str(opts["glyph_style"]), "since": _ut - _menu_t0, "prev": _menu_prev, "bar_since": _ut - _menu_bar_t0, "reduced": bool(opts["reduced_motion"]), "page": _menu_form(), "version": _menu_version, "join_line": _menu_join_line() if str(_menu_cfg.get("mode", "")) == "horde" else ""})
	_menu_from = int(p.get("from", _menu_from))   # where a scrolled list stands (UI state only)
	return p


## The page as the screen shows it now. A screen can stop being the Rail's while the menu is open (a touch, a narrower window); the list of modes and the setup have no card form, so the single card is drawn,
## and its rows are the ones the keys and the pad walk. The page itself is kept: a screen that is the Rail's again shows it again.
func _menu_form() -> String:
	if (_menu_page == UiMenu.PAGE_MODES or _menu_page == UiMenu.PAGE_SETUP) and not UiRail.start_usable(layout.vp, bool(opts["touch_ui"])):
		return ""
	return _menu_page


func _menu_rows() -> Array:
	var page: String = _menu_form()
	if page == "lan":
		return lan.row_ids()
	if page != "":
		return UiMenu.rows_page(page, _menu_cfg, _menu_mid, _menu_not_now_allowed())
	return UiMenu.rows(_menu_cfg, _menu_mid, _menu_not_now_allowed())


## The host's Escape (a keyboard's only way to close the game): with the A1 menus it asks first, wherever the player is (the start menu's own question, on either of its forms, the pause menu's question over a match); with them off it closes as it always did.
func request_quit() -> void:
	if not UiData.feature("menu_modes"):
		quit_requested.emit()
		return
	if _notice_open and _menu_kind and _starts_open:
		_starts_close()
		return
	if _notice_open and _menu_kind and _menu_page == "lan":
		_lan_back()
		return
	if _notice_open and _menu_kind and (_menu_page != "" or UiPause.quit_listed()):
		_menu_go(UiMenu.PAGE_QUIT, 1)
		return
	if _pm_open:
		_pm_confirm = false
		_pm_quit = true
		_pm_focus = 1
		_l_pmenu.invalidate()
		return
	if _notice_open or _howto_open or _fb_open or _set_open or _rm_open or _turn_open:
		return   # another card has the screen: its own Back closes it, Escape is not a way past it
	show_pause_menu()
	_pm_quit = true
	_pm_focus = 1
	_l_pmenu.invalidate()


## Whether the start menu is the A1 one (a list of modes, then the setup): the switch is on and the screen is one the Rail lays out.
func _menu_modes_on() -> bool:
	if not (UiData.feature("menu_modes") and UiRail.start_usable(layout.vp, bool(opts["touch_ui"]))):
		return false
	# Both pages must fit this screen (they have no card to fall back to): else the single card stays.
	var st := {"cfg": _menu_cfg, "mid_match": _menu_mid, "not_now": _menu_not_now_allowed(), "focus": 0, "safe": Rect2(), "version": _version_line(false)}
	for pg in [UiMenu.PAGE_MODES, UiMenu.PAGE_SETUP]:
		st["page"] = pg
		var pl: Dictionary = UiMenu.rail_list_plan(layout.vp, layout.s, dp, st) if pg == UiMenu.PAGE_MODES else UiMenu.rail_plan(layout.vp, layout.s, dp, st)
		if not bool(pl["fits"]):
			return false
	return true


## "Version <the build's commit>" from the host's report context, or "" when it has none.
func _version_line(with_build: bool = false) -> String:
	return UiFeedback.version_line(with_build)


## Go to a page of the start menu with the lit row at `focus`; the lit bar does not slide across the change.
func _menu_go(page: String, focus: int) -> void:
	if page != UiMenu.PAGE_MODES:
		_menu_tip = false   # the line is for the first visit: once the player goes on, it does not come back
	_menu_page = page
	_menu_pad_in_hand()
	_starts_open = false
	_starts_then = Callable()
	_menu_page_t0 = _ut
	_menu_focus = focus
	_menu_from = 0
	_menu_seen = focus
	_menu_prev = -1
	_menu_bar_t0 = -99.0
	_menu_invalidate()


## The testers' package opens the setup page with the focus on I understand, start (first-five-minutes item 6; Legal RL-410): the page's notice is on screen in full from its first frame, and a Start press takes
## effect only once the page has been up START_GUARD seconds. Back and B still leave in one press. Without the package the focus starts on the first row, as it always has.
func _menu_arrive_start() -> void:
	if not UiData.feature("testers_package") or str(_menu_cfg.get("mode", "")).begins_with("lan"):
		return
	var at: int = _menu_rows().find("start")
	if at >= 0:
		_menu_focus = at
		_menu_seen = at


func _menu_fighter_step(row: String, d: int) -> void:
	var slot: int = 0 if row == "f1" else 1
	var pair: Array = UiModes.pair_step([str(_menu_cfg.get("p1_fighter", "")), str(_menu_cfg.get("p2_fighter", ""))], slot, d)
	_menu_cfg["p1_fighter"] = str(pair[0])
	_menu_cfg["p2_fighter"] = str(pair[1])


## What a press, Enter or A does on a row of the A1 pages.
func _menu_activate(row: String) -> void:
	if _menu_page == "lan":
		_lan_activate(row)
		return
	if row == "lan" and UiModes.ready("lan") and lan_link != null:
		_lan_open()
		return
	if row == "online" and UiModes.ready("online") and lan_link != null:
		_lan_open(true)
		return
	if _menu_page == UiMenu.PAGE_SETUP and str(_menu_cfg.get("mode", "")).begins_with("lan"):
		if row == "start":
			_lan_start()
			return
		if row == "back":
			_lan_back()
			return
	if row == "skid_practice" and UiModes.ready(row):
		_menu_practice()   # no setup page: its one choice is the device in the player's hands
		return
	if not UiModes.mode(row).is_empty():
		if UiModes.ready(row):
			if not (row == "horde" and str(_menu_cfg.get("mode", "")) == "horde"):   # Pile-On has its own players row: picked again, it keeps what was chosen
				_menu_cfg["players"] = UiModes.players(row)
			_menu_cfg["mode"] = row
			_menu_fix_pair()
			_menu_go(UiMenu.PAGE_SETUP, 0)
			_menu_arrive_start()
		return   # a mode that is not built yet says so in its card and cannot be started
	match row:
		"quit":
			_menu_go(UiMenu.PAGE_QUIT, 1)   # Stay is where the focus starts: the game is not closed by a stray Enter
		"quit_no":
			# Back to the form the question was asked from: the list of modes, or the single screen where there is no list.
			if _menu_modes_on():
				_menu_go(UiMenu.PAGE_MODES, maxi(UiMenu.rows_page(UiMenu.PAGE_MODES, _menu_cfg, _menu_mid, _menu_not_now_allowed()).find("quit"), 0))
			else:
				_menu_go("", maxi(UiMenu.rows(_menu_cfg, _menu_mid, _menu_not_now_allowed()).find("quit"), 0))
		"quit_yes":
			_lan_leave()
			quit_requested.emit()
		"back":
			if _menu_page == UiMenu.PAGE_SETUP:
				_menu_go(UiMenu.PAGE_MODES, maxi(UiMenu.rows_page(UiMenu.PAGE_MODES, _menu_cfg, _menu_mid, _menu_not_now_allowed()).find(str(_menu_cfg.get("mode", ""))), 0))
			else:
				hide_photo_notice(false)
		"not_now":
			_menu_not_now()
		"start":
			if UiData.feature("testers_package") and _ut - _menu_page_t0 < START_GUARD:
				return   # a Start press in the first second of the page does nothing: the press that chose the mode cannot start it
			_menu_start()
		"players":
			_menu_cfg["players"] = 2 if int(_menu_cfg.get("players", 1)) == 1 else 1
		"net_mode":
			_menu_cfg["net_mode"] = "duel" if str(_menu_cfg.get("net_mode", "pile_on")) == "pile_on" else "pile_on"
		"p1", "p2":
			_menu_cfg[row] = "pad" if str(_menu_cfg.get(row, "kb")) == "kb" else "kb"
		"ai":
			_menu_cfg["ai_level"] = UiMenu.level_step(str(_menu_cfg.get("ai_level", UiMenu.DEFAULT_LEVEL)), 1, true)
		"f1", "f2":
			_menu_fighter_step(row, 1)
		"psize":
			if _menu_cfg.has("ground"):
				_starts_show()
				return
			_menu_cfg["planet_size"] = UiModes.size_step(str(_menu_cfg.get("planet_size", "")), 1)
		"waves":
			_menu_waves_step(1)
		"pace":
			_menu_pace_step(1)
		_:
			if UiMenu.CHECKS.has(row):
				_menu_cfg[row] = not bool(_menu_cfg.get(row, true))
	if _notice_open and _menu_kind:
		_menu_invalidate()


## The A1 pages' d-pad, keys and Enter: Up and Down wrap at both ends, Left and Right change only the lit row's own value, Back goes up a page.
func _menu_page_action(act: String, row: String, rows: Array) -> void:
	if _menu_page == "lan":
		var on_slot: bool = row.begins_with("slot")
		if on_slot and (act == "up" or act == "down"):
			lan.slot = int(row.trim_prefix("slot"))
			lan.step_letter(1 if act == "up" else -1)
		elif act == "up" or act == "left":
			_menu_focus = UiMenu.moved(_menu_focus, -1, rows.size(), true)
		elif act == "down" or act == "right":
			_menu_focus = UiMenu.moved(_menu_focus, 1, rows.size(), true)
		elif act == "accept":
			_lan_activate(row)
			return
		elif act == "back":
			_lan_back()
			return
		_menu_invalidate()
		return
	if act == "back" and _menu_page == UiMenu.PAGE_SETUP and str(_menu_cfg.get("mode", "")).begins_with("lan"):
		_lan_back()
		return
	match act:
		"up":
			_menu_focus = UiMenu.moved(_menu_focus, -1, rows.size(), true)
		"down":
			_menu_focus = UiMenu.moved(_menu_focus, 1, rows.size(), true)
		"left", "right":
			var d: int = -1 if act == "left" else 1
			if row == "players":
				_menu_cfg["players"] = 1 if d < 0 else 2
			elif row == "p1" or row == "p2":
				_menu_cfg[row] = "kb" if d < 0 else "pad"
			elif row == "net_mode":
				_menu_cfg[row] = "pile_on" if d < 0 else "duel"
			elif row == "ai":
				_menu_cfg["ai_level"] = UiMenu.level_step(str(_menu_cfg.get("ai_level", UiMenu.DEFAULT_LEVEL)), d, false)
			elif row == "f1" or row == "f2":
				_menu_fighter_step(row, d)
			elif row == "psize":
				_menu_cfg["planet_size"] = UiModes.size_step(str(_menu_cfg.get("planet_size", "")), d)
			elif row == "waves":
				_menu_waves_step(d)
			elif row == "pace":
				_menu_pace_step(d)
			elif UiMenu.CHECKS.has(row):
				_menu_cfg[row] = not bool(_menu_cfg.get(row, true))
		"accept":
			_menu_activate(row)
			return
		"back":
			match _menu_page:
				UiMenu.PAGE_SETUP:
					_menu_activate("back")
				UiMenu.PAGE_QUIT:
					_menu_activate("quit_no")
				_:
					if _menu_mid:
						hide_photo_notice(false)
					elif _menu_not_now_allowed():
						_menu_not_now()
			return
	_menu_invalidate()


func _menu_invalidate() -> void:
	_starts_sync()
	_menu_focus = clampi(_menu_focus, 0, _menu_rows().size() - 1)
	_l_notice.invalidate()
	_menu_tell()


## One of "up", "down", "left", "right", "accept", "back".
func menu_action(act: String) -> void:
	if not (_notice_open and _menu_kind):
		return
	AudioVoices.ui("confirm" if act == "accept" else ("back" if act == "back" else "move"))   # the menus' sounds (Audio's call lines, docs/audio/friends-sound.md); silent until there is audio
	if _starts_open:
		_starts_action(act)
		return
	var rows: Array = _menu_rows()
	_menu_focus = clampi(_menu_focus, 0, rows.size() - 1)
	var row: String = str(rows[_menu_focus])
	if _menu_form() != "":
		_menu_page_action(act, row, rows)
		return
	match act:
		"up":
			_menu_focus = UiMenu.moved(_menu_focus, -1, rows.size(), true)   # the start menu wraps at both ends (A-UI-06)
		"down":
			_menu_focus = UiMenu.moved(_menu_focus, 1, rows.size(), true)
		"left", "right":
			var d: int = -1 if act == "left" else 1
			if row == "players":
				_menu_cfg["players"] = 1 if d < 0 else 2
			elif row == "p1" or row == "p2":
				_menu_cfg[row] = "kb" if d < 0 else "pad"
			elif row == "net_mode":
				_menu_cfg[row] = "pile_on" if d < 0 else "duel"
			elif row == "ai":
				_menu_cfg["ai_level"] = UiMenu.level_step(str(_menu_cfg.get("ai_level", UiMenu.DEFAULT_LEVEL)), d, false)
			elif UiMenu.CHECKS.has(row):
				_menu_cfg[row] = not bool(_menu_cfg.get(row, true))
		"accept":
			if row == "players":
				_menu_cfg["players"] = 2 if int(_menu_cfg.get("players", 1)) == 1 else 1
			elif row == "p1" or row == "p2":
				_menu_cfg[row] = "pad" if str(_menu_cfg.get(row, "kb")) == "kb" else "kb"
			elif row == "net_mode":
				_menu_cfg[row] = "duel" if str(_menu_cfg.get(row, "pile_on")) == "pile_on" else "pile_on"
			elif row == "ai":
				_menu_cfg["ai_level"] = UiMenu.level_step(str(_menu_cfg.get("ai_level", UiMenu.DEFAULT_LEVEL)), 1, true)
			elif UiMenu.CHECKS.has(row):
				_menu_cfg[row] = not bool(_menu_cfg.get(row, true))
			elif row == "start":
				_menu_start()
				return
			elif row == "back":
				hide_photo_notice(false)
				return
			elif row == "not_now":
				_menu_not_now()
				return
			elif row == "quit":
				_menu_go(UiMenu.PAGE_QUIT, 1)   # it asks, with Stay lit
				return
		"back":
			if _menu_mid:
				hide_photo_notice(false)
				return
	_menu_invalidate()


## The mouse wheel over a start page that scrolls: the lit row moves one, and the list with it. It stops at the ends.
func _menu_wheel(d: int) -> void:
	if _menu_form() == "" or not bool(menu_plan().get("scroll", false)):
		return
	_menu_focus = clampi(_menu_focus + d, 0, maxi(_menu_rows().size() - 1, 0))
	_menu_invalidate()


func _menu_press(h: Dictionary) -> void:
	var row: String = str(h.get("row", ""))
	if str(h.get("kind", "")) == "more":   # a scrolled page's mark: the row just past that edge is lit, and comes into view
		AudioVoices.ui("move")
		_menu_focus = clampi(int(h["value"]), 0, maxi(_menu_rows().size() - 1, 0))
		_menu_invalidate()
		return
	AudioVoices.ui("back" if row == "back" else "confirm")
	if _menu_form() != "":
		var prs: Array = _menu_rows()
		if prs.has(row):
			_menu_focus = prs.find(row)
		match str(h.get("kind", "")):
			"cycle":
				if row == "waves":
					_menu_waves_step(int(h["value"]))
				elif row == "pace":
					_menu_pace_step(int(h["value"]))
				elif row == "psize":
					_menu_cfg["planet_size"] = UiModes.size_step(str(_menu_cfg.get("planet_size", "")), int(h["value"]))
				else:
					_menu_fighter_step(row, int(h["value"]))
				_menu_invalidate()
			"radio":
				if row == "players":
					_menu_cfg["players"] = int(h["value"])
				elif row == "ai":
					_menu_cfg["ai_level"] = UiMenu.level_of(str(h["value"]))
				else:
					_menu_cfg[row] = str(h["value"])
				_menu_invalidate()
			_:
				_menu_activate(row)
		return
	match str(h.get("kind", "")):
		"radio":
			if row == "players":
				_menu_cfg["players"] = int(h["value"])
			elif row == "ai":
				_menu_cfg["ai_level"] = UiMenu.level_of(str(h["value"]))
			else:
				_menu_cfg[row] = str(h["value"])
		"check":
			_menu_cfg[row] = not bool(_menu_cfg.get(row, true))
		"button":
			if row == "start":
				_menu_start()
				return
			if row == "back":
				hide_photo_notice(false)
				return
			if row == "not_now":
				_menu_not_now()
				return
			if row == "quit":
				_menu_go(UiMenu.PAGE_QUIT, 1)
				return
	var rows: Array = _menu_rows()
	if rows.has(row):
		_menu_focus = rows.find(row)
	_menu_invalidate()


## Play again keeps whoever is playing (GB-026). The menu's saved choices can be short of it: a second player may have joined during the match, and Pile-On's setup page has no players row. So the number of players is
## read from the two seats as they stand, with each one's controller or keyboard, and `keep_devices` asks the host to leave each on the device they hold. The saved choices are not changed.
func _keep_players(cfg: Dictionary) -> void:
	if hub.models.size() < 2 or (hub.models.size() > 2 and hub.horde.is_empty()) or (hub.models[0] as UiFighterModel).ai:
		return
	var two: bool = not (hub.models[1] as UiFighterModel).ai
	cfg["players"] = 2 if two else 1
	cfg["keep_devices"] = true
	for s in range(2 if two else 1):
		var dev: String = str((hub.models[s] as UiFighterModel).device)
		if dev != "" and dev != "touch":   # (unknown, or a touch screen: the saved choice stands)
			cfg["p1" if s == 0 else "p2"] = "kb" if dev == "kbd" else "pad"


## The menu's boxes take effect (Settings' own options). Returns the choices as applied.
func _menu_apply_boxes() -> Dictionary:
	var cfg: Dictionary = _menu_cfg.duplicate()
	if UiData.rf_locked():
		cfg["reduce_flashing"] = true   # locked on (Legal's addendum 10): the box is not offered, and nothing saved or sent can say Off
	if not UiData.rf_net_lock:   # network play's lock is not the player's choice: it is not saved
		settings_set("reduce_flashing", bool(cfg["reduce_flashing"]))
	var shake_now: float = float(opts["camera_shake"])
	settings_set("camera_shake", (shake_now if shake_now > 0.0 else 2.0) if bool(cfg["shake"]) else 0.0)
	settings_set("edge_captions", bool(cfg["edge_captions"]))
	settings_set("captions", bool(cfg["captions"]))
	var hints_now: String = str(opts["control_hints"])
	settings_set("control_hints", (hints_now if hints_now != "off" else "auto") if bool(cfg["guide"]) else "off")   # the box is on or off: a player's "always" stays
	return cfg


## Start: the checkboxes take effect and are remembered, the choices are filed in the prefs, the host is told, and the menu goes (the match is released by the hold's end).
func _menu_start() -> void:
	if UiData.feature("versus_flow") and int(_menu_cfg.get("players", 1)) == 2 and str(_menu_cfg.get("p2", "kb")) == "pad" and _pads_connected() < (2 if str(_menu_cfg.get("p1", "kb")) == "pad" else 1):
		_menu_cfg["players"] = 1   # Player 2 chose a controller there is none for: the page starts against the computer, never with a body standing still
	if UiData.feature("versus_flow") and _menu_via_pad and int(_menu_cfg.get("players", 1)) == 1 and str(_menu_cfg.get("p1", "kb")) == "kb" and _pads_connected() > 0:
		_menu_cfg["p1"] = "pad"   # Start was pressed on a pad with Player 1 still on the keyboard (a saved choice): the person is on the pad, and slot 1 must not be left to nobody
	_menu_fix_pair()
	if _starts_must_wait(_menu_start):
		return
	var cfg: Dictionary = _menu_apply_boxes()
	UiPrefs.set_value("menu", cfg)
	_starts_into(cfg)
	_menu_last_cfg = cfg.duplicate()
	_over_shown = false
	_over_t = 0.0
	menu_started.emit(cfg)
	mark_match_played()   # after the host has read the flag: this was the first match
	hide_photo_notice(false)


## The practice thrower's row: the match starts from the list, on the device that pressed it. The saved menu choices stay as they were, and this is not the first match (the full list and the
## how-to are still to come). "New match" from the pause card plays it again.
func _menu_practice() -> void:
	var cfg: Dictionary = _menu_apply_boxes()
	cfg["mode"] = "skid_practice"
	cfg["players"] = 1
	cfg["p1"] = "pad" if _menu_via_pad and _pads_connected() > 0 else ("kb" if not _menu_via_pad else str(cfg.get("p1", "kb")))
	for k in ["ground", "planet", "planetGen", "touch", "arena", "start_kind"]:
		cfg.erase(k)   # the thrower brings its own ground
	_menu_last_cfg = cfg.duplicate()
	_over_shown = false
	_over_t = 0.0
	menu_started.emit(cfg)
	hide_photo_notice(false)


var _menu_via_pad := false   # the last press in the start menu came from a pad (a key clears it)
var _full_spent: Array = [false, false]
var _menu_tip := false       # this visit to the list of modes shows the one line "a controller feels best" (the first visit only, remembered; never with a controller plugged in)


## The start menu's button hints name the device last used (as the pause menu's and Settings' already do).
func _menu_hint_device(d: String) -> void:
	if _set_device != d:
		_set_device = d
		if d == "pad":
			_menu_pad_in_hand()   # a pad picked up on the setup page (once: the player can still set the row back with it)
		_menu_invalidate()


## A pad was the last thing pressed and the setup page would name the keyboard for the only player: it names the controller, as Start would move them to it (_menu_start).
func _menu_pad_in_hand() -> void:
	if _menu_page == UiMenu.PAGE_SETUP and UiData.feature("versus_flow") and _menu_via_pad and int(_menu_cfg.get("players", 1)) == 1 and str(_menu_cfg.get("p1", "kb")) == "kb" and _pads_connected() > 0:
		_menu_cfg["p1"] = "pad"


func _menu_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and _menu_page == "lan" and (lan.card == "onpaste" or lan.card == "onhost") and event.keycode == KEY_V and (event.ctrl_pressed or event.meta_pressed):
		_lan_paste()   # Ctrl+V, Command+V on a Mac
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and _menu_page == "lan" and lan.card == "code" and event.unicode > 0 and lan.type_letter(char(event.unicode)):
		_menu_focus = lan.slot   # (A, D and W are letters of codes: typing comes before the menu's keys here; the arrows still move)
		_menu_invalidate()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey:
		if event.pressed and not event.echo:
			_menu_via_pad = false
			_menu_hint_device("kbd")
			match event.keycode:
				KEY_UP, KEY_W:
					menu_action("up")
				KEY_DOWN, KEY_S, KEY_TAB:
					menu_action("down")
				KEY_LEFT, KEY_A:
					menu_action("left")
				KEY_RIGHT, KEY_D:
					menu_action("right")
				KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
					menu_action("accept")
				KEY_ESCAPE:
					menu_action("back")
	elif event is InputEventJoypadButton:
		if event.pressed:
			_menu_via_pad = true
			_menu_hint_device("pad")   # the button hints follow the device last used (a stick push arrives here as the d-pad)
			match event.button_index:
				JOY_BUTTON_DPAD_UP:
					menu_action("up")   # wraps like Down does (A-UI-06): Up from the top is the last row, Down from the last is the first
				JOY_BUTTON_DPAD_DOWN:
					menu_action("down")
				JOY_BUTTON_DPAD_LEFT:
					menu_action("left")
				JOY_BUTTON_DPAD_RIGHT:
					menu_action("right")
				JOY_BUTTON_A:
					menu_action("accept")
				JOY_BUTTON_B, JOY_BUTTON_START:
					menu_action("back")
	elif event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			if _starts_open:
				_starts_press(UiStartsSheet.hit(starts_plan(), event.position))
			else:
				var h: Dictionary = UiMenu.hit(menu_plan(), event.position)
				if not h.is_empty():
					_menu_press(h)
		elif event.pressed and not _starts_open and (event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN):
			_menu_wheel(-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
	get_viewport().set_input_as_handled()


# --- Play over a network (docs/ui/lan-cards.md; UiLanFlow holds what the cards say, UiLan draws them) ---------------------------------------

## The link's state changed (the host passes NetLan.onNetState here): the card, line or match-over state that goes with it.
var _lan_gone_down: bool = false  # this player was down when the friend went: the run is over


func net_state(d: Dictionary) -> void:
	if str(d.get("state", "")) == "gone":
		_lan_gone_down = bool(d.get("down", false))
	if lan_link == null:
		return
	var was_card: String = lan.card
	var was_line: String = lan.line
	var st: String = str(d.get("state", ""))
	var lit: String = _pm_lit()
	var quiet_was: bool = lan.quiet
	var show: bool = lan.take(d)
	if lan.quiet != quiet_was:
		_l_pmenu.invalidate()
	if st == "starting" and lan.in_match:
		_lan_lock(true)
		# The match is on: the menus go (a rematch closes the match-over card), and the tags and lines start clean.
		if _pm_open:
			_pm_close("again")
		if _notice_open and _menu_kind:
			_menu_page = ""
			hide_photo_notice(false)
		_over_shown = false
		_over_t = 0.0
		if UiData.feature("rematch_card") and lan_link.has_method("swapped") and bool(lan_link.swapped()):
			_card_swap_at = _ut + 2.0   # once the match is built and on the screen
	elif show:
		_lan_show(was_card)
	if lan.in_match:
		_lan_line(was_line)
		if _pm_open:
			_pm_relight(lit)
			_l_pmenu.invalidate()


## Put the card the flow is on onto the screen: the setup page for the joining PC's warning, the Rail's network card otherwise.
func _lan_show(was_card: String) -> void:
	if not (_notice_open and _menu_kind):
		var keep: String = lan.card
		if _pm_open:
			_pm_close("menu")
		show_start_menu(false)
		lan.card = keep
		was_card = ""
	_lan_lock(true)
	if lan.card == "warning":
		if not (_menu_page == UiMenu.PAGE_SETUP and str(_menu_cfg.get("mode", "")) == "lan_join"):
			_menu_cfg["mode"] = "lan_join"
			_menu_cfg["players"] = 1
			_menu_cfg["p1_fighter"] = UiModes.fighter_of(lan.match_info.get("you", ""), 1)
			_menu_cfg["p2_fighter"] = UiModes.fighter_of(lan.match_info.get("friend", ""), 0)
			if str(lan.match_info.get("planet_size", "")) != "":
				_menu_cfg["planet_size"] = str(lan.match_info.get("planet_size", ""))
			_menu_cfg["join_waves"] = UiData.waves_of(lan.match_info["waves"]) if lan.match_info.has("waves") else 0
			_menu_cfg["join_pace"] = str(lan.match_info.get("pace", ""))
			if lan.match_info.has("level"):
				_menu_cfg["join_level"] = str(lan.match_info["level"])   # the host's level, for the card to say (start_level_mark)
			else:
				_menu_cfg.erase("join_level")
			var join_from: String = str(lan.match_info.get("start", ""))
			_menu_cfg["join_start"] = "" if join_from == UiStarts.SURPRISE else join_from   # "surprise": they start by a town, so no ground is named
			_menu_cfg["join_mode"] = str(lan.match_info.get("mode", "pile_on"))   # the host's "Match"; a host that sends none plays Pile-On
			_menu_go(UiMenu.PAGE_SETUP, maxi(UiMenu.rows_page(UiMenu.PAGE_SETUP, _menu_cfg, false, false).find("start"), 0))   # the focus starts on I understand, start
		return
	if _menu_page != "lan" or was_card != lan.card:
		_menu_go("lan", 0)
	else:
		_menu_invalidate()


## Hold Reduce flashing on while network play is up, or give the player their own choice back (RL-362). Nothing is saved either way.
func _lan_lock(on: bool) -> void:
	if on == UiData.rf_net_lock:
		if on:
			_menu_cfg["reduce_flashing"] = true
		return
	if on:
		_lan_rf_before = bool(opts["reduce_flashing"])
		UiData.rf_net_lock = true
		set_option("reduce_flashing", true)
		_menu_cfg["reduce_flashing"] = true
	else:
		UiData.rf_net_lock = false
		set_option("reduce_flashing", true if UiData.rf_locked() else _lan_rf_before)
		if _menu_cfg.has("reduce_flashing"):
			_menu_cfg["reduce_flashing"] = bool(opts["reduce_flashing"])


## A on "Play over a network" or "Play online": Host or Join. Reduce flashing is held on either way.
func _lan_open(online: bool = false) -> void:
	_lan_lock(true)
	lan.reset()
	lan.online = online
	lan.card = "on0" if online else "n0"
	_menu_go("lan", 0)


func _lan_leave() -> void:
	if lan_link != null and (lan.in_match or lan.card != ""):
		lan_link.leave()
	lan.reset()
	_lan_lock(false)


func _lan_card(name: String) -> void:
	lan.card = name
	_menu_go("lan", 0)


## VFX's own preview of a look (docs/vfx/aura-choice.md): the real drawing, when the build has it. Without it the card draws UI's sketch.
var aura_preview_path: String = "res://render/vfx/look/aura_preview.gd"
var _aura_preview: Control = null
var _aura_shown = null


func aura_preview_real() -> bool:
	return ResourceLoader.exists(aura_preview_path)


## Every frame: the preview stands where the menu plan keeps room for it, and is hidden on every other screen.
func _aura_preview_step() -> void:
	var p: Dictionary = {}
	if _menu_kind and _notice_open and _menu_page == "lan" and not _set_open and not is_loading() and aura_preview_real():
		p = menu_plan()
	var r: Rect2 = p.get("preview", Rect2())
	if r.size.x <= 0.0:
		if _aura_preview != null:
			_aura_preview.visible = false
		return
	if _aura_preview == null:
		_aura_preview = load(aura_preview_path).new()
		_l_notice.add_child(_aura_preview)   # over the card the menu draws, and under every screen drawn over the menu
		_aura_shown = null
	_aura_preview.position = r.position + Vector2((1.0 - float(p.get("slide", 1.0))) * (layout.vp.x - (p["rail_rect"] as Rect2).size.x), 0.0)   # it slides in with the card
	_aura_preview.size = r.size
	_aura_preview.set("own_colour", p.get("own", Color.WHITE))
	_aura_preview.set("reduced_motion", bool(opts["reduced_motion"]))
	if _aura_shown != p["aura"]:
		_aura_shown = p["aura"]
		_aura_preview.call("show_choice", _aura_shown)
	_aura_preview.visible = true


## The aura this PC's player wears ({} is the fighter's own glow): Netcode sends it in the hello, the host hands it to VFX. One player to a PC.
func aura_of(slot: int = 0) -> Dictionary:
	return UiAura.mine() if slot == 0 and UiData.feature("aura_pick") else {}


var _aura_rng: RandomNumberGenerator = null


func _lan_activate(row: String) -> void:
	if lan_link == null or not lan.row_ids().has(row):
		return   # a greyed game cannot be picked
	if lan.card == "aura" and row != "back":
		if _aura_rng == null:
			_aura_rng = RandomNumberGenerator.new()
			_aura_rng.randomize()   # the screen's own, never the sim's
		if lan.aura_pick(row, _aura_rng):
			aura_changed.emit(UiAura.mine())
		_menu_focus = maxi(lan.row_ids().find(row), 0)   # the lit row stays lit when Back one step comes or goes
		_menu_invalidate()
		return
	if row == "aura":
		lan.aura_history = []
		lan.aura_replace = false
		_lan_card("aura")
		return
	if row.begins_with("slot"):
		var i: int = int(row.trim_prefix("slot"))
		if i < UiLanFlow.CODE_LEN - 1:
			lan.slot = i + 1
			_menu_focus = lan.slot
			_menu_invalidate()
		else:
			_lan_call(lan.typed_code())
		return
	if row.begins_with("game:"):
		_lan_call(row.trim_prefix("game:"))
		return
	match row:
		"host":
			_menu_cfg["mode"] = "lan"
			_menu_cfg["players"] = 1
			_menu_fix_pair()
			lan.card = ""
			_menu_go(UiMenu.PAGE_SETUP, 0)
		"join":
			if lan.online:
				lan.paste_line = ""
				_lan_card("onpaste")
				lan_link.find({"online": true})   # readies the paste box; nothing is made or sent until a paste
				return
			lan.games = []
			_lan_card("looking")
			lan_link.find()
		"copy":
			_clip_write(lan.code)   # the code on one line, to send in a private message; never to a log or a file
			lan.paste_line = UiLanFlow.word("online_copied")
			_menu_invalidate()
		"paste":
			_lan_paste()
		"type":
			lan.typed = [0, 0, 0, 0]
			lan.slot = 0
			_lan_card("code")
		"report":
			_lan_report()
		"cancel", "back", "menu":
			_lan_back()


## Call a game by its code. A code the link will not take (not one of the home network's) leaves the card as it is.
func _lan_call(code: String) -> void:
	if bool(lan_link.join(code)):
		lan.code = code
		_lan_card("calling")


## The clipboard, so a check can stand in for it.
var clip_read: Callable = Callable()
var clip_write: Callable = Callable()


func _clip_read() -> String:
	return str(clip_read.call()) if clip_read.is_valid() else DisplayServer.clipboard_get()


func _clip_write(text: String) -> void:
	if clip_write.is_valid():
		clip_write.call(text)
	else:
		DisplayServer.clipboard_set(text)


## Paste code, or Paste their reply: what is on the clipboard goes to the link, which says whether it is the code wanted here. A refusal leaves the card as it is, with a line saying why.
func _lan_paste() -> void:
	var text: String = _clip_read().strip_edges().left(1024)   # a code is never near this long: anything longer is not one
	if lan.card == "onhost" and UiLanFlow.same_code(text, lan.code):
		lan.paste_line = UiLanFlow.word("online_why_own")   # pressed before the friend's reply was copied
		_menu_invalidate()
		return
	var taken: bool = bool(lan_link.reply(text)) if lan.card == "onhost" else bool(lan_link.join(text))
	lan.paste_line = "" if taken else UiLanFlow.refusal(str(lan_link.paste_why()), lan.card == "onhost")
	_menu_invalidate()


## I understand, start: the host opens the game and waits; the joining PC says it has read the warning.
func _lan_start() -> void:
	if lan_link == null:
		return
	var joining: bool = str(_menu_cfg.get("mode", "")) == "lan_join"
	if not joining and _starts_must_wait(_lan_start):
		return
	var cfg: Dictionary = _menu_apply_boxes()
	cfg["intros"] = false   # a network match plays none (Netcode's setup)
	_starts_into(cfg)
	if joining:
		lan.building = false
		_lan_card("getting")
		lan_link.accept_warning()
	else:
		lan.code = ""
		# The host's "Match" is remembered under a key of its own: "menu" is written only at Start, and Tools' first-run script reads it as a match having started.
		UiPrefs.set_value("host_match", str(cfg.get("net_mode", "pile_on")))
		if lan.online:
			cfg["online"] = true
			lan.paste_line = ""
			_lan_card("onmaking")
		else:
			_lan_card("waiting")
		lan_link.host(cfg)


## Back, on a card or on the network's setup page: one step out, telling the link to stop where it was doing something.
func _lan_back() -> void:
	if _menu_page == UiMenu.PAGE_SETUP:
		if str(_menu_cfg.get("mode", "")) == "lan_join" and lan_link != null:
			lan_link.leave()
		_lan_open(lan.online)
		return
	match lan.card:
		"aura" when lan.aura_replace:
			lan.aura_replace = false   # Back out of choosing a slot first
			_menu_invalidate()
		"aura":
			lan.card = "on0" if lan.online else "n0"
			_menu_go("lan", maxi(lan.row_ids().find("aura"), 0))
		"n0", "on0":
			var from: String = "online" if lan.online else "lan"
			if lan.online and lan_link != null:
				lan_link.leave()   # leaving closes it all (Legal RL-423)
			lan.reset()
			_lan_lock(false)
			_menu_go(UiMenu.PAGE_MODES, maxi(UiMenu.rows_page(UiMenu.PAGE_MODES, _menu_cfg, _menu_mid, _menu_not_now_allowed()).find(from), 0))
		"onpaste", "onmaking", "onhost", "onreply", "onconnect":
			if lan_link != null:
				lan_link.cancel()
			_lan_open(true)
		"waiting", "ready", "starting":
			if lan_link != null:
				lan_link.cancel()   # stops answering; the picks are kept
			lan.card = ""
			_menu_go(UiMenu.PAGE_SETUP, 0)
		"code":
			_lan_card("looking")
		"out":
			var net: bool = lan.online
			_lan_leave()
			_lan_open(net)
		_:
			if lan_link != null and lan.card != "failed":
				lan_link.cancel()
			_lan_open(lan.online)


## Save a report on a failure card (Legal RL-343): the link's own file when it has one, then the one-press zip; the card says which, or that it could not.
func _lan_report() -> void:
	var file: String = str(lan_link.save_report())
	if report_zip_fn.is_valid():
		var z: Dictionary = report_zip_fn.call()
		file = str(z.get("file", "")) if bool(z.get("ok", false)) else file
	lan.report_line = UiData.fmt("prompt.report_saved", {"file": file}) if file != "" else UiData.t("prompt.report_failed")
	_menu_invalidate()


## The slots of a horde match that get no edge marker: a pack place with nobody in it, and every flight slot (a felled body is out of the fight, and its place's number goes to the next one). Empty in every other match.
func _many_skip() -> Dictionary:
	var out := {}
	if not hub.horde.is_empty():
		for k in range(2, maxi(8, hub.models.size())):
			if hub.horde_away(k) or SimHorde.isFlight(k):
				out[k] = true
	return out


## What stands in the side columns now (the wound cards, the prompt row, the control legend, a face cut-in), and a fighter near the edge: the edge markers go round them. Asked only while a body is off the frame.
## In a split a marker can stand at the divider, where the rival's pointer stands too: `chips` are those pointers.
func _many_avoid(chips: Array = []) -> Array:
	var out: Array = []
	var off: Array = UiMany.listed(_split, _many_skip())
	if off.is_empty():
		return out
	if int(off[0]["pane"]) >= 0:
		for ch in chips:
			var sz: Vector2 = ch["size"] if ch.has("size") else UiSplit.pointer_size(layout.s, _chip_big)
			out.append(Rect2((ch["pos"] as Vector2) - sz * 0.5, sz).grow(3.0 * layout.s))
	for i in range(mini(2, hub.models.size())):
		var col: Rect2 = layout.cards[i]
		var cards_end: float = UiCards.stack_end(hub, layout, i, layout.s)
		if cards_end > col.position.y + 0.5:
			out.append(Rect2(col.position.x, col.position.y, col.size.x, cards_end - col.position.y))
		if (_l_prompts[i] as UiLayer).sig != null:
			for c in UiPrompts.plan(hub.model(i), _prompt_rect(i), layout.s, _o()):
				out.append(c["rect"])
		if (_l_hints[i] as UiLayer).sig != null:
			out.append(layout.hints[i])
		if (layout.face[i] as Rect2).size.y > 0.0:
			out.append(layout.face[i])   # a face cut-in's place, at the foot of the column
		var an: Dictionary = _anchors[i]
		var h: float = float(an.get("h", 0.0))
		if h > 0.0:
			var q: Vector2 = an.get("pos", Vector2.ZERO)
			out.append(Rect2(q - Vector2(h * 0.5, h * 0.6), Vector2(h, h * 1.2)))
	return out


## The slot a network friend plays: their controls, legend and markers are theirs, on their screen, not this one.
func _remote(slot: int) -> bool:
	return lan.in_match and slot < 2 and slot != _lan_slot()


func _lan_slot() -> int:
	return clampi(int(lan_link.local_slot()), 0, 1) if lan_link != null else 0


## Every frame of a network match: the two plates' tags.
func _lan_step() -> void:
	if lan.in_match and lan_link != null and lan_link.get("lan") != null:
		(lan_link.get("lan") as Object).set("endQuiet", UiData.feature("lan_gone_after_end"))   # Netcode's banner, by the same switch
	if lan.card == "onmaking":   # no percent to show: how long it has been up, for its mark and its second line
		if lan.since < 0.0:
			lan.since = _ut
		lan.waited = _ut - lan.since
	var me: int = _lan_slot()
	for i in range(mini(2, hub.models.size())):
		var m: UiFighterModel = hub.models[i]
		var tag: String = ""
		var left_alone: bool = lan.in_match and lan.gone and i != me and UiData.name_mode == "horde"   # in a Pile-On nobody takes their place: the seat empties
		if lan.in_match and not left_alone:
			tag = UiLanFlow.word("you") if i == me else (UiData.t("state.ai") if lan.gone else UiLanFlow.word("friend_tag"))
		m.net_tag = tag
		m.no_tag = left_alone
	if lan.in_match and (lan.line == "silent" or lan.line == "paused"):
		_lan_line(lan.line)
	if lan.in_match and lan_link != null and lan_link.get("lan") != null:
		(lan_link.get("lan") as Object).set("cardDrop", UiData.feature("lan_card_drop"))   # Netcode: a silent friend is gone at the match-over card too


## The one network line, in the legend's teaching row (where "Report saved" shows). It stays while the link says so; "gone" shows for 6 s.
func _lan_line(was: String) -> void:
	var m: UiFighterModel = hub.model(_lan_slot())
	if m == null:
		return
	if lan.line == "silent" or lan.line == "paused":
		if m.teach != UiLanFlow.word(lan.line) or m.teach_left < 0.5:
			hub.say(m, UiLanFlow.word(lan.line), 2.0)
	elif lan.line == "gone":
		if was != "gone" and not _lan_gone_down and not (hub.match_over and UiData.feature("lan_gone_after_end")):   # nobody plays on in a finished match
			hub.say(m, UiLanFlow.word("gone_alone" if UiData.name_mode == "horde" else "gone"), 6.0)
	elif m.teach == UiLanFlow.word("silent") or m.teach == UiLanFlow.word("paused"):
		m.teach = ""
		m.teach_left = 0.0


## What the pause and match-over card says first on a network: who is waited for, or that the friend has paused or left.
func _lan_pause_lines() -> Array:
	if not lan.in_match:
		return []
	if _pm_over:
		if lan.gone and lan.over != "left":   # gone silent: the computer took over and the card offers no Play again (_lan_hidden), so it says what does
			return [UiLanFlow.word("gone_again")]
		match lan.over:
			"waiting":
				if lan.quiet:
					return [UiLanFlow.word("still_waiting")]
				return [UiData.t("prompt.card_waiting") if _card_on() else UiLanFlow.word("wait_again")]
			"wants":
				return [UiData.t("prompt.card_friend_ready") if _card_on() else UiLanFlow.word("wants_again")]
			"left":
				return [UiLanFlow.word("left_or_dropped" if UiData.feature("lan_card_drop") else "left_menu")]   # with the silent drop, our goodbye reaches a friend who never chose to go (RL-599)
		return []
	if lan.gone:
		return [UiLanFlow.word("gone_again")]
	return [UiLanFlow.word("paused")] if lan.line == "paused" else []


## The entries a network match does without: New match and Player two leaves (they would part the two PCs), and Play again once the friend has gone.
func _lan_hidden() -> Array:
	if not lan.in_match:
		return []
	var out: Array = ["new", "p2_leave"]
	if lan.over == "left" or (lan.gone and _pm_over):
		out.append("again")
	return out


## Move the focus to the first entry that neither plays again nor leaves (Save this match, as shipped).
func _pm_focus_harmless() -> void:
	var ids: Array = _pm_ids()
	for i in range(ids.size()):
		if not ["again", "over_new", "fighter", "menu", "quit"].has(str(ids[i])):
			_pm_focus = i
			return


## The entry lit on the pause or match-over card, by name ("" with no card): what the link says can take entries away. Either switch holds it
## (lan_card_hold, and lan_card_drop, whose drop takes Play again away).
func _pm_lit() -> String:
	if not (_pm_open and (UiData.feature("lan_card_hold") or UiData.feature("lan_card_drop"))):
		return ""
	var ids: Array = _pm_ids()
	return str(ids[clampi(_pm_focus, 0, ids.size() - 1)]) if not ids.is_empty() else ""


## The same entry stays lit; one that has gone gives way to a harmless one. A fighter pick for a friend who has gone closes.
func _pm_relight(id: String) -> void:
	if id == "":
		return
	if _pm_pick and _card_lan_gone():
		_pm_pick = false
		_card_note = ""
	var at: int = _pm_ids().find(id)
	if at >= 0:
		_pm_focus = at
	else:
		_pm_focus_harmless()


## The pause card's entries as shown.
func _pm_ids() -> Array:
	if _card_on():
		return _card_ids()
	return UiPause.shown(UiPause.ids(_pm_confirm, _humans() >= 2, _pm_over, _pm_quit, _pm_light), {"hide": _lan_hidden()})


# --- The "turn your phone" card (docs/ui/hud-spec.md section 56) ---------------------------------------------------------------------

func turn_plan() -> Dictionary:
	return UiTurn.plan(layout.vp, layout.s, dp)


func is_turn_open() -> bool:
	return _turn_open


## A phone held upright shows the card and the match waits, once the gate and any other card are done with the screen; turning the phone, or "Play upright anyway", takes it away.
func _turn_step() -> void:
	var touch: bool = bool(opts["touch_ui"]) or DisplayServer.is_touchscreen_available()
	var want: bool = not _turn_anyway and UiTurn.wanted(layout.vp, dp, touch) and not (_notice_open or _pm_open or _howto_open or _set_open or _fb_open or _rm_open)
	if _turn_open and not UiTurn.wanted(layout.vp, dp, touch):
		want = false
	if want == _turn_open or _t - _turn_t < 1.0:
		return   # a card of this size does not come and go inside a second (a phone turned back and forth)
	_turn_t = _t
	_turn_open = want
	if want:
		_turn_held = true
		howto_opened.emit(false)   # the host holds the match and lets go of every held control, as for any card
	elif _turn_held:
		_turn_held = false
		howto_closed.emit(false)
	_l_turn.invalidate()
	if not want and not _notice_pending.is_empty():
		var pending: Array = _notice_pending
		_notice_pending = []
		show_howto(bool(pending[0]), int(pending[1]))


func _paint_turn(ci: CanvasItem) -> void:
	if _turn_open:
		UiTurn.draw(ci, turn_plan())


func turn_anyway() -> void:
	_turn_anyway = true
	_turn_step()


func _turn_input(event: InputEvent) -> void:
	if event is InputEventKey:
		if event.pressed and not event.echo and (event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER or event.keycode == KEY_SPACE):
			turn_anyway()
	elif event is InputEventJoypadButton:
		if event.pressed and event.button_index == JOY_BUTTON_A:
			turn_anyway()
	elif event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT and UiTurn.hit(turn_plan(), event.position):
			turn_anyway()
	get_viewport().set_input_as_handled()


func is_notice_open() -> bool:
	return _notice_open


func is_notice_gate() -> bool:
	return _notice_open and _notice_gate


func notice_focus() -> int:
	return _notice_focus


func notice_plan() -> Dictionary:
	if _menu_kind:
		return menu_plan()
	return UiNotice.plan(layout.vp, layout.s, dp, bool(opts["touch_ui"]), {"focus": _notice_focus, "gate": _notice_gate, "scroll": _notice_scroll, "safe": layout.safe})


## Scroll the notice's text by `dy` pixels (a wheel, a drag, a page key); nothing happens when it all fits. Never dismisses anything.
func notice_scroll_by(dy: float) -> void:
	if not _notice_open:
		return
	var p: Dictionary = notice_plan()
	var to: float = clampf(_notice_scroll + dy, 0.0, float(p["max_scroll"]))
	if to != _notice_scroll:
		_notice_scroll = to
		_l_notice.invalidate()


## The planet loading screen (docs/ui/planet-load.md): the host shows it while Simulation's SimPlanetLoad makes a gen 2 planet in slices, a call a frame with the job's phase
## (plates, climate, rivers, places, ring) and progress (0 to 1). The layer redraws when the line or the whole percent changes (a hundred times at most, never a frame it does not need).
## It only reads what the host passes: nothing here touches the sim. hide_loading() when the match starts.
func show_loading(phase: String, progress: float) -> void:
	_relayout()
	var far: float = float(_load_state.get("progress", 0.0))   # 0 when no screen was up: a new load
	if _load_state.is_empty():
		_load_planet = false
	_load_planet = _load_planet or UiLoading.PHASES.has(phase)
	var at: float = maxf(far, UiLoading.overall(phase, progress, _load_planet, _build_share()))
	_load_state = {"phase": UiLoading.stage(phase, progress), "progress": at, "back_on": progress < 1.0}
	_l_loading.update_sig(UiLoading.sig(loading_plan()))


func _build_share() -> float:
	return float(build_share_fn.call()) if build_share_fn.is_valid() else -1.0


## The whole load's figure while the screen is up, else -1: what a network friend is told (the host's lan_build_progress).
func loading_share() -> float:
	return float(_load_state["progress"]) if is_loading() else -1.0


## Every frame while the panes are built: the host says nothing then, so the bar asks how far they are, and goes on slowly through a long piece.
func _loading_step(dt: float) -> void:
	if not is_loading() or bool(_load_state.get("back_on", true)):
		return
	var at: float = UiLoading.creep(float(_load_state["progress"]), dt)
	var share: float = _build_share()
	if share >= 0.0:
		at = maxf(at, UiLoading.overall("match", 1.0, _load_planet, share))
	if at > float(_load_state["progress"]):
		_load_state["progress"] = at
		_l_loading.update_sig(UiLoading.sig(loading_plan()))


## Back: Esc or a pad's B, or a click or tap on the button. One signal; the host does the rest. Only while the planet is being made (bar under full): once it is made and the match is built, the press does nothing.
func _loading_input(event: InputEvent) -> void:
	var back := false
	if event is InputEventKey:
		back = event.pressed and not event.echo and event.keycode == KEY_ESCAPE
	elif event is InputEventJoypadButton:
		back = event.pressed and event.button_index == JOY_BUTTON_B
	elif event is InputEventMouseButton:
		back = event.pressed and event.button_index == MOUSE_BUTTON_LEFT and UiLoading.hit_back(loading_plan(), event.position)
	if back and bool(_load_state.get("back_on", true)):   # a full bar is the match's own build: Back is not offered there (UiLoading.plan back_on), and a press is swallowed
		_loading_back()
	if event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton:
		get_viewport().set_input_as_handled()


## Back from the loading screen. Over the network the link is told too: the host drops the load, and a link left waiting would take the unbuilt match as its own.
func _loading_back() -> void:
	var on_card: bool = lan_link != null and lan.card != "" and not lan.in_match
	if lan.in_match:
		_lan_leave()   # a rematch being built
	loading_back_requested.emit()
	if on_card:
		_lan_back()


func hide_loading() -> void:
	if _load_state.is_empty():
		return
	_load_state = {}
	_l_loading.update_sig(null)


## Whether the start menu is on the screen: open, and no planet being made (it waits behind the loading screen, which answers every press).
func start_menu_visible() -> bool:
	return _notice_open and _menu_kind and not is_loading()


func is_loading() -> bool:
	return not _load_state.is_empty()


func loading_plan() -> Dictionary:
	return UiLoading.plan(layout.vp, layout.s, dp, layout.safe, _load_state)


func _paint_loading(ci: CanvasItem) -> void:
	if not _load_state.is_empty():
		UiLoading.draw(ci, loading_plan())


func _paint_notice(ci: CanvasItem) -> void:
	if _menu_kind and _notice_open:
		if not is_loading():
			if _menu_page == "lan":
				UiLan.draw(ci, menu_plan())
			else:
				if _starts_open:
					UiStartsSheet.draw(ci, starts_plan())
					return
				UiMenu.draw(ci, menu_plan())   # while a planet is being made the start menu waits: it would answer no press (they all go to the loading screen) and hide the loading screen's words
		return
	if _notice_open and (_notice_gate and not _set_open or not _notice_gate):
		UiNotice.draw(ci, notice_plan())


func _paint_gate_back(ci: CanvasItem) -> void:
	if _notice_open and _notice_gate:
		UiNotice.draw_backdrop(ci)   # under Settings too: while the gate is up nothing of the match is shown


## One of "left", "right", "accept", "back" (what a key, a pad button or a tap does). On the gate "back" does nothing at all, and "accept" with no button focused only focuses the first.
func notice_action(act: String) -> void:
	if not _notice_open:
		return
	var count: int = UiNotice.ids(_notice_gate).size()
	if (act == "up" or act == "down") and bool(notice_plan()["can_scroll"]):
		# Up and Down read the text when it scrolls; Left and Right still move between the buttons.
		var p: Dictionary = notice_plan()
		notice_scroll_by((-1.0 if act == "up" else 1.0) * float(p["lh_b"]) * 2.0)
		return
	match act:
		"left", "up":
			_notice_focus = UiNotice.moved(_notice_focus, -1, count)
			_l_notice.invalidate()
		"right", "down":
			_notice_focus = UiNotice.moved(_notice_focus, 1, count)
			_l_notice.invalidate()
		"accept":
			if _notice_focus < 0:
				_notice_focus = 0
				_l_notice.invalidate()
				return
			var id: String = str(UiNotice.ids(_notice_gate)[_notice_focus])
			if id == "settings":
				hide_photo_notice(true)
			else:
				hide_photo_notice(false)
		"back":
			if not _notice_gate:
				hide_photo_notice(false)


func _notice_input(event: InputEvent) -> void:
	if _menu_kind:
		_menu_input(event)
		return
	if event is InputEventKey:
		if event.pressed and not event.echo:
			match event.keycode:
				KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
					notice_action("accept")
				KEY_ESCAPE, KEY_P:
					notice_action("back")   # the gate ignores it
				KEY_UP, KEY_W:
					notice_action("up")
				KEY_DOWN, KEY_S:
					notice_action("down")
				KEY_LEFT, KEY_A:
					notice_action("left")
				KEY_RIGHT, KEY_D, KEY_TAB:
					notice_action("right")
				KEY_PAGEUP:
					notice_scroll_by(-float((notice_plan()["view"] as Rect2).size.y))
				KEY_PAGEDOWN:
					notice_scroll_by(float((notice_plan()["view"] as Rect2).size.y))
				KEY_HOME:
					notice_scroll_by(-1e9)
				KEY_END:
					notice_scroll_by(1e9)
	elif event is InputEventJoypadButton:
		if event.pressed:
			match event.button_index:
				JOY_BUTTON_A:
					notice_action("accept")
				JOY_BUTTON_B, JOY_BUTTON_START:
					notice_action("back")   # the gate ignores it
				JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_UP:
					notice_action("left")
				JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_DOWN:
					notice_action("right")
	elif event is InputEventMouseButton:
		# A tap arrives as a mouse click too; one tap, one action. A click outside the buttons does nothing (a press on the text starts a drag that scrolls it).
		if event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if event.pressed:
				notice_scroll_by((-1.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0) * float(notice_plan()["lh_b"]) * 3.0)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				var np: Dictionary = notice_plan()
				var id: String = UiNotice.hit(np, event.position)
				_notice_drag = id == "" and (np["card"] as Rect2).has_point(event.position)
				if id == "settings":
					hide_photo_notice(true)
				elif id == "start" or id == "close":
					hide_photo_notice(false)
			else:
				_notice_drag = false
	elif event is InputEventMouseMotion:
		if _notice_drag:
			notice_scroll_by(-event.relative.y)
	get_viewport().set_input_as_handled()


# --- The pause menu (docs/ui/hud-spec.md section 28) ---------------------------------------------------------------------------------

## Open or close the pause menu: the host's pause key, pause button and Start call this. Opening emits pause_menu_opened (the host freezes the
## sim and lets go of held keys); closing it is a Resume. While the menu is open the HUD takes every key, pad button and click, and the
## How to play card, Settings and Send feedback open over it and give it back when they close. Does nothing while one of those is open.
func toggle_pause_menu() -> void:
	if _notice_open or _turn_open:
		return
	if _pm_open:
		if not (_rm_open or _set_open or _fb_open or _howto_open):
			_pm_close("resume")
	else:
		show_pause_menu()


## Whether this match is played over a link or from a replay: whoever runs such a match sets it, and then losing the window's focus never pauses it (one side's window must not hold the
## other's match). The game on main only plays local matches.
var match_online := false


## A preference write that is still waiting is finished when the HUD leaves the tree (UiPrefs writes from a worker thread).
func _exit_tree() -> void:
	UiPrefs.flush()
	var net: Object = lan_link.get("lan") if lan_link != null else null
	if net != null and net.has_method("closing"):
		net.closing()   # a network match-over file still waiting for its card is asked for now
	MatchRecorder.flush()   # closing the game waits for a match file still being written


## The game's window lost focus (Alt-Tab, a click on another window): Godot tells every node, so the HUD hears it itself and the host needs no hook (docs/ui/focus-pause.md). Desktop systems
## say it as the application's focus, a browser as the window's, so both are heard; the second to arrive finds the card up and does nothing. A local match with a person playing then pauses with the usual pause card; the player presses Resume to carry on.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		focus_lost()


## Returns whether it opened the pause card. Nothing happens online, with nobody playing, in the start menu, while a planet loads, after the match is over or while the HUD is put away (the
## developer's older HUD, F2); while How to play, Settings, Send feedback or the notice is up the match already waits.
func focus_lost() -> bool:
	if match_online or _pm_open or not is_visible_in_tree() or is_start_menu_open() or is_loading() or hub.match_over or hub.models.size() < 2 or _humans() < 1:
		return false
	show_pause_menu()   # it refuses by itself while one of those panels or the turn-your-phone card is up
	return _pm_open


## A controller that a person was playing on dropped out mid-match (docs/ui/unplug-pause.md): the host calls this with the players (0 and 1) it carried, BEFORE the input hub lets the slot go.
## The pause card opens (the host freezes the match loop, as for any pause: nothing is written to the sim) and says so in a line the card keeps. Nothing happens in the start menu, behind
## the warning, or after the match is over. A second drop adds its player to the line.
func pad_dropped(slots: Array) -> void:
	if slots.is_empty() or is_start_menu_open() or _notice_open or _turn_open or hub.match_over or _pm_over or hub.models.size() < 2:
		return
	if _unplug.is_empty() and not _unplug_wait:
		_unplug_two = _humans() >= 2
	_unplug_wait = false   # a controller went again before the first one pressed: back to the drop's line
	for s in slots:
		if not _unplug.has(int(s)):
			_unplug.append(int(s))
	_unplug.sort()
	if not _pm_open:
		show_pause_menu()
		_unplug_opened = _pm_open
	_l_pmenu.invalidate()


## A controller was plugged in (the host calls this for every one): with a drop on screen the notice loses one player. When the last is back, a card the drop opened STAYS UP and says "press any button
## on it to carry on" (the match does not go on against a computer-held slot): the host sends that first press to the input hub, which gives the controller its slot, and then calls pad_claimed().
## A card the player opened themselves (or one with Settings, a question or another panel on it) is left alone; its notice goes.
func pad_returned() -> void:
	if _unplug.is_empty():
		return
	_unplug.remove_at(0)
	if _unplug.is_empty():
		if _unplug_plain_card():
			_unplug_wait = true
		else:
			_unplug_opened = false
			_unplug_two = false
	_l_pmenu.invalidate()


## Whether the card on screen is the one a drop opened and nothing sits on it (no panel, no question).
func _unplug_plain_card() -> bool:
	return _unplug_opened and _pm_open and not (_rm_open or _set_open or _fb_open or _howto_open) and not (_pm_confirm or _pm_quit or _pm_light or _pm_over)


## A drop is over and the card waits for the returning controller's first press (the host asks, in its pad handler, before it hands that press to the hub).
func unplug_waiting() -> bool:
	return _unplug_wait


## The returning controller pressed a button and the host gave it to the input hub (so it holds a slot again): the card the drop opened closes as a Resume, so the match goes on.
func pad_claimed() -> void:
	if not _unplug_wait:
		return
	var close: bool = _unplug_plain_card()
	_unplug_wait = false
	_unplug_opened = false
	_unplug_two = false
	if close:
		_pm_close("resume")
	_l_pmenu.invalidate()


## The pause card's line about a dropped controller, or "" when none has dropped. Plain words: one controller names no player when one person plays. After the last one is back it says what to press.
func unplug_notice() -> String:
	if _unplug_wait:
		return UiData.t("prompt.pad_back")
	if _unplug.is_empty():
		return ""
	if _unplug.size() >= 2:
		return UiData.t("prompt.pad_dropped_both")
	if not _unplug_two:
		return UiData.t("prompt.pad_dropped")
	return UiData.t("prompt.pad_dropped_p1") if int(_unplug[0]) == 0 else UiData.t("prompt.pad_dropped_p2")


## The result line for the Rail's match-over title ("Grist wins", or "No contest: nobody played"), or "" when there is none.
func _over_win_line() -> String:
	if not hub.horde.is_empty() and hub.horde_head() != "":
		return hub.horde_head()   # a horde run's result: the headline (Narrative's words, Legal RL-378)
	if UiData.feature("versus_flow") and hub.no_contest:
		return UiData.t("prompt.over_no_contest")
	return hub.win_line() if UiData.feature("versus_flow") else ""


## What the match-over card says the fight did to the world (damage_facts on): the exact counts the chip no longer shows during the fight. Plain words, one line each. Nothing here counts people (RL-257).
func over_facts() -> Array:
	var wins: Array = []
	if not hub.horde.is_empty() and hub.horde_head() != "":
		wins = [hub.horde_head(), hub.horde_line()]   # the headline is the card's title (skipped below it); the line goes under it
		if hub.horde_waves_line() != "":
			wins.append(hub.horde_waves_line())
	elif UiData.feature("versus_flow") and hub.no_contest:
		wins = [UiData.t("prompt.over_no_contest")]
	elif UiData.feature("versus_flow") and hub.win_line() != "":
		wins = [hub.win_line()]   # the KO banner names him for three seconds; the card keeps it (a 2v2 names the winning team, cross_end)
	if not UiData.feature("damage_facts"):
		return wins
	return wins + [UiData.fmt("prompt.over_structures", {"n": int(hub.damage["structures"])}),
		UiData.fmt("prompt.over_craters", {"n": int(hub.damage["craters"])})]


func show_pause_menu(over: bool = false) -> void:
	if _pm_open or _howto_open or _fb_open or _set_open or _notice_open or _turn_open:
		return
	_pm_over = over
	_pm_ended_seen = over and hub.match_over
	_pm_open = true
	_pm_world = UiFeedback.world_line((feedback_context()).get("world"), false)
	_pm_confirm = false
	_pm_quit = false
	_pm_light = false
	_pm_light_own = false
	_pm_focus = 0
	_pm_down = ""
	_pm_t0 = _ut
	if over:
		_card_reset()
	_pm_seen = 0
	_pm_prev = -1
	_pm_bar_t0 = -99.0
	_l_pmenu.invalidate()
	pause_menu_opened.emit()
	_keep_match("over" if over else "pause")
	if over and _card_on():
		_card_show_ground()   # the focus starts on the rematch, so that is the ground the friend reads


## A match on this computer is kept when its pause or match-over card comes up, as a network match is by its link (Orb's playtest, 24 December: the card named the folder and a solo match had saved
## nothing). Only a hook that takes a reason is asked (the game's own, whose automatic files are pruned to the newest 20). A network match keeps its own: its link is told that the card is up.
func _keep_match(reason: String) -> void:
	if not lan.in_match and (not lan_report_fn.is_valid() or lan_report_fn.get_argument_count() < 3):
		return
	_keep_due = reason
	_keep_wait = 2


## The card is on the screen first: its file is asked for two frames after it came up (reading the state for the file is about 10 ms of main-thread work).
func _keep_step() -> void:
	var net: Object = lan_link.get("lan") if lan_link != null else null
	if net != null and net.has_method("cardUp"):
		net.set("cardsTold", true)   # its match-over file waits for the card
	if _keep_due == "":
		return
	_keep_wait -= 1
	if _keep_wait > 0:
		return
	var reason: String = _keep_due
	_keep_due = ""
	if lan.in_match:
		if net != null and net.has_method("cardUp"):
			net.cardUp(reason)
	elif lan_report_fn.is_valid():
		lan_report_fn.call("", "", reason)


## The Light setup's one-time offer (docs/perf/light-setup-2026-12-20.md section 2; Rendering's probe asks at a quiet moment, between rounds or at the results: `quiet` is the host's
## word that this is one). It rides the pause card as Quit's question does: "This computer is running the game slowly. Use the Light setup?" with Yes and Not now, the focus on Not now so a
## stray press says no. Never inside a fight (a card, a menu or Settings being open puts it off until they close), never to a player who has Light already. Returns whether it is on screen
## now; on false the host asks again at its next quiet moment (it owns "asked once").
func offer_light(quiet: bool = true) -> bool:
	if not UiData.feature("light_setup") or str(opts["performance"]) == "light":
		return false
	if not quiet or _pm_confirm or _pm_quit or _pm_light or _howto_open or _fb_open or _set_open or _notice_open or _turn_open or _rm_open or is_start_menu_open() or is_loading():
		return false
	var own: bool = not _pm_open
	if own:
		show_pause_menu(hub.match_over)
		if not _pm_open:
			return false
	_pm_light_own = own   # after the card's own reset
	_pm_light = true
	_pm_focus = 1
	_l_pmenu.invalidate()
	perf_offer_shown.emit()
	return true


func _light_answered() -> void:
	var own: bool = _pm_light_own
	_pm_light_own = false
	if own:
		_pm_close("resume")
	else:
		_pm_focus = 0


func _pm_close(reason: String) -> void:
	if not _pm_open:
		return
	_pm_over = false
	_pm_open = false
	_pm_pick = false
	_back_paused = false
	_pm_confirm = false
	_pm_quit = false
	_pm_light = false
	_pm_light_own = false
	_pm_down = ""
	_unplug.clear()
	_unplug_two = false
	_unplug_wait = false
	_unplug_opened = false
	_l_pmenu.update_sig(null)
	pause_menu_closed.emit(reason)


func is_pause_menu_open() -> bool:
	return _pm_open


func pause_menu_focus() -> int:
	return _pm_focus


func pause_menu_plan() -> Dictionary:
	if _pm_focus != _pm_seen:   # the Rail's lit bar slides from the row it left (UI state only)
		_pm_prev = _pm_seen
		_pm_seen = _pm_focus
		_pm_bar_t0 = _ut
	var card: bool = _card_on()
	var more: Dictionary = {}
	if card:
		more = {"list": _card_ids()}
		if _pm_pick or UiData.feature("versus_flow"):   # (off, Back closes the card and the hint keeps its own word)
			more["back_word"] = UiData.t("prompt.pause_pick_done" if _pm_pick else ("prompt.pause_ready" if _card_friend() else "prompt.pause_again_short"))
		if _pm_pick:
			more["title"] = UiData.t("prompt.pause_fighter")
	return UiPause.plan(layout.vp, layout.s, dp, bool(opts["touch_ui"]), {"focus": _pm_focus, "confirm": _pm_confirm, "quit_ask": _pm_quit, "light_ask": _pm_light, "two": _humans() >= 2, "join": join_due(), "join_way": _join_way(), "over": _pm_over, "facts_always": UiData.feature("minimal_hud"), "facts": _lan_pause_lines() + (_card_lines() if card else []) + (over_facts() if (_pm_over or UiData.feature("minimal_hud") or UiRail.usable(layout.vp, bool(opts["touch_ui"]))) else []), "hide": _lan_hidden(), "relabel": _pm_relabel(), "disabled": (["again", "over_new", "fighter"] if card else ["again"]) if (lan.in_match and _pm_over and lan.over == "waiting") else [], "status": _save_status if _t < _save_until else (_card_note if card else ""), "notice": unplug_notice(), "where": report_where(),
		"device": _set_device, "style": str(opts["glyph_style"]), "since": _ut - _pm_t0, "prev": _pm_prev, "bar_since": _ut - _pm_bar_t0, "reduced": bool(opts["reduced_motion"]), "win": _over_win_line() if _pm_over else "", "version": _version_line(_pm_over), "world": _pm_world}.merged({"map_top": maxf(layout.plate[0].end.y, layout.plate[1].end.y) + 12.0 * layout.s} if _over_map_wanted() else {}).merged(more))


func _paint_pmenu(ci: CanvasItem) -> void:
	if _pm_open:
		UiPause.draw(ci, pause_menu_plan())


## Choose an entry by id (what a press, a tap or Enter on the focused button does).
func pause_menu_choose(id: String) -> void:
	if not _pm_open:
		return
	pause_entry.emit(id)
	if _card_on() and _card_choose(id):
		_l_pmenu.invalidate()
		return
	match id:
		"resume":
			_pm_close("resume")
		"howto":
			show_howto(false)
		"buttons":
			show_howto(false, 0, true)   # the list of every button, and its pages
		"settings":
			show_settings()
		"feedback":
			show_feedback("pause")
		"about":
			show_howto(false, UiHowto.page_index("about"))   # How to play, opened on its About page (how the game was made, the licence line, privacy)
		"save":
			save_match()
		"new":
			_pm_confirm = true
			_pm_focus = 1   # Keep playing is where the focus starts: the match is not lost by a stray Enter
		"menu":
			if lan.in_match:
				_pm_close("menu")
				_lan_leave()
				show_start_menu(false)
				_lan_open()   # back to Host or Join (docs/ui/lan-cards.md section 6)
				return
			_pm_close("menu")
			show_start_menu(not hub.match_over)   # mid-match, Back returns to the fight; after a match there is nothing to return to
		"again":
			if lan.in_match:
				if lan.over != "waiting" and lan.over != "left" and lan_link != null:
					lan_link.play_again()   # the card stays: both must press it
					lan.over = "waiting"
					_pm_focus_harmless()   # off the greyed button, and not onto one that leaves
				_l_pmenu.invalidate()
				return
			_pm_close("again")
			if _menu_last_cfg.is_empty():
				new_match_requested.emit()
			else:
				var again_cfg: Dictionary = _menu_last_cfg.duplicate()
				if UiData.feature("versus_flow"):
					again_cfg["intros"] = false   # a rematch is one press from the next fight: no intro (the saved choice stays as it was for the menu)
				_starts_fresh(again_cfg)   # Surprise me draws a new planet; a ground picked by hand keeps its planet and spot
				_keep_players(again_cfg)
				menu_started.emit(again_cfg)   # the same choices, a new match
				mark_match_played()
		"new_yes":
			_pm_close("new")
			if _starts_again():
				return
			new_match_requested.emit()
		"new_no":
			_pm_confirm = false
			_pm_focus = UiPause.ids(false, _humans() >= 2, _pm_over).find("new")
		"quit":
			_pm_quit = true
			_pm_focus = 1   # Stay is where the focus starts: the game is not closed by a stray Enter
		"light_yes":
			_pm_light = false
			set_option("performance", "light")
			set_option("performance_chosen", true)   # after the pick, which clears it
			_light_answered()
		"light_no":
			_pm_light = false
			perf_offer_declined.emit()
			_light_answered()
		"quit_no":
			_pm_quit = false
			_pm_focus = maxi(UiPause.ids(false, _humans() >= 2, _pm_over).find("quit"), 0)
		"quit_yes":
			_pm_quit = false
			_lan_leave()
			quit_requested.emit()
		"p2_leave":
			player_two_leave_requested.emit()
	_l_pmenu.invalidate()


## One of "up", "down", "left", "right", "accept", "back" (what a key, a pad button or a stick push does).
func pause_menu_action(act: String) -> void:
	if not _pm_open:
		return
	AudioVoices.ui("confirm" if act == "accept" else ("back" if act == "back" else "move"))
	var p: Dictionary = pause_menu_plan()
	var list: Array = _pm_ids()
	_pm_focus = clampi(_pm_focus, 0, list.size() - 1)
	if _card_on() and _pm_pick and ["left", "right", "back"].has(act):
		if act == "back":
			_card_pick_close()
		elif str(list[_pm_focus]) != "pick_done":
			_card_step(int(str(list[_pm_focus]).substr(4)) - 1, -1 if act == "left" else 1)
		_l_pmenu.invalidate()
		return
	var was_focus: int = _pm_focus
	match act:
		"up":
			_pm_focus = UiPause.moved(p, _pm_focus, 0, -1)
		"down":
			_pm_focus = UiPause.moved(p, _pm_focus, 0, 1)
		"left":
			_pm_focus = UiPause.moved(p, _pm_focus, -1, 0)
		"right":
			_pm_focus = UiPause.moved(p, _pm_focus, 1, 0)
		"accept":
			pause_menu_choose(str(list[clampi(_pm_focus, 0, list.size() - 1)]))
		"back":
			if _pm_light:
				pause_menu_choose("light_no")
			elif _pm_quit:
				pause_menu_choose("quit_no")
			elif _pm_confirm:
				pause_menu_choose("new_no")
			elif _pm_over and lan.in_match and (lan.over == "waiting" or _lan_hidden().has("again")):
				pass   # nothing to go back to: Play again is greyed or gone
			elif _pm_over and UiData.feature("versus_flow"):
				_pm_focus = maxi(list.find("again"), 0)   # the match is over: there is nothing to resume, and the card is shown once. Back brings the focus to Play again
			else:
				_pm_close("resume")
	if _pm_focus != was_focus and _card_on():
		_card_show_ground()
	_l_pmenu.invalidate()


func _pause_input(event: InputEvent) -> void:
	if event is InputEventKey:
		_set_device = "kbd"
		if event.pressed and not event.echo or (event.pressed and event.echo and event.keycode in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]):
			var act := ""
			match event.keycode:
				KEY_UP, KEY_W:
					act = "up"
				KEY_DOWN, KEY_S, KEY_TAB:
					act = "down"
				KEY_LEFT, KEY_A:
					act = "left"
				KEY_RIGHT, KEY_D:
					act = "right"
				KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
					act = "accept"
				KEY_ESCAPE, KEY_P:
					act = "back"
				KEY_F1:
					pause_menu_choose("howto")
				KEY_N:
					if not _pm_confirm:
						pause_menu_choose("new")
			if act != "" and not _card_own(act, -1, event.keycode):
				pause_menu_action(act)
	elif event is InputEventJoypadButton:
		_set_device = "pad"
		if event.pressed and event.button_index in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT] and _card_own("left" if event.button_index == JOY_BUTTON_DPAD_LEFT else "right", event.device, 0):
			pass
		elif event.pressed:
			match event.button_index:
				JOY_BUTTON_DPAD_UP:
					pause_menu_action("up")
				JOY_BUTTON_DPAD_DOWN:
					pause_menu_action("down")
				JOY_BUTTON_DPAD_LEFT:
					pause_menu_action("left")
				JOY_BUTTON_DPAD_RIGHT:
					pause_menu_action("right")
				JOY_BUTTON_A:
					pause_menu_action("accept")
				JOY_BUTTON_B, JOY_BUTTON_START:
					pause_menu_action("back")
	elif event is InputEventJoypadMotion:
		var ax: int = event.axis
		if ax == JOY_AXIS_LEFT_X or ax == JOY_AXIS_LEFT_Y:
			var v: float = event.axis_value
			var was: int = int(_set_axis.get(ax, 0))
			var now: int = 0
			if v > 0.6:
				now = 1
			elif v < -0.6:
				now = -1
			elif absf(v) > 0.3:
				now = was
			if now != was:
				_set_axis[ax] = now
				if now != 0 and not (ax == JOY_AXIS_LEFT_X and _card_own("right" if now > 0 else "left", event.device, 0)):
					_set_device = "pad"
					pause_menu_action(("right" if now > 0 else "left") if ax == JOY_AXIS_LEFT_X else ("down" if now > 0 else "up"))
	elif event is InputEventMouseButton:
		_set_device = "kbd"
		if event.button_index == MOUSE_BUTTON_LEFT:
			var id: String = UiPause.hit(pause_menu_plan(), event.position)
			if event.pressed:
				_pm_down = id
				var list: Array = _pm_ids()
				if id != "" and list.has(id):
					_pm_focus = list.find(id)
					_l_pmenu.invalidate()
			else:
				var started: String = _pm_down
				_pm_down = ""
				if id != "" and id == started:
					AudioVoices.ui("confirm")   # a click or tap says what Enter says
					pause_menu_choose(id)
	get_viewport().set_input_as_handled()


# --- The match-over card's three choices (docs/design/the-rematch.md section 0; docs/ui/rematch-card.md; features.json rematch_card) -------------

## Whether the match-over card carries the three choices: the switch, a match that can be started again from here, and on two PCs a link that takes a pick.
func _card_on() -> bool:
	if not (_pm_over and UiData.feature("rematch_card")) or _pm_confirm or _pm_quit or _pm_light:
		return false
	if lan.in_match:
		return lan_link != null and lan_link.has_method("set_fighter")
	return not _menu_last_cfg.is_empty()


## The joining PC: the host picks the ground.
func _card_friend() -> bool:
	return lan.in_match and _lan_slot() == 1


func _card_lan_gone() -> bool:
	return lan.in_match and (lan.over == "left" or lan.gone)


## The card opens: the fighters of the match just played are the next one's until a pick changes them.
func _card_reset() -> void:
	_pm_pick = false
	_card_note = ""
	if lan.in_match:
		var now: Array = lan_link.fighters() if lan_link != null and lan_link.has_method("fighters") else []
		_card_pair = now.duplicate() if now.size() >= 2 else [UiModes.fighter_of("", 0), UiModes.fighter_of("", 1)]
	else:
		_card_pair = [UiModes.fighter_of(_menu_last_cfg.get("p1_fighter", ""), 0), UiModes.fighter_of(_menu_last_cfg.get("p2_fighter", ""), 1)]


## The players whose fighter is picked here: on two PCs this PC's own; two people at one PC, both; one person, their own and the computer's (a Pile-On has no computer rival).
func _card_rows() -> Array:
	if lan.in_match:
		return [_lan_slot()]
	if _humans() < 2 and (UiData.name_mode == "horde" or str(_menu_last_cfg.get("mode", "")) == "horde"):
		return [0]
	return [0, 1]


func _card_ids() -> Array:
	if _pm_pick:
		var rows: Array = _card_rows().map(func(s): return "pick%d" % (int(s) + 1))
		return rows + ["pick_done"]
	var out: Array = ["again", "fighter"]
	if not _card_friend():
		out.append("over_new")
	if _card_lan_gone():
		out = []
	if UiData.feature("save_match"):
		out.append("save")
	out.append_array(["menu", "feedback"])
	if UiPause.quit_listed():
		out.append("quit")
	return out


func _card_relabel() -> Dictionary:
	var out := {
		"again": UiData.t("prompt.pause_ready" if _card_friend() else "prompt.pause_again_fresh"),
		"fighter": UiData.t("prompt.pause_fighter"),
		"over_new": UiData.t("prompt.pause_over_new"),
		"pick_done": UiData.t("prompt.pause_pick_done")}
	for s in _card_rows():
		var key: String = "pick_you"
		if not lan.in_match and _humans() >= 2:
			key = "pick_p1" if int(s) == 0 else "pick_p2"
		elif not lan.in_match and int(s) == 1:
			key = "pick_cpu"
		out["pick%d" % (int(s) + 1)] = UiData.fmt("prompt." + key, {"name": UiData.display_name(str(_card_pair[int(s)]))})
	return out


## What the card says on two PCs: the ground the host picked (to the friend) and the other player's fighter as their card stands.
func _card_lines() -> Array:
	var out: Array = []
	if not lan.in_match or _card_lan_gone():
		return out
	if _card_friend() and not _pm_pick:
		out.append(UiData.t("prompt.card_ground_new" if str(lan_link.ground()) == "new" else "prompt.card_ground_fresh"))
	var theirs: String = str(lan_link.friend_fighter())
	if theirs != "":
		out.append(UiData.fmt("prompt.card_friend_fighter", {"name": UiData.display_name(theirs)}))
	return out


## The host's ground follows the focus, so the friend reads it before pressing Ready.
func _card_show_ground() -> void:
	if not lan.in_match or _card_friend() or _pm_pick or lan.over == "waiting":
		return
	var ids: Array = _card_ids()
	var id: String = str(ids[clampi(_pm_focus, 0, ids.size() - 1)])
	if id == "again" or id == "over_new":
		lan_link.set_ground("fresh" if id == "again" else "new")


func _card_choose(id: String) -> bool:
	match id:
		"fighter":
			_pm_pick = true
			_pm_focus = 0
		"pick1", "pick2":
			_card_step(0 if id == "pick1" else 1, 1)
		"pick_done":
			_card_pick_close()
		"again", "over_new":
			var fresh: bool = id == "again"
			if lan.in_match:
				if lan.over != "waiting" and not _card_lan_gone():
					lan_link.play_again("" if _card_friend() else ("fresh" if fresh else "new"))   # ready: the match starts when both have pressed
					lan.over = "waiting"
					_pm_focus_harmless()
			else:
				_card_start(fresh)
		_:
			return false
	return true


func _card_pick_close() -> void:
	_pm_pick = false
	_card_note = ""
	_pm_focus = maxi(_card_ids().find("fighter"), 0)


## A step of player `slot`'s fighter. At one PC two players never hold the same one: taking the other's swaps the two, and the card says so.
func _card_step(slot: int, d: int) -> void:
	if not _card_rows().has(slot) or (lan.in_match and lan.over == "waiting"):
		return
	if lan.in_match:
		_card_pair[slot] = UiModes.fighter_step(str(_card_pair[slot]), d, true)
		lan_link.set_fighter(str(_card_pair[slot]))   # the link swaps the two at the start if both want one
		return
	var was: String = str(_card_pair[1 - slot])
	_card_pair = UiModes.pair_step(_card_pair, slot, d)
	_card_note = UiData.t("prompt.card_swapped") if _humans() >= 2 and str(_card_pair[1 - slot]) != was else ""


## Left or right on the pick with two people at one PC: it changes the row of whoever pressed, wherever the focus is. False: not that case.
func _card_own(act: String, device: int, key: int) -> bool:
	if not (_card_on() and _pm_pick and not lan.in_match and _humans() >= 2 and (act == "left" or act == "right")):
		return false
	var slot: int = -1
	if device >= 0:
		if pad_slot_fn.is_valid():
			slot = int(pad_slot_fn.call(device))
	elif _kbd_humans() >= 2:
		slot = 1 if (key == KEY_LEFT or key == KEY_RIGHT) else 0
	if slot < 0 or slot > 1:
		return false
	_card_step(slot, -1 if act == "left" else 1)
	_pm_focus = maxi(_card_ids().find("pick%d" % (slot + 1)), 0)
	AudioVoices.ui("move")
	_l_pmenu.invalidate()
	return true


## The next match at one PC. Fresh ground: the host keeps the last match's seed and setup (same_start), so the hills and buildings are as they first were. New match: what Play again did (on Surprise me a new planet).
func _card_start(fresh: bool) -> void:
	_pm_close("again")
	var cfg: Dictionary = _menu_last_cfg.duplicate()
	cfg["p1_fighter"] = str(_card_pair[0])
	cfg["p2_fighter"] = str(_card_pair[1])
	_menu_last_cfg["p1_fighter"] = cfg["p1_fighter"]
	_menu_last_cfg["p2_fighter"] = cfg["p2_fighter"]
	if UiData.feature("versus_flow"):
		cfg["intros"] = false
	if fresh:
		cfg["same_start"] = true
	else:
		_starts_fresh(cfg)
	_keep_players(cfg)
	menu_started.emit(cfg)
	mark_match_played()


# --- The Settings screen (docs/ui/hud-spec.md section 26) ---------------------------------------------------------------------

# --- Player two joins (docs/ui/hud-spec.md section 30) --------------------------------------------------------------------------------

## Whether the join prompt is due: one human on slot 0, the AI on slot 1, not a touch screen, the host and the option allow it, and the AI's prompt row
## (where it goes) exists.
func join_due() -> bool:
	return bool(opts["join_prompt"]) and join_possible()


## Whether a second player could join this fight now (the prompt's own setting aside).
func join_possible() -> bool:
	if hub.models.size() >= 2 and (hub.models[0] as UiFighterModel).practice:
		return false   # nobody joins the practice thrower
	return join_enabled and not bool(opts["touch_ui"]) and hub.models.size() >= 2 and not (hub.models[0] as UiFighterModel).ai and (hub.models[1] as UiFighterModel).ai


## The join prompt's opacity now (0 to 1): full from the start, fading after UiJoin.SHOW seconds of fight time. The pause menu shows it as a line whatever this is.
func join_prompt_alpha() -> float:
	if UiData.feature("minimal_hud"):
		return 0.0   # minimal_hud: "P2: press T to join" is not on the play screen (the pause menu draws its own join line); a launched body can fly past it
	return UiJoin.alpha(_join_t) if (join_due() and _join_note.is_empty()) else 0.0


## "joined", "left" or "" (the brief note showing now).
func join_note() -> String:
	return str(_join_note.get("kind", ""))


func _join_step(sim_dt: float, real_dt: float) -> void:
	if join_due():
		_join_t = maxf(_join_t, 0.0) + maxf(sim_dt, 0.0)
	else:
		_join_t = -1.0
	if not _join_note.is_empty():
		_join_note["age"] = float(_join_note["age"]) + real_dt
		if float(_join_note["age"]) > UiJoin.NOTE:
			_join_note = {}


## The host's word on joining (Controls' `hub.joinable()`): whether a second person can join now, and whether the keyboard is the only device. What the words then
## name is _join_way's. Not joinable hides the prompt, the pause menu's line included.
func set_join_available(available: bool, keyboard_only: bool = false) -> void:
	join_enabled = available
	_join_kbd = keyboard_only


## The host's brief note (Controls' `input_note`): "joined" or "left", for player two. The HUD also raises it itself when slot 1 flips between AI and human.
func show_join_note(kind: String) -> void:
	if kind == "joined" or kind == "left":
		_join_note = {"kind": kind, "age": 0.0}


func _join_plan() -> Dictionary:
	var kind: String = join_note() if not _join_note.is_empty() else "prompt"
	var way: Array = _join_way()
	return UiJoin.plan(layout.prompts[1], layout.s, kind, str(way[0]), str(way[1]))


## How a second player can join now, as [way, key] for the words (GB-028; Controls' joining rules, sim/input/hub.gd). Player one on the keyboard: a controller's button ("pad"); the keyboard cannot add a second player in a
## match, save by the developer key T where this build has it and no controller is plugged in ("key"). Player one on a controller: any button with another controller free ("any"), else a key of the keyboard ("board", with the key
## player two's Light is on).
func _join_way(device: String = "") -> Array:
	var dev: String = device if device != "" else (str((hub.models[0] as UiFighterModel).device) if not hub.models.is_empty() else "kbd")
	if dev != "" and dev != "kbd" and dev != "touch":
		if _pads_connected() >= 2:
			return ["any", ""]
		return ["board", _join_key_word()]
	if _join_kbd and join_dev_keys:
		return ["key", ""]
	return ["pad", ""]


## The pause card's buttons that read differently just now. In a Pile-On nobody takes over when player two goes, so the button says they leave.
func _pm_relabel() -> Dictionary:
	var out: Dictionary = _card_relabel() if _card_on() else {}
	if lan.in_match:
		out["menu"] = UiLanFlow.word("back_menu")
	if UiData.name_mode == "horde":
		out["p2_leave"] = UiData.t("prompt.p2_leaves")
	return out


## How a second player would join a run started with one, for the setup page's card: the pause menu's own words for player one's choice on the page.
func _menu_join_line() -> String:
	return UiPause._join_words({"join_way": _join_way("generic" if str(_menu_cfg.get("p1", "kb")) == "pad" else "kbd")}, "prompt.setup_p2_join")


## The key to name for a second player joining on the keyboard: their own Light (any key of their layout joins).
func _join_key_word() -> String:
	var two := UiFighterModel.new()
	two.slot = 1
	two.device = "kbd"
	for sp in UiHints.row_specs(two, ["light"], "kb-solo", str(opts["glyph_style"])):
		if str((sp as Dictionary).get("label", "")) != "":
			return str(sp["label"])
	return "F"


func _join_alpha() -> float:
	if not _join_note.is_empty():
		var age: float = float(_join_note["age"])
		return clampf(age / 0.15, 0.0, 1.0) * clampf((UiJoin.NOTE - age) / 0.3, 0.0, 1.0)
	return join_prompt_alpha()


func _join_sig():
	if hub.models.size() < 2 or layout.prompts[1].size.y <= 0.0:
		return null
	var a: float = _join_alpha()
	if a <= 0.01:
		return null
	return UiJoin.sig(_join_plan(), join_note() if not _join_note.is_empty() else "prompt", a)


func _paint_join(ci: CanvasItem) -> void:
	if hub.models.size() < 2:
		return
	var a: float = _join_alpha()
	if a > 0.01:
		UiJoin.draw(ci, _join_plan(), (hub.models[1] as UiFighterModel).aura, a, layout.s)


## Open the Settings screen (the host's pause menu entry). While it is open the HUD takes every key, pad button and click (so no fighter
## moves behind it): the host should freeze the sim on settings_opened and restore the pause it found on settings_closed, as for How to
## play, and skip its own pad handling while is_settings_open() (see is_overlay_open()). Every change goes through set_option, so
## option_changed fires as it always does; the changes are kept for the next run (load_saved_options).
func show_settings(focus_key: String = "") -> void:
	if _set_open or _howto_open or _fb_open or _turn_open or (_notice_open and not _notice_allow_settings):
		return
	UiSettings.two_humans = _humans() >= 2
	UiSettings.lone_foe = _lone_foe()
	UiSettings.touch_in_use = bool(_touch_pending if _touch_pending != null else opts["touch_ui"])   # a tap that opened it counts, even while the change of device is still pending
	UiSettings.keys_for = [_keys_layout(0), _keys_layout(1)]
	UiSettings.partner_here = partner_slot() >= 0
	_set_open = true
	_set_t0 = _ut
	_set_scroll = 0.0
	_set_drag = {}
	_set_axis = {}
	var fo: Array = UiSettings.focusable(UiSettings.rows())
	_set_focus = int(fo[0]) if not fo.is_empty() else -1
	_set_scroll = UiSettings.scroll_to(settings_plan(), _set_focus, 0.0) if _set_focus >= 0 else 0.0
	_l_settings.invalidate()
	if not (_notice_open and _notice_gate):
		settings_opened.emit()   # the gate already holds the match: Settings over it asks the host for nothing more
	if focus_key != "":
		_settings_focus_key(focus_key)


## Move the Settings focus to the row of an option (and scroll it into view), when it has one.
func _settings_focus_key(key: String) -> void:
	var rws: Array = UiSettings.rows()
	for i in range(rws.size()):
		if str(rws[i]["key"]) == key and bool(rws[i]["enabled"]):
			_set_focus = i
			_set_scroll = UiSettings.scroll_to(settings_plan(), _set_focus, _set_scroll)
			_l_settings.invalidate()
			return


func hide_settings() -> void:
	if not _set_open:
		return
	_rm_open = false
	_rm_mode = "list"
	_l_remap.update_sig(null)
	_set_open = false
	_set_drag = {}
	_l_settings.update_sig(null)
	if not (_notice_open and _notice_gate):
		settings_closed.emit()


func is_settings_open() -> bool:
	return _set_open


## Any of the three overlays (How to play, feedback, Settings) is open: the host leaves keys, pad and touch to the HUD.
func is_overlay_open() -> bool:
	return _howto_open or _fb_open or _set_open or _pm_open or _notice_open or _turn_open


func settings_focus() -> int:
	return _set_focus


## What the Settings plan is asked for: the focus, the scroll and the help's scroll, the last device, and (for the Rail) the glyph style, the time since it opened and Reduce motion.
func _settings_st() -> Dictionary:
	return {"focus": _set_focus, "scroll": _set_scroll, "device": _set_device, "help_scroll": _set_help_scroll, "style": str(opts["glyph_style"]), "since": _ut - _set_t0, "reduced": bool(opts["reduced_motion"])}


func settings_plan() -> Dictionary:
	UiSettings.two_humans = _humans() >= 2
	UiSettings.lone_foe = _lone_foe()
	if _set_help_focus != _set_focus:
		_set_help_focus = _set_focus
		_set_help_scroll = 0
	var p: Dictionary = UiSettings.plan(layout.vp, layout.s, dp, bool(opts["touch_ui"]), _settings_st(), opts)
	# The foot grows for a long help and shrinks back: the body changes height, so the focused row is kept in it (only then, so a scroll by hand stays).
	var fl: int = int(p["help_lines"])
	if fl != _set_foot:
		_set_foot = fl
		if _set_focus >= 0:
			var sc: float = UiSettings.scroll_to(p, _set_focus, float(p["scroll"]))
			if not is_equal_approx(sc, _set_scroll):
				_set_scroll = sc
				p = UiSettings.plan(layout.vp, layout.s, dp, bool(opts["touch_ui"]), _settings_st(), opts)
	return p


func _settings_sig() -> Array:
	return UiSettings.sig(settings_plan(), opts, bool(opts["touch_ui"])) + [_set_device]


func _paint_settings(ci: CanvasItem) -> void:
	if _set_open:
		UiSettings.draw(ci, settings_plan(), opts)


var _many_foes: int = -1          # -1 no match has said; 0 one opponent; 1 more than one (UiSimBridge.patch)
var _auto_seen: Array = [null, null]   # per player, the input hub's auto-target as last seen


func set_many_foes(many: bool) -> void:
	_many_foes = 1 if many else 0


## A match is being played and it has one opponent. On the start menu the next match is not chosen yet, so nothing is greyed there.
func _lone_foe() -> bool:
	return _many_foes == 0 and not is_start_menu_open()


## Both stick clicks (or their key) flip Controls' auto-target in a match: the row follows the input hub and keeps it like a pick from the screen.
## Only a change seen at the hub is copied, so a host that never passes the row to the hub leaves the player's pick alone.
func follow_auto_target(slot: int, on: bool) -> void:
	var was = _auto_seen[slot]
	_auto_seen[slot] = on
	if was == null or on == was:
		return
	var key: String = "auto_target" if SimInputData.pref_slot(slot) == 0 else "auto_target_p2"
	if opts.has(key) and bool(opts[key]) == on:
		return
	opts[key] = on
	_saved_opts[key] = on
	UiPrefs.set_value("options", _saved_opts)
	if _set_open:
		_l_settings.invalidate()


## Change an option from the screen: through set_option (the clamp and option_changed), and remembered.
func settings_set(key: String, value) -> void:
	if key == "reduce_flashing" and UiData.rf_net_lock:
		return   # network play holds it on: nothing is changed and the player's saved choice is left alone
	if key == "reduce_flashing" and UiData.rf_locked():
		value = true   # locked on (Legal's addendum 10): the Settings screen and the saved file cannot turn it off
	set_option(key, value)
	_saved_opts[key] = opts[key]
	UiPrefs.set_value("options", _saved_opts)
	_l_settings.invalidate()


## Apply the options the player saved on the Settings screen (a new run). The host calls it once at startup, after it has connected
## option_changed (so it hears pad_preset and the rest) and after it has pushed its own starting values.
func load_saved_options() -> void:
	var saved = UiPrefs.get_value("options", {})
	if not (saved is Dictionary):
		return
	var od: Dictionary = UiData.options()
	for k in saved:
		if od.has(k):
			var sv = saved[k]
			if k == "reduce_flashing" and UiData.rf_locked():
				sv = true   # a saved Off from before the lock is ignored
			_saved_opts[k] = sv
			if k == "camera_split_line" and not UiData.feature("split_line_choice"):
				continue   # the row is not offered in this build: the camera hears Standard, and the saved choice stays in the file for a build that offers it
			set_option(k, sv)


func _settings_row(i: int) -> Dictionary:
	UiSettings.two_humans = _humans() >= 2
	UiSettings.lone_foe = _lone_foe()
	var rws: Array = UiSettings.rows()
	return rws[i] if i >= 0 and i < rws.size() else {}


func _settings_step(i: int, dir: int) -> void:
	var r: Dictionary = _settings_row(i)
	if r.is_empty() or not bool(r["enabled"]) or r["kind"] == UiSettings.BUTTON or r["kind"] == UiSettings.HEADING:
		return
	var v = UiSettings.stepped(r, opts, dir)
	# A toggle flips, a slider stops at its ends, a choice cycles.
	settings_set(str(r["key"]), v)


func _settings_accept(i: int) -> void:
	var r: Dictionary = _settings_row(i)
	if r.is_empty() or not bool(r["enabled"]):
		return
	match r["kind"]:
		UiSettings.TOGGLE:
			_settings_step(i, 1)
		UiSettings.CHOICE:
			_settings_step(i, 1)
		UiSettings.BUTTON:
			if str(r["action"]) == "photo_notice":
				show_photo_notice(false)   # the same text read again, over the Settings screen: it gives it back when closed
			elif str(r["action"]) == "remap":
				show_remap()
			elif str(r["action"]) == "remap_two":
				show_remap("", 1)
			else:
				settings_action_requested.emit(str(r["action"]))


## One of "up", "down", "left", "right", "accept", "page_up", "page_down", "home", "end", "close" (what a key, a pad button or a stick push does).
func settings_action(act: String) -> void:
	if not _set_open:
		return
	AudioVoices.ui("back" if act == "close" else ("confirm" if act == "accept" else "move"))
	var fo: Array = UiSettings.focusable(UiSettings.rows())
	var at: int = fo.find(_set_focus)
	match act:
		"close":
			hide_settings()
			return
		"up", "down", "page_up", "page_down", "home", "end":
			if fo.is_empty():
				return
			var n: int = fo.size()
			var jump: int = 5 if act.begins_with("page") else 1
			match act:
				"up", "page_up":
					at = maxi(at - jump, 0) if at >= 0 else 0
				"down", "page_down":
					at = mini(at + jump, n - 1) if at >= 0 else 0
				"home":
					at = 0
				"end":
					at = n - 1
			_set_focus = int(fo[at])
			_set_scroll = UiSettings.scroll_to(settings_plan(), _set_focus, _set_scroll)
		"tab_prev", "tab_next":
			var tp: Dictionary = settings_plan()
			if (tp.get("tabs", []) as Array).is_empty():
				settings_action("page_up" if act == "tab_prev" else "page_down")   # the old card has no tabs: LB and RB page through the rows as before
				return
			var tabs: Array = tp["tabs"]
			var nxt: int = posmod(int(tp["tab_active"]) + (1 if act == "tab_next" else -1), tabs.size())
			_settings_to_tab(int(tabs[nxt]["idx"]))
		"left":
			_settings_step(_set_focus, -1)
		"right":
			_settings_step(_set_focus, 1)
		"accept":
			_settings_accept(_set_focus)
	_l_settings.invalidate()


## The Rail's tabs: focus the first row of a section and scroll its heading to the top of the rows.
func _settings_to_tab(heading_idx: int) -> void:
	var p: Dictionary = settings_plan()
	var fo: Array = UiSettings.focusable(UiSettings.rows())
	for f in fo:
		if int(f) > heading_idx:
			_set_focus = int(f)
			break
	var rws: Array = p["rows"]
	if heading_idx >= 0 and heading_idx < rws.size():
		_set_scroll = clampf(float((rws[heading_idx] as Dictionary)["y"]), 0.0, float(p["max_scroll"]))
	_l_settings.invalidate()


func _settings_scroll_by(px: float) -> void:
	var p: Dictionary = settings_plan()
	_set_scroll = clampf(_set_scroll + px, 0.0, float(p["max_scroll"]))
	_l_settings.invalidate()


## Scroll the foot's help by whole lines when it is longer than the foot; a step past the end goes back to the top. False when it fits.
func _settings_help_by(pos: Vector2, lines: int, wrap: bool) -> bool:
	var p: Dictionary = settings_plan()
	var mx: int = int(UiSettings.help_wrap(p)["max"])
	if mx <= 0 or not (p["footer"] as Rect2).has_point(pos):
		return false
	var n: int = _set_help_scroll + lines
	_set_help_scroll = (posmod(n, mx + 1) if wrap else clampi(n, 0, mx))
	_l_settings.invalidate()
	return true


func _settings_press(pos: Vector2) -> void:
	if _settings_help_by(pos, 1, true):
		_set_drag = {}
		return
	var p: Dictionary = settings_plan()
	var h: Dictionary = UiSettings.hit(p, pos)
	_set_drag = {}
	if h.is_empty():
		return
	var part: String = str(h["part"])
	if part == "close" or part == "tab" or part == "track":
		AudioVoices.ui("back" if part == "close" else "move")
	if part == "close":
		hide_settings()
		return
	if part == "tab":
		_settings_to_tab(int(h["row"]))
		return
	var i: int = int(h["row"])
	if i >= 0 and part != "off":
		_set_focus = i
	if part == "track":
		var rec: Dictionary = (p["rows"] as Array)[i]
		var r: Dictionary = _settings_row(i)
		settings_set(str(r["key"]), UiSettings.slider_at(r, rec["ctl"]["track"], pos.x))
		_set_drag = {"mode": "slider", "row": i}
		return
	_set_drag = {"mode": "tap" if i >= 0 and part != "body" else "scroll", "row": i, "part": part, "y0": pos.y, "scroll0": _set_scroll, "moved": false}
	_l_settings.invalidate()


func _settings_motion(pos: Vector2) -> void:
	if _set_drag.is_empty():
		return
	if str(_set_drag["mode"]) == "slider":
		var p: Dictionary = settings_plan()
		var i: int = int(_set_drag["row"])
		var r: Dictionary = _settings_row(i)
		var rec: Dictionary = (p["rows"] as Array)[i]
		settings_set(str(r["key"]), UiSettings.slider_at(r, rec["ctl"]["track"], pos.x))
		return
	var dy: float = pos.y - float(_set_drag["y0"])
	if absf(dy) > maxf(10.0 * dp, 8.0):
		_set_drag["moved"] = true
	if bool(_set_drag["moved"]):
		var p2: Dictionary = settings_plan()
		_set_scroll = clampf(float(_set_drag["scroll0"]) - dy, 0.0, float(p2["max_scroll"]))
		_l_settings.invalidate()


func _settings_release() -> void:
	var d: Dictionary = _set_drag
	_set_drag = {}
	if d.is_empty() or str(d["mode"]) != "tap" or bool(d["moved"]):
		return
	var i: int = int(d["row"])
	if ["minus", "left", "plus", "right", "tap", "button", "row"].has(str(d["part"])):
		AudioVoices.ui("confirm" if ["tap", "button", "row"].has(str(d["part"])) else "move")
	match str(d["part"]):
		"minus", "left":
			_settings_step(i, -1)
		"plus", "right":
			_settings_step(i, 1)
		"tap", "button", "row":
			_settings_accept(i)
	_l_settings.invalidate()


func _settings_input(event: InputEvent) -> void:
	if event is InputEventKey:
		_set_device = "kbd"
		if event.pressed:
			var act := ""
			match event.keycode:
				KEY_UP, KEY_W:
					act = "up"
				KEY_DOWN, KEY_S, KEY_TAB:
					act = "down"
				KEY_LEFT, KEY_A:
					act = "left"
				KEY_RIGHT, KEY_D:
					act = "right"
				KEY_PAGEUP:
					act = "page_up"
				KEY_PAGEDOWN:
					act = "page_down"
				KEY_Q:
					act = "tab_prev" if (not event.echo and UiRail.usable(layout.vp, bool(opts["touch_ui"]))) else ""   # the Rail's tabs; with the Rail off Q and E do nothing, as before
				KEY_E:
					act = "tab_next" if (not event.echo and UiRail.usable(layout.vp, bool(opts["touch_ui"]))) else ""
				KEY_HOME:
					act = "home"
				KEY_END:
					act = "end"
				KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
					act = "accept" if not event.echo else ""
				KEY_ESCAPE:
					act = "close" if not event.echo else ""
			if act != "":
				settings_action(act)
	elif event is InputEventJoypadButton:
		_set_device = "pad"
		if event.pressed:
			match event.button_index:
				JOY_BUTTON_DPAD_UP:
					settings_action("up")
				JOY_BUTTON_DPAD_DOWN:
					settings_action("down")
				JOY_BUTTON_DPAD_LEFT:
					settings_action("left")
				JOY_BUTTON_DPAD_RIGHT:
					settings_action("right")
				JOY_BUTTON_A:
					settings_action("accept")
				JOY_BUTTON_LEFT_SHOULDER:
					settings_action("tab_prev")   # the Rail's previous tab; without tabs, a page up as before
				JOY_BUTTON_RIGHT_SHOULDER:
					settings_action("tab_next")
				JOY_BUTTON_B, JOY_BUTTON_START:
					settings_action("close")
	elif event is InputEventJoypadMotion:
		var ax: int = event.axis
		if ax == JOY_AXIS_LEFT_X or ax == JOY_AXIS_LEFT_Y:
			var v: float = event.axis_value
			var was: int = int(_set_axis.get(ax, 0))
			var now: int = 0
			if v > 0.6:
				now = 1
			elif v < -0.6:
				now = -1
			elif absf(v) > 0.3:
				now = was   # inside the hysteresis band: no new push
			if now != was:
				_set_axis[ax] = now
				if now != 0:
					_set_device = "pad"
					settings_action(("right" if now > 0 else "left") if ax == JOY_AXIS_LEFT_X else ("down" if now > 0 else "up"))
	elif event is InputEventMouseButton:
		_set_device = "kbd"
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_settings_press(event.position)
			else:
				_settings_release()
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			if not _settings_help_by(event.position, -1, false):
				_settings_scroll_by(-maxf(48.0 * dp, 44.0) * 1.2)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if not _settings_help_by(event.position, 1, false):
				_settings_scroll_by(maxf(48.0 * dp, 44.0) * 1.2)
	elif event is InputEventMouseMotion:
		if (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			_settings_motion(event.position)
	get_viewport().set_input_as_handled()


# --- The Remap controls screen (docs/ui/hud-spec.md section 27) ----------------------------------------------------------------

## Open the Remap controls screen (from the Settings entry; the host may also call it). `layout_id` is a keyboard or pad preset; "" picks the
## first human's own. While it is open the HUD takes every key, pad button and click. Opened without Settings under it, it opens Settings too
## (the host's pause handling is then the same) and closing it closes both.
func show_remap(layout_id: String = "", player: int = 0) -> void:
	if _rm_open or _howto_open or _fb_open:
		return
	if not _set_open:
		show_settings()
		if not _set_open:
			return
		_rm_direct = true
	else:
		_rm_direct = false
	var ids: Array = UiRemapModel.layouts()
	if layout_id == "" or not ids.has(layout_id):
		layout_id = "kb-solo"
		# The layout of the player asked for (player two: slot 1), else the first human's.
		var order: Array = [hub.models[player]] if (player >= 0 and player < hub.models.size() and not (hub.models[player] as UiFighterModel).ai) else hub.models
		for m in order:
			if not m.ai:
				var pid: String = UiHints.preset_id(m, _o())
				layout_id = pid if ids.has(pid) else (str(opts["pad_preset"]) if m.device != "" and m.device != "kbd" and m.device != "touch" else "kb-solo")
				break
	_rm_open = true
	_rm_slot = clampi(player, 0, 1) if _humans() >= 2 else 0
	_rm_layout = layout_id
	_rm_focus = _rm_first_focus()
	_rm_scroll = 0.0
	_rm_mode = "list"
	_rm_status = ""
	_rm_drag = {}
	_l_settings.update_sig(null)
	_l_remap.invalidate()


func hide_remap() -> void:
	if not _rm_open:
		return
	_rm_open = false
	_rm_mode = "list"
	_rm_drag = {}
	_l_remap.update_sig(null)
	_l_settings.invalidate()
	if _rm_direct:
		_rm_direct = false
		hide_settings()


func is_remap_open() -> bool:
	return _rm_open


func remap_layout() -> String:
	return _rm_layout


func remap_mode() -> String:
	return _rm_mode


func _rm_words() -> Dictionary:
	return UiData.settings().get("remap", {})


func _rm_fam() -> String:
	var p: Dictionary = UiRemapModel.preset(_rm_layout, _rm_slot)
	if str(p.get("device", "")) == "kb":
		return "kbd"
	var dev: String = _howto_device()
	return dev if dev != "kbd" and dev != "touch" and dev != "" else UiRail.pad_family


func _rm_is_kb() -> bool:
	return str(UiRemapModel.preset(_rm_layout, _rm_slot).get("device", "")) == "kb"


## What a control is called in a sentence: a key by its name, a pad control by the words in settings.json.
func _rm_control_word(control: String) -> String:
	var name: String = control.get_slice(":", 1)
	if control.begins_with("kb:"):
		return UiGlyphs.key_label(name)
	return str((_rm_words().get("controls", {}) as Dictionary).get(name, name))


## Whether the player the Remap screen is editing has chosen toggle for this action's button (Settings, hold or toggle): read from the options, never written.
func _rm_toggle(action: String) -> bool:
	if not UiHints.STYLE_OPTION.has(action):
		return false
	return str(opts.get(str(UiHints.STYLE_OPTION[action]) + ("_p2" if _rm_slot == 1 else ""), "hold")) == "toggle"


func _rm_action_word(id: String) -> String:
	var a: String = id.get_slice("#", 0)
	var sw: Dictionary = UiStance.remap_words(a, _rm_toggle(a))   # a stance button is named for its stance once the stance is live
	if sw.has("label"):
		return str(sw["label"])
	if UiStance.three() and ["heavy", "signature"].has(a):
		return UiData.t("prompt.three_remap_" + a)   # Y reads Medium and B reads Heavy (the action ids stay)
	var named: String = str((_rm_words().get("actions", {}) as Dictionary).get(a, ""))
	return named if named != "" else (_rm_term(a, false) if _rm_term(a, false) != "" else a)


## A word of the Remap screen that is not in the action table (the right-hand attacks' strike key and brace key): terms.json prompt.remap_<action>, "" when there is none.
func _rm_term(action: String, help: bool) -> String:
	var key: String = "prompt.remap_" + action + ("_help" if help else "")
	var v: String = UiData.t(key)
	return "" if v == key else v


## The name of a layout on the Remap screen. A swapped layout the data derives from a pad layout (`arena-swapped`) is its layout's name and the word swapped.
func _rm_layout_word(id: String) -> String:
	var lw: Dictionary = _rm_words().get("layouts", {})
	if lw.has(id):
		return str(lw[id])
	if id.ends_with("-swapped"):
		return UiData.t("prompt.remap_swapped").replace("{layout}", str(lw.get(id.trim_suffix("-swapped"), id.trim_suffix("-swapped"))))
	return id


## The layout chooser's words: the data's names, and a derived swapped layout named from its pad layout.
func _rm_layout_words(ids: Array) -> Dictionary:
	var out: Dictionary = (_rm_words().get("layouts", {}) as Dictionary).duplicate()
	for id in ids:
		out[str(id)] = _rm_layout_word(str(id))
	return out


## The screen's rows: the layout chooser, a row per entry with the controls it has now, and Reset.
func _rm_rows() -> Array:
	var w: Dictionary = _rm_words()
	var ids: Array = UiRemapModel.layouts()
	var out: Array = []
	out.append({"kind": UiSettings.CHOICE, "key": "layout", "label": str(w.get("layout", "Layout")), "help": str(w.get("layout_help", "")), "enabled": true,
		"o": {"choices": ids, "default": ids[0] if not ids.is_empty() else ""}, "words": _rm_layout_words(ids)})
	if _humans() >= 2:
		out.append({"kind": UiSettings.CHOICE, "key": "slot", "label": UiData.t("prompt.remap_player"), "help": "", "enabled": true,
			"o": {"choices": [0, 1], "default": 0}, "words": {"0": UiData.t("prompt.remap_p1"), "1": UiData.t("prompt.remap_p2")}})
	var p: Dictionary = UiRemapModel.preset(_rm_layout, _rm_slot)
	var fam: String = _rm_fam()
	var style: String = str(opts["glyph_style"])
	for e in UiRemapModel.rows(p):
		var specs: Array = []
		for c in e["controls"]:
			if not specs.is_empty() and str(e["action"]) != "move":
				specs.append({"kind": "plus", "label": "+"})
			specs.append(UiGlyphs.spec_control(str(c), fam, style))
		out.append({"kind": UiSettings.BIND, "key": str(e["id"]), "label": _rm_action_word(str(e["action"])), "help": str(UiStance.remap_words(str(e["action"]), _rm_toggle(str(e["action"]))).get("help", (w.get("helps_toggle", {}) as Dictionary).get(str(e["action"]), (w.get("helps", {}) as Dictionary).get(str(e["action"]), "")) if _rm_toggle(str(e["action"])) else (w.get("helps", {}) as Dictionary).get(str(e["action"]), ""))),
			"enabled": not bool(e["fixed"]), "specs": specs})
		if str(out.back()["help"]) == "":
			out.back()["help"] = _rm_term(str(e["action"]), true)
		if _rm_is_kb():   # a keyboard layout's own keys, where the line names controller buttons
			var act: String = str(e["action"])
			var keys_help: String = UiKeyWords.remap_help(act, _rm_toggle(act), str(UiStance.remap_words(act, _rm_toggle(act)).get("help", "")) != "", _rm_layout, _rm_slot)
			if keys_help != "":
				out.back()["help"] = keys_help
	out.append({"kind": UiSettings.BUTTON, "key": "", "action": "reset", "label": str(w.get("reset", "Reset")), "value": str(w.get("reset_button", "Reset")),
		"help": str(w.get("reset_help", "")), "enabled": true})
	return out


func _rm_status_text() -> String:
	var w: Dictionary = _rm_words()
	match _rm_mode:
		"capture":
			if _rm_status != "":
				return _rm_status   # a refusal ("kept for the game") stays up until the next press
			var key: String = "capture_key" if _rm_is_kb() else "capture_pad"
			var act: String = _rm_action_word(_rm_entry)
			if _rm_entry == "move":
				act += " " + str((w.get("move_steps", {}) as Dictionary).get(UiRemapModel.MOVE_STEPS[mini(_rm_keys.size(), 3)], ""))
			return str(w.get(key, "")).replace("{action}", act)
		"confirm":
			return str(w.get("conflict", "")).replace("{control}", _rm_control_word(str(_rm_pending["control"]))).replace("{other}", _rm_action_word(str(_rm_pending["with"])))
	return _rm_status


func remap_plan() -> Dictionary:
	var w: Dictionary = _rm_words()
	var rws: Array = _rm_rows()
	var cap := -1
	if _rm_mode == "capture" or _rm_mode == "confirm":
		for i in range(rws.size()):
			if rws[i]["kind"] == UiSettings.BIND and str(rws[i]["key"]) == _rm_entry:
				cap = i
	var conf: Array = []
	if _rm_mode == "capture":
		conf = [str(w.get("cancel", "CANCEL"))]
	elif _rm_mode == "confirm":
		conf = [str(w.get("swap", "SWAP")), str(w.get("cancel", "CANCEL"))]
	var hint: String = str(w.get("hint_pad" if _set_device != "kbd" else "hint_keys", ""))
	if _set_device != "kbd" and not UiRail.pad_lettered():
		hint = UiData.t("prompt.remap_hint_pad_other")   # RL-555
	if _rm_mode != "list":
		hint = ""
	var st := {"rows": rws, "focus": _rm_focus, "scroll": _rm_scroll, "device": _set_device, "title": str(w.get("title", "REMAP CONTROLS")), "hint_text": hint,
		"status": _rm_status_text(), "confirm": conf, "capture": cap, "capture_word": str(w.get("capture_word", "..."))}
	var p: Dictionary = UiSettings.plan(layout.vp, layout.s, dp, bool(opts["touch_ui"]), st, {"layout": _rm_layout, "slot": _rm_slot})
	var fl: int = int(p["help_lines"])
	if fl != _rm_foot:   # as the Settings foot: a longer help or status grows it, the focused row stays in the body
		_rm_foot = fl
		if _rm_focus >= 0:
			var sc: float = UiSettings.scroll_to(p, _rm_focus, float(p["scroll"]))
			if not is_equal_approx(sc, _rm_scroll):
				_rm_scroll = sc
				st["scroll"] = _rm_scroll
				p = UiSettings.plan(layout.vp, layout.s, dp, bool(opts["touch_ui"]), st, {"layout": _rm_layout, "slot": _rm_slot})
	return p


func _remap_sig() -> Array:
	return UiSettings.sig(remap_plan(), opts, bool(opts["touch_ui"])) + [_rm_layout, _rm_mode, _set_device]


func _paint_remap(ci: CanvasItem) -> void:
	if _rm_open:
		UiSettings.draw(ci, remap_plan(), {"layout": _rm_layout, "slot": _rm_slot})


## The first row an action can be captured on (the layout chooser is row 0).
func _rm_first_focus() -> int:
	var rws: Array = _rm_rows()
	for i in range(1, rws.size()):
		if rws[i]["kind"] == UiSettings.BIND and bool(rws[i]["enabled"]):
			return i
	return 0


func _rm_focusable() -> Array:
	return UiSettings.focusable(_rm_rows())


func _rm_row_index(id: String) -> int:
	var rws: Array = _rm_rows()
	for i in range(rws.size()):
		if rws[i]["kind"] == UiSettings.BIND and str(rws[i]["key"]) == id:
			return i
	return -1


func _rm_set_layout(id: String) -> void:
	if id == _rm_layout:
		return
	_rm_layout = id
	_rm_mode = "list"
	_rm_status = ""
	_rm_scroll = 0.0
	_rm_focus = _rm_first_focus()
	_l_remap.invalidate()


## Whose layout the screen edits: switch player, and show that player's own layout (what their device and options say).
func _rm_set_slot(slot: int) -> void:
	slot = clampi(slot, 0, 1)
	if slot == _rm_slot:
		return
	_rm_slot = slot
	var ids: Array = UiRemapModel.layouts()
	if slot < hub.models.size():
		var pid: String = UiHints.preset_id(hub.models[slot], _o())
		if ids.has(pid):
			_rm_layout = pid
	_rm_mode = "list"
	_rm_status = ""
	_rm_scroll = 0.0
	_rm_focus = _rm_first_focus()
	_l_remap.invalidate()


func _rm_cycle_slot(dir: int) -> void:
	_rm_set_slot(posmod(_rm_slot + dir, 2))


func _rm_cycle_layout(dir: int) -> void:
	var ids: Array = UiRemapModel.layouts()
	var at: int = ids.find(_rm_layout)
	_rm_set_layout(str(ids[posmod(at + dir, ids.size())]))


## Commit a changed layout: applied to the data and saved to the player's file (UiRemapModel.commit), so every reader of the effective
## preset follows, and announced for the host to rebuild the hub's layouts (SimInputHub.reload_layouts).
func _rm_commit(ovr: Array) -> void:
	UiRemapModel.commit(_rm_layout, ovr, _rm_slot)
	remap_changed.emit(_rm_layout, ovr)
	remap_slot_changed.emit(_rm_layout, ovr, _rm_slot)
	_l_remap.invalidate()
	_l_hints_invalidate()


## The legend, the prompt row and the card read the layout's bindings: ask them to redraw.
func _l_hints_invalidate() -> void:
	for l in _l_hints:
		l.invalidate()
	for l in _l_prompts:
		l.invalidate()
	if _l_howto != null:
		_l_howto.invalidate()


func _rm_start_capture(id: String) -> void:
	_rm_mode = "capture"
	_rm_entry = id
	_rm_keys = []
	_rm_status = ""
	_rm_pending = {}
	_l_remap.invalidate()


func _rm_cancel() -> void:
	if _rm_mode == "list":
		return
	_rm_mode = "list"
	_rm_status = str(_rm_words().get("cancelled", ""))
	_l_remap.invalidate()


## A key or button was pressed while a control is wanted: bind it, ask about a swap, or say why not.
func _rm_try(control: String) -> void:
	if _rm_entry == "move":
		_rm_try_move(control)
		return
	var w: Dictionary = _rm_words()
	var res: Dictionary = UiRemapModel.attempt(_rm_layout, _rm_entry, control, false, _rm_slot)
	var word: String = _rm_control_word(control)
	_rm_status = ""
	match str(res["status"]):
		"ok":
			_rm_commit(res["overrides"])
			_rm_finish(control)
		"same":
			_rm_finish(control, true)
		"conflict":
			_rm_pending = {"control": control, "with": str(res["with"])}
			_rm_mode = "confirm"
		"reserved":
			_rm_status = str(w.get("reserved", "")).replace("{control}", word)
		"pair":
			_rm_status = str(w.get("pair", "")).replace("{control}", word)
		"wrong_device":
			_rm_status = str(w.get("wrong_device_kb" if _rm_is_kb() else "wrong_device_pad", ""))
	_l_remap.invalidate()


## One key of Fly's four: checked at once, collected in order, and when the fourth is in all four are rebound together (no swap for a move key).
func _rm_try_move(control: String) -> void:
	var w: Dictionary = _rm_words()
	var word: String = _rm_control_word(control)
	_rm_status = ""
	var res: Dictionary = UiRemapModel.check_move_key(_rm_layout, _rm_keys, control, _rm_slot)
	match str(res["status"]):
		"ok":
			_rm_keys.append(control)
			if _rm_keys.size() == 4:
				var all: Dictionary = UiRemapModel.attempt_move(_rm_layout, _rm_keys, _rm_slot)
				var keys: Array = _rm_keys.duplicate()
				_rm_keys = []
				match str(all["status"]):
					"ok":
						_rm_commit(all["overrides"])
						_rm_finish(_rm_keys_word(keys))
					"same":
						_rm_finish(_rm_keys_word(keys), true)
					"taken":
						_rm_status = str(w.get("taken", "")).replace("{control}", _rm_control_word(str(all.get("control", control)))).replace("{other}", _rm_action_word(str(all["with"])))
					"pair":
						_rm_status = str(w.get("pair", "")).replace("{control}", word)
					_:
						_rm_status = str(w.get("reserved", "")).replace("{control}", word)
		"taken":
			_rm_status = str(w.get("taken", "")).replace("{control}", word).replace("{other}", _rm_action_word(str(res["with"])))
		"twice":
			_rm_status = str(w.get("twice", ""))
		"reserved":
			_rm_status = str(w.get("reserved", "")).replace("{control}", word)
		"pair":
			_rm_status = str(w.get("pair", "")).replace("{control}", word)
		"wrong_device":
			_rm_status = str(w.get("wrong_device_kb", ""))
	_l_remap.invalidate()


func _rm_keys_word(keys: Array) -> String:
	var parts := PackedStringArray()
	for k in keys:
		parts.append(_rm_control_word(str(k)))
	return " ".join(parts)


func _rm_finish(control: String, same: bool = false) -> void:
	var w: Dictionary = _rm_words()
	_rm_mode = "list"
	_rm_status = str(w.get("same" if same else "done", "")).replace("{action}", _rm_action_word(_rm_entry)).replace("{control}", control if _rm_entry == "move" else _rm_control_word(control))
	var at: int = _rm_row_index(_rm_entry)
	if at >= 0:
		_rm_focus = at


func _rm_answer_swap() -> void:
	if _rm_mode != "confirm":
		return
	var control: String = str(_rm_pending["control"])
	var res: Dictionary = UiRemapModel.attempt(_rm_layout, _rm_entry, control, true, _rm_slot)
	_rm_pending = {}
	if str(res["status"]) == "ok":
		_rm_commit(res["overrides"])
		_rm_finish(control)
	else:
		_rm_mode = "list"
		_rm_status = str(_rm_words().get("reserved", "")).replace("{control}", _rm_control_word(control))
	_l_remap.invalidate()


func _rm_reset() -> void:
	_rm_commit([])
	_rm_status = str(_rm_words().get("reset_done", "")).replace("{layout}", _rm_layout_word(_rm_layout))
	_l_remap.invalidate()


func _rm_accept(i: int) -> void:
	var rws: Array = _rm_rows()
	if i < 0 or i >= rws.size():
		return
	var r: Dictionary = rws[i]
	match r["kind"]:
		UiSettings.CHOICE:
			if str(r["key"]) == "slot":
				_rm_cycle_slot(1)
			else:
				_rm_cycle_layout(1)
		UiSettings.BIND:
			_rm_focus = i
			_rm_start_capture(str(r["key"]))
		UiSettings.BUTTON:
			_rm_reset()


## One of "up", "down", "left", "right", "accept", "page_up", "page_down", "home", "end", "close", "swap", "cancel".
func remap_action(act: String) -> void:
	if not _rm_open:
		return
	if _rm_mode == "capture":
		if act == "cancel" or act == "close":
			_rm_cancel()
		return
	if _rm_mode == "confirm":
		if act == "accept" or act == "swap":
			_rm_answer_swap()
		elif act == "cancel" or act == "close":
			_rm_cancel()
		return
	var fo: Array = _rm_focusable()
	var at: int = fo.find(_rm_focus)
	match act:
		"close":
			hide_remap()
			return
		"up", "down", "page_up", "page_down", "home", "end":
			if fo.is_empty():
				return
			var n: int = fo.size()
			var jump: int = 5 if act.begins_with("page") else 1
			match act:
				"up", "page_up":
					at = maxi(at - jump, 0) if at >= 0 else 0
				"down", "page_down":
					at = mini(at + jump, n - 1) if at >= 0 else 0
				"home":
					at = 0
				"end":
					at = n - 1
			_rm_focus = int(fo[at])
			_rm_scroll = UiSettings.scroll_to(remap_plan(), _rm_focus, _rm_scroll)
		"left", "right":
			var step: int = -1 if act == "left" else 1
			var rws0: Array = _rm_rows()
			if _rm_focus >= 0 and _rm_focus < rws0.size() and str(rws0[_rm_focus]["key"]) == "slot":
				_rm_cycle_slot(step)
			else:
				_rm_cycle_layout(step)
		"accept":
			_rm_accept(_rm_focus)
	_l_remap.invalidate()


func _rm_press(pos: Vector2) -> void:
	var p: Dictionary = remap_plan()
	var h: Dictionary = UiSettings.hit(p, pos)
	_rm_drag = {}
	if h.is_empty():
		return
	var part: String = str(h["part"])
	var i: int = int(h["row"])
	if part == "close":
		if _rm_mode != "list":
			_rm_cancel()
		hide_remap()
		return
	if part == "confirm":
		var labels: Array = p["confirm_labels"]
		var swap_word: String = str(_rm_words().get("swap", "SWAP"))
		if _rm_mode == "confirm" and str(labels[i]) == swap_word:
			_rm_answer_swap()
		else:
			_rm_cancel()
		return
	if _rm_mode != "list":
		return
	if i >= 0 and part != "off":
		_rm_focus = i
	_rm_drag = {"mode": "tap" if (i >= 0 and part != "body") else "scroll", "row": i, "part": part, "y0": pos.y, "scroll0": _rm_scroll, "moved": false}
	_l_remap.invalidate()


func _rm_motion(pos: Vector2) -> void:
	if _rm_drag.is_empty():
		return
	var dy: float = pos.y - float(_rm_drag["y0"])
	if absf(dy) > maxf(10.0 * dp, 8.0):
		_rm_drag["moved"] = true
	if bool(_rm_drag["moved"]):
		_rm_scroll = clampf(float(_rm_drag["scroll0"]) - dy, 0.0, float(remap_plan()["max_scroll"]))
		_l_remap.invalidate()


func _rm_release() -> void:
	var d: Dictionary = _rm_drag
	_rm_drag = {}
	if d.is_empty() or str(d["mode"]) != "tap" or bool(d["moved"]) or _rm_mode != "list":
		return
	var i: int = int(d["row"])
	var is_slot: bool = str((_rm_rows()[i] as Dictionary).get("key", "")) == "slot" if i >= 0 and i < _rm_rows().size() else false
	match str(d["part"]):
		"left":
			if is_slot:
				_rm_cycle_slot(-1)
			else:
				_rm_cycle_layout(-1)
		"right":
			if is_slot:
				_rm_cycle_slot(1)
			else:
				_rm_cycle_layout(1)
		"tap", "button", "row":
			_rm_accept(i)
	_l_remap.invalidate()


func _remap_input(event: InputEvent) -> void:
	var capturing: bool = _rm_mode == "capture"
	if event is InputEventKey:
		_set_device = "kbd"
		if event.pressed and not event.echo:
			var code: String = RenderKeys.code(event)
			if capturing:
				if code == "Escape":
					remap_action("cancel")
				elif _rm_is_kb():
					_rm_try("kb:" + code)
			else:
				var act := ""
				match event.keycode:
					KEY_UP, KEY_W:
						act = "up"
					KEY_DOWN, KEY_S, KEY_TAB:
						act = "down"
					KEY_LEFT, KEY_A:
						act = "left"
					KEY_RIGHT, KEY_D:
						act = "right"
					KEY_PAGEUP:
						act = "page_up"
					KEY_PAGEDOWN:
						act = "page_down"
					KEY_HOME:
						act = "home"
					KEY_END:
						act = "end"
					KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
						act = "accept"
					KEY_ESCAPE:
						act = "close"
				if act != "":
					remap_action(act)
	elif event is InputEventJoypadButton:
		_set_device = "pad"
		if event.pressed and not capturing and pad_slot_fn.is_valid() and _humans() >= 2:
			var who: int = int(pad_slot_fn.call(event.device))
			if who == 0 or who == 1:
				_rm_set_slot(who)
		if event.pressed:
			if capturing:
				var ctl: String = SimInputNames.pad_control_from_event(event)
				if ctl == "pad:start":
					remap_action("cancel")
				elif ctl != "" and not _rm_is_kb():
					_rm_try(ctl)
			else:
				match event.button_index:
					JOY_BUTTON_DPAD_UP:
						remap_action("up")
					JOY_BUTTON_DPAD_DOWN:
						remap_action("down")
					JOY_BUTTON_DPAD_LEFT:
						remap_action("left")
					JOY_BUTTON_DPAD_RIGHT:
						remap_action("right")
					JOY_BUTTON_A:
						remap_action("accept")
					JOY_BUTTON_LEFT_SHOULDER:
						remap_action("page_up")
					JOY_BUTTON_RIGHT_SHOULDER:
						remap_action("page_down")
					JOY_BUTTON_B, JOY_BUTTON_START:
						remap_action("close")
	elif event is InputEventJoypadMotion:
		var ax: int = event.axis
		if capturing and not _rm_is_kb():
			var tctl: String = SimInputNames.pad_control_from_event(event)
			if tctl != "":
				_set_device = "pad"
				_rm_try(tctl)
		elif not capturing and (ax == JOY_AXIS_LEFT_X or ax == JOY_AXIS_LEFT_Y):
			var v: float = event.axis_value
			var was: int = int(_set_axis.get(ax, 0))
			var now: int = 0
			if v > 0.6:
				now = 1
			elif v < -0.6:
				now = -1
			elif absf(v) > 0.3:
				now = was
			if now != was:
				_set_axis[ax] = now
				if now != 0:
					_set_device = "pad"
					remap_action(("right" if now > 0 else "left") if ax == JOY_AXIS_LEFT_X else ("down" if now > 0 else "up"))
	elif event is InputEventMouseButton:
		_set_device = "kbd"
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_rm_press(event.position)
			else:
				_rm_release()
		elif event.pressed and (event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN) and _rm_mode == "list":
			var step: float = maxf(48.0 * dp, 44.0) * 1.2
			_rm_scroll = clampf(_rm_scroll + (step if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -step), 0.0, float(remap_plan()["max_scroll"]))
			_l_remap.invalidate()
	elif event is InputEventMouseMotion:
		if (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			_rm_motion(event.position)
	get_viewport().set_input_as_handled()


# --- The feedback panel (docs/ui/hud-spec.md section 20) ----------------------------------------------------------------------

## Open the feedback panel. `context` is "pause" (from the pause menu) or "match_end" (from the pill after a KO). While it is open the
## HUD takes every key and click, like the How to play card: the host pauses the sim on feedback_opened and restores the pause it
## found on feedback_closed. Nothing is sent anywhere: COPY REPORT puts plain text on the clipboard.
func show_feedback(context: String = "pause") -> void:
	if _fb_open or _howto_open or _set_open or _notice_open or _turn_open:
		return
	_fb_open = true
	_fb_context = context
	_fb_state = UiFeedback.STATE_WRITE
	_fb_status_ok = false
	_fb_issue = {}
	_fb_opened = false
	_fb_tags = {}
	_fb_focus = 0
	_fb_pad = _set_device == "pad"
	_fb_axis = {}
	_fb_text.text = ""
	UiWebClip.install(hide_feedback)
	_fb_place()
	_fb_sync()
	_l_fb.invalidate()
	feedback_opened.emit(context)


func hide_feedback() -> void:
	if not _fb_open:
		return
	_fb_open = false
	_fb_text.visible = false
	_fb_prev.visible = false
	_fb_text.release_focus()
	UiWebClip.clear()
	_l_fb.update_sig(null)
	feedback_closed.emit()


func is_feedback_open() -> bool:
	return _fb_open


func toggle_feedback_tag(id: String) -> void:
	if _fb_open and _fb_state == UiFeedback.STATE_WRITE:
		_fb_tags[id] = not bool(_fb_tags.get(id, false))
		_fb_sync()
		_l_fb.invalidate()


func feedback_selected_tags() -> Array:
	var out: Array = []
	for t in UiFeedback.tag_list():
		if bool(_fb_tags.get(str(t["id"]), false)):
			out.append(str(t["id"]))
	return out


## The report's Setup line, the part UI knows: who is in the match and on what. A Pile-On names the mode, the wave and the players in it: the pack's bodies (the training fighter's data, named by their data id) and
## an empty seat (the computer's fighter, parked out of sight) are nobody's opponent and are not listed.
func report_setup() -> String:
	var pile: bool = not hub.horde.is_empty()
	var parts: PackedStringArray = []
	for i in range(hub.models.size()):
		if pile and (i >= 2 or hub.horde_away(i)):
			continue
		var m: UiFighterModel = hub.models[i]
		parts.append("%s (%s)" % [m.name, UiFeedback.word("ai") if m.ai else UiFeedback.word("you") + (", " + m.device if m.device != "" else "")])
	if not pile:
		return " vs ".join(parts)
	var head: String = UiData.t("prompt.horde_label")
	var wave: int = int(hub.horde.get("wave", 0))
	if wave > 0:
		var total: int = hub.wave_total(wave)
		head += ", " + (UiData.t("prompt.horde_last") if wave >= total else UiData.fmt("prompt.horde_wave", {"n": wave, "total": total}))
	return "%s: %s" % [head, ", ".join(parts)]


## True while the split screen's two panes are apart, which is what a report means by "split screen" (the game keeps the panes' machinery ready in every match, apart or not).
func split_open() -> bool:
	return UiSplit.divider_active(_split)


## What the report says about this match: the host's context over the build's own info, with the HUD's own facts as the fallback.
func feedback_context() -> Dictionary:
	var ctx: Dictionary = UiFeedback.build_info()
	if feedback_fn.is_valid():
		var h = feedback_fn.call()
		if h is Dictionary:
			ctx.merge(h, true)
	if not ctx.has("setup") or str(ctx["setup"]) == "":
		ctx["setup"] = report_setup()
	if not ctx.has("time"):
		ctx["time"] = hub.t_now
	if not ctx.has("ended"):
		ctx["ended"] = hub.match_over
	return ctx


## The report as plain text: the tags and the typed notes, with the platform, the screen and the settings.
# --- Report this (docs/ui/lan-report.md): one press saves a report now, mid-fight, no pause; the feedback panel can save one with tags and a note --------------------------------------------

## F9 on the keyboard, or View and RB together on a pad, saves a report this moment through the host's hook (LAN: host.lan.report("", "")), and the legend's teaching row says what was saved, at the edge, for 3.5 s.
## Nothing here pauses or writes the sim.
func _report_input(event: InputEvent) -> void:
	if not UiData.feature("report_this"):
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F9:
		report_now(_report_slot(-1))
	elif event is InputEventJoypadButton and (event.button_index == JOY_BUTTON_BACK or event.button_index == JOY_BUTTON_RIGHT_SHOULDER):
		var down: Dictionary = _pad_down.get(event.device, {})
		down["back" if event.button_index == JOY_BUTTON_BACK else "rb"] = event.pressed
		_pad_down[event.device] = down
		if event.pressed and bool(down.get("back", false)) and bool(down.get("rb", false)):
			var who: int = _report_slot(event.device)
			report_now(who if who >= 0 else _report_slot(-1))   # a pad with no seat saves too, as F9 does


## A match file is written after the card or the line that names it (MatchRecorder's worker). One a player asked for that could not be written is then said so, in place of "saved"; the cards' own files say nothing, as before.
func _save_failed(names: Array) -> void:
	if not names.any(func(n): return str(n).contains("-save") or str(n).contains("-report")):   # a network match's second file of a second ends "-report-2.json"
		return
	var line: String = UiData.t("prompt.report_failed")
	_save_status = line
	_save_until = _t + 8.0
	if UiData.feature("report_notice"):   # the notice says it, in place of the legend's row
		_report_note_show(line, false, -1)
		_l_pmenu.invalidate()
		return
	for m in hub.models:
		if m != null and not m.ai:
			hub.say(m, line, 3.5)
			break
	_l_pmenu.invalidate()


func _report_step(_dt_: float) -> void:
	var unwritten: Array = MatchRecorder.take_failures()
	if not unwritten.is_empty():
		_save_failed(unwritten)
	if _save_status != "" and _t >= _save_until:
		_save_status = ""
		_l_pmenu.invalidate()
	if hub.t_now < 1.0:
		_report_hint_done = false
	elif not _report_hint_done and hub.t_now >= 6.0 and UiData.feature("report_this") and UiData.feature("beam_teach") and not hub.match_over and str(opts["control_hints"]) != "off":
		var hn: int = int(UiPrefs.get_value("taught_report_n", 0))
		if hn >= 2:
			_report_hint_done = true   # the first two matches only
		else:
			for m in hub.models:
				if not m.ai and m.teach == "":   # another line is showing: try again next frame
					var line: String = UiData.t("prompt.teach_report_pad") if (m.device != "" and m.device != "kbd") else UiData.t("prompt.teach_report_keys")
					hub.say(m, line, 4.0)   # how to report a problem
					UiPrefs.set_value("taught_report_n", hn + 1)
					_report_hint_done = true
					break


func _report_slot(device: int) -> int:
	if device >= 0 and pad_slot_fn.is_valid():
		return int(pad_slot_fn.call(device))
	for m in hub.models:
		if not m.ai:
			return m.slot
	return 0


## Where saved reports go, in words (S-04): the LAN sentence on a LAN build, the real folder on a desktop build, nothing with no hook.
func report_where() -> String:
	if not lan_report_fn.is_valid():
		return ""
	if report_lan and (lan.in_match or not report_solo_elsewhere):
		if OS.get_name() == "macOS" and lan_link != null and lan_link.has_method("saved_dir"):   # a Mac's is not beside the game: name the folder
			return UiFeedback.report_place(OS.get_name(), str(lan_link.saved_dir()), "", OS.get_environment("HOME"))
		return UiData.t("prompt.report_where")
	return UiFeedback.report_place(OS.get_name(), ProjectSettings.globalize_path("user://reports"), OS.get_environment("APPDATA"), OS.get_environment("HOME"))


## Save a report now for this person; returns the file name ("" when nothing was saved or it was not a moment to: a computer, a screen open, loading, or a second press inside a second).
func report_now(slot: int) -> String:
	# Saved whenever a match is there: under a menu or a card too. The gap runs on the menus' clock (_ut), which goes on while
	# the game is held. A second press inside it says nothing: the first one's line is still up.
	if not UiData.feature("report_this") or _ut - _report_t < REPORT_GAP:
		return ""
	if is_loading():
		report_refused("loading", slot)
		return ""
	var m: UiFighterModel = hub.model(slot) if slot >= 0 else null
	if m == null or m.ai:   # no seat, or the computer's: the first person's, else the first fighter there is
		slot = _report_slot(-1)
		m = hub.model(slot)
	if m == null:
		report_refused("seat", slot)
		return ""
	_report_t = _ut
	var file: String = ""
	var line: String
	if lan_report_fn.is_valid():
		file = str(lan_report_fn.call("", ""))
		line = UiData.fmt("prompt.report_saved", {"file": file}) if file != "" else UiData.t("prompt.report_failed")
	elif UiWebClip.available():
		file = "orb-combat-report-%s-%d.json" % [str(match_record().get("seed", "x")), int(Time.get_unix_time_from_system())]
		UiWebClip.download_text(file, JSON.stringify(match_record(), "  "))
		line = UiData.t("prompt.report_saved_web")
	else:
		line = UiData.t("prompt.report_none")
	if UiData.feature("report_notice"):
		_report_note_show(line.replace(file, file.get_file()) if file != "" else line, file != "", slot)   # the notice shows the file's name only, never its folder (RL-599)
	else:
		hub.say(m, line, 3.5)
	return file


## The reasons a refused press may give, each one of our own short lines (RL-599: never the computer's error text, which can show an account name on a stream).
const REPORT_WHY: Array = ["menu", "loading", "seat"]


## Say that a press saved nothing, and why: `why` is a key of REPORT_WHY ("Report not saved: {why}"); anything else says "Could not save the report" and shows none of it. False with the notice switched off,
## so the caller can say it some other way. Inside a second of a save it says nothing new: the second half of a held chord must not take "saved" away.
func report_refused(why: String, slot: int = -1) -> bool:
	if not UiData.feature("report_notice"):
		return false
	if not (_rn_ok and _rn_text != "" and _ut - _rn_born < REPORT_GAP):
		_report_note_show(UiData.fmt("prompt.report_not_saved", {"why": UiData.t("prompt.report_why_" + why)}) if REPORT_WHY.has(why) else UiData.t("prompt.report_failed"), false, slot)
	return true


## The report notice as it is on the screen (for the checks): {rect, text, ok, lines}, or {} when it is not drawn.
func report_note() -> Dictionary:
	if _rn_text == "" or _rn_rect.size.x <= 0.0:
		return {}
	return {"rect": _rn_rect, "text": _rn_text, "ok": _rn_ok, "lines": _rn_plan["lines"]}


func _report_note_show(text: String, ok: bool, slot: int) -> void:
	_rn_text = text
	_rn_ok = ok
	_rn_slot = clampi(slot if slot >= 0 else _report_slot(-1), 0, 1)
	_rn_born = _ut
	_rn_ut = _ut
	_rn_shown = 0.0
	_rn_waited = 0.0
	_rn_rect = Rect2()
	_report_note_step()   # up on this frame
	# Its sound, for a player who isn't looking, under a pause or a menu too. The same words inside a second (a held chord) do not ring twice.
	if text != _rn_rang_text or _ut - _rn_rang >= REPORT_GAP:
		_rn_rang = _ut
		_rn_rang_text = text
		rn_cues += 1
		AudioVoices.ui(ReportNote.CUE_SAVED if ok else ReportNote.CUE_NOT_SAVED)


## The fighters as the notice keeps clear of them: every body the host draws, in either half of a split. `wide` also covers one thrown or floored (_legend_body).
func _report_note_bodies(wide: bool) -> Array:
	var out: Array = []
	if not anchor_fn.is_valid():
		return out
	for k in range(hub.models.size()):
		if k >= 2 and hub.horde_away(k):
			continue
		var an: Dictionary = _anchor(k)
		var seen: Array = an["halves"] if an.has("halves") else [an]
		if an.has("other"):
			seen = seen + [an["other"]]
		for one in seen:
			var bb: Rect2 = _legend_body(one, wide)
			if bb.size.x > 0.0:
				out.append(bb)
	return out


## The HUD's own boxes the notice keeps off. Under a menu or a card the HUD is behind it: only the pause menu's own boxes count (its card, and on the Rail the detail card
## and the join or unplug chip).
func _report_note_boxes() -> Array:
	if _pm_open:
		var pp: Dictionary = pause_menu_plan()
		return [pp.get("card", Rect2()), pp.get("detail_card", Rect2()), pp.get("chip", Rect2())]
	if _notice_open or _set_open or _howto_open or _fb_open or _rm_open or is_loading() or hub.models.is_empty():
		return []
	var out: Array = layout.hud_rects()
	out.append_array([layout.hints[0], layout.hints[1]])
	for p in _form_plan:
		out.append((p as Dictionary).get("rect", Rect2()))
	if _pill_visible():
		out.append(layout.feedback_btn)
	if bool(opts["touch_ui"]):
		for k in layout.touch_keys():
			var c: Dictionary = layout.touch_ctrl.get(k, {})
			if not c.is_empty():
				out.append(Rect2(float(c.x) - float(c.r), float(c.y) - float(c.r), float(c.r) * 2.0, float(c.r) * 2.0))
	if not hub.banner.is_empty():
		out.append(UiCenter.banner_box(layout, layout.s, str(hub.banner.get("text", ""))))
	if hub.world_card != null:
		out.append(layout.world_card)
	if _l_tele.sig != null or _l_hint.sig != null:
		out.append(layout.read_slot)
	var halved: bool = _alert_split()
	for mk in _alert_marks:   # a live beam alert's caption (its bottom place is where the notice would stand first)
		var t: int = int(mk["a"]["target"])
		var am: UiFighterModel = hub.models[t]
		out.append(UiAnswerAlert.caption_box(layout, mk["a"], mk["eff"], mk["d"], UiHints.preset_id(am, _o()), t, am.device, _split if halved and t < 2 else {}))
	if _l_caption.sig != null:
		for line in caption_stack():
			out.append(line["rect"])
	var pf: Dictionary = _inset_frame()
	if UiPartnerInset.shown(pf):
		out.append(pf["rect"])
	for chip in _l_chips:
		if (chip as UiLayer).visible:
			out.append(Rect2((chip as UiLayer).position, (chip as UiLayer).size))
	for foe in _many_marks:   # the enemies out of the picture (UiMany): their numbered edge markers
		out.append(Rect2((foe["pos"] as Vector2) - (foe["size"] as Vector2) * 0.5, foe["size"]))
	return out


## Each frame: its time (counted only while it is on the screen), its size and its place.
func _report_note_step() -> void:
	var gone: float = maxf(_ut - _rn_ut, 0.0)
	_rn_ut = _ut
	if _l_rnote == null:
		return
	if _rn_text != "":
		if _rn_rect.size.x > 0.0:
			_rn_shown += gone
		else:
			_rn_waited += gone
		if _rn_shown >= (ReportNote.SHOW_S if _rn_ok else ReportNote.SHOW_BAD_S) or _rn_waited >= ReportNote.WAIT_S:
			_rn_text = ""
	if _rn_text == "":
		_rn_rect = Rect2()
		_l_rnote.update_sig(null)
		return
	var split: bool = split_open()
	var band: Vector2 = ReportNote.span(layout)
	var room: float = band.y - band.x
	var half: float = layout.vp.x * 0.5 - band.x - 12.0 * layout.s
	if split and not layout.portrait and half >= ReportNote.HALF_LEAST * float(UiText.px(1.0, layout.s)):
		room = half
	_rn_plan = ReportNote.plan(_rn_text, layout.s, room)
	var list: Array = ReportNote.places(layout, _rn_plan["size"], _split if split else {}, _rn_slot)
	var boxes: Array = _report_note_boxes()
	var slack: float = ReportNote.SLACK * layout.s
	var at: Rect2 = ReportNote.pick(list, boxes + _report_note_bodies(true), _rn_rect, slack)
	if at.size.x <= 0.0:   # the wide boxes leave no room: the bodies as the chips read them
		at = ReportNote.pick(list, boxes + _report_note_bodies(false), _rn_rect, slack)
	if at.size.x <= 0.0 and _pm_open:   # a pause card that fills the screen: over its edge rather than unseen, still never over a fighter
		at = ReportNote.pick(list, _report_note_bodies(false), _rn_rect, slack)
	_rn_rect = at
	_l_rnote.update_sig([at, _rn_text, _rn_ok, _rn_plan["fs"]] if at.size.x > 0.0 else null)


func _paint_report_note(ci: CanvasItem) -> void:
	if _rn_text != "" and _rn_rect.size.x > 0.0:
		ReportNote.draw(ci, _rn_plan, _rn_rect, _rn_ok, layout.s)


## The panel's SAVE REPORT: the host saves the match with the ticked tags (their ids, joined by commas) and the note; then, in a program on a computer, the report folder is written as one cleaned zip
## (UiReportZip), and the panel's second state names it. A zip that could not be made (or that the scan would not pass) says so; the saved match stays where it was.
func save_report() -> String:
	if not lan_report_fn.is_valid():
		return ""
	var file: String = str(lan_report_fn.call(",".join(PackedStringArray(feedback_selected_tags())), _fb_text.text))
	MatchRecorder.flush()   # the zip reads the match file and the logs, so this one press waits for them
	if MatchRecorder.take_failures().has(file):
		file = ""
	if file != "" and report_zip_fn.is_valid():
		var z: Dictionary = report_zip_fn.call()
		file = str(z.get("file", "")) if bool(z.get("ok", false)) else ""
	_fb_saved = UiData.fmt("prompt.report_saved", {"file": file}) if file != "" else UiData.t("prompt.report_failed")
	_fb_prev.text = feedback_report()
	_fb_state = UiFeedback.STATE_COPIED
	_fb_status_ok = file != ""
	_fb_place()
	_l_fb.invalidate()
	return file


## What "Save this match" saves: a small record of this match (the schema is in docs/ui/lan-report.md). Plain text, no network.
func match_record() -> Dictionary:
	var ctx: Dictionary = feedback_context()
	var winner_name: String = ""
	if hub.winner >= 0 and hub.winner < hub.models.size():
		winner_name = str((hub.models[hub.winner] as UiFighterModel).name)
	return {"schema": "orb-combat-match-record/1", "saved_at": Time.get_unix_time_from_system(), "build": {"commit": str(ctx.get("commit", "")), "date": str(ctx.get("date", ""))}, "world": ctx.get("world", {}), "seed": ctx.get("seed", ""), "setup": str(ctx.get("setup", "")),
		"match_time": snappedf(hub.t_now, 0.1), "over": hub.match_over, "winner": winner_name, "settings": UiFeedback.settings_line(opts), "note": _fb_text.text}


## "Save this match" on the match-over card: the host saves it (LAN: the same report call, with the player's note), else the web page downloads it, else it says plainly that this build cannot. The card stays open and says what happened for a few seconds.
## Ask the host to save with a reason: "report" (F9 and the feedback panel; the host's automatic reports, pruned to the newest 20) or "save" ("Save this match": a file the player chose to keep, which the recorder never prunes).
## A hook that takes only (tags, note) is called as it always was and the reason is left to the host (the LAN hook); one that takes a third argument gets it.
func _report_save(tags: String, note: String, reason: String) -> String:
	if lan_report_fn.get_argument_count() >= 3:
		return str(lan_report_fn.call(tags, note, reason))
	return str(lan_report_fn.call(tags, note))


func save_match() -> String:
	var rec: Dictionary = match_record()
	if lan_report_fn.is_valid():
		var file: String = _report_save("", _fb_text.text, "save")
		_save_status = UiData.fmt("prompt.report_saved", {"file": file}) if file != "" else UiData.t("prompt.report_failed")
	elif UiWebClip.available():
		UiWebClip.download_text("orb-combat-match-%s.json" % str(rec.get("seed", "x")), JSON.stringify(rec, "  "))
		_save_status = UiData.t("prompt.save_done_web")
	else:
		_save_status = UiData.t("prompt.save_none")
	_save_until = _t + 8.0
	_l_pmenu.invalidate()
	return _save_status


func feedback_report() -> String:
	var env := {"screen": layout.vp, "dp": dp, "touch": bool(opts["touch_ui"]), "platform": UiFeedback.platform_info(), "settings": UiFeedback.settings_line(opts)}
	return UiFeedback.build_report(feedback_context(), feedback_selected_tags(), _fb_text.text, env)


## COPY REPORT: put the report on the clipboard and show it in the read-only box too, for a browser that refuses the write.
func copy_feedback() -> String:
	_fb_saved = ""
	var text: String = feedback_report()
	DisplayServer.clipboard_set(text)
	UiWebClip.copy(text)   # on the web also from the page itself (see UiWebClip); a no-op elsewhere
	_fb_prev.text = text
	if _fb_state != UiFeedback.STATE_REVIEW:
		_fb_state = UiFeedback.STATE_COPIED
	_fb_status_ok = true
	_fb_place()
	_l_fb.invalidate()
	return text


## SEND: the review of exactly what the open button will hand to the player's email app, form or GitHub issue (the send target, ui/data/
## send.json). Nothing leaves the game until the player submits it there; a GitHub review says the issue is public. With no target
## there is no SEND (the button is hidden) and this returns {}. Returns {url, fallback, body}.
func send_feedback() -> Dictionary:
	if UiFeedback.send_target() == "none":
		return {}
	var text: String = feedback_report()
	_fb_prev.text = text
	_fb_issue = UiFeedback.send_url(text, UiFeedback.issue_title(feedback_selected_tags(), _fb_text.text))
	_fb_state = UiFeedback.STATE_REVIEW
	_fb_status_ok = false
	_fb_opened = false
	UiWebClip.set_report(text)
	_fb_place()
	_l_fb.invalidate()
	return _fb_issue


## The open button (OPEN EMAIL, OPEN FORM or OPEN ISSUE): copy the report (so a link too long to prefill, or a page that ignores it, costs one paste) and open the link. On the web
## the page's own listener normally opens it inside the real click; this is the fallback and the desktop route.
func open_issue() -> String:
	if not _fb_open or _fb_state != UiFeedback.STATE_REVIEW or _fb_issue.is_empty():
		return ""
	var text: String = feedback_report()
	DisplayServer.clipboard_set(text)
	UiWebClip.copy(text)
	UiFeedback.open_url(str(_fb_issue["url"]))
	_fb_opened = true
	_l_fb.invalidate()
	return str(_fb_issue["url"])


func feedback_action(act: String) -> void:
	if not _fb_open:
		return
	match act:
		"copy", "again":
			copy_feedback()
		"save":
			save_report()
		"send":
			send_feedback()
		"issue":
			open_issue()
		"back":
			_fb_saved = ""
			_fb_state = UiFeedback.STATE_WRITE
			_fb_status_ok = false
			_fb_opened = false
			_fb_place()
			_l_fb.invalidate()
		"close":
			hide_feedback()


## The status line and small print the review state shows, over the plan's defaults.
func _fb_texts() -> Array:
	var d: Dictionary = UiData.feedback()
	var sd: Dictionary = UiData.send()
	var status := ""
	var note := ""
	if _fb_state == UiFeedback.STATE_REVIEW:
		if _fb_status_ok:
			status = str(d.get("copied", ""))
		if _fb_opened:
			note = UiFeedback.target_word("opened")
		elif bool(_fb_issue.get("fallback", false)):
			note = UiFeedback.target_word("review") + " " + str(sd.get("too_long", ""))
	if _fb_saved != "" and _fb_state == UiFeedback.STATE_COPIED:
		status = _fb_saved   # after SAVE REPORT: what happened, and where reports go
		note = report_where()
	return [status, note]


func feedback_plan() -> Dictionary:
	var t: Array = _fb_texts()
	return UiFeedback.plan(layout.vp, layout.s, dp, bool(opts["touch_ui"]), _fb_state, str(t[0]), str(t[1]), lan_report_fn.is_valid())


# The report panel on a controller (docs/ui/report-pad.md): the d-pad or the left stick moves a ring over the panel's choices, A takes one, B goes back (or closes), Start closes.

## The panel's choices in this state, in order: [{id, rect}]. A tag's id is "tag:<id>".
func _fb_targets() -> Array:
	var p: Dictionary = feedback_plan()
	var out: Array = []
	var ids: Array = ["copy", "save", "send", "done"]
	if _fb_state == UiFeedback.STATE_WRITE:
		for chip in p["tags"]:
			out.append({"id": "tag:" + str(chip["id"]), "rect": chip["rect"]})
	elif _fb_state == UiFeedback.STATE_REVIEW:
		ids = ["issue", "again", "back"]
	else:
		ids = ["again", "back", "done"]
	for id in ids:
		var r: Rect2 = p.get(id, Rect2())
		if r.size.x > 0.0 and r.size.y > 0.0:
			out.append({"id": id, "rect": r})
	return out


func _fb_focus_rect() -> Rect2:
	if not _fb_pad:
		return Rect2()
	var t: Array = _fb_targets()
	return Rect2() if t.is_empty() else (t[clampi(_fb_focus, 0, t.size() - 1)]["rect"] as Rect2)


## The lit choice's id ("" when there is none): for checks and the demo.
func feedback_focus_id() -> String:
	var t: Array = _fb_targets() if _fb_open else []
	return "" if t.is_empty() else str(t[clampi(_fb_focus, 0, t.size() - 1)]["id"])


## Left and right walk the list; up and down go to the nearest choice in the row above or below.
func _fb_move(dx: int, dy: int) -> void:
	var t: Array = _fb_targets()
	if t.is_empty():
		return
	_fb_focus = clampi(_fb_focus, 0, t.size() - 1)
	if dx != 0:
		_fb_focus = posmod(_fb_focus + dx, t.size())
	else:
		var at: Rect2 = t[_fb_focus]["rect"]
		var best: int = -1
		var best_row: float = 1.0e9
		var best_x: float = 1.0e9
		for i in range(t.size()):
			var r: Rect2 = t[i]["rect"]
			var d: float = (r.position.y - at.position.y) * float(dy)
			if d <= 1.0:
				continue
			var x: float = absf(r.get_center().x - at.get_center().x)
			if d < best_row - 1.0 or (d < best_row + 1.0 and x < best_x):
				best = i
				best_row = d
				best_x = x
		if best >= 0:
			_fb_focus = best
	_l_fb.invalidate()


## A takes the lit choice. After a change of state the ring goes to the choice that leaves things as they are (Close after a copy or a save, Back on the review).
func _fb_accept() -> void:
	var id: String = feedback_focus_id()
	var was: String = _fb_state
	if id.begins_with("tag:"):
		toggle_feedback_tag(id.trim_prefix("tag:"))
	elif id != "":
		feedback_action("close" if id == "done" else id)
	if _fb_open and _fb_state != was:
		_fb_rest()


func _fb_rest() -> void:
	var want: String = "done" if _fb_state == UiFeedback.STATE_COPIED else ("back" if _fb_state == UiFeedback.STATE_REVIEW else "")
	_fb_focus = 0
	var t: Array = _fb_targets()
	for i in range(t.size()):
		if str(t[i]["id"]) == want:
			_fb_focus = i
	_l_fb.invalidate()


## A controller's press or stick push while the panel is open. True when the panel took it (a release is left to pass as before).
func _fb_pad_input(event: InputEvent) -> bool:
	var button: int = -1
	if event is InputEventJoypadMotion:
		var ax: int = event.axis
		if ax != JOY_AXIS_LEFT_X and ax != JOY_AXIS_LEFT_Y:
			return true
		var v: float = event.axis_value
		var was: int = int(_fb_axis.get(ax, 0))
		var now: int = 1 if v > 0.6 else (-1 if v < -0.6 else (was if absf(v) > 0.3 else 0))
		_fb_axis[ax] = now
		if now == was or now == 0:
			return true
		button = (JOY_BUTTON_DPAD_RIGHT if now > 0 else JOY_BUTTON_DPAD_LEFT) if ax == JOY_AXIS_LEFT_X else (JOY_BUTTON_DPAD_DOWN if now > 0 else JOY_BUTTON_DPAD_UP)
	elif event is InputEventJoypadButton:
		if not event.pressed:
			return false
		button = event.button_index
	else:
		return false
	_set_device = "pad"
	if not _fb_pad:
		_fb_pad = true
		_l_fb.invalidate()
	_fb_text.release_focus()
	match button:
		JOY_BUTTON_DPAD_LEFT:
			_fb_move(-1, 0)
		JOY_BUTTON_DPAD_RIGHT:
			_fb_move(1, 0)
		JOY_BUTTON_DPAD_UP:
			_fb_move(0, -1)
		JOY_BUTTON_DPAD_DOWN:
			_fb_move(0, 1)
		JOY_BUTTON_A:
			_fb_accept()
		JOY_BUTTON_B:
			if _fb_state == UiFeedback.STATE_WRITE:
				hide_feedback()
			else:
				feedback_action("back")
				_fb_rest()
		JOY_BUTTON_START:
			hide_feedback()
	return true


## Keep the web page's copy of the report current, so its pointer listener can copy it inside the user's gesture.
func _fb_sync() -> void:
	if _fb_open and UiWebClip.available():
		UiWebClip.set_report(feedback_report())


## Place the two text boxes on the panel's plan and size their type to it. On the web the read-only report is a real DOM textarea over
## its box (native select, Ctrl+C and long-press Copy), removed and placed again here on every layout, so a resize never strands it.
func _fb_place() -> void:
	var p: Dictionary = feedback_plan()
	var write: bool = _fb_state == UiFeedback.STATE_WRITE
	var web: bool = UiWebClip.available()
	_fb_text.visible = _fb_open and write
	_fb_prev.visible = _fb_open and not write and not web
	if web:
		UiWebClip.hide_textarea()
		UiWebClip.set_copy_rect((p["copy"] if write else p["again"]) if _fb_open else Rect2())
		UiWebClip.set_open(p["issue"] if (_fb_open and _fb_state == UiFeedback.STATE_REVIEW) else Rect2(), str(_fb_issue.get("url", "")))
		if _fb_open and not write:
			UiWebClip.show_textarea(p["preview_rect"], float(p["fs_body"]), _fb_prev.text)
	var fs: int = int(p["fs_body"])
	for box in [_fb_text, _fb_prev]:
		box.add_theme_font_size_override("font_size", fs)
	var r: Rect2 = p["text_rect"] if write else p["preview_rect"]
	var box2: TextEdit = _fb_text if write else _fb_prev
	box2.position = r.position
	box2.size = r.size
	if write and _fb_open and not bool(opts["touch_ui"]) and not _fb_pad:
		_fb_text.grab_focus()   # a touch screen waits for a tap, so its keyboard does not jump up on its own; with a controller the box would swallow the d-pad (typing is by keyboard or click)


func _pill_visible() -> bool:
	return hub.match_over and bool(opts["match_end_feedback"]) and not _fb_open and not _howto_open and not _set_open and not _pm_open and layout.feedback_btn.size.y > 0.0


func _fb_click(pos: Vector2) -> void:
	var p: Dictionary = feedback_plan()
	if (p["close"] as Rect2).has_point(pos):
		hide_feedback()
		return
	if _fb_state == UiFeedback.STATE_WRITE:
		for chip in p["tags"]:
			if (chip["rect"] as Rect2).has_point(pos):
				toggle_feedback_tag(str(chip["id"]))
				return
		if (p["copy"] as Rect2).has_point(pos):
			copy_feedback()
		elif (p["save"] as Rect2).has_point(pos):
			save_report()
		elif (p["send"] as Rect2).has_point(pos):
			send_feedback()
		elif (p["done"] as Rect2).has_point(pos):
			hide_feedback()
	elif _fb_state == UiFeedback.STATE_REVIEW:
		if (p["issue"] as Rect2).has_point(pos):
			open_issue()
		elif (p["again"] as Rect2).has_point(pos):
			copy_feedback()
		elif (p["back"] as Rect2).has_point(pos):
			feedback_action("back")
	else:
		if (p["back"] as Rect2).has_point(pos):
			feedback_action("back")
		elif (p["again"] as Rect2).has_point(pos):
			copy_feedback()
		elif (p["done"] as Rect2).has_point(pos):
			hide_feedback()


func _paint_fb(ci: CanvasItem) -> void:
	if _fb_open:
		UiFeedback.draw(ci, feedback_plan(), _fb_tags, _fb_focus_rect())


func _paint_fbpill(ci: CanvasItem) -> void:
	UiFeedback.draw_pill(ci, layout.feedback_btn, layout.s, layout.feedback_label, layout.feedback_fs)


## The two fighters' lane colours: each one's aura colour, the colour of its plate, its bark panel and its face cut-in border. Camera's panel strip
## takes them for its borders (SplitView.set_panel_colors(a, b)); `lane_colors_changed` fires when either changes (and at the first advance).
func lane_colors() -> Array:
	var out: Array = []
	for i in range(2):
		out.append((hub.models[i] as UiFighterModel).aura if i < hub.models.size() else Color(0.7, 0.7, 0.7))
	return out


func _sync_lane_colors() -> void:
	if hub.models.size() < 2:
		return
	var c: Array = lane_colors()
	if c[0] != _lane_sent[0] or c[1] != _lane_sent[1]:
		_lane_sent = c
		lane_colors_changed.emit(c[0], c[1])


## Where Camera's panel strip may start at the top: the lowest edge of the plates, the damage chip and the pause button, in pixels from the top.
func panel_floor_y() -> float:
	return layout.panel_floor()


## How many of the humans are on the keyboard (the shared-keyboard layouts are for two of them; one on the keyboard and one on a pad is the solo layout).
func _kbd_humans() -> int:
	var n := 0
	for m in hub.models:
		if not m.ai and (m.device == "" or m.device == "kbd") and not (SimInputData.net_seat_on() and _remote(m.slot)):   # the other PC's keyboard shares nothing here
			n += 1
	return n


## Name a player's own layout (a preset id of data/input/layouts.json), for the legend, the prompts and the card: Controls' per-slot preset, from
## the host. An empty id clears it (the pad_preset and pad_preset_p2 options and the keyboard layouts decide).
func set_slot_layout(slot: int, layout_id: String) -> void:
	if layout_id == "":
		_slot_presets.erase(slot)
	else:
		_slot_presets[slot] = layout_id


## A beam alert row changed: choosing a set (Minimal, Standard, Full) writes its rows for that player; changing any other row turns the set to Custom.
func _alert_changed(key: String, value) -> void:
	var sfx: String = "_p2" if key.ends_with("_p2") else ""
	var base: String = key.trim_suffix("_p2")
	_alert_applying = true
	if base == "alert_preset":
		if UiAnswerAlert.PRESETS.has(str(value)):
			var bundle: Dictionary = UiAnswerAlert.PRESETS[str(value)]
			for k in bundle:
				set_option(str(k) + sfx, bundle[k])
	elif str(opts.get("alert_preset" + sfx, "standard")) != "custom":
		set_option("alert_preset" + sfx, "custom")
	_alert_applying = false


## The people at this screen. A network friend is a person, but at their own PC.
func _humans() -> int:
	var n := 0
	for m in hub.models:
		if not m.ai and not _remote(m.slot):
			n += 1
	return n


func _you_alpha(m: UiFighterModel) -> float:
	return float((_you_g[clampi(m.slot, 0, 1)] as Dictionary)["a"])


## One step of the legend's gates (see LEGEND_HOLD): what the presses ask for (UiHints.legend_alpha) is a request, not the picture. Always and Off are the player's own choice and apply at once.
func _legend_step(m: UiFighterModel, prompts_on: bool) -> void:
	var s: int = clampi(m.slot, 0, 1)
	_lc_since[s] = float(_lc_since[s]) + _dt
	var mode: String = str(opts["control_hints"])
	var raw: float = UiHints.legend_alpha(m, mode, prompts_on, _legend_since(s))
	_gate_step(_you_g[s], raw, mode != "auto" or m.ai)
	var upright_kbd: bool = not (bool(opts["touch_ui"]) or layout.portrait)
	# The legend is for a keyboard or a pad; on touch (or upright) it is simply never asked for, and the gate takes it away the way it takes any other.
	var beam: bool = UiData.feature("legend_beam")   # legend_beam: the legend follows the held button, with a one second hold and rest (the mash rule: no layer changes state twice inside a second) instead of three and two
	_gate_step(_legend_g[s], raw if upright_kbd else 0.0, mode != "auto" or m.ai or m.skid != "" or m.practice, UiData.feature("legend_clear"), 1.0 if beam else LEGEND_HOLD, 1.0 if beam else LEGEND_REST)


func _gate_step(g: Dictionary, raw: float, bypass: bool, cut: bool = false, hold: float = LEGEND_HOLD, rest: float = LEGEND_REST) -> void:
	if bypass:
		g["a"] = raw
		g["on"] = raw > 0.5
		g["t"] = -1.0e9
		return
	var want: bool = raw > 0.5
	if want != bool(g["on"]):
		var since: float = _t - float(g["t"])
		if since >= (rest if want else hold):
			g["on"] = want
			g["t"] = _t
	if cut:
		g["a"] = 1.0 if bool(g["on"]) else 0.0   # legend_clear: no fade, the legend is up or it is not
		return
	g["a"] = move_toward(float(g["a"]), 1.0 if bool(g["on"]) else 0.0, _dt / LEGEND_FADE)


## What the HUD adds to the Full touch buttons for the first human: the buttons with no move in the stance held now ("dim", greyed and marked not yet) and the press
## that did nothing ("ack": {name, kind, a}), both from the fighter's model. Empty on any other layout.
func _touch_extra() -> Dictionary:
	var out := {"dim": [], "ack": {}, "lit": [], "launcher": "", "unused": [], "cells": {}}
	if bool(opts["touch_ui"]):
		out["unused"] = _touch_unused()
	if not layout.touch_full:
		return out
	for m in hub.models:
		if m.ai:
			continue
		for aid in UiHints.FACE_CELLS:
			if not UiStance.cell_works(m.stance_kind, str(UiHints.FACE_CELLS[aid])):
				(out["dim"] as Array).append(aid)
		if UiStance.live(m.stance_kind):
			# A live stance names the face buttons by its moves (energy: BOLTS, SHOT, MINE, BEAM): the mine is reachable and says so.
			for aid4 in UiHints.FACE_CELLS:
				var cw: String = UiStance.cell(m.stance_kind, str(UiHints.FACE_CELLS[aid4]))
				if cw != "":
					(out["cells"] as Dictionary)[aid4] = cw.to_upper()
		var cf: float = UiHints.charge_frac(m, bool(opts["reduced_motion"]))
		if cf >= 0.0:
			for aid3 in UiHints.FACE_CELLS:
				if str(UiHints.FACE_CELLS[aid3]) == m.charge_cell:
					out["charge"] = {"name": aid3, "frac": cf, "armoured": m.charge_cell == "b"}
		if UiHints.lit_b(m):
			(out["lit"] as Array).append("signature")   # the launch window is on B (or the rival's gauge is full)
		if UiStance.three() and m.punish_left > 0.0:
			(out["lit"] as Array).append("heavy")   # he missed and is open: Y (the medium) is lit with three ticks
		if UiStance.three() and m.flurry_dots > 0:
			out["dots"] = m.flurry_dots
		if UiStance.launch_marks() and m.launcher_known:
			out["launcher"] = "ready" if m.launcher_ready else "rest"
		var a: float = UiHints.ack_alpha(m, bool(opts["reduced_motion"]))
		if a > 0.0:
			for aid2 in UiHints.FACE_CELLS:
				if str(UiHints.FACE_CELLS[aid2]) == m.press_ack_cell:
					out["ack"] = {"name": aid2, "kind": m.press_ack_kind, "a": a}
		break
	return out


func _touch_state() -> Dictionary:
	var st: Dictionary = {}
	if touch_state_fn.is_valid():
		var v = touch_state_fn.call()
		if v is Dictionary:
			st = (v as Dictionary).duplicate(true)
	# What the finger does on the same frame, whatever the sim has done with it yet: on touch a tap cannot be told from the start of a hold, so the light is sent on
	# the release and the body shows nothing until then. The button answers on touch-down, every time, and Attack's ring starts on the first frame (section 54).
	for idx in _tl_down:
		var n: String = str(_tl_down[idx]["name"])
		var ticks: float = float(_tl_down[idx]["t"]) * 60.0
		if layout.touch_full:
			var full: Dictionary = st.get("full", {})
			var fs_: Dictionary = (full.get(n, {}) as Dictionary).duplicate()
			fs_["down"] = true
			full[n] = fs_
			st["full"] = full
		else:
			var bs: Dictionary = (st.get(n, {}) as Dictionary).duplicate()
			bs["down"] = true
			if n == "attack":
				bs["hold_ticks"] = maxf(float(bs.get("hold_ticks", 0.0)), ticks)
				bs["hold"] = maxf(float(bs.get("hold", 0.0)), clampf(ticks / 28.0, 0.0, 1.0))
			st[n] = bs
	if bool((st.get("stick", {}) as Dictionary).get("active", false)):
		_mark_touch_used("stick")
	return st


## The touch button (by name) a point is on, or "": the nearest circle within its radius.
func _touch_button_at(pos: Vector2) -> String:
	var best := ""
	var best_d := 1e9
	for n in layout.touch_keys():
		var c: Dictionary = layout.touch_ctrl.get(n, {})
		if c.is_empty():
			continue
		var d: float = pos.distance_to(Vector2(float(c.x), float(c.y)))
		if d <= float(c.r) * 1.1 and d < best_d:
			best = str(n)
			best_d = d
	return best


## Watches the fingers on the touch buttons, only to draw them (the sim's own touch layer still owns the input): the press shows on the frame it lands.
func _input(event: InputEvent) -> void:
	_report_input(event)
	if UiData.feature("pad_help"):
		_hear(event)
	if (event is InputEventJoypadButton and event.pressed) or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		_rail_pad(_family_of(event.device))
	if _fb_open:
		if (event is InputEventJoypadButton or event is InputEventJoypadMotion) and not unplug_waiting():   # a dropped controller's first press back is the host's
			if _fb_pad_input(event):
				get_viewport().set_input_as_handled()
			return
		if (event is InputEventKey or event is InputEventMouseButton) and event.is_pressed() and _fb_pad:
			_fb_pad = false   # back to the keyboard or the mouse: no ring
			_l_fb.invalidate()
	if is_loading() or not bool(opts["touch_ui"]) or not (event is InputEventScreenTouch):
		return
	if event.pressed:
		if _notice_open or _pm_open or _set_open or _rm_open or _howto_open or _fb_open:
			return
		var n: String = _touch_button_at(event.position)
		if n != "":
			_tl_down[event.index] = {"name": n, "t": 0.0}
			_mark_touch_used(n)
	else:
		_tl_down.erase(event.index)


func _load_touch_used() -> void:
	if _touch_used_loaded:
		return
	_touch_used_loaded = true
	var saved = UiPrefs.get_value("touch_used", {})
	_touch_used = (saved as Dictionary).duplicate() if saved is Dictionary else {}


## A touch control the player has used once (remembered between runs): its first-use caption stops.
func _mark_touch_used(name: String) -> void:
	_load_touch_used()
	if not bool(_touch_used.get(name, false)):
		_touch_used[name] = true
		UiPrefs.set_value("touch_used", _touch_used)


## The touch controls whose first-use captions still show (Simple: attack, guard, power and the stick; Full: the stick, its other buttons carry their words always).
func _touch_unused() -> Array:
	_load_touch_used()
	var out: Array = []
	for n in (["stick"] if layout.touch_full else ["attack", "guard", "power", "stick"]):
		if not bool(_touch_used.get(n, false)):
			out.append(n)
	return out


## The captions on the touch buttons show like the legend does: the first 12 s of a match and while prompts are on.
func _touch_intro_alpha() -> float:
	for m in hub.models:
		if not m.ai:
			return _you_alpha(m)
	return 0.0


## The layers that are the fight's HUD (every one but the menus and cards over it and the skip hint): hidden through the intro phase.
func _play_layers() -> Array:
	var skip: Array = [_l_pmenu, _l_overcard, _l_overmap, _l_howto, _l_settings, _l_remap, _l_fb, _l_intro, _l_events]   # the events layer keeps the captions of the intro's spoken lines
	skip.append_array(_l_form)   # the chips fold the intro alpha into their holders
	skip.append(_l_rnote)        # the report notice is not part of the fight's HUD: a press in the intro is answered
	var out: Array = []
	for l in _all_layers():
		if l != null and not skip.has(l):
			out.append(l)
	return out


## The intro phase (docs/architecture/intro-phase.md): the HUD is hidden from intro_start until clock_start, then fades in over half a second (at
## once under reduced motion); the skip hint shows while a press can skip. The fade is the layers' alpha: no redraw.
func _update_intro(reduced: bool) -> void:
	var target: float = 0.0 if hub.intro_active else 1.0
	if hub.intro_active or reduced:
		_intro_a = target
	else:
		_intro_a = clampf(hub.intro_since / 0.5, 0.0, 1.0) if hub.intro_since < 90.0 else 1.0
	if not is_equal_approx(_intro_a, _intro_a_applied):
		_intro_a_applied = _intro_a
		for l in _play_layers():
			l.modulate.a = _intro_a
		for b in [_div_dark, _div_light]:
			if b != null:
				b.modulate.a = _intro_a
	_l_intro.update_sig(_intro_sig())


## The words of the skip hint for the player's device (the first human), or "" when there is no human to press (a demo skips by the host's own intent).
func intro_skip_text() -> String:
	if not hub.intro_active or hub.intro_t < hub.intro_delay:
		return ""
	for m in hub.models:
		if not m.ai:
			if bool(opts["touch_ui"]):
				return UiData.t("prompt.intro_skip_touch")
			return UiData.t("prompt.intro_skip_kbd") if (m.device == "" or m.device == "kbd") else UiData.t("prompt.intro_skip_pad")
	return ""


func _intro_alpha() -> float:
	return clampf((hub.intro_t - hub.intro_delay) / 0.4, 0.0, 1.0)


func _intro_sig():
	var txt: String = intro_skip_text()
	if txt == "":
		return null
	return [txt, int(_intro_alpha() * 10.0), layout.vp, layout.s]


func _paint_intro(ci: CanvasItem) -> void:
	var txt: String = intro_skip_text()
	if txt == "":
		return
	var a: float = _intro_alpha()
	var s: float = layout.s
	var fs: int = UiText.px(22.0, s)
	var tw: float = UiText.width(txt, fs)
	var w: float = tw + 40.0 * s
	var h: float = float(fs) + 18.0 * s
	var r := Rect2(layout.vp.x * 0.5 - w * 0.5, layout.safe.end.y - h - 24.0 * s, w, h)
	UiText.no_outline = true
	UiIcons.rrect(ci, r, h * 0.5, Color(UiLook.col(UiLook.SCRIM), 0.7 * a), Color(UiLook.col(UiLook.EDGE), 0.5 * a), maxf(1.2, 1.4 * s))
	UiText.draw(ci, txt, Vector2(r.get_center().x, r.get_center().y + float(fs) * 0.35), fs, Color(UiLook.col(UiLook.INK), a), 0)
	UiText.no_outline = false


## Where the lit Transform button's pulse is: -1 when no form is ready and free for a human, 0 to 7 round the cycle, 8 (a steady ring) under reduced motion.
func _touch_pulse_step() -> int:
	for m in hub.models:
		if UiFormPrompt.wanted(m) and not hub.sim_paused:
			return 8 if bool(opts["reduced_motion"]) else int(floor(fposmod(_t * UiFormPrompt.PULSE_HZ, 1.0) * 8.0))
	return -1


func _transform_avail() -> bool:
	if not UiData.feature("forms_live"):
		return false   # forms are off: the touch button does not light for a press that does nothing
	for m in hub.models:
		if not m.ai and bool(m.avail["transform"]):
			return true
	return false


func _paint_touchctl(ci: CanvasItem) -> void:
	UiTouchControls.draw(ci, layout, layout.s, _touch_state(), _touch_intro_alpha(), _transform_avail(), _touch_pulse_step(), _touch_extra())


func _hint_alpha(m: UiFighterModel) -> float:
	if bool(opts["touch_ui"]) or layout.portrait:
		return 0.0
	if UiData.feature("legend_clear"):
		return float((_legend_g[clampi(m.slot, 0, 1)] as Dictionary)["a"])   # legend_clear: the legend is painted with its own cut gate (drawn or not, nothing fades), the one that decides the layer; the YOU pill's gate fades in over a second and rests two, which left a 1.5 s refusal word faint or never there
	return _you_alpha(m)


func _paint_hints(ci: CanvasItem, slot: int) -> void:
	if slot >= hub.models.size():
		return
	var m: UiFighterModel = hub.models[slot]
	var at: Array = _legend_at(m, slot)
	if (at[0] as Rect2).size.y <= 0.0:
		return
	UiHints.draw(ci, m, at[0], layout.s, at[1], _hint_alpha(m))


## The rect a seat's list is laid in where it stands now, and what it is planned with: [rect, options]. The painter and lists_apart both read it, so they cannot disagree.
func _legend_at(m: UiFighterModel, slot: int) -> Array:
	var hr: Rect2 = _legend_rect(m) if slot < 2 else layout.hints[slot]
	var lo: Dictionary = _legend_o(m, slot)
	hr = Rect2(hr.position + Vector2(float(_lc_dx[clampi(slot, 0, 1)]), 0.0), hr.size)   # legend_clear: off the body, toward the middle
	if lo.has("beside"):
		lo["beside"] = Rect2((lo["beside"] as Rect2).position + Vector2(float(_lc_dx[clampi(slot, 0, 1)]), 0.0), (lo["beside"] as Rect2).size)
	return [hr, lo]


## The box a seat's list takes on the screen where it stands now.
func _legend_box(slot: int) -> Rect2:
	var m: UiFighterModel = hub.models[slot]
	var at: Array = _legend_at(m, slot)
	return UiHints.screen_box(m, at[0], layout.s, at[1])


## lists_apart: two players' lists never lie on each other. Each gets off bodies by its own rule, which looks at the other's column and not at where the other's list has got to, so both can end in one place.
## The one with the chase line stays (it is true only now), else the one with any line, else the one nearer home; the other is cut, and is back once they have been clear of each other for LEGEND_AWAY.
func _lists_apart(sigs: Array) -> void:
	if not UiData.feature("lists_apart") or hub.models.size() < 2 or sigs[0] == null or sigs[1] == null:
		_lc_yield = [false, false]
		return
	var rank: Array = [0, 0]
	for s in 2:
		var m: UiFighterModel = hub.models[s]
		if m.teach != "" and m.teach_left > 0.0:
			rank[s] = 2 if m.teach == UiData.t("prompt.teach_chase") else 1
	var lose: int = 1
	if rank[0] != rank[1]:
		lose = 0 if rank[0] < rank[1] else 1
	elif bool(_lc_yield[0]) or bool(_lc_yield[1]):
		lose = 0 if bool(_lc_yield[0]) else 1
	elif absf(float(_lc_dx[0])) > absf(float(_lc_dx[1])):
		lose = 0
	var room: float = LEGEND_SLACK * layout.s if bool(_lc_yield[lose]) else 0.0
	var meet: bool = _legend_box(lose).grow(room).intersects(_legend_box(1 - lose))
	_lc_yield[1 - lose] = false
	if meet:
		_lc_yield[lose] = true
		_lc_yield_t[lose] = 0.0
	elif bool(_lc_yield[lose]):
		_lc_yield_t[lose] = float(_lc_yield_t[lose]) + _dt
		if float(_lc_yield_t[lose]) >= LEGEND_AWAY:
			_lc_yield[lose] = false
	if bool(_lc_yield[lose]):
		sigs[lose] = null


## What a seat's legend is planned with: the options, whether it is the compact one, its columns, and for a full one the room beside the planet map.
## `back`: the list is off the screen and this is for the place it would come back to. It is judged whole, with its box beside the map, though that box's own time away may have a tick left to run: a list judged without it
## comes back with it, over a body, and is cut on the next picture.
func _legend_o(m: UiFighterModel, slot: int, back: bool = false) -> Dictionary:
	var o: Dictionary = _o()
	o["legend_compact"] = _legend_compact(m)
	o["legend_columns"] = _legend_columns(slot)
	var col: int = int(_lc_col[slot]) if slot < 2 else slot
	var up: Rect2 = layout.guide_beside[col]
	var owner: UiFighterModel = hub.models[col] if col < hub.models.size() else m
	var side: Dictionary = _box_side[clampi(slot, 0, 1)]
	o["left"] = (layout.plate[col] as Rect2).position.x < layout.vp.x * 0.5   # laid from the edge of the column it stands in
	if up.size.y > 0.0 and not bool(o["legend_compact"]) and not (owner.form_shown and layout.form[col].intersects(up)) and _legend_on_half(up, slot, 0.0) and (back or bool(side["on"]) or float(side["gone"]) >= LEGEND_AWAY):
		o["beside"] = up
	if bool(_side_held[clampi(slot, 0, 1)]):
		o["beside_keep"] = _side_kept[clampi(slot, 0, 1)]
	return o


## Whether the picture is split, so that each half is one player's (features.json legend_own_half: off, a list keeps its column whichever half that falls on).
func _legend_split() -> bool:
	return UiData.feature("legend_own_half") and float(_split.get("sep", 0.0)) >= 0.5 and _split.get("n") is Vector2 and _split.get("c") is Vector2 and hub.models.size() >= 2


## Whether `box` is on seat `s`'s half, all but `over` of its width and height on each side (0: all of it). True in one picture.
func _legend_on_half(box: Rect2, s: int, over: float) -> bool:
	if not _legend_split() or s > 1:
		return true
	var d: Vector2 = (_split["n"] as Vector2) * (-1.0 if s == 0 else 1.0)
	var r := Rect2(box.position + box.size * over, box.size * (1.0 - 2.0 * over))
	for q in [r.position, r.end, Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.position.y)]:
		if ((q as Vector2) - (_split["c"] as Vector2)).dot(d) < 0.0:
			return false
	return true


## The part of column `k` that lies on seat `s`'s half, for a list `wide` across (0: the column's width): under the form-ready chip if one is there; all of it in one picture; empty where
## none of it is theirs. The list is left-aligned in its column, so its own width is what must fit, not the column's.
func _legend_half(k: int, s: int, wide: float = 0.0) -> Rect2:
	var r: Rect2 = layout.hints[k]
	if r.size.x <= 0.0 or r.size.y <= 0.0:
		return Rect2()
	if k < hub.models.size() and (hub.models[k] as UiFighterModel).form_shown and layout.form[k].size.y > 0.0 and k != layout.lift_slot:   # (a lifted legend is above the chip)
		# The legend starts under the form-ready chip (and has already dropped its own Transform row).
		var top: float = layout.form[k].end.y + 12.0 * layout.s
		r = Rect2(r.position.x, top, r.size.x, maxf(r.end.y - top, 0.0))
	if not _legend_split() or s > 1:
		return r
	var d: Vector2 = (_split["n"] as Vector2) * (-1.0 if s == 0 else 1.0)
	var c: Vector2 = _split["c"]
	var gap: float = 6.0 * layout.s
	var y0: float = r.position.y
	var y1: float = r.end.y
	for x in [r.position.x, r.position.x + (minf(wide, r.size.x) if wide > 0.0 else r.size.x)]:
		var room: float = gap - (float(x) - c.x) * d.x   # on their side where (y - c.y) * d.y >= room
		if absf(d.y) < 0.001:
			if room > 0.0:
				return Rect2()
		elif d.y > 0.0:
			y0 = maxf(y0, c.y + room / d.y)
		else:
			y1 = minf(y1, c.y + room / d.y)
	if y1 - y0 < 40.0 * layout.s:   # not one row's height: nothing of theirs
		return Rect2()
	return Rect2(r.position.x, y0, r.size.x, y1 - y0)


## Whether this player's list is the one row a skid leaves them (a thrown player while LT counts, and the practice thrower's player).
static func _legend_one_row(m: UiFighterModel) -> bool:
	return m.skid != "" or m.practice


## The rect this player's list is laid in: their half of its column; the one-row list takes the foot of it, or its top while a body is at the foot.
func _legend_rect(m: UiFighterModel) -> Rect2:
	var s: int = clampi(m.slot, 0, 1)
	var r: Rect2 = _legend_half(int(_lc_col[s]), s)
	if not _legend_one_row(m) or r.size.y <= 0.0 or not bool(_lc_low[s]):
		return r
	var tall: float = (UiHints.plan(m, Rect2(r.position, Vector2(r.size.x, 4000.0)), layout.s, _legend_o(m, s))["box"] as Rect2).size.y + 1.0   # (a pixel over: a rect exactly one row high counts as none, and the row loses its padding)
	return Rect2(r.position.x, maxf(r.end.y - tall, r.position.y), r.size.x, minf(tall, r.size.y))


## The one-row list's own cover rule: a skid is over in a second, too soon for the hold a long list waits out. It has two places far apart, the foot of its column and the top; it stays where
## it is while that is clear, else takes the other at once, and is cut only while a body is at both. A place is taken with LEGEND_SLACK to spare, so a body that trembles cannot flick it.
func _legend_one_row_covers(m: UiFighterModel, bodies: Array) -> bool:
	var s: int = clampi(m.slot, 0, 1)
	_lc_dx[s] = 0.0
	_lc_t[s] = 0.0
	_lc_want[s] = INF
	var was_low: bool = bool(_lc_low[s])
	var boxes: Array = []
	for low in [was_low, not was_low]:
		_lc_low[s] = low
		boxes.append(UiHints.screen_box(m, _legend_rect(m), layout.s, _legend_o(m, s)))
	_lc_low[s] = was_low
	if (boxes[0] as Rect2).size.x <= 0.0:
		return false
	if not bool(_lc_hide[s]) and not _legend_hits(boxes[0], bodies):
		return false
	for i in 2:
		if not _legend_hits((boxes[i] as Rect2).grow(LEGEND_SLACK * layout.s), bodies):
			_lc_low[s] = was_low == (i == 0)
			_lc_hide[s] = false
			return false
	_lc_hide[s] = true
	return true


## Which column this player's list stands in. One picture: their own. A split: their own while it holds the whole list on their half, else the one that holds more of it. A change is a cut, and
## what the list had done to get off a body is forgotten, since it was about the old place.
func _legend_place(m: UiFighterModel) -> void:
	var s: int = clampi(m.slot, 0, 1)
	var cur: int = int(_lc_col[s])
	var want: int = s
	if _legend_split() and layout.hints[s].size.y > 0.0:
		var box: Vector2 = (UiHints.plan(m, Rect2(layout.hints[s].position, Vector2(layout.hints[s].size.x, 4000.0)), layout.s, _legend_o(m, s))["box"] as Rect2).size
		if box.y <= 0.0:
			box = Vector2(layout.hints[s].size.x, 80.0 * layout.s)   # nothing to list just now: about the room a few rows take
		var mine: float = minf(_legend_half(s, s, box.x).size.y, box.y)
		var far: float = minf(_legend_half(1 - s, s, box.x).size.y, box.y)
		var margin: float = 24.0 * layout.s   # so that a divider resting on the limit does not send it to and fro
		if cur == s:
			want = 1 - s if far > mine + margin else s
		else:
			want = s if mine >= far + margin or (mine >= box.y and far >= box.y) else 1 - s
	if not _legend_one_row(m):
		_lc_low[s] = true
	if want != cur:
		_lc_col[s] = want
		_lc_low[s] = true
		_lc_dx[s] = 0.0
		_lc_hide[s] = false
		_lc_frame[s] = -100   # as if it had not been drawn: the new place is taken at once


## legend_clear: the legend is never drawn over a fighter's body. When a body comes under it, it is cut at once. It comes back at home, or else moved toward the middle of the screen, off every body and clear
## of the plates, the centre words and the other player's column, once such a place has been clear for LEGEND_CLEAR_HOLD without a break; a moved legend goes home on the same terms. So whatever the bodies
## do, it cannot come on more than once in that time, and it never jumps from one place to another to get out of a body's way. A change is a cut (never a slide or a fade). Returns whether it is not drawn.
## A player whose own body is flung or floored, or who has just lost a beam struggle, has no list at all (_legend_thrown); and a moved list never enters the middle third of the screen (_legend_spot_ok).
func _legend_covers(m: UiFighterModel) -> bool:
	var s: int = clampi(m.slot, 0, 1)
	var fresh: bool = int(_lc_frame[s]) < _frame - 1
	_lc_frame[s] = _frame
	if fresh:
		_lc_hide[s] = float(_lc_since[s]) < LEGEND_AWAY   # it went a moment ago (the list was off for other reasons meanwhile): it stays away
		_lc_dx[s] = 0.0
		_lc_t[s] = 0.0
		_lc_want[s] = INF
	if _legend_thrown(m):
		_legend_gone(s, fresh)
		_lc_dx[s] = 0.0
		_lc_t[s] = 0.0
		_lc_want[s] = INF
		return true
	var settling: bool = _struggle_just_ended()   # the winner's list is at home or nowhere: the throw has not opened the picture yet
	if settling and float(_lc_dx[s]) != 0.0:
		_legend_gone(s, fresh)
		_lc_dx[s] = 0.0
		_lc_t[s] = 0.0
		_lc_want[s] = INF
	if _legend_one_row(m):
		var lying: Array = []
		if anchor_fn.is_valid():
			for i in range(mini(2, hub.models.size())):
				var an: Dictionary = _anchor(i)
				var both: Array = [[an, hub.models[i]]]
				var too: Dictionary = an.get("other", {})
				if not too.is_empty() and bool(too.get("visible", true)) and hub.models.size() >= 2:
					both.append([too, hub.models[1 - i]])
				for pair in both:
					var lb: Rect2 = _legend_body(pair[0], pair[1].flung or pair[1].floored or pair[1].skid != "")
					if lb.size.x > 0.0:
						lying.append(lb)
		return _legend_one_row_covers(m, lying)
	var box := Rect2()
	var bodies: Array = []
	var col: int = int(_lc_col[s])
	var hr: Rect2 = _legend_half(col, s)
	if anchor_fn.is_valid() and hr.size.y > 0.0:
		var near := false
		for i in range(mini(2, hub.models.size())):
			var a: Dictionary = _anchor(i)
			# Each fighter where their own half draws them and, in a split, where that half draws the other fighter too (the host's "other").
			var seen: Array = [[a, hub.models[i]]]
			var also: Dictionary = a.get("other", {})
			if not also.is_empty() and bool(also.get("visible", true)) and hub.models.size() >= 2:
				seen.append([also, hub.models[1 - i]])
			for pair in seen:
				var bb: Rect2 = _legend_body(pair[0], pair[1].flung or pair[1].floored)
				if bb.size.x > 0.0:
					bodies.append(bb)
					near = near or bb.intersects(hr) or bb.intersects(layout.guide_beside[col])   # a body outside the column cannot be under the box at home
		if near or bool(_lc_hide[s]) or float(_lc_dx[s]) != 0.0:
			box = UiHints.screen_box(m, hr, layout.s, _legend_o(m, s, not bool(_box_list[s]["on"])))
	if box.size.x <= 0.0:
		bodies = []   # nothing near it and nothing to undo, or nothing to draw: every place counts as clear
	var dx: float = float(_lc_dx[s])
	if not bool(_lc_hide[s]):
		var covered: bool = not bodies.is_empty() and (_legend_hits(box, bodies) if dx == 0.0 else not _legend_spot_ok(box, dx, bodies, s))
		if covered:
			_legend_gone(s, fresh)   # a body is where it stands: gone at once
			_lc_t[s] = 0.0
			_lc_want[s] = INF
	if bool(_lc_hide[s]) or dx != 0.0:
		var want: float = float(_lc_want[s])
		var roomy: Rect2 = box.grow(LEGEND_SLACK * layout.s)
		var home_clear: bool = bodies.is_empty() or not _legend_hits(roomy, bodies)
		var kept: bool = false
		if bool(_lc_hide[s]) and not settling:
			# the place it is waiting for is the same one all through: it is kept while it stays clear
			kept = not is_inf(want) and (bodies.is_empty() or (not _legend_hits(box, bodies) if want == 0.0 else _legend_spot_ok(box, want, bodies, s)))
			if not kept:
				want = 0.0 if home_clear else _legend_shift(roomy, bodies, s)
				if is_inf(want):
					want = _legend_shift(box, bodies, s)   # little room: a place with none to spare
		else:
			kept = want == 0.0 and home_clear   # a moved legend waits for home only
			want = 0.0 if home_clear else INF
		_lc_t[s] = float(_lc_t[s]) + _dt if (kept or (fresh and not is_inf(want))) else 0.0
		_lc_want[s] = want
		if not is_inf(want) and (fresh or float(_lc_t[s]) >= LEGEND_CLEAR_HOLD) and not (bool(_lc_hide[s]) and float(_lc_since[s]) < LEGEND_AWAY):
			_lc_hide[s] = false
			_lc_dx[s] = want
			_lc_t[s] = 0.0
			_lc_want[s] = INF
	return bool(_lc_hide[s])


## No list for this player now: their body is flying or lying (what they could press then is not what the list says, and the picture is the throw), or they lost a beam struggle under a second
## ago and may not be in the air yet. The one-row list is the exception: the slide's button is what works now, and a slide follows a throw (the-skid.md §2, §4).
func _legend_thrown(m: UiFighterModel) -> bool:
	if _legend_one_row(m):
		return false
	if m.flung or m.floored:
		return true
	return _struggle_just_ended() and (m.slot == int(hub.tug["a"]) or m.slot == int(hub.tug["d"])) and m.slot != int(hub.tug.get("winner", -1))


## A beam struggle ended less than a second ago (the hub drops its record TUG_END_HOLD after the end).
func _struggle_just_ended() -> bool:
	return not hub.tug.is_empty() and str(hub.tug["end"]) != ""


## Takes a list off the screen, and notes when: it may not be back for LEGEND_AWAY. One that was not on the screen (`fresh`) has not gone from it.
func _legend_gone(s: int, fresh: bool) -> void:
	if not fresh and not bool(_lc_hide[s]):
		_lc_since[s] = 0.0
	_lc_hide[s] = true


## A fighter as the legend keeps clear of them. Standing: the torso box the chips use (UiHints.body_box). Thrown or floored (`prone`), the body lies along the
## ground, far wider than that box, and a legend that had moved stood flush against it, over the legs: a body height to either side, and down past the feet.
func _legend_body(an: Dictionary, prone: bool) -> Rect2:
	var torso: Rect2 = UiHints.body_box(an, layout.vp)
	if torso.size.x <= 0.0 or not prone:
		return torso
	var tall: float = float(an["h"])
	return Rect2((an["pos"] as Vector2) - Vector2(tall, tall * 0.6), Vector2(tall * 2.0, tall * 1.5))


## Whether a legend box meets any body (with a little room round it).
func _legend_hits(box: Rect2, bodies: Array) -> bool:
	var mg: float = 8.0 * layout.s
	for bb in bodies:
		if box.intersects((bb as Rect2).grow(mg)):
			return true
	return false


## How far toward the middle the legend's box must move to be off every body (INF: it cannot).
func _legend_shift(box: Rect2, bodies: Array, s: int) -> float:
	var mg: float = 8.0 * layout.s
	var dir: float = -1.0 if box.get_center().x > layout.vp.x * 0.5 else 1.0
	var dx := 0.0
	for _i in range(bodies.size() + 2):
		var moved := Rect2(box.position + Vector2(dx, 0.0), box.size)
		var hit := false
		for bb in bodies:
			var g: Rect2 = (bb as Rect2).grow(mg)
			if moved.intersects(g):
				hit = true
				dx = minf(dx, g.position.x - box.end.x) if dir < 0.0 else maxf(dx, g.end.x - box.position.x)
		if not hit:
			return dx if _legend_spot_ok(box, dx, bodies, s) else INF
	return INF


## Whether the box moved by dx is off every body and clear of what else is on the screen there.
func _legend_spot_ok(box: Rect2, dx: float, bodies: Array, s: int) -> bool:
	var gap: float = 12.0 * layout.s
	var moved := Rect2(box.position + Vector2(dx, 0.0), box.size)
	var third: float = layout.vp.x / 3.0
	if moved.end.x > third and moved.position.x < 2.0 * third:
		return false   # never into the middle third: that is where the fighters and the room between them are. With its own place taken the list stays away
	if _legend_hits(moved, bodies):
		return false
	if (dx < 0.0 and moved.position.x < layout.plate[0].end.x + gap) or (dx > 0.0 and moved.end.x > layout.plate[1].position.x - gap):
		return false   # no further than the plate of the column it is moving toward
	if not _legend_on_half(moved, s, 0.25):
		return false   # a little past the divider, never more: a player's list is on their own half
	for r in [layout.damage_chip, layout.world_card, layout.bark[0], layout.bark[1], _legend_half(int(_lc_col[1 - s]), 1 - s)]:
		if (r as Rect2).size.y > 0.0 and moved.intersects(r):
			return false
	return true


## Whether this fighter's legend is the compact one (only the rows that matter now): minimal_hud, after the first intro, not paused, Control hints not "always".
func _legend_compact(m: UiFighterModel) -> bool:
	if not UiData.feature("minimal_hud") or str(opts["control_hints"]) == "always" or hub.sim_paused:
		return false
	return _legend_since(m.slot) >= float(UiHints.data().get("intro_seconds", 12))


## When a seat's opening starts: at `now`, the full legend, unless that seat's player has had it (minimal_hud: the compact legend from the start). So a second player who first plays in a later match gets it too.
func _full_from(slot: int, now: float) -> float:
	return -1.0e6 if (UiData.feature("minimal_hud") and bool(_full_seen[clampi(slot, 0, 1)])) else now


## A lifted legend lies side by side in two columns, so that it ends above the fight (UiLayout.lift_slot).
func _legend_columns(slot: int) -> int:
	return 2 if slot == layout.lift_slot else 1


## Seconds since this column's full legend came up, as its timers read them. A lifted legend keeps every row until `intro_seconds_lifted` (ui/data/hints.json), longer than the usual `intro_seconds`.
func _legend_since(slot: int) -> float:
	var t: float = hub.t_now - float(_hint_t0[clampi(slot, 0, 1)])
	if slot != layout.lift_slot:
		return t
	var usual: float = float(UiHints.data().get("intro_seconds", 12))
	var extra: float = maxf(float(UiHints.data().get("intro_seconds_lifted", usual)) - usual, 0.0)
	return t if t < 0.0 else maxf(t - extra, 0.0)


## The form-ready chips (UiFormPrompt): shown while a form is ready and the fighter is free, pulsed by the layer's scale and alpha (no redraw), with a
## steady highlight under reduced motion. Also the rising edge of a ready form, for the host's haptic.
## The launch marks' two edge events: the pad's pulse when a launch opens for a human, and the once-only hint when his rival's gauge first fills (never again, never with Control hints off).
func _update_launch() -> void:
	for i in range(mini(2, hub.models.size())):
		var m: UiFighterModel = hub.models[i]
		var open_now: bool = m.launcher_open and not m.ai
		if open_now and not bool(_open_prev[i]) and UiStance.launch_marks():
			haptic_requested.emit(i, "launch_open")
		_open_prev[i] = open_now
		var full_now: bool = m.gauge_full and not m.ai and UiStance.launch_marks()
		if full_now and not bool(_gauge_prev[i]) and str(opts["control_hints"]) != "off" and hub.hint.is_empty() and not UiPrefs.get_bool("taught_launch"):
			hub.show_launch_hint(UiData.t("prompt.launch_hint"))
			UiPrefs.set_bool("taught_launch", true)
		_gauge_prev[i] = full_now


## The one-line hints that are not the sim's: "Press any key to play" while nobody is playing (minimal_hud), and the two that teach (once each, with Control hints on; Orb's picks, homework 6):
## the first charge held to the click, and the first miss by the rival (the lit button is the medium's, so only where the three strengths light it).
func _update_teach() -> void:
	_cap_open_left = maxf(0.0, _cap_open_left - _dt)
	if UiData.feature("beam_teach") and hub.t_now >= 45.0 and not UiPrefs.get_bool("taught_beam") and not UiPrefs.get_bool("taught_beam_nudge") and str(opts["control_hints"]) != "off":
		for bm in hub.models:
			if not bm.ai and bm.teach == "" and bm.stance_kind != UiStance.ENERGY:
				bm.teach = _line_for(bm, "prompt.teach_beam")
				bm.teach_acts = ["strike"]
				bm.teach_left = 6.0
				UiPrefs.set_bool("taught_beam_nudge", true)   # said once on its own after 45 s with no beam, then not again
				break
	for hm in hub.models:
		if hm.launcher_open and not hm.ai:
			_cap_open_left = 0.8
			_cap_open_m = hm
	var overlay: bool = _notice_open or _howto_open or _set_open or _pm_open or _fb_open or _turn_open
	if UiData.feature("minimal_hud"):
		var demo: bool = _humans() == 0 and hub.models.size() >= 2 and not overlay and not hub.sim_paused and not hub.intro_active
		var mine: bool = not hub.hint.is_empty() and str(hub.hint.get("id", "")) == "demo"
		if demo and hub.hint.is_empty():
			hub.hint = {"id": "demo", "key": "demo", "text": UiData.t("prompt.demo_hint"), "kind": "hint", "age": 0.0, "plain": true}
		elif mine and not demo:
			hub.hint = {}
	if UiData.feature("quiet_hints") and str(hub.hint.get("id", "")) == "full_charge":
		# The full-charge line stays while the heavy is held full, for 2.5 s at most, and goes the moment it is let go (a minimal HUD: nothing stays up for long).
		var still_full := false
		for fm in hub.models:
			still_full = still_full or (not fm.ai and fm.charge_on and fm.charge_cell == "b")
		if not still_full or float(hub.hint.get("age", 0.0)) > 2.5:
			hub.hint = {}
	if str(opts["control_hints"]) == "off" or not hub.hint.is_empty() or hub.sim_paused or overlay:
		return
	for m in hub.models:
		if not m.ai and m.charge_on and m.charge_cell == "b" and m.launcher_known and UiHints.charge_frac(m, false) >= 0.999:
			# The heavy's full charge has two states. Launcher resting: letting go knocks him back (Orb's line). Launcher ready: it launches (the line is waiting on Game Design and Narrative: it shows once `prompt.hint_full_launch` exists).
			var launching: bool = m.launcher_ready
			var key: String = "taught_charge_launch" if launching else "taught_charge"
			var line: String = UiData.t("prompt.hint_full_launch" if launching else "prompt.hint_full")
			var shown_n: int = 2 if UiPrefs.get_bool(key) else int(UiPrefs.get_value(key + "_n", 0))
			var limit: int = 2 if UiData.feature("quiet_hints") else 1   # quiet_hints: the line shows the first two times, then not
			if line != "prompt.hint_full_launch" and shown_n < limit:
				hub.hint = {"id": "full_charge", "key": "full_charge", "text": line, "kind": "hint", "age": 0.0, "plain": true}
				UiPrefs.set_value(key + "_n", shown_n + 1)
				if shown_n + 1 >= limit:
					UiPrefs.set_bool(key, true)
				return
		if m.ai and m.open_left > 0.0 and _humans() >= 1 and UiStance.three() and not UiPrefs.get_bool("taught_miss"):
			hub.hint = {"id": "first_miss", "key": "first_miss", "text": UiData.t("prompt.hint_miss"), "kind": "hint", "age": 0.0, "plain": true}
			UiPrefs.set_bool("taught_miss", true)
			return


var _form_at: Array = [-1, -1]
var _form_since: Array = [9.0, 9.0]   # seconds since a body last moved or removed the sign
var _form_pushed: Array = [false, false]


func _update_form(reduced: bool) -> void:
	var o: Dictionary = {} if UiFast.on else _o()   # built (below) only for a chip that is wanted: it is 5 us a frame for nothing otherwise
	for i in range(2):
		var chip: UiLayer = _l_form[i]
		var m: UiFighterModel = hub.models[i] if i < hub.models.size() else null
		if m == null:
			chip.update_sig(null)
			continue
		var ready: bool = bool(m.avail["transform"]) and not m.ai
		if ready and not bool(_form_ready_prev[i]):
			form_prompt_shown.emit(i, m.device)
		_form_ready_prev[i] = ready
		_full_spent[i] = UiFormPrompt.full_spent(_full_spent[i], not hub.tug.is_empty() or m.rs_spent, m.rs_held)
		m.rs_spent = false
		var full: bool = UiFormPrompt.full_wanted(m) and not _full_spent[i] and not hub.sim_paused and _lb < 0.5   # full_sign: a full stick takes the slot
		var want: bool = full or (UiFormPrompt.wanted(m) and not hub.sim_paused and _lb < 0.5)
		if want and o.is_empty():
			o = _o()
		var at: int = -1
		var box: Rect2 = layout.form[i]
		if want:
			var up_box := Rect2(Vector2(box.position.x, size.y * 0.16), box.size)
			var bodies: Array = []
			for k in range(hub.models.size()):
				var an: Dictionary = anchor_fn.call(k) if anchor_fn.is_valid() else {}
				# the body as it is drawn in THIS half: an enemy has one record a half, the other player is in my record
				if an.has("halves"):
					an = an["halves"][i]
				elif k != i and k < 2 and anchor_fn.is_valid():
					an = (anchor_fn.call(i) as Dictionary).get("other", an)
				if bool(an.get("visible", false)):
					bodies.append(UiHints.body_box(an, layout.vp))
			if UiLayout.second_place and bool(layout.form_taken[i]):   # no room under this column: no sign anywhere; a ready form's chip says it
				up_box = box
				bodies.append(box)
			# sign_off_globe: the planet map is drawn over the sign, and the second place (16% down) is where the map stands. The map (grown by what the pulse swells the chip) is then one more thing the sign may not stand on, and where it lies on the second place that place moves to just under it, over the column's own cards and prompt row. Off the screen or onto the first place, it does not move, so there is none.
			if UiData.feature("sign_off_globe") and layout.map.size.y > 0.0:
				var swollen: Rect2 = layout.map.grow(box.size.x * UiFormPrompt.PULSE_SCALE * 0.5)
				if swollen.intersects(up_box):
					var below := Rect2(Vector2(up_box.position.x, layout.map.end.y + 12.0 * layout.s), up_box.size)
					if Rect2(Vector2.ZERO, layout.vp).encloses(below) and not below.intersects(box):
						up_box = below
				bodies.append(swollen)
			at = UiFormPrompt.place([box, up_box], bodies, _form_at[i], _form_since[i], _form_pushed[i])
			if at == 1:
				box = up_box
		var moved: bool = want and at != _form_at[i] and (int(_form_at[i]) >= 0 or _form_pushed[i] or at < 0)   # not the game turning it on
		_form_since[i] = 0.0 if moved else float(_form_since[i]) + _dt
		_form_pushed[i] = want and at < 0
		_form_at[i] = at
		var plan: Dictionary = UiFormPrompt.plan(m, box, layout.s, o) if want and at >= 0 else {}
		_form_plan[i] = plan
		var was_shown: bool = m.form_shown
		m.form_shown = not plan.is_empty()
		m.form_loud = want and not full and plan.is_empty()
		if m.form_shown != was_shown:
			_l_hints_invalidate()   # the legend moves under the chip, and the prompt row drops or takes back its own Transform chip
		var holder: Node2D = _form_holder[i]
		if plan.is_empty():
			chip.update_sig(null)
			holder.visible = false
			_form_t[i] = 0.0
			continue
		_form_t[i] += _dt
		var fade: float = 1.0 if (reduced or full) else clampf(float(_form_t[i]) / 0.15, 0.0, 1.0)   # "let go now" is not faded in
		chip.update_sig(UiFormPrompt.sig(m, plan, reduced))
		var pu: float = 0.0 if reduced else UiFormPrompt.pulse(_t)
		var centre: Vector2 = (plan["rect"] as Rect2).get_center()
		if chip.size != layout.vp:
			chip.size = layout.vp
		if chip.position != -centre:
			chip.position = -centre
		holder.position = centre
		holder.visible = true
		holder.scale = Vector2.ONE * (1.0 + UiFormPrompt.PULSE_SCALE * pu)
		holder.modulate = Color(1.0, 1.0, 1.0, _intro_a * fade * (1.0 if reduced else lerpf(UiFormPrompt.PULSE_ALPHA_LOW, 1.0, pu)))


func _paint_form(ci: CanvasItem, slot: int) -> void:
	if slot >= hub.models.size() or (_form_plan[slot] as Dictionary).is_empty():
		return
	UiFormPrompt.draw(ci, hub.models[slot], _form_plan[slot], layout.s, bool(opts["reduced_motion"]))


## The marker over a human's fighter: the pill with the label while the control hints show (the opening seconds), then, with "Mark my fighter" on Always (the default), a small steady
## pointer in the fighter's lane colour for the whole fight. {a: alpha, compact: pointer only}. Off, or the Intro choice after the opening, shows nothing.
func _you_marker(m: UiFighterModel) -> Dictionary:
	var mode: String = str(opts["you_marker"])
	if m.you_label == "" or mode == "off":
		return {"a": 0.0, "compact": false}
	var a: float = _you_alpha(m)
	if a > 0.01:
		return {"a": a, "compact": false}
	if mode == "always":
		return {"a": 0.9, "compact": true}
	return {"a": 0.0, "compact": false}


func _paint_you(ci: CanvasItem) -> void:
	if not anchor_fn.is_valid():
		return
	for m in hub.models:
		var yk: Dictionary = _you_marker(m)
		if float(yk["a"]) > 0.01 and m.you_label != "":
			var an: Dictionary = anchor_fn.call(m.slot)
			var ea: Dictionary = UiHints.edge_arrow(an, layout.safe, layout.s)
			if ea.is_empty():
				if not UiData.feature("minimal_hud"):
					UiHints.draw_you(ci, m.you_label, an, layout.s, float(yk["a"]), layout.safe, m.aura, bool(yk["compact"]))
			else:
				UiHints.draw_you_edge(ci, m.you_label, ea, layout.s, float(yk["a"]), m.aura)   # the fighter is off screen: an arrow on the edge points to it


func _paint_tele(ci: CanvasItem) -> void:
	UiReads.draw_telegraph(ci, hub, layout, layout.s, bool(opts["show_prompts"]), bool(opts["reduced_motion"]))


## Whether a beam struggle is on, or ended less than 0.3 s ago: the pointer chips stay down.
func _struggle_holds_chips() -> bool:
	if hub.tug.is_empty():
		return false
	return str(hub.tug["end"]) == "" or float(hub.tug["end_t"]) < 0.3


## The line the cue caption says now: a beam struggle while one is on, else that a launch is open for a human; "" for nothing.
func caption_text() -> String:
	if not hub.caption.is_empty():
		return str(hub.caption["text"])
	if _cap_open_left > 0.0:
		# RL-555: the line names B, so a pad that is not an Xbox-layout one is told to hit the lit button (the words Legal already cleared).
		if not bool(opts["touch_ui"]) and ["ps", "switch", "generic"].has(_cap_open_m.device):
			return UiData.t("prompt.hint_miss")
		return _line_for(_cap_open_m, "prompt.cap_open")
	return ""


## The lines the Captions setting shows now, the foot first: the moment's own line (a beam struggle, an opening), then the sounds'. In a letterboxed moment only the sounds' stay.
func caption_lines() -> PackedStringArray:
	var out := PackedStringArray()
	if _lb < 0.5 and caption_text() != "":
		out.append(caption_text())
	out.append_array(hub.sounds.texts())
	return out


## Where those lines are drawn at one of the three places along the foot: [{text, rect}], the foot first. Centred in "mid"; "left" and "right" stand a quarter in from that side.
func caption_stack(place: String = "") -> Array:
	var out: Array = []
	var fs: int = UiText.px(16.0, layout.s)
	var h: float = UiText.height(fs) + 12.0 * layout.s
	var foot: float = layout.strip.position.y if (layout.strip.size.y > 0.0 and not UiData.feature("minimal_hud")) else layout.safe.end.y
	if layout.touch_reserve.size.y > 0.0:
		foot = minf(foot, layout.touch_reserve.position.y)
	var at: String = _cap_place if place == "" else place
	if _lb >= 0.5:
		at = "mid"   # on the letterbox bar, under the picture
	var cx: float = layout.vp.x * (0.25 if at == "left" else (0.75 if at == "right" else 0.5))
	var y: float = foot - 8.0 * layout.s
	for t in caption_lines():
		var w: float = minf(UiText.width(t, fs) + 28.0 * layout.s, layout.safe.size.x)
		var x: float = clampf(cx - w * 0.5, layout.safe.position.x, layout.safe.end.x - w)
		out.append({"text": t, "rect": Rect2(x, y - h, w, h)})
		y -= h + 4.0 * layout.s
	return out


## The moment's own line's place (the lowest of the stack).
func caption_rect() -> Rect2:
	var st: Array = caption_stack()
	return st[0]["rect"] if not st.is_empty() else Rect2()


## What the lines must not cover: the fighters' bodies and the pointer chips.
func _caption_obstacles() -> Array:
	var out: Array = []
	var pf: Dictionary = _inset_frame()
	if UiPartnerInset.shown(pf):
		out.append((pf["rect"] as Rect2).grow(4.0))   # the partner's strip is open: a caption line keeps off it
	if anchor_fn.is_valid():
		for i in range(mini(2, hub.models.size())):
			var bb: Rect2 = UiHints.body_box(_anchor(i), layout.vp)
			if bb.size.x > 0.0:
				out.append(bb)
	for i in range(_l_chips.size()):
		var chip: UiLayer = _l_chips[i]
		if chip.visible:
			out.append(Rect2(chip.position, chip.size))
	if _pill_visible():
		out.append(layout.feedback_btn)
	return out


func _caption_clear(place: String, obstacles: Array) -> bool:
	for line in caption_stack(place):
		for o in obstacles:
			if (line["rect"] as Rect2).intersects(o):
				return false
	return true


## The lines stay where they stand until something comes under them, then move to a clear place, at most twice a second; they are drawn or they are not.
func _update_caption() -> void:
	var on: bool = bool(opts["edge_captions"]) and not hub.sim_paused and not hub.intro_active and not caption_lines().is_empty()
	if not on:
		_cap_place = "mid"
		_cap_place_t = -1.0
		_l_caption.update_sig(null)
		return
	var obstacles: Array = _caption_obstacles()
	if (_cap_place_t < 0.0 or _t - _cap_place_t >= 0.5) and not _caption_clear(_cap_place, obstacles):
		for p in ["mid", "left", "right"]:
			if _caption_clear(p, obstacles):
				_cap_place = p
				_cap_place_t = _t
				break
	if _cap_place_t < 0.0:
		_cap_place_t = _t - 0.5
	var sig: Array = []
	for line in caption_stack():
		sig.append([line["text"], (line["rect"] as Rect2).position])
	_l_caption.update_sig(sig)


## The partner's slot for the inset: the host's own answer when it gives one, else the other seat of a network match in a Pile-On (local split play shows the partner's half already: no partner).
func partner_slot() -> int:
	if partner_fn.is_valid():
		return int(partner_fn.call())
	if lan != null and lan.in_match and UiData.name_mode == "horde":
		var p: int = 1 - _lan_slot()
		return p if p >= 0 and p < hub.models.size() else -1
	return -1


## The strip's frame while a partner inset is up and its setting allows it; {} otherwise.
func _inset_frame() -> Dictionary:
	if not inset_fn.is_valid() or not UiData.feature("partner_inset") or str(opts["partner_inset"]) == "off" or str(opts["camera_panels"]) == "off":
		return {}
	var f: Dictionary = inset_fn.call()
	return f if UiPartnerInset.shown(f) else {}


func _inset_name(frame: Dictionary) -> String:
	var ps: int = int(frame.get("partner_slot", -1))
	return hub.models[ps].name if ps >= 0 and ps < hub.models.size() else ""


func _inset_specs(local: int) -> Array:
	if not bool(opts["show_prompts"]) or not UiData.feature("partner_swing") or local < 0 or local >= hub.models.size():
		return []   # hints off, or no swing yet (a tap of Up would do nothing to the strip): no Up chip
	var m: UiFighterModel = hub.models[local]
	return UiGlyphs.group_specs(["partner_view"], m.device if m.device != "" else "kbd", m.slot, "neutral", UiHints.preset_id(m, _o()))


func _update_inset() -> void:
	var f: Dictionary = _inset_frame()
	var ps: int = int(f.get("partner_slot", -1))
	_l_inset.update_sig(UiPartnerInset.sig(f, _inset_name(f), ps, bool(f.get("up_hold", false)), not _inset_specs(1 - ps).is_empty() if ps in [0, 1] else false, UiText.size_mult) if not f.is_empty() else null)


func _paint_inset(ci: CanvasItem) -> void:
	var f: Dictionary = _inset_frame()
	if f.is_empty():
		return
	var ps: int = int(f["partner_slot"])
	var lane: Color = hub.models[ps].aura if ps >= 0 and ps < hub.models.size() else Color(0.7, 0.7, 0.7)
	var local: int = 1 - ps if ps in [0, 1] else -1   # the other seat is this picture's player
	UiPartnerInset.draw(ci, f, _inset_name(f), lane, _inset_specs(local), UiData.t("prompt.inset_up"), layout.s, bool(f.get("up_hold", false)))


func _paint_caption(ci: CanvasItem) -> void:
	var fs: int = UiText.px(16.0, layout.s)
	UiText.no_outline = true
	for line in caption_stack():
		var r: Rect2 = line["rect"]
		UiIcons.rrect(ci, r, r.size.y * 0.4, Color(UiLook.col(UiLook.SCRIM), 0.78), Color(UiLook.col(UiLook.EDGE), 0.4), 1.2)
		UiText.draw(ci, str(line["text"]), Vector2(r.get_center().x, r.position.y + (r.size.y - UiText.height(fs)) * 0.5 + UiText.ascent(fs)), fs, Color(UiLook.col(UiLook.INK), 0.95), 0)
	UiText.no_outline = false


func _paint_hint(ci: CanvasItem) -> void:
	UiReads.draw_hint(ci, hub, layout, layout.s)


func _paint_pause(ci: CanvasItem) -> void:
	var r: Rect2 = layout.pause_btn
	if r.size.y <= 0.0:
		return
	UiIcons.rrect(ci, r, r.size.y * 0.25, Color(UiLook.col(UiLook.SCRIM), 0.7), Color(UiLook.col(UiLook.EDGE), 0.6), 1.6)
	var c: Vector2 = r.get_center()
	var bw: float = r.size.x * 0.11
	var bh: float = r.size.y * 0.32
	var ink := Color(UiLook.col(UiLook.INK), 0.95)
	ci.draw_rect(Rect2(c.x - bw * 1.8, c.y - bh, bw, bh * 2.0), ink)
	ci.draw_rect(Rect2(c.x + bw * 0.8, c.y - bh, bw, bh * 2.0), ink)


## The pixels from the top of the screen under which Full touch's buttons must sit (the plates' lower edge; -1 when not Full touch).
## The host passes it as SimTouch.layout's last argument in touch_layout(), the same call the HUD draws from, so what is drawn is what is hit.
func touch_top_limit() -> float:
	return layout.touch_top_limit


## The touch targets the HUD owns, name to global rectangle: the stance ring of each human fighter ("stance_0" to "stance_3",
## with a "slot" in touch_target_at) and "pause". Empty unless the touch_ui option is on. Controls hit-tests these; the HUD
## never consumes a touch itself (docs/controls/platform-plan.md section 7).
func touch_rects() -> Dictionary:
	var out: Dictionary = {}
	if not bool(opts["touch_ui"]):
		return out
	if layout.pause_btn.size.y > 0.0:
		out["pause"] = layout.pause_btn
	if _pill_visible():
		out["feedback"] = layout.feedback_btn
	if _transform_avail() and not layout.touch_ctrl.is_empty() and not layout.touch_full:
		out["transform"] = UiTouchControls.rect_of(UiTouchControls.circle(layout, "context"))
	return out


## Which target of the HUD's own a screen point is on: {name: pause | feedback | transform, slot: -1}, or {}. The attack, guard and power
## buttons and the stick are Controls' (SimTouch.widget_at, with the same layout); the host asks the HUD first, so pause and feedback win.
func touch_target_at(p: Vector2) -> Dictionary:
	var r: Dictionary = touch_rects()
	for k in ["pause", "feedback", "transform"]:
		if r.has(k) and (r[k] as Rect2).has_point(p):
			return {"name": k, "slot": -1}
	return {}


## The prompt row gives way to its own body (docs/ui/hud-spec.md, "The prompt row gives way to a thrown body"): while that player is thrown or sliding and the body reaches the row, the row is left out
## until the flight ends. It sits at the top of its column, so there is nowhere higher to step to. No fade, no following.
var _row_out: Array = [false, false]


## No box blinks (docs/ui/hud-spec.md, "No box blinks"): whatever takes it away or brings it back, a box that is on stays BOX_STAY and one that has gone stays away
## LEGEND_AWAY. A body really behind it takes it at once. One record a seat for the list, the box beside the map and the stance row: {on, up, gone, a}.
var _box_list: Array = [_box_new(), _box_new()]
var _box_side: Array = [_box_new(), _box_new()]
var _box_row: Array = [_box_new(), _box_new()]
var _side_kept: Array = [{}, {}]     # where the box beside the map was, how big and how many lines, held until it has had its time
var _row_held: Array = [false, false]   # the stance row is drawn past its own reason to be up (or easing out): from the model as it is now
var _row_stances: Array = [false, false]   # it had its stances when last wanted (without them it is the Transform chip alone)
var _side_held: Array = [false, false]
var _side_seen: Array = [null, null]   # the list's signature the lines beside the map were last worked out for
var _many_fade: Array = []           # UiMany.eased: the arrows on the screen and how far in each is


static func _box_new() -> Dictionary:
	return {"on": false, "up": 0.0, "gone": 1.0e9, "a": 0.0}


func _boxes_reset() -> void:
	_box_list = [_box_new(), _box_new()]
	_box_side = [_box_new(), _box_new()]
	_box_row = [_box_new(), _box_new()]
	_side_kept = [{}, {}]
	_side_held = [false, false]
	_side_seen = [null, null]
	_many_fade = []


## One step of a box's record: it is on when `want` and it has been away long enough (`urgent` does not wait). `cut`: gone at once. Otherwise a box that is no longer wanted stays its time.
func _box_step(b: Dictionary, want: bool, cut: bool, urgent: bool = false) -> bool:
	if not bool(b["on"]):
		b["gone"] = float(b["gone"]) + _dt
		if want and not cut and (urgent or float(b["gone"]) >= LEGEND_AWAY):
			b["on"] = true
			b["up"] = 0.0
		return bool(b["on"])
	b["up"] = float(b["up"]) + _dt
	if cut or (not want and float(b["up"]) >= BOX_STAY):
		b["on"] = false
		b["gone"] = 0.0
	return bool(b["on"])


## Whether the idle quiet (nothing has changed) may take a box now: never before its time. A beam struggle's cut does not wait.
func _quiet_takes(m: UiFighterModel, b: Dictionary) -> bool:
	if not bool(_quiet_on[clampi(m.slot, 0, 1)]):
		return false
	if not hub.tug.is_empty() and str(hub.tug.get("end", "")) == "":
		return true
	return not (bool(b["on"]) and float(b["up"]) < BOX_STAY)


## A line that warns of a swing from behind does not wait its turn.
func _urgent_line(m: UiFighterModel) -> bool:
	return m.teach_left > 0.0 and m.teach == UiData.t("prompt.horde_behind_hint")


## The list and the box beside the map, after every other rule has had its say: `lsig` is what the list would show, null for none.
func _list_gate(m: UiFighterModel, lsig):
	var s: int = clampi(m.slot, 0, 1)
	if not _box_step(_box_list[s], lsig != null, lsig == null, _urgent_line(m) or _legend_one_row(m)):   # (the one row does not wait out a list's time away: a slide is over in a second)
		_box_step(_box_side[s], false, true)
		_side_kept[s] = {}
		_side_held[s] = false
		_side_seen[s] = null
		return null
	# The box beside the map: whether the list has lines for it now, worked out only when the list changes.
	var key: Array = [lsig, bool((_box_side[s] as Dictionary)["on"]) or float((_box_side[s] as Dictionary)["gone"]) >= LEGEND_AWAY]
	if _side_seen[s] != key:
		_side_seen[s] = key
		var at: Array = _legend_at(m, s)
		(at[1] as Dictionary).erase("beside_keep")
		var p: Dictionary = UiHints.plan(m, at[0], layout.s, at[1])
		var n: int = int(p.get("beside_n", 0))
		if n > 0:
			_side_kept[s] = {"n": n, "box": p["beside_box"], "at": (at[0] as Rect2).position, "room": (at[1] as Dictionary)["beside"], "row_h": p["row_h"]}
		_box_side[s]["want"] = n > 0
	var wants: bool = bool((_box_side[s] as Dictionary).get("want", false))
	var col: int = int(_lc_col[s])   # the column the list stands in: the box beside the map is that column's
	var owner: UiFighterModel = hub.models[col] if col < hub.models.size() else m
	var on: bool = _box_step(_box_side[s], wants, owner.form_shown and layout.form[col].intersects(layout.guide_beside[col]))
	_side_held[s] = on and not wants
	return (lsig as Array) + [bool(_side_held[s]), on or float((_box_side[s] as Dictionary)["gone"]) >= LEGEND_AWAY]


## The stance row, eased: it comes and goes over BOX_EASE, and is cut only for what would lie on it.
func _row_gate(m: UiFighterModel, want_sig, cut: bool) -> void:
	var s: int = m.slot
	var layer: UiLayer = _l_prompts[s]
	var b: Dictionary = _box_row[clampi(s, 0, 1)]
	var on: bool = _box_step(b, want_sig != null, cut)
	if cut:
		b["a"] = 0.0
	else:
		b["a"] = move_toward(float(b["a"]), 1.0 if on else 0.0, _dt / BOX_EASE)
	layer.self_modulate.a = float(b["a"])
	_row_held[clampi(s, 0, 1)] = false
	var touch_on: bool = bool(opts["touch_ui"])
	var prompts_on: bool = bool(opts["show_prompts"])
	if on and want_sig != null:
		_row_stances[clampi(s, 0, 1)] = touch_on or UiPrompts.stance_visible(m, prompts_on)
		layer.update_sig(want_sig)
	elif float(b["a"]) <= 0.0:
		layer.update_sig(null)
	elif not cut:
		# Within its time, or going: it is drawn from the model as it is now, so the Transform chip is gone the moment the form is.
		if bool(_row_stances[clampi(s, 0, 1)]):
			_row_held[clampi(s, 0, 1)] = true
			layer.update_sig(UiPrompts.sig(m, prompts_on, touch_on, UiHints.preset_id(m, _o())) + [_marks_col(s), true])
		elif not (bool(m.avail["transform"]) and not m.form_shown):
			# The chip was all there was, and the form is gone: nothing true is left to hold.
			b["on"] = false
			b["gone"] = 0.0
			b["a"] = 0.0
			layer.update_sig(null)
## The column a player's marks (the prompt row) stand in: their list's, so the two go together, the computer's taking the one the player left it. Only as a clean trade: where both would fall
## in one column (halves one above the other), each keeps their own, and nothing is drawn on anything. Their own with features.json legend_own_half off, on touch and in one picture.
func _marks_col(slot: int) -> int:
	if slot > 1 or hub.models.size() < 2 or layout.touch_ui or not _legend_split():
		return slot
	var cols: Array = [int(_lc_col[0]), int(_lc_col[1])]
	for i in 2:
		if (hub.models[i] as UiFighterModel).ai and not (hub.models[1 - i] as UiFighterModel).ai:
			cols[i] = 1 - int(cols[1 - i])
	return slot if cols[0] == cols[1] else int(cols[slot])


## What the prompt row is planned with: the usual, and the edge of the column it stands in.
func _prompt_o(slot: int) -> Dictionary:
	var o: Dictionary = _o()
	var col: int = _marks_col(slot)
	o["left"] = (layout.plate[col] as Rect2).position.x < layout.vp.x * 0.5
	return o


var _row_col: Array = [0, 1]   # the column each prompt row was last placed in: a change starts its way round its body again


func _prompt_rect(slot: int) -> Rect2:
	return Rect2() if _row_out[slot] else layout.prompts[_marks_col(slot)]


## Whether the chips the row would draw at `rect` lie over `body`.
func _row_covers(m: UiFighterModel, rect: Rect2, body: Rect2) -> bool:
	return UiPrompts.plan(m, rect, layout.s, _prompt_o(m.slot)).any(func(c): return (c["rect"] as Rect2).intersects(body))


func _prompt_give_way(m: UiFighterModel, touch_on: bool) -> void:
	var slot: int = m.slot
	var col: int = _marks_col(slot)
	if slot < 2 and col != int(_row_col[slot]):
		_row_col[slot] = col
		_row_out[slot] = false
	var home: Rect2 = layout.prompts[col]
	if not m.flung or touch_on or home.size.y <= 0.0 or not anchor_fn.is_valid():   # (on touch the row is the targets themselves: they stay put)
		_row_out[slot] = false
		return
	if _row_out[slot]:
		return
	var a: Dictionary = _anchor(slot)
	var at: Vector2 = a.get("pos", Vector2.ZERO)
	var tall: float = float(a.get("h", 0.0))
	# Not the anchor's "visible": in the one full picture the camera answers no for player two, and for player one past the middle of it, with the body on the
	# screen (split_frame.gd, hud_anchor). The place and height say whether there is a body to give way to.
	if at == Vector2.ZERO or tall <= 0.0 or not Rect2(Vector2.ZERO, layout.vp).grow(tall).has_point(at):
		return
	var gap: float = maxf(8.0 * layout.s, 5.0)
	var body := Rect2(at - Vector2(tall, tall) * 0.6, Vector2(tall, tall) * 1.2).grow(gap)   # a thrown body tumbles: the same room every way
	_row_out[slot] = _row_covers(m, home, body)


func _paint_prompts(ci: CanvasItem, slot: int) -> void:
	if slot >= hub.models.size():
		return
	UiPrompts.draw(ci, hub.models[slot], _prompt_rect(slot), layout.s, _row_o(slot))


func _row_o(slot: int) -> Dictionary:
	var o: Dictionary = _prompt_o(slot)
	if bool(_row_held[clampi(slot, 0, 1)]):
		o["held"] = true
	return o


## The device family that last sent input for a slot (kbd, xbox, ps, switch, deck, generic): prompts use its glyphs.
func set_device(slot: int, family: String) -> void:
	var m: UiFighterModel = hub.model(slot)
	if m != null and m.device != family:
		m.device = family


func _paint_ring_base(ci: CanvasItem) -> void:
	UiSplit.draw_ring_base(ci, layout, layout.s, _o())


func _paint_ring(ci: CanvasItem) -> void:
	UiSplit.draw_ring_marks(ci, layout, hub, _split, layout.s, _o())


func _paint_tug(ci: CanvasItem) -> void:
	UiTug.draw(ci, hub, _tug_plan, _o())


func _paint_many(ci: CanvasItem) -> void:
	UiMany.draw(ci, hub, _many_marks, layout.s, _o())


## A fighter's ring colour as text (the chips redraw when it changes, as it can with a colour-vision preset).
func _aura_of(slot: int) -> String:
	var m: UiFighterModel = hub.model(slot)
	return m.aura.to_html(false) if m != null else ""


func _paint_chip(ci: CanvasItem, slot: int) -> void:
	for ch in _chips:
		if int(ch["slot"]) == slot:
			if str(ch.get("kind", "")) == "incoming":
				UiIncoming.draw(ci as Control, hub, ch, layout.s, _o())
			else:
				UiSplit.draw_chip(ci as Control, hub, slot, ch["dir"], _chip_text[slot], layout.s, _o())


## The share of the divider's slam flash allowed now: asked of the register once, as the slam begins; none under Reduce flashing or Reduced motion.
func _slam_scale(slam: float) -> float:
	if bool(opts["reduce_flashing"]) or bool(opts["reduced_motion"]):
		_slam_prev = slam
		return 0.0
	if slam > 0.5 and _slam_prev <= 0.5:
		_slam_scale_v = clampf(float(flash_fn.call("divider_slam", slam, 0.02)), 0.0, 1.0) if flash_fn.is_valid() else 1.0
	elif slam < 0.1:
		_slam_scale_v = 1.0
	_slam_prev = slam
	return _slam_scale_v


## The divider's two bars (a dark edge under a light line): transform only, no draw commands. Updated when its rounded
## geometry changes.
func _update_divider() -> void:
	var geo: Dictionary = {}
	if UiSplit.divider_visible(layout, _split, layout.s) and _lb < 0.5:
		geo = UiSplit.divider_geometry(layout, _split, layout.s)
		var sl0: float = float(geo["slam"]) if not geo.is_empty() else 0.0
		var sc: float = _slam_scale(sl0)
		if not geo.is_empty() and sc < 1.0:
			geo["slam"] = sl0 * sc
			geo["w"] = maxf(2.0, 2.0 * layout.s) * (1.0 + 1.5 * float(geo["slam"]))
	var key: Array = UiSplit.divider_key(geo)
	if key == _div_key:
		return
	_div_key = key
	var on: bool = not geo.is_empty()
	_div_dark.visible = on
	_div_light.visible = on
	if not on:
		return
	var len: float = float(geo["len"])
	var w: float = float(geo["w"])
	var a: float = float(geo["a"])
	var slam: float = float(geo["slam"])
	for pair in [[_div_dark, w + 3.0], [_div_light, w]]:
		var bar: ColorRect = pair[0]
		var bw: float = pair[1]
		bar.size = Vector2(len, bw)
		bar.pivot_offset = bar.size * 0.5
		bar.position = (geo["mid"] as Vector2) - bar.size * 0.5
		bar.rotation = float(geo["angle"])
	_div_dark.color = Color(UiLook.col(UiLook.INK_DARK), 0.5 * a)
	_div_light.color = Color(UiLook.col(UiLook.INK), lerpf(0.55, 1.0, slam) * a)


## The clear zone of a fighter's pane while the panes are open (a polygon; empty when there is no divider). The fighter's
## anchor should stay inside it (Camera's test uses this).
func pane_clear_zone(slot: int) -> PackedVector2Array:
	if not UiSplit.divider_active(_split):
		return PackedVector2Array()
	return layout.pane_zone(slot == 1, _split["c"], _split["n"])
