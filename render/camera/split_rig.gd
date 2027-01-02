class_name SplitRig
extends RefCounted
## The dynamic split screen's brain (docs/camera/split-screen.md). It reads the sim state once per tick and produces a
## SplitFrame: whether the screen is one view or two panes, where the divider is, and each pane's camera. It never
## writes the sim, draws no sim random numbers and runs on the fixed DT, so it is a pure function of the ticks so far.
##
## Call step(S, vw, vh, events) after each SimCore.step (events: that tick's S.out.fx, before it is cleared), and
## frame(alpha) once per displayed frame for the interpolated result.

const DT: float = 1.0 / 60.0

# --- settings (the player's) ---
var net_launch_ease: bool = true     # a network match: a launch's shot and the picture's hand-over to this PC's player move by the ordinary eases (docs/camera/pending/net-launch); false: as before
var net_seat: int = -1               # a network match (LAN or online): this PC's seat, set by the host (main.lan_start); -1 none. The picture is
                                      # this PC's player's alone, never a split: in a Pile-On the other seat is framed as away, in a duel the far
                                      # player is followed alone (Orb's LAN notes, 2026-12-20: the partner pointers and the map guide)
var solo_split: bool = true            # against the AI: split like two players (false: follow the human fighter alone when far)
var reduced_motion: bool = false
var pitch_deg: float = 0.0               # the cameras' pitch (Rendering's debug toggle sets it); 0 is straight on
var keep_opponent_in_view: bool = true      # the computer a human launched is followed by a pane, never held out of frame (see _keeps_in_view); false is the old behaviour
var test_human_slot: int = -2           # tools only: -2 reads the sim (a fighter with no AI is a human); 0 or 1 says that slot is the human, -1 none (probes that play AI against AI as player against computer)
var launch_follow: String = "auto"    # "auto" (a human who was launched chases; a human who launched the computer keeps the computer in a pane), "hold" (the old hybrid: stay with the human attacker, then the impact cut), "chase" or "split" (camera-v2.md section 3)
var zoom_pref: float = CamParams.ZOOM_PREF_DEFAULT   # the player's zoom setting, 0 to 10 (default 7)
var pane_request_fn: Callable = Callable()   # (slot) -> {"kind": "normal" | "search", ...}: the hiding hook, unused

# --- view ---
var vw: float = 1280.0
var vh: float = 720.0
var vh_s: float = 720.0   # the height the rig sizes by: vh, at most vw * SIZE_ASPECT (a 16:10 screen frames as 16:9, with more room)

# --- orientation (section 5) ---
var u: float = 0.0                     # held signed separation slot 0 to slot 1, shortest way, hysteretic
var sigma_u: int = 1                   # the sign the held separation asks for
var sigma_shown: int = 1               # the layout on screen
var phi: float = 0.0                   # smoothed tilt
var theta: float = 0.0                 # angle of the divider normal
var swing_t: float = -1.0
var _swing_th0: float = 0.0
var _swing_th1: float = 0.0
var _swing_dur: float = CamParams.T_SWING
var _flip_age: float = 99.0
var _prev_d: float = 0.0
var _prev_ad: float = 0.0
var _sep_rate: float = 0.0             # d|u|/dt, units a second (positive while they move apart)

# --- trigger and layout (sections 2, 6, 7) ---
var split_wanted: bool = false
var _view_lost: bool = false             # a fighter is outside the shared view as it is now (the split opens fast)
var sep: float = 0.0
var _below_t: float = 0.0
var _above_t: float = 0.0
var _layout_age: float = 99.0          # time since split_wanted last changed
var r_now: float = 1.0
var _slam_slot: int = -1
var _slam_sep0: float = 1.0
var _slam_last_rem: float = 9.0
var _flash: float = 0.0
var _slam_done: bool = false
var _mode_changes: Array = []          # times of split/merge decisions, for the tests
var _mode_reasons: Array = []          # why, in step with _mode_changes
var time: float = 0.0

# --- expansion and solo shots (sections 8 and 9) ---
var e: float = 0.0
var e_slot: int = -1
var e_target: float = 0.0
var e_hold: bool = false               # keep the pane expanded until the panes have merged
var sliver: float = 0.0
var solo_kind: String = ""
var _ko_shown = null   # the KO body whose close-up has played; a 2v2's fight keeps its KO after it (sim/core/cross.gd)
var _ac_w: float = 0.0     # a finished fight's winner's lead toward his focus across, signed along the line: -1 to 1, eased at 1 a FOCUS_EASE
var _ac_hold: int = 0      # ticks the KO close-up's pane holds the screen after it ends, while the layout settles behind it
var _ac_won: int = -1      # the finished fight's standing winner, or -1
var solo_slot: int = -1
var solo_prio: int = 0
var solo_w: float = 0.0
var solo_target: float = 0.0
var solo_phase: String = ""
var solo_t: float = 0.0
var _solo_dur: float = 0.0
var _land_t: float = 0.0
var _launch_anchor_x: float = 0.5
var _prev_state: Array = ["free", "free"]
var _push: Array = [-1.0, -1.0]
var _shk: PackedFloat64Array = PackedFloat64Array([0.0, 0.0])   # per-pane shake from the shake events {k, x}
var _aim: Array = [null, null]          # per fighter: the (x, y) of the building a brunt is aimed at (launch_depth, chain_link)
var _hit_t: Array = [-1.0, -1.0]        # seconds since this fighter's last building_hit, or -1
var _hit_amp: Array = [0.0, 0.0]
var _hit_hold: Array = [0.0, 0.0]
var _bounce_t: Array = [-1.0e9, -1.0e9]
var _journey_end_evt: Array = [false, false]   # World's journey_end this tick: the chase's follow is over (the state follows it the same tick)
var bounce_pushes: int = 0
var _launch_anchor_y: float = 0.62
var chase_slot: int = -1                # a split pane that chases a launched fighter (no solo shot)
var _chase_land_t: float = 0.0
var _launch_victim: int = -1            # a launched fighter the hybrid rule may hold on the attacker for
var _impact_evt: Array = [false, false]
var _last_pitch: float = 0.0
var _pitch_now: float = 0.0              # the pitch in use: the player's plus a shot's (the transformation's low break)
var _shot_pitch: float = 0.0
var lens_floor: bool = CamPlaces.piece("lensFloor")   # lens-floor (CamParams.LF_*; data/camera/swing.json pieces, off on main): the lens never lower over the fighters' ground than LF_SLOPE of its distance and LF_OVER
var lens_floor_low: bool = CamPlaces.piece("lensFloorLow")   # ... in the shots from below too
var lf_dug: bool = false          # tests only: measured from the ground as the hits left it, as the first cut did
var lf_step: float = CamParams.LF_STEP   # (a check takes the limit out with this one)
var lf_none: int = 0                     # ... and counts by this the ticks the rule left alone for want of a planet
var _lf_low: bool = false         # a shot from below is on, by the shot's own angle
var _lf_new: bool = true          # the next picture starts where it should be (a cut)
var _lf_m: PackedFloat64Array = PackedFloat64Array([0.0, 0.0])    # how much higher each half's picture is for it, units, and its pace
var _lf_v: PackedFloat64Array = PackedFloat64Array([0.0, 0.0])
var _lf_e: PackedFloat64Array = PackedFloat64Array([0.0, 0.0])    # ... what the land right under the lens added at once
var _lf_up: PackedFloat64Array = PackedFloat64Array([0.0, 0.0])   # ... and both together, as drawn
var _lf_w: PackedFloat64Array = PackedFloat64Array([1.0, 1.0])    # how much wider each half's picture is where the feet leave the lift too little room, and its pace
var _lf_wv: PackedFloat64Array = PackedFloat64Array([0.0, 0.0])
var _lf_wide: PackedFloat64Array = PackedFloat64Array([1.0, 1.0])   # ... as drawn
var crater_tip: bool = CamPlaces.piece("craterTip")   # crater-tip (CamParams.CT_*; data/camera/swing.json pieces, off): one tip down for a player whom the land in front of a hole hides
var _ct: Array = [CraterTip.new(), CraterTip.new()]   # each half's
var _ct_new: bool = true          # the next picture starts where it should be (a cut)
var _ct_up: PackedFloat64Array = PackedFloat64Array([0.0, 0.0])   # ... degrees, as drawn
var near_ground: bool = CamPlaces.piece("nearGround")   # near-ground (CamParams.NG_*; data/camera/swing.json pieces, off on main)
var _ng: PackedFloat64Array = PackedFloat64Array([CamParams.NG_LOW, CamParams.NG_LOW])        # each half's least tilt for the near land in front of it, degrees (NG_LOW: none asked)
var _ng_v: PackedFloat64Array = PackedFloat64Array([0.0, 0.0])
var _ng_goal: PackedFloat64Array = PackedFloat64Array([CamParams.NG_LOW, CamParams.NG_LOW])   # ... where it is going
var _ng_t: PackedFloat64Array = PackedFloat64Array([0.0, 0.0])                                # ... and how long less has been asked for
var _ng_top: PackedFloat64Array = PackedFloat64Array()   # the highest land read, a half, a row and a slot of time
var _ng_line: PackedFloat64Array = PackedFloat64Array([NAN, NAN])                             # the fighters' own ground, eased
var _ng_x: PackedFloat64Array = PackedFloat64Array([NAN, NAN])                                # each camera's place last tick, and its pace, units a second
var _ng_pace: PackedFloat64Array = PackedFloat64Array([0.0, 0.0])
var _ng_k: int = 0
var _ng_slot: int = -1
var _ng_tip: PackedFloat64Array = PackedFloat64Array([0.0, 0.0])   # what each half tips beyond _pitch_now, as drawn
var _ng_turn: bool = false         # the world turns, or is about to
var _ng_size: PackedFloat64Array = PackedFloat64Array([1.0, 1.0])  # ... and how much nearer it goes for that (CamParams.NG_SIZE)
var _pitch_shot: float = 0.0             # the pitch in use less the height tilt's: a shot's (and the player's), what makes "the height is the shot's"
var height_tilt: bool = CamPlaces.piece("heightTilt")   # the height tilt (CamParams.HT_*; data/camera/swing.json pieces, off on main)
var more_horizon: bool = CamPlaces.piece("moreHorizon")   # more-horizon (CamParams.MH_*; data/camera/swing.json pieces, off), with the height tilt only: the higher, the more planet it keeps in the picture
var mh_near: float = CamParams.MH_NEAR   # ... (a check asks for 1: as it was until 29 December)
var mh_wide: bool = true   # ... (a check asks for false: pile-wider's size floor as it was until then)
var mh_own: bool = true                      # ... and it keeps up with a player's own climb (CamParams.MH_OWN_*; a check asks for false: as it was until then)
var _mh_here: int = 0                        # ... the players in the match, each once
var _mh_goal: float = 0.0                    # ... the tilt that climb needs, degrees
var ht_horizon: float = CamParams.HT_HORIZON   # ... Orb's dials (render/core/dev_dials.gd): where the horizon is held ...
var ht_cap: float = CamParams.HT_CAP           # ... and the most it tips, degrees (0: off)
var ht: float = 0.0                      # ... the tilt now, degrees (read by the checks)
var _ht_goal: float = 0.0                # ... the tilt it aims at, smoothed
var _ht_v: float = 0.0                   # ... its speed, degrees a second
var _tf_ver: String = ""                 # the transformation shot's version: full, short ("" for a bare cinematic)
var _tf_phase: String = ""               # gather, break or settle
var _tf_g: int = 0                       # the beats in ticks (docs/design/moveset-rules.md 10.8)
var _tf_b: int = 0
var _tf_s: int = 0
var intro_active: bool = false           # between intro_start and clock_start (docs/architecture/intro-phase.md)
var rush_cuts: int = 0                   # long rushes the rusher's pane was cut ahead for (counted for the tests)
var _rush_pin: Array = [false, false]
var _pin_point: Array = [false, false]   # the pin is on a point rush's end (the travel budget's cut put it there), not a fighter
var _rush_wait: Array = [0, 0]            # ticks before a long rush's cut ahead is made (a rush that ends in them is not cut for)
var lunge_holds: int = 0                 # lunges held for (counted for the tests); docs/camera/lunge-framing.md
var lunge_recues: int = 0   # zips cued while a hold or its ease back was on the screen (its frame carried on, eased to the new pair)
var _lg_slot: int = -1                   # the attacker of a lunge being held for, else -1
var _lg_tgt: int = -1
var _wd_slot: int = -1                   # a one-way lunge's attacker during his wind-up (the incoming read counts down; no hold)
var _wd_tgt: int = -1
var _wd_until: float = -1.0e9
var _lg_until: float = -1.0e9            # the hold ends at this time
var _lg_strike: float = -1.0e9           # the sim time of the strike (end of the move out)
var _lg_sep: float = 0.0                 # the separation when the cue came (the one view's zoom holds at it)
var _lg_mid: float = 0.0                 # the pair's midpoint when the cue came (the box's x is counted from it)
var _lg_box: Array = [0.0, 0.0, 0.0, 0.0]   # the zip's frame: x0, x1 (from _lg_mid), y0, y1: the pair at the cue, widened by what the zip will do
var _lg_cap: float = -1.0e9              # the hold never runs past this time
var _sv_hold: bool = false                  # this tick: the trial's struggle holds one view (set in _merged_target; read by _zoom_ease)
var _zpre: Array = [0.0, 0.0]               # each pane's zoom before this tick's comfort cap (the zoom it is going to), for _zoom_ease's brake in the struggle's hold
var struggle_one_view: bool = true          # with the beam trial on (interrupts.json beamPlays.space.enabled): one view through a beam struggle, so VFX's knot is never on the divider (docs/camera/pending/a3-struggle-view). Off, or the trial off: as before
var eased_merge: bool = true              # the panes open and close with a hard edge and a whole line, no blend between two pictures (Orb, 2026-10-18; docs/camera/split-vision.md). Off: the old soft seam
var split_ignores_power: bool = false      # the view splits at the same distance at any power: power widens the shot but doesn't bring the split sooner (docs/camera/split-vision.md). Off: none of it runs
static var split_line_default: String = "standard"   # what a new rig starts with (the checks' --split-line=; the game sets split_line from UI's option)
var split_line: String = split_line_default   # the player's split line: "later", "standard" or "sooner" (CamParams.SPLIT_LINE_*); anything else is standard
var _line_k: float = -1.0                  # the split and merge lines' factor for split_line, eased (-1: not set yet, taken at once)
var _split_k: float = 1.0                  # with split_ignores_power, how much the split and merge lines are lowered for the shot's power
var feather_mode: int = 0                # the feathered sweep of a layout change: 0 off (the default), 1 only under reduced flashing or reduced motion, 2 always
var _gov_arm_until: float = -1.0e9       # the scroll governor is armed (at a charge's cue) until this time ...
var _gov_arm_speed: float = 0.0          # ... as if the view were already moving this fast (units a second)
var flash_ask: Callable = Callable()     # (source, area as a fraction of the screen, step) -> whether the flash register grants it; SplitView sets it
var flash_cut: Callable = Callable()     # (why, area, step) -> {form: cut | ease | wait, wait}: the register's answer for a hard cut (VFX's ask_cut, CD-04); SplitView sets it
var flash_note: Callable = Callable()    # (source, area): a cut the register is told of without asking (only a cut that skipped the gate: none should); SplitView sets it
var cut_asked: int = 0                    # hard cuts that asked the register (CD-04) ...
var cut_refused: int = 0                  # ... the refusals (the cut eased or waited instead)
var cut_unasked: int = 0                  # ... and cuts made without asking (a check fails on any)
var _cut_hold_until: Dictionary = {}       # why -> time: a refused cut waits this long before it asks again
var _tf_calm: bool = false               # this transformation's break is calm: no hard cut (the register refused it, or reduced flashing)
var _tf_w: float = 0.0                   # the hero angle's weight: 0 level, 1 the low angle (the gather eases it in, the settle cranes up)
var _tf_p0: float = 0.0                  # the angle the shot took over (an angle shot still easing), eased from, not jumped
var pw_drawn: bool = true   # pile-wider's size floor counts a player as tall as they're drawn (off: never taller than straight on, as it was; pile_wider_check --old-floor)
var pile_wider: float = float(CamPlaces.data().get("pileWider", 0.0))   # pile-wider (docs/camera/pending/pile-wider): how much further out a Pile-On is drawn under Reduce flashing (a share; 0 off)
var _pw_w: float = 0.0                   # ... what of it the picture has now (log): all of it from a match's start, eased out for a beam struggle and its throw, or when the option is changed
var _pw_cam: Array = []                  # ... the cameras of the frame being made as they were before it, [x, y, zoom] for each half; empty when it changed nothing
var flash_reduced: bool = false          # the reduced-flashing setting (the host passes the register's `reduced`): calmer passes
var scroll_gov_ticks: int = 0            # ticks the scroll governor held the zoom back (counted for the tests)
var _vlx: Array = [0.0, 0.0]             # the velocity the follow point's lead uses, its change per tick limited (units a second)
var _vly: Array = [0.0, 0.0]
var _anchor_hold: Array = [Vector2.ZERO, Vector2.ZERO]   # the anchor a shot used last, held while the shot fades out
var _vsm: Array = [0.0, 0.0]             # each pane's focus speed, eased (units a second)
var scroll_caps: int = 0                # ticks the re-frame limiter held a pane's focus back (counted for the tests)
var _pfy: Array = [0.0, 0.0]
var _onset_cool: Array = [0, 0]          # ticks before another onset may arm the limiter
var _onset_run: Array = [0, 0]           # ticks the limiter has run in this onset
var _pvy_last: Array = [0.0, 0.0]         # the body's measured vertical velocity last tick (units a second), for the set-down test
var _pst: Array = [Vector2.ZERO, Vector2.ZERO]   # the focus step each pane took last tick (units): the limiter lets a step stay as large, never grow
var _ydefer: Array = [0, 0]              # ticks the focus holds its height after a body is set down on lower ground
var _ylet: Array = [0, 0]                # ticks left of the letting go after that hold (join_own)
var _onset: Array = [0, 0]               # ticks left of a motion's onset (his velocity just stepped): the re-frame limiter's window
var _pfx: Array = [0.0, 0.0]              # last tick's pane focus x
var _vsm_m: float = 0.0                  # the one view's
var dips: int = 0                        # brightness dips started (a safety cut, a rush's cut back, the intro's end), for the flash report
var dip_times: Array = []                # the last 64 of their times
var double_panels: int = 0               # double-hit close-ups made (counted for the tests)
var _dbl_start: float = -1.0e9           # the double hit: when its cue came,
var _dbl_contact: float = -1.0e9         # when its blows land,
var _dbl_until: float = -1.0e9           # and until when the main view keeps its rules (no push, the pull-back, half the shake)
var _dbl_last_t: float = -1.0e9          # the last close-up made (the ration)
var brawl_read: Callable = Callable()   # a test's stand-in for DirBrawl.centre (returns the same dictionary, or {})
var brawl_focus_ticks: int = 0           # ticks the merged focus followed a brawl's centre (counted for the tests)
var _bc_on: bool = false                 # the merged focus is the brawl's centre, eased (or easing back to the pair's middle)
var _bcx: float = 0.0
var _bcy: float = 0.0
var _bc_rel_t: float = 0.0
var _lg_rel: bool = false                # the hold has ended and the frame is easing back to the live pair (no step)
var _lg_rel_t: float = 0.0
var _lg_f: Array = [0.0, 0.0, 0.0, 0.0]  # the box as the camera follows it: centre x (from _lg_mid), width, centre y, height (eased, so the merged camera's velocity lead sees a motion and not a step)
var _nopin_until: Array = [-1.0e9, -1.0e9]   # a lunge or a charge by this fighter is not a one-way rush: no cut ahead
var _lead: Array = [0.0, 0.0]   # the lead room a chased launch gets: world units the focus is ahead of him, signed
var _rush_pin_t: Array = [-1.0e9, -1.0e9]   # the last time each pane was pinned (the tests give the arrival a moment)    # the pane is pinned on a rush's arrival point until the rush ends
var last_stand_shots: int = 0              # last-stand shots started (counted for the tests)
var intro_cuts: int = 0                  # the intro's hard cuts (counted for the tests)
var _in_phase: String = ""               # fall, land, arrive (a stop in the air), stare or face
var _in_arr_t: float = 0.0               # seconds into an air arrival's settle (the arrive phase)
var _in_slot: int = -1
var _in_t: int = 0                       # rig ticks since intro_start
var _in_crater_r: float = 0.0
var _in_fall_h: float = 6000.0           # the fall's height, from the event
var _in_stare_t: int = -1                # ticks since the staredown began, -1 before it
var _in_stare_dur: int = 0
var _in_clock_t: float = -1.0            # seconds since the clock started (the push eases out), -1 when not
var _punch_amp: float = CamParams.LIVE_PUNCH
var _punch_len: float = CamParams.LIVE_PUNCH_LEN
var panel_mode: String = "full"          # the player's setting: "full", "still" (a frozen strip) or "off"; reduced motion means still
var panel_flash_off: Array = []   # [] since 2026-10-19 (the strips play as in d3f1ca0e); ["signature"] was: the strips that do not open while Reduce flashing is on (CamParams.PANEL_KINDS names): a signature strip opens on the fire beat, so its opening and its closing are two whole-strip steps that bracket the beam's own in one second (docs/camera/panel-flash.md); [] is the player's setting alone
var panels: int = 0                      # panel cut-ins started (counted for the tests and QA)
var reduced_layout_calm: bool = CamPlaces.piece("reducedLayoutCalm")   # reduced-layout-calm: under Reduce flashing the layout changes at most once a second (off on main: a trial switch)
var layout_calm_normal: bool = CamPlaces.piece("layoutCalmNormal")   # ... and in a Pile-On with Reduce flashing off too (off on main: a trial switch; docs/camera/pending/layout-calm-normal)
var layout_calm_holds: int = 0             # ... what it held: strips kept open or not opened, swings waited, reopenings waited (counted for the tests)
var _lc_last_t: float = -1.0e9             # ... the last layout change: the split's opening or closing, a strip's close
var _lc_swap_ease: bool = false            # ... a held flip swapped in the one view this tick: the anchors ease, no cut
var panels_dropped: int = 0              # panel requests refused: the ration, a stronger panel running, no free band
var panel_log: Array = []                # [match time, kind, slot] of each panel started
var _pn: Dictionary = {}                 # the running panel: kind, slot, prio, dur, t, band
var partner_inset: bool = CamPlaces.piece("partnerInset")   # the partner inset (rulings-2026-12-20 §8; data/camera/swing.json pieces, off on main)
var inset_mode: String = "all"           # the player's setting: "all", "big" (no show-offs), "stakes" or "off" (UI's)
var net_moments: Array = []              # online and on LAN: this frame's confirmed records (host.net_moments(), handed in by the host; §8's confirmed tick)
var inset_cues: Array = []              # this tick's [kind, partner_slot] for the host's AudioCues.partner_inset(S, kind, partner_slot) (and UI's caption)
var inset_cuts: int = 0                 # partner insets taken off at once as the last resort (a fighter of your fight about to be under one)
var inset_log: Array = []                # [match time, moment, kind of the table's row, score] of each inset opened (the tests and QA)
var _pi_last: Dictionary = {}            # the last inset's time by moment, and "any" for the last non-stakes one
var _pi_pend: Dictionary = {}            # an inset that passed this tick, to open next tick if the frame drawn since agrees
var _pi_wait: Dictionary = {}            # a stakes moment waiting for your own big moment to end: {row, score, point, body, until}
var _pi_cond: String = ""                # the running stakes inset's row, held while it lasts
var _pi_stage: Array = [0, 0]            # each seat's last stage (its last stand: DirHorde.stage 3)
var _pi_clash: bool = false              # the partner was in a beam struggle last tick
var _pn_earned_t: float = -1.0e9
var _derived_beams_t: float = -1.0e9      # when a swat or split cue last came: the new beams of that tick are not signatures
var _sig_attack_t: Array = [-1.0e9, -1.0e9]   # when each fighter last asked for a signature
var _sig_done: Array = [true, true]            # ... and whether its panel has been made    # when each fighter's last signature fire beat asked for a panel
var strip_waits: bool = CamPlaces.piece("stripWaits")   # strip-waits (CamParams.STW_*; data/camera/swing.json pieces, off): a struggle's strip after the flight, not over it
var _stw: Dictionary = {}                 # ... from a struggle's end until the flight is over: ticks, who flies (-1: nobody yet), the strip asked for ([] none)
var stw_tell: bool = false                # ... (checks: what became of every request, [tick, kind, slot, what])
var stw_said: Array = []
var panel_floor: float = 0.0              # UI's lowest HUD edge at the top, px (UiHud.panel_floor_y()); the top band starts below it
var _beams_seen: Dictionary = {}         # instance ids of the beams already counted (a new one is a signature's fire beat)
var _parry_t: Array = [-1.0e9, -1.0e9]   # when each fighter last parried, for the riposte
var _stiff_w: float = 0.0               # 0..1: how far the slam's stiff filters have come in
var wreck_dir: int = 0                   # the winner's shot: +1 wreckage on the right of him, -1 on the left, 0 none to speak of
var wreck_score: float = 0.0             # the wreckage in view, summed (craters, ruined buildings, slide trenches)
var launch_governor: bool = false        # the scroll governor on a launched body (the flash count's, 2026-10-12): off since 2026-10-19, so the body is chased at his size and the background carries the speed (docs/camera/director.md step 4)
var pacing: bool = true                    # relax, build, peak, fade (CamParams.PACE_*): the push weights by state, fade's re-establish
var pace: String = "relax"                 # the state now, for the debug feed and Rendering's roll (a climax rolls in peak)
var _pc_hits: Array = []                   # times of the blows landed lately
var _pc_big_t: float = -99.0               # the last decisive event
var _pc_t: float = 0.0                     # time in this state
var _pc_zoom: float = 1.0                  # the one view's size by pace (CamParams.PACE_ZOOM), eased
var turn_cut: bool = true                  # the ring's turn: a hard cut to a wide on its tick and back (CamParams.TURN_*)
var turn_cuts: int = 0
var carries: int = 0   # carry-frame: horde_carry cues the rig has read (tools)
var _turn_t: float = -1.0                  # time into the turn's wide, or -1
var _wp_t: Array = [-1, -1]               # a catch-up whip's tick per pane (-1 none), and where its focus started
var _wp_x0: Array = [0.0, 0.0]
var _wp_y0: Array = [0.0, 0.0]
var whips: int = 0
var _plead: Array = [0.0, 0.0]            # each pane's lead, px along x (CamParams.PANE_LEAD_*)
var mass: bool = true                     # the camera's mass (CamParams.MASS_*)
var _mp: Array = [null, null]             # each pane's last drawn camera point (x, y) and velocity, units a tick
var _mv: Array = [Vector2.ZERO, Vector2.ZERO]
var _turn_p0: float = 0.0                 # the turn's angle at the cut, eased back to level ...
var _turn_pa: float = 0.0                 # ... and the angle it last set (another shot's angle is left alone)
var arrival_hold: bool = true             # the launch curve's arrival: widen to the landing, hold, let go (docs/camera/director.md step 4b)
var arrivals: int = 0
var _arr_t: Array = [-1.0, -1.0]           # seconds since this fighter's arrival was told, or -1
var _arr_end: Array = [-1.0, -1.0]         # the time the paced leg ended (the contact), or -1
var anticipation: bool = true            # read the choreographer's next contact and lean into it (docs/camera/director.md, phase A)
var intent_now: String = ""                # the director's read this tick, for the debug feed and the probes
var ant_starts: int = 0
var intent_feed: bool = true             # read Encounter's cam_intent cues (docs/director/camera-intent.md) once they come; until then S.dirS.ex's beats
var nocut_hold: bool = true              # no discretionary layout change inside the plan's do-not-cut spans (a string, a beam's fire to its impact, the clinch)
var intent_src: String = ""                # "feed" or "ex": where this tick's read came from, for the debug feed
var story_w: int = 0                       # the running plan's story weight (0 to 5) and tags, for the debug feed and the climax shots
var story_tags: Array = []
var story_a: int = -1                      # the running plan's attacker and defender slots (-1 none): who the climax favours, for Rendering's roll
var story_d: int = -1
var angles: bool = true                    # angles by context on a decisive peak (CamParams.ANGLE_*)
var angle_shots: int = 0
var angle_now: String = ""                 # "low" or "high" while an angle holds, for the debug feed
var _ang_want: String = ""                 # this tick's decisive kind, if any
var rally_framing: bool = true             # the sell and the rally (CamParams.SELL_*, RALLY_*; GD rulings 23d)
var lean_step: bool = true                 # step skips work whose result is not used (the same frames either way; false is the old path, for a timing)
var sells: int = 0
var rally_links: int = 0
var rally_turns: int = 0
var _rally_on: bool = false                # a rally is live: the launch shot on its body persists from link to link
var _rally_body: int = -1                  # the fighter in flight (the rally's sent body)
var _rally_last_t: float = -1.0e9
var _snap_miss_t: float = -1.0e9          # when a snap last missed a fleeing rival (cue snap_miss "escape"): the split after it skips the dwell (SNAP_MISS_SPLIT_WINDOW)
var _rally_kind: String = ""               # the last link's base kind (chase, overtake, spike, bank, energy, world, grab)
var _rally_r_hold: float = -1.0            # a grab in flight holds the shot's size (Legal e12: nothing zoomed over a fighter held in the air)
var _la_v: Vector2 = Vector2.ZERO          # the launch anchor's spring speed in a rally, shares of the screen a second
var swing_view: bool = false               # the turntable's switch (docs/camera/swing-view.md): places are read through the sim's frame. Off, nothing below reads anything new
var _pl: PackedFloat64Array = PackedFloat64Array()   # the sim's frame this tick (CamPlaces), empty with the switch off or no frame
var swing_deg: float = 0.0                 # the world's turn this tick, degrees a second, signed (swing-view.md): measured from the frame itself
var swing_gesture: float = 0.0             # 0..1, how far the swing's shot is in: the low angle and the lean
var swing_poc_still: bool = CamParams.SWING_POC_STILL   # swing-poc-still: no swing shot in a Pile-On's calm picture (a check puts the shot back)
var swing_still: bool = CamPlaces.piece("swingStill")   # swing-still (data/camera/swing.json pieces, off on main; docs/camera/pending/swing-still): with Reduce flashing on, no swing shot outside a Pile-On either: its angle came back out in the next blows and the launch after them took the land over the same place again
var swing_shown: float = 0.0               # radians between the shown frame and the sim's: an eased correction, or the motion setting's cut or still
var _sw_prev: PackedFloat64Array = PackedFloat64Array()
var _sw_ticks: int = 0                     # how long this swing has run
var _sw_rest: float = 99.0                 # how long the world has been still
var _sw_sign: float = 0.0
var swing_angle: float = 0.0               # the swing's low angle now, degrees: its own, so another shot's ending can't take it off at a stroke
var _sw_pitch: float = 0.0
var _sw_tall: bool = false
var _sw_held: bool = false                 # the motion setting is holding the shown heading
var _sw_due: bool = false                  # the shown heading has parted too far from a standing fighter's ground: the next hit-stop cuts
var _sw_cut_t: float = -1.0e9              # when the motion setting last cut
var playback: float = 1.0                  # how fast this is being watched: above 1 every swing is a cut, whatever the setting (Accessibility)
var world_turning: String = "auto"         # UI's option: auto follows Reduced motion, full turns, cut cuts
var _sw_cause: String = ""
var peak_launch: bool = false              # the upward launch's shot, earned by tier (camera.md "The meteor launch"; game-design.md section 12). Off: none of it runs
var peak_width: float = 0.0                # the shot's width at 16:9 this tick, for the debug feed; 0 when none
var peak_shots: int = 0
var _pk_retry: bool = false
var _pk_phase: String = ""                 # "", "rise", "hang", "fall", "hold", "back"
var _pk_slot: int = -1                     # the body sent up
var _pk_top: float = 0.0                   # the most this shot may show, 16:9 width
var _pk_w: float = 0.0                     # its width now
var _pk_rate: float = 0.0                  # how fast the width may move now, e-folds a second
var _pk_place: float = 0.85                # where the launcher sits, a share of the height from the top
var _pk_mix: float = 0.0                   # 1 the shot has the screen, 0 the fight's framing
var _pk_t: float = 0.0
var _pk_back: float = 1.3                  # how long this shot's return takes
var _pk_x: float = 0.0
var _pk_ended: String = ""
var _pk_prev_state: Array = ["", ""]
var landscape: bool = true                 # the landscape shot on a new biome or a landmark coming into the frame (CamParams.SCAPE_*)
var scape_shots: int = 0
var scape_now: String = ""                  # "biome" or "landmark" while one runs, for the debug feed
var _scape_biome: String = ""               # the ground the fight is on (the match's first is the intro's to show)
var _scape_new: String = ""                 # a biome the pair's middle has entered, and for how long
var _scape_new_t: float = 0.0
var _scape_due: float = -1.0                # a crossing or a landmark waits to be shown until this time (-1 none) ...
var _scape_kind: String = ""
var _scape_x: float = 0.0                   # ... toward where the new ground or the landmark is
var keep_human: bool = true                 # the one view aims for its one human when the drawn zoom lags its own (CamParams.KEEP_HUMAN_IN)
var keep_human_ticks: int = 0               # (counted for the tests)
var keep_human_v: bool = true               # ... and up and down (CamParams.KEEP_HUMAN_IN_Y; docs/camera/pending/gw1c-keep-human-vertical). Off: across only, as before
var keep_human_v_ticks: int = 0             # (ticks the push moved the camera up or down, for the tests)
var _scape_side: float = 1.0                # the side the landscape shot leans to, set as it starts and kept to its end (a lean that followed the sign flipped when the pair's middle passed the landmark)
var _scape_t: float = -1.0                  # the running shot's time (-1 none), its weight, its angle and the angle it last set
var _scape_w: float = 0.0
var _scape_pitch: float = 0.0
var _scape_pa: float = 0.0
var _scape_own: bool = false                # the shot sets the angle (another shot that takes it makes this false)
var _scape_wide: float = 1.0
var _scape_last_t: float = -1.0e9
var _scape_seen: Dictionary = {}            # landmarks already shown, by building index
var _lm_list: Array = []                    # the buildings that are landmarks, in S.buildings order (lean_step), and what the list was made from
var _lm_src: Array = []
var _lm_n: int = -1
var _lm_ends: Array = [null, null]
var _scape_busy_t: float = -1.0e9        # the last building to fall: destruction is not a calm moment for a landscape
var _scape_swing_t: float = -1.0e9       # swing-poc-still: the last tick a swing ran
var _scape_mid: float = 0.0                 # the pair's middle last tick (a jump of more than half the view is a relocation: no shot)
var _ang_t: float = -1.0
var _ang_pitch: float = 0.0
var _ang_last_t: float = -99.0             # the ledger: the last angle shot's time and family
var _ang_last_family: String = ""
var _ang_w: float = 0.0                    # the angle shot's tilt, 0 level to 1 the angle (eased)
var _ang_pa: float = 0.0                   # the angle it last set
var nocut_holds: int = 0                   # ticks a layout change waited for a do-not-cut span to end
var _ci_seen: bool = false                 # a cam_intent cue has come this match: the feed replaces the reading of the beats
var _ci_beats: Array = []                  # told contacts still ahead: [n, kind, d]
var _ci_nocut: Array = []                  # [from, to] in ticks
var _ci_story_end: int = -1
var _ci_land: Array = [null, null]         # per sent slot: {x, n}, the send's predicted touchdown (for the lead whip)
var _ant_w: float = 0.0
var _ant_x: float = 0.0
var _ant_y: float = 0.0
var _ant_pw: float = 1.0                   # the push share of the contact read (CamParams.ANT_PUSH_W)
var merged_lead: bool = true             # the one view leads a pair moving together (docs/camera/feel.md step 4); false: the midpoint as before
var _mlead: float = 0.0                    # the lead now, world units, signed (eased once a tick)
var blow_push: bool = true               # a small push-in on each landed blow by its weight (docs/camera/feel.md); false: none
var blows: int = 0                         # blow pushes started (for the sweep)
var _bp_amp: float = 0.0
var _bp_t: float = -1.0
var _bm_drawn: float = 1.0                # the blow push the last frame drew (the limiter leaves room for its change)
var _bp_hold: float = 0.0
var _live_punch_at: float = -1.0         # the live version: when the 6-tick punch-in starts (rig time)
var _punch_t: float = -1.0
var _ov_kind: String = ""               # a camera-only cut-in (building smash, crippling moment); "" when none
var _ov_t: float = 0.0
var _ov_dur: float = 0.0
var _ov_slot: int = -1
var _ov_pt: Vector3 = Vector3.ZERO
var _ov_r0: float = 0.11
var _ov_r1: float = 0.11
var _ov_times: Array = []               # start times of recent cut-ins, for the cooldown and the per-minute cap
var _clash_prev: bool = false
var _wide_t: float = -1.0                # a world-change or time-cap pause: the shared view pulls out and returns
var _wide_dur: float = 0.0
var cut_ins: int = 0                    # camera-only cut-ins started (counted for the tests)
var flat_mode: String = ""                 # a flat send past FLAT_SPEED: "wide" (ride, release, pull wide), "hold" (the frame stays, he leaves it, then the same pull), "" neither
var _pk_flat: bool = false
var _pk_wait: float = 0.0
var _pk_vx: float = 0.0
var _pk_vy: float = 0.0
var _pk_y: float = 0.0
var flight_reveal: bool = false            # a long flight opens out in its middle: low, wide, low (camera.md section 3). Off: none of it runs
var reveal_shots: int = 0
var reveal_w: float = 0.0                  # 0..1, how far it's in
var _rv_fly: Array = [0.0, 0.0]            # how long each has been flying fast
var _rv_go: Array = [0.0, 0.0]             # ... and fast at any height (reveal-high: what keeps a reveal under way going)
var _rv_slot: int = -1
var _rv_t: float = -1.0
var _rv_last: float = -1.0e9
var _rv_ang: float = 0.0
var follow_through: bool = false           # the frame carries on a little past a fast body's stop, and settles. Off: none of it runs
var overshoots: int = 0
var ft_offset: Vector2 = Vector2.ZERO      # the offset now, in widths (x along the line, y up)
var _ft_dir: Vector2 = Vector2.ZERO
var _ft_t: float = -1.0
var _ft_slot: int = -1
var _ft_v: Array = [Vector2.ZERO, Vector2.ZERO]
var lead_ahead: bool = true               # flying fast, more of the pane ahead of him, launched or not (docs/camera/split-unequal.md). Off: the pane's small lead, and none for a launch
var split_share: float = 0.0               # against a CPU, the player's pane takes this share of the split, 0.5 to 1 (Orb's first play: about 0.7; docs/camera/split-unequal.md). 0: off, none of it runs
var _sh_slot: int = -1                     # the player the share is for, -1 none
var throw_open: bool = CamPlaces.piece("throwOpen")     # throw-open (data/camera/swing.json pieces; docs/camera/pending/throw-open): the stick's throw along the ground is a launch from the thrower's tier 2, whatever its speed; from tier 3 it opens the split at its release, not when the pair is seen to part; against a computer the thrown side has the large share
var _ts_lean: float = 0.0                  # throw-open: how far his picture leans the way he is going before his first dash, px
var _ts_u: float = 0.0                     # ... and how far its height is in, which begins sooner
var _to_n: int = -1                        # ... ticks since that throw's release, -1 none
var _sh_side: float = 1.0                  # ... whose the large share is: 1 the player's, -1 the thrown computer's
var _ts_n: int = -1                        # ... ticks since the release of a throw whose slide is framed, -1 none
var _ts_slot: int = -1                     # ... whose slide
var _ts_w: float = 0.0                     # ... how far that framing is in, 0 to 1
var _ts_x: float = 0.0                     # ... how far from his usual place he settles, px
var _sh_w: float = 1.0                     # 1, or easing to 0 in a beam struggle: the beams meet at the middle
var readable: bool = false                 # wide while a body's really flying, readable within about a second of it stopping (Orb: fighters seem too small; docs/camera/launch-director.md). Off: none of it runs
var _rd_t: Array = [0.0, 0.0]              # how long each body has been slow
var _rd_rel: float = 0.0                   # the one view's readable floor, letting go: 1 while the rule holds for both, easing to 0 over READ_RELEASE once a body speeds up (chase-keep-up-cam)
var _rd_p: Array = [Vector2.ZERO, Vector2.ZERO]
var close_brawl: bool = false              # a locked brawl frames closer (Orb: close combat framing at base power). Off: none of it runs
var _cb_w: float = 0.0
var launch_director: bool = false        # the high-velocity moves (docs/camera/launch-director.md). Off: none of them runs
var _ozs: PackedFloat64Array = PackedFloat64Array([0.0, 0.0])   # ... and the zoom it drew
var _sim_f: Array = [null, null]
var _soft_on: Array = [false, false]
var _mavs: Array = [Vector2.ZERO, Vector2.ZERO]
var _ma: Array = [null, null]             # each pane's aim last tick (the soft catch)
var _mav: Array = [Vector2.ZERO, Vector2.ZERO]
var _ozv: PackedFloat64Array = PackedFloat64Array([0.0, 0.0])   # each pane's zoom step last tick, log units (the zoom's own ease)
var cut_why: String = ""                 # the last cut's reason, a key of CamParams.CUT_REASONS
var _cut_fade: float = 0.0              # seconds left of a safety cut's fade-in
var _cut_now: bool = false              # a safety cut happened this tick: the frame is a cut
var lag_whips: int = 0                  # ticks the hard bound had to pull a focus (counted for the tests)
var lag_cuts: int = 0                   # safety cuts (a fighter more than 1.5 screens off in one tick)
var _launch_evt: Array = [false, false]   # a `launch` event arrived for this fighter this tick
var fold_active: bool = false
var _fold: Vector3 = Vector3.ZERO

# --- cameras (section 4) ---
var _fx: PackedFloat64Array = PackedFloat64Array([0.0, 0.0])    # focus point per pane (the fighter's chest, filtered)
var _fy: PackedFloat64Array = PackedFloat64Array([0.0, 0.0])
var _zo: PackedFloat64Array = PackedFloat64Array([0.5, 0.5])    # own zoom per pane
var _mx: float = 0.0
var _my: float = 0.0
var _mz: float = 0.5
var _ppx: PackedFloat64Array = PackedFloat64Array([0.0, 0.0])   # last tick's fighter positions, for measured velocities
var _ppy: PackedFloat64Array = PackedFloat64Array([0.0, 0.0])
var _pmx: float = 0.0
var _pmy: float = 0.0
var _pdy_m: float = 0.0   # the shared view's height target's step last tick (its own change is a body moved at once)
var _solo_decisions: Array = []

var _cur: SplitFrame = SplitFrame.new()
var _prev: SplitFrame = SplitFrame.new()
var _shown: SplitFrame = _cur   # what is drawn: _cur itself, but for pile-wider's share. The camera decides by _cur.
var _started: bool = false


## The bodies the rig frames, by slot (docs/camera/pending/horde-camera). Outside a horde match it is S.fighters itself. In a horde match an
## away body (`f.out`: a seat nobody plays, or a place between its bodies, parked far above the fight) counts for nothing: its slot is stood
## in for by the home seat (the first seat that is in the match), so it adds nothing to any frame, and while a player is alone the rig's pair
## is that seat twice (one view, no split); its weight in every framing set is held at 0 (`_F_out`), so a body that arrives eases in. The
## many-body framing is on: the pack is framed with the seats as one versus many frames its guards (docs/camera/one-v-many.md).
func _roster(S: SimState) -> Array:
	_horde = S.hordeOn
	_slots_fit(S.fighters.size())
	_F_out.fill(false)
	if not _horde:
		return S.fighters
	var n: int = S.fighters.size()
	var home = null
	for k in range(mini(SimHorde.seats, n)):
		if not S.fighters[k].out:
			home = S.fighters[k]
			break
	var net_mine: bool = net_seat >= 0 and net_seat < mini(SimHorde.seats, n) and not S.fighters[net_seat].out
	if net_mine:
		home = S.fighters[net_seat]   # (a network match: the other seat is played on the other PC, so this PC frames its own seat alone)
	if home == null:
		return S.fighters   # (no seat in the match: nothing to frame round)
	var r: Array = S.fighters.duplicate()
	for k in range(n):
		if S.fighters[k].out or (net_mine and k < SimHorde.seats and k != net_seat):
			r[k] = home
			if k < _F_out.size():
				_F_out[k] = true
	return r


## carry-frame: the rig's per-slot state is as long as the match's slots: nine in a Pile-On with Simulation's flight slots on
## (docs/sim/fall-flight-api.md), five otherwise. A slot added starts away, at no weight.
func _slots_fit(n: int) -> void:
	while _F_out.size() < n:
		_F_out.append(false)
		_many_w.append(0.0)
		_many_pw[0].append(0.0)
		_many_pw[1].append(0.0)
		_poc_wind.append(false)
		_tgf_hw.append(0.0)


## The rig's slot numbers that name a body (a pack slot can be any of them in a horde match). A carry swaps them as the sim swaps its own.
const _CF_INTS: Array = ["_slam_slot", "e_slot", "solo_slot", "chase_slot", "_launch_victim", "_lg_slot", "_lg_tgt", "_wd_slot", "_wd_tgt", "_in_slot", "story_a", "story_d", "_rally_body", "_pk_slot", "_ov_slot", "_rv_slot", "_ft_slot", "_sh_slot", "_many_partner", "_ho_eslot", "_ho_solo"]
const _CF_PAIRS: Array = ["_cl_pc_slot", "_poc_focus", "_poc_cand", "_tgf_pc"]


## carry-frame: cue horde_carry (SimHorde.carry): the body in place `text` flies on in flight slot `actor`, the same body mid-flight, and the place
## holds the flight slot's away body. The sim has swapped the two slots before the rig's tick, so the rig swaps its own state for them the same
## way, first thing: each body's weights and wind-up flag go with it, and every slot number the rig holds for one names the other (a focus, a
## partner, a held target, a shot's body). The picture is then the one it would be with the body flying on in its place: the flier is framed
## as a launched pack body is, and a carried focus is let go as a knock-out is (_poc_focus_tick: a body in flight is not in the fight), with
## the knock-out's still half second. The place that refills is a new body and eases in from no weight. Nothing happens without the cue.
func _carry_read(S: SimState, events: Array) -> void:
	for j in _cf.keys():
		var k: int = int(_cf[j])
		if int(j) >= _F_out.size() or bool(_F_out[int(j)]) or k >= _F_out.size() or not bool(_F_out[k]):
			_cf.erase(j)   # (the flier landed and its slot is free, or the place took a new body)
	if not _horde:
		return
	for ev in events:
		if String(_ef(ev, "type", "")) != "cue" or String(_ef(ev, "kind", "")) != "horde_carry":
			continue
		var j: int = int(_ef(ev, "actor", -1))
		var k: int = int(String(_ef(ev, "text", "-1")))
		if k < SimHorde.seats or j < SimHorde.seats or j == k or j >= _F_out.size() or k >= _F_out.size():
			continue
		for arr in [_many_w, _many_pw[0], _many_pw[1], _poc_wind, _tgf_hw]:
			var t = arr[k]
			arr[k] = arr[j]
			arr[j] = t
		for name in _CF_INTS:
			set(name, _cf_other(int(get(name)), k, j))
		for name in _CF_PAIRS:
			var a: Array = get(name)
			for i in range(a.size()):
				a[i] = _cf_other(int(a[i]), k, j)
		for p in _tgf:
			for i in range(p.size()):
				p[i] = _cf_other(int(p[i]), k, j)
		if _pn.has("slot"):
			_pn["slot"] = _cf_other(int(_pn["slot"]), k, j)
		_cf[j] = k
		carries += 1


static func _cf_other(v: int, a: int, b: int) -> int:
	return b if v == a else (a if v == b else v)


## carry-frame: the flight slot whose body left place k while k waits away, or -1.
func _cf_flier(k: int) -> int:
	for j in _cf.keys():
		if int(_cf[j]) == k and int(j) < _F_out.size() and not bool(_F_out[int(j)]):
			return int(j)
	return -1


## A rush's target as the rig reads it. In a horde match only a rush at the pair counts (the door, the pin and the arrival are the pair's
## shots); a rush at a pack body is followed as any move is, and one at a body gone away (a place that falls mid-rush is parked far above
## the fight) would take them up there with it.
func _rt(r):
	if r == null or r.tgt == null:
		return null
	if _horde and (r.tgt.out or (r.tgt != _F[0] and r.tgt != _F[1])):
		return null
	return r.tgt


## A horde match: whether pack body k is in the fight (in it, winding up, open or reeling) within HORDE_REACH_BH of the seat it fights.
## Such a body is framed as the one's partner is: weight 1, the zoom going out for it down to the pixel floor.
func _in_reach(S: SimState, k: int) -> bool:
	if k < SimHorde.seats or k >= _F.size() or bool(_F_out[k]):
		return false
	var f = _F[k]
	if f.hd == null or f.hd.phase < 2 or f.hd.phase > 5:
		return false
	var m: int = int(S.horde.mark[k])
	if m < 0 or m >= SimHorde.seats or bool(_F_out[m]):
		return false
	return DirBands.dist(_F[m], f) <= CamParams.HORDE_REACH_BH * CamParams.BODY_H


## w11-target-frame (the target spec's S9: a press never lunges at someone you can't see). In a horde match with target_frame on, each seat's
## picture holds two bodies: its kept target (its mark while DirHorde.hasTarget) and the body a face press would go at now
## (DirHorde.wouldPick: the stick's point, the kept target, or the near or in-front pick with no target). Both are the sim's, read only, once a tick.
var _tgf_tick: int = -1
var _tgf_sid: int = 0   # the match state the cache was made for (a new match starts again at tick 0)
var _tgf: Array = [[-1, -1], [-1, -1]]   # per seat: [its target, its would-be pick], -1 for none
var _tgf_pc: Array = [-1, -1]   # per seat: the would-be pick the sim says now, waiting out TARGET_PICK_DWELL before the picture holds it ...
var _tgf_pn: Array = [0, 0]     # ... and for how many ticks it has been that
var _tgf_vpull: float = 0.0   # w12-target-frame-keep: how far the frame's own held bodies move the one view's framing height this tick, in world units (set by _many_set)
var _tgf_pf: float = 0.0      # w12-target-frame-keep: how much the players-first keep acts this tick, 0 to 1: _tgf_vpf at once, let go over TARGET_KEEP_RELEASE
var _tgf_hsh: float = 0.0     # w12-target-frame-keep: how far _target_keep moved the one view's focus, in world units (the last tick's: it runs after the height keep)
var _tgf_sh: float = 0.0      # w12-target-frame-keep: the same move, signed (this tick's) ...
var _tgf_sh_p: float = 0.0    # ... the last tick's ...
var _tgf_dsh_p: float = 0.0   # ... and the last tick's change of it: a jump in the move is eased to, never led (the merged ease)
var _tgf_hw: Array = [0.0, 0.0, 0.0, 0.0, 0.0]   # each body's held weight: toward 1 at TARGET_RATE while a seat holds it, toward 0 at MANY_RATE once none does (the keep pulls by it, in and out)


func _tgf_refresh(S: SimState) -> void:
	if S.tick == _tgf_tick and S.get_instance_id() == _tgf_sid:
		return
	var same: bool = S.get_instance_id() == _tgf_sid
	_tgf_tick = S.tick
	_tgf_sid = S.get_instance_id()
	if not same:
		_tgf_hw.fill(0.0)
		_tgf = [[-1, -1], [-1, -1]]
		_tgf_pc = [-1, -1]
		_tgf_pn = [0, 0]
	elif float(S.dirS.stop) > 0.0:
		return   # a hit's freeze: the picture never moves to a new body while it lasts (the feel page); the held set and its weights wait
	for s in range(2):
		var p: int = _tgf_body(S, s, false)
		var held_p: int = int(_tgf[s][1])
		if p < 0 and _tgf_blow(S, s):
			held_p = -1   # a blow in hand: the target only, at once
			_tgf_pn[s] = 0
		elif p == held_p:
			_tgf_pn[s] = 0
		elif p == int(_tgf_pc[s]):
			_tgf_pn[s] = int(_tgf_pn[s]) + 1
			if int(_tgf_pn[s]) >= CamParams.TARGET_PICK_DWELL:
				held_p = p
				_tgf_pn[s] = 0
		else:
			_tgf_pc[s] = p
			_tgf_pn[s] = 1
		_tgf[s] = [_tgf_body(S, s, true), held_p]
	for k in range(_tgf_hw.size()):
		var held: bool = k == int(_tgf[0][0]) or k == int(_tgf[0][1]) or k == int(_tgf[1][0]) or k == int(_tgf[1][1])
		_tgf_hw[k] = move_toward(float(_tgf_hw[k]), 1.0 if held else 0.0, CamParams.TARGET_RATE if held else CamParams.MANY_RATE)


## Whether seat s has a blow in hand (hd.at set: a face press now is a kept press, which never re-picks).
func _tgf_blow(S: SimState, s: int) -> bool:
	if s < 0 or s >= SimHorde.seats or s >= S.fighters.size():
		return false
	var A = S.fighters[s]
	return A.hd != null and A.hd.at != 0


## Seat s's target (`kept`) or would-be pick, if it is a body in the fight; -1 otherwise (none, the switch off, the seat away, the body away or down).
func _tgf_body(S: SimState, s: int, kept: bool) -> int:
	if not (target_frame and _horde) or s < 0 or s >= SimHorde.seats or s >= _F.size() or bool(_F_out[s]):
		return -1
	var A = S.fighters[s]
	if A.out:
		return -1
	var k: int = -1
	if kept:
		if DirHorde.hasTarget(A):
			k = int(S.horde.mark[s])
	elif not _tgf_blow(S, s):
		k = DirHorde.wouldPick(S, A)   # (with a blow in hand, hd.at set, a face press is a kept press that never re-picks: the target only)
	if k < SimHorde.seats or k >= _F.size() or bool(_F_out[k]):
		return -1
	var f = _F[k]
	if f.out or f.hd == null or f.hd.phase == 6:
		return -1
	return k


## Whether seat s's picture holds body k (its target or its would-be pick).
func _tgf_has(S: SimState, s: int, k: int) -> bool:
	if not target_frame or s < 0 or s >= 2:
		return false
	_tgf_refresh(S)
	return k >= 0 and (int(_tgf[s][0]) == k or int(_tgf[s][1]) == k)


## The weight seat s's picture holds body k at: 1 out to TARGET_FULL_BH from the seat (past the press's reach, so any body a tap can lunge at
## is in the picture), falling smoothly to 0 at TARGET_FAR_BH (the leash): past the full distance the frame leans toward it, never a cut.
## 0 when the seat doesn't hold k.
func _target_w(S: SimState, s: int, k: int) -> float:
	if not _tgf_has(S, s, k):
		return 0.0
	var d: float = DirBands.dist(_F[s], _F[k]) / CamParams.BODY_H
	return 1.0 - smoothstep(CamParams.TARGET_FULL_BH, CamParams.TARGET_FAR_BH, d)


## w11-target-frame: the one view's last say on its focus. The leans that come after the framing set (the landscape shot, the swing, the
## anticipation, the lead) keep the two principals inside 0.42 of the width; the bodies the seats hold are kept inside too, each pulling the
## kept span out past the seats by its own weight (its held weight, _tgf_hw, eased in and out, and never more than its framing weight), by
## the least move of the focus that has the span inside, or with the span wider than that, centred on it (the two meet where it just fits,
## so the move has no step). A new far pick at a tenth of its weight pulls a tenth of the way; a released one lets go as its weight falls.
## It moves the target the camera eases to, never the camera.
func _target_keep(S: SimState, mx: float, z: float) -> float:
	_tgf_refresh(S)
	var hf: float = 0.42 * vw / maxf(z, 0.001)
	var s_hi: float = maxf(SimWrap.sdx(mx, _F[0].x), SimWrap.sdx(mx, _F[1].x))
	var s_lo: float = minf(SimWrap.sdx(mx, _F[0].x), SimWrap.sdx(mx, _F[1].x))
	var d_hi: float = s_hi
	var d_lo: float = s_lo
	var any: bool = false
	for k in range(SimHorde.seats, mini(_F.size(), _tgf_hw.size())):
		if k >= _many_w.size() or bool(_F_out[k]):
			continue
		var w: float = minf(float(_tgf_hw[k]), float(_many_w[k]))
		if w <= 0.0:
			continue
		var dk: float = SimWrap.sdx(mx, _F[k].x)
		d_hi = maxf(d_hi, s_hi + maxf(0.0, dk - s_hi) * w)
		d_lo = minf(d_lo, s_lo + minf(0.0, dk - s_lo) * w)
		any = true
	if not any:
		_tgf_hsh = 0.0
		_tgf_sh = 0.0
		return mx
	var lo: float = d_hi - hf
	var hi: float = d_lo + hf
	var sh: float = clampf(0.0, lo, hi) if lo <= hi else 0.5 * (lo + hi)
	# w12-target-frame-keep: the seats come first. Where the seats and the pull can't all be inside 0.42 of the width, the frame leans
	# toward the target only as far as it can with every seat still inside (where they all fit, this changes nothing; at the point they
	# stop fitting both ways give the same shift, so nothing steps).
	# The seats are kept inside at the tighter of this zoom and the zoom shown, as the height keep draws them, by how far the frame leans
	# (its zoom-out lags behind a lean toward a body well off: kept at this zoom alone, the player was off the picture's edge for seven ticks).
	var pf_h: float = maxf(_tgf_pf, clampf(absf(sh) * z / maxf(CamParams.MASS_DEV * vw, 1e-6), 0.0, 1.0))
	var z_sh: float = maxf(z, _cur.cam_z[0] if (_cur != null and _cur.cam_z.size() > 0) else z)
	var hf_s: float = 0.42 * vw / maxf(exp(lerpf(log(maxf(z, 0.001)), log(z_sh), pf_h)), 0.001)
	var lo_s: float = s_hi - hf_s
	var hi_s: float = s_lo + hf_s
	if lo_s <= hi_s:
		sh = clampf(sh, lo_s, hi_s)
	_tgf_hsh = absf(sh)
	_tgf_sh = sh
	return SimWrap.wrap(mx + sh)


## w12-target-frame-keep: how much the players-first keep acts, 0 to 1, at zoom z: the frame's own move of the one view, the larger of its pull
## on the framing height (_tgf_vpull) and its lean of the focus (_tgf_hsh, the last tick's), drawn at z, over the picture momentum's room
## (MASS_DEV of the width). Either moves the aim, so the zoom-out lags and the momentum runs past it (the w11 look pair's fault came from a lean
## toward a held body behind, with no pull on the height). A held body the framing would hold anyway (in reach, the partner, already inside)
## moves nothing, so the keep leaves the picture as main has it; a target well off brings it in whole within a few ticks of the hold, and it
## follows the move as that eases in (no step); _tgf_pf lets it go over TARGET_KEEP_RELEASE.
func _tgf_vpf(z: float) -> float:
	return clampf(maxf(_tgf_vpull, _tgf_hsh) * z / maxf(CamParams.MASS_DEV * vw, 1e-6), 0.0, 1.0)


## w12-target-frame-keep: the momentum's room as a fraction of the height: what the picture's momentum (_mass_stage) may run past its aim.
func _tgf_vroom() -> float:
	return CamParams.MASS_DEV * vw / maxf(vh, 1.0)


## w12-target-frame-keep, the pitched view: the camera height that keeps each principal's chest inside VKEEP_TOP..VKEEP_BOT of the height
## (less the momentum's room, _tgf_vroom), drawn at the tighter of the target zoom and the zoom shown. The
## least move from cy, taken by the frame's own pull (_tgf_vpf); where the principals can't both be inside, cy as it was. No pull: cy.
func _tgf_pitch_keep(S: SimState, cwx: float, cy: float, z: float, zmid: float, pair: Array) -> float:
	var pf: float = _tgf_pf
	if pf <= 0.0:
		return cy
	var z_sh: float = maxf(_mz, _cur.cam_z[0] if (_cur != null and _cur.cam_z.size() > 0) else _mz)
	var zp: float = exp(lerpf(log(maxf(z, 0.001)), log(maxf(z, z_sh)), pf))
	var v_in: float = _tgf_vroom() * pf
	var bot: float = (CamParams.VKEEP_BOT - v_in) * vh
	var top: float = (CamParams.VKEEP_TOP + v_in) * vh
	# the camera heights that put each chest on each edge (a few Newton steps each; screen y falls as the camera rises)
	var c_lo: float = -INF   # the camera may go no lower than this (a chest at the top edge)
	var c_hi: float = INF    # nor higher than this (a chest at the bottom edge)
	for f in pair:
		var cy_at_bot: float = _tgf_pitch_solve(cwx, cy, zp, zmid, f, bot)
		var cy_at_top: float = _tgf_pitch_solve(cwx, cy, zp, zmid, f, top)
		c_hi = minf(c_hi, cy_at_bot)
		c_lo = maxf(c_lo, cy_at_top)
	if c_lo > c_hi:
		return cy
	return lerpf(cy, clampf(cy, c_lo, c_hi), pf)   # (by the pull: none, the pitched view as main has it)


## The camera height at which fighter f's chest is drawn at screen height y_px (pitched; from cy, a few Newton steps).
func _tgf_pitch_solve(cwx: float, cy: float, zp: float, zmid: float, f, y_px: float) -> float:
	var c: float = cy
	var fy: float = float(f.y) + CamParams.CHEST
	var fz: float = float(f.z) - _fzm
	for it in range(4):
		var s0: float = _proj(cwx, c, zp, _pitch_now, vw, vh, float(f.x), fy, fz).y
		var s1: float = _proj(cwx, c + 25.0, zp, _pitch_now, vw, vh, float(f.x), fy, fz).y
		var slope: float = (s1 - s0) / 25.0
		if absf(slope) < 1e-9:
			break
		c += (y_px - s0) / slope
	return c


## The most any seat holds body k at (the one view frames every seat).
func _target_any(S: SimState, k: int) -> float:
	return maxf(_target_w(S, 0, k), _target_w(S, 1, k))


# ---------------------------------------------------------------------------------------------------- public

## Every field a match may leave behind, as a new camera has it; reset() sets the rest itself. Not here: the settings (main and the options set them), the counts for the checks,
## and the zoom's own ease (_ozs, _ozv), which is carried on into the next match's first quarter second. render/camera/tests/second_match_check.gd names any field that is left out.
func _as_new() -> void:
	if clean_zoom:
		_ozs = PackedFloat64Array([0.0, 0.0])   # (0: the first picture takes its own zoom, nothing to ease from)
		_ozv = PackedFloat64Array([0.0, 0.0])
		_cl_pc = [Vector2.ZERO, Vector2.ZERO]   # (the second half's is only written when somebody sits there)
	_mh_here = 0
	_sld_close = []
	_lrt_one = false
	_lrt_hurt = -99.0
	_swing_th0 = 0.0
	_swing_th1 = 0.0
	_swing_dur = CamParams.T_SWING
	_sep_rate = 0.0
	_view_lost = false
	_slam_sep0 = 1.0
	_slam_last_rem = 9.0
	_slam_done = false
	_ko_shown = null
	_ac_w = 0.0
	_ac_hold = 0
	_ac_won = -1
	solo_t = 0.0
	_solo_dur = 0.0
	_land_t = 0.0
	_launch_anchor_x = 0.5
	_hit_amp = [0.0, 0.0]
	_hit_hold = [0.0, 0.0]
	_bounce_t = [-1.0e9, -1.0e9]
	_journey_end_evt = [false, false]
	_launch_anchor_y = 0.62
	chase_slot = -1
	_chase_land_t = 0.0
	_launch_victim = -1
	_impact_evt = [false, false]
	_last_pitch = 0.0
	_pitch_now = 0.0
	_shot_pitch = 0.0
	_lf_low = false
	_lf_new = true
	_lf_m = PackedFloat64Array([0.0, 0.0])
	_lf_v = PackedFloat64Array([0.0, 0.0])
	_lf_e = PackedFloat64Array([0.0, 0.0])
	_lf_w.fill(1.0)
	_lf_wv.fill(0.0)
	_lf_wide.fill(1.0)
	_lf_up = PackedFloat64Array([0.0, 0.0])
	_ct_new = true
	_ct_up = PackedFloat64Array([0.0, 0.0])
	_ng_turn = false
	_ng_size = PackedFloat64Array([1.0, 1.0])
	_pitch_shot = 0.0
	_tf_ver = ""
	_tf_phase = ""
	_tf_g = 0
	_tf_b = 0
	_tf_s = 0
	_lg_tgt = -1
	_wd_tgt = -1
	_lg_strike = -1.0e9
	_lg_sep = 0.0
	_lg_mid = 0.0
	_lg_box = [0.0, 0.0, 0.0, 0.0]
	_sv_hold = false
	_zpre = [0.0, 0.0]
	_split_k = 1.0
	_gov_arm_speed = 0.0
	_cut_hold_until = {}
	_tf_calm = false
	_tf_w = 0.0
	_tf_p0 = 0.0
	_pw_w = 0.0
	_pw_cam = []
	_anchor_hold = [Vector2.ZERO, Vector2.ZERO]
	_pfy = [0.0, 0.0]
	_pfx = [0.0, 0.0]
	dip_times = []
	_bcx = 0.0
	_bcy = 0.0
	_bc_rel_t = 0.0
	_lg_rel_t = 0.0
	_lg_f = [0.0, 0.0, 0.0, 0.0]
	_rush_pin_t = [-1.0e9, -1.0e9]
	_in_arr_t = 0.0
	_in_slot = -1
	_in_t = 0
	_in_crater_r = 0.0
	_in_fall_h = 6000.0
	_in_stare_dur = 0
	_punch_amp = CamParams.LIVE_PUNCH
	_punch_len = CamParams.LIVE_PUNCH_LEN
	inset_cues = []
	_pi_last = {}
	_pi_pend = {}
	_pi_wait = {}
	_pi_cond = ""
	_pi_stage = [0, 0]
	_pi_clash = false
	_stiff_w = 0.0
	wreck_dir = 0
	wreck_score = 0.0
	_wp_x0 = [0.0, 0.0]
	_wp_y0 = [0.0, 0.0]
	_mp = [null, null]
	_turn_p0 = 0.0
	_turn_pa = 0.0
	intent_now = ""
	intent_src = ""
	_pk_retry = false
	_pk_slot = -1
	_pk_top = 0.0
	_pk_w = 0.0
	_pk_rate = 0.0
	_pk_place = 0.85
	_pk_t = 0.0
	_pk_back = 1.3
	_pk_x = 0.0
	_pk_ended = ""
	_scape_new_t = 0.0
	_scape_kind = ""
	_scape_x = 0.0
	_scape_side = 1.0
	_scape_pitch = 0.0
	_scape_wide = 1.0
	_lm_list = []
	_lm_src = []
	_lm_n = -1
	_lm_ends = [null, null]
	_scape_mid = 0.0
	_ang_pitch = 0.0
	_ang_w = 0.0
	_ang_pa = 0.0
	_ant_x = 0.0
	_ant_y = 0.0
	_ant_pw = 1.0
	_bp_amp = 0.0
	_bp_hold = 0.0
	_live_punch_at = -1.0
	_punch_t = -1.0
	_ov_kind = ""
	_ov_t = 0.0
	_ov_dur = 0.0
	_ov_slot = -1
	_ov_pt = Vector3.ZERO
	_ov_r0 = 0.11
	_ov_r1 = 0.11
	_ov_times = []
	_clash_prev = false
	_wide_t = -1.0
	_wide_dur = 0.0
	_pk_vx = 0.0
	_pk_vy = 0.0
	_pk_y = 0.0
	_ft_dir = Vector2.ZERO
	_ft_slot = -1
	_sh_slot = -1
	_sh_w = 1.0
	_rd_p = [Vector2.ZERO, Vector2.ZERO]
	_sim_f = [null, null]
	_soft_on = [false, false]
	_mavs = [Vector2.ZERO, Vector2.ZERO]
	_ma = [null, null]
	_mav = [Vector2.ZERO, Vector2.ZERO]
	cut_why = ""
	_cut_fade = 0.0
	_cut_now = false
	_launch_evt = [false, false]
	_fold = Vector3.ZERO
	_fx = PackedFloat64Array([0.0, 0.0])
	_fy = PackedFloat64Array([0.0, 0.0])
	_zo = PackedFloat64Array([0.5, 0.5])
	_mx = 0.0
	_my = 0.0
	_mz = 0.5
	_ppx = PackedFloat64Array([0.0, 0.0])
	_ppy = PackedFloat64Array([0.0, 0.0])
	_pmx = 0.0
	_pmy = 0.0
	_pdy_m = 0.0
	_tgf_tick = -1
	_tgf_sid = 0
	_tgf = [[-1, -1], [-1, -1]]
	_tgf_pc = [-1, -1]
	_tgf_pn = [0, 0]
	_tgf_vpull = 0.0
	_tgf_hw = [0.0, 0.0, 0.0, 0.0, 0.0]
	_oz_valid = false
	_cl_pc_slot = [-1, -1]
	_lens_d = [0.0, 0.0]
	_stg_x = [0.0, 0.0]
	_stg_y = [0.0, 0.0]
	_stg_z = [0.0, 0.0]
	_stg_age = [0, 0]
	_stg_post = [0, 0]
	_slam_p = 0.0
	_handed = -1
	_slam_heir = -1
	_pair_near = false
	_lh_dist = [0.0, 0.0]
	_lh_slow = [0, 0]
	_fb_prev = -1
	_F_out = [false, false, false, false, false]
	_horde = false
	_many_w = [1.0, 1.0, 0.0, 0.0, 0.0]
	_many_dbg = []
	_many_pw = [[0.0, 0.0, 0.0, 0.0, 0.0], [0.0, 0.0, 0.0, 0.0, 0.0]]
	_many_pzf = [1.0, 1.0]
	_many_pull = [0.0, 0.0]
	_many_partner = 1
	_many_marks = []
	_st_mid = 0.5
	_st_on = false
	_st_w = 0.0
	_st_a = 0
	_st_d = 1
	_st_t0 = 0.0
	_st_t1 = 0.0
	_fzt = [0.0, 0.0]
	_fzmt = 0.0
	_ov_focus_z = 0.0
	_scr = [0.0, 0.0]
	_gov_bind = [false, false]
	_zr_pane = [1.2, 1.2]
	_gov_bind_m = false
	_zr_now = 1.2
	_tw_from = Vector3.ZERO
	_tw_d = 0.0
	_tw_part = 0.0
	_tw_up = 0.0
	_tw_far = false
	_tw_quick = 1.0
	_tw_own_t = 0.0
	_tw_calm_t = 0.0
	_tw_dy = -1.0
	_tw_rise = 0.0
	_tw_h = 0.0
	_tw_by = [0.0, 0.0]
	_tw_last = [null, null]
	_tw_v = [Vector2.ZERO, Vector2.ZERO]
	_tw_open = Vector3.ZERO
	_tw_was = [Vector2.ZERO, Vector2.ZERO]
	_tw_sep = 0.0
	_tw_one = Vector2.ZERO
	_tw_gap = 0.0
	_tw_down = -100.0
	_cb_way = 0.0
	sld_near = [0, 0, 0]
	_sld_foe = Vector4.ZERO
	_sld_foe_v = Vector4.ZERO
	_sld_at = Vector2.ZERO
	_sld_at_t = -9
	_sld_was = {}
	_sld_ev = []
	_wb_now = Vector2.ZERO
	_wb_low = 0.0
	_wb_low_t = -100.0
	_wb_high = 0.0
	_wb_high_t = -100.0
	_poc_sweeping = false
	_csw_out = false
	_csw_vy = 0.0
	_csw_py = 1.0e18
	_top_was = 0.0
	_lunge_aim = false
	_poc_jug = []
	_poc_pos = Vector3.ZERO
	_poc_vel = Vector3.ZERO
	_poc_gv = Vector3.ZERO
	_poc_goal = Vector3.ZERO
	_poc_zin = 0
	_poc_wind = [false, false, false, false, false]
	_two_go = [false, false]
	_two_lead_on = [false, false]
	_two_still = 0.0
	_cp_ok = [false, false]
	_cp_was = false
	_cp_hold = [false, false]
	_cp_s0 = [0.0, 0.0]
	_cp_open = CamParams.T_OPEN
	_cp_cam = [Vector3.ZERO, Vector3.ZERO]
	_cp_vel = [Vector2.ZERO, Vector2.ZERO]
	_cp_gv = [Vector2.ZERO, Vector2.ZERO]
	_cp_goal = [Vector2.ZERO, Vector2.ZERO]
	_cp_zg = [0.0, 0.0]
	_cp_lz = [0.0, 0.0]
	_cp_vz = [0.0, 0.0]
	_cp_sp = [0.0, 0.0]
	_cp_zin = [0, 0]
	_cp_at_p = [null, null]
	_mf_age = 0
	_mf_on = false
	_mf_off = [Vector2.ZERO, Vector2.ZERO]
	_mf_v = [Vector2.ZERO, Vector2.ZERO]
	_poc_pitched = false
	_poc_my = 0.0
	_poc_at = {}
	_globe = 0.0
	_pc_step = [0.0, 0.0]
	_pc_off = [Vector3.ZERO, Vector3.ZERO]
	_pc_m = [0.0, 0.0]
	pan_cap_gave_now = false
	_anch_prev = [Vector2.ZERO, Vector2.ZERO]
	_anch_off = [Vector2.ZERO, Vector2.ZERO]
	_anch_ok = [false, false]
	_ho_eslot = -1
	_ho_solo = -1
	_anchors = [Vector2.ZERO, Vector2.ZERO]
	_anchors_rep = [Vector2.ZERO, Vector2.ZERO]
	_owns = [Vector3.ZERO, Vector3.ZERO]
	_mse = [false, false]
	_msv = [Vector2.ZERO, Vector2.ZERO]


func reset(S: SimState, p_vw: float, p_vh: float) -> void:
	_mh_goal = 0.0
	_as_new()   # (a shot cut off in the middle by the pause card's New match kept its tilt until another shot came)
	_above = {}
	_fr = 0.0
	_lr = 0.0
	_lr_v = 0.0
	_sld.clear()
	_sld_by = Vector2.ZERO
	_sld_w = 0.0
	sld_told.clear()
	_lr_goal = 0.0
	_lrt.clear()
	_ljt = {}
	_lrt_on = Vector2.ZERO
	_fr_t = -100.0
	_tw_t = -1.0
	_tw_slot = -1
	_fr_at = -1
	_fr_k = -1
	_fr_open = CamParams.FR_IN
	_fr_shut = fr_out
	_cb_side = 0.0
	_cb_way_t = -100.0
	_cb_go = 0.0
	_cb_s = 0.0
	ht = 0.0   # (the height tilt starts level)
	_stw = {}
	_ht_goal = 0.0
	_ht_v = 0.0
	_to_n = -1   # (throw-open: no throw under way, and the large share is the player's)
	_sh_side = 1.0
	_ts_n = -1
	_ts_slot = -1
	_ts_w = 0.0
	_ts_u = 0.0
	_ts_x = 0.0
	_ts_lean = 0.0
	_poc_ok = false   # (pile-on-calm: a new match starts the follower from the picture)
	_poc_push_t = -100.0
	_poc_focus = [-1, -1]
	_poc_cand = [-1, -1]
	_poc_cand_n = [0, 0]
	_poc_wind.fill(false)
	wind_moves = 0
	_cf.clear()   # (carry-frame: no body carried yet)
	_poc_roof.clear()   # (the roof look: none)
	_poc_crater.clear()
	_poc_slam_at.clear()
	_poc_jug_seen = -100.0
	_poc_roof_t = -100.0
	poc_snap_t = -100.0
	_tgf_pf = 0.0   # (w12-target-frame-keep: a new match starts with the keep at rest)
	_tgf_hsh = 0.0
	_tgf_sh = 0.0
	_tgf_sh_p = 0.0
	_tgf_dsh_p = 0.0
	_F = _roster(S)
	_F_pair = [_F[0], _F[1]] if _horde else []
	_line_k = _line_target()   # a new match takes the split line at once
	_pl = CamPlaces.frame_of(S) if swing_view else PackedFloat64Array()   # the new match's sim frame, as cut() takes it: the first frame was placed through the last match's (the tile ground popped for a frame on Play again; Rendering, 2026-11-26)
	vw = maxf(p_vw, 2.0)   # a view of no size (a page still loading, a hidden pane) must not leave a zero in the zoom maths
	vh = maxf(p_vh, 2.0)
	vh_s = minf(vh, vw * CamParams.SIZE_ASPECT)
	var A = _F[0]
	var B = _F[1]
	u = SimWrap.sdx(A.x, B.x)
	_prev_d = u
	_prev_ad = absf(u)
	sigma_u = 1 if u >= 0.0 else -1
	sigma_shown = sigma_u
	phi = _phi_target(A, B)
	theta = _theta_of(sigma_shown, phi)
	swing_t = -1.0
	_pk_phase = ""
	_pk_mix = 0.0
	_pk_flat = false
	_pk_wait = 0.0
	_cb_w = 0.0
	_rd_t = [0.0, 0.0]
	_rd_rel = 0.0
	_ft_t = -1.0
	_ft_v = [Vector2.ZERO, Vector2.ZERO]
	ft_offset = Vector2.ZERO
	_rv_t = -1.0
	_rv_slot = -1
	_rv_last = -1.0e9
	_rv_ang = 0.0
	_rv_fly = [0.0, 0.0]
	_rv_go = [0.0, 0.0]
	reveal_w = 0.0
	_pk_prev_state = ["", ""]
	peak_width = 0.0
	_sw_prev = PackedFloat64Array()
	swing_deg = 0.0
	swing_gesture = 0.0
	swing_shown = 0.0
	_sw_ticks = 0
	_sw_rest = 99.0
	_sw_sign = 0.0
	swing_angle = 0.0
	_sw_pitch = 0.0
	_sw_tall = false
	_sw_held = false
	_sw_due = false
	_sw_cut_t = -1.0e9
	_sw_cause = ""
	_flip_age = 99.0
	split_wanted = false
	sep = 0.0
	e = 0.0
	e_slot = -1
	e_target = 0.0
	e_hold = false
	sliver = 0.0
	solo_kind = ""
	solo_slot = -1
	solo_prio = 0
	solo_w = 0.0
	solo_target = 0.0
	solo_phase = ""
	_slam_slot = -1
	_flash = 0.0
	_push = [-1.0, -1.0]
	_pn = {}
	_lc_last_t = -1.0e9
	_lc_swap_ease = false
	intro_active = false
	_in_phase = ""
	_in_stare_t = -1
	_in_clock_t = -1.0
	_beams_seen = {}
	_sig_attack_t = [-1.0e9, -1.0e9]
	_sig_done = [true, true]
	_derived_beams_t = -1.0e9
	_rush_pin = [false, false]
	_pin_point = [false, false]
	_rush_wait = [0, 0]
	_od_valid = false
	_od_shown = [false, false]
	_cl_rect = [Rect2(), Rect2()]
	_cl_have = [false, false]
	_cl_hold = [0.0, 0.0]
	_cl_sigma = [0.0, 0.0]
	_cl_shown_prev = [false, false]
	_cl_reg = [Rect2(), Rect2()]
	_cl_pc_ok = [false, false]
	_fz = [0.0, 0.0]
	_fzm = 0.0
	_fzo = [0.0, 0.0]
	_lpk_off = [Vector2.ZERO, Vector2.ZERO]
	_lpk_v = [Vector2.ZERO, Vector2.ZERO]
	_tb_cut_t = [-1.0e9, -1.0e9]
	_tb_lost = [0.0, 0.0]
	_pc_valid = false
	_pc_behind = [false, false]
	_pc_rel = [0.0, 0.0]
	_pc_relz = [0.0, 0.0]
	_lg_slot = -1
	_lg_rel = false
	_vsm = [0.0, 0.0]
	_vlx = [0.0, 0.0]
	_vly = [0.0, 0.0]
	_onset = [0, 0]
	_onset_run = [0, 0]
	_onset_cool = [0, 0]
	_ydefer = [0, 0]
	_ylet = [0, 0]
	_pvy_last = [0.0, 0.0]
	_pst = [Vector2.ZERO, Vector2.ZERO]
	_vsm_m = 0.0
	_gov_arm_until = -1.0e9
	_bc_on = false
	_dbl_start = -1.0e9
	_dbl_contact = -1.0e9
	_dbl_until = -1.0e9
	_dbl_last_t = -1.0e9
	_lg_until = -1.0e9
	_lg_cap = -1.0e9
	_wd_slot = -1
	_wd_until = -1.0e9
	_nopin_until = [-1.0e9, -1.0e9]
	_lead = [0.0, 0.0]
	_pn_earned_t = -1.0e9
	_parry_t = [-1.0e9, -1.0e9]
	_shk = PackedFloat64Array([0.0, 0.0])
	_aim = [null, null]
	_hit_t = [-1.0, -1.0]
	_arr_t = [-1.0, -1.0]
	_arr_end = [-1.0, -1.0]
	_brink_w = 0.0
	_brink_win = -1
	_brink_until = -1.0
	_ant_w = 0.0
	_ci_seen = false
	_ci_beats = []
	_ci_nocut = []
	_ci_story_end = -1
	_ci_land = [null, null]
	_plead = [0.0, 0.0]
	_mp = [null, null]
	_mv = [Vector2.ZERO, Vector2.ZERO]
	_wp_t = [-1, -1]
	_turn_t = -1.0
	pace = "relax"
	_pc_hits = []
	_pc_big_t = -99.0
	_pc_t = 0.0
	_pc_zoom = 1.0
	_ang_want = ""
	_ang_t = -1.0
	_ang_last_t = -99.0
	_rally_on = false
	_rally_body = -1
	_rally_last_t = -1.0e9
	_snap_miss_t = -1.0e9
	_rally_kind = ""
	_rally_r_hold = -1.0
	_la_v = Vector2.ZERO
	scape_now = ""
	_scape_biome = ""
	_scape_new = ""
	_scape_due = -1.0
	_scape_t = -1.0
	_scape_w = 0.0
	_scape_pa = 0.0
	_scape_own = false
	_scape_last_t = -1.0e9
	_scape_seen = {}
	_scape_busy_t = -1.0e9
	_scape_swing_t = -1.0e9
	_ang_last_family = ""
	angle_now = ""
	story_w = 0
	story_tags = []
	story_a = -1
	story_d = -1
	_mlead = 0.0
	_bp_t = -1.0
	_bm_drawn = 1.0
	_stg_on = [false, false]
	_stg_rel = [0, 0]
	_lens_ok = [false, false]
	_bld_evt_t = [-1.0e9, -1.0e9]
	_lh = [0, 0]
	_lh_gone = [0, 0]
	_lh_rel_t = [-1.0e9, -1.0e9]
	_lh_sky = [false, false]
	fold_active = false
	_below_t = 0.0
	_above_t = 0.0
	_layout_age = 99.0
	_mode_changes.clear()
	_mode_reasons.clear()
	_solo_decisions.clear()
	time = 0.0
	_ng = PackedFloat64Array([CamParams.NG_LOW, CamParams.NG_LOW])
	_ng_v = PackedFloat64Array([0.0, 0.0])
	_ng_goal = PackedFloat64Array([CamParams.NG_LOW, CamParams.NG_LOW])
	_ng_t = PackedFloat64Array([0.0, 0.0])
	_ng_top = PackedFloat64Array()
	_ng_line = PackedFloat64Array([NAN, NAN])
	_ng_x = PackedFloat64Array([NAN, NAN])
	_ng_pace = PackedFloat64Array([0.0, 0.0])
	_ng_k = 0
	_ng_slot = -1
	_ng_tip = PackedFloat64Array([0.0, 0.0])
	_prev_state = [A.state, B.state]
	r_now = _metric(S)
	# A match's opening (S.T, the fight's clock, still through the intro) starts in one view when the one view holds the pair above the floor: where the start
	# spots stand is no reason for a split at once (window 9b's opening band can put them on ground 780 apart in height). The ordinary rule decides after.
	split_wanted = r_now < _r_split() and (S.T >= CamParams.SPLIT_LOOK_FROM or r_now <= maxf(CamParams.R_FLOOR, CamParams.MIN_PX / vh_s))
	sep = 1.0 if split_wanted else 0.0
	_intro_adopt(S)
	_snap_cameras(S)
	_started = true
	_anchors_rep_ok = false
	_pw_tick(true)
	_shown = _make_frame(S)
	_shown.cut = true
	_cur = _pw_today()
	_prev = _shown


## Advance one sim tick. `events` are that tick's fx events (tier_up, cinematic_start, cinematic_end, fold_start,
## unfold, relocate are read; the rest ignored).
func step(S: SimState, p_vw: float, p_vh: float, events: Array = []) -> void:
	_F = _roster(S)
	_carry_read(S, events)
	if pile_calm and _horde:
		_poc_roof_read(S, events)
		_poc_jug_read(S, events)
	var seated: bool = _horde and _F_pair.size() == 2 and (_F[0] != _F_pair[0] or _F[1] != _F_pair[1])   # a horde match: a seat joined or left, and the pair is other bodies now
	_F_pair = [_F[0], _F[1]] if _horde else []
	if p_vw < 2.0 or p_vh < 2.0:
		return   # no view to frame yet (hidden, or not laid out): keep the last frame; the first real size resets
	if not _started or p_vw != vw or p_vh != vh:
		reset(S, p_vw, p_vh)
		return
	time += DT
	_layout_age += DT
	_flip_age += DT
	if flash_bundle:
		# edge-triggered: the pieces are set when the bundle turns on or off (the reduced-flashing setting changing), so a tool that sets one
		# of them by hand is not overwritten every tick
		var bundle_on: int = 1 if (flash_reduced or not flash_bundle_reduced_only) else 0
		if bundle_on != _fb_prev:
			if bundle_on == 1 or _fb_prev == 1:
				launch_hold = bundle_on == 1
				launch_hold_eager = bundle_on == 1
				slam_off = bundle_on == 1
				# (the merge zoom limit is not in the bundle: with it the pair that has come back together is drawn at 26 px for two to
				# five seconds, the zoom crawling in at 0.2 e-folds a second: Orb's "no idea what they were doing", 2026-10-16)
			_fb_prev = bundle_on
	var cut: bool = false
	for ev in events:
		if String(_ef(ev, "type", "")) == "relocate":
			cut = true
		elif String(_ef(ev, "type", "")) == "arena_turn" and turn_cut and not intro_active:
			cut = true   # the ring's turn: every camera snaps to the wide on its tick (_read_events starts the wide)
	if seated:
		cut = true   # a seat joining or leaving changes the pair at once: a change of space, cut as a relocation is
	if cut and _cut_gate("relocate") != "cut":
		cut = false   # refused by the register: no snap; the follow catches up (a whip, or a cut when there's room)
	if swing_view:
		_pl = CamPlaces.frame_of(S)
	_read_events(S, events)
	_rush_commit(S)
	_update_lunge(S)
	_update_brawl_focus(S)
	_update_shake(events)
	_flash = maxf(0.0, _flash - DT)
	_update_orientation(S)
	_globe = _globe_of(S)
	r_now = _metric(S)
	if split_share > 0.0:
		_sh_slot = _human_slot(S)
		if chase_slot < 0 or sep <= 0.001 and _to_n < 0 and _ts_n < 0:
			_sh_side = move_toward(_sh_side, 1.0, DT / CamParams.SHARE_EVEN)
		_sh_w = move_toward(_sh_w, 0.0 if S.game.clash != null else 1.0, DT / CamParams.SHARE_EVEN)
	if peak_launch:
		_peak_tick(S)
	_update_solo(S)
	_update_panel(S)
	_pi_tick(S, events)
	_update_intro(S)
	if follow_through:
		_ft_tick(S)
	if readable:
		for i0 in range(2):
			# (by where he's got to as well: a rush moves a body without its velocity)
			var f0 = _F[i0]
			var moved: float = Vector2(SimWrap.sdx(float(_rd_p[i0].x), f0.x), f0.y - float(_rd_p[i0].y)).length() / DT
			_rd_p[i0] = Vector2(f0.x, f0.y)
			_rd_t[i0] = float(_rd_t[i0]) + DT if maxf(_body_speed(f0), moved) < CamParams.READ_SPEED else 0.0
	if flight_reveal:
		_reveal_tick(S)
	if swing_view:
		_swing_tick(S)
	_angle_tick(S)
	_scape_tick(S)
	_impact_evt = [false, false]
	_journey_end_evt = [false, false]
	var clash_now: bool = S.game.clash != null
	if clash_now and not _clash_prev and not reduced_motion:
		_push = [0.0, 0.0]   # the beam struggle opens with the tier push's shape: in, hold, out
	_clash_prev = clash_now
	# (a shot's own low angle and the swing's: the lower, which meets its ease at 0; a high angle takes the swing's on top)
	var shot_p: float = _shot_pitch + swing_angle if _shot_pitch > 0.0 else minf(_shot_pitch, minf(swing_angle, _rv_ang))
	_lf_low = shot_p < -0.01
	_ht_tick(S)
	_pitch_shot = pitch_deg + shot_p
	# (the height tilt is the base the shots ride on: a low angle lowers it by its own degrees, a high angle takes the larger of the two)
	_pitch_now = pitch_deg + (maxf(ht, shot_p) if shot_p > 0.0 else ht + shot_p)
	var d_pitch: float = absf(_pitch_now - _last_pitch)
	if d_pitch > 0.01:
		if d_pitch > CamParams.PITCH_CUT_DEG:
			if _cut_gate("angle") == "cut":
				_mark_cut("angle", true)   # a jump of angle is a cut (an authored shot's); an eased tilt (an angle shot, the turn's way back) is a move
			else:
				_pitch_now = _last_pitch + clampf(_pitch_now - _last_pitch, -0.9 * CamParams.PITCH_CUT_DEG, 0.9 * CamParams.PITCH_CUT_DEG)   # refused: a tilt, eased
		_last_pitch = _pitch_now
	_ng_tick(S)
	_update_trigger(S)
	_update_layout()
	_update_pushes()
	_update_merged_lead(S)
	_update_pane_lead(S)
	_intent_tick(S)
	_pace_tick(S)
	_update_cameras(S)
	if cut and seated and _slam_slot < 0:
		sep = 1.0 if (split_wanted and not fold_active) else 0.0   # a seat's join or leave cuts to the layout it settles on: no opening or closing after the cut, with the pair off every picture meanwhile
	if cut and seated:
		_wp_t = [-1, -1]   # ... and lands where it is aimed: a whip started this tick toward the new seat would replay from the old focus after the snap
	if cut:
		_snap_cameras(S)
	_cut_fade = maxf(0.0, _cut_fade - DT)
	_prev = _shown
	if cut:
		_mark_cut("relocate", true)   # a relocation is a cut for the foreground's state too
	_pw_tick(cut or _cut_now or S.T < 0.1)
	_shown = _make_frame(S)
	_shown.cut = cut or _cut_now
	_cur = _pw_today()
	if _handed >= 1:
		# The display draws frames between ticks: from the last tick (pane 1 had the screen) to this one (the one view, pane 0's) it
		# blended pane 0's own camera into pane 1's picture and the door from 0.97 shut to open (a half-and-half frame). It now
		# blends from the picture that was on the screen: pane 1's camera in slot 0, one view.
		var pv: SplitFrame = _prev.duplicate()
		var k: int = _handed
		pv.cam_x[0] = pv.cam_x[k]
		pv.cam_y[0] = pv.cam_y[k]
		pv.cam_z[0] = pv.cam_z[k]
		pv.focus_z[0] = pv.focus_z[k]
		pv.tip[0] = pv.tip[k]
		pv.anchor[0] = pv.anchor[k]
		pv.scroll[0] = pv.scroll[k]
		pv.sep = 0.0
		pv.e = 0.0
		pv.e_slot = -1
		pv.mode = "merged"
		pv.active = [true, false]
		_prev = pv
		_handed = -1
	_cut_now = false
	for i in range(2):
		_prev_state[i] = _F[i].state


## The frame to draw, interpolated between the last two ticks (alpha in 0..1).
func frame(alpha: float) -> SplitFrame:
	return SplitFrame.lerp_frames(_prev, _shown, clampf(alpha, 0.0, 1.0))


## The frame as of the last tick, uninterpolated.
func current() -> SplitFrame:
	return _shown


func mode_change_times() -> Array:
	return _mode_changes


func mode_change_reasons() -> Array:
	return _mode_reasons


## Whether the layout change at `t` was a shot's ending (a launch settling, a cinematic ending): those skip the dwell.
func launch_decision_at(t: float) -> bool:
	return _solo_decisions.has(t)


## Re-seat everything on the fighters at once (a relocation or a replay seek).
func cut(S: SimState) -> void:
	_F = _roster(S)
	_poc_ok = false   # (pile-on-calm: a cut starts the follower again from the new picture)
	_snap_cameras(S)
	_cur.cut = true
	_shown.cut = true
	if swing_view:
		_pl = CamPlaces.frame_of(S)
		_sw_prev = _pl
		swing_shown = 0.0
		_sw_held = false
		_sw_due = false
		_cur.place = _pl.duplicate()
		_shown.place = _cur.place


# ---------------------------------------------------------------------------------------------------- trigger

## The one view's zoom for two fighters ad apart in x and dy in height (pixels per unit). m is the zoom setting's
## multiplier; with `floored` the camera never zooms out past the floor (the size it is aiming at), without it the
## number is the size the fight would like, which is what the split trigger judges.
static func zoom_u(vw_: float, vh_: float, ad: float, dy: float, tier: float, m: float = 1.0, floored: bool = false) -> float:
	var span_x: float = ad + CamParams.FIT_MARGIN_X / m
	var span_y: float = dy + CamParams.REF_MARGIN_Y
	var hs_: float = minf(vh_, vw_ * CamParams.SIZE_ASPECT)   # (sized by at most 16:9's height)
	var zcap: float = CamParams.R_MAX * m * hs_ / CamParams.BODY_H
	var z: float = minf(vw_ / span_x, hs_ * 0.8 / span_y)
	if CamParams.ZONE_W > 0.0:
		z = minf(z, CamParams.ZONE_W * vw_ / maxf(ad, 1.0))
	z = minf(z, zcap)
	z *= 1.0 - CamParams.REF_TIER * (tier - 1.0)
	if floored:
		z = maxf(z, CamParams.R_FLOOR * hs_ / CamParams.BODY_H)
	return clampf(z, z_min(vw_), zcap)


## The zoom setting's multiplier on every size target.
func _m() -> float:
	return exp(CamParams.ZOOM_PREF_K * (zoom_pref - CamParams.ZOOM_PREF_DEFAULT))


func _zcap() -> float:
	return CamParams.R_MAX * _m() * vh_s / CamParams.BODY_H


## The vertical extent of the pair on the screen, in world units: their height difference, and at a pitch their depth
## difference too (a fighter 1,000 units farther back stands higher on the screen by 1,000 sin(pitch); the sweep found a
## pair 1,098 units apart in depth at 49 degrees, one in view and one below the screen, in a merged view that fitted them
## by height alone).
func _pair_dy(A, B) -> float:
	var pr: float = pitch_deg + _shot_pitch
	if pr == 0.0:
		return absf(A.y - B.y)
	return absf((A.y - B.y) * cos(deg_to_rad(pr)) - (float(A.z) - float(B.z)) * sin(deg_to_rad(pr)))


## r: a fighter's height as a fraction of the screen height in the one-view (reference) framing.
func _metric(S: SimState) -> float:
	var A = _F[0]
	var B = _F[1]
	var z: float = zoom_u(vw, vh, minf(absf(u), SimConst.HALF), _pair_dy(A, B), maxf(A.tier, B.tier))
	return CamParams.BODY_H * z / vh_s


func _r_split() -> float:
	return maxf(CamParams.R_SPLIT * _split_k * _line_f(), CamParams.MIN_PX / vh_s)


func _r_merge() -> float:
	return maxf(CamParams.R_MERGE * _split_k * _line_f(), CamParams.MIN_PX * CamParams.R_MERGE / CamParams.R_SPLIT / vh)


## The split line's factor for the player's setting: 1 at standard, so the standard game is unchanged to the bit.
func _line_target() -> float:
	match split_line:
		"later":
			return CamParams.SPLIT_LINE_LATER / CamParams.R_SPLIT
		"sooner":
			return CamParams.SPLIT_LINE_SOONER / CamParams.R_SPLIT
	return 1.0


func _line_f() -> float:
	return _line_k if _line_k > 0.0 else _line_target()


## Each tick: a change of setting mid-match eases the lines over (CamParams.SPLIT_LINE_EASE), never in one step.
func _ease_line() -> void:
	var k: float = _line_target()
	if _line_k <= 0.0:
		_line_k = k
	elif _line_k != k:
		_line_k = move_toward(_line_k, k, DT / CamParams.SPLIT_LINE_EASE)


func _update_trigger(S: SimState) -> void:
	_ease_line()
	if reveal_w > 0.0 and not split_wanted and not (calm_panes and _poc_two() and _poc_ok and _two_strained()):   # (calm-panes: two players the one view can't hold aren't kept waiting for it: 70 ticks, both off it, 60 body heights apart)
		if calm_panes and _poc_two():
			_prev_ad = absf(u)   # (or how far they moved meanwhile reads as a tick's)
		return   # the reveal's low angle needs more height for the pair: that isn't a reason to split
	if _pk_phase != "" and _pk_phase != "back":
		split_wanted = false
		return   # one frame, never a split: the point is the two of them and the planet together
	var A = _F[0]
	var B = _F[1]
	var ad: float = absf(u)
	if split_ignores_power:
		# zoom_u's own power term, so it cancels; over time, so a power-up doesn't open or close the split on its tick
		_split_k = move_toward(_split_k, 1.0 - CamParams.REF_TIER * (maxf(A.tier, B.tier) - 1.0), DT / CamParams.SPLIT_POWER_EASE)
	var rs: float = _r_split()
	var rm: float = _r_merge()
	if S.game.clash != null:
		rs = minf(rs, maxf(CamParams.R_BEAM_MIN, CamParams.MIN_PX * 0.66 / vh_s))
		rm = minf(rm, rs * 1.15)
	# The closing guard: fighters that will be back over the split line soon do not open a split.
	var closing: float = (_prev_ad - ad) / DT
	# Smoothed: the raw rate spikes to +-24,000 units a second in a rush and its recoil, and the one view zooms out for
	# the separation it will have soon, so a spike was a zoom pulse (the sweep's jolt scan found 300 to 490 in a match).
	_sep_rate += (-closing - _sep_rate) * (1.0 - exp(-DT / CamParams.SEP_RATE_TAU))
	var guard_ok: bool = true
	if closing > 0.0:
		var z_pred: float = zoom_u(vw, vh, maxf(0.0, ad - closing * CamParams.CLOSING_LOOKAHEAD), _pair_dy(A, B), maxf(A.tier, B.tier))
		guard_ok = CamParams.BODY_H * z_pred / vh_s < rs
	_prev_ad = ad
	if fold_active:
		_set_split(false, "fold")
		_slam_slot = -1
		return
	if intro_active:
		_set_split(false, "intro")   # the intro's shots and its staredown own the screen: one view, never a split for where the start spots stand
		return
	if _horde and A == B:
		_set_split(false, "alone")   # a horde match with one player: the pair is one body, so one view (a split would show him twice)
		_slam_slot = -1
		return
	if solo_kind != "":
		# The dwell timers wait while a shot has the screen; its end decides.
		return
	if _lg_slot >= 0:
		return   # a lunge out and back: the layout holds (lunge-framing.md)
	if _slam_slot >= 0 or _slam_step(S):
		return
	if throw_wide and _tw_t < 0.0 and _st_on and S.game.clash == null and not split_wanted and sep <= 0.001 and _tw_hurt() and _tw_takes(S, 0):
		_below_t = 0.0   # (throw-wide: this very tick is the release; its own move starts below, and opens the split itself if the throw needs one)
		return
	if _tw_t >= 0.0 and time - _tw_t > CamParams.TW_ZOOM and _tw_lost():
		_tw_t = -1.0   # (throw-wide: as wide as it goes and it can't hold them both: the split's again)
	if _tw_t >= 0.0 and split_wanted:
		return   # (throw-wide: the split is opening)
	if _tw_t >= 0.0 and _tw_far:
		_set_split(true, "thrown far")
		return
	if _tw_t >= 0.0:
		_below_t = 0.0   # (throw-wide: the one view holds them both; the dwell counts afresh after it)
		return
	if struggle_one_view and S.game.clash != null and _beam_trial_on():
		# The beam trial's struggle (the EP, 2026-11-28): one view while it lasts. No split opens, an open split joins, eased as always (the
		# one view goes as wide as it must: z_min holds most of the ring; the join waits until it holds both). After it the ordinary rules, the dwell counted afresh.
		_below_t = 0.0
		if split_wanted and _outside_one_view(S):
			return   # (the one view, aimed to hold them, isn't there yet: the join waits for it, so it never ends on one off its edge)
		_set_split(false, "struggle")
		return
	_view_lost = _outside_one_view(S) if sep < 0.5 else false
	if not split_wanted:
		# A pair flying apart fast: the size it will have SPLIT_LOOKAHEAD on. Below the line, the split waits the ordinary dwell only.
		var look_below: bool = false
		if split_lookahead and time >= CamParams.SPLIT_LOOK_FROM and _sep_rate > CamParams.SPLIT_LOOK_RATE and r_now >= rs:
			var ad_s: float = minf(SimConst.HALF, ad + _sep_rate * CamParams.SPLIT_LOOKAHEAD)
			look_below = CamParams.BODY_H * zoom_u(vw, vh, ad_s, _pair_dy(A, B), maxf(A.tier, B.tier)) / vh_s < rs
			if look_below:
				split_look_ticks += 1
		_below_t = _below_t + DT if (r_now < rs or look_below) else 0.0
		var out_of_frame: bool = _view_lost
		# The hybrid launch rule: when the human knocked the opponent out of the shared view, stay with the human instead
		# of splitting; the impact cut follows (camera-v2.md section 3).
		if _launch_victim >= 0 and (net_seat < 0 or 1 - _launch_victim == net_seat) and (out_of_frame or r_now <= maxf(CamParams.R_FLOOR, CamParams.MIN_PX / vh_s)) and _F[_launch_victim].state == "launched":   # (a network match: never a hold on the other PC's player)
			_begin_solo("hold", 1 - _launch_victim, 2, 0.0, S)
			return
		# A fighter already lost off the edge of the one view does not wait out the dwell or the full merged age.
		var min_age: float = maxf(CamParams.MIN_MERGED_AGE, CamParams.LAYOUT_GAP_REDUCED) if _lc_on() else CamParams.MIN_MERGED_AGE   # (reduced-layout-calm)
		var age_ok: bool = _layout_age >= min_age or (out_of_frame and _layout_age >= CamParams.MIN_OUT_OF_FRAME_AGE)
		# A fighter knocked out of the shared view that is still flying apart (two humans: each on his own pane): no
		# waiting for the layout's age. Right after a slam closed the split the age was 0, so the split opened 0.25 s after
		# he left, with him 9,000 units away and out of his pane for the opening (the jolt scan's remaining failures).
		var knocked_apart: bool = chase_slot >= 0 and (out_of_frame or _sep_rate > CamParams.KNOCK_APART_RATE)
		if _to_n >= CamParams.THROW_OPEN_AT and chase_slot >= 0:
			knocked_apart = true   # (throw-open: the freeze of the hit holds them together, so the pair's own parting says so eight ticks late)
		if _tw_slot >= 0 and not out_of_frame and sep <= 0.001 and _tw_fits():
			knocked_apart = false   # (throw-wide: a new blow as they meet again: the one view has room for both, so the split doesn't open a second time)
		if knocked_apart:
			age_ok = true
		# While they are still moving apart the shared zoom-out holds a little longer (a wide "flying around the world" beat).
		# It runs only between the split line and the floor: below the floor the shared view cannot zoom out any more.
		var floor_r: float = maxf(CamParams.R_FLOOR, CamParams.MIN_PX / vh_s)
		var dwell: float = CamParams.SPLIT_DWELL + (CamParams.WIDE_HOLD if _sep_rate > 500.0 and r_now > floor_r and not look_below else 0.0)
		if r_now <= floor_r or CamParams.BODY_H * _mz / vh_s <= floor_r * 1.02:
			dwell = 0.0   # (the one view drawn at its floor, the governor's zoom-out for speed included: holding can't zoom out any more)
		if r_now < maxf(rs, minf(CamParams.R_SPLIT * _split_k, rm)) and _drawn_off(S):   # (at the later line: still the standard line here, under the merge line)
			dwell = 0.0   # (a fighter off the one view drawn: its zoom lags the aimed one, so the aimed picture can hold him while the screen doesn't)
		if S.wellOn and time - _snap_miss_t <= CamParams.SNAP_MISS_SPLIT_WINDOW and look_below and _sep_rate > CamParams.KNOCK_APART_RATE:
			dwell = 0.0   # (the gravity well on, just after a snap missed a fleeing rival: the one view's zoom-out trails the gap, and the attacker
			#  left the screen before the dwell ran out; docs/camera/pending/snap-miss-split)
		var held: bool = nocut_hold and not out_of_frame and not knocked_apart and _no_cut(S)
		if held and _below_t >= dwell and age_ok and guard_ok:
			nocut_holds += 1
		if (_below_t >= dwell or out_of_frame or knocked_apart) and age_ok and (guard_ok or out_of_frame or knocked_apart) and not held:
			_set_split(true, "out of frame" if (_below_t < dwell or _layout_age < CamParams.MIN_MERGED_AGE) else "trigger")
	else:
		# A pair that is moving apart fast is judged on the separation it will have (MERGE_LOOKAHEAD seconds on): the shared view that merges them zooms
		# out as they part and the split opens again, a merge and a split within two seconds with a pan of 0.09 of the width in between (rushcity,
		# ticks 73 to 140; docs/camera/rushcity.md).
		var r_merge_now: float = r_now
		if merge_lookahead and _sep_rate > 0.0:
			var ad_p: float = minf(SimConst.HALF, ad + _sep_rate * CamParams.MERGE_LOOKAHEAD)
			r_merge_now = minf(r_now, CamParams.BODY_H * zoom_u(vw, vh, ad_p, _pair_dy(A, B), maxf(A.tier, B.tier)) / vh_s)
		if _tw_slot >= 0 and _tw_hurt():
			r_merge_now = 0.0   # (throw-wide: he may fall past the winner and part from him again: the halves join once he has landed and stands)
		_above_t = _above_t + DT if (r_merge_now > rm and (chase_slot < 0 or (readable and float(_rd_t[chase_slot]) >= CamParams.READ_AFTER))) else 0.0   # not while one is being chased
		if _above_t >= CamParams.MERGE_DWELL and _layout_age >= CamParams.MIN_SPLIT_AGE:
			if nocut_hold and _no_cut(S):
				nocut_holds += 1
			else:
				_set_split(false)
	_apply_solo_follow(S)


## Solo against the AI with the split off: the human's pane takes the screen instead of two panes.
func _solo_follow(S: SimState) -> bool:
	return (not solo_split or net_seat >= 0) and _human_slot(S) >= 0   # (a network match: this PC's player alone, never a split; Orb, 2026-12-20)


func _apply_solo_follow(S: SimState) -> void:
	if not _solo_follow(S) or solo_kind != "" or _slam_slot >= 0:
		return
	if split_wanted:
		e_slot = _human_slot(S)
		sliver = 0.0
		e_target = 1.0
		e_hold = false
		if net_seat >= 0 and sep < 0.5:
			e = 1.0   # (a network match: this PC's picture has the screen from the first tick the split would open, so no second pane is ever shown)


## Whether the one-view camera, as it is now, has lost a fighter off its edge: the split opens without waiting.
func _outside_one_view(S: SimState) -> bool:
	if _poc_two() and _poc_ok:
		return _two_strained()   # (calm-two: that view lets neither player out. It moves after this is asked, so a lunge would read as a player lost and open the split on two who stand together)
	if _tw_slot >= 0 and _tw_t < 0.0 and sep <= 0.001 and _tw_fits():
		return false   # (throw-wide: the keep has both in the picture that is drawn; this view's own aim may still trail a steep fall, and the split that just shut opened again)
	return _aim_lost()


## throw-wide: whether the one view, at the size it is drawn, has room for both.
func _tw_fits() -> bool:
	var z: float = _cur.cam_z[0] if _cur != null else _mz
	var room: float = 1.0 - 2.0 * CamParams.TW_EDGE
	return absf(SimWrap.sdx(_F[0].x, _F[1].x)) * maxf(_tw_gk(_F[0]), _tw_gk(_F[1])) * z < room * vw and (_pair_dy(_F[0], _F[1]) + CamParams.BODY_H) * z < room * vh


## Whether a fighter is off the one view's own aim, or at its edge.
func _aim_lost() -> bool:
	for i in range(2):
		if i == _brink_win:
			continue   # the struggle's winner at the brink: off the edge by design, his beam comes in from it
		var f = _F[i]
		var px: float = absf(SimWrap.sdx(_mx, f.x)) * _mz
		var py: float = vh * CamParams.PLANE_Y - (f.y + CamParams.CHEST - _my) * _mz
		if px > CamParams.FRAME_MARGIN * vw or py < 0.04 * vh or py > 0.96 * vh:
			return true
	return false


## Whether a fighter is off the one view drawn last tick (the screen itself, not its edge margin): its zoom comes out at the comfort rate and lags the
## aimed one, so a pair flying apart can leave a fighter off the screen while the aimed picture still holds him.
func _drawn_off(S: SimState) -> bool:
	if _cur == null or _cur.sep >= 0.5:
		return false
	if _poc_two() and _poc_ok:
		return _two_strained()
	for i in range(2):
		if i == _brink_win:
			continue
		var f = _F[i]
		var dp: Vector2 = _cur.screen_pos(0, f.x, f.y + CamParams.CHEST, float(f.z))
		if dp.x < 0.0 or dp.x > vw or dp.y < 0.0 or dp.y > vh:
			return true
	return false


func _human_slot(S: SimState) -> int:
	var h: int = -1
	for i in range(2):
		if _is_human(S, i):
			if h >= 0:
				return -1
			h = i
	return h


func _is_human(S: SimState, k: int) -> bool:
	if test_human_slot != -2:
		return k == test_human_slot
	return _F[k].ai == null


## reduced-layout-calm: on with its switch and Reduce flashing, and (layout-calm-normal, its own switch) in a Pile-On with Reduce flashing off
## too: there two players who scatter split and join over a bright hill against the night sky faster than the flash rule allows
## (pileon-scatter-night-2p read 4 at both sizes with Reduce flashing off, 1.5 to 2 with this; the EP, 2026-12-17). Never in a one-on-one.
func _lc_on() -> bool:
	return reduced_layout_calm and (flash_reduced or (layout_calm_normal and _horde))


func _set_split(want: bool, why: String = "trigger") -> void:
	if want == split_wanted:
		return
	split_wanted = want
	if not want and e_target > 0.5 and solo_kind == "":
		e_hold = true   # a pane that has the screen keeps it until the panes are one
	_layout_age = 0.0
	_below_t = 0.0
	_above_t = 0.0
	_lc_last_t = time
	if _lc_on() and not _pn.is_empty() and float(_pn["t"]) < float(_pn["dur"]) - CamParams.PANEL_CLOSE_REDUCED:
		_pn["dur"] = float(_pn["t"]) + CamParams.PANEL_CLOSE_REDUCED   # reduced-layout-calm: a strip closes with the split's change, one change not two
	_mode_changes.append(time)
	_mode_reasons.append(("split " if want else "merge ") + why)


## The slam: a rush toward the other fighter, seen while split, starts a lean, then a 0.14 s door-shut timed to the
## contact. Returns true while a slam owns the layout.
func _slam_step(S: SimState) -> bool:
	if (slam_off and (flash_reduced or reduced_motion)) or not split_wanted or sep < 0.5 or _solo_follow(S) or _lg_slot >= 0:
		return false
	# Not while a pane still holds the screen (e above 0.05, the ease back from a shot): the door sets e from its own clock,
	# so starting it then moved the divider 0.4 of the width in a tick (found by the jolt scan).
	if e > 0.05 and _slam_slot < 0:
		return false
	# Nor when one view cannot hold the pair (their size on the screen below the floor: a pair 2,600 units apart in depth
	# at 49 degrees): the door would shut on a view with one of them off the bottom of the screen for the dwell.
	if r_now < maxf(CamParams.R_FLOOR, CamParams.MIN_PX / vh_s) and _slam_slot < 0:
		return false
	for k in range(2):
		var f = _F[k]
		if readable and f.rush != null and _rt(f.rush) != null and _rt(f.rush).state == "launched":
			continue   # the door lands on someone who stays there; he'd only open again as the blow sends him on
		if f.rush != null and _rt(f.rush) != null and not _rush_pin[k]:   # a long rush has no door: his pane is already at the arrival
			var rem: float = f.rush.end - S.T
			if _tw_slot >= 0 and rem < CamParams.SLAM_TIME - 1.5 * DT:
				continue   # (after a struggle's throw: a rush shorter than the door began it part way, a jump of a quarter of the width. The halves join by the ordinary ease)
			if door_whole and rem < (CamParams.SLAM_TIME_REDUCED if reduced_motion else CamParams.SLAM_TIME) - 1.5 * DT:
				continue   # (a rush shorter than the door began it part way: 0.38 of the width in a tick. The halves join by the ordinary ease)
			if rem <= CamParams.SLAM_WINDOW and rem >= -DT:
				_slam_slot = k
				_slam_sep0 = sep
				_slam_p = 0.0
				_slam_last_rem = rem
				return true
	return false


func _slam_run(S: SimState) -> void:
	var f = _F[_slam_slot]
	var window: float = CamParams.SLAM_WINDOW
	var slam_time: float = CamParams.SLAM_TIME_REDUCED if reduced_motion else CamParams.SLAM_TIME   # reduced motion: a near-cut
	var rem: float = _slam_last_rem
	var alive: bool = f.rush != null and _rt(f.rush) != null and not (door_whole and _slam_last_rem <= 0.0)   # (landed with the door still on its way: his next rush isn't this door's)
	if alive:
		rem = f.rush.end - S.T
		_slam_last_rem = rem
	elif _slam_last_rem > 2.0 * DT + 0.0001:
		# Feint or cancel: back to two panes.
		_slam_slot = -1
		e_target = 0.0
		return
	else:
		rem = 0.0   # the rush ended on contact this tick
		if door_whole:
			_slam_last_rem = 0.0
	if rem > slam_time and not (slam_door_holds and _slam_p > 0.0):
		var pr: float = clampf(1.0 - (rem - slam_time) / maxf(window - slam_time, 0.001), 0.0, 1.0)
		sep = move_toward(sep, 1.0 - CamParams.SLAM_LEAN * pr, DT / 0.3)
		_slam_sep0 = sep
		return
	var p: float = clampf(1.0 - rem / slam_time, 0.0, 1.0)
	# A lock or a new blow can move the rush's end later once the door has begun (big's collapse clip: 0.03 s left became 0.2 s, and the
	# door opened whole in one tick, a jump of 0.2 of the width, then shut again over 12 frames: two sweeps and a snap for one slam).
	# The door holds where it is instead, and shuts on the contact.
	if slam_door_holds:
		if p < _slam_p:
			slam_door_held += 1
		p = maxf(p, _slam_p)
	if door_whole:
		var tick_p: float = DT / slam_time
		if _slam_p <= 0.0 and p > 2.5 * tick_p:
			_slam_slot = -1   # the rush's end came nearer before the door had begun: no door, as for a rush too short for one
			e_target = 0.0
			return
		p = minf(p, _slam_p + 2.5 * tick_p)   # (a contact a tick early still ends the door on its own tick: one tick late, the one view came in with a step of 0.15) ... and one that comes nearer with the door on its way never makes it skip: it shuts a few ticks after the contact
	_slam_p = p
	e_slot = _slam_slot
	sliver = 0.0
	# A crisp whip (Research's cuts-and-eases.md): the rusher's pane takes the screen over 12 frames, a hard ease at both ends, and
	# lands on the contact. The door used to be p cubed, all its speed at the stop: the frame before the contact moved the most.
	e = _smootherstep(p)
	e_target = 1.0
	sep = lerpf(_slam_sep0, 0.0, _smootherstep(p))
	if p >= 1.0 or (rem <= 0.0 and not door_whole):
		_slam_heir = _slam_slot if (slam_door_holds and e >= CamParams.SLAM_HEIR_E) else -1   # (a contact before the door had shut leaves both panes on the screen: no handover)
		_slam_slot = -1
		sep = 0.0
		e = 0.0
		e_target = 0.0
		e_slot = -1
		split_wanted = false
		_layout_age = 0.0
		_mode_changes.append(time)
		_mode_reasons.append("merge slam")
		# (No divider flash here: the panes are one view on this tick and UI draws a divider only while they are open, so it
		# never reached the screen; the door's sweep, the push and the shake carry the slam. `_flash` stays 0.)
		_slam_done = true


# ---------------------------------------------------------------------------------------------------- orientation

func _phi_target(A, B) -> float:
	var dy: float = B.y - A.y
	return clampf(atan(CamParams.TILT_K * dy / maxf(absf(u), CamParams.TILT_FLOOR)), -CamParams.PHI_MAX, CamParams.PHI_MAX)


## Angle of the divider normal (screen, y down) for a layout: sigma +1 puts slot 1 on the right, and the tilt phi is
## positive when slot 1 is higher. The normal stays in the upper half plane when slot 1 is higher, so the panes swing
## through the vertical on the higher fighter's side.
static func _theta_of(sigma: int, ph: float) -> float:
	if ph >= 0.0:
		return -ph if sigma > 0 else -PI + ph
	return -ph if sigma > 0 else PI + ph


## Whether the pair has passed each other since the layout was set: the held separation says the sides are the other way
## round. The flip waits (for the dwell, for the pair to stop being merge-close, and for the panes to be one view or full
## apart), so a split that opens meanwhile opens with the fighters on the old sides and swings when it can.
func orientation_pending() -> bool:
	return (sigma_u > 0 and u < -CamParams.HYST_M0) or (sigma_u < 0 and u > CamParams.HYST_M0)


func _update_orientation(S: SimState) -> void:
	var A = _F[0]
	var B = _F[1]
	var d: float = SimWrap.sdx(A.x, B.x)
	var delta: float = d - _prev_d
	if delta > SimConst.HALF:
		delta -= SimConst.W
	elif delta < -SimConst.HALF:
		delta += SimConst.W
	_prev_d = d
	u += delta
	var m: float = CamParams.HYST_M * SimConst.W
	if u > SimConst.HALF + m:
		u -= SimConst.W
	elif u < -(SimConst.HALF + m):
		u += SimConst.W
	if swing_t >= 0.0:
		swing_t += DT / _swing_dur
		if swing_t >= 1.0:
			swing_t = -1.0
			sigma_shown = sigma_u
			theta = _theta_of(sigma_shown, phi)
		else:
			var s: float = swing_t * swing_t * swing_t * (swing_t * (swing_t * 6.0 - 15.0) + 10.0)
			theta = lerpf(_swing_th0, _swing_th1, s)
		return
	# The tilt follows the height difference, smoothed, rate limited and with a dead band.
	var target: float = _phi_target(A, B)
	var diff: float = target - phi
	if absf(diff) > CamParams.TILT_DEAD * 0.5:
		var step_: float = diff * (1.0 - exp(-DT / CamParams.TILT_TAU))
		var cap: float = CamParams.TILT_RATE_MAX * DT
		phi += clampf(step_, -cap, cap)
	# The layout flips when the held separation asks for it, at most once a second, never while opening or closing.
	var cand: int = 0
	if sigma_u > 0 and u < -CamParams.HYST_M0:
		cand = -1
	elif sigma_u < 0 and u > CamParams.HYST_M0:
		cand = 1
	if cand != 0 and calm_panes and _poc_two() and sep <= 0.0 and e <= 0.0 and not split_wanted:
		# calm-panes: in the one view nobody sees which half is whose, so the sides follow the pair at once. Waiting out the dwell after they had flown past
		# each other, the split opened with each on the other's side, and carried both across the screen.
		sigma_u = cand
		sigma_shown = cand
		_flip_age = 0.0
		_lc_swap_ease = true
		theta = _theta_of(sigma_shown, phi)
		return
	# A pair that is close enough to merge again does not swing: the flip waits and is unseen once they are one view.
	var merging: bool = split_wanted and r_now > _r_merge() and swing_t < 0.0
	if cand != 0 and _flip_age >= CamParams.FLIP_DWELL and not merging:
		var hidden: bool = (e >= CamParams.INSTANT_SWAP_E and sliver <= 0.0)
		var full: bool = sep >= 0.999 and _slam_slot < 0
		var swap_now: bool = (sep <= 0.02 and e <= 0.02) or hidden
		var lc_one: bool = _lc_on() and sep <= 0.02 and e <= 0.02   # (reduced-layout-calm: in the one view the sides swap without a cut)
		if swap_now and not lc_one and _cut_gate("side_swap", 1.0) != "cut":
			pass   # refused by the register: the sides swap later
		elif swap_now:
			sigma_u = cand
			sigma_shown = cand
			_flip_age = 0.0
			theta = _theta_of(sigma_shown, phi)
			if lc_one:
				_lc_swap_ease = true   # reduced-layout-calm: the anchors ease into the new sides, as at a shot's handover
				layout_calm_holds += 1
			else:
				_mark_cut("side_swap", true)   # the divider is all but invisible here: the frame is not interpolated into the new sides
		elif full and _lc_on():
			layout_calm_holds += 1   # reduced-layout-calm: no swing; the sides swap unseen once the panes are one view
			theta = _theta_of(sigma_shown, phi)
			return
		elif full:
			sigma_u = cand
			_flip_age = 0.0
			_swing_th0 = _theta_of(sigma_shown, phi)
			_swing_th1 = _theta_of(cand, phi)
			_swing_dur = CamParams.T_SWING_REDUCED if reduced_motion else CamParams.T_SWING
			swing_t = 0.0
		else:
			theta = _theta_of(sigma_shown, phi)
			return
	theta = _theta_of(sigma_shown, phi)


# ---------------------------------------------------------------------------------------------------- shots

## A lunge, a zip or a charge begins (Encounter's cue: kind lunge_light, lunge_heavy, charge_light, charge_heavy, and the
## zip's zip_light and zip_heavy; actor, target, amount = the wind-up's ticks, n = the move's ticks).
## - A zip goes out and comes back inside about a second, so the camera holds instead of chasing (docs/camera/lunge-framing.md).
## - A lunge (B0's, one way: he ends 2.5 body heights from the rival and stays) is followed as for any move; the cue only
##   starts the rival's incoming countdown at the wind-up. (Holding the camera through its wind-up was measured: 68 more
##   rush-class jolts in 13 matches, the catch-up when it let go.)
## - A charge is a one-way flight at a capped speed, treated as any rush (the cut-ahead for a long one).
## A lunge or a zip is not a rush to cut ahead for.
func _read_move_cue(S: SimState, ev, kind: String) -> void:
	var la: int = int(_ef(ev, "actor", -1))
	var lt: int = int(_ef(ev, "target", -1))
	if la < 0 or la > 1 or lt < 0 or lt > 1 or la == lt:
		return
	var wind: float = float(_ef(ev, "amount", 0))
	var mv: float = float(_ef(ev, "n", 0))
	if kind.begins_with("charge"):
		# The governor is armed from the cue, not from the speed: the pursuit that follows is at the capped speed (6,000 units a
		# second at most), and the zoom takes 0.35 s to come out; armed at the tell it is out when the flight starts.
		_gov_arm_speed = CamParams.GOV_ARM_SPEED
		_gov_arm_until = time + (wind + mv) * DT + CamParams.GOV_ARM_TAIL
		return   # a charge is a rush as before: a long one is cut ahead for (measured: following it costs 230 jolts in 13 matches)
	if solo_kind != "" or _ov_kind != "" or fold_active or intro_active or _slam_slot >= 0:
		return
	if not kind.begins_with("zip"):
		_wd_slot = la
		_wd_tgt = lt
		_wd_until = time + (wind + 1.0) * DT   # the wind-up and the tick the move starts, so the incoming read has no gap
		_lg_strike = S.T + (wind + mv) * DT
		_nopin_until[la] = time + (wind + mv) * DT + 0.5
		return
	# A zip (zip_light, zip_heavy). In a split (or a pane still holding the screen) nothing is held: the way in is a rush and
	# the slam's door and the lag bound already handle it, and a layout frozen while the pair closes put a fighter on the
	# wrong side of the divider (the sweep's three failures on Z1). The rival's countdown still starts at the tell.
	var total: float = float(_ef(ev, "dur", wind + 2.0 * mv + 20.0))   # ticks, the whole zip with the default exit
	if total <= 0.0:
		total = wind + 2.0 * mv + 20.0   # a cue without it
	_lg_strike = S.T + (wind + mv) * DT
	_nopin_until[la] = time + total * DT + 0.5
	if sep >= 0.5 or e > 0.05:
		_wd_slot = la
		_wd_tgt = lt
		_wd_until = time + (wind + mv + 1.0) * DT
		return
	var going: bool = _lg_slot >= 0 or _lg_rel   # a hold, or its ease back, is on the screen now
	_lg_slot = la
	_lg_tgt = lt
	_lg_rel = false
	_lg_cap = time + CamParams.ZIP_HOLD_MAX
	_lg_until = minf(time + total * DT + CamParams.ZIP_HOLD_MARGIN, _lg_cap)
	var d: float = SimWrap.sdx(_F[la].x, _F[lt].x)
	_lg_sep = minf(absf(d), SimConst.HALF)
	var mid_was: float = _lg_mid
	_lg_mid = _F[la].x + d * 0.5
	var ya: float = _F[la].y
	var yb: float = _F[lt].y
	_lg_box = [minf(-d * 0.5, d * 0.5), maxf(-d * 0.5, d * 0.5), minf(ya, yb), maxf(ya, yb)]
	if going:
		# A zip cued while a hold or its ease back is on the screen: the frame goes on from where it is (re-measured from the new middle) and eases
		# to the new pair's box (_update_lunge). Taken at once, the frame the one view was holding stepped to the live pair: 216 units and a jolt of
		# 0.100 of the width in a tick (launch_shots_check, AI fight 3, the energy model, tick 3062, after the computer's stick hold came in).
		_lg_f[0] = float(_lg_f[0]) + SimWrap.sdx(_lg_mid, mid_was)
		lunge_recues += 1
	else:
		_lg_f = [0.5 * (float(_lg_box[0]) + float(_lg_box[1])), float(_lg_box[1]) - float(_lg_box[0]), 0.5 * (float(_lg_box[2]) + float(_lg_box[3])), float(_lg_box[3]) - float(_lg_box[2])]
	lunge_holds += 1


## The even mash ends in a double hit (Encounter's C1: the cue comes 8 ticks before the two blows land, n the tick they land,
## x and y the centre; then both slide 6 bh apart). Game Design's ruling (brawl-second-pass.md section 7): a picture-in-picture
## close-up of the two, opening 6 ticks before the contact and closing as they part, that REPLACES the impact push; the main
## view starts pulling back at the contact to hold both slides, takes no push, and keeps half its shake; the close-up is rationed:
## the first of a match, then at most once in 45 s (the rest play in the main view alone, with the same rules).
func _double_hit(S: SimState, ev) -> void:
	var a: int = int(_ef(ev, "actor", -1))
	if a < 0 or a > 1:
		return
	var ahead: float = float(_ef(ev, "amount", 8.0))
	_dbl_start = time
	_dbl_contact = time + ahead * DT
	_dbl_until = _dbl_contact + CamParams.DOUBLE_MAIN_RULES
	if time - _dbl_last_t < CamParams.DOUBLE_RATION:
		return
	_panel_request(S, "double", a)
	if not _pn.is_empty() and String(_pn["kind"]) == "double" and not _pn.has("cx"):
		_dbl_last_t = time
		double_panels += 1
		_pn["cx"] = float(_ef(ev, "x", _F[a].x))
		_pn["cy"] = float(_ef(ev, "y", _F[a].y))
		_pn["pw"] = absf(SimWrap.sdx(_F[0].x, _F[1].x)) + 2.0 * CamParams.PANEL_BODY
		_pn["t"] = -(ahead - float(CamParams.DOUBLE_OPEN_BEFORE)) * DT   # it opens DOUBLE_OPEN_BEFORE ticks before the contact


## Widen the zip's frame by a point (world x counted from the pair's midpoint at the cue).
func _lg_extend(x: float, y: float) -> void:
	var rx: float = SimWrap.sdx(_lg_mid, x)
	_lg_box[0] = minf(float(_lg_box[0]), rx)
	_lg_box[1] = maxf(float(_lg_box[1]), rx)
	_lg_box[2] = minf(float(_lg_box[2]), y)
	_lg_box[3] = maxf(float(_lg_box[3]), y)


## The zip's blow lands: the exit point is known 6 or 10 ticks before he moves. The frame is widened to the whole way out (the
## sampled path with its bow, over or under the rival as the read says), so the zoom and the focus are where the pair will
## be before he goes, and he is neither chased nor cropped at the top of his arc.
func _zip_out(S: SimState, ev) -> void:
	var a: int = int(_ef(ev, "actor", -1))
	if a != _lg_slot or a < 0 or a > 1:
		return
	var f = _F[a]
	var ex: float = float(_ef(ev, "x", f.x))
	var ey: float = float(_ef(ev, "y", f.y))
	var bx: float = SimWrap.sdx(f.x, ex)
	var by: float = ey - f.y
	# From the blow on the frame is what is left of the zip: the rival and the way out (not where he began: a far-side exit
	# ends on the other side, and keeping the start in would zoom the whole pair out for nothing).
	var rv = _F[_lg_tgt]
	_lg_box = [SimWrap.sdx(_lg_mid, rv.x), SimWrap.sdx(_lg_mid, rv.x), rv.y, rv.y]
	# The path: the straight line to the exit, sampled (the bow is a body height or two, a fraction of the screen's height at
	# these zooms, so it is left out of the zoom's box and the sweep checks the bowed way out keeps its margin instead).
	for k in range(0, 9):
		var u: float = float(k) / 8.0
		_lg_extend(SimWrap.wrap(f.x + bx * u), f.y + by * u)
	_lg_extend(ex, ey)
	# the rest of the zip: the ticks he stays in reach after the blow and the way out, then the end cue decides
	var left: float = float(_ef(ev, "dur", 0.0)) + float(_ef(ev, "n", 0.0))
	_lg_until = minf(maxf(_lg_until, time + left * DT + CamParams.ZIP_HOLD_MARGIN), _lg_cap)


## zip_end is the return marker: he is home (or at his exit) after a `done`, and the hold runs 0.4 s more; any other end
## (stopped, outrun, countered, caught, shot, down) ends it at once, since nothing is coming home.
func _zip_end(ev) -> void:
	var a: int = int(_ef(ev, "actor", -1))
	if a != _lg_slot:
		return
	if String(_ef(ev, "text", "")) == "done":
		_lg_until = minf(time + CamParams.LUNGE_HOLD_AFTER, _lg_cap)
	else:
		_lg_end()


## A brawl's centre (DirBrawl.centre: the point midway between the two, the speed the pair moves at, empty when no brawl is
## running; a zip's ticks in reach are a quiet brawl and are the zip hold's), or a test's stand-in.
func _brawl_centre(S: SimState) -> Dictionary:
	if brawl_read.is_valid():
		return brawl_read.call(S)
	var ex = S.dirS.ex
	if ex == null or not DirBrawl.isBrawl(ex) or DirBrawl.quiet(ex):
		return {}
	return DirBrawl.centre(S, ex)


## The scroll governor: how much of its zoom a view that is moving fast gives up so the scenery crosses the screen no faster
## than SCROLL_MAX of the width a tick (SCROLL_MAX_REDUCED under reduced motion or reduced flashing). A charge or a pursuit at
## 6,000 units a second crossed a city at 0.1 of the width a tick, six screens a second, and the façades alternating light and
## dark were Tools' collapse clip's 4.5 flashes a second. The fighters stay at least R_FLOOR (23 px at 720p); a launched body
## is not governed (his launch chase has its own size and anchor).
func _gov_armed() -> float:
	return _gov_arm_speed if time < _gov_arm_until else 0.0


## The speed the body has (units a second): a launched fighter has it from the launch event, ten ticks before he moves (the hit-stop), so the
## zoom is out by the time he goes; the governor's measured speed (the focus's) comes only as he moves.
## Whether the readable rule holds for this body now: slow for long enough, and no shot of a flight, nor a wide shot of its own (the arena turn, a pause), on.
func _rd_on(i: int) -> bool:
	return readable and float(_rd_t[i]) >= CamParams.READ_AFTER and _pk_phase == "" and reveal_w <= 0.0 and _turn_t < 0.0 and _wide_t < 0.0 and not intro_active and not fold_active


## The one view's zoom for a slow pair: a tighter margin, at most the readable size.
func _read_z(ahead: float, dy: float) -> float:
	var tight: float = minf(vw / (ahead + CamParams.FIT_MARGIN_X * CamParams.READ_MARGIN / _m()), vh * 0.8 / (dy + CamParams.REF_MARGIN_Y * CamParams.READ_MARGIN))
	return minf(tight, CamParams.R_READ * _m() * vh_s / CamParams.BODY_H)


## For the check: the size this pane should have reached under the rule, or 0 if the rule doesn't hold for it. A body's own shot (a form, a KO) keeps its size.
func read_size(S: SimState, i: int) -> float:
	_F = _roster(S)
	if not _rd_on(i) or solo_kind != "" or _slam_slot >= 0:
		return 0.0
	if sep > 0.5:
		return CamParams.R_READ * _m() * (1.0 - CamParams.REF_TIER * (float(_F[i].tier) - 1.0))
	if not _rd_on(1 - i):
		return 0.0
	var me = _F[i]
	var o = _F[1 - i]
	var d: float = absf(SimWrap.sdx(me.x, o.x))
	return _read_z(d, _pair_dy(me, o)) * CamParams.BODY_H / vh_s


## The middle of the fight on the line: the roster's fighters about the first, wrapped.
func _pair_mid(S: SimState) -> float:
	var x0: float = float(_F.front().x)
	var off: float = 0.0
	if _horde and S.fallOn:
		# carry-frame: the places only (a free flight slot is no body), a carried body counted in the place it left while that place waits
		var n: int = mini(_F.size(), SimHorde.placeEnd())
		for k in range(n):
			var j: int = _cf_flier(k) if k >= SimHorde.seats and bool(_F_out[k]) else -1
			off += SimWrap.sdx(x0, (_F[j] if j >= 0 else _F[k]).x)
		return SimWrap.wrap(x0 + off / float(n))
	for f in _F:
		off += SimWrap.sdx(x0, f.x)
	return SimWrap.wrap(x0 + off / float(_F.size()))


## The faster of the pair's two bodies: the roster's first two.
func _pair_speed(S: SimState) -> float:
	var v: float = 0.0
	for f in _F.slice(0, 2):
		v = maxf(v, _body_speed(f))
	return v


func _body_speed(f) -> float:
	var sp: float = Vector2(float(f.vx), float(f.vy)).length()
	return sp if sp < 60000.0 else 0.0


## `headroom` scales the limit: the governor aims at 0.9 of the travel budget, so the displayed camera (held to the budget) has a tenth
## of it to catch up with a lag the budget made, and a steady pursuit settles at no lag instead of a slow drift and a cut every half second.
func _scroll_gov(speed: float, z: float, headroom: float = CamParams.GOV_HEADROOM) -> float:
	var lim: float = (CamParams.SCROLL_MAX_REDUCED if (reduced_motion or flash_reduced) else CamParams.SCROLL_MAX) * headroom
	var w: float = speed * DT * z / vw
	if w <= lim:
		return 1.0
	scroll_gov_ticks += 1
	return lim / w


## The one view's focus in a brawl is the brawl's centre, eased (BRAWL_FOCUS_TAU) with its drift as the lead that cancels the
## ease's lag at a steady speed. A strike places its attacker and the pair's middle jumps up to a body height on 0 to 2 ticks of
## 85,000: a camera that took the fighters' midpoint stepped with it. At the brawl's end the focus eases back to the live
## middle (BRAWL_RELEASE), and a brawl's start takes the live middle, so neither is a step.
func _update_brawl_focus(S: SimState) -> void:
	var c: Dictionary = _brawl_centre(S)
	var A = _F[0]
	var B = _F[1]
	var d: float = SimWrap.sdx(A.x, B.x)
	var kb: float = 1.0 - exp(-DT / CamParams.BRAWL_FOCUS_TAU)
	if not c.is_empty():
		if not _bc_on:
			_bcx = SimWrap.wrap(A.x + d * 0.5)
			_bcy = (A.y + B.y) * 0.5
			_bc_on = true
		_bc_rel_t = 0.0
		var tx: float = float(c["x"]) + float(c.get("vx", 0.0)) * CamParams.BRAWL_FOCUS_TAU
		var ty: float = float(c["y"]) + float(c.get("vy", 0.0)) * CamParams.BRAWL_FOCUS_TAU
		_bcx = SimWrap.wrap(_bcx + SimWrap.sdx(_bcx, tx) * kb)
		_bcy += (ty - _bcy) * kb
		brawl_focus_ticks += 1
	elif _bc_on:
		_bc_rel_t += DT
		_bcx = SimWrap.wrap(_bcx + SimWrap.sdx(_bcx, A.x + d * 0.5) * kb)
		_bcy += ((A.y + B.y) * 0.5 - _bcy) * kb
		if _bc_rel_t > CamParams.BRAWL_RELEASE:
			_bc_on = false


## The hold ends: the layout, the incoming read and the rest stop at once, but the frame the camera was holding eases back to
## the live pair (_update_lunge) instead of stepping to it: a hold ended by a catch had stepped the merged camera 0.22 of a
## screen in one tick.
func _lg_end() -> void:
	if _lg_slot >= 0:
		_lg_rel = true
		_lg_rel_t = 0.0
	_lg_slot = -1


## The hold ends at its time, or when anything makes it not a zip out and back: a launch, a knock-down, a drop, a shot.
## While it holds, the frame takes in where they are and the camera follows it eased; after it, the frame eases back.
func _update_lunge(S: SimState) -> void:
	if _lg_slot < 0 and not _lg_rel:
		return
	if _lg_slot >= 0:
		var over: bool = time >= _lg_until or solo_kind != "" or fold_active or intro_active
		for f in _F:
			if f.state == "launched" or f.state == "down" or f.state == "ko" or f.state == "dropped":
				over = true
		if over:
			_lg_end()
	var klg: float = 1.0 - exp(-DT / CamParams.ZIP_FRAME_TAU)
	var tgt: Array = []
	if _lg_slot >= 0:
		for k in [_lg_slot, _lg_tgt]:   # the zip's own pair: in a match of more bodies a far one isn't in its frame (the ring of five swung across town to him)
			_lg_extend(_F[k].x, _F[k].y)
		tgt = [0.5 * (float(_lg_box[0]) + float(_lg_box[1])), float(_lg_box[1]) - float(_lg_box[0]), 0.5 * (float(_lg_box[2]) + float(_lg_box[3])), float(_lg_box[3]) - float(_lg_box[2])]
	else:
		var A = _F[0]
		var B = _F[1]
		var d: float = SimWrap.sdx(A.x, B.x)
		tgt = [SimWrap.sdx(_lg_mid, A.x + d * 0.5), absf(d), (A.y + B.y) * 0.5, _pair_dy(A, B)]
		_lg_rel_t += DT
		if _lg_rel_t > CamParams.ZIP_RELEASE:
			_lg_rel = false
			return
	for q in range(4):
		_lg_f[q] = float(_lg_f[q]) + (float(tgt[q]) - float(_lg_f[q])) * klg


## Whether a rush of `ra` at `rt` is long enough, in screens at the rusher pane's zoom, to cut ahead for.
func _rush_far(S: SimState, ra: int, rt: int) -> bool:
	if readable:
		return false   # no cut ahead: his pane stays his, or he's out of his own picture for the whole rush
	var rf = _F[ra]
	var r_off: float = float(rf.rush.off) if rf.rush != null else 0.0
	var dr: float = absf(SimWrap.sdx(rf.x, _F[rt].x + r_off))   # to the arrival point
	return dr * maxf(_zo[ra], 0.001) >= CamParams.RUSH_CUT_SCREENS * vw


func _rush_pin_now(ra: int) -> void:
	if _cut_gate("rush_pin", _pane_area(ra)) != "cut":
		_nopin_until[ra] = time + 0.5   # refused by the register: no pin; his pane follows the rush at the chase's limits
		return
	_rush_pin[ra] = true
	rush_cuts += 1
	_mark_cut("rush_pin", true)
	if reduced_motion:
		_cut_fade = CamParams.REDUCED_CUT_FADE


## The cut ahead of a long rush, RUSH_COMMIT_TICKS after its event, if it is still on and still long.
func _rush_commit(S: SimState) -> void:
	for i in range(2):
		if int(_rush_wait[i]) <= 0:
			continue
		_rush_wait[i] = int(_rush_wait[i]) - 1
		if int(_rush_wait[i]) > 0:
			continue
		var rf = _F[i]
		if rf.rush == null or _rt(rf.rush) == null or _rush_pin[i]:
			continue
		var rt: int = 1 - i
		if sep > 0.999 and solo_kind == "" and _ov_kind == "" and not fold_active and not intro_active and _slam_slot < 0 and time >= float(_nopin_until[i]) and _rush_far(S, i, rt):
			_rush_pin_now(i)


func _read_events(S: SimState, events: Array) -> void:
	if strip_waits:
		_stw_tick(S, events)
	for ev in events:
		var bt: String = String(_ef(ev, "type", ""))
		if bt == "damage" and int(_ef(ev, "attacker", -1)) >= 0:
			_pc_hits.append(time)
			if not _poc_on() or (int(_ef(ev, "attacker", -1)) < SimHorde.seats and String(_ef(ev, "kind", "")) != "medium"):
				_blow(String(_ef(ev, "kind", "")), int(_ef(ev, "stop", 0)))   # (pile-on-calm: a seat's own big blows only)
		elif bt == "arena_turn" and turn_cut and not intro_active:
			# World turned the ring and Rendering rebuilds the ground on this tick: the cut is on it, to the wide
			_turn_t = 0.0
			turn_cuts += 1
			_turn_p0 = 0.0
			_turn_pa = 0.0
			if solo_kind == "":
				_shot_pitch = _turn_pitch()   # a low angle, the far land against the sky (a solo shot keeps its own)
				_turn_p0 = _shot_pitch
				_turn_pa = _shot_pitch
		elif bt == "launch":
			if not _poc_on() or int(_ef(ev, "actor", -1)) < SimHorde.seats or _poc_is_focus(int(_ef(ev, "actor", -1))):
				_blow("launch", 0)   # (pile-on-calm: a seat launched, or a seat's focus)
			_pc_big_t = time
		elif bt == "decisive" or bt == "transform" or bt == "finisher_start":
			_pc_big_t = time
		elif bt == "flight" and arrival_hold and not reduced_motion:
			var fa: int = int(_ef(ev, "actor", -1))
			if fa >= 0 and fa < 2:
				var ft: String = String(_ef(ev, "text", ""))
				if ft == "arrive" and float(_arr_t[fa]) < 0.0:
					_arr_t[fa] = 0.0
					_arr_end[fa] = -1.0
					arrivals += 1
				elif ft == "end" and float(_arr_t[fa]) >= 0.0:
					_arr_end[fa] = time
				elif ft == "kick":
					_arr_t[fa] = -1.0
		if String(_ef(ev, "type", "")) == "cue":
			var mk: String = String(_ef(ev, "kind", ""))
			if mk == "perfect_block":
				_blow("perfect_block", 4)
			elif mk == "sell" and rally_framing:
				_sell(float(_ef(ev, "amount", 1.0)))
			elif mk == "rally_link" and rally_framing:
				var rb: int = int(_ef(ev, "target", -1))
				if rb >= 0 and rb < 2:
					_rally_on = true
					_rally_body = rb
					_rally_last_t = time
					_rally_kind = String(_ef(ev, "text", ""))
					_rally_r_hold = -1.0
					rally_links += 1
			elif mk == "rally_turn" and rally_framing:
				_rally_turn(S, int(_ef(ev, "target", -1)))
			elif mk == "rally_end":
				_rally_on = false
			elif mk == "snap_miss" and String(_ef(ev, "text", "")) == "escape":
				_snap_miss_t = time
			elif mk == "cam_intent" and intent_feed:
				_read_intent(S, ev)
			if mk == "lunge_light" or mk == "lunge_heavy" or mk == "charge_light" or mk == "charge_heavy" or mk == "zip_light" or mk == "zip_heavy":
				_read_move_cue(S, ev, mk)
			elif mk == "double_hit":
				_double_hit(S, ev)
			elif mk == "zip_out":
				_zip_out(S, ev)
			elif mk == "zip_end":
				_zip_end(ev)
	for ev in events:
		match String(_ef(ev, "type", "")):
			"last_stand_ready":
				# The first brink of a fighter's match: his one free signature is open. Live, so nothing pauses: in one view a
				# 0.7 s cut-in on him (a close-up, then back), in a split a push on his pane; the face cut-in and the line are
				# UI's and Narrative's. Not in reduced motion (the HUD and the face carry it), not over a sim-owned shot.
				var lsa: int = int(_ef(ev, "actor", -1))
				if lsa >= 0 and lsa < 2 and not reduced_motion and not intro_active and solo_kind == "":
					last_stand_shots += 1
					if sep < 0.5 and not fold_active:
						_start_overlay("last_stand", lsa, Vector3.ZERO, CamParams.R_FIGHT, CamParams.R_FINISH, CamParams.LAST_STAND_DUR, false)
					else:
						_push[lsa] = 0.0
			"intro_start":
				intro_active = true
				_in_t = 0
				_in_phase = ""
				_in_stare_t = -1
				_in_clock_t = -1.0
				_pn = {}
			"entrance_fall":
				_intro_fall(S, int(_ef(ev, "actor", -1)), float(_ef(ev, "y", 0.0)), float(_ef(ev, "y1", 0.0)), float(_ef(ev, "dur", 0.0)))
			"entrance_land":
				_intro_land(S, int(_ef(ev, "actor", -1)), float(_ef(ev, "r", 0.0)), String(_ef(ev, "mode", "")) == "air")
			"staredown_start":
				_intro_stare(S, int(float(_ef(ev, "dur", 2.5)) * 60.0 + 0.5))
			"clock_start":
				_intro_clock(S, String(_ef(ev, "kind", "full")))
			"rush":
				# A fighter rushes at the other (Camera: actor, target, arrival tick n). A long one, in a split, would be a
				# whip of a screen or more a tick for the rusher's pane and a door closing on cameras thousands of units
				# apart: the rusher's pane cuts to the arrival point at once and waits there for him (and the other pane
				# gets the incoming read). Short rushes follow as before.
				var ra: int = int(_ef(ev, "actor", -1))
				var rt: int = int(_ef(ev, "target", -1))
				if ra >= 0 and ra < 2 and rt >= 0 and rt < 2 and ra != rt and sep > 0.999 and solo_kind == "" and _ov_kind == "" and not fold_active and not intro_active and _slam_slot < 0 and time >= float(_nopin_until[ra]):
					if _rush_far(S, ra, rt):
						# Not at once: a rush that is knocked off in its first ticks (a blast landing, a parry) made a cut ahead
						# and a cut back two ticks later, a pair of whole-pane changes (Tools' collapse clip, ticks 1168 to 1172).
						# It is made after RUSH_COMMIT_TICKS if the rush is still on.
						if CamParams.RUSH_COMMIT_TICKS > 0:
							_rush_wait[ra] = CamParams.RUSH_COMMIT_TICKS
						else:
							_rush_pin_now(ra)
			"attack":
				# A signature is asked for: its panel waits for the fire beat, the outcome or the beam, whichever comes
				# first, and is made once for it (a clash makes more beams later; a swat and a split make some: none of
				# them is another signature).
				if String(_ef(ev, "kind", "")) == "sig":
					var sa: int = int(_ef(ev, "actor", -1))
					if sa >= 0 and sa < 2:
						_sig_attack_t[sa] = time
						_sig_done[sa] = false
			"cue":
				# Slice 8's beam plays (docs/director/agency-slice-8.md): beam_fire is the fire beat of a signature (the beam
				# then takes 20 ticks to arrive); a swat or a split adds beams to the state in the tick of its cue, and those
				# are the defender's play, not signatures: no panel for them.
				var cue_kind: String = String(_ef(ev, "kind", ""))
				if struggle_framing and not reduced_motion:
					var ctext: String = String(_ef(ev, "text", ""))
					if cue_kind == "beam_struggle":
						_st_t0 = time
						_st_t1 = time + maxf(float(_ef(ev, "n", 0.0)) - float(S.tick), 60.0) * DT
					elif cue_kind == "beam_surge" and not flash_reduced:
						_punch_t = 0.0
						_punch_len = 6.0 * DT
						_punch_amp = CamParams.STRUGGLE_SHARP_PUNCH if ctext == "sharp" else CamParams.STRUGGLE_SURGE_PUNCH
					elif cue_kind == "beam_end" and ctext == "detonate" and _wide_t < 0.0:
						_wide_t = 0.0
						_wide_dur = CamParams.STRUGGLE_DETONATE_WIDE
				if cue_kind == "beam_fire":
					_panel_request(S, "signature", int(_ef(ev, "actor", -1)))
				elif cue_kind == "beam_swat" or cue_kind == "beam_split":
					_derived_beams_t = time
			"beam_outcome":
				_panel_request(S, "signature", int(_ef(ev, "actor", -1)))   # the signature's outcome, 20 ticks after the fire beat in the dynamic profile (deduped against beam_fire)
			"ko":
				_panel_request(S, "ko", int(_ef(ev, "winner", -1)))
			"decisive":
				var dk: String = String(_ef(ev, "kind", ""))
				if CamParams.ANGLE_KINDS.has(dk):
					_ang_want = dk
				if dk == "clash" or dk == "beam_clash":
					_panel_request(S, "clash", int(_ef(ev, "winner", -1)))
			"parry":
				var pa: int = int(_ef(ev, "actor", -1))
				if pa >= 0 and pa < 2:
					_parry_t[pa] = time
			"rally_end":
				_panel_request(S, "rally", int(_ef(ev, "ender", -1)))   # the ping-pong's ender (event shape assumed; not in the sim yet)
			"tier_up":
				if not reduced_motion:
					var a: int = int(_ef(ev, "actor", -1))
					if a >= 0 and a < 2 and not (solo_kind == "transform" and solo_slot == a):
						_push[a] = 0.0
						_ang_want = "tier_up"   # a power-up: the low hero angle, craned up after (shot grammar), on the angle ledger
			"bounce", "land":
				# World's ground contact (docs/world/ground-contact.md section 4). The first contact of a journey is the
				# impact the human-attacker hold waits for; every bounce gets a small impact push on the pane that has him.
				var ca: int = int(_ef(ev, "actor", -1))
				if ca >= 0 and ca < 2:
					_impact_evt[ca] = true
					if String(_ef(ev, "type", "")) == "bounce" and not reduced_motion and (_hit_t[ca] < 0.0 or _hit_amp[ca] < CamParams.BOUNCE_PUSH):
						_hit_t[ca] = 0.0
						_hit_amp[ca] = CamParams.BOUNCE_PUSH
						_hit_hold[ca] = CamParams.BOUNCE_HOLD
						_bounce_t[ca] = time
						bounce_pushes += 1
			"building_fall":
				_scape_busy_t = time   # (a falling building fills the frame with dust and light: no landscape shot over it)
			"drop_start":
				# A zipper shot out of his way out falls where the shot put him: nothing to hold for; the ordinary follow
				# (the zoom rate and the lag bound) keeps him on the screen.
				if _lg_slot >= 0 and int(_ef(ev, "actor", -1)) == _lg_slot:
					_lg_end()
			"journey_end":
				var ja: int = int(_ef(ev, "actor", -1))
				if ja >= 0 and ja < 2:
					_journey_end_evt[ja] = true
			"launch":
				var lb: int = int(_ef(ev, "target", -1))
				if lb >= 0 and lb < 2 and time - float(_parry_t[lb]) <= CamParams.PANEL_RIPOSTE_WINDOW:
					_panel_request(S, "riposte", lb)   # his parry, then his launch: a riposte
				# Encounter's S2 event (actor = the launched fighter): the follow starts on it. The state poll below stays
				# as the fallback for callers that pass no events.
				var la: int = int(_ef(ev, "actor", -1))
				if la >= 0 and la < 2:
					_launch_evt[la] = true
			"launch_depth", "chain_link":
				# B2: the launched fighter (victim) is aimed at a building at (x1, y1): the focus leads toward it.
				var v: int = int(_ef(ev, "victim", -1))
				if v >= 0 and v < 2:
					_aim[v] = Vector2(float(_ef(ev, "x1", 0.0)), float(_ef(ev, "y1", 0.0)))
					_bld_evt_t[v] = time
					_stage_set(v, float(_ef(ev, "x", _F[v].x)), float(_ef(ev, "y", _F[v].y)), float(_ef(ev, "x1", 0.0)), float(_ef(ev, "y1", 0.0)))
			"building_hit":
				# B2: an impact push, inside the sim's hold (0.35 s on the first hit, 0.12 s on each further one).
				var hv: int = int(_ef(ev, "victim", -1))
				if hv < 0:
					_meet_hit(ev)   # (the projectile meeting's own event: the body is its actor, how it went its text)
				if hv >= 0 and hv < 2:
					_impact_evt[hv] = true
					_bld_evt_t[hv] = time
					# The building-smash cut: the first hit on a building of some size cuts to a wide, low view of the wall.
					if int(_ef(ev, "link", 1)) <= 1 and float(_ef(ev, "h", 0.0)) >= 300.0 and not (depth_dolly and not reduced_motion):
						var bh: float = float(_ef(ev, "h", 0.0))
						var r_fit: float = clampf(0.7 * CamParams.BODY_H / minf(bh, 2500.0), CamParams.R_FLOOR, CamParams.R_FIGHT)
						_start_overlay("smash", -1, Vector3(float(_ef(ev, "x", 0.0)), float(_ef(ev, "y", 0.0)), float(_ef(ev, "z", 0.0))), r_fit, r_fit * 1.08, CamParams.OV_SMASH_DUR)
				if hv >= 0 and hv < 2 and not reduced_motion:
					var link: int = int(_ef(ev, "link", 1))
					_hit_t[hv] = 0.0
					_hit_amp[hv] = CamParams.HIT_PUSH if link <= 1 else CamParams.HIT_PUSH_LATER
					_hit_hold[hv] = CamParams.HIT_HOLD_FIRST if link <= 1 else CamParams.HIT_HOLD_LATER
					_aim[hv] = null
			"transform":
				# A transformation (I2b): the shot is a close-up on the face, the body, then a wide reveal over the sim's hold.
				var ta: int = int(_ef(ev, "actor", -1))
				var tdur: float = float(_ef(ev, "dur", 0.0))
				var tver: String = String(_ef(ev, "version", ""))
				if tver == "":
					tver = "full" if tdur >= 2.5 else ("short" if tdur >= CamParams.LIVE_STEP_MAX else "live")
				# SimPause (q10 plan) and Game Design's staging (moveset-rules.md 10.8): beats in ticks, full 60 / 30 / 90,
				# short 24 / 18 / 48, live 10 / 14 / 24. Full: a push in on the gather, one hard cut to a low wide angle on
				# the break, a hold on the pose and a pull back to frame both on the settle. Short: half the push, a snap
				# zoom out on the break (no cut), a straight pull back. Live: no shot; a 6-tick punch-in at the break.
				if tver == "live":
					if not reduced_motion:
						_punch_amp = CamParams.LIVE_PUNCH
						_punch_len = CamParams.LIVE_PUNCH_LEN
						_live_punch_at = time + float(CamParams.LIVE_PUNCH_AT) * DT
				elif ta >= 0 and ta < 2 and not fold_active:
					_push[ta] = -1.0   # the tier-up push is part of this shot
					# A shot already running on the other fighter (a launch chase) hands over with a cut: no ease between the two.
					_begin_solo("transform", ta, 3, CamParams.CINE_SLIVER, S, solo_kind != "" and solo_slot != ta)
					if solo_kind == "transform" and solo_slot == ta:
						_solo_dur = tdur
						_tf_ver = tver
						_tf_phase = "gather"
						_tf_g = 60 if tver == "full" else 24
						_tf_b = 30 if tver == "full" else 18
						_tf_s = 90 if tver == "full" else 48
			"pause_start":
				# A pausing set piece the sim runs (SimPause): the world change, the planet giving way, the time cap. The
				# transformation's shot comes from its own `transform` event. These get a slow pull-out of the shared view.
				var pk: String = String(_ef(ev, "kind", ""))
				if pk != "transform" and not reduced_motion:
					_wide_t = 0.0
					_wide_dur = maxf(float(_ef(ev, "dur", 0.0)), 0.5)
			"pause_end":
				if _wide_t >= 0.0 and _wide_t < _wide_dur:
					_wide_dur = _wide_t
			"finisher_start":
				# A finisher: the fighters are in contact and locked by the sim for `dur`; cut to the loser and dolly in.
				var ft: int = int(_ef(ev, "target", -1))
				_panel_request(S, "finisher", int(_ef(ev, "actor", -1)))
				if ft >= 0 and ft < 2 and not fold_active:
					_begin_solo("finisher", ft, 4, 0.0, S, true)
					if solo_kind == "finisher" and solo_slot == ft:
						_solo_dur = float(_ef(ev, "dur", 0.0))
			"region_broken":
				# A crippling moment: a quick cut to a close-up on the fighter who was broken.
				var ra: int = int(_ef(ev, "actor", -1))
				if ra >= 0 and ra < 2:
					_start_overlay("cripple", ra, Vector3.ZERO, CamParams.R_FIGHT, CamParams.R_FINISH, CamParams.OV_CRIPPLE_DUR)
					_panel_request(S, "crippling", ra)
			"cinematic_start":
				var kd: String = String(_ef(ev, "kind", ""))
				if kd == "transformation" or kd == "revision":
					_begin_solo("transform", int(_ef(ev, "actor", -1)), 3, CamParams.CINE_SLIVER)
					_solo_dur = float(_ef(ev, "dur", 0.0))
			"cinematic_end":
				if solo_kind == "transform":
					_end_solo(S)
			"fold_start":
				fold_active = true
				_fold = Vector3(float(_ef(ev, "x", 0.0)), float(_ef(ev, "y", 0.0)), float(_ef(ev, "r", 1.0)))
				_begin_solo_clear()
			"unfold":
				fold_active = false


## An event field from an FxEvent or a Dictionary.
static func _ef(ev, k: String, d):
	if ev is Dictionary:
		return ev.get(k, d)
	var v = ev.get(k)
	return d if v == null else v


## Each pane's shake from the tick's shake events {k, x} (Controls' shake pass, docs/controls/shake-pass.md): an event
## reaches a pane scaled by clamp(1 - d / 4000, 0.35, 1), d being the wrapped distance from the pane's view centre; with
## two panes the one farther from the event gets 35% of that. The amount decays as the fx consumer's does, 0.02 per
## second, and holds through a hit-stop freeze (the tick event's `frozen`).
func _update_shake(events: Array) -> void:
	var dt: float = DT
	var frozen: bool = false
	for ev in events:
		match String(_ef(ev, "type", "")):
			"shake":
				var k: float = float(_ef(ev, "k", 0.0))
				if time >= _dbl_start and time < _dbl_until:
					k *= 0.5   # the double hit: the main view keeps half its usual shake
				var x: float = float(_ef(ev, "x", _cur.cam_x[0]))
				var f: Array = [0.0, 0.0]
				for i in range(2):
					f[i] = clampf(1.0 - absf(SimWrap.sdx(_cur.cam_x[i], x)) / CamParams.SHAKE_FALLOFF, CamParams.SHAKE_FAR, 1.0)
				if sep > 0.5:
					var near: int = 0 if absf(SimWrap.sdx(_cur.cam_x[0], x)) <= absf(SimWrap.sdx(_cur.cam_x[1], x)) else 1
					f[1 - near] *= CamParams.SHAKE_FAR
				for i in range(2):
					_shk[i] = maxf(_shk[i], k * f[i])
			"tick":
				dt = float(_ef(ev, "dt", DT))
				frozen = bool(_ef(ev, "frozen", false))
	if not frozen:
		var d: float = pow(CamParams.SHAKE_DECAY, dt)
		_shk[0] *= d
		_shk[1] *= d


func _begin_solo_clear() -> void:
	solo_kind = ""
	solo_slot = -1
	solo_prio = 0
	solo_target = 0.0
	e_target = 0.0
	e_hold = false
	_slam_slot = -1


func _begin_solo(kind: String, slot: int, prio: int, sl: float, S: SimState = null, cut_in: bool = false) -> void:
	if slot < 0 or slot > 1 or fold_active:
		return
	if _pk_phase != "" and _pk_phase != "back" and (kind == "launch" or kind == "hold"):
		return   # the peak shot lets him go: no whip after him
	if solo_kind != "" and prio < solo_prio:
		return
	# A shot that takes the screen from another fighter's pane while that pane still holds it (a launch chase ending
	# has e_hold keeping its pane up for the ease back; a transformation then begins on the other fighter) hands over
	# with a cut: easing from one fighter's pane to the other's moved the divider 0.4 of the width in a tick.
	var handover: bool = not cut_in and S != null and e > 0.02 and e_slot >= 0 and e_slot != slot
	if handover:
		cut_in = true
	if cut_in and S != null and _cut_gate("intro" if kind == "intro" else "solo_cut_in") != "cut":
		if (kind == "launch" or kind == "hold") and sep < 0.5 and not handover:
			cut_in = false   # refused by the register: the launch's eased take-over below
		else:
			return   # refused, and no eased form (a hand-over from the other pane, a shot of its own): no shot
		if reduced_motion:
			_cut_fade = CamParams.REDUCED_CUT_FADE   # (the rig's value for SplitFrame.fade: nothing draws it, a cut is plain)
	solo_kind = kind
	solo_slot = slot
	solo_prio = prio
	solo_t = 0.0
	_tf_phase = ""
	_tf_ver = ""
	_tf_calm = false
	_tf_w = 0.0
	if not _pitch_in_move():
		_shot_pitch = 0.0   # an angle shot or the turn's way back eases its own angle out: no jump
	_tf_p0 = _shot_pitch
	solo_phase = "follow"
	_solo_dur = 0.0
	solo_target = 1.0
	e_target = 1.0
	e_slot = slot
	sliver = sl
	e_hold = false
	_slam_slot = -1
	_launch_anchor_x = 0.5
	_launch_anchor_y = 0.62
	# A launch out of the one view takes the screen at once, from where the fighter is in that view: the same zoom, the
	# same screen position, then it eases to the chase size and the trailing anchor. No ramp in which he can be lost.
	if cut_in and S != null:
		# A cut to the shot: the pane takes the screen at once, on the fighter, at the shot's first size.
		solo_w = 1.0
		e = 1.0
		_snap_focus(S, slot)
		_zo[slot] = _own_zoom_target(S, slot)
		_mark_cut("intro" if kind == "intro" else "solo_cut_in", true)
	elif (kind == "launch" or kind == "hold") and S != null and sep < 0.5:
		var lf = _F[slot]
		solo_w = 1.0
		var pi: int = slot if (_cur != null and _cur.shows(slot)) else 0
		if _cur != null and _cur.shows(pi):
			# From what is on the screen: the zoom of the pane that draws him and where he is in it (at any separation, pitch
			# and depth; the flat merged formula put him 0.2 of the width off at 49 degrees).
			_zo[slot] = _cur.cam_z[pi]
			var sp: Vector2 = _cur.screen_pos(pi, lf.x, lf.y + CamParams.CHEST, float(lf.z))
			_launch_anchor_x = clampf(sp.x / vw, 0.2, 0.8)
			_launch_anchor_y = clampf(sp.y / vh, 0.2, 0.85)
		else:
			_zo[slot] = _mz
			_launch_anchor_x = clampf(0.5 + SimWrap.sdx(_mx, lf.x) * _mz / vw, 0.2, 0.8)
			_launch_anchor_y = clampf(CamParams.PLANE_Y - (lf.y + CamParams.CHEST - _my) * _mz / vh, 0.2, 0.85)


## The shot's end: the layout the fighters need now, chosen at once (no dwell).
func _end_solo(S: SimState) -> void:
	var rm: float = _r_merge()
	if solo_kind == "":
		return
	var solo_kind_ended: String = solo_kind
	solo_kind = ""
	_tf_phase = ""
	_tf_ver = ""
	_tf_calm = false
	if not _pitch_in_move():
		_shot_pitch = 0.0   # an angle shot or the turn's way back eases its own angle out: no jump
	solo_prio = 0
	solo_phase = ""
	solo_target = 0.0
	if r_now >= rm:
		_set_split(false, "%s ended" % solo_kind_ended)
		e_hold = true
		e_target = 1.0
	else:
		if solo_w >= 0.99 and sep < 0.5:
			sep = 1.0
			e = maxf(e, 1.0)
		_set_split(true, "%s ended" % solo_kind_ended)
		e_hold = false
		e_target = 0.0
	_below_t = 0.0
	_above_t = 0.0
	_layout_age = 0.0
	_solo_decisions.append(time)


## throw-open: whether the send slot i has just had is the stick's throw along the ground (DirHorde.T_TW, set as the throw sends him).
func _is_throw(S: SimState, i: int) -> bool:
	var at: int = DirHorde._tg(_F[i], DirHorde.T_TW)
	return at != 0 and S.tick - (at - 1) <= CamParams.THROW_OPEN_FRESH


## ... and one too slow for LAUNCH_MIN_SPEED (a tier 2 thrower with little power) is a launch all the same, where a launch would have the split: with no launch
## rule at all he slid along the one view's edge to his stop.
func _throw_low(S: SimState, i: int) -> bool:
	return throw_open and not _horde and sep <= 0.0 and e <= 0.0 and swing_t < 0.0 and _F[1 - i].tier >= CamParams.THROW_FRAME_TIER and _is_throw(S, i) and _launch_mode(S, i) == "split"


## throw-open: the throw's send begins its count here; any other ends it.
func _throw_seen(S: SimState, i: int) -> void:
	_to_n = -1
	_ts_n = -1
	if not throw_open or _horde:
		return
	if sep > 0.0 or e > 0.0 or swing_t >= 0.0 or not _is_throw(S, i):
		return   # (the split open or still closing at the release: nothing can be set unseen, so that throw keeps today's picture)
	if _F[1 - i].tier >= CamParams.THROW_FRAME_TIER:
		if _ts_slot != i:
			_ts_w = 0.0
			_ts_u = 0.0
			_ts_x = 0.0
			_ts_lean = 0.0
		_ts_slot = i
		_ts_n = 0
	if _F[1 - i].tier >= CamParams.THROW_SHARE_TIER and _sh_slot >= 0 and i != _sh_slot:
		_sh_side = -1.0   # (set with one view on the screen, so nobody sees it change)
	if _F[1 - i].tier < CamParams.THROW_FRAME_TIER:
		return
	# the sides are the throw's: a pair that has only just passed each other still has the old ones (they wait for HYST_M0 between them, which today's later split
	# gives them), and the split would open with him on the wrong side and carry him round through the edge. In the one view nobody sees which half is whose, so
	# they change at once
	var way: int = (1 if _F[i].vx > 0.0 else -1) * (1 if i == 1 else -1)
	if sigma_shown != way:
		sigma_u = way
		sigma_shown = way
		_flip_age = 0.0
		theta = _theta_of(sigma_shown, phi)
	if _F[1 - i].tier >= CamParams.THROW_OPEN_TIER:
		_to_n = 0


func _update_solo(S: SimState) -> void:
	# Polling the sim for launches until Encounter's launch event exists (S2).
	for i in range(2):
		var f = _F[i]
		if f.state == "launched" and (_prev_state[i] != "launched" or _launch_evt[i]):
			var sp: float = sqrt(f.vx * f.vx + f.vy * f.vy)
			if (sp >= CamParams.LAUNCH_MIN_SPEED or _throw_low(S, i)) and not fold_active:
				var lmode: String = _launch_mode(S, i)
				if _tw_takes(S, i):
					lmode = "split"   # (throw-wide: the end of a struggle is its own move, whoever is thrown; no shot of him alone)
				if lmode == "hold":
					_launch_victim = i
				elif lmode == "split":
					chase_slot = i
					_chase_land_t = 0.0
					_throw_seen(S, i)
				elif solo_kind == "launch" and solo_slot == i:
					solo_phase = "follow"
					solo_t = 0.0
				elif solo_kind == "":
					_begin_solo("launch", i, 2, 0.0, S)
	_launch_evt = [false, false]
	if _rally_on and (_F[0].state == "launched" or _F[1].state == "launched"):
		_rally_last_t = time
	elif _rally_on and time - _rally_last_t > CamParams.RALLY_GAP:
		_rally_on = false   # no link came after the landing: the rally is over (its own end cue may come first)
	if _launch_victim >= 0 and _F[_launch_victim].state != "launched" and solo_kind != "hold" and solo_kind != "cut":
		_launch_victim = -1
	if _to_n >= 0:
		_to_n = _to_n + 1 if chase_slot >= 0 and _F[chase_slot].state == "launched" else -1
	if _ts_slot >= 0:
		_ts_n = _ts_n + 1 if _ts_n >= 0 and _F[_ts_slot].state == "launched" else -1
		var ts_in: bool = _ts_n >= CamParams.THROW_FRAME_AT
		_ts_w = move_toward(_ts_w, 1.0 if ts_in else 0.0, DT / (CamParams.THROW_FRAME_IN if ts_in else CamParams.THROW_FRAME_OUT))
		_ts_u = move_toward(_ts_u, 1.0 if _ts_n >= CamParams.THROW_FRAME_UP_AT else 0.0, DT / (CamParams.THROW_FRAME_IN if _ts_n >= 0 else CamParams.THROW_FRAME_OUT))
		_slide_steer()   # (reads the last frame, so before the lean moves on)
		# before he leaves the freeze his picture leans the way he is going, so his first dash begins from further inside it; then it lets go,
		# and eases out too when the throw ends early
		var lean: float = 0.0
		if _to_n >= 0:
			lean = CamParams.THROW_LEAN * vw * _smootherstep(float(_to_n) / CamParams.THROW_LEAN_IN) * (1.0 - _smootherstep((float(_to_n) - CamParams.THROW_LEAN_HOLD) / CamParams.THROW_LEAN_OUT))
		_ts_lean = move_toward(_ts_lean, lean, CamParams.THROW_LEAN_RATE * vw)
		if _ts_n < 0 and _ts_w <= 0.0 and _ts_u <= 0.0 and _ts_lean <= 0.0:
			_ts_slot = -1
	if chase_slot >= 0:
		if _F[chase_slot].state != "launched":
			_chase_land_t += DT
			if _chase_land_t > CamParams.LAND_HOLD:
				chase_slot = -1
		else:
			_chase_land_t = 0.0
	for ai in range(2):
		if _aim[ai] != null and _F[ai].state != "launched":
			_aim[ai] = null
	var xko: bool = S.stage != null and S.stage.cross   # 2v2, hits across fights: a KO can leave the match going on
	if S.game.ko != null and solo_kind != "ko" and solo_kind != "wreck" and not fold_active and not (xko and S.game.ko == _ko_shown):
		var loser: int = _ko_slot(S)
		_begin_solo("ko", loser, 4, 0.0)
		_ko_shown = S.game.ko
	if solo_kind == "ko" and S.game.ko != null and S.game.koT >= CamParams.WRECK_AT:
		if xko and not SimCore.ended(S):
			_end_solo(S)   # he's out and his team stands: after his close-up, back to the fight, which goes on
			var won_i: int = 1 - _ko_slot(S)
			_snap_focus(S, won_i)   # the winner's pane opens on him: he may be flying off already (a computer winner goes at once)
			_mp[won_i] = null
			var wf = _F[won_i]
			if wf.rush != null and _rt(wf.rush) != null:   # a rush moves him with no velocity: the pane's speed is the rush's, or the governor reads him as still
				_vsm[won_i] = absf(SimWrap.sdx(wf.x, _rt(wf.rush).x)) / maxf(float(wf.rush.end) - S.T, DT)
			_ac_won = won_i
			_zo[won_i] = _own_zoom_target(S, won_i)   # ... at his own size, not the close-up's
			if float(_vsm[won_i]) > CamParams.ACROSS_WIDE_SPEED:
				_zo[won_i] = minf(float(_zo[won_i]), CamParams.ACROSS_WIDE_R * vh_s / CamParams.BODY_H)   # ... or wide, if he's flying: the pane is hidden, so it opens wide
				_oz[won_i] = _zo[won_i]
				_ozs[won_i] = _zo[won_i]   # the zoom's own ease starts there too
				_ozv[won_i] = 0.0
			e_target = 1.0   # ... and the close-up's pane holds the screen two ticks more while the new layout settles behind it
			_ac_hold = 2
		else:
			# After the loser's close-up: the winner, small, with the match's damage round him.
			var winner: int = 1 - _ko_slot(S)
			_wreck_scan(S, winner)
			_begin_solo("wreck", winner, 4, 0.0, S, not reduced_motion)
	elif xko and S.game.ko != null and S.game.ko == _ko_shown and solo_kind != "wreck" and not fold_active and SimCore.ended(S):
		# The match ended in the other fight: the final shot is this fight's winner, small, with the damage round him.
		var won: int = 1 - _ko_slot(S)
		_wreck_scan(S, won)
		_begin_solo("wreck", won, 4, 0.0, S, not reduced_motion)
	if (solo_kind == "ko" or solo_kind == "wreck") and S.game.ko == null:
		_end_solo(S)
	if S.game.ko == null:
		_ko_shown = null
	if xko:
		_across_tick(S)
	if solo_kind == "":
		return
	solo_t += DT
	var f = _F[solo_slot]
	match solo_kind:
		"launch":
			if solo_phase == "follow":
				if f.state != "launched" or _journey_end_evt[solo_slot]:
					# The motion setting holds the frame through the flight and cuts to where he lands: a cut (it moved the picture up to
					# 5.6 widths with no cut named, so nothing asked the register: cut_register_check), so it asks. Refused, the frame holds
					# (the setting has no move) and asks again when the register has room.
					if not reduced_motion or _cut_gate("motion_setting", _pane_area(solo_slot)) == "cut":
						solo_phase = "land"
						_land_t = 0.0
						if reduced_motion:
							_snap_focus(S, solo_slot)
							_mark_cut("motion_setting", true)
				elif solo_t >= CamParams.MAX_FOLLOW:
					_end_solo(S)
			elif solo_phase == "land":
				_land_t += DT
				if f.state == "launched":
					solo_phase = "follow"
					solo_t = 0.0
				elif _land_t >= CamParams.LAND_HOLD and f.slide <= 0.0 and not _lh_catching(S, solo_slot) and not (_rally_on and solo_slot == _rally_body):
					_end_solo(S)   # (a live rally holds its shot from link to link: the next send is followed from where he lies)
		"hold":
			# On the attacker until the impact (a building hit, or the landing, or the cap), then the cut to the victim.
			var v: int = _launch_victim
			if v < 0 or _impact_evt[v] or _F[v].state != "launched" or solo_t >= CamParams.HOLD_MAX:
				if v >= 0 and _cut_gate("hold_to_victim") == "cut":
					_start_cut(S, v)
				else:
					_end_solo(S)   # (refused by the register: the hold ends, and the layout eases back to the victim's pane)
		"cut":
			if solo_t >= CamParams.CUT_SHOT:
				_launch_victim = -1
				_end_solo(S)
		"transform":
			_transform_beats(S)
			if solo_kind == "transform" and _solo_dur > 0.0 and solo_t >= _solo_dur + 0.05:
				_end_solo(S)
		"finisher":
			if _solo_dur > 0.0 and solo_t >= _solo_dur + 0.05:
				_end_solo(S)
		"ko", "wreck":
			pass


## A body that met a building with the projectile meeting on (SimMeet.meet's building_hit: actor the body, text how it went,
## spd its speed, n its run of throughs). A fighter who goes through it, is held in its face or bounces off it has had the
## impact a launch's shots wait for, and the lead toward the building he was aimed at is over; a glance or a stop is no impact. The push is the
## brunt's, by how hard; never in a Pile-On (there a partner's hit would move your picture) nor with Reduce motion, and no cut of its own.
func _meet_hit(ev) -> void:
	var b: int = int(_ef(ev, "actor", -1))
	var how: String = String(_ef(ev, "text", ""))
	if b < 0 or b > 1 or (how != "through" and how != "embed" and how != "bounce"):
		return
	_impact_evt[b] = true
	_bld_evt_t[b] = time
	_aim[b] = null
	if reduced_motion or _horde:
		return
	var first: bool = how != "through" or int(_ef(ev, "n", 1)) <= 1
	_hit_t[b] = 0.0
	_hit_amp[b] = (CamParams.HIT_PUSH if first else CamParams.HIT_PUSH_LATER) * clampf(float(_ef(ev, "spd", 0.0)) / CamParams.MEET_PUSH_SPD, 0.3, 1.0)
	_hit_hold[b] = clampf(float(_ef(ev, "dur", 0.0)), CamParams.HIT_HOLD_LATER, CamParams.HIT_HOLD_FIRST)   # (dur: how long he is held in the face)


## The KO'd body's pane slot, from the list (0 for the first body, 1 otherwise: the same answer as before, without naming two fighters).
func _ko_slot(S: SimState) -> int:
	return 0 if _F.find(S.game.ko) == 0 else 1


## 2v2 with hits across fights: the standing winner of a finished fight (his fight keeps its KO until the rejoin) has his
## focus across. Once his fight's KO close-up has handed back (no solo, the layout's ease done), his pane takes the screen:
## the KO'd body is out of the match and isn't framed. His framing leads toward his focus across, eased in over FOCUS_EASE.
## The rejoin ends it (the KO is cleared; the layout eases back); the match's end takes it to the wreck.
func _across_tick(S: SimState) -> void:
	if _ac_hold > 0:
		_ac_hold -= 1
		if _ac_hold == 0:
			e_target = 0.0
	var won: int = -1
	if S.game.ko != null and not SimCore.ended(S):
		for k in range(2):
			if _F[k] != S.game.ko and not bool(_F[k].get("out")):
				won = k
	_ac_won = won
	if solo_kind == "across" and (won < 0 or solo_slot != won):
		_end_solo(S)
	if won >= 0 and solo_kind == "" and e < 0.02 and S.game.ko == _ko_shown and not fold_active and not intro_active:
		_begin_solo("across", won, 1, 0.0, S)
		if solo_kind == "across":
			var an: Vector2 = _anchors[won]   # from where he is in his pane: nothing jumps as the pane takes the screen
			_launch_anchor_x = clampf(an.x / vw, 0.2, 0.8)
			_launch_anchor_y = clampf(an.y / vh, 0.2, 0.85)
	# The lead's target: toward him, falling away as he closes (he's in the picture then, and a target that passes him
	# doesn't flip the frame); the lead eases at one whole lead a FOCUS_EASE, so a turn round goes through the middle.
	var to: float = 0.0
	if solo_kind == "across":
		var D = DirOutside.focusAcross(S, _F[solo_slot], SimConst.W * 0.5)
		if D != null:
			var dx: float = SimWrap.sdx(_F[solo_slot].x, D.x)
			to = signf(dx) * smoothstep(CamParams.ACROSS_NEAR, CamParams.ACROSS_NEAR * 10.0, absf(dx))
	_ac_w = move_toward(_ac_w, to, DT / CamParams.FOCUS_EASE)


## A KO the shots in hand give way to: any, but in a 2v2 with hits across fights only the match's last. A finished fight's
## winner there can still be sent flying from the other fight.
func _ko_ends(S: SimState) -> bool:
	if S.game.ko == null:
		return false
	if S.stage != null and S.stage.cross:
		return SimCore.ended(S)
	return true


## A panel cut-in (Orb's pick B): a slanted close-up strip over the live view, drawn by the compositor from an inset
## pane. The main view is untouched: no cut, nothing pauses. The peaks (a signature's fire beat, a finisher, a crippling
## blow, the KO) always play; the hits the player earned (a clash won, a riposte that launches, a ping-pong's ender) share
## one panel per PANEL_EARNED_GAP seconds. A stronger panel replaces a running weaker one; an equal or weaker one is
## dropped. `slot` is whose close-up it is: the attacker for a signature, a finisher and an earned hit, the broken
## fighter for a crippling blow, the winner for the KO (the main view is on the loser then).
## strip-waits: the struggle has ended, so its strip waits. The flight is over when the thrown one is no longer launched: down, caught, or in the next exchange;
## then the strip asked for meanwhile comes, once. Longer than STW_MOST, and it doesn't come; a knockout's comes all the same, by STW_KO.
func _stw_tick(S: SimState, events: Array) -> void:
	for ev in events:
		if String(_ef(ev, "type", "")) == "cue" and String(_ef(ev, "kind", "")) == "beam_end":
			_stw = {"n": 0, "who": -1, "want": []}
			return
	if _stw.is_empty():
		return
	_stw.n += 1
	var over: bool = false
	if int(_stw.who) < 0:
		for i in range(2):
			if S.fighters[i].state == "launched":
				_stw.who = i
				break
		over = int(_stw.who) < 0 and int(_stw.n) >= CamParams.STW_START
	else:
		var f = S.fighters[_stw.who]
		over = f.state != "launched"
	var want: Array = _stw.want
	if int(_stw.n) > CamParams.STW_MOST and not want.is_empty() and want[0] != "ko":
		_stw_say(S, want[0], want[1], "the flight took too long: it doesn't come")
		_stw.want = []
		want = []
	if over or int(_stw.n) >= CamParams.STW_KO:
		_stw = {}
		if not want.is_empty():
			_panel_request(S, want[0], want[1], true)


func _stw_say(S: SimState, kind: String, slot: int, what: String) -> void:
	if stw_tell:
		stw_said.append([S.tick, kind, slot, what])


## late: asked for by a struggle and kept until now (strip-waits).
func _panel_request(S: SimState, kind: String, slot: int, late: bool = false) -> void:
	if stw_tell:
		var why: String = "" if panel_mode != "off" else "strips are off"
		why = why if _pk_phase == "" else "the peak shot is on"
		why = why if slot >= 0 and slot <= 1 else "no fighter's own"
		why = why if not fold_active else "the fold is on"
		why = why if solo_kind != "transform" else "a transformation"
		why = why if not intro_active else "the intro"
		why = why if _sw_ticks < CamParams.SWING_SHOT_TICKS else "the swing's shot is on"
		why = why if not (flash_reduced and panel_flash_off.has(kind)) else "not with Reduce flashing"
		if why == "" and not late and kind == "signature" and slot >= 0 and slot <= 1 and (bool(_sig_done[slot]) or time - float(_sig_attack_t[slot]) > CamParams.SIG_WINDOW):
			why = "that signature has had its strip" if bool(_sig_done[slot]) else "that signature was asked for too long ago"
		if why != "":
			_stw_say(S, kind, slot, why)
	_pc_big_t = time   # a strip-worthy moment (a signature, a clash, a riposte) is a peak, whether or not its strip is drawn
	if panel_mode == "off" or _pk_phase != "" or slot < 0 or slot > 1 or fold_active or solo_kind == "transform" or intro_active or _sw_ticks >= CamParams.SWING_SHOT_TICKS:
		return
	if flash_reduced and panel_flash_off.has(kind):
		return
	var k: Dictionary = CamParams.PANEL_KINDS[kind]
	if kind == "signature" and not late:
		# One panel for each signature asked for, from whichever of the fire beat's cue, the outcome event and the new
		# beam comes first, within SIG_WINDOW of the request.
		if bool(_sig_done[slot]) or time - float(_sig_attack_t[slot]) > CamParams.SIG_WINDOW:
			return
		_sig_done[slot] = true
	if strip_waits and not _stw.is_empty() and (kind == "ko" or int(_stw.n) <= CamParams.STW_MOST):
		if (_stw.want as Array).is_empty() or int(k["prio"]) > int(CamParams.PANEL_KINDS[_stw.want[0]]["prio"]):
			_stw.want = [kind, slot]
		_stw_say(S, kind, slot, "waits for the flight's end")
		return
	if bool(k["earned"]) and time - _pn_earned_t < CamParams.PANEL_EARNED_GAP:
		_stw_say(S, kind, slot, "too soon after another earned one")
		panels_dropped += 1
		return
	if not _pn.is_empty() and String(_pn["kind"]) == "partner":
		_pn = {}   # (the partner inset: your own strip comes first; it shuts at once, as the strip's replace does)
	var held: bool = _lc_on() and not bool(k["earned"]) and not _pn.is_empty() and float(_pn["t"]) >= float(CamParams.PANEL_KINDS[String(_pn["kind"])]["dur"])
	if not _pn.is_empty() and int(k["prio"]) <= int(_pn["prio"]) and not held:   # (reduced-layout-calm: a peak replaces a strip only held open)
		_stw_say(S, kind, slot, "a strip as strong is open")
		panels_dropped += 1
		return
	if _lc_on() and bool(k["earned"]) and time - _lc_last_t < CamParams.LAYOUT_GAP_REDUCED:
		_stw_say(S, kind, slot, "within a second of a layout change")
		panels_dropped += 1   # reduced-layout-calm: an earned strip not within a second of the last layout change (the peaks always play)
		layout_calm_holds += 1
		return
	var band: int = _panel_band(S)
	if band < 0:
		_stw_say(S, kind, slot, "no band free of the fighters")
		panels_dropped += 1
		return
	_pn = {"kind": kind, "slot": slot, "prio": int(k["prio"]), "dur": float(k["dur"]), "t": 0.0, "band": band}
	if _lc_on() and float(_pn["dur"]) < CamParams.LAYOUT_GAP_REDUCED + CamParams.PANEL_CLOSE_REDUCED:
		_pn["dur"] = CamParams.LAYOUT_GAP_REDUCED + CamParams.PANEL_CLOSE_REDUCED   # reduced-layout-calm: open a second before it closes
		layout_calm_holds += 1
	if bool(k["earned"]):
		_pn_earned_t = time
	panels += 1
	_stw_say(S, kind, slot, "OPENS")
	panel_log.append([time, kind, slot])


## The partner inset (Game Design's rulings-2026-12-20 §8; docs/camera/partner-inset-plan.md): in a network match (net_seat), the partner's big
## moments in the strip, as its `partner` kind. Each moment is a row of the table (CamParams.PINSET_*): stakes (always), awesome (3 or more),
## show-off (1 or 2); the waits between them; held back while the moment is in your picture, while you are in your own big moment, or with no
## band free of your fight; held as long as its row says, and ended early by the same three. Online and on LAN the moments are the host's
## confirmed records (net_moments); off the network the inset never opens (local split play shows the partner's half). Reads the sim, never writes it.
func _pi_tick(S: SimState, events: Array) -> void:
	inset_cues.clear()
	if not partner_inset or net_seat < 0 or net_seat > 1 or not _horde or inset_mode == "off":
		return
	var me = S.fighters[net_seat]
	var p: int = 1 - net_seat
	if p >= S.fighters.size() or S.fighters[p].out:
		return
	var P = S.fighters[p]
	# the running inset: held, or ended early
	if not _pn.is_empty() and String(_pn["kind"]) == "partner":
		var t: float = float(_pn["t"])
		var close: float = CamParams.PANEL_CLOSE_REDUCED if flash_reduced else CamParams.PANEL_CLOSE
		var why: String = "busy" if _pi_busy(S, me) else ("seen" if _pi_seen(S, P, _pn["point"]) else ("band" if _pi_band_taken(S, me, int(_pn["band"]), int(_pn["side"])) else ""))
		var stop: bool = why != ""
		if stop and not _pn.has("why"):
			_pn["why"] = why
		if _pi_cond != "" and t >= CamParams.PINSET_STAKES_MIN and not _pi_holds(S, P, _pi_cond):
			stop = true
		if stop and not bool(_pn.get("closing", false)):
			_pn["closing"] = true   # (ended: it shuts by the wipe from here, and nothing holds it open again)
			_pn["dur"] = minf(float(_pn["dur"]), t + close)
		elif _pi_cond != "" and not bool(_pn.get("closing", false)) and _pi_holds(S, P, _pi_cond) and t + close < CamParams.PINSET_STAKES_MAX:
			_pn["dur"] = maxf(float(_pn["dur"]), minf(t + close + DT, CamParams.PINSET_STAKES_MAX))   # (stakes: as long as it lasts)
		if _pi_band_taken(S, me, int(_pn["band"]), int(_pn["side"]), false, 2.0 * DT, 0.0):
			_pn = {}   # (the last resort: a fighter of your fight would be under it within two ticks, its wipe or not: it goes at once, hard-edged, as the strip's replace does; never over a fighter, §8)
			inset_cuts += 1
			return
	# an inset that passed last tick opens now, if it still passes on the frame drawn since (the moment's own tick): never on a moment that
	# came into your picture, nor onto a band a fighter just entered
	if not _pi_pend.is_empty():
		var pd: Dictionary = _pi_pend
		_pi_pend = {}
		var pb: Array = pd["best"]
		if (_pn.is_empty() or bool(pd["running"])) and not _pi_busy(S, me) and not _pi_seen(S, P, pb[3]) and not _pi_band_taken(S, me, int(pd["band"]), int(pd["side"]), true):
			_pi_open(pb, String(pd["kind"]), int(pd["band"]), int(pd["side"]), bool(pd["running"]), p)
		elif String(pd["kind"]) == "stakes":
			_pi_wait_for(pb)
	# this tick's moments of the partner's: [row, kind, score, point, body]
	var got: Array = _pi_read(S, P, p, events)
	for g in got:   # (every stakes moment's cue and caption, inset or not, unless it's in your own picture: §8, UI's and Audio's)
		if String(g[1]) == "stakes" and not _pi_seen(S, P, g[3]):
			inset_cues.append(["stakes", p])
	if not _pi_wait.is_empty():
		if time > float(_pi_wait["until"]):
			_pi_wait = {}
		else:
			got.append([_pi_wait["row"], "stakes", 9, _pi_wait["point"], P])
	var best: Array = []
	for g in got:
		if best.is_empty() or int(g[2]) > int(best[2]):
			best = g
	if best.is_empty():
		return
	var kind: String = String(best[1])
	if (inset_mode == "stakes" and kind != "stakes") or (inset_mode == "big" and kind == "show-off"):
		return
	# a higher row within half a second replaces the running one (the same inset: its open is not replayed)
	var running: bool = not _pn.is_empty() and String(_pn["kind"]) == "partner"
	if running:
		if int(best[2]) <= int(_pn["score"]) or float(_pn["t"]) > CamParams.PINSET_PICK or bool(_pn.get("closing", false)):
			return
	elif not _pn.is_empty():
		if kind == "stakes":
			_pi_wait_for(best)
		return   # (your own strip is open: your moment)
	if not running and not _pi_waits_ok(kind):
		return
	if _pi_busy(S, me):
		if kind == "stakes":
			_pi_wait_for(best)
		return
	if _pi_seen(S, P, best[3]):
		return
	var side: int = 1 if SimWrap.sdx(float(me.x), float(P.x)) >= 0.0 else -1
	var band: int = -1
	for b in [0, 1]:
		if b == 0 and not _top_band_fits():
			continue
		if not _pi_band_taken(S, me, b, side, true):
			band = b
			break
	if band < 0:
		if kind == "stakes":
			_pi_wait_for(best)
		return
	if not _pi_pend.is_empty() and int(_pi_pend["best"][2]) >= int(best[2]):
		return
	_pi_pend = {"best": best, "kind": kind, "band": band, "side": side, "running": running}   # (it opens next tick, once the frame drawn now agrees)


func _pi_open(best: Array, kind: String, band: int, side: int, running: bool, p: int) -> void:
	var dur: float = CamParams.PINSET_SHOWOFF if kind == "show-off" else (CamParams.PINSET_AWESOME if kind == "awesome" else (CamParams.PINSET_KO if String(best[0]) == "ko" else CamParams.PINSET_STAKES_MIN))
	_pn = {"kind": "partner", "slot": p, "prio": 0, "dur": dur, "t": float(_pn["t"]) if running else 0.0, "band": band, "side": side, "body": best[4],
		"point": best[3], "moment": kind, "partner": p, "score": int(best[2]), "row": String(best[0])}
	_pi_cond = String(best[0]) if kind == "stakes" and String(best[0]) != "ko" else ""
	_pi_wait = {}
	if not running:
		_pi_last[kind] = time
		if kind != "stakes":
			_pi_last["any"] = time
		if kind == "awesome":
			inset_cues.append(["awesome", p])   # (an awesome moment's cue only when its inset opens)
		inset_log.append([time, kind, String(best[0]), int(best[2])])


## The partner's moments this tick, from the confirmed records online and on LAN (net_moments), else this tick's events and state.
func _pi_read(S: SimState, P, p: int, events: Array) -> Array:
	var out: Array = []
	var cues: Array = []
	if not net_moments.is_empty():
		for rec in net_moments:
			for c in rec.get("cues", []):
				cues.append(c)
	else:
		cues = events
	var at = null   # (a row about the partner themself: its point is where they are, read when it's asked; a struggle has its own point)
	for ev in cues:
		var ty: String = String(_ef(ev, "type", ""))
		var kd: String = String(_ef(ev, "kind", ""))
		var actor: int = int(_ef(ev, "actor", -1))
		if ty == "cue" and kd == "horde_down" and actor == p:
			out.append(["ko", "stakes", 9, at, P])
		elif ty == "tier_up" and actor == p:
			out.append(["transform", "awesome", CamParams.PINSET_SCORE_TRANSFORM, at, P])
		elif ty == "cue" and kd == "horde_wind" and String(_ef(ev, "text", "")) == String(P.keys) and float(P.hp) < CamParams.PINSET_LOW * float(P.maxhp):
			out.append(["low", "stakes", 9, at, P])
		elif ty == "cue" and kd == "horde_slam" and int(_ef(ev, "attacker", -1)) == p and actor >= 0 and actor < S.fighters.size():
			var B = S.fighters[actor]
			var sends: int = int(B.jug.sends) if B.jug != null else 0
			if sends >= CamParams.PINSET_JUGGLE_SENDS:
				out.append(["slam_juggle", "awesome", CamParams.PINSET_SCORE_SLAM_JUGGLE, at, P])
			else:
				out.append(["slam", "show-off", CamParams.PINSET_SCORE_SLAM, at, P])
	# state: the partner's last stand begins, and a beam struggle of theirs begins
	var st: int = DirHorde.stage(P)
	if st >= 3 and int(_pi_stage[p]) < 3:
		out.append(["last_stand", "stakes", 9, at, P])
	_pi_stage[p] = st
	var cl = S.game.clash
	var in_clash: bool = cl != null and (cl.A == P or cl.D == P)
	if in_clash and not _pi_clash:
		var mx: float = float(P.x)
		if cl.A != null and cl.D != null and float(cl.mid) >= 0.0:
			mx = SimWrap.wrap(float(cl.A.x) + SimWrap.sdx(float(cl.A.x), float(cl.D.x)) * float(cl.mid))
		out.append(["clash", "stakes", 9, Vector2(mx, float(P.y)), P])
	_pi_clash = in_clash
	return out


## Whether a stakes row still holds: the struggle, the last stand, the partner low with a blow winding up at them.
func _pi_holds(S: SimState, P, row: String) -> bool:
	match row:
		"clash":
			return S.game.clash != null and (S.game.clash.A == P or S.game.clash.D == P)
		"last_stand":
			return DirHorde.stage(P) >= 3 and not P.out
		"low":
			return float(P.hp) < CamParams.PINSET_LOW * float(P.maxhp) and not P.out
	return false


func _pi_wait_for(best: Array) -> void:
	if _pi_wait.is_empty():
		_pi_wait = {"row": best[0], "point": best[3], "until": time + CamParams.PINSET_STAKES_WAIT}


## The waits: stakes 6 s apart (ignoring every other wait); awesome 20 s after an awesome; show-off 10 s after a show-off or awesome; any two
## non-stakes 4 s apart.
func _pi_waits_ok(kind: String) -> bool:
	var last = func(k: String) -> float: return float(_pi_last.get(k, -1.0e9))
	if kind == "stakes":
		return time - last.call("stakes") >= CamParams.PINSET_GAP_STAKES
	if time - last.call("any") < CamParams.PINSET_GAP_ANY:
		return false
	if kind == "awesome":
		return time - last.call("awesome") >= CamParams.PINSET_GAP_AWESOME
	return time - maxf(last.call("show-off"), last.call("awesome")) >= CamParams.PINSET_GAP_SHOWOFF


## You're in your own big moment: your beam struggle, a cinematic, your last stand, or your own strip open.
func _pi_busy(S: SimState, me) -> bool:
	var cl = S.game.clash
	if cl != null and (cl.A == me or cl.D == me):
		return true
	if solo_kind != "" or _pk_mix > 0.0 or intro_active or fold_active:
		return true
	if DirHorde.stage(me) >= 3:
		return true
	return not _pn.is_empty() and String(_pn["kind"]) != "partner"


## The moment is in your picture: the partner and its point both on your screen.
func _pi_seen(S: SimState, P, point) -> bool:
	if _cur == null:
		return false
	var q: Vector2 = Vector2(float(P.x), float(P.y)) if point == null else point
	var near := Rect2(Vector2.ZERO, Vector2(vw, vh)).grow(CamParams.PINSET_SEEN_EDGE * vw)   # (coming onto your screen counts as in it)
	for pane in range(2):
		if not _cur.shows(pane):
			continue
		for ahead in [0.0, CamParams.PINSET_SEEN_AHEAD]:
			var dx: float = float(P.vx) * ahead
			var dy: float = float(P.vy) * ahead
			if near.has_point(DrawnPlace.at(_cur, pane, SimWrap.wrap(float(P.x) + dx), float(P.y) + dy, float(P.z), CamParams.CHEST)) and near.has_point(DrawnPlace.at(_cur, pane, SimWrap.wrap(q.x + dx), q.y + dy, float(P.z), CamParams.CHEST)):
				return true
	return false


## The strip's rect for the partner: its band, at the end nearer the partner (side 1 the right).
func _pi_rect(band: int, side: int) -> Rect2:
	var r: Rect2 = _panel_rect(band)
	var m: float = CamParams.PINSET_EDGE * vw
	r.position.x = (vw - r.size.x - m) if side > 0 else m
	return r


## A fighter of your fight in the band: you, your enemy (any pack body within your lunge's reach) on your screen, head to feet.
func _pi_band_taken(S: SimState, me, band: int, side: int, ahead_open: bool = false, ahead_now: float = -1.0, clear: float = -1.0) -> bool:
	if _cur == null:
		return false
	var r: Rect2 = _pi_rect(band, side).grow((CamParams.PINSET_CLEAR if clear < 0.0 else clear) * vh)
	var reach: float = DirHorde.lungeReach(S)
	var la: float = maxf(CamParams.PINSET_SHUT_AHEAD, (CamParams.PANEL_CLOSE_REDUCED if flash_reduced else CamParams.PANEL_CLOSE) + 2.0 * DT)   # (and where each will be soon: it starts shutting before one gets there)
	if ahead_open:
		la = CamParams.PINSET_OPEN_AHEAD
	if ahead_now >= 0.0:
		la = ahead_now   # (to open: clear for this long ahead, so it never opens only to shut at once)
	for k in range(S.fighters.size()):
		var f = S.fighters[k]
		if f.out or (k < SimHorde.seats and k != net_seat):
			continue
		if k >= SimHorde.seats and DirBands.dist(me, f) > reach:
			continue
		for pane in range(2):
			if not _cur.shows(pane):
				continue
			for ahead in [0.0, la]:
				var fx: float = SimWrap.wrap(float(f.x) + float(f.vx) * ahead)
				var fy: float = float(f.y) + float(f.vy) * ahead
				var feet: Vector2 = _cur.screen_pos(pane, fx, fy, float(f.z))
				var head: Vector2 = _cur.screen_pos(pane, fx, fy + CamParams.BODY_H, float(f.z))
				var fh: float = absf(feet.y - head.y)
				if Rect2(feet.x - fh * 0.4, minf(head.y, feet.y), fh * 0.8, fh).intersects(r):
					return true
	return false


func _update_panel(S: SimState) -> void:
	# A signature's fire beat is a new beam in the state (the beam_outcome event only exists in the dynamic profile).
	var live: Dictionary = {}
	for b in S.beams:
		var id: int = b.get_instance_id()
		live[id] = true
		if not _beams_seen.has(id):
			if time - _derived_beams_t > DT * 1.5:   # not a beam the swat or the split just made
				_panel_request(S, "signature", _F.find(b.A))
	_beams_seen = live
	if _pn.is_empty():
		return
	_pn["t"] = float(_pn["t"]) + DT
	if float(_pn["t"]) >= float(_pn["dur"]):
		_pn = {}
		_lc_last_t = time   # (reduced-layout-calm: a strip's close is a layout change)


func _panel_rect(band: int) -> Rect2:
	var pw: float = vw * CamParams.PANEL_W
	var ph: float = vh * CamParams.PANEL_H
	var wb: float = pw + ph * CamParams.PANEL_SLANT
	var y0: float = maxf(vh * CamParams.PANEL_TOP_Y, panel_floor) if band == 0 else vh * CamParams.PANEL_BOTTOM_Y
	return Rect2((vw - wb) * 0.5, y0, wb, ph)


## The top band holds the strip only where UI's HUD leaves it the whole band (the plates, the toll chip and the pause
## button end above it); on phones and small windows they reach into it and the bottom band is the usual one.
func _top_band_fits() -> bool:
	return maxf(vh * CamParams.PANEL_TOP_Y, panel_floor) + vh * CamParams.PANEL_H <= vh * (CamParams.PANEL_TOP_Y + CamParams.PANEL_H) + 0.5


## The band the strip takes: the top one, or the bottom one when a fighter is in the top one; -1 when both are taken.
## Judged on the last frame's screen positions of both fighters (head to feet, a little wider than the body).
func _panel_band(S: SimState) -> int:
	if _cur == null:
		return 0
	for band in [0, 1]:
		if band == 0 and not _top_band_fits():
			continue
		var r: Rect2 = _panel_rect(band).grow(8.0)
		var free: bool = true
		for k in range(2):
			var f = _F[k]
			var pi: int = k if _cur.shows(k) else 0
			var feet: Vector2 = _cur.screen_pos(pi, f.x, f.y, float(f.z))
			var head: Vector2 = _cur.screen_pos(pi, f.x, f.y + CamParams.BODY_H, float(f.z))
			var fh: float = absf(feet.y - head.y)
			if Rect2(feet.x - fh * 0.4, minf(head.y, feet.y), fh * 0.8, fh).intersects(r):
				free = false
		if free:
			return band
	return -1


## The panel in the frame: where the strip is and the inset's camera, in the inset viewport's own pixels. The camera
## frames the subject's upper body, with room to look into.
func _panel_frame(S: SimState) -> Dictionary:
	if _pn.is_empty():
		return {}
	var still: bool = reduced_motion or panel_mode == "still"
	var t: float = float(_pn["t"])
	var dur: float = float(_pn["dur"])
	var open: float = 1.0
	if not still:
		var t_open: float = CamParams.PANEL_OPEN_REDUCED if flash_reduced else CamParams.PANEL_OPEN   # under Reduce flashing the wipe takes 0.3 s: an area step eased
		var t_close: float = CamParams.PANEL_CLOSE_REDUCED if flash_reduced else CamParams.PANEL_CLOSE
		open = smoothstep(0.0, t_open, t) * (1.0 - smoothstep(dur - t_close, dur, t))
	var slot: int = int(_pn["slot"])
	var rect: Rect2 = _panel_rect(int(_pn["band"]))
	if _pn.has("side"):
		rect = _pi_rect(int(_pn["band"]), int(_pn["side"]))
	var ph: float = rect.size.y
	var f = _pn["body"] if _pn.has("body") else _F[slot]
	var z: float = CamParams.PANEL_FILL * ph / CamParams.PANEL_BODY
	if not still:
		z *= 1.0 + CamParams.PANEL_PUSH * clampf(t / dur, 0.0, 1.0)
	var w: float = -float(f.z)
	if absf(w) > 1.0:
		var den: float = 1.0 / z - w / (CamParams.K_FACTOR * ph)
		if den > 1e-6:
			z = 1.0 / den
	var fx: float = 0.40 if f.face >= 0.0 else 0.60   # room in front of him
	if String(_pn["kind"]) == "double" and _pn.has("cx"):
		# the pair at the contact: both bodies across the strip, at the point where the blows land, a small push of its own
		var zp: float = minf(CamParams.PANEL_FILL * ph / CamParams.PANEL_BODY, 0.92 * rect.size.x / maxf(float(_pn["pw"]), 1.0))
		if not still:
			zp *= 1.0 + CamParams.DOUBLE_PANEL_PUSH * clampf(t / dur, 0.0, 1.0)
		return {
			"kind": "double", "slot": slot, "open": open, "still": still, "band": int(_pn["band"]),
			"rect": rect, "slant": (1.0 if slot == 0 else -1.0) * ph * CamParams.PANEL_SLANT,
			"size": Vector2i(int(ceil(rect.size.x)), int(ceil(ph))),
			"cam_x": SimWrap.wrap(float(_pn["cx"])),
			"cam_y": clampf((float(_pn["cy"]) + CamParams.PANEL_FOCUS) - (ph * CamParams.PLANE_Y - ph * 0.5) / zp, CamParams.CAM_Y_MIN, SimConst.CEILING - CamParams.CAM_Y_TOP),
			"cam_z": zp,
		}
	if String(_pn["kind"]) == "partner":
		still = still or flash_reduced   # (the partner inset under Reduce flashing: a still, §8)
	return {
		"kind": _pn["kind"], "slot": slot, "open": open, "still": still, "band": int(_pn["band"]),
		"moment": String(_pn.get("moment", "")), "partner_slot": int(_pn.get("partner", -1)), "end": int(_pn.get("side", 0)), "up_hold": false,
		"rect": rect, "slant": (1.0 if slot == 0 else -1.0) * ph * CamParams.PANEL_SLANT,
		"size": Vector2i(int(ceil(rect.size.x)), int(ceil(ph))),
		"cam_x": SimWrap.wrap(f.x - (fx - 0.5) * rect.size.x / z),
		"cam_y": clampf((f.y + CamParams.PANEL_FOCUS) - (ph * CamParams.PLANE_Y - ph * 0.5) / z, CamParams.CAM_Y_MIN, SimConst.CEILING - CamParams.CAM_Y_TOP),
		"cam_z": z,
	}


## How far along the view a thing at strip x (depth z) is from x_from: the strip's own distance, or through the sim's frame in a swing.
func _place_dx(S: SimState, x_from: float, thing, x: float, z: float = 0.0) -> float:
	if _pl.is_empty():
		return SimWrap.sdx(x_from, x)
	return CamPlaces.place(S, _pl, x_from, thing, x, z).x


## Which side of the winner holds more wreckage: the craters (area times depth, a signature's double), the buildings
## lost (their face area, scaled by how much is gone) and the knockback trenches, inside the part of the screen that side
## will have, nearer counting more. Sets wreck_dir (+1 right, -1 left, 0 when little is in view) and wreck_score.
func _wreck_scan(S: SimState, w: int) -> void:
	var wf = _F[w]
	var zf: float = CamParams.R_WRECK * _m() * vh_s / CamParams.BODY_H
	var reach: float = CamParams.WRECK_REACH * vw / maxf(zf, 0.01)
	var side: Array = [0.0, 0.0]   # [left, right]
	for c in S.craters:
		var d: float = _place_dx(S, wf.x, c, c.x)
		if absf(d) > reach + c.r:
			continue
		var wt: float = c.r * c.depth * (1.0 + c.special) * (1.0 - 0.5 * minf(1.0, absf(d) / reach))
		side[1 if d >= 0.0 else 0] += wt
	for b in S.buildings:
		if b.maxhp <= 0.0:
			continue
		var lost: float = 1.0 if not b.alive else 1.0 - clampf(b.hp / b.maxhp, 0.0, 1.0)
		if lost < 0.2:
			continue
		var d: float = _place_dx(S, wf.x, b, b.x, b.z)
		if absf(d) > reach:
			continue
		side[1 if d >= 0.0 else 0] += lost * b.w * b.h * CamParams.WRECK_BUILDING_W * (1.0 - 0.5 * absf(d) / reach)
	for sl in S.slides:
		var mid: float = SimWrap.wrap((sl.x0 + sl.x1) * 0.5)
		var d: float = _place_dx(S, wf.x, sl, mid)
		if absf(d) > reach:
			continue
		side[1 if d >= 0.0 else 0] += sl.depth * absf(sl.x1 - sl.x0) * 0.5
	wreck_score = side[0] + side[1]
	wreck_dir = 0
	if wreck_score >= CamParams.WRECK_MIN and absf(side[1] - side[0]) >= 0.15 * wreck_score:
		wreck_dir = 1 if side[1] > side[0] else -1


## Who follows a launched fighter i: "chase" (a solo shot on him), "hold" (stay with the human attacker, then the impact
## cut) or "split" (a pane chases him, no solo). The hybrid of Orb's pick: one human who launched the opponent holds; one
## human who was launched chases; two humans use the split; no human (the demo) chases.
func _launch_mode(S: SimState, i: int) -> String:
	if launch_follow == "chase":
		return "chase"
	var humans: int = 0
	var h: int = -1
	for k in range(2):
		if _is_human(S, k):
			humans += 1
			h = k
	if launch_follow == "split" or humans >= 2:
		return "split"
	if humans == 1 and i != h:
		# Orb's first playtest (2026-10-16): the camera stayed with the human while the computer flew off, and he returned unseen. The opponent
		# now keeps a pane ("split": both are in the picture for the whole flight); "hold" is the old hybrid, kept as an option.
		if launch_follow == "hold":
			return "hold" if sep < 0.5 else "split"
		return "split"
	return "chase"


## The computer the human launched is kept in a pane for the whole flight, and the launch rule's hold (a frozen frame the body flies out of, one cut
## at the end) does not apply to him: Orb, 2026-10-16, "I felt like I had no idea what they were doing until they rushed back at me". Against
## the computer only; AI against AI (the clips) and two humans are as they were.
func _keeps_in_view(S: SimState, i: int) -> bool:
	if not keep_opponent_in_view or launch_follow == "hold" or launch_follow == "chase":
		return false
	var humans: int = 0
	var h: int = -1
	for k in range(2):
		if _is_human(S, k):
			humans += 1
			h = k
	return humans == 1 and i != h


## The cut to the impact: a hard cut to the launched fighter v at the push-in size, for CUT_SHOT seconds.
func _start_cut(S: SimState, v: int) -> void:
	solo_kind = "cut"
	solo_slot = v
	solo_prio = 2
	solo_t = 0.0
	solo_phase = "cut"
	solo_target = 1.0
	solo_w = 1.0
	e_target = 1.0
	e = 1.0
	e_slot = v
	sliver = 0.0
	_launch_anchor_x = 0.5
	_launch_anchor_y = 0.62
	_snap_focus(S, v)
	_zo[v] = _own_zoom_target(S, v)
	_mark_cut("hold_to_victim", true)


## A camera-only cut-in (a building smash, a crippling moment): a hard cut to a fixed or followed view for `dur` seconds,
## then a hard cut back. It runs in one view only, never over a launch hold, a cut or a sim-owned shot, with a cooldown
## and a per-minute cap so cuts stay events (docs/camera/camera-v2.md section 4).
func _start_overlay(kind: String, slot: int, pt: Vector3, r0: float, r1: float, dur: float, rationed: bool = true) -> void:
	if _ov_kind != "" or fold_active or sep >= 0.5 or reduced_motion or intro_active:
		return
	if solo_kind != "" and solo_kind != "launch":
		return
	if rationed and not _ov_times.is_empty() and time - float(_ov_times[-1]) < CamParams.OV_COOLDOWN:
		return
	var recent: int = 0
	for t0 in _ov_times:
		if time - float(t0) < 60.0:
			recent += 1
	if rationed and recent >= CamParams.OV_MAX_PER_MIN:
		return
	if _cut_gate("insert") != "cut":
		return   # refused by the register: no insert, the live frame goes on
	_ov_kind = kind
	_ov_t = 0.0
	_ov_dur = dur
	_ov_slot = slot
	_ov_pt = pt
	_ov_r0 = r0
	_ov_r1 = r1
	if rationed:
		_ov_times.append(time)
		if _ov_times.size() > 12:
			_ov_times.pop_front()
		cut_ins += 1
	_mark_cut("insert", true)


func _overlay_cam(S: SimState) -> Vector3:
	var p: float = clampf(_ov_t / maxf(_ov_dur, 0.01), 0.0, 1.0)
	var r: float = lerpf(_ov_r0, _ov_r1, smoothstep(0.0, 1.0, p)) * _m()
	var z: float = clampf(r * vh_s / CamParams.BODY_H / cos(deg_to_rad(_pitch_now)), z_min(vw), _zcap() * 1.5)
	var fx: float = _ov_pt.x
	var fy: float = _ov_pt.y
	var fz: float = _ov_pt.z
	if _ov_slot >= 0:
		var f = _F[_ov_slot]
		fx = f.x
		fy = f.y + CamParams.CHEST
		fz = float(f.z)
	_ov_focus_z = fz if depth_dolly else 0.0   # a cut-in's camera stands at its subject's depth
	return _cam_at(fx, fy, fz - _ov_focus_z, z, Vector2(vw * 0.5, vh * 0.62))


## The transformation shot's three beats, in the shot grammar's low hero angle and crane up (2026-10-23, the EP's window 2):
## the gather pushes in while the camera sinks to a low angle (the fighter low in the frame, the sky above him), eased over
## the whole gather; the break holds it; the settle cranes up to level and back to the pose, eased, before the shot ends
## and the camera pulls back to frame both. Full, ordinary mode: the break is one hard cut to the wide (a shock beat on the
## break's onset, director.md section 11); the angle does not jump at it, it is already low. Under Reduce flashing or a
## refusal from the flash register the break is calm: no cut, the zoom eased. Short: half the angle, the crane up over
## the break, no cut. Reduced motion: no angle.
func _transform_beats(S: SimState) -> void:
	if _tf_phase == "":
		return
	var ti: int = int(solo_t / DT + 0.5)
	var ph: String = "gather" if ti < _tf_g else ("break" if ti < _tf_g + _tf_b else "settle")
	if ph != _tf_phase:
		_tf_phase = ph
		# The break's hard cut is a whole-frame change (a shot size). It asks the flash register as the break begins; refused,
		# or under reduced flashing, the break is calm: the same beats, the zoom easing (not snapped) and no cut.
		if _tf_ver == "full" and ph == "break":
			_tf_calm = flash_reduced or _cut_gate("transform") != "cut"
		if _tf_ver == "full" and ph == "break" and not _tf_calm:
			_mark_cut("transform", true)
			_snap_focus(S, solo_slot)
			_zo[solo_slot] = _own_zoom_target(S, solo_slot)
		elif _tf_ver != "full":
			_zo[solo_slot] = _own_zoom_target(S, solo_slot)
	_hero_angle(ti)
	if _tf_ver == "full" and ti >= _tf_g + _tf_b + _tf_s / 2:
		_end_solo(S)
	elif _tf_ver == "short" and ti >= _tf_g + _tf_b:
		_end_solo(S)


## The transformation's hero angle at beat tick `ti`: in over the gather, held through the break, craned up to level over the
## settle's first TRANSFORM_CRANE share of the shot's remaining half (the short version's over its break), smoothstep both ways
## (at most about 0.3 degrees a tick, under PITCH_CUT_DEG: a move, not a cut).
func _hero_angle(ti: int) -> void:
	if reduced_motion:
		_tf_w = 0.0
		return
	var w: float = 1.0
	if ti < _tf_g:
		w = smoothstep(0.0, 1.0, float(ti) / float(maxi(_tf_g, 1)))
	elif _tf_ver == "full" and ti >= _tf_g + _tf_b:
		var n_up: float = maxf(float(_tf_s / 2) * CamParams.TRANSFORM_CRANE, 1.0)
		w = 1.0 - smoothstep(0.0, 1.0, float(ti - _tf_g - _tf_b) / n_up)
	elif _tf_ver != "full" and ti >= _tf_g:
		w = 1.0 - smoothstep(0.0, 1.0, float(ti - _tf_g) / float(maxi(_tf_b - 2, 1)))
	_tf_w = w
	var deg: float = CamParams.BREAK_PITCH if _tf_ver == "full" else CamParams.HERO_PITCH_SHORT
	var hp: float = _low_pitch(deg, lerpf(0.62, 0.74, w))
	var from: float = _tf_p0 if ti < _tf_g else 0.0   # an angle it took over eases into the hero angle; the crane ends level
	var want: float = lerpf(from, hp, w)
	# the ground limit moves with the zoom (the short break's snap out): kept to a move, except on the full break's own cut
	_shot_pitch = want if _cut_now else move_toward(_shot_pitch, want, CamParams.HERO_PITCH_RATE)


## The low angle `deg` (negative), limited so the camera stays above the ground at the fighter's feet when his chest is
## at `anchor_y` of the screen height. The camera orbits the plane point at the screen's centre at distance K vh / zoom, so
## with the chest `off` pixels below the centre it is CHEST + (off + K vh sin(pitch)) / zoom units above his feet
## (Rendering's rule, docs/rendering/README.md): a low zoom setting, which makes `zoom` small, pulls the angle back toward 0.
func _low_pitch(deg: float, anchor_y: float) -> float:
	var z: float = maxf(_zo[solo_slot], 0.01)
	var off: float = vh * (anchor_y - 0.5)
	var lim: float = ((CamParams.BREAK_CAM_MIN_H - CamParams.CHEST) * z - off) / (CamParams.K_FACTOR * vh)
	var total_min: float = rad_to_deg(asin(clampf(lim, -1.0, 1.0)))
	return _ng_low(minf(0.0, maxf(deg, total_min - pitch_deg)), solo_slot)


# ---------------------------------------------------------------------------------------------------- the opening

## The sim's intro (docs/architecture/intro-phase.md) in the camera's shots: each fighter falls from the sky (the camera
## falls with him), lands in a crater (a cut to a low, wide angle, a push and a shake), then the staredown (a two-shot
## pushing in, two face cuts before the clock) and the clock (a 3-tick punch-in, then the ordinary framing). A press that
## skips it ends the shot in a 0.08 s fade. Reduced motion: no fall and no faces, no pitch, shake or punch, and each cut
## is a 0.3 s dissolve.
## A safety cut's brightness dip (the compositor darkens the screen by CUT_DIM, fading in over CUT_FADE; a dissolve of
## REDUCED_CUT_FADE in reduced motion). Logged, so the sweep can say how often dips come (Tools' flash analyser, 2026-10-06).
func _cut_dip() -> void:
	_cut_fade = CamParams.REDUCED_CUT_FADE if reduced_motion else CamParams.CUT_FADE
	if not reduced_motion:
		dip_times.append(time)
		if dip_times.size() > 64:
			dip_times.pop_front()
		dips += 1


func _intro_cut(S: SimState, slot: int) -> void:
	_mark_cut("intro", true)   # (asked: _begin_solo's gate, or the caller's)
	intro_cuts += 1
	if reduced_motion:
		_cut_fade = CamParams.REDUCED_CUT_FADE
	if slot >= 0:
		_snap_focus(S, slot)
		_zo[slot] = _own_zoom_target(S, slot)


## A reset in the middle of a composed intro (the window resized or rotated, a page that laid out late, a replay seek):
## the intro's events are not repeated, so the shot is worked out from the sim's state instead. Without this the rig took the
## pair for far apart (one fighter is held 6,000 units up before his fall), opened a split with its divider across the
## screen, and did not know the intro was running (Camera's block of this fault: the black diagonal line in the EP's capture).
## The fighter falling gets the fall shot; one down with the other still held up gets the landing shot; both down is the
## staredown with the ticks left to the clock; both held up (before the first fall) is the one view, no shot yet.
func _intro_adopt(S: SimState) -> void:
	if S.intro == null or int(S.intro.left) <= 0:
		return
	intro_active = true
	_in_t = 0
	var held: Array = [false, false]
	var falling: int = -1
	for i in range(2):
		var f = _F[i]
		if f.state == "intro" or f.state == "waiting":
			var g: float = _arrive_y(S, i)   # (a hovering start's lower fighter arrives in the air: down is his hover height, not the ground)
			if f.y >= g + SimIntro.fallHeight - 1.0:
				held[i] = true
			elif f.y > g + 4.0:
				falling = i
	# the intro's shots own the screen: not a split chosen from a pair that is far apart because one is up in the sky
	split_wanted = false
	sep = 0.0
	if falling >= 0:
		var fg: float = _arrive_y(S, falling)
		_intro_fall(S, falling, fg, fg + SimIntro.fallHeight)
	elif held[0] != held[1]:
		var a: int = 1 if held[0] else 0
		var cr: float = 150.0
		for c in S.craters:
			if absf(SimWrap.sdx(c.x, _F[a].x)) < 8.0:
				cr = c.r
		var air: bool = _arrive_y(S, a) > WorldTerrain.groundY(S, _F[a].x) + 4.0
		_intro_land(S, a, 0.0 if air else cr, air)
		if air:
			_in_arr_t = CamParams.INTRO_ARRIVE_T   # a reset is a cut already: the settled frame at once
	elif not held[0] and not held[1]:
		_intro_stare(S, int(S.intro.left))


func _intro_fall(S: SimState, a: int, ground_y: float, top_y: float, dur: float = 0.0) -> void:
	if a < 0 or a > 1:
		return
	intro_active = true
	if reduced_motion and _cut_gate("intro") != "cut":
		return   # refused by the register: the camera stays, and he drops into the frame
	if reduced_motion:
		# The camera does not fall with him: it waits, level and still, on the spot he will land on, and he drops into frame.
		var f = _F[a]
		_ov_kind = "intro"
		_ov_t = 0.0
		_ov_dur = 5.0
		_ov_slot = -1
		_ov_pt = Vector3(f.x, ground_y + 45.0, float(f.z))
		_ov_r0 = CamParams.INTRO_R_LAND_MIN
		_ov_r1 = CamParams.INTRO_R_LAND_MIN
		_intro_cut(S, -1)
		return
	_in_phase = "fall"
	_in_slot = a
	_in_fall_h = maxf(top_y - ground_y, 1.0)
	var n_ask: int = cut_refused
	_begin_solo("intro", a, 5, 0.0, S, true)
	if cut_refused > n_ask:
		return   # refused by the register: no fall shot
	_shot_pitch = 0.0
	_intro_cut(S, a)
	if dur > 0.0 and _arrive_y(S, a) > WorldTerrain.groundY(S, _F[a].x) + 4.0:
		# An air arrival's fall starts at its fastest and slows to a stop (the sim's closed form (1 - p)^2): the follow's speed lead
		# starts at that speed, 2 x height / time, not at rest (from rest it caught up over ten ticks, a 114 px lurch and a bob).
		_vly[a] = -2.0 * _in_fall_h / dur


func _intro_land(S: SimState, a: int, crater_r: float, air: bool = false) -> void:
	if a < 0 or a > 1:
		return
	intro_active = true
	if air:
		# An arrival in the air (window 10's hovering start): he brakes to a stop with no ground under him, so nothing lands:
		# no cut to the low angle, no push, no shake. The fall shot stays on him and settles with his brake, over
		# INTRO_ARRIVE_T, to the arrive framing. In reduced motion the camera already waits still on the spot: he arrives into it.
		_in_phase = "arrive"
		_in_slot = a
		_in_crater_r = 0.0
		_in_arr_t = 0.0
		if solo_kind == "intro" and solo_slot == a:
			return
		if reduced_motion and _ov_kind == "intro":
			return
		# (the fall shot was not his, as after a reset or a refused cut: the shot is taken on him now, a cut as the landing's)
		var n_air: int = cut_refused
		_begin_solo("intro", a, 5, 0.0, S, true)
		if cut_refused > n_air:
			return
		_shot_pitch = 0.0
		_in_arr_t = CamParams.INTRO_ARRIVE_T
		_intro_cut(S, a)
		return
	_in_phase = "land"
	_in_slot = a
	_in_crater_r = crater_r
	if _ov_kind == "intro":
		_ov_kind = ""
	var n_ask: int = cut_refused
	_begin_solo("intro", a, 5, 0.0, S, true)
	if cut_refused > n_ask:
		return   # refused by the register: no landing shot
	_shot_pitch = 0.0
	_zo[a] = _own_zoom_target(S, a)
	_shot_pitch = 0.0 if reduced_motion else _low_pitch(CamParams.INTRO_LAND_PITCH, CamParams.INTRO_LAND_ANCHOR_Y)
	_intro_cut(S, a)
	if not reduced_motion:
		_hit_t[a] = 0.0
		_hit_amp[a] = CamParams.INTRO_LAND_PUSH
		_hit_hold[a] = 0.1
		_shk[a] = maxf(_shk[a], CamParams.INTRO_SHAKE)
		_shk[1 - a] = maxf(_shk[1 - a], CamParams.INTRO_SHAKE * 0.5)


## Where fighter i's entrance stops: the ground under him, or for the lower fighter of a hovering start (World, window 10;
## WorldPlanetWorld.openingHover) his height in the air.
func _arrive_y(S: SimState, i: int) -> float:
	var f = _F[i]
	var hv: Array = WorldPlanetWorld.openingHover(S)
	if hv.size() == 2 and S.fighters[int(hv[0])] == f:
		return float(hv[1])
	return WorldTerrain.groundY(S, f.x)


## An air arrival's settle, 0 to 1, eased.
func _arrive_w() -> float:
	return smoothstep(0.0, 1.0, clampf(_in_arr_t / CamParams.INTRO_ARRIVE_T, 0.0, 1.0))


## One view at once: the shot's end normally lets the solo pane keep the screen until the panes are one (e_hold), which
## showed the staredown's two-shot with the last pane's camera for about 24 ticks, one fighter off the screen's edge.
func _force_merged(S: SimState) -> void:
	r_now = _metric(S)
	_end_solo(S)
	if not _pitch_in_move():
		_shot_pitch = 0.0   # an angle shot or the turn's way back eases its own angle out: no jump
	sep = 0.0
	e = 0.0
	e_target = 0.0
	e_hold = false
	e_slot = -1
	sliver = 0.0
	solo_w = 0.0
	solo_target = 0.0
	split_wanted = false
	_snap_merged(S)


func _intro_to_two_shot(S: SimState) -> void:
	_in_phase = "stare"
	if _cut_gate("intro") != "cut":
		_end_solo(S)   # refused by the register: the two-shot eases in
		return
	_force_merged(S)
	_intro_cut(S, -1)
	_snap_cameras(S)


func _intro_stare(S: SimState, dur_ticks: int) -> void:
	intro_active = true
	_in_stare_t = 0
	_in_stare_dur = dur_ticks
	_intro_to_two_shot(S)


func _intro_clock(S: SimState, kind: String) -> void:
	if not intro_active:
		return
	intro_active = false
	if skip_cut:
		r_now = _metric(S)   # (the entrance's last reading has one of them up in the sky)
		if kind == "skip":
			_intro_skip(S)
			return
	var was_solo: bool = solo_kind == "intro"
	if (was_solo or kind == "skip" or _in_phase != "stare") and _cut_gate("intro") != "cut":
		_end_solo(S)   # refused by the register: the fight's framing eases in
	elif was_solo or kind == "skip" or _in_phase != "stare":
		_force_merged(S)
		_snap_cameras(S)
		_mark_cut("intro", true)
		_cut_dip()
	_in_phase = ""
	if kind == "skip":
		_in_stare_t = -1
		_in_clock_t = -1.0
		return
	_in_clock_t = 0.0
	if not reduced_motion:
		_punch_amp = CamParams.INTRO_BELL
		_punch_len = CamParams.INTRO_BELL_LEN
		_live_punch_at = time


## The entrance skipped: both are on their start spots at once, so the picture is too, by one clean cut to the one view that holds them. The register often
## refuses a cut here (the entrance's own first cut was moments ago), and what came instead was a split for a pair standing together, whose halves slid into
## one a second later: far more change than the cut. So it is always a cut; a refused one is told to the register (_mark_cut) and has no dip.
## A pair the one view can't hold starts in the split, as a match without an entrance does (reset), and joins the ordinary way.
func _intro_skip(S: SimState) -> void:
	var granted: bool = _cut_gate("intro") == "cut"
	var far: bool = r_now < _r_split() and r_now <= maxf(CamParams.R_FLOOR, CamParams.MIN_PX / vh_s)
	_force_merged(S)
	if far:
		_set_split(true, "entrance skipped")
		sep = 1.0
	_snap_cameras(S)
	_mark_cut("intro", granted)
	if granted:
		_cut_dip()
	_layout_age = 0.0
	_in_phase = ""
	_in_stare_t = -1
	_in_clock_t = -1.0


## The two-shot's push, easing out after the clock.
func _intro_mult() -> float:
	if _in_stare_t < 0 or reduced_motion:
		return 1.0
	var p: float = smoothstep(0.0, 1.0, clampf(float(_in_stare_t) / maxf(float(_in_stare_dur), 1.0), 0.0, 1.0))
	var out: float = 1.0 if _in_clock_t < 0.0 else 1.0 - smoothstep(0.0, CamParams.INTRO_EASE_OUT, _in_clock_t)
	return 1.0 + CamParams.INTRO_STARE_PUSH * p * out


func _update_intro(S: SimState) -> void:
	if intro_active:
		_in_t += 1
		if _in_phase == "arrive":
			_in_arr_t += DT
	if _in_clock_t >= 0.0:
		_in_clock_t += DT
		if _in_clock_t > CamParams.INTRO_EASE_OUT:
			_in_clock_t = -1.0
			_in_stare_t = -1
	if not intro_active or _in_stare_t < 0:
		return
	_in_stare_t += 1
	if not CamParams.INTRO_FACES or reduced_motion or _in_stare_dur < CamParams.INTRO_FACES_MIN:
		return
	var left: int = _in_stare_dur - _in_stare_t
	if _in_phase == "stare" and left == CamParams.INTRO_FACE_LEAD:
		_in_phase = "face"
		_in_slot = 0
		var n0: int = cut_refused
		_begin_solo("intro", 0, 5, 0.0, S, true)
		_shot_pitch = 0.0
		if cut_refused == n0:
			_intro_cut(S, 0)
	elif _in_phase == "face" and _in_slot == 0 and left == CamParams.INTRO_FACE_LEAD - CamParams.INTRO_FACE_TICKS:
		_in_slot = 1
		var n1: int = cut_refused
		_begin_solo("intro", 1, 5, 0.0, S, true)
		if cut_refused == n1:
			_intro_cut(S, 1)
	elif _in_phase == "face" and _in_slot == 1 and left == CamParams.INTRO_FACE_LEAD - 2 * CamParams.INTRO_FACE_TICKS:
		_intro_to_two_shot(S)


func _punch_mult() -> float:
	return _punch_only() * _blow_mult()


func _punch_only() -> float:
	if _punch_t < 0.0:
		return 1.0
	var sp: float = sin(PI * clampf(_punch_t / _punch_len, 0.0, 1.0))
	return 1.0 + _punch_amp * sp * sp   # eased in and out (it was a triangle over 6 ticks)


## The blow push now: up over BLOW_UP, held for the blow's hit-stop, back over BLOW_DOWN.
func _blow_mult() -> float:
	if _bp_t < 0.0:
		return 1.0
	var u_b: float = 1.0 - clampf(_bp_t / CamParams.BLOW_UP, 0.0, 1.0)
	var rise: float = 1.0 - u_b * u_b * u_b   # a fast start and a soft landing (Research's impact push)
	return 1.0 + _bp_amp * (rise - smoothstep(CamParams.BLOW_UP + _bp_hold, CamParams.BLOW_UP + _bp_hold + CamParams.BLOW_DOWN, _bp_t))


## A sold blow (GD rulings 23d item 4: a medium or a heavy landed in the daze; `weight` 1 a medium, 2 a heavy): the push in harder than
## any blow, held SELL_HOLD after it. While an earlier push is still up it holds on to this blow's stop; while one lets go, this one
## rises again from the level it is at (no step). A 12-frame eased punch marks each blow.
func _sell(weight: float) -> void:
	if not blow_push or reduced_motion or intro_active:
		return
	var amp: float = CamParams.SELL_PUSH * (CamParams.SELL_HEAVY if weight >= 2.0 else 1.0)
	var hold: float = CamParams.SELL_HOLD
	if _bp_t >= 0.0 and _bp_t <= CamParams.BLOW_UP + _bp_hold and amp <= _bp_amp:
		_bp_hold = maxf(_bp_hold, maxf(_bp_t - CamParams.BLOW_UP, 0.0) + hold)
	else:
		var lvl: float = clampf((_blow_mult() - 1.0) / amp, 0.0, 0.999)
		var u: float = pow(1.0 - lvl, 1.0 / 3.0)   # the rise is 1 - u^3: start where it is
		_bp_amp = amp
		_bp_t = CamParams.BLOW_UP * (1.0 - u)
		_bp_hold = hold
	if _punch_t < 0.0:
		_punch_amp = CamParams.SELL_PUNCH
		_punch_len = CamParams.SELL_PUNCH_LEN
		_punch_t = 0.0
	sells += 1
	blows += 1


## The rally's shot size for body i at size r (heights): the chaser taken in when the two fit at RALLY_MIN_R or more, eased in
## between (a chaser far away leaves the body at his own size).
func _rally_r(S: SimState, i: int, r: float) -> float:
	if _rally_kind == "grab" or _rally_kind == "energy_grab":
		# A grab in flight (the haul, the bind, the slam, the reel): the size is held from the grab's first tick to the next send.
		# Legal (e12, ln06): nothing is said, slowed, zoomed or finished over a fighter held in the air.
		if _rally_r_hold < 0.0:
			_rally_r_hold = _rally_r_open(S, i, r)
		return _rally_r_hold
	return _rally_r_open(S, i, r)


func _rally_r_open(S: SimState, i: int, r: float) -> float:
	var f = _F[i]
	var c = _F[1 - i]
	var dx: float = absf(SimWrap.sdx(f.x, c.x)) + CamParams.BODY_H * 0.5
	var dy: float = absf(float(c.y) - float(f.y)) + CamParams.BODY_H
	var r_fit: float = minf(CamParams.RALLY_FIT_X * vw / dx, CamParams.RALLY_FIT_Y * vh_s / dy) * CamParams.BODY_H / vh_s
	if r_fit >= r:
		return r
	var w_in: float = smoothstep(CamParams.RALLY_MIN_R * 0.75, CamParams.RALLY_MIN_R, r_fit)
	return exp(lerpf(log(r), log(maxf(r_fit, CamParams.RALLY_MIN_R)), w_in))


## The rally changes hands (GD rulings 23d item 10): the shot on the old body moves to the new one from what is on the screen (his
## place there and the zoom drawn), then eases to its trailing frame. No cut: they are together at the turn (his counter-rush lands).
func _rally_turn(S: SimState, nb: int) -> void:
	if nb < 0 or nb > 1:
		return
	rally_turns += 1
	var ob: int = _rally_body
	_rally_on = true
	_rally_body = nb
	_rally_last_t = time
	if solo_kind != "launch" or solo_slot != ob or ob == nb or _cur == null or (e > 0.001 and e < 0.999):
		return   # (no rally shot running, or its pane still opening: his send starts its own launch shot, from what is on the screen)
	var pi: int = ob if _cur.shows(ob) else (0 if _cur.shows(0) else 1)
	var f = _F[nb]
	var sp: Vector2 = _cur.screen_pos(pi, f.x, f.y + CamParams.CHEST, float(f.z))
	_snap_focus(S, nb)
	_zo[nb] = _cur.cam_z[pi]
	_launch_anchor_x = clampf(sp.x / vw, 0.2, 0.8)
	_launch_anchor_y = clampf(sp.y / vh, 0.2, 0.85)
	_la_v = Vector2.ZERO
	solo_slot = nb
	e_slot = nb
	solo_phase = "follow"
	solo_t = 0.0


## A landed blow of this kind (a key of CamParams.BLOW_PUSH) and its hit-stop in ticks: starts a push when it is bigger than what is left of the one running.
func _blow(kind: String, stop_ticks: int) -> void:
	if not blow_push or reduced_motion or intro_active or not CamParams.BLOW_PUSH.has(kind):
		return
	var amp: float = float(CamParams.BLOW_PUSH[kind]) * (float(CamParams.PACE_BLOW.get(pace, 1.0)) if pacing else 1.0)
	if amp <= _blow_mult() - 1.0:
		return
	if _poc_on() or _poc_two():
		if time - _poc_push_t < CamParams.POC_PUSH_GAP:
			return   # (pile-on-calm: a push at most every POC_PUSH_GAP: in a pile the blows land all the time, and each push is a zoom in and out)
		_poc_push_t = time
	_bp_amp = amp
	_bp_t = 0.0
	_bp_hold = float(clampi(stop_ticks, 0, 12)) * DT
	blows += 1


func _wide_mult() -> float:
	if _wide_t < 0.0:
		return 1.0
	var a: float = smoothstep(0.0, CamParams.WIDE_IN, _wide_t)
	var b: float = smoothstep(_wide_dur, _wide_dur + CamParams.WIDE_IN, _wide_t)
	return lerpf(1.0, CamParams.WIDE_PULL, a - b)


func _update_pushes() -> void:
	if _turn_t >= 0.0:
		_turn_t += DT
		# The way back is a move, not a cut: the wide eases to the fight's framing and the angle to level over TURN_OUT.
		var w_out: float = smoothstep(CamParams.TURN_HOLD, CamParams.TURN_HOLD + CamParams.TURN_OUT, _turn_t)
		if _turn_pa != 0.0 and _shot_pitch == _turn_pa:
			_shot_pitch = _turn_p0 * (1.0 - w_out)
			_turn_pa = _shot_pitch
		if _turn_t >= CamParams.TURN_HOLD + CamParams.TURN_OUT:
			_turn_t = -1.0
			if _shot_pitch == _turn_pa:
				_shot_pitch = 0.0
			_turn_pa = 0.0
	for ai in range(2):
		if float(_arr_t[ai]) >= 0.0:
			_arr_t[ai] = float(_arr_t[ai]) + DT
			var done_t: float = (float(_arr_end[ai]) + CamParams.ARR_HOLD + CamParams.ARR_OUT) if float(_arr_end[ai]) >= 0.0 else -1.0
			if (done_t >= 0.0 and time > done_t) or float(_arr_t[ai]) > 3.0:
				_arr_t[ai] = -1.0
				_arr_end[ai] = -1.0
	# The push lets go only while the layout is still: its release on a pane that is opening or closing adds to the
	# layout's zoom at its comfort rate (a launch's push easing out as his pane opened: 2.52 e-folds a second, limit 2.47).
	if _bp_t >= 0.0 and not (sep > 0.001 and sep < 0.999 and _bp_t > CamParams.BLOW_UP + _bp_hold):
		_bp_t += DT
		if _bp_t > CamParams.BLOW_UP + _bp_hold + CamParams.BLOW_DOWN:
			_bp_t = -1.0
	if _live_punch_at >= 0.0 and time >= _live_punch_at:
		_live_punch_at = -1.0
		_punch_t = 0.0
	if _punch_t >= 0.0:
		_punch_t += DT
		if _punch_t > _punch_len:
			_punch_t = -1.0
	if _wide_t >= 0.0:
		_wide_t += DT
		if _wide_t > _wide_dur + CamParams.WIDE_IN:
			_wide_t = -1.0
	if _ov_kind != "":
		_ov_t += DT
		if _ov_t >= _ov_dur and _cut_gate("insert") == "cut":   # refused: the insert holds until there's room (the register's window frees it within a second)
			_ov_kind = ""
			_mark_cut("insert", true)
			_oz_valid = false   # the cut back is a cut: the drawn zoom does not ease down from the close-up (a fighter 1,700 units away was off the screen for 0.3 s while it did)
	for i in range(2):
		if _hit_t[i] >= 0.0:
			_hit_t[i] += DT
			if _hit_t[i] > maxf(CamParams.HIT_UP, _hit_hold[i]) + CamParams.HIT_DOWN:
				_hit_t[i] = -1.0
		if _push[i] >= 0.0:
			_push[i] += DT
			if _push[i] > CamParams.TIER_PUSH_IN + CamParams.TIER_PUSH_HOLD + CamParams.TIER_PUSH_OUT:
				_push[i] = -1.0


func _hit_mult(i: int) -> float:
	var t: float = _hit_t[i]
	if t < 0.0:
		return 1.0
	var end: float = maxf(CamParams.HIT_UP, _hit_hold[i])
	return 1.0 + _hit_amp[i] * (smoothstep(0.0, CamParams.HIT_UP, t) - smoothstep(end, end + CamParams.HIT_DOWN, t))


func _push_mult(i: int) -> float:
	var t: float = _push[i]
	if t < 0.0:
		return 1.0
	var a: float = smoothstep(0.0, CamParams.TIER_PUSH_IN, t)
	var b: float = smoothstep(CamParams.TIER_PUSH_IN + CamParams.TIER_PUSH_HOLD, CamParams.TIER_PUSH_IN + CamParams.TIER_PUSH_HOLD + CamParams.TIER_PUSH_OUT, t)
	return 1.0 + CamParams.TIER_PUSH * (a - b)


# ---------------------------------------------------------------------------------------------------- layout

func _update_layout() -> void:
	var slam_active: bool = _slam_slot >= 0
	if slam_active:
		pass   # _slam_run drives sep and e; it needs S, so it is called from _update_cameras' caller below
	else:
		var target: float = 1.0 if split_wanted else 0.0
		if fold_active:
			target = 0.0
		# A split that opens because a fighter has left the shared view, or because one was knocked away, opens fast: at
		# the normal rate the fighter was off the screen for most of it (0.3 s at 10,000 units a second is 3,000 units).
		# ... and so does one just after a snap missed a fleeing rival (the well on; docs/camera/pending/snap-miss-fast-open): at the normal rate his pane's
		# edge cut half of him for six ticks before it eased to him.
		var t_open: float = CamParams.T_OPEN_URGENT if (_view_lost or chase_slot >= 0 or time - _snap_miss_t <= CamParams.SNAP_MISS_SPLIT_WINDOW) else CamParams.T_OPEN
		if _to_n >= 0:
			t_open = CamParams.THROW_OPEN_T   # (throw-open: its own speed)
		if calm_panes and _poc_two():
			# (calm-panes: one speed for the whole opening, quick when it opened for a player on his way out: the hurry used to stop halfway, and the picture with it)
			if sep <= 0.0 or not split_wanted:
				_cp_open = CamParams.POC_PANE_OPEN_REDUCED if flash_reduced else (CamParams.POC_PANE_OPEN if t_open < CamParams.T_OPEN else CamParams.T_OPEN)   # (under Reduce flashing one slow speed, never in a hurry)
			t_open = _cp_open
		var rate: float = 1.0 / (t_open if target > sep else CamParams.T_CLOSE)
		if reduced_motion:
			rate *= 1.5
		sep = move_toward(sep, target, rate * DT)
		# e follows its target unless a slam owns it.
		var er: float = 1.0 / (CamParams.T_ENGAGE if e_target > e else CamParams.T_REVEAL)
		e = move_toward(e, e_target, er * DT)
		if e_hold and sep <= 0.001:
			e = 0.0
			e_target = 0.0
			e_hold = false
		if e <= 0.0 and e_target <= 0.0 and solo_kind == "":
			e_slot = -1
	var sr: float = 1.0 / (CamParams.T_ENGAGE if solo_target > solo_w else CamParams.T_SETTLE)
	solo_w = move_toward(solo_w, solo_target, sr * DT)
	if solo_w <= 0.0 and solo_target <= 0.0 and solo_kind == "":
		solo_slot = -1 if e <= 0.0 else solo_slot


# ---------------------------------------------------------------------------------------------------- cameras

func _snap_focus(S: SimState, i: int) -> void:
	var f = _F[i]
	_fx[i] = f.x
	_fy[i] = f.y + CamParams.CHEST
	_ppx[i] = f.x
	_ppy[i] = f.y


func _snap_cameras(S: SimState) -> void:
	_lf_new = true
	_ct_new = true
	_anch_ok = [false, false]   # a snap lands where it's aimed: no anchor ease carried over
	_oz_valid = false
	_od_valid = false
	_snap_focus_depth(S)
	for i in range(2):
		_snap_focus(S, i)
		_zo[i] = _own_zoom_target(S, i)
	_snap_merged(S)
	_mp = [null, null]   # a snap lands where it is aimed: the mass starts again from there
	_outputs(S)


## The beam struggle's state this tick (Encounter's tug of war: `S.game.clash.mid`, 0 at the attacker's hands, 1 at the defender's, -1 none): the
## meeting point eased, and whether the struggle framing applies.
func _struggle_tick(S: SimState) -> void:
	var cl = S.game.clash
	var mv = null
	if struggle_framing and not reduced_motion and cl != null:
		mv = cl.get("mid")   # (Clash.mid is Simulation's slice: absent on a tree without it)
		if mv == null or float(mv) < 0.0:
			# no tug of war: the clash's own glide (sim.gd draws its spark there), toward the side that loses, decided at its start
			var p_c: float = clampf((S.T - float(cl.t0)) / maxf(float(cl.dur), 0.001), 0.0, 1.0)
			mv = 0.5 + (1.0 if bool(cl.aw) else -1.0) * 0.35 * p_c
	var on: bool = mv != null and float(mv) >= 0.0
	if on:
		var m: float = float(mv)
		if not _st_on:
			_st_mid = m
			if _st_t1 <= time:
				_st_t0 = time
				var cdur = cl.get("dur")   # the clash's own length (1.6 s), so the push builds over the whole of it; 3 s where none is given
				_st_t1 = time + (float(cdur) if cdur != null and float(cdur) > 0.0 else 3.0)
		else:
			_st_mid += (m - _st_mid) * (1.0 - exp(-DT / CamParams.STRUGGLE_MID_TAU))
	if throw_wide and _st_on and not on:
		_tw_start(S)
	_st_on = on
	if on:
		_st_a = maxi(0, _F.find(cl.A))
		_st_d = maxi(0, _F.find(cl.D))
	_st_w = move_toward(_st_w, 1.0 if on else 0.0, DT / CamParams.STRUGGLE_FADE)
	# the brink's weight and its winner (who may leave the one view's edge without opening the split)
	_brink_w = smoothstep(0.0, 1.0, _st_w) * smoothstep(CamParams.STRUGGLE_BRINK_0, CamParams.STRUGGLE_BRINK_1, absf(_st_mid - 0.5) * 2.0) if struggle_brink else 0.0
	if _brink_w > 0.0:
		_brink_win = _st_a if _st_mid > 0.5 else _st_d
		_brink_until = time + CamParams.STRUGGLE_BRINK_HOLD
	elif time >= _brink_until:
		_brink_win = -1   # held a little past the brink, while the view widens back to the pair


## throw-wide: the struggle has just ended. From here the one view makes one eased move of its own, to the middle of the two and out as far as holds them both
## where the throw will have them, so nobody leaves the picture and no split has to catch them up. No push in, no wait.
func _tw_start(S: SimState) -> void:
	if not (_F[0].state == "launched" or _F[1].state == "launched"):
		return   # (nobody was thrown)
	if reduced_motion or _horde or solo_kind != "" or fold_active or intro_active or _pk_phase != "":
		return
	_tw_slot = 0 if _F[0].state == "launched" else 1
	_tw_own_t = time
	_tw_calm_t = 0.0
	_tw_from = Vector3(_mx, _my, 1.0e3)
	if sep > 0.001:
		return   # (the split is up already: only the keep, below)
	_tw_t = time
	_tw_quick = lerpf(CamParams.TW_NEAR, 1.0, clampf(Vector2(SimWrap.sdx(_F[0].x, _F[1].x), _F[1].y - _F[0].y).length() / CamParams.TW_NEAR_D, 0.0, 1.0))
	_tw_from = Vector3(_mx, _my, float(_oz[0]) if _oz_valid else _mz)   # (from the zoom that is drawn, so nothing pushes in first)
	_tw_d = 0.0
	_tw_down = time
	if _bp_t >= 0.0 and _bp_t <= 2.5 * DT:
		_bp_t = -1.0   # (no push in at the release: the picture is on its way out)
	_tw_gap = 0.0
	_tw_part = 0.0
	_tw_dy = -1.0
	_tw_h = 0.0
	_tw_rise = 0.0
	_tw_up = 0.0
	_tw_far = false


## Whether slot i's launch is a struggle's throw: this tick's release (the struggle was on a tick ago), or the same flight still (a bounce, a second launch).
func _tw_takes(S: SimState, i: int) -> bool:
	if not throw_wide or reduced_motion or _horde or solo_kind != "" or fold_active or intro_active or _pk_phase != "":
		return false
	return (_st_on and S.game.clash == null) or _tw_slot == i


## Whether one of the two is flying or down.
func _tw_hurt() -> bool:
	return _F[0].state in ["launched", "down"] or _F[1].state in ["launched", "down"]


## throw-wide: the throw is over once nobody is flying or down and the one view has had them both for TW_CALM.
func _tw_own_tick(S: SimState) -> void:
	if _tw_slot < 0:
		return
	_tw_calm_t = _tw_calm_t + DT if (not _tw_hurt() and sep <= 0.001 and _tw_t < 0.0 and not _aim_lost()) else 0.0
	if solo_kind != "" or fold_active or S.game.clash != null or _cut_now or _tw_calm_t > CamParams.TW_CALM or time - _tw_own_t > CamParams.TW_OWN_MOST:
		_tw_slot = -1


## Where body f's feet and head are drawn by camera cam (x, y, zoom) at focus depth fzo: on the round planet, as Rendering stands them.
func _tw_ends(cam: Vector3, f, fzo: float, tip: float = 0.0) -> Array:
	var out: Array = []
	# (and across: a thrown body flies head first, laid out flat)
	var half: float = CamParams.TW_LIES if f.state in ["launched", "down"] else CamParams.TW_STANDS
	for at in [Vector2(0.0, 0.0), Vector2(0.0, CamParams.BODY_H), Vector2(-half, CamParams.CHEST), Vector2(half, CamParams.CHEST)]:
		out.append(SplitFrame.project(cam.x, cam.y, cam.z, _pitch_now + tip, vw, vh, f.x + at.x, float(f.y) + at.y, float(f.z) - fzo, SimConst.W / TAU, fzo))
	return out


## throw-wide, after every other stage: until the throw is over each fighter is whole in the part of the picture that is his: his half while two are drawn, the
## one view else. The least move of that picture's camera, growing by at most TW_KEEP of the width a tick. The look ahead of a fast body, a half that opens behind him and
## the flat sum (a body high up is drawn further out than it says) each put him past the edge.
func _tw_keep(S: SimState) -> void:
	if _tw_slot < 0 or _cur == null or _cut_now or _ov_kind != "":
		_tw_by = [0.0, 0.0]
		_tw_one = Vector2.ZERO
		_tw_open = Vector3.ZERO
		_tw_was = [Vector2.ZERO, Vector2.ZERO]
		_tw_last = [null, null]
		_tw_sep = sep
		return
	var two: bool = sep > 0.001 and _pane_shown(0) and _pane_shown(1)
	var opens: bool = throw_whole > 0.0 and two and split_wanted and sep < 0.999
	var alone: bool = not two and (sep > 0.001 or e > 0.001)   # (a network match: this PC's player has the picture to himself)
	if sep >= 0.999:
		_tw_one = Vector2.ZERO
		_tw_open = Vector3.ZERO
	var m: float = CamParams.TW_EDGE * vh
	for i in range(2):
		if not _pane_shown(i):
			continue
		var o: Vector3 = _od[i]
		var c: Vector3 = o
		if two and _tw_one != Vector2.ZERO:
			# (the split opens from the one view as it was drawn, its shift too, which goes as the halves come)
			var part: float = 1.0 - _smootherstep(sep)
			c = Vector3(SimWrap.wrap(o.x + _tw_one.x * part), o.y + _tw_one.y * part, o.z)
		if two and i == 1 and _tw_open != Vector3.ZERO:
			# (and the half that wasn't drawn before from the same picture: its own aim had run ahead of it unseen, in place and in size)
			var go: float = 1.0 - _smootherstep(sep)
			c = Vector3(SimWrap.wrap(o.x + _tw_open.x * go), o.y + _tw_open.y * go, o.z * exp(_tw_open.z * go))
			if float(_tw_by[1]) == 0.0:
				_tw_by[1] = Vector2(_tw_open.x, _tw_open.y).length() * c.z / vw
		var side: float = 1.0 if i == 1 else -1.0
		var there: bool = two and _tw_over(i, 2.0 * m)   # (as the door shuts, or once the two have changed sides, the other half has him: no pushing him back)
		for _it in range(4):
			var x0: float = 1.0e9
			var x1: float = -1.0e9
			var y0: float = 1.0e9
			var y1: float = -1.0e9
			var line: float = 1.0e9
			for f in ([_F[i]] if (two or alone) else [_F[0], _F[1]]):
				for q in _tw_ends(c, f, float(_fzo[i]), _ng_tip[i]):
					x0 = minf(x0, q.x)
					x1 = maxf(x1, q.x)
					y0 = minf(y0, q.y)
					y1 = maxf(y1, q.y)
					line = minf(line, side * (q - _cur.c).dot(_cur.n))
			var d := Vector2.ZERO   # how far the bodies are to go on the screen
			if x1 - x0 > vw - 2.0 * m:
				d.x = vw * 0.5 - (x0 + x1) * 0.5
			else:
				d.x = maxf(m - x0, 0.0) + minf(vw - m - x1, 0.0)
			if y1 - y0 > vh - 2.0 * m:
				d.y = vh * 0.5 - (y0 + y1) * 0.5
			else:
				d.y = maxf(m - y0, 0.0) + minf(vh - m - y1, 0.0)
			if throw_soon > 0.0 and not two and not alone and _tw_t >= 0.0 and x1 - x0 <= vw - 2.0 * m and y1 - y0 <= vh - 2.0 * m:
				d = _tw_sooner(c, d, m, Rect2(x0, y0, x1 - x0, y1 - y0), float(_fzo[i]), _ng_tip[i])
			if two and not there and line < 2.0 * m and d == Vector2.ZERO:
				d = _cur.n * side * (2.0 * m - line)   # (twice the edge's room: the line is last tick's, and it turns quickly as they pass one another)
			if d.length() < 0.25:
				break
			c = Vector3(SimWrap.wrap(c.x - d.x / c.z), c.y + d.y / c.z, c.z)
		var by := Vector2(SimWrap.sdx(o.x, c.x), c.y - o.y).limit_length((float(_tw_by[i]) + (throw_whole if opens else CamParams.TW_KEEP)) * vw / maxf(c.z, 0.001))
		if opens and i != _tw_slot and _tw_last[i] != null:   # (the one view was going after the thrown one; this half stays with the other: from the one pace to the other over a few ticks)
			var turn: Vector2 = Vector2(SimWrap.sdx(_tw_last[i].x, o.x + by.x), o.y + by.y - _tw_last[i].y) * c.z / vw - _tw_v[i]
			by += (turn.limit_length(CamParams.TW_PACE) - turn) * vw / maxf(c.z, 0.001)
		if there and _tw_open == Vector3.ZERO and _tw_one == Vector2.ZERO:
			# (what pushed him goes a little a tick, and is gone as the two halves are one)
			var left: Vector2 = Vector2(_tw_was[i]).move_toward(by, CamParams.TW_KEEP * vw / maxf(c.z, 0.001))
			by = left * minf(1.0, _smootherstep(sep) / maxf(_smootherstep(_tw_sep), 0.0001))
		_tw_was[i] = by
		_tw_by[i] = by.length() * c.z / vw
		if not two:
			_tw_one = Vector2.ZERO if alone else by
		if by != Vector2.ZERO or c.z != o.z:
			_od[i] = Vector3(SimWrap.wrap(o.x + by.x), clampf(o.y + by.y, CamParams.CAM_Y_MIN, SimConst.CEILING), c.z)
			_outs[i] = Vector3(_od[i].x, _od[i].y, _outs[i].z * c.z / o.z)
			tw_keeps += 1
		var now := Vector2(_od[i].x, _od[i].y)
		_tw_v[i] = Vector2(SimWrap.sdx(_tw_last[i].x, now.x), now.y - _tw_last[i].y) * _od[i].z / vw if _tw_last[i] != null else Vector2.ZERO
		_tw_last[i] = now
		if not two and not alone:
			_tw_v[1 - i] = _tw_v[i]
			_tw_last[1 - i] = now
		if not two and not alone and i == 0:
			# (the half that isn't drawn yet stands where the one view does, so the picture between two ticks goes on from there as the split opens)
			var h: Vector3 = _outs[1]
			_tw_open = Vector3(SimWrap.sdx(h.x, _outs[0].x), _outs[0].y - h.y, log(_outs[0].z / maxf(h.z, 0.0001)))
			_outs[1] = _outs[0]
			_od[1] = _od[0]
			_fzo[1] = _fzo[0]
			_tw_was[1] = Vector2.ZERO
	_tw_sep = sep


## throw-soon: how far the bodies are to go on the screen (d) so that the thrown one is still inside `throw_soon` ticks from now, at the pace he has: he is held for a few ticks with
## it, and the move uses them. Never further than leaves both, as they are now (all), inside the edges by m.
func _tw_sooner(cam: Vector3, d: Vector2, m: float, all: Rect2, fzo: float, tip: float) -> Vector2:
	var f = _F[_tw_slot]
	if f.state != "launched":
		return d
	var go: Vector2 = Vector2(float(f.vx), -float(f.vy)) * DT * throw_soon * cam.z
	var out := Vector2.ZERO
	for q in _tw_ends(cam, f, fzo, tip):
		var to: Vector2 = q + go
		out.x = maxf(out.x, m - to.x) if go.x < 0.0 else minf(out.x, vw - m - to.x)
		out.y = maxf(out.y, m - to.y) if go.y < 0.0 else minf(out.y, vh - m - to.y)
	out.x = minf(out.x, maxf(vw - m - all.end.x, 0.0)) if go.x < 0.0 else maxf(out.x, minf(m - all.position.x, 0.0))
	out.y = minf(out.y, maxf(vh - m - all.end.y, 0.0)) if go.y < 0.0 else maxf(out.y, minf(m - all.position.y, 0.0))
	return Vector2(out.x if absf(out.x) > absf(d.x) else d.x, out.y if absf(out.y) > absf(d.y) else d.y)


## throw-wide: whether fighter i is whole in the other half's picture, `room` clear of the line between them.
func _tw_over(i: int, room: float) -> bool:
	var o: Vector3 = _od[1 - i]
	if i == 0:
		o = Vector3(SimWrap.wrap(o.x + float(_tw_was[1].x)), o.y + float(_tw_was[1].y), o.z)   # (the other half's push, last tick's: its own comes after)
	var side: float = 1.0 if i == 0 else -1.0
	for q in _tw_ends(o, _F[i], float(_fzo[1 - i]), _ng_tip[1 - i]):
		if q.x < 0.0 or q.x > vw or q.y < 0.0 or q.y > vh or side * (q - _cur.c).dot(_cur.n) < room:
			return false
	return true


## How much further across than the flat sum body b is drawn: on its own ray from the planet's middle. (_gk is 1 in a one on one, whose picture is as round.)
func _tw_gk(b) -> float:
	return 1.0 + (float(b.y) + CamParams.CHEST) * TAU / SimConst.W


## Whether one of the two is off the picture as it is drawn, across or up and down.
func _tw_lost() -> bool:
	for f in _F.slice(0, 2):
		if absf(SimWrap.sdx(_mx, f.x)) * _tw_gk(f) * _mz > 0.5 * vw:
			return true
		var py: float = vh * CamParams.PLANE_Y - (float(f.y) + CamParams.CHEST - _my) * _mz
		if py < 0.0 or py > vh:
			return true
	return false


func _tw_tick(S: SimState) -> void:
	if _tw_t < 0.0:
		return
	var A = _F[0]
	var B = _F[1]
	var d: float = SimWrap.sdx(A.x, B.x)
	var ga: float = _tw_gk(A)   # (the planet is drawn round: high up they are drawn further apart than the flat sum has them, a tenth here)
	var gb: float = _tw_gk(B)
	var gap: float = absf(d) * maxf(ga, gb)
	var hurt: bool = A.state in ["launched", "down"] or B.state in ["launched", "down"]
	var gone: float = time - _tw_t
	_tw_up = 0.0 if hurt else _tw_up + DT
	var fill: float = lerpf(CamParams.TW_FILL, CamParams.TW_EASE, smoothstep(0.0, CamParams.TW_REST, _tw_up))
	if hurt or gone < CamParams.TW_ZOOM or _tw_gap - gap >= CamParams.TW_CLOSING * DT:
		_tw_down = time
	_tw_part = lerpf(_tw_part, (gap - _tw_gap) / DT, 0.3) if _tw_gap > 0.0 else 0.0
	_tw_gap = gap
	var dy: float = _pair_dy(A, B)
	_tw_rise = lerpf(_tw_rise, (dy - _tw_dy) / DT, 0.3) if _tw_dy >= 0.0 else 0.0
	_tw_dy = dy
	if split_wanted and sep >= 0.999:
		_tw_t = -1.0   # (the split has the screen)
		return
	# done when the ordinary one view, by its own rule, holds them both again without the split it opens for a pair too far apart
	var near: bool = gone >= CamParams.TW_ZOOM and not hurt and zoom_u(vw, vh, absf(d), _pair_dy(A, B), maxf(A.tier, B.tier)) * CamParams.BODY_H / vh_s > _r_merge() and gap * _mz <= (CamParams.TW_EASE + 0.02) * vw
	if near or solo_kind != "" or fold_active or S.game.clash != null or (_pk_phase != "" and _pk_phase != "back") or gone > CamParams.TW_MOST or time - _tw_down > CamParams.TW_AFTER:
		_tw_t = -1.0
		return
	# up and down the same way: where the throw will have them, held while he flies
	if gone < 0.1:
		_tw_h = maxf(_tw_h, dy + maxf(0.0, (float(B.vy) - float(A.vy)) * (1.0 if B.y - A.y >= 0.0 else -1.0)) * CamParams.TW_AHEAD)
	elif dy > _tw_h or gone < CamParams.TW_ZOOM or hurt:
		_tw_h = maxf(_tw_h, dy)
	else:
		_tw_h += (dy - _tw_h) * (1.0 - exp(-DT / CamParams.TW_BACK))
	if gone < 0.1:
		_tw_d = maxf(_tw_d, minf(SimConst.HALF, gap + maxf(0.0, (float(B.vx) - float(A.vx)) * signf(d)) * CamParams.TW_AHEAD))   # (his pace at the throw: it falls off from there)
	elif gap > _tw_d or gone < CamParams.TW_ZOOM or hurt:
		_tw_d = maxf(_tw_d, gap)
	else:
		_tw_d += (gap - _tw_d) * (1.0 - exp(-DT / CamParams.TW_BACK))
	var z: float = minf(fill * vw / maxf(_tw_d, 1.0), CamParams.TW_TALL * vh / maxf(maxf(_tw_h, dy + maxf(0.0, _tw_rise) * CamParams.TW_LOOK), 1.0))
	var small: float = minf(CamParams.TW_SMALL * vh_s / CamParams.BODY_H, _tw_from.z)   # (a struggle far apart is smaller than that already: from there it goes no wider, and never in)
	# a throw too long for that size: the split opens while both are still in the one view, which holds where it is until the halves have the screen
	if not split_wanted and gone >= 0.1 and (CamParams.TW_FILL * vw / maxf(gap + _tw_part * CamParams.TW_LOOK, 1.0) < small or CamParams.TW_TALL_MOST * vh / maxf(dy + _tw_rise * CamParams.TW_LOOK, 1.0) < small):
		_tw_far = true
	z = clampf(z, maxf(z_min(vw), small), _tw_from.z)
	var w: float = _smootherstep(clampf((time - _tw_t) / (CamParams.TW_PAN * _tw_quick), 0.0, 1.0))
	var wz: float = smoothstep(0.0, CamParams.TW_ZOOM * _tw_quick, time - _tw_t)   # (the quicker start: it uses the ticks he is still held)
	var my: float = clampf((A.y + B.y) * 0.5 + 40.0, CamParams.CAM_Y_MIN, SimConst.CEILING - CamParams.CAM_Y_TOP)
	# (thrown from close up he is at the edge a few ticks after he leaves: the picture goes ahead of him while he is still held, as far as keeps them both)
	var lead: Vector2 = Vector2(float(A.vx) + float(B.vx), float(A.vy) + float(B.vy)) * 0.5 * CamParams.TW_LEAD * (1.0 - _tw_quick) / (1.0 - CamParams.TW_NEAR)
	var free := Vector2(maxf(0.0, CamParams.TW_LEAD_MOST * vw / maxf(_mz, 0.001) - gap * 0.5), maxf(0.0, CamParams.TW_LEAD_TALL * vh / maxf(_mz, 0.001) - dy * 0.5))
	lead = lead.clamp(-free, free)
	_mx = SimWrap.wrap(_tw_from.x + SimWrap.sdx(_tw_from.x, SimWrap.wrap(A.x + d * gb / (ga + gb) + lead.x)) * w)
	_my = lerpf(_tw_from.y, clampf(my + lead.y, CamParams.CAM_Y_MIN, SimConst.CEILING - CamParams.CAM_Y_TOP), w)
	_mz = exp(lerpf(log(_tw_from.z), log(z), wz))


func _merged_target(S: SimState) -> Vector3:
	if fold_active:
		var fit: float = minf(vw, vh) / (CamParams.FOLD_FIT * maxf(_fold.z, 1.0))
		return Vector3(_fold.x, _fold.y, clampf(fit, z_min(vw), _zcap()))
	var A = _F[0]
	var B = _F[1]
	var d: float = SimWrap.sdx(A.x, B.x)
	var mx: float = A.x + d * 0.5
	var my: float = clampf((A.y + B.y) * 0.5 + 40.0, CamParams.CAM_Y_MIN, SimConst.CEILING - CamParams.CAM_Y_TOP)
	var ahead: float = minf(SimConst.HALF, absf(d) + maxf(0.0, _sep_rate) * CamParams.ZOOM_OUT_LOOKAHEAD)
	var dy_pair: float = _pair_dy(A, B)
	var y_mid: float = (A.y + B.y) * 0.5
	if _bc_on and _lg_slot < 0 and not _lg_rel:
		mx = _bcx
		y_mid = _bcy
		my = clampf(y_mid + 40.0, CamParams.CAM_Y_MIN, SimConst.CEILING - CamParams.CAM_Y_TOP)
	if _lg_slot >= 0 or _lg_rel:
		# A zip out and back: the frame is the box the zip will use (the pair at the cue, widened to the exit and the bow at
		# the blow), so the zoom stays and the focus sits where the pair will be, not where the zipper is.
		ahead = minf(SimConst.HALF, float(_lg_f[1]))
		mx = _lg_mid + float(_lg_f[0])
		dy_pair = maxf(dy_pair, float(_lg_f[3]))
		y_mid = float(_lg_f[2])
		my = clampf(y_mid + 40.0, CamParams.CAM_Y_MIN, SimConst.CEILING - CamParams.CAM_Y_TOP)
	if time >= _dbl_contact - DT and time < _dbl_until:
		ahead = maxf(ahead, CamParams.DOUBLE_SLIDE_SPAN)   # the pull-back starts at the contact, to hold both slides (6 bh each way)
	var many_z: float = 0.0
	_tgf_vpull = 0.0
	_many_marks = []
	if (many_framing or _horde) and _F.size() > 2:
		var ms: Dictionary = _many_set(S, mx, ahead, dy_pair, y_mid)
		mx = float(ms["mx"])
		ahead = float(ms["ahead"])
		dy_pair = float(ms["dy"])
		y_mid = float(ms["y_mid"])
		my = clampf(y_mid + 40.0, CamParams.CAM_Y_MIN, SimConst.CEILING - CamParams.CAM_Y_TOP)
		many_z = CamParams.MANY_PIX_FLOOR / CamParams.BODY_H
	var sv_hold: bool = struggle_one_view and S.game.clash != null and _beam_trial_on()   # (the trial's struggle: one view, as wide as it must be, so no pixel floor)
	_sv_hold = sv_hold
	var z: float = zoom_u(vw, vh, ahead, dy_pair, maxf(A.tier, B.tier), _m(), not sv_hold)
	var mult: float = maxf(_push_mult(0), _push_mult(1)) * _intro_mult()
	if _st_w > 0.0:
		# the struggle: the focus leans toward the meeting point, and the view tightens as the decision nears (all of it eased in and out by _st_w)
		var sw_st: float = smoothstep(0.0, 1.0, _st_w)
		var ca = _F[_st_a]
		var cd = _F[_st_d]
		var meet: float = SimWrap.wrap(ca.x + _st_mid * SimWrap.sdx(ca.x, cd.x))
		var shift: float = CamParams.STRUGGLE_FOCUS * sw_st * SimWrap.sdx(mx, meet)
		# the lean never takes a fighter toward the edge of the one view (a fighter lost off its edge opens the split): both stay inside 0.42 of the width
		var half_free: float = 0.42 * vw / maxf(z * mult, 0.001)
		var d_a: float = SimWrap.sdx(mx, ca.x)
		var d_d: float = SimWrap.sdx(mx, cd.x)
		var lo_s: float = maxf(d_a, d_d) - half_free
		var hi_s: float = minf(d_a, d_d) + half_free
		shift = clampf(shift, lo_s, hi_s) if lo_s <= hi_s else 0.0
		mx = SimWrap.wrap(mx + shift)
		var lean: float = absf(_st_mid - 0.5) * 2.0
		var frac: float = clampf((time - _st_t0) / maxf(_st_t1 - _st_t0, 0.5), 0.0, 1.0)
		# the shot grammar (2026-10-23): a slow push in as the struggle builds, over its whole time, then the release
		var tight: float = CamParams.STRUGGLE_PUSH * smoothstep(0.3, 0.9, lean) + CamParams.STRUGGLE_BUILD * smoothstep(0.0, 1.0, frac)
		var d_far: float = maxf(absf(SimWrap.sdx(mx, ca.x)), absf(SimWrap.sdx(mx, cd.x)))
		var tight_cap: float = maxf(0.0, 0.44 * vw / maxf(d_far * z * mult, 1.0) - 1.0)   # the tightening leaves both fighters inside 0.44 of the width
		var rel_w: float = sw_st if _st_on else _st_w * _st_w   # the release lets go fast and lands soft (an ease out), the build eased both ways
		mult *= 1.0 + minf(tight * rel_w * (0.5 if flash_reduced else 1.0), tight_cap)
		# The brink: the meeting point and the fighter about to lose, closer; the winner may go off the edge, his beam comes in from it.
		var w_b: float = _brink_w
		if w_b > 0.0:
			var loser = cd if _st_mid > 0.5 else ca
			var d_lm: float = SimWrap.sdx(meet, loser.x)
			var cx_b: float = SimWrap.wrap(meet + d_lm * 0.5)
			var span_b: float = absf(d_lm) + 2.0 * CamParams.BODY_H
			var z_b: float = CamParams.STRUGGLE_BRINK_FILL * vw / maxf(span_b, 1.0)
			var my_b: float = clampf(loser.y + 40.0, CamParams.CAM_Y_MIN, SimConst.CEILING - CamParams.CAM_Y_TOP)
			if throw_wide:
				# (one high above the other: no closer than holds them both up and down. Reckoned across alone, it had both off the picture as the throw began)
				z_b = minf(z_b, CamParams.TW_TALL_MOST * vh / maxf(dy_pair, 1.0))
				var slack: float = maxf(0.0, (CamParams.TW_TALL_MOST * vh / maxf(maxf(z_b, z * mult), 0.001) - dy_pair) * 0.5)
				my_b = clampf(my_b, my - slack, my + slack)
			mx = SimWrap.wrap(mx + SimWrap.sdx(mx, cx_b) * w_b)
			my = lerpf(my, my_b, w_b)
			var z_now: float = z * mult
			if z_b > z_now:
				mult *= exp(log(z_b / z_now) * w_b)
			brink_ticks += 1
	if solo_kind == "ko":
		pass
	var pz: float = _ng_size[0] / _pitch_short(_pitch_now)
	var gov_m: float = 1.0
	if A.state != "launched" and B.state != "launched":
		gov_m = _scroll_gov(maxf(_vsm_m, _gov_armed()), z * pz)   # the picture's scale is the zoom times the pitch's: that is what the scenery crosses at
	_gov_bind_m = gov_m < 0.999
	z = clampf(z * mult * pz * _wide_mult() * _scape_mult() * _turn_mult() * gov_m, z_min(vw) if sv_hold else maxf(z_min(vw), maxf(CamParams.R_FLOOR * vh_s / CamParams.BODY_H, many_z) * pz), _zcap() * pz * (1.0 + CamParams.TIER_PUSH))
	if _ant_w > 0.001 and _st_w <= 0.0 and not fold_active and _lg_slot < 0 and not _lg_rel:
		# anticipation: toward the coming contact, both fighters kept inside 0.42 of the width
		var sh_a: float = CamParams.ANT_SHIFT * _ant_w * SimWrap.sdx(mx, _ant_x)
		var hf_a: float = 0.42 * vw / maxf(z, 0.001)
		var da_a: float = SimWrap.sdx(mx, A.x)
		var db_a: float = SimWrap.sdx(mx, B.x)
		var lo_a: float = maxf(da_a, db_a) - hf_a
		var hi_a: float = minf(da_a, db_a) + hf_a
		mx = SimWrap.wrap(mx + (clampf(sh_a, lo_a, hi_a) if lo_a <= hi_a else 0.0))
		z *= 1.0 + CamParams.ANT_PUSH * _ant_w * _ant_pw
	z *= _pc_zoom   # the pace's size: a little wider when calm and after a peak, a little tighter at one
	if close_brawl:
		# The two of them are locked and near: come in, as the brawl's own shot. Eased both ways, and a launch's own framing takes over as he leaves.
		var locked: bool = A.state == "locked" and B.state == "locked" and absf(SimWrap.sdx(A.x, B.x)) < CamParams.CLOSE_GAP and solo_kind == "" and not fold_active
		_cb_w = minf(1.0, _cb_w + DT / CamParams.CLOSE_IN) if locked else maxf(0.0, _cb_w - DT / CamParams.CLOSE_OUT)
		if _cb_w > 0.0:
			var r_here: float = z * CamParams.BODY_H / vh_s
			var tier_k: float = 1.0 - CamParams.REF_TIER * (maxf(float(A.tier), float(B.tier)) - 1.0)
			var r_to: float = CamParams.CLOSE_R * m_close() * tier_k
			if r_to > r_here:
				z *= exp(log(r_to / r_here) * smoothstep(0.0, 1.0, _cb_w))
	if _rd_on(0) and _rd_on(1) and not sv_hold:
		z = maxf(z, _read_z(ahead, dy_pair))
	elif _rd_rel > 0.0 and not sv_hold:
		var z_rd: float = maxf(z, _read_z(ahead, dy_pair))   # (letting go: see _rd_rel)
		z = exp(lerpf(log(z), log(z_rd), smoothstep(0.0, 1.0, _rd_rel)))
	if _scape_t >= 0.0 and _scape_w > 0.0:
		# the landscape shot leans toward the new ground or the landmark, both fighters kept inside 0.42 of the width
		# (by the zoom the picture has, while it is coming in to z: z may rise a third in a tick as the readable floor comes back, and the lean,
		# cut back at once for the tighter picture, swung it a tenth of the width in three ticks; now it goes back as the zoom comes in)
		var z_l: float = maxf(minf(z, _mz), 0.001)
		var sh_l: float = CamParams.SCAPE_LEAN * vw / z_l * smoothstep(0.0, 1.0, _scape_w) * _scape_side
		var hf_l: float = 0.42 * vw / z_l
		var da_l: float = SimWrap.sdx(mx, A.x)
		var db_l: float = SimWrap.sdx(mx, B.x)
		var lo_l: float = maxf(da_l, db_l) - hf_l
		var hi_l: float = minf(da_l, db_l) + hf_l
		mx = SimWrap.wrap(mx + (clampf(sh_l, lo_l, hi_l) if lo_l <= hi_l else 0.0))
	if swing_gesture > 0.0:
		# the swing leans toward what is arriving, both fighters kept inside 0.42 of the width
		var sh_w: float = CamParams.SWING_LEAN * vw / maxf(z, 0.001) * smoothstep(0.0, 1.0, swing_gesture) * _sw_sign
		var hf_w: float = 0.42 * vw / maxf(z, 0.001)
		var da_w: float = SimWrap.sdx(mx, A.x)
		var db_w: float = SimWrap.sdx(mx, B.x)
		var lo_w: float = maxf(da_w, db_w) - hf_w
		var hi_w: float = minf(da_w, db_w) + hf_w
		mx = SimWrap.wrap(mx + (clampf(sh_w, lo_w, hi_w) if lo_w <= hi_w else 0.0))
	if _mlead != 0.0 and not fold_active and _lg_slot < 0 and not _lg_rel and _st_w <= 0.0:
		# the lead, kept so that both fighters stay inside the middle MERGED_LEAD_KEEP of the width at this zoom
		var half_k: float = 0.5 * CamParams.MERGED_LEAD_KEEP * vw / maxf(z, 0.001)
		var da_l: float = SimWrap.sdx(mx, A.x)
		var db_l: float = SimWrap.sdx(mx, B.x)
		var lo_l: float = maxf(da_l, db_l) - half_k
		var hi_l: float = minf(da_l, db_l) + half_k
		if lo_l <= hi_l:
			mx = SimWrap.wrap(mx + clampf(_mlead, lo_l, hi_l))
	if target_frame and _horde and not fold_active:
		_tgf_pf = maxf(_tgf_vpf(z), _tgf_pf - DT / CamParams.TARGET_KEEP_RELEASE)   # w12-target-frame-keep: in at once, out over a second
	else:
		_tgf_pf = 0.0
	if _pitch_shot == 0.0 and vkeep:   # (the height tilt alone: the keep as level; its few hundredths of the height are the band's room)
		# The pair's midpoint sits at 0.7 of the height, and the zoom may be held closer than the fit (the readable size, a push): then a
		# pair far apart in height put the lower one at 0.93, a hair from the edge that opens the split at once (0.96), and a 39-unit
		# settle as he landed opened it 19 ticks after it merged (chase_rush_check, the energy model). Both chests are kept inside
		# VKEEP_TOP to VKEEP_BOT of the height, centred if they can't be; the target moves only as they do, and the camera eases to it.
		var ch_lo: float = minf(A.y, B.y) + CamParams.CHEST
		var ch_hi: float = maxf(A.y, B.y) + CamParams.CHEST
		# w12-target-frame-keep: the players come first. A held target pulls the height (through _many_set) and widens the zoom target, but the
		# one view zooms out at its eased rate, so kept at the target zoom a target far above (or below) put the player's chest past the band at the
		# zoom shown (0.94 of the height; the w11 look pair). While a held target pulls the height, the band is measured at the tighter of the
		# target zoom and the zoom shown, by the frame's own pull (_tgf_vpf, 0 to 1, eased with it), so it never steps. Off, or no pull: as before.
		# The picture's momentum (_mass_stage, after this keep) may run past its aim by MASS_DEV of the width, and a held target moves the aim (it
		# carried the chest to 0.89 of the height, and to 0.91 while a target's weight eased in), so while a held target pulls the height the band
		# keeps up to that much further in (by _tgf_vpf: the frame's own move of the aim, up or across, over the momentum's room; the camera eases to
		# the new aim, so the picture never steps). Holding nobody, or only bodies the framing holds anyway, the band is as before: no change.
		var z_v: float = z
		var v_in: float = 0.0
		if target_frame and _horde and not fold_active:
			var pf_v: float = _tgf_pf
			if pf_v > 0.0:
				var z_sh: float = maxf(_mz, _cur.cam_z[0] if (_cur != null and _cur.cam_z.size() > 0) else _mz)
				z_v = exp(lerpf(log(maxf(z, 0.001)), log(maxf(z, z_sh)), pf_v))
				v_in = _tgf_vroom() * pf_v
		var my_max: float = ch_lo + (CamParams.VKEEP_BOT - v_in - CamParams.PLANE_Y) * vh / maxf(z_v, 0.001)
		var my_min: float = ch_hi - (CamParams.PLANE_Y - CamParams.VKEEP_TOP - v_in) * vh / maxf(z_v, 0.001)
		var my_k: float = clampf(my, my_min, my_max) if my_min <= my_max else (my_min + my_max) * 0.5
		my = clampf(my_k, CamParams.CAM_Y_MIN, SimConst.CEILING - CamParams.CAM_Y_TOP)
	if _pitch_shot != 0.0:
		# Put the pair's chest midpoint at 0.7 of the height, as the straight-on camera does: a few Newton steps on cam_y.
		var cwx: float = SimWrap.wrap(mx)
		var chest_y: float = y_mid + CamParams.CHEST
		var zmid: float = (float(A.z) + float(B.z)) * 0.5 - _fzm
		var cy: float = my
		for it in range(3):
			var s0: float = _proj(cwx, cy, z, _pitch_now, vw, vh, cwx, chest_y, zmid).y
			var s1: float = _proj(cwx, cy + 25.0, z, _pitch_now, vw, vh, cwx, chest_y, zmid).y
			var slope: float = (s1 - s0) / 25.0
			if absf(slope) < 1e-9:
				break
			cy += (vh * CamParams.PLANE_Y - s0) / slope
		# w12-target-frame-keep: pitched, the pair's middle sits at 0.7, and a held target pulls that middle (a target 10 bh above pitched the
		# view up 4 degrees and put the player's chest at 1.3 of the height, off the picture). While one pulls the players come first here too:
		# each chest, drawn at the tighter zoom as above, is kept inside the band with the same room, by the frame's own pull (_tgf_vpf).
		if target_frame and _horde and not fold_active:
			cy = _tgf_pitch_keep(S, cwx, cy, z, zmid, [A, B])
		my = clampf(cy, CamParams.CAM_Y_MIN, SimConst.CEILING - CamParams.CAM_Y_TOP)
	if sv_hold:
		# the trial's struggle: the shot's push as it asks, but never so far that a fighter leaves the one view (its own edge rule, FRAME_MARGIN, 3% in)
		var d_sv: float = maxf(absf(SimWrap.sdx(mx, float(A.x))), absf(SimWrap.sdx(mx, float(B.x))))
		z = clampf(minf(z, 0.97 * CamParams.FRAME_MARGIN * vw / maxf(d_sv, 1.0)), z_min(vw), z)
	if target_frame and _horde and not fold_active:
		mx = _target_keep(S, mx, z)
	else:
		_tgf_hsh = 0.0
		_tgf_sh = 0.0
	if _tw_slot >= 0 and _tw_t < 0.0:
		z = maxf(z, minf(CamParams.TW_SMALL * vh_s / CamParams.BODY_H, _tw_from.z))   # (throw-wide: behind the halves as they join, no smaller either)
	return Vector3(SimWrap.wrap(mx), my, z)


## pile-on-calm: one axis of the follower: the speed it wants (POC_OMEGA times the distance, but never more than it can stop from within
## the distance at its cap) on top of the goal's own speed, reached at no more than the cap a second. It brakes in time.
static func _poc_axis(err: float, v: float, gv: float, cap: float) -> float:
	var vd: float = gv + signf(err) * minf(CamParams.POC_OMEGA * absf(err), sqrt(2.0 * 0.8 * cap * absf(err)))
	return v + clampf((vd - v) * 4.0 * CamParams.POC_OMEGA, -cap, cap) * DT   # (4 omega: critically damped, no overshoot to turn back from)


## pile-on-calm: whether the switch acts now: a horde match with one seat in it (two players keep the rig as it was until fix 2:
## docs/camera/pile-on-camera.md).
func _poc_on() -> bool:
	if not (pile_calm and _horde):
		return false
	var seats_in: int = 0
	for s in range(mini(SimHorde.seats, _F_out.size())):
		if not bool(_F_out[s]):
			seats_in += 1
	return seats_in == 1


## calm-two (docs/camera/pile-on-two-players-plan.md, step 1): whether the calm picture acts with both seats in the match: the one view holds the
## two players in a shared box and nothing else moves it. The split is as it was, and so is each pane while it is open.
func _poc_two() -> bool:
	return calm_two and pile_calm and _horde and _F_out.size() >= 2 and not bool(_F_out[0]) and not bool(_F_out[1])


## calm-two: whether the calm view can't go on holding the two players: it holds them only by force (POC_TWO_FORCE), or they fill most of it
## (POC_TWO_STRAIN) and are flying apart. Standing that far apart isn't strain: the split, opened for it, would shut again and open for ever.
func _two_strained() -> bool:
	var need: float = _two_need()
	var z: float = exp(_poc_pos.z)
	if need * z > CamParams.POC_TWO_FORCE:
		return true
	if _sep_rate <= CamParams.POC_TWO_PARTING:
		return false
	# Flying apart, the zoom on the screen counts too: it comes out no faster than the comfort rate, so it trails the view's own, and a player left it
	# for 13 ticks. (Only then: as the split closes the screen is still tight, and two players standing apart would open it again, for ever.)
	if _cur != null and _cur.sep < 0.5:
		z = maxf(z, float(_cur.cam_z[0]))
	return need * z > CamParams.POC_TWO_STRAIN


## The height tilt (CamParams.HT_*): flying up, the one view tips down just enough to hold the horizon at ht_horizon of the height, never more than
## ht_cap degrees. The horizon is where a sight line from the camera grazes the planet (Rendering's true globe, radius SimField.R): the camera stands
## `dist` in front of the fighter plane and is raised by the tilt as it swings round the plane's middle (CameraRig), both in the sum (the probe's exact
## sum: docs/camera/runs/bc84fe09b/horizon). From the eye of the picture as it stands (the last frame's camera, over the ground or the sea under it),
## going down read HT_LEAD ahead by the lowest player's fall. The aim is smoothed (HT_TAU as it grows, HT_TAU_BACK as it falls), and the tilt follows it at
## most HT_RATE down and HT_RATE_BACK back, eased (HT_ACC, HT_ACC_BACK). It eases back to level in a split, a solo shot, the intro, on the strip ground
## (flat: no horizon to hold) and with the switch or the cap at 0.
func _ht_tick(S: SimState) -> void:
	var want: float = 0.0
	var own: float = 0.0   # (more-horizon: what a player's own climb needs)
	if height_tilt and ht_cap > 0.0 and curve and sep <= 0.001 and solo_kind == "" and not intro_active and _cur != null and _cur.cam_z.size() > 0:
		var z: float = float(_cur.cam_z[0])
		var cx: float = float(_cur.cam_x[0])
		var eye: float = float(_cur.cam_y[0]) + 0.2 * vh / z - maxf(WorldTerrain.groundY(S, cx), WorldWater.SEA_LEVEL)
		var fall: float = 0.0
		var lo: float = 1.0e18
		var me = null
		var here: int = 0
		for k in range(mini(SimHorde.seats if _horde else 2, _F.size())):
			var f = _F[k]
			if f == null or f.out:
				continue
			me = f
			here += int(not (_horde and k < _F_out.size() and bool(_F_out[k])))   # (alone in a Pile-On the empty seat holds the player once more)
			if float(f.y) < lo:
				lo = float(f.y)
				fall = minf(float(f.vy), 0.0)
		if lo < 1.0e17:
			want = _ht_want(eye + fall * CamParams.HT_LEAD, z)
			if more_horizon and mh_own and here == 1:
				own = _mh_climb(S, me, eye, fall, z)
		_mh_here = here
	_mh_goal = own
	_ht_goal += (want - _ht_goal) * (1.0 - exp(-DT / (CamParams.HT_TAU if want > _ht_goal else CamParams.HT_TAU_BACK)))
	var err: float = maxf(_ht_goal, _mh_goal) - ht
	var acc: float = CamParams.HT_ACC if err > 0.0 else CamParams.HT_ACC_BACK
	var vw_: float = signf(err) * minf(CamParams.HT_RATE if err > 0.0 else CamParams.HT_RATE_BACK, sqrt(2.0 * acc * absf(err)))   # (braked in time)
	if vw_ < 0.0:   # ... and braked for level itself, on the curve for steps of a tick (the speed it can still stop from in `ht`, its change capped at
		# HT_ACC_BACK a second): with the smooth curve a goal still falling let it reach 0 at 2 degrees a second and stop in one tick
		var lb: float = CamParams.HT_ACC_BACK * DT * 0.5
		vw_ = maxf(vw_, -(sqrt(lb * lb + 2.0 * CamParams.HT_ACC_BACK * ht) - lb))
	var gather: float = CamParams.HT_ACC
	if _mh_goal > ht:
		var climb: float = minf(CamParams.MH_OWN_RATE, sqrt(2.0 * CamParams.HT_ACC_BACK * (_mh_goal - ht)))   # (braked in time)
		if climb > vw_:
			vw_ = climb
			gather = CamParams.MH_OWN_ACC
	var dv: float = (gather if vw_ > _ht_v and _ht_v >= 0.0 else CamParams.HT_ACC_BACK) * DT
	_ht_v += clampf(vw_ - _ht_v, -dv, dv)
	ht = maxf(ht + _ht_v * DT, 0.0)
	if ht == 0.0 and want == 0.0 and _ht_goal < 0.01:
		_ht_v = 0.0
		_ht_goal = 0.0


## near-ground: the most of near land's asks. Each half of a split reads the land between its lens and its fighter, NG_READS places a tick: the width of its picture
## and as far ahead as its camera goes in NG_LEAD, in rows from the fighters to under the lens, and while the world turns, as many again on the land the turn
## brings within that time. The highest of each row is kept a little over a second. What that land asks is a goal that goes up at once and comes down only after
## NG_HOLD, slowly, to a little over what is asked then; the tilt follows it, eased, from where the picture stands. On its way up it goes no higher than is still
## asked (a run's first ticks ask from too close a picture). One picture: one tilt, both halves' the same. The land is read, never written.
func _ng_tick(S: SimState) -> void:
	_ng_tip = PackedFloat64Array([0.0, 0.0])
	_ng_size = PackedFloat64Array([1.0, 1.0])
	if not near_ground or _cur == null:
		return
	var f: PackedFloat64Array = CamPlaces.frame_of(S)
	if f.is_empty():
		return   # (the strip's ground has nothing beside the line to read)
	var nr: int = CamParams.NG_ROWS.size()
	if _ng_top.size() != 2 * nr * CamParams.NG_SLOTS:
		_ng_top.resize(2 * nr * CamParams.NG_SLOTS)
		_ng_top.fill(-1.0e9)
	var slot: int = int(time / CamParams.NG_SLOT) % CamParams.NG_SLOTS
	if slot != _ng_slot:
		_ng_slot = slot
		for k in range(2 * nr):
			_ng_top[k * CamParams.NG_SLOTS + slot] = -1.0e9
	var one: bool = sep <= 0.001
	if one and _ng[0] != _ng[1]:   # the halves have joined: one tilt from here, where the picture stands
		for a in [_ng, _ng_v, _ng_goal]:
			a[0] = 0.5 * (a[0] + a[1])
			a[1] = a[0]
	var level: float = _pitch_now
	var rest: float = level - CamParams.NG_SOFT   # as low as it goes: from here _ng_over gives the level tilt itself, and the way up starts at once
	var asks: bool = not intro_active and not fold_active and _ov_kind == ""   # (a cut-in's camera is its own, for a moment: what was asked stands)
	for i in range(1 if one else 2):
		if asks:
			_ng_read(S, f, i)
		var want: float = _ng_want(i, CamParams.NG_CLEAR.x) if not intro_active and not fold_active else CamParams.NG_LOW
		var ask: float = minf(want + (CamParams.NG_ROOM if want > 0.0 else 0.0), CamParams.NG_CAP)
		var acc: float = CamParams.NG_ACC_TURN if _ng_turn else CamParams.NG_ACC
		var brake: float = 2.0 * CamParams.NG_ACC * CamParams.NG_BRAKE   # (one brake for both: a turn that ends on the way up changes nothing)
		if want > _ng_goal[i]:
			_ng_goal[i] = ask
			_ng_t[i] = 0.0
		else:
			if want > 0.0 and _ng[i] < _ng_goal[i]:   # still on its way up: no higher than is asked now, or than it can stop at
				_ng_goal[i] = maxf(ask, minf(_ng_goal[i], _ng[i] + maxf(_ng_v[i], 0.0) * _ng_v[i] / brake))
			if want > _ng_goal[i] - 2.0 * CamParams.NG_ROOM:
				_ng_t[i] = 0.0
			else:
				_ng_t[i] += DT
				if _ng_t[i] > (CamParams.NG_HOLD.y if want > 0.0 else CamParams.NG_HOLD.x):
					_ng_goal[i] = maxf(ask, _ng_goal[i] - CamParams.NG_DOWN * DT)
		if _ng[i] <= rest:
			_ng[i] = rest
			_ng_v[i] = maxf(_ng_v[i], 0.0)
			if _ng_goal[i] <= rest:
				_ng_v[i] = 0.0
				continue
		var err: float = _ng_goal[i] - _ng[i]
		var go: float = signf(err) * minf(minf(CamParams.NG_UP if err > 0.0 else CamParams.NG_DOWN, sqrt(brake * absf(err))), absf(err) / DT)   # (braked in time)
		_ng_v[i] += clampf(go - _ng_v[i], -acc * DT, acc * DT)
		_ng[i] += _ng_v[i] * DT
	if one:
		for a in [_ng, _ng_v, _ng_goal, _ng_t, _ng_line, _ng_x, _ng_pace]:
			a[1] = a[0]
		for k in range(nr * CamParams.NG_SLOTS):
			_ng_top[nr * CamParams.NG_SLOTS + k] = _ng_top[k]
	# one tilt for what both halves share, and what each has beyond it, in as the halves open
	_pitch_now = _ng_over(level, 0.5 * (_ng[0] + _ng[1]))
	if not one:
		for i in range(2):
			_ng_tip[i] = (_ng_over(level, _ng[i]) - _pitch_now) * _smootherstep(sep)
	for i in range(2):
		_ng_size[i] = 1.0 + CamParams.NG_SIZE * maxf(sin(deg_to_rad(_pp(i))) - sin(deg_to_rad(level)), 0.0)


## The larger of a tilt and near land's, meeting over NG_SOFT.
func _ng_over(a: float, b: float) -> float:
	var h: float = maxf(CamParams.NG_SOFT - absf(a - b), 0.0) / CamParams.NG_SOFT
	return maxf(a, b) + h * h * CamParams.NG_SOFT * 0.25


## This tick's places for half i, taken in turn so that each row is covered evenly from the first tick on (steps of the golden ratio).
func _ng_read(S: SimState, f: PackedFloat64Array, i: int) -> void:
	var z: float = maxf(float(_cur.cam_z[i]), 0.001)
	var dist: float = vh / (2.0 * z * CamParams.TAN_HALF_FOV)
	var cam: float = float(_cur.cam_x[i])
	if not is_nan(_ng_x[i]):
		var v: float = SimWrap.sdx(_ng_x[i], cam) / DT
		if absf(v) < 60000.0:   # (a cut isn't a pace)
			_ng_pace[i] += (v - _ng_pace[i]) * (1.0 - exp(-DT / 0.15))
	_ng_x[i] = cam
	# in a half: round its own fighter, half as wide
	var h: float = _smootherstep(sep)
	var mid: float = SimWrap.wrap(cam + SimWrap.sdx(cam, _F[i].x) * h)
	var ahead: float = _ng_pace[i] * CamParams.NG_LEAD
	var body: float = float(_F[i].vx) * CamParams.NG_LEAD if h > 0.5 else 0.5 * (float(_F[0].vx) + float(_F[1].vx)) * CamParams.NG_LEAD
	if absf(body) > absf(ahead):
		ahead = clampf(body, -20000.0, 20000.0)   # (a dash's first ticks: the camera hasn't its pace yet)
	var nr: int = CamParams.NG_ROWS.size()
	# the world turning: the line some way into the turn, another moment each tick, round a point that goes with the fighter it's under (docs/director/turning-point.md)
	var turn: Dictionary = CamPlaces.swing_of(S)
	var togo: float = float(turn.get("toGo", 0.0))
	var from: PackedFloat64Array = f
	if togo == 0.0:   # (a launch's turn waits for its hit's pause to end: the pause is the lens's head start)
		var next: Dictionary = CamPlaces.swing_next(S)
		if not next.is_empty():
			togo = float(next.deg)
			from = CamPlaces.on_line(f, float(next.x))
			from.append(float(next.x))
	_ng_turn = togo != 0.0
	var then: PackedFloat64Array = f
	var then_s: float = 0.0
	if togo != 0.0:
		then_s = CamParams.NG_LEAD * fposmod(float(_ng_k) * 0.7548776662, 1.0)
		var v0: float = 0.0
		for k in range(2):
			if absf(SimWrap.sdx(from[6], _F[k].x)) < 0.5 * CamParams.BODY_H + absf(float(_F[k].vx)) * DT:
				v0 = float(_F[k].vx)
				break
		then = CamPlaces.ahead(from, togo, maxf(absf(float(turn.get("rate", 0.0))), CamParams.NG_TURN), v0, then_s)
	for n in range(CamParams.NG_READS * (2 if togo != 0.0 else 1)):
		_ng_k += 1
		var row: int = _ng_k % (nr + 1)
		var t: float = 0.0 if row == nr else float(CamParams.NG_ROWS[row])
		var half: float = maxf(0.5 * vw / z * lerpf(1.0, 0.5, h) * (1.0 - t), 2.0 * CamParams.BODY_H)
		var u: float = fposmod(float(_ng_k) * 0.6180339887, 1.0)
		var x: float
		if row == nr:   # the fighters' own ground: the middle of the picture, no land ahead
			x = mid + half * (u - 0.5)
		else:
			x = mid + lerpf(minf(-half, -half + ahead), maxf(half, half + ahead), u)
		var g: PackedFloat64Array = f
		if n >= CamParams.NG_READS and row < nr:
			g = then
			x = mid + ahead / CamParams.NG_LEAD * then_s + half * (2.0 * u - 1.0)
		var top: float = CamPlaces.land_top(S, g, SimWrap.wrap(x), t * dist)
		if row == nr:
			_ng_line[i] = top if is_nan(_ng_line[i]) else _ng_line[i] + (top - _ng_line[i]) * 0.1
		else:
			var at: int = (i * nr + row) * CamParams.NG_SLOTS + _ng_slot
			_ng_top[at] = maxf(_ng_top[at], top - t * t * dist * dist * PI / SimConst.W)   # (the planet's curve takes it down by z^2 / 2R)


## The least tilt, degrees, that has half i's lens over the land it has read: `low` body heights over land no higher than the fighters' own, NG_CLEAR.y over land a
## body height higher, and high enough that at most NG_PRESSED of it is held down. Under 0: the lens could be lower.
func _ng_want(i: int, low: float) -> float:
	if _ng_top.is_empty() or is_nan(_ng_line[i]):
		return CamParams.NG_LOW
	var z: float = maxf(float(_cur.cam_z[i]), 0.001)
	var dist: float = vh / (2.0 * z * CamParams.TAN_HALF_FOV)
	var eye: float = float(_cur.cam_y[i]) + (CamParams.PLANE_Y - 0.5) * vh / z   # the lens with no tilt; tipped by p it is dist x sin(p) higher
	var own: float = _ng_line[i]
	var bh: float = CamParams.BODY_H
	var need: float = -1.0e9
	var nr: int = CamParams.NG_ROWS.size()
	for r in range(nr):
		var top: float = -1.0e9
		for q in range(CamParams.NG_SLOTS):
			top = maxf(top, _ng_top[(i * nr + r) * CamParams.NG_SLOTS + q])
		if top < -1.0e8:
			continue
		need = maxf(need, top + bh * lerpf(low, CamParams.NG_CLEAR.y, clampf((top - own) / bh, 0.0, 1.0)))
		var over: float = top - own - CamParams.NG_PRESSED * bh
		if r > 0 and over > 0.0:
			var t: float = CamParams.NG_ROWS[r]
			need = maxf(need, own + over / t + CamParams.NG_FORE_DROP * dist)
	if need < -1.0e8:
		return CamParams.NG_LOW
	return clampf(rad_to_deg(asin(clampf((need - eye) / dist, -1.0, 1.0))), CamParams.NG_LOW, CamParams.NG_CAP)


## near-ground: a low shot's angle (negative, on top of the height tilt), no lower than keeps the lens NG_CLEAR.y over the land and the fighters' ground NG_LOOK under level.
func _ng_low(deg: float, i: int = 0) -> float:
	if not near_ground or _cur == null or _ng_top.is_empty() or is_nan(_ng_line[i]):
		return deg
	var z: float = maxf(float(_cur.cam_z[i]), 0.001)
	var dist: float = vh / (2.0 * z * CamParams.TAN_HALF_FOV)
	var eye: float = float(_cur.cam_y[i]) + (CamParams.PLANE_Y - 0.5) * vh / z
	var look: float = rad_to_deg(asin(clampf((_ng_line[i] - eye) / dist + tan(deg_to_rad(CamParams.NG_LOOK)), -1.0, 1.0)))
	return minf(0.0, maxf(deg, maxf(_ng_want(i, CamParams.NG_CLEAR.y), look) - pitch_deg - ht))


## more-horizon: the tilt a player's own climb needs, so that MH_OWN_KEEP of the height stays under the horizon where they will be in MH_OWN_LEAD. Only their own flight raises
## it; whatever happens to them after that, it only falls, with the height, until the slower aim has caught up with it: one tip forward and one back.
func _mh_climb(S: SimState, me, eye: float, fall: float, z: float) -> float:
	var up: float = float(me.y) - maxf(WorldTerrain.groundY(S, me.x), WorldWater.SEA_LEVEL)   # (the player's own height: the camera trails a climb by five body heights and more, so by its height the tilt began too late)
	if _mh_flies(S, me) and up >= CamParams.MH_OWN_FROM * CamParams.BODY_H:
		return maxf(_mh_goal, _ht_want(eye + float(me.vy) * CamParams.MH_OWN_LEAD, z, 1.0 - CamParams.MH_OWN_KEEP))
	if _mh_goal <= 0.0:
		return 0.0
	return minf(_mh_goal, _ht_want(eye + fall * CamParams.HT_LEAD, z, 1.0 - CamParams.MH_OWN_KEEP))


## more-horizon: do they fly up by their own hand: free, the stick held up, and rising; not in an exchange, a lunge or a hold, not sent or stunned, not in the chase after a launch.
func _mh_flies(S: SimState, f) -> bool:
	return _mh_stops(S, f) == ""


## ... and if they don't, why: a film and a check say it.
func _mh_stops(S: SimState, f) -> String:
	if f.state != "free":
		return "not free"
	if f.rush != null:
		return "in a lunge"
	if f.pr != null:
		return "in a hold"
	if f.stunTicks > 0:
		return "stunned"
	if float(f.heldMy) < 0.3:
		return "the stick isn't up"
	if float(f.vy) <= 0.0:
		return "not rising"
	var in_ex = S.dirS.ex
	if in_ex != null and (in_ex.A == f or in_ex.D == f):
		return "in an exchange"
	if f.hd != null and DirHorde._tg(f, DirHorde.T_HR) != 0:
		return "in a chase"
	return ""


## The height tilt for a level eye e units over the ground at zoom z: the least tilt that holds the horizon at ht_horizon of the height (0 when it is
## already higher), at most ht_cap. A few fixed-point steps: the tilt raises the camera, which lowers the horizon a little.
func _ht_want(e: float, z: float, hold_at: float = -1.0) -> float:   # (hold_at: hold it there instead, a share of the height from the top)
	var t: float = CamParams.TAN_HALF_FOV
	var dist: float = vh / (2.0 * z * t)
	var h0: float = maxf(e, 0.0)
	var r: float = SimField.R
	var line: float = ht_horizon
	var most: float = ht_cap
	if more_horizon:
		var up: float = maxf(h0 - 0.2 * vh / z, 0.0)   # (the picture's own height over the ground, without what a wider one adds to the eye's)
		line -= CamParams.MH_RISE * _smootherstep(clampf((up / CamParams.BODY_H - CamParams.MH_FROM) / (CamParams.MH_TO - CamParams.MH_FROM), 0.0, 1.0))
		line -= CamParams.MH_TOP * _smootherstep(clampf((up / CamParams.BODY_H - CamParams.MH_TO) / (SimConst.CEILING / CamParams.BODY_H - CamParams.MH_TO), 0.0, 1.0))
		most += CamParams.MH_CAP_MORE * sin(0.5 * PI * clampf((up / r - CamParams.MH_CAP_FROM) / (CamParams.MH_CAP_TO - CamParams.MH_CAP_FROM), 0.0, 1.0))
	if hold_at >= 0.0:
		line = hold_at
	var a: float = atan((2.0 * line - 1.0) * t)
	var p: float = 0.0
	for _k in range(4):
		var hc: float = h0 + dist * sin(p)
		var zc: float = dist * cos(p)
		var dep: float = atan2(r + hc, zc) - asin(clampf(r / Vector2(r + hc, zc).length(), -1.0, 1.0))
		p = clampf(dep - a, 0.0, deg_to_rad(most))
	return rad_to_deg(p)


## calm-two: the most pace the picture takes up from the pair (POC_TWO_PACE), and lead-room (GB-031): while the pair's middle is outside the middle of
## their box (POC_TWO_LEAD_IN) on the picture, along that way, all of the pace both players share (what the slower of them moved that way), until it is
## back and they no longer fly together faster than the limit (_two_lead_on: the take-up and the return are sharper meanwhile). A lunge by one is still not
## followed (the other shares none of it); a pair dashing together is kept nearer the middle. slo, shi: the least and the most each player moved this tick, each way.
func _two_pace_cap(keep: Array, slo: Vector2, shi: Vector2, W: float) -> float:
	var cap: float = CamParams.POC_TWO_PACE * W
	if not two_lead or slo.x > shi.x or _sep_rate > CamParams.POC_TWO_LEAD_PART:   # (lead-room-part: not while they part)
		_two_lead_on = [false, false]
		return cap
	var share := Vector2(slo.x if slo.x > 0.0 else (shi.x if shi.x < 0.0 else 0.0), slo.y if slo.y > 0.0 else (shi.y if shi.y < 0.0 else 0.0)) / DT
	# the pair's middle on the picture as it is now (the follower's camera before this tick's move), shares of the width and the height
	var Ws: float = vw / exp(_poc_pos.z)
	var m := Vector2.ZERO
	var n: int = 0
	for kb in keep:
		if kb[0] is Dictionary or not bool(kb[1]):
			continue
		var b = kb[0]
		var dx: float = SimWrap.sdx(_poc_pos.x, b.x)
		m += Vector2(0.5 + dx * _gk(b) / Ws, CamParams.PLANE_Y + (_poc_pos.y - _gy(b, dx)) * exp(_poc_pos.z) / vh)
		n += 1
	if n == 0:
		return cap
	m /= float(n)
	var k: float = CamParams.POC_TWO_LEAD_IN
	var out := [m.x < CamParams.POC_TWO_X0 + k or m.x > CamParams.POC_TWO_X1 - k, m.y < (CamParams.WB_TWO_Y0 if whole_body else CamParams.POC_TWO_Y0) + k or m.y > (CamParams.WB_TWO_Y1 if whole_body else CamParams.POC_TWO_Y1) - k]
	var lift := Vector2.ZERO
	for ax in range(2):
		if bool(out[ax]):
			_two_lead_on[ax] = true
		elif absf(share[ax]) <= cap:
			_two_lead_on[ax] = false
		if bool(_two_lead_on[ax]):
			lift[ax] = share[ax]
	return maxf(cap, minf(lift.length(), CamParams.POC_TWO_LEAD_MAX * W))   # (never more than POC_TWO_LEAD_MAX)


## lead-room: whether it is on now, either way.
func _two_lead_now() -> bool:
	return bool(_two_lead_on[0]) or bool(_two_lead_on[1])


## calm-two: the goal's step this tick along one way (0 across, 1 up and down), from the least step `s` that has both players in their box (`lo` to
## `hi`: the steps that do). Once one has left the box the goal goes on until the pair is back in the middle of it (POC_TWO_SETTLE), or the fight would
## stay parked at the box's edge; and while neither player goes anywhere (POC_TWO_QUIET) it drifts there, slowly.
func _two_centre(ax: int, s: float, lo: float, hi: float, box: float, span: float) -> float:
	var mid: float = 0.5 * (lo + hi)   # the step that centres the pair
	if s != 0.0:
		_two_go[ax] = true
	var near: float = CamParams.POC_TWO_SETTLE * span
	if bool(_two_go[ax]):
		if absf(mid) <= near:
			_two_go[ax] = false
			return s
		return mid - signf(mid) * near
	if _two_still >= CamParams.POC_TWO_QUIET and absf(mid) > near:
		return clampf(mid, -CamParams.POC_TWO_DRIFT * span * DT, CamParams.POC_TWO_DRIFT * span * DT)
	return s


## calm-panes (docs/camera/pile-on-two-players-plan.md, step 4): pane i's own camera as a calm follower of its own player. It holds still while his
## chest keeps inside a box about his anchor, moves only as far as brings him back to the box's edge, at his own pace where he moved and eased where
## the aim jumped, and never lets him out of his half. Nothing else moves it: no enemy, no speed. False while a shot, a door, a cut-in or a swing has
## the panes: there they are the ordinary ones.
func _cp_tick(S: SimState, i: int) -> bool:
	var f = _F[i]
	var at := Vector2(float(f.x), float(f.y))
	var mv: Vector2 = Vector2.ZERO if _cp_at_p[i] == null else Vector2(SimWrap.sdx(float(_cp_at_p[i].x), at.x), at.y - float(_cp_at_p[i].y))
	_cp_at_p[i] = at
	var on: bool = calm_panes and _poc_two() and sep > 0.0 and solo_kind == "" and solo_w <= 0.0 and e < 0.001 and _pk_mix <= 0.0 and not intro_active and not fold_active and _slam_slot < 0 and _lg_slot < 0 and not _lg_rel and not _cut_now and swing_t < 0.0 and _ov_kind == ""
	if not on:
		_cp_ok[i] = false
		return false
	var fz: float = float(f.z) - float(_fz[i])
	_cp_sp[i] = float(_cp_sp[i]) + ((mv.length() / DT if mv.length() < 400.0 else 0.0) - float(_cp_sp[i])) * (1.0 - exp(-DT / CamParams.POC_PANE_FAST_TAU))
	var want: float = log(_cp_size(S, i))
	var a: Vector2 = _anchors[i]
	if not bool(_cp_ok[i]):
		# it starts at rest with him at his box's edge nearest where he is drawn; the opening brings the picture to it
		var q0: Vector2 = a
		if _cur != null:
			q0 = _cur.screen_pos(i if _cur.sep > 0.001 else 0, f.x, f.y + CamParams.CHEST, float(f.z))
		_cp_zg[i] = want
		_cp_lz[i] = want
		_cp_vz[i] = 0.0
		_cp_cam[i] = _cam_at(f.x, f.y + CamParams.CHEST, fz, exp(want), _cp_box(q0, a), _ng_tip[i])
		_cp_goal[i] = Vector2(_cp_cam[i].x, _cp_cam[i].y)
		_cp_vel[i] = Vector2.ZERO
		_cp_gv[i] = mv / DT if mv.length() < 400.0 else Vector2.ZERO
		_cp_zin[i] = 0
		_cp_ok[i] = true
		return true
	# the size: out at once when the aim wants it clearly wider, in only after a while
	if want < float(_cp_zg[i]) - CamParams.POC_Z_BAND_OUT:
		_cp_zg[i] = want
		_cp_zin[i] = 0
	elif want > float(_cp_zg[i]) + CamParams.POC_PANE_BAND_IN:
		_cp_zin[i] = int(_cp_zin[i]) + 1
		if float(_cp_zin[i]) * DT >= CamParams.POC_PANE_ZIN:
			_cp_zg[i] = want
			_cp_zin[i] = 0
	else:
		_cp_zin[i] = 0
	_cp_vz[i] = clampf(_poc_axis(float(_cp_zg[i]) - float(_cp_lz[i]), float(_cp_vz[i]), 0.0, CamParams.POC_ACC_Z), -CamParams.POC_PANE_OUT, CamParams.POC_ZOOM_VMAX)
	_cp_lz[i] = float(_cp_lz[i]) + float(_cp_vz[i]) * DT
	var z: float = exp(float(_cp_lz[i]))
	if sep < 1.0 and pane_open_hold:
		# while the split opens, the half holds his height in his box with no lag: the opening's blend with the one view is the ease, as with the ordinary
		# halves. (A follower lagging behind a climbing player left the blend on the one view's wide, low picture for the whole opening: Rendering's
		# wander-off clip.) Across, the follower as ever: held there too, a lunge in the opening went straight into the picture (violent starts 0.9 to 3.3 a minute)
		var qo: Vector2 = _proj(float(_cp_cam[i].x), float(_cp_cam[i].y), z, _pp(i), vw, vh, f.x, f.y + CamParams.CHEST, fz)
		var co: Vector3 = _cam_at(f.x, f.y + CamParams.CHEST, fz, z, _cp_box(qo, a), _ng_tip[i])
		_cp_cam[i] = Vector3(float(_cp_cam[i].x), co.y, float(_cp_cam[i].z))
		_cp_goal[i] = Vector2(Vector2(_cp_goal[i]).x, co.y)
		_cp_vel[i] = Vector2(Vector2(_cp_vel[i]).x, 0.0)
	# the goal: moved only as far as brings him back to his box
	var g: Vector2 = _cp_goal[i]
	var q: Vector2 = _proj(g.x, g.y, z, _pp(i), vw, vh, f.x, f.y + CamParams.CHEST, fz)
	var qb: Vector2 = _cp_box(q, a)
	var gn: Vector2 = g
	if qb != q:
		var c: Vector3 = _cam_at(f.x, f.y + CamParams.CHEST, fz, z, qb, _ng_tip[i])
		gn = Vector2(c.x, c.y)
	var gv: Vector2 = Vector2(SimWrap.sdx(g.x, gn.x), gn.y - g.y)
	gv = Vector2(clampf(gv.x, minf(mv.x, 0.0), maxf(mv.x, 0.0)), clampf(gv.y, minf(mv.y, 0.0), maxf(mv.y, 0.0))) / DT   # (his own pace; a jump of the aim is the capped approach's)
	_cp_gv[i] = (Vector2(_cp_gv[i]) + ((gv - Vector2(_cp_gv[i])) * CamParams.POC_GV_K).limit_length(CamParams.POC_PANE_PICK * vw / z * DT)).limit_length(CamParams.POC_PANE_PACE * vw / z)   # (a lunge: his pace is taken up no faster than this, and no more of it)
	_cp_goal[i] = gn
	# the follower
	var pos := Vector2(_cp_cam[i].x, _cp_cam[i].y)
	var held: Vector3 = _cp_keep(i, Vector3(pos.x, pos.y, z), float(_fz[i]), CamParams.POC_PANE_GIVE)
	var give: float = CamParams.POC_GIVE if absf(SimWrap.sdx(held.x, pos.x)) + absf(held.y - pos.y) > 0.01 else 1.0
	var far: float = (SplitFrame.project(pos.x, pos.y, z, _pp(i), vw, vh, f.x, f.y + CamParams.CHEST, fz, _globe) - qb).length()
	if far > CamParams.POC_PANE_FAR * vw:
		give = maxf(give, CamParams.POC_PANE_HASTE)   # (well outside his box, as after a dash back toward the divider: what he fights is across it until the half has caught up)
	var cap: float = CamParams.POC_ACC * vw / z * give
	var v: Vector2 = _cp_vel[i]
	v = Vector2(_poc_axis(SimWrap.sdx(pos.x, gn.x), v.x, 0.0, cap), _poc_axis(gn.y - pos.y, v.y, 0.0, cap))
	pos = Vector2(SimWrap.wrap(pos.x + (v.x + Vector2(_cp_gv[i]).x) * DT), pos.y + (v.y + Vector2(_cp_gv[i]).y) * DT)
	var k: Vector3 = _cp_keep(i, Vector3(pos.x, pos.y, z), float(_fz[i]))
	var kx: float = SimWrap.sdx(pos.x, k.x)
	var ky: float = k.y - pos.y
	if kx != 0.0:
		v.x = maxf(v.x, 0.0) if kx > 0.0 else minf(v.x, 0.0)
	if ky != 0.0:
		v.y = maxf(v.y, 0.0) if ky > 0.0 else minf(v.y, 0.0)
	if kx != 0.0 or ky != 0.0:
		poc_snap_t = time
	_cp_vel[i] = v
	_cp_cam[i] = k
	return true


## calm-panes: the zoom of a half: a fighter's own size (POC_PANE_R), for his tier and height over the ground, and no say for his speed.
func _cp_size(S: SimState, i: int) -> float:
	var f = _F[i]
	var h: float = (f.y - WorldTerrain.groundY(S, f.x)) / CamParams.BODY_H
	var alt_f: float = maxf(CamParams.ALT_FLOOR, 1.0 / (1.0 + maxf(0.0, h - CamParams.ALT_START) / CamParams.ALT_SCALE))
	var z: float = CamParams.POC_PANE_R * _m() * vh_s / CamParams.BODY_H * (1.0 - CamParams.REF_TIER * (f.tier - 1.0)) * alt_f
	# in a long fast flight the half pulls back until the scenery crosses it no faster than POC_PANE_SWEEP, and no further than POC_PANE_FAST_R: at one size
	# the houses swept past a fifth faster than before (Rendering's clip of a parting). A lunge is over before it counts.
	return maxf(minf(z, CamParams.POC_PANE_SWEEP * vw / maxf(float(_cp_sp[i]) * _gk(f), 1.0)), minf(z, CamParams.POC_PANE_FAST_R * vh_s / CamParams.BODY_H))


## calm-panes: the nearest point of his box (about his anchor: wider along the divider than across it) to screen point q.
func _cp_box(q: Vector2, a: Vector2) -> Vector2:
	var n := Vector2(absf(cos(theta)), absf(sin(theta)))
	var h := Vector2(lerpf(CamParams.POC_PANE_ALONG, CamParams.POC_PANE_ACROSS, n.x) * vw, lerpf(pane_up, CamParams.POC_PANE_ACROSS, n.y) * vh)   # (up and down: POC_PANE_UP, short, so a climbing player's half rises with him)
	return Vector2(clampf(q.x, a.x - h.x, a.x + h.x), clampf(q.y, a.y - h.y, a.y + h.y))


## calm-panes: pane i's camera for another zoom, with him on the same screen point (the comfort limit holds the drawn zoom).
func _cp_at(i: int, z: float, fz: float) -> Vector3:
	var f = _F[i]
	var c: Vector3 = _cp_cam[i]
	return _cam_at(f.x, f.y + CamParams.CHEST, fz, z, _proj(c.x, c.y, c.z, _pp(i), vw, vh, f.x, f.y + CamParams.CHEST, fz), _ng_tip[i])


## calm-panes: how far inside his own side of the divider camera o draws player i, pixels (under 0: on the other side).
func _cp_side(i: int, o: Vector3, fz0: float) -> float:
	var f = _F[i]
	var n := Vector2(cos(theta), sin(theta))
	var q: Vector2 = _proj(o.x, o.y, o.z, _pp(i), vw, vh, f.x, f.y + CamParams.CHEST, float(f.z) - fz0)
	return (1.0 if i == 1 else -1.0) * (q - Vector2(vw * 0.5, vh * 0.5) - n * _share_delta(n)).dot(n)


## calm-panes: the least move of camera o that has player i's chest `pad` (a share of the width, and of the height) inside the screen's edges and
## on his own side of the divider (`line` pixels inside it, where it's given).
func _cp_keep(i: int, o: Vector3, fz0: float, pad: float = CamParams.POC_HARD, line: float = -1.0e9) -> Vector3:
	var f = _F[i]
	var n := Vector2(cos(theta), sin(theta))
	var side: float = 1.0 if i == 1 else -1.0
	var c := Vector2(vw * 0.5, vh * 0.5) + n * _share_delta(n)
	var need: float = line if line > -1.0e8 else (pad - CamParams.POC_HARD + CamParams.POC_PANE_DIV) * vw
	for _it in range(3 if _globe > 0.0 else (2 if _pp(i) != 0.0 or float(f.z) != fz0 else 1)):
		var q: Vector2 = _proj(o.x, o.y, o.z, _pp(i), vw, vh, f.x, f.y + CamParams.CHEST, float(f.z) - fz0)
		var p := q
		var s_in: float = side * (p - c).dot(n)
		if s_in < need:
			p += n * side * (need - s_in)
		var py0: float = maxf(pad, _wb_edge0(o.z)) if whole_body else pad
		var py1: float = minf(1.0 - pad, _wb_edge1(o.z)) if whole_body else 1.0 - pad
		var rp := Vector2(clampf(p.x, pad * vw, (1.0 - pad) * vw), clampf(p.y, py0 * vh, py1 * vh))
		s_in = side * (rp - c).dot(n)
		if rp != p and s_in < need:
			# held by an edge: the rest of the way along it
			if rp.x != p.x and absf(n.y) > 0.05:
				rp.y += side * signf(n.y) * (need - s_in) / absf(n.y)
			elif rp.y != p.y and absf(n.x) > 0.05:
				rp.x += side * signf(n.x) * (need - s_in) / absf(n.x)
		if (rp - q).length() < 0.01:
			break
		var ds: float = maxf(o.z * _depth_s_at(f, fz0, o.z), 1.0e-4)
		o = Vector3(SimWrap.wrap(o.x - (rp.x - q.x) / ds), clampf(o.y + (rp.y - q.y) / ds, CamParams.CAM_Y_MIN, SimConst.CEILING - CamParams.CAM_Y_TOP), o.z)
	return o


## calm-two: how much of the one view the two players need at zoom 1, inside its hard edges (over 1 / zoom: they don't fit).
func _two_need() -> float:
	var k: float = 1.0 - 2.0 * CamParams.POC_HARD
	return maxf(absf(SimWrap.sdx(_F[0].x, _F[1].x)) * maxf(_gk(_F[0]), _gk(_F[1])) / k / vw, absf(float(_F[0].y) - float(_F[1].y)) / k / vh)


## pile-on-calm: whether pack slot k is a seat's focus enemy.
func _poc_is_focus(k: int) -> bool:
	return k >= 0 and (k == int(_poc_focus[0]) or k == int(_poc_focus[1]))


## pile-on-calm: the body seat s's blows go to now. With the kept target on: his target if he has one, else the body a face press would pick
## (DirHorde.wouldPick, as the target frame reads it), or -2 with a blow in hand and no target (that press never re-picks: the focus stays).
## With it off: his mark, the body he faces, which a press goes at (DirBrawl.rivalOf; wouldPick is -1 then). -1 none (or down, or away).
func _poc_pick(S: SimState, s: int) -> int:
	var A = _F[s]
	if A.out:
		return -1
	var k: int = -1
	if not DirHorde.targetOn():
		k = int(S.horde.mark[s])   # (the kept target off: a press goes at the body he faces, his mark: DirBrawl.rivalOf)
	elif DirHorde.hasTarget(A):
		k = int(S.horde.mark[s])
	elif A.hd != null and A.hd.at != 0:
		return -2
	else:
		k = DirHorde.wouldPick(S, A)
	if k < SimHorde.seats or k >= _F.size() or bool(_F_out[k]):
		return -1
	var f = _F[k]
	if f.out or f.hd == null or f.hd.phase == 6:
		return -1
	return k


## pile-on-calm: each seat's focus enemy: the body his blows go to (_poc_pick). He keeps it while it is in the fight within POC_FOCUS_KEEP_BH;
## a target he takes is his own change, taken at once; with no target, another pick takes over when it has been the pick for POC_FOCUS_DWELL.
## A focus that leaves the fight leaves none for POC_FOCUS_DWELL (the knock-out seen, the picture still), then the next pick. And each wind-up
## at a seat that begins outside the picture.
func _poc_focus_tick(S: SimState) -> void:
	var n: int = mini(_F.size(), _poc_wind.size())
	for s in range(mini(SimHorde.seats, 2)):
		if s >= _F.size() or bool(_F_out[s]):
			_poc_focus[s] = -1
			continue
		var P = _F[s]
		var cur: int = int(_poc_focus[s])
		var cur_ok: bool = cur >= SimHorde.seats and cur < n and not bool(_F_out[cur]) and _F[cur].hd != null and int(_F[cur].hd.phase) >= 1 and int(_F[cur].hd.phase) <= 5 and DirBands.dist(P, _F[cur]) <= CamParams.POC_FOCUS_KEEP_BH * CamParams.BODY_H
		var kept: bool = DirHorde.hasTarget(P)
		var pk: int = _poc_pick(S, s)
		if pk == -2:
			if not cur_ok:
				_poc_focus[s] = -1   # (a blow in hand and no target: the blow's body is the one he has; none held, none taken)
			_poc_cand_n[s] = 0
		elif not cur_ok:
			# (none, or the focus left the fight: none for POC_FOCUS_DWELL, so a knock-out is seen with the picture still, then the next the
			# press would go to)
			_poc_focus[s] = -1
			_poc_cand_n[s] = int(_poc_cand_n[s]) + 1 if pk >= 0 else 0
			if pk >= 0 and float(_poc_cand_n[s]) * DT >= CamParams.POC_FOCUS_DWELL:
				_poc_focus[s] = pk
				_poc_cand_n[s] = 0
		elif pk >= 0 and pk != cur:
			if kept:
				_poc_focus[s] = pk   # (he took a target: his own change, eased by the follower)
				_poc_cand_n[s] = 0
			else:
				if pk == int(_poc_cand[s]):
					_poc_cand_n[s] = int(_poc_cand_n[s]) + 1
				else:
					_poc_cand[s] = pk
					_poc_cand_n[s] = 1
				if float(_poc_cand_n[s]) * DT >= CamParams.POC_FOCUS_DWELL:
					_poc_focus[s] = pk
					_poc_cand_n[s] = 0
		else:
			_poc_cand_n[s] = 0
	for k in range(n):
		if k < SimHorde.seats or bool(_F_out[k]) or _F[k].hd == null:
			_poc_wind[k] = false
			continue
		var ph: int = int(_F[k].hd.phase)
		if ph != 3:
			_poc_wind[k] = false
		elif not bool(_poc_wind[k]) and int(S.horde.mark[k]) >= 0 and int(S.horde.mark[k]) < SimHorde.seats and _cur != null:
			var q: Vector2 = _cur.screen_pos(0, _F[k].x, _F[k].y + CamParams.CHEST, float(_F[k].z))
			if q.x < 0.0 or q.x > vw or q.y < 0.0 or q.y > vh:
				_poc_wind[k] = true
				if wind_move:
					wind_moves += 1


## pile-on-calm: the bodies the picture keeps, [body, still box or not]: the seats in the match (each once) in the still box, the focus
## enemies in the keep box (and, with POC_WIND_MOVE, the wind-ups begun outside the picture).
func _poc_keep_list() -> Array:
	var out: Array = []
	var seen: Array = []
	_lunge_aim = false
	var one: bool = not _poc_two()
	for s in range(mini(SimHorde.seats, 2)):
		if s < _F.size() and not bool(_F_out[s]) and not seen.has(_F[s]):
			var P = _F[s]
			if one and lunge_gentle > 0 and P.rush != null and P.rush.tgt != null:
				out.append([{"x": SimWrap.wrap(float(P.rush.tgt.x) + float(P.rush.off)), "y": float(P.rush.tgt.y), "tier": P.tier}, true, false])
				out.append([P, false, true])
				_lunge_aim = true
			else:
				out.append([P, true])
			seen.append(P)
	if not one:
		if sep <= 0.001:
			for p in _poc_jug:
				out.append([p, false])   # (the juggle look: in the one view of two players too, never as the split opens)
		return out   # (calm-two: the two players, and no enemy)
	for k in range(SimHorde.seats, mini(_F.size(), _poc_wind.size())):
		if not bool(_F_out[k]) and (_poc_is_focus(k) or (wind_move and bool(_poc_wind[k]))) and not seen.has(_F[k]):
			out.append([_F[k], false])
			seen.append(_F[k])
	for p in _poc_roof:
		out.append([p, false])   # (the roof look: a roof send's planned contact, kept as a focus is)
	for p in _poc_jug:
		out.append([p, false])   # (the juggle look: where a juggled body comes down, kept as a focus is)
	return out


## pile-on-calm, the juggle look: the pair's box (two players) stays open to the keep box until POC_JUG_HOLD after its last point, so a run of
## slams is one lean and not a bob for each.
func _jug_open() -> bool:
	return sep <= 0.001 and time - _poc_jug_seen <= CamParams.POC_JUG_HOLD   # (never while the split opens or is open: the pair's box is the split's then)


## pile-on-calm, the juggle look (the EP's brief and ruling of 2026-12-20: keep a slam's landing and a juggled body's in view, leaning the picture,
## never widening it). While a pack body near a seat (POC_JUG_FAR) is juggled, where it comes down is a point in the keep box, as the roof look's
## contact is: in the air from POC_JUG_LEAD before its clock's forecast landing (read off its arc as SimJuggle reads it; past the forecast, a march
## of at most POC_JUG_MARCH ticks); in a slam the ground or roof straight under it, and that point is held POC_ROOF_HOLD after the slam's landing
## cue (horde_slam: the director puts the body away that tick); a body lying after a plain landing until POC_ROOF_HOLD after it. The points lean
## the picture and never size it (left out of the zoom's sum and fit: `keep_z`). With two players the pair may sit anywhere in the keep box until
## POC_JUG_HOLD after the last point, and the goal leans at most POC_JUG_LEAN_V of the height a second. The one view only: nothing while the split
## opens or is open. Nothing at all while nothing is juggled (horde.json juggle.enabled off). Reads the sim, never writes it.
func _poc_jug_read(S: SimState, events: Array) -> void:
	_poc_jug.clear()
	for i in range(_poc_crater.size() - 1, -1, -1):
		if time > float(_poc_crater[i].until):
			_poc_crater.remove_at(i)
	if not juggle_look or not S.jugOn:
		_poc_crater.clear()
		return
	for ev in events:   # (a slam's landing: the director puts the body down the same tick, so its crater is held from the cue)
		if String(_ef(ev, "type", "")) != "cue" or String(_ef(ev, "kind", "")) != "horde_slam":
			continue
		var a: int = int(_ef(ev, "actor", -1))
		if _poc_slam_at.has(a):   # (where its slam was coming down: the body itself is already put away)
			_poc_crater.append({"x": float(_poc_slam_at[a].x), "y": float(_poc_slam_at[a].y), "tier": 1.0, "jug": true, "slam": true, "until": time + CamParams.POC_ROOF_HOLD})
			_poc_slam_at.erase(a)
	for c in _poc_crater:
		_poc_jug.append(c)
	if not _poc_jug.is_empty():
		_poc_jug_seen = time
	var lead: float = jug_lead
	for k in range(SimHorde.seats, _F.size()):
		var f = _F[k]
		if f == null or bool(_F_out[k]) or f.jug == null or f.state != "juggled":
			continue
		var j = f.jug
		var near: bool = false
		for s in range(mini(SimHorde.seats, _F.size())):
			if not bool(_F_out[s]) and absf(SimWrap.sdx(float(_F[s].x), float(f.x))) + absf(float(_F[s].y) - float(f.y)) <= CamParams.POC_JUG_FAR:
				near = true
		if not near:
			continue
		var x: float = float(f.x)
		var y: float = float(f.y)
		if int(j.phase) == SimJuggle.AIR:
			if float(j.left) * DT > lead:
				continue   # (it comes down later: a catch may come first, and the picture holds its size meanwhile)
			var t: float = float(j.tau) + float(j.left) * DT * float(j.k)
			if int(j.left) <= 0:
				t = float(j.tau)
				for m in range(CamParams.POC_JUG_MARCH):
					t += DT
					var mx: float = SimWrap.wrap(float(j.x0) + float(j.vx) * t)
					var my: float = float(j.y0) + float(j.vy) * t - 0.5 * float(j.g) * t * t
					if my <= SimJuggle._surface(S, mx, my, float(f.z)):
						break
			x = SimWrap.wrap(float(j.x0) + float(j.vx) * t)
			y = maxf(float(j.y0) + float(j.vy) * t - 0.5 * float(j.g) * t * t, SimJuggle._surface(S, x, float(f.y), float(f.z)))
		var slam: bool = int(j.phase) == SimJuggle.SLAM or int(j.phase) == SimJuggle.SLAMMED
		if int(j.phase) == SimJuggle.SLAM:
			y = SimJuggle._surface(S, x, y, float(f.z))
			_poc_slam_at[k] = {"x": x, "y": y}
		elif (S.tick - int(j.landT)) * DT > CamParams.POC_ROOF_HOLD:
			continue   # (down: held until POC_ROOF_HOLD after it landed)
		_poc_jug.append({"x": x, "y": y, "tier": 1.0, "jug": true, "slam": slam})
		_poc_jug_seen = time


## pile-on-calm, the roof look (Game Design's rulings 2026-12-11 section 1, Camera's row: roof hits inside the picture). A pack body a seat sends
## down into a roof (World's launch_depth, on a body carrying WorldBrunt.MARK_ROOF) flies to a known point (x1, y1) a known time ahead (dur).
## From the send until POC_ROOF_HOLD after that, the point is kept in the keep box as a focus is, and the seats' still box opens up and down
## to the keep box, so the follower looks down to the roof, eased, and holds the hole for the half second. No roof send, nothing: roof.json off
## on main makes none.
func _poc_roof_read(S: SimState, events: Array) -> void:
	for i in range(_poc_roof.size() - 1, -1, -1):
		if time > float(_poc_roof[i].until):
			_poc_roof.remove_at(i)
	if not roof_look:
		return
	for ev in events:
		if String(_ef(ev, "type", "")) != "launch_depth":
			continue
		var v: int = int(_ef(ev, "victim", -1))
		var o: int = int(_ef(ev, "owner", -1))
		if o < 0 or o >= SimHorde.seats or v < SimHorde.seats or v >= _F.size() or not _F[v].splashed.has(WorldBrunt.MARK_ROOF):
			continue
		var dur: float = clampf(float(_ef(ev, "dur", 0.0)), 0.0, 2.0)
		_poc_roof.append({"x": float(_ef(ev, "x1", _F[v].x)), "y": float(_ef(ev, "y1", _F[v].y)) - CamParams.CHEST, "tier": 1.0, "until": time + dur + CamParams.POC_ROOF_HOLD})


## whole-body: the highest and the lowest a chest may be drawn at zoom z, shares of the height, with the head and the feet WB_EDGE inside the picture
## (without it the last edge is the chest's own, POC_HARD, and a fighter standing there is cut at the thigh).
func _wb_edge0(z: float) -> float:
	return minf(CamParams.WB_EDGE + (CamParams.BODY_H - CamParams.CHEST) * z / vh, 0.45)


func _wb_edge1(z: float) -> float:
	return maxf(1.0 - CamParams.WB_EDGE - CamParams.CHEST * z / vh, 0.55)


## whole-body: the one player's box up and down (top, bottom; shares of the height), from the one _poc_sy0 and _poc_sy1 give. In turn: higher when he is off
## the ground, so the ground under him stays in the picture as long as it can; open downward for a followed body over him; lower for his partner or a juggled
## body over him; lower still while his target is high. His feet always keep their room.
func _wb_box(S: SimState, keep: Array, b, W: float, H: float, z: float) -> Vector2:
	var y0: float = _poc_sy0()
	var y1: float = minf(_poc_sy1(), _wb_edge1(z) - CamParams.WB_ROOM)
	# the ground under him at WB_GROUND of the height; where that would put him over WB_GROUND_Y0 it can't be had, and the box goes back over the next WB_GROUND_FADE
	var at: float = CamParams.WB_GROUND - (float(b.y) + CamParams.CHEST - WorldTerrain.groundY(S, b.x, b.z)) / H
	var back: float = clampf((CamParams.WB_GROUND_Y0 - at) / CamParams.WB_GROUND_FADE, 0.0, 1.0)
	y0 = minf(y0, lerpf(clampf(at, CamParams.WB_GROUND_Y0, CamParams.WB_Y0), CamParams.WB_Y0, back))
	if _poc_roof.is_empty() and _poc_jug.is_empty():
		y1 = minf(y1, lerpf(clampf(at, CamParams.WB_GROUND_Y1, CamParams.WB_Y1), CamParams.WB_Y1, back))
	if _cb_on():
		y0 = minf(y0, CamParams.CB_Y0)
		y1 = maxf(y1, lerpf(y1, CamParams.CB_Y1, smoothstep(CamParams.CB_LOW0, CamParams.CB_LOW1, (float(b.y) - WorldTerrain.groundY(S, b.x, b.z)) / CamParams.BODY_H)))
	y1 = maxf(y1, _wb_low_tick(keep, b, W, H))
	var over: float = _wb_over(S, b, W, H, y1)
	if over > y1:
		y0 = maxf(y0, over)
		y1 = minf(over + CamParams.WB_OVER_ROOM, CamParams.WB_LOWEST)
	var high: float = _wb_high_tick(S, b, W, H)
	y0 = lerpf(y0, maxf(y0, CamParams.WB_HIGH_Y0), high)
	y1 = lerpf(y1, maxf(y1, CamParams.WB_HIGH_Y1), high)
	y1 = minf(y1, _wb_edge1(z) - CamParams.WB_ROOM)
	return Vector2(minf(y0, y1), y1)


## whole-body: a followed body over him, near enough across to be in the picture with him, opens his box downward as far as that body needs to be in its own
## box. It opens at once, which moves nothing by itself,
## stays open WB_LOW_HOLD and closes at WB_LOW_BACK of the height a second.
func _wb_low_tick(keep: Array, b, W: float, H: float) -> float:
	var want: float = 0.0
	for kb in keep:
		var need: float = CamParams.POC_KEEP_Y0 + (float(kb[0].y) - float(b.y)) / H
		if not bool(kb[1]) and need <= CamParams.WB_TALL and absf(SimWrap.sdx(b.x, kb[0].x)) <= CamParams.WB_HIGH_W * W:
			want = maxf(want, minf(need, CamParams.POC_STILL_Y1))
	if want >= _wb_low:
		_wb_low = want
		_wb_low_t = time
	elif time - _wb_low_t > CamParams.WB_LOW_HOLD:
		_wb_low = maxf(want, _wb_low - CamParams.WB_LOW_BACK * DT)
	return _wb_low


## whole-body: how low he stands to keep his partner's chest, or a juggled body's, WB_OVER_TOP under the top: at most WB_OVER_Y, and past what that can hold it
## lets go over the next WB_OVER_FADE. y1 (his box's bottom) where nobody asks for more.
func _wb_over(S: SimState, b, W: float, H: float, y1: float) -> float:
	var them: Array = []
	for s in range(mini(SimHorde.seats, 2)):
		if S.fighters[s] != b and not S.fighters[s].out:
			them.append(S.fighters[s])
	for k in range(SimHorde.seats, _F.size()):
		if _F[k] != null and not bool(_F_out[k]) and _F[k].jug != null and _F[k].state == "juggled":
			them.append(_F[k])
	var out: float = y1
	for m in them:
		var need: float = CamParams.WB_OVER_TOP + (float(m.y) - float(b.y)) / H
		if need > y1 and absf(SimWrap.sdx(b.x, m.x)) <= CamParams.WB_OVER_W * W:
			out = maxf(out, need if need <= CamParams.WB_OVER_Y else lerpf(y1, CamParams.WB_OVER_Y, clampf((CamParams.WB_OVER_Y + CamParams.WB_OVER_FADE - need) / CamParams.WB_OVER_FADE, 0.0, 1.0)))
	return out


## whole-body: how far his box is let down for his target (0 to 1): the match's own target of his, the body he has just sent included, once it would be over the
## top of the picture within WB_HIGH_AHEAD seconds at his usual place. Down in WB_HIGH_IN seconds, held WB_HIGH_HOLD after, back in WB_HIGH_OUT.
func _wb_high_tick(S: SimState, b, W: float, H: float) -> float:
	var seat: int = S.fighters.find(b)
	var k: int = int(S.horde.mark[seat]) if S.horde != null and seat >= 0 and seat < SimHorde.seats and DirHorde.hasTarget(b) else -1
	var want: bool = false
	if k >= SimHorde.seats and k < S.fighters.size() and not S.fighters[k].out:
		var m = S.fighters[k]
		var up: float = float(m.y) - float(b.y)
		want = absf(SimWrap.sdx(b.x, m.x)) <= CamParams.WB_HIGH_W * W and up < CamParams.WB_TALL * H and CamParams.WB_HIGH_TOP + (up + maxf(float(m.vy), 0.0) * CamParams.WB_HIGH_AHEAD) / H > CamParams.WB_HIGH_AT
	if want:
		_wb_high_t = time
		_wb_high = minf(1.0, _wb_high + DT / CamParams.WB_HIGH_IN)
	elif time - _wb_high_t > CamParams.WB_HIGH_HOLD:
		_wb_high = maxf(0.0, _wb_high - DT / CamParams.WB_HIGH_OUT)
	return _wb_high


## pile-on-calm: the seats' still box up and down (opened to the keep box while a roof look holds).
func _poc_sx0() -> float:
	if _cb_on():
		return lerpf(CamParams.CB_X0, CamParams.POC_STILL_X0, maxf(maxf(-_cb_go, -_cb_side), 0.0))
	return CamParams.POC_TWO_X0 if _poc_two() else (CamParams.LUNGE_BOX_X0 if lunge_gentle > 0 else CamParams.POC_STILL_X0)


func _poc_sx1() -> float:
	if _cb_on():
		return 1.0 - lerpf(CamParams.CB_X0, CamParams.POC_STILL_X0, maxf(maxf(_cb_go, _cb_side), 0.0))
	return CamParams.POC_TWO_X1 if _poc_two() else (CamParams.LUNGE_BOX_X1 if lunge_gentle > 0 else CamParams.POC_STILL_X1)


func _poc_sy0() -> float:
	if whole_body and not _jug_open() and _poc_two():
		return CamParams.WB_TWO_Y0
	if whole_body and not _poc_two() and _poc_roof.is_empty() and _poc_jug.is_empty():
		return CamParams.WB_Y0
	if _poc_two():
		return CamParams.POC_TWO_Y0 if not _jug_open() else CamParams.POC_KEEP_Y0   # (the juggle look: the pair may sit anywhere in the keep box meanwhile)
	return (CamParams.LUNGE_BOX_Y0 if lunge_gentle > 0 else CamParams.POC_STILL_Y0) if (_poc_roof.is_empty() and _poc_jug.is_empty()) else CamParams.POC_KEEP_Y0


func _poc_sy1() -> float:
	if whole_body and _poc_two():
		return CamParams.WB_TWO_Y1 if not _jug_open() else CamParams.WB_TWO_LOOK_Y1
	if whole_body:
		return CamParams.WB_Y1 + (0.0 if _poc_roof.is_empty() and _poc_jug.is_empty() else CamParams.WB_LOOK)
	if _poc_two():
		return CamParams.POC_TWO_Y1 if not _jug_open() else CamParams.POC_KEEP_Y1
	return (CamParams.LUNGE_BOX_Y1 if lunge_gentle > 0 else CamParams.POC_STILL_Y1) if (_poc_roof.is_empty() and _poc_jug.is_empty()) else CamParams.POC_KEEP_Y1


## pile-on-calm: whether the kept bodies can all keep to their boxes at log zoom lz (some centre has the seats in the still box and the
## focus enemies in the keep box, across and up and down).
func _poc_fits(keep: Array, lz: float) -> bool:
	var W: float = vw / exp(lz)
	var H: float = vh / exp(lz)
	if keep.is_empty():
		return true
	var b0 = keep[0][0]
	var lo: float = -1.0e18
	var hi: float = 1.0e18
	var ylo: float = -1.0e18
	var yhi: float = 1.0e18
	for kb in keep:
		var b = kb[0]
		var still: bool = bool(kb[1])
		var iv: Vector2 = _poc_span(SimWrap.sdx(b0.x, b.x), W / _gk(b), _poc_sx0() if still else CamParams.POC_KEEP_X0, _poc_sx1() if still else CamParams.POC_KEEP_X1)
		lo = maxf(lo, iv.x)
		hi = minf(hi, iv.y)
		var ch: float = float(b.y) + CamParams.CHEST
		var by := Vector2(_poc_sy0(), _poc_sy1()) if still else Vector2(CamParams.POC_KEEP_Y0, CamParams.POC_KEEP_Y1)
		if still and whole_body and _poc_two():
			# (whole-body: the pair's box stands higher, but whether they fit is asked of the box they have without it: so the zoom, and the split that opens on it, are as they were)
			by = Vector2(CamParams.POC_TWO_Y0, CamParams.POC_TWO_Y1) if not _jug_open() else Vector2(CamParams.POC_KEEP_Y0, CamParams.POC_KEEP_Y1)
		ylo = maxf(ylo, ch + (by.x - CamParams.PLANE_Y) * H)
		yhi = minf(yhi, ch + (by.y - CamParams.PLANE_Y) * H)
	return lo <= hi and (ylo <= yhi or _pitch_shot != 0.0)


## pile-on-calm: the interval of shifts of a picture's centre x (world units, at W units a width) that puts a body at dx from it inside
## [b0, b1] of the width.
static func _poc_span(dx: float, W: float, b0: float, b1: float) -> Vector2:
	return Vector2(dx - (b1 - 0.5) * W, dx - (b0 - 0.5) * W)


## pile-on-calm (docs/camera/pile-on-camera.md fix 1): the one view of a horde match as one eased follower. Its goal holds still while each
## seat's chest keeps inside the still box and each focus enemy inside the keep box (a wind-up begun outside the picture doesn't move it: POC_WIND_MOVE), and moves
## only as far as brings them back to their box's edge, the seats first. The zoom goes out at once (eased by the follower) when the aim
## wants it wider past POC_Z_BAND_OUT, and in only after POC_ZIN_DWELL of wanting it tighter past POC_Z_BAND_IN. The follower is critically
## damped (POC_OMEGA), its acceleration capped at POC_ACC of the width a second squared, more (POC_GIVE) when a kept body is near his
## picture's edge, and a seat is never let out (POC_HARD). Not in a split, a shot, a cut-in, the intro, the fold or a swing: there the one
## view is the ease's, and the follower starts again from it after.
## calm-sweep (CamParams.POC_SWEEP_*): the log zoom at which one player's fast flight up or down, near the ground, carries the ground across his calm picture
## no faster than POC_SWEEP_V screen heights a second, never under POC_SWEEP_R of the height for him; 1e9 (no cap) high up or going slowly. His speed up or down is
## what he moved a tick, smoothed (up fast, down slowly, so a run of lunges holds the picture out); a set-down step of the sim isn't a flight.
func _poc_sweep_cap(S: SimState) -> float:
	var f = null
	for s in range(mini(SimHorde.seats, _F.size())):
		if _F[s] != null and not _F[s].out:
			f = _F[s]
			break
	if f == null:
		_csw_vy = 0.0
		_csw_py = 1.0e18
		return 1.0e9
	var vy: float = 0.0 if _csw_py > 1.0e17 else minf(absf(float(f.y) - _csw_py) / DT, CamParams.ONSET_MAX_Y)
	_csw_py = float(f.y)
	_csw_vy += (vy - _csw_vy) * (1.0 - exp(-DT / (CamParams.POC_SWEEP_TAU_UP if vy > _csw_vy else CamParams.POC_SWEEP_TAU_DOWN)))
	var h: float = (float(f.y) - maxf(WorldTerrain.groundY(S, f.x), WorldWater.SEA_LEVEL)) / CamParams.BODY_H
	if h > CamParams.POC_SWEEP_LOW or _csw_vy < 1.0:
		return 1.0e9
	return log(maxf(CamParams.POC_SWEEP_V * vh / _csw_vy, CamParams.POC_SWEEP_R * vh_s / CamParams.BODY_H))


func _poc_stage(S: SimState, mt: Vector3) -> void:
	_poc_focus_tick(S)
	var two: bool = _poc_two()
	var active: bool = ((_poc_on() and sep <= 0.001) or (two and sep < 0.999)) and solo_kind == "" and _pk_mix <= 0.0 and not intro_active and not fold_active and _slam_slot < 0 and _lg_slot < 0 and not _lg_rel and not _cut_now and swing_t < 0.0 and _ov_kind == ""
	if not active:
		_poc_ok = false
		_sld.clear()
		_sld_by = Vector2.ZERO   # (the split ends the move; the next one starts from nothing)
		_sld_w = 0.0
		return
	if not _poc_ok:
		_poc_pos = Vector3(_mx, _my, log(maxf(_mz, 1e-4)))
		_poc_vel = Vector3.ZERO
		_poc_gv = Vector3.ZERO
		_poc_goal = _poc_pos
		_poc_at.clear()
		_two_go = [false, false]
		_two_lead_on = [false, false]
		_two_still = 0.0
		_poc_zin = 0
		_wb_low = 0.0
		_wb_high = 0.0
		_csw_out = false
		_poc_ok = true
		return
	var keep: Array = _poc_keep_list()
	_cb_tick(S, keep)
	# the goal's zoom: what the kept bodies need (a seat near the middle, so a focus's distance counts twice), never tighter than a pair at
	# POC_BASE_SPAN; not the aim's (that zooms for the whole pack and for speed)
	var ad: float = CamParams.POC_TWO_SPAN if two else CamParams.POC_BASE_SPAN   # (two players: one size, whoever is near, so only the pair parting or coming together changes it)
	var fight: bool = false
	for k in range(SimHorde.seats, mini(_F.size(), _poc_wind.size())):
		if not two and _in_reach(S, k):
			fight = true
			ad = CamParams.POC_FIGHT_SPAN   # (a pack in the fight near you: the fight's size, held while it lasts, whoever is the focus)
			break
	var dyk: float = 0.0
	var tier: float = 1.0
	var keep_z: Array = keep if _poc_jug.is_empty() else keep.filter(func(kb): return not (kb[0] is Dictionary and kb[0].has("jug")))   # (the juggle look's points lean the picture, never size it)
	if not keep_z.is_empty():
		var b0 = keep_z[0][0]
		for kb in keep_z:
			var b = kb[0]
			tier = maxf(tier, float(b.tier))
			var fit: float = 1.0 if two else CamParams.POC_FIT   # (two players: the pair itself, as the ordinary one view sizes it)
			ad = maxf(ad, absf(SimWrap.sdx(b0.x, b.x)) * _gk(b) / fit)
			dyk = maxf(dyk, absf(float(b.y) - float(b0.y)) / fit)
		if two and _sep_rate > 0.0:
			ad = maxf(ad, (absf(SimWrap.sdx(_F[0].x, _F[1].x)) + _sep_rate * CamParams.POC_TWO_AHEAD) * maxf(_gk(_F[0]), _gk(_F[1])))   # (flying apart: the room they will need)
	var z_read: float = log(CamParams.R_READ * _m() * vh_s / CamParams.BODY_H * (1.0 - CamParams.REF_TIER * (tier - 1.0)))   # (never smaller than one on one's readable size: past it the focus leaves the picture)
	if two:
		z_read = log(CamParams.R_FLOOR * vh_s / CamParams.BODY_H)   # (two players: as small as any picture may draw one; the split opens long before)
	var z_sw: float = _poc_sweep_cap(S) if (calm_sweep and not two) else 1.0e9   # (calm-sweep: the zoom at which the ground crosses no faster than POC_SWEEP_V)
	var z_free: float = z_read   # (the least size without the sweep)
	_poc_sweeping = false   # (only while the cap binds, below)
	if z_sw < 1.0e8:
		z_read = minf(z_read, z_sw)
	var zd: float = maxf(log(zoom_u(vw, vh, ad, dyk, tier, _m(), true)), z_read)
	if two:
		# (one over the other: they may fill this much of the height. The ordinary view's room for it had them at 6% of it, 5 body heights apart)
		zd = maxf(minf(log(zoom_u(vw, vh, ad, 0.0, tier, _m(), true)), log(CamParams.POC_TWO_TALL * vh / maxf(dyk, 1.0))), z_read)
	var zg: float = maxf(_poc_goal.z, z_read)
	if zd < zg - CamParams.POC_Z_BAND_OUT and not _poc_fits(keep_z, zg):
		zg = zd   # (out only when the kept bodies can't keep to their boxes at the zoom it has)
		_poc_zin = 0
	elif zd > zg + (CamParams.POC_TWO_BAND_IN if two else CamParams.POC_Z_BAND_IN):
		_poc_zin += 1
		if float(_poc_zin) * DT >= (CamParams.POC_TWO_ZIN if two else CamParams.POC_ZIN_DWELL):   # (two players: they came together, so the picture comes in with them)
			zg = zd
			_poc_zin = 0
	else:
		_poc_zin = 0
	if z_sw < zg:
		zg = z_sw   # (calm-sweep: out until the ground crosses slowly enough)
		_poc_zin = 0
	_poc_sweeping = z_sw < 1.0e8 and zg <= z_sw + 1.0e-6 and z_sw < _poc_pos.z   # (the goal is the sweep's and the picture is still tighter: only then does the zoom go out at the sweep's pace; the calm zoom's other moves keep their own)
	if zg < z_free - 1.0e-6:
		_csw_out = true   # (only the sweep takes the goal under the least size)
	elif _poc_pos.z >= z_free - 0.01:
		_csw_out = false
	var z_use: float = exp(maxf(zg, _poc_pos.z))   # (the tighter of the goal's zoom and the shown: a box that holds at both)
	var W: float = vw / z_use
	var H: float = vh / z_use
	var gx: float = _poc_goal.x
	var gy: float = _poc_goal.y
	# across: the seats' still box, then the focus's keep box where both can hold
	var s_lo: float = -1.0e18
	var s_hi: float = 1.0e18
	var k_lo: float = -1.0e18
	var k_hi: float = 1.0e18
	var y_lo: float = -1.0e18
	var y_hi: float = 1.0e18
	var q_lo: float = -1.0e18
	var q_hi: float = 1.0e18
	for kb in keep:
		var b = kb[0]
		var still: bool = bool(kb[1])
		var iv: Vector2 = _poc_span(SimWrap.sdx(gx, b.x), W / _gk(b), _poc_sx0() if still else CamParams.POC_KEEP_X0, _poc_sx1() if still else CamParams.POC_KEEP_X1)
		var ch: float = _gy(b, SimWrap.sdx(gx, b.x))
		var bx := Vector2(_poc_sy0(), _poc_sy1()) if still else Vector2(CamParams.POC_KEEP_Y0, CamParams.POC_KEEP_Y1)
		if whole_body and still:
			bx = Vector2(bx.x, minf(bx.y, _wb_edge1(z_use) - CamParams.WB_ROOM)) if two else _wb_box(S, keep, b, W, H, z_use)
			_wb_now = bx
		var yv := Vector2(ch + (bx.x - CamParams.PLANE_Y) * H - gy, ch + (bx.y - CamParams.PLANE_Y) * H - gy)
		if still:
			s_lo = maxf(s_lo, iv.x)
			s_hi = minf(s_hi, iv.y)
			y_lo = maxf(y_lo, yv.x)
			y_hi = minf(y_hi, yv.y)
		else:
			k_lo = maxf(k_lo, iv.x)
			k_hi = minf(k_hi, iv.y)
			q_lo = maxf(q_lo, yv.x)
			q_hi = minf(q_hi, yv.y)
	var sx: float = 0.0
	if s_lo <= s_hi:
		var a_lo: float = maxf(s_lo, k_lo)
		var a_hi: float = minf(s_hi, k_hi)
		sx = clampf(0.0, a_lo, a_hi) if a_lo <= a_hi else clampf(0.0, s_lo, s_hi)
	elif two:
		sx = 0.5 * (s_lo + s_hi)   # (the pair wider than its box: centred, until the zoom has made the room or the split has opened)
	if two:
		sx = _two_centre(0, sx, s_lo, s_hi, (CamParams.POC_TWO_X1 - CamParams.POC_TWO_X0) * W, W)
	gx = SimWrap.wrap(gx + sx)
	var shot_y: float = mt.y   # the height a shot's angle has the picture at
	if _pitch_shot == 0.0:   # (the height tilt alone keeps the boxes: they are a few hundredths of the height off as drawn, inside their room)
		var sy: float = 0.0
		if y_lo <= y_hi:
			var b_lo: float = maxf(y_lo, q_lo)
			var b_hi: float = minf(y_hi, q_hi)
			sy = clampf(0.0, b_lo, b_hi) if b_lo <= b_hi else clampf(0.0, y_lo, y_hi)
			if b_lo > b_hi and not (_poc_roof.is_empty() and _poc_jug.is_empty()):
				sy = clampf(clampf(0.0, q_lo, q_hi), y_lo, y_hi)   # (the roof look: where the contact can't keep to its box yet, the seats' box edge nearest it, so the goal leans toward it as the zoom makes room, never a step when it fits)
		elif two:
			sy = 0.5 * (y_lo + y_hi)
		if two and not _jug_open():   # (the juggle look leans the picture; the pair is centred again POC_JUG_HOLD after it)
			sy = _two_centre(1, sy, y_lo, y_hi, (CamParams.POC_TWO_Y1 - CamParams.POC_TWO_Y0) * H, H)
		gy += sy
	else:
		if whole_body and not two:
			# (whole-body: the aim has him at PLANE_Y or lower, under his box: a shot never rests him lower than WB_Y1)
			for kb in keep:
				if bool(kb[1]):
					shot_y = minf(shot_y, _gy(kb[0], SimWrap.sdx(gx, kb[0].x)) + (CamParams.WB_Y1 - CamParams.PLANE_Y) * H)
		gy = shot_y   # (pitched: the aim's height, through the follower)
	gy = clampf(gy, CamParams.CAM_Y_MIN, SimConst.CEILING - CamParams.CAM_Y_TOP)
	if _jug_open() and _pitch_shot == 0.0:
		var lean_cap: float = jug_lean_v * H * DT   # (the juggle look: the goal leans up or down at most POC_JUG_LEAN_V of the height a second, so a run of slams is a slow drift, not a bob)
		gy = _poc_goal.y + clampf(gy - _poc_goal.y, -lean_cap, lean_cap)
		if whole_body and y_lo <= y_hi:
			gy = clampf(gy, _poc_goal.y + y_lo, _poc_goal.y + y_hi)   # (whole-body: the lean is slow, the player is not, so it never holds the goal off the player's own box)
	var gv := Vector3(SimWrap.sdx(_poc_goal.x, gx), gy - _poc_goal.y, zg - _poc_goal.z) / DT
	# what the kept bodies moved themselves this tick, each way: the most the goal's pace may be
	var lo := Vector2.ZERO
	var hi := Vector2.ZERO
	var slo := Vector2(1.0e18, 1.0e18)   # (lead-room: what each player moved, the least and the most, each way)
	var shi := Vector2(-1.0e18, -1.0e18)
	var at: Dictionary = {}
	for kb in keep:
		if kb[0] is Dictionary:
			continue   # (a roof look's point: it doesn't move)
		var id: int = kb[0].get_instance_id()
		at[id] = Vector2(float(kb[0].x), float(kb[0].y))
		if _poc_at.has(id):
			var mv := Vector2(SimWrap.sdx(float(_poc_at[id].x), float(kb[0].x)), float(kb[0].y) - float(_poc_at[id].y))
			lo = Vector2(minf(lo.x, mv.x), minf(lo.y, mv.y))
			hi = Vector2(maxf(hi.x, mv.x), maxf(hi.y, mv.y))
			if bool(kb[1]):
				slo = Vector2(minf(slo.x, mv.x), minf(slo.y, mv.y))
				shi = Vector2(maxf(shi.x, mv.x), maxf(shi.y, mv.y))
	_poc_at = at
	_two_still = _two_still + DT if maxf(maxf(-lo.x, hi.x), maxf(-lo.y, hi.y)) / DT < CamParams.POC_TWO_SLOW else 0.0
	if not _poc_roof.is_empty() and not two:
		_poc_roof_t = time
	if time - _poc_roof_t <= 1.0:
		gv.x = 0.0
		gv.y = 0.0   # (the roof look and a second after it: the goal's steps are the capped approach's, not its pace's)
	elif focus_ease:
		# the goal's pace is only what the bodies it follows moved themselves: where it jumps (to a new focus, or as the zoom comes in and the
		# boxes shrink with it), the jump is the capped approach's, eased
		gv.x = clampf(gv.x, lo.x / DT, hi.x / DT)
		if _pitch_shot == 0.0:   # (pitched by a shot, its height is the shot's, not a box's)
			gv.y = clampf(gv.y, lo.y / DT, hi.y / DT)
		elif two or pitch_ease:
			gv.y = (shot_y - _poc_my) / DT if _poc_pitched else 0.0   # (the shot's own height moving, not the jump to it as the shot begins)
	var gv_was: Vector3 = _poc_gv
	var gk := Vector3(CamParams.POC_GV_K, CamParams.POC_GV_K * (CamParams.WB_GV_Y if whole_body and not two else 1.0), CamParams.POC_GV_K)
	_poc_gv += (gv - _poc_gv) * gk
	if lunge_gentle > 0 and not two:
		# (the new lunge camera: the picture takes up a pace no faster than this a second, each second)
		var dl := Vector2(_poc_gv.x - gv_was.x, _poc_gv.y - gv_was.y).limit_length((CamParams.LUNGE_EASE if lunge_gentle == 1 else CamParams.LUNGE_EASE_GENTLE) * W * DT)
		_poc_gv.x = gv_was.x + dl.x
		_poc_gv.y = gv_was.y + dl.y
	if two:
		# (a lunge: the picture takes up his pace no faster than this, and no more of it: the edge still keeps him in)
		var pace: float = _two_pace_cap(keep, slo, shi, W)
		var dg := Vector2(_poc_gv.x - gv_was.x, _poc_gv.y - gv_was.y).limit_length(CamParams.POC_TWO_PICK * W * DT * (CamParams.POC_TWO_LEAD_PICK if _two_lead_now() else 1.0))
		var g2: Vector2 = (Vector2(gv_was.x, gv_was.y) + dg).limit_length(pace)
		_poc_gv.x = g2.x
		_poc_gv.y = g2.y
	_poc_pitched = _pitch_shot != 0.0
	_poc_my = shot_y
	_poc_goal = Vector3(gx, gy, zg)
	# the follower
	var err := Vector3(SimWrap.sdx(_poc_pos.x, gx), gy - _poc_pos.y, zg - _poc_pos.z)
	var Ws: float = vw / exp(_poc_pos.z)
	var give: float = 1.0
	for kb in keep:
		var b = kb[0]
		var fx: float = 0.5 + SimWrap.sdx(_poc_pos.x, b.x) * _gk(b) / Ws
		var fy: float = CamParams.PLANE_Y + (_poc_pos.y - _gy(b, SimWrap.sdx(_poc_pos.x, b.x))) * exp(_poc_pos.z) / vh
		if fx < CamParams.POC_GIVE_BOX or fx > 1.0 - CamParams.POC_GIVE_BOX or fy < CamParams.POC_GIVE_BOX or fy > (_wb_edge1(exp(_poc_pos.z)) + CamParams.POC_HARD if whole_body and bool(kb[1]) else 1.0) - CamParams.POC_GIVE_BOX:
			give = CamParams.POC_GIVE
	if two and _two_lead_now():
		give = CamParams.POC_GIVE   # (lead-room: the pair's middle outside their box brings the picture back as sharply as near an edge)
	if _lunge_aim:
		give = CamParams.POC_GIVE   # (a lunge's early start: as sharply as near an edge, then eased by its pace's own limit)
	var cap: float = CamParams.POC_ACC * Ws * give
	var capz: float = CamParams.POC_ACC_Z * give
	# the approach (the error the goal's own pace leaves), braked in time and capped; the goal's pace itself is kept, smoothed
	var lag := Vector3(err.x - _poc_gv.x * CamParams.POC_GV_LEAD, err.y - _poc_gv.y * CamParams.POC_GV_LEAD, err.z)
	var vzm: float = CamParams.POC_ZOOM_VMAX * give
	if two and err.z < 0.0:
		capz = maxf(capz, CamParams.POC_TWO_OUT * 6.0)
		vzm = maxf(vzm, CamParams.POC_TWO_OUT)   # (two players parting: the zoom out keeps up with them, eased)
	elif two:
		vzm = maxf(vzm, CamParams.POC_TWO_IN)
		capz = maxf(capz, CamParams.POC_TWO_IN_ACC)
	if _poc_sweeping and err.z < 0.0:
		vzm = maxf(vzm, CamParams.POC_SWEEP_OUT)   # (calm-sweep: out fast enough to matter, eased)
		capz = maxf(capz, CamParams.POC_SWEEP_OUT * 6.0)
	_poc_vel = Vector3(_poc_axis(lag.x, _poc_vel.x, 0.0, cap), _poc_axis(lag.y, _poc_vel.y, 0.0, cap), _poc_axis(lag.z, _poc_vel.z, 0.0, capz))
	_poc_vel.z = clampf(_poc_vel.z, -vzm, vzm)   # (the zoom never faster than a fifth a second, but where a kept body is at his edge)
	if pile_top_speed > 0.0 and not two:
		# Orb's top speed: while a fight is on and everyone kept is clear of the edge, the picture moves no faster than this. It is brought down to it
		# no faster than TOP_EASE a second each second (never a jolt of its own), and near the edge it gives way; the hard keep below still holds
		var vt := Vector2(_poc_vel.x + _poc_gv.x, _poc_vel.y + _poc_gv.y)
		if fight and give == 1.0:
			var lim: float = maxf(pile_top_speed * Ws, _top_was - CamParams.TOP_EASE * Ws * DT)
			if vt.length() > lim:
				var k: float = lim / vt.length()
				_poc_vel.x *= k
				_poc_vel.y *= k
				_poc_gv.x *= k
				_poc_gv.y *= k
				vt *= k
		_top_was = vt.length()
	_poc_pos = Vector3(SimWrap.wrap(_poc_pos.x + (_poc_vel.x + _poc_gv.x) * DT), _poc_pos.y + (_poc_vel.y + _poc_gv.y) * DT, _poc_pos.z + _poc_vel.z * DT)
	if two:
		# neither player is ever let out: wide enough for both first, then the same least move for each below
		var need: float = _two_need()
		if need * exp(_poc_pos.z) > 1.0:
			_poc_pos.z = -log(need)
			_poc_vel.z = minf(_poc_vel.z, 0.0)
			poc_snap_t = time
	var zo: float = _poc_pos.z   # the zoom this picture is drawn at
	if two and whole_body:
		# (whole-body: both of them, head and feet. Only the drawn zoom: the split opens on how the chests strain the follower's own, as without it)
		zo = minf(zo, -log(maxf((absf(float(_F[0].y) - float(_F[1].y)) + CamParams.BODY_H) / (1.0 - 2.0 * CamParams.WB_EDGE) / vh, 1.0e-6)))
	# a seat is never let out: the least move that has his chest POC_HARD inside, the speed that way kept
	var Wn: float = vw / exp(zo)
	for kb in keep:
		if not bool(kb[1] if kb.size() < 3 else kb[2]):
			continue
		var b = kb[0]
		var iv2: Vector2 = _poc_span(SimWrap.sdx(_poc_pos.x, b.x), Wn / _gk(b), CamParams.POC_HARD, 1.0 - CamParams.POC_HARD)
		var hx: float = clampf(0.0, iv2.x, iv2.y) if iv2.x <= iv2.y else 0.0
		if hx != 0.0:
			_poc_pos.x = SimWrap.wrap(_poc_pos.x + hx)
			poc_snap_t = time
			_poc_vel.x = maxf(_poc_vel.x, 0.0) if hx > 0.0 else minf(_poc_vel.x, 0.0)
	var Hn: float = vh / exp(zo)
	for kb in keep:
		if not bool(kb[1] if kb.size() < 3 else kb[2]):
			continue
		var chy: float = _gy(kb[0], SimWrap.sdx(_poc_pos.x, kb[0].x))
		var ylo: float = chy + ((_wb_edge0(exp(zo)) if whole_body else CamParams.POC_HARD) - CamParams.PLANE_Y) * Hn
		var yhi: float = chy + ((_wb_edge1(exp(zo)) if whole_body else 1.0 - CamParams.POC_HARD) - CamParams.PLANE_Y) * Hn
		if ylo <= yhi and (_poc_pos.y < ylo or _poc_pos.y > yhi):
			var hy: float = clampf(_poc_pos.y, ylo, yhi) - _poc_pos.y
			_poc_pos.y += hy
			poc_snap_t = time
			_poc_vel.y = maxf(_poc_vel.y, 0.0) if hy > 0.0 else minf(_poc_vel.y, 0.0)
	var fr_b = null
	_lrt_one = false
	if finish_room and whole_body and not two and not reduced_motion:
		for kb in keep:
			if fr_b == null and bool(kb[1]) and not kb[0] is Dictionary:
				fr_b = kb[0]
		_fr_tick(S, S.fighters.find(fr_b) if fr_b != null else -1)
		if launch_room:
			_lr_tick(S, S.fighters.find(fr_b) if fr_b != null else -1, zo)
			var fr_w: float = log(1.0 + CamParams.FR_WIDE) * _fr if launch_room_wide else 0.0
			if launch_room_top:   # (never under launch-room's own size for it, also when calm-sweep takes the picture out while it's still on its way back)
				_lrt_one = true
				zo -= minf(_lr, maxf(zo - fr_w - log(CamParams.LR_SMALLEST * vh / CamParams.BODY_H), 0.0)) + fr_w
			else:
				zo -= _lr + fr_w
		else:
			zo -= log(1.0 + CamParams.FR_WIDE) * _fr
		Hn = vh / exp(zo)
	else:
		_lr = 0.0
		_lr_v = 0.0
		_lr_goal = 0.0
		_lrt.clear()
		_lrt_on = Vector2.ZERO
	var down: float = _fr if not launch_room else maxf(_fr, _smootherstep(clampf(_lr / CamParams.LR_LOWER, 0.0, 1.0)))
	if launch_room_top:   # (the player stays let down as long as it stays out: finish-room's own room shuts after FR_HOLD)
		down = maxf(down, _smootherstep(clampf(_lrt_on.x, 0.0, 1.0)))
	var room: float = 0.0   # finish-room: how much higher the picture is drawn, for him to stand at FR_Y in it (the follower doesn't know, so nothing is left to undo)
	if fr_b != null and down > 0.0:
		var at_y: float = CamParams.PLANE_Y + (_poc_pos.y - _gy(fr_b, SimWrap.sdx(_poc_pos.x, fr_b.x))) / Hn
		room = down * maxf(minf(CamParams.FR_Y, _wb_edge1(exp(zo))) - at_y, 0.0) * Hn
	_mx = _poc_pos.x
	_my = _poc_pos.y + room
	if launch_room_top and not two:
		_ljt_tick(S, exp(zo), room, fr_b != null)
	if slide_hold:   # (drawn only, as the room above: the follower doesn't know)
		_sld_tick(S, keep, zo)
	_my = clampf(_my, CamParams.CAM_Y_MIN, SimConst.CEILING - CamParams.CAM_Y_TOP)
	_mz = exp(zo - (_sld_w if slide_hold else 0.0))



## slide-hold (docs/camera/pending/slide-hold): somebody a player finishes along the ground stops in the picture. Where they'll stop is known as they leave: the
## game's own step is walked ahead on a copy of the body (WorldContact.stepBody, as DirLaunch does), SLD_STEPS of it a tick. The picture then goes over once, eased
## along the whole way, just far enough to hold the stop and every player it holds now, stays SLD_STAY after the stop, and goes back over SLD_BACK. The players come
## first: the room beside them is never given up. An enemy about to hit one of them comes next (section 16): what the picture shows of them without the move stays in it. A blow of theirs at anybody else lets go at once (SLD_LET). The picture is no wider for it. A stop it can't hold leaves it where it is.
## Works on what is drawn (_mx, _my), zo its size (log). Reads the match and writes nothing in it.
func _sld_tick(S: SimState, keep: Array, zo: float) -> void:
	var z: float = exp(zo)
	if sld_drawn and _pw_w > 0.0:   # (the size _pw_widen will draw it at: further out by the share, but not past the size floor)
		var out: float = z * exp(-_pw_w)
		z = clampf(_pw_floor() * vh_s / CamParams.BODY_H, out, z)
	var bh: float = CamParams.BODY_H
	var W0: float = vw / z   # (the picture without the opening)
	var H0: float = vh / z
	var may: float = minf(log(1.0 + sld_open), maxf(log(z * bh / (vh * CamParams.SLD_TALL)) - 1.0e-6, 0.0))   # (how far it may open now: SLD_OPEN, and the players still SLD_TALL)
	var share: float = 0.0
	for e in _sld:   # (on the slide's own clock, so going over and opening are one move)
		share = maxf(share, e.wide * _smootherstep(e.go) * (1.0 - _smootherstep(e.back)))
	_sld_w = minf(share, may)
	z *= exp(-_sld_w)
	var W: float = vw / z
	var H: float = vh / z
	var me: Array = []
	var by_me: Array = []
	for kb in keep:
		if bool(kb[1]) and not kb[0] is Dictionary:
			me.append(kb[0])
			by_me.append(S.fighters.find(kb[0]))
	if me.is_empty():
		_sld.clear()
		_sld_by = Vector2.ZERO
		_sld_w = 0.0
		return
	var one: bool = sld_two or _sld_one(S)
	if not one:   # (somebody has joined: what's in hand goes back, as for the player's next fight)
		for e in _sld:
			e.let = true
			e.no = e.no or e.go == 0.0
	for k in range(SimHorde.seats, S.fighters.size() if one else 0):
		var f = S.fighters[k]
		if not _sld_flies(f):
			continue
		var by: int = DirHorde._tg(f, DirFinish.F_BY)
		var at: int = DirHorde._tg(f, DirFinish.F_AT)
		if not (by % 8 - 1) in by_me or not (by / 8) in [DirFinish.ACROSS, DirFinish.DOWN_AWAY, DirFinish.PAST]:
			continue
		var known: bool = false
		for e in _sld:
			known = known or (e.k == k and e.at == at)
		if not known:
			_sld.append({"k": k, "at": at, "b": null, "n": 0, "rest": 0, "since": 0, "ready": false, "no": false, "x": 0.0, "y": 0.0, "z": f.z, "to": Vector2.ZERO, "v": Vector2.ZERO, "go": 0.0, "dur": 1.0, "end": -1, "back": 0.0, "by": by % 8 - 1, "let": false, "stop": 0, "asked": Vector2.ZERO, "wide": 0.0, "low": PackedFloat64Array()})
	if _sld.is_empty():
		_sld_was.clear()
		_sld_by = Vector2.ZERO
		return
	var side := Vector2.ZERO    # the room wanted to the right and to the left, and up and down: the fourth powers' sum, so that a second slide joins in softly
	var up := Vector2.ZERO
	var most := Vector4(1.0e9, 1.0e9, 1.0e9, 1.0e9)   # ... and how much of it the players leave: right, left, up, down
	var e0: float = _wb_edge0(z)
	var e1: float = _wb_edge1(z)
	for b in me:
		var dx: float = SimWrap.sdx(_mx, b.x) * _gk(b)
		var fy: float = CamParams.PLANE_Y + (_my - _gy(b, SimWrap.sdx(_mx, b.x))) / H
		most = Vector4(minf(most.x, dx + (0.5 - CamParams.SLD_ME) * W), minf(most.y, (0.5 - CamParams.SLD_ME) * W - dx), minf(most.z, (e1 - fy) * H), minf(most.w, (fy - e0) * H))
	var foes: Array = _sld_threats(S, W0, H0) if sld_foes else []
	var take := Vector4.ZERO
	for q in foes:   # (the side edge keeps SLD_AIR free beside half a body)
		var dx: float = SimWrap.sdx(_mx, q.x) * _gk(q)
		var fy: float = CamParams.PLANE_Y + (_my - _gy(q, SimWrap.sdx(_mx, q.x))) / H
		var side_room: float = (0.5 - CamParams.SLD_AIR) * W - CamParams.SLD_LIES * bh
		var left := Vector4(dx + side_room, side_room - dx, (e1 - fy) * H, (fy - e0) * H)
		if sld_leads:   # (the room comes 2 / SLD_FOE seconds behind what's asked, so it's asked for where they'll be by then, at their pace beside the player's; never less than where they are)
			var p = S.fighters[int(S.horde.mark[S.fighters.find(q)])]
			var gox: float = (float(q.vx) - float(p.vx)) * _gk(q) * 2.0 / CamParams.SLD_FOE
			var goy: float = (float(q.vy) - float(p.vy)) * 2.0 / CamParams.SLD_FOE   # (up is more)
			left += Vector4(minf(gox, 0.0), minf(-gox, 0.0), minf(goy, 0.0), minf(-goy, 0.0))
		for c in range(4):
			take[c] = maxf(take[c], clampf(most[c] - left[c], 0.0, maxf(most[c], 0.0)))
	for q in (_sld_close if sld_foes else []):   # (up and down only: to the side it would cost the slide its room for somebody who may never strike)
		var fy: float = CamParams.PLANE_Y + (_my - _gy(q, SimWrap.sdx(_mx, q.x))) / H
		take.z = maxf(take.z, clampf(most.z - (e1 - fy) * H, 0.0, maxf(most.z, 0.0)))
		take.w = maxf(take.w, clampf(most.w - (fy - e0) * H, 0.0, maxf(most.w, 0.0)))
	if _sld_by.length() < 1.0 or sld_snap:   # (nothing of the move is drawn yet: no way to go)
		_sld_foe = take
		_sld_foe_v = Vector4.ZERO
	else:
		_sld_foe_v += (CamParams.SLD_FOE * CamParams.SLD_FOE * (take - _sld_foe) - 2.0 * CamParams.SLD_FOE * _sld_foe_v) * DT
		_sld_foe += _sld_foe_v * DT
	var own: Vector4 = most   # (the players' room, the enemies' not taken off)
	most -= _sld_foe
	var stays: Array = []
	for e in _sld:
		_sld_walk(S, e)
		if sld_lets and not e.let and _sld_fights(S, S.fighters[e.by], e.k) and not (slide_stays and _sld_shows(S, e.by)):
			e.let = true   # (the player's own fight first: they're at somebody else)
			e.no = e.no or e.go == 0.0
		if e.ready and not e.no and e.go == 0.0 and e.end < 0:   # (each tick until it sets off: whether the picture can hold the stop and the players at all. The stop told, the players and the picture's size all still change)
			var gap: float = 0.0
			for b in me:
				gap = maxf(gap, absf(SimWrap.sdx(b.x, e.x)))
			var aside: float = gap
			for q in foes:   # (one that would keep the picture from the stop: it doesn't set off for half of it)
				gap = maxf(gap, absf(SimWrap.sdx(q.x, e.x)) - (CamParams.SLD_ME - CamParams.SLD_AIR) * W)
			e.asked = Vector2(gap, (1.0 - CamParams.SLD_ME - CamParams.SLD_AIR) * vw / exp(zo) * CamParams.SLD_GROWS + (CamParams.SLD_OVER - CamParams.SLD_LIES) * bh)
			var under: float = 0.0   # (how far it stops under a player)
			for b in me:
				under = maxf(under, _gy(b, SimWrap.sdx(_mx, b.x)) - _gy(e, SimWrap.sdx(_mx, e.x)))
			var opens: bool = _sld_takes(gap, under, W0, H0, 0.0) <= exp(may) and _sld_takes(gap, under, W0, H0, CamParams.SLD_SPARE * bh) > 1.0
			if (gap <= e.asked.y or opens) and (not sld_near_only or aside <= CamParams.SLD_ASIDE * bh and under <= CamParams.SLD_DEEP * bh):
				if opens:   # (once, as it sets off, and only as far as this stop needs)
					e.wide = may if sld_open_all else clampf(log(_sld_takes(gap, under, W0, H0, CamParams.SLD_SPARE * bh)), 0.0, may)
				e.dur = float(clampi(e.stop - S.tick - CamParams.SLD_EARLY, CamParams.SLD_MOVE0, CamParams.SLD_MOVE1))
				e.go = 1.0e-6
		if e.end >= 0 and (e.no or e.go == 0.0) or e.back >= 1.0 and e.end >= 0:
			continue
		stays.append(e)
		if e.no or e.go == 0.0:
			continue
		e.go = minf(e.go + 1.0 / e.dur, 1.0)
		if e.let:   # (the way over runs on under it, so the pace has no corner)
			e.back = minf(e.back + 1.0 / CamParams.SLD_LET, 1.0)
		elif e.end >= 0 and S.tick - e.end >= CamParams.SLD_STAY:
			e.back = minf(e.back + 1.0 / CamParams.SLD_BACK, 1.0)
		var w: float = _smootherstep(e.go) * (1.0 - _smootherstep(e.back))
		var dx: float = SimWrap.sdx(_mx, e.x)
		var gk: float = _gk(e)
		var edge: float = (0.5 - CamParams.SLD_AIR) * W - CamParams.SLD_LIES * bh
		side += Vector2(pow(w * _sld_soft(dx * gk - edge), 4.0), pow(w * _sld_soft(-dx * gk - edge), 4.0))
		# (up and down where it will be drawn once the picture is over there)
		var fy: float = CamParams.PLANE_Y + (_my - _gy(e, clampf(dx, -edge / gk, edge / gk))) / H
		up += Vector2(pow(w * _sld_soft((e0 - fy) * H), 4.0), pow(w * _sld_soft((fy - e1) * H), 4.0))
	_sld = stays
	var was: Vector2 = _sld_by
	_sld_by = Vector2(_sld_least(pow(side.x, 0.25), most.x) - _sld_least(pow(side.y, 0.25), most.y), _sld_least(pow(up.x, 0.25), most.z) - _sld_least(pow(up.y, 0.25), most.w))
	if sld_back and S.tick - _sld_at_t == 1:
		var all: Vector2 = _sld_by
		_sld_by = _sld_give(was, all, own, CamParams.SLD_GIVES * W)
		if _sld_by != all:   # (Game Design, section 16: somebody winding up comes before the smooth picture, by as much as they need)
			var winds: Array = foes.filter(func(q): return q.hd.phase == 3)
			if not winds.is_empty() and _cur != null:
				_sld_by = _sld_hold(winds, _sld_by, all, z)
	_mx = SimWrap.wrap(_mx + _sld_by.x)
	_my += _sld_by.y
	_sld_at = Vector2(_mx, _my)
	_sld_at_t = S.tick


## The enemies about to hit a player whose whole body the picture shows without the move: winding up at one, or free to within sld_soon ticks (DirHorde._mayWind's own terms: the tick they're
## ready, a lane free at that player, and the 8 bh: there now, or by then at the pace of its last tick; no more than 60 units of it a tick). One that is only near gets no room.
func _sld_threats(S: SimState, W: float, H: float) -> Array:
	var out: Array = []
	sld_near = [0, 0, 0]
	_sld_close = []
	for k in range(SimHorde.seats, S.fighters.size()):
		var f = S.fighters[k]
		var m: int = int(S.horde.mark[k])
		if f.out or f.hd == null or m < 0 or m >= SimHorde.seats or S.fighters[m].out or f.hd.phase != 3 and f.hd.phase != 2 and not _in_reach(S, k):
			_sld_was.erase(k)
			continue
		var d: float = DirBands.dist(S.fighters[m], f)
		var had: Array = _sld_was.get(k, [m, d])
		_sld_was[k] = [m, d]
		var ahead: float = clampf(float(had[1]) - d, 0.0, 60.0) * sld_soon if sld_paced and int(had[0]) == m else 0.0
		if f.hd.phase != 3 and d - ahead > CamParams.HORDE_REACH_BH * CamParams.BODY_H:
			continue
		var fy: float = CamParams.PLANE_Y + (_my - _gy(f, SimWrap.sdx(_mx, f.x))) / H
		if absf(SimWrap.sdx(_mx, f.x) * _gk(f)) <= 0.5 * W - CamParams.SLD_SEEN and fy <= 1.0 and fy >= CamParams.BODY_H / H:
			var P = S.fighters[m]
			var kind: int = 0 if f.hd.phase == 3 else 1 if f.hd.phase == 2 and P.hd.phase == 2 and _sld_free(S, m, S.tick + sld_soon) and int(f.hd.ready) <= S.tick + sld_soon else 2
			sld_near[kind] += 1
			if kind < 2:
				out.append(f)
			elif d <= CamParams.SLD_CLOSE * CamParams.BODY_H:
				_sld_close.append(f)
	return out


## Whether a lane at player m is free by tick `by` (DirHorde._lane, looked at ahead).
static func _sld_free(S: SimState, m: int, by: int) -> bool:
	for i in range(DirHorde.perPlayer()):
		var at: int = int(S.horde.lane[m * SimHorde.places + i])
		if at >= 0 and at <= by:
			return true
	return false


## Whether a player has a blow in hand for anybody but body k.
static func _sld_fights(S: SimState, P, k: int) -> bool:
	if P.out or P.hd == null or P.hd.at == 0:
		return false
	var to = DirHorde._blowBody(S, P)
	return to != null and to != S.fighters[k]


## Whether one player is in the Pile-On. Somebody down and waiting to come back is still in it; a seat nobody has taken has the computer on it and is out.
static func _sld_one(S: SimState) -> bool:
	var n: int = 0
	for s in range(mini(SimHorde.seats, S.fighters.size())):
		n += int(S.fighters[s].ai == null or not S.fighters[s].out)
	return n <= 1


## slide-stays: whether the last picture drawn shows player `by`, the enemy their blow in hand is for and everybody winding up at them, whole. It's a tick old, and the picture as the player has it (_shown, pile-wider's share in it).
func _sld_shows(S: SimState, by: int) -> bool:
	if _shown == null or _shown.sep > 0.0:
		return false
	var P = S.fighters[by]
	var all: Array = [P, DirHorde._blowBody(S, P)]
	for k in range(SimHorde.seats, S.fighters.size()):
		var f = S.fighters[k]
		if not f.out and f.hd != null and f.hd.phase == 3 and int(S.horde.mark[k]) == by:
			all.append(f)
	for q in all:
		for at in [[0.0, 2.0], [0.0, CamParams.CHEST], [0.0, CamParams.BODY_H - 2.0], [-CamParams.SLD_WHOLE, CamParams.CHEST], [CamParams.SLD_WHOLE, CamParams.CHEST]]:
			var o: Vector2 = DrawnPlace.at(_shown, 0, float(q.x) + float(at[0]), float(q.y), float(q.z), float(at[1]))
			if o.x < 0.0 or o.x > vw or o.y < 0.0 or o.y > vh:
				return false
	return true


## Whether a pack body is on its way from a player's finish: sent, no longer held, and not down yet.
static func _sld_flies(f) -> bool:
	return f.hd != null and not f.out and f.state == "launched" and DirFinish.sent(f) and not DirFinish.held(f)


## Where slide e stops: the walk ahead, a share of it this tick; the place told eases to a new answer. Once the body is down, where it was last.
func _sld_walk(S: SimState, e: Dictionary) -> void:
	var f = S.fighters[e.k]
	if e.end < 0 and (not _sld_flies(f) or DirHorde._tg(f, DirFinish.F_AT) != e.at):
		e.end = S.tick
		e.b = null
	if e.end < 0:
		e.to = Vector2(f.x, f.y) if not e.ready else e.to
		e.last = Vector2(f.x, f.y)
		e.z = f.z
		e.since += 1
		if e.b == null and (not e.ready or e.since >= CamParams.SLD_AGAIN):
			e.b = WorldContact._cloneBody(WorldContact.toBody(S, f))
			e.n = 0
			e.low = PackedFloat64Array()
			e.since = 0
		if e.b != null:
			var b: WorldContact.Body = WorldContact._cloneBody(e.b)   # (a copy each tick: whoever keeps a copy of this camera keeps its body too)
			var low: PackedFloat64Array = e.low.duplicate()   # (how high it lies on each of the last SLD_EARLY ticks of the way)
			for _q in range(CamParams.SLD_STEPS):
				if b.done or e.n >= CamParams.SLD_FAR:
					break
				WorldContact.stepBody(S, b, DT, _sld_ev)
				_sld_ev.clear()
				e.n += 1
				low.append(b.y)
				if low.size() > CamParams.SLD_EARLY:
					low.remove_at(0)
			e.b = b
			e.low = low
			if b.done or e.n >= CamParams.SLD_FAR:
				e.to = Vector2(b.x, b.y)
				if sld_low:   # (the picture is there SLD_EARLY ticks before the stop, and by then the body may lie lower than it stops: rolling through a dip)
					for y in low:
						e.to.y = minf(e.to.y, y)
				e.rest = maxi(e.n - e.since, 0)
				e.stop = S.tick + e.rest
				e.b = null
				e.ready = true
				if e.go == 0.0:   # (nothing has moved for it yet: the new answer as it is)
					e.x = e.to.x
					e.y = e.to.y
					e.v = Vector2.ZERO
				sld_told.append([S.tick, e.k, e.to.x, e.rest])
				if sld_told.size() > 256:
					sld_told.pop_front()
	elif e.has("last"):
		e.to = e.last
	if e.ready:   # (a spring that never swings past)
		var far := Vector2(SimWrap.sdx(e.x, e.to.x), e.to.y - e.y)
		e.v += (CamParams.LR_IN * CamParams.LR_IN * far - 2.0 * CamParams.LR_IN * e.v) * DT
		e.x = SimWrap.wrap(e.x + e.v.x * DT)
		e.y += e.v.y * DT


## room-back: the move `by`, after `was` a tick ago, where giving it back takes the whole picture further than `least` in this tick (a player leapt, and the room for
## the slide went with them): only so much of it given back that the picture goes that far, and never past the room the players themselves leave (own). Any other tick is as it was.
func _sld_give(was: Vector2, by: Vector2, own: Vector4, least: float) -> Vector2:
	var went := Vector2(SimWrap.sdx(_sld_at.x, _mx + by.x), _my + by.y - _sld_at.y)
	for c in range(2):
		var back: float = by[c] - was[c]
		if absf(went[c]) <= least or back * was[c] >= 0.0 or back * went[c] <= 0.0:
			continue
		var kept: float = by[c] - signf(back) * minf(absf(went[c]) - least, absf(back))
		by[c] = clampf(kept, minf(-own[1 + 2 * c], by[c]), maxf(own[2 * c], by[c]))
	return by


## foe-first: from the move `kept` as far towards `all` (what it gives back with no line on its pace) as it takes to have everybody in winds whole in the picture drawn, and no
## further. Asked of the frame as it's drawn (DrawnPlace: the lens, the planet's curve, how near they stand), a tick old but for its place and size.
func _sld_hold(winds: Array, kept: Vector2, all: Vector2, z: float) -> Vector2:
	var fr: SplitFrame = _cur.duplicate()
	fr.cam_z[0] = z
	var holds := func(k: float) -> bool:
		var by: Vector2 = kept.lerp(all, k)
		fr.cam_x[0] = SimWrap.wrap(float(_cur.cam_x[0]) + SimWrap.sdx(_sld_at.x, _mx + by.x))
		fr.cam_y[0] = float(_cur.cam_y[0]) + _my + by.y - _sld_at.y
		for q in winds:
			for at in [[0.0, 2.0], [0.0, CamParams.CHEST], [0.0, CamParams.BODY_H - 2.0], [-CamParams.SLD_WHOLE, CamParams.CHEST], [CamParams.SLD_WHOLE, CamParams.CHEST]]:
				var o: Vector2 = DrawnPlace.at(fr, 0, float(q.x) + float(at[0]), float(q.y), float(q.z), float(at[1]))
				if o.x < 0.0 or o.x > vw or o.y < 0.0 or o.y > vh:
					return false
		return true
	if holds.call(0.0):
		return kept
	var lo := 0.0
	var hi := 1.0
	for n in range(10):
		var mid: float = 0.5 * (lo + hi)
		if holds.call(mid):
			hi = mid
		else:
			lo = mid
	return kept.lerp(all, hi)


## How many times as wide the picture W by H would have to be to hold a stop `gap` to the side of the farthest player and `under` below them, whole, with `spare` left:
## across, the player SLD_ME of the width in and the body lying SLD_LIES to either side; up and down, the player's head WB_EDGE of the height in and the body's feet at the edge.
static func _sld_takes(gap: float, under: float, W: float, H: float, spare: float) -> float:
	return maxf((gap + CamParams.SLD_LIES * CamParams.BODY_H + spare) / ((1.0 - CamParams.SLD_ME) * W), (under + CamParams.BODY_H + spare) / ((1.0 - CamParams.WB_EDGE) * H))


## The room n asked for, never less than it and never under 0, begun softly over SLD_SOFT.
static func _sld_soft(n: float) -> float:
	var s: float = CamParams.SLD_SOFT * CamParams.BODY_H
	return 0.5 * (n + sqrt(n * n + s * s))


## ... and no more of it than `most`, coming to it softly.
static func _sld_least(n: float, most: float) -> float:
	var m: float = maxf(most, 0.0)
	return 0.0 if n <= 0.0 or m <= 0.0 else n / pow(1.0 + pow(n / m, CamParams.SLD_CORNER), 1.0 / CamParams.SLD_CORNER)


## launch-room: how much wider the picture is for the bodies he has sent up (_lr), zo the picture's size (log) without it. For launch_room_ticks after a body
## goes, where it will be at the end of them (or at its top, if that comes first) is known from its speed: if its head would be over the edge there, the picture
## goes out that much, once. It comes back as soon as the last of them has had its ticks, or has turned back down.
func _lr_tick(S: SimState, seat: int, zo: float) -> void:
	var goal: float = 0.0
	var any: bool = false
	var stays: bool = false   # (launch-room-top: somebody is kept past launch-room's own ticks, or will be)
	if seat >= 0:
		var me = S.fighters[seat]
		var hit: bool = me.hurtT != _lrt_hurt
		_lrt_hurt = me.hurtT
		var z: float = exp(zo)
		var at_y: float = CamParams.PLANE_Y + (_poc_pos.y - _gy(me, SimWrap.sdx(_poc_pos.x, me.x))) * z / vh
		var stand: float = maxf(at_y, minf(CamParams.FR_Y, _wb_edge1(z)))
		var most: float = maxf(log(z * CamParams.BODY_H / (CamParams.LR_SMALLEST * vh)), 0.0)
		for k in range(SimHorde.seats, S.fighters.size()):
			var f = S.fighters[k]
			if f.hd == null or f.out or not DirFinish.sent(f) or DirFinish.held(f) or f.vy <= 0.0 and not launch_room_top:
				continue
			var by: int = DirHorde._tg(f, DirFinish.F_BY)
			var left: int = launch_room_ticks - (S.tick - (DirHorde._tg(f, DirFinish.F_AT) - 1))
			if by % 8 != seat + 1 or not (by / 8) in [DirFinish.UP, DirFinish.UP_AWAY]:
				continue
			var more: int = _lrt_left(S, k, f, hit) if launch_room_top else 0
			if more <= 0 and (left <= 0 or f.vy <= 0.0):
				continue
			any = true
			stays = stays or more > 0
			if more > 0:
				left = mini(maxi(left, CamParams.LRT_LEAD), more)
			var t: float = minf(left * DT, maxf(f.vy, 0.0) / SimJuggle.G_BASE)
			var head: float = f.y - me.y + f.vy * t - 0.5 * SimJuggle.G_BASE * t * t + (1.0 + CamParams.LR_AIR) * CamParams.BODY_H - CamParams.CHEST
			var wider: float = log(1.0 + CamParams.FR_WIDE) * _fr if launch_room_wide else 0.0
			if launch_room_sides:   # (the picture widens about its middle)
				var side: float = absf(SimWrap.sdx(_poc_pos.x, f.x) + f.vx * (left * DT if more > 0 else t)) + CamParams.LR_SIDE * CamParams.BODY_H
				goal = maxf(goal, clampf(log(z * side / ((0.5 - CamParams.WB_EDGE) * vw)) - wider, 0.0, most))
			if head > 0.0:
				goal = maxf(goal, clampf(log(z * head / ((stand - CamParams.WB_EDGE) * vh)) - wider, 0.0, most))
	if any:
		_lr_goal = maxf(_lr_goal, goal)
	else:   # (staying out for the next launch was tried: fewer trips out, but the fighters small for a fifth of the time and more)
		_lr_goal = 0.0
	if launch_room_top:
		var wo: float = CamParams.LR_IN if stays else CamParams.LR_BACK
		var vo: float = _lrt_on.y + (wo * wo * (float(stays) - _lrt_on.x) - 2.0 * wo * _lrt_on.y) * DT
		_lrt_on = Vector2(_lrt_on.x + vo * DT, vo)
	var w: float = CamParams.LR_IN if _lr_goal > _lr else CamParams.LR_BACK
	_lr_v += (w * w * (_lr_goal - _lr) - 2.0 * w * _lr_v) * DT
	_lr = maxf(_lr + _lr_v * DT, 0.0)
	if _lr == 0.0:
		_lr_v = maxf(_lr_v, 0.0)


## launch-room-top: no jump up or down. The room that lets the player down holds them at one height of the picture, so whatever moves them in one tick, or takes the
## room away in one, moves the whole picture. What a tick would add to the pace beyond LRT_JUMP is kept out (_ljt.off) and given back over LRT_CALM. The player's head
## and feet come first: never out of the picture for it.
func _ljt_tick(S: SimState, z: float, room: float, has: bool) -> void:
	var me = null
	for s in range(mini(SimHorde.seats, _F.size())):
		if me == null and _F[s] != null and not _F[s].out:
			me = _F[s]
	var raw: float = _my
	var py: float = float(me.y) if me != null else 0.0
	if _ljt.is_empty() or int(_ljt.tick) != S.tick - 1 or absf(raw - float(_ljt.raw)) * z > 0.5 * vw:   # (the first tick, back from another picture, or a cut)
		_ljt = {"tick": S.tick, "raw": raw, "step": 0.0, "off": 0.0, "v": 0.0, "py": py, "room": room, "poc": _poc_pos.y, "has": has, "new": true}
		return
	var step: float = raw - float(_ljt.raw)
	var more: float = step - float(_ljt.step)
	if absf(more) * z / vw > CamParams.LRT_JUMP and not bool(_ljt.new):
		if lrt_tell:
			lrt_jumps.append([S.tick, more * z / vw, py - float(_ljt.py), room - float(_ljt.room), _poc_pos.y - float(_ljt.poc), bool(_ljt.has), has, me.state if me != null else "nobody", me != null and me.rush != null])
		if lrt_ease:
			var takes: float = signf(more) * CamParams.LRT_JUMP * vw / z   # (a pace that stays is reached in a few ticks)
			_ljt.off = float(_ljt.off) - (more - takes)
			step = float(_ljt.step) + takes
	_ljt.v = float(_ljt.v) + (-CamParams.LRT_CALM * CamParams.LRT_CALM * float(_ljt.off) - 2.0 * CamParams.LRT_CALM * float(_ljt.v)) * DT
	_ljt.off = float(_ljt.off) + float(_ljt.v) * DT
	_my = raw + float(_ljt.off)
	if me != null and _ljt.off != 0.0:
		var chest: float = _gy(me, SimWrap.sdx(_mx, me.x))
		var H: float = vh / z
		_my = clampf(_my, minf(raw, chest + (_wb_edge0(z) - CamParams.PLANE_Y) * H), maxf(raw, chest + (_wb_edge1(z) - CamParams.PLANE_Y) * H))
		_ljt.off = _my - raw
	_ljt.merge({"tick": S.tick, "raw": raw, "step": step, "py": py, "room": room, "poc": _poc_pos.y, "has": has, "new": false}, true)


## launch-room-top: how many ticks more the picture stays out for body k: until LRT_PAST after the top its speed gave it as it left. None once it is down or caught,
## and none for any of them once the player is hit (launch-room's own ticks go on).
func _lrt_left(S: SimState, k: int, f, hit: bool) -> int:
	var at: int = DirHorde._tg(f, DirFinish.F_AT)
	var e: Array = _lrt.get(k, [-1, 0])
	if int(e[0]) != at:
		if f.vy <= 0.0:
			return 0
		e = [at, S.tick + int(ceil(f.vy / SimJuggle.G_BASE / DT)) + CamParams.LRT_PAST]
	if hit:
		e[1] = S.tick
	_lrt[k] = e
	return maxi(int(e[1]) - S.tick, 0) if _sld_flies(f) else 0


## finish-room: how far the room over him is open (_fr, 0 to 1), for a body this seat has just finished upward. From the blow, FR_IN seconds in, open until
## FR_HOLD after it, back over fr_out. Another blow doesn't open it again before it is shut.
func _fr_tick(S: SimState, seat: int) -> void:
	var new_blow: bool = false
	for k in range(SimHorde.seats, S.fighters.size()):
		var f = S.fighters[k]
		if f.hd == null or f.out or not DirFinish.sent(f):
			continue
		var by: int = DirHorde._tg(f, DirFinish.F_BY)
		var at: int = DirHorde._tg(f, DirFinish.F_AT)
		if by % 8 != seat + 1 or not (by / 8) in [DirFinish.UP, DirFinish.UP_AWAY] or at <= _fr_at:
			continue
		new_blow = new_blow or k != _fr_k or at - _fr_at > CamParams.FR_SAME   # (a body held at the blow has its clock set again as it goes: the same blow)
		_fr_at = at
		_fr_k = k
		_cb_way = signf(SimWrap.sdx(S.fighters[seat].x, f.x))
		_cb_way_t = time
	if new_blow and time - _fr_t >= CamParams.FR_HOLD + _fr_shut:
		_fr_t = time
		_fr_open = CamParams.CB_FR_IN if _cb_on() else CamParams.FR_IN   # (taken at the blow: the setting changed while it is open moves nothing)
		_fr_shut = CamParams.CB_FR_OUT if _cb_on() else fr_out
	var d: float = time - _fr_t
	_fr = _smootherstep(clampf(d / _fr_open, 0.0, 1.0)) * (1.0 - _smootherstep(clampf((d - CamParams.FR_HOLD) / _fr_shut, 0.0, 1.0)))


## calm-brawl: one player's own Pile-On picture under Reduce flashing, and only together with the room above a body sent up (without it a wider box would
## lose such a body sooner).
func _cb_on() -> bool:
	return calm_brawl and flash_reduced and whole_body and finish_room and not reduced_motion and _horde and not _poc_two()


## calm-brawl: whoever goes one way across for CB_GO at CB_GO_V or more has the far side of their box brought back, slowly (_cb_go, -1 to 1: which way and how far).
func _cb_tick(S: SimState, keep: Array) -> void:
	var v: float = 0.0
	var me = null
	if _cb_on():
		for kb in keep:
			if bool(kb[1]) and not kb[0] is Dictionary:
				me = kb[0]
				if _poc_at.has(kb[0].get_instance_id()):
					v = SimWrap.sdx(float(_poc_at[kb[0].get_instance_id()].x), float(kb[0].x)) / DT
				break
	if absf(v) < CamParams.CB_GO_V:
		_cb_s = 0.0
	elif signf(v) == signf(_cb_s):
		_cb_s += signf(v) * DT
	else:
		_cb_s = signf(v) * DT
	_cb_go = move_toward(_cb_go, signf(_cb_s) if absf(_cb_s) >= CamParams.CB_GO else 0.0, DT / CamParams.CB_GO_IN)
	var sent: bool = _cb_on() and time - _cb_way_t < CamParams.CB_SIDE_HOLD
	var need: float = 0.0
	if sent and me != null and _fr_k >= 0 and _fr_k < S.fighters.size():
		var f = S.fighters[_fr_k]
		var off: float = (SimWrap.sdx(me.x, f.x) + float(f.vx) * CamParams.CB_SIDE_LOOK) * _cb_way * _mz / vw   # (shares of the width, the way it goes)
		need = clampf((off + 1.0 - CamParams.CB_X0 - CamParams.CB_SIDE_KEEP) / (CamParams.POC_STILL_X0 - CamParams.CB_X0), 0.0, 1.0)
	_cb_side = move_toward(_cb_side, _cb_way * need, DT / (CamParams.CB_SIDE_IN if sent else CamParams.CB_GO_IN))


## many-above: an enemy that has left the picture by its top, feet and all, is listed with side 0, from where he is on the screen: in one view over its
## top edge, in a split over the top of the half he is nearer (its edge, or the divider where that half has one over it). A body past a side is that side's.
## The marker stays what it is for MANY_ABOVE_HOLD at least, whichever it is, so a body crossing the edge can't make it flicker.
func _above_marks(f: SplitFrame) -> void:
	var split: bool = sep >= 0.5
	var out: Array = []
	var by: Dictionary = {}
	for m in f.many_off:
		by[int(m[0])] = m
	for k in range(2, mini(_F.size(), _many_w.size())):
		if bool(_F_out[k]):
			_above.erase(k)
			continue
		var g = _F[k]
		var np: int = 0 if absf(SimWrap.sdx(f.cam_x[0], g.x)) <= absf(SimWrap.sdx(f.cam_x[1], g.x)) else 1
		if not bool(f.active[np]):
			np = 1 - np
		var p: Vector2 = f.screen_pos(np, g.x, g.y, float(g.z))
		var want: bool = p.x >= 0.0 and p.x <= vw and p.y < f.top_at(np, p.x)
		if want and f.two_up() and _in_half(f, 1 - np, f.screen_pos(1 - np, g.x, g.y, float(g.z))):
			want = false   # (the other half has him)
		var st: Array = _above.get(k, [false, -100.0])
		if want != bool(st[0]) and time - float(st[1]) >= CamParams.MANY_ABOVE_HOLD:
			st = [want, time]
		_above[k] = st
		if bool(st[0]):
			out.append([k, 0, np] if split else [k, 0])
		elif by.has(k):
			var m: Array = by[k]
			if int(m[1]) == 0:   # (the list's own "above", from his height over the fight: he is in the picture, or past a side)
				if _in_half(f, np, p):
					continue
				m = m.duplicate()
				m[1] = 1 if SimWrap.sdx(f.cam_x[np], g.x) >= 0.0 else -1
			out.append(m)
	f.many_off = out


static func _in_half(f: SplitFrame, i: int, p: Vector2) -> bool:
	return p.x >= 0.0 and p.x <= f.vw and p.y >= f.top_at(i, p.x) and p.y <= f.vh and f.in_half(i, p)


## The framing set of a match of more than two bodies (docs/camera/one-v-many.md section 3): the principals are the one
## (slot 0), the second principal (slot 1) and the one's partner now (the nearest of the others: a tag hands the fight to a
## guard, and he stands to striking distance). The others, nearest first, count by a weight: 1 while the zoom that fits them
## stays above the principals' pixel floor and MANY_KEEP of the principals' own, falling to 0 across a band of 10% either side of
## that limit, and the weight each body has *moves* (MANY_RATE a tick), so a body that joins or leaves never steps the frame:
## the extents, the focus pull and the span are weighted sums. A body higher than MANY_UP_BH over the principals, or deeper than
## MANY_DEPTH, has no weight (the first is a marker). The focus is the principals' midpoint, pulled toward the set's bounding
## centre by at most MANY_PULL of the width. Returns the target's mx, span (ahead), vertical spread and mid height, and
## fills `_many_marks`.
func _many_set(S: SimState, mx: float, ahead: float, dy: float, y_mid: float) -> Dictionary:
	var one = _F[0]
	var n: int = mini(_F.size(), _many_w.size())
	var near_k: int = 1
	var near_d: float = 1.0e18
	for k in range(1, n):
		if _horde and k >= 2 and bool(_F_out[k]):
			continue   # (a horde match: an away place is nobody's partner)
		var dk: float = absf(SimWrap.sdx(one.x, _F[k].x))
		if dk < near_d:
			near_d = dk
			near_k = k
	var cur_d: float = absf(SimWrap.sdx(one.x, _F[clampi(_many_partner, 1, n - 1)].x))
	if _horde and bool(_F_out[clampi(_many_partner, 1, n - 1)]) and clampi(_many_partner, 1, n - 1) >= 2:
		cur_d = 1.0e18   # (the partner went away: the nearest takes over)
	if near_d + CamParams.MANY_PARTNER_BH * CamParams.BODY_H < cur_d:
		_many_partner = near_k
	var ps: int = clampi(_many_partner, 1, n - 1)
	var lo: float = 0.0
	var hi: float = 0.0
	var y_lo: float = float(one.y)
	var y_hi: float = float(one.y)
	var r1: float = SimWrap.sdx(one.x, _F[1].x)
	lo = minf(lo, r1)
	hi = maxf(hi, r1)
	y_lo = minf(y_lo, float(_F[1].y))
	y_hi = maxf(y_hi, float(_F[1].y))
	var y_lo0: float = y_lo   # w12-target-frame-keep: the set's height without the bodies only the frame holds in it (for _tgf_vpull)
	var y_hi0: float = y_hi
	var tier: float = 1.0
	for f in _F:
		tier = maxf(tier, float(f.tier))
	var m: float = _m()
	var rel_mid: float = SimWrap.sdx(one.x, mx)
	var z0: float = zoom_u(vw, vh, maxf(ahead, hi - lo), maxf(dy, y_hi - y_lo), tier, m, false)
	var z_lim: float = minf(maxf(CamParams.MANY_PIX_PRINCIPAL / CamParams.BODY_H, z0 * CamParams.MANY_KEEP), z0)
	var order: Array = []
	if ps >= 2:
		order.append(ps)
	var rest: Array = []
	for k in range(2, n):
		if k != ps:
			rest.append(k)
	rest.sort_custom(func(a, b): return absf(SimWrap.sdx(one.x, _F[a].x) - rel_mid) < absf(SimWrap.sdx(one.x, _F[b].x) - rel_mid))
	order.append_array(rest)
	if ps == 1:
		order.push_front(-1)   # the second principal is already in; his weight stays 1
	var fz: float = (float(_F[0].z) + float(_F[1].z)) * 0.5
	var members: Array = []   # [slot, weight]
	for k in order:
		if k < 0:
			continue
		if _horde and bool(_F_out[k]):
			_many_w[k] = 0.0   # away (a horde match): no weight, so a body that arrives in this slot eases in
			continue
		var g = _F[k]
		var gy: float = float(g.y)
		var rk: float = SimWrap.sdx(one.x, g.x)
		var tgt: float = 0.0
		var side: int = 1 if rk >= rel_mid else -1
		var marked: bool = false
		var tw: float = _target_any(S, k) if target_frame else 0.0   # w11-target-frame: a seat's kept target, held as a body in reach is
		var t_own: bool = false   # (w12: in the set only because the frame holds it)
		if absf(float(g.z) - fz) <= CamParams.MANY_DEPTH and tw > 0.0:
			t_own = not (k == ps or (_horde and _in_reach(S, k)))
			tgt = maxf(tw, 0.0 if t_own else 1.0)   # (a target above the marker height is framed too: the picture holds who the next press goes at)
		elif gy - maxf(y_hi, float(one.y)) > CamParams.MANY_UP_BH * CamParams.BODY_H:
			marked = true
			side = 0
		elif absf(float(g.z) - fz) > CamParams.MANY_DEPTH:
			tgt = 0.0   # out of the frame for sizing; drawn if he is on the screen
		elif k == ps or (_horde and _in_reach(S, k)):
			tgt = 1.0   # (a horde match: the pack in reach, as the partner)
		else:
			var nlo: float = minf(lo, rk)
			var nhi: float = maxf(hi, rk)
			var zc: float = zoom_u(vw, vh, maxf(ahead, nhi - nlo), maxf(dy, maxf(y_hi, gy) - minf(y_lo, gy)), tier, m, false)
			tgt = smoothstep(CamParams.MANY_JOIN * z_lim, CamParams.MANY_LEAVE * z_lim, zc)
		if _poc_on() and k >= SimHorde.seats and not marked:
			tgt = 1.0 if (_poc_is_focus(k) or (wind_move and bool(_poc_wind[k]))) else 0.0   # pile-on-calm: the seats' focus enemies (and, with POC_WIND_MOVE, a wind-up begun outside the picture); the rest are seen if they fit
		var w: float = float(_many_w[k])
		w = move_toward(w, tgt, CamParams.TARGET_RATE if (tw > 0.0 and tgt > w and not _in_reach(S, k)) else (CamParams.MANY_REACH_RATE if (_horde and tgt > w and _in_reach(S, k)) else CamParams.MANY_RATE))
		_many_w[k] = w
		if w > 0.0:
			var wlo: float = minf(lo, rk)
			var whi: float = maxf(hi, rk)
			lo = lerpf(lo, wlo, w)
			hi = lerpf(hi, whi, w)
			var wyl: float = minf(y_lo, gy)
			var wyh: float = maxf(y_hi, gy)
			y_lo = lerpf(y_lo, wyl, w)
			y_hi = lerpf(y_hi, wyh, w)
			if not t_own:
				y_lo0 = lerpf(y_lo0, minf(y_lo0, gy), w)
				y_hi0 = lerpf(y_hi0, maxf(y_hi0, gy), w)
			members.append([k, w])
		if marked or w < 0.5:
			_many_marks.append([k, side])
	var centre: float = (lo + hi) * 0.5
	var pull_max: float = CamParams.MANY_PULL * vw / maxf(_mz, 0.1)
	var pull: float = clampf(centre - rel_mid, -pull_max, pull_max)
	var fx: float = SimWrap.wrap(mx + pull)
	_many_dbg = [snappedf(rel_mid, 1.0), snappedf(centre, 1.0), snappedf(pull, 1.0), _bc_on, snappedf(lo, 1.0), snappedf(hi, 1.0)]
	if target_frame and not _bc_on:
		_tgf_vpull = absf((y_lo + y_hi) - (y_lo0 + y_hi0)) * 0.5
	var rel_f: float = SimWrap.sdx(one.x, fx)
	var half: float = maxf(absf(rel_f), absf(r1 - rel_f))
	for mw in members:
		half = maxf(half, float(mw[1]) * absf(SimWrap.sdx(one.x, _F[int(mw[0])].x) - rel_f))
	return {"mx": fx, "ahead": minf(SimConst.HALF, maxf(ahead, 2.0 * half)), "dy": maxf(dy, y_hi - y_lo), "y_mid": (y_lo + y_hi) * 0.5 if not _bc_on else y_mid}


## A pane's framing set in a match of more than two bodies (docs/camera/one-v-many.md sections 2 and 3): the pane's principal (slot i) and
## the bodies assigned to him: the one's partner and the guards nearer the one go with pane 0; the others with the second principal's pane.
## Each assigned body counts by a weight that moves at MANY_RATE a tick (a join or a leave steps nothing), 1 while the zoom that fits
## him with the others stays within MANY_KEEP of the pane's own size and above the principal's pixel floor. The pane's zoom takes the
## weighted fit (`_many_pzf`), and its focus is pulled toward the set's centre by at most MANY_PANE_PULL of the pane's width
## (`_many_pull`). Run once a tick per pane, only in a split view (a pane is half the width there).
func _many_pane_tick(S: SimState, i: int) -> void:
	_many_pzf[i] = 1.0
	_many_pull[i] = 0.0
	var n: int = mini(_F.size(), _many_w.size())
	if not (many_framing or _horde) or n <= 2:
		return
	var pw: Array = _many_pw[i]
	var one = _F[0]
	var f = _F[i]
	var half: float = lerpf(1.0, 0.5, smoothstep(0.0, 1.0, sep))
	var vw_pane: float = vw * half
	var z_base: float = CamParams.R_PANE * _m() * vh_s / CamParams.BODY_H
	var ps: int = clampi(_many_partner, 1, n - 1)
	var lo: float = 0.0
	var hi: float = 0.0
	var y_lo: float = float(f.y)
	var y_hi: float = float(f.y)
	var tier: float = 1.0
	for g in _F:
		tier = maxf(tier, float(g.tier))
	var z_floor_p: float = CamParams.MANY_PIX_PRINCIPAL / CamParams.BODY_H
	var z_lim: float = maxf(z_floor_p, z_base * CamParams.MANY_KEEP)
	var cands: Array = []
	var has_t: bool = false
	for k in range(2, n):
		var mine: bool = false
		if _horde and bool(_F_out[k]):
			pw[k] = 0.0   # away (a horde match): no weight
			continue
		if _horde:
			mine = (k < S.horde.mark.size() and int(S.horde.mark[k]) == i) or _tgf_has(S, i, k)   # a horde match: a place goes with the seat it is fighting (w11-target-frame: and a seat's target with that seat, whoever it fights)
		elif i == 0:
			mine = k == ps or absf(SimWrap.sdx(one.x, _F[k].x)) + CamParams.MANY_ASSIGN_BH * CamParams.BODY_H < absf(SimWrap.sdx(_F[1].x, _F[k].x))
		else:
			mine = k != ps and not (absf(SimWrap.sdx(one.x, _F[k].x)) + CamParams.MANY_ASSIGN_BH * CamParams.BODY_H < absf(SimWrap.sdx(_F[1].x, _F[k].x)))
		if mine:
			cands.append(k)
		else:
			pw[k] = move_toward(float(pw[k]), 0.0, CamParams.MANY_RATE)
	cands.sort_custom(func(a, b): return absf(SimWrap.sdx(f.x, _F[a].x)) < absf(SimWrap.sdx(f.x, _F[b].x)))
	for k in cands:
		var g = _F[k]
		var rk: float = SimWrap.sdx(f.x, g.x)
		var gy: float = float(g.y)
		var tgt: float = 0.0
		var tw: float = _target_w(S, i, k) if target_frame else 0.0   # w11-target-frame: this pane's seat's kept target, held by distance whatever the zoom (the zoom stops at the pixel floor and the pull leans)
		if tw > 0.0 and absf(float(g.z) - float(f.z)) <= CamParams.MANY_DEPTH:
			tgt = tw
			has_t = true
		elif gy - float(f.y) > CamParams.MANY_UP_BH * CamParams.BODY_H or absf(float(g.z) - float(f.z)) > CamParams.MANY_DEPTH:
			tgt = 0.0
		else:
			var span_c: float = maxf(hi, rk) - minf(lo, rk)
			var zc: float = zoom_u(vw_pane, vh, span_c, maxf(0.0, maxf(y_hi, gy) - minf(y_lo, gy)), tier, _m(), false)
			var lim_k: float = z_floor_p if ((k == ps and i == 0) or (_horde and _in_reach(S, k))) else z_lim   # the one's partner is held down to the principal's pixel floor, the others to three quarters of the pane's size
			tgt = smoothstep(CamParams.MANY_JOIN * lim_k, CamParams.MANY_LEAVE * lim_k, zc)
		var w: float = move_toward(float(pw[k]), tgt, CamParams.TARGET_RATE if (tw > 0.0 and tgt > float(pw[k]) and not (_horde and _in_reach(S, k))) else (CamParams.MANY_REACH_RATE if (_horde and _in_reach(S, k) and tgt > float(pw[k])) else CamParams.MANY_RATE))
		pw[k] = w
		if w > 0.0:
			lo = lerpf(lo, minf(lo, rk), w)
			hi = lerpf(hi, maxf(hi, rk), w)
			y_lo = lerpf(y_lo, minf(y_lo, gy), w)
			y_hi = lerpf(y_hi, maxf(y_hi, gy), w)
	if lo == 0.0 and hi == 0.0:
		return
	var span: float = hi - lo
	var zfit: float = zoom_u(vw_pane, vh, span, maxf(0.0, y_hi - y_lo), tier, _m(), false)
	_many_pzf[i] = clampf(zfit / maxf(z_base, 0.001), minf(CamParams.MANY_KEEP, z_floor_p / maxf(z_base, 0.001)), 1.0)
	var pull_max: float = (CamParams.TARGET_PANE_PULL if has_t else CamParams.MANY_PANE_PULL) * vw_pane / maxf(z_base * float(_many_pzf[i]), 0.1)   # (w11-target-frame: a pane holding its seat's target may lean further toward it)
	_many_pull[i] = clampf((lo + hi) * 0.5, -pull_max, pull_max)


func _snap_merged(S: SimState) -> void:
	var t: Vector3 = _merged_target(S)
	_mx = t.x
	_my = t.y
	_mz = t.z
	_pmx = t.x
	_pmy = t.y
	_pdy_m = 0.0
	_tgf_sh_p = _tgf_sh
	_tgf_dsh_p = 0.0


## How much shorter a pitch draws a standing fighter, as the picture's size makes up for it: its cosine. With more-horizon only a part of it past the cap (MH_NEAR).
func _pitch_short(deg: float) -> float:
	var c: float = cos(deg_to_rad(deg))
	if not more_horizon or deg <= ht_cap:
		return c
	var most: float = cos(deg_to_rad(ht_cap))
	return most * pow(c / most, mh_near)


func _own_zoom_target(S: SimState, i: int) -> float:
	var f = _F[i]
	var m: float = _m()
	var r: float = CamParams.R_PANE * m
	var pz: float = _ng_size[i] / _pitch_short(_pp(i))   # a pitched camera foreshortens a standing fighter by cos(pitch)
	if chase_slot == i:
		r = CamParams.R_LAUNCH * m
	var tier_f: float = 1.0 - CamParams.REF_TIER * (f.tier - 1.0)
	var alt_f: float = 1.0
	var h: float = (f.y - WorldTerrain.groundY(S, f.x)) / CamParams.BODY_H
	alt_f = maxf(CamParams.ALT_FLOOR, 1.0 / (1.0 + maxf(0.0, h - CamParams.ALT_START) / CamParams.ALT_SCALE))
	if chase_slot == i:
		alt_f = 1.0   # the altitude zoom-out is for a fighter in a fight; a chased launch stays one size so he stays readable
	if solo_kind != "" and solo_slot == i:
		match solo_kind:
			"launch":
				r = CamParams.R_LAUNCH * m
				alt_f = 1.0
				if _rally_on and i == _rally_body:
					r = _rally_r(S, i, r)
			"cut":
				r = CamParams.R_LAUNCH * m * (1.0 + CamParams.CUT_PUSH)
				alt_f = 1.0
			"transform":
				r = CamParams.R_CINE * m
				if _tf_phase != "":
					match _tf_phase:
						"gather":
							var pg: float = clampf(solo_t / (float(_tf_g) * DT), 0.0, 1.0)
							var close: float = CamParams.TRANSFORM_R0 if _tf_ver == "full" else CamParams.TRANSFORM_R0_SHORT
							r = lerpf(CamParams.R_FIGHT, close, smoothstep(0.0, 1.0, pg)) * m
						"break":
							r = CamParams.TRANSFORM_R2 * m
						_:
							r = CamParams.R_FIGHT * m
				elif _solo_dur > 0.0:
					var tp: float = clampf(solo_t / _solo_dur, 0.0, 1.0)
					r = lerpf(CamParams.TRANSFORM_R0, CamParams.TRANSFORM_R1, smoothstep(0.25, 0.45, tp))
					r = lerpf(r, CamParams.TRANSFORM_R2, smoothstep(0.7, 0.95, tp)) * m
				alt_f = 1.0
			"finisher":
				var fp: float = clampf(solo_t / maxf(_solo_dur, 0.1), 0.0, 1.0)
				r = lerpf(CamParams.R_FIGHT, CamParams.R_FINISH, smoothstep(0.0, 1.0, fp)) * m
				alt_f = 1.0
			"ko":
				r = CamParams.R_KO * m
				alt_f = 1.0
			"intro":
				alt_f = 1.0
				match _in_phase:
					"fall":
						r = CamParams.INTRO_R_FALL * m
					"face":
						r = CamParams.INTRO_FACE_R * m
					"arrive":
						r = lerpf(CamParams.INTRO_R_FALL, CamParams.INTRO_ARRIVE_R, _arrive_w()) * m
					_:
						var zf: float = CamParams.INTRO_LAND_FIT * vw / (2.0 * maxf(_in_crater_r, 60.0))
						r = clampf(zf * CamParams.BODY_H / vh_s, CamParams.INTRO_R_LAND_MIN, CamParams.INTRO_R_LAND_MAX) * m
			"wreck":
				var wp: float = 1.0 if reduced_motion else clampf(solo_t / CamParams.WRECK_T, 0.0, 1.0)
				r = lerpf(CamParams.R_WRECK_0, CamParams.R_WRECK, smoothstep(0.0, 1.0, wp)) * m
				alt_f = 1.0
	if _rd_on(i) and not (solo_kind != "" and solo_kind != "across" and solo_slot == i):
		r = maxf(r, CamParams.R_READ * m)
		alt_f = 1.0
	var z: float = r * vh_s / CamParams.BODY_H * tier_f * alt_f
	z *= _push_mult(i) * _hit_mult(i) * _arr_mult(i) * _turn_mult()
	if f.state != "launched" and chase_slot != i and not (solo_kind != "" and solo_kind != "across" and solo_slot == i):
		var zfl: float = (CamParams.READ_FAST if readable else CamParams.R_FLOOR) * vh_s / CamParams.BODY_H
		if i == _ac_won and float(_vsm[i]) > CamParams.ACROSS_WIDE_SPEED:
			zfl = CamParams.ACROSS_WIDE_R * vh_s / CamParams.BODY_H   # a finished fight's winner flying across the world: wide while he's really flying, as a flat send's
		if (many_framing or _horde) and _F.size() > 2:
			zfl = maxf(zfl, CamParams.MANY_PIX_FLOOR / CamParams.BODY_H)   # a pane's pixel floor in a many-body match (a share of a phone's height is 12 px)
		var gv: float = _scroll_gov(maxf(maxf(float(_vsm[i]), _gov_armed()), _body_speed(f)), z * pz)
		_gov_bind[i] = gv < 0.999
		z = maxf(z * gv, minf(z, zfl))
	elif f.state == "launched" and not reduced_motion and launch_governor:
		# A launched body is followed at his size, but the scenery behind a launch at 6,000 units a second crosses a pane at
		# 0.06 of the width a tick, and a cliff face against sunlit sand swept 23,000 pixels twice in 14 ticks at ai seed
		# 4 (Tools: 3 flashes, the pair 6 and 5% over the area threshold). The same governor as any pursuit (the scenery no
		# faster than SCROLL_MAX of the width a tick), with a floor of his size: LAUNCH_FLOOR of the height.
		var zl: float = (CamParams.READ_FAST if readable else CamParams.LAUNCH_FLOOR) * vh_s / CamParams.BODY_H
		var gvl: float = _scroll_gov(maxf(float(_vsm[i]), _body_speed(f)), z * pz)
		_gov_bind[i] = gvl < 0.999
		z = maxf(z * gvl, minf(z, zl))
	if _tw_slot >= 0:
		z = maxf(z, minf(CamParams.TW_SMALL * vh_s / CamParams.BODY_H, _tw_from.z))   # (throw-wide: high up or fast, his half drew him smaller than the one view may)
	if bool(_stg_on[i]) and depth_dolly and not reduced_motion:
		# a stage frames both links: no larger than the zoom that puts them in (never under STAGE_ZOOM_MIN), nor than the shot's own
		z = minf(z, maxf(float(_stg_z[i]), CamParams.STAGE_ZOOM_MIN * vh / 720.0))
	if solo_kind == "launch" and solo_slot == i and solo_phase == "land":
		z *= 1.0 + CamParams.LAND_PUSH * sin(PI * clampf(_land_t / 0.3, 0.0, 1.0))
	var zmax: float = _zcap() * (1.0 + CamParams.TIER_PUSH)
	if solo_kind == "transform" or solo_kind == "ko" or solo_kind == "finisher" or solo_kind == "wreck" or solo_kind == "intro":
		zmax = maxf(zmax, CamParams.R_CLOSE * m * vh_s / CamParams.BODY_H)   # a close-up may go past the cap
	# A fighter in depth (Fighter.z, positive toward the camera) draws at s = d / (d + w) of his plane size, d = K / zoom.
	# The zoom that gives the apparent height the plane zoom z would have is 1 / (1/z - w / K); where that cannot be
	# reached (the back row) the cap is used, the biggest he can be.
	var w: float = -(float(f.z) - float(_fz[i]))
	if absf(w) > 1.0:
		var k: float = CamParams.K_FACTOR * vh
		var den: float = 1.0 / z - w / k
		z = zmax if den <= 1.0 / zmax else 1.0 / den
	if many_framing or _horde:
		z = maxf(z * float(_many_pzf[i]), minf(z, CamParams.MANY_PIX_PRINCIPAL / CamParams.BODY_H))   # the bodies assigned to this pane, down to the principal's pixel floor
	return clampf(z * pz, z_min(vw), zmax * pz)


func _anchor_rest(i: int) -> Vector2:
	var n: Vector2 = Vector2(cos(theta), sin(theta))
	var s: float = -1.0 if i == 0 else 1.0
	return Vector2(vw * 0.5, vh * 0.5 + CamParams.ANCHOR_DROP * vh) + s * Vector2(n.x * CamParams.ANCHOR_LX * vw, n.y * CamParams.ANCHOR_LY * vh) + n * _share_delta(n) * 0.5


## Whose side has the large share: 1 the player's, -1 the thrown computer's (throw-open), eased between.
func _side_now() -> float:
	return 2.0 * smoothstep(-1.0, 1.0, _sh_side) - 1.0


## This pane's width against an even split's: more than 1 for the large pane, less for the small one, 1 with no share.
func _pane_k(i: int) -> float:
	if split_share <= 0.0 or _sh_slot < 0:
		return 1.0
	var mine: float = 0.5 + (split_share - 0.5) * _side_now() * (1.0 if i == _sh_slot else -1.0)
	return lerpf(1.0, mine / 0.5, _smootherstep(sep) * smoothstep(0.0, 1.0, _sh_w))


## How far the share moves the divider from the middle along n: it comes in as the panes open and goes as they close, so it has no clock of its own.
func _share_delta(n: Vector2) -> float:
	if split_share <= 0.0 or _sh_slot < 0:
		return 0.0
	return _half_extent_along_n(n) * (2.0 * split_share - 1.0) * _side_now() * (1.0 if _sh_slot == 0 else -1.0) * _smootherstep(sep) * smoothstep(0.0, 1.0, _sh_w)


func _half_extent_along_n(n: Vector2) -> float:
	return 0.5 * (absf(n.x) * vw + absf(n.y) * vh)


## throw-open, the slide: how far from the line he should be drawn, px, at this zoom.
func _slide_want(i: int, z: float) -> float:
	var bh: float = CamParams.BODY_H * z
	return minf(CamParams.THROW_FRAME_BACK * bh, _half_extent_along_n(Vector2(cos(theta), sin(theta))) * _pane_k(i) - CamParams.THROW_FRAME_AHEAD * bh)


## throw-open, the slide: steered by where he was drawn in the last frame, a little each tick, until his trench is in his pane (his place in the camera's
## aim won't do: the leads, the filters and Reduce flashing's cap all come between it and the picture).
func _slide_steer() -> void:
	var i: int = _ts_slot
	if _cur == null or sep < 0.5 or not _cur.shows(i) or _ts_n < CamParams.THROW_FRAME_AT:
		return
	var n := Vector2(cos(theta), sin(theta))
	var s: float = -1.0 if i == 0 else 1.0
	var at: float = SimWrap.sdx(float(_cur.cam_x[i]), float(_ppx[i])) * float(_cur.cam_z[i])
	var far: float = at * n.x * s - _share_delta(n) * s + _ts_lean   # from the line to him, the lean apart (it lets go by itself)
	_ts_x = clampf(_ts_x + clampf((_slide_want(i, float(_cur.cam_z[i])) - far) * CamParams.THROW_FRAME_GAIN, -CamParams.THROW_FRAME_RATE * vw, CamParams.THROW_FRAME_RATE * vw) * _smootherstep(_ts_w), 0.0, CamParams.THROW_FRAME_MOST * vw)


## ... and what it moves him by: away from the line, and up for the ground under him.
func _slide_shift(i: int, rest: Vector2) -> Vector2:
	if i != _ts_slot:
		return Vector2.ZERO
	var w: float = _smootherstep(_ts_w) * _smootherstep(sep)
	var n := Vector2(cos(theta), sin(theta))
	var s: float = -1.0 if i == 0 else 1.0
	# what his place and the two leads (which hold him back toward the line) leave short, and the steering's correction on top
	var led := Vector2(float(_plead[i]) - float(_lead[i]) * float(_zo[i]), 0.0)
	var far: float = (rest + led - Vector2(vw * 0.5, vh * 0.5)).dot(n) * s - _share_delta(n) * s
	return n * s * (-_ts_lean + maxf(0.0, _slide_want(i, float(_zo[i])) - far) * w + _ts_x * (w if _ts_n < 0 else 1.0)) - Vector2(0.0, CamParams.THROW_FRAME_UP * vh * _smootherstep(_ts_u) * _smootherstep(sep))


func _anchor(S: SimState, i: int) -> Vector2:
	var rest: Vector2 = _anchor_rest(i)
	rest += _slide_shift(i, rest)
	var n: Vector2 = Vector2(cos(theta), sin(theta))
	var q: float = 0.0
	var target: Vector2 = rest
	var solo_pt: Vector2 = Vector2(vw * 0.5, vh * 0.62)
	if (solo_kind == "launch" or solo_kind == "hold") and solo_slot == i:
		var f = _F[i]
		var want: float = CamParams.LAUNCH_TRAIL if f.vx >= 0.0 else 1.0 - CamParams.LAUNCH_TRAIL
		if solo_kind == "hold" and _launch_victim >= 0:
			# The attacker stands on the side away from where the opponent was thrown, so the throw has room.
			var to_v: float = SimWrap.sdx(f.x, _F[_launch_victim].x)
			want = 0.4 if to_v >= 0.0 else 0.6
		if _rally_on and solo_kind == "launch" and i == _rally_body:
			# A rally's anchor moves on a critically damped spring: an overtake's reversal and a spike's drop start and land eased.
			var want_y: float = CamParams.RALLY_SPIKE_Y if float(f.vy) < -CamParams.RALLY_SPIKE_VY else 0.62
			var wk: float = CamParams.RALLY_W
			_la_v += (wk * wk * (Vector2(want, want_y) - Vector2(_launch_anchor_x, _launch_anchor_y)) - 2.0 * wk * _la_v) * DT
			_launch_anchor_x += _la_v.x * DT
			_launch_anchor_y += _la_v.y * DT
		else:
			_la_v = Vector2.ZERO
			_launch_anchor_x += (want - _launch_anchor_x) * (1.0 - exp(-DT / 0.25))
			_launch_anchor_y += (0.62 - _launch_anchor_y) * (1.0 - exp(-DT / 0.25))
		solo_pt.x = vw * _launch_anchor_x
		solo_pt.y = vh * _launch_anchor_y
	if solo_kind == "across" and solo_slot == i:
		_launch_anchor_x += (0.5 - _launch_anchor_x) * (1.0 - exp(-DT / 0.25))
		_launch_anchor_y += (0.62 - _launch_anchor_y) * (1.0 - exp(-DT / 0.25))
		solo_pt = Vector2(vw * _launch_anchor_x, vh * _launch_anchor_y)
	if solo_kind == "intro" and solo_slot == i:
		match _in_phase:
			"fall":
				solo_pt = Vector2(vw * 0.5, vh * CamParams.INTRO_FALL_ANCHOR_Y)
			"face":
				solo_pt = Vector2(vw * (0.42 if _F[i].face >= 0.0 else 0.58), vh * 0.66)
			"arrive":
				solo_pt = Vector2(vw * 0.5, vh * lerpf(CamParams.INTRO_FALL_ANCHOR_Y, CamParams.INTRO_ARRIVE_ANCHOR_Y, _arrive_w()))
			_:
				solo_pt = Vector2(vw * 0.5, vh * (CamParams.INTRO_LAND_ANCHOR_Y if not reduced_motion else 0.62))
	if solo_kind == "wreck" and solo_slot == i:
		var ap: float = 1.0 if reduced_motion else smoothstep(0.0, 1.0, clampf(solo_t / CamParams.WRECK_T, 0.0, 1.0))
		solo_pt = Vector2(vw * (0.5 - CamParams.WRECK_ANCHOR_X * float(wreck_dir) * ap), vh * 0.70)
	if solo_kind == "transform" and solo_slot == i and _tf_phase != "":
		solo_pt.y = vh * lerpf(0.62, 0.74, _tf_w)   # low in the frame, the sky above him, as the hero angle sinks; back as it cranes up
	# A shot's anchor is held while the shot fades out (solo_w easing to 0 after it ended): the fallback was the default one,
	# and the picture jumped by the difference (0.13 of the width at the end of a launch's hold, tick 2167 of ai seed 1).
	if solo_kind != "" and solo_slot == i:
		_anchor_hold[i] = solo_pt
	elif solo_kind == "" and solo_slot == i and solo_w > 0.0 and Vector2(_anchor_hold[i]) != Vector2.ZERO:
		solo_pt = _anchor_hold[i]
		if net_launch_ease and net_seat >= 0 and split_wanted:
			solo_pt = Vector2(vw * 0.5, vh * 0.62).lerp(solo_pt, smoothstep(0.0, 1.0, solo_w))   # (a network match: the pane keeps the screen after the shot, so nothing faded the held anchor out, and it let go in one tick: 0.15 of the width)
	if e_slot >= 0:
		if i == e_slot:
			q = maxf(e, solo_w if solo_slot == i else 0.0)
			target = solo_pt
		elif sliver > 0.0:
			q = e
			var s: float = -1.0 if i == 0 else 1.0
			var hn: float = _half_extent_along_n(n)
			var delta: float = hn * (1.0 - 2.0 * sliver) * (1.0 if e_slot == 0 else -1.0)
			var mid: Vector2 = Vector2(vw * 0.5, vh * 0.5) + n * (delta + s * hn) * 0.5
			target = Vector2(mid.x, vh * 0.62)
	elif solo_slot == i and solo_w > 0.0:
		q = solo_w
		target = solo_pt
	return rest.lerp(target, smoothstep(0.0, 1.0, q))


## join-own: where half i's own picture has its fighter now, which is where its blend with the one view begins (and ends, as a split opens). Its anchor is where they'd be if the picture
## followed them; it may not: it still catches up with them, or holds still. From the anchor, the first tick of the door moved the whole half by the difference. Somebody outside
## the half's own picture counts from its edge, whole.
func _join_rest(i: int, f, z: float) -> Vector2:
	var at: Vector2 = _proj(_owns[i].x, _owns[i].y, _owns[i].z, _pp(i), vw, vh, f.x, f.y + CamParams.CHEST, float(f.z) - float(_fz[i]))
	var m: float = minf(0.6 * CamParams.BODY_H * z, 0.25 * vh)
	return Vector2(clampf(at.x, m, vw - m), clampf(at.y, m, vh - m))


func _cam_from_focus(i: int, z: float, p: Vector2, fz: float = 0.0) -> Vector3:
	return _cam_at(_fx[i], _fy[i], fz, z, p, _ng_tip[i])


## The planet's radius the rig places bodies on now (docs/camera/curve.md): the true globe Rendering draws, in a Pile-On with two players in it, and with one
## (curve-one, 2026-12-14); 0, the flat sum, everywhere else, as before (a duel's picture is its own step), and on the old strip ground, where main.gd turns `curve` off.
func _globe_of(S: SimState) -> float:
	if not curve or not (_poc_two() or (curve_one and _poc_on())) or not (S.planetRing is Dictionary) or S.planetRing.is_empty():
		return 0.0
	if _poc_two():
		return float(SimField.R)
	# curve-one-fade: one player's sum comes in with his height, from POC_CURVE_ONE_FROM to POC_CURVE_ONE_FULL body heights over the ground (the lowest seat in)
	var lo: float = 1.0e18
	for s in range(mini(SimHorde.seats, _F.size())):
		var f = _F[s]
		if f != null and not f.out:
			lo = minf(lo, (float(f.y) - WorldTerrain.groundY(S, f.x)) / CamParams.BODY_H)
	var k: float = smoothstep(CamParams.POC_CURVE_ONE_FROM, CamParams.POC_CURVE_ONE_FULL, lo) if lo < 1.0e17 else 0.0
	return float(SimField.R) / k if k > 0.0 else 0.0


## How far half i's camera is tipped, as drawn: the shared tilt, and its own for the near land in front of it.
func _pp(i: int) -> float:
	return _pitch_now + _ng_tip[i]


func _proj(cx: float, cy: float, zoom: float, pitch_now: float, w: float, h: float, wx: float, wy: float, wz: float) -> Vector2:
	return SplitFrame.project(cx, cy, zoom, pitch_now, w, h, wx, wy, wz, _globe)


## How many times further from the middle of the screen body b is drawn than its place along the line says (1 on the flat sum).
func _gk(b) -> float:
	return 1.0 if _globe <= 0.0 else 1.0 + (float(b.y) + CamParams.CHEST) / _globe


## The height body b's chest is drawn at, dx along from the camera.
func _gy(b, dx: float) -> float:
	var h: float = float(b.y) + CamParams.CHEST
	return h if _globe <= 0.0 else (_globe + h) * cos(dx / _globe) - _globe


## The camera (x, y, zoom) that puts the world point (fx, fy) at depth fz on the screen point p.
func _cam_at(fx: float, fy: float, fz: float, z: float, p: Vector2, tip: float = 0.0) -> Vector3:   # tip: what this half tips beyond _pitch_now
	# A deep fighter lands at C + (plane point - C) * s, so aim the plane mapping at C + (p - C) / s.
	var target: Vector2 = p
	if fz != 0.0:
		var d: float = CamParams.K_FACTOR * vh / z
		var s: float = maxf(d / maxf(d - fz, 1.0), CamParams.DEPTH_S_MIN)
		var c0 := Vector2(vw * 0.5, vh * 0.5)
		p = c0 + (p - c0) / s
	var x: float = SimWrap.wrap(fx - (p.x - vw * 0.5) / z)
	var y: float = clampf(fy - (vh * CamParams.PLANE_Y - p.y) / z, CamParams.CAM_Y_MIN, SimConst.CEILING - CamParams.CAM_Y_TOP)
	if _pitch_now + tip == 0.0 and _globe == 0.0:
		return Vector3(x, y, z)
	return _refine_cam(Vector3(x, y, z), fx, fy, fz, target, _pitch_now + tip)


## With a pitch the plane mapping is a projection: refine the straight-on guess with Newton steps (a numerical Jacobian)
## until the fighter's chest lands on `target`.
func _refine_cam(cam: Vector3, fx: float, fy: float, fz: float, target: Vector2, pitch: float) -> Vector3:
	var cx: float = cam.x
	var cy: float = cam.y
	for it in range(3):
		var s0: Vector2 = _proj(cx, cy, cam.z, pitch, vw, vh, fx, fy, fz)
		var er: Vector2 = target - s0
		if er.length() < 0.2:
			break
		var sx: Vector2 = (_proj(cx + 25.0, cy, cam.z, pitch, vw, vh, fx, fy, fz) - s0) / 25.0
		var sy: Vector2 = (_proj(cx, cy + 25.0, cam.z, pitch, vw, vh, fx, fy, fz) - s0) / 25.0
		var det: float = sx.x * sy.y - sy.x * sx.y
		if absf(det) < 1e-12:
			break
		cx = SimWrap.wrap(cx + (sy.y * er.x - sy.x * er.y) / det)
		cy += (-sx.y * er.x + sx.x * er.y) / det
	return Vector3(cx, clampf(cy, CamParams.CAM_Y_MIN, SimConst.CEILING - CamParams.CAM_Y_TOP), cam.z)


## The perspective scale of a fighter at his depth against the focus depth fz0, at zoom z (a screen offset over z times this is world units).
func _depth_s_at(f, fz0: float, z: float) -> float:
	var zz: float = float(f.z) - fz0
	if zz == 0.0:
		return _gk(f)
	var d: float = CamParams.K_FACTOR * vh / z
	return maxf(d / maxf(d - zz, 1.0), CamParams.DEPTH_S_MIN) * _gk(f)


## The perspective scale of fighter i at the depth he has now, for the pane's current zoom.
func _depth_s(S: SimState, i: int, z: float) -> float:
	var zz: float = float(_F[i].z) - float(_fz[i])
	if zz == 0.0:
		return 1.0
	var d: float = CamParams.K_FACTOR * vh / z
	return maxf(d / maxf(d - zz, 1.0), CamParams.DEPTH_S_MIN)


static func _blend_cam(a: Vector3, b: Vector3, w: float) -> Vector3:
	if w <= 0.0:
		return a
	if w >= 1.0:
		return b
	return Vector3(SimWrap.wrap(a.x + SimWrap.sdx(a.x, b.x) * w), lerpf(a.y, b.y, w), exp(lerpf(log(a.z), log(b.z), w)))


var _oz: PackedFloat64Array = PackedFloat64Array([0.5, 0.5])
var _oz_valid: bool = false
var _outs: Array = [Vector3.ZERO, Vector3.ZERO]
var _cl_rect: Array = [Rect2(), Rect2()]   # what each pane's foreground is told to open, held and rate-limited
var _cl_have: Array = [false, false]
var _cl_hold: Array = [0.0, 0.0]           # seconds with nothing asking for more room
var _cl_sigma: Array = [0.0, 0.0]
var _cl_shown_prev: Array = [false, false]
var _cl_reg: Array = [Rect2(), Rect2()]   # the pane's room last tick, for how far its edges moved
var _cl_pc: Array = [Vector2.ZERO, Vector2.ZERO]   # the chest each pane's rectangle last saw, for the step it leads by
var _cl_pc_slot: Array = [-1, -1]
var _cl_pc_ok: Array = [false, false]
# The dolly (docs/camera/city-in-depth.md section 6): the depth the frame's scale is defined at follows the pair's depth, so a
# fight in any street is drawn at the plane's size. A switch until Rendering applies SplitFrame.focus_z (and the proof).
var depth_dolly: bool = false
var dolly_near_cap: bool = true                        # the approach cap (part of the dolly; a test can switch it off to compare)
var _lens_d: Array = [0.0, 0.0]                      # the displayed lens's depth last tick (for the approach cap)
var _lens_ok: Array = [false, false]
var dolly_near_caps: int = 0                           # ticks the approach cap held the focus back (counted for the tests)
# The building stage (docs/camera/buildings-in-frame.md section 3), behind the dolly's switch: a launch through buildings is a
# relay of held frames (the building he is in and the next), not a chase. Per launched fighter: the frame's centre, the zoom that
# fits both links, its age.
var _stg_on: Array = [false, false]
var _stg_x: Array = [0.0, 0.0]
var _stg_y: Array = [0.0, 0.0]
var _stg_z: Array = [0.0, 0.0]
var _stg_age: Array = [0, 0]
var _stg_post: Array = [0, 0]
var _bld_evt_t: Array = [-1.0e9, -1.0e9]               # when this fighter's last launch_depth, chain_link or building_hit arrived
var _stg_rel: Array = [0, 0]                           # ticks left of the hand-over from a stage to the ordinary follow
var stage_moves: int = 0                               # stages set or moved (counted for the tests)
# A launch too fast to follow (section 7), its own switch: the pane holds its frame, the body leaves it (a subject off the screen
# costs no flash), and after LH_WAIT of his being gone, or his landing, the pane pans to him at LH_STEP a tick (a cut only
# when he is farther than LH_CUT_UNITS).
var launch_hold: bool = false
var _lh: Array = [0, 0]                                # 0 none, 1 holding the frame, 2 panning to him
var _lh_gone: Array = [0, 0]
var slam_off: bool = false                             # no divider slam UNDER REDUCED FLASHING (or reduced motion): a rush's contact merges the panes the ordinary way (docs/camera/buildings-in-frame.md sections 14 and 15); off by default
var slam_door_holds: bool = true                       # the slam's door never opens again once it has begun: a rush whose end moves later (a lock re-times it) holds the door
                                                       # where it is until the contact (docs/camera/pending/gw1c-door-holds). Off: the door's place is the rush's time left, every tick
var _slam_p: float = 0.0                               # how far the door has shut, 0..1 (it only grows while slam_door_holds)
var _handed: int = -1                                  # this tick's handover (the pane whose picture the one view took), for the frame below
var cut_aim: bool = CamPlaces.piece("cutAim")           # cut-aim (data/camera/swing.json pieces, off on main; docs/camera/pending/jolt-mend): _mass_stage
var door_whole: bool = CamPlaces.piece("doorWhole")     # door-whole (the same): _slam_step, _slam_run
var _slam_heir: int = -1                               # the pane that had the screen as the door shut: the one view (pane 0) goes on from its drawn camera
var slam_door_held: int = 0                            # ticks a door was held against a re-timed rush (for the tests)
var merge_zoom_limit: bool = false                      # the zoom comes in slowly while the panes merge (docs/camera/buildings-in-frame.md section 13); off by default
var _pair_near: bool = false                           # the pair is within MZ_NEAR of each other (for the merge zoom limit)
var _lh_dist: Array = [0.0, 0.0]                       # the width a fast body has covered since he became fast (the rule engages at LH_ENGAGE_W)
var _lh_rel_t: Array = [-1.0e9, -1.0e9]               # when the rule last ended for this pane (it engages at once again within a second)
var _lh_sky: Array = [false, false]                   # this flight began above LH_SKY_ALT: the rule leaves it
var _lh_slow: Array = [0, 0]                           # ticks he has been under LH_SLOW of the threshold
var flash_bundle: bool = false                          # OFF since 2026-10-19 (Orb: play first; the reduced mode plays as d3f1ca0e did, the launched body chased, not held then cut): the launch hold, its eager engage, the merge zoom limit and the reduced slam off, as one switch (docs/camera/buildings-in-frame.md sections 15 and 16) ...
var flash_bundle_reduced_only: bool = true              # ... on only while the reduced-flashing setting is on (the default of the game: EP's decision of 2026-10-16); the ordinary mode is what it was
var _fb_prev: int = -1                                  # the bundle's last state (-1 not yet seen)
var many_framing: bool = false                         # one versus many (docs/camera/one-v-many.md): the shared view frames the principals and the bodies that fit; off by default
var _F: Array = []                                      # the bodies the rig frames, by slot (_roster): S.fighters, or a horde match's camera roster
var _F_out: Array = [false, false, false, false, false] # a horde match: the slots whose body is away, stood in for by the home seat, with no weight in any framing set
var _horde: bool = false                                # a horde match (S.hordeOn): many-body framing on, away bodies stood in for
var _F_pair: Array = []                                 # a horde match: the two bodies the rig's pair was last tick (a join or a leave changes them: a relocation's cut)
var _many_w: Array = [1.0, 1.0, 0.0, 0.0, 0.0]          # each body's weight in the framing set, moved toward its target by MANY_RATE a tick (no step when one joins or leaves)
var _many_dbg: Array = []
var _many_pw: Array = [[0.0, 0.0, 0.0, 0.0, 0.0], [0.0, 0.0, 0.0, 0.0, 0.0]]   # pane i's weight for body k in his framing set (moves at MANY_RATE a tick)
var _many_pzf: Array = [1.0, 1.0]                       # pane i's zoom factor for the bodies assigned to him (1 none)
var _many_pull: Array = [0.0, 0.0]                      # pane i's focus pull toward them, world units
var _many_partner: int = 1                              # the one's partner for framing: the nearest of the others, with a hold
var _many_marks: Array = []                             # the bodies outside the one view this tick, [slot, side]
var split_lookahead: bool = true                        # a pair flying apart fast splits on the size it will have (CamParams.SPLIT_LOOKAHEAD), after the ordinary dwell: the shared view no longer zooms out two or three times just before it splits (the pump, Orb's "zoom jumps"; docs/camera/pending/a2-pump). Off: as before
var lag_in_pane: bool = true    # lag-in-pane: in a full split each pane's fighter stays on his own side of the divider, lead room and trails included (false: as before)
var lag_pane_holds: int = 0     # ... ticks it held a pane (counted for the tests)
var _lpk_off: Array = [Vector2.ZERO, Vector2.ZERO]   # ... each pane's eased offset (world x, y)
var _lpk_v: Array = [Vector2.ZERO, Vector2.ZERO]     # ... and its velocity a tick
var skip_cut: bool = true       # a skipped entrance is one cut to the fight's own framing (_intro_skip; false: as before, an eased hand-over when the register refuses the cut)
var opening_keep: bool = true   # opening-keep: in the opening's seconds (no split lookahead) the one view keeps both fighters inside CamParams.OPEN_KEEP of its width (false: as before)
var opening_keeps: int = 0      # ... ticks it moved the view (counted for the tests)
var merged_out_ordinary: bool = true                    # the shared view zooms out at the ordinary comfort rate outside a transition (it had the transition's, 4% a tick); the scroll governor's zoom-out for speed keeps the faster one. Off: as before
var split_look_ticks: int = 0                           # (ticks the coming separation counted for the split, for the tests)
var merge_lookahead: bool = true                        # a pair moving apart fast is not merged on its present separation (docs/camera/rushcity.md); on since 2026-10-16 (rushcity: 2.5 / 3.5 / 1 -> 2 / 2 / 1)
var vkeep: bool = true   # the one view keeps both chests inside VKEEP_TOP..VKEEP_BOT of the height (straight on)
var struggle_brink: bool = true          # within the struggle framing: at the brink, frame the meeting point and the losing fighter (docs/camera/feel.md step 5)
var brink_ticks: int = 0
var _brink_w: float = 0.0
var _brink_win: int = -1
var _brink_until: float = -1.0
var struggle_framing: bool = true                      # the beam struggle: the shared view centred toward the meeting point, tightening as it nears a fighter, a punch at each surge (docs/camera/beam-struggle.md); off by default
var _st_mid: float = 0.5                                # the meeting point, eased (0 at the attacker's hands to 1 at the defender's)
var _st_on: bool = false
var _st_w: float = 0.0                                  # the framing's weight: 0 to 1 over STRUGGLE_FADE seconds in, and back out when the struggle ends (no step)
var _st_a: int = 0
var _st_d: int = 1
var _st_t0: float = 0.0
var _st_t1: float = 0.0                                 # the latest time the struggle ends by
var launch_hold_eager: bool = false                     # under reduced flashing the rule engages sooner (section 15); off by default
var launch_holds: int = 0                              # (counted for the tests)
var launch_pans: int = 0
var launch_hold_cuts: int = 0
var _fz: Array = [0.0, 0.0]            # each pane's own camera's focus depth (units, positive toward the camera)
var _fzm: float = 0.0                  # the merged camera's
var _fzt: Array = [0.0, 0.0]           # where each target was last tick (for its step)
var _fzmt: float = 0.0
var _fzo: Array = [0.0, 0.0]           # what each pane displays (the blend of the two, and a cut-in's own)
var _ov_focus_z: float = 0.0
# The travel budget (docs/camera/split-screen.md section 24h): the displayed camera of a pane moves, zooms and re-frames by at
# most TRAVEL_MAX of the screen's width a tick; where it cannot keep him in frame inside that, it cuts once.
var travel_budget: bool = false                        # the rule is a switch until the flash set has measured it (SplitView.set_travel_budget); its constants and the governor's headroom stay
var _od: Array = [Vector3.ZERO, Vector3.ZERO]          # the camera each pane displayed last tick
var _od_valid: bool = false
var _od_before: Array = [Vector3.ZERO, Vector3.ZERO]
var _scr: Array = [0.0, 0.0]                           # the picture's scroll each pane displayed this tick, px a tick at 1024 wide (0 on a cut)
var _gov_bind: Array = [false, false]                  # the scroll governor is holding pane i's zoom target back this tick
var _zr_pane: Array = [1.2, 1.2]
var _gov_bind_m: bool = false                          # ... and the merged camera's
var _zr_now: float = 1.2                               # this tick's comfort rate for the drawn zoom (e-folds a second)
var _od_shown: Array = [false, false]
var _tgt_prev: Array = [Vector3.ZERO, Vector3.ZERO]    # the unlimited target of last tick
var _tb_lost: Array = [0.0, 0.0]                       # seconds the pane has had a subject outside its picture, held back by the budget
var whole_body: bool = CamPlaces.piece("wholeBody")   # whole-body (CamParams.WB_*; data/camera/swing.json pieces, off on main; docs/camera/pending/whole-body)
var many_above: bool = CamPlaces.piece("manyAbove")   # many-above (data/camera/swing.json pieces, off on main; docs/camera/pending/many-above): _above_marks
var finish_room: bool = CamPlaces.piece("finishRoom")   # finish-room (CamParams.FR_*; data/camera/swing.json pieces, off on main; docs/camera/pending/finish-room): _fr_tick
var join_own: bool = CamPlaces.piece("joinOwn")   # join-own (swing.json pieces, off; docs/camera/pending/join-own): _join_rest
var throw_whole: float = CamParams.TW_KEEP_OPEN if CamPlaces.piece("throwWhole") else 0.0   # throw-whole (swing.json pieces, off; docs/camera/pending/throw-whole): as the split opens on a long throw, the thrown one's half keeps up with them and the other half doesn't brake hard; 0: off
var throw_soon: float = CamParams.TW_SOON if CamPlaces.piece("throwWhole") else 0.0   # throw-soon, on with throw-whole (docs/camera/pending/throw-soon): _tw_sooner
var _tw_last: Array = [null, null]             # ... where each half's camera was last tick, and how it was going, widths a tick
var _tw_v: Array = [Vector2.ZERO, Vector2.ZERO]
var throw_wide: bool = CamPlaces.piece("throwWide")   # throw-wide (CamParams.TW_*; data/camera/swing.json pieces, off on main; docs/camera/pending/throw-wide): _tw_tick
var _tw_t: float = -1.0         # ... when it began (-1: not on), and from where
var _tw_from := Vector3.ZERO
var _tw_d: float = 0.0          # ... how far apart it reckons with
var _tw_part: float = 0.0       # ... how fast they part, units a second
var _tw_up: float = 0.0         # ... how long nobody has been flying or down
var _tw_far: bool = false       # ... they part too far for one view: the split is to open
var _tw_slot: int = -1          # ... whose throw it is, until it is over (-1: none)
var _tw_quick: float = 1.0      # ... its pace: quicker the closer up the struggle was
var _tw_own_t: float = 0.0      # ... since when
var _tw_calm_t: float = 0.0     # ... how long the one view has had them both again
var _tw_dy: float = -1.0        # ... how far apart they are up and down, and how fast that grows
var _tw_rise: float = 0.0
var _tw_h: float = 0.0          # ... and how far the throw will have them
var _tw_by: Array = [0.0, 0.0]   # ... and how far the keep moved each picture last tick, widths
var _tw_open := Vector3.ZERO    # ... and from the second half's own aim to the one view as drawn: across, up and ln of the size
var _tw_was: Array = [Vector2.ZERO, Vector2.ZERO]   # ... which way, units
var _tw_sep: float = 0.0        # ... and how open the split was
var _tw_one := Vector2.ZERO     # ... and the one view's own, for the split that opens from it
var tw_keeps: int = 0           # (ticks a half's camera was moved to keep its fighter whole: the check reads it)
var _tw_gap: float = 0.0        # ... and how far apart they were a tick ago
var _tw_down: float = -100.0    # ... when there was last a reason to hold
var fr_out: float = CamParams.FR_OUT   # ... the seconds it takes to shut
var calm_brawl: bool = CamPlaces.piece("calmBrawl")   # calm-brawl (CamParams.CB_*; data/camera/swing.json pieces, off on main; docs/camera/pending/calm-brawl): _cb_on
var _cb_go: float = 0.0         # ... how far the box gives way for a player who goes one way, signed
var _cb_side: float = 0.0       # ... and for a body they have just sent up, the way it goes, signed; the last such blow
var _cb_way: float = 0.0
var _cb_way_t: float = -100.0
var _cb_s: float = 0.0          # ... seconds they have gone that way, signed
var slide_hold: bool = CamPlaces.piece("slideHold")   # slide-hold (CamParams.SH_*; data/camera/swing.json pieces, off): the picture goes over to where somebody a player sent along the ground stops: _sld_tick
var _sld: Array = []                      # ... the slides it knows, one a finished body, from the leaving until the picture is back
var slide_stays: bool = CamPlaces.piece("slideStays")   # slide-stays (docs/camera/pending/slide-stays; off), with slide_hold: it lets go for the player's next fight only once they, that enemy or one winding up at them isn't whole in the picture
var sld_two: bool = false                 # ... with two players in the Pile-On as well (checks only: the EP, 2 January 2027, one player until two are counted)
var sld_lets: bool = true                 # ... and lets go when the player goes for somebody else (a check turns it off)
var sld_foes: bool = true                 # ... and leaves the enemies about to hit a player in the picture (a check turns it off)
var sld_near: Array = [0, 0, 0]           # ... whom it saw this tick: winding up at a player, about to, only near them (these get no room; for the checks)
# room-back and foe-first (slide-hold 29 and 32): not shown to be needed. The leaps they were built on (2.08 and 2.59 bh in a tick) came from a check that moved bodies about; 58 and 66 moments in real
# fights held no leap of 1 bh with the picture over (29 December). Left in: they do nothing below SLD_GIVES a tick.
var sld_back: bool = true                 # ... and gives the room back over more ticks when a player leaps (off: all of it at once: slide_hold_check --no-back)
var _sld_at := Vector2.ZERO               # ... where the picture was drawn on the last tick of the move, and that tick
var _sld_at_t: int = -9
var _sld_foe := Vector4.ZERO              # ... the room it leaves them, of the players' (right, left, up, down), and its pace
var _sld_foe_v := Vector4.ZERO
var sld_open: float = CamParams.SLD_OPEN  # ... and how far the picture may open for a stop only that holds (0: not at all, as until the seventeenth cut; the check's control asks for 0.12)
var sld_open_all: bool = false            # ... all of that, whatever the stop needs (tests only: the row for the width must fail)
var _sld_w: float = 0.0                   # ... how far it is open now (log)
var sld_low: bool = true                  # ... and holds the lowest the body lies on its last SLD_EARLY ticks, not only the stop (off: slide_hold_check --no-low)
var sld_near_only: bool = true            # ... leaves a stop alone that is further off than SLD_ASIDE or deeper than SLD_DEEP (a check turns it off)
var _sld_close: Array = []                # ... enemies no further than SLD_CLOSE from a player and not about to strike yet
var sld_leads: bool = true                # ... and for where they'll be when the room is there (off: where they are, up to 14 ticks out of the picture: slide_hold_check --no-lead)
var sld_soon: int = CamParams.SLD_SOON    # ... from this many ticks before one may begin to wind up (the checks ask for others)
var sld_snap: bool = false                # ... and gives them their room in one tick (tests only: the pace rows must fail)
var sld_drawn: bool = true               # ... it reckons with the picture as wide as pile-wider draws it (off: the camera's own, a sixth narrower, as until the thirteenth cut: slide_hold_check --inner)
var sld_paced: bool = true                # ... one still further than 8 bh counts too, if at its pace it is that near by then (a check turns it off)
var _sld_was: Dictionary = {}             # ... pack body: [the player it is on, how far from them, units] a tick ago
var _sld_by := Vector2.ZERO               # ... how far it's over for them, units (for the checks)
var _sld_ev: Array = []                   # ... what the walk ahead would tell; nobody hears it
var sld_told: Array = []                  # ... each answer: [tick, slot, where it stops, in how many ticks] (for the checks; cleared by reset)
var clean_zoom: bool = CamPlaces.piece("cleanZoom")   # clean-zoom (data/camera/swing.json pieces, off): a match's first picture stands at its own zoom, not easing in from the last match's
var launch_room: bool = CamPlaces.piece("launchRoom")   # launch-room (CamParams.LR_*; data/camera/swing.json pieces, off on main): the picture goes out for a launch only when that body would leave it too soon, and only as far as it needs: _lr_tick
var launch_room_ticks: int = CamParams.LR_TICKS
var launch_room_sides: bool = true   # ... by the side as well as over the top
var launch_room_wide: bool = false   # ... and finish-room's own 8 in 100 wider for every launch stays too
var _lr: float = 0.0            # ... how much wider the picture is for it (log), its pace a second, and where it is going
var _lr_v: float = 0.0
var _lr_goal: float = 0.0
var launch_room_top: bool = CamPlaces.piece("launchRoomTop")   # launch-room-top (CamParams.LRT_*; data/camera/swing.json pieces, off), with launch_room only: out until past the top, not for launch_room_ticks
var _lrt: Dictionary = {}       # ... body: [the tick it left, the tick it's let go]
var lrt_ease: bool = true       # ... jumps up and down are taken out (a check asks for false: as it was until then)
var lrt_tell: bool = false      # ... (a check) and written down: [tick, widths, the player's own step, the room's, the follower's, a player for the room before and now, state, in a lunge]
var lrt_jumps: Array = []
var _ljt: Dictionary = {}
var _lrt_one: bool = false      # ... the picture is one player's, with launch-room in it
var _lrt_on := Vector2.ZERO     # ... whether one is kept, eased (value, pace)
var _lrt_hurt: float = -99.0    # ... the player's last hurt, a tick ago
var _fr: float = 0.0            # ... how far it is open, and when it last opened
var _fr_t: float = -100.0
var _fr_at: int = -1            # ... the last such blow's clock, and its body
var _fr_k: int = -1
var _fr_open: float = CamParams.FR_IN    # ... the seconds this one opens and shuts in
var _fr_shut: float = CamParams.FR_OUT
var _above: Dictionary = {}     # ... each body's "over the top" and since when: slot: [on, time]
var _wb_now: Vector2 = Vector2.ZERO   # ... the player's box in force this tick, top and bottom, shares of the height (the checks read it)
var _wb_low: float = 0.0        # ... how low his box is open for a followed body over him, and when that was last so
var _wb_low_t: float = -100.0
var _wb_high: float = 0.0       # ... how far his box is let down for his target (0 to 1), and when that was last so
var _wb_high_t: float = -100.0
var calm_sweep: bool = CamPlaces.piece("calmSweep")   # calm-sweep (CamParams.POC_SWEEP_*; data/camera/swing.json pieces, off on main)
var _poc_sweeping: bool = false       # ... its cap binds this tick: the goal's zoom is the sweep's
var _csw_out: bool = false            # ... it holds the picture out, or the picture is still on its way back from it (read by launch_room_check; nothing here reads it)
var _csw_vy: float = 0.0               # ... his speed up or down, smoothed, units a second
var _csw_py: float = 1.0e18            # ... his height last tick
var pile_top_speed: float = 0.0   # Orb's dial (dev keys; docs/ep/proposals/fast-but-readable-2026-12-14.md): the one-player calm picture's top speed while a fight is on, screen widths a second; 0 no ceiling (today). It gives way near the edge, so the player is never let out
var lunge_gentle: int = 0         # Orb's dial: the one-player calm picture's way with a lunge. 0 today; 1 the new one (docs/camera/runs/193f6d161/lunge: a roomier box, an early start toward the landing place, the start eased at CamParams.LUNGE_EASE); 2 the gentler start (LUNGE_EASE_GENTLE)
var _top_was: float = 0.0          # (the top speed: the picture's speed last tick, units a second)
var _lunge_aim: bool = false         # (this tick's keep list has a lunge's landing place in it)
var pile_calm: bool = CamPlaces.piece("pileOnCalm")   # pile-on-calm: in a horde match's one view the picture belongs to the players: each frames his fighter and one focus enemy, holds still while they keep to their boxes, and moves as one eased follower (docs/camera/pile-on-camera.md fix 1; data/camera/swing.json pieces, off on main)
var roof_look: bool = CamParams.POC_ROOF_LOOK   # pile-on-calm's roof look (a tool may turn it off)
var juggle_look: bool = CamParams.POC_JUG_LOOK  # pile-on-calm's juggle look (a tool may turn it off; it does nothing while nothing is juggled)
var jug_lead: float = CamParams.POC_JUG_LEAD   # ... from this long before a juggled body lands (s)
var _poc_slam_at: Dictionary = {}    # ... each slamming body's point under it, for its landing's cue
var jug_lean_v: float = CamParams.POC_JUG_LEAN_V   # ... and leans at most this much of the height a second
var _poc_jug_seen: float = -100.0   # ... the last tick it held a point
var _poc_crater: Array = []         # ... each slam's landing, held POC_ROOF_HOLD after it: {x, y, tier, jug, slam, until}
var _poc_jug: Array = []            # ... where each juggled body near a seat comes down, this tick: {x, y, tier}
var _poc_roof_t: float = -100.0      # ... the last tick a roof look held
var _poc_roof: Array = []            # pile-on-calm, the roof look: each roof send's planned contact {x, y (less the chest), tier, until}
var _poc_ok: bool = false             # pile-on-calm: the follower is running (false: it takes the one view as the ease left it, next tick)
var _poc_pos: Vector3 = Vector3.ZERO  # ... the follower's place: x, y, log of the zoom
var _poc_vel: Vector3 = Vector3.ZERO  # ... its speed, a second
var _poc_gv: Vector3 = Vector3.ZERO   # ... the goal's own speed, smoothed: the follower keeps pace with it
var _poc_goal: Vector3 = Vector3.ZERO # ... where it is going: moved only when someone leaves his box (the still zone)
var _poc_zin: int = 0                 # ... ticks the aim's zoom has wanted in past the dead band
var _poc_focus: Array = [-1, -1]      # ... each seat's focus enemy (a pack slot), -1 none
var _poc_cand: Array = [-1, -1]       # ... the enemy that would take over, and for how many ticks it has been nearer
var _poc_cand_n: Array = [0, 0]
var _poc_push_t: float = -100.0  # ... the last blow push it let through
var _poc_wind: Array = [false, false, false, false, false]   # ... a pack body that began a wind-up at a seat outside the picture, until it ends: a read (horde_view_read); it moves the picture only with wind_move
var wind_move: bool = CamParams.POC_WIND_MOVE   # ... (a check puts the old move back)
var reveal_high: bool = CamParams.REVEAL_HIGH_ON   # reveal-high: no reveal above CamParams.REVEAL_HIGH (a check puts the old way back)
var pitch_ease: bool = CamParams.POC_PITCH_EASE   # pitch-ease: with one player too, the jump to an angled shot's height isn't taken as pace (a check puts the old way back)
var focus_ease: bool = CamParams.POC_FOCUS_EASE   # focus-ease: a jump of the goal isn't taken as its pace (a check puts the old way back)
var poc_snap_t: float = -100.0        # ... when a seat was last held inside the picture's edge (POC_HARD): a snap, read by the check
var _two_go: Array = [false, false]     # calm-two: the goal is on its way back to the pair's middle, across and up and down
var two_lead: bool = CamParams.POC_TWO_LEAD   # lead-room (GB-031): the pace limit lifts while the pair's middle is outside their box (a check puts the old way back)
var _two_lead_on: Array = [false, false]   # ... it is lifted now, across and up and down
var _two_still: float = 0.0             # ... how long neither player has gone anywhere, s
var calm_panes: bool = CamParams.POC_PANES   # calm-panes: each half of the split is a calm follower of its own player (a check puts today's back)
var _cp_ok: Array = [false, false]            # ... each pane's follower is running ...
var _cp_was: bool = false
var _cp_hold: Array = [false, false]          # ... the divider's edge holds its player, from this far inside (px) as the split began to open
var _cp_s0: Array = [0.0, 0.0]
var _cp_open: float = CamParams.T_OPEN       # ... how long this opening takes, s
var _cp_cam: Array = [Vector3.ZERO, Vector3.ZERO]   # ... its camera ...
var _cp_vel: Array = [Vector2.ZERO, Vector2.ZERO]
var _cp_gv: Array = [Vector2.ZERO, Vector2.ZERO]
var _cp_goal: Array = [Vector2.ZERO, Vector2.ZERO]
var _cp_zg: Array = [0.0, 0.0]                # ... the size it wants and has (log zoom)
var _cp_lz: Array = [0.0, 0.0]
var _cp_vz: Array = [0.0, 0.0]
var _cp_sp: Array = [0.0, 0.0]                # ... its player's speed, units a second, smoothed
var _cp_zin: Array = [0, 0]
var _cp_at_p: Array = [null, null]            # ... where its player was last tick
var _mf_age: int = 0                  # calm-two: ... the ticks it has run since a cut or its start
var _mf_on: bool = false               # calm-two: the momentum stage sat out the last tick ...
var _mf_off: Array = [Vector2.ZERO, Vector2.ZERO]   # ... what each pane's picture is off its aim, melting
var _mf_v: Array = [Vector2.ZERO, Vector2.ZERO]
var _poc_pitched: bool = false         # an angled shot was on last tick, and its aim's height then
var _poc_my: float = 0.0
var _poc_at: Dictionary = {}          # ... where each kept body was last tick, by its instance id
var pane_open_hold: bool = CamParams.POC_PANE_OPEN_HOLD   # calm-panes: while the split opens a half holds him in his box with no lag (a read puts the follower back)
var pane_up: float = CamParams.POC_PANE_UP   # calm-panes: a half's box up and down, of the height each way (a read puts the old POC_PANE_ALONG back)
var curve: bool = CamParams.POC_CURVE    # curve: with two players in a Pile-On, bodies are placed as they are drawn, on the planet's curve (a check puts the flat sum back)
var curve_one: bool = CamParams.POC_CURVE_ONE   # curve-one: one player's calm picture places him as he is drawn too (a check puts the flat sum back)
var _globe: float = 0.0                # ... the radius now, 0 for the flat sum (_globe_of)
var calm_two: bool = CamParams.POC_TWO   # calm-two: the calm one view with both players in (a check puts today's back)
var wind_moves: int = 0               # ... the moves made for one
var _cf: Dictionary = {}   # carry-frame: flight slot -> the place its body left (Simulation's cue horde_carry), while the body flies and the place waits
var target_frame: bool = CamPlaces.piece("hordeTargetFrame")   # w11-target-frame: in a horde match with the kept target on, each seat's target is framed in its picture as a body in reach is (the target spec's S9; data/camera/swing.json pieces, off on main)
var reduced_pan_cap: bool = CamPlaces.piece("reducedPanCap")   # with Reduce flashing on, a launched body's chase pans and zooms no faster than PAN_CAP_REDUCED, eased, never losing a fighter (data/camera/swing.json pieces; docs/camera/pending/reduced-pan-cap)
var _pc_prev: Array = [Vector3.ZERO, Vector3.ZERO]   # each pane's displayed camera last tick, as the cap left it
var _pc_tgt: Array = [Vector3.ZERO, Vector3.ZERO]    # ... and what it was aiming for
var _pc_step: Array = [0.0, 0.0]                     # its travel last tick
var _pc_behind: Array = [false, false]               # the cap left it short of its aim: it catches up, eased
var _pc_valid: bool = false
var _pc_off: Array = [Vector3.ZERO, Vector3.ZERO]    # what it still held back when it let go (x, y and ln z from the aim) ...
var _pc_rel: Array = [0.0, 0.0]                     # ... and how much of that is left to ease out, 1 to 0 over PAN_CAP_REL: its pan ...
var _pc_m: Array = [0.0, 0.0]                       # the aim's own travel last tick
var _pc_relz: Array = [0.0, 0.0]                    # ... and its zoom, over PAN_CAP_REL_Z at the pan's pace (it is small, and a held zoom scales every pan)
var pan_cap_ticks: int = 0                           # pane-ticks the cap held a picture back
var pan_cap_gave: int = 0                            # pane-ticks it gave way to keep a fighter in
var pan_cap_gave_now: bool = false                   # it gave way this tick (for the check)
var _tb_cut_t: Array = [-1.0e9, -1.0e9]                # when each pane last cut for the budget
var travel_limited: int = 0                            # ticks a pane's displayed camera was held to the budget (counted for the tests)
var travel_cuts: int = 0                               # cuts the budget made (counted for the tests)
var _anch_prev: Array = [Vector2.ZERO, Vector2.ZERO]   # each pane's anchor as drawn last tick (the anchor's jump ease, CamParams.ANCHOR_JUMP_*)
var _anch_off: Array = [Vector2.ZERO, Vector2.ZERO]    # ... the jump it is easing out
var _anch_ok: Array = [false, false]
var _ho_eslot: int = -1                                # the shot's slots last tick (a handover is a change of them)
var _ho_solo: int = -1
var anchor_eases: int = 0                              # (counted for the tests: anchor steps taken into the ease)
var _anchors: Array = [Vector2.ZERO, Vector2.ZERO]
var _anchors_rep: Array = [Vector2.ZERO, Vector2.ZERO]   # what the frame reports: the anchor, moved at most ANCHOR_REPORT_STEP of the width a tick (the cameras are built from the true one)
var _anchors_rep_ok: bool = false
var _owns: Array = [Vector3.ZERO, Vector3.ZERO]


## The focus depth: the pair's, eased (DOLLY_TAU) and capped (3 bh a second in a brawl, 12 in a flight), inside the band. The
## panes' own cameras take their fighter's depth, the merged camera the pair's mean. Off: it is 0.0 and nothing below changes.
func _update_focus_depth(S: SimState) -> void:
	if not depth_dolly:
		if _fzm != 0.0 or float(_fz[0]) != 0.0 or float(_fz[1]) != 0.0:
			_fz = [0.0, 0.0]
			_fzm = 0.0
		return
	var A = _F[0]
	var B = _F[1]
	var flight: bool = A.state == "launched" or B.state == "launched" or chase_slot >= 0 or solo_kind == "launch"
	var cap: float = (CamParams.DOLLY_CAP_FLIGHT if flight else CamParams.DOLLY_CAP_BRAWL) * DT
	var k: float = 1.0 - exp(-DT / CamParams.DOLLY_TAU)
	# The focus never lags the pair by more than DOLLY_LAG: past a street a shove or a flight outruns the cap, and a fighter
	# a lens-distance ahead of the focus would be behind the camera.
	# A drift's onset: with the focus eased alone, a fighter who starts to drift is drawn 7.7% a second smaller for as long as
	# the filter has not moved (his own drift at 1.2 bh a second), and with a smoothed lead the stop took the lead back at 7%.
	# So the focus takes DOLLY_FEED of the target's own step this tick, outright, and eases the rest: the onset and the stop
	# are each (1 - DOLLY_FEED) of the drift (3.8% a second), and a steady drift's lag settles at 22 units.
	for i in range(2):
		var ti: float = clampf(float(_F[i].z), CamParams.DOLLY_Z_BACK, CamParams.DOLLY_Z_FRONT)
		var di: float = clampf(ti - float(_fzt[i]), -cap, cap)
		_fzt[i] = ti
		var fi: float = float(_fz[i]) + CamParams.DOLLY_FEED * di + clampf((ti - float(_fz[i])) * k, -cap, cap)
		var lag_hi: float = CamParams.DOLLY_LAG   # (the focus trails a target that goes deeper from above: its bound is the upper one)
		# The lens does not run at a facade: going deeper, its approach to the nearest face straight ahead is no faster than
		# DOLLY_NEAR_RATE of the distance a second (a building 340 units off filled the screen and changed scale 4.4% a tick).
		if dolly_near_cap and fi < float(_fz[i]):
			var lens_i: float = float(_fz[i]) + CamParams.K_FACTOR * vh / maxf(float(_zo[i]), 0.05)
			var d_i: float = _face_ahead(S, float(_fx[i]), lens_i)
			var v_max: float = maxf(CamParams.DOLLY_NEAR_MIN, CamParams.DOLLY_NEAR_RATE * d_i) * DT
			if float(_fz[i]) - fi > v_max:
				fi = float(_fz[i]) - v_max
				lag_hi = CamParams.DOLLY_LAG_NEAR
				dolly_near_caps += 1
		_fz[i] = clampf(fi, ti - CamParams.DOLLY_LAG, ti + lag_hi)
	var tm: float = clampf((float(A.z) + float(B.z)) * 0.5, CamParams.DOLLY_Z_BACK, CamParams.DOLLY_Z_FRONT)
	var dm: float = clampf(tm - _fzmt, -cap, cap)
	_fzmt = tm
	var fm: float = _fzm + CamParams.DOLLY_FEED * dm + clampf((tm - _fzm) * k, -cap, cap)
	var lag_hi_m: float = CamParams.DOLLY_LAG
	if dolly_near_cap and fm < _fzm:
		var lens_m: float = _fzm + CamParams.K_FACTOR * vh / maxf(_mz, 0.05)
		var d_m: float = _face_ahead(S, _mx, lens_m)
		var vm_max: float = maxf(CamParams.DOLLY_NEAR_MIN, CamParams.DOLLY_NEAR_RATE * d_m) * DT
		if _fzm - fm > vm_max:
			fm = _fzm - vm_max
			lag_hi_m = CamParams.DOLLY_LAG_NEAR
	_fzm = clampf(fm, tm - CamParams.DOLLY_LAG, tm + lag_hi_m)


## The distance from the lens (at depth `lens`, over x `cam_x`) to the nearest building face straight ahead of it: a standing
## building between the lens and the plane whose camera-facing face is inside DOLLY_NEAR_LOOK and whose span meets the central
## DOLLY_NEAR_CENTRE of the view's width at that distance. 1e9 when there is none. Reads S.buildings and nothing else.
func _face_ahead(S: SimState, cam_x: float, lens: float) -> float:
	var best: float = 1.0e9
	var half_h: float = 0.5 / CamParams.K_FACTOR   # tan of the half vertical field
	var aspect: float = vw / maxf(vh, 1.0)
	for b in S.buildings:
		if not b.alive or b.h < 150.0:
			continue
		var face: float = b.z + b.d * 0.5   # the face toward the camera
		var dx_b: float = 0.0
		var half_b: float = 0.5 * b.w
		if _pl.is_empty():
			dx_b = SimWrap.sdx(cam_x, b.x)
		else:
			# in a swing a building stands at any angle: its round bound, which is the same as its box when it hasn't turned far
			var vb: Vector2 = CamPlaces.place(S, _pl, cam_x, b, b.x, b.z)
			half_b = 0.5 * sqrt(b.w * b.w + b.d * b.d)
			face = vb.y + half_b
			dx_b = vb.x
		var d: float = lens - face
		if d <= 1.0 or d >= CamParams.DOLLY_NEAR_LOOK or d >= best:
			continue
		var half_w: float = half_h * aspect * d
		if absf(dx_b) < half_b + CamParams.DOLLY_NEAR_CENTRE * half_w:
			best = d
	return best


func _snap_focus_depth(S: SimState) -> void:
	if not depth_dolly:
		_fz = [0.0, 0.0]
		_fzm = 0.0
		return
	for i in range(2):
		_fz[i] = clampf(float(_F[i].z), CamParams.DOLLY_Z_BACK, CamParams.DOLLY_Z_FRONT)
		_fzt[i] = _fz[i]
	_fzm = clampf((float(_F[0].z) + float(_F[1].z)) * 0.5, CamParams.DOLLY_Z_BACK, CamParams.DOLLY_Z_FRONT)
	_fzmt = _fzm


## A stage for the launched fighter v: the frame of the two buildings x0 (the one he is at) and x1 (the next), the zoom that puts
## their near edges in with STAGE_MARGIN of the width each side. Held when the new pair is already inside the stage there is.
## Whether the panes are merging: a launch shot is giving the screen back, or the layout became one view within MZ_WINDOW.
func _merging_now() -> bool:
	# A launch shot giving the screen back is not limited (ai 12345's re-merge at tick 1376 to 1432 went from a pass to 3 / 4 / 2.5
	# with the zoom ramp slowed, at 0.0035 and at 0.008 a tick, where the unlimited ramp read 2.5 / 2.5 / 2.5): only the layout's
	# own closing into one view is.
	if solo_slot >= 0 and solo_w > 0.0 and solo_target <= 0.0:
		return false
	if split_wanted or _layout_age >= CamParams.MZ_WINDOW or sep >= 0.999:
		return false
	# a closing counts once the pair is near enough to be merging for certain: the closing that ends in a split's re-opening
	# (ai 12345, ticks 604 to 631: the pair at 490 units, then a dive) is not a merge
	return sep <= 0.001 or _pair_near


## Whether pane i is the only picture on the screen (the launch shot has taken it): the shared camera is hidden then.
func _pane_is_shown_alone(i: int) -> bool:
	return solo_slot == i and solo_w >= 0.99


## A launch shot's pane is still catching up with him (his offset from its focus over LH_CATCH_W, a second at most past the hold):
## the shot does not end and the panes do not merge over it.
func _lh_catching(S: SimState, i: int) -> bool:
	if not launch_hold or reduced_motion or _land_t > CamParams.LAND_HOLD + CamParams.LH_CATCH_MAX:
		return false
	var f = _F[i]
	var ex: float = SimWrap.sdx(_fx[i], f.x) * _zo[i]
	var ey: float = (f.y + CamParams.CHEST - _fy[i]) * _zo[i]
	return sqrt(ex * ex + ey * ey) / vw > CamParams.LH_CATCH_W


func _stage_set(v: int, x0: float, y0: float, x1: float, y1: float) -> void:
	if not depth_dolly or reduced_motion or v < 0 or v > 1:
		return
	var dx: float = SimWrap.sdx(x0, x1)
	if bool(_stg_on[v]):
		var zs: float = maxf(float(_stg_z[v]), 0.001)
		var room: float = (0.5 - CamParams.STAGE_MARGIN) * vw / zs - CamParams.STAGE_BLD_HALF
		if absf(SimWrap.sdx(float(_stg_x[v]), x0)) <= room and absf(SimWrap.sdx(float(_stg_x[v]), x1)) <= room:
			_stg_age[v] = 0
			return
	var need: float = absf(dx) + 2.0 * CamParams.STAGE_BLD_HALF
	var zf: float = (1.0 - 2.0 * CamParams.STAGE_MARGIN) * vw / maxf(need, 1.0)
	_stg_z[v] = maxf(zf, CamParams.STAGE_ZOOM_MIN * vh / 720.0)
	_stg_x[v] = SimWrap.wrap(x0 + dx * 0.5)
	_stg_y[v] = (y0 + y1) * 0.5
	_stg_on[v] = true
	_stg_age[v] = 0
	_stg_post[v] = 0
	stage_moves += 1


func _update_stage(S: SimState) -> void:
	for i in range(2):
		if not bool(_stg_on[i]):
			continue
		var f = _F[i]
		_stg_age[i] = int(_stg_age[i]) + 1
		var off: bool = (not depth_dolly) or reduced_motion or int(_stg_age[i]) > CamParams.STAGE_MAX
		if f.state != "launched":
			_stg_post[i] = int(_stg_post[i]) + 1
			if int(_stg_post[i]) > CamParams.STAGE_LODGE:
				off = true
		else:
			_stg_post[i] = 0
		# he has left the stage (faster than its relay): the ordinary follow takes him
		if absf(SimWrap.sdx(_fx[i], f.x)) * maxf(_zo[i], 0.001) > CamParams.STAGE_EXIT * vw:
			off = true
		if off:
			_stg_on[i] = false
			if depth_dolly and not reduced_motion:
				_stg_rel[i] = CamParams.STAGE_HANDOVER


func _update_cameras(S: SimState) -> void:
	_struggle_tick(S)
	_update_focus_depth(S)
	_update_stage(S)
	_pair_near = sqrt(pow(SimWrap.sdx(_F[0].x, _F[1].x), 2.0) + pow(_F[1].y - _F[0].y, 2.0)) < CamParams.MZ_NEAR
	if _slam_slot >= 0:
		_slam_run(S)
	var stiff: bool = _slam_slot >= 0 and e > 0.0
	# The slam's stiff filters come in over SLAM_STIFF_RAMP, not in one tick: a filter that goes from 0.14 s to 0.03 s at
	# once shoves the camera up to 0.3 of the screen width (the jolt scan's biggest ordinary one).
	_stiff_w = clampf(_stiff_w + DT / CamParams.SLAM_STIFF_RAMP, 0.0, 1.0) if stiff else 0.0
	var sw: float = smoothstep(0.0, 1.0, _stiff_w)
	var transition: bool = (sep > 0.001 and sep < 0.999) or e > 0.001 or solo_kind != "" or solo_w > 0.001 or stiff
	var zrate: float = CamParams.ZOOM_RATE_TRANS if transition else CamParams.ZOOM_RATE
	_zr_now = zrate
	for i in range(2):
		var f = _F[i]
		var tau_x: float = CamParams.TAU_X
		var tau_y: float = CamParams.TAU_Y
		var freeze: bool = false
		if (solo_kind == "launch" and solo_slot == i and solo_phase == "follow") or chase_slot == i:
			tau_x = CamParams.LAUNCH_TAU
			tau_y = CamParams.TAU_Y * 0.7
			freeze = reduced_motion
		if stiff:
			tau_x = lerpf(tau_x, CamParams.SLAM_TAU, sw)
			tau_y = lerpf(tau_y, CamParams.SLAM_TAU, sw)
		# The follow point leads the fighter by its measured velocity times the filter's time constant, which cancels
		# the filter's lag at constant speed. Measured, not the sim's vx: a rush moves the fighter without setting vx.
		var vxm: float = SimWrap.sdx(_ppx[i], f.x) / DT
		var vym: float = (f.y - _ppy[i]) / DT
		_ppx[i] = f.x
		_ppy[i] = f.y
		if _to_n >= 0 and _to_n <= CamParams.THROW_OPEN_LEAD and chase_slot == i and absf(vxm) < 1.0:
			vxm = f.vx   # (throw-open: held still by the freeze, and this is the speed he leaves it with: his pane is on its way before he is)
		# The lead follows the velocity with its change per tick limited. A body that goes from rest to 7,900 units a second
		# in one tick (a beam's launch out of hit-stop, ground that falls away under him) was followed by a camera that went
		# from rest to a tenth of the screen a tick in that tick, because the lead cancels the filter's lag exactly: a step of
		# 0.10 of the width a tick, and at 2145 of ai seed 1 one of Tools' counted changes. It now takes about three ticks.
		if absf(vxm) > 60000.0 or absf(vym) > 60000.0:
			_vlx[i] = 0.0
			_vly[i] = 0.0
		elif absf(vxm - float(_vlx[i])) > CamParams.ONSET_MAX or absf(vym - float(_vly[i])) > CamParams.ONSET_MAX_Y:
			_vlx[i] = vxm   # a fling (a step of over 12,000 units a second) is chased as before: it cannot be eased, only followed
			_vly[i] = vym
		else:
			if int(_onset_cool[i]) > 0:
				_onset_cool[i] = int(_onset_cool[i]) - 1
			elif absf(vxm - float(_vlx[i])) > CamParams.LEAD_SLEW or absf(vym - float(_vly[i])) > CamParams.LEAD_SLEW:
				_onset[i] = CamParams.CAP_TICKS   # his velocity stepped: a launch out of hit-stop, ground that fell away
				_onset_run[i] = 0
				_onset_cool[i] = CamParams.CAP_COOL
			_vlx[i] = float(_vlx[i]) + clampf(vxm - float(_vlx[i]), -CamParams.LEAD_SLEW, CamParams.LEAD_SLEW)
			_vly[i] = float(_vly[i]) + clampf(vym - float(_vly[i]), -CamParams.LEAD_SLEW, CamParams.LEAD_SLEW)
		var zc: float = maxf(_zo[i], 0.001)
		# A launch too fast to follow (launch_hold): the pane holds, then pans (see the variable's note).
		var lh_ph: int = 0
		if launch_hold and not reduced_motion:
			lh_ph = int(_lh[i])
			var spd_l: float = sqrt(vxm * vxm + vym * vym)
			var z_fl: float = CamParams.LAUNCH_FLOOR * vh_s / CamParams.BODY_H
			# A launch through buildings is the spectacle: a stage's, with the dolly on, and the rule leaves it for the chain and
			# 2.5 s after. With the dolly off there is no stage, and a launch is judged by its speed alone (the clip's victim at
			# 32,000 units a second crosses a city of buildings: the follow at 0.06 to 0.09 of the width a tick was the failure).
			var bld: bool = depth_dolly and time - float(_bld_evt_t[i]) < 2.5
			if bld:
				lh_ph = 0   # a building is in the flight: the follow takes him (a hold or pan under way ends)
			var speed_w: float = spd_l * z_fl / 60.0 / vw   # the picture's step at the floor's zoom, in widths a tick
			# (a flight high above the ground is over sky: a chase there changes no more than a gradient, and the rule's cut to the
			# landing would put a contrasty city on screen where the follow had shown none: ai 12345 at tick 2066, on 3dda977f,
			# read 2 / 2.5 / 2 with the follow and 3 / 3 / 3 with the rule)
			# Latched for the flight: he began it high, so the follow's picture is sky until his last few ticks, and the rule's
			# hold would put the camera behind and cut onto the city where he lands.
			if f.state != "launched":
				_lh_sky[i] = false
			elif lh_ph == 0 and not bool(_lh_sky[i]) and float(f.y) - WorldTerrain.groundY(S, f.x) > CamParams.LH_SKY_ALT:
				_lh_sky[i] = true
			var high: bool = bool(_lh_sky[i])
			var fast: bool = f.state == "launched" and speed_w > CamParams.LH_SPEED and not bld and not high and not _keeps_in_view(S, i)
			if lh_ph == 0:
				# Engage when a fast body has covered LH_ENGAGE_W of the width (at the pane's zoom): a spike that dies in a few
				# ticks (a knock-back out of a lock, 7,000 units a second for 5 ticks and then 1,200) is the ordinary follow's.
				if fast:
					var step_w: float = spd_l * zc / 60.0 / vw   # his step this tick at the pane's own zoom, in widths
					_lh_dist[i] = float(_lh_dist[i]) + step_w
					var eng_w: float = CamParams.LH_ENGAGE_W_REDUCED if (flash_reduced and launch_hold_eager) else CamParams.LH_ENGAGE_W
					var big_w: float = CamParams.LH_BIG_REDUCED if (flash_reduced and launch_hold_eager) else CamParams.LH_BIG
					if float(_lh_dist[i]) >= eng_w or step_w >= big_w or time - float(_lh_rel_t[i]) < 1.0:
						lh_ph = 1
						_lh_slow[i] = 0
						launch_holds += 1
				else:
					_lh_dist[i] = 0.0
			elif lh_ph == 1:
				# The frame is held while he is fast. When he has slowed (under LH_SLOW of the threshold for LH_SLOW_TICKS) or has
				# landed the rule ends: one cut if he is far from the frame (a flash, once a launch), else the ordinary follow takes
				# him, never a pan (a pan sweeps the scenery for ten ticks: five to ten counted changes).
				# (the sim's own velocity counts too: a hit-stop holds the body still for a few ticks with his speed intact, and
				# that is not a body that has slowed)
				var sim_w: float = sqrt(float(f.vx) * float(f.vx) + float(f.vy) * float(f.vy)) * z_fl / 60.0 / vw
				_lh_slow[i] = int(_lh_slow[i]) + 1 if (f.state != "launched" or maxf(speed_w, sim_w) < CamParams.LH_SLOW * CamParams.LH_SPEED) else 0
				if f.state != "launched" or int(_lh_slow[i]) >= CamParams.LH_SLOW_TICKS:
					var dx_l: float = SimWrap.sdx(_fx[i], f.x)
					var dy_l: float = f.y + CamParams.CHEST - _fy[i]
					var far_w: float = sqrt(dx_l * dx_l + dy_l * dy_l) * zc / vw
					if far_w > CamParams.LH_CUT_OFFSET:
						_catch_up(i, f, far_w)
						launch_hold_cuts += 1
					# the shared camera was frozen with the pane: it joins where it is wanted while it is hidden, so the merge that
					# follows has no offset left in it
					if solo_w >= 0.99 or not _pane_is_shown_alone(i):
						_snap_merged(S)
					lh_ph = 0
					_lh_dist[i] = 0.0
					_lh_rel_t[i] = time
			_lh[i] = lh_ph
		else:
			_lh[i] = 0
		var staged: bool = bool(_stg_on[i]) and depth_dolly and not reduced_motion
		var handover: float = 0.0
		if staged:
			tau_x = CamParams.STAGE_TAU
			tau_y = CamParams.STAGE_TAU
		elif int(_stg_rel[i]) > 0:
			handover = float(_stg_rel[i]) / float(CamParams.STAGE_HANDOVER)
			_stg_rel[i] = int(_stg_rel[i]) - 1
		if lh_ph == 1:
			freeze = true
		# Lead room: while a launched fighter is chased (a pane's chase, or a launch shot's follow) the focus sits a little
		# ahead of him, so more of the pane is in front of him than behind; smoothed so it never moves the picture quickly.
		var lead_t: float = 0.0
		if (chase_slot == i or (solo_kind == "launch" and solo_slot == i and solo_phase == "follow")) and f.state == "launched" and not reduced_motion and sep > 0.999 and e < 0.001:
			var lmax: float = CamParams.CHASE_LEAD_X * vw / zc
			if absf(_depth_s(S, i, zc) - 1.0) > 0.15:
				lmax = 0.0   # off the plane the lead shows larger (or smaller) and the depth framing has the pane's room: no lead
			lead_t = clampf(vxm * CamParams.CHASE_LEAD_T, -lmax, lmax)
		if solo_kind == "across" and solo_slot == i:
			_lead[i] = 0.0 if reduced_motion else signf(_ac_w) * _smootherstep(absf(_ac_w)) * CamParams.ACROSS_LEAD * vw / zc
		else:
			_lead[i] += (lead_t - _lead[i]) * (1.0 - exp(-DT / CamParams.CHASE_LEAD_TAU))
		var lead_c: float = _lead[i]
		# A body low over the ground (a bounce, a lip flight, a tumble) is not followed up: the focus stays at the ground
		# level until he is above LOW_AIR_DEAD, so a half-body-height bounce moves on the screen as it does in the world
		# (the chase otherwise follows each rise and the bounce nearly vanishes: 5 to 20 px for 1 to 2 body heights).
		var fy_ref: float = f.y + CamParams.CHEST
		var lead_w: float = 1.0
		if solo_kind == "intro" and _in_phase == "fall" and solo_slot == i and not reduced_motion:
			# The camera falls a little slower than he does, so he drops through the frame (INTRO_FALL_DROP units from the
			# top at the start to the anchor at the touchdown) and the ground comes up: pinned on him, the sky shows no fall.
			var kf: float = clampf(1.0 - CamParams.INTRO_FALL_DROP / _in_fall_h, 0.0, 1.0)
			var gf: float = _arrive_y(S, i)   # where he stops: the ground, or a hovering start's height (he settles on the anchor there too)
			fy_ref = gf + CamParams.CHEST + kf * (f.y - gf)
			lead_w = kf
		elif f.state == "launched" and not stiff and CamParams.LOW_AIR_DEAD > 0.0:
			var gnd: float = WorldTerrain.groundY(S, f.x)
			lead_w = smoothstep(CamParams.LOW_AIR_DEAD * 0.5, CamParams.LOW_AIR_DEAD * 1.5, f.y - gnd)
			fy_ref = lerpf(gnd + CamParams.CHEST, f.y + CamParams.CHEST, lead_w)
		if int(_rush_wait[i]) > 0 and not _rush_pin[i]:
			freeze = true   # a rush's pane waits RUSH_COMMIT_TICKS before its cut ahead: still, not following him (the whip of a pane chasing 18,000 units a second was 63 more rush jolts in the sweep)
		if _rush_pin[i]:
			var rp = f.rush
			if rp == null or (_rt(rp) == null and not bool(_pin_point[i])) or solo_kind != "" or sep < 0.999:
				_rush_pin[i] = false
				_pin_point[i] = false
				# The rush ended before he got there (a parry, a knock-back): a pane aimed far from him cuts back to him once,
				# instead of the lag bound whipping across.
				var ux: float = SimWrap.sdx(_fx[i], f.x) * zc
				var uy: float = (f.y + CamParams.CHEST - _fy[i]) * zc
				if sqrt(ux * ux + uy * uy) / vw > CamParams.LAG_HARD:
					_catch_up(i, f, sqrt(ux * ux + uy * uy) / vw)
					rush_cuts += 1
			else:
				_rush_pin_t[i] = time
				if bool(_pin_point[i]) and _rt(rp) == null:
					_fx[i] = SimWrap.wrap(rp.px)
					_fy[i] = rp.py + CamParams.CHEST
				else:
					_fx[i] = SimWrap.wrap(_rt(rp).x + rp.off)
					_fy[i] = _rt(rp).y + CamParams.CHEST
				freeze = true
		if not freeze:
			# The lag bound (camera-v2.md section 2). e is the fighter's offset from where the camera is aiming, in screen
			# widths: ordinary up to LAG_SOFT, the filters speed up to 7x by LAG_HARD, the focus is held to LAG_HARD beyond
			# it (a whip), and farther than LAG_CUT it jumps (a counted safety cut with a short fade).
			var rx: float = (SimWrap.sdx(_fx[i], f.x) + lead_c) * zc
			var ry: float = (fy_ref - _fy[i]) * zc
			var e_w: float = sqrt(rx * rx + ry * ry) / vw
			var lag_soft: float = CamParams.LAG_SOFT
			var lag_hard: float = CamParams.LAG_HARD * _pane_k(i)
			var cut_w: float = CamParams.LAG_CUT
			if staged:
				lag_soft = CamParams.STAGE_LAG_HARD
				lag_hard = CamParams.STAGE_LAG_HARD + 0.01
			elif handover > 0.0:
				lag_soft = lerpf(CamParams.LAG_SOFT, CamParams.STAGE_LAG_HARD, handover)
				lag_hard = lerpf(CamParams.LAG_HARD, CamParams.STAGE_LAG_HARD + 0.01, handover)
			if lh_ph == 2:
				lag_soft = 1.0e9
				lag_hard = 1.0e9 + 1.0
				cut_w = CamParams.LH_CUT_UNITS * zc / vw
			if e_w > lag_soft:
				var gain: float = 1.0 + CamParams.LAG_GAIN * (minf(e_w, lag_hard) - lag_soft) / (lag_hard - lag_soft)
				if reduced_motion:
					gain = minf(gain, 3.0)
				tau_x /= gain
				tau_y /= gain
			if e_w > cut_w and int(_wp_t[i]) < 0:
				_catch_up(i, f, e_w)
				if lh_ph == 2:
					launch_hold_cuts += 1
					_lh[i] = 0
				else:
					lag_cuts += 1
			var kx: float = 1.0 - exp(-DT / tau_x)
			var ky: float = 1.0 - exp(-DT / tau_y)
			# The lead that makes the discrete filter track a constant speed exactly: DT (1 - k) / k, about tau - DT / 2.
			# The velocity lead cancels the filter's lag at a steady speed; a rush that starts and stops inside one time constant (a
			# short blitz) would leave the focus up to 700 units past him and slide back when he stops, so in a rush it is bounded.
			var vlead_x: float = float(_vlx[i]) * DT * (1.0 - kx) / kx
			if f.rush != null:
				var vlim: float = CamParams.RUSH_LEAD_MAX * vw / zc
				vlead_x = clampf(vlead_x, -vlim, vlim)
			var tx: float = f.x + lead_c + vlead_x + float(_many_pull[i])
			var ty: float = fy_ref + float(_vly[i]) * lead_w * DT * (1.0 - ky) / ky
			# A body the sim sets down on lower ground (a floor that went from under him, a roof that fell: 206 units in one tick
			# at ai seed 4, tick 1809, with no flight before it) is a position step, not a motion: the focus holds its height for
			# SETDOWN_HOLD ticks and the pane's picture does not shift by 150 pixels in one tick (a third of the frame's edges
			# changing at once); he moves down the screen instead, and the filter takes him back after the hold.
			# (Not an intro's fall: the sim's entrance moves him by a closed form with no speed, and an air arrival's starts at its fastest,
			# 394 units in its first tick, which read as a set-down and held the camera through the whole fall, then let go in one 68-unit step.)
			var falling_in: bool = solo_kind == "intro" and _in_phase == "fall" and solo_slot == i
			if f.state != "launched" and absf(vym) * DT > CamParams.SETDOWN_STEP and absf(float(_pvy_last[i])) < 1500.0 and not _cut_now and not falling_in:
				_ydefer[i] = CamParams.SETDOWN_HOLD
			var held_y: bool = int(_ydefer[i]) > 0
			if held_y:
				_ydefer[i] = int(_ydefer[i]) - 1
				_ylet[i] = CamParams.LET_TICKS if join_own and int(_ydefer[i]) == 0 else 0
				ty = _fy[i]
				# never so long that he is near the pane's edge: at most SETDOWN_ROOM of the height from the focus
				var room_y: float = CamParams.SETDOWN_ROOM * vh / zc
				var off_y: float = f.y + CamParams.CHEST - ty
				if absf(off_y) > room_y:
					ty = f.y + CamParams.CHEST - signf(off_y) * room_y
			# Aimed at a building (B2): the focus leads toward it, a bounded distance on screen, so it is in frame.
			if staged:
				# the stage's own frame: the centre of the building he is in and the next, held while he crosses it
				tx = float(_stg_x[i])
				ty = float(_stg_y[i]) + CamParams.CHEST
			elif _aim[i] != null and f.state == "launched":
				var zz: float = maxf(_zo[i], 0.001)
				tx += clampf(CamParams.LEAD_FRAC * SimWrap.sdx(f.x, _aim[i].x), -CamParams.LEAD_MAX_X * vw / zz, CamParams.LEAD_MAX_X * vw / zz)
				ty += clampf(CamParams.LEAD_FRAC * (_aim[i].y - f.y), -CamParams.LEAD_MAX_Y * vh / zz, CamParams.LEAD_MAX_Y * vh / zz)
			var stp_x: float = SimWrap.sdx(_fx[i], tx) * kx
			var stp_y: float = (ty - _fy[i]) * ky
			if int(_ylet[i]) > 0 and not held_y:
				# (join-own) The hold is over and he may stand up to SETDOWN_ROOM away: from there the filter, up to 7 times as fast that far from him, took more than half of it in one tick
				# (121 of 221 units, 0.117 of the height: solo4-lost-slope, tick 443, 30 ticks after a rush went down 151 units in its first tick). It's eased off instead.
				if sep >= 0.999 and not staged and not stiff:
					var let_u: float = CamParams.LET_STEP * float(CamParams.LET_TICKS + 1 - int(_ylet[i])) / float(CamParams.LET_TICKS) * vh / zc
					stp_y = clampf(stp_y, -let_u, let_u)
				_ylet[i] = int(_ylet[i]) - 1
			if staged or handover > 0.0 or lh_ph == 2:
				# the relay, the hand-over and the pan move the picture by at most STAGE_STEP (LH_STEP) of the width a tick
				var cap_u: float = (CamParams.LH_STEP if lh_ph == 2 else CamParams.STAGE_STEP) * vw / zc
				var len_u: float = sqrt(stp_x * stp_x + stp_y * stp_y)
				if len_u > cap_u:
					stp_x *= cap_u / len_u
					stp_y *= cap_u / len_u
			_fx[i] = SimWrap.wrap(_fx[i] + stp_x)
			_fy[i] += stp_y
			if not reduced_motion:
				var qd: float = SimWrap.sdx(_fx[i], f.x) + lead_c
				var qx: float = qd * zc
				var qy: float = (f.y + CamParams.CHEST - _fy[i]) * zc
				var q_w: float = sqrt(qx * qx + qy * qy) / vw
				if q_w > lag_hard:
					var back: float = (q_w - lag_hard) / q_w   # hold him at the bound: move the focus the excess toward him
					_fx[i] = SimWrap.wrap(_fx[i] + qd * back)
					_fy[i] += (f.y + CamParams.CHEST - _fy[i]) * back
					lag_whips += 1
			if int(_wp_t[i]) >= 0:
				# A crisp whip to him (Research's cuts-and-eases.md: 8 to 15 frames, a hard ease at both ends, no blur; VFX's
				# streaks carry the speed): from where the focus was to where he is now, every tick of it.
				_wp_t[i] = int(_wp_t[i]) + 1
				var u_w: float = clampf(float(_wp_t[i]) / float(CamParams.WHIP_TICKS), 0.0, 1.0)
				var e_wp: float = u_w * u_w * u_w * (u_w * (u_w * 6.0 - 15.0) + 10.0)
				var x0_w: float = float(_wp_x0[i])
				var y0_w: float = float(_wp_y0[i])
				_fx[i] = SimWrap.wrap(x0_w + SimWrap.sdx(x0_w, f.x) * e_wp)
				_fy[i] = y0_w + (f.y + CamParams.CHEST - y0_w) * e_wp
				if u_w >= 1.0:
					_wp_t[i] = -1
			# The re-frame limiter: after his velocity steps (a beam's launch out of hit-stop, ground that falls away under him)
			# the focus may not take a larger step than SCROLL_CAP of the width a tick (0.03 under reduced motion or reduced
			# flashing) or than the step it took last tick: it can slow down at once, it cannot speed up, so the re-frame is
			# eased and not a jump (140 and 215 units in a tick at ai seed 1's impact: a dark cliff face swept across bright
			# sand in 3 ticks). Measured: allowing it any speeding-up at all (0.01 of the width a tick each tick) puts the sweep
			# back over the analyser's area threshold. It gives way where the lag has him (CAP_LAG, 0.14 of the width from the
			# focus: from there he is followed at his speed, so it never switches on and off at that edge), ends by itself when
			# the focus asks for no more than it may take, or after CAP_MAX ticks, and a cut, a snap or a jump over 1,500
			# units is not a re-frame.
			var lim_on: bool = int(_onset[i]) > 0
			if lim_on:
				_onset[i] = int(_onset[i]) - 1
				_onset_run[i] = int(_onset_run[i]) + 1
			if lim_on and not _cut_now and int(_wp_t[i]) < 0 and not (solo_kind == "intro" and solo_slot == i):
				var calm_c: bool = reduced_motion or flash_reduced
				var floor_u: float = (CamParams.SCROLL_MAX_REDUCED if calm_c else CamParams.SCROLL_CAP) * vw / zc
				var room: float = CamParams.CAP_LAG * vw / zc
				var pst: Vector2 = _pst[i]
				var sx: float = SimWrap.sdx(_pfx[i], _fx[i])
				var sy: float = _fy[i] - float(_pfy[i])
				var capped: bool = false
				# The step may be as large as it takes to keep him within CAP_LAG of the focus, so the limit never switches on
				# and off at that edge: a fling past it is followed at his speed, 0.14 behind.
				var step_x: float = maxf(maxf(floor_u, absf(pst.x)), absf(SimWrap.sdx(_pfx[i], f.x) + lead_c) - room)
				var step_y: float = maxf(maxf(floor_u, absf(pst.y)), absf(f.y + CamParams.CHEST - float(_pfy[i])) - room)
				if absf(sx) > step_x and absf(sx) < 1500.0:
					_fx[i] = SimWrap.wrap(_pfx[i] + signf(sx) * step_x)
					capped = true
				if absf(sy) > step_y and absf(sy) < 1500.0:
					_fy[i] = float(_pfy[i]) + signf(sy) * step_y
					capped = true
				if capped:
					scroll_caps += 1
					if int(_onset_run[i]) < CamParams.CAP_MAX:
						_onset[i] = maxi(int(_onset[i]), 1)
		# own zoom: first-order filter, then the rate cap
		# the scroll governor reads how fast the pane's camera is actually moving (a pinned pane is not: it waits)
		var dfx: float = absf(SimWrap.sdx(_pfx[i], _fx[i]))
		if dfx > 1500.0:
			dfx = 0.0   # a jump (a cut ahead, a seam) is not a scroll; a pinned pane that follows a fleeing target is one
		_vsm[i] = float(_vsm[i]) + (minf(dfx / DT, 60000.0) - float(_vsm[i])) * 0.2
		_pvy_last[i] = vym
		_pst[i] = Vector2(SimWrap.sdx(_pfx[i], _fx[i]), float(_fy[i]) - float(_pfy[i]))
		_pfx[i] = _fx[i]
		_pfy[i] = _fy[i]
		_many_pane_tick(S, i)
		var zt: float = _own_zoom_target(S, i)
		var tau_z: float = CamParams.TAU_Z
		if (solo_kind == "ko" or solo_kind == "finisher") and solo_slot == i:
			tau_z = CamParams.KO_DOLLY / 3.0
		if solo_kind == "wreck" and solo_slot == i:
			tau_z = 0.2 if reduced_motion else CamParams.WRECK_TAU
		if solo_kind == "intro" and solo_slot == i:
			tau_z = 0.12
		if solo_kind == "transform" and solo_slot == i and _tf_phase != "":
			tau_z = 0.12   # the beats are on a clock: the push has to land by the break
		if stiff:
			tau_z = lerpf(tau_z, CamParams.SLAM_TAU, sw)
		# A zoom-out the scroll governor asks for is taken with a short time constant (GOV_TAU, at the ordinary rate cap): a
		# pursuit at 6,000 units a second crossed 0.09 of the width a tick for the second the slow zoom took, and the travel
		# budget held the picture back (a cut every half second) for as long.
		var gov_out: bool = bool(_gov_bind[i]) and zt < _zo[i]
		if gov_out:
			tau_z = minf(tau_z, CamParams.GOV_TAU)
		var kz: float = 1.0 - exp(-DT / tau_z)
		var dz: float = (log(zt) - log(_zo[i])) * kz
		var cap: float = (CamParams.SLAM_ZOOM_RATE if stiff else zrate) * DT
		_zr_pane[i] = zrate
		dz = clampf(dz, -cap, cap)
		if lh_ph == 1:
			dz = 0.0   # the frame is held: no zoom either (a zoom is the whole picture moving)
		elif lh_ph == 2:
			dz = clampf(dz, -CamParams.LH_ZOOM_STEP, CamParams.LH_ZOOM_STEP)   # (no pan any more: phase 2 is never entered)
		elif merge_zoom_limit and not reduced_motion and _merging_now():
			dz = minf(dz, CamParams.MZ_RATE)   # the zoom comes in slowly while the panes merge
		_zo[i] = exp(log(_zo[i]) + dz)
	# the merged shadow camera: the reference camera's ease, snapped while two full panes are up
	# The readable floor's release (chase-keep-up-cam, 2026-11-30): while the rule holds for both bodies it is whole; when only a body's own
	# slowness lapses (he sped up) it lets go over READ_RELEASE, eased. A shot of its own (a peak, a reveal, a turn, a wide, the intro, a fold)
	# still drops it at once. Dropped in a tick, the one view's zoom target came out 27% and its height target (vkeep's clamp) moved 73 units:
	# a jolt of 0.048 of the width in the split's opening (chase_rush_check, the energy model, seed 1, 20 after the send).
	if _rd_on(0) and _rd_on(1):
		_rd_rel = 1.0
	elif readable and _pk_phase == "" and reveal_w <= 0.0 and _turn_t < 0.0 and _wide_t < 0.0 and not intro_active and not fold_active:
		_rd_rel = maxf(0.0, _rd_rel - DT / CamParams.READ_RELEASE)
	else:
		_rd_rel = 0.0
	var mt: Vector3 = _merged_target(S)
	# A launch the rule does not follow holds the shared frame too: the displayed camera is the blend of the shared and the
	# launched pane's while the pane takes the screen, and the shared one would otherwise zoom out and travel for the pair
	# (4% a tick, 200 units a tick) under it.
	var m_held: bool = launch_hold and not reduced_motion and (int(_lh[0]) != 0 or int(_lh[1]) != 0)
	if m_held:
		pass
	elif sep >= 0.999 and _slam_slot < 0 and solo_kind == "":
		_mx = mt.x
		_my = mt.y
		_mz = mt.z
	else:
		var tau_m: float = lerpf(CamParams.MERGED_TAU, CamParams.SLAM_TAU, sw) if stiff else CamParams.MERGED_TAU
		var edge: float = 0.0
		for fi in range(2):
			edge = maxf(edge, absf(SimWrap.sdx(_mx, _F[fi].x)) * _mz / vw)
		if edge > 0.30:
			tau_m /= 1.0 + CamParams.LAG_GAIN * (minf(edge, 0.46) - 0.30) / 0.16
		var km: float = 1.0 - exp(-DT / tau_m)
		var vmx: float = SimWrap.sdx(_pmx, mt.x) / DT
		var vmy: float = (mt.y - _pmy) / DT
		if absf(vmx * DT) > 1500.0:
			vmx = 0.0   # the midpoint's target flipped across the antipode: not a motion
		var dsh: float = _tgf_sh - _tgf_sh_p
		if absf(dsh - _tgf_dsh_p) * _mz / vw > CamParams.M_YJOLT:
			vmx -= dsh / DT   # w12-target-frame-keep: the frame's lean jumped in a tick (a held body moved at once): eased to, not led into a step
		if time >= CamParams.SPLIT_LOOK_FROM and absf(vmy * DT - _pdy_m) * _mz / vw > CamParams.M_YJOLT:   # (not the opening: its framing arriving is main's)
			vmy = 0.0   # the height target jumped in a tick (the sim moved a body at once: a grapple's lock moves him 300 units): eased to, not led into a step
		var mx_old: float = _mx
		_mx = SimWrap.wrap(_mx + SimWrap.sdx(_mx, mt.x + vmx * DT * (1.0 - km) / km) * km)
		_vsm_m += (minf(absf(SimWrap.sdx(mx_old, _mx)) / DT, 60000.0) - _vsm_m) * 0.2
		_my += (mt.y + vmy * DT * (1.0 - km) / km - _my) * km
		var kzm: float = km
		if _gov_bind_m and mt.z < _mz:
			kzm = maxf(km, 1.0 - exp(-DT / CamParams.GOV_TAU))
		var dzm: float = (log(mt.z) - log(_mz)) * kzm
		var capm: float = (CamParams.SLAM_ZOOM_RATE if stiff else CamParams.ZOOM_RATE_TRANS) * DT
		var capm_out: float = capm
		if merged_out_ordinary and not transition and not _gov_bind_m and time >= CamParams.SPLIT_LOOK_FROM and _pk_phase == "":   # (not the peak launch's own framing)
			capm_out = CamParams.ZOOM_RATE * DT   # (zooming out for a pair that parts: the ordinary rate; a fighter who leaves the frame opens the split)
		dzm = clampf(dzm, -capm_out, capm)
		if merge_zoom_limit and not reduced_motion and _merging_now():
			dzm = minf(dzm, CamParams.MZ_RATE)
		_mz = exp(log(_mz) + dzm)
		if opening_keep and time < CamParams.SPLIT_LOOK_FROM and sep <= 0.001 and solo_kind == "" and not fold_active and _lg_slot < 0 and not _lg_rel and _st_w <= 0.0 and not intro_active:
			# opening-keep: no split comes for a fighter at the edge in these seconds, so the one view keeps both inside OPEN_KEEP of its width
			# (where they are, not where they're heading: a dash's first tick has a speed spike, and leading it moved the aim 400 units in a tick)
			# the bodies the one view frames: the rig's pair, the roster's first two (as _pair_speed; more only under many_framing)
			var dk_hi: float = -1.0e18
			var dk_lo: float = 1.0e18
			for f in _F.slice(0, 2):
				var dk: float = SimWrap.sdx(_mx, f.x)
				dk_hi = maxf(dk_hi, dk)
				dk_lo = minf(dk_lo, dk)
			# measured at the zoom that is shown (the outputs' comfort cap and the travel budget hold it behind this one's: a dash apart from a tight
			# view had it at 0.78 against 0.66 here); the zoom itself is the comfort cap's, untouched
			var z_k: float = maxf(_mz, _cur.cam_z[0] if (_cur != null and _cur.cam_z.size() > 0) else _mz)
			var half_k: float = (0.5 - CamParams.OPEN_KEEP) * vw / maxf(z_k, 0.001)
			var lo_k: float = dk_hi - half_k
			var hi_k: float = dk_lo + half_k
			if lo_k > 0.0 or hi_k < 0.0:
				# the least move that has both inside, or where both can't be at that zoom, the pair centred
				_mx = SimWrap.wrap(_mx + (clampf(0.0, lo_k, hi_k) if lo_k <= hi_k else 0.5 * (dk_lo + dk_hi)))
				opening_keeps += 1
	if pile_calm and _horde:
		_poc_stage(S, mt)   # (it runs the focus each tick; the follower only while _poc_on)
	_tw_tick(S)
	_pdy_m = mt.y - _pmy
	_tgf_dsh_p = _tgf_sh - _tgf_sh_p
	_tgf_sh_p = _tgf_sh
	_pmx = mt.x
	_pmy = mt.y
	if m_held:
		_vsm_m *= 0.8
	_outputs(S)


## The door has shut over pane 0 (the rusher was fighter 1): pane 1 had the screen, and the one view is pane 0's. Its drawn camera
## and its filters' memory become pane 1's, so the one view goes on from the picture that was on the screen. It came in at its own
## zoom (big's collapse clip: 0.51 against the 0.60 on the screen, a step of a sixth of the picture in one tick).
func _slam_handover() -> void:
	var k: int = _slam_heir
	_slam_heir = -1
	if k != 1:
		return
	_handed = k
	_oz[0] = _oz[k]
	_lens_d[0] = _lens_d[k]
	_lens_ok[0] = _lens_ok[k]
	_od[0] = _od[k]
	_od_before[0] = _od_before[k]
	_tgt_prev[0] = _tgt_prev[k]
	_od_shown[0] = _od_shown[k]
	for arr in [_mp, _mv, _ma, _mav, _mavs, _soft_on, _ozs, _ozv]:   # the mass stage's and the zoom ease's memory
		arr[0] = arr[k]


func _outputs(S: SimState) -> void:
	_sim_f = _F.slice(0, 2)
	var w: float = 1.0 - _smootherstep(sep)
	_slam_handover()
	# a shot handing the screen to another pane this tick (the slot a shot takes changed): the only step an anchor's ease takes in; a layout's
	# change of sides or divider has its own rules and lands at once
	var handover: bool = e_slot != _ho_eslot or solo_slot != _ho_solo or _lc_swap_ease   # (reduced-layout-calm: a swap in the one view eases)
	_lc_swap_ease = false
	_ho_eslot = e_slot
	_ho_solo = solo_slot
	for i in range(2):
		_anchors[i] = _anchor(S, i) + Vector2(float(_plead[i]), 0.0)
		# a step of the anchor over ANCHOR_JUMP_PX without a cut (a shot handing the screen to another pane drops this pane's ease out of the last one)
		# is taken into an offset that eases out: the picture moves at the anchors' own pace, never in one tick. A cut lands where it's aimed.
		if _cut_now or not bool(_anch_ok[i]):
			_anch_off[i] = Vector2.ZERO
		else:
			var shown: Vector2 = Vector2(_anchors[i]) + Vector2(_anch_off[i])
			var jump: Vector2 = Vector2(_anch_prev[i]) - shown
			if handover and jump.length() > CamParams.ANCHOR_JUMP_PX:
				_anch_off[i] = Vector2(_anch_off[i]) + jump
				anchor_eases += 1
			_anch_off[i] = Vector2(_anch_off[i]) * exp(-DT / CamParams.ANCHOR_JUMP_TAU)
			if Vector2(_anch_off[i]).length() < 0.5:
				_anch_off[i] = Vector2.ZERO
		_anchors[i] = Vector2(_anchors[i]) + Vector2(_anch_off[i])
		_anch_prev[i] = _anchors[i]
		_anch_ok[i] = true
		# (read only by the blends below: _blend_cam takes the shared camera whole at w = 1, so in one view only a shot's subject needs his)
		if not lean_step or w < 1.0 or (solo_slot == i and solo_w > 0.0):
			_owns[i] = _cp_cam[i] if _cp_tick(S, i) else _cam_from_focus(i, _zo[i], _anchors[i], float(_F[i].z) - float(_fz[i]))
	var shared: Vector3 = Vector3(_mx, _my, _mz)
	var fz_sh: float = _fzm
	if solo_slot >= 0 and solo_w > 0.0:
		shared = _blend_cam(shared, _owns[solo_slot], smoothstep(0.0, 1.0, solo_w))
		fz_sh = lerpf(_fzm, float(_fz[solo_slot]), smoothstep(0.0, 1.0, solo_w))
	var slam_now: bool = _slam_slot >= 0 and e > 0.0
	# The blow push is applied after this limiter (in _make_frame, so it stays crisp), so its own change this frame comes out of the
	# drawn zoom's allowance: the zoom on the screen keeps to the comfort limit. A push rising on the tick a split opened, with the
	# pane's zoom on its cap, read 2.85 e-folds a second against 2.40 (split_sweep, real match 10 at 49 degrees, t=248.42).
	var bm_now: float = _blow_mult()
	var d_push: float = log(bm_now) - log(maxf(_bm_drawn, 1.0e-6))
	_bm_drawn = bm_now
	for i in range(2):
		var o: Vector3 = _blend_cam(_owns[i], shared, w)
		# (calm-panes under Reduce flashing: the opening sweeps across at POC_PANE_OPEN_REDUCED, but each half takes up its own height over
		# POC_PANE_OPEN_UP_REDUCED, so a climbing player isn't left at the one view's height while it opens slowly)
		var w_y: float = w
		if flash_reduced and calm_panes and bool(_cp_ok[i]) and _poc_two() and sep > 0.0 and sep < 1.0:
			var far: float = absf(float(_owns[i].y) - float(shared.y)) * float(o.z) / vh   # (how far apart the two pictures stand up and down, of the height)
			var k: float = smoothstep(CamParams.POC_PANE_UP_NEAR, CamParams.POC_PANE_UP_FAR, far)   # (only a half far off the one view's height takes it up early: a climb)
			var w_fast: float = 1.0 - _smootherstep(minf(1.0, sep * CamParams.POC_PANE_OPEN_REDUCED / CamParams.POC_PANE_OPEN_UP_REDUCED))
			w_y = lerpf(w, w_fast, k)
			o.y = _blend_cam(_owns[i], shared, w_y).y
		var sv_pt: Vector2 = Vector2(-1.0e9, 0.0)   # (the struggle's join: where fighter i is placed on the screen, kept at the drawn zoom below)
		var fzo_i: float = lerpf(float(_fz[i]), fz_sh, w)   # the depth the displayed camera is defined at
		_fzo[i] = fzo_i
		var fz_i: float = float(_F[i].z) - fzo_i
		if w > 0.0 and w < 1.0 and (_pp(i) != 0.0 or absf(fz_i) > 1.0 or absf(float(_fz[i]) - fz_sh) > 1.0 or _sv_hold) and solo_kind == "" and _ov_kind == "":   # (_sv_hold: the trial's struggle joins a pair up to the ring apart, and a camera blend slid both out of their panes mid-join)
			# At a pitch or in depth the screen is not linear in the camera's y: blending the cameras let the fighter
			# leave the screen mid-blend (a pair 2,600 units apart in depth at 49 degrees: fighter 0 190 px below the
			# bottom while the split opened). Blend where he is on the screen instead: the camera that puts him at
			# the mix of his place in the shared view and his anchor, at the blended zoom.
			var f_i = _F[i]
			var ps: Vector2 = _proj(shared.x, shared.y, shared.z, _pitch_now, vw, vh, f_i.x, f_i.y + CamParams.CHEST, float(f_i.z) - fz_sh)
			var rest_i: Vector2 = _anchors[i]
			if bool(_cp_ok[i]):
				# (calm-panes: to where his half keeps him, not its ordinary resting place: when this blend let go, the picture jumped from one to the other)
				rest_i = _proj(_owns[i].x, _owns[i].y, _owns[i].z, _pp(i), vw, vh, f_i.x, f_i.y + CamParams.CHEST, float(f_i.z) - float(_fz[i]))
			elif join_own:
				rest_i = _join_rest(i, f_i, o.z)
			o = _cam_at(f_i.x, f_i.y + CamParams.CHEST, fz_i, o.z, Vector2(lerpf(ps.x, rest_i.x, 1.0 - w), lerpf(ps.y, rest_i.y, 1.0 - w_y)), _ng_tip[i])
			if _sv_hold:
				sv_pt = ps.lerp(rest_i if join_own else Vector2(_anchors[i]), 1.0 - w)
		# Whatever the blends do, the drawn zoom never changes faster than the comfort limit; the slam's door gets the
		# higher SLAM_ZOOM_RATE (it was exempt: 0.2 of a log unit in one tick, the largest jolt in the sweep's scan).
		if _oz_valid:
			var cap: float = (CamParams.SLAM_ZOOM_RATE if slam_now else CamParams.ZOOM_RATE_TRANS) * DT
			var cap_up: float = cap
			if merge_zoom_limit and not reduced_motion and _merging_now():
				cap_up = minf(cap, CamParams.READ_MZ if readable else CamParams.MZ_RATE)
			if _sw_ticks >= CamParams.SWING_SHOT_TICKS and _F[i].state == "launched":
				cap_up = 0.0   # no zoom in during a swing on a body in the air (camera.md section 2; Legal e12)
			var cap_dn: float = 0.0 if (_sw_tall and _sw_ticks > 0 and solo_kind == "") else cap   # tall land near: no pull out either
			cap_up = maxf(0.0, cap_up - maxf(0.0, d_push))   # (the push's share of this frame's change, see above)
			cap_dn = maxf(0.0, cap_dn - maxf(0.0, -d_push))
			_zpre[i] = o.z
			var z_held: float = exp(log(_oz[i]) + clampf(log(o.z) - log(_oz[i]), -cap_dn, cap_up))
			if sv_pt.x > -1.0e8 and absf(log(z_held) - log(o.z)) > 1.0e-6:
				# the struggle's join: the comfort cap holds the zoom narrower than the blend's, so aim for the zoom that is drawn with fighter i
				# on the same screen point (at the blend's zoom and aim he slid out of his pane for 6 ticks from 3,000 apart)
				var f_sv = _F[i]
				o = _cam_at(f_sv.x, f_sv.y + CamParams.CHEST, fz_i, z_held, sv_pt, _ng_tip[i])
			# The approach cap's other half: the lens (the focus depth plus the camera's distance to it) is the same whatever moves
			# it, so a zoom that comes in while the focus goes deeper is held when the lens would close on the face ahead faster
			# than DOLLY_NEAR_RATE of its distance a second (by at most 2% a tick: never a pop).
			if depth_dolly and dolly_near_cap and bool(_lens_ok[i]) and not _cut_now:
				var lens_prev_i: float = float(_lens_d[i])
				var d_held: float = CamParams.K_FACTOR * vh / maxf(z_held, 0.05)
				if lens_prev_i - (fzo_i + d_held) > 0.0:
					var dface_i: float = _face_ahead(S, o.x, lens_prev_i)
					var vmax_i: float = maxf(CamParams.DOLLY_NEAR_MIN, CamParams.DOLLY_NEAR_RATE * dface_i) * DT
					if lens_prev_i - (fzo_i + d_held) > vmax_i:
						var d_need: float = lens_prev_i - vmax_i - fzo_i
						if d_need > d_held:
							z_held = maxf(CamParams.K_FACTOR * vh / d_need, z_held * 0.98)
							dolly_near_caps += 1
			var z_mis: float = absf(log(z_held) - log(o.z))
			if (w <= 0.0 or (w < 0.5 and true)) and z_mis > 0.02 and _ov_kind == "":
				# The comfort limit held the drawn zoom back from the pane's own: aim the camera for the zoom that is drawn, so the
				# focus still lands on his anchor. (Aimed for the target zoom, a pane zooming out for a fighter at 12,000 units a
				# second put him 620 px off his anchor, 1.5 widths past the pane's edge, for the second the zoom took: seed 17.)
				# Taken in as the mismatch grows (2% to 15%), so a small hold is the old picture and nothing pops; and over the split's
				# opening's second half (smoothstep of 1 - w from 0.5 to 1). Taken only once fully open, a pane whose zoom was held
				# tight through the opening took it whole on the first full tick: 0.13 of the width (launch_shots_check, AI fight 1,
				# tick 3231, on s476). Over the whole opening, the opening's own pan carried the catch on into a top-power chase's stop.
				var aimed: Vector3 = _cp_at(i, z_held, fz_i) if bool(_cp_ok[i]) else _cam_from_focus(i, z_held, _anchors[i], fz_i)
				var k_aim: float = smoothstep(0.02, 0.15, z_mis) * (smoothstep(0.5, 1.0, 1.0 - w) if w > 0.0 else 1.0)
				o = Vector3(SimWrap.wrap(o.x + SimWrap.sdx(o.x, aimed.x) * k_aim), lerpf(o.y, aimed.y, k_aim), z_held)
			elif w >= 0.999 and z_mis > 0.02 and _ov_kind == "" and solo_kind == "" and keep_human:
				# The one view's half of it: the drawn zoom is narrower than the view it aimed for, so a pair flying apart faster than the
				# zoom may come out slides past both edges. Aim for the one human: his chest is kept KEEP_HUMAN_IN of the width inside
				# the frame at the drawn zoom, taken in as the mismatch grows (2% to 15%), so nothing pops. No human, or two: as before.
				var hs: int = _human_slot(S)
				if hs >= 0:
					var fh = _F[hs]
					var ph: Vector2 = _proj(o.x, o.y, z_held, _pp(i), vw, vh, fh.x, fh.y + CamParams.CHEST, float(fh.z) - fzo_i)   # where he's drawn: with his depth and the pitch
					var px: float = ph.x
					var m_in: float = CamParams.KEEP_HUMAN_IN * vw
					var ds_h: float = z_held * _depth_s_at(fh, fzo_i, z_held)
					var push: float = 0.0
					if px > vw - m_in:
						push = (px - (vw - m_in)) / ds_h
					elif px < m_in:
						push = (px - m_in) / ds_h
					# And up and down (GW1c's launchai: a lock broke with the one view close in, one fighter flew up and player one
					# dropped 6 to 15 px under the bottom of the frame for 16 ticks, at the drawn zoom, while the aimed view held him).
					# The picture's y rises with the camera's: a chest under the bottom margin lowers the camera.
					var push_y: float = 0.0
					if keep_human_v:
						var m_y: float = CamParams.KEEP_HUMAN_IN_Y * vh
						if ph.y > vh - m_y:
							push_y = -(ph.y - (vh - m_y)) / ds_h
						elif ph.y < m_y:
							push_y = (m_y - ph.y) / ds_h
					if push != 0.0 or push_y != 0.0:
						var k_h: float = smoothstep(0.02, 0.15, z_mis)
						o = Vector3(SimWrap.wrap(o.x + push * k_h), o.y + push_y * k_h, o.z)
						keep_human_ticks += 1
						if push_y != 0.0:
							keep_human_v_ticks += 1
			o.z = z_held
		_lens_d[i] = fzo_i + CamParams.K_FACTOR * vh / maxf(o.z, 0.05)
		_lens_ok[i] = true
		_outs[i] = o
		_oz[i] = o.z
	if _ov_kind != "":
		var oc: Vector3 = _overlay_cam(S)
		_outs[0] = oc
		_outs[1] = oc
		_fzo[0] = _ov_focus_z
		_fzo[1] = _ov_focus_z
		_oz[0] = oc.z
		_oz[1] = oc.z
	_oz_valid = true
	if _pk_mix > 0.0:
		_peak_outputs(S)
	if reveal_w > 0.0:
		_reveal_outputs(S)
	if launch_director:
		_zoom_ease()
	if ft_offset != Vector2.ZERO:
		_ft_outputs()
	var calm_now: bool = _poc_two() and (_poc_ok or (bool(_cp_ok[0]) and bool(_cp_ok[1])))
	if _cp_was != bool(_cp_ok[0]) and sep > 0.001:
		_mf_on = false   # (calm-panes: the panes' own camera changed hands: what the picture is off the new aim melts)
	_cp_was = bool(_cp_ok[0])
	if calm_now:
		_mass_follow(_cut_now)   # (calm-two: as with one player, the follower is the whole motion; the momentum keeps the place and speed it will go on from)
	elif not (_poc_on() and _poc_ok):
		_mf_on = false
		_mass_stage(_cut_now)   # before the travel budget: the budget keeps the last word on how far a picture moves in a tick (pile-on-calm: the follower is the picture's whole motion; the momentum on top of it let a seat off the picture)
	_lag_pane_keep(S)       # lag-in-pane: after the stages that trail him, before the budget
	_pan_cap(S)             # reduced-pan-cap: after lag-in-pane (it holds behind an aim that keeps each fighter on his side), before the budget
	_travel_budget(S)
	if throw_wide:
		_tw_own_tick(S)
		_tw_keep(S)


## reduced-pan-cap (the EP's lever after Rendering's m-runs note item 4): under Reduce flashing, while a fighter is launched, each pane's
## displayed travel a tick eases down to PAN_CAP_REDUCED; its step changes by at most PAN_CAP_ACC a tick, so the cap never jolts in or out,
## and when the launch is over the picture catches up the same way, no faster than its aim plus TRAVEL_CATCH and braking in time to land on
## it. It never cuts and never loses a fighter the aim keeps: where the held picture would bring him within PAN_CAP_SOFT of his picture's
## edge (the screen's, or the divider's as last drawn), the step grows by up to PAN_CAP_GIVE a tick toward what keeps him there, and at
## PAN_CAP_PAD it takes the least step that keeps him in. A cut, a cut-in's camera, the intro, the fold, a zip, a body's own shot and the
## slam's door and the peak launch's shot are left alone, as the travel budget leaves the others, and so are the split's opening and closing
## and the swing, which are moves of their own; when one of them takes a held picture, what the cap held back eases out over PAN_CAP_REL
## (its zoom over PAN_CAP_REL_Z), the pan no faster than its aim or the cap. A send sharper than PAN_CAP_LET it follows, its step growing as
## the aim's does.
func _pan_cap(S: SimState) -> void:
	pan_cap_gave_now = false
	var on: bool = reduced_pan_cap and flash_reduced
	var launched: bool = false   # (a fighter of the pair launched)
	for f in _F.slice(0, 2):
		launched = launched or f.state == "launched"
	var free_cam: bool = _cut_now or _ov_kind != "" or intro_active or fold_active or _lg_slot >= 0 or _lg_rel or solo_kind != "" or (_slam_slot >= 0 and e > 0.0) or _pk_mix > 0.0 or (sep > 0.001 and sep < 0.999) or swing_t >= 0.0   # (the peak launch's own shot, the split's opening and closing, the swing)
	for i in range(2):
		var tgt: Vector3 = _outs[i]
		if not _pc_valid or _cut_now or not _pane_shown(i):
			_pc_step[i] = _travel(_pc_prev[i], tgt) if (_pc_valid and not _cut_now) else 0.0
			_pc_prev[i] = tgt
			_pc_tgt[i] = tgt
			_pc_behind[i] = false
			_pc_rel[i] = 0.0
			_pc_relz[i] = 0.0
			_pc_m[i] = _pc_step[i]
			continue
		var pd: Vector3 = _pc_prev[i]
		var m_was: float = float(_pc_m[i])
		_pc_m[i] = _travel(_pc_tgt[i], tgt)   # (the aim's own motion this tick)
		if not on or free_cam or not (launched or bool(_pc_behind[i])):
			# not holding: the picture is its aim, plus what the cap still held back when it let go, easing out
			if bool(_pc_behind[i]):
				var ta: Vector3 = _pc_tgt[i]
				_pc_off[i] = Vector3(SimWrap.sdx(ta.x, pd.x), pd.y - ta.y, log(pd.z) - log(ta.z))   # (as far from the aim as it was last tick)
				_pc_rel[i] = 1.0
				_pc_relz[i] = 1.0
			var out: Vector3 = tgt
			if float(_pc_rel[i]) > 0.0 or float(_pc_relz[i]) > 0.0:
				# the pan no faster than the aim itself plus TRAVEL_CATCH, or the cap, and its step changing no more than the aim's own does
				# (or PAN_CAP_ACC while the aim is steady): while the aim moves fast or jolts, the rest goes slower, the zoom at the same pace
				var r0: float = float(_pc_rel[i])
				var z0: float = float(_pc_relz[i])
				var m_now: float = float(_pc_m[i])
				var lim_s: float = maxf(m_now + CamParams.TRAVEL_CATCH, CamParams.PAN_CAP_REDUCED)
				var lim_j: float = maxf(absf(m_now - m_was), CamParams.PAN_CAP_ACC)
				var s_ok: float = 0.0
				for s_try in [1.0, 0.75, 0.5, 0.3, 0.15]:
					var st: float = _travel(pd, _pc_rel_at(i, tgt, maxf(0.0, r0 - s_try * DT / CamParams.PAN_CAP_REL), maxf(0.0, z0 - s_try * DT / CamParams.PAN_CAP_REL_Z)))
					if st <= lim_s and absf(st - float(_pc_step[i])) <= lim_j:
						s_ok = s_try
						break
				_pc_rel[i] = maxf(0.0, r0 - s_ok * DT / CamParams.PAN_CAP_REL)
				_pc_relz[i] = maxf(0.0, z0 - s_ok * DT / CamParams.PAN_CAP_REL_Z)
				out = _pc_rel_at(i, tgt, float(_pc_rel[i]))
				# never lost here either: the least move that keeps the fighters the aim keeps (as the hold's last resort), and the rest
				# eases out from there
				var need_r: Array = _pc_need(S, i, tgt)
				if not _pc_safe(S, i, out, need_r) and _pc_safe(S, i, tgt, need_r):
					out = _pc_rescue(S, i, pd, out, tgt, 0.0, need_r)
					_pc_off[i] = Vector3(SimWrap.sdx(tgt.x, out.x), out.y - tgt.y, log(out.z) - log(tgt.z))
					_pc_rel[i] = 1.0
					_pc_relz[i] = 1.0
					pan_cap_gave += 1
					pan_cap_gave_now = true
			_pc_step[i] = _travel(pd, out)
			_pc_prev[i] = out
			_pc_tgt[i] = tgt
			_pc_behind[i] = false
			_outs[i] = out
			continue
		_pc_rel[i] = 0.0
		_pc_relz[i] = 0.0   # (holding again: it carries on from the picture as drawn)
		var t: float = _travel(pd, tgt)
		var lim: Vector3 = tgt
		if launched or bool(_pc_behind[i]):
			var prev_s: float = float(_pc_step[i])
			var m: float = float(_pc_m[i])   # the aim's own motion this tick
			var fast: bool = m > CamParams.PAN_CAP_LET   # (a sharper send than the cap holds: followed, its step growing as fast as the aim's does)
			var grow: float = maxf(CamParams.PAN_CAP_JERK, m - m_was) if fast else CamParams.PAN_CAP_ACC
			var allow: float = minf(prev_s + grow, m + sqrt(2.0 * CamParams.PAN_CAP_ACC * maxf(t - m, 0.0)))   # grow slowly; brake in time to land on the aim
			allow = minf(allow, (m + CamParams.TRAVEL_CATCH) if (fast or not launched) else maxf(CamParams.PAN_CAP_REDUCED, prev_s - CamParams.PAN_CAP_ACC))   # down to the cap, eased; catching up, no faster than the aim plus TRAVEL_CATCH
			# While the aim brakes it catches up nothing: its step is at most the aim's own, and what it is behind waits until the brake is over. Caught up
			# in the brake, its step stopped harder than the rig's own did when the aim stopped (a top-power send, tick 81: 0.107 against 0.104, on 4d920283).
			var braking: bool = m < m_was
			if braking:
				allow = minf(allow, maxf(m, CamParams.PAN_CAP_REDUCED))
			if t > allow and t > 1.0e-6:
				var nd: Array = _pc_need(S, i, tgt)   # (the fighters the aim itself has in his picture)
				var need: Array = nd[0]
				var k: float = _pc_k(pd, tgt, allow / t, allow)
				lim = _pc_at(pd, tgt, k)
				# giving way, eased: toward the step that keeps them PAN_CAP_SOFT inside and leaves the picture no more than PAN_CAP_LAG
				# short of its aim, growing by at most PAN_CAP_GIVE a tick
				var k_want: float = k
				if not _pc_keeps(S, i, lim, need, CamParams.PAN_CAP_SOFT):
					k_want = _pc_least(S, i, pd, tgt, k, need, CamParams.PAN_CAP_SOFT)
				if _travel(lim, tgt) > CamParams.PAN_CAP_LAG:
					var lo: float = k
					var hi: float = 1.0
					for _n in range(12):
						var mid: float = 0.5 * (lo + hi)
						if _travel(_pc_at(pd, tgt, mid), tgt) <= CamParams.PAN_CAP_LAG:
							hi = mid
						else:
							lo = mid
					k_want = maxf(k_want, hi)
				if k_want > k:
					var give: float = minf(_travel(pd, _pc_at(pd, tgt, k_want)), allow if braking else maxf(allow, prev_s) + CamParams.PAN_CAP_GIVE)   # (none in a brake: the last resort below still keeps them)
					if give > allow:
						k = _pc_k(pd, tgt, give / t, give)
						lim = _pc_at(pd, tgt, k)
						pan_cap_gave += 1
						pan_cap_gave_now = true
				if not _pc_safe(S, i, lim, nd):
					lim = _pc_rescue(S, i, pd, lim, tgt, k, nd)   # the last resort: never lost
					pan_cap_gave += 1
					pan_cap_gave_now = true
				if _travel(lim, tgt) > 1.0e-6:
					pan_cap_ticks += 1
		_pc_behind[i] = _travel(lim, tgt) > 0.0005
		_pc_step[i] = _travel(pd, lim)
		_pc_prev[i] = lim
		_pc_tgt[i] = tgt
		_outs[i] = lim   # (the rig's own zoom state, _oz, stays its aim's: the cap only draws behind it, so letting go leaves no lag in the aim)
	_pc_valid = true


## The last resort: the least move from the held picture `lim` that keeps them (`_pc_safe`), along the way to the aim, or in its height and
## zoom only, or across only, whichever travels least from `pd` (a fighter at his aim's own edge in height doesn't jump the picture across).
func _pc_rescue(S: SimState, i: int, pd: Vector3, lim: Vector3, tgt: Vector3, k: float, nd: Array) -> Vector3:
	var best: Vector3 = _pc_at(pd, tgt, maxf(_pc_least(S, i, pd, tgt, k, nd[0], CamParams.PAN_CAP_PAD), _pc_least(S, i, pd, tgt, k, nd[1], 0.0)))
	var best_t: float = _travel(pd, best) if _pc_safe(S, i, best, nd) else INF
	for axis in [0, 1]:   # 0: height and zoom only; 1: across only
		var far: Vector3 = Vector3(lim.x, tgt.y, tgt.z) if axis == 0 else Vector3(tgt.x, lim.y, lim.z)
		if not _pc_safe(S, i, far, nd):
			continue
		var lo: float = 0.0
		var hi: float = 1.0
		for _n in range(12):
			var mid: float = 0.5 * (lo + hi)
			if _pc_safe(S, i, _pc_at(lim, far, mid), nd):
				hi = mid
			else:
				lo = mid
		var c: Vector3 = _pc_at(lim, far, hi)
		if _travel(pd, c) < best_t:
			best = c
			best_t = _travel(pd, c)
	return best


## The aim plus what the cap held back when it let go, at `rel` of its pan left and `relz` of its zoom (_pc_relz when not given; eased).
func _pc_rel_at(i: int, tgt: Vector3, rel: float, relz: float = -1.0) -> Vector3:
	var k: float = smoothstep(0.0, 1.0, rel)
	var o: Vector3 = Vector3(_pc_off[i].x * k, _pc_off[i].y * k, _pc_off[i].z * smoothstep(0.0, 1.0, float(_pc_relz[i]) if relz < 0.0 else relz))
	return Vector3(SimWrap.wrap(tgt.x + o.x), tgt.y + o.y, tgt.z * exp(o.z))


## The camera k of the way from a to b, in x, y and ln z.
func _pc_at(a: Vector3, b: Vector3, k: float) -> Vector3:
	return Vector3(SimWrap.wrap(a.x + SimWrap.sdx(a.x, b.x) * k), a.y + (b.y - a.y) * k, exp(log(a.z) + (log(b.z) - log(a.z)) * k))


## The share of the way from a to b that travels `allow` (the position term is taken at the moving zoom: three passes, as the budget's).
func _pc_k(a: Vector3, b: Vector3, k0: float, allow: float) -> float:
	var k: float = k0
	for _pass in range(3):
		var tl: float = _travel(a, _pc_at(a, b, k))
		if tl <= 0.00001:
			break
		k *= allow / tl
	return clampf(k, 0.0, 1.0)


## Whether fighter fi has his chest `pad` (of the width and the height) inside pane i's picture from camera c: in one view, on the screen;
## in a split, only the pane's own fighter counts, on the screen and on his side of the divider as last drawn.
func _pc_in(S: SimState, i: int, c: Vector3, fi: int, pad: float) -> bool:
	var split: bool = sep >= 0.5 and _cur != null and bool(_cur.active[0]) and bool(_cur.active[1])
	if split and fi != i:
		return false
	var mx: float = pad * vw
	var my: float = pad * vh
	var f = _F[fi]
	var p: Vector2 = _proj(c.x, c.y, c.z * _punch_mult(), _pp(i), vw, vh, f.x, f.y + CamParams.CHEST, float(f.z) - float(_fzo[i]))   # (as the frame draws it: with the punch)
	if p.x < mx or p.x > vw - mx or p.y < my or p.y > vh - my:
		return false
	if split:
		var side: float = (p - _cur.c).dot(_cur.n)
		if (i == 0 and side > -mx) or (i == 1 and side < mx):
			return false
	return true


## Which fighters pane i's aim has PAN_CAP_PAD inside its picture, and which it has in it at all: [those, these].
func _pc_need(S: SimState, i: int, tgt: Vector3) -> Array:
	return [[_pc_in(S, i, tgt, 0, CamParams.PAN_CAP_PAD), _pc_in(S, i, tgt, 1, CamParams.PAN_CAP_PAD)], [_pc_in(S, i, tgt, 0, 0.0), _pc_in(S, i, tgt, 1, 0.0)]]


## Whether camera c keeps them so: the first PAN_CAP_PAD inside, the others in.
func _pc_safe(S: SimState, i: int, c: Vector3, nd: Array) -> bool:
	return _pc_keeps(S, i, c, nd[0], CamParams.PAN_CAP_PAD) and _pc_keeps(S, i, c, nd[1], 0.0)


## Whether camera c keeps each fighter in `need` `pad` inside pane i's picture.
func _pc_keeps(S: SimState, i: int, c: Vector3, need: Array, pad: float) -> bool:
	for fi in range(2):
		if bool(need[fi]) and not _pc_in(S, i, c, fi, pad):
			return false
	return true


## The least share of the way from a to b, from k up, that keeps the fighters in `need` `pad` inside (1 when even b doesn't).
func _pc_least(S: SimState, i: int, a: Vector3, b: Vector3, k: float, need: Array, pad: float) -> float:
	if not _pc_keeps(S, i, b, need, pad):
		return 1.0
	var lo: float = k
	var hi: float = 1.0
	for _n in range(12):
		var mid: float = 0.5 * (lo + hi)
		if _pc_keeps(S, i, _pc_at(a, b, mid), need, pad):
			hi = mid
		else:
			lo = mid
	return hi



## The pane's displayed travel in a tick, in widths of the screen: the camera's step at the new zoom, in x and y together, and
## half of the zoom's change (the scenery at the screen's edge moves by that much when the picture scales about its centre).
func _travel(a: Vector3, b: Vector3) -> float:
	var dx: float = SimWrap.sdx(a.x, b.x)
	var dy: float = b.y - a.y
	return sqrt(dx * dx + dy * dy) * b.z / maxf(vw, 1.0) + 0.5 * absf(log(maxf(b.z, 0.0001) / maxf(a.z, 0.0001)))


## Whether a fighter this pane is for would be outside its picture, less a pad of TRAVEL_PAD of the width, in camera `cam`: the
## pane's own half in a split (the anchor's distance to the nearer side of the screen), the whole screen in one view.
func _subject_leaving(S: SimState, i: int, cam: Vector3) -> bool:
	var subj: Array = []
	if sep < 0.5 or (e > 0.5 and e_slot == i):
		subj = [0, 1] if (sep < 0.5 and solo_slot < 0) else ([solo_slot] if solo_slot >= 0 else [i])
	else:
		subj = [i]
	var pad: float = CamParams.TRAVEL_PAD * vw
	var split_w: float = _smootherstep(sep) * (1.0 - clampf(e, 0.0, 1.0))
	var a: Vector2 = _anchors[i]
	var half: float = lerpf(0.5 * vw, minf(a.x, vw - a.x), split_w)
	var cx: float = lerpf(0.5 * vw, a.x, split_w)
	for k in subj:
		var f = _F[int(k)]
		var ps: Vector2 = _proj(cam.x, cam.y, cam.z, _pp(i), vw, vh, f.x, f.y + CamParams.CHEST, float(f.z) - float(_fzo[i]))
		if absf(ps.x - cx) > half - pad or ps.y < pad or ps.y > vh - pad:
			return true
	return false


## Where pane i's own fighter's point rush ends (a rush with no fighter target, still running), or NAN when there is none.
## Only in a split, where the pane is his alone.
func _point_rush_end(S: SimState, i: int) -> Vector2:
	if sep < 0.999 or solo_kind != "":
		return Vector2(NAN, NAN)
	var rp = _F[i].rush
	if rp == null or rp.tgt != null or float(rp.end) <= S.T:
		return Vector2(NAN, NAN)
	return Vector2(SimWrap.wrap(rp.px), rp.py)


## The beam trial's switch (interrupts.json beamPlays.space.enabled; Encounter's docs/director/pending/beam-trial): off when the data has no such block.
func _beam_trial_on() -> bool:
	var sp = DirBeamPlay.data().get("space", {})
	return sp is Dictionary and bool(sp.get("enabled", false))


func _pane_shown(i: int) -> bool:
	if i == 0:
		return not (sep > 0.001 and e >= 0.999 and sliver <= 0.0 and e_slot == 1)
	return sep > 0.001 and not (e >= 0.999 and sliver <= 0.0 and e_slot == 0)


## The rule: whatever moves a pane's picture (a follow, a pan, a zoom, a re-frame, a pane opening or closing, a rush's
## follow), the displayed camera never moves it by more than TRAVEL_MAX of the screen's width in a tick (TRAVEL_MAX_REDUCED under
## reduced flashing or motion). The check counts a change when a quarter of a window of pixels turns by a tenth of the
## luminance within a second, and a picture that sweeps at 0.1 of its width a tick does that on every tick it sweeps;
## scenery at 0.045 does not, in the clips measured. Where the limited camera would put a subject outside his picture the
## budget's camera is left to bring him back (the HUD's edge arrow points at him), and the pane cuts to the target, with the
## cut dip asking the register, only when he has been gone for TRAVEL_WAIT, or at once when a layout change is opening a pane
## for him; at most once in TRAVEL_COOL. A cut costs a flash, a subject off the screen none (measured: a cut added a pair of
## 25,000 to 50,000-pixel changes to a clip that passed). A cut, a pane that is hidden, a first frame, a cut-in's camera, a
## composed intro, the fold and a zip are not limited.
func _travel_budget(S: SimState) -> void:
	if not travel_budget:
		for i in range(2):
			_od[i] = _outs[i]
			_od_shown[i] = _pane_shown(i)
			_tgt_prev[i] = _outs[i]
			_scr[i] = 0.0 if not _od_valid else absf(SimWrap.sdx(float(_od_before[i].x), float(_outs[i].x))) * float(_outs[i].z) * 1024.0 / maxf(vw, 1.0)
			_od_before[i] = _outs[i]
		_od_valid = true
		return
	var b: float = CamParams.TRAVEL_MAX_REDUCED if (reduced_motion or flash_reduced) else CamParams.TRAVEL_MAX
	if _tw_t >= 0.0 or _tw_slot >= 0:
		b = CamParams.TRAVEL_MAX   # (throw-wide, in both flash settings: at the lower one the zoom took most of it, and the picture came after him too late)
	var pm: float = _punch_mult()   # drawn after the filters (a 6-tick punch would be smoothed away), so it is in the picture: and in the budget
	for i in range(2):
		var o: Vector3 = _outs[i]
		var tgt: Vector3 = Vector3(o.x, o.y, o.z * pm)
		var tgt_full: Vector3 = tgt
		var shown: bool = _pane_shown(i)
		var t_t: float = _travel(_tgt_prev[i], tgt) if _od_valid else 0.0
		_od_before[i] = _od[i]
		# Not limited: a first frame, a pane that was hidden, a cut, a cut-in's own camera, a composed intro (authored shots, not
		# in the required clips), the fold's wide shot (a relocation across the planet) and a zip (the camera holds a frame box
		# there: what moves is the zipper, and its flash is the register's `zip_break`).
		if not (_od_valid and shown and bool(_od_shown[i]) and not _cut_now and _ov_kind == "" and not intro_active and not fold_active and _lg_slot < 0 and not _lg_rel):
			_od[i] = tgt
		else:
			var pd: Vector3 = _od[i]
			# The drawn zoom also keeps the comfort rate when it catches up with a target it was held back from.
			var zc_cap: float = (CamParams.SLAM_ZOOM_RATE if _slam_slot >= 0 and e > 0.0 else (CamParams.ZOOM_RATE_TRANS if sep < 0.5 else maxf(_zr_now, float(_zr_pane[i])))) * DT
			var dlz: float = clampf(log(tgt.z) - log(pd.z), -zc_cap, zc_cap)
			tgt = Vector3(tgt.x, tgt.y, exp(log(pd.z) + dlz))
			var t: float = _travel(pd, tgt)
			# Catching up with a target that has slowed or stopped goes no faster than TRAVEL_CATCH more than the target moves
			# (a pop on a fighter who has stopped is the camera's, however smooth: the calm-step check's 0.02).
			var b_now: float = minf(b, t_t + CamParams.TRAVEL_CATCH)
			if t > b_now:
				# The step scales together in x, y and ln z; the position term is taken at the limited zoom, so the factor is
				# found in three passes (the second-order error of one is 2 to 3% of the budget at a zoom that is moving).
				var k: float = b_now / t
				var lim: Vector3 = pd
				for _pass in range(3):
					lim = Vector3(SimWrap.wrap(pd.x + SimWrap.sdx(pd.x, tgt.x) * k), pd.y + (tgt.y - pd.y) * k, exp(log(pd.z) + (log(tgt.z) - log(pd.z)) * k))
					var tl: float = _travel(pd, lim)
					if tl <= 0.00001:
						break
					k *= b_now / tl
				lim = Vector3(SimWrap.wrap(pd.x + SimWrap.sdx(pd.x, tgt.x) * k), pd.y + (tgt.y - pd.y) * k, exp(log(pd.z) + (log(tgt.z) - log(pd.z)) * k))
				# A cut and its dip are one flash, and measured it costs one (a pair of changes of 25,000 to 50,000 pixels), where a
				# subject who is off the screen costs none: so the pane waits for the budget's camera to bring him back, and cuts
				# only when he has been gone for TRAVEL_WAIT, or at once when a layout change is opening a pane for him (its
				# target settles, and he is the reason for it). The HUD's edge arrow points at him meanwhile.
				var leaving: bool = _subject_leaving(S, i, Vector3(lim.x, lim.y, lim.z))
				_tb_lost[i] = float(_tb_lost[i]) + DT if leaving else 0.0
				var morphing: bool = sep > 0.001 and sep < 0.999
				var cool: float = CamParams.TRAVEL_COOL_MORPH if morphing else CamParams.TRAVEL_COOL
				var due: bool = leaving and time - float(_tb_cut_t[i]) >= cool and (morphing or float(_tb_lost[i]) >= CamParams.TRAVEL_WAIT)
				if due and _cut_gate("travel_safety", _pane_area(i)) == "cut":   # refused: the budget keeps holding the picture back, and asks again when there's room
					_mark_cut("travel_safety", true)
					_cut_dip()
					_tb_cut_t[i] = time
					travel_cuts += 1
					_od[i] = tgt_full
					var pr: Vector2 = _point_rush_end(S, i)
					if pr.x == pr.x:
						# He's on a point rush (a beam's rise): the cut goes where it ends and the pin holds the pane there, or he
						# leaves again at once and TRAVEL_COOL holds the next cut for a second.
						var ox: float = SimWrap.sdx(float(_fx[i]), pr.x)
						var oy: float = pr.y + CamParams.CHEST - float(_fy[i])
						_od[i] = Vector3(SimWrap.wrap(tgt_full.x + ox), tgt_full.y + oy, tgt_full.z)
						_outs[i] = Vector3(_od[i].x, _od[i].y, tgt_full.z / pm)
						_rush_pin[i] = true
						_pin_point[i] = true
				else:
					_od[i] = lim
					_outs[i] = Vector3(lim.x, lim.y, lim.z / pm)
					_oz[i] = lim.z / pm
					travel_limited += 1
			else:
				_tb_lost[i] = 0.0
				_od[i] = tgt
				_outs[i] = Vector3(tgt.x, tgt.y, tgt.z / pm)
				_oz[i] = tgt.z / pm
		_scr[i] = 0.0 if (_cut_now or not _od_valid or not bool(_od_shown[i])) else absf(SimWrap.sdx(float(_od_before[i].x), float(_od[i].x))) * float(_od[i].z) * 1024.0 / maxf(vw, 1.0)
		_od_shown[i] = shown
		_tgt_prev[i] = tgt_full
	_od_valid = true


static func _smootherstep(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return t * t * t * (t * (t * 6.0 - 15.0) + 10.0)


# ---------------------------------------------------------------------------------------------------- frame

func _mode_name() -> String:
	if fold_active or _ov_kind != "":
		return "solo"
	if _slam_slot >= 0:
		return "slam"
	if swing_t >= 0.0:
		return "swing"
	if solo_kind != "" or (e > 0.001 and sep > 0.001):
		return "solo"
	if sep >= 0.999:
		return "split"
	if sep <= 0.001:
		return "merged"
	return "opening" if split_wanted else "closing"


## The other fighter coming at fighter i, for the HUD's edge marker (the marker is UI's; this is what it says). `aimed`: a
## rush is on at him, and `eta` is its exact time to arrive (the rush's end); otherwise the other fighter is closing fast
## (the smoothed separation rate over INCOMING_MIN_CLOSING) and `eta` is the distance to contact over that rate. `active`
## when aimed, or closing fast and off the pane (not `shown`). `side` is +1 when he is to the right in the world,
## `screen_dir` the unit vector on the screen from the fighter to him (he may be far off it).
func _incoming_for(S: SimState, i: int, f: SplitFrame) -> Dictionary:
	var me = _F[i]
	var other = _F[1 - i]
	var d: float = SimWrap.sdx(me.x, other.x)
	var dist: float = sqrt(d * d + pow(other.y - me.y, 2.0))
	var r = other.rush
	var aimed: bool = r != null and _rt(r) == me
	# A lunge's wind-up (he stands still, no rush yet): the countdown starts at the cue, not when he moves.
	var winding: bool = not aimed and r == null and S.T < _lg_strike and ((_lg_slot == 1 - i and _lg_tgt == i) or (_wd_slot == 1 - i and _wd_tgt == i and time <= _wd_until))
	var closing: float = maxf(0.0, -_sep_rate)
	var eta: float = -1.0
	if aimed:
		eta = maxf(0.0, r.end - S.T)
		closing = maxf(closing, maxf(0.0, dist - 150.0) / maxf(eta, DT))
	elif winding:
		aimed = true
		eta = maxf(0.0, _lg_strike - S.T)
	elif closing >= CamParams.INCOMING_MIN_CLOSING:
		eta = maxf(0.0, dist - 150.0) / closing
	var pi: int = i if f.shows(i) else 0   # in one view the screen is pane 0
	var pos: Vector2 = f.screen_pos(pi, other.x, other.y + CamParams.CHEST, float(other.z))
	var shown: bool = pos.x >= 0.0 and pos.x <= vw and pos.y >= 0.0 and pos.y <= vh and f.shows(pi)
	if shown and bool(f.active[0]) and bool(f.active[1]):
		var w1: float = f.weight1(pos)
		shown = (w1 >= 0.5) if pi == 1 else (w1 < 0.5)
	var mine: Vector2 = f.screen_pos(pi, me.x, me.y + CamParams.CHEST, float(me.z))
	var dir: Vector2 = (pos - mine).normalized() if (pos - mine).length() > 1.0 else Vector2(1.0 if d >= 0.0 else -1.0, 0.0)
	# `lost`: the rival is in neither pane (Orb, 2026-10-16: a launched rival flew off the picture and nothing said where he was). The read is active
	# then whether or not he is closing: a rival who flies away, lands far off and gets up is still somewhere the player cannot see.
	var seen: bool
	if lean_step:
		seen = f.sees(0, other.x, other.y, float(other.z)) or f.sees(1, other.x, other.y, float(other.z))
	else:
		seen = bool(f.hud_anchor(0, other.x, other.y, float(other.z))["visible"]) or bool(f.hud_anchor(1, other.x, other.y, float(other.z))["visible"])
	var lost: bool = not seen
	return {"active": (eta >= 0.0 and (aimed or not shown)) or lost, "aimed": aimed, "eta": eta, "dist_u": dist, "dist_bh": dist / CamParams.BODY_H,
		"closing": closing, "side": 1 if d >= 0.0 else -1, "shown": shown, "lost": lost, "screen_dir": dir}


## The pane's picture's boxes the foreground must open for the action (section 2.1 of docs/camera/city-in-depth.md), as one
## rectangle in pane pixels plus the top of the action in world units. Empty size when the pane is not shown.
func _clear_demand(S: SimState, f: SplitFrame, i: int, region: Rect2) -> Dictionary:
	var subj: Array = [0, 1] if (f.sep < 0.5 and solo_slot < 0) else ([solo_slot] if solo_slot >= 0 else [i])
	var n_base: int = subj.size()
	if (many_framing or _horde) and _F.size() > 2 and solo_slot < 0:
		# the bodies in the framing set are acted on too (one versus many): the shared view's set, or the pane's assigned bodies
		for mk in range(2, mini(_F.size(), _many_w.size())):
			var wk: float = float(_many_w[mk]) if f.sep < 0.5 else float(_many_pw[i][mk])
			if wk >= 0.5:
				subj.append(mk)
	var box: Rect2 = Rect2()
	var have: bool = false
	var y_top: float = -1.0e9
	var h_ref: float = 0.0
	var pts: Array = []
	for k in subj:
		var fk = _F[int(k)]
		var pos: Vector2 = f.screen_pos(i, fk.x, fk.y + CamParams.CHEST, float(fk.z))
		var h: float = maxf(f.apparent_height(i, fk.x, fk.y, float(fk.z)), 8.0)
		h_ref = maxf(h_ref, h)
		pts.append([pos, h])
		# where he is going on the screen: his step this tick (camera and body together), a few ticks ahead
		var kk: int = int(k)
		if bool(_cl_pc_ok[i]) and _cl_pc_slot[i] == kk:
			var vstep: Vector2 = pos - Vector2(_cl_pc[i])
			if vstep.length() < 0.5 * vw:
				pts.append([pos + vstep * CamParams.CLEAR_LEAD_TICKS, h])
		if n_base == 1 or kk == 0:
			_cl_pc[i] = pos
			_cl_pc_slot[i] = kk
			_cl_pc_ok[i] = true
		y_top = maxf(y_top, fk.y + 1.2 * CamParams.BODY_H)
		if fk.state == "launched":
			for tt in [0.25, 0.5]:
				var lx: float = SimWrap.wrap(fk.x + float(fk.vx) * float(tt))
				var ly: float = fk.y + float(fk.vy) * float(tt)
				pts.append([f.screen_pos(i, lx, ly + CamParams.CHEST, float(fk.z)), h])
				y_top = maxf(y_top, ly + 1.2 * CamParams.BODY_H)
	# the strip between the fighters: in one view the two chests; in a split, his own toward the rival, to the pane's edge
	if n_base == 2:
		pass   # both boxes are in pts; the bounding rectangle spans the gap
	elif n_base == 1 and f.sep >= 0.5:
		var rv = _F[1 - i]
		var rp: Vector2 = f.screen_pos(i, rv.x, rv.y + CamParams.CHEST, float(rv.z))
		var own: Vector2 = pts[0][0]
		var d: Vector2 = rp - own
		var maxlen: float = CamParams.CLEAR_ROOM * region.size.x
		if d.length() > maxlen:
			d = d.normalized() * maxlen
		pts.append([own + d, float(pts[0][1])])
	# beams in flight: the polyline's two ends (a beam is straight)
	for b in S.beams:
		var bx0: float = float(b.ox)
		var by0: float = float(b.oy)
		var bx1: float = SimWrap.wrap(bx0 + float(b.ux) * float(b.len))
		var by1: float = by0 + float(b.uy) * float(b.len)
		pts.append([f.screen_pos(i, bx0, by0, float(b.oz)), h_ref])
		pts.append([f.screen_pos(i, bx1, by1, float(b.oz) + float(b.zs) * float(b.len)), h_ref])
		y_top = maxf(y_top, maxf(by0, by1))
	# a zip's frame box
	if _lg_slot >= 0 or _lg_rel:
		var cx: float = _lg_mid + float(_lg_f[0])
		var hw: float = 0.5 * float(_lg_f[1])
		var cy: float = float(_lg_f[2])
		var hh: float = 0.5 * float(_lg_f[3])
		for sx in [-1.0, 1.0]:
			for sy in [-1.0, 1.0]:
				pts.append([f.screen_pos(i, SimWrap.wrap(cx + sx * hw), cy + sy * hh, 0.0), h_ref])
		y_top = maxf(y_top, cy + hh)
	for pe in pts:
		var c: Vector2 = pe[0]
		var hp: float = float(pe[1])
		var half: Vector2 = Vector2(0.3 * hp, 0.5 * hp) + Vector2.ONE * (CamParams.CLEAR_PAD * hp)
		var r: Rect2 = Rect2(c - half, half * 2.0)
		box = r if not have else box.merge(r)
		have = true
	return {"box": box, "have": have, "y_top": y_top, "h": h_ref}


func _make_clear(S: SimState, f: SplitFrame, i: int, two_up: bool) -> Dictionary:
	var shown: bool = bool(f.active[i])
	if not shown:
		_cl_have[i] = false
		_cl_shown_prev[i] = false
		_cl_hold[i] = 0.0
		_cl_sigma[i] = 0.0
		return {}
	# the pane's own room on the screen: the part of the screen on its side of the divider (and the blend across the
	# feather), as a box; the whole screen in one view
	var split_w: float = _smootherstep(sep) * (1.0 - clampf(e, 0.0, 1.0)) if two_up else 0.0
	var region: Rect2 = Rect2(Vector2.ZERO, Vector2(vw, vh))
	if split_w > 0.0 and bool(f.active[0]) and bool(f.active[1]):
		var side: float = 1.0 if i == 1 else -1.0
		var pts: Array = [Vector2(0.0, 0.0), Vector2(vw, 0.0), Vector2(vw, vh), Vector2(0.0, vh)]
		var kept: Array = []
		for k in range(4):
			var p0: Vector2 = pts[k]
			var p1: Vector2 = pts[(k + 1) % 4]
			var d0: float = side * (p0 - f.c).dot(f.n) + f.feather
			var d1: float = side * (p1 - f.c).dot(f.n) + f.feather
			if d0 >= 0.0:
				kept.append(p0)
			if (d0 >= 0.0) != (d1 >= 0.0):
				kept.append(p0.lerp(p1, d0 / (d0 - d1)))
		if kept.size() >= 3:
			var lo: Vector2 = kept[0]
			var hi: Vector2 = kept[0]
			for q in kept:
				lo = Vector2(minf(lo.x, q.x), minf(lo.y, q.y))
				hi = Vector2(maxf(hi.x, q.x), maxf(hi.y, q.y))
			region = Rect2(lo, hi - lo)
	var dm: Dictionary = _clear_demand(S, f, i, region)
	var target: Rect2 = Rect2()
	var hole_r: float = float(f.cutaway[i].get("radius_px", 0.0))
	if bool(dm["have"]):
		target = dm["box"]
	# the floor: today's hole round each subject (the rectangle is never smaller)
	if hole_r > 0.0:
		var fl: Vector2 = f.screen_pos(i, _F[i].x, _F[i].y + CamParams.CHEST, float(_F[i].z))
		var fr: Rect2 = Rect2(fl - Vector2.ONE * hole_r, Vector2.ONE * hole_r * 2.0)
		target = fr if target.size == Vector2.ZERO else target.merge(fr)
	# the lead: toward where the action goes, by its speed times CLEAR_LEAD, at most CLEAR_LEAD_MAX of the width
	if _cl_have[i] and target.size != Vector2.ZERO:
		var drift: float = (target.get_center().x - _cl_rect[i].get_center().x) if _cl_rect[i].size != Vector2.ZERO else 0.0
		var lead: float = clampf(drift * CamParams.CLEAR_LEAD * 60.0, -CamParams.CLEAR_LEAD_MAX * region.size.x, CamParams.CLEAR_LEAD_MAX * region.size.x)
		if lead > 0.0:
			target.size.x += lead
		else:
			target.position.x += lead
			target.size.x -= lead
	target = target.intersection(region) if target.size != Vector2.ZERO else target
	var jump: bool = _cut_now or not _cl_have[i] or not bool(_cl_shown_prev[i]) or _cl_rect[i].size == Vector2.ZERO
	var r_now: Rect2 = _cl_rect[i]
	var grew: bool = false
	if jump or target.size == Vector2.ZERO:
		r_now = target
		_cl_hold[i] = 0.0 if jump else float(_cl_hold[i])
		grew = jump
	else:
		# the rectangle may grow by its pane's own growth too (the divider sweeping over the picture while the panes open),
		# never by more than CLEAR_GROW of the screen's width in a tick
		var reg_p: Rect2 = _cl_reg[i] if _cl_reg[i].size != Vector2.ZERO else region
		var g_cap: float = CamParams.CLEAR_GROW * vw
		var g: float = CamParams.CLEAR_GROW * region.size.x
		var g_l: float = minf(g_cap, g + maxf(0.0, reg_p.position.x - region.position.x))
		var g_r: float = minf(g_cap, g + maxf(0.0, region.end.x - reg_p.end.x))
		var sh: float = CamParams.CLEAR_SHRINK * region.size.x
		var can_shrink: bool = float(_cl_hold[i]) >= CamParams.CLEAR_HOLD
		var x0: float = r_now.position.x
		var x1: float = r_now.end.x
		var y0: float = r_now.position.y
		var y1: float = r_now.end.y
		var t0: float = target.position.x
		var t1: float = target.end.x
		var u0: float = target.position.y
		var u1: float = target.end.y
		if t0 < x0:
			x0 = maxf(t0, x0 - g_l)
			grew = true
		elif t0 > x0 and can_shrink:
			x0 = minf(t0, x0 + sh)
		if t1 > x1:
			x1 = minf(t1, x1 + g_r)
			grew = true
		elif t1 < x1 and can_shrink:
			x1 = maxf(t1, x1 - sh)
		if u0 < y0:
			y0 = maxf(u0, y0 - g)
			grew = true
		elif u0 > y0 and can_shrink:
			y0 = minf(u0, y0 + sh)
		if u1 > y1:
			y1 = minf(u1, y1 + g)
			grew = true
		elif u1 < y1 and can_shrink:
			y1 = maxf(u1, y1 - sh)
		r_now = Rect2(Vector2(x0, y0), Vector2(x1 - x0, y1 - y0))
	# the hold clock: it runs while nothing asked for more room, restarts at every growth
	if grew:
		_cl_hold[i] = 0.0
	elif target.size != Vector2.ZERO and r_now.encloses(target):
		_cl_hold[i] = float(_cl_hold[i]) + DT
	var p: float = (r_now.size.x * r_now.size.y) / maxf(region.size.x * region.size.y, 1.0) if r_now.size != Vector2.ZERO else 0.0
	var sig_t: float = smoothstep(CamParams.CLEAR_P0, CamParams.CLEAR_P1, p)
	var sig: float = float(_cl_sigma[i])
	if jump:
		sig = sig_t
	elif sig_t > sig:
		sig = minf(sig_t, sig + DT / CamParams.CLEAR_SINK)
	elif sig_t < sig and float(_cl_hold[i]) >= CamParams.CLEAR_HOLD and not grew:
		sig = maxf(sig_t, sig - DT / CamParams.CLEAR_STAND)
	_cl_sigma[i] = sig
	_cl_rect[i] = r_now
	_cl_reg[i] = region
	_cl_have[i] = true
	_cl_shown_prev[i] = true
	# world x of the rectangle's sides at the focus plane
	var z_i: float = maxf(f.cam_z[i], 0.0001)
	var wx0: float = SimWrap.wrap(f.cam_x[i] + (r_now.position.x - vw * 0.5) / z_i)
	var wx1: float = SimWrap.wrap(f.cam_x[i] + (r_now.end.x - vw * 0.5) / z_i)
	return {
		"rect": r_now, "region": region, "p": p, "sigma": sig, "y_top": float(dm["y_top"]), "x0": wx0, "x1": wx1,
		"holding": float(_cl_hold[i]) < CamParams.CLEAR_HOLD, "cut": jump, "hole": hole_r,
	}


## pile-wider: how much of the share the picture has. None in a beam struggle and its throw, which keep their size.
func _pw_tick(at_once: bool) -> void:
	var both: bool = _F_out.size() >= 2 and not bool(_F_out[0]) and not bool(_F_out[1])
	var on: bool = pile_wider > 0.0 and flash_reduced and pile_calm and _horde and (calm_two or not both) and not _sv_hold and _st_w <= 0.0 and _tw_t < 0.0
	var want: float = log(1.0 + pile_wider) if on else 0.0
	_pw_w = want if at_once else move_toward(_pw_w, want, CamParams.POC_ZOOM_VMAX * DT)


## pile-wider: the finished frame, drawn a steady share further out: the one view about its middle, a half about its own fighter, who stays where he is on the
## screen. So whatever was in a picture is still in it. Never past the size floor (READ_FAST, 43 px at 720p); one already smaller stays as it is.
## The frame only: the camera decides everything by its own cameras (_cur, _pw_today), so when it zooms and when it splits are as they were.
func _pw_widen(f: SplitFrame) -> void:
	_pw_cam = []
	if _pw_w <= 0.0:
		return
	var least: float = _pw_floor() * vh_s / CamParams.BODY_H
	var k: float = _smootherstep(sep)
	for i in range(2):
		var z: float = f.cam_z[i]
		var o := Vector3(f.cam_x[i], f.cam_y[i], z)
		_pw_cam.append([f.cam_x[i], f.cam_y[i], z])
		var to_z: float = z * exp(-_pw_w)
		if pw_drawn:   # where the floor holds, the smaller player is drawn exactly that tall: their size there is asked again at the zoom it gives (it changes by a hundredth or two)
			var at_z: float = to_z
			for _n in range(3):
				at_z = clampf(least / _pw_least(f, i, k, at_z), to_z, maxf(z, to_z))
			f.cam_z[i] = at_z
		else:
			f.cam_z[i] = maxf(to_z, minf(z, least / lerpf(minf(_pw_small(f, i, 0, to_z), _pw_small(f, i, 1, to_z)), _pw_small(f, i, i, to_z), k)))
		if k > 0.0 and f.cam_z[i] < z:
			var b = _F[i]
			var up: float = float(b.y) + CamParams.CHEST
			var deep: float = float(b.z) - f.focus_z[i]
			var to: Vector3 = _cam_at(b.x, up, deep, f.cam_z[i], _proj(o.x, o.y, z, f.pitch_of(i), vw, vh, b.x, up, deep), f.tip[i])
			f.cam_x[i] = SimWrap.wrap(o.x + SimWrap.sdx(o.x, to.x) * k)
			f.cam_y[i] = lerpf(o.y, to.y, k)


## The size floor, a share of the height.
func _pw_floor() -> float:
	return CamParams.LRT_FLOOR if _lrt_one else CamParams.READ_FAST


## The size of the player the floor counts, of those below: the smaller of the two in the one view (one who is out isn't counted), a half's own in a split.
func _pw_least(f: SplitFrame, i: int, k: float, z: float) -> float:
	var a: float = _pw_small(f, i, 0, z)
	var b: float = _pw_small(f, i, 1, z)
	var both: float = b if _F[0].out else (a if _F[1].out else minf(a, b))
	return lerpf(both, a if i == 0 else b, k)


## How tall fighter b is drawn in half i at zoom z, against his size at the focus seen straight on: less for one who stands deeper or is seen from above
## and more for one who stands nearer (1 for one who is out).
func _pw_small(f: SplitFrame, i: int, b: int, z: float) -> float:
	var g = _F[b]
	if g.out:
		return 1.0
	var deep: float = float(g.z) - f.focus_z[i]
	var tipped: float = f.pitch_of(i)
	if more_horizon and mh_wide:   # (as tall as they'd be drawn at the old cap: with all of more-horizon's tilt, one at the bottom edge took the whole share away)
		tipped = minf(tipped, ht_cap)
	var foot: Vector2 = _proj(f.cam_x[i], f.cam_y[i], z, tipped, vw, vh, g.x, g.y, deep)
	var head: Vector2 = _proj(f.cam_x[i], f.cam_y[i], z, tipped, vw, vh, g.x, g.y + CamParams.BODY_H, deep)
	return clampf((head - foot).length() / (CamParams.BODY_H * z), 0.1, 2.0 if pw_drawn else 1.0)   # (more than 1: they stand nearer, or low in a tilted picture)


## lens-floor (docs/camera/pending/lens-floor): the finished frame moved up where its lens would be too low over the ground the fighters fight on: LF_SLOPE of
## its distance and LF_OVER. Never tilted, no land in front read. It only ever holds the lens up; nobody's feet go past the bottom edge for it (WB_EDGE), and the
## camera decides everything by its own cameras, without it (_pw_today). A shot from below, the intro, the fold and a cut-in keep their picture.
func _lf_lift(S: SimState, f: SplitFrame) -> void:
	var was: PackedFloat64Array = _lf_up
	_lf_up = PackedFloat64Array([0.0, 0.0])
	_lf_wide.fill(1.0)
	if not lens_floor:
		return
	var pl: PackedFloat64Array = CamPlaces.frame_of(S)
	if pl.is_empty():   # (the strip's ground has nothing beside the line to read)
		_lf_new = true
		lf_none += 1
		return
	var fresh: bool = _lf_new or _cut_now   # (a cut lands where it should be, whoever made it)
	var bh: float = CamParams.BODY_H
	var k: float = _smootherstep(sep)
	var one: bool = sep <= 0.001
	if _handed >= 1:   # (pane 1 had the screen: its picture goes on as the one view)
		_lf_m[0] = _lf_m[_handed]
		_lf_v[0] = _lf_v[_handed]
		_lf_e[0] = _lf_e[_handed]
		_lf_m[1] = _lf_m[0]
		_lf_v[1] = _lf_v[0]
		_lf_e[1] = _lf_e[0]
		was[0] = was[_handed]
		was[1] = was[0]
		_lf_w.fill(_lf_w[_handed])
		_lf_wv.fill(_lf_wv[_handed])
	var rest: bool = intro_active or fold_active or _ov_kind != "" or (_lf_low and not lens_floor_low)
	_lf_out(S, pl, f, fresh, one, k, rest)
	var goal := PackedFloat64Array([0.0, 0.0])
	var now := PackedFloat64Array([0.0, 0.0])
	var room := PackedFloat64Array([1.0e9, 1.0e9])
	var alone := PackedFloat64Array([1.0e9, 1.0e9])   # (the same for the half's own fighter alone)
	var must := PackedFloat64Array([1.0e9, 1.0e9])   # (the same for the players alone: it holds at once, whatever the limit on a tick says)
	if not rest:
		var own := PackedFloat64Array([_lf_ground(S, pl, _F[0].x), _lf_ground(S, pl, _F[1].x) if _F[1] != _F[0] else -1.0e9])
		if own[1] < -1.0e8:
			own[1] = own[0]
		for i in range(2):
			if i == 1 and one:   # (one view is one picture: both halves open from it)
				goal[1] = goal[0]
				now[1] = now[0]
				room[1] = room[0]
				must[1] = must[0]
				alone[1] = alone[0]
				break
			var z: float = maxf(f.cam_z[i], 0.001)
			var dist: float = vh / (2.0 * z * CamParams.TAN_HALF_FOV)
			var p: float = deg_to_rad(f.pitch_of(i))
			var far: float = dist * cos(p) + f.focus_z[i]
			var lens: float = f.cam_y[i] + (CamParams.PLANE_Y - 0.5) * vh / z + dist * sin(p) + far * far / (2.0 * SimField.R)
			var both: float = -1.0e9
			for b in range(2):
				var feet: Vector2 = f.screen_pos(i, _F[b].x, _F[b].y, float(_F[b].z))
				var aside: float = maxf(maxf(-feet.x, feet.x - vw) / vw, 0.0)
				if aside == 0.0 and feet.y >= 0.0 and feet.y <= vh:
					both = maxf(both, own[b])
				# how much higher the picture may go before the feet are at the lower edge. A fighter under the picture leaves no room (it doesn't come back as they sink);
				# one beside it, or the other half's own, gives way evenly, not at once
				var gives: float = maxf(((1.0 - CamParams.WB_EDGE) * vh - feet.y) / z, 0.0) + CamParams.LF_ASIDE * aside * vw / z
				room[i] = minf(room[i], gives)
				if b == i:
					alone[i] = gives
				if (b == i or one) and _lf_player(b):
					must[i] = minf(must[i], gives)
			if both < -1.0e8:
				both = own[i]
			var mine: float = own[i]
			if _horde:   # (the enemy nearest each player in the picture: another ground than their own)
				for s in range(mini(SimHorde.seats, 2)):
					if (s != i and k >= 1.0) or s >= _F.size() or bool(_F_out[s]):
						continue
					var foe: int = _lf_foe(f, i, s)
					if foe >= 0:
						var under_foe: float = _lf_ground(S, pl, _F[foe].x)
						both = maxf(both, under_foe)
						if s == i:
							mine = maxf(mine, under_foe)
			var line: float = lerpf(both, mine, k)
			goal[i] = _lf_within(maxf(line + CamParams.LF_SLOPE * dist + CamParams.LF_OVER * bh - lens, 0.0), room[i], alone[i], k)
			var under: float = minf(CamPlaces.land_top(S, pl, SimWrap.wrap(f.cam_x[i]), far), _lf_ground(S, pl, f.cam_x[i]) + CamParams.LF_CEIL * bh)
			now[i] = under + CamParams.LF_HARD * bh - lens
	for i in range(2):
		if fresh:
			_lf_m[i] = goal[i]
			_lf_v[i] = 0.0
			_lf_e[i] = 0.0
		else:
			_lf_v[i] += (CamParams.LF_RATE * CamParams.LF_RATE * (goal[i] - _lf_m[i]) - 2.0 * CamParams.LF_RATE * _lf_v[i]) * DT
			_lf_m[i] = maxf(_lf_m[i] + _lf_v[i] * DT, 0.0)
			if _lf_m[i] == 0.0:
				_lf_v[i] = maxf(_lf_v[i], 0.0)
		_lf_e[i] = _lf_e[i] * exp(-CamParams.LF_LET * DT)
		if not rest:
			_lf_e[i] = maxf(_lf_e[i], now[i] - _lf_m[i])
		if _lf_e[i] < 0.01:
			_lf_e[i] = 0.0
	if one:   # (joined: the height both halves met at goes on)
		_lf_m.fill(0.5 * (_lf_m[0] + _lf_m[1]))
		_lf_v.fill(0.5 * (_lf_v[0] + _lf_v[1]))
		_lf_e.fill(0.5 * (_lf_e[0] + _lf_e[1]))
	var mean: float = 0.5 * (_lf_m[0] + _lf_m[1] + _lf_e[0] + _lf_e[1])
	for i in range(2):
		var to: float = _lf_within(lerpf(mean, _lf_m[i] + _lf_e[i], k), room[i], alone[i], k)
		var step: float = lf_step * vw / maxf(f.cam_z[i], 0.001)
		_lf_up[i] = to if fresh else minf(was[i] + clampf(to - was[i], -step, step), must[i])   # (never a jump, but a player thrown down keeps their feet in: there the picture goes with them)
		f.cam_y[i] += _lf_up[i]
	_lf_new = false


## In a deep hole the feet's margin leaves the lift too little room, and the lens would stand in the land held from before the hit: the picture goes out, by just
## what's missing, quickly out and slowly back, in place on a cut.
func _lf_out(S: SimState, pl: PackedFloat64Array, f: SplitFrame, fresh: bool, one: bool, k: float, rest: bool) -> void:
	var to: float = 1.0
	for i in range(2):
		if not rest and not (one and i == 1):   # (one view is one picture)
			to = _lf_wants(S, pl, f, i, one, k)
		if fresh:
			_lf_w[i] = to
			_lf_wv[i] = 0.0
			continue
		var rate: float = CamParams.LF_OUT_IN if to > _lf_w[i] else CamParams.LF_RATE
		_lf_wv[i] = (_lf_wv[i] + rate * rate * (to - _lf_w[i]) * DT) / ((1.0 + rate * DT) * (1.0 + rate * DT))   # (implicit: steady at any rate)
		_lf_w[i] = clampf(_lf_w[i] + _lf_wv[i] * DT, 1.0, CamParams.LF_OUT)
		if absf(_lf_w[i] - 1.0) < 1.0e-5 and to == 1.0:
			_lf_w[i] = 1.0
			_lf_wv[i] = 0.0
	if one:
		_lf_w.fill(0.5 * (_lf_w[0] + _lf_w[1]))
		_lf_wv.fill(0.5 * (_lf_wv[0] + _lf_wv[1]))
	var mean: float = 0.5 * (_lf_w[0] + _lf_w[1])
	for i in range(2):
		_lf_wide[i] = lerpf(mean, _lf_w[i], k)
		f.cam_z[i] /= _lf_wide[i]


## How much wider half i's picture has to be for the lens to stand LF_HARD out of the land with the feet at their margin: 1 where the lift alone does it, or where
## nobody stands in or over dug ground.
func _lf_wants(S: SimState, pl: PackedFloat64Array, f: SplitFrame, i: int, one: bool, k: float) -> float:
	var bh: float = CamParams.BODY_H
	var who: Array = []   # [slot, the height their feet are asked at]
	for b in range(2):
		if (b == 1 and _F[1] == _F[0]) or (_horde and b < _F_out.size() and bool(_F_out[b])) or (b != i and not one and k >= 1.0) or not CamPlaces.dug_at(S, pl, _F[b].x):
			continue
		var y: float = _F[b].y
		var bed: float = CamPlaces.land_top(S, pl, SimWrap.wrap(_F[b].x), 0.0)
		if _F[b].vy <= 0.0 and y > bed and y - bed < CamParams.LF_OUT_NEAR * bh:   # (known the tick the hole opens, before they have sunk)
			y = bed
		who.append([b, y])
	if who.is_empty():
		return 1.0
	var z0: float = f.cam_z[i]
	var p: float = deg_to_rad(f.pitch_of(i))
	var top: float = _lf_ground(S, pl, f.cam_x[i]) + CamParams.LF_CEIL * bh
	var w: float = 1.0
	for n in range(3):
		var z: float = maxf(z0 / w, 0.001)
		f.cam_z[i] = z
		var dist: float = vh / (2.0 * z * CamParams.TAN_HALF_FOV)
		var far: float = dist * cos(p) + f.focus_z[i]
		var lens: float = f.cam_y[i] + (CamParams.PLANE_Y - 0.5) * vh / z + dist * sin(p) + far * far / (2.0 * SimField.R)
		var room: float = 1.0e9
		var alone: float = 1.0e9
		for e in who:
			var b: int = int(e[0])
			var feet: Vector2 = f.screen_pos(i, _F[b].x, float(e[1]), float(_F[b].z))
			var gives: float = ((1.0 - CamParams.WB_EDGE) * vh - feet.y) / z + CamParams.LF_ASIDE * maxf(maxf(-feet.x, feet.x - vw), 0.0) / z
			room = minf(room, gives)
			if b == i or one:
				alone = minf(alone, gives)
		if room > 1.0e8:
			break
		if alone > 1.0e8:
			alone = room
		var miss: float = minf(CamPlaces.land_top(S, pl, SimWrap.wrap(f.cam_x[i]), far), top) + CamParams.LF_HARD * bh - lens - lerpf(room, alone, k)
		if n == 0 and miss <= 0.0:
			break
		w = clampf(w + miss / maxf(vh / z0 * (0.5 - CamParams.WB_EDGE) + vh / (2.0 * z0 * CamParams.TAN_HALF_FOV) * sin(p), bh), 1.0, CamParams.LF_OUT)
	f.cam_z[i] = z0
	return w


## The ground of the fight's line about x, as it was before any hit: the lowest of five places. (The near ramp holds the land in front from that ground too: a lens
## over a hole's floor would stand inside that land.) Where nothing has dug, it's the land as drawn; in a flooded hole never under the water.
func _lf_ground(S: SimState, pl: PackedFloat64Array, x: float) -> float:
	var low: float = 1.0e9
	var before: float = NAN
	for c in range(-2, 3):
		var at: float = SimWrap.wrap(x + 0.5 * CamParams.LF_WIDE * float(c))
		var y: float = CamPlaces.land_top(S, pl, at, 0.0)
		if not lf_dug and CamPlaces.dug_at(S, pl, at):
			if is_nan(before):   # (one read for all five: it's the dear one)
				before = CamPlaces.land_before(S, x)
			y = maxf(y, before)
		low = minf(low, y)
	return low


## A lift within its room: every fighter's in the one view, the half's own once the halves are apart, and evenly from the one to the other as they part and join.
func _lf_within(want: float, all: float, own: float, k: float) -> float:
	return lerpf(minf(want, all), minf(want, own), k)


## Whether slot b is a player's own body: in a Pile-On a seat that isn't away, one on one the person's, or both when both are people or neither is.
func _lf_player(b: int) -> bool:
	return b < SimHorde.seats and not bool(_F_out[b]) if _horde else _sh_slot < 0 or b == _sh_slot


## The enemy nearest player s who is in half i's picture, -1 for none.
func _lf_foe(f: SplitFrame, i: int, s: int) -> int:
	var best: int = -1
	var near: float = 1.0e18
	for b in range(SimHorde.seats, _F.size()):
		if bool(_F_out[b]):
			continue
		var g = _F[b]
		var away: float = Vector2(SimWrap.sdx(_F[s].x, g.x), float(g.y) - float(_F[s].y)).length()
		if away >= near:
			continue
		var at: Vector2 = f.screen_pos(i, g.x, g.y, float(g.z))
		if at.x >= 0.0 and at.x <= vw and at.y >= 0.0 and at.y <= vh:
			near = away
			best = b
	return best


## crater-tip: one half's tip.
class CraterTip:
	var on: bool = false
	var t: int = 0           # ticks since it set off
	var to: float = 0.0      # how far it goes, degrees ...
	var dur: int = 1         # ... in this many ticks, and back in as many
	var back: int = -1       # ticks since it let go, -1 while it holds
	var hid: int = 0         # ticks running the player has been hidden
	var out: int = 99        # ticks since the player was in a hole
	var free: int = 0        # ticks until another may begin
	var now: float = 0.0     # as drawn
	var base: float = 0.0    # the tilt without it, a tick ago

	func take(o: CraterTip) -> void:
		on = o.on
		t = o.t
		to = o.to
		dur = o.dur
		back = o.back
		hid = o.hid
		out = o.out
		free = o.free
		now = o.now
		base = o.base


## crater-tip (docs/camera/pending/crater-tip): a player down in a hole whom the land in front hides from the waist up for CT_WAIT ticks: the picture tips down once,
## eased, by the least that shows them and CT_MORE, holds until they're out, and lets go. Only the drawn frame: the camera decides everything without it (_pw_today).
func _ct_tip(S: SimState, f: SplitFrame) -> void:
	_ct_up = PackedFloat64Array([0.0, 0.0])
	if not crater_tip:
		return
	if CamPlaces.frame_of(S).is_empty():   # (the strip's ground has nothing beside the line to read)
		_ct_new = true
		return
	if _handed >= 1:   # (pane 1 had the screen: its picture goes on as the one view)
		_ct[0].take(_ct[_handed])
	var rest: bool = intro_active or fold_active or _ov_kind != "" or _lf_low
	var one: bool = sep <= 0.001
	for i in range(2):
		if i == 1 and one:   # (one view: one tilt, and both halves open from it)
			_ct[1].take(_ct[0])
		else:
			_ct_step(S, f, i, one, rest)
	_ct_new = false
	var k: float = _smootherstep(sep)
	for i in range(2):
		_ct_up[i] = lerpf(0.5 * (_ct[0].now + _ct[1].now), _ct[i].now, k)
		f.tip[i] += _ct_up[i]


func _ct_step(S: SimState, f: SplitFrame, i: int, one: bool, rest: bool) -> void:
	var c: CraterTip = _ct[i]
	var need: float = -1.0
	if not rest:
		for b in range(mini(_F.size(), SimHorde.seats if _horde else 2)):   # (a picture belongs to the players in it, however many)
			if bool(_F_out[b]) or (not one and b != i) or (net_seat >= 0 and b != net_seat) or (not _horde and not _is_human(S, b)):
				continue
			need = maxf(need, _ct_need(S, f, i, b, not c.on))
	c.out = 0 if need >= 0.0 else c.out + 1
	c.free = maxi(c.free - 1, 0)
	c.hid = c.hid + 1 if need > 0.0 and not c.on else 0
	if not c.on and c.hid > CamParams.CT_WAIT and c.free == 0:
		c.on = true
		c.t = 0
		c.back = -1
		c.to = minf(need + CamParams.CT_MORE, CamParams.CT_TOP)
		c.dur = maxi(ceili(maxf(1.875 * c.to / CamParams.CT_PACE, sqrt(5.7735 * c.to / CamParams.CT_GAIN))), 1)   # (the ease's own fastest pace and change of pace)
	var want: float = 0.0
	if c.on:
		c.t += 1
		if c.back < 0 and c.out > CamParams.CT_OUT and c.t >= c.dur:
			c.back = 0
		if c.back >= 0:
			c.back += 1
			want = c.to * (1.0 - _smootherstep(float(c.back) / c.dur))
			if c.back >= c.dur:
				c.on = false
				c.free = CamParams.CT_APART
		else:
			want = c.to * _smootherstep(float(c.t) / c.dur)
	var base: float = f.pitch_of(i)
	if _cut_now or _ct_new:
		c.now = want
	else:   # (the tilt and the tip together no faster than CT_PACE; where the tilt alone is faster, the tip adds nothing to it and holds nothing back)
		var d: float = base - c.base
		var most: float = maxf(CamParams.CT_PACE, absf(d))
		c.now += clampf(want - c.now, -most - d, most - d)
	c.base = base


## How many degrees more half i's picture must tip down to show fighter b from the waist up over the land in front: 0 when it does, -1 when b isn't in a hole.
## look false asks only the latter (it's the dear part: the land is read at 23 places toward the lens).
func _ct_need(S: SimState, f: SplitFrame, i: int, b: int, look: bool) -> float:
	var g = _F[b]
	var bh: float = CamParams.BODY_H
	var pl: PackedFloat64Array = CamPlaces.frame_of(S)
	if not CamPlaces.dug_at(S, pl, g.x):
		return -1.0
	var before: float = CamPlaces.land_before(S, g.x)
	if before - float(g.y) <= CamParams.CT_IN * bh:
		return -1.0
	if not look:
		return 0.0
	var z: float = maxf(f.cam_z[i], 0.001)
	var dist: float = vh / (2.0 * z * CamParams.TAN_HALF_FOV)
	var p: float = deg_to_rad(f.pitch_of(i))
	var far: float = dist * cos(p) + f.focus_z[i]
	var lens: float = f.cam_y[i] + (CamParams.PLANE_Y - 0.5) * vh / z + dist * sin(p) + far * far / (2.0 * SimField.R)
	var dx: float = SimWrap.sdx(g.x, f.cam_x[i])
	var gz: float = float(g.z)
	var bend: float = (dx * dx + (far - gz) * (far - gz)) / (2.0 * SimField.R)
	var waist: float = float(g.y) + CamParams.CHEST
	var most: float = -1.0e9
	for k in range(1, 24):
		var u: float = pow(k / 24.0, 1.5)
		var at: float = gz + (far - gz) * u
		if at <= 1.0:
			continue
		var top: float = minf(CamPlaces.land_top(S, pl, SimWrap.wrap(g.x + dx * u), at), before + minf(CamParams.CT_RAMP * at, CamParams.LF_CEIL * bh))
		most = maxf(most, (top + 1.0 - waist * (1.0 - u) + u * (1.0 - u) * bend) / u)
	if most <= lens:
		return 0.0
	return maxf(rad_to_deg(asin(clampf(sin(p) + (most - lens) / dist, -1.0, 1.0)) - p), 0.01)


## ... and the frame as it would be without the share.
func _pw_today() -> SplitFrame:
	if _pw_cam.is_empty() and _lf_up[0] == 0.0 and _lf_up[1] == 0.0 and _lf_wide[0] == 1.0 and _lf_wide[1] == 1.0 and _ct_up[0] == 0.0 and _ct_up[1] == 0.0:
		return _shown
	var f: SplitFrame = _shown.duplicate()
	for i in range(2):   # (crater-tip)
		f.tip[i] -= _ct_up[i]
	if _pw_cam.is_empty():   # (lens-floor alone)
		for i in range(2):
			f.cam_y[i] -= _lf_up[i]
			f.cam_z[i] *= _lf_wide[i]
		return f
	for i in range(2):
		f.cam_x[i] = _pw_cam[i][0]
		f.cam_y[i] = _pw_cam[i][1]
		f.cam_z[i] = _pw_cam[i][2]
	return f


func _make_frame(S: SimState) -> SplitFrame:
	var f := SplitFrame.new()
	f.peak_launch = _pk_phase != "" and _pk_phase != "back"
	if not _pl.is_empty():
		f.place = CamPlaces.turned(_pl, swing_shown)
	f.vw = vw
	f.vh = vh
	f.globe = _globe
	f.mode = _mode_name()
	f.sep = sep
	f.e = e
	f.e_slot = e_slot
	var share_on: bool = split_share > 0.0 and _sh_slot >= 0 and _sh_w >= 0.5
	f.share = split_share if share_on else 0.0
	f.share_slot = (_sh_slot if _sh_side >= 0.0 else 1 - _sh_slot) if share_on else -1
	f.sliver = sliver if e_slot >= 0 else 0.0
	f.many_off = _many_marks.duplicate(true)
	f.theta = theta
	f.n = Vector2(cos(theta), sin(theta))
	var hn: float = _half_extent_along_n(f.n)
	var delta: float = 0.0
	if e_slot >= 0:
		# Split grace (2026-10-23): the divider sweeps by smoothstep(e), as the panes' anchors move (`_anchor`), so it starts and
		# lands with them instead of crossing the screen at one speed while they ease. The slam's door keeps its own shape (e = p^3).
		var ev: float = e if _slam_slot >= 0 else smoothstep(0.0, 1.0, e)
		delta = ev * hn * (1.0 - 2.0 * sliver) * (1.0 if e_slot == 0 else -1.0)
		if split_share > 0.0:
			delta += _share_delta(f.n) * (1.0 - ev)   # a shot's or the slam's divider takes over from the share
	elif split_share > 0.0:
		delta = _share_delta(f.n)
	f.c = Vector2(vw * 0.5, vh * 0.5) + f.n * delta
	var ss: float = _smootherstep(sep)
	f.gap = maxf(CamParams.GAP_MIN_PX, CamParams.GAP_FRAC * vw)
	f.feather = CamParams.FEATHER_FRAC * vw * (1.0 - ss) if swing_t < 0.0 else 0.0
	# The feathered sweep (a switch, off by default): while the panes open or close the blend between them is wide, so what changes
	# on the screen in a tick changes by little at a time (a cross-fade of the two pictures, not an edge crossing them).
	if swing_t < 0.0 and sep > 0.001 and sep < 0.999 and (feather_mode == 2 or (feather_mode == 1 and (reduced_motion or flash_reduced))):
		f.feather = maxf(f.feather, CamParams.SWEEP_FEATHER_FRAC * vw * sin(PI * sep))
	f.line_alpha = smoothstep(0.0, 0.45, sep)
	if eased_merge:
		f.feather = 0.0
		f.line_alpha = 1.0 if sep > 0.001 else 0.0   # whole until the two pictures are one, then gone: nothing fades
	for i in range(2):
		f.cam_x[i] = _outs[i].x
		f.cam_y[i] = _outs[i].y
		f.cam_z[i] = _outs[i].z * _punch_mult()   # after the filters: a 6-tick punch would be smoothed away
		var a_rep: Vector2 = _anchors[i]
		if _anchors_rep_ok and not _cut_now:
			var d_rep: Vector2 = a_rep - Vector2(_anchors_rep[i])
			var lim_rep: float = CamParams.ANCHOR_REPORT_STEP * vw
			if d_rep.length() > lim_rep:
				a_rep = Vector2(_anchors_rep[i]) + d_rep.normalized() * lim_rep
		_anchors_rep[i] = a_rep
		f.anchor[i] = a_rep
		f.ring[i] = SimWrap.wrap(_F[i].x) / SimConst.W * TAU
		if pane_request_fn.is_valid():
			var req = pane_request_fn.call(i)
			if req is Dictionary and req.has("kind"):
				f.kind[i] = String(req["kind"])
	_anchors_rep_ok = true
	f.swing = swing_t
	f.sigma = sigma_shown
	f.held_u = u
	f.flash = _flash
	f.slam = _slam_done
	f.shake = _shk.duplicate()
	f.pitch = _pitch_now
	f.tip = _ng_tip.duplicate()
	if slide_hold and _poc_ok and sep <= 0.001:
		f.slide = Vector3(_sld_by.x, _sld_by.y, _sld_w)
	f.focus_z = PackedFloat64Array([float(_fzo[0]), float(_fzo[1])])
	if solo_kind == "intro" and _in_phase == "fall" and solo_slot >= 0 and solo_slot <= 1 and not reduced_motion and f.pitch == 0.0:
		# An intro fall's subject is never over the top edge: an air arrival's fall starts at its fastest, and on the cut's frame
		# the follow's speed lead drew him 57 px above the screen (split_sweep's intro rows). His chest stays INTRO_FALL_EDGE of the
		# height under it. The drawn frame only: the rig's own state is untouched, so the tick after, the follow is as it was.
		var sp: int = solo_slot if f.shows(solo_slot) else 0
		var top: float = (CamParams.PLANE_Y - CamParams.INTRO_FALL_EDGE) * vh / maxf(f.cam_z[sp], 0.001)
		f.cam_y[sp] = maxf(f.cam_y[sp], _F[solo_slot].y + CamParams.CHEST - top)
	_pw_widen(f)
	_lf_lift(S, f)
	_ct_tip(S, f)
	f.panel = _panel_frame(S)
	f.fade = clampf(_cut_fade / (CamParams.REDUCED_CUT_FADE if reduced_motion else CamParams.CUT_FADE), 0.0, 1.0) if _cut_fade > 0.0 else 0.0
	_slam_done = false
	# Which panes must be rendered.
	var show0: bool = true
	var show1: bool = sep > 0.001
	if show1 and e >= 0.999 and sliver <= 0.0:
		if e_slot == 0:
			show1 = false
		elif e_slot == 1:
			show0 = false
	f.active = [show0, show1]
	if (many_framing or _horde) and _F.size() > 2 and sep >= 0.5:
		# in a split view a body is off the frame when neither pane shows him (the merged set's list is for the one view)
		var marks: Array = []
		for mk in range(2, mini(_F.size(), _many_w.size())):
			var mg = _F[mk]
			var seen: bool = false
			for pi in range(2):
				if (f.sees(pi, mg.x, mg.y, float(mg.z)) if lean_step else bool(f.hud_anchor(pi, mg.x, mg.y, float(mg.z))["visible"])):
					seen = true
			if not seen:
				var np: int = 0 if absf(SimWrap.sdx(f.cam_x[0], mg.x)) <= absf(SimWrap.sdx(f.cam_x[1], mg.x)) else 1
				if not bool(f.active[np]):
					np = 1 - np   # (one half fills the picture: its own edges)
				marks.append([mk, 1 if SimWrap.sdx(f.cam_x[np], mg.x) >= 0.0 else -1, np])   # (the side of that half: the picture's edge or the divider)
		f.many_off = marks
	if many_above and _horde and _F.size() > 2:
		_above_marks(f)
	var two_up: bool = show0 and show1
	for ci in range(2):
		var cf = _F[ci]
		var h_px: float = f.apparent_height(ci, cf.x, cf.y, float(cf.z))
		var rad: float = maxf(CamParams.CUTAWAY_MIN_PX, CamParams.CUTAWAY_K * h_px)
		if solo_kind == "transform" and _tf_phase == "break" and _tf_ver == "full" and not _tf_calm:
			rad = maxf(rad, CamParams.CUTAWAY_BREAK_R * vh)   # keep the silhouette against the sky clear of a house in front
		f.cutaway[ci] = {"request": _ov_kind != "smash", "radius_px": rad, "only": ci if two_up else -1}
	for ci in range(2):
		f.clear[ci] = _make_clear(S, f, ci, two_up)
	f.incoming = [_incoming_for(S, 0, f), _incoming_for(S, 1, f)]
	# The scenery's speed across each pane (the governor's own measure, units a second eased), in px a tick at 1024 wide: the
	# shared camera's in one view. A fast pursuit past lit windows strobes the facades; Rendering fades their contrast with this.
	var scale_px: float = DT * 1024.0 / maxf(vw, 1.0)
	var sc_m: float = _vsm_m * f.cam_z[0] * scale_px
	if travel_budget:
		f.scroll = [float(_scr[0]), float(_scr[1])]   # what the pane's picture did this tick (the displayed camera's), not what the focus did
	else:
		f.scroll = [lerpf(float(_vsm[0]) * f.cam_z[0] * scale_px, sc_m, 1.0 - _smootherstep(sep)), lerpf(float(_vsm[1]) * f.cam_z[1] * scale_px, sc_m, 1.0 - _smootherstep(sep))]
	if _ov_kind != "":
		# A cut-in is one view: it draws its own camera over both panes, so the frame says one view with no divider. The
		# layout itself goes on deciding underneath (holding it let a fighter fly 6,000 units away during a cut-in and
		# the layout come back merged and wrong: an 8-screen jump), and the cut at the cut-in's end shows the result.
		f.sep = 0.0
		f.e = 0.0
		f.sliver = 0.0
		f.line_alpha = 0.0
		f.active = [true, false]
		f.swing = -1.0
	f.cut = false
	return f


## The one view's lead (docs/camera/feel.md step 4): eased once a tick toward the pair's shared speed times MERGED_LEAD_T, capped at
## MERGED_LEAD_X of the width at the merged zoom, faded in with the speed; none when they move apart, in a launch, a zip, the fold or
## the struggle, or in reduced motion. _merged_target applies it, kept inside the frame.
## The pane's lead (CamParams.PANE_LEAD_*): in the full split, room ahead of the pane's own free fighter's travel, eased; kept
## off the divider. Off in a shot, a chase, an expansion, a layout change and reduced motion.
func _update_pane_lead(S: SimState) -> void:
	var n: Vector2 = Vector2(cos(theta), sin(theta))
	for i in range(2):
		var tgt: float = 0.0
		var f = _F[i]
		if merged_lead and not reduced_motion and sep >= 0.999 and e < 0.001 and solo_kind == "" and ((chase_slot != i and f.state != "launched") or (lead_ahead and (split_share <= 0.0 or i == _sh_slot))) and _lg_slot < 0:
			var w: float = smoothstep(CamParams.PANE_LEAD_V0, CamParams.PANE_LEAD_V1, absf(f.vx))
			var lead_x: float = CamParams.PANE_LEAD_X
			if lead_ahead and (split_share <= 0.0 or i == _sh_slot):
				lead_x = lerpf(lead_x, CamParams.LEAD_AHEAD_X, smoothstep(CamParams.PANE_LEAD_V1, CamParams.LEAD_AHEAD_V, absf(f.vx)))
			lead_x *= _pane_k(i)
			var dx: float = -clampf(f.vx * CamParams.PANE_LEAD_T * maxf(float(_zo[i]), 0.001), -lead_x * vw, lead_x * vw) * w
			# kept off the divider: his distance from it along n stays at least PANE_LEAD_KEEP of the rest anchor's
			var s: float = -1.0 if i == 0 else 1.0
			var rest_d: float = (_anchor_rest(i) - Vector2(vw * 0.5, vh * 0.5)).dot(n) * s
			var toward: float = s * dx * n.x
			if rest_d > 0.0 and toward < -(1.0 - CamParams.PANE_LEAD_KEEP) * rest_d:
				dx *= (1.0 - CamParams.PANE_LEAD_KEEP) * rest_d / -toward
			tgt = dx
		_plead[i] = float(_plead[i]) + (tgt - float(_plead[i])) * (1.0 - exp(-DT / CamParams.PANE_LEAD_TAU))
		if absf(float(_plead[i])) < 0.05 and tgt == 0.0:
			_plead[i] = 0.0


func _update_merged_lead(S: SimState) -> void:
	var tgt: float = 0.0
	if merged_lead and not reduced_motion and _F.size() >= 2:
		var A = _F[0]
		var B = _F[1]
		var same: bool = signf(A.vx) == signf(B.vx) and A.state != "launched" and B.state != "launched"
		var vm: float = 0.0
		var lead_on: bool = false
		if same:
			vm = (A.vx + B.vx) * 0.5
			lead_on = true
		elif A.state != "launched" and B.state != "launched":
			# Only one of them moving away from the other (a dash out, an escape): lead his travel.
			var fa = A if absf(A.vx) >= absf(B.vx) else B
			var fo = B if fa == A else A
			if signf(fa.vx) == signf(SimWrap.sdx(fo.x, fa.x)) and absf(fa.vx) > 0.0:
				vm = fa.vx * CamParams.MERGED_LEAD_FAST
				lead_on = true
		if lead_on:
			var w: float = smoothstep(CamParams.MERGED_LEAD_V0, CamParams.MERGED_LEAD_V1, absf(vm))
			var cap: float = CamParams.MERGED_LEAD_X * vw / maxf(_mz, 0.001)
			tgt = clampf(vm * CamParams.MERGED_LEAD_T, -cap, cap) * w
	_mlead += (tgt - _mlead) * (1.0 - exp(-DT / CamParams.MERGED_LEAD_TAU))
	if absf(_mlead) < 0.5 and tgt == 0.0:
		_mlead = 0.0


## The director's read of the choreography (docs/camera/director.md section 3, phase A): the running exchange's scheduled beats (`S.dirS.ex`,
## render reads the sim and never writes it). The next contact within ANT_LEAD_TICKS that weighs (a launch, a launch ender, a heavy) sets
## the anticipation's target; its weight eases in fast and out slower. intent_now says what was read.
func _intent_tick(S: SimState) -> void:
	var tgt: float = 0.0
	intent_now = ""
	intent_src = ""
	var ex = S.dirS.ex
	_ci_prune(S)
	var plain: bool = anticipation and not reduced_motion and not intro_active and S.game.clash == null and sep <= 0.001 and not split_wanted and solo_kind == ""
	if plain and _ci_seen:
		# The feed: the told contacts of the plans (a planned exchange's beats from its start, a brawl blow at its throw, the
		# AI's string, the double hit), sorted by tick. A light is not told ahead; it has no lean anyway.
		for c in _ci_beats:
			var ahead: float = float(int(c[0]) - int(S.tick))
			if ahead > CamParams.ANT_LEAD_TICKS:
				break
			var kind: String = String(c[1])
			var w: float = float(CamParams.ANT_W.get(kind, 0.0))
			var d: int = int(c[2])
			if w > tgt and d >= 0 and d < _F.size():
				var victim = _F[d]
				tgt = w
				_ant_x = float(victim.x)
				_ant_y = float(victim.y) + CamParams.CHEST
				_ant_pw = float(CamParams.ANT_PUSH_W.get(kind, 1.0))
				intent_src = "feed"
				intent_now = "%s in %d ticks on slot %d (story %d)" % [kind, int(ahead), d, story_w]
	elif plain and ex != null:
		intent_src = "ex"
		for b in ex.beats:
			if b.done or (b.op != "strike" and b.op != "launch"):
				continue
			var ahead: float = (float(b.t) - float(ex.t)) * 60.0
			if ahead < -1.0:
				continue
			if ahead > CamParams.ANT_LEAD_TICKS:
				break
			var a = b.args if b.args is Dictionary else {}
			var kind: String = "launch"
			var victim = null
			if b.op == "launch":
				victim = ex.A if bool(a.get("rev", false)) else ex.D
			else:
				kind = "ender" if bool(a.get("ender", false)) else String(a.get("strength", ""))
				if kind == "" or kind == "light":
					var o = a.get("o", {})
					kind = "heavy" if (o is Dictionary and String(o.get("class", "")) == "heavy") else "light"
				victim = ex.D if String(a.get("d", "D")) == "D" else ex.A
			var w: float = float(CamParams.ANT_W.get(kind, 0.0))
			if w > tgt and victim != null:
				tgt = w
				_ant_x = float(victim.x)
				_ant_y = float(victim.y) + CamParams.CHEST
				_ant_pw = float(CamParams.ANT_PUSH_W.get(kind, 1.0))
				intent_now = "%s in %d ticks on slot %d" % [kind, int(round(ahead)), _F.find(victim)]
	if tgt > 0.0 and _ant_w < 0.05:
		ant_starts += 1
	var tau: float = CamParams.ANT_TAU_IN if tgt > _ant_w else CamParams.ANT_TAU_OUT
	_ant_w += (tgt - _ant_w) * (1.0 - exp(-DT / tau))
	if _ant_w < 0.001 and tgt == 0.0:
		_ant_w = 0.0


## The arrival's widening for fighter i's pane: in over ARR_IN from the `arrive` cue, held until ARR_HOLD past the contact, out over ARR_OUT.
func _arr_mult(i: int) -> float:
	var t: float = float(_arr_t[i])
	if t < 0.0:
		return 1.0
	var w: float = smoothstep(0.0, CamParams.ARR_IN, t)
	var te: float = float(_arr_end[i])
	if te >= 0.0:
		w *= 1.0 - smoothstep(te + CamParams.ARR_HOLD, te + CamParams.ARR_HOLD + CamParams.ARR_OUT, time)
	return 1.0 - CamParams.ARR_WIDE * w


## Encounter's cam_intent cue (docs/director/camera-intent.md section 2): a plan's told contacts, its do-not-cut spans and
## its story; a send's predicted touchdown. Render-only: read here, nothing written back.
func _read_intent(S: SimState, ev) -> void:
	_ci_seen = true
	var it: String = String(_ef(ev, "text", ""))
	if it == "plan" and ev is Object and ev.has_meta("plan"):
		var plan: Dictionary = ev.get_meta("plan")
		for b in plan.get("beats", []):
			var kind: String = String(b.get("kind", ""))
			if kind == "set" and String(b.get("op", "")) == "strike":
				kind = "ender"
			if CamParams.ANT_W.get(kind, 0.0) > 0.0 and int(b.get("n", -1)) >= int(S.tick):
				_ci_beats.append([int(b.n), kind, int(b.get("d", -1))])
		_ci_beats.sort_custom(func(x, y): return int(x[0]) < int(y[0]))
		for sp in plan.get("noCut", []):
			_ci_nocut.append([int(sp[0]), int(sp[1])])
		var st: Dictionary = plan.get("story", {})
		if int(st.get("w", 0)) >= story_w or int(S.tick) > _ci_story_end:
			story_w = int(st.get("w", 0))
			story_tags = st.get("tags", []).duplicate()
			story_a = int(plan.get("a", -1))
			story_d = int(plan.get("d", -1))
			_ci_story_end = int(_ef(ev, "n", S.tick))
	elif it == "launch":
		var sent: int = int(_ef(ev, "target", -1))
		if sent >= 0 and sent < 2:
			_ci_land[sent] = {"x": float(_ef(ev, "x", 0.0)), "n": int(_ef(ev, "n", 0))}


## Drops what the feed told that is behind us.
func _ci_prune(S: SimState) -> void:
	var t: int = int(S.tick)
	while not _ci_beats.is_empty() and int(_ci_beats[0][0]) < t - 1:
		_ci_beats.pop_front()
	_ci_nocut = _ci_nocut.filter(func(sp): return int(sp[1]) >= t)
	if t > _ci_story_end + 30:
		story_w = 0
		story_tags = []
		story_a = -1
		story_d = -1
	for i in range(2):
		if _ci_land[i] != null and int(_ci_land[i]["n"]) < t - 60:
			_ci_land[i] = null


## Inside a plan's do-not-cut span now (a string, a beam's fire to its impact, the clinch): a layout change waits.
func _no_cut(S: SimState) -> bool:
	var t: int = int(S.tick)
	for sp in _ci_nocut:
		if t >= int(sp[0]) and t <= int(sp[1]):
			return true
	return false


## The zoom floor: CamParams.ZOOM_MIN, and on World's ring arena the zoom at which a pane vw_ wide shows RING_SHOW of the ring,
## so the ground never repeats on the screen (Rendering's copies scale with the ring; docs/camera/director.md).
static func z_min(vw_: float) -> float:
	return maxf(CamParams.ZOOM_MIN, vw_ / (CamParams.RING_SHOW * SimConst.W))


## Angles by context: on a decisive moment (a peak by the pace's own rule) in the plain one view (as it stood last tick), with no
## strip, cut-in or shot of its own, and no angle in the last ANGLE_GAP, a crane tilt to the angle the ground under the pair asks
## (CamParams.ANGLE_BIOME; the rest alternate): eased in over ANGLE_IN, held ANGLE_HOLD, eased back over ANGLE_OUT (sooner when
## the plain view ends). No cut: Orb, 2026-10-22, "no instant movement unless well justified".
func _angle_tick(S: SimState) -> void:
	var want: String = _ang_want
	_ang_want = ""
	var plain: bool = sep <= 0.001 and not split_wanted and solo_kind == "" and _ov_kind == "" and _pn.is_empty() and not intro_active and not fold_active and _lg_slot < 0
	if _ang_t >= 0.0:
		# A crane tilt: eased in over ANGLE_IN, held, eased back over ANGLE_OUT (sooner when the plain view ends); no cut.
		if _shot_pitch != _ang_pa:
			_ang_t = -1.0   # another shot took the angle: it is its to set
			_ang_w = 0.0
			angle_now = ""
			return
		_ang_t += DT
		var holding: bool = _ang_t < CamParams.ANGLE_IN + CamParams.ANGLE_HOLD and plain
		if holding:
			_ang_w = minf(1.0, _ang_w + DT / CamParams.ANGLE_IN)
		else:
			_ang_w = maxf(0.0, _ang_w - DT / CamParams.ANGLE_OUT)
		_shot_pitch = _ang_pitch * smoothstep(0.0, 1.0, _ang_w)
		_ang_pa = _shot_pitch
		if _ang_w <= 0.0 and not holding:
			_ang_t = -1.0
			angle_now = ""
			_shot_pitch = 0.0
			_ang_pa = 0.0
		return
	if want == "" or not angles or _pk_phase != "" or reduced_motion or not plain or time - _ang_last_t < CamParams.ANGLE_GAP or _shot_pitch != 0.0 or _sw_ticks > 0:
		return
	var mid: float = _pair_mid(S)
	var fam: String = String(CamParams.ANGLE_BIOME.get(_biome_at(S, mid), ""))
	if fam == "":
		fam = "high" if _ang_last_family == "low" else "low"
	if want == "tier_up":
		fam = "low"   # a power-up is seen from below, whatever the ground
	if fam == "high" and not _ground_shows(S, mid):
		fam = "low"   # a high angle only over ground with something to show; elsewhere the low angle (or none)
	var p: float = CamParams.ANGLE_HIGH if fam == "high" else _ground_low(CamParams.ANGLE_LOW, _mz)
	if absf(p) < 1.0:
		return   # the ground leaves no room for the low angle here
	_ang_pitch = p
	_ang_w = 0.0
	_ang_pa = 0.0
	_ang_t = 0.0
	_ang_last_t = time
	_ang_last_family = fam
	angle_now = fam
	angle_shots += 1


## A low angle deg (negative) limited so the camera stays above the ground at the fighters' feet, at zoom z and the one view's anchor
## height (the transformation's break rule).
func _ground_low(deg: float, z: float) -> float:
	var zz: float = maxf(z, 0.01)
	var off: float = vh * (CamParams.PLANE_Y - 0.5)
	var lim: float = ((CamParams.BREAK_CAM_MIN_H - CamParams.CHEST) * zz - off) / (CamParams.K_FACTOR * vh)
	var total_min: float = rad_to_deg(asin(clampf(lim, -1.0, 1.0)))
	return _ng_low(minf(0.0, maxf(deg, total_min - pitch_deg)))


## Whether the ground near the pair has something a high angle shows: a crater, a building, or ANGLE_SHOW_COLS columns of
## scorch or cracks within ANGLE_SHOW_R of x.
func _ground_shows(S: SimState, x: float) -> bool:
	for c in S.craters:
		if absf(_place_dx(S, x, c, float(c.x))) < CamParams.ANGLE_SHOW_R:
			return true
	for b in S.buildings:
		if absf(_place_dx(S, x, b, float(b.x), float(b.z))) < CamParams.ANGLE_SHOW_R + float(b.w) * 0.5:
			return true
	if not _pl.is_empty():
		return false   # scorch and cracks are by the strip's columns, which say nothing about this ground once the line has turned
	var n: int = 0
	var c0: int = int(floor((x - CamParams.ANGLE_SHOW_R) / SimConst.COL))
	var cols: int = int(2.0 * CamParams.ANGLE_SHOW_R / SimConst.COL)
	for k in range(cols):
		var ci: int = posmod(c0 + k, SimConst.NC)
		if (ci < S.scorch.size() and S.scorch[ci] > 0.3) or (ci < S.crack.size() and S.crack[ci] > 0.3):
			n += 1
	return n >= CamParams.ANGLE_SHOW_COLS


## The pace: peak on a decisive event (PACE_BIG_HOLD), a running plan of story PACE_STORY or more, or the brink (a flurry of
## blows is not a peak: an AI brawl lands 8 in 2 s most of the time); build on blows, a lean or a clash; fade for PACE_FADE after a peak when the blows stop; relax otherwise.
## Each state holds PACE_MIN. Render-only: it reads the sim and the cues and writes nothing back.
func _pace_tick(S: SimState) -> void:
	while not _pc_hits.is_empty() and time - float(_pc_hits[0]) > CamParams.PACE_WINDOW:
		_pc_hits.pop_front()
	var hits: int = _pc_hits.size()
	var story_on: bool = story_w >= CamParams.PACE_STORY and int(S.tick) <= _ci_story_end
	var want: String = "relax"
	if time - _pc_big_t <= CamParams.PACE_BIG_HOLD or story_on or _brink_w > 0.0:
		want = "peak"
	elif hits >= CamParams.PACE_BUILD_HITS or _ant_w > 0.05 or S.game.clash != null:
		want = "build"
	elif pace == "peak" or (pace == "fade" and _pc_t < CamParams.PACE_FADE):
		want = "fade"
	_pc_t += DT
	if want != pace and (_pc_t >= CamParams.PACE_MIN or want == "peak"):
		pace = want
		_pc_t = 0.0
	var plain: bool = pacing and not reduced_motion and not intro_active and sep <= 0.001 and not split_wanted and solo_kind == "" and S.game.clash == null
	if plain and _ov_kind == "":   # held while a cut-in has the screen (a strip is drawn over the main view: it eases on under it)
		var kz: float = 1.0 - exp(-DT / CamParams.PACE_ZOOM_TAU)
		_pc_zoom += (float(CamParams.PACE_ZOOM.get(pace, 1.0)) - _pc_zoom) * kz
	elif reduced_motion or not pacing:
		_pc_zoom = 1.0


## The ring's turn: every pane at TURN_WIDE of its size while the wide holds.
func _turn_mult() -> float:
	if _turn_t < 0.0:
		return 1.0
	return lerpf(CamParams.TURN_WIDE, 1.0, smoothstep(CamParams.TURN_HOLD, CamParams.TURN_HOLD + CamParams.TURN_OUT, _turn_t))


## The turn's low angle: TURN_PITCH, limited as the transformation's break is so the camera stays above the ground at the pair's
## feet, at the wide's zoom and the one view's anchor height.
func _turn_pitch() -> float:
	var z: float = maxf(minf(_mz, minf(float(_zo[0]), float(_zo[1]))) * CamParams.TURN_WIDE, 0.01)
	var off: float = vh * (CamParams.PLANE_Y - 0.5)
	var lim: float = ((CamParams.BREAK_CAM_MIN_H - CamParams.CHEST) * z - off) / (CamParams.K_FACTOR * vh)
	var total_min: float = rad_to_deg(asin(clampf(lim, -1.0, 1.0)))
	return _ng_low(minf(0.0, maxf(CamParams.TURN_PITCH, total_min - pitch_deg)))


## Every cut says why (CamParams.CUT_REASONS; docs/camera/launch-director.md): the reason's written down, and launch_shots_check fails one that has none.
func _mark_cut(why: String, asked: bool = false) -> void:
	_cut_now = true
	cut_why = why
	if asked:
		return
	cut_unasked += 1   # (every caller asks through _cut_gate; this is the safety net, counted, and told to the register)
	if flash_note.is_valid():
		flash_note.call("cut_" + why, 1.0)


## A hard cut changes most of the screen, so it asks the flash register first (the audit's CD-04; VFX's ask_cut): "cut" is
## granted; "ease" means no room soon, and the caller takes its eased form (a whip, the eased take-over, a pitch move); "wait"
## means room within `wait` ticks, and the caller holds. A refused cut doesn't ask again before the register's wait (at least
## CUT_HOLD_MIN ticks), so a hold doesn't fill the log. `area` is the share of the screen the cut changes; the step comes from
## CamParams.CUT_STEP (measured), -1 when there's no reading. No register (a tool's stand-in): granted.
func _cut_gate(why: String, area: float = 1.0) -> String:
	if not flash_cut.is_valid() and not flash_ask.is_valid():
		return "cut"
	cut_asked += 1
	if float(_cut_hold_until.get(why, -1.0)) > time + 1.0e-6:
		cut_refused += 1
		return "wait"
	var step: float = float(CamParams.CUT_STEP.get(why, -1.0))
	var r: Dictionary
	if flash_cut.is_valid():
		r = flash_cut.call(why, clampf(area, 0.0, 1.0), step)
	else:
		r = {"form": "cut" if bool(flash_ask.call("cut_" + why, clampf(area, 0.0, 1.0), step)) else "ease", "wait": 0}
	var form: String = String(r.get("form", "cut"))
	if form != "cut":
		cut_refused += 1
		_cut_hold_until[why] = time + float(maxi(int(r.get("wait", 0)), CamParams.CUT_HOLD_MIN)) * DT
	return form


## The share of the screen pane i shows now (for a cut's area): all of it in one view or while it has the screen, else its part.
func _pane_area(i: int) -> float:
	if sep < 0.5 or (e > 0.5 and e_slot == i):
		return 1.0
	return clampf(0.5 if e <= 0.02 else (1.0 - e if e_slot != i else e), 0.0, 1.0)


## A catch-up the follow cannot make (a fighter a screen and more from his anchor: the lag bound, a rush ended early, a launch
## hold let go). Up to WHIP_MAX widths it is a crisp whip of WHIP_TICKS (Orb, 2026-10-22: no instant move without a reason; "the
## framing target jumped" is not one, Research). Farther, a move would only smear: a cut, the space has changed.
func _catch_up(i: int, f, dist_w: float) -> void:
	var refused: bool = (dist_w > CamParams.WHIP_MAX or reduced_motion) and _cut_gate("far_catch_up", _pane_area(i)) != "cut"
	if refused and reduced_motion:
		return   # refused by the register, and the motion setting has no whip: held, and cut when there's room
	if (dist_w <= CamParams.WHIP_MAX and not reduced_motion) or refused:
		_wp_t[i] = 0
		_wp_x0[i] = _fx[i]
		_wp_y0[i] = _fy[i]
		whips += 1
		return
	_fx[i] = f.x
	_fy[i] = f.y + CamParams.CHEST
	_mark_cut("far_catch_up", true)
	_cut_dip()


## Whether an eased move owns the angle now (an angle shot, the arena turn's way back): a shot that clears the angle leaves it to
## ease out, so the angle never jumps (a launch shot starting under an angle shot cut 5.5 degrees in a tick).
func _pitch_in_move() -> bool:
	return (_ang_t >= 0.0 and _ang_pa != 0.0 and _shot_pitch == _ang_pa) or (_turn_t >= 0.0 and _turn_pa != 0.0 and _shot_pitch == _turn_pa) or (_scape_t >= 0.0 and _scape_own and _scape_pa != 0.0 and _shot_pitch == _scape_pa)


## The landscape shot (the shot grammar's establishing frame, 2026-10-23): a new biome under the pair's middle (held SCAPE_SETTLE), or a
## standing landmark coming into the frame, is shown within SCAPE_WINDOW at a calm moment in the plain one view: the view eases out
## (SCAPE_WIDE, never a fighter under SCAPE_MIN_R), a slight low angle and a lean toward the new ground, held, and eased back. No cut.
func _scape_tick(S: SimState) -> void:
	var mid: float = _pair_mid(S)
	# swing-poc-still: in a Pile-On's calm picture, ground and landmarks a swing turns into view (while it runs and SCAPE_PEAK_GAP after) are the swing's to
	# show: they are taken as seen and no landscape shot waits for them. Elsewhere (a duel) as before.
	var by_swing: bool = swing_poc_still and pile_calm and _horde and (_sw_ticks > 0 or time - _scape_swing_t < CamParams.SCAPE_PEAK_GAP)
	if by_swing and _sw_ticks > 0:
		_scape_due = -1.0   # (one already waiting: the turn shows the ground in its place)
	var bio: String = _biome_at(S, mid)
	var half_w: float = 0.5 * vw / maxf(_mz, 0.001)
	var jumped: bool = absf(SimWrap.sdx(_scape_mid, mid)) > half_w
	_scape_mid = mid
	if _scape_biome == "" or jumped:
		_scape_biome = bio   # the match's first ground is the intro's to show; a relocation is a cut of its own
	if bio != _scape_biome:
		if bio != _scape_new:
			_scape_new = bio
			_scape_new_t = 0.0
		_scape_new_t += DT
		if _scape_new_t >= CamParams.SCAPE_SETTLE:
			_scape_biome = bio
			_scape_new = ""
			_scape_due = -1.0 if by_swing else time + CamParams.SCAPE_WINDOW
			_scape_kind = "biome"
			_scape_x = SimWrap.wrap(mid + (1500.0 if _biome_at(S, mid + 1500.0) == bio else -1500.0))   # the side the new ground goes on
	else:
		_scape_new = ""
	for b in (_landmarks(S) if lean_step else S.buildings):
		if b.landmark == 0 or not b.alive or _scape_seen.has(b.idx):
			continue
		var in_frame: bool = false
		var lm_x: float = b.x
		if _pl.is_empty():
			in_frame = absf(SimWrap.sdx(mid, b.x)) < half_w + 0.5 * b.w
		else:
			# through the frame: nothing in front of the plane is drawn, and the frame's width grows with depth behind it
			var vb: Vector2 = CamPlaces.place(S, _pl, mid, b, b.x, b.z)
			var dist: float = CamParams.K_FACTOR * vh / maxf(_mz, 0.001)
			in_frame = vb.y < 0.0 and absf(vb.x) < half_w * (dist - vb.y) / maxf(dist, 1.0) + 0.5 * b.w
			lm_x = SimWrap.wrap(mid + vb.x)
		if in_frame:
			_scape_seen[b.idx] = true
			if by_swing:
				continue
			_scape_due = time + CamParams.SCAPE_WINDOW
			_scape_kind = "landmark"
			_scape_x = lm_x
	if jumped:
		_scape_due = -1.0
	var plain: bool = landscape and not reduced_motion and sep <= 0.001 and not split_wanted and solo_kind == "" and _ov_kind == "" and _pn.is_empty() and not intro_active and not fold_active and _lg_slot < 0 and S.game.clash == null and _turn_t < 0.0
	var calm: bool = (pace == "relax" or pace == "fade") and _ant_w < 0.05 and not _gov_bind_m and _pair_speed(S) < CamParams.SCAPE_SPEED_MAX
	if _scape_t >= 0.0:
		if _scape_own and _shot_pitch != _scape_pa:
			_scape_own = false   # another shot took the angle: it is its to set; the view still eases back
		_scape_t += DT
		var holding: bool = _scape_t < CamParams.SCAPE_IN + CamParams.SCAPE_HOLD and plain and calm
		if holding:
			_scape_w = minf(1.0, _scape_w + DT / CamParams.SCAPE_IN)
		else:
			_scape_w = maxf(0.0, _scape_w - DT / CamParams.SCAPE_OUT)
		if _scape_own:
			_shot_pitch = _scape_pitch * smoothstep(0.0, 1.0, _scape_w)
			_scape_pa = _shot_pitch
		if _scape_w <= 0.0 and not holding:
			_scape_t = -1.0
			scape_now = ""
			if _scape_own:
				_shot_pitch = 0.0
			_scape_pa = 0.0
			_scape_own = false
		return
	if _scape_due < 0.0:
		return
	if time > _scape_due:
		_scape_due = -1.0   # the moment passed
		return
	if _sw_ticks > 0 or not plain or not calm or time - _pc_big_t < CamParams.SCAPE_PEAK_GAP or time - _scape_busy_t < CamParams.SCAPE_PEAK_GAP or time - _scape_last_t < CamParams.SCAPE_GAP or _shot_pitch != 0.0 or _ang_t >= 0.0:
		return
	_scape_t = 0.0
	_scape_w = 0.0
	_scape_due = -1.0
	_scape_last_t = time
	_scape_side = -1.0 if SimWrap.sdx(mid, _scape_x) < 0.0 else 1.0
	_scape_wide = clampf(CamParams.SCAPE_MIN_R / maxf(r_now, 0.001), CamParams.SCAPE_WIDE, 1.0)
	_scape_pitch = _ground_low(CamParams.SCAPE_PITCH, _mz * _scape_wide)
	if absf(_scape_pitch) < 1.0:
		_scape_pitch = 0.0   # the ground leaves no room for the angle here: the wide and the lean alone
	_scape_own = true
	_scape_pa = 0.0
	scape_shots += 1
	scape_now = _scape_kind


## The peak launch's shot (docs/camera/swing-view.md; camera.md "The meteor launch"): a body sent steeply up, between fighters who have both
## earned it, is let go. No whip, no cut, one frame: the width follows his height, up to the ladder's row for the lower of the two tiers,
## and the launcher goes low in the frame, then cranes up as he slows, so the planet comes up and fills it. The sim's flight decides the
## height, so a meteor and a lesser launch are the same shot at another size. It reads only the fighters. Four endings, always eased.
func _peak_tick(S: SimState) -> void:
	peak_width = 0.0
	if _pk_phase == "":
		_pk_mix = maxf(0.0, _pk_mix - DT / CamParams.PEAK_BACK_MIN)
		for i in range(2):
			var f = _F[i]
			if f.state == "launched" and _pk_prev_state[i] != "launched":
				_pk_retry = false
				_peak_begin(S, i)
				if _pk_retry:
					return   # still in the hit-stop: he leaves when it ends, so this launch is still new next tick
				break
		for i in range(2):
			_pk_prev_state[i] = _F[i].state
		return
	for i in range(2):
		_pk_prev_state[i] = _F[i].state
	_pk_t += DT
	var f = _F[_pk_slot]
	var L = _F[1 - _pk_slot]
	var gh: float = float(L.y)
	var rise: float = maxf(0.0, float(f.y) - gh)
	var ad: float = absf(SimWrap.sdx(L.x, f.x))
	var ring_k: float = SimConst.W / CamParams.PEAK_RING
	if _pk_phase != "back":
		if _ko_ends(S) or solo_kind == "ko" or solo_kind == "finisher" or solo_kind == "transform":
			_peak_end("ko", CamParams.PEAK_BACK_KO)
		elif f.state != "launched":
			var hgt: float = float(f.y) - WorldTerrain.groundY(S, f.x)
			if _pk_phase == "hold":
				pass
			elif f.state == "down" or hgt < CamParams.PEAK_ON_GROUND:   # (a landing's bounce or a roof reads high: "down" is the sim's word for it)
				_pk_phase = "hold"
				_pk_t = 0.0
			else:
				_peak_end("brake", CamParams.PEAK_BACK_BRAKE)
		elif ad < CamParams.PEAK_CATCH and rise < CamParams.PEAK_CATCH and _pk_t > 0.5:
			_peak_end("catch", CamParams.PEAK_BACK_CATCH)
	if _pk_flat:
		pass   # a flat send has no crest: it's the ride until he stops
	elif _pk_phase == "rise" and float(f.vy) < CamParams.PEAK_HANG_VY:
		_pk_phase = "hang"
	elif _pk_phase == "hang" and float(f.vy) < -CamParams.PEAK_HANG_VY:
		_pk_phase = "fall"
	if _swing_cuts():
		_peak_reduced(S)
		return
	# the width: the height he has reached, for the launcher's place in the frame, plus the margin the launch's framing has
	var want_w: float
	var place_to: float = CamParams.PEAK_PLACE_CLIMB
	if _pk_phase == "rise" or _pk_phase == "hang":
		var to_top: float = CamParams.PEAK_GRAVITY_TIME * float(f.vy) if float(f.vy) > 0.0 else 0.0
		place_to = lerpf(CamParams.PEAK_PLACE_HANG, CamParams.PEAK_PLACE_CLIMB, clampf(to_top, 0.0, 1.0))
	elif _pk_phase == "fall":
		place_to = CamParams.PEAK_PLACE_HANG
	elif _pk_phase == "hold" or _pk_phase == "back":
		place_to = CamParams.PEAK_PLACE_LAND
	_pk_place += clampf(place_to - _pk_place, -CamParams.PEAK_PLACE_RATE * DT, CamParams.PEAK_PLACE_RATE * DT)
	want_w = maxf(1.778 * rise / maxf(_pk_place - CamParams.PEAK_TOP, 0.1), CamParams.PEAK_ASPECT_W * rise + CamParams.PEAK_MARGIN_W)
	if _pk_phase == "rise" or _pk_phase == "hang":
		want_w = maxf(want_w, CamParams.PEAK_ASPECT_W * ad)   # coming down the frame follows him, not the pair, so the launcher may leave it
	if _pk_phase == "hold" or _pk_phase == "fall":
		want_w = maxf(want_w, CamParams.PEAK_LAND_W * ring_k)
	if _pk_flat:
		want_w = maxf(CamParams.PEAK_ASPECT_W * ad + CamParams.PEAK_MARGIN_W, 1.778 * rise / maxf(_pk_place - CamParams.PEAK_TOP, 0.1))
		_pk_place += clampf(CamParams.PEAK_PLACE_LAND - _pk_place, -CamParams.PEAK_PLACE_RATE * DT, CamParams.PEAK_PLACE_RATE * DT)
		if _pk_phase == "hold" or _pk_phase == "back":
			want_w = minf(want_w, CamParams.PEAK_LAND_W * ring_k)
	if _pk_wait > 0.0:
		_pk_wait -= DT
		want_w = _pk_w   # the frame stays and he leaves it
		_pk_rate = 0.0
	want_w = minf(want_w, _pk_top)
	var rate_top: float = float(CamPlaces.data().get("peakRate", 3.0))
	_pk_rate = minf(rate_top, _pk_rate + rate_top / CamParams.PEAK_START_TICKS)
	var dl: float = log(maxf(want_w, 1.0) / maxf(_pk_w, 1.0))
	var step_w: float = clampf(dl * CamParams.PEAK_EASE * DT, -_pk_rate * DT, _pk_rate * DT)
	_pk_w *= exp(step_w)
	peak_width = _pk_w
	if _pk_phase == "back":
		_pk_mix = maxf(0.0, _pk_mix - DT / _pk_back)
		if _pk_mix <= 0.0:
			_pk_phase = ""
			peak_width = 0.0
	else:
		_pk_mix = minf(1.0, _pk_mix + DT / CamParams.PEAK_IN)
	if _pk_phase == "hold" and _pk_t >= CamParams.PEAK_HOLD:
		_peak_end("land", CamParams.PEAK_BACK_LAND)


func _peak_begin(S: SimState, i: int) -> void:
	var f = _F[i]
	var L = _F[1 - i]
	var vx: float = float(f.vx) / maxf(float(f.launchT), 0.001)
	var flat: bool = launch_director and flat_mode != "" and float(f.vy) < CamParams.PEAK_STEEP * absf(vx) and sqrt(vx * vx + float(f.vy) * float(f.vy)) >= CamParams.FLAT_SPEED
	if S.dirS.stop > 0.0 or intro_active or fold_active or (float(f.vy) <= 0.0 and not flat):
		_pk_retry = true   # still in the hit-stop: he leaves when it ends
		return
	if float(f.vy) < CamParams.PEAK_STEEP * absf(vx) and not flat:
		return
	var apex: float = maxf(0.0, float(f.y) - float(L.y)) + float(f.vy) * float(f.vy) / (2.0 * CamParams.PEAK_GRAVITY)
	var ring_k: float = SimConst.W / CamParams.PEAK_RING
	var tier: int = clampi(int(minf(float(f.tier), float(L.tier))), 1, CamParams.PEAK_LADDER.size())
	var top: float = float(CamParams.PEAK_LADDER[tier - 1]) * ring_k
	var at_now: float = vw / maxf(_mz, 0.001) * 1.778 / (vw / vh)   # the view's width now, at 16:9
	var want: float = maxf(1.778 * apex / (CamParams.PEAK_PLACE_HANG - CamParams.PEAK_TOP), CamParams.PEAK_ASPECT_W * apex + CamParams.PEAK_MARGIN_W)
	if not flat and (tier <= 1 or minf(want, top) <= at_now * CamParams.PEAK_WORTH):
		return   # this launch fits the fight's own framing: an ordinary launch
	_pk_flat = flat
	_pk_wait = CamParams.FLAT_HOLD if flat and flat_mode == "hold" else 0.0
	_pk_vx = 0.0
	_pk_vy = 0.0
	_pk_y = float(L.y) + CamParams.CHEST
	_pk_slot = i
	_pk_top = top
	_pk_w = at_now
	_pk_rate = 0.0
	_pk_t = 0.0
	_pk_place = CamParams.PLANE_Y
	_pk_mix = 0.0
	_pk_ended = ""
	_pk_phase = "rise"
	_pk_x = _mx
	peak_shots += 1
	if solo_kind == "launch" or solo_kind == "hold":
		_end_solo(S)
	if split_wanted:
		_set_split(false, "peak")
	if _swing_cuts() and _cut_gate("motion_setting") != "cut":
		_pk_phase = ""   # refused by the register: the motion setting has no eased form, so no peak shot
		_pk_ended = "register"
	elif _swing_cuts():
		_pk_w = top
		_pk_mix = 1.0
		_mark_cut("motion_setting", true)   # a cut to the widest on the blow


func _peak_end(why: String, back: float) -> void:
	_pk_ended = why
	_pk_phase = "back"
	_pk_back = back
	_pk_t = 0.0


## The motion setting: a cut to the widest on the blow, held still, a cut back at the end. It frames both as they are at the top.
func _peak_reduced(S: SimState) -> void:
	peak_width = _pk_w
	_pk_place = CamParams.PEAK_PLACE_HANG
	if (_pk_phase == "hold" or _pk_phase == "back") and _cut_gate("motion_setting") == "cut":   # refused: the wide holds until there's room
		_pk_phase = ""
		_pk_mix = 0.0
		peak_width = 0.0
		_mark_cut("motion_setting", true)


## The reveal: a fighter flying fast for REVEAL_AFTER, with room left, opens out and comes back, so the flight goes low, wide, low. It's the shot of a long flight only, and
## it ends early, eased, the moment he stops. Fixed lengths from the flight, never from what's in the frame (RL-213). Nothing in it reads people.
func _reveal_tick(S: SimState) -> void:
	for i in range(2):
		var f = _F[i]
		var up: float = float(f.y) - WorldTerrain.groundY(S, f.x)
		var going: bool = _body_speed(f) >= CamParams.REVEAL_SPEED and up > CamParams.REVEAL_LOW
		var fast: bool = going and (not reveal_high or up < CamParams.REVEAL_HIGH * CamParams.BODY_H)   # (reveal-high: above it no ground is in the picture, so no reveal starts there; one already under way plays out as before, so the picture doesn't come back in on him mid-climb: Rendering's staged climb, 2026-12-15)
		_rv_go[i] = float(_rv_go[i]) + DT if going else 0.0
		_rv_fly[i] = float(_rv_fly[i]) + DT if fast else 0.0
	if _rv_t < 0.0:
		reveal_w = maxf(0.0, reveal_w - DT / CamParams.REVEAL_OUT)
		_rv_ang = CamParams.REVEAL_PITCH * smoothstep(0.0, 1.0, reveal_w) if _rv_ang != 0.0 else 0.0
		var free: bool = time - _rv_last >= CamParams.REVEAL_GAP and not reduced_motion and not intro_active and not fold_active and _pk_phase == "" and solo_kind != "transform" and solo_kind != "ko" and solo_kind != "finisher" and S.game.clash == null and S.game.ko == null and _sw_ticks < CamParams.SWING_SHOT_TICKS
		for i in range(2):
			if free and float(_rv_fly[i]) >= CamParams.REVEAL_AFTER and not (e_slot == 1 - i and e > 0.001) and (not readable or _reveal_has_land(S, i)):   # (not while the other's pane has the screen: he isn't in the picture)
				_rv_slot = i
				_rv_t = 0.0
				_rv_last = time
				reveal_shots += 1
				break
		return
	_rv_t += DT
	var running: bool = float(_rv_go[_rv_slot]) > 0.0 and _pk_phase == "" and _sw_ticks < CamParams.SWING_SHOT_TICKS and not (e_slot == 1 - _rv_slot and e > 0.001)
	if running and _rv_t < CamParams.REVEAL_IN + CamParams.REVEAL_HOLD:
		reveal_w = minf(1.0, reveal_w + DT / CamParams.REVEAL_IN)
	else:
		_rv_t = -1.0
	_rv_ang = CamParams.REVEAL_PITCH * smoothstep(0.0, 1.0, reveal_w)


## Whether the view opening out would show any land: over open sea it would be an empty frame, so he stays at follow size with his speed lines.
func _reveal_has_land(S: SimState, i: int) -> bool:
	var f = _F[i]
	var dir: float = signf(float(f.vx))
	for ahead in [0.0, 1500.0, 3000.0]:
		if _biome_at(S, SimWrap.wrap(float(f.x) + dir * float(ahead))) != "ocean":
			return true
	return false


## Opens the view on the flier: the width eases out to REVEAL_W, or to the size floor below tier 3, and he goes low in the frame. Over a shared view it opens both.
func _reveal_outputs(S: SimState) -> void:
	if _rv_slot < 0:
		return
	var f = _F[_rv_slot]
	var L = _F[1 - _rv_slot]
	var ring_k: float = SimConst.W / CamParams.PEAK_RING
	var top: float = (CamParams.REVEAL_W if minf(float(f.tier), float(L.tier)) >= CamParams.REVEAL_TIER else CamParams.REVEAL_W_LOW) * ring_k
	if readable:
		# a width that keeps him a size you can see: 16:9 width is 1.778 * BODY_H / r
		var r_least: float = CamParams.REVEAL_R_HIGH if minf(float(f.tier), float(L.tier)) >= CamParams.REVEAL_TIER else CamParams.REVEAL_R
		top = minf(top, 1.778 * CamParams.BODY_H / r_least)
	if _tw_slot >= 0:
		top = minf(top, 1.778 * CamParams.BODY_H / CamParams.TW_SMALL)   # (throw-wide: no smaller than its own limit either)
	var w: float = smoothstep(0.0, 1.0, reveal_w)
	for i in range(2):
		if i != _rv_slot and sep > 0.5:
			continue
		var o: Vector3 = _outs[i]
		var now_w: float = vw / maxf(o.z, 0.001) * 1.778 / (vw / vh)
		var nz: float = o.z * exp(log(now_w / top) * w) if now_w < top else o.z   # (his place in the frame eases either way: skipping it jumped)
		var p: Vector2 = _proj(o.x, o.y, o.z, _pp(i), vw, vh, f.x, f.y + CamParams.CHEST, float(f.z) - float(_fzo[i]))
		p.y = lerpf(p.y, vh * CamParams.REVEAL_PLACE, w)
		_outs[i] = _cam_at(f.x, f.y + CamParams.CHEST, float(f.z) - float(_fzo[i]), nz, p, _ng_tip[i])
		_oz[i] = nz


## Follow-through: when a fast body stops dead (a landing, a wall, a brake) the frame's mass carries it on along his way by at most FT_AMOUNT of the width, a soft
## out and a softer back. It reads the speed he had a tick ago, so it needs nothing from the sim.
func _ft_tick(S: SimState) -> void:
	for i in range(2):
		var f = _F[i]
		var v := Vector2(float(f.vx) / maxf(float(f.launchT), 0.001), float(f.vy))
		var was: Vector2 = _ft_v[i]
		_ft_v[i] = v
		if _ft_t < 0.0 and not reduced_motion and not intro_active and _pk_phase != "rise" and was.length() >= CamParams.FT_SPEED and v.length() <= CamParams.FT_STOP * was.length():
			_ft_t = 0.0
			_ft_slot = i
			_ft_dir = was.normalized() * minf(1.0, was.length() / (2.0 * CamParams.FT_SPEED))
			overshoots += 1
	if _ft_t < 0.0:
		ft_offset = Vector2.ZERO
		return
	_ft_t += DT
	var a: float
	if _ft_t < CamParams.FT_OUT:
		var u: float = _ft_t / CamParams.FT_OUT
		a = 1.0 - (1.0 - u) * (1.0 - u)
	else:
		a = 1.0 - smoothstep(0.0, 1.0, (_ft_t - CamParams.FT_OUT) / CamParams.FT_BACK)
	if _ft_t >= CamParams.FT_OUT + CamParams.FT_BACK:
		_ft_t = -1.0
		a = 0.0
	ft_offset = _ft_dir * (CamParams.FT_AMOUNT * a)


func _ft_outputs() -> void:
	for i in range(2):
		if i != _ft_slot and sep > 0.5:
			continue
		var o: Vector3 = _outs[i]
		var w: float = vw / maxf(o.z, 0.001)
		_outs[i] = Vector3(SimWrap.wrap(o.x + ft_offset.x * w), o.y + ft_offset.y * w, o.z)


func m_close() -> float:
	return _m()


## The zoom's own ease: its step changes by at most ZOOM_ACC a tick, so the rate caps' clamps start and stop soft. Never on a cut, and never in a shot that
## sets its own (the peak's width is eased already).
func _zoom_ease() -> void:
	for i in range(2):
		var o: Vector3 = _outs[i]
		var prev_z: float = float(_ozs[i])
		if prev_z <= 0.0 or _cut_now or _ov_kind != "" or (_pk_mix > 0.0 and _pk_phase != "back") or reduced_motion:
			_ozs[i] = o.z
			_ozv[i] = 0.0
			continue
		var want: float = log(o.z / prev_z)
		var st: float = float(_ozv[i])
		st += clampf(want - st, -CamParams.ZOOM_ACC, CamParams.ZOOM_ACC)
		# it may not overshoot the zoom it's aiming at, and it comes to rest on it
		var remain: float = absf(want)
		var z_to: float = float(_zpre[i])
		if (_sv_hold or _tw_t >= 0.0) and z_to > 0.0 and (log(z_to / prev_z) > 0.0) == (want > 0.0):
			# The trial's struggle (a3-struggle-view): brake against the zoom it is going to, not against the comfort cap's next step. Braked
			# against the cap's 0.04, the step never passed sqrt(2 x ZOOM_ACC x 0.04) = 0.018, under half the transition's comfort rate, so from
			# 3,000 apart the one view was still zooming out 18 ticks after the join, both fighters past its edges. The cap still holds (below).
			remain = maxf(remain, absf(log(z_to / prev_z)))
		var brake: float = sqrt(2.0 * CamParams.ZOOM_ACC * remain)
		st = clampf(st, -brake, brake)
		if _sv_hold or _tw_t >= 0.0:
			st = clampf(st, -absf(want), absf(want))   # (never past this tick's capped zoom: the comfort rate holds)
		if want == 0.0 or (st > 0.0) != (want > 0.0):
			st = clampf(want, -CamParams.ZOOM_ACC, CamParams.ZOOM_ACC)
		var nz: float = prev_z * exp(st)
		_ozv[i] = st
		_ozs[i] = nz
		_outs[i] = Vector3(o.x, o.y, nz)
		_oz[i] = nz


## The shot's camera over whatever the fight's framing has: it frames the pair, the launcher low in the frame, and comes back to it.
func _peak_outputs(S: SimState) -> void:
	var f = _F[_pk_slot]
	var L = _F[1 - _pk_slot]
	var z: float = (vw / vh) / 1.778 * vw / maxf(_pk_w, 1.0)   # height-for-height at any screen shape
	var half: float = 0.45 * vw / z
	var d_lf: float = SimWrap.sdx(L.x, f.x)
	var cx: float = SimWrap.wrap(L.x + d_lf * 0.5)
	# he stays in the frame, whatever that does to the launcher
	if launch_director and (_pk_flat or _pk_phase == "fall" or _pk_phase == "hold" or _pk_phase == "back"):
		# as the width stops holding both, the frame's centre passes from the pair to just short of where he's going
		var hold_w: float = CamParams.PEAK_ASPECT_W * maxf(absf(d_lf), 1.0)
		var pass_w: float = 1.0 - smoothstep(CamParams.PEAK_PASS_FROM, CamParams.PEAK_PASS_TO, _pk_w / hold_w)
		var vx_f: float = float(f.vx) / maxf(float(f.launchT), 0.001)
		var land_x: float = SimWrap.wrap(f.x + vx_f * CamParams.PEAK_PASS_AHEAD)
		cx = SimWrap.wrap(cx + SimWrap.sdx(cx, land_x) * pass_w)
	var off_f: float = SimWrap.sdx(cx, f.x)
	if absf(off_f) > half:
		cx = SimWrap.wrap(cx + off_f - signf(off_f) * half)
	if _pk_wait > 0.0:
		cx = _pk_x
	var dx: float = SimWrap.sdx(_pk_x, cx)
	var y0: float = float(L.y) + CamParams.CHEST
	if _pk_flat:
		var wd: float = vw / z
		var pass_y: float = 1.0 - smoothstep(CamParams.PEAK_PASS_FROM, CamParams.PEAK_PASS_TO, _pk_w / maxf(1.778 * maxf(float(f.y) - float(L.y), 1.0) / maxf(_pk_place - CamParams.PEAK_TOP, 0.1), 1.0))
		var dy: float = (lerpf(y0, float(f.y) + CamParams.CHEST, pass_y) - _pk_y) if _pk_wait <= 0.0 else 0.0
		var top_s: float = CamParams.FLAT_STEP * wd
		var acc_s: float = CamParams.FLAT_ACC * wd
		var want_x: float = clampf(dx * 0.2, -top_s, top_s)
		var want_y: float = clampf(dy * 0.2, -top_s, top_s)
		_pk_vx += clampf(want_x - _pk_vx, -acc_s, acc_s)
		_pk_vy += clampf(want_y - _pk_vy, -acc_s, acc_s)
		_pk_x = SimWrap.wrap(_pk_x + _pk_vx)
		_pk_y += _pk_vy
		y0 = _pk_y
	else:
		_pk_x = SimWrap.wrap(_pk_x + dx * clampf(_pk_mix * 0.2, 0.0, 1.0))
	var pk: Vector3 = _cam_at(_pk_x, y0, 0.0, z, Vector2(vw * 0.5, vh * _pk_place))
	var w: float = 1.0 if _swing_cuts() else _smootherstep(_pk_mix)
	for i in range(2):
		_outs[i] = _blend_cam(_outs[i], pk, w)
		_fzo[i] = lerpf(float(_fzo[i]), 0.0, w)
		_oz[i] = _outs[i].z


## The swing's shot (docs/camera/swing-view.md; camera.md sections 1, 2 and 5): the sim runs the world's turn, and the camera holds its
## frame on the fighters and adds three things, eased: a low angle, a lean toward what is arriving, and a held size where tall land is
## near. A short small swing gets none of them. The world's rate is measured from the frame, so no timer of the camera's can part from
## the sim's. The shown heading stays the sim's, except for a rollback's correction, eased, and the motion setting's cut or still.
func _swing_tick(S: SimState) -> void:
	if _pl.is_empty():
		swing_deg = 0.0
		_sw_ticks = 0
		_sw_prev = PackedFloat64Array()
		return
	var d_rad: float = 0.0 if _sw_prev.is_empty() else CamPlaces.turn_between(_sw_prev, _pl)
	_sw_prev = _pl
	var sw: Dictionary = CamPlaces.swing_of(S)
	var stalled: bool = readable and not sw.is_empty() and S.get("swing") != null and absf(float(S.swing.rate)) < 0.01
	var running: bool = absf(d_rad) > CamParams.SWING_STILL * DT or (not sw.is_empty() and not stalled)
	# A rollback's correction or a re-seat shows as a turn no swing makes: it stays out of the picture and eases away, no faster than a swing.
	if absf(d_rad) > CamParams.SWING_MAX_TICK:
		swing_shown -= d_rad
		d_rad = 0.0
	swing_deg = rad_to_deg(d_rad) / DT
	if running:
		_sw_rest = 0.0
		_sw_ticks += 1
		_scape_busy_t = time   # no landscape shot straight after: the swing has shown the ground
		_scape_swing_t = time   # (swing-poc-still: and in a Pile-On's calm picture what it turned into view needs no shot)
		if _sw_sign == 0.0 and d_rad != 0.0:
			_sw_sign = signf(d_rad)
	else:
		_sw_rest += DT
		if _sw_rest >= CamParams.SWING_REST_END:
			_sw_ticks = 0
			_sw_sign = 0.0
	if _sw_ticks >= CamParams.SWING_SHOT_TICKS and not _pn.is_empty():
		_pn["dur"] = minf(float(_pn["dur"]), float(_pn["t"]) + (CamParams.PANEL_CLOSE_REDUCED if flash_reduced else CamParams.PANEL_CLOSE))
	_swing_motion(S, sw, d_rad)
	var dist: float = CamParams.K_FACTOR * vh / maxf(_mz, 0.001)
	if _sw_ticks == 1:
		_sw_tall = _swing_tall_near(S, dist)
		_sw_pitch = 0.0
	# the shot's angle and lean: in over the swing's first half second, out once it has rested (a landing's hold first)
	var want: bool = _sw_ticks >= CamParams.SWING_SHOT_TICKS and _sw_rest < CamParams.SWING_REST_HOLD and not _swing_cuts() and not intro_active and not fold_active and not (swing_poc_still and pile_calm and _horde) and not (swing_still and flash_reduced and not _horde)   # (swing-poc-still: a Pile-On's calm picture keeps the player's place)
	swing_gesture = minf(1.0, swing_gesture + DT / CamParams.SWING_IN) if want else maxf(0.0, swing_gesture - DT / CamParams.SWING_OUT)
	if want and _sw_pitch == 0.0:
		_sw_tall = _sw_tall or _swing_tall_near(S, dist)
		_sw_pitch = _ground_low(CamParams.SWING_PITCH_TALL if _sw_tall else CamParams.SWING_PITCH, _mz)
		if absf(_sw_pitch) < 1.0:
			_sw_pitch = 0.0   # the ground leaves no room for the angle here
	swing_angle = _sw_pitch * smoothstep(0.0, 1.0, swing_gesture)
	if swing_gesture <= 0.0:
		_sw_pitch = 0.0


## Whether swings show as cuts: UI's world_turning (auto follows Reduced motion), or any playback above 1x (Accessibility, docs/accessibility/swing-motion.md).
func _swing_cuts() -> bool:
	return playback > 1.0 or world_turning == "cut" or (world_turning == "auto" and reduced_motion)


## The motion setting: a player's setting never touches the sim, so the shown heading parts from it (camera.md section 5, RL-213 (7);
## Accessibility's rulings). A launch is a plain cut on its release to where the swing ends. Anything else holds still: a chase's cut waits
## for SWING_CUT_GAP since the last, a small swing is never cut but folds into the next one, and a form's pause cuts at its end. A hold
## that has gone too far for a standing fighter away from the pivot (Rendering's section 7) cuts only on a hit-stop, never on its own.
## A correction under no setting eases away at SWING_CORRECT.
func _swing_motion(S: SimState, sw: Dictionary, d_rad: float) -> void:
	if not _swing_cuts():
		_sw_held = false
		_sw_due = false
		var step_c: float = CamParams.SWING_CORRECT * DT
		step_c = minf(step_c, 0.12 * absf(swing_shown) + 1.0e-4)   # lands soft
		swing_shown = clampf(0.0, swing_shown - step_c, swing_shown + step_c)
		_sw_cause = String(sw.get("cause", ""))
		return
	var cause: String = String(sw.get("cause", ""))
	var started: bool = cause != "" and cause != _sw_cause
	var done: bool = cause == "" and _sw_cause != ""
	var to_go: float = float(sw.get("toGo", 0.0))
	var small: bool = cause == "small" or absf(to_go) < CamParams.SWING_SMALL
	var free: bool = time - _sw_cut_t >= CamParams.SWING_CUT_GAP
	var had: float = swing_shown   # what the sim's turn this tick doesn't move on the screen
	if started and not small and (cause == "launch" or (cause == "chase" and free)) and _swing_cut():
		swing_shown = to_go   # shown already at the end bearing: a cut on the action (refused by the register: the world holds, below)
		_sw_held = true
		_sw_due = false
	else:
		_sw_held = true   # still: the world holds, and the sim runs on behind it
		swing_shown = had - d_rad
		var off: float = absf(swing_shown)
		if off <= 1.0e-6:
			swing_shown = 0.0
			_sw_held = false
			_sw_due = false
		elif done and _sw_cause == "form" and free and _swing_cut():
			swing_shown = 0.0   # the new bearing comes in as a cut at the pause's end
			_sw_held = false
			_sw_due = false
		elif _swing_past_limit(S, off):
			_sw_due = true
		if _sw_due and S.dirS.stop > 0.0 and free and _swing_cut():
			swing_shown = 0.0
			_sw_held = false
			_sw_due = false
	_sw_cause = cause


## A plain cut: the frame isn't interpolated into, and nothing dissolves. False when the register refuses it (the world holds).
func _swing_cut() -> bool:
	if _cut_gate("motion_setting") != "cut":
		return false
	_mark_cut("motion_setting", true)
	_sw_cut_t = time
	return true


## Whether a standing fighter's ground has parted from what's shown: about r x slope x angle, against what a foot can show (Rendering
## section 7: 10 units on a 1 in 2 slope).
func _swing_past_limit(S: SimState, off: float) -> bool:
	var pv: float = _pl[6]
	for f in _F:
		if f.state == "launched" or float(f.y) - WorldTerrain.groundY(S, f.x) > 4.0:
			continue
		if absf(SimWrap.sdx(pv, f.x)) * CamParams.SWING_SLOPE * off > CamParams.SWING_FOOT:
			return true
	return false


## Tall land near the camera on the side the turn is bringing forward (a fixed test, from the frame): Encounter's plan reads the same.
func _swing_tall_near(S: SimState, dist: float) -> bool:
	var mid: float = _pair_mid(S)
	for b in S.buildings:
		if not b.alive or b.h < CamParams.SWING_TALL:
			continue
		var v: Vector2 = CamPlaces.place(S, _pl, mid, b, b.x, b.z)
		if v.length() < dist and v.x * _sw_sign <= 0.0:
			return true
	return CamPlaces.land_tall(S, mid, dist, CamParams.SWING_TALL)


func _biome_at(S: SimState, x: float) -> String:
	return WorldBiomes.biomeAt(x) if _pl.is_empty() else CamPlaces.biome(S, x)


## The match's landmark buildings, in S.buildings order. Made again when the list is another (a new match, a relocation's new
## ground): another array, another size, or other buildings at its ends (World makes the buildings and their landmark at
## generation; a building that falls stays in the list, `alive` false).
func _landmarks(S: SimState) -> Array:
	var bs: Array = S.buildings
	var n: int = bs.size()
	if is_same(bs, _lm_src) and n == _lm_n and (n == 0 or (is_same(bs[0], _lm_ends[0]) and is_same(bs[n - 1], _lm_ends[1]))):
		return _lm_list
	_lm_list = []
	for b in bs:
		if b.landmark != 0:
			_lm_list.append(b)
	_lm_src = bs
	_lm_n = n
	_lm_ends = [bs[0], bs[n - 1]] if n > 0 else [null, null]
	return _lm_list


## The landscape shot's size: SCAPE_WIDE (or what keeps the fighters at SCAPE_MIN_R), eased by its weight.
func _scape_mult() -> float:
	if _scape_t < 0.0:
		return 1.0
	return lerpf(1.0, _scape_wide, smoothstep(0.0, 1.0, _scape_w))


## The camera's mass: each pane's drawn point (x, y) follows the follow's aim with a bounded change of velocity a tick
## (MASS_ACC of the width), kept within MASS_DEV of the width of the aim. Passes through (and keeps its state) where it is off.
## lag-in-pane: in a full split, each pane's fighter is kept on his own side of the divider, LAG_DIV_KEEP of the width from it. The least
## move of the pane's camera (after the lead room, the lag bound and the mass stage) that puts his chest there is the target (none where he is
## already, and none outside a full split); an offset follows it with a bounded change of velocity, LAG_DIV_ACC of the width a tick, so it
## eases in and out and never steps. A cut starts it at none.
func _lag_pane_keep(S: SimState) -> void:
	if not lag_in_pane:
		return
	var on: bool = _cur != null and sep >= 0.999 and solo_kind == "" and _ov_kind == "" and _slam_slot < 0 and not _cut_now and not intro_active and not fold_active
	if on:
		on = _cur.shows(0) and _cur.shows(1)
	for i in range(2):
		var o: Vector3 = _outs[i]
		if _cut_now:
			_lpk_off[i] = Vector2.ZERO
			_lpk_v[i] = Vector2.ZERO
			continue
		var tgt: Vector2 = Vector2.ZERO
		if on:
			var f = _F[i]
			var side: float = 1.0 if i == 1 else -1.0   # pane 1 is the side (p - c).n > 0
			var n_d: Vector2 = _cur.n
			var need: float = _cur.feather + CamParams.LAG_DIV_KEEP * vw
			var fdz: float = float(f.z) - float(_fzo[i])
			var w: Vector3 = o
			for _it in range(2):
				var q: Vector2 = _proj(w.x, w.y, w.z, _pp(i), vw, vh, f.x, f.y + CamParams.CHEST, fdz)
				var s_in: float = side * (q - _cur.c).dot(n_d)   # his distance inside his own side, px
				if s_in >= need - 0.5:
					break
				var ds: float = maxf(w.z * _depth_s_at(f, float(_fzo[i]), w.z), 1.0e-4)   # px a world unit at his depth
				var gap: float = need - s_in   # px he must move toward his own side, along side * n
				if absf(n_d.x) >= absf(n_d.y):
					# the camera moves across: he moves the other way on the screen
					w = Vector3(SimWrap.wrap(w.x - side * signf(n_d.x) * gap / (ds * absf(n_d.x))), w.y, w.z)
				else:
					# up and down: a camera that rises draws him lower (screen y grows down)
					w = Vector3(w.x, w.y + side * signf(n_d.y) * gap / (ds * absf(n_d.y)), w.z)
			tgt = Vector2(SimWrap.sdx(o.x, w.x), w.y - o.y)
		# the offset's ease: toward the target at the speed it can still stop from, its velocity changing by at most LAG_DIV_ACC of the width
		var acc: float = CamParams.LAG_DIV_ACC * vw / maxf(o.z, 1.0e-3)   # world units a tick a tick at this zoom
		var err: Vector2 = tgt - Vector2(_lpk_off[i])
		var el: float = err.length()
		var v_des: Vector2 = Vector2.ZERO if el < 1.0e-9 else err / el * minf(sqrt(2.0 * acc * el), el)
		_lpk_v[i] = Vector2(_lpk_v[i]) + (v_des - Vector2(_lpk_v[i])).limit_length(acc)
		_lpk_off[i] = Vector2(_lpk_off[i]) + Vector2(_lpk_v[i])
		var off: Vector2 = _lpk_off[i]
		if off != Vector2.ZERO:
			_outs[i] = Vector3(SimWrap.wrap(o.x + off.x), o.y + off.y, o.z)
			if on and tgt != Vector2.ZERO:
				lag_pane_holds += 1


## calm-two: the momentum stage sitting out while the follower has the shared view. What the picture was off its aim as the follower took over
## melts away from its own place and speed (a critically damped spring), and the momentum's memory goes along with the picture, so it takes over
## again at the picture's own place and speed.
func _mass_follow(was_cut: bool) -> void:
	for i in range(2):
		var aim := Vector2(_outs[i].x, _outs[i].y)
		var aim_v: Vector2 = Vector2.ZERO if _ma[i] == null else Vector2(SimWrap.sdx(_ma[i].x, aim.x), aim.y - _ma[i].y)
		if was_cut or _mp[i] == null:
			_mf_off[i] = Vector2.ZERO
			_mf_v[i] = Vector2.ZERO
		elif not _mf_on:
			var at: Vector2 = Vector2(_mp[i]) + Vector2(_mv[i])
			_mf_off[i] = Vector2(SimWrap.sdx(aim.x, at.x), at.y - aim.y)
			_mf_v[i] = (Vector2(_mv[i]) - aim_v).limit_length(CamParams.POC_TWO_MELT_V * vw / maxf(_outs[i].z, 0.001) * DT)
		else:
			if sep > 0.001 and (_mf_age >= 2 or not calm_panes):   # (behind the switch, so that off is the camera as it was) (not straight after a cut or a start: the tick before holds the cut itself, and easing it threw the picture)
				# a half's own aim can step in a tick (the momentum used to hide it): the picture goes on at the pace it had, and what it is off melts
				var dv: Vector2 = aim_v - Vector2(_mav[i])
				var step: Vector2 = dv - dv.limit_length(CamParams.POC_TWO_STEP * vw / maxf(_outs[i].z, 0.001) * DT)
				_mf_v[i] -= step   # (into the offset with its speed, below)
			var w: float = CamParams.POC_TWO_MELT * DT   # (a tick's share; the speeds are units a tick)
			_mf_v[i] += -2.0 * w * Vector2(_mf_v[i]) - w * w * Vector2(_mf_off[i])
			_mf_off[i] += Vector2(_mf_v[i])
			if Vector2(_mf_off[i]).length() < 0.5 and Vector2(_mf_v[i]).length() < 0.05:
				_mf_off[i] = Vector2.ZERO
				_mf_v[i] = Vector2.ZERO
		var pos := Vector2(SimWrap.wrap(aim.x + Vector2(_mf_off[i]).x), aim.y + Vector2(_mf_off[i]).y)
		if sep <= 0.001:
			# one view: what melts never pushes a player past the hard edge the follower keeps
			var zo: float = maxf(_outs[i].z, 0.001)
			var bx := Vector2(-1.0e18, 1.0e18)
			var by := Vector2(-1.0e18, 1.0e18)
			for s in range(2):
				var iv: Vector2 = _poc_span(SimWrap.sdx(pos.x, _F[s].x), vw / zo / _gk(_F[s]), CamParams.POC_HARD, 1.0 - CamParams.POC_HARD)
				bx = Vector2(maxf(bx.x, iv.x), minf(bx.y, iv.y))
				var ch: float = _gy(_F[s], SimWrap.sdx(pos.x, _F[s].x)) - pos.y
				var e0: float = _wb_edge0(zo) if whole_body else CamParams.POC_HARD
				var e1: float = _wb_edge1(zo) if whole_body else 1.0 - CamParams.POC_HARD
				by = Vector2(maxf(by.x, ch + (e0 - CamParams.PLANE_Y) * vh / zo), minf(by.y, ch + (e1 - CamParams.PLANE_Y) * vh / zo))
			var mv := Vector2(clampf(0.0, bx.x, bx.y) if bx.x <= bx.y else 0.0, clampf(0.0, by.x, by.y) if by.x <= by.y else (0.5 * (by.x + by.y) if whole_body else 0.0))   # (whole-body: two who don't both fit yet share what is missing, so the one flying up doesn't slip out over the top and jump back as the split opens)
			if mv != Vector2.ZERO:
				pos = Vector2(SimWrap.wrap(pos.x + mv.x), pos.y + mv.y)
				_mf_off[i] = Vector2(SimWrap.sdx(aim.x, pos.x), pos.y - aim.y)
				_mf_v[i] = Vector2.ZERO
		elif bool(_cp_ok[i]) and split_wanted:
			# calm-panes: each player inside his own half, whatever the blend and the melt do (not as it closes: there the two pictures become one,
			# and two players side by side may both stand on one side of the line)
			# the line takes hold with the opening, from the line itself or wherever past it he stands as it starts: at once, one on its far side threw the picture across
			var cam_i := Vector3(pos.x, pos.y, _outs[i].z)
			if not bool(_cp_hold[i]):
				_cp_hold[i] = true
				_cp_s0[i] = minf(_cp_side(i, cam_i, float(_fzo[i])), 0.0)
			var kept: Vector3 = _cp_keep(i, cam_i, float(_fzo[i]), CamParams.POC_HARD, lerpf(float(_cp_s0[i]), CamParams.POC_PANE_DIV * vw, _smootherstep(sep)))
			var kd := Vector2(SimWrap.sdx(pos.x, kept.x), kept.y - pos.y)
			if kd != Vector2.ZERO:
				pos = Vector2(kept.x, kept.y)
				_mf_off[i] = Vector2(SimWrap.sdx(aim.x, pos.x), pos.y - aim.y)
				_mf_v[i] = Vector2.ZERO
				poc_snap_t = time
		elif Vector2(_mf_off[i]) != Vector2.ZERO:
			# in a half: what melts never puts its player nearer an edge, or the divider, than the half's own aim does
			var fi = _F[i]
			var zh: float = maxf(_outs[i].z, 0.001)
			var dz: float = float(fi.z) - float(_fzo[i])
			var qa: Vector2 = _proj(aim.x, aim.y, zh, _pp(i), vw, vh, fi.x, fi.y + CamParams.CHEST, dz)
			var qp: Vector2 = _proj(pos.x, pos.y, zh, _pp(i), vw, vh, fi.x, fi.y + CamParams.CHEST, dz)
			var mg := Vector2(CamParams.POC_HARD * vw, CamParams.POC_HARD * vh)
			var qk := Vector2(clampf(qp.x, minf(qa.x, mg.x), maxf(qa.x, vw - mg.x)), clampf(qp.y, minf(qa.y, mg.y), maxf(qa.y, vh - mg.y)))
			var nd: Vector2 = Vector2(cos(theta), sin(theta)) * (1.0 if i == 1 else -1.0)
			var cd: Vector2 = Vector2(vw * 0.5, vh * 0.5) + Vector2(cos(theta), sin(theta)) * _share_delta(Vector2(cos(theta), sin(theta)))
			var short: float = minf((qa - cd).dot(nd), CamParams.LAG_DIV_KEEP * vw) - (qk - cd).dot(nd)
			if short > 0.0:
				qk += nd * short
			if (qk - qp).length() > 0.01:
				var dsc: float = maxf(zh * _depth_s_at(fi, float(_fzo[i]), zh), 1.0e-4)
				pos = Vector2(SimWrap.wrap(pos.x - (qk.x - qp.x) / dsc), pos.y + (qk.y - qp.y) / dsc)
				_mf_off[i] = Vector2(SimWrap.sdx(aim.x, pos.x), pos.y - aim.y)
				_mf_v[i] = Vector2.ZERO
		if not split_wanted or not bool(_cp_ok[i]):
			_cp_hold[i] = false
		_mv[i] = Vector2.ZERO if _mp[i] == null or was_cut else Vector2(SimWrap.sdx(_mp[i].x, pos.x), pos.y - _mp[i].y)
		_mav[i] = aim_v
		_mp[i] = pos
		_ma[i] = aim
		_outs[i].x = pos.x
		_outs[i].y = pos.y
	_mf_age = 0 if was_cut or not _mf_on else _mf_age + 1
	_mf_on = true


func _mass_stage(was_cut: bool) -> void:
	var on_else: bool = mass and _pk_mix <= 0.0 and not reduced_motion and not intro_active and not was_cut and _slam_slot < 0 and _ov_kind == "" and (e < 0.001 or (solo_kind == "launch" and solo_w >= 0.999 and e >= 0.999)) and not fold_active
	var morph: bool = sep > 0.001 and sep < 0.999
	var on: bool = on_else and not morph
	# (a network match: this PC's player has the screen from the first tick a split would open (_apply_solo_follow), and the momentum was dropped in
	# that tick: 0.074 of the width. What the picture is off its aim eases out, as it does in a split on one PC)
	var on_ease: bool = on_else or (net_launch_ease and net_seat >= 0 and solo_kind == "" and e_slot == net_seat and e >= 0.999 and mass and _pk_mix <= 0.0 and not reduced_motion and not intro_active and not was_cut and _slam_slot < 0 and _ov_kind == "" and not fold_active)
	var easing: Array = _mse.duplicate()
	_mse = [false, false]
	for i in range(2):
		var o: Vector3 = _outs[i]
		var aim: Vector2 = Vector2(o.x, o.y)
		var z: float = maxf(o.z, 0.001)
		if _mp[i] == null or was_cut:
			_mp[i] = aim
			_mv[i] = Vector2.ZERO
			if cut_aim:
				# the aim of the tick before was on somebody else: read as a speed, the whole way of the cut threw the soft catch to its limit (SPEED_EXCURSION) a tick later
				_ma[i] = aim
				_mav[i] = Vector2.ZERO
				_mavs[i] = Vector2.ZERO
			continue
		var pp: Vector2 = _mp[i]
		var aim_v: Vector2 = Vector2.ZERO if _ma[i] == null else Vector2(SimWrap.sdx(_ma[i].x, aim.x), aim.y - _ma[i].y)
		var off_was: float = 0.0 if _ma[i] == null else Vector2(SimWrap.sdx(_ma[i].x, pp.x), pp.y - _ma[i].y).length()
		_ma[i] = aim
		_mav[i] = aim_v
		var want_v: Vector2 = Vector2(SimWrap.sdx(pp.x, aim.x), aim.y - pp.y)
		var soft: bool = launch_director and not was_cut and ((_pk_mix <= 0.0 and _pk_phase == "") or _pk_phase == "back") and not reduced_motion and not intro_active and _ov_kind == "" and _slam_slot < 0 and not fold_active and (_speed_body(i) or _soft_settling(i, pp, aim, z))
		if not soft and not on and on_ease and morph and not _own_step(i) and _mass_ease_out(i, pp, aim, aim_v, z, o.z, bool(easing[i])):
			continue   # (the split started to open or close with the picture off its aim: what it is off eases out)
		if door_ease and _slam_slot >= 0 and mass and _pk_mix <= 0.0 and not reduced_motion and not intro_active and not was_cut and _ov_kind == "" and not fold_active and not _own_step(i) \
				and (bool(easing[i]) or off_was > CamParams.SPEED_SETTLED * vw / z) and _mass_ease_out(i, pp, aim, aim_v, z, o.z, bool(easing[i]), maxf(off_was, 0.001)):
			continue   # (the door on a rush starts while the picture is still catching him: what it is off eases out here too)
		if not soft and (not on or _own_step(i)):
			# (a building send, its stage's relay and hand-over move by their own eased step)
			_mv[i] = want_v
			_mp[i] = aim
			continue
		if soft:
			_soft_catch(i, pp, aim, z, o.z)
			continue
		var acc: float = CamParams.MASS_ACC * vw / z
		var v: Vector2 = Vector2(_mv[i])
		var dv: Vector2 = want_v - v
		if dv.length() > acc:
			dv = dv.normalized() * acc
		v += dv
		var np: Vector2 = Vector2(SimWrap.wrap(pp.x + v.x), pp.y + v.y)
		# never far from the aim: beyond MASS_DEV of the width it gives way at once (framing first)
		var dev: Vector2 = Vector2(SimWrap.sdx(np.x, aim.x), aim.y - np.y)
		var dmax: float = CamParams.MASS_DEV * vw / z
		if dev.length() > dmax:
			var fix: Vector2 = dev - dev.normalized() * dmax
			np = Vector2(SimWrap.wrap(np.x + fix.x), np.y + fix.y)
			v += fix
		_mv[i] = v
		_mp[i] = np
		_outs[i] = Vector3(np.x, np.y, o.z)


## A split that starts to open or close turns the mass stage off (the opening and the closing are moves of their own). The mass point may be off
## its aim then: a pane that was following a rush coasts on through a blow's hit-stop while he stands still. Dropped, the picture landed on
## its aim in one tick: 0.054 of the width one way and 0.024 back the next (launch_shots_check, the energy model's AI fights 1 and 3, on the
## old opening: 0.059 and 0.078 against 0.05). Instead what it is off eases out in the aim's frame: the offset keeps the velocity it had
## relative to the aim when the stage let go, changes it by at most MASS_ACC a tick and brakes in time to land on the aim, while the aim's own
## motion (the blend's, a rush that goes on after the hit-stop) goes through as it is. Once it is back on its aim the stage lets go.
## Returns false when there is nothing to ease.
## The door on a rush (_slam_step) starts when the pair fits the one view: that can be ticks after the rush began, while the soft catch still trails him.
## The momentum stops there, and the picture landed on its aim in one tick: 0.1015 of the width against 0.094 (throw_real_check, solo3-lost-arms, tick 354). False: as before.
var door_ease: bool = true
var _mse: Array = [false, false]                 # a pane's mass offset is easing out (_mass_ease_out)
var _msv: Array = [Vector2.ZERO, Vector2.ZERO]   # ... and its velocity relative to the aim, units a tick
func _mass_ease_out(i: int, pp: Vector2, aim: Vector2, aim_v: Vector2, z: float, oz: float, was_easing: bool, most: float = 0.0) -> bool:   # (most: how far it was off, where the soft catch let it run further than MASS_DEV)
	var off: Vector2 = Vector2(SimWrap.sdx(aim.x, pp.x), pp.y - aim.y)   # the picture from its aim
	if most > 0.0:
		off += aim_v   # (pp is last tick's picture: without the aim's own step in it a fast aim leaves the offset at its limit, and the halves met 40 px apart)
	var ov: Vector2 = Vector2(_msv[i]) if was_easing else Vector2(_mv[i]) - aim_v   # its velocity relative to the aim (at the start, the mass's own)
	if off.length() < 0.5 and ov.length() < 0.5:
		return false
	var acc: float = CamParams.MASS_ACC * vw / z
	var ol: float = off.length()
	var v_des: Vector2 = Vector2.ZERO if ol < 1.0e-9 else -off / ol * minf(sqrt(2.0 * acc * ol), ol)   # (braking in time to land on the aim, as lag-in-pane's ease does)
	var dv: Vector2 = v_des - ov
	if dv.length() > acc:
		dv = dv.normalized() * acc
	ov += dv
	off += ov
	var dmax: float = maxf(CamParams.MASS_DEV * vw / z, most)
	if off.length() > dmax:
		off = off.normalized() * dmax   # (never far from the aim, as the stage itself keeps it)
	var np: Vector2 = Vector2(SimWrap.wrap(aim.x + off.x), aim.y + off.y)
	_mv[i] = aim_v + ov
	_msv[i] = ov
	_mse[i] = true
	_mp[i] = np
	_outs[i] = Vector3(np.x, np.y, oz)
	return true


## The softest catch that never loses him: the camera's velocity heads for his, plus a gentle pull on what it has fallen behind. It changes that velocity by
## the least that still stops him going past SPEED_EXCURSION of the width (half that in a pane of a split): closing a velocity gap g takes g^2 / 2a of room.
func _soft_catch(i: int, pp: Vector2, aim: Vector2, z: float, oz: float) -> void:
	_soft_on[i] = true
	var w: float = vw / z
	var room: float = CamParams.SPEED_EXCURSION * (0.5 * _pane_k(i) if sep > 0.5 else 1.0) * w
	if _horde and sep <= 0.001:
		room = minf(room, _seat_room(aim, w))
	var dev0: Vector2 = Vector2(SimWrap.sdx(pp.x, aim.x), aim.y - pp.y)
	var v: Vector2 = Vector2(_mv[i])
	_mavs[i] = Vector2(_mavs[i]).lerp(Vector2(_mav[i]), CamParams.SPEED_SMOOTH)   # (a lag bound's one-tick pull isn't his speed)
	var target: Vector2 = Vector2(_mavs[i]) + dev0 * CamParams.SPEED_PULL
	var dv: Vector2 = target - v
	var left: float = maxf(room - dev0.length(), 0.05 * w)
	var acc: float = maxf(CamParams.MASS_ACC * w, dv.length() * dv.length() / (2.0 * left))
	if dv.length() > acc:
		dv = dv.normalized() * acc
	v += dv
	var np: Vector2 = Vector2(SimWrap.wrap(pp.x + v.x), pp.y + v.y)
	var dev: Vector2 = Vector2(SimWrap.sdx(np.x, aim.x), aim.y - np.y)
	if dev.length() > room:
		var fix: Vector2 = dev - dev.normalized() * room
		np = Vector2(SimWrap.wrap(np.x + fix.x), np.y + fix.y)
		v += fix
	_mv[i] = v
	_mp[i] = np
	_outs[i] = Vector3(np.x, np.y, oz)


## A horde match in one view: how far the soft catch may carry the picture from its aim with both seats still OPEN_KEEP inside its edges.
## The catch matches a rush's speed, and a rush that stops dead (its target knocked away) left it coasting 280 units past the pair while
## they walked apart: a seat out of the picture for 19 ticks (horde_view_read run 715, in the opening's seconds, where no split comes).
func _seat_room(aim: Vector2, w: float) -> float:
	var h: float = 0.0
	for k in range(2):
		h = maxf(h, absf(SimWrap.sdx(aim.x, float(_F[k].x))))
	return maxf((0.5 - CamParams.OPEN_KEEP) * w - h, 0.05 * w)


## Once a catch has begun it runs until it has settled: dropping it when he stops dead would give the frame back to the ordinary limit all at once.
func _soft_settling(i: int, pp: Vector2, aim: Vector2, z: float) -> bool:
	if not bool(_soft_on[i]):
		return false
	var w: float = vw / z
	var left: float = Vector2(SimWrap.sdx(pp.x, aim.x), aim.y - pp.y).length() + Vector2(_mv[i]).length()
	_soft_on[i] = left > CamParams.SPEED_SETTLED * w
	return bool(_soft_on[i])


## Whether pane i's move is a launched body's, fast enough that the follow can't simply stay with him.
func _speed_body(i: int) -> bool:
	# (one view draws pane 0. On player two's own PC the shot is on fighter 1, so the soft catch worked on the pane nobody sees and the one drawn took
	# the shot's aim in one tick: 0.17 of the width)
	var one: bool = net_launch_ease and net_seat >= 0 and sep <= 0.001 and solo_kind == "launch" and solo_slot >= 0 and solo_w >= 0.999
	var f = _sim_f[solo_slot if one else i]
	return f != null and (f.state == "launched" or (readable and f.rush != null))


## Whether pane i shows a body whose framing moves by its own eased step (a building send, its stage's relay, the hand-over):
## the shot's subject in a shot, either fighter in one view, the pane's own fighter in the split.
func _own_step(i: int) -> bool:
	var subj: Array = [i]
	if solo_kind != "" and solo_slot >= 0 and solo_w > 0.0:
		subj = [solo_slot]
	elif sep <= 0.001:
		subj = [0, 1]
	for s in subj:
		if bool(_stg_on[s]) or int(_stg_rel[s]) > 0 or _aim[s] != null:
			return true
	return false

